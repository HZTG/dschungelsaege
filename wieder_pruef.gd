extends Node
## Prüfung --wieder=N (ohne --host): Hauptmenü -> Welt -> Hauptmenü, N-mal. Druckt je Runde Zeiten, Knoten und Speicher:
## bleibt aus dem alten Spiel etwas hängen, wächst es von Runde zu Runde. Hängt an root, denn main wird jedes Mal neu gebaut.

var mal := 3


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in mal:
		await _warte(func(): return _main() and not _main().in_game and _main().is_node_ready())
		await get_tree().create_timer(2.0, true, false, true).timeout
		_druck("MENUE", i, 0)
		var t := Time.get_ticks_msec()
		_main().startmenu._los(2, i > 0)
		await _warte(func(): return _main() and _main().in_game)
		var drin := Time.get_ticks_msec() - t
		await _warte(func(): return not is_instance_valid(_main().menues.lade_ebene))
		_druck("WELT ", i, Time.get_ticks_msec() - t, " bis in_game %d ms" % drin)
		await get_tree().create_timer(5.0, true, false, true).timeout
		t = Time.get_ticks_msec()
		var alt := _main()
		alt._show_menu("Zurück im Hauptmenü.", true)
		await _warte(func(): return _main() and _main() != alt and _main().is_node_ready())
		_druck("ZURUECK", i, Time.get_ticks_msec() - t)
	print("WIEDER FERTIG")
	get_tree().quit()


func _main() -> Node:
	var m := get_tree().current_scene
	return m if m and "in_game" in m else null


func _warte(bis: Callable) -> void:
	while not bis.call():
		await get_tree().process_frame


func _druck(was: String, i: int, ms: int, mehr := "") -> void:
	print("WIEDER %s %d  %d ms%s  Knoten %d  verwaist %d  Objekte %d  Dinge %d  Speicher %.1f MB  Grafik %.1f MB" % [was, i + 1, ms, mehr, get_tree().get_node_count(),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
