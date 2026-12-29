extends "res://weg219.gd"
## Runde 219, Zone 11: Ferdi an der Liane. Er schwingt hin und her und traut sich nicht loszulassen. Du rufst im richtigen Moment, er lässt wirklich sofort los.
## Weit vorne: Wäschekorb. Zu früh: Matsch. Beim Zurückschwingen: Busch. Die Liane geht nach der gemeinsamen Uhr, der eigene Zeitpunkt zählt.
## Stand: prog.fern.schwinger {n: Flüge, k: Mal in den Korb, s: gerade in Folge}

const PLATZ := AABB(Vector3(-4.6, 0, -2.4), Vector3(9.6, 5.4, 4.6))
const HAKEN := Vector3(0, 4.9, 0)
const LANG := 3.0
const WEIT := 0.95             # Ausschlag
const PERIODE := 3.6
const KORB := Vector3(4.3, 0, 0)
const MATSCH := Vector3(1.9, 0, 0)
const BUSCH := Vector3(-4.0, 0, 0)
const ANGST := ["Ich lasse gleich los! Gleich! ... Gleich!", "Sag du, wann! Ich habe die Augen zu!", "Ich hänge hier seit dem Frühstück!", "Von oben sieht das viel höher aus als von unten!"]
const SPRUCH := {"korb": ["KORB! Ich wohne jetzt hier!", "Getroffen! Und so weich! Sind das Unterhosen?", "Ich bin ein Vogel! Ein sehr schwerer Vogel!"],
	"matsch": ["Bäh! Zu früh! Matsch in beiden Ohren!", "Das war Absicht. Matsch ist gesund. *spuck*", "Noch mal! Diesmal mit weniger Boden!"],
	"busch": ["Falsche Richtung! Hier piekst alles!", "Ich habe ein Nest gefunden. Es sitzt auf mir.", "Aua. Aua. Aua. Beere? Mmh. Aua."]}

var ferdi: Dictionary
var otter: Dictionary
var liane: Node3D
var korb: Node3D
var busch: Node3D
var tafel: Label3D
var plauder := 2.0


func _init() -> void:
	_auftritt("schwinger", 11, 4.8, "Ferdi an der Liane", "Lumi: Da schreit doch einer? Ein Affe hängt an einer Liane und kommt nicht mehr herunter. Sag ihm, wann er loslassen soll!")


func stellen() -> void:
	mod("sw_gestell")
	for x_ in [-1.0, 1.0]:
		for z in [-1.5, 1.5]:
			saeule(0.22, 2.0, Vector3(x_ * 0.95, 0, z))
	liane = gelenk(HAKEN)
	mod("sw_liane", Vector3.ZERO, liane)
	korb = mod("sw_korb", KORB)
	mod("sw_matsch", MATSCH)
	busch = mod("sw_busch", BUSCH)
	mod("sw_tafel", Vector3(-2.2, 0, 1.9), null, 1.0, 0.2)
	tafel = fk.schild(drin, "", Vector3(-2.2, 1.4, 1.9) + Vector3(0, 0, -0.1).rotated(Vector3.UP, 0.2), 34, Color(0.12, 0.3, 0.1), PI + 0.2)
	_tafel()
	ferdi = tier("affe", HAKEN, 0.0, 1.0, "hut_helm")
	ferdi["starr"] = true
	otter = tier("otter", Vector3(3.4, 0, 1.3), 0.5, 1.4, "hut_dame")


func _tafel() -> void:
	tafel.text = tr("FERDI FLIEGT\nIm Korb: %d\nIn Folge: %d") % [x("k"), x("s")]


func phase() -> float:
	return takt(PERIODE) / PERIODE


func winkel(ph: float) -> float:
	return WEIT * sin(ph * TAU)


## Was passiert, wenn er bei dieser Phase loslässt: vorne hoch = Korb, sonst nach der Richtung
func wohin(ph: float) -> String:
	ph = fposmod(ph, 1.0)
	if ph > 0.07 and ph < 0.27:
		return "korb"
	return "busch" if ph >= 0.27 and ph < 0.77 else "matsch"


func _haengt(w: float) -> void:
	liane.rotation.z = w
	ferdi.n.position = HAKEN + Vector3(sin(w), -cos(w), 0) * (LANG + 1.75)
	ferdi.n.basis = Basis(Vector3(0, 0, 1), w) * Basis(Vector3.UP, PI * 0.75)
	ferdi.arm = Vector2(3.0, 3.0)


func lauf(delta: float) -> void:
	if akt == "flug":
		_flug(delta)
		return
	_haengt(winkel(phase()))
	ferdi.bein_l.rotation.x = 0.5 * sin(uhr * 7.0)
	ferdi.bein_r.rotation.x = -0.5 * sin(uhr * 7.0)
	guck(otter, ferdi.n.position * Vector3(1, 0, 1))
	plauder -= delta
	if plauder < 0.0 and naechster(14.0) != Vector3.INF:
		plauder = randf_range(8.0, 12.0)
		if randi() % 4 == 0:
			sag(otter, "Nicht in meine Wäsche! Die ist frisch!", 3.0, "br_oma", 1.1)
		else:
			sagen(ANGST[randi() % ANGST.size()], HAKEN + Vector3(0, 0.7, 0), 3.2)
			ton("br_affe", ferdi.n.position, 0.0, 1.2)


