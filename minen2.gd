extends Node
## Update 67: Mine & Inseln 2. Lore-Achterbahn in jeder Etage, Zwerg Bruni (Erz-Tausch + Tagesauftrag),
## leuchtende Erzadern, Fischer Fiete im Insel-Dorf, Grotte hinter dem Wasserfall, geheime Felsspalten, Bambuswald.

var main: Node
var headless := false

const GLB := "res://models/minen2.glb"  # art/minen2.py
const LORE_R := 12.0
const LORE_Y := 3.6
const LORE_DUR := 20.0
const GEMS := 8
const LORE_CD := 60.0
const GROTTE_Z := 600.0
const SPALT_ZONES := [3, 5, 7, 11, 13, 17]
const BAMBUS_CELL := 44.0
const BRUNI_LINES := ["Erz ist wie Bart: je länger man wartet, desto schöner.", "Du willst tauschen? Ich zahl fair. Fast.",
	"Mein Ur-Ur-Opa hat diese Mine gegraben. Mit einem Löffel.", "Pass auf die Fledermäuse auf. Die klauen Münzen.",
	"Hast du die Lore probiert? Ich hab sie gebaut. Bremsen sind überbewertet."]
const FIETE_LINES := ["Moin! Das Meer gibt, das Meer nimmt. Meistens gibt es.", "Fisch vom Teich? Gib her, ich zahl doppelt!",
	"Ich hab mal einen Goldfisch so groß wie ein Floß gefangen. Ehrlich.", "Hinter dem Wasserfall in der Mine glitzert was. Hab ich gehört."]
const BRUNI_WANT := ["kupfer", "eisen", "gluterz", "kristall"]
const FIETE_WANT := ["fisch", "kugelfisch", "fisch", "goldfisch"]

var lore_k := 0
var lore_gems: Array = []  # je Etage: Array von MeshInstance3D
var lore_got := 0
var cart: Node3D
var lore_cd := 0.0
var bruni: Node3D
var fiete: Node3D
var ore_lights: Array = []  # [OmniLight3D, cave]
var bambus := {}  # Vector2i -> Node3D
var spalten: Array = []
var gebaut := false
var line_i := 0
var srv_cd := {}  # Host: peer -> Lore-Cooldown-Ende


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


# ---------------------------------------------------------------- Positionen

func lore_pos(t: float, k := -1) -> Vector3:
	var c: Vector3 = main.cave_center(lore_k if k < 0 else k)
	var a := PI / 2 + t * TAU
	return c + Vector3(cos(a) * LORE_R, LORE_Y + 1.3 * sin(3.0 * (a - PI / 2)), sin(a) * LORE_R)


func lore_station(k: int) -> Vector3:
	return main.cave_center(k) + Vector3(0, 0, LORE_R + 1.8)


func bruni_pos() -> Vector3:
	return main.amboss_pos() + Vector3(-3.0, 0, 3.5)


func fiete_pos() -> Vector3:
	return main.DOCK_END + Vector3(-3.0, 0, -2.5)


func fall_pos(k: int) -> Vector3:
	return main.cave_center(k) + Vector3(-main.CAVE_R + 3.4, 0, 0)


func grotte(k: int) -> Vector3:
	return Vector3(main.CAVE_X + 300.0 * k, 0, GROTTE_Z)


func spalt_pos(i: int) -> Vector3:
	var z: int = SPALT_ZONES[i]
	var a := 2.1 * z  # gegenueber der Hoehlenmalerei auf derselben Lichtung
	return main._flat(main.lichtung_pos(z)) + Vector3(sin(a), 0, cos(a)) * 9.0


func clear_spots() -> Array:
	var a := []
	for i in SPALT_ZONES.size():
		a.append([spalt_pos(i), 3.5])
	return a


func _day() -> int:
	return main.echter_tag()


# ---------------------------------------------------------------- Aufbau

func _part(name: String, pos: Vector3, rot := 0.0, sc := 1.0, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, name)
	mi.transform = Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * sc), pos)
	main.add_child(mi)
	if solid and mi.mesh:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		body.add_child(cs)
		mi.add_child(body)
	return mi


