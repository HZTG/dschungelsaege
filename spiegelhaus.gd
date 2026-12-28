extends "res://spaetbau.gd"
## Update 199, ab Zone 20: das Spiegel-Haus. In fünf Spiegeln steht man lang, dick, winzig, platt oder wie Pudding da, das Spiegelbild macht
## jede Bewegung mit. Mit [E] nimmt man die Form aus dem Spiegel mit hinaus und läuft eine Minute so durchs Camp, alle sehen es.

const ABST := 1.9
const GLAS := -0.55
const SEK := 60.0
## [Name, Größe]. Der letzte Spiegel wabbelt.
const FORMEN := [["lang", Vector3(0.62, 1.75, 0.62)], ["dick", Vector3(1.9, 0.72, 1.9)], ["winzig", Vector3(0.42, 0.42, 0.42)], ["platt", Vector3(1.7, 1.05, 0.2)], ["wie Pudding", Vector3.ONE]]

var formen := {}              # Spieler -> [Spiegel, Sekunden]
var bild: Node3D              # mein Spiegelbild
var paare: Array = []         # [Teil von mir, Teil im Spiegel]
var bild_von: Node3D


func _init() -> void:
	z = -34
	ab = 20
	plaetze = 0
	titel = "Spiegel-Haus"
	neu_text = "Stell dich davor und lach über dich selbst!"
	icon = "sb_spiegel"
	PLATZ = AABB(Vector3(-5.1, 0.1, -2.1), Vector3(10.2, 4.6, 4.2))


func _ort() -> void:
	ding("SpiegelHaus")
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.7, 0.88, 1.0, 0.16)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.metallic = 0.4
	gm.roughness = 0.1
	var qm := QuadMesh.new()
	qm.size = Vector2(1.6, 2.4)
	for i in FORMEN.size():
		var g := MeshInstance3D.new()
		g.mesh = qm
		g.material_override = gm
		g.position = Vector3(spiegel_x(i), 1.85, GLAS)
		g.rotation.y = PI
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(g)
	kiste(Vector3(9.9, 3.4, 2.0), Vector3(0, 1.7, 0.42))
	schild("SPIEGEL-HAUS", Vector3(0, 3.62, -0.96), 44, Color(0.28, 0.16, 0.07)).rotation.x = 0.5


## Von vorn gesehen steht der erste Spiegel links
static func spiegel_x(i: int) -> float:
	return (2 - i) * ABST


static func form_von(i: int, t_: float) -> Vector3:
	if i == FORMEN.size() - 1:
		return Vector3(1.0 + 0.28 * sin(t_ * 5.0), 1.0 - 0.24 * sin(t_ * 5.0), 1.0 + 0.28 * sin(t_ * 5.0 + 0.8))
	return FORMEN[i][1]


## Vor welchem Spiegel steht p (lokal)? -1 = vor keinem
static func davor(p: Vector3) -> int:
	if p.z > GLAS or p.z < -4.2 or absf(p.x) > ABST * 2.5:
		return -1
	return clampi(roundi(2.0 - p.x / ABST), 0, FORMEN.size() - 1)


func lauf(delta: float) -> void:
	for s in formen.keys():
		var p: Node3D = main._player(s)
		formen[s][1] -= delta
		if p == null or formen[s][1] <= 0.0:
			formen.erase(s)
			if p:
				p.form = Vector3.ONE
				if s == main._my_id():
					main.notify_local("Du siehst wieder ganz normal aus.")
			continue
		p.form = form_von(formen[s][0], uhr)


