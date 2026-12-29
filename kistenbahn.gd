extends RefCounted
## Runde 215 Seifenkisten: die Strecke vom Kullerberg ins Tal (seifenkiste.gd, kistenwagen.gd). Alles hier ist auf jedem Rechner gleich.
## Eine Linie mit einem Punkt je Meter. Ein Wagen steht bei s Meter vom Start und q Meter neben der Mitte, dazu gibt es eine Abkürzung (ab = true).
## Maße im Raum des Tals (kullertal.M), der Zielplatz liegt bei 0, 0.

const START_Y := 74.0
const ZIEL_Y := 0.12
const AUSLAUF := 34.0          # hinter der Ziellinie rollt man aus
const BREIT := 4.1             # so weit darf man zur Seite
const BREIT_AB := 1.7
const FEST := [Vector2(-14, -400), Vector2(-12, -366), Vector2(18, -334), Vector2(60, -318), Vector2(84, -286), Vector2(62, -252), Vector2(16, -240), Vector2(-34, -238), Vector2(-74, -214), Vector2(-74, -174),
	Vector2(-34, -150), Vector2(18, -148), Vector2(60, -130), Vector2(68, -94), Vector2(36, -68), Vector2(-6, -62), Vector2(-26, -40), Vector2(-14, -14), Vector2(-6, 14)]

static var linie := PackedVector3Array()
static var ab_linie := PackedVector3Array()
static var ab_von := 0.0       # auf der Hauptstrecke
static var ab_bis := 0.0


static func _kurve(p: Array) -> PackedVector2Array:
	var c := Curve2D.new()
	c.bake_interval = 0.5
	for i in p.size():
		var t: Vector2 = (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]) / 6.0
		c.add_point(p[i], -t, t)
	var out := PackedVector2Array()
	for k in int(c.get_baked_length()) + 1:
		out.append(c.sample_baked(k))
	return out


static func bauen() -> void:
	if not linie.is_empty():
		return
	var p := _kurve(FEST)
	var n := p.size()
	var fall := PackedFloat32Array()
	var summe := 0.0
	for i in n:
		var f := smoothstep(4.0, 22.0, i) * (1.0 - smoothstep(n - AUSLAUF - 34.0, n - AUSLAUF, i)) * (1.0 + 0.55 * sin(i * 0.047 + 0.6))
		summe += f
		fall.append(summe)
	var neu := PackedVector3Array()
	for i in n:
		neu.append(Vector3(p[i].x, START_Y - (START_Y - ZIEL_Y) * fall[i] / summe, p[i].y))
	linie = neu
	# Abkürzung: verlässt die Straße nach innen und kommt weiter unten wieder dazu
	ab_von = 290.0
	ab_bis = 428.0
	var a := lage(ab_von, -2.6).origin
	var a2 := lage(ab_von + 14.0, -5.4).origin
	var b := lage(ab_bis, -2.4).origin
	var b2 := lage(ab_bis - 14.0, -5.2).origin
	var q := _kurve([Vector2(a.x, a.z), Vector2(a2.x, a2.z), Vector2(b2.x, b2.z), Vector2(b.x, b.z)])
	var ab := PackedVector3Array()
	for i in q.size():
		var u := float(i) / (q.size() - 1)
		ab.append(Vector3(q[i].x, lerpf(a.y, b.y, u) + 0.05 * sin(u * PI), q[i].y))
	ab_linie = ab


static func lang() -> float:
	bauen()
	return linie.size() - 1.0


static func ziel() -> float:
	return lang() - AUSLAUF


static func ab_lang() -> float:
	return ab_linie.size() - 1.0


static func weg(ab: bool) -> PackedVector3Array:
	bauen()
	return ab_linie if ab else linie


static func richtung(s: float, ab := false) -> Vector3:
	return richtung_auf(weg(ab), s)


## Auf irgendeiner Linie mit einem Punkt je Meter (auch bobbahn.gd)
static func richtung_auf(p: PackedVector3Array, s: float) -> Vector3:
	var i := clampi(int(s), 0, p.size() - 2)
	var r0 := p[mini(i + 2, p.size() - 1)] - p[maxi(i - 2, 0)]
	var r1 := p[mini(i + 3, p.size() - 1)] - p[maxi(i - 1, 0)]
	return r0.normalized().lerp(r1.normalized(), clampf(s - i, 0.0, 1.0)).normalized()


