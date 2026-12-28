extends "res://spassort.gd"
## Update 198: Jedes große Konzert (konzert.gd) ist anders. Je Kapitel hängt eigener Schmuck an den Säulen vom Bogen, die Leute halten etwas
## anderes in der Hand, und alle acht Takte passiert etwas Eigenes: Konfetti, Blütenregen, Seifenblasen, tanzende Glühwürmchen, Sternschnuppen.
## Ab dem zweiten Kapitel spielt vorher jemand aus den Zonen (musikanten.gd), wenn ihr sein Lied schon gelernt habt. In jeder neuen Runde kommt
## der Nächste. Kennt ihr aus dem Kapitel noch kein Lied, spielen wie immer die drei Affen. Alles rechnet jeder Rechner selbst aus Kapitel und Takt.

const GLBK := "konzert198"
const NAMEN := ["Wimpelfest", "Blütenfest", "Seifenblasen-Fest", "Glühwürmchen-Fest", "Sternenfest"]
const ORT := Vector3(-4.4, 0, -5.1)          # dort steht sonst der Affe mit dem Banjo
const KOMMT_S := 4.0
const TAKTE := 32                            # Schläge bis zur nächsten Überraschung
const WUERMER := 36
const FARBEN := [Color(1, 0.8, 0.3), Color(1.0, 0.62, 0.78), Color(0.75, 0.92, 1.0), Color(0.6, 1.0, 0.55), Color(1.0, 0.9, 0.5)]

var alt := ""
var kap := 0
var vor_z := 0                 # Zone vom Musiker in der Vorgruppe, 0 = die drei Affen
var gast := {}                 # wie musikanten.da[z]
var schmuck: Array = []
var regen: CPUParticles3D
var wurm: MultiMeshInstance3D
var takt := -1


## Wer spielt vor dem Konzert in diesem Kapitel?
func vorgruppe(k: int) -> int:
	if k < 1:
		return 0
	var l: Array = fk.musikanten.lieder().map(func(z): return int(z)).filter(func(z): return z > k * 5 and z <= k * 5 + 5 and fk.musikanten.LEUTE.has(z))
	l.sort()
	return 0 if l.is_empty() else l[(int(main.season) - 1) % l.size()]


func vor_name() -> String:
	return fk.inselkonzert.vor_name() if vor_z < 0 else str(fk.musikanten.LEUTE[vor_z][4]) if vor_z > 0 else ""


## So lange dauert die Vorgruppe
func vor_s() -> float:
	return fk.inselkonzert.VOR_S if vor_z < 0 else fk.konzert.VOR_S if vor_z == 0 else KOMMT_S + (load("res://musikanten/z%02d.ogg" % vor_z) as AudioStream).get_length() + 3.0


## konzert.stand(): eine neue Phase fängt an
func stand(ph: String, k: int) -> void:
	kap = k
	if ph == "einlass" or alt == "" and ph != "":
		vor_z = -1 if fk.inselkonzert.an else vorgruppe(k)   # -1 = die Goldschnäbel
	alt = ph
	if headless:
		return
	if ph == "einlass":  # ein Gast vom letzten Konzert gehört nicht zu diesem
		_gast_geht()
	if ph == "":
		_weg()
		return
	if schmuck.is_empty():
		_schmuecken()
	if ph in ["vorband", "haupt"] and vor_z > 0 and gast.is_empty():  # im Hauptkonzert nur für den, der gerade erst dazukommt
		_gast_kommt()
	elif ph == "zugabe":
		_gast_geht()


