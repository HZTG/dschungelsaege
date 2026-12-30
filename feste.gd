extends Node
## Update 68: Feste & Spiele. Wandernder Haendler Mo, Feiertage nach echtem Kalender (Advent, Weihnachten,
## Silvester, Halloween, Spiel-Geburtstag am 18.12.), Affen-Party, Feuerwerks-Show, Axtwerfen, Holz schnitzen, Holz-Boerse.

var main: Node
var headless := false

const GLB := "res://models/feste.glb"  # art/feste.py
const FEST := Vector3(65, 0, 335)  # Festplatz suedoestlich vom Camp (hinter dem Rundweg)
const WURF_N := 5
const WURF_PREISE := 3
const RINGE := [[0.08, 50], [0.2, 30], [0.34, 20], [0.48, 10], [0.62, 5]]
const FIGUREN := ["Ente", "Affe", "Bär", "Pilz"]
const FIG_BILD := ["item_ente", "affe", "fig_baer", "item_pilz"]  # der Bär: art/schnitzbaer.py
const FIG_MAX := 12
const ANGEBOTE := [["juwel", 1, 45.0], ["goldfisch", 3, 12.0], ["trank_kraft", 1, 8.0], ["trank_glueck", 1, 8.0], ["feuerwerk", 3, 3.0],
	["bernstein", 2, 14.0], ["gold", 1, 30.0], ["kristall", 2, 16.0], ["show", 1, 20.0]]
const H_DAUER := 240.0

var ziel: Node3D
var marker: MeshInstance3D
var wurf_aktiv := false
var wurf_n := 0
var wurf_score := 0
var wurf_t := 0.0
var wurf_axes: Array = []
var haendler_n: Node3D
var hd_key := ""
var fest_nodes: Array = []
var fest_key := "-"
var tafel: Label3D
var regal: Node3D
var regal_key := ""
var party_affen: Array = []
var silv_t := 0.0
var h_acc := 420.0  # Host
var bell_acc := 300.0
var gebaut := false
# Schnitzen (lokal im Fenster)
var sch_fig := -1
var sch_cut := 0
var sch_hits := 0
var sch_t := 0.0
var sch_bar: ColorRect
var sch_zone := Vector2(0.4, 0.6)


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func ziel_pos() -> Vector3:
	return FEST + Vector3(0, 0, -7)


func wurf_pos() -> Vector3:
	return FEST + Vector3(0, 0, 3)


func bank_pos() -> Vector3:
	return FEST + Vector3(7, 0, 1)


func tafel_pos() -> Vector3:
	return FEST + Vector3(-8, 0, -4)


func feier_pos() -> Vector3:
	return FEST + Vector3(0, 0, 10)


func clear_spots() -> Array:
	return [[FEST + Vector3(0, 0, 1), 16.0]]


# ---------------------------------------------------------------- Feiertage (echter Kalender)

## Runde 215: erst der echte Kalender, sonst ab und zu ein Fest als Spieltag (Halloween, Laternenfest, Sommerfest: dorffest.gd)
func feiertag() -> String:
	var e := echter_feiertag()
	return e if e != "" or main.draussen == null else spielfest(main.draussen.klima.tage())


func echter_feiertag() -> String:
	if main.has_meta("fest_test"):
		return str(main.get_meta("fest_test"))
	var d := Time.get_date_dict_from_system()
	return am_tag(d.month, d.day)


## Zwei Camp-Jahre (24 Tage) sind eine Runde, jedes Fest liegt in seiner Jahreszeit (campjahr.gd). Jeder Rechner rechnet dasselbe aus
static func spielfest(tage: int) -> String:
	return {4: "sommerfest", 8: "laternenfest", 19: "halloween"}.get(posmod(tage, 24), "")


static func am_tag(m: int, t: int) -> String:
	if m == 12 and t == 18:
		return "geburtstag"
	if m == 12 and t >= 24 and t <= 26:
		return "weihnachten"
	if m == 12 and t <= 23:
		return "advent"
	if (m == 12 and t == 31) or (m == 1 and t == 1):
		return "silvester"
	if (m == 10 and t >= 20) or (m == 11 and t <= 2):
		return "halloween"
	if m == 11 and t <= 16:
		return "laternenfest"
	if m == 7 and t >= 10 and t <= 24:
		return "sommerfest"
	return ""


