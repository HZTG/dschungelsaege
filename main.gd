extends Node3D
## Dschungelsaege: Hauptszene. Baut Welt, Menue und HUD und kuemmert sich um Netzwerk und Spielstand.
## Der Host (Server, Spieler 1) entscheidet ueber alles Wichtige: Baeume, Holz, Geld, Affen, Upgrades.

const VERSION := 3  # bei jedem Update erhoehen (auch in boot.gd BUILD_VERSION fuer neue .exe)
const UPDATE_API := "https://raw.githubusercontent.com/HZTG/dschungelsaege/main/update/version.json"
const PORT := 7777
const SAVE_PATH := "user://spielstand.json"
const AUTOSAVE_SECONDS := 60.0
const SPAWN := Vector3(0, 1, 268)
const MILL_POS := Vector3(0, 0, 284)
const TRUCK_POS := [Vector3(12, 0, 180), Vector3(12, 0, 90)]
const ZONE_R := [300.0, 190.0, 100.0]  # Aussenradius von Zone 1, 2, 3
const MEGA_R := 14.0
const WIN_REWARD := 5000
const MAX_LOGS := 250
const REGROW_SECONDS := 120.0

const KINDS := [
	{"name": "Baum", "r": 0.35, "h": 7.0, "hp": 30.0, "wood": 1, "team": false, "leaf": Color(0.2, 0.6, 0.15)},
	{"name": "Dicker Baum", "r": 0.6, "h": 11.0, "hp": 80.0, "wood": 2, "team": false, "leaf": Color(0.15, 0.5, 0.12)},
	{"name": "Urwaldbaum", "r": 1.0, "h": 16.0, "hp": 220.0, "wood": 4, "team": false, "leaf": Color(0.1, 0.42, 0.1)},
	{"name": "Riesenbaum", "r": 2.0, "h": 24.0, "hp": 700.0, "wood": 8, "team": true, "leaf": Color(0.08, 0.35, 0.15)},
	{"name": "MEGA-BAUM", "r": 5.0, "h": 55.0, "hp": 6000.0, "wood": 0, "team": true, "leaf": Color(0.4, 0.2, 0.7)},
]
const TOOLS := [
	{"name": "Axt", "dmg": 10.0, "cd": 0.45, "price": 0},
	{"name": "Stahlaxt", "dmg": 18.0, "cd": 0.4, "price": 60},
	{"name": "Kettensaege", "dmg": 32.0, "cd": 0.15, "price": 250},
	{"name": "Turbo-Kettensaege", "dmg": 55.0, "cd": 0.12, "price": 900},
]
const SKINS := [
	{"name": "Rotes Karohemd", "a": Color(0.75, 0.1, 0.1), "b": Color(0.15, 0.05, 0.05), "hat": Color(0.2, 0.2, 0.2)},
	{"name": "Blaues Karohemd", "a": Color(0.15, 0.3, 0.75), "b": Color(0.05, 0.05, 0.15), "hat": Color(0.8, 0.15, 0.1)},
	{"name": "Gruenes Karohemd", "a": Color(0.15, 0.55, 0.2), "b": Color(0.05, 0.15, 0.05), "hat": Color(0.9, 0.6, 0.1)},
	{"name": "Gelb-Schwarz", "a": Color(0.95, 0.8, 0.1), "b": Color(0.1, 0.1, 0.1), "hat": Color(0.1, 0.1, 0.1)},
	{"name": "Holzfaeller-Profi", "a": Color(0.55, 0.35, 0.15), "b": Color(0.85, 0.65, 0.2), "hat": Color(1, 0.8, 0.1)},
]
const BAG := [3, 6, 10, 16, 25]
const BAG_PRICE := [0, 40, 150, 400, 900]
const MILL_PRICE := [0, 80, 300, 800, 2000]
const ZONE_PRICE := [0, 0, 200, 800]   # Index = Zone, die freigeschlagen wird
const TRUCK_PRICE := [500, 1500]

var Player = preload("res://player.gd")

# UI
var menu: Control
var menu_status: Label
var name_edit: LineEdit
var ip_edit: LineEdit
var load_btn: Button
var hud: Label
var msg_label: Label
var win_label: Label
var crosshair: Label
var aim_text := ""

# Welt
var players_node: Node3D
var trees: Array = []        # {root, shape, kind, zone, pos, hp, alive, hitters}
var logs := {}               # id -> MeshInstance3D
var monkeys: Array = []      # {node, pos, target, state, timer, hold, zone, cd, victim, flee_from}
var wall_nodes := {2: [], 3: []}
var truck_nodes: Array = []
var saw_blade: Node3D
var log_mesh: CylinderMesh
var log_mat: StandardMaterial3D
var monkey_log_mat: StandardMaterial3D

# Team-Zustand (Host bestimmt, alle anderen bekommen eine Kopie)
var money := 0
var tool_level := 0
var bag_level := 0
var mill_level := 0
var unlocked_zone := 1
var truck_level := 0
var won := false
var carry := {}              # peer_id -> Anzahl Holz im Rucksack

var messages: Array = []     # [text, zeit]
var my_name := "Spieler"
var local_player: Node3D
var in_game := false

# Verbindung
const LAN_PORT := 7778
var lan_out: PacketPeerUDP
var lan_in: PacketPeerUDP
var lan_acc := 0.0
var lan_games := {}          # ip -> [name, spieler, zeit]
var lan_box: VBoxContainer
var upnp_status := ""
var upnp_thread: Thread
var upnp_obj: UPNP
var join_token := 0

# Tag und Nacht (0 = Mitternacht, 0.5 = Mittag); ein ganzer Tag dauert DAY_SECONDS
const DAY_SECONDS := 600.0
var day_time := 0.3
var sun: DirectionalLight3D
var env_res: Environment
var sky_res: ProceduralSkyMaterial
var fire_lights: Array = []

# UI-Teile
var ui_root: Control
var money_label: Label
var bag_bar: ProgressBar
var shop_label: Label
var info_label: Label
var stats_panel: Control
var shop_panel: Control
var skin_pick: OptionButton
var my_skin := 0

# nur auf dem Host
var next_log_id := 1
var last_hit := {}
var last_warn := {}
var monkey_acc := 0.0
var monkey_send_acc := 0.0
var autosave_acc := 0.0
# nur lokal
var pickup_acc := 0.0
var sell_acc := 0.0


func _ready() -> void:
	print("Dschungelsaege Version ", VERSION)
	_setup_input()
	_build_world()
	_build_ui()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): _show_menu("Verbindung fehlgeschlagen. Stimmt die IP? Ist der Host online?"))
	multiplayer.server_disconnected.connect(func(): _show_menu(Engine.get_meta("kick_msg", "Der Host hat das Spiel beendet.")))
	get_tree().auto_accept_quit = false  # beim Schliessen erst speichern

	# Startoptionen fuer Tests: -- --host  oder  -- --join=127.0.0.1
	for arg in OS.get_cmdline_user_args():
		if arg == "--host":
			_host(false)
		elif arg.begins_with("--join="):
			ip_edit.text = arg.trim_prefix("--join=")
			_join()
		elif arg == "--selftest":
			_selftest.call_deferred()
		elif arg == "--lanlist":
			get_tree().create_timer(4.0).timeout.connect(func():
				print("LANLIST ", lan_games.size(), " ", lan_games.keys())
				get_tree().quit())
		elif arg == "--shot":
			_shot.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if in_game and multiplayer.is_server():
			save_game()
		get_tree().quit()


# ---------------------------------------------------------------- Eingabe

func _setup_input() -> void:
	_add_keys("move_forward", [KEY_W, KEY_UP])
	_add_keys("move_back", [KEY_S, KEY_DOWN])
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("jump", [KEY_SPACE])
	_add_keys("sprint", [KEY_SHIFT])
	_add_keys("save", [KEY_F5])
	_add_keys("view", [KEY_V])
	_add_keys("copy_ip", [KEY_F2])
	for i in 5:
		_add_keys("buy_%d" % (i + 1), [KEY_1 + i])
	if not InputMap.has_action("chop"):
		InputMap.add_action("chop")
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("chop", mb)


