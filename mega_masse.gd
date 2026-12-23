extends RefCounted
## Update 185: Maße vom Mega-Baum. Gleiche Zahlen wie in art/mega_basis.py. Winkel w: 0 = vorne (zum Camp), Höhe in Metern.

const HOEHE := 170.0
const DICK := 16.0
const ETAGE := [0.0, 26.0, 52.0, 84.0, 118.0]
const NAMEN := ["Wurzelhöhle", "Harzkammer", "Stadt der Tiere", "Ast-Wald", "Krone"]
const PROFIL := [Vector2(0, 16.5), Vector2(4, 14.8), Vector2(10, 13.7), Vector2(20, 13.0), Vector2(30, 12.9), Vector2(42, 13.3), Vector2(52, 14.9), Vector2(62, 15.5), Vector2(72, 14.2), Vector2(82, 12.3),
	Vector2(96, 11.0), Vector2(110, 10.0), Vector2(120, 9.2), Vector2(130, 7.6), Vector2(145, 5.0), Vector2(158, 2.6), Vector2(166, 0.7)]
const INNEN := [Vector2(0, 12.3), Vector2(10, 11.4), Vector2(26, 10.6), Vector2(46, 10.9), Vector2(54, 12.4), Vector2(62, 12.7), Vector2(71, 11.4), Vector2(76, 8.0), Vector2(79.5, 0.4)]
## Weg von Etage k nach k + 1: [Höhe unten, Höhe oben, Startwinkel, Drehung]
const WEG := [[0.0, 26.0, 150.0, 450.0], [26.0, 52.0, 280.0, 420.0], [52.0, 84.0, 200.0, 360.0], [84.0, 118.0, 60.0, 400.0]]
const KORB_W := 40.0
const KORB_R := 22.0
const AST := 285.0               # Richtung vom Riesenast
const ASTBAUM := [Vector2(21, -2.6), Vector2(24, 2.7), Vector2(28, -1.2), Vector2(31, 3.0), Vector2(33.5, -3.0), Vector2(37, 1.0), Vector2(40, -2.6), Vector2(42, 2.8), Vector2(46, -0.4), Vector2(50, -2.0)]
const SPALT := [75.0, 110.0, 145.0, 257.0]
const HEIME := [72.0, 98.0, 124.0, 150.0, 228.0, 252.0, 6.0, 174.0]
const LIEG_W := 83.0             # dahin fällt er
const LIEG_AB := 24.0


static func lese(k: Array, h: float) -> float:
	if h <= k[0].x:
		return k[0].y
	for i in k.size() - 1:
		if h <= k[i + 1].x:
			return lerpf(k[i].y, k[i + 1].y, (h - k[i].x) / (k[i + 1].x - k[i].x))
	return k[-1].y


static func aussen(h: float) -> float:
	return lese(PROFIL, h)


static func innen(h: float) -> float:
	return lese(INNEN, h)


static func P(w: float, r: float, h := 0.0) -> Vector3:
	return Vector3(sin(deg_to_rad(w)) * r, h, -cos(deg_to_rad(w)) * r)


## quer zum Winkel, in Richtung wachsender Winkel
static func quer(w: float) -> Vector3:
	return Vector3(cos(deg_to_rad(w)), 0, sin(deg_to_rad(w)))


## Punkt auf dem Weg k bei t 0..1; seite -1 innerer Rand, 0 Mitte, 1 äußerer Rand
static func auf_weg(k: int, t: float, seite := 0.0) -> Vector3:
	var g: Array = WEG[k]
	var h := lerpf(g[0], g[1], t)
	var a := innen(h) - 3.3 if k < 2 else aussen(h) * 1.02
	var b := innen(h) - 0.1 if k < 2 else aussen(h) * 1.1 + 3.3
	return P(float(g[2]) + float(g[3]) * t, lerpf(a, b, 0.5 + 0.5 * seite), h)


static func auf_ast(i: int) -> Vector3:
	return P(AST, ASTBAUM[i].x, ETAGE[3]) + quer(AST) * ASTBAUM[i].y


## In welcher Etage ist diese Höhe? (auch auf dem Weg dorthin zählt die untere)
static func etage(h: float) -> int:
	var e := 0
	for i in ETAGE.size():
		if h > ETAGE[i] - 1.2:
			e = i
	return e


## Abstand von p (Welt, flach) zur Mittellinie des Streifens, auf den der Baum fällt. Der Baum schaut zum Camp (Welt +Z)
static func streifen_ab(p: Vector3, mega: Vector3) -> float:
	var hin := -P(LIEG_W, 1.0)
	var d := Vector3(p.x - mega.x, 0, p.z - mega.z)
	return (d - hin * clampf(d.dot(hin), 0.0, 185.0)).length()
