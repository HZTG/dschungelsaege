extends "res://kurspiel.gd"
## Runde 219: Arschbomben-Wettbewerb vom Sprungturm. Einer nach dem anderen: Das Brett wippt, wer oben abspringt, fliegt höher. Dann kurz vor dem Wasser
## zur Kugel machen. Wer das verschläft, landet auf dem Bauch. Drei Frösche geben Punkte und haben keine Ahnung.
## Bis zu vier Leute, dazu Tiere, bis es mindestens drei sind. Der Host rechnet. d = [Reihenfolge, wer dran ist, abgesprungen bei, Kugel bei, Saat, Punkte]
## Stand: prog.kur.platsch = [Punkte, Name]

const TIERE_ := [["Bongo", "affe"], ["Kapitän Gähn", "pingu"]]
const BRETT := Vector3(0, 2.72, -0.7)
const LANG := 3.3
const WASSER := 0.36
const G := 9.0
const WARTET := 7.0            # so lange darf man wippen
const NOTEN_S := 4.6
const JURY := ["Quaks", "Dr. Glibber", "Tante Unke"]
const LOB := ["ZEHN! Ich bin NASS! Ich bin GLÜCKLICH!", "Das Wasser ist weg! Wo ist das Wasser?", "Ich habe eine Träne im Auge. Oder Chlor."]
const GEHT := ["Ganz nett. Meine Oma kann das auch. Im Schlaf.", "Ein Punkt Abzug für die Badehose.", "Solide. Wie ein Sack Kartoffeln."]
const BAUCH := ["AUA! Das tat ja MIR weh!", "Bauchplatscher! Zehn Punkte für den Mut, minus acht für alles.", "Man hat es bis in den Whirlpool gehört."]

var figs: Array = []
var frosche: Array = []
var kellen: Array = []
var brett_: Node3D
var tafel_: Label3D
var bot_plan := [0.0, 0.0]     # Host: wann das Tier springt und wie viel vor dem Wasser es sich kugelt
var geplatscht := false
var gedrueckt := 0.0


func _init() -> void:
	super()
	ort = Vector3(9.6, 0, -18)
	ort_ry = PI * 0.5
	weit = 9.0
	titel = "Arschbomben-Wettbewerb"


static func wipp(u: float) -> float:
	return sin(u * 4.6)


## 0 = schlecht abgesprungen, 1 = ganz oben
static func hoch(ab_: float) -> float:
	return 0.5 + 0.5 * wipp(ab_)


static func start(ab_: float) -> Vector3:
	return BRETT + Vector3(0, 0.05 + LANG * sin(wipp(ab_) * 0.09), -LANG)


static func schwung(ab_: float) -> float:
	return sqrt(2.0 * G * (0.7 + 1.9 * hoch(ab_)))


static func flugzeit(ab_: float) -> float:
	var v := schwung(ab_)
	return (v + sqrt(v * v + 2.0 * G * (start(ab_).y - WASSER))) / G


static func bahn(ab_: float, t: float) -> Vector3:
	return start(ab_) + Vector3(0, schwung(ab_) * t - 0.5 * G * t * t, -1.5 * t)


## Wie gut war die Kugel? rest = Sekunden vor dem Wasser, unter 0 = gar nicht
static func kugel_gut(rest: float) -> float:
	return 0.0 if rest < 0.0 else 1.0 - clampf((rest - 0.22) / 0.75, 0.0, 0.85)


static func noten(ab_: float, kugel: float, saat: int) -> Array:
	var rest := -1.0 if kugel < 0.0 else flugzeit(ab_) - kugel
	return range(3).map(func(j): return clampi(roundi(1.0 + 4.0 * hoch(ab_) + 5.0 * kugel_gut(rest) + [-1, 0, 0, 0, 1][hash([saat, j]) % 5]), 1, 10))


