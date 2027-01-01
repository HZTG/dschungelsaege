extends "res://einfallort.gd"
## Update 168 (w_32) Buddeln nach Glitzer: alle paar Minuten schnüffelt im Wald ein Schweinchen in der Nähe. Man läuft ihm nach.
## Es wartet, wenn man trödelt, bleibt auch mal falsch stehen (dann liegt da nur Quatsch), und beim letzten Halt gräbt man dreimal mit [E].
## Der Host führt das Schwein, alle sehen es. Höchstens GABEN_TAG Belohnungen am Tag, danach gibt es nur noch Quatsch.

const PLATZ := AABB()
const PAUSE := [240.0, 420.0]
const TEMPO := 2.5
const FOLGT := 9.0               # so nah muss jemand sein, damit es weiterläuft
const GEDULD := 50.0
const GABEN_TAG := 5
const QUATSCH := ["Ein alter Socken. Das Schwein ist trotzdem stolz.", "Ein Löffel. Wer verliert im Wald einen Löffel?", "Noch ein Schwein? Nein, nur ein rosa Stein.", "Ein Zettel: Hier ist nichts. Gezeichnet, Opa.", "Eine Banane von gestern. Oder von letztem Jahr."]

# Host
var uhr := 150.0
var p := {}                      # {pos, halte, n, phase, t, grab, falsch}
# Bild
var s := {}                      # {n, k, kopf, beine, blase, ziel}
var loch: Node3D
var am_loch := Vector3.INF       # hier darf man graben
var tiefe := 0


func _init() -> void:
	_init_name("schwein")
	titel = "Schweinchen"


## Hat keinen festen Ort: die Reihe läuft über die anderen Module
func _host(delta: float) -> void:
	if p.is_empty():
		uhr -= delta
		if uhr > 0.0:
			return
		uhr = randf_range(PAUSE[0], PAUSE[1])
		var l := im_wald()
		if l.is_empty():
			uhr = 30.0
			return
		if not main.ereignisse.darf("schwein"):
			uhr = 20.0
		elif not kommen(l.pick_random()):
			main.ereignisse.doch_nicht("schwein")
			uhr = 20.0
		return
	p.t = float(p.t) - delta
	match p.phase:
		"lauf":
			if p.t <= 0.0:
				p.phase = "warte"
				p.t = GEDULD
		"warte":
			if p.t <= 0.0:
				_gehen()
			elif main.players_node.get_children().any(func(q): return q.global_position.distance_to(p.pos) < FOLGT):
				_weiter()
		"schnuef":
			if p.t <= 0.0:
				_weiter()
		"grab":
			if p.t <= 0.0:
				_gehen()


func kommen(bei: Node) -> bool:
	var o := stelle(bei.global_position, 8.0, 13.0, 0.6)
	if o == Vector3.INF:
		return false
	p = {"pos": o, "halte": randi_range(3, 4), "phase": "warte", "t": GEDULD, "grab": 0, "falsch": randi_range(1, 2), "ri": main._flat(o - bei.global_position).normalized()}
	da_fx.rpc(o)
	return true


func _weiter() -> void:
	if int(p.halte) <= 0:
		p.phase = "grab"
		p.t = 60.0
		p.grab = 0
		halt_fx.rpc(p.pos, true)
		return
	if int(p.halte) == int(p.falsch) and p.phase == "warte":
		p.phase = "schnuef"
		p.t = 2.6
		p.falsch = -1
		halt_fx.rpc(p.pos, false)
		return
	p.halte = int(p.halte) - 1
	var z := Vector3.INF
	for v in 6:  # gerade Strecke ohne Baum im Weg, wenn es geht
		var q := stelle(p.pos, 6.0 if v < 4 else 3.0, 11.0, 0.35, p.ri if v < 3 else Vector3.ZERO)
		if q == Vector3.INF:
			continue
		z = q
		if range(1, 5).all(func(i): return main._trees_near((p.pos as Vector3).lerp(q, i / 5.0), 0.9).is_empty()) and main.lplan.frei_bis(p.pos, q):
			break
	if z == Vector3.INF:
		p.halte = 0
		return
	p.ri = main._flat(z - p.pos).normalized()
	var d: float = (p.pos as Vector3).distance_to(z) / TEMPO
	lauf_fx.rpc(p.pos, z, d)
	p.pos = z
	p.phase = "lauf"
	p.t = d


func _gehen() -> void:
	p = {}
	weg_fx.rpc()