func _add_keys(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------- Welt

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON  # Comic-Look
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	return m


func _box(size: Vector3, pos: Vector3, color: Color, parent: Node, collide := true) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	if not collide:
		mi.position = pos
		parent.add_child(mi)
		return mi
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.add_child(mi)
	parent.add_child(body)
	return body


func _label(text: String, pos: Vector3, parent: Node, size := 96) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 14
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	return l


func _build_world() -> void:
	log_mesh = CylinderMesh.new()
	log_mesh.top_radius = 0.25
	log_mesh.bottom_radius = 0.25
	log_mesh.height = 1.6
	log_mat = _mat(Color(0.5, 0.3, 0.15))
	monkey_log_mat = log_mat

	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.55, 0.85)
	sky_mat.sky_horizon_color = Color(0.7, 0.85, 0.75)
	sky_mat.ground_horizon_color = Color(0.7, 0.85, 0.75)
	sky_mat.ground_bottom_color = Color(0.2, 0.35, 0.2)
	sky.sky_material = sky_mat
	sky_res = sky_mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.fog_enabled = true
	e.fog_light_color = Color(0.45, 0.6, 0.45)
	e.fog_density = 0.012
	e.ambient_light_energy = 0.5
	env.environment = e
	env_res = e
	add_child(env)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0
	add_child(sun)

	# Boden
	var ground := StaticBody3D.new()
	ground.position.y = -1
	var gcs := CollisionShape3D.new()
	var gbs := BoxShape3D.new()
	gbs.size = Vector3(640, 2, 640)
	gcs.shape = gbs
	ground.add_child(gcs)
	var gmi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(640, 640)
	gmi.mesh = pm
	gmi.position.y = 1
	var gmat := StandardMaterial3D.new()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var ntex := NoiseTexture2D.new()
	ntex.noise = noise
	ntex.seamless = true
	ntex.width = 512
	ntex.height = 512
	var grad := Gradient.new()
	grad.set_color(0, Color(0.08, 0.22, 0.05))
	grad.set_color(1, Color(0.3, 0.32, 0.12))
	grad.add_point(0.55, Color(0.14, 0.33, 0.08))
	ntex.color_ramp = grad
	gmat.albedo_texture = ntex
	gmat.uv1_scale = Vector3(40, 40, 1)
	gmat.roughness = 1.0
	gmi.material_override = gmat
	ground.add_child(gmi)
	add_child(ground)

	# Lianen-Waende: aussen fest, innen werden sie freigeschlagen
	_build_ring(ZONE_R[0] + 1.0, Color(0.05, 0.25, 0.08), self, [])
	for z in [2, 3]:
		var holder := Node3D.new()
		add_child(holder)
		wall_nodes[z].append(holder)
		_build_ring(ZONE_R[z - 1], Color(0.1, 0.35 if z == 2 else 0.25, 0.1), holder, [])
		_label("ZONE %d GESPERRT\nTaste 4: Weg freischlagen (%d Geld)" % [z, ZONE_PRICE[z]],
			Vector3(0, 7, ZONE_R[z - 1] + 1.5), holder, 110)

	# Saegemuehle
	var mill := Node3D.new()
	add_child(mill)
	_box(Vector3(10, 5, 6), MILL_POS + Vector3(0, 2.5, 4), Color(0.55, 0.35, 0.2), mill)
	_box(Vector3(11, 0.6, 7), MILL_POS + Vector3(0, 5.3, 4), Color(0.6, 0.15, 0.1), mill, false)
	saw_blade = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.6
	cm.bottom_radius = 1.6
	cm.height = 0.1
	saw_blade.mesh = cm
	saw_blade.material_override = _mat(Color(0.8, 0.8, 0.85))
	saw_blade.position = MILL_POS + Vector3(0, 2.2, 0.6)
	saw_blade.rotation.x = PI / 2
	mill.add_child(saw_blade)
	_label("SAEGEMUEHLE\nHolz hier abgeben", MILL_POS + Vector3(0, 8, 2), mill)
	_campfire(SPAWN + Vector3(-8, -1, 0), self)
	_campfire(MILL_POS + Vector3(9, 0, -2), self)

	# Holzlaster (erscheinen nach Kauf)
	for i in TRUCK_POS.size():
		var t := Node3D.new()
		add_child(t)
		var p: Vector3 = TRUCK_POS[i]
		_box(Vector3(3, 2.5, 7), p + Vector3(0, 1.8, 0), Color(0.8, 0.3, 0.1), t)
		_box(Vector3(3, 2, 2.2), p + Vector3(0, 1.6, -4.8), Color(0.9, 0.8, 0.2), t)
		_label("HOLZLASTER\nHolz hier abgeben", p + Vector3(0, 6, 0), t, 80)
		_campfire(p + Vector3(-7, 0, 0), t)
		truck_nodes.append(t)
		_set_truck_visible(i, false)

	_build_trees()
	_build_monkeys()

	players_node = Node3D.new()
	players_node.name = "Players"
	add_child(players_node)


## Bueschel, Farne und Steine als MultiMesh: tausende Pflanzen in wenigen Zeichenaufrufen
func _build_plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 555
	var bush := SphereMesh.new()
	bush.radius = 0.9
	bush.height = 1.1
	bush.radial_segments = 8
	bush.rings = 4
	var fern := CylinderMesh.new()
	fern.top_radius = 0.0
	fern.bottom_radius = 0.35
	fern.height = 1.0
	fern.radial_segments = 5
	fern.rings = 1
	var rock := SphereMesh.new()
	rock.radius = 0.8
	rock.height = 1.0
	rock.radial_segments = 6
	rock.rings = 3
	_scatter(bush, 6000, Color(0.12, 0.38, 0.1), 0.35, Vector2(0.6, 1.6), rng)
	_scatter(fern, 9000, Color(0.2, 0.5, 0.12), 0.3, Vector2(0.6, 1.4), rng)
	_scatter(rock, 700, Color(0.42, 0.42, 0.4), 0.1, Vector2(0.5, 2.0), rng)


func _scatter(mesh: Mesh, count: int, base: Color, vary: float, scale_range: Vector2, rng: RandomNumberGenerator) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * (ZONE_R[0] - 2.0)
		var pos := Vector3(cos(a) * r, 0, sin(a) * r)
		if pos.distance_to(_flat(MILL_POS)) < 12.0 or pos.distance_to(_flat(SPAWN)) < 8.0:
			pos.y = -5.0  # unter den Boden schieben statt neu wuerfeln
		var sc := rng.randf_range(scale_range.x, scale_range.y)
		var b3 := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.7, 1.3), sc))
		mm.set_instance_transform(i, Transform3D(b3, pos + Vector3(0, 0.25 * sc, 0)))
		mm.set_instance_color(i, base.lerp(Color(0.5, 0.45, 0.1), rng.randf() * vary).darkened(rng.randf() * vary))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _campfire(pos: Vector3, parent: Node) -> void:
	var f := Node3D.new()
	f.position = pos
	parent.add_child(f)
	for i in 4:  # Holzscheite im Kreis
		var l := MeshInstance3D.new()
		l.mesh = log_mesh
		l.material_override = log_mat
		l.rotation = Vector3(PI / 2, i * PI / 4, 0)
		l.position.y = 0.2
		f.add_child(l)
	var flame := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.5
	cm.height = 1.2
	flame.mesh = cm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1, 0.5, 0.1)
	fm.emission_enabled = true
	fm.emission = Color(1, 0.45, 0.05)
	fm.emission_energy_multiplier = 3.0
	flame.material_override = fm
	flame.position.y = 0.8
	f.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.6, 0.25)
	light.omni_range = 16.0
	light.position.y = 1.8
	f.add_child(light)
	fire_lights.append(light)


func _build_ring(r: float, color: Color, parent: Node, _unused: Array) -> void:
	var n := int(TAU * r / 8.0)
	var seg := TAU * r / n + 0.6
	var bm := BoxMesh.new()
	bm.size = Vector3(seg, 7, 2)
	var mat := _mat(color)
	var shape := BoxShape3D.new()
	shape.size = bm.size
	for i in n:
		var a := TAU * i / n
		var body := StaticBody3D.new()
		body.position = Vector3(cos(a) * r, 3.5, sin(a) * r)
		body.rotation.y = -(a + PI / 2)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mi)
		parent.add_child(body)


func _zone_of_radius(r: float) -> int:
	if r > ZONE_R[1]:
		return 1
	if r > ZONE_R[2]:
		return 2
	return 3


func _zone_bounds(z: int) -> Vector2:
	if z == 1:
		return Vector2(ZONE_R[1] + 3, ZONE_R[0] - 3)
	if z == 2:
		return Vector2(ZONE_R[2] + 3, ZONE_R[1] - 3)
	return Vector2(MEGA_R + 8, ZONE_R[2] - 3)


