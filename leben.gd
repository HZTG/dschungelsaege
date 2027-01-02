extends Node3D
## Update 51 "Mehr Seele" (Adrian: "das spiel soll halt schoen lebendig sein ... eastereggs halt geil ... interaktiv"):
## Schmetterlinge, fallende Blaetter, Vogelschwaerme, Sprungpilze auf den Wiesen, Muenzregen (Skill Goldnase)
## und Easter Eggs: 10 versteckte Gummi-Enten, Gnom Gustav, das Schwert im Stein, Konami-Code-Party.
## main.gd legt den Knoten als "Leben" auf jedem Rechner an, damit die RPCs ueberall denselben Pfad haben.

var main: Node
var headless := false

# ---- Schmetterlinge
const BF_N := 26
var bf_mm: MultiMeshInstance3D
var bf: Array = []
const BF_COLORS := [Color(1.0, 0.55, 0.1), Color(0.3, 0.6, 1.0), Color(1.0, 0.95, 0.35), Color(0.95, 0.4, 0.8), Color(1, 1, 1), Color(0.5, 1.0, 0.5)]

# ---- fallende Blaetter
var leaves: CPUParticles3D

# ---- Vogelschwarm
var flock_t := 30.0

# ---- Sprungpilze
const PILZ_CELL := 34.0
var pilze := {}            # Vector2i -> Node3D oder null
var pilz_scan := 0.0
var bounce_cd := 0.0

# ---- Gummi-Enten
const ENTEN_N := 10
var enten: Array = []      # Node3D je Ente
var enten_local := {}      # lokal schon eingesammelt (bis der Host bestaetigt)
var ente_quak := 0.0
var sockel: Node3D         # entensockel.gd: Stand der Suche im Camp
var sockel_n := 0

# ---- Gnom Gustav
var gnom: Node3D
var gnom_t := 90.0                  # Host: wann er wieder fragt
var gnom_soll := 0.0               # so lange darf er noch auftauchen
var such_t := 0.0
var gnom_da := {}                  # Host: Spieler -> wann sein Gnom auftauchte, solange er noch zählt
var gnom_zuletzt := {}
const GNOM_S := 30.0               # so lange bleibt er
const GNOM_ALT := 50000            # ms: so lange gilt er beim Host, mit Luft für schlechte Leitungen
const GNOM_PAUSE := 140000         # ms: öfter kommt keiner (_gnom_tick: frühestens nach 150 s)
var gnom_left := 0.0
var gnom_flee := false
var gnom_hop := 0.0
var gnom_weg := {}                 # lagerplan.schritt merkt sich hier die Seite

# ---- Schwert im Stein
var schwert: Node3D
const SCHWERT_TRIES := 5

# ---- Konami
const KONAMI := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]
var konami_i := 0
var party_left := 0.0
var party_lights: Array = []
var party_confetti: CPUParticles3D


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	sockel = preload("res://entensockel.gd").new()
	sockel.main = main
	add_child(sockel)
	sockel.bauen()
	if headless:
		return
	_make_butterflies()
	_make_leaves()
	_make_enten()
	_make_schwert()


func _me() -> Node3D:
	if main.local_player and is_instance_valid(main.local_player):
		return main.local_player
	return null


func _outside(p: Vector3) -> bool:
	return main.cave_of(p) < 0


func _process(delta: float) -> void:
	if main.in_game and main.local_player and multiplayer.is_server():
		_gnom_host(delta)
	if headless or not main.in_game:
		return
	var pl := _me()
	if pl == null:
		return
	var pp := pl.global_position
	var day: bool = not main.is_night() and _outside(pp)
	_butterflies_tick(delta, pp, day)
	leaves.emitting = _outside(pp)
	leaves.global_position = Vector3(pp.x, pp.y + 13.0, pp.z)
	flock_t -= delta
	if flock_t <= 0.0:
		flock_t = randf_range(40.0, 90.0)
		if day:
			_flock(pp)
	_enten_tick(delta, pp)
	_gnom_tick(delta, pl)
	_party_tick(delta, pp)
	schwert.visible = not bool(main.prog.get("excal", false))


