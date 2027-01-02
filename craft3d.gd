# Update 39 (Adrian: "Hand-Animation mehr einbauen, auch beim Craften und Waffen verbessern"):
# Kurze Ego-Szene ueber dem Bild: zwei Haende am Amboss. Schmieden = Hammer schlaegt dreimal mit Funken auf das
# gluehende Werkzeug, dann hebt die linke Hand es hoch. Schleifen = Klinge wird ueber den Schleifstein gezogen.
# Klick oder Taste ueberspringt. Nutzt models/drehtisch.glb (Haende), runen.glb (Amboss), werkzeug.glb (Teile).
# C-Liste Handwerk 2: Stil "schnitzen" (werkbank2.gd): Werkbank statt Amboss, das Stueck (datei) steht aufrecht und
# waechst mit jedem Hammerschlag, Holzspaene statt Funken.
extends SubViewportContainer

const DUR := 3.4
const HITS := [0.55, 1.05, 1.55]

var main: Node
var vp: SubViewport
var cam: Camera3D
var n := {}
var item: Node3D
var glow_mat: StandardMaterial3D
var sparks: CPUParticles3D
var title: Label
var brett: Control         # Leertaste halten (lesetor.gd)
var halten: RefCounted
var style := "schmieden"
var t := 0.0
var hit_done := 0
var spark_acc := 0.0
var freeze := -1.0  # nur fuer Bildschirmfotos: Zeit anhalten
var datei := "res://models/werkzeug.glb"  # woher das Stueck kommt (Werkbank: werkbank2.glb)
var strike := Vector3(0.05, 1.42, -0.12)
var stueck_mi: MeshInstance3D
var stueck_s := 1.0


func setup(m: Node, model: String, text: String, st: String) -> void:
	main = m
	style = st
	stretch = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	var rand := ColorRect.new()  # dieselbe Farbe bis zum Bildrand, auch neben dem Kamera-Loch
	rand.color = Color(0.09, 0.055, 0.035)
	rand.show_behind_parent = true
	rand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rand)
	main.randlos(rand)
	env.background_color = rand.color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.45, 0.38)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	cam = Camera3D.new()
	cam.fov = 46.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.05, 2.05), Vector3(0.0, 1.3, 0.0), Vector3.UP)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.rotation = Vector3(-0.9, 0.4, 0)
	vp.add_child(sun)
	var forge := OmniLight3D.new()  # Glut-Licht
	forge.light_color = Color(1.0, 0.5, 0.2)
	forge.light_energy = 1.3
	forge.omni_range = 4.0
	forge.position = Vector3(0.2, 1.5, 0.3)
	vp.add_child(forge)
	n.forge = forge
	var amb := _mi("res://models/runen.glb", "Amboss")
	amb.rotation.y = 0.0
	amb.position = Vector3(0, 0, -0.1)
	if style == "schnitzen":
		amb.visible = false
		var bank := MeshInstance3D.new()
		bank.mesh = main.glb_mesh("res://models/werkbank2.glb", "WbTisch")
		bank.position = Vector3(0.2, 0.22, -0.05)
		bank.rotation.y = PI
		vp.add_child(bank)
	if style == "schleifen":
		amb.visible = false
		var stone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.45
		cm.bottom_radius = 0.45
		cm.height = 0.18
		stone.mesh = cm
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.6, 0.58, 0.55)
		main.pixelize_mat(sm, 3.0)
		stone.material_override = sm
		stone.rotation.x = PI / 2  # Scheibe zeigt zur Kamera
		stone.position = Vector3(0.0, 0.88, -0.12)
		vp.add_child(stone)
		n.stone = stone
	item = Node3D.new()
	vp.add_child(item)
	var im := MeshInstance3D.new()
	im.mesh = main.glb_mesh(datei, model)
	item.add_child(im)
	stueck_mi = im
	if style == "schnitzen":  # Stueck steht auf der Bank, etwa 0.4 hoch
		var ab: AABB = im.mesh.get_aabb()
		stueck_s = clampf(0.4 / maxf(ab.size.y, 0.05), 0.8, 2.6)
		strike = Vector3(0.05, 1.3 + ab.end.y * stueck_s, -0.12)
	glow_mat = StandardMaterial3D.new()
	glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.albedo_color = Color(1.0, 0.45, 0.1, 0.55)
	im.material_overlay = glow_mat
	_mi("res://models/werkzeug.glb", "Hammer").visible = style != "schleifen"
	n.HandGriff = _mi("res://models/drehtisch.glb", "HandGriff")
	n.HandGriffL = _mi("res://models/drehtisch.glb", "HandGriff")
	n.HandOffen = _mi("res://models/drehtisch.glb", "HandOffen")
	sparks = CPUParticles3D.new()
	sparks.emitting = false
	sparks.one_shot = true
	sparks.explosiveness = 0.92  # 1.0 zeigt in Godot 4.4 gar nichts
	sparks.amount = 40
	sparks.lifetime = 0.6
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 70.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 4.5
	sparks.gravity = Vector3(0, -9, 0)
	var pm := SphereMesh.new()
	pm.radius = 0.02
	pm.height = 0.04
	var spm := StandardMaterial3D.new()
	spm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spm.albedo_color = Color(1.0, 0.75, 0.3) if style != "schnitzen" else Color(0.88, 0.68, 0.42)
	pm.material = spm
	sparks.mesh = pm
	vp.add_child(sparks)
	title = _label(text, 40, 70, Control.PRESET_CENTER_TOP)
	title.add_theme_color_override("font_color", Color(1, 0.86, 0.35))
	title.modulate.a = 0.0
	brett = main.tor.neues_brett("Halten: überspringen" if main.mobile else "[Leertaste] halten: überspringen", 16)
	brett.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 30)
	add_child(brett)
	halten = main.tor.Halten.new()
	modulate.a = 0.0
	_pose(0.0)


