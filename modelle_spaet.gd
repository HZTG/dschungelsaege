extends RefCounted
## Runde 219: Modelle der dreizehn neuen Orte in Zone 13 bis 25 (spaetort.gd), alle aus baukasten.gd gebaut, ohne Datei.
## Tiere stehen auf zwei Beinen und bestehen aus vier Netzen: "t_<Art>_rumpf", "_kopf" (Hals im Ursprung), "_arm" (Schulter im Ursprung, hängt).
## Alles andere heißt "d_<Ding>". Vorne ist -Z.

const B := preload("res://baukasten.gd")
## c Fell, b Bauch, a Arme und Füße, k Kopf, n Nase, o Ohrform, s Schnauze
const TIERE := {
	"panda": {"c": "f4f1e8", "b": "ffffff", "a": "2b2a30", "n": "1f1d22", "o": "rund", "oc": "2b2a30", "s": "kurz", "dick": 1.25},
	"igel": {"c": "a87a52", "b": "f0dcb8", "a": "8a6040", "k": "e8cfa4", "n": "2a1c16", "o": "klein", "oc": "a87a52", "s": "spitz"},
	"sala": {"c": "2e2b33", "b": "f6c52e", "a": "2e2b33", "n": "2e2b33", "o": "", "s": "breit"},
	"frosch": {"c": "63b244", "b": "e4f0a4", "a": "4f9836", "n": "3f7d2a", "o": "augen", "s": "breit"},
	"schwein": {"c": "f2a3ae", "b": "f9c4c8", "a": "e68d9b", "n": "d97486", "o": "spitz", "oc": "e68d9b", "s": "ruessel", "dick": 1.2},
	"kraehe": {"c": "35334a", "b": "4a4764", "a": "26243a", "n": "e8a83a", "o": "", "s": "schnabel"},
	"maulwurf": {"c": "5a4a63", "b": "7b6885", "a": "f0a49a", "n": "f08a86", "o": "", "s": "spitz", "dick": 1.15},
	"murmel": {"c": "a9743f", "b": "e5c08a", "a": "8a5a2e", "n": "33221a", "o": "klein", "oc": "8a5a2e", "s": "kurz", "dick": 1.2},
	"maus": {"c": "b9b4bd", "b": "f5f0ea", "a": "e8a9a4", "n": "e57f86", "o": "gross", "oc": "b9b4bd", "s": "spitz"},
	"ziege": {"c": "e9b22e", "b": "f7d25a", "a": "d1931c", "n": "b67a14", "o": "haengt", "oc": "d1931c", "s": "lang"},
	"ziegew": {"c": "efe9dd", "b": "ffffff", "a": "8a7a68", "n": "5a4a40", "o": "haengt", "oc": "d8cdb9", "s": "lang"},
	"eule": {"c": "8a5f3c", "b": "e9cf9e", "a": "6f4a2c", "n": "eda53a", "o": "feder", "oc": "6f4a2c", "s": "schnabel", "dick": 1.3},
	"eule2": {"c": "7c8aa6", "b": "e6ebf2", "a": "5f6c88", "n": "eda53a", "o": "feder", "oc": "5f6c88", "s": "schnabel", "dick": 1.2},
	"spieler": {"c": "c98c54", "b": "f6e2bd", "a": "f0b9a0", "n": "e57f86", "o": "gross", "oc": "c98c54", "s": "spitz"},
	"esel": {"c": "8f939e", "b": "d9dbe0", "a": "5e616b", "n": "d9dbe0", "o": "lang", "oc": "8f939e", "s": "lang"},
	"dachs": {"c": "6f7078", "b": "35527e", "a": "2b3f63", "k": "f3f0ea", "n": "26242a", "o": "klein", "oc": "2c2b31", "s": "spitz", "dick": 1.25},
	"baer": {"c": "8a5630", "b": "d9a873", "a": "6d4224", "n": "2a1c16", "o": "rund", "oc": "6d4224", "s": "kurz", "dick": 1.35},
}
const HAEUSER := 7
static var _da := {}


static func netz(nm: String) -> ArrayMesh:
	if not _da.has(nm):
		_da[nm] = _bauen(nm).mesh(nm)
	return _da[nm]


## Alles, was sich nie bewegt, als ein Netz: [[Name, Lage], ...]
static func fest(teile: Array) -> ArrayMesh:
	var b := B.new()
	for t in teile:
		var q := _bauen(t[0])
		var gerade: Basis = t[1].basis.orthonormalized()
		for i in q.ecken.size():
			b.ecken.append(t[1] * q.ecken[i])
			b.norm.append(gerade * q.norm[i])
		b.farben.append_array(q.farben)
	return b.mesh("fest")


static func _bauen(nm: String) -> B:
	var b := B.new(hash(nm) % 9999)
	var t := nm.split("_")
	if t[0] == "t":
		_tier(b, t[1], t[2])
	else:
		_ding(b, t[1], t[2].to_int() if t.size() > 2 else 0)
	return b


# ---------------------------------------------------------------- Tiere

static func _tier(b: B, art: String, teil: String) -> void:
	var t: Dictionary = TIERE[art]
	var c := B.f(t.c)
	var a := B.f(t.a)
	match teil:
		"rumpf":
			_rumpf(b, art, t, c, a)
		"arm":
			b.rohr([Vector3.ZERO, Vector3(0, -0.24, -0.02), Vector3(0, -0.44, -0.06)], [0.1, 0.085, 0.075], 7, a if art in ["panda", "kraehe", "dachs"] else (B.f("f7f4ee") if art == "maus" else c))
			b.kugel(Vector3(0, -0.5, -0.07), 0.11, a, 7, 4)
		"kopf":
			_kopf(b, art, t, c)


static func _rumpf(b: B, art: String, t: Dictionary, c: Color, a: Color) -> void:
	var d: float = t.get("dick", 1.0)
	for s in [-1.0, 1.0]:
		b.kugel(Vector3(0.17 * s * d, 0.08, -0.07), 0.13, a, 7, 4, Vector3(1.0, 0.75, 1.5))
		b.rohr([Vector3(0.16 * s * d, 0.1, 0), Vector3(0.15 * s * d, 0.34, 0)], [0.12, 0.14], 7, a)
	b.loft([B.ring(Vector3(0, 0.2, 0.0), 0.24 * d, 10), B.ring(Vector3(0, 0.42, 0.0), 0.34 * d, 10), B.ring(Vector3(0, 0.72, 0), 0.29 * d, 10), B.ring(Vector3(0, 1.0, 0), 0.17, 10)], c)
	b.kugel(Vector3(0, 0.5, -0.13 * d), 0.25 * d, B.f(t.b), 9, 5, Vector3(0.9, 1.15, 0.86))
	match art:
		"igel":
			_stacheln(b, Vector3(0, 0.6, 0.12), 0.32, 34)
			b.loft([B.ring(Vector3(0, 0.36, -0.01), 0.375, 10), B.ring(Vector3(0, 0.72, -0.01), 0.325, 10)], B.f("ff8a1e"), false, false)
			b.loft([B.ring(Vector3(0, 0.5, -0.01), 0.375, 10), B.ring(Vector3(0, 0.57, -0.01), 0.365, 10)], B.f("f7f7e0"), false, false)
		"sala", "murmel":
			b.rohr([Vector3(0, 0.3, 0.25), Vector3(0, 0.12, 0.55), Vector3(0.1, 0.1, 0.9), Vector3(0.25, 0.16, 1.15)], [0.17, 0.13, 0.08, 0.02] if art == "sala" else [0.14, 0.16, 0.14, 0.05], 7, c)
			if art == "sala":
				for i in 9:
					var w := 0.9 + i * 0.55
					b.kugel(Vector3(cos(w) * 0.28, 0.35 + 0.06 * (i % 4) * 1.6, sin(w) * 0.28), 0.075, B.f("f6c52e"), 6, 4, Vector3(1, 0.8, 1))
				b.loft([B.ring(Vector3(0, 0.24, 0), 0.31, 10), B.ring(Vector3(0, 0.45, 0), 0.37, 10)], B.f("fbf7ee"), false, false)
		"schwein", "frosch":   # Handtuch um den Bauch
			b.loft([B.ring(Vector3(0, 0.22, 0), 0.32 * d, 10), B.ring(Vector3(0, 0.48, 0), 0.38 * d, 10)], B.f("5fb8d8") if art == "frosch" else B.f("f7f2e4"), false, false)
			b.loft([B.ring(Vector3(0, 0.27, 0), 0.34 * d, 10), B.ring(Vector3(0, 0.32, 0), 0.355 * d, 10)], B.f("ffffff") if art == "frosch" else B.f("d8475a"), false, false)
		"kraehe":
			b.kiste(Vector3(0, 0.36, 0.42), Vector3(0.34, 0.06, 0.5), a, Vector3(0.5, 0, 0))
			b.kiste(Vector3(0, 0.88, -0.2), Vector3(0.24, 0.1, 0.06), B.f("fbf7ee"), Vector3(-0.3, 0, 0))
			b.kiste(Vector3(0, 0.86, -0.24), Vector3(0.09, 0.09, 0.05), B.f("d23b3b"), Vector3(-0.3, 0, 0.78))
		"maulwurf":   # weißer Kittel
			b.loft([B.ring(Vector3(0, 0.2, 0.02), 0.36 * d, 10), B.ring(Vector3(0, 0.45, 0.02), 0.37 * d, 10), B.ring(Vector3(0, 0.78, 0.01), 0.3 * d, 10), B.ring(Vector3(0, 0.98, 0), 0.2, 10)], B.f("f7f9fb"), false, false)
			for i in 3:
				b.kugel(Vector3(0, 0.36 + 0.17 * i, -0.43 + 0.03 * i), 0.03, B.f("4a90c8"), 6, 3)
		"maus":   # weißer Anzug, schwarzer Gürtel
			b.loft([B.ring(Vector3(0, 0.14, 0), 0.3, 10), B.ring(Vector3(0, 0.45, 0), 0.37, 10), B.ring(Vector3(0, 0.75, 0), 0.32, 10), B.ring(Vector3(0, 0.95, 0), 0.2, 10)], B.f("fbfaf4"), false, false)
			b.loft([B.ring(Vector3(0, 0.4, 0), 0.385, 10), B.ring(Vector3(0, 0.49, 0), 0.38, 10)], B.f("26242a"), false, false)
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(0.08 * s, 0.3, -0.39), Vector3(0.06, 0.24, 0.03), B.f("26242a"), Vector3(0, 0, 0.25 * s))
				b.kiste(Vector3(0.08 * s, 0.74, -0.3), Vector3(0.05, 0.34, 0.04), B.f("d9d4c8"), Vector3(-0.25, 0, 0.5 * s))
			b.rohr([Vector3(0, 0.2, 0.3), Vector3(0.1, 0.08, 0.7), Vector3(0.35, 0.2, 0.9)], [0.035, 0.03, 0.02], 5, B.f("e8a9a4"))
		"eule", "eule2":
			for i in 6:
				b.kiste(Vector3(0.13 * ((i % 3) - 1), 0.42 + 0.16 * (i / 3), -0.42), Vector3(0.07, 0.05, 0.05), c, Vector3(0, 0, 0.78))
		"esel", "ziege", "ziegew":
			b.rohr([Vector3(0, 0.5, 0.3), Vector3(0, 0.35, 0.48), Vector3(0, 0.15, 0.5)], [0.04, 0.03, 0.06], 5, a)
		"dachs":   # Uniform
			b.loft([B.ring(Vector3(0, 0.19, 0), 0.34 * d, 10), B.ring(Vector3(0, 0.45, 0), 0.39 * d, 10), B.ring(Vector3(0, 0.78, 0), 0.31 * d, 10), B.ring(Vector3(0, 0.99, 0), 0.2, 10)], B.f("35527e"), false, false)
			b.loft([B.ring(Vector3(0, 0.36, 0), 0.395 * d, 10), B.ring(Vector3(0, 0.44, 0), 0.4 * d, 10)], B.f("2a1f1a"), false, false)
			b.kiste(Vector3(0, 0.4, -0.5), Vector3(0.14, 0.12, 0.04), B.f("f0c33a"))
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(0.3 * s, 0.95, 0), Vector3(0.24, 0.05, 0.2), B.f("f0c33a"), Vector3(0, 0, -0.35 * s))
				for i in 2:
					b.kugel(Vector3(0.1 * s, 0.58 + 0.16 * i, -0.46 + 0.06 * i), 0.03, B.f("f0c33a"), 6, 3)
			b.kiste(Vector3(0.2, 0.76, -0.33), Vector3(0.13, 0.1, 0.03), B.f("e05a3a"), Vector3(-0.2, -0.4, 0))