func _physics_process(delta: float) -> void:
	if headless or not main.in_game:
		return
	var pl := _me()
	if pl == null:
		return
	pilz_scan -= delta
	if pilz_scan <= 0.0:
		pilz_scan = 0.7
		_pilze_stream(pl.global_position)
	bounce_cd -= delta
	if bounce_cd > 0.0:
		return
	var pp: Vector3 = pl.global_position
	var pz = pilze.get(Vector2i(floori(pp.x / PILZ_CELL), floori(pp.z / PILZ_CELL)))
	if pz and Vector2(pp.x, pp.z).distance_to(Vector2(pz.position.x, pz.position.z)) < 1.5 and pp.y < 2.6 and pl.velocity.y <= 0.5:
		bounce_cd = 0.5
		pl.velocity.y = 13.0 * (1.0 + 0.15 * main.u("pilzflug"))
		main.play_sfx("boing", null, -2.0, randf_range(0.9, 1.15))
		var cap: Node3D = pz.get_child(1)
		var tw := cap.create_tween()
		tw.tween_property(cap, "scale", Vector3(1.35, 0.55, 1.35), 0.07)
		tw.tween_property(cap, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC)


# ---------------------------------------------------------------- Schmetterlinge

func _make_butterflies() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for sx in [-1.0, 1.0]:  # Vorder- und Hinterfluegel je Seite
		var a := Vector3(0, 0, -0.03)
		var b := Vector3(0.24 * sx, 0.02, -0.17)
		var c := Vector3(0.27 * sx, 0.02, 0.0)
		var d := Vector3(0.0, 0, 0.03)
		var e := Vector3(0.17 * sx, 0.01, 0.16)
		for v in [a, b, c, a, c, d, d, c, e]:
			st.add_vertex(v)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.7
	mat.emission_enabled = true
	mat.emission = Color(0.15, 0.15, 0.15)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	mm.instance_count = BF_N
	bf_mm = MultiMeshInstance3D.new()
	bf_mm.multimesh = mm
	bf_mm.material_override = mat
	bf_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bf_mm)
	for i in BF_N:
		bf.append({"p": Vector3(0, -100, 0), "h": randf() * TAU, "ph": randf() * TAU, "t": 0.0})
		mm.set_instance_color(i, BF_COLORS[i % BF_COLORS.size()].lerp(Color.WHITE, randf() * 0.2))


func _butterflies_tick(delta: float, pp: Vector3, day: bool) -> void:
	bf_mm.visible = day
	if not day:
		return
	var mm := bf_mm.multimesh
	var gy: float = pp.y - 0.9
	for i in BF_N:
		var b: Dictionary = bf[i]
		var p: Vector3 = b.p
		if Vector2(p.x - pp.x, p.z - pp.z).length() > 30.0:
			var a := randf() * TAU
			var r := randf_range(8.0, 26.0)
			p = Vector3(pp.x + cos(a) * r, gy + randf_range(0.6, 2.4), pp.z + sin(a) * r)
		b.t = float(b.t) - delta
		if b.t <= 0.0:
			b.t = randf_range(0.6, 2.2)
			b.h = float(b.h) + randf_range(-1.6, 1.6)
		b.ph = float(b.ph) + delta * 22.0
		var dir := Vector3(sin(b.h), 0, cos(b.h))
		p += dir * delta * 1.7
		p.y = lerpf(p.y, gy + 1.3 + sin(float(b.ph) * 0.05) * 0.9, delta * 0.8) + sin(float(b.ph) * 0.5) * delta * 0.6
		p = main.laufregel.gesicht(p)
		b.p = p
		var fl := 0.2 + 0.8 * absf(sin(float(b.ph)))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(b.h)) * Basis.from_scale(Vector3(fl, 1, 1)), p))


