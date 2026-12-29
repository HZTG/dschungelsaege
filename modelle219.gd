extends RefCounted
## Runde 219: Modelle der neuen Auftritte am Weg (weg219.gd), aus baukasten.gd gebaut wie modelle216.gd. Keine Datei dazu.
## Vorne = -Z. Namen: Anfang = Ort, dahinter das Teil.

const B := preload("res://baukasten.gd")
## Der Berg in Zone 12: [Umkreis, Höhe] von unten nach oben (fern_gipfel.gd läuft darauf)
const BERG := [[2.9, 0.0], [2.35, 0.55], [1.7, 1.1], [1.0, 1.65], [0.62, 1.9]]
static var _da := {}


static func netz(nm: String) -> ArrayMesh:
	if not _da.has(nm):
		var b := B.new(hash(nm) % 9999)
		match nm.get_slice("_", 0):
			"hut": _hut(b, nm)
			"re": _reise(b, nm)
			"zo": _zoll(b, nm)
			"fa": _fahrschule(b, nm)
			"mu": _mucki(b, nm)
			"ru": _rutsche(b, nm)
			"st": _stuehle(b, nm)
			"ka": _kahn(b, nm)
			"du": _duft(b, nm)
			"kl": _klavier(b, nm)
			"fr": _freibad(b, nm)
			"sw": _schwinger(b, nm)
			"gi": _gipfel(b, nm)
		_da[nm] = b.mesh(nm)
	return _da[nm]


## Tafel an zwei Pfosten, die Schrift kommt als Label3D davor
static func tafel(b: B, br: float, ho: float, mitte: float, holz := "a9793f", feld := "f4e6c2") -> void:
	for s in [-1.0, 1.0]:
		b.rohr([Vector3(s * br * 0.42, 0, 0.06), Vector3(s * br * 0.42, mitte + ho * 0.5, 0.06)], [0.07, 0.055], 6, B.f("6a4629"))
	b.kiste(Vector3(0, mitte, 0), Vector3(br, ho, 0.1), B.f(holz))
	b.kiste(Vector3(0, mitte, -0.05), Vector3(br - 0.16, ho - 0.16, 0.06), B.f(feld))


static func pfosten(b: B, p: Vector3, h: float, r: float, c: Color) -> void:
	b.rohr([p, p + Vector3(0, h, 0)], [r, r * 0.85], 7, c)


static func _hut(b: B, nm: String) -> void:
	match nm:
		"hut_sonne":
			b.loft([B.ring(Vector3(0, 0, 0), 0.36, 10), B.ring(Vector3(0, 0.03, 0), 0.34, 10)], B.f("f0d68a"))
			b.loft([B.ring(Vector3(0, 0.03, 0), 0.19, 9), B.ring(Vector3(0, 0.18, 0), 0.14, 9)], B.f("f7e3a4"))
			b.loft([B.ring(Vector3(0, 0.035, 0), 0.2, 9), B.ring(Vector3(0, 0.08, 0), 0.19, 9)], B.f("e0473c"))
		"hut_kappe":
			b.loft([B.ring(Vector3(0, 0, 0), 0.2, 9), B.ring(Vector3(0, 0.1, 0), 0.19, 9), B.ring(Vector3(0, 0.17, 0), 0.09, 9)], B.f("e0473c"))
			b.kiste(Vector3(0, 0.02, -0.24), Vector3(0.26, 0.03, 0.2), B.f("b8322a"))
		"hut_amt":   # Dienstmütze
			b.loft([B.ring(Vector3(0, 0, 0), 0.19, 9), B.ring(Vector3(0, 0.08, 0), 0.19, 9)], B.f("22324f"))
			b.loft([B.ring(Vector3(0, 0.08, 0), 0.2, 9), B.ring(Vector3(0, 0.17, 0.02), 0.29, 9), B.ring(Vector3(0, 0.2, 0.02), 0.27, 9)], [B.f("2f4a7a"), B.f("3a5a92")])
			b.kiste(Vector3(0, 0.01, -0.23), Vector3(0.26, 0.03, 0.14), B.f("1b1620"))
			b.kugel(Vector3(0, 0.12, -0.24), 0.05, B.f("f4c542"), 6, 4)
		"hut_helm":
			b.loft([B.ring(Vector3(0, 0, 0), 0.24, 10), B.ring(Vector3(0, 0.1, 0), 0.23, 10), B.ring(Vector3(0, 0.2, 0), 0.12, 10)], [B.f("f2b12c"), B.f("ffc845")])
			b.kiste(Vector3(0, 0.12, 0), Vector3(0.06, 0.2, 0.42), B.f("fbf6e6"))
		"hut_band":   # Stirnband
			b.loft([B.ring(Vector3(0, -0.1, 0), 0.23, 10), B.ring(Vector3(0, -0.02, 0), 0.23, 10)], B.f("e0473c"), false, false)
			b.kiste(Vector3(0.12, -0.12, 0.23), Vector3(0.05, 0.16, 0.02), B.f("b8322a"), Vector3(0, 0, 0.4))
		"hut_krone":
			b.loft([B.ring(Vector3(0, 0, 0), 0.2, 8), B.ring(Vector3(0, 0.09, 0), 0.22, 8)], B.f("f4c542"))
			for i in 8:
				var w := TAU * i / 8.0
				b.kiste(Vector3(cos(w) * 0.21, 0.13, sin(w) * 0.21), Vector3(0.06, 0.12, 0.06), B.f("ffd95e"), Vector3(0, -w, 0), 0.2)
		"hut_kapitaen":
			b.loft([B.ring(Vector3(0, 0, 0), 0.2, 9), B.ring(Vector3(0, 0.07, 0), 0.2, 9)], B.f("1d3557"))
			b.loft([B.ring(Vector3(0, 0.07, 0), 0.22, 9), B.ring(Vector3(0, 0.18, 0), 0.26, 9), B.ring(Vector3(0, 0.21, 0), 0.2, 9)], B.f("fbf6e6"))
			b.kiste(Vector3(0, 0.0, -0.24), Vector3(0.26, 0.03, 0.15), B.f("1b1620"))
		"hut_pudel":   # Pudelmütze
			b.loft([B.ring(Vector3(0, 0, 0), 0.23, 9), B.ring(Vector3(0, 0.09, 0), 0.23, 9)], B.f("fbf6e6"))
			b.loft([B.ring(Vector3(0, 0.09, 0), 0.21, 9), B.ring(Vector3(0, 0.22, 0), 0.13, 9), B.ring(Vector3(0, 0.27, 0), 0.04, 9)], [B.f("3f8fd6"), B.f("e0473c")])
			b.kugel(Vector3(0, 0.31, 0), 0.07, B.f("fbf6e6"), 7, 4)
		"hut_dame":   # Madame Pfui
			b.loft([B.ring(Vector3(0, 0, 0), 0.38, 11), B.ring(Vector3(0, 0.03, 0), 0.36, 11)], B.f("8a3fa0"))
			b.loft([B.ring(Vector3(0, 0.03, 0), 0.18, 9), B.ring(Vector3(0, 0.15, 0), 0.16, 9)], B.f("a85cc2"))
			b.kugel(Vector3(0.16, 0.1, -0.12), 0.08, B.f("ff8ad8"), 6, 4)
			b.rohr([Vector3(-0.12, 0.08, 0.05), Vector3(-0.24, 0.3, 0.12), Vector3(-0.34, 0.36, 0.2)], [0.03, 0.05, 0.01], 5, B.f("fbf6e6"))


