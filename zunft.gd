extends Node
## Update 113 Rollen als echte Karriere (Zunft): jede Rolle (Fäller, Träger, Angler, Köhler) hat Karriere-Stufen
## Lehrling -> Geselle -> Meister -> Altmeister -> Legende. Man sieht sie:
## - Abzeichen vorn am Hemd (Schild in Holz/Bronze/Silber/Gold/Kristall mit dem Zeichen der Hauptrolle), für alle sichtbar.
## - Zunft-Tafel im Camp: vier Wappen, darunter der beste im Team je Rolle. Hinschauen: deine Leiter und deine Tagesaufgaben.
## - Aufstieg: Banner, Konfetti an der Figur, Team-Nachricht.
## Jede Rolle hat jeden Tag eine eigene kleine Aufgabe (zählt von selbst mit). Fertig: Geld + Extra-Rollen-XP.
## Daten: main.prog.zunft {Name: {tag, p {rolle: Fortschritt}, ok {rolle: true}, st {rolle: Stufe}}}. Modell: art/handwerk.py.

const BAU := preload("res://figurbau.gd")
var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/handwerk.glb"
const PLATZ := AABB(Vector3(-1.6, 0.1, -1.4), Vector3(3.2, 3.0, 1.9))
## [ab Stufe, Name, Farbe]
const STUFEN := [[0, "Lehrling", Color(0.62, 0.42, 0.24)], [5, "Geselle", Color(0.8, 0.5, 0.25)], [10, "Meister", Color(0.82, 0.84, 0.88)],
	[17, "Altmeister", Color(1.0, 0.78, 0.2)], [25, "Legende", Color(0.5, 0.92, 1.0)]]
## Tagesaufgaben je Rolle: [Ziel (Rollen-XP heute), Text]. Fäller 1 XP je Baum, Träger 1 je Stamm, Angler 3 je Fang, Köhler 1 je Kohle.
const AUFGABEN := {
	"faeller": [[25, "Fälle %d Bäume"], [35, "Fälle heute %d Bäume"], [20, "Fälle %d Bäume am Stück"]],
	"traeger": [[50, "Liefere %d Stämme ab"], [80, "Bring %d Stämme zum Holzhof"], [60, "Trag %d Stämme weg"]],
	"angler": [[12, "Fang %d Fische"], [18, "Fang heute %d Fische"], [9, "Fang %d Fische"]],
	"koehler": [[10, "Brenn %d Holzkohle"], [16, "Brenn %d Holzkohle"], [12, "Brenn %d Holzkohle"]],
}
const ROLLEN := ["faeller", "traeger", "angler", "koehler"]

var node: Node3D
var schilder: Array = []   # Label3D je Rolle unter dem Wappen
var abz := {}              # Spieler-Node -> [sig, Node3D]
var acc := 0.0
var platz_t := 0.0
var platziert := 0
var sig := ""


func stufe(lv: int) -> int:
	var s := 0
	for i in STUFEN.size():
		if lv >= int(STUFEN[i][0]):
			s = i
	return s


func stufe_name(lv: int) -> String:
	return STUFEN[stufe(lv)][1]


func rolle_name(k: String) -> String:
	for d in main.ROLES:
		if d[0] == k:
			return d[1]
	return k


func _tag() -> String:
	return Time.get_date_string_from_system()


func daten(name: String) -> Dictionary:
	var all: Dictionary = main.prog.get("zunft", {})
	var d: Dictionary = all.get(name, {})
	if str(d.get("tag", "")) != _tag():
		d = {"tag": _tag(), "p": {}, "ok": {}, "st": d.get("st", {})}
		all[name] = d
		main.prog["zunft"] = all
	return d


## Tagesaufgabe einer Rolle: [Ziel, Text] (wechselt jeden Tag, wird mit der Stufe größer)
func aufgabe(k: String, lv: int) -> Array:
	var a: Array = AUFGABEN.get(k, [[10, "%d"]])
	var tag: int = main.echter_tag()
	var e: Array = a[(tag + ROLLEN.find(k)) % a.size()]
	var ziel := int(ceil(float(e[0]) * (1.0 + 0.5 * stufe(lv))))
	var n := ziel / 3 if k == "angler" else ziel
	return [ziel, str(e[1]) % n]


