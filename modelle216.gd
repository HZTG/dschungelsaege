extends RefCounted
## Runde 216: die Modelle der neuen Orte (fern_axtbaum, fern_zeit, fern_karla, fern_skelett, riesentraum, riesenei), alle aus baukasten.gd gebaut.
## So kommt keine Modell-Datei dazu. bild_von(Name) gibt den Baukasten zurück, netz(Name) das fertige Netz (einmal gebaut, dann gemerkt).

const B := preload("res://baukasten.gd")
const WOLLE := ["e0473c", "f4b63a", "3f8fd6", "f6efe0", "5fb04a", "e87aa8", "8a5cc2", "f28a2e"]
const RINDE := "7a5233"
static var _da := {}


static func netz(nm: String) -> ArrayMesh:
	if not _da.has(nm):
		_da[nm] = bild_von(nm).mesh(nm)
	return _da[nm]


static func bild_von(nm: String) -> B:
	var b := B.new(hash(nm) % 9999)
	var z := nm.right(1).to_int()
	match nm.get_slice("_", 0):
		"ax": _axtbaum(b, nm)
		"zm": _zeit(b, nm)
		"ka": _karla(b, nm, nm.get_slice("_", 2).to_int())
		"kn": _knochen(b, nm.get_slice("_", 1).to_int())
		"tr": _traum(b, nm)
		"ei": _ei(b, nm, z)
		"sk": _kroete(b, nm)
		"se": _see(b, nm)
		"bild": _bild(b, nm)
	return b


## Zusammengesetzt, nur für die kleinen Bilder in icons/
const BILDER := {
	"bild_11": [["ax_stamm", Vector3.ZERO, Vector3.ZERO, 1.0], ["ax_krone", Vector3(0, 4.7, 0), Vector3.ZERO, 1.0], ["ax_mund", Vector3(0, 2.4, -0.66), Vector3.ZERO, 1.0], ["ax_arm", Vector3(0.62, 3.1, -0.1), Vector3(0.4, -0.8, 0), 1.1],
		["ax_axt", Vector3(2.0, 3.7, -1.3), Vector3(-0.2, -1.2, 0), 1.6], ["ax_arm", Vector3(-0.62, 3.1, -0.1), Vector3(-0.3, 0.9, 0), 1.0]],
	"bild_14": [["zm_kasten", Vector3.ZERO, Vector3.ZERO, 1.0], ["zm_uhr", Vector3(0, 3.35, 0.9), Vector3.ZERO, 1.25], ["zm_zeiger", Vector3(0, 3.35, 0.66), Vector3(0, 0, -0.9), 1.3], ["zm_zeiger", Vector3(0, 3.35, 0.63), Vector3(0, 0, 0.7), 1.0], ["zm_schirm", Vector3(1.25, 2.7, -0.55), Vector3.ZERO, 0.8]],
	"bild_15": [["ka_rock", Vector3(0, 0, 1.4), Vector3.ZERO, 1.0], ["ka_rumpf", Vector3(0, 3.75, 2.3), Vector3.ZERO, 1.0], ["ka_kopf", Vector3(0, 6.5, 2.25), Vector3.ZERO, 1.25], ["ka_arm", Vector3(-1.15, 5.9, 2.3), Vector3(0.12, -0.42, 0), 1.0], ["ka_arm", Vector3(1.15, 5.9, 2.3), Vector3(0.12, 0.42, 0), 1.0],
		["ka_nadel", Vector3(-0.6, 5.4, 0.3), Vector3(0.3, 0, -0.7), 1.0], ["ka_nadel", Vector3(0.6, 5.4, 0.3), Vector3(0.3, 0, 0.7), 1.0], ["ka_socke_8", Vector3(0, 4.6, -0.6), Vector3(0, 0.7, 0), 0.7], ["ka_wolle_0", Vector3(2.9, 1.1, -2.6), Vector3.ZERO, 1.1]],
	"bild_17": [["kn_0", Vector3.ZERO, Vector3.ZERO, 1.0], ["kn_1", Vector3(0, -0.12, -0.15), Vector3(-0.25, 0, 0), 1.0]],
	"bild_9": [["ei_ganz", Vector3(0, 0.6, 0), Vector3(0, 0, 0.08), 3.0], ["ei_nest", Vector3.ZERO, Vector3.ZERO, 0.85]],
	"bild_9b": [["sk_panzer", Vector3.ZERO, Vector3.ZERO, 1.0], ["sk_kopf", Vector3(0, -0.1, -3.6), Vector3.ZERO, 1.0], ["sk_flosse", Vector3(2.7, -0.3, -1.6), Vector3(0, 0, 0.25), 1.0], ["sk_flosse", Vector3(-2.7, -0.3, -1.6), Vector3(0, PI, 0.25), 1.0]],
}


static func _bild(b: B, nm: String) -> void:
	for e in BILDER[nm]:
		b.dazu(bild_von(e[0]), Transform3D(Basis.from_euler(e[2]).scaled(Vector3.ONE * e[3]), e[1]))


static func bogen(a: Vector3, m: Vector3, e: Vector3, n := 5) -> Array:
	var p := []
	for i in n + 1:
		var t := float(i) / n
		p.append(a.lerp(m, t).lerp(m.lerp(e, t), t))
	return p


# ---------------------------------------------------------------- Der Baum mit der Axt

