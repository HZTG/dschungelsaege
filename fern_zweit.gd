extends Node
var main: Node
func _ready() -> void:
	_lauf.call_deferred()
func geher(p: Vector3) -> CharacterBody3D:
	var c := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = CapsuleShape3D.new()
	cs.shape.radius = 0.4
	cs.shape.height = 1.7
	cs.position.y = 0.85
	c.add_child(cs)
	c.collision_layer = 0
	main.add_child(c)
	c.global_position = p + Vector3(0, 0.1, 0)
	return c
func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await get_tree().create_timer(1.0).timeout
	var tor: Node = main.draussen.wald.tor
	for z in range(2, 26):
		for k in 7: tor.bauen(z, k)
	# 1. offene Tore dem Weg nach
	main.unlocked_zone = 25
	main._rebuild_zone_stuff(25)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for rueck in [1.0, -1.0]:
		var w := []
		for z in range(2, 26):
			for k in 7:
				var r: float = main._eucl_c(tor.ort(z, k).origin)
				w.append([geher(main._flat(main.zonen._weg_punkt(k, r - 16.0 * rueck))), z, k, r - 16.0 * rueck, r, r - 16.0 * rueck])
		for t in 60 * 26:
			for e in w:
				var c: CharacterBody3D = e[0]
				var ziel: Vector3 = main._flat(main.zonen._weg_punkt(e[2], e[3])) - main._flat(c.global_position)
				if ziel.length() < 1.2 and (e[3] - e[4]) * rueck < 16.0: e[3] += 0.4 * rueck
				var v := ziel.normalized() * 5.0
				c.velocity = Vector3(v.x, c.velocity.y - 0.4 if not c.is_on_floor() else -0.5, v.z)
				c.move_and_slide()
			await get_tree().physics_frame
		for e in w:
			if (e[3] - e[4]) * rueck < 15.0: print("HAENGT richtung ", rueck, " Tor ", e[1], ",", e[2], " bei lokal ", tor.ort(e[1], e[2]).affine_inverse() * e[0].global_position)
			e[0].queue_free()
		print("OFFEN geprüft ", w.size())
	# 2. zu
	for uz in range(1, 25):
		main.unlocked_zone = uz
		main._rebuild_zone_stuff(uz)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var w := []
		for k in 7:
			var x: Transform3D = tor.ort(uz + 1, k)
			for i in 29:
				for sch in [-0.5, 0.0, 0.5]:
					w.append([geher(x * Vector3((i - 14) * 1.0, 0, -11.0)), x, k, (x.basis * Vector3(0, 0, 1)).rotated(Vector3.UP, sch)])
		for t in 60 * 5:
			for e in w:
				var c: CharacterBody3D = e[0]
				c.velocity = Vector3(e[3].x * 6.0, c.velocity.y - 0.4 if not c.is_on_floor() else -0.5, e[3].z * 6.0)
				c.move_and_slide()
			await get_tree().physics_frame
		var h: Array = tor.hecke(main, main.ZR[uz], tor)
		var ring := PackedVector2Array()
		for x in h: ring.append(Vector2(x[0].x, x[0].z)); ring.append(Vector2(x[1].x, x[1].z))
		for e in w:
			var p: Vector3 = e[0].global_position
			if not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), ring): print("DURCH ", uz, " ", e[2], " ", e[1].affine_inverse() * p)
			e[0].queue_free()
		var im := 0
		var tief := 0.0
		for x in h:
			if x[2]: continue
			for i in main._trees_near((x[0] + x[1]) * 0.5, 14.0):
				var tp: Vector3 = main.tree_pos(i)
				var ab: float = Geometry3D.get_closest_point_to_segment(tp, x[0], x[1]).distance_to(tp)
				if ab < main.tree_r(i) + 0.5: im += 1
		var weit := 0.0
		for x in h: weit = maxf(weit, absf(main._dist_c(x[0]) - main.ZR[uz]))
		print("ZU ", uz, " Baeume in der Hecke ", im, " groesste Abweichung vom Rand ", snappedf(weit, 0.1))
	for x in tor.pruef_hecke(): print("PRUEF ", x)
	print("FERTIG")
	get_tree().quit()