func aufbau() -> void:
	modell("k_turm")
	brett_ = modell("k_brett", BRETT)
	fk.kollision(node, [[Vector3(1.9, 2.7, 2.4), Vector3(0, 1.35, 0.5)]])
	modell("k_jurytisch", Vector3(6.2, 0, -9.6), node, 1.0, PI * 0.5)
	fk.kollision(node, [[Vector3(1.6, 1.0, 4.6), Vector3(6.5, 0.5, -9.6)]])
	tafel_ = tafel_schild(Vector3(-2.4, 0, 1.6), PI * 0.85)
	_schild()
	figs = []
	frosche = []
	kellen = []
	if headless:
		return
	for j in 3:
		var fr := tier("frosch", Vector3(7.15, 0.55, -8.1 - 1.5 * j), PI * 0.5, 1.15)
		var ke := modell("k_kelle", Vector3(5.95, 0.7, -8.1 - 1.5 * j + 0.45), node, 0.9, PI * 0.5)
		var l: Label3D = fk.schild(ke, "", Vector3(0, 1.05, -0.04), 110, Color(0.75, 0.2, 0.15))
		ke.visible = false
		frosche.append(fr)
		kellen.append([ke, l])
	figs = [affe(), pingu(Vector3.ZERO, 0.0, 1.25)]
	for i in 2:
		figs[i].n.position = Vector3(1.6, 0, 2.6 + i * 1.2)


func _schild() -> void:
	if tafel_:
		var r_: Array = weiss("platsch", [])
		tafel_.text = tr("SPRUNGTURM\nRekord: %d von 30\n%s\nBauch: war rot.") % [int(r_[0]), str(r_[1])] if r_.size() == 2 else tr("SPRUNGTURM\nSpringen nur mit\nAnlauf, Mut und\nBadehose.")


func name_von(k: int) -> String:
	return main._pname(k) if k > 0 else str(TIERE_[-1 - k][0])


func dran() -> int:
	return int(d[0][int(d[1])]) if d.size() == 6 and int(d[1]) < d[0].size() else 0


# ---------------------------------------------------------------- Host

func los() -> void:
	var l := spieler.duplicate()
	for i in clampi(3 - spieler.size(), 0 if spieler.size() > 2 else 1, 2):
		l.append(-1 - i)
	l.shuffle()
	setze("bereit", spieler, [l, 0, -1.0, -1.0, randi() % 10000, []])


func host(_delta: float) -> void:
	match phase:
		"bereit":
			if uhr > 2.5:
				_naechster(0)
		"sprung":
			var k := dran()
			var ab_ := float(d[2])
			if ab_ < 0.0:
				if k < 0 and uhr >= bot_plan[0] or uhr > WARTET:
					_drueck(uhr)
			else:
				if k < 0 and float(d[3]) < 0.0 and uhr - ab_ >= flugzeit(ab_) - bot_plan[1] and bot_plan[1] > 0.0:
					_drueck(uhr)
				if uhr - ab_ > flugzeit(ab_) + 0.35:
					_werten()
		"noten":
			if uhr > NOTEN_S:
				if int(d[1]) + 1 < d[0].size():
					_naechster(int(d[1]) + 1)
				else:
					_ende()
		"ende":
			if uhr > 9.0:
				setze("", [], [])


func _naechster(i: int) -> void:
	var n := d.duplicate(true)
	n[1] = i
	n[2] = -1.0
	n[3] = -1.0
	n[4] = randi() % 10000
	bot_plan = [randf_range(1.6, 4.5), randf_range(0.15, 0.8) if randf() < 0.75 else -1.0]
	setze("sprung", spieler, n)


func _drueck(u: float) -> void:
	var n := d.duplicate(true)
	if float(n[2]) < 0.0:
		n[2] = u
	elif float(n[3]) < 0.0 and u - float(n[2]) > 0.25 and u - float(n[2]) < flugzeit(n[2]):
		n[3] = u - float(n[2])
	else:
		return
	setze("sprung", spieler, n, uhr)