# ---------------------------------------------------------------- 1 Pingu-Reisen

static func _reise(b: B, nm: String) -> void:
	match nm:
		"re_fahne":   # hält der Reiseleiter hoch
			b.rohr([Vector3(0, -0.3, 0), Vector3(0, 1.0, 0)], [0.025], 5, B.f("9c7446"))
			b.scheibe([Vector2(0, 0.98), Vector2(0, 0.62), Vector2(-0.5, 0.8)], 0.03, B.f("ffd34a"))
		"re_kamera":
			b.kiste(Vector3.ZERO, Vector3(0.24, 0.16, 0.12), B.f("2b2b33"))
			b.loft([B.ring(Vector3(0, 0, -0.06), 0.06, 8, Vector3.FORWARD), B.ring(Vector3(0, 0, -0.15), 0.07, 8, Vector3.FORWARD)], B.f("565a66"))
			b.kiste(Vector3(0.07, 0.1, 0), Vector3(0.07, 0.05, 0.07), B.f("fff6c8", true))
			b.kiste(Vector3(-0.08, 0.1, 0), Vector3(0.05, 0.04, 0.05), B.f("e0473c"))
		"re_blitz":
			b.kugel(Vector3.ZERO, 0.5, B.f("ffffff", true), 7, 5)
		"re_stein":   # Sehenswürdigkeit Nummer eins
			b.kugel(Vector3(0, 0.22, 0), 0.42, [B.f("8c8a86"), B.f("a5a39d")], 7, 4, Vector3(1.2, 0.7, 1))
			for s in [-0.7, 0.7]:
				pfosten(b, Vector3(s, 0, -0.55), 0.6, 0.05, B.f("d9a441"))
				b.kugel(Vector3(s, 0.64, -0.55), 0.08, B.f("f4c542"), 6, 4)
			b.rohr([Vector3(-0.7, 0.52, -0.55), Vector3(0, 0.36, -0.58), Vector3(0.7, 0.52, -0.55)], [0.035], 5, B.f("c8403a"))
		"re_sockel":
			b.loft([B.ring(Vector3(0, 0, 0), 0.75, 8), B.ring(Vector3(0, 0.16, 0), 0.7, 8), B.ring(Vector3(0, 0.2, 0), 0.55, 8), B.ring(Vector3(0, 0.75, 0), 0.5, 8), B.ring(Vector3(0, 0.88, 0), 0.62, 8)], [B.f("8c8a86"), B.f("b8b5ac"), B.f("cfccc2"), B.f("a5a39d")])
		"re_mensch":   # die Statue: ein Holzfäller aus Gold, der doof winkt
			var g := B.f("e9b83a")
			b.loft([B.ring(Vector3(0, 0.35, 0), 0.2, 8), B.ring(Vector3(0, 0.7, 0), 0.27, 8), B.ring(Vector3(0, 0.95, 0), 0.17, 8)], g)
			for s in [-1.0, 1.0]:
				b.rohr([Vector3(0.12 * s, 0, 0), Vector3(0.11 * s, 0.4, 0)], [0.1, 0.09], 6, B.f("c99524"))
				b.kiste(Vector3(0.1 * s, 1.24, -0.23), Vector3(0.06, 0.07, 0.04), B.f("5a3c10"))
			b.kugel(Vector3(0, 1.18, 0), 0.26, B.f("f7cf5c"), 8, 5)
			b.kugel(Vector3(0, 1.03, -0.1), 0.2, B.f("c99524"), 7, 4, Vector3(1, 1.1, 0.8))
			b.loft([B.ring(Vector3(0, 1.32, 0), 0.32, 9), B.ring(Vector3(0, 1.36, 0), 0.3, 9), B.ring(Vector3(0, 1.55, 0), 0.16, 9)], B.f("c99524"))
			b.rohr([Vector3(0.24, 0.85, 0), Vector3(0.5, 1.1, -0.02), Vector3(0.52, 1.5, -0.04)], [0.08, 0.07, 0.08], 6, g)
			b.rohr([Vector3(-0.24, 0.85, 0), Vector3(-0.42, 0.62, -0.05), Vector3(-0.28, 0.45, -0.12)], [0.08, 0.07, 0.07], 6, g)
		"re_tafel":
			tafel(b, 1.9, 1.05, 1.45, "3f8fd6")


