extends Node
## Update 125 Museum: ein offenes Steinhaus im Camp. Drei Sammlungen, alles sichtbar in der Welt:
## - Fossilien & Steine (Vitrine links) und Fundstücke (Vitrine rechts): beim Kurator oder an der Vitrine [E] spenden.
##   Jedes Stück liegt dann unter Glas, Lücken sind dunkle Schatten mit "???"-Schild.
## - Seltene Hölzer (Wand hinten): Holzscheiben füllen sich von allein, sobald ihr die Sorte das erste Mal fällt.
## - Besucher schlendern durch und schauen sich die Stücke an (mehr Stücke = mehr Besucher).
## - Jede vollständige Sammlung: +5 % Geld fürs Team für immer. Jede Spende: Finderlohn.
## Daten: main.prog.museum {stuecke: [item, ...]}. Hölzer aus main.prog.book ("holz_<zone>").

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const PLATZ := AABB(Vector3(-6.3, 0.1, -7.0), Vector3(12.6, 4.6, 12.2))  # Haus + Platz vor dem Eingang (-Z)
const SAMMLUNGEN := {
	"fossil": {"name": "Fossilien & Steine", "stuecke": ["fossil", "bernstein", "obsidian", "kristall", "eiskristall", "relikt"]},
	"fund": {"name": "Fundstücke", "stuecke": ["ente", "sporen", "goldpilz", "juwel", "seite"]},
	"holz": {"name": "Seltene Hölzer", "stuecke": ["Ebenholz", "Glutholz", "Kristallholz", "Mondholz", "Goldholz", "Sternholz", "Prismenholz", "Uraltholz"]},
}
const MODELL := {"fossil": ["inseln", "FossilItem", 0.9], "bernstein": ["minen", "ItemBernstein", 1.6], "obsidian": ["vulkan", "Obsidian", 0.75],
	"kristall": ["minen", "ItemKristall", 1.2], "eiskristall": ["inseln", "Eiskristall", 1.0], "relikt": ["minen", "ItemRelikt", 1.2],
	"ente": ["auftraege", "Ente", 0.6], "sporen": ["inseln", "Sporen", 0.8], "goldpilz": ["welt", "Goldpilz", 0.9], "juwel": ["fruechte", "Juwel", 0.85]}
const WO := {"fossil": "Versteinerter Wald (Insel)", "bernstein": "Minen", "obsidian": "Vulkan", "kristall": "Minen, Kristall-Adern",
	"eiskristall": "Schnee-Berg (Insel)", "relikt": "Minen, Zwergen-Gruft", "ente": "Angeln", "sporen": "Riesenpilz-Wald (Insel)",
	"goldpilz": "selten im Wald", "juwel": "Tempel und Steinbäume", "seite": "Opas Tagebuch-Seiten im Wald"}
const BONUS_JE := 0.05
const LOHN := 1.5
const KURATOR := Vector3(0, 0, 4.05)
const GANG := [Vector3(-3.2, 0, -2.0), Vector3(-3.2, 0, 0.5), Vector3(-3.2, 0, 2.2), Vector3(3.2, 0, -1.4), Vector3(3.2, 0, 1.2),
	Vector3(-2.2, 0, 2.4), Vector3(2.2, 0, 2.4), Vector3(0, 0, -2.5), Vector3(-1.0, 0, 0.0), Vector3(1.2, 0, -0.8)]

var node: Node3D
var innen: Node3D
var slots := {}            # stück -> {n: Node3D, mesh: MeshInstance3D, schild: Label3D, pos: Vector3 (lokal)}
var kurator: Dictionary = {}
var besucher: Array = []   # [{n, ziel, warte, blick}]
var holz_zone := {}        # Holzname -> Zone
var sig := ""
var schatten: Material
var platz_t := 0.0
var platziert := 0
var karte_t := 0.0


func stuecke() -> Array:
	return main.prog.get("museum", {}).get("stuecke", [])


func hat_stueck(k: String) -> bool:
	if holz_zone.has(k):
		return main.prog.get("book", {}).has("holz_%d" % int(holz_zone[k]))
	return k in stuecke()


func anzahl(sm: String) -> int:
	var n := 0
	for k in SAMMLUNGEN[sm].stuecke:
		if hat_stueck(k):
			n += 1
	return n