static func _axtbaum(b: B, nm: String) -> void:
	var r := B.f(RINDE)
	match nm:
		"ax_stamm":
			b.rohr([Vector3(0, 0, 0), Vector3(0, 0.5, 0), Vector3(0.05, 1.6, 0), Vector3(-0.05, 3.2, 0), Vector3(0, 4.6, 0)], [1.15, 0.85, 0.72, 0.66, 0.5], 9, [B.f("6a4629"), r, r, B.f("875c3a")])
			for i in 6:
				var w := TAU * i / 6.0 + 0.3
				b.rohr(bogen(Vector3(cos(w) * 0.6, 0.5, sin(w) * 0.6), Vector3(cos(w) * 1.1, 0.35, sin(w) * 1.1), Vector3(cos(w) * 1.75, -0.05, sin(w) * 1.75), 3), [0.32, 0.25, 0.18, 0.07], 6, B.f("6a4629"))
			for i in 5:   # Kerben: die hat er sich selbst geschlagen
				b.kiste(Vector3(0.62 - 0.02 * i, 1.0 + 0.17 * i, -0.36), Vector3(0.1, 0.05, 0.3), B.f("e8c48c"), Vector3(0, 0.6, 0.12))
			for s in [-1.0, 1.0]:
				b.auge(Vector3(0.27 * s, 3.05, -0.55), 0.23)
			b.kugel(Vector3(0, 2.72, -0.72), 0.15, B.f("8f6440"), 7, 4, Vector3(1, 0.9, 1.2))
		"ax_mund":
			b.kugel(Vector3.ZERO, 0.26, B.f("2b1712"), 9, 5, Vector3(1.2, 0.8, 0.5))
			b.kiste(Vector3(0, 0.12, -0.1), Vector3(0.3, 0.09, 0.08), B.f("fbf6e6"))
			b.kugel(Vector3(0, -0.1, -0.07), 0.12, B.f("d8616a"), 7, 4, Vector3(1.2, 0.6, 0.6))
		"ax_braue":
			b.kiste(Vector3.ZERO, Vector3(0.42, 0.11, 0.12), B.f("4c7a2c"))
		"ax_krone":
			for e in [[0, 0.5, 0, 1.5], [-1.15, 0.25, 0.2, 1.05], [1.15, 0.3, 0.1, 1.1], [0.2, 0.2, 1.1, 1.05], [-0.1, 1.55, 0.1, 1.05], [0.1, 0.35, -0.9, 0.8]]:
				b.kugel(Vector3(e[0], e[1], e[2]), e[3], [B.f("3f7d2e"), B.f("4c9136"), B.f("5aa53f"), B.f("6ab648")], 9, 5, Vector3(1, 0.8, 1))
			b.kiste(Vector3(0, 0.6, -1.62), Vector3(1.5, 0.22, 0.12), B.f("d8372f"))   # rotes Stirnband, wie die Holzfäller
			b.kiste(Vector3(0.78, 0.42, -1.55), Vector3(0.18, 0.5, 0.08), B.f("d8372f"), Vector3(0, 0, 0.5))
		"ax_arm":   # Schulter im Ursprung, zeigt nach vorn (-Z)
			b.rohr([Vector3.ZERO, Vector3(0, -0.12, -0.7), Vector3(0, 0.02, -1.45)], [0.24, 0.17, 0.13], 7, r)
			for s in [-1.0, 0.0, 1.0]:
				b.rohr([Vector3(0, 0.02, -1.4), Vector3(0.11 * s, 0.1, -1.6), Vector3(0.08 * s, 0.17, -1.72)], [0.07, 0.06, 0.03], 5, B.f("875c3a"))
			b.kugel(Vector3(0.05, 0.1, -0.75), 0.2, B.f("5aa53f"), 6, 4, Vector3(1.3, 0.5, 1))
		"ax_axt":
			b.rohr([Vector3(0, -0.5, 0), Vector3(0.02, 0.5, 0.04), Vector3(0, 1.45, 0)], [0.07, 0.065, 0.075], 7, B.f("c99a5b"))
			b.scheibe([Vector2(-0.16, 1.1), Vector2(0.2, 1.05), Vector2(0.62, 0.86), Vector2(0.7, 1.2), Vector2(0.62, 1.55), Vector2(0.2, 1.36), Vector2(-0.16, 1.32)], 0.14, B.f("b9c4cc"))
			b.scheibe([Vector2(0.58, 0.88), Vector2(0.74, 0.84), Vector2(0.84, 1.2), Vector2(0.74, 1.57), Vector2(0.58, 1.53)], 0.05, B.f("eef4f7"))
			b.kiste(Vector3(0, 1.42, 0), Vector3(0.2, 0.18, 0.2), B.f("e0473c"))
		"ax_puppe":   # Übungs-Holzfäller aus Stroh
			b.rohr([Vector3(0, 0, 0), Vector3(0, 1.5, 0)], [0.07, 0.07], 6, B.f("9c7446"))
			b.loft([B.ring(Vector3(0, 0.45, 0), 0.28, 8), B.ring(Vector3(0, 0.8, 0), 0.36, 8), B.ring(Vector3(0, 1.25, 0), 0.26, 8)], [B.f("c8403a"), B.f("b23530")])
			b.kiste(Vector3(0, 1.1, 0), Vector3(1.3, 0.13, 0.13), B.f("e6c766"))
			b.kugel(Vector3(0, 1.55, 0), 0.25, B.f("ecd07a"), 8, 5)
			b.loft([B.ring(Vector3(0, 1.68, 0), 0.32, 8), B.ring(Vector3(0, 1.74, 0), 0.3, 8), B.ring(Vector3(0, 1.95, 0), 0.17, 8)], B.f("f2b12c"))
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(0.09 * s, 1.58, -0.23), Vector3(0.06, 0.06, 0.05), B.f("2a1f1a"))
				for k in 4:
					b.kiste(Vector3(0.68 * s, 1.1 + 0.03 * (k - 2), 0.03 * (k - 1.5)), Vector3(0.22, 0.03, 0.03), B.f("f3dd8f"), Vector3(0, 0.3 * (k - 1.5), 0.2 * (k - 1.5)))
			b.kiste(Vector3(0, 1.45, -0.25), Vector3(0.16, 0.03, 0.04), B.f("2a1f1a"))
		"ax_laub":
			for i in 26:
				var w := i * 2.4
				var d := 0.28 * sqrt(i)
				b.kugel(Vector3(cos(w) * d, 0.42 - 0.2 * d, sin(w) * d), 0.34, B.f(["d9792b", "e8a93a", "b8542a", "8fae3c"][i % 4]), 5, 3, Vector3(1.2, 0.5, 1))
		"ax_tafel":
			for s in [-0.75, 0.75]:
				b.rohr([Vector3(s, 0, 0), Vector3(s, 1.75, 0)], [0.09, 0.07], 6, B.f("6a4629"))
			b.kiste(Vector3(0, 1.25, 0), Vector3(1.85, 0.95, 0.12), B.f("a9793f"))
			b.kiste(Vector3(0, 1.25, -0.05), Vector3(1.68, 0.8, 0.08), B.f("3b2a1e"))
			b.kiste(Vector3(0, 1.84, 0), Vector3(2.1, 0.13, 0.4), B.f("4c9136"), Vector3(0.15, 0, 0))


# ---------------------------------------------------------------- Die falsche Zeitmaschine

