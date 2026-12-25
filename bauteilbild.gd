extends RefCounted
## Malt die Bilder der Bauteile für die Bau-Leiste (main._build_bar_tick) aus den echten Teilen: icons/pc_teil<Nummer>.png.
## Aufruf mit Bildschirm: --host --shot --bauteilbilder. Danach einmal --import. Nur Teile, die noch kein eigenes Bild haben.


func los(main: Node) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(512, 512)
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	main.add_child(sv)
	var welt := WorldEnvironment.new()
	welt.environment = Environment.new()
	welt.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	welt.environment.ambient_light_color = Color.WHITE
	welt.environment.ambient_light_energy = 0.55
	sv.add_child(welt)
	var sonne := DirectionalLight3D.new()
	sonne.rotation_degrees = Vector3(-45, 150, 0)
	sonne.light_energy = 1.1
	sv.add_child(sonne)
	var cam := Camera3D.new()
	cam.fov = 28.0
	sv.add_child(cam)
	for t in main.PIECES.size():
		var pc: Dictionary = main.PIECES[t]
		if pc.has("m") and not pc.get("f", "") in ["blumenkuebel", "camp2", "foerder"]:
			continue
		var n := Node3D.new()
		sv.add_child(n)
		main._build_piece(t, n, false)
		var ab := AABB()
		for v in n.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = n.global_transform.affine_inverse() * v.global_transform * v.get_aabb()
			ab = a if ab.size == Vector3.ZERO else ab.merge(a)
		for l in n.find_children("*", "Label3D", true, false):
			l.visible = false
		var mitte := ab.get_center()
		cam.position = mitte + Vector3(0.6, 0.45, -1.0).normalized() * ab.size.length() * 2.15
		cam.look_at(mitte)
		for k in 3:
			await main.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im = im.get_region(im.get_used_rect())
		var s := maxi(im.get_width(), im.get_height())
		var q := Image.create(s, s, false, Image.FORMAT_RGBA8)
		q.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), (Vector2i(s, s) - im.get_size()) / 2)
		q.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		q.save_png("res://icons/pc_teil%d.png" % t)
		n.queue_free()
	sv.queue_free()