func _bau() -> void:
	gebaut = true
	for k in main.ETAGEN.size():
		_bau_bahn(k)
		_bau_grotte(k)
	var bp := bruni_pos()
	bruni = _part("Bruni", bp, main._yaw_to(bp, main.cave_center(1)), 1.15, true)
	main._label("ZWERG BRUNI  [E]", bp + Vector3(0, 2.4, 0), main, 56)
	var fp := fiete_pos()
	fiete = _part("Fiete", fp, main._yaw_to(fp, main.DOCK_END + Vector3(0, 0, 8)), 1.0, true)
	main._label("FISCHER FIETE  [E]", fp + Vector3(0, 2.7, 0), main, 56)
	for i in SPALT_ZONES.size():
		var p := spalt_pos(i)
		var s := _part("Felsspalte", p, main._yaw_to(p, main.lichtung_pos(SPALT_ZONES[i])), 1.0, true)
		spalten.append(s)
	if headless:
		return
	for id in main.ore_nodes.size():  # leuchtende Erzadern
		var l := OmniLight3D.new()
		l.light_color = main.ITEMS[main.ore_kind[id]].color.lightened(0.3)
		l.light_energy = 0.9
		l.omni_range = 4.0
		l.position = Vector3(0, 1.2, 0)
		(main.ore_nodes[id][0] as Node3D).add_child(l)
		ore_lights.append([l, main.ore_cave[id], randf() * TAU])


func _bau_bahn(k: int) -> void:
	var n := 120
	var rails := MultiMesh.new()
	rails.transform_format = MultiMesh.TRANSFORM_3D
	var rm := BoxMesh.new()
	rm.size = Vector3(0.09, 0.09, 1.0)
	rm.material = main._mat(Color(0.5, 0.5, 0.55))
	rails.mesh = rm
	rails.instance_count = n * 2
	var sl := MultiMesh.new()
	sl.transform_format = MultiMesh.TRANSFORM_3D
	var sm := BoxMesh.new()
	sm.size = Vector3(1.3, 0.1, 0.26)
	sm.material = main._mat(Color(0.42, 0.26, 0.14))
	sl.mesh = sm
	sl.instance_count = n
	for i in n:
		var p0 := lore_pos(float(i) / n, k)
		var p1 := lore_pos(float(i + 1) / n, k)
		var fwd := (p1 - p0)
		var len := fwd.length()
		var b := Basis.looking_at(fwd.normalized(), Vector3.UP)
		var mid := (p0 + p1) * 0.5
		var side: Vector3 = b.x
		rails.set_instance_transform(i * 2, Transform3D(b * Basis.from_scale(Vector3(1, 1, len + 0.05)), mid + side * 0.45))
		rails.set_instance_transform(i * 2 + 1, Transform3D(b * Basis.from_scale(Vector3(1, 1, len + 0.05)), mid - side * 0.45))
		sl.set_instance_transform(i, Transform3D(b, mid - Vector3(0, 0.08, 0)))
		if i % 10 == 0 and not main.lava_pools.any(func(lp): return main._flat(p0).distance_to(main._flat(lp[0])) < float(lp[1]) + 0.9):  # kein Bock in der Lava
			var g := Vector3(p0.x, main.cave_center(k).y, p0.z)
			var bock := _part("Bahnbock", g, atan2(-side.x, -side.z) + PI / 2)
			bock.scale = Vector3(1, (p0.y - 0.15) / 3.5, 1)
	for mm in [rails, sl]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		main.add_child(mi)
	var st := lore_station(k)
	main._mine_part("Lore", st + Vector3(1.6, 0, 0), 0.0)
	main._label("LORE-FAHRT  [E]", st + Vector3(0, 2.6, 0), main, 60)
	var gems: Array = []
	if not headless:
		for i in GEMS:
			var g: MeshInstance3D = main._mesh(main.glb_mesh(main.WELT149, "Edelstein"), lore_pos((i + 0.5) / GEMS, k) + Vector3(0, 1.3, 0), main.ITEMS[main.ETAGEN[k].ores[0]].color, main)
			var gm := g.material_override as StandardMaterial3D
			gm.emission_enabled = true
			gm.emission = gm.albedo_color
			gm.emission_energy_multiplier = 0.25
			gems.append(g)
	lore_gems.append(gems)


