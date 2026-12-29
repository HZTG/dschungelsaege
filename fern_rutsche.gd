extends "res://weg219.gd"
## Runde 219, Zone 5: die Bananenschalen-Meisterschaft. Der halbe Weg liegt voller Schalen. Anlauf nehmen, rutschen und dabei so oft wie möglich drehen ([E]),
## und am Ende halten drei Affen ihre Zahlen hoch. Wer sich zu oft dreht, dem wird schlecht, und den Affen auch.
## Jeder rutscht für sich, auch vier zugleich. Der Host gibt die Punkte. Stand: prog.fern.rutsche {n: Läufe, k: Rekord}

const PLATZ := AABB(Vector3(-3.4, 0, -2.6), Vector3(6.8, 2.6, 4.8))
const VON := -8.5
const BIS := 7.5
const SEK := 1.9
const ZU_VIEL := 8             # so viele Drehungen sind zu viele
const NAMEN := ["Herr Krumm", "Frau Doktor Schale", "Onkel Fleck"]
const LOB := ["Elegant wie ein nasser Sack! Ich liebe es!", "So schön ist noch nie jemand umgefallen!", "Diese Füße! Einer links, einer im Busch!"]
const MITTE := ["Ganz nett. Mein Koffer rutscht besser.", "Ich habe geblinzelt. War es schon?", "Solide. Wie Kartoffelbrei."]
const MIES := ["Null Drehungen! Das war Spazierengehen, nur schneller!", "Ich gebe zwei Punkte. Einen für jeden Schuh.", "Meine Schale hat mehr Talent."]
const SCHLECHT := ["Mir ist jetzt auch schlecht. Danke.", "Aufhören! Ich sehe drei von dir!"]

var jury: Array = []
var karten: Array = []
var zahlen: Array = []
var tafel: Label3D
var lauf_t := -1.0             # der eigene Lauf
var dreh := 0
var dreh_w := 0.0
var h_lauf := {}               # Host: Spieler -> Start (ms)
var plauder := 4.0


func _init() -> void:
	_auftritt("rutsche", 5, 3.6, "Bananenschalen-Meisterschaft", "Lumi: Da vorne liegt der ganze Weg voller Bananenschalen. Und drei Affen warten auf etwas. Auf wen wohl?")


func stellen() -> void:
	jury = []
	karten = []
	zahlen = []
	mod("ru_tisch", Vector3(0, 0, -1.5))
	fk.kollision(drin, [[Vector3(3.9, 0.9, 0.9), Vector3(0, 0.45, -1.5)]])
	for i in 3:
		jury.append(tier("affe", Vector3(-1.25 + 1.25 * i, 0, -0.65), 0.0, 1.0, ["hut_sonne", "hut_dame", "hut_kappe"][i]))
		var g := gelenk(Vector3(-0.8 + 1.25 * i, 0.5, -1.4))
		mod("ru_karte", Vector3.ZERO, g)
		zahlen.append(fk.schild(g, "", Vector3(0, 0.45, -0.05), 105, Color(0.2, 0.12, 0.1)))
		karten.append(g)
	mod("ru_start", pfad(VON) + Vector3(0, 0, 2.6), null, 1.0, 0.3)
	saeule(0.75, 1.8, pfad(VON) + Vector3(0, 0, 2.6))
	tafel = fk.schild(drin, "", pfad(VON) + Vector3(0, 1.4, 2.6) + Vector3(0, 0, -0.1).rotated(Vector3.UP, 0.3), 30, Color(0.4, 0.22, 0.06), PI + 0.3)
	_tafel()
	var h := pfad(BIS + 2.0)
	mod("ru_haufen", h)
	var b := M.B.new(5)           # alle Schalen in einem Stück
	var schale := M.B.new(3)
	M._rutsche(schale, "ru_schale")
	for i in 34:
		b.dazu(schale, Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3.ONE * (0.9 + 0.12 * (i % 4))), pfad(lerpf(VON + 1.5, BIS, i / 33.0)) + Vector3(0, 0, [-0.8, 0.5, -0.1, 0.9, -0.4][i % 5])))
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh("schalen")
	mi.material_override = main.zonen.blick_stoff
	mi.visibility_range_end = 70.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drin.add_child(mi)


func _tafel() -> void:
	tafel.text = tr("SCHALEN-RUTSCHEN\nRekord: %d von 30\nHelm: gibt es nicht") % x("k")


func tat(s: int, i: int) -> void:
	if i == 100:
		h_lauf[s] = Time.get_ticks_msec()
		melde("rutsch", [s])
	elif h_lauf.has(s) and Time.get_ticks_msec() - int(h_lauf[s]) > 1000:
		h_lauf.erase(s)
		var n := clampi(i, 0, 12)
		var p := []
		for k in 3:
			p.append(clampi(2 + n + randi() % 3 - (0 if n < ZU_VIEL else 2 * n - 8 + 3 * k), 1, 10))
		var summe: int = p[0] + p[1] + p[2]
		var neu_: bool = summe > x("k")
		merke("n", x("n") + 1)
		if neu_:
			merke("k", summe)
		melde("noten", [s, p, n, neu_])
		lohn([main._player(s)], "banane", 3, "Die Jury schenkt dir 3 Bananen. Die Schalen bitte wieder mitbringen.")
		if neu_ and summe >= 24:
			main._send_team(0, "%s hat einen neuen Rekord im Schalen-Rutschen: %d von 30 Punkten!" % [main._pname(s), summe])