func _label(text: String, size: int, top: float, preset: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.03))
	l.set_anchors_and_offsets_preset(preset)
	l.offset_top = top
	l.offset_left = -500
	l.offset_right = 500
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l


func _mi(path: String, key: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(path, key)
	vp.add_child(mi)
	if not n.has(key):
		n[key] = mi
	return mi


func _hand(key: String, pos: Vector3, rot: Vector3, mirror: bool) -> void:
	var h: MeshInstance3D = n[key]
	var s := 0.17
	h.scale = Vector3(-s if mirror else s, s, s)
	h.rotation = rot
	h.position = pos


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		halten.druck(e, main.mobile)
		accept_event()


func _unhandled_key_input(e: InputEvent) -> void:
	if halten.druck(e, false):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	t = freeze if freeze >= 0.0 else t + delta
	brett.setze(halten.anteil())
	if halten.anteil() >= 1.0:
		t = maxf(t, DUR - 0.25)
	spark_acc -= delta
	modulate.a = clampf(minf(t / 0.25, (DUR - t) / 0.25), 0.0, 1.0)
	_pose(t)
	if t >= DUR:
		queue_free()


const B_LIE := Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0))  # Kopf auf dem Amboss, Griff zur Kamera, Schneide rechts
const B_UP := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))   # Stiel senkrecht, Schneide rechts
const STRIKE := Vector3(0.05, 1.42, -0.12)  # hier liegt der Werkzeug-Kopf auf dem Amboss
const WRIST := Vector3(0.33, 1.5, 0.22)     # rechte Hand haelt den Hammer hier


