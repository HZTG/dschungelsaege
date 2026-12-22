extends Node
## Update 109 Stationen umziehen (Adrian: das Camp selbst einrichten). In der Welt: Station ansehen, [U] gedrückt halten,
## unter der Station wächst ein Ring. Ist er voll, hängt ein Geist der Station (echte Form, grün = passt, rot = geht nicht)
## am Blick. Linksklick stellt ab, [R] dreht, Rechtsklick bricht ab. Technisch ist das der alte Bau-Modus-Umzug
## (main.moving_station, req_move_station, set_station, "stations" im Spielstand, sync an alle), mit echtem Geist,
## Platz-Prüfung gegen alle Modelle und Nachziehen von allem, was an der Station hängt (Wege, Deko, Holzhof, Regal ...).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const HALTEN := 0.8
const NICHT := ["teich"]          # der Teich ist ein Loch mit Seerosen und Fröschen: bleibt, wo er ist
const PLATZ_FREI := 4.0           # so viel Luft zum Pflaster-Platz am Lagerfeuer
var halt := 0.0
var ziel := ""
var acc := 0.0
var ring: MeshInstance3D
var aus_umzug := false            # Bau-Modus kam vom Umzug: nach dem Abstellen wieder aus
var liste: Array = []             # Meshes, die im Weg sein können (beim Start gesammelt)
var box_cache := {}               # Station -> lokale Grundriss-Box (Ring)
var teile_cache := {}             # Station -> [[Transform relativ, AABB]] (Platz-Prüfung)
var frei_key := ""
var frei_why := ""


func _ready() -> void:
	main._add_keys("umzug", [KEY_U])


func kann(k: String) -> bool:
	return main.station_pos.has(k) and main.station_nodes.has(k) and not k in NICHT


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null:
		return
	if aus_umzug and not main.build_mode:
		aus_umzug = false
	if main.build_mode or main.overlay_kind != "" or main.mobile:
		_ring(0.0)
		halt = 0.0
		ziel = ""
		return
	acc -= delta
	if acc <= 0.0:
		acc = 0.15
		var t: Array = main.interact.ziel
		ziel = str(t[0]) if not t.is_empty() and kann(str(t[0])) else ""
	if ziel != "" and Input.is_action_pressed("umzug") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		halt += delta
		_ring(halt / HALTEN)
		if halt >= HALTEN:
			starten(ziel)
	else:
		halt = 0.0
		_ring(0.0)


## Unten an der Prompt-Zeile: wie man umzieht
func prompt(s: String) -> String:
	if ziel == "" or main.build_mode or main.mobile:
		return s
	return (s + "     " if s != "" else "") + ("[U] halten: umziehen" if halt <= 0.0 else "umziehen ...")


func starten(k: String) -> void:
	halt = 0.0
	_ring(0.0)
	main.build_mode = true
	main.open_overlay("")
	main.moving_station = k
	main.build_rot = float(main.station_rot.get(k, 0.0))
	main._set_ghost("")
	aus_umzug = true
	_sammeln(k)
	main.play_sfx("klack", main.station_pos[k], -4.0, 0.8)
	main.notify_local("%s umziehen: Linksklick = hier abstellen, [R] drehen, Rechtsklick = abbrechen" % main.BUILDINGS[k].name)


## Nach Abstellen oder Abbrechen: zurück aus dem Bau-Modus, wenn der Umzug ihn gestartet hat
func fertig() -> void:
	if aus_umzug:
		aus_umzug = false
		if main.build_mode:
			main.toggle_build()


## Ring am Boden unter der Station, der beim Halten zuläuft (in der Welt statt im HUD)
func _ring(f: float) -> void:
	if headless:
		return
	if f <= 0.0 or ziel == "":
		if ring:
			ring.visible = false
		return
	if ring == null:
		ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.85
		tm.outer_radius = 1.0
		tm.rings = 24
		tm.ring_segments = 4
		ring.mesh = tm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1, 0.85, 0.3)
		ring.material_override = m
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.add_child(ring)
	var box := _box(ziel)
	var r := maxf(box.size.x, box.size.z) * 0.5 + 0.6
	ring.visible = true
	ring.global_position = main._flat(main.station_pos[ziel]) + Vector3(0, 0.12, 0)
	ring.scale = Vector3(r, 0.15, r) * clampf(f, 0.05, 1.0)


