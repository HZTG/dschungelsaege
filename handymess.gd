extends Node
## Messung (--host --shot --lowq --handymess, am Handy mit --mobile, am PC ohne): Zeichen-Aufrufe, Knoten, Skript-Zeit und Speicher an festen Orten,
## damit man zwei Versionen vergleichen kann. "MESS" = Zahlen, "MESSBILD" = wer im Bild am meisten zeichnet, "MESSSKRIPT" = wer am meisten rechnet.

const TAKTE := 12
var main: Node


func messen() -> void:
	main.cfg.auto_q = false
	main.cfg.spar = 0
	print("MESS start_ms=%d lade_ms=%d speicher=%.0f MB hoechstens=%.0f MB" % [int(Engine.get_meta("start_ms", 0)), int(Engine.get_meta("lade_ms", 0)), OS.get_static_memory_usage() / 1048576.0, OS.get_static_memory_peak_usage() / 1048576.0])
	if "--vergleich" in OS.get_cmdline_user_args():
		await _vergleich()
		return
	if "--campab" in OS.get_cmdline_user_args():
		await _campab()
		return
	if "--fernliste" in OS.get_cmdline_user_args():
		await _fernliste()
		return
	if "--zielzeit" in OS.get_cmdline_user_args():
		await _zielzeit()
		return
	if "--liste" in OS.get_cmdline_user_args():
		main.unlocked_zone = 25
		main.ausbau.voll()
		await get_tree().create_timer(12.0).timeout
		for n in main.find_children("*", "", true, false):
			if n.get_script() and n.is_processing() and n.has_method("_process"):
				var q: String = n.get_script().source_code
				var o = n.get("node")
				var r = "kein node" if o == null else (str(snappedf(main._flat(o.global_position).distance_to(main.CENTER), 1.0)) if o is Node3D and o.is_inside_tree() else "anders")
				var tt := Time.get_ticks_usec()
				for i in 50:
					n._process(0.02)
				print("LISTE %s|%s|%s|%d|%s" % [n.get_script().resource_path.get_file(), "gebremst" if n.get_script().resource_path.get_file().get_basename() in main.tempo.NEBENBEI else "", r, (Time.get_ticks_usec() - tt) / 50, "set_process" if q.contains("set_process(") else ""])
		print("LISTE ende")
		return
	if "--formen" in OS.get_cmdline_user_args():
		await _formen()
		return
	if "--ladetest" in OS.get_cmdline_user_args():  # mit --messort=laden,camp_anfang danach noch messen, mit den Netzen vom Ladebild wie im echten Spiel
		while not Engine.has_meta("lade_ms"):
			await get_tree().process_frame
		print("MESSVORHOLEN %d ms, gemerkt %d (%.1f MB), Wünsche %d" % [main.netze.vorhol_ms, main.netze.gespeichert.size(), main.netze.gespeichert.values().reduce(func(x, a): return x + a.reduce(func(y, l): return y + (l.to_byte_array().size() if typeof(l) > TYPE_PACKED_BYTE_ARRAY else 0) , 0), 0) / 1048576.0, main.netze.FL.wunsch.size()])
		print("MESSLADEN netze fertig=%s nach %d ms, Flächen geholt %d statt %d" % [main.netze.fertig, int(Engine.get_meta("lade_ms")), main.netze.geholt_n, main.netze.geholt_mal])
		if _dran("ohne messort"):
			await _besonders()
			return
	if "--puls" in OS.get_cmdline_user_args():
		while main.local_player == null or not Engine.has_meta("lade_ms"):
			await get_tree().process_frame
		await _puls()
		return
	if "--kern" in OS.get_cmdline_user_args():
		while main.local_player == null or not Engine.has_meta("lade_ms"):
			await get_tree().process_frame
		await _kern()
		return
	if "--bandmess" in OS.get_cmdline_user_args():  # nur die Band, dauert zwei Minuten
		while main.local_player == null or not Engine.has_meta("lade_ms"):
			await get_tree().process_frame
		await _warte(15.0)
		await _lauf()
		return
	await _warte(40.0)
	var c: Vector3 = main.CENTER + Vector3(0, 1, 0)
	await _ort("camp_anfang", main.SPAWN + Vector3(0, 1, 0), c)
	main.unlocked_zone = 25
	main.money = 1e12
	await _warte(45.0)
	await _ort("camp_spaet", main.SPAWN + Vector3(0, 1, 0), c)
	await _ort("camp_mitte", c, c + Vector3(20, 0, 0))
	await _ort("camp_rand", c + Vector3(0, 0, 44), c)
	await _ort("fabrik", main.FAB_POS + Vector3(-13, 1, 15), main.FAB_POS + Vector3(0, 3, 0))
	for z in [1, 5, 6, 11, 12, 13, 21, 22, 25]:
		var b: Array = main.zonen.bild_pose(z, "weg")
		if not b.is_empty():
			await _ort("zone%d" % z, b[0] + Vector3(0, 0.1, 0), b[1])
	await _ort("konzert", main.FIRE_POS * Vector3(1, 0, 1) + Vector3(-9, 1, 6), main.FIRE_POS, func():
		main.day_time = 0.7
		main.funktionen.konzert.stand("einlass", 0.0, 1, 0.75, 0)
		main.funktionen.konzert.stand("haupt", 0.0, 1, 0.75, 0))
	main.unlocked_zone = 11  # Wächter vor Zone 12, mitten im Kampf
	for sid in main.specials.keys():
		if main.specials[sid].type == "waechter":
			main.specials[sid].node.queue_free()
			main.specials.erase(sid)
	if _dran("waechter"):
		var wid: int = main._spawn_random_special("waechter", main.waechter.waechter_pos(12))
		var wp: Vector3 = main._flat(main.specials[wid].pos)
		await _ort("waechter", wp + (main._flat(main.CENTER) - wp).normalized().rotated(Vector3.UP, 0.35) * 16.0 + Vector3(0, 1, 0), wp, func():
			if main.waechter.get("trick"):
				main.waechter.trick.start(wid)
			else:
				main.waechter.schild_hoch(wid))
	main.unlocked_zone = 25
	var dr = main.get("draussen")
	if dr and dr.get("insel"):
		main.prog["inseln"] = true
		dr.insel.daten().teil = 5
		var m: Vector3 = preload("res://insel_ort.gd").M
		await _ort("winterinsel", m + Vector3(5, 0.3, 30), m + Vector3(-2, 0, -20))
	main.unlocked_zone = 25
	if _dran("lauf"):
		await _lauf()
	print("MESS ende hoechstens=%.0f MB" % (OS.get_static_memory_peak_usage() / 1048576.0))


## Runde 215 (--handymess --campab --ladetest --mobile, mit --rendering-method mobile): Zeichenarbeit an festen Orten, Welt und Schatten getrennt.
## Erst einmal mit --vorrat (volles Camp speichern), dann mit demselben Datenordner messen. --wer: jede Gruppe einmal weg, der Unterschied ist ihr
## Anteil. --stufen=0,2 --messort=camp,zone1 --bilder
func _campab() -> void:
	var args := OS.get_cmdline_user_args()
	while main.local_player == null or not Engine.has_meta("lade_ms"):
		await get_tree().process_frame
	if "--vorrat" in args or "--voll" in args:
		main.unlocked_zone = 9
		main.ausbau.voll()
		main.helpers = main.HELPERS.map(func(_h): return 1)
		main.prog["crew_v"] = 0
	if "--vorrat" in args:
		main.save_game()
		get_tree().quit()
		return
	var stufen := [0, 2]
	for a in args:
		if a.begins_with("--stufen="):
			stufen = Array(a.substr(9).split(",")).map(func(x): return int(x))
	if main.mobile:
		main.tempo.probe = 2  # sonst laufen die Nebensachen und fernen Orte hier anders als im Spiel
	get_viewport().disable_3d = true
	await get_tree().create_timer(30.0).timeout
	for i in 3:  # zwei Runden von netze.gd in Ruhe zu Ende laufen lassen: am PC mit dem Handy-Renderer dauern sie sonst Minuten
		while main.netze.baut:
			await get_tree().process_frame
		main.netze.fertig = false  # rechnet dann ein Viertel jedes Bildes
		main.netze.pause = 0.0
		await get_tree().create_timer(5.0).timeout
		while main.netze.baut:
			await get_tree().process_frame
		main.netze.fertig = true
	get_viewport().disable_3d = false
	print("CAMPAB Runden fertig, start_ms %d, lade_ms %d, Speicher %.0f MB (höchstens %.0f), Bildspeicher %.0f MB, davon Texturen %.0f" % [int(Engine.get_meta("start_ms", 0)), int(Engine.get_meta("lade_ms")), OS.get_static_memory_usage() / 1048576.0,
		OS.get_static_memory_peak_usage() / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	var c: Vector3 = main.CENTER + Vector3(0, 1, 0)
	var z1: Array = main.zonen.bild_pose(1, "weg")
	var orte := {"start": [main.SPAWN + Vector3(0, 1, 0), c]}
	for i in 4:
		orte["mitte%d" % i] = [c + Vector3(0, 0, 6), c + Vector3(0, 0, 6) + Vector3(20, 0, 0).rotated(Vector3.UP, i * PI / 2)]
	orte["rand"] = [c + Vector3(0, 0, 44), c]
	orte["zone1"] = [z1[0] + Vector3(0, 0.1, 0), z1[1]]
	if "--nacht" in args:
		orte["nacht_start"] = orte.start
		orte["nacht_mitte"] = orte.mitte1
	orte["zone1b"] = [z1[0] + Vector3(0, 0.1, 0), z1[0] * 2.0 - z1[1]]
	for z in [2, 3]:
		var zb: Array = main.zonen.bild_pose(z, "weg")
		orte["zone%d" % z] = [zb[0] + Vector3(0, 0.1, 0), zb[1]]
	orte["regen"] = orte.mitte1
	orte["regen_zone1"] = orte.zone1
	var vp := get_viewport().get_viewport_rid()
	var zahl := func(n: int) -> Array:
		var s := [0, 0, 0, 0, 0, 0]
		for i in n:
			await get_tree().process_frame
			for k in 6:
				s[k] += RenderingServer.viewport_get_render_info(vp, [0, 1, 2][k / 2], [2, 1][k % 2])
		return s.map(func(x): return x / n)
	for q in stufen:
		main.cfg.quality = q
		main._apply_settings()
		var summe := [0, 0, 0, 0, 0, 0]
		for wo in orte:
			if not _dran(wo):
				continue
			main.day_time = 0.98 if wo.begins_with("nacht") else 0.45
			main.world_event = ""
			main._pose(orte[wo][0], orte[wo][1], 0.0)
			main.zonen.sofort(orte[wo][0])
			if wo.begins_with("regen"):
				main.set_event("regen", 600.0)
			await _warte(20.0 if wo.begins_with("regen") else 9.0)
			main._pose(orte[wo][0], orte[wo][1], 0.0)
			main.open_overlay("")
			get_tree().paused = true
			process_mode = Node.PROCESS_MODE_ALWAYS
			await zahl.call(4)
			var z: Array = await zahl.call(3)
			for i in 6:
				summe[i] += z[i]
			var cam := get_viewport().get_camera_3d()
			var lampen: int = (main.find_children("*", "OmniLight3D", true, false) + main.find_children("*", "SpotLight3D", true, false)).filter(func(l): return l.is_visible_in_tree() and l.light_energy > 0.01 and (not l.distance_fade_enabled or l.global_position.distance_to(cam.global_position) < l.distance_fade_begin + l.distance_fade_length)).size()
			print("CAMPAB %s q%d Welt %d Aufrufe %d Dreiecke, Schatten %d/%d, Anzeige %d, Lampen %d, Netze %d" % [wo, q, z[0], z[1], z[2], z[3], z[4], lampen, main.netze.netze.filter(func(n): return n.an > 0).size()])
			var durch: Array = main.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.is_visible_in_tree() and not g.has_meta("stumm") and _durchsichtig(g))
			var imnetz: Array = main.netze.schrift.schilder.map(func(x): return x.l) if main.netze.get("schrift") else []
			durch = durch.filter(func(g): return not g in imnetz)
			var felder: Array = main.netze.schrift.felder if main.netze.get("schrift") else []
			for g in durch:
				RenderingServer.instance_set_layer_mask(g.get_instance(), 0)
			for f in felder:
				RenderingServer.instance_set_visible(f.inst, false)
			var ohne: Array = await zahl.call(2)
			for g in durch:
				RenderingServer.instance_set_layer_mask(g.get_instance(), g.layers)
			for f in felder:
				RenderingServer.instance_set_visible(f.inst, true)
			var schatten := {}  # welche kleinen Sachen werfen noch Schatten?
			for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
				var gr := (g.global_transform * g.get_aabb()).size
				var tz = main.netze.teil_zu.get(g.get_instance_id())
				if g.is_visible_in_tree() and not (tz and not tz.lose) and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and maxf(gr.x, maxf(gr.y, gr.z)) < 0.6 and g.global_position.distance_to(cam.global_position) < 60.0 and not g is Label3D:
					var ks: String = str(main.get_path_to(g)).left(40).rstrip("0123456789@") + (" " + g.mesh.resource_path.get_file() if g is MeshInstance3D and g.mesh else g.get_class())
					schatten[ks] = int(schatten.get(ks, 0)) + 1
			print("CAMPAB %s kleine Schatten %d: %s" % [wo, schatten.values().reduce(func(x, y): return x + y, 0), _oben(schatten, 40)])
			print("CAMPAB %s q%d Durchsichtiges %d Aufrufe, Körper wach %d, Paare %d" % [wo, q, z[0] - ohne[0], Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)])
			if "--bilder" in args:
				main.ui_root.visible = false
				await zahl.call(3)
				get_viewport().get_texture().get_image().save_png("user://snap_campab_%s_q%d.png" % [wo, q])
				main.ui_root.visible = true
			if "--pixel" in args:
				await _pixelkosten(wo, q)
			if "--wer" in args:
				await _wer_wirklich(wo, z, zahl)
			get_tree().paused = false
		print("CAMPAB SUMME q%d %s" % [q, summe])