func feier_name() -> String:
	return {"geburtstag": "SPIEL-GEBURTSTAG", "weihnachten": "WEIHNACHTEN", "advent": "ADVENTSZEIT", "silvester": "SILVESTER", "halloween": "HALLOWEEN", "laternenfest": "LATERNENFEST", "sommerfest": "SOMMERFEST"}.get(feiertag(), "")


func money_mult() -> float:
	var f := 1.25 if feiertag() == "geburtstag" else (1.1 if echter_feiertag() != "" else 1.0)
	if main.world_event == "affenparty":
		f *= 1.2
	var st := 0
	for e in main.prog.get("figuren", []):
		st += int(e[1])
	return f * (1.0 + 0.004 * st)  # jede Schnitz-Stern +0,4 % Geld (12 Figuren x 3 Sterne = +14 %)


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
	ziel = _part("Zielscheibe", ziel_pos(), PI, 1.3, true)  # Front zeigt zur Wurflinie (+Z)
	_part("Schnitzbank", bank_pos(), PI / 2, 1.0, true)
	_part("Boersentafel", tafel_pos(), main._yaw_to(tafel_pos(), wurf_pos()) + PI, 1.0, true)
	main._label("AXTWERFEN  [E]", wurf_pos() + Vector3(0, 2.4, 0), main, 60)
	main._label("SCHNITZBANK  [E]", bank_pos() + Vector3(0, 2.2, 0), main, 56)
	main._label("FESTPLATZ", FEST + Vector3(0, 5.5, -7), main, 90)
	var line: MeshInstance3D = main._mesh(BoxMesh.new(), wurf_pos() + Vector3(0, 0.02, -0.6), Color(0.95, 0.9, 0.8), main)
	(line.mesh as BoxMesh).size = Vector3(3.0, 0.04, 0.12)
	regal = Node3D.new()
	main.add_child(regal)
	regal.global_position = bank_pos() + Vector3(1.6, 0, 0)
	main._mesh(main._cyl(0.05, 0.05, 1.0, 6), Vector3(0, 0.5, 0), Color(0.36, 0.2, 0.11), regal)
	var brett: MeshInstance3D = main._mesh(BoxMesh.new(), Vector3(0, 1.0, 0), Color(0.58, 0.37, 0.2), regal)
	(brett.mesh as BoxMesh).size = Vector3(0.7, 0.06, 2.4)
	if headless:
		return
	tafel = Label3D.new()
	tafel.font = main.font_bold
	tafel.font_size = 64
	tafel.outline_size = 0
	tafel.modulate = Color(0.95, 0.95, 0.85)
	tafel.line_spacing = -4
	main.add_child(tafel)
	var tb := Basis(Vector3.UP, main._yaw_to(tafel_pos(), wurf_pos()))
	tafel.global_transform = Transform3D(tb.rotated(Vector3.UP, PI), tafel_pos() + Vector3(0, 2.35, 0) - tb.z * 0.13)
	marker = main._mesh(main._sphere(0.11), Vector3.ZERO, Color(1, 0.1, 0.1), main)
	(marker.material_override as StandardMaterial3D).emission_enabled = true
	(marker.material_override as StandardMaterial3D).emission = Color(1, 0.2, 0.1)
	marker.visible = false


# ---------------------------------------------------------------- Ablauf

var tafel_s := -1


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if not gebaut:
		_bau()
	if multiplayer.is_server():
		_host_tick(delta)
	if headless:
		return
	var t := Time.get_ticks_msec() / 1000.0
	_haendler_vis(t)
	_fest_vis(t, delta)
	_party_vis(t, delta)
	if wurf_aktiv:
		_wurf_tick(delta)
	if sch_bar and is_instance_valid(sch_bar) and main.overlay_kind == "schnitzen":
		sch_t += delta * (1.2 + 0.35 * sch_cut)
		sch_bar.anchor_left = 0.5 + 0.5 * sin(sch_t * 2.6) - 0.01
		sch_bar.anchor_right = sch_bar.anchor_left + 0.02
	if tafel and int(t) != tafel_s:  # einmal pro Sekunde genügt
		tafel_s = int(t)
		_tafel()
	_regal()


