extends "res://einfallort.gd"
## Update 168 (w_25) Ein Ende für den Abend: sitzen abends alle, die gerade spielen, am Lagerfeuer (feierabend.gd), dann erzählt Opa zuerst seine
## Geschichte zu Ende (campleute.gd), sagt danach einen Satz zu diesem Tag, die Kamera fährt einmal ums Feuer, und dann geht der Rückblick auf
## (rueckblick.gd). Einmal am Abend, und erst nach zehn Minuten Spielzeit. Der Host entscheidet, alle sehen dasselbe.

const PLATZ := AABB()
const WARTE := 6.0
const FAHRT := 9.0
## [Zahl aus dem Rückblick, ab, Satz]. Die erste passende Zeile, die heute noch nicht dran war
const SAETZE := [
	["baeume", 150, "%d Bäume an einem Tag! Der Wald hat mich gefragt, ob ihr morgen vielleicht frei habt."],
	["boss", 40, "%d Mal habt ihr auf die Riesen gehauen. Ich hätte ja erst mal freundlich gefragt."],
	["laufen", 6000, "Ihr seid heute %d Meter gelaufen. Mir tun schon vom Zuhören die Füße weh."],
	["holz", 60, "%d Stämme verkauft. Früher haben wir dafür eine Woche gebraucht. Und zwei Esel."],
	["baeume", 20, "%d Bäume gefällt, und keiner ist euch auf den Fuß gefallen. Das nenne ich einen guten Tag."],
	["laufen", 1000, "%d Meter seid ihr gelaufen. Ich war heute auch unterwegs. Bis zur Bank und zurück."],
	["", 0, "Heute war ein ruhiger Tag. Das sind die besten. Merkt euch das."],
]

var lang := 0.0
var letzte := -1                 # Nacht, in der es schon war
var acc := 0.0
var laeuft := false


func offen() -> bool:
	return true


## Host: sitzen alle?
func alle_da() -> bool:
	var fe: Node = main.campleben.teil("Feierabend")
	var l: Array = main.players_node.get_children()
	return not l.is_empty() and l.all(func(p): return fe.sitz.has(p.peer_id))


## Summen über alle Leute, dann der erste passende Satz: [Nummer, Zahl]
static func satz(d: Dictionary) -> Array:
	for i in SAETZE.size():
		var s := 0
		for l in d.get("leute", []):
			s += int(l.z.get(SAETZE[i][0], 0))
		if s >= int(SAETZE[i][1]):
			return [i, s]
	return [SAETZE.size() - 1, 0]


func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty() or not multiplayer.is_server():
		return
	acc += delta
	if acc < 1.0:
		return
	var n: int = fk.campleute.nacht()
	if letzte == n or not fk.campleute.abend() or not alle_da():
		lang = 0.0
		acc = 0.0
		return
	lang += acc
	acc = 0.0
	if lang < WARTE:
		return
	letzte = n
	var rueck: Node = fk.team.rueck
	var d: Dictionary = rueck.rechnen()
	if int(d.min) < rueck.AB_MINUTEN:
		return
	rueck.erinnern(d)
	main.sync_prog.rpc(main.prog)
	var s := satz(d)
	abend_fx.rpc(s[0], s[1], d)


@rpc("authority", "call_local", "reliable")
func abend_fx(i: int, zahl: int, d: Dictionary) -> void:
	if headless or laeuft or i < 0 or i >= SAETZE.size():
		return
	laeuft = true
	var cl: Node = fk.campleute
	for k in 40:  # Opa redet erst seine Geschichte zu Ende
		if cl.opa_text.is_empty():
			break
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(0.8).timeout
	laeuft = false
	if not main.in_game or main.local_player == null:
		return
	var s: String = tr(SAETZE[i][2] % zahl if "%d" in SAETZE[i][2] else SAETZE[i][2])
	if not main.film.kann() or main.overlay_kind != "":  # wer gerade ein Fenster offen hat, wird nicht herausgerissen
		main.notify_local(tr("Opa Ewald: ") + s)
		await get_tree().create_timer(6.0).timeout
		if main.in_game and main.overlay_kind == "":
			fk.team.rueck.zeigen(d)
		return
	var f: Vector3 = main.FIRE_POS
	var opa: Node3D = main.geschichten.opa
	var w0 := atan2(opa.global_position.x - f.x, opa.global_position.z - f.z) + PI if opa else 0.0
	main.play_sfx("ei_mond", null, -16.0, 0.75)
	main.film.szene(FAHRT, func(t: float) -> Array:
		var w := w0 - 0.55 + t * 0.09
		var r := 7.4 - t * 0.14
		return [f + Vector3(sin(w) * r, 2.5 - t * 0.05, cos(w) * r), f + Vector3(0, 1.0, 0)],
		"", "", 99.0,
		func(t: float):
			if t > 0.6:
				main.film.sagen(tr("Opa Ewald: ") + s),
		func():
			if main.in_game:
				fk.team.rueck.zeigen(d))


func selbsttest() -> Array:
	var f := []
	var g := func(z: Dictionary) -> int: return satz({"leute": [{"z": z}, {"z": z}]})[0]
	if g.call({}) != SAETZE.size() - 1 or g.call({"baeume": 80}) != 0 or g.call({"baeume": 12}) != 4 or g.call({"laufen": 600}) != 5:
		f.append("abendfeuer Sätze")
	if main.campleben.teil("Feierabend") == null:
		f.append("abendfeuer Feierabend fehlt")
	return f


func posen() -> void:
	main.shot_posen.append(["abendfeuer", func():
		main.day_time = 0.8
		var fe: Node = main.campleben.teil("Feierabend")
		fe.sitz_fx(main._my_id(), 0)
		main.overlay_layer.visible = true
		await get_tree().create_timer(1.0).timeout
		fk.campleute.opa_nacht = fk.campleute.nacht()
		fk.campleute.opa_text = []
		abend_fx(4, 63, fk.team.rueck.rechnen())
		await get_tree().create_timer(4.2).timeout])
