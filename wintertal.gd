extends "res://kullertal.gd"
## Runde 217: das Wintertal. Mitten im warmen Wald steht ein Kühlschrank, so hoch wie ein Haus, und hinten ist er offen. Dahinter liegt immer Schnee.
## Drinnen: ein zugefrorener See (eis.gd), Eisloch-Angeln, der Schneemann mit Meinung, Dackel Turbo mit Schlitten, das Iglu, der Bob im hohlen Stamm
## und Eishockey gegen Pinguine. Zweiter Eingang: Frostis Hintertür in der Eisdiele im Camp.
## Gebaut wird wie im Kullertal nur, solange man dort ist. Stand: prog.fern.wintertal {e: entdeckt}, prog.winter {siehe die Spiele}

const MODELLE := preload("res://wintermodelle.gd")
const BOB := preload("res://bobbahn.gd")
const TIER := preload("res://tierfigur.gd")
const MITTE := Vector3(-4200, 0, 3200)
const SEE := Vector3(0, 0, -6)
const SEE_R := 19.0
const WINTER := ["eisangeln", "schneemann", "dackelschlitten", "iglu", "bobfahrt", "eishockey"]
const KUEHL := ["Bitte Tür zu! Es zieht aus Zone 1.", "Ich bin kein Kühlschrank. Ich bin eine Abkürzung mit Licht.", "Die Salami gehört Frosti. Hände weg.", "Psst. Das Licht geht nie aus. Niemals.", "Hinter der Butter links, dann immer geradeaus."]
const RUTSCHER := ["Bahn frei, ich habe keine Bremse!", "Das war Absicht!", "Mein Bauch, meine Regeln!", "Links ist rechts! Rechts ist auch rechts!", "Tschuldigung! Nicht wirklich."]

var tuer: Node3D
var flocken: CPUParticles3D
var bummler: Array = []        # drei Pinguine rutschen über den See
var von_camp := false


func _init() -> void:
	glb = "res://models/winter.glb"
	_fern("wintertal", 2, 5.0, "Das Wintertal", "Lumi: Brr! Da vorne kommt kalte Luft aus dem Wald. Hat da jemand einen Kühlschrank offen gelassen?")
	eigen_bild = "sz_wintertal"


## Auch vor der offenen Tür ist frei: vom Waldweg aus sieht man den Kühlschrank leuchten
func ort_da() -> bool:
	var alt := gerodet
	var da := super()
	if da and gerodet != alt and multiplayer.is_server():
		fk._roden(node, AABB(Vector3(-3.6, 0, -11.0), Vector3(7.2, 5.0, 7.0)))
	return da


func mitte() -> Vector3:
	return MITTE


func spiele() -> Array:
	return WINTER


func frei_weit() -> bool:
	return fk.feld.wer != null and fk.feld.wer == fk.bobfahrt or fk.iglu.drin_(main.local_player.global_position)


# ---------------------------------------------------------------- Der Kühlschrank im Wald

func aufbau() -> void:
	stueck("w_kuehl", Vector3.ZERO, drin)
	tuer = gelenk(Vector3(-2.1, 0, -1.5))
	stueck("w_tuer", Vector3.ZERO, tuer)
	tuer.rotation.y = 1.9
	var l: Label3D = fk.schild(tuer, tr("BITTE\nTÜR ZU!"), Vector3(1.6, 4.3, -0.24), 62, Color(0.75, 0.2, 0.15))
	l.rotation.z = -0.06
	fk.kollision(drin, [[Vector3(0.4, 5.8, 3.2), Vector3(-2.0, 2.9, 0)], [Vector3(0.4, 5.8, 3.2), Vector3(2.0, 2.9, 0)], [Vector3(4.2, 5.8, 0.4), Vector3(0, 2.9, 1.5)]])


func bild(delta: float) -> void:
	tuer.rotation.y = 1.9 + 0.12 * sin(uhr * 0.8)
	if fmod(uhr, 1.4) < delta and ich_hier().length() < 25.0:
		main.chips(wo(Vector3(randf_range(-1.4, 1.4), 0.8, -1.8)), Color(0.92, 0.97, 1.0), 5)
	spruch_t -= delta
	if spruch_t <= 0.0 and ich_hier().length() < 11.0:
		spruch_t = randf_range(12.0, 20.0)
		sagen(tr(KUEHL.pick_random()), Vector3(0, 5.2, -1.8), 4.5)