## Runde 215 (--headless --handymess --zielzeit): was kostet die Suche nach dem Ziel, wenn die Module schon verteilt gefragt sind?
func _zielzeit() -> void:
	main.ausbau.voll()
	main.unlocked_zone = 9
	await get_tree().create_timer(12.0).timeout
	var it: Node = main.interact
	var je := {}
	var spitze := 0
	var orte := [main.SPAWN, main.CENTER, main.CENTER + Vector3(30, 0, 0), main.CENTER + Vector3(0, 0, 44), main.CENTER + Vector3(-25, 0, 20), main.CENTER + Vector3(-20, 0, -30)]
	var mal := 0
	for o in orte:
		for r in 6:
			main._pose(o + Vector3(0, 0.5, 0), o + Vector3(10, 0, 0).rotated(Vector3.UP, r), 0.0)
			await get_tree().physics_frame
			var pos: Vector3 = main.local_player.global_position
			var takt := func(k: String, c: Callable) -> void:
				var t := Time.get_ticks_usec()
				c.call()
				je[k] = int(je.get(k, 0)) + Time.get_ticks_usec() - t
			it.vorab_weg()
			it.nah_ms = -9999
			var t0 := Time.get_ticks_usec()
			for i in 12:
				var t1 := Time.get_ticks_usec()
				var orte_da: Callable = it.sammel_offen[0] if it.sammel_offen.size() else Callable()
				var offen: Array = it.vorab_offen.duplicate()
				it.vorab_schritt(0.02)
				t1 = Time.get_ticks_usec() - t1
				spitze = maxi(spitze, t1)
				if t1 > 1200:
					print("ZIELZEIT Schritt %d in %d us: %s, %s" % [i, t1, orte_da, offen.slice(it.vorab_offen.size()).map(func(m): return m.get_script().resource_path.get_file())])
			je["vorab zusammen"] = int(je.get("vorab zusammen", 0)) + Time.get_ticks_usec() - t0
			it.nah_ms = -9999
			takt.call("_sammeln", it._sammeln.bind(pos))
			takt.call("_zustand", it._zustand.bind(pos))
			takt.call("_kandidaten ohne sammeln", it._kandidaten.bind(pos))
			takt.call("nur werten", func():
				for s in it.nah:
					it._werten(s, pos))
			takt.call("suche", it.suche)
			takt.call("_wald", it._wald.bind(main.local_player, pos))
			takt.call("prompt", main._interact_prompt)
			je["nah"] = int(je.get("nah", 0)) + it.nah.size()
			it.nah_ms = -9999
			takt.call("hinweis ganz", it.hinweis.bind(true))
			var z := []
			for q in it.nah:
				z.append(q)
			takt.call("fest filtern", func(): it.fest.filter(func(s): return it._da(s.wo) and it._ort(s.wo).distance_to(pos) < it.UMKREIS))
			mal += 1
			print("ZIELZEIT Ziel ", str(it.ziel).left(60), " | ", it.text.left(40))
	for k in je:
		je[k] = je[k] / mal
	print("ZIELZEIT us je Mal: %s, längster Teilschritt %d, fest %d" % [_oben(je, 30), spitze, it.fest.size()])


## Runde 216 (--headless --handymess --fernliste): welche Modelle im Camp lohnen eine Fern-Form? werkzeug: art/fern.py liest user://fern_ein.bin
func _fernliste() -> void:
	const AB_DREIECKE := 300  # alle zusammen
	get_viewport().disable_3d = true
	main.ausbau.voll()
	main.unlocked_zone = 9
	await get_tree().create_timer(15.0).timeout
	var wer := {}
	var weit := {}  # wie weit man es höchstens sieht: Kleinkram, der vorher verschwindet, braucht keine Fern-Form
	for g in main.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null)
		if m is ArrayMesh and m.resource_path.begins_with("res://models/") and m.get_blend_shape_count() == 0 and not m.resource_path.contains("baeume") and (g is MultiMeshInstance3D or g.skin == null) \
				and main._flat(g.global_position).distance_to(main.CENTER) < main.netze.UMKREIS:
			wer[m] = int(wer.get(m, 0)) + 1
			weit[m] = maxf(weit.get(m, 0.0), g.visibility_range_end if g.visibility_range_end > 0.0 else 200.0)
	for st in main.campschmuck.stellen:  # stecken in den gebackenen Stücken
		wer[main.campschmuck._netz(st[0])] = int(wer.get(main.campschmuck._netz(st[0]), 0)) + 1
	for v in 3:  # die Hecke zeichnet Kopien davon
		wer[main.glb_mesh("res://models/hecke_weit.glb", "HeckeWeit%d" % v)] = 40
	var f := FileAccess.open("user://fern_ein.bin", FileAccess.WRITE)
	var summe := 0
	for m: ArrayMesh in wer:
		var n := 0
		var flaechen := []
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var ma := m.surface_get_material(s)
			n += m.surface_get_array_index_len(s) / 3
			flaechen.append([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_INDEX], main.netze.art(ma) != "", ma.cull_mode if ma is BaseMaterial3D else 0, _nur_gemalt(a, m)])
		if n * wer[m] < AB_DREIECKE:
			continue
		summe += n * wer[m]
		print("FERN %s %s %d x%d" % [m.resource_path.get_slice("::", 0).get_file(), m.resource_name, n, wer[m]])
		var kopf := JSON.stringify({"name": m.resource_name, "mal": wer[m], "sicht": weit.get(m, 60.0), "flaechen": flaechen.map(func(x): return [x[0].size(), x[2].size(), x[3], x[4]])}).to_utf8_buffer()
		f.store_32(kopf.size())
		f.store_buffer(kopf)
		for x in flaechen:
			f.store_buffer(x[0].to_byte_array())
			f.store_buffer(x[1].to_byte_array())
			f.store_buffer(x[5].to_byte_array())
			f.store_buffer(x[2].to_byte_array())
	print("FERN Summe ", summe)
	get_tree().quit()


