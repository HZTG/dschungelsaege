extends Node
## Update 66: Schoenere Welt. Helle tiefe Zonen, Lichtstrahlen, Morgentau, Mond und Vollmond,
## Sonnenfinsternis-Scheibe, Pilzringe auf Wiesen, Seerosen und Schilf am Teich.

var main: Node
var headless := false

const RING_CELL := 60.0
const RING_R := 2.2
const BEAMS := 3  # Adrian: "zu viele, zu doll"

var deep := 0.0  # 0..1 wie tief im alten Wald man steht (weich ueberblendet)
var beams: Array = []
var beam_mat: ShaderMaterial
var beam_a := 0.0
var tau: CPUParticles3D
var mond: MeshInstance3D
var mond_mat: ShaderMaterial
var ringe := {}  # Vector2i -> Node3D
var ring_cd := 0.0
var teich_fertig := false
var last_dt := 0.0


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


## main._update_daylight: vor _event_visuals, damit Ereignisse obendrauf wirken
func licht(day: float) -> void:
	var lp: Node3D = main.local_player
	var e: Environment = main.env_res
	var z := 1
	if lp and is_instance_valid(lp) and main.in_game:
		z = main.zone_at(lp.global_position)
		if main.cave_of(lp.global_position) >= 0:
			z = 1
	deep = move_toward(deep, smoothstep(16.0, 23.0, float(z)), main.licht_dt * 0.4)
	# Die Riesenkronen schlucken das blaue Himmelslicht: warmes Eigenlicht dazu, damit Rinde Farbe hat
	e.ambient_light_sky_contribution = 1.0 - 0.55 * deep
	e.ambient_light_color = Color(0.95, 0.85, 0.66)
	e.ambient_light_energy += deep * lerpf(0.35, 0.55, day)
	e.adjustment_brightness = 1.0 + 0.1 * deep
	if main.world_event == "nebel":
		e.fog_density = move_toward(e.fog_density, 0.028, main.licht_dt * 0.01)
		e.fog_light_color = e.fog_light_color.lerp(Color(0.82, 0.86, 0.88), 0.7 * day + 0.2)
		main.sun.light_energy *= 0.7
	else:
		e.fog_density = move_toward(e.fog_density, (0.0042 + 0.002 * deep) * (main.draussen.spaet.dinge[25].dunst() if main.draussen else 1.0) + (main.zonen.nebel if main.zonen else 0.0) + (main.funktionen.wetterwette.dunst() if main.funktionen and main.funktionen.wetterwette else 0.0) + main.unwetter.dunst() + (main.funktionen.stimmung.nebel.dunst() if main.funktionen else 0.0), main.licht_dt * 0.01)  # Update 127
	if main.world_event == "finsternis":
		var k := finster_k()
		main.sun.light_energy *= 1.0 - 0.9 * k
		e.ambient_light_energy *= 1.0 - 0.6 * k
		var sk = main.sky_res
		sk.sky_top_color = sk.sky_top_color.lerp(Color(0.05, 0.05, 0.14), k)
		sk.sky_horizon_color = sk.sky_horizon_color.lerp(Color(0.55, 0.3, 0.25), k * 0.8)
		sk.ground_horizon_color = sk.sky_horizon_color
		sk.sky_cover_modulate = Color(1, 1, 1, maxf(sk.sky_cover_modulate.a, k))
	if vollmond() and main.is_night() and main.world_event == "":
		main.sun.light_energy *= 1.9
		main.sun.light_color = Color(0.75, 0.85, 1.0)


## Finsternis-Staerke: langsam zu, kurz ganz dunkel, wieder auf
func finster_k() -> float:
	var tot: float = float(main.EVENTS.finsternis.secs)
	var t: float = clampf(1.0 - main.event_left / tot, 0.0, 1.0)
	return smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.7, 1.0, t))


func vollmond() -> bool:
	return int(main.prog.get("naechte", 0)) % 3 == 0