func _pose(tt: float) -> void:
	if style == "schnitzen":
		_pose_schnitzen(tt)
		return
	var lift := smoothstep(2.0, 2.7, tt)
	var rest := Vector3(-0.05, 1.37, 0.55) if style == "schmieden" else Vector3(-0.05, 1.36, 0.6)
	var shown := Vector3(0.05, 0.92, 0.45)
	item.position = rest.lerp(shown, lift)
	var spin := Basis(Vector3.UP, maxf(tt - 2.4, 0.0) * 1.6)
	item.basis = (spin * B_UP).slerp(B_LIE, 1.0 - lift) if lift > 0.0 else B_LIE
	var gk := clampf(0.55 - hit_done * 0.15, 0.0, 1.0) * (1.0 - lift) * (1.0 if style == "schmieden" else 0.3)
	glow_mat.albedo_color = Color(1.0 * gk, 0.45 * gk, 0.1 * gk)  # ADD-Modus: Helligkeit statt Alpha
	n.forge.light_energy = 1.3 * (1.0 - lift * 0.6) + (1.5 if _since_hit(tt) < 0.1 else 0.0)
	title.modulate.a = smoothstep(2.3, 2.6, tt)
	# linke Hand haelt den Griff (und hebt das fertige Teil hoch)
	_hand("HandGriffL", item.position + Vector3(-0.02, -0.02, 0.06), Vector3(0.45, -0.7, 0.0), true)
	if style == "schleifen":
		item.position.z += sin(tt * 7.0) * 0.12 * (1.0 - lift)
		n.stone.rotation.y = tt * 12.0
		n.HandGriff.visible = false
		_hand("HandOffen", item.position + Vector3(0.12, 0.12, -0.62) * (1.0 - lift) + Vector3(0.3, -0.1, 0.1) * lift, Vector3(1.1, 0.5, 0.0), false)
		if lift < 0.1 and spark_acc <= 0.0:
			spark_acc = 0.3
			_spark(item.position + Vector3(0.05, -0.05, -0.6))
			main.play_sfx("hammer", null, -9.0, 1.3)
		return
	# rechte Hand mit Hammer: Hammer dreht im Handgelenk, holt aus und schlaegt dreimal auf den Kopf
	_hammer(tt, lift)


## Hammer in der rechten Hand: holt aus und schlaegt dreimal auf strike
func _hammer(tt: float, lift: float) -> void:
	var h := 0.0
	for ht in HITS:
		var d: float = tt - (ht - 0.35)
		if d >= 0.0 and d < 0.5:
			h = sin(clampf(d / 0.35, 0.0, 1.0) * PI * 0.5) if d < 0.35 else 1.0 - (d - 0.35) / 0.15
	var up := 1.0 - h  # 1 = ausgeholt, 0 = Schlag
	var dy := (strike - WRIST).normalized()
	var dz := (Vector3.UP - dy * Vector3.UP.dot(dy)).normalized()
	var b0 := Basis(dy.cross(dz), dy, dz)
	var hammer: MeshInstance3D = n.Hammer
	hammer.basis = Basis(b0.x, up * 1.25 + lift * 1.5) * b0
	hammer.position = WRIST + Vector3(0.3, -0.4, 0.2) * lift
	hammer.visible = lift < 0.9
	_hand("HandGriff", hammer.position + Vector3(0.03, -0.03, 0.04), Vector3(0.45, 0.7, 0.0), false)
	n.HandGriff.visible = lift < 0.5
	n.HandOffen.visible = false
	while hit_done < HITS.size() and tt >= HITS[hit_done]:
		hit_done += 1
		_spark(strike)
		main.play_sfx("hammer", null, -3.0, 0.55 + hit_done * 0.08)
		if style != "schnitzen":
			main.play_sfx("amboss", null, -12.0, 1.2)


## Werkbank: das Stueck steht aufrecht und waechst mit jedem Schlag, am Ende hebt die linke Hand es hoch und dreht es
func _pose_schnitzen(tt: float) -> void:
	var lift := smoothstep(2.0, 2.7, tt)
	item.position = Vector3(0.05, 1.3, -0.12).lerp(Vector3(0.05, 1.05, 0.45), lift)
	item.basis = Basis(Vector3.UP, 0.5 + maxf(tt - 2.2, 0.0) * 1.6)
	stueck_mi.scale = Vector3.ONE * stueck_s * (0.35 + 0.65 * minf(float(hit_done) / HITS.size() + lift, 1.0))
	glow_mat.albedo_color = Color(0, 0, 0)
	n.forge.light_energy = 0.6 + (0.8 if _since_hit(tt) < 0.1 else 0.0)
	title.modulate.a = smoothstep(2.3, 2.6, tt)
	_hand("HandGriffL", item.position + Vector3(-0.28, 0.05, 0.08) * (1.0 - lift) + Vector3(-0.02, -0.02, 0.06) * lift, Vector3(0.45, -0.7, 0.0), true)
	_hammer(tt, lift)


func _since_hit(tt: float) -> float:
	var best := 99.0
	for ht in HITS:
		if tt >= ht:
			best = minf(best, tt - ht)
	return best


func _spark(p: Vector3) -> void:
	sparks.position = p
	sparks.restart()
	sparks.emitting = true
