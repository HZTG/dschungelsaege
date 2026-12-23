extends Node
## Update 110 Holz-Kurs (Adrian Q14, alle Optionen): Kreidetafel wie die Plort-Börse in Slime Rancher.
## - Die Tafel steht vor dem Holzhof: Kreidekurven der letzten Preise (main.market_hist) für 5 Holzsorten, Preis pro Stamm daneben.
## - Tagesangebot: jeden Morgen (Spieltag) bekommt eine Sorte +25 % (main.market_f fragt tages_f). Auf der Tafel eingekreist.
## - Ausrufer (Holzhändler mit Glocke) ruft Preise und das Tagesangebot aus, wenn man vorbeigeht (Sprechblase + Stimme).
##   Die Ausrufer-Figur ist auch für den Affen-Stand da (affen.gd benutzt ausrufer_bauen / ausrufer_tick).
## Daten: main.prog.kurs {z: Zone des Tagesangebots, n: Tag-Nummer}. Nur der Host wählt, sync über main.sync_prog.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/affenabwehr.glb"
const BONUS := 0.25
const SORTEN := 5
const PLATZ := AABB(Vector3(-2.0, 0.1, -1.6), Vector3(5.2, 3.6, 2.0))  # Tafel + Ausrufer + Platz davor (-Z = vorne)
const KREIDE := [Color(0.95, 0.95, 0.9), Color(1.0, 0.88, 0.4), Color(1.0, 0.6, 0.7), Color(0.6, 0.85, 1.0), Color(0.65, 1.0, 0.6)]
const FLAECHE := Rect2(-1.4, 1.25, 1.45, 1.4)  # Kurven-Bereich (x, y, Breite, Höhe) aus Sicht des Betrachters: x nach rechts = lokal -x
const VORN := -0.1                              # Tafel-Oberfläche (lokal z)

var node: Node3D
var kurven: MeshInstance3D
var zeilen: Array = []      # Label3D je Sorte
var titel_angebot: Label3D
var ring: MeshInstance3D
var ausrufer: Dictionary
var sig := ""
var acc := 0.0
var letzte_zeit := -1.0
var platz_t := 0.0
var platziert := 0
var kreide_mat: StandardMaterial3D


func tages_zone() -> int:
	return int(main.prog.get("kurs", {}).get("z", 0))


## Faktor fürs Tagesangebot (main.market_f): gilt für jeden Verkaufsweg, weil alle über market_f rechnen
func tages_f(z: int) -> float:
	return 1.0 + BONUS if z > 0 and z == tages_zone() else 1.0


