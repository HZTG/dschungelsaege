extends RefCounted
## Kontrollbilder Camp (--campschau=TEIL): jedes Gebäude schräg von vorn, Straßen, Platz, Abend und Nacht.
## Teile: ein Viertel aus lagerplan.gd (handwerk, helfer, handel, wohnen, spass, abenteuer), "wege", "nacht", "figuren".
## Mit --campzahl: Meshes, Materialien, Lichter und Zeichen-Aufrufe zählen.

const LP := preload("res://lagerplan.gd")


static func posen(main: Node, teil: String) -> void:
	var sp: Array = main.shot_posen
	main.funktionen.orte_alle = true
	if "--ausbauvoll" in OS.get_cmdline_user_args():
		main.get_tree().create_timer(8.0).timeout.connect(main.ausbau.voll)
	var c: Vector3 = main._flat(main.CENTER)
	var flug := Camera3D.new()
	flug.fov = 60.0
	flug.far = 400.0
	main.add_child(flug)
	var luft := func(p: Vector3, z: Vector3) -> void:
		main.local_player.position = Vector3(z.x, 0.5, z.z) if p.y > 15.0 else c + Vector3(0, 0.5, 4)
		flug.look_at_from_position(p, z)
		flug.current = true
	if teil == "wege" or teil == "nacht":
		var zeiten: Array = [["", 0.5], ["abend_", 0.765]] if teil == "wege" else [["nacht_", 0.95]]
		for z in zeiten:
			var pose := func(nm: String, p: Vector3, zu: Vector3):
				sp.append([str(z[0]) + nm, func():
					main.day_time = float(z[1])
					luft.call(p, zu)])
			pose.call("oben", c + Vector3(0, 62, 52), c + Vector3(0, 0, 6))
			pose.call("platz", c + Vector3(-7, 8, 21), c)
			for w in [0, 90, 180, -90]:
				var d := Vector3(cos(deg_to_rad(w)), 0, sin(deg_to_rad(w)))
				pose.call("str%d" % w, c + d * 13.0 + Vector3(0, 1.7, 0), c + d * 45.0 + Vector3(0, 1.8, 0))
			for x in [-55.0, -30.0, 9.0, 30.0]:
				for gz in [-LP.GASSE_Z, LP.GASSE_Z]:
					pose.call("gasse%d_%d" % [x, gz], c + Vector3(x, 1.7, gz), c + Vector3(x + 20.0, 1.8, gz))
		return
	if teil == "wild":  # Update 149: Sternwarte bei Nacht und im Fenster, Tempel, alle Bau-Stufen vom Aussichtsturm
		preload("res://wildschau.gd").posen(main, luft)
		return
	if teil == "figuren":
		for k in [5]:
			sp.append(["helfer%d" % k, func():
				main.day_time = 0.5
				var n: Node3D = main._make_helper(k)
				main.add_child(n)
				n.position = c + Vector3(0, 0.1, 9)
				n.rotation.y = 2.5
				luft.call(n.position + Vector3(0, 1.4, 3.2), n.position + Vector3(0, 0.7, 0))])
		sp.append(["musikant13", func():
			var mu: Node = main.funktionen.musikanten
			var o: Dictionary = mu.orte().duplicate()
			o["13"] = mu.suche(13, [])
			main.prog["musiker"] = o
			main.day_time = 0.5
			var p: Vector3 = mu.pos(13)
			main._pose(p + Vector3(6, 1, 0), p, 0.0)
			await main.get_tree().create_timer(8.0).timeout
			var n: Node3D = mu.da[13].n
			flug.look_at_from_position(n.global_transform * Vector3(2.0, 2.2, -5.0), n.position + Vector3(0, 0.9, 0))
			flug.current = true])
		return
	for k in LP.PLAN:
		var e: Array = LP.PLAN[k]
		if e[6] != teil or (str(k)[-1] in ["1", "2", "3"]):
			continue
		sp.append(["h_" + str(k).to_lower(), func():
			main.day_time = 0.5
			var b := Basis(Vector3.UP, LP.dreh(k))
			var weit := maxf(6.5, maxf(float(e[3]), float(e[4])) * 0.95 + 3.5)
			luft.call(LP.ort(k) + b * Vector3(-weit * 0.5, 2.6 + weit * 0.16, -weit * 0.95 - float(e[4]) * 0.2), LP.ort(k) + Vector3(0, 1.5, 0))])
	if teil == "wohnen":
		_wohnen(main, luft)


