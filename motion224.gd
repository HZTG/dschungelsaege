extends Node
## Nur zum Prüfen, kommt nicht ins Spiel: was kommt im laufenden Spiel nah ans Auge, und springt die Kamera von hinten?
const LP := preload("res://lagerplan.gd")
var main: Node
var p: Node3D
var teil := "gesicht"
var lage := "start"
var an := false
var bestes := {}      # Name -> kleinster Abstand
var seh := {}         # id -> [erste Zeit, letzte Lage, letzte Bewegung]
var zeile := {}       # Name -> Zeile
var flaechen := {}
var fotos := 0
var je := {}
var uhr := 0.0
var foto_t := 0.0
var knipst := false
var teilchen := {}

func los() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--teil224="):
			teil = a.substr(10)
	p = main.local_player
	p.set_meta("reel", true)
	p.set_meta("autochop", true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	main.unlocked_zone = 4
	main.sync_team([5000.0, 9, 9, 0, 4, 0, false, 9, 0.0, [1, 1, 1, 1, 1], false], "")
	main.ui_root.visible = false
	seed(224)
	get_viewport().disable_3d = true
	if teil == "gesicht":
		await _gesicht()
	elif teil == "leute":
		await _leute()
	elif teil == "kamera":
		await _kamera()
	get_tree().quit()

func _warte(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _foto(n: String) -> void:
	knipst = true
	Engine.time_scale = 0.001
	get_viewport().disable_3d = false
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://snap_%s.png" % n)
	get_viewport().disable_3d = true
	Engine.time_scale = 1.0
	knipst = false
	fotos += 1

func _process(delta: float) -> void:
	if not an or knipst:
		return
	uhr += delta
	foto_t -= delta
	var c: Camera3D = get_viewport().get_camera_3d()
	if c == null or c != p.cam:
		return
	var auge := c.global_position
	var ids := RenderingServer.instances_cull_aabb(AABB(auge - Vector3.ONE * 1.5, Vector3.ONE * 3.0), main.get_world_3d().scenario)
	var schlimm := ""
	var schlimm_d := 9.0
	for id in ids:
		var n: Object = instance_from_id(id)
		if not n is GeometryInstance3D or not n.is_visible_in_tree() or p.is_ancestor_of(n):
			continue
		if n is CPUParticles3D or n is GPUParticles3D:
			if n.emitting:
				var k := lage + " " + _name(n)
				teilchen[k] = teilchen.get(k, 0) + 1
			continue
		var g: Transform3D = n.global_transform
		if not seh.has(id):
			seh[id] = [uhr, g, -99.0]
		var s: Array = seh[id]
		if not s[1].is_equal_approx(g):
			s[1] = g
			s[2] = uhr
		var lebt: bool = uhr - s[2] < 3.0
		var d := _nah(n, g, auge)
		if d > 1.5:
			continue
		var nm := ("LEBT " if lebt else "still ") + _name(n)
		if d < bestes.get(nm, 9.0) - 0.05:
			if d < bestes.get(nm, 9.0) - 0.3:
				print("M224 neu %.2f %s [%s]" % [d, nm, lage])
			var vorn := c.is_position_behind(g.origin)
			zeile[nm] = "%.2f m  %s  [%s] eigene Füße %.1f m weg" % [d, nm, lage, Vector2(g.origin.x - p.global_position.x, g.origin.z - p.global_position.z).length()]
			if d < 0.75 * bestes.get(nm, 9.0) and lebt and d < 0.9 and d < schlimm_d and not (vorn and d > 0.6):
				schlimm = nm
				schlimm_d = d
			bestes[nm] = d
	if je.get(lage, 0) < 14 and (schlimm != "" or foto_t <= 0.0):
		foto_t = 20.0
		var nn := ("nah_%s_%03d_%02d" % [lage, fotos, int(minf(schlimm_d, 9.0) * 10)]) if schlimm != "" else "takt_%s_%03d" % [lage, fotos]
		print("M224 FOTO ", nn, " ", schlimm)
		je[lage] = je.get(lage, 0) + 1
		_foto(nn)

func _name(n: Node) -> String:
	var t := ""
	var o := n
	while o and o != main and t.length() < 70:
		var nn := str(o.name)
		if nn.begins_with("@"):
			nn = nn.get_slice("@", 1)
		t = nn + "/" + t
		o = o.get_parent()
	if n is MeshInstance3D and n.mesh:
		t += n.mesh.resource_path.get_file() + " " + n.mesh.resource_name
	elif n is Label3D:
		t += "'" + n.text.left(20) + "'"
	return t

func _nah(n: GeometryInstance3D, g: Transform3D, auge: Vector3) -> float:
	var l := g.affine_inverse() * auge
	var b := n.get_aabb()
	var q := l.clamp(b.position, b.end)
	var d := (g * q).distance_to(auge)
	if d > 1.5 or not n is MeshInstance3D or n.mesh == null:
		if n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			if n.multimesh.instance_count > 400:
				return 9.0
			var best := 9.0
			var r: float = n.multimesh.mesh.get_aabb().size.length() * 0.35
			for i in n.multimesh.instance_count:
				var it: Transform3D = g * n.multimesh.get_instance_transform(i)
				best = minf(best, maxf(0.0, it.origin.distance_to(auge) - r * it.basis.get_scale().x))
			return best
		return d
	var m: Mesh = n.mesh
	if not flaechen.has(m):
		var f := m.get_faces() if m.get_surface_count() > 0 else PackedVector3Array()
		flaechen[m] = f if f.size() < 9000 else PackedVector3Array()
	var f: PackedVector3Array = flaechen[m]
	if f.is_empty() or n.skin:
		return d
	var bd := 99.0
	for i in range(0, f.size(), 3):
		bd = minf(bd, minf(f[i].distance_squared_to(l), ((f[i] + f[i + 1] + f[i + 2]) / 3.0).distance_squared_to(l)))
	return sqrt(bd) * g.basis.get_scale().x

func _ergebnis() -> void:
	an = false
	var k := bestes.keys()
	k.sort_custom(func(a, b): return bestes[a] < bestes[b])
	for n in k:
		print("M224 NAH ", zeile[n])
	for n in teilchen:
		print("M224 TEILCHEN %d Bilder %s" % [teilchen[n], n])

func _dreh(ziel: Vector3, tempo: float) -> void:
	var d := ziel - p.global_position
	p.yaw = rotate_toward(p.yaw, atan2(-d.x, -d.z), tempo * get_process_delta_time())

func _geh_zu(ziel: Vector3, nah: float, zeit: float) -> bool:
	var t := 0.0
	var alt := p.global_position
	var steh := 0.0
	Input.action_press("move_forward")
	while t < zeit and main._flat(p.global_position).distance_to(main._flat(ziel)) > nah:
		_dreh(ziel, 7.0)
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		steh = steh + dt if p.global_position.distance_to(alt) < 0.3 * dt else 0.0
		alt = p.global_position
		if steh > 1.0:
			break
	Input.action_release("move_forward")
	return main._flat(p.global_position).distance_to(main._flat(ziel)) <= nah + 0.2

func _baeume(sek: float) -> void:
	var t0 := uhr
	while uhr - t0 < sek:
		var k0 := Vector2i(floori(p.global_position.x / main.CHUNK), floori(p.global_position.z / main.CHUNK))
		var best := -1
		var bd := 99.0
		for x in range(-1, 2):
			for y in range(-1, 2):
				for j in main.chunk_trees.get(k0 + Vector2i(x, y), PackedInt32Array()):
					if main.t_state[j] != 0:
						continue
					var d: float = main.tree_pos(j).distance_to(main._flat(p.global_position))
					if d < bd:
						bd = d
						best = j
		if best < 0:
			p.global_position += Vector3(8, 0.5, 0)
			await _warte(0.5)
			continue
		var b: Vector3 = main.tree_pos(best)
		if not await _geh_zu(b, 2.1, 6.0):
			p.global_position = b + Vector3(1.8, 0.5, 0).rotated(Vector3.UP, randf() * TAU)
			await _warte(0.4)
		var t := 0.0
		Input.action_press("chop")
		while main.t_state[best] == 0 and t < 12.0:
			_dreh(b, 8.0)
			p.pitch = lerpf(p.pitch, -0.12, 0.1)
			await get_tree().process_frame
			t += get_process_delta_time()
		Input.action_release("chop")
		if t >= 12.0:
			print("M224 Baum steht noch ", best, " Werkzeug ", main.tool_level)
			p.global_position += Vector3(6, 0.5, 0).rotated(Vector3.UP, randf() * TAU)
		t = 0.0
		while t < 3.0:   # zusehen, wie er fällt
			p.pitch = lerpf(p.pitch, 0.35, 0.05)
			await get_tree().process_frame
			t += get_process_delta_time()
		p.pitch = -0.1

func _dorf(runden: int) -> void:
	var ziele := []
	for n in LP.PLAN:
		var o: Vector3 = main._flat(LP.ort(n))
		if o.distance_to(main._flat(main.CENTER)) < 75.0:
			ziele.append(o)
	ziele.sort_custom(func(a, b): return atan2(a.x - main.CENTER.x, a.z - main.CENTER.z) < atan2(b.x - main.CENTER.x, b.z - main.CENTER.z))
	for r in runden:
		for i in range(r, ziele.size(), runden):
			var w := []
			if main.wegnetz.has_method("bestelle"):
				var au: Dictionary = main.wegnetz.bestelle(p.global_position, ziele[i])
				while not au.fertig:
					await get_tree().process_frame
				w = au.weg
			for q in w:
				if not await _geh_zu(q, 0.35, 12.0):
					p.global_position = q + Vector3(0, 0.3, 0)
			await _warte(0.4)

func _ego(ja: bool) -> void:
	if p.first_person != ja:
		p.toggle_view()

func _affen(sek: float) -> void:
	var t0 := uhr
	var i := 0
	while uhr - t0 < sek:
		if int(main.carry.get(1, 0)) < 3:
			main._set_carry_list(1, [[2, 10.0], [2, 10.0], [2, 10.0]])
		if main.monkeys[i].state in ["wander", "sleep"]:
			var m: Dictionary = main.monkeys[i]
			m.pos = main._flat(p.global_position) + Vector3(6, 0, 0).rotated(Vector3.UP, randf() * TAU)
			m.node.position = m.pos
			m.zone = main.zone_at(p.global_position)
			m.state = "chase"
			m.victim = 1
			m.cd = 0.0
		i = (i + 1) % mini(4, main.monkeys.size())
		await _geh_zu(p.global_position + Vector3(6, 0, 0).rotated(Vector3.UP, randf() * TAU), 0.5, 2.5)
		var m2: Dictionary = main.monkeys[i]
		var t := 0.0
		while t < 2.0:
			_dreh(m2.pos, 6.0)
			await get_tree().process_frame
			t += get_process_delta_time()

func _gesicht() -> void:
	var wald: Vector3 = main._polar(1, 0.4, 0.5)
	p.global_position = main.CENTER + Vector3(0, 0.5, 8)
	_ego(true)
	main.day_time = 0.3
	main.wegnetz.gilt(main.CENTER, main.CENTER)
	while not main.wegnetz.fertig:
		await get_tree().process_frame
	an = true
	lage = "morgen"
	await _dorf(2)
	lage = "abend"
	main.day_time = 0.74
	main.funktionen.campmusik.tanz(8)
	main.funktionen.wunschabend.beginnen(main.funktionen.campleute.nacht())
	await _dorf(2)
	for ego in [true, false]:
		_ego(ego)
		var z := "_ich" if ego else "_hinten"
		main.day_time = 0.4
		lage = "hacken" + z
		p.global_position = wald + Vector3(0, 1, 0)
		await _warte(1.0)
		await _baeume(50.0)
		for e in ["regen", "gewitter", "goldregen", "nebel", "erdbeben", "meteor", "affenparty", "rausch"]:
			lage = e + z
			main.set_event(e, 30.0)
			await _baeume(13.0)
		main.set_event("", 0.0)
		lage = "affen" + z
		await _affen(35.0)
		lage = "hutwind" + z
		main.funktionen.hutwind.los(p, true)
		await _geh_zu(p.global_position + Vector3(20, 0, 0), 1.0, 6.0)
	_ego(true)
	lage = "affenflug"
	if main.funktionen.affenwurf.has_method("flug_fx"):
		main.funktionen.affenwurf.flug_fx(40.0, "Hui!")
	await _warte(4.0)
	lage = "konzert"
	main.day_time = 0.7
	var kz: Node = main.funktionen.konzert
	main.prog["konzert"] = {}
	p.global_position = kz.feuer() + Vector3(3, 0.3, 4)
	kz.beginnen(range(3))
	for i in 20:
		await _geh_zu(kz.feuer() + Vector3(5, 0, 0).rotated(Vector3.UP, randf() * TAU), 0.6, 3.0)
		_dreh(main.dorf.node.global_position if main.dorf.get("node") else kz.feuer(), 20.0)
		await _warte(1.5)
	_ergebnis()

# ------------------------------------------------------------ Kamera von hinten

var alt_x := 0.9
var alt_ort := Vector3.ZERO
var ruhe := 0.0
var zuletzt_rein := false
var schnitt := 0
var alt_l := 5.0
var alt_zu := false
var zu_ms := 0.0
var rein := 0
var raus := 0
var flackern := 0
var wechsel := 0
var kurz := 0
var letzter := 0.0
var serie := 0
var bilder := 0
var lang := 0.0
var gross := 0.0

func _mess() -> void:
	var l: float = p.spring.get_hit_length()
	var x: float = p.spring.position.x
	var dl: float = l - alt_l
	var dx: float = x - alt_x
	var ruck: bool = p.global_position.distance_to(alt_ort) > 1.0
	alt_ort = p.global_position
	if ruck:
		alt_l = l
		alt_x = x
		ruhe = 0.5
	ruhe -= get_process_delta_time()
	if ruhe > 0.0:   # eben hingestellt, das zählt nicht
		alt_l = l
		alt_x = x
		alt_zu = p.zu_nah
		return
	bilder += 1
	var dt := get_process_delta_time()
	lang += dt
	gross = maxf(gross, maxf(absf(dl), absf(dx)))
	if dl < -0.3 or dx < -0.2:
		rein += 1
		if lang - letzter < 0.5 and not zuletzt_rein:
			flackern += 1
		letzter = lang
	elif dl > 0.3 or dx > 0.2:
		raus += 1
		if lang - letzter < 0.5 and zuletzt_rein:
			flackern += 1
		letzter = lang
	if dl < -0.3 or dx < -0.2:
		zuletzt_rein = true
		schnitt += int(dl < -1.5)
	elif dl > 0.3 or dx > 0.2:
		zuletzt_rein = false
	if p.zu_nah != alt_zu:
		wechsel += 1
		if lang - zu_ms < 0.6:
			kurz += 1
		zu_ms = lang
		alt_zu = p.zu_nah
		if serie < 12 and (wechsel % 4 == 1):
			serie += 1
			for k in 6:
				get_viewport().disable_3d = false
				Engine.time_scale = 0.2
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://snap_reihe%02d_%s_%d.png" % [serie, lage, k])
			get_viewport().disable_3d = true
			Engine.time_scale = 1.0
	alt_l = l
	alt_x = x

func _bericht() -> void:
	print("M224 KAMERA %-10s %.0f s, %d Bilder: rein %d, raus %d, hin und her unter 0,5 s %d, Schnitte über 1,5 m %d, größter Schritt %.2f m; Figur weg/da %d mal, davon %d unter 0,6 s" % [lage, lang, bilder, rein, raus, flackern, schnitt, gross, wechsel, kurz])
	rein = 0; raus = 0; schnitt = 0; flackern = 0; wechsel = 0; kurz = 0; bilder = 0; lang = 0.0; gross = 0.0; letzter = -9.0; zu_ms = -9.0

func _kamera() -> void:
	_ego(false)
	p.pitch = -0.12
	main.day_time = 0.45
	p.global_position = main.CENTER + Vector3(0, 0.5, 8)
	main.wegnetz.gilt(main.CENTER, main.CENTER)
	while not main.wegnetz.fertig:
		await get_tree().process_frame
	get_tree().process_frame.connect(_mess)
	lage = "gassen"
	await _dorf(1)
	_bericht()
	var w: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var orte := []
	for n in LP.PLAN:
		var m: Vector3 = LP.ort(n)
		if main._flat(m).distance_to(main._flat(main.CENTER)) > 75.0:
			continue
		for i in 4:
			var d := Vector3(sin(i * TAU / 4), 0, cos(i * TAU / 4))
			for innen in [false, true]:
				var von: Vector3 = (m if innen else m + d * 14.0) + Vector3(0, 1.3, 0)
				var q := PhysicsRayQueryParameters3D.create(von, (m + d * 14.0 if innen else m) + Vector3(0, 1.3, 0), 1, [p.get_rid()])
				var h := w.intersect_ray(q)
				if not h.is_empty() and h.collider is StaticBody3D and absf(h.normal.y) < 0.3:
					orte.append([Vector3(h.position.x, m.y, h.position.z), h.normal])
	lage = "drehen"
	for i in range(0, orte.size(), maxi(1, orte.size() / 40)):
		p.velocity = Vector3.ZERO
		p.global_position = orte[i][0] + orte[i][1] * 0.6 + Vector3(0, 0.15, 0)
		await _warte(0.3)
		letzter = lang
		zu_ms = -9.0
		var t := 0.0
		while t < 4.0:
			p.yaw += 1.6 * get_process_delta_time()
			await get_tree().process_frame
			t += get_process_delta_time()
	_bericht()
	lage = "entlang"
	for i in range(0, orte.size(), maxi(1, orte.size() / 40)):
		var n: Vector3 = orte[i][1]
		var quer := n.cross(Vector3.UP).normalized()
		p.velocity = Vector3.ZERO
		p.global_position = orte[i][0] + n * 0.6 - quer * 3.0 + Vector3(0, 0.15, 0)
		p.yaw = atan2(-quer.x, -quer.z)
		await _warte(0.3)
		await _geh_zu(orte[i][0] + n * 0.6 + quer * 4.0, 0.3, 3.0)
	_bericht()
	lage = "hinein"
	for i in range(0, orte.size(), maxi(1, orte.size() / 40)):
		var n: Vector3 = orte[i][1]
		p.velocity = Vector3.ZERO
		p.global_position = orte[i][0] + n * 5.0 + Vector3(0, 0.15, 0)
		p.yaw = atan2(n.x, n.z)
		await _warte(0.3)
		await _geh_zu(orte[i][0] - n * 3.0, 0.3, 2.5)
		await _geh_zu(orte[i][0] + n * 5.0, 0.3, 2.5)
	_bericht()
	get_tree().process_frame.disconnect(_mess)


func _leute() -> void:
	_ego(true)
	p.set_meta("autochop", null)
	main.day_time = 0.45
	p.global_position = main.CENTER + Vector3(0, 0.5, 8)
	await _warte(6.0)
	var n := 0
	var schlecht := 0
	var vorbei := 0
	var koepfe := main.find_children("*", "MeshInstance3D", true, false).filter(func(h): return h.mesh and h.is_visible_in_tree() and not p.is_ancestor_of(h) and h.get_parent() != main.interact and main.laufregel.kopf_re.search(str(h.name) + " " + h.mesh.resource_name) != null)
	print("LEUTE Köpfe ", koepfe.size())
	for h in koepfe:
		if n >= 45 or not is_instance_valid(h) or not h.is_visible_in_tree():
			continue
		var m: Vector3 = main.laufregel._mitte(h)
		if main._flat(m).distance_to(main._flat(main.CENTER)) > 70.0 or m.y < 0.9 or m.y > 2.2:
			continue
		for seitlich in [0.0, 0.3]:
			var da := false
			for i in 8:
				var v := Vector3(sin(i * TAU / 8), 0, cos(i * TAU / 8))
				var s: Vector3 = main._flat(m) + v * 2.6
				if main.lplan._steckt(s) or not main.lplan.frei_bis(s, main._flat(m) + v * 0.6):
					continue
				p.velocity = Vector3.ZERO
				p.global_position = s + Vector3(0, 0.1, 0) + v.cross(Vector3.UP) * seitlich
				p.yaw = atan2(v.x, v.z)
				da = true
				break
			if not da:
				break
			await _warte(0.6)
			if not is_instance_valid(h):
				break
			var eng := 9.0
			var t := 0.0
			Input.action_press("move_forward")
			while t < 1.6 and is_instance_valid(h):
				await get_tree().process_frame
				t += get_process_delta_time()
				eng = minf(eng, _nah(h, h.global_transform, p.cam.global_position))
			Input.action_release("move_forward")
			if not is_instance_valid(h):
				break
			if seitlich == 0.0:
				n += 1
				schlecht += int(eng < 0.3)
				if eng < 0.3 or n % 12 == 0:
					print("LEUTE %s Gesicht bis %.2f m" % [_name(h), eng])
					if fotos < 12:
						await _foto("leute_%02d" % n)
			else:
				vorbei += int(main._flat(p.global_position).distance_to(main._flat(m)) > 1.0 and eng > 0.2)
	print("LEUTE %d angelaufen, %d näher als 0,3 m, seitlich vorbeigekommen %d" % [n, schlecht, vorbei])
