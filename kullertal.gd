extends "res://fernort.gd"
## Runde 215: das Kullertal. In Zone 1 steht am Waldweg ein großes Fass im Hügel. Man klettert hinein, kullert los und landet auf dem Festplatz am
## Kullerberg: Seifenkisten-Rennen, Limbo, Stille Post, Malen mit Sägemehl und das Kuh-Kostüm. Das Tal liegt weit weg vom Wald (wie die Winterinsel) und
## wird nur gebaut, solange man dort ist. Dort zeichnet das Handy keinen Wald, das hält es kühl.
## Spiele: talspiel.gd. Strecke: kistenbahn.gd. Daten: prog.fern.kullertal {e: entdeckt}, prog.kuller {siehe seifenkiste.gd, limbo.gd ...}

const PLATZ := AABB(Vector3(-4.0, 0, -4.4), Vector3(8.0, 5.0, 8.2))
const M := Vector3(-4200, 0, 1200)
const BAHN := preload("res://kistenbahn.gd")
const RAND := 41.0             # so weit läuft man vom Platz weg
const FASS := Vector3(0, 0, 37)
const ANKUNFT := Vector3(0, 0.2, 30)
const SPIELE := ["limbo", "stillepost", "saegemalen", "kostuem", "seifenkiste"]
const HALLO := ["Rein ins Fass! Es kullert von allein.", "Unten im Tal ist immer Sonntag.", "Bitte nicht im Fass schlafen. Es fährt trotzdem.", "Letzte Woche kam eine Kuh heraus. Mit vier Schuhen!"]

var tal: Node3D
var affe := {}
var fahnen: Array = []
var wolken: Node3D
var spruch_t := 8.0
var fern_alt := 0.0


func _init() -> void:
	glb = "res://models/kuller216.glb"
	_fern("kullertal", 1, 4.6, "Das Kullertal", "Lumi: Hörst du das Poltern? Da vorne steckt ein riesiges Fass im Hügel, und unten lacht jemand!")
	eigen_bild = "sz_kullertal"


## Zone 1 ist eng: passt es dort nirgends, steht das Fass in Zone 2
func suche(z: int, r: float) -> Dictionary:
	var o := super(z, r)
	return o if not o.is_empty() else super(z + 1, r)


# ---------------------------------------------------------------- Eingang im Wald

func aufbau() -> void:
	fern("KuTor")
	fern("KuFass", Vector3(2.9, 0.55, -3.0)).rotation.y = 0.6
	fk.schild(drin, tr("KULLERTAL"), Vector3(0, 3.95, -2.94), 150, Color(0.24, 0.13, 0.05))
	for a in [[2.4, Vector3(0, 0, 1.6)], [1.9, Vector3(-1.9, 0, 0.0)], [1.9, Vector3(1.9, 0, 0.0)]]:
		saeule(a[0], 3.4, a[1])
	affe = FIG.bauen(main, drin, "affe", Vector3(-2.6, 0, -3.6), 0.4)


func bild(delta: float) -> void:
	affe.arm_r.rotation.x = 2.4 + 0.5 * sin(uhr * 6.0) if fmod(uhr, 9.0) < 2.5 else 0.2
	affe.k.position.y = 0.06 * absf(sin(uhr * 4.0))
	spruch_t -= delta
	if spruch_t <= 0.0 and ich_hier().length() < 11.0:
		spruch_t = randf_range(12.0, 20.0)
		sagen(tr(HALLO.pick_random()), Vector3(-2.6, 2.1, -3.6), 4.5)


func target(_p: Vector3) -> Array:
	var lp = main.local_player
	if tal and lp and lp.global_position.distance_to(M + FASS) < 6.0:
		return ["heim"] if fk.schaut(M + FASS + Vector3(0, 1.6, -1.6), 5.4, 0.7) else []
	return ["fass"] if drin and fk.schaut(wo(Vector3(0, 1.6, -2.4)), 5.0, 0.75) else []


func prompt(t: Array) -> String:
	return "[E] Einsteigen und ins Kullertal kullern" if t[0] == "fass" else "[E] Einsteigen und heim in den Wald kullern"


func use(t: Array) -> void:
	if t[0] == "fass":
		will()
	elif t[0] == "heim":
		heim()


func tat(s: int, _i: int) -> void:
	rein.rpc_id(s)


