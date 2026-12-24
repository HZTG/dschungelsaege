extends "res://waldwunsch.gd"
## vv-kauf, Zone 23: die Holzrakete Sternschnuppe. Vier Freunde sitzen auf den Flossen, einer drückt den Start. Sie steigt hoch über den
## Wald, oben gibt es ein Feuerwerk, dann geht es am Fallschirm zurück auf den Platz. Zugaben: eine Kiste mit Stern-Feuerwerk und eine mit
## Kapi-Feuerwerk, dann stehen die Bilder groß am Himmel. Alles läuft über eine einzige Uhr (lz), wie bei der Kapi-Wippe.

const STEHT := 0.2
const ZAEHLT := 3.0
const OBEN := ZAEHLT + 5.5
const KNALL := OBEN + 3.5
const UNTEN := KNALL + 16.0
const ENDE := UNTEN + 1.5
const HOCH := 85.0

var lz := -1.0
var rakete: Node3D
var schirm: Node3D
var feuer: CPUParticles3D
var rauch: CPUParticles3D
var gezeigt := 0
var geknallt := 0
var glut: OmniLight3D


func _init() -> void:
	wer = "sternrakete"
	z = -20
	ab = 23
	plaetze = 4
	titel = "Rakete Sternschnuppe"
	icon = "ww_rakete"


func _ort() -> void:
	ding("RaketenPlatz")
	rohr(4.5, 0.23)
	rakete = ding("Holzrakete", Vector3(0, STEHT, 0))
	rohr(1.7, 9.0, Vector3(0, 0.5, 0), rakete)
	schirm = ding("Fallschirm", Vector3(0, 10.0, 0), 0.0, rakete)
	schirm.visible = false
	laterne(Vector3(0, 4.0, -4.6), 11.0)
	if hat("feuer_stern"):
		ding("KisteStern", Vector3(5.6, 0, -2.4), -0.5)
		kiste(Vector3(1.7, 1.6, 1.4), Vector3(5.6, 0.8, -2.4))
	if hat("feuer_kapi"):
		ding("KisteKapi", Vector3(-5.6, 0, -2.4), 0.5)
		kiste(Vector3(1.7, 1.6, 1.4), Vector3(-5.6, 0.8, -2.4))
	feuer = wolke(Color(1.0, 0.72, 0.2), 70, 0.45, Vector3(0, -14, 0), 0.4, 0.42)
	rauch = wolke(Color(0.92, 0.92, 0.95, 0.6), 70, 2.4, Vector3(0, -3, 0), 0.7, 0.9)
	rauch.spread = 60.0
	for q in [feuer, rauch]:
		q.reparent(rakete, false)
		q.position = Vector3(0, 0.6, 0)
		q.visibility_range_end = 300.0
	glut = OmniLight3D.new()
	glut.light_color = Color(1.0, 0.6, 0.25)
	glut.omni_range = 16.0
	glut.light_energy = 4.0
	glut.visible = false
	rakete.add_child(glut)
	_stellen()


static func hoehe(t0: float) -> float:
	if t0 < ZAEHLT:
		return STEHT
	if t0 < OBEN:
		var u := (t0 - ZAEHLT) / (OBEN - ZAEHLT)
		return STEHT + HOCH * u * u * (3.0 - 2.0 * u)
	if t0 < KNALL:
		return STEHT + HOCH + 0.6 * sin((t0 - OBEN) * PI / (KNALL - OBEN) * 2.0)
	var v := clampf((t0 - KNALL) / (UNTEN - KNALL), 0.0, 1.0)
	return STEHT + HOCH * (1.0 - lerpf(v, 1.0 - (1.0 - v) * (1.0 - v), 0.55))


func koerper() -> Transform3D:
	var b := Basis()
	var o := Vector3(0, hoehe(lz) if lz >= 0.0 else STEHT, 0)
	if lz >= 1.0 and lz < ZAEHLT + 1.0:  # sie zittert vor dem Start
		o += Vector3(sin(uhr * 61.0), 0, cos(uhr * 53.0)) * 0.03
	if lz >= KNALL and lz < UNTEN:
		var u := smoothstep(KNALL, KNALL + 2.0, lz) * smoothstep(UNTEN, UNTEN - 3.0, lz)
		b = Basis(Vector3.RIGHT, 0.1 * u * sin(lz * 1.1)) * Basis(Vector3.BACK, 0.1 * u * cos(lz * 0.9))
	return Transform3D(b, o)


func sitz(i: int) -> Vector3:
	return koerper() * (P(i * 90.0, 2.05) + Vector3(0, 2.34, 0))


