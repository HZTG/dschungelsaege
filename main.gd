extends Node3D
## Dschungelsaege: Hauptszene. Welt, Menues, Netzwerk, Wirtschaft und Spielstand.
## Der Host (Spieler 1) entscheidet ueber alles Wichtige; die anderen bekommen Kopien.

const VERSION := 5  # bei jedem Update erhoehen (fuer eine neue .exe auch BUILD_VERSION in boot.gd)
const UPDATE_API := "https://raw.githubusercontent.com/HZTG/dschungelsaege/main/update/version.json"
const PORT := 7777
const LAN_PORT := 7778
const SAVE_PATH := "user://spielstand.json"
const AUTOSAVE_SECONDS := 60.0
const DAY_SECONDS := 720.0

const SPAWN := Vector3(0, 1, 268)
const MILL_POS := Vector3(0, 0, 288)
const TRUCK_POS := [Vector3(12, 0, 178), Vector3(12, 0, 88)]
const ZONE_R := [300.0, 190.0, 100.0]  # Aussenradius von Zone 1, 2, 3
const MEGA_R := 14.0
const CHUNK := 40.0
const MAX_DROPS := 400
const TEMPLES := [Vector3(-170, 0, 190), Vector3(150, 0, -40), Vector3(-120, 0, -100), Vector3(55, 0, -50)]

# Gebaeude im Camp
const BUILDINGS := {
	"schmiede": {"name": "Schmiede", "pos": Vector3(-15, 0, 270)},
	"rucksack": {"name": "Rucksack-Laden", "pos": Vector3(15, 0, 270)},
	"muehle": {"name": "Saegemuehle", "pos": Vector3(0, 0, 288)},
	"garage": {"name": "Laster-Garage", "pos": Vector3(16, 0, 290)},
	"auktion": {"name": "Holz-Auktion", "pos": Vector3(-14, 0, 289)},
	"rad": {"name": "Gluecksrad", "pos": Vector3(-9, 0, 256)},
	"huette": {"name": "Helfer-Huette", "pos": Vector3(19, 0, 254)},
}
# Idle-Helfer: verdienen automatisch Geld pro Sekunde (auch offline, halb so viel)
const HELPERS := [
	{"name": "Holzfaeller-Lehrling", "price": 150.0, "rate": 1.0, "color": Color(0.9, 0.3, 0.3)},
	{"name": "Fleissiger Biber", "price": 2000.0, "rate": 10.0, "color": Color(0.55, 0.35, 0.18)},
	{"name": "Zahmer Affe", "price": 25000.0, "rate": 90.0, "color": Color(0.45, 0.28, 0.15)},
	{"name": "Holz-Elefant", "price": 400000.0, "rate": 1000.0, "color": Color(0.6, 0.6, 0.68)},
	{"name": "Saege-Roboter", "price": 8000000.0, "rate": 12000.0, "color": Color(0.75, 0.8, 0.9)},
]
const OFFLINE_MAX := 8.0 * 3600.0

const KINDS := [
	{"name": "Baum", "r": 0.35, "h": 7.0, "hp": 30.0, "wood": 1, "team": false, "leaf": Color(0.45, 0.85, 0.3)},
	{"name": "Dicker Baum", "r": 0.6, "h": 11.0, "hp": 140.0, "wood": 2, "team": false, "leaf": Color(0.3, 0.75, 0.35)},
	{"name": "Urwaldbaum", "r": 1.0, "h": 16.0, "hp": 900.0, "wood": 4, "team": false, "leaf": Color(0.2, 0.62, 0.32)},
	{"name": "Riesenbaum", "r": 2.0, "h": 24.0, "hp": 6000.0, "wood": 8, "team": true, "leaf": Color(0.15, 0.55, 0.4)},
	{"name": "MEGA-BAUM", "r": 5.0, "h": 55.0, "hp": 400000.0, "wood": 0, "team": true, "leaf": Color(0.65, 0.35, 0.95)},
]
const ZONE_LOG_VALUE := [0, 10, 60, 400]   # Wert eines Holzstamms je Zone
const ZONE_PRICE := [0, 0, 1500, 60000]
const TRUCK_PRICE := [5000, 150000]
const TOOL_TIERS := [
	{"name": "Holzaxt", "cd": 0.45}, {"name": "Stahlaxt", "cd": 0.38}, {"name": "Kettensaege", "cd": 0.16},
	{"name": "Turbo-Saege", "cd": 0.13}, {"name": "Laser-Saege", "cd": 0.11}, {"name": "Quanten-Saege", "cd": 0.09},
]
const WEAPONS := [
	{"name": "Steinschleuder", "price": 400, "range": 32.0, "dmg": 1, "cd": 0.6},
	{"name": "Speer", "price": 6000, "range": 22.0, "dmg": 3, "cd": 1.0},
]
const ITEMS := {
	"kokos": {"name": "Kokosnuss", "color": Color(0.55, 0.36, 0.2), "sell": 30, "use": "Schneller laufen (60 s)"},
	"melone": {"name": "Melone", "color": Color(0.35, 0.8, 0.3), "sell": 50, "use": "Doppelt so stark hacken (60 s)"},
	"banane": {"name": "Banane", "color": Color(1, 0.88, 0.2), "sell": 20, "use": "Affen lassen dich in Ruhe (90 s)"},
	"gold": {"name": "Goldene Frucht", "color": Color(1, 0.75, 0.05), "sell": 1500, "use": "Doppeltes Geld fuers Team (60 s)"},
	"juwel": {"name": "Tempel-Juwel", "color": Color(0.3, 0.9, 1.0), "sell": 6000, "use": ""},
}
const SKINS := [
	{"name": "Rotes Karohemd", "a": Color(0.85, 0.15, 0.15), "b": Color(0.2, 0.05, 0.05), "hat": Color(0.25, 0.25, 0.3)},
	{"name": "Blaues Karohemd", "a": Color(0.2, 0.4, 0.85), "b": Color(0.05, 0.05, 0.2), "hat": Color(0.9, 0.2, 0.15)},
	{"name": "Gruenes Karohemd", "a": Color(0.2, 0.65, 0.25), "b": Color(0.05, 0.2, 0.05), "hat": Color(1, 0.65, 0.1)},
	{"name": "Gelb-Schwarz", "a": Color(1, 0.85, 0.15), "b": Color(0.1, 0.1, 0.1), "hat": Color(0.1, 0.1, 0.1)},
	{"name": "Rosa Bonbon", "a": Color(1, 0.55, 0.75), "b": Color(0.6, 0.2, 0.4), "hat": Color(1, 1, 1)},
	{"name": "Holzfaeller-Profi", "a": Color(0.6, 0.38, 0.15), "b": Color(0.9, 0.7, 0.25), "hat": Color(1, 0.8, 0.1)},
]
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var Player = preload("res://player.gd")

# Team (Host bestimmt)
var money := 0.0
var tool_level := 0
var bag_level := 0
var mill_level := 0
var unlocked_zone := 1
var truck_level := 0
var weapon_level := 0       # 0 nichts, 1 Schleuder, 2 Speer
var won := false
var helpers: Array = [0, 0, 0, 0, 0]   # Anzahl je Helfer-Art
var helper_nodes: Array = []
var helper_root: Node3D           # sichtbare Helfer im Camp
var helper_shown := []
var double_until := 0.0     # Restsekunden "doppeltes Geld"
var stats := {}             # Name -> {holz, baeume, gepflanzt}
# Pro Spieler
var carry := {}             # peer -> Anzahl Staemme
var carry_val := {}         # peer -> Wert im Rucksack
var inv := {}               # peer -> {item: Anzahl} (nur Host)
var my_inv := {}
var buffs := {}             # peer -> {art: Endzeit in s} (nur Host)
var my_buffs := {}          # art -> Endzeit (lokal, msec)

# Welt
var trees: Array = []
var tree_mms := {}
var leaf_mats: Array = []
var bark_mat: StandardMaterial3D
var drops := {}             # id -> {node, type}
var drop_val := {}          # id -> Wert (nur Host)
var monkeys: Array = []
var temple_ready: Array = []
var temple_chests: Array = []
var wall_nodes := {2: [], 3: []}
var truck_nodes: Array = []
var fire_lights: Array = []
var saw_blade: Node3D
var wheel: Node3D
var log_mesh: CylinderMesh
var log_mat: StandardMaterial3D
var item_mesh: SphereMesh
var item_mats := {}
var players_node: Node3D
var sun: DirectionalLight3D
var env_res: Environment
var sky_res: ProceduralSkyMaterial
var day_time := 0.3

# UI
var ui_root: Control
var menu: Control
var menu_status: Label
var name_edit: LineEdit
var ip_edit: LineEdit
var load_btn: Button
var skin_pick: OptionButton
var lan_box: VBoxContainer
var stats_panel: Control
var money_label: Label
var bag_bar: ProgressBar
var hud: Label
var info_label: Label
var msg_label: Label
var win_label: Label
var crosshair: Label
var prompt_label: Label
var overlay: PanelContainer
var overlay_title: Label
var overlay_body: VBoxContainer
var overlay_kind := ""
var overlay_acc := 0.0
var aim_text := ""
var messages: Array = []

# Netzwerk & Sonstiges
var my_name := "Holzfaeller"
var my_skin := 0
var local_player: Node3D
var in_game := false
var next_drop_id := 1
var last_hit := {}
var last_warn := {}
var last_shot := {}
var monkey_acc := 0.0
var monkey_send_acc := 0.0
var autosave_acc := 0.0
var stats_acc := 0.0
var fruit_acc := 0.0
var pickup_acc := 0.0
var sell_acc := 0.0
var lan_out: PacketPeerUDP
var lan_in: PacketPeerUDP
var lan_acc := 0.0
var lan_games := {}
var upnp_status := ""
var upnp_thread: Thread
var upnp_obj: UPNP
var join_token := 0


func _ready() -> void:
	print("Dschungelsaege Version ", VERSION)
	_setup_input()
	_build_world()
	_build_ui()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): _show_menu("Verbindung fehlgeschlagen. Stimmt der Code? Ist der Host online?"))
	multiplayer.server_disconnected.connect(func(): _show_menu(Engine.get_meta("kick_msg", "Der Host hat das Spiel beendet.")))
	get_tree().auto_accept_quit = false

	var args: PackedStringArray = PackedStringArray() if Engine.has_meta("args_done") else OS.get_cmdline_user_args()
	Engine.set_meta("args_done", true)  # nach Rueckkehr ins Menue nicht nochmal automatisch beitreten
	for arg in args:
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


