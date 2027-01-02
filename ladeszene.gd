extends SubViewportContainer
## Update 225: hinter dem Ladebild spielt eine kleine Szene aus dem Camp statt eines stillen Bilds (menues.ladebild). Eigene kleine Welt,
## keine Kollision, keine Schatten: sie kostet fast nichts und läuft auch, während die große Welt noch gebaut wird.
## Drei Szenen, jede wird immer wieder von vorn gespielt: ein Affe klaut die Mütze, ein Baum fällt falsch, das Kapi schläft überall.

const Figuren := preload("res://figuren.gd")
const Rauch := preload("res://rauch.gd")
const SZENEN := ["_muetze", "_baum", "_kapi"]
const LAENGE := [8.0, 7.5, 9.0]
const DUNST := Color(0.3, 0.46, 0.43)

var main: Node
var nr := 0
var t := 0.0
var welt: Node3D
var kam: Camera3D
var ich := {}
var affe := {}
var dinge := {}


## zu früh (noch kein Spieler): das Start-Aussehen
static func neu(m: Node, parent: Node, welche := -1) -> SubViewportContainer:
	var s: SubViewportContainer = (load("res://ladeszene.gd") as GDScript).new()
	s.main = m
	s.nr = welche if welche >= 0 else randi() % SZENEN.size()
	s.stretch = true
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(s)
	s._bauen()
	return s


