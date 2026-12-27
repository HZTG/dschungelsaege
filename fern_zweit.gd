extends Node
var main: Node
func _ready() -> void:
	_lauf.call_deferred()
func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(3.0).timeout
	var von := 14
	var bis := 25
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--z="):
			von = int(a.get_slice("=", 1).get_slice(",", 0))
			bis = int(a.get_slice(",", 1))
	var cam := Camera3D.new()
	cam.far = 400.0
	cam.fov = 70
	add_child(cam)
	main.local_player.set_physics_process(false)
	var tor: Node = main.draussen.wald.tor
	for z in range(von, bis + 1):
		main.unlocked_zone = z - 1
		main._rebuild_zone_stuff(z - 1)
		var blatt := Image.create(7 * 480, 2 * 270, false, Image.FORMAT_RGB8)
		for k in 7:
			var x: Transform3D = tor.ort(z, k)
			main.local_player.global_position = x * Vector3(1.5, 0.5, -14.0)
			main.build_all_near(x.origin)
			if not tor.tore.has(Vector2i(z, k)):
				tor.bauen(z, k)
			for art in 2:
				for i in 14 if art == 0 else 6:
					main.day_time = 0.45
					for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
						c.visible = false
					main.local_player.visible = false
					if art == 0:
						cam.look_at_from_position(x * Vector3(0.0, 4.5, -17.0), x * Vector3(0, 2.0, 0))
					else:
						cam.look_at_from_position(x * Vector3(0, 42.0, -14.0), x * Vector3(0, 0, 0))
					cam.make_current()
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im.resize(480, 270)
				blatt.blit_rect(im, Rect2i(0, 0, 480, 270), Vector2i(k * 480, art * 270))
		blatt.save_png("user://snap_tor_%02d.png" % z)
		print("BILD ", z)
	print("FERTIG")
	get_tree().quit()