static func _zeit(b: B, nm: String) -> void:
	var messing := B.f("d9a441")
	match nm:
		"zm_kasten":   # eine Badewanne auf einem Holzgestell, mit allem, was gerade da war
			b.kiste(Vector3(0, 0.22, 0), Vector3(3.6, 0.28, 2.6), B.f("8a5e36"))
			for x in [-1.55, 1.55]:
				for z in [-1.05, 1.05]:
					b.kiste(Vector3(x, 0.1, z), Vector3(0.35, 0.34, 0.35), B.f("5f3f24"))
			b.loft([B.ring(Vector3(0, 0.36, 0), 0.85, 12, Vector3.UP, 0.62), B.ring(Vector3(0, 0.75, 0), 1.15, 12, Vector3.UP, 0.66), B.ring(Vector3(0, 1.15, 0), 1.3, 12, Vector3.UP, 0.68)], [B.f("dfe9ee"), B.f("f4f8fa")], false)
			b.loft([B.ring(Vector3(0, 1.15, 0), 1.38, 12, Vector3.UP, 0.7), B.ring(Vector3(0, 1.24, 0), 1.38, 12, Vector3.UP, 0.7)], B.f("6fb7d6"))
			b.kiste(Vector3(0, 1.0, 0.35), Vector3(1.1, 0.16, 0.5), B.f("c8403a"))   # Polster
			for s in [-1.0, 1.0]:   # Rohre links und rechts
				b.rohr([Vector3(1.55 * s, 0.35, 0.9), Vector3(1.6 * s, 2.0, 0.95), Vector3(1.2 * s, 2.9, 0.95), Vector3(0.35 * s, 3.1, 0.95)], [0.11], 7, messing)
				b.loft([B.ring(Vector3(1.6 * s, 1.5, 0.93), 0.17, 8), B.ring(Vector3(1.6 * s, 1.62, 0.93), 0.17, 8)], B.f("b67d28"))
			b.kiste(Vector3(1.25, 1.75, -0.55), Vector3(0.12, 1.1, 0.12), B.f("7a5233"))
			b.kiste(Vector3(-1.45, 0.85, -0.7), Vector3(0.7, 0.95, 0.5), B.f("5a8f4a"))   # Kasten mit Knöpfen
			for i in 6:
				b.kugel(Vector3(-1.65 + 0.2 * (i % 3), 1.05 - 0.22 * (i / 3), -0.97), 0.06, B.f(["ff5a4a", "ffd34a", "5ad0ff", "8aff6a", "ff8ad8", "ffffff"][i], true), 6, 4)
			b.rohr([Vector3(-1.45, 1.3, -0.7), Vector3(-1.45, 1.8, -0.7)], [0.05], 6, B.f("b9c4cc"))
			b.kugel(Vector3(-1.45, 1.88, -0.7), 0.13, B.f("ff5a4a"), 7, 5)
		"zm_uhr":   # Mitte im Ursprung, Zifferblatt nach vorn
			b.loft([B.ring(Vector3(0, 0, 0.14), 1.0, 14, Vector3.FORWARD), B.ring(Vector3(0, 0, -0.1), 1.05, 14, Vector3.FORWARD)], messing)
			b.loft([B.ring(Vector3(0, 0, -0.09), 0.9, 14, Vector3.FORWARD), B.ring(Vector3(0, 0, -0.13), 0.88, 14, Vector3.FORWARD)], B.f("fbf3dc"))
			for i in 12:
				var w := TAU * i / 12.0
				b.kiste(Vector3(sin(w) * 0.74, cos(w) * 0.74, -0.14), Vector3(0.06, 0.16 if i % 3 == 0 else 0.08, 0.04), B.f("d8372f") if i == 11 else B.f("3a2a1c"), Vector3(0, 0, -w))
			for s in [-1.0, 1.0]:
				b.kugel(Vector3(0.62 * s, 1.0, 0), 0.32, messing, 8, 5, Vector3(1, 0.8, 0.8))
			b.kiste(Vector3(0, 1.18, 0), Vector3(0.12, 0.35, 0.12), B.f("7a5233"))
		"zm_zeiger":
			b.kiste(Vector3(0, 0.3, 0), Vector3(0.09, 0.72, 0.04), B.f("3a2a1c"), Vector3.ZERO, 0.4)
			b.kugel(Vector3.ZERO, 0.09, B.f("d8372f"), 7, 4)
		"zm_rad":   # Zahnrad, Achse nach vorn
			b.loft([B.ring(Vector3(0, 0, 0.06), 0.42, 12, Vector3.FORWARD), B.ring(Vector3(0, 0, -0.06), 0.42, 12, Vector3.FORWARD)], B.f("b67d28"))
			for i in 10:
				var w := TAU * i / 10.0
				b.kiste(Vector3(cos(w) * 0.46, sin(w) * 0.46, 0), Vector3(0.16, 0.13, 0.11), messing, Vector3(0, 0, w))
			b.kiste(Vector3(0.18, 0, -0.08), Vector3(0.12, 0.12, 0.04), B.f("fbf3dc"))
		"zm_schirm":
			var p := []
			for i in 8:
				p.append(Vector3(cos(TAU * i / 8.0) * 1.0, 0, sin(TAU * i / 8.0) * 1.0))
			for i in 8:
				b.tri(Vector3(0, 0.55, 0), p[i], p[(i + 1) % 8], B.f("e0473c") if i % 2 == 0 else B.f("fbf3dc"), Vector3(0, -0.4, 0))
				b.tri(Vector3(0, 0.5, 0), p[i], p[(i + 1) % 8], B.f("8a2f28"), Vector3(0, 2.0, 0))
			b.rohr([Vector3(0, -1.0, 0), Vector3(0, 0.65, 0)], [0.04], 5, B.f("7a5233"))


# ---------------------------------------------------------------- Karla, die Riesin mit dem Strickzeug

