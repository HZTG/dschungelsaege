extends "res://tier216.gd"
## Update 216 Säge für zwei: an einem Riesenbaum [E], ein Freund nimmt mit [E] das andere Ende. Kommt keiner, hilft Säge-Affe Benno.
## Gezogen wird immer abwechselnd, je Zug TAKT Sekunden. Gelingen GUT von ZUEGE Zügen, fällt der Riese sofort. Danach muss die Säge geschärft werden.
## Jeder Rechner zählt den Takt selbst ab Beginn (uhr) und meldet nur "Zug k war gut" (req_zug), der Host prüft und zählt.

const TAKT := 1.15
const VOR_S := 2.6                 # Anlauf bis zum ersten Zug
const FENSTER := 0.3               # so weit darf man danebenliegen
const ZUEGE := 14
const GUT := 10
const WARTE_S := 8.0
const SCHARF_S := 240.0            # so lange wird sie nach einem Riesen geschärft
const KLEMMT_S := 20.0

var phase := ""                    # "", "warte", "saegen"
var uhr := 0.0
var baum := -1
var paar := [0, 0]                 # Spieler an beiden Enden, -1 = Benno
var orte: Array = [Vector3.ZERO, Vector3.ZERO]
var mitte := Vector3.ZERO          # Stamm-Mitte
var dick := 1.0
var gut := 0
var stumpf_bis := 0                # ms: erst dann ist die Säge wieder scharf (alle Rechner)
# Host
var gezaehlt := {}
# Bild
var saege: Node3D
var benno := {}
var letzter := -1                  # letzter eigener Zug, der gedrückt wurde
var zeig := ""
var zeig_t := 0.0


func _init() -> void:
	_init_216("zweisaege")


## Wer zieht bei Zug k?
static func dran(k: int) -> int:
	return k % 2


## Welcher eigene Zug (Ende e) passt zur Zeit t? [Zug, Abstand in Sekunden]
static func zug_bei(t: float, e: int) -> Array:
	var k := maxi(0, roundi(((t - VOR_S) / TAKT - e) / 2.0)) * 2 + e
	return [k, absf(t - VOR_S - k * TAKT)]


## Nur die dicken Bäume im Wald. Bosse, Wächter und der Mega-Baum haben ihre eigenen Regeln
func info(b: int) -> Dictionary:
	return main.tree_info(b) if b >= 0 and b < main.t_size.size() and main.t_size[b] == 2 else {}


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_ran(id: int) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or not offen() or p == null:
		return
	if phase == "warte" and s != paar[0] and baum == id:
		_an(paar[0], s)
		return
	if phase != "" or Time.get_ticks_msec() < stumpf_bis:
		return
	var i := info(id)
	if i.is_empty() or not i.alive or i.locked or main._flat(p.global_position).distance_to(main._flat(i.pos)) > float(i.r) + 5.0:
		return
	if str(i.get("hard", "")) != "":
		main._tell(s, "Dieses Holz ist zu hart für die Säge. Ihr braucht erst eine bessere Axt.")
		return
	var o := _plaetze(i, main._flat(p.global_position), id)
	if o.is_empty():
		main._tell(s, "Hier ist zu wenig Platz für die lange Säge. Such einen Riesen, um den es freier ist.")
		return
	warte_fx.rpc(id, s, o[0], o[1], main._flat(i.pos), float(i.r))
	main._send_team(0, "%s setzt die Säge für zwei an. Wer nimmt das andere Ende?" % main._pname(s))