func _host_tick(delta: float) -> void:
	var hd: Dictionary = main.prog.get("haendler", {})
	var now: float = main.zeit()
	if not hd.is_empty() and now > float(hd.get("t", 0.0)):
		main.prog["haendler"] = {}
		main.sync_prog.rpc(main.prog)
		main._send_team(0, "Händler Mo zieht weiter. Bis zum nächsten Mal!")
	elif hd.is_empty() and main.unlocked_zone >= 2:  # Update 178: Mo und die Glocke kommen erst, wenn man etwas davon hat
		h_acc -= delta
		if h_acc <= 0.0 and main.players_node.get_child_count() > 0:
			h_acc = randf_range(720.0, 1200.0)
			_haendler_kommt()
	if main.unlocked_zone >= 3:
		bell_acc -= delta
	if bell_acc <= 0.0 and main.players_node.get_child_count() > 0:
		bell_acc = randf_range(420.0, 660.0)
		var z := randi_range(1, maxi(1, main.unlocked_zone))
		main.market[z] = minf(main.MARKT_MAX, maxf(float(main.market[z]), 1.0) * 1.6)
		main.sync_market.rpc(main.market, main.market_hist)
		boersen_glocke.rpc(str(main.ZONES[z].wood), float(main.market[z]))
	if feiertag() == "silvester" and main.is_night():
		silv_t -= delta
		if silv_t <= 0.0:
			silv_t = 25.0
			show.rpc(6)


func _haendler_kommt() -> void:
	print("VORHER ", snappedf(float(main.prog.get("spielzeit", 0.0)) / 60.0, 0.1), " mo ", 0)
	var spots := [FEST + Vector3(-4, 0, 6)]
	for k in 4:
		spots.append(main._polar(1 + k % 3, k * 1.7 + randf(), 0.5))
	var p: Vector3 = spots[randi() % spots.size()]
	var pool := range(ANGEBOTE.size())
	pool.shuffle()
	main.prog["haendler"] = {"p": [p.x, p.z], "o": pool.slice(0, 3), "t": main.zeit() + H_DAUER, "k": {}}
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "Der wandernde Händler Mo ist da! (Karte: lila Punkt) Nur 4 Minuten!")


func haendler_pos() -> Vector3:
	var hd: Dictionary = main.prog.get("haendler", {})
	if hd.is_empty():
		return Vector3.INF
	return Vector3(float(hd.p[0]), 0, float(hd.p[1]))


func preis(i: int) -> float:
	var o: Array = ANGEBOTE[i]
	if o[0] == "show":
		return main.funktionen.preis(float(o[2]))
	return main.kauf_preis(str(o[0]), int(o[1]), float(o[2]))


func _haendler_vis(t: float) -> void:
	var hp := haendler_pos()
	var key := str(hp)
	if key == hd_key:
		if haendler_n:
			haendler_n.get_child(0).rotation.y = sin(t * 0.7) * 0.4
		return
	hd_key = key
	if haendler_n:
		haendler_n.queue_free()
		haendler_n = null
	if hp == Vector3.INF:
		return
	haendler_n = Node3D.new()
	main.add_child(haendler_n)
	haendler_n.global_position = hp
	var mo := MeshInstance3D.new()
	mo.mesh = main.glb_mesh(GLB, "Haendler")
	haendler_n.add_child(mo)
	var ka := MeshInstance3D.new()
	ka.mesh = main.glb_mesh(GLB, "Karren")
	ka.position = Vector3(2.2, 0, -0.5)
	ka.rotation.y = 0.4
	haendler_n.add_child(ka)
	main._label("HÄNDLER MO  [E]", hp + Vector3(0, 2.8, 0), haendler_n, 60).global_position = hp + Vector3(0, 2.8, 0)
	main.play_sfx("klingel", hp, -2.0)


# ---------------------------------------------------------------- Feiertags-Deko