func _exit_tree() -> void:
	if upnp_thread and upnp_thread.is_started():
		upnp_thread.wait_to_finish()
	if upnp_obj:
		upnp_obj.delete_port_mapping(PORT, "UDP")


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
	_add_keys("interact", [KEY_E])
	_add_keys("inventory", [KEY_TAB, KEY_I])
	for pair in [["chop", MOUSE_BUTTON_LEFT], ["shoot", MOUSE_BUTTON_RIGHT]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			var mb := InputEventMouseButton.new()
			mb.button_index = pair[1]
			InputMap.action_add_event(pair[0], mb)


func _add_keys(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _unhandled_input(event: InputEvent) -> void:
	if not in_game:
		return
	if event.is_action_pressed("inventory"):
		open_overlay("" if overlay_kind == "inventar" else "inventar")
	elif event.is_action_pressed("interact"):
		if overlay_kind != "":
			open_overlay("")
		else:
			_interact()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE and overlay_kind != "":
		open_overlay("")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("copy_ip") and multiplayer.is_server():
		var codes := "   ".join(host_codes())
		DisplayServer.clipboard_set(codes)
		notify_local("Code kopiert: " + codes)
	elif event.is_action_pressed("save"):
		if multiplayer.is_server():
			save_game()
			notify_local("Gespeichert!")
		else:
			notify_local("Nur der Host kann speichern (der Spielstand liegt bei ihm).")


# ---------------------------------------------------------------- Zahlen & Formeln (exponentiell)

func fmt(n: float) -> String:
	var a: float = absf(n)
	var units := ["", "K", "Mio", "Mrd", "Bio", "Brd", "Trio"]
	var i := 0
	while a >= 1000.0 and i < units.size() - 1:
		a /= 1000.0
		i += 1
	var s := ""
	if i == 0:
		s = str(int(a))
	elif a < 10:
		s = "%.2f %s" % [a, units[i]]
	elif a < 100:
		s = "%.1f %s" % [a, units[i]]
	else:
		s = "%d %s" % [int(a), units[i]]
	return ("-" if n < 0 else "") + s


func tool_tier() -> int:
	return mini(tool_level / 5, TOOL_TIERS.size() - 1)


func tool_name() -> String:
	return "%s Stufe %d" % [TOOL_TIERS[tool_tier()].name, tool_level + 1]


func tool_dmg() -> float:
	return 10.0 * pow(1.32, tool_level)


func tool_cd() -> float:
	return TOOL_TIERS[tool_tier()].cd


func tool_price() -> float:
	return 40.0 * pow(1.58, tool_level)


func bag_cap_at(lvl: int) -> int:
	return 3 + lvl * 2 + int(pow(1.18, lvl))


func bag_cap() -> int:
	return bag_cap_at(bag_level)


func bag_price() -> float:
	return 30.0 * pow(1.52, bag_level)


func mill_mult() -> float:
	return pow(1.25, mill_level)


func mill_price() -> float:
	return 60.0 * pow(1.62, mill_level)


func money_mult() -> float:
	return (1.5 if is_night() else 1.0) * (2.0 if double_until > 0.0 else 1.0)


func helper_price(i: int) -> float:
	return HELPERS[i].price * pow(1.15, int(helpers[i]))


func helper_income() -> float:
	var r := 0.0
	for i in HELPERS.size():
		r += HELPERS[i].rate * int(helpers[i])
	return r * mill_mult() * money_mult()


func item_value(key: String) -> float:
	return ITEMS[key].sell * pow(4.0, unlocked_zone - 1) * mill_mult()


func is_night() -> bool:
	return day_time < 0.25 or day_time > 0.8


# ---------------------------------------------------------------- Welt-Bausteine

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


func _mesh(mesh: Mesh, pos: Vector3, color: Color, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(color)
	parent.add_child(mi)
	return mi


func _cyl(top: float, bottom: float, h: float, segs := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = segs
	return c


func _sphere(r: float, squash := 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 * squash
	return s


func _label(text: String, pos: Vector3, parent: Node, size := 96) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 16
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(1, 0.95, 0.75)
	parent.add_child(l)
	return l


func _glow(mi: MeshInstance3D, c: Color, e: float) -> void:
	var m: StandardMaterial3D = mi.material_override
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e


# ---------------------------------------------------------------- Welt

func _build_world() -> void:
	log_mesh = _cyl(0.25, 0.25, 1.6, 10)
	log_mat = _mat(Color(0.6, 0.38, 0.2))
	item_mesh = _sphere(0.35)
	for k in ITEMS:
		var m := _mat(ITEMS[k].color)
		if k in ["gold", "juwel"]:
			m.emission_enabled = true
			m.emission = ITEMS[k].color
			m.emission_energy_multiplier = 1.5
		item_mats[k] = m

	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	sky_res = ProceduralSkyMaterial.new()
	sky.sky_material = sky_res
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.fog_enabled = true
	e.fog_density = 0.007
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.25  # kraeftige, suesse Farben
	env.environment = e
	env_res = e
	add_child(env)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)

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
	grad.set_color(0, Color(0.25, 0.55, 0.18))
	grad.set_color(1, Color(0.5, 0.62, 0.25))
	grad.add_point(0.55, Color(0.32, 0.6, 0.2))
	ntex.color_ramp = grad
	gmat.albedo_texture = ntex
	gmat.uv1_scale = Vector3(40, 40, 1)
	gmat.roughness = 1.0
	gmat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	gmi.material_override = gmat
	ground.add_child(gmi)
	add_child(ground)
	var road := MeshInstance3D.new()  # Erdweg vom Camp zur Mitte
	var rm := PlaneMesh.new()
	rm.size = Vector2(7, ZONE_R[0])
	road.mesh = rm
	road.position = Vector3(0, 0.02, ZONE_R[0] / 2.0)
	road.material_override = _mat(Color(0.62, 0.45, 0.28))
	add_child(road)

	_build_ring(ZONE_R[0] + 1.0, Color(0.1, 0.35, 0.12), self)
	for z in [2, 3]:
		var holder := Node3D.new()
		add_child(holder)
		wall_nodes[z].append(holder)
		_build_ring(ZONE_R[z - 1], Color(0.2, 0.5, 0.15) if z == 2 else Color(0.35, 0.25, 0.5), holder)
		_label("ZONE %d GESPERRT\n[E] Weg freischlagen" % z, Vector3(0, 7, ZONE_R[z - 1] + 1.5), holder, 110)

	_build_camp()
	for i in TRUCK_POS.size():
		var t := Node3D.new()
		add_child(t)
		var p: Vector3 = TRUCK_POS[i]
		_truck(p, t)
		_label("HOLZLASTER\nHolz hier abgeben", p + Vector3(0, 6, 0), t, 80)
		_campfire(p + Vector3(-7, 0, 0), t)
		truck_nodes.append(t)
		_set_truck_visible(i, false)
	for i in TEMPLES.size():
		_build_temple(i, TEMPLES[i])

	_build_trees()
	_build_plants()
	_build_monkeys()

	players_node = Node3D.new()
	players_node.name = "Players"
	add_child(players_node)


func _truck(p: Vector3, parent: Node) -> void:
	_box(Vector3(3, 2.2, 6), p + Vector3(0, 1.7, 0.5), Color(0.95, 0.45, 0.15), parent)
	_box(Vector3(3, 2.4, 2.2), p + Vector3(0, 1.8, -3.6), Color(1, 0.85, 0.25), parent)
	_box(Vector3(2.6, 0.9, 0.1), p + Vector3(0, 2.3, -4.75), Color(0.6, 0.85, 1.0), parent, false)
	for x in [-1.5, 1.5]:
		for z in [-3.4, 2.2]:
			var w := _mesh(_cyl(0.6, 0.6, 0.4), p + Vector3(x, 0.6, z), Color(0.15, 0.15, 0.18), parent)
			w.rotation.z = PI / 2
	for i in 3:
		var l := MeshInstance3D.new()
		l.mesh = log_mesh
		l.material_override = log_mat
		l.rotation.x = PI / 2
		l.position = p + Vector3(-0.6 + i * 0.6, 3.1, 0.5)
		l.scale = Vector3(1, 3, 1)
		parent.add_child(l)


func _build_camp() -> void:
	var camp := Node3D.new()
	add_child(camp)
	# Saegemuehle
	var mp: Vector3 = BUILDINGS.muehle.pos
	_box(Vector3(10, 5, 6), mp + Vector3(0, 2.5, 4), Color(0.75, 0.5, 0.3), camp)
	var roof := _mesh(_cyl(0.0, 7.5, 3.0, 4), mp + Vector3(0, 6.5, 4), Color(0.85, 0.25, 0.2), camp)
	roof.rotation.y = PI / 4
	saw_blade = _mesh(_cyl(1.6, 1.6, 0.1), mp + Vector3(0, 2.2, 0.6), Color(0.85, 0.85, 0.9), camp)
	saw_blade.rotation.x = PI / 2
	_label("SAEGEMUEHLE\nHolz abgeben, [E] Upgrades", mp + Vector3(0, 10, 2), camp)
	# Schmiede mit Ofen
	var sp: Vector3 = BUILDINGS.schmiede.pos
	_box(Vector3(6, 3.5, 5), sp + Vector3(-1, 1.75, 0), Color(0.55, 0.55, 0.6), camp)
	_mesh(_cyl(0.0, 4.8, 2.0, 4), sp + Vector3(-1, 4.5, 0), Color(0.35, 0.35, 0.45), camp)
	_box(Vector3(1, 5, 1), sp + Vector3(-3, 4, -1.5), Color(0.4, 0.3, 0.3), camp)
	var oven := _mesh(_sphere(1.0, 0.8), sp + Vector3(2.8, 1.0, 0), Color(0.6, 0.3, 0.2), camp)
	oven.scale = Vector3(1.3, 1, 1.3)
	_glow(_mesh(_sphere(0.55), sp + Vector3(2.8, 0.9, -0.75), Color(1, 0.5, 0.1), camp), Color(1, 0.4, 0.05), 4.0)
	_box(Vector3(1.2, 0.8, 0.6), sp + Vector3(1.5, 0.4, 2.5), Color(0.25, 0.25, 0.3), camp)  # Amboss
	_label("SCHMIEDE\n[E] Werkzeug & Waffen", sp + Vector3(0, 7, 0), camp, 80)
	# Rucksack-Laden (Zelt)
	var rp: Vector3 = BUILDINGS.rucksack.pos
	_mesh(_cyl(0.0, 4.0, 4.5, 6), rp + Vector3(0, 2.25, 0), Color(0.95, 0.75, 0.3), camp)
	_mesh(_sphere(0.9), rp + Vector3(2.5, 0.8, -2), Color(0.5, 0.35, 0.2), camp)
	_label("RUCKSACK-LADEN\n[E] groessere Rucksaecke", rp + Vector3(0, 6.5, 0), camp, 80)
	# Garage
	var gp: Vector3 = BUILDINGS.garage.pos
	_box(Vector3(8, 4, 8), gp + Vector3(0, 2, 3), Color(0.45, 0.55, 0.7), camp)
	_label("LASTER-GARAGE\n[E] Holzlaster kaufen", gp + Vector3(0, 7, 3), camp, 80)
	# Auktion
	var ap: Vector3 = BUILDINGS.auktion.pos
	_box(Vector3(4, 1.2, 2), ap + Vector3(0, 0.6, 0), Color(0.7, 0.45, 0.25), camp)
	_box(Vector3(0.2, 3, 0.2), ap + Vector3(-1.8, 1.5, 0), Color(0.5, 0.3, 0.15), camp, false)
	_box(Vector3(0.2, 3, 0.2), ap + Vector3(1.8, 1.5, 0), Color(0.5, 0.3, 0.15), camp, false)
	_box(Vector3(4.4, 0.2, 2.4), ap + Vector3(0, 3, 0), Color(0.95, 0.3, 0.3), camp, false)
	_label("HOLZ-AUKTION\n[E] Holz versteigern", ap + Vector3(0, 5, 0), camp, 80)
	# Gluecksrad
	var wp: Vector3 = BUILDINGS.rad.pos
	_box(Vector3(0.4, 3.5, 0.4), wp + Vector3(0, 1.75, 0), Color(0.5, 0.3, 0.15), camp)
	wheel = Node3D.new()
	wheel.position = wp + Vector3(0, 3.5, -0.4)
	camp.add_child(wheel)
	var cols := [Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.3, 0.8, 0.4), Color(0.3, 0.6, 1), Color(0.9, 0.4, 0.9), Color(1, 0.6, 0.2)]
	for i in 12:
		var a := TAU * i / 12.0
		var seg := _box(Vector3(0.5, 1.6, 0.1), Vector3(-sin(a) * 0.8, cos(a) * 0.8, 0), cols[i % cols.size()], wheel, false)
		seg.rotation.z = a
	_label("GLUECKSRAD\n[E] drehen", wp + Vector3(0, 6.2, 0), camp, 80)
	# Helfer-Huette (Baumhaus-Stil)
	var hp: Vector3 = BUILDINGS.huette.pos
	_box(Vector3(5, 3, 4), hp + Vector3(0, 1.5, 1), Color(0.6, 0.42, 0.25), camp)
	var hroof := _mesh(_cyl(0.0, 4.2, 2.2, 4), hp + Vector3(0, 4.1, 1), Color(0.3, 0.65, 0.3), camp)
	hroof.rotation.y = PI / 4
	_box(Vector3(1.2, 2.0, 0.1), hp + Vector3(0, 1.0, -1.05), Color(0.35, 0.22, 0.1), camp, false)
	_label("HELFER-HUETTE\n[E] Helfer anheuern", hp + Vector3(0, 6.5, 1), camp, 80)
	helper_root = Node3D.new()
	camp.add_child(helper_root)
	# Lagerfeuer mit Sitzstaemmen
	_campfire(SPAWN + Vector3(0, -1, -6), camp)
	_campfire(MILL_POS + Vector3(9, 0, -4), camp)
	for a in 4:
		var l := MeshInstance3D.new()
		l.mesh = log_mesh
		l.material_override = log_mat
		l.position = SPAWN + Vector3(cos(a * PI / 2) * 2.5, -0.75, -6 + sin(a * PI / 2) * 2.5)
		l.rotation = Vector3(0, a * PI / 2, PI / 2)
		l.scale = Vector3(1.2, 1.4, 1.2)
		camp.add_child(l)


func _build_temple(i: int, p: Vector3) -> void:
	var t := Node3D.new()
	add_child(t)
	for s in 4:
		var w := 10.0 - s * 2.2
		_box(Vector3(w, 1.4, w), p + Vector3(0, 0.7 + s * 1.4, 0), Color(0.62, 0.62, 0.52).darkened(s * 0.06), t)
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2, 0.8, 0.8)
	var chest := _mesh(bm, p + Vector3(0, 6.0, 0), Color(1, 0.8, 0.2), t)
	_glow(chest, Color(1, 0.7, 0.1), 1.5)
	temple_chests.append(chest)
	temple_ready.append(true)
	_label("TEMPEL\n[E] Schatz", p + Vector3(0, 8.5, 0), t, 70)


func _build_ring(r: float, color: Color, parent: Node) -> void:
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


func _campfire(pos: Vector3, parent: Node) -> void:
	var f := Node3D.new()
	f.position = pos
	parent.add_child(f)
	for i in 4:
		var l := MeshInstance3D.new()
		l.mesh = log_mesh
		l.material_override = log_mat
		l.rotation = Vector3(PI / 2, i * PI / 4, 0)
		l.position.y = 0.2
		f.add_child(l)
	var flame := MeshInstance3D.new()
	flame.mesh = _cyl(0.0, 0.5, 1.2, 8)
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


func _blocked(pos: Vector3) -> bool:
	if absf(pos.x) < 5.0 and pos.z > 0.0:  # Weg freihalten
		return true
	if absf(pos.x) < 24.0 and pos.z > 248.0:  # Camp
		return true
	for p in TRUCK_POS + TEMPLES:
		if pos.distance_to(Vector3(p.x, 0, p.z)) < 13.0:
			return true
	for z in [1, 2]:  # nicht direkt an den Waenden
		if absf(pos.length() - ZONE_R[z]) < 3.0:
			return true
	return false


## Baeume: tausende als MultiMesh in 40-m-Bloecken (schnell zu zeichnen), Kollision je Baum.
func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	bark_mat = _mat(Color(0.55, 0.36, 0.22))
	var vc := StandardMaterial3D.new()
	vc.vertex_color_use_as_albedo = true
	vc.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	vc.specular_mode = BaseMaterial3D.SPECULAR_TOON
	var parts := []  # je Art: [Stamm, Krone, Kollisionsform]
	for k in KINDS:
		var trunk := _cyl(k.r * 0.75, k.r, k.h, 8)
		trunk.rings = 1
		var crown := SphereMesh.new()
		crown.radial_segments = 10
		crown.rings = 5
		crown.radius = k.r * 4.0 + 1.4
		crown.height = crown.radius * 1.6
		var shape := CylinderShape3D.new()
		shape.radius = k.r
		shape.height = k.h
		parts.append([trunk, crown, shape])
		leaf_mats.append(_mat(k.leaf))

	var spots := {}
	var data: Dictionary = {}  # MultiMesh-Schluessel -> [Transforms, Farben]
	var counts := {1: 5200, 2: 3800, 3: 1700}
	var dens := {1: 3.2, 2: 3.4, 3: 3.8}
	for z in [1, 2, 3]:
		var b := _zone_bounds(z)
		var placed := 0
		var tries := 0
		while placed < counts[z] and tries < 250000:
			tries += 1
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf_range(b.x * b.x, b.y * b.y))
			var pos := Vector3(cos(a) * r, 0, sin(a) * r)
			if _blocked(pos) or _too_close(pos, spots, dens[z]):
				continue
			var roll := rng.randf()
			var kind := 0
			if z == 1:
				kind = 0 if roll < 0.85 else 1
			elif z == 2:
				kind = 1 if roll < 0.55 else (2 if roll < 0.9 else 3)
			else:
				kind = 2 if roll < 0.55 else 3
			var cell := Vector2i(floori(pos.x / 5.0), floori(pos.z / 5.0))
			if not spots.has(cell):
				spots[cell] = []
			spots[cell].append(pos)
			_add_tree(pos, kind, z, parts[kind], rng, data)
			placed += 1
	_add_mega(parts[4])
	for key in data:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var kind := int(key.get_slice("|", 1))
		var part: String = key.get_slice("|", 2)
		mm.mesh = parts[kind][0] if part == "t" else parts[kind][1]
		mm.instance_count = data[key][0].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, data[key][0][i])
			mm.set_instance_color(i, data[key][1][i])
		tree_mms[key] = mm
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = vc
		mmi.visibility_range_end = 170.0
		mmi.visibility_range_end_margin = 15.0
		if part == "c2":
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