## Zwei freie Stellen gegenüber am Stamm, die erste möglichst nah beim Spieler
func _plaetze(i: Dictionary, von: Vector3, idx: int) -> Array:
	var m: Vector3 = main._flat(i.pos)
	var w0 := atan2(von.z - m.z, von.x - m.x)
	for k in 13:
		var w := w0 + (k + 1) / 2 * 0.24 * (1.0 if k % 2 == 0 else -1.0)
		var d := Vector3(cos(w), 0, sin(w))
		var n := d.cross(Vector3.UP) * float(i.r) * 0.55
		var o := [m + d * (float(i.r) + 1.25) + n, m - d * (float(i.r) + 1.25) + n]
		if o.all(func(q): return main._trees_near(q, 0.5).filter(func(j): return j != idx).is_empty() and not main.draussen.frei_halten(q)):
			return o
	return []


func _an(a: int, b: int) -> void:
	gezaehlt.clear()
	los_fx.rpc(a, b)


@rpc("any_peer", "call_local", "reliable")
func req_zug(k: int, traf: bool) -> void:
	var e := paar.find(main._sender())
	if multiplayer.is_server() and phase == "saegen" and e >= 0 and k >= 0 and k < ZUEGE and dran(k) == e and absf(uhr - VOR_S - k * TAKT) < TAKT * 1.6:
		_zaehl(k, traf)


func _zaehl(k: int, traf: bool) -> void:
	if not gezaehlt.has(k):
		gezaehlt[k] = traf
		zug_fx.rpc(k, traf)


func _host() -> void:
	if phase == "":
		return
	var i := info(baum)
	var fort: bool = range(2).any(func(e): return int(paar[e]) > 0 and (main._player(paar[e]) == null or main._flat(main._player(paar[e]).global_position).distance_to(orte[e]) > 3.5))
	if i.is_empty() or not i.alive or fort and uhr > 1.0:
		aus_fx.rpc(0, false)
		return
	if phase == "warte":
		if uhr > WARTE_S:
			_an(paar[0], -1)
		return
	for e in 2:  # Benno zieht fast immer richtig
		if paar[e] == -1:
			var k := int((uhr - VOR_S) / TAKT)
			if uhr > VOR_S and k < ZUEGE and dran(k) == e and not gezaehlt.has(k):
				_zaehl(k, randf() < 0.9)
	if uhr > VOR_S + ZUEGE * TAKT + 0.5:
		var ok := gut >= GUT
		if ok:
			_faellt(i)
		aus_fx.rpc(int((SCHARF_S if ok else KLEMMT_S) * 1000.0), ok)


func _faellt(i: Dictionary) -> void:
	var wer: int = paar[0] if int(paar[0]) > 0 else paar[1]
	var quer: Vector3 = (orte[0] + orte[1]) * 0.5   # die Säger stehen auf dieser Seite, er fällt zur anderen
	main._damage_tree(wer, baum, float(i.hp) + 1.0, quer)
	for e in 2:
		if int(paar[e]) > 0:
			main._stat(paar[e], "zweisaege", 1)
	main._send_team(0, "Ritsch, ratsch! %s und %s haben einen Riesen mit der Säge für zwei gefällt!" % [_name(paar[0]), _name(paar[1])])


func _name(id: int) -> String:
	return "Säge-Affe Benno" if id < 0 else main._pname(id)


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func warte_fx(id: int, a: int, o1: Vector3, o2: Vector3, m: Vector3, r: float) -> void:
	phase = "warte"
	uhr = 0.0
	baum = id
	paar = [a, 0]
	orte = [o1, o2]
	mitte = m
	dick = r
	gut = 0
	letzter = -1
	_stell(0)
	if headless:
		return
	if saege:
		saege.queue_free()
	saege = Node3D.new()
	main.add_child(saege)
	saege.global_position = (o1 + o2) * 0.5 + Vector3(0, 0.95, 0)
	var d := (o2 - o1).normalized()
	saege.rotation.y = atan2(-d.z, d.x)
	fk.teil(saege, NEU, "ZweiSaege", Vector3.ZERO).scale.x = (o1.distance_to(o2) - 0.75) / 2.4
	ton("klack", saege.global_position, -2.0)


