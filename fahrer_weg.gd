extends RefCounted
## Runde 204: der Weg des Lasters mit einem Helfer am Steuer. Er liegt für alle Welten gleich fest: vom Parkplatz am Ringweg durchs Westtor
## auf den Trampelpfad im Westen, am Ladeplatz im Wald einmal um den Holzstoß, zurück und über den Dorfplatz bis vor den Holzhof,
## dann weiter durchs Osttor vom Platz, über den Ringweg heim und rückwärts auf den Parkplatz. Vorwärts folgt der Laster der Linie wie ein
## echter Fahrer (Lenkung mit kleinstem Radius).

const LP := preload("res://lagerplan.gd")
const SCHRITT := 0.4
const R := 6.0                  # kleinster Radius
const VORAUS := 4.5             # so weit schaut er nach vorn
const PFAD := 3                 # Trampelpfad (main.trail_angle)
const WALD_R := 108.0           # hier geht der Pfad in die Schleife über
const SCHLEIFE := 6.8           # Radius der Wendeschleife um den Holzstoß
const PLATZ_B := 19.5            # auf diesem Kreis fährt er über den Dorfplatz
const BREIT := 2.2              # so weit neben der Linie steht nichts
const V_VOR := 8.0
const V_ZURUECK := 3.2

static var x := PackedFloat32Array()
static var z := PackedFloat32Array()
static var ry := PackedFloat32Array()
static var rueck := PackedByteArray()
static var zellen := {}
static var laden := 0           # Stelle am Ladeplatz
static var abladen := 0         # Stelle am Holzhof
static var mitte := Vector3.ZERO  # Holzstoß
static var tempo := PackedFloat32Array()  # höchstens so schnell, schon gebremst vor Kurven, Halt und Richtungswechsel


static func n() -> int:
	return x.size()


static func ort(s: float) -> Transform3D:
	var i := clampi(int(s), 0, n() - 2)
	var f := clampf(s - i, 0.0, 1.0)
	return Transform3D(Basis(Vector3.UP, lerp_angle(ry[i], ry[i + 1], f)), Vector3(lerpf(x[i], x[i + 1], f), 0, lerpf(z[i], z[i + 1], f)))


static func bereit(main: Node) -> void:
	if n() > 0:
		return
	var p: Vector3 = LP.ort("Laster")
	var w0 := LP.dreh("Laster")
	_punkt(p, w0, false)
	# über die Weststraße durchs Westtor, dann südlich um den Zaun vom Ewigen Hain auf den Trampelpfad
	var hin: Array = [Vector3(-57, 0, 270), Vector3(-62, 0, 270), Vector3(-66, 0, 270), Vector3(-70, 0, 270), Vector3(-73, 0, 270.5), Vector3(-75, 0, 275), Vector3(-74.8, 0, 280), Vector3(-74.8, 0, 285), Vector3(-78, 0, 289.5), Vector3(-84, 0, 291.5)]
	var r := 98.0
	while r <= WALD_R:
		hin.append(_rund(r, main.trail_angle(PFAD, r)))
		r += 2.0
	_folge(hin)
	# Tropfen: ein Stück rechts, dann links herum um den Holzstoß, wieder rechts und auf dem Pfad zurück
	_bogen(SCHLEIFE, -60.0)
	_bogen(SCHLEIFE, 150.0)
	laden = n() - 1
	mitte = ort(laden) * Vector3(-SCHLEIFE, 0, 0)
	_bogen(SCHLEIFE, 150.0)
	_bogen(SCHLEIFE, -60.0)
	var her: Array = []
	r = WALD_R - 2.0
	while r >= 98.0:
		her.append(_rund(r, main.trail_angle(PFAD, r)))
		r -= 2.0
	her += [Vector3(-84, 0, 291.5), Vector3(-79, 0, 290), Vector3(-76, 0, 285), Vector3(-75.8, 0, 280), Vector3(-75.8, 0, 276), Vector3(-74.5, 0, 272.3), Vector3(-71, 0, 270)] + range(-67, -24, 3).map(func(a): return Vector3(a, 0, 270)) + [Vector3(-23, 0, 271)]
	# über den Dorfplatz bis vor den Holzhof
	var hof := LP.ort("Holzhof") - LP.MITTE
	var vor_hof := atan2(hof.z, hof.x)
	her += _kreis(PLATZ_B, deg_to_rad(158.0), vor_hof)
	_folge(her)
	abladen = n() - 1
	# weiter auf die Oststraße, über den Ringweg heim und rückwärts auf den Parkplatz
	var heim: Array = _kreis(PLATZ_B, vor_hof, deg_to_rad(26.0))
	heim += [Vector3(21.5, 0, 273.5), Vector3(26, 0, 270.3), Vector3(30, 0, 270), Vector3(34, 0, 270), Vector3(38, 0, 270), Vector3(42, 0, 270), Vector3(46, 0, 270)]
	heim += _kreis(LP.RING_R, deg_to_rad(8.0), deg_to_rad(192.0))
	_folge(heim)
	_bogen(-9.0, 42.0)
	_bogen(-9.0, -42.0)
	_bogen(-3.0, 0.0)
	_hin(p, w0, 16.0)
	tempo.resize(n())
	for i in n():
		var kr := absf(wrapf(ry[mini(i + 1, n() - 1)] - ry[i], -PI, PI)) / SCHRITT
		tempo[i] = minf(V_ZURUECK if rueck[i] else V_VOR, sqrt(4.0 / maxf(kr, 0.001)))
		if i in [laden, abladen, n() - 1] or rueck[mini(i + 1, n() - 1)] != rueck[i]:
			tempo[i] = 0.5
	for i in range(n() - 2, -1, -1):
		tempo[i] = minf(tempo[i], sqrt(tempo[i + 1] * tempo[i + 1] + 2.0 * 2.5 * SCHRITT))


