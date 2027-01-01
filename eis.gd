extends "res://spassort.gd"
## Runde 217: Eis und Spuren. Auf dem See im Wintertal und auf dem Angelteich, der im Camp-Winter zufriert, rutscht man: schnell los, kurz aus.
## An den Füßen wachsen Kufen, ein Sprung wird eine Pirouette. Dazu Fußspuren im Schnee und Kratzer im Eis (ein einziges Netz, nur im Winter da).

const TEICH_R := 4.3
const SPUREN := 90
const SCHRITT := 0.62
const NOTEN := ["Note 5! Aber nur, weil du mir leidtust.", "Note 1! Mein Fischstäbchen ist vor Schreck aufgetaut!", "Note 3. Der Po war beteiligt.", "Note 2. Von hinten sah es gut aus.", "Note 4. Meine Oma dreht schneller. Sie ist eine Tiefkühltruhe.", "Note 1 mit Stern! Bitte nie wieder!"]

var winter := false            # liegt im Camp Schnee?
var platte: Node3D
var spuren: MultiMeshInstance3D
var spur_i := 0
var letzter := {}              # Spieler -> [Ort, linker Fuß]
var laeufer := {}              # Spieler -> {kufen, dreh, w}
var takt := 0.0


func _ready() -> void:
	process_priority = 7   # nach player.gd, sonst hält die Haltung nicht


func _im_tal(p: Vector3) -> bool:
	return p.x < -3500.0 and fk.wintertal.innen(p)


## Steht dieser Punkt auf Eis?
func auf_eis(p: Vector3) -> bool:
	if p.x < -3500.0:
		return _im_tal(p) and p.y < 2.5 and main._flat(p).distance_to(fk.wintertal.MITTE + fk.wintertal.SEE) < fk.wintertal.SEE_R
	return winter and p.y < 2.2 and main._flat(p).distance_to(main._flat(main.station_pos.teich)) < TEICH_R


## Welcher Schritt-Klang? "" = der übliche
func boden(p: Vector3) -> String:
	if auf_eis(p):
		return "eis"
	return "schnee" if _im_tal(p) or winter and p.x > -3500.0 and p.y < 0.4 and main.cave_of(p) < 0 and main._dist_c(main._flat(p)) < 150.0 else ""


func teich_zu() -> bool:
	return winter and platte != null


## Wo das Loch im Teich ist
func loch() -> Vector3:
	return main.station_nodes.teich.global_transform * Vector3(0.5, 0.14, 0.85)


## player.gd: so träge läuft es sich auf dem Eis (gilt auch am Handy)
static func gleiten(alt: Vector2, soll: Vector2, delta: float) -> Vector2:
	return alt.move_toward(soll * 1.25, (26.0 if soll.length() > 0.5 else 12.0) * delta)  # Update 222 (Adrian: "rutscht man richtig doof"): sofort lenken, nach gut einer Sekunde stehen


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		winter = fk.campjahr.jahreszeit() == 3 and not main.baustellen.zu("teich")
		_teich()
	if headless:
		return
	var lp: Vector3 = main.local_player.global_position
	var weiss_: bool = boden(lp) != ""
	if weiss_ != (spuren != null):
		if weiss_:
			_spuren_an()
		else:
			spuren.queue_free()
			spuren = null
	for p in main.players_node.get_children():
		if p.global_position.distance_to(lp) < 45.0:
			_laeufer(p, delta)
			if spuren:
				_spur(p)


# ---------------------------------------------------------------- Teich im Camp

