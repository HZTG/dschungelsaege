extends RefCounted
## Kaugummi: auf Steam das, was in der Fassung der Freunde rauchen.gd malt (plattform.harmlos). Ablauf, Zeiten und Netz bleiben in rauchen.gd:
## anzünden = reinstecken und kauen, ziehen = Blase aufpusten (halten = riesig), ausatmen = Blase schwebt weg und platzt, husten = sie platzt im Bart.

const FARBE := {"zigarette": Color(0.45, 0.95, 0.85, 0.82), "joint": Color(1.0, 0.6, 0.8, 0.82), "zigarre": Color(1.0, 0.45, 0.7, 0.85)}
const GROSS := {"zigarette": 0.17, "joint": 0.24, "zigarre": 0.38}
const TON := {"feuerzeug": "biss", "ziehen": "pusten", "pusten": "", "husten": "", "zisch": ""}   # Klänge, die es schon gibt
const SPRUCH := ["PLOPP! Mitten in den Bart.", "PLOPP! Klebt.", "PLOPP! Alles gut.", "PLOPP! Mein Bart ist jetzt rosa."]
const FLUG := 2.6

var main: Node
var stoff := {}      # Sorte -> Material
var kugel: SphereMesh


func setup(m: Node) -> void:
	main = m
	kugel = SphereMesh.new()
	kugel.radius = 1.0
	kugel.height = 2.0
	kugel.radial_segments = 20
	kugel.rings = 12
	for k in FARBE:
		var s := StandardMaterial3D.new()
		s.albedo_color = FARBE[k]
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.roughness = 0.15
		s.rim_enabled = true
		s.rim = 0.7
		s.emission_enabled = true
		s.emission = Color(FARBE[k], 1.0) * 0.18
		stoff[k] = s


func _kugel(an: Node) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	b.mesh = kugel
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.visible = false
	an.add_child(b)
	return b


func bauen(p: Node3D) -> Dictionary:
	var halter := Node3D.new()
	halter.top_level = true
	p.add_child(halter)
	var frei := []
	for i in 2:
		frei.append({"n": _kugel(halter), "t": 9.0, "v": Vector3.ZERO, "r": 0.1})
	return {"b": _kugel(p.model), "ego": null, "frei": frei, "i": 0, "ort": Vector3.ZERO, "vor": Vector3.FORWARD, "r": 0.0}


func ton(name: String) -> String:
	return TON.get(name, name)


## Die Blase löst sich und schwebt davon
func los(d: Dictionary) -> void:
	var g: Dictionary = d.gum
	if d.ph != "puste" or d.husten or g.r < 0.02:
		return
	var f: Dictionary = g.frei[g.i]
	g.i = 1 - int(g.i)
	f.t = 0.0
	f.r = g.r
	f.v = g.vor * 0.9 + Vector3(0, 0.35, 0)
	f.n.position = g.ort
	f.n.material_override = stoff[d.k]
	f.n.visible = true
	main.play_sfx("wusch", g.ort, -14.0, 1.6)
	g.r = 0.0


func platzt(ort: Vector3, k: String, laut: float) -> void:
	main.play_sfx("pop", ort, laut, 0.7)
	main.chips(ort, Color(FARBE[k], 1.0), 14)


func im_bart(d: Dictionary) -> void:
	platzt(d.gum.ort, d.k, 2.0)
	d.gum.r = 0.0
	main.float_text(d.p.global_position + Vector3(0, 2.6, 0), SPRUCH.pick_random(), Color(1.0, 0.75, 0.88), 56)


func tick(d: Dictionary, delta: float) -> void:
	var g: Dictionary = d.gum
	var p = d.p
	var t: float = d.t
	match str(d.ph) if d.an else "":
		"zug":
			g.r = maxf(0.02, GROSS[d.k] * smoothstep(0.1, 2.1, t))
		"puste":
			if t > 0.7:
				g.r = 0.0
		_:
			g.r = 0.0
	stoff.joint.albedo_color = Color.from_hsv(fmod(Time.get_ticks_msec() * 0.00025, 1.0), 0.45, 1.0, 0.82)   # Regenbogen
	var ich: bool = p.cam != null and p.first_person
	var kopf: Transform3D = p.head.transform
	if d.an and d.ph in ["zuend", "hand"] and not ich and (d.ph == "zuend" or fmod(Time.get_ticks_msec() * 0.001, 5.0) < 1.4):
		p.head.rotation.x = -0.05 + 0.05 * sin(Time.get_ticks_msec() * 0.014)   # kauen
	var wackel := 1.0 + 0.05 * sin(t * 11.0)
	g.b.visible = g.r > 0.0 and not ich
	var mund: Vector3 = kopf * Vector3(0.0, -0.147, -0.37)
	var vor: Vector3 = (kopf.basis * Vector3(0, -0.05, -1)).normalized()
	if g.b.visible:
		g.b.material_override = stoff[d.k]
		g.b.position = mund + vor * g.r * 0.92
		g.b.scale = Vector3(g.r * wackel, g.r / wackel, g.r)
	if ich:
		if g.ego == null or not is_instance_valid(g.ego) or g.ego.get_parent() != p.cam:
			g.ego = _kugel(p.cam)
		g.ego.visible = g.r > 0.0 and main.overlay_kind == ""
		var r: float = g.r * 0.75
		g.ego.material_override = stoff[d.k]
		g.ego.position = Vector3(0, -0.2 - r * 0.35, -0.42 - r)
		g.ego.scale = Vector3(r * wackel, r / wackel, r)
		if g.r > 0.0:
			g.ort = p.cam.global_transform * g.ego.position
			g.vor = -p.cam.global_basis.z
	elif g.r > 0.0:
		g.ort = p.model.global_transform * g.b.position
		g.vor = -p.model.global_basis.z
	for f in g.frei:
		if f.t > FLUG:
			continue
		f.t += delta
		f.v = f.v * exp(-delta * 1.1) + Vector3(0, 0.25 * delta, 0)
		f.n.position += f.v * delta + Vector3(sin(f.t * 3.0) * 0.12 * delta, 0, 0)
		var w := 1.0 + 0.07 * sin(f.t * 8.0)
		f.n.scale = Vector3(f.r * w, f.r / w, f.r * w)
		if f.t > FLUG:
			f.n.visible = false
			platzt(f.n.position, d.k, -4.0)
