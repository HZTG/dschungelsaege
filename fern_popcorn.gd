extends "res://fernort.gd"
## Zone 16: ein kleiner Vulkan mit gutem Hunger. Drei Maiskolben hinein, er grummelt, dann regnet es vierzehn riesige Popcorn rundherum.
## Wer eins berührt, hat es gegessen. Fangt ihr alle, hüpft ihr eine Weile selbst wie Popcorn (Wirkung der Hüpf-Brause).
## Alle Rechner werfen dieselben Bahnen aus einer Zahl (saat). Nichts davon bleibt im Spielstand.

const PLATZ := AABB(Vector3(-6.0, 0, -6.4), Vector3(12.0, 6.0, 12.2))
const KORB := Vector3(3.5, 0, -2.6)
const OBEN := Vector3(0, 2.7, 0)
const NOETIG := 3
const ZAHL := 14
const GRUMMEL_S := 2.4
const TAKT := 0.38
const FLUG_S := 1.3
const LIEGT_S := 22.0
const WEIT := 1.6
const GR := 1.45

var kolben := 0
var los := -1.0               # uhr, als der dritte Kolben drin war (-1 = Ruhe)
var saat := 0
var runde := 0               # Host: für diese Runde gilt der Stand
var gegessen: Array = []      # Nummern
var esser := {}               # Host: Spieler -> 1
var berg: Node3D
var stuecke: Array = []
var gelandet := {}
var rauch: CPUParticles3D


func _init() -> void:
	_fern("popcorn", 16, 6.0, "Popcorn-Vulkan", "Lumi: Hier riecht es nach Kino! Da vorne grummelt ein kleiner Berg, und er hat Hunger.")


func aufbau() -> void:
	berg = gelenk(Vector3.ZERO)
	fern("PopVulkan", Vector3.ZERO, berg)
	fern("PopKorb", KORB)
	saeule(2.1, 2.3)
	saeule(0.8, 1.1, KORB)
	stuecke = []
	gelandet = {}
	for i in ZAHL:
		var p := fern("Popcorn%d" % (i % 2), Vector3.ZERO, null, GR)
		p.visible = false
		stuecke.append(p)


