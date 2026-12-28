extends Node
## Polaroid-Wand: macht aus der Foto-Wand (fotos.gd, unverändert) eine Leine voller Polaroids.
## Jeder Platz der Wand wird ein Polaroid an einer Wäscheklammer: weißer Rahmen, quadratisches Bild, schaukelt leicht im Wind.
## Ein neues Foto kommt braun an die Leine und entwickelt sich langsam, die Leine wackelt. Nachts leuchtet eine Lichterkette.
## Liest nur fotos.rahmen / fotos.liste(), das Foto-Format bleibt wie es ist.

const ENTW_SEK := 9.0
const BILD_B := 0.5
const GLB := "res://models/orte7.glb"

var main: Node
var fk: Node
var node: Node3D            # bleibt null: der Platz gehört der Foto-Wand
const PLATZ := AABB(Vector3.ZERO, Vector3.ZERO)
var headless := DisplayServer.get_name() == "headless"
var haken: Array = []       # je Platz der Aufhänge-Punkt
var lampen: StandardMaterial3D
var schein: OmniLight3D
var neueste := -1
var entw := 0.0
var schwung := 0.0
var acc := 0.0


func bauen() -> void:
	var f: Node = fk.fotos
	if f == null or f.node == null or f.rahmen.is_empty():
		return
	for i in f.rahmen.size():
		var r: Dictionary = f.rahmen[i]
		if not (r.has("quad") and r.has("papier") and r.has("schild") and r.has("pos")):
			return
		var oben: Vector3 = (r.pos as Vector3) + Vector3(0, 0.33, -0.03)
		var h := Node3D.new()
		h.position = oben
		h.rotation.z = [0.05, -0.04, 0.02, -0.06, 0.03][i % 5]
		f.node.add_child(h)
		var pap: MeshInstance3D = r.papier
		pap.mesh = pap.mesh.duplicate()
		(pap.mesh as BoxMesh).size = Vector3(0.56, 0.63, 0.012)
		pap.material_override = fk.mat(Color(0.97, 0.96, 0.92))
		var q: MeshInstance3D = r.quad
		(q.mesh as QuadMesh).size = Vector2(BILD_B, BILD_B * 0.94)
		var m: StandardMaterial3D = r.mat
		m.uv1_scale = Vector3(9.0 / 16.0, 1, 1)  # aus 16:9 die quadratische Mitte
		m.uv1_offset = Vector3(3.5 / 16.0, 0, 0)
		_haengen(pap, h, Vector3(0, -0.315, 0))
		_haengen(q, h, Vector3(0, -0.27, -0.0085))
		_haengen(r.schild, h, Vector3(0, -0.565, -0.0085))
		_haengen(r.idee, h, Vector3(0, -0.27, -0.013))
		var k := MeshInstance3D.new()
		k.mesh = main.glb_mesh(GLB, "Klammer")
		k.position = Vector3(0, 0.0, -0.01)
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(k)
		haken.append(h)
	for z in 3:  # drei Leinen
		fk.kiste(f.node, Vector3(4.4, 0.012, 0.012), Vector3(0, (f.rahmen[z * 4].pos as Vector3).y + 0.33, -0.085), Color(0.85, 0.78, 0.6))
	lampen = StandardMaterial3D.new()
	lampen.albedo_color = Color(1, 0.85, 0.55)
	lampen.emission_enabled = true
	lampen.emission = Color(1, 0.42, 0.09)
	lampen.emission_energy_multiplier = 0.2
	for i in 11:
		var l := MeshInstance3D.new()
		l.mesh = main.glb_mesh(GLB, "Laempchen")
		l.material_override = lampen
		l.position = Vector3(-2.3 + i * 0.46, 2.93 - absf(sin(i * PI * 0.5)) * 0.05, -0.32)
		l.scale = Vector3.ONE * 1.3
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.node.add_child(l)
	schein = OmniLight3D.new()
	schein.light_color = Color(1, 0.78, 0.45)
	schein.omni_range = 5.0
	schein.light_energy = 1.1
	schein.position = Vector3(0, 2.4, -1.4)
	schein.visible = false
	f.node.add_child(schein)


func _haengen(n: Node3D, h: Node3D, p: Vector3) -> void:
	n.get_parent().remove_child(n)
	h.add_child(n)
	n.position = p


func _process(delta: float) -> void:
	if headless or haken.is_empty() or not main.in_game:
		return
	var f: Node = fk.fotos
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		var nacht: bool = main.is_night()
		schein.visible = nacht and fk.nah(f.node, 30.0)
		lampen.emission_energy_multiplier = 1.3 if nacht else 0.2
		var l: Array = f.liste()
		var id := int(l[-1].id) if not l.is_empty() else 0
		if id != neueste:
			if neueste >= 0 and id > 0:
				entw = ENTW_SEK
				schwung = 1.0
			neueste = id
	if not fk.nah(f.node, 25.0):
		return
	schwung = maxf(0.0, schwung - delta * 0.25)
	var zt := Time.get_ticks_msec() * 0.001
	var boe: float = main.welt3.boe if main.welt3 else 0.0
	for i in haken.size():
		haken[i].rotation.x = -0.03 + sin(zt * 1.9 + i * 1.3) * (0.02 + 0.05 * boe + 0.12 * schwung)  # nur nach vorn, nie in die Wand
		haken[i].rotation.x = minf(haken[i].rotation.x, 0.03)
	if entw > 0.0 and f.rahmen[0].mat.albedo_texture != null:  # das neueste hängt oben links
		entw -= delta
		f.rahmen[0].mat.albedo_color = Color(0.2, 0.14, 0.1).lerp(Color.WHITE, clampf(1.0 - entw / ENTW_SEK, 0.0, 1.0))


func target(_pos: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func selbsttest() -> Array:
	return [] if haken.size() == fk.fotos.rahmen.size() else ["polaroid haken %d" % haken.size()]


func innen_check() -> Array:
	return []


func posen() -> void:
	var n: Node3D = fk.fotos.node
	main.shot_posen.append(["polaroid", func():
		for k in 5:  # echte Bilder aus dem Spiel
			main._pose(n.global_transform * Vector3(-4.0 + k * 2.0, 0.5, -9.0), n.global_transform * Vector3(k * 5.0 - 9.0, 1.0, -20.0), -0.1)
			await get_tree().create_timer(0.6).timeout
			fk.fotos.letzte.clear()
			await fk.fotos._ausloesen()
			await get_tree().create_timer(0.4).timeout
		main._pose(n.global_transform * Vector3(0, 0.5, -3.4), n.global_transform * Vector3(0, 1.75, 0), 0.0)])
	main.shot_posen.append(["polaroid_nacht", func():
		main.day_time = 0.95
		entw = 5.0
		acc = 0.0])