## Host: neue Sorte fürs Tagesangebot (nicht dieselbe wie gestern)
func neues_angebot() -> void:
	if not multiplayer.is_server():
		return
	var alt := tages_zone()
	var hoch: int = maxi(1, main.unlocked_zone)
	var z := randi_range(1, hoch)
	if hoch > 1:
		while z == alt:
			z = randi_range(1, hoch)
	var n := int(main.prog.get("kurs", {}).get("n", 0)) + 1
	main.prog["kurs"] = {"z": z, "n": n}
	main.sync_prog.rpc(main.prog)
	if main.unlocked_zone >= 3:  # Update 178: mit einer Holzsorte gibt es nichts auszusuchen
		main.notify.rpc("Holz-Kurs: Tagesangebot heute %s, +%d %% beim Verkaufen!" % [main.ZONES[z].wood, int(BONUS * 100)])
	ruf_fx.rpc()


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "HolzKurs"
	main.add_child(node)
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh("res://models/handel.glb", "KursTafel")  # Update 149: art/handel.py
	node.add_child(m)
	var body := StaticBody3D.new()
	node.add_child(body)
	for b in [[Vector3(3.5, 2.2, 0.2), Vector3(0, 1.9, 0)], [Vector3(0.25, 3.4, 0.25), Vector3(-1.7, 1.7, 0)], [Vector3(0.25, 3.4, 0.25), Vector3(1.7, 1.7, 0)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[0]
		cs.shape = bx
		cs.position = b[1]
		body.add_child(cs)
	var t := _kreide("HOLZPREISE", Vector3(0, 3.15, -0.11), 44, Color(0.3, 0.16, 0.06))
	t.outline_size = 0
	ausrufer = ausrufer_bauen(node, Vector3(2.45, 0, -0.7), 0.35)
	if not headless:
		kreide_mat = StandardMaterial3D.new()
		kreide_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		kreide_mat.vertex_color_use_as_albedo = true
		kreide_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		kurven = MeshInstance3D.new()
		kurven.material_override = kreide_mat
		node.add_child(kurven)
		for i in SORTEN:
			var l := _kreide("", Vector3(-0.75, 2.5 - i * 0.3, VORN - 0.01), 25, KREIDE[i])  # rechts neben den Kurven (lokal -x = rechts für den Betrachter)
			zeilen.append(l)
		titel_angebot = _kreide("", Vector3(0, 1.05, VORN - 0.01), 32, Color(1.0, 0.88, 0.4))
		ring = MeshInstance3D.new()
		ring.material_override = kreide_mat
		node.add_child(ring)
		_sfx()
	_platz()


func _kreide(text: String, pos: Vector3, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0045
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation.y = PI
	node.add_child(l)
	return l


## Holzhändler mit Glocke (Modell Ausrufer + AusruferArm). ry: Drehung der Figur.
func ausrufer_bauen(parent: Node3D, pos: Vector3, ry := 0.0) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	parent.add_child(n)
	var k := MeshInstance3D.new()
	k.mesh = main.glb_mesh(GLB, "Ausrufer")
	n.add_child(k)
	var arm := MeshInstance3D.new()
	arm.mesh = main.glb_mesh(GLB, "AusruferArm")
	arm.position = main.glb_pos(GLB, "AusruferArm")  # Figuren-Baukasten: Schulter aus dem Modell
	n.add_child(arm)
	var blase := Label3D.new()
	blase.font = main.font_bold
	blase.font_size = 30
	blase.pixel_size = 0.006
	blase.outline_size = 18
	blase.modulate = Color(0.25, 0.14, 0.05)
	blase.outline_modulate = Color(1, 0.97, 0.88)
	blase.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	blase.width = 520
	blase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blase.position = Vector3(0, 2.65, 0)
	blase.visible = false
	n.add_child(blase)
	return {"n": n, "k": k, "arm": arm, "blase": blase, "ruf_t": 0.0, "cd": 2.0, "zeit": 0.0}


## Ausrufer bewegen; ruft, wenn der eigene Spieler nah ist (saetze: Callable -> String)
func ausrufer_tick(a: Dictionary, delta: float, saetze: Callable) -> void:
	if a.is_empty() or headless:
		return
	a.zeit += delta
	a.cd -= delta
	var lp = main.local_player
	if a.cd <= 0.0 and lp and main.overlay_kind == "":
		a.cd = 1.0
		var nah: bool = main._flat(lp.global_position).distance_to(main._flat(a.n.global_position)) < 9.0
		if nah and not a.get("war_nah", false):
			rufen(a, saetze.call())
			a.cd = 22.0  # nicht dauernd quatschen
		a.war_nah = nah
	a.ruf_t = maxf(0.0, a.ruf_t - delta)
	var r: float = a.ruf_t
	(a.blase as Label3D).visible = r > 0.0
	var arm: Node3D = a.arm
	if r > 3.0:  # Glocke schwingen
		arm.rotation.x = lerpf(arm.rotation.x, -2.4, minf(1.0, delta * 10.0))
		arm.rotation.z = sin(a.zeit * 18.0) * 0.35
	else:
		arm.rotation.x = lerpf(arm.rotation.x, sin(a.zeit * 1.3) * 0.08, minf(1.0, delta * 5.0))
		arm.rotation.z = lerpf(arm.rotation.z, 0.0, minf(1.0, delta * 5.0))
	(a.k as Node3D).position.y = absf(sin(a.zeit * 9.0)) * 0.05 if r > 0.0 else 0.0  # beim Rufen wippen


func rufen(a: Dictionary, text: String) -> void:
	if a.is_empty() or headless or text == "":
		return
	a.blase.text = text
	a.ruf_t = 5.0
	var p: Vector3 = a.n.global_position + Vector3(0, 1.8, 0)
	main.play_sfx("glocke", p, -4.0)
	main.play_sfx("ausruf", p, -2.0, randf_range(0.9, 1.1))


@rpc("authority", "call_local", "reliable")
func ruf_fx() -> void:
	if node and not ausrufer.is_empty():
		ausrufer.war_nah = false
		ausrufer.cd = 0.0
		if main.local_player and main._flat(main.local_player.global_position).distance_to(main._flat(node.global_position)) < 40.0:
			rufen(ausrufer, _satz_angebot())


func _sfx() -> void:
	var rate := 22050
	main.sfx["glocke"] = main._wav(main._synth_knock(rate, [1480.0, 2230.0, 3010.0], 0.7, 0.05), rate)
	var s := PackedFloat32Array()  # Stimme: 6 Silben mit Formanten, steigt am Ende an ("Holz! Holz!")
	s.resize(int(rate * 1.1))
	var silben := 6
	for i in s.size():
		var t := float(i) / rate
		var k := mini(int(t / (1.1 / silben)), silben - 1)
		var u := t - k * (1.1 / silben)
		var f0 := 150.0 + 25.0 * sin(k * 2.3) + (40.0 if k >= silben - 2 else 0.0)
		var env := sin(clampf(u / (1.1 / silben), 0.0, 1.0) * PI)
		var v := 0.0
		for h in [1.0, 2.0, 3.0, 5.0]:
			var form := 1.0 if h * f0 < 700.0 + 300.0 * float(k % 3) else 0.35
			v += sin(TAU * f0 * h * t) * form / h
		s[i] = v * env * 0.45
	main.sfx["ausruf"] = main._wav(s, rate)


## Platz vor dem Holzhof (Tafel schaut zur Camp-Mitte), nichts darf ineinander stecken
func _platz() -> void:
	var c: Vector3 = main.holzhof.node.global_position if main.holzhof and main.holzhof.node else main.station_pos.get("muehle", main.CENTER)
	var andere = main.affen.node if main.affen else null
	var meiden := []
	if main.holzhof and main.holzhof.node:  # der Weg zum Hof-Tor bleibt frei
		meiden.append([main.holzhof.node.global_transform * Vector3(0, 0, -7.0), 5.5])
	platz_suchen(node, PLATZ, c, [8.0, 10.0, 12.0, 14.5, 17.0, 20.0, 24.0], andere, main.affen.PLATZ if main.affen else PLATZ, meiden)


## Gemeinsame Platzsuche (auch für den Affen-Stand): Ringe um c, Vorderseite (-Z) zur Camp-Mitte, lieber auf der Camp-Seite.
## meiden: [[Punkt, Radius]] Stellen, die frei bleiben sollen (z. B. vor einem Tor)
func platz_suchen(n: Node3D, platz: AABB, c: Vector3, ringe: Array, frei_von: Node3D, frei_platz: AABB, meiden := []) -> void:
	if main.lager_platz(n, platz):  # Update 132: fester Platz im Lagerplan
		return
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var best := 1e9
	var wahl := c
	var dw := 0.0
	for abst in ringe:
		for w in 24:
			var ang := w * TAU / 24.0
			var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
			p.y = 0
			n.position = p
			var zu: Vector3 = Vector3(main.CENTER.x, 0, main.CENTER.z) - p
			n.rotation.y = atan2(-zu.x, -zu.z) if zu.length() > 1.0 else 0.0
			var s: float = main.lplan.strafe(n, platz) + main.stationen._treffer(n, alle, platz).size() * 1000.0 + p.distance_to(c) + p.distance_to(Vector3(main.CENTER.x, 0, main.CENTER.z)) * 0.6
			for md in meiden:
				if main._flat(p).distance_to(main._flat(md[0])) < float(md[1]):
					s += 500.0
			if frei_von and frei_von != n and frei_von.is_inside_tree() and (frei_von.global_transform * frei_platz).intersects(n.global_transform * platz):
				s += 1000.0
			if s < best:
				best = s
				wahl = p
				dw = n.rotation.y
	n.position = wahl
	n.rotation.y = dw


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 5.5) or (platziert == 1 and platz_t > 9.0):  # nach Holzhof, Bäumen und Deko
		platziert += 1
		_platz()
	if multiplayer.is_server():
		var dt: float = main.day_time
		if (letzte_zeit >= 0.0 and letzte_zeit < 0.25 and dt >= 0.25) or tages_zone() <= 0 or tages_zone() > maxi(1, main.unlocked_zone):
			neues_angebot()  # jeden Morgen eine neue Sorte
		letzte_zeit = dt
	if headless:
		return
	ausrufer_tick(ausrufer, delta, _satz)
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		var s := "%s|%d|%d|%d" % [str(main.market), tages_zone(), main.unlocked_zone, int(main.mill_mult() * 100.0)]
		if s != sig:
			sig = s
			_tafel()
	if _schaut():
		_karte()


## Welche Sorten auf die Tafel kommen: das Tagesangebot + die besten freigeschalteten
func sorten() -> Array:
	var out := []
	var tz := tages_zone()
	if tz > 0:
		out.append(tz)
	var z: int = maxi(1, main.unlocked_zone)
	while out.size() < SORTEN and z >= 1:
		if z != tz:
			out.append(z)
		z -= 1
	return out


func preis(z: int) -> float:
	return main.zone_value(z) * main.market_f(z) * main.mill_mult() * main.money_mult()


func _tafel() -> void:
	var zs := sorten()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lo := 0.7
	var hi := 1.45
	for i in zs.size():
		var z: int = zs[i]
		var h: Array = main.market_hist[z] if z < main.market_hist.size() else [1.0]
		var f := tages_f(z)
		var pts := []
		for k in h.size():
			var x: float = FLAECHE.position.x + FLAECHE.size.x * (float(k) / maxf(1.0, h.size() - 1.0) if h.size() > 1 else 1.0)
			var y: float = FLAECHE.position.y + FLAECHE.size.y * clampf((float(h[k]) * f - lo) / (hi - lo), 0.0, 1.0)
			pts.append(Vector2(x, y))
		if pts.size() == 1:
			pts.insert(0, pts[0] - Vector2(0.15, 0))
		for k in pts.size() - 1:
			_strich(st, pts[k], pts[k + 1], KREIDE[i], 0.025 + 0.012 * int(z == tages_zone()), i)
		_strich(st, pts[-1] + Vector2(-0.03, 0), pts[-1] + Vector2(0.06, 0), KREIDE[i], 0.06, i)  # Punkt am Ende
	# Grundlinie (x 1.0) gestrichelt
	var y1: float = FLAECHE.position.y + FLAECHE.size.y * (1.0 - lo) / (hi - lo)
	for k in 8:
		var x0: float = FLAECHE.position.x + k * FLAECHE.size.x / 8.0
		_strich(st, Vector2(x0, y1), Vector2(x0 + FLAECHE.size.x / 16.0, y1), Color(0.75, 0.78, 0.72), 0.012, 7)
	_strich(st, Vector2(FLAECHE.position.x - 0.03, FLAECHE.position.y - 0.02), Vector2(FLAECHE.end.x, FLAECHE.position.y - 0.02), Color(0.85, 0.85, 0.8), 0.015, 8)
	_strich(st, Vector2(FLAECHE.position.x - 0.03, FLAECHE.position.y - 0.02), Vector2(FLAECHE.position.x - 0.03, FLAECHE.end.y), Color(0.85, 0.85, 0.8), 0.015, 9)
	kurven.mesh = st.commit()
	for i in SORTEN:
		var l: Label3D = zeilen[i]
		l.visible = i < zs.size()
		if not l.visible:
			continue
		var z: int = zs[i]
		var h: Array = main.market_hist[z] if z < main.market_hist.size() else [1.0]
		var pf := "=" if h.size() < 2 or absf(float(h[-1]) - float(h[-2])) < 0.005 else ("+" if float(h[-1]) > float(h[-2]) else "-")
		l.text = "%s  %s  %s" % [main.ZONES[z].wood, main.fmt(preis(z)), pf]
	# Tagesangebot: Kreidekreis um die erste Zeile, Text unten
	var tz := tages_zone()
	titel_angebot.text = ("TAGESANGEBOT: %s +%d %%" % [main.ZONES[tz].wood, int(BONUS * 100)]) if tz > 0 else ""
	var rs := SurfaceTool.new()
	rs.begin(Mesh.PRIMITIVE_TRIANGLES)
	if tz > 0:
		var mitte := Vector2(0.75, 2.5)  # Mitte der ersten Zeile (Betrachter-Sicht)
		var alt := Vector2.ZERO
		for k in 23:
			var a := k * TAU / 20.0  # etwas mehr als ein Kreis, wie von Hand
			var p := mitte + Vector2(cos(a) * 0.62 * (1.0 + 0.04 * sin(a * 3.0)), sin(a) * 0.16)
			if k > 0:
				_strich(rs, alt, p, Color(1.0, 0.88, 0.4), 0.018, 10)
			alt = p
	ring.mesh = rs.commit() if tz > 0 else null


## Ein Kreidestrich als flaches Viereck knapp vor der Tafel
func _strich(st: SurfaceTool, a: Vector2, b: Vector2, c: Color, breite: float, lage: int) -> void:
	var d := (b - a)
	if d.length() < 0.001:
		return
	var n := Vector2(-d.y, d.x).normalized() * breite * 0.5
	var z := VORN - 0.004 - lage * 0.0005  # jede Kurve eigene Ebene: kein Z-Fighting
	var q := [Vector3(-a.x - n.x, a.y + n.y, z), Vector3(-b.x - n.x, b.y + n.y, z), Vector3(-b.x + n.x, b.y - n.y, z), Vector3(-a.x + n.x, a.y - n.y, z)]  # Betrachter-x -> lokal -x
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_color(c)
		st.add_vertex(q[k])


func _schaut() -> bool:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	var ziel: Vector3 = node.global_transform * Vector3(0, 1.9, 0)
	if main._flat(lp.global_position).distance_to(main._flat(ziel)) > 10.0:
		return false
	return (-lp.blick().basis.z).dot((ziel - lp.blick().origin).normalized()) > 0.85


func _karte() -> void:
	if main.stationen == null:
		return
	var s := "[b]Holz-Kurs[/b]  ·  Preis pro Stamm\nPreise steigen und fallen langsam. Wer viel von einer Sorte verkauft, drückt ihren Preis."
	var tz := tages_zone()
	if tz > 0:
		s += "\nTagesangebot: [b]%s +%d %%[/b] bis morgen früh." % [main.ZONES[tz].wood, int(BONUS * 100)]
	main.stationen.fremd = [node.global_transform * Vector3(-2.2, 2.2, 0), main.icon_tex("st_truhe"), s]


func _satz() -> String:
	var zs := sorten()
	if zs.is_empty():
		return ""
	var r := randi() % 3
	if r == 0 or zs.size() < 2:
		return _satz_angebot()
	var best: int = zs[0]
	var bill: int = zs[0]
	for z in zs:
		if main.market_f(z) / tages_f(z) > main.market_f(best) / tages_f(best):
			best = z
		if main.market_f(z) / tages_f(z) < main.market_f(bill) / tages_f(bill):
			bill = z
	if r == 1:
		return "%s steigt! %s pro Stamm, Leute!" % [main.ZONES[best].wood, main.fmt(preis(best))]
	return "%s ist gerade billig. Lieber was anderes bringen!" % main.ZONES[bill].wood


func _satz_angebot() -> String:
	var tz := tages_zone()
	if tz <= 0:
		return "Holz! Frisches Holz! Gute Preise!"
	return "Tagesangebot! %s heute +%d %%! %s pro Stamm!" % [main.ZONES[tz].wood, int(BONUS * 100), main.fmt(preis(tz))]


## Prüf-Hilfe (--u110check)
func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)


## Selbsttest (Host): Tagesangebot wirkt nur auf eine Sorte, neue Sorte jeden Tag, Preise bleiben ruhig
func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("kurs")
	var m0: Array = main.market.duplicate()
	var h0: Array = main.market_hist.duplicate(true)
	main.prog["kurs"] = {"z": 2, "n": 1}
	if absf(main.market_f(2) - main.market[2] * (1.0 + BONUS)) > 0.001 or absf(main.market_f(3) - main.market[3]) > 0.001:
		f.append("kurs tagesangebot %.3f" % main.market_f(2))
	neues_angebot()
	var z := tages_zone()
	if z < 1 or z > maxi(1, main.unlocked_zone) or (main.unlocked_zone > 2 and z == 2) or int(main.prog.kurs.n) != 2:
		f.append("kurs neu %d" % z)
	if sorten().is_empty() or sorten()[0] != z:
		f.append("kurs sorten")
	for k in 60:
		main.market_acc = 99.0
		main._market_tick(0.0)
	for zz in range(1, main.market.size()):
		if main.market[zz] < 0.749 or main.market[zz] > 1.351:
			f.append("kurs unruhig %d %.2f" % [zz, main.market[zz]])
			break
	main.market = m0
	main.market_hist = h0
	if alt == null:
		main.prog.erase("kurs")
	else:
		main.prog["kurs"] = alt
	return f
