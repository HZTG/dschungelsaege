extends "res://spassort.gd"
## Update 206: Die Tanzfläche vor der Bühne (campmusik.TANZ) kann man ausbauen, zwei Wünsche in wuensche.gd: der bunte Boden leuchtet im Takt,
## und darüber dreht sich die Glitzerkugel. Beides ist nur zum Spaß. Gebaut wird aus einer Fläche und wenigen einfachen Teilen.

const PLATZ := AABB(Vector3(-2.9, 0, -3.2), Vector3(5.8, 4.6, 6.0))
const R := 2.6
const HOCH := 0.05
const KUGEL_Y := 3.7

var stoff: ShaderMaterial
var ball: Node3D
var hatte := -1


func offen() -> bool:
	return true


## Der Wünsche-Teil fragt nur nach node: die Fläche war schon immer da
func ort_da() -> bool:
	return node != null


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.juke == null:
		return
	if node == null:
		node = Node3D.new()
		node.name = "Tanzboden"
		main.add_child(node)
		node.global_position = main._flat(main.FIRE_POS) + fk.campmusik.TANZ
	var n: int = int(fk.wuensche.hat("tanzboden")) + int(fk.wuensche.hat("glitzerkugel"))
	if n != hatte:
		hatte = n
		_aufbauen(n)
	if headless or stoff == null or main.local_player == null or main.local_player.global_position.distance_to(node.global_position) > 60.0:
		return
	var an: bool = main.juke.playing and not main.band_pause()
	stoff.set_shader_parameter("schlag", main.juke.puls() if an else 0.0)
	stoff.set_shader_parameter("laut", 1.0 if an else 0.25 if main.is_night() else 0.0)
	var fuss := PackedVector2Array()
	for p in main.players_node.get_children():
		var o: Vector3 = p.global_position - node.global_position
		if fuss.size() < 5 and o.y < 0.6:
			fuss.append(Vector2(o.x, o.z))
	while fuss.size() < 5:
		fuss.append(Vector2(99, 99))
	stoff.set_shader_parameter("fuss", fuss)
	if ball:
		ball.rotation.y += delta * (1.2 if an else 0.3)


func _aufbauen(n: int) -> void:
	for k in node.get_children():
		k.queue_free()
	stoff = null
	ball = null
	if n < 1:
		return
	fk.rolle(node, R + 0.14, HOCH, Vector3(0, HOCH * 0.5, 0), Color(0.42, 0.25, 0.12), 12)
	var c := CylinderMesh.new()
	c.top_radius = R
	c.bottom_radius = R
	c.height = 0.01
	c.radial_segments = 12
	stoff = ShaderMaterial.new()
	stoff.shader = preload("res://shaders/tanzboden.gdshader")
	stoff.set_shader_parameter("kugel", float(n > 1))
	c.material = stoff
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.position.y = HOCH + 0.01
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 90.0
	node.add_child(mi)
	if n > 1:
		_kugel()


## Ein Mast am Rand mit einem Arm bis über die Mitte, daran hängt die Kugel
func _kugel() -> void:
	var holz := Color(0.45, 0.27, 0.13)
	var z := -R - 0.35
	fk.rolle(node, 0.13, KUGEL_Y + 0.8, Vector3(0, (KUGEL_Y + 0.8) * 0.5, z), holz)
	fk.kiste(node, Vector3(0.16, 0.16, -z + 0.4), Vector3(0, KUGEL_Y + 0.72, z * 0.5 + 0.05), holz)
	fk.kiste(node, Vector3(0.12, 0.12, 1.2), Vector3(0, KUGEL_Y + 0.32, z + 0.42), holz, Vector3(-PI / 4, 0, 0))
	fk.kiste(node, Vector3(0.03, 0.3, 0.03), Vector3(0, KUGEL_Y + 0.52, 0), Color(0.2, 0.18, 0.16))
	fk.kollision(node, [[Vector3(0.3, KUGEL_Y, 0.3), Vector3(0, KUGEL_Y * 0.5, z)]])
	ball = _spiegelball(0.42)
	ball.position.y = KUGEL_Y
	node.add_child(ball)


## Kantige Kugel aus hellen und dunklen Plättchen
func _spiegelball(r: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(i: int, k: int) -> Vector3:
		var a := PI * i / 7.0
		var b := TAU * k / 12.0
		return Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)) * r
	for i in 7:
		for k in 12:
			var ecken := [pt.call(i, k), pt.call(i, k + 1), pt.call(i + 1, k + 1), pt.call(i + 1, k)]
			var hell: float = [0.55, 0.95, 0.75][(i * 5 + k * 7) % 3]
			st.set_normal(((ecken[0] + ecken[1] + ecken[2] + ecken[3]) as Vector3).normalized())
			st.set_color(Color(hell, hell, hell * 1.04))
			for e in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(ecken[e])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic = 0.3
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = Color(0.35, 0.36, 0.4)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.visibility_range_end = 90.0
	return mi


func selbsttest() -> Array:
	var f := []
	if node == null or not fk.wuensche.steht("tanzboden"):
		return ["tanzboden fehlt"]
	var w = main.prog.get("wuensche")
	main.prog["wuensche"] = {}
	for id in ["tanzboden", "glitzerkugel"]:
		if fk.wuensche.naechster("tanzboden") != id and main.unlocked_zone >= 8:
			f.append("tanzboden: nächster Wunsch ist %s statt %s" % [fk.wuensche.naechster("tanzboden"), id])
		main.prog.wuensche[id] = true
	_aufbauen(2)
	if stoff == null or ball == null:
		f.append("tanzboden nicht aufgebaut")
	hatte = -1
	if w == null:
		main.prog.erase("wuensche")
	else:
		main.prog["wuensche"] = w
	return f


func posen() -> void:
	main.shot_posen.append(["tanzboden", func():
		main.day_time = 0.8
		main.prog.get_or_add("wuensche", {}).merge({"tanzboden": true, "glitzerkugel": true})
		fk.bandheld._spiel_lied(2)
		fk.campmusik.tanz_n = 6
		main.local_player.global_position = node.global_position + Vector3(0.7, 0.2, 0.7)
		await get_tree().create_timer(3.0).timeout
		fk.konzert._kamera(node.global_position + Vector3(4.4, 2.6, 5.2), node.global_position + Vector3(-0.3, 1.7, -0.6))
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["tanzboden_tag", func():
		main.day_time = 0.42
		main.prog.get_or_add("wuensche", {}).merge({"tanzboden": true, "glitzerkugel": true})
		fk.konzert._kamera(node.global_position + Vector3(5.0, 3.6, 4.0), node.global_position + Vector3(0, 1.5, 0))
		await get_tree().create_timer(2.0).timeout])
	main.shot_posen.append(["tanzboden_oben", func():
		main.prog["wuensche"] = {"tanzboden": true}
		main.unlocked_zone = 8
		fk.konzert._kamera(node.global_position + Vector3(3.0, 9.0, 5.0), node.global_position + Vector3(-1.0, 0, 0))
		await get_tree().create_timer(3.0).timeout])