func _fest_vis(t: float, delta: float) -> void:
	var k := feiertag()
	if k != fest_key:
		fest_key = k
		for n in fest_nodes:
			if is_instance_valid(n):
				n.queue_free()
		fest_nodes.clear()
		var fp := feier_pos()
		match k:
			"advent", "weihnachten":
				fest_nodes.append(_part("Xbaum", fp, 0.0, 1.2, true))
				for i in 10:
					var l := OmniLight3D.new()
					var a := i * 2.4
					l.position = fp + Vector3(cos(a) * 1.4, 1.4 + i * 0.4, sin(a) * 1.4) * Vector3(1.0 - i * 0.06, 1, 1.0 - i * 0.06)
					l.light_color = [Color(1, 0.3, 0.3), Color(1, 0.85, 0.4), Color(0.4, 0.6, 1)][i % 3]
					l.omni_range = 2.5
					l.light_energy = 1.2
					main.add_child(l)
					fest_nodes.append(l)
				var sn := CPUParticles3D.new()  # leiser Schnee nur ueberm Festplatz
				sn.amount = 220
				sn.lifetime = 7.0
				sn.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
				sn.emission_box_extents = Vector3(16, 0.5, 16)
				sn.gravity = Vector3(0.2, -0.8, 0)
				sn.initial_velocity_max = 0.2
				var q := QuadMesh.new()
				q.size = Vector2(0.09, 0.09)
				sn.mesh = q
				var sm := StandardMaterial3D.new()
				sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
				main.nah_ausblenden(sm)
				sn.material_override = sm
				sn.position = FEST + Vector3(0, 12, 2)
				main.add_child(sn)
				fest_nodes.append(sn)
			"halloween":
				for i in 7:
					var a := i * TAU / 7.0
					var p := fp + Vector3(cos(a), 0, sin(a)) * 3.0
					fest_nodes.append(_part("Kuerbis", p, main._yaw_to(p, wurf_pos()) + PI, 1.0 + 0.15 * (i % 3), true))
					var l := OmniLight3D.new()
					l.position = p + Vector3(0, 0.5, 0)
					l.light_color = Color(1, 0.55, 0.15)
					l.omni_range = 3.0
					main.add_child(l)
					fest_nodes.append(l)
			"laternenfest", "sommerfest":
				for i in 3:
					var fk: Node = main.funktionen
					var q := fp + Vector3((i - 1) * 1.7, 0, -absf(i - 1) * 0.6)
					fest_nodes.append(fk.teil(main, "camp215", "DingMondMast" if k == "laternenfest" else "MelonenMann", q, main._yaw_to(q, wurf_pos()) + PI))
					if k == "laternenfest":
						fk.teil(fest_nodes[-1], "camp215", "DingMond", Vector3(0.1, 1.76, 0))
			"geburtstag":
				fest_nodes.append(_part("Torte", fp, 0.0, 1.3, true))
			"silvester":
				fest_nodes.append(main._label("FROHES NEUES!", fp + Vector3(0, 3.5, 0), main, 120))
		if k != "":
			fest_nodes.append(main._label(feier_name(), fp + Vector3(0, 7.0 if k in ["advent", "weihnachten"] else 3.2, 0), main, 96))
	var i := 0
	for n in fest_nodes:
		if n is OmniLight3D and is_instance_valid(n):
			n.light_energy = 0.6 + 0.9 * absf(sin(t * 1.5 + i * 1.3))
			i += 1


# ---------------------------------------------------------------- Feuerwerks-Show, Glocke, Affen-Party

@rpc("authority", "call_local", "reliable")
func show(n: int) -> void:
	if headless:
		return
	main.notify_local("FEUERWERK!")
	for i in n:
		var p: Vector3 = main.CENTER + Vector3(randf_range(-50, 50), 0, randf_range(-50, 50))
		get_tree().create_timer(0.35 * i + randf() * 0.3).timeout.connect(func(): main._firework_launch(p))


@rpc("authority", "call_local", "reliable")
func boersen_glocke(wood: String, f: float) -> void:
	print("VORHER ", snappedf(float(main.prog.get("spielzeit", 0.0)) / 60.0, 0.1), " glocke ", 0)
	main.notify_local("BÖRSEN-GLOCKE!  %s ist plötzlich x%.2f wert. Schnell verkaufen!" % [wood, f])
	main.play_sfx("klingel", tafel_pos() if gebaut else null, 2.0, 0.8)


func _party_vis(t: float, delta: float) -> void:
	var on: bool = main.world_event == "affenparty"
	if on and party_affen.is_empty():
		for i in 7:
			var a := TAU * i / 7.0
			var n := Node3D.new()
			main.add_child(n)
			n.global_position = FEST + Vector3(cos(a) * 4.5, 0, sin(a) * 4.5 + 1)
			for pn in ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:
				var mm := MeshInstance3D.new()
				mm.mesh = main.glb_mesh("res://models/affe.glb", pn)
				mm.position = main.glb_pos("res://models/affe.glb", pn)
				mm.name = pn
				n.add_child(mm)
			party_affen.append(n)
		main.leben.party(main.event_left, "", "AFFEN-PARTY auf dem Festplatz! Die Affen tanzen und alle verdienen +20 %.")
	elif not on and not party_affen.is_empty():
		for n in party_affen:
			n.queue_free()
		party_affen.clear()
	for i in party_affen.size():
		var n: Node3D = party_affen[i]
		var ph := t * 7.0 + i
		n.position.y = absf(sin(ph)) * 0.6
		n.rotation.y = t * 1.5 + i
		n.get_node("AffeArmL").rotation.z = 1.5 + sin(ph) * 0.8
		n.get_node("AffeArmR").rotation.z = -1.5 - sin(ph) * 0.8