func target(_p: Vector3) -> Array:
	var lp = main.local_player
	if tal and lp and lp.global_position.distance_to(MITTE + FASS) < 6.0:
		return ["heim"] if fk.schaut(MITTE + FASS + Vector3(0, 1.6, -1.2), 5.4, 0.7) else []
	return ["fass"] if drin and fk.schaut(wo(Vector3(0, 1.8, 0.4)), 5.0, 0.75) else []


func prompt(t: Array) -> String:
	return "[E] In den Kühlschrank steigen" if t[0] == "fass" else "[E] Zurück ins Warme"


@rpc("authority", "call_local", "reliable")
func rein() -> void:
	if tal and innen(main.local_player.global_position):
		return
	von_camp = main._dist_c(main._flat(main.local_player.global_position)) < 80.0
	main.play_sfx("creak", null, -2.0, 0.8)
	main._fade(func():
		_errichten()
		main.teleport_to(MITTE + ANKUNFT + Vector3(randf_range(-2.0, 2.0), 0, 0))
		main.local_player.yaw = 0.0
		main.play_sfx("schnee", null, 0.0)
		main.show_banner("WINTERTAL", "Bob, Eishockey, Angeln und ein Schneemann mit Meinung"))


func heim() -> void:
	fk.feld.lass(fk.feld.wer)
	main.play_sfx("creak", null, -2.0, 0.8)
	main._fade(func():
		var laden: Node3D = fk.eisdiele.node
		if von_camp and laden and laden.visible:
			main.teleport_to(laden.global_transform * Vector3(0, 0, -2.6))
		else:
			main.teleport_to(wo(Vector3(0, 0, -5.0)) if node.visible else main.SPAWN)
		main.play_sfx("tuer", null, -2.0))


# ---------------------------------------------------------------- Das Tal

var _stoff: ShaderMaterial


## wie zonen.blick_stoff, nur mit kühlem Lichtrand
func stoff() -> ShaderMaterial:
	if _stoff == null or not _stoff in main.zonen.blick_stoffe:
		_stoff = main.zonen.blick_stoff.duplicate()
		_stoff.set_shader_parameter("rand", Vector3(0.45, 0.65, 1.0))
		main.zonen.blick_stoffe.append(_stoff)
	return _stoff


## unwetter.licht: im Tal ist die Luft klar und blau statt sandgelb
func luft(hell: float) -> void:
	if tal and main.local_player and innen(main.local_player.global_position):
		main.env_res.fog_light_color = main.env_res.fog_light_color.lerp(Color(0.66, 0.8, 0.98) * hell, 0.85)
		main.sun.light_color = main.sun.light_color.lerp(Color(0.93, 0.96, 1.0), 0.7 * hell)


