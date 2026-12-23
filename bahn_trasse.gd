extends RefCounted
## Update 172 Trasse der Waldbahn. Die Strecke liegt fest (alle Spieler, alle Welten gleich), gefunden mit --bahnsuche.
## Jeder Buchstabe ist ein Schritt: G geradeaus, L links, R rechts (22,5 Grad). Vor und hinter jedem Abschnitt liegt ein Bahnhof
## (HALT m gerade), am Ende die Kehrschleife. So fährt der Zug immer vorwärts.

const SCHRITT := 4.0
const HALT := 24.0              # gerades Stück im Bahnhof
const R := 9.0                  # Radius der Kehrschleife
const SCHLEIFE := TAU * R * 420.0 / 360.0
const LAGER := [5, 10]          # Rastlager mit Bahnhof (waldzonen.RAST). Bis 15 wären es 1,4 km mehr, das zieht sich nur
const START := [-87.22, 213.36, 1]    # x, z, Richtung in 22,5 Grad
const WEGE := [
	"RRRGGGGGLGLGGGG",
	"LLLGGGGGGLLGGGGGGGLGGRRRGGGGGGGGGLLGRGGGGGGGGGGGLLGRRGGLLGRRGGGGGGLGRGGGLGLGRRGGLGGGGGLGGGRRGGGGGLLGLGGGGGGRGGRGRGGLGGGGGGGGGGLGGRGLGGRRGGG",
]
const STUECK := 48.0            # so lang ist ungefähr ein Bau-Stück
const ZUG_MITTE := 6.0          # so weit steht die Lok beim Halten vor der Mitte des Bahnsteigs
const STEIG := Vector3(2.7, 0, 0)  # Bahnsteig, von der Gleismitte aus (Richtung Wald rechts)
const TAFEL := Vector3(2.9, 0, 0)
const TURM := Vector3(-3.5, 0, 3.0)

static var lagen: Array[Transform3D] = []
static var arten := ""
static var enden := PackedFloat32Array()  # Meter auf der Hauptstrecke: Ende des Bahnhofs 0 (Camp), 1 ...
static var stuecke: Array = []            # {art: h Hauptstrecke, e Schleife am Ende, c Schleife am Camp, a, b, i: Abschnitt}


static func bereit() -> void:
	if not lagen.is_empty():
		return
	var halt := "G".repeat(int(HALT / SCHRITT))
	arten = halt
	enden = [HALT]
	for w: String in WEGE:
		arten += w + halt
		enden.append(arten.length() * SCHRITT)
	var x := Transform3D(Basis(Vector3.UP, START[2] * TAU / 16.0), Vector3(START[0], 0, START[1]))
	for k in arten.length():
		lagen.append(x)
		x = x * schritt(arten[k], 1.0)
	for i in WEGE.size():
		var von := 0.0 if i == 0 else enden[i]
		_teilen("h", von, enden[i + 1], i)
		_teilen("e", 0.0, SCHLEIFE, i)
		if i == 0:
			_teilen("c", 0.0, SCHLEIFE, i)


static func _teilen(art: String, a: float, b: float, i: int) -> void:
	var n := maxi(1, roundi((b - a) / STUECK))
	for k in n:
		stuecke.append({"art": art, "a": lerpf(a, b, float(k) / n), "b": lerpf(a, b, float(k + 1) / n), "i": i})


## So viele Bau-Stücke gehören zu den ersten n Abschnitten
static func stuecke_bis(n: int) -> int:
	return stuecke.filter(func(s): return s.i < n).size()


static func haupt(m: float) -> Transform3D:
	var k := clampi(int(m / SCHRITT), 0, lagen.size() - 1)
	return lagen[k] * schritt(arten[k], m / SCHRITT - k)


static func _um(x: Transform3D) -> Transform3D:
	return x * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)


## Lage auf einem Bau-Stück, m wie a und b
static func auf_stueck(s: Dictionary, m: float) -> Transform3D:
	match s.art:
		"e": return haupt(enden[s.i + 1]) * schleife(m)
		"c": return _um(haupt(0.0)) * schleife(m)
	return haupt(m)


## Der ganze Rundkurs mit n fertigen Abschnitten: hin, Schleife, zurück, Schleife am Camp
static func rund(n: int) -> float:
	return 2.0 * (enden[n] + SCHLEIFE)


static func lage(s: float, n: int) -> Transform3D:
	s = fposmod(s, rund(n))
	var l := enden[n]
	if s < l:
		return haupt(s)
	if s < l + SCHLEIFE:
		return haupt(l) * schleife(s - l)
	if s < 2.0 * l + SCHLEIFE:
		return _um(haupt(2.0 * l + SCHLEIFE - s))
	return _um(haupt(0.0)) * schleife(s - 2.0 * l - SCHLEIFE)


## Hier hält der Zug: [Stelle auf dem Rundkurs, Bahnhof (0 = Camp)]
static func halte(n: int) -> Array:
	var h := []
	for i in range(1, n + 1):
		h.append([enden[i] - HALT * 0.5 + ZUG_MITTE, i])
	for i in range(n - 1, -1, -1):
		h.append([2.0 * enden[n] + SCHLEIFE - enden[i] + HALT * 0.5 + ZUG_MITTE, i])
	return h


## Mitte des Bahnhofs i, Richtung Wald
static func bahnhof(i: int) -> Transform3D:
	return haupt(enden[i] - HALT * 0.5)


## [Mitte, Radius] von allem, was frei bleiben muss (ohne die Dicke der Stämme)
static func kreise() -> Array:
	bereit()
	var a := []
	for s in stuecke:
		var m: float = s.a
		while m <= s.b:
			a.append([auf_stueck(s, m).origin, 1.9])
			m += 2.0
		a.append([auf_stueck(s, s.a) * TAFEL, 1.4])
	for i in enden.size():
		for z in [-5.0, -2.5, 0.0, 2.5, 5.0]:
			a.append([bahnhof(i) * (STEIG + Vector3(0, 0, z)), 1.8])
	a.append([bahnhof(0) * TURM, 1.7])
	return a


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
