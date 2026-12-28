extends Node
## Update 104 Rohstoff-Regal (Frage 4 E, Inventar wie The Forest: Sachen sichtbar statt in Listen).
## Neben dem Holzlager steht ein offenes Regal. [E] räumt alle Rohstoffe aus deinem Rucksack hinein (Harz, Erze,
## Kristalle, Juwelen ...). Sie liegen dort als echte Haufen, je mehr desto größer. Runen-Amboss, Zwergen-Schmiede,
## Roll-Tisch und Kessel nehmen, was dir fehlt, automatisch aus dem Regal: es gehört dem ganzen Team.
## Daten: main.prog.regal {item: Anzahl}. Modell: art/regal.py.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/regal.glb"
const SORTEN := ["harz", "juwel", "kupfer", "eisen", "gluterz", "kristall", "bernstein", "eiskristall", "tabak", "gras", "fossil", "relikt", "obsidian"]  # unten rechts die Museums-Funde
const FUND := ["samen", "edelholz", "schnipsel", "kohle"]  # Update 120: Fund-Ecke (Erkundung, Baumschule, Kohlenmeiler), nicht zum Einräumen
const FUND_X := 2.3
const PLATZ := AABB(Vector3(-1.8, 0.1, -0.75), Vector3(4.65, 2.8, 1.5))
const REICH := 4.5

var node: Node3D
var faecher := {}   # sorte -> {anker: Node3D, lbl: Label3D}
var sig := ""
var platz_t := 0.0
var platziert := 0


func menge(k: String) -> int:
	return int(main.prog.get("regal", {}).get(k, 0))


func bauen() -> void:
	node = Node3D.new()
	node.name = "RohstoffRegal"
	main.add_child(node)
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(GLB, "Regal")
	node.add_child(m)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(3.3, 2.6, 0.8)
	cs.shape = bx
	cs.position = Vector3(0, 1.3, 0)
	body.add_child(cs)
	node.add_child(body)
	for i in SORTEN.size():
		var k: String = SORTEN[i]
		var a := Node3D.new()
		a.position = Vector3(-1.17 + (i % 4) * 0.78, 1.73 - (i / 4) * 0.7, -0.05)
		var eng := k in ["tabak", "gras"]  # teilen sich ein Fach
		if i > 8:
			a.position = Vector3(-1.17 + (i - 9) * 0.78, 0.33, -0.05)
		if eng:
			a.position.x = -1.36 if k == "tabak" else -0.98
			a.scale = Vector3.ONE * 0.55
		node.add_child(a)
		var l := Label3D.new()
		l.font = main.font_bold
		l.font_size = 22
		l.pixel_size = 0.004 if not eng else 0.0058
		l.outline_size = 6
		l.modulate = Color(1, 0.95, 0.85)
		l.position = Vector3(0, 0.05, -0.36)
		l.rotation.y = PI
		if eng:  # beide Namen in die Mitte vom Fach, übereinander
			l.position.x = 0.345 if k == "tabak" else -0.345
			l.position.y = 0.05 if k == "tabak" else 0.6
		a.add_child(l)
		faecher[k] = {"anker": a, "lbl": l}
	main.funktionen.schild(node, "MUSEUMS-FUNDE", Vector3(0.39, 0.88, -0.42), 20, Color(1, 0.86, 0.5))
	_fund_ecke()
	_platz()


## Update 120: schmales Seitenregal rechts, je Fach eine Sorte von oben nach unten
func _fund_ecke() -> void:
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh("res://models/berufe.glb", "FundEcke")
	m.position = Vector3(FUND_X, 0, 0)
	node.add_child(m)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.95, 2.5, 0.8)
	cs.shape = bx
	cs.position = Vector3(FUND_X, 1.25, 0)
	body.add_child(cs)
	node.add_child(body)
	for i in FUND.size():
		var a := Node3D.new()
		a.position = Vector3(FUND_X, 1.89 - i * 0.57, -0.05)
		node.add_child(a)
		var l := Label3D.new()
		l.font = main.font_bold
		l.font_size = 20
		l.pixel_size = 0.004
		l.outline_size = 6
		l.modulate = Color(1, 0.95, 0.85)
		l.position = Vector3(0, 0.05, -0.36)
		l.rotation.y = PI
		a.add_child(l)
		faecher[FUND[i]] = {"anker": a, "lbl": l}


## Freier Platz neben dem Holzlager (nichts darf ineinander stecken)
func _platz() -> void:
	if main.lager_platz(node, PLATZ):  # Update 132: fester Platz im Lagerplan
		return
	var c: Vector3 = main.station_pos.get("truhe", main.CENTER)
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var best := 1e9
	var wahl := c
	var dreh := 0.0
	for abst in [4.5, 6.0, 7.5, 9.0, 11.0]:
		for w in 16:
			var ang := w * TAU / 16.0
			var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
			p.y = 0
			node.position = p
			var zu: Vector3 = Vector3(main.CENTER.x, 0, main.CENTER.z) - p
			node.rotation.y = atan2(-zu.x, -zu.z) if zu.length() > 1.0 else 0.0
			var s: float = main.lplan.strafe(node, PLATZ) + main.stationen._treffer(node, alle, PLATZ).size() * 1000.0 + p.distance_to(c)
			for bx in _belegt():
				if (node.global_transform * PLATZ).intersects(bx):
					s += 1000.0
			if s < best:
				best = s
				wahl = p
				dreh = node.rotation.y
	node.position = wahl
	node.rotation.y = dreh