# ---------------------------------------------------------------- Boersen-Tafel, Figuren-Regal

func _tafel() -> void:
	var lst: Array = []
	for z in range(1, mini(main.unlocked_zone, main.MAX_ZONE) + 1):
		lst.append(z)
	lst.sort_custom(func(a, b): return main.market_f(a) > main.market_f(b))
	var s := "HOLZ-BÖRSE\n"
	for z in lst.slice(0, 5):
		var h: Array = main.market_hist[z] if z < main.market_hist.size() else []
		var prev: float = float(h[h.size() - 2]) if h.size() > 1 else 1.0
		var f: float = main.market_f(z)
		s += "%s %s  x%.2f\n" % ["▲" if f >= prev else "▼", str(main.ZONES[z].wood), f]
	tafel.text = s


func _regal() -> void:
	var l: Array = main.prog.get("figuren", [])
	var key := str(l)
	if key == regal_key or regal == null:
		return
	regal_key = key
	for c in regal.get_children():
		if c.has_meta("fig"):
			c.queue_free()
	for i in l.size():
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, "Figur%d" % int(l[i][0]))
		mi.set_meta("fig", true)
		mi.position = Vector3(-0.15 + 0.3 * (i % 2), 1.03, -1.0 + 0.18 * i)
		mi.rotation.y = PI / 2
		mi.scale = Vector3.ONE * (0.9 + 0.15 * int(l[i][1]))
		regal.add_child(mi)


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	var pp := Vector2(pos.x, pos.z)
	var hp := haendler_pos()
	if hp != Vector3.INF and pp.distance_to(Vector2(hp.x, hp.z)) < 3.0:
		return ["fest", "haendler"]
	if pp.distance_to(Vector2(wurf_pos().x, wurf_pos().z)) < 2.0:
		return ["fest", "wurf"]
	if pp.distance_to(Vector2(bank_pos().x, bank_pos().z)) < 2.4:
		return ["fest", "bank"]
	if feiertag() != "" and pp.distance_to(Vector2(feier_pos().x, feier_pos().z)) < 4.0:
		return ["fest", "feier"]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"haendler":
			return "[E] Händler Mo: Was hast du heute?"
		"wurf":
			return "[E] Axtwerfen! (5 Würfe, [E] zum Werfen)" if not wurf_aktiv else "[E] WERFEN!"
		"bank":
			return "[E] Holzfigur schnitzen"
		"feier":
			return {"advent": "[E] Adventskalender: heutiges Türchen", "weihnachten": "[E] Geschenk unterm Baum", "halloween": "[E] Süßes oder Saures!",
				"geburtstag": "[E] Ein Stück Geburtstagstorte", "silvester": "[E] Rakete für alle zünden", "laternenfest": "[E] Eine warme Brezel nehmen", "sommerfest": "[E] Ein Stück Melone nehmen"}.get(feiertag(), "")
	return ""


func use(t: Array) -> void:
	match str(t[1]):
		"haendler":
			main.open_overlay("haendler")
		"wurf":
			_wurf_start()
		"bank":
			sch_fig = -1
			main.open_overlay("schnitzen")
		"feier":
			req_feier.rpc_id(1, feiertag())


