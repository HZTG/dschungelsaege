extends Node
## Nur zum Fotografieren, kommt nicht ins Spiel: jedes Werkzeug in der Hand, von innen und außen, Kamera an Wänden
const LP := preload("res://lagerplan.gd")
var main: Node
var p: Node3D
var o: Vector3
var teil := "ich"

func los() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--teil224="):
			teil = a.substr(10)
	p = main.local_player
	main.cfg.auto_q = false
	main._apply_settings()
	o = main._flat(main.CENTER) + Vector3(0, 90, 0)
	main.day_time = 0.42
	main._box(Vector3(40, 1, 40), o + Vector3(0, -0.5, 0), Color(0.55, 0.62, 0.42), main)
	main._box(Vector3(40, 16, 0.5), o + Vector3(0, 7, -9), Color(0.72, 0.8, 0.86), main)
	await get_tree().create_timer(1.0).timeout
	main.ui_root.visible = false
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	if teil == "sitz":
		await _sitz()
	elif teil == "kam":
		await _kam()
	else:
		await _hand()
	get_tree().quit()

func _foto(n: String) -> void:
	get_viewport().disable_3d = false
	for i in 2:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://snap_%s.png" % n)
	print("B224 ", n)

func _hand() -> void:
	p.set_process(false)
	p.set_physics_process(false)
	main.hotbar.set_process(false)
	main.haende.set_process(teil == "ich")
	var aussen := teil == "aussen"
	if p.first_person == aussen:
		p.toggle_view()
	p.position = o + Vector3(0, 0, 4)
	p.yaw = 0.0
	p.pitch = 0.0
	p.rotation = Vector3.ZERO
	p.pivot.rotation = Vector3.ZERO
	p.model.visible = aussen
	if aussen:
		var k := Camera3D.new()
		main.add_child(k)
		k.fov = 34.0
		k.look_at_from_position(p.position + Vector3(2.6, 1.9, -4.2), p.position + Vector3(0, 1.05, 0))
		k.current = true
	var l := []
	for i in main.TOOL_TIERS.size():
		l.append(["t%02d" % i, i, null, "", main.TOOL_TIERS[i].get("saw", false)])
	for i in 5 + 20 + main.beute.verrueckt.LISTE.size():
		if i < 20 and i >= main.aexte.SAMMEL.size():
			continue
		l.append(["a%02d" % i, -1, main.aexte.mesh(i, main.my_name), "", false])
	l.append(["spitz", -1, main.wz2.hand_mesh("spitz"), "", false])
	l.append(["schwert", -1, main.schwert_mesh(), "", false])
	l.append(["zhammer", -2, null, "", false])
	for k in main.ITEMS:
		l.append(["i_" + k, -3, null, k, false])
	if teil == "waffe":
		await _waffen()
		return
	for e in l:
		if teil == "ich" and not e[0] in ["t00", "t01", "t05", "t09", "t14", "a22", "a29", "a34"] and not e[0].begins_with("i_"):
			continue
		for i in p.tools.size():
			p.tools[i].visible = i == e[1]
			p.view_tools[i].visible = i == e[1]
		p.sammel.visible = e[2] != null
		p.vsammel.visible = e[2] != null
		if e[2]:
			p.sammel.mesh = e[2]
			p.vsammel.mesh = e[2]
		p.hammer.visible = e[1] == -2
		p.vhammer.visible = e[1] == -2
		p.tool_pivot.visible = e[3] == ""
		p.vtool.visible = e[3] == ""
		main.hotbar._modell(p.arm_r, e[3], Vector3(0, -0.5, -0.12), 0.3, Vector3(PI / 2, 0, 0))
		main.hotbar._modell(p.view_pivot, e[3], Vector3(0, 0.0, -0.05), 0.26, Vector3(0.1, 0.6, 0))
		for h in ([["0", 0.0, false]] if e[3] != "" else ([["0", 0.0, false], ["saegt", 0.0, true]] if e[4] else [["0", 0.0, false], ["aus", 1.0, true], ["rein", -0.75, true]])):
			p.chopping = h[2]
			for i in 40:
				p.hub = h[1]
				p._vm_tief = 0.0
				p._vm_ruhe = 0.0
				if aussen:
					p._update_visuals(0.04)
					for j in p.tools.size():
						p.tools[j].visible = j == e[1]
					p.sammel.visible = e[2] != null
				else:
					p._viewmodel(0.04, 0.0, h[2], e[4])
			if aussen and e[3] == "" and h[0] == "rein":
				continue
			await _foto("%s_%s_%s" % [teil, e[0], h[0]])