func vollmond_mult() -> float:
	return 1.1 if vollmond() and main.is_night() else 1.0


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game:
		return
	var lp: Node3D = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	var pp: Vector3 = lp.global_position
	var draussen: bool = main.cave_of(pp) < 0
	var dt: float = main.day_time
	if multiplayer.is_server() and last_dt < 0.8 and dt >= 0.8:  # neue Nacht: Mondphase weiter
		main.prog["naechte"] = int(main.prog.get("naechte", 0)) + 1
		main.sync_prog.rpc(main.prog)
		if vollmond():
			main._send_team(0, "Heute Nacht ist VOLLMOND! +10 % Geld bis zum Morgen.")
	last_dt = dt
	_strahlen(pp, draussen, delta)
	_tau(pp, draussen, dt)
	_mond(dt)
	_ringe(pp, draussen, delta)
	if not teich_fertig:
		teich_fertig = true
		_teich()


# ---------------------------------------------------------------- Lichtstrahlen

const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float a = 0.0;
uniform vec3 farbe : source_color = vec3(1.0, 0.92, 0.7);
void fragment() {
	float edge = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	float len = smoothstep(1.0, 0.75, UV.y) * smoothstep(0.0, 0.5, UV.y);
	float flim = 0.8 + 0.2 * sin(TIME * 0.7 + UV.y * 6.0);
	ALBEDO = farbe;
	ALPHA = edge * edge * len * a * flim;
}
"""


func _strahlen(pp: Vector3, draussen: bool, delta: float) -> void:
	if beam_mat == null:
		var sh := Shader.new()
		sh.code = BEAM_SHADER
		beam_mat = ShaderMaterial.new()
		beam_mat.shader = sh
		for i in BEAMS:
			var b := Node3D.new()
			for r in 2:  # zwei gekreuzte Flaechen: von jeder Seite sichtbar
				var mi := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(2.2, 30.0)
				mi.mesh = qm
				mi.material_override = beam_mat
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.rotation.y = r * PI / 2
				mi.position.y = 15.0
				b.add_child(mi)
			main.add_child(b)
			b.visible = false
			beams.append(b)
	var sun_h: float = -cos(main.day_time * TAU)
	var want: float = 0.0
	if draussen and sun_h > 0.15 and not main.world_event in ["regen", "gewitter", "finsternis"]:
		want = clampf((sun_h - 0.15) * 3.0, 0.0, 1.0) * (0.05 + 0.025 * deep)
	if main.world_event == "nebel":
		want *= 1.3
	if main.mobile and int(main.cfg.quality) == 0:  # Runde 212: Flüssig ohne Sonnenstrahlen. Sechs durchsichtige Flächen, 30 m hoch, nah vor der Kamera
		want = 0.0
	beam_a = move_toward(beam_a, want, delta * 0.05)
	beam_mat.set_shader_parameter("a", beam_a)
	var on := beam_a > 0.003
	var sb: Basis = main.sun.global_transform.basis
	var to_sun: Vector3 = sb.z.normalized()
	for i in beams.size():
		var b: Node3D = beams[i]
		b.visible = on
		if not on:
			continue
		if not b.has_meta("ok") or _flat(b.global_position).distance_to(_flat(pp)) > 34.0:
			var a := randf() * TAU
			var r := randf_range(12.0, 32.0)
			b.global_position = Vector3(pp.x + cos(a) * r, 0.0, pp.z + sin(a) * r)
			b.set_meta("ok", true)
		var up := to_sun if to_sun.y > 0.2 else Vector3.UP
		var x := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		b.global_transform.basis = Basis(x, up, x.cross(up).normalized())


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


# ---------------------------------------------------------------- Morgentau

func _tau(pp: Vector3, draussen: bool, dt: float) -> void:
	if tau == null:
		tau = CPUParticles3D.new()
		tau.amount = 140
		tau.lifetime = 2.4
		tau.local_coords = false
		tau.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		tau.emission_box_extents = Vector3(16, 0.25, 16)
		tau.gravity = Vector3.ZERO
		tau.initial_velocity_max = 0.0
		var qm := QuadMesh.new()
		qm.size = Vector2(0.1, 0.1)
		tau.mesh = qm
		var rund := GradientTexture2D.new()  # runde Tropfen: als Vierecke sahen sie am ersten Morgen aus wie Bildfehler
		rund.width = 32
		rund.height = 32
		rund.fill = GradientTexture2D.FILL_RADIAL
		rund.fill_from = Vector2(0.5, 0.5)
		rund.fill_to = Vector2(1.0, 0.5)
		rund.gradient = Gradient.new()
		rund.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		rund.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = rund
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # nichts klebt vor der Kamera
		m.distance_fade_min_distance = 1.0
		m.distance_fade_max_distance = 3.0
		tau.material_override = m
		var g := Gradient.new()
		g.set_color(0, Color(0.8, 0.95, 1.0, 0.0))
		g.add_point(0.5, Color(1, 1, 1, 1.0))
		g.set_color(g.get_point_count() - 1, Color(0.8, 0.95, 1.0, 0.0))
		tau.color_ramp = g
		tau.emitting = false
		main.add_child(tau)
	var on: bool = draussen and dt > 0.23 and dt < 0.34 and main.world_event != "gewitter"
	tau.emitting = on
	if on:
		tau.global_position = Vector3(pp.x, 0.25, pp.z)


# ---------------------------------------------------------------- Mond / Finsternis-Scheibe

const MOND_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float voll = 1.0;
uniform float finster = 0.0;
uniform float a = 1.0;
uniform vec4 birne = vec4(1.0);  // Runde 217: Farbe der Mond-Birne, w = 0 wer oben bei ihr steht (mondleiter.gd)
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float disk = smoothstep(0.52, 0.5, r);
	// Mondphase: Schatten-Kreis schiebt sich rein
	float sh = smoothstep(0.5, 0.48, length(p - vec2(mix(0.62, 2.0, voll), 0.0)));
	vec3 col = vec3(0.95, 0.94, 0.85) - 0.12 * step(0.75, fract(sin(dot(floor(p * 7.0), vec2(12.9, 78.2))) * 437.5));
	float halo = smoothstep(1.0, 0.5, r) * 0.25;
	vec3 c = mix(col, vec3(0.06, 0.08, 0.15), sh);
	c *= birne.rgb;
	float al = max(disk, halo * (1.0 - finster)) * birne.a;
	if (finster > 0.5) {
		c = mix(vec3(1.0, 0.9, 0.7) * 2.0, vec3(0.01), disk);
		al = max(disk, smoothstep(1.0, 0.5, r) * 0.9);
	}
	ALBEDO = c;
	ALPHA = al * a;
}
"""


