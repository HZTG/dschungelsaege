extends "res://talspiel.gd"
## Runde 215 (Idee 42): Stille Post durch das Flüster-Rohr. Der Erste baut sich einen Satz, jeder Nächste hört ihn nur kurz und halb verschluckt und baut
## ihn aus vier mal vier Wörtern nach, die fast gleich klingen. Niemand muss tippen. Am Ende steht der Satz auf dem Schild im Camp (postschild.gd).
## Sind weniger als vier Leute da, flüstern Tiere mit. Der Host kennt den Satz, jeder bekommt nur, was er hören soll.
## Ein Satz = vier Zahlen: Gruppe * 4 + Wort. Stand: prog.kuller.satz = [[erster Satz], [letzter Satz], Namen], prog.kuller.post = so oft gespielt

const TEILE := [
	[["Der müde Affe", "Der süße Affe", "Die müde Waffel", "Der grüne Affe"], ["Opa Ewald", "Opas Wald", "Oma Edeltraud", "Ein Uhu im Wald"], ["Das dicke Kapi", "Der dicke Kaffee", "Das schicke Kapi", "Die dicke Kappe"],
		["Unser Waschbär", "Unser Waschbrett", "Ein nasser Bär", "Unser Wachbär"], ["Ein Papagei", "Ein Haferbrei", "Ein Osterei", "Die Polizei"]],
	[["klaut", "kaut", "kauft", "tauft"], ["küsst", "grüßt", "gießt", "genießt"], ["sucht", "besucht", "verflucht", "bucht"], ["putzt", "benutzt", "stutzt", "schubst"], ["verkauft", "verknotet", "vertauscht", "verspeist"]],
	[["einen alten Hut", "einen kalten Hut", "einen Haufen Mut", "einen alten Fuß"], ["drei Bananen", "drei Titanen", "drei Bahnen", "drei Kastanien"], ["eine nasse Socke", "eine nasse Locke", "eine blasse Glocke", "eine krasse Flocke"],
		["den Käsekuchen", "den Nasenkuchen", "den Besenkuchen", "den Käseknochen"], ["eine Gitarre", "eine Giraffe", "eine Karaffe", "eine Fanfare"]],
	[["unter der Dusche", "unter dem Busche", "hinter der Muschel", "unter der Kutsche"], ["auf dem Klo", "auf dem Floß", "auf dem Stroh", "auf dem Po"], ["im Mondschein", "im Mohnfeld", "im Mondstein", "im Wohnheim"],
		["beim Tanzen", "beim Pflanzen", "beim Wandern", "beim Ranzen"], ["mitten in der Nacht", "mitten in der Pracht", "mitten im Schacht", "mitten in der Schlacht"]]]
const TIERE := ["Affe Bobo", "Papagei Coco", "Kapi Klaus"]
const HOER_S := 4.0
const BAU_S := 26.0
const KETTE := 4

var kette: Array = []          # Host: Spieler, unter 0 = Tier
var saetze: Array = []         # Host
var tier_t := 0.0
# ich bin dran
var hoeren: Array = []         # was ich höre, leer = ich darf selbst ausdenken
var gruppen: Array = []
var wahl: Array = []
var reihe: Array = []          # gemischte Reihenfolge der Wörter
var verschluckt := []
var fertig := true
var rohr: Node3D
var gelacht := -1


func _init() -> void:
	ort = Vector3(13, 0, 28)
	ort_ry = 0.35
	weit = 9.0
	platz = 8
	titel = "Stille Post"


static func text(satz: Array) -> String:
	var t := ""
	for i in 4:
		t += ("" if i == 0 else " ") + TranslationServer.translate(TEILE[i][int(satz[i]) / 4][int(satz[i]) % 4])
	return t + "."


static func gueltig(satz: Variant) -> bool:
	return satz is Array and satz.size() == 4 and range(4).all(func(i): return (satz[i] is int or satz[i] is float) and int(satz[i]) >= 0 and int(satz[i]) < TEILE[i].size() * 4)


func aufbau() -> void:
	rohr = modell("PoRohr")
	fk.kollision(node, [[Vector3(3.6, 1.5, 0.95), Vector3(0, 0.75, 0)]])
	fk.schild(node, tr("STILLE POST"), Vector3(0, 1.0, -0.47), 44, Color(1, 0.95, 0.84))


# ---------------------------------------------------------------- Host

func los() -> void:
	kette = spieler.duplicate()
	kette.shuffle()
	var t := 0
	while kette.size() < KETTE:
		t -= 1
		kette.append(t)
	saetze = []
	_naechster()


func _naechster() -> void:
	var i := saetze.size()
	if i >= kette.size():
		_ende()
		return
	setze("dran", spieler, [i, kette.size(), name_von(kette[i]), kette[i]])
	tier_t = 4.5
	if kette[i] > 0:
		dein_zug.rpc_id(kette[i], [] if i == 0 else saetze[-1])


