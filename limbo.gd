extends "res://talspiel.gd"
## Runde 215 (Idee 43): Limbo unter dem fallenden Baum. Der Baum kippt ächzend um, und alle laufen darunter durch. Wer zuletzt und damit am tiefsten
## durchkommt, gewinnt. Wer zu lange wartet, liegt kurz flach wie ein Pfannkuchen. Drei Runden, jede geht schneller. Drei Affen machen immer mit.
## Der Baum fällt bei allen gleich (Saat vom Host), jeder misst sich selbst, der Host prüft nach. Stand: prog.kuller.limbo = [cm, Name]

const TEMPO := [7.5, 6.0, 4.6]          # so lange fällt er
const HOCH := 3.1
const DREH := Vector3(-4.2, 0.36, 0)    # hier liegt der Stamm auf
const TIEF := 0.24                      # darunter passt niemand mehr durch
const AFFEN := ["Bobo", "Fips", "Mango"]
const PLATT := ["Ich bin eine Briefmarke.", "Hat jemand den Boden angehoben?", "Aua. Ich meine: Olé!", "Jetzt passe ich unter jede Tür."]
const TOLL := ["Olé!", "Mein Bauch hat gebremst!", "Tiefer als Opas Lieblings-Sessel!", "So geht das, Leute!"]

var stamm: Node3D
var affen: Array = []
var schild_: Label3D
var alt_z := 0.0
var durch := false             # in dieser Runde schon versucht
var ergebnis := 0              # cm, -1 = platt
var best := {}                 # Host: Name -> cm
var krach := false


func _init() -> void:
	ort = Vector3(22, 0, 15)
	ort_ry = -0.5
	weit = 10.0
	platz = 8
	titel = "Limbo unter dem fallenden Baum"


## Höhe über dem Boden in der Mitte vom Tor. Er ruckt: mal hält er kurz, mal sackt er ab
static func hoehe(t: float, saat: int, dauer: float) -> float:
	var u := clampf(t / dauer, 0.0, 1.0)
	var ruck := 0.055 * sin(u * 21.0 + saat) * smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.88, 1.0, u))
	return HOCH * (1.0 - clampf(u + ruck, 0.0, 1.0))


## So tief will Affe i in dieser Runde durch (m), 0 = er wird platt
static func affen_ziel(i: int, saat: int) -> float:
	var r := absf(sin(saat * 1.7 + i * 2.9))
	return 0.0 if r < 0.22 else 0.3 + r * 0.95


func dauer() -> float:
	return TEMPO[clampi(int(d[0]), 0, 2)] if not d.is_empty() else TEMPO[0]


func aufbau() -> void:
	affen = []
	modell("LiStumpf", Vector3(-4.75, 0, 0))
	stamm = gelenk(DREH)
	modell("LiStamm", Vector3.ZERO, stamm)
	for z in [-3.4, 3.4]:   # Start- und Ziellinie aus Sägemehl
		fk.kiste(node, Vector3(6.0, 0.03, 0.22), Vector3(0.6, 0.05, z), Color(0.98, 0.9, 0.66))
	for x in [-2.4, 3.6]:
		for k in 4:
			fk.kiste(node, Vector3(0.2, 0.03, 0.9), Vector3(x, 0.05, -2.6 + k * 1.7), Color(0.98, 0.9, 0.66))
	var t := modell("PoSchild", Vector3(-6.6, 0, -2.0), node, 1.0, 0.5)
	schild_ = fk.schild(t, "", Vector3(0, 1.5, -0.08), 34, Color(0.24, 0.13, 0.05))
	schild_.width = 500.0
	schild_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_schild()
	fk.kollision(node, [[Vector3(1.1, 2.0, 1.4), Vector3(-4.75, 1.0, 0.2)], [Vector3(2.6, 2.2, 0.4), Vector3(-6.6, 1.1, -2.0)]])
	if headless:
		return
	for i in 3:
		affen.append(FIG.bauen(main, node, "affe", Vector3(-1.2 + i * 1.5, 0, -4.6), PI))


