extends Node3D
## Update 62 Begleiter & Tiere: jeder sucht sich am Tierhaus einen Begleiter aus (Katze, Kapi, Eule) mit eigener Faehigkeit,
## Pflege (Glueck, Fuettern, Streicheln) und Freundschafts-Stufe; nachts leuchten Begleiter wie kleine Laternen.
## Dazu Tiere im Camp: Pfau schlaegt Rad, Froesche am Teich, Eule auf dem Pfahl, Ameisen-Strasse, Gluehwuermchen im Glas,
## und wer alle Tiere begruesst, wird Tierfreund. main.gd legt den Knoten als "Tiere" auf jedem Rechner an.

var main: Node
var headless := false

const GLB := "res://models/tiere.glb"  # art/tiere.py
const LP := preload("res://lagerplan.gd")
const Figuren := preload("res://figuren.gd")
const TIERFIGUR := preload("res://tierfigur.gd")
const EULE_BLICKE := [[0.0, 0.0], [0.7, 0.0], [0.7, 0.25], [-0.4, 0.0], [0.2, -0.2], [-0.8, 0.0]]  # [Drehung, Kopf schief]
const HAUS_POS := Vector3(LP.PLAN.Tierhaus[0], 0, LP.PLAN.Tierhaus[1])
static var EULE_POS := _bei_haus("Tierhaus", 3.05, -0.3)      # Pfahl neben dem Tierhaus
static var ANT_A := _bei_haus("OpasGarten", -6.1, 5.6)        # Ameisenstraße hinter Opas Garten
static var ANT_B := _bei_haus("OpasGarten", -0.9, 5.2)
const FROG_N := 5
const GLAS_MAX := 12
const GLAS_R := 8.6           # Glaeser im Kreis ums Lagerfeuer
const SCHWARM := [Vector3(-64.5, 0, 330.5), Vector3(81, 0, 233), Vector3(-68.5, 0, 214)]
const ARTEN := {
	"waschbaer": {"name": "Waschbär", "info": "Lernt immer mehr: Sachen aus Büschen und Tonnen klauen, Holz tragen, am Feuer Bass spielen", "futter": "banane"},
	"katze": {"name": "Katze", "info": "Spürnase: +2 % Geld beim Verkaufen je Stufe. Lernt am Teich fischen", "futter": "melone"},
	"kapi": {"name": "Kapi", "info": "Gemütlich: +2 % schneller laufen je Stufe. Lernt im Wald schnüffeln", "futter": "banane"},
	"eule": {"name": "Eule", "info": "Nachtauge: nachts +3 % Schaden je Stufe. Lernt, dir den Weg zu Riesen zu zeigen", "futter": "kokos"},
	"affe": {"name": "Äffchen", "info": "Macht dir alles nach. Lernt hacken und legt Holz ins Lager", "futter": "banane"},  # Update 170: tierlehre.gd
}
const STUFE_F := [0, 3, 8, 15, 25]   # Futter-Zahl fuer Stufe 1..5
const TIERFREUND := {"katze": "Campkatze streicheln", "pfau": "Pfau Rad schlagen lassen", "frosch": "Frosch kitzeln",
	"eule": "Eule grüßen", "ameisen": "Ameisenstraße anschauen", "begleiter": "Eigenen Begleiter streicheln"}
const PET_CD := 30000
const LAUNE_GUT := 60.0     # Update 114: ab hier gute Laune (+2 % Geld), unter 25 trottet er traurig hinterher
const LAUNE_BONUS := 0.02

var comps := {}       # Spielername -> {art, node, light, t}
var pfau: Node3D
var pfau_beine: Array = []
var pfau_rad: MeshInstance3D
var pfau_t := 0.0     # > 0: Rad offen
var pfau_goal := Vector3.ZERO
var pfau_weg := {}
var pfau_wait := 0.0
var frogs: Array = [] # {node, home, hop}
var eule_cam: MeshInstance3D
var ants: MultiMeshInstance3D
var jars: Array = []
var jar_lights: Array = []
var swarms: Array = []
var shown_glas := -1
var decay_acc := 0.0
var pet_last := {}    # Host: peer -> ms
var swarm_used := {}  # Host: Schwarm -> ms


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	_collision()
	if headless:
		return
	var haus := MeshInstance3D.new()
	haus.mesh = main.glb_mesh("res://models/wohnen.glb", "Tierhaus")  # Update 149, art/wohnen.py
	haus.position = HAUS_POS
	haus.rotation.y = LP.dreh("Tierhaus")
	add_child(haus)
	_build_eule()
	_build_pfau()
	_build_frogs()
	_build_ants()
	_build_swarms()


func _face_camp(p: Vector3) -> float:
	var d: Vector3 = (main.CENTER - p).normalized()
	return atan2(-d.x, -d.z)


func _collision() -> void:
	var sb := StaticBody3D.new()
	sb.position = HAUS_POS
	sb.rotation.y = 0.0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.2, 2.2, 2.2)
	cs.shape = bs
	cs.position.y = 1.1
	sb.add_child(cs)
	add_child(sb)


static func _bei_haus(k: String, x: float, z: float) -> Vector3:
	return LP.ort(k) + Basis(Vector3.UP, LP.dreh(k)) * Vector3(x, 0, z)