## mit dem Rücken zur Rakete
func sitz_dreh(i: int) -> Basis:
	return koerper().basis * Basis(Vector3.UP, -deg_to_rad(i * 90.0))


func ausstieg(i: int) -> Vector3:
	return P(i * 90.0, 5.4, 0.3)


func platz_da(_i: int) -> bool:
	return lz < 0.0


func lauf(delta: float) -> void:
	if lz < 0.0:
		return
	var alt := lz
	lz += delta
	if lz < ZAEHLT and int(lz) != int(alt) or alt == 0.0:
		ton("klopf", Vector3(0, 3, 0), 3.0, 1.0 + 0.12 * int(lz))
	if alt < ZAEHLT and lz >= ZAEHLT:
		ton("rakete", Vector3(0, 2, 0), 4.0, 0.7)
		if not gaeste.is_empty():
			ton("huiii", Vector3(0, 6, 0), 0.0)
		if not headless:
			main._shake_near(node.global_position, 0.5, 30.0)
	if alt < KNALL and lz >= KNALL:
		ton("balg", koerper().origin + Vector3(0, 12, 0), 0.0, 0.7)
	if lz >= UNTEN and alt < UNTEN:
		ton("plumps", Vector3(0, 1, 0), 0.0, 0.7)
	if lz >= UNTEN + 0.3 and multiplayer.is_server():
		for s in gaeste.keys():
			fx.rpc("raus", [s])
	if lz >= ENDE:
		lz = -1.0


func _nah(_delta: float) -> void:
	_stellen()
	if lz < 0.0 or lz > KNALL + 6.0:
		gezeigt = 0
		geknallt = 0
	elif lz > OBEN - 0.4:
		_feuerwerk()
	if lz >= 0.0 and lz < ZAEHLT + 1.5 or lz > UNTEN - 3.0:
		_schieben(Vector3.ZERO, 4.7, 4.0)


func _stellen() -> void:
	rakete.transform = koerper()
	var brennt := lz >= ZAEHLT - 0.6 and lz < OBEN
	an(feuer, brennt)
	an(rauch, brennt)
	glut.visible = brennt
	schirm.visible = lz >= KNALL and lz < ENDE
	if schirm.visible:
		schirm.scale = Vector3.ONE * maxf(0.02, smoothstep(KNALL, KNALL + 1.2, lz) * smoothstep(ENDE, UNTEN + 0.2, lz))


## Rund um die Rakete knallt es, dazu die Bilder aus den Kisten
func _feuerwerk() -> void:
	var hier := welt(Vector3(0, HOCH + 8.0, 0))
	if geknallt < 7 and lz > OBEN - 0.4 + geknallt * 0.75:
		geknallt += 1
		var w := geknallt * 2.4
		main._firework_burst(hier + Vector3(sin(w) * 34.0, randf_range(-6.0, 10.0), cos(w) * 34.0), 0.45, 1)
		main.play_sfx("feuerwerk", hier, -4.0, randf_range(0.85, 1.15))
	var bilder := []
	if hat("feuer_stern"):
		bilder.append([_stern(), Color(1.0, 0.85, 0.3)])
	if hat("feuer_kapi"):
		bilder.append([_kapi(), Color(1.0, 0.62, 0.3)])
	if gezeigt < bilder.size() and lz > OBEN + 0.6 + gezeigt * 2.2:
		var cam: Camera3D = get_viewport().get_camera_3d()
		var vor: Vector3 = main._flat(-cam.global_basis.z).normalized() if cam else Vector3.FORWARD
		var seite := vor.cross(Vector3.UP)
		himmelsbild(bilder[gezeigt][0], bilder[gezeigt][1], hier + vor * 55.0 + seite * (-11.0 + 22.0 * gezeigt) + Vector3(0, 6, 0), vor)
		gezeigt += 1


static func _stern() -> PackedVector3Array:
	var a := PackedVector3Array()
	for i in 10:
		var u := Vector3(sin(i * TAU / 10.0), cos(i * TAU / 10.0), 0) * (1.0 if i % 2 == 0 else 0.42)
		var v := Vector3(sin((i + 1) * TAU / 10.0), cos((i + 1) * TAU / 10.0), 0) * (0.42 if i % 2 == 0 else 1.0)
		for k in 7:
			a.append(u.lerp(v, k / 7.0))
	return a


