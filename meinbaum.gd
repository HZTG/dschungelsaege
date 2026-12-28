extends Node
## Update 102 (Adrian 21:27: "jeder spieler seinen eigenen ... der dadurch wächst durch diese upgrades und die upgrades
## sollen im baum angezeigt werden in einem ast oder angedeutet vieleicht mit chrystallen"; Karte: Team kauft, Baum zeigt deins).
## Neben dem Talent-Baum steht für jeden Spieler ein eigener Baum. Jede Station (Upgrade-Gruppe) ist ein Ast,
## jedes Upgrade, das DU in der Baumeister-Hütte kaufst, lässt dort Kristalle in der Farbe der Gruppe wachsen.
## Der ganze Baum wird mit deinen Käufen größer. Daten: main.prog.upg_von {Name: {Upgrade: Stufen}} (Host zählt in req_upg).
## Update 132 (Designer: "Die Upgrade-Bäume sind hässlich"): echter Zauberbaum (art/upgbaum.py) mit dickem Stamm,
## Wurzeln und geschwungenen Ästen. Jedes Upgrade hängt an seinem Ast: gekauft = leuchtende Frucht (wächst mit
## den Stufen), kaufbar = offene Blüte mit glimmendem Kern, gesperrt = geschlossene Knospe. Kauf: Knospe platzt zur Frucht.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/talentbaum.glb"  # Schild
const UGLB := "res://models/upgbaum.glb"
const PLAETZE := 4
const PLATZ := AABB(Vector3(-3.8, 0.1, -2.6), Vector3(7.6, 10.2, 5.6))  # Update 132: Zauberbaum bei voller Größe (x1.25) + Schild
## Aufhänge-Punkte je Gruppe (main.UPG_CATS) und Upgrade (Reihenfolge wie main.UPGRADES), Ausgabe von art/upgbaum.py
const ANKER_UPG := [[Vector3(-0.71, 1.874, -0.147), Vector3(-1.152, 1.986, 0.074), Vector3(-1.507, 2.101, -0.259), Vector3(-1.922, 2.243, -0.035), Vector3(-2.228, 2.439, -0.36)], [Vector3(0.904, 1.874, 0.13), Vector3(1.268, 1.986, -0.204), Vector3(1.702, 2.101, 0.018), Vector3(2.038, 2.243, -0.312), Vector3(2.422, 2.439, -0.083)], [Vector3(-0.666, 3.234, -0.3), Vector3(-1.17, 3.37, -0.112), Vector3(-1.359, 3.506, -0.608), Vector3(-1.838, 3.667, -0.41), Vector3(-1.984, 3.877, -0.886)], [Vector3(0.73, 3.234, 0.044), Vector3(0.928, 3.37, -0.456), Vector3(1.423, 3.506, -0.265), Vector3(1.596, 3.667, -0.753), Vector3(2.048, 3.877, -0.543)], [Vector3(-0.489, 4.524, -0.406), Vector3(-1.063, 4.676, -0.33), Vector3(-1.041, 4.826, -0.903), Vector3(-1.595, 4.999, -0.809), Vector3(-1.539, 5.219, -1.351)], [Vector3(0.621, 4.524, -0.079), Vector3(0.606, 4.676, -0.657), Vector3(1.174, 4.826, -0.576), Vector3(1.138, 4.999, -1.136), Vector3(1.671, 5.219, -1.024)], [Vector3(0.238, 5.377, -0.71), Vector3(-0.298, 5.513, -0.993), Vector3(0.238, 5.655, -1.267), Vector3(-0.298, 5.816, -1.527), Vector3(0.238, 6.008, -1.769)]]
const STIEL := [0.12, 0.34]  # abwechselnd kurz / lang, damit Nachbarn nicht aneinander stoßen (art/upgbaum.py prüft das)
const FARBE := [Color(0.95, 0.35, 0.25), Color(0.35, 0.85, 0.4), Color(1.0, 0.75, 0.2), Color(0.35, 0.7, 1.0),
	Color(0.85, 0.45, 1.0), Color(1.0, 0.55, 0.8), Color(0.95, 0.95, 0.85)]  # je main.UPG_CATS

var baeume: Array = []   # [{node, baum, schild: Label3D, aeste: [Node3D], name}]
var mats: Array = []
var matt: Array = []  # Knospen-Spitzen: Gruppenfarbe ohne Leuchten
var sig := ""
var acc := 0.0
var platz_t := 0.0
var platziert := 0
var ziel := -1


