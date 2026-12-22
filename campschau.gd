extends RefCounted
## Kontrollbilder Camp (--campschau=TEIL): jedes Gebäude schräg von vorn, Straßen, Platz, Abend und Nacht.
## Teile: ein Viertel aus lagerplan.gd (handwerk, helfer, handel, wohnen, spass, abenteuer), "wege", "nacht", "figuren".
## Mit --campzahl: Meshes, Materialien, Lichter und Zeichen-Aufrufe zählen.

const LP := preload("res://lagerplan.gd")


static func posen(main: Node, teil: String) -> void:
	var sp: Array = main.shot_posen
	main.funktionen.orte_alle = true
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
	if teil == "werknah":
		for q in [["garage", -16.0], ["muehle", -15.0], ["windrad", -13.0], ["erfinder", -9.5], ["koehlerplatz", -8.0], ["harzkueche", -7.5], ["werkbank", -22.0], ["truhe", -24.0]]:
			sp.append(["n_" + q[0], func():
				main.day_time = 0.5
				var kk: String = q[0]
				for x in LP.PLAN:
					if str(x).to_lower() == q[0]:
						kk = x
				var b := Basis(Vector3.UP, LP.dreh(kk))
				var hoch := 7.0 if q[0] in ["windrad", "werkbank", "truhe"] else 3.2
				luft.call(LP.ort(kk) + b * Vector3(-2.5, hoch, q[1]), LP.ort(kk) + Vector3(0, 3.0, 0))])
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
