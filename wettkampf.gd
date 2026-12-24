extends Node
## Update 170 Holzfäller-Wettkampf auf der Festwiese (festwiese.gd), alle paar Tage: Stamm sägen, Baum hochklettern, auf dem Stamm balancieren.
## Alles mit einem Knopf. Je Station 0 bis 100 Punkte, die beste zählt. Gegen Hannes, den Affen Bobo, Kasimir von Span und alle Freunde.
## - Sägen: drücken, wenn die Säge ganz außen ist. - Klettern: warten, bis der Griff sitzt, dann drücken. Zu früh rutscht man.
## - Balancieren: halten lehnt nach rechts, loslassen nach links. Wer kippt, landet im Matsch.
## Gerechnet wird beim Spieler, der Host prüft Zeit und Bereich. Wer alle drei hat, bekommt seinen Platz und einmal am Tag einen Preis.

const FIG := preload("res://figuren.gd")
const G := "festwiese"
const BOCK := Vector3(4.3, 0, 0.6)
const MAST := Vector3(0, 0, 4.4)
const BALK := Vector3(-4.2, 0, 1.0)
const PODEST := Vector3(0, 0, -1.6)
const ORTE := [BOCK, MAST, BALK]
const NAMEN := ["Sägen", "Klettern", "Balancieren"]
const TASTEN := ["Zug!", "Greifen", "Rechts"]
const HILFE := ["Drück, wenn die Säge ganz außen ist", "Drück, wenn der Griff sitzt", "Halten lehnt nach rechts, loslassen nach links"]
const ZUEGE := 12
const SAEGE_W := 3.4
const HOCH := 6.0
const GRIFF_M := 0.5
const GRIFF_S := 0.55           # so lange dauert es, bis der nächste Griff sitzt
const BALK_S := 12.0
const MIN_S := [6.0, 5.0, 0.8]
const MAX_S := 45.0
const GEGNER := ["Hannes", "Bobo", "Kasimir von Span"]
const PREIS := [["feuerwerk", 1, 8.0], ["kokos", 3, 5.0], ["banane", 3, 3.0]]

var main: Node
var fk: Node
var f: Node
var node: Node3D
var wer := [0, 0, 0]          # wer spielt gerade an welcher Station (Nummer)
var seit := [0.0, 0.0, 0.0]
var l := {}                   # mein Lauf {d, u, n, s, ...}
var koll: StaticBody3D
var saege: Node3D
var scheibe: Node3D
var glocke: Node3D
var glocke_t := 9.0
var zug_n := 0
var saege_x := 0.0
var fans: Array = []
var pokal: Node3D
var spruch_t := 6.0


func ich_dran() -> bool:
	return not l.is_empty()


func stand() -> Dictionary:
	var w: Dictionary = f.fest().get("w", {})
	return w if int(w.get("tag", -1)) == f.tag() else {"tag": f.tag(), "p": {}, "fertig": []}


## Was die drei Gegner heute schaffen: jeden Tag anders, aber bei allen gleich
func gegner(i: int, tag: int = -1) -> Array:
	var z := RandomNumberGenerator.new()
	z.seed = (tag if tag >= 0 else f.tag()) * 31 + i * 7 + 5
	return range(3).map(func(d): return z.randi_range([42, 25, 58][i], [78, 92, 90][i]) if i != 1 or d != 1 else z.randi_range(80, 98))   # Affen klettern gut


func summe(p: Array) -> int:
	return p.reduce(func(a, b): return a + maxi(0, int(b)), 0)


