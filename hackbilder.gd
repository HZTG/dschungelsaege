extends RefCounted
## Kontrollbilder für das Hacken: --hacken=ZONE [--axt=STUFE]. Echter Schlag, echter Fall in starker Zeitlupe,
## je Ablauf ein Bogen snap_<name>.png mit mehreren Bildern (links oben nach rechts unten).

var main: Node
var kam: Camera3D
var baum := -1
const B := Vector2i(480, 270)


func bauen(args: PackedStringArray) -> void:
	var z := 2
	var axt := 0
	for a in args:
		if a.begins_with("--hacken="):
			z = int(a.substr(9))
		elif a.begins_with("--axt="):
			axt = int(a.substr(6))
	main.sync_team([0.0, axt * 5, 20, 0, z, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
	var ziel: Vector3 = main._polar(z, -PI / 2, 0.55)
	for i in main.t_pos.size():
		if main.t_zone[i] == z and main.t_size[i] == 2 and main.t_state[i] == 0 and (baum < 0 or main.tree_pos(i).distance_to(ziel) < main.tree_pos(baum).distance_to(ziel)):
			baum = i
	var tp: Vector3 = main.tree_pos(baum)
	var weg := PackedInt32Array()  # freie Sicht: Nachbarn weg
	for i in main.t_pos.size():
		if i != baum and main.tree_pos(i).distance_to(tp) < 11.0 + main.tree_r(baum) * 3.0:
			weg.append(i)
	main.set_tree_states(weg, 2)
	kam = Camera3D.new()
	main.add_child(kam)
	kam.fov = 60.0
	var lp = main.local_player
	lp.set_meta("reel", true)
	lp.position = tp + Vector3(0, 0.1, main.tree_r(baum) + 1.35)
	lp.yaw = 0.0
	lp.pitch = -0.12
	main.shot_posen.append(["kerbe", _kerbe])
	main.shot_posen.append(["ich", func(): await _ablauf("ich", 16, 0.045, true, false)])
	main.shot_posen.append(["dritte", func(): await _ablauf("dritte", 16, 0.045, false, false)])
	main.shot_posen.append(["fall", func(): await _ablauf("fall", 20, 0.1, false, true)])


func _hol(bogen: Image, k: int) -> void:
	await RenderingServer.frame_post_draw
	var im: Image = main.get_viewport().get_texture().get_image()
	im.resize(B.x, B.y)
	im.convert(Image.FORMAT_RGB8)
	bogen.blit_rect(im, Rect2i(Vector2i.ZERO, B), Vector2i(k % 4 * B.x, k / 4 * B.y))


func _voll() -> void:
	main.t_state[baum] = 0
	main.t_hp[baum] = main.tree_max_hp(baum)
	main._set_tree_visual(baum)


func _kerbe() -> void:
	var tp: Vector3 = main.tree_pos(baum)
	var r: float = main.tree_r(baum)
	var bogen := Image.create(B.x * 4, B.y * 2, false, Image.FORMAT_RGB8)
	main.hg.eigen_baum = baum
	main.hg.kerbe_setzen(baum)
	main.local_player.model.visible = false
	for k in 8:
		main.t_hp[baum] = main.tree_max_hp(baum) * [0.96, 0.75, 0.5, 0.25, 0.08, 0.08, 0.08, 0.5][k]
		main._set_tree_visual(baum)
		kam.position = tp + Vector3([0.0, 0.0, 0.0, 0.0, 0.0, 1.5, -2.4, 1.2][k] * (r + 0.6), 1.7, (r + 2.4) * (0.75 if k > 4 else 1.0))
		kam.look_at(tp + Vector3(0, 1.0, 0))
		kam.current = true
		await main.get_tree().create_timer(0.3).timeout
		await _hol(bogen, k)
	bogen.save_png("user://snap_kerbe_bogen.png")


func _ablauf(name: String, n: int, dt: float, ich: bool, fall: bool) -> void:
	var lp = main.local_player
	var tp: Vector3 = main.tree_pos(baum)
	var r: float = main.tree_r(baum)
	_voll()
	lp.model.visible = true
	if lp.first_person != ich:
		lp.toggle_view()
	lp.set_meta("autochop", true)
	if ich:
		lp.cam.current = true
	else:
		var h: float = main.tree_h(baum)
		kam.position = tp + (Vector3(h * 0.95 + 4.0, h * 0.3 + 1.5, h * 0.15) if fall else Vector3(3.6, 1.9, r + 2.6))
		kam.look_at(tp + (Vector3(0, h * 0.3, -h * 0.45) if fall else Vector3(0, 1.2, r * 0.7)))
		kam.current = true
	await main.get_tree().create_timer(1.0).timeout
	if fall:
		main.t_hp[baum] = main.tree_max_hp(baum) * 0.01
		while main.t_state[baum] == 0:
			await main.get_tree().process_frame
	Engine.time_scale = 0.06
	var bogen := Image.create(B.x * 4, B.y * ((n + 3) / 4), false, Image.FORMAT_RGB8)
	var t := 0.0
	for k in n:
		await _hol(bogen, k)
		t = 0.0
		while t < dt:
			await main.get_tree().process_frame
			t += main.get_process_delta_time()
	Engine.time_scale = 1.0
	bogen.save_png("user://snap_%s_bogen.png" % name)
	lp.remove_meta("autochop")