func von(name: String) -> Dictionary:
	return main.prog.get("upg_von", {}).get(name, {})


## Host: ein Kauf von name zählt für seinen Baum
func gekauft(name: String, k: String) -> void:
	var alle: Dictionary = main.prog.get("upg_von", {})
	var m: Dictionary = alle.get(name, {})
	m[k] = int(m.get(k, 0)) + 1
	alle[name] = m
	main.prog.upg_von = alle


## Alte Spielstände: was schon gekauft ist, gehört erst mal dem Host
func migrieren(host_name: String) -> void:
	if main.prog.has("upg_von") or main.prog.get("upg", {}).is_empty():
		return
	main.prog.upg_von = {host_name: (main.prog.upg as Dictionary).duplicate()}


func summe(name: String) -> Array:
	var je := []
	je.resize(main.UPG_CATS.size())
	je.fill(0)
	var m := von(name)
	for k in m:
		if main.UPGRADES.has(k):
			je[int(main.UPGRADES[k][0])] += int(m[k])
	return je


func bauen() -> void:
	for c in FARBE:
		var m := StandardMaterial3D.new()
		m.albedo_color = c.lerp(Color.WHITE, 0.15)
		m.metallic = 0.1
		m.roughness = 0.12
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.45
		mats.append(m)
		var mm := StandardMaterial3D.new()
		mm.albedo_color = c.darkened(0.35).lerp(Color(0.4, 0.45, 0.25), 0.35)
		mm.roughness = 0.8
		matt.append(mm)
	for i in PLAETZE:
		var n := Node3D.new()
		n.name = "MeinBaum%d" % i
		n.visible = false
		main.add_child(n)
		var b := Node3D.new()
		n.add_child(b)
		for teil in ["UpgStamm", "UpgKrone"] + range(main.UPG_CATS.size()).map(func(g): return "UpgAst%d" % g):
			var mi := MeshInstance3D.new()
			mi.mesh = main.glb_mesh(UGLB, teil)
			b.add_child(mi)
		var aeste := []
		for g in main.UPG_CATS.size():
			var a := Node3D.new()  # Anker am Ast-Ende, die Upgrades hängen entlang des Astes
			a.position = ANKER_UPG[g][-1]
			b.add_child(a)
			aeste.append(a)
		var body := StaticBody3D.new()  # nur der Stamm ist fest
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.45
		cyl.height = 3.0
		cs.shape = cyl
		cs.position = Vector3(0, 1.5, 0)
		body.add_child(cs)
		n.add_child(body)
		var sch := MeshInstance3D.new()
		sch.mesh = main.glb_mesh(GLB, "TalentSchild")
		sch.position = Vector3(0, 0, -2.3)
		sch.scale = Vector3.ONE * 0.85
		n.add_child(sch)
		var l := Label3D.new()
		l.font = main.font_bold
		l.position = Vector3(0, 0.89, -2.43)
		l.rotation.y = PI
		l.font_size = 34
		l.pixel_size = 0.0042
		l.modulate = Color(0.25, 0.14, 0.05)
		l.outline_size = 0
		n.add_child(l)
		baeume.append({"node": n, "baum": b, "schild": l, "aeste": aeste, "name": "", "juwelen": {}, "stufen": {}, "wer": ""})


func _namen() -> Array:
	var on := []
	for p in main.players_node.get_children():
		if "player_name" in p and str(p.player_name) != "" and not on.has(str(p.player_name)):
			on.append(str(p.player_name))
	on.sort()
	var off := []
	for n in main.prog.get("upg_von", {}):
		if not on.has(n):
			off.append(n)
	off.sort_custom(func(a, b): return _gesamt(a) > _gesamt(b))
	return (on + off).slice(0, PLAETZE)


func _gesamt(name: String) -> int:
	var n := 0
	for v in summe(name):
		n += v
	return n