@rpc("authority", "call_local", "reliable")
func los_fx(a: int, b: int) -> void:
	phase = "saegen"
	uhr = 0.0
	paar = [a, b]
	gut = 0
	letzter = -1
	_stell(1)
	if headless:
		return
	for e in 2:
		if paar[e] > 0:
			pose_an(paar[e], VOR_S + ZUEGE * TAKT + 1.0, _zieh_pose.bind(e))
	if b == -1:
		var zu := orte[0] - orte[1] as Vector3
		benno = FIG.bauen(main, main, "affe", orte[1], atan2(-zu.x, -zu.z), 0, "Hut_saeger")
		main.chips(orte[1] + Vector3(0, 0.6, 0), Color(0.35, 0.6, 0.25), 12)
		sagt(benno, 1.5, "Ich ziehe, du ziehst!", 2.4)


## Der eigene Spieler stellt sich an sein Ende
func _stell(e: int) -> void:
	if int(paar[e]) == ich_id() and main.local_player:
		var lp = main.local_player
		lp.global_position = Vector3(orte[e].x, lp.global_position.y, orte[e].z)
		var zu: Vector3 = orte[1 - e] - orte[e]
		lp.yaw = atan2(-zu.x, -zu.z)


## Blatt-Stellung: -1 = ganz bei Ende 0, 1 = ganz bei Ende 1
func blatt() -> float:
	if phase != "saegen" or uhr < VOR_S - TAKT * 0.5:
		return 0.0
	return -cos((uhr - VOR_S) / TAKT * PI)


func _zieh_pose(p: Node3D, _t: float, e: int) -> void:
	if phase != "saegen" or paar[e] != p.peer_id:
		fk.team.quatsch.tun.erase(p.peer_id)
		return
	var zug := blatt() * (1.0 if e == 1 else -1.0)  # 1 = das Blatt ist bei mir
	p.arm_l.rotation = Vector3(1.35 - zug * 0.45, 0, 0.12)
	p.arm_r.rotation = Vector3(1.35 - zug * 0.45, 0, -0.12)
	p.model.rotation.x = 0.16 * zug


@rpc("authority", "call_local", "reliable")
func zug_fx(k: int, traf: bool) -> void:
	gut += int(traf)
	if headless or saege == null:
		return
	var o := mitte + (saege.global_position - mitte) * 0.8
	if traf:
		main.play_sfx("saege_zug", o, 0.0, 0.92 + 0.04 * (k % 4))
		main.chips(o, Color(0.95, 0.8, 0.5), 12)
	else:
		main.play_sfx("creak", o, -4.0, 1.5)
	if dran(k) != paar.find(ich_id()) or paar[dran(k)] == ich_id():
		zeig = "Guter Zug!" if traf else "Verhakt!"
		zeig_t = 0.7


@rpc("authority", "call_local", "reliable")
func aus_fx(ms: int, ok: bool) -> void:
	phase = ""
	stumpf_bis = Time.get_ticks_msec() + ms
	var dabei := ich_id() in paar
	if headless:
		return
	if saege:
		if ok:
			ton("fanfare", saege.global_position, -2.0)
			main.confetti_at(saege.global_position + Vector3(0, 0.6, 0))
		saege.queue_free()
		saege = null
	if not benno.is_empty():
		weg([benno])
		benno = {}
	if dabei and ms > 0:
		main.notify_local("Der Riese fällt! Die Säge wird jetzt vier Minuten lang geschärft." if ok else "Die Säge klemmt. Zieht genau im Takt und versucht es gleich noch einmal.")


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty():
		return
	uhr += delta
	zeig_t -= delta
	if multiplayer.is_server():
		_host()
	if headless:
		return
	schau_zeigen(phase != "" and ich_id() in paar, 700.0, 150.0)
	if saege == null:
		return
	var d := (orte[1] - orte[0] as Vector3).normalized()
	var rein := (mitte - (orte[0] + orte[1]) * 0.5 as Vector3) * 0.7 * float(gut) / GUT  # so tief ist der Schnitt schon
	saege.global_position = (orte[0] + orte[1]) * 0.5 + Vector3(0, 0.95, 0) + d * blatt() * 0.3 + rein
	if not benno.is_empty():
		var zug := blatt()
		benno.arm_l.rotation = Vector3(1.6 - zug * 0.5, 0, -0.1)
		benno.arm_r.rotation = Vector3(1.6 - zug * 0.5, 0, 0.1)
		benno.k.rotation.x = zug * 0.3
		benno.kopf.rotation.y = sin(uhr * 2.0) * 0.2