func _waffen() -> void:
	var pk: Node = main.bauwerk.park
	pk.set_process(false)
	pk._beginnen(0.2, 0.0)
	p.view_pivot.visible = false
	pk.ego_messer.visible = false
	await _foto("s_saege")
	pk.ego_messer.visible = true
	pk.ego_saege.visible = false
	await _foto("s_messer")
	pk.ego_messer.position = Vector3(-0.1, -0.33, -0.55)
	pk.ego_messer.rotation = Vector3(-0.8, 0, 0.3)
	pk._halten(pk.ego_messer)
	await _foto("s_messer2")
	pk._ende(false)
	var af: Node = main.affen
	af.set_process(false)
	for w in main.WEAPONS.size():
		main.weapon_level = w + 1
		main.hotbar.wahl = 1
		main.hotbar._in_hand(p, "#waffe")
		for z in [["0", "", 2.0], ["holt", "wurf", 0.2], ["leer", "wurf", 0.28], ["neu", "wurf", 0.5]]:
			af.ego_art = z[1]
			af.ego_halt = z[2]
			for i in 30:
				p._viewmodel(0.04, 0.0, false, false)
				af._ego(0.04)
			await _foto("w_%d_%s" % [w, z[0]])
	main.hotbar.wahl = 0
	main.hotbar._in_hand(p, "")
	for w in ["topf", "spritze", "koeder"]:
		af.hand = w
		for z in [["0", "", 2.0], ["tut", w, 0.1], ["tut2", w, 0.3]]:
			af.ego_art = z[1]
			af.ego_halt = z[2]
			for i in 30:
				p._viewmodel(0.04, 0.0, false, false)
				af._ego(0.04)
			await _foto("w_%s_%s" % [w, z[0]])
	af.hand = ""
	p.chopping = true    # Waffe links geworfen, Axt rechts
	af.ego_art = "wurf"
	af.ego_halt = 0.2
	for i in 30:
		p._viewmodel(0.04, 0.0, false, false)
		af._ego(0.04)
	await _foto("w_links")

## Mit dem Rücken zur Wand: wo steckt die Kamera in etwas Festem oder zu nah davor?
func _kam() -> void:
	var w: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var orte := []
	p.position = LP.MITTE + Vector3(0, 0.3, 0)
	await get_tree().create_timer(3.0).timeout
	var mitten := [LP.MITTE]
	for n in LP.PLAN:
		mitten.append(LP.ort(n))
	for m in mitten:
		for i in 4:
			var d := Vector3(sin(i * TAU / 4), 0, cos(i * TAU / 4))
			for rein in [true, false]:
				var von: Vector3 = m + d * 14.0 if rein else m
				var q := PhysicsRayQueryParameters3D.create(von + Vector3(0, 1.3, 0), (m if rein else m + d * 20.0) + Vector3(0, 1.3, 0), 1)
				q.exclude = [p.get_rid()]
				var h := w.intersect_ray(q)
				if h.is_empty() or not h.collider is StaticBody3D or absf(h.normal.y) > 0.3:
					continue
				orte.append([Vector3(h.position.x, von.y, h.position.z) + h.normal * 0.55, h.normal, str(h.collider.get_parent().name)])
	print("KAM Orte ", orte.size())
	if p.first_person:
		p.toggle_view()
	var schlimm := 0
	get_viewport().disable_3d = true
	var kugel := SphereShape3D.new()
	kugel.radius = 0.12
	for n in orte.size():
		var e: Array = orte[n]
		for bl in [0.0, 1.2]:
			p.velocity = Vector3.ZERO
			p.position = e[0] + Vector3(0, 0.1, 0)
			p.yaw = atan2(-e[1].x, -e[1].z) + bl
			p.pitch = -0.1
			for i in 6:
				await get_tree().physics_frame
			var kq := PhysicsShapeQueryParameters3D.new()
			var kk := CapsuleShape3D.new()
			kk.radius = 0.33
			kk.height = 1.4
			kq.shape = kk
			kq.collision_mask = 1
			kq.exclude = [p.get_rid()]
			kq.transform.origin = p.global_position + Vector3(0, 1.0, 0)
			if w.intersect_shape(kq, 1) or p.global_position.distance_to(e[0]) > 0.5:
				continue
			await get_tree().process_frame
			var qs := PhysicsShapeQueryParameters3D.new()
			qs.shape = kugel
			qs.collision_mask = 1
			qs.exclude = [p.get_rid()]
			qs.transform.origin = p.cam.global_position
			var t := w.intersect_shape(qs, 3)
			var abst: float = p.cam.global_position.distance_to(p.global_position + Vector3(0, 1.6, 0))
			var boden: float = p.cam.global_position.y - p.global_position.y
			if t or n % 12 == 0 or abst < 0.7:
				if t:
					schlimm += 1
				print("KAM %d_%.1f %s abstand %.2f hoehe %.2f steckt %s sichtbar %s" % [n, bl, e[2], abst, boden, t.map(func(x): return str(x.collider.get_parent().name)), p.model.visible])
				if schlimm < 40 or n % 12 == 0:
					await _foto("kam_%03d_%d" % [n, int(bl)])
					get_viewport().disable_3d = true
	print("KAM schlimm ", schlimm, " von ", orte.size() * 2)
	# Ich-Sicht dicht vor der Wand
	p.toggle_view()
	for n in range(0, orte.size(), maxi(1, orte.size() / 10)):
		p.velocity = Vector3.ZERO
		p.position = orte[n][0] + Vector3(0, 0.1, 0)
		p.yaw = atan2(orte[n][1].x, orte[n][1].z)
		p.pitch = 0.0
		for i in 12:
			await get_tree().physics_frame
		await _foto("kam_ich_%03d" % n)


func _sitz() -> void:
	if p.first_person:
		p.toggle_view()
	p.position = o + Vector3(0, 0.1, 0)
	var k := Camera3D.new()
	main.add_child(k)
	k.fov = 34.0
	k.current = true
	for i in 3:
		p.idle_t = 5.0
		p.idle_kind = "sitzen"
		p.idle_next = 99.0
		await get_tree().create_timer(3.0).timeout
		k.look_at_from_position(p.position + [Vector3(3.2, 1.2, -3.4), Vector3(-3.6, 0.7, -2.4), Vector3(0.5, 0.5, -4.4)][i], p.position + Vector3(0, 0.5, 0))
		k.current = true
		await _foto("sitz_%d" % i)
