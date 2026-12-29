extends RefCounted
## Bewegliche Figuren für Musikanten, Holzfäller-Duell und Flohmarkt: Holzfäller, Affe, Tukan.
## Alle Figuren schauen nach -Z. bauen() gibt {art, n, k (wippt), kopf, arm_l, arm_r, hand (Hand im Arm-Raum)} zurück.
## Arm-Drehung: rotation.x positiv = Arm nach vorn.

const HOLZ := "res://models/holzfaeller.glb"
const AFFE := "res://models/affe.glb"
const BAND := "res://models/band2.glb"
static var _mats := {}


static func bauen(main: Node, parent: Node3D, art: String, pos := Vector3.ZERO, ry := 0.0, skin := 0, hut := "", look := {}) -> Dictionary:
	if art == "holz" and not look.is_empty():   # Runde 218: ein Spieler, so wie er gerade aussieht (main.look.aussehen)
		return preload("res://figurbau.gd").bauen(main, parent, look, pos, ry)
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	parent.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	var f := {"art": art, "n": n, "k": k, "kopf": null, "arm_l": null, "arm_r": null, "hand": Vector3(0, -0.52, 0)}
	match art:
		"affe":
			for t in ["AffeKoerper", "AffeSchwanz"]:
				_teil(main, k, AFFE, t)
			f["bein_l"] = _teil(main, k, AFFE, "AffeBeinL")
			f["bein_r"] = _teil(main, k, AFFE, "AffeBeinR")
			f.kopf = _teil(main, k, AFFE, "AffeKopf")
			f.arm_l = _teil(main, k, AFFE, "AffeArmL")
			f.arm_r = _teil(main, k, AFFE, "AffeArmR")
			f.hand = Vector3(0, -0.62, 0)
		"tukan":
			f.kopf = _teil(main, k, BAND, "BTukan")
			f.arm_l = _teil(main, k, BAND, "BTukanFluegelL")
			f.arm_r = _teil(main, k, BAND, "BTukanFluegelR")
			f.hand = Vector3(0, -0.36, 0)
		_:
			for t in ["Torso", "LegL", "LegR"]:
				var mi := _teil(main, k, HOLZ, t)
				_faerben(main, mi, skin)
				if t != "Torso":
					f["bein_l" if t == "LegL" else "bein_r"] = mi
			f.kopf = _teil(main, k, HOLZ, "Head")
			f.arm_l = _teil(main, k, HOLZ, "ArmL")
			f.arm_r = _teil(main, k, HOLZ, "ArmR")
			for t in ["kopf", "arm_l", "arm_r"]:
				_faerben(main, f[t], skin)
	if hut != "":
		var h := MeshInstance3D.new()
		h.mesh = main.glb_mesh("res://models/berufe.glb", hut)
		h.position = {"affe": Vector3(0, 0.36, 0), "tukan": Vector3(0, 0.94, 0)}.get(art, Vector3(0, 0.27, 0))
		h.scale = Vector3.ONE * float({"affe": 0.8, "tukan": 0.5}.get(art, 0.95))
		(f.kopf as Node3D).add_child(h)
	return f


static func _teil(main: Node, parent: Node3D, glb: String, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, name)
	mi.position = main.glb_pos(glb, name)
	mi.visibility_range_end = 110.0
	parent.add_child(mi)
	return mi


## Hemd, Mütze und Bart in den Farben von main.SKINS (Materialien nur einmal je Look)
static func _faerben(main: Node, mi: MeshInstance3D, skin: int) -> void:
	var sk: Dictionary = main.SKINS[clampi(skin, 0, main.SKINS.size() - 1)]
	for si in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(si)
		var nm := sm.resource_name if sm else ""
		if not nm in ["Shirt", "Hat", "Beard", "BeardLight"]:
			continue
		var key := "%d%s" % [skin, nm]
		if not _mats.has(key):
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * (4.0 if nm == "Shirt" else 0.5)
			var bart: Color = sk.get("beard", Color(0.42, 0.18, 0.06))
			match nm:
				"Shirt":
					var img := Image.create(4, 4, false, Image.FORMAT_RGB8)
					for x in 4:
						for y in 4:
							img.set_pixel(x, y, sk.a.lerp(Color.WHITE, 0.3) if x == 0 and y == 0 else (sk.b if x == 0 or y == 0 else sk.a))
					m.albedo_texture = ImageTexture.create_from_image(img)
				"Hat":
					m.albedo_color = sk.hat
					m.albedo_texture = load("res://textures/mix_stoff.png")
				_:
					m.albedo_color = bart if nm == "Beard" else bart.lightened(0.18)
					m.albedo_texture = load("res://textures/mix_haar.png")
			_mats[key] = m
		mi.set_surface_override_material(si, _mats[key])


