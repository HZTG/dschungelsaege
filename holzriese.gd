extends "res://waldwunsch.gd"
## vv-kauf, Zone 25: Holzriese Hugo, vierzehn Meter hoch. Zwei Freunde sitzen auf seinen Händen, zwei auf seinen Schultern. Jeder bewegt mit
## [E] sein eigenes Stück: die Hände heben ihren Gast hoch in die Luft, die Schultern lassen ihn aufstampfen. Drücken alle zugleich (allein
## dreimal schnell), tanzt er. Zugaben: ein großer Zylinder, den er beim Tanzen lüftet, und ein Herz, das leuchtet und klopft.

const HUEFTE := 5.6          # wie art/waldwunsch.py
const HUB := 3.6             # so lange dauert einmal Heben oder Stampfen
const TANZ := 9.0
const SCHLAG := 0.5          # Takt beim Tanzen

var glied := [99.0, 99.0, 99.0, 99.0]      # linke Hand, rechte Hand, linkes Bein, rechtes Bein: Sekunden seit [E]
var tanz_t := -1.0
var beine: Array = []
var rumpf: Node3D
var haupt: Node3D
var arme: Array = []
var haende: Array = []
var hut: Node3D
var herz: Node3D
var klopft := 0.0


func _init() -> void:
	wer = "holzriese"
	z = -21
	ab = 25
	plaetze = 4
	titel = "Holzriese Hugo"
	icon = "ww_riese"


func _ort() -> void:
	beine = []
	arme = []
	haende = []
	hut = null
	herz = null
	for s in [-1.0, 1.0]:
		beine.append(ding("RiesenBein"))
		kiste(Vector3(2.0, 5.0, 3.0), Vector3(s * 1.45, 2.5, -0.3))
	rumpf = ding("RiesenRumpf")
	haupt = ding("RiesenKopf", Vector3(0, 5.0, 0), 0.0, rumpf)
	for s in [-1.0, 1.0]:
		arme.append(ding("RiesenArm", Vector3(s * 3.6, 3.9, 0), 0.0, rumpf))
		haende.append(ding("RiesenHand", Vector3(0, -2.7, 0), 0.0, arme[-1]))
	laterne(Vector3(0, 6.5, -4.0), 14.0)
	if hat("riese_hut"):
		hut = ding("Zylinder", Vector3(0, 2.5, 0.1), 0.0, haupt)
		hut.scale = Vector3.ONE * 1.5
	if hat("riese_herz"):
		herz = ding("RiesenHerz", Vector3(0, 3.2, -2.52), 0.0, rumpf)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.4, 0.45)
		l.omni_range = 9.0
		l.position = Vector3(0, 0, -1.6)
		herz.add_child(l)
	_stellen()


## 0 bis 1 bis 0 über einen Hub
static func hub(t0: float) -> float:
	return smoothstep(0.0, 1.2, t0) * smoothstep(HUB, HUB - 1.2, t0)


func _tanzt() -> float:
	return smoothstep(0.0, 0.8, tanz_t) * smoothstep(TANZ, TANZ - 0.8, tanz_t) if tanz_t >= 0.0 else 0.0


func _bein(i: int) -> float:
	var u := _tanzt()
	return maxf(hub(glied[2 + i]) * (1.0 - u), u * maxf(0.0, sin(tanz_t * PI / SCHLAG / 2.0 + i * PI)))


func _rumpf_xf() -> Transform3D:
	var u := _tanzt()
	var b := Basis(Vector3.UP, u * 0.22 * sin(tanz_t * PI / SCHLAG / 2.0)) * Basis(Vector3.BACK, 0.05 * (_bein(1) - _bein(0)) + 0.008 * sin(uhr * 0.9))
	return Transform3D(b, Vector3(0.25 * (_bein(1) - _bein(0)) * -1.0, HUEFTE + 0.06 * sin(uhr * 1.1) * (1.0 - u) + u * 0.18 * absf(sin(tanz_t * PI / SCHLAG)), 0))


## Drehung des Oberarms i nach vorn
func _arm(i: int) -> float:
	var u := _tanzt()
	return lerpf(0.05 + 2.35 * hub(glied[i]), 1.3 + 0.95 * sin(tanz_t * PI / SCHLAG / 2.0 + i * PI), u)


func _hand_xf(i: int) -> Transform3D:
	var s := -1.0 if i == 0 else 1.0
	return _rumpf_xf() * Transform3D(Basis(Vector3.RIGHT, _arm(i)), Vector3(s * 3.6, 3.9, 0)) * Transform3D(Basis(Vector3.RIGHT, -_arm(i)), Vector3(0, -2.7, 0))


func sitz(i: int) -> Vector3:
	if i < 2:
		return _hand_xf(i) * Vector3(0, -0.02, -3.2)
	return _rumpf_xf() * Vector3(-2.25 if i == 2 else 2.25, 4.8, -0.05)


func sitz_dreh(i: int) -> Basis:
	return _hand_xf(i).basis if i < 2 else _rumpf_xf().basis


func ausstieg(i: int) -> Vector3:
	return Vector3([-3.6, 3.6, -1.4, 1.4][i], 0.3, -5.4)