## Host, aus main._role_xp: Fortschritt der Tagesaufgabe, Aufstieg erkennen
func rolle_tat(peer: int, k: String, amount: float) -> void:
	if not multiplayer.is_server() or not k in ROLLEN:
		return
	var nm: String = main._pname(peer)
	var d := daten(nm)
	var lv: int = main.role_lvl(peer, k)
	var st := stufe(lv)
	if lv > 0 and int(d.st.get(k, 0)) < st:
		d.st[k] = st
		aufstieg_fx.rpc(peer, k, st)
		main._send_team(0, "%s ist jetzt %s-%s!" % [nm, STUFEN[st][1], rolle_name(k)])
	elif not d.st.has(k):
		d.st[k] = st
	if bool(d.ok.get(k, false)):
		return
	d.p[k] = float(d.p.get(k, 0.0)) + amount
	var a := aufgabe(k, lv)
	if float(d.p[k]) >= float(a[0]):
		d.ok[k] = true
		var geld: float = main.zone_value(maxi(1, main.unlocked_zone)) * 25.0 * (st + 1) * main.lohn_mult()
		main.money += geld
		var rol: Dictionary = main.prog.get("rol", {})  # Extra-XP direkt (nicht über _role_xp, sonst zählt es doppelt)
		var mine: Dictionary = rol.get(nm, {})
		var nx: Array = main.role_next(peer, k)
		mine[k] = float(mine.get(k, 0.0)) + maxf(2.0, float(nx[1]) * 0.25)
		rol[nm] = mine
		main.prog.rol = rol
		aufgabe_fx.rpc(peer, k, a[1], geld)
		main._send_team(0, "%s hat die %s-Aufgabe geschafft: %s!" % [nm, rolle_name(k), a[1]])


@rpc("authority", "call_local", "reliable")
func aufstieg_fx(peer: int, k: String, st: int) -> void:
	if headless:
		return
	var p = main._player(peer)
	if p:
		main.confetti_at(p.global_position + Vector3(0, 2.2, 0))
		abz.erase(p)  # Abzeichen sofort neu (neue Farbe)
	if peer == main._my_id():
		main.gh.banner("AUFSTIEG", "%s-%s" % [STUFEN[st][1], rolle_name(k)], "Dein Abzeichen am Hemd zeigt es allen.", STUFEN[st][2], "item_kohle" if k == "koehler" else "tool2", "buy")


@rpc("authority", "call_local", "reliable")
func aufgabe_fx(peer: int, k: String, txt: String, geld: float) -> void:
	if headless or peer != main._my_id():
		return
	main.gh.banner("ZUNFT-AUFGABE", txt, "%s: +%s und Extra-Rollen-XP" % [rolle_name(k), main.fmt(geld)], Color(0.95, 0.75, 0.3), "tool2", "coin")


# ---------------------------------------------------------------- Zunft-Tafel

func bauen() -> void:
	node = Node3D.new()
	node.name = "ZunftTafel"
	main.add_child(node)
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh("res://models/helferhof.glb", "ZunftTafel")  # Update 149: art/helferhof.py
	node.add_child(m)
	var body := StaticBody3D.new()
	node.add_child(body)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.9, 2.9, 0.4)
	cs.shape = bx
	cs.position = Vector3(0, 1.45, 0)
	body.add_child(cs)
	_lbl("ZUNFT", Vector3(0, 2.38, -0.15), 30, Color(1.0, 0.9, 0.6))
	for i in ROLLEN.size():
		var x := -0.95 + i * 0.633
		var em := MeshInstance3D.new()
		em.mesh = main.glb_mesh(GLB, "Emblem_" + ROLLEN[i])
		em.position = Vector3(x, 1.95, -0.185)  # vor dem Wappen, sonst steckt das Zeichen darin
		em.rotation.y = PI
		em.scale = Vector3.ONE * 3.5
		node.add_child(em)
		var zettel := MeshInstance3D.new()  # jeder Beruf hat einen gleich großen Zettel
		var bm := BoxMesh.new()
		bm.size = Vector3(0.6, 0.52, 0.02)
		zettel.mesh = bm
		zettel.material_override = main.schrift.papier()
		zettel.position = Vector3(x, 1.36, -0.105)
		node.add_child(zettel)
		var l := _lbl("", Vector3(x, 1.36, -0.12), 72, Color(0.25, 0.14, 0.05))
		l.set_meta("schrift_frei", true)
		schilder.append(l)
	_platz()


