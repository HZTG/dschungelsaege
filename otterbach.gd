extends "res://tier216.gd"
## Update 216 Otterbach: ein Bach im Wald, auf dem Otter auf Stämmen surfen, und eine Rutsche aus Brettern in den Teich. Jeder darf mitrutschen.
## Mitrutschen ist eine Fahrt wie in den späten Zonen: player.gd fragt fahrt_pos(t), main.ride_done ruft fahrt_ende(). Ein Otter rutscht voraus.
## Otter, Stämme und Wasser bewegt jeder Rechner für sich, geschickt wird nur, wer rutscht (rutsch_fx).

const PLATZ := AABB(Vector3(-7.8, 0, -8.4), Vector3(15.2, 6.0, 16.8))
const RINGE := []
const TEICH := Vector3(3.6, 0, 0)
const LEITER := Vector3(-7.75, 0, 0)
const OBEN := Vector3(-5.9, 3.8, 0)
const NASS := 0.1                  # Höhe vom Wasser
const LAUF := 1.0                  # so schnell fließt der Bach
const ENDE := 7.3                  # hier verschwinden die Stämme im Felsentor
const T_HOCH := 0.3                # Anteil der Fahrt: Leiter, Rutsche, Teich
const T_UNTEN := 0.82
const SEK := 6.4
const KREIS_S := 17.0              # so lange braucht ein Otter für eine ganze Runde
const RUFE := ["Platz da!", "Juhuuu!", "Bauchlandung!", "Noch mal!", "Wer rutscht mit?"]

var staemme: Array = []            # [Node3D, Otter oder {}]
var rutscher: Array = []           # [{f, t, alt}]
var eigener := {}                  # der Otter, der vor dem Spieler rutscht
var fahrer := {}                   # Nummer -> Zeit seit Start (alle, für Platsch und Pose)
var ich_t := -1.0


func _init() -> void:
	_init_216("otterbach")
	titel = "Otter-Rutsche"
	wild = 2
	radius = 8.6


func bauen() -> void:
	node = Node3D.new()
	node.name = "OtterBach"
	main.add_child(node)
	fk.verstecken(self)
	neu("OtterRutsche")
	neu("OtterBach")
	fk.kollision(node, [
		[Vector3(1.7, 3.7, 1.7), Vector3(-5.9, 1.85, 0)], [Vector3(0.7, 1.6, 0.8), Vector3(-7.1, 0.8, 0)],
		[Vector3(2.6, 0.5, 1.2), Vector3(-3.6, 2.8, 0.4)], [Vector3(4.0, 1.7, 1.0), Vector3(3.6, 0.85, 7.7)], [Vector3(4.0, 1.7, 1.0), Vector3(3.6, 0.85, -7.7)]])
	fk.rolle(node, 0.07, 1.6, Vector3(-6.7, 0.8, -2.0), Color(0.36, 0.2, 0.11))
	fk.kiste(node, Vector3(1.7, 0.6, 0.07), Vector3(-6.7, 1.5, -2.08), Color(0.5, 0.32, 0.17))
	fk.schild(node, "OTTER-RUTSCHE", Vector3(-6.7, 1.5, -2.12), 34, Color(1, 0.9, 0.6))
	if headless:
		return
	_wasser()
	for i in 3:
		var n := Node3D.new()
		node.add_child(n)
		neu("OtterStamm", Vector3.ZERO, n)
		staemme.append([n, figur("otter", n, Vector3(0, 0.23, 0), 0.0, 1.15) if i != 1 else {}])
	for i in 2:
		rutscher.append({"f": figur("otter", node, Vector3.ZERO, 0.0, 1.15), "t": KREIS_S * 0.5 * i, "alt": 0.0})
	eigener = figur("otter", node, Vector3.ZERO, 0.0, 1.15)
	eigener.n.visible = false


## Halbe Breite vom Wasser, wie in art/tiere216.py
static func ufer(z: float) -> float:
	return 1.35 + 1.75 * maxf(0.0, 1.0 - pow(z / 3.6, 2.0))


