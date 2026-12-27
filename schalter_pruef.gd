extends Node
## Prüfung --host --schalter (mit Bild, auch --mobile): ändert ein Schalter wirklich etwas, oder wird er nur gespeichert? Jeder wird einmal
## verstellt, dazwischen ein Foto oder eine Messung. Bild-Schalter müssen das Bild deutlich mehr ändern als das bloße Warten (Wind, Licht).
## Druckt SCHALTER-Zeilen und legt je Bild-Schalter snap_schalter_NAME.png ab: links vorher, rechts nachher.

## [Name, Wert davor, Wert danach, nur "pc" oder "handy" ("" = beide), Ausschnitt des Bildes, auf den es ankommt (sonst das ganze)]
const BILDER := [["fov", 60.0, 100.0, ""], ["pixel", 0, 3, ""], ["quality", 2, 0, ""],
	["hud", 0.7, 1.4, ""], ["kompass", 0.8, 2.0, "", Rect2(0.2, 0, 0.6, 0.08)], ["farb", 0, 2, ""], ["minikarte", true, false, "pc", Rect2(0.86, 0.76, 0.13, 0.22)], ["show_fps", false, true, "pc", Rect2(0.85, 0.01, 0.12, 0.05)], ["knopf", 80.0, 130.0, "handy"], ["zoom", 2.5, 8.0, ""]]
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
	await _s(8.0)
	for b in BILDER:
		if b[3] != "" and (b[3] == "handy") != main.mobile:
			continue
		if (b[0] == "zoom") == p.first_person:  # der Abstand zählt nur von hinten
			p.toggle_view()
		main._set_cfg(b[0], b[1])
		await _s(WARTE)
		var a := await _foto()
		await _s(WARTE)
		var wo: Rect2 = b[4] if b.size() > 4 else Rect2(0, 0, 1, 1)
		var ruhe := _anders(a, await _foto(), wo)
		main._set_cfg(b[0], b[2])
		await _s(WARTE)
		var z := await _foto()
		var neu := _anders(a, z, wo)
		_sag(b[0], neu > ruhe * MAL and neu > 0.0004, "Bild %.4f anders, ohne Verstellen %.4f" % [neu, ruhe])
		var beide := Image.create(a.get_width() * 2, a.get_height(), false, Image.FORMAT_RGB8)
		beide.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
		beide.blit_rect(z, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i(a.get_width(), 0))
		beide.save_png("user://snap_schalter_%s.png" % b[0])
		main._set_cfg(b[0], main.cfg_anfang[b[0]])
	if not main.mobile:  # weniger Auflösung sieht man an den feinen Kanten, nicht an den Farben
		if not p.first_person:
			p.toggle_view()
		var formen := []  # im Wald verdecken die nahen Bäume die fernen: zählen, was gezeichnet wird
		for w in [60.0, 300.0, 60.0]:
			main._set_cfg("view", w)
			await _s(WARTE)
			formen.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)
		_sag("view", formen[1] > maxf(formen[0], formen[2]) * 1.2, "%.0f Tausend Dreiecke bei 60 m, %.0f bei 300 m, wieder 60 m: %.0f" % formen)
		main._set_cfg("view", main.cfg_anfang.view)
		var fein := []
		for w in [100.0, 50.0, 100.0]:
			main._set_cfg("schaerfe", w)
			await _s(WARTE)
			fein.append(_kanten(await _foto()))
		_sag("schaerfe", fein[1] < minf(fein[0], fein[2]) * 0.9, "feine Kanten %.4f, bei 50 %%: %.4f, wieder 100 %%: %.4f" % fein)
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
	for w in [15, 120]:
		main._set_cfg("fps", w)
		await _s(1.0)
		var ab := Engine.get_process_frames()
		await _s(3.0)
		bilder.append((Engine.get_process_frames() - ab) / 3.0)
	get_viewport().disable_3d = false
	_sag("fps", bilder[0] < 17.0 and bilder[1] > bilder[0] * 1.2, "Bilder je Sekunde bei 15: %.0f, bei 120: %.0f" % bilder)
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
	return im


## Mittlerer Unterschied je Bildpunkt, 0 bis 1
func _anders(a: Image, b: Image, wo: Rect2) -> float:
	var r := Rect2i(wo.position * Vector2(a.get_size()), wo.size * Vector2(a.get_size()))
	return float(a.get_region(r).compute_image_metrics(b.get_region(r), false).mean) / 255.0


## Was beim halb so großen Bild verloren geht
func _kanten(im: Image) -> float:
	var mitte := im.get_region(Rect2i(Vector2(im.get_size()) * Vector2(0.15, 0.3), Vector2(im.get_size()) * Vector2(0.6, 0.45)))
	var grob := mitte.duplicate() as Image
	grob.resize(mitte.get_width() / 2, mitte.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	grob.resize(mitte.get_width(), mitte.get_height(), Image.INTERPOLATE_BILINEAR)
	return float(mitte.compute_image_metrics(grob, false).mean) / 255.0


func _pegel() -> float:
	var hoch := -200.0
	var lang: Array = main.sfx.keys().filter(func(k): return not k in main.UMGEBUNG and not k.begins_with("bett_") and not k.begins_with("l_") and main.sfx[k].get_length() < 1.5)
	lang.sort_custom(func(a, b): return main.sfx[a].get_length() > main.sfx[b].get_length())  # kurze Töne sind vorbei, bevor ein langsames Bild hinhört
	for i in 5:
		main.play_sfx(lang[i], null, 10.0)
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 600:
			hoch = maxf(hoch, AudioServer.get_bus_peak_volume_left_db(0, 0))
			await get_tree().process_frame
	return hoch
