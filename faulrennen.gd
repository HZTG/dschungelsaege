extends "res://kurspiel.gd"
## Runde 219 (Idee i34): das Faultier-Rennen. Dreizehn Meter, drei Camp-Tage, drei Faultiere. Man kann jederzeit nachsehen, und je näher das Ziel kommt,
## desto nervöser werden alle: die Leute auf der Tribüne, die Schnecke am Mikrofon und man selbst. Wer ein Faultier anfeuert, wird sein Trainer.
## Einmal am Camp-Tag darf jeder rufen: das eigene Faultier anfeuern oder einem anderen etwas Müdes zuflüstern.
## Der Ort eines Faultiers folgt nur aus der Uhr (strecke()), darum läuft das Rennen weiter, wenn niemand da ist.
## Stand: prog.kur.rennen {t: Startzeit in Tagen, s: Saat, x: [Zentimeter dazu], wer: {Name: Faultier}, tag: zuletzt gemeldet, sieg: 1 bis 3, 0 = läuft noch}, prog.kur.trainer {Name: Siege}

const LANG := 13.0
const TAGE := 3.0
const NAMEN := ["Blitz", "Rakete", "Herbert"]
const FARBE := [Color(0.88, 0.28, 0.24), Color(0.25, 0.56, 0.84), Color(0.96, 0.71, 0.23)]
const START_X := -6.4
const MAX_X := 40.0            # höchstens so viele Zentimeter durch Rufen
const JUBEL := ["Es zuckt mit dem Ohr. Das war ein SPRINT!", "Es hat dich gehört! Es blinzelt! Schneller geht es nicht!", "Es macht einen Schritt! EINEN GANZEN!"]
const MUEDE := ["Es dreht sich zu dir um und lächelt. Dabei rutscht es zurück.", "Es denkt über deine Worte nach. Im Liegen.", "Es sagt: Was? Dann vergisst es, wohin es wollte."]
const FLUESTER := ["Du flüsterst: Schau mal, eine Wolke. Es schaut. Lange.", "Du erzählst ihm vom Mittagsschlaf. Es nickt. Es nickt ein."]
const REPORTER := ["Und %s hebt den Arm! DEN ARM!", "%s führt! Meine Damen und Herren, ich brauche ein Glas Wasser!", "Es wird schnell! Ich habe eben eine Bewegung gesehen! Bei %s!", "%s hat geblinzelt! Ist das erlaubt?", "Ich moderiere seit gestern früh, und %s hat gerade ausgeatmet!"]
const NERVOES := ["ICH HALTE DAS NICHT AUS! %s! ZENTIMETER!", "Weckt eure Kinder! Ruft die Feuerwehr! %s ist gleich da! Also, heute noch!", "Mein Haus zittert, und ich WOHNE darin! %s!"]

var tiere_: Array = []
var fans: Array = []
var schnecke := {}
var tafel_: Label3D
var nummern: Array = []
var takt := 0.0
var satz_t := 6.0
var herz_t := 0.0
var los_t := -99.0
var pokal: Node3D


func _init() -> void:
	super()
	ort = Vector3(0, 0, 5)
	weit = 9.0
	titel = "Faultier-Rennen"


func jetzt() -> float:
	return main.draussen.klima.tage() + float(main.day_time)


func r() -> Dictionary:
	return weiss("rennen", {})


func laeuft() -> bool:
	return r().has("t") and int(r().get("sieg", 0)) == 0


## Meter von Faultier i nach t Tagen. extra in Zentimetern. Es bleibt nie ganz stehen, aber man muss genau hinsehen
static func strecke(i: int, t: float, saat: int, extra: float) -> float:
	var u := clampf(t / TAGE, 0.0, 1.2)
	var wackel := 0.34 * sin(minf(u, 1.0) * PI) * sin(saat * 0.37 + i * 2.1 + u * 8.0)
	var eigen := 0.05 * sin(saat * 1.3 + i * 4.7)
	return maxf(0.0, LANG * u + wackel + (eigen + extra / 100.0) * minf(1.0, u * 4.0))


func ort_von(i: int) -> float:
	var x := r()
	if not x.has("t"):
		return 0.0
	return minf(strecke(i, jetzt() - float(x.t), int(x.s), float(x.x[i])), LANG + 0.02)