func _werten() -> void:
	var n := d.duplicate(true)
	var p := noten(n[2], n[3], n[4])
	n[5].append([name_von(dran()), p[0] + p[1] + p[2], dran()])
	setze("noten", spieler, n)


func _ende() -> void:
	var l: Array = d[5].duplicate(true)
	l.sort_custom(func(a, b): return a[1] > b[1] or a[1] == b[1] and a[2] > b[2])
	for x in l:
		if x[2] in spieler:
			lohn(x[2], "platsch", 4.0 if x == l[0] else 1.5, "Schönster Platscher des Tages. Der Pool ist jetzt leer, danke." if x == l[0] else "Nass bist du jedenfalls geworden.")
	var r_: Array = weiss("platsch", [0, ""])
	if l.size() > 0 and int(l[0][2]) > 0 and int(l[0][1]) > int(r_[0]):
		merken("platsch", [l[0][1], l[0][0]])
	var n := d.duplicate(true)
	n[5] = l
	setze("ende", spieler, n)


func gegangen(s: int) -> void:   # wer geht, springt nicht mehr
	if d.size() != 6:
		return
	var i: int = d[0].find(s)
	if i < 0:
		return
	var n := d.duplicate(true)
	if i > int(n[1]) or i == 0 and phase == "bereit":
		n[0].remove_at(i)
	else:
		n[0][i] = -1   # mitten im Sprung: ein Affe übernimmt
	d = n


## u = die Uhr beim Springer, damit eine langsame Leitung nichts kostet. Mehr als eine halbe Sekunde glaubt der Host nicht
@rpc("any_peer", "call_local", "reliable")
func req_drueck(u: float) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and phase == "sprung" and dran() == s and is_finite(u):
		_drueck(clampf(u, maxf(0.0, uhr - 0.5), uhr + 0.1))


# ---------------------------------------------------------------- Alle

func neu(war: String) -> void:
	_schild()
	if phase == "bereit" and war == "warte" and bin_dabei():
		fk.feld.nimm(self, true)
		if not headless:
			main.notify_local("Spring ab, wenn das Brett oben ist. Und kurz vor dem Wasser: Kugel!")
	if phase == "sprung":
		if war != "sprung":
			geplatscht = false
			ton("trillerpfeife", Vector3(6, 1, -9), -8.0)
		elif d.size() == 6 and float(d[2]) >= 0.0 and float(d[3]) < 0.0:
			ton("boing", BRETT, 0.0, 0.8)
	elif phase == "noten":
		_noten_zeigen()
	elif phase == "ende":
		ton("fanfare", Vector3.ZERO, -4.0)
	if phase != "noten":
		for k in kellen:
			k[0].visible = false
	if phase in ["", "ende"]:
		fk.feld.lass(self)
	if war in ["sprung", "noten"] and phase in ["", "ende"] and bin_dabei() and node:
		hinstellen(Vector3([-1.6, -2.6, 2.4, 3.4][maxi(0, spieler.find(ich_id())) % 4], 0.1, 1.0), Vector3(0, 0, -5))
	if phase == "" and node and not headless:
		for p in main.players_node.get_children():
			if talort().innen(p.global_position):
				p.model.rotation.x = 0.0


func raus() -> void:
	if is_instance_valid(main.local_player) and node:
		main.local_player.model.rotation = Vector3.ZERO
		hinstellen(Vector3(-2.0, 0.1, 1.0), Vector3(0, 0, -5))
	super()


func _noten_zeigen() -> void:
	if headless or node == null or d.size() != 6:
		return
	var p := noten(d[2], d[3], d[4])
	for j in 3:
		kellen[j][1].text = str(p[j])
		kellen[j][0].visible = true
	var j := randi() % 3
	rede(frosche[j], 1.7, (BAUCH if float(d[3]) < 0.0 else LOB if p[j] >= 9 else GEHT)[j], 3.8)
	ton("quak", Vector3(7, 1, -9.6), 0.0)
	if p[0] + p[1] + p[2] >= 24:
		ton("applaus", Vector3(4, 1, -8), -4.0)