# ---------------------------------------------------------------- 2 Zapfen-Zoll

static func _zoll(b: B, nm: String) -> void:
	match nm:
		"zo_haus":   # kleines Zollhäuschen, vorn offen
			b.kiste(Vector3(0, 0.06, 0), Vector3(1.9, 0.12, 1.6), B.f("6a4629"))
			b.kiste(Vector3(0, 1.05, 0.7), Vector3(1.7, 1.9, 0.1), B.f("b8322a"))
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(0.82 * s, 1.05, 0), Vector3(0.1, 1.9, 1.45), B.f("c8403a"))
				b.kiste(Vector3(0.82 * s, 1.25, -0.05), Vector3(0.13, 0.55, 0.6), B.f("fbf6e6"))
			b.kiste(Vector3(0, 0.55, -0.62), Vector3(1.7, 0.9, 0.12), B.f("fbf6e6"))
			b.kiste(Vector3(0, 0.55, -0.69), Vector3(1.7, 0.16, 0.03), B.f("c8403a"))
			b.kiste(Vector3(0, 1.03, -0.68), Vector3(1.9, 0.08, 0.36), B.f("8a5e36"))
			b.kiste(Vector3(0, 2.1, -0.1), Vector3(2.2, 0.16, 2.1), B.f("22324f"), Vector3(0.1, 0, 0))
			b.kiste(Vector3(0, 2.24, -0.1), Vector3(1.6, 0.14, 1.5), B.f("2f4a7a"), Vector3(0.1, 0, 0))
		"zo_pfosten":
			b.kiste(Vector3(0, 0.55, 0), Vector3(0.3, 1.1, 0.34), B.f("f2b12c"))
			b.kiste(Vector3(0, 0.05, 0), Vector3(0.5, 0.1, 0.5), B.f("565a66"))
			b.kugel(Vector3(0, 1.2, 0), 0.11, B.f("ff5a4a", true), 7, 4)
		"zo_arm":   # liegt nach +X, Gelenk im Ursprung
			for i in 6:
				b.kiste(Vector3(0.3 + 0.55 * i, 0, 0), Vector3(0.55, 0.14, 0.1), B.f("fbf6e6") if i % 2 == 1 else B.f("d8372f"))
			b.kiste(Vector3(-0.35, 0, 0), Vector3(0.5, 0.3, 0.2), B.f("565a66"))
		"zo_tisch":
			b.kiste(Vector3(0, 0.72, 0), Vector3(2.3, 0.1, 0.95), B.f("a9793f"))
			for x in [-1.0, 1.0]:
				for z in [-0.35, 0.35]:
					b.kiste(Vector3(x, 0.35, z), Vector3(0.1, 0.7, 0.1), B.f("6a4629"))
		"zo_tafel":
			tafel(b, 1.7, 1.0, 1.4, "c8403a")
		"zo_nudelholz":
			b.rohr([Vector3(-0.4, 0, 0), Vector3(-0.22, 0, 0), Vector3(-0.21, 0, 0), Vector3(0.21, 0, 0), Vector3(0.22, 0, 0), Vector3(0.4, 0, 0)], [0.04, 0.04, 0.1, 0.1, 0.04, 0.04], 7, B.f("d9ad6c"))
		"zo_zahn":   # Gebiss im Glas
			b.loft([B.ring(Vector3(0, 0, 0), 0.15, 8), B.ring(Vector3(0, 0.3, 0), 0.17, 8)], B.f("bfe6f2"))
			b.kiste(Vector3(0, 0.36, 0), Vector3(0.2, 0.07, 0.14), B.f("e87a8a"))
			b.kiste(Vector3(0, 0.42, -0.02), Vector3(0.2, 0.06, 0.12), B.f("ffffff"))
		"zo_toaster":
			b.kiste(Vector3(0, 0.15, 0), Vector3(0.42, 0.3, 0.26), B.f("b9c4cc"))
			b.kiste(Vector3(0, 0.36, 0), Vector3(0.24, 0.16, 0.06), B.f("d9ad6c"))
			b.kiste(Vector3(0.23, 0.18, 0), Vector3(0.05, 0.05, 0.08), B.f("2b2b33"))
		"zo_kaktus":
			b.loft([B.ring(Vector3(0, 0, 0), 0.13, 8), B.ring(Vector3(0, 0.2, 0), 0.18, 8)], B.f("c8743a"))
			b.rohr([Vector3(0, 0.2, 0), Vector3(0, 0.6, 0)], [0.12, 0.09], 7, B.f("4c9136"))
			b.rohr([Vector3(0, 0.36, 0), Vector3(0.2, 0.4, 0), Vector3(0.21, 0.56, 0)], [0.05], 6, B.f("5aa53f"))
			b.kugel(Vector3(0, 0.63, 0), 0.06, B.f("ff8ad8"), 6, 4)
		"zo_hose":   # mit roten Herzchen
			b.kiste(Vector3(0, 0.3, 0), Vector3(0.44, 0.22, 0.12), B.f("fbf6e6"))
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(0.12 * s, 0.12, 0), Vector3(0.19, 0.2, 0.11), B.f("fbf6e6"))
				b.kiste(Vector3(0.12 * s, 0.27, -0.065), Vector3(0.07, 0.07, 0.02), B.f("e0473c"), Vector3(0, 0, PI / 4))
			b.kiste(Vector3(0, 0.4, 0), Vector3(0.46, 0.04, 0.13), B.f("e0473c"))