## Echter Geist: Kopie aller sichtbaren Modelle der Station (main._paint_ghost färbt ihn grün/rot) + Pfeil nach vorn
func geist(k: String) -> Node3D:
	var g := Node3D.new()
	var sn: Node3D = main.station_nodes.get(k)
	if sn == null:
		return g
	var inv: Transform3D = sn.global_transform.affine_inverse()
	for mi in sn.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var t: Transform3D = inv * mi.global_transform
		if (t * mi.get_aabb()).size.length() > 40.0:
			continue
		var m := MeshInstance3D.new()
		m.mesh = mi.mesh
		m.transform = t
		g.add_child(m)
	var box := _box(k)
	var pfeil := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.5, 0.15, 1.4)
	pfeil.mesh = pm
	pfeil.position = Vector3(0, 0.1, box.position.z - 1.0)
	g.add_child(pfeil)
	return g


func _box(k: String) -> AABB:
	if not box_cache.has(k) and main.stationen and main.station_nodes.has(k):
		box_cache[k] = main.stationen._aabb(main.station_nodes[k])
	return box_cache.get(k, AABB(Vector3(-3, 0, -3), Vector3(6, 3, 6)))


## Alle Modelle sammeln, die beim Umzug im Weg stehen können (einmal pro Umzug, nicht pro Bild)
func _sammeln(k: String) -> void:
	box_cache.erase(k)
	teile_cache.erase(k)
	frei_key = ""
	liste.clear()
	var sn: Node3D = main.station_nodes.get(k)
	var flex := []  # suchen sich selbst einen neuen Platz
	for n in [main.holzhof.node if main.holzhof else null, main.regal.node if main.regal else null]:
		if n:
			flex.append(n)
	if main.meinbaum:
		for t in main.meinbaum.baeume:
			flex.append(t.node)
	for mi in main.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null or (sn and sn.is_ancestor_of(mi)):
			continue
		if main.players_node.is_ancestor_of(mi):
			continue
		if main.build_ghost and is_instance_valid(main.build_ghost) and main.build_ghost.is_ancestor_of(mi):
			continue
		var w: AABB = mi.global_transform * mi.get_aabb()
		if w.size.y < 0.15 or maxf(w.size.x, w.size.z) > 30.0 or w.position.y > 3.0 or _flat_d(w.get_center(), main.CENTER) > 110.0:
			continue
		var weg := false
		for f in flex:
			if f.is_ancestor_of(mi):
				weg = true
		if weg:
			continue
		liste.append(mi)
	for mmi in main.get_children():  # Zaun und Holzstapel im Viertel
		if mmi is MultiMeshInstance3D and mmi.has_meta("camp_mm") and mmi.multimesh:
			for xf in mmi.get_meta("xfs", []):
				liste.append([mmi.global_transform * (xf as Transform3D), mmi.multimesh.mesh.get_aabb(), mmi])


