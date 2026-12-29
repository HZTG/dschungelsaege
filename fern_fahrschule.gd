extends "res://weg219.gd"
## Runde 219, Zone 3: die Fahrschule Panzer. Strauß Gisbert bringt Schildkröten das Fahren bei. Sie fahren los, und ihr ruft im richtigen Moment "Bremsen!".
## Eine Schildkröte braucht nämlich eine Weile, bis sie gehört hat, was man ruft. Steht sie vor der weißen Linie, hat sie bestanden. Sonst fliegen Hütchen.
## Jede neue Schülerin fährt schneller. Der Host rechnet. Stand: prog.fern.fahrschule {n: bestanden, v: alle Fahrten}

const PLATZ := AABB(Vector3(-3.0, 0, -2.0), Vector3(6.0, 2.6, 3.8))
const START := -10.0
const LINIE := 6.0
const KASTEN := 2.2            # so weit vor der Linie zählt es noch
const ENDE := 11.0
const TEMPO := [1.5, 2.1, 2.9, 3.8]
const HOERT := 1.1             # so lange dauert es, bis sie es gehört hat
const NAMEN := ["Trudi, 104 Jahre", "Kevin, 61 Jahre", "Frau Doktor Panzer", "Raser-Rita"]
const LOS := ["%s fährt heute zum ersten Mal. Ruft laut BREMSEN! Sie hört schlecht.", "Und los! %s, die Augen bleiben AUF!", "Alle Mann vom Weg! %s fährt! Also, gleich. Moment noch.", "%s, links ist da, wo der Daumen ... ach, vergiss es."]
const GUT := ["BESTANDEN! Punktlandung! Ich weine!", "Bestanden! Darauf ein Salatblatt!", "Bestanden! Jetzt darf sie allein zum Bäcker!", "Bestanden! Das war mein erster Schüler, der angehalten hat!"]
const KURZ := ["Zu früh! Da steht man ja im Halteverbot für Schnecken!", "Viel zu früh! Bis zur Linie sind es noch zwei Tage!"]
const WEIT := ["DIE HÜTCHEN! Schon wieder die Hütchen!", "Durchgefallen! Und umgefallen! Beides!"]
const NIX := ["Keiner hat BREMSEN gerufen! Sie fährt jetzt bis ans Meer!", "Wo ist sie hin? Ach, sie steckt im Busch. Wie immer."]

var kroete: Dictionary
var lehrer: Dictionary
var huetchen: Array = []
var tafel: Label3D
var name_l: Label3D
var h_ph := 0                  # Host: 0 frei, 1 fährt, 2 bremst
var h_t := 0.0
var h_v := 1.5
var ort_x := START
var plauder := 3.0


func _init() -> void:
	_auftritt("fahrschule", 3, 3.4, "Fahrschule Panzer", "Lumi: Da ruft jemand ganz laut BREMSEN. Und dann scheppert es. Schau mal nach!")


func stellen() -> void:
	mod("fa_tafel", Vector3(1.7, 0, -0.7), null, 1.0, -0.25)
	saeule(0.85, 1.9, Vector3(1.7, 0, -0.7))
	tafel = fk.schild(drin, "", Vector3(1.7, 1.45, -0.7) + Vector3(0, 0, -0.1).rotated(Vector3.UP, -0.25), 32, Color(0.16, 0.3, 0.5), PI - 0.25)
	_tafel()
	var l := pfad(LINIE)
	var ri := pfad(LINIE + 1.0) - l
	mod("fa_linie", l, null, 1.0, atan2(ri.x, ri.z))
	mod("fa_stopp", l + Vector3(0, 0, 2.2), null, 1.0, PI / 2.0)
	saeule(0.12, 2.0, l + Vector3(0, 0, 2.2))
	huetchen = []
	for i in 5:
		huetchen.append(mod("fa_huetchen", pfad(LINIE + 1.4 + 0.15 * (i % 2)) + Vector3(0, 0, -1.3 + 0.65 * i)))
	kroete = tier("troedel", pfad(START), 0.0, 1.0)
	mod("fa_dach", Vector3(0, 0.98, 0.1), kroete.n.koerper)
	name_l = fk.schild(kroete.n.koerper, "FAHRSCHULE", Vector3(0.0, 1.12, 0.02), 26, Color(1, 1, 1))
	name_l.visibility_range_end = 30.0
	lehrer = tier("strauss", pfad(START) + Vector3(0, 0, 2.4), 0.0, 0.95, "hut_kappe")
	mod("fa_brett", Vector3(0.2, 0.0, -0.3), lehrer.n.fluegel[1])
	ort_x = START