## Farbe je Ecke ohne den Verlauf aus mixfarben.gd
func _nur_gemalt(a: Array, m: ArrayMesh) -> PackedVector3Array:
	var aus := PackedVector3Array()
	aus.resize(a[Mesh.ARRAY_VERTEX].size())
	aus.fill(Vector3.ONE)
	if a[Mesh.ARRAY_COLOR] == null:
		return aus
	var ohne := []
	ohne.resize(Mesh.ARRAY_MAX)
	ohne[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
	var soll := preload("res://mixfarben.gd").farben(ohne, m.get_aabb())
	for i in soll.size():
		var c: Color = a[Mesh.ARRAY_COLOR][i]
		aus[i] = Vector3(c.r / soll[i].r, c.g / soll[i].g, c.b / soll[i].b)
	return aus


## Runde 216 (--handymess --campab --pixel): wie viel der Zeichenzeit geht für Bildpunkte weg, und welcher Stoff ist der teure? Jeder Stoff wird
## einmal gegen eine glatte Farbe getauscht. Auf einem Rechner ohne Grafikkarte ist die Zeit ungefähr die Zahl der Rechen-Schritte.
func _pixelkosten(wo: String, q: int) -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var ms := func() -> float:
		var a := []
		for i in 9:
			await get_tree().process_frame
			if i > 2:
				a.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		a.sort()
		return a[1]
	var glatt := StandardMaterial3D.new()
	glatt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glatt.albedo_color = Color(0.4, 0.4, 0.3)
	var baeume: Array = main.find_children("*", "MultiMeshInstance3D", true, false).filter(func(g): return g.material_override is ShaderMaterial and g.is_visible_in_tree())
	var alt := {}
	var umgebung: Environment = main.env_res
	var himmel := umgebung.background_mode
	var fein: float = get_viewport().scaling_3d_scale
	var netze: Array = main.netze.netze
	var boden: MeshInstance3D = main.boden_bild.boden
	var stoff := boden.material_override
	var schatten: bool = main.sun.shadow_enabled
	var ganz: float = await ms.call()
	var proben := {
		"ein Viertel der Bildpunkte": [func(): get_viewport().scaling_3d_scale = fein * 0.5, func(): get_viewport().scaling_3d_scale = fein],
		"Himmel": [func(): umgebung.background_mode = Environment.BG_COLOR, func(): umgebung.background_mode = himmel],
		"Boden": [func(): boden.material_override = glatt, func(): boden.material_override = stoff],
		"Netze": [func(): netze.map(func(n): RenderingServer.instance_geometry_set_material_override(n.inst, glatt.get_rid())), func(): netze.map(func(n): RenderingServer.instance_geometry_set_material_override(n.inst, RID()))],
		"Netze ganz weg": [func(): netze.map(func(n): RenderingServer.instance_set_visible(n.inst, false)), func(): netze.map(func(n): RenderingServer.instance_set_visible(n.inst, n.an > 0))],
		"Bäume und Pflanzen": [func():
			for g in baeume:
				alt[g] = g.material_override
				g.material_override = glatt, func():
			for g in baeume:
				g.material_override = alt[g]],
		"Schatten": [func(): main.sun.shadow_enabled = false, func(): main.sun.shadow_enabled = schatten],
		"Nebel": [func(): umgebung.fog_enabled = false, func(): umgebung.fog_enabled = true],
	}
	for k in proben:
		proben[k][0].call()
		var ohne: float = await ms.call()
		proben[k][1].call()
		print("PIXEL %s q%d %s spart %.1f von %.1f ms (%d %%)" % [wo, q, k, ganz - ohne, ganz, roundi(100.0 * (ganz - ohne) / ganz)])


func _wer_wirklich(wo: String, ganz: Array, zahl: Callable) -> void:
	var gr := {}
	var cam := get_viewport().get_camera_3d().global_position
	ganz = await zahl.call(2)
	var ebenen := get_viewport().get_camera_3d().get_frustum()
	var imnetz: Array = main.netze.schrift.schilder.map(func(s): return s.l) if main.netze.get("schrift") else []
	print("WER %s Schilder im Netz %d, in %d Feldern" % [wo, imnetz.size(), main.netze.schrift.felder.size() if main.netze.get("schrift") else 0])
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or g.has_meta("stumm") or (g.visibility_range_end > 0.0 and (g.global_transform * g.get_aabb()).get_center().distance_to(cam) > g.visibility_range_end):
			continue
		var t = main.netze.teil_zu.get(g.get_instance_id())
		if t and not t.lose or g in imnetz:
			continue
		var kasten := g.global_transform * g.get_aabb()
		if ebenen.any(func(e): return e.distance_to(kasten.get_support(-e.normal)) > 0.0):
			continue
		var x: Node = g
		while x.get_parent() != main:
			x = x.get_parent()
		var k := str(main.get_path_to(g)).get_slice("/", 0) + ("/" + str(main.get_path_to(g)).get_slice("/", 1) if x != g else "")
		var kl := g.get_class()
		if k.begins_with("@"):  # wer hat ihn gebaut? Ein Skript darunter oder das Modell sagt es
			for y in x.find_children("*", "", true, false) + [x]:
				if y.get_script():
					k += "<" + (y.get_script() as Script).resource_path.get_file()
					break
		k = "%s %s" % [k.rstrip("0123456789"), kl.left(5)]
		if g is MultiMeshInstance3D or x == g:
			for d in main._glb_cache:
				for y in main._glb_cache[d]:
					var m: Mesh = g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else (g.mesh if g is MeshInstance3D else null)
					if m and main._glb_cache[d][y] is Mesh and main._glb_cache[d][y] == m:
						k += ":" + y
		if g is MeshInstance3D and g.mesh:
			var nz: Node = main.netze
			var grund := "lose %d" % t.gezappelt if t else ("neu" if not g.has_meta("perf") else ("nicht fest" if not nz._fest(g) else "fest"))
			var std := StandardMaterial3D.new()
			var falsch := {}  # was hält eine Fläche vom Netz ab?
			for i in g.mesh.get_surface_count():
				var ma = g.get_active_material(i)
				if nz.art(ma) != "":
					continue
				if ma is ShaderMaterial:
					falsch[ma.shader.resource_path.get_file()] = 1
				elif ma:
					for e in ma.get_property_list():
						if e.usage & PROPERTY_USAGE_STORAGE and ma.get(e.name) != std.get(e.name) and not e.name in ["resource_name", "albedo_color", "roughness", "metallic", "emission", "resource_path", "uv1_scale", "metallic_specular"]:
							falsch["%s=%s" % [e.name, ma.get(e.name).resource_path.get_file() if ma.get(e.name) is Texture2D else str(ma.get(e.name))]] = 1
			if falsch.size():
				print("WERSTOFF %s %s %s" % [wo, k, falsch.keys()])
			print("WERGRUND %s %s | %s %s %s flach %s kand %s %.0fm" % [wo, k, grund, g.mesh.get_class() + g.mesh.resource_path.get_file(), range(g.mesh.get_surface_count()).map(func(i): return nz.art(g.get_active_material(i)) != ""), nz.flach_von.get(g.get_instance_id()), nz.kandidaten.has(g.get_instance_id()), g.global_position.distance_to(cam)])
		if g is MultiMeshInstance3D:
			print("WERVIEL %s %s x%d, Netz %s %s, Sicht %.0f, %s" % [wo, k, g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count, g.multimesh.mesh.resource_name if g.multimesh.mesh else "", g.multimesh.mesh.resource_path.get_file() if g.multimesh.mesh else "", g.visibility_range_end, g.global_transform * g.get_aabb()])
		if g is Label3D:
			print("WERLABEL %s %s bill=%d %s" % [wo, g.text.left(20).replace("\n", "/"), g.billboard, [g.no_depth_test, g.fixed_size, g.shaded, g.alpha_cut, g.layers, g.get_script(), g.transparency, g.material_override, g.render_priority, g.visibility_range_begin, g.visibility_range_fade_mode, g.texture_filter]])
		for kk in [k, "=" + kl]:
			gr.get_or_add(kk, []).append(g)
	var je := {}
	for k in gr:
		for g in gr[k]:
			RenderingServer.instance_set_layer_mask(g.get_instance(), 0)
		await get_tree().process_frame
		var z: Array = await zahl.call(1)
		for g in gr[k]:
			RenderingServer.instance_set_layer_mask(g.get_instance(), g.layers)
		if ganz[0] - z[0] > 0 or ganz[2] - z[2] > 0 or ganz[1] - z[1] > 3000:
			je["%s x%d" % [k, gr[k].size()]] = [ganz[0] - z[0], ganz[2] - z[2], ganz[1] - z[1]]
	var modelle := {}
	var nummer := {}
	for t in main.netze.teile:
		if is_instance_valid(t.mi) and t.an and not t.lose:
			nummer.get_or_add(t.netz, []).append(t.mi)
	for n in main.netze.netze:
		RenderingServer.instance_set_visible(n.inst, false)
	for n in main.netze.netze:  # einzeln: wie viele Dreiecke hat welches Netz, und welche Modelle stecken darin
		if n.an == 0:
			continue
		RenderingServer.instance_set_visible(n.inst, true)
		var mit: Array = await zahl.call(1)
		RenderingServer.instance_set_visible(n.inst, false)
		var ohne: Array = await zahl.call(1)
		if mit[1] - ohne[1] < 500:
			continue
		var mi0: MeshInstance3D = nummer[n][0] if nummer.has(n) else null
		print("WERNETZ %s %d/%d %d Dreiecke, %d Teile, Sicht %.0f, Netzgröße %s, Lage %s" % [wo, mit[0] - ohne[0], mit[2] - ohne[2], mit[1] - ohne[1], n.an, n.sicht, n.mesh.get_aabb().size.snapped(Vector3.ONE), main._flat(mi0.global_position - main.CENTER).snapped(Vector3.ONE) if mi0 else ""])
		for mi: MeshInstance3D in nummer.get(n, []):
			var name := str(mi.mesh.resource_path.get_file()) if mi.mesh.resource_path.get_file() else mi.mesh.get_class()
			var d := 0
			var fern := 0
			for f in mi.mesh.get_surface_count():
				var su := RenderingServer.mesh_get_surface(mi.mesh.get_rid(), f)
				d += int(su.get("index_count", su.vertex_count)) / 3
				fern += (su.lods[-1].index_data.size() / (2 if su.vertex_count <= 65536 else 4) if su.has("lods") and su.lods.size() else int(su.get("index_count", su.vertex_count))) / 3
			var e: Array = modelle.get_or_add(name, [0, 0, 0])
			e[0] += d
			e[1] += fern
			e[2] += 1
	var mk := modelle.keys()
	mk.sort_custom(func(a, b): return modelle[a][0] > modelle[b][0])
	for m in mk.slice(0, 40):
		print("WERMODELL %s %d Dreiecke (gröbste Form %d) in %d Teilen: %s" % ([wo] + modelle[m] + [m]))
	await get_tree().process_frame
	var z: Array = await zahl.call(1)
	for n in main.netze.netze:
		RenderingServer.instance_set_visible(n.inst, n.an > 0)
	je["=Netze"] = [ganz[0] - z[0], ganz[2] - z[2], ganz[1] - z[1]]
	var ks := je.keys()
	ks.sort_custom(func(a, b): return je[a][0] + je[a][1] > je[b][0] + je[b][1])
	for k in ks:
		print("WER %s %d/%d %d %s" % [wo, je[k][0], je[k][1], je[k][2], k])


## Runde 202 (--handymess --formen --ladetest, mit --rendering-method mobile): wie viele Zeichen-Formen übersetzt Godot noch mitten im Spiel?
## Reihenfolge: Anzeige, Modell, Fläche (nebenbei), Zeichnen (hält das Bild an), Feinschliff (nebenbei)
func _formen() -> void:
	if int(ProjectSettings.get_setting_with_override("rendering/anti_aliasing/quality/msaa_3d")) != 0:  # am PC fehlt user://grafik.cfg beim ersten Lauf in einem neuen Ordner
		print("MESSFORMEN UNGÜLTIG: Godot übersetzt für Kantenglättung vor, das Handy zeichnet ohne. Mit demselben Datenordner noch einmal starten.")
	var stand := _formen_zahl()
	print("MESSFORMEN Laden ", stand, " lade_ms=", Engine.get_meta("lade_ms", 0), " start_ms=", Engine.get_meta("start_ms", 0))
	while not Engine.has_meta("lade_ms"):
		await get_tree().process_frame
	main.cfg.quality = 2
	main._apply_settings()
	var sp: Vector3 = main.SPAWN + Vector3(0, 0.5, 0)
	var z1: Array = main.zonen.bild_pose(1, "weg")
	var wald: Vector3 = z1[0]
	var baum: int = main._trees_near(wald, 40.0)[0]
	var vor_baum: Vector3 = main.tree_pos(baum) + Vector3(0, 0.5, 2.5 + main.tree_r(baum))
	var teile := {"camp": func(): main._pose(sp, main.CENTER, 0.0),
		"camp_drehen": func(): main._pose(sp, sp * 2.0 - main.CENTER, 0.0),
		"camp_mitte": func(): main._pose(main.CENTER + Vector3(0, 1, 0), main.CENTER + Vector3(20, 0, 0), 0.0),
		"camp_mitte2": func(): main._pose(main.CENTER + Vector3(0, 1, 0), main.CENTER + Vector3(-20, 0, 0), 0.0),
		"kochen": func(): main._pose(main.FIRE_POS * Vector3(1, 0, 1) + Vector3(-6, 1, 6), main.FIRE_POS, 0.0),
		"zone1": func(): main._pose(wald + Vector3(0, 0.1, 0), z1[1], 0.0),
		"hacken": func():
			main._pose(vor_baum, main.tree_pos(baum), 0.0)
			main.req_chop(baum, true, true),
		"baumfall": func(): main.fell_tree(baum, Vector3(1, 0, 0)),
		"blase": func(): main.funktionen.blase(main.local_player, 2.2).text = "Hallo!",
		"werkstatt": func(): main.open_overlay("schreinerei"),
		"rucksack": func(): main.open_overlay("tasche"),
		"zu": func(): main.open_overlay(""),
		"regen": func(): main.set_event("regen", 60.0),
		"nacht": func():
			main.set_event("", 0.0)
			main.day_time = 0.98,
		"nacht_camp": func(): main._pose(sp, main.CENTER, 0.0),
		"waechter": func():
			main.day_time = 0.45
			main.unlocked_zone = 11
			var wp: Vector3 = main.waechter.waechter_pos(12)
			main._spawn_random_special("waechter", wp)
			main._pose(wp + (main._flat(main.CENTER) - wp).normalized() * 16.0 + Vector3(0, 1, 0), wp, 0.0)}
	var dazu := {}
	get_tree().node_added.connect(func(n: Node):
		if n is GeometryInstance3D or n is SubViewport:
			var k := "%s/%s" % [n.get_parent().name.rstrip("0123456789@"), n.name.rstrip("0123456789@")]
			dazu[k] = int(dazu.get(k, 0)) + 1)
	var gesehen := {}
	_formen_stoffe(gesehen)
	for wo in teile:
		if not _dran(wo):
			continue
		stand = _formen_zahl()
		dazu.clear()
		var lang := 0
		teile[wo].call()
		var ab := Time.get_ticks_msec()
		var n := 0
		var vor := Time.get_ticks_usec()
		while n < 10 or Time.get_ticks_msec() - ab < 4000:
			await get_tree().process_frame
			n += 1
			lang = maxi(lang, Time.get_ticks_usec() - vor)
			vor = Time.get_ticks_usec()
		var neu := _formen_zahl()
		for i in 5:
			neu[i] -= stand[i]
		print("MESSFORMEN %s %s längstes %d ms bilder %d, Physik %.2f ms, Flächen geholt %d, dazu: %s" % [wo, neu, lang / 1000, n, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, main.netze.geholt_n, _oben(dazu, 12) if neu[2] + neu[3] > 0 else ""])
		var li := [0, 0, 0, 0]
		for l in main.find_children("*", "OmniLight3D", true, false):
			li[0] += 1
			if l.is_visible_in_tree():
				li[1] += 1
				li[2] += 1 if l.light_energy < 0.01 else 0
				li[3] += 1 if not l.distance_fade_enabled or l.global_position.distance_to(get_viewport().get_camera_3d().global_position) < l.distance_fade_begin + l.distance_fade_length else 0
		print("MESSLICHT %s Lampen %d, an %d, davon ohne Kraft %d, nah genug %d" % [wo, li[0], li[1], li[2], li[3]])
		for k in _formen_stoffe(gesehen):
			print("MESSSTOFF ", wo, " ", k)
	print("MESSFORMEN Ende ", _formen_zahl(), " geholt %d in %d ms" % [main.netze.geholt_n, main.netze.geholt_us / 1000])


## Welche Paare aus Stoff-Art und Ecken-Format stehen jetzt in der Welt und vorher noch nicht?
func _formen_stoffe(gesehen: Dictionary) -> Array:
	var neu := []
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		var me: Mesh = g.mesh if g is MeshInstance3D or g is CPUParticles3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null)
		for s in me.get_surface_count() if me else 0:
			var m: Material = g.material_override if g.material_override else (g.get_active_material(s) if g is MeshInstance3D else me.surface_get_material(s))
			var k := "leer"
			if m is ShaderMaterial:
				k = m.shader.resource_path + "#%d" % (m.shader.code.hash() if m.shader.resource_path == "" else 0)
			elif m is BaseMaterial3D:
				k = str([m.transparency, m.shading_mode, m.cull_mode, m.diffuse_mode, m.specular_mode, m.blend_mode, m.depth_draw_mode, m.no_depth_test, m.emission_enabled, m.uv1_triplanar, m.uv1_world_triplanar, m.texture_filter, m.billboard_mode,
					m.distance_fade_mode, m.vertex_color_use_as_albedo, m.vertex_color_is_srgb, m.rim_enabled, m.grow, m.proximity_fade_enabled, m.normal_enabled, m.shadow_to_opacity, m.next_pass != null, m.billboard_keep_scale])
			k += " f%d" % (me.surface_get_format(s) & 0xfff if me is ArrayMesh else -1) + (" Haut" if g is MeshInstance3D and g.skin else "")
			if not gesehen.has(k):
				gesehen[k] = true
				neu.append("%s: %s/%s" % [k, g.get_parent().name, g.name])
	return neu