@rpc("authority", "call_local", "reliable")
func rein() -> void:
	main.play_sfx("ratter", null, -2.0)
	main.play_sfx("huiii", null, -4.0)
	main._fade(func():
		_errichten()
		main.teleport_to(M + ANKUNFT + Vector3(randf_range(-2.5, 2.5), 0, 0))
		main.local_player.yaw = 0.0
		main.play_sfx("plumps", null, 0.0)
		main.show_banner("KULLERTAL", "Rennen, Limbo, Malen und noch mehr Quatsch"))


func heim() -> void:
	fk.feld.lass(fk.feld.wer)
	main.play_sfx("ratter", null, -2.0)
	main._fade(func():
		main.teleport_to(wo(Vector3(0, 0, -5.6)) if node.visible else main.SPAWN)
		main.play_sfx("plumps", null, 0.0))


# ---------------------------------------------------------------- Das Tal

## Runde 217: das Wintertal (wintertal.gd) ist auch so ein Tal und füllt diese vier anders aus
func mitte() -> Vector3:
	return M


func spiele() -> Array:
	return SPIELE


## Hält Wände, wo man nicht hindurchlaufen soll, und bereitet Strecken vor
func _fest() -> void:
	BAHN.bauen()
	fk.kollision(tal, [[Vector3(5.0, 4.4, 3.2), FASS + Vector3(0, 2.2, 0.9)]])


## Wer gerade fährt, darf über den Rand vom Platz
func frei_weit() -> bool:
	return fk.feld.wer == fk.seifenkiste


func innen(p: Vector3) -> bool:
	return p.x < -3500.0 and absf(p.z - mitte().z) < 800.0


func beschaeftigt(s: int, ausser: Node = null) -> bool:
	return spiele().any(func(n): return fk.get(n) != ausser and fk.get(n).phase != "" and s in fk.get(n).spieler)


func stueck(name_: String, pos: Vector3, eltern: Node3D, gr := 1.0, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, name_)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.rotation.y = ry
	mi.scale = Vector3.ONE * gr
	if mi.mesh.get_aabb().size.length() * gr < 1.7:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 90.0
	eltern.add_child(mi)
	return mi


func _process(delta: float) -> void:
	super(delta)
	var lp = main.local_player if main else null
	if lp == null or not is_instance_valid(lp) or not main.in_game:
		return
	var hier := innen(lp.global_position)
	if hier and tal == null:
		_errichten()
		if lp.global_position.y < 0.0:   # hier gespeichert und wieder eingestiegen
			lp.global_position = mitte() + ANKUNFT
	elif not hier and tal:
		if fk.feld.wer and spiele().any(func(n): return fk.get(n) == fk.feld.wer):
			fk.feld.lass(fk.feld.wer)
		_abreissen()
	if tal == null:
		return
	if not frei_weit():   # der Platz hat einen Rand
		var ab_ := Vector2(lp.global_position.x - mitte().x, lp.global_position.z - mitte().z)
		if ab_.length() > RAND:
			ab_ = ab_.limit_length(RAND)
			lp.global_position.x = mitte().x + ab_.x
			lp.global_position.z = mitte().z + ab_.y
	if headless:
		return
	leben(delta)


