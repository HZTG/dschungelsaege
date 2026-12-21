extends RefCounted
## Bewegliche Figuren für Musikanten, Holzfäller-Duell und Flohmarkt: Holzfäller, Affe, Frosch, Tukan.
## Alle Figuren schauen nach -Z. bauen() gibt {art, n, k (wippt), kopf, arm_l, arm_r, hand (Hand im Arm-Raum)} zurück.
## Arm-Drehung: rotation.x positiv = Arm nach vorn.

const HOLZ := "res://models/holzfaeller.glb"
const AFFE := "res://models/affe.glb"
const BAND := "res://models/band2.glb"
static var _mats := {}


static func bauen(main: Node, parent: Node3D, art: String, pos := Vector3.ZERO, ry := 0.0, skin := 0, hut := "") -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	parent.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	var f := {"art": art, "n": n, "k": k, "kopf": null, "arm_l": null, "arm_r": null, "hand": Vector3(0, -0.52, 0)}
	match art:
		"affe":
			for t in ["AffeKoerper", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:
				_teil(main, k, AFFE, t)
			f.kopf = _teil(main, k, AFFE, "AffeKopf")
			f.arm_l = _teil(main, k, AFFE, "AffeArmL")
			f.arm_r = _teil(main, k, AFFE, "AffeArmR")
			f.hand = Vector3(0, -0.62, 0)
		"frosch":
			f.kopf = _teil(main, k, BAND, "Frosch")
			f.arm_l = _teil(main, k, BAND, "FroschArmL")
			f.arm_r = _teil(main, k, BAND, "FroschArmR")
			f.hand = Vector3(0, 0, -0.42)
		"tukan":
			f.kopf = _teil(main, k, BAND, "BTukan")
			f.arm_l = _teil(main, k, BAND, "BTukanFluegelL")
			f.arm_r = _teil(main, k, BAND, "BTukanFluegelR")
			f.hand = Vector3(0, -0.36, 0)
		_:
			for t in ["Torso", "LegL", "LegR"]:
				_faerben(main, _teil(main, k, HOLZ, t), skin)
			f.kopf = _teil(main, k, HOLZ, "Head")
			f.arm_l = _teil(main, k, HOLZ, "ArmL")
			f.arm_r = _teil(main, k, HOLZ, "ArmR")
			for t in ["kopf", "arm_l", "arm_r"]:
				_faerben(main, f[t], skin)
	if hut != "":
		var h := MeshInstance3D.new()
		h.mesh = main.glb_mesh("res://models/berufe.glb", hut)
		h.position = {"affe": Vector3(0, 0.45, 0), "frosch": Vector3(0, 1.12, 0), "tukan": Vector3(0, 0.94, 0)}.get(art, Vector3(0, 0.42, 0))
		h.scale = Vector3.ONE * float({"affe": 0.8, "frosch": 0.75, "tukan": 0.5}.get(art, 0.95))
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