# ---------------------------------------------------------------- Blaetter und Voegel

func _make_leaves() -> void:
	leaves = CPUParticles3D.new()
	leaves.amount = 70
	leaves.lifetime = 11.0
	leaves.local_coords = false
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = Vector3(24, 3, 24)
	leaves.gravity = Vector3(0.25, -0.75, 0.15)
	leaves.direction = Vector3(1, 0, 0.4)
	leaves.spread = 60.0
	leaves.initial_velocity_min = 0.2
	leaves.initial_velocity_max = 0.8
	leaves.angular_velocity_min = -160.0
	leaves.angular_velocity_max = 160.0
	leaves.particle_flag_rotate_y = true
	leaves.tangential_accel_min = -0.4
	leaves.tangential_accel_max = 0.4
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.1)
	q.orientation = PlaneMesh.FACE_Y
	leaves.mesh = q
	var mat: StandardMaterial3D = main.blatt_stoff()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # sonst faerbt der Himmel die Rueckseite blau
	leaves.material_override = mat
	var g := Gradient.new()
	g.set_color(0, Color(0.36, 0.58, 0.16))
	g.set_color(1, Color(0.78, 0.45, 0.12))
	g.add_point(0.5, Color(0.7, 0.64, 0.2))
	leaves.color_initial_ramp = g
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaves.preprocess = 11.0
	add_child(leaves)


func _flock(pp: Vector3) -> void:
	var ms: Array = main._bird_meshes()
	var a := randf() * TAU
	var dir := Vector3(cos(a), 0, sin(a))
	var side := dir.cross(Vector3.UP)
	var from := pp - dir * 130.0 + side * randf_range(-30.0, 30.0) + Vector3(0, randf_range(28.0, 40.0), 0)
	main.play_sfx("bird", pp + Vector3(0, 20, 0), -8.0, 0.8)
	for k in randi_range(5, 9):
		var row := (k + 1) / 2
		var off := -dir * row * 2.6 + side * row * 2.2 * (1.0 if k % 2 == 0 else -1.0)
		var b := Node3D.new()
		var body := MeshInstance3D.new()
		body.mesh = ms[0]
		b.add_child(body)
		var wl := MeshInstance3D.new()
		wl.mesh = ms[1]
		b.add_child(wl)
		var wr := MeshInstance3D.new()
		wr.mesh = ms[1]
		wr.scale.x = -1.0
		b.add_child(wr)
		b.transform.basis = Basis.looking_at(dir, Vector3.UP).scaled(Vector3.ONE * 2.2)
		add_child(b)
		var s0 := from + off
		var ph := randf() * TAU
		var tw := b.create_tween()
		tw.tween_method(func(t: float):
			b.position = s0 + dir * 260.0 * t + Vector3(0, sin(t * 12.0 + ph) * 0.8, 0)
			var f := sin(t * 260.0 + ph) * 0.8
			wl.rotation.z = f
			wr.rotation.z = -f, 0.0, 1.0, 20.0)
		tw.tween_callback(b.queue_free)


# ---------------------------------------------------------------- Sprungpilze (nur auf Wiesen)

func _pilz_at(key: Vector2i) -> Vector3:
	var h := hash(key * 7 + Vector2i(51, 3))
	if h % 3 != 0:
		return Vector3.INF
	var p := Vector3((key.x + 0.2 + 0.6 * float(h % 97) / 97.0) * PILZ_CELL, 0, (key.y + 0.2 + 0.6 * float(h % 89) / 89.0) * PILZ_CELL)
	if not main._meadow(p) or main._on_trail(p, 4.0) or (main.draussen and main.draussen.spaet.frei_halten(p, 2.5)):
		return Vector3.INF
	return p