static func _stacheln(b: B, m: Vector3, r: float, n: int) -> void:
	for i in n:
		var y := -0.6 + 1.5 * float(i) / n
		var w := i * 2.4
		var v := Vector3(cos(w), y, absf(sin(w)) * 0.9 + 0.25).normalized()
		var p := m + v * r * 0.8
		var q := Vector3(-v.z, 0, v.x).normalized() * 0.07
		var h := v.cross(q).normalized() * 0.07
		var sp := m + v * (r + 0.17)
		var fa := B.f("5a3d2a") if i % 3 else B.f("76543a")
		for e in [[q, h], [h, -q], [-q, -h], [-h, q]]:
			b.tri(p + e[0], p + e[1], sp, fa, m)


static func _kopf(b: B, art: String, t: Dictionary, c: Color) -> void:
	var k := B.f(t.k) if t.has("k") else c
	var oc := B.f(t.get("oc", t.c))
	var n := B.f(t.n)
	var m := Vector3(0, 0.27, 0)
	b.kugel(m, 0.33, k, 11, 7, Vector3(1.08, 0.98, 0.98))
	var auge := 0.095
	var ay := 0.36
	var ax := 0.135
	match t.s:
		"kurz":
			b.kugel(Vector3(0, 0.17, -0.3), 0.15, B.f(t.b), 8, 5, Vector3(1.15, 0.8, 0.8))
			b.kugel(Vector3(0, 0.24, -0.42), 0.055, n, 7, 4, Vector3(1.3, 0.8, 0.8))
			b.kiste(Vector3(0, 0.12, -0.41), Vector3(0.12, 0.02, 0.03), B.f("3a2420"))
		"spitz":
			b.rohr([Vector3(0, 0.2, -0.2), Vector3(0, 0.17, -0.42), Vector3(0, 0.18, -0.56)], [0.18, 0.1, 0.05], 8, k)
			b.kugel(Vector3(0, 0.2, -0.58), 0.065, n, 7, 4)
			b.kiste(Vector3(0, 0.08, -0.38), Vector3(0.11, 0.025, 0.1), B.f("3a2420"))
		"breit":   # Maul von Ohr zu Ohr
			b.kugel(Vector3(0, 0.15, -0.1), 0.3, B.f(t.b), 10, 5, Vector3(1.12, 0.5, 0.95))
			b.loft([B.ring(Vector3(0, 0.195, -0.08), 0.335, 12, Vector3.UP, 0.97), B.ring(Vector3(0, 0.215, -0.08), 0.335, 12, Vector3.UP, 0.97)], B.f("3a2420"))
			for s in [-1.0, 1.0]:
				b.kugel(Vector3(0.05 * s, 0.33, -0.34), 0.016, B.f("1b1620"), 5, 3)
		"ruessel":
			b.loft([B.ring(Vector3(0, 0.2, -0.25), 0.15, 10, Vector3.FORWARD), B.ring(Vector3(0, 0.2, -0.42), 0.13, 10, Vector3.FORWARD)], n)
			for s in [-1.0, 1.0]:
				b.kugel(Vector3(0.05 * s, 0.2, -0.42), 0.028, B.f("8a3a4a"), 6, 3)
			b.kiste(Vector3(0, 0.05, -0.3), Vector3(0.14, 0.025, 0.05), B.f("8a3a4a"))
		"schnabel":
			b.rohr([Vector3(0, 0.23, -0.26), Vector3(0, 0.2, -0.42), Vector3(0, 0.12, -0.55)], [0.1, 0.065, 0.015], 6, n)
			b.rohr([Vector3(0, 0.15, -0.26), Vector3(0, 0.12, -0.4)], [0.06, 0.02], 5, B.hell(n, 0.75))
			auge = 0.13 if art.begins_with("eule") else 0.1
		"lang":
			b.rohr([Vector3(0, 0.22, -0.15), Vector3(0, 0.13, -0.4), Vector3(0, 0.1, -0.58)], [0.23, 0.17, 0.17], 9, [k, n if art == "esel" else B.f(t.b)])
			for s in [-1.0, 1.0]:
				b.kugel(Vector3(0.07 * s, 0.17, -0.7 + 0.12), 0.025, B.f("2a1f1a"), 6, 3)
			b.kiste(Vector3(0, 0.04, -0.585), Vector3(0.18, 0.025, 0.03), B.f("5a3a34"))
	for s in [-1.0, 1.0]:
		match t.o:
			"rund":
				b.kugel(Vector3(0.27 * s, 0.53, 0.02), 0.13, oc, 8, 5, Vector3(1, 1, 0.6))
			"klein":
				b.kugel(Vector3(0.26 * s, 0.5, 0.0), 0.085, oc, 7, 4, Vector3(1, 1, 0.6))
			"gross":
				b.kugel(Vector3(0.34 * s, 0.6, 0.04), 0.21, oc, 9, 5, Vector3(1, 1, 0.35))
				b.kugel(Vector3(0.34 * s, 0.6, -0.02), 0.15, B.f("f0a9a6"), 8, 4, Vector3(1, 1, 0.3))
			"spitz":
				b.kiste(Vector3(0.22 * s, 0.56, -0.04), Vector3(0.18, 0.2, 0.06), oc, Vector3(-0.5, 0, -0.3 * s), 0.15)
			"lang":
				b.rohr([Vector3(0.17 * s, 0.5, 0.02), Vector3(0.24 * s, 0.78, 0.04), Vector3(0.3 * s, 1.02, 0.0)], [0.07, 0.095, 0.02], 6, oc)
				b.rohr([Vector3(0.18 * s, 0.56, -0.05), Vector3(0.24 * s, 0.78, -0.05), Vector3(0.285 * s, 0.94, -0.03)], [0.03, 0.05, 0.01], 5, B.f("eab0ac"))
			"haengt":
				b.rohr([Vector3(0.27 * s, 0.4, 0.04), Vector3(0.45 * s, 0.33, 0.04), Vector3(0.52 * s, 0.18, 0.02)], [0.05, 0.08, 0.03], 6, oc)
				b.rohr([Vector3(0.12 * s, 0.53, 0.02), Vector3(0.18 * s, 0.75, 0.1), Vector3(0.22 * s, 0.86, 0.28)], [0.06, 0.045, 0.012], 6, B.f("8a7a68") if art == "ziegew" else B.f("fbe27a"))
			"feder":
				b.kiste(Vector3(0.24 * s, 0.58, 0), Vector3(0.12, 0.24, 0.08), oc, Vector3(0, 0, -0.45 * s), 0.1)
			"augen":
				b.kugel(Vector3(0.17 * s, 0.52, -0.08), 0.14, c, 8, 5)
		if art == "panda":
			b.kugel(Vector3(0.15 * s, 0.33, -0.25), 0.115, B.f("2b2a30"), 8, 4, Vector3(0.9, 1.2, 0.7))
		elif art == "dachs":
			b.kiste(Vector3(0.15 * s, 0.36, -0.17), Vector3(0.12, 0.34, 0.32), B.f("2c2b31"), Vector3(0.35, 0, 0))
		elif art.begins_with("eule"):
			b.kugel(Vector3(0.15 * s, 0.35, -0.22), 0.17, B.f(t.b), 9, 4, Vector3(1, 1, 0.55))
	if t.o == "augen":
		ay = 0.55
		ax = 0.17
	for s in [-1.0, 1.0]:
		var z := -0.17 if t.o == "augen" else (-0.31 if art.begins_with("eule") else -0.28)
		b.auge(Vector3(ax * s, ay, z), auge)
	match art:
		"igel":
			_stacheln(b, Vector3(0, 0.33, 0.1), 0.3, 26)
			b.loft([B.ring(Vector3(0, 0.5, -0.02), 0.27, 10), B.ring(Vector3(0, 0.66, 0), 0.2, 10), B.ring(Vector3(0, 0.72, 0), 0.08, 10)], B.f("ffc21e"))
			b.kiste(Vector3(0, 0.51, -0.27), Vector3(0.3, 0.035, 0.2), B.f("ffc21e"), Vector3(0.12, 0, 0))
		"murmel":
			b.kiste(Vector3(0, 0.07, -0.42), Vector3(0.1, 0.1, 0.03), B.f("fffbe8"))
		"maus":   # weißer Schnurrbart und Stirnband
			for s in [-1.0, 1.0]:
				b.rohr([Vector3(0.04 * s, 0.14, -0.5), Vector3(0.2 * s, 0.08, -0.46), Vector3(0.27 * s, -0.14, -0.42)], [0.035, 0.03, 0.008], 5, B.f("ffffff"))
				b.kiste(Vector3(0.14 * s, 0.49, -0.29), Vector3(0.17, 0.05, 0.05), B.f("ffffff"), Vector3(0, 0, 0.35 * s))
			b.loft([B.ring(Vector3(0, 0.51, 0), 0.3, 10), B.ring(Vector3(0, 0.57, 0), 0.265, 10)], B.f("d8372f"), false, false)
		"ziege", "ziegew":
			b.kiste(Vector3(0, -0.07, -0.5), Vector3(0.12, 0.24, 0.1), B.f("fbe27a") if art == "ziege" else B.f("ffffff"), Vector3(-0.2, 0, PI), 0.2)
		"dachs":   # Mütze
			b.loft([B.ring(Vector3(0, 0.5, 0.02), 0.28, 10), B.ring(Vector3(0, 0.62, 0.02), 0.3, 10), B.ring(Vector3(0, 0.72, 0.0), 0.36, 10), B.ring(Vector3(0, 0.77, 0.0), 0.3, 10)], [B.f("1f3354"), B.f("35527e"), B.f("35527e")])
			b.kiste(Vector3(0, 0.51, -0.31), Vector3(0.36, 0.03, 0.18), B.f("1a1a20"), Vector3(0.25, 0, 0))
			b.kugel(Vector3(0, 0.62, -0.3), 0.06, B.f("f0c33a"), 7, 4, Vector3(1, 1, 0.5))
			for s in [-1.0, 1.0]:
				b.rohr([Vector3(0.03 * s, 0.1, -0.5), Vector3(0.2 * s, 0.07, -0.44), Vector3(0.27 * s, 0.14, -0.4)], [0.045, 0.04, 0.01], 5, B.f("2c2b31"))


