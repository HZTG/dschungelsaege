extends Node
## Prüfung --host --schalter (mit Bild, auch --mobile): ändert ein Schalter wirklich etwas, oder wird er nur gespeichert? Jeder wird einmal
## verstellt, dazwischen ein Foto oder eine Messung. Bild-Schalter müssen das Bild deutlich mehr ändern als das bloße Warten (Wind, Licht).
## Druckt SCHALTER-Zeilen und legt je Bild-Schalter snap_schalter_NAME.png ab: links vorher, rechts nachher.

## [Name, Wert davor, Wert danach, nur "pc" oder "handy" ("" = beide)]
const BILDER := [["view", 60.0, 300.0, "pc"], ["fov", 60.0, 100.0, ""], ["pixel", 0, 3, ""], ["schaerfe", 100.0, 50.0, "pc"], ["quality", 2, 0, ""],
	["hud", 0.7, 1.4, ""], ["kompass", 0.8, 2.0, ""], ["farb", 0, 2, ""], ["minikarte", true, false, "pc"], ["show_fps", false, true, "pc"], ["knopf", 80.0, 130.0, "handy"], ["zoom", 2.5, 8.0, ""]]
const WARTE := 2.5
const MAL := 1.5

var main: Node
var schlecht := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	while not main.in_game or main.local_player == null:
		await get_tree().process_frame
	while is_instance_valid(main.menues.lade_ebene):
		await get_tree().process_frame
	await _s(5.0)
	main.open_overlay("")
	main.cfg.auto_q = false
	var p: Node3D = main.local_player
	main.cfg.umgebung = 0.0
	p.position = main._polar(1, 1.0, 0.5) + Vector3.UP  # im Wald laufen keine Tiere durchs Bild
	var weg_v: Vector3 = p.position - main.CENTER
	p.yaw = atan2(-weg_v.x, -weg_v.z)
	await _s(3.0)
	for b in BILDER:
		if b[3] != "" and (b[3] == "handy") != main.mobile:
			continue
		if (b[0] == "zoom") == p.first_person:  # der Abstand zählt nur von hinten
			p.toggle_view()
		main._set_cfg(b[0], b[1])
		await _s(WARTE)
		var a := await _foto()
		await _s(WARTE)
		var ruhe := _anders(a, await _foto())
		main._set_cfg(b[0], b[2])
		await _s(WARTE)
		var z := await _foto()
		var neu := _anders(a, z)
		_sag(b[0], neu > ruhe * MAL and neu > 0.0004, "Bild %.4f anders, ohne Verstellen %.4f" % [neu, ruhe])
		var beide := Image.create(a.get_width() * 2, a.get_height(), false, Image.FORMAT_RGB8)
		beide.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
		beide.blit_rect(z, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i(a.get_width(), 0))
		beide.save_png("user://snap_schalter_%s.png" % b[0])
		main._set_cfg(b[0], main.cfg_anfang[b[0]])
	for k in ["vol", "sfx"]:
		main.cfg.musik = 0.0
		var laut := []
		for w in [100.0, 0.0]:
			main._set_cfg(k, w)
			await _s(3.0)
			laut.append(await _pegel())
		main._set_cfg(k, 100.0)
		_sag(k, laut[0] > laut[1] + 6.0, "Ton %.0f dB, auf 0 gestellt %.0f dB" % laut)
	var stark := []
	for w in [true, false]:
		main._set_cfg("shake", w)
		await _s(1.0)
		p.shake_amt = 0.0
		p.shake(1.0)
		stark.append(p.shake_amt)
	_sag("shake", stark[0] > 0.5 and stark[1] < 0.5, "Wackeln %.2f, aus %.2f" % stark)
	get_viewport().disable_3d = true
	var bilder := []
	for w in [30, 120]:
		main._set_cfg("fps", w)
		await _s(1.0)
		var ab := Engine.get_process_frames()
		await _s(3.0)
		bilder.append((Engine.get_process_frames() - ab) / 3.0)
	get_viewport().disable_3d = false
	_sag("fps", bilder[0] < 33.0 and bilder[1] > bilder[0] * 1.2, "Bilder je Sekunde bei 30: %.0f, bei 120: %.0f" % bilder)
	if not main.mobile:
		var weg := []
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		for w in [[1.0, false], [2.0, false], [1.0, true]]:
			main._set_cfg("sens", w[0])
			main._set_cfg("maus_um", w[1])
			var alt := Vector2(p.yaw, p.pitch)
			var e := InputEventMouseMotion.new()
			e.relative = Vector2(20, 20)
			e.screen_relative = e.relative
			p._unhandled_input(e)
			weg.append(Vector2(p.yaw, p.pitch) - alt)
		_sag("sens", absf(weg[1].x) > absf(weg[0].x) * 1.8, "Drehung %.3f, doppelt schnell %.3f" % [weg[0].x, weg[1].x])
		_sag("maus_um", weg[0].y * weg[2].y < 0.0, "Blick %.3f, umgedreht %.3f" % [weg[0].y, weg[2].y])
	print("SCHALTER ENDE %s" % ("OK" if schlecht == 0 else "FAIL %d" % schlecht))
	get_tree().quit()


func _s(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _sag(k: String, gut: bool, was: String) -> void:
	schlecht += int(not gut)
	print("SCHALTER %s %s  %s" % [k, "ok" if gut else "FAIL", was])


func _foto() -> Image:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(800, 800 * im.get_height() / im.get_width(), Image.INTERPOLATE_LANCZOS)
	return im


## Mittlerer Unterschied je Bildpunkt, 0 bis 1
func _anders(a: Image, b: Image) -> float:
	return float(a.compute_image_metrics(b, false).mean) / 255.0


func _pegel() -> float:
	var hoch := -200.0
	for i in 5:
		main.play_sfx("pop", null, 15.0)
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 200:
			hoch = maxf(hoch, AudioServer.get_bus_peak_volume_left_db(0, 0))
			await get_tree().process_frame
	return hoch