func _pilze_stream(pp: Vector3) -> void:
	var k0 := Vector2i(floori(pp.x / PILZ_CELL), floori(pp.z / PILZ_CELL))
	var want := {}
	if _outside(pp):
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				want[k0 + Vector2i(dx, dz)] = true
	for k in pilze.keys():
		if not want.has(k):
			if pilze[k]:
				pilze[k].queue_free()
			pilze.erase(k)
	for k in want:
		if pilze.has(k):
			continue
		var p := _pilz_at(k)
		pilze[k] = _make_pilz(p) if p != Vector3.INF else null


func _make_pilz(p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	var stem := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.28
	cm.bottom_radius = 0.4
	cm.height = 1.0
	cm.radial_segments = 8
	stem.mesh = cm
	stem.position.y = 0.5
	stem.material_override = main._mat(Color(0.95, 0.9, 0.78))
	n.add_child(stem)
	var cap := Node3D.new()
	cap.position.y = 1.0
	n.add_child(cap)
	var top := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.15
	sm.height = 1.1
	sm.radial_segments = 10
	sm.rings = 4
	sm.is_hemisphere = true
	top.mesh = sm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color.from_hsv(fmod(0.75 + float(hash(p) % 100) / 100.0 * 0.35, 1.0), 0.65, 0.95)
	cmat.emission_enabled = true
	cmat.emission = cmat.albedo_color * 0.35
	cmat.roughness = 0.5
	top.material_override = cmat
	cap.add_child(top)
	for i in 6:  # helle Punkte
		var dot := MeshInstance3D.new()
		var dm := SphereMesh.new()
		dm.radius = 0.13
		dm.height = 0.1
		dm.radial_segments = 6
		dm.rings = 2
		dot.mesh = dm
		var a := i * TAU / 6.0 + 0.4
		dot.position = Vector3(cos(a) * 0.62, 0.36, sin(a) * 0.62)
		dot.material_override = main._mat(Color(1, 0.98, 0.9))
		cap.add_child(dot)
	add_child(n)
	return n


# ---------------------------------------------------------------- Gummi-Enten

func ente_pos(i: int) -> Vector3:
	var vk: Vector3 = (main.CENTER - main.VULKAN_POS).normalized()
	var spots := [
		main.RADIO_POS + Vector3(1.6, 0, -1.4),
		main.GEHEIM_POS + Vector3(3.0, 0, -2.5),
		main.TEMPLES[0] + Vector3(0, 0, -9.5),
		main.TEMPLES[1] + Vector3(9.0, 0, 3.0),
		main.KOENIG_POS + Vector3(-8.0, 0, 6.0),
		main.VULKAN_POS + vk * (main.VULKAN_R + 10.0) + vk.cross(Vector3.UP) * 6.0,
		main.MINE_POS + Vector3(7.0, 0, -5.0),
		main.AUF_POS + Vector3(2.2, 0, 1.6),
		main.FLOSS_POS + Vector3(4.0, 0, 3.0),
		main.lichtung_pos(5) + Vector3(1.5, 0, 1.0),
	]
	var p: Vector3 = spots[i]
	return Vector3(p.x, 0.0, p.z)


func enten_found() -> Array:
	return main.prog.get("enten", [])


func _ente_node() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh("res://models/auftraege.glb", "Ente")
	n.add_child(mi)
	return n


func _make_enten() -> void:
	for i in ENTEN_N:
		var n := _ente_node()
		n.position = ente_pos(i)
		n.scale = Vector3.ONE * 1.4
		n.rotation.y = i * 1.7
		add_child(n)
		enten.append(n)


func _enten_tick(delta: float, pp: Vector3) -> void:
	var found := enten_found()
	if found.size() != sockel_n:
		sockel_n = found.size()
		sockel.zeigen(sockel_n)
	ente_quak -= delta
	var t := Time.get_ticks_msec() * 0.001
	for i in ENTEN_N:
		var n: Node3D = enten[i]
		n.visible = not found.has(i) and not enten_local.has(i)
		if not n.visible:
			continue
		n.position.y = absf(sin(t * 2.0 + i)) * 0.12
		var d := pp.distance_to(n.position)
		if d < 22.0 and ente_quak <= 0.0:  # leises Quaken verraet sie
			ente_quak = randf_range(5.0, 9.0)
			main.play_sfx("ente", n.position, -17.0, randf_range(0.9, 1.2))
		if d < 1.8:
			enten_local[i] = true
			main.play_sfx("ente", null, -7.0, 1.0)
			req_ente.rpc_id(1, i)


@rpc("any_peer", "call_local", "reliable")
func req_ente(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= ENTEN_N:
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, ente_pos(i), 1.8):
		return
	var have: Array = main.prog.get("enten", []).duplicate()
	if have.has(i):
		return
	have.append(i)
	main.prog["enten"] = have
	var bonus: float = main.zone_value(main.unlocked_zone) * 40.0 * main.lohn_mult()
	main.money += bonus
	if have.size() >= ENTEN_N:
		main.money += bonus * 5.0
		main.play_fanfare.rpc()
		main._send_team(0, "QUAAAK! %s hat die letzte Gummiente gefunden! Alle 10! Die goldene Ente sitzt jetzt auf ihrem Sockel im Westen vom Dorf. +%s" % [main._pname(s), main.fmt(bonus * 6.0)])
	else:
		main._send_team(0, "Quak! %s hat eine Gummiente gefunden (%d / %d). Sie sitzt jetzt auf dem Sockel im Westen vom Dorf. +%s" % [main._pname(s), have.size(), ENTEN_N, main.fmt(bonus)])


# ---------------------------------------------------------------- Gnom Gustav

func _make_gnom() -> Node3D:
	var g := Node3D.new()
	var parts := [
		[false, Vector3(0, 0.35, 0), Vector3(0.32, 0.7, 0.32), Color(0.2, 0.4, 0.85), 0.4],    # Koerper
		[true, Vector3(0, 0.82, 0), Vector3(0.36, 0.36, 0.36), Color(1.0, 0.8, 0.65), 0.0],    # Kopf
		[true, Vector3(0, 0.66, 0.14), Vector3(0.36, 0.42, 0.24), Color(0.97, 0.97, 0.97), 0.0], # Bart
		[false, Vector3(0, 1.22, 0), Vector3(0.4, 0.62, 0.4), Color(0.9, 0.15, 0.12), 0.02],  # Muetze
		[true, Vector3(0, 0.86, 0.2), Vector3(0.1, 0.1, 0.1), Color(1.0, 0.55, 0.5), 0.0],     # Nase
	]
	for d in parts:
		var mi := MeshInstance3D.new()
		if d[0]:
			var sm := SphereMesh.new()
			sm.radius = 0.5
			sm.height = 1.0
			sm.radial_segments = 8
			sm.rings = 4
			mi.mesh = sm
		else:
			var cm := CylinderMesh.new()
			cm.top_radius = d[4]
			cm.bottom_radius = 0.5
			cm.height = 1.0
			cm.radial_segments = 8
			mi.mesh = cm
		mi.position = d[1]
		mi.scale = d[2]
		mi.material_override = main._mat(d[3])
		g.add_child(mi)
	g.scale = Vector3.ONE * 1.3
	return g


func _gnom_wald(pp: Vector3) -> bool:
	return main.unlocked_zone >= 2 and _outside(pp) and main.zone_at(pp) >= 2


## Die Ereignis-Uhr sagt dem Host, wann. Dann taucht bei jedem im Wald seiner auf
func _gnom_host(delta: float) -> void:
	gnom_t -= delta
	if gnom_t > 0.0:
		return
	gnom_t = 5.0
	if main.is_night() or not main.players_node.get_children().any(func(p): return _gnom_wald(p.global_position)) or not main.ereignisse.darf("gnom"):
		return
	gnom_t = randf_range(150.0, 300.0)
	gnom_kommt.rpc()


@rpc("authority", "call_local", "reliable")
func gnom_kommt() -> void:
	gnom_soll = GNOM_S


func _gnom_tick(delta: float, pl: Node3D) -> void:
	var pp := pl.global_position
	if gnom == null:
		gnom_soll -= delta
		such_t -= delta
		if gnom_soll <= 0.0 or such_t > 0.0 or main.is_night() or not _gnom_wald(pp):
			return
		var fwd: Vector3 = Basis(Vector3.UP, pl.yaw) * Vector3(0, 0, -1)
		var p := pp + fwd * 16.0 + fwd.cross(Vector3.UP) * randf_range(-6.0, 6.0)
		if main.draussen and main.draussen.spaet.frei_halten(p, 1.0):
			such_t = 5.0  # nicht mitten in einem Ort (z. B. in der Hecke), gleich noch einmal
			return
		gnom_soll = 0.0
		gnom = _make_gnom()
		gnom.position = Vector3(p.x, 0.0, p.z)
		add_child(gnom)
		req_gnom_da.rpc_id(1)
		gnom_left = GNOM_S
		gnom_flee = false
		main.play_sfx("kicher", gnom.position, 0.0, 1.5)
		main.notify_local("Was war das? Ein kleiner Gnom kichert im Gebüsch... Fang ihn!")
		return
	gnom_left -= delta
	var to := Vector3(gnom.position.x - pp.x, 0, gnom.position.z - pp.z)
	var d := to.length()
	if d < 1.6:
		main.play_sfx("buy", null, 0.0, 1.2)
		main.notify_local("Gnom Gustav gefangen! \"Na gut, na gut... hier, nimm das!\"")
		req_gnom.rpc_id(1, gnom.position)
		_gnom_gone()
		return
	if gnom_left <= 0.0 or d > 70.0:
		main.chips(gnom.position + Vector3(0, 0.5, 0), Color(0.9, 0.9, 0.9), 16)
		main.play_sfx("pop", gnom.position, 0.0, 0.6)
		_gnom_gone()
		return
	if d < 11.0 and not gnom_flee:
		gnom_flee = true
		main.play_sfx("kicher", gnom.position, 2.0, 1.6)
	if gnom_flee:  # rennt etwas langsamer als Sprinten, schlaegt aber Haken
		var away := to.normalized().rotated(Vector3.UP, sin(Time.get_ticks_msec() * 0.003) * 0.9)
		gnom.position = main.lplan.schritt(gnom_weg, Vector3(gnom.position.x, 0, gnom.position.z), Vector3(gnom.position.x, 0, gnom.position.z) + away * 3.0, 9.2 * delta, delta)
		gnom_hop += delta * 14.0
		gnom.position.y = absf(sin(gnom_hop)) * 0.35
		gnom.rotation.y = atan2(away.x, away.z)
	else:
		gnom.rotation.y = atan2(-to.x, -to.z)
		gnom.position.y = absf(sin(Time.get_ticks_msec() * 0.006)) * 0.1


func _gnom_gone() -> void:
	if gnom:
		gnom.queue_free()
	gnom = null


## Jeder hat seinen eigenen Gnom. Der Host merkt sich, dass gerade einer da ist, sonst könnte ein Gast ohne Gnom kassieren.
@rpc("any_peer", "call_local", "reliable")
func req_gnom_da() -> void:
	if not multiplayer.is_server() or main.unlocked_zone < 2:
		return
	var s: int = main._sender()
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(gnom_zuletzt.get(s, -GNOM_PAUSE)) >= GNOM_PAUSE:
		gnom_zuletzt[s] = jetzt
		gnom_da[s] = jetzt


@rpc("any_peer", "call_local", "reliable")
func req_gnom(pos: Vector3) -> void:
	if not multiplayer.is_server() or not pos.is_finite():
		return
	var s: int = main._sender()
	if Time.get_ticks_msec() - int(gnom_da.get(s, -GNOM_ALT)) >= GNOM_ALT:
		return
	gnom_da[s] = -GNOM_ALT  # vor dem Warten: jeder Gnom zählt nur einmal
	if not await main.netzwelt.war_bei(s, pos, 1.6):
		return
	main.prog["gnom"] = int(main.prog.get("gnom", 0)) + 1
	main._server_spawn_drop(Vector3(pos.x, 0, pos.z), "juwel", 0)
	var bonus: float = main.zone_value(main.unlocked_zone) * 60.0 * main.lohn_mult()
	main.money += bonus
	main._send_team(0, "%s hat Gnom Gustav gefangen! Er rückt einen Juwel und %s raus. (schon %dx gefangen)" % [main._pname(s), main.fmt(bonus), int(main.prog.gnom)])


# ---------------------------------------------------------------- Schwert im Stein (auf dem Aschefeld am Vulkan)

func schwert_pos() -> Vector3:
	var vk: Vector3 = (main.CENTER - main.VULKAN_POS).normalized()
	var p: Vector3 = main.VULKAN_POS + vk * (main.VULKAN_R + 16.0) - vk.cross(Vector3.UP) * 5.0
	return Vector3(p.x, 0.0, p.z)


func _make_schwert() -> void:
	schwert = Node3D.new()
	schwert.position = schwert_pos()
	var stone := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.3
	sm.height = 1.7
	sm.radial_segments = 7
	sm.rings = 3
	stone.mesh = sm
	stone.position.y = 0.45
	stone.material_override = main._mat(Color(0.4, 0.41, 0.43))
	schwert.add_child(stone)
	var blade := Node3D.new()
	blade.position.y = 1.0
	blade.rotation.z = 0.08
	schwert.add_child(blade)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.85, 0.9, 1.0)
	steel.metallic = 1.0
	steel.roughness = 0.2
	steel.emission_enabled = true
	steel.emission = Color(0.25, 0.35, 0.6)
	var gold: StandardMaterial3D = main._mat(Color(1, 0.8, 0.25))
	for d in [[Vector3(0, 0.6, 0), Vector3(0.14, 1.4, 0.04), steel], [Vector3(0, 1.35, 0), Vector3(0.7, 0.1, 0.12), gold], [Vector3(0, 1.62, 0), Vector3(0.1, 0.45, 0.1), main._mat(Color(0.35, 0.2, 0.1))], [Vector3(0, 1.88, 0), Vector3(0.17, 0.17, 0.17), gold]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = d[1]
		mi.mesh = bm
		mi.position = d[0]
		mi.material_override = d[2]
		blade.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.75, 1.0)
	l.light_energy = 2.0
	l.omni_range = 7.0
	l.position.y = 2.5
	schwert.add_child(l)
	schwert.scale = Vector3.ONE * 1.3
	add_child(schwert)