# ---------------------------------------------------------------- Dinge

static func _brett(b: B, x: float, y: float, z: float, g: Vector3, c := "a9793f") -> void:
	b.kiste(Vector3(x, y, z), g, B.f(c))


static func _tafel(b: B, breit: float, hoch: float, mitte: float) -> void:
	for s in [-1.0, 1.0]:
		b.rohr([Vector3(breit * 0.5 * s, 0, 0.03), Vector3(breit * 0.5 * s, mitte + hoch * 0.5 + 0.12, 0.03)], [0.07, 0.06], 6, B.f("6a4629"))
	b.kiste(Vector3(0, mitte, 0), Vector3(breit + 0.12, hoch, 0.1), B.f("a9793f"))
	b.kiste(Vector3(0, mitte, -0.03), Vector3(breit - 0.04, hoch - 0.14, 0.1), B.f("f3e6c4"))


static func _ding(b: B, d: String, i: int) -> void:
	match d:
		"tafel":   # i: 0 klein, 1 breit
			_tafel(b, 1.7 if i == 0 else 2.6, 0.95 if i == 0 else 1.2, 1.25 if i == 0 else 1.5)
		"liege":   # Bambusliege des Pandas
			for k in 7:
				b.rohr([Vector3(-0.55, 0.42, -0.75 + 0.27 * k), Vector3(0.55, 0.42, -0.75 + 0.27 * k)], [0.07], 7, B.f(["9fc04a", "b5cf5e"][k % 2]))
			for x in [-0.5, 0.5]:
				b.rohr([Vector3(x, 0.34, -0.85), Vector3(x, 0.34, 0.95), Vector3(x, 0.95, 1.35)], [0.06], 6, B.f("7f9c36"))
				for z in [-0.7, 0.75]:
					b.rohr([Vector3(x, 0, z), Vector3(x, 0.36, z)], [0.07], 6, B.f("7f9c36"))
			for k in 3:
				b.rohr([Vector3(-0.55, 0.62 + 0.17 * k, 1.1 + 0.11 * k), Vector3(0.55, 0.62 + 0.17 * k, 1.1 + 0.11 * k)], [0.07], 7, B.f("b5cf5e"))
			b.kiste(Vector3(0, 0.98, 1.2), Vector3(0.75, 0.3, 0.2), B.f("e0596a"), Vector3(0.5, 0, 0))
		"matte":
			b.kiste(Vector3(0, 0.04, 0), Vector3(1.0, 0.08, 1.9), B.f(["e8b64a", "5fb0d0", "e0788c", "7fbf5a"][i % 4]))
			for k in 4:
				b.kiste(Vector3(0, 0.085, -0.7 + 0.45 * k), Vector3(1.01, 0.02, 0.12), B.f("fbf3dc"))
			b.kiste(Vector3(0, 0.14, 0.72), Vector3(0.7, 0.14, 0.34), B.f("fbf3dc"))
		"pokal":
			b.loft([B.ring(Vector3(0, 0, 0), 0.16, 8), B.ring(Vector3(0, 0.07, 0), 0.16, 8), B.ring(Vector3(0, 0.12, 0), 0.05, 8), B.ring(Vector3(0, 0.25, 0), 0.05, 8), B.ring(Vector3(0, 0.38, 0), 0.17, 8), B.ring(Vector3(0, 0.55, 0), 0.2, 8)], B.f("f2bd33"))
		"laub":   # i = Größe 0 bis 5
			var r := 0.55 + 0.42 * i
			var h := 0.25 + 0.27 * i
			for k in 18 + 16 * i:
				var w := k * 2.4
				var u := sqrt(float(k) / (18 + 16 * i))
				b.kugel(Vector3(cos(w) * r * u, h * (1.0 - u * u) + 0.05, sin(w) * r * u), 0.3 + 0.03 * i, B.f(["e8622a", "f29a2e", "d9402c", "f6c544"][k % 4]), 5, 3, Vector3(1.2, 0.5, 1))
		"besen":   # Griff im Ursprung, Borsten unten
			b.rohr([Vector3(0, 0.55, 0), Vector3(0, -0.75, 0)], [0.035], 6, B.f("c99a5b"))
			b.kiste(Vector3(0, -0.8, 0), Vector3(0.6, 0.1, 0.12), B.f("8a5e36"))
			b.kiste(Vector3(0, -0.95, 0), Vector3(0.56, 0.22, 0.1), B.f("e6c766"))
		"zahnbuerste":
			b.kiste(Vector3(0, 0, 0), Vector3(0.05, 0.6, 0.04), B.f("4ab0e0"))
			b.kiste(Vector3(0, 0.25, -0.05), Vector3(0.05, 0.16, 0.08), B.f("ffffff"))
		"krebs":   # ohne Haus, mit gepunkteter Unterhose. i = 1: der Makler mit Krawatte
			_krebs(b, i)
		"haus":
			_haus(b, i)
		"koffer":
			b.kiste(Vector3(0, 0.16, 0), Vector3(0.42, 0.3, 0.16), B.f("7a4a2a"))
			b.kiste(Vector3(0, 0.35, 0), Vector3(0.16, 0.06, 0.05), B.f("3a2a1c"))
			b.kiste(Vector3(0, 0.2, -0.085), Vector3(0.08, 0.06, 0.02), B.f("f0c33a"))
		"sauna":
			_sauna(b)
		"fuellung":   # Säule im Thermometer, Fuß im Ursprung, 1 m hoch
			b.kiste(Vector3(0, 0.5, 0), Vector3(0.12, 1.0, 0.03), B.f("ff4a2e", true))
		"zuber":
			b.loft([B.ring(Vector3.ZERO, 0.95, 14), B.ring(Vector3(0, 0.75, 0), 1.1, 14)], [B.f("a9713c")], false)
			for y in [0.18, 0.55]:
				b.loft([B.ring(Vector3(0, y, 0), 1.03 + 0.12 * y, 14), B.ring(Vector3(0, y + 0.09, 0), 1.04 + 0.12 * y, 14)], B.f("8d98a4"), false, false)
			b.loft([B.ring(Vector3(0, 0.6, 0), 0.98, 14), B.ring(Vector3(0, 0.66, 0), 0.98, 14)], B.f("6fd0ea"))
		"kelle":
			b.rohr([Vector3(0, 0.0, 0), Vector3(0, -0.2, -0.65)], [0.03], 5, B.f("c99a5b"))
			b.loft([B.ring(Vector3(0, -0.3, -0.72), 0.1, 8), B.ring(Vector3(0, -0.16, -0.72), 0.13, 8)], B.f("a9713c"))
		"zylinder":
			b.loft([B.ring(Vector3(0, 0, 0), 0.34, 10), B.ring(Vector3(0, 0.04, 0), 0.34, 10)], B.f("1f1d28"))
			b.loft([B.ring(Vector3(0, 0.04, 0), 0.21, 10), B.ring(Vector3(0, 0.36, 0), 0.23, 10)], B.f("2a2836"))
			b.loft([B.ring(Vector3(0, 0.05, 0), 0.22, 10), B.ring(Vector3(0, 0.12, 0), 0.222, 10)], B.f("9a2c3a"), false, false)
		"schleier":   # Witwe
			b.loft([B.ring(Vector3(0, 0.0, 0), 0.4, 10), B.ring(Vector3(0, 0.05, 0), 0.4, 10)], B.f("1f1d28"))
			b.loft([B.ring(Vector3(0, 0.05, 0), 0.24, 10), B.ring(Vector3(0, 0.2, 0), 0.2, 10)], B.f("2a2836"))
			b.kiste(Vector3(0, -0.02, 0.32), Vector3(0.5, 0.55, 0.05), B.f("4a4764"), Vector3(0.25, 0, 0))
			b.kugel(Vector3(0.18, 0.13, -0.16), 0.09, B.f("e8e4f4"), 7, 4)
		"altar":   # Baumstumpf mit Samtkissen und zwei Blumentöpfen
			b.loft([B.ring(Vector3.ZERO, 0.75, 11), B.ring(Vector3(0, 0.15, 0), 0.6, 11), B.ring(Vector3(0, 0.62, 0), 0.55, 11)], [B.f("5f5954"), B.f("6f6862"), B.f("c9b79e")])
			b.kiste(Vector3(0, 0.68, 0), Vector3(0.75, 0.12, 0.6), B.f("8a2440"))
			for s in [-1.0, 1.0]:
				b.kugel(Vector3(0.37 * s, 0.68, -0.3), 0.05, B.f("f0c33a"), 6, 4)
				b.loft([B.ring(Vector3(1.15 * s, 0, -0.1), 0.15, 8), B.ring(Vector3(1.15 * s, 0.28, -0.1), 0.2, 8)], B.f("c8603a"))
				for k in 5:
					var w := k * TAU / 5.0
					b.rohr([Vector3(1.15 * s, 0.26, -0.1), Vector3(1.15 * s + cos(w) * 0.15, 0.62, -0.1 + sin(w) * 0.15)], [0.02], 4, B.f("5a7a4a"))
					b.kugel(Vector3(1.15 * s + cos(w) * 0.16, 0.66, -0.1 + sin(w) * 0.16), 0.085, B.f(["f6f0ff", "c9a4e8"][k % 2]), 6, 4)
		"toter":   # wer heute verabschiedet wird: Butterbrot, Keks, Wurst, Pfannkuchen, Gurke
			_speise(b, i)
		"kreide":   # Sehtafel
			_tafel(b, 1.5, 2.1, 1.55)
		"theke":
			b.kiste(Vector3(0, 0.45, 0), Vector3(2.2, 0.9, 0.55), B.f("7a5a8c"))
			b.kiste(Vector3(0, 0.93, 0), Vector3(2.4, 0.1, 0.7), B.f("d9a441"))
			for k in 5:
				b.kiste(Vector3(-0.88 + 0.44 * k, 0.45, -0.28), Vector3(0.36, 0.66, 0.04), B.f("8f6da3"))
		"brille":
			_brille(b, i)
		"klo":   # Häuschen in Pilzform, Tür extra
			b.loft([B.ring(Vector3.ZERO, 0.95, 10), B.ring(Vector3(0, 1.1, 0), 0.8, 10), B.ring(Vector3(0, 2.1, 0), 0.72, 10)], [B.f("ece2cf"), B.f("f6eedf")])
			b.loft([B.ring(Vector3(0, 1.95, 0), 1.75, 12), B.ring(Vector3(0, 2.3, 0), 1.65, 12), B.ring(Vector3(0, 2.85, 0), 1.1, 12), B.ring(Vector3(0, 3.1, 0), 0.35, 12)], [B.f("cfc4b0"), B.f("8a4ad0"), B.f("a062e6"), B.f("a062e6")])
			for k in 9:
				var w := k * 0.75
				b.kugel(Vector3(cos(w) * 1.35, 2.5 + 0.12 * (k % 2), sin(w) * 1.35), 0.2, B.f("7ff0e0", true), 7, 4, Vector3(1, 0.7, 1))
			b.rohr([Vector3(0.75, 2.6, 0.5), Vector3(0.78, 3.4, 0.52)], [0.1], 6, B.f("7a7f8c"))
			b.kiste(Vector3(0, 1.0, -0.78), Vector3(1.0, 1.95, 0.12), B.f("2a2030"))
		"tuer":   # Angel im Ursprung, geht nach rechts
			b.kiste(Vector3(0.46, 0.93, 0), Vector3(0.92, 1.8, 0.09), B.f("a9713c"))
			for y in [0.35, 1.5]:
				b.kiste(Vector3(0.46, y, -0.05), Vector3(0.9, 0.12, 0.05), B.f("7a4c28"))
			b.loft([B.ring(Vector3(0.46, 1.25, -0.04), 0.14, 10, Vector3.FORWARD), B.ring(Vector3(0.46, 1.25, -0.07), 0.14, 10, Vector3.FORWARD)], B.f("ffd86a", true))
			b.kugel(Vector3(0.8, 0.9, -0.1), 0.06, B.f("f0c33a"), 6, 4)
		"pilz":   # steht in der Schlange, i = Farbe
			_pilz(b, i)
		"rolle":
			b.loft([B.ring(Vector3(-0.12, 0, 0), 0.14, 10, Vector3.RIGHT), B.ring(Vector3(0.12, 0, 0), 0.14, 10, Vector3.RIGHT)], B.f("ffffff"))
			b.kiste(Vector3(0, -0.2, -0.13), Vector3(0.23, 0.36, 0.015), B.f("f4f4f4"))
		"krone":
			b.loft([B.ring(Vector3.ZERO, 0.24, 8), B.ring(Vector3(0, 0.12, 0), 0.26, 8)], B.f("f2bd33"))
			for k in 8:
				var w := k * TAU / 8.0
				b.kiste(Vector3(cos(w) * 0.25, 0.2, sin(w) * 0.25), Vector3(0.1, 0.18, 0.05), B.f("f2bd33"), Vector3(0, -w + PI / 2, 0), 0.1)
		"zeitung":
			b.kiste(Vector3(-0.2, 0, 0), Vector3(0.42, 0.55, 0.02), B.f("f3eedd"), Vector3(0, 0.25, 0))
			b.kiste(Vector3(0.2, 0, 0), Vector3(0.42, 0.55, 0.02), B.f("e9e2cc"), Vector3(0, -0.25, 0))
			for k in 5:
				b.kiste(Vector3(-0.2, 0.18 - 0.09 * k, -0.02), Vector3(0.3, 0.03, 0.02), B.f("5a5a60"), Vector3(0, 0.25, 0))
				b.kiste(Vector3(0.2, 0.18 - 0.09 * k, -0.02), Vector3(0.3, 0.03, 0.02), B.f("5a5a60"), Vector3(0, -0.25, 0))
		"fels":   # Echo-Fels, vorne eine Kerbe zum Reinrufen; i = 1: der Teil, der umklappt
			_fels(b, i)
		"megafon":
			b.loft([B.ring(Vector3(0, 0, 0.05), 0.07, 9, Vector3.FORWARD), B.ring(Vector3(0, 0, -0.2), 0.1, 9, Vector3.FORWARD), B.ring(Vector3(0, 0, -0.55), 0.3, 9, Vector3.FORWARD)], [B.f("e0473c"), B.f("fbf3dc")])
			b.kiste(Vector3(0, -0.13, -0.05), Vector3(0.05, 0.18, 0.07), B.f("3a2a1c"))
		"bock":   # zwei Steine für die Karate-Bretter
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(0.62 * s, 0.24, 0), Vector3(0.34, 0.48, 0.6), B.f("9a9aa6"))
		"latte":   # ein Brett, i = 1: der große Stamm des Meisters
			if i == 0:
				b.kiste(Vector3.ZERO, Vector3(1.5, 0.07, 0.42), B.f("e0ae6c"))
				b.kiste(Vector3(0, 0.0, -0.215), Vector3(1.5, 0.03, 0.01), B.f("b47f42"))
			else:
				b.rohr([Vector3(-1.1, 0, 0), Vector3(1.1, 0, 0)], [0.42], 10, B.f("8a4a3c"))
				for s in [-1.0, 1.0]:
					b.loft([B.ring(Vector3(1.1 * s, 0, 0), 0.36, 10, Vector3.RIGHT), B.ring(Vector3(1.12 * s, 0, 0), 0.36, 10, Vector3.RIGHT)], B.f("f0c89a"))
		"halb":   # halbes Brett, Bruch im Ursprung
			b.kiste(Vector3(0.38, 0, 0), Vector3(0.74, 0.07, 0.42), B.f("e0ae6c"))
			b.kiste(Vector3(0.0, 0, 0.08), Vector3(0.16, 0.06, 0.12), B.f("f4d6a0"), Vector3(0, 0.6, 0))
		"tor":   # rotes Tor des Dojos
			for s in [-1.0, 1.0]:
				b.rohr([Vector3(1.9 * s, 0, 0), Vector3(1.75 * s, 2.9, 0)], [0.17, 0.14], 8, B.f("c8372f"))
				b.kiste(Vector3(1.9 * s, 0.12, 0), Vector3(0.5, 0.24, 0.5), B.f("4a4650"))
			b.kiste(Vector3(0, 2.35, 0), Vector3(4.0, 0.2, 0.2), B.f("c8372f"))
			b.kiste(Vector3(0, 2.95, 0), Vector3(4.9, 0.22, 0.34), B.f("d8473a"))
			b.kiste(Vector3(0, 3.1, 0), Vector3(5.1, 0.1, 0.44), B.f("3a3540"))
			b.kiste(Vector3(0, 2.64, -0.02), Vector3(0.8, 0.46, 0.14), B.f("3a3540"))
		"sockel":
			b.loft([B.ring(Vector3.ZERO, 1.0, 8), B.ring(Vector3(0, 0.18, 0), 0.95, 8), B.ring(Vector3(0, 0.22, 0), 0.75, 8), B.ring(Vector3(0, 0.75, 0), 0.7, 8), B.ring(Vector3(0, 0.8, 0), 0.85, 8), B.ring(Vector3(0, 0.92, 0), 0.85, 8)], [B.f("bdb6a8"), B.f("d6cfbf"), B.f("e6e0d2"), B.f("d6cfbf"), B.f("e6e0d2")])
			b.kiste(Vector3(0, 0.48, -0.72), Vector3(0.9, 0.34, 0.06), B.f("d9a441"))
		"huetchen":   # Sammelhut am Boden
			b.loft([B.ring(Vector3(0, 0.0, 0), 0.2, 10), B.ring(Vector3(0, 0.22, 0), 0.23, 10)], B.f("5a4030"), false)
			b.loft([B.ring(Vector3(0, 0.22, 0), 0.38, 10), B.ring(Vector3(0, 0.25, 0), 0.38, 10)], B.f("6b4c38"), false, false)
			for k in 4:
				b.kugel(Vector3(0.08 * cos(k * 1.6), 0.18, 0.08 * sin(k * 1.6)), 0.07, B.f("f2bd33"), 6, 3, Vector3(1, 0.4, 1))
		"sofa":
			b.kiste(Vector3(0, 0.3, 0), Vector3(3.0, 0.45, 1.0), B.f("4a4a9a"))
			b.kiste(Vector3(0, 0.85, 0.45), Vector3(3.0, 0.95, 0.3), B.f("5656b0"), Vector3(-0.12, 0, 0))
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(1.55 * s, 0.5, 0), Vector3(0.3, 0.75, 1.05), B.f("5656b0"))
				b.kugel(Vector3(1.55 * s, 0.9, -0.05), 0.19, B.f("6a6ac8"), 8, 4, Vector3(1, 0.8, 2.6))
			for k in 6:
				b.kugel(Vector3(-1.2 + 0.48 * k, 0.95 + 0.12 * (k % 2), 0.27), 0.05, B.f("ffe07a", true), 5, 3)
		"fernseher":   # hohler Stamm mit Bildschirm-Loch, Mitte unten im Ursprung
			_fernseher(b)
		"hut":
			_hut(b, i)
		"fernbedienung":
			b.kiste(Vector3(0, 0, 0), Vector3(0.24, 0.1, 0.62), B.f("2a2836"))
			for k in 6:
				b.kiste(Vector3(-0.05 + 0.1 * (k % 2), 0.06, -0.2 + 0.14 * (k / 2)), Vector3(0.06, 0.03, 0.08), B.f(["ff5a4a", "7ff06a", "ffd34a", "5ad0ff", "fbfbf6", "fbfbf6"][k], true))
		"horn":
			_horn(b, i)
		"rahmen":   # Foto-Ecke des Einhorns: Regenbogen aus Brettern
			for k in 6:
				var r := 2.0 - 0.17 * k
				for e in 12:
					var w0 := PI * e / 12.0
					var w1 := PI * (e + 1) / 12.0
					b.viereck(Vector3(cos(w0) * r, sin(w0) * r + 0.35, 0), Vector3(cos(w1) * r, sin(w1) * r + 0.35, 0), Vector3(cos(w1) * (r - 0.17), sin(w1) * (r - 0.17) + 0.35, 0), Vector3(cos(w0) * (r - 0.17), sin(w0) * (r - 0.17) + 0.35, 0), B.f(["e8483c", "f59a2e", "f7d43c", "5cc04a", "3f98e0", "9a5cd0"][k]), Vector3(0, 0.5, 1))
					b.viereck(Vector3(cos(w0) * r, sin(w0) * r + 0.35, 0.04), Vector3(cos(w1) * r, sin(w1) * r + 0.35, 0.04), Vector3(cos(w1) * (r - 0.17), sin(w1) * (r - 0.17) + 0.35, 0.04), Vector3(cos(w0) * (r - 0.17), sin(w0) * (r - 0.17) + 0.35, 0.04), B.f("a9793f"), Vector3(0, 0.5, -1))
			for s in [-1.0, 1.0]:
				for k in 4:
					b.kugel(Vector3((1.5 + 0.28 * (k % 3)) * s, 0.25 + 0.2 * (k / 2), -0.05), 0.36, B.f("ffffff"), 7, 5)
		"kamera":
			for k in 3:
				var w := k * TAU / 3.0
				b.rohr([Vector3(0, 1.0, 0), Vector3(cos(w) * 0.4, 0, sin(w) * 0.4)], [0.035], 5, B.f("7a5233"))
			b.kiste(Vector3(0, 1.18, 0), Vector3(0.5, 0.38, 0.36), B.f("3a2f2a"))
			b.loft([B.ring(Vector3(0, 1.18, 0.18), 0.14, 9, Vector3.BACK), B.ring(Vector3(0, 1.18, 0.4), 0.17, 9, Vector3.BACK)], [B.f("d9a441")])
			b.kugel(Vector3(0, 1.18, 0.38), 0.11, B.f("6fb7d6"), 7, 4)
		"zollhaus":
			_zollhaus(b)
		"schranke":   # Drehpunkt im Ursprung, zeigt nach +X
			for k in 7:
				b.kiste(Vector3(0.35 + 0.5 * k, 0, 0), Vector3(0.5, 0.17, 0.12), B.f("d8372f") if k % 2 == 0 else B.f("fbf7ee"))
			b.kiste(Vector3(-0.35, 0, 0), Vector3(0.5, 0.4, 0.3), B.f("5a5f6a"))
		"pfosten":
			b.kiste(Vector3(0, 0.42, 0.0), Vector3(0.2, 0.84, 0.2), B.f("fbf7ee"))
			for y in [0.2, 0.6]:
				b.kiste(Vector3(0, y, 0), Vector3(0.215, 0.16, 0.215), B.f("d8372f"))
			b.kiste(Vector3(0, 0.05, 0), Vector3(0.45, 0.1, 0.45), B.f("7a7f8c"))
		"wolke":
			b.kugel(Vector3.ZERO, 0.5, B.f("ffffff"), 8, 5)
			b.kugel(Vector3(0.38, -0.08, 0.05), 0.34, B.f("eef2f6"), 7, 4)
			b.kugel(Vector3(-0.4, -0.05, -0.04), 0.37, B.f("f6f8fa"), 7, 4)
		"stempel":
			b.kiste(Vector3(0, -0.12, 0), Vector3(0.24, 0.12, 0.2), B.f("7a4a2a"))
			b.rohr([Vector3(0, -0.06, 0), Vector3(0, 0.16, 0)], [0.05], 6, B.f("a9713c"))
			b.kugel(Vector3(0, 0.2, 0), 0.08, B.f("d8372f"), 7, 4)
		"kram":   # was der Zoll in deiner Tasche findet: Badeente, Kaktus, Gabel-Riesin, Socke, Goldfischglas
			_kram(b, i)