## Update 149: vier Häuser in allen Baustufen, Baumhaus rundum und bei Nacht, Kapi-Stall voll ausgebaut
static func _wohnen(main: Node, luft: Callable) -> void:
	var sp: Array = main.shot_posen
	var bild := func(nm: String, ort: String, p: Vector3, zu: Vector3, zeit := 0.5):
		sp.append([nm, func():
			main.day_time = zeit
			var t := Transform3D(Basis(Vector3.UP, LP.dreh(ort)), LP.ort(ort))
			luft.call(t * p, t * zu)])
	bild.call("w_baumhaus", "Gaertnerei", Vector3(6.5, 4.5, -14.0), Vector3(3.2, 6.8, 0))
	bild.call("w_baumhaus_deck", "Gaertnerei", Vector3(0.0, 9.6, -7.0), Vector3(3.6, 7.6, 0.6))
	bild.call("w_baumhaus_unten", "Gaertnerei", Vector3(1.0, 1.7, -8.0), Vector3(4.0, 4.0, 0))
	bild.call("w_baumhaus_nacht", "Gaertnerei", Vector3(-1.5, 5.5, -13.0), Vector3(1.6, 5.8, 0), 0.95)
	bild.call("w_gewaechshaus", "Gaertnerei", Vector3(-6.0, 3.0, -10.5), Vector3(-3.0, 1.8, 0))
	for st in 4:
		sp.append(["w_stufe%d" % st, func():
			var alle := {}
			for n in [str(main.local_player.player_name), "Lina", "Ole", "Mia"]:
				alle[n] = {"st": st, "holz": 40.0, "m": {"bett": 1, "ofen": 1, "axtwand": 1, "trophaeen": 1} if st == 3 else {}}
			main.prog["haus"] = alle
			main.prog["forst"] = {str(main.local_player.player_name): {"z": true, "b": [[0, 0.0, 0.0], [1, 0.0, 0.0], [2, 0.0, 0.0], [3, 0.0, 0.0], [4, 0.0, 0.0], [5, 0.0, 0.0]]}}
			main.prog["kapistall"] = {"stufe": st + 1}
			main.prog["kapi"] = 3
			main.day_time = 0.5
			luft.call(LP.ort("Grundstueck0") + Vector3(5, 13, -2), Vector3(-27, 0, 236))])
		for i in ([] if st == 0 else range(4)):
			bild.call("w_haus%d_%d" % [i, st], "Grundstueck%d" % i, Vector3(-6.5 if i % 2 else 1.5, 3.4, -9.0), Vector3(-2.6, 1.7, 0))
	bild.call("w_forst", "Grundstueck0", Vector3(4.5, 4.0, -11.0), Vector3(2.6, 1.6, 0))
	for i in 4:
		bild.call("w_innen%d" % i, "Grundstueck%d" % i, Vector3(-2.6, 1.7, -1.3), Vector3(-3.2, 1.2, 2.5))
	bild.call("w_garten_innen", "Gaertnerei", Vector3(-3.0, 1.7, -3.0), Vector3(-3.0, 1.0, 1.0))
	bild.call("w_kapistall", "KapiStall", Vector3(-3.5, 3.4, -9.5), Vector3(0, 1.4, 0))


static func zahl(main: Node) -> void:
	var meshes := {}
	var mats := {}
	var n := {"MeshInstance3D": 0, "MultiMeshInstance3D": 0, "OmniLight3D": 0, "GPUParticles3D": 0, "CPUParticles3D": 0, "Label3D": 0}
	for o in main.find_children("*", "Node3D", true, false):
		if n.has(o.get_class()):
			n[o.get_class()] += 1
		var me: Mesh = o.mesh if o is MeshInstance3D else (o.multimesh.mesh if o is MultiMeshInstance3D and o.multimesh else null)
		if me:
			meshes[me] = true
			for i in me.get_surface_count():
				mats[me.surface_get_material(i)] = true
		if o is GeometryInstance3D and o.material_override:
			mats[o.material_override] = true
	print("CAMPZAHL ", n, " verschiedene Meshes ", meshes.size(), " Materialien ", mats.size(), " Zeichen-Aufrufe ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Dreiecke ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