func _tafel() -> void:
	tafel.text = tr("FAHRSCHULE PANZER\nHeute: %s\nBestanden: %d von %d") % [tr(NAMEN[x("n") % 4]), x("n"), x("v")]


# ---------------------------------------------------------------- Host

func host(delta: float) -> void:
	super(delta)
	if h_ph != 1:
		return
	h_t += delta
	if START + h_v * h_t > ENDE:
		_halt(3, ENDE)


func tat(_s: int, i: int) -> void:
	if i == 0 and h_ph == 0 and ruhe <= 0.0:
		h_ph = 1
		h_t = 0.0
		h_v = TEMPO[x("n") % 4]
		merke("v", x("v") + 1)
		melde("fahrt", [x("n") % 4, randi() % 4])
	elif i == 1 and h_ph == 1 and h_t > 0.8:
		var b := START + h_v * h_t
		var bis := b + h_v * (HOERT + 0.4)
		_halt(0 if bis <= LINIE + 0.4 and bis >= LINIE - KASTEN else 1 if bis < LINIE else 2, minf(bis, ENDE), b)


## res: 0 bestanden, 1 zu früh, 2 Hütchen, 3 niemand hat gerufen
func _halt(res: int, bis: float, ab_ := ENDE) -> void:
	h_ph = 0
	var v := h_v
	ruhe = (bis - ab_) / v + 9.0
	if res == 0:
		merke("n", x("n") + 1)
		lohn(leute(14.0), "splitter", 2, "Gisbert schenkt dir 2 Axt-Splitter. Sie steckten in seinem Reifen. Er hat gar keine Reifen.")
	melde("halt", [res, ab_, bis, v, randi() % 4])


# ---------------------------------------------------------------- Bild

func lauf(delta: float) -> void:
	var alt := ort_x
	kroete.tun = ""
	match akt:
		"fahrt":
			ort_x = minf(ENDE, START + TEMPO[int(dat[0])] * at)
			if fposmod(at, 0.55) < delta:
				ton("ratter", kroete.n.position, -10.0, 0.8 + 0.2 * int(dat[0]))
		"halt":
			_halt_bild(delta)
		_:
			plauder -= delta
			if plauder < 0.0 and naechster(12.0) != Vector3.INF:
				plauder = randf_range(10.0, 15.0)
				sag(lehrer, ["Wir brauchen jemanden mit lauter Stimme!", "Gestern waren es noch neun Hütchen.", "Die Bremse? Das bist du!"][randi() % 3], 3.2, "br_hektisch")
	kroete.n.position = pfad(ort_x) + Vector3(0, kroete.n.position.y, 0)
	if absf(ort_x - alt) < 0.001:
		kroete.zu = atan2(-(pfad(1.0) - pfad(0.0)).x, -(pfad(1.0) - pfad(0.0)).z)
	kroete["quer"] = ort_x < alt     # rückwärts: der Kopf bleibt vorn
	var soll := pfad(ort_x - 0.6) + Vector3(0, 0, 2.3)
	geh(lehrer, soll, maxf(2.0, absf(ort_x - alt) / maxf(delta, 0.001) * 1.15), delta)
	guck(lehrer, kroete.n.position)