# ---------------------------------------------------------------- 3 Fahrschule Panzer

static func _fahrschule(b: B, nm: String) -> void:
	match nm:
		"fa_huetchen":
			b.kiste(Vector3(0, 0.03, 0), Vector3(0.4, 0.06, 0.4), B.f("f28a2e"))
			b.loft([B.ring(Vector3(0, 0.05, 0), 0.16, 8), B.ring(Vector3(0, 0.25, 0), 0.11, 8), B.ring(Vector3(0, 0.36, 0), 0.08, 8), B.ring(Vector3(0, 0.55, 0), 0.04, 8)], [B.f("f28a2e"), B.f("fbf6e6"), B.f("f28a2e")])
		"fa_stopp":
			b.rohr([Vector3.ZERO, Vector3(0, 1.9, 0)], [0.05], 6, B.f("b9c4cc"))
			b.loft([B.ring(Vector3(0, 1.95, -0.02), 0.42, 8, Vector3.FORWARD, 1.0, PI / 8), B.ring(Vector3(0, 1.95, -0.07), 0.42, 8, Vector3.FORWARD, 1.0, PI / 8)], B.f("fbf6e6"))
			b.loft([B.ring(Vector3(0, 1.95, -0.07), 0.37, 8, Vector3.FORWARD, 1.0, PI / 8), B.ring(Vector3(0, 1.95, -0.09), 0.37, 8, Vector3.FORWARD, 1.0, PI / 8)], B.f("d8372f"))
		"fa_linie":   # Haltelinie und Kasten am Boden, 3 m breit
			for i in 6:
				b.kiste(Vector3(-1.25 + 0.5 * i, 0.03, 0), Vector3(0.42, 0.04, 0.3), B.f("fbf6e6"))
		"fa_dach":   # das Schild auf dem Panzer
			b.kiste(Vector3(0, 0.14, 0), Vector3(0.7, 0.3, 0.14), B.f("3f8fd6"))
			b.kiste(Vector3(0, 0, 0), Vector3(0.5, 0.05, 0.3), B.f("565a66"))
		"fa_tafel":
			tafel(b, 2.0, 1.1, 1.45, "3f8fd6")
		"fa_brett":   # Klemmbrett
			b.kiste(Vector3.ZERO, Vector3(0.32, 0.42, 0.04), B.f("a9793f"))
			b.kiste(Vector3(0, -0.02, -0.03), Vector3(0.27, 0.35, 0.02), B.f("fbf6e6"))
			b.kiste(Vector3(0, 0.19, -0.03), Vector3(0.12, 0.05, 0.04), B.f("b9c4cc"))


static func _mucki(b: B, nm: String) -> void:
	match nm:
		"mu_pfosten":
			pfosten(b, Vector3.ZERO, 1.7, 0.16, B.f("8a5e36"))
			b.kiste(Vector3(0, 0.08, 0), Vector3(0.5, 0.16, 0.5), B.f("565a66"))
			b.loft([B.ring(Vector3(0, 0.6, 0), 0.19, 8), B.ring(Vector3(0, 0.8, 0), 0.19, 8)], B.f("e0473c"))
		"mu_gummi":   # 1 m lang nach -Z, wird gezogen
			b.kiste(Vector3(0, 0, -0.5), Vector3(0.09, 0.12, 1.0), B.f("ff6a5a"))
		"mu_hantel":   # zwei Kokosnüsse an einem Ast
			b.rohr([Vector3(-0.55, 0, 0), Vector3(0.55, 0, 0)], [0.035], 6, B.f("9c7446"))
			for s in [-1.0, 1.0]:
				b.kugel(Vector3(0.6 * s, 0, 0), 0.2, [B.f("5f3f24"), B.f("7a5233")], 8, 5)
		"mu_laufband":
			b.kiste(Vector3(0, 0.14, 0), Vector3(0.95, 0.18, 1.7), B.f("3b2a1e"))
			b.kiste(Vector3(0, 0.25, 0), Vector3(0.75, 0.06, 1.6), B.f("565a66"))
			for s in [-1.0, 1.0]:
				b.rohr([Vector3(0.42 * s, 0.2, -0.75), Vector3(0.42 * s, 1.15, -0.9)], [0.05], 6, B.f("e0473c"))
			b.kiste(Vector3(0, 1.15, -0.9), Vector3(0.95, 0.28, 0.1), B.f("2b2b33"), Vector3(-0.3, 0, 0))
			b.kiste(Vector3(0, 1.17, -0.85), Vector3(0.6, 0.14, 0.08), B.f("8aff6a", true), Vector3(-0.3, 0, 0))
		"mu_matte":
			b.kiste(Vector3(0, 0.05, 0), Vector3(1.6, 0.1, 1.2), B.f("3f8fd6"))
		"mu_tafel":
			tafel(b, 2.1, 1.1, 1.45, "e0473c")