func _flat_d(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## "" = die Station passt hier hin, sonst der Grund (kurz). Prüft mit dem echten Grundriss gegen alle Modelle.
func frei(k: String, p: Vector3, rot: float) -> String:
	p = Vector3(roundf(p.x), 0, roundf(p.z))  # so rastet req_move_station ein, geprüft wird der echte Platz
	rot = snappedf(rot, PI / 4.0)
	var key := "%s|%.1f|%.1f|%.2f" % [k, p.x, p.z, rot]
	if key == frei_key:
		return frei_why
	frei_key = key
	frei_why = _frei(k, p, rot)
	return frei_why


func _frei(k: String, p: Vector3, rot: float) -> String:
	if _flat_d(p, main.FIRE_POS) < main.campwege.PLATZ_R + PLATZ_FREI:
		return "Nicht auf den Platz am Lagerfeuer"
	var xf := Transform3D(Basis(Vector3.UP, rot), main._flat(p))
	var teile := _teile(k)
	for t in teile:  # Update 132: Straßen bleiben frei
		for i in [0, 1, 4, 5]:
			if main.LP.auf_strasse(xf * (t[0] as Transform3D) * (t[1] as AABB).get_endpoint(i)):
				return "Nicht auf die Straße"
	var v = main.viertel
	if v:  # im Holzfäller-Viertel: ganz drin, nicht im Zaun
		var ganz_drin := true
		var irgendwas_drin := false
		for t in teile:
			for i in 8:
				var e: Vector3 = xf * (t[0] as Transform3D) * (t[1] as AABB).get_endpoint(i)
				if v.drin(e, 0.6):
					irgendwas_drin = true
				else:
					ganz_drin = false
		if irgendwas_drin and not ganz_drin:
			return "Zu nah am Zaun"
	var cc = preload("res://campcheck.gd")
	for e in liste:
		var exf: Transform3D
		var ebox: AABB
		var wer: Node
		if e is Array:
			exf = e[0]
			ebox = e[1]
			wer = e[2]
		else:
			if not is_instance_valid(e):
				continue
			exf = e.global_transform
			ebox = e.get_aabb()
			wer = e
		if _flat_d(exf.origin, p) > 30.0:
			continue
		for t in teile:  # jedes Teil der Station einzeln (Schild vorm Haus ist kein großer Kasten)
			if cc._tiefe(xf * (t[0] as Transform3D), t[1], exf, ebox) > 0.08:
				print("UMZUGDEBUG ", wer.get_path(), " ", exf.origin, " ", ebox, " p ", p)
				return "Da steht " + _name(wer)
	return ""


## Teile der Station relativ zu ihr: [Transform, AABB] (ohne Ausbau-Deko, die sucht sich ihren Platz selbst)
func _teile(k: String) -> Array:
	if teile_cache.has(k):
		return teile_cache[k]
	var out := []
	var sn: Node3D = main.station_nodes.get(k)
	if sn:
		var inv: Transform3D = sn.global_transform.affine_inverse()
		var deko := sn.get_node_or_null("StDeko")
		for mi in sn.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or not mi.is_visible_in_tree() or (deko and deko.is_ancestor_of(mi)):
				continue
			var t: Transform3D = inv * mi.global_transform
			var b: AABB = t * mi.get_aabb()
			if b.size.length() > 40.0 or b.size.y < 0.15:
				continue
			out.append([t, mi.get_aabb()])
	if out.is_empty():
		out.append([Transform3D(), AABB(Vector3(-2, 0, -2), Vector3(4, 3, 4))])
	teile_cache[k] = out
	return out


func _name(n: Node) -> String:
	var p: Node = n
	while p and p != main:
		if str(p.name).begins_with("station_"):
			var k := str(p.name).substr(8)
			return str(main.BUILDINGS[k].name) if main.BUILDINGS.has(k) else "eine Station"
		p = p.get_parent()
	return "schon etwas"


## Auf allen Rechnern nach set_station: alles, was an Stationen hängt, sucht sich seinen Platz neu
func nachziehen(_k: String) -> void:
	box_cache.clear()
	teile_cache.clear()
	await get_tree().create_timer(0.5).timeout  # nach dem Hops
	if main.stationen:
		main.stationen.neu_platzieren()
	if main.holz2 and main.holz2.has_method("_lage"):
		main.holz2._lage()
	for m in [main.holzhof, main.regal]:
		if m and m.node:
			m._platz()
	if main.meinbaum and not main.meinbaum.baeume.is_empty():
		main.meinbaum._platz()
	if main.campwege:
		main.schilder.setzen()
		main.campwege._bauen()  # Update 132: nur noch die Liste „weit weg von der Straße“
