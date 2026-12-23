extends Node3D
## Update 172 Waldbahn, das Bild dazu: Lok mit Rädern und Stange, Rauch, Klang, der heizende Affe, Holz auf dem Wagen, Bahnhöfe (bahn.gd rechnet)

const T := preload("res://bahn_trasse.gd")
const Figuren := preload("res://figuren.gd")
const NAH := 170.0
const WAGEN_ART := ["Lok", "Tender", "Personenwagen", "Holzwagen"]
## Räder: [Name, halber Abstand der Räder, Achsen z, Radius]
const RAEDER := [["LokRad", 0.62, [-0.62, 0.62], 0.5], ["WagenRad", 0.62, [-0.8, 0.8], 0.36], ["WagenRad", 0.62, [-1.35, 1.35], 0.36], ["WagenRad", 0.62, [-1.45, 1.45], 0.36]]
const SCHIENE_Y := 0.32
const SCHLOT := Vector3(0, 3.75, -1.62)
const OFEN := Vector3(0, 1.5, 0.95)

var b: Node                     # bahn.gd
var main: Node
var headless := DisplayServer.get_name() == "headless"
var wagen: Array[Node3D] = []
var koerper: Array = []
var raeder: Array = []          # [Knoten, Radius]
var stangen: Array = []
var dreh := 0.0
var dreh_puff := 0.0
var affe := {}
var schaufel: MeshInstance3D
var schaufel_t := 9.0
var schaufel_x := 0.1
var schaufler := -1
var affe_t := 0.0
var pfiff_t := 9.0
var staemme: Array = []
var staemme_n := -1
var rauch: CPUParticles3D
var rauch_an := false           # Kontrollbilder
var dampf_weiss: CPUParticles3D
var glut: OmniLight3D
var lampe: SpotLight3D
var uhr := 0.0
var ladung_t := 0.0


