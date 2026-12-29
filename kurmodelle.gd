extends RefCounted
## Runde 219: alles, was in Bad Schnarch steht (kurbad.gd), aus baukasten.gd gebaut. So kommt keine Modell-Datei dazu.
## netz(Name) gibt das fertige Netz (einmal gebaut, dann gemerkt). Vorne = -Z. tier() stellt ein Tier aus Einzelteilen hin.

const B := preload("res://baukasten.gd")
const HOLZ := "8a5a38"
const HELL := "c99a5b"
const DUNKEL := "4a2f1e"
const ROT := "e0473c"
const GELB := "f4b63a"
const TUERKIS := "35b7c4"
const ROSA := "f2799f"
const CREME := "fbf6ea"
const GOLD := "e8b23a"
const TUCH := ["e0473c", "3f8fd6", "5fb04a", "b06ad6", "f4b63a", "f08a3c", "35b7c4", "f2799f"]   # Handtuch-Farben: Plätze 0 bis 7
static var _da := {}

## Teile: [Name, Ort]. arme/beine zuerst links, dann rechts (rechts ist gespiegelt)
const TIERE := {
	"hippo": {"kopf": Vector3(0, 1.35, -0.55), "arm": Vector3(0.95, 1.05, -0.2), "bein": Vector3(0.45, 0.5, 0)},
	"flamingo": {"kopf": Vector3(0, 1.42, -0.26), "arm": Vector3(0.25, 1.36, 0.02), "bein": Vector3(0.11, 1.08, 0.05)},
	"eule": {"kopf": Vector3(0, 1.12, 0), "arm": Vector3(0.5, 0.95, 0), "bein": Vector3(0.18, 0.12, 0)},
	"faultier": {"kopf": Vector3(0, 0.95, -0.12), "arm": Vector3(0.36, 0.82, 0), "bein": Vector3(0.2, 0.3, 0)},
	"frosch": {"kopf": Vector3(0, 0.62, -0.1), "arm": Vector3(0.36, 0.55, -0.05), "bein": Vector3(0.24, 0.2, 0)},
}


static func netz(nm: String) -> ArrayMesh:
	if not _da.has(nm):
		var b := B.new(hash(nm) % 9999)
		_bau(b, nm)
		_da[nm] = b.mesh(nm)
	return _da[nm]


## Ein Tier zum Bewegen: {n, k, kopf, arm_l, arm_r, bein_l, bein_r} wie bei figuren.gd. ort: das Tal (stueck)
static func tier(ort: Node, eltern: Node3D, art: String, pos := Vector3.ZERO, ry := 0.0, gr := 1.0) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	n.scale = Vector3.ONE * gr
	eltern.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	var t: Dictionary = TIERE[art]
	var f := {"art": art, "n": n, "k": k, "rumpf": ort.stueck("k_%s_rumpf" % art, Vector3.ZERO, k), "kopf": ort.stueck("k_%s_kopf" % art, t.kopf, k)}
	for g in ["arm", "bein"]:
		for s in [["_l", -1.0], ["_r", 1.0]]:
			var m: MeshInstance3D = ort.stueck("k_%s_%s" % [art, g], t[g] * Vector3(s[1], 1, 1), k)
			m.scale.x = s[1]
			f[g + s[0]] = m
	return f