func _too_close(pos: Vector3, spots: Dictionary, min_d: float) -> bool:
	var c := Vector2i(floori(pos.x / 5.0), floori(pos.z / 5.0))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for s in spots.get(c + Vector2i(dx, dz), []):
				if pos.distance_to(s) < min_d:
					return true
	return false


func _add_tree(pos: Vector3, kind: int, zone: int, p: Array, rng: RandomNumberGenerator, data: Dictionary) -> void:
	var k: Dictionary = KINDS[kind]
	var body := StaticBody3D.new()
	body.position = pos
	body.set_meta("tree_index", trees.size())
	var cs := CollisionShape3D.new()
	cs.shape = p[2]
	cs.position.y = k.h / 2.0
	body.add_child(cs)
	add_child(body)
	var s := rng.randf_range(0.85, 1.15)
	var rot := Basis(Vector3.UP, rng.randf() * TAU)
	var leaf: Color = k.leaf.lightened(rng.randf() * 0.15).darkened(rng.randf() * 0.15)
	leaf.h = fmod(leaf.h + rng.randf_range(-0.04, 0.04) + 1.0, 1.0)
	var bark := Color(0.55, 0.36, 0.22).darkened(rng.randf() * 0.2)
	var xt := Transform3D(rot.scaled(Vector3(1, s, 1)), pos + Vector3(0, k.h * s / 2.0, 0))
	var xc := Transform3D(rot.scaled(Vector3.ONE * s * rng.randf_range(0.85, 1.15)), pos + Vector3(0, k.h * s, 0))
	var xc2 := Transform3D(rot.scaled(Vector3.ONE * s * 0.6), pos + rot * Vector3(k.r * 2.5 + 0.8, k.h * s * 0.8, 0))
	var chunk := Vector2i(floori(pos.x / CHUNK), floori(pos.z / CHUNK))
	var slots := []
	for item in [["t", xt, bark], ["c", xc, leaf], ["c2", xc2, leaf.darkened(0.1)]]:
		var key := "%d,%d|%d|%s" % [chunk.x, chunk.y, kind, item[0]]
		if not data.has(key):
			data[key] = [[], []]
		slots.append([key, data[key][0].size()])
		data[key][0].append(item[1])
		data[key][1].append(item[2])
	trees.append({"body": body, "shape": cs, "kind": kind, "zone": zone, "pos": pos, "hp": k.hp, "alive": true,
		"hitters": {}, "slots": slots, "xf": [xt, xc, xc2], "leaf": leaf, "planted": false})


func _add_mega(p: Array) -> void:
	var k: Dictionary = KINDS[4]
	var root := StaticBody3D.new()
	root.set_meta("tree_index", trees.size())
	var cs := CollisionShape3D.new()
	cs.shape = p[2]
	cs.position.y = k.h / 2.0
	root.add_child(cs)
	_mesh(p[0], Vector3(0, k.h / 2.0, 0), Color(0.5, 0.3, 0.5), root)
	_glow(_mesh(_sphere(26.0, 0.6), Vector3(0, k.h, 0), k.leaf, root), Color(0.6, 0.25, 1.0), 0.7)
	add_child(root)
	trees.append({"body": root, "shape": cs, "kind": 4, "zone": 3, "pos": Vector3.ZERO, "hp": k.hp, "alive": true,
		"hitters": {}, "root": root, "planted": false, "leaf": k.leaf})


## Baum-Darstellung: 0 = steht, 1 = Stumpf, 2 = Setzling
func _show_tree(idx: int, state: int) -> void:
	var t: Dictionary = trees[idx]
	if t.has("root"):
		t.root.visible = state == 0
		return
	var k: Dictionary = KINDS[t.kind]
	for i in 3:
		var mm: MultiMesh = tree_mms[t.slots[i][0]]
		var xf: Transform3D = t.xf[i]
		var out := Transform3D(Basis().scaled(Vector3.ONE * 0.001), t.pos)
		if state == 0:
			out = xf
		elif i == 0:  # Stumpf bleibt stehen
			var sy: float = minf(0.9, k.h * 0.1) / k.h
			out = Transform3D(xf.basis.orthonormalized().scaled(Vector3(1, sy, 1)), t.pos + Vector3(0, k.h * sy / 2.0, 0))
		elif i == 1 and state == 2:  # kleiner Setzling
			out = Transform3D(Basis().scaled(Vector3.ONE * 0.18), t.pos + Vector3(0, 1.0, 0))
		mm.set_instance_transform(t.slots[i][1], out)


## Bueschel, Farne, Blumen, Pilze und Steine (alles MultiMesh, in Bloecken)
func _build_plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 555
	var bush := SphereMesh.new()
	bush.radius = 0.9
	bush.height = 1.1
	bush.radial_segments = 8
	bush.rings = 4
	var fern := _cyl(0.0, 0.35, 1.0, 5)
	fern.rings = 1
	var flower := SphereMesh.new()
	flower.radius = 0.18
	flower.height = 0.3
	flower.radial_segments = 6
	flower.rings = 3
	var mush := _cyl(0.0, 0.45, 0.35, 8)
	mush.rings = 1
	var rock := SphereMesh.new()
	rock.radius = 0.8
	rock.height = 1.0
	rock.radial_segments = 6
	rock.rings = 3
	_scatter(bush, 9000, [Color(0.2, 0.55, 0.2), Color(0.3, 0.65, 0.25)], Vector2(0.6, 1.6), 0.25, rng)
	_scatter(fern, 12000, [Color(0.3, 0.7, 0.2), Color(0.45, 0.8, 0.25)], Vector2(0.6, 1.4), 0.3, rng)
	_scatter(flower, 6000, [Color(1, 0.4, 0.6), Color(1, 0.9, 0.3), Color(0.7, 0.5, 1), Color(1, 1, 1)], Vector2(0.8, 1.4), 0.3, rng)
	_scatter(mush, 1500, [Color(0.95, 0.2, 0.2), Color(0.9, 0.6, 0.3)], Vector2(0.7, 1.5), 0.3, rng)
	_scatter(rock, 1200, [Color(0.6, 0.6, 0.62), Color(0.5, 0.5, 0.48)], Vector2(0.5, 2.0), 0.1, rng)