func _mond(dt: float) -> void:
	if mond == null:
		var sh := Shader.new()
		sh.code = MOND_SHADER
		mond_mat = ShaderMaterial.new()
		mond_mat.shader = sh
		mond = MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(38, 38)
		mond.mesh = qm
		mond.material_override = mond_mat
		mond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mond_mat.render_priority = -10
		mond.transparency = 0.0
		main.add_child(mond)
	var cam := main.get_viewport().get_camera_3d()
	if cam == null:
		return
	var fin: bool = main.world_event == "finsternis"
	var night: bool = dt < 0.24 or dt > 0.79
	mond.visible = night or fin
	if not mond.visible:
		return
	var dir: Vector3
	if fin:  # vor der Sonne
		dir = (main.sun.global_transform.basis.z as Vector3).normalized()
		mond_mat.set_shader_parameter("finster", 1.0)
		mond_mat.set_shader_parameter("a", finster_k())
	else:  # nachts steht die "Sonne" als Mondlicht oben: dort haengt der Mond
		dir = (main.sun.global_transform.basis.z as Vector3).normalized()
		mond_mat.set_shader_parameter("finster", 0.0)
		mond_mat.set_shader_parameter("voll", 1.0 if vollmond() else float(int(main.prog.get("naechte", 0)) % 3) * 0.35)
		mond_mat.set_shader_parameter("a", 1.0)
	if not fin:  # Mond hoch ueber die Baumkronen
		dir = Vector3(dir.x, 0.0, dir.z).normalized() * 0.75 + Vector3(0, 0.66, 0)
	elif dir.y < 0.1:
		dir = (dir + Vector3(0, 0.4, 0)).normalized()
	mond.global_position = cam.global_position + dir * 330.0
	mond.look_at(cam.global_position, Vector3.UP)
	mond.scale = Vector3.ONE * (main.funktionen.ringnacht.mond_gross() if vollmond() and not fin else 1.0)  # Update 214: in der Ringnacht riesig
	if main.funktionen.ringnacht.zwinker > 0.0:
		mond.scale.y *= 1.0 - 0.85 * absf(sin(main.funktionen.ringnacht.zwinker / 1.6 * TAU))


