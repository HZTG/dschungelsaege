extends Node
## NUR PRÜFUNG, kommt nicht ins Spiel: Update 223 mit eigenen Augen (Ich-Sicht), Zonen 1 bis 3
var main: Node
var p: CharacterBody3D
var t0 := 0
var mess: Array = []
var an := false

class Letzter extends Node:
	var o: Node
	func _ready() -> void: process_priority = 999990
	func _process(_d: float) -> void:
		if o.an: o.mess.append(Time.get_ticks_usec() - o.t0)

func _ready() -> void:
	process_priority = -999990
	var l := Letzter.new(); l.o = self; add_child(l)

func _process(_d: float) -> void:
	t0 = Time.get_ticks_usec()

func _w(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _bild(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var im: Image = get_viewport().get_texture().get_image()
	im.save_png("user://snap_p_%s.png" % nm)

func _reihe(nm: String, n: int, s: float) -> void:
	var a := Time.get_ticks_msec()
	for k in n:
		while Time.get_ticks_msec() - a < k * s * 1000.0:
			await get_tree().process_frame
		await _bild("%s_%02d" % [nm, k])
		print("PBILD %s_%02d bei %.2f s" % [nm, k, (Time.get_ticks_msec() - a) / 1000.0])

func _stat(nm: String) -> void:
	an = false
	var m := mess.duplicate(); mess.clear()
	if m.size() < 5: print("PMESS %s zu wenig %d" % [nm, m.size()]); return
	m.sort()
	var su := 0.0
	for x in m: su += x
	print("PMESS %s Bilder %d, Skripte mittel %.2f ms, Median %.2f, 95%% %.2f, 99%% %.2f, max %.2f" % [nm, m.size(), su / m.size() / 1000.0, m[m.size() / 2] / 1000.0, m[int(m.size() * 0.95)] / 1000.0, m[int(m.size() * 0.99)] / 1000.0, m[-1] / 1000.0])

func _taste(a: String, an_: bool) -> void:
	var e := InputEventAction.new()
	e.action = a; e.pressed = an_; e.strength = 1.0 if an_ else 0.0
	Input.parse_input_event(e)

func _weg(z: int, f := 0.5, k := 1) -> Vector3:
	var q: float = lerpf(main.ZR[z - 1], main.ZR[z], f)
	return main._at_q(main.trail_angle(k, main._eucl_c(main._at_q(main.trail_angle(k, q), q))), q)

func _baum(o: Vector3, g: int, ok: Callable) -> int:
	var b: Array = main._trees_near(o, 40.0).filter(func(i): return main.t_state[i] == 0 and main.t_size[i] == g and ok.call(i))
	b.sort_custom(func(a, c): return main.tree_pos(a).distance_squared_to(o) < main.tree_pos(c).distance_squared_to(o))
	return b[0] if not b.is_empty() else -1

func _vor(i: int, o: Vector3, ab: float, pitch := 0.1) -> void:
	var t: Vector3 = main.tree_pos(i)
	var v: Vector3 = (o - t).normalized()
	main._pose(t + v * (main.tree_r(i) + ab) + Vector3(0, 0.1, 0), t, pitch)

func los() -> void:
	var teil := "sicht"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pteil="): teil = a.substr(8)
	p = main.local_player
	p.set_meta("reel", true)
	main.cfg.tut = 99
	get_viewport().scaling_3d_scale = 0.4 if teil != "nebel" else 0.7
	main.sun.shadow_enabled = teil == "nebel"
	await _w(6.0)
	match teil:
		"tempo": await _tempo()
		"haken": await _haken()
		"sitz": await _sitz()
		"hut": await _hut()
		"hacken": await _hacken()
		"nebel": await _nebel()
		"faellt": await _faellt()
	print("PRUEF223 ende ", teil)
	get_tree().quit()

func _klar(t := 0.45) -> void:
	main.day_time = t
	main.world_event = ""
	main.draussen.klima.force = "trocken"

func _tempo() -> void:
	p.set_process_unhandled_input(false)
	# viele Bäume fallen, dann viele Stümpfe auf einmal
	_klar()
	var o2 := _weg(2, 0.4)
	main._pose(o2, _weg(2, 0.5), 0.0)
	await _w(4.0)
	mess.clear(); an = true
	var b: Array = main._trees_near(o2, 30.0).filter(func(i): return main.t_state[i] == 0).slice(0, 12)
	for i in b:
		main.fell_tree(i, Vector3(1, 0, 0))
		await _w(0.25)
	await _w(4.0)
	_stat("zwölf Bäume fallen")
	if main.funktionen.stumpf.has_method("req_haken"):
		b = b.filter(func(i): return main.t_state[i] == 1)
		print("P Stümpfe da: ", b.size(), " Stämme ", main.drops.size())
		if b.is_empty(): b = [0]
		p.global_position = main.tree_pos(b[0]) + Vector3(1.6, 0.1, 0)
		await _w(1.0)
		mess.clear(); an = true
		main.funktionen.stumpf.ms.clear()
		main.funktionen.stumpf.req_haken(b[0])
		await _w(5.0)
		_stat("Haken")
	for z in [1, 2, 3]:
		main.unlocked_zone = maxi(main.unlocked_zone, z)
		for t in [["mittag", 0.45], ["morgen", 0.285]]:
			_klar(t[1])
			if main.funktionen.get("stimmung"):
				while main.funktionen.stimmung.nebel.morgen(main.draussen.klima.tage()) < 1.0:
					main.prog.get_or_add("klima", {})["tage"] = main.draussen.klima.tage() + 1
			var o := _weg(z, 0.3)
			main._pose(o + Vector3(0, 0.2, 0), _weg(z, 0.6), 0.0)
			main.zonen.sofort(o)
			await _w(8.0)
			main.day_time = t[1]
			Input.action_press("move_forward")
			mess.clear(); an = true
			var ms := Time.get_ticks_msec()
			for k in 120:
				if k % 20 == 0: main._pose(_weg(z, 0.3 + 0.3 * (k / 120.0)) + Vector3(0, 0.2, 0), _weg(z, 0.7), 0.0); main.day_time = t[1]
				await get_tree().process_frame
			print("PGANZ z%d %s %.1f ms je Bild" % [z, t[0], (Time.get_ticks_msec() - ms) / 120.0])
			_stat("laufen z%d %s" % [z, t[0]])
			Input.action_release("move_forward")

func _hacken() -> void:
	# echt hacken: Schläge bis zum Fall, Zeit, und was danach im Gesicht ist
	for z in [1, 2, 3]:
		main.unlocked_zone = maxi(main.unlocked_zone, z)
		_klar()
		var o := _weg(z, 0.45)
		main.zonen.sofort(o)
		p.global_position = o
		await _w(4.0)
		var i := _baum(o, 1, func(_k): return true)
		_vor(i, o, 1.5, 0.05)
		p.set_meta("autochop", true)
		var a := Time.get_ticks_msec()
		await _w(1.2)
		await _bild("hacken_z%d" % z)
		while main.t_state[i] == 0 and Time.get_ticks_msec() - a < 110000:
			await get_tree().process_frame
		print("PHACK z%d Baum %d gefällt nach %.1f s, Fallzeit %.2f, Stämme vorher %d" % [z, i, (Time.get_ticks_msec() - a) / 1000.0, main.fall_time(i), main.drops.size()])
		p.remove_meta("autochop")
		await _reihe("fall_z%d" % z, 8, 0.25)
		await _reihe("danach_z%d" % z, 12, 0.3)   # schütteln nach 2,5 s
		_klar()
		var d := _baum(o, 2, func(k): return main.funktionen.stimmung.atem.haelt(k))
		if d >= 0:
			_vor(d, o, 6.0, 0.35)
			await _w(1.5)
			main.fell_tree(d, (o - main.tree_pos(d)).cross(Vector3.UP).normalized())
			await _reihe("atem_z%d" % z, 10, 0.4)
	# voller Rucksack in der Ich-Sicht und von hinten
	main.carry[1] = main.bag_cap(1)
	main._set_carry_list(1, range(main.bag_cap(1)).map(func(_k): return [1, 1.0, 1]))
	main._pose(_weg(1, 0.3), _weg(1, 0.6), 0.0)
	Input.action_press("move_forward")
	await _reihe("sack_ich", 4, 0.3)
	p.toggle_view()
	await _w(0.8)
	await _reihe("sack_hinten", 4, 0.3)
	p.pitch = -0.6
	await _bild("sack_hinten_runter")
	Input.action_release("move_forward")
	p.toggle_view()

func _faellt() -> void:
	for z in [1, 2, 3]:
		main.unlocked_zone = maxi(main.unlocked_zone, z)
		_klar()
		var o := _weg(z, 0.45)
		main.zonen.sofort(o)
		p.global_position = o
		await _w(4.0)
		for g in [1, 2]:
			var i := _baum(o, g, func(k): return g == 1 or main.funktionen.stimmung.atem.haelt(k))
			if i < 0: continue
			_vor(i, o, 5.0, 0.3)
			await _w(1.0)
			main.fell_tree(i, (o - main.tree_pos(i)).cross(Vector3.UP).normalized())
			for k in 12:
				await _w(0.2 if g == 1 else 0.3)
				await _bild("faellt_z%d_%d_%02d" % [z, g, k])

func _lichtung(z: int) -> Array:
	main.unlocked_zone = maxi(main.unlocked_zone, z)
	_klar()
	var o := _weg(z, 0.45)
	main.zonen.sofort(o)
	p.global_position = o
	await _w(4.0)
	var b: Array = main._trees_near(o, 30.0).filter(func(i): return main.t_state[i] == 0 and main.tree_r(i) > 0.25)
	b.sort_custom(func(a, c): return main.tree_pos(a).distance_squared_to(o) < main.tree_pos(c).distance_squared_to(o))
	b = b.filter(func(i): return main.tree_pos(i).distance_to(main.tree_pos(b[0])) < 9.0)
	main.set_tree_states(PackedInt32Array(b), 1)
	await _w(1.0)
	return [o, b]

func _haken() -> void:
	for z in [1, 2, 3]:
		var l: Array = await _lichtung(z)
		var b: Array = l[1]
		print("P Lichtung z%d Stümpfe %d" % [z, b.size()])
		for k in 12:
			main.spawn_drop(970000 + z * 100 + k, main.tree_pos(b[k % b.size()]) + Vector3(1.4, 0.3, 0.7 * (k % 3)), "holz", z, 1)
		_vor(b[0], l[0], 1.3, -0.45)
		await _w(1.0)
		await _bild("haken_z%d_frage" % z)
		print("P Ziel: ", main.funktionen.stumpf.target(p.global_position), " Rucksack ", main.carry.get(1, 0))
		Input.action_press("interact")
		main._interact()
		await _w(0.5)
		Input.action_release("interact")
		await _reihe("haken_z%d" % z, 24, 0.15)
		print("P übrig: Stümpfe %d, Rucksack %d, Lager %d, Stämme nah %d" % [b.filter(func(i): return main.t_state[i] == 1).size(), main.carry.get(1, 0), main.wood_store, main.drops.values().filter(func(d): return d.node.global_position.distance_to(p.global_position) < 9.0).size()])
		# kurz drücken muss sofort graben
		var r: Array = main._trees_near(l[0], 30.0).filter(func(i): return main.t_state[i] == 0 and main.tree_r(i) > 0.25)
		main.set_tree_states(PackedInt32Array([r[0]]), 1)
		_vor(r[0], l[0], 1.3, -0.45)
		await _w(1.2)
		var a := Time.get_ticks_msec()
		for k in 3:
			Input.action_press("interact"); main._interact()
			await _w(0.1)
			Input.action_release("interact")
			await _w(0.45)
		print("P dreimal kurz: Zustand %d nach %d ms" % [main.t_state[r[0]], Time.get_ticks_msec() - a])
		await _bild("graben_z%d" % z)

func _sitz() -> void:
	for z in [1, 2, 3]:
		var l: Array = await _lichtung(z)
		var b: Array = l[1]
		main._set_carry_list(1, [[z, 1.0, 1], [z, 1.0, 1], [z, 1.0, 1], [z, 1.0, 1]])
		_vor(b[0], l[0], 1.3, -0.45)
		await _w(1.0)
		_taste("schleichen", true)
		await _w(0.15)
		_taste("schleichen", false)
		await _w(0.3)
		print("P sitzt z%d: %s Höhe %.2f" % [z, main.funktionen.stumpfsitz.sitzt, p.global_position.y])
		await _reihe("sitz_z%d" % z, 3, 0.5)
		p.pitch = -0.9
		await _w(0.3)
		await _bild("sitz_z%d_runter" % z)
		p.pitch = -0.4
		p.yaw += 1.3
		await _w(0.3)
		await _bild("sitz_z%d_links" % z)
		p.yaw -= 2.6
		await _w(0.3)
		await _bild("sitz_z%d_rechts" % z)
		p.yaw += 1.3
		p.pitch = -0.1
		p.toggle_view()
		await _w(1.0)
		await _bild("sitz_z%d_hinten" % z)
		var st: Node = main.funktionen.stumpfsitz
		var axt: Node3D = st.bild[1][0]
		var sm: Vector3 = main.tree_pos(b[0]) + Vector3(0, st.hoehe(b[0]), 0)
		print("P Axt z%d: Ort %s Stiel oben %s Kopf %s Stumpf oben %s sammel %s" % [z, axt.global_position, axt.to_global(Vector3.ZERO) , axt.to_global(Vector3(0, axt.mesh.get_aabb().end.y, axt.mesh.get_aabb().position.z)), sm, p.sammel.visible])
		for w in 4:
			st.aussen(sm + Vector3(sin(w * PI / 2 + 0.4) * 2.6, 0.9, cos(w * PI / 2 + 0.4) * 2.6), sm + Vector3(0, 0.3, 0))
			await _w(0.2)
			await _bild("sitz_z%d_aussen%d" % [z, w])
		p.cam.current = true
		p.toggle_view()
		Input.action_press("move_forward")
		await _w(0.6)
		Input.action_release("move_forward")
		await _bild("sitz_z%d_auf" % z)
		print("P steht z%d: %s Ort %s Stumpf %s" % [z, main.funktionen.stumpfsitz.sitzt, p.global_position, main.tree_pos(b[0])])

func _hut() -> void:
	main.unlocked_zone = 3
	var h: Node = main.funktionen.hutwind
	for mit in [false, true, true]:
		_klar()
		var o: Vector3 = h.wegstelle(1 if not mit else 2, 1.0)
		main._pose(o, o + main.welt3.boe_dir, -0.1)
		main.zonen.sofort(o)
		await _w(4.0)
		print("P Hut los: ", h.los(p, mit))
		if h.st.is_empty(): continue
		var nm := "hut_%s" % (h.st.tier if mit else "ohne")
		main._pose(p.global_position, h.st.o, -0.15)
		await _reihe(nm + "_flug", 5, 0.3)
		for k in 2:
			if h.st.is_empty(): break
			var ziel: Vector3 = h.st.o
			main._pose(ziel + (o - ziel).normalized() * 3.0, ziel, -0.3)
			await _w(0.4)
			if not h.st.is_empty(): main._pose(p.global_position, h.st.o, -0.2)
			await _reihe(nm + "_hop%d" % k, 3, 0.45)
			await _w(0.8)
		if h.st.is_empty(): continue
		if mit:
			main._set_carry_list(1, [[1, 1.0, 1]])
			main._pose(h.st.o + (o - h.st.o).normalized() * 2.6, h.st.o, -0.15)
			await _w(1.0)
			await _bild(nm + "_frage")
			for k in 5:
				main._interact()
				await _w(0.6)
				await _bild(nm + "_rede%d" % k)
				await _w(1.2)
		else:
			main._pose(h.st.o + Vector3(0.8, 0.1, 0), h.st.o, -0.5)
			await _reihe(nm + "_da", 3, 0.3)
		print("P Hut Ende: ", h.st)

func _nebel() -> void:
	for z in [1, 2, 3]:
		main.unlocked_zone = maxi(main.unlocked_zone, z)
		_klar(0.27)
		while main.funktionen.stimmung.nebel.morgen(main.draussen.klima.tage()) < 1.0:
			main.prog.get_or_add("klima", {})["tage"] = main.draussen.klima.tage() + 1
		for t in [0.25, 0.29, 0.34, 0.45]:
			var o := _weg(z, 0.5)
			var s: Vector3 = main.sun.global_basis.z * Vector3(1, 0, 1)
			main._pose(o, o + s.normalized() * 10.0, 0.08)
			main.zonen.sofort(o)
			for k in 12:
				main.day_time = t
				await _w(0.5)
			await _bild("nebel_z%d_%02d_sonne" % [z, int(t * 100)])
			main._pose(o, _weg(z, 0.6), 0.0)
			await _w(0.5); main.day_time = t; await _w(0.3)
			await _bild("nebel_z%d_%02d_weg" % [z, int(t * 100)])