func auffrischen() -> void:
	var namen := _namen()
	for i in baeume.size():
		var t: Dictionary = baeume[i]
		var name: String = namen[i] if i < namen.size() else ""
		t.name = name
		var je := summe(name)
		var ges := _gesamt(name) if name != "" else 0
		(t.baum as Node3D).scale = Vector3.ONE * (1.0 + 0.25 * minf(1.0, float(ges) / 80.0))  # Update 132: Zauberbaum ist schon groß
		var mein: bool = main.local_player != null and name == str(main.local_player.player_name)
		t.schild.text = ("%s\n%d Upgrades" % [name, ges]) if name != "" else "Freier Platz\nfür einen Freund"
		t.schild.modulate = Color(0.45, 0.22, 0.02) if mein else Color(0.25, 0.14, 0.05)
		var alt: Dictionary = t.get("stufen", {})
		var neu: Dictionary = von(name) if name != "" else {}
		t.juwelen = {}
		for g in t.aeste.size():
			_ast_fuellen(t, t.aeste[g], g, int(je[g]) if name != "" else 0, neu, alt if t.get("wer", "") == name else neu)
		t.stufen = neu.duplicate()
		t.wer = name


## Update 132: jedes Upgrade hängt an seinem Stiel unter dem Ast. Gekauft = leuchtende Frucht (je mehr Stufen, desto
## größer), kaufbar = Blüte, gesperrt = Knospe. Neu gekauft: die Frucht ploppt aus der Knospe, Funken und ein Lichtblitz.
func _ast_fuellen(t: Dictionary, a: Node3D, g: int, _n: int, stufen: Dictionary, alt: Dictionary) -> void:
	for c in a.get_children():
		c.queue_free()
	if headless:
		return
	var keys := []
	for k in main.UPGRADES:
		if int(main.UPGRADES[k][0]) == g:
			keys.append(k)
	var anker: Array = ANKER_UPG[g]
	for j in mini(keys.size(), anker.size()):  # shortcut: fünf Anker je Ast, mehr Upgrades brauchen neue aus art/upgbaum.py (geprüft in faehig.selbsttest)
		var k: String = keys[j]
		var lv := int(stufen.get(k, 0))
		var sitz := Node3D.new()  # pendelt am Aufhänge-Punkt
		sitz.position = (anker[j] as Vector3) - a.position
		sitz.set_meta("ph", float(g * 7 + j) * 1.3)
		a.add_child(sitz)
		var lang: float = STIEL[j % 2]
		var st := MeshInstance3D.new()
		st.mesh = main.glb_mesh(UGLB, "UpgStiel")
		st.scale = Vector3(1, lang, 1)
		sitz.add_child(st)
		var ding := Node3D.new()
		ding.position = Vector3(0, -lang, 0)
		ding.rotation.y = float(j) * 1.7
		sitz.add_child(ding)
		var gr := 1.0
		if lv > 0:
			gr = 0.8 + 0.5 * minf(1.0, float(lv) / float(maxi(1, int(main.UPGRADES[k][4]))))
			_teil(ding, "UpgKappe", null)
			_teil(ding, "UpgFrucht", mats[g])
		elif main.upg_lock(k) == "":
			_teil(ding, "UpgBluete", null)
			_teil(ding, "UpgKern", mats[g])
		else:
			gr = 0.85
			_teil(ding, "UpgKnospe", null)
			_teil(ding, "UpgKnospeKern", matt[g])
		ding.scale = Vector3.ONE * gr
		ding.set_meta("s", gr)
		t.juwelen[k] = ding
		if lv > int(alt.get(k, 0)):  # gerade gekauft: Frucht ploppt auf, Funken und Lichtblitz
			_kauf_fx(ding, gr, g)