static func _bau(b: B, nm: String) -> void:
	var f := func(c: String) -> Color: return B.f(c)
	var holz: Color = f.call(HOLZ)
	var hell: Color = f.call(HELL)
	var creme: Color = f.call(CREME)
	var schwarz: Color = f.call("20242c")
	var teile := nm.split("_")
	if TIERE.has(teile[1]) and teile.size() > 2:
		_tier(b, teile[1], teile[2])
		return
	match teile[1]:
		"koffer":   # so hoch wie ein Haus. Hinten liegt schon das Meer
			var le: Color = f.call("a5552f")
			b.kiste(Vector3(0, 2.7, 1.5), Vector3(4.4, 5.4, 0.3), le)
			for x in [-2.05, 2.05]:
				b.kiste(Vector3(x, 2.7, 0.2), Vector3(0.3, 5.4, 2.6), le)
			for y in [0.14, 5.26]:
				b.kiste(Vector3(0, y, 0.2), Vector3(4.4, 0.28, 2.6), le)
			b.kiste(Vector3(0, 3.9, 1.32), Vector3(3.7, 2.4, 0.04), B.f("8fdcf5", true))
			b.kiste(Vector3(0, 2.05, 1.3), Vector3(3.7, 1.3, 0.05), B.f("35b7c4", true))
			b.kiste(Vector3(0, 0.85, 1.28), Vector3(3.7, 1.2, 0.06), B.f("ffe3a3", true))
			b.kugel(Vector3(0.9, 4.2, 1.26), 0.5, B.f("fff3b0", true), 10, 5, Vector3(1, 1, 0.2))
			_palme(b, Transform3D(Basis().scaled(Vector3.ONE * 0.62), Vector3(-1.1, 0.3, 0.9)))
			for x in [-2.2, 2.2]:
				for y in [0.1, 5.3]:
					b.kiste(Vector3(x, y, -0.95), Vector3(0.55, 0.55, 0.5), f.call(GOLD))
			b.rohr([Vector3(-0.8, 5.4, 0.3), Vector3(-0.6, 5.95, 0.3), Vector3(0.6, 5.95, 0.3), Vector3(0.8, 5.4, 0.3)], [0.14, 0.14, 0.14, 0.14], 6, f.call(DUNKEL))
			for x in [-1.2, 1.2]:
				b.kiste(Vector3(x, 5.42, 0.2), Vector3(0.36, 0.08, 2.64), f.call(DUNKEL))
			b.kugel(Vector3(1.5, 0.3, -0.6), 0.4, f.call("ffe3a3"), 7, 4, Vector3(2.2, 0.5, 1.6))   # Sand rieselt heraus
			b.kugel(Vector3(0, 0.0, -1.5), 0.6, f.call("ffe3a3"), 8, 4, Vector3(3.0, 0.24, 1.2))
		"deckel":   # Angel links im Ursprung, voller Aufkleber
			b.kiste(Vector3(2.1, 2.7, 0), Vector3(4.3, 5.4, 0.5), f.call("b8623a"))
			for x in [0.1, 4.15]:
				for y in [0.2, 5.2]:
					b.kiste(Vector3(x, y, 0), Vector3(0.5, 0.5, 0.6), f.call(GOLD))
			var kl := [[1.0, 1.1, TUERKIS, 0.2], [3.2, 1.0, ROSA, -0.15], [0.9, 3.9, GELB, -0.2], [3.3, 4.3, "5fb04a", 0.1]]
			for q in kl:
				for s in [-1.0, 1.0]:
					b.kiste(Vector3(q[0], q[1], 0.26 * s), Vector3(1.0, 0.7, 0.04), f.call(q[2]), Vector3(0, 0, q[3]))
					b.kiste(Vector3(q[0], q[1], 0.285 * s), Vector3(0.7, 0.14, 0.02), creme, Vector3(0, 0, q[3]))
			for s in [-1.0, 1.0]:
				b.kiste(Vector3(2.1, 2.7, 0.27 * s), Vector3(2.7, 1.3, 0.05), creme)
		"palme":
			_palme(b, Transform3D())
		"busch":
			for q in [[0, 0, 0.62], [0.55, 0.2, 0.45], [-0.5, 0.1, 0.5]]:
				b.kugel(Vector3(q[0], q[2] * 0.7, q[1]), q[2], f.call("4f9a4a"), 8, 5)
			for k in 9:
				var w := k * 2.4
				b.kugel(Vector3(cos(w) * 0.75, 0.5 + 0.3 * sin(k * 1.9), sin(w) * 0.6), 0.12, f.call([ROSA, GELB, CREME][k % 3]), 6, 4)
		"lampe":
			b.rohr([Vector3.ZERO, Vector3(0, 0.1, 0), Vector3(0, 2.3, 0)], [0.2, 0.08, 0.06], 7, creme)
			b.kugel(Vector3(0, 2.5, 0), 0.26, B.f("ffe39a", true), 8, 5)
		"schild":
			for x in [-0.85, 0.85]:
				b.rohr([Vector3(x, 0, 0), Vector3(x, 2.0, 0)], [0.08, 0.07], 6, creme)
			b.kiste(Vector3(0, 1.55, -0.06), Vector3(2.4, 1.2, 0.1), f.call("f6e2b8"))
			b.kiste(Vector3(0, 2.22, -0.06), Vector3(2.55, 0.18, 0.2), f.call(TUERKIS))
		"fliesen":   # der Platz: helle und bunte Platten
			for i in range(-13, 14):
				for j in range(-13, 14):
					if Vector2(i, j).length() > 13.2:
						continue
					var bunt := (i + j * 3) % 7 == 0
					b.viereck(Vector3(i * 2 - 0.96, 0, j * 2 - 0.96), Vector3(i * 2 + 0.96, 0, j * 2 - 0.96), Vector3(i * 2 + 0.96, 0, j * 2 + 0.96), Vector3(i * 2 - 0.96, 0, j * 2 + 0.96), f.call("d9885c" if bunt else ["f0dcb0", "ecd4a2"][absi(i + j) % 2]), Vector3(i * 2, -9, j * 2))
		# ---------------------------------------------------- Whirlpool
		"wanne":
			for i in 22:
				var w := i * TAU / 22.0
				b.kiste(Vector3(cos(w) * 2.55, 0.48, sin(w) * 2.55), Vector3(0.24, 0.96, 0.74), f.call([HOLZ, "93623e", "7d5030"][i % 3]), Vector3(0, -w, 0))
			for y in [0.24, 0.76]:
				b.loft([B.ring(Vector3(0, y - 0.05, 0), 2.7, 22), B.ring(Vector3(0, y + 0.05, 0), 2.7, 22)], f.call("8f979c"), false, false)
			b.loft([B.ring(Vector3(0, 0.96, 0), 2.72, 22), B.ring(Vector3(0, 1.02, 0), 2.72, 22), B.ring(Vector3(0, 1.02, 0), 2.38, 22), B.ring(Vector3(0, 0.7, 0), 2.38, 22)], hell, false, false)
			for k in 2:
				b.kiste(Vector3(0, 0.16 + 0.3 * k, -3.35 + 0.42 * k), Vector3(1.7, 0.32 + 0.3 * k, 0.44), hell)
		"badewasser":
			b.loft([B.ring(Vector3(0, 0.0, 0), 2.4, 18), B.ring(Vector3(0, 0.02, 0), 2.38, 18)], f.call("6fd3e6"))
			for k in 12:
				var w := k * 2.4
				b.kugel(Vector3(cos(w), 0, sin(w)) * (0.7 + 0.13 * k), 0.16 + 0.05 * (k % 3), f.call("f4fdff"), 6, 4, Vector3(1.5, 0.7, 1.5))
		"haube":   # Duschhaube
			b.kugel(Vector3(0, 0.3, 0.05), 0.5, f.call(ROSA), 10, 6, Vector3(1, 0.7, 1))
			for k in 9:
				var w := k * 2.4
				b.kugel(Vector3(cos(w) * 0.4, 0.42 + 0.06 * (k % 3), 0.05 + sin(w) * 0.4), 0.07, creme, 5, 3)
		"sonnenbrille":
			for x in [-1.0, 1.0]:
				b.kiste(Vector3(0.21 * x, 0, 0), Vector3(0.34, 0.24, 0.06), schwarz, Vector3(0, 0, 0.12 * x))
			b.kiste(Vector3.ZERO, Vector3(0.2, 0.06, 0.05), f.call(ROT))
		"zeitung":
			for x in [-1.0, 1.0]:
				b.kiste(Vector3(0.26 * x, 0, 0), Vector3(0.52, 0.72, 0.02), f.call("efe9d8"), Vector3(0, 0.25 * x, 0))
				for k in 5:
					b.kiste(Vector3(0.26 * x, 0.24 - 0.12 * k, -0.02), Vector3(0.38, 0.03, 0.02), f.call("77726a"), Vector3(0, 0.25 * x, 0))
		"ente":
			b.kugel(Vector3(0, 0.12, 0), 0.17, f.call("ffd23c"), 8, 5, Vector3(1, 0.8, 1.25))
			b.kugel(Vector3(0, 0.33, -0.1), 0.115, f.call("ffd23c"), 8, 5)
			b.kiste(Vector3(0, 0.31, -0.23), Vector3(0.1, 0.04, 0.1), f.call("f0702c"))
			for x in [-1.0, 1.0]:
				b.kugel(Vector3(0.05 * x, 0.37, -0.19), 0.02, schwarz, 5, 3)
		"kiste":   # Kleiderkiste, offen
			b.kiste(Vector3(0, 0.4, 0), Vector3(1.5, 0.8, 1.0), f.call(TUERKIS))
			b.kiste(Vector3(0, 0.83, 0), Vector3(1.36, 0.04, 0.86), f.call("1d5a66"))
			for x in [-0.78, 0.78]:
				b.kiste(Vector3(x, 0.45, 0), Vector3(0.1, 0.95, 1.06), hell)
			b.kiste(Vector3(0, 1.25, 0.56), Vector3(1.6, 0.9, 0.12), f.call(TUERKIS), Vector3(0.2, 0, 0))
			for k in 4:
				b.kugel(Vector3(-0.45 + 0.3 * k, 0.86, 0.1 * (k % 2)), 0.2, f.call([ROT, CREME, GELB, ROSA][k]), 6, 4, Vector3(1, 0.6, 1))
		"spiegel":
			b.kiste(Vector3(0, 1.25, 0), Vector3(1.3, 2.3, 0.12), hell)
			b.kiste(Vector3(0, 1.25, -0.07), Vector3(1.1, 2.05, 0.03), f.call("cfeef6"))
			b.kiste(Vector3(-0.2, 1.4, -0.09), Vector3(0.1, 1.2, 0.01), creme, Vector3(0, 0, 0.5))
			for x in [-0.5, 0.5]:
				b.kiste(Vector3(x, 0.1, 0.1), Vector3(0.12, 0.2, 0.8), holz)
		"an0", "an1", "an2":
			_sachen(b, teile[1].right(1).to_int(), teile[2].to_int())
		# ---------------------------------------------------- Pool
		"becken":   # 14 x 8, der Rand ist 0.5 hoch
			for z in [-4.2, 4.2]:
				b.kiste(Vector3(0, 0.25, z), Vector3(14.8, 0.5, 0.4), creme)
				for k in 15:
					b.kiste(Vector3(-7.0 + k, 0.4, z - 0.21 * signf(z) * -1.0), Vector3(0.5, 0.12, 0.02), f.call(TUERKIS))
			for x in [-7.2, 7.2]:
				b.kiste(Vector3(x, 0.25, 0), Vector3(0.4, 0.5, 8.0), creme)
		"wasser":
			for i in 14:
				for j in 8:
					var c: String = ["48c3d6", "54ccdc", "40b8cf"][(i * 5 + j * 3) % 3]
					b.viereck(Vector3(i - 7, 0, j - 4), Vector3(i - 6, 0, j - 4), Vector3(i - 6, 0, j - 3), Vector3(i - 7, 0, j - 3), f.call(c), Vector3(i - 6.5, -9, j - 3.5))
		"turm":   # Sprungturm, das Brett zeigt nach -Z
			for x in [-0.75, 0.75]:
				for z in [-0.4, 1.4]:
					b.rohr([Vector3(x, 0, z), Vector3(x, 2.6, z)], [0.1, 0.09], 6, creme)
			b.kiste(Vector3(0, 2.6, 0.5), Vector3(1.9, 0.16, 2.4), hell)
			for k in 8:
				b.kiste(Vector3(0, 0.3 + 0.3 * k, 1.75), Vector3(1.0, 0.07, 0.12), hell)
			for x in [-0.5, 0.5]:
				b.rohr([Vector3(x, 0, 1.85), Vector3(x, 3.5, 1.7)], [0.06, 0.06], 5, f.call("9aa6ad"))
		"brett":   # Ursprung hinten
			b.kiste(Vector3(0, 0, -1.6), Vector3(0.8, 0.1, 3.6), f.call(TUERKIS))
			b.kiste(Vector3(0, 0.06, -3.2), Vector3(0.8, 0.02, 0.4), f.call(ROT))
		"jurytisch":
			b.kiste(Vector3(0, 0.72, 0), Vector3(4.6, 0.12, 0.8), hell)
			b.kiste(Vector3(0, 0.36, -0.36), Vector3(4.5, 0.66, 0.06), f.call(ROT))
			for k in 7:
				b.kiste(Vector3(-2.0 + 0.66 * k, 0.36, -0.4), Vector3(0.3, 0.66, 0.02), creme)
			for x in [-2.1, 2.1]:
				b.kiste(Vector3(x, 0.35, 0.3), Vector3(0.12, 0.7, 0.12), holz)
			for k in 3:   # Hocker
				b.rohr([Vector3(-1.5 + 1.5 * k, 0, 0.95), Vector3(-1.5 + 1.5 * k, 0.55, 0.95)], [0.3, 0.32], 8, holz)
		"kelle":   # Schild mit Punkten
			b.rohr([Vector3.ZERO, Vector3(0, 0.75, 0)], [0.04, 0.04], 5, holz)
			b.kiste(Vector3(0, 1.05, 0), Vector3(0.72, 0.66, 0.05), creme)
		"liege":
			for x in [-0.38, 0.38]:
				b.kiste(Vector3(x, 0.32, 0), Vector3(0.08, 0.1, 2.0), creme)
				for z in [-0.85, 0.75]:
					b.kiste(Vector3(x, 0.15, z), Vector3(0.09, 0.3, 0.09), creme)
			for k in 6:
				b.kiste(Vector3(0, 0.4, -0.88 + 0.24 * k), Vector3(0.72, 0.1, 0.23), f.call([CREME, "f0b34a"][k % 2]))
			b.kiste(Vector3(0, 0.62, 0.78), Vector3(0.72, 0.1, 0.75), f.call("f0b34a"), Vector3(-0.75, 0, 0))
		"tuch":
			var c: Color = f.call(TUCH[teile[2].to_int()])
			b.kiste(Vector3(0, 0.475, -0.3), Vector3(0.82, 0.05, 1.3), c)
			b.kiste(Vector3(0, 0.66, 0.74), Vector3(0.82, 0.05, 0.85), c, Vector3(-0.75, 0, 0))
			b.kiste(Vector3(0, 0.505, -0.5), Vector3(0.83, 0.01, 0.16), creme)
			b.kiste(Vector3(0, 0.34, -0.96), Vector3(0.82, 0.3, 0.04), c)
		"schirm":
			b.rohr([Vector3(0, 0, 0), Vector3(0, 2.7, 0)], [0.06, 0.05], 6, creme)
			var r1 := B.ring(Vector3(0, 2.25, 0), 1.5, 12)
			for i in 12:
				var j := (i + 1) % 12
				var c: Color = f.call([ROT, CREME][i % 2])
				b.tri(Vector3(0, 2.75, 0), r1[i], r1[j], c, Vector3(0, 0, 0))
				b.tri(Vector3(0, 2.7, 0), r1[i], r1[j], B.hell(c, 0.7), Vector3(0, 9, 0))
			b.kugel(Vector3(0, 2.8, 0), 0.09, f.call(GOLD), 6, 4)
		# ---------------------------------------------------- Rennbahn der Faultiere
		"bahn":   # 13 m nach +X, drei Bahnen
			b.kiste(Vector3(0, 0.05, 0), Vector3(15.4, 0.1, 5.2), f.call("d2653f"))
			for z in [-2.5, -0.83, 0.83, 2.5]:
				b.kiste(Vector3(0, 0.11, z), Vector3(15.4, 0.03, 0.09), creme)
			for k in 14:
				b.kiste(Vector3(-6.5 + k, 0.11, 2.66), Vector3(0.05, 0.03, 0.24), creme)
			for k in 12:
				b.kiste(Vector3(6.5 + 0.2 * (k % 2), 0.115, -2.4 + 0.42 * k), Vector3(0.2, 0.03, 0.42), schwarz)
				b.kiste(Vector3(6.7 - 0.2 * (k % 2), 0.115, -2.4 + 0.42 * k), Vector3(0.2, 0.03, 0.42), creme)
			for x in [-6.6, 6.8]:
				for z in [-2.9, 2.9]:
					b.rohr([Vector3(x, 0, z), Vector3(x, 3.0, z)], [0.12, 0.1], 7, creme)
				b.kiste(Vector3(x, 3.0, 0), Vector3(0.16, 0.8, 6.2), f.call(TUERKIS if x < 0.0 else ROT))
		"nummer":   # Startnummer für den Rücken
			b.kiste(Vector3.ZERO, Vector3(0.5, 0.03, 0.42), creme)
		"tribuene":
			for k in 3:
				b.kiste(Vector3(0, 0.25 + 0.4 * k, 0.5 + 0.8 * k), Vector3(7.0, 0.5 + 0.8 * k, 0.8), f.call([HELL, "b98a4e", "a87a42"][k]))
		"mikro":
			b.rohr([Vector3.ZERO, Vector3(0, 0.55, -0.1)], [0.03, 0.03], 5, schwarz)
			b.kugel(Vector3(0, 0.62, -0.11), 0.1, f.call("9aa6ad"), 7, 4)
		"pokal":
			b.rohr([Vector3.ZERO, Vector3(0, 0.1, 0), Vector3(0, 0.3, 0), Vector3(0, 0.42, 0), Vector3(0, 0.85, 0)], [0.22, 0.2, 0.06, 0.16, 0.3], 9, f.call(GOLD))
			for x in [-1.0, 1.0]:
				b.rohr([Vector3(0.26 * x, 0.75, 0), Vector3(0.46 * x, 0.66, 0), Vector3(0.2 * x, 0.45, 0)], [0.035, 0.035, 0.035], 5, f.call(GOLD))
		# ---------------------------------------------------- Eule
		"pult":
			b.kiste(Vector3(0, 0.55, 0), Vector3(0.9, 1.1, 0.6), holz, Vector3.ZERO, 0.85)
			b.kiste(Vector3(0, 1.16, 0), Vector3(1.2, 0.1, 0.8), hell, Vector3(0.25, 0, 0))
			b.kiste(Vector3(0, 0.6, -0.31), Vector3(0.45, 0.45, 0.04), f.call(GOLD))
		"podest":
			b.rohr([Vector3(0, 0, 0), Vector3(0, 0.35, 0)], [2.1, 2.0], 14, f.call("b98a4e"))
			b.rohr([Vector3(0, 0.35, 0), Vector3(0, 0.62, 0)], [1.5, 1.45], 14, hell)
		"buch":
			for x in [-1.0, 1.0]:
				b.kiste(Vector3(0.3 * x, 0.05, 0), Vector3(0.6, 0.1, 0.62), creme, Vector3(0, 0, 0.12 * x))
			b.kiste(Vector3(0, -0.01, 0), Vector3(1.26, 0.05, 0.7), f.call(ROT))
		"wandtafel":
			for x in [-1.5, 1.5]:
				b.rohr([Vector3(x, 0, 0), Vector3(x, 3.1, 0)], [0.1, 0.08], 6, holz)
			b.kiste(Vector3(0, 2.0, 0), Vector3(3.5, 2.0, 0.12), hell)
			b.kiste(Vector3(0, 2.0, -0.07), Vector3(3.25, 1.75, 0.03), f.call("2c5244"))
		"bank":
			b.kiste(Vector3(0, 0.46, 0), Vector3(3.0, 0.1, 0.5), hell)
			for x in [-1.25, 1.25]:
				b.kiste(Vector3(x, 0.22, 0), Vector3(0.14, 0.44, 0.44), holz)
		"ohren":   # Ohrenschützer
			b.rohr([Vector3(-0.3, 0.0, 0), Vector3(-0.2, 0.3, 0), Vector3(0.2, 0.3, 0), Vector3(0.3, 0.0, 0)], [0.035, 0.035, 0.035, 0.035], 5, schwarz)
			for x in [-0.32, 0.32]:
				b.kugel(Vector3(x, 0.0, 0), 0.15, f.call(ROT), 8, 5, Vector3(0.6, 1, 1))
		# ---------------------------------------------------- Turnstunde
		"matte":
			b.kiste(Vector3(0, 0.05, 0), Vector3(1.5, 0.1, 1.5), f.call(TUCH[teile[2].to_int()]))
			b.kiste(Vector3(0, 0.105, 0), Vector3(1.1, 0.01, 1.1), f.call(CREME))
		"rekorder":   # Kassettenrekorder
			b.kiste(Vector3(0, 0.35, 0), Vector3(1.1, 0.6, 0.35), f.call(ROSA))
			for x in [-0.3, 0.3]:
				b.loft([B.ring(Vector3(x, 0.32, -0.17), 0.19, 10, Vector3.FORWARD), B.ring(Vector3(x, 0.32, -0.21), 0.17, 10, Vector3.FORWARD)], schwarz)
			b.rohr([Vector3(-0.45, 0.65, 0), Vector3(-0.4, 0.85, 0), Vector3(0.4, 0.85, 0), Vector3(0.45, 0.65, 0)], [0.035, 0.035, 0.035, 0.035], 5, creme)
		# ---------------------------------------------------- Baumhaus
		"baumhaus":
			_baumhaus(b)
		"bett":
			b.kiste(Vector3(0, 0.25, 0), Vector3(1.4, 0.3, 2.3), holz)
			b.kiste(Vector3(0, 0.45, 0.05), Vector3(1.3, 0.16, 2.1), creme)
			b.kiste(Vector3(0, 0.5, -0.35), Vector3(1.36, 0.16, 1.4), f.call(TUCH[teile[2].to_int()]))
			b.kiste(Vector3(0, 0.7, 1.12), Vector3(1.4, 0.95, 0.12), hell)
			b.kiste(Vector3(0, 0.6, 0.78), Vector3(0.9, 0.18, 0.5), creme)
		"kissen":   # Zipfel oben, in der Hand
			b.kugel(Vector3(0, -0.38, 0), 0.36, f.call(TUCH[teile[2].to_int()]), 8, 5, Vector3(1.0, 1.25, 0.5))
			b.kiste(Vector3(0, -0.38, 0), Vector3(0.16, 0.95, 0.08), creme)
		"federn":   # klebt am Körper
			for k in 14:
				var w := k * 2.4
				b.kiste(Vector3(cos(w) * 0.34, -0.4 + 0.075 * k, sin(w) * 0.27), Vector3(0.09, 0.26, 0.035), creme, Vector3(0.4 * sin(k * 1.7), -w, 0.5 * cos(k * 2.3)))
		"feder":
			b.kiste(Vector3.ZERO, Vector3(0.09, 0.3, 0.02), creme)
			b.kiste(Vector3(0, -0.02, 0), Vector3(0.02, 0.36, 0.025), f.call("d8cdb4"))
		"huhn":   # Kamm, Schnabel und Kehllappen für den Kopf
			for k in 4:
				b.kugel(Vector3(0, 0.44 + 0.05 * sin(k * 1.3), -0.2 + 0.13 * k), 0.12, f.call(ROT), 6, 4, Vector3(0.5, 1.2, 1))
			b.loft([B.ring(Vector3(0, 0.02, -0.3), 0.13, 5, Vector3.FORWARD), B.ring(Vector3(0, -0.02, -0.62), 0.01, 5, Vector3.FORWARD)], f.call(GELB))
			b.kugel(Vector3(0, -0.16, -0.36), 0.09, f.call(ROT), 6, 4, Vector3(0.8, 1.4, 0.8))
		"huhnpo":   # Schwanzfedern
			for k in 5:
				b.kiste(Vector3(0.09 * (k - 2), 0.16 - 0.02 * absi(k - 2), 0.18), Vector3(0.1, 0.6, 0.04), creme, Vector3(0.7, 0, -0.22 * (k - 2)))
		"muetze":   # Schlafmütze
			b.loft([B.ring(Vector3(0, 0.12, 0), 0.32, 9), B.ring(Vector3(0, 0.2, 0), 0.33, 9)], creme)
			b.rohr([Vector3(0, 0.2, 0), Vector3(0.02, 0.45, 0.05), Vector3(0.2, 0.62, 0.15), Vector3(0.42, 0.5, 0.2)], [0.29, 0.2, 0.12, 0.04], 8, f.call(TUCH[teile[2].to_int()]))
			b.kugel(Vector3(0.44, 0.44, 0.2), 0.09, creme, 6, 4)
		"tablett":
			b.rohr([Vector3.ZERO, Vector3(0, 0.03, 0)], [0.36, 0.38], 10, f.call("c9d2d6"))
			for q in [[-0.14, 0.0, ROT], [0.14, 0.05, GELB]]:
				b.rohr([Vector3(q[0], 0.03, q[1]), Vector3(q[0], 0.1, q[1]), Vector3(q[0], 0.34, q[1])], [0.05, 0.03, 0.09], 7, f.call(q[2]))
				b.kiste(Vector3(q[0] + 0.05, 0.42, q[1]), Vector3(0.02, 0.24, 0.02), creme, Vector3(0, 0, -0.3))
		_:
			push_error("kurmodelle: %s gibt es nicht" % nm)