func _scatter(mesh: Mesh, count: int, colors: Array, scale_range: Vector2, yoff: float, rng: RandomNumberGenerator) -> void:
	var per := {}
	for i in count:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * (ZONE_R[0] - 2.0)
		var pos := Vector3(cos(a) * r, 0, sin(a) * r)
		var sc := rng.randf_range(scale_range.x, scale_range.y)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.7, 1.3), sc))
		var c: Color = colors[rng.randi() % colors.size()]
		if absf(pos.x) < 4.0 and pos.z > 0.0:
			continue  # nicht auf dem Weg
		var chunk := Vector2i(floori(pos.x / CHUNK), floori(pos.z / CHUNK))
		if not per.has(chunk):
			per[chunk] = [[], []]
		per[chunk][0].append(Transform3D(b, pos + Vector3(0, yoff * sc, 0)))
		per[chunk][1].append(c.darkened(rng.randf() * 0.15))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	for chunk in per:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = per[chunk][0].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, per[chunk][0][i])
			mm.set_instance_color(i, per[chunk][1][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 110.0
		mmi.visibility_range_end_margin = 10.0
		add_child(mmi)


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_monkeys() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var fur := _mat(Color(0.55, 0.33, 0.15))
	var face := _mat(Color(0.98, 0.8, 0.6))
	var white := _mat(Color.WHITE)
	var black := _mat(Color.BLACK)
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	for z in [1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3]:
		var b := _zone_bounds(z)
		var a := rng.randf() * TAU
		var r := rng.randf_range(b.x, b.y)
		var pos := Vector3(cos(a) * r, 0, sin(a) * r)
		var body := StaticBody3D.new()
		body.collision_layer = 2  # Spieler laufen durch, Klicks und Schuesse treffen
		body.collision_mask = 0
		body.set_meta("monkey_index", monkeys.size())
		body.position = pos
		var vis := Node3D.new()  # wird beim Huepfen bewegt
		body.add_child(vis)
		_part(vis, _sphere(0.42, 1.1), fur, Vector3(0, 0.55, 0))
		_part(vis, _sphere(0.3, 1.1), face, Vector3(0, 0.5, -0.18))
		_part(vis, _sphere(0.38), fur, Vector3(0, 1.2, 0))
		_part(vis, _sphere(0.25, 0.8), face, Vector3(0, 1.1, -0.28))
		for side in [-1, 1]:
			_part(vis, _sphere(0.15, 0.6), face, Vector3(0.38 * side, 1.25, 0)).rotation.z = PI / 2
			_part(vis, _sphere(0.13), white, Vector3(0.13 * side, 1.32, -0.3))
			_part(vis, _sphere(0.06), black, Vector3(0.13 * side + 0.02, 1.3, -0.42))
			_part(vis, _cyl(0.07, 0.08, 0.6, 8), fur, Vector3(0.42 * side, 0.6, -0.05)).rotation.z = 0.5 * side
		_part(vis, _cyl(0.04, 0.07, 1.0, 8), fur, Vector3(0, 0.75, 0.55)).rotation.x = -0.9
		var held := _part(vis, log_mesh, log_mat, Vector3(0, 1.75, 0))
		held.rotation.z = PI / 2
		held.visible = false
		var stars := Label3D.new()
		stars.text = "* * *"
		stars.font_size = 60
		stars.modulate = Color(1, 0.9, 0.2)
		stars.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		stars.position.y = 1.9
		stars.visible = false
		vis.add_child(stars)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position.y = 0.8
		body.add_child(cs)
		add_child(body)
		monkeys.append({"node": body, "vis": vis, "held": held, "stars": stars, "pos": pos, "target": pos,
			"state": "wander", "timer": 0.0, "hold": false, "zone": z, "cd": 5.0, "victim": 0,
			"flee_from": Vector3.ZERO, "hp": 3, "hop": rng.randf() * TAU, "stolen": 10.0})


func _set_truck_visible(i: int, on: bool) -> void:
	var t: Node3D = truck_nodes[i]
	t.visible = on
	for c in t.get_children():
		if c is StaticBody3D:
			c.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


# ---------------------------------------------------------------- UI

func _panel_style(alpha := 0.85) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.2, 0.12, alpha)
	sb.border_color = Color(1, 0.8, 0.3)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(14)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	return sb


func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 19
	th.set_stylebox("panel", "PanelContainer", _panel_style())
	var btn := StyleBoxFlat.new()
	btn.bg_color = Color(1, 0.72, 0.2)
	btn.set_corner_radius_all(12)
	btn.set_content_margin_all(8)
	btn.border_color = Color(0.6, 0.35, 0.05)
	btn.border_width_bottom = 4
	var btn_h: StyleBoxFlat = btn.duplicate()
	btn_h.bg_color = Color(1, 0.85, 0.4)
	var btn_d: StyleBoxFlat = btn.duplicate()
	btn_d.bg_color = Color(0.45, 0.45, 0.4)
	btn_d.border_color = Color(0.3, 0.3, 0.28)
	th.set_stylebox("normal", "Button", btn)
	th.set_stylebox("hover", "Button", btn_h)
	th.set_stylebox("pressed", "Button", btn_h)
	th.set_stylebox("focus", "Button", btn_h)
	th.set_stylebox("disabled", "Button", btn_d)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		th.set_color(c, "Button", Color(0.2, 0.1, 0.0))
	th.set_font_size("font_size", "Button", 19)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		th.set_color(c, "OptionButton", Color(0.95, 0.95, 0.9))
	var le := StyleBoxFlat.new()
	le.bg_color = Color(0, 0, 0, 0.4)
	le.set_corner_radius_all(10)
	le.set_content_margin_all(8)
	th.set_stylebox("normal", "LineEdit", le)
	for st in ["normal", "hover", "pressed", "focus"]:
		th.set_stylebox(st, "OptionButton", le)
	th.set_color("font_outline_color", "Label", Color(0.05, 0.1, 0.05))
	th.set_constant("outline_size", "Label", 6)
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

	stats_panel = PanelContainer.new()
	stats_panel.position = Vector2(14, 14)
	stats_panel.custom_minimum_size = Vector2(320, 0)
	ui_root.add_child(stats_panel)
	var sv := VBoxContainer.new()
	stats_panel.add_child(sv)
	money_label = _lbl(sv, 36, Color(1, 0.85, 0.3))
	var bag_row := HBoxContainer.new()
	sv.add_child(bag_row)
	_lbl(bag_row).text = "Rucksack "
	bag_bar = ProgressBar.new()
	bag_bar.custom_minimum_size = Vector2(190, 22)
	bag_bar.show_percentage = false
	bag_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.75, 0.48, 0.2)
	fill.set_corner_radius_all(8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(8)
	bag_bar.add_theme_stylebox_override("fill", fill)
	bag_bar.add_theme_stylebox_override("background", bg)
	bag_row.add_child(bag_bar)
	hud = _lbl(sv, 17)

	info_label = _lbl(ui_root, 15, Color(0.92, 0.97, 0.88))
	info_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	info_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info_label.offset_left = 16
	info_label.offset_bottom = -12

	var keys := _lbl(ui_root, 15, Color(0.92, 0.97, 0.88))
	keys.text = "[Tab] Inventar   [E] Benutzen   [Rechtsklick] Waffe   [V] Ego-Sicht"
	keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	keys.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys.offset_right = -16
	keys.offset_bottom = -12

	msg_label = _lbl(ui_root, 22)
	msg_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	msg_label.offset_top = -210
	msg_label.offset_left = -480
	msg_label.offset_right = 480
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	prompt_label = _lbl(ui_root, 26, Color(1, 0.9, 0.4))
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	prompt_label.offset_top = 40
	prompt_label.offset_left = -400
	prompt_label.offset_right = 400
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	win_label = _lbl(ui_root, 46, Color(1, 0.85, 0.2))
	win_label.text = "IHR HABT DEN MEGA-BAUM GEFAELLT!"
	win_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	win_label.offset_top = 90
	win_label.offset_left = -480
	win_label.offset_right = 480
	win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_label.visible = false

	crosshair = _lbl(ui_root, 30)
	crosshair.text = "+"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	# Fenster fuer Inventar und Gebaeude
	var oc := CenterContainer.new()
	oc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	oc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(oc)
	overlay = PanelContainer.new()
	overlay.custom_minimum_size = Vector2(780, 0)
	oc.add_child(overlay)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 8)
	overlay.add_child(ov)
	overlay_title = _lbl(ov, 30, Color(1, 0.85, 0.3))
	overlay_body = VBoxContainer.new()
	overlay_body.add_theme_constant_override("separation", 8)
	ov.add_child(overlay_body)
	_lbl(ov, 14, Color(0.8, 0.85, 0.75)).text = "[Esc] oder [E] schliessen"
	overlay.visible = false

	for c in [stats_panel, info_label, keys, crosshair, prompt_label]:
		c.visible = false
	stats_panel.set_meta("game_ui", [stats_panel, info_label, keys, crosshair, prompt_label])

	# Hauptmenue
	var menu_bg := ColorRect.new()
	menu_bg.color = Color(0.08, 0.2, 0.1, 0.7)
	menu_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(menu_bg)
	menu = menu_bg
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_bg.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	var title := _lbl(box, 48, Color(1, 0.82, 0.25))
	title.text = "DSCHUNGELSAEGE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _lbl(box, 16, Color(0.85, 1, 0.8))
	sub.text = "Faellt den ganzen Dschungel. Bis zum Mega-Baum.   Version %d" % VERSION
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Dein Name"
	name_edit.text = Engine.get_meta("last_name", "Holzfaeller%d" % (randi() % 100))
	name_edit.max_length = 20
	box.add_child(name_edit)
	skin_pick = OptionButton.new()
	for sk in SKINS:
		skin_pick.add_item("Skin: " + sk.name)
	skin_pick.selected = Engine.get_meta("last_skin", 0)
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
	box.add_child(ip_edit)
	var join_btn := Button.new()
	join_btn.text = "Beitreten"
	join_btn.pressed.connect(_join)
	box.add_child(join_btn)
	_lbl(box, 19, Color(1, 0.85, 0.3)).text = "Spiele in deinem Netzwerk:"
	lan_box = VBoxContainer.new()
	box.add_child(lan_box)
	_lbl(lan_box, 15, Color(0.8, 0.85, 0.75)).text = "Suche..."
	lan_in = PacketPeerUDP.new()
	if lan_in.bind(LAN_PORT, "0.0.0.0") != OK:
		lan_in = null  # Port belegt (z. B. zweites Spiel auf demselben PC): dann ohne Liste
	var help := _lbl(box, 13, Color(0.85, 0.9, 0.8))
	help.text = "WASD laufen, Shift rennen, Leertaste springen, Linksklick hacken, Rechtsklick Waffe,\nE an Gebaeuden Upgrades kaufen, Tab Inventar, V Ego-Sicht, F5 speichern, F2 Code kopieren."
	menu_status = _lbl(box, 16, Color(1, 0.6, 0.4))
	menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_status.custom_minimum_size = Vector2(500, 0)
	menu_status.text = Engine.get_meta("menu_msg", "")
	load_btn.disabled = not FileAccess.file_exists(SAVE_PATH)
	if not Engine.has_meta("update_checked") and OS.get_cmdline_user_args().is_empty():
		Engine.set_meta("update_checked", true)
		_check_update.call_deferred()


func _set_game_ui(on: bool) -> void:
	for c in stats_panel.get_meta("game_ui"):
		c.visible = on


func notify_local(text: String) -> void:
	messages.append([text, Time.get_ticks_msec()])
	if messages.size() > 5:
		messages.pop_front()


func _show_menu(msg: String) -> void:
	print("Menue: ", msg)
	if in_game and multiplayer.multiplayer_peer and multiplayer.is_server():
		save_game()
	in_game = false
	multiplayer.multiplayer_peer = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Engine.set_meta("menu_msg", msg)
	Engine.set_meta("last_name", name_edit.text)
	Engine.set_meta("last_skin", skin_pick.selected)
	get_tree().reload_current_scene.call_deferred()  # frisch aufbauen, damit kein alter Zustand bleibt


## Inventar- oder Gebaeudefenster oeffnen ("" schliesst)
func open_overlay(kind: String) -> void:
	overlay_kind = kind
	overlay.visible = kind != ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if kind != "" else Input.MOUSE_MODE_CAPTURED
	_fill_overlay()


func _row(parent: Node) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	parent.add_child(h)
	return h


