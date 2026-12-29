extends "res://fernort.gd"
## Runde 215, Zone 4: Herr Schnorchel, ein Ameisenbär mit Zylinder und Staubsauger-Nase. Er saugt seine Lichtung sauber, ein Laubhaufen nach dem anderen.
## [E] stellt ihn stärker. Auf Stufe drei zieht es sogar euch zur Düse. Ist der Beutel voll, klopft ihn aus: Es regnet Laub, Fundsachen und Ameisen am Fallschirm.
## Der Host sagt, wohin er geht. Stand: prog.fern.ameisenbaer {h: gesaugte Haufen, l: Stufe, b: wie oft ausgeklopft}

const PLATZ := AABB(Vector3(-5.6, 0, -5.4), Vector3(11.2, 2.9, 10.8))
const HAUFEN := [Vector3(-3.6, 0, -2.6), Vector3(-0.6, 0, -3.8), Vector3(3.0, 0, -3.2), Vector3(4.2, 0, 0.2), Vector3(2.6, 0, 3.0), Vector3(-0.8, 0, 3.9), Vector3(-3.8, 0, 2.0), Vector3(0.6, 0, 0.0)]
const TEMPO := [1.0, 1.6, 2.4]
const SAUG := [3.4, 2.4, 1.6]
const DUESE := 2.75           # so weit vor dem Bauch saugt er
const SCHLAEGE := 3
const NEUES_LAUB := 75.0
const HALLO := ["Schnorchel mein Name. Ich sauge hier nur schnell durch.", "Bitte Füße hoch! Ordnung ist das halbe Leben!", "Ameisen? Nur aus Versehen. Ich lasse alle wieder frei!", "Diese Blätter! Kaum bin ich fertig, wird es wieder Herbst."]
const STUFE := ["Stufe eins. Flüsterleise. Sozusagen.", "Stufe zwei! Halten Sie Ihren Hut fest!", "STUFE DREI! TURBO! ICH KANN NICHT MEHR ANHALTEN!"]
const VOLL := "Hmpf! Voll! Mein Beutel platzt gleich! Bitte einmal ausklopfen!"
const FUNDE := ["Eine Socke. Nur eine. Wie immer.", "Drei Knöpfe und ein halber Keks!", "Der Hausschlüssel vom Dachs! Den sucht er seit Mai.", "Ein Gebiss! Wem gehört das? Ach, meins.", "Ein Brief: Lieber Schnorchel, bitte leiser saugen!", "Zwei Murmeln und eine sehr beleidigte Schnecke."]

var tier: Node3D
var kopf: Node3D
var schlauch: Node3D
var beutel: Node3D
var schwanz: Node3D
var beine: Array = []
var haufen: Array = []
var ziel := 7
var ort_ := Vector3(0, 0, -1.0)
var ry := 0.0
var saug_t := 0.0             # so lange saugt er noch
var gruss := false
var blaehung := 0.0
var brumm := 0.0
# Host
var takt := 2.0
var schlag := 0
var laub_t := 0.0


func _init() -> void:
	glb = "res://models/tiere215.glb"
	_fern("ameisenbaer", 4, 6.0, "Herr Schnorchel", "Lumi: Hör mal, da staubsaugt jemand. Mitten im Wald!")


func aufbau() -> void:
	tier = gelenk(ort_)
	fern("ScLeib", Vector3.ZERO, tier)
	kopf = gelenk(Vector3(0, 1.25, -1.0), tier)
	fern("ScKopf", Vector3.ZERO, kopf)
	schlauch = fern("ScSchlauch", Vector3(0, -0.07, -0.72), kopf)
	schwanz = fern("ScSchwanz", Vector3(0, 1.0, 0.95), tier)
	beutel = gelenk(Vector3(0, 1.38, 0.15), tier)
	fern("ScBeutel", Vector3.ZERO, beutel)
	beine = []
	for sx in [-0.3, 0.3]:
		for z in [-0.5, 0.62]:
			beine.append(fern("ScBein", Vector3(sx, 0.8, z), tier))
	haufen = []
	for i in HAUFEN.size():
		var h := fern("ScLaub", HAUFEN[i], null, 0.85 + 0.1 * (i % 3))
		h.rotation.y = i * 1.3
		haufen.append(h)
	_stand()
	blaehung = voll_n() / 8.0


func voll_n() -> int:
	var n := 0
	for i in 8:
		n += (x("h") >> i) & 1
	return n


func stufe() -> int:
	return clampi(x("l"), 0, 2)


func _stand() -> void:
	for i in haufen.size():
		haufen[i].visible = (x("h") >> i) & 1 == 0


# ---------------------------------------------------------------- Host