static func _rutsche(b: B, nm: String) -> void:
	match nm:
		"ru_schale":   # eine Bananenschale, liegt platt da
			for i in 4:
				var w := TAU * i / 4.0
				var d := Vector3(cos(w), 0, sin(w))
				b.rohr([Vector3(0, 0.1, 0), d * 0.16 + Vector3(0, 0.08, 0), d * 0.34 + Vector3(0, 0.02, 0)], [0.05, 0.06, 0.015], 5, [B.f("ffd34a"), B.f("f2b92c")])
			b.kiste(Vector3(0, 0.15, 0), Vector3(0.05, 0.12, 0.05), B.f("6a4629"))
		"ru_tisch":
			b.kiste(Vector3(0, 0.78, 0), Vector3(3.9, 0.12, 0.8), B.f("a9793f"))
			b.kiste(Vector3(0, 0.4, -0.3), Vector3(3.8, 0.7, 0.08), B.f("ffd34a"))
			for i in 3:
				b.kiste(Vector3(-1.25 + 1.25 * i, 0.42, -0.36), Vector3(0.9, 0.45, 0.04), B.f("e0473c"))
		"ru_karte":
			b.rohr([Vector3(0, -0.35, 0), Vector3(0, 0.2, 0)], [0.03], 5, B.f("9c7446"))
			b.kiste(Vector3(0, 0.45, 0), Vector3(0.56, 0.56, 0.05), B.f("fbf6e6"))
		"ru_haufen":
			for i in 22:
				var w := i * 2.4
				var d := 0.26 * sqrt(i)
				b.kugel(Vector3(cos(w) * d, 0.38 - 0.2 * d, sin(w) * d), 0.3, B.f(["ffd34a", "f2b92c", "e8a93a"][i % 3]), 5, 3, Vector3(1.4, 0.5, 0.7))
		"ru_start":
			tafel(b, 1.7, 0.95, 1.4, "f2b12c")


static func _stuehle(b: B, nm: String) -> void:
	match nm:
		"st_stuhl":   # Teak, jeder gleich krumm
			b.kiste(Vector3(0, 0.45, 0), Vector3(0.62, 0.1, 0.6), B.f("b9793a"))
			for x in [-0.24, 0.24]:
				for z in [-0.23, 0.23]:
					b.kiste(Vector3(x, 0.21, z), Vector3(0.09, 0.42, 0.09), B.f("8a5426"))
				b.kiste(Vector3(x, 0.85, 0.25), Vector3(0.08, 0.72, 0.08), B.f("8a5426"))
			b.kiste(Vector3(0, 1.05, 0.25), Vector3(0.6, 0.3, 0.07), B.f("c98a48"))
			b.kiste(Vector3(0, 0.52, -0.02), Vector3(0.5, 0.06, 0.46), B.f("c8403a"))
		"st_kasten":   # Musikkasten mit Kurbel und Trichter
			b.kiste(Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.8), B.f("8a5426"))
			b.kiste(Vector3(0, 0.45, -0.41), Vector3(0.7, 0.6, 0.04), B.f("d9a441"))
			b.kiste(Vector3(0, 0.93, 0), Vector3(1.0, 0.08, 0.9), B.f("6a4629"))
			b.loft([B.ring(Vector3(0, 1.0, 0.1), 0.08, 9), B.ring(Vector3(0, 1.35, 0.0), 0.14, 9, Vector3(0, 1, -0.6)), B.ring(Vector3(0, 1.62, -0.3), 0.5, 9, Vector3(0, 0.6, -1))], [B.f("d9a441"), B.f("f4c542")], false)
		"st_kurbel":
			b.rohr([Vector3(0, 0, 0), Vector3(0.16, 0, 0), Vector3(0.16, 0.26, 0), Vector3(0.32, 0.26, 0)], [0.03], 5, B.f("565a66"))
		"st_tafel":
			tafel(b, 2.0, 1.0, 1.4, "8a5426")


static func _kahn(b: B, nm: String) -> void:
	match nm:
		"ka_boot":   # ein Kahn, unten offen: dort sind die Füße
			b.loft([B.ring(Vector3(0, 0.5, 0), 1.0, 10, Vector3.UP, 1.75), B.ring(Vector3(0, 0.95, 0), 1.2, 10, Vector3.UP, 1.8), B.ring(Vector3(0, 1.15, 0), 1.25, 10, Vector3.UP, 1.85)], [B.f("8a4a2a"), B.f("fbf6e6")], false)
			b.kiste(Vector3(0, 0.6, 0), Vector3(1.5, 0.06, 3.0), B.f("6a4629"))
			for z in [-0.75, 0.35]:
				b.kiste(Vector3(0, 0.86, z), Vector3(1.9, 0.09, 0.4), B.f("b9793a"))
			b.rohr([Vector3(0, 1.1, -2.2), Vector3(0, 1.6, -2.5), Vector3(0, 1.75, -2.35)], [0.14, 0.1, 0.05], 6, B.f("d9a441"))
			b.rohr([Vector3(0, 0.9, 1.7), Vector3(0, 2.7, 1.7)], [0.05], 6, B.f("6a4629"))
			b.kugel(Vector3(0, 2.55, 1.5), 0.17, B.f("ffe08a", true), 7, 5)
		"ka_fuss":
			b.rohr([Vector3(0, 0, 0), Vector3(0, -0.45, 0)], [0.1, 0.09], 6, B.f("f28a2e"))
			b.kugel(Vector3(0, -0.46, -0.1), 0.17, B.f("f28a2e"), 7, 4, Vector3(1, 0.45, 1.5))
		"ka_ruder":
			b.rohr([Vector3(0, 0.7, 0), Vector3(0, -0.7, 0)], [0.035], 5, B.f("9c7446"))
			b.kiste(Vector3(0, -0.85, 0), Vector3(0.22, 0.5, 0.05), B.f("e0473c"))
		"ka_tafel":
			tafel(b, 2.0, 1.05, 1.4, "1d3557")
		"ka_nessie":   # Hals und Kopf, kommt aus dem Boden
			var g := B.f("4f9f86")
			b.rohr([Vector3(0, -0.6, 0.5), Vector3(0, 0.8, 0.5), Vector3(0, 1.8, 0.15), Vector3(0, 2.6, 0.1), Vector3(0, 3.1, -0.1)], [0.75, 0.55, 0.42, 0.36, 0.34], 9, [B.f("3f8a74"), g])
			b.kugel(Vector3(0, 3.3, -0.35), 0.52, g, 9, 6, Vector3(1, 0.85, 1.25))
			b.kugel(Vector3(0, 3.12, -0.85), 0.34, B.f("63b89c"), 8, 5, Vector3(1.15, 0.75, 1))
			for s in [-1.0, 1.0]:
				b.kugel(Vector3(0.13 * s, 3.25, -1.16), 0.05, B.f("23473c"), 5, 3)
				b.kugel(Vector3(0.26 * s, 3.62, -0.62), 0.17, B.f("63b89c"), 7, 4)   # Lider: sie wollte schlafen
				b.kiste(Vector3(0.26 * s, 3.56, -0.77), Vector3(0.24, 0.05, 0.06), B.f("23473c"), Vector3(0, 0, 0.25 * s))
			b.loft([B.ring(Vector3(0, 3.66, -0.2), 0.42, 9), B.ring(Vector3(0.05, 3.95, -0.05), 0.3, 9), B.ring(Vector3(0.3, 4.25, 0.15), 0.12, 9), B.ring(Vector3(0.62, 4.1, 0.25), 0.04, 9)], [B.f("fbf6e6"), B.f("e87aa8"), B.f("fbf6e6")])
			b.kugel(Vector3(0.66, 4.02, 0.25), 0.11, B.f("fbf6e6"), 6, 4)
			for i in 5:
				b.kiste(Vector3(0, 0.3 + 0.6 * i, [1.15, 1.1, 0.75, 0.55, 0.45][i]), Vector3(0.1, 0.34, 0.3), B.f("e87aa8"), Vector3(0.7, 0, 0), 0.3)
		"ka_pfuetze":
			b.loft([B.ring(Vector3(0, 0.02, 0), 1.7, 14), B.ring(Vector3(0, 0.06, 0), 1.6, 14)], B.f("6fa9a4"))
			for i in 12:
				var w := TAU * i / 12.0
				b.kugel(Vector3(cos(w) * 1.68, 0.05, sin(w) * 1.68), 0.24, [B.f("8c8a86"), B.f("a5a39d")], 6, 3, Vector3(1.2, 0.6, 1))


