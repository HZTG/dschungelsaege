extends Node
## Prüfung gegen Ruckler: --host --port=7000 --ladetest --ruckelmess=faellen (oder wege, fenster, freund, stunden). Ruft alle Skripte selbst auf und stoppt sie,
## das 3D-Bild ist aus: reine Rechenzeit je Bild, ohne Zeichnen. Je Abschnitt eine Zeile "RUCKEL name: Bilder, Mitte, 99 %, längstes" und darunter,
## wer die längsten Bilder anhält. Zwei Stände nur vergleichen, wenn RUCKEL RECHNER (eine feste Rechnung) gleich lang braucht.

const GRENZE := 16.0           # ms, länger darf ein Bild nicht rechnen (60 Bilder je Sekunde)
const TEMPO := 12.0            # stunden: so viel schneller läuft die Zeit

var main: Node
var p: CharacterBody3D
var an := false
var fahren: Array = []
var bilder: Array = []
var jetzt := {}
var vor := 0                   # Beginn des letzten Bildes
var ende := 0                  # alle _process fertig
var mal := 0                   # Zeichnen beginnt
var malt := 0                  # Zeichnen fertig
var physik := 0
var ruf := 0                   # selbst ausgelöst (_tu)
var gast := false
var fertig := false


## Läuft als Letztes im Bild und misst auch die eigenen Physik-Skripte
class Schluss extends Node:
	var o: Node
	func _process(_d: float) -> void:
		o.ende = Time.get_ticks_usec()


class Physik extends Node:
	var o: Node
	var spaet := false
	func _physics_process(_d: float) -> void:
		o.physik += Time.get_ticks_usec() * (1 if spaet else -1)


func _ready() -> void:
	name = "RuckelMess"
	process_priority = -999999
	_lauf.call_deferred()


func _process(d: float) -> void:
	if not an:
		return
	var a := Time.get_ticks_usec()
	if vor > 0:
		jetzt["Physik"] = physik
		jetzt["Aufruf"] = ruf
		jetzt["Uhren, Tweens, Löschen"] = mal - ende
		jetzt["Warten"] = a - malt - physik - ruf
		jetzt["ganz"] = a - vor - (malt - mal)
		bilder.append(jetzt)
	vor = a
	physik = 0
	ruf = 0
	jetzt = {}
	for n in fahren.duplicate():
		if not is_instance_valid(n) or not n.is_inside_tree() or not n.can_process():
			continue
		var b := Time.get_ticks_usec()
		n._process(d)
		var k := Time.get_ticks_usec() - b
		if k > 200:
			var nm := str(n.get_script().resource_path.get_file()) if n.get_script().resource_path != "" else "%s in %s" % [n.get_class(), n.get_parent().name]
			jetzt[nm] = jetzt.get(nm, 0) + k
	if "mt_log" in main:  # Stoppuhr in main.gd, nur beim Suchen eingebaut
		for x in main.mt_log:
			jetzt[x] = main.mt_log[x]
		main.mt_log.clear()