func _nah(_delta: float) -> void:
	var lp: Node3D = main.local_player
	var l: Vector3 = node.global_transform.affine_inverse() * lp.global_position
	var i := davor(l)
	if i < 0 or not in_der_naehe(9.0):
		if bild:
			bild.visible = false
		return
	if bild == null or bild_von != lp:
		_bild_bauen(lp)
	bild.visible = true
	var m: Node3D = lp.model
	# gespiegelt an der Glasfläche. Weiter weg als die Nische tief ist, rückt das Bild zusammen
	var tief := clampf((GLAS - l.z) * 0.5, 0.35, 1.2)
	bild.position = Vector3(clampf(l.x, spiegel_x(i) - 0.45, spiegel_x(i) + 0.45), 0.08 + maxf(0.0, l.y - 0.1), GLAS + tief)
	var dreh := (node.global_basis.inverse() * m.global_basis).get_euler().y
	bild.basis = Basis(Vector3.UP, PI - dreh)
	bild.scale = form_von(i, uhr) * 0.95
	for p in paare:
		if is_instance_valid(p[0]):
			p[1].transform = p[0].transform
			p[1].visible = p[0].visible


func _bild_bauen(lp: Node3D) -> void:
	if bild:
		bild.queue_free()
	bild_von = lp
	paare = []
	bild = Node3D.new()
	node.add_child(bild)
	_kopie(lp.model, bild)


## Nur Knoten und Netze, keine Skripte, Lichter oder Schilder
func _kopie(von: Node3D, nach: Node3D) -> void:
	for c in von.get_children():
		if not c is Node3D or c is Light3D or c is Label3D or c is CPUParticles3D or c is CollisionObject3D:
			continue
		var n: Node3D = Node3D.new()
		if c is MeshInstance3D:
			n = MeshInstance3D.new()
			n.mesh = c.mesh
			n.material_override = c.material_override
			for k in c.get_surface_override_material_count():
				n.set_surface_override_material(k, c.get_surface_override_material(k))
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nach.add_child(n)
		paare.append([c, n])
		_kopie(c, n)


# ---------------------------------------------------------------- Host

func wunsch(s: int, was: String, i: int) -> void:
	if was == "form" and i >= 0 and i < FORMEN.size():
		fx.rpc("form", [s, i])
	elif was == "normal" and formen.has(s):
		fx.rpc("normal", [s])


func passiert(was: String, d: Array) -> void:
	var s := int(d[0])
	var p: Node3D = main._player(s)
	if was == "form":
		formen[s] = [int(d[1]), SEK]
	else:
		formen[s] = [0, 0.0]
	if p and not headless:
		main.play_sfx("boing", p.global_position, 0.0, 0.8 + 0.12 * (int(d[1]) if d.size() > 1 else 3))
		main.chips(p.global_position + Vector3(0, 1.2, 0), Color(0.7, 0.9, 1.0), 18)


func stand() -> Array:
	return [formen]


func setze(d: Array) -> void:
	for s in formen.keys():
		if not d[0].has(s) and main._player(s):
			main._player(s).form = Vector3.ONE
	formen = d[0].duplicate(true)


func target(_p: Vector3) -> Array:
	if not steht():
		return []
	var i := im_blick(range(FORMEN.size()).map(func(k): return [Vector3(spiegel_x(k), 1.7, GLAS), 3.6, 0.7]))
	if i < 0:
		return []
	var ich: Array = formen.get(main._my_id(), [-1, 0.0])
	return ["normal"] if ich[0] == i else ["form", i]


func prompt(p: Array) -> String:
	return "[E] Wieder normal werden" if p[0] == "normal" else tr("[E] So bleiben: %s") % tr(FORMEN[p[1]][0])


func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	_davor(func():
		req("form", 1)
		req("form", 99))
	lauf(0.1)
	if formen.get(1, [-1])[0] != 1 or lp.form != FORMEN[1][1]:
		f.append("spiegelhaus Form %s" % [formen])
	_davor(func(): req("normal", 0))
	lauf(0.1)
	if not formen.is_empty() or lp.form != Vector3.ONE:
		f.append("spiegelhaus bleibt verformt")
	for i in FORMEN.size():
		if davor(Vector3(spiegel_x(i), 0, -1.8)) != i:
			f.append("spiegelhaus Platz %d" % i)
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("sb_spiegel", Vector3(1.5, 0.5, -9.0), Vector3(0, 1.9, 0), 0.06)
	for i in [0, 1, 4]:
		pose("sb_spiegel_%d" % i, Vector3(spiegel_x(i), 0.5, -2.9), Vector3(spiegel_x(i), 1.5, 0), 0.0)