func _build_trees() -> void:
	# Fester Seed: alle Spieler erzeugen exakt dieselben Baeume
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var meshes := []
	for k in KINDS:
		var trunk := CylinderMesh.new()
		trunk.top_radius = k.r * 0.8
		trunk.bottom_radius = k.r
		trunk.height = k.h
		trunk.radial_segments = 10
		var crown := SphereMesh.new()
		crown.radial_segments = 14
		crown.rings = 7
		crown.radius = k.r * 4.0 + 1.2
		crown.height = crown.radius * 1.5
		var leaf := []  # drei Gruentoene pro Baumart, damit der Wald lebendig aussieht
		for v in 3:
			var lm := _mat(k.leaf.lightened(0.08 * v) if v < 2 else k.leaf.darkened(0.15))
			lm.roughness = 0.9
			leaf.append(lm)
		if k.name == "MEGA-BAUM":
			crown.radius = 26.0
			crown.height = 30.0
			for lm in leaf:
				lm.emission_enabled = true
				lm.emission = Color(0.5, 0.2, 0.9)
				lm.emission_energy_multiplier = 0.6
		var shape := CylinderShape3D.new()
		shape.radius = k.r
		shape.height = k.h
		meshes.append([trunk, crown, leaf, shape])
	var bark := _mat(Color(0.33, 0.22, 0.13))

	var spots := {}  # Raster, damit die Abstandspruefung bei vielen Baeumen schnell bleibt
	var counts := {1: 900, 2: 600, 3: 300}
	for z in [1, 2, 3]:
		var b := _zone_bounds(z)
		var placed := 0
		var tries := 0
		while placed < counts[z] and tries < 60000:
			tries += 1
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf_range(b.x * b.x, b.y * b.y))
			var pos := Vector3(cos(a) * r, 0, sin(a) * r)
			if _too_close(pos, spots, 4.5):
				continue
			var roll := rng.randf()
			var kind := 0
			if z == 1:
				kind = 0 if roll < 0.8 else 1
			elif z == 2:
				kind = 1 if roll < 0.5 else (2 if roll < 0.85 else 3)
			else:
				kind = 2 if roll < 0.5 else 3
			var cell := Vector2i(floori(pos.x / 5.0), floori(pos.z / 5.0))
			if not spots.has(cell):
				spots[cell] = []
			spots[cell].append(pos)
			_add_tree(pos, kind, z, meshes[kind], bark, rng)
			placed += 1
	_add_tree(Vector3.ZERO, 4, 3, meshes[4], bark, rng)
	_build_plants()


func _too_close(pos: Vector3, spots: Dictionary, min_d: float) -> bool:
	for p in [SPAWN, MILL_POS + Vector3(0, 0, 3), TRUCK_POS[0], TRUCK_POS[1]]:
		if pos.distance_to(Vector3(p.x, 0, p.z)) < 14.0:
			return true
	var c := Vector2i(floori(pos.x / 5.0), floori(pos.z / 5.0))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for s in spots.get(c + Vector2i(dx, dz), []):
				if pos.distance_to(s) < min_d:
					return true
	return false


func _add_tree(pos: Vector3, kind: int, zone: int, m: Array, bark: Material, rng: RandomNumberGenerator) -> void:
	var k: Dictionary = KINDS[kind]
	var root := StaticBody3D.new()
	root.position = pos
	root.rotation.y = rng.randf() * TAU
	root.set_meta("tree_index", trees.size())
	var trunk := MeshInstance3D.new()
	trunk.mesh = m[0]
	trunk.material_override = bark
	trunk.position.y = k.h / 2.0
	if kind != 4:
		trunk.visibility_range_end = 120.0
		trunk.visibility_range_end_margin = 10.0
	root.add_child(trunk)
	var crown := MeshInstance3D.new()
	crown.mesh = m[1]
	crown.material_override = m[2][rng.randi() % 3]
	crown.position.y = k.h
	crown.scale = Vector3.ONE * rng.randf_range(0.85, 1.2)
	root.add_child(crown)
	var crown2 := MeshInstance3D.new()  # zweiter Blaetterbuschel, schraeg versetzt
	crown2.mesh = m[1]
	crown2.material_override = m[2][rng.randi() % 3]
	crown2.position = Vector3(k.r * 2.5 + 0.8, k.h * 0.82, 0)
	crown2.scale = Vector3.ONE * rng.randf_range(0.5, 0.7)
	root.add_child(crown2)
	if kind != 4:
		for c in [crown, crown2]:
			c.visibility_range_end = 140.0
			c.visibility_range_end_margin = 10.0
	var cs := CollisionShape3D.new()
	cs.shape = m[3]
	cs.position.y = k.h / 2.0
	root.add_child(cs)
	add_child(root)
	trees.append({"root": root, "shape": cs, "kind": kind, "zone": zone, "pos": pos,
		"hp": k.hp, "alive": true, "hitters": {}})


func _build_monkeys() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var body_mat := _mat(Color(0.45, 0.28, 0.12))
	var face_mat := _mat(Color(0.9, 0.75, 0.55))
	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.9
	var head := SphereMesh.new()
	head.radius = 0.3
	head.height = 0.6
	var shape := SphereShape3D.new()
	shape.radius = 0.6
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.12
	eye_mesh.height = 0.24
	var pupil_mesh := SphereMesh.new()
	pupil_mesh.radius = 0.05
	pupil_mesh.height = 0.1
	var eye_white := _mat(Color.WHITE)
	var eye_black := _mat(Color.BLACK)
	for z in [1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3, 3, 3, 3]:
		var b := _zone_bounds(z)
		var a := rng.randf() * TAU
		var r := rng.randf_range(b.x, b.y)
		var pos := Vector3(cos(a) * r, 0, sin(a) * r)
		var body := StaticBody3D.new()
		body.collision_layer = 2  # Spieler laufen durch, Klicks treffen trotzdem
		body.collision_mask = 0
		body.set_meta("monkey_index", monkeys.size())
		body.position = pos
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = body_mat
		mi.position.y = 0.5
		body.add_child(mi)
		var hi := MeshInstance3D.new()
		hi.mesh = head
		hi.material_override = face_mat
		hi.position = Vector3(0, 1.1, -0.15)
		body.add_child(hi)
		for side in [-1, 1]:  # Glupschaugen
			var eye := MeshInstance3D.new()
			eye.mesh = eye_mesh
			eye.material_override = eye_white
			eye.position = Vector3(0.12 * side, 1.2, -0.38)
			body.add_child(eye)
			var pupil := MeshInstance3D.new()
			pupil.mesh = pupil_mesh
			pupil.material_override = eye_black
			pupil.position = Vector3(0.12 * side + 0.02, 1.18, -0.47)
			body.add_child(pupil)
		var held := MeshInstance3D.new()
		held.mesh = log_mesh
		held.material_override = log_mat
		held.rotation.z = PI / 2
		held.position = Vector3(0, 1.6, 0)
		held.visible = false
		body.add_child(held)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position.y = 0.7
		body.add_child(cs)
		add_child(body)
		monkeys.append({"node": body, "held": held, "pos": pos, "target": pos, "state": "wander",
			"timer": 0.0, "hold": false, "zone": z, "cd": 5.0, "victim": 0, "flee_from": Vector3.ZERO})


func _set_truck_visible(i: int, on: bool) -> void:
	var t: Node3D = truck_nodes[i]
	t.visible = on
	for c in t.get_children():
		if c is StaticBody3D:
			c.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


# ---------------------------------------------------------------- Menue & HUD

func _panel_style(alpha := 0.82) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.13, 0.07, alpha)
	sb.border_color = Color(0.95, 0.75, 0.25)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(14)
	return sb


func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 19
	th.set_stylebox("panel", "PanelContainer", _panel_style())
	var btn := StyleBoxFlat.new()
	btn.bg_color = Color(0.95, 0.7, 0.15)
	btn.set_corner_radius_all(10)
	btn.set_content_margin_all(10)
	var btn_h := btn.duplicate()
	btn_h.bg_color = Color(1, 0.82, 0.35)
	var btn_d := btn.duplicate()
	btn_d.bg_color = Color(0.4, 0.4, 0.35)
	th.set_stylebox("normal", "Button", btn)
	th.set_stylebox("hover", "Button", btn_h)
	th.set_stylebox("pressed", "Button", btn_h)
	th.set_stylebox("focus", "Button", btn_h)
	th.set_stylebox("disabled", "Button", btn_d)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		th.set_color(c, "Button", Color(0.15, 0.08, 0.0))
	th.set_font_size("font_size", "Button", 22)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		th.set_color(c, "OptionButton", Color(0.95, 0.95, 0.9))
	var le := StyleBoxFlat.new()
	le.bg_color = Color(0, 0, 0, 0.4)
	le.set_corner_radius_all(8)
	le.set_content_margin_all(8)
	th.set_stylebox("normal", "LineEdit", le)
	th.set_stylebox("normal", "OptionButton", le)
	th.set_stylebox("hover", "OptionButton", le)
	th.set_stylebox("pressed", "OptionButton", le)
	th.set_stylebox("focus", "OptionButton", le)
	th.set_color("font_outline_color", "Label", Color.BLACK)
	th.set_constant("outline_size", "Label", 5)
	return th