func _bau_grotte(k: int) -> void:
	var c := grotte(k)
	main._mine_part("Hoehle", c, 0.0, 0.45, true)
	main._mine_part("Hoehlenboden", c, 0.0, 0.45)
	var fl := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 13.0
	cyl.height = 2.0
	cs.shape = cyl
	fl.position = c + Vector3(0, -1.0, 0)
	fl.add_child(cs)
	main.add_child(fl)
	_part("Truhe2", c + Vector3(0, 0, -6.5), 0.0, 1.3, true)
	main._label("GEHEIME GROTTE", c + Vector3(0, 4.5, -6.5), main, 70)
	main._label("ZURÜCK  [E]", c + Vector3(0, 2.6, 7.0), main, 56)
	if headless:
		return
	for j in 7:
		var a := TAU * j / 7.0
		main._mine_part("Kristallader", c + Vector3(cos(a), 0, sin(a)) * 9.0, a, 0.6)
	var pool: MeshInstance3D = main._mesh(main._cyl(2.6, 2.6, 0.1, 20), c + Vector3(3.5, 0.03, 1.0), Color(0.2, 0.6, 0.8), main)
	pool.material_override = main.water_mat(0.0)
	for col in [Color(0.5, 0.9, 1.0), Color(0.9, 0.6, 1.0)]:
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 1.3
		l.omni_range = 14.0
		l.position = c + Vector3(randf_range(-4, 4), 4.5, randf_range(-4, 4))
		main.add_child(l)


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if not gebaut:
		_bau()
	lore_cd = maxf(0.0, lore_cd - delta)
	if headless:
		return
	var lp: Node3D = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	var pp: Vector3 = lp.global_position
	var cave: int = main.cave_of(pp)
	var t := Time.get_ticks_msec() / 1000.0
	if cave >= 0:
		for e in ore_lights:
			var l: OmniLight3D = e[0]
			if int(e[1]) == cave:
				l.light_energy = 0.7 + 0.45 * sin(t * 1.8 + float(e[2]))
		for g in lore_gems[cave]:
			g.rotation.y = t * 2.0
	if main.ride_kind == "lore":
		_lore_tick(pp)
	if bruni:
		bruni.rotation.z = sin(t * 1.3) * 0.02
	_bambus(pp, cave < 0)


func _lore_tick(pp: Vector3) -> void:
	if cart == null:
		cart = main._mine_part("Lore", pp, 0.0)
	cart.visible = true
	var t: float = main.local_player.ride_t
	var a := lore_pos(maxf(0.0, t - 0.004))
	var b := lore_pos(minf(1.0, t + 0.004))
	cart.global_position = pp - Vector3(0, 0.55, 0)
	if a.distance_to(b) > 0.01:
		cart.global_transform.basis = Basis.looking_at((b - a).normalized(), Vector3.UP).rotated(Vector3.UP, PI / 2)
	for g in lore_gems[lore_k]:
		if g.visible and g.global_position.distance_to(pp + Vector3(0, 0.8, 0)) < 2.0:
			g.visible = false
			lore_got += 1
			main.play_sfx("coin", g.global_position, -6.0, 1.0 + 0.08 * lore_got)
			main.chips(g.global_position, (g.material_override as StandardMaterial3D).albedo_color, 14)


func lore_start(k: int) -> void:
	if lore_cd > 0.0:
		main.notify_local("Die Lore muss erst zurückrollen... (%d s)" % ceili(lore_cd))
		return
	lore_k = k
	lore_got = 0
	for g in lore_gems[k]:
		g.visible = true
	main._ride_start("lore", lore_pos(0.0), lore_pos(0.5), LORE_DUR, 0.0)
	main.notify_local("Festhalten! Sammel die leuchtenden Steine ein!")
	main.play_sfx("kette", null, -2.0, 0.8)


## main.ride_done
func lore_done() -> void:
	lore_cd = LORE_CD
	if cart:
		cart.visible = false
	main.local_player.global_position = lore_station(lore_k) + Vector3(0, 0.6, 1.0)
	req_lore.rpc_id(1, lore_k, lore_got)


@rpc("any_peer", "call_local", "reliable")
func req_lore(k: int, got: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= main.ETAGEN.size() or got < 0 or got > GEMS:
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, main.cave_center(k), LORE_R + 4.0):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(srv_cd.get(s, 0.0)):
		return
	srv_cd[s] = now + LORE_CD - 5.0
	var e: Dictionary = main.ETAGEN[k]
	if got > 0:
		main._give(s, str(e.ores[0]), got)
	var txt := "Lore-Fahrt: %d von %d Steinen!" % [got, GEMS]
	if got == GEMS:
		main._give(s, str(e.rare), 1)
		txt += "  ALLE! Bonus: 1 %s" % main.ITEMS[str(e.rare)].name
	main._tell(s, txt)