func _bauen() -> void:
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_2X
	add_child(sv)
	welt = Node3D.new()
	sv.add_child(welt)
	kam = Camera3D.new()
	kam.fov = 38.0
	welt.add_child(kam)
	kam.look_at_from_position(Vector3(0.0, 2.3, 9.2), Vector3(0, 1.65, 0))
	var sonne := DirectionalLight3D.new()
	sonne.rotation = Vector3(-0.85, 0.65, 0)
	sonne.light_color = Color(1.0, 0.9, 0.72)
	sonne.light_energy = 1.25
	welt.add_child(sonne)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = DUNST
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.72, 0.66)
	e.ambient_light_energy = 0.75
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = DUNST
	e.fog_depth_begin = 11.0
	e.fog_depth_end = 32.0
	env.environment = e
	welt.add_child(env)
	var boden := PlaneMesh.new()
	boden.size = Vector2(70, 60)
	_ding(boden, Vector3(0, 0, -12), 0.0, Vector3.ONE, main._mat(Color(0.36, 0.55, 0.2)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var laub: Material = main._mat(Color(0.2, 0.42, 0.2))
	for i in 16:  # Wald: links und rechts dichter, in der Mitte nur ganz hinten
		var x := (i - 7.5) * 1.9 + rng.randf_range(-0.6, 0.6)
		var z := -4.5 - rng.randf() * 11.0 - maxf(0.0, 4.0 - absf(x)) * 1.4
		_ding(main.log_mesh, Vector3(x, 5.5, z), rng.randf() * 6.0, Vector3(1.6, 7.0, 1.6) * rng.randf_range(0.8, 1.35), main.log_mat)
	for i in 26:
		var x := rng.randf_range(-9.0, 9.0)
		var z := rng.randf_range(-5.0, -2.2) if absf(x) < 5.0 else rng.randf_range(-5.0, 1.5)
		_ding(main.glb_mesh("res://models/pflanzen.glb", ["Busch", "Farn", "Gras", "Pilz", "Stein", "Farn"][i % 6]), Vector3(x, 0, z), rng.randf() * 6.0, Vector3.ONE * rng.randf_range(0.8, 1.5))
	_ding(main.glb_mesh("res://models/draussen.glb", "PostenZelt"), Vector3(-4.6, 0, -2.6), 0.6 + PI, Vector3.ONE)
	_feuer(Vector3(3.4, 0, -0.9))
	dinge["laub"] = laub
	ich = Figuren.bauen(main, welt, "holz", Vector3.ZERO, PI, int(main.cfg.skin))
	affe = Figuren.bauen(main, welt, "affe", Vector3(9, 0, 0), PI)
	if nr == 0:
		dinge["muetze"] = _ding(main.glb_mesh("res://models/natur.glb", "Muetze"), Vector3.ZERO, 0.0, Vector3.ONE)
	elif nr == 1:
		affe.n.visible = false
		var b := Node3D.new()
		welt.add_child(b)
		b.position = Vector3(1.35, 0.5, 0)
		dinge["baum"] = b
		_ding(main.log_mesh, Vector3(1.35, 0.25, 0), 0.0, Vector3(1.5, 0.32, 1.5), main.log_mat)
		_ding(main.log_mesh, Vector3(0, 2.0, 0), 0.0, Vector3(1.3, 2.5, 1.3), main.log_mat, b)
		_ding(main.glb_mesh("res://models/baeume.glb", "KroneRund"), Vector3(0, 4.4, 0), 0.0, Vector3.ONE * 2.0, laub, b)
	else:
		dinge["kapi"] = _ding(main.glb_mesh("res://models/transport.glb", "Kapi"), Vector3(0.9, 0, 0.3), PI * 0.62, Vector3.ONE)
		dinge["stamm"] = _ding(main.log_mesh, Vector3.ZERO, 0.0, Vector3(1.0, 1.0, 1.0), main.log_mat)
	dinge["staub"] = _staub()
	_process(0.0)


func _ding(mesh: Mesh, p: Vector3, ry: float, gr: Vector3, stoff: Material = null, an: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = stoff
	mi.position = p
	mi.rotation.y = ry
	mi.scale = gr
	(an if an else welt).add_child(mi)
	return mi


func _feuer(p: Vector3) -> void:
	for i in 4:
		var l := _ding(main.log_mesh, p + Vector3(0, 0.2, 0), 0.0, Vector3(0.8, 0.7, 0.8), main.log_mat)
		l.rotation = Vector3(PI / 2, i * PI / 4, 0)
	var z: Node3D = Rauch.flammen(14, 1.15, 0.26)
	z.position = p + Vector3(0, 0.3, 0)
	welt.add_child(z)
	var li := OmniLight3D.new()
	li.light_color = Color(1, 0.6, 0.25)
	li.light_energy = 2.2
	li.omni_range = 7.0
	li.position = p + Vector3(0, 1.3, 0.8)
	welt.add_child(li)


func _staub() -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = Vector3.ONE * 0.13
	c.mesh = m
	c.material_override = main._mat(Color(0.62, 0.5, 0.34))
	c.emitting = false
	c.one_shot = true
	c.amount = 22
	c.lifetime = 0.8
	c.explosiveness = 1.0
	c.direction = Vector3.UP
	c.spread = 70.0
	c.initial_velocity_min = 1.5
	c.initial_velocity_max = 3.6
	c.gravity = Vector3(0, -8, 0)
	welt.add_child(c)
	return c


func _process(delta: float) -> void:
	if welt == null:
		return
	var vor := t
	t += minf(delta, 0.12)  # beim Laden hakt es: dann geht die Szene langsamer weiter, statt zu springen
	var lang: float = LAENGE[nr]
	kam.position.x = sin(t * 0.25) * 0.35
	call(SZENEN[nr], fmod(t, lang), fmod(vor, lang))


func _lauf(f: Dictionary, x: float, hin: float, an: bool) -> void:
	(f.n as Node3D).position.x = x
	(f.n as Node3D).rotation.y = lerp_angle((f.n as Node3D).rotation.y, PI - hin * PI * 0.42, 0.25)
	var s := sin(t * 13.0) * 0.7 if an else 0.0
	f.bein_l.rotation.x = s
	f.bein_r.rotation.x = -s
	f.k.position.y = absf(sin(t * 13.0)) * 0.07 if an else 0.0


## Affe schleicht an, schnappt die Mütze, setzt sie auf und haut ab. Der Holzfäller merkt es zuletzt
func _muetze(s: float, _v: float) -> void:
	var da := clampf((s - 0.6) / 1.9, 0.0, 1.0)
	var weg := clampf((s - 4.6) / 1.3, 0.0, 1.0)
	_lauf(affe, lerpf(5.6, 0.95, da) + weg * 6.5, -1.0 if weg == 0.0 else 1.0, da > 0.0 and da < 1.0 or weg > 0.0)
	affe.n.position.z = 0.25
	var griff := smoothstep(2.6, 3.0, s) * (1.0 - smoothstep(3.5, 3.9, s))
	affe.arm_l.rotation.x = 0.2 + 2.7 * griff
	affe.k.position.y += 0.35 * griff
	var merkt := smoothstep(4.1, 4.5, s)
	_lauf(ich, -0.35, 0.35 + 0.6 * smoothstep(5.0, 5.6, s), false)
	ich.kopf.rotation = Vector3(0.12 * sin(t * 2.0) * (1.0 - merkt), lerpf(-0.5, 0.0, merkt) * sin(clampf(s - 2.8, 0.0, 3.0) * 4.0), 0)
	ich.arm_r.rotation.x = lerpf(0.1, 2.9, merkt) + sin(t * 16.0) * 0.18 * merkt  # fasst sich an den Kopf
	ich.arm_l.rotation.x = lerpf(0.1, 1.5, smoothstep(5.0, 5.5, s))
	var m: MeshInstance3D = dinge.muetze
	var auf_affe := s > 3.0
	var kopf: Node3D = affe.kopf if auf_affe and s > 3.8 else ich.kopf
	if m.get_parent() != kopf:
		m.reparent(kopf, false)
	m.position = Vector3(0, 0.36 if kopf == affe.kopf else 0.34, 0)
	m.visible = not (auf_affe and s < 3.8) or s > 3.3


## Er hackt, schaut stolz in die andere Richtung, und der Baum nimmt ihn mit
func _baum(s: float, v: float) -> void:
	_lauf(ich, 0.1, 0.9 if s < 2.7 else -0.1, false)
	var hieb := fmod(s, 0.9) / 0.9
	var arm := lerpf(2.7, 0.7, smoothstep(0.35, 0.55, hieb)) if s < 2.7 else lerpf(0.7, 2.6, smoothstep(2.9, 3.3, s)) * (1.0 - smoothstep(3.9, 4.2, s))
	ich.arm_r.rotation.x = arm
	ich.arm_l.rotation.x = arm if s < 2.7 else 0.1
	if s < 2.7 and hieb > 0.5 and fmod(v, 0.9) / 0.9 <= 0.5:
		_wusch(Vector3(0.9, 1.1, 0.3))
	var b: Node3D = dinge.baum
	var k := clampf((s - 2.9) / 1.3, 0.0, 1.0)
	b.rotation.z = PI * 0.5 * k * k * k
	b.visible = s < 6.9
	b.position = Vector3(1.35, 0.5, -0.1)
	var platt := s > 4.15 and s < 6.0
	ich.k.scale.y = 0.12 if platt else lerpf(ich.k.scale.y, 1.0, 0.25)
	if s > 4.15 and v <= 4.15:
		_wusch(Vector3(-0.6, 0.2, 0.5))


## Das Kapi schläft im Weg. Er schiebt, der Affe zieht, es dreht sich nur um
func _kapi(s: float, v: float) -> void:
	var k: MeshInstance3D = dinge.kapi
	var schub := smoothstep(1.2, 2.0, s) * (1.0 - smoothstep(5.6, 6.2, s))
	k.scale = Vector3(1.0, 1.0 + sin(t * 2.2) * 0.03, 1.0)
	k.position.x = 0.9 + sin(t * 18.0) * 0.025 * schub + 0.25 * smoothstep(6.0, 6.3, s) * (1.0 - smoothstep(8.4, 8.9, s))
	k.rotation.z = 0.16 * sin(smoothstep(6.0, 6.8, s) * PI)
	_lauf(ich, lerpf(-2.6, -0.55, smoothstep(0.0, 1.2, s)) - 1.1 * smoothstep(6.0, 6.25, s), 1.0, s < 1.2 or schub > 0.5)
	ich.k.rotation.x = -0.35 * schub + 1.35 * smoothstep(6.0, 6.3, s) * (1.0 - smoothstep(7.8, 8.4, s))
	ich.arm_l.rotation.x = 1.5 * schub + 0.1
	ich.arm_r.rotation.x = 1.5 * schub + 0.1
	_lauf(affe, lerpf(5.4, 2.55, smoothstep(0.2, 1.4, s)), -1.0, s < 1.4 or schub > 0.5)
	affe.n.position.z = 0.4
	affe.arm_l.rotation.x = 1.5 * schub + 0.1
	affe.arm_r.rotation.x = 1.5 * schub + 0.1
	if s > 6.1 and v <= 6.1:
		_wusch(Vector3(-1.5, 0.2, 0.3))
	var st: MeshInstance3D = dinge.stamm
	st.position = k.position + Vector3(0, 1.28, 0)
	st.rotation = Vector3(0, 0.3, PI / 2)


func _wusch(p: Vector3) -> void:
	dinge.staub.position = p
	dinge.staub.restart()
	dinge.staub.emitting = true