func name_von(s: int) -> String:
	return TIERE[(-s - 1) % 3] if s < 0 else main._pname(s)


func host(delta: float) -> void:
	match phase:
		"dran":
			var s: int = kette[saetze.size()] if saetze.size() < kette.size() else 0
			tier_t -= delta
			if s < 0 and tier_t <= 0.0 or s > 0 and uhr > HOER_S + BAU_S + 4.0:
				_dazu(tier_satz(saetze[-1] if not saetze.is_empty() else []))
		"ende":
			if uhr > 5.0 + 2.6 * d[0].size():
				setze("", [], [])


## So versteht es ein Tier (oder wer nicht rechtzeitig fertig wird)
func tier_satz(alt: Array) -> Array:
	if alt.is_empty():
		return range(4).map(func(i): return randi() % (TEILE[i].size() * 4))
	var neu_ := alt.duplicate()
	for i in 4:
		if randf() < 0.45:
			neu_[i] = int(neu_[i]) / 4 * 4 + randi() % 4
	return neu_


func _dazu(satz: Array) -> void:
	saetze.append(satz)
	_naechster()


func gegangen(s: int) -> void:
	if phase == "dran" and saetze.size() < kette.size() and kette[saetze.size()] == s:
		_dazu(tier_satz(saetze[-1] if not saetze.is_empty() else []))
	kette = kette.map(func(k): return -1 if k == s else k)


@rpc("any_peer", "call_local", "reliable")
func req_satz(satz: Array) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or phase != "dran" or saetze.size() >= kette.size() or kette[saetze.size()] != s or not gueltig(satz):
		return
	if not saetze.is_empty() and not range(4).all(func(i): return int(satz[i]) / 4 == int(saetze[-1][i]) / 4):
		return
	_dazu(satz.map(func(x): return int(x)))


func _ende() -> void:
	var wer := kette.map(name_von)
	merken("satz", [saetze[0], saetze[-1], ", ".join(wer)])
	merken("post", int(weiss("post", 0)) + 1)
	for s in spieler:
		lohn(s, "stillepost", 1.5, "Der Satz hängt jetzt auf dem Schild im Camp.")
	main._send_team(0, "Stille Post! Auf dem Schild im Camp steht jetzt: %s" % text(saetze[-1]))
	setze("ende", spieler, [wer, saetze])


# ---------------------------------------------------------------- Ich bin dran

@rpc("authority", "call_local", "reliable")
func dein_zug(satz: Array) -> void:
	hoeren = satz
	fertig = false
	wahl = []
	gruppen = range(4).map(func(i): return int(satz[i]) / 4 if not satz.is_empty() else randi() % TEILE[i].size())
	_mischen()
	verschluckt = []
	for i in 4:   # welche Buchstaben im Rohr stecken bleiben
		verschluckt.append(range(40).map(func(_k): return randf() < 0.24))
	if node and not headless:
		fk.feld.nimm(self)
		hinstellen(Vector3(-3.0, 0, -0.4), Vector3(0, 0, 0))
		main.play_sfx("klingel", null, -4.0, 1.3)


func _mischen() -> void:
	reihe = [0, 1, 2, 3]
	reihe.shuffle()


func hoert_noch() -> bool:
	return not hoeren.is_empty() and uhr < HOER_S


func gemurmel() -> String:
	var t := ""
	for i in 4:
		var w := tr(TEILE[i][int(hoeren[i]) / 4][int(hoeren[i]) % 4])
		for k in w.length():
			t += "~" if verschluckt[i][k % 40] and w[k] != " " else w[k]
		t += " "
	return t.strip_edges()


func waehlen(k: int) -> void:
	if fertig or hoert_noch() or wahl.size() >= 4:
		return
	wahl.append(gruppen[wahl.size()] * 4 + reihe[k])
	main.play_sfx("pop", null, -6.0, 1.0 + 0.12 * wahl.size())
	_mischen()
	if wahl.size() == 4:
		fertig = true
		req_satz.rpc_id(1, wahl)
		main.play_sfx("wusch", null, -4.0)
		fk.feld.lass(self)


func knopf(c: int, an: bool) -> bool:
	if c >= KEY_1 and c <= KEY_4:
		if an:
			waehlen(c - KEY_1)
		return true
	return false


func finger(t: Control) -> Array:
	if fertig or hoert_noch():
		return []
	var b := minf(330.0, (t.size.x - 80.0) * 0.5)
	return range(4).map(func(k): return t._k("wort%d" % k, "mu", Vector2((k % 2 - 0.5) * (b + 14.0), -196.0 + (k / 2) * 112.0), 60, TEILE[wahl.size()][gruppen[wahl.size()]][reihe[k]], "", {"tu": waehlen.bind(k), "kachel": Vector2(b, 98)}))


func raus() -> void:
	super()
	fertig = true


# ---------------------------------------------------------------- Alle

func neu(_war: String) -> void:
	gelacht = -1
	if phase == "dran" and int(d[3]) != ich_id():
		fertig = true
		fk.feld.lass(self)


