extends "res://spaetbau.gd"
## Update 199, ab Zone 18: der Fesselballon. Bis zu vier Freunde steigen in den Korb, dann geht es am Seil hinauf, bis man das ganze Camp
## und die Bäume dahinter sieht. Oben streut man mit [E] Blütenblätter, die über das Camp rieseln. Springen steigt sicher wieder aus.

const BODEN := 0.32
const HOCH := 36.0
const T_AUF := 16.0
const T_OBEN := 40.0
const T_AB := 54.0
const WINDE := Vector3(0, 1.1, 2.3)
const FARBEN := [Color(0.95, 0.45, 0.5), Color(1.0, 0.85, 0.35), Color(0.95, 0.95, 0.95), Color(0.6, 0.5, 0.9)]

var lz := -1.0
var streu_t := 0.0
var korb: Node3D
var seil: MeshInstance3D
var blaetter: Array = []


func _init() -> void:
	z = -33
	ab = 18
	plaetze = 4
	titel = "Fesselballon"
	neu_text = "Steigt ein und seht euch euer Camp von oben an!"
	icon = "sb_ballon"
	PLATZ = AABB(Vector3(-3.6, 0.1, -3.6), Vector3(7.2, 11, 7.2))


func _ort() -> void:
	ding("BallonPlatz")
	korb = Node3D.new()
	node.add_child(korb)
	ding("BallonHuelle", Vector3.ZERO, 0.0, korb)
	ding("BallonKorb", Vector3.ZERO, 0.0, korb)
	seil = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.04
	cm.height = 1.0
	cm.radial_segments = 5
	cm.rings = 1
	seil.mesh = cm
	seil.material_override = main._mat(Color(0.6, 0.48, 0.3))
	node.add_child(seil)
	for f in FARBEN:
		var p := partikel(Vector3.ZERO, f, 40, 14.0, Vector3(0, -1.2, 0), 1.0, 0.22, 0.12)
		p.spread = 75.0
		p.initial_velocity_max = 3.2
		p.visibility_range_end = 0.0
		p.one_shot = true
		p.explosiveness = 0.5
		blaetter.append(p)
	kiste(Vector3(5.2, 0.28, 5.2), Vector3(0, 0.14, 0))
	kiste(Vector3(1.6, 1.4, 1.0), WINDE - Vector3(0, 0.4, 0))
	_stellen()


static func hoehe(s: float) -> float:
	if s < 0.0:
		return 0.0
	return HOCH * (smoothstep(0.0, T_AUF, s) - smoothstep(T_OBEN, T_AB, s))


func korb_ort() -> Vector3:
	var h := hoehe(lz)
	var w := h / HOCH
	return Vector3(sin(uhr * 0.4) * 1.6 * w, BODEN + h + 0.05 * sin(uhr * 1.1), cos(uhr * 0.31) * 1.2 * w)


func lauf(delta: float) -> void:
	streu_t = maxf(0.0, streu_t - delta)
	if lz < 0.0:
		return
	lz += delta
	if lz >= T_AB:
		lz = -1.0
		if multiplayer.is_server():
			for s in gaeste.keys():
				fx.rpc("raus", [s])
	elif multiplayer.is_server() and gaeste.is_empty() and lz < T_OBEN:
		fx.rpc("runter", [])  # niemand mehr im Korb


func _takt(delta: float) -> void:  # vor den Gästen, sonst hängen sie ein Bild hinterher
	if not headless and korb and (lz >= 0.0 or in_der_naehe(120.0)):
		_stellen()
	super(delta)


func _stellen() -> void:
	korb.position = korb_ort()
	korb.rotation.z = 0.03 * sin(uhr * 0.7) * (1.0 + hoehe(lz) / HOCH)
	var a := WINDE
	var b := korb.position + Vector3(0, 0.02, 0)
	seil.position = (a + b) * 0.5
	var d := b - a
	seil.basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1))


func sitz(i: int) -> Vector3:
	return korb_ort() + rund(45.0 + 90.0 * i, 0.5, 0.35)


func sitz_dreh(i: int) -> Basis:
	return Basis(Vector3.UP, -deg_to_rad(45.0 + 90.0 * i))