func _formen_zahl() -> Array:
	return range(5).map(func(i): return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS + i))


## Wie lange hält ein besonderer Baum das Bild an, wenn er mitten im Spiel entsteht?
func _besonders() -> void:
	main.unlocked_zone = 11
	for typ in ["gold", "gold", "juwel", "juwel", "boss", "boss", "ent", "ent"]:
		await _warte(1.0)
		var t := Time.get_ticks_usec()
		var platz: Vector3 = main._besonderer_platz(9, 6.0)
		var t2 := Time.get_ticks_usec()
		var id: int = main._spawn_random_special(typ, platz)
		var t3 := Time.get_ticks_usec()
		main._besonderer_frei(platz, 6.0, 9)
		print("MESSBESONDER %s Platz %.1f ms, bauen %.1f ms, frei %.1f ms" % [typ, (t2 - t) / 1000.0, (t3 - t2) / 1000.0, (Time.get_ticks_usec() - t3) / 1000.0])
		t = Time.get_ticks_usec()
		main._make_special(id + 500, typ, 0, platz, 10.0, 10.0)
		t2 = Time.get_ticks_usec()
		main.notify("Probe %s" % typ)
		print("MESSBESONDER   nur Knoten %.1f ms, nur Meldung %.1f ms" % [(t2 - t) / 1000.0, (Time.get_ticks_usec() - t2) / 1000.0])


## ohne 3D-Bild: sonst braucht der Prüf-Rechner Minuten, bis perf_tune und netze.gd fertig sind
func _warte(s: float) -> void:
	get_viewport().disable_3d = s > 4.0
	await get_tree().create_timer(s).timeout
	if s > 4.0:
		get_viewport().disable_3d = false
		await get_tree().create_timer(1.0).timeout


func _dran(wo: String) -> bool:
	for a in OS.get_cmdline_user_args():  # --messort=camp_mitte,zone25: nur diese Orte
		if a.begins_with("--messort=") and not wo in a.substr(10).split(","):
			return false
	return true


func _ort(wo: String, p: Vector3, hin: Vector3, los := Callable()) -> void:
	if not _dran(wo):
		return
	main.day_time = 0.45
	main.world_event = ""
	main._pose(p, hin, 0.0)
	main.zonen.sofort(p)
	for q in ([2, 1, 0] if main.mobile and not "--weitbild" in OS.get_cmdline_user_args() else [2]):
		main.cfg.quality = q
		main._apply_settings()
		await _warte(20.0 if q > 0 else 2.0)
		main._pose(p, hin, 0.0)
		if los.is_valid():
			los.call()
			await _warte(3.0)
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
		_anteile(wo, q)
		if q == (0 if main.mobile else 2):  # Handy: auf "Flüssig" fängt es an, und da ruckelt es
			_dreiecke(wo, q)
			await _aufrufe(wo)
	if "--weitbild" in OS.get_cmdline_user_args():
		await _weitbild(wo)
		_wer_rechnet(wo)
		return
	await _physik(wo)
	_wer_zeichnet(wo)
	_wer_rechnet(wo)


## Runde 210: dasselbe stehende Bild einmal mit den genauen und einmal mit den einfachen Formen der fernen Bäume (handytempo.WEIT_AB).
## Beide Bilder übereinander zeigen, ob man den Wechsel sieht.
func _weitbild(wo: String) -> void:
	main.get_viewport().scaling_3d_scale = 1.0
	main.ui_root.visible = false
	Engine.time_scale = 0.0
	for art in ["genau", "weit"]:
		for key in main.chunk_vis:
			var ck: Dictionary = main.chunk_vis[key]
			if ck.get("fern", [0, 0, 0, false])[3]:
				for form in ck.mm:
					ck.mm[form].mesh = main.baum_mesh[form + ("Weit" if art == "weit" else "")]
		for key in main.plant_vis:
			for mmi in main.plant_vis[key]:
				if mmi.has_meta("weit"):
					mmi.multimesh.mesh = main.glb_mesh(main.unterholz.GLB, mmi.get_meta("form") + ("Weit" if art == "weit" else ""))
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("user://snap_%s_%s.png" % [wo, art])
	Engine.time_scale = 1.0
	main.ui_root.visible = true


## Achtung: Godot 4.4 zählt bei Vielfach-Modellen mit vereinfachten Stufen (fast alle Bäume) nur EIN Stück. Ehrlich ist _dreiecke
## Welt und Schatten getrennt, dazu wie viele durchsichtige Flächen im Bild stehen und wie viel vom Bild sie höchstens bedecken
func _anteile(wo: String, q: int) -> void:
	var vp := get_viewport().get_viewport_rid()
	var z := []
	for art in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		for was in [RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME]:
			z.append(RenderingServer.viewport_get_render_info(vp, art, was))
	var cam := get_viewport().get_camera_3d()
	var bild := get_viewport().get_visible_rect().size
	var klar := {}
	var flaeche := 0.0
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or not _durchsichtig(g):
			continue
		var kasten := g.global_transform * g.get_aabb()
		var weit := cam.global_position.distance_to(g.global_position)
		if (g.visibility_range_end > 0.0 and weit > g.visibility_range_end) or not cam.is_position_in_frustum(kasten.get_center()):
			continue
		var r := Rect2(cam.unproject_position(kasten.get_center()), Vector2.ZERO)
		for i in 8:
			if not cam.is_position_behind(kasten.get_endpoint(i)):
				r = r.expand(cam.unproject_position(kasten.get_endpoint(i)))
		var teil := r.intersection(Rect2(Vector2.ZERO, bild)).get_area() / bild.x / bild.y
		flaeche += teil
		var k := str(main.get_path_to(g)).left(40).rstrip("0123456789@")
		if teil > 0.05:  # groß: genauer sagen, was es ist
			var m: Material = g.material_override if g.material_override else (g.get_active_material(0) if g is MeshInstance3D else null)
			k += " %s %s %s" % [g.mesh.get_class() if g is MeshInstance3D else g.get_class(), kasten.size.snappedf(0.1), m.shader.resource_path.get_file() if m is ShaderMaterial else (m.albedo_color if m else "")]
		klar[k] = int(klar.get(k, 0)) + maxi(1, int(teil * 1000.0))
	print("MESSANTEIL %s q%d welt=%d/%d schatten=%d/%d durchsichtig=%d bedeckt=%.2f (in Tausendstel) %s" % [wo, q, z[0], z[1], z[2], z[3], klar.size(), flaeche, _oben(klar, 10)])


## Wer bringt die Dreiecke ins Bild? Nur die Welt, ohne Schatten
func _dreiecke(wo: String, q: int) -> void:
	var cam := get_viewport().get_camera_3d()
	var ebenen := cam.get_frustum()
	var im_bild := func(k: AABB) -> bool: return ebenen.all(func(e): return e.distance_to(k.get_support(-e.normal)) <= 0.0)
	var je := {}
	var zahl := {}
	var von := func(m: Mesh) -> int:
		if not zahl.has(m):
			zahl[m] = 0
			for s in m.get_surface_count():
				zahl[m] += (RenderingServer.mesh_get_surface(m.get_rid(), s).get("index_count", 0) if m is ArrayMesh and m.surface_get_array_index_len(s) > 0 else m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size()) / 3
		return zahl[m]
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		var viele: bool = g is MultiMeshInstance3D and g.multimesh != null and g.multimesh.mesh != null
		var m: Mesh = g.multimesh.mesh if viele else (g.mesh if g is MeshInstance3D else null)
		var kasten := g.global_transform * g.get_aabb()
		var weit := cam.global_position.distance_to(kasten.get_center())
		if m == null or not g.is_visible_in_tree() or (g.visibility_range_end > 0.0 and weit > g.visibility_range_end) or not im_bild.call(kasten):
			continue
		var t = main.netze.teil_zu.get(g.get_instance_id())
		if t and not t.lose:
			continue
		var mal: int = (g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count) if viele else 1
		var k := str(main.get_path_to(g)).left(28).rstrip("0123456789@")
		if k.begins_with("@"):  # ohne Namen: aus welcher Datei stammt das Modell?
			for d in main._glb_cache:
				for x in main._glb_cache[d]:
					if main._glb_cache[d][x] is Mesh and main._glb_cache[d][x] == m:
						k = "%s:%s" % [str(d).get_file().get_basename(), x]
			k += " %.0f m" % (snappedf(weit, 20.0))
		if g.material_override in [main.leaf_shader, main.bark_shader] + main.tempo.fern:
			k = "Wald %s %d m" % [["Rinde", "Laub"][int(g.material_override in [main.leaf_shader, main.tempo.fern[0]])], [30, 50, 70, 999].filter(func(x): return weit < x)[0]]
		elif main.plants_root and main.plants_root.is_ancestor_of(g):
			k = "Pflanzen"
		je[k] = int(je.get(k, 0)) + mal * von.call(m)
	for n in main.netze.netze:
		var kasten: AABB = n.mesh.get_aabb()
		if n.an == 0:
			continue
		var drin := 0
		for t in main.netze.teile:
			if t.netz == n and not t.lose and t.an:
				drin += von.call(t.mesh)
		var w := 0.0
		for t in main.netze.teile:
			if t.netz == n and is_instance_valid(t.mi):
				var mitte: Vector3 = main._flat(t.mi.global_position)
				w = cam.global_position.distance_to(mitte)
				if not im_bild.call(AABB(kasten.position + mitte - Vector3(12, 0, 12), kasten.size + Vector3(24, 0, 24))):
					w = INF
				break
		if w < INF and (n.sicht <= 0.0 or w < n.sicht):
			je["Netz bis %.0f m" % n.sicht] = int(je.get("Netz bis %.0f m" % n.sicht, 0)) + drin
	print("MESSDREIECK %s q%d %s" % [wo, q, _oben(je, 30)])


