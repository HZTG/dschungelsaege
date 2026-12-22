extends RefCounted
## Überarbeitung Zonen: weicher Rauch, Dampf und Flammen im Pixel-Mix (textures/puff.png, flamme.png aus art/rauch_texturen.py).
## Alle Rauchquellen teilen ein Material, Farbe und Deckkraft stehen in CPUParticles3D.color.

static var rauch_stoff: StandardMaterial3D
static var feuer_stoff: StandardMaterial3D


static func _stoff(bild: String, h: int, v: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load(bild)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.particles_anim_h_frames = h
	m.particles_anim_v_frames = v
	m.particles_anim_loop = true
	return m


## aus einem Partikel-Erzeuger Rauch machen: Ballen quellen auf und verblassen (groesse = Breite eines Ballens in Metern)
static func rauchen(e: CPUParticles3D, farbe: Color, groesse: float) -> CPUParticles3D:
	if rauch_stoff == null:
		rauch_stoff = _stoff("res://textures/puff.png", 2, 2)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * groesse
	e.mesh = q
	e.material_override = rauch_stoff
	e.color = farbe
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.14, 0.55, 1.0])
	e.color_ramp = g
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(1, 1.0))
	e.scale_amount_curve = c
	e.scale_amount_min = 0.7
	e.scale_amount_max = 1.3
	e.angle_min = -25.0
	e.angle_max = 25.0
	e.anim_offset_max = 1.0
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return e


## neue Rauchsäule: steigt mit tempo m/s, Quelle mit Radius radius
static func neu(farbe: Color, menge: int, leben: float, groesse: float, tempo: float, radius: float) -> CPUParticles3D:
	var e := rauchen(CPUParticles3D.new(), farbe, groesse)
	e.amount = menge
	e.lifetime = leben
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = radius
	e.direction = Vector3.UP
	e.spread = 10.0
	e.gravity = Vector3(0.12, 0.05, 0.05) * tempo
	e.initial_velocity_min = tempo * 0.75
	e.initial_velocity_max = tempo * 1.15
	return e


## Flammenzungen: hoehe = Höhe einer Zunge in Metern
static func flammen(menge: int, hoehe: float, radius: float) -> CPUParticles3D:
	if feuer_stoff == null:
		feuer_stoff = _stoff("res://textures/flamme.png", 4, 1)
		feuer_stoff.disable_fog = true
	var e := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(hoehe * 0.55, hoehe)
	q.center_offset = Vector3(0, hoehe * 0.4, 0)
	e.mesh = q
	e.material_override = feuer_stoff
	e.amount = menge
	e.lifetime = 0.7
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = radius
	e.direction = Vector3.UP
	e.spread = 8.0
	e.gravity = Vector3.ZERO
	e.initial_velocity_min = 0.3 * hoehe
	e.initial_velocity_max = 0.9 * hoehe
	e.scale_amount_min = 0.6
	e.scale_amount_max = 1.1
	var c := Curve.new()
	c.add_point(Vector2(0, 0.55))
	c.add_point(Vector2(0.3, 1.0))
	c.add_point(Vector2(1, 0.15))
	e.scale_amount_curve = c
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 0.86, 0.7, 0.9), Color(0.9, 0.4, 0.25, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	e.color_ramp = g
	e.anim_offset_max = 1.0
	e.anim_speed_min = 1.0
	e.anim_speed_max = 2.0
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return e


## nachts nicht heller als die Umgebung (main._update_daylight)
static func licht(tag: float) -> void:
	if rauch_stoff:
		var h := lerpf(0.3, 1.0, tag)
		rauch_stoff.albedo_color = Color(h, h, h * lerpf(1.2, 1.0, tag))