func clear_spots() -> Array:
	var a := [[HAUS_POS, 6.0], [ANT_B, 2.0]]
	for p in SCHWARM:
		a.append([p, 3.0])
	return a


# ---------------------------------------------------------------- Werte (Host und alle)

func entry(name: String) -> Dictionary:
	return main.prog.get("begl", {}).get(name, {})


func stufe(e: Dictionary) -> int:
	var f := int(e.get("f", 0))
	var s := 0
	for k in STUFE_F.size():
		if f >= STUFE_F[k]:
			s = k + 1
	return s


## Staerke der Faehigkeit: Stufe, halbiert wenn der Begleiter traurig ist
func _power(name: String, art: String) -> float:
	var e := entry(name)
	if e.is_empty() or str(e.get("a", "")) != art:
		return 0.0
	return stufe(e) * (1.0 if float(e.get("g", 0.0)) >= 25.0 else 0.5)


func _is_tierfreund(name: String) -> bool:
	return main.prog.get("tierf", {}).get(name, []).size() >= TIERFREUND.size()


func dmg_mult(peer: int) -> float:
	var n: String = main._pname(peer)
	var m := 1.0 + (0.03 * _power(n, "eule") if main.is_night() else 0.0)
	return m * (1.05 if main._srv_buff(peer, "pfau") else 1.0)


func geld_mult(peer: int) -> float:
	var n: String = main._pname(peer)
	var m := 1.0 + 0.02 * _power(n, "katze") + (0.03 if _is_tierfreund(n) else 0.0)
	if main.is_night():
		m += 0.01 * int(main.prog.get("glaeser", 0))  # Gluehwuermchen-Glaeser leuchten nachts fuers Geschaeft
	if laune(n) >= LAUNE_GUT:  # Update 114: gut gelaunter Begleiter
		m += LAUNE_BONUS
	return m * (main.campleben.geld_mult(peer) if main.campleben else 1.0)  # Update 114: Stammkunden, Feierabend, Nachtleben


## Update 114: Laune 0..100 (= Glück), -1 ohne Begleiter
func laune(name: String) -> float:
	var e := entry(name)
	return -1.0 if e.is_empty() else float(e.get("g", 0.0))


func laune_wort(g: float) -> String:
	return "froh" if g >= LAUNE_GUT else ("zufrieden" if g >= 25.0 else "traurig")


func speed_mult(name: String) -> float:
	return 1.0 + 0.02 * _power(name, "kapi")


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_begl(art: String, nm: String) -> void:
	if not multiplayer.is_server() or not ARTEN.has(art):
		return
	var s: int = main._sender()
	var who: String = main._pname(s)
	var b: Dictionary = main.prog.get("begl", {})
	var old: Dictionary = b.get(who, {})
	nm = nm.strip_edges().left(14)
	if nm == "":
		nm = ARTEN[art].name
	var same: bool = str(old.get("a", "")) == art
	var ue: Dictionary = old.get("ue", {}) if same else {}  # was der Waschbär schon gelernt hat
	b[who] = {"ue": ue, "a": art, "g": float(old.get("g", 80.0)) if same else 80.0, "f": int(old.get("f", 0)) if same else 0, "n": nm}
	main.prog["begl"] = b
	main.sync_prog.rpc(main.prog)
	if not same:
		main._send_team(0, "%s hat jetzt einen Begleiter: %s die %s!" % [who, nm, ARTEN[art].name] if not art in ["kapi", "waschbaer", "affe"] else "%s hat jetzt einen Begleiter: %s das Äffchen!" % [who, nm] if art == "affe" else "%s hat jetzt einen Begleiter: %s den Waschbären!" % [who, nm] if art == "waschbaer" else "%s hat jetzt einen Begleiter: %s das Kapi!" % [who, nm])


@rpc("any_peer", "call_local", "reliable")
func req_futter(item: String) -> void:
	if not multiplayer.is_server() or not item in ["banane", "kokos", "melone"]:
		return
	var s: int = main._sender()
	var who: String = main._pname(s)
	var b: Dictionary = main.prog.get("begl", {})
	if not b.has(who):
		return
	var inv: Dictionary = main.inv.get(s, {})
	if int(inv.get(item, 0)) <= 0:
		main._tell(s, "Du hast keine %s dabei." % item.capitalize())
		return
	inv[item] = int(inv[item]) - 1
	main._send_inv(s)
	var e: Dictionary = b[who]
	var lieb: bool = ARTEN[str(e.a)].futter == item
	var st0 := stufe(e)
	e["g"] = minf(100.0, float(e.get("g", 0.0)) + (40.0 if lieb else 25.0))
	e["f"] = int(e.get("f", 0)) + (2 if lieb else 1)
	main.sync_prog.rpc(main.prog)
	happy_fx.rpc(s, "Lieblingsessen!" if lieb else "Mampf!")
	if stufe(e) > st0:
		main._send_team(0, "%s und %s sind jetzt Freunde Stufe %d!" % [who, str(e.n), stufe(e)])


