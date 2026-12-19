extends CharacterBody3D
## Ein Holzfaeller (niedliche Chibi-Figur). Jeder steuert nur seine eigene Figur
## und schickt Position und Hacken an die anderen.

const WALK := 6.5
const SPRINT := 10.5
const JUMP := 5.5
const GRAVITY := 16.0
const REACH := 4.5

var peer_id := 1
var main: Node
var player_name := "Holzfaeller"

var yaw := 0.0
var pitch := -0.3
var chopping := false
var target_pos := Vector3.ZERO
var target_yaw := 0.0

var model: Node3D            # ganze Figur (dreht sich, wird plattgedrueckt)
var name_label: Label3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var tool_pivot: Node3D
var axe: Node3D
var saw: Node3D
var back_logs: Array = []
var pivot: Node3D
var spring: SpringArm3D
var cam: Camera3D
var view_pivot: Node3D       # Werkzeug vor der Kamera in der Ego-Ansicht
var view_axe: Node3D
var view_saw: Node3D
var chop_timer := 0.0
var shoot_timer := 0.0
var send_timer := 0.0
var swing := 0.0
var walk_t := 0.0
var squash_t := 0.0
var skin := -1
var first_person := false
var lamp: OmniLight3D
var crown: Node3D
var shirt_mat: StandardMaterial3D
var hat_mat: StandardMaterial3D
var last_pos := Vector3.ZERO
var shake_amt := 0.0
var weak: Node3D             # leuchtender Schwachpunkt am Stamm (nur lokal)
var weak_key := ""
var weak_pos := Vector3.ZERO
var chop_snd := 0.0


func is_local() -> bool:
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return false
	return peer_id == multiplayer.get_unique_id()