## [Landeplatz, Startzeit nach dem Grummeln] der Nummer i, überall gleich
func bahn(i: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = saat * 100 + i
	var w := (i * 137.5 + rng.randf() * 40.0) * PI / 180.0
	var p := Vector3(sin(w), 0, -cos(w)) * rng.randf_range(3.9, 6.0)
	if p.distance_to(KORB) < 1.4:   # nicht in den Maiskorb
		p.x = -p.x
	return [p, i * TAKT]


func bild(delta: float) -> void:
	var t := uhr - los if los >= 0.0 else -1.0
	var bebt := 1.0 if t >= 0.0 and t < GRUMMEL_S + ZAHL * TAKT else 0.0
	berg.rotation = Vector3(sin(uhr * 41.0), 0, sin(uhr * 37.0)) * 0.018 * bebt
	berg.scale = Vector3.ONE * (1.0 + 0.012 * sin(uhr * 1.7) + 0.03 * bebt * sin(uhr * 16.0))
	for i in ZAHL:
		var p: Node3D = stuecke[i]
		if t < GRUMMEL_S:
			p.visible = false
			gelandet.erase(i)
			continue
		var b := bahn(i)
		var f := (t - GRUMMEL_S - float(b[1])) / FLUG_S
		var da := t >= 0.0 and f >= 0.0 and not i in gegessen
		if da and not p.visible:
			ton("pop", OBEN, 4.0, randf_range(0.6, 0.9))
			pop(berg.get_child(0), 0.07, 0.3)
		p.visible = da
		if not da:
			gelandet.erase(i)
			continue
		if f < 1.0:
			p.position = OBEN.lerp(b[0], f) + Vector3(0, sin(f * PI) * 4.5, 0)
			p.rotation = Vector3(f * 9.0, f * 5.0, i)
		else:
			if not gelandet.has(i):
				gelandet[i] = uhr
				ton("plumps", b[0], -8.0, 1.6)
			var s := uhr - float(gelandet[i])
			p.position = b[0] + Vector3(0, absf(sin(s * 6.0)) * 0.9 * exp(-s * 1.4) + 0.05, 0)
			p.rotation = Vector3(0, i + sin(uhr * 2.0 + i) * 0.3, 0)


func host(delta: float) -> void:
	if runde != int(main.season):  # neue Runde: der Vulkan fängt von vorn an
		if runde > 0 and (kolben > 0 or los >= 0.0):
			melde("stand", [0, -1.0, 0, []])
		runde = int(main.season)
	if los < 0.0:
		return
	var t := uhr - los
	for i in ZAHL:
		if i in gegessen:
			continue
		var b := bahn(i)
		if t < GRUMMEL_S + float(b[1]) + FLUG_S * 0.9:
			continue
		for p in leute(9.0):
			if main._flat(p.global_position).distance_to(main._flat(wo(b[0]))) < WEIT:
				gegessen.append(i)
				esser[p.peer_id] = 1
				melde("mampf", [i, gegessen.size()])
				break
	if gegessen.size() >= ZAHL or t > GRUMMEL_S + ZAHL * TAKT + LIEGT_S:
		_schluss()


func _schluss() -> void:
	var da: Array = main.players_node.get_children().filter(func(p): return esser.has(p.peer_id))
	if gegessen.size() >= ZAHL:
		for p in da:
			fk.buff(p.peer_id, "hopser", 90.0)
		main._send_team(0, "Alle %d Popcorn gefangen! Wer mitgegessen hat, hüpft jetzt selbst wie Popcorn." % ZAHL)
	elif not da.is_empty():
		main._send_team(0, "%d von %d Popcorn gefangen. Der kleine Vulkan hat noch mehr Hunger." % [gegessen.size(), ZAHL])
	if gegessen.size() * 2 >= ZAHL:
		lohn(da, "banane", 4, "Der kleine Vulkan rülpst glücklich und spuckt noch etwas für dich aus.")
	melde("stand", [0, -1.0, 0, []])


func fuer_neue(id: int) -> void:
	if kolben > 0 or los >= 0.0:
		fx_rpc.rpc_id(id, "stand", [kolben, uhr - los if los >= 0.0 else -1.0, saat, gegessen])


## Der Stand gilt auch, wenn der Ort gerade nicht gebaut ist
@rpc("authority", "call_local", "reliable")
func fx_rpc(was: String, d: Array) -> void:
	match was:
		"stand":
			kolben = d[0]
			los = uhr - float(d[1]) if float(d[1]) >= 0.0 else -1.0
			saat = d[2]
			gegessen = d[3].duplicate()
			esser = {} if los < 0.0 else esser
		"rein":
			kolben = d[0]
			if kolben >= NOETIG:
				los = uhr
				saat = d[1]
				gegessen = []
		"mampf":
			if not int(d[0]) in gegessen:
				gegessen.append(int(d[0]))
	super(was, d)


func fx(was: String, d: Array) -> void:
	match was:
		"rein":
			var k := fern("PopKolben", KORB + Vector3(0, 1.0, 0))
			var tw := k.create_tween()
			tw.tween_method(func(t: float):
				k.position = (KORB + Vector3(0, 1.0, 0)).lerp(OBEN + Vector3(0, -0.4, 0), t) + Vector3(0, sin(t * PI) * 2.6, 0)
				k.rotation = Vector3(t * 7.0, 0, t * 4.0), 0.0, 1.0, 0.8)
			tw.tween_callback(func():
				k.queue_free()
				ton("schluck", OBEN, 4.0, 0.8)
				pop(berg.get_child(0), 0.08)
				if int(d[0]) >= NOETIG:
					ton("rumpel", OBEN, 4.0, 0.7)
					sagen("Mmmmh! Oh, oh. Das kitzelt im Bauch!", OBEN + Vector3(0, 1.6, 0), GRUMMEL_S + 0.5)
				else:
					sagen(["Lecker! Noch mehr!", "Einer geht noch!"][clampi(int(d[0]) - 1, 0, 1)], OBEN + Vector3(0, 1.6, 0), 2.5))
			ton("wusch", KORB, -2.0)
		"mampf":
			var p := bahn(int(d[0]))
			ton("biss", p[0], 2.0, randf_range(0.9, 1.2))
			main.chips(wo(p[0] + Vector3(0, 0.6, 0)), Color(1.0, 0.95, 0.75), 14)
			main.float_text(wo(p[0] + Vector3(0, 1.6, 0)), "%d / %d" % [d[1], ZAHL], Color(1.0, 0.9, 0.5), 54)


func tat(_s: int, _i: int) -> void:
	if los >= 0.0 or kolben >= NOETIG:
		return
	esser = {}
	melde("rein", [kolben + 1, randi() % 10000])


func target(_p: Vector3) -> Array:
	return ["mais"] if drin and los < 0.0 and fk.schaut(wo(KORB + Vector3(0, 0.6, 0)), 3.6, 0.6) else []


func prompt(_t: Array) -> String:
	return tr("[E] Maiskolben in den Vulkan werfen (%d/%d)") % [kolben, NOETIG]


func use(_t: Array) -> void:
	will()


func probe() -> Array:
	var f := []
	for k in NOETIG:
		tat(1, 0)
	if los < 0.0:
		return ["popcorn grummelt nicht"]
	var alt := saat
	for k in 200:
		saat = k
		for i in ZAHL:
			var p: Vector3 = bahn(i)[0]
			if p.length() > radius + 0.2 or p.length() < 3.5 or p.distance_to(KORB) < 1.4:
				return ["popcorn %d landet falsch, Saat %d" % [i, k]]
	saat = alt
	for i in ZAHL:
		var b := bahn(i)
		los = uhr - GRUMMEL_S - float(b[1]) - FLUG_S
		main.local_player.global_position = wo(b[0])
		host(0.1)
		if los < 0.0:
			break
	if los >= 0.0 or kolben != 0 or not main._srv_buff(1, "hopser"):
		f.append("popcorn: nicht alle gefangen %d" % gegessen.size())
	main.buffs.get(1, {}).erase("hopser")
	return f


func bilder() -> Array:
	return [["pop_ruhe", Vector3(4.0, 0.2, -9.0), Vector3(0.6, 1.4, 0), 0.45, Callable()], ["pop_regen", Vector3(-4.5, 0.2, -9.5), Vector3(0, 2.6, 0), 0.45, func():
		fx_rpc("stand", [3, GRUMMEL_S + 4.4, 7, []])
		await get_tree().process_frame]]
