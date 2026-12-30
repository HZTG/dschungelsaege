## Update 59 "Werkstatt & freies Bauen" (Adrian: "mach jetzt einfach alles hinter einander fertig", Plan: Bau-Hammer,
## frei bauen ums Camp mit Waenden, Daechern, Stegen, Treppen, Gluehwuermchen-Laternen, Puzzle-Truhen, Vorratskeller,
## Haengematte, eigenes Zelt fuer jeden, Deko-Shop). Modelle: art/werkstatt.py -> models/werkstatt.glb.
## Bauteile WERK_T.. stehen in main.PIECES; hier: Kollision, Leuchten, [E]-Aktionen, Stapeln, Puzzle-Truhen.
extends Node3D

var main: Node
var headless := false
const GLB := "res://models/werkstatt.glb"
enum { TREPPE, STEG, PLATTFORM, LATERNE, MATTE, ZELT, KELLER, FASS, KISTE, LEITER, ZWERG, FLAMINGO, TEPPICH, AMPEL, WINDSPIEL, STAFFELEI, TOTEM, AXTWAND }
const REST := {"ausgeruht": [180.0, 1.10], "nickerchen": [360.0, 1.15]}  # Buff: [Sekunden, Schaden]
const PUZ_ZONES := [2, 3, 4, 5, 6, 7, 8, 9]  # eine Puzzle-Truhe an jeder geheimen Lichtung
const SYMBOLE := ["Sonne", "Mond", "Stern", "Blatt"]
const SYM_COL := [Color(1, 0.8, 0.25), Color(0.7, 0.8, 1.0), Color(1, 0.95, 0.6), Color(0.45, 0.9, 0.4)]

var lights: Array = []        # [Node3D Laterne, OmniLight3D, CPUParticles3D]
var chimes: Array = []        # Windspiel-Knoten
var chime_t := 3.0
var puz_nodes := {}           # Zone -> {node, raeder: [Node3D]}
var puz_state := {}           # Zone -> [a, b, c] (lokal, nur zum Raten)
var puz_open := 2


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	if headless:
		return
	for z in PUZ_ZONES:
		var n := Node3D.new()
		n.position = puz_pos(z)
		n.rotation.y = puz_rot(z)
		add_child(n)
		var raeder := []  # die Truhe selbst steht in aufhieb.gd (Update 222)
		for k in 3:
			var r := MeshInstance3D.new()
			r.mesh = main.glb_mesh(GLB, "PuzzleRad")
			r.position = Vector3(-0.28 + k * 0.28, 0.32, -0.46)  # Blender +Y vorne = Godot -Z
			r.visibility_range_end = 60.0
			n.add_child(r)
			raeder.append(r)
		puz_nodes[z] = {"node": n, "raeder": raeder}
		puz_state[z] = _puz_start(z)
	_puz_visual()


# ---------------------------------------------------------------- Bauteile

func piece(type: int, n: Node3D, mi: MeshInstance3D, collide: bool) -> void:
	var k: int = type - main.WERK_T
	var pc: Dictionary = main.PIECES[type]
	if k == AXTWAND:
		main.aexte.wall_piece(n, collide)
		return
	if k == ZELT:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.85, 0.85)
		mi.set_surface_override_material(_surface(mi, "ZeltStoff"), m)
		n.set_meta("zelt_mat", m)
		var l := Label3D.new()
		l.position = Vector3(0, 2.6, 0)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.font_size = 40
		l.outline_size = 10
		l.text = "Freies Zelt"
		l.name = "ZeltName"
		n.add_child(l)
	if k == LATERNE and not headless:
		var li := OmniLight3D.new()
		li.position = Vector3(0.6, 1.68, 0)
		li.light_color = Color(0.75, 1.0, 0.45)
		li.omni_range = 7.0
		li.light_energy = 0.0
		n.add_child(li)
		var fx := CPUParticles3D.new()
		fx.position = Vector3(0.6, 1.6, 0)
		fx.amount = 10
		fx.lifetime = 4.0
		fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		fx.emission_sphere_radius = 1.6
		fx.gravity = Vector3.ZERO
		fx.initial_velocity_min = 0.1
		fx.initial_velocity_max = 0.4
		fx.direction = Vector3(0, 1, 0)
		fx.spread = 180.0
		var bm := SphereMesh.new()
		bm.radius = 0.04
		bm.height = 0.08
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.albedo_color = Color(0.85, 1.0, 0.4)
		bm.material = gm
		fx.mesh = bm
		fx.emitting = false
		n.add_child(fx)
		lights.append([n, li, fx])
	if k == WINDSPIEL:
		chimes.append(n)
	if not collide:
		return
	var body := StaticBody3D.new()
	n.add_child(body)
	match k:
		TREPPE:  # Rampe: steigt nach +Z (Blender -Y) auf 3 m
			_shape(body, Vector3(1.8, 0.3, 5.0), Vector3(0, 1.35, 0), Vector3(-0.6435, 0, 0))
		STEG:
			_shape(body, Vector3(4.0, 0.1, 1.6), Vector3(0, 0.95, 0))
		PLATTFORM:
			_shape(body, Vector3(4.0, 0.14, 4.0), Vector3(0, 2.93, 0))
			for x in [-1.85, 1.85]:
				for z in [-1.85, 1.85]:
					_shape(body, Vector3(0.28, 2.86, 0.28), Vector3(x, 1.43, z))
		MATTE:
			for x in [-1.7, 1.7]:
				_shape(body, Vector3(0.26, 2.0, 0.26), Vector3(x, 1.0, 0))
		TEPPICH:
			body.queue_free()
		KELLER:
			_shape(body, Vector3(2.6, 0.45, 2.6), Vector3(0, 0.22, 0))
		ZELT:
			_shape(body, Vector3(2.6, 1.9, 2.6), Vector3(0, 0.95, 0))
		LEITER:
			_shape(body, Vector3(0.7, 3.0, 0.1), Vector3(0, 1.5, 0))
		_:
			var h: float = {LATERNE: 2.2, FASS: 1.0, KISTE: 0.8, ZWERG: 0.9, FLAMINGO: 1.4, AMPEL: 2.4, WINDSPIEL: 2.3, STAFFELEI: 1.6, TOTEM: 2.4}.get(k, 1.0)
			_shape(body, Vector3(pc.r * 1.4, h, pc.r * 1.4), Vector3(0, h / 2.0, 0))