static func _palme(b: B, x: Transform3D) -> void:
	var p := B.new(4)
	var pf := []
	for k in 6:
		pf.append(Vector3(0.12 * k * k * 0.35, k * 0.85, 0))
	for k in 5:
		p.rohr([pf[k], pf[k + 1]], [0.24 - 0.02 * k, 0.27 - 0.02 * k], 7, B.f(["a5764a", "94683f"][k % 2]))
	var o: Vector3 = pf[5]
	for k in 9:
		var w := k * TAU / 9.0
		var ri := Vector3(cos(w), 0, sin(w))
		var q := Vector3(-sin(w), 0, cos(w))
		var a := o
		for s in 3:
			var e: Vector3 = o + ri * (0.9 * (s + 1)) + Vector3(0, [0.42, 0.28, -0.4][s] + 0.12 * (k % 2), 0)
			var br0: float = [0.12, 0.42, 0.34][s]
			var br1: float = [0.42, 0.34, 0.02][s]
			var c := B.f(["4fae52", "429a49"][k % 2])
			for u in [-1.0, 1.0]:   # links und rechts der Rippe, leicht geknickt, von oben und unten zu sehen
				for h in [-9.0, 9.0]:
					p.viereck(a, e, e + q * br1 * u - Vector3(0, 0.14, 0), a + q * br0 * u - Vector3(0, 0.12, 0), c if h < 0.0 else B.hell(c, 0.7), a + Vector3(0, h, 0))
			a = e
	for k in 3:
		p.kugel(o + Vector3(cos(k * 2.1) * 0.25, -0.18, sin(k * 2.1) * 0.25), 0.2, B.f("6b4526"), 7, 4)
	b.dazu(p, x)


