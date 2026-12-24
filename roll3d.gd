# Ego-Ansicht fuer das Dreh-Minispiel (v34, Geheime Huette 2): echter Holztisch unter lila Lampe, zwei Haende
# mit Karo-Aermeln, Drehschale mit drehbarem Deckel, Papes, Filter, Kraeuter-Haeufchen, fertiger Joint.
# Liest nur den Zustand von roll.gd und setzt jedes Teil an die Bildschirm-Stelle, die roll.gd fuer Klicks nutzt.
extends SubViewportContainer

const GLB := "res://models/drehtisch.glb"
const HAND_UP := 0.55   # Hand schwebt so hoch ueber dem Tisch (in Hand-Groessen)

var r: Control
var main: Node
var vp: SubViewport
var cam: Camera3D
var n := {}
var heaps: Array = []
var crumbs: Array = []
var leaves: Array = []
var herb_mat: StandardMaterial3D
var t := 0.0
var lamp_light: OmniLight3D


func setup(m: Node, roll: Control) -> void:
	main = m
	r = roll
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	var rand := ColorRect.new()  # dieselbe Farbe bis zum Bildrand, auch neben dem Kamera-Loch
	rand.color = Color(0.05, 0.02, 0.07)
	rand.show_behind_parent = true
	rand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rand)
	main.randlos(rand)
	env.background_color = rand.color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.34, 0.38)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.05, 0.16)
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	cam = Camera3D.new()
	cam.fov = 52.0
	vp.add_child(cam)
	cam.position = Vector3(0, 5.0, 5.4)
	cam.look_at(Vector3(0, 0, -0.6))
	lamp_light = OmniLight3D.new()
	lamp_light.light_color = Color(0.8, 0.5, 1.0)
	lamp_light.light_energy = 1.7
	lamp_light.omni_range = 14.0
	lamp_light.shadow_enabled = true
	lamp_light.position = Vector3(0.3, 4.0, -0.9)
	vp.add_child(lamp_light)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.82, 0.6)
	sun.light_energy = 0.8
	var warm := OmniLight3D.new()  # warmes Licht vom Feuerzeug-Eck, damit Holz und Haut nicht nur lila sind
	warm.light_color = Color(1.0, 0.65, 0.35)
	warm.light_energy = 1.4
	warm.omni_range = 12.0
	warm.position = Vector3(4.5, 2.5, 1.5)
	vp.add_child(warm)
	sun.rotation = Vector3(-1.0, 0.5, 0)
	vp.add_child(sun)
	for k in ["Tisch", "Wand", "Lampe", "Tablett", "Schale", "Deckel", "Papes", "Papier", "FilterKarte", "FilterRolle",
			"Filter", "Zigarette", "Joint", "Zigarre", "Blatt", "Aschenbecher", "Feuerzeug", "Glas", "Pflanze",
			"HandOffen", "HandGriff"]:
		_mi(k, k)
	_mi("HandOffenL", "HandOffen")
	_mi("HandGriffL", "HandGriff")
	_mi("BlattWickel", "Blatt")
	n.Blatt.visible = false
	n.Wand.position = Vector3(0, -0.2, -4.2)
	n.Lampe.position = Vector3(0.3, 4.6, -0.9)
	n.Aschenbecher.position = Vector3(3.6, 0, -1.7)
	n.Feuerzeug.position = Vector3(4.2, 0, -1.0)
	n.Feuerzeug.rotation.y = 0.5
	n.Glas.position = Vector3(-4.0, 0, -2.2)
	n.Pflanze.position = Vector3(-3.0, 0, -3.3)
	var p2: MeshInstance3D = _mi("Pflanze2", "Pflanze")
	p2.position = Vector3(3.4, 0, -3.5)
	p2.rotation.y = 1.3
	herb_mat = StandardMaterial3D.new()
	herb_mat.albedo_color = Color(0.42, 0.62, 0.25) if r.recipe == "joint" else Color(0.55, 0.36, 0.16)
	main.pixelize_mat(herb_mat, 2.0)
	for i in r.BINS:
		var h := MeshInstance3D.new()
		h.mesh = BoxMesh.new()
		h.material_override = herb_mat
		vp.add_child(h)
		heaps.append(h)
	for i in 40:
		var c := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.035
		sm.height = 0.07
		sm.radial_segments = 6
		sm.rings = 3
		c.mesh = sm
		c.material_override = herb_mat
		c.visible = false
		vp.add_child(c)
		crumbs.append(c)
	for i in 3:
		leaves.append(_mi("Blatt%d" % i, "Blatt"))
	_smoke()


