extends "res://weg219.gd"
## Runde 219, Zone 9: das Mahagoni-Klavier. Zwei Möbelpacker schieben es seit gestern den Weg entlang. Jeder Schubs von einem Spieler ist ein Stück Weg und der nächste
## Ton vom Lied, viele Leute schieben schneller. Am Haus angekommen geht die Tür auf, und es war die falsche Adresse. Dann rollt das Klavier alles zurück.
## Der Host zählt die Schubser, wer später kommt, sieht das Klavier dort, wo es steht. Stand: prog.fern.klavier {s: Schubser, n: Lieferungen}

const PLATZ := AABB(Vector3(-3.0, 0, -2.4), Vector3(6.0, 3.6, 4.4))
const VON := -10.0
const BIS := 6.5
const LIED := [0, 2, 4, 5, 7, 7, 9, 9, 9, 9, 7, 9, 9, 9, 9, 7, 5, 5, 5, 5, 4, 4, 7, 7, 7, 7, 0]   # Alle meine Entchen, in Halbtönen
const TAKT := 0.16             # schneller geht kein Schubs
const RUFE := ["Links! Dein ANDERES Links!", "Mit dem Rücken heben! Mit MEINEM Rücken nicht!", "Pause! Seit drei Stunden Pause!", "Wer spielt da? Ach, das Klavier.", "Vorsicht! Das ist Mahagoni! Und mein Fuß!"]
const TUER := ["Ich habe eine GEIGE bestellt!", "Hausnummer 7? Das hier ist eine 1 mit Hut!", "Klavier? Hier wohnt niemand. Ich auch nicht. Tschüs!"]
const HINTER := ["Halt es fest! HALT ES ... und weg.", "Es kennt den Weg wenigstens schon.", "Morgen nehmen wir eine Flöte."]

var klavier: Node3D
var tuer: Node3D
var otter: Dictionary
var guertel: Dictionary
var chef: Dictionary
var dame: Dictionary
var ort_x := VON
var h_t := 0
var plauder := 4.0


func _init() -> void:
	_auftritt("klavier", 9, 3.6, "Klavier-Lieferung", "Lumi: Zwei Möbelpacker, ein Klavier und kein Plan. Das schaffen die nie allein, oder?")


func stellen() -> void:
	mod("kl_haus", Vector3(0.6, 0, -0.4))
	fk.kollision(drin, [[Vector3(3.2, 2.6, 1.0), Vector3(0.6, 1.3, 0.1)]])
	tuer = gelenk(Vector3(0.05, 0.03, -0.45))
	mod("kl_tuer", Vector3.ZERO, tuer)
	fk.schild(drin, "7", Vector3(0.6, 2.5, -0.56), 60, Color.WHITE)
	mod("kl_karton", Vector3(-1.9, 0, -0.8), null, 1.0, 0.4)
	mod("kl_karton", Vector3(-2.3, 0, 0.1), null, 1.2, -0.3)
	mod("kl_karton", Vector3(-1.95, 0.7, -0.75), null, 0.7, 0.9)
	dame = tier("strauss", Vector3(0.6, 0, 0.0), 0.0, 0.6, "hut_dame")
	dame.n.visible = false
	klavier = gelenk(pfad(VON))
	mod("kl_klavier", Vector3.ZERO, klavier)
	ort_x = _soll()
	otter = tier("otter", Vector3.ZERO, 0.0, 1.5, "hut_kappe")
	guertel = tier("guertel", Vector3.ZERO, 0.0, 1.7, "hut_kappe")
	chef = tier("kapi", Vector3.ZERO, 0.0, 0.7, "hut_helm")
	for f in [otter, guertel, chef]:
		f["quer"] = true


func _soll() -> float:
	return lerpf(VON, BIS, float(x("s")) / LIED.size())


func _nach_weg(x_: float) -> float:
	var v := pfad(x_ + 0.6) - pfad(x_ - 0.6)
	return atan2(-v.x, -v.z)


func lauf(delta: float) -> void:
	var alt := ort_x
	if akt == "ab":
		_ab(delta)
	else:
		ort_x = lerpf(ort_x, _soll(), minf(1.0, delta * 7.0))
		tuer.rotation.y = lerpf(tuer.rotation.y, 0.0, minf(1.0, delta * 6.0))
		plauder -= delta
		if plauder < 0.0 and naechster(18.0) != Vector3.INF:
			plauder = randf_range(9.0, 14.0)
			sag(chef, RUFE[randi() % RUFE.size()], 3.4, "br_brummig")
	klavier.position = pfad(ort_x)
	klavier.rotation = Vector3(0, _nach_weg(ort_x) + PI / 2.0, 0.02 * sin(uhr * 25.0) * minf(1.0, absf(ort_x - alt) * 20.0))   # Tasten zur Seite, dort läuft man
	if akt == "ab" and at > 5.0:
		return
	var hin := _nach_weg(ort_x)
	otter.n.position = pfad(ort_x - 1.45) + Vector3(0, 0, 0.05 * sin(uhr * 11.0))
	guertel.n.position = pfad(ort_x - 1.55) + Vector3(0, 0, 0.75)
	otter.zu = hin
	guertel.zu = hin
	chef.n.position = pfad(ort_x + 2.3)
	chef.zu = hin + PI