static func _krebs(b: B, i: int) -> void:
	var c := B.f("f07a3c") if i == 0 else B.f("e0504a")
	b.kugel(Vector3(0, 0.3, 0), 0.24, c, 9, 5, Vector3(1.15, 0.8, 1.1))
	for s in [-1.0, 1.0]:
		for k in 3:
			var z := -0.16 + 0.16 * k
			b.rohr([Vector3(0.2 * s, 0.26, z), Vector3(0.42 * s, 0.34, z * 1.3), Vector3(0.52 * s, 0.0, z * 1.5)], [0.05, 0.045, 0.02], 5, B.hell(c, 0.85))
		b.rohr([Vector3(0.2 * s, 0.3, -0.18), Vector3(0.4 * s, 0.32, -0.42)], [0.06, 0.07], 6, c)
		b.kiste(Vector3(0.42 * s, 0.42, -0.52), Vector3(0.1, 0.24, 0.24), c, Vector3(-0.5, 0, 0), 0.5)
		b.kiste(Vector3(0.42 * s, 0.27, -0.6), Vector3(0.09, 0.08, 0.2), B.hell(c, 0.85), Vector3(0.2, 0, 0), 0.6)
		b.rohr([Vector3(0.09 * s, 0.42, -0.16), Vector3(0.11 * s, 0.66, -0.2)], [0.035, 0.03], 5, c)
		b.auge(Vector3(0.11 * s, 0.72, -0.21), 0.09)
	b.kiste(Vector3(0, 0.3, -0.27), Vector3(0.14, 0.03, 0.03), B.f("7a2418"))
	if i == 0:   # Unterhose mit Punkten
		b.kugel(Vector3(0, 0.3, 0.16), 0.22, B.f("fbf7ee"), 9, 5, Vector3(1.15, 0.85, 1.0))
		for k in 9:
			var w := 0.35 + k * 0.31
			b.kugel(Vector3(cos(w) * 0.25, 0.32 + 0.1 * ((k % 3) - 1), 0.16 + sin(w) * 0.21), 0.035, B.f("e0473c"), 5, 3)
	else:
		b.kiste(Vector3(0, 0.12, -0.27), Vector3(0.1, 0.26, 0.03), B.f("2f5fb0"), Vector3(0.1, 0, 0), 0.6)
		b.kugel(Vector3(0, 0.42, 0.12), 0.3, B.f("4b5a78"), 9, 5, Vector3(1.05, 0.95, 1.0))
		b.kiste(Vector3(0, 0.71, 0.12), Vector3(0.34, 0.05, 0.05), B.f("f0c33a"))