func _schild() -> void:
	var r: Array = weiss("limbo", [])
	schild_.text = tr("LIMBO\nTiefster Rekord:\n%s cm von %s") % [str(int(r[0])), str(r[1])] if r.size() == 2 else tr("LIMBO\nWer kommt am tiefsten\nunter dem Baum durch?")


# ---------------------------------------------------------------- Host

func los() -> void:
	best = {}
	setze("auf", spieler, [0, randi() % 1000, []])


func host(_delta: float) -> void:
	match phase:
		"auf":
			if uhr > 3.4:
				setze("faellt", spieler, d)
		"faellt":
			if uhr > dauer() + 2.2:
				for i in 3:
					var h := affen_ziel(i, int(d[1]))
					if h > 0.0:
						_wert(AFFEN[i], int(h * 100.0))
				if int(d[0]) < 2:
					setze("auf", spieler, [int(d[0]) + 1, randi() % 1000, _liste()])
				else:
					_ende()
		"ende":
			if uhr > 9.0:
				setze("", [], [])


func _wert(wer: String, cm: int) -> void:
	if not best.has(wer) or cm < int(best[wer]):
		best[wer] = cm


func _liste() -> Array:
	var l := best.keys().map(func(n): return [n, best[n]])
	l.sort_custom(func(a, b): return a[1] < b[1])
	return l


func _ende() -> void:
	var l := _liste()
	for s in spieler:
		var platz_ := -1
		for i in l.size():
			if l[i][0] == main._pname(s):
				platz_ = i
		if platz_ >= 0:
			lohn(s, "limbo", 3.0 if platz_ == 0 else 1.5, "Limbo-König! Tiefer war niemand." if platz_ == 0 else "Gut durchgekommen beim Limbo.")
	var r: Array = weiss("limbo", [])
	for e in l:
		if not e[0] in AFFEN and (r.size() != 2 or int(e[1]) < int(r[0])):
			merken("limbo", [int(e[1]), e[0]])
			main._send_team(0, "Neuer Limbo-Rekord: %s kam bei %d cm unter dem Baum durch!" % [e[0], int(e[1])])
			break
	setze("ende", spieler, [2, 0, l])