static func _karla(b: B, nm: String, n: int) -> void:
	var haut := B.f("e9b48c")
	match nm.get_slice("_", 1):
		"rock":   # sie sitzt auf einem Felsen, die Knie nach vorn
			b.loft([B.ring(Vector3(0, 0, 1.2), 2.7, 10), B.ring(Vector3(0, 1.6, 1.3), 2.3, 10), B.ring(Vector3(0, 2.3, 1.3), 1.7, 10)], [B.f("8c8a86"), B.f("a5a39d")])
			b.loft([B.ring(Vector3(0, 2.0, 1.0), 2.2, 12), B.ring(Vector3(0, 3.1, 0.9), 1.9, 12), B.ring(Vector3(0, 3.9, 0.9), 1.25, 12)], [B.f("3f6fa8"), B.f("4a80bd")])
			for s in [-1.0, 1.0]:
				b.rohr([Vector3(0.75 * s, 2.9, 0.4), Vector3(0.95 * s, 3.0, -1.3), Vector3(0.95 * s, 2.6, -1.85)], [0.95, 0.85, 0.7], 9, B.f("4a80bd"))
				b.rohr([Vector3(0.95 * s, 2.5, -1.75), Vector3(0.98 * s, 0.7, -1.8)], [0.45, 0.36], 8, [B.f("f6efe0")])
				for k in 3:
					b.loft([B.ring(Vector3(0.96 * s, 1.0 + 0.5 * k, -1.79), 0.44, 8), B.ring(Vector3(0.96 * s, 1.2 + 0.5 * k, -1.78), 0.45, 8)], B.f("e0473c"))
				b.kugel(Vector3(1.0 * s, 0.4, -2.2), 0.6, B.f("7a4a2a"), 9, 5, Vector3(0.95, 0.72, 1.6))
			b.kiste(Vector3(0, 3.35, -0.75), Vector3(1.9, 0.12, 1.9), B.f("f6efe0"), Vector3(0.06, 0, 0))   # Schürze
			b.kiste(Vector3(0, 2.6, -1.9), Vector3(1.0, 1.0, 0.1), B.f("f6efe0"))
		"rumpf":   # Hüfte im Ursprung
			b.loft([B.ring(Vector3(0, -0.2, 0), 1.25, 12, Vector3.UP, 0.85), B.ring(Vector3(0, 1.0, 0), 1.4, 12, Vector3.UP, 0.85), B.ring(Vector3(0, 2.2, 0), 1.2, 12, Vector3.UP, 0.75), B.ring(Vector3(0, 2.75, 0), 0.5, 12)], [B.f("c8574a"), B.f("d8695a"), B.f("d8695a")])
			for i in 3:
				b.kugel(Vector3(0, 0.5 + 0.6 * i, -1.16 + 0.08 * i), 0.12, B.f("f4d36a"), 7, 4)
			b.loft([B.ring(Vector3(0, 2.45, 0), 0.95, 10, Vector3.UP, 0.8), B.ring(Vector3(0, 2.8, 0), 0.62, 10)], B.f("f6efe0"))
		"kopf":   # Hals im Ursprung
			b.rohr([Vector3(0, -0.2, 0), Vector3(0, 0.4, 0)], [0.42, 0.4], 9, haut)
			b.kugel(Vector3(0, 1.15, 0), 1.0, haut, 12, 8, Vector3(1.05, 1.0, 0.95))
			for s in [-1.0, 1.0]:
				b.kugel(Vector3(0.6 * s, 0.85, -0.72), 0.22, B.f("ec8f84"), 7, 4, Vector3(1, 0.8, 0.5))
				b.kugel(Vector3(1.03 * s, 1.1, 0), 0.2, haut, 7, 4)
				b.kugel(Vector3(1.05 * s, 0.82, 0), 0.1, B.f("f4d36a"), 6, 4)
				b.auge(Vector3(0.38 * s, 1.25, -0.78), 0.2)
				for k in 12:   # Brille
					var w := TAU * k / 12.0
					b.kiste(Vector3(0.4 * s + cos(w) * 0.33, 1.24 + sin(w) * 0.33, -1.03), Vector3(0.18, 0.05, 0.05), B.f("b67d28"), Vector3(0, 0, w + PI / 2))
			b.kugel(Vector3(0, 0.98, -1.0), 0.19, B.f("e09a78"), 8, 5)
			b.rohr(bogen(Vector3(-0.3, 0.68, -0.86), Vector3(0, 0.5, -1.04), Vector3(0.3, 0.68, -0.86), 4), [0.05], 5, B.f("a83a3a"))
			b.kugel(Vector3(0, 1.6, 0.16), 1.0, B.f("d9d6d2"), 11, 6, Vector3(1.1, 0.72, 0.98))
			b.kugel(Vector3(0, 2.45, 0.2), 0.52, B.f("ece9e4"), 9, 6)
			b.rohr([Vector3(-1.0, 2.75, 0.2), Vector3(1.0, 2.2, 0.15)], [0.06], 5, B.f("8a5e36"))
		"arm":   # Schulter im Ursprung, Unterarm nach vorn
			b.rohr([Vector3.ZERO, Vector3(0, -1.1, -0.35), Vector3(0, -1.35, -0.9)], [0.45, 0.4, 0.36], 9, B.f("d8695a"))
			b.rohr([Vector3(0, -1.32, -0.85), Vector3(0, -1.05, -1.7)], [0.36, 0.3], 9, [B.f("f6efe0")])
			b.kugel(Vector3(0, -0.95, -1.95), 0.4, haut, 9, 5, Vector3(0.9, 0.8, 1))
			for k in 3:
				b.kugel(Vector3(-0.2 + 0.2 * k, -0.82, -2.2), 0.15, haut, 6, 4)
		"nadel":   # ein ganzer Baumstamm, oben noch grün
			b.rohr([Vector3(0, -1.6, 0), Vector3(0.03, 0.6, 0), Vector3(0, 2.6, 0)], [0.09, 0.2, 0.24], 8, [B.f("e8c48c"), B.f(RINDE)])
			b.loft([B.ring(Vector3(0, 2.6, 0), 0.24, 8), B.ring(Vector3(0, 2.66, 0), 0.2, 8)], B.f("e8c48c"))
			b.rohr([Vector3(0.15, 1.7, 0), Vector3(0.55, 2.1, 0)], [0.07, 0.04], 5, B.f(RINDE))
			b.kugel(Vector3(0.62, 2.2, 0), 0.27, B.f("5aa53f"), 7, 4, Vector3(1.2, 0.7, 1))
		"wolle":
			var c := B.f(WOLLE[n])
			b.kugel(Vector3.ZERO, 1.0, c, 12, 8)
			for k in 7:   # Fäden rundherum
				var a := Vector3(sin(k * 1.9), cos(k * 1.3) * 0.8, cos(k * 2.3)).normalized()
				var r := B.ring(Vector3.ZERO, 1.03, 12, a, 1.0, k)
				for i in 12:
					b.rohr([r[i], r[(i + 1) % 12]], [0.055], 4, B.hell(c, 0.82 if k % 2 == 0 else 1.18))
		"socke":   # n Reihen hängen an der Nadel, jede in der Farbe ihres Knäuels: erst der Schaft, dann der Fuß
			_socke(b, n, 8)


## Eine Riesensocke, Öffnung oben im Ursprung, Zehen nach -Z. n von 8 Streifen
static func _socke(b: B, n: int, alle: int) -> void:
	var pfad := bogen(Vector3(0, 0, 0), Vector3(0, -2.7, 0.35), Vector3(0, -2.75, -2.1), alle * 2)
	for i in mini(n, alle):
		var r := []
		for k in 3:
			var j := i * 2 + k
			var ri: Vector3 = pfad[mini(j + 1, pfad.size() - 1)] - pfad[maxi(j - 1, 0)]
			r.append(B.ring(pfad[j], (0.62 if j < 3 else 0.55) + 0.1 * sin(PI * clampf((j - 5.0) / 8.0, 0, 1)) - (0.2 if j == alle * 2 else 0.0), 10, ri))
		b.loft(r, B.f(WOLLE[i]), i == alle - 1 or i == n - 1, i == 0)


# ---------------------------------------------------------------- Klapperich, das Riesenskelett: zwölf Knochen

static func _bein(b: B, a: Vector3, e: Vector3, r: float, c: Color) -> void:
	b.rohr([a, a.lerp(e, 0.2), a.lerp(e, 0.8), e], [r * 1.3, r * 0.8, r * 0.75, r * 1.2], 7, c)
	var q := (e - a).normalized().cross(Vector3.RIGHT).normalized()
	for p in [a, e]:
		for s in [-1.0, 1.0]:
			b.kugel(p + q * r * 0.8 * s, r * 1.15, c, 7, 4)


