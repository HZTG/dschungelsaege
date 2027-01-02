extends Node
## NUR PRÜFUNG, kommt nicht ins Spiel: was hält ein Bild an? Alle Skripte von Hand aufrufen und stoppen, 3D-Bild aus. Zeit ohne Zeichnen
var main: Node
var p: CharacterBody3D
var t_b := 0
var t_v := 0
var t_n := 0
var ph := 0
var ph0 := 0
var fahren: Array = []
var bilder: Array = []
var jetzt := {}
var ruf := 0
var an2 := false
var modelle := {}

class Uhr extends Node:
	var o: Node
	var ende := false
	func _process(_d: float) -> void:
		if ende:
			o.t_b = Time.get_ticks_usec()
			o.marke = {}
			o._m.call_deferred("1deferred")
			get_tree().create_timer(0.0).timeout.connect(o._m.bind("2timer"))
			var w := Weg.new(); w.o = o; add_child(w); w.queue_free()
	func _physics_process(_d: float) -> void:
		if ende: o.ph += Time.get_ticks_usec() - o.ph0
		else: o.ph0 = Time.get_ticks_usec()

class Weg extends Node:
	var o: Node
	func _notification(was: int) -> void:
		if was == NOTIFICATION_PREDELETE and is_instance_valid(o): o._m("4loeschen")

var marke := {}
func _m(n: String) -> void:
	marke[n] = Time.get_ticks_usec()

class Fahrer extends Node:
	var o: Node
	var vor := 0
	func _process(d: float) -> void:
		if not o.an2: return
		var a := Time.get_ticks_usec()
		if vor > 0:
			o.jetzt["_physik"] = o.ph
			o.jetzt["_ruf"] = o.ruf
			var ab: int = o.t_b
			for k in ["1deferred", "2timer", "3tween", "4loeschen"]:
				if o.marke.has(k):
					o.jetzt["_z" + k] = maxi(0, o.marke[k] - ab)
					ab = maxi(ab, o.marke[k])
			o.jetzt["_z5rest"] = o.t_v - ab
			o.jetzt["_warten"] = a - o.t_n - o.ph - o.ruf
			o.jetzt["_ganz"] = a - vor - (o.t_n - o.t_v)
			o.bilder.append(o.jetzt)
		for k in o.main._glb_cache:
			if not o.modelle.has(k):
				o.modelle[k] = true
				if vor > 0: o.bilder[-1]["neu:" + k.get_file()] = 1
		vor = a
		o.ph = 0; o.ruf = 0
		o.jetzt = {}
		for n in o.fahren.duplicate():
			if not is_instance_valid(n) or not n.is_inside_tree() or not n.can_process(): continue
			var b := Time.get_ticks_usec()
			n._process(d)
			var k := Time.get_ticks_usec() - b
			if k > 200:
				var nm: String = o._name(n)
				o.jetzt[nm] = o.jetzt.get(nm, 0) + k
		if "mt_log" in o.main:
			for x in o.main.mt_log: o.jetzt[x] = o.main.mt_log[x]
			o.main.mt_log.clear()

func _name(n: Node) -> String:
	return n.get_script().resource_path.get_file() if n.get_script().resource_path != "" else n.get_class() + "@" + str(n.get_parent().name)

