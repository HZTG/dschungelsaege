extends RefCounted
## Runde 217: die Eisrinne vom Berg ins Wintertal (bobfahrt.gd). Rechnet mit denselben Formeln wie die Straße der Seifenkisten (kistenbahn.gd).
## Der Bob steht bei s Meter und w (Winkel in der Rinne, 0 = unten, + = rechte Wand).

const BAHN := preload("res://kistenbahn.gd")
const HOCH := 58.0
const R := 2.7                 # Halbmesser der Rinne
const AUSLAUF := 26.0
const FEST := [Vector2(6, -300), Vector2(12, -268), Vector2(46, -244), Vector2(74, -212), Vector2(56, -176), Vector2(12, -164), Vector2(-20, -140), Vector2(-8, -106), Vector2(34, -98), Vector2(70, -80), Vector2(64, -50),
	Vector2(42, -32), Vector2(35, -12), Vector2(35, 12)]

static var linie := PackedVector3Array()


static func bauen() -> void:
	if not linie.is_empty():
		return
	var p := BAHN._kurve(FEST)
	var n := p.size()
	var fall := PackedFloat32Array()
	var summe := 0.0
	for i in n:
		summe += smoothstep(3.0, 16.0, i) * (1.0 - smoothstep(n - AUSLAUF - 30.0, n - AUSLAUF, i)) * (1.0 + 0.5 * sin(i * 0.06))
		fall.append(summe)
	var neu := PackedVector3Array()
	for i in n:
		neu.append(Vector3(p[i].x, HOCH - (HOCH - 0.06) * fall[i] / summe, p[i].y))
	linie = neu


static func lang() -> float:
	bauen()
	return linie.size() - 1.0


static func ziel() -> float:
	return lang() - AUSLAUF


static func kurve(s: float) -> float:
	return BAHN.kurve_auf(linie, s)


static func steil(s: float) -> float:
	return -BAHN.richtung_auf(linie, s).y


## Mitte der Rinne, vorne = -Z, ohne Schräglage: die macht der Winkel w
static func lage(s: float, w := 0.0) -> Transform3D:
	var i := clampi(int(s), 0, linie.size() - 2)
	var o := linie[i].lerp(linie[i + 1], clampf(s - i, 0.0, 1.0))
	var b := Basis.looking_at(BAHN.richtung_auf(linie, s), Vector3.UP)
	var flach := 1.0 - 0.85 * smoothstep(linie.size() - 35.0, linie.size() - 15.0, s)
	return Transform3D(b * Basis(Vector3.BACK, w * flach), o + b.x * sin(w) * R + b.y * (1.0 - cos(w)) * R * flach)