@rpc("any_peer", "call_local", "reliable")
func req_feier(k: String) -> void:
	if not multiplayer.is_server() or k != feiertag() or k == "":
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, feier_pos(), 4.0):
		return
	var who: String = main._pname(s)
	var tage: Dictionary = main.prog.get("feier_tag", {})
	var day: int = main.echter_tag()
	if int(tage.get(who, -1)) == day:
		main._tell(s, "Heute hast du schon was bekommen. Ab Mitternacht (echte Uhr) wieder!")
		return
	tage[who] = day
	main.prog["feier_tag"] = tage
	var g: float = main.zone_value(main.unlocked_zone) * main.lohn_mult()
	match k:
		"advent":
			var it: String = ["kokos", "banane", "melone", "harz", "feuerwerk", "juwel"][randi() % 6]
			main._give(s, it, 2 if it != "juwel" else 1)
			main.money += 30.0 * g
			main._tell(s, "Hinter dem Türchen: %s und %s Geld!" % [main.ITEMS[it].name, main.fmt(30.0 * g)])
		"weihnachten":
			main._give(s, "juwel", 2)
			main._give(s, "gold", 1)
			main.money += 150.0 * g
			main._send_team(0, "Frohe Weihnachten, %s! Unterm Baum: 2 Juwelen, Goldene Frucht und %s Geld." % [who, main.fmt(150.0 * g)])
			show.rpc(10)
		"halloween":
			if randf() < 0.65:
				main._give(s, "banane", 5)
				main._tell(s, "SÜSSES! 5 Bananen.")
			else:
				main._tell(s, "SAURES! Buh! Ein Geist klaut dir... nichts. Glück gehabt!")
		"laternenfest":
			main._give(s, "honig", 1)
			main._tell(s, "Die Brezel war weg, aber der Honig ist noch da. Einmal Honig für dich!")
		"sommerfest":
			main._give(s, "melone", 2)
			main._tell(s, "Zwei Melonen. Der Melonenmann schaut lieber weg.")
		"geburtstag":
			main.buffs[s] = main.buffs.get(s, {})
			main.buffs[s]["torte"] = Time.get_ticks_msec() / 1000.0 + 600.0
			main._send_inv(s)
			main._tell(s, "Happy Birthday, Tree's a Crowd! Torte: +10 % Schaden für 10 Minuten.")
			show.rpc(8)
		"silvester":
			show.rpc(12)
	main.sync_prog.rpc(main.prog)


func dmg_mult(peer: int) -> float:
	return 1.1 if main._srv_buff(peer, "torte") else 1.0


# ---------------------------------------------------------------- Haendler-Fenster

func fill_haendler() -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "HÄNDLER MO"
	var hd: Dictionary = main.prog.get("haendler", {})
	if hd.is_empty():
		g.kachel(main.overlay_body, "haendler", main.guistil.GOLD, "Mo ist weitergezogen", "Er kommt bald wieder vorbei.", [], "card_off")
		return
	var left := maxi(0, int(float(hd.t) - main.zeit()))
	g.kachel(main.overlay_body, "haendler", main.guistil.GOLD, "Noch %d:%02d Minuten" % [left / 60, left % 60], "\"Nur heute, nur hier, nur für dich, mein Freund!\"", [], "card_max")
	var me: String = main._pname(multiplayer.get_unique_id())
	for i in hd.o:
		var o: Array = ANGEBOTE[int(i)]
		var bought: bool = me in hd.get("k", {}).get(str(i), [])
		var show: bool = o[0] == "show"
		var it: Dictionary = main.ITEMS.get(o[0], {})
		var was := "Für alle am Himmel!" if show else (str(it.use) if str(it.use) != "" else "Einzeln verkauft: %s Geld" % main.fmt(main.item_value(o[0])))
		g.kachel(main.overlay_body, "item_feuerwerk" if show else "item_" + str(o[0]), main.guistil.GOLD, "Riesen-Feuerwerk" if show else "%d x %s" % [int(o[1]), it.name], was,
			[] if bought else [["Kaufen", true, func(): req_kauf.rpc_id(1, int(i)), preis(int(i))]], "card_off" if bought else "card", -1, true)


@rpc("any_peer", "call_local", "reliable")
func req_kauf(i: int) -> void:
	if not multiplayer.is_server():
		return
	var hd: Dictionary = main.prog.get("haendler", {})
	if hd.is_empty() or not i in hd.o:
		return
	var s: int = main._sender()
	var who: String = main._pname(s)
	var k: Dictionary = hd.get("k", {})
	var l: Array = k.get(str(i), [])
	var p := preis(i)
	if who in l or main.money < p:
		return
	main.money -= p
	l.append(who)
	k[str(i)] = l
	hd["k"] = k
	var o: Array = ANGEBOTE[i]
	if o[0] == "show":
		show.rpc(20)
		main._send_team(0, "%s spendiert ein Riesen-Feuerwerk!" % who)
	else:
		main._give(s, str(o[0]), int(o[1]))
		main._tell(s, "Mo: \"Gute Wahl!\"  +%d %s" % [int(o[1]), main.ITEMS[o[0]].name])
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Axtwerfen

