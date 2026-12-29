extends "res://weg219.gd"
## Runde 219, Zone 4: die Muckibude im Gummiwald. Gürteltier Manni hängt in einem Gummiband und zieht. Wer mitmacht, feuert ihn an: Jeder Ruf ist ein Schritt.
## Wird es still, zieht ihn das Gummi zurück. Schafft er es bis ganz hinten, macht es FLITSCH, und Manni fliegt als Kugel den Weg entlang.
## Je mehr Leute rufen, desto weiter fliegt er. Der Host zählt. Stand: prog.fern.mucki {n: Flüge, k: weitester Flug in m}

const PLATZ := AABB(Vector3(-3.5, 0, -2.6), Vector3(7.0, 2.6, 5.0))
const POST := Vector3(0.1, 0, -1.7)
const BREIT := 0.85
const ZUG := 2.9               # so weit zieht er das Gummi
const FLUG := 1.5
const ANFEUERN := ["Noch eins! NOCH EINS!", "Zieh! Zieh! Zieh!", "Du schaffst das! Glaube ich!", "Der Bauch! Benutz den Bauch!", "Nicht aufgeben! Aufgeben ist morgen dran!", "Schwitz leiser!"]
const KEUCH := ["Hnnnng!", "Sind das ... schon ... Muskeln?", "Ich sehe Sterne! Und Käse!", "Mama wäre so stolz!"]
const RUHE := ["Eins! ... War das eins? Ich zähle es als zehn.", "Ich trainiere für den Strand. Ich war noch nie am Strand.", "Sieh mal, mein Arm! Da! Nein, höher. Da!", "Ich esse nur noch Eiweiß. Und Kuchen."]
const NACH := ["%d Meter! Das spüre ich morgen im Panzer!", "%d Meter! Und auf der Nase gelandet! Neuer Rekord für die Nase!", "%d Meter! War das Sport? Dann mag ich Sport!"]

var manni: Dictionary
var otter: Dictionary
var affe: Dictionary
var trainer: Dictionary
var hantel: Node3D
var baender: Array = []
var tafel: Label3D
var h_k := 0.0                 # Host: gezogene Schritte
var h_wer := {}
var ziel_s := 0.0              # Bild: so weit soll das Gummi gezogen sein (0 bis 1)
var s_ := 0.0
var plauder := 3.0


func _init() -> void:
	_auftritt("mucki", 4, 3.6, "Mannis Muckibude", "Lumi: Hörst du das Keuchen? Da treibt jemand Sport. Mitten im Gummiwald. Mit Gummi!")


func stellen() -> void:
	for s in [-1.0, 1.0]:
		mod("mu_pfosten", POST + Vector3(0, 0, BREIT * s))
		saeule(0.22, 1.7, POST + Vector3(0, 0, BREIT * s))
	baender = [mod("mu_gummi"), mod("mu_gummi")]
	mod("mu_matte", Vector3(-1.9, 0, -1.7), null, 1.0)
	mod("mu_tafel", Vector3(-1.9, 0, 1.3))
	saeule(0.9, 1.9, Vector3(-1.9, 0, 1.3))
	tafel = fk.schild(drin, "", Vector3(-1.9, 1.45, 1.2), 32, Color(0.45, 0.12, 0.1))
	_tafel()
	mod("mu_laufband", Vector3(2.3, 0, 0.9), null, 1.0, 0.5)
	manni = tier("guertel", Vector3(-0.4, 0, -1.7), PI / 2.0, 1.7, "hut_band")
	otter = tier("otter", Vector3(2.4, 0, -1.6), 0.4, 1.5, "hut_band")
	hantel = mod("mu_hantel", Vector3(0, 0.9, -0.3), otter.n, 0.75)
	affe = tier("affe", Vector3(2.3, 0.28, 0.95), 0.5, 0.85, "hut_band")
	trainer = tier("pingu", Vector3(-1.2, 0, -0.1), 0.6, 1.25, "hut_kappe")
	s_ = 0.0
	ziel_s = 0.0


func _tafel() -> void:
	tafel.text = tr("MUCKIBUDE\nWeitester Flug: %d m\nMuskeln: kommen noch") % x("k")


func _noetig() -> float:
	return 9.0 + 2.0 * leute(9.0).size()


func host(delta: float) -> void:
	super(delta)
	if h_k > 0.0 and ruhe <= 0.0:
		h_k = maxf(0.0, h_k - delta * 1.1)
		if h_k == 0.0:
			h_wer = {}
			melde("zug", [0.0, 0])


func tat(s: int, _i: int) -> void:
	if ruhe > 0.0:
		return
	h_k += 1.0
	h_wer[s] = true
	if h_k < _noetig():
		melde("zug", [h_k / _noetig(), int(h_k)])
		return
	var weit := 8 + randi() % 4 + 3 * h_wer.size()
	h_k = 0.0
	merke("n", x("n") + 1)
	merke("k", maxi(x("k"), weit))
	los("flitsch", [weit, randi() % 3], 9.0)
	lohn(h_wer.keys().map(func(p): return main._player(p)).filter(func(p): return p != null), "kokos", 1, "Manni schenkt dir eine Hantel. Also eine halbe. Also eine Kokosnuss.")
	h_wer = {}


func beginn() -> void:
	if akt == "zug":
		ziel_s = float(dat[0])
		var k := int(dat[1])
		if k == 0:
			sag(manni, "Uff. Kurze Pause. Bis Donnerstag.", 2.4, "br_kind", 0.8)
			return
		ton("creak", manni.n.position, -4.0, 0.8 + ziel_s)
		if k % 3 == 1:
			sag(trainer, ANFEUERN[(k / 3) % ANFEUERN.size()], 1.6, "br_hektisch", 1.2)
		elif k % 3 == 0:
			sag(manni, KEUCH[(k / 3) % KEUCH.size()], 1.4, "br_kind", 0.8)
		pop(manni.n, 0.12, 0.3)