## Häuser für Einsiedlerkrebse, je 0,8 m breit, Boden im Ursprung, Eingang vorn
static func _haus(b: B, i: int) -> void:
	match i:
		0:   # Teekanne
			b.kugel(Vector3(0, 0.4, 0.1), 0.42, B.f("5f9fd8"), 11, 6, Vector3(1, 0.9, 1))
			b.loft([B.ring(Vector3(0, 0.74, 0.1), 0.24, 10), B.ring(Vector3(0, 0.84, 0.1), 0.16, 10)], B.f("fbf7ee"))
			b.kugel(Vector3(0, 0.9, 0.1), 0.08, B.f("f0c33a"), 7, 4)
			b.rohr([Vector3(0.35, 0.35, 0.1), Vector3(0.6, 0.5, 0.1), Vector3(0.7, 0.75, 0.1)], [0.12, 0.08, 0.06], 7, B.f("5f9fd8"))
			b.rohr([Vector3(-0.32, 0.6, 0.1), Vector3(-0.62, 0.55, 0.1), Vector3(-0.58, 0.28, 0.1), Vector3(-0.34, 0.24, 0.1)], [0.05], 6, B.f("fbf7ee"))
		1:   # Gummistiefel
			b.rohr([Vector3(0, 0.2, 0.15), Vector3(0, 0.6, 0.2), Vector3(0, 1.05, 0.2)], [0.27, 0.27, 0.3], 9, B.f("f2c12e"))
			b.kugel(Vector3(0, 0.18, -0.12), 0.27, B.f("f2c12e"), 9, 5, Vector3(0.95, 0.75, 1.5))
			b.kiste(Vector3(0, 0.04, -0.05), Vector3(0.5, 0.1, 0.95), B.f("3a3a42"))
			b.loft([B.ring(Vector3(0, 0.98, 0.2), 0.32, 9), B.ring(Vector3(0, 1.1, 0.2), 0.32, 9)], B.f("d98f1e"))
		2:   # Konservendose
			b.loft([B.ring(Vector3(0, 0, 0.1), 0.38, 12), B.ring(Vector3(0, 0.85, 0.1), 0.38, 12)], B.f("b9c4cc"))
			b.loft([B.ring(Vector3(0, 0.14, 0.1), 0.395, 12), B.ring(Vector3(0, 0.7, 0.1), 0.395, 12)], B.f("d8473a"), false, false)
			b.kiste(Vector3(0, 0.42, -0.3), Vector3(0.36, 0.26, 0.03), B.f("fbf3dc"))
			b.kugel(Vector3(0, 0.42, -0.31), 0.1, B.f("f28a2e"), 7, 4, Vector3(1, 1, 0.3))
			b.loft([B.ring(Vector3(0.0, 0.9, 0.42), 0.36, 12, Vector3(0, 0.4, 1)), B.ring(Vector3(0.0, 0.93, 0.43), 0.36, 12, Vector3(0, 0.4, 1))], B.f("dfe6ea"))
		3:   # Vogelhaus
			b.kiste(Vector3(0, 0.38, 0.1), Vector3(0.66, 0.76, 0.66), B.f("c98a4a"))
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(0.24 * s, 0.9, 0.1), Vector3(0.62, 0.08, 0.86), B.f("c8403a"), Vector3(0, 0, -0.75 * s))
			b.loft([B.ring(Vector3(0, 0.45, -0.22), 0.15, 9, Vector3.FORWARD), B.ring(Vector3(0, 0.45, -0.25), 0.15, 9, Vector3.FORWARD)], B.f("2a1f1a"))
			b.rohr([Vector3(0, 0.24, -0.2), Vector3(0, 0.24, -0.45)], [0.035], 5, B.f("7a4c28"))
		4:   # Schloss aus Sand
			b.kiste(Vector3(0, 0.3, 0.12), Vector3(0.72, 0.6, 0.62), B.f("e8c878"))
			for s in [-1.0, 1.0]:
				b.loft([B.ring(Vector3(0.36 * s, 0, 0.0), 0.2, 8), B.ring(Vector3(0.36 * s, 0.85, 0.0), 0.17, 8)], B.f("f0d48c"))
				b.loft([B.ring(Vector3(0.36 * s, 0.85, 0.0), 0.24, 8), B.ring(Vector3(0.36 * s, 1.2, 0.0), 0.01, 8)], B.f("e0596a"))
			b.kiste(Vector3(0, 0.22, -0.2), Vector3(0.24, 0.36, 0.04), B.f("5a3f24"))
			b.rohr([Vector3(0, 0.6, 0.12), Vector3(0, 1.15, 0.12)], [0.02], 4, B.f("7a5233"))
			b.kiste(Vector3(0.12, 1.06, 0.12), Vector3(0.24, 0.16, 0.02), B.f("4ab0e0"))
		5:   # Kürbis
			for k in 8:
				var w := k * TAU / 8.0
				b.kugel(Vector3(cos(w) * 0.2, 0.36, 0.1 + sin(w) * 0.2), 0.3, B.f("f0872a") if k % 2 else B.f("e0721c"), 7, 5, Vector3(0.8, 1.15, 0.8))
			b.rohr([Vector3(0, 0.66, 0.1), Vector3(0.05, 0.88, 0.12)], [0.07, 0.05], 6, B.f("5a8a3a"))
		6:   # Klorolle? Nein: Disko-Kugel
			b.kugel(Vector3(0, 0.45, 0.1), 0.45, [B.f("dfe6f4"), B.f("a9b8e0"), B.f("f4c8f0")], 12, 9)
			b.loft([B.ring(Vector3(0, 0.88, 0.1), 0.1, 8), B.ring(Vector3(0, 1.0, 0.1), 0.1, 8)], B.f("f0c33a"))