static func _knochen(b: B, i: int) -> void:
	var c := B.f("efe6cf")
	var d := B.f("d9cba8")
	match i:
		0:   # Schädel, Nacken im Ursprung
			b.kugel(Vector3(0, 0.25, -0.55), 0.72, c, 10, 6, Vector3(0.95, 0.9, 1.05))
			b.loft([B.ring(Vector3(0, 0.12, -0.9), 0.52, 8, Vector3.FORWARD, 0.8), B.ring(Vector3(0, 0.02, -1.7), 0.42, 8, Vector3.FORWARD, 0.7), B.ring(Vector3(0, 0.0, -2.15), 0.3, 8, Vector3.FORWARD, 0.7)], c)
			for s in [-1.0, 1.0]:
				b.kugel(Vector3(0.4 * s, 0.42, -0.98), 0.27, B.f("231a14"), 8, 5)
				b.kugel(Vector3(0.44 * s, 0.44, -1.16), 0.11, B.f("8dffb0", true), 7, 4)
				b.kugel(Vector3(0.13 * s, 0.16, -2.1), 0.08, B.f("231a14"), 6, 4)
				for k in 5:
					b.rohr([Vector3(0.3 * s, -0.2, -1.05 - 0.25 * k), Vector3(0.3 * s, -0.47, -1.05 - 0.25 * k)], [0.08, 0.012], 5, B.f("fffaf0"))
				b.rohr(bogen(Vector3(0.42 * s, 0.75, -0.4), Vector3(0.75 * s, 1.35, -0.1), Vector3(0.7 * s, 1.5, 0.35), 3), [0.15, 0.12, 0.07, 0.02], 6, d)
		1:   # Unterkiefer, Gelenk im Ursprung
			b.loft([B.ring(Vector3(0, -0.12, -0.2), 0.34, 8, Vector3.FORWARD, 0.5), B.ring(Vector3(0, -0.16, -1.0), 0.33, 8, Vector3.FORWARD, 0.45), B.ring(Vector3(0, -0.1, -1.6), 0.22, 8, Vector3.FORWARD, 0.45)], d)
			for s in [-1.0, 1.0]:
				for k in 4:
					b.rohr([Vector3(0.22 * s, 0.0, -0.65 - 0.25 * k), Vector3(0.22 * s, 0.24, -0.65 - 0.25 * k)], [0.07, 0.012], 5, B.f("fffaf0"))
		2:   # Hals, von der Brust nach vorn oben
			for k in 5:
				var p := Vector3(0, 0.3 * k + 0.08, -0.3 * k)
				b.kugel(p, 0.24 - 0.012 * k, c if k % 2 == 0 else d, 8, 4, Vector3(1.1, 0.9, 0.9))
				b.rohr([p, p + Vector3(0, 0.3, 0.26)], [0.09, 0.02], 5, d)
		3:   # Brustkorb
			for k in 5:
				var z := -0.75 + 0.4 * k
				b.kugel(Vector3(0, 0, z), 0.27, c, 8, 4)
				b.rohr([Vector3(0, 0.1, z), Vector3(0, 0.62, z + 0.18)], [0.1, 0.03], 5, d)
				for s in [-1.0, 1.0]:
					b.rohr(bogen(Vector3(0.1 * s, 0.05, z), Vector3((1.5 - 0.1 * absf(k - 2)) * s, -0.2, z - 0.05), Vector3(0.2 * s, -1.35, z - 0.2), 5), [0.12, 0.11, 0.1, 0.09, 0.08], 6, c if k % 2 == 0 else d)
			b.kiste(Vector3(0, -1.38, -0.15), Vector3(0.42, 0.16, 1.7), d)
		4:   # Rücken
			for k in 4:
				b.kugel(Vector3(0, 0.02 * k, 0.15 + 0.36 * k), 0.25, c if k % 2 == 0 else d, 8, 4)
				b.rohr([Vector3(0, 0.1, 0.15 + 0.36 * k), Vector3(0, 0.5, 0.3 + 0.36 * k)], [0.1, 0.03], 5, d)
		5:   # Becken
			b.kugel(Vector3(0, 0, 0), 0.36, c, 8, 5)
			for s in [-1.0, 1.0]:
				b.rohr(bogen(Vector3(0.1 * s, 0.05, 0), Vector3(0.9 * s, 0.35, 0.0), Vector3(0.6 * s, -0.55, 0.15), 4), [0.24, 0.28, 0.24, 0.2, 0.2], 7, d)
		6, 7, 8, 9:   # Beine: Hüfte im Ursprung, 2.4 hoch
			var v := i < 8
			_bein(b, Vector3.ZERO, Vector3(0, -1.15, -0.25 if v else 0.3), 0.17, c)
			_bein(b, Vector3(0, -1.2, -0.25 if v else 0.3), Vector3(0, -2.2, 0), 0.14, d)
			for k in 3:
				b.rohr([Vector3(0, -2.22, 0), Vector3(0.24 * (k - 1), -2.32, -0.5), Vector3(0.28 * (k - 1), -2.38, -0.68)], [0.13, 0.1, 0.03], 6, c)
		10:   # Schwanz, erste Hälfte
			for k in 5:
				b.kugel(Vector3(0, -0.05 * k, 0.32 * k), 0.23 - 0.02 * k, c if k % 2 == 0 else d, 8, 4)
		11:   # Schwanzspitze
			for k in 5:
				b.kugel(Vector3(0, 0.05 * k, 0.28 * k), 0.15 - 0.022 * k, c if k % 2 == 0 else d, 7, 4)
		12:   # der Haufen Erde am Fundort, mit einem Knochen darin
			b.kugel(Vector3.ZERO, 0.75, B.f("7a5636"), 9, 5, Vector3(1, 0.45, 1))
			_bein(b, Vector3(0.15, 0.1, 0), Vector3(-0.35, 1.05, 0.15), 0.13, c)
		13:   # Holzgestell, an dem man ihn zusammensetzt
			for x in [-1.9, 1.9]:
				for z in [-1.6, 1.7]:
					b.rohr([Vector3(x, 0, z), Vector3(x * 0.94, 4.4, z)], [0.13, 0.1], 6, B.f(RINDE))
			for z in [-1.6, 1.7]:
				b.rohr([Vector3(-2.2, 4.3, z), Vector3(2.2, 4.3, z)], [0.12], 6, B.f("8f6440"))
				b.rohr([Vector3(0, 4.3, z), Vector3(0, 3.1, z)], [0.025], 4, B.f("e6d6a8"))
			b.kiste(Vector3(2.9, 0.45, -1.8), Vector3(1.2, 0.9, 0.8), B.f("a9793f"))
			b.kiste(Vector3(2.9, 1.0, -1.8), Vector3(0.8, 0.05, 0.6), B.f("fbf3dc"), Vector3(0.12, 0.2, 0))   # der Bauplan


# ---------------------------------------------------------------- Der Traum des Riesen