func leben(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in fahnen.size():
		fahnen[i].rotation.y = 0.35 * sin(t * 2.2 + i)
	wolken.rotation.y = t * 0.004


func _abreissen() -> void:
	for n in spiele():
		fk.get(n).node = null
	tal.queue_free()
	tal = null
	fahnen = []
	if fern_alt > 0.0 and is_instance_valid(main.local_player) and main.local_player.cam:
		main.local_player.cam.far = fern_alt


func _errichten() -> void:
	if tal:
		return
	tal = Node3D.new()
	tal.name = "Tal" + art
	main.add_child(tal)
	tal.global_position = mitte()
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(RAND * 2.4, 2.0, RAND * 2.4)
	cs.shape = b
	cs.position = Vector3(0, -1.0, 0)
	sb.add_child(cs)
	tal.add_child(sb)
	_fest()
	if not headless:
		fern_alt = main.local_player.cam.far
		main.local_player.cam.far = maxf(fern_alt, 420.0)
		_landschaft()
	for n in spiele():
		var s: Node = fk.get(n)
		s.node = Node3D.new()
		s.node.name = "Tal" + n
		tal.add_child(s.node)
		s.node.position = s.ort
		s.node.rotation.y = s.ort_ry
		s.aufbau()


static func f(c: String) -> Color:
	return Color(c).srgb_to_linear()


## Berg aus einem Gitter: nahe an der Straße liegt er unter ihr, sonst wellig. Farbe je Dreieck, ein Material
func _landschaft() -> void:
	const FELD := 6.0
	const N := Vector2i(50, 88)
	var ab_ := Vector2(-150, -462)
	var punkte := []
	for i in range(0, BAHN.linie.size(), 5):
		punkte.append(BAHN.linie[i])
	for i in range(0, BAHN.ab_linie.size(), 5):
		punkte.append(BAHN.ab_linie[i])
	var hoch := PackedFloat32Array()
	var nah := PackedFloat32Array()
	for j in N.y:
		for i in N.x:
			var p := ab_ + Vector2(i, j) * FELD
			var best := 1e9
			var y := 0.0
			var sg := 0.0
			var sw := 0.0
			for q in punkte:
				var w := p.distance_squared_to(Vector2(q.x, q.z))
				var g := 1.0 / (w * w + 400.0)
				sg += g
				sw += g * q.y
				if w < best:
					best = w
					y = q.y
			best = sqrt(best)
			var h := sw / sg - 1.6 + 7.0 * smoothstep(14.0, 55.0, best) * (0.4 + sin(p.x * 0.07) * cos(p.y * 0.05)) + 1.3 * sin(p.x * 0.31 + p.y * 0.17) * smoothstep(10.0, 22.0, best)
			h = lerpf(y - 1.3, h, smoothstep(6.5, 16.0, best))
			var platz := Vector2(p.x, p.y).length()
			if platz < 78.0:   # der Festplatz ist flach, drumherum ein kleiner Wall
				h = lerpf(-0.05, maxf(h, 4.0 + 3.0 * sin(p.x * 0.2)), smoothstep(47.0, 78.0, platz)) if best > 9.0 or platz < 40.0 else minf(h, y - 0.7)
			hoch.append(h)
			nah.append(best)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gras := [f("7fb648"), f("73a83f"), f("8cc152"), f("699c3b")]
	var fels := [f("a3917a"), f("93826d")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for j in N.y - 1:
		for i in N.x - 1:
			var k := j * N.x + i
			var v := []
			for e in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var m: int = k + e[0] + e[1] * N.x
				v.append(Vector3(ab_.x + (i + e[0]) * FELD, hoch[m] + 1.0, ab_.y + (j + e[1]) * FELD))
			for t in [[0, 1, 2], [0, 2, 3]]:
				var n := Plane(v[t[0]], v[t[1]], v[t[2]]).normal
				var c: Color = fels[rng.randi() % 2] if n.y < 0.72 else gras[rng.randi() % 4]
				for z in t:
					st.set_color(c)
					st.set_normal(n)
					st.add_vertex(v[z])
	var mi := _netz(st.commit(), Vector3(0, -1.0, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_strasse(false)
	_strasse(true)
	# Platz aus festgetretener Erde mit Sägemehl
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		for ring in [[0.0, 15.0, f("d9b27a")], [15.0, 15.8, f("b98d58")]]:
			var r := func(w: int, rr: float) -> Vector3: return Vector3(cos(w * TAU / 28.0), 0, sin(w * TAU / 28.0)) * rr * (1.0 + 0.04 * sin((w % 28) * 2.3)) + Vector3(0, 1.0, 0)
			for e in [r.call(i, ring[0]), r.call(i, ring[1]), r.call(i + 1, ring[1]), r.call(i, ring[0]), r.call(i + 1, ring[1]), r.call(i + 1, ring[0])]:
				st.set_color((ring[2] as Color) * (0.95 + 0.05 * (i % 3)))
				st.set_normal(Vector3.UP)
				st.add_vertex(e)
	_netz(st.commit(), Vector3(0, -0.96, 10))
	# Zaun, Bäume, Tribünen, Fass
	for i in 62:
		var w := i * TAU / 62.0
		var p := Vector3(cos(w), 0, sin(w)) * (RAND + 0.8)
		if p.distance_to(FASS) < 6.0 or _an_der_bahn(p) < 7.0:
			continue
		stueck("KuZaun", p, tal, 1.05, PI * 0.5 - w)
	stueck("KuTor", FASS + Vector3(0, 0, 1.4), tal)
	fk.schild(tal, tr("HEIM IN DEN WALD"), FASS + Vector3(0, 3.95, -1.52), 100, Color(0.24, 0.13, 0.05))
	var baeume := []
	for v in 900:
		if baeume.size() >= 150:
			break
		var p := Vector3(rng.randf_range(-140, 140), 0, rng.randf_range(-440, 58))
		if Vector2(p.x, p.z).length() < RAND + 5.0 or _an_der_bahn(p) < 9.5 or baeume.any(func(b): return Vector2(b.x - p.x, b.z - p.z).length() < 6.0):
			continue
		var i := (p.x - ab_.x) / FELD
		var j := (p.z - ab_.y) / FELD
		if int(i) < 0 or int(j) < 0 or int(i) > N.x - 2 or int(j) > N.y - 2:
			continue
		var k := int(j) * N.x + int(i)
		p.y = minf(minf(hoch[k], hoch[k + 1]), minf(hoch[k + N.x], hoch[k + N.x + 1]))
		baeume.append(p)
	for art_ in ["KuBaum", "KuTanne"]:
		var l := baeume.filter(func(b): return (b.y > 34.0) == (art_ == "KuTanne"))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = main.glb_mesh(glb, art_)
		mm.instance_count = l.size()
		for i in l.size():
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * (1.1 + 0.5 * absf(sin(i * 3.3)))), l[i]))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = main.zonen.blick_stoff
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tal.add_child(mmi)
	# Wolken unter dem Rand der Welt
	wolken = Node3D.new()
	tal.add_child(wolken)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(1, 1, 1)
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var km := SphereMesh.new()
	km.radius = 1.0
	km.height = 1.0
	km.radial_segments = 8
	km.rings = 4
	var wmm := MultiMesh.new()
	wmm.transform_format = MultiMesh.TRANSFORM_3D
	wmm.mesh = km
	wmm.instance_count = 60
	for i in 60:
		var w := i * TAU / 60.0
		var r := rng.randf_range(255.0, 330.0)
		wmm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(rng.randf_range(26, 44), rng.randf_range(9, 20), rng.randf_range(26, 44))), Vector3(cos(w) * r, rng.randf_range(-2, 8), sin(w) * r * 1.35)))
	var wi := MultiMeshInstance3D.new()
	wi.multimesh = wmm
	wi.material_override = wm
	wi.position = Vector3(0, 0, -190)
	wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wolken.position = Vector3(0, 0, -190)
	wolken.add_child(wi)
	wi.position = Vector3.ZERO