@rpc("any_peer", "call_local", "reliable")
func req_pet() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var who: String = main._pname(s)
	var b: Dictionary = main.prog.get("begl", {})
	if not b.has(who):
		return
	_tier(s, "begleiter")
	var now := Time.get_ticks_msec()
	if now - int(pet_last.get(s, -PET_CD)) < PET_CD:
		happy_fx.rpc(s, "")
		return
	pet_last[s] = now
	b[who]["g"] = minf(100.0, float(b[who].get("g", 0.0)) + 30.0)
	if main.funktionen.heute_frei(s, "kraulen", 1):  # Runde 215: Streicheln allein reicht für die Freundschaft, einmal am Camp-Tag
		main.funktionen.heute_plus(s, "kraulen")
		b[who]["f"] = int(b[who].get("f", 0)) + 2
	main.sync_prog.rpc(main.prog)
	happy_fx.rpc(s, "+Glück")


func _nah_am_tier(p: Vector3, id: String) -> bool:
	var orte := []
	match id:
		"katze":
			orte = main.cats.filter(func(c): return is_instance_valid(c.home) and c.home.is_inside_tree()).map(func(c): return c.home.global_position)  # jeder Rechner lässt seine Katzen selbst laufen, höchstens 11 m vom Korb
		"frosch":
			orte = frogs.map(func(q): return q.home)
		"eule":
			orte = [EULE_POS]
		"ameisen":
			orte = [(ANT_A + ANT_B) * 0.5]
		"pfau":
			orte = [HAUS_POS]
	return orte.any(func(o: Vector3) -> bool: return main._flat(p).distance_to(main._flat(o)) < 8.0 + main.netzwelt.SPIEL)


@rpc("any_peer", "call_local", "reliable")
func req_tier(id: String) -> void:
	if not multiplayer.is_server() or not TIERFREUND.has(id):
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_wo(s, _nah_am_tier.bind(id)):
		return
	if id == "pfau":
		if not main.buffs.has(s):
			main.buffs[s] = {}
		main.buffs[s]["pfau"] = Time.get_ticks_msec() / 1000.0 + 120.0
		main._send_inv(s)
		pfau_fx.rpc()
	_tier(s, id)


func _tier(s: int, id: String) -> void:
	var who: String = main._pname(s)
	var tf: Dictionary = main.prog.get("tierf", {})
	var l: Array = tf.get(who, [])
	if id in l:
		return
	l.append(id)
	tf[who] = l
	main.prog["tierf"] = tf
	main.sync_prog.rpc(main.prog)
	if l.size() >= TIERFREUND.size():
		main._send_team(0, "%s ist jetzt TIERFREUND! Alle Tiere kennen dich (+3 %% Geld für immer)." % who)
		main.notify.rpc_id(s, "TIERFREUND! +3 % Geld")
	else:
		main._tell(s, "Tierfreund: %d von %d Tieren begrüßt." % [l.size(), TIERFREUND.size()])


@rpc("any_peer", "call_local", "reliable")
func req_glas(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= SCHWARM.size():
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, SCHWARM[k], 3.0):
		return
	var n := int(main.prog.get("glaeser", 0))
	if not main.is_night():
		main._tell(s, "Glühwürmchen kommen erst nachts raus.")
		return
	if n >= GLAS_MAX:
		main._tell(s, "Alle %d Gläser am Lagerfeuer leuchten schon!" % GLAS_MAX)
		return
	var now := Time.get_ticks_msec()
	if now - int(swarm_used.get(k, -600000)) < 300000:
		main._tell(s, "Dieser Schwarm ist noch scheu. Probier einen anderen!")
		return
	swarm_used[k] = now
	main.prog["glaeser"] = n + 1
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat Glühwürmchen gefangen! Glas %d von %d leuchtet am Lagerfeuer (nachts +1 %% Geld je Glas)." % [main._pname(s), n + 1, GLAS_MAX])


func _host_tick(delta: float) -> void:
	decay_acc += delta
	if decay_acc < 60.0:
		return
	decay_acc = 0.0
	var b: Dictionary = main.prog.get("begl", {})
	if b.is_empty():
		return
	for k in b:
		b[k]["g"] = maxf(minf(40.0, float(b[k].get("g", 0.0))), float(b[k].get("g", 0.0)) - 1.0)  # Runde 215: von allein wird keiner mehr traurig, füttern ist keine Pflicht
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Effekte

@rpc("authority", "call_local", "reliable")
func happy_fx(peer: int, txt: String) -> void:
	if headless:
		return
	var p: Node3D = main._player(peer)
	if p == null:
		return
	var c: Dictionary = comps.get(p.player_name, {})
	var at: Vector3 = c.node.global_position if not c.is_empty() and is_instance_valid(c.node) else p.global_position
	main.chips(at + Vector3(0, 0.8, 0), Color(1, 0.45, 0.6), 12)
	main.float_text(at + Vector3(0, 1.3, 0), "<3 " + txt if txt != "" else "<3", Color(1, 0.5, 0.65), 52)
	main.play_sfx("herz", at, -4.0)
	if not c.is_empty():
		c.t = 1.2  # huepft


@rpc("authority", "call_local", "reliable")
func pfau_fx() -> void:
	if headless or pfau == null:
		return
	pfau_t = 6.0
	pfau_wait = 6.5
	main.play_sfx("funkeln", pfau.global_position, -4.0, 0.9)
	main.chips(pfau.global_position + Vector3(0, 1.5, 0), Color(0.3, 0.7, 1.0), 16)
	if main.local_player and main._flat(main.local_player.global_position).distance_to(main._flat(pfau.global_position)) < 4.0:
		main.notify_local("Der Pfau schlägt ein Rad! Pfauenglück: +5 % Schaden für 2 Minuten.")


