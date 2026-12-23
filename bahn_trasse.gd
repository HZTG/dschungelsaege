extends RefCounted
## Update 172 Trasse der Waldbahn. Die Strecke liegt fest (alle Spieler, alle Welten gleich), gefunden mit --bahnsuche.
## Jeder Buchstabe ist ein Schritt: G geradeaus, L links, R rechts (22,5 Grad). Vor und hinter jedem Abschnitt liegt ein Bahnhof
## (HALT m gerade), am Ende die Kehrschleife. So fährt der Zug immer vorwärts.

const SCHRITT := 4.0
const HALT := 24.0              # gerades Stück im Bahnhof
const R := 9.0                  # Radius der Kehrschleife
const SCHLEIFE := TAU * R * 420.0 / 360.0
const LAGER := [5, 10, 15, 20]  # Rastlager mit Bahnhof (waldzonen.RAST)
const START := [0.0, 0.0, 0]    # x, z, Richtung in 22,5 Grad
const WEGE := ["", "", "", ""]


## Lage nach t (0..1) eines Schritts
static func schritt(art: String, t: float) -> Transform3D:
	if art == "G":
		return Transform3D(Basis(), Vector3(0, 0, -SCHRITT * t))
	return _bogen(1.0 if art == "L" else -1.0, SCHRITT * 16.0 / TAU, TAU / 16.0 * t)


## Bogen nach links (v = 1) oder rechts (v = -1), Winkel w
static func _bogen(v: float, r: float, w: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, v * w), Vector3(v * (cos(w) - 1.0) * r, 0, -sin(w) * r))


## Kehrschleife: 60 Grad links, 300 Grad rechts, 60 Grad links. Danach steht man am selben Punkt und schaut zurück.
static func schleife(m: float) -> Transform3D:
	var w := m / R
	if w <= PI / 3.0:
		return _bogen(1.0, R, w)
	var x := _bogen(1.0, R, PI / 3.0)
	if w <= TAU:
		return x * _bogen(-1.0, R, w - PI / 3.0)
	return x * _bogen(-1.0, R, TAU * 5.0 / 6.0) * _bogen(1.0, R, w - TAU)