## Hütte offen nach vorne (-Z), Boden 11 x 8.4 auf 3.2 Meter Höhe, Rampe rechts herunter nach vorne
static func _baumhaus(b: B) -> void:
	var holz := B.f(HOLZ)
	var hell := B.f(HELL)
	b.rohr([Vector3(0, -0.2, 0.6), Vector3(0, 1.2, 0.6), Vector3(0.2, 3.1, 0.8)], [1.7, 1.15, 1.3], 9, B.f("7a5233"))
	for k in 5:
		var w := k * TAU / 5.0
		b.rohr([Vector3(cos(w) * 0.8, 0.5, 0.6 + sin(w) * 0.8), Vector3(cos(w) * 2.3, -0.1, 0.6 + sin(w) * 2.3)], [0.5, 0.2], 6, B.f("6e4a2d"))
	for x in [-4.6, 4.6]:   # Stützen
		for z in [-3.4, 3.4]:
			b.rohr([Vector3(x, 0, z), Vector3(x, 3.1, z)], [0.2, 0.17], 7, holz)
	for k in 14:
		b.kiste(Vector3(0, 3.1, -3.9 + 0.6 * k), Vector3(11.0, 0.2, 0.57), B.f([HELL, "bf8f52", "d1a467"][k % 3]))
	b.kiste(Vector3(0, 2.92, 0), Vector3(10.6, 0.18, 0.3), holz)
	for z in [-4.05, 4.05]:   # Geländer, vorne rechts ist der Eingang
		for y in [3.65, 4.1]:
			b.kiste(Vector3(-0.9 if z < 0.0 else 0.0, y, z), Vector3(9.2 if z < 0.0 else 11.0, 0.1, 0.1), holz)
		for k in 9:
			if z > 0.0 or k < 8:
				b.kiste(Vector3(-5.4 + k * 1.3, 3.65, z), Vector3(0.12, 1.0, 0.12), holz)
	for x in [-5.45, 5.45]:
		for y in [3.65, 4.1]:
			b.kiste(Vector3(x, y, 0), Vector3(0.1, 0.1, 8.2), holz)
		for k in 6:
			b.kiste(Vector3(x, 3.65, -4.0 + k * 1.6), Vector3(0.12, 1.0, 0.12), holz)
	for x in [-5.2, 5.2]:   # Dach nur über der hinteren Hälfte
		b.rohr([Vector3(x, 3.2, 3.8), Vector3(x, 6.0, 3.8)], [0.14, 0.12], 6, holz)
		b.rohr([Vector3(x, 3.2, 0.4), Vector3(x, 7.0, 0.4)], [0.14, 0.12], 6, holz)
	for k in 12:
		b.kiste(Vector3(-5.5 + k, 6.55, 2.1), Vector3(0.96, 0.14, 4.6), B.f([ROT, "c93d33"][k % 2]), Vector3(0.28, 0, 0))
	b.kiste(Vector3(0, 7.05, 0.35), Vector3(11.0, 0.2, 0.2), holz)
	for k in 9:   # die Rampe mit Trittleisten
		var u := k / 8.0
		b.kiste(Vector3(4.75, lerpf(0.1, 3.12, u), lerpf(-9.8, -4.3, u)), Vector3(1.6, 0.1, 0.4), hell, Vector3(-0.5, 0, 0))
	for x in [-0.8, 0.8]:
		b.rohr([Vector3(4.75 + x, 0.0, -10.0), Vector3(4.75 + x, 3.1, -4.1)], [0.1, 0.1], 5, holz)
	b.kugel(Vector3(-2.6, 7.7, 2.4), 1.9, B.f("4f9a4a"), 9, 5, Vector3(1.2, 0.8, 1))   # Laub
	b.kugel(Vector3(1.6, 8.4, 2.2), 2.4, B.f("5aa851"), 9, 5, Vector3(1.2, 0.8, 1))
	b.kugel(Vector3(4.4, 7.6, 2.8), 1.6, B.f("468d43"), 9, 5, Vector3(1.2, 0.8, 1))


