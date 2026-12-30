extends Node3D
## Update 63 Mit Freunden 2: Geschenke-Baum im Camp (Geschenke werden verpackt und dort ausgepackt, dazu ein Tages-Geschenk),
## Handeln (Angebot schicken, annehmen), Freund rausziehen (platt oder festgesteckt), sanft schubsen, bei Freunden zuschauen,
## Statistik-Seite. Team-Fenster [T] hat dafuer Reiter. main.gd legt den Knoten als "Freunde" auf jedem Rechner an.

var main: Node
var headless := false

const GLB := "res://models/freunde.glb"  # art/freunde.py
const LP := preload("res://lagerplan.gd")
const BAUM_POS := Vector3(LP.PLAN.GeschenkeBaum[0], 0, LP.PLAN.GeschenkeBaum[1])
const WARTEN_MAX := 60           # so viele Geschenke passen unter den Baum
const STUCK_MS := 15000          # so lange nicht bewegt = festgesteckt
const TABS := ["Emotes & Geschenke", "Handeln", "Zuschauen", "Statistik"]
const STAT_NAMES := {"baeume": "Bäume gefällt", "holz": "Holz verkauft", "geld": "Geld verdient", "boss": "Boss-Treffer",
	"spezial": "Besondere Bäume", "laufen": "Meter gelaufen", "geschenke": "Geschenke gemacht", "rettungen": "Freunde gerettet", "schubser": "Geschubst"}

var tab := 0
var spec_pid := 0
var spec_cam: Camera3D
var offers := {}       # lokal: id -> Angebot an mich
var trade_to := 0
var give_i := 0
var give_n := 1
var want_i := 0
var want_n := 1
var pakete: Array = []
var paket_mesh: Mesh
var deckel_mesh: Mesh
var shown_n := -1
# Host
var trades := {}
var next_trade := 1
var moved := {}        # peer -> [pos, ms]
var walk_acc := 0.0


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	var sb := StaticBody3D.new()
	sb.position = BAUM_POS
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 1.2
	cy.height = 4.0
	cs.shape = cy
	cs.position.y = 2.0
	sb.add_child(cs)
	add_child(sb)
	if headless:
		return
	var b := MeshInstance3D.new()
	b.mesh = main.glb_mesh("res://models/wohnen.glb", "GBaum")  # Update 149, art/wohnen.py
	b.position = BAUM_POS
	add_child(b)
	var l := OmniLight3D.new()
	l.position = BAUM_POS + Vector3(0, 3.0, 0)
	l.light_color = Color(1.0, 0.8, 0.45)
	l.omni_range = 9.0
	l.light_energy = 1.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 50.0
	add_child(l)
	var lb: Label3D = main._label("GESCHENKE-BAUM\n[E] Geschenke auspacken", Vector3(0, 6.0, 0), b, 70)
	lb.modulate = Color(1, 0.9, 0.6)
	paket_mesh = main.glb_mesh(GLB, "Paket")
	deckel_mesh = main.glb_mesh(GLB, "PaketDeckel")


func clear_spots() -> Array:
	return [[BAUM_POS, 4.0]]


func _me() -> String:
	return main.local_player.player_name if main.local_player else ""


func my_gifts(name: String) -> Array:
	var out := []
	for g in main.prog.get("geschenke", []):
		if str(g.to) == name:
			out.append(g)
	return out


# ---------------------------------------------------------------- Geschenke (Host)

## Aus schenken.gd, wenn der Freund weit weg ist: das Geschenk liegt verpackt unter dem Baum. false = kein Platz mehr, der Schenker behält es
func wrap(from: int, to: int, item: String, n := 1) -> bool:
	var l: Array = main.prog.get("geschenke", [])
	if l.size() >= WARTEN_MAX:
		return false
	l.append({"to": main._pname(to), "from": main._pname(from), "item": item, "n": n})
	main.prog["geschenke"] = l
	main._stat(from, "geschenke", 1)
	main.sync_prog.rpc(main.prog)
	main.notify.rpc_id(to, "Ein Geschenk von %s wartet am GESCHENKE-BAUM im Camp!" % main._pname(from))
	return true


@rpc("any_peer", "call_local", "reliable")
func req_open() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if await main.netzwelt.war_bei(s, BAUM_POS, 3.4):
		auspacken(s)


## Liegt am Baum etwas für diesen Spieler? (Host und jeder für sich)
func hat_was(name: String) -> bool:
	return not my_gifts(name).is_empty() or int(main.prog.get("gbaum_tag", {}).get(name, -1)) != main.echter_tag()


