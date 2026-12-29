extends Node
## Update 159 Camp im Lauf des Jahres:
## - Jahreszeiten nur im Camp: alle drei Spieltage wechseln Frühling, Sommer, Herbst und Winter. Kübel, Laubhaufen, Kürbisse und
##   Schneemänner am Platz, dazu Blüten, Pusteblumen, Blätter oder Schnee in der Luft. Durch Laubhaufen darf man rennen.
## - Opas Garten: für jede Holzsorte, die ihr schon gefällt habt, wächst dort ein winziger Baum.
## - Lieblings-Stuhl: wer an einer Stelle im Camp lange steht, bekommt dort einen eigenen Stuhl. [E] setzt sich hin.
## Daten: main.prog.stuehle {Name: [x, z, Drehung]}

const LP := preload("res://lagerplan.gd")
const GLB := "campleben159"
const PLATZ := AABB(Vector3(-2.6, 0, -1.8), Vector3(5.2, 1.2, 3.4))
const TAGE := 3
const NAMEN := ["Frühling", "Sommer", "Herbst", "Winter"]
const MODELL := [["JahrFruehling", "JahrFruehling"], ["JahrSommer", "JahrSommer"], ["JahrHerbst", "JahrKuerbis"], ["JahrWinter", "JahrWinter"]]
const TEXT := ["Der Frühling ist da! Im Camp blühen die Tulpen.", "Sommer im Camp! Die Sonnenblumen sind schon größer als Berta.", "Herbst im Camp! Lauf mal durch einen Laubhaufen.", "Winter im Camp! Der Schnee liegt bis in Zone 3, und der Angelteich ist zugefroren."]
const LUFT := [Color(1.0, 0.75, 0.85), Color(1.0, 0.98, 0.85), Color(0.95, 0.55, 0.18), Color(1, 1, 1)]
const STUHL_S := 75.0
const ZELLE := 1.6

var main: Node
var fk: Node
var node: Node3D            # Opas Garten
var headless := DisplayServer.get_name() == "headless"
var orte: Array = []        # feste Stellen für den Schmuck
var schmuck: Array = []
var zeit := -1              # welche Jahreszeit gerade steht
var schnee := -1.0           # -1: noch nicht gesetzt (die Zahl im Shader überlebt den Wechsel der Welt)
var luft: CPUParticles3D
var mini_n := -1
var minis: Array = []
var acc := 0.0
var steht := {}             # Zelle -> Sekunden (nur lokal)
var letzte := Vector3.INF
var stuehle := {}           # Name -> Node3D
var stuhl_key := ""
var sitzt := {}             # Spieler-Nummer -> Name des Stuhls
var ich_sitze := false


func jahreszeit() -> int:
	return posmod((main.draussen.klima.tage() if main.draussen else 0) / TAGE, 4)


