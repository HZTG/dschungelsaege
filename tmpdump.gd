extends Node
func start(m) -> void:
	await get_tree().create_timer(22.0).timeout
	for n in m.get_children():
		_d(m, n, 0)
	for k in m.station_nodes:
		print("SBOX|", k, "|", m.umzug._box(k))
	print("DUMPFERTIG")
	get_tree().quit()
func _lok(n: Node3D) -> AABB:
	var inv: Transform3D = n.global_transform.affine_inverse()
	var b := AABB(); var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		if not mi.is_visible_in_tree() or mi.mesh == null: continue
		var w: AABB = mi.global_transform * mi.get_aabb()
		if w.size.length() > 60.0 or w.size.y < 0.15 or w.position.y > 3.0: continue
		var l: AABB = (inv * mi.global_transform) * mi.get_aabb()
		b = l if first else b.merge(l); first = false
	return b
func _d(m, n: Node, t: int) -> void:
	if n == m.players_node or n.name == "Wege" : return
	if not (n is Node3D):
		for k in n.get_children(): _d(m, k, t)
		return
	if not (n as Node3D).is_visible_in_tree(): return
	var b := _lok(n)
	if b.size == Vector3.ZERO: return
	var c: Vector3 = n.global_transform * b.get_center()
	var big: bool = maxf(b.size.x, b.size.z) > 16.0 and t < 3 and not str(n.name).begins_with("station_")
	if big and n.get_child_count() > 1:
		for k in n.get_children(): _d(m, k, t + 1)
		return
	if Vector2(c.x, c.z - 270.0).length() > 100.0: return
	print("DING|%s|%.2f|%.2f|%.2f|%.2f|%.3f|%.1f|%s" % [str(n.get_path()).trim_prefix(str(m.get_path()) + "/"), c.x, c.z, b.size.x, b.size.z, n.global_rotation.y, b.size.y, str(n.get_script().resource_path) if n.get_script() else ""])
