extends RefCounted
## Runde 216 (Handy): einfache Formen für die Ferne. Ein Haus hat 3000 bis 12 000 Dreiecke, vom anderen Ende des Camps ist jedes davon kleiner als
## ein Bildpunkt. art/fern.py hat Fasen, Winziges und alles, was man von außen nie sieht, weggelassen: ein Drittel bleibt. netze.gd hängt diese Form
## als grobe Stufe an sein Netz, Godot wechselt von allein, sobald der Unterschied kleiner als ein Bildpunkt ist (auch im Schatten).
## Passt ein Modell nicht mehr zur Datei, bleibt es einfach genau.

const DATEI := "res://models/fern.bin"
const KANTEN := [0.045, 0.08]  # so groß (in Metern) ist der Unterschied der beiden Stufen, höchstens ein Bildpunkt darf es sein. "Flüssig": ab 19 und 34 m
const MIX := preload("res://mixfarben.gd")

static var _formen := [{}, {}]  # je Stufe: Modellname -> je Fläche [Ecken der genauen Fläche, Farbe, Orte von, bis, Dreiecke von, bis]
static var _spuren: Array[PackedInt32Array] = []
static var _gelesen := false


static func _lesen() -> void:
	_gelesen = true
	var roh := FileAccess.get_file_as_bytes(DATEI) if FileAccess.file_exists(DATEI) else PackedByteArray()
	if roh.size() < 8:
		return
	roh = roh.slice(4).decompress(roh.decode_u32(0), FileAccess.COMPRESSION_ZSTD)
	var p := 4 + roh.decode_u32(0)
	var kopf: Array = JSON.parse_string(roh.slice(4, p).get_string_from_utf8())
	for i in 4:  # x, y, z in cm, Dreiecke: jeder Wert als Unterschied zum vorigen
		var n := roh.decode_u32(p)
		_spuren.append(roh.slice(p + 4, p + 4 + n).to_int32_array())
		p += 4 + n
	var o := 0
	var d := 0
	for st in 2:
		for name in kopf[st]:
			_formen[st][name] = []
			for k: Array in kopf[st][name]:  # [Ecken der genauen Fläche, r, g, b, Orte, Dreiecks-Ecken]
				_formen[st][name].append([int(k[0]), Color(k[1], k[2], k[3]), o, o + int(k[4]), d, d + int(k[5])])
				o += int(k[4])
				d += int(k[5])


static func hat(mesh: Mesh) -> bool:
	if not _gelesen:
		_lesen()
	return mesh.has_meta("fern") or _formen.any(func(f): return f.has(mesh.resource_name))


## Fläche s der einfachen Form (Stufe 0 oder 1), aufgebaut wie surface_get_arrays, leer = es gibt keine
static func flaeche(mesh: Mesh, s: int, stufe: int) -> Array:
	if not hat(mesh):
		return []
	if mesh.has_meta("fern"):
		return mesh.get_meta("fern")[stufe][s]
	var form: Array = _formen[stufe].get(mesh.resource_name, [])
	if form.size() != mesh.get_surface_count() or form[s][0] != mesh.surface_get_array_len(s):
		return []
	var orte := PackedVector3Array()
	var v := Vector3i.ZERO
	for i in range(form[s][2], form[s][3]):
		v += Vector3i(_spuren[0][i], _spuren[1][i], _spuren[2][i])
		orte.append(Vector3(v) * 0.01)
	var ecken := PackedVector3Array()
	var normalen := PackedVector3Array()
	var idx := PackedInt32Array()
	var hoch := 0
	var ebene := Vector3.ZERO
	var schon := {}  # Ort -> Ecke, solange es in derselben Ebene weitergeht
	var drei := [0, 0, 0]
	for i in range(form[s][4], form[s][5], 3):
		for j in 3:
			drei[j] = hoch - _spuren[3][i + j]
			hoch = maxi(hoch, drei[j] + 1)
		var a := orte[drei[0]]
		var n := (orte[drei[2]] - a).cross(orte[drei[1]] - a).normalized()
		if n.dot(ebene) < 0.99:
			ebene = n
			schon.clear()
		for j in 3:
			var e: int = schon.get(drei[j], -1)
			if e < 0:
				e = ecken.size()
				schon[drei[j]] = e
				ecken.append(orte[drei[j]])
				normalen.append(ebene)
			idx.append(e)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = ecken
	var farben: PackedColorArray = MIX.farben(arr, mesh.get_aabb())
	for i in farben.size():
		farben[i] *= form[s][1]
	arr[Mesh.ARRAY_NORMAL] = normalen
	arr[Mesh.ARRAY_COLOR] = farben
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


## Datei da, Formen kleiner als das Echte und innerhalb seiner Maße
static func selbsttest(main: Node) -> Array:
	if not main.mobile:  # am PC haben die Modelle andere Ecken und keine Fern-Formen
		return []
	var genau: Mesh = main.glb_mesh("res://models/wohnen.glb", "BhHuette")
	if not hat(genau):
		return ["fern: keine Form für ein Haus (%d in der Datei)" % _formen[0].size()]
	var n := 0
	for s in genau.get_surface_count():
		n += genau.surface_get_array_index_len(s)
	var da := 0
	for st in 2:
		var weit := 0
		for s in genau.get_surface_count():
			var fl := flaeche(genau, s, st)
			if fl.is_empty():
				break
			weit += fl[Mesh.ARRAY_INDEX].size()
			for v: Vector3 in fl[Mesh.ARRAY_VERTEX]:
				if not genau.get_aabb().grow(0.15).has_point(v):
					return ["fern: Ecke außerhalb %s" % v]
		if weit > 0:
			da += 1
			if weit > n * 0.6:
				return ["fern: Stufe %d hat %d von %d Ecken" % [st, weit, n]]
	return [] if da else ["fern: Form passt nicht zum Haus"]