func _schmuecken() -> void:
	var b: Node3D = fk.konzert.bogen_knoten()
	for x in [-3.72, 3.72]:
		var n: Node3D = fk.teil(b, GLBK, "Schmuck%d" % kap, Vector3(x, 2.74, -0.44), 0.0, 1.15)
		schmuck.append(n)
		n.scale = Vector3.ONE * 0.01
		n.create_tween().tween_property(n, "scale", Vector3.ONE * 1.15, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if kap == 3:
		_wuermer()
	elif kap > 0:
		_regen()


func _hand(f: Dictionary) -> void:
	f["zeug"] = fk.teil(f.arm_r, GLBK, "Hand%d" % kap, f.hand)
	f.zeug.rotation.x = PI / 2.0  # der Stab steht nach oben, wenn der Arm nach vorn zeigt
	f.zeug.visibility_range_end = 45.0


func _regen() -> void:
	var p := CPUParticles3D.new()
	var q: Mesh
	match kap:
		1:
			var s := SphereMesh.new()
			s.radius = 0.1
			s.height = 0.06
			s.radial_segments = 5
			s.rings = 2
			q = s
		2:
			var s := SphereMesh.new()
			s.radius = 0.28
			s.height = 0.56
			s.radial_segments = 12
			s.rings = 6
			q = s
		_:
			var s := BoxMesh.new()
			s.size = Vector3(0.05, 1.1, 0.05)
			q = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(FARBEN[kap], 0.34) if kap == 2 else FARBEN[kap]
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if kap != 1 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if kap == 2:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.surface_set_material(0, m)
	p.mesh = q
	p.amount = [0, 90, 26, 0, 30][kap] / (2 if main.mobile else 1)
	p.lifetime = [1.0, 7.0, 8.0, 1.0, 1.3][kap]
	p.one_shot = true
	p.explosiveness = [0.0, 0.2, 0.2, 0.0, 0.05][kap]
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = [Vector3.ONE, Vector3(7, 0.6, 7), Vector3(6, 0.2, 6), Vector3.ONE, Vector3(14, 2, 14)][kap]
	p.direction = [Vector3.UP, Vector3(0.3, -1, 0.1), Vector3.UP, Vector3.UP, Vector3(0.75, -1, 0.2)][kap]
	p.spread = [0.0, 25.0, 30.0, 0.0, 0.0][kap]
	p.gravity = [Vector3.ZERO, Vector3(0.1, -0.25, 0), Vector3(0.05, 0.12, 0), Vector3.ZERO, Vector3.ZERO][kap]
	p.initial_velocity_min = [0.0, 0.5, 0.3, 0.0, 11.0][kap]
	p.initial_velocity_max = [0.0, 0.9, 0.7, 0.0, 15.0][kap]
	p.particle_flag_align_y = kap == 4
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.position = main.FIRE_POS + [Vector3.ZERO, Vector3(-3, 7.0, 0), Vector3(-3, 0.8, 0), Vector3.ZERO, Vector3(-8, 17.0, -2)][kap]
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(p)
	regen = p


func _wuermer() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := SphereMesh.new()
	s.radius = 0.07
	s.height = 0.14
	s.radial_segments = 6
	s.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = FARBEN[3]
	s.material = m
	mm.mesh = s
	mm.instance_count = WUERMER
	mm.custom_aabb = AABB(Vector3(-9, -3, -9), Vector3(18, 8, 18))
	wurm = MultiMeshInstance3D.new()
	wurm.multimesh = mm
	wurm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(wurm)
	wurm.global_position = main.FIRE_POS + Vector3(-3.0, 3.6, 0)


## Die Glühwürmchen tanzen über den Leuten: Ring, Acht und Stern wechseln alle acht Takte
func wurm_ort(i: int, p: float) -> Vector3:
	var a := i * TAU / WUERMER
	var formen := [Vector3(cos(a) * 4.5, 0, sin(a) * 4.5), Vector3(sin(a) * 5.0, 0.6 * cos(a * 2.0), sin(a * 2.0) * 2.6), Vector3(0, 0, 0)]
	var r := 4.8 * (0.62 + 0.38 * absf(fposmod(i * 10.0 / WUERMER, 2.0) - 1.0))
	formen[2] = Vector3(cos(a) * r, 0, sin(a) * r)
	var q := p / TAKTE
	var von: Vector3 = formen[posmod(int(q), 3)]
	var nach: Vector3 = formen[posmod(int(q) + 1, 3)]
	var o := von.lerp(nach, smoothstep(0.85, 1.0, q - floorf(q)))
	return o.rotated(Vector3.UP, p * 0.09) + Vector3(0, 0.35 * sin(p * PI * 0.5 + i * 0.7), 0)


# ---------------------------------------------------------------- Der Musiker aus dem Wald

func _gast_kommt() -> void:
	var mu: Node = fk.musikanten
	var o: Vector3 = main._flat(main.FIRE_POS) + ORT
	var d := Vector3(-5.5, 0, 0.4) - ORT
	gast = mu.figur_bauen(vor_z, main, o, atan2(-d.x, -d.z))
	gast.n.set_meta("darf_rein", true)
	gast.n.scale = Vector3.ONE * 0.01
	gast.n.create_tween().tween_property(gast.n, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.chips(o + Vector3(0, 0.5, 0), Color(0.6, 0.45, 0.3), 12)
	gast.nick = 1.4
	gast.ruf = 5.0
	gast.blase.text = "So viele Leute! In Zone %d hören mir sonst nur die Bäume zu." % vor_z
	gast["los"] = false
	fk.konzert.leute_hin = o


func _gast_geht() -> void:
	if gast.is_empty():
		return
	main.chips(gast.n.position + Vector3(0, 0.5, 0), Color(0.6, 0.45, 0.3), 10)
	gast.n.queue_free()
	gast = {}


func _weg() -> void:
	_gast_geht()
	for n in schmuck:
		n.queue_free()
	schmuck.clear()
	for n in [regen, wurm]:
		if n != null:
			n.queue_free()
	regen = null
	wurm = null


# ---------------------------------------------------------------- Jeden Frame, nur solange ein Konzert läuft

func _process(delta: float) -> void:
	if headless or alt == "" or main == null or main.local_player == null:
		return
	var kz: Node = fk.konzert
	if not gast.is_empty():
		_gast(delta, kz)
	for f in kz.leute:
		if not f.has("zeug") and f.da and absi(int(f.n.get_instance_id() / 7)) % 2 == 0:
			_hand(f)
		elif not f.has("zeug") and f.da:
			f["zeug"] = null
	var p: float = main.juke.puls()
	var spielt: bool = alt in ["haupt", "zugabe"] and main.juke.playing
	if wurm != null:
		wurm.visible = alt in ["haupt", "zugabe", "vorband"]
		var q: float = p if spielt else Time.get_ticks_msec() * 0.0006
		for i in WUERMER:
			wurm.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, wurm_ort(i, q)))
	for i in schmuck.size():
		schmuck[i].rotation.z = 0.12 * sin(p * PI + i * PI) if spielt else 0.0
	if not spielt:
		takt = -1
	elif int(p) / TAKTE != takt and int(p) >= 8:
		takt = int(p) / TAKTE
		_moment()


