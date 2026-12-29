extends "res://kurspiel.gd"
## Runde 219 (Idee i33): Frau von Plansch, das Nilpferd im Whirlpool. Sie lässt nur hinein, wer die richtigen Badesachen anhat. Aus drei Kisten zieht
## man Kopf, Bauch und Füße an (alle sehen es), dann urteilt sie. Was sie heute schön findet, ist für jeden etwas anderes und wechselt jeden Camp-Tag.
## Wer falsch angezogen ist, bekommt eine Dusche aus der Nase. Bis zu vier Leute sitzen drin und hören ihren Klatsch.
## Stand: prog.kur.enten = so viele Quietsche-Enten schwimmen auf dem Rand (jedes gelungene Bad eine, bis 12), prog.kur.bad {Name: wie oft}

const KISTEN := [Vector3(-5.0, 0, -1.6), Vector3(-5.6, 0, 0.9), Vector3(-5.0, 0, 3.4)]
const WAS := ["Kopf", "Bauch", "Füße"]
const NAMEN := [["Badekappe", "Zylinder", "Taucherbrille", "Strohhut"], ["Schwimmring", "Fliege", "Rettungsweste", "Blumenkette"], ["Flossen", "Gummistiefel", "Hasen-Pantoffeln", "Socken in Sandalen"]]
const NACKT := ["Oben ohne? In MEINEM Becken?", "Nichts um den Bauch? Mir wird schlecht.", "Barfuß! Ich rufe die Polizei! Die Fuß-Polizei!"]
const PFUI := [
	["Badekappe? Du siehst aus wie ein Ei mit Problemen.", "Ein Zylinder! Bist du ein Bad-Gast oder ein Schornstein?", "Mit der Brille siehst du mich ja scharf. Weg damit!", "Unter diesem Hut könnte eine Familie wohnen."],
	["Der Ring ist aus Gummi. Du hoffentlich nicht.", "Eine Fliege? Hier drin wird nicht geheiratet!", "Eine Rettungsweste? Es ist einen Meter tief, du Held.", "Blumen am Hals. Ich habe die schon gegessen gesehen."],
	["Flossen! Quak, quak. Der Froschteich ist woanders.", "Gummistiefel im Wasser. Wozu? WOZU?", "Die Hasen gucken mich an. Beide.", "Socken in Sandalen. Ich muss mich setzen. Ich sitze schon."]]
const LOB := ["Der Kopf ist ein Gedicht.", "Der Bauch: ein Traum.", "Die Füße dürfen bleiben."]
const JA := ["Endlich jemand mit Geschmack! Rein mit dir, Schätzchen!", "Perfekt! Ich weine gleich. Rutsch rüber!", "So und nicht anders! Nimm Platz, aber nicht auf meinem Schwanz."]
const KLATSCH := ["Die Eule weiß alles. Außer, wann man geht.", "Das waren die Düsen. Wirklich. Hör auf zu lachen!", "Ich war mal Ballett-Tänzerin. Die Bühne gibt es nicht mehr.", "Der Kellner? Der trägt seinen Frack auch im Bett.", "Das Faultier hat mir geschrieben. Der Brief ist von 1987.", "Setz dich gerade hin. Du wellst dich schon.", "Früher war das Wasser nasser.", "Ich mache hier Diät. Ich esse nur, was hereinfällt."]

var kopf_n := {}
var frau := {}
var wasser: Node3D
var zeitung: Node3D
var enten: Array = []
var kleid := {}                # alle: Spieler -> [Kopf, Bauch, Füße], 0 = nichts
var sachen := {}               # Bild: Spieler -> [Knoten]
var koerper: StaticBody3D
var satz_t := 4.0
var schimpf := 0.0
var tafel_: Label3D
var drin_war := false


func _init() -> void:
	super()
	ort = Vector3(-15, 0, 17)
	ort_ry = -1.0
	weit = 9.0
	titel = "Whirlpool"


## Das findet sie heute schön: drei Zahlen von 1 bis 4
static func wunsch(tag: int, wer: String) -> Array:
	var h := absi(hash("%s|%d|plansch" % [wer, tag]))
	return [1 + h % 4, 1 + (h / 4) % 4, 1 + (h / 16) % 4]