# ---------------------------------------------------------------- Bambuswald (nur Wiesen, Zone 2 bis 8)

func bambus_at(key: Vector2i) -> Vector3:
	var h := hash(key * 11 + Vector2i(67, 5))
	if h % 4 != 0:
		return Vector3.INF
	var p := Vector3((key.x + 0.3 + 0.4 * float(h % 71) / 71.0) * BAMBUS_CELL, 0, (key.y + 0.3 + 0.4 * float(h % 73) / 73.0) * BAMBUS_CELL)
	var z: int = main.zone_at(p)
	if z < 2 or z > 8 or not main._meadow(p) or main._on_trail(p, 6.0):
		return Vector3.INF
	return p


func _bambus(pp: Vector3, draussen: bool) -> void:
	var k0 := Vector2i(floori(pp.x / BAMBUS_CELL), floori(pp.z / BAMBUS_CELL))
	var want := {}
	if draussen:
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				want[k0 + Vector2i(dx, dz)] = true
	for k in bambus.keys():
		if not want.has(k):
			if bambus[k]:
				bambus[k].queue_free()
			bambus.erase(k)
	for k in want:
		if bambus.has(k):
			continue
		var p := bambus_at(k)
		bambus[k] = _bau_bambus(p) if p != Vector3.INF else null
	var t := Time.get_ticks_msec() / 1000.0
	for k in bambus:
		var n: Node3D = bambus[k]
		if n == null:
			continue
		n.rotation.z = sin(t * 0.8 + k.x) * 0.015 * main.wind_now
		if main._flat(pp).distance_to(main._flat(n.global_position)) < 7.0 and main.local_player.velocity.length() > 2.0 and randf() < 0.03:
			main.play_sfx("holzblock", pp + Vector3(randf_range(-2, 2), 2, randf_range(-2, 2)), -14.0, 1.4)


func _bau_bambus(p: Vector3) -> Node3D:
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = p
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = main.glb_mesh(GLB, "Bambus")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(int(p.x), int(p.z)))
	mm.instance_count = 46
	for i in 46:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 8.0
		var s := rng.randf_range(0.7, 1.35)
		var b := Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3(cos(a), 0, sin(a)).cross(Vector3.UP), rng.randf_range(-0.08, 0.08)).scaled(Vector3(1, s, 1))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * r, 0, sin(a) * r)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	n.add_child(mi)
	return n


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	var pp := Vector2(pos.x, pos.z)
	var cave: int = main.cave_of(pos)
	if cave >= 0:
		if pos.z > GROTTE_Z - 50.0:
			var g := grotte(cave)
			if pp.distance_to(Vector2(g.x, g.z - 6.5)) < 2.6:
				return ["minen2", "truhe", cave]
			if pp.distance_to(Vector2(g.x, g.z + 7.0)) < 3.0:
				return ["minen2", "raus", cave]
			return []
		var st := lore_station(cave)
		if pp.distance_to(Vector2(st.x, st.z)) < 2.6 and pos.y < 2.0:
			return ["minen2", "lore", cave]
		if cave == 1 and pp.distance_to(Vector2(bruni_pos().x, bruni_pos().z)) < 2.4:
			return ["minen2", "bruni"]
		if cave < 2:
			var f := fall_pos(cave)
			if pp.distance_to(Vector2(f.x, f.z)) < 3.0:
				return ["minen2", "fall", cave]
		return []
	var fp := fiete_pos()
	if pp.distance_to(Vector2(fp.x, fp.z)) < 2.4:
		return ["minen2", "fiete"]
	for i in SPALT_ZONES.size():
		if SPALT_ZONES[i] > main.unlocked_zone:
			continue
		var s := spalt_pos(i)
		if pp.distance_to(Vector2(s.x, s.z)) < 3.0:
			return ["minen2", "spalt", i]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"lore":
			return "[E] Lore-Fahrt!" if lore_cd <= 0.0 else "Lore rollt zurück... %d s" % ceili(lore_cd)
		"bruni":
			return "[E] Mit Zwerg Bruni reden"
		"fiete":
			return "[E] Mit Fischer Fiete reden"
		"fall":
			return "[E] Hinter den Wasserfall schauen"
		"truhe":
			return "[E] Schatztruhe öffnen"
		"raus":
			return "[E] Zurück durch den Wasserfall"
		"spalt":
			return "[E] Durch die Felsspalte quetschen"
	return ""