static func _sauna(b: B) -> void:
	_brett(b, 0, 0.12, 0.6, Vector3(5.0, 0.24, 3.0), "8a5e36")
	for k in 9:   # Rückwand aus Balken
		b.rohr([Vector3(-2.5, 0.35 + 0.27 * k, 2.0), Vector3(2.5, 0.35 + 0.27 * k, 2.0)], [0.15], 7, B.f(["b07a44", "a26d3a"][k % 2]))
	for s in [-1.0, 1.0]:
		for k in 5:
			b.rohr([Vector3(2.45 * s, 0.35 + 0.27 * k, 0.1), Vector3(2.45 * s, 0.35 + 0.27 * k, 2.0)], [0.15], 7, B.f(["a26d3a", "b07a44"][k % 2]))
		b.rohr([Vector3(2.45 * s, 0, -0.7), Vector3(2.45 * s, 2.9, -0.7)], [0.14], 7, B.f("7a4c28"))
	b.kiste(Vector3(0, 0.62, 1.35), Vector3(4.6, 0.12, 0.75), B.f("d9a868"))   # Bank
	for x in [-2.0, 0.0, 2.0]:
		b.kiste(Vector3(x, 0.4, 1.35), Vector3(0.16, 0.4, 0.6), B.f("8a5e36"))
	b.kiste(Vector3(0, 2.95, 0.65), Vector3(5.7, 0.14, 3.5), B.f("7a4c28"), Vector3(0.1, 0, 0))
	for k in 7:
		b.kiste(Vector3(-2.4 + 0.8 * k, 3.06, 0.65), Vector3(0.7, 0.1, 3.7), B.f(["c8603a", "b55230"][k % 2]), Vector3(0.1, 0, 0))
	b.kiste(Vector3(1.55, 0.5, -0.35), Vector3(0.85, 0.75, 0.7), B.f("3a3a42"))   # Ofen
	b.kiste(Vector3(1.55, 0.45, -0.71), Vector3(0.5, 0.3, 0.04), B.f("ff8a2a", true))
	for k in 9:
		b.kugel(Vector3(1.3 + 0.25 * (k % 3), 0.93 + 0.06 * (k % 2), -0.6 + 0.24 * (k / 3)), 0.15, B.f(["6f6a68", "8a8480", "ff6a2a"][k % 3], k % 3 == 2), 6, 4)
	b.kiste(Vector3(-1.75, 1.75, 1.83), Vector3(0.42, 1.3, 0.05), B.f("fbf7ee"))   # Thermometer
	for k in 6:
		b.kiste(Vector3(-1.63, 1.25 + 0.2 * k, 1.8), Vector3(0.12, 0.02, 0.02), B.f("3a2a1c"))
	b.kugel(Vector3(-1.75, 1.2, 1.78), 0.1, B.f("ff4a2e", true), 7, 4)


static func _speise(b: B, i: int) -> void:
	match i:
		0:   # Butterbrot, einmal angebissen
			b.scheibe([Vector2(-0.24, -0.18), Vector2(0.24, -0.18), Vector2(0.26, 0.12), Vector2(0.1, 0.24), Vector2(-0.24, 0.2)], 0.09, B.f("c98a4a"))
			b.scheibe([Vector2(-0.2, -0.14), Vector2(0.2, -0.14), Vector2(0.2, 0.09), Vector2(0.08, 0.18), Vector2(-0.2, 0.15)], 0.12, B.f("fbe27a"))
		1:
			b.loft([B.ring(Vector3(-0.04, 0, 0), 0.26, 12, Vector3.RIGHT), B.ring(Vector3(0.04, 0, 0), 0.26, 12, Vector3.RIGHT)], B.f("d9a05a"))
			for k in 7:
				b.kugel(Vector3(0.05, cos(k * 2.4) * 0.06 * sqrt(k), sin(k * 2.4) * 0.07 * sqrt(k)), 0.045, B.f("4a2a1a"), 6, 3)
				b.kugel(Vector3(-0.05, cos(k * 2.4) * 0.06 * sqrt(k), sin(k * 2.4) * 0.07 * sqrt(k)), 0.045, B.f("4a2a1a"), 6, 3)
		2:
			b.rohr([Vector3(0, 0.05, -0.32), Vector3(0, -0.05, -0.12), Vector3(0, -0.05, 0.12), Vector3(0, 0.05, 0.32)], [0.07, 0.11, 0.11, 0.07], 8, B.f("c8543a"))
			b.rohr([Vector3(0, 0.05, -0.32), Vector3(0, 0.12, -0.4)], [0.03, 0.04], 5, B.f("a03c28"))
		3:
			for k in 4:
				b.loft([B.ring(Vector3(0.01 * k, -0.15 + 0.07 * k, 0), 0.32 - 0.02 * k, 11), B.ring(Vector3(0.01 * k, -0.1 + 0.07 * k, 0), 0.32 - 0.02 * k, 11)], B.f(["e0a656", "f2c67a"][k % 2]))
			b.kiste(Vector3(0, 0.16, 0), Vector3(0.14, 0.08, 0.14), B.f("fbe27a"), Vector3(0, 0.4, 0))
		_:
			b.rohr([Vector3(0, -0.1, -0.3), Vector3(0, 0.02, -0.12), Vector3(0, 0.02, 0.12), Vector3(0, -0.06, 0.3)], [0.04, 0.12, 0.12, 0.04], 8, B.f("4f9a3a"))
			for k in 6:
				b.kugel(Vector3(0.09 * (1 if k % 2 else -1), 0.05, -0.2 + 0.08 * k), 0.03, B.f("7ac05a"), 5, 3)