## Wer braucht die Zeichen-Aufrufe? Welt nach Herkunft, dann die Anzeige: jedes Teil einmal aus und zählen, was fehlt
func _aufrufe(wo: String) -> void:
	var cam := get_viewport().get_camera_3d()
	var ebenen := cam.get_frustum()
	var je := {}
	var arten := {}
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		var kasten := g.global_transform * g.get_aabb()
		if not g.is_visible_in_tree() or (g is CPUParticles3D and not g.emitting) or (g.visibility_range_end > 0.0 and cam.global_position.distance_to(kasten.get_center()) > g.visibility_range_end) or ebenen.any(func(e): return e.distance_to(kasten.get_support(-e.normal)) > 0.0):
			continue
		var t = main.netze.teil_zu.get(g.get_instance_id())
		if t and not t.lose:
			continue
		var m: Mesh = g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else (g.mesh if g is MeshInstance3D or g is CPUParticles3D else null)
		var flach: bool = main.netze.flach_von.get(g.get_instance_id(), 0) == -1 or main.netze.vielfach_zu.has(g.get_instance_id())
		var n := 1 if m == null or flach else m.get_surface_count()
		var name := ""
		for d in main._glb_cache if m else {}:
			for x in main._glb_cache[d]:
				if main._glb_cache[d][x] is Mesh and main._glb_cache[d][x] == m:
					name = ":" + x
		var von: Node = g
		while von.get_parent() != main and str(von.name).begins_with("@"):
			von = von.get_parent()
			if von.get_script():
				name += "<" + (von.get_script() as Script).resource_path.get_file()
		for k in [[je, "%s%s" % [str(von.name).rstrip("0123456789@") if g is Label3D or name == "" or not str(von.name).begins_with("@") else "", name]], [arten, g.get_class()]]:
			k[0][k[1]] = int(k[0].get(k[1], 0)) + n
	var netz := {}
	for n in main.netze.netze:
		if n.an == 0:
			continue
		var mitte := INF
		for t in main.netze.teile:
			if t.netz == n and is_instance_valid(t.mi):
				var o: Vector3 = main._flat(t.mi.global_position)  # Näherung: das erste Teil, nicht genau die Mitte
				var k := AABB(n.mesh.get_aabb().position + o, n.mesh.get_aabb().size)
				if not ebenen.any(func(e): return e.distance_to(k.get_support(-e.normal)) > 0.0):
					mitte = cam.global_position.distance_to(k.get_center())
				break
		if mitte < INF and (n.sicht <= 0.0 or mitte < n.sicht):
			for i in n.mesh.get_surface_count():
				var k := "bis %.0f %s" % [n.sicht, n.mesh.surface_get_material(i).shader.code.get_slice("depth_draw_opaque,", 1).get_slice(";", 0)]
				netz[k] = int(netz.get(k, 0)) + 1
	for n in main.netze.netze:  # in wie viele Stücke ist ein Netz zerfallen, und kam es erst nach dem Laden?
		if n.an > 0:
			var e := 0
			for i in n.mesh.get_surface_count():
				e += n.mesh.surface_get_array_len(i)
			print("MESSSTUECK %s %s bis %.0f Flächen %d Ecken %d Teile %d" % [wo, "laden" if n.laden else "später", n.sicht, n.mesh.get_surface_count(), e, n.an])
	print("MESSRUF %s Netze %d Flächen: %s" % [wo, netz.values().reduce(func(x, y): return x + y, 0), _oben(netz, 30)])
	print("MESSRUF %s Arten %s | %s" % [wo, _oben(arten, 9), _oben(je, 90)])
	var zahl := func() -> int:
		for i in 3:
			await get_tree().process_frame
		return RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var alle: int = await zahl.call()
	var ui := {}
	for l: Node in get_tree().root.find_children("*", "CanvasLayer", true, false) + [main.ui_root]:
		for c in l.get_children():
			if c is CanvasItem and c.is_visible_in_tree() and c.modulate.a > 0.0:
				var a: float = c.modulate.a
				c.modulate.a = 0.0
				var weniger: int = alle - await zahl.call()
				c.modulate.a = a
				if weniger != 0:
					ui["%s/%s %s" % [l.name, c.name, c.get_script().resource_path.get_file() if c.get_script() else c.get_class()]] = weniger
	print("MESSRUF %s Anzeige %d %s" % [wo, alle, _oben(ui, 60)])


func _durchsichtig(g: GeometryInstance3D) -> bool:
	if g is Label3D or g is Sprite3D:
		return true
	var m: Material = g.material_override
	if m == null and g is MeshInstance3D and g.mesh and g.mesh.get_surface_count() > 0:
		m = g.get_active_material(0)
	if m is StandardMaterial3D:
		return m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	return m is ShaderMaterial and m.shader != null and m.shader.code.contains("ALPHA =")


## Wie lange dauert ein Physik-Schritt? Gleich lang zählen, wie viele Bilder kommen, mit 60 und mit 5 Schritten je Sekunde
func _physik(wo: String) -> void:
	var fps := Engine.max_fps
	var takt := Engine.physics_ticks_per_second
	Engine.max_fps = 0
	get_viewport().disable_3d = true
	var n := []
	for hz in [60, 5]:
		Engine.physics_ticks_per_second = hz
		var ab := Time.get_ticks_usec()
		var k := 0
		while Time.get_ticks_usec() - ab < 4000000:
			await get_tree().process_frame
			k += 1
		n.append(k)
	var laufen := main.find_children("*", "", true, false).filter(func(x): return x.can_process() and (x.is_processing() or x.is_processing_internal()))
	var arten := {}
	for x in laufen:
		var k: String = (x.get_script() as Script).resource_path.get_file() if x.get_script() else x.get_class()
		arten[k] = int(arten.get(k, 0)) + 1
	main.process_mode = Node.PROCESS_MODE_DISABLED  # was dann noch bleibt: Bewegungen (Tween), Zeitgeber, Godot selbst
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ab2 := Time.get_ticks_usec()
	var still := 0
	while Time.get_ticks_usec() - ab2 < 3000000:
		await get_tree().process_frame
		still += 1
	main.process_mode = Node.PROCESS_MODE_INHERIT
	print("MESSKNOTEN %s rechnen: %d, Bild ohne alle Knoten %.2f ms, Bewegungen %d, %s" % [wo, laufen.size(), 3000.0 / still, get_tree().get_processed_tweens().size(), _oben(arten, 25)])
	Engine.physics_ticks_per_second = takt
	Engine.max_fps = fps
	get_viewport().disable_3d = false
	var bild := 44000.0 / (12.0 * float(n[1]) - float(n[0]))  # Zeit eines Bildes ohne Physik (zwei Gleichungen: n0 * bild + 240 Schritte = n1 * bild + 20 Schritte = 4000 ms)
	print("MESSPHYSIK %s Schritt %.2f ms, Bild ohne Physik %.2f ms, bewegte Körper %d, Paare %d" % [wo, (4000.0 - float(n[0]) * bild) / 240.0, bild, Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)])