func _teil(an: Node3D, mesh: String, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(UGLB, mesh)
	mi.material_override = m
	an.add_child(mi)


func _kauf_fx(ding: Node3D, gr: float, g: int) -> void:
	ding.scale = Vector3.ONE * gr * 0.2
	var tw := ding.create_tween()
	tw.tween_property(ding, "scale", Vector3.ONE * gr * 1.45, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ding, "scale", Vector3.ONE * gr, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var p: Vector3 = ding.global_position + Vector3(0, -0.25, 0)
	main.chips(p, FARBE[g], 14)
	main.chips(p + Vector3(0, 0.3, 0), Color(0.45, 0.75, 0.3), 8)  # Knospen-Blätter fliegen weg
	main.play_sfx("pop", p, -4.0, 1.1)
	var li := OmniLight3D.new()
	li.light_color = FARBE[g]
	li.omni_range = 3.0
	li.light_energy = 3.0
	ding.add_child(li)
	var tl := li.create_tween()
	tl.tween_property(li, "light_energy", 0.0, 0.9)
	tl.tween_callback(li.queue_free)


## Freie Plätze rund um den Talent-Baum, einer nach dem anderen (nichts darf ineinander stecken)
func _platz() -> void:
	if main.tbaum == null or main.tbaum.node == null:
		return
	var c: Vector3 = main.tbaum.node.global_position
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for t in baeume:
		(t.node as Node3D).visible = false
	var belegt: Array = []  # Plätze, in die nichts hinein darf (Update 105: der Talent-Baum ist weg, seine Mitte ist frei)
	for t in baeume:
		var n: Node3D = t.node
		n.visible = true
		if main.lager_platz(n, PLATZ):  # Update 132: fester Platz im Lagerplan
			belegt.append(n.global_transform * PLATZ)
			continue
		var best := 1e9
		var wahl := c
		var dreh := 0.0
		for abst in [0.0, 7.5, 9.5, 12.0, 14.5, 17.0, 19.5, 22.0]:  # Update 132: der Zauberbaum ist breiter, mehr Ringe
			for w in 16:
				var ang := w * TAU / 16.0
				var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
				p.y = 0
				n.position = p
				var zu: Vector3 = Vector3(main.CENTER.x, 0, main.CENTER.z) - p
				n.rotation.y = atan2(-zu.x, -zu.z) if zu.length() > 1.0 else 0.0
				var s: float = main.stationen._treffer(n, alle, PLATZ).size() * 1000.0 + p.distance_to(c) + zu.length() * 0.3
				var meins: AABB = n.global_transform * PLATZ
				if main._tree_near(p, 4.6):  # Update 109: nicht in einen Waldbaum (--u109check)
					s += 1000.0
				if absf(p.x - main.HAIN_POS.x) < main.HAIN_HALF + 4.5 and absf(p.z - main.HAIN_POS.z) < main.HAIN_HALF + 4.5:
					s += 1000.0  # nicht in den Zaun des Ewigen Hains (der lange Zaun fällt durch die Mesh-Prüfung)
				for bx in belegt:
					if meins.intersects(bx):
						s += 1000.0
				if s < best:
					best = s
					wahl = p
					dreh = n.rotation.y
		n.position = wahl
		n.rotation.y = dreh
		belegt.append(n.global_transform * PLATZ)


func _process(delta: float) -> void:
	if main == null or not main.in_game or baeume.is_empty():
		return
	platz_t += delta
	if platziert == 0 and multiplayer.is_server() and main.local_player:
		var hatte: bool = main.prog.has("upg_von")
		migrieren(str(main.local_player.player_name))
		if not hatte and main.prog.has("upg_von"):
			main.sync_prog.rpc(main.prog)
	if (platziert == 0 and platz_t > 4.0) or (platziert == 1 and platz_t > 7.0):
		platziert += 1
		_platz()
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		var s := str(main.prog.get("upg_von", {})) + str(_namen()) + _offen()
		if s != sig:
			var alt := sig
			sig = s
			auffrischen()
			if alt != "" and not headless:
				_wachs_fx()
	if headless or platziert == 0 or main.local_player == null or main._dist_c(main.local_player.global_position) > main.ZR[0] + 40.0:  # im Wald sieht sie keiner
		return
	if main.mobile and Engine.get_process_frames() % 3 != 0:  # Handy: sachtes Pendeln und Pulsieren, jeder geänderte Stoff geht einzeln an den Grafikchip
		return
	var t := Time.get_ticks_msec() / 1000.0
	for i in mats.size():
		mats[i].emission_energy_multiplier = 0.45 + 0.35 * (0.5 + 0.5 * sin(t * 1.8 + i))
	for b in baeume:  # Update 132: die Früchte pendeln sacht an ihren Stielen
		if not (b.node as Node3D).visible:
			continue
		for a in b.aeste:
			for sitz in (a as Node3D).get_children():
				var ph: float = sitz.get_meta("ph", 0.0)
				sitz.rotation = Vector3(sin(t * 1.1 + ph) * 0.07, 0, sin(t * 1.4 + ph * 0.7) * 0.09)
	var h: String = main.upgf.hover if main.upgf and main.upgf.art == "upgbaum" else ""
	for b in baeume:  # Maus auf einer Kachel im Fenster: der passende Juwel an deinem Baum pulsiert
		if b.get("juwelen") == null or main.local_player == null or b.name != str(main.local_player.player_name):
			continue
		for k in b.juwelen:
			var ju: Node3D = b.juwelen[k]
			if not is_instance_valid(ju):
				continue
			var s0: float = ju.get_meta("s", 1.0)
			if k == h:
				ju.scale = Vector3.ONE * s0 * (1.25 + 0.2 * sin(t * 8.0))
			elif ju.scale.x > s0 * 1.01 and ju.scale.x < s0 * 1.7:
				ju.scale = ju.scale.lerp(Vector3.ONE * s0, minf(1.0, delta * 8.0))
	_karte()


## Welche Upgrades gerade kaufbar sind (Blüte statt Knospe), für die Signatur
func _offen() -> String:
	var s := ""
	for k in main.UPGRADES:
		s += "1" if main.upg_lock(k) == "" else "0"
	return s


## Etwas ist gewachsen: die Bäume schütteln sich
func _wachs_fx() -> void:
	for t in baeume:
		if t.name == "":
			continue
		var b: Node3D = t.baum
		var tw := b.create_tween()
		tw.tween_property(b, "rotation:z", 0.025, 0.1)
		tw.tween_property(b, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC)


func _karte() -> void:
	var lp = main.local_player
	var st = main.stationen
	ziel = -1
	if lp == null or lp.cam == null or st == null or main.overlay_kind != "":
		return
	var co: Vector3 = lp.blick().origin
	var best := 0.95
	for i in baeume.size():
		var n: Node3D = baeume[i].node
		var p := n.global_position + Vector3(0, 3.0, 0)
		if co.distance_to(p) > 16.0:
			continue
		var d: float = main.interact.blick(p, self)
		if d > best:
			best = d
			ziel = i
	if ziel < 0:
		return
	var t: Dictionary = baeume[ziel]
	var s := ""
	if t.name == "":
		s = "[b]Freier Platz[/b]\nKommt ein Freund dazu, wächst hier sein eigener Baum."
	else:
		var mein: bool = t.name == str(lp.player_name)
		s = "[b]Baum von %s[/b]\n%s" % [t.name, "[color=#2f7a1f][b][E] Upgrade-Fenster öffnen[/b][/color]: hier kaufst du die Upgrades, jeder Kauf lässt eine Leuchtfrucht wachsen." if mein else "Jedes Upgrade, das %s kauft, lässt hier eine Leuchtfrucht wachsen." % t.name]
		var je := summe(t.name)
		for g in je.size():
			if je[g] > 0:
				s += "\n[color=#%s]◆[/color] %s: [b]%d[/b]" % [(FARBE[g] as Color).darkened(0.3).to_html(false), main.UPG_CATS[g], je[g]]
	st.fremd = [(t.node as Node3D).global_position + Vector3(0, 3.4, 0), main.icon_tex("st_erfinder"), s]


## Update 105: [E] auf den eigenen Baum öffnet das Upgrade-Fenster
func target(_pos: Vector3) -> Array:
	if ziel < 0 or main.local_player == null or main.overlay_kind != "":
		return []
	var t: Dictionary = baeume[ziel]
	if t.name != str(main.local_player.player_name):
		return []
	if main._flat(main.local_player.global_position).distance_to(main._flat((t.node as Node3D).global_position)) > 9.0:
		return []
	return ["meinbaum"]


func prompt(_t: Array) -> String:
	return "[E] Upgrade-Fenster"


func use(_t: Array) -> void:
	main.open_overlay("upgbaum")


## Mein Baum für den Kompass
func mein_pos() -> Variant:
	if main.local_player == null:
		return null
	for t in baeume:
		if t.name == str(main.local_player.player_name) and (t.node as Node3D).visible:
			return (t.node as Node3D).global_position
	return null


## Prüf-Hilfe (--u102check)
func pruef() -> Array:
	var out := []
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for t in baeume:
		for z in main.stationen._treffer(t.node, alle, PLATZ):
			out.append(z)
			var m: MeshInstance3D = z as MeshInstance3D
			print("U102CHECK  in ", t.node.name, " <- ", z.get_parent().get_parent().name, " mesh=", m.mesh.resource_name if m and m.mesh else "?", " platz_t=", platz_t)
	return out