## [[Name, Punkte zusammen, fertig?], ...] vom Besten zum Letzten
func rang() -> Array:
	var r := []
	for i in GEGNER.size():
		r.append([GEGNER[i], summe(gegner(i))])
	var p: Dictionary = stand().p
	for n in p:
		r.append([n, summe(p[n])])
	r.sort_custom(func(a, b): return a[1] > b[1])
	return r


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_start(d: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and d in [0, 1, 2] and f.heute() == "wett" and f.da(s, 14.0) and wer[d] == 0 and not s in wer:
		start_fx.rpc(d, s)


@rpc("any_peer", "call_local", "reliable")
func req_ab() -> void:
	var d: int = wer.find(main._sender())
	if multiplayer.is_server() and d >= 0:
		aus_fx.rpc(d, -1, "")


@rpc("any_peer", "call_local", "reliable")
func req_fertig(punkte: int) -> void:
	if multiplayer.is_server():
		fertig(main._sender(), punkte)


func fertig(s: int, punkte: int) -> void:
	var d := wer.find(s)
	if d < 0:
		return
	punkte = clampi(punkte, 0, 100) if float(seit[d]) > MIN_S[d] * 0.8 else 0
	var w := stand().duplicate(true)
	var n: String = main._pname(s)
	var p: Array = w.p.get(n, [-1, -1, -1])
	p[d] = maxi(int(p[d]), punkte)
	w.p[n] = p
	var fe: Dictionary = f.fest().duplicate(true)
	fe["w"] = w
	main.prog["fest170"] = fe
	aus_fx.rpc(d, punkte, n)
	if not -1 in p and not n in w.fertig:
		w.fertig.append(n)
		var platz: int = rang().map(func(x): return x[0]).find(n) + 1
		var pr: Array = PREIS[mini(platz, 3) - 1]
		var g: float = fk.preis(pr[2])
		print("MP wettkampf.gd:121 ", main.money)
		main.money += g
		main._give(s, pr[0], pr[1])
		main._tell(s, "Dein Preis: %s und %s." % [main.fmt(g), main.ITEMS[pr[0]].name])
		if platz == 1:
			var si: Dictionary = fe.get_or_add("siege", {})
			si[n] = int(si.get(n, 0)) + 1
		sieger_fx.rpc(n, platz)
	main.sync_prog.rpc(main.prog)


func host(delta: float) -> void:
	for d in 3:
		if wer[d] == 0:
			continue
		seit[d] = float(seit[d]) + delta
		if main._player(wer[d]) == null or seit[d] > MAX_S + 5.0 or f.heute() != "wett":
			aus_fx.rpc(d, -1, "")


# ---------------------------------------------------------------- Zu sehen bei allen

@rpc("authority", "call_local", "reliable")
func start_fx(d: int, p: int) -> void:
	wer[d] = p
	seit[d] = 0.0
	if d == 0:
		zug_n = 0
	if p != main._my_id():
		return
	l = {"d": d, "u": -1.8, "n": 0, "s": 0.0, "x": 0.0, "v": 0.0, "h": 0.0, "t": 0.0, "alt": -1, "an": false, "wort": "", "wort_t": 0.0}
	if f.headless:
		return
	main.open_overlay("")
	var lp = main.local_player
	lp.riding = false
	lp.yaw = f.node.global_rotation.y + [-PI / 2, PI, PI][d]
	main.play_sfx("pfiff", f.welt(ORTE[d]))


@rpc("authority", "call_local", "reliable")
func aus_fx(d: int, punkte: int, n: String) -> void:
	if wer[d] == main._my_id():
		l = {}
		if not f.headless:
			main.local_player.global_position = f.welt(ORTE[d] + Vector3([-1.6, 0.0, 0.0][d], 0.1, [0.0, -1.8, -3.2][d]))
	wer[d] = 0
	if f.headless or node == null or punkte < 0 or not fk.nah(f.node, 40.0):
		return
	main.float_text(f.welt(ORTE[d] + Vector3(0, 2.6, 0)), tr("%s: %d Punkte") % [n, punkte], Color(1, 0.88, 0.45), 80)
	main.play_sfx("applaus" if punkte > 50 else "kicher", f.welt(ORTE[d]))
	for x in fans:
		x["freut"] = 2.5


@rpc("authority", "call_local", "reliable")
func sieger_fx(n: String, platz: int) -> void:
	if f.headless or node == null or not fk.nah(f.node, 60.0):
		return
	main.show_banner(tr("%s: PLATZ %d") % [n.to_upper(), platz], ["Bester Holzfäller des Tages! Kasimir schmollt.", "Ganz knapp! Das Treppchen passt trotzdem.", "Ein Platz auf dem Treppchen. Schön hier oben!"][platz - 1] if platz <= 3 else "Dabei sein ist alles. Und du warst sehr dabei.")
	main.play_sfx("fanfare", f.welt(PODEST))
	main.confetti_at(f.welt(PODEST + Vector3(0, 2, 0)))


@rpc("any_peer", "call_local", "unreliable")
func zug_fx(d: int, gut: bool) -> void:
	if d < 0 or d >= wer.size() or wer[d] != main._sender() or f.headless or node == null:
		return
	if d == 0:
		zug_n += 1
		main.chips(f.welt(BOCK + Vector3(0, 0.9, -0.85)), Color(0.9, 0.72, 0.45), 14 if gut else 5)
		main.play_sfx("saege_zug", f.welt(BOCK), 0.0 if gut else -6.0, 1.0 if gut else 0.8)
	elif gut:
		glocke_t = 0.0
		main.play_sfx("glocke", f.welt(MAST + Vector3(0, 6, 0)), 2.0, 1.3)


# ---------------------------------------------------------------- Mein Lauf

func _process(delta: float) -> void:
	if l.is_empty():
		return
	l.u = float(l.u) + delta
	l.wort_t = maxf(0.0, float(l.wort_t) - delta)
	if float(l.u) < 0.0:
		return
	if float(l.u) > MAX_S:
		_ende(0)
		return
	match int(l.d):
		0:
			if int(l.alt) >= ZUEGE - 1 or int(float(l.u) * SAEGE_W / PI) >= ZUEGE + 1:
				_ende(roundi(100.0 * float(l.s) / ZUEGE))
		1:
			l.t = float(l.t) + delta
			if float(l.h) >= HOCH:
				zug_fx.rpc(1, true)
				_ende(klettern_punkte(l.u))
		2:
			l.v = float(l.v) + (2.4 * float(l.x) + (1.9 if l.an else -1.9) + 0.5 * sin(float(l.u) * 2.3)) * delta
			l.x = float(l.x) + float(l.v) * delta
			l.s = float(l.s) + delta * (1.0 - minf(1.0, absf(l.x)))
			if absf(l.x) > 1.0:
				main.play_sfx("platsch", f.welt(BALK))
				main.chips(f.welt(steht()), Color(0.4, 0.28, 0.16), 30)
				_ende(balance_punkte(l.u, l.s))
			elif float(l.u) >= BALK_S:
				_ende(balance_punkte(BALK_S, l.s))


static func klettern_punkte(sek: float) -> int:
	return clampi(roundi(remap(sek, 7.0, 24.0, 100.0, 10.0)), 10, 100)


## 60 für die Strecke, 40 dafür, wie gerade man stand
static func balance_punkte(sek: float, gerade: float) -> int:
	return clampi(roundi(60.0 * sek / BALK_S + 40.0 * gerade / BALK_S), 0, 100)


func _ende(punkte: int) -> void:
	l.u = -99.0   # nur einmal melden, der Host räumt auf
	req_fertig.rpc_id(1, punkte)


func taste() -> String:
	return TASTEN[int(l.d)]


func druck(an: bool) -> void:
	if l.is_empty() or float(l.u) < 0.0:
		return
	match int(l.d):
		0:
			if an:
				var w := float(l.u) * SAEGE_W / PI - 0.5     # ganze Zahl = die Säge steht ganz außen
				var n := roundi(w)
				if n < 0 or n <= int(l.alt):
					return
				l.alt = n
				var q := clampf(1.25 - absf(w - n) * 3.2, 0.0, 1.0)
				l.s = float(l.s) + q
				_wort("Ritsch!" if q > 0.7 else "Quietsch!", q > 0.7)
				zug_fx.rpc(0, q > 0.7)
		1:
			if an:
				var r := float(l.t) / GRIFF_S
				l.t = 0.0
				if r < 0.8:
					l.h = maxf(0.0, float(l.h) - 0.35)
					_wort("Rutsch!", false)
					main.play_sfx("quiek", f.welt(steht()), -4.0)
				else:
					l.h = float(l.h) + GRIFF_M * (1.25 if r < 1.35 else 0.9)
					l.n = int(l.n) + 1
					_wort("Hopp!", true)
					main.play_sfx("step_holz", f.welt(steht()), 0.0, 1.0 + float(l.h) * 0.08)
		2:
			l.an = an


func _wort(t: String, gut: bool) -> void:
	l.wort = t
	l.wort_t = 0.5
	l["gut"] = gut


func steht() -> Vector3:
	match int(l.d) if not l.is_empty() else -1:
		0:
			return BOCK + Vector3(-1.45, 0.05, -0.85)
		1:
			return MAST + Vector3(0, 0.1 + minf(HOCH - 0.8, float(l.h) * (HOCH - 0.8) / HOCH), -0.62)
		2:
			return BALK + Vector3(0, 0.96, lerpf(-2.3, 2.3, clampf(float(l.u) / BALK_S, 0.0, 1.0)))
	return Vector3.ZERO


func malen(c: Control, g: Vector2, k: Node) -> void:
	k.brett(c, Rect2(Vector2.ZERO, g))
	var d := int(l.d)
	k.schrift(c, tr(NAMEN[d]) if float(l.wort_t) <= 0.0 else tr(l.wort), Vector2(0, 34), 26, Color(1, 0.9, 0.6) if float(l.wort_t) <= 0.0 or l.get("gut", true) else Color(1, 0.6, 0.45), g.x, HORIZONTAL_ALIGNMENT_CENTER)
	var r := Rect2(40, 58, g.x - 80, 30)
	c.draw_rect(r, Color(0.3, 0.19, 0.1))
	var u := maxf(0.0, float(l.u))
	var gruen := Color(0.45, 0.75, 0.35)
	var zeiger := 0.5
	match d:
		0:
			c.draw_rect(Rect2(r.position, Vector2(r.size.x * 0.1, r.size.y)), gruen)
			c.draw_rect(Rect2(r.position.x + r.size.x * 0.9, r.position.y, r.size.x * 0.1, r.size.y), gruen)
			zeiger = 0.5 + 0.5 * sin(u * SAEGE_W)
		1:
			c.draw_rect(Rect2(r.position.x + r.size.x * 0.5, r.position.y, r.size.x * 0.34, r.size.y), gruen)
			zeiger = clampf(float(l.t) / GRIFF_S / 1.6, 0.0, 1.0)
		2:
			c.draw_rect(Rect2(r.position.x + r.size.x * 0.3, r.position.y, r.size.x * 0.4, r.size.y), gruen)
			zeiger = 0.5 + 0.5 * clampf(float(l.x), -1.0, 1.0)
	var x := r.position.x + r.size.x * zeiger
	c.draw_rect(Rect2(x - 5, r.position.y - 8, 10, r.size.y + 16), Color(1, 0.97, 0.9))
	c.draw_rect(Rect2(x - 5, r.position.y - 8, 10, r.size.y + 16), Color(0.2, 0.1, 0.04), false, 2.0)
	var weit: float = [float(int(l.alt) + 1) / ZUEGE, float(l.h) / HOCH, u / BALK_S][d]
	c.draw_rect(Rect2(40, 98, g.x - 80, 8), Color(0.3, 0.19, 0.1))
	c.draw_rect(Rect2(40, 98, (g.x - 80) * clampf(weit, 0.0, 1.0), 8), Color(1.0, 0.83, 0.3))
	k.schrift(c, tr(HILFE[d]), Vector2(0, 134), 18, Color(1, 0.95, 0.85), g.x, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- Bauen und Bild

func bauen(n: Node3D) -> void:
	node = Node3D.new()
	n.add_child(node)
	fk.teil(node, G, "WettBock", BOCK)
	saege = fk.teil(node, G, "WettSaege", BOCK + Vector3(0, 1.2, -0.85))
	scheibe = fk.teil(node, G, "WettScheibe", BOCK + Vector3(0, 0.92, -1.26))
	fk.teil(node, G, "WettMast", MAST)
	glocke = fk.teil(node, G, "WettGlocke", MAST + Vector3(0, 6.3, -0.6))
	fk.teil(node, G, "WettBalance", BALK)
	fk.teil(node, "bauwerk", "Podest", PODEST)
	pokal = fk.teil(node, "bauwerk", "Pokal", PODEST + Vector3(0, 1.04, 0))
	fans = [FIG.bauen(main, node, "holz", Vector3(2.0, 0, 2.2), -1.0, 6, "Hut_faeller"), FIG.bauen(main, node, "affe", Vector3(-1.7, 0, 3.0), 0.9, 0, "Hut_saeger")]
	fans.append(fk.rivale.figur_bauen(node, Vector3(-2.0, 0, -4.4), PI * 0.1))
	for i in 3:
		fans[i]["blase"] = fk.blase(fans[i].n, [2.1, 1.6, 2.35][i])
	koll = fk.kollision(node, [[Vector3(0.7, 1.2, 2.3), BOCK + Vector3(0, 0.6, -0.15)], [Vector3(0.6, 6.5, 0.6), MAST + Vector3(0, 3.2, 0)], [Vector3(0.5, 0.9, 5.0), BALK + Vector3(0, 0.45, 0)],
		[Vector3(3.8, 0.7, 1.5), PODEST + Vector3(0, 0.35, 0)]])


func zeigen(an: bool) -> void:
	node.visible = an
	for c in koll.get_children():
		c.set_deferred("disabled", not an)


func nah(delta: float) -> void:
	var t: float = f.t()
	var dran: bool = wer[0] != 0
	saege_x = lerpf(saege_x, (0.42 * (1.0 if zug_n % 2 == 0 else -1.0)) if dran else 0.0, minf(1.0, delta * 9.0))
	saege.position = BOCK + Vector3(saege_x, 1.28 - 0.5 * minf(1.0, zug_n / float(ZUEGE)), -0.85)
	scheibe.rotation.x = -0.25 * float(zug_n >= ZUEGE)
	glocke_t += delta
	glocke.rotation.x = sin(glocke_t * 16.0) * 0.7 * exp(-glocke_t * 1.6)
	pokal.rotation.y = t * 0.6
	for i in fans.size():
		var x: Dictionary = fans[i]
		x["freut"] = maxf(0.0, float(x.get("freut", 0.0)) - delta)
		var auf: bool = x.freut > 0.0 or (wer.any(func(w): return w != 0) and fmod(t + i * 2.0, 5.0) < 1.2)
		x.k.position.y = absf(sin(t * 8.0 + i)) * 0.14 if auf else 0.0
		x.arm_r.rotation.x = 2.6 + sin(t * 12.0 + i) * 0.4 if auf else sin(t * 1.3 + i) * 0.1
		x.arm_l.rotation.x = -sin(t * 1.3 + i) * 0.1
	spruch_t -= delta
	if spruch_t < 0.0:
		spruch_t = 13.0
		var i := randi() % 3
		fans[i].blase.text = [["Immer schön ruhig sägen!", "Ich hab heute drei Kaffee getrunken. Vier."], ["Uh uh! Oben ist die Glocke!", "Uh! Matsch ist gut für die Haut."],
			["Das Podest ist für mich. Alle drei Stufen.", "Ich falle nie. Der Boden kommt zu mir."]][i].pick_random()
		spruch_i = i
	for i in 3:
		fans[i].blase.visible = i == spruch_i and spruch_t > 9.0 and main.overlay_kind == "" and l.is_empty() and fk.nah(f.node, 14.0)


var spruch_i := 0


func pose(p: Node3D) -> void:
	var d := wer.find(p.peer_id)
	if d < 0:
		return
	var t: float = f.t()
	match d:
		0:
			p.arm_l.rotation = Vector3(1.15 + saege_x * 0.8, 0, 0.1)
			p.arm_r.rotation = Vector3(1.15 + saege_x * 0.8, 0, -0.1)
			p.model.rotation.x = -0.12 - saege_x * 0.15
		1:
			var y: float = p.global_position.y * 5.0
			p.arm_l.rotation = Vector3(2.6 + sin(y) * 0.35, 0, 0.1)
			p.arm_r.rotation = Vector3(2.6 - sin(y) * 0.35, 0, -0.1)
		2:
			var x: float = float(l.x) if p.peer_id == main._my_id() and not l.is_empty() else sin(t * 2.0) * 0.4
			p.arm_l.rotation = Vector3(0.1, 0, -1.4 + x * 0.5)
			p.arm_r.rotation = Vector3(0.1, 0, 1.4 + x * 0.5)
			p.model.rotation.z = -x * 0.45


func tafel_text() -> String:
	var z := [tr("HOLZFÄLLER-WETTKAMPF")]
	var r := rang()
	for i in mini(r.size(), 6):
		z.append("%d.  %s   %d" % [i + 1, tr(r[i][0]), r[i][1]])
	return "\n".join(z)


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	var i: int = main.interact.bester([[f.welt(BOCK + Vector3(0, 0.95, -0.3)), 3.2, 0.82], [f.welt(MAST + Vector3(0, 1.4, 0)), 3.2, 0.82], [f.welt(BALK + Vector3(0, 0.75, -1.8)), 3.4, 0.8]])
	return ["wett", i] if i >= 0 else []


func prompt(z: Array) -> String:
	var d: int = z[1]
	if wer[d] != 0:
		return "Hier ist gerade %s dran" % main._pname(wer[d])
	var p: Array = stand().p.get(main._pname(main._my_id()), [-1, -1, -1])
	var was: String = ["[E] Um die Wette sägen", "[E] Zur Glocke hochklettern", "[E] Über den Stamm balancieren"][d]
	return was if int(p[d]) < 0 else tr(was) + tr(" (bisher %d Punkte)") % int(p[d])


func use(z: Array) -> void:
	req_start.rpc_id(1, z[1])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var e := []
	var war: Dictionary = main.inv.get(1, {}).duplicate()
	if gegner(0, 5) != gegner(0, 5) or gegner(0, 5) == gegner(0, 6):
		e.append("wettkampf Gegner")
	for i in 3:
		if gegner(i, 9).any(func(x): return x < 0 or x > 100):
			e.append("wettkampf Gegner Punkte")
	if klettern_punkte(5.0) != 100 or klettern_punkte(40.0) != 10 or balance_punkte(BALK_S, BALK_S) != 100 or balance_punkte(0.0, 0.0) != 0:
		e.append("wettkampf Punkte")
	print("MP wettkampf.gd:444 ", main.money)
	main.money = 0.0
	for d in 3:
		start_fx(d, 1)
		if l.is_empty():
			e.append("wettkampf Start")
		seit[d] = 20.0
		fertig(1, 100)
	var fe: Dictionary = f.fest()
	if rang()[0] != [main._pname(1), 300] or main.money <= 0.0 or int(fe.get("siege", {}).get(main._pname(1), 0)) != 1 or not l.is_empty() or wer != [0, 0, 0]:
		e.append("wettkampf Sieg %s %s" % [str(rang()), str(fe)])
	start_fx(1, 1)
	fertig(1, 100)      # zu schnell für einen echten Lauf, die alte Bestmarke bleibt
	if summe(stand().p[main._pname(1)]) != 300 or stand().fertig.size() != 1:
		e.append("wettkampf zweimal")
	main.inv[1] = war
	return e


func posen() -> void:
	var her := func():
		f.zwang = "wett"
		l = {}
		wer = [0, 0, 0]
		f.tafel_t = 0.0
	f.foto("t170_wettkampf", Vector3(1.6, 1.2, -11.5), Vector3(0.4, 2.4, 2.0), her, -0.02)
	f.foto("t170_wettkampf_balken", BALK + Vector3(2.6, 0.7, -4.4), BALK + Vector3(0, 1.2, 0), func():
		her.call()
		_puppe.call_deferred(), -0.1)


func _puppe() -> void:
	var p: Dictionary = FIG.bauen(main, node, "holz", BALK + Vector3(0, 0.96, -0.4), 0.0, 2, "Hut_faeller")
	p.n.rotation.z = 0.2
	p.arm_l.rotation.z = -1.3
	p.arm_r.rotation.z = 1.5
	get_tree().create_timer(3.0).timeout.connect(p.n.queue_free)