func _an_der_bahn(p: Vector3) -> float:
	var best := 1e9
	for l in [BAHN.linie, BAHN.ab_linie]:
		for i in range(0, l.size(), 4):
			best = minf(best, Vector2(p.x - l[i].x, p.z - l[i].z).length_squared())
	return sqrt(best)


func _netz(m: Mesh, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = main.zonen.blick_stoff
	mi.position = p
	tal.add_child(mi)
	return mi


## Die Straße: Erde mit Spurrillen, in Kurven rot-weiße Bohlen, links und rechts ein Balken
func _strasse(ab_: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var br: float = BAHN.breit(ab_) + 0.75
	var quer := [[-br - 0.9, -2.4], [-br - 0.5, 0.5], [-br, 0.5], [-br, 0.0], [-br * 0.45, -0.03], [br * 0.45, -0.03], [br, 0.0], [br, 0.5], [br + 0.5, 0.5], [br + 0.9, -2.4]]
	var erde := [f("c08f58"), f("b58450")]
	var rille := [f("a87646"), f("9f6e40")]
	var alt := []
	var m: float = BAHN.weg(ab_).size() - 1.0
	for k in int(m / 2.0) + 1:
		var s := minf(k * 2.0, m)
		var l: Transform3D = BAHN.lage(s, 0.0, ab_)
		var neu := []
		for q in quer:
			neu.append(l * Vector3(q[0], q[1], 0) + Vector3(0, 1.0 + (0.03 if ab_ else 0.0), 0))
		if not alt.is_empty():
			var krumm: bool = absf(BAHN.kurve(s, ab_)) > 0.012
			var mund: bool = not ab_ and (absf(s - BAHN.ab_von - 7.0) < 9.0 or absf(s - BAHN.ab_bis + 6.0) < 9.0)
			for i in quer.size() - 1:
				if ab_ and i != 4 and (s < 12.0 or s > m - 12.0) and (i < 3 or i > 5):
					continue
				if mund and i < 3:   # hier geht es zur Abkürzung
					continue
				var c: Color = erde[k % 2] if i in [3, 5] else rille[k % 2]
				if i in [1, 2, 6, 7]:
					c = (f("e0473c") if k % 2 else f("fbf6ea")) if krumm else (f("8a5a38") if k % 3 else f("9c6a42"))
				elif i in [0, 8]:
					c = f("7a5a3c")
				var n := Plane(alt[i], neu[i], neu[i + 1]).normal
				if n.y < 0.0 and i in [3, 4, 5]:
					n = -n
				for e in [alt[i], neu[i], neu[i + 1], alt[i], neu[i + 1], alt[i + 1]]:
					st.set_color(c)
					st.set_normal(n)
					st.add_vertex(e)
		alt = neu
	_netz(st.commit(), Vector3(0, -1.0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Kleine Karte
func karte_innen() -> Array:
	var a := []
	BAHN.bauen()
	for i in range(0, BAHN.linie.size(), 9):
		a.append([M + BAHN.linie[i], 5.0, Color(0.75, 0.55, 0.34)])
	a.append([M + Vector3(0, 0, 8), 22.0, Color(0.85, 0.7, 0.48)])
	for n in SPIELE:
		a.append([M + fk.get(n).ort, 3.0, Color(0.95, 0.4, 0.3)])
	a.append([M + FASS, 3.0, Color(0.5, 0.33, 0.2)])
	return a


# ---------------------------------------------------------------- Prüfen

func fuer_bild() -> void:
	main.unlocked_zone = maxi(main.unlocked_zone, 2)
	main.day_time = 0.42
	main.world_event = ""
	main.draussen.klima.force = "trocken"
	for k in 300:
		if node.visible:
			break
		await get_tree().process_frame
	_errichten()
	main._pose(mitte() + ANKUNFT, mitte(), 0.0)
	main.meld.set_process(false)
	if main.meld.karte:
		main.meld.karte.visible = false
	await get_tree().create_timer(0.6).timeout


func probe() -> Array:
	var f_ := []
	BAHN.bauen()
	for i in BAHN.linie.size() - 1:
		if BAHN.linie[i + 1].y > BAHN.linie[i].y + 0.01:
			f_.append("kullertal: es geht bergauf bei %d" % i)
			break
	for i in range(0, BAHN.linie.size(), 3):   # Kurven kommen sich nicht zu nah
		for k in range(i + 60, BAHN.linie.size(), 5):
			if Vector2(BAHN.linie[i].x - BAHN.linie[k].x, BAHN.linie[i].z - BAHN.linie[k].z).length() < 16.0:
				f_.append("kullertal: Kurven zu eng %d %d" % [i, k])
				return f_
	if BAHN.linie[-1].length() > RAND:
		f_.append("kullertal: Ziel liegt nicht auf dem Platz")
	print("KULLERTAL Strecke %.0f m, Abkürzung %.0f statt %.0f m" % [BAHN.lang(), BAHN.ab_lang(), BAHN.ab_bis - BAHN.ab_von])
	return f_


func bilder() -> Array:
	return [["kullertal_tor", Vector3(1.4, 0.3, -9.5), Vector3(0, 1.6, 0), 0.42, Callable(), 0.12]]


func posen() -> void:
	super()
	main.shot_posen.append(["kullertal_platz", func():
		await fuer_bild()
		main._pose(M + Vector3(3, 0.2, 31), M + Vector3(-2, 0, 0), 0.05)
		await get_tree().create_timer(1.0).timeout
		print("MESS kullertal_platz Aufrufe ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Dreiecke ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))])
	main.shot_posen.append(["kullertal_oben", func():
		var c := Camera3D.new()
		main.add_child(c)
		get_tree().create_timer(2.5).timeout.connect(c.queue_free)
		c.far = 900.0
		c.global_position = M + Vector3(150, 130, 60)
		c.look_at(M + Vector3(-10, 20, -190))
		c.make_current()
		await get_tree().create_timer(1.0).timeout])