func voll(sm: String) -> bool:
	return anzahl(sm) == SAMMLUNGEN[sm].stuecke.size()


func bonus() -> float:
	var b := 0.0
	for sm in SAMMLUNGEN:
		if voll(sm):
			b += BONUS_JE
	return b


func gesamt() -> int:
	var n := 0
	for sm in SAMMLUNGEN:
		n += anzahl(sm)
	return n


## Was kann der eigene Spieler gerade spenden? (Rucksack + Regal)
func spendbar_lokal() -> Array:
	var out := []
	for sm in ["fossil", "fund"]:
		for k in SAMMLUNGEN[sm].stuecke:
			if not hat_stueck(k) and int(main.my_inv.get(k, 0)) + int(main.prog.get("regal", {}).get(k, 0)) > 0:
				out.append(k)
	return out


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_spenden() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var m: Dictionary = main.prog.get("museum", {})
	var liste: Array = m.get("stuecke", [])
	var neu := []
	var lohn := 0.0
	for sm in ["fossil", "fund"]:
		var war_voll := voll(sm)
		for k in SAMMLUNGEN[sm].stuecke:
			if k in liste or main.hat(s, k) <= 0:
				continue
			main.nimm(s, k, 1)
			liste.append(k)
			neu.append(k)
			lohn += main.item_value(k) * LOHN
		m["stuecke"] = liste
		main.prog["museum"] = m
		if not war_voll and voll(sm):
			main._send_team(0, "MUSEUM: Die Sammlung \"%s\" ist komplett! +5 %% Geld fürs Team, für immer." % SAMMLUNGEN[sm].name)
	if neu.is_empty():
		main._tell(s, "Kurator: \"Davon haben wir schon eins. Bring mir etwas Neues!\"")
		return
	main.money += lohn
	main._send_inv(s)
	main.sync_prog.rpc(main.prog)
	spende_fx.rpc(neu, main._pname(s))
	main._tell(s, "Kurator: \"Wunderbar! Das kommt sofort in die Vitrine.\"  Finderlohn: %s" % main.fmt(lohn))
	fk.ereignis(s, "spende")