func taste() -> String:
	return "Ziehen!" if phase == "saegen" and ich_id() in paar else ""


func druck(an: bool) -> void:
	if not an:
		return
	var z := zug_bei(uhr, paar.find(ich_id()))
	if int(z[0]) >= ZUEGE or int(z[0]) == letzter:
		return
	letzter = z[0]
	req_zug.rpc_id(1, letzter, float(z[1]) < FENSTER)


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var m := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	if phase == "warte":
		schrift(c, tr("Wer nimmt das andere Ende der Säge?"), Vector2(0, 60), 24, gold, g.x, m)
		schrift(c, tr("Sonst hilft Säge-Affe Benno. Noch %d Sekunden.") % maxi(0, ceili(WARTE_S - uhr)), Vector2(0, 104), 19, creme, g.x, m)
		return
	var e := paar.find(ich_id())
	schrift(c, tr(zeig) if zeig_t > 0.0 else tr("Zieh, wenn der helle Punkt in der Mitte ist!"), Vector2(0, 36), 22, gold, g.x, m)
	var y := 78.0
	c.draw_line(Vector2(40, y), Vector2(g.x - 40, y), Color(0.3, 0.2, 0.12), 8.0)
	c.draw_circle(Vector2(g.x * 0.5, y), 30.0, Color(0.45, 0.8, 0.38, 0.35))
	c.draw_arc(Vector2(g.x * 0.5, y), 30.0, 0, TAU, 32, Color(0.6, 0.95, 0.5), 4.0)
	for k in ZUEGE:  # eigene Züge hell und groß, die vom anderen klein
		var x := g.x * 0.5 + (VOR_S + k * TAKT - uhr) * 150.0
		if x < 44.0 or x > g.x - 44.0:
			continue
		var mein := dran(k) == e
		c.draw_circle(Vector2(x, y), 17.0 if mein else 9.0, Color(1, 0.86, 0.35) if mein else Color(0.62, 0.5, 0.38))
	schrift(c, tr("Gute Züge: %d von %d") % [gut, GUT], Vector2(0, 136), 19, creme, g.x, m)


# ---------------------------------------------------------------- [E] am Baum

func target(_p: Vector3) -> Array:
	var lp = main.local_player
	if headless or lp == null or not offen() or Time.get_ticks_msec() < stumpf_bis or phase == "saegen":
		return []
	if phase == "warte":
		return ["saege", baum] if not ich_id() in paar and fk.schaut(saege.global_position, 6.0, 0.6) else []
	var key := str(main.aim_info.get("key", ""))
	if key.length() < 2 or key[0] != "t" or not main.aim_info.get("near", false):
		return []
	var b := key.substr(1).to_int()
	var i := info(b)
	if i.is_empty() or not i.alive or i.locked:
		return []
	var m: Vector3 = main._flat(i.pos)
	var ran: Vector3 = (main._flat(lp.global_position) - m).normalized() * float(i.r)
	return ["saege", b] if fk.schaut(m + ran + Vector3(0, 1.3, 0), 5.0, 0.6) else []


func prompt(t: Array) -> String:
	if t[0] == "takt":
		return ""
	return "[E] Das andere Ende der Säge nehmen" if phase == "warte" else "[E] Säge für zwei ansetzen"


