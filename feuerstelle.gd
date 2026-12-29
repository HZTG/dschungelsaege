extends RefCounted
## Runde 219: Feuerstelle und Sitzstämme am Lagerfeuer, auch im Hauptmenü. Vorher waren das acht nackte Zylinder, jetzt ist es je ein Netz (baukasten.gd).

const BK := preload("res://baukasten.gd")
const RINDE := "5e3d25"
const HOLZ := "d9a866"

static var netz := {}
static var blick: ShaderMaterial


static func stoff() -> ShaderMaterial:   # eigener, denn das Camp steht vor zonen.blick_stoff
	if blick == null:
		blick = ShaderMaterial.new()
		blick.shader = preload("res://shaders/blickfang.gdshader")
	return blick


## Steinkreis, Asche, Glut und ein Zelt aus angekohlten Scheiten. Die Flammen setzt main._campfire hinein
static func herd() -> ArrayMesh:
	if not netz.has("herd"):
		var b := BK.new(19)
		b.loft([BK.ring(Vector3(0, 0.0, 0), 0.86, 11), BK.ring(Vector3(0, 0.09, 0), 0.7, 11), BK.ring(Vector3(0, 0.13, 0), 0.3, 11)], BK.f("4a4440"), true, false)
		for i in 10:
			var w := TAU * i / 10.0
			var g := 0.2 + 0.035 * ((i * 7) % 3)
			b.kugel(Vector3(cos(w) * 0.9, g * 0.5, sin(w) * 0.9), g, BK.f(["9a9aa0", "84858e", "ada79c"][i % 3]), 6, 4, Vector3(1.05, 0.85, 1.05))
		for i in 7:
			var w := 0.4 + i * 2.4
			b.kiste(Vector3(cos(w), 0, sin(w)) * (0.18 + 0.05 * i) + Vector3(0, 0.15, 0), Vector3(0.13, 0.1, 0.12), BK.f("ff7a2a" if i % 2 else "ffb03a", true), Vector3(0.3, w, 0.2))
		for i in 6:
			var w := TAU * (i + 0.3) / 6.0
			var d := Vector3(cos(w), 0, sin(w))
			var p := [d * 0.62 + Vector3(0, 0.12, 0), d * 0.3 + Vector3(0, 0.46, 0), d * 0.1 + Vector3(0, 0.7 + 0.05 * (i % 3), 0)]
			b.rohr(p, [0.115, 0.1, 0.075], 6, [BK.f(RINDE), BK.f("241c1a")])   # oben verkohlt
			b.rohr([p[0] - (p[1] - p[0]).normalized() * 0.012, p[0]], [0.09, 0.09], 6, BK.f(HOLZ))
		netz.herd = b.mesh("Feuerstelle", stoff())
	return netz.herd


## Halb abgeflachter Stamm auf zwei Klötzen, liegt entlang X, Sitzfläche auf 0,55 m
static func sitzstamm() -> ArrayMesh:
	if not netz.has("sitz"):
		var b := BK.new(23)
		var ringe := []
		for x in [-1.0, -0.94, -0.35, 0.3, 0.94, 1.0]:
			var r := 0.3 if absf(x) == 1.0 else 0.33 + 0.015 * sin(x * 9.0)
			ringe.append(BK.ring(Vector3(x, 0.33, 0), r, 10, Vector3.RIGHT, 1.0, PI / 10.0).map(func(p: Vector3): return Vector3(p.x, minf(p.y, 0.55), p.z)))
		b.loft(ringe, [BK.f(HOLZ), BK.f("6e472a"), BK.f(RINDE), BK.f("6e472a"), BK.f(HOLZ)])
		b.viereck(Vector3(-0.96, 0.556, -0.19), Vector3(0.96, 0.556, -0.19), Vector3(0.96, 0.556, 0.19), Vector3(-0.96, 0.556, 0.19), BK.f(HOLZ), Vector3(0, 0, 0))
		for z in [-0.09, 0.05]:   # Maserung
			b.viereck(Vector3(-0.8, 0.559, z), Vector3(0.7, 0.559, z), Vector3(0.7, 0.559, z + 0.025), Vector3(-0.8, 0.559, z + 0.025), BK.f("b98648"), Vector3(0, 0, 0))
		for s in [-1.0, 1.0]:   # Jahresringe an den Enden
			for e in [[0.2, "b98648"], [0.13, HOLZ], [0.06, "b98648"]]:
				b.rohr([Vector3(s * 0.99, 0.3, 0), Vector3(s * (1.015 - 0.04 * e[0]), 0.3, 0)], [e[0], e[0]], 8, BK.f(e[1]))
			b.kiste(Vector3(s * 0.62, 0.07, 0), Vector3(0.24, 0.16, 0.74), BK.f("4a301e"), Vector3.ZERO, 0.85)
		b.kiste(Vector3(0.35, 0.5, 0.31), Vector3(0.12, 0.12, 0.2), BK.f(RINDE), Vector3(0.7, 0, 0))   # ein Aststumpf
		netz.sitz = b.mesh("Sitzstamm", stoff())
	return netz.sitz