func pakete_n() -> int:
	return 3 + mini(8, main.prog.get("geschenke", []).size())


func paket_ort(k: int) -> Vector3:
	var a := k * 2.39 + 0.3
	return BAUM_POS + Vector3(cos(a) * 1.55, 0.2, sin(a) * 1.55)


func paket_knoten(k: int) -> Node3D:
	return pakete[k] if k < pakete.size() else null


## Host: mit [E], oder Päckchen k mit der Axt aufgeschlagen (aufhieb.gd)
func auspacken(s: int, k := -1) -> void:
	var who: String = main._pname(s)
	var l: Array = main.prog.get("geschenke", [])
	for i in l.size():
		if str(l[i].to) == who:
			var g: Dictionary = l[i]
			var item := str(g.item)
			var n := maxi(1, int(g.get("n", 1)))
			var passt := mini(n, 999 - int(main.inv.get(s, {}).get(item, 0)))  # mehr trägt niemand (main._give)
			if passt < 1:
				main._tell(s, "Davon hast du schon so viel, mehr passt nicht hinein.")
				continue
			if passt < n:
				g["n"] = n - passt
			else:
				l.remove_at(i)
			main.prog["geschenke"] = l
			main._give(s, item, passt)
			main.sync_prog.rpc(main.prog)
			unwrap_fx.rpc(s, "%d x %s" % [passt, main.sache(item, passt)] if passt > 1 else main.ITEMS[item].name if main.ITEMS.has(item) else item, str(g.from), k, [[item, passt]])
			return
	var day: int = main.echter_tag()
	var tage: Dictionary = main.prog.get("gbaum_tag", {})
	if int(tage.get(who, -1)) == day:
		main._tell(s, "Dein Tages-Geschenk hast du heute schon. Um Mitternacht (echte Uhr) hängt ein neues am Baum!")
		return
	tage[who] = day
	main.prog["gbaum_tag"] = tage
	var r := randf()
	var txt := ""
	var beute := [["taler", 7]]
	if r < 0.1:
		main._give(s, "juwel", 1)
		beute = [["juwel", 1]]
		txt = "Ein Juwel"
	elif r < 0.35:
		main._give(s, "harz", 3)
		beute = [["harz", 3]]
		txt = "3 Harz"
	elif r < 0.65:
		var fr: String = ["banane", "kokos", "melone"][randi() % 3]
		main._give(s, fr, 3)
		beute = [[fr, 3]]
		txt = "3 x %s" % main.sache(fr, 3)
	else:
		var m: float = main.zone_value(main.unlocked_zone) * 40.0 * main.lohn_mult()
		main.money += m
		txt = "%s Geld" % main.fmt(m)
	main.sync_prog.rpc(main.prog)
	unwrap_fx.rpc(s, txt, "dem Geschenke-Baum", k, beute)