func _ready() -> void:
	target_pos = position
	last_pos = position
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)

	model = Node3D.new()
	add_child(model)
	shirt_mat = StandardMaterial3D.new()
	shirt_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shirt_mat.uv1_scale = Vector3(3, 2, 1)
	shirt_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var skin_c := Color(0.98, 0.78, 0.62)
	var jeans := Color(0.18, 0.3, 0.6)
	var boot := Color(0.3, 0.18, 0.08)

	# Beine (Pivot an der Huefte, damit sie beim Laufen schwingen)
	leg_l = _limb(Vector3(-0.17, 0.55, 0))
	leg_r = _limb(Vector3(0.17, 0.55, 0))
	for leg in [leg_l, leg_r]:
		_shape(leg, _cap(0.13, 0.55), Vector3(0, -0.24, 0), _mat(jeans))
		_shape(leg, _box(Vector3(0.24, 0.14, 0.34)), Vector3(0, -0.5, -0.05), _mat(boot))

	# Bauch/Koerper mit Karohemd
	var torso := MeshInstance3D.new()
	torso.mesh = _cap(0.34, 0.8)
	torso.position.y = 0.88
	torso.scale = Vector3(1.0, 1.0, 0.85)
	torso.material_override = shirt_mat
	model.add_child(torso)
	_shape(model, _box(Vector3(0.7, 0.09, 0.6)), Vector3(0, 0.6, 0), _mat(Color(0.3, 0.2, 0.1)))  # Guertel
	_shape(model, _box(Vector3(0.14, 0.12, 0.05)), Vector3(0, 0.6, -0.3), _mat(Color(1, 0.8, 0.2)))  # Schnalle
	_shape(model, _box(Vector3(0.08, 0.55, 0.04)), Vector3(-0.16, 0.92, -0.29), _mat(Color(0.5, 0.3, 0.12)))  # Hosentraeger
	_shape(model, _box(Vector3(0.08, 0.55, 0.04)), Vector3(0.16, 0.92, -0.29), _mat(Color(0.5, 0.3, 0.12)))

	# Arme (Pivot an der Schulter)
	arm_l = _limb(Vector3(-0.4, 1.12, 0))
	arm_r = _limb(Vector3(0.4, 1.12, 0))
	for arm in [arm_l, arm_r]:
		var sleeve := MeshInstance3D.new()
		sleeve.mesh = _cap(0.1, 0.5)
		sleeve.position.y = -0.2
		sleeve.material_override = shirt_mat
		arm.add_child(sleeve)
		_shape(arm, _sphere(0.11), Vector3(0, -0.45, 0), _mat(skin_c))  # Hand
	arm_l.rotation.z = -0.15
	arm_r.rotation.z = 0.15

	# Grosser Kopf (Chibi)
	var head := Node3D.new()
	head.position.y = 1.5
	model.add_child(head)
	_shape(head, _sphere(0.36), Vector3.ZERO, _mat(skin_c))
	_shape(head, _sphere(0.08), Vector3(0, -0.04, -0.36), _mat(Color(1, 0.6, 0.5)))  # Knubbelnase
	for side in [-1, 1]:
		_shape(head, _sphere(0.08), Vector3(0.36 * side, 0, 0), _mat(skin_c))  # Ohren
		_shape(head, _sphere(0.06), Vector3(0.2 * side, -0.1, -0.3), _mat(Color(1, 0.55, 0.55)))  # rote Baeckchen
		_shape(head, _sphere(0.12), Vector3(0.13 * side, 0.1, -0.28), _mat(Color.WHITE))  # Glupschaugen
		_shape(head, _sphere(0.055), Vector3(0.12 * side, 0.09, -0.39), _mat(Color.BLACK))
		_shape(head, _sphere(0.02), Vector3(0.105 * side, 0.12, -0.44), _mat(Color.WHITE))  # Glanzpunkt
		var brow := _shape(head, _box(Vector3(0.16, 0.04, 0.04)), Vector3(0.13 * side, 0.26, -0.3), _mat(Color(0.4, 0.22, 0.08)))
		brow.rotation.z = -0.25 * side
	var beard := _shape(head, _sphere(0.3), Vector3(0, -0.22, -0.14), _mat(Color(0.5, 0.28, 0.1)))
	beard.scale = Vector3(1.05, 0.75, 0.8)
	_shape(head, _box(Vector3(0.2, 0.05, 0.05)), Vector3(0, -0.15, -0.36), _mat(Color(0.6, 0.15, 0.15)))  # Mund
	# Bommelmuetze
	hat_mat = StandardMaterial3D.new()
	hat_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var hat := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.38
	hm.height = 0.5
	hm.is_hemisphere = true
	hat.mesh = hm
	hat.position.y = 0.1
	hat.material_override = hat_mat
	head.add_child(hat)
	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.39
	rm.bottom_radius = 0.39
	rm.height = 0.1
	rim.mesh = rm
	rim.position.y = 0.12
	rim.material_override = _mat(Color(0.95, 0.95, 0.95))
	head.add_child(rim)
	_shape(head, _sphere(0.1), Vector3(0, 0.6, 0), _mat(Color(0.95, 0.95, 0.95)))  # Bommel

	lamp = OmniLight3D.new()  # Stirnlampe fuer die Nacht
	lamp.light_color = Color(1, 0.85, 0.6)
	lamp.light_energy = 0.7
	lamp.omni_range = 9.0
	lamp.position = Vector3(0, 1.0, -0.6)
	add_child(lamp)

	# Werkzeug in der rechten Hand
	tool_pivot = Node3D.new()
	tool_pivot.position = Vector3(0, -0.45, 0)
	tool_pivot.rotation.x = -PI / 2
	arm_r.add_child(tool_pivot)
	axe = _make_axe(tool_pivot)
	saw = _make_saw(tool_pivot)

	for i in 5:  # Holz auf dem Ruecken
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		l.rotation.z = PI / 2
		l.position = Vector3(0, 0.75 + i * 0.28, 0.5)
		l.visible = false
		model.add_child(l)
		back_logs.append(l)

	crown = Node3D.new()  # Krone fuer Platz 1 der Rangliste
	crown.position.y = 2.15
	crown.visible = false
	add_child(crown)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1, 0.8, 0.15)
	gold.emission_enabled = true
	gold.emission = Color(1, 0.7, 0.1)
	gold.emission_energy_multiplier = 0.6
	var ring := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 0.24
	rc.bottom_radius = 0.24
	rc.height = 0.14
	ring.mesh = rc
	ring.material_override = gold
	crown.add_child(ring)
	for i in 5:
		var spike := MeshInstance3D.new()
		var sc := CylinderMesh.new()
		sc.top_radius = 0.0
		sc.bottom_radius = 0.07
		sc.height = 0.2
		spike.mesh = sc
		spike.material_override = gold
		spike.position = Vector3(cos(TAU * i / 5.0) * 0.2, 0.15, sin(TAU * i / 5.0) * 0.2)
		crown.add_child(spike)
	name_label = Label3D.new()
	name_label.position.y = 2.5
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.font_size = 40
	name_label.outline_size = 8
	add_child(name_label)

	if is_local():
		player_name = main.my_name
		_apply_skin(main.my_skin)
		pivot = Node3D.new()
		pivot.position.y = 2.0
		add_child(pivot)
		spring = SpringArm3D.new()
		spring.position.x = 0.9  # Kamera leicht ueber die Schulter
		spring.spring_length = 5.0
		spring.collision_mask = 1
		spring.add_excluded_object(get_rid())
		pivot.add_child(spring)
		cam = Camera3D.new()
		cam.current = true
		cam.far = 400.0
		cam.fov = float(main.cfg.fov)
		spring.add_child(cam)
		name_label.visible = false
		# Ego-Werkzeug: haengt an der Kamera, unten rechts im Bild
		view_pivot = Node3D.new()
		view_pivot.position = Vector3(0.38, -0.42, -0.65)
		view_pivot.rotation = Vector3(0.15, 0.35, 0)
		cam.add_child(view_pivot)
		var hand := MeshInstance3D.new()
		hand.mesh = _sphere(0.08)
		hand.material_override = _mat(skin_c)
		view_pivot.add_child(hand)
		var sleeve := MeshInstance3D.new()
		sleeve.mesh = _cap(0.08, 0.5)
		sleeve.rotation.x = PI / 2
		sleeve.position = Vector3(0.02, -0.05, 0.25)
		sleeve.material_override = shirt_mat
		view_pivot.add_child(sleeve)
		var vtool := Node3D.new()
		vtool.position = Vector3(0, 0, 0)
		vtool.scale = Vector3.ONE * 0.6
		view_pivot.add_child(vtool)
		view_axe = _make_axe(vtool)
		view_saw = _make_saw(vtool)
		view_pivot.visible = false