# ---------------------------------------------------------------- Welt-Tiere bauen

func _build_eule() -> void:
	var post := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.12
	cm.height = 2.0
	post.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.3, 0.17)
	post.material_override = m
	post.position = EULE_POS + Vector3(0, 1.0, 0)
	add_child(post)
	eule_cam = MeshInstance3D.new()
	eule_cam.mesh = main.glb_mesh(GLB, "Eule")
	eule_cam.position = EULE_POS + Vector3(0, 2.0, 0)
	eule_cam.rotation.y = _face_camp(EULE_POS)
	add_child(eule_cam)


func _build_pfau() -> void:
	pfau = Node3D.new()
	pfau.position = HAUS_POS + Vector3(-3, 0, 3)
	add_child(pfau)
	var b := MeshInstance3D.new()
	b.mesh = main.glb_mesh(GLB, "Pfau")
	pfau_beine = Figuren.mit_beinen(b, "Pfau")
	pfau.add_child(b)
	pfau_rad = MeshInstance3D.new()
	pfau_rad.mesh = main.glb_mesh(GLB, "PfauRad")
	pfau_rad.position = Vector3(0, 0.6, 0.3)
	pfau_rad.scale = Vector3.ONE * 0.05
	pfau.add_child(pfau_rad)
	pfau_goal = pfau.position
	main.laufregel.dazu(pfau, 1.4)


func _build_frogs() -> void:
	var tp: Vector3 = main.station_pos.teich
	for k in FROG_N:
		var a := k * TAU / FROG_N + 0.4
		var n := MeshInstance3D.new()
		n.mesh = main.glb_mesh(GLB, "Frosch")
		n.scale = Vector3.ONE * 1.6
		var home: Vector3 = tp + Vector3(cos(a) * 4.6, 0.05, sin(a) * 3.6)
		n.position = home
		n.rotation.y = atan2(cos(a), sin(a))  # schaut zum Wasser
		add_child(n)
		frogs.append({"node": n, "home": home, "hop": randf() * 3.0, "a": a})


func _build_ants() -> void:
	ants = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = main.glb_mesh(GLB, "Ameise")
	mm.instance_count = 14  # mit Abstand, sonst sieht man nur einen schwarzen Streifen
	ants.multimesh = mm
	add_child(ants)
	# Blatt-Haufen am Ende der Strasse
	var pile := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 0.5
	sm.radial_segments = 8
	sm.rings = 3
	pile.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.6, 0.2)
	pile.material_override = m
	pile.position = ANT_B + Vector3(0, 0.05, 0)
	pile.scale = Vector3(1.4, 0.6, 1.2)
	add_child(pile)


func _build_swarms() -> void:
	for p in SCHWARM:
		var s := CPUParticles3D.new()
		s.amount = 24
		s.lifetime = 3.0
		s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		s.emission_sphere_radius = 2.2
		s.gravity = Vector3.ZERO
		s.initial_velocity_min = 0.1
		s.initial_velocity_max = 0.4
		s.direction = Vector3(0, 1, 0)
		s.spread = 180.0
		var qm := QuadMesh.new()
		qm.size = Vector2(0.09, 0.09)
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mt.albedo_color = Color(0.85, 1.0, 0.4)
		mt.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA   # vor den Augen verschwinden sie
		mt.distance_fade_min_distance = 0.8
		mt.distance_fade_max_distance = 1.6
		mt.emission_enabled = true
		mt.emission = Color(0.8, 1.0, 0.3)
		mt.emission_energy_multiplier = 4.0
		qm.material = mt
		s.mesh = qm
		s.position = p + Vector3(0, 1.4, 0)
		s.emitting = false
		add_child(s)
		swarms.append(s)


func _refresh_jars() -> void:
	var n := clampi(int(main.prog.get("glaeser", 0)), 0, GLAS_MAX)
	if n == shown_glas:
		return
	shown_glas = n
	while jars.size() < n:
		var k := jars.size()
		var a := k * TAU / GLAS_MAX + 0.13
		var j := MeshInstance3D.new()
		j.mesh = main.glb_mesh(GLB, "GlasPfahl")
		j.position = main.CENTER + Vector3(cos(a) * GLAS_R, 0, sin(a) * GLAS_R)
		j.rotation.y = -a  # Glas haengt nach aussen
		j.scale = Vector3.ONE * 1.5
		add_child(j)
		var l := OmniLight3D.new()
		l.position = Vector3(0.38, 1.2, 0)
		l.light_color = Color(0.8, 1.0, 0.4)
		l.omni_range = 5.5
		l.light_energy = 1.8
		l.distance_fade_enabled = true
		l.distance_fade_begin = 40.0
		j.add_child(l)
		jars.append(j)
		jar_lights.append(l)


# ---------------------------------------------------------------- Begleiter folgen