@rpc("any_peer", "call_local", "reliable")
func req_graben() -> void:
	var id: int = main._sender()
	var q = main._player(id)
	if not multiplayer.is_server() or q == null or str(p.get("phase", "")) != "grab" or q.global_position.distance_to(p.pos) > 4.5 or Time.get_ticks_msec() < int(p.get("sperre", 0)):
		return
	p.sperre = Time.get_ticks_msec() + 280
	p.grab = int(p.grab) + 1
	graben_fx.rpc(p.pos, int(p.grab), id)
	if int(p.grab) < 3:
		return
	if fk.heute_frei(id, "schwein", GABEN_TAG):
		fk.heute_plus(id, "schwein")
		var g: float = fk.preis(1.2)
		main.money += g
		var gold := randf() < 0.1
		if gold:
			main._give(id, "gold", 1)
		main._tell(id, "Es glitzert! Für dich: %s und ein Stück Gold." % main.fmt(g) if gold else "Es glitzert! Für dich: %s." % main.fmt(g))
	else:
		main._tell(id, QUATSCH.pick_random())
	p.phase = "lauf"
	p.t = 2.5
	get_tree().create_timer(2.4).timeout.connect(func():
		if not p.is_empty():
			_gehen())


## Wer dazukommt, sieht das Schweinchen auch
func fuer_neue(id: int) -> void:
	if not p.is_empty():
		da_fx.rpc_id(id, p.pos)
		if p.phase == "grab":
			halt_fx.rpc_id(id, p.pos, true)


# ---------------------------------------------------------------- Bild

func _mi(nm: String, pos: Vector3, eltern: Node3D) -> MeshInstance3D:
	return fk.teil(eltern, "stoerer", nm, pos)


## Ein Ferkel aus den Teilen von stoerer.glb: {n, k, kopf, sw, beine}
func ferkel(eltern: Node3D, pos: Vector3, gr := 1.0) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	eltern.add_child(n)
	n.scale = Vector3.ONE * gr
	var k := _mi("Ferkel", Vector3.ZERO, n)
	main.laufregel.dazu(n, 1.3, {"huepft": true, "fest": true})
	var f := {"n": n, "k": k, "kopf": _mi("FerkelKopf", Vector3(0, 0.42, -0.3), k), "sw": _mi("FerkelSchwanz", Vector3(0, 0.48, 0.3), k), "beine": []}
	for b in [Vector3(-0.14, 0.25, -0.2), Vector3(0.14, 0.25, -0.2), Vector3(-0.14, 0.25, 0.2), Vector3(0.14, 0.25, 0.2)]:
		f.beine.append(_mi("FerkelBein", b, n))
	return f


@rpc("authority", "call_local", "reliable")
func da_fx(o: Vector3) -> void:
	if headless:
		return
	weg_fx()
	s = ferkel(main, o, 1.25)
	s.merge({"von": o, "ziel": o, "t": 1.0, "d": 1.0, "art": "sitz"})
	main.play_sfx("grunz", o, 2.0, 1.2)
	sagt(s, 1.3, "Grunz! Komm mit!", 4.0)


@rpc("authority", "call_local", "reliable")
func lauf_fx(von: Vector3, nach: Vector3, d: float) -> void:
	if s.is_empty():
		return
	s.merge({"von": von, "ziel": nach, "t": 0.0, "d": maxf(0.2, d), "art": "lauf"}, true)
	main.play_sfx("grunz", von, -4.0, randf_range(1.1, 1.4))


@rpc("authority", "call_local", "reliable")
func halt_fx(o: Vector3, echt: bool) -> void:
	if s.is_empty():
		return
	s.art = "schnuef"
	main.play_sfx("grunz", o, 0.0, 1.5)
	if echt:
		tiefe = 0
		am_loch = o + Vector3(sin(s.n.rotation.y), 0, cos(s.n.rotation.y)) * -0.95
		sagt(s, 1.3, "Quiek! Hier! Hier! Hier!", 6.0)
		main.play_sfx("quiek", o, 2.0, 1.1)
	else:
		sagt(s, 1.3, ["Schnüff... nein, doch nicht.", "Schnüff... das bin ich selbst.", "Schnüff... nur ein alter Schuh."].pick_random(), 2.6)


@rpc("authority", "call_local", "reliable")
func graben_fx(o: Vector3, n: int, wer: int) -> void:
	tiefe = n
	if headless or am_loch == Vector3.INF:
		return
	if loch == null:
		loch = modell("GrabLoch", am_loch, main)
	loch.scale = Vector3.ONE * (0.4 + 0.25 * n)
	main.play_sfx("step_erde", am_loch, 6.0, 0.7 + n * 0.1)
	main.chips(am_loch + Vector3(0, 0.3, 0), Color(0.42, 0.28, 0.16), 14)
	var q = main._player(wer)
	if q:
		q.swing = 1.0
	if n >= 3:
		var g := modell("Glitzer", am_loch + Vector3(0, 0.2, 0), main, 1.2)
		bogen(g, g.position, am_loch + Vector3(0, 1.2, 0), 0.3, 0.5)
		g.create_tween().tween_property(g, "rotation:y", 9.0, 2.0)
		wegwerfen(g, 2.2)
		main.play_sfx("funkeln", am_loch, 0.0)
		main.chips(am_loch + Vector3(0, 1.0, 0), Color(1, 0.88, 0.35), 24)
		am_loch = Vector3.INF
		wegwerfen(loch, 20.0)
		loch = null
		if not s.is_empty():
			s.art = "tanz"