# ---------------------------------------------------------------- Bauteile

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	return m


func _box(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm


func _sphere(r: float) -> SphereMesh:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	return sm


func _cap(r: float, h: float) -> CapsuleMesh:
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	cm.radial_segments = 12
	cm.rings = 4
	return cm


func _shape(parent: Node3D, mesh: Mesh, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = m
	parent.add_child(mi)
	return mi


func _limb(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	model.add_child(n)
	return n


func _make_axe(parent: Node3D) -> Node3D:
	var a := Node3D.new()
	parent.add_child(a)
	_shape(a, _box(Vector3(0.06, 0.9, 0.06)), Vector3(0, 0.3, 0), _mat(Color(0.55, 0.35, 0.2)))
	_shape(a, _box(Vector3(0.07, 0.22, 0.34)), Vector3(0, 0.66, -0.14), _mat(Color(0.75, 0.76, 0.8)))
	_shape(a, _box(Vector3(0.075, 0.24, 0.05)), Vector3(0, 0.66, -0.31), _mat(Color(0.95, 0.95, 1)))  # Schneide
	return a


func _make_saw(parent: Node3D) -> Node3D:
	var s := Node3D.new()
	parent.add_child(s)
	_shape(s, _box(Vector3(0.25, 0.3, 0.45)), Vector3(0, 0.15, 0), _mat(Color(1, 0.45, 0.05)))
	_shape(s, _box(Vector3(0.05, 0.12, 0.9)), Vector3(0, 0.15, -0.65), _mat(Color(0.75, 0.75, 0.8)))
	_shape(s, _box(Vector3(0.06, 0.05, 0.25)), Vector3(0, 0.36, 0.05), _mat(Color(0.15, 0.15, 0.15)))  # Griff
	return s


func _apply_skin(i: int) -> void:
	i = clampi(i, 0, main.SKINS.size() - 1)
	if i == skin:
		return
	skin = i
	var sk: Dictionary = main.SKINS[i]
	var img := Image.create(4, 4, false, Image.FORMAT_RGB8)  # Karomuster
	for x in 4:
		for y in 4:
			var c: Color = sk.a
			if x == 0 or y == 0:
				c = sk.b
			if x == 0 and y == 0:
				c = sk.a.lerp(Color.WHITE, 0.3)
			img.set_pixel(x, y, c)
	shirt_mat.albedo_texture = ImageTexture.create_from_image(img)
	hat_mat.albedo_color = sk.hat


func toggle_view() -> void:
	first_person = not first_person
	spring.spring_length = 0.0 if first_person else 5.0
	spring.position.x = 0.0 if first_person else 0.9
	pivot.position.y = 1.65 if first_person else 2.0
	model.visible = not first_person
	view_pivot.visible = first_person


func squash() -> void:
	squash_t = 2.5


func shake(amount: float) -> void:
	shake_amt = maxf(shake_amt, amount)


## Mausrad-Klick: markiert, wo man hinzielt, fuer alle
func _ping() -> void:
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * 400.0)
	q.exclude = [get_rid()]
	q.collision_mask = 1 | 2
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var text := "Hier!"
	var c: Object = hit.collider
	if is_instance_valid(c):
		if c.has_meta("special_id"):
			text = main.special_info(c.get_meta("special_id")).get("name", "Hier!")
		elif c.has_meta("tree_index"):
			text = main.tree_info(c.get_meta("tree_index")).get("name", "Baum")
		elif c.has_meta("monkey_index"):
			text = "Affe!"
	main.req_ping.rpc(hit.position, text)


func _unhandled_input(event: InputEvent) -> void:
	if not is_local():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = 0.003 * float(main.cfg.sens)
		yaw -= event.relative.x * sens
		pitch = clamp(pitch - event.relative.y * sens, -1.3, 0.9)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and main.overlay_kind == "":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("view"):
		toggle_view()
	elif event.is_action_pressed("ping") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_ping()


func _physics_process(delta: float) -> void:
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	squash_t = max(0.0, squash_t - delta)
	if is_local():
		_local_move(delta)
		_local_chop(delta)
		_local_shoot(delta)
		send_timer -= delta
		if send_timer <= 0.0:
			send_timer = 0.05
			sync_state.rpc(position, yaw, chopping, player_name, skin)
	else:
		if position.distance_to(target_pos) > 15.0:
			position = target_pos  # nach Lag nicht ewig hinterherrutschen
		position = position.lerp(target_pos, min(1.0, delta * 12.0))
		yaw = lerp_angle(yaw, target_yaw, min(1.0, delta * 12.0))
	_update_visuals(delta)
	if cam:
		shake_amt = maxf(0.0, shake_amt - delta * 2.5)
		cam.h_offset = randf_range(-1.0, 1.0) * shake_amt * 0.3
		cam.v_offset = randf_range(-1.0, 1.0) * shake_amt * 0.3
	elif chopping:  # Hackgeraeusch der anderen
		chop_snd -= delta
		if chop_snd <= 0.0:
			chop_snd = 0.45
			main.play_sfx("chop", global_position + Vector3(0, 1, 0), -4.0)


func _update_visuals(delta: float) -> void:
	model.rotation.y = yaw
	lamp.visible = main.is_night()
	if skin < 0:
		_apply_skin(0)
	name_label.text = player_name
	crown.visible = main.stats.size() > 1 and main.top_name() == player_name
	crown.rotation.y += delta
	var has_saw: bool = main.tool_tier() >= 2
	saw.visible = has_saw
	axe.visible = not has_saw
	# Laufanimation aus der echten Bewegung (klappt auch fuer fremde Figuren)
	var moved := Vector2(position.x - last_pos.x, position.z - last_pos.z).length() / maxf(delta, 0.0001)
	last_pos = position
	var k := minf(1.0, delta * 12.0)
	if moved > 0.5:
		walk_t += delta * clampf(moved, 3.0, 11.0) * 1.6
		var s := sin(walk_t) * clampf(moved / 7.0, 0.4, 1.0)
		leg_l.rotation.x = s * 0.8
		leg_r.rotation.x = -s * 0.8
		arm_l.rotation.x = -s * 0.7
		model.position.y = absf(sin(walk_t)) * 0.08  # huepfen
	else:
		leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, k)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, k)
		arm_l.rotation.x = lerpf(arm_l.rotation.x, 0.0, k)
		model.position.y = lerpf(model.position.y, 0.0, k)
	if chopping:
		swing += delta * (25.0 if has_saw else 12.0)
		arm_r.rotation.x = (1.2 + sin(swing * 2.0) * 0.08) if has_saw else (0.4 + absf(sin(swing)) * 1.9)
	else:
		var rest := 0.9 if has_saw else (-sin(walk_t) * 0.5 if moved > 0.5 else 0.0)
		arm_r.rotation.x = lerpf(arm_r.rotation.x, rest, k)
	if view_pivot:
		view_axe.visible = not has_saw
		view_saw.visible = has_saw
		if chopping:
			view_pivot.rotation.x = 0.15 + ((sin(swing * 2.0) * 0.05) if has_saw else (-absf(sin(swing)) * 1.3))
		else:
			view_pivot.rotation.x = lerpf(view_pivot.rotation.x, 0.15, k)
		view_pivot.position.y = -0.42 + (sin(walk_t * 2.0) * 0.015 if moved > 0.5 else 0.0)
		view_pivot.position.x = 0.38 + (randf_range(-0.01, 0.01) if chopping and has_saw else 0.0)  # Kettensaege vibriert
	var n: int = main.carry.get(peer_id, 0)
	for i in back_logs.size():
		back_logs[i].visible = i < n
	var sy := 0.3 if squash_t > 0.0 else 1.0
	model.scale = model.scale.lerp(Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy)), min(1.0, delta * 15.0))