@rpc("authority", "call_local", "reliable")
func unwrap_fx(peer: int, what: String, from: String, k: int, beute: Array) -> void:
	if headless:
		return
	var p: Node3D = main._player(peer)
	if p == null:
		return
	var at: Vector3 = p.global_position + (main._flat(BAUM_POS) - main._flat(p.global_position)).normalized() * 1.2
	if peer == multiplayer.get_unique_id():
		main.notify_local("Geschenk von %s: %s!" % [from, what])
	if k >= 0:  # Update 222: es platzt dort, wo die Axt traf
		main.funktionen.aufhieb.bruch("b%d" % k, beute, peer)
		main.float_text(paket_ort(k) + Vector3(0, 1.6, 0), what, Color(1, 0.9, 0.4), 64)
		return
	var box := MeshInstance3D.new()
	box.mesh = paket_mesh
	box.position = at
	add_child(box)
	var lid := MeshInstance3D.new()
	lid.mesh = deckel_mesh
	lid.position = at + Vector3(0, 0.42, 0)
	add_child(lid)
	var tw := create_tween()
	tw.tween_property(box, "scale", Vector3(1.15, 0.85, 1.15), 0.15)
	tw.tween_property(box, "scale", Vector3.ONE, 0.15)
	tw.tween_callback(func():
		main.chips(at + Vector3(0, 0.8, 0), Color(1, 0.85, 0.3), 24)
		main.chips(at + Vector3(0, 0.8, 0), Color(1, 0.4, 0.5), 16)
		main.play_sfx("klingel", at, -2.0)
		main.funktionen.aufhieb._beute(at + Vector3(0, 0.5, 0), beute, (main._flat(p.global_position) - main._flat(at)).normalized())
		main.float_text(at + Vector3(0, 1.8, 0), what, Color(1, 0.9, 0.4), 64))
	tw.parallel().tween_property(lid, "position", at + Vector3(0.6, 1.6, 0.3), 0.4).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lid, "rotation", Vector3(1.2, 0.5, 0.8), 0.4)
	tw.tween_interval(1.2)
	tw.tween_property(box, "scale", Vector3.ONE * 0.01, 0.3)
	tw.parallel().tween_property(lid, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(func():
		box.queue_free()
		lid.queue_free())


# ---------------------------------------------------------------- Handeln (Host)

@rpc("any_peer", "call_local", "reliable")
func req_trade(to: int, gi: String, gn: int, wi: String, wn: int) -> void:
	if not multiplayer.is_server() or not main.ITEMS.has(gi) or not main.ITEMS.has(wi) or gn < 1 or wn < 1:
		return
	var s: int = main._sender()
	if to == s or main._player(to) == null:
		return
	if int(main.inv.get(s, {}).get(gi, 0)) < gn:
		main._tell(s, "So viel %s hast du nicht." % main.ITEMS[gi].name)
		return
	var id := next_trade
	next_trade += 1
	trades[id] = {"from": s, "to": to, "gi": gi, "gn": gn, "wi": wi, "wn": wn}
	trade_offer.rpc_id(to, id, main._pname(s), gi, gn, wi, wn)
	main._tell(s, "Angebot an %s geschickt." % main._pname(to))


@rpc("authority", "call_local", "reliable")
func trade_offer(id: int, from: String, gi: String, gn: int, wi: String, wn: int) -> void:
	offers[id] = {"from": from, "gi": gi, "gn": gn, "wi": wi, "wn": wn}
	main.notify_local("%s will handeln: %d %s gegen %d %s.  [T] Team → Handeln" % [from, gn, main.sache(gi, gn), wn, main.sache(wi, wn)])
	main.play_sfx("ping", null, -4.0)
	if main.overlay_kind == "team":
		main._fill_overlay()


@rpc("any_peer", "call_local", "reliable")
func req_trade_answer(id: int, ok: bool) -> void:
	if not multiplayer.is_server() or not trades.has(id):
		return
	var t: Dictionary = trades[id]
	var s: int = main._sender()
	if s != int(t.to):
		return
	trades.erase(id)
	var a: int = t.from
	if not ok:
		main._tell(a, "%s hat dein Angebot abgelehnt." % main._pname(s))
		return
	var ia: Dictionary = main.inv.get(a, {})
	var ib: Dictionary = main.inv.get(s, {})
	if int(ia.get(t.gi, 0)) < int(t.gn) or int(ib.get(t.wi, 0)) < int(t.wn):
		main._tell(a, "Handel geplatzt: jemand hat die Sachen nicht mehr.")
		main._tell(s, "Handel geplatzt: jemand hat die Sachen nicht mehr.")
		return
	ia[t.gi] = int(ia[t.gi]) - int(t.gn)
	ib[t.wi] = int(ib[t.wi]) - int(t.wn)
	main._give(s, str(t.gi), int(t.gn))
	main._give(a, str(t.wi), int(t.wn))
	main._send_inv(a)
	main._send_inv(s)
	main._send_team(0, "Handel! %s und %s haben getauscht." % [main._pname(a), main._pname(s)])
	main.emote_fx.rpc(a, 4)
	main.emote_fx.rpc(s, 4)


# ---------------------------------------------------------------- Rausziehen und Schubsen (Host)

@rpc("any_peer", "call_local", "reliable")
func req_pull(to: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var a: Node3D = main._player(s)
	var b: Node3D = main._player(to)
	if a == null or b == null or s == to:
		return
	if main.funktionen.bandheld.wer.has(to):  # steht an der Notenbahn: das sieht wie Feststecken aus
		main._tell(s, "%s spielt gerade mit der Band und steckt nicht fest." % main._pname(to))
		return
	var stuck: bool = Time.get_ticks_msec() - int(moved.get(to, [Vector3.ZERO, Time.get_ticks_msec()])[1]) > STUCK_MS
	if not (b.squash_t > 0.0 or stuck):
		main._tell(s, "%s steckt nicht fest. Rausziehen geht nur, wenn jemand platt ist oder sich %d Sekunden nicht bewegt hat." % [main._pname(to), STUCK_MS / 1000])
		return
	main._stat(s, "rettungen", 1)
	pulled.rpc(to, s, a.global_position + Vector3(0.8, 0.5, 0.8))
	main._send_team(0, "%s hat %s rausgezogen!" % [main._pname(s), main._pname(to)])


@rpc("authority", "call_local", "reliable")
func pulled(peer: int, helper: int, pos: Vector3) -> void:
	var p: Node3D = main._player(peer)
	if p == null:
		return
	p.squash_t = 0.0
	if peer == multiplayer.get_unique_id():
		p.global_position = pos
		p.velocity = Vector3(0, 6, 0)
		main.notify_local("%s hat dich rausgezogen! High Five!" % main._pname(helper))
	if not headless:
		main.chips(p.global_position + Vector3(0, 1.2, 0), Color(1, 0.9, 0.4), 16)
		main.play_sfx("pop", p.global_position, 0.0, 0.8)
	main.emote_fx(peer, 4)
	main.emote_fx(helper, 4)


@rpc("authority", "call_local", "reliable")
func schubs_fx(peer: int, from: Vector3) -> void:
	var p: Node3D = main._player(peer)
	if p == null:
		return
	var d: Vector3 = main._flat(p.global_position) - main._flat(from)
	d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
	if peer == multiplayer.get_unique_id():
		p.push = d * 7.0  # sanft
		p.velocity.y = 2.5
	if not headless:
		main.float_text(p.global_position + Vector3(0, 2.4, 0), ["Hey!", "Huch!", "Nicht schubsen!", "Hihi"][randi() % 4], Color(1, 0.8, 0.5), 48)
		main.play_sfx("pop", p.global_position, -6.0, 1.3)


func _host_tick(delta: float) -> void:
	var now := Time.get_ticks_msec()
	walk_acc += delta
	var step := walk_acc >= 1.0
	for p in main.players_node.get_children():
		var pid := int(str(p.name))
		var m: Array = moved.get_or_add(pid, [p.global_position, now])   # Runde 217: ohne Merken blieb der Abstand immer null, "Meter gelaufen" und Rausziehen gingen nie
		var d: float = main._flat(m[0]).distance_to(main._flat(p.global_position)) if step else 0.0
		if d > 1.0:
			if d < 40.0:  # Teleport zaehlt nicht
				main._stat(pid, "laufen", d)
			moved[pid] = [p.global_position, now]
	if step:
		walk_acc = 0.0


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server() and main.in_game:
		_host_tick(delta)
	if headless or not main.in_game:
		return
	_spec_tick(delta)
	var n := pakete_n()
	if n != shown_n:
		shown_n = n
		for pk in pakete:
			pk.queue_free()
		pakete.clear()
		var cols := [Color(0.9, 0.2, 0.2), Color(0.25, 0.5, 0.95), Color(0.95, 0.5, 0.75), Color(0.3, 0.75, 0.35)]
		for k in n:
			var mi := MeshInstance3D.new()
			mi.mesh = paket_mesh
			mi.position = paket_ort(k)
			mi.rotation.y = k * 2.39 + 0.3
			mi.scale = Vector3.ONE * (0.7 + 0.12 * (k % 3))
			var mt := StandardMaterial3D.new()
			mt.albedo_color = cols[k % cols.size()]
			mi.set_surface_override_material(0, mt)
			add_child(mi)
			pakete.append(mi)


# ---------------------------------------------------------------- Zuschauen

func start_spec(pid: int) -> void:
	if main._player(pid) == null:
		return
	spec_pid = pid
	if spec_cam == null:
		spec_cam = Camera3D.new()
		spec_cam.fov = 70.0
		add_child(spec_cam)
	spec_cam.make_current()
	main.open_overlay("")
	main.funktionen.team.quatsch.req_schaue.rpc_id(1, pid)  # Update 161: die eigene Figur setzt sich hin
	main.notify_local("Du schaust %s zu.  [Leertaste] oder [Esc] = zurück" % main._pname(pid))


func stop_spec() -> void:
	spec_pid = 0
	if main.in_game and multiplayer.has_multiplayer_peer():
		main.funktionen.team.quatsch.req_schaue.rpc_id(1, 0)
	if main.local_player and main.local_player.cam:
		main.local_player.cam.make_current()


func _spec_tick(delta: float) -> void:
	if spec_pid == 0:
		return
	var p: Node3D = main._player(spec_pid)
	if p == null:
		stop_spec()
		return
	var yaw: float = p.yaw if "yaw" in p else 0.0
	var goal: Vector3 = p.global_position + Basis(Vector3.UP, yaw) * Vector3(0.75, 2.15, 2.5)  # Update 161: über die Schulter
	spec_cam.global_position = spec_cam.global_position.lerp(goal, minf(1.0, delta * 4.0))
	spec_cam.look_at(p.global_position + Basis(Vector3.UP, yaw) * Vector3(0.25, 1.5, -3.0))


func _unhandled_key_input(event: InputEvent) -> void:
	if spec_pid != 0 and event.is_pressed() and (event.is_action("jump") or event.is_action("ui_cancel")):
		get_viewport().set_input_as_handled()
		stop_spec()


# ---------------------------------------------------------------- [E]

func target(pp: Vector3) -> Array:
	var p2 := Vector2(pp.x, pp.z)
	if p2.distance_to(Vector2(BAUM_POS.x, BAUM_POS.z)) < 3.4:
		return ["freund", "baum"]
	for p in main.players_node.get_children():
		if p == main.local_player:
			continue
		if p2.distance_to(Vector2(p.global_position.x, p.global_position.z)) < 1.8:
			return ["freund", "raus" if p.squash_t > 0.0 else "schubs", int(str(p.name))]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"baum":
			var g := my_gifts(_me()).size()
			return "[E] %d Geschenk%s auspacken!" % [g, "" if g == 1 else "e"] if g > 0 else "[E] Tages-Geschenk vom Geschenke-Baum"
		"raus":
			return "[E] %s rausziehen!" % main._pname(int(t[2]))
		"schubs":
			return "[E] %s etwas schenken oder Quatsch machen" % main._pname(int(t[2]))
	return ""


func use(t: Array) -> void:
	match str(t[1]):
		"baum":
			req_open.rpc_id(1)
		"raus":
			req_pull.rpc_id(1, int(t[2]))
		"schubs":
			main.funktionen.team.auf_freund(int(t[2]))


# ---------------------------------------------------------------- Team-Fenster Reiter

## Zeichnet die Reiter. true = ein neuer Reiter hat das Fenster gefuellt (dann nicht die alte Seite zeichnen)
func fill_tabs() -> bool:
	main.guistil.reiter(main.overlay_body, range(TABS.size()).map(func(i): return TABS[i] + (" (%d)" % offers.size() if i == 1 and not offers.is_empty() else "")), tab, func(i: int):
		tab = i
		main._fill_overlay())
	match tab:
		1:
			_fill_handel()
		2:
			_fill_zuschauen()
		3:
			_fill_statistik()
		_:
			return false
	return true


func _friends() -> Array:
	var out := []
	for p in main.players_node.get_children():
		if p != main.local_player:
			out.append(p)
	return out


func _fill_handel() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	var da := _friends().map(func(p): return p.player_name)
	for id in offers.keys().filter(func(i): return not offers[i].from in da):  # wer weg ist, kann nicht mehr tauschen
		offers.erase(id)
	for id in offers.keys():
		var o: Dictionary = offers[id]
		var oid: int = id
		g.kachel(body, "item_" + str(o.gi), main.guistil.GOLD, "Angebot von %s" % g.roh(str(o.from)), "Du bekommst [b]%d %s[/b]\nDu gibst: %s" % [o.gn, main.sache(o.gi, int(o.gn)), g.kosten({o.wi: int(o.wn)})],
			[["Annehmen", int(main.my_inv.get(o.wi, 0)) >= int(o.wn), func():
				req_trade_answer.rpc_id(1, oid, true)
				offers.erase(oid)
				main._fill_overlay()], ["Ablehnen", true, func():
				req_trade_answer.rpc_id(1, oid, false)
				offers.erase(oid)
				main._fill_overlay()]], "card_max", -1, true)
	var fr := _friends()
	if fr.is_empty():
		g.kachel(body, "helfer0", Color(0.6, 0.85, 0.5), "Noch keiner da", "Zum Tauschen muss ein Freund im Spiel sein.", [], "card_off")
		return
	g.leiste(body, "Mit wem willst du tauschen?")
	var r1: GridContainer = g.raster(body, 4)
	for p in fr:
		var pid := int(str(p.name))
		if not fr.any(func(q): return str(q.name) == str(trade_to)):  # noch keiner gewählt oder er ist gegangen
			trade_to = pid
		var b: Button = main._btn(r1, p.player_name, true, func():
			trade_to = pid
			main._fill_overlay())
		b.theme_type_variation = "TabButton"
		b.toggle_mode = true
		b.button_pressed = pid == trade_to
	var mine := []
	for k in main.my_inv:
		if int(main.my_inv[k]) > 0 and main.ITEMS.has(k):
			mine.append(k)
	if mine.is_empty():
		g.kachel(body, "st_rucksack", main.guistil.GOLD, "Dein Rucksack ist leer", "Du hast nichts zum Tauschen.", [], "card_off")
		return
	give_i = clampi(give_i, 0, mine.size() - 1)
	var all: Array = main.ITEMS.keys()
	want_i = clampi(want_i, 0, all.size() - 1)
	var gi: String = mine[give_i]
	give_n = clampi(give_n, 1, int(main.my_inv[gi]))
	var wi: String = all[want_i]
	var v: VBoxContainer = g.blatt(body)
	_pick_row(v, "Ich gebe:", "%d x %s" % [give_n, main.sache(gi, give_n)], func(d: int):
		give_i = wrapi(give_i + d, 0, mine.size())
		give_n = 1, func(d: int): give_n = clampi(give_n + d, 1, int(main.my_inv[gi])))
	_pick_row(v, "Ich will:", "%d x %s" % [want_n, main.sache(wi, want_n)], func(d: int): want_i = wrapi(want_i + d, 0, all.size()), func(d: int): want_n = clampi(want_n + d, 1, 99))
	g.knopf(v, "Angebot schicken an %s" % main._pname(trade_to), true, func():
		req_trade.rpc_id(1, trade_to, gi, give_n, wi, want_n))


func _pick_row(body: Node, label: String, val: String, item_cb: Callable, n_cb: Callable) -> void:
	var r: HBoxContainer = main._row(body)
	var l: Label = main.guistil._label(r, label, 19, main.guistil.INK, true)
	l.custom_minimum_size.x = 100
	for z in [["<", item_cb, -1], [val], [">", item_cb, 1]] + ([["-1", n_cb, -1], ["+1", n_cb, 1]] if n_cb.is_valid() else []):
		if z.size() == 1:
			var vl: Label = main.guistil._label(r, z[0], 19, main.guistil.INK, true)
			vl.custom_minimum_size.x = 230
			vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			continue
		main._btn(r, z[0], true, func():
			z[1].call(z[2])
			main._fill_overlay()).custom_minimum_size = Vector2(56, 48)


func _fill_zuschauen() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	var fr := _friends()
	if fr.is_empty():
		g.kachel(body, "helfer0", Color(0.6, 0.85, 0.5), "Noch keiner da", "Zum Zuschauen muss ein Freund im Spiel sein.", [], "card_off")
		return
	for p in fr:
		var pid := int(str(p.name))
		g.kachel(body, "helfer0", Color(0.6, 0.85, 0.5), g.roh(p.player_name), "Ist gerade in Zone %d." % main.zone_at(p.global_position), [["Zuschauen", true, func(): start_spec(pid)], ["Hinsausen", true, func(): main.funktionen.zumfreund.hin(pid)], ["Zu mir holen", true, func(): req_pull.rpc_id(1, pid)]], "card", -1, true)
	g.hinweis(body, "Zurück geht es mit [Leertaste] oder [Esc].")
	g.hinweis(body, "Steckt jemand fest? Dann hol ihn zu dir.")


func _fill_statistik() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	var st: Dictionary = main.stats
	if st.is_empty():
		g.kachel(body, "f_messen", main.guistil.GOLD, "Noch keine Zahlen", "Fällt ein paar Bäume!", [], "card_off")
		return
	var names: Array = st.keys()
	var grid := GridContainer.new()
	grid.columns = names.size() + 1
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 8)
	g.blatt(body).add_child(grid)
	g._label(grid, "", 19, main.guistil.INK)
	for n in names:
		g._label(grid, str(n), 19, main.guistil.INK, true)
	for k in STAT_NAMES:
		var name_: Label = g._label(grid, STAT_NAMES[k], 17, main.guistil.INK)
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var best := -1.0
		for n in names:
			best = maxf(best, float(st[n].get(k, 0)))
		for n in names:
			var v := float(st[n].get(k, 0))
			var top := v > 0.0 and v >= best and names.size() > 1
			g._label(grid, (main.fmt(v) if k == "geld" else str(int(v))) + (" ★" if top else ""), 18, main.guistil.GRUEN if top else main.guistil.INK, top)
	g.hinweis(body, "★ = der Beste im Team. Gezählt wird über alle Runden.")