## Kopf eines Wasserschweins von vorn: Umriss, Ohren, Augen, Nase, Zähne
static func _kapi() -> PackedVector3Array:
	var a := PackedVector3Array()
	for i in 40:
		var w := i * TAU / 40.0
		a.append(Vector3(sin(w) * (0.72 + 0.1 * cos(w)), cos(w) * 0.9, 0))
	for s in [-1.0, 1.0]:
		for i in 7:
			var w := i * PI / 6.0 - PI / 2.0
			a.append(Vector3(s * 0.55 + 0.17 * sin(w), 0.82 + 0.24 * cos(w), 0))
		for i in 5:
			a.append(Vector3(s * 0.36 + 0.07 * sin(i * TAU / 5.0), 0.28 + 0.07 * cos(i * TAU / 5.0), 0))
		a.append(Vector3(s * 0.13, -0.28, 0))
		for i in 4:
			a.append(Vector3(s * (0.03 + 0.05 * (i % 2)), -0.62 - 0.05 * i, 0))
	for i in 9:
		a.append(Vector3(-0.4 + i * 0.1, -0.52 + 0.06 * absf(i - 4) / 4.0, 0))
	return a


## Leuchtende Punkte wachsen am Himmel zu einem Bild und rieseln dann herunter
func himmelsbild(punkte: PackedVector3Array, c: Color, wo: Vector3, vor: Vector3) -> void:
	if headless:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var km := SphereMesh.new()
	km.radius = 0.035
	km.height = 0.07
	km.radial_segments = 6
	km.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_fog = true
	m.albedo_color = c
	km.material = m
	mm.mesh = km
	mm.instance_count = punkte.size()
	for i in punkte.size():
		mm.set_instance_transform(i, Transform3D(Basis(), punkte[i]))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	main.add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, atan2(-vor.x, -vor.z)).scaled(Vector3.ONE * 0.5), wo)
	main.play_sfx("feuerwerk", wo, 0.0, 0.8)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * 11.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(n, "position:y", wo.y - 7.0, 1.8).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 1.8)
	tw.tween_callback(n.queue_free)


func wunsch(s: int, was: String, _i: int) -> void:
	if was == "start" and lz < 0.0 and gaeste.has(s):
		fx.rpc("start", [])


func passiert(was: String, _d: Array) -> void:
	if was == "start":
		lz = 0.0
		if not headless and gaeste.has(main._my_id()):
			main.notify_local("Festhalten! Drei, zwei, eins ...")


func stand() -> Array:
	return [lz]


func setze(d: Array) -> void:
	if absf(lz - float(d[0])) > 0.5:
		lz = float(d[0])


func target(_p: Vector3) -> Array:
	if not steht() or lz >= 0.0 or gaeste.has(main._my_id()):
		return []
	var i := _platz_im_blick(5.0, 0.7)
	return ["rein", i] if i >= 0 else []


func fahrt_target() -> Array:
	return ["start"] if lz < 0.0 else ["flug"]


func prompt(p: Array) -> String:
	return {"rein": "[E] Auf die Rakete setzen", "start": "[E] Rakete starten. Springen: absteigen", "flug": ""}[p[0]]


func use(p: Array) -> void:
	if p[0] != "flug":
		super(p)


func _pruef() -> Array:
	var f := []
	_hin()
	req("start", 0)
	var weg := _sprung(0, UNTEN + 0.1)
	if weg > 1.1 or absf(koerper().origin.y - STEHT) > 0.05:
		f.append("rakete springt %.2f oder landet bei %.2f" % [weg, koerper().origin.y])
	if hoehe(OBEN) < 80.0:
		f.append("rakete fliegt nicht hoch")
	_sprung(0, 2.0)
	if lz >= 0.0 or not gaeste.is_empty():
		f.append("rakete endet nicht")
	if _stern().size() < 40 or _kapi().size() < 60:
		f.append("rakete Bilder leer")
	return f


func posen() -> void:
	bild("sternrakete", Vector3(3.5, 0.3, -15.0), Vector3(0, 5.0, 0), 0.08)
	bild("sternrakete_start", Vector3(4.5, 0.3, -17.0), Vector3(0, 8.0, 0), 0.15, func():
		lz = ZAEHLT - 0.5
		await get_tree().create_timer(2.2).timeout)
	bild("sternrakete_oben", Vector3(6.0, 0.3, -8.0), Vector3(0, 1.8, 0), 0.0, func():
		lz = OBEN + 0.3
		_setz_mich(0, 0.12)
		await get_tree().create_timer(3.8).timeout, 0.9)
	bild("sternrakete_schirm", Vector3(6.0, 0.3, -19.0), Vector3(0, 13.0, 0), 0.3, func():
		lz = UNTEN - 1.2)
