extends RefCounted
## Runde 216: kleine kantige Modelle direkt aus dem Code (wie art/netz.py), damit die App nicht größer wird. Ein Netz = eine Fläche = ein Zeichen-Aufruf.
## Farbe je Dreieck, Deckkraft 0 = leuchtet (shaders/blickfang.gdshader). Oben = +Y, vorne = -Z. Farben als Text "e0473c".

var ecken := PackedVector3Array()
var farben := PackedColorArray()
var norm := PackedVector3Array()
var rng := RandomNumberGenerator.new()


func _init(seed_ := 1) -> void:
	rng.seed = seed_


static func f(hex: String, leucht := false) -> Color:
	var c := Color(hex).srgb_to_linear()
	c.a = 0.0 if leucht else 1.0
	return c


static func hell(c: Color, m: float) -> Color:
	return Color(minf(1.0, c.r * m), minf(1.0, c.g * m), minf(1.0, c.b * m), c.a)


## innen: ein Punkt hinter der Fläche, damit das Licht von außen kommt
func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, innen := Vector3.INF) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	if innen != Vector3.INF and n.dot((a + b + c) / 3.0 - innen) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	var cc := hell(col, rng.randf_range(0.93, 1.07)) if col.a > 0.0 else col
	for p in [a, b, c]:
		ecken.append(p)
		norm.append(n)
		farben.append(cc)


func viereck(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, innen := Vector3.INF) -> void:
	tri(a, b, c, col, innen)
	tri(a, c, d, col, innen)


## Kasten: Mitte, Größe, Drehung. oben < 1 = nach oben schmaler
func kiste(m: Vector3, g: Vector3, col: Color, dreh := Vector3.ZERO, oben := 1.0) -> void:
	var b := Basis.from_euler(dreh)
	var p := []
	for y in [-0.5, 0.5]:
		var s := oben if y > 0.0 else 1.0
		for e in [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [-0.5, 0.5]]:
			p.append(m + b * Vector3(e[0] * g.x * s, y * g.y, e[1] * g.z * s))
	viereck(p[4], p[5], p[6], p[7], hell(col, 1.12), m)
	viereck(p[0], p[1], p[2], p[3], hell(col, 0.72), m)
	for i in 4:
		var j := (i + 1) % 4
		viereck(p[i], p[j], p[4 + j], p[4 + i], hell(col, 0.86 + 0.07 * i), m)


static func ring(m: Vector3, r: float, n: int, achse := Vector3.UP, platt := 1.0, dreh := 0.0) -> Array:
	var q := Quaternion(Vector3.UP, achse.normalized()) if achse.normalized().dot(Vector3.UP) > -0.999 else Quaternion(Vector3.RIGHT, PI)
	var out := []
	for i in n:
		var w := TAU * i / n + dreh
		out.append(m + q * Vector3(cos(w) * r, 0, sin(w) * r * platt))
	return out


static func _mitte(r: Array) -> Vector3:
	var m := Vector3.ZERO
	for p in r:
		m += p
	return m / r.size()


func loft(ringe: Array, col: Variant, deckel := true, boden := true) -> void:
	for k in ringe.size() - 1:
		var a: Array = ringe[k]
		var b: Array = ringe[k + 1]
		var m := (_mitte(a) + _mitte(b)) * 0.5
		var c: Color = col[k % col.size()] if col is Array else col
		for i in a.size():
			var j := (i + 1) % a.size()
			viereck(a[i], a[j], b[j], b[i], c, m)
	for e in [[ringe[0], ringe[1], boden, 0], [ringe[-1], ringe[-2], deckel, -1]]:
		if e[2]:
			var m := _mitte(e[0])
			var c: Color = col[e[3]] if col is Array else col
			for i in e[0].size():
				tri(m, e[0][i], e[0][(i + 1) % e[0].size()], c, _mitte(e[1]))


func rohr(pfad: Array, radien: Array, n: int, col: Variant) -> void:
	var r := []
	for i in pfad.size():
		r.append(ring(pfad[i], radien[mini(i, radien.size() - 1)], n, (pfad[mini(i + 1, pfad.size() - 1)] as Vector3) - (pfad[maxi(i - 1, 0)] as Vector3)))
	loft(r, col)


func kugel(m: Vector3, r: float, col: Variant, n := 8, stufen := 5, gr := Vector3.ONE) -> void:
	var ringe := []
	for i in stufen + 1:
		var a := PI * i / stufen - PI / 2
		var q := []
		for p in ring(Vector3(0, sin(a) * r, 0), maxf(cos(a) * r, 0.001), n, Vector3.UP, 1.0, 0.2 * i):
			q.append(m + p * gr)
		ringe.append(q)
	loft(ringe, col, false, false)


## Fläche aus Punkten (x nach vorn, y nach oben) mit Dicke, wie eine Klinge. Die Punkte müssen vom ersten aus alle zu sehen sein
func scheibe(p: Array, dick: float, col: Color, x := 0.0) -> void:
	var m := Vector2.ZERO
	for q in p:
		m += q
	m /= p.size()
	var v := func(q: Vector2, s: float) -> Vector3: return Vector3(x + s * dick * 0.5, q.y, -q.x)
	var innen := Vector3(x, m.y, -m.x)
	for i in p.size():
		var j := (i + 1) % p.size()
		for s in [-1.0, 1.0]:
			tri(v.call(m, s), v.call(p[i], s), v.call(p[j], s), hell(col, 1.0 + 0.06 * s), innen)
		viereck(v.call(p[i], -1.0), v.call(p[j], -1.0), v.call(p[j], 1.0), v.call(p[i], 1.0), hell(col, 0.85), innen)


## Ein anderes Modell verschoben und gedreht dazutun
func dazu(b, xf: Transform3D) -> void:
	for i in b.ecken.size():
		ecken.append(xf * b.ecken[i])
		norm.append((xf.basis * b.norm[i]).normalized())
		farben.append(b.farben[i])


## Auge: weiße Kugel mit Pupille in Blickrichtung
func auge(m: Vector3, r: float, vorn := Vector3.FORWARD) -> void:
	kugel(m, r, f("fbfbf6"), 8, 5)
	kugel(m + vorn * r * 0.62, r * 0.55, f("1b1620"), 7, 4)
	kugel(m + vorn * r * 1.02 + Vector3(r * 0.16, r * 0.2, 0), r * 0.16, f("ffffff", true), 5, 3)


func mesh(nm := "", stoff: Material = null) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = ecken
	a[Mesh.ARRAY_NORMAL] = norm
	a[Mesh.ARRAY_COLOR] = farben
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if stoff:
		me.surface_set_material(0, stoff)
	me.resource_name = nm
	return me