## Brillen, sitzen auf der Schnauze: 0 Riesengläser, 1 Herzen/rosa, 2 Taucherbrille, 3 Fernrohre, 4 die echte (klein und rund)
static func _brille(b: B, i: int) -> void:
	var gl: Array = [["7fe0ff", 0.24, "e0473c"], ["ff9ad0", 0.17, "d83a8a"], ["8af0a8", 0.21, "3a3a42"], ["c9a4ff", 0.13, "d9a441"], ["e8f6ff", 0.12, "d9a441"]][i]
	for s in [-1.0, 1.0]:
		var tief := 0.34 if i == 3 else 0.05
		b.loft([B.ring(Vector3(0.17 * s, 0, 0), gl[1] + 0.03, 6 if i == 1 else 10, Vector3.FORWARD), B.ring(Vector3(0.17 * s, 0, -tief), gl[1] + 0.03, 6 if i == 1 else 10, Vector3.FORWARD)], B.f(gl[2]))
		b.loft([B.ring(Vector3(0.17 * s, 0, -tief), gl[1], 6 if i == 1 else 10, Vector3.FORWARD), B.ring(Vector3(0.17 * s, 0, -tief - 0.02), gl[1], 6 if i == 1 else 10, Vector3.FORWARD)], B.f(gl[0], true))
		b.kugel(Vector3(0.17 * s, -0.01, -tief - 0.03), gl[1] * (0.62 if i in [0, 2] else 0.4), B.f("1b1620"), 8, 4, Vector3(1, 1, 0.2))
	b.kiste(Vector3(0, 0, -0.03), Vector3(0.12, 0.04, 0.04), B.f(gl[2]))


static func _pilz(b: B, i: int) -> void:
	var c := B.f(["5a7ae8", "e05ab0", "3fc0b0", "f0a03a"][i % 4])
	for s in [-1.0, 1.0]:   # gekreuzte Beine: es eilt
		b.rohr([Vector3(0.12 * s, 0.4, 0), Vector3(-0.05 * s, 0.18, -0.03 * s), Vector3(-0.08 * s, 0.05, -0.02)], [0.075, 0.06, 0.06], 6, B.f("e6dcc8"))
		b.kugel(Vector3(-0.08 * s, 0.05, -0.07), 0.09, B.f("6a4a3a"), 6, 4, Vector3(1, 0.7, 1.5))
	b.loft([B.ring(Vector3(0, 0.34, 0), 0.24, 9), B.ring(Vector3(0, 0.6, 0), 0.27, 9), B.ring(Vector3(0, 0.95, 0), 0.2, 9)], B.f("f6eedf"))
	b.loft([B.ring(Vector3(0, 0.88, 0), 0.52, 10), B.ring(Vector3(0, 1.0, 0), 0.5, 10), B.ring(Vector3(0, 1.22, 0), 0.33, 10), B.ring(Vector3(0, 1.33, 0), 0.08, 10)], [B.f("cfc4b0"), c, B.hell(c, 1.15), B.hell(c, 1.15)])
	for k in 5:
		b.kugel(Vector3(cos(k * 1.3) * 0.36, 1.11, sin(k * 1.3) * 0.36), 0.075, B.f("d8fff4", true), 6, 3)
	for s in [-1.0, 1.0]:
		b.auge(Vector3(0.09 * s, 0.76, -0.2), 0.075)
		b.rohr([Vector3(0.24 * s, 0.62, 0), Vector3(0.3 * s, 0.45, -0.14), Vector3(0.08 * s, 0.4, -0.27)], [0.05, 0.045, 0.045], 5, B.f("e6dcc8"))
	b.kugel(Vector3(0, 0.6, -0.25), 0.045, B.f("5a2a2a"), 6, 4, Vector3(1.4, 0.8, 0.5))


static func _fels(b: B, i: int) -> void:
	var grau := [B.f("8f9aa0"), B.f("a3aeb2"), B.f("98a88c")]
	if i == 0:
		b.loft([B.ring(Vector3(0, 0, 1.4), 2.9, 9, Vector3.UP, 0.62, 0.2), B.ring(Vector3(0.1, 1.2, 1.5), 2.5, 9, Vector3.UP, 0.6, 0.35), B.ring(Vector3(-0.1, 2.4, 1.6), 1.9, 9, Vector3.UP, 0.6, 0.1), B.ring(Vector3(0.1, 3.3, 1.6), 0.9, 9, Vector3.UP, 0.7)], grau)
		for e in [[-2.4, 0.4, 0.1, 0.8], [2.3, 0.35, 0.2, 0.75], [-1.5, 0.3, -0.3, 0.45], [1.6, 0.25, -0.4, 0.4]]:
			b.kugel(Vector3(e[0], e[1], e[2]), e[3], grau[0], 7, 4, Vector3(1, 0.8, 1))
		for e in [[-0.8, 2.7, 1.0], [0.9, 2.3, 0.75], [0.2, 3.3, 1.5], [-1.8, 1.6, 0.7]]:   # Moos
			b.kugel(Vector3(e[0], e[1], e[2]), 0.5, B.f("7ba852"), 7, 4, Vector3(1.3, 0.35, 1))
	else:   # die Klappe, Angel unten im Ursprung, dahinter sitzt jemand
		b.loft([B.ring(Vector3(0, 0, 0), 0.8, 8, Vector3.UP, 0.35), B.ring(Vector3(0, 0.9, 0), 0.85, 8, Vector3.UP, 0.35, 0.2), B.ring(Vector3(0, 1.55, 0.05), 0.5, 8, Vector3.UP, 0.4)], [B.f("a8b2b4"), B.f("b4bebe")])
		b.kugel(Vector3(0, 0.85, -0.24), 0.26, B.f("3a4248"), 9, 5, Vector3(1.2, 0.8, 0.4))
		for s in [-1.0, 1.0]:
			b.kiste(Vector3(0.3 * s, 1.25, -0.25), Vector3(0.24, 0.07, 0.1), B.f("7ba852"), Vector3(0, 0, 0.3 * s))


static func _fernseher(b: B) -> void:
	for k in 24:   # dicker liegender Stamm, vorn offen: ein Ring aus Klötzen
		var w := k * TAU / 24.0
		b.kiste(Vector3(cos(w) * 1.62, 1.75 + sin(w) * 1.45, 0.25), Vector3(0.34, 0.45, 1.5), B.f(["4a4468", "565080", "3f3a5c"][k % 3]), Vector3(0, 0, w))
	b.kiste(Vector3(0, 1.75, 0.95), Vector3(3.0, 2.6, 0.1), B.f("22204a"))
	for k in 14:
		b.kugel(Vector3(-1.2 + 0.185 * k, 1.2 + 1.5 * fposmod(k * 0.618, 1.0), 0.88), 0.045, B.f("ffe9a0", true), 5, 3)
	b.kiste(Vector3(0, 0.72, 0.3), Vector3(2.3, 0.2, 1.3), B.f("8a5e36"))   # Bühne
	for s in [-1.0, 1.0]:
		b.kiste(Vector3(1.0 * s, 0.15, 0.3), Vector3(0.4, 0.32, 1.0), B.f("6a4629"))
		b.rohr([Vector3(0.12 * s, 3.2, 0.2), Vector3(0.75 * s, 4.3, 0.2)], [0.04], 5, B.f("b9c4cc"))
		b.kugel(Vector3(0.75 * s, 4.35, 0.2), 0.12, B.f("ff7a6a", true), 7, 4)
	for k in 3:   # Knöpfe
		b.loft([B.ring(Vector3(1.62, 2.3 - 0.45 * k, -0.5), 0.14, 8, Vector3.FORWARD), B.ring(Vector3(1.62, 2.3 - 0.45 * k, -0.62), 0.12, 8, Vector3.FORWARD)], B.f("f0c33a"))