## Teil in eine Hand geben (wandert mit dem Arm mit)
static func in_hand(f: Dictionary, arm: String, teil: Node3D, off := Vector3.ZERO, rot := Vector3.ZERO) -> void:
	(f[arm] as Node3D).add_child(teil)
	teil.position = f.hand + off
	teil.rotation = rot


# ---------------------------------------------------------------- Laufende Beine für Figuren aus einem Stück

## Netz-Name -> [bis zu dieser Höhe reichen die losen Bein-Teile, Drehpunkt, Anzahl Beine]
const BEINE := {"Helfer0": [0.44, 0.4, 2], "Helfer1": [0.13, 0.32, 2], "Helfer2": [0.35, 0.32, 2], "Helfer3": [0.77, 0.68, 2], "Helfer4": [0.22, 0.2, 2],
	"Helfer5": [0.44, 0.38, 2], "Helfer6": [0.83, 0.74, 2], "Katze": [0.19, 0.17, 4], "Pfau": [0.44, 0.42, 2],
	"Lampenopa": [0.54, 0.5, 2], "Herr": [0.63, 0.56, 2], "SkMara": [0.54, 0.48, 2], "SkBruno": [0.6, 0.53, 2], "SkLotte": [0.52, 0.46, 2],
	"Kunde0": [0.64, 0.57, 2], "Kunde1": [0.74, 0.66, 2], "Kunde2": [0.23, 0.45, 2], "Kunde3": [0.43, 0.42, 2], "Kunde4": [0.62, 0.55, 2], "Kunde5": [0.66, 0.58, 2]}
static var _bein_netze := {}  # Name -> [Rumpf-Netz, [Bein-Netze], [Drehpunkte]], einmal je Figur


## Löst die Beine vom Körper und hängt sie drehbar an. Gibt [links, rechts] oder [vorn links, vorn rechts, hinten links, hinten rechts] zurück
static func mit_beinen(mi: MeshInstance3D, name: String) -> Array:
	if not BEINE.has(name) or mi.mesh == null:
		return []
	if not _bein_netze.has(name):
		_bein_netze[name] = _trennen(mi.mesh, BEINE[name])
	var d: Array = _bein_netze[name]
	mi.mesh = d[0]
	var out := []
	for i in d[1].size():
		var b := MeshInstance3D.new()
		b.mesh = d[1][i]
		b.position = d[2][i]
		b.visibility_range_end = mi.visibility_range_end
		mi.add_child(b)
		out.append(b)
	return out


## Ein Schritt: phase läuft weiter, weite 0 = steht. Vier Beine gehen über Kreuz
static func schritt(beine: Array, phase: float, weite: float) -> void:
	for i in beine.size():
		(beine[i] as Node3D).rotation.x = sin(phase) * weite * (1.0 if i == 0 or i == 3 else -1.0)


## So weit sinkt eine Figur beim Sitzen am Boden: kurze Beine wenig, lange viel
static func sitz_tief(beine: Array) -> float:
	return maxf((beine[0] as Node3D).position.y - 0.1, 0.0) if not beine.is_empty() else 0.0