# ---------------------------------------------------------------- Pilzringe

func ring_at(key: Vector2i) -> Vector3:
	var h := hash(key * 13 + Vector2i(7, 66))
	if h % 5 != 0:
		return Vector3.INF
	var p := Vector3((key.x + 0.25 + 0.5 * float(h % 83) / 83.0) * RING_CELL, 0, (key.y + 0.25 + 0.5 * float(h % 79) / 79.0) * RING_CELL)
	if not main._meadow(p) or main._on_trail(p, 5.0) or (main.draussen and main.draussen.spaet.frei_halten(p, 4.5)):
		return Vector3.INF
	return p


func _ringe(pp: Vector3, draussen: bool, delta: float) -> void:
	ring_cd = maxf(0.0, ring_cd - delta)
	var k0 := Vector2i(floori(pp.x / RING_CELL), floori(pp.z / RING_CELL))
	var want := {}
	if draussen:
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				want[k0 + Vector2i(dx, dz)] = true
	for k in ringe.keys():
		if not want.has(k):
			if ringe[k]:
				ringe[k].queue_free()
			ringe.erase(k)
	for k in want:
		if ringe.has(k):
			continue
		var p := ring_at(k)
		ringe[k] = _bau_ring(p) if p != Vector3.INF else null
	for k in ringe:
		var n: Node3D = ringe[k]
		if n == null:
			continue
		if ring_cd <= 0.0 and _flat(pp).distance_to(_flat(n.global_position)) < RING_R - 0.4 and not main.has_buff("pilzring"):
			ring_cd = 8.0
			req_ring.rpc_id(1)
			main.play_sfx("funkeln", n.global_position, -4.0)
			_ring_fx(n.global_position)


func _bau_ring(p: Vector3) -> Node3D:
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = p
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(int(p.x), int(p.z)))
	var hut := Color(0.85, 0.25, 0.3) if rng.randf() < 0.6 else Color(0.95, 0.75, 0.35)
	for i in 11:
		var a := TAU * i / 11.0 + rng.randf_range(-0.1, 0.1)
		var s := rng.randf_range(0.7, 1.2)
		var q := Vector3(cos(a), 0, sin(a)) * RING_R
		main._mesh(main._cyl(0.05 * s, 0.07 * s, 0.28 * s, 6), q + Vector3(0, 0.14 * s, 0), Color(0.95, 0.92, 0.82), n)
		var cap: MeshInstance3D = main._mesh(main._sphere(0.16 * s), q + Vector3(0, 0.3 * s, 0), hut, n)
		cap.scale = Vector3(1, 0.55, 1)
	var l := OmniLight3D.new()
	l.light_color = Color(0.8, 1.0, 0.7)
	l.light_energy = 0.6
	l.omni_range = 3.5
	l.position.y = 0.5
	l.add_to_group("night_lights")
	l.visible = main.is_night()
	n.add_child(l)
	return n