func _teich() -> void:
	if winter == (platte != null) or not main.station_nodes.has("teich"):
		return
	if platte:
		platte.queue_free()
		platte = null
		return
	platte = Node3D.new()
	platte.name = "TeichEis"
	main.station_nodes.teich.add_child(platte)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var form := ConvexPolygonShape3D.new()
	var pkt := PackedVector3Array()
	for i in 14:   # flacher Rand, sonst bleibt man an der Kante hängen
		var w := i * TAU / 14.0
		pkt.append(Vector3(cos(w), 0, sin(w)) * 4.6 + Vector3(0, -0.1, 0))
		pkt.append(Vector3(cos(w), 0, sin(w)) * 4.0 + Vector3(0, 0.16, 0))
	form.points = pkt
	cs.shape = form
	sb.add_child(cs)
	platte.add_child(sb)
	if headless:
		return
	var B: GDScript = fk.wintertal.MODELLE.B
	var b = B.new(4)
	var loch_ := Vector3(0.5, 0.16, 0.85)
	for i in 20:
		for r in [[0.55, 2.2], [2.2, 4.25]]:
			var e := []
			for q in [[i, r[0]], [i, r[1]], [i + 1, r[1]], [i + 1, r[0]]]:
				var w: float = q[0] * TAU / 20.0
				var aussen := Vector3(cos(w), 0, sin(w)) * 4.25
				var innen := Vector3(cos(w), 0, sin(w)) * 0.5 + Vector3(loch_.x, 0, loch_.z)
				e.append(innen.lerp(aussen, (q[1] - 0.55) / 3.7) + Vector3(0, 0.16, 0))
			b.viereck(e[0], e[1], e[2], e[3], B.f(["bfe4f4", "a9d8ee", "cdebf7"][(i + int(r[0])) % 3]), Vector3(0, -5, 0))
	for k in 9:   # Kratzer von letzter Woche
		b.kiste(Vector3(-2.4 + 0.55 * k, 0.165, -1.6 + 0.9 * sin(k * 2.1)), Vector3(1.2, 0.01, 0.04), B.f("f4fbff"), Vector3(0, k * 0.8, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh("teicheis")
	mi.material_override = main.zonen.blick_stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 90.0
	platte.add_child(mi)
	fk.wintertal.stueck("w_loch", loch_ - Vector3(0, 0.03, 0), platte, 0.8)


# ---------------------------------------------------------------- Kufen und Pirouetten

func _laeufer(p: Node3D, delta: float) -> void:
	var id: int = p.peer_id
	var an: bool = auf_eis(p.global_position) and not p.riding
	if not an:
		if laeufer.has(id):
			for k in laeufer[id].kufen:
				if is_instance_valid(k):
					k.queue_free()
			laeufer.erase(id)
		return
	if not laeufer.has(id):
		laeufer[id] = {"kufen": [], "dreh": 0.0, "w": 0.0, "ort": p.global_position, "v": 0.0, "h": p.global_position.y}
		for bein in [p.leg_l, p.leg_r]:
			var k: Node3D = fk.kiste(bein, Vector3(0.05, 0.07, 0.5), Vector3(0, -0.53, -0.05), Color(0.8, 0.88, 0.94))
			k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			laeufer[id].kufen.append(k)
	var l: Dictionary = laeufer[id]
	var weg_: Vector3 = p.global_position - l.ort
	l.ort = p.global_position
	l.v = lerpf(l.v, minf(Vector2(weg_.x, weg_.z).length() / maxf(delta, 0.001), 16.0), minf(1.0, delta * 8.0))
	var luft: bool = p.global_position.y > (0.4 if _im_tal(p.global_position) else 0.55)
	if luft or l.dreh > 0.0:
		l.dreh += 15.0 * delta
		if not luft and fmod(l.dreh, TAU) < 15.0 * delta:
			var runden := int(l.dreh / TAU)
			l.dreh = 0.0
			main.chips(p.global_position + Vector3(0, 0.1, 0), Color(0.85, 0.95, 1.0), 12)
			main.play_sfx("ritsch", p.global_position, -10.0, 1.5)
			if p == main.local_player and runden > 0 and randf() < 0.45:
				main.float_text(p.global_position + Vector3(0, 2.6, 0), tr(NOTEN.pick_random()), Color(0.8, 0.95, 1.0), 44)
		p.model.rotation.y += l.dreh
		p.arm_l.rotation = Vector3(0, 0, -1.5)
		p.arm_r.rotation = Vector3(0, 0, 1.5)
		return
	if l.v < 0.6 or p.chopping:
		return
	l.w += delta * (1.6 + l.v * 0.45)
	var s := sin(l.w)
	p.leg_l.rotation = Vector3(-0.5 * maxf(0.0, s), 0, -0.28 * maxf(0.0, s))
	p.leg_r.rotation = Vector3(-0.5 * maxf(0.0, -s), 0, 0.28 * maxf(0.0, -s))
	p.arm_l.rotation = Vector3(-0.5 - 0.5 * s, 0, -0.35)
	p.arm_r.rotation = Vector3(-0.5 + 0.5 * s, 0, 0.35)


# ---------------------------------------------------------------- Spuren

func _spuren_an() -> void:
	letzter = {}
	spur_i = 0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		for v in [Vector3.ZERO, Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0)), Vector3(cos((i + 1) * TAU / 8.0), 0, sin((i + 1) * TAU / 8.0))]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = SPUREN
	for i in SPUREN:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
	spuren = MultiMeshInstance3D.new()
	spuren.multimesh = mm
	spuren.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spuren.custom_aabb = AABB(Vector3(-200, -60, -200), Vector3(400, 80, 400))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.55, 0.78, 0.6)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	spuren.material_override = m
	main.add_child(spuren)
	spuren.global_position = main._flat(main.local_player.global_position)