func _wurf_start() -> void:
	if wurf_aktiv:
		_wurf()
		return
	wurf_aktiv = true
	wurf_n = 0
	wurf_score = 0
	wurf_t = randf() * 10.0
	marker.visible = true
	main.notify_local("Axtwerfen! Drücke [E], wenn der rote Punkt in der Mitte ist.")


func _mark_off() -> Vector2:
	var r := 0.66
	return Vector2(sin(wurf_t * 2.3) * r, sin(wurf_t * 3.1 + 0.7) * r * 0.8)


func _ziel_mitte() -> Vector3:
	return ziel_pos() + Vector3(0, 1.6 * 1.3, 0.2)


func _wurf_tick(delta: float) -> void:
	wurf_t += delta * (1.0 + 0.15 * wurf_n)
	var o := _mark_off()
	marker.global_position = _ziel_mitte() + Vector3(o.x, o.y, 0.05)
	var lp: Node3D = main.local_player
	if lp == null or main._flat(lp.global_position).distance_to(main._flat(wurf_pos())) > 4.0:
		_wurf_ende()


func _input(event: InputEvent) -> void:
	if wurf_aktiv and event.is_action_pressed("interact") and main.overlay_kind == "":
		get_viewport().set_input_as_handled()
		_wurf()


func _wurf() -> void:
	var o := _mark_off() / 1.3
	var d := o.length()
	var pts := 0
	for r in RINGE:
		if d <= float(r[0]):
			pts = int(r[1])
			break
	wurf_n += 1
	wurf_score += pts
	var hit := _ziel_mitte() + Vector3(o.x * 1.3, o.y * 1.3, 0.1)
	var ax := MeshInstance3D.new()
	ax.mesh = main.glb_mesh(GLB, "Wurfaxt")
	main.add_child(ax)
	ax.global_position = main.local_player.global_position + Vector3(0.3, 1.6, -0.5)
	wurf_axes.append(ax)
	var tw := create_tween()
	tw.tween_property(ax, "global_position", hit, 0.35)
	tw.parallel().tween_property(ax, "rotation:x", -TAU * 2.0 - 1.2, 0.35)
	tw.tween_callback(func():
		main.play_sfx("plumps", hit, -2.0, 0.8 if pts > 0 else 1.4)
		main.notify_local(("TREFFER! +%d" % pts) if pts > 0 else "Daneben!")
		if pts >= 50:
			main.chips(hit, Color(1, 0.85, 0.3), 30))
	if wurf_n >= WURF_N:
		get_tree().create_timer(0.6).timeout.connect(_wurf_ende)


func _wurf_ende() -> void:
	if not wurf_aktiv:
		return
	wurf_aktiv = false
	marker.visible = false
	if wurf_n >= WURF_N:
		req_wurf.rpc_id(1, wurf_score)
	get_tree().create_timer(3.0).timeout.connect(func():
		for a in wurf_axes:
			if is_instance_valid(a):
				a.queue_free()
		wurf_axes.clear())


@rpc("any_peer", "call_local", "reliable")
func req_wurf(score: int) -> void:
	if not multiplayer.is_server() or score < 0 or score > WURF_N * 50:
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, wurf_pos(), 2.0):
		return
	var who: String = main._pname(s)
	var hs: Dictionary = main.prog.get("axtwurf", {})
	main.funktionen.kasduell.axt(s, score)  # Update 179
	var txt := "Axtwerfen: %d Punkte!" % score
	if main.funktionen.heute_frei(s, "axtwurf", WURF_PREISE):  # wie Bowling: ein paar Preise am Tag, danach geht es um den Rekord
		main.funktionen.heute_plus(s, "axtwurf")
		var g: float = main.funktionen.preis(1.0 + score / 40.0)
		main.money += g
		txt = "Axtwerfen: %d Punkte, +%s Geld." % [score, main.fmt(g)]
	var best := 0
	for k in hs:
		best = maxi(best, int(hs[k]))
	if score > int(hs.get(who, 0)):
		hs[who] = score
		main.prog["axtwurf"] = hs
		main.sync_prog.rpc(main.prog)
		if score > best and score > 0:
			main._send_team(0, "NEUER AXTWURF-REKORD: %s mit %d Punkten!" % [who, score])
	main._tell(s, txt)


# ---------------------------------------------------------------- Schnitzen

func sch_preis() -> float:
	return 25.0 * main.zone_value(main.unlocked_zone) * main.lohn_mult()