func _mi(key: String, mesh: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(GLB, mesh)
	vp.add_child(m)
	n[key] = m
	return m


func _smoke() -> void:  # lila Dunst unter der Lampe
	var p := CPUParticles3D.new()
	p.amount = 24
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4, 0.5, 1.5)
	p.direction = Vector3(0.2, 1, 0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.3
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	var q := QuadMesh.new()
	var qm := StandardMaterial3D.new()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.albedo_color = Color(0.8, 0.55, 1.0, 0.06)
	q.material = qm
	p.mesh = q
	p.position = Vector3(0, 1.5, -1.5)
	vp.add_child(p)


## Bildschirm-Punkt (roll.gd-Koordinaten) -> Punkt auf der waagrechten Ebene in Hoehe h
func _plane(p: Vector2, h := 0.0) -> Vector3:
	var o := cam.project_ray_origin(p)
	var d := cam.project_ray_normal(p)
	if absf(d.y) < 0.001:
		return o
	return o + d * ((h - o.y) / d.y)


## Weltmeter pro Bildschirm-Pixel auf dem Tisch an Stelle p
func _ppm(p: Vector2) -> float:
	return _plane(p).distance_to(_plane(p + Vector2(100, 0))) / 100.0


func _process(delta: float) -> void:
	if r == null or not is_instance_valid(r) or vp.size.x < 10:
		return
	t += delta
	lamp_light.light_energy = 1.7 + sin(t * 1.7) * 0.1
	var st: String = r.step()
	var zig: bool = r.recipe == "zigarre"
	var ppm := _ppm(r._c())
	var pr: Rect2 = r.paper_rect()
	var pc := _plane(pr.get_center())
	var pw := pr.size.x * ppm
	n.Tablett.position = pc + Vector3(0, 0.0, 0.05)
	n.Tablett.scale = Vector3.ONE * (pw * 1.35 / 3.6)
	var bp := _plane(r.bowl())
	var bs: float = 108.0 * ppm / 0.55
	n.Schale.visible = not zig
	n.Deckel.visible = not zig
	n.Schale.position = bp
	n.Schale.scale = Vector3.ONE * bs
	var gi: int = r.steps.find("grind")
	if zig or r.si <= gi:
		n.Deckel.position = bp + Vector3(0, 0.28 * bs, 0)
		n.Deckel.rotation = Vector3(0, -r.turned * 0.5, 0)
	else:  # Deckel liegt nach dem Zerbroeseln umgedreht daneben
		n.Deckel.position = bp + Vector3(-0.9 * bs, 0.2 * bs, 0.7 * bs)
		n.Deckel.rotation = Vector3(PI, 0.4, 0)
	n.Deckel.scale = Vector3.ONE * bs
	n.Papes.visible = not zig
	n.Papes.position = _plane(r.pack_rect().get_center())
	n.Papes.scale = Vector3.ONE * (r.pack_rect().size.x * ppm / 0.7)
	n.Papes.rotation.y = 0.15
	# Paper fliegt aus dem Heftchen aufs Tablett und wird beim Drehen schmal
	var pk: float = r.paper_k
	var rk: float = r.roll_k
	n.Papier.visible = not zig and pk > 0.01 and not r.finished
	n.Papier.position = n.Papes.position.lerp(pc + Vector3(0, 0.08, 0), pk) + Vector3(0, sin(pk * PI) * 0.6, 0)
	n.Papier.scale = Vector3(pw / 2.6, 1.0, (130.0 * ppm / 0.9) * maxf(0.06, 1.0 - rk) * lerpf(0.3, 1.0, pk))
	_filter(ppm)
	_heaps(ppm, pr, rk)
	_cigar(ppm, pr, pc, bp)
	_rolled(ppm, pr, pc, rk)
	_crumbs()
	_hands(ppm, pr, st, bp, bs)


func _filter(ppm: float) -> void:
	n.Filter.visible = false
	n.FilterKarte.visible = false
	n.FilterRolle.visible = false
	if r.recipe == "zigarre" or r.roll_k >= 0.95 or r.finished:
		return
	var s := 70.0 * ppm / 0.5
	var tgt := _plane(r.filter_target(), 0.07 * s)
	if r.recipe == "zigarette":
		n.Filter.visible = true
		n.Filter.scale = Vector3.ONE * s
		if r.filter_set:
			n.Filter.position = tgt
		elif r.drag:
			n.Filter.position = _plane(r.filter_pos, 0.25 * s)
		else:
			n.Filter.position = _plane(r.filter_home(), 0.07 * s)
		return
	if r.tip_set:  # Joint: aufgerollte Pappe liegt am Paper-Ende
		n.FilterRolle.visible = true
		n.FilterRolle.position = tgt
		n.FilterRolle.scale = Vector3.ONE * s
		return
	var k: float = r.prog if r.step() == "tip" else 0.0
	var hp := _plane(r.filter_home(), 0.01)
	n.FilterKarte.visible = k < 0.95
	n.FilterKarte.position = hp
	n.FilterKarte.scale = Vector3(s * (1.0 - k * 0.85), s, s)
	n.FilterKarte.rotation.y = 0.3
	if k > 0.05:
		n.FilterRolle.visible = true
		n.FilterRolle.position = hp + Vector3(-0.2 * s, 0.07 * s, 0)
		n.FilterRolle.scale = Vector3(s, s * k, s * k)


func _heaps(ppm: float, pr: Rect2, rk: float) -> void:
	var bw: float = pr.size.x * ppm / r.BINS
	for i in r.BINS:
		var h: MeshInstance3D = heaps[i]
		var v: float = r.bins[i]
		h.visible = r.recipe != "zigarre" and v > 0.02 and rk < 0.6 and not r.finished
		var hh := v * 30.0 * ppm * (1.0 - rk)
		var x: float = pr.position.x + (i + 0.5) * pr.size.x / r.BINS
		h.position = _plane(Vector2(x, pr.get_center().y), hh * 0.5 + 0.02)
		h.scale = Vector3(bw * 1.15, maxf(0.01, hh), pr.size.y * ppm * 0.45 * (1.0 - rk * 0.8))
		h.rotation.y = sin(i * 1.7) * 0.2


func _cigar(ppm: float, pr: Rect2, pc: Vector3, bp: Vector3) -> void:
	var zig: bool = r.recipe == "zigarre"
	var ls := pr.size.x * ppm / 2.6
	for i in 3:
		var lf: MeshInstance3D = leaves[i]
		lf.visible = zig and not r.finished and r.roll_k < 0.5
		lf.scale = Vector3.ONE * ls
		if i < r.leaves:  # gestapelt auf dem Brett
			lf.position = pc + Vector3(0, 0.03 + i * 0.03, (i - 1) * 0.08)
			lf.rotation.y = (i - 1) * 0.08
		else:  # Stapel links, wo sonst die Schale steht
			lf.position = bp + Vector3(i * 0.08, 0.03 + (2 - i) * 0.04, -i * 0.06)
			lf.rotation.y = 0.9 + i * 0.2
			lf.scale = Vector3.ONE * ls * 0.6
	var w: MeshInstance3D = n.BlattWickel
	w.visible = zig and r.step() == "wrap"
	if w.visible:  # Deckblatt kreist um die Zigarre
		w.position = pc + Vector3(0, 0.25 * ls, 0)
		w.scale = Vector3(ls, ls, ls * (1.0 - r.wrap_k * 0.7))
		w.rotation = Vector3(r.wrap_k * TAU * 2.0, 0, 0)


func _item() -> MeshInstance3D:
	return n[{"zigarette": "Zigarette", "joint": "Joint", "zigarre": "Zigarre"}[r.recipe]]


func _rolled(ppm: float, pr: Rect2, pc: Vector3, rk: float) -> void:
	for k in ["Zigarette", "Joint", "Zigarre"]:
		n[k].visible = false
	var m := _item()
	if rk <= 0.02 and not r.finished:
		return
	m.visible = true
	var s := pr.size.x * ppm / 2.6
	if r.finished:  # vor die Kamera heben und drehen, beim Anlecken kurz zum Mund
		var lk: float = r.licked
		var fwd := -cam.global_basis.z
		var show := cam.global_position + fwd * 4.4 - cam.global_basis.y * 0.4
		var mouth := cam.global_position + fwd * 2.6 - cam.global_basis.y * 0.9
		var near := sin(lk * PI) if lk > 0.0 and lk < 1.0 else 0.0
		m.position = show.lerp(mouth, near)
		m.scale = Vector3.ONE * s * 0.9
		m.rotation = Vector3(0.25 + sin(t * 1.3) * 0.08, sin(t * 0.8) * 0.5, 0.1)
		return
	var thick := clampf(rk, 0.05, 1.0)
	m.position = pc + Vector3(0, 0.12 * s * thick, 0)
	m.scale = Vector3(s, s * thick, s * thick)
	m.rotation = Vector3(rk * TAU * 1.5, 0, 0)


func _crumbs() -> void:
	for i in crumbs.size():
		var c: MeshInstance3D = crumbs[i]
		c.visible = i < r.crumbs.size()
		if c.visible:
			var cr: Array = r.crumbs[i]
			c.position = _plane(cr[0], 0.3 * cr[2])


func _place_hand(key: String, pos: Vector3, yaw: float, s: float, mirror: bool) -> void:
	var h: MeshInstance3D = n[key]
	h.visible = true
	h.scale = Vector3(-s if mirror else s, s, s)
	h.rotation = Vector3(-0.25, yaw, 0)
	# Fingerspitzen (lokal ~0.85 vor dem Handballen, Richtung -Z) zeigen auf pos
	h.position = pos + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.85 * s)