func _comp_node(art: String) -> Dictionary:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	match art:
		"katze":
			mi.mesh = main.glb_mesh("res://models/camp2.glb", "Katze")
		"waschbaer", "affe":
			mi.free()
		"kapi":
			mi.free()
		_:
			mi.mesh = main.glb_mesh(GLB, "Eule")
	var vis: Node3D = main.funktionen.waschbaer.bauen_figur(root) if art == "waschbaer" else main.funktionen.tierlehre.bauen_figur(root) if art == "affe" else TIERFIGUR.neu(main, "kapi", root) if art == "kapi" else mi  # Update 163: mit Beinen, die laufen
	var beine := []
	if art == "kapi":
		vis.scale = Vector3.ONE * 0.45
	elif art == "katze":
		beine = Figuren.mit_beinen(mi, "Katze")
	if vis == mi:
		root.add_child(mi)
	var glow := MeshInstance3D.new()  # kleines Leucht-Halsband / Laternchen
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	glow.mesh = sm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1.0, 0.85, 0.45)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.75, 0.3)
	gm.emission_energy_multiplier = 3.0
	glow.material_override = gm
	glow.position = Vector3(0, 0.75 if art == "eule" else (0.45 if art == "kapi" else 0.35), -0.15)
	root.add_child(glow)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 0.9, 0)
	l.light_color = Color(1.0, 0.8, 0.45)
	l.omni_range = 7.0 if art == "eule" else 5.5
	l.light_energy = 1.3
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	root.add_child(l)
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 40
	lbl.pixel_size = 0.005
	lbl.outline_size = 6
	lbl.position = Vector3(0, 1.1 if art == "eule" else 0.9, 0)
	lbl.modulate = Color(1, 0.9, 0.7)
	lbl.modulate.a = 0.0
	lbl.add_to_group("wname")  # Update 87: Tiernamen nur beim Hinschauen
	root.add_child(lbl)
	add_child(root)
	main.laufregel.dazu(root, 1.1)
	return {"art": art, "node": root, "mesh": vis, "glow": glow, "light": l, "lbl": lbl, "t": 0.0, "vel": Vector3.ZERO, "beine": beine, "phase": 0.0}