func _lbl(parent: Node, size := 19, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = _make_theme()
	layer.add_child(ui_root)

	# Links oben: Geld, Rucksack, Werkzeug
	stats_panel = PanelContainer.new()
	stats_panel.position = Vector2(14, 14)
	stats_panel.custom_minimum_size = Vector2(300, 0)
	ui_root.add_child(stats_panel)
	var sv := VBoxContainer.new()
	stats_panel.add_child(sv)
	money_label = _lbl(sv, 34, Color(1, 0.85, 0.3))
	var bag_row := HBoxContainer.new()
	sv.add_child(bag_row)
	_lbl(bag_row).text = "Rucksack "
	bag_bar = ProgressBar.new()
	bag_bar.custom_minimum_size = Vector2(180, 22)
	bag_bar.show_percentage = false
	bag_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.65, 0.4, 0.15)
	fill.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(6)
	bag_bar.add_theme_stylebox_override("fill", fill)
	bag_bar.add_theme_stylebox_override("background", bg)
	bag_row.add_child(bag_bar)
	hud = _lbl(sv, 18)

	# Rechts oben: Laden
	shop_panel = PanelContainer.new()
	shop_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	shop_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	shop_panel.offset_right = -14
	shop_panel.offset_top = 14
	ui_root.add_child(shop_panel)
	var shv := VBoxContainer.new()
	shop_panel.add_child(shv)
	_lbl(shv, 24, Color(1, 0.85, 0.3)).text = "LADEN  (Tasten 1 bis 5)"
	shop_label = _lbl(shv, 18)

	# Links unten: Spieler, IP, Tasten
	info_label = _lbl(ui_root, 16, Color(0.9, 0.95, 0.85))
	info_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	info_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info_label.offset_left = 16
	info_label.offset_bottom = -12

	msg_label = _lbl(ui_root, 22)
	msg_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	msg_label.offset_top = -190
	msg_label.offset_left = -450
	msg_label.offset_right = 450
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	win_label = _lbl(ui_root, 44, Color(1, 0.85, 0.2))
	win_label.text = "IHR HABT DEN MEGA-BAUM GEFAELLT!"
	win_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	win_label.offset_top = 90
	win_label.offset_left = -450
	win_label.offset_right = 450
	win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_label.visible = false

	crosshair = _lbl(ui_root, 30)
	crosshair.text = "+"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	for c in [stats_panel, shop_panel, info_label, crosshair]:
		c.visible = false

	# Hauptmenue
	var menu_bg := ColorRect.new()
	menu_bg.color = Color(0.04, 0.12, 0.05, 0.75)
	menu_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(menu_bg)
	menu = menu_bg
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_bg.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)

	var title := _lbl(box, 44, Color(1, 0.82, 0.25))
	title.text = "DSCHUNGELSAEGE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _lbl(box, 17, Color(0.8, 0.95, 0.75))
	sub.text = "Faellt den Dschungel. Bis zum Mega-Baum."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Dein Name"
	name_edit.text = "Holzfaeller%d" % (randi() % 100)
	name_edit.max_length = 20
	box.add_child(name_edit)

	skin_pick = OptionButton.new()
	for sk in SKINS:
		skin_pick.add_item("Skin: " + sk.name)
	box.add_child(skin_pick)

	load_btn = Button.new()
	load_btn.text = "Spielstand laden und hosten"
	load_btn.pressed.connect(func(): _host(true))
	box.add_child(load_btn)

	var host_btn := Button.new()
	host_btn.text = "Neues Spiel hosten"
	host_btn.pressed.connect(func(): _host(false))
	box.add_child(host_btn)

	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "Code vom Host (z. B. KQ3-7XBA) oder IP"
	ip_edit.text = ""
	box.add_child(ip_edit)

	var join_btn := Button.new()
	join_btn.text = "Beitreten"
	join_btn.pressed.connect(_join)
	box.add_child(join_btn)

	_lbl(box, 20, Color(1, 0.85, 0.3)).text = "Spiele in deinem Netzwerk:"
	lan_box = VBoxContainer.new()
	box.add_child(lan_box)
	_lbl(lan_box, 15, Color(0.8, 0.85, 0.75)).text = "Suche..."
	lan_in = PacketPeerUDP.new()
	if lan_in.bind(LAN_PORT, "0.0.0.0") != OK:
		lan_in = null  # Port belegt (z. B. zweites Spiel auf demselben PC): dann ohne Liste

	var help := _lbl(box, 13, Color(0.85, 0.9, 0.8))
	help.text = "WASD laufen, Shift rennen, Leertaste springen, V Ego-Sicht, Linksklick hacken\n(auch Affen!), 1-5 kaufen, F5 speichern, F2 Code kopieren, Esc Maus frei."

	menu_status = _lbl(box, 17, Color(1, 0.6, 0.4))
	menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_status.custom_minimum_size = Vector2(480, 0)
	menu_status.text = Engine.get_meta("menu_msg", "")
	var ver := _lbl(panel.get_parent(), 14, Color(0.7, 0.8, 0.7))
	ver.text = "Version %d" % VERSION
	if not Engine.has_meta("update_checked") and not OS.get_cmdline_user_args().size():
		Engine.set_meta("update_checked", true)
		_check_update.call_deferred()
	load_btn.disabled = not FileAccess.file_exists(SAVE_PATH)


# ---------------------------------------------------------------- Auto-Update