static func _traum(b: B, nm: String) -> void:
	if nm.begins_with("tr_fuss_"):   # ein nackter Fuß in deiner Hautfarbe, Sohle im Ursprung, Zehen nach -Z
		var h := Color(nm.get_slice("_", 2))
		b.kugel(Vector3(0, 0.12, 0.06), 0.17, h, 9, 6, Vector3(1.0, 0.8, 1.0))
		b.kugel(Vector3(0, 0.11, -0.12), 0.18, h, 9, 6, Vector3(1.05, 0.68, 1.15))
		b.kugel(Vector3(0, 0.02, -0.14), 0.13, h.lerp(Color(1.0, 0.72, 0.72), 0.45), 8, 5, Vector3(1.1, 0.4, 0.9))   # rosa Ballen
		b.kugel(Vector3(0, 0.02, 0.09), 0.1, h.lerp(Color(1.0, 0.72, 0.72), 0.45), 8, 5, Vector3(1.1, 0.4, 1.0))
		b.rohr([Vector3(0, 0.12, 0.06), Vector3(0, 0.34, 0.04)], [0.15, 0.15], 9, h)
		for i in 5:
			b.kugel(Vector3(-0.14 + 0.07 * i, 0.1, -0.34 + 0.012 * absf(i - 2.0) * absf(i - 2.0)), 0.05 if i % 4 else 0.058, h.lightened(0.12), 7, 5, Vector3(0.85, 1.0, 1.1))
		return
	match nm:
		"tr_wolke":
			for e in [[0, 0, 0, 1.0], [0.9, -0.1, 0.1, 0.7], [-0.95, -0.12, 0, 0.75], [0.2, 0.35, 0.2, 0.7], [0, -0.1, -0.6, 0.6]]:
				b.kugel(Vector3(e[0], e[1], e[2]), e[3], [B.f("d9c8f0"), B.f("f2e6fb"), B.f("fff6fd")], 8, 5, Vector3(1, 0.72, 1))
		"tr_kissen":
			b.loft([B.ring(Vector3(0, 0, 0), 1.55, 4, Vector3.UP, 1.0, PI / 4), B.ring(Vector3(0, 0.25, 0), 1.95, 4, Vector3.UP, 1.0, PI / 4), B.ring(Vector3(0, 0.55, 0), 1.45, 4, Vector3.UP, 1.0, PI / 4), B.ring(Vector3(0, 0.7, 0), 0.6, 4, Vector3.UP, 1.0, PI / 4)], [B.f("e98fb3"), B.f("f6aeca"), B.f("fbc7da")])
			for i in 4:
				b.kugel(Vector3(1.38 * (1 if i % 2 else -1), 0.25, 1.38 * (1 if i < 2 else -1)), 0.17, B.f("ffe08a"), 6, 4)
		"tr_schaf":
			for e in [[0, 0.75, 0.1, 0.5], [0.25, 0.85, 0.35, 0.36], [-0.25, 0.85, 0.3, 0.36], [0, 0.95, -0.15, 0.36], [0, 0.7, 0.5, 0.36]]:
				b.kugel(Vector3(e[0], e[1], e[2]), e[3], B.f("fffaff"), 8, 5)
			b.kugel(Vector3(0, 0.95, -0.55), 0.25, B.f("6a5578"), 8, 5, Vector3(0.9, 1, 1.2))
			for s in [-1.0, 1.0]:
				b.auge(Vector3(0.12 * s, 1.03, -0.76), 0.07)
				b.kiste(Vector3(0.3 * s, 1.05, -0.5), Vector3(0.24, 0.07, 0.12), B.f("6a5578"), Vector3(0, 0, -0.4 * s))
				for z in [-0.2, 0.4]:
					b.rohr([Vector3(0.2 * s, 0.5, z), Vector3(0.2 * s, 0, z)], [0.07], 5, B.f("6a5578"))
		"tr_zaun":
			for x in [-1.3, 0.0, 1.3]:
				b.kiste(Vector3(x, 0.55, 0), Vector3(0.16, 1.1, 0.16), B.f("fbf3dc"))
			for y in [0.4, 0.8]:
				b.kiste(Vector3(0, y, 0), Vector3(3.0, 0.14, 0.09), B.f("fff9ea"))
		"tr_mond":
			var p := []
			for i in 9:
				var w := -PI * 0.5 + PI * i / 8.0
				p.append(Vector2(cos(w) * 3.0, sin(w) * 3.0))
			for i in 8:   # Sichel aus Vierecken
				var w0 := -PI * 0.5 + PI * i / 8.0
				var w1 := w0 + PI / 8.0
				var i0 := Vector3(cos(w0) * 1.5, sin(w0) * 3.0, 0)
				var i1 := Vector3(cos(w1) * 1.5, sin(w1) * 3.0, 0)
				for s in [-1.0, 1.0]:
					b.viereck(Vector3(p[i].x, p[i].y, 0), Vector3(p[i + 1].x, p[i + 1].y, 0), i1 + Vector3(0.3, 0, 0.35 * s), i0 + Vector3(0.3, 0, 0.35 * s), B.f("ffe9a0", true), Vector3(1.6, 0, 0))
					b.viereck(i0, i1, i1 + Vector3(0.3, 0, 0.35 * s), i0 + Vector3(0.3, 0, 0.35 * s), B.f("ffdf84", true), Vector3(2.4, 0, 0))
		"tr_riese":   # im Traum ist er winzig
			b.kugel(Vector3(0, 0.42, 0), 0.32, B.f("6f8f52"), 9, 5, Vector3(1, 1.15, 0.85))
			b.kugel(Vector3(0, 0.98, 0), 0.27, B.f("d8a77c"), 9, 6)
			b.kugel(Vector3(0, 0.84, -0.1), 0.23, B.f("5c7d3c"), 8, 5, Vector3(1.05, 0.8, 0.9))
			b.kugel(Vector3(0, 1.14, 0.03), 0.25, B.f("4c9136"), 8, 5, Vector3(1.05, 0.6, 1))
			for s in [-1.0, 1.0]:
				b.auge(Vector3(0.1 * s, 1.03, -0.22), 0.06)
				b.rohr([Vector3(0.13 * s, 0.25, 0), Vector3(0.15 * s, 0, -0.03)], [0.11, 0.1], 6, B.f("7a5a3a"))
				b.rohr([Vector3(0.27 * s, 0.65, 0), Vector3(0.5 * s, 0.35, -0.08)], [0.09, 0.08], 6, B.f("d8a77c"))
			b.kugel(Vector3(0, 0.95, -0.27), 0.07, B.f("c98a66"), 6, 4)
			b.rohr([Vector3(0, 1.3, 0), Vector3(0.12, 1.55, 0.02)], [0.03, 0.02], 5, B.f(RINDE))
			b.kugel(Vector3(0.15, 1.62, 0.02), 0.13, B.f("6ab648"), 6, 4)
		"tr_blume":
			b.rohr([Vector3.ZERO, Vector3(0.06, 0.8, 0), Vector3(0, 1.5, 0)], [0.06, 0.05, 0.05], 5, B.f("8fd0b0"))
			for i in 6:
				var w := TAU * i / 6.0
				b.kugel(Vector3(cos(w) * 0.32, 1.55, sin(w) * 0.32), 0.24, B.f("b9a2f5"), 6, 4, Vector3(1, 0.5, 1))
			b.kugel(Vector3(0, 1.62, 0), 0.2, B.f("ffe9a0", true), 7, 4)


# ---------------------------------------------------------------- Das Riesen-Ei und was darin ist

static func _schale(b: B, m: float, von: float, bis: float, spitz := false) -> void:
	var n := 14
	var ringe := []
	var farben := []
	for i in 10:
		var a := lerpf(von, bis, i / 9.0)
		var y := sin(a)
		var r := cos(a) * (1.0 - 0.14 * y)
		var q := B.ring(Vector3(0, (y + 1.0) * 1.25 * m, 0), maxf(r * m, 0.001), n, Vector3.UP, 1.0, 0.1)
		if spitz and i == 9:
			for k in n:
				q[k] += Vector3(0, 0.22 * m * (1 if k % 2 == 0 else -1), 0)
		if spitz and i == 0 and von > -1.5:
			for k in n:
				q[k] += Vector3(0, 0.22 * m * (1 if k % 2 == 0 else -1), 0)
		ringe.append(q)
	for i in 9:
		farben.append(B.f(["cfe8d8", "d8eedd", "e3f3e4"][i % 3]))
	b.loft(ringe, farben, not spitz, not spitz)