func _btn(parent: Node, text: String, enabled: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(130, 0)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _swatch(parent: Node, c: Color) -> void:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(18)
	sb.border_color = Color(1, 1, 1, 0.7)
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(36, 36)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(p)


func _fill_overlay() -> void:
	for c in overlay_body.get_children():
		c.queue_free()
	if overlay_kind == "":
		return
	if overlay_kind == "inventar":
		overlay_title.text = "INVENTAR & RANGLISTE"
		var cols := _row(overlay_body)
		var left := VBoxContainer.new()
		left.custom_minimum_size = Vector2(450, 0)
		cols.add_child(left)
		_lbl(left, 20, Color(1, 0.85, 0.3)).text = "Deine Sachen"
		var any := false
		for key in ITEMS:
			var n: int = my_inv.get(key, 0)
			if n <= 0:
				continue
			any = true
			var r := _row(left)
			_swatch(r, ITEMS[key].color)
			var l := _lbl(r, 16)
			l.text = "%s  x%d\n%s" % [ITEMS[key].name, n, ITEMS[key].use if ITEMS[key].use != "" else "Wertvoll zum Verkaufen"]
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if ITEMS[key].use != "":
				_btn(r, "Benutzen", true, func(): req_item.rpc_id(1, key, "use")).custom_minimum_size.x = 100
			_btn(r, "Verkaufen\n%s" % fmt(item_value(key)), true, func(): req_item.rpc_id(1, key, "sell")).custom_minimum_size.x = 100
		if not any:
			_lbl(left, 16, Color(0.8, 0.85, 0.75)).text = "Noch leer. Fruechte liegen am Boden, fallen\naus Baumkronen, Affen und Tempeln."
		var right := VBoxContainer.new()
		cols.add_child(right)
		_lbl(right, 20, Color(1, 0.85, 0.3)).text = "Rangliste (Holz verkauft)"
		var names := stats.keys()
		names.sort_custom(func(a, b): return stats[a].get("holz", 0) > stats[b].get("holz", 0))
		var txt := ""
		for i in mini(names.size(), 8):
			var st: Dictionary = stats[names[i]]
			txt += "%d. %s\n    %s Holz, %d Baeume, %d gepflanzt\n" % [i + 1, names[i], fmt(st.get("holz", 0)), int(st.get("baeume", 0)), int(st.get("gepflanzt", 0))]
		_lbl(right, 16).text = txt if txt != "" else "Noch niemand."
		return
	var b: Dictionary = BUILDINGS.get(overlay_kind, {"name": "Weg"})
	overlay_title.text = b.name.to_upper() + "      Team-Geld: " + fmt(money)
	match overlay_kind:
		"schmiede":
			_shop_row("Werkzeug: " + tool_name(), "Naechste Stufe: Schaden %s -> %s" % [fmt(tool_dmg()), fmt(10.0 * pow(1.32, tool_level + 1))], tool_price(), "tool")
			for i in WEAPONS.size():
				var w: Dictionary = WEAPONS[i]
				if weapon_level > i:
					_lbl(overlay_body, 17, Color(0.7, 1, 0.7)).text = "%s: gekauft (Rechtsklick auf Affen)" % w.name
				elif weapon_level == i:
					_shop_row(w.name, "Gegen Affen, Reichweite %d m, Rechtsklick." % int(w.range), w.price, "weapon")
		"rucksack":
			_shop_row("Rucksack Stufe %d" % (bag_level + 1), "Platz %d -> %d Holz" % [bag_cap(), bag_cap_at(bag_level + 1)], bag_price(), "bag")
		"muehle":
			_shop_row("Muehle Stufe %d" % (mill_level + 1), "Holzpreis x%.2f -> x%.2f" % [mill_mult(), pow(1.25, mill_level + 1)], mill_price(), "mill")
		"garage":
			if truck_level >= TRUCK_PRICE.size():
				_lbl(overlay_body, 17).text = "Alle Laster gekauft!"
			else:
				_shop_row("Holzlaster", "Neue Abgabestelle in Zone %d (erst Zone %d freischlagen)" % [truck_level + 2, truck_level + 2], TRUCK_PRICE[truck_level], "truck")
		"huette":
			_lbl(overlay_body, 18, Color(1, 0.85, 0.3)).text = "Deine Helfer verdienen gerade %s Geld pro Sekunde (auch wenn keiner spielt, dann halb so viel)." % fmt(helper_income())
			for i in HELPERS.size():
				var h: Dictionary = HELPERS[i]
				_shop_row("%s  (hast du: %d)" % [h.name, int(helpers[i])], "+%s Geld pro Sekunde" % fmt(h.rate * mill_mult()), helper_price(i), "helfer%d" % i)
		"weg":
			if unlocked_zone < 3:
				_shop_row("Weg freischlagen", "Zone %d oeffnen: dickere Baeume, viel mehr Geld pro Holz" % (unlocked_zone + 1), ZONE_PRICE[unlocked_zone + 1], "zone")


func _shop_row(what: String, desc: String, price: float, kind: String) -> void:
	var r := _row(overlay_body)
	var l := _lbl(r, 17)
	l.text = "%s\n%s" % [what, desc]
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(500, 0)
	_btn(r, "Kaufen\n%s" % fmt(price), money >= price, func(): req_buy.rpc_id(1, kind))


func _process(delta: float) -> void:
	if saw_blade:
		saw_blade.rotate_y(delta * 12.0)
	day_time = fmod(day_time + delta / DAY_SECONDS, 1.0)
	if in_game:
		money += helper_income() * delta  # Host zaehlt echt, Clients nur bis zum naechsten Abgleich
		_animate_helpers()
	_update_daylight()
	_lan_tick(delta)
	for m in monkeys:
		if m.state != "ko":
			m.hop += delta * (14.0 if m.state != "wander" else 7.0)
			m.vis.position.y = absf(sin(m.hop)) * 0.25
			m.vis.rotation.z = 0.0
		else:
			m.vis.position.y = 0.0
			m.vis.rotation.z = PI / 2
		m.stars.visible = m.state == "ko"
	var mp := multiplayer.multiplayer_peer
	if not in_game or mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if multiplayer.is_server():
		_server_tick(delta)
	_local_auto(delta)
	_update_hud()
	overlay_acc += delta
	if overlay_kind != "" and overlay_acc > 0.5:
		overlay_acc = 0.0
		_fill_overlay()


func _my_id() -> int:
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return 0
	return multiplayer.get_unique_id()


func _update_hud() -> void:
	var me := _my_id()
	money_label.text = fmt(money) + " Geld"
	bag_bar.max_value = bag_cap()
	bag_bar.value = carry.get(me, 0)
	var t := "%d / %d Holz, Wert %s\n" % [carry.get(me, 0), bag_cap(), fmt(float(carry_val.get(me, 0.0)) * mill_mult() * money_mult())]
	t += "%s  (Schaden %s)\n" % [tool_name(), fmt(tool_dmg() * (2.0 if has_buff("power") else 1.0))]
	t += "Zone %d von 3   |   %s" % [unlocked_zone, _clock()]
	if helper_income() > 0.0:
		t += "\nHelfer: +%s Geld/s" % fmt(helper_income())
	var bonus := []
	if is_night():
		bonus.append("Nachtschicht +50%")
	if double_until > 0.0:
		bonus.append("DOPPELTES GELD!")
	for b in my_buffs:
		if has_buff(b):
			bonus.append({"speed": "Kokos-Tempo", "power": "Melonen-Kraft", "monkey": "Bananen-Schutz"}.get(b, b))
	if not bonus.is_empty():
		t += "\n" + ", ".join(bonus)
	hud.text = t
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
	prompt_label.text = _interact_prompt() if overlay_kind == "" else ""


func _clock() -> String:
	var mins := int(day_time * 24.0 * 60.0)
	return "%02d:%02d Uhr" % [mins / 60, mins % 60]


func has_buff(b: String) -> bool:
	return Time.get_ticks_msec() < int(my_buffs.get(b, 0))


func _update_daylight() -> void:
	var sun_h := -cos(day_time * TAU)
	var day := clampf(sun_h * 2.0 + 0.5, 0.0, 1.0)
	sun.rotation = Vector3(-lerpf(0.25, 1.2, maxf(sun_h, 0.0)), 0.6 + day_time * TAU, 0)
	sun.light_energy = lerpf(0.15, 1.1, day)
	sun.light_color = Color(0.6, 0.7, 1.0).lerp(Color(1, 0.96, 0.88), day)
	sky_res.sky_top_color = Color(0.05, 0.05, 0.18).lerp(Color(0.35, 0.65, 1.0), day)
	sky_res.sky_horizon_color = Color(0.15, 0.12, 0.3).lerp(Color(0.8, 0.92, 1.0), day)
	sky_res.ground_horizon_color = sky_res.sky_horizon_color
	sky_res.ground_bottom_color = Color(0.2, 0.4, 0.2)
	env_res.ambient_light_energy = lerpf(0.2, 0.6, day)
	env_res.fog_light_color = Color(0.08, 0.08, 0.18).lerp(Color(0.7, 0.85, 0.75), day)
	var flicker := 1.0 + sin(Time.get_ticks_msec() * 0.013) * 0.08 + sin(Time.get_ticks_msec() * 0.031) * 0.05
	for l in fire_lights:
		if is_instance_valid(l):
			l.light_energy = lerpf(4.0, 1.0, day) * flicker


# ---------------------------------------------------------------- Interaktion (E)

func _interact_target() -> Array:
	if local_player == null or not is_instance_valid(local_player):
		return []
	var pp := _flat(local_player.global_position)
	for k in BUILDINGS:
		if pp.distance_to(_flat(BUILDINGS[k].pos)) < 7.5:
			return [k]
	for i in TEMPLES.size():
		if pp.distance_to(_flat(TEMPLES[i])) < 8.0:
			return ["tempel", i]
	for z in [2, 3]:
		if unlocked_zone == z - 1 and absf(pp.length() - ZONE_R[z - 1]) < 6.0:
			return ["weg"]
	var best := -1  # Baumstumpf zum Aufforsten
	var best_d := 3.5
	for i in trees.size():
		var t: Dictionary = trees[i]
		if t.alive or t.planted or t.kind == 4 or absf(t.pos.x - pp.x) > 8.0 or absf(t.pos.z - pp.z) > 8.0:
			continue
		var d: float = pp.distance_to(t.pos) - KINDS[t.kind].r
		if d < best_d:
			best = i
			best_d = d
	if best >= 0:
		return ["stumpf", best]
	return []


func _interact_prompt() -> String:
	var t := _interact_target()
	if t.is_empty():
		return ""
	match t[0]:
		"tempel":
			return "[E] Tempel-Schatz oeffnen" if temple_ready[t[1]] else "Tempel ist leer. Kommt spaeter wieder."
		"stumpf":
			return "[E] Setzling pflanzen (Aufforsten-Bonus)"
		"auktion":
			return "[E] Rucksack-Holz versteigern (Gluecksache: x0.3 bis x5)"
		"rad":
			return "[E] Gluecksrad drehen (kostet %s)" % fmt(spin_cost())
		"weg":
			return "[E] Weg freischlagen"
		_:
			return "[E] " + BUILDINGS[t[0]].name


func _interact() -> void:
	var t := _interact_target()
	if t.is_empty():
		return
	match t[0]:
		"tempel":
			req_temple.rpc_id(1, t[1])
		"stumpf":
			req_plant.rpc_id(1, t[1])
		"auktion":
			req_auction.rpc_id(1)
		"rad":
			req_spin.rpc_id(1)
		_:
			open_overlay(t[0])


func spin_cost() -> float:
	return maxf(50.0, floorf(money * 0.1))


## Holz einsammeln und verkaufen passiert automatisch, wenn man in der Naehe ist.
func _local_auto(delta: float) -> void:
	if local_player == null or not is_instance_valid(local_player):
		return
	var me := _my_id()
	var pp := local_player.global_position
	pickup_acc -= delta
	if pickup_acc <= 0.0:
		for id in drops:
			var d: Dictionary = drops[id]
			if d.node.global_position.distance_to(pp) < 2.3:
				if d.type == "holz" and carry.get(me, 0) >= bag_cap():
					continue
				pickup_acc = 0.1
				req_pickup.rpc_id(1, id)
				break
	sell_acc -= delta
	if sell_acc <= 0.0 and carry.get(me, 0) > 0:
		for p in sell_points():
			if _flat(pp).distance_to(_flat(p)) < 9.0:
				sell_acc = 0.6
				req_sell.rpc_id(1)
				break


func sell_points() -> Array:
	var pts := [MILL_POS]
	for i in truck_level:
		pts.append(TRUCK_POS[i])
	return pts


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


# ---------------------------------------------------------------- Verbindung, Codes, Netzwerk-Suche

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
		lan_out.put_packet(JSON.stringify({"g": "dschungelsaege", "n": my_name, "p": players_node.get_child_count(), "v": VERSION}).to_utf8_buffer())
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
		_lbl(lan_box, 15, Color(0.8, 0.85, 0.75)).text = "Keine gefunden. Code vom Host oben eingeben."
	for ip in lan_games:
		var b := Button.new()
		b.text = "Beitreten: Spiel von %s  (%d Spieler)" % [lan_games[ip][0], lan_games[ip][1]]
		b.pressed.connect(func():
			ip_edit.text = ip
			_join())
		lan_box.add_child(b)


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
		menu_status.text = "Ungueltige Adresse."
		return
	multiplayer.multiplayer_peer = peer
	menu_status.text = "Verbinde mit %s ..." % addr
	join_token += 1
	get_tree().create_timer(10.0).timeout.connect(_join_timeout.bind(join_token))


func _join_timeout(token: int) -> void:
	if token != join_token or in_game:
		return
	_show_menu("Keine Verbindung zum Host. Pruefe: 1) Stimmt der Code (steht beim Host links unten)? 2) Hat der Host bei der Windows-Firewall auf Zulassen geklickt? 3) Seid ihr nicht im selben WLAN, nutzt alle Radmin VPN.")


func _on_connected() -> void:
	req_hello.rpc_id(1, VERSION, name_edit.text.strip_edges())
	_start_game()
	_spawn_player(1)


func _start_game() -> void:
	my_name = name_edit.text.strip_edges()
	if my_name == "":
		my_name = "Holzfaeller"
	in_game = true
	my_skin = skin_pick.selected
	if lan_in:
		lan_in.close()
		lan_in = null
	menu.visible = false
	_set_game_ui(true)
	local_player = _spawn_player(multiplayer.get_unique_id())
	if multiplayer.is_server():
		_restore_inv(1, my_name)
	notify_local("Faellt Baeume, bringt Holz zur Saegemuehle. An Gebaeuden mit [E] Upgrades kaufen!")


func _on_peer_connected(id: int) -> void:
	_spawn_player(id)
	if not multiplayer.is_server():
		return
	_send_team(id, "")
	var alive := PackedByteArray()
	var hp := PackedFloat32Array()
	for t in trees:
		alive.append((1 if t.alive else 0) + (2 if t.planted else 0))
		hp.append(t.hp)
	sync_trees.rpc_id(id, alive, hp)
	var ids := PackedInt32Array()
	var pos := PackedVector3Array()
	var types := PackedStringArray()
	for did in drops:
		ids.append(did)
		pos.append(drops[did].node.position)
		types.append(drops[did].type)
	sync_drops.rpc_id(id, ids, pos, types)
	sync_carry.rpc_id(id, carry, carry_val)
	sync_time.rpc_id(id, day_time)
	sync_stats.rpc_id(id, stats)
	var tr := PackedByteArray()
	for r in temple_ready:
		tr.append(1 if r else 0)
	sync_temples.rpc_id(id, tr)


func _on_peer_disconnected(id: int) -> void:
	var p := _player(id)
	if multiplayer.is_server() and p:
		var n: int = carry.get(id, 0)
		var v: float = carry_val.get(id, 0.0)
		for i in n:  # Holz faellt auf den Boden, nichts geht verloren
			_server_spawn_drop(p.global_position + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), "holz", v / n)
		carry.erase(id)
		carry_val.erase(id)
		sync_carry.rpc(carry, carry_val)
		if inv.has(id):  # Inventar fuer spaeter merken
			var saved: Dictionary = Engine.get_meta("saved_inv", {})
			saved[p.player_name] = inv[id]
			Engine.set_meta("saved_inv", saved)
			inv.erase(id)
	if p:
		p.queue_free()


func _spawn_player(id: int) -> Node3D:
	if players_node.has_node(str(id)):
		return players_node.get_node(str(id))
	var p: CharacterBody3D = Player.new()
	p.name = str(id)
	p.peer_id = id
	p.main = self
	p.position = SPAWN + Vector3(randf_range(-4, 4), 0, randf_range(-2, 2))
	players_node.add_child(p)
	return p


func _player(id: int) -> Node3D:
	return players_node.get_node_or_null(str(id))


func _sender() -> int:
	var s := multiplayer.get_remote_sender_id()
	return 1 if s == 0 else s


func _pname(id: int) -> String:
	var p := _player(id)
	return p.player_name if p else "Jemand"