@rpc("authority", "call_local", "reliable")
func spende_fx(neu: Array, wer: String) -> void:
	if headless or node == null:
		return
	_auffrischen()
	for k in neu:
		if slots.has(k):
			var sl: Dictionary = slots[k]
			var mi: Node3D = sl.n
			var p: Vector3 = mi.global_position
			main.chips(p + Vector3(0, 0.3, 0), Color(1, 0.85, 0.4), 10)
			main.float_text(p + Vector3(0, 1.0, 0), str(main.ITEMS.get(k, {}).get("name", k)), Color(1, 0.85, 0.4), 52)
			mi.scale = Vector3.ONE * 0.1
			mi.create_tween().tween_property(mi, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.play_sfx("fanfare", node.global_position + Vector3(0, 1.5, 0), -4.0)
	if not kurator.is_empty():
		_sagen(kurator, "Danke, %s! Ein Prachtstück!" % wer)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	for i in main.ZONES.size():
		var z: Dictionary = main.ZONES[i]
		if z.has("wood") and z.wood in SAMMLUNGEN.holz.stuecke:
			holz_zone[z.wood] = i
	node = Node3D.new()
	node.name = "Museum"
	main.add_child(node)
	var stein := Color(0.78, 0.74, 0.66)
	var dunkel := Color(0.55, 0.5, 0.44)
	var holz := Color(0.55, 0.36, 0.2)
	var dach := Color(0.62, 0.28, 0.2)
	fk.kiste(node, Vector3(11.4, 0.06, 9.7), Vector3(0, 0.03, -0.15), dunkel)  # Boden zwischen den Wänden
	innen = Node3D.new()  # alles, was auf dem Boden steht
	innen.position.y = 0.06
	node.add_child(innen)
	fk.kiste(node, Vector3(12.0, 4.2, 0.3), Vector3(0, 2.1, 4.85), stein)  # Rückwand
	fk.kiste(node, Vector3(0.3, 4.2, 9.7), Vector3(-5.85, 2.1, -0.15), stein)
	fk.kiste(node, Vector3(0.3, 4.2, 9.7), Vector3(5.85, 2.1, -0.15), stein)
	for x in [-4.5, -2.2, 2.2, 4.5]:  # Säulen vorn, Eingang in der Mitte
		fk.rolle(node, 0.32, 3.38, Vector3(x, 1.87, -4.6), stein, 8)
		fk.kiste(node, Vector3(0.8, 0.12, 0.8), Vector3(x, 0.12, -4.6), dunkel)
	fk.kiste(node, Vector3(11.4, 0.64, 0.8), Vector3(0, 3.88, -4.6), dunkel)  # Balken über den Säulen
	fk.kiste(node, Vector3(12.8, 0.36, 10.8), Vector3(0, 4.38, -0.2), dach)
	fk.kiste(node, Vector3(10.8, 0.5, 8.8), Vector3(0, 4.81, -0.2), dach)
	fk.kiste(node, Vector3(8.0, 0.45, 6.4), Vector3(0, 5.285, -0.2), dach)
	fk.schild(node, "MUSEUM", Vector3(0, 3.88, -5.01), 64, Color(0.3, 0.2, 0.1))
	# Vitrinen links (Fossilien) und rechts (Fundstücke), Glas oben drauf
	for seite in [-1, 1]:
		var x: float = 4.6 * seite
		fk.kiste(innen, Vector3(1.2, 0.9, 6.0), Vector3(x, 0.45, 0.2), holz)
		var g = fk.kiste(innen, Vector3(1.1, 0.7, 5.9), Vector3(x, 1.25, 0.2), Color.WHITE)
		g.material_override = fk.glas()
		g.name = "Glas"
		fk.kiste(innen, Vector3(1.2, 0.06, 6.0), Vector3(x, 1.63, 0.2), holz)  # Rahmen oben
	fk.kiste(node, Vector3(7.6, 0.08, 0.4), Vector3(0, 0.94, 4.5), holz)  # Holz-Regale an der Rückwand
	fk.kiste(node, Vector3(7.6, 0.08, 0.4), Vector3(0, 2.14, 4.5), holz)
	fk.kiste(innen, Vector3(1.6, 1.0, 0.7), Vector3(0, 0.5, 3.2), holz)  # Pult des Kurators
	fk.schild(node, "FOSSILIEN & STEINE", Vector3(-5.69, 2.75, 0.2), 30, Color(0.3, 0.2, 0.1), PI / 2)
	fk.schild(node, "FUNDSTÜCKE", Vector3(5.69, 2.75, 0.2), 30, Color(0.3, 0.2, 0.1), -PI / 2)
	fk.schild(node, "SELTENE HÖLZER", Vector3(0, 3.5, 4.69), 34, Color(0.3, 0.2, 0.1), PI)
	fk.kollision(node, [[Vector3(12.0, 4.2, 0.3), Vector3(0, 2.1, 4.85)], [Vector3(0.3, 4.2, 9.7), Vector3(-5.85, 2.1, -0.15)],
		[Vector3(0.3, 4.2, 9.7), Vector3(5.85, 2.1, -0.15)], [Vector3(1.2, 1.6, 6.0), Vector3(-4.6, 0.8, 0.2)], [Vector3(1.2, 1.6, 6.0), Vector3(4.6, 0.8, 0.2)],
		[Vector3(1.6, 1.0, 0.7), Vector3(0, 0.5, 3.2)], [Vector3(0.64, 3.6, 0.64), Vector3(-4.5, 1.8, -4.6)], [Vector3(0.64, 3.6, 0.64), Vector3(-2.2, 1.8, -4.6)],
		[Vector3(0.64, 3.6, 0.64), Vector3(2.2, 1.8, -4.6)], [Vector3(0.64, 3.6, 0.64), Vector3(4.5, 1.8, -4.6)], [Vector3(12.8, 1.4, 10.8), Vector3(0, 4.9, -0.2)]])
	schatten = StandardMaterial3D.new()
	schatten.albedo_color = Color(0.1, 0.09, 0.08, 0.55)
	schatten.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	schatten.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slots()
	kurator = _figur("kunden", "Kunde2", KURATOR, 0.0)
	for i in 4:
		var b := _figur("kunden", "Kunde%d" % [0, 1, 3, 4][i], GANG[i * 2], 0.0)
		b["ziel"] = GANG[i * 2]
		b["warte"] = randf_range(1.0, 5.0)
		b["blick"] = 0.0
		besucher.append(b)
	_platz()
	_auffrischen()


func _slots() -> void:
	var fos: Array = SAMMLUNGEN.fossil.stuecke
	for i in fos.size():
		_slot(fos[i], Vector3(-4.6, 0.9, -2.3 + i * 1.0), PI / 2)
	var fund: Array = SAMMLUNGEN.fund.stuecke
	for i in fund.size():
		_slot(fund[i], Vector3(4.6, 0.9, -2.2 + i * 1.2), -PI / 2)
	var hz: Array = SAMMLUNGEN.holz.stuecke
	for i in hz.size():
		var p := Vector3(-2.85 + (i % 4) * 1.9, 1.42 if i < 4 else 2.62, 4.42)
		var st := Node3D.new()
		st.position = p
		node.add_child(st)
		var zone: int = int(holz_zone.get(hz[i], 1))
		var bark: Color = main.ZONES[zone].get("bark", Color(0.5, 0.35, 0.2))
		var scheibe = fk.rolle(st, 0.42, 0.14, Vector3.ZERO, bark, 9, Vector3(PI / 2, 0, 0))
		fk.rolle(st, 0.32, 0.02, Vector3(0, 0, -0.085), bark.lightened(0.35), 9, Vector3(PI / 2, 0, 0))  # helles Kernholz vorn
		var l = fk.schild(node, "???", p + Vector3(0, -0.55, -0.18), 16, Color(0.3, 0.2, 0.1))
		slots[hz[i]] = {"n": st, "mesh": scheibe, "schild": l, "pos": p, "holz": true}


func _slot(k: String, p: Vector3, ry: float) -> void:
	var st := Node3D.new()
	st.position = p
	innen.add_child(st)
	var mi: MeshInstance3D
	if k == "seite":  # Tagebuch-Seite: aufgeschlagenes Papier
		mi = fk.kiste(st, Vector3(0.42, 0.02, 0.56), Vector3(0, 0.03, 0), Color(0.93, 0.85, 0.65), Vector3(0, 0.3, 0))
		fk.kiste(st, Vector3(0.3, 0.005, 0.04), Vector3(0, 0.045, -0.1), Color(0.35, 0.25, 0.15), Vector3(0, 0.3, 0))
	else:
		var md: Array = MODELL[k]
		mi = fk.teil(st, md[0], md[1], Vector3(0, 0.02, 0), randf() * TAU, float(md[2]) * 0.5)
	# Schild vorn an der Vitrine, zum Gang hin
	var aussen := Vector3(0.61 * (-1.0 if p.x > 0 else 1.0), -0.5, 0)
	var l = fk.schild(innen, "???", p + aussen, 14, Color(0.95, 0.88, 0.7), ry)
	l.modulate = Color(0.95, 0.88, 0.7)
	slots[k] = {"n": st, "mesh": mi, "schild": l, "pos": p}


func _figur(glb: String, mesh: String, pos: Vector3, ry: float) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	innen.add_child(n)
	var k = fk.teil(n, glb, mesh, Vector3.ZERO)
	return {"n": n, "k": k, "blase": fk.blase(n, 2.3), "ruf": 0.0}


func _sagen(f: Dictionary, text: String) -> void:
	if f.is_empty() or headless:
		return
	(f.blase as Label3D).text = text
	f.ruf = 4.5


func _platz() -> void:
	fk.platz(node, PLATZ, [26.0, 30.0, 34.0, 38.0, 43.0, 48.0, 54.0], platziert >= 2)


func _auffrischen() -> void:
	if node == null:
		return
	for k in slots:
		var sl: Dictionary = slots[k]
		var da := hat_stueck(k)
		var mi: MeshInstance3D = sl.mesh
		if sl.get("holz", false):
			mi.material_override = fk.mat(main.ZONES[int(holz_zone.get(k, 1))].get("bark", Color.BROWN)) if da else fk.mat(Color(0.25, 0.23, 0.21))
			(sl.n as Node3D).get_child(1).visible = da
			(sl.schild as Label3D).text = k if da else "???"
		else:
			mi.material_override = null if da else schatten
			if k == "seite":
				mi.material_override = fk.mat(Color(0.93, 0.85, 0.65)) if da else schatten
				(sl.n as Node3D).get_child(1).visible = da
			(sl.schild as Label3D).text = str(main.ITEMS.get(k, {}).get("name", k)) if da else "???"
	var n := gesamt()
	for i in besucher.size():  # mehr Stücke = mehr Besucher
		(besucher[i].n as Node3D).visible = i < 1 + n / 5


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 10.0) or (platziert == 1 and platz_t > 12.5):  # nach Holzhof, Kurs, Affen-Stand
		platziert += 1
		_platz()
	if headless:
		return
	var s := str(main.prog.get("museum", {})) + str(main.prog.get("book", {}).size())
	if s != sig:
		sig = s
		_auffrischen()
	if not fk.nah(node, 45.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	for k in slots:  # Stücke drehen sich langsam unter dem Glas
		var sl: Dictionary = slots[k]
		if not sl.get("holz", false) and hat_stueck(k):
			(sl.n as Node3D).rotation.y = t * 0.4 + float(sl.pos.z)
	_besucher(delta)
	for f in [kurator] + besucher:
		f.ruf = maxf(0.0, float(f.ruf) - delta)
		(f.blase as Label3D).visible = float(f.ruf) > 0.0
	karte_t -= delta
	var ziel := _ziel()
	if ziel != "":
		_karte(ziel)
	elif fk.nah(node, 6.0) and karte_t <= 0.0 and kurator.ruf <= 0.0 and randf() < 0.01:
		karte_t = 30.0
		_sagen(kurator, "Willkommen im Museum! Bring mir Fundstücke, ich stelle sie aus.")


func _besucher(delta: float) -> void:
	for b in besucher:
		var n: Node3D = b.n
		if not n.visible:
			continue
		var d: Vector3 = b.ziel - n.position
		d.y = 0
		if d.length() > 0.08:
			var schritt: Vector3 = d.normalized() * minf(d.length(), delta * 0.9)
			n.position += schritt
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 6.0))
			(b.k as Node3D).position.y = absf(sin(Time.get_ticks_msec() * 0.008)) * 0.05
			continue
		(b.k as Node3D).position.y = 0.0
		n.rotation.y = lerp_angle(n.rotation.y, float(b.blick), minf(1.0, delta * 3.0))
		b.warte = float(b.warte) - delta
		if b.warte <= 0.0:  # nächstes Stück anschauen
			var p: Vector3 = GANG[randi() % GANG.size()]
			b.ziel = p + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
			b.warte = randf_range(4.0, 9.0)
			b.blick = PI / 2 if p.x < -3.0 else (-PI / 2 if p.x > 3.0 else PI)  # zur Vitrine oder zur Holz-Wand
			if randf() < 0.25:
				_sagen(b, ["Oh, wie alt das wohl ist?", "Schau mal, die Ente!", "So ein schönes Holz!", "Da fehlt noch was.", "Toll, oder?"][randi() % 5])


