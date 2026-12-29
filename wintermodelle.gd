extends RefCounted
## Runde 217: alles, was im Wintertal steht (wintertal.gd), aus baukasten.gd gebaut. So kommt keine Modell-Datei dazu.
## netz(Name) gibt das fertige Netz (einmal gebaut, dann gemerkt). Vorne = -Z.

const B := preload("res://baukasten.gd")
const SCHNEE := "dce9fc"
const EIS := "a9d8ee"
const HOLZ := "8a5a38"
const HELL := "c99a5b"
const DUNKEL := "4a2f1e"
const ROT := "d8372f"
const GELB := "f4b63a"
const BLAU := "3f8fd6"
static var _da := {}


static func netz(nm: String) -> ArrayMesh:
	if not _da.has(nm):
		var b := B.new(hash(nm) % 9999)
		_bau(b, nm)
		_da[nm] = b.mesh(nm)
	return _da[nm]


static func _bau(b: B, nm: String) -> void:
	var f := func(c: String) -> Color: return B.f(c)
	var s: Color = f.call(SCHNEE)
	var holz: Color = f.call(HOLZ)
	var schwarz: Color = f.call("20242c")
	match nm.get_slice("_", 1):
		"kuehl":   # so hoch wie ein Haus. Hinten ist es dunkelblau, da geht es weiter
			var w: Color = f.call("e9eef0")
			var innen: Color = B.f("bfe9ff", true)
			b.kiste(Vector3(0, 2.9, 1.5), Vector3(4.2, 5.8, 0.3), w)
			for x in [-1.95, 1.95]:
				b.kiste(Vector3(x, 2.9, 0.1), Vector3(0.3, 5.8, 2.8), w)
			for y in [0.12, 5.68]:
				b.kiste(Vector3(0, y, 0.1), Vector3(4.2, 0.24, 2.8), w)
			b.kiste(Vector3(0, 2.7, 1.32), Vector3(3.5, 5.0, 0.04), innen)
			for y in [3.7, 4.7]:
				for k in 7:   # Gitterböden mit Sachen darauf
					b.kiste(Vector3(-1.5 + k * 0.5, y, 0.6), Vector3(0.05, 0.05, 1.3), f.call("b9c4cc"))
			b.kugel(Vector3(-1.0, 4.0, 0.6), 0.3, f.call("5fb04a"), 8, 5)
			b.kiste(Vector3(0.1, 3.98, 0.6), Vector3(0.7, 0.5, 0.6), f.call(GELB))
			b.rohr([Vector3(1.1, 3.72, 0.6), Vector3(1.1, 4.3, 0.6), Vector3(1.1, 4.5, 0.6)], [0.2, 0.2, 0.09], 8, f.call("fbfbf6"))
			b.kugel(Vector3(-0.6, 4.95, 0.7), 0.24, f.call(ROT), 8, 5)
			b.rohr([Vector3(0.4, 4.9, 0.7), Vector3(1.4, 4.9, 0.7)], [0.16, 0.16], 7, f.call("d9705a"))
			for k in 9:   # Reif am Rand
				b.kugel(Vector3(-1.9 + k * 0.48, 5.82 + 0.05 * (k % 2), -0.9 + 0.5 * (k % 3)), 0.42, s, 6, 4, Vector3(1.2, 0.5, 1.2))
				b.loft([B.ring(Vector3(-1.7 + k * 0.42, 5.56, -1.3), 0.09, 5), B.ring(Vector3(-1.7 + k * 0.42, 5.15 - 0.2 * (k % 3), -1.3), 0.01, 5)], f.call(EIS))
			for k in 8:
				b.kugel(Vector3(-2.6 + k * 0.75, 0.0, -1.7 - 0.3 * (k % 3)), 0.55, s, 7, 4, Vector3(1.3, 0.4, 1.1))
		"tuer":   # Angel links im Ursprung
			b.kiste(Vector3(2.0, 2.9, 0), Vector3(4.1, 5.7, 0.35), f.call("f4f7f8"))
			b.kiste(Vector3(3.6, 2.9, -0.35), Vector3(0.18, 1.5, 0.18), f.call("9aa6ad"))
			b.kiste(Vector3(1.6, 4.3, -0.2), Vector3(1.3, 0.9, 0.05), f.call("fff2a8"), Vector3(0, 0, 0.06))
			b.kugel(Vector3(1.6, 4.72, -0.24), 0.1, f.call(ROT), 6, 4)
			b.kugel(Vector3(2.8, 4.9, -0.24), 0.16, f.call("5fb04a"), 6, 4)
			b.kiste(Vector3(0.7, 3.2, -0.2), Vector3(0.7, 0.9, 0.04), f.call("fbfbf6"), Vector3(0, 0, -0.1))
			b.kugel(Vector3(0.6, 3.6, -0.24), 0.09, f.call(BLAU), 6, 4)
			for x in [0.0, 4.0]:
				b.kiste(Vector3(x, 2.9, 0.2), Vector3(0.12, 5.5, 0.12), f.call("b9c4cc"))
		"tanne":
			b.rohr([Vector3(0, -0.4, 0), Vector3(0, 1.2, 0)], [0.28, 0.2], 6, f.call("6a4629"))
			for k in 4:
				var y := 0.9 + k * 1.15
				var r := 1.75 - k * 0.38
				b.loft([B.ring(Vector3(0, y, 0), r, 8, Vector3.UP, 1.0, k * 0.3), B.ring(Vector3(0, y + 0.55, 0), r * 0.7, 8, Vector3.UP, 1.0, k * 0.3)], f.call("2f6a4c"))
				b.loft([B.ring(Vector3(0, y + 0.5, 0), r * 0.86, 8, Vector3.UP, 1.0, k * 0.3 + 0.2), B.ring(Vector3(0, y + 1.5, 0), 0.05, 8, Vector3.UP, 1.0, k * 0.3 + 0.2)], s)
		"wehe":
			b.kugel(Vector3.ZERO, 1.0, s, 9, 5, Vector3(1.6, 0.5, 1.1))
			b.kugel(Vector3(1.1, 0, 0.3), 0.7, s, 8, 5, Vector3(1.4, 0.5, 1.0))
		"laterne":
			b.rohr([Vector3(0, 0, 0), Vector3(0, 2.3, 0)], [0.09, 0.06], 6, f.call(DUNKEL))
			b.kiste(Vector3(0, 2.55, 0), Vector3(0.36, 0.5, 0.36), B.f("ffd36b", true), Vector3.ZERO, 0.8)
			b.kiste(Vector3(0, 2.86, 0), Vector3(0.5, 0.14, 0.5), s, Vector3.ZERO, 0.6)
			b.kugel(Vector3(0, 0, 0), 0.4, s, 7, 4, Vector3(1.2, 0.5, 1.2))
		"schild":
			for x in [-0.75, 0.75]:
				b.rohr([Vector3(x, 0, 0), Vector3(x, 1.9, 0)], [0.08, 0.07], 6, holz)
			b.kiste(Vector3(0, 1.55, -0.06), Vector3(2.1, 1.1, 0.1), f.call(HELL))
			b.kiste(Vector3(0, 2.14, -0.06), Vector3(2.25, 0.16, 0.24), s, Vector3.ZERO, 0.8)
		# ---------------------------------------------------- Schneemann
		"mleib":
			b.kugel(Vector3(0, 0.75, 0), 0.95, s, 11, 7, Vector3(1.08, 0.88, 1.0))
			b.kugel(Vector3(0, 1.95, 0), 0.66, s, 10, 6)
			for k in 3:
				b.kugel(Vector3(0, 1.62 + k * 0.28, -0.6 - 0.03 * (k % 2)), 0.08, schwarz, 6, 4)
			b.loft([B.ring(Vector3(0, 2.36, 0), 0.5, 10), B.ring(Vector3(0, 2.46, 0), 0.53, 10), B.ring(Vector3(0, 2.6, 0), 0.44, 10)], f.call(ROT))
			b.kiste(Vector3(0.3, 2.05, -0.56), Vector3(0.24, 0.75, 0.1), f.call(ROT), Vector3(0.2, 0, 0.12))
		"mkopf":
			b.kugel(Vector3(0, 0.38, 0), 0.5, s, 10, 6)
			for x in [-1.0, 1.0]:
				b.auge(Vector3(0.19 * x, 0.47, -0.4), 0.13)
			b.loft([B.ring(Vector3(0, 0.36, -0.46), 0.09, 6, Vector3.FORWARD), B.ring(Vector3(0.02, 0.33, -1.0), 0.015, 6, Vector3.FORWARD)], f.call("f28a2e"))
			b.rohr([Vector3(0, 0.78, 0), Vector3(0, 0.84, 0)], [0.56, 0.56], 12, f.call("3b3f46"))
			b.rohr([Vector3(0, 0.84, 0), Vector3(0.03, 1.4, 0)], [0.4, 0.43], 12, f.call("3b3f46"))
			b.rohr([Vector3(0, 0.85, 0), Vector3(0, 0.98, 0)], [0.415, 0.42], 12, f.call(GELB))
		"mbraue":
			b.kiste(Vector3.ZERO, Vector3(0.3, 0.08, 0.1), f.call(DUNKEL))
		"mmund":
			b.kugel(Vector3.ZERO, 0.14, f.call("2b1712"), 8, 4, Vector3(1.4, 0.8, 0.5))
		"marm":
			b.rohr([Vector3.ZERO, Vector3(0.45, 0.12, 0), Vector3(0.95, 0.35, -0.1)], [0.06, 0.05, 0.035], 5, holz)
			for e in [Vector3(1.15, 0.55, -0.1), Vector3(1.22, 0.35, -0.12), Vector3(1.05, 0.62, -0.05)]:
				b.rohr([Vector3(0.93, 0.34, -0.1), e], [0.03, 0.015], 4, holz)
		"pfuetze":
			b.loft([B.ring(Vector3(0, 0.02, 0), 1.0, 14), B.ring(Vector3(0, 0.05, 0), 0.94, 14)], f.call("7cc4ea"))
		# ---------------------------------------------------- Eisloch
		"loch":
			b.loft([B.ring(Vector3(0, 0.02, 0), 0.62, 12), B.ring(Vector3(0, 0.05, 0), 0.6, 12)], f.call("163a58"))
			for k in 11:
				var w := k * TAU / 11.0
				b.kiste(Vector3(cos(w) * 0.72, 0.06, sin(w) * 0.72), Vector3(0.3, 0.14 + 0.05 * (k % 3), 0.22), f.call("d6eef8"), Vector3(0, -w + 0.3, 0.1))
		"hocker":
			b.kiste(Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.6), f.call(BLAU), Vector3.ZERO, 0.92)
			b.kiste(Vector3(0, 0.64, 0), Vector3(0.74, 0.1, 0.64), f.call("fbfbf6"))
			b.kiste(Vector3(0, 0.36, -0.31), Vector3(0.4, 0.16, 0.02), f.call("fbfbf6"))
		"angel":
			b.rohr([Vector3.ZERO, Vector3(0, 0.5, -0.5), Vector3(0, 0.72, -1.1)], [0.035, 0.025, 0.012], 5, f.call(HELL))
			b.kugel(Vector3(0.05, 0.1, -0.08), 0.07, f.call("9aa6ad"), 6, 4)
		"regal":
			for x in [-2.3, 2.3]:
				b.kiste(Vector3(x, 1.35, 0), Vector3(0.18, 2.7, 0.7), holz)
			for y in [0.35, 1.15, 1.95]:
				b.kiste(Vector3(0, y, 0), Vector3(4.7, 0.12, 0.74), f.call(HELL))
			b.kiste(Vector3(0, 1.35, 0.33), Vector3(4.6, 2.6, 0.06), f.call("a9764a"))
			b.kiste(Vector3(0, 3.08, 0), Vector3(3.4, 0.62, 0.14), f.call(BLAU))
			b.kiste(Vector3(0, 2.72, 0), Vector3(5.0, 0.14, 0.95), s, Vector3.ZERO, 0.92)
		"fund":
			_fund(b, nm.get_slice("_", 2).to_int())
		"ente":
			_ente(b, Vector3.ZERO, 1.0)
		# ---------------------------------------------------- Schlitten
		"schlitten":
			for x in [-0.42, 0.42]:
				b.rohr([Vector3(x, 0.4, -2.25), Vector3(x, 0.12, -2.0), Vector3(x, 0.07, -1.6), Vector3(x, 0.07, 1.9)], [0.05, 0.05, 0.05, 0.05], 5, f.call(ROT))
				for z in [-1.4, -0.2, 1.0]:
					b.kiste(Vector3(x, 0.22, z), Vector3(0.07, 0.3, 0.08), holz)
			for k in 3:
				b.kiste(Vector3(-0.3 + 0.3 * k, 0.41, 0.0), Vector3(0.26, 0.07, 3.7), f.call(HELL))
			b.kiste(Vector3(0, 0.75, 1.82), Vector3(0.95, 0.7, 0.08), f.call(ROT))
		"leine":
			b.rohr([Vector3(0, 0, 0), Vector3(0, -0.1, -0.6), Vector3(0, 0, -1.2)], [0.02, 0.02, 0.02], 4, f.call(DUNKEL))
		"rute":   # Wurst am Stock, hängt von hinten über den Dackel
			b.rohr([Vector3(0, 0, 0), Vector3(0, 1.1, -1.4), Vector3(0, 1.3, -2.9)], [0.045, 0.035, 0.02], 5, f.call(HELL))
		"wurst":
			b.rohr([Vector3(0, 0, 0), Vector3(0, -0.42, 0)], [0.008, 0.008], 4, f.call("fbfbf6"))
			b.rohr([Vector3(0, -0.45, -0.24), Vector3(0, -0.52, -0.1), Vector3(0, -0.52, 0.1), Vector3(0, -0.45, 0.24)], [0.05, 0.09, 0.09, 0.05], 7, f.call("c4552f"))
		"bogen":   # START und ZIEL
			for x in [-1.9, 1.9]:
				b.rohr([Vector3(x, 0, 0), Vector3(x, 3.2, 0)], [0.13, 0.11], 7, [f.call(ROT)])
				b.kugel(Vector3(x, 3.35, 0), 0.24, s, 7, 4)
			b.kiste(Vector3(0, 3.0, 0), Vector3(3.9, 0.75, 0.12), f.call("fbf6ea"))
			b.kiste(Vector3(0, 3.44, 0), Vector3(4.0, 0.16, 0.26), s, Vector3.ZERO, 0.9)
		# ---------------------------------------------------- Iglu
		"block":
			b.kiste(Vector3(0, 0.25, 0), Vector3(1.05, 0.48, 0.55), f.call("cfe0f8"), Vector3.ZERO, 0.94)
		"stapel":
			for k in 9:
				b.kiste(Vector3(-1.1 + 1.12 * (k % 3), 0.25 + 0.5 * floorf(k / 3.0), 0.12 * (k % 2)), Vector3(1.05, 0.48, 0.55), f.call("cfe0f8"), Vector3(0, 0.05 * (k % 3 - 1), 0), 0.94)
		"tunnel":
			for k in 7:
				var w := PI * (k + 0.5) / 7.0
				for z in 3:
					b.kiste(Vector3(cos(w) * 1.05, sin(w) * 1.25, -0.6 * z), Vector3(0.3, 0.62, 0.58), f.call("cfe0f8"), Vector3(0, 0, w), 0.95)
			b.kiste(Vector3(0, 0.4, 0.35), Vector3(1.7, 0.8, 0.05), f.call("16324a"))
			b.kiste(Vector3(0, 0.55, 0.34), Vector3(1.0, 1.1, 0.05), f.call("16324a"))
		"tasse":
			b.rohr([Vector3(0, 0, 0), Vector3(0, 0.28, 0)], [0.13, 0.15], 8, f.call(ROT))
			b.rohr([Vector3(0, 0.27, 0), Vector3(0, 0.3, 0)], [0.13, 0.13], 8, f.call("6b3b1e"))
			b.kugel(Vector3(0.02, 0.31, 0), 0.07, f.call("fff6ee"), 6, 4)
			b.rohr([Vector3(0.13, 0.22, 0), Vector3(0.23, 0.16, 0), Vector3(0.13, 0.08, 0)], [0.02, 0.02, 0.02], 4, f.call(ROT))
		"leuchter":
			b.rohr([Vector3(0, 0, 0), Vector3(0, -1.6, 0)], [0.04, 0.04], 5, f.call(GELB))
			for r in [[1.7, -1.6, 12], [1.0, -2.3, 8]]:
				for k in r[2]:
					var w: float = k * TAU / r[2]
					var p := Vector3(cos(w) * r[0], r[1], sin(w) * r[0])
					b.rohr([Vector3(0, r[1] + 0.3, 0), p], [0.03, 0.03], 4, f.call(GELB))
					b.kugel(p + Vector3(0, 0.12, 0), 0.12, B.f("fff0b0", true), 6, 4)
					b.loft([B.ring(p, 0.09, 5), B.ring(p - Vector3(0, 0.6, 0), 0.01, 5)], f.call("cfeefb"))
		"kamin":
			b.kiste(Vector3(0, 1.6, 0.3), Vector3(3.4, 3.2, 0.9), f.call("c4dcee"))
			b.kiste(Vector3(0, 0.85, -0.18), Vector3(1.7, 1.5, 0.1), f.call("1c1a22"))
			b.kiste(Vector3(0, 1.85, -0.3), Vector3(3.7, 0.24, 0.6), holz)
			for k in 5:
				b.loft([B.ring(Vector3(-0.5 + 0.25 * k, 0.2, -0.3), 0.16, 5), B.ring(Vector3(-0.5 + 0.25 * k, 0.75 + 0.25 * (k % 2), -0.3), 0.01, 5)], B.f("7fd4ff", true))
		"sofa":
			b.kiste(Vector3(0, 0.4, 0), Vector3(3.2, 0.7, 1.2), f.call("7a9fd0"))
			b.kiste(Vector3(0, 1.0, 0.5), Vector3(3.2, 1.0, 0.35), f.call("6488bd"))
			for x in [-1.6, 1.6]:
				b.kiste(Vector3(x, 0.65, 0), Vector3(0.35, 1.0, 1.25), f.call("6488bd"))
			b.kugel(Vector3(-0.8, 0.95, 0.2), 0.34, f.call(GELB), 6, 4, Vector3(1, 1, 0.4))
		"tresen":
			b.kiste(Vector3(0, 0.55, 0), Vector3(3.0, 1.1, 0.8), f.call("b6d3ea"))
			b.kiste(Vector3(0, 1.15, 0), Vector3(3.3, 0.12, 1.0), holz)
			b.rohr([Vector3(0.9, 1.2, 0), Vector3(0.9, 1.75, 0)], [0.32, 0.24], 9, f.call("c98a3c"))
			b.rohr([Vector3(0.9, 1.4, -0.3), Vector3(0.9, 1.55, -0.5)], [0.05, 0.04], 5, f.call("c98a3c"))
		"teppich":
			for k in 4:
				b.loft([B.ring(Vector3(0, 0.01 + 0.012 * k, 0), 3.6 - 0.8 * k, 18), B.ring(Vector3(0, 0.02 + 0.012 * k, 0), 3.55 - 0.8 * k, 18)], f.call([ROT, "f6efe0", BLAU, GELB][k]))
		"rutsche":
			for k in 9:
				var u := k / 8.0
				b.kiste(Vector3(0, 3.2 * (1.0 - u) * (1.0 - u) + 0.15, -4.6 * u), Vector3(1.1, 0.14, 0.75), f.call(EIS), Vector3(-0.75 * (1.0 - u), 0, 0))
				for x in [-0.6, 0.6]:
					b.kiste(Vector3(x, 3.2 * (1.0 - u) * (1.0 - u) + 0.35, -4.6 * u), Vector3(0.14, 0.4, 0.75), f.call("cfe0f8"), Vector3(-0.75 * (1.0 - u), 0, 0))
			b.kiste(Vector3(0, 1.55, 0.6), Vector3(1.4, 3.1, 0.8), f.call("cfe0f8"))
		# ---------------------------------------------------- Bob
		"bob":   # hohler Stamm, oben offen, auf Kufen
			var ro: Array = []
			for z in [-2.1, -1.2, 0.0, 1.2, 2.1]:
				var q := []
				for k in 9:
					var w := lerpf(-0.35, PI + 0.35, k / 8.0)
					q.append(Vector3(cos(w) * 0.72, 0.85 - sin(w) * 0.62, z))
				ro.append(q)
			for i in 4:
				for k in 8:
					var a: Vector3 = ro[i][k]
					var c: Vector3 = ro[i + 1][k]
					var d: Vector3 = ro[i + 1][k + 1]
					var e: Vector3 = ro[i][k + 1]
					var innen := func(v: Vector3) -> Vector3: return Vector3(v.x * 0.84, 0.85 + (v.y - 0.85) * 0.82, v.z)
					b.viereck(a, c, d, e, f.call(["7a5233", "6a4629", "875c3a"][(i + k) % 3]), Vector3(0, 0.85, (a.z + c.z) * 0.5))
					b.viereck(innen.call(e), innen.call(d), innen.call(c), innen.call(a), f.call("d9b27a"), Vector3(0, -4.0, (a.z + c.z) * 0.5))
			b.kugel(Vector3(0, 0.72, -2.1), 0.6, f.call("7a5233"), 9, 5, Vector3(1.1, 0.95, 0.7))
			for x in [-1.0, 1.0]:
				b.auge(Vector3(0.28 * x, 0.95, -2.4), 0.17)
				b.rohr([Vector3(0.5 * x, 0.35, -2.3), Vector3(0.5 * x, 0.06, -1.9), Vector3(0.5 * x, 0.06, 1.9)], [0.05, 0.05, 0.05], 5, f.call("b9c4cc"))
			b.kiste(Vector3(0, 0.55, -2.55), Vector3(0.5, 0.12, 0.1), f.call("fbfbf6"))
			b.rohr([Vector3(0.7, 0.9, 0.9), Vector3(1.05, 1.3, 1.0)], [0.08, 0.05], 5, f.call("7a5233"))
			b.kugel(Vector3(1.12, 1.42, 1.0), 0.2, f.call("5aa53f"), 6, 4, Vector3(1.3, 0.6, 1))
		"haufen":
			for e in [[0, 0, 0, 2.6], [-1.9, 0, 0.6, 1.7], [1.9, 0, 0.4, 1.8], [0.4, 0.9, 1.0, 1.7]]:
				b.kugel(Vector3(e[0], e[1], e[2]), e[3], s, 10, 6, Vector3(1, 0.75, 1))
		"kegel":
			b.kugel(Vector3(0, 0.35, 0), 0.42, s, 8, 5)
			b.kugel(Vector3(0, 0.95, 0), 0.28, s, 8, 5)
			b.kiste(Vector3(0, 1.0, -0.3), Vector3(0.05, 0.05, 0.25), f.call("f28a2e"))
			for x in [-0.09, 0.09]:
				b.kugel(Vector3(x, 1.05, -0.25), 0.035, schwarz, 5, 3)
		"rampe":
			b.kiste(Vector3(0, 1.0, 0), Vector3(5.2, 0.3, 6.0), f.call(HELL))
			for x in [-2.3, 2.3]:
				for z in [-2.6, 2.6]:
					b.rohr([Vector3(x, -6, z), Vector3(x, 1, z)], [0.2, 0.2], 6, holz)
			b.kiste(Vector3(0, 4.6, -2.8), Vector3(5.4, 0.9, 0.16), f.call(BLAU))
			for x in [-2.6, 2.6]:
				b.rohr([Vector3(x, 1, -2.8), Vector3(x, 5.0, -2.8)], [0.13, 0.12], 6, f.call(ROT))
		# ---------------------------------------------------- Eishockey
		"rink":   # nur die Bande und die Linien, das Eis liefert der See
			var lx := 12.0
			var lz := 6.5
			for z in [-lz, lz]:
				for k in 12:
					b.kiste(Vector3(-11 + 2 * k, 0.32, z), Vector3(1.98, 0.64, 0.16), f.call("fbfbf6") if k % 2 else f.call("dfe9ef"))
				b.kiste(Vector3(0, 0.66, z), Vector3(24.1, 0.08, 0.2), f.call(ROT))
			for x in [-lx, lx]:
				for e in [[-4.25, 4.5], [4.25, 4.5]]:
					b.kiste(Vector3(x, 0.32, e[0]), Vector3(0.16, 0.64, e[1]), f.call("fbfbf6"))
					b.kiste(Vector3(x, 0.66, e[0]), Vector3(0.2, 0.08, e[1]), f.call(ROT))
			for e in [[0.0, "d8372f"], [-5.5, "3f8fd6"], [5.5, "3f8fd6"]]:
				b.kiste(Vector3(e[0], 0.03, 0), Vector3(0.16, 0.02, 12.8), f.call(e[1]))
			for k in 20:
				var w := k * TAU / 20.0
				b.kiste(Vector3(cos(w) * 1.7, 0.03, sin(w) * 1.7), Vector3(0.1, 0.02, 0.55), f.call(ROT), Vector3(0, -w, 0))
		"tor":   # Öffnung nach -Z, 3,2 breit
			for x in [-1.6, 1.6]:
				b.rohr([Vector3(x, 0, 0), Vector3(x, 1.5, 0), Vector3(x * 0.9, 1.4, 0.9), Vector3(x * 0.9, 0, 1.1)], [0.07, 0.07, 0.05, 0.05], 6, f.call(ROT))
			b.rohr([Vector3(-1.6, 1.5, 0), Vector3(1.6, 1.5, 0)], [0.07, 0.07], 6, f.call(ROT))
			for k in 9:
				b.kiste(Vector3(-1.4 + 0.35 * k, 0.75, 1.0), Vector3(0.03, 1.45, 0.03), f.call("eef4fb"))
			for k in 4:
				b.kiste(Vector3(0, 0.25 + 0.35 * k, 1.0), Vector3(2.9, 0.03, 0.03), f.call("eef4fb"))
		"puck":
			b.rohr([Vector3(0, 0.0, 0), Vector3(0, 0.16, 0)], [0.26, 0.26], 12, schwarz)
		"schlaeger":   # Hand im Ursprung, Kelle vorn unten
			b.rohr([Vector3(0, 0.25, 0.1), Vector3(0, -0.75, -0.55)], [0.035, 0.035], 5, f.call(HELL))
			b.kiste(Vector3(0, -0.8, -0.78), Vector3(0.06, 0.16, 0.5), f.call(ROT))
		"tafel":
			for x in [-1.4, 1.4]:
				b.rohr([Vector3(x, 0, 0), Vector3(x, 3.4, 0)], [0.1, 0.09], 6, holz)
			b.kiste(Vector3(0, 2.7, 0), Vector3(3.6, 1.6, 0.16), f.call("1f2c3a"))
			b.kiste(Vector3(0, 3.56, 0), Vector3(3.8, 0.18, 0.4), s, Vector3.ZERO, 0.9)
		"stoepsel":
			b.rohr([Vector3(0, 0, 0), Vector3(0, 0.3, 0)], [0.34, 0.42], 12, schwarz)
			b.rohr([Vector3(0, 0.3, 0), Vector3(0, 0.42, 0)], [0.08, 0.08], 6, f.call("b9c4cc"))
			for k in 6:
				b.kugel(Vector3(0.05 * (k % 2), 0.5 + 0.14 * k, 0), 0.07, f.call("b9c4cc"), 5, 3)
		"bild":   # für die Karte und die Entdecker-Wand
			for e in [["kuehl", Vector3.ZERO, 1.0, 0.0], ["tuer", Vector3(-2.0, 0, -1.4), 1.0, 1.9]]:
				var t := B.new(3)
				_bau(t, "w_" + str(e[0]))
				b.dazu(t, Transform3D(Basis(Vector3.UP, e[3]).scaled(Vector3.ONE * e[2]), e[1]))