func _comp_tick(delta: float) -> void:
	var b: Dictionary = main.prog.get("begl", {})
	var seen := {}
	var night: bool = main.is_night()
	var tsec := Time.get_ticks_msec() * 0.001
	for p in main.players_node.get_children():
		var nm: String = p.player_name
		var e: Dictionary = b.get(nm, {})
		if e.is_empty():
			continue
		seen[nm] = true
		var c: Dictionary = comps.get(nm, {})
		if c.is_empty() or c.art != str(e.a):
			if not c.is_empty():
				c.node.queue_free()
			c = _comp_node(str(e.a))
			c.node.global_position = p.global_position
			comps[nm] = c
		if str(e.a) == "waschbaer":
			main.funktionen.waschbaer.tick(c, p, e, delta)
			continue
		var yaw: float = p.yaw if "yaw" in p else 0.0
		var g := float(e.get("g", 0.0))
		var froh: bool = g >= LAUNE_GUT
		var traurig: bool = g < 25.0
		var side := Basis(Vector3.UP, yaw) * (Vector3(-1.4, 0, 1.8) if traurig else Vector3(-1.5, 0, 0.2))  # links neben dir; traurig trottet hinterher
		var goal: Vector3 = p.global_position + side
		var n: Node3D = c.node
		var art: String = c.art
		var tour_ziel: Vector3 = main.funktionen.tierlehre.ziel(nm, c, delta)  # Update 170: übt gerade etwas Eigenes
		if tour_ziel != Vector3.INF:
			goal = tour_ziel
		var flat_d: float = main._flat(goal).distance_to(main._flat(n.global_position))
		var np := n.global_position.lerp(goal, minf(1.0, delta * ((1.4 if traurig else 3.0) if flat_d < 12.0 else 20.0)))
		if flat_d < 12.0 and flat_d > 0.3:   # sonst holt er gerade weit auf
			np = main.lplan.geh(c, n.global_position, Vector3(goal.x, n.global_position.y, goal.z), main._flat(np).distance_to(main._flat(n.global_position)), delta, true)
		var moved: float = main._flat(np).distance_to(main._flat(n.global_position))
		var gy: float = p.global_position.y
		c.t = maxf(0.0, float(c.t) - delta)
		if froh and float(c.t) <= 0.0 and moved < 0.01 and fmod(tsec + float(nm.length()), 7.0) < delta:
			c.t = 0.35  # Update 114: gute Laune: ab und zu ein kleiner Freudenhüpfer (lautlos)
		var hop: float = absf(sin(float(c.t) * 9.0)) * 0.35
		# Update 114: Laune sichtbar an der Haltung: froh = aufrecht, wedelt; traurig = Kopf hängt, geduckt, langsam
		var mx := 0.0
		var my := 0.0
		var sy := 1.0
		if froh:
			my = sin(tsec * (9.0 if art == "katze" else 5.0)) * 0.14
		elif traurig:
			mx = -0.22 if art != "eule" else -0.15  # minus senkt die Nase
			sy = 0.88
		c.mesh.rotation.x = lerpf(c.mesh.rotation.x, mx, minf(1.0, delta * 3.0))
		c.mesh.rotation.y = lerpf(c.mesh.rotation.y, my, minf(1.0, delta * 6.0))
		var basis_s: float = {"kapi": 0.45, "affe": 0.55}.get(art, 1.0)
		c.mesh.scale = c.mesh.scale.lerp(Vector3(basis_s, basis_s * sy, basis_s), minf(1.0, delta * 3.0))
		if art == "eule":
			np.y = gy + hop + (absf(sin(tsec * 10.0)) * 0.12 if moved > 0.01 else 0.0)  # Runde 217: sie hüpft nebenher, nichts schwebt über dem Spieler
			c.mesh.rotation.z = sin(tsec * (6.0 if traurig else 14.0)) * 0.08 if moved > 0.01 or froh else 0.0
		else:
			np.y = gy + hop + (absf(sin(tsec * 12.0)) * 0.05 if moved > 0.01 else 0.0)
		if moved > 0.005:
			var dir: Vector3 = np - n.global_position
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 8.0))
		n.global_position = np
		var tempo := moved / maxf(delta, 0.001)
		if art == "kapi":
			c.mesh.bewegen(delta, tempo)
		c.phase += delta * clampf(tempo * 12.0, 0.0, 22.0)
		Figuren.schritt(c.beine, c.phase, clampf(tempo * 0.6, 0.0, 0.75))
		if art == "affe":
			main.funktionen.tierlehre.affe_tick(c, moved)
		c.light.visible = night
		c.glow.visible = night
		c.lbl.text = "%s  (%s)" % [str(e.get("n", "")), laune_wort(g)]
	for nm in comps.keys():
		if not seen.has(nm):
			comps[nm].node.queue_free()
			comps.erase(nm)


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server() and not main.prog.is_empty():
		_host_tick(delta)
	if headless or not main.in_game:
		return
	var tsec := Time.get_ticks_msec() * 0.001
	_comp_tick(delta)
	_refresh_jars()
	var night: bool = main.is_night()
	for l in jar_lights:
		l.visible = night
	for s in swarms:
		s.emitting = night
	_pfau_tick(delta)
	var chor: bool = main.funktionen != null and main.funktionen.campmusik.chor()  # Update 159: abends quaken sie im Takt
	for f in frogs:
		if chor:
			break
		f.hop -= delta
		if f.hop < 0.0:
			f.hop = randf_range(2.5, 7.0)
			_frog_hop(f, false)
	# Ameisen laufen hin (mit Blatt) und zurueck
	var mm: MultiMesh = ants.multimesh
	var ab: Vector3 = ANT_B - ANT_A
	var yaw := atan2(-ab.x, -ab.z)
	for i in mm.instance_count:
		var u := fmod(tsec * 0.06 + float(i) / mm.instance_count, 1.0)
		var back := i % 2 == 1
		var pos: Vector3 = ANT_A.lerp(ANT_B, 1.0 - u if back else u)
		var perp := Vector3(-ab.z, 0, ab.x).normalized() * (0.12 if back else -0.12) * (1.0 + 0.3 * sin(i * 1.7 + tsec))
		var t := Transform3D(Basis(Vector3.UP, yaw + (PI if back else 0.0)).scaled(Vector3.ONE * 3.0), pos + perp + Vector3(0, 0.02, 0))
		mm.set_instance_transform(i, t)
	if eule_cam:
		var blick: Array = EULE_BLICKE[int(tsec / 2.3) % EULE_BLICKE.size()]  # Eulen drehen ruckartig und schauen dann lange
		eule_cam.rotation.y = lerp_angle(eule_cam.rotation.y, _face_camp(EULE_POS) + blick[0], minf(1.0, delta * 12.0))
		eule_cam.rotation.z = lerpf(eule_cam.rotation.z, blick[1], minf(1.0, delta * 8.0))


func _pfau_tick(delta: float) -> void:
	if pfau == null:
		return
	pfau_t = maxf(0.0, pfau_t - delta)
	var open := pfau_t > 0.0
	pfau_rad.scale = pfau_rad.scale.lerp(Vector3.ONE * (1.0 if open else 0.05), minf(1.0, delta * 6.0))
	pfau_rad.rotation.x = lerpf(pfau_rad.rotation.x, 0.25 if open else 1.2, minf(1.0, delta * 6.0))
	Figuren.schritt(pfau_beine, 0.0, 0.0)
	pfau.rotation.z = 0.0
	pfau_wait -= delta
	if pfau_wait > 0.0:
		return
	var d: Vector3 = pfau_goal - pfau.position
	d.y = 0.0
	if d.length() < 0.3:
		pfau_wait = randf_range(2.0, 6.0)
		var a := randf() * TAU
		var neu := HAUS_POS + Vector3(cos(a), 0, sin(a)) * randf_range(3.5, 7.5)
		if pfau_frei(pfau.position, neu):
			pfau_goal = neu
		else:
			pfau_wait = 0.2  # da steht etwas, gleich woanders hin
		return
	var vor := Vector3(pfau.position.x, 0, pfau.position.z)
	pfau.position = main.lplan.geh(pfau_weg, vor, pfau_goal, delta * 0.9, delta)
	if pfau_weg.fest:
		pfau_goal = pfau.position   # dreht um
	if pfau.position != vor:
		d = pfau.position - vor
	pfau.rotation.y = lerp_angle(pfau.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 5.0))
	var g := Time.get_ticks_msec() * 0.0075
	Figuren.schritt(pfau_beine, g, 0.55)
	pfau.rotation.z = sin(g) * 0.06
	pfau.position.y = absf(sin(g)) * 0.04