func bild(_delta: float) -> void:
	var an := phase == "dran"
	rohr.scale = Vector3(1.0 + (0.03 * sin(uhr * 9.0) if an else 0.0), 1.0 + (0.05 * sin(uhr * 9.0 + 1.6) if an else 0.0), 1.0)
	if an and fmod(uhr, 1.1) < _delta:
		ton("pusten", Vector3(1.8, 1, 0), -14.0, 1.6)
		main.float_text(node.to_global(Vector3(2.4, 1.6, 0)), tr(["Psst ...", "Wispel wispel", "Was?", "Psssst!"].pick_random()), Color(1, 0.95, 0.8), 44)
	if phase == "ende":
		var n := int(uhr / 2.6)
		if n != gelacht and n < d[0].size():
			gelacht = n
			ton(["schwung", "kicher", "kicher", "fanfare"][clampi(n - d[0].size() + 4, 0, 3)], Vector3.ZERO, -3.0, 0.9 + 0.1 * n)
	tafel(bin_dabei() and phase != "", 980.0, {"warte": 70.0, "dran": 190.0 if not main.mobile else 140.0}.get(phase, 70.0 + 38.0 * (d[0].size() if phase == "ende" else 0)))


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var m := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	match phase:
		"warte":
			schrift(c, tr("Gleich wird geflüstert. %d dabei") % spieler.size(), Vector2(0, 46), 27, gold, g.x, m)
		"dran":
			if fertig:
				schrift(c, tr("%s flüstert gerade. (%d von %d)") % [d[2], int(d[0]) + 1, int(d[1])], Vector2(0, 62), 27, gold, g.x, m)
				schrift(c, tr("Nicht lauschen!"), Vector2(0, 104), 22, creme, g.x, m)
			elif hoert_noch():
				schrift(c, tr("Aus dem Rohr kommt:"), Vector2(0, 42), 24, creme, g.x, m)
				schrift(c, gemurmel(), Vector2(12, 92), 32, gold, g.x - 24, m)
				c.draw_rect(Rect2(40, 116, (g.x - 80) * (1.0 - uhr / HOER_S), 10), gold)
			else:
				schrift(c, tr("Was hast du verstanden?") if not hoeren.is_empty() else tr("Du fängst an. Denk dir einen Satz aus!"), Vector2(0, 40), 24, creme, g.x, m)
				var satz := ""
				for i in wahl.size():
					satz += tr(TEILE[i][int(wahl[i]) / 4][int(wahl[i]) % 4]) + " "
				schrift(c, satz + "...", Vector2(12, 86), 30, gold, g.x - 24, m)
				if not main.mobile and wahl.size() < 4:
					for k in 4:
						var r := Rect2(20 + k * (g.x - 40) / 4.0, 112, (g.x - 40) / 4.0 - 10, 56)
						c.draw_style_box(main.guistil.taste_sb(), r)
						c.draw_string(main.font_bold, r.position + Vector2(6, 36), "%d  %s" % [k + 1, tr(TEILE[wahl.size()][gruppen[wahl.size()]][reihe[k]])], m, r.size.x - 12, 19, Color(0.18, 0.11, 0.05))
		"ende":
			for i in mini(int(uhr / 2.6) + 1, d[0].size()):
				schrift(c, "%s:  %s" % [str(d[0][i]), text(d[1][i])], Vector2(24, 48 + i * 38), 24, gold if i in [0, d[0].size() - 1] else creme, g.x - 48)


# ---------------------------------------------------------------- Benutzen und Prüfen

func target(_p: Vector3) -> Array:
	return ["post"] if node and phase in ["", "warte"] and not bin_dabei() and fk.schaut(node.to_global(Vector3(0, 1.0, 0)), 5.0, 0.7) else []


func prompt(_t: Array) -> String:
	return "[E] Stille Post spielen" if phase == "" else "[E] Mitspielen: Stille Post"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	for i in 4:
		for g in TEILE[i]:
			if g.size() != 4 or g.any(func(w): return g.count(w) > 1):
				f.append("stillepost: Gruppe %s" % [g])
	if gueltig([0, 0, 0, 99]) or gueltig([0, 0, 0]) or not gueltig([19, 19, 19, 19]):
		f.append("stillepost: Prüfung vom Satz")
	for k in 30:
		if not gueltig(tier_satz(tier_satz([]))):
			f.append("stillepost: Tier redet Unsinn")
			break
	return f


func posen() -> void:
	bild_pose("post_rohr", Vector3(0.8, 0, -4.6), Vector3(0, 0, 0), 0.02)
	bild_pose("post_wahl", Vector3(0.8, 0, -4.6), Vector3(0, 0, 0), 0.02, func():
		main.ui_root.visible = true
		stand("dran", [1], [1, 4, "Test", 1], 0.0)
		dein_zug([0, 1, 2, 3])
		uhr = 5.0
		waehlen(0)
		waehlen(1), 0.6)