func bild(delta: float) -> void:
	if phase == "" and not nah(45.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	var k := dran()
	var ab_ := float(d[2]) if d.size() == 6 else -1.0
	var wippt := phase == "sprung" and ab_ < 0.0
	brett_.rotation.x = 0.09 * wipp(uhr) if wippt else 0.05 * sin(t * 22.0) * exp(-3.0 * (uhr - ab_)) if phase == "sprung" else 0.0
	for j in frosche.size():
		frosche[j].kopf.rotation.x = 0.08 * sin(t * 1.6 + j)
		frosche[j].arm_l.rotation.x = 2.4 + 0.3 * sin(t * 9.0) if phase == "noten" else 0.7
		frosche[j].arm_r.rotation.x = frosche[j].arm_l.rotation.x
	if phase in ["bereit", "sprung", "noten"] and d.size() == 6:
		var n := 0
		for s in d[0]:
			if s != k or phase == "bereit":
				_steht(s, Vector3(1.7 + 0.9 * (n % 2), 0, 1.6 + n * 0.9), t)
				n += 1
		if phase != "bereit":
			_springer(k, ab_, t)
	else:
		for i in figs.size():
			_steht(-1 - i, Vector3(1.7 + 0.9 * i, 0, 2.6 + i), t)
	if fk.feld.wer == self and fk.feld.kam:
		var c: Camera3D = fk.feld.kam
		var von := Vector3(-8.2, 3.7, -7.5)
		var zu := Vector3(1.5, 1.7, -5.6)
		if phase == "noten" and uhr > 0.8:
			von = Vector3(-1.8, 2.3, -9.0)
			zu = Vector3(6.4, 1.3, -9.4)
		c.global_transform = c.global_transform.interpolate_with(Transform3D(Basis(), welt(von)).looking_at(welt(zu), Vector3.UP), 1.0 - exp(-delta * 5.0))
		c.fov = 58.0
	tafel(bin_dabei() and phase != "", 620.0, 112.0 if phase != "ende" else 52.0 + 32.0 * (d[5].size() if d.size() == 6 else 0))


func _steht(k: int, p: Vector3, t: float) -> void:
	if k > 0:
		if halte(k, p, 0.0) != null and k == ich_id():
			main.local_player.yaw = ort_ry
		return
	var f: Dictionary = figs[-1 - k]
	f.n.position = p
	f.n.rotation = Vector3(0, 0.25 * sin(t * 0.7 + k), 0)
	f.k.position = Vector3.ZERO


## Der Springer: wippt, fliegt, platscht, taucht auf
func _springer(k: int, ab_: float, t: float) -> void:
	var p := start(uhr)
	var rx := 0.0
	var kugel := false
	var arme := 0.4 + 0.5 * wipp(uhr)
	if ab_ >= 0.0:
		var u := uhr - ab_ if phase == "sprung" else 99.0
		var T := flugzeit(ab_)
		if u < T:
			p = bahn(ab_, u)
			kugel = float(d[3]) >= 0.0 and u >= float(d[3])
			rx = -TAU * 1.0 * (u - float(d[3])) / maxf(0.2, T - float(d[3])) if kugel else -1.35 * smoothstep(0.35, 1.0, u / T)
			arme = 2.9 if not kugel else 1.3
		else:
			var z := bahn(ab_, T)
			p = Vector3(z.x, -2.6 + 1.75 * smoothstep(0.6, 1.3, u - T if phase == "sprung" else uhr + 0.35) + 0.05 * sin(t * 2.0), z.z)
			arme = 2.6
			if not geplatscht:
				geplatscht = true
				_platsch(Vector3(z.x, WASSER, z.z), hoch(ab_), float(d[3]) >= 0.0)
	if k > 0:
		var pl = halte(k, p, 0.0)
		if pl == null:
			return
		pl.model.rotation.x = rx
		pl.arm_l.rotation = Vector3(arme, 0, -0.25)
		pl.arm_r.rotation = Vector3(arme, 0, 0.25)
		pl.leg_l.rotation.x = 1.9 if kugel else 0.0
		pl.leg_r.rotation.x = pl.leg_l.rotation.x
		if k == ich_id():
			pl.yaw = ort_ry
	elif -1 - k < figs.size():
		var f: Dictionary = figs[-1 - k]
		f.n.position = p + Vector3(0, 0.75 if ab_ >= 0.0 and not geplatscht else 0.0, 0)
		f.n.rotation = Vector3(rx, 0, 0)
		f.k.position.y = -0.75 if ab_ >= 0.0 and not geplatscht else 0.0
		if f.has("arm_l"):
			f.arm_l.rotation.x = arme
			f.arm_r.rotation.x = arme
			f.bein_l.rotation.x = 1.6 if kugel else 0.0
			f.bein_r.rotation.x = f.bein_l.rotation.x


func _platsch(p: Vector3, wie: float, kugel: bool) -> void:
	ton("platsch", p, 3.0, 0.75 if kugel else 1.1)
	if not kugel:
		ton("slap", p, 2.0, 0.7)
	for i in 3 + int(4.0 * wie):
		var w := i * 2.4
		main.chips(welt(p + Vector3(cos(w), 0, sin(w)) * (0.4 + 0.12 * i)), Color(0.62, 0.9, 0.97), 16)
	if nah(20.0):
		main.local_player.shake(0.15 + 0.25 * wie if kugel else 0.12)


func drueck() -> void:
	if phase != "sprung" or dran() != ich_id() or uhr - gedrueckt < 0.2 and uhr >= gedrueckt:
		return
	gedrueckt = uhr
	req_drueck.rpc_id(1, uhr)


func knopf(c: int, an: bool) -> bool:
	if c in [KEY_E, KEY_SPACE]:
		if an:
			drueck()
		return true
	return false


func finger(t: Control) -> Array:
	if phase != "sprung" or dran() != ich_id():
		return []
	var ab_ := float(d[2])
	return [t._k("platsch", "ru", Vector2(-160, -150), 122, "Hopp!" if ab_ < 0.0 else "Kugel!", "", {"tu": drueck, "hell": hoch(uhr) > 0.85 if ab_ < 0.0 else kugel_gut(flugzeit(ab_) - uhr + ab_) > 0.7})]


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	match phase:
		"warte":
			schrift(c, tr("Arschbomben: %d von 4 dabei") % spieler.size(), Vector2(0, 48), 27, GOLD, g.x, MITTIG)
			schrift(c, tr("Die Jury putzt sich schon die Brille."), Vector2(0, 86), 20, CREME, g.x, MITTIG)
		"bereit":
			schrift(c, tr("Alle Mann aufs Brett!"), Vector2(0, 66), 32, GOLD, g.x, MITTIG)
		"sprung":
			var ab_ := float(d[2])
			var ich := dran() == ich_id()
			var was := tr("%s springt") % tr(name_von(dran()))
			if ich:
				was = (tr("Tipp auf Hopp!, wenn das Brett oben ist") if main.mobile else tr("[E], wenn das Brett oben ist")) if ab_ < 0.0 else (tr("Kurz vor dem Wasser: Kugel!") if main.mobile else tr("Kurz vor dem Wasser: [E]"))
			schrift(c, was, Vector2(0, 42), 25, GOLD if ich else CREME, g.x, MITTIG)
			var b := g.x - 120.0
			var x := hoch(uhr) if ab_ < 0.0 else clampf((uhr - ab_) / flugzeit(ab_), 0.0, 1.0)
			c.draw_rect(Rect2(60, 64, b, 24), Color(0.3, 0.42, 0.5))
			c.draw_rect(Rect2(60 + b * 0.8, 64, b * 0.2, 24), Color(0.35, 0.65, 0.3))
			c.draw_circle(Vector2(60 + b * x, 76), 16.0, CREME)
		"noten":
			var x: Array = d[5][-1] if d[5].size() > 0 else ["", 0, 0]
			schrift(c, tr("%s: %d von 30 Punkten") % [tr(str(x[0])), int(x[1])], Vector2(0, 48), 28, GOLD, g.x, MITTIG)
			schrift(c, tr("Eine saubere Kugel!") if float(d[3]) >= 0.0 else tr("Ein Bauchplatscher! Rot steht dir."), Vector2(0, 86), 21, CREME, g.x, MITTIG)
		"ende":
			for i in d[5].size():
				schrift(c, tr("%d.  %s: %d Punkte") % [i + 1, tr(str(d[5][i][0])), int(d[5][i][1])], Vector2(0, 44 + i * 32), 24, GOLD if i == 0 else CREME, g.x, MITTIG)


func target(_p: Vector3) -> Array:
	if node == null or not phase in ["", "warte"] or bin_dabei():
		return []
	return ["platsch"] if fk.schaut(welt(Vector3(0, 1.4, 1.6)), 4.5, 0.6) or fk.schaut(welt(Vector3(-2.4, 1.4, 1.6)), 4.5, 0.7) else []


func prompt(_t: Array) -> String:
	return "[E] Vom Sprungturm: Arschbomben-Wettbewerb" if phase == "" else "[E] Mitmachen: Arschbomben"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	var oben := PI * 0.5 / 4.6
	var gut := noten(oben, flugzeit(oben) - 0.2, 1)
	var bauch := noten(PI * 1.5 / 4.6, -1.0, 1)
	print("PLATSCHER bester Sprung %s in %.1f s, Bauch %s in %.1f s" % [gut, flugzeit(oben), bauch, flugzeit(PI * 1.5 / 4.6)])
	if gut[0] + gut[1] + gut[2] < 26 or bauch[0] + bauch[1] + bauch[2] > 9:
		f.append("platscher: Noten falsch %s %s" % [gut, bauch])
	for a in [oben, 0.0, PI * 1.5 / 4.6]:
		var z := bahn(a, flugzeit(a))
		if absf(z.y - WASSER) > 0.02 or z.z > -3.4 or z.z < -15.5:
			f.append("platscher: landet nicht im Pool %s" % z)
	return f


func posen() -> void:
	var zeig := func(ph: String, dd: Array, u: float):
		main.ui_root.visible = true
		stand("warte", [1], [], 0.0)
		stand("bereit", [1], dd, 0.0)
		stand(ph, [1], dd, u)
	bild_pose("platsch_turm", Vector3(-7.0, 0, 3.5), Vector3(1, 0, -4), 0.1)
	bild_pose("platsch_brett", Vector3(2, 0, 2), Vector3(0, 0, -5), 0.0, func(): zeig.call("sprung", [[1, -1, -2], 0, -1.0, -1.0, 3, []], 0.0), 1.6)
	bild_pose("platsch_flug", Vector3(2, 0, 2), Vector3(0, 0, -5), 0.0, func():
		zeig.call("sprung", [[1, -1, -2], 0, 0.34, 1.0, 3, []], 0.0)
		await get_tree().create_timer(1.2).timeout
		uhr = 1.0, 0.35)
	bild_pose("platsch_noten", Vector3(2, 0, 2), Vector3(0, 0, -5), 0.0, func():
		zeig.call("sprung", [[1, -1, -2], 0, 0.34, 1.6, 3, []], 2.5)
		stand("noten", [1], [[1, -1, -2], 0, 0.34, 1.6, 3, [["Du", 28, 1]]], 0.0), 2.2)