func _flug(delta: float) -> void:
	var was := str(dat[0])
	var von := HAKEN + Vector3(sin(winkel(dat[1])), -cos(winkel(dat[1])), 0) * (LANG + 1.75)
	var ziel: Vector3 = {"korb": KORB + Vector3(0, 0.35, 0), "matsch": MATSCH, "busch": BUSCH + Vector3(0, 0.3, 0)}[was]
	liane.rotation.z = winkel(phase()) * 0.6
	ferdi.arm = Vector2(2.6 + sin(at * 30.0), 2.6 - sin(at * 30.0))
	var u := at / 0.95
	if beim(0.0):
		sagen(["LOOOS!", "JETZT!", "SPRIIING!"][int(dat[2]) % 3], von + Vector3(0, 2.6, 0), 1.0)
		ton("huiii", von, 2.0, 1.2)
	if u < 1.0:
		ferdi.n.position = von.lerp(ziel, u) + Vector3(0, 1.9 * sin(u * PI), 0)
		ferdi.n.basis = Basis(Vector3(0, 0, 1), -TAU * u * signf(ziel.x - von.x + 0.01)) * Basis(Vector3.UP, PI * 0.75)
		return
	if beim(0.95):
		ton({"korb": "stoff", "matsch": "slap", "busch": "raschel"}[was], ziel, 5.0, 0.8)
		ton("plumps", ziel, 3.0)
		spritz(ziel + Vector3(0, 0.5, 0), {"korb": Color(0.95, 0.95, 1.0), "matsch": Color(0.35, 0.22, 0.12), "busch": Color(0.3, 0.6, 0.35)}[was], 28)
		if was != "matsch":
			pop(korb if was == "korb" else busch, 0.3, 0.7)
		_tafel()
	if at < 3.6:
		ferdi.n.position = ziel
		ferdi.n.basis = Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -1.4 if was == "matsch" and at < 1.9 else 0.0)
		ferdi.arm = Vector2(2.9, 2.9) if was == "korb" else Vector2(0.4, 0.4)
	if beim(1.8):
		var l: Array = SPRUCH[was]
		sagen(l[int(dat[2]) % l.size()], ziel + Vector3(0, 2.5, 0), 2.6)
		ton("br_affe", ziel, 2.0, 1.1)
	if was == "korb" and beim(1.3):
		otter.tun = "jubel" if int(dat[2]) % 2 else ""
		ton("applaus", ziel, -2.0)
		if int(dat[3]) % 3 == 0:
			main.confetti_at(wo(KORB + Vector3(0, 2.6, 0)))
			sag(otter, "Dreimal hintereinander! Jetzt wasche ich gern noch mal!", 3.2, "br_oma", 1.1)
	if at >= 3.6:
		ferdi["starr"] = false
		ferdi.arm = Vector2.INF
		ferdi.n.position.y = 0.0
		if at < 3.7:
			ferdi.n.rotation = Vector3.ZERO
		if geh(ferdi, Vector3(0, 0, 0), 4.0, delta):
			ferdi["starr"] = true
			otter.tun = ""
			akt = ""
			ton("boing", Vector3.ZERO, 0.0, 1.3)


func tat(_s: int, i: int) -> void:
	if ruhe > 0.0:
		return
	var ph := clampf(i / 1000.0, 0.0, 1.0)
	if absf(wrapf(ph - phase(), -0.5, 0.5)) > 0.2:   # so lange braucht kein Netz, dann zählt die Uhr vom Host
		ph = phase()
	var was := wohin(ph)
	merke("n", x("n") + 1)
	merke("s", x("s") + 1 if was == "korb" else 0)
	if was == "korb":
		merke("k", x("k") + 1)
	los("flug", [was, ph, x("n"), x("s")], 5.4)
	if was == "korb":
		var drei: bool = x("s") % 3 == 0
		lohn(leute(10.0), "kokos", 3 if drei else 1, "Ferdi teilt mit dir, was im Korb lag: 3 Kokosnüsse und eine Socke. Die Socke behält er." if drei else "Im Wäschekorb lag eine Kokosnuss. Frisch gewaschen!")


func target(p: Vector3) -> Array:
	if drin == null or akt == "flug" or main._flat(p).distance_to(node.position) > 10.0:
		return []
	return ["schwinger", 0] if fk.schaut(wo(Vector3(0, 1.6, 0)), 10.0, 0.72) or fk.schaut(ferdi.n.global_position + Vector3(0, 1.0, 0), 10.0, 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] JETZT loslassen!"


func use(_t: Array) -> void:
	will(int(phase() * 1000.0))


func probe() -> Array:
	var f := []
	if wohin(0.15) != "korb" or wohin(0.5) != "busch" or wohin(0.95) != "matsch":
		f.append("schwinger: falsches Ziel")
	for i in 3:
		ruhe = 0.0
		tat(1, int(phase() * 1000.0))
	if x("n") != 3:
		f.append("schwinger: Ferdi lässt nicht los")
	ruhe = 9.0
	tat(1, 0)
	if x("n") != 3:
		f.append("schwinger: zweimal losgelassen")
	for w in ["korb", "matsch", "busch"]:
		durch("flug", [w, 0.2, 1, 3], 9.0)
		if akt != "":
			f.append("schwinger: kommt aus %s nicht zurück" % w)
	return f


func bilder() -> Array:
	return [["schwinger", Vector3(0.0, 0, -10.0), Vector3(0.4, 1.9, 0), 0.45, func():
			while absf(phase() - 0.93) > 0.03:
				await get_tree().process_frame, 0.12],
		["schwinger_korb", Vector3(1.6, 0, -7.6), Vector3(2.8, 1.0, 0), 0.45, foto("flug", ["korb", 0.18, 1, 3], 0.9), 0.05]]