func _spur(p: Node3D) -> void:
	var o: Vector3 = p.global_position
	var alt: Array = letzter.get(p.peer_id, [o, false])
	var v: Vector3 = main._flat(o - alt[0])
	if v.length() < SCHRITT and letzter.has(p.peer_id):
		return
	letzter[p.peer_id] = [o, not alt[1]]
	var b := boden(o)
	var eis := b == "eis"
	if b == "" or v.length() < 0.1 or v.length() > 3.0 or o.y > (0.3 if not eis else 0.4) or not eis and not _im_tal(o) and fk.campjahr.LP.auf_strasse(main._flat(o)):
		return
	var quer := v.normalized().cross(Vector3.UP) * (0.16 if alt[1] else -0.16)
	var gr := Vector3(0.018, 1, v.length() * 0.55) if eis else Vector3(0.1, 1, 0.19)
	var wo_ := o - v * (0.5 if eis else 0.0) + quer
	wo_.y = o.y + 0.03 + 0.001 * (spur_i % 7)
	spuren.multimesh.set_instance_transform(spur_i, Transform3D(Basis(Vector3.UP, atan2(v.x, v.z)) * Basis.from_scale(gr), wo_ - spuren.global_position))
	spur_i = (spur_i + 1) % SPUREN


func selbsttest() -> Array:
	var f := []
	var v := Vector2.ZERO
	for i in 60:
		v = gleiten(v, Vector2(10.5, 0), 1.0 / 60.0)
	if absf(v.x - 13.125) > 0.01:
		f.append("eis: nach einer Sekunde %.1f m/s" % v.x)
	for i in 35:
		v = gleiten(v, Vector2(-10.5, 0), 1.0 / 60.0)
	if v.x > 0.0:
		f.append("eis: dreht zu träge um")
	v = Vector2(13.125, 0)
	for i in 30:
		v = gleiten(v, Vector2.ZERO, 1.0 / 60.0)
	if v.x < 3.0:
		f.append("eis: hört zu früh auf zu rutschen")
	for i in 45:
		v = gleiten(v, Vector2.ZERO, 1.0 / 60.0)
	if v.x > 0.0:
		f.append("eis: rutscht zu lange weiter")
	var war := winter
	winter = true
	_teich()
	if not auf_eis(main.station_pos.teich) or not teich_zu() or auf_eis(main.station_pos.teich + Vector3(6, 0, 0)):
		f.append("eis: der Teich friert nicht zu")
	winter = false
	_teich()
	if auf_eis(main.station_pos.teich) or teich_zu():
		f.append("eis: der Teich taut nicht auf")
	winter = war
	_teich()
	var see: Vector3 = fk.wintertal.MITTE + fk.wintertal.SEE
	if not auf_eis(see) or boden(see + Vector3(0, 0, fk.wintertal.SEE_R + 2.0)) != "schnee":
		f.append("eis: See im Wintertal")
	return f


func posen() -> void:
	main.shot_posen.append(["winter_teich", func():
		main.day_time = 0.42
		await _winter_bild()
		main._pose(main.station_pos.teich + Vector3(1.5, 0.3, 1.0), main.station_pos.teich + Vector3(-4, 0, -2), 0.0)
		main.local_player.global_position = main.station_pos.teich + Vector3(1.5, 0.3, 1.0)
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["winter_camp", func():
		await _winter_bild()
		main._pose(main.SPAWN + Vector3(0, 0.3, 6), main.FIRE_POS, 0.0)
		await get_tree().create_timer(1.0).timeout])


func _winter_bild() -> void:
	main.draussen.klima.force = "trocken"
	main.prog["klima"] = {"tage": 10}
	await get_tree().create_timer(1.5).timeout