## Welches Ding schaut der eigene Spieler an? "kurator", ein Stück-Name oder ""
func _ziel() -> String:
	if node == null:
		return ""
	if fk.schaut(node.global_transform * (KURATOR + Vector3(0, 1.2, 0)), 4.5, 0.9):
		return "kurator"
	var best := ""
	var bd := 0.0
	for k in slots:
		var wp: Vector3 = node.global_transform * (slots[k].pos as Vector3)
		if fk.schaut(wp, 3.2, 0.93):
			var lp = main.local_player
			var dd: float = (-lp.cam.global_transform.basis.z).dot((wp - lp.cam.global_position).normalized())
			if dd > bd:
				bd = dd
				best = k
	return best


func target(_pos: Vector3) -> Array:
	var z := _ziel()
	if z == "" or (z != "kurator" and SAMMLUNGEN.holz.stuecke.has(z)):
		return []
	return ["spenden"]


func prompt(_t: Array) -> String:
	var sp := spendbar_lokal()
	return "[E] %d Stück%s spenden" % [sp.size(), "" if sp.size() == 1 else "e"] if not sp.is_empty() else "[E] Museum: nichts Neues dabei"


func use(_t: Array) -> void:
	if spendbar_lokal().is_empty():
		_sagen(kurator, "Hast du nichts Neues dabei? Die Schilder zeigen, was noch fehlt.")
		return
	req_spenden.rpc_id(1)