static func _duft(b: B, nm: String) -> void:
	match nm:
		"du_leib":   # Madame Pfui, ein Stinktier auf zwei Beinen
			b.loft([B.ring(Vector3(0, 0.2, 0), 0.3, 9), B.ring(Vector3(0, 0.55, 0), 0.4, 9), B.ring(Vector3(0, 0.95, 0), 0.24, 9)], [B.f("2b2733"), B.f("383343")])
			b.kugel(Vector3(0, 0.6, -0.24), 0.24, B.f("efe9e2"), 8, 5, Vector3(0.9, 1.2, 0.8))
			for s in [-1.0, 1.0]:
				b.kugel(Vector3(0.16 * s, 0.1, -0.08), 0.14, B.f("2b2733"), 7, 4, Vector3(1, 0.7, 1.4))
				b.rohr([Vector3(0.24 * s, 0.85, 0), Vector3(0.44 * s, 0.7, -0.15), Vector3(0.4 * s, 0.72, -0.4)], [0.09, 0.08, 0.07], 6, B.f("383343"))
			b.loft([B.ring(Vector3(0, 0.9, 0), 0.26, 9), B.ring(Vector3(0, 0.98, 0), 0.24, 9)], B.f("ff8ad8"))
		"du_kopf":
			b.kugel(Vector3(0, 0.18, 0), 0.3, B.f("383343"), 9, 6)
			b.kugel(Vector3(0, 0.1, -0.26), 0.15, B.f("efe9e2"), 7, 5, Vector3(1, 0.8, 1.3))
			b.kugel(Vector3(0, 0.13, -0.46), 0.05, B.f("e87aa8"), 6, 4)
			b.kiste(Vector3(0, 0.44, -0.05), Vector3(0.12, 0.08, 0.4), B.f("fbf6e6"), Vector3(0.15, 0, 0))
			for s in [-1.0, 1.0]:
				b.auge(Vector3(0.12 * s, 0.24, -0.24), 0.07)
				b.kugel(Vector3(0.22 * s, 0.4, 0.02), 0.09, B.f("2b2733"), 6, 4)
		"du_schwanz":
			b.rohr([Vector3(0, 0, 0), Vector3(0, 0.15, 0.4), Vector3(0, 0.7, 0.62), Vector3(0, 1.25, 0.45), Vector3(0, 1.45, 0.15)], [0.1, 0.24, 0.34, 0.28, 0.08], 8, B.f("2b2733"))
			b.rohr([Vector3(0, 0.3, 0.72), Vector3(0, 0.75, 0.98), Vector3(0, 1.3, 0.76)], [0.06, 0.12, 0.08], 6, B.f("fbf6e6"))
		"du_stand":
			b.kiste(Vector3(0, 0.5, 0), Vector3(2.4, 1.0, 0.7), B.f("e87aa8"))
			b.kiste(Vector3(0, 1.03, 0), Vector3(2.6, 0.09, 0.9), B.f("fbf6e6"))
			for x in [-1.2, 1.2]:
				b.kiste(Vector3(x, 1.5, 0.35), Vector3(0.09, 3.0, 0.09), B.f("8a3fa0"))
			for i in 8:
				b.kiste(Vector3(-1.23 + 0.35 * i, 2.92, -0.1), Vector3(0.35, 0.07, 1.3), B.f("a85cc2") if i % 2 == 0 else B.f("fbf6e6"), Vector3(0.18, 0, 0))
			for i in 6:
				var c := B.f(["8aff6a", "ffd34a", "5ad0ff", "ff8a5a", "c98aff", "ff6a9a"][i])
				b.loft([B.ring(Vector3(-0.95 + 0.38 * i, 1.08, -0.1), 0.1, 8), B.ring(Vector3(-0.95 + 0.38 * i, 1.28, -0.1), 0.12, 8), B.ring(Vector3(-0.95 + 0.38 * i, 1.36, -0.1), 0.04, 8)], c)
				b.kugel(Vector3(-0.95 + 0.38 * i, 1.42, -0.1), 0.06, B.f("d9a441"), 6, 4)
		"du_tafel":
			tafel(b, 2.0, 1.05, 1.4, "8a3fa0")