## Nummern der Reihe nach, der Erste vorn
func reihe() -> Array:
	var x := r()
	var l := range(3)
	if x.has("t"):   # ohne die Ziellinie: auch wenn die Nacht übersprungen wurde und schon alle da sind, gewinnt der Schnellste
		l.sort_custom(func(a, b): return strecke(a, jetzt() - float(x.t), int(x.s), float(x.x[a])) > strecke(b, jetzt() - float(x.t), int(x.s), float(x.x[b])))
	return l


func aufbau() -> void:
	modell("k_bahn")
	modell("k_tribuene", Vector3(0, 0, -5.9), node, 1.0, PI)   # Stufen steigen nach hinten an, man schaut nach +Z
	fk.kollision(node, [[Vector3(7.0, 1.1, 2.4), Vector3(0, 0.55, -7.2)]])
	for x in [-6.6, 6.8]:
		for seite in [-1.0, 1.0]:
			fk.schild(node, tr("START") if x < 0.0 else tr("ZIEL"), Vector3(x + 0.1 * seite, 3.0, 0), 120, Color(1, 0.97, 0.88), PI * 0.5 * seite)
	tafel_ = tafel_schild(Vector3(-8.6, 0, 1.6), PI + 0.7)
	pokal = modell("k_pokal", Vector3(8.4, 0, 0), node, 1.4)
	tiere_ = []
	fans = []
	nummern = []
	if headless:
		return
	for i in 3:
		var f := tier("faultier", Vector3(START_X, 0.45, (i - 1) * 1.67), -PI * 0.5, 1.25)
		f.k.rotation.x = -PI * 0.5   # auf allen vieren
		f.k.position = Vector3(0, 0.12, 0.7)
		f.kopf.rotation.x = PI * 0.42
		var nr_ := modell("k_nummer", Vector3(0, 0.55, 0.34), f.k, 1.0)
		nr_.rotation.x = PI * 0.5
		var l: Label3D = fk.schild(nr_, str(i + 1), Vector3(0, 0.02, 0), 90, FARBE[i], 0.0)
		l.rotation = Vector3(-PI * 0.5, 0, 0)
		var nm: Label3D = fk.schild(node, NAMEN[i], Vector3(START_X - 0.7, 0.13, (i - 1) * 1.67), 70, Color(1, 0.97, 0.88), 0.0)
		nm.rotation = Vector3(-PI * 0.5, PI, 0)
		tiere_.append(f)
	for g in [["affe", -2.6, 0], ["frosch", -1.1, 1], ["pingu", 0.4, 0], ["affe", 1.7, 1], ["frosch", 2.9, 0]]:
		var p := Vector3(g[1], 0.5 + 0.4 * g[2], -6.4 - 0.8 * g[2])
		fans.append(affe(p, PI) if g[0] == "affe" else pingu(p, PI, 0.95) if g[0] == "pingu" else tier("frosch", p, PI, 0.95))
	var sn := gelenk(Vector3(5.2, 0, -3.6))
	sn.rotation.y = PI * 0.8
	fk.teil(sn, "tiere216", "SchneckeK", Vector3.ZERO, 0.0, 1.9)
	fk.teil(sn, "tiere216", "SchneckeAugen", Vector3(0, 0.42, -0.65), 0.0, 1.9)
	fk.teil(sn, "tiere216", "SchneckenHaus2", Vector3.ZERO, 0.0, 1.9)
	modell("k_mikro", Vector3(0.1, 0.0, -1.5), sn, 1.1)
	schnecke = {"n": sn}
	_schild()


func _schild() -> void:
	if tafel_ == null or not is_instance_valid(tafel_):
		return
	var x := r()
	if not x.has("t"):
		tafel_.text = tr("FAULTIER-RENNEN\nDauert drei Tage.\nBitte Geduld und\nein Butterbrot\nmitbringen.")
		return
	if int(x.sieg) > 0:
		tafel_.text = tr("SIEGER: %s\nEs weiß es noch\nnicht. Es schläft.") % NAMEN[int(x.sieg) - 1]
		return
	var l := reihe()
	var t := jetzt() - float(x.t)
	tafel_.text = tr("TAG %d VON 3\n1. %s\n2. %s, %d cm dahinter\n3. %s, %d cm dahinter") % [clampi(int(t) + 1, 1, 3), NAMEN[l[0]], NAMEN[l[1]], int((ort_von(l[0]) - ort_von(l[1])) * 100.0), NAMEN[l[2]], int((ort_von(l[0]) - ort_von(l[2])) * 100.0)]


# ---------------------------------------------------------------- Host