static func _ente(b: B, o: Vector3, g: float) -> void:
	b.kugel(o + Vector3(0, 0.18, 0) * g, 0.24 * g, B.f("ffd23a"), 8, 5, Vector3(0.9, 0.75, 1.2))
	b.kugel(o + Vector3(0, 0.46, -0.16) * g, 0.16 * g, B.f("ffd23a"), 8, 5)
	b.kiste(o + Vector3(0, 0.43, -0.34) * g, Vector3(0.13, 0.05, 0.14) * g, B.f("f28a2e"))
	for x in [-1.0, 1.0]:
		b.kugel(o + Vector3(0.09 * x, 0.5, -0.28) * g, 0.03 * g, B.f("20242c"), 5, 3)


## Was am Haken hängt (eisangeln.gd FAENGE), Unterseite bei 0, etwa 0,7 groß
static func _fund(b: B, i: int) -> void:
	var f := func(c: String) -> Color: return B.f(c)
	match i:
		0:   # Wecker
			b.rohr([Vector3(0, 0.36, 0.1), Vector3(0, 0.36, -0.1)], [0.28, 0.28], 12, f.call("d8372f"))
			b.rohr([Vector3(0, 0.36, -0.1), Vector3(0, 0.36, -0.12)], [0.23, 0.23], 12, f.call("fbfbf6"))
			for x in [-1.0, 1.0]:
				b.kugel(Vector3(0.17 * x, 0.68, 0), 0.11, f.call("f4b63a"), 7, 4)
				b.rohr([Vector3(0.15 * x, 0.14, 0), Vector3(0.2 * x, 0, 0)], [0.04, 0.03], 5, f.call("7a5233"))
			b.kiste(Vector3(0, 0.44, -0.13), Vector3(0.03, 0.16, 0.02), f.call("20242c"))
			b.kiste(Vector3(0.06, 0.36, -0.13), Vector3(0.13, 0.03, 0.02), f.call("20242c"))
		1:   # Teekanne
			b.kugel(Vector3(0, 0.28, 0), 0.3, f.call("5fa8c8"), 10, 6, Vector3(1, 0.9, 1))
			b.rohr([Vector3(0, 0.3, -0.24), Vector3(0, 0.42, -0.42), Vector3(0, 0.56, -0.5)], [0.08, 0.05, 0.04], 6, f.call("5fa8c8"))
			b.rohr([Vector3(0, 0.42, 0.24), Vector3(0, 0.4, 0.45), Vector3(0, 0.16, 0.27)], [0.035, 0.035, 0.035], 5, f.call("fbfbf6"))
			b.kugel(Vector3(0, 0.58, 0), 0.07, f.call("f4b63a"), 6, 4)
		2:   # Rollschuh
			b.kiste(Vector3(0, 0.3, 0.05), Vector3(0.24, 0.2, 0.62), f.call("8a5cc2"))
			b.kiste(Vector3(0, 0.52, 0.22), Vector3(0.24, 0.4, 0.28), f.call("8a5cc2"))
			for z in [-0.2, 0.25]:
				for x in [-0.12, 0.12]:
					b.rohr([Vector3(x - 0.03, 0.1, z), Vector3(x + 0.03, 0.1, z)], [0.1, 0.1], 8, f.call("f4b63a"))
		3:   # Zettel mit Unterschrift vom Fisch
			b.kiste(Vector3(0, 0.38, 0), Vector3(0.62, 0.72, 0.03), f.call("fbf6ea"), Vector3(-0.1, 0, 0.06))
			for k in 4:
				b.kiste(Vector3(0, 0.6 - 0.13 * k, -0.04 - 0.01 * k), Vector3(0.44 - 0.08 * (k % 2), 0.03, 0.02), f.call("3a4a66"))
		4:   # Telefon
			b.kiste(Vector3(0, 0.16, 0), Vector3(0.6, 0.3, 0.44), f.call("d8372f"), Vector3.ZERO, 0.75)
			b.rohr([Vector3(-0.36, 0.36, 0), Vector3(-0.2, 0.44, 0), Vector3(0.2, 0.44, 0), Vector3(0.36, 0.36, 0)], [0.1, 0.05, 0.05, 0.1], 7, f.call("b02a24"))
			b.rohr([Vector3(0, 0.18, -0.2), Vector3(0, 0.24, -0.24)], [0.12, 0.12], 9, f.call("fbfbf6"))
		5:   # Unterhose
			b.kiste(Vector3(0, 0.5, 0), Vector3(0.7, 0.2, 0.08), f.call("fbfbf6"))
			for x in [-1.0, 1.0]:
				b.kiste(Vector3(0.18 * x, 0.26, 0), Vector3(0.3, 0.4, 0.08), f.call("fbfbf6"), Vector3(0, 0, 0.12 * x))
				for k in 3:
					b.kugel(Vector3(0.18 * x + 0.06 * (k - 1), 0.18 + 0.15 * k, -0.05), 0.045, f.call("e87aa8"), 5, 3)
		6:   # Klodeckel
			b.loft([B.ring(Vector3(0, 0.42, 0.04), 0.4, 14, Vector3.FORWARD, 1.15), B.ring(Vector3(0, 0.42, -0.04), 0.38, 14, Vector3.FORWARD, 1.15)], f.call("9fd6c4"))
			b.kugel(Vector3(0, 0.45, -0.06), 0.1, f.call("f28a2e"), 5, 3, Vector3(1.6, 0.8, 0.4))
		7:   # Ente
			_ente(b, Vector3.ZERO, 1.2)
		8:   # Fahrradlenker mit Klingel
			b.rohr([Vector3(-0.45, 0.42, 0.2), Vector3(-0.35, 0.5, 0), Vector3(0, 0.44, -0.08), Vector3(0.35, 0.5, 0), Vector3(0.45, 0.42, 0.2)], [0.05, 0.035, 0.035, 0.035, 0.05], 6, f.call("b9c4cc"))
			b.rohr([Vector3(0, 0, 0), Vector3(0, 0.44, -0.08)], [0.04, 0.04], 6, f.call("3f8fd6"))
			b.kugel(Vector3(0.2, 0.56, -0.05), 0.09, f.call("f4b63a"), 7, 4)
		9:   # echter Fisch, mit Brille
			b.kugel(Vector3(0, 0.3, 0), 0.3, f.call("e88a3a"), 9, 6, Vector3(0.6, 0.85, 1.3))
			b.scheibe([Vector2(-0.35, 0.3), Vector2(-0.65, 0.52), Vector2(-0.6, 0.3), Vector2(-0.65, 0.08)], 0.05, f.call("d8703a"))
			for x in [-1.0, 1.0]:
				b.auge(Vector3(0.13 * x, 0.38, -0.26), 0.07)
				b.rohr([Vector3(0.14 * x, 0.38, -0.34), Vector3(0.14 * x, 0.38, -0.36)], [0.1, 0.1], 9, f.call("20242c"))