@rpc("authority", "call_local", "reliable")
func weg_fx() -> void:
	am_loch = Vector3.INF
	if loch:
		loch.queue_free()
		loch = null
	if s.is_empty():
		return
	main.play_sfx("quiek", s.n.global_position, -4.0, 1.3)
	main.chips(s.n.global_position + Vector3(0, 0.3, 0), Color(0.42, 0.6, 0.25), 14)
	s.n.queue_free()
	s = {}


func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty() or not offen():
		return
	if multiplayer.is_server():
		_host(delta)
	if s.is_empty():
		return
	var u := Time.get_ticks_msec() * 0.001
	var lauf: bool = s.art == "lauf" and s.t < 1.0
	if lauf:
		s.t = minf(1.0, s.t + delta / s.d)
		s.n.position = (s.von as Vector3).lerp(s.ziel, s.t)
		var d: Vector3 = s.ziel - s.von
		s.n.rotation.y = lerp_angle(s.n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 8.0))
	elif s.art in ["lauf", "sitz"] and main.local_player:  # wartet und schaut sich um
		var d: Vector3 = main.local_player.global_position - s.n.position
		s.n.rotation.y = lerp_angle(s.n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 3.0))
	for i in 4:
		s.beine[i].rotation.x = sin(u * 16.0 + (PI if i in [1, 2] else 0.0)) * 0.7 if lauf else 0.0
	s.k.position.y = absf(sin(u * 16.0)) * 0.05 if lauf else (absf(sin(u * 7.0)) * 0.25 if s.art == "tanz" else 0.0)
	s.kopf.rotation.x = -0.55 + sin(u * 14.0) * 0.12 if s.art == "schnuef" or lauf else sin(u * 1.6) * 0.1
	s.kopf.rotation.y = sin(u * 3.0) * 0.35 if s.art == "schnuef" else 0.0
	s.sw.rotation.z = sin(u * 12.0) * 0.5


func target(_p: Vector3) -> Array:
	if am_loch != Vector3.INF and tiefe < 3 and main._flat(main.local_player.global_position).distance_to(am_loch) < 3.6 and fk.schaut(am_loch + Vector3(0, 0.3, 0), 3.6, 0.6):
		return ["graben"]
	return []


func prompt(_t: Array) -> String:
	return "[E] Graben (%d von 3)" % tiefe


func use(_t: Array) -> void:
	req_graben.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	var l = main.local_player
	if l == null:
		return f
	var alt: Vector3 = l.global_position
	var altp := p
	p = {}
	var uz: int = main.unlocked_zone
	main.unlocked_zone = maxi(uz, 3)  # andere Tests stellen die Zone gerade um
	var da := range(12).any(func(i):  # an einer dichten Stelle geht es nicht, im Spiel probiert es später neu
		var q: float = lerpf(main.ZR[1], main.ZR[2], 0.3 + 0.05 * i)
		l.global_position = main._at_q(main.trail_angle(i % main.TRAILS, q), q)  # jedes Mal ein anderer Weg: auf einem kann die Karawane ziehen
		return kommen(l))
	main.unlocked_zone = uz
	if not da:
		f.append("schwein findet keine Stelle")
	else:
		var halte := 0
		for i in 60:
			l.global_position = p.pos
			_host(5.0)
			halte += int(p.phase == "lauf")
			if p.is_empty() or p.phase == "grab":
				break
		if p.is_empty() or p.phase != "grab" or halte < 1:  # im Dickicht gräbt es auch mal früher
			f.append("schwein kommt nicht ans Ziel (%s, %d Läufe)" % [str(p.get("phase", "weg")), halte])
		weg_fx()
	p = altp
	l.global_position = alt
	return f


func posen() -> void:
	main.shot_posen.append(["schwein", func():
		main.unlocked_zone = maxi(main.unlocked_zone, 6)
		main.day_time = 0.45
		var a: float = main.trail_angle(3, lerpf(main.ZR[1], main.ZR[2], 0.6))
		var o: Vector3 = main._at_q(a, lerpf(main.ZR[1], main.ZR[2], 0.6))
		main._pose(o, o + Vector3(1, 0, 0), -0.3)
		uhr = 999.0
		p = {}
		var z := stelle(o, 3.0, 5.0, 0.4)
		if z == Vector3.INF:
			z = o + Vector3(3, 0, 0)
		main._pose(o, z, -0.3)
		da_fx(z)
		lauf_fx(z + Vector3(0.4, 0, 0.3), z, 0.3)
		await get_tree().create_timer(0.7).timeout
		halt_fx(z, true)
		graben_fx(z, 2, -1)
		await get_tree().create_timer(0.6).timeout])