## fuer main._interact_target: [] oder ["schwert"]
func target(pp: Vector3) -> Array:
	if schwert and not bool(main.prog.get("excal", false)) and pp.distance_to(schwert_pos()) < 3.5:
		return ["schwert"]
	return []


func prompt(_t: Array) -> String:
	return "[E] Das Schwert aus dem Stein ziehen"


func use(_t: Array) -> void:
	req_schwert.rpc_id(1)
	if main.local_player:
		main.local_player.shake(0.2)


@rpc("any_peer", "call_local", "reliable")
func req_schwert() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, schwert_pos(), 3.5) or bool(main.prog.get("excal", false)):
		return
	var n := int(main.prog.get("schwert_n", 0)) + 1
	main.prog["schwert_n"] = n
	if n < SCHWERT_TRIES:
		var lines := ["Es bewegt sich keinen Millimeter.", "Hat es da gerade gewackelt?", "Knirsch! Ein kleines Stück!", "Fast! Noch einmal mit Gefühl!"]
		main._tell(s, lines[mini(n - 1, lines.size() - 1)])
		return
	main.prog["excal"] = true
	main.play_fanfare.rpc()
	coin_rain.rpc(schwert_pos() + Vector3(0, 2, 0), 0.0)
	main._send_team(0, "%s hat EXCALIBUR aus dem Stein gezogen! Das ganze Team haut ab jetzt 15 %% stärker zu." % main._pname(s))