func host(delta: float) -> void:
	if voll_n() >= 8:
		return
	if laub_t > 0.0:
		laub_t -= delta
		if laub_t <= 0.0:
			melde("laub", [])
		return
	if leute(26.0).is_empty():
		return
	takt -= delta
	if takt > 0.0:
		return
	# der nächste Haufen, der noch liegt
	var best := -1
	var ab_ := 99.0
	for i in 8:
		if (x("h") >> i) & 1 == 0 and HAUFEN[i].distance_to(HAUFEN[ziel]) < ab_:
			ab_ = HAUFEN[i].distance_to(HAUFEN[ziel])
			best = i
	if best < 0:
		return
	var hin: float = maxf(0.0, ort_.distance_to(HAUFEN[best]) - DUESE) / TEMPO[stufe()] + 1.2
	melde("geh", [best, hin])
	ziel = best
	takt = hin + SAUG[stufe()] + 0.6
	var nr_ := best
	get_tree().create_timer(hin + SAUG[stufe()]).timeout.connect(func():
		if is_inside_tree() and voll_n() < 8 and (x("h") >> nr_) & 1 == 0:
			_weg(nr_))


func _weg(i: int) -> void:
	merke("h", x("h") | (1 << i))
	melde("weg", [i, voll_n() >= 8])
	schlag = 0


func tat(s: int, i: int) -> void:
	if i == 0 and voll_n() < 8:
		merke("l", (stufe() + 1) % 3)
		melde("stufe", [stufe()])
	elif i == 1 and voll_n() >= 8:
		schlag += 1
		if schlag < SCHLAEGE:
			melde("klopf", [schlag])
			return
		merke("h", 0)
		merke("b", x("b") + 1)
		laub_t = NEUES_LAUB
		takt = 2.0
		melde("platz", [randi() % FUNDE.size(), x("b")])
		lohn(leute(9.0), "samen", 2, "Im Staubbeutel war auch etwas für dich.")
		if x("b") == 5:
			main._send_team(0, "%s hat Herrn Schnorchels Beutel zum fünften Mal ausgeklopft. Er nennt euch jetzt Kollegen." % main._pname(s))


func fx(was: String, d: Array) -> void:
	match was:
		"geh":
			ziel = int(d[0])
		"weg":
			var i := int(d[0])
			haufen[i].visible = false
			ton("plumps", HAUFEN[i], -4.0, 1.4)
			if d[1]:
				sagen(VOLL, ort_ + Vector3(0, 3.0, 0), 6.0)
				ton("boing", ort_, 0.0, 0.6)
		"stufe":
			sagen(STUFE[int(d[0])], ort_ + Vector3(0, 3.0, 0), 3.0)
			ton("klack", ort_)
			ton("balg", ort_, 0.0, 1.0 + 0.3 * int(d[0]))
		"klopf":
			ton("bumm", ort_, -4.0, 1.3)
			main.chips(tier.global_transform * Vector3(0, 2.4, 0.2), Color(0.75, 0.68, 0.55), 18)
			pop(beutel, 0.3)
			sagen(["Hatschi! Weiter!", "Fester! Da klemmt noch etwas!"][clampi(int(d[0]) - 1, 0, 1)], ort_ + Vector3(0, 3.0, 0), 2.0)
		"platz":
			_regen()
			sagen(FUNDE[int(d[0])], ort_ + Vector3(0, 3.0, 0), 6.0)
		"laub":
			_stand()
			for h in haufen:
				h.scale = Vector3.ONE * 0.95
				pop(h, 0.4)
			ton("raschel", Vector3.ZERO, 0.0, 0.8)
			sagen("Ach nein. Schon wieder Herbst. Dann mal los!", ort_ + Vector3(0, 3.0, 0), 4.0)


