extends "res://kurspiel.gd"
## Runde 219 (Idee i36): Flamingo-Turnstunde bei Frau Stelzer. Alle stehen auf einem Bein, links und rechts hält man das Gleichgewicht. Wer umfällt,
## fängt von vorn an. Wer zuerst zwanzig Sekunden am Stück steht, gewinnt. Drei Flamingos turnen mit, und fällt einer um, reißt er seine Nachbarn fast mit.
## Jeder rechnet sein eigenes Gleichgewicht, der Host misst die Zeiten nach. Stand: prog.kur.turnen = [Sekunden, Name]

const ZIEL_S := 20.0
const ENDE_S := 80.0
const LIEGT := 2.4
const FLAMINGOS := ["Rosalinde", "Pinky", "Schorsch"]
const FALLT := ["Uuuund weg!", "Der Boden hat angefangen!", "Ich wollte sowieso sitzen!", "Mein Knie war dagegen!"]
const RUFE := [[0.4, "Rechtes Bein hoch! Das ANDERE rechte!", 0.0], [6.0, "Und jetzt winken!", 0.5], [11.0, "Und jetzt niesen! HATSCHI!", -1.0], [16.0, "Bauch rein! Beide Bäuche!", 0.7], [22.0, "An etwas Schönes denken! Nicht an Kuchen!", -0.7],
	[28.0, "Es kommt ein Windstoß! Den habe ich bestellt!", 1.1], [35.0, "Lächeln! Das ist kein Lächeln, Schorsch!", -0.6], [42.0, "Und jetzt husten! Gemeinsam!", 1.0], [50.0, "Mein Hocker steht länger! Der hat drei Beine!", -0.9], [58.0, "Nicht zittern! Das macht ihr doch mit Absicht!", 1.1], [67.0, "Nur noch ein bisschen! Ich lüge!", -1.1]]

var lehrerin := {}
var flam: Array = []
var tafel_: Label3D
var w := 0.0                   # mein Gleichgewicht, bei 1 falle ich um
var vw := 0.0
var liegt := 0.0
var steht_seit := 0.0
var schieflage := {}           # die anderen: Spieler -> [w, liegt]
var seit := {}                 # Host: Spieler -> steht seit (uhr)
var best := {}                 # Host: Spieler -> beste Zeit am Stück
var send_t := 0.0
var satz_t := 6.0
var war_uhr := 0.0
var auto := false              # Prüfung: hält sich selbst gerade


func _init() -> void:
	super()
	ort = Vector3(15, 0, 18)
	ort_ry = 0.85
	weit = 9.0
	titel = "Flamingo-Turnstunde"


## Matten: Flamingos und Spieler abwechselnd, damit jeder einen Nachbarn hat, der umfällt
static func matte(i: int) -> Vector3:
	return Vector3((i - 3) * 1.75, 0.0, 0.0)


static func matte_von(spieler_nr: int) -> int:
	return [1, 3, 5, 6][spieler_nr]