func _lbl(t: String, pos: Vector3, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = t
	l.font_size = size
	l.pixel_size = 0.0045
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation.y = PI
	node.add_child(l)
	return l


## Platz im Camp nahe dem Lagerfeuer, Vorderseite zur Camp-Mitte
func _platz() -> void:
	if main.lager_platz(node, PLATZ):  # Update 132: fester Platz im Lagerplan
		return
	var c: Vector3 = main.CENTER
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var best := 1e9
	var wahl := c
	var dw := 0.0
	for abst in [9.0, 11.0, 13.0, 15.0, 18.0, 22.0]:
		for w in 24:
			var ang := w * TAU / 24.0 + 0.9
			var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
			p.y = 0
			node.position = p
			var zu: Vector3 = Vector3(c.x, 0, c.z) - p
			node.rotation.y = atan2(-zu.x, -zu.z)
			var s: float = main.stationen._treffer(node, alle, PLATZ).size() * 1000.0 + p.distance_to(c)
			if main.koehlerei and main.koehlerei.node and (main.koehlerei.node.global_transform * main.koehlerei.PLATZ).intersects(node.global_transform * PLATZ):
				s += 1000.0
			if s < best:
				best = s
				wahl = p
				dw = node.rotation.y
	node.position = wahl
	node.rotation.y = dw


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 6.0) or (platziert == 1 and platz_t > 9.5):
		platziert += 1
		_platz()
	if headless:
		return
	acc += delta
	if acc > 1.0:
		acc = 0.0
		_abzeichen()
		var s := str(main.prog.get("rol", {}))
		if s != sig:
			sig = s
			_tafel()
	if _schaut():
		_karte()


## Bester je Rolle (Name + Stufe), aus prog.rol
func _tafel() -> void:
	var rol: Dictionary = main.prog.get("rol", {})
	for i in ROLLEN.size():
		var k: String = ROLLEN[i]
		var bn := ""
		var bx := 0.0
		for nm in rol:
			var x := float((rol[nm] as Dictionary).get(k, 0.0))
			if x > bx:
				bx = x
				bn = str(nm)
		var lv := mini(main.ROLE_MAX, int(sqrt(bx / 4.0)))
		(schilder[i] as Label3D).text = "%s\n%s" % [rolle_name(k).to_upper(), ("%s\n%s %d" % [bn, stufe_name(lv), lv]) if bn != "" and lv > 0 else "noch\nfrei"]
		_passend(schilder[i])


## So groß, wie es auf den Zettel passt
func _passend(l: Label3D) -> void:
	var gr: Vector2 = l.font.get_multiline_string_size(tr(l.text), HORIZONTAL_ALIGNMENT_CENTER, -1, l.font_size) if l.font else Vector2(400, 300)
	l.pixel_size = minf(0.54 / maxf(1.0, gr.x), 0.46 / maxf(1.0, gr.y))


## Hauptrolle eines Spielers: [rolle, stufe] oder [] (noch keine Stufe)
func hauptrolle(peer: int) -> Array:
	var best := []
	var bl := 0
	for k in ROLLEN:
		var l: int = main.role_lvl(peer, k)
		if l > bl:
			bl = l
			best = [k, stufe(l)]
	return best