func _local_move(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if squash_t > 0.0 or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		input = Vector2.ZERO  # plattgemacht oder im Menue: nicht bewegen
	var dir := (Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y)).normalized()
	var speed := SPRINT if Input.is_action_pressed("sprint") else WALK
	if main.has_buff("speed"):
		speed *= 1.6  # Kokosnuss
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if is_on_floor():
		if Input.is_action_just_pressed("jump") and squash_t <= 0.0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			velocity.y = JUMP
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	pivot.rotation = Vector3(pitch, yaw, 0)
	if position.y < -20.0:
		position = main.SPAWN
		velocity = Vector3.ZERO


func _aim(length: float) -> Dictionary:
	var from := cam.global_position
	var to := from - cam.global_basis.z * (spring.spring_length + length)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = 1 | 2
	return get_world_3d().direct_space_state.intersect_ray(query)


func _local_chop(delta: float) -> void:
	chop_timer -= delta
	chopping = Input.is_action_pressed("chop") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and squash_t <= 0.0 and not main.build_mode
	var hit := _aim(8.0)
	main.aim_text = ""
	if hit.is_empty() or not is_instance_valid(hit.collider):
		_hide_weak()
		return
	var c: Object = hit.collider
	var my_flat := Vector3(global_position.x, 0, global_position.z)
	var info := {}
	var key := ""
	if c.has_meta("tree_index"):
		key = "t%d" % c.get_meta("tree_index")
		info = main.tree_info(c.get_meta("tree_index"))
	elif c.has_meta("special_id"):
		key = "s%d" % c.get_meta("special_id")
		info = main.special_info(c.get_meta("special_id"))
	elif c.has_meta("monkey_index"):
		_hide_weak()
		main.aim_text = "Affe! Draufhauen!" + ("  (oder Rechtsklick: schiessen)" if main.weapon_level > 0 else "")
		if chopping and chop_timer <= 0.0 and hit.position.distance_to(global_position) < 6.0:
			chop_timer = main.tool_cd()
			main.req_hit_monkey.rpc_id(1, c.get_meta("monkey_index"), -1)
		return
	if info.is_empty() or not info.alive:
		_hide_weak()
		return
	var near: bool = my_flat.distance_to(Vector3(info.pos.x, 0, info.pos.z)) <= info.r + REACH
	main.aim_text = "%s  %s / %s%s" % [info.name, main.fmt(info.hp), main.fmt(info.max), "" if near else "  - naeher ran!"]
	if info.locked:
		main.aim_text = info.msg
		_hide_weak()
		return
	if not near:
		_hide_weak()
		return
	if key != weak_key:
		weak_key = key
		_place_weak(info)
	if chopping and chop_timer <= 0.0:
		chop_timer = main.tool_cd()
		var crit: bool = hit.position.distance_to(weak_pos) < (0.45 if key.begins_with("t") else 0.8)
		var dmg: float = main.tool_dmg() * (2.0 if main.has_buff("power") else 1.0) * (3.0 if crit else 1.0)
		main.hit_fx(hit.position, crit, dmg, info.color)
		if key.begins_with("t"):
			main.req_chop.rpc_id(1, int(key.substr(1)), crit)
		else:
			main.req_chop_special.rpc_id(1, int(key.substr(1)), crit)
		_place_weak(info)