func use(t: Array) -> void:
	match str(t[1]):
		"lore":
			lore_start(int(t[2]))
		"bruni", "fiete":
			line_i = randi()
			main.open_overlay(str(t[1]))
		"fall":
			var k := int(t[2])
			main._fade(func():
				main.teleport_to(grotte(k) + Vector3(0, 0.5, 5.0))
				main.local_player.yaw = 0.0)
			main.play_sfx("klack", null, -6.0, 0.5)
		"raus":
			var k := int(t[2])
			main._fade(func(): main.teleport_to(fall_pos(k) + Vector3(3.0, 0.5, 0)))
		"truhe":
			req_truhe.rpc_id(1, int(t[2]))
		"spalt":
			var i := int(t[2])
			main._fade(func(): req_spalt.rpc_id(1, i))
			main.notify_local("Du quetschst dich durch den engen Spalt...")


@rpc("any_peer", "call_local", "reliable")
func req_truhe(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= main.ETAGEN.size():
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, grotte(k) + Vector3(0, 0, -6.5), 2.6):
		return
	var who: String = main._pname(s)
	var tage: Dictionary = main.prog.get("grotte_tag", {})
	var key := "%s/%d" % [who, k]
	if int(tage.get(key, -1)) == _day():
		main._tell(s, "Die Truhe ist leer. Um Mitternacht (echte Uhr) glitzert es wieder!")
		return
	tage[key] = _day()
	main.prog["grotte_tag"] = tage
	var e: Dictionary = main.ETAGEN[k]
	main._give(s, str(e.rare), 1)
	main._give(s, str(e.ores2[0]) if int(e.ores2[1]) > 0 else str(e.ores[0]), 3)
	var geld: float = 60.0 * main.zone_value(main.unlocked_zone) * main.mill_mult()
	print("MP minen2.gd:464 ", main.money)
	main.money += geld
	main._tell(s, "Schatz hinter dem Wasserfall! 1 %s, 3 Erz und %s Geld." % [main.ITEMS[str(e.rare)].name, main.fmt(geld)])
	main.book_add("grotte")


@rpc("any_peer", "call_local", "reliable")
func req_spalt(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= SPALT_ZONES.size() or SPALT_ZONES[i] > main.unlocked_zone:
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, spalt_pos(i), 3.0):
		return
	var who: String = main._pname(s)
	var tage: Dictionary = main.prog.get("spalt_tag", {})
	var key := "%s/%d" % [who, i]
	if int(tage.get(key, -1)) == _day():
		main._tell(s, "Hier hast du heute schon alles gefunden. Ab Mitternacht (echte Uhr) wieder!")
		return
	tage[key] = _day()
	main.prog["spalt_tag"] = tage
	var loot: Array = [["bernstein", 1], ["kupfer", 3], ["eisen", 2], ["kristall", 1], ["juwel", 1], ["harz", 3]]
	var l: Array = loot[(i + _day()) % loot.size()]
	main._give(s, str(l[0]), int(l[1]))
	main._tell(s, "Im Spalt glitzert was: %d %s!" % [int(l[1]), main.ITEMS[str(l[0])].name])
	var gef: Array = main.prog.get("spalten", [])
	if not i in gef:
		gef.append(i)
		main.prog["spalten"] = gef
		if gef.size() == SPALT_ZONES.size():
			main._send_team(0, "%s hat alle %d geheimen Felsspalten gefunden!" % [who, SPALT_ZONES.size()])
		main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Bruni und Fiete

func _wunsch(npc: String) -> Array:
	var d := _day()
	if npc == "bruni":
		return [BRUNI_WANT[d % BRUNI_WANT.size()], 6]
	return [FIETE_WANT[d % FIETE_WANT.size()], 3 if FIETE_WANT[d % FIETE_WANT.size()] == "fisch" else 1]


func _tausch_items(npc: String) -> Array:
	return ["kupfer", "eisen", "gluterz", "kristall"] if npc == "bruni" else ["fisch", "kugelfisch", "goldfisch"]


