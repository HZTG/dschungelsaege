extends Node3D
## Runde 217: Aussehen und Bewegung eines Wander-Riesen (riesen217.gd). Alles aus dem Code (baukasten.gd), rund 15 Netze, nur in der Nähe gebaut.
## Er steht auf dem eigenen Ursprung, Gesicht nach -Z. Beim Umfallen kippt "kipp" nach +X, dann liegt seine linke Seite (-X) oben: "deck" ist die Lauffläche darauf.

const BK := preload("res://baukasten.gd")
const H := 11.0               # Höhe des Stamms
const RU := 1.55              # Radius unten und oben
const RO := 1.15
const GES := 5.3              # Höhe des Gesichts
const DECK := [1.3, 10.6]     # Lauffläche: von, bis (entlang des Stamms)
const TUER := [-1.15, -0.4, 0.4, 1.15]     # Klingel-Haus: Winkel der vier Türen, 0 = vorn
const RINDE := ["8a5e3a", "8f97a8", "a86a44", "6a5240"]
const LAUB := [["6fae3c", "8cc850"], ["d8c050", "e8d878"], ["d8683a", "f09048"], ["3f8a48", "58a85c"]]

var main: Node
var art := 0
var kipp: Node3D
var krone: MeshInstance3D
var pupillen: MeshInstance3D
var lider: MeshInstance3D
var mund := {}                # zu, auf
var arme := []                # [Schulter-Ort, Oberarm, Unterarm, Länge oben, Länge unten]
var ziel := [Vector3.ZERO, Vector3.ZERO]   # wo die Hände hin sollen (im Stamm)
var hand := [Vector3.ZERO, Vector3.ZERO]
var zeitung: MeshInstance3D
var tueren := []              # Türblätter
var klingel := []
var leute := []               # Bewohner vor dem Haus
var platten := []
var helm: MeshInstance3D
var uhr := 0.0
var hieb_t := 9.0
var red := 0.0                # so lange redet er
var ruhig := 1.0              # 0 = zittert (Höhenangst)
var zu := false               # hält sich zu
var streich := ""
var streich_t := 0.0
var fall_t := -1.0
var liegt := false
var opfer := Vector3.ZERO


static func r(y: float) -> float:
	return lerpf(RU, RO, clampf(y / H, 0.0, 1.0))


## So weit muss der Stamm im Liegen geneigt sein, damit er unten aufliegt
static func neig() -> float:
	return atan2(RU - RO, H)