func beginn() -> void:
	if akt == "rutsch":
		ton("huiii", pfad(VON), 0.0, 1.0)
		ton("wusch", pfad(VON), -2.0)
		haltung(int(dat[0]), SEK, func(p, t):
			p.arm_l.rotation = Vector3(sin(t * 17.0) * 1.2, 0, -1.7 + sin(t * 13.0) * 0.6)
			p.arm_r.rotation = Vector3(cos(t * 15.0) * 1.2, 0, 1.7 + cos(t * 12.0) * 0.6)
			p.model.rotation.x = 0.28)
		for i in 3:
			zahlen[i].text = ""
	elif akt == "noten":
		var p: Array = dat[1]
		for i in 3:
			spaeter(0.4 + 0.7 * i, func():
				zahlen[i].text = str(p[i])
				karten[i].position.y = 0.5
				pop(karten[i], 0.3)
				ton("klack", karten[i].position, 0.0, 0.9 + 0.15 * i))
		spaeter(2.6, func():
			var n := int(dat[2])
			var s: int = p[0] + p[1] + p[2]
			var l: Array = SCHLECHT if n >= ZU_VIEL else MIES if s < 13 else MITTE if s < 22 else LOB
			var wer := randi() % 3
			sag(jury[wer], l[randi() % l.size()], 3.6, "br_affe")
			if s >= 22:
				for a in jury:
					a.tun = "jubel"
				main.confetti_at(wo(Vector3(0, 2.2, -1.5)))
				spaeter(2.5, func():
					for a in jury:
						a.tun = "")
			ton("applaus" if s >= 13 else "ei_wehwah", Vector3.ZERO, -3.0)
			_tafel())


func lauf(delta: float) -> void:
	var nah := naechster(16.0)
	for i in 3:
		if nah != Vector3.INF:
			guck(jury[i], nah)
		var an: bool = zahlen[i].text != ""
		jury[i].arm = Vector2(0.4, 1.7) if an else Vector2.INF
		karten[i].position.y = lerpf(karten[i].position.y, 1.15 if an else -0.6, minf(1.0, delta * 8.0))
		karten[i].visible = karten[i].position.y > -0.4
	plauder -= delta
	if plauder < 0.0 and nah != Vector3.INF and akt != "rutsch":
		plauder = randf_range(11.0, 16.0)
		sag(jury[randi() % 3], ["Der Nächste bitte! Und bitte lustiger!", "Wir essen hier schon seit Dienstag für diese Bahn!", "Ich war mal Zweiter. Von einem."][randi() % 3], 3.0, "br_affe")
	if lauf_t < 0.0:
		return
	lauf_t += delta
	var lp = main.local_player
	var l := ich_hier()
	if lauf_t > SEK or l.x > BIS + 1.6:
		lauf_t = -1.0
		lp.push = Vector3.ZERO
		lp.model.rotation.y = 0.0
		hopp(5.0)
		ton("raschel", pfad(BIS + 2.0), 3.0)
		ton("plumps", pfad(BIS + 2.0), 0.0, 1.2)
		will(mini(dreh, 12))
		return
	var ziel := pfad(l.x + 2.5) - l
	ziel.y = 0.0
	lp.velocity.x = 0.0
	lp.velocity.z = 0.0
	lp.push = node.global_basis * ziel.normalized() * 9.5
	dreh_w = lerpf(dreh_w, dreh * TAU, minf(1.0, delta * 9.0))
	lp.model.rotation.y = dreh_w


func _abbau() -> void:
	if lauf_t >= 0.0:
		main.local_player.model.rotation.y = 0.0
	lauf_t = -1.0
	super()


func target(p: Vector3) -> Array:
	if drin == null:
		return []
	if lauf_t >= 0.0:
		return ["rutsch", 1]
	var s := pfad(VON)
	if main._flat(p).distance_to(main._flat(wo(s))) < 3.6 and (fk.schaut(wo(s + Vector3(0, 1.4, 2.6)), 6.0, 0.7) or fk.schaut(wo(pfad(VON + 3.0) + Vector3(0, 0.6, 0)), 9.0, 0.7)):
		return ["rutsch", 0]
	return []


func prompt(t: Array) -> String:
	return "[E] Drehen!" if t[1] == 1 else "[E] Anlauf nehmen und rutschen"


func use(t: Array) -> void:
	if t[1] == 1:
		dreh += 1
		main.play_sfx("wusch", null, -8.0, 1.0 + 0.08 * dreh)
		return
	dreh = 0
	dreh_w = 0.0
	lauf_t = 0.0
	main.local_player.global_position = wo(pfad(VON) + Vector3(0, 0.15, 0))
	will(100)


func probe() -> Array:
	var f := []
	tat(1, 3)
	if x("n") != 0:
		f.append("rutsche: Noten ohne Rutschen")
	for n in [0, 5, 12]:
		tat(1, 100)
		h_lauf[1] = Time.get_ticks_msec() - 2000
		var alt := x("k")
		tat(1, n)
		if n == 5 and x("k") <= alt:
			f.append("rutsche: fünf Drehungen sind nicht besser als keine")
		if n == 12 and x("k") != alt:
			f.append("rutsche: zu viele Drehungen lohnen sich")
	durch("rutsch", [1], 1.0)
	durch("noten", [1, [9, 8, 7], 5, true], 1.0)
	return f


func bilder() -> Array:
	return [["rutsche", Vector3(-0.8, 0, -8.8), Vector3(0, 0.9, -1.0), 0.45, foto("noten", [1, [9, 2, 10], 5, true], 3.0), 0.0],
		["rutsche_bahn", pfad_bild(-13.0), pfad_bild(0.0), 0.45, Callable(), -0.05]]


## Die Bilder werden bestellt, bevor der Ort steht
func pfad_bild(x_: float) -> Vector3:
	return Vector3(x_, 0, -radius - 3.4)