static func _klavier(b: B, nm: String) -> void:
	match nm:
		"kl_klavier":   # Mahagoni, Tasten nach vorn
			b.kiste(Vector3(0, 0.95, 0.15), Vector3(2.0, 1.4, 0.6), B.f("7a2a1c"))
			b.kiste(Vector3(0, 1.68, 0.15), Vector3(2.15, 0.09, 0.72), B.f("933624"))
			b.kiste(Vector3(0, 0.9, -0.3), Vector3(2.0, 0.14, 0.5), B.f("933624"))
			b.kiste(Vector3(0, 0.99, -0.34), Vector3(1.8, 0.05, 0.36), B.f("fbf6e6"))
			for i in 10:
				if i % 7 != 2 and i % 7 != 6:
					b.kiste(Vector3(-0.76 + 0.18 * i, 1.03, -0.26), Vector3(0.08, 0.05, 0.2), B.f("1b1620"))
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(0.9 * s, 0.55, -0.42), Vector3(0.12, 0.6, 0.12), B.f("5f2015"))
				b.rohr([Vector3(0.6 * s, 1.35, -0.18), Vector3(0.6 * s, 1.5, -0.3)], [0.03], 5, B.f("d9a441"))
				b.kugel(Vector3(0.6 * s, 1.56, -0.3), 0.05, B.f("ffe08a", true), 5, 4)
			b.kiste(Vector3(0, 1.38, -0.17), Vector3(0.7, 0.42, 0.03), B.f("fbf6e6"), Vector3(-0.2, 0, 0))
		"kl_haus":   # nur die Vorderseite mit einem Stück Dach, wie ein kleines Haus im Baum
			b.kiste(Vector3(0, 1.3, 0.5), Vector3(3.2, 2.6, 1.0), B.f("c98a48"))
			b.kiste(Vector3(0, 1.05, -0.01), Vector3(1.2, 2.0, 0.06), B.f("2b1712"))
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(1.15 * s, 1.5, -0.03), Vector3(0.6, 0.7, 0.08), B.f("fbf6e6"))
				b.kiste(Vector3(1.15 * s, 1.5, -0.06), Vector3(0.48, 0.58, 0.06), B.f("ffe08a", true))
				b.kiste(Vector3(0.85 * s, 2.95, 0.45), Vector3(2.1, 0.14, 1.5), B.f("933624"), Vector3(0, 0, -0.42 * s))
			b.kiste(Vector3(0, 2.5, -0.1), Vector3(0.7, 0.32, 0.06), B.f("3f8fd6"))
		"kl_tuer":   # Angel links
			b.kiste(Vector3(0.55, 0.98, 0), Vector3(1.1, 1.9, 0.08), B.f("4c9136"))
			b.kugel(Vector3(0.95, 0.95, -0.08), 0.07, B.f("f4c542"), 6, 4)
		"kl_karton":
			b.kiste(Vector3(0, 0.35, 0), Vector3(0.8, 0.7, 0.7), B.f("c9a26a"))
			b.kiste(Vector3(0, 0.36, 0), Vector3(0.82, 0.71, 0.12), B.f("e8d3a4"))


static func _freibad(b: B, nm: String) -> void:
	match nm:
		"fr_becken":
			b.loft([B.ring(Vector3(0, 0.02, 0), 2.5, 18), B.ring(Vector3(0, 0.2, 0), 2.45, 18)], B.f("3f7f78"))
			for i in 18:
				var w := TAU * i / 18.0
				b.loft([B.ring(Vector3(cos(w) * 2.6, 0, sin(w) * 2.6), 0.42, 7), B.ring(Vector3(cos(w) * 2.6, 0.32 + 0.05 * (i % 3), sin(w) * 2.6), 0.38, 7)], [B.f("7a5233"), B.f("d9ad6c")])
		"fr_wasser":
			b.loft([B.ring(Vector3(0, 0, 0), 2.35, 18), B.ring(Vector3(0, 0.03, 0), 2.3, 18)], B.f("58c2c9"))
			for i in 7:
				b.kiste(Vector3(cos(i * 2.4) * 0.33 * i, 0.04, sin(i * 2.4) * 0.33 * i), Vector3(0.6, 0.02, 0.06), B.f("d6f6f7"), Vector3(0, i * 0.7, 0))
		"fr_turm":   # Sprungbrett, zeigt nach +X
			for x in [-0.4, 0.4]:
				for z in [-0.4, 0.4]:
					b.rohr([Vector3(x, 0, z), Vector3(x * 0.85, 1.7, z * 0.85)], [0.08], 6, B.f("6a4629"))
			b.kiste(Vector3(0, 1.7, 0), Vector3(1.1, 0.1, 1.1), B.f("a9793f"))
			b.kiste(Vector3(0.95, 1.79, 0), Vector3(1.9, 0.07, 0.55), B.f("3f8fd6"))
			for i in 5:
				b.kiste(Vector3(-0.5, 0.25 + 0.32 * i, 0), Vector3(0.08, 0.06, 0.8), B.f("8a5e36"))
		"fr_stuhl":   # Hochsitz vom Bademeister
			for x in [-0.42, 0.42]:
				for z in [-0.4, 0.4]:
					b.rohr([Vector3(x * 1.4, 0, z * 1.4), Vector3(x, 1.7, z)], [0.07], 6, B.f("fbf6e6"))
			for i in 4:
				b.kiste(Vector3(0, 0.3 + 0.35 * i, -0.5), Vector3(0.95, 0.07, 0.07), B.f("e0473c"))
			b.kiste(Vector3(0, 1.72, 0), Vector3(1.0, 0.1, 0.95), B.f("e0473c"))
			b.kiste(Vector3(0, 2.2, 0.45), Vector3(1.0, 0.9, 0.08), B.f("fbf6e6"))
			b.kiste(Vector3(0, 2.2, 0.4), Vector3(0.2, 0.6, 0.04), B.f("e0473c"))
			b.kiste(Vector3(0, 2.2, 0.4), Vector3(0.6, 0.2, 0.04), B.f("e0473c"))
		"fr_ring":   # Schwimmring
			for i in 10:
				var w := TAU * i / 10.0
				b.kugel(Vector3(cos(w) * 0.36, 0, sin(w) * 0.36), 0.15, B.f("e0473c") if i % 2 == 0 else B.f("fbf6e6"), 6, 4)
		"fr_tafel":
			tafel(b, 2.1, 1.25, 1.5, "3f8fd6")


