extends CharacterBody3D
## Ein Holzfaeller. Jeder steuert nur seine eigene Figur und schickt Position und Hacken an die anderen.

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

var body_mesh: MeshInstance3D
var name_label: Label3D
var tool_pivot: Node3D
var axe: Node3D
var saw: Node3D
var back_logs: Array = []
var pivot: Node3D
var spring: SpringArm3D
var cam: Camera3D
var chop_timer := 0.0
var send_timer := 0.0
var swing := 0.0
var squash_t := 0.0
var skin := -1
var first_person := false
var lamp: OmniLight3D
var shirt_mat: StandardMaterial3D
var hat_mat: StandardMaterial3D


func is_local() -> bool:
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return false
	return peer_id == multiplayer.get_unique_id()


func _ready() -> void:
	target_pos = position
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)

	body_mesh = MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.4
	cm.height = 1.8
	body_mesh.mesh = cm
	body_mesh.position.y = 0.9
	shirt_mat = StandardMaterial3D.new()
	shirt_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shirt_mat.uv1_scale = Vector3(3, 2, 1)
	shirt_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	body_mesh.material_override = shirt_mat
	add_child(body_mesh)

	var face := MeshInstance3D.new()  # Gesicht
	var fm := SphereMesh.new()
	fm.radius = 0.3
	fm.height = 0.6
	face.mesh = fm
	face.position = Vector3(0, 0.55, -0.12)
	face.material_override = _mat(Color(0.95, 0.75, 0.6))
	body_mesh.add_child(face)
	_part(body_mesh, Vector3(0.42, 0.3, 0.12), Vector3(0, 0.38, -0.36), Color(0.45, 0.25, 0.1))  # Bart
	for side in [-1, 1]:  # Glupschaugen
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.11
		em.height = 0.22
		eye.mesh = em
		eye.material_override = _mat(Color.WHITE)
		eye.position = Vector3(0.11 * side, 0.65, -0.37)
		body_mesh.add_child(eye)
		var pupil := MeshInstance3D.new()
		var pm2 := SphereMesh.new()
		pm2.radius = 0.05
		pm2.height = 0.1
		pupil.mesh = pm2
		pupil.material_override = _mat(Color.BLACK)
		pupil.position = Vector3(0.11 * side - 0.02 * side, 0.63, -0.47)
		body_mesh.add_child(pupil)
	var hat := MeshInstance3D.new()  # Muetze
	var hm := CylinderMesh.new()
	hm.top_radius = 0.22
	hm.bottom_radius = 0.42
	hm.height = 0.3
	hat.mesh = hm
	hat.position.y = 0.85
	hat_mat = StandardMaterial3D.new()
	hat.material_override = hat_mat
	body_mesh.add_child(hat)
	var pants := MeshInstance3D.new()  # Jeans
	var pm := CylinderMesh.new()
	pm.top_radius = 0.43
	pm.bottom_radius = 0.42
	pm.height = 0.85
	pants.mesh = pm
	pants.position.y = -0.5
	pants.material_override = _mat(Color(0.15, 0.25, 0.5))
	body_mesh.add_child(pants)
	_part(body_mesh, Vector3(0.84, 0.1, 0.84), Vector3(0, -0.1, 0), Color(0.3, 0.2, 0.1))  # Guertel

	lamp = OmniLight3D.new()  # Stirnlampe fuer die Nacht
	lamp.light_color = Color(1, 0.9, 0.7)
	lamp.omni_range = 11.0
	lamp.position = Vector3(0, 1.0, -0.6)
	add_child(lamp)

	# Werkzeug in der Hand
	tool_pivot = Node3D.new()
	tool_pivot.position = Vector3(0.5, 0.2, -0.2)
	body_mesh.add_child(tool_pivot)
	axe = Node3D.new()
	tool_pivot.add_child(axe)
	_part(axe, Vector3(0.06, 0.9, 0.06), Vector3(0, 0.35, 0), Color(0.55, 0.35, 0.2))
	_part(axe, Vector3(0.08, 0.25, 0.35), Vector3(0, 0.7, -0.15), Color(0.7, 0.7, 0.75))
	saw = Node3D.new()
	tool_pivot.add_child(saw)
	_part(saw, Vector3(0.25, 0.3, 0.45), Vector3(0, 0.1, 0), Color(1, 0.45, 0.05))
	_part(saw, Vector3(0.05, 0.12, 0.9), Vector3(0, 0.1, -0.65), Color(0.75, 0.75, 0.8))

	for i in 5:  # Holz auf dem Ruecken
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		l.rotation.z = PI / 2
		l.position = Vector3(0, -0.1 + i * 0.3, 0.55)
		l.visible = false
		body_mesh.add_child(l)
		back_logs.append(l)

	name_label = Label3D.new()
	name_label.position.y = 2.4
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
		spring.add_child(cam)
		name_label.visible = false


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	return m