func _karte(z: String) -> void:
	var s := ""
	if z == "kurator":
		s = "[b]Museum[/b]  ·  %d von %d Stücken\n" % [gesamt(), _alle()]
		for sm in SAMMLUNGEN:
			s += "%s: [b]%d / %d[/b]%s\n" % [SAMMLUNGEN[sm].name, anzahl(sm), SAMMLUNGEN[sm].stuecke.size(), "  (+5 % Geld)" if voll(sm) else ""]
		s += "[color=#6b4a1e]Spenden gibt Finderlohn. Jede volle Sammlung: +5 % Geld fürs Team.[/color]"
		fk.karte(node.global_transform * (KURATOR + Vector3(1.4, 1.6, 0)), "item_fossil", s)
		return
	var holz: bool = SAMMLUNGEN.holz.stuecke.has(z)
	var nm: String = z if holz else str(main.ITEMS.get(z, {}).get("name", z))
	if hat_stueck(z):
		s = "[b]%s[/b]  ·  ausgestellt" % nm
	else:
		s = "[b]Hier fehlt noch etwas[/b]\n%s\nZu finden: %s" % [nm if holz else "???", ("Fäll einmal einen Baum dieser Sorte" if holz else str(WO.get(z, "im Dschungel")))]
		if not holz and spendbar_lokal().has(z):
			s += "\n[color=#2e7d32]Du hast es dabei! [E] spenden[/color]"
	var sm2 := "holz" if holz else ("fossil" if SAMMLUNGEN.fossil.stuecke.has(z) else "fund")
	s += "\n[color=#6b4a1e]%s: %d / %d[/color]" % [SAMMLUNGEN[sm2].name, anzahl(sm2), SAMMLUNGEN[sm2].stuecke.size()]
	fk.karte(node.global_transform * ((slots[z].pos as Vector3) + Vector3(0, 0.9, 0)), "item_fossil" if not holz else "st_holzlager", s)