func _warte(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _nimm(n: Node) -> void:
	if n.get_script() and n.is_processing() and n.has_method("_process") and not is_ancestor_of(n) and n != self and not n in fahren:
		n.set_process(false)
		fahren.append(n)


func _start() -> void:
	for n in get_tree().root.find_children("*", "", true, false):
		_nimm(n)
	fahren.sort_custom(func(a, b): return a.process_priority < b.process_priority)
	var s := Schluss.new()
	s.o = self
	s.process_priority = 999999
	add_child(s)
	for spaet in [false, true]:
		var f := Physik.new()
		f.o = self
		f.spaet = spaet
		f.process_physics_priority = 999999 if spaet else -999999
		add_child(f)
	RenderingServer.frame_pre_draw.connect(func(): mal = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func(): malt = Time.get_ticks_usec())
	an = true


func _wer(b: Dictionary, n := 5) -> String:
	var k: Array = b.keys().filter(func(x): return x != "ganz" and b[x] > 0)
	k.sort_custom(func(x, y): return b[x] > b[y])
	return ", ".join(k.slice(0, n).map(func(x): return "%s %.1f" % [x, b[x] / 1000.0]))


func _bericht(nm: String, wieviel := 5) -> void:
	var l := bilder
	bilder = []
	if l.is_empty():
		return
	var g: Array = l.map(func(b): return b["ganz"] / 1000.0)
	g.sort()
	print("RUCKEL %s%s: %d Bilder, Mitte %.1f ms, 99 %% %.1f, längstes %.1f, über %.0f ms: %d" % ["Gast " if gast else "", nm, g.size(), g[g.size() / 2], g[int(g.size() * 0.99)], g[-1], GRENZE, g.filter(func(x): return x > GRENZE).size()])
	var s := l.duplicate()
	s.sort_custom(func(a, b): return a["ganz"] > b["ganz"])
	for b in s.slice(0, wieviel):
		print("RUCKEL    Bild %d %.1f ms: %s" % [l.find(b), b["ganz"] / 1000.0, _wer(b)])


func _tu(nm: String, f: Callable) -> void:
	var a := Time.get_ticks_usec()
	f.call()
	var k := Time.get_ticks_usec() - a
	ruf += k
	if k > 4000:
		print("RUCKEL    Aufruf %s %.1f ms" % [nm, k / 1000.0])


func _lauf() -> void:
	var teil := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ruckelmess="):
			teil = a.get_slice("=", 1)
		elif a.begins_with("--ich="):
			main.name_edit.text = a.trim_prefix("--ich=")
	gast = teil == "gast"
	main.cfg.tut = 99
	main.cfg.filme = false
	get_viewport().disable_3d = true
	while main.local_player == null or not main.in_game or main.draussen == null or not Engine.has_meta("lade_ms"):
		await _warte(0.5)
		if gast and not main.in_game:
			main.join_token += 1  # zwei Spiele auf einem Rechner: nicht nach 10 s aufgeben
	get_viewport().disable_3d = true  # das Ladebild hat es wieder angemacht
	p = main.local_player
	p.set_meta("reel", true)
	p.set_process_unhandled_input(false)
	if not gast:
		main.prog["anfang"] = {"da": [main.my_name, "Ben"], "offen": false}
		main.prog["spielzeit"] = maxf(float(main.prog.get("spielzeit", 0.0)), main.ANFANGS_RUHE)
		main.day_time = 0.4
		main.world_event = ""
		main.draussen.klima.force = "trocken"
		_stell(main.CENTER + Vector3(0, 0.3, 16), main.CENTER)
	await _warte(4.0 if gast else 30.0)
	var t := Time.get_ticks_usec()
	var x := 0.0
	for i in 3000000:
		x += sqrt(float(i))
	print("RUCKEL RECHNER %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	_start()
	match teil:
		"gast": await _gast()
		"wege": await _wege()
		"fenster": await _fenster()
		"freund": await _freund()
		"stunden": await _stunden()
		_: await _faellen()
	print("RUCKEL ENDE ", teil)
	get_tree().quit()


func _stell(ort: Vector3, hin: Vector3) -> void:
	main._pose(ort, hin, 0.0)


## Die nächsten stehenden Bäume, dick = nur die großen
func _baeume(n: int, dick := false) -> Array:
	var o: Vector3 = p.global_position
	var l: Array = main._trees_near(o, 45.0).filter(func(i): return (main.t_size[i] == 2) == dick and main.t_zone[i] > 0)
	l.sort_custom(func(a, b): return main.tree_pos(a).distance_to(o) < main.tree_pos(b).distance_to(o))
	return l.slice(0, n)


func _faell(i: int) -> void:
	main._damage_tree(1, i, 1e30, p.global_position)


# ---------------------------------------------------------------- Fällen, aufheben, verkaufen

func _faellen() -> void:
	main.unlocked_zone = 9
	main.bag_level = 3
	var b: Array = main.zonen.bild_pose(2, "weg")
	_stell(b[0] + Vector3(0, 0.1, 0), b[1])
	main.zonen.sofort(b[0])
	await _warte(12.0)
	_bericht("im Wald stehen")
	for i in _baeume(12):
		_tu("ein Baum", _faell.bind(i))
		await _warte(1.3)
	await _warte(3.0)
	_bericht("Bäume einzeln", 8)
	for i in _baeume(4, true):
		_tu("dicker Baum", _faell.bind(i))
		await _warte(4.0)
	_bericht("dicke Bäume", 8)
	for n in [10, 20, 30]:
		var l := _baeume(n)
		_tu("%d Bäume" % l.size(), func():
			for i in l:
				_faell(i))
		await _warte(8.0)
		_bericht("%d Bäume auf einmal" % l.size(), 6)
	print("RUCKEL    liegt: %d Stämme, im Rucksack %d von %d" % [main.drops.size(), int(main.carry.get(1, 0)), main.bag_cap()])
	await _sammeln(20.0)
	_bericht("aufheben, bis der Rucksack voll ist (%d von %d)" % [int(main.carry.get(1, 0)), main.bag_cap()], 6)
	main._set_carry_list(1, range(main.bag_cap()).map(func(_i): return [2, 10.0]))
	await _sammeln(6.0)
	_bericht("mit vollem Rucksack durch Stämme", 4)
	var hacken := _baeume(3)
	for i in hacken:
		p.global_position = main.tree_pos(i) + Vector3(main.tree_r(i) + 1.0, 0.2, 0)
		for k in 8:
			main.last_hit[1] = 0
			if main.t_state[i] == 0:
				_tu("Hieb", main.req_chop.bind(i, k % 3 == 0, k % 2 == 0))
			await _warte(0.4)
	_bericht("mit der Axt hacken", 6)
	await _haken()
	await _affe()
	await _boss()
	for i in 3:
		var n := int(main.bag_cap())
		main._set_carry_list(1, range(n).map(func(_i): return [2, 10.0]))
		_stell(main._flat(main.sell_points()[0]) + Vector3(0, 0.3, 4), main.sell_points()[0])
		await _warte(3.0)
		bilder = []
		_tu("verkaufen", main.req_sell)
		await _warte(4.0)
		_bericht("%d Stämme verkaufen" % n, 4)
	main.money = 1e15
	for k in ["tool", "bag", "magnet", "mill", "tool", "bag"]:
		_tu("kaufen " + k, main.req_buy.bind(k))
		await _warte(2.5)
	_bericht("kaufen", 8)
	for k in ["taschen", "glueck", "domino"]:
		_tu("verbessern " + k, main.req_upg.bind(k))
		await _warte(2.0)
	_bericht("verbessern", 5)


## Von Stamm zu Stamm laufen
func _sammeln(s: float) -> void:
	var bis := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < bis:
		var o: Vector3 = p.global_position
		var l: Array = main.drops.values().filter(func(d): return is_instance_valid(d.node)).map(func(d): return d.node.global_position)
		l.sort_custom(func(x, y): return x.distance_to(o) < y.distance_to(o))
		if l.is_empty():
			break
		p.global_position = main._flat(o.move_toward(l[randi() % mini(3, l.size())], 3.0)) + Vector3(0, 0.1, 0)
		await _warte(0.15)


func _haken() -> void:
	var st: Node = main.funktionen.stumpf
	for i in 2:
		var o: Vector3 = p.global_position
		var l := range(main.t_state.size()).filter(func(k): return main.t_state[k] == 1 and st._grabbar(k))
		l.sort_custom(func(x, y): return main.tree_pos(x).distance_to(o) < main.tree_pos(y).distance_to(o))
		if l.is_empty():
			return
		p.global_position = main.tree_pos(l[0]) + Vector3(main.tree_r(l[0]) + 1.0, 0.1, 0)
		await _warte(1.0)
		bilder = []
		_tu("Wurzelhaken", st.req_haken.bind(l[0]))
		await _warte(6.0)
		_bericht("Wurzelhaken %d" % (i + 1), 5)


func _affe() -> void:
	main._set_carry_list(1, [[1, 10.0], [1, 10.0], [1, 10.0]])
	var m: Dictionary = main.monkeys[0]
	m.cd = 0.0
	m.state = "wander"
	p.global_position = main._flat(m.pos) + Vector3(3, 0.2, 0)
	await _warte(6.0)
	print("RUCKEL    Affe: %s, noch %d Stämme" % [m.state, int(main.carry.get(1, 0))])
	_bericht("Affe klaut", 5)


func _boss() -> void:
	for runde in 2:
		var b: Array = main.zonen.bild_pose(3, "weg")
		_stell(b[0] + Vector3(0, 0.1, 0), b[1])
		await _warte(6.0)
		bilder = []
		var nr := [0]
		_tu("Bossbaum kommt", func(): nr[0] = main._spawn_random_special("boss", main._flat(b[0]) + Vector3(0, 0, -14)))
		await _warte(4.0)
		_bericht("Bossbaum kommt", 4)
		p.global_position = main._flat(main.specials[nr[0]].pos) + Vector3(main.specials[nr[0]].r + 1.0, 0.2, 0)
		for k in 10:
			main.last_hit[1] = 0
			_tu("Hieb am Boss", main.req_chop_special.bind(nr[0], k % 3 == 0))
			await _warte(0.4)
		_bericht("Bossbaum hacken", 4)
		_tu("Boss fällt", main._damage_special.bind(1, nr[0], 1e30))
		await _warte(8.0)
		_bericht("Bossbaum fällt", 6)


# ---------------------------------------------------------------- Wege, Wetter, Band, neuer Tag

func _weg(q: float) -> Vector3:
	return main._at_q(main.trail_angle(1, main._eucl_c(main._at_q(main.trail_angle(1, q), q))), q)


func _gehen(von: float, bis: float) -> void:
	var q := von
	var t := Time.get_ticks_msec()
	while q != bis:
		await get_tree().process_frame
		var n := Time.get_ticks_msec()
		q = move_toward(q, bis, 14.0 * minf(0.1, (n - t) / 1000.0))
		t = n
		p.global_position = _weg(q) + Vector3(0, 0.3, 0)
		p.velocity = Vector3.ZERO


func _wege() -> void:
	await _warte(30.0)
	_bericht("im Dorf stehen")
	_tu("speichern", main.save_game)
	await _warte(2.0)
	_bericht("speichern", 3)
	main.unlocked_zone = 9
	_tu("Zone frei", main._rebuild_zone_stuff.bind(9))
	await _warte(6.0)
	_bericht("neue Zone frei", 6)
	await _gehen(main.ZR[0] + 6.0, main.ZR[8])
	_bericht("durch alle Zonen hinaus", 10)
	main.day_time = 0.4
	await _gehen(main.ZR[8], main.ZR[0] + 6.0)
	_bericht("durch alle Zonen zurück", 10)
	_stell(main.CENTER + Vector3(0, 0.3, 16), main.CENTER)
	await _warte(8.0)
	_bericht("ins Dorf")
	var ek: Node = main.draussen.ecken
	for i in ek.dinge.size():
		if ek.dinge[i].node == null:
			_tu("geheimer Ort %s" % ek.dinge[i].art, ek.errichten.bind(i))
			await _warte(0.3)
	_bericht("geheime Orte bauen", 12)
	main.draussen.klima.force = ""
	_tu("Regen", main.set_event.bind("regen", 40.0))
	await _warte(20.0)
	_bericht("Regen")
	main.world_event = ""
	var bh: Node = main.funktionen.bandheld
	p.global_position = main._flat(main.dorf.spot_pos()) + Vector3(0, 0.3, 0)
	await _warte(5.0)
	bilder = []
	_tu("Band", bh.platz_geben.bind(main._my_id(), bh.instrumente().keys()[0], 1, 0, false))
	await _warte(15.0)
	_bericht("Band spielt")
	_tu("Band Ende", bh.weg.bind(main._my_id()))
	await _warte(3.0)
	_bericht("Band Ende", 3)
	for i in 40:
		main.day_time = fposmod(0.99 + i * 0.01, 1.0)
		await _warte(0.3)
	_bericht("neuer Tag", 8)


# ---------------------------------------------------------------- jedes Fenster zweimal öffnen

func _fenster() -> void:
	var fb: GDScript = load("res://fensterbild.gd")
	fb.stand(main)
	await _warte(5.0)
	var l: Array = fb.liste(main)
	for runde in 2:
		var aus := []
		for f in l:
			main.open_overlay("")
			if main.funktionen.natur.buch.aktiv:
				main.funktionen.natur.buch.zu()
			main.day_time = 0.4
			await _warte(0.5)
			bilder = []
			var a := Time.get_ticks_usec()
			f[1].call()
			ruf += Time.get_ticks_usec() - a
			await _warte(0.9)
			var s: Dictionary = bilder.reduce(func(x, y): return y if x.is_empty() or y["ganz"] > x["ganz"] else x, {})
			if not s.is_empty():
				aus.append([s["ganz"] / 1000.0, f[0], s])
		aus.sort_custom(func(x, y): return x[0] > y[0])
		print("RUCKEL Fenster zum %d. Mal: %d, zusammen %.0f ms, längstes %.0f, über 50 ms: %d" % [runde + 1, aus.size(), aus.reduce(func(x, y): return x + y[0], 0.0), aus[0][0], aus.filter(func(x): return x[0] > 50.0).size()])
		for x in aus.slice(0, 25):
			print("RUCKEL    %s %.1f ms: %s" % [x[1], x[0], _wer(x[2])])


# ---------------------------------------------------------------- zu zweit: der Gast misst bei sich dasselbe

func _freund() -> void:
	main.unlocked_zone = 2
	main._send_team(0, "")
	await _warte(8.0)
	bilder = []
	OS.create_process(OS.get_executable_path(), ["--rendering-driver", "opengl3", "--resolution", "640x360", "--path", ".", "--", "--ladetest", "--ruckelmess=gast", "--ich=Ben", "--deutsch", "--join=127.0.0.1", "--port=%d" % main.PORT], false)
	var t := 300.0
	while main.players_node.get_child_count() < 2 and t > 0.0:
		await _warte(1.0)
		t -= 1.0
		if main.players_node.get_child_count() < 2:
			bilder = bilder.slice(-20)
	await _warte(10.0)
	_bericht("ein Freund kommt dazu", 8)
	t = 200.0
	while not fertig and t > 0.0:
		await _warte(1.0)
		t -= 1.0
	bilder = []
	for s in ["zone", "hin", "zurueck", "baeume", "ende"]:
		fertig = false
		mach.rpc(s)
		t = 120.0
		while not fertig and t > 0.0:
			await _warte(0.5)
			t -= 0.5


func _gast() -> void:
	bereit.rpc_id(1)
	while not fertig:
		await _warte(0.5)


@rpc("any_peer", "reliable")
func bereit() -> void:
	fertig = true


@rpc("authority", "call_local", "reliable")
func mach(s: String) -> void:
	bilder = []
	match s:
		"zone":
			if not gast:
				for z in [3, 4]:
					main.unlocked_zone = z
					_tu("Zone frei", main._send_team.bind(0, "Zone %d ist frei!" % z))
					await _warte(6.0)
			else:
				await _warte(11.0)
			_bericht("zu zweit, neue Zonen frei", 6)
		"hin":
			await _gehen(main.ZR[0] + (9.0 if gast else 6.0), main.ZR[4])
			_bericht("zu zweit durch die Zonen hinaus", 8)
		"zurueck":
			await _gehen(main.ZR[4], main.ZR[1] + (9.0 if gast else 6.0))
			_bericht("zu zweit durch die Zonen zurück", 8)
		"baeume":
			if not gast:
				for n in [1, 20]:
					await _warte(3.0)
					var l := _baeume(n)
					_tu("%d Bäume" % n, func():
						for i in l:
							_faell(i))
			else:
				await _warte(5.0)
			await _warte(8.0)
			_bericht("zu zweit, erst 1 Baum, dann 20", 8)
		"ende":
			if gast:
				fertig = true
			else:
				await _warte(3.0)
	if gast:
		bereit.rpc_id(1)
	elif s == "ende":
		fertig = true


# ---------------------------------------------------------------- viele Stunden: wird etwas immer mehr?

func _stunden() -> void:
	var stunden := 4.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wielange="):
			stunden = float(a.get_slice("=", 1))
	main.draussen.klima.force = ""
	main.unlocked_zone = 5
	main._rebuild_zone_stuff(5)
	main.bag_level = 3
	Engine.time_scale = TEMPO
	var uhr := 0.0
	var alt := {}
	var erste := {}
	var nr := 0
	while uhr < stunden * 3600.0:
		var b: Array = main.zonen.bild_pose(1 + nr % 5, "weg")
		_stell(b[0] + Vector3(0, 0.1, 0), b[1])
		await _warte(20.0)
		for i in _baeume(8):
			_faell(i)
			await _warte(4.0)
		await _sammeln(2.0)
		_stell(main._flat(main.sell_points()[0]) + Vector3(0, 0.3, 4), main.sell_points()[0])
		await _warte(10.0)
		main.req_sell()
		await _warte(60.0)
		uhr += 20.0 + 32.0 + 2.0 * TEMPO + 70.0
		nr += 1
		if nr % 10 == 0:
			var g: Array = bilder.map(func(x): return x["ganz"] / 1000.0)
			g.sort()
			bilder = []
			print("RUCKEL Stunde %.1f: Mitte %.1f ms, 99 %% %.1f, Knoten %d, verwaist %d, Objekte %d, Ressourcen %d, Tweens %d, Speicher %.0f MB, Stämme %d, Tag %d" % [uhr / 3600.0, g[g.size() / 2], g[int(g.size() * 0.99)], Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
				Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), get_tree().get_processed_tweens().size(), OS.get_static_memory_usage() / 1048576.0, main.drops.size(), main.draussen.klima.tage()])
			var neu := _zaehlen()
			if erste.is_empty():
				erste = neu
			elif nr % 20 == 0:
				print("RUCKEL    wächst seit eben: ", _mehr(alt, neu))
			alt = neu
	print("RUCKEL    wächst seit der ersten Zählung: ", _mehr(erste, alt))


func _mehr(a: Dictionary, b: Dictionary) -> String:
	var l: Array = b.keys().filter(func(k): return b[k] - a.get(k, 0) > 4)
	l.sort_custom(func(x, y): return b[x] - a.get(x, 0) > b[y] - a.get(y, 0))
	return ", ".join(l.slice(0, 40).map(func(k): return "%s %d -> %d" % [k, a.get(k, 0), b[k]]))


## Wie viele Knoten gibt es von jeder Art unter wem, und wie lang ist jede Liste in jedem Skript?
func _zaehlen() -> Dictionary:
	var z := {}
	for n in get_tree().root.find_children("*", "", true, false):
		if is_ancestor_of(n) or n == self:
			continue
		var ue: Node = n.get_parent()
		var k := "%s in %s %s" % [n.get_class(), str(ue.name).rstrip("0123456789@"), ue.mesh.resource_name if ue is MeshInstance3D and ue.mesh else ""]
		z[k] = z.get(k, 0) + 1
		if n.get_script():
			for e in n.get_script().get_script_property_list():
				if e.type >= TYPE_DICTIONARY:
					var w := "%s.%s" % [n.get_script().resource_path.get_file(), e.name]
					z[w] = z.get(w, 0) + _laenge(n.get(e.name), 3)
	return z


func _laenge(w: Variant, tief: int) -> int:
	if not (typeof(w) >= TYPE_DICTIONARY):
		return 0
	var n: int = w.size()
	if tief > 0 and typeof(w) <= TYPE_ARRAY and n < 3000:
		for x in (w.values() if w is Dictionary else w):
			n += _laenge(x, tief - 1)
	return n