func _halt_bild(delta: float) -> void:
	var res := int(dat[0])
	var v: float = dat[3]
	var weg: float = dat[2] - dat[1]
	var steht_ab := weg / v + 0.4
	if at < steht_ab:
		ort_x = minf(dat[2], dat[1] + v * minf(at, HOERT) + (v * (at - HOERT) * (1.0 - 0.5 * clampf((at - HOERT) / 0.8, 0.0, 1.0)) if at > HOERT else 0.0))
		if beim(HOERT):
			ton("saege_stotter", kroete.n.position, 0.0, 1.4)
		return
	if beim(steht_ab):
		ort_x = dat[2]
		var d := int(dat[4])
		sag(lehrer, [GUT, KURZ, WEIT, NIX][res][d % [4, 2, 2, 2][res]], 3.6, "br_hektisch", 1.2 if res == 0 else 0.9)
		_tafel()
		if res == 0:
			ton("fanfare", kroete.n.position, -2.0)
			main.confetti_at(wo(kroete.n.position + Vector3(0, 1.5, 0)))
		elif res == 1:
			ton("ei_wehwah", kroete.n.position, -4.0)
		else:
			ton("scheppern", kroete.n.position, 2.0)
			for i in huetchen.size():
				var h: Node3D = huetchen[i]
				var p := h.position
				var hin := p + Vector3(1.4 + 0.5 * (i % 3), 0, (i - 2) * 0.8)
				var tw := h.create_tween()
				tw.tween_method(func(t: float):
					h.position = p.lerp(hin, t) + Vector3(0, sin(t * PI) * 1.6, 0)
					h.rotation = Vector3(t * 9.0, 0, PI / 2.0 * t), 0.0, 1.0, 0.7)
	if at < steht_ab + 2.6:
		kroete.tun = "panzer" if res != 1 else ""
		return
	if beim(steht_ab + 2.6):
		for i in huetchen.size():
			var h2: Node3D = huetchen[i]
			h2.rotation = Vector3.ZERO
			h2.position = pfad(LINIE + 1.4 + 0.15 * (i % 2)) + Vector3(0, 0, -1.3 + 0.65 * i)
			pop(h2)
		sag(lehrer, "Und jetzt rückwärts zurück! Piep, piep, piep!", 3.0, "br_hektisch")
	ort_x = move_toward(ort_x, START, delta * 4.2)
	if fposmod(at, 0.6) < delta:
		ton("ping", kroete.n.position, -10.0, 1.2)
	if ort_x <= START + 0.01:
		akt = ""


func beginn() -> void:
	if akt == "fahrt":
		ort_x = START
		sag(lehrer, tr(LOS[int(dat[1]) % 4]) % tr(NAMEN[int(dat[0])]), 3.4, "br_hektisch")
		ton("trillerpfeife", lehrer.n.position, -4.0)
	elif akt == "halt" and int(dat[0]) != 3:
		sagen("BREMSEN!", kroete.n.position + Vector3(0, 2.6, 0), 1.0)
		ton("ausruf", kroete.n.position, 0.0, 1.2)


func target(p: Vector3) -> Array:
	if drin == null or main._flat(p).distance_to(node.position) > 17.0:
		return []
	if akt == "fahrt":
		return ["fahr", 1] if main._flat(p).distance_to(kroete.n.global_position) < 14.0 else []
	if akt == "" and (fk.schaut(lehrer.n.global_position + Vector3(0, 1.4, 0), 5.0, 0.75) or fk.schaut(kroete.n.global_position + Vector3(0, 0.7, 0), 5.0, 0.75) or fk.schaut(wo(Vector3(1.7, 1.4, -0.7)), 5.0, 0.8)):
		return ["fahr", 0]
	return []


func prompt(t: Array) -> String:
	return "[E] BREMSEN rufen!" if t[1] == 1 else "[E] Fahrstunde anfangen"


func use(t: Array) -> void:
	will(int(t[1]))


func probe() -> Array:
	var f := []
	for e in [[LINIE - 0.5, 0], [LINIE - 5.0, 1], [LINIE + 2.0, 2]]:   # wo sie stehen soll, was dabei herauskommt
		var n := x("n")
		ruhe = 0.0
		tat(1, 0)
		var v: float = h_v
		host((e[0] - v * (HOERT + 0.4) - START) / v)
		tat(1, 1)
		if x("n") != n + int(e[1] == 0) or h_ph != 0:
			f.append("fahrschule: %s zählt falsch" % [e])
	ruhe = 0.0
	tat(1, 0)
	host(30.0)
	if h_ph != 0 or x("v") != 4:
		f.append("fahrschule: niemand bremst, und sie fährt immer noch")
	durch("fahrt", [3, 0], 4.0)
	for r in 4:
		durch("halt", [r, 3.0, 9.0, 1.5, r], 16.0)
	if akt != "" or absf(ort_x - START) > 0.1:
		f.append("fahrschule: sie kommt nicht zurück")
	return f


func bilder() -> Array:
	return [["fahrschule", Vector3(-7.0, 0, -12.0), Vector3(-7.0, 0.8, -5.0), 0.45, foto("fahrt", [0, 1], 2.0), 0.0],
		["fahrschule_huetchen", Vector3(6.0, 0, -12.5), Vector3(7.0, 0.6, -5.0), 0.45, foto("halt", [2, 3.0, 8.0, 2.9, 0], 2.45), 0.0]]