@rpc("any_peer", "reliable")
func req_hello(v: int, pname: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if v != VERSION:
		kicked.rpc_id(id, "Du hast Version %d, der Host Version %d. Startet beide das Spiel neu, dann updatet es sich." % [v, VERSION])
		get_tree().create_timer(0.5).timeout.connect(func():
			if multiplayer.multiplayer_peer:
				multiplayer.multiplayer_peer.disconnect_peer(id))
		return
	_restore_inv(id, pname.left(20))


@rpc("authority", "reliable")
func kicked(msg: String) -> void:
	Engine.set_meta("kick_msg", msg)


func _send_team(to: int, msg: String) -> void:
	var data := [money, tool_level, bag_level, mill_level, unlocked_zone, truck_level, won, weapon_level, double_until, helpers]
	if to == 0:
		sync_team.rpc(data, msg)
	else:
		sync_team.rpc_id(to, data, msg)


@rpc("authority", "call_local", "reliable")
func sync_team(data: Array, msg: String) -> void:
	if data.size() < 9:
		return
	money = float(data[0])
	tool_level = clampi(int(data[1]), 0, 300)
	bag_level = clampi(int(data[2]), 0, 300)
	mill_level = clampi(int(data[3]), 0, 300)
	var zone: int = clampi(int(data[4]), 1, 3)
	for z in [2, 3]:
		if zone >= z:
			for n in wall_nodes[z]:
				if is_instance_valid(n):
					n.queue_free()
			wall_nodes[z].clear()
	unlocked_zone = zone
	truck_level = clampi(int(data[5]), 0, TRUCK_PRICE.size())
	for i in truck_nodes.size():
		_set_truck_visible(i, i < truck_level)
	won = bool(data[6])
	weapon_level = clampi(int(data[7]), 0, WEAPONS.size())
	double_until = float(data[8])
	if data.size() > 9 and typeof(data[9]) == TYPE_ARRAY:
		for i in mini(HELPERS.size(), data[9].size()):
			helpers[i] = clampi(int(data[9][i]), 0, 100000)
	_update_helper_visuals()
	if msg != "":
		notify_local(msg)


@rpc("authority", "call_local", "reliable")
func notify(msg: String) -> void:
	notify_local(msg)


@rpc("authority", "unreliable")
func sync_time(t: float) -> void:
	day_time = t


@rpc("authority", "call_local", "reliable")
func sync_stats(s: Dictionary) -> void:
	stats = s


func _stat(id: int, key: String, add: float) -> void:
	var n := _pname(id)
	if not stats.has(n):
		stats[n] = {"holz": 0, "baeume": 0, "gepflanzt": 0}
	stats[n][key] = stats[n].get(key, 0) + add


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
	if now - int(last_hit.get(sender, 0)) < tool_cd() * 700.0:
		return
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
				notify.rpc_id(sender, "%s ist zu dick! Hackt mindestens zu zweit gleichzeitig." % k.name) if sender != 1 else notify_local("%s ist zu dick! Hackt mindestens zu zweit gleichzeitig." % k.name)
			return
	var dmg := tool_dmg() * (2.0 if _srv_buff(sender, "power") else 1.0)
	t.hp = maxf(0.0, t.hp - dmg)
	if t.hp > 0.0:
		set_tree_hp.rpc(idx, t.hp)
		return
	t.alive = false
	var dir: Vector3 = t.pos - _flat(p.global_position)
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	_stat(sender, "baeume", 1)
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
		if pl.peer_id == chopper or pp.distance_to(t.pos) < k.r + 5.0:
			continue
		if pp.distance_to(Geometry3D.get_closest_point_to_segment(pp, a, b)) < k.r + 1.3:
			squash_player.rpc(pl.peer_id)
			notify.rpc("%s wurde vom Baum plattgemacht!" % pl.player_name)
	if t.kind == 4:
		money += 5000000.0
		won = true
		_send_team(0, "GEWONNEN! %s hat den Mega-Baum zu Fall gebracht! +5 Mio Geld" % who)
		save_game()
		return
	var val: float = ZONE_LOG_VALUE[t.zone] * (1.0 + t.kind * 0.5)
	for i in k.wood:
		var f: float = (i + 1.0) / (k.wood + 1.0)
		_server_spawn_drop(t.pos + dir * (k.h * f) + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), "holz", val)
	var roll := randf()  # Fruechte aus der Krone
	if roll < 0.02 + 0.01 * t.zone:
		_server_spawn_drop(t.pos + dir * k.h * 0.9, "gold", 0)
	elif roll < 0.2:
		_server_spawn_drop(t.pos + dir * k.h * 0.9, "kokos", 0)
	elif roll < 0.35:
		_server_spawn_drop(t.pos + dir * k.h * 0.9, "melone", 0)
	_regrow_later(idx, 180.0)


func _regrow_later(idx: int, secs: float) -> void:
	var t: Dictionary = trees[idx]
	var token := randi()
	t["grow_token"] = token
	await get_tree().create_timer(secs).timeout
	if in_game and not t.alive and t.get("grow_token", 0) == token:
		t.alive = true
		t.planted = false
		t.hp = KINDS[t.kind].hp
		regrow.rpc(idx)


@rpc("any_peer", "call_local", "reliable")
func req_plant(idx: int) -> void:
	if not multiplayer.is_server() or idx < 0 or idx >= trees.size():
		return
	var sender := _sender()
	var t: Dictionary = trees[idx]
	var p := _player(sender)
	if p == null or t.alive or t.planted or t.kind == 4 or _flat(p.global_position).distance_to(t.pos) > KINDS[t.kind].r + 5.0:
		return
	t.planted = true
	var bonus: float = ZONE_LOG_VALUE[t.zone] * KINDS[t.kind].wood * mill_mult()
	money += bonus
	_stat(sender, "gepflanzt", 1)
	plant_tree.rpc(idx)
	_send_team(0, "%s hat einen Baum gepflanzt: +%s Geld" % [p.player_name, fmt(bonus)])
	_regrow_later(idx, 40.0)


@rpc("authority", "call_local", "reliable")
func plant_tree(idx: int) -> void:
	trees[idx].planted = true
	_show_tree(idx, 2)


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
	var k: Dictionary = KINDS[t.kind]
	var faller: Node3D
	if t.has("root"):
		faller = t.root
	else:  # fallende Kopie, der echte Baum wird zum Stumpf
		_show_tree(idx, 1)
		faller = Node3D.new()
		faller.position = t.pos
		add_child(faller)
		var tr := MeshInstance3D.new()
		tr.mesh = _cyl(k.r * 0.75, k.r, k.h, 8)
		tr.material_override = bark_mat
		tr.position.y = k.h / 2.0
		faller.add_child(tr)
		var cr := MeshInstance3D.new()
		cr.mesh = _sphere(k.r * 4.0 + 1.4, 0.8)
		cr.material_override = _mat(t.leaf)
		cr.position.y = k.h
		faller.add_child(cr)
	var axis := Vector3.UP.cross(dir).normalized()
	if axis.length() < 0.5:
		axis = Vector3.RIGHT
	var tw := create_tween()
	tw.tween_method(func(v: float): faller.basis = Basis(axis, v * PI / 2.0), 0.0, 1.0, 1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.4)
	if t.has("root"):
		tw.tween_callback(func(): faller.visible = false)
	else:
		tw.tween_callback(faller.queue_free)


@rpc("authority", "call_local", "reliable")
func regrow(idx: int) -> void:
	if idx < 0 or idx >= trees.size():
		return
	var t: Dictionary = trees[idx]
	t.alive = true
	t.planted = false
	t.hp = KINDS[t.kind].hp
	if t.has("root"):
		t.root.basis = Basis.IDENTITY
	_show_tree(idx, 0)
	t.shape.set_deferred("disabled", false)


@rpc("authority", "call_local", "reliable")
func sync_trees(alive: PackedByteArray, hp: PackedFloat32Array) -> void:
	for i in mini(trees.size(), mini(alive.size(), hp.size())):
		var t: Dictionary = trees[i]
		t.hp = hp[i]
		var was: bool = t.alive
		t.alive = (alive[i] & 1) == 1
		t.planted = (alive[i] & 2) == 2
		if not t.alive:
			_show_tree(i, 2 if t.planted else 1)
		elif not was:
			_show_tree(i, 0)
		t.shape.set_deferred("disabled", not t.alive)


@rpc("authority", "call_local", "reliable")
func squash_player(peer: int) -> void:
	var p := _player(peer)
	if p:
		p.squash()


# ---------------------------------------------------------------- Holz und Gegenstaende am Boden

func _server_spawn_drop(pos: Vector3, type: String, val: float) -> void:
	pos.y = 0.3
	var id := next_drop_id
	next_drop_id += 1
	if drops.size() >= MAX_DROPS:  # aeltestes verschwindet, damit es fluessig bleibt
		var old: int = drops.keys().min()
		drop_val.erase(old)
		remove_drop.rpc(old)
	drop_val[id] = val
	spawn_drop.rpc(id, pos, type)


@rpc("authority", "call_local", "reliable")
func spawn_drop(id: int, pos: Vector3, type: String) -> void:
	if drops.has(id) or not (type == "holz" or ITEMS.has(type)):
		return
	var mi := MeshInstance3D.new()
	if type == "holz":
		mi.mesh = log_mesh
		mi.material_override = log_mat
		mi.rotation = Vector3(PI / 2, randf() * TAU, 0)
	else:
		mi.mesh = item_mesh
		mi.material_override = item_mats[type]
		pos.y = 0.4
		if type == "melone":
			mi.scale = Vector3(1.4, 1.1, 1.1)
	mi.position = pos
	add_child(mi)
	drops[id] = {"node": mi, "type": type}


@rpc("authority", "call_local", "reliable")
func remove_drop(id: int) -> void:
	if drops.has(id):
		drops[id].node.queue_free()
		drops.erase(id)


@rpc("authority", "call_local", "reliable")
func sync_drops(ids: PackedInt32Array, pos: PackedVector3Array, types: PackedStringArray) -> void:
	for i in mini(ids.size(), mini(pos.size(), types.size())):
		spawn_drop(ids[i], pos[i], types[i])


@rpc("authority", "call_local", "reliable")
func sync_carry(c: Dictionary, v: Dictionary) -> void:
	carry = c
	carry_val = v


@rpc("authority", "call_local", "reliable")
func set_carry(peer: int, n: int, v: float) -> void:
	carry[peer] = n
	carry_val[peer] = v


@rpc("any_peer", "call_local", "reliable")
func req_pickup(id: int) -> void:
	if not multiplayer.is_server() or not drops.has(id):
		return
	var sender := _sender()
	var p := _player(sender)
	if p == null or drops[id].node.global_position.distance_to(p.global_position) > 4.5:
		return
	var type: String = drops[id].type
	if type == "holz":
		var n: int = carry.get(sender, 0)
		if n >= bag_cap():
			return
		carry_val[sender] = float(carry_val.get(sender, 0.0)) + float(drop_val.get(id, 10.0))
		set_carry.rpc(sender, n + 1, carry_val[sender])
	else:
		_give(sender, type, 1)
		_tell(sender, "%s eingesammelt! [Tab] Inventar" % ITEMS[type].name)
	drop_val.erase(id)
	remove_drop.rpc(id)


func _tell(peer: int, msg: String) -> void:
	if peer == 1:
		notify_local(msg)
	else:
		notify.rpc_id(peer, msg)


func _give(peer: int, item: String, n: int) -> void:
	if not inv.has(peer):
		inv[peer] = {}
	inv[peer][item] = mini(int(inv[peer].get(item, 0)) + n, 999)
	_send_inv(peer)


func _send_inv(peer: int) -> void:
	var rem := {}
	var now := Time.get_ticks_msec() / 1000.0
	for b in buffs.get(peer, {}):
		rem[b] = maxf(0.0, float(buffs[peer][b]) - now)
	if peer == 1:
		set_inv(inv.get(peer, {}), rem)
	else:
		set_inv.rpc_id(peer, inv.get(peer, {}), rem)


@rpc("authority", "reliable")
func set_inv(items: Dictionary, buff_left: Dictionary) -> void:
	my_inv = items.duplicate()
	for b in buff_left:
		my_buffs[b] = Time.get_ticks_msec() + int(float(buff_left[b]) * 1000.0)


func _srv_buff(peer: int, b: String) -> bool:
	return Time.get_ticks_msec() / 1000.0 < float(buffs.get(peer, {}).get(b, 0.0))


@rpc("any_peer", "call_local", "reliable")
func req_item(item: String, action: String) -> void:
	if not multiplayer.is_server() or not ITEMS.has(item):
		return
	var sender := _sender()
	var have: int = inv.get(sender, {}).get(item, 0)
	if have <= 0:
		return
	if action == "use" and ITEMS[item].use == "":
		return
	inv[sender][item] = have - 1
	if action == "sell":
		var v := item_value(item)
		money += v
		_send_team(0, "%s hat %s verkauft: +%s" % [_pname(sender), ITEMS[item].name, fmt(v)])
	else:
		var now := Time.get_ticks_msec() / 1000.0
		if not buffs.has(sender):
			buffs[sender] = {}
		match item:
			"kokos":
				buffs[sender]["speed"] = now + 60.0
			"melone":
				buffs[sender]["power"] = now + 60.0
			"banane":
				buffs[sender]["monkey"] = now + 90.0
			"gold":
				double_until = 60.0
				_send_team(0, "%s hat eine Goldene Frucht gegessen: 60 s DOPPELTES GELD fuer alle!" % _pname(sender))
		_tell(sender, "%s: %s" % [ITEMS[item].name, ITEMS[item].use])
	_send_inv(sender)


# ---------------------------------------------------------------- Verkaufen, Kaufen, Auktion, Gluecksrad, Tempel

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
	var earned: float = float(carry_val.get(sender, 0.0)) * mill_mult() * money_mult()
	money += earned
	_stat(sender, "holz", n)
	set_carry.rpc(sender, 0, 0.0)
	_send_team(0, "%s hat %d Holz verkauft: +%s Geld" % [p.player_name, n, fmt(earned)])