func _ring_fx(p: Vector3) -> void:
	var f := CPUParticles3D.new()
	f.one_shot = true
	f.amount = 40
	f.lifetime = 1.6
	f.explosiveness = 0.8
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	f.emission_ring_radius = RING_R
	f.emission_ring_inner_radius = RING_R - 0.2
	f.emission_ring_height = 0.1
	f.emission_ring_axis = Vector3.UP
	f.direction = Vector3.UP
	f.initial_velocity_min = 1.0
	f.initial_velocity_max = 2.5
	f.gravity = Vector3(0, -0.5, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.12, 0.12)
	f.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(0.85, 1.0, 0.6)
	f.material_override = m
	main.add_child(f)
	f.global_position = p + Vector3(0, 0.2, 0)
	f.emitting = true
	get_tree().create_timer(2.5).timeout.connect(f.queue_free)


func _nah_am_ring(p: Vector3) -> bool:
	var m := Vector2i(floori(p.x / RING_CELL), floori(p.z / RING_CELL))
	for x in range(-1, 2):
		for z in range(-1, 2):
			var r := ring_at(m + Vector2i(x, z))
			if r != Vector3.INF and _flat(p).distance_to(_flat(r)) < RING_R + main.netzwelt.SPIEL:
				return true
	return false


@rpc("any_peer", "call_local", "reliable")
func req_ring() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_wo(s, _nah_am_ring):
		return
	if main._srv_buff(s, "pilzring"):
		return
	if not main.buffs.has(s):
		main.buffs[s] = {}
	main.buffs[s]["pilzring"] = Time.get_ticks_msec() / 1000.0 + 180.0
	main._send_inv(s)
	main._tell(s, "Ein Pilzring! Feenkraft: +5 % Schaden für 3 Minuten.")


func dmg_mult(peer: int) -> float:
	return 1.05 if main._srv_buff(peer, "pilzring") else 1.0


# ---------------------------------------------------------------- Seerosen und Schilf

func _teich() -> void:
	var tp: Vector3 = main.station_pos.teich
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	var gruen := Color(0.3, 0.6, 0.25)
	var pads: Array = []
	for i in 7:
		var q := tp + Vector3(rng.randf_range(-2.4, 2.4), 0.13, rng.randf_range(-2.6, 0.9))
		for versuch in 12:  # Update 109: Seerosen nicht übereinander (gleiche Höhe = Flimmern)
			var frei := true
			for o in pads:
				if Vector2(q.x - o.x, q.z - o.z).length() < 0.95:
					frei = false
			if frei:
				break
			q = tp + Vector3(rng.randf_range(-2.4, 2.4), 0.13, rng.randf_range(-2.6, 0.9))
		pads.append(q)
		var pad: MeshInstance3D = main._mesh(main._cyl(0.32, 0.32, 0.02, 10), q, gruen.lerp(Color(0.45, 0.7, 0.3), rng.randf()), main)
		pad.rotation.y = rng.randf() * TAU
		if i % 2 == 0:
			main._mesh(main._sphere(0.1), q + Vector3(0.05, 0.08, 0), Color(1.0, 0.7, 0.85), main).scale = Vector3(1, 0.6, 1)
	for i in 9:  # Schilf am Rand
		var a := rng.randf_range(0.0, TAU)
		var q := tp + Vector3(cos(a) * 3.9, 0, sin(a) * 3.3 - 0.8)
		for j in 4:
			var h := rng.randf_range(0.9, 1.6)
			var st: MeshInstance3D = main._mesh(main._cyl(0.02, 0.03, h, 4), q + Vector3(rng.randf_range(-0.25, 0.25), h * 0.5, rng.randf_range(-0.25, 0.25)), Color(0.42, 0.55, 0.22), main)
			st.rotation.z = rng.randf_range(-0.15, 0.15)
			st.set_meta("darf_rein", true)  # Update 109: Schilf steht im Teich (--u109check)
			if j == 0:
				main._mesh(main._cyl(0.05, 0.05, 0.25, 6), st.position + Vector3(0, h * 0.5, 0), Color(0.45, 0.28, 0.15), main).set_meta("darf_rein", true)