func preis(item: String, npc: String) -> float:
	return main.item_value(item) * (1.5 if npc == "bruni" else 2.0)


func fill(npc: String) -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "ZWERG BRUNI" if npc == "bruni" else "FISCHER FIETE"
	var lines: Array = BRUNI_LINES if npc == "bruni" else FIETE_LINES
	g.kachel(body, npc, main.guistil.GOLD, "Zahlt das 1,5-Fache" if npc == "bruni" else "Zahlt den doppelten Preis", "\"%s\"" % lines[line_i % lines.size()], [], "card_max")
	var ra: GridContainer = g.raster(body)
	for it in _tausch_items(npc):
		var have := int(main.my_inv.get(it, 0))
		var item: String = it
		g.kachel(ra, "item_" + item, main.guistil.GOLD, main.ITEMS[it].name, "Du hast [b]%d[/b]. Jedes bringt [b]%s Geld[/b]." % [have, main.fmt(preis(it, npc))],
			[["1 verkaufen", true, func(): req_tausch.rpc_id(1, npc, item, false)]] + ([["Alle", true, func(): req_tausch.rpc_id(1, npc, item, true)]] if have > 1 else []) if have > 0 else [], "card" if have > 0 else "card_off")
	var w := _wunsch(npc)
	var done := int(main.prog.get("auftrag_tag", {}).get("%s/%s" % [main._pname(multiplayer.get_unique_id()), npc], -1)) == _day()
	g.leiste(body, "Wunsch des Tages")
	g.kachel(body, "item_" + str(w[0]), main.guistil.GOLD, "Bring %d %s" % [int(w[1]), main.ITEMS[str(w[0])].name], "Erledigt! Um Mitternacht (echte Uhr) gibt es einen neuen." if done else "Dafür gibt es 1 Juwel und Extra-Geld.\n" + g.kosten({str(w[0]): int(w[1])}),
		[] if done else [["Abgeben", int(main.my_inv.get(str(w[0]), 0)) >= int(w[1]), func(): req_wunsch.rpc_id(1, npc)]], "card_off" if done else "card", -1, true)


@rpc("any_peer", "call_local", "reliable")
func req_tausch(npc: String, item: String, alle: bool) -> void:
	if not multiplayer.is_server() or not npc in ["bruni", "fiete"] or not item in _tausch_items(npc):
		return
	var s: int = main._sender()
	var have := int(main.inv.get(s, {}).get(item, 0))
	var n := have if alle else mini(1, have)
	if n <= 0:
		return
	main.inv[s][item] = have - n
	var geld := preis(item, npc) * n
	print("MP minen2.gd:544 ", main.money)
	main.money += geld
	main._send_inv(s)
	main._tell(s, "%d %s getauscht: +%s" % [n, main.sache(item, n), main.fmt(geld)])
	refresh_ui.rpc_id(s)


@rpc("any_peer", "call_local", "reliable")
func req_wunsch(npc: String) -> void:
	if not multiplayer.is_server() or not npc in ["bruni", "fiete"]:
		return
	var s: int = main._sender()
	var w := _wunsch(npc)
	var item := str(w[0])
	var key := "%s/%s" % [main._pname(s), npc]
	var tage: Dictionary = main.prog.get("auftrag_tag", {})
	if int(tage.get(key, -1)) == _day() or int(main.inv.get(s, {}).get(item, 0)) < int(w[1]):
		return
	main.inv[s][item] = int(main.inv[s][item]) - int(w[1])
	tage[key] = _day()
	main.prog["auftrag_tag"] = tage
	main._give(s, "juwel", 1)
	var geld := preis(item, npc) * int(w[1]) * 2.0
	print("MP minen2.gd:566 ", main.money)
	main.money += geld
	main._tell(s, "%s freut sich riesig! 1 Juwel und %s Geld." % ["Bruni" if npc == "bruni" else "Fiete", main.fmt(geld)])
	main.sync_prog.rpc(main.prog)
	refresh_ui.rpc_id(s)


@rpc("authority", "call_local", "reliable")
func refresh_ui() -> void:
	if main.overlay_kind in ["bruni", "fiete"]:
		get_tree().create_timer(0.15).timeout.connect(func(): main.open_overlay(main.overlay_kind))