func lauf(delta: float) -> void:
	hantel.position.y = 0.95 + 0.42 * smoothstep(-0.3, 0.8, sin(uhr * 1.6))
	otter.tun = "jubel" if sin(uhr * 1.6) > 0.35 else ""
	affe.n.rotation.y = 0.5
	affe.ph += delta * 7.0
	FIGU.schritt([affe.bein_l, affe.bein_r], affe.ph, 0.6)
	var vorn := Vector3(-0.35, 0, -1.7)
	if akt == "flitsch":
		_flug(delta, vorn)
	else:
		s_ = lerpf(s_, ziel_s, minf(1.0, delta * 6.0))
		manni.tun = ""
		var zitt := 0.03 * sin(uhr * 40.0) * s_
		if ziel_s <= 0.0:       # allein kommt er nicht weit
			var u := fposmod(uhr, 5.0)
			s_ = maxf(s_, 0.14 * smoothstep(1.0, 3.2, u) * (1.0 - smoothstep(3.2, 3.4, u)))
			plauder -= delta
			if plauder < 0.0 and naechster(9.0) != Vector3.INF:
				plauder = randf_range(9.0, 14.0)
				sag(manni, RUHE[randi() % RUHE.size()], 3.4, "br_kind", 0.8)
		manni.n.position = vorn + Vector3(-ZUG * s_, 0, zitt)
	manni["quer"] = akt != "flitsch"
	manni.zu = PI / 2.0
	for i in 2:
		var p := POST + Vector3(0, 0.7, BREIT * (1.0 if i == 0 else -1.0))
		var e: Vector3 = manni.n.position + Vector3(0.25, 0.42, 0.18 * (1.0 if i == 0 else -1.0)) if akt != "flitsch" or at < 0.9 else POST + Vector3(0.2 * sin(at * 30.0) * maxf(0.0, 1.0 - at * 0.4), 0.7, 0)
		var v := e - p
		baender[i].position = p
		baender[i].basis = Basis.looking_at(v.normalized(), Vector3.UP) * Basis.from_scale(Vector3(1.0 / maxf(0.7, v.length() * 0.5), 1, v.length()))


func _flug(delta: float, vorn: Vector3) -> void:
	var weit := minf(float(dat[0]), PFAD - 1.0)
	var ab_ := vorn + Vector3(-ZUG, 0, 0)
	var ende_ := pfad(weit)
	if at < 0.8:
		manni.n.position = ab_ + Vector3(0, 0, 0.05 * sin(at * 60.0))
		if beim(0.0):
			sag(manni, "Ich glaube, ich lasse jetzt ...", 0.9, "br_kind", 0.8)
		return
	if beim(0.8):
		s_ = 0.0
		ziel_s = 0.0
		ton("boing", ab_, 4.0, 0.7)
		ton("huiii", ab_, 0.0, 1.1)
		ton("slap", POST, 3.0, 0.8)
		if main._flat(main.local_player.global_position).distance_to(node.position) < 9.0:
			main.local_player.shake(0.3)
	var u := (at - 0.8) / FLUG
	if u < 1.0:
		manni.tun = "kugel"
		manni.n.position = ab_.lerp(ende_, u) + Vector3(0, sin(u * PI) * 4.2, 0)
		return
	manni.n.position.y = 0.0
	if beim(0.8 + FLUG):
		ton("plumps", ende_, 4.0)
		spritz(ende_ + Vector3(0, 0.4, 0), Color(0.5, 0.36, 0.2), 24)
		trainer.tun = "jubel"
		affe.tun = "jubel"
		_tafel()
	if beim(3.0):
		sag(manni, tr(NACH[int(dat[1])]) % int(dat[0]), 3.0, "br_kind", 0.8)
		manni.tun = ""
		ton("applaus", Vector3.ZERO, -4.0, 1.1)
	if at > 4.0:
		manni.tun = ""
		trainer.tun = ""
		affe.tun = ""
		if geh(manni, vorn, 5.0, delta):
			akt = ""


func target(p: Vector3) -> Array:
	if drin == null or akt == "flitsch" or main._flat(p).distance_to(node.position) > 9.0:
		return []
	return ["mucki", 0] if fk.schaut(manni.n.global_position + Vector3(0, 0.5, 0), 7.0, 0.7) or fk.schaut(trainer.n.global_position + Vector3(0, 0.8, 0), 6.0, 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] Manni anfeuern (schnell!)"


func use(_t: Array) -> void:
	will(0)


func probe() -> Array:
	var f := []
	for i in 5:
		tat(1, 0)
	host(20.0)
	if h_k != 0.0 or x("n") != 0:
		f.append("mucki: das Gummi zieht nicht zurück")
	for i in 40:
		tat(1, 0)
		if x("n") > 0:
			break
	if x("n") != 1 or x("k") < 11:
		f.append("mucki: Manni fliegt nicht (%s)" % [main.prog.fern.get("mucki")])
	durch("zug", [0.6, 5], 1.0)
	durch("flitsch", [12, 0], 14.0)
	if akt != "":
		f.append("mucki: Manni kommt nicht zurück")
	return f


func bilder() -> Array:
	return [["mucki", Vector3(0.6, 0, -9.0), Vector3(0, 0.7, -1.0), 0.45, foto("zug", [0.75, 7], 1.2), 0.0],
		["mucki_flug", Vector3(-1.0, 0, -11.5), Vector3(2.0, 1.8, -4.0), 0.45, foto("flitsch", [12, 0], 0.7), 0.1]]