## Wann fällt Flamingo i um? Die Zeiten sind bei allen gleich
static func stuerze(i: int, saat: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = saat * 10 + i
	var l := []
	var t := 0.0
	while t < ENDE_S:
		t += rng.randf_range(6.0, 16.0) if l.size() < 2 else rng.randf_range(9.0, 24.0)
		l.append(t)
		t += LIEGT
	return l


static func beste_am_stueck(i: int, saat: int, bis: float) -> float:
	var von := 0.0
	var b := 0.0
	for s in stuerze(i, saat):
		b = maxf(b, minf(s, bis) - von)
		if s >= bis:
			break
		von = s + LIEGT
	return maxf(0.0, b)


## Ein Schritt Gleichgewicht. Rückgabe [w, vw]
static func kippen(w_: float, vw_: float, lenk: float, t: float, dt: float) -> Array:
	var schwer := 1.0 + minf(t, 60.0) * 0.014
	vw_ += (w_ * 2.5 * schwer + lenk * 5.2 + 0.9 * sin(t * 1.9) + 0.7 * sin(t * 3.1 + 1.0) - vw_ * 0.8) * dt
	return [w_ + vw_ * dt, vw_]


func aufbau() -> void:
	for i in 7:
		modell("k_matte_%d" % [7, 6, 7, 6, 7, 6, 6][i], matte(i))
	modell("k_rekorder", Vector3(-4.9, 0, -2.6), node, 1.0, PI + 0.4)
	tafel_ = tafel_schild(Vector3(4.6, 0, -4.0), PI - 0.5)
	_schild()
	flam = []
	if headless:
		return
	lehrerin = tier("flamingo", Vector3(0.9, 0, 2.7), 0.0, 1.35)
	for i in 3:
		flam.append(tier("flamingo", matte(i * 2) + Vector3(0, 0.1, 0), 0.0, 1.0))


func _schild() -> void:
	if tafel_:
		var r_: Array = weiss("turnen", [])
		tafel_.text = tr("TURNSTUNDE\nEin Bein. 20 Sekunden.\nSchnellster: %s s\n%s") % ["%.0f" % float(r_[0]), str(r_[1])] if r_.size() == 2 else tr("TURNSTUNDE\nEin Bein. 20 Sekunden.\nWer umfällt, fängt\nvon vorn an.")


# ---------------------------------------------------------------- Host

func los() -> void:
	seit = {}
	best = {}
	setze("bereit", spieler, [randi() % 1000])


func host(_delta: float) -> void:
	match phase:
		"bereit":
			if uhr > 3.0:
				for s in spieler:
					seit[s] = 0.0
					best[s] = 0.0
				setze("turnen", spieler, d)
		"turnen":
			var fertig := uhr > ENDE_S
			for s in spieler:
				best[s] = maxf(float(best.get(s, 0.0)), uhr - float(seit.get(s, uhr)))
				fertig = fertig or best[s] >= ZIEL_S
			for i in 3:
				fertig = fertig or beste_am_stueck(i, int(d[0]), uhr) >= ZIEL_S
			if fertig:
				_ende()
		"ende":
			if uhr > 9.0:
				setze("", [], [])


func _ende() -> void:
	var l := []
	for s in spieler:
		l.append([main._pname(s), snappedf(minf(float(best.get(s, 0.0)), ZIEL_S), 0.1), s])
	for i in 3:
		l.append([FLAMINGOS[i], snappedf(minf(beste_am_stueck(i, int(d[0]), uhr), ZIEL_S), 0.1), -1 - i])
	l.sort_custom(func(a, b): return a[1] > b[1] or a[1] == b[1] and a[2] > b[2])
	for s in spieler:
		var gut: bool = l[0][2] == s
		lohn(s, "turnen", 4.0 if gut else 1.5, "Frau Stelzer ist stolz. Sie zeigt es nicht. Sie sagt es auch nicht." if gut else "Turnen macht stark. Umfallen auch, nur anders.")
		if float(best.get(s, 0.0)) >= ZIEL_S:
			var r_: Array = weiss("turnen", [])
			if r_.size() != 2 or uhr < float(r_[0]):
				merken("turnen", [snappedf(uhr, 0.1), main._pname(s)])
	setze("ende", spieler, [d[0], l])


@rpc("any_peer", "call_local", "reliable")
func req_um(seite: float) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or phase != "turnen" or not s in spieler or not is_finite(seite) or uhr < float(seit.get(s, 0.0)):
		return
	best[s] = maxf(float(best.get(s, 0.0)), uhr - float(seit.get(s, uhr)))
	seit[s] = uhr + LIEGT
	um_fx.rpc(s, signf(seite))


@rpc("authority", "call_local", "reliable")
func um_fx(s: int, seite: float) -> void:
	if s != ich_id():
		schieflage[s] = [seite, LIEGT]
	if not headless and node:
		var i := spieler.find(s)
		if i >= 0:
			var o := matte(matte_von(i))
			ton("plumps", o, 0.0)
			ton("boing", o, -6.0, 0.8)
			main.chips(welt(o - Vector3(seite * 0.8, 0.3, 0)), Color(1, 0.75, 0.85), 14)


@rpc("any_peer", "call_remote", "unreliable")
func lage_rpc(x: float) -> void:
	var s: int = main._sender()
	if s in spieler and is_finite(x) and float(schieflage.get(s, [0.0, 0.0])[1]) <= 0.0:
		schieflage[s] = [clampf(x, -1.2, 1.2), 0.0]


# ---------------------------------------------------------------- Alle

func neu(war: String) -> void:
	_schild()
	if phase == "bereit":
		w = 0.0
		vw = 0.0
		liegt = 0.0
		war_uhr = 0.0
		schieflage = {}
		if bin_dabei():
			fk.feld.nimm(self, true)
			if war == "warte" and not headless:
				main.notify_local("Links und rechts halten dich gerade. Nicht umfallen!")
	elif phase == "turnen":
		steht_seit = 0.0
		war_uhr = 0.0
		ton("trillerpfeife", Vector3(0.9, 1.5, 2.7), -2.0)
	elif phase == "ende":
		ton("fanfare", Vector3.ZERO, -4.0)
	if phase in ["", "ende"]:
		fk.feld.lass(self)
	if phase == "" and node and not headless:
		for p in main.players_node.get_children():
			if talort().innen(p.global_position):
				p.model.rotation.x = 0.0
				p.model.rotation.z = 0.0


func raus() -> void:
	if is_instance_valid(main.local_player):
		main.local_player.model.rotation = Vector3.ZERO
	super()


## Mein eigenes Gleichgewicht, auch ohne Bild (Prüfung zu zweit)
func turnen(delta: float) -> void:
	if phase != "turnen" or not bin_dabei():
		return
	if liegt > 0.0:
		liegt -= delta
		if liegt <= 0.0:
			w = 0.0
			vw = 0.0
			steht_seit = uhr
		return
	var lenk := Input.get_axis("move_left", "move_right") if main.overlay_kind == "" and not headless else 0.0
	if auto:
		lenk = clampf(-w * 3.0 - vw * 1.2, -1.0, 1.0)
	var rest := minf(delta, 0.1)
	while rest > 0.0:
		var x := kippen(w, vw, lenk, uhr - steht_seit, minf(rest, 0.02))
		w = x[0]
		vw = x[1]
		rest -= 0.02
	for q in RUFE:   # Frau Stelzer hilft nicht
		if war_uhr < float(q[0]) + 1.2 and uhr >= float(q[0]) + 1.2:
			vw += float(q[2])
	var ich_matte := matte_von(maxi(0, spieler.find(ich_id())))
	for i in 3:   # der Nachbar fällt um
		if absi(i * 2 - ich_matte) == 1:
			for t in stuerze(i, int(d[0])):
				if war_uhr < t + 0.3 and uhr >= t + 0.3:
					vw += 0.9 * signf(i * 2 - ich_matte)
	war_uhr = uhr
	if absf(w) >= 1.0:
		liegt = LIEGT
		req_um.rpc_id(1, w)
	send_t -= delta
	if send_t <= 0.0:
		send_t = 0.12
		lage_rpc.rpc(w)


func bild(delta: float) -> void:
	turnen(delta)
	for s in schieflage:
		schieflage[s][1] = maxf(0.0, float(schieflage[s][1]) - delta)
	if phase == "" and not nah(40.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	var turnt := phase == "turnen"
	lehrerin.arm_r.rotation.x = 0.8 * absf(sin(t * 3.0)) if turnt else 0.0
	lehrerin.arm_l.rotation.x = lehrerin.arm_r.rotation.x
	lehrerin.kopf.rotation = Vector3(0.12 * sin(t * 3.0), 0.5 * sin(t * 0.9), 0)
	lehrerin.bein_r.rotation.x = -1.7
	for i in flam.size():
		var kipp := 0.12 * sin(t * 1.7 + i * 2.0)
		if phase in ["turnen"]:
			for s in stuerze(i, int(d[0])):
				var u := uhr - float(s)
				if u > -1.5 and u < 0.0:
					kipp = lerpf(0.1, 0.45, 1.0 + u / 1.5) * sin(t * 14.0)
				elif u >= 0.0 and u < LIEGT:
					kipp = 1.45 * smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(LIEGT - 0.6, LIEGT, u)) * (1.0 if i % 2 == 0 else -1.0)
					if u < delta * 1.5:
						ton("quiek", matte(i * 2), -4.0, 0.7)
						rede(flam[i], 2.4, FALLT[(i + int(s)) % FALLT.size()], 2.0)
		flam[i].n.rotation.z = kipp
		flam[i].bein_r.rotation.x = -1.7
		flam[i].arm_l.rotation.z = 0.5 * absf(kipp)
		flam[i].arm_r.rotation.z = -0.5 * absf(kipp)
	if phase in ["bereit", "turnen"]:
		for i in spieler.size():
			var ich: bool = spieler[i] == ich_id()
			var p = halte(spieler[i], matte(matte_von(i)) + Vector3(0, 0.1, 0), 0.0)
			if p == null:
				continue
			var x: float = w if ich else float(schieflage.get(spieler[i], [0.0, 0.0])[0])
			var li: float = liegt if ich else float(schieflage.get(spieler[i], [0.0, 0.0])[1])
			p.model.rotation.z = x * 0.5 if li <= 0.0 else signf(x) * 1.45 * (1.0 - smoothstep(LIEGT - 0.5, LIEGT, LIEGT - li))   # die Kamera steht vorn: rechts im Bild ist -X
			p.leg_r.rotation.x = -1.5 if li <= 0.0 else 0.6 * sin(t * 12.0)
			p.arm_l.rotation = Vector3(0, 0, -1.5 + 0.5 * x + 0.2 * sin(t * 9.0) * absf(x))
			p.arm_r.rotation = Vector3(0, 0, 1.5 + 0.5 * x + 0.2 * sin(t * 9.0) * absf(x))
			if ich:
				p.yaw = ort_ry
	if turnt:
		for q in RUFE:
			if uhr >= float(q[0]) and uhr - delta < float(q[0]):
				rede(lehrerin, 3.0, q[1], 3.4)
				ton("quiek", Vector3(0.9, 1.8, 2.7), -6.0, 0.6)
	satz_t -= delta
	if phase == "" and satz_t < 0.0:
		satz_t = randf_range(12.0, 20.0)
		if nah(9.0):
			rede(lehrerin, 3.0, ["Du da! Zwei Beine auf dem Boden? Angeber!", "Haltung! Du stehst wie ein nasser Pulli!", "Hier turnt man, bis das Bein einschläft. Das andere schläft schon."].pick_random(), 4.5)
	if fk.feld.wer == self and fk.feld.kam:
		var k: Camera3D = fk.feld.kam
		var mx: float = matte(matte_von(maxi(0, spieler.find(ich_id())))).x * 0.6
		k.global_transform = k.global_transform.interpolate_with(Transform3D(Basis(), welt(Vector3(mx, 2.5, -7.2))).looking_at(welt(Vector3(mx * 0.8, 1.1, 0)), Vector3.UP), 1.0 - exp(-delta * 6.0))
		k.fov = 58.0
	tafel(bin_dabei() and phase != "", 620.0, 132.0 if phase != "ende" else 60.0 + 32.0 * mini(5, d[1].size() if d.size() > 1 else 0))


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	match phase:
		"warte":
			schrift(c, tr("Turnstunde: %d von 4 dabei") % spieler.size(), Vector2(0, 54), 27, GOLD, g.x, MITTIG)
			schrift(c, tr("Die Flamingos dehnen sich schon. Es knackt."), Vector2(0, 94), 21, CREME, g.x, MITTIG)
		"bereit":
			schrift(c, tr("Auf ein Bein! Noch %d ...") % maxi(1, ceili(3.0 - uhr)), Vector2(0, 54), 30, GOLD, g.x, MITTIG)
			schrift(c, tr("Links und rechts halten dich gerade."), Vector2(0, 94), 21, CREME, g.x, MITTIG)
		"turnen":
			var zeit := maxf(0.0, uhr - steht_seit)
			schrift(c, tr("%d von 20 Sekunden") % int(zeit) if liegt <= 0.0 else tr("Umgefallen! Noch mal von vorn!"), Vector2(0, 46), 28, GOLD if liegt <= 0.0 else Color(1, 0.55, 0.4), g.x, MITTIG)
			var b := g.x - 120.0   # die Waage: in der Mitte ist es sicher.
			c.draw_rect(Rect2(60, 74, b, 26), Color(0.55, 0.2, 0.15))
			c.draw_rect(Rect2(60 + b * 0.2, 74, b * 0.6, 26), Color(0.75, 0.6, 0.2))
			c.draw_rect(Rect2(60 + b * 0.36, 74, b * 0.28, 26), Color(0.35, 0.65, 0.3))
			c.draw_circle(Vector2(60 + b * (0.5 + 0.5 * clampf(w, -1.0, 1.0)), 87), 17.0, CREME)
		"ende":
			if d.size() > 1:
				for i in mini(5, d[1].size()):
					schrift(c, "%d.  %s   %.1f s" % [i + 1, str(d[1][i][0]), float(d[1][i][1])], Vector2(0, 44 + i * 32), 24, GOLD if i == 0 else CREME, g.x, MITTIG)


func finger(t: Control) -> Array:
	return finger_lr(t) if phase in ["bereit", "turnen"] else []


func target(_p: Vector3) -> Array:
	if node == null or not phase in ["", "warte"] or bin_dabei():
		return []
	return ["turn"] if fk.schaut(welt(Vector3(0.9, 1.4, 2.7)), 7.0, 0.6) or fk.schaut(welt(Vector3(4.6, 1.4, -4.0)), 4.5, 0.7) or fk.schaut(welt(Vector3(0, 1.0, 0)), 7.0, 0.6) else []


func prompt(_t: Array) -> String:
	return "[E] Bei der Flamingo-Turnstunde mitmachen" if phase == "" else "[E] Mitmachen: Turnstunde"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	# wer nichts tut, fällt schnell um. Wer gut gegenhält, schafft zwanzig Sekunden
	for gut in [false, true]:
		var a := 0.0
		var b := 0.0
		var t := 0.0
		while absf(a) < 1.0 and t < 40.0:
			var x := kippen(a, b, clampf(-a * 3.0 - b * 1.2, -1.0, 1.0) if gut else 0.0, t, 0.02)
			a = x[0]
			b = x[1]
			t += 0.02
		if gut and t < 39.0 or not gut and (t > 8.0 or t < 0.8):
			f.append("turnstunde: %s steht %.1f s" % ["gut" if gut else "still", t])
	var sieg := 0
	for s in 100:
		for i in 3:
			if beste_am_stueck(i, s, 45.0) >= ZIEL_S:
				sieg += 1
				break
	print("TURNSTUNDE in 45 s gewinnt ein Flamingo %d von 100 Mal" % sieg)
	if sieg > 75 or sieg < 5:
		f.append("turnstunde: Flamingos gewinnen %d von 100" % sieg)
	return f


func posen() -> void:
	bild_pose("turnen_ruhe", Vector3(-3.0, 0, -8.6), Vector3(0, 0, -1), 0.02)
	bild_pose("turnen_spiel", Vector3(0, 0, -7.0), Vector3(0, 0, 0), 0.0, func():
		main.ui_root.visible = true
		auto = true
		stand("bereit", [1], [4], 0.0)
		stand("turnen", [1], [4], 0.0)
		uhr = float(stuerze(1, 4)[0]) - 1.6
		war_uhr = uhr
		steht_seit = uhr - 6.0, 2.0)
	bild_pose("turnen_ende", Vector3(0, 0, -7.0), Vector3(0, 0, 0), 0.0, func():
		auto = false
		stand("ende", [1], [4, [["Schorsch", 20.0, -3], ["Du", 11.2, 1], ["Pinky", 9.0, -2]]], 0.0), 0.8)