func _mi(m: Mesh, an: Node3D, schatten := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.visibility_range_end = 130.0
	mi.set_meta("umriss", true)
	if not schatten:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	an.add_child(mi)
	return mi


func _netz(n: BK, nm: String) -> Mesh:
	return n.mesh(nm, main.zonen.blick_stoff)


func bauen(m: Node, a: int) -> void:
	main = m
	art = a
	kipp = Node3D.new()
	add_child(kipp)
	_mi(_stamm(), kipp, true)
	krone = _mi(_krone(), kipp, true)
	krone.position.y = H - 0.6
	_gesicht()
	_arme()
	match art:
		0:
			zeitung = _mi(_zeitung(), kipp)
		2:
			for i in TUER.size():
				_tuer(i)
		3:
			for i in 6:
				platten.append(_mi(_platte(i), kipp))
			helm = _mi(_helm(), kipp)
			helm.position.y = GES + 0.55


# ---------------------------------------------------------------- Netze

func _stamm() -> Mesh:
	var n := BK.new(art + 1)
	var c := BK.f(RINDE[art])
	var ringe := []
	for y in [0.0, 0.5, 1.2, 3.0, 5.0, 7.0, 9.0, H]:
		var ri := []
		for i in 14:
			var w := TAU * i / 14.0
			var ra := r(y) * (1.0 + 0.035 * sin(i * 5.0 + y)) + (0.75 * maxf(0.0, 1.0 - y / 1.1) * (1.0 if i % 3 == 0 else 0.25))
			ri.append(Vector3(sin(w) * ra, y, -cos(w) * ra))
		ringe.append(ri)
	n.loft(ringe, [BK.hell(c, 0.8), c, BK.hell(c, 1.08), c, BK.hell(c, 0.93), BK.hell(c, 1.1), c])
	for i in 26:   # Rindenleisten
		var w := n.rng.randf_range(0.5, TAU - 0.5)
		var y := n.rng.randf_range(1.2, 9.5)
		if art == 3 and y < 4.4:
			continue
		n.kiste(Vector3(sin(w) * r(y), y, -cos(w) * r(y)), Vector3(0.16, n.rng.randf_range(0.5, 1.1), 0.12), BK.hell(c, n.rng.randf_range(0.7, 0.88)), Vector3(0, -w, 0))
	match art:
		0:   # Pantoffeln und Morgenmantel-Gürtel
			for s in [-1.0, 1.0]:
				n.kugel(Vector3(s * 0.8, 0.2, -1.75), 0.62, BK.f("c8384a"), 9, 5, Vector3(0.75, 0.55, 1.3))
				n.kugel(Vector3(s * 0.8, 0.55, -2.25), 0.2, BK.f("fff0d8"), 7, 4)
			_band(n, 1.9, 2.35, BK.f("c8384a"), 0.07)
			n.kugel(Vector3(0.2, 2.1, -r(2.1) - 0.1), 0.24, BK.f("e85a68"), 7, 4)
			n.rohr([Vector3(0.2, 2.1, -r(2.1) - 0.16), Vector3(0.35, 1.5, -r(1.5) - 0.14)], [0.08, 0.1], 6, BK.f("e85a68"))
			for s in [-1.0, 1.0]:   # Schnurrbart
				n.rohr([Vector3(0, GES - 0.42, -r(5) - 0.42), Vector3(s * 0.45, GES - 0.5, -r(5) - 0.3), Vector3(s * 0.85, GES - 0.25, -r(5) - 0.02)], [0.17, 0.15, 0.03], 6, BK.f("f4e6c8"))
		1:   # langer Schal
			_band(n, 3.55, 4.15, BK.f("e8588a"), 0.12)
			n.kiste(Vector3(0.75, 2.8, -r(3) - 0.02), Vector3(0.45, 1.7, 0.14), BK.f("e8588a"), Vector3(0, 0.5, 0.08))
			for k in 3:
				n.kiste(Vector3(0.72 + k * 0.02, 2.2 + k * 0.42, -r(3) - 0.05), Vector3(0.47, 0.16, 0.14), BK.f("fff0f4"), Vector3(0, 0.5, 0.08))
		2:   # Fenster, Briefkästen, Schornstein-Rohr
			for f in [[-0.7, 2.6], [0.55, 2.9], [1.5, 2.5], [-1.6, 3.3], [2.4, 3.6], [-2.5, 2.7], [0.9, 7.7], [-0.8, 8.1]]:
				_an(n, f[0], f[1], Vector3(0.72, 0.8, 0.12), BK.f("f8f0dc"))
				_an(n, f[0], f[1], Vector3(0.54, 0.62, 0.2), BK.f("ffd86a", true))
				_an(n, f[0], f[1], Vector3(0.06, 0.62, 0.24), BK.f("f8f0dc"))
				_an(n, f[0], f[1] - 0.48, Vector3(0.8, 0.16, 0.4), BK.f("7a4a2a"))
				for k in 3:
					var w: float = f[0] + (k - 1) * 0.16
					n.kugel(Vector3(sin(w) * (r(3) + 0.3), f[1] - 0.33, -cos(w) * (r(3) + 0.3)), 0.1, BK.f(["ff6b81", "ffe14a", "fff0f8"][k]), 5, 3)
		3:   # lange Unterhose: rote Herzchen, keine Punkte
			var ho := []
			for y in [0.35, 1.0, 2.0, 3.0, 4.0]:
				var ri := []
				for i in 14:
					var w := TAU * i / 14.0
					ri.append(Vector3(sin(w), 0, -cos(w)) * (r(y) + 0.09 + (0.45 if y < 0.5 else 0.0)) + Vector3(0, y, 0))
				ho.append(ri)
			n.loft(ho, BK.f("fdf6ee"), false, false)
			_band(n, 3.85, 4.15, BK.f("e8435a"), 0.14)
			for k in 32:   # vier versetzte Reihen
				var w := TAU * (k % 8 + 0.5 * (k / 8 % 2)) / 8.0
				var y := 1.1 + 0.75 * (k / 8)
				_herz(n, w, y, 0.3, r(y) + 0.13)
	return _netz(n, "riese%d" % art)


## Kiste außen am Stamm, w = Winkel (0 vorn)
func _an(n: BK, w: float, y: float, g: Vector3, c: Color) -> void:
	n.kiste(Vector3(sin(w) * r(y), y, -cos(w) * r(y)), g, c, Vector3(0, -w, 0))


func _band(n: BK, von: float, bis: float, c: Color, dick: float) -> void:
	var a := []
	for y in [von, bis]:
		var ri := []
		for i in 14:
			var w := TAU * i / 14.0
			ri.append(Vector3(sin(w) * (r(y) + dick), y, -cos(w) * (r(y) + dick)))
		a.append(ri)
	n.loft(a, c)


func _herz(n: BK, w: float, y: float, g: float, ra: float) -> void:
	var b := Basis(Vector3.UP, -w)
	var p := []
	for q in [Vector2(0, -1), Vector2(1, 0.25), Vector2(0.6, 0.85), Vector2(0, 0.4), Vector2(-0.6, 0.85), Vector2(-1, 0.25)]:
		p.append(b * Vector3(q.x * g * 0.55, q.y * g * 0.6, -ra - 0.02 + absf(q.x) * 0.05) + Vector3(0, y, 0))
	var m: Vector3 = b * Vector3(0, 0, -ra - 0.05) + Vector3(0, y, 0)
	for i in 6:
		n.tri(m, p[i], p[(i + 1) % 6], BK.f("e8283e"), Vector3(0, y, 0))


func _krone() -> Mesh:
	var n := BK.new(art + 5)
	var a := BK.f(LAUB[art][0])
	var b := BK.f(LAUB[art][1])
	for k in 9:
		var w := TAU * k / 6.0 + 0.4
		var o := Vector3(sin(w) * 1.7, 0.7 + (k % 3) * 0.35, cos(w) * 1.7) if k < 6 else Vector3(sin(w) * 0.8, 2.2, cos(w) * 0.8)
		n.kugel(o, 1.45 - 0.1 * (k % 3), a if k % 2 else b, 8, 5, Vector3(1, 0.8, 1))
	match art:
		0:   # Nachtmütze
			n.rohr([Vector3(0, 2.6, 0), Vector3(0.1, 3.6, 0), Vector3(0.9, 4.3, -0.2), Vector3(1.8, 3.7, -0.4)], [1.25, 0.85, 0.42, 0.12], 10, [BK.f("4a6ac8"), BK.f("f4f0e0"), BK.f("4a6ac8")])
			n.kugel(Vector3(1.9, 3.5, -0.45), 0.32, BK.f("fff4d8"), 7, 5)
		2:   # Schornstein und ein Dach
			n.rohr([Vector3(0, 2.4, 0), Vector3(0, 4.3, 0)], [2.1, 0.1], 4, [BK.f("b03a3a")])
			n.kiste(Vector3(0.9, 3.8, 0.3), Vector3(0.5, 1.5, 0.5), BK.f("c87850"))
			n.kiste(Vector3(0.9, 4.6, 0.3), Vector3(0.65, 0.18, 0.65), BK.f("8a4a34"))
	return _netz(n, "riesenkrone%d" % art)


func _gesicht() -> void:
	var g := Node3D.new()
	g.position = Vector3(0, GES, -r(GES))
	kipp.add_child(g)
	var n := BK.new(2)
	var c := BK.f(RINDE[art])
	for s in [-1.0, 1.0]:
		n.kugel(Vector3(s * 0.5, 0.35, 0.05), 0.42, BK.f("fbfbf4"), 10, 7, Vector3(1, 1.1, 0.7))
		n.kiste(Vector3(s * 0.55, 0.98, -0.12), Vector3(0.75, 0.2, 0.25), BK.hell(c, 0.55), Vector3(0, 0, s * (-0.3 if art == 1 else 0.12)))
	n.kugel(Vector3(0, -0.02, -0.25), 0.3, BK.hell(c, 1.25), 9, 6, Vector3(0.9, 0.85, 1.2))
	if art == 0:   # Lesebrille
		for s in [-1.0, 1.0]:
			for k in 10:
				var w := TAU * k / 10.0
				n.kiste(Vector3(s * 0.5 + cos(w) * 0.46, 0.3 + sin(w) * 0.42, -0.32), Vector3(0.3, 0.06, 0.05), BK.f("e8b040"), Vector3(0, 0, w + PI / 2))
	for s in [-1.0, 1.0]:
		n.kugel(Vector3(s * 0.95, -0.15, 0.12), 0.24, BK.f("e88a7a"), 7, 4, Vector3(1, 0.7, 0.5))
	_mi(_netz(n, "riesengesicht%d" % art), g)
	n = BK.new(2)
	for s in [-1.0, 1.0]:
		n.kugel(Vector3(s * 0.48, 0.35, -0.22), 0.17 if art != 1 else 0.11, BK.f("1b1620"), 8, 5, Vector3(1, 1.1, 0.5))
	pupillen = _mi(_netz(n, "riesenpupillen"), g)
	n = BK.new(2)
	for s in [-1.0, 1.0]:
		n.kugel(Vector3(s * 0.5, 0.0, 0.02), 0.47, BK.hell(c, 0.9), 10, 6, Vector3(1, 1.1, 0.75))
	lider = _mi(_netz(n, "riesenlider%d" % art), g)
	lider.position.y = 0.35
	n = BK.new(2)
	for k in 7:
		var a := PI * (k + 0.5) / 7.0
		n.kiste(Vector3(cos(a) * 0.5, -0.62 - sin(a) * 0.12 * (-1.0 if art == 1 else 1.0), -0.04), Vector3(0.2, 0.09, 0.12), BK.f("4a1e22"), Vector3(0, 0, (a - PI / 2) * 0.35 * (-1.0 if art == 1 else 1.0)))
	mund["zu"] = _mi(_netz(n, "riesenmund%d" % art), g)
	n = BK.new(2)
	n.kugel(Vector3(0, -0.72, 0.02), 0.42, BK.f("4a1e22"), 10, 6, Vector3(1.15, 0.85, 0.45))
	n.kugel(Vector3(0, -0.92, -0.08), 0.24, BK.f("e8606e"), 8, 4, Vector3(1.2, 0.5, 0.6))
	n.kiste(Vector3(0, -0.46, -0.12), Vector3(0.5, 0.14, 0.12), BK.f("fbfbf4"))
	mund["auf"] = _mi(_netz(n, "riesenmundauf"), g)


func _arme() -> void:
	var c := BK.f(RINDE[art])
	for s in [-1.0, 1.0]:
		var o := Vector3(s * (r(4.4) - 0.1), 4.4, -0.35)
		var n := BK.new(3)
		n.rohr([Vector3.ZERO, Vector3(0, 0.1, -1.0), Vector3(0, 0, -2.0)], [0.34, 0.27, 0.24], 7, [c, BK.hell(c, 1.1)])
		var ob := _mi(_netz(n, "riesenarm%d" % art), kipp)
		ob.position = o
		n = BK.new(3)
		n.rohr([Vector3.ZERO, Vector3(0, 0, -1.7)], [0.26, 0.21], 7, BK.hell(c, 1.05))
		n.kugel(Vector3.ZERO, 0.29, c, 7, 4)
		n.kugel(Vector3(0, 0, -1.85), 0.36, BK.hell(c, 1.15), 8, 5)
		for k in 4:
			n.rohr([Vector3((k - 1.5) * 0.17, 0.05, -2.05), Vector3((k - 1.5) * 0.24, 0.02, -2.55)], [0.1, 0.07], 5, BK.hell(c, 1.15))
		n.rohr([Vector3(s * -0.3, 0, -1.8), Vector3(s * -0.6, 0.1, -2.1)], [0.1, 0.07], 5, BK.hell(c, 1.15))
		if art == 0:   # Ärmel
			n.rohr([Vector3(0, 0, -0.2), Vector3(0, 0, -1.5)], [0.36, 0.42], 8, BK.f("c8384a"))
		var un := _mi(_netz(n, "riesenhand%d%d" % [art, int(s)]), kipp)
		arme.append([o, ob, un, 2.0, 1.95])
	for i in 2:
		hand[i] = _ruhe(i)
		ziel[i] = hand[i]


func _zeitung() -> Mesh:
	var n := BK.new(8)
	for s in [-1.0, 1.0]:
		var b := Basis(Vector3.UP, s * 0.22)
		n.kiste(Vector3(s * 0.72, 0, s * 0.0 + 0.12), Vector3(1.45, 1.9, 0.04), BK.f("f2ecdc"), Vector3(0, s * -0.22, 0))
		for z in [-1.0, 1.0]:   # vorn und hinten bedruckt
			for k in 7:
				var o: Vector3 = Vector3(s * 0.72, 0.42 - k * 0.19, 0.12) + Vector3(0, 0, z * 0.03)
				n.kiste(o, Vector3(1.1 if k % 3 else 0.7, 0.07, 0.012), BK.f("8a8478"), Vector3(0, s * -0.22, 0))
			n.kiste(Vector3(s * 0.72, 0.74, 0.12 + z * 0.03), Vector3(1.2, 0.24, 0.012), BK.f("3a3430"), Vector3(0, s * -0.22, 0))
	n.kiste(Vector3(-0.72, -0.05, 0.075), Vector3(0.62, 0.5, 0.02), BK.f("5aa8d8"), Vector3(0, 0.22, 0))   # Bild: eine Axt mit Nase
	n.kiste(Vector3(-0.72, -0.05, 0.06), Vector3(0.08, 0.36, 0.02), BK.f("a86a34"), Vector3(0, 0.22, 0.3))
	n.kiste(Vector3(-0.66, 0.08, 0.055), Vector3(0.22, 0.16, 0.02), BK.f("e0e6ea"), Vector3(0, 0.22, 0.3))
	return _netz(n, "riesenzeitung")


func _tuer(i: int) -> void:
	var w: float = TUER[i]
	var n := BK.new(i)
	var o := Node3D.new()
	o.rotation.y = -w
	o.position = Vector3(sin(w), 0, -cos(w)) * (RU + 0.12)
	kipp.add_child(o)
	n.kiste(Vector3(0, 0.85, 0.1), Vector3(1.0, 1.7, 0.5), BK.f("f4e8cc"))
	n.kiste(Vector3(0, 0.8, -0.14), Vector3(0.78, 1.45, 0.05), BK.f("2a1c18"))
	n.kiste(Vector3(0, 0.06, -0.45), Vector3(1.0, 0.12, 0.5), BK.f("9a9088"))
	n.kiste(Vector3(0, 1.8, -0.2), Vector3(1.2, 0.12, 0.7), BK.f(["d84a4a", "4a8ad8", "e8a83a", "7a5ac8"][i]), Vector3(0.25, 0, 0))
	n.kiste(Vector3(0.68, 1.05, -0.05), Vector3(0.22, 0.3, 0.14), BK.f("d8c060"))
	_mi(_netz(n, "riesentuer%d" % i), o)
	var bl := Node3D.new()
	bl.position = Vector3(-0.38, 0.1, -0.19)
	o.add_child(bl)
	n = BK.new(i)
	n.kiste(Vector3(0.38, 0.7, 0), Vector3(0.76, 1.4, 0.07), BK.f(["d84a4a", "4a8ad8", "e8a83a", "7a5ac8"][i]))
	n.kugel(Vector3(0.38, 1.05, -0.03), 0.15, BK.f("ffe9a0", true), 8, 4, Vector3(1, 1, 0.4))
	n.kugel(Vector3(0.66, 0.68, -0.07), 0.05, BK.f("ffd24a"), 6, 4)
	_mi(_netz(n, "riesentuerblatt%d" % i), bl)
	tueren.append(bl)
	n = BK.new(1)
	n.kugel(Vector3(0.68, 1.08, -0.14), 0.08, BK.f("ff5040", true), 7, 4)
	klingel.append(_mi(_netz(n, "riesenklingel"), o))
	var b := _mi(wicht(i), self)
	b.scale = Vector3.ONE * 2.3
	b.visible = false
	leute.append(b)


## Winziger Bewohner, 0,42 hoch, mit Koffer. i = Farbe
func wicht(i: int, koffer := true) -> Mesh:
	var n := BK.new(i + 20)
	var c := BK.f(["d84a4a", "4a8ad8", "e8a83a", "7a5ac8", "58a848", "e878a8"][i % 6])
	n.rohr([Vector3.ZERO, Vector3(0, 0.19, 0)], [0.1, 0.065], 8, c)
	n.kugel(Vector3(0, 0.25, 0), 0.078, BK.f("f0c8a0"), 8, 5)
	n.kugel(Vector3(0, 0.245, -0.08), 0.024, BK.f("e89a80"), 5, 3)
	for s in [-1.0, 1.0]:
		n.kugel(Vector3(s * 0.03, 0.272, -0.068), 0.015, BK.f("1b1620"), 5, 3)
		n.kugel(Vector3(s * 0.045, 0.01, -0.03), 0.035, BK.f("5a3a24"), 5, 3, Vector3(1, 0.7, 1.4))
		n.rohr([Vector3(s * 0.07, 0.17, 0), Vector3(s * 0.13, 0.1, -0.03)], [0.022, 0.02], 5, c)
	if i % 2:
		n.kugel(Vector3(0, 0.2, -0.055), 0.055, BK.f("f8f4ea"), 6, 4, Vector3(1, 1.2, 0.6))   # Bart
	n.rohr([Vector3(0, 0.29, 0), Vector3(0.01, 0.42, 0.02)], [0.075, 0.006], 7, BK.hell(c, 0.75))
	if koffer:
		n.kiste(Vector3(0.17, 0.07, -0.03), Vector3(0.05, 0.1, 0.14), BK.f("8a5a30"))
		n.kiste(Vector3(0.17, 0.07, -0.03), Vector3(0.056, 0.1, 0.02), BK.f("d8b060"))
	return _netz(n, "wicht217_%d%s" % [i, "k" if koffer else ""])


## Rüstung: drei Reihen, je links und rechts
func _platte(i: int) -> Mesh:
	var n := BK.new(i)
	var y0: float = [0.5, 1.75, 2.95][i / 2]
	var y1: float = [1.8, 3.0, 4.25][i / 2]
	var s := -1.0 if i % 2 else 1.0
	var c := BK.f("9aa6b4")
	var vor := []
	for k in 9:
		var w := s * (0.06 + (PI - 0.12) * k / 8.0)
		vor.append([w, y0])
	for k in 8:
		var a: float = vor[k][0]
		var b: float = vor[k + 1][0]
		var p := func(w: float, y: float, d: float) -> Vector3: return Vector3(sin(w) * (r(y) + d), y, -cos(w) * (r(y) + d))
		n.viereck(p.call(a, y0, 0.34), p.call(b, y0, 0.34), p.call(b, y1, 0.22), p.call(a, y1, 0.22), BK.hell(c, 0.9 + 0.2 * (k % 2)), Vector3(0, (y0 + y1) / 2, 0))
		for y in [y0, y1]:   # goldener Rand
			var d := 0.36 if y == y0 else 0.24
			n.viereck(p.call(a, y - 0.07, d), p.call(b, y - 0.07, d), p.call(b, y + 0.07, d), p.call(a, y + 0.07, d), BK.f("d8b04a"), Vector3(0, y, 0))
		n.kugel(p.call((a + b) / 2, y0 + 0.25, 0.33), 0.055, BK.f("e8d088"), 5, 3)
	return _netz(n, "riesenplatte%d" % i)


func _helm() -> Mesh:
	var n := BK.new(4)
	var c := BK.f("9aa6b4")
	var ringe := []
	for d in [[0.75, 1.62], [1.4, 1.6], [2.1, 1.3], [2.6, 0.75], [2.85, 0.1]]:
		ringe.append(BK.ring(Vector3(0, d[0], 0), d[1], 12))
	n.loft(ringe, [c, BK.hell(c, 1.1), c, BK.hell(c, 1.15)], true, false)
	n.rohr([Vector3(0, 0.68, 0), Vector3(0, 0.9, 0)], [1.7, 1.7], 12, BK.f("d8b04a"))
	for k in 5:   # Federbusch
		n.rohr([Vector3(0, 2.8, 0.1 * k), Vector3(0, 3.7 - k * 0.12, 0.3 + k * 0.3), Vector3(0, 3.3 - k * 0.3, 0.9 + k * 0.35)], [0.12, 0.28, 0.05], 6, BK.f("e8384a" if k % 2 else "ff6a78"))
	return _netz(n, "riesenhelm")


## Das Große, das beim Umfallen herausfällt
func gross() -> Mesh:
	var n := BK.new(12)
	match art:
		0:   # Tasse
			var a := []
			for d in [[0.0, 0.8], [0.15, 0.95], [1.7, 1.1], [1.7, 0.95], [0.4, 0.85]]:
				a.append(BK.ring(Vector3(0, d[0], 0), d[1], 14))
			n.loft(a, [BK.f("f4f0e8"), BK.f("f4f0e8"), BK.f("ffffff"), BK.f("e0d8c8")], false, true)
			n.kugel(Vector3(0, 1.4, 0), 0.97, BK.f("5a3420"), 14, 4, Vector3(1, 0.06, 1))
			n.rohr([Vector3(1.0, 1.4, 0), Vector3(1.6, 1.35, 0), Vector3(1.65, 0.7, 0), Vector3(1.0, 0.45, 0)], [0.13, 0.14, 0.14, 0.13], 7, BK.f("f4f0e8"))
			for k in 5:
				_herz_flach(n, Vector3(-0.6 + k * 0.3, 0.95 + 0.12 * (k % 2), 0), k * 0.5 - 1.0)
			n.kiste(Vector3(-0.5, 1.75, 0.3), Vector3(0.12, 1.5, 0.05), BK.f("d0d4d8"), Vector3(0.1, 0, 0.35))
		1:   # Teddy
			var f := BK.f("b07a44")
			n.kugel(Vector3(0, 0.85, 0), 0.85, f, 11, 7, Vector3(1, 1, 0.9))
			n.kugel(Vector3(0, 0.85, -0.42), 0.5, BK.f("e8c48a"), 9, 6, Vector3(1, 1.1, 0.7))
			n.kugel(Vector3(0, 2.0, -0.05), 0.66, f, 11, 7)
			n.kugel(Vector3(0, 1.85, -0.58), 0.28, BK.f("e8c48a"), 8, 5)
			n.kugel(Vector3(0, 1.95, -0.84), 0.1, BK.f("2a1a1a"), 6, 4)
			for s in [-1.0, 1.0]:
				n.kugel(Vector3(s * 0.5, 2.52, 0), 0.24, f, 8, 5, Vector3(1, 1, 0.6))
				n.kugel(Vector3(s * 0.24, 2.15, -0.6), 0.08, BK.f("1b1620"), 6, 4)
				n.kugel(Vector3(s * 0.9, 1.15, -0.2), 0.3, f, 8, 5, Vector3(0.9, 1.5, 0.9))
				n.kugel(Vector3(s * 0.55, 0.28, -0.75), 0.36, f, 8, 5, Vector3(0.9, 0.9, 1.3))
				n.kugel(Vector3(s * 0.55, 0.28, -1.2), 0.2, BK.f("e8c48a"), 7, 4, Vector3(1, 1, 0.35))
			n.kiste(Vector3(0, 1.42, -0.55), Vector3(0.6, 0.26, 0.14), BK.f("e8384a"))
			n.kiste(Vector3(0.15, 1.05, -0.8), Vector3(0.24, 0.24, 0.05), BK.f("4a8ad8"), Vector3(0.1, 0, 0.2))
		2:   # Badewanne mit Gast
			var a := []
			for d in [[0.25, 0.75, 1.15], [0.6, 0.9, 1.45], [1.15, 0.95, 1.55], [1.15, 0.82, 1.4], [0.7, 0.75, 1.3]]:
				var ri := []
				for i in 14:
					var w := TAU * i / 14.0
					ri.append(Vector3(cos(w) * d[2], d[0], sin(w) * d[1]))
				a.append(ri)
			n.loft(a, [BK.f("f4f6f8"), BK.f("ffffff"), BK.f("f0d060"), BK.f("e0e6ea")], false, true)
			for k in 24:   # Schaum
				var w := k * 2.4
				var q := sqrt(k / 24.0)
				n.kugel(Vector3(cos(w) * q * 1.25, 1.12 + 0.06 * (k % 3), sin(w) * q * 0.68), 0.24, BK.f("f8fcff" if k % 3 else "d8f0ff"), 6, 4)
			for e in [Vector3(-1.0, 0.12, -0.55), Vector3(1.0, 0.12, -0.55), Vector3(-1.0, 0.12, 0.55), Vector3(1.0, 0.12, 0.55)]:
				n.kugel(e, 0.18, BK.f("d8b04a"), 6, 4)
			n.kugel(Vector3(0.5, 1.65, 0), 0.34, BK.f("f0c8a0"), 9, 6)   # Kopf mit Badekappe
			n.kugel(Vector3(0.5, 1.8, 0.03), 0.35, BK.f("58c0e0"), 9, 5, Vector3(1.02, 0.75, 1.02))
			n.kugel(Vector3(0.5, 1.62, -0.34), 0.09, BK.f("e89a80"), 6, 4)
			for s in [-1.0, 1.0]:
				n.kugel(Vector3(0.5 + s * 0.13, 1.72, -0.29), 0.055, BK.f("1b1620"), 6, 4)
			n.kugel(Vector3(-0.6, 1.42, -0.1), 0.2, BK.f("ffd83a"), 8, 5, Vector3(1.2, 0.9, 0.9))   # Ente
			n.kugel(Vector3(-0.74, 1.64, -0.1), 0.13, BK.f("ffd83a"), 7, 5)
			n.kiste(Vector3(-0.9, 1.62, -0.1), Vector3(0.12, 0.05, 0.1), BK.f("ff8a2a"))
			n.rohr([Vector3(1.5, 1.0, 0), Vector3(1.55, 1.9, 0), Vector3(1.2, 1.95, 0)], [0.07, 0.07, 0.09], 6, BK.f("d8b04a"))
		3:
			return _helm()
	return _netz(n, "riesending%d" % art)


func _herz_flach(n: BK, o: Vector3, w: float) -> void:
	var b := Basis(Vector3.UP, -w)
	var m: Vector3 = b * Vector3(0, o.y, -1.09)
	var p := []
	for q in [Vector2(0, -1), Vector2(1, 0.25), Vector2(0.6, 0.85), Vector2(0, 0.4), Vector2(-0.6, 0.85), Vector2(-1, 0.25)]:
		p.append(b * Vector3(q.x * 0.17, o.y + q.y * 0.17, -1.08))
	for i in 6:
		n.tri(m, p[i], p[(i + 1) % 6], BK.f("e8384a"), Vector3(0, o.y, 0))


# ---------------------------------------------------------------- Bewegung

func _ruhe(i: int) -> Vector3:
	var s := -1.0 if i == 0 else 1.0
	match art:
		0: return Vector3(s * 1.35, 4.2, -2.5)
		1: return Vector3(s * 0.5, GES + 0.35, -r(GES) - 0.75) if ruhig < 0.5 else Vector3(s * 1.0, 3.2, -1.9)
		2: return Vector3(s * 2.1, 2.7, -0.9)
	return Vector3(s * 1.9, 2.9, -1.0)


## Oberarm und Unterarm so drehen, dass die Hand bei z ankommt (Ellbogen nach außen und unten)
func _arm(i: int, z: Vector3) -> void:
	var a: Array = arme[i]
	var o: Vector3 = a[0]
	var l1: float = a[3]
	var l2: float = a[4]
	var d: Vector3 = z - o
	var lang := clampf(d.length(), 0.4, l1 + l2 - 0.02)
	d = d.normalized()
	var k := (l1 * l1 - l2 * l2 + lang * lang) / (2.0 * lang)
	var h := sqrt(maxf(0.0, l1 * l1 - k * k))
	var aus := Vector3(-0.8 if i == 0 else 0.8, -0.6, 0.15) if not liegt else Vector3(0, -0.3, -1)   # im Liegen ragt kein Ellbogen auf den Moosweg
	aus = (aus - d * aus.dot(d)).normalized()
	var e := o + d * k + aus * h
	(a[1] as Node3D).transform = Transform3D(Basis.looking_at(e - o, Vector3.UP if absf((e - o).normalized().y) < 0.98 else Vector3.BACK), o)
	var u: Vector3 = o + d * lang - e
	(a[2] as Node3D).transform = Transform3D(Basis.looking_at(u, Vector3.UP if absf(u.normalized().y) < 0.98 else Vector3.BACK), e)


## jedes Bild in der Nähe. blick = Punkt im eigenen Raum, wohin er schaut
func bewegen(delta: float, blick: Vector3) -> void:
	uhr += delta
	hieb_t += delta
	streich_t += delta
	red = maxf(0.0, red - delta)
	var wackel := 0.02 * exp(-hieb_t * 6.0) * sin(hieb_t * 45.0)
	if fall_t < 0.0:
		var zit := 0.012 * sin(uhr * 38.0) if art == 1 and ruhig < 0.5 else 0.0
		kipp.rotation = Vector3(0.012 * sin(uhr * 0.7) + wackel, 0, 0.015 * sin(uhr * 0.9) + zit)
		if streich == "stampft" and streich_t < 2.4:
			kipp.position.y = 0.5 * absf(sin(streich_t * TAU / 1.2))
			kipp.rotation.z += 0.09 * sin(streich_t * TAU / 1.2 * 0.5)
		else:
			kipp.position.y = 0.0
	krone.scale = Vector3.ONE * (1.0 + 0.012 * sin(uhr * 1.3) + absf(wackel) * 2.0) if fall_t < 0.0 else krone.scale
	for i in 2:
		ziel[i] = _ruhe(i)
	var s := -1.0 if opfer.x < 0.0 else 1.0
	var si := 0 if s < 0.0 else 1
	if liegt:   # Hände auf dem Bauch
		ziel = [Vector3(-0.5, 3.4, -r(3.4) - 0.35), Vector3(0.5, 3.0, -r(3.0) - 0.35)]
	elif fall_t >= 0.0:
		ziel = [Vector3(-2.4, 6.0 + sin(uhr * 13.0) * 0.7, -1.2), Vector3(2.4, 6.0 - sin(uhr * 13.0) * 0.7, -1.2)]
	elif zu:
		ziel = [Vector3(-0.75, 2.0, -r(2) - 0.5), Vector3(0.75, 1.6, -r(2) - 0.5)] if art != 1 else [Vector3(-0.4, GES + 0.35, -r(GES) - 0.7), Vector3(0.4, GES + 0.35, -r(GES) - 0.7)]
	elif streich == "schnipp" and streich_t < 1.6:
		var u := clampf((streich_t - 0.7) / 0.18, 0.0, 1.0)
		ziel[si] = Vector3(s * 2.6, 2.6, 0.2).lerp(Vector3(opfer.x, 1.4, opfer.z).limit_length(3.8), u)
	elif streich == "niest" and streich_t < 1.5:
		ziel[1] = Vector3(0.15, GES - 0.2, -r(GES) - 0.5)
	elif streich == "regnet" and streich_t < 2.6:
		ziel = [Vector3(-1.6, 7.6 + 0.4 * sin(uhr * 16.0), -0.6), Vector3(1.6, 7.6 - 0.4 * sin(uhr * 16.0), -0.6)]
	elif art == 3 and hieb_t < 0.35:
		ziel[1] = Vector3(0.9, 3.5, -2.2)
	for i in 2:
		hand[i] = (hand[i] as Vector3).lerp(ziel[i], minf(1.0, delta * (16.0 if streich == "schnipp" and streich_t > 0.68 else 7.0)))
		_arm(i, hand[i])
	if zeitung:
		var ab := fall_t >= 0.0
		if ab:
			if zeitung.visible and fall_t > 0.9:
				zeitung.position += Vector3(0, 1.2, -2.2) * delta
				zeitung.rotation += Vector3(1.4, 0.6, 0.3) * delta
				zeitung.visible = fall_t < 4.0
			elif not ab or fall_t <= 0.9:
				zeitung.position = zeitung.position.lerp(Vector3(0, 2.9, -2.9), minf(1.0, delta * 5.0))
		else:
			zeitung.position = ((hand[0] as Vector3) + hand[1]) * 0.5 + Vector3(0, 0.25, -0.45)
			zeitung.rotation = Vector3(0.28 + 0.03 * sin(uhr * 1.1) + wackel * 4.0, 0, 0.02 * sin(uhr * 0.8))
			var bl := fposmod(uhr, 9.0)
			zeitung.scale.x = 1.0 if bl > 0.5 else 0.35 + 0.65 * absf(cos(bl / 0.5 * PI))   # umblättern
	for i in tueren.size():
		var o: bool = (tueren[i] as Node3D).get_meta("auf", false)
		tueren[i].rotation.y = lerp_angle(tueren[i].rotation.y, 1.9 if o else 0.0, minf(1.0, delta * 6.0))
	for i in leute.size():
		if leute[i].visible and not liegt:
			leute[i].position.y = 0.09 * absf(sin(uhr * 5.0 + i * 1.3))
			leute[i].rotation.y = PI - 0.35 + 0.3 * sin(uhr * 0.8 + i)
	_mimik(delta, blick)


func _mimik(delta: float, blick: Vector3) -> void:
	var ri: Vector3 = (blick - Vector3(0, GES, 0)).normalized()
	var p := Vector3(clampf(ri.x * 0.2, -0.16, 0.16), clampf(ri.y * 0.24, -0.19, 0.12), 0)
	if art == 0 and fall_t < 0.0:   # liest: die Augen gehen Zeile für Zeile
		p = Vector3(-0.12 + 0.24 * fposmod(uhr * 0.5, 1.0), -0.16, 0)
	elif art == 1 and fall_t < 0.0:
		p += Vector3(0.03 * sin(uhr * 31.0), 0, 0)
	pupillen.position = pupillen.position.lerp(p, minf(1.0, delta * 9.0))
	var li := 0.0                # 0 offen, 1 zu
	if fposmod(uhr, 4.3) < 0.14 or hieb_t < 0.12 and art != 0:
		li = 1.0
	elif art == 0 and fall_t < 0.0:
		li = 0.45
	elif streich == "niest" and streich_t > 0.8 and streich_t < 1.3 or art == 1 and (zu or ruhig < 0.5):
		li = 1.0
	elif liegt:
		li = 0.35
	lider.position.y = lerpf(lider.position.y, 0.35 + 0.75 * (1.0 - li), minf(1.0, delta * 22.0))
	lider.visible = lider.position.y < 0.98
	lider.scale.y = clampf(1.1 - (lider.position.y - 0.35), 0.3, 1.0)
	var offen: bool = red > 0.0 and fposmod(uhr * 6.0, 1.0) < 0.6 or fall_t >= 0.0 and not liegt or streich == "niest" and streich_t < 1.3
	mund.auf.visible = offen
	mund.zu.visible = not offen


# ---------------------------------------------------------------- Umfallen

const FALL_S := 4.2

func faellt(delta: float) -> void:
	fall_t += delta
	var u := clampf(fall_t / FALL_S, 0.0, 1.0)
	var w := 0.0
	if u < 0.4:
		w = 0.07 * sin(u / 0.4 * TAU * 1.5)
	else:
		w = (PI / 2 + neig()) * pow((u - 0.4) / 0.6, 2.6)
	kipp.rotation = Vector3(0, 0, -w)
	kipp.position.y = lage_y() * smoothstep(0.5, 1.0, u)


static func lage_y() -> float:
	return RU * 0.94


## Endlage, auch für alle, die später kommen
func liegen() -> void:
	liegt = true
	fall_t = FALL_S
	kipp.rotation = Vector3(0, 0, -(PI / 2 + neig()))
	kipp.position.y = lage_y()
	krone.visible = false
	if zeitung:
		zeitung.visible = false
	for p in platten + [helm]:
		if p and is_instance_valid(p):
			p.visible = false
	for l in leute:
		l.visible = false
	if kipp.get_node_or_null("Deck") == null:
		var d := _mi(_deck_netz(), kipp)
		d.name = "Deck"


## Oben liegt die Seite -X: ein Moosweg zum Laufen und eine Rampe aus Brettern. Dieselben Maße nimmt kisten()
func _deck_netz() -> Mesh:
	var n := BK.new(6)
	for k in 10:
		var y := lerpf(DECK[0], DECK[1], (k + 0.5) / 10.0)
		n.kiste(Vector3(-r(y) + 0.02, y, 0), Vector3(0.24, (DECK[1] - DECK[0]) / 10.0 + 0.02, 1.7), BK.f("6a9a3c" if k % 2 else "78ac46"))
	for k in 30:
		var y := n.rng.randf_range(DECK[0], DECK[1])
		var z := n.rng.randf_range(0.55, 0.95) * (1.0 if k % 2 else -1.0)
		n.kugel(Vector3(-r(y) + 0.02, y, z), n.rng.randf_range(0.16, 0.3), BK.f("5a8a34" if k % 3 else "88b850"), 6, 3, Vector3(0.7, 1.2, 1))
	for k in 5:   # abgebrochene Äste, wo die Krone war
		var w := TAU * k / 5.0 + 0.3
		n.rohr([Vector3(sin(w) * 0.7, H - 0.3, cos(w) * 0.7), Vector3(sin(w) * 1.0, H + 0.9, cos(w) * 1.0)], [0.26, 0.12], 6, BK.f(RINDE[art]))
	n.rohr([Vector3(0, H - 0.05, 0), Vector3(0, H + 0.03, 0)], [RO * 0.9, RO * 0.9], 12, BK.f("e0b880"))
	return _netz(n, "riesendeck%d" % art)


## Boxen zum Laufen, im liegenden Stamm: [Größe, Ort]
static func kisten() -> Array:
	return [[Vector3(0.6, DECK[1] - DECK[0], 1.7), Vector3(-(r(6.0) + 0.14 - 0.3), (DECK[0] + DECK[1]) / 2, 0)]]
