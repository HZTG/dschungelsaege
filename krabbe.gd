extends "res://waldwunsch.gd"
## vv-kauf, Zone 15: Krabbe Berta. Vier Freunde sitzen auf ihrem Rücken. Mit [E] klappern die Scheren, dann läuft sie seitwärts im Kreis.
## Klappern alle zugleich (allein dreimal schnell), tanzt sie. Zugaben: drei Krabben-Kinder laufen hinterher, und ein feiner Zylinder.

const BAHN := 4.7
const LAUF := 9.0            # so lange läuft sie nach einem Klappern
const TANZ := 6.5

var winkel := 0.0
var lauf_t := 0.0
var tempo := 0.0
var tanz_t := -1.0
var schnapp := 9.0
var leib: Node3D
var beine: Array = []
var arme: Array = []
var zangen: Array = []
var kinder: Array = []


func _init() -> void:
	wer = "krabbe"
	z = -14
	ab = 15
	plaetze = 4
	titel = "Krabbe Ottilie"
	icon = "ww_krabbe"


## ein Krebs mit Beinen, Ursprung Boden Mitte
func _krebs() -> Array:
	var n := Node3D.new()
	node.add_child(n)
	ding("KrabbenLeib", Vector3.ZERO, 0.0, n)
	var b := []
	for s in [-1.0, 1.0]:
		for y in [-0.9, 0.0, 0.9]:
			b.append(ding("KrabbenBein", Vector3(s * 1.9, 1.35, -y), (0.0 if s > 0.0 else PI) + deg_to_rad(s * y * 16.0), n))
	return [n, b]


func _ort() -> void:
	var k := _krebs()
	leib = k[0]
	beine = k[1]
	arme = []
	zangen = []
	kinder = []
	for s in [-1.0, 1.0]:
		arme.append(ding("KrabbenArm", Vector3(s * 1.5, 1.5, -1.1), deg_to_rad(-s * 28.0), leib))
		zangen.append(ding("KrabbenZange", Vector3(0, 0.55, -1.75), 0.0, arme[-1]))
	rohr(2.1, 2.5, Vector3.ZERO, leib)
	laterne(Vector3(0, 4.5, 0), 10.0)
	if hat("krabben_hut"):
		ding("Zylinder", Vector3(0, 2.3, 1.2), 0.0, leib)
	if hat("krabben_kinder"):
		for i in 3:
			kinder.append(_krebs())
			kinder[i][0].scale = Vector3.ONE * (0.3 - 0.04 * i)
	_stellen()


static func lage(w: float) -> Transform3D:  # schaut zur Mitte, läuft seitwärts
	return Transform3D(Basis(Vector3.UP, atan2(sin(w), -cos(w))), Vector3(sin(w), 0, -cos(w)) * BAHN)


func koerper() -> Transform3D:
	var l := lage(winkel)
	if tanz_t >= 0.0:
		var u := smoothstep(0.0, 0.6, tanz_t) * smoothstep(TANZ, TANZ - 0.6, tanz_t)
		l.basis = l.basis * Basis(Vector3.UP, u * 0.5 * sin(tanz_t * 4.8)) * Basis(Vector3.BACK, u * 0.12 * sin(tanz_t * 9.6))
		l.origin.y += u * 0.35 * absf(sin(tanz_t * 9.6))
	else:
		l.origin.y += 0.06 * tempo * absf(sin(winkel * BAHN * 2.4))
	return l


func sitz(i: int) -> Vector3:
	return koerper() * Vector3(-0.62 if i % 2 == 0 else 0.62, 2.36, -0.42 if i < 2 else 0.55)


func sitz_dreh(_i: int) -> Basis:
	return koerper().basis


func ausstieg(_i: int) -> Vector3:
	return Vector3(0, 0.3, 0.2)


func lauf(delta: float) -> void:
	schnapp += delta
	lauf_t = maxf(0.0, lauf_t - delta)
	if tanz_t >= 0.0:
		var alt := int(tanz_t / 0.327)
		tanz_t += delta
		if int(tanz_t / 0.327) != alt:
			ton("conga", Vector3(0, 1, 0), -6.0, 0.8 if alt % 4 else 1.2, true)
		if tanz_t > TANZ:
			tanz_t = -1.0
	tempo = move_toward(tempo, 1.0 if lauf_t > 0.0 and tanz_t < 0.0 else 0.0, delta * 1.2)
	var dreh := tempo * 0.34 * delta
	winkel = fposmod(winkel + dreh, TAU)
	if sp().fahrt_z == z and main.local_player and not main.local_player.mob:
		main.local_player.yaw -= dreh