static func _ei(b: B, nm: String, _z: int) -> void:
	match nm:
		"ei_ganz":   # Höhe 2.5 bei Größe 1, gesprenkelt
			_schale(b, 1.0, -PI / 2, PI / 2)
			for i in 26:
				var y := -0.75 + 1.55 * fmod(i * 0.618, 1.0)
				var w := i * i * 1.37
				var r := cos(asin(y)) * (1.0 - 0.14 * y)
				b.kugel(Vector3(cos(w) * r * 0.985, (y + 1.0) * 1.25, sin(w) * r * 0.985), 0.07 + 0.05 * (i % 3), B.f(["4fae8e", "6cc3a6", "3b9478"][i % 3]), 6, 3, Vector3(1, 1.2, 1))
		"ei_risse":   # leuchten, liegen knapp auf der Schale
			for i in 5:
				var w := TAU * i / 5.0 + 0.4
				var alt := Vector3.INF
				for k in 6:
					var y := 0.55 - 0.2 * k
					var a := w + 0.16 * (1 if k % 2 == 0 else -1)
					var r := cos(asin(clampf(y, -1, 1))) * (1.0 - 0.14 * y) * 1.01
					var p := Vector3(cos(a) * r, (y + 1.0) * 1.25, sin(a) * r)
					if alt != Vector3.INF:
						b.rohr([alt, p], [0.028], 4, B.f("fff2b0", true))
					alt = p
		"ei_unten":
			_schale(b, 1.0, -PI / 2, -0.05, true)
		"ei_oben":
			_schale(b, 1.0, 0.0, PI / 2, true)
		"ei_nest":   # aus ganzen Stämmen, Halbmesser 6
			for i in 44:
				var w := TAU * i / 44.0 + 0.4 * sin(i * 1.7)
				var r := 4.9 + 0.55 * sin(i * 2.3)
				var h := 0.35 + 0.42 * (i % 3)
				var t := Vector3(-sin(w), 0.12 * sin(i * 3.1), cos(w)).rotated(Vector3.UP, 0.35 * sin(i * 1.1))
				var m := Vector3(cos(w) * r, h, sin(w) * r)
				b.rohr([m - t * 1.7, m, m + t * 1.7], [0.26, 0.3, 0.22], 6, [B.f(["7a5233", "8f6440", "6a4629"][i % 3])])
			for i in 14:
				var w := TAU * i / 14.0
				b.kugel(Vector3(cos(w) * 4.6, 1.35, sin(w) * 4.6), 0.55, B.f(["7fb24a", "8fc255", "6aa03e"][i % 3]), 6, 4, Vector3(1.3, 0.5, 1))
			b.loft([B.ring(Vector3(0, 0.02, 0), 4.4, 14), B.ring(Vector3(0, 0.5, 0), 3.4, 14)], B.f("c9b06a"))
		"ei_ofen", "ei_ofenaus":   # kleiner Wärme-Ofen mit Gesicht, aus = er schläft
			var an := nm == "ei_ofen"
			b.loft([B.ring(Vector3(0, 0, 0), 0.5, 9), B.ring(Vector3(0, 0.9, 0), 0.55, 9), B.ring(Vector3(0, 1.15, 0), 0.3, 9)], [B.f("4a4f58"), B.f("5d636e")])
			b.rohr([Vector3(0, 1.1, 0.1), Vector3(0, 1.8, 0.15), Vector3(0.25, 2.0, 0.15)], [0.12], 7, B.f("3d424a"))
			b.kiste(Vector3(0, 0.45, -0.5), Vector3(0.56, 0.4, 0.12), B.f("ff9a3a", true) if an else B.f("23262b"))
			for s in [-1.0, 1.0]:
				if an:
					b.auge(Vector3(0.2 * s, 0.88, -0.48), 0.11)
				else:
					b.kiste(Vector3(0.2 * s, 0.86, -0.53), Vector3(0.2, 0.045, 0.05), B.f("c9ced6"))
				b.kiste(Vector3(0.3 * s, 0.05, -0.3), Vector3(0.16, 0.14, 0.4), B.f("3d424a"))


## Die Himmelsschildkröte, Panzer im Ursprung, 9 lang, oben ein Garten mit vier Bänken
static func _kroete(b: B, nm: String) -> void:
	var haut := B.f("5fb39a")
	match nm:
		"sk_panzer":
			b.loft([B.ring(Vector3(0, -0.9, 0), 2.4, 14, Vector3.UP, 1.15), B.ring(Vector3(0, -0.2, 0), 3.5, 14, Vector3.UP, 1.15), B.ring(Vector3(0, 0.35, 0), 3.4, 14, Vector3.UP, 1.15), B.ring(Vector3(0, 0.95, 0), 2.75, 14, Vector3.UP, 1.15)], [B.f("e8d9a0"), B.f("a8743c"), B.f("8f5f30")])
			b.loft([B.ring(Vector3(0, 0.93, 0), 2.7, 14, Vector3.UP, 1.15), B.ring(Vector3(0, 1.02, 0), 2.6, 14, Vector3.UP, 1.15)], B.f("6ab648"))
			for i in 9:   # Schilder am Rand
				var w := TAU * i / 9.0
				b.kugel(Vector3(cos(w) * 3.25, 0.25, sin(w) * 3.72), 0.62, B.f("c98f4a"), 6, 4, Vector3(1, 0.6, 1))
			for x in [-1.0, 1.0]:
				for z in [-0.9, 0.7]:   # Bänke
					b.kiste(Vector3(x * 1.15, 1.42, z), Vector3(1.1, 0.12, 0.5), B.f("b67d48"))
					b.kiste(Vector3(x * 1.15, 1.8, z + 0.27), Vector3(1.1, 0.5, 0.09), B.f("a56f3e"), Vector3(-0.12, 0, 0))
					for s in [-0.4, 0.4]:
						b.kiste(Vector3(x * 1.15 + s, 1.2, z), Vector3(0.1, 0.4, 0.4), B.f("7a5233"))
			b.rohr([Vector3(0, 1.0, 1.9), Vector3(0.1, 2.0, 1.95), Vector3(-0.05, 2.9, 1.9)], [0.2, 0.15, 0.12], 7, B.f(RINDE))
			for e in [[0, 3.4, 1.9, 0.85], [0.6, 3.1, 2.1, 0.55], [-0.6, 3.15, 1.8, 0.6]]:
				b.kugel(Vector3(e[0], e[1], e[2]), e[3], [B.f("4c9136"), B.f("6ab648")], 8, 5, Vector3(1, 0.8, 1))
			for i in 16:   # Zaun
				var w := TAU * i / 16.0
				b.kiste(Vector3(cos(w) * 2.45, 1.4, sin(w) * 2.82), Vector3(0.09, 0.8, 0.09), B.f("e8c48c"))
				var w2 := TAU * (i + 1) / 16.0
				b.rohr([Vector3(cos(w) * 2.45, 1.68, sin(w) * 2.82), Vector3(cos(w2) * 2.45, 1.68, sin(w2) * 2.82)], [0.045], 4, B.f("f2d9a6"))
			for i in 7:
				b.kugel(Vector3(sin(i * 2.1) * 1.9, 1.12, cos(i * 1.4) * 2.0), 0.13, B.f(["ff7aa8", "ffd34a", "ffffff"][i % 3]), 6, 3)
		"sk_kopf":   # Halsansatz im Ursprung
			b.rohr([Vector3(0, -0.2, 0.4), Vector3(0, 0.1, -0.6), Vector3(0, 0.55, -1.3)], [0.75, 0.62, 0.6], 9, haut)
			b.kugel(Vector3(0, 0.95, -2.0), 1.0, [B.f("5fb39a"), B.f("6cc3a6"), B.f("7fd0b4")], 11, 7, Vector3(0.95, 0.85, 1.15))
			for s in [-1.0, 1.0]:
				b.auge(Vector3(0.52 * s, 1.3, -2.68), 0.3)
				b.kugel(Vector3(0.68 * s, 0.8, -2.72), 0.17, B.f("f2a0a0"), 6, 4, Vector3(1, 0.7, 0.6))
				b.kiste(Vector3(0.14 * s, 1.02, -3.12), Vector3(0.07, 0.06, 0.06), B.f("2f6455"))
			b.rohr(bogen(Vector3(-0.45, 0.72, -2.9), Vector3(0, 0.5, -3.25), Vector3(0.45, 0.72, -2.9), 4), [0.045], 5, B.f("2f6455"))
			b.kugel(Vector3(0, 1.85, -1.95), 0.42, B.f("e3f3e4"), 7, 4, Vector3(1.2, 0.5, 1.2))   # ein Stück Schale, das bleibt für immer
		"sk_flosse":   # Schulter im Ursprung, zeigt nach +X
			b.loft([B.ring(Vector3(0, 0, 0), 0.62, 8, Vector3.RIGHT, 0.4), B.ring(Vector3(1.6, 0, 0.1), 0.85, 8, Vector3.RIGHT, 0.25), B.ring(Vector3(3.2, 0, 0.6), 0.62, 8, Vector3.RIGHT, 0.2), B.ring(Vector3(4.2, 0, 1.15), 0.2, 8, Vector3.RIGHT, 0.3)], [haut, B.f("6cc3a6"), B.f("7fd0b4")])
			for i in 6:
				b.kugel(Vector3(0.7 + 0.5 * i, 0.2 - 0.02 * i, 0.12 * i + (0.25 if i % 2 else -0.2)), 0.14, B.f("3b9478"), 6, 3, Vector3(1, 0.4, 1))
		"sk_hinten":
			b.loft([B.ring(Vector3(0, 0, 0), 0.5, 8, Vector3.RIGHT, 0.4), B.ring(Vector3(1.0, 0, 0.35), 0.55, 8, Vector3.RIGHT, 0.25), B.ring(Vector3(1.8, 0, 0.95), 0.2, 8, Vector3.RIGHT, 0.3)], [haut, B.f("7fd0b4")])