func _part(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = _mat(c)
	parent.add_child(mi)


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
	body_mesh.visible = not first_person


func squash() -> void:
	squash_t = 2.5


func _unhandled_input(event: InputEvent) -> void:
	if not is_local():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.003
		pitch = clamp(pitch - event.relative.y * 0.003, -1.3, 0.9)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("view"):
		toggle_view()
	else:
		for i in 5:
			if event.is_action_pressed("buy_%d" % (i + 1)):
				main.req_buy.rpc_id(1, i + 1)


func _physics_process(delta: float) -> void:
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	squash_t = max(0.0, squash_t - delta)
	if is_local():
		_local_move(delta)
		_local_chop(delta)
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


func _update_visuals(delta: float) -> void:
	body_mesh.rotation.y = yaw
	lamp.visible = main.is_night()
	if skin < 0:
		_apply_skin(0)
	name_label.text = player_name
	var has_saw: bool = main.tool_level >= 2
	saw.visible = has_saw
	axe.visible = not has_saw
	if chopping:
		swing += delta * (25.0 if has_saw else 12.0)
		tool_pivot.rotation.x = (sin(swing * 2.0) * 0.08) if has_saw else (-abs(sin(swing)) * 1.6)
	else:
		tool_pivot.rotation.x = lerp(tool_pivot.rotation.x, 0.0, min(1.0, delta * 10.0))
	var n: int = main.carry.get(peer_id, 0)
	for i in back_logs.size():
		back_logs[i].visible = i < n
	var sy := 0.3 if squash_t > 0.0 else 1.0
	body_mesh.scale = body_mesh.scale.lerp(Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy)), min(1.0, delta * 15.0))


func _local_move(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if squash_t > 0.0 or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		input = Vector2.ZERO  # plattgemacht oder im Menue: nicht bewegen
	var dir := (Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y)).normalized()
	var speed := SPRINT if Input.is_action_pressed("sprint") else WALK
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if is_on_floor():
		if Input.is_action_just_pressed("jump") and squash_t <= 0.0:
			velocity.y = JUMP
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	pivot.rotation = Vector3(pitch, yaw, 0)
	if position.y < -20.0:
		position = main.SPAWN
		velocity = Vector3.ZERO


func _local_chop(delta: float) -> void:
	chop_timer -= delta
	chopping = Input.is_action_pressed("chop") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and squash_t <= 0.0
	var from := cam.global_position
	var to := from - cam.global_basis.z * (spring.spring_length + 8.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = 1 | 2
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	main.aim_text = ""
	if hit.is_empty() or not is_instance_valid(hit.collider):
		return
	var c: Object = hit.collider
	var my_flat := Vector3(global_position.x, 0, global_position.z)
	if c.has_meta("tree_index"):
		var idx: int = c.get_meta("tree_index")
		var t: Dictionary = main.trees[idx]
		var k: Dictionary = main.KINDS[t.kind]
		var near: bool = my_flat.distance_to(t.pos) <= k.r + REACH
		main.aim_text = "%s  %d / %d%s%s" % [k.name, int(t.hp), int(k.hp),
			"  (nur im Team!)" if k.team else "", "" if near else "  - naeher ran!"]
		if t.zone > main.unlocked_zone:
			main.aim_text = "Diese Zone ist noch gesperrt."
		elif chopping and near and chop_timer <= 0.0:
			chop_timer = main.TOOLS[main.tool_level].cd
			main.req_chop.rpc_id(1, idx)
	elif c.has_meta("monkey_index"):
		main.aim_text = "Affe! Draufhauen!"
		if chopping and chop_timer <= 0.0 and hit.position.distance_to(global_position) < 6.0:
			chop_timer = main.TOOLS[main.tool_level].cd
			main.req_hit_monkey.rpc_id(1, c.get_meta("monkey_index"))


@rpc("any_peer", "unreliable_ordered")
func sync_state(p: Vector3, y: float, chop: bool, pname: String, sk: int) -> void:
	if multiplayer.get_remote_sender_id() != peer_id:
		return  # niemand darf fremde Figuren bewegen
	target_pos = p
	target_yaw = y
	chopping = chop
	player_name = pname.left(20)
	_apply_skin(sk)