func bauen() -> void:
	node = Node3D.new()
	node.name = "OpasGarten"
	main.add_child(node)
	node.position = LP.ort("OpasGarten") + Basis(Vector3.UP, LP.dreh("OpasGarten")) * Vector3(0, 0, 0.9)
	node.rotation.y = LP.dreh("OpasGarten")
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		fk._roden(node, PLATZ)
	fk.teil(node, GLB, "OpaGarten", Vector3.ZERO)
	fk.schild(node, "FINGER WEG!\nE. Ewald", Vector3(-2.2, 0.8, -1.7), 26, Color(0.25, 0.12, 0.04)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fk.kollision(node, [[Vector3(5.0, 0.3, 2.9), Vector3(0, 0.1, 0)], [Vector3(3.6, 0.5, 1.75), Vector3(0, 0.15, 0.4)]])


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null or headless or main.local_player == null:
		return
	acc += delta
	if acc > 0.5:
		_halb(acc)
		acc = 0.0
	if luft:
		luft.emitting = main.local_player.global_position.distance_to(main.FIRE_POS) < 60.0
	_sitzen()


func _halb(d: float) -> void:
	var lp = main.local_player
	var p: Vector3 = main._flat(lp.global_position)
	if ich_sitze and sitzt.has(main._my_id()):  # immer wieder, für Spieler, die später kommen
		setzen.rpc(sitzt[main._my_id()])
	if p.distance_to(main.FIRE_POS) < 90.0:
		_schmuck()
		_garten()
	_schnee()
	var key := str(main.prog.get("stuehle", {}))
	if key != stuhl_key:
		stuhl_key = key
		_stuehle_bauen()
	if zeit == 2:  # Laub: mitten durch, dass es fliegt
		for s in schmuck:
			if s.get_meta("laub", false) and s.position.distance_to(p) < 1.0 and lp.velocity.length() > 2.0:
				main.chips(s.position + Vector3(0, 0.4, 0), LUFT[2], 30)
				main.play_sfx("klack", s.position, -14.0, 0.5)
				s.scale = Vector3(1.25, 0.45, 1.25)
				s.create_tween().tween_property(s, "scale", Vector3.ONE, 6.0)
	_lieblingsplatz(p, d, lp)


# ---------------------------------------------------------------- Jahreszeiten

## Zehn freie Stellen am Rand des Platzes: weg von Stationen, Türen, Straßenmitte und den Tänzern
func plaetze() -> Array:
	var out := []
	var c: Vector3 = main._flat(main.FIRE_POS)
	for r in [LP.PLATZ_R - 0.4, LP.PLATZ_R + 1.2, LP.PLATZ_R + 2.6, LP.PLATZ_R + 4.0, LP.PLATZ_R + 5.4]:
		for k in 120:
			var a := k * TAU / 120.0
			var p := c + Vector3(cos(a), 0, sin(a)) * float(r)
			if absf(p.x - c.x) < 4.6 or absf(p.z - c.z) < 4.6 or main.lplan.flaeche(p, "", 0.75) != "" or main.lplan.deko_nah(p, 0.6):
				continue
			if LP.davor(p) or out.any(func(q): return q.distance_to(p) < 3.2) or _laterne(p):
				continue
			out.append(p)
			if out.size() >= 10:
				return out
	return out


func _laterne(p: Vector3) -> bool:
	for l in main.dorf.LAMPEN:
		if main._flat(l).distance_to(p) < 1.3:
			return true
	return false


func _schmuck() -> void:
	var z := jahreszeit()
	if z == zeit:
		return
	var erst := zeit < 0
	zeit = z
	if orte.is_empty():
		orte = plaetze()
	for s in schmuck:
		s.queue_free()
	schmuck.clear()
	for i in orte.size():
		var p: Vector3 = orte[i]
		var zu: Vector3 = main._flat(main.FIRE_POS) - p
		var m: MeshInstance3D = fk.teil(main, GLB, MODELL[z][i % 2] if z != 3 or i % 3 == 0 else "", p, atan2(-zu.x, -zu.z) + 0.25 * sin(i * 2.1), 1.0 if z != 3 else 0.95 + 0.08 * (i % 3)) if z != 3 or i % 3 == 0 else _schneehaufen(p, i)
		m.visibility_range_end = 70.0
		m.name = "Jahr%d" % i
		if z == 2 and i % 2 == 0:
			m.set_meta("laub", true)
		schmuck.append(m)
	if luft == null:
		luft = CPUParticles3D.new()
		luft.amount = 90
		luft.lifetime = 9.0
		luft.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		luft.emission_box_extents = Vector3(20, 0.5, 20)
		luft.direction = Vector3(1, -0.3, 0.3)
		luft.spread = 40.0
		luft.angular_velocity_min = -90.0
		luft.angular_velocity_max = 90.0
		var q := QuadMesh.new()
		q.size = Vector2(0.11, 0.09)
		luft.mesh = q
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		main.nah_ausblenden(mt)
		luft.material_override = mt
		luft.position = main._flat(main.FIRE_POS) + Vector3(0, 7.5, 0)
		main.add_child(luft)
	(luft.material_override as StandardMaterial3D).albedo_color = LUFT[z]
	luft.gravity = [Vector3(0.12, -0.18, 0), Vector3(0.1, 0.02, 0.05), Vector3(0.18, -0.2, 0.1), Vector3(0.04, -0.2, 0.02)][z]
	luft.initial_velocity_min = 0.2
	luft.initial_velocity_max = 0.6
	if not erst:
		main.notify_local(TEXT[z])


## Runde 215: im Winter liegt Schnee auf Boden, Dächern und Büschen. Das sind nur zwei Zahlen für die Shader, kein einziges neues Teil
func _schnee() -> void:
	var s := 1.0 if jahreszeit() == 3 else 0.0
	if s != schnee:
		schnee = s
		RenderingServer.global_shader_parameter_set("camp_schnee", s)
		main.boden_mat.set_shader_parameter("schnee", s)


func _schneehaufen(p: Vector3, i: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.62
	s.height = 0.7
	s.radial_segments = 9
	s.rings = 4
	mi.mesh = s
	mi.material_override = fk.mat(Color(0.94, 0.96, 1.0))
	mi.position = p
	mi.rotation.y = i * 1.3
	mi.scale = Vector3(1.0 + 0.2 * (i % 2), 0.8, 0.85)
	main.add_child(mi)
	return mi


# ---------------------------------------------------------------- Opas Garten

func sorten() -> Array:
	var b = main.prog.get("book", {})
	return range(1, main.MAX_ZONE + 1).filter(func(z): return b.has("holz_%d" % z))


## Platz im Beet: acht unten vorn, zehn in der Mitte, sieben oben
func mini_ort(i: int) -> Vector3:
	if i < 9:
		return Vector3(2.1 - i * 0.52, 0.14, -1.0)
	if i < 17:
		return Vector3(1.55 - (i - 9) * 0.44, 0.28, -0.13)
	return Vector3(0.9 - ((i - 17) % 4) * 0.6 - (0.3 if i > 20 else 0.0), 0.42, 0.58 if i < 21 else 0.92)


func _garten() -> void:
	var s := sorten()
	if s.size() == mini_n:
		return
	var neu := mini_n >= 0
	mini_n = s.size()
	while minis.size() < mini_n:
		var i := minis.size()
		var z: int = s[i]
		var m: MeshInstance3D = fk.teil(node, GLB, "MiniBaum%d" % [0, 4, 1, 3, 0, 2][z % 6], mini_ort(i), z * 1.7, 0.92 + 0.1 * sin(z * 2.3))
		m.visibility_range_end = 45.0
		minis.append(m)
		if neu:
			m.scale = Vector3.ONE * 0.1
			m.create_tween().tween_property(m, "scale", Vector3.ONE, 1.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


const OPA_SAGT := ["Opa hat ein Schild gemalt: Gucken ja, anfassen nein, atmen nur leise.", "Auf dem Zettel steht: Wer hier hackt, fliegt raus. Mit lieben Grüßen, Ewald.", "Auf dem Zettel steht: Die Kleinen brauchen mehr Schlaf als ihr.", "Auf dem Zettel steht: Fällt neue Sorten, dann pflanz ich euch eine. Bitte danke."]


# ---------------------------------------------------------------- Lieblings-Stuhl

func _lieblingsplatz(p: Vector3, d: float, lp: Node) -> void:
	if p.distance_to(main.FIRE_POS) > LP.TOR_R or main.overlay_kind != "" or main.build_mode or lp.riding or lp.chopping or ich_sitze or p.distance_to(letzte) > 0.25:
		letzte = p
		return
	var k := Vector2i(floori(p.x / ZELLE), floori(p.z / ZELLE))
	steht[k] = float(steht.get(k, 0.0)) + d
	if steht[k] > STUHL_S:
		steht[k] = -300.0
		var zu: Vector3 = main._flat(main.FIRE_POS) - p
		req_stuhl.rpc_id(1, p.x, p.z, lp.yaw if zu.length() > 20.0 else atan2(-zu.x, -zu.z))


func stuhl_frei(p: Vector3, nm: String) -> bool:
	var c: Vector3 = main._flat(main.FIRE_POS)
	if p.distance_to(c) > LP.TOR_R or p.distance_to(c) < 3.4 or main.lplan.flaeche(p, "", 0.7) != "" or main.lplan.deko_nah(p, 0.5):
		return false
	if p.distance_to(c) < 9.0 and p.x > c.x - 1.0 or p.distance_to(c + fk.campmusik.TANZ) < 2.9:  # Bühne und Tanzfläche bleiben frei
		return false
	if p.distance_to(c) > LP.PLATZ_R and (absf(p.x) < 2.4 or absf(p.z - c.z) < 2.4):  # nicht mitten auf der Straße
		return false
	for n in main.prog.get("stuehle", {}):
		var s: Array = main.prog.stuehle[n]
		if n != nm and Vector2(p.x - float(s[0]), p.z - float(s[1])).length() < 1.2:
			return false
	return true


@rpc("any_peer", "call_local", "reliable")
func req_stuhl(x: float, z: float, ry: float) -> void:
	if not multiplayer.is_server() or not (is_finite(x) and is_finite(z) and is_finite(ry)):
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p and main._flat(p.global_position).distance_to(Vector3(x, 0, z)) < 4.0 and stuhl(s, Vector3(x, 0, z), ry):
		main.sync_prog.rpc(main.prog)


func stuhl(s: int, p: Vector3, ry: float) -> bool:
	var nm: String = main._pname(s)
	if not stuhl_frei(p, nm):
		return false
	var st: Dictionary = main.prog.get("stuehle", {}).duplicate()
	var hatte := st.has(nm)
	st[nm] = [snappedf(p.x, 0.01), snappedf(p.z, 0.01), snappedf(ry, 0.01)]
	main.prog["stuehle"] = st
	main._tell(s, "Dein Stuhl steht jetzt an deinem neuen Lieblingsplatz." if hatte else "Hier stehst du gern! Der Baumeister hat dir einen eigenen Stuhl hingestellt.")
	return true


func _stuehle_bauen() -> void:
	var st: Dictionary = main.prog.get("stuehle", {})
	for nm in stuehle.keys():
		stuehle[nm].queue_free()
	stuehle.clear()
	for nm in st:
		var o: Array = st[nm]
		if main.lplan.flaeche(Vector3(float(o[0]), 0, float(o[1])), "", 0.7) != "":  # vv-mitte: hier steht inzwischen etwas Neues
			continue
		var n := Node3D.new()
		n.name = "Stuhl"
		n.position = Vector3(float(o[0]), 0.06, float(o[1]))
		n.rotation.y = float(o[2])
		main.add_child(n)
		fk.teil(n, GLB, "Stuhl", Vector3.ZERO)
		fk.kollision(n, [[Vector3(0.6, 0.58, 0.6), Vector3(0, 0.29, 0)], [Vector3(0.7, 1.2, 0.12), Vector3(0, 0.6, 0.36)]])
		var l: Label3D = fk.schild(n, str(nm), Vector3(0, 0.86, 0.43), 26, Color(0.25, 0.13, 0.05), 0.0)
		l.visibility_range_end = 12.0
		stuehle[nm] = n


func _sitzen() -> void:
	for peer in sitzt.keys():
		var p = main._player(peer)
		if p == null or not stuehle.has(sitzt[peer]) or main._flat(p.global_position).distance_to(main._flat(stuehle[sitzt[peer]].position)) > 0.55:
			sitzt.erase(peer)
			if p == main.local_player and p != null:
				ich_sitze = false
				p.idle_kind = ""
			continue
		p.idle_kind = "sitzen"
		p.idle_next = 5.0
		p.idle_t = 20.0


@rpc("any_peer", "call_local", "reliable")
func setzen(nm: String) -> void:
	if stuehle.has(nm) and not nm in sitzt.values():
		sitzt[main._sender()] = nm


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if headless or node == null or ich_sitze:
		return []
	for nm in stuehle:
		if not nm in sitzt.values() and fk.schaut(stuehle[nm].position + Vector3(0, 0.7, 0), 2.8, 0.88):
			return ["stuhl", nm]
	if fk.schaut(node.global_transform * Vector3(0, 0.4, -0.6), 4.6, 0.88):
		return ["garten"]
	return []


func prompt(t: Array) -> String:
	if t[0] == "stuhl":
		return "[E] Hinsetzen" if t[1] == fk.ich() else "[E] Auf den Stuhl von %s setzen" % t[1]
	return "[E] Opas Garten: %d von %d winzigen Bäumen" % [mini_n, main.MAX_ZONE]


func use(t: Array) -> void:
	if t[0] == "stuhl":
		var n: Node3D = stuehle.get(t[1])
		if n == null:
			return
		var lp = main.local_player
		lp.global_position = n.position + Vector3(0, 0.62, 0)
		lp.velocity = Vector3.ZERO
		lp.yaw = n.rotation.y
		ich_sitze = true
		setzen.rpc(t[1])
		return
	main.notify_local(OPA_SAGT[randi() % OPA_SAGT.size()])
	for m in minis:  # einmal durchpusten
		var tw: Tween = m.create_tween()
		tw.tween_property(m, "rotation:z", 0.16, 0.2)
		tw.tween_property(m, "rotation:z", -0.1, 0.25)
		tw.tween_property(m, "rotation:z", 0.0, 0.3)


func fill() -> void:
	pass


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var o := plaetze()
	if o.size() < 6:
		f.append("campjahr nur %d Plätze für Schmuck" % o.size())
	for i in 25:
		var p := mini_ort(i)
		if absf(p.x) > 2.45 or p.z < -1.4 or p.z > 1.4:
			f.append("campjahr Mini-Baum %d neben dem Beet" % i)
		for j in i:
			if p.distance_to(mini_ort(j)) < 0.33:
				f.append("campjahr Mini-Bäume %d und %d zu eng" % [i, j])
	var alt = main.prog.get("stuehle")
	main.prog.erase("stuehle")
	var c: Vector3 = main._flat(main.FIRE_POS)
	if stuhl(1, c + Vector3(1.0, 0, 0), 0.0) or stuhl(1, LP.ort("Museum"), 0.0):
		f.append("campjahr Stuhl am falschen Platz")
	var frei := range(24).map(func(i): return c + Vector3.LEFT.rotated(Vector3.UP, i * TAU / 24.0) * 5.8).filter(func(p): return stuhl_frei(p, ""))
	if frei.is_empty() or not stuhl(1, frei[0], 0.0) or main.prog.stuehle.size() != 1:
		f.append("campjahr Stuhl kommt nicht")
	if alt == null:
		main.prog.erase("stuehle")
	else:
		main.prog["stuehle"] = alt
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var ma = main
	var feuer: Vector3 = ma._flat(ma.FIRE_POS)
	for z in 4:
		ma.shot_posen.append(["j_zeit%d" % z, func():
			ma.day_time = 0.45
			ma.prog["klima"] = {"tage": z * TAGE}
			_schmuck()
			var o: Vector3 = orte[0]
			ma._pose(o.lerp(feuer, 0.45) + Vector3(0, 0.2, 0), o + Vector3(0, 0.6, 0), -0.1)
			await get_tree().create_timer(2.5).timeout])
	ma.shot_posen.append(["j_garten", func():
		var b := {}
		for z in range(1, 22):
			b["holz_%d" % z] = true
		ma.prog["book"] = b
		ma._pose(node.global_transform * Vector3(0.8, 0, -4.0), node.global_position + Vector3(0, 0.3, 0), -0.25)
		await get_tree().create_timer(2.0).timeout])
	ma.shot_posen.append(["j_stuhl", func():
		ma.prog["stuehle"] = {fk.ich(): [feuer.x - 5.5, feuer.z + 5.0, 0.7]}
		_stuehle_bauen()
		ma._pose(feuer + Vector3(-7.2, 0.2, 2.4), feuer + Vector3(-5.5, 0.6, 5.0), -0.2)
		await get_tree().create_timer(1.2).timeout])