## Badesachen: was = 0 Kopf, 1 Bauch, 2 Fuß (ein Fuß); i ab 1
static func _sachen(b: B, was: int, i: int) -> void:
	var creme := B.f(CREME)
	var schwarz := B.f("20242c")
	match was * 10 + i:
		1:   # Badekappe mit Blumen
			b.kugel(Vector3(0, 0.12, 0), 0.36, B.f(TUERKIS), 10, 6, Vector3(1, 0.85, 1.05))
			for k in 7:
				b.kugel(Vector3(cos(k * 2.4) * 0.24, 0.32 + 0.05 * (k % 2), sin(k * 2.4) * 0.24), 0.08, B.f([ROSA, GELB][k % 2]), 6, 4)
		2:   # Zylinder
			b.rohr([Vector3(0, 0.22, 0), Vector3(0, 0.26, 0)], [0.48, 0.48], 12, schwarz)
			b.rohr([Vector3(0, 0.26, 0), Vector3(0, 0.78, 0)], [0.31, 0.34], 12, schwarz)
			b.rohr([Vector3(0, 0.27, 0), Vector3(0, 0.37, 0)], [0.325, 0.33], 12, B.f(ROT))
		3:   # Taucherbrille mit Schnorchel
			b.kiste(Vector3(0, 0.06, -0.31), Vector3(0.52, 0.26, 0.12), B.f(GELB))
			b.kiste(Vector3(0, 0.06, -0.375), Vector3(0.42, 0.17, 0.02), B.f("9fe4f0"))
			b.loft([B.ring(Vector3(0, 0.02, 0), 0.34, 10), B.ring(Vector3(0, 0.1, 0), 0.34, 10)], schwarz, false, false)
			b.rohr([Vector3(0.16, -0.16, -0.38), Vector3(0.38, -0.12, -0.28), Vector3(0.42, 0.3, -0.12), Vector3(0.4, 0.62, -0.05)], [0.045, 0.045, 0.045, 0.05], 6, B.f(ROT))
		4:   # riesiger Strohhut
			b.rohr([Vector3(0, 0.18, 0), Vector3(0, 0.23, 0)], [0.85, 0.82], 14, B.f("ecc874"))
			b.rohr([Vector3(0, 0.23, 0), Vector3(0, 0.55, 0)], [0.34, 0.27], 10, B.f("e3bb62"))
			b.rohr([Vector3(0, 0.24, 0), Vector3(0, 0.33, 0)], [0.35, 0.34], 10, B.f(ROSA))
		11:   # Schwimmring mit Entenkopf, Mitte = Bauch
			for k in 12:
				var w := k * TAU / 12.0
				b.kugel(Vector3(cos(w) * 0.5, 0, sin(w) * 0.44), 0.19, B.f("ffd23c"), 7, 4)
			b.rohr([Vector3(0, 0.05, -0.6), Vector3(0, 0.4, -0.72)], [0.13, 0.1], 7, B.f("ffd23c"))
			b.kugel(Vector3(0, 0.5, -0.76), 0.18, B.f("ffd23c"), 8, 5)
			b.kiste(Vector3(0, 0.46, -0.98), Vector3(0.16, 0.06, 0.16), B.f("f0702c"))
			for x in [-1.0, 1.0]:
				b.kugel(Vector3(0.1 * x, 0.57, -0.89), 0.035, schwarz, 5, 3)
		12:   # Fliege, sehr fein
			for x in [-1.0, 1.0]:
				b.kiste(Vector3(0.14 * x, 0.42, -0.32), Vector3(0.24, 0.24, 0.07), B.f(ROT), Vector3(0, 0, 0.35 * x))
			b.kugel(Vector3(0, 0.42, -0.34), 0.07, B.f("a82a22"), 6, 4)
		13:   # Rettungsweste
			for x in [-1.0, 1.0]:
				b.kiste(Vector3(0.18 * x, 0.12, -0.27), Vector3(0.3, 0.68, 0.18), B.f("f0702c"))
				b.kiste(Vector3(0.18 * x, 0.2, -0.37), Vector3(0.3, 0.09, 0.02), B.f("fff6c0"))
			b.kiste(Vector3(0, 0.12, 0.27), Vector3(0.62, 0.68, 0.16), B.f("f0702c"))
			b.kiste(Vector3(0, -0.05, -0.38), Vector3(0.16, 0.08, 0.04), schwarz)
		14:   # Blumenkette
			for k in 14:
				var w := k * TAU / 14.0
				b.kugel(Vector3(cos(w) * 0.33, 0.36 - 0.2 * maxf(0.0, -sin(w)), sin(w) * 0.31), 0.095, B.f([ROSA, GELB, CREME, "b06ad6"][k % 4]), 6, 4)
		21:   # Flosse
			b.kiste(Vector3(0, 0.05, -0.05), Vector3(0.24, 0.16, 0.36), B.f("5fb04a"))
			b.viereck(Vector3(-0.1, 0.03, -0.2), Vector3(0.1, 0.03, -0.2), Vector3(0.24, 0.02, -0.75), Vector3(-0.24, 0.02, -0.75), B.f("6cc255"), Vector3(0, -5, 0))
			b.kiste(Vector3(0, 0.02, -0.5), Vector3(0.34, 0.03, 0.5), B.f("5fb04a"))
		22:   # Gummistiefel
			b.kiste(Vector3(0, 0.07, -0.07), Vector3(0.26, 0.16, 0.46), B.f(GELB))
			b.rohr([Vector3(0, 0.1, 0.03), Vector3(0, 0.42, 0.03)], [0.15, 0.17], 8, B.f(GELB))
			b.kiste(Vector3(0, 0.0, -0.07), Vector3(0.28, 0.05, 0.48), schwarz)
		23:   # Pantoffel mit Hasenohren
			b.kugel(Vector3(0, 0.08, -0.12), 0.18, B.f(ROSA), 8, 5, Vector3(0.9, 0.75, 1.5))
			for x in [-1.0, 1.0]:
				b.kiste(Vector3(0.06 * x, 0.27, -0.16), Vector3(0.06, 0.24, 0.04), B.f(ROSA), Vector3(0.3, 0, -0.2 * x))
				b.kugel(Vector3(0.06 * x, 0.15, -0.35), 0.025, schwarz, 5, 3)
			b.kugel(Vector3(0, 0.1, -0.4), 0.035, creme, 5, 3)
		24:   # weiße Socke in Sandale
			b.kiste(Vector3(0, 0.07, -0.06), Vector3(0.2, 0.14, 0.4), creme)
			b.rohr([Vector3(0, 0.1, 0.03), Vector3(0, 0.45, 0.03)], [0.11, 0.125], 8, creme)
			for y in [0.36, 0.42]:
				b.rohr([Vector3(0, y - 0.015, 0.03), Vector3(0, y + 0.015, 0.03)], [0.128, 0.128], 8, B.f(ROT))
			b.kiste(Vector3(0, -0.01, -0.06), Vector3(0.26, 0.05, 0.46), B.f("8a5a38"))
			for z in [-0.18, 0.02]:
				b.kiste(Vector3(0, 0.1, z), Vector3(0.24, 0.12, 0.07), B.f("8a5a38"))