## Lose Teile (nicht verbundene Flächen), die unten auf einer Seite sitzen, sind Beine. So bleibt nirgends ein Loch
static func _trennen(me: Mesh, wie: Array) -> Array:
	var rumpf := ArrayMesh.new()
	var teile := []
	var drehpunkt := []
	for i in int(wie[2]):
		teile.append(ArrayMesh.new())
		drehpunkt.append(Vector3.ZERO)
	var funde := []  # [Fläche, Bein, Ecken]
	var kasten := {}
	for si in me.get_surface_count():
		var arr: Array = preload("res://flaechen.gd").lies(me, si)
		var pt: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pt.size()))
		var eltern := {}
		var wurzel := func(a: Vector3i) -> Vector3i:
			while eltern.get_or_add(a, a) != a:
				a = eltern[a]
			return a
		var ort := func(i: int) -> Vector3i: return Vector3i((pt[i] * 1000.0).round())
		for i in range(0, idx.size(), 3):
			var a: Vector3i = wurzel.call(ort.call(idx[i]))
			eltern[wurzel.call(ort.call(idx[i + 1]))] = a
			eltern[wurzel.call(ort.call(idx[i + 2]))] = wurzel.call(a)
		var box := {}
		for i in idx:
			var w: Vector3i = wurzel.call(ort.call(i))
			box[w] = (box[w] as AABB).expand(pt[i]) if box.has(w) else AABB(pt[i], Vector3.ZERO)
		var je := {-1: PackedInt32Array()}
		for i in range(0, idx.size(), 3):
			var bb: AABB = box[wurzel.call(ort.call(idx[i]))]
			var c := bb.get_center()
			var bein := -1
			if bb.end.y <= float(wie[0]) and bb.position.y < 0.18 and (bb.position.x > 0.0 or bb.end.x < 0.0) and (int(wie[2]) == 4 or c.z < 0.15):
				bein = (0 if c.x < 0.0 else 1) + (2 if int(wie[2]) == 4 and c.z > 0.0 else 0)
				kasten[bein] = (kasten[bein] as AABB).merge(bb) if kasten.has(bein) else bb
			if not je.has(bein):
				je[bein] = PackedInt32Array()
			je[bein].append_array(idx.slice(i, i + 3))
		for bein in je:
			if not (je[bein] as PackedInt32Array).is_empty():
				funde.append([si, bein, arr, je[bein]])
	for bein in kasten:
		var m: Vector3 = (kasten[bein] as AABB).get_center()
		drehpunkt[bein] = Vector3(m.x, float(wie[1]), 0.0 if int(wie[2]) == 2 else m.z)
	for f in funde:
		var ziel: ArrayMesh = rumpf if int(f[1]) < 0 else teile[f[1]]
		var arr: Array = (f[2] as Array).duplicate()
		if int(f[1]) < 0:
			arr[Mesh.ARRAY_INDEX] = f[3]  # alle Ecken bleiben, damit Hut und Rucksack (berufe.koerper) die alte Größe messen
		else:
			arr = _nur(f[2], f[3], drehpunkt[f[1]])
		ziel.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		ziel.surface_set_material(ziel.get_surface_count() - 1, me.surface_get_material(f[0]))
	if me.resource_path != "":  # netze.gd erkennt die Teile wieder und holt ihre Ecken nicht mitten im Spiel aus dem Grafikchip
		rumpf.set_meta("quelle", me.resource_path + "#rumpf")
		for bein in teile.size():
			teile[bein].set_meta("quelle", "%s#%s" % [me.resource_path, bein])
	return [rumpf, teile, drehpunkt]


## Nur die gebrauchten Ecken einer Fläche, um den Drehpunkt verschoben
static func _nur(arr: Array, idx: PackedInt32Array, ab: Vector3) -> Array:
	var neu := {}
	var ni := PackedInt32Array()
	for i in idx:
		ni.append(neu.get_or_add(i, neu.size()))
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var n: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if arr[k] == null or arr[k].is_empty():
			continue
		var je: int = arr[k].size() / n
		var ziel = arr[k].slice(0, 0)
		for i in neu:
			for j in je:
				ziel.append(arr[k][i * je + j] - ab if k == Mesh.ARRAY_VERTEX else arr[k][i * je + j])
		out[k] = ziel
	out[Mesh.ARRAY_INDEX] = ni
	return out


## Selbsttest (aus tierlehre.gd): jede Figur aus BEINE bekommt alle Beine und behält alle Dreiecke
static func pruefen(main: Node) -> Array:
	var e := []
	for name in BEINE:
		var datei: String = {"Katze": "camp2", "Pfau": "tiere", "Lampenopa": "dorf", "Herr": "campleben159"}.get(name, "kunden" if name.begins_with("Kunde") else ("campleben" if name.begins_with("Sk") else "helfer"))
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh("res://models/%s.glb" % datei, name)
		var vorher := mi.mesh.get_faces().size()
		var beine := mit_beinen(mi, name)
		var nachher := mi.mesh.get_faces().size()
		for b in beine:
			var f: int = (b as MeshInstance3D).mesh.get_faces().size()
			nachher += f
			if f == 0:
				e.append("figuren %s: ein Bein ist leer" % name)
		if beine.size() != int(BEINE[name][2]) or nachher != vorher:
			e.append("figuren %s: %d Beine, %d statt %d Ecken" % [name, beine.size(), nachher, vorher])
		mi.free()
	return e