func _place_weak(info: Dictionary) -> void:
	if weak == null:
		weak = Node3D.new()
		main.add_child(weak)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.1
		tm.outer_radius = 0.2
		ring.mesh = tm
		ring.rotation.x = PI / 2
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.3, 0.95, 1.0)
		ring.material_override = m
		weak.add_child(ring)
		var dot := MeshInstance3D.new()
		dot.mesh = SphereMesh.new()
		dot.scale = Vector3.ONE * 0.12
		dot.material_override = m
		weak.add_child(dot)
	var center: Vector3 = info.pos
	var out := global_position - center
	out.y = 0
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	out = out.rotated(Vector3.UP, randf_range(-0.6, 0.6))
	var big: bool = info.r > 2.0
	weak_pos = center + out * (info.r * 0.95 + 0.06) + Vector3(0, randf_range(0.8, 2.4 if big else minf(1.9, info.h * 0.5)), 0)
	weak.global_position = weak_pos
	weak.look_at(weak_pos + out, Vector3.UP)
	weak.scale = Vector3.ONE * (2.0 if big else 1.0)
	weak.visible = true


func _hide_weak() -> void:
	weak_key = ""
	if weak:
		weak.visible = false


## Rechtsklick: Steinschleuder oder Speer auf Affen
func _local_shoot(delta: float) -> void:
	shoot_timer -= delta
	var w: int = main.weapon_level - 1  # beste gekaufte Waffe
	if w < 0 or shoot_timer > 0.0 or squash_t > 0.0 or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or main.build_mode:
		return
	if not Input.is_action_pressed("shoot"):
		return
	shoot_timer = float(main.WEAPONS[w].cd)
	var rng: float = main.WEAPONS[w].range
	var hit := _aim(rng)
	var from := global_position + Vector3(0, 1.3, 0)
	var to := cam.global_position - cam.global_basis.z * (spring.spring_length + rng)
	if not hit.is_empty():
		to = hit.position
		if is_instance_valid(hit.collider) and hit.collider.has_meta("monkey_index"):
			main.req_hit_monkey.rpc_id(1, hit.collider.get_meta("monkey_index"), w)
	main.show_shot.rpc(from, to, w)


@rpc("any_peer", "unreliable_ordered")
func sync_state(p: Vector3, y: float, chop: bool, pname: String, sk: int) -> void:
	if multiplayer.get_remote_sender_id() != peer_id:
		return  # niemand darf fremde Figuren bewegen
	target_pos = p
	target_yaw = y
	chopping = chop
	player_name = pname.left(20)
	_apply_skin(sk)