## Modelle mit w_ kommen aus wintermodelle.gd, alle anderen aus winter.glb (Winterinsel)
func stueck(name_: String, pos: Vector3, eltern: Node3D, gr := 1.0, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if name_.begins_with("w_"):
		mi.mesh = MODELLE.netz(name_)
		mi.material_override = stoff()
	else:
		mi.mesh = main.glb_mesh(glb, name_)
	mi.position = pos
	mi.rotation.y = ry
	mi.scale = Vector3.ONE * gr
	if mi.mesh.get_aabb().size.length() * gr < 1.7:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 70.0
	eltern.add_child(mi)
	return mi


func _fest() -> void:
	BOB.bauen()
	fk.kollision(tal, [[Vector3(4.6, 5.8, 0.6), FASS + Vector3(0, 2.9, 1.5)], [Vector3(0.5, 5.8, 3.2), FASS + Vector3(-2.0, 2.9, 0)], [Vector3(0.5, 5.8, 3.2), FASS + Vector3(2.0, 2.9, 0)]])


## Höhe vom Schnee: der Platz ist flach, drumherum liegen Berge, an der Bobbahn geht der Hang mit
static func hoehe(p: Vector2, punkte: Array) -> float:
	var r := p.length()
	var h := smoothstep(44.0, 105.0, r) * (13.0 + 8.0 * sin(p.x * 0.05 + 1.0) * cos(p.y * 0.043) + 3.0 * sin(p.x * 0.13 + p.y * 0.11))
	var best := 1e9
	var y := 0.0
	for q in punkte:
		var w := p.distance_squared_to(Vector2(q.x, q.z))
		if w < best:
			best = w
			y = q.y
	best = sqrt(best)
	if best < 60.0 and r > 40.0:
		h = lerpf(minf(y - 2.6, h if r < 46.0 else 1e9), maxf(h, y * 0.55), smoothstep(5.0, 60.0, best))
	return h


func _landschaft() -> void:
	const FELD := 6.0
	const N := Vector2i(42, 74)
	var ab_ := Vector2(-110, -342)
	var punkte := []
	for i in range(0, BOB.linie.size(), 6):
		punkte.append(BOB.linie[i])
	var hoch := PackedFloat32Array()
	for j in N.y:
		for i in N.x:
			hoch.append(hoehe(ab_ + Vector2(i, j) * FELD, punkte))
	var B := MODELLE.B
	var schnee: Array = ["d3e3fb", "c9dcf8", "dbe9fd", "bfd4f3"].map(func(c): return B.f(c))
	var fels: Array = ["8fa0b4", "7d8ea3"].map(func(c): return B.f(c))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for j in N.y - 1:
		for i in N.x - 1:
			var k := j * N.x + i
			var v := []
			for e in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				v.append(Vector3(ab_.x + (i + e[0]) * FELD, hoch[k + e[0] + e[1] * N.x], ab_.y + (j + e[1]) * FELD))
			for t in [[0, 1, 2], [0, 2, 3]]:
				var n := Plane(v[t[0]], v[t[1]], v[t[2]]).normal
				var c: Color = fels[rng.randi() % 2] if n.y < 0.62 else schnee[rng.randi() % 4]
				for z in t:
					st.set_color(c)
					st.set_normal(n)
					st.add_vertex(v[z])
	_netz(st.commit(), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_see()
	_bahn()
	stueck("w_kuehl", FASS, tal)
	var tu := stueck("w_tuer", FASS + Vector3(-2.1, 0, -1.5), tal, 1.0, 1.9)
	fk.schild(tu, tr("HIER GEHT ES\nINS WARME"), Vector3(1.6, 4.3, -0.24), 44, Color(0.75, 0.2, 0.15))
	# Laternen um den See und am Weg, am Handy ohne echtes Licht
	for w in [0.35, 1.05, 2.1, 2.75, 3.6, 4.4, 5.0, 5.9]:
		stueck("w_laterne", SEE + Vector3(cos(w), 0, sin(w)) * (SEE_R + 1.6), tal)
	for p in [Vector3(-3.4, 0, 31), Vector3(3.4, 0, 31)]:
		stueck("w_laterne", p, tal)
	for i in 30:   # Schneewehen am Rand
		var w := i * TAU / 30.0 + 0.1
		var p := Vector3(cos(w), 0, sin(w)) * (RAND + 3.0)
		if p.distance_to(FASS) > 6.0 and _an_der_bahn(p) > 5.0:
			stueck("w_wehe", p, tal, 1.5 + 0.7 * absf(sin(i * 2.7)), i * 1.9)
	var baeume := []
	for v in 700:
		if baeume.size() >= 130:
			break
		var p := Vector3(rng.randf_range(-100, 130), 0, rng.randf_range(-320, 84))
		if Vector2(p.x, p.z).length() < RAND + 6.0 or _an_der_bahn(p) < 7.0 or baeume.any(func(b): return Vector2(b.x - p.x, b.z - p.z).length() < 5.0):
			continue
		var i := int((p.x - ab_.x) / FELD)
		var j := int((p.z - ab_.y) / FELD)
		var k := j * N.x + i
		p.y = minf(minf(hoch[k], hoch[k + 1]), minf(hoch[k + N.x], hoch[k + N.x + 1]))
		baeume.append(p)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = MODELLE.netz("w_tanne")
	mm.instance_count = baeume.size()
	for i in baeume.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * (1.1 + 0.7 * absf(sin(i * 3.3)))), baeume[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = stoff()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tal.add_child(mmi)
	_schneefall()
	bummler = []
	for i in 3:
		var n: Node3D = TIER.neu(main, "pingu", tal)
		n.scale = Vector3.ONE * (0.8 + 0.12 * i)
		bummler.append({"n": n, "w": i * 2.1, "blase": fk.blase(n, 1.5), "t": 0.0, "stoss": 0.0})


func _see() -> void:
	var B := MODELLE.B
	var b := B.new(8)
	var farben := ["a9d8ee", "b7e0f2", "9fd0e9", "c6e8f6"]
	for i in 40:
		for r in [[0.0, 7.0], [7.0, 13.5], [13.5, SEE_R]]:
			var e := []
			for q in [[i, r[0]], [i, r[1]], [i + 1, r[1]], [i + 1, r[0]]]:
				var w: float = (int(q[0]) % 40) * TAU / 40.0
				e.append(SEE + Vector3(cos(w), 0, sin(w)) * q[1] * (1.0 + 0.02 * sin(w * 7.0) * float(q[1] > 14.0)) + Vector3(0, 0.02, 0))
			b.viereck(e[0], e[1], e[2], e[3], B.f(farben[(i * 7 + int(r[0])) % 4]), Vector3(0, -50, 0))
		var w := i * TAU / 40.0   # Schneerand
		b.kugel(SEE + Vector3(cos(w), 0, sin(w)) * (SEE_R + 0.5), 1.1 + 0.3 * sin(i * 2.3), B.f(MODELLE.SCHNEE), 6, 4, Vector3(1.3, 0.22, 1.3))
	for i in 34:   # Risse und alte Kratzer
		var w := i * 2.4
		var p := SEE + Vector3(cos(w), 0, sin(w)) * (3.0 + 15.0 * absf(sin(i * 1.7)))
		b.kiste(p + Vector3(0, 0.026, 0), Vector3(1.2 + 1.6 * absf(sin(i * 3.1)), 0.008, 0.05), B.f("f4fbff"), Vector3(0, i * 0.9, 0))
	var mi := _netz(b.mesh("see"), Vector3.ZERO)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Die Eisrinne: halbrund, außen Schnee, in jeder zweiten Kurve bunte Fähnchen
func _bahn() -> void:
	var B := MODELLE.B
	var b := B.new(21)
	var alt := []
	var m: int = BOB.linie.size() - 1
	for k in m / 3 + 1:
		var s := minf(k * 3.0, m)
		var l: Transform3D = BOB.lage(s)
		var flach := 1.0 - 0.85 * smoothstep(m - 34.0, m - 14.0, s)   # im Auslauf wird sie flach
		var neu := []
		for i in 9:
			var w := lerpf(-1.25, 1.25, i / 8.0)
			neu.append(l * Vector3(sin(w) * BOB.R, (1.0 - cos(w)) * BOB.R * flach, 0))
		neu.push_front(l * Vector3(-BOB.R - 0.9, (1.0 - cos(1.25)) * BOB.R * flach - 0.1, 0))
		neu.push_front(l * Vector3(-BOB.R - 2.4, -2.8 * flach - 0.1, 0))
		neu.append(l * Vector3(BOB.R + 0.9, (1.0 - cos(1.25)) * BOB.R * flach - 0.1, 0))
		neu.append(l * Vector3(BOB.R + 2.4, -2.8 * flach - 0.1, 0))
		if not alt.is_empty():
			for i in neu.size() - 1:
				var c: Color = B.f(MODELLE.SCHNEE) if i < 2 or i > neu.size() - 4 else B.f(["bfe4f4", "a9d8ee"][(k + i) % 2])
				if i in [1, neu.size() - 3] and k % 2 == 0:
					c = B.f("e0473c" if i == 1 else "3f8fd6")
				var n := Plane(alt[i], neu[i], neu[i + 1]).normal
				b.viereck(alt[i], neu[i], neu[i + 1], alt[i + 1], c, (alt[i] + neu[i + 1]) * 0.5 - n * (5.0 if n.y > 0.0 else -5.0))
		alt = neu
	_netz(b.mesh("bobbahn"), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _an_der_bahn(p: Vector3) -> float:
	var best := 1e9
	for i in range(0, BOB.linie.size(), 4):
		best = minf(best, Vector2(p.x - BOB.linie[i].x, p.z - BOB.linie[i].z).length_squared())
	return sqrt(best)


func _schneefall() -> void:
	flocken = CPUParticles3D.new()
	flocken.amount = 60 if main.mobile else 150
	flocken.lifetime = 7.0
	flocken.preprocess = 5.0
	flocken.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flocken.emission_box_extents = Vector3(17, 0.5, 17)
	flocken.direction = Vector3(0.3, -1, 0.1)
	flocken.spread = 25.0
	flocken.gravity = Vector3(0.05, -0.12, 0)
	flocken.initial_velocity_min = 0.7
	flocken.initial_velocity_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	flocken.mesh = q
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	flocken.material_override = mt
	tal.add_child(flocken)


func leben(delta: float) -> void:
	var lp: Vector3 = main.local_player.global_position
	flocken.global_position = lp + Vector3(0, 9, 0)
	for b in bummler:   # sie rutschen ihre Runden außen herum und passen nicht auf
		b.w += delta * 0.16 * (1.0 + 0.4 * sin(b.w * 3.0))
		var r := SEE_R - 2.6 - 0.8 * sin(b.w * 2.0 + b.stoss)
		var p := SEE + Vector3(cos(b.w), 0, sin(b.w)) * r
		if fk.eishockey.phase != "" and p.x > -9.0 and absf(p.z - SEE.z) < 8.5:   # um das Spielfeld herum
			p.z = SEE.z + 8.0 * signf(p.z - SEE.z + 0.01)
		b.n.rotation.y = lerp_angle(b.n.rotation.y, atan2(sin(b.w), -cos(b.w)) , minf(1.0, delta * 5.0))
		b.n.position = p + Vector3(0, 0.03, 0)
		b.t -= delta
		if b.n.global_position.distance_to(lp) < 34.0:
			b.n.bewegen(delta, 3.0, "rutsch")
		if b.t <= 0.0 and b.n.global_position.distance_to(lp) < 1.3:
			b.t = 5.0
			b.stoss += 1.5
			main.local_player.push = main._flat(lp - b.n.global_position).normalized() * 6.0
			main.play_sfx("quiek", b.n.global_position, -4.0, 1.2)
			b.blase.text = tr(RUTSCHER.pick_random())
			b.blase.visible = true
			var bl: Label3D = b.blase
			get_tree().create_timer(2.6).timeout.connect(func():
				if is_instance_valid(bl):
					bl.visible = false)


func karte_innen() -> Array:
	var a := [[MITTE + Vector3(0, 0, 0), 40.0, Color(0.9, 0.94, 1.0)], [MITTE + SEE, SEE_R, Color(0.62, 0.84, 0.95)]]
	BOB.bauen()
	for i in range(0, BOB.linie.size(), 9):
		a.append([MITTE + BOB.linie[i], 3.0, Color(0.45, 0.7, 0.9)])
	for n in WINTER:
		a.append([MITTE + fk.get(n).ort, 3.0, Color(0.95, 0.4, 0.3)])
	a.append([MITTE + FASS, 3.0, Color(0.35, 0.4, 0.5)])
	return a


# ---------------------------------------------------------------- Prüfen

func probe() -> Array:
	var f_ := []
	BOB.bauen()
	for i in BOB.linie.size() - 1:
		if BOB.linie[i + 1].y > BOB.linie[i].y + 0.01:
			f_.append("wintertal: die Bobbahn geht bergauf bei %d" % i)
			break
	if not innen(MITTE) or fk.kullertal.innen(MITTE) or innen(fk.kullertal.M):
		f_.append("wintertal: die beiden Täler liegen ineinander")
	for a in WINTER:   # nichts steht im anderen
		for c in WINTER:
			if a < c and fk.get(a).ort.distance_to(fk.get(c).ort) < 5.0:
				f_.append("wintertal: %s steht in %s" % [a, c])
	for n in ["w_kuehl", "w_tuer", "w_bob", "w_mkopf", "w_fund_9", "w_rink"]:
		if MODELLE.netz(n).get_faces().size() < 60:
			f_.append("wintertal: Modell %s ist leer" % n)
	print("WINTERTAL Bobbahn %.0f m, %.0f m hoch" % [BOB.lang(), BOB.linie[0].y])
	return f_


func bilder() -> Array:
	return [["wintertal_tor", Vector3(0.6, 0.3, -7.4), Vector3(0, 2.4, 0), 0.42, Callable(), 0.1]]


func posen() -> void:
	super()
	main.shot_posen = main.shot_posen.filter(func(q): return not q[0] in ["kullertal_platz", "kullertal_oben"])
	main.shot_posen.append(["wintertal_platz", func():
		await fuer_bild()
		main._pose(MITTE + Vector3(3, 0.2, 31), MITTE + Vector3(-1, 0, 0), 0.02)
		await get_tree().create_timer(1.0).timeout
		print("MESS wintertal_platz Aufrufe ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Dreiecke ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))])
	main.shot_posen.append(["wintertal_nacht", func():
		await fuer_bild()
		main.day_time = 0.9
		main._pose(MITTE + Vector3(-10, 0.2, 18), MITTE + Vector3(10, 0, -10), 0.02)
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["wintertal_oben", func():
		await fuer_bild()
		var c := Camera3D.new()
		main.add_child(c)
		get_tree().create_timer(2.5).timeout.connect(c.queue_free)
		c.far = 900.0
		c.global_position = MITTE + Vector3(-40, 75, 75)
		c.look_at(MITTE + Vector3(8, 0, -30))
		c.make_current()
		await get_tree().create_timer(1.0).timeout])