func _check_update() -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 8.0
	var api := OS.get_environment("DS_UPDATE_API") if OS.has_environment("DS_UPDATE_API") else UPDATE_API  # nur zum Testen
	if http.request(api + "?t=%d" % Time.get_unix_time_from_system()) != OK:
		return
	var res: Array = await http.request_completed
	http.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		return  # offline oder kein Update-Server: einfach weiterspielen
	var data = JSON.parse_string(res[3].get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY:
		return
	var latest := int(data.get("version", 0))
	var url := str(data.get("pck", ""))
	if latest <= VERSION or not (url.begins_with("https://raw.githubusercontent.com/") or OS.has_environment("DS_UPDATE_API")):
		return
	menu_status.text = "Neue Version %d gefunden, lade Update..." % latest
	var dl := HTTPRequest.new()
	add_child(dl)
	dl.download_file = "user://update.tmp"
	dl.timeout = 120.0
	if dl.request(url) != OK:
		return
	res = await dl.request_completed
	dl.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		menu_status.text = "Update konnte nicht geladen werden. Du spielst Version %d." % VERSION
		return
	# Erst komplett laden, dann austauschen: ein abgebrochener Download macht nichts kaputt
	var dir := ProjectSettings.globalize_path("user://")
	DirAccess.rename_absolute(dir + "update.tmp", dir + "update.pck")
	var f := FileAccess.open("user://update_version.txt", FileAccess.WRITE)
	if f:
		f.store_string(str(latest))
		f.close()
	menu_status.text = "Update auf Version %d geladen! Spiel startet neu..." % latest
	await get_tree().create_timer(1.5).timeout
	OS.create_process(OS.get_executable_path(), [])
	get_tree().quit()


func notify_local(text: String) -> void:
	messages.append([text, Time.get_ticks_msec()])
	if messages.size() > 5:
		messages.pop_front()


func _show_menu(msg: String) -> void:
	if in_game and multiplayer.multiplayer_peer and multiplayer.is_server():
		save_game()
	in_game = false
	multiplayer.multiplayer_peer = null
	for p in players_node.get_children():
		p.queue_free()
	local_player = null
	carry.clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Engine.set_meta("menu_msg", msg)
	# Bei Wiedereinstieg bauen wir die Szene neu, damit kein alter Zustand uebrig bleibt
	get_tree().reload_current_scene.call_deferred()


func _process(delta: float) -> void:
	if saw_blade:
		saw_blade.rotate_y(delta * 12.0)
	day_time = fmod(day_time + delta / DAY_SECONDS, 1.0)
	_lan_tick(delta)
	_update_daylight()
	var mp := multiplayer.multiplayer_peer
	if not in_game or mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if multiplayer.is_server():
		_server_tick(delta)
	_local_auto(delta)
	_update_hud()


## Host ruft jede Sekunde ins Netzwerk "hier laeuft ein Spiel", das Menue hoert zu
func _lan_tick(delta: float) -> void:
	lan_acc += delta
	if lan_acc < 1.0:
		return
	lan_acc = 0.0
	var mp := multiplayer.multiplayer_peer
	if in_game and mp and multiplayer.is_server():
		if lan_out == null:
			lan_out = PacketPeerUDP.new()
			lan_out.set_broadcast_enabled(true)
			lan_out.set_dest_address("255.255.255.255", LAN_PORT)
		lan_out.put_packet(JSON.stringify({"g": "dschungelsaege", "n": my_name, "p": players_node.get_child_count()}).to_utf8_buffer())
	if lan_in == null or in_game or not menu.visible:
		return
	while lan_in.get_available_packet_count() > 0:
		var pkt := lan_in.get_packet()
		var ip := lan_in.get_packet_ip()
		var d = JSON.parse_string(pkt.get_string_from_utf8())
		if typeof(d) == TYPE_DICTIONARY and d.get("g", "") == "dschungelsaege":
			lan_games[ip] = [str(d.get("n", "?")).left(20), int(d.get("p", 1)), Time.get_ticks_msec()]
	for ip in lan_games.keys():
		if Time.get_ticks_msec() - int(lan_games[ip][2]) > 4000:
			lan_games.erase(ip)
	for c in lan_box.get_children():
		c.queue_free()
	if lan_games.is_empty():
		_lbl(lan_box, 15, Color(0.8, 0.85, 0.75)).text = "Keine gefunden. Code vom Host unten eingeben."
	for ip in lan_games:
		var b := Button.new()
		b.text = "Beitreten: Spiel von %s  (%d Spieler)" % [lan_games[ip][0], lan_games[ip][1]]
		b.pressed.connect(func():
			ip_edit.text = ip
			_join())
		lan_box.add_child(b)


func _update_daylight() -> void:
	# Sonne dreht sich einmal am Tag; nachts Mondlicht, Lagerfeuer leuchten heller
	var sun_h := -cos(day_time * TAU)  # -1 Mitternacht, 1 Mittag
	var day := clampf(sun_h * 2.0 + 0.5, 0.0, 1.0)
	sun.rotation = Vector3(-lerpf(0.25, 1.2, maxf(sun_h, 0.0)), 0.6 + day_time * TAU, 0)
	sun.light_energy = lerpf(0.12, 1.0, day)
	sun.light_color = Color(0.6, 0.7, 1.0).lerp(Color(1, 0.95, 0.85), day)
	sky_res.sky_top_color = Color(0.02, 0.03, 0.1).lerp(Color(0.3, 0.55, 0.85), day)
	sky_res.sky_horizon_color = Color(0.08, 0.1, 0.18).lerp(Color(0.7, 0.85, 0.75), day)
	sky_res.ground_horizon_color = sky_res.sky_horizon_color
	env_res.ambient_light_energy = lerpf(0.15, 0.5, day)
	env_res.fog_light_color = Color(0.05, 0.07, 0.1).lerp(Color(0.45, 0.6, 0.45), day)
	var flicker := 1.0 + sin(Time.get_ticks_msec() * 0.013) * 0.08 + sin(Time.get_ticks_msec() * 0.031) * 0.05
	for l in fire_lights:
		if is_instance_valid(l):
			l.light_energy = lerpf(4.0, 1.0, day) * flicker


@rpc("authority", "unreliable")
func sync_time(t: float) -> void:
	day_time = t


func _update_hud() -> void:
	var me := multiplayer.get_unique_id()
	money_label.text = "%s Geld" % _fmt(money)
	bag_bar.max_value = BAG[bag_level]
	bag_bar.value = carry.get(me, 0)
	var t := "%d / %d Holz,  je %d Geld%s\n" % [carry.get(me, 0), BAG[bag_level], log_price(), "  (+50% Nachtschicht!)" if is_night() else ""]
	t += "Werkzeug: %s\n" % TOOLS[tool_level].name
	t += "Zone %d von 3   |   %s" % [unlocked_zone, _clock()]
	hud.text = t
	var sh := ""
	sh += _shop_line(1, "Werkzeug", TOOLS[tool_level + 1].name if tool_level + 1 < TOOLS.size() else "", TOOLS[tool_level + 1].price if tool_level + 1 < TOOLS.size() else 0)
	sh += _shop_line(2, "Rucksack", "%d Platz" % BAG[bag_level + 1] if bag_level + 1 < BAG.size() else "", BAG_PRICE[bag_level + 1] if bag_level + 1 < BAG.size() else 0)
	sh += _shop_line(3, "Muehle", "Stufe %d" % (mill_level + 2) if mill_level + 1 < MILL_PRICE.size() else "", MILL_PRICE[mill_level + 1] if mill_level + 1 < MILL_PRICE.size() else 0)
	sh += _shop_line(4, "Weg frei", "Zone %d" % (unlocked_zone + 1) if unlocked_zone < 3 else "", ZONE_PRICE[unlocked_zone + 1] if unlocked_zone < 3 else 0)
	var truck_ok := truck_level < TRUCK_PRICE.size()
	sh += _shop_line(5, "Holzlaster", ("Zone %d" % (truck_level + 2)) if truck_ok else "", TRUCK_PRICE[truck_level] if truck_ok else 0)
	shop_label.text = sh.strip_edges()
	var info := "Spieler online: %d   |   FPS: %d" % [players_node.get_child_count(), Engine.get_frames_per_second()]
	if multiplayer.is_server():
		info += "\nBEITRITTS-CODE  %s   (F2 kopiert, F5 speichert)" % "   ".join(host_codes())
		if upnp_status != "" and not upnp_status.begins_with("Internet-IP"):
			info += "\n" + upnp_status
	info_label.text = info
	win_label.visible = won

	var now := Time.get_ticks_msec()
	var lines := PackedStringArray()
	if aim_text != "":
		lines.append(aim_text)
	for m in messages:
		if now - int(m[1]) < 7000:
			lines.append(m[0])
	msg_label.text = "\n".join(lines)


func _fmt(n: int) -> String:
	var s := str(abs(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _clock() -> String:
	var mins := int(day_time * 24.0 * 60.0)
	return "%02d:%02d Uhr" % [mins / 60, mins % 60]


func is_night() -> bool:
	return day_time < 0.25 or day_time > 0.8


func _shop_line(key: int, what: String, next: String, price: int) -> String:
	if next == "":
		return "[%d] %s: MAX\n" % [key, what]
	return "[%d] %s -> %s:  %s %s\n" % [key, what, next, _fmt(price), "OK" if money >= price else ""]


const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"


## IPv4 -> kurzer Code wie "KQ3-7XBA" (nur eine andere Schreibweise der IP, kein Server noetig)
func ip_to_code(ip: String) -> String:
	var parts := ip.split(".")
	if parts.size() != 4:
		return ""
	var n := 0
	for p in parts:
		n = n * 256 + clampi(p.to_int(), 0, 255)
	var out := ""
	for i in 7:
		out = CODE_CHARS[n % 32] + out
		n /= 32
	return out.left(3) + "-" + out.right(4)


func code_to_ip(code: String) -> String:
	var c := code.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if c.length() != 7:
		return ""
	var n := 0
	for ch in c:
		var v := CODE_CHARS.find(ch)
		if v < 0:
			return ""
		n = n * 32 + v
	return "%d.%d.%d.%d" % [(n >> 24) & 255, (n >> 16) & 255, (n >> 8) & 255, n & 255]


func host_codes() -> PackedStringArray:
	var out := PackedStringArray()
	if upnp_status.begins_with("Internet-IP"):
		out.append("Internet: " + ip_to_code(upnp_status.get_slice(": ", 1).get_slice(" ", 0)))
	for ip in _local_ips():
		out.append(("Radmin: " if ip.begins_with("26.") else "WLAN: ") + ip_to_code(ip))
	return out


func _local_ips() -> PackedStringArray:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


func log_price() -> int:
	return int(10 * pow(1.5, mill_level))


func sell_points() -> Array:
	var pts := [MILL_POS]
	for i in truck_level:
		pts.append(TRUCK_POS[i])
	return pts


## Holz einsammeln und verkaufen passiert automatisch, wenn man in der Naehe ist.
func _local_auto(delta: float) -> void:
	if local_player == null or not is_instance_valid(local_player):
		return
	var me := multiplayer.get_unique_id()
	var pp := local_player.global_position
	pickup_acc -= delta
	if pickup_acc <= 0.0 and carry.get(me, 0) < BAG[bag_level]:
		for id in logs:
			var l: Node3D = logs[id]
			if l.global_position.distance_to(pp) < 2.2:
				pickup_acc = 0.12
				req_pickup.rpc_id(1, id)
				break
	sell_acc -= delta
	if sell_acc <= 0.0 and carry.get(me, 0) > 0:
		for p in sell_points():
			if _flat(pp).distance_to(_flat(p)) < 9.0:
				sell_acc = 0.6
				req_sell.rpc_id(1)
				break


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


# ---------------------------------------------------------------- Netzwerk

func _host(load_save: bool) -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, 8)
	if err != OK:
		menu_status.text = "Konnte nicht hosten (laeuft das Spiel schon? Port %d belegt?)" % PORT
		return
	multiplayer.multiplayer_peer = peer
	if load_save:
		load_game()
	_start_game()
	# Router-Port automatisch oeffnen, damit Freunde ueber das Internet beitreten koennen
	upnp_status = "Router: versuche Port %d zu oeffnen..." % PORT
	upnp_thread = Thread.new()
	upnp_thread.start(_upnp_work)


func _upnp_work() -> void:
	var u := UPNP.new()
	var msg := ""
	var ok := false
	if u.discover(2000, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
		if u.add_port_mapping(PORT, PORT, "Dschungelsaege", "UDP") == UPNP.UPNP_RESULT_SUCCESS:
			msg = "Internet-IP fuer Freunde: %s  (Router-Port automatisch geoeffnet)" % u.query_external_address()
			ok = true
		else:
			msg = "Router hat die Port-Freigabe abgelehnt. Freunde von woanders: alle Radmin VPN nutzen."
	else:
		msg = "Router-Port nicht automatisch geoeffnet. Freunde von woanders: alle Radmin VPN nutzen."
	_upnp_done.call_deferred(msg, u if ok else null)


func _upnp_done(msg: String, u: UPNP) -> void:
	if upnp_thread:
		upnp_thread.wait_to_finish()
		upnp_thread = null
	upnp_status = msg
	upnp_obj = u


func _exit_tree() -> void:
	if upnp_thread and upnp_thread.is_started():
		upnp_thread.wait_to_finish()
	if upnp_obj:
		upnp_obj.delete_port_mapping(PORT, "UDP")


func _join() -> void:
	var addr := ip_edit.text.strip_edges()
	if not addr.contains("."):
		addr = code_to_ip(addr)
		if addr == "":
			menu_status.text = "Den Code gibt es nicht. Er sieht so aus: ABC-DEFG"
			return
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(addr, PORT)
	if err != OK:
		menu_status.text = "Ungueltige IP."
		return
	multiplayer.multiplayer_peer = peer
	menu_status.text = "Verbinde mit %s ..." % addr
	join_token += 1
	get_tree().create_timer(10.0).timeout.connect(_join_timeout.bind(join_token))


func _join_timeout(token: int) -> void:
	if token != join_token or in_game:
		return
	_show_menu("Keine Verbindung zum Host. Pruefe: 1) Stimmt die IP (steht beim Host links unten)? 2) Hat der Host bei der Windows-Firewall auf Zulassen geklickt? 3) Seid ihr nicht im selben WLAN, nutzt alle Radmin VPN und die IP daraus.")


func _on_connected() -> void:
	req_hello.rpc_id(1, VERSION)
	_start_game()
	_spawn_player(1)  # Der Host ist immer Spieler 1


func _start_game() -> void:
	my_name = name_edit.text.strip_edges()
	if my_name == "":
		my_name = "Holzfaeller"
	in_game = true
	my_skin = skin_pick.selected
	if lan_in:
		lan_in.close()  # Port fuer andere Spiele auf diesem PC freigeben
		lan_in = null
	menu.visible = false
	for c in [stats_panel, shop_panel, info_label, crosshair]:
		c.visible = true
	local_player = _spawn_player(multiplayer.get_unique_id())
	notify_local("Faellt Baeume, bringt das Holz zur Saegemuehle. Ziel: der Mega-Baum in der Mitte!")


func _on_peer_connected(id: int) -> void:
	_spawn_player(id)
	if multiplayer.is_server():
		_send_team(id, "")
		var alive := PackedByteArray()
		var hp := PackedFloat32Array()
		for t in trees:
			alive.append(1 if t.alive else 0)
			hp.append(t.hp)
		sync_trees.rpc_id(id, alive, hp)
		var ids := PackedInt32Array()
		var pos := PackedVector3Array()
		for lid in logs:
			ids.append(lid)
			pos.append(logs[lid].position)
		sync_logs.rpc_id(id, ids, pos)
		sync_carry.rpc_id(id, carry)
		sync_time.rpc_id(id, day_time)


func _on_peer_disconnected(id: int) -> void:
	var p := players_node.get_node_or_null(str(id))
	if p:
		p.queue_free()
	if multiplayer.is_server():
		# Holz aus dem Rucksack faellt auf den Boden, damit nichts verloren geht
		var n: int = carry.get(id, 0)
		if n > 0 and p:
			for i in n:
				_server_spawn_log(p.global_position + Vector3(randf_range(-1.5, 1.5), 0.3, randf_range(-1.5, 1.5)))
		carry.erase(id)
		sync_carry.rpc(carry)


func _spawn_player(id: int) -> Node3D:
	if players_node.has_node(str(id)):
		return players_node.get_node(str(id))
	var p: CharacterBody3D = Player.new()
	p.name = str(id)
	p.peer_id = id
	p.main = self
	p.position = SPAWN + Vector3(randf_range(-4, 4), 0, randf_range(-3, 3))
	players_node.add_child(p)
	return p


func _player(id: int) -> Node3D:
	return players_node.get_node_or_null(str(id))


func _sender() -> int:
	var s := multiplayer.get_remote_sender_id()
	return 1 if s == 0 else s


func _send_team(to: int, msg: String) -> void:
	var data := [money, tool_level, bag_level, mill_level, unlocked_zone, truck_level, won]
	if to == 0:
		sync_team.rpc(data, msg)
	else:
		sync_team.rpc_id(to, data, msg)


@rpc("authority", "call_local", "reliable")
func sync_team(data: Array, msg: String) -> void:
	if data.size() < 7:
		return
	money = data[0]
	tool_level = clampi(data[1], 0, TOOLS.size() - 1)
	bag_level = clampi(data[2], 0, BAG.size() - 1)
	mill_level = clampi(data[3], 0, MILL_PRICE.size() - 1)
	var zone: int = clampi(data[4], 1, 3)
	for z in [2, 3]:
		if zone >= z:
			for n in wall_nodes[z]:
				if is_instance_valid(n):
					n.queue_free()
			wall_nodes[z].clear()
	unlocked_zone = zone
	truck_level = clampi(data[5], 0, TRUCK_PRICE.size())
	for i in truck_nodes.size():
		_set_truck_visible(i, i < truck_level)
	won = data[6]
	if msg != "":
		notify_local(msg)


@rpc("any_peer", "reliable")
func req_hello(v: int) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if v != VERSION:
		kicked.rpc_id(id, "Du hast Version %d, der Host Version %d. Startet beide das Spiel neu, dann updatet es sich." % [v, VERSION])
		get_tree().create_timer(0.5).timeout.connect(func():
			if multiplayer.multiplayer_peer:
				multiplayer.multiplayer_peer.disconnect_peer(id))


@rpc("authority", "reliable")
func kicked(msg: String) -> void:
	Engine.set_meta("kick_msg", msg)


@rpc("authority", "call_local", "reliable")
func notify(msg: String) -> void:
	notify_local(msg)


# ---------------------------------------------------------------- Baeume

@rpc("any_peer", "call_local", "reliable")
func req_chop(idx: int) -> void:
	if not multiplayer.is_server() or idx < 0 or idx >= trees.size():
		return
	var sender := _sender()
	var t: Dictionary = trees[idx]
	var k: Dictionary = KINDS[t.kind]
	var p := _player(sender)
	if p == null or not t.alive or t.zone > unlocked_zone:
		return
	if _flat(p.global_position).distance_to(t.pos) > k.r + 4.5:
		return
	var now := Time.get_ticks_msec()
	if now - int(last_hit.get(sender, 0)) < TOOLS[tool_level].cd * 700.0:
		return  # zu schnell geklickt
	last_hit[sender] = now
	if k.team:
		t.hitters[sender] = now
		var n := 0
		for h in t.hitters.values():
			if now - int(h) < 1500:
				n += 1
		if n < 2:
			if now - int(last_warn.get(sender, 0)) > 2500:
				last_warn[sender] = now
				notify.rpc_id(sender, "%s ist zu dick! Hackt mindestens zu zweit gleichzeitig." % k.name)
			return
	t.hp = max(0.0, t.hp - TOOLS[tool_level].dmg)
	if t.hp > 0.0:
		set_tree_hp.rpc(idx, t.hp)
		return
	t.alive = false
	var dir: Vector3 = t.pos - _flat(p.global_position)
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	fell_tree.rpc(idx, dir)
	_after_fall(idx, dir, p.player_name, sender)


func _after_fall(idx: int, dir: Vector3, who: String, chopper: int) -> void:
	await get_tree().create_timer(1.0).timeout
	if not in_game:
		return
	var t: Dictionary = trees[idx]
	var k: Dictionary = KINDS[t.kind]
	var a: Vector3 = t.pos + dir * (k.r + 1.0)
	var b: Vector3 = t.pos + dir * k.h
	for pl in players_node.get_children():
		var pp := _flat(pl.global_position)
		# Wer faellt oder direkt am Stamm steht, wird nie getroffen (Baum faellt von ihm weg)
		if pl.peer_id == chopper or pp.distance_to(t.pos) < k.r + 5.0:
			continue
		var closest := Geometry3D.get_closest_point_to_segment(pp, a, b)
		if pp.distance_to(closest) < k.r + 1.3:
			squash_player.rpc(pl.peer_id)
			notify.rpc("%s wurde vom Baum plattgemacht!" % pl.player_name)
	if t.kind == 4:
		money += WIN_REWARD
		won = true
		_send_team(0, "GEWONNEN! %s hat den Mega-Baum zu Fall gebracht! +%d Geld" % [who, WIN_REWARD])
		save_game()
		return
	for i in k.wood:
		var f: float = (i + 1.0) / (k.wood + 1.0)
		_server_spawn_log(t.pos + dir * (k.h * f) + Vector3(randf_range(-0.6, 0.6), 0.3, randf_range(-0.6, 0.6)))
	await get_tree().create_timer(REGROW_SECONDS).timeout
	if in_game and not t.alive:
		t.alive = true
		t.hp = k.hp
		regrow.rpc(idx)


@rpc("authority", "call_local", "reliable")
func set_tree_hp(idx: int, hp: float) -> void:
	if idx >= 0 and idx < trees.size():
		trees[idx].hp = hp


@rpc("authority", "call_local", "reliable")
func fell_tree(idx: int, dir: Vector3) -> void:
	if idx < 0 or idx >= trees.size():
		return
	var t: Dictionary = trees[idx]
	t.alive = false
	t.hp = 0.0
	t.shape.set_deferred("disabled", true)
	var root: Node3D = t.root
	var axis := Vector3.UP.cross(dir).normalized()
	if axis.length() < 0.5:
		axis = Vector3.RIGHT
	var tw := create_tween()
	tw.tween_method(func(v: float): root.basis = Basis(axis, v * PI / 2.0), 0.0, 1.0, 1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.4)
	tw.tween_callback(func(): root.visible = false)


@rpc("authority", "call_local", "reliable")
func regrow(idx: int) -> void:
	if idx < 0 or idx >= trees.size():
		return
	var t: Dictionary = trees[idx]
	t.alive = true
	t.hp = KINDS[t.kind].hp
	t.root.basis = Basis.IDENTITY
	t.root.visible = true
	t.shape.set_deferred("disabled", false)


@rpc("authority", "call_local", "reliable")
func sync_trees(alive: PackedByteArray, hp: PackedFloat32Array) -> void:
	for i in min(trees.size(), alive.size(), hp.size()):
		var t: Dictionary = trees[i]
		t.hp = hp[i]
		t.alive = alive[i] == 1
		t.root.visible = t.alive
		t.shape.set_deferred("disabled", not t.alive)


@rpc("authority", "call_local", "reliable")
func squash_player(peer: int) -> void:
	var p := _player(peer)
	if p:
		p.squash()


# ---------------------------------------------------------------- Holz

func _server_spawn_log(pos: Vector3) -> void:
	pos.y = 0.3
	var id := next_log_id
	next_log_id += 1
	if logs.size() >= MAX_LOGS:  # aelteste Stamm verschwindet, damit das Spiel fluessig bleibt
		remove_log.rpc(logs.keys().min())
	spawn_log.rpc(id, pos)


@rpc("authority", "call_local", "reliable")
func spawn_log(id: int, pos: Vector3) -> void:
	if logs.has(id):
		return
	var mi := MeshInstance3D.new()
	mi.mesh = log_mesh
	mi.material_override = log_mat
	mi.position = pos
	mi.rotation = Vector3(PI / 2, randf() * TAU, 0)
	add_child(mi)
	logs[id] = mi


@rpc("authority", "call_local", "reliable")
func remove_log(id: int) -> void:
	if logs.has(id):
		logs[id].queue_free()
		logs.erase(id)


@rpc("authority", "call_local", "reliable")
func sync_logs(ids: PackedInt32Array, pos: PackedVector3Array) -> void:
	for i in min(ids.size(), pos.size()):
		spawn_log(ids[i], pos[i])


@rpc("authority", "call_local", "reliable")
func sync_carry(c: Dictionary) -> void:
	carry = c


@rpc("authority", "call_local", "reliable")
func set_carry(peer: int, n: int) -> void:
	carry[peer] = n


@rpc("any_peer", "call_local", "reliable")
func req_pickup(id: int) -> void:
	if not multiplayer.is_server() or not logs.has(id):
		return
	var sender := _sender()
	var p := _player(sender)
	var n: int = carry.get(sender, 0)
	if p == null or n >= BAG[bag_level]:
		return
	if logs[id].global_position.distance_to(p.global_position) > 4.5:
		return
	remove_log.rpc(id)
	set_carry.rpc(sender, n + 1)


@rpc("any_peer", "call_local", "reliable")
func req_sell() -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var p := _player(sender)
	var n: int = carry.get(sender, 0)
	if p == null or n <= 0:
		return
	var near := false
	for pt in sell_points():
		if _flat(p.global_position).distance_to(_flat(pt)) < 11.0:
			near = true
	if not near:
		return
	var earned := n * log_price()
	if is_night():
		earned = int(earned * 1.5)
	money += earned
	set_carry.rpc(sender, 0)
	_send_team(0, "%s hat %d Holz verkauft: +%d Geld" % [p.player_name, n, earned])


# ---------------------------------------------------------------- Laden

@rpc("any_peer", "call_local", "reliable")
func req_buy(kind: int) -> void:
	if not multiplayer.is_server():
		return
	var p := _player(_sender())
	var who: String = p.player_name if p else "Jemand"
	var price := 0
	var what := ""
	match kind:
		1:
			if tool_level + 1 >= TOOLS.size():
				return
			price = TOOLS[tool_level + 1].price
			what = TOOLS[tool_level + 1].name
		2:
			if bag_level + 1 >= BAG.size():
				return
			price = BAG_PRICE[bag_level + 1]
			what = "groesseren Rucksack"
		3:
			if mill_level + 1 >= MILL_PRICE.size():
				return
			price = MILL_PRICE[mill_level + 1]
			what = "schnellere Muehle"
		4:
			if unlocked_zone >= 3:
				return
			price = ZONE_PRICE[unlocked_zone + 1]
			what = "den Weg in Zone %d" % (unlocked_zone + 1)
		5:
			if truck_level >= TRUCK_PRICE.size():
				return
			if unlocked_zone < truck_level + 2:
				notify.rpc_id(_sender(), "Erst Zone %d freischlagen (Taste 4), dann kann der Laster dorthin." % (truck_level + 2))
				return
			price = TRUCK_PRICE[truck_level]
			what = "einen Holzlaster"
		_:
			return
	if money < price:
		notify.rpc_id(_sender(), "Nicht genug Geld! Ihr braucht %d." % price)
		return
	money -= price
	match kind:
		1: tool_level += 1
		2: bag_level += 1
		3: mill_level += 1
		4: unlocked_zone += 1
		5: truck_level += 1
	_send_team(0, "%s hat %s gekauft!" % [who, what])


# ---------------------------------------------------------------- Affen (laufen nur auf dem Host)

func _server_tick(delta: float) -> void:
	autosave_acc += delta
	if autosave_acc >= AUTOSAVE_SECONDS:
		autosave_acc = 0.0
		save_game()
		notify_local("Automatisch gespeichert.")
	monkey_acc += delta
	while monkey_acc >= 0.05:
		monkey_acc -= 0.05
		for i in monkeys.size():
			_monkey_step(i, 0.05)
	monkey_send_acc += delta
	if monkey_send_acc >= 0.1:
		monkey_send_acc = 0.0
		var pos := PackedVector3Array()
		var hold := PackedByteArray()
		for m in monkeys:
			pos.append(m.pos)
			hold.append(1 if m.hold else 0)
		sync_monkeys.rpc(pos, hold)
		if Engine.get_process_frames() % 30 == 0:
			sync_time.rpc(day_time)


func _monkey_step(i: int, dt: float) -> void:
	var m: Dictionary = monkeys[i]
	m.cd = max(0.0, m.cd - dt)
	m.timer -= dt
	var speed := 3.0
	match m.state:
		"wander":
			if m.timer <= 0.0 or m.pos.distance_to(m.target) < 1.0:
				var b := _zone_bounds(m.zone)
				var a := randf() * TAU
				var r := randf_range(b.x, b.y)
				m.target = Vector3(cos(a) * r, 0, sin(a) * r)
				m.timer = randf_range(4.0, 10.0)
			if m.cd <= 0.0 and not m.hold:
				var best := 0
				var best_d := 14.0
				for pl in players_node.get_children():
					if int(carry.get(pl.peer_id, 0)) <= 0:
						continue
					var d: float = _flat(pl.global_position).distance_to(m.pos)
					if d < best_d and _zone_of_radius(_flat(pl.global_position).length()) == m.zone:
						best = pl.peer_id
						best_d = d
				if best != 0:
					m.state = "chase"
					m.victim = best
		"chase":
			speed = 6.0
			var v := _player(m.victim)
			if v == null or int(carry.get(m.victim, 0)) <= 0 or _flat(v.global_position).distance_to(m.pos) > 22.0:
				m.state = "wander"
				m.cd = 4.0
			else:
				m.target = _flat(v.global_position)
				if m.pos.distance_to(m.target) < 1.6:
					carry[m.victim] = int(carry[m.victim]) - 1
					set_carry.rpc(m.victim, carry[m.victim])
					notify.rpc("Ein Affe hat %s ein Holz geklaut! Hau ihn, dann laesst er es fallen." % v.player_name)
					m.hold = true
					m.state = "flee"
					m.timer = 7.0
					m.flee_from = m.target
		"flee":
			speed = 7.5
			var away: Vector3 = m.pos - m.flee_from
			away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
			m.target = m.pos + away * 5.0
			if m.timer <= 0.0:
				if m.hold:
					m.hold = false
					_server_spawn_log(m.pos)
				m.state = "wander"
				m.cd = 8.0
	var to: Vector3 = m.target - m.pos
	if to.length() > 0.05:
		m.pos += to.normalized() * min(speed * dt, to.length())
	# Affen bleiben in ihrer Zone
	var b := _zone_bounds(m.zone)
	var r: float = m.pos.length()
	if r > 0.01:
		m.pos = m.pos / r * clamp(r, b.x, b.y)
	m.node.position = m.pos
	m.held.visible = m.hold
	if to.length() > 0.1:
		m.node.rotation.y = atan2(-to.x, -to.z)


@rpc("authority", "unreliable_ordered")
func sync_monkeys(pos: PackedVector3Array, hold: PackedByteArray) -> void:
	for i in min(monkeys.size(), pos.size(), hold.size()):
		var m: Dictionary = monkeys[i]
		var to: Vector3 = pos[i] - m.pos
		if to.length() > 0.05:
			m.node.rotation.y = atan2(-to.x, -to.z)
		m.pos = pos[i]
		m.hold = hold[i] == 1
		m.held.visible = m.hold


func _physics_process(delta: float) -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.is_server():
		return
	for m in monkeys:  # weiche Bewegung bei den Gaesten
		m.node.position = m.node.position.lerp(m.pos, min(1.0, delta * 10.0))


@rpc("any_peer", "call_local", "reliable")
func req_hit_monkey(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= monkeys.size():
		return
	var p := _player(_sender())
	var m: Dictionary = monkeys[i]
	if p == null or _flat(p.global_position).distance_to(m.pos) > 6.0:
		return
	if m.hold:
		m.hold = false
		_server_spawn_log(m.pos + Vector3(0, 0, 1))
		notify.rpc("%s hat dem Affen das Holz wieder abgenommen!" % p.player_name)
	m.state = "flee"
	m.flee_from = _flat(p.global_position)
	m.timer = 4.0
	m.cd = 10.0


# ---------------------------------------------------------------- Speichern

func save_game() -> void:
	if multiplayer.multiplayer_peer == null or not multiplayer.is_server():
		return
	var data := {"version": 1, "money": money, "tool": tool_level, "bag": bag_level, "mill": mill_level,
		"zone": unlocked_zone, "truck": truck_level, "won": won}
	# Erst in eine Zwischendatei schreiben, dann umbenennen: so geht der Spielstand nie kaputt
	var tmp := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		notify_local("Speichern fehlgeschlagen!")
		return
	f.store_string(JSON.stringify(data))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(SAVE_PATH))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		notify_local("Spielstand war beschaedigt, starte neu.")
		return
	money = int(data.get("money", 0))
	var arr := [money, int(data.get("tool", 0)), int(data.get("bag", 0)), int(data.get("mill", 0)),
		int(data.get("zone", 1)), int(data.get("truck", 0)), bool(data.get("won", false))]
	sync_team(arr, "Spielstand geladen.")


func _unhandled_input(event: InputEvent) -> void:
	if in_game and event.is_action_pressed("copy_ip") and multiplayer.is_server():
		var codes := "   ".join(host_codes())
		DisplayServer.clipboard_set(codes)
		notify_local("Code kopiert: " + codes)
	if in_game and event.is_action_pressed("save"):
		if multiplayer.is_server():
			save_game()
			notify_local("Gespeichert!")
		else:
			notify_local("Nur der Host kann speichern (der Spielstand liegt bei ihm).")


# ---------------------------------------------------------------- Tests

func _selftest() -> void:
	await get_tree().create_timer(1.5).timeout
	var ok := true
	if multiplayer.is_server():
		money = 0
		var me := _player(1)
		# Kleinen Baum in Zone 1 faellen
		var idx := -1
		for i in trees.size():
			if trees[i].kind == 0:
				idx = i
				break
		me.position = trees[idx].pos + Vector3(2, 0.5, 0)
		await get_tree().create_timer(0.3).timeout
		for n in 10:
			req_chop(idx)
			await get_tree().create_timer(0.5).timeout
		ok = ok and not trees[idx].alive
		await get_tree().create_timer(1.5).timeout
		ok = ok and logs.size() >= 1
		for id in logs.keys():
			if not logs.has(id):
				continue
			me.position = logs[id].position + Vector3(0, 0.5, 0)
			await get_tree().create_timer(0.3).timeout
		print("carry after pickup=", carry.get(1, 0))
		ok = ok and int(carry.get(1, 0)) >= 1
		me.position = MILL_POS + Vector3(0, 0.5, -3)
		await get_tree().create_timer(1.2).timeout
		print("money after sell=", money)
		ok = ok and money >= 10
		# Affe klaut Holz
		carry[1] = 2
		me.position = monkeys[0].pos + Vector3(3, 0.5, 0)
		await get_tree().create_timer(2.5).timeout
		print("carry after monkey=", carry.get(1, 0))
		ok = ok and int(carry.get(1, 0)) < 2
		# Riesenbaum allein: darf nicht klappen
		var g := -1
		for i in trees.size():
			if trees[i].kind == 3:
				g = i
				break
		unlocked_zone = 3
		me.position = trees[g].pos + Vector3(trees[g].pos.normalized().x * 3.5, 0.5, trees[g].pos.normalized().z * 3.5)
		await get_tree().create_timer(0.3).timeout
		req_chop(g)
		ok = ok and trees[g].hp == KINDS[3].hp
		unlocked_zone = 1
		money = 100
		req_buy(1)
		ok = ok and tool_level == 1 and money == 40
		save_game()
		money = 0
		load_game()
		ok = ok and money == 40 and tool_level == 1
		await get_tree().create_timer(2.0).timeout
	else:
		await get_tree().create_timer(9.0).timeout
	var alive := 0
	for t in trees:
		alive += 1 if t.alive else 0
	print("SELFTEST %s id=%d players=%d money=%d tool=%d alive=%d logs=%d" % ["OK" if ok else "FAIL",
		multiplayer.get_unique_id(), players_node.get_child_count(), money, tool_level, alive, logs.size()])
	get_tree().quit()


func _shot() -> void:
	if "--back" in OS.get_cmdline_user_args() and local_player:
		local_player.yaw = PI
	if "--night" in OS.get_cmdline_user_args():
		day_time = 0.95
	if "--fp" in OS.get_cmdline_user_args() and local_player:
		local_player.toggle_view()
	await get_tree().create_timer(3.0).timeout
	get_viewport().get_texture().get_image().save_png("user://shot.png")
	get_tree().quit()