func _wasser() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var z := -7.7
	while z < 7.65:
		var a := ufer(z)
		var b := ufer(z + 0.35)
		var p := [Vector3(-a, 0, z), Vector3(a, 0, z), Vector3(b, 0, z + 0.35), Vector3(-b, 0, z + 0.35)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(p[i].x, p[i].z) * 0.2)
			st.add_vertex(p[i])
		z += 0.35
	var w := MeshInstance3D.new()
	w.mesh = st.commit()
	w.position = Vector3(TEICH.x, NASS, 0)
	var m: ShaderMaterial = main.water_mat(0.02).duplicate()  # eigene Kopie: sonst sinkt es in der Trockenzeit unter den Boden (klima.gd)
	m.set_shader_parameter("pegel", 0.0)
	w.material_override = m
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.visibility_range_end = 120.0
	node.add_child(w)


## Mitte der Rinne, u von 0 bis 1 (dieselbe Kurve wie im Modell)
static func bahn(u: float) -> Vector3:
	return Vector3(-5.2 + 7.6 * u, 3.9 - 3.45 * pow(u, 1.15) + 0.32 * sin(u * 3.0 * PI) * (1.0 - u), 0.55 * sin(u * TAU))


## Der ganze Weg von t = 0 (Fuß der Leiter) bis 1 (Mitte vom Teich)
static func weg_pos(t: float) -> Vector3:
	if t < T_HOCH:
		var h := t / T_HOCH
		return Vector3(lerpf(LEITER.x, -6.75, h), h * 3.8, 0) if h < 0.8 else Vector3(-7.75 + 0.8, 3.04, 0).lerp(OBEN, (h - 0.8) / 0.2)
	if t < T_UNTEN:
		var u := (t - T_HOCH) / (T_UNTEN - T_HOCH)
		return OBEN.lerp(bahn(0.06), u / 0.1) if u < 0.1 else bahn(0.06 + 0.94 * pow((u - 0.1) / 0.9, 1.35))
	var k := (t - T_UNTEN) / (1.0 - T_UNTEN)
	var e := bahn(1.0)
	return Vector3(lerpf(e.x, TEICH.x - 0.1, 1.0 - (1.0 - k) * (1.0 - k)), lerpf(e.y, NASS - 0.1, minf(1.0, k * 3.0)) + sin(minf(1.0, k * 2.0) * PI) * 0.35, 0)


func fahrt_pos(t: float) -> Vector3:
	return wo(weg_pos(t))


# ---------------------------------------------------------------- Mitrutschen

@rpc("any_peer", "call_local", "reliable")
func req_rutsch() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and offen() and node.visible and spieler_nah(s, 11.0) and not (fahrer.has(s) and float(fahrer[s]) < SEK):
		main._stat(s, "otterrutsche", 1)
		rutsch_fx.rpc(s)


@rpc("authority", "call_local", "reliable")
func rutsch_fx(s: int) -> void:
	fahrer[s] = 0.0
	if not headless:
		pose_an(s, SEK, func(p: Node3D, t: float):
			var u := t / SEK
			if u < T_HOCH * 0.8:  # klettert
				p.arm_l.rotation = Vector3(2.5 + sin(t * 11.0) * 0.4, 0, 0)
				p.arm_r.rotation = Vector3(2.5 - sin(t * 11.0) * 0.4, 0, 0)
				p.leg_l.rotation.x = 0.4 - sin(t * 11.0) * 0.4
				p.leg_r.rotation.x = 0.4 + sin(t * 11.0) * 0.4
			elif u > T_HOCH:  # sitzt und reißt die Arme hoch
				p.arm_l.rotation = Vector3(2.7 + sin(t * 15.0) * 0.2, 0, 0.35)
				p.arm_r.rotation = Vector3(2.7 - sin(t * 15.0) * 0.2, 0, -0.35)
				p.leg_l.rotation.x = 1.35
				p.leg_r.rotation.x = 1.35
				p.model.position.y -= 0.45
				p.model.rotation.x = 0.25)
	if s != ich_id() or main.local_player == null:
		return
	var lp = main.local_player
	lp.riding = false
	main._ride_start("otter", fahrt_pos(0.0), fahrt_pos(0.0), SEK, 0.0)
	ich_t = 0.0
	var v := node.global_basis.x
	lp.yaw = atan2(-v.x, -v.z)
	ton("kicher", wo(LEITER), -4.0, 1.5)