func _process(delta: float) -> void:
	super(delta)
	if main == null or not main.in_game or main.prog.is_empty() or not multiplayer.is_server() or main.draussen == null:
		return
	takt -= delta
	if takt <= 0.0:
		takt = 1.0
		pruefen()


## Host, jede Sekunde: ist jemand im Ziel, hat ein neuer Renntag begonnen?
func pruefen() -> void:
	if not laeuft():
		return
	var x := r().duplicate(true)
	var t := jetzt() - float(x.t)
	if t < -0.01:   # neue Runde, die Tage zählen wieder von vorn
		x["t"] = jetzt()
		merken("rennen", x)
		return
	var l := reihe()
	if ort_von(l[0]) >= LANG:
		_ziel(l, x)
	elif int(t) > int(x.tag) and int(t) < 3:
		x["tag"] = int(t)
		merken("rennen", x)
		main._send_team(0, tr("Faultier-Rennen, Tag %d: %s führt mit %d Zentimetern. %s schläft.") % [int(t) + 1, NAMEN[l[0]], maxi(1, int((ort_von(l[0]) - ort_von(l[1])) * 100.0)), NAMEN[l[2]]])


func _ziel(l: Array, x: Dictionary) -> void:
	var cm := maxi(1, int((strecke(l[0], TAGE * 1.1, int(x.s), float(x.x[l[0]])) - strecke(l[1], TAGE * 1.1, int(x.s), float(x.x[l[1]]))) * 100.0))
	x["sieg"] = int(l[0]) + 1
	merken("rennen", x)
	var tr_: Dictionary = weiss("trainer", {}).duplicate()
	for p in main.players_node.get_children():
		var nm: String = main._pname(p.peer_id)
		if not x.wer.has(nm):
			continue
		var sieg: bool = int(x.wer[nm]) == l[0]
		if sieg:
			tr_[nm] = int(tr_.get(nm, 0)) + 1
		lohn(p.peer_id, "faulrennen", 9.0 if sieg else 3.0, "Dein Faultier hat gewonnen! Drei Tage Training, und du hast fast alles davon gestanden." if sieg else "Dein Faultier wurde nicht Erster. Es hat aber sehr schön geschlafen.", 2)
	merken("trainer", tr_)
	main._send_team(0, tr("Das Faultier-Rennen ist zu Ende! %s gewinnt mit %d Zentimetern Vorsprung. Nach drei Tagen!") % [NAMEN[l[0]], cm])
	ziel_fx.rpc(l[0])


@rpc("any_peer", "call_local", "reliable")
func req_start() -> void:
	if not multiplayer.is_server() or laeuft() or not da(main._sender()):
		return
	merken("rennen", {"t": jetzt(), "s": randi() % 1000, "x": [0, 0, 0], "wer": {}, "tag": 0, "sieg": 0})
	main._send_team(0, tr("%s hat das Faultier-Rennen gestartet. Es dauert drei Camp-Tage. Schaut ruhig mal nach!") % main._pname(main._sender()))
	start_fx.rpc()