func _moment() -> void:
	var b: Node3D = fk.konzert.bogen_knoten()
	if kap == 0:
		for x in [-3.7, 3.7]:
			main.confetti_at(b.global_transform * Vector3(x, 3.6, -1.0))
			main.confetti_at(b.global_transform * Vector3(x * 0.6, 4.4, -4.5))
		main.play_sfx("pop", b.global_position, -2.0, 0.7)
	elif regen != null:
		regen.restart()
		regen.emitting = true
		main.play_sfx("funkeln", b.global_position + Vector3(-6, 3, 0), -6.0, [1.0, 1.2, 1.5, 1.0, 0.8][kap])
	else:
		main.play_sfx("funkeln", b.global_position + Vector3(-6, 3, 0), -8.0, 1.7)


func _gast(delta: float, kz: Node) -> void:
	var ton: AudioStreamPlayer3D = gast.ton
	if alt == "vorband" and not gast.los and kz.seit >= KOMMT_S:
		gast.los = true
		for h in gast.haende:
			h.i = 0
		ton.volume_db = 0.0
		if kz.seit - KOMMT_S < ton.stream.get_length():
			ton.play(kz.seit - KOMMT_S)
	elif gast.los and not ton.playing and not gast.has("fertig"):
		gast["fertig"] = true
		gast.nick = 1.4
		kz.klatschen()
	fk.musikanten.bild(vor_z, 20.0, delta, gast)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var lied = main.prog.get("lieder")
	var runde: int = main.season
	main.prog["lieder"] = [2, 7, 9, 21]
	main.season = 1
	var a := [vorgruppe(0), vorgruppe(1), vorgruppe(2), vorgruppe(4)]
	main.season = 2
	a.append(vorgruppe(1))
	main.season = runde
	if a != [0, 7, 0, 21, 9]:
		f.append("konzertschau Vorgruppe %s" % str(a))
	if lied == null:
		main.prog.erase("lieder")
	else:
		main.prog["lieder"] = lied
	for z in range(6, 26):
		vor_z = z
		if vor_s() < 12.0 or vor_s() > 60.0:
			f.append("konzertschau Vorgruppe %d dauert %d s" % [z, vor_s()])
	vor_z = 0
	for i in WUERMER:
		if wurm_ort(i, 77.7).length() > 7.0:
			f.append("konzertschau Glühwürmchen zu weit")
			break
	return f


func posen() -> void:
	for e in [0, 1, 2, 3, 4, 6, 9]:
		var k: int = e % 5
		var nur_vor: bool = e > 4
		main.shot_posen.append(["ks_%d" % e, func():
			var kz: Node = fk.konzert
			var fe: Vector3 = main._flat(main.FIRE_POS)
			main.day_time = [0.45, 0.6, 0.45, 0.93, 0.95][k]
			main.prog["lieder"] = range(1, 26)
			main._pose(fe + Vector3(-2, 0.2, 9), fe, 0.0)
			kz.stand("", 0.0, k, 0.8, 0)
			kz.stand("einlass", 0.0, k, 0.8, 0)
			for l in kz.leute:
				l.n.position = l.ziel
				l.warte = 0.0
				l.da = true
			kz.stand("vorband", KOMMT_S - 0.5, k, 0.8, 0)
			if nur_vor:
				kz._kamera(fe + Vector3(-6.8, 2.2, -1.4), fe + ORT + Vector3(0, 1.0, 0))
				await get_tree().create_timer(4.0).timeout
				return
			kz.stand("haupt", 0.0, k, 0.8, 0)
			kz._spiele(1)
			kz._kamera(fe + Vector3(-13.0, 4.6, 1.2), fe + Vector3(3.0, 1.6, -0.3))
			await get_tree().create_timer(5.0).timeout
			_moment()
			await get_tree().create_timer([0.35, 2.6, 2.5, 0.5, 0.7][k]).timeout
			kz.stim = 0.8])
