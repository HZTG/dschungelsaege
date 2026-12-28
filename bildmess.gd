extends Node
## Runde 202 (--host --shot --mobile --bildmess, mit --rendering-method mobile): was kosten die Bildpunkte? An festen Orten eines nach dem anderen
## abschalten und die Rechenzeit vergleichen. Auf dem Prüf-Rechner rechnet der Prozessor das Bild: die Zahlen taugen nur zum Vergleichen, nie als Handy-Zeit.
## --messnur=Boden,Lampen = nur diese Schritte. --messort=camp,zone1 nur diese Orte, --messkurz nur das ganze Bild, --stufe=2, je Ort ein Bild snap_bildmess_ORT.png

var main: Node
var nur: PackedStringArray = []
var kurz := false
var schritte: PackedStringArray = []
var stufe := 2


func messen() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--messort="):
			nur = a.substr(10).split(",")
		elif a.begins_with("--stufe="):
			stufe = int(a.substr(8))
		elif a.begins_with("--messnur="):
			schritte = a.substr(10).split(",")
	kurz = "--messkurz" in OS.get_cmdline_user_args()
	process_mode = Node.PROCESS_MODE_ALWAYS
	main.cfg.auto_q = false
	main.cfg.spar = 0
	main.cfg.quality = stufe
	main._apply_settings()
	main.get_viewport().scaling_3d_scale = 1.5
	await _warte(8.0)
	while not main.perf_ganz:  # die verschmolzenen Bauten (netze.gd) gehören dazu
		await get_tree().process_frame
	get_viewport().disable_3d = true
	await main.netze.laden()
	await _warte(5.0)
	var c: Vector3 = main.CENTER + Vector3(0, 1, 0)
	await _ort("camp", main.SPAWN + Vector3(0, 1, 0), c)
	await _ort("campmitte", c, c + Vector3(20, 0, 0))
	await _ort("campnacht", main.SPAWN + Vector3(0, 1, 0), c, 0.95)
	var b: Array = main.zonen.bild_pose(1, "weg")
	await _ort("zone1", b[0] + Vector3(0, 0.1, 0), b[1])
	await _ort("wald1", b[0] + Vector3(7, 0.1, 0), b[1] + Vector3(14, 0, 0))
	await _ort("kerbe", b[0], b[1], 0.45, true)
	b = main.zonen.bild_pose(11, "weg")
	await _ort("zone11", b[0] + Vector3(0, 0.1, 0), b[1])
	print("BILDMESS ende")
	get_tree().paused = false
	get_tree().quit()


func _warte(s: float) -> void:
	get_viewport().disable_3d = true
	await get_tree().create_timer(s).timeout
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame


func _ort(wo: String, p: Vector3, hin: Vector3, tag := 0.45, kerbe := false) -> void:
	if not nur.is_empty() and not wo in nur:
		return
	get_tree().paused = false
	main.day_time = tag
	main.world_event = ""
	if kerbe:  # vor einem halb durchgehackten Baum, daneben ein Stumpf
		var nah: Array = Array(main._trees_near(p, 40.0))
		nah.sort_custom(func(x, y): return main.tree_pos(x).distance_to(p) < main.tree_pos(y).distance_to(p))
		hin = main.tree_pos(nah[0])
		main.t_hp[nah[0]] = main.tree_max_hp(nah[0]) * 0.45
		p = hin + (main._flat(main.CENTER) - hin).normalized() * 3.5 + Vector3(0, 0.6, 0)
		main._set_tree_visual(nah[0])
		main.t_state[nah[1]] = 1
		main._set_tree_visual(nah[1])
	main._pose(p, hin, -0.05)
	main.zonen.sofort(p)
	await _warte(12.0)
	main._pose(p, hin, -0.05)
	main.open_overlay("")
	await _warte(1.0)
	main._update_daylight()
	get_tree().paused = true
	var ganz: Array = await _zeit()
	print("BILDMESS %s Netze %d, davon zu sehen %d, Arten %s, fertig %s" % [wo, main.netze.netze.size(), main.netze.netze.filter(func(n): return n.an > 0).size(), main.netze.shader_zu.keys(), main.netze.fertig])
	print("BILDMESS %s alles: Bildpunkte %.1f ms, Rest %.1f ms, Aufrufe %d, Dreiecke %d" % [wo, ganz[0], ganz[1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_viewport().get_texture().get_image().save_png("user://snap_bildmess_%s.png" % wo)
	if kurz:
		return
	for s in _schritte():
		if not schritte.is_empty() and not s[0].replace(" ", "_") in schritte:
			continue
		var alt := []
		for w in s[1].call():
			alt.append([w[0], w[1], w[0].get(w[1])])
			w[0].set(w[1], w[2])
		if s[0] == "netze":
			_netze(false)
		var t: Array = await _zeit()
		print("BILDMESS %s ohne %s: Bildpunkte %.1f ms (%.0f %% weniger), Rest %.1f ms, Aufrufe %d" % [wo, s[0], t[0], 100.0 * (1.0 - t[0] / ganz[0]), t[1],
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		_netze(true)
		for w in alt:
			w[0].set(w[1], w[2])
	print("BILDMESS %s noch einmal alles %s" % [wo, await _zeit()])


func _netze(an: bool) -> void:
	for n in main.netze.netze:
		RenderingServer.instance_set_visible(n.inst, an and n.an > 0)


## [nur die Bildpunkte, der Rest (Ecken, Schatten)] in ms bei 1920 x 861: zweimal messen, mit vollen und mit einem Viertel der Bildpunkte
func _zeit() -> Array:
	var t := []
	for g in [1.5, 0.75]:
		main.get_viewport().scaling_3d_scale = g
		for i in 12:  # neue Shader-Fassungen werden nebenher übersetzt
			await get_tree().process_frame
		var beste := INF
		for k in 2:
			var ab := _rechenzeit()
			for i in 6:
				await get_tree().process_frame
			beste = minf(beste, (_rechenzeit() - ab) / 6.0)
		t.append(beste)
	var p: float = (t[0] - t[1]) * 4.0 / 3.0
	return [p, t[0] - p]


## Rechenzeit aller Kerne in ms: anders als die Uhr stört es nicht, wenn auf dem Rechner noch anderes läuft
func _rechenzeit() -> float:
	var f := FileAccess.open("/proc/self/stat", FileAccess.READ)
	var w := f.get_line().get_slice(") ", 1).split(" ")
	return (float(w[11]) + float(w[12])) * 10.0


func _weg(l: Array) -> Array:
	return l.map(func(x): return [x, "visible", false])


func _klar(g: GeometryInstance3D) -> bool:
	var m: Material = g.material_override
	if m == null and g is MeshInstance3D and g.mesh and g.mesh.get_surface_count() > 0:
		m = g.get_active_material(0)
	if m is StandardMaterial3D:
		return m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	return m is ShaderMaterial and m.shader and m.shader.code.contains("ALPHA =")


func _schritte() -> Array:
	var e: Environment = main.env_res
	var vp: Viewport = main.get_viewport()
	var alle := func(k: String) -> Array: return main.find_children("*", k, true, false).filter(func(x): return x.is_visible_in_tree())
	var grau := StandardMaterial3D.new()
	grau.albedo_color = Color(0.3, 0.5, 0.2)
	grau.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var boden: Array = alle.call("MeshInstance3D").filter(func(x): return x.material_override == main.boden_mat or x.get_parent() is StaticBody3D and x.mesh and x.mesh.get_aabb().size.x > 1500.0)
	var baeume := []
	for k in main.chunk_vis:
		baeume.append_array(main.chunk_vis[k].inst)
	return [
		["Boden-Muster", func(): return boden.map(func(x): return [x, "material_override", grau])],
		["Boden-Rechnen", func(): return boden.map(func(x): return [x, "material_override", main.boden_mat])],
		["Boden", func(): return _weg(boden)],
		["Baum-Stoffe", func(): return baeume.map(func(x): return [x, "material_override", grau])],
		["Baeume", func(): return _weg(baeume)],
		["netze", func(): return []],
		["Pflanzen", func(): return [[main.plants_root, "visible", false]]],
		["Himmel", func(): return [[e, "background_mode", Environment.BG_COLOR]]],
		["Schatten", func(): return [[main.sun, "shadow_enabled", false]]],
		["zweite Schatten-Stufe", func(): return [[main.sun, "directional_shadow_mode", DirectionalLight3D.SHADOW_ORTHOGONAL]]],
		["Schatten der Baeume", func(): return baeume.map(func(x): return [x, "cast_shadow", 0])],
		["Schatten der Baeume ab Block 2", func(): return baeume.filter(func(x): return x.material_override in main.tempo.fern).map(func(x): return [x, "cast_shadow", 0])],
		["nahe Baum-Stoffe", func(): return baeume.map(func(x): return [x, "material_override", {main.leaf_shader: main.tempo.fern[0], main.bark_shader: main.tempo.fern[1]}.get(x.material_override, x.material_override)])],
		["Schatten ab 25 m", func(): return [[main.sun, "directional_shadow_max_distance", 25.0]]],
		["Lampen", func(): return _weg(alle.call("OmniLight3D") + alle.call("SpotLight3D"))],
		["Glow", func(): return [[e, "glow_enabled", false]]],
		["Dunst", func(): return [[e, "fog_enabled", false]]],
		["Himmels-Spiegelung", func(): return [[e, "reflected_light_source", Environment.REFLECTION_SOURCE_DISABLED]]],
		["Himmels-Licht", func(): return [[e, "ambient_light_source", Environment.AMBIENT_SOURCE_COLOR]]],
		["Farbstil", func(): return [[e, "adjustment_enabled", false], [e, "tonemap_mode", 0]]],
		["FXAA", func(): return [[vp, "screen_space_aa", 0]]],
		["Durchsichtiges", func(): return _weg(alle.call("GeometryInstance3D").filter(_klar))],
		["Teilchen", func(): return _weg(alle.call("CPUParticles3D") + alle.call("GPUParticles3D"))],
		["Schrift", func(): return _weg(alle.call("Label3D") + alle.call("Sprite3D"))],
		["Anzeige", func(): return [[main.ui_root, "visible", false]]],
		["Licht ganz", func(): return [[vp, "debug_draw", Viewport.DEBUG_DRAW_UNSHADED]]],
		["alles in der Welt", func(): return [[main.local_player.cam, "cull_mask", 0]]],
		["Welt, Himmel und Nachbilder", func(): return [[main.local_player.cam, "cull_mask", 0], [e, "background_mode", Environment.BG_COLOR], [e, "glow_enabled", false], [e, "adjustment_enabled", false],
			[e, "tonemap_mode", 0], [vp, "screen_space_aa", 0], [main.sun, "shadow_enabled", false]]],
		["3D ganz", func(): return [[vp, "disable_3d", true]]],
	]