func lauf(delta: float) -> void:
	for i in 4:
		var alt: float = glied[i]
		glied[i] = alt + delta
		if i >= 2 and alt < HUB - 0.25 and glied[i] >= HUB - 0.25:
			_stampf(i - 2)
	if tanz_t >= 0.0:
		var n := int(tanz_t / SCHLAG)
		tanz_t += delta
		if int(tanz_t / SCHLAG) != n and tanz_t < TANZ:
			ton("bumm", Vector3.ZERO, -8.0, 0.5 if n % 2 else 0.62)
			ton("conga", Vector3(0, 6, 0), -2.0, [0.8, 1.0, 1.2, 1.0][n % 4], true)
		if tanz_t > TANZ:
			tanz_t = -1.0


func _stampf(i: int) -> void:
	var o := Vector3(-1.45 if i == 0 else 1.45, 0.2, -1.0)
	ton("bumm", o, 0.0, 0.5)
	if node and not headless:
		main.chips(welt(o), Color(0.6, 0.45, 0.3), 24)
		main._shake_near(welt(o), 0.35, 22.0)


func _nah(delta: float) -> void:
	_stellen()
	_schieben(Vector3(0, 0, -0.6), 3.4, 4.0)
	if herz:
		klopft += delta * (2.4 if tanz_t >= 0.0 else 1.1)
		var u := pow(maxf(0.0, sin(klopft * TAU / 2.0)), 6.0)
		herz.scale = Vector3.ONE * (1.0 + 0.16 * u)
		(herz.get_child(0) as OmniLight3D).light_energy = 0.8 + 2.4 * u


func _stellen() -> void:
	rumpf.transform = _rumpf_xf()
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var h := _bein(i)
		beine[i].position = Vector3(s * 1.45, HUEFTE + 0.75 * h, -0.35 * h)
		beine[i].rotation.x = 0.13 * h
		arme[i].rotation.x = _arm(i)
		haende[i].rotation.x = -_arm(i)
	var u := _tanzt()
	haupt.rotation = Vector3(0.08 * sin(uhr * 0.7), 0.35 * sin(uhr * 0.45) * (1.0 - u), 0.14 * u * sin(tanz_t * PI / SCHLAG / 2.0))
	if hut:
		hut.position.y = 2.5 + 0.9 * u * absf(sin(tanz_t * PI / SCHLAG / 2.0))


func wunsch(s: int, was: String, _i: int) -> void:
	if was == "glied" and gaeste.has(s) and frisch(s, 300):
		fx.rpc("glied", [gaeste[s], zusammen(s) and tanz_t < 0.0])


func passiert(was: String, d: Array) -> void:
	if was != "glied":
		return
	var i := int(d[0])
	if glied[i] > HUB and tanz_t < 0.0:
		glied[i] = 0.0
		ton("creak", _rumpf_xf() * Vector3(0, 3, 0), 0.0, 0.5)
	if d[1]:
		tanz_t = 0.0
		ton("sz_horn", Vector3(0, 11, 0), 0.0, 0.8)
		if not headless and fk.nah(node, 40.0):
			main.confetti_at(welt(Vector3(0, 12, -2)))


func stand() -> Array:
	return [tanz_t]


func setze(d: Array) -> void:
	if absf(tanz_t - float(d[0])) > 0.6:
		tanz_t = float(d[0])


func target(_p: Vector3) -> Array:
	if not steht() or gaeste.has(main._my_id()) or frei() < 0:
		return []
	return ["rein", frei()] if fk.schaut(welt(Vector3(0, 2.2, -0.6)), 7.0, 0.65) else []


func fahrt_target() -> Array:
	return ["glied", gaeste.get(main._my_id(), 0)]


func prompt(p: Array) -> String:
	if p[0] == "rein":
		return "[E] Auf Hugos Hand klettern" if p[1] < 2 else "[E] Auf Hugos Schulter klettern"
	return "[E] Hoch damit! Springen: absteigen" if p[1] < 2 else "[E] Stampfen! Springen: absteigen"


func _pruef() -> Array:
	var f := []
	_hin()
	var unten := sitz(0).y
	_druecken("glied", 1)
	var hoch := 0.0
	for i in 120:
		if _sprung(0, 1.0 / 30.0 + 0.001) > 0.45:
			f.append("riese Hand springt")
			break
		hoch = maxf(hoch, sitz(0).y)
	if hoch - unten < 3.0:
		f.append("riese hebt nur %.1f" % (hoch - unten))
	_druecken("glied", 3)
	if tanz_t < 0.0:
		f.append("riese tanzt nicht")
	if maxf(_sprung(0, TANZ * 0.6), _sprung(3, TANZ * 0.5)) > 0.6 or tanz_t >= 0.0:
		f.append("riese springt beim Tanzen oder hört nicht auf")
	req("raus", 0)
	return f


func posen() -> void:
	bild("holzriese", Vector3(3.0, 0.3, -12.0), Vector3(0, 7.4, 0), 0.5, func():
		freunde([0, 1, 2, 3])
		glied[1] = 1.8)
	bild("holzriese_tanz", Vector3(-4.0, 0.3, -12.0), Vector3(0, 7.4, 0), 0.5, func():
		tanz_t = 3.3)
	bild("holzriese_hand", Vector3(6.0, 0.3, -8.0), Vector3(0, 1.8, 0), 0.0, func():
		glied[0] = 1.6
		_setz_mich(0, -0.3))
