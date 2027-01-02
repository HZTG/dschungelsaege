extends Node
## Nur zum Fotografieren und Nachprüfen mit echten Tasten, kommt nicht ins Spiel
var main: Node

func _foto(n: String) -> void:
	for i in 2:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://snap_%s.png" % n)
	print("B224 ", n)

func _w(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _t(k: int, an: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = an
	Input.parse_input_event(e)
	await _w(0.06)

func _tipp(k: int) -> void:
	await _t(k, true)
	await _t(k, false)

func los() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tu: Node = main.tutor
	main.ui_root.visible = true
	main.open_overlay("")
	await _w(1.0)
	main.cfg.tut = 0
	tu.setze(tu.schritte.find_custom(func(d): return d[3] == "zeit"))
	await _w(0.1)
	main.local_player.global_position = main.tut_fee.global_position + Vector3(1.5, -0.5, 1.5)
	await _w(0.5)
	var i: int = tu.schritt()
	tu.shown = -1
	await _w(0.3)
	print("L224 nah ", main.lumi_near(), " Anteil getippt ", tu.tafel_text.visible_ratio)
	await _tipp(KEY_E)
	print("L224 1. Druck zeigt den ganzen Satz ", tu.tafel_text.visible_ratio == 1.0 and tu.schritt() == i)
	for n in 6:
		await _tipp(KEY_E)
		await _tipp(KEY_SPACE)
	print("L224 nach Hämmern noch da ", tu.schritt() == i, " gelesen ", tu.lese_t)
	await _foto("lumi_halb")
	await _w(3.0)
	await _foto("lumi_voll")
	await _tipp(KEY_E)
	await _w(0.3)
	print("L224 danach weiter ", tu.schritt() != i, " fertig ", tu.fertig())
	tu.ruhe_t = 99.0
	await _tipp(KEY_F4)
	await _w(1.5)
	print("L224 F4: holt zurück ", tu.tafel.visible, " ", tu.tafel_text.get_parsed_text())
	await _foto("lumi_f4")
	tu.setze(0)
	await _w(0.5)
	await _t(KEY_F4, true)
	await _foto("f4_halten")
	await _w(0.6)
	print("L224 F4: halten überspringt ", tu.fertig())
	await _t(KEY_F4, false)
	var lp: Node3D = main.local_player
	var o := lp.global_position
	main.film.szene(20.0, func(_x): return [o + Vector3(6, 4, 6), o], "", "", 1.0, func(_x): pass, func(): pass)
	await _w(1.0)
	for n in 5:
		await _tipp(KEY_SPACE)
		await _tipp(KEY_E)
	print("L224 Film nach Tippen noch an ", main.film.an)
	await _t(KEY_SPACE, true)
	await _foto("film_halten")
	await _w(0.7)
	print("L224 Film nach Halten aus ", not main.film.an)
	await _t(KEY_SPACE, false)
	main.tor.gefragt_ms = -99999
	main.open_overlay("ende")
	print("L224 auf ", main.overlay_kind, " ", main.tor.dauer, " ", main.tor.art)
	await _w(0.3)
	print("L224 vor Esc ", main.overlay_kind, " ", main.tor.seit(main.tor.ab_ms), " ", main.tor.zu_frueh())
	await _tipp(KEY_ESCAPE)
	print("L224 nach Esc ", main.overlay_kind)
	await _tipp(KEY_E)
	print("L224 Fenster noch da ", main.overlay_kind, " Dauer ", main.tor.dauer)
	await _foto("fenster_halb")
	await _w(main.tor.dauer)
	await _foto("fenster_voll")
	await _tipp(KEY_ESCAPE)
	print("L224 Fenster zu ", main.overlay_kind == "")
	for an in [true, false, true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_TAB
		e.pressed = an
		Input.parse_input_event(e)
	await _w(0.1)
	print("L224 Rucksack nach Doppeldruck offen ", main.overlay_kind)
	await _w(0.5)
	await _foto("rucksack")
	await _tipp(KEY_TAB)
	print("L224 Rucksack zu ", main.overlay_kind == "")
	get_tree().quit()