# ---------------------------------------------------------------- Ottokar aus dem Bergsee (verb_dorf.gd)

static func _see(b: B, nm: String) -> void:
	var haut := B.f("4f7fa8")
	match nm:
		"se_hals":   # taucht unten aus dem Wasser, oben sitzt der Kopf bei (0, 4.4, -0.9)
			b.rohr([Vector3(0, -2.5, 0.6), Vector3(0, 0, 0.9), Vector3(0, 2.0, 0.55), Vector3(0, 3.6, -0.3), Vector3(0, 4.4, -0.9)], [1.05, 0.95, 0.78, 0.62, 0.58], 10, [haut, B.f("5a8db8"), haut, B.f("5a8db8")])
			b.rohr([Vector3(0, -2.0, -0.12), Vector3(0, 0.2, 0.2), Vector3(0, 2.0, 0.0), Vector3(0, 3.3, -0.72)], [0.62, 0.6, 0.5, 0.36], 8, B.f("e8dcae"))
			for i in 7:
				var t := i / 6.0
				var p := Vector3(0, 0, 1.75).lerp(Vector3(0, 4.3, -0.2), t) + Vector3(0, 0, 0.25 * sin(t * PI))
				b.rohr([p, p + Vector3(0, 0.25, 0.55)], [0.28, 0.03], 5, B.f("f2a24a"))
		"se_kopf":   # Nacken im Ursprung
			b.kugel(Vector3(0, 0.35, -0.6), 1.0, [B.f("4f7fa8"), B.f("5a8db8"), B.f("689cc6")], 11, 7, Vector3(0.95, 0.85, 1.1))
			b.kugel(Vector3(0, 0.12, -1.75), 0.75, B.f("6aa0ca"), 10, 6, Vector3(1.0, 0.72, 1.1))
			for s in [-1.0, 1.0]:
				b.auge(Vector3(0.5 * s, 0.95, -1.1), 0.3)
				b.kugel(Vector3(0.26 * s, 0.42, -2.4), 0.11, B.f("2a4560"), 6, 4)
				b.rohr(bogen(Vector3(0.6 * s, 0.1, -2.1), Vector3(1.4 * s, 0.2, -2.3), Vector3(1.6 * s, -0.8, -1.9), 4), [0.08, 0.07, 0.05, 0.03], 5, B.f("e8dcae"))   # Schnurrbart
				b.rohr([Vector3(0.75 * s, 0.6, -0.2), Vector3(1.5 * s, 0.95, 0.25)], [0.3, 0.04], 6, B.f("f2a24a"))
			b.rohr(bogen(Vector3(-0.42, -0.14, -2.32), Vector3(0, -0.36, -2.6), Vector3(0.42, -0.14, -2.32), 4), [0.05], 5, B.f("2a4560"))
			# eine Badeente sitzt auf ihm, schon immer
			b.kugel(Vector3(0, 1.45, -0.55), 0.34, B.f("ffd23f"), 8, 5, Vector3(1, 0.75, 1.25))
			b.kugel(Vector3(0, 1.82, -0.82), 0.22, B.f("ffd23f"), 8, 5)
			b.kiste(Vector3(0, 1.8, -1.06), Vector3(0.18, 0.07, 0.18), B.f("f2762e"))
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(0.1 * s, 1.9, -1.01), Vector3(0.05, 0.05, 0.04), B.f("231a14"))
		"se_buckel":
			b.loft([B.ring(Vector3(-1.5, -0.6, 0), 0.75, 8, Vector3(0.4, 1, 0)), B.ring(Vector3(-0.8, 0.45, 0), 0.8, 8, Vector3(1, 0.6, 0)), B.ring(Vector3(0.2, 0.75, 0), 0.8, 8, Vector3.RIGHT), B.ring(Vector3(1.1, 0.35, 0), 0.72, 8, Vector3(1, -0.7, 0)), B.ring(Vector3(1.7, -0.6, 0), 0.62, 8, Vector3(0.4, -1, 0))], [haut, B.f("5a8db8")])
			for i in 3:
				b.rohr([Vector3(-0.7 + 0.8 * i, 1.2 if i == 1 else 0.95, 0), Vector3(-0.5 + 0.8 * i, 1.85 if i == 1 else 1.5, 0)], [0.27, 0.03], 5, B.f("f2a24a"))
		"se_boje":
			b.loft([B.ring(Vector3(0, -0.35, 0), 0.3, 9), B.ring(Vector3(0, 0.05, 0), 0.52, 9), B.ring(Vector3(0, 0.3, 0), 0.45, 9), B.ring(Vector3(0, 0.55, 0), 0.2, 9)], [B.f("e0473c"), B.f("fbf6ea"), B.f("e0473c")])
			b.rohr([Vector3(0, 0.5, 0), Vector3(0, 1.35, 0)], [0.04], 5, B.f("7a5233"))
			b.scheibe([Vector2(-0.32, 1.02), Vector2(0.32, 1.02), Vector2(0.32, 1.4), Vector2(-0.32, 1.4)], 0.06, B.f("ffd34a"))
			b.rohr([Vector3(0.45, 0.15, -0.2), Vector3(0.62, -0.4, -0.3), Vector3(0.5, -1.4, -0.2)], [0.05], 5, B.f("e6d6a8"))
