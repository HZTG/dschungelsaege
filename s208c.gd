extends Node
var main: Node
var last := {}

func zeit() -> float:
	var f := FileAccess.open("/proc/self/stat", FileAccess.READ)
	var w := f.get_line().get_slice(") ", 1).split(" ")
	return (float(w[11]) + float(w[12])) * 10.0

func bild(n := 12) -> float:
	for i in 5:
		await get_tree().process_frame
	var ab := zeit()
	for i in n:
		await get_tree().process_frame
	return (zeit() - ab) / n

func ri(v: Viewport) -> Array:
	var r := v.get_viewport_rid()
	return [0, 1].map(func(t): return [1, 2].map(func(w): return RenderingServer.viewport_get_render_info(r, t, w)))

func band(wo: String) -> void:
	var fk: Node = main.funktionen
	var z: Node = fk.bandheld.zauber
	for q in [0, 2]:
		main.cfg.auto_q = false
		main.cfg.spar = 0
		main.cfg.quality = q
		main._apply_settings()
		for v in z.bilder.values():
			RenderingServer.viewport_set_measure_render_time(v.vp.get_viewport_rid(), true)
		await get_tree().create_timer(1.0).timeout
		var an: float = await bild()
		var haupt := ri(get_viewport())
		var je := z.bilder.values().map(func(v): return ri(v.vp))
		for v in z.bilder.values():
			v.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var aus: float = await bild()
		for v in z.bilder.values():
			v.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var an2: float = await bild()
		var ba: Array = []
		for b in fk.bandheld.bahnen.values():
			b.n.visible = false
		var ohne: float = await bild()
		var hb := ri(get_viewport())
		for b in fk.bandheld.bahnen.values():
			b.n.visible = true
		fk.bandheld.anzeige.visible = false
		var oa: float = await bild()
		fk.bandheld.anzeige.visible = true
		print("S208 %s q%d Bilder=%d [[Aufrufe-typ],...] haupt[sichtbar,schatten][dreiecke,aufrufe]=%s je=%s  ms an %.0f / %.0f aus %.0f, ohne Notenbahnen %.0f %s, ohne Anzeige %.0f" % [wo, q, je.size(), haupt, je, an, an2, aus, ohne, hb, oa])

func boden() -> void:
	main.cfg.auto_q = false
	var t: Node = main.funktionen.tanzboden
	for q in [0, 2]:
		main.cfg.quality = q
		main._apply_settings()
		main._pose(t.node.global_position + Vector3(4.4, 0.5, 5.2), t.node.global_position, -0.25)
		await get_tree().create_timer(3.0).timeout
		for n in [0, 1, 2, 0]:
			t._aufbauen(n)
			t.hatte = n
			t.set_process(n > 0)
			var ms: float = await bild(20)
			print("S208 tanzboden q%d stufe=%d ms %.0f %s" % [q, n, ms, ri(get_viewport())])