func _hands(ppm: float, pr: Rect2, st: String, bp: Vector3, bs: float) -> void:
	for k in ["HandOffen", "HandGriff", "HandOffenL", "HandGriffL"]:
		n[k].visible = false
	var hs := 150.0 * ppm  # eine Hand ist ~150 Pixel lang
	var up := HAND_UP * hs
	var bob := sin(t * 2.2) * 0.04 * hs
	var mouse: Vector2 = r.mouse
	if r.finished:  # beide Haende halten das fertige Teil
		var m := _item()
		var side := m.global_basis.x.normalized() * 1.1 * m.scale.x
		_place_hand("HandGriffL", m.position - side + Vector3(0, -0.15, 0.15), -0.7, hs * 0.8, true)
		_place_hand("HandGriff", m.position + side + Vector3(0, -0.15, 0.15), 0.7, hs * 0.8, false)
		return
	if st == "roll" and r.pressed:  # beide Haende rollen das Paper im Takt
		var y := mouse.y
		_place_hand("HandGriffL", _plane(Vector2(pr.position.x - 10, y), up * 0.5), -PI * 0.5 + 0.3, hs, true)
		_place_hand("HandGriff", _plane(Vector2(pr.end.x + 10, y), up * 0.5), PI * 0.5 - 0.3, hs, false)
		return
	var grip: bool = r.pressed or r.drag
	var yaw := clampf((r._c().x - mouse.x) * 0.0006, -0.35, 0.35)  # Finger leicht zur Bildmitte
	_place_hand("HandGriff" if grip else "HandOffen", _plane(mouse, up + bob), yaw, hs, false)
	# linke Hand hilft: haelt beim Zerbroeseln die Schale, sonst das Tablett
	var lpos: Vector3
	if st == "grind":
		lpos = bp + Vector3(-0.75 * bs, 0.3 * bs, 0.25 * bs)
	else:
		lpos = _plane(Vector2(pr.position.x - 40, pr.get_center().y + 60), up * 0.3)
	_place_hand("HandGriffL" if st == "grind" else "HandOffenL", lpos + Vector3(0, bob * 0.5, 0), -0.5, hs, true)