## Der Pfau geht nur, wo auf dem ganzen Weg kein Haus steht
func pfau_frei(von: Vector3, nach: Vector3) -> bool:
	var hier: String = main.lplan.flaeche(von, "", 0.5)  # steht er schon in einer Fläche, darf er sie verlassen
	for i in range(1, 11):
		if not main.lplan.flaeche(von.lerp(nach, i / 10.0), "", 0.5) in ["", hier if i < 5 else ""]:
			return false
	return true


func _frog_hop(f: Dictionary, big: bool) -> void:
	var n: Node3D = f.node
	var tw := n.create_tween()
	var h := 1.0 if big else 0.35
	tw.tween_property(n, "position:y", f.home.y + h, 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position:y", f.home.y, 0.22).set_ease(Tween.EASE_IN)
	if big:
		main.play_sfx("quak", n.global_position, 0.0, randf_range(0.9, 1.15))
	elif randf() < 0.12:
		main.play_sfx("quak", n.global_position, -10.0, randf_range(0.95, 1.2))


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	var pp := Vector2(pos.x, pos.z)
	var me: String = main.local_player.player_name if main.local_player else ""
	var c: Dictionary = comps.get(me, {})
	if not c.is_empty() and pp.distance_to(Vector2(c.node.global_position.x, c.node.global_position.z)) < 2.2:
		# nur wenn du das Tier ansiehst, sonst klaut es dauernd die [E]-Taste
		var lp = main.local_player
		var fw := Vector2(-sin(lp.yaw), -cos(lp.yaw))
		var zu := (Vector2(c.node.global_position.x, c.node.global_position.z) - pp).normalized()
		if fw.dot(zu) > 0.8 and lp.pitch < -0.45:
			return ["tier", "streicheln"]
	if pp.distance_to(Vector2(HAUS_POS.x, HAUS_POS.z)) < 3.2:
		return ["tier", "haus"]
	if pfau and pp.distance_to(Vector2(pfau.position.x, pfau.position.z)) < 2.3:
		return ["tier", "pfau"]
	if pp.distance_to(Vector2(EULE_POS.x, EULE_POS.z)) < 1.8:
		return ["tier", "eule"]
	for i in frogs.size():
		var fp: Vector3 = frogs[i].home
		if pp.distance_to(Vector2(fp.x, fp.z)) < 1.4:
			return ["tier", "frosch", i]
	var mid := (ANT_A + ANT_B) * 0.5
	if pp.distance_to(Vector2(mid.x, mid.z)) < 2.0:
		return ["tier", "ameisen"]
	if main.is_night():
		for k in SCHWARM.size():
			if pp.distance_to(Vector2(SCHWARM[k].x, SCHWARM[k].z)) < 3.0:
				return ["tier", "glas", k]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"streicheln":
			return "[E] %s streicheln" % str(entry(main.local_player.player_name).get("n", "Begleiter"))
		"haus":
			return "[E] Tierhaus: Begleiter aussuchen und pflegen"
		"pfau":
			return "[E] Dem Pfau ein Kompliment machen"
		"eule":
			return "[E] Eule grüßen"
		"frosch":
			return "[E] Frosch kitzeln"
		"ameisen":
			return "[E] Ameisenstraße anschauen"
		"glas":
			return "[E] Glühwürmchen ins Glas locken (%d/%d)" % [int(main.prog.get("glaeser", 0)), GLAS_MAX]
	return ""


func use(t: Array) -> void:
	match str(t[1]):
		"streicheln":
			req_pet.rpc_id(1)
		"haus":
			main.open_overlay("tierhaus")
		"pfau":
			req_tier.rpc_id(1, "pfau")
		"eule":
			main.play_sfx("huhu", EULE_POS + Vector3(0, 2, 0), 0.0)
			main.float_text(EULE_POS + Vector3(0, 3, 0), "Huhuu!", Color(0.9, 0.8, 0.6), 56)
			req_tier.rpc_id(1, "eule")
		"frosch":
			var f: Dictionary = frogs[int(t[2])]
			_frog_hop(f, true)
			main.float_text(f.node.global_position + Vector3(0, 1.0, 0), "Quak!", Color(0.5, 1, 0.4), 52)
			req_tier.rpc_id(1, "frosch")
		"ameisen":
			main.float_text((ANT_A + ANT_B) * 0.5 + Vector3(0, 1.0, 0), "Die Ameisen winken mit ihren Blättern!", Color(0.7, 1, 0.5), 40)
			req_tier.rpc_id(1, "ameisen")
		"glas":
			req_glas.rpc_id(1, int(t[2]))


## Camp-Katzen werden schon in main gestreichelt, das zaehlt fuer den Tierfreund
func on_cat_pet() -> void:
	req_tier.rpc_id(1, "katze")


# ---------------------------------------------------------------- Fenster

func fill() -> void:
	var gs: Node = main.guistil
	main.overlay_title.text = "TIERHAUS"
	var body: VBoxContainer = main.overlay_body
	var me: String = main.local_player.player_name if main.local_player else ""
	var e := entry(me)
	var teile: Array = gs.zwei_spalten(body, 470.0) if not e.is_empty() else [body, body]
	var rechts: Node = teile[1]
	var eng: bool = rechts != body  # Handy: das eigene Tier links, die anderen gleich daneben
	if not e.is_empty():
		var art: String = str(e.a)
		var st := stufe(e)
		var g := float(e.get("g", 0.0))
		var c: PanelContainer = gs.kachel(teile[0], "tierhaus" if main.icon_tex("tierhaus") else "st_tierhaus", Color(0.95, 0.75, 0.5), "%s  (%s)" % [str(e.n), ARTEN[art].name], "Hilft dir: [b]%s[/b]" % _effect_text(art, me), [], "card_max")
		var v: VBoxContainer = gs.spalte(c)
		gs.balken(v, g, 100.0, "Laune: %s" % laune_wort(g), Color(0.9, 0.4, 0.3) if g < 25.0 else Color(0.45, 0.72, 0.25))
		if st < 5:
			gs.balken(v, int(e.get("f", 0)) - (STUFE_F[st - 1] if st > 0 else 0), STUFE_F[st] - (STUFE_F[st - 1] if st > 0 else 0), "Freundschaft: Stufe %d / 5" % st, Color(0.95, 0.68, 0.22))
		else:
			gs._label(v, "Beste Freunde! Stufe 5 / 5", 18, main.guistil.GRUEN, true)
		gs.absatz(v, "Traurig: hilft nur halb so gut." if g < 25.0 else ("Glücklich: dazu +2 % Geld!" if g >= LAUNE_GUT else "Ab 60 Laune gibt es +2 % Geld dazu."))
		var r: HBoxContainer = main._row(v)
		for it in ["banane", "kokos", "melone"]:
			var have := int(main.my_inv.get(it, 0))
			var b: Button = gs.knopf(r, str(have) if eng else "%s (%d)" % [main.ITEMS[it].name, have], have > 0, func(): req_futter.rpc_id(1, it))
			b.icon = main.icon_tex("item_" + it)
			b.add_theme_constant_override("icon_max_width", 44 if eng else 30)
			b.tooltip_text = main.ITEMS[it].name
			b.custom_minimum_size.x = 100 if eng else 130
			b.theme_type_variation = "AnKnopf" if ARTEN[art].futter == it else ""
		gs.absatz(v, "Am liebsten: %s. Das zählt doppelt." % main.ITEMS[ARTEN[art].futter].name, 16)
	gs.leiste(rechts, "Such dir einen Begleiter aus" if e.is_empty() else ("Anderer Begleiter" if eng else "Anderer Begleiter: die Freundschaft fängt neu an"))
	if eng:
		gs.hinweis(rechts, "Die Freundschaft fängt dann neu an.")
	var nm_edit := LineEdit.new()
	nm_edit.placeholder_text = "Wie soll er heißen?"
	nm_edit.max_length = 14
	nm_edit.text = str(e.get("n", ""))
	nm_edit.custom_minimum_size = Vector2(300, 46)
	rechts.add_child(nm_edit)
	var row: GridContainer = gs.raster(rechts, 2 if eng else 3)
	for a in ARTEN:
		var art: String = a
		var mine: bool = str(e.get("a", "")) == art
		var c2: PanelContainer = gs.kachel(row, "", main.guistil.GOLD, ARTEN[art].name, "%s\nMag am liebsten: [b]%s[/b]" % [ARTEN[art].info, main.ITEMS[ARTEN[art].futter].name if main.ITEMS.has(ARTEN[art].futter) else ARTEN[art].futter.capitalize()], [["Umbenennen" if mine else "Nehmen", true, func():
			req_begl.rpc_id(1, art, nm_edit.text)]], "card_max" if mine else "card")
		c2.custom_minimum_size.x = 240 if eng else 250
	var tf: Array = main.prog.get("tierf", {}).get(me, [])
	gs.leiste(body, "Tierfreund  %d / %d  ·  alles geschafft: +3 %% Geld für immer" % [tf.size(), TIERFREUND.size()])
	var liste := GridContainer.new()
	liste.columns = 3
	liste.add_theme_constant_override("h_separation", 24)
	gs.blatt(body).add_child(liste)
	for k in TIERFREUND:
		gs._label(liste, ("✓ " if k in tf else "○ ") + TIERFREUND[k], 17, main.guistil.GRUEN if k in tf else main.guistil.INK)
	var gl: PanelContainer = gs.kachel(body, "item_glaterne", Color(0.8, 1.0, 0.5), "Glühwürmchen im Glas", "Fang sie nachts rund ums Camp. Jedes Glas: nachts +1 % Geld.", [])
	gs.balken(gs.spalte(gl), int(main.prog.get("glaeser", 0)), GLAS_MAX, "%d / %d" % [int(main.prog.get("glaeser", 0)), GLAS_MAX])


func _effect_text(art: String, name: String) -> String:
	return _effect_zahl(art, name) + ("" if art == "waschbaer" else "\n" + main.funktionen.tierlehre.effekt(name))


func _effect_zahl(art: String, name: String) -> String:
	var p := _power(name, art)
	match art:
		"waschbaer":
			return "\n" + main.funktionen.waschbaer.effekt(name)
		"katze":
			return "+%d %% Geld" % int(round(2.0 * p))
		"kapi":
			return "+%d %% Tempo" % int(round(2.0 * p))
		"affe":
			return ""
	return "+%d %% Schaden nachts" % int(round(3.0 * p))