@rpc("any_peer", "call_local", "reliable")
func req_durch(cm: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or phase != "faellt" or not s in spieler or not da(s):
		return
	var h := hoehe(uhr, int(d[1]), dauer()) * 100.0
	if cm >= int(TIEF * 100.0) and cm > h - 25.0 and cm < h + 130.0:   # so viel macht eine langsame Leitung aus
		_wert(main._pname(s), cm)
		durch_fx.rpc(s, cm)


@rpc("any_peer", "call_local", "reliable")
func req_platt() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and phase == "faellt" and s in spieler:
		durch_fx.rpc(s, -1)


@rpc("authority", "call_local", "reliable")
func durch_fx(s: int, cm: int) -> void:
	var p = main._player(s)
	if headless or node == null or p == null:
		return
	var o: Vector3 = p.global_position + Vector3(0, 2.4, 0)
	main.float_text(o, tr("%d cm!") % cm if cm > 0 else tr("PLATT!"), Color(1, 0.86, 0.35) if cm > 0 else Color(1, 0.5, 0.4), 80)
	if cm < 0 and p != main.local_player:
		p.squash()
	main.play_sfx("perfekt" if cm > 0 else "plumps", o, -2.0, 1.0 if cm > 0 else 0.6)


# ---------------------------------------------------------------- Alle

func neu(war: String) -> void:
	if phase == "auf":
		durch = false
		ergebnis = 0
		krach = false
		if war == "warte" and bin_dabei():
			main.notify_local("Lauft unter dem Baum durch, so spät ihr euch traut!")
	elif phase == "faellt":
		alt_z = _ich().z
		ton("creak", Vector3(-3, 1, 0), 2.0, 0.8)
		ton("hk_aechz", Vector3(0, 2, 0), -2.0)
	elif phase == "ende":
		ton("fanfare", Vector3.ZERO, -4.0)
	if node and schild_:
		_schild()


func _ich() -> Vector3:
	return node.to_local(main.local_player.global_position) if node else Vector3.ZERO


func bild(delta: float) -> void:
	var h := HOCH
	match phase:
		"faellt":
			h = hoehe(uhr, int(d[1]), dauer())
			if uhr >= dauer() and not krach:
				krach = true
				ton("bumm", Vector3(1, 0, 0), 2.0, 0.8)
				for i in 6:
					main.chips(node.to_global(Vector3(-2.0 + i * 1.2, 0.3, 0)), Color(0.55, 0.4, 0.25), 10)
				main._shake_near(welt(), 0.35, 12.0)
		"auf":
			h = lerpf(0.0 if int(d[0]) > 0 else HOCH, HOCH, smoothstep(0.3, 2.4, uhr))
		"ende":
			h = 0.0
	stamm.rotation.z = atan2(h, 4.2)
	_affen(delta, h)
	if phase == "faellt":
		_messen(h)
		for s in spieler:   # alle lehnen sich weit zurück
			var p = main._player(s)
			if p:
				var l: Vector3 = node.to_local(p.global_position)
				var nah := (1.0 - smoothstep(0.7, 2.0, absf(l.z))) * float(l.x > -3.0 and l.x < 4.2)
				p.model.rotation.x = 1.25 * nah * clampf((2.1 - h) / 1.6, 0.0, 1.0)
	else:
		for s in spieler:
			var p = main._player(s)
			if p and p.model.rotation.x != 0.0 and phase in ["auf", "ende"]:
				p.model.rotation.x = 0.0
	tafel(bin_dabei() and phase != "", 620.0, 128.0 if phase != "ende" else 60.0 + 32.0 * mini(5, d[2].size()))


## Nur der eigene Spieler: über die Mitte gelaufen oder darunter stehen geblieben
func _messen(h: float) -> void:
	if durch or not bin_dabei():
		return
	var l := _ich()
	var im_tor := l.x > -2.6 and l.x < 3.8
	if h < TIEF:
		if im_tor and absf(l.z) < 0.75:
			durch = true
			ergebnis = -1
			main.local_player.squash()
			main.local_player.shake(0.5)
			req_platt.rpc_id(1)
	elif im_tor and signf(l.z) != signf(alt_z) and absf(l.z - alt_z) < 2.5 and uhr > 0.3:
		durch = true
		ergebnis = int(h * 100.0)
		req_durch.rpc_id(1, ergebnis)
	alt_z = l.z


func _affen(_delta: float, h: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in affen.size():
		var a: Dictionary = affen[i]
		var x := -1.2 + i * 1.5
		var platt := 0.0
		var z := -4.6
		var lehn := 0.0
		if phase == "faellt" or phase == "ende":
			var ziel := affen_ziel(i, int(d[1])) if phase == "faellt" else 0.5
			var t_durch := dauer() * (1.0 - maxf(ziel, 0.1) / HOCH)
			z = clampf((uhr - t_durch) * 4.2, -4.6, 4.6) if phase == "faellt" else 4.6
			if ziel == 0.0 and phase == "faellt":
				z = minf(z, 0.0)
				if uhr > dauer():
					platt = 1.0 - smoothstep(dauer() + 1.6, dauer() + 2.0, uhr)
					if not a.has("sagt"):
						a["sagt"] = true
						sagt(a, 1.6, tr(PLATT.pick_random()), 2.2)
			lehn = 1.2 * (1.0 - smoothstep(0.6, 1.8, absf(z))) * clampf((2.0 - h) / 1.5, 0.0, 1.0)
		else:
			a.erase("sagt")
		a.n.position = Vector3(x, 0.1 * absf(sin(t * 7.0 + i)) * float(phase == "ende"), z)
		a.n.rotation.y = PI
		a.k.rotation.x = lehn
		a.k.scale = Vector3(1.0 + platt * 0.5, 1.0 - platt * 0.86, 1.0 + platt * 0.5)
		var lauf := 0.8 * sin(t * 14.0 + i) if absf(z) < 4.5 and platt == 0.0 else 0.0
		a.bein_l.rotation.x = lauf
		a.bein_r.rotation.x = -lauf
		a.arm_l.rotation.x = 2.6 if phase == "ende" else -lauf + lehn
		a.arm_r.rotation.x = 2.6 if phase == "ende" else lauf + lehn


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var mitte := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	match phase:
		"warte":
			schrift(c, tr("Gleich fällt der Baum. %d dabei") % spieler.size(), Vector2(0, 54), 27, gold, g.x, mitte)
			schrift(c, tr("Stell dich hinter die Linie aus Sägemehl."), Vector2(0, 94), 21, creme, g.x, mitte)
		"auf":
			schrift(c, tr("Runde %d von 3") % (int(d[0]) + 1), Vector2(0, 52), 30, gold, g.x, mitte)
			schrift(c, tr("Lauf erst durch, wenn der Baum ganz tief hängt!"), Vector2(0, 94), 21, creme, g.x, mitte)
		"faellt":
			var h := hoehe(uhr, int(d[1]), dauer())
			schrift(c, tr("%d cm") % int(h * 100.0), Vector2(0, 62), 46, Color(1, 0.5, 0.35) if h < 0.8 else gold, g.x, mitte)
			schrift(c, tr("JETZT!") if not durch and h < 1.1 else (tr("Noch warten ...") if not durch else (tr("Du kamst bei %d cm durch!") % ergebnis if ergebnis > 0 else tr("Platt wie ein Pfannkuchen!"))), Vector2(0, 104), 24, creme, g.x, mitte)
		"ende":
			for i in mini(5, d[2].size()):
				schrift(c, "%d.  %s   %d cm" % [i + 1, str(d[2][i][0]), int(d[2][i][1])], Vector2(0, 44 + i * 32), 24, gold if i == 0 else creme, g.x, mitte)


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	return ["limbo"] if node and phase in ["", "warte"] and not bin_dabei() and (fk.schaut(node.to_global(Vector3(0, 1.2, 0)), 6.5, 0.6) or fk.schaut(node.to_global(Vector3(-6.6, 1.4, -2.0)), 5.0, 0.7)) else []


func prompt(_t: Array) -> String:
	return "[E] Limbo tanzen" if phase == "" else "[E] Mitmachen: Limbo"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	for s in 40:   # er fällt, ruckt nur ein wenig zurück und liegt am Ende
		var tief := 9.0
		for k in 101:
			var h := hoehe(k * 0.06, s * 25, 6.0)
			if h > tief + 0.12:
				f.append("limbo: der Baum springt hoch")
				break
			tief = minf(tief, h)
		if tief > 0.001:
			f.append("limbo: der Baum liegt nicht")
			break
	best = {}
	_wert("A", 90)
	_wert("B", 40)
	_wert("A", 60)
	if _liste() != [["B", 40], ["A", 60]]:
		f.append("limbo: Reihenfolge %s" % [_liste()])
	return f


func posen() -> void:
	bild_pose("limbo_ruhe", Vector3(1.0, 0, -9.0), Vector3(-0.5, 0, 0), 0.02)
	bild_pose("limbo_faellt", Vector3(4.0, 0, -8.0), Vector3(0, 0, 0), 0.0, func():
		stand("faellt", [1], [1, 333, []], 0.0)
		uhr = 3.6, 0.55)