static func passt(an: Array, w: Array) -> Array:
	return range(3).map(func(i): return int(an[i]) == int(w[i]))


func aufbau() -> void:
	modell("k_wanne", Vector3(0, 0, 1.5))
	koerper = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 2.7
	c.height = 1.0
	cs.shape = c
	cs.position = Vector3(0, 0.5, 1.5)
	koerper.add_child(cs)
	node.add_child(koerper)
	var boxen := []
	for i in 3:
		var ry: float = PI * 0.5 + [0.35, 0.0, -0.35][i]
		var k := modell("k_kiste", KISTEN[i], node, 1.0, ry + PI)
		fk.schild(k, tr(WAS[i]).to_upper(), Vector3(0, 0.45, -0.52), 60, Color(1, 0.96, 0.85))
		boxen.append([Vector3(1.4, 1.0, 1.6), KISTEN[i] + Vector3(0, 0.5, 0)])
	modell("k_spiegel", Vector3(-2.9, 0, 5.6), node, 1.0, 0.45)
	fk.kollision(node, boxen)
	tafel_ = tafel_schild(Vector3(4.2, 0, -1.4), -0.35)
	_schild()
	if headless:
		return
	wasser = modell("k_badewasser", Vector3(0, 0.8, 1.5))
	frau = tier("hippo", Vector3(0, 0.12, 2.75), 0.0, 0.95)
	modell("k_haube", Vector3(0, 0.52, 0.05), frau.kopf, 1.15)
	modell("k_sonnenbrille", Vector3(0, 0.74, -0.62), frau.kopf, 1.0)
	zeitung = modell("k_zeitung", Vector3(0, 0.75, -1.45), frau.k, 1.1)
	enten = []
	_enten()


func _schild() -> void:
	if tafel_:
		tafel_.text = tr("WHIRLPOOL\nEintritt nur mit\nrichtigen Badesachen.\nWas richtig ist,\nbestimme ich.")