# ---------------------------------------------------------------- Muenzregen (Skill Goldnase) und Konami-Party

@rpc("authority", "call_local", "reliable")
func coin_rain(pos: Vector3, amount: float) -> void:
	if headless:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 60
	p.lifetime = 1.6
	p.explosiveness = 0.85
	p.direction = Vector3.UP
	p.spread = 50.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 10.0
	p.gravity = Vector3(0, -14, 0)
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.particle_flag_rotate_y = true
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.16
	cm.height = 0.04
	cm.radial_segments = 8
	p.mesh = cm
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.8, 0.2)
	gold.metallic = 0.8
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color(0.6, 0.4, 0.05)
	p.material_override = gold
	p.position = pos
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	for k in 6:
		get_tree().create_timer(0.08 * k).timeout.connect(func(): main.play_sfx("coin", pos, -2.0, 1.0 + k * 0.12))
	if amount > 0.0:
		main.float_text(pos + Vector3(0, 1.5, 0), "MÜNZREGEN +" + main.fmt(amount), Color(1, 0.85, 0.2), 80)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or not main.in_game:
		return
	var k: int = event.keycode
	if k == KONAMI[konami_i]:
		konami_i += 1
		if konami_i >= KONAMI.size():
			konami_i = 0
			req_party.rpc_id(1)
	else:
		konami_i = 1 if k == KONAMI[0] else 0