func _belegt() -> Array:
	var out := []
	if main.tbaum and main.tbaum.node:
		out.append(main.tbaum.node.global_transform * main.tbaum.PLATZ)
	if main.meinbaum:
		for t in main.meinbaum.baeume:
			if (t.node as Node3D).visible:
				out.append((t.node as Node3D).global_transform * main.meinbaum.PLATZ)
	return out


func auffrischen() -> void:
	for k in faecher:
		var f: Dictionary = faecher[k]
		var a: Node3D = f.anker
		for c in a.get_children():
			if c is MeshInstance3D:
				c.queue_free()
		var n := menge(k)
		(f.lbl as Label3D).text = ("%s\n%d" % [main.ITEMS[k].name, n]) if n > 0 and main.ITEMS.has(k) else ""
		if n <= 0 or headless or not main.ITEMS.has(k):
			continue
		var mt := StandardMaterial3D.new()
		var col: Color = main.ITEMS[k].color
		mt.albedo_color = col
		mt.roughness = 0.35
		mt.emission_enabled = true
		mt.emission = col
		mt.emission_energy_multiplier = 0.15
		var stk := clampi(int(ceil(log(float(n) + 1.0) / log(2.0))), 1, 6)  # Haufen wächst mit der Menge
		for j in stk:
			var mi := MeshInstance3D.new()
			mi.mesh = main.glb_mesh("res://models/talentbaum.glb", "TalentKristall")
			mi.material_override = mt
			mi.position = Vector3(-0.22 + (j % 3) * 0.22, 0.0, -0.05 + (j / 3) * 0.16)
			mi.rotation = Vector3(0.2 * (j % 2 * 2 - 1), j * 1.3, 0.15)
			mi.scale = Vector3.ONE * (1.3 + 0.15 * (j % 2))
			a.add_child(mi)


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 4.5) or (platziert == 1 and platz_t > 7.5):  # nach Talent- und eigenen Bäumen
		platziert += 1
		_platz()
	var s := str(main.prog.get("regal", {}))
	if s != sig:
		sig = s
		auffrischen()
	if not headless and _schaut():
		_karte()


func _rohstoffe_bei_mir() -> int:
	var n := 0
	for k in SORTEN:
		n += int(main.my_inv.get(k, 0))
	return n


func _schaut() -> bool:
	var lp = main.local_player
	if node == null or lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	if main._flat(lp.global_position).distance_to(main._flat(node.global_position)) > REICH:
		return false
	return main.interact.blick(node.global_position + Vector3(0, 1.2, 0), self) > 0.8


func target(_pos: Vector3) -> Array:
	return ["regal"] if _schaut() else []


func grund(_t: Array) -> String:
	return "Regal Rohstoffe: du hast gerade keine Rohstoffe dabei"


func prompt(_t: Array) -> String:
	var n := _rohstoffe_bei_mir()
	return "[E] %d Rohstoffe einräumen" % n if n > 0 else ""


func use(_t: Array) -> void:
	if _rohstoffe_bei_mir() <= 0:
		main.play_sfx("klack", null, -10.0, 0.7)
		return
	req_einraeumen.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_einraeumen() -> void:
	if not multiplayer.is_server():
		return
	var sender: int = main._sender()
	var mine: Dictionary = main.inv.get(sender, {})
	var r: Dictionary = main.prog.get("regal", {})
	var n := 0
	for k in SORTEN:
		var h := int(mine.get(k, 0))
		if h > 0:
			r[k] = int(r.get(k, 0)) + h
			mine[k] = 0
			n += h
	if n <= 0:
		return
	main.prog.regal = r
	main.sync_prog.rpc(main.prog)
	main._send_inv(sender)
	main._send_team(0, "%s hat %d Rohstoffe ins Regal geräumt." % [main._pname(sender), n])
	einraeumen_fx.rpc()


@rpc("authority", "call_local", "reliable")
func einraeumen_fx() -> void:
	if headless or node == null:
		return
	var p := node.global_position + Vector3(0, 1.3, 0)
	main.play_sfx("pop", p, -4.0, 1.1)
	main.chips(p, Color(0.9, 0.8, 0.5), 10)


func _karte() -> void:
	var st = main.stationen
	if st == null:
		return
	var s := "[b]Regal Rohstoffe[/b]  ·  für das ganze Team\nAlle Werkstätten nehmen von hier, was dir fehlt."
	var da := (SORTEN + FUND).filter(func(k): return menge(k) > 0 and main.ITEMS.has(k)).map(func(k): return "%s [b]%d[/b]" % [tr(main.ITEMS[k].name), menge(k)])
	if not da.is_empty():  # hintereinander: untereinander war die Karte so hoch wie das halbe Bild
		s += "\n" + ", ".join(PackedStringArray(da))
	else:
		s += "\n[color=#6b4a1e]Noch leer. Harz, Erze und Juwelen hier reinlegen![/color]"
	st.fremd = [node.global_position + Vector3(1.9, 1.6, 0), main.icon_tex("st_truhe"), s]


## Prüf-Hilfe (--u104check)
func pruef() -> Array:
	var out: Array = main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)
	for bx in _belegt():
		if (node.global_transform * PLATZ).intersects(bx):
			out.append(node)
	return out