func _w(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _nimm(n: Node) -> void:
	if is_instance_valid(n) and n.get_script() and n.is_processing() and n.has_method("_process") and not n is Uhr and not n is Fahrer and n != self and not n in fahren:
		n.set_process(false)
		fahren.append(n)

func _los() -> void:
	for n in get_tree().root.find_children("*", "", true, false): _nimm(n)
	fahren.sort_custom(func(a, b): return a.process_priority < b.process_priority)
	print("RK fährt ", fahren.size())
	var u := Uhr.new(); u.o = self; u.process_physics_priority = -999999; add_child(u)
	var f := Fahrer.new(); f.o = self; add_child(f)
	u = Uhr.new(); u.o = self; u.ende = true; u.process_priority = 999999; u.process_physics_priority = 999999; add_child(u)
	RenderingServer.frame_pre_draw.connect(func(): t_v = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func(): t_n = Time.get_ticks_usec())
	an2 = true

func _wer(b: Dictionary, n := 5) -> String:
	var k: Array = b.keys().filter(func(x): return x != "_ganz" and b[x] > 0)
	k.sort_custom(func(x, y): return b[x] > b[y])
	k = k.slice(0, n) + k.slice(n).filter(func(x): return x.begins_with("neu:"))
	return ", ".join(k.slice(0).map(func(x): return "%s %.1f" % [x, b[x] / 1000.0]))

func _bericht(nm: String, wieviel := 8) -> void:
	if bilder.is_empty(): return
	var g: Array = bilder.map(func(b): return b["_ganz"])
	g.sort()
	var summe := {}
	for b in bilder:
		for k in b: summe[k] = summe.get(k, 0) + b[k]
	for k in summe: summe[k] /= bilder.size()
	print("RK %s: Bilder %d, Median %.1f ms, 99%% %.1f, max %.1f, über 16 ms %d | Mittel %s" % [nm, g.size(), g[g.size() / 2] / 1000.0, g[int(g.size() * 0.99)] / 1000.0, g[-1] / 1000.0, g.filter(func(x): return x > 16000).size(), _wer(summe, 10)])
	var l := bilder.duplicate()
	l.sort_custom(func(a, b): return a["_ganz"] > b["_ganz"])
	for b in l.slice(0, wieviel): print("RK   %s Bild %d %.1f ms: %s" % [nm, bilder.find(b), b["_ganz"] / 1000.0, _wer(b)])
	bilder = []

func _tu(nm: String, f: Callable) -> void:
	var a := Time.get_ticks_usec()
	f.call()
	var k := Time.get_ticks_usec() - a
	ruf += k
	print("RKRUF %s %.1f ms" % [nm, k / 1000.0])

func _weg(q: float) -> Vector3:
	return main._at_q(main.trail_angle(1, main._eucl_c(main._at_q(main.trail_angle(1, q), q))), q)

func los() -> void:
	var teil := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pteil="): teil = a.substr(8)
	p = main.local_player
	p.set_meta("reel", true)
	main.cfg.tut = 99
	load("res://fensterbild.gd").stand(main)
	p.set_process_unhandled_input(false)
	main.day_time = 0.4
	main.world_event = ""
	main.draussen.klima.force = "trocken"
	main._pose(main.CENTER + Vector3(0, 0.3, 16), main.CENTER, 0.0)
	await _w(5.0)
	get_viewport().disable_3d = true
	var la := Time.get_ticks_msec()
	await main.netze.laden()
	print("RKLADEN %d ms, gemerkt %d, geholt %d" % [Time.get_ticks_msec() - la, main.netze.gespeichert.size(), main.netze.geholt_n])
	await _w(25.0)
	var tw := get_tree().create_tween().set_loops()
	tw.tween_callback(_m.bind("3tween")).set_delay(0.0001)
	var kal := Time.get_ticks_usec()
	var x := 0.0
	for i in 3000000: x += sqrt(float(i))
	print("RKKAL %.0f ms" % ((Time.get_ticks_usec() - kal) / 1000.0))
	_los()
	var gpu: int = main.netze.geholt_n
	print("RKGPU bisher %d" % gpu)
	if teil == "fenster": await _fenster()
	else: await _rest()
	print("RKGPU im Spiel geholt (netze): %d, flaechen: %d" % [main.netze.geholt_n - gpu, load("res://flaechen.gd").gpu_n])
	print("RK ende")
	get_tree().quit()

func _fenster() -> void:
	var l: Array = load("res://fensterbild.gd").liste(main)
	var aus := {}
	for runde in 2:
		for f in l:
			main.open_overlay("")
			if main.funktionen.natur.buch.aktiv: main.funktionen.natur.buch.zu()
			main.day_time = 0.4
			await _w(0.5)
			bilder = []
			var a := Time.get_ticks_usec()
			f[1].call()
			ruf += Time.get_ticks_usec() - a
			await _w(0.9)
			var s := {}
			for b in bilder:
				if s.is_empty() or b["_ganz"] > s["_ganz"]: s = b
			if not aus.has(f[0]): aus[f[0]] = []
			aus[f[0]].append(s)
	main.open_overlay("")
	_zeichen()
	_fuss()
	for runde in 2:
		var n: Array = aus.keys()
		n.sort_custom(func(x, y): return aus[x][runde]["_ganz"] > aus[y][runde]["_ganz"])
		var g: Array = n.map(func(x): return aus[x][runde]["_ganz"] / 1000.0)
		print("RK fenster %s: %d Fenster, Summe %.0f ms, schlimmstes %.0f, Mitte %.0f, über 50 ms %d" % ["zum ersten Mal" if runde == 0 else "noch einmal", n.size(), g.reduce(func(x, y): return x + y, 0.0), g[0], g[g.size() / 2], g.filter(func(x): return x > 50).size()])
		for k in n.slice(0, 45 if runde == 0 else 30): print("RK   F%d %s %.1f ms: %s" % [runde + 1, k, aus[k][runde]["_ganz"] / 1000.0, _wer(aus[k][runde])])

func _rest() -> void:
	await _w(60.0)
	_bericht("ruhe", 14)
	for i in 3:
		_tu("speichern %d" % i, main.save_game)
		await _w(2.0)
	_bericht("speichern", 4)
	main.unlocked_zone = 9
	_tu("rand neu", func(): main._rebuild_zone_stuff(9))
	await _w(4.0)
	_bericht("neue zone frei", 4)
	for r in ["hin", "zurueck"]:
		var von: float = main.ZR[0] + 6.0 if r == "hin" else main.ZR[8]
		var bis: float = main.ZR[8] if r == "hin" else main.ZR[0] + 6.0
		var q := von
		var vor := Time.get_ticks_msec()
		while q != bis:
			await get_tree().process_frame
			var t := Time.get_ticks_msec()
			q = move_toward(q, bis, 14.0 * minf(0.1, (t - vor) / 1000.0))
			vor = t
			p.global_position = _weg(q) + Vector3(0, 0.3, 0)
			p.velocity = Vector3.ZERO
			main.day_time = 0.4
		_bericht("zonen " + r, 16)
	main._pose(main.CENTER + Vector3(0, 0.3, 16), main.CENTER, 0.0)
	await _w(8.0)
	_bericht("ins dorf", 6)
	main.draussen.klima.force = ""
	_tu("regen", func(): main.set_event("regen", 40.0))
	await _w(20.0)
	_bericht("regen", 8)
	main.world_event = ""
	p.global_position = main._flat(main.dorf.spot_pos()) + Vector3(0, 0.3, 0)
	await _w(5.0)
	bilder = []
	for i in 2:
		_tu("band", func(): print("RK band ", main.funktionen.bandheld.platz_geben(main._my_id(), main.funktionen.bandheld.instrumente().keys()[0], 1, i, false)))
		await _w(15.0)
		_bericht("band %d" % i, 8)
		_tu("band weg", func(): main.funktionen.bandheld.weg(main._my_id()))
		await _w(3.0)
		_bericht("band weg %d" % i, 4)
	for i in 3:
		var bh: Node = main.funktionen.bandheld
		var n := PackedInt32Array()
		_tu("lieder", func(): bh.lieder())
		_tu("noten", func(): bh._noten(i))
		n = bh._noten(i)
		_tu("laenger %d" % n.size(), func(): bh.BN.laenger(n))
		n = bh.BN.laenger(n)
		_tu("packen %d" % n.size(), func(): bh.SATZ.packen(n))
		var z: PackedByteArray = bh.SATZ.packen(n)
		_tu("auspacken", func(): bh.SATZ.auspacken(z))
		_tu("play_song", func(): main.play_song("x", n, "y", 0))
		await _w(1.0)
	for i in 2:
		var s: Vector3 = main.FAB_POS
		p.global_position = main.lplan.vor(s, 5.0)
		await _w(3.0)
		p.global_position = s + Vector3(0, 0.5, 0)
		await _w(4.0)
		_bericht("fabrik %d" % i, 5)
		main._pose(main.CENTER + Vector3(0, 0.3, 16), main.CENTER, 0.0)
		await _w(4.0)
		bilder = []
	main.day_time = 0.99
	await _w(1.0)
	var tag: float = main.day_time
	for i in 40:
		main.day_time = fposmod(tag + i * 0.01, 1.0)
		await _w(0.3)
	_bericht("neuer tag", 10)
	var l := []
	var su := 0
	for d in DirAccess.get_files_at("res://models"):
		if not d.ends_with(".glb"): continue
		var a := Time.get_ticks_usec()
		var la = load("res://models/" + d)
		var b := Time.get_ticks_usec()
		var neu: bool = not main._glb_cache.has("res://models/" + d)
		if neu: main.glb_mesh("res://models/" + d, "")
		var c := Time.get_ticks_usec()
		if neu:
			l.append([c - a, d, b - a])
			su += c - a
		await get_tree().process_frame
	l.sort_custom(func(x, y): return x[0] > y[0])
	print("RKMODELLE fehlten %d von %d, zusammen %d ms: %s" % [l.size(), main._glb_cache.size(), su / 1000, ", ".join(l.slice(0, 60).map(func(x): return "%s %d(%d)" % [x[1], x[0] / 1000, x[2] / 1000]))])


func _zeichen() -> void:
	for f in [["nackt", main.font_med.duplicate()], ["mit", main.font_med.duplicate()]]:
		if f[0] == "mit":
			_tu("zeichen suchen", func():
				var l: Array = []
				var da := {}
				for z in "→✓★◀▶○☆▼♪●✕▸◆▲♫✉►♥⌫":
					var w := OS.get_system_font_path_for_text("Fredoka", z)
					print("RK ZEICHEN ", z, " ", w)
					if not w.is_empty() and not da.has(w[0]):
						var x := FontFile.new()
						x.load_dynamic_font(w[0])
						da[w[0]] = x
						l.append(x)
				var y: Array[Font] = []
				y.assign(l)
				f[1].fallbacks = y)
		for t in ["abcdef", "★★★★★", "✓ Los", "→"]:
			_tu("20x %s %s" % [f[0], t], func():
				for i in 20:
					var z := TextLine.new()
					z.add_string(t + str(i), f[1], 17)
					z.get_size())


func _fuss() -> void:
	_tu("20x fuss ganz", func():
		for i in 20:
			for k in main.foot_last: main.foot_last[k] = p.global_position + Vector3(3, 0, 0)
			main._footprints_tick())
	var d: Node3D = main.foot_pool[0]
	for f in [["sichtbar", func(i): d.visible = i % 2 == 0], ["ort", func(i): d.global_position = p.global_position + Vector3(i, 0, 0)], ["farbe", func(i): d.modulate = Color(1, 1, 1, 0.01 * i)],
			["tween", func(_i): d.create_tween().tween_interval(0.01)]]:
		_tu("20x fuss " + f[0], func():
			for i in 20: f[1].call(i))