@rpc("any_peer", "call_local", "reliable")
func req_party() -> void:
	if multiplayer.is_server() and party_left <= 0.0:
		party.rpc(30.0, main._pname(multiplayer.get_remote_sender_id()))


@rpc("authority", "call_local", "reliable")
func party(secs: float, who: String, txt := "") -> void:
	party_left = secs
	if headless:
		return
	main.notify_local(txt if txt != "" else "%s hat den geheimen Code eingegeben: PARTYMODUS!" % who)
	main.play_fanfare()
	main.play_sfx("rakete", null, 0.0, 1.0)
	if not party_lights.is_empty():
		return
	for i in 4:
		var l := OmniLight3D.new()
		l.omni_range = 16.0
		l.light_energy = 4.0
		add_child(l)
		party_lights.append(l)
	party_confetti = CPUParticles3D.new()
	party_confetti.amount = 160
	party_confetti.lifetime = 4.0
	party_confetti.local_coords = false
	party_confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	party_confetti.emission_box_extents = Vector3(10, 1, 10)
	party_confetti.gravity = Vector3(0, -2.5, 0)
	party_confetti.angular_velocity_min = -300.0
	party_confetti.angular_velocity_max = 300.0
	party_confetti.particle_flag_rotate_y = true
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.09)
	party_confetti.mesh = q
	var mat: StandardMaterial3D = main.blatt_stoff()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	party_confetti.material_override = mat
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.2, 0.4))
	g.set_color(1, Color(0.2, 0.6, 1))
	g.add_point(0.33, Color(1, 0.9, 0.2))
	g.add_point(0.66, Color(0.3, 1, 0.4))
	party_confetti.color_initial_ramp = g
	add_child(party_confetti)


func _party_tick(delta: float, pp: Vector3) -> void:
	if party_left <= 0.0 or party_lights.is_empty():
		return
	party_left -= delta
	var on := party_left > 0.0
	var t := Time.get_ticks_msec() * 0.001
	for i in party_lights.size():
		var l: OmniLight3D = party_lights[i]
		l.visible = on
		var a := t * 2.2 + i * TAU / party_lights.size()
		l.global_position = pp + Vector3(cos(a) * 6.0, 3.5 + sin(t * 3.0 + i) * 1.0, sin(a) * 6.0)
		l.light_color = Color.from_hsv(fmod(t * 0.4 + i * 0.25, 1.0), 0.9, 1.0)
	party_confetti.emitting = on
	party_confetti.global_position = pp + Vector3(0, 9, 0)