## Alles fliegt heraus: Laub, und die Ameisen schweben am Fallschirm herunter
func _regen() -> void:
	ton("bumm", ort_, 2.0, 0.9)
	ton("huiii", ort_, -2.0, 1.4)
	var oben_: Vector3 = tier.global_transform * Vector3(0, 2.4, 0.2)
	for c in [Color(0.85, 0.5, 0.16), Color(0.9, 0.7, 0.25), Color(0.45, 0.68, 0.23)]:
		main.chips(oben_, c, 14 if main.mobile else 30)
	main.confetti_at(oben_ + Vector3(0, 1, 0))
	var n := 5 if main.mobile else 9
	for i in n:
		var a := fern("ScAmeise", ort_ + Vector3(0, 2.4, 0), null, 1.3)
		var w := TAU * i / n
		var ob := ort_ + Vector3(cos(w) * 1.6, 5.0 + 0.4 * (i % 3), sin(w) * 1.6)
		var un := ort_ + Vector3(cos(w) * 3.2, 0.12, sin(w) * 3.2)
		var tw := a.create_tween()
		tw.tween_property(a, "position", ob, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_method(func(t: float):
			a.position = ob.lerp(un, t) + Vector3(sin(t * 12.0 + i) * 0.3, 0, 0)
			a.rotation.z = sin(t * 12.0 + i) * 0.25, 0.0, 1.0, 5.0 + 0.3 * i)
		tw.tween_interval(1.0)
		tw.tween_property(a, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(a.queue_free)


# ---------------------------------------------------------------- Bewegung

func bild(delta: float) -> void:
	var ich := naechster(16.0)
	blaehung = move_toward(blaehung, voll_n() / 8.0, delta * 0.6)
	var voll := voll_n() >= 8
	beutel.scale = Vector3.ONE * (0.24 + 0.36 * blaehung) * (1.0 + (0.05 * sin(uhr * 9.0) if voll else 0.0))
	if ich == Vector3.INF:
		gruss = false
		return
	if not gruss:
		gruss = true
		_stand()
		sagen(VOLL if voll else HALLO[randi() % HALLO.size()], ort_ + Vector3(0, 3.0, 0), 5.0)
	var da: bool = (x("h") >> ziel) & 1 == 0 and haufen[ziel].visible
	var hin: Vector3 = HAUFEN[ziel] - ort_
	var laeuft: bool = da and not voll and hin.length() > DUESE + 0.05
	if da and not voll:
		ry = rotate_toward(ry, atan2(-hin.x, -hin.z), delta * 1.8)
	if hin.length() < DUESE - 0.4 and da:   # zu nah dran: ein paar Schritte zurück
		ort_ -= hin.normalized() * delta
		laeuft = true
	elif laeuft:
		ort_ += hin.normalized() * minf(TEMPO[stufe()] * delta, hin.length() - DUESE)
	ort_.y = 0.0
	tier.position = ort_
	tier.rotation.y = ry
	var saugt: bool = da and not voll and not laeuft
	for i in 4:
		beine[i].rotation.x = 0.5 * sin(uhr * 7.0 * TEMPO[stufe()] + (PI if i in [1, 2] else 0.0)) if laeuft else 0.0
	kopf.rotation.y = 0.35 * sin(uhr * (4.0 + 3.0 * stufe())) if saugt else 0.12 * sin(uhr * 1.1)
	kopf.rotation.x = -0.05 if saugt else 0.12
	schlauch.scale = Vector3.ONE * (1.0 + (0.05 * sin(uhr * 30.0) if saugt else 0.0))
	schwanz.rotation.y = 0.4 * sin(uhr * (9.0 if saugt else 2.4))
	if not saugt:
		return
	var p: Vector3 = haufen[ziel].position
	haufen[ziel].scale = haufen[ziel].scale.move_toward(Vector3.ONE * 0.15, delta * 0.5 / SAUG[stufe()] * 1.6)
	brumm -= delta
	if brumm <= 0.0:
		brumm = 0.62
		ton("pusten", p, -2.0 + 2.0 * stufe(), 0.7 + 0.25 * stufe())
		main.chips(wo(p + Vector3(0, 0.5, 0)), Color(0.85, 0.55, 0.2), 5)
	# Stufe drei zieht auch an Leuten: spürbar, aber wer geht, kommt immer weg
	var lp = main.local_player
	var zu: Vector3 = p - ich_hier()
	zu.y = 0.0
	if stufe() == 2 and lp.ride_t < 0.0 and zu.length() < 5.5 and zu.length() > 0.9:
		lp.push = node.global_basis * zu.normalized() * 2.2


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	return ["tier"] if drin and fk.schaut(wo(ort_ + Vector3(0, 1.2, 0)), 4.2, 0.72) else []


func prompt(_t: Array) -> String:
	if voll_n() >= 8:
		return "[E] Den Beutel ausklopfen"
	return ["[E] Schnorchel auf Stufe zwei stellen", "[E] Schnorchel auf Stufe drei stellen", "[E] Schnorchel wieder leiser stellen"][stufe()]


func use(_t: Array) -> void:
	will(1 if voll_n() >= 8 else 0)


func tier_liste() -> Array:
	return [["schnorchel", tier, 2.6, "ameisenbaer", "Herr Schnorchel", kopf]] if drin else []


func tier_von(_t: Array) -> String:
	return "schnorchel" if voll_n() < 8 else ""


func probe() -> Array:
	var f := []
	tat(1, 0)
	tat(1, 0)
	if stufe() != 2:
		f.append("schnorchel: Stufe %d" % stufe())
	tat(1, 1)
	if x("b") != 0:
		f.append("schnorchel: Beutel zu früh leer")
	takt = 0.0
	laub_t = 0.0
	host(0.1)
	for i in 40:
		bild(0.1)
	if ort_.distance_to(HAUFEN[ziel]) > DUESE + 0.2:
		f.append("schnorchel kommt nicht an: %s" % ort_)
	for i in 8:
		_weg(i)
	for i in SCHLAEGE:
		tat(1, 1)
	if x("b") != 1 or voll_n() != 0 or fk.heute_n(1, "fern_ameisenbaer") != 1:
		f.append("schnorchel: Beutel %d, Haufen %d" % [x("b"), voll_n()])
	laub_t = 0.05
	host(0.1)
	return f


func bilder() -> Array:
	return [["schnorchel", Vector3(3.2, 0.0, -5.4), Vector3(0, 0, -0.5), 0.45, func():
			merke("h", 28)
			_stand()
			await get_tree().create_timer(3.0).timeout, 0.0],
		["schnorchel_voll", Vector3(-3.4, 0.0, -5.4), Vector3(0, 0, -0.5), 0.45, func():
			merke("h", 255)
			_stand()
			blaehung = 1.0
			await get_tree().create_timer(0.3).timeout
			tat(1, 1)
			tat(1, 1)
			tat(1, 1)
			await get_tree().create_timer(1.8).timeout, 0.15]]