func _shape(body: StaticBody3D, size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	cs.rotation = rot
	body.add_child(cs)


func _surface(mi: MeshInstance3D, mat_name: String) -> int:
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m and m.resource_name == mat_name:
			return i
	return 0


## Bau-Cursor: zeigt man auf die Oberseite eines Bauteils (Boden, Wand, Plattform), wird dort oben gebaut.
func stack(o: Vector3, d: Vector3, p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(o, o + d * 30.0)
	if main.local_player:
		q.exclude = [main.local_player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not is_instance_valid(hit.collider) or not hit.collider.has_meta("piece_id") or hit.normal.y < 0.6:
		return p
	var hp: Vector3 = hit.position
	return Vector3(roundf(hp.x * 2.0) / 2.0, snappedf(hp.y, 0.05), roundf(hp.z * 2.0) / 2.0)


func at_ladder(pos: Vector3) -> bool:
	for id in main.pieces:
		var pc: Dictionary = main.pieces[id]
		var k: int = int(pc.type) - main.WERK_T
		if k != LEITER and k != PLATTFORM:
			continue
		var lp: Vector3 = pc.pos
		if k == PLATTFORM:
			lp = pc.pos + Basis(Vector3.UP, pc.rot) * Vector3(0, 0, -2.15)
		if Vector2(pos.x - lp.x, pos.z - lp.z).length() < 0.8 and pos.y < pc.pos.y + 3.1 and pos.y > pc.pos.y - 0.5:
			return true
	return false


func _process(delta: float) -> void:
	if headless:
		return
	var night: bool = main.is_night()
	for e in lights:
		if is_instance_valid(e[0]):
			e[1].light_energy = lerpf(e[1].light_energy, 1.2 if night else 0.0, delta * 2.0)
			e[2].emitting = night
	chime_t -= delta
	if chime_t <= 0.0:
		chime_t = randf_range(5.0, 11.0)
		var lp = main.local_player
		for c in chimes:
			if is_instance_valid(c) and lp and c.global_position.distance_to(lp.global_position) < 18.0:
				for j in 3:
					get_tree().create_timer(0.12 * j + randf() * 0.05).timeout.connect(func(): main.play_sfx("z_kling", c.global_position + Vector3(0, 2, 0), -13.0, [1.0, 1.25, 1.5, 0.75][randi() % 4]))
				break
	for z in puz_nodes:
		var rr: Array = puz_nodes[z].raeder
		for k in 3:
			var want := -PI / 2.0 * int(puz_state[z][k])
			rr[k].rotation.z = lerp_angle(rr[k].rotation.z, want, delta * 10.0)


func zelt_visuals() -> void:
	var owners: Dictionary = main.prog.get("zelte", {})
	for id in main.pieces:
		var n: Node3D = main.pieces[id].node
		if not is_instance_valid(n) or not n.has_meta("zelt_mat"):
			continue
		var who: String = owners.get(str(id), "")
		n.get_node("ZeltName").text = ("Zelt von %s" % who) if who != "" else "Freies Zelt"
		var c := Color(0.85, 0.85, 0.85)
		if who != "":
			c = Color.from_hsv(float(hash(who) % 1000) / 1000.0, 0.55, 0.85)
		(n.get_meta("zelt_mat") as StandardMaterial3D).albedo_color = c


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	var pp := Vector2(pos.x, pos.z)
	for id in main.pieces:
		var pc: Dictionary = main.pieces[id]
		var k: int = int(pc.type) - main.WERK_T
		if k == AXTWAND and pp.distance_to(Vector2(pc.pos.x, pc.pos.z)) < 3.2:
			return ["werk", k, id]
		if (k == MATTE or k == ZELT) and pp.distance_to(Vector2(pc.pos.x, pc.pos.z)) < 2.4 and absf(pos.y - pc.pos.y) < 2.5:
			return ["werk", k, id]
	for z in PUZ_ZONES:
		var p := puz_pos(z)
		if pp.distance_to(Vector2(p.x, p.z)) < 2.4:
			return ["werk", -1, z]
	return []


func prompt(t: Array) -> String:
	match int(t[1]):
		AXTWAND:
			return "[E] Axt-Sammlung (%d/%d)" % [main.aexte.owned().size(), main.aexte.SAMMEL.size()]
		MATTE:
			return "[E] In die Hängematte legen (+10 % Schaden, 3 min)"
		ZELT:
			var who: String = main.prog.get("zelte", {}).get(str(t[2]), "")
			if who == "":
				return "[E] Dieses Zelt nehmen" if _my_tent() < 0 else "Freies Zelt (du hast schon eins)"
			if who == _me():
				return "[E] Nickerchen im eigenen Zelt (+15 % Schaden, 6 min)"
			return "Zelt von %s" % who
		-1:
			return "Puzzle-Truhe (schon geöffnet)" if int(t[2]) in main.prog.get("puzzle", []) else "[E] Puzzle-Truhe: Runen-Rätsel lösen"
	return ""


func use(t: Array) -> void:
	match int(t[1]):
		AXTWAND:
			main.open_overlay("aexte")
		MATTE:
			req_rest.rpc_id(1, "ausgeruht")
		ZELT:
			req_zelt.rpc_id(1, int(t[2]))
		-1:
			if not int(t[2]) in main.prog.get("puzzle", []):
				puz_open = int(t[2])
				main.open_overlay("puzzle")


func _me() -> String:
	return main.local_player.player_name if main.local_player else ""


func _my_tent() -> int:
	var owners: Dictionary = main.prog.get("zelte", {})
	for id in owners:
		if owners[id] == _me() and main.pieces.has(int(id)):
			return int(id)
	return -1


func rest_mult(peer: int) -> float:
	var m := 1.0
	for b in REST:
		if main._srv_buff(peer, b):
			m = maxf(m, REST[b][1])
	return m


@rpc("any_peer", "call_local", "reliable")
func req_rest(kind: String) -> void:
	if not multiplayer.is_server() or not REST.has(kind):
		return
	var s: int = main._sender()
	if main._srv_buff(s, kind):
		main._tell(s, "Du bist noch ausgeruht. Ab an die Arbeit!")
		return
	if not main.buffs.has(s):
		main.buffs[s] = {}
	main.buffs[s][kind] = Time.get_ticks_msec() / 1000.0 + float(REST[kind][0])
	main._send_inv(s)
	rest_fx.rpc(s, kind)


@rpc("authority", "call_local", "reliable")
func rest_fx(peer: int, kind: String) -> void:
	var p: Node3D = main._player(peer)
	if p == null or not is_instance_valid(p):
		return
	main.chips(p.global_position + Vector3(0, 1.6, 0), Color(0.8, 0.9, 1.0), 10)
	if peer == multiplayer.get_unique_id():
		main.play_sfx("sz_schnarch", null, -4.0, 1.6)
		main.notify_local("Zzz... ausgeruht! +%d %% Schaden für %d Minuten." % [int(round((REST[kind][1] - 1.0) * 100.0)), int(REST[kind][0] / 60.0)])


@rpc("any_peer", "call_local", "reliable")
func req_zelt(id: int) -> void:
	if not multiplayer.is_server() or not main.pieces.has(id) or int(main.pieces[id].type) != main.WERK_T + ZELT:
		return
	var s: int = main._sender()
	var who: String = main._pname(s)
	if not main.prog.has("zelte"):
		main.prog["zelte"] = {}
	var owners: Dictionary = main.prog.zelte
	var cur: String = owners.get(str(id), "")
	if cur == "":
		for k in owners.keys():
			if owners[k] == who and main.pieces.has(int(k)):
				main._tell(s, "Du hast schon ein Zelt.")
				return
		owners[str(id)] = who
		main._send_team(0, "%s hat jetzt ein eigenes Zelt!" % who)
		main.sync_prog.rpc(main.prog)
	elif cur == who:
		req_rest("nickerchen")
	else:
		main._tell(s, "Das ist das Zelt von %s." % cur)


# ---------------------------------------------------------------- Puzzle-Truhen

func puz_pos(z: int) -> Vector3:
	return main.lichtung_pos(z) + Vector3(sin(z * 2.1), 0, cos(z * 2.1)) * 6.0


func puz_rot(z: int) -> float:
	var p := puz_pos(z)
	var c: Vector3 = main.lichtung_pos(z)
	return atan2(p.x - c.x, p.z - c.z)  # Vorderseite (-Z) schaut zur Lichtung


## Start: vom geloesten Zustand aus zufaellig gedreht, also immer loesbar.
func _puz_start(z: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5900 + z
	var st := [0, 0, 0]
	while st[0] == st[1] and st[1] == st[2]:
		for i in 3 + z % 3:
			_turn(st, rng.randi() % 3)
	return st


static func _turn(st: Array, i: int) -> void:
	st[i] = (st[i] + 1) % 4
	st[(i + 1) % 3] = (st[(i + 1) % 3] + 1) % 4


func fill() -> void:
	var g: Node = main.guistil
	var z := puz_open
	var st: Array = puz_state.get(z, [0, 0, 0])
	main.overlay_title.text = "PUZZLE-TRUHE"
	var body: VBoxContainer = main.overlay_body
	var row: GridContainer = g.raster(body, 3)
	for k in 3:
		var v: VBoxContainer = g.blatt(row)
		var med: Control = g.medaillon(["wetter_sonne", "t_offline", "f_stern", "au_blatt"][int(st[k])], SYM_COL[int(st[k])], 120)
		med.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(med)
		var l: Label = g._label(v, SYMBOLE[int(st[k])], 24, SYM_COL[int(st[k])].darkened(0.45), true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(180, 0)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		main._btn(v, "Rad %d drehen" % (k + 1), true, func():
			_turn(puz_state[z], k)
			main.play_sfx("hammer", null, -11.0, 0.8 + 0.15 * k)
			if _solved(puz_state[z]):
				req_puzzle.rpc_id(1, z, puz_state[z])
				main.open_overlay("")
			else:
				main._fill_overlay())
	g.hinweis(body, "Achtung: Jedes Rad dreht das Rad rechts daneben mit. Rad 3 dreht Rad 1.")
	main._btn(body, "Von vorn anfangen", true, func():
		puz_state[z] = _puz_start(z)
		main._fill_overlay()).theme_type_variation = "GhostButton"


static func _solved(st: Array) -> bool:
	return st[0] == st[1] and st[1] == st[2]


func reward(z: int) -> float:
	return main.zone_value(maxi(z, main.unlocked_zone)) * 60.0 * main.lohn_mult()


@rpc("any_peer", "call_local", "reliable")
func req_puzzle(z: int, st: Array) -> void:
	if not multiplayer.is_server() or not z in PUZ_ZONES or st.size() != 3 or not _solved(st):
		return
	var s: int = main._sender()
	if await main.netzwelt.war_bei(s, puz_pos(z), 4.0):
		geknackt(z, s)


## Host: Rätsel gelöst oder mit der Axt aufgeschlagen (aufhieb.gd)
func geknackt(z: int, s: int) -> void:
	var done: Array = main.prog.get("puzzle", [])
	if z in done:
		return
	main.funktionen.aufhieb.auf("p%d" % z, [["taler", 9], ["juwel", 1], ["harz", 3]], s)
	done.append(z)
	main.prog["puzzle"] = done
	var geld := reward(z)
	main.money += geld
	main._give_alle({"juwel": 1, "harz": 3})
	puzzle_fx.rpc(z)
	main.aexte.on_puzzle(done.size(), s)
	main._send_team(0, "%s hat eine Puzzle-Truhe geknackt: +%s! Jeder bekommt 1 Juwel, 3 Harz und eine Axt. (%d/%d Truhen)" % [main._pname(s), main.fmt(geld), done.size(), PUZ_ZONES.size()])


@rpc("authority", "call_local", "reliable")
func puzzle_fx(z: int) -> void:
	_puz_visual()
	if headless:
		return
	main.confetti_at(puz_pos(z) + Vector3(0, 1, 0))


func _puz_visual() -> void:
	var done: Array = main.prog.get("puzzle", [])
	for z in puz_nodes:
		var open: bool = z in done
		if open:
			puz_state[z] = [0, 0, 0]
		for r in puz_nodes[z].raeder:
			r.transparency = 0.6 if open else 0.0