## main.ride_done: nass, aber glücklich
func fahrt_ende() -> void:
	ich_t = -1.0
	main.local_player.global_position = wo(TEICH + Vector3(-0.1, 0.1, 0))
	main.local_player.velocity = Vector3(0, 3.0, 0)
	if not eigener.is_empty():
		eigener.n.visible = false


func _platsch(p: Vector3, laut := 0.0) -> void:
	ton("platsch", p, laut, randf_range(0.95, 1.2))
	main.chips(p + Vector3(0, 0.3, 0), Color(0.78, 0.93, 1.0), 22)
	main.chips(p + Vector3(0, 0.7, 0), Color(1, 1, 1), 10)


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if not ort_da():
		return
	for s in fahrer.keys():
		var alt: float = fahrer[s]
		fahrer[s] = alt + delta
		if not headless and alt < SEK * (T_UNTEN + 0.02) and fahrer[s] >= SEK * (T_UNTEN + 0.02) and hier(60.0):
			_platsch(wo(TEICH + Vector3(-0.8, NASS, 0)), 2.0)
			ton("huiii", wo(TEICH), -6.0, 1.2)
		if float(fahrer[s]) > SEK + 1.0:
			fahrer.erase(s)
	if headless or not hier(60.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	for i in staemme.size():  # Stämme treiben durch, der Otter hält das Gleichgewicht
		var n: Node3D = staemme[i][0]
		var z := fposmod(t * LAUF + i * (ENDE * 2.0 + 1.0) / staemme.size(), ENDE * 2.0 + 1.0) - ENDE - 0.5
		n.position = Vector3(TEICH.x + 0.55 + 1.0 * maxf(0.0, 1.0 - pow(z / 3.6, 2.0)) + sin(z * 0.8 + i) * 0.25, NASS + 0.06 + sin(t * 2.1 + i) * 0.03, z)
		n.rotation = Vector3(0, sin(t * 0.7 + i * 2.0) * 0.25, sin(t * 1.9 + i) * 0.05)
		n.visible = absf(z) < ENDE
		if not staemme[i][1].is_empty():
			staemme[i][1].n.rotation.y = -PI / 2 if i == 0 else PI / 2
			bewegen(staemme[i][1], delta, 0.0, "surf")
	for r in rutscher:
		_runde(r, delta)
	if ich_t >= 0.0:
		ich_t += delta
		var u := clampf(ich_t / SEK + 0.075, 0.0, 1.0)
		eigener.n.visible = true
		var p0: Vector3 = eigener.n.position
		eigener.n.position = weg_pos(u)
		_auf_bahn(eigener, p0, u, delta)


## Ein Otter: Leiter hoch, runterrutschen, platsch, ans Ufer schwimmen und zurücklaufen
func _runde(r: Dictionary, delta: float) -> void:
	r.t = fposmod(float(r.t) + delta, KREIS_S)
	var f: Dictionary = r.f
	var u: float = r.t / 7.5
	var p0: Vector3 = f.n.position
	if u < 1.0:
		if not fahrer.is_empty() and u < 0.02:  # Gäste zuerst
			r.t = 0.0
		f.n.position = weg_pos(u)
		if float(r.alt) < T_UNTEN + 0.02 and u >= T_UNTEN + 0.02:
			_platsch(wo(TEICH + Vector3(-0.8, NASS, 0)), -6.0)
			if randf() < 0.5:
				sagt(f, 1.2, RUFE.pick_random(), 1.8)
		_auf_bahn(f, p0, u, delta)
	else:  # im Bogen um den Turm herum zurück zur Leiter
		var w := (float(r.t) - 7.5) / (KREIS_S - 7.5)
		var c := [weg_pos(1.0), Vector3(2.2, 0, 4.4), Vector3(-1.5, 0, 3.4), Vector3(-7.6, 0, 2.6), LEITER]
		var x := w * 4.0
		var i := mini(3, int(x))
		var ziel: Vector3 = (c[i] as Vector3).lerp(c[i + 1], x - i)
		ziel.y = NASS - 0.25 if Vector2(ziel.x - TEICH.x, 0).length() < ufer(ziel.z) else 0.0
		f.n.position = ziel
		dreht(f, node.global_basis * (ziel - p0), delta)
		bewegen(f, delta, p0.distance_to(ziel) / maxf(delta, 0.001), "liegt" if ziel.y < 0.0 else "")
	r.alt = u


func _auf_bahn(f: Dictionary, p0: Vector3, u: float, delta: float) -> void:
	var d: Vector3 = f.n.position - p0
	if u < T_HOCH * 0.8:
		f.n.rotation.y = -PI / 2
		bewegen(f, delta, 2.0, "jubel")
		return
	dreht(f, node.global_basis * Vector3(maxf(d.x, 0.001), 0, d.z), delta, 12.0)
	bewegen(f, delta, 0.0, "liegt" if u > T_HOCH else "")


func target(_p: Vector3) -> Array:
	if node == null or not node.visible or main.ride_kind != "" or not hier(14.0):
		return []
	return ["rutsche"] if fk.schaut(wo(LEITER + Vector3(0.3, 1.2, 0)), 4.6, 0.7) else []


func prompt(_t: Array) -> String:
	return "[E] Mit den Ottern rutschen"


func use(_t: Array) -> void:
	req_rutsch.rpc_id(1)


## Der Bach ist breit: Passt er nicht direkt an den Weg, geht die Suche einmal rund um die Zone, so nah am Weg wie möglich
func suche(z: int, r: float) -> Dictionary:
	var best := super(z, r)
	if not best.is_empty():
		return best
	var meiden := _meide(z)
	var note := INF
	for ring in 9:
		var q: float = lerpf(main.ZR[z - 1], main.ZR[z], 0.26 + ring * 0.06)
		for k in main.TRAILS:
			var weg: Vector3 = main._at_q(main.trail_angle(k, q), q)
			for w in range(-16, 17):
				var p: Vector3 = main._at_q(main.trail_angle(k, q) + w * 0.02, q)
				var m := p.distance_to(weg)
				if m < r + 3.0 or m > r + 22.0 or m > note or not _platz_frei(p, r, z, meiden):
					continue
				var n: int = main._trees_near(p, r + 2.0).size()
				if m + n * 0.4 < note:
					note = m + n * 0.4
					best = {"p": p, "ry": atan2(p.x - weg.x, p.z - weg.z), "baeume": n}
	return best


func selbsttest() -> Array:
	var f := []
	var alt := weg_pos(0.0)
	for i in range(1, 201):
		var p := weg_pos(i / 200.0)
		if p.distance_to(alt) > 0.55:
			f.append("otterbach: Sprung in der Fahrt bei %.2f (%s nach %s)" % [i / 200.0, alt, p])
			break
		alt = p
	for z in [2, 3]:
		if suche(z, radius).is_empty():
			f.append("otterbach: kein Platz in Zone %d" % z)
	return f


func innen_check() -> Array:
	return fk.innen(node)


func posen() -> void:
	main.shot_posen.append(["otterbach", func():
		main.day_time = 0.45
		main._pose(wo(Vector3(3.0, 0.3, -11.5)), wo(Vector3(-1.5, 0.3, 0)), -0.02)
		await get_tree().create_timer(3.0).timeout])
	main.shot_posen.append(["otterbach_surf", func():
		main._pose(wo(Vector3(8.4, 0.3, 3.0)), wo(Vector3(3.6, 0.3, 0)), -0.12)
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["otterbach_rutsche", func():
		main._pose(wo(Vector3(-1.0, 0.3, -7.0)), wo(Vector3(-1.5, 0.3, 0)), 0.1)
		rutscher[0].t = 3.4
		rutscher[1].t = 5.0
		await get_tree().create_timer(0.9).timeout])
	main.shot_posen.append(["otterbach_fahrt", func():
		main._pose(wo(LEITER), wo(Vector3(0, 0.3, 0)), 0.0)
		bildkamera(wo(Vector3(-2.0, 4.6, -8.5)), wo(Vector3(-2.5, 1.6, 0)))
		rutsch_fx(ich_id())
		await get_tree().create_timer(3.3).timeout])
	main.shot_posen.append(["otterbach_platsch", func(): await get_tree().create_timer(1.6).timeout])
	main.shot_posen.append(["otterbach_ende", func(): bildkamera(Vector3.ZERO, Vector3.ZERO, true)])