func _alle() -> int:
	var n := 0
	for sm in SAMMLUNGEN:
		n += SAMMLUNGEN[sm].stuecke.size()
	return n


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("museum", null)
	var geld: float = main.money
	main.prog.erase("museum")
	var inv_alt: Dictionary = main.inv.get(1, {}).duplicate()
	main._give(1, "fossil", 1)
	main._give(1, "bernstein", 2)
	req_spenden()
	var n1 := stuecke().size()  # andere Selbsttests können schon Funde (z. B. Eiskristall) gegeben haben
	if not ("fossil" in stuecke() and "bernstein" in stuecke()) or main.hat(1, "bernstein") < 1 or main.money <= geld:
		f.append("museum spende %s %d" % [str(stuecke()), main.hat(1, "bernstein")])
	req_spenden()  # doppelt: nichts Neues
	if stuecke().size() != n1:
		f.append("museum doppelt")
	if bonus() != 0.0:
		f.append("museum bonus zu früh")
	main.prog.museum.stuecke = SAMMLUNGEN.fossil.stuecke.duplicate()
	if absf(bonus() - BONUS_JE) > 0.001 or not voll("fossil") or voll("fund"):
		f.append("museum bonus %.2f" % bonus())
	if holz_zone.size() != SAMMLUNGEN.holz.stuecke.size():
		f.append("museum hoelzer %d" % holz_zone.size())
	main.inv[1] = inv_alt
	main.money = geld
	if alt == null:
		main.prog.erase("museum")
	else:
		main.prog["museum"] = alt
	return f


func innen_check() -> Array:
	return fk.innen(node, ["Glas"])


func posen() -> void:
	var ma = main
	var n: Node3D = node
	ma.shot_posen.append(["museum", func():
		ma.prog["museum"] = {"stuecke": ["fossil", "bernstein", "obsidian", "ente", "juwel"]}
		ma._pose(n.global_transform * Vector3(1.5, 0.5, -12.0), n.global_transform * Vector3(0, 2.0, 0), 0.0)])
	ma.shot_posen.append(["museum_innen", func():
		_sagen(besucher[0], "Schau mal, die Ente!")
		ma._pose(n.global_transform * Vector3(0, 0.5, -3.8), n.global_transform * Vector3(-4.6, 1.0, 0.5), -0.25)])
	ma.shot_posen.append(["museum_hoelzer", func(): ma._pose(n.global_transform * Vector3(0.5, 0.5, 0.8), n.global_transform * Vector3(0, 2.0, 4.4), 0.05)])