## Runde 201: durch den Wald laufen, ohne 3D-Bild. So dauert ein Bild nur so lange, wie der Prozessor rechnet: Schnitt, langsamstes von
## hundert, die längsten einzelnen und wer dabei gerechnet hat. Am Handy etwa mal vier bis sechs.
func _lauf() -> void:
	main.cfg.quality = 0 if main.mobile else 2
	main._apply_settings()
	Engine.max_fps = 0
	for l in [["band_frueher", 0, 0.74, ""], ["band", 0, 0.74, ""], ["camp", 0, 0.45, ""], ["zone1", 1, 0.45, ""], ["zone11", 11, 0.45, ""], ["zone22", 22, 0.45, ""], ["nacht11", 11, 0.98, ""], ["regen11", 11, 0.45, "regen"]]:
		if not _dran(l[0]):
			continue
		var b: Array = main.zonen.bild_pose(maxi(1, l[1]), "weg")
		var ab: Vector3 = (main.SPAWN if l[1] == 0 else b[0]) + Vector3(0, 0.5, 0)
		var mitte: Vector3 = main.CENTER * Vector3(1, 0, 1)
		main.day_time = l[2]
		main.world_event = l[3]
		main.event_left = 999.0 if l[3] != "" else 0.0
		main._pose(ab, mitte + Vector3(0, 1, 0), 0.0)
		main.zonen.sofort(ab)
		await _warte(12.0)
		main.open_overlay("")
		var held: Node = main.funktionen.bandheld
		var band: bool = l[0].begins_with("band")
		if band:  # Runde 208: mit und ohne bandruhe.gd
			print("MESSBAND beginnt, Pause %s, Fremd %s" % [main.band_pause(), held.fremd()])
			await held._szene(0, 1000.0)
			print("MESSBAND spielt ", main.juke.title)
			held.bild_t = -1.0
			if l[0] == "band_frueher":
				held.ruhe.ende()
				held.cam.environment = null
				held.cam.far = main.local_player.cam.far
			await _warte(2.0)
			var ruf := 0
			for i in TAKTE:
				await get_tree().process_frame
				ruf += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			print("MESSBAND %s aufrufe=%d dreiecke=%d" % [l[0], ruf / TAKTE, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
			get_viewport().get_texture().get_image().save_png("user://snap_%s.png" % l[0])
		get_viewport().disable_3d = true
		if main.mobile:
			for i in 80:
				main.tempo.takten(0.0)  # sucht sich seine Knoten und teilt die Orte ein, bevor hier alle abgeschaltet werden
		await _roh(l[0], ab, mitte)
		var stand := {}
		var knoten: Array = []  # alle rufen ihr _process jetzt von hier, mit Uhr daneben
		for n: Node in [main] + main.find_children("*", "", true, false):
			if n != self and n.get_script() and n.is_processing() and n.has_method("_process"):
				n.set_process(false)
				knoten.append([n, (n.get_script() as Script).resource_path.get_file()])
		var zeiten: Array = []
		var summe := {}
		var spitzen: Array = []
		var weg := 0.0
		var vor := Time.get_ticks_usec()
		var start := vor
		var speicher := OS.get_static_memory_usage()
		var mal := [0, 0, 0]  # ab wann gemalt wird, Summe Malen, Summe Skripte
		var ab_malen := func(): mal[0] = Time.get_ticks_usec()
		var fertig := func(): mal[1] += Time.get_ticks_usec() - mal[0]
		RenderingServer.frame_pre_draw.connect(ab_malen)
		RenderingServer.frame_post_draw.connect(fertig)
		while vor - start < 20000000:
			await get_tree().process_frame
			var jetzt := Time.get_ticks_usec()
			var dt := (jetzt - vor) / 1000000.0
			vor = jetzt
			weg += minf(dt, 0.05) * 8.0
			var r: Vector3 = (ab - mitte).rotated(Vector3.UP, weg / maxf(30.0, (ab - mitte).length()))
			if not band:
				main.local_player.position = mitte + r
				main.local_player.yaw = atan2(-r.z, r.x) + PI
			var je := {}
			for k in knoten:
				if is_instance_valid(k[0]) and k[0].is_inside_tree() and k[0].can_process():
					var t := Time.get_ticks_usec()
					k[0]._process(dt)
					t = Time.get_ticks_usec() - t
					if k[0] == main and main.mobile and main.get("tempo"):  # in Prüfläufen ruft main das nicht selbst
						var tt := Time.get_ticks_usec()
						main.tempo.takten(dt)
						tt = Time.get_ticks_usec() - tt
						je["handytempo.gd"] = tt
						summe["handytempo.gd"] = int(summe.get("handytempo.gd", 0)) + tt
					je[k[1]] = int(je.get(k[1], 0)) + t
					summe[k[1]] = int(summe.get(k[1], 0)) + t
			var skript := (Time.get_ticks_usec() - jetzt) / 1000.0
			mal[2] += skript * 1000.0
			zeiten.append(dt * 1000.0)
			var neu := {"event": main.world_event, "besondere": main.specials.size(), "chunks": main.chunk_vis.size(), "gespeichert": main.netzwelt.speicher_ms, "meldung": str(main.meld.jetzt.get("text", "")), "fenster": main.fen_takt.neubauten,
				"modelle": main._glb_cache.keys(), "netze": main.netze.netze.size(), "flach": main.netze.flach_zu.size(), "aus dem Grafikchip": main.netze.geholt_n}
			var was := []
			for k in neu:
				if stand.has(k) and str(stand[k]) != str(neu[k]):
					was.append(k if k != "modelle" else "modelle " + str(neu[k].filter(func(x): return not x in stand[k])))
			stand = neu
			je["neu: " + str(was)] = 1
			if skript > 8.0:
				print("MESSGRUND %s %.1fs %.1f ms %s %s" % [l[0], (jetzt - start) / 1000000.0, skript, _oben(je, 2), was])
			spitzen.append([dt * 1000.0, spitzen[-1][3] if spitzen else 0.0, spitzen[-1][4] if spitzen else {}, skript, je, (jetzt - start) / 1000000.0, spitzen[-1][7] if spitzen else [], was])
		for k in knoten:
			if is_instance_valid(k[0]):
				k[0].set_process(true)
		if band:
			held.weg(main._my_id())
		RenderingServer.frame_pre_draw.disconnect(ab_malen)
		RenderingServer.frame_post_draw.disconnect(fertig)
		_wer_rechnet(l[0])
		print("MESSTEILE %s je Bild: Skripte %.2f ms, Malen der Anzeige %.2f ms" % [l[0], mal[2] / 1000.0 / zeiten.size(), mal[1] / 1000.0 / zeiten.size()])
		zeiten = zeiten.slice(5)
		spitzen = spitzen.slice(5)
		var n := zeiten.size()
		var ges := 0.0
		for z in zeiten:
			ges += z
		zeiten.sort()
		for k in summe:
			summe[k] /= n
		print("MESSHOLEN %s Flächen im Spiel geholt %d (verschiedene %d): %s" % [l[0], main.netze.FL.im_spiel.values().reduce(func(x, y): return x + y, 0), main.netze.FL.im_spiel.size(), _oben(main.netze.FL.im_spiel, 40)])
		for i in 1800:  # erst am Ende seiner Runde schreibt netze.gd die Datei
			if not main.netze.baut and main.netze.speicher_auftrag < 0:
				break
			await get_tree().process_frame
		print("MESSHOLEN Runde fertig %s, im Spiel geholt %d" % [not main.netze.baut, main.netze.FL.im_spiel.size()])
		var namenlos := {}
		for mi: MeshInstance3D in main.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh and main.netze.FL.im_spiel.keys().any(func(k): return str(k).begins_with("#%d|" % mi.mesh.get_instance_id())):
				namenlos[str(main.get_path_to(mi)).left(70)] = mi.mesh.get_surface_count()
		print("MESSHOLEN ohne Namen gehören zu: %s" % _oben(namenlos, 60))
		print("MESSLAUF %s bild_ms=%.2f p99=%.1f laengstes=%.1f ueber12ms=%d bilder=%d speicher+%.0f MB" % [l[0], ges / n, zeiten[int(n * 0.99)], zeiten[-1], zeiten.filter(func(z): return z > 12.0).size(), n, (OS.get_static_memory_usage() - speicher) / 1048576.0])
		print("MESSLAUFWER ", l[0], " ", _oben(summe, 60))
		spitzen.sort_custom(func(a, b2): return a[0] > b2[0])
		for s in spitzen.slice(0, 10):
			print("MESSSPITZE %s %.1f ms bei %.1fs, Skripte davon %.1f: %s %s" % [l[0], s[0], s[5], s[1], _oben(s[2], 4), s[6]])
	main.world_event = ""
	main.save_game()
	print("MESSSPEICHER %.1f ms, aufheben %.1f ms" % [main.netzwelt.speicher_ms, _dauer(main.spielstand)])
	get_viewport().disable_3d = false


## Runde 214 (--handymess --puls): ein volles Camp mit Helfern, erst ganze Bilder (MESSROH), dann jeder Knoten einzeln (µs je Aufruf, 40 Aufrufe
## zu 25 ms) und jede Frage nach dem Ziel. Was am meisten kostet, steht vorn
func _puls() -> void:
	main.funktionen.orte_alle = true
	main.unlocked_zone = 9
	main.ausbau.voll()
	main.helpers = main.HELPERS.map(func(_h): return 1)
	main.prog["crew_v"] = 0
	main.cfg.quality = 0
	main._apply_settings()
	get_window().size = Vector2i(160, 90)  # sonst malt der Prozessor die Anzeige und rechnet allen anderen dazwischen
	get_viewport().disable_3d = true
	var ab: Vector3 = main.SPAWN + Vector3(0, 0.5, 0)
	var mitte: Vector3 = main.CENTER * Vector3(1, 0, 1)
	main.day_time = 0.45
	main._pose(ab, mitte, 0.0)
	await get_tree().create_timer(30.0).timeout
	main.day_time = 0.45
	print("MESSPULS Helfer %d, Knoten %d" % [main.worker_vis.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	for stufe in [1, 2, 1, 2]:
		for g in main.tempo.gebremst:
			if is_instance_valid(g[0]):
				g[0].set_process(true)
		main.tempo.gebremst.clear()
		for o in main.tempo.orte:
			if is_instance_valid(o[0]):
				o[0].set_process(true)
		main.tempo.orte.clear()
		main.tempo.probe = stufe
		main.tempo.gesucht = false
		main._pose(ab, mitte, 0.0)
		await get_tree().create_timer(2.0).timeout
		await _roh("camp " + ["ungedrosselt", "wie 213", "wie 214"][stufe], ab, mitte)
		var je_g := {}
		for g in main.tempo.gebremst:
			je_g[(g[0].get_script() as Script).resource_path.get_file()] = g[4]
		print("MESSPULS Nebensachen im Spiel us=%d (alle Bilder zusammen) %s" % [je_g.values().reduce(func(x, y): return x + y, 0) if je_g else 0, _oben(je_g, 40)])
	main._pose(ab, mitte, 0.0)
	await get_tree().create_timer(1.0).timeout
	var je := {}
	for n: Node in [main] + main.find_children("*", "", true, false):
		var dran: bool = n.get_script() != null and (n.is_processing() or main.tempo.gebremst.any(func(g): return g[0] == n))
		if n == self or not dran or not n.has_method("_process") or not n.can_process():
			continue
		var t := Time.get_ticks_usec()
		for i in 40:
			n._process(0.025)
		var k: String = (n.get_script() as Script).resource_path.get_file()
		je[k] = int(je.get(k, 0)) + (Time.get_ticks_usec() - t) / 40
	print("MESSPULS us=%d %s" % [je.values().reduce(func(x, y): return x + y, 0), _oben(je, 100)])
	for q in [2, 0, 2, 0]:
		main.cfg.quality = q
		var tz := Time.get_ticks_usec()
		for i in 240:
			main.tempo.takten(0.025)
		print("MESSPULS takten %s je Bild %d us" % ["gedrosselt" if q == 0 else "jedes Bild", (Time.get_ticks_usec() - tz) / 240])
	var teile := {}
	for n: Node in [main] + main.find_children("*", "", true, false):
		if n.get_script() and n.is_physics_processing() and n.has_method("_physics_process"):
			var t := Time.get_ticks_usec()
			for i in 40:
				n._physics_process(0.025)
			teile["P:" + (n.get_script() as Script).resource_path.get_file()] = (Time.get_ticks_usec() - t) / 40
	for fn in _main_teile():
		var t := Time.get_ticks_usec()
		for i in 40:
			main.callv(fn, [0.025] if main.get_method_argument_count(fn) > 0 else [])
		teile[fn] = (Time.get_ticks_usec() - t) / 40
	print("MESSPULS main ", _oben(teile, 60))
	var ziele := {}
	var pos: Vector3 = main.local_player.global_position
	for m in main._blick_module() + main.funktionen.module:
		if m and m != main.funktionen and m.has_method("target"):
			var t := Time.get_ticks_usec()
			for i in 10:
				m.target(pos)
			ziele[m.get_script().resource_path.get_file()] = (Time.get_ticks_usec() - t) / 10
	for i in 2:
		ziele["hinweis allein"] = roundi(_dauer(main.interact.hinweis) * 1000.0)
	print("MESSPULS Ziele us=%d %s" % [ziele.values().reduce(func(x, y): return x + y, 0), _oben(ziele, 45)])
	_wer_rechnet("puls")


## Runde 217 (--handymess --kern --ladetest --messort=kern, volles Camp wie bei _puls): was rechnet der Haupt-Faden je Bild, wenn man eine Gruppe
## anhält? Linux zählt die echte Rechenzeit des Fadens, andere Programme auf dem Rechner stören darum kaum. Dazu die längsten Bilder.
func _kern() -> void:
	main.funktionen.orte_alle = true
	main.unlocked_zone = 9
	main.ausbau.voll()
	main.helpers = main.HELPERS.map(func(_h): return 1)
	main.prog["crew_v"] = 0
	main.cfg.quality = 0
	main._apply_settings()
	get_window().size = Vector2i(160, 90)
	get_viewport().disable_3d = true
	var ab: Vector3 = main.SPAWN + Vector3(0, 0.5, 0)
	var mitte: Vector3 = main.CENTER * Vector3(1, 0, 1)
	main.day_time = 0.45
	main._pose(ab, mitte, 0.0)
	await get_tree().create_timer(30.0).timeout
	main.tempo.takten(0.0)
	if "--einzeln" in OS.get_cmdline_user_args():
		await _einzeln()
		print("KERN ende")
		return
	main.tempo.probe = 2
	Engine.max_fps = 40
	Engine.physics_ticks_per_second = 40
	for i in 8:  # Runde 217, abwechselnd: ferne Orte in jedem Bild wie bis Update 216, dann nur jedes vierte
		for neu in [false, true]:
			main.tempo.ort_probe = neu
			await get_tree().create_timer(3.0).timeout
			await _kern_zahl("ferne Orte " + ("jedes vierte Bild" if neu else "in jedem Bild"), ab, mitte)
	print("KERN Orte langsam %d von %d, nah: %s" % [main.tempo.orte.filter(func(o): return o[2]).size(), main.tempo.orte.size(), " ".join(main.tempo.orte.filter(func(o): return not o[2] and is_instance_valid(o[0])).map(func(o): return str(o[0].name)))])
	if "--kurz" in OS.get_cmdline_user_args():
		print("KERN ende")
		return
	var arten := {}
	for x: Node in main.find_children("*", "", true, false):
		if x.is_processing_internal() and x.can_process():
			arten.get_or_add(x.get_class(), []).append(x)
	var wer := {}
	for x in arten.get("CPUParticles3D", []) + arten.get("AnimationPlayer", []):
		var k := str(main.get_path_to(x)).left(50) + (" an" if x is CPUParticles3D and x.emitting else "")
		wer[k] = int(wer.get(k, 0)) + 1
	print("KERN innen: %s | %s" % [arten.keys().map(func(k): return "%s %d" % [k, arten[k].size()]), _oben(wer, 80)])
	print("KERN Bewegungen %d" % get_tree().get_processed_tweens().size())
	var gruppen := {"alles an": []}
	for k in arten:
		gruppen["ohne " + k] = arten[k].map(func(x): return [x, "set_process_internal"])
	var skripte := main.find_children("*", "", true, false).filter(func(x): return x != self and x.get_script() and x.is_processing())
	gruppen["ohne Skripte außer main"] = skripte.map(func(x): return [x, "set_process"])
	gruppen["ohne main"] = [[main, "set_process"]]
	gruppen["ohne Physik-Skripte"] = main.find_children("*", "", true, false).filter(func(x): return x != self and x.is_physics_processing()).map(func(x): return [x, "set_physics_process"])
	gruppen["alles an 2"] = []
	for k in gruppen:
		for g in gruppen[k]:
			if is_instance_valid(g[0]):
				g[0].call(g[1], false)
		await _kern_zahl(k, ab, mitte)
		for g in gruppen[k]:
			if is_instance_valid(g[0]):
				g[0].call(g[1], true)
	main.ui_root.visible = false
	await _kern_zahl("ohne Anzeige", ab, mitte)
	main.ui_root.visible = true
	PhysicsServer3D.set_active(false)
	await _kern_zahl("ohne Physik-Server", ab, mitte)
	PhysicsServer3D.set_active(true)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _kern_zahl("nichts", ab, mitte)
	main.process_mode = Node.PROCESS_MODE_INHERIT
	print("KERN ende")


## Alles steht still, nur ein Modul rechnet: wie viel länger dauert das ganze Bild (mit dem, was es Godot danach an Arbeit macht)?
func _einzeln() -> void:
	var dran: Array = main.find_children("*", "", true, false).filter(func(n): return n != self and n.get_script() and n.has_method("_process") and (n.is_processing() or main.tempo.gebremst.any(func(g): return g[0] == n)))
	var je := {}
	for n in dran:
		je.get_or_add((n.get_script() as Script).resource_path.get_file(), []).append(n)
	var proben := {}
	for k in je:
		proben[k] = func(): je[k].map(func(n): n._process(0.025))
	for fn in _main_teile():
		proben["m" + fn] = main.callv.bind(fn, [0.025] if main.get_method_argument_count(fn) > 0 else [])
	for n: Node in [main] + main.find_children("*", "", true, false):
		if n.get_script() and n.is_physics_processing() and n.has_method("_physics_process"):
			proben["P:" + (n.get_script() as Script).resource_path.get_file()] = n._physics_process.bind(0.025)
	proben["Spieler dreht sich"] = func(): main.local_player.yaw += 0.01
	proben["nichts 2"] = func(): pass
	proben["nichts 3"] = func(): pass
	Engine.max_fps = 0
	PhysicsServer3D.set_active(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	main.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(20.0).timeout  # was noch über mehrere Bilder verteilt lief
	var lauf := func(c: Callable) -> Array:  # abwechselnd ein Bild mit und eins ohne
		var a := [[], []]
		var b := []
		var vor := 0
		for i in 64:
			await get_tree().process_frame
			var t := Time.get_ticks_usec()
			if i > 3:
				a[i % 2].append(t - vor)
			vor = t
			if i % 2 == 0:
				c.call()
				b.append(Time.get_ticks_usec() - t)
		for l in [a[0], a[1], b]:
			l.sort()
		return [a[1][15] - a[0][15], b[16], a[0][15]]
	var ganz := {}
	var danach := {}
	for k in proben:
		var x: Array = await lauf.call(proben[k])
		ganz["%s (%d×)" % [k, je[k].size()] if je.has(k) else k] = x[0]
		danach[k] = x[0] - x[1]
		if k.begins_with("nichts"):
			print("KERN leeres Bild %d us" % x[2])
	print("KERN einzeln us=%d %s" % [ganz.values().reduce(func(x, y): return x + y, 0), _oben(ganz, 110)])
	print("KERN davon danach in Godot us=%d %s" % [danach.values().reduce(func(x, y): return x + y, 0), _oben(danach, 70)])
	get_viewport().disable_3d = false
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for wo in [main.SPAWN + Vector3(0, 0.5, 0), main.CENTER + Vector3(0, 0.5, 6)]:
		main._pose(wo, main.CENTER, 0.0)
		main.zonen.sofort(wo)
		var ms := []
		for i in 40:
			await get_tree().process_frame
			ms.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		ms.sort()
		print("KERN Welt zeichnen, Teil des Prozessors %.2f ms" % ms[20])
	get_viewport().disable_3d = true
	PhysicsServer3D.set_active(true)
	main.process_mode = Node.PROCESS_MODE_INHERIT


func _kern_zahl(wo: String, ab: Vector3, mitte: Vector3) -> void:
	var cpu := func() -> float:
		var f := FileAccess.open("/proc/self/task/%d/schedstat" % OS.get_process_id(), FileAccess.READ)
		return f.get_line().get_slice(" ", 0).to_float() / 1000.0
	for i in 5:
		await get_tree().process_frame
	var weg := 0.0
	var je := PackedFloat32Array()
	var start: float = cpu.call()
	var vor := start
	for n in 320:
		await get_tree().process_frame
		var jetzt: float = cpu.call()
		je.append((jetzt - vor) / 1000.0)
		vor = jetzt
		weg += 0.2
		var r: Vector3 = (ab - mitte).rotated(Vector3.UP, weg / maxf(30.0, (ab - mitte).length()))
		main.local_player.position = mitte + r
		main.local_player.yaw = atan2(-r.z, r.x) + PI
	var schnitt := (vor - start) / 1000.0 / je.size()
	je.sort()
	print("KERN %s: je Bild %.2f ms, Mitte %.2f, 95%% %.2f, 99%% %.2f, längstes %.1f" % [wo, schnitt, je[je.size() / 2], je[int(je.size() * 0.95)], je[int(je.size() * 0.99)], je[-1]])


## was main in jedem Bild der Reihe nach aufruft
func _main_teile() -> Array:
	var code: String = (main.get_script() as Script).source_code
	var teil := code.get_slice("\nfunc _process(delta: float) -> void:\n", 1).get_slice("\nfunc ", 0)
	var r := RegEx.create_from_string("(?m)^\\t+(_\\w+)\\(\\w*\\)")
	var out := []
	for m in r.search_all(teil) + r.search_all(code.get_slice("\nfunc _server_tick(delta: float) -> void:\n", 1).get_slice("\nfunc ", 0)):
		if not m.get_string(1) in out and not m.get_string(1) in ["_fill_overlay"]:
			out.append(m.get_string(1))
	return out


## Runde 214: dieselbe Runde ohne Uhren daneben (die kosten selbst fast 1 ms): was ein Bild und ein Physik-Schritt wirklich rechnen.
## Godots eigene Anzeige taugt dafür nicht, sie nennt nur das längste Bild der letzten Sekunde
func _roh(wo: String, ab: Vector3, mitte: Vector3) -> void:
	var weg := 0.0
	var z := {"phys_ab": 0, "ab": 0, "phys": 0, "schritte": 0, "alles": 0, "malen_ab": 0, "malen": 0}
	var bei_physik := func():
		z.schritte += 1
		if z.phys_ab == 0:
			z.phys_ab = Time.get_ticks_usec()
	var bei_malen := func(): z.malen_ab = Time.get_ticks_usec()
	var fertig := func():
		if z.ab > 0:
			z.alles += Time.get_ticks_usec() - z.ab
			z.malen += Time.get_ticks_usec() - z.malen_ab
	get_tree().physics_frame.connect(bei_physik)
	RenderingServer.frame_pre_draw.connect(bei_malen)
	RenderingServer.frame_post_draw.connect(fertig)
	if main.mobile and main.tempo.probe == 0:
		main.tempo.probe = 2  # main drosselt die Nebensachen wie im Spiel
	get_viewport().disable_3d = true
	Engine.max_fps = 60
	var start := Time.get_ticks_usec()
	var vor := start
	var n := 0
	while vor - start < 15000000:
		await get_tree().process_frame
		var jetzt := Time.get_ticks_usec()
		if z.phys_ab > 0:
			z.phys += jetzt - z.phys_ab
			z.phys_ab = 0
		z.ab = jetzt
		weg += minf((jetzt - vor) / 1000000.0, 0.05) * 8.0
		vor = jetzt
		n += 1
		if not wo.begins_with("band"):
			var r: Vector3 = (ab - mitte).rotated(Vector3.UP, weg / maxf(30.0, (ab - mitte).length()))
			main.local_player.position = mitte + r
			main.local_player.yaw = atan2(-r.z, r.x) + PI
	get_tree().physics_frame.disconnect(bei_physik)
	RenderingServer.frame_pre_draw.disconnect(bei_malen)
	RenderingServer.frame_post_draw.disconnect(fertig)
	Engine.max_fps = 0
	print("MESSROH %s je Bild %.2f ms (davon Anzeige malen %.2f), Physik-Schritt %.2f ms, %d Bilder, %d Schritte" % [wo, z.alles / 1000.0 / n, z.malen / 1000.0 / n, z.phys / 1000.0 / maxi(1, z.schritte), n, z.schritte])


func _dauer(c: Callable) -> float:
	var t := Time.get_ticks_usec()
	c.call()
	return (Time.get_ticks_usec() - t) / 1000.0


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
	_wer_schreibt(wo)
	var merk := 0
	for f in main.netze.gespeichert.values():
		for x in f:
			merk += var_to_bytes(x).size() if x != null else 0
	print("MESSMERK %s %d Flächen %.1f MB" % [wo, main.netze.gespeichert.size(), merk / 1048576.0])
	print("MESSNETZ ", wo, " netze=", main.netze.netze.size(), " teile=", main.netze.teile.size(), " lose=", main.netze.teile.filter(func(t): return t.lose).size())
	_warum(wo, cam)
	print("MESSBILD ", wo, " ", art, " ", _oben(je, 25))


## Jede Schriftgröße und jede Randbreite hält eigene Bilder ihrer Buchstaben: das sind schnell viele MB
func _wer_schreibt(wo: String) -> void:
	var je := {}
	var summe := 0.0
	var alle := {}
	for l in main.find_children("*", "Label3D", true, false):
		alle[l.font if l.font else ThemeDB.fallback_font] = 1
	for f in [main.font_med, main.font_bold, ThemeDB.fallback_font] + alle.keys():
		for r in f.get_rids():
			for g in TextServerManager.get_primary_interface().font_get_size_cache_list(r):
				var k := "%d:%s" % [r.get_id(), g]
				if je.has(k):
					continue
				var mb := 0.0
				for i in TextServerManager.get_primary_interface().font_get_texture_count(r, g):
					var im: Image = TextServerManager.get_primary_interface().font_get_texture_image(r, g, i)
					mb += im.get_data_size() / 1048576.0 if im else 0.0
				je[k] = int(mb * 1000.0)
				summe += mb
	print("MESSSCHRIFT ", wo, " MB=%.1f sorten=%d (in KB) " % [summe, je.size()], _oben(je, 30))


## Was zeichnet einzeln, und warum steckt es in keinem Netz?
func _warum(wo: String, cam: Camera3D) -> void:
	var name_zu := {}
	for d in main._glb_cache:
		for k in main._glb_cache[d]:
			if main._glb_cache[d][k] is Mesh:
				name_zu[main._glb_cache[d][k]] = "%s:%s" % [str(d).get_file().get_basename(), k]
	var je := {}
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or not cam.is_position_in_frustum(g.global_transform * g.get_aabb().get_center()):
			continue
		var weit := cam.global_position.distance_to(g.global_position)
		if g.visibility_range_end > 0.0 and weit > g.visibility_range_end:
			continue
		var t = main.netze.teil_zu.get(g.get_instance_id())
		if (t and not t.lose) or int(main.netze.flach_von.get(g.get_instance_id(), 0)) < 0:
			continue
		var n := 1
		var k := ""
		if g is Label3D:
			if g.text == "":
				continue
			k = "%s \"%s\" %.0fm von %.0f hoch=%.2f" % ["Schild" if g.billboard == 0 else "Name", g.text.left(14).replace("\n", "/"), weit, g.visibility_range_end, g.font_size * g.pixel_size * g.global_basis.get_scale().y]
			n = 2 if g.outline_size > 0 else 1
		elif g is MeshInstance3D and g.mesh:
			n = g.mesh.get_surface_count()
			var grund := "lose" if t else ("neu" if not g.has_meta("perf") else "")
			if grund == "" and not main.netze._fest(g):
				grund = "nicht fest"
				for s in n:
					var m: Material = g.get_active_material(s)
					if main.netze.art(m) == "":
						grund = "Stoff %s %s" % [m.get_class().left(8) if m else "-", "durchsichtig" if m is StandardMaterial3D and m.transparency else (m.resource_name if m else "")]
			k = "%s [%s] %.0fm" % [name_zu.get(g.mesh, "%s/%s" % [str(main.get_path_to(g)).get_slice("/", 0), g.mesh.get_class()]), grund if grund != "" else "allein", weit]
		elif g is MultiMeshInstance3D and g.multimesh and g.multimesh.mesh:
			n = 1 if main.netze.vielfach_zu.has(g.get_instance_id()) else g.multimesh.mesh.get_surface_count()
			k = "Viele %s" % name_zu.get(g.multimesh.mesh, str(main.get_path_to(g)).left(40))
		else:
			k = g.get_class() + " " + str(main.get_path_to(g)).left(40)
		je[k] = int(je.get(k, 0)) + n
	var ks := je.keys()
	ks.sort_custom(func(a, b): return je[a] > je[b])
	for k in ks:
		print("MESSWARUM ", wo, " ", je[k], " ", k)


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
	var teile := {}
	for fn in ["_blick_namen", "_geld_tick", "_code_zeile", "_ziel_tick", "_ruhig_tick", "_erklaeren", "_ring_tick", "_pill_tick", "_logs_draw", "_buffs_draw", "_uhr_draw", "_leiste_draw", "_ring_draw"]:
		if main.hud2.has_method(fn) and not fn.ends_with("_draw"):
			var t := Time.get_ticks_usec()
			for i in 20:
				main.hud2.callv(fn, [0.016] if fn in ["_blick_namen", "_ruhig_tick"] else [])
			teile[fn] = (Time.get_ticks_usec() - t) / 20
	for fn in ["_update_price_board", "_altar_tick", "_workers_visual", "_update_daylight", "_parrot_visuals", "_fish_tick", "_geheim_tick", "_camp2_tick", "_rollen_tick", "_posten_tick", "_squirrels_tick", "_erf_tick",
		"_heat_tick", "_lan_tick", "_stream_chunks", "_update_bodies", "_footprints_tick", "_update_pings", "_animate_menu", "_animate_sloth", "_combo_tick", "_animate_fab", "_animate_ship", "_ents_anim", "_koenig_anim", "_band_anim",
		"_radio_out_tick", "_jz_tick", "_insel_tick", "_mine_tick", "_server_tick", "_local_auto", "_update_hud", "_update_goal", "bag_cap", "mill_mult", "money_mult", "_clock", "is_night", "_build_bar_tick", "_build_tick", "_feuer_flackern"]:
		var arg: Array = [0.016] if main.get_method_argument_count(fn) > 0 else []
		var t := Time.get_ticks_usec()
		for i in 20:
			main.callv(fn, arg)
		teile["m" + fn] = (Time.get_ticks_usec() - t) / 20
	var cam := get_viewport().get_camera_3d().global_position
	var kleine := {"lampen": func(): main.formen_handy.lampen_takt(cam),
		"affen": func():
			for m in main.monkeys:
				if is_instance_valid(m.vis) and m.vis.global_position.distance_to(cam) < 25.0:
					main._animate_monkey(m, 0.016),
		"hinweis": main.interact.hinweis,
		"schriftbreite": func(): main.info_label.get_theme_font("font").get_string_size("Zone 5 · 12:33", HORIZONTAL_ALIGNMENT_LEFT, -1, 20)}
	for k in kleine:
		var t := Time.get_ticks_usec()
		for i in 20:
			kleine[k].call()
		teile[k] = (Time.get_ticks_usec() - t) / 20
	var p: Node = main.local_player
	for fn in ["_local_move", "_local_chop", "_weiter_pruefen", "_local_shoot", "_update_visuals", "_viewmodel", "_idle_anim", "_kamera_stoss", "_physics_process", "weich", "_transport_visuals"]:
		var arg: Array = [[0.0167], [0.0167, 0.0, false, false], [0.0167, 0.0]][["_viewmodel", "_idle_anim"].find(fn) + 1] if p.get_method_argument_count(fn) > 0 else []
		var t := Time.get_ticks_usec()
		for i in 20:
			p.callv(fn, arg)
		teile["p" + fn] = (Time.get_ticks_usec() - t) / 20
	print("MESSHUD ", wo, " ", _oben(teile, 60))
	var ziele := {}  # wer macht die Suche nach dem Ziel teuer?
	var pos: Vector3 = main.local_player.global_position
	for fn in ["_werkzeug", "_stationen", "_plaetze", "_camp", "_baum", "_spass", "rechnen"]:
		ziele["raten" + fn] = roundi(_dauer(main.raten.call.bind(fn)) * 1000.0)
	for fn in ["_zustand", "_sammeln", "_kandidaten", "suche"]:
		ziele[fn] = roundi(_dauer(main.interact.callv.bind(fn, [pos] if fn != "suche" else [])) * 1000.0)
	for m in main._blick_module():
		if m and m.has_method("target"):
			ziele[m.get_script().resource_path.get_file()] = roundi(_dauer(m.target.bind(pos)) * 1000.0)
	print("MESSZIEL ", wo, " ", _oben(ziele, 30))
	var summe := 0
	for k in je:
		summe += je[k]
	print("MESSSKRIPT ", wo, " us=", summe, " ", _oben(je, 90))


func _oben(je: Dictionary, n: int) -> String:
	var ks := je.keys()
	ks.sort_custom(func(a, b): return je[a] > je[b])
	return ", ".join(ks.slice(0, n).map(func(k): return "%s %d" % [k, je[k]]))


## Update 223 (--host --shot --handymess --vergleich): zwei Versionen vergleichen, je Ort Skript-Zeit je Bild (jeder Knoten einzeln, µs), teuerste
## Bilder, Zeichen-Aufrufe und Knoten: Zone 1 am Morgen, Dorf im Regen, sechs Bäume fallen mit vollem Rucksack
func _vergleich() -> void:
	main.unlocked_zone = 9
	await _warte(40.0)
	var b: Array = main.zonen.bild_pose(1, "weg")
	var morgen: Node = main.funktionen.stimmung.nebel if main.funktionen.get("stimmung") else null
	while morgen and morgen.morgen(main.draussen.klima.tage()) < 1.0:
		main.prog.get_or_add("klima", {})["tage"] = main.draussen.klima.tage() + 1
	for o in [["wald_morgen", 0.28, "", b[0], b[1]], ["dorf_regen", 0.5, "regen", main.CENTER + Vector3(0, 0, 14), main.CENTER], ["baeume_fallen", 0.5, "", b[0], b[1]]]:
		if not _dran(o[0]):
			continue
		main.cfg.quality = 2
		main._apply_settings()
		main.zonen.sofort(o[3])
		main.world_event = ""
		main._pose(o[3] + Vector3(0, 0.1, 0), o[4], 0.0)
		await _warte(12.0)
		main.day_time = o[1]
		main.world_event = o[2]
		main.event_left = 900.0
		main.open_overlay("")
		get_viewport().disable_3d = true
		await get_tree().create_timer(0.1 if o[2] != "" else 6.0).timeout
		var nah: Array = []
		if o[0] == "baeume_fallen":
			main.carry[main._my_id()] = main.bag_cap(main._my_id())
			nah = Array(main._trees_near(o[3], 30.0)).filter(func(i): return main.t_state[i] == 0)
			nah.sort_custom(func(x, y): return main.tree_pos(x).distance_to(o[3]) < main.tree_pos(y).distance_to(o[3]))
		await _vergleich_lauf(o, nah)
		get_viewport().disable_3d = false
		for i in 6:
			await get_tree().process_frame
		for q in [2, 0]:
			main.cfg.quality = q
			main._apply_settings()
			main.day_time = o[1]
			await get_tree().create_timer(4.0).timeout
			for an in ([true, false] if morgen and o[0] != "baeume_fallen" else [true]):
				var guss: Node = main.funktionen.stimmung.guss if morgen else null
				if guss and o[0] == "dorf_regen":  # mitten im Laufen anhalten und zählen
					if an:
						guss.schauer(5)
						for i in 60:
							guss.leute.tick(0.05, 0.0, 0.0, true)
						guss.set_process(false)
					for f in guss.leute.liste + ([guss.taenzer.f] if guss.taenzer else []):
						f.n.visible = an
				elif morgen and not an:
					morgen.set_process(false)
					morgen.schwaden.visible = false
				for i in 4:
					await get_tree().process_frame
				var t := Time.get_ticks_usec()
				for i in TAKTE:
					await get_tree().process_frame
				print("VERGLEICH %s q%d%s aufrufe=%d dreiecke=%d knoten=%d bild_ms=%.1f" % [o[0], q, "" if an else " ohne das Neue", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), (Time.get_ticks_usec() - t) / 1000.0 / TAKTE])
			if morgen:
				morgen.set_process(true)
				main.funktionen.stimmung.guss.set_process(true)
	if morgen and _dran("erstmals"):
		_erstmals()
	print("VERGLEICH ende")


func _vergleich_lauf(o: Array, nah: Array) -> void:
	var knoten: Array = []
	for n: Node in [main] + main.find_children("*", "", true, false):
		if n != self and n.get_script() and n.is_processing() and n.has_method("_process"):
			n.set_process(false)
			knoten.append([n, (n.get_script() as Script).resource_path.get_file()])
	var summe := {}
	var bilder: Array = []
	var vor := Time.get_ticks_usec()
	var ab := vor
	while vor - ab < 12000000:
		await get_tree().process_frame
		var jetzt := Time.get_ticks_usec()
		var dt := minf((jetzt - vor) / 1000000.0, 0.05)
		vor = jetzt
		var je := {}
		if nah and bilder.size() % 20 == 5 and bilder.size() < 120:
			var i: int = nah.pop_front()
			main.t_state[i] = 1
			main.fell_tree.rpc(i, Vector3(1, 0, 0))
			je["fell_tree"] = Time.get_ticks_usec() - jetzt
		for k in knoten:
			if is_instance_valid(k[0]) and k[0].is_inside_tree() and k[0].can_process():
				var t := Time.get_ticks_usec()
				k[0]._process(dt)
				je[k[1]] = int(je.get(k[1], 0)) + Time.get_ticks_usec() - t
		var ganz := 0
		for k in je:
			ganz += je[k]
			summe[k] = int(summe.get(k, 0)) + je[k]
		bilder.append([ganz, je, (jetzt - ab) / 1000000.0])
	for k in knoten:
		if is_instance_valid(k[0]):
			k[0].set_process(true)
	var alles := 0
	for k in summe:
		alles += summe[k]
		summe[k] = roundi(float(summe[k]) / bilder.size())
	var zeiten := bilder.map(func(x): return x[0])
	zeiten.sort()
	print("VERGLEICH %s skript_us=%d mitte=%d p99=%d laengstes=%d bilder=%d" % [o[0], alles / bilder.size(), zeiten[zeiten.size() / 2], zeiten[int(zeiten.size() * 0.99)], zeiten[-1], bilder.size()])
	print("VERGLEICHWER %s %s" % [o[0], _oben(summe, 400)])
	bilder.sort_custom(func(x, y): return x[0] > y[0])
	for x in bilder.slice(0, 8):
		print("VERGLEICHSPITZE %s %d us bei %.1fs: %s" % [o[0], x[0], x[2], _oben(x[1], 5)])


## Was kostet das Neue beim ersten Mal (ein langer Haker)? µs beim ersten und beim zweiten Aufruf
func _erstmals() -> void:
	var f: Node = main.funktionen
	var st: Node = f.stimmung
	var p: Node3D = main.local_player
	var o: Vector3 = main._flat(p.global_position) + Vector3(3, 0, 0)
	var rng := RandomNumberGenerator.new()
	var l := [["guss.tueren", st.guss.tueren]]
	for w in ["brett", "blatt", "eimer", "stiel", "buendel"]:
		l.append(["guss " + w, st.guss._netz.bind(w)])
	l += [["guss.tanzplatz", st.guss._tanzplatz.bind(rng)], ["guss.schauer", st.guss.schauer.bind(3)], ["spaene._neu", st.spaene._neu.bind(p)], ["spaene.stellen", st.spaene.stellen.bind(p.netz_mi.Head.mesh)], ["sack._neu", st.sack._neu.bind(p)]]
	for i in 12:
		l.append(["wach %d" % i, func():
			st.wach.los(p, i)
			st.wach.ende(p.peer_id)])
	var wp: RefCounted = load("res://waldpfad.gd").new()
	wp.main = main
	wp.fk = f
	l += [["pfad.meiden", wp.meiden.bind(7)], ["spaet.kreise", main.draussen.spaet.kreise], ["spaet._meiden", main.draussen.spaet._meiden.bind(7)], ["bahn.kreise", main.draussen.bahn.kreise]]
	for w in ["stiel", "haken", "strang", "seil"]:
		l.append(["stumpf " + w, f.stumpf._netz.bind(w)])
	l += [["notizbuch.auf", f.notizbuch.auf.bind(0)], ["blatt.auf", st.blatt.auf], ["hut.flug", f.hutwind.flug.bind(main._my_id(), o + Vector3(0, 2, 0), o, 2, "kapi", 0)], ["raus", f.stumpf._raus.bind(main.t_zone.find(1), o, 0)]]
	var aus := []
	for x in l:
		var t := Time.get_ticks_usec()
		x[1].call()
		var t2 := Time.get_ticks_usec()
		x[1].call()
		aus.append("%s %d/%d" % [x[0], t2 - t, Time.get_ticks_usec() - t2])
	print("VERGLEICHERST ", ", ".join(aus))