static func _schwinger(b: B, nm: String) -> void:
	match nm:
		"sw_gestell":   # zwei Böcke und ein Querholz, 5 m hoch
			for z in [-1.3, 1.3]:
				for x in [-1.0, 1.0]:
					b.rohr([Vector3(x, 0, z * 1.15), Vector3(0, 5.0, z)], [0.15, 0.11], 7, B.f("6a4629"))
				b.kugel(Vector3(0, 5.0, z), 0.26, B.f("4c9136"), 7, 4)
			b.rohr([Vector3(0, 4.95, -1.6), Vector3(0, 5.05, 0), Vector3(0, 4.95, 1.6)], [0.13], 7, B.f("875c3a"))
			for i in 7:
				b.kugel(Vector3(0, 4.85, -1.4 + 0.46 * i), 0.2, B.f(["4c9136", "5aa53f"][i % 2]), 6, 4, Vector3(1.2, 0.7, 1))
		"sw_liane":   # hängt vom Ursprung 3,6 m herunter
			b.rohr([Vector3(0, 0, 0), Vector3(0.05, -1.2, 0), Vector3(-0.04, -2.4, 0), Vector3(0, -3.6, 0)], [0.05, 0.06, 0.05, 0.07], 6, [B.f("4c9136"), B.f("3f7d2e")])
			for i in 5:
				b.kiste(Vector3(0.12 * (1 if i % 2 == 0 else -1), -0.6 - 0.55 * i, 0), Vector3(0.24, 0.04, 0.13), B.f("6ab648"), Vector3(0, 0, 0.5 if i % 2 == 0 else -0.5))
		"sw_korb":
			b.loft([B.ring(Vector3(0, 0.05, 0), 0.62, 10), B.ring(Vector3(0, 0.4, 0), 0.75, 10), B.ring(Vector3(0, 0.75, 0), 0.8, 10)], [B.f("c9964f"), B.f("b9793a")], false)
			for i in 7:
				b.kugel(Vector3(cos(i * 2.4) * 0.4, 0.62, sin(i * 2.4) * 0.4), 0.3, B.f(["fbf6e6", "3f8fd6", "e0473c", "ffd34a"][i % 4]), 6, 4, Vector3(1.1, 0.6, 1))
		"sw_matsch":
			b.loft([B.ring(Vector3(0, 0.0, 0), 1.0, 12), B.ring(Vector3(0, 0.07, 0), 0.9, 12)], B.f("5a3c22"))
			for i in 5:
				b.kugel(Vector3(cos(i * 2.4) * 0.5, 0.07, sin(i * 2.4) * 0.5), 0.13, B.f("7a5233"), 6, 3, Vector3(1.3, 0.5, 1))
		"sw_busch":
			for e in [[0, 0.5, 0, 0.7], [-0.55, 0.35, 0.2, 0.5], [0.55, 0.38, 0.1, 0.52], [0.1, 0.32, -0.5, 0.48]]:
				b.kugel(Vector3(e[0], e[1], e[2]), e[3], [B.f("2f7a4a"), B.f("3f9a5c"), B.f("55b070")], 8, 5)
		"sw_tafel":
			tafel(b, 2.0, 1.05, 1.4, "3f7d2e")


static func _gipfel(b: B, nm: String) -> void:
	match nm:
		"gi_berg":
			var r := []
			for e in BERG:
				var q := B.ring(Vector3(0, e[1], 0), e[0], 12, Vector3.UP, 1.0, e[1] * 0.4)
				r.append(q)
			b.loft(r, [B.f("6f6a72"), B.f("85808a"), B.f("9a95a0"), B.f("eef4f7")], true, false)
		"gi_fahne":
			b.rohr([Vector3(0, 0, 0), Vector3(0, 1.3, 0)], [0.035], 6, B.f("9c7446"))
			b.scheibe([Vector2(0, 1.28), Vector2(0, 0.86), Vector2(-0.62, 1.08)], 0.03, B.f("e0473c"))
		"gi_zelt":
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(0.42 * s, 0.5, 0), Vector3(0.08, 1.25, 1.5), B.f("f28a2e") if s > 0 else B.f("ffb25a"), Vector3(0, 0, 0.72 * s))
			b.kiste(Vector3(0, 0.04, 0), Vector3(1.5, 0.06, 1.5), B.f("6a4629"))
		"gi_tafel":
			tafel(b, 2.0, 1.05, 1.4, "565a66")
