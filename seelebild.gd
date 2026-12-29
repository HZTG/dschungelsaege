extends RefCounted
## Runde 219: feste Blicke zum Vergleichen von Farbe, Boden und Oberflächen (--shot --seele, --posen=se_camp,se_nacht nur diese). Dazu je Blick Zeichen-Aufrufe und Bildzeit.


static func posen(m: Node) -> void:
	var c: Vector3 = m._flat(m.CENTER)
	var o := Vector3(0, 1, 0)
	var zone := func(z: int, art := "weg"):
		var b: Array = m.zonen.bild_pose(z, art)
		m._pose(b[0] + Vector3(0, 0.1, 0), b[1], 0.0)
	var blicke := {
		"camp": [0.45, func(): m._pose(m.SPAWN + Vector3(0, 0, 3), c, -0.06)],
		"platz": [0.45, func(): m._pose(c + Vector3(-9, 1, -2), c + Vector3(20, 0, 4), -0.1)],
		"rand": [0.42, func(): m._pose(c + Vector3(-58, 1, 38), c + Vector3(-20, 0, 10), -0.05)],
		"haus": [0.45, func(): m._pose(Vector3(24, 1, 291), Vector3(19.9, 0, 278.8), 0.1)],
		"oben": [0.45, func(): m._pose(c + Vector3(30, 26, 45), c, -0.45)],
		"zone1": [0.45, zone.bind(1)],
		"zone2": [0.45, zone.bind(2)],
		"zone3": [0.45, zone.bind(3, "wald")],
		"zone14": [0.45, zone.bind(14)],
		"zone21": [0.45, zone.bind(21)],
		"fels": [0.45, zone.bind(13, "blick")],
		"abend": [0.735, func(): m._pose(m.SPAWN + Vector3(0, 0, 3), c, -0.06)],
		"nacht": [0.95, func(): m._pose(m.SPAWN + Vector3(0, 0, 3), c, -0.06)],
		"figur": [0.45, func():
			m._pose(c + Vector3(-6, 1, -8), c + Vector3(-6, 0, -30), -0.12)
			m.local_player.toggle_view()],
		"holz": [0.45, func():
			m._pose(m.CENTER + Vector3(0, 1, -50), c + Vector3(0, 0, -90), -0.1)
			for s: ShaderMaterial in [m.leaf_shader, m.bark_shader, m.unterholz.stoff, m.boden_mat]:
				s.set_shader_parameter("holzwelt", Vector4(0, 200, 60, 1))],
		"winter": [0.45, func():
			for s: ShaderMaterial in [m.leaf_shader, m.bark_shader, m.unterholz.stoff, m.boden_mat]:
				s.set_shader_parameter("holzwelt", Vector4.ZERO)
			m.prog["klima"] = {"tage": 9}
			m._pose(m.SPAWN + Vector3(0, 0, 3), c, -0.06)
			await m.get_tree().create_timer(6.0).timeout]}
	for b: String in blicke:
		m.shot_posen.append(["se_" + b, func():
			m.day_time = blicke[b][0]
			m.world_event = ""
			m.open_overlay("")
			m.unlocked_zone = 25 if b in ["zone14", "zone21", "fels"] else 3
			m.cfg.auto_q = false
			await (blicke[b][1] as Callable).call()
			await m.get_tree().create_timer(6.0).timeout
			m.day_time = blicke[b][0]
			m._update_daylight()
			var t := Time.get_ticks_usec()
			for i in 12:
				await m.get_tree().process_frame
			print("SEELE %s aufrufe=%d dreiecke=%d bild=%.0f ms texturen=%.0f MB" % [b, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), (Time.get_ticks_usec() - t) / 12000.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])])