func _nah(_delta: float) -> void:
	_stellen()
	_schieben(lage(winkel).origin, 3.0)


func _stellen() -> void:
	leib.transform = koerper()
	_beine(beine, winkel * BAHN, 1.0 if tanz_t >= 0.0 else tempo)
	for i in 2:
		var auf := 0.25 + 0.5 * exp(-schnapp * 3.0) * absf(sin(schnapp * 14.0))
		zangen[i].rotation.x = auf
		arme[i].rotation.x = 0.06 * sin(uhr * 1.6 + i) + (0.55 * absf(sin(tanz_t * 4.8 + i * PI / 2.0)) if tanz_t >= 0.0 else 0.0)
	for i in kinder.size():
		var l := lage(winkel - 1.2 - i * 0.52)
		l.origin.y = 0.5 * absf(sin(uhr * 7.0 + i)) if tanz_t >= 0.0 else 0.0
		kinder[i][0].transform = Transform3D(l.basis.scaled(Vector3.ONE * (0.3 - 0.04 * i)), l.origin)
		_beine(kinder[i][1], winkel * BAHN * 2.0, 1.0 if tanz_t >= 0.0 else tempo)


func _beine(b: Array, weg: float, m: float) -> void:
	for i in 6:
		var ph := (uhr * 9.0 if tanz_t >= 0.0 else weg * 3.2) + i * 2.1
		b[i].rotation.z = 0.2 * m * maxf(0.0, sin(ph))
		b[i].position.x = (-1.9 if i < 3 else 1.9) + 0.22 * m * cos(ph)


func wunsch(s: int, was: String, _i: int) -> void:
	if was == "klapp" and gaeste.has(s) and frisch(s, 300):
		fx.rpc("klapp", [zusammen(s) and tanz_t < 0.0])


func passiert(was: String, d: Array) -> void:
	if was != "klapp":
		return
	schnapp = 0.0
	lauf_t = LAUF
	ton("klack", koerper().origin + Vector3(0, 2, 0), 0.0, 0.8)
	ton("schere", koerper().origin + Vector3(0, 2, 0), -5.0, 0.7)
	if d[0]:
		tanz_t = 0.0
		ton("fanfare", Vector3(0, 2, 0), -8.0, 1.2)


func stand() -> Array:
	return [winkel, lauf_t, tanz_t]


func setze(d: Array) -> void:
	var weg := wrapf(float(d[0]) - winkel, -PI, PI)
	winkel = fposmod(winkel + (weg if absf(weg) > 0.4 else weg * 0.3), TAU)
	lauf_t = float(d[1])
	if absf(tanz_t - float(d[2])) > 0.6:
		tanz_t = float(d[2])


func target(_p: Vector3) -> Array:
	if not steht() or gaeste.has(main._my_id()) or frei() < 0:
		return []
	return ["rein", frei()] if fk.schaut(welt(koerper().origin + Vector3(0, 1.6, 0)), 6.0, 0.7) else []


func fahrt_target() -> Array:
	return ["klapp"]


func prompt(p: Array) -> String:
	return "[E] Auf Ottilie setzen" if p[0] == "rein" else "[E] Mit den Scheren klappern. Springen: absteigen"


func _pruef() -> Array:
	var f := []
	_hin()
	_druecken("klapp", 1)
	var w0 := winkel
	if _sprung(3, 4.0) > 0.2 or absf(winkel - w0) < 0.5:
		f.append("krabbe läuft nicht oder springt %.2f" % (winkel - w0))
	_druecken("klapp", 3)
	if tanz_t < 0.0:
		f.append("krabbe tanzt nicht")
	if _sprung(0, TANZ + 0.5) > 0.3 or tanz_t >= 0.0:
		f.append("krabbe hört nicht auf zu tanzen")
	req("raus", 0)
	return f


func posen() -> void:
	bild_plane("krabbe_plane")
	bild_plane("krabbe_bau", {"teil": {"krabbe": 2}, "uhr": {"krabbe": 480.0}})
	bild("krabbe", Vector3(3.0, 0.3, -8.0), Vector3(0, 1.7, 3.0), 0.0, func():
		winkel = PI - 0.25
		schnapp = 0.05)
	bild("krabbe_tanz", Vector3(-3.5, 0.3, -6.5), Vector3(0, 1.9, 3.0), 0.0, func():
		winkel = PI + 0.3
		tanz_t = 1.2
		freunde([0, 1, 3]))
	bild("krabbe_drauf", Vector3(6.0, 0.3, -8.0), Vector3(0, 1.8, 0), 0.0, func():
		winkel = 0.3
		_setz_mich(2, -0.2))