@rpc("any_peer", "call_local", "reliable")
func req_buy(kind: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var who := _pname(sender)
	var price := 0.0
	var what := ""
	match kind:
		"tool":
			price = tool_price()
			what = "Werkzeug Stufe %d" % (tool_level + 2)
		"bag":
			price = bag_price()
			what = "einen groesseren Rucksack"
		"mill":
			price = mill_price()
			what = "eine schnellere Muehle"
		"zone":
			if unlocked_zone >= 3:
				return
			price = ZONE_PRICE[unlocked_zone + 1]
			what = "den Weg in Zone %d" % (unlocked_zone + 1)
		"truck":
			if truck_level >= TRUCK_PRICE.size():
				return
			if unlocked_zone < truck_level + 2:
				_tell(sender, "Erst Zone %d freischlagen, dann kann der Laster dorthin." % (truck_level + 2))
				return
			price = TRUCK_PRICE[truck_level]
			what = "einen Holzlaster"
		"weapon":
			if weapon_level >= WEAPONS.size():
				return
			price = WEAPONS[weapon_level].price
			what = WEAPONS[weapon_level].name
		_:
			var hi := int(kind.trim_prefix("helfer")) if kind.begins_with("helfer") else -1
			if hi < 0 or hi >= HELPERS.size():
				return
			price = helper_price(hi)
			what = "einen " + HELPERS[hi].name
	if money < price:
		_tell(sender, "Nicht genug Geld! Ihr braucht %s." % fmt(price))
		return
	money -= price
	match kind:
		"tool": tool_level += 1
		"bag": bag_level += 1
		"mill": mill_level += 1
		"zone": unlocked_zone += 1
		"truck": truck_level += 1
		"weapon": weapon_level += 1
		_: helpers[int(kind.trim_prefix("helfer"))] += 1
	_send_team(0, "%s hat %s gekauft!" % [who, what])


@rpc("any_peer", "call_local", "reliable")
func req_auction() -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var p := _player(sender)
	var n: int = carry.get(sender, 0)
	if p == null:
		return
	if n <= 0 or _flat(p.global_position).distance_to(_flat(BUILDINGS.auktion.pos)) > 9.0:
		_tell(sender, "Bring erst Holz im Rucksack mit!")
		return
	var pname: String = p.player_name
	var val: float = float(carry_val.get(sender, 0.0)) * mill_mult()
	set_carry.rpc(sender, 0, 0.0)
	notify.rpc("Auktion: %s bietet %d Holz an... wer bietet mehr?" % [pname, n])
	await get_tree().create_timer(6.0).timeout
	if not in_game:
		return
	var mults := [0.3, 0.6, 0.9, 1.2, 1.5, 2.0, 3.0, 5.0]
	var weights := [10, 15, 20, 20, 15, 10, 7, 3]
	var r := randi() % 100
	var mult := 1.0
	for i in mults.size():
		r -= weights[i]
		if r < 0:
			mult = mults[i]
			break
	money += val * mult
	if stats.has(pname):
		stats[pname]["holz"] = stats[pname].get("holz", 0) + n
	_send_team(0, "Auktion: %d Holz von %s fuer %s verkauft (x%.1f)%s" % [n, pname, fmt(val * mult), mult, "  JACKPOT!" if mult >= 3.0 else ""])


@rpc("any_peer", "call_local", "reliable")
func req_spin() -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var p := _player(sender)
	var cost := spin_cost()
	if p == null or _flat(p.global_position).distance_to(_flat(BUILDINGS.rad.pos)) > 9.0 or wheel.has_meta("spinning"):
		return
	if money < cost:
		_tell(sender, "Nicht genug Geld zum Drehen.")
		return
	var pname: String = p.player_name
	money -= cost
	_send_team(0, "")
	wheel.set_meta("spinning", true)
	spin_wheel.rpc()
	await get_tree().create_timer(3.2).timeout
	if not in_game:
		return
	wheel.remove_meta("spinning")
	var r := randf()
	var msg := ""
	if r < 0.35:
		msg = "Niete! Das Rad hat %s gefressen." % fmt(cost)
	elif r < 0.6:
		money += cost * 2.0
		msg = "Doppelt! +%s" % fmt(cost * 2.0)
	elif r < 0.75:
		money += cost * 3.0
		msg = "Dreifach! +%s" % fmt(cost * 3.0)
	elif r < 0.87:
		_give(sender, "kokos", 2)
		_give(sender, "melone", 2)
		msg = "Fruchtkorb: 2 Kokosnuesse und 2 Melonen!"
	elif r < 0.97:
		_give(sender, "gold", 1)
		msg = "Eine Goldene Frucht!"
	else:
		money += cost * 20.0
		msg = "JACKPOT x20!!! +%s" % fmt(cost * 20.0)
	_send_team(0, "Gluecksrad (%s): %s" % [pname, msg])


@rpc("authority", "call_local", "reliable")
func spin_wheel() -> void:
	var tw := create_tween()
	tw.tween_property(wheel, "rotation:z", wheel.rotation.z + TAU * 6.0 + randf() * TAU, 3.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


@rpc("any_peer", "call_local", "reliable")
func req_temple(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= TEMPLES.size():
		return
	var sender := _sender()
	var p := _player(sender)
	if p == null or not temple_ready[i] or _flat(p.global_position).distance_to(_flat(TEMPLES[i])) > 10.0:
		return
	var zone := _zone_of_radius(_flat(TEMPLES[i]).length())
	if zone > unlocked_zone:
		_tell(sender, "Dieser Tempel liegt in einer gesperrten Zone.")
		return
	temple_ready[i] = false
	set_temple.rpc(i, false)
	var r := randf()
	var msg := ""
	if r < 0.4:
		_give(sender, "juwel", 1)
		msg = "ein Tempel-Juwel"
	elif r < 0.7:
		_give(sender, "gold", 1)
		msg = "eine Goldene Frucht"
	else:
		var g := 300.0 * pow(8.0, zone) * mill_mult()
		money += g
		msg = "%s Gold-Muenzen" % fmt(g)
	_send_team(0, "%s hat im Tempel %s gefunden!" % [p.player_name, msg])
	await get_tree().create_timer(300.0).timeout
	if in_game:
		temple_ready[i] = true
		set_temple.rpc(i, true)


@rpc("authority", "call_local", "reliable")
func set_temple(i: int, ready: bool) -> void:
	if i < 0 or i >= temple_ready.size():
		return
	temple_ready[i] = ready
	var m: StandardMaterial3D = temple_chests[i].material_override
	m.emission_enabled = ready
	m.albedo_color = Color(1, 0.8, 0.2) if ready else Color(0.4, 0.35, 0.3)


@rpc("authority", "call_local", "reliable")
func sync_temples(r: PackedByteArray) -> void:
	for i in mini(r.size(), temple_ready.size()):
		set_temple(i, r[i] == 1)


# ---------------------------------------------------------------- Host-Takt: Affen, Fruechte, Speichern

func _server_tick(delta: float) -> void:
	autosave_acc += delta
	if autosave_acc >= AUTOSAVE_SECONDS:
		autosave_acc = 0.0
		save_game()
		notify_local("Automatisch gespeichert.")
	if double_until > 0.0:
		double_until = maxf(0.0, double_until - delta)
		if double_until == 0.0:
			_send_team(0, "Doppeltes Geld ist vorbei.")
	stats_acc += delta
	if stats_acc > 3.0:
		stats_acc = 0.0
		sync_stats.rpc(stats)
		_send_team(0, "")
	fruit_acc += delta
	if fruit_acc > 6.0:  # ab und zu liegt Obst unter Baeumen
		fruit_acc = 0.0
		var fruits := 0
		for d in drops.values():
			if d.type != "holz":
				fruits += 1
		if fruits < 80:
			var t: Dictionary = trees[randi() % trees.size()]
			if t.alive and t.zone <= unlocked_zone and t.kind != 4:
				var r := randf()
				_server_spawn_drop(t.pos + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), "gold" if r < 0.03 else ("melone" if r < 0.4 else "kokos"), 0)
	monkey_acc += delta
	while monkey_acc >= 0.05:
		monkey_acc -= 0.05
		for i in monkeys.size():
			_monkey_step(i, 0.05)
	monkey_send_acc += delta
	if monkey_send_acc >= 0.1:
		monkey_send_acc = 0.0
		var pos := PackedVector3Array()
		var st := PackedByteArray()
		for m in monkeys:
			pos.append(m.pos)
			st.append((1 if m.hold else 0) + (2 if m.state == "ko" else 0))
		sync_monkeys.rpc(pos, st)
		if Engine.get_process_frames() % 30 == 0:
			sync_time.rpc(day_time)


func _monkey_step(i: int, dt: float) -> void:
	var m: Dictionary = monkeys[i]
	m.cd = maxf(0.0, m.cd - dt)
	m.timer -= dt
	var speed := 3.0
	match m.state:
		"ko":
			if m.timer <= 0.0:
				m.state = "wander"
				m.hp = 3
				m.cd = 6.0
			return
		"wander":
			if m.timer <= 0.0 or m.pos.distance_to(m.target) < 1.0:
				var b := _zone_bounds(m.zone)
				var a := randf() * TAU
				var r := randf_range(b.x, b.y)
				m.target = Vector3(cos(a) * r, 0, sin(a) * r)
				m.timer = randf_range(4.0, 10.0)
			if m.cd <= 0.0 and not m.hold:
				var best := 0
				var best_d := 16.0
				for pl in players_node.get_children():
					if int(carry.get(pl.peer_id, 0)) <= 0 or _srv_buff(pl.peer_id, "monkey"):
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
			if v == null or int(carry.get(m.victim, 0)) <= 0 or _flat(v.global_position).distance_to(m.pos) > 24.0:
				m.state = "wander"
				m.cd = 4.0
			else:
				m.target = _flat(v.global_position)
				if m.pos.distance_to(m.target) < 1.6:
					var n: int = carry[m.victim]
					var each: float = float(carry_val.get(m.victim, 0.0)) / n
					m.stolen = each
					set_carry.rpc(m.victim, n - 1, float(carry_val.get(m.victim, 0.0)) - each)
					notify.rpc("Ein Affe hat %s ein Holz geklaut! Hau oder schiess ihn!" % v.player_name)
					m.hold = true
					m.state = "flee"
					m.timer = 8.0
					m.flee_from = m.target
		"flee":
			speed = 7.5
			var away: Vector3 = m.pos - m.flee_from
			away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
			m.target = m.pos + away * 5.0
			if m.timer <= 0.0:
				if m.hold:
					m.hold = false
					_server_spawn_drop(m.pos, "holz", m.stolen)
				m.state = "wander"
				m.cd = 8.0
	var to: Vector3 = m.target - m.pos
	if to.length() > 0.05:
		m.pos += to.normalized() * minf(speed * dt, to.length())
	var bb := _zone_bounds(m.zone)
	var rr: float = m.pos.length()
	if rr > 0.01:
		m.pos = m.pos / rr * clampf(rr, bb.x, bb.y)
	m.node.position = m.pos
	m.held.visible = m.hold
	if to.length() > 0.1:
		m.node.rotation.y = atan2(-to.x, -to.z)


@rpc("authority", "unreliable_ordered")
func sync_monkeys(pos: PackedVector3Array, st: PackedByteArray) -> void:
	for i in mini(monkeys.size(), mini(pos.size(), st.size())):
		var m: Dictionary = monkeys[i]
		var to: Vector3 = pos[i] - m.pos
		if to.length() > 0.05:
			m.node.rotation.y = atan2(-to.x, -to.z)
		m.pos = pos[i]
		m.hold = (st[i] & 1) == 1
		if (st[i] & 2) == 2:
			m.state = "ko"
		elif m.state == "ko":
			m.state = "wander"
		m.held.visible = m.hold


func _physics_process(delta: float) -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.is_server():
		return
	for m in monkeys:
		m.node.position = m.node.position.lerp(m.pos, minf(1.0, delta * 10.0))


## Affe getroffen (Axt: weapon -1, sonst Waffen-Index)
@rpc("any_peer", "call_local", "reliable")
func req_hit_monkey(i: int, weapon: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= monkeys.size() or weapon >= weapon_level:
		return
	var sender := _sender()
	var p := _player(sender)
	var m: Dictionary = monkeys[i]
	if p == null or m.state == "ko":
		return
	var reach: float = 6.0 if weapon < 0 else WEAPONS[weapon].range + 3.0
	var cd: float = 0.3 if weapon < 0 else WEAPONS[weapon].cd * 0.7
	var now := Time.get_ticks_msec()
	if _flat(p.global_position).distance_to(m.pos) > reach or now - int(last_shot.get(sender, 0)) < cd * 1000.0:
		return
	last_shot[sender] = now
	m.hp -= 1 if weapon < 0 else int(WEAPONS[weapon].dmg)
	if m.hold:
		m.hold = false
		_server_spawn_drop(m.pos + Vector3(0, 0, 1), "holz", m.stolen)
		notify.rpc("%s hat dem Affen das Holz wieder abgenommen!" % p.player_name)
	if m.hp <= 0:
		m.state = "ko"
		m.timer = 25.0
		_server_spawn_drop(m.pos + Vector3(1, 0, 0), "gold" if randf() < 0.05 else "banane", 0)
		notify.rpc("%s hat einen Affen K.O. gehauen! Er hat etwas fallen lassen." % p.player_name)
	else:
		m.state = "flee"
		m.flee_from = _flat(p.global_position)
		m.timer = 4.0
		m.cd = 10.0


@rpc("any_peer", "call_local", "unreliable")
func show_shot(from: Vector3, to: Vector3, weapon: int) -> void:
	if from.distance_to(to) > 60.0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _sphere(0.12) if weapon == 0 else _cyl(0.04, 0.04, 1.6, 6)
	mi.material_override = _mat(Color(0.5, 0.5, 0.5) if weapon == 0 else Color(0.6, 0.4, 0.2))
	add_child(mi)
	mi.position = from
	if weapon == 1 and from.distance_to(to) > 0.1 and absf((to - from).normalized().y) < 0.99:
		mi.look_at_from_position(from, to, Vector3.UP)
		mi.rotate_object_local(Vector3.RIGHT, PI / 2)
	var tw := create_tween()
	tw.tween_property(mi, "position", to, clampf(from.distance_to(to) / 40.0, 0.05, 0.6))
	tw.tween_callback(mi.queue_free)


# ---------------------------------------------------------------- Speichern

func save_game() -> void:
	if multiplayer.multiplayer_peer == null or not multiplayer.is_server():
		return
	var named_inv: Dictionary = Engine.get_meta("saved_inv", {}).duplicate()
	for peer in inv:
		named_inv[_pname(peer)] = inv[peer]
	var data := {"version": 2, "money": money, "tool": tool_level, "bag": bag_level, "mill": mill_level,
		"zone": unlocked_zone, "truck": truck_level, "won": won, "weapon": weapon_level, "stats": stats, "inv": named_inv,
		"helpers": helpers, "time": Time.get_unix_time_from_system()}
	var tmp := SAVE_PATH + ".tmp"  # erst Zwischendatei, dann umbenennen: Spielstand geht nie kaputt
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
	var hl = data.get("helpers", [])
	sync_team([float(data.get("money", 0)), int(data.get("tool", 0)), int(data.get("bag", 0)), int(data.get("mill", 0)),
		int(data.get("zone", 1)), int(data.get("truck", 0)), bool(data.get("won", false)), int(data.get("weapon", 0)), 0.0,
		hl if typeof(hl) == TYPE_ARRAY else []], "Spielstand geladen.")
	# Offline-Verdienst: Helfer haben weitergearbeitet (halbe Rate, max. 8 Stunden)
	var away := clampf(Time.get_unix_time_from_system() - float(data.get("time", 0.0)), 0.0, OFFLINE_MAX)
	var earned := helper_income() * away * 0.5
	if earned >= 1.0 and float(data.get("time", 0.0)) > 0.0:
		money += earned
		notify_local("Deine Helfer haben in %d Minuten %s Geld verdient!" % [int(away / 60.0), fmt(earned)])
	if typeof(data.get("stats")) == TYPE_DICTIONARY:
		stats = data.stats
	if typeof(data.get("inv")) == TYPE_DICTIONARY:
		Engine.set_meta("saved_inv", data.inv)


## Gespeichertes Inventar geht an den Spieler mit demselben Namen zurueck
func _restore_inv(peer: int, pname: String) -> void:
	var saved: Dictionary = Engine.get_meta("saved_inv", {})
	if saved.has(pname) and typeof(saved[pname]) == TYPE_DICTIONARY and not inv.has(peer):
		inv[peer] = {}
		for k in saved[pname]:
			if ITEMS.has(k):
				inv[peer][k] = int(saved[pname][k])
		saved.erase(pname)
		_send_inv(peer)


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


# ---------------------------------------------------------------- Tests

func _selftest() -> void:
	await get_tree().create_timer(2.0).timeout
	var fails := []
	if multiplayer.is_server():
		money = 0
		var me := _player(1)
		var idx := -1
		for i in trees.size():
			if trees[i].kind == 0 and trees[i].pos.distance_to(_flat(SPAWN)) < 120:
				idx = i
				break
		me.position = trees[idx].pos + Vector3(1.5, 0.5, 0)
		await get_tree().create_timer(0.3).timeout
		for n in 10:
			req_chop(idx)
			await get_tree().create_timer(0.5).timeout
		if trees[idx].alive:
			fails.append("faellen")
		await get_tree().create_timer(1.5).timeout
		for id in drops.keys():
			if drops.has(id) and drops[id].type == "holz":
				me.position = drops[id].node.position + Vector3(0, 0.5, 0)
				await get_tree().create_timer(0.3).timeout
		if int(carry.get(1, 0)) < 1:
			fails.append("aufheben")
		me.position = trees[idx].pos + Vector3(1.0, 0.5, 0)
		req_plant(idx)
		if not trees[idx].planted:
			fails.append("pflanzen")
		me.position = MILL_POS + Vector3(0, 0.5, -4)
		await get_tree().create_timer(1.2).timeout
		if money < 10:
			fails.append("verkaufen")
		print("money after sell=", money)
		carry[1] = 2
		carry_val[1] = 20.0
		monkeys[0].cd = 0.0
		monkeys[0].state = "wander"
		me.position = monkeys[0].pos + Vector3(3, 0.5, 0)
		await get_tree().create_timer(2.5).timeout
		if int(carry.get(1, 0)) >= 2:
			fails.append("affe")
		var g := -1
		for i in trees.size():
			if trees[i].kind == 3:
				g = i
				break
		unlocked_zone = 3
		me.position = trees[g].pos + _flat(trees[g].pos).normalized() * 3.5 + Vector3(0, 0.5, 0)
		await get_tree().create_timer(0.3).timeout
		last_hit[1] = 0
		req_chop(g)
		if trees[g].hp != KINDS[3].hp:
			fails.append("riesenbaum")
		unlocked_zone = 1
		money = 1000
		req_buy("tool")
		if tool_level != 1:
			fails.append("kaufen")
		money = 1000
		req_buy("helfer0")
		var m0 := money
		await get_tree().create_timer(1.0).timeout
		if helpers[0] != 1 or money <= m0:
			fails.append("helfer")
		_give(1, "melone", 1)
		req_item("melone", "use")
		if not _srv_buff(1, "power") or my_inv.get("melone", 0) != 0:
			fails.append("melone")
		weapon_level = 1
		monkeys[3].state = "wander"
		me.position = monkeys[3].pos + Vector3(5, 0.5, 0)
		await get_tree().create_timer(0.2).timeout
		for n in 3:
			last_shot[1] = 0
			req_hit_monkey(3, 0)
		if monkeys[3].state != "ko":
			fails.append("schleuder")
		me.position = BUILDINGS.rad.pos + Vector3(0, 0.5, 2)
		await get_tree().create_timer(0.2).timeout
		var before := money
		req_spin()
		if money >= before:
			fails.append("gluecksrad")
		await get_tree().create_timer(3.5).timeout
		save_game()
		var saved_money := money
		money = 0
		load_game()
		if absf(money - saved_money) > 0.5 or tool_level != 1:
			fails.append("speichern")
		await get_tree().create_timer(25.0).timeout  # Client-Test laufen lassen
	else:
		await get_tree().create_timer(20.0).timeout
	var alive := 0
	for t in trees:
		alive += 1 if t.alive else 0
	print("SELFTEST %s %s id=%d players=%d money=%s tool=%d trees=%d alive=%d drops=%d" % ["OK" if fails.is_empty() else "FAIL", str(fails),
		multiplayer.get_unique_id() if multiplayer.multiplayer_peer else 0, players_node.get_child_count(), fmt(money), tool_level, trees.size(), alive, drops.size()])
	get_tree().quit()


func _shot() -> void:
	var args := OS.get_cmdline_user_args()
	await get_tree().create_timer(0.5).timeout
	if "--back" in args and local_player:
		local_player.yaw = PI
	if "--night" in args:
		day_time = 0.95
	if "--fp" in args and local_player:
		local_player.toggle_view()
	if "--inv" in args and in_game:
		my_inv = {"kokos": 3, "melone": 1, "gold": 1, "juwel": 2}
		stats = {"Adrian": {"holz": 1234, "baeume": 56, "gepflanzt": 7}, "Freund": {"holz": 800, "baeume": 30, "gepflanzt": 2}}
		open_overlay("inventar")
	if "--shop" in args and in_game:
		money = 5000
		open_overlay("huette" if "--huette" in args else "schmiede")
	if "--helfer" in args and local_player:
		sync_team([1000.0, 0, 0, 0, 1, 0, false, 0, 0.0, [4, 3, 2, 1, 1]], "")
		local_player.position = Vector3(10, 1, 266)
		local_player.yaw = 0.3
		local_player.pitch = -0.35
	if "--monkey" in args and local_player:
		var m: Dictionary = monkeys[0]
		local_player.position = m.pos + Vector3(0, 0.5, 5)
		local_player.yaw = 0.0
		for i in 3:
			monkeys[i].pos = m.pos + Vector3(i * 1.6 - 1.6, 0, 0)
			monkeys[i].target = monkeys[i].pos
	await get_tree().create_timer(3.5).timeout
	get_viewport().get_texture().get_image().save_png("user://shot.png")
	get_tree().quit()


# ---------------------------------------------------------------- Sichtbare Helfer im Camp

## Bis zu 4 Figuren je Helfer-Art stehen an Holzklotzen rund um die Huette und hacken.
func _update_helper_visuals() -> void:
	if helper_root == null:
		return
	var want := []
	for i in HELPERS.size():
		want.append(mini(int(helpers[i]), 4))
	if want == helper_shown:
		return
	helper_shown = want
	for n in helper_root.get_children():
		n.queue_free()
	helper_nodes.clear()
	for i in HELPERS.size():
		for j in int(want[i]):
			var spot := Vector3(6.5 + j * 2.4, 0, 250.5 + i * 2.6)  # Reihen neben der Huette, im freien Camp
			var stump := _mesh(_cyl(0.35, 0.4, 0.5, 10), spot + Vector3(0, 0.25, -0.8), Color(0.6, 0.4, 0.2), helper_root)
			stump.name = "stump"
			var h := _make_helper(i)
			h.position = spot
			helper_root.add_child(h)
			helper_nodes.append({"node": h, "arm": h.get_node_or_null("arm"), "t": randf() * TAU})


func _make_helper(kind: int) -> Node3D:
	var n := Node3D.new()
	var c: Color = HELPERS[kind].color
	var sc: float = [0.7, 0.6, 0.65, 1.3, 0.85][kind]
	match kind:
		0:  # Lehrling: Mini-Holzfaeller
			_mesh(_cyl(0.25, 0.3, 0.6), Vector3(0, 0.45, 0), c, n)
			_mesh(_sphere(0.3), Vector3(0, 1.0, 0), Color(0.98, 0.78, 0.62), n)
			_mesh(_sphere(0.3, 0.5), Vector3(0, 1.15, 0), Color(1, 0.8, 0.1), n)  # Helm
		1:  # Biber
			_mesh(_sphere(0.4), Vector3(0, 0.45, 0), c, n)
			_mesh(_sphere(0.28), Vector3(0, 0.95, -0.1), c, n)
			_mesh(_cyl(0.25, 0.25, 0.08), Vector3(0, 0.2, 0.55), Color(0.3, 0.2, 0.1), n).rotation.x = PI / 2.4
			_mesh(_cyl(0.05, 0.05, 0.12), Vector3(0, 0.85, -0.36), Color.WHITE, n)  # Zaehne
		2:  # Affe
			_mesh(_sphere(0.35), Vector3(0, 0.5, 0), c, n)
			_mesh(_sphere(0.3), Vector3(0, 1.0, 0), c, n)
			_mesh(_sphere(0.2), Vector3(0, 0.95, -0.18), Color(0.9, 0.75, 0.6), n)
		3:  # Elefant
			_mesh(_sphere(0.6), Vector3(0, 0.7, 0), c, n).scale = Vector3(1, 0.9, 1.2)
			_mesh(_sphere(0.4), Vector3(0, 1.2, -0.6), c, n)
			_mesh(_cyl(0.08, 0.14, 0.7), Vector3(0, 0.85, -1.0), c, n)  # Ruessel
			for sd in [-1, 1]:
				_mesh(_sphere(0.3, 0.3), Vector3(0.4 * sd, 1.3, -0.5), Color(0.75, 0.6, 0.65), n)
		4:  # Roboter
			_mesh(BoxMesh.new(), Vector3(0, 0.6, 0), c, n).scale = Vector3(0.7, 0.8, 0.5)
			_mesh(BoxMesh.new(), Vector3(0, 1.2, 0), Color(0.5, 0.55, 0.65), n).scale = Vector3(0.5, 0.4, 0.4)
			_glow(_mesh(_sphere(0.06), Vector3(0, 1.25, -0.21), Color(0.2, 1, 1), n), Color(0.2, 1, 1), 3.0)
	for sd in [-1, 1]:  # Glupschaugen fuer alle
		_mesh(_sphere(0.09), Vector3(0.1 * sd, [1.05, 1.0, 1.05, 1.3, 1.25][kind], [-0.27, -0.35, -0.3, -0.95, -0.21][kind]), Color.WHITE, n)
	var arm := Node3D.new()
	arm.name = "arm"
	arm.position = Vector3(0.3, 0.75, 0)
	n.add_child(arm)
	_mesh(_cyl(0.04, 0.04, 0.6), Vector3(0, 0.0, -0.3), Color(0.55, 0.35, 0.2), arm).rotation.x = PI / 2
	_mesh(BoxMesh.new(), Vector3(0, 0.08, -0.6), Color(0.8, 0.8, 0.85), arm).scale = Vector3(0.05, 0.18, 0.2)
	n.scale = Vector3.ONE * sc
	return n


func _animate_helpers() -> void:
	var d := get_process_delta_time()
	for h in helper_nodes:
		h.t += d * 7.0
		if h.arm:
			h.arm.rotation.x = absf(sin(h.t)) * 1.4 - 0.2
		h.node.position.y = absf(sin(h.t * 0.5)) * 0.05