func fill_schnitzen() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "SCHNITZBANK"
	var l: Array = main.prog.get("figuren", [])
	if sch_fig < 0:
		g.leiste(body, "Such dir eine Figur aus")
		var ra: GridContainer = g.raster(body)
		for i in FIGUREN.size():
			g.kachel(ra, FIG_BILD[i], main.guistil.GOLD, FIGUREN[i], "3 Schnitte. Jeder Treffer = 1 Stern.", [["Schnitzen", true, func():
				sch_fig = i
				sch_cut = 0
				sch_hits = 0
				sch_zone = Vector2(randf_range(0.2, 0.62), 0.0)
				sch_zone.y = sch_zone.x + 0.16
				main._fill_overlay(), sch_preis()]])
		g.leiste(body, "Im Regal  %d / %d" % [l.size(), FIG_MAX])
		var tx := []
		for e in l:
			tx.append("[b]%s[/b] %s (%s)" % [FIGUREN[int(e[0])], "★".repeat(int(e[1])) if int(e[1]) > 0 else "ohne Stern", g.roh(str(e[2]))])
		g.absatz(g.blatt(body), "\n".join(tx) if not tx.is_empty() else "Noch leer. Ist das Regal voll, macht die älteste Figur Platz.")
		var hs: Dictionary = main.prog.get("axtwurf", {})
		if not hs.is_empty():
			var ks := hs.keys()
			ks.sort_custom(func(a, b): return int(hs[a]) > int(hs[b]))
			var ht := []
			for k in ks.slice(0, 3):
				ht.append("%s [b]%d[/b]" % [g.roh(str(k)), int(hs[k])])
			g.kachel(body, "wurfbeil", main.guistil.GOLD, "Beste Axtwerfer", "   ".join(ht), [])
		return
	g.kachel(body, FIG_BILD[sch_fig], main.guistil.GOLD, "%s: Schnitt %d von 3" % [FIGUREN[sch_fig], sch_cut + 1], "Klick, wenn der Strich im [color=#2f7a1f][b]grünen Feld[/b][/color] ist.  Treffer: [b]%d[/b]" % sch_hits, [])
	var v: VBoxContainer = g.blatt(body)
	var box := Control.new()
	box.custom_minimum_size = Vector2(620, 46)
	v.add_child(box)
	var bg := ColorRect.new()
	bg.color = Color(0.25, 0.17, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(bg)
	var gz := ColorRect.new()
	gz.color = Color(0.3, 0.75, 0.3)
	gz.anchor_left = sch_zone.x
	gz.anchor_right = sch_zone.y
	gz.anchor_bottom = 1.0
	box.add_child(gz)
	sch_bar = ColorRect.new()
	sch_bar.color = Color(1, 0.95, 0.8)
	sch_bar.anchor_bottom = 1.0
	box.add_child(sch_bar)
	g.knopf(v, "SCHNITZEN!", true, func():
		var x := sch_bar.anchor_left + 0.01
		if x >= sch_zone.x and x <= sch_zone.y:
			sch_hits += 1
			main.play_sfx("perfekt", null, -6.0)
		else:
			main.play_sfx("klack", null, -6.0, 0.7)
		sch_cut += 1
		sch_zone.x = randf_range(0.15, 0.7)
		sch_zone.y = sch_zone.x + 0.16 - 0.03 * sch_cut
		if sch_cut >= 3:
			req_figur.rpc_id(1, sch_fig, sch_hits)
			sch_fig = -1
		main._fill_overlay()).custom_minimum_size = Vector2(300, 60)


@rpc("any_peer", "call_local", "reliable")
func req_figur(fig: int, stars: int) -> void:
	if not multiplayer.is_server() or fig < 0 or fig >= FIGUREN.size() or stars < 0 or stars > 3:
		return
	var s: int = main._sender()
	if main.money < sch_preis():
		return
	main.money -= sch_preis()
	var l: Array = main.prog.get("figuren", [])
	l.append([fig, stars, main._pname(s)])
	while l.size() > FIG_MAX:
		var worst := 0
		for i in l.size():
			if int(l[i][1]) < int(l[worst][1]):
				worst = i
		l.remove_at(worst)
	main.prog["figuren"] = l
	main.sync_prog.rpc(main.prog)
	main._tell(s, "Fertig: %s mit %d Stern%s!" % [FIGUREN[fig], stars, "" if stars == 1 else "en"])