func teil(name: String, eltern: Node, pos := Vector3.ZERO, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(b.GLB, name)
	mi.position = pos
	mi.rotation.y = ry
	mi.visibility_range_end = 220.0
	eltern.add_child(mi)
	return mi


func kiste(gr: Vector3, pos: Vector3, eltern: Node, rx := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	_form(sb, gr, pos, rx)
	eltern.add_child(sb)
	return sb


func _form(k: PhysicsBody3D, gr: Vector3, pos: Vector3, rx := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = gr
	cs.shape = bx
	cs.position = pos
	cs.rotation.x = rx
	k.add_child(cs)


func bauen() -> void:
	for i in 4:
		var w := Node3D.new()
		w.name = WAGEN_ART[i]
		add_child(w)
		wagen.append(w)
		teil(WAGEN_ART[i], w)
		var r: Array = RAEDER[i]
		for z in r[2]:
			for x in [-1.0, 1.0]:
				raeder.append([teil(r[0], w, Vector3(x * r[1], SCHIENE_Y + r[3], z)), r[3]])
		var k := AnimatableBody3D.new()
		k.sync_to_physics = false
		w.add_child(k)
		_form(k, [Vector3(1.9, 1.9, 4.4), Vector3(1.8, 1.5, 2.8), Vector3(1.95, 1.2, 4.2), Vector3(1.95, 1.2, 4.4)][i], [Vector3(0, 1.4, 0), Vector3(0, 1.2, 0), Vector3(0, 0.95, 0), Vector3(0, 0.95, 0)][i])
		koerper.append(k)
	for x in [-1.0, 1.0]:
		stangen.append(teil("Stange", wagen[0], Vector3(x * 0.78, SCHIENE_Y + 0.5, 0)))
	setze_aktiv(false)
	if headless:
		return
	schaufel = teil("Schaufel", wagen[1], Vector3(0.75, 1.1, -0.2))
	for k in 12:  # Stämme der Länge nach: 5, 4, 3
		var lage := 0 if k < 5 else (1 if k < 9 else 2)
		var anz: int = 5 - lage
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		l.rotation.x = PI / 2
		l.scale = Vector3(0.72, 2.5, 0.72)
		l.position = Vector3((k - [0, 5, 9][lage] - (anz - 1) * 0.5) * 0.36, 1.22 + lage * 0.31, 0)
		l.visible = false
		wagen[3].add_child(l)
		staemme.append(l)
	affe = Figuren.bauen(main, wagen[0], "affe", Vector3(0.42, 1.13, 1.55), 0.0, 0, "Hut_koehler")
	rauch = _wolken(SCHLOT, 34, 2.6, 2.4, Color(0.9, 0.9, 0.9))
	dampf_weiss = _wolken(Vector3(0, 0.8, -1.6), 26, 1.1, 0.8, Color.WHITE)
	dampf_weiss.one_shot = true
	dampf_weiss.explosiveness = 0.7
	dampf_weiss.direction = Vector3(1, 0.1, 0)
	dampf_weiss.spread = 180.0
	dampf_weiss.flatness = 0.9
	dampf_weiss.initial_velocity_min = 2.0
	dampf_weiss.initial_velocity_max = 3.4
	glut = OmniLight3D.new()
	glut.light_color = Color(1.0, 0.5, 0.15)
	glut.omni_range = 3.2
	glut.position = OFEN + Vector3(0, 0, 0.5)
	wagen[0].add_child(glut)
	lampe = SpotLight3D.new()
	lampe.light_color = Color(1.0, 0.85, 0.55)
	lampe.spot_range = 26.0
	lampe.spot_angle = 32.0
	lampe.light_energy = 5.0
	lampe.position = Vector3(0, 2.74, -2.4)
	wagen[0].add_child(lampe)
	_klaenge()


## Dicke, eckige Wolken
func _wolken(pos: Vector3, menge: int, zeit: float, gross: float, c: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.32
	m.height = 0.6
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.vertex_color_use_as_albedo = true
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.material = mat
	p.mesh = m
	p.amount = menge
	p.lifetime = zeit
	p.local_coords = false
	p.emitting = false
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0, 0.5, 0)
	p.initial_velocity_min = 1.8
	p.initial_velocity_max = 2.8
	p.damping_min = 0.6
	p.damping_max = 1.0
	p.angular_velocity_min = -60.0
	p.angular_velocity_max = 60.0
	p.scale_amount_min = gross * 0.7
	p.scale_amount_max = gross
	var k := Curve.new()
	k.max_value = 1.0
	k.add_point(Vector2(0, 0.25))
	k.add_point(Vector2(0.35, 0.8))
	k.add_point(Vector2(0.7, 1.0))
	k.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = k
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	p.set_meta("perf", true)
	wagen[0].add_child(p)
	return p


func _klaenge() -> void:
	var rate := 22050
	var a := PackedFloat32Array()
	a.resize(int(rate * 0.16))
	var tief := 0.0
	for i in a.size():
		var t := float(i) / rate
		tief = lerpf(tief, randf_range(-1.0, 1.0), 0.22)
		a[i] = tief * minf(1.0, t * 90.0) * exp(-t * 19.0) * 1.3
	main.sfx["bahn_puff"] = main._wav(a, rate)
	var z := PackedFloat32Array()
	z.resize(int(rate * 1.1))
	for i in z.size():
		var t := float(i) / rate
		z[i] = randf_range(-1.0, 1.0) * minf(1.0, t * 12.0) * exp(-t * 3.2) * 0.35
	main.sfx["bahn_zisch"] = main._wav(z, rate)
	var w := PackedFloat32Array()
	w.resize(int(rate * 1.15))
	for i in w.size():  # drei Pfeifen zusammen, rutschen beim Anblasen hoch
		var t := float(i) / rate
		var env := minf(1.0, t * 14.0) * minf(1.0, (1.15 - t) * 6.0) * (0.72 if t > 0.32 and t < 0.4 else 1.0)
		var f := 1.0 - 0.06 * exp(-t * 16.0)
		var y := 0.0
		for g in [466.2, 587.3, 698.5]:
			y += sin(TAU * g * f * t + 0.25 * sin(TAU * 5.0 * t)) * 0.2 + sin(TAU * g * 2.0 * f * t) * 0.05
		w[i] = (y + randf_range(-0.05, 0.05)) * env * 0.8
	main.sfx["bahn_pfiff"] = main._wav(w, rate)


## Ohne Strecke kein Zug: auch keine unsichtbaren Kisten im Wald
func setze_aktiv(an: bool) -> void:
	for k in koerper:
		k.collision_layer = 1 if an else 0


# ---------------------------------------------------------------- Bewegen

func wagen_xf(i: int) -> Transform3D:
	return wagen[i].global_transform


func stellen(delta: float) -> void:
	for i in 4:
		var m: float = b.s - b.WAGEN[i]
		var h: float = RAEDER[i][2][1]
		var vorn: Vector3 = T.lage(m + h, b.n).origin
		var hinten: Vector3 = T.lage(m - h, b.n).origin
		var r := vorn - hinten
		wagen[i].global_transform = Transform3D(Basis(Vector3.UP, atan2(-r.x, -r.z)), (vorn + hinten) * 0.5)
	if headless or main.local_player == null or not is_instance_valid(main.local_player):
		return
	var weit: float = main.local_player.global_position.distance_to(wagen[1].global_position)
	if visible != (weit < NAH):
		visible = weit < NAH
	if not visible:
		rauch.emitting = false
		return
	uhr += delta
	_raeder(delta, weit)
	_leben(delta)


func _raeder(delta: float, weit: float) -> void:
	dreh += b.v * delta
	for r in raeder:
		(r[0] as Node3D).rotation.x = -dreh / r[1]
	var w := -dreh / 0.5
	for i in 2:
		var st: Node3D = stangen[i]
		st.position.y = SCHIENE_Y + 0.5 + cos(w + i * PI * 0.5) * 0.26
		st.position.z = sin(w + i * PI * 0.5) * 0.26
	# schnaufen: vier Stöße je Umdrehung wären ein Rattern, zwei klingen nach kleiner Lok
	dreh_puff += b.v * delta
	if dreh_puff > PI * 0.5:
		dreh_puff = fmod(dreh_puff, PI * 0.5)
		if weit < 75.0:
			main.play_sfx("bahn_puff", wagen[0].to_global(SCHLOT), -3.0, 0.8 + 0.3 * b.dampf)
	wagen[0].position.y += absf(sin(w)) * 0.012 * minf(1.0, b.v)
	rauch.emitting = b.v > 0.3 or rauch_an or fmod(uhr, 3.0) < 1.0
	rauch.speed_scale = 0.8 + b.v * 0.05
	rauch.color = Color(1, 1, 1).lerp(Color(0.5, 0.5, 0.53), b.dampf * 0.8)


func _leben(delta: float) -> void:
	var nacht: bool = main.is_night()
	lampe.visible = nacht
	glut.light_energy = 0.4 + b.dampf * 1.6 + 0.25 * sin(uhr * 13.0) + (2.5 if schaufel_t < 0.9 and schaufel_t > 0.5 else 0.0)
	schaufel_t += delta
	pfiff_t += delta
	affe_t -= delta
	if affe_t <= 0.0:  # der Affe heizt, solange ihm keiner die Schaufel wegnimmt
		affe_t = 5.0
		if b.v > 0.5 and schaufel_t > 6.0:
			kohle()
	# Schaufel: von der Kohle hinten zum Ofen vorn
	if schaufel_t < 1.0:
		var u := smoothstep(0.15, 0.6, schaufel_t) - smoothstep(0.75, 1.0, schaufel_t)
		schaufel.position = Vector3(schaufel_x, 1.95, 0.1).lerp(Vector3(schaufel_x * 0.5, 1.85, -2.05), u)
		schaufel.rotation = Vector3(lerpf(0.7, -1.9, u), 0, 0)
	else:
		schaufel.position = Vector3(0.72, 1.12, -0.06)
		schaufel.rotation = Vector3(0.12, 0, -0.08)
	var hub := 0.0
	if schaufel_t < 1.0:
		var p = main._player(b.plaetze.get(schaufler, 0))
		if p:
			for arm in [p.arm_l, p.arm_r]:
				arm.rotation.x = 0.7 + 0.9 * sin(schaufel_t * PI)
		else:
			hub = sin(schaufel_t * PI)
	affe.kopf.rotation = Vector3(0.1 * sin(uhr * 1.7), 0.35 * sin(uhr * 0.8), 0)
	affe.arm_r.rotation.x = 0.4 + hub * 1.4 + 0.15 * sin(uhr * 2.0)
	affe.arm_l.rotation.x = 2.7 if pfiff_t < 0.9 else 0.4 + 0.12 * sin(uhr * 2.3)  # zieht an der Pfeife
	(affe.k as Node3D).rotation.y = PI * hub * 0.9
	(affe.k as Node3D).position.y = 0.03 * absf(sin(uhr * (3.0 + b.v * 0.4))) * minf(1.0, b.v)
	ladung_t -= delta
	if ladung_t <= 0.0:
		ladung_t = 0.3
		var k := ceili(float(b.ladung()) / b.KAP * staemme.size())
		if k != staemme_n:
			staemme_n = k
			for i in staemme.size():
				staemme[i].visible = i < k


## platz: wer schaufelt (bahn.PLAETZE), -1 = der Affe
func kohle(platz := -1) -> void:
	if headless or not visible:
		return
	schaufel_t = 0.0
	schaufel_x = [-0.15, -0.2, 0.2][platz] if platz >= 0 else 0.1
	schaufler = platz
	main.play_sfx("klack", wagen[1].global_position + Vector3(0, 1.5, 0), -10.0, 0.6)
	await get_tree().create_timer(0.55).timeout
	main.chips(wagen[0].to_global(OFEN), Color(0.12, 0.12, 0.14), 6)
	main.play_sfx("bahn_puff", wagen[0].to_global(OFEN), 0.0, 0.55)


func pfiff() -> void:
	if headless or not visible:
		return
	pfiff_t = 0.0
	main.play_sfx("bahn_pfiff", wagen[0].to_global(SCHLOT), 3.0, 1.0)
	dampf_weiss.position = Vector3(0, 3.0, -0.6)
	dampf_weiss.restart()


func zischen() -> void:
	if headless or not visible:
		return
	main.play_sfx("bahn_zisch", wagen[0].global_position + Vector3(0, 1, 0), 0.0, 1.0)
	dampf_weiss.position = Vector3(0, 0.8, -1.6)
	dampf_weiss.restart()


# ---------------------------------------------------------------- Bahnhöfe

func bahnhof(i: int) -> Node3D:
	var o := Node3D.new()
	o.name = "Bahnhof%d" % i
	main.add_child(o)
	o.global_transform = T.bahnhof(i)
	teil("Bahnsteig", o)
	kiste(Vector3(2.4, 0.46, 11.0), Vector3(2.5, 0.23, 0), o)
	for sz in [-1.0, 1.0]:  # Rampe statt Stufe
		kiste(Vector3(2.0, 0.1, 1.5), Vector3(2.5, 0.2, sz * 6.0), o, sz * 0.32)
	for z in [-2.4, 0.0, 2.4]:
		kiste(Vector3(0.25, 3.0, 0.25), Vector3(3.3, 1.5, z), o)
	teil("GlockenPfahl", o, Vector3(1.75, 0.46, 3.9))
	var g := teil("Glocke", o, Vector3(1.75, 2.72, 3.5))
	g.name = "Glocke"
	var t := teil("Namensschild", o, Vector3(3.35, 0.46, -4.3), PI / 2.0)
	var l: Label3D = b.d.insel.schild(t, 30)
	l.position = Vector3(0, 2.0, -0.12)
	l.text = "CAMP" if i == 0 else tr("ZONE %d" % T.LAGER[i - 1])
	if i == 0:
		teil("Wasserturm", o, T.TURM, -PI / 2.0)
		kiste(Vector3(1.9, 5.0, 1.9), T.TURM + Vector3(0, 2.5, 0), o)
	return o


func laeuten(o: Node3D) -> void:
	if headless:
		return
	var g: Node3D = o.get_node("Glocke")
	main.play_sfx("bell", g.global_position, 0.0, 1.2)
	var tw := g.create_tween()
	for k in 6:
		tw.tween_property(g, "rotation:z", 0.5 * pow(0.7, k) * (1.0 if k % 2 == 0 else -1.0), 0.16)
	tw.tween_property(g, "rotation:z", 0.0, 0.16)
