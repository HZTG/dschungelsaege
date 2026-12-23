extends Node
## Messung (--host --shot --lowq --handymess, am Handy mit --mobile, am PC ohne): Zeichen-Aufrufe, Knoten, Skript-Zeit und Speicher an festen Orten,
## damit man zwei Versionen vergleichen kann. "MESS" = Zahlen, "MESSBILD" = wer im Bild am meisten zeichnet, "MESSSKRIPT" = wer am meisten rechnet.

const TAKTE := 12
var main: Node


func messen() -> void:
	main.cfg.auto_q = false
	print("MESS start_ms=%d lade_ms=%d speicher=%.0f MB hoechstens=%.0f MB" % [int(Engine.get_meta("start_ms", 0)), int(Engine.get_meta("lade_ms", 0)), OS.get_static_memory_usage() / 1048576.0, OS.get_static_memory_peak_usage() / 1048576.0])
	await _warte(40.0)
	var c: Vector3 = main.CENTER + Vector3(0, 1, 0)
	await _ort("camp_anfang", main.SPAWN + Vector3(0, 1, 0), c)
	main.unlocked_zone = 25
	main.money = 1e12
	await _warte(45.0)
	await _ort("camp_spaet", main.SPAWN + Vector3(0, 1, 0), c)
	await _ort("camp_mitte", c, c + Vector3(20, 0, 0))
	await _ort("fabrik", main.FAB_POS + Vector3(-13, 1, 15), main.FAB_POS + Vector3(0, 3, 0))
	for z in [1, 5, 13, 25]:
		var b: Array = main.zonen.bild_pose(z, "weg")
		if not b.is_empty():
			await _ort("zone%d" % z, b[0] + Vector3(0, 0.1, 0), b[1])
	var dr = main.get("draussen")
	if dr and dr.get("insel"):
		main.prog["inseln"] = true
		dr.insel.daten().teil = 5
		var m: Vector3 = preload("res://insel_ort.gd").M
		await _ort("winterinsel", m + Vector3(5, 0.3, 30), m + Vector3(-2, 0, -20))
	print("MESS ende hoechstens=%.0f MB" % (OS.get_static_memory_peak_usage() / 1048576.0))


## ohne 3D-Bild: sonst braucht der Prüf-Rechner Minuten, bis perf_tune und netze.gd fertig sind
func _warte(s: float) -> void:
	get_viewport().disable_3d = s > 4.0
	await get_tree().create_timer(s).timeout
	if s > 4.0:
		get_viewport().disable_3d = false
		await get_tree().create_timer(1.0).timeout


func _ort(wo: String, p: Vector3, hin: Vector3) -> void:
	main.day_time = 0.45
	main.world_event = ""
	main._pose(p, hin, 0.0)
	main.zonen.sofort(p)
	for q in ([1, 0] if main.mobile else [2]):
		main.cfg.quality = q
		main._apply_settings()
		await _warte(20.0 if q > 0 else 2.0)
		main._pose(p, hin, 0.0)
		var ms := 0.0
		var zeichnen := 0
		for i in TAKTE:
			await get_tree().process_frame
			ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			zeichnen += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		print("MESS %s q%d aufrufe=%d dreiecke=%d objekte=%d knoten=%d skript_ms=%.1f speicher=%.0f bildspeicher=%.0f texturen=%.0f" % [wo, q, zeichnen / TAKTE,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), ms / TAKTE, OS.get_static_memory_usage() / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	_wer_zeichnet(wo)
	_wer_rechnet(wo)


func _wer_zeichnet(wo: String) -> void:
	var cam := get_viewport().get_camera_3d()
	var je := {}
	var art := {}
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or not cam.is_position_in_frustum(g.global_transform * g.get_aabb().get_center()):
			continue
		var weit := cam.global_position.distance_to(g.global_position)
		if (g.visibility_range_end > 0.0 and weit > g.visibility_range_end) or weit > cam.far:
			continue
		var t = main.netze.teil_zu.get(g.get_instance_id()) if main.netze else null
		if t and not t.lose:
			continue
		var n := 1
		if g is MeshInstance3D:
			n = g.mesh.get_surface_count() if g.mesh else 0
		elif g is MultiMeshInstance3D:
			n = g.multimesh.mesh.get_surface_count() if g.multimesh and g.multimesh.mesh and g.multimesh.instance_count > 0 else 0
		var x: Node = g
		while x.get_parent() != main:
			x = x.get_parent()
		var k := str(x.name) + ("/" + str(main.get_path_to(g)).get_slice("/", 1) if x != g else "")
		k = k.rstrip("0123456789@")
		je[k] = int(je.get(k, 0)) + n
		art[g.get_class()] = int(art.get(g.get_class(), 0)) + n
	print("MESSNETZ ", wo, " netze=", main.netze.netze.size(), " teile=", main.netze.teile.size(), " lose=", main.netze.teile.filter(func(t): return t.lose).size())
	print("MESSBILD ", wo, " ", art, " ", _oben(je, 25))


func _wer_rechnet(wo: String) -> void:
	var je := {}
	for n: Node in [main] + main.find_children("*", "", true, false):
		if n == self or not is_instance_valid(n) or n.get_script() == null or not n.is_processing() or not n.has_method("_process") or not n.can_process():
			continue
		var t := Time.get_ticks_usec()
		for i in 10:
			n._process(0.016)
		var k: String = (n.get_script() as Script).resource_path.get_file()
		je[k] = int(je.get(k, 0)) + (Time.get_ticks_usec() - t) / 10
	for n: Node in [main] + main.find_children("*", "", true, false):  # was 60-mal (Handy) oder 120-mal (PC) je Sekunde läuft
		if n.get_script() == null or not n.is_physics_processing() or not n.has_method("_physics_process") or n == main.local_player:
			continue
		var t := Time.get_ticks_usec()
		for i in 10:
			n._physics_process(0.008)
		var k: String = "P:" + (n.get_script() as Script).resource_path.get_file()
		je[k] = int(je.get(k, 0)) + (Time.get_ticks_usec() - t) / 10
	var summe := 0
	for k in je:
		summe += je[k]
	print("MESSSKRIPT ", wo, " us=", summe, " ", _oben(je, 30))


func _oben(je: Dictionary, n: int) -> String:
	var ks := je.keys()
	ks.sort_custom(func(a, b): return je[a] > je[b])
	return ", ".join(ks.slice(0, n).map(func(k): return "%s %d" % [k, je[k]]))