func ausstieg(i: int) -> Vector3:
	return Vector3(-1.2 + 0.8 * i, 0.5, -4.4)


func platz_da(_i: int) -> bool:
	return lz < 0.0 or lz < 1.0


# ---------------------------------------------------------------- Host

func wunsch(s: int, was: String, _i: int) -> void:
	if not gaeste.has(s):
		return
	if was == "los" and lz < 0.0:
		fx.rpc("los", [])
	elif was == "streuen" and lz > T_AUF * 0.6 and streu_t <= 0.0:
		fx.rpc("streuen", [])


func passiert(was: String, _d: Array) -> void:
	match was:
		"los":
			lz = 0.0
			ton("creak", WINDE, 0.0, 0.8)
			ton("wind", Vector3(0, 5, 0), -4.0)
		"runter":
			if lz >= 0.0 and lz < T_OBEN:
				lz = T_OBEN if lz >= T_AUF else _ab_hier(lz)
		"streuen":
			streu_t = 5.0
			ton("funkeln", korb_ort(), 0.0, 1.2)
			for p in blaetter:
				p.position = korb_ort() + Vector3(0, -0.4, 0)
				p.restart()
				p.emitting = true


## Auf halber Höhe umdrehen, ohne zu springen: der Zeitpunkt beim Sinken, an dem er gleich hoch ist
func _ab_hier(s: float) -> float:
	return T_OBEN + (1.0 - s / T_AUF) * (T_AB - T_OBEN)


func stand() -> Array:
	return [lz]


func setze(d: Array) -> void:
	if absf(lz - float(d[0])) > 0.5:
		lz = float(d[0])


func target(_p: Vector3) -> Array:
	if not steht() or lz >= 0.0:
		return []
	return ["rein", range(plaetze).filter(func(i): return not i in gaeste.values())[0]] if gaeste.size() < plaetze and not gaeste.has(main._my_id()) and im_blick([[Vector3(0, 1.2, 0), 5.0, 0.7]]) >= 0 else []


func fahrt_target() -> Array:
	if lz < 0.0:
		return ["los"]
	return ["streuen"] if lz > T_AUF * 0.6 and lz < T_AB - 4.0 and streu_t <= 0.0 else []


func prompt(p: Array) -> String:
	match p[0]:
		"rein":
			return "[E] In den Ballon steigen"
		"los":
			return "[E] Leinen los! Springen: aussteigen"
	return "[E] Blütenblätter streuen. Springen: zurück zum Boden"


func selbsttest() -> Array:
	var f := _sitz_test("ballon")
	var alt := hoehe(0.0)
	var s := 0.0
	while s < T_AB:
		s += 0.1
		if absf(hoehe(s) - alt) > 0.6:
			f.append("ballon ruckt bei %.1f" % s)
			break
		alt = hoehe(s)
	if absf(hoehe(_ab_hier(5.0)) - hoehe(5.0)) > 0.1:
		f.append("ballon springt beim Umkehren")
	var lp = main.local_player
	var o: Vector3 = lp.global_position
	lp.global_position = welt(ausstieg(0))
	req("rein", 0)
	req("los", 0)
	for i in 200:
		lauf(0.1)
	req("streuen", 0)
	if hoehe(lz) < HOCH - 0.1 or streu_t <= 0.0:
		f.append("ballon oben %.1f" % hoehe(lz))
	for i in 600:
		lauf(0.1)
	if lz >= 0.0 or not gaeste.is_empty():
		f.append("ballon kommt nicht herunter")
	if lp.ride_t >= 0.0:
		lp.ride_t = -1.0
		main.ride_done()
	lp.global_position = o
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("sb_ballon", Vector3(-2.0, 0.5, -12.0), Vector3(0, 4.6, 0), 0.1)
	main.shot_posen.append(["sb_ballon_oben", func():
		set_process(true)
		gaeste = {main._my_id(): 0}
		mein = 0
		lz = 20.0
		streu_t = 0.0
		sp().gaeste_dinge[z] = self
		sp().losfahren(z, LANGE)
		main.local_player.yaw = main._yaw_to(node.global_position, main.LP.MITTE)
		main.local_player.pitch = -0.5])