func _enten() -> void:
	if headless or node == null:
		return
	while enten.size() < mini(12, int(weiss("enten", 0))):
		var w := enten.size() * TAU / 12.0 + 0.25
		enten.append(modell("k_ente", Vector3(cos(w) * 2.52, 1.02, 1.5 + sin(w) * 2.52), node, 0.9, -w + PI * 0.5))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_zieh(was: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or was < 0 or was > 2 or s in spieler or not da(s):
		return
	var a: Array = kleid.get(s, [0, 0, 0]).duplicate()
	a[was] = 1 + int(a[was]) % 4
	kleid_fx.rpc(s, a)


@rpc("authority", "call_local", "reliable")
func kleid_fx(s: int, a: Array) -> void:
	if a.is_empty():
		kleid.erase(s)
	else:
		kleid[s] = a
	_anziehen(s)


@rpc("any_peer", "call_local", "reliable")
func req_rein() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or s in spieler or spieler.size() >= 4 or not da(s) or talort().beschaeftigt(s, self):
		return
	var nm: String = main._pname(s)
	var a: Array = kleid.get(s, [0, 0, 0])
	var gut := passt(a, wunsch(main.draussen.klima.tage(), nm))
	if false in gut:
		urteil_fx.rpc(s, a, gut)
		return
	if fk.heute_frei(s, "kurbad", 1):
		var b: Dictionary = weiss("bad", {}).duplicate()
		b[nm] = int(b.get(nm, 0)) + 1
		merken("bad", b)
		merken("enten", mini(12, int(weiss("enten", 0)) + 1))
	fk.buff(s, "sauber", 360.0)
	lohn(s, "kurbad", 3.0, "Frau von Plansch lässt dich in den Whirlpool. Blitzsauber: +10 % Lauf-Tempo für 6 Minuten!", 1)
	setze("bad", spieler + [s], [s])


func _process(delta: float) -> void:
	super(delta)
	if main and main.in_game and multiplayer.is_server():   # wer das Tal verlässt, zieht sich wieder um
		for s in kleid.keys():
			var p = main._player(s)
			if p == null or not talort().innen(p.global_position):
				kleid_fx.rpc(s, [])
				break
	if bin_dabei() != drin_war and koerper and is_instance_valid(koerper) and is_instance_valid(main.local_player):
		drin_war = bin_dabei()
		if drin_war:
			main.local_player.add_collision_exception_with(koerper)
		else:
			main.local_player.remove_collision_exception_with(koerper)


func fuer_neue(id: int) -> void:
	super(id)
	for s in kleid:
		kleid_fx.rpc_id(id, s, kleid[s])


# ---------------------------------------------------------------- Alle

func _anziehen(s: int) -> void:
	if headless:
		return
	for n in sachen.get(s, []):
		if is_instance_valid(n):
			n.queue_free()
	sachen.erase(s)
	var p = main._player(s)
	if p == null or not kleid.has(s):
		return
	var a: Array = kleid[s]
	var l := []
	if int(a[0]) > 0:
		l.append(_an("k_an0_%d" % a[0], p.head, Vector3(0, 0.14, 0), 1.12))
	if int(a[1]) > 0:
		l.append(_an("k_an1_%d" % a[1], p.model, Vector3(0, 0.86, 0), 1.1))
	if int(a[2]) > 0:
		for b in [p.leg_l, p.leg_r]:
			l.append(_an("k_an2_%d" % a[2], b, Vector3(0, -0.52, 0), 1.15))
	sachen[s] = l
	main.play_sfx("stoff", p.global_position, -2.0)
	main.chips(p.global_position + Vector3(0, 1.0, 0), Color(1, 0.95, 0.8), 8)


func _an(name_: String, eltern: Node3D, p: Vector3, gr: float) -> MeshInstance3D:
	return modell(name_, p, eltern, gr)


@rpc("authority", "call_local", "reliable")
func urteil_fx(s: int, a: Array, gut: Array) -> void:
	if headless or node == null or a.size() != 3 or gut.size() != 3:
		return
	var teile := []
	for i in 3:
		if gut[i]:
			teile.append(tr(LOB[i]))
	for i in 3:
		if not gut[i]:
			teile.append(tr(NACKT[i] if int(a[i]) == 0 else PFUI[i][int(a[i]) - 1]))
			break
	rede(frau, 2.5, " ".join(teile), 7.0)
	schimpf = 2.4
	ton("grunz", Vector3(0, 1.5, 2.5), 2.0, 0.6)
	var p = main._player(s)
	if p == null:
		return
	get_tree().create_timer(0.7).timeout.connect(func():   # Dusche aus der Nase
		if node == null or not is_instance_valid(p):
			return
		ton("spritz", Vector3(0, 1.5, 1.8), 2.0, 0.8)
		for k in 6:
			main.chips(welt(Vector3(0, 1.6, 1.6)).lerp(p.global_position + Vector3(0, 1.2, 0), k / 5.0), Color(0.6, 0.9, 1.0), 10)
		if p == main.local_player:
			p.push = main._flat(p.global_position - welt(Vector3(0, 0, 1.5))).normalized() * 9.0
			p.shake(0.3))


func neu(war: String) -> void:
	_enten()
	if headless or node == null or phase != "bad":
		return
	if d.size() == 1 and int(d[0]) in spieler and uhr < 0.5:
		ton("platsch", Vector3(0, 1, 1.5), 2.0)
		if frau:
			rede(frau, 2.5, JA.pick_random(), 5.0)
		satz_t = 7.0
	if bin_dabei() and war == "":
		main.notify_local("Lehn dich zurück und hör ihr zu. Oder tu so.")


func raus() -> void:
	if bin_dabei():
		main.local_player.global_position = welt(Vector3(0, 0.2, -3.4))
		main.local_player.model.rotation.x = 0.0
	super()


func bild(delta: float) -> void:
	if phase == "" and not nah(40.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	schimpf = maxf(0.0, schimpf - delta)
	wasser.position.y = 0.8 + 0.025 * sin(t * 5.0)
	wasser.rotation.y = t * 0.25
	var wach := schimpf > 0.0 or phase == "bad"
	frau.n.position.y = 0.12 + 0.04 * sin(t * 1.3)
	frau.kopf.rotation = Vector3(0.12 * sin(t * 14.0) if schimpf > 0.0 else -0.12 + 0.03 * sin(t * 0.9), 0.35 * sin(t * 0.7) if wach else 0.0, 0)
	zeitung.position.y = move_toward(zeitung.position.y, 0.05 if wach else 0.75, delta * 1.6)
	zeitung.visible = zeitung.position.y > 0.15
	for s in ["arm_l", "arm_r"]:
		frau[s].rotation.x = 0.25 * sin(t * 12.0) if schimpf > 0.0 else 0.25
	if fmod(t, 0.9) < delta and nah(20.0):
		main.chips(welt(Vector3(randf_range(-1.5, 1.5), 0.95, 1.0 + randf_range(-1.0, 1.0))), Color(0.9, 0.98, 1.0), 3)
	for i in enten.size():
		enten[i].rotation.z = 0.08 * sin(t * 2.0 + i)
	for i in spieler.size():
		var w: float = [-0.5, 0.5, -1.25, 1.25][i % 4]
		var p = halte(spieler[i], Vector3(sin(w) * 1.55, 0.02 + 0.03 * sin(t * 1.5 + i), 1.5 - cos(w) * 1.55), PI - w)
		if p:
			p.leg_l.rotation.x = 1.4 + 0.15 * sin(t * 3.0 + i)
			p.leg_r.rotation.x = 1.4 - 0.15 * sin(t * 3.0 + i)
			p.arm_l.rotation = Vector3(0.2, 0, -1.2)
			p.arm_r.rotation = Vector3(0.2, 0, 1.2)
	satz_t -= delta
	if satz_t < 0.0 and frau:
		satz_t = randf_range(8.0, 13.0)
		if phase == "bad":
			rede(frau, 2.5, KLATSCH.pick_random(), 6.0)
			if randf() < 0.5:
				ton("blubber", Vector3(0, 1, 1.5), 2.0, 0.7)
		elif nah(9.0):
			rede(frau, 2.5, ["Zieh dir was an! Kisten sind da drüben.", "Ohne Badesachen kein Bad. Ich habe Prinzipien. Und Zähne.", "Nicht starren. Anziehen!"].pick_random(), 4.5)


# ---------------------------------------------------------------- Benutzen

func taste() -> String:
	return "Aussteigen" if bin_dabei() and node else ""


func druck(an: bool) -> void:
	if an:
		raus()


func target(_p: Vector3) -> Array:
	if node == null or bin_dabei():
		return []
	for i in 3:
		if fk.schaut(welt(KISTEN[i] + Vector3(0, 0.6, 0)), 3.4, 0.75):
			return ["zieh", i]
	return ["rein"] if fk.schaut(welt(Vector3(0, 1.0, 1.2)), 5.6, 0.7) else []


func prompt(t: Array) -> String:
	if t[0] == "rein":
		return "[E] Darf ich hinein?"
	if t.size() < 2:
		return ""
	var a: Array = kleid.get(ich_id(), [0, 0, 0])
	return tr("[E] Anziehen: %s") % tr(NAMEN[int(t[1])][int(a[int(t[1])]) % 4])


func use(t: Array) -> void:
	if t[0] == "rein":
		req_rein.rpc_id(1)
	elif t.size() > 1:
		req_zieh.rpc_id(1, int(t[1]))


func selbsttest() -> Array:
	var f := []
	var alle_ := {}
	for i in 200:
		var w := wunsch(i, "Paul")
		alle_[str(w)] = true
		if w.any(func(x): return x < 1 or x > 4):
			f.append("nilpferd: Wunsch %s" % [w])
			break
	if alle_.size() < 30 or wunsch(3, "A") != wunsch(3, "A"):
		f.append("nilpferd: Wünsche wiederholen sich (%d)" % alle_.size())
	if passt([1, 2, 3], [1, 4, 3]) != [true, false, true]:
		f.append("nilpferd: urteilt falsch")
	return f


func posen() -> void:
	bild_pose("nilpferd_schimpft", Vector3(-1.2, 0, -5.4), Vector3(0, 0, 1.5), 0.02, func():
		kleid_fx(ich_id(), [4, 1, 4])
		urteil_fx(1, [4, 1, 4], [true, true, false]), 0.95)
	bild_pose("nilpferd_bad", Vector3(1.0, 0, -5.0), Vector3(0, 0, 1.5), 0.0, func():
		kleid_fx(ich_id(), [1, 1, 3])
		main.prog["kur"] = {"enten": 9}
		stand("bad", [1], [1], 0.0), 1.4)