## Einmal am Camp-Tag: das erste Mal wird man Trainer, danach heißt ein fremdes Faultier ansprechen: es müde machen
@rpc("any_peer", "call_local", "reliable")
func req_ruf(i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or i < 0 or i > 2 or not laeuft() or not da(s, 11.0):
		return
	if not fk.heute_frei(s, "faulruf", 1):
		main._tell(s, "Du hast heute schon gerufen. Es verarbeitet das noch.")
		return
	fk.heute_plus(s, "faulruf")
	var x := r().duplicate(true)
	var nm: String = main._pname(s)
	if not x.wer.has(nm):
		x.wer[nm] = i
		main._tell(s, tr("Du bist jetzt der Trainer von %s!") % NAMEN[i])
	var cm := 0
	var wie := "fluester"
	if int(x.wer[nm]) == i:
		cm = [9, 6, 4, -4][randi() % 4]
		wie = "jubel" if cm > 0 else "muede"
	else:
		cm = -5
	x.x[i] = clampf(float(x.x[i]) + cm, -MAX_X, MAX_X)
	merken("rennen", x)
	ruf_fx.rpc(s, i, cm, wie, randi() % 6)


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func start_fx() -> void:
	los_t = Time.get_ticks_msec() * 0.001
	if headless or node == null:
		return
	ton("hupe", Vector3(START_X, 1, 0), 2.0)
	main.confetti_at(welt(Vector3(START_X, 2.5, 0)))
	rede(schnecke, 2.3, "UND LOS! ... Es hat noch keiner gemerkt.", 5.0)
	get_tree().create_timer(6.0).timeout.connect(func():
		if node and not tiere_.is_empty():
			rede(tiere_[2], 1.4, "Hat da jemand gehupt?", 4.0))


@rpc("authority", "call_local", "reliable")
func ruf_fx(s: int, i: int, cm: int, wie: String, n: int) -> void:
	if headless or node == null or i < 0 or i > 2:
		return
	var p = main._player(s)
	if p:
		main.float_text(p.global_position + Vector3(0, 2.4, 0), tr("LOS, %s!") % NAMEN[i].to_upper() if wie != "fluester" else tr("Psst, %s ...") % NAMEN[i], GOLD, 60)
		p.cheer()
	ton("trillerpfeife" if wie != "fluester" else "st_gaehn", Vector3(0, 1, 0), -4.0)
	get_tree().create_timer(2.6).timeout.connect(func():   # sie brauchen eben etwas
		if node == null or tiere_.is_empty():
			return
		rede(schnecke, 2.3, {"jubel": JUBEL, "muede": MUEDE, "fluester": FLUESTER}[wie][n % (3 if wie != "fluester" else 2)], 5.0)
		main.float_text(tiere_[i].n.global_position + Vector3(0, 1.6, 0), "%+d cm" % cm, Color(0.6, 1.0, 0.5) if cm > 0 else Color(1, 0.6, 0.5), 70)
		tiere_[i]["wach"] = 3.0)


@rpc("authority", "call_local", "reliable")
func ziel_fx(i: int) -> void:
	if headless or node == null:
		return
	main.play_fanfare()
	main.confetti_at(welt(Vector3(LANG + START_X, 2.5, 0)))
	ton("applaus", Vector3(0, 1, -5), 2.0)
	rede(schnecke, 2.3, tr("%s!!! IM ZIEL!!! ICH WEINE! ES SCHLÄFT SCHON!") % NAMEN[i], 8.0)


func bild(delta: float) -> void:
	if not nah(45.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	var x := r()
	var an := laeuft()
	var sieg := int(x.get("sieg", 0)) - 1
	var u := clampf((jetzt() - float(x.get("t", 0.0))) / TAGE, 0.0, 1.0) if an else 0.0
	for i in 3:
		var f: Dictionary = tiere_[i]
		var m := ort_von(i)
		f.n.position.x = lerpf(f.n.position.x, START_X + m, minf(1.0, delta * 1.5)) if absf(f.n.position.x - START_X - m) < 1.0 else START_X + m
		f["wach"] = maxf(0.0, float(f.get("wach", 0.0)) - delta)
		var schlaeft: bool = not an or f.wach <= 0.0 and sin(t * 0.13 + i * 2.0) > 0.86
		var takt_ := t * (2.6 if f.wach > 0.0 else 0.55) + i * 1.7   # ein Schritt dauert elf Sekunden
		var weit_ := 0.0 if schlaeft else 0.5
		f.arm_l.rotation.x = 1.35 + weit_ * sin(takt_)
		f.arm_r.rotation.x = 1.35 - weit_ * sin(takt_)
		f.bein_l.rotation.x = 1.25 - weit_ * 0.7 * sin(takt_)
		f.bein_r.rotation.x = 1.25 + weit_ * 0.7 * sin(takt_)
		f.kopf.rotation = Vector3(PI * (0.16 if schlaeft else 0.42) + 0.03 * sin(t * 1.1 + i), 0.25 * sin(t * 0.2 + i) * float(not schlaeft), 0)
		f.n.position.y = 0.45 + 0.015 * sin(t * 1.3 + i) - (0.12 if schlaeft else 0.0)
	pokal.position = Vector3(8.4, 0, 0) if sieg < 0 else Vector3(START_X + LANG + 1.5, 0, (sieg - 1) * 1.67)
	var angst := smoothstep(0.35, 1.0, u)   # von Tag zu Tag zappeliger
	for i in fans.size():
		var g: Dictionary = fans[i]
		if not g.has("y0"):
			g["y0"] = g.n.position.y
		g.n.position.y = g.y0 + (0.05 + 0.35 * angst) * absf(sin(t * (2.0 + 6.0 * angst) + i * 1.3)) * float(an)
		if g.art == "pingu":
			g.n.bewegen(delta, 0.0, "freude" if angst > 0.5 else "")
		else:
			var hoch := 2.7 if fmod(t + i * 1.7, 5.0) < 1.0 + 2.5 * angst and an else 0.4
			g.arm_l.rotation.x = lerpf(g.arm_l.rotation.x, hoch + 0.3 * sin(t * 12.0), minf(1.0, delta * 8.0))
			g.arm_r.rotation.x = lerpf(g.arm_r.rotation.x, hoch - 0.3 * sin(t * 12.0), minf(1.0, delta * 8.0))
	satz_t -= delta
	if satz_t < 0.0:
		satz_t = randf_range(9.0, 14.0) * (1.0 - 0.5 * angst)
		_schild()
		if nah(12.0) and an:
			rede(schnecke, 2.3, tr((NERVOES if u > 0.8 else REPORTER).pick_random()) % NAMEN[reihe()[0]], 5.0)
		elif nah(12.0):
			rede(schnecke, 2.3, "Kein Rennen, kein Ruhm. Drückt doch mal auf die Hupe am Start!", 5.0)
	herz_t -= delta
	if u > 0.85 and an and herz_t < 0.0 and nah(9.0):
		herz_t = lerpf(1.4, 0.55, (u - 0.85) / 0.15)
		main.play_sfx("herz", null, -10.0, 0.6)


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	if node == null:
		return []
	if not laeuft():
		return ["start"] if fk.schaut(welt(Vector3(-6.6, 1.4, 0)), 6.0, 0.6) or fk.schaut(welt(Vector3(-8.6, 1.4, 1.6)), 4.5, 0.7) else []
	for i in 3:
		if fk.schaut(welt(Vector3(START_X + ort_von(i), 0.7, (i - 1) * 1.67)), 4.5, 0.86):
			return ["ruf", i]
	return []


func prompt(t: Array) -> String:
	if t[0] == "start":
		return "[E] Auf die Start-Hupe drücken"
	if not fk.heute_frei(ich_id(), "faulruf", 1):
		return tr("%s: noch %d cm bis zum Ziel") % [NAMEN[int(t[1])], maxi(1, int((LANG - ort_von(int(t[1]))) * 100.0))]
	var w: Dictionary = r().get("wer", {})
	if not w.has(fk.ich()):
		return tr("[E] %s anfeuern und Trainer werden") % NAMEN[int(t[1])]
	return tr("[E] %s anfeuern") % NAMEN[int(t[1])] if int(w[fk.ich()]) == int(t[1]) else tr("[E] %s müde machen") % NAMEN[int(t[1])]


func use(t: Array) -> void:
	if t[0] == "start":
		req_start.rpc_id(1)
	else:
		req_ruf.rpc_id(1, int(t[1]))


func selbsttest() -> Array:
	var f := []
	for saat in 40:
		for i in 3:
			var alt := -1.0
			for k in 331:
				var m := strecke(i, k * 0.01, saat * 21, -MAX_X)
				if m < alt - 0.02:
					f.append("faulrennen: %s läuft rückwärts (Saat %d, %.2f)" % [NAMEN[i], saat * 21, k * 0.01])
					return f
				alt = m
			if alt < LANG or strecke(i, 2.6, saat * 21, MAX_X) >= LANG:
				f.append("faulrennen: kommt zur falschen Zeit an")
	var alt_ := [main.prog.get("kur", {}).duplicate(true), main.money, main.day_time]
	main.prog["kur"] = {"rennen": {"t": jetzt() - 3.2, "s": 5, "x": [-MAX_X, MAX_X, -MAX_X], "wer": {fk.ich(): 1}, "tag": 2, "sieg": 0}}
	pruefen()
	if int(r().sieg) != 2 or int(weiss("trainer", {}).get(fk.ich(), 0)) != 1:
		f.append("faulrennen: Rakete gewinnt nicht %s" % [r()])
	main.prog["kur"] = alt_[0]
	main.money = alt_[1]
	return f


func posen() -> void:
	var mitten := func(t: float, sieg: int):
		main.prog["kur"] = {"rennen": {"t": jetzt() - t, "s": 5, "x": [6, 12, -8], "wer": {}, "tag": 2, "sieg": sieg + 1}}
		_schild()
		satz_t = 0.0
	bild_pose("faulrennen", Vector3(2.6, 0, 5.2), Vector3(0.6, 0, -1.0), 0.05, mitten.bind(1.55, -1), 1.2)
	bild_pose("faulrennen_ziel", Vector3(4.6, 0, 4.6), Vector3(5.6, 0, 0), 0.05, mitten.bind(2.93, -1), 1.2)