## Kostüme der Fernsehmaus, sitzen auf dem Kopf: 0 Nachrichten-Frisur, 1 Regenschirmhut, 2 Kochmütze, 3 Helm, 4 Lockenperücke, 5 Cowboyhut
static func _hut(b: B, i: int) -> void:
	match i:
		0:
			b.kugel(Vector3(0, 0.02, 0.0), 0.3, B.f("3a2a20"), 9, 4, Vector3(1.05, 0.55, 1.0))
			b.kiste(Vector3(0.05, 0.08, -0.24), Vector3(0.4, 0.13, 0.16), B.f("3a2a20"), Vector3(0.2, 0.2, 0.12))
		1:
			for k in 8:
				var w := k * TAU / 8.0
				var w1 := (k + 1) * TAU / 8.0
				b.tri(Vector3(0, 0.5, 0), Vector3(cos(w) * 0.65, 0.2, sin(w) * 0.65), Vector3(cos(w1) * 0.65, 0.2, sin(w1) * 0.65), B.f("ffd34a") if k % 2 else B.f("4a90e0"), Vector3(0, -1, 0))
				b.tri(Vector3(0, 0.48, 0), Vector3(cos(w) * 0.65, 0.2, sin(w) * 0.65), Vector3(cos(w1) * 0.65, 0.2, sin(w1) * 0.65), B.f("b98a2a"), Vector3(0, 2, 0))
			b.rohr([Vector3(0, -0.05, 0), Vector3(0, 0.55, 0)], [0.025], 5, B.f("7a5233"))
		2:
			b.loft([B.ring(Vector3(0, -0.02, 0), 0.24, 10), B.ring(Vector3(0, 0.2, 0), 0.24, 10)], B.f("ffffff"))
			for k in 6:
				b.kugel(Vector3(cos(k * 1.05) * 0.17, 0.32, sin(k * 1.05) * 0.17), 0.19, B.f("ffffff"), 7, 5)
		3:
			b.loft([B.ring(Vector3(0, -0.05, 0), 0.34, 10), B.ring(Vector3(0, 0.14, 0), 0.3, 10), B.ring(Vector3(0, 0.26, 0), 0.12, 10)], B.f("d8372f"))
			b.kiste(Vector3(0, 0.12, 0), Vector3(0.1, 0.34, 0.66), B.f("fbf7ee"))
		4:
			for k in 14:
				b.kugel(Vector3(cos(k * 2.4) * 0.3, 0.12 + 0.12 * cos(k * 1.7), 0.05 + sin(k * 2.4) * 0.26), 0.17, B.f("f28ad0") if k % 2 else B.f("ffa8e0"), 6, 4)
		_:
			b.loft([B.ring(Vector3(0, -0.02, 0), 0.52, 12, Vector3.UP, 0.75), B.ring(Vector3(0, 0.03, 0), 0.52, 12, Vector3.UP, 0.75)], B.f("9a6434"))
			b.loft([B.ring(Vector3(0, 0.03, 0), 0.24, 10), B.ring(Vector3(0, 0.32, 0), 0.2, 10)], B.f("b0763e"))


## Was der Esel vor der Stirn trägt, Fuß im Ursprung: 0 Eiswaffel, 1 Möhre, 2 Pümpel, 3 Trompete, 4 Partyhut, 5 Regenschirm (zu)
static func _horn(b: B, i: int) -> void:
	match i:
		0:
			b.loft([B.ring(Vector3.ZERO, 0.13, 9), B.ring(Vector3(0, 0.6, 0), 0.012, 9)], [B.f("e6ae5a")])
			for k in 4:
				b.loft([B.ring(Vector3(0, 0.05 + 0.12 * k, 0), 0.128 - 0.024 * k, 9), B.ring(Vector3(0, 0.08 + 0.12 * k, 0), 0.128 - 0.024 * k, 9)], B.f("c98a3a"), false, false)
		1:
			b.loft([B.ring(Vector3.ZERO, 0.11, 8), B.ring(Vector3(0, 0.12, 0), 0.12, 8), B.ring(Vector3(0, 0.7, 0), 0.012, 8)], B.f("f2852a"))
			for k in 3:
				b.kiste(Vector3(0.07 * (k - 1), -0.05, 0.05), Vector3(0.05, 0.2, 0.05), B.f("5fae3a"), Vector3(0.5, 0, 0.5 * (k - 1)))
		2:
			b.loft([B.ring(Vector3.ZERO, 0.2, 10), B.ring(Vector3(0, 0.12, 0), 0.17, 10), B.ring(Vector3(0, 0.2, 0), 0.06, 10)], B.f("d8473a"))
			b.rohr([Vector3(0, 0.18, 0), Vector3(0, 0.85, 0)], [0.035], 6, B.f("d9a868"))
		3:
			b.loft([B.ring(Vector3.ZERO, 0.05, 8), B.ring(Vector3(0, 0.5, 0), 0.06, 8), B.ring(Vector3(0, 0.72, 0), 0.22, 8)], B.f("f2bd33"))
			for k in 3:
				b.kiste(Vector3(0, 0.22 + 0.1 * k, -0.08), Vector3(0.05, 0.05, 0.08), B.f("fbf3dc"))
		4:
			b.loft([B.ring(Vector3.ZERO, 0.17, 9), B.ring(Vector3(0, 0.5, 0), 0.015, 9)], [B.f("4ab0e0")])
			b.kugel(Vector3(0, 0.52, 0), 0.08, B.f("ffd34a"), 7, 4)
			for k in 6:
				b.kugel(Vector3(cos(k * 2.0) * (0.15 - 0.02 * k), 0.05 + 0.07 * k, sin(k * 2.0) * (0.15 - 0.02 * k)), 0.03, B.f("e0473c"), 5, 3)
		_:
			b.loft([B.ring(Vector3(0, 0.1, 0), 0.03, 8), B.ring(Vector3(0, 0.25, 0), 0.11, 8), B.ring(Vector3(0, 0.75, 0), 0.02, 8)], [B.f("8a5cc2"), B.f("9f72d8")])
			b.rohr([Vector3(0, -0.02, 0), Vector3(0, 0.9, 0)], [0.022], 5, B.f("3a3a42"))


static func _zollhaus(b: B) -> void:
	b.kiste(Vector3(0, 0.55, 0), Vector3(1.7, 1.1, 1.3), B.f("8a5aa8"))
	for k in 5:
		b.kiste(Vector3(-0.68 + 0.34 * k, 0.55, -0.66), Vector3(0.28, 1.0, 0.05), B.f(["9a6abc", "fbf7ee"][k % 2]))
	b.kiste(Vector3(0, 1.13, -0.3), Vector3(1.95, 0.1, 1.0), B.f("d9a441"))
	for x in [-0.8, 0.8]:
		b.kiste(Vector3(x, 1.8, 0.0), Vector3(0.12, 1.3, 0.12), B.f("6a4629"))
		b.kiste(Vector3(x, 1.8, 0.6), Vector3(0.12, 1.3, 0.12), B.f("6a4629"))
	b.kiste(Vector3(0, 1.75, 0.62), Vector3(1.6, 1.3, 0.08), B.f("7a4a94"))
	b.kiste(Vector3(0, 2.52, 0.15), Vector3(2.3, 0.16, 1.8), B.f("4a2f5c"), Vector3(-0.12, 0, 0))
	b.kiste(Vector3(0, 2.66, 0.2), Vector3(2.0, 0.14, 1.5), B.f("5f3f74"), Vector3(-0.12, 0, 0))


static func _kram(b: B, i: int) -> void:
	match i:
		0:   # Badeente mit Sonnenbrille
			b.kugel(Vector3(0, 0.0, 0.05), 0.22, B.f("ffd22e"), 9, 5, Vector3(1, 0.8, 1.25))
			b.kugel(Vector3(0, 0.24, -0.1), 0.15, B.f("ffd22e"), 9, 5)
			b.kiste(Vector3(0, 0.2, -0.27), Vector3(0.12, 0.05, 0.12), B.f("f2852a"))
			b.kiste(Vector3(0, 0.28, -0.23), Vector3(0.28, 0.08, 0.04), B.f("1b1620"))
		1:   # Kaktus im Topf
			b.loft([B.ring(Vector3(0, -0.25, 0), 0.13, 8), B.ring(Vector3(0, -0.02, 0), 0.18, 8)], B.f("c8603a"))
			b.rohr([Vector3(0, -0.04, 0), Vector3(0, 0.45, 0), Vector3(0, 0.55, 0)], [0.12, 0.12, 0.03], 8, B.f("4f9a4a"))
			b.rohr([Vector3(0.1, 0.15, 0), Vector3(0.26, 0.18, 0), Vector3(0.27, 0.38, 0)], [0.06, 0.06, 0.05], 6, B.f("5aa855"))
			b.kugel(Vector3(0, 0.58, 0), 0.07, B.f("f26aa8"), 6, 4)
		2:   # Gabel, viel zu groß
			b.rohr([Vector3(0, -0.45, 0), Vector3(0, 0.2, 0)], [0.05, 0.04], 6, B.f("c9d2d8"))
			b.kiste(Vector3(0, 0.26, 0), Vector3(0.34, 0.1, 0.05), B.f("dfe6ea"))
			for k in 4:
				b.kiste(Vector3(-0.14 + 0.093 * k, 0.45, 0), Vector3(0.045, 0.34, 0.04), B.f("dfe6ea"))
		3:   # Unterhose mit Herzen
			b.kiste(Vector3(0, 0.12, 0), Vector3(0.56, 0.2, 0.14), B.f("fbf7ee"))
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(0.16 * s, -0.06, 0), Vector3(0.24, 0.2, 0.14), B.f("fbf7ee"))
				b.kugel(Vector3(0.14 * s, 0.1, -0.07), 0.06, B.f("e0475a"), 6, 3, Vector3(1, 1, 0.3))
			b.kiste(Vector3(0, 0.23, 0), Vector3(0.58, 0.05, 0.16), B.f("e0475a"))
		_:   # Goldfisch im Glas
			b.kugel(Vector3.ZERO, 0.26, B.f("8fd8f0"), 10, 6, Vector3(1, 0.9, 1))
			b.loft([B.ring(Vector3(0, 0.2, 0), 0.17, 10), B.ring(Vector3(0, 0.26, 0), 0.2, 10)], B.f("e8f8ff"))
			b.kugel(Vector3(0, 0.0, -0.21), 0.1, B.f("ff8a2a"), 7, 4, Vector3(1.4, 0.9, 0.5))
			b.kiste(Vector3(0.17, 0.0, -0.21), Vector3(0.1, 0.16, 0.04), B.f("ff8a2a"))
			b.auge(Vector3(-0.07, 0.03, -0.27), 0.035)