## Krümmung je Meter, + = Kurve nach links
static func kurve(s: float, ab := false) -> float:
	return kurve_auf(weg(ab), s)


static func kurve_auf(p: PackedVector3Array, s: float) -> float:
	var a := richtung_auf(p, s - 2.0)
	var b := richtung_auf(p, s + 4.0)
	return wrapf(atan2(-b.x, -b.z) - atan2(-a.x, -a.z), -PI, PI) / 6.0


static func steil(s: float, ab := false) -> float:
	return -richtung(s, ab).y


static func breit(ab: bool) -> float:
	return BREIT_AB if ab else BREIT


## Ort und Richtung auf der Straße, vorne = -Z. In Kurven liegt sie schräg
static func lage(s: float, q := 0.0, ab := false) -> Transform3D:
	var p := ab_linie if ab else linie
	var i := clampi(int(s), 0, p.size() - 2)
	var o := p[i].lerp(p[i + 1], clampf(s - i, 0.0, 1.0))
	var r := richtung(s, ab)
	var b := Basis.looking_at(r, Vector3.UP) * Basis(Vector3.BACK, clampf(kurve(s, ab) * 7.0, -0.2, 0.2))
	return Transform3D(b, o + b.x * q)


## Wie weit ist man insgesamt? (auch auf der Abkürzung)
static func fortschritt(s: float, ab: bool) -> float:
	return lerpf(ab_von, ab_bis, clampf(s / ab_lang(), 0.0, 1.0)) if ab else s


# ---------------------------------------------------------------- Was auf der Straße steht

const TAGE := ["Hühner-Tag", "Seifen-Tag", "Fässer-Tag", "Pilz-Tag"]
const TAG_ART := ["HiHuhn", "HiSchaum", "KuFass", "HiPilz"]
const SCHANZEN := [150.0, 402.0, 560.0]
## Art: [halbe Breite, halbe Länge, Höhe]
const MASS := {"HiHuhn": [0.5, 0.6, 0.9], "HiKapi": [0.75, 1.2, 1.1], "HiHeu": [0.75, 0.75, 1.2], "HiPilz": [1.0, 1.0, 1.1], "HiSeife": [0.95, 0.9, 1.5], "HiPfuetze": [1.5, 1.6, 0.3], "HiSchaum": [1.3, 1.4, 0.4], "HiSchanze": [2.1, 0.8, 0.6], "KuFass": [0.6, 0.65, 1.1]}


## Bei jedem gleich, jeden Camp-Tag anders: [{a: Art, s, q, ab, z: Zufall}]
static func dinge(tag: int) -> Array:
	bauen()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7700 + tag
	var out := []
	for s in SCHANZEN:
		out.append({"a": "HiSchanze", "s": s, "q": rng.randf_range(-1.6, 1.6), "ab": false, "z": 0.0})
	var reihe := ["HiSeife", "HiKapi", "HiSeife", "HiPfuetze", "HiHeu", "HiSchaum", TAG_ART[tag % 4], "HiSeife", "HiHuhn", TAG_ART[tag % 4]]
	var s := 48.0
	var i := 0
	while s < ziel() - 14.0:
		if not SCHANZEN.any(func(x): return absf(x - s) < 15.0) and not absf(s - ab_von - 6.0) < 9.0 and not absf(s - ab_bis - 4.0) < 9.0:
			var a: String = reihe[i % reihe.size()]
			var q := rng.randf_range(-3.0, 3.0)
			out.append({"a": a, "s": s, "q": q, "ab": false, "z": rng.randf() * TAU})
			if a == "HiHeu":   # immer eine Lücke zum Durchfahren
				out.append({"a": a, "s": s, "q": q + (1.5 if q < 0.0 else -1.5), "ab": false, "z": 0.0})
			i += 1
		s += rng.randf_range(13.0, 19.0)
	for e in [["HiSeife", 0.3, 0.6], ["HiPfuetze", 0.52, -1.1], ["HiSeife", 0.72, -0.6]]:
		out.append({"a": e[0], "s": ab_lang() * e[1], "q": e[2], "ab": true, "z": 0.0})
	return out


## Hühner laufen hin und her, Fässer kullern quer. t = Zeit seit dem Start, für alle gleich
static func quer(e: Dictionary, t: float) -> float:
	if e.a == "HiHuhn":
		return clampf(e.q + 1.5 * sin(t * 0.9 + e.z), -3.6, 3.6)
	if e.a == "KuFass":
		return 3.3 * sin(t * 0.75 + e.z)
	return e.q