## Falsche Adresse: Tür auf, Tür zu, und das Klavier rollt den ganzen Weg zurück
func _ab(delta: float) -> void:
	var n := int(dat[0])
	tuer.rotation.y = lerpf(tuer.rotation.y, 1.9 if at > 1.0 and at < 4.2 else 0.0, minf(1.0, delta * 9.0))
	dame.n.visible = at > 1.0 and at < 4.4
	dame.n.position = Vector3(0.6, 0, -0.75 if at < 3.9 else 0.0)
	if at < 5.0:
		ort_x = lerpf(ort_x, BIS, minf(1.0, delta * 6.0))
	if beim(0.3):
		ton("klatsch", Vector3(0.6, 1.0, -0.5), 2.0, 0.6)
		ton("bell", Vector3(0.6, 1.0, -0.5), 0.0)
	if beim(1.4):
		sag(dame, TUER[n % TUER.size()], 2.9, "br_frau", 1.1)
	if beim(4.3):
		ton("slap", Vector3(0.6, 1.0, -0.5), 4.0, 0.5)
		pop(klavier, 0.05, 0.4)
	if beim(5.0):
		ton("ratter", klavier.position, 2.0)
		sag(chef, HINTER[n % HINTER.size()], 3.2, "br_hektisch")
	if at > 5.0:
		var u := clampf((at - 5.0) / 3.6, 0.0, 1.0)
		ort_x = lerpf(BIS, VON, u * u)
		var nr_ := LIED.size() - 1 - int(u * LIED.size())
		if u < 1.0 and beim(5.0 + 3.6 * floorf(u * LIED.size()) / LIED.size() + 0.001):   # das Lied rückwärts
			_note(LIED[nr_])
		var i := 0
		for f in [otter, guertel, chef]:
			f["quer"] = false
			geh(f, pfad(VON + 2.6 + i) + Vector3(0, 0, 0.8 * i - 0.8), 6.4, delta)
			f.tun = "jubel" if at < 8.0 else f.tun if f.tun == "redet" else ""
			i += 1
	if beim(8.6):
		ton("plumps", klavier.position, 3.0, 0.7)
		_note(0)
		_note(-12)
		pop(klavier, 0.1, 0.5)
	if at > 10.5:
		for f in [otter, guertel, chef]:
			f["quer"] = true
			f.tun = ""
		akt = ""


func _note(halb: int) -> void:
	main.play_sfx("marimba", klavier.global_position + Vector3(0, 1.2, 0), -2.0, pow(2.0, halb / 12.0), true)


func beginn() -> void:
	if akt == "schub":
		_note(LIED[clampi(int(dat[0]) - 1, 0, LIED.size() - 1)])
		if int(dat[0]) % 4 == 1:
			ton("creak", klavier.position, -6.0, 0.8)
		if int(dat[0]) == 12:
			sag(guertel, "Schneller! Ich mag den Refrain!", 2.6, "br_kind", 0.8)
		akt = ""


func tat(_s: int, _i: int) -> void:
	if ruhe > 0.0 or Time.get_ticks_msec() < h_t:
		return
	h_t = Time.get_ticks_msec() + int(TAKT * 1000.0)
	var k := x("s") + 1
	merke("s", k)
	melde("schub", [k])
	if k >= LIED.size():
		merke("n", x("n") + 1)
		los("ab", [x("n") - 1], 11.0)
		merke("s", 0)
		lohn(leute(12.0), "banane", 4, "Der Chef drückt dir 4 Bananen in die Hand. Fürs Schieben. Und fürs Schweigen.")


func target(p: Vector3) -> Array:
	if drin == null or akt == "ab" or main._flat(p).distance_to(main._flat(klavier.global_position)) > 3.6:
		return []
	return ["klavier", 0] if fk.schaut(klavier.global_position + Vector3(0, 1.0, 0), 4.5, 0.55) else []


func prompt(_t: Array) -> String:
	return "[E] Klavier schieben (oft!)"


func use(_t: Array) -> void:
	will(0)


func probe() -> Array:
	var f := []
	for i in LIED.size():
		h_t = 0
		tat(1, 0)
		if i == 9 and absf(_soll() - lerpf(VON, BIS, 10.0 / LIED.size())) > 0.01:
			f.append("klavier: es rollt nicht mit")
	if x("n") != 1 or x("s") != 0:
		f.append("klavier: kommt nicht an (%s)" % [main.prog.fern.get("klavier")])
	h_t = 0
	tat(1, 0)
	if x("s") != 0:
		f.append("klavier: schieben, während es zurückrollt")
	durch("ab", [0], 11.5)
	if akt != "" or absf(ort_x - VON) > 0.3:
		f.append("klavier: rollt nicht ganz zurück")
	return f


func bilder() -> Array:
	var b := ["klavier", Vector3(-1, 0, -11.0), Vector3(0, 1, -5.0), 0.45, Callable(), 0.0]
	b[4] = func():
		main.prog.get_or_add("fern", {})["klavier"] = {"r": int(main.season), "e": 1, "s": 14}
		await get_tree().create_timer(1.6).timeout
		b[1] = pfad(ort_x) + Vector3(0.4, 0, -4.6)
		b[2] = pfad(ort_x) + Vector3(0, 0.8, 0)
	return [b, ["klavier_tuer", Vector3(0.0, 0, -7.0), Vector3(1.0, 1.2, -1.0), 0.45, foto("ab", [0], 2.6), 0.0]]