func use(t: Array) -> void:
	if t.size() > 1:
		req_ran.rpc_id(1, t[1])


func selbsttest() -> Array:
	var f := []
	probe = true
	if zug_bei(VOR_S + TAKT * 2 + 0.1, 0)[0] != 2 or zug_bei(VOR_S + TAKT * 3 + 0.1, 0)[0] != 4 or zug_bei(VOR_S, 1)[0] != 1 or zug_bei(0.0, 0)[0] != 0:
		f.append("zweisaege Takt %s" % [[zug_bei(VOR_S + TAKT * 2 + 0.1, 0), zug_bei(VOR_S + TAKT * 3 + 0.1, 0), zug_bei(VOR_S, 1)]])
	var idx := -1
	for i in main.t_size.size():
		if main.t_size[i] == 2 and main.t_zone[i] == 1 and main.t_state[i] == 0 and not _plaetze(main.tree_info(i), main.tree_pos(i) + Vector3(3, 0, 0), i).is_empty():
			idx = i
			break
	if idx < 0:
		probe = false
		return f + ["zweisaege: kein Riese in Zone 1"]
	var lp = main.local_player
	var war: Vector3 = lp.global_position
	var geld: float = main.money
	for runde in 2:  # erst daneben, dann im Takt
		stumpf_bis = 0
		lp.global_position = main.tree_pos(idx) + Vector3(main.tree_r(idx) + 2.0, 0.2, 0)
		req_ran(idx)
		if phase != "warte":
			f.append("zweisaege setzt nicht an")
			break
		uhr = WARTE_S + 1.0
		_host()
		for k in ZUEGE:
			uhr = VOR_S + k * TAKT + 0.02
			if dran(k) == 0:
				req_zug(k, runde == 1)
			else:
				_zaehl(k, true)
		uhr = 99.0
		_host()
		if (main.t_state[idx] == 0) == (runde == 1):
			f.append("zweisaege: Runde %d, Baum steht %s, gute Züge %d" % [runde, main.t_state[idx] == 0, gut])
	aus_fx(0, false)
	stumpf_bis = 0
	main.money = geld
	lp.global_position = war
	probe = false
	return f


func posen() -> void:
	main.shot_posen.append(["zweisaege", func():
		main.day_time = 0.45
		var idx := -1
		for i in main.t_size.size():
			if main.t_size[i] == 2 and main.t_zone[i] == 2 and main.t_state[i] == 0 and not _plaetze(main.tree_info(i), main.tree_pos(i) + Vector3(3, 0, 0), i).is_empty() and main._trees_near(main.tree_pos(i), 7.0).size() < 3:
				idx = i
				break
		var o := _plaetze(main.tree_info(idx), main.tree_pos(idx) + Vector3(3, 0, 0), idx)
		var quer := ((o[0] + o[1]) * 0.5 - main.tree_pos(idx) as Vector3).normalized()
		main._pose((o[0] + o[1]) * 0.5 + quer * 2.0, main.tree_pos(idx), 0.0)
		warte_fx(idx, ich_id(), o[0], o[1], main.tree_pos(idx), main.tree_r(idx))
		los_fx(ich_id(), -1)
		uhr = VOR_S + TAKT * 4.0
		gut = 4
		await get_tree().create_timer(0.9).timeout])
	main.shot_posen.append(["zweisaege_nah", func():
		main.local_player.global_position = orte[0]
		var d := (orte[1] - orte[0] as Vector3).normalized()
		var q := (((orte[0] + orte[1]) * 0.5 - mitte) as Vector3).normalized()
		bildkamera((orte[0] + orte[1]) * 0.5 + q * 5.0 - d * 0.8 + Vector3(0, 2.0, 0), mitte + Vector3(0, 0.9, 0))
		await get_tree().create_timer(1.1).timeout])
	main.shot_posen.append(["zweisaege_ende", func(): bildkamera(Vector3.ZERO, Vector3.ZERO, true)])