## Runde 225: streift der Laster hier vorbei? (Zellen von 1 m, alles bis 2,2 m neben der Linie)
static func streift(main: Node, p: Vector3) -> bool:
	if zellen.is_empty():
		bereit(main)
		for i in n():
			for dx in range(-3, 4):
				for dz in range(-3, 4):
					var q := Vector2i(roundi(x[i]) + dx, roundi(z[i]) + dz)
					if Vector2(q).distance_to(Vector2(x[i], z[i])) < BREIT:
						zellen[q] = true
	return zellen.has(Vector2i(roundi(p.x), roundi(p.z)))


static func _rund(r: float, a: float) -> Vector3:
	return LP.MITTE + Vector3(cos(a), 0, sin(a)) * r


## Punkte auf einem Kreis ums Lagerfeuer, alle drei Meter einer
static func _kreis(r: float, von: float, bis: float) -> Array:
	var k := maxi(1, ceili(absf(bis - von) * r / 3.0))
	return range(k + 1).map(func(i): return _rund(r, lerpf(von, bis, float(i) / k)))


static func _punkt(p: Vector3, w: float, zurueck: bool) -> void:
	x.append(p.x)
	z.append(p.z)
	ry.append(w)
	rueck.append(int(zurueck))


## Gerade (grad 0, m = Länge) oder Bogen (m = Radius, grad > 0 dreht nach links). m < 0 = rückwärts
static func _bogen(m: float, grad: float) -> void:
	var weit := absf(m) if grad == 0.0 else absf(m * deg_to_rad(grad))
	var k := maxi(1, ceili(weit / SCHRITT))
	for i in k:
		var w := ry[-1] + deg_to_rad(grad) / k * 0.5
		var p := Vector3(x[-1], 0, z[-1]) + Basis(Vector3.UP, w) * Vector3(0, 0, -signf(m) * weit / k)
		_punkt(p, w + deg_to_rad(grad) / k * 0.5, m < 0.0)


## Vorwärts den Punkten nach, bis der letzte erreicht ist
static func _folge(pkt: Array) -> void:
	var i := 0
	for _j in 4000:
		var p := Vector3(x[-1], 0, z[-1])
		while i < pkt.size() - 1 and p.distance_to(pkt[i]) < VORAUS:
			i += 1
		var zu: Vector3 = Basis(Vector3.UP, -ry[-1]) * (pkt[i] - p)
		if i == pkt.size() - 1 and zu.z > -SCHRITT * 0.5:
			return
		var kr := clampf(-2.0 * zu.x / maxf(1.0, zu.length_squared()), -1.0 / R, 1.0 / R)
		if absf(kr) < 0.0001:
			_bogen(SCHRITT, 0.0)
		else:
			_bogen(1.0 / absf(kr), rad_to_deg(kr * SCHRITT))


## Die letzten m Meter so verschieben, dass der Laster genau hier steht
static func _hin(p: Vector3, w: float, m: float) -> void:
	var k := mini(n() - 1, int(m / SCHRITT))
	var dx := p.x - x[-1]
	var dz := p.z - z[-1]
	var dw := wrapf(w - ry[-1], -PI, PI)
	for i in k + 1:
		var f := smoothstep(0.0, 1.0, 1.0 - float(i) / k)
		x[-1 - i] += dx * f
		z[-1 - i] += dz * f
		ry[-1 - i] += dw * f