## Abzeichen vorn links am Hemd (jede Sekunde geprüft, nur bei Änderung neu gebaut)
func _abzeichen() -> void:
	if main.players_node == null:
		return
	for p in main.players_node.get_children():
		var hr := hauptrolle(int(p.peer_id))
		var jacke: bool = BAU.L.wert(p.aussehen, "ja") > 0
		var s := str(hr) + str(jacke)
		var alt: Array = abz.get(p, ["", null])
		if alt[0] == s and (alt[1] == null or is_instance_valid(alt[1])):
			continue
		if alt[1] != null and is_instance_valid(alt[1]):
			(alt[1] as Node).queue_free()
		abz[p] = [s, null]
		if hr.is_empty() or p.model == null:
			continue
		var bb: AABB = main.glb_mesh("res://models/holzfaeller.glb", "Torso").get_aabb()
		var a := Node3D.new()
		a.name = "Abzeichen"
		p.am_rumpf(a, Vector3(bb.position.x + bb.size.x * 0.3, bb.position.y + bb.size.y * 0.7, bb.position.z - (0.05 if jacke else 0.012)))
		a.scale = Vector3.ONE * 1.15
		p.model.add_child(a)
		var sch := MeshInstance3D.new()
		sch.mesh = main.glb_mesh(GLB, "Abzeichen")
		var mt := StandardMaterial3D.new()
		var col: Color = STUFEN[int(hr[1])][2]
		mt.albedo_color = col
		mt.metallic = 0.6 if int(hr[1]) > 0 else 0.0
		mt.roughness = 0.4
		if int(hr[1]) >= 4:  # Legende leuchtet
			mt.emission_enabled = true
			mt.emission = col
			mt.emission_energy_multiplier = 1.2
		sch.material_override = mt
		a.add_child(sch)
		var em := MeshInstance3D.new()
		em.mesh = main.glb_mesh(GLB, "Emblem_" + str(hr[0]))
		em.position = Vector3(0, 0.01, -0.01)
		a.add_child(em)
		abz[p] = [s, a]


func _schaut() -> bool:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	var ziel: Vector3 = node.global_transform * Vector3(0, 1.75, 0)
	if main._flat(lp.global_position).distance_to(main._flat(ziel)) > 7.0:
		return false
	return (-lp.cam.global_transform.basis.z).dot((ziel - lp.cam.global_position).normalized()) > 0.8


func _karte() -> void:
	var st = main.stationen
	if st == null:
		return
	var me: int = main._my_id()
	var d: Dictionary = main.prog.get("zunft", {}).get(main._pname(me), {})
	var heute: bool = str(d.get("tag", "")) == _tag()
	var s := "[b]Zünfte[/b]  ·  deine Karriere\n"
	for k in ROLLEN:
		var lv: int = main.role_lvl(me, k)
		var a := aufgabe(k, lv)
		var p := float(d.get("p", {}).get(k, 0.0)) if heute else 0.0
		var ok := heute and bool(d.get("ok", {}).get(k, false))
		var je := 3 if k == "angler" else 1  # ein Fisch zählt 3 Punkte (siehe aufgabe)
		var nxt := ""
		var sti := stufe(lv)
		if sti < STUFEN.size() - 1 and not main.mobile:  # am Handy deckte die lange Karte die Knöpfe zu
			nxt = "  (%s ab %d)" % [STUFEN[sti + 1][1], int(STUFEN[sti + 1][0])]
		s += "[b]%s[/b]: %s %d%s\n   Heute: %s  %s\n" % [rolle_name(k), stufe_name(lv), lv, nxt, a[1], "[b]geschafft[/b]" if ok else "%d / %d" % [int(p) / je, int(a[0]) / je]]
	s += "[color=#6b4a1e]Das Abzeichen am Hemd zeigt deine beste Rolle.[/color]"
	st.fremd = [node.global_transform * Vector3(1.7, 2.0, 0), main.icon_tex("tool2"), s]


## Prüf-Hilfe (--u113check)
func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)