static func _tier(b: B, art: String, teil: String) -> void:
	var f := func(c: String) -> Color: return B.f(c)
	var schwarz: Color = f.call("20242c")
	match art + "_" + teil:
		"hippo_rumpf":
			b.kugel(Vector3(0, 0.75, 0.05), 1.0, f.call("9a86a8"), 12, 8, Vector3(1.12, 1.0, 0.95))
			b.kugel(Vector3(0, 0.62, -0.28), 0.8, f.call("d9b3bd"), 10, 6, Vector3(1.0, 1.0, 0.9))
			b.kiste(Vector3(0, 0.95, 0.02), Vector3(2.02, 0.1, 1.72), f.call(ROSA), Vector3.ZERO, 0.96)
		"hippo_kopf":
			b.kugel(Vector3(0, 0.35, 0.05), 0.62, f.call("9a86a8"), 11, 7, Vector3(1.0, 0.95, 1.0))
			b.kugel(Vector3(0, 0.1, -0.5), 0.6, f.call("ab96b6"), 11, 7, Vector3(1.12, 0.72, 0.85))
			for x in [-1.0, 1.0]:
				b.kugel(Vector3(0.26 * x, 0.36, -0.88), 0.12, f.call("9a86a8"), 7, 5)
				b.kugel(Vector3(0.26 * x, 0.38, -0.97), 0.05, f.call("4d3f58"), 6, 4)
				b.auge(Vector3(0.27 * x, 0.72, -0.42), 0.15)
				b.kugel(Vector3(0.42 * x, 0.92, 0.1), 0.15, f.call("9a86a8"), 7, 5)
				b.kiste(Vector3(0.2 * x, -0.16, -0.94), Vector3(0.13, 0.17, 0.08), f.call(CREME))
			b.kiste(Vector3(0, -0.1, -0.86), Vector3(0.9, 0.04, 0.3), f.call("6d5575"))
		"hippo_arm":
			b.rohr([Vector3.ZERO, Vector3(0.18, -0.3, -0.12), Vector3(0.12, -0.5, -0.5)], [0.28, 0.24, 0.2], 8, f.call("9a86a8"))
			for k in 3:
				b.kugel(Vector3(0.02 + 0.1 * k, -0.52, -0.66), 0.07, f.call("d9b3bd"), 5, 3)
		"hippo_bein":
			b.rohr([Vector3(0, 0.1, 0), Vector3(0, -0.5, 0)], [0.32, 0.3], 8, f.call("9a86a8"))
		"flamingo_rumpf":
			b.kugel(Vector3(0, 1.25, 0.08), 0.32, f.call(ROSA), 10, 6, Vector3(0.95, 0.85, 1.4))
			for k in 3:
				b.kiste(Vector3(0.09 * (k - 1), 1.3, 0.56), Vector3(0.13, 0.06, 0.4), f.call(["f59ab6", "e8628c"][k % 2]), Vector3(-0.25, 0.2 * (k - 1), 0))
			b.kiste(Vector3(0, 1.17, 0.05), Vector3(0.63, 0.16, 0.7), f.call(TUERKIS))   # Turnhose
		"flamingo_kopf":   # Hals und Kopf, dreht sich am Halsansatz
			b.rohr([Vector3(0, -0.12, 0.06), Vector3(0, 0.12, -0.16), Vector3(0, 0.42, -0.08), Vector3(0, 0.66, -0.02), Vector3(0, 0.86, -0.12)], [0.1, 0.09, 0.075, 0.07, 0.07], 7, f.call(ROSA))
			b.kugel(Vector3(0, 0.92, -0.18), 0.16, f.call(ROSA), 9, 6, Vector3(1, 1, 1.2))
			b.rohr([Vector3(0, 0.91, -0.32), Vector3(0, 0.87, -0.46), Vector3(0, 0.76, -0.54)], [0.075, 0.06, 0.045], 6, f.call("f7d9c0"))
			b.kugel(Vector3(0, 0.75, -0.545), 0.055, schwarz, 6, 4)
			b.loft([B.ring(Vector3(0, 0.98, -0.18), 0.172, 10), B.ring(Vector3(0, 1.04, -0.18), 0.155, 10)], f.call(CREME))   # Stirnband
			for x in [-1.0, 1.0]:
				b.auge(Vector3(0.11 * x, 0.94, -0.27), 0.055)
		"flamingo_arm":
			b.kugel(Vector3(0.05, -0.06, 0.1), 0.24, f.call("e8628c"), 8, 5, Vector3(0.35, 0.7, 1.35))
			b.kiste(Vector3(0.06, -0.12, 0.42), Vector3(0.05, 0.16, 0.24), schwarz)
		"flamingo_bein":
			b.rohr([Vector3(0, 0.05, 0), Vector3(0, -0.5, 0.03), Vector3(0, -1.02, 0)], [0.045, 0.035, 0.035], 5, f.call("f59ab6"))
			b.kugel(Vector3(0, -0.5, 0.03), 0.06, f.call("e8628c"), 6, 4)
			b.kiste(Vector3(0, -1.05, -0.07), Vector3(0.2, 0.05, 0.26), f.call("e8628c"))
		"eule_rumpf":
			b.kugel(Vector3(0, 0.65, 0), 0.62, f.call("8d6a4a"), 11, 7, Vector3(0.92, 1.05, 0.82))
			b.kugel(Vector3(0, 0.6, -0.14), 0.5, f.call("e6d3ae"), 10, 6, Vector3(0.85, 1.02, 0.85))
			for y in 3:
				for x in 3:
					b.kiste(Vector3(0.17 * (x - 1), 0.42 + 0.19 * y, -0.55 + 0.03 * absi(x - 1) + 0.02 * y), Vector3(0.09, 0.08, 0.03), f.call("b58d5e"), Vector3(0, 0, 0.785))
			for x in [-1.0, 1.0]:   # Fliege
				b.kiste(Vector3(0.12 * x, 1.04, -0.46), Vector3(0.2, 0.17, 0.06), f.call(ROT), Vector3(0, 0, 0.3 * x))
		"eule_kopf":
			b.kugel(Vector3(0, 0.3, 0), 0.5, f.call("8d6a4a"), 11, 7, Vector3(1.05, 0.88, 0.9))
			for x in [-1.0, 1.0]:
				b.loft([B.ring(Vector3(0.21 * x, 0.32, -0.36), 0.27, 10, Vector3.FORWARD), B.ring(Vector3(0.21 * x, 0.32, -0.43), 0.24, 10, Vector3.FORWARD)], f.call("e6d3ae"))
				b.loft([B.ring(Vector3(0.21 * x, 0.32, -0.43), 0.21, 12, Vector3.FORWARD), B.ring(Vector3(0.21 * x, 0.32, -0.48), 0.21, 12, Vector3.FORWARD)], f.call(GOLD))
				b.auge(Vector3(0.21 * x, 0.32, -0.42), 0.165)
				b.loft([B.ring(Vector3(0.33 * x, 0.58, 0), 0.12, 5), B.ring(Vector3(0.45 * x, 0.92, 0), 0.01, 5)], f.call("6e5138"))
			b.loft([B.ring(Vector3(0, 0.22, -0.46), 0.08, 5, Vector3.FORWARD), B.ring(Vector3(0, 0.1, -0.62), 0.01, 5, Vector3.FORWARD)], f.call(GELB))
			b.rohr([Vector3(0, 0.66, 0), Vector3(0, 0.8, 0)], [0.3, 0.28], 8, schwarz)   # Doktorhut
			b.kiste(Vector3(0, 0.83, 0), Vector3(0.85, 0.05, 0.85), schwarz, Vector3(0, 0.4, 0))
			b.rohr([Vector3(0, 0.87, 0), Vector3(0.42, 0.86, -0.1), Vector3(0.44, 0.6, -0.12)], [0.02, 0.02, 0.05], 5, f.call(GELB))
		"eule_arm":
			b.kugel(Vector3(0.02, -0.28, 0.02), 0.36, f.call("7a5a3d"), 8, 5, Vector3(0.35, 1.05, 0.8))
		"eule_bein":
			for k in 3:
				b.kiste(Vector3(0.07 * (k - 1), -0.08, -0.14), Vector3(0.05, 0.07, 0.24), f.call(GELB))
		"faultier_rumpf":   # aufrecht, Mitte bei 0.6. Zum Kriechen dreht man k
			b.kugel(Vector3(0, 0.58, 0), 0.42, f.call("8f8366"), 10, 7, Vector3(1.0, 1.2, 0.85))
			b.kugel(Vector3(0, 0.55, -0.12), 0.32, f.call("c4b48e"), 9, 6, Vector3(0.95, 1.2, 0.85))
			b.kugel(Vector3(0.1, 0.85, 0.24), 0.12, f.call("7f9a5c"), 6, 4)   # Moos
		"faultier_kopf":
			b.kugel(Vector3(0, 0.2, 0), 0.32, f.call("8f8366"), 10, 6, Vector3(1.08, 0.92, 0.95))
			b.kugel(Vector3(0, 0.18, -0.12), 0.25, f.call("e8dcbc"), 10, 6, Vector3(1.05, 0.88, 0.85))
			for x in [-1.0, 1.0]:
				b.kiste(Vector3(0.14 * x, 0.2, -0.315), Vector3(0.2, 0.1, 0.05), f.call("5a4a36"), Vector3(0, 0, -0.45 * x))
				b.kugel(Vector3(0.11 * x, 0.215, -0.34), 0.045, f.call("fbfbf6"), 6, 4)
				b.kugel(Vector3(0.11 * x, 0.205, -0.375), 0.026, schwarz, 5, 3)
			b.kugel(Vector3(0, 0.13, -0.355), 0.055, schwarz, 6, 4, Vector3(1.3, 0.8, 0.8))
			b.kiste(Vector3(0, 0.045, -0.335), Vector3(0.18, 0.025, 0.03), f.call("5a4a36"))
		"faultier_arm":
			b.rohr([Vector3(-0.02, 0.02, 0), Vector3(0.1, -0.34, -0.04), Vector3(0.06, -0.7, -0.12)], [0.14, 0.12, 0.1], 7, f.call("857a5e"))
			for k in 3:
				b.loft([B.ring(Vector3(0.01 + 0.06 * k, -0.74, -0.16), 0.03, 5), B.ring(Vector3(0.01 + 0.06 * k, -0.9, -0.26), 0.008, 5)], f.call("e8dcbc"))
		"faultier_bein":
			b.rohr([Vector3(0, 0.05, 0), Vector3(0.05, -0.2, -0.02)], [0.16, 0.13], 7, f.call("857a5e"))
			b.kugel(Vector3(0.05, -0.23, -0.1), 0.12, f.call("857a5e"), 6, 4, Vector3(0.9, 0.6, 1.4))
		"frosch_rumpf":
			b.kugel(Vector3(0, 0.4, 0), 0.4, f.call("6bb84a"), 10, 6, Vector3(1.05, 0.95, 0.9))
			b.kugel(Vector3(0, 0.36, -0.12), 0.32, f.call("e4eba8"), 9, 6, Vector3(1.05, 0.95, 0.85))
		"frosch_kopf":
			b.kugel(Vector3(0, 0.16, 0), 0.36, f.call("6bb84a"), 10, 6, Vector3(1.2, 0.75, 1.0))
			b.kiste(Vector3(0, 0.1, -0.33), Vector3(0.5, 0.035, 0.06), f.call("3c6e2c"))
			for x in [-1.0, 1.0]:
				b.kugel(Vector3(0.2 * x, 0.42, -0.08), 0.15, f.call("6bb84a"), 8, 5)
				b.auge(Vector3(0.2 * x, 0.45, -0.15), 0.12)
		"frosch_arm":
			b.rohr([Vector3.ZERO, Vector3(0.1, -0.16, -0.12), Vector3(0.02, -0.3, -0.26)], [0.09, 0.07, 0.07], 6, f.call("5fa842"))
		"frosch_bein":
			b.kugel(Vector3(0.1, -0.04, 0), 0.18, f.call("5fa842"), 7, 5, Vector3(0.8, 0.9, 1.3))
			b.kiste(Vector3(0.12, -0.17, -0.2), Vector3(0.24, 0.05, 0.28), f.call("5fa842"))
		_:
			push_error("kurmodelle: Tier %s_%s fehlt" % [art, teil])
