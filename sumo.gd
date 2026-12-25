extends "res://waldwunsch.gd"
## vv-kauf, Zone 21: das Kapi-Sumo. Zwei riesige Wasserschweine stehen im Ring, auf jeder Seite lenken bis zu zwei Freunde. Wer schneller
## [E] drückt, schiebt den anderen aus dem Ring, und der plumpst auf den Po. Allein kämpft das andere Kapi von selbst. Zugaben: ein Huhn mit
## Fächer als Schiedsrichter und zwei Kanonen, die beim Sieg Blüten verschießen.

const BODEN := 0.36
const VOR := 2.2             # Schiedsrichter zählt an
const WEG := 1.9             # so weit schiebt man bis zum Rand
const DRUCK := 0.05
const JUBEL := 5.0
const RUFE := ["Los geht es!", "Drückt, drückt!", "Bitte recht dick!"]

var schub := 0.0             # -1 bis 1, + = Moppel schiebt Knödel hinaus
var schub_w := 0.0
var lz := -1.0               # -1 = Pause, sonst Sekunden seit dem Anzählen
var sieg_t := -1.0
var gewinner := 0
var stoss := [9.0, 9.0]
var stark := 0.3             # Host: so kräftig ist das Kapi ohne Reiter
var kapis: Array = []
var huhn: Node3D
var faecher: Node3D
var blase_n: Label3D
var blueten: Array = []


func _init() -> void:
	wer = "sumo"
	z = -18
	ab = 21
	plaetze = 4
	titel = "Kapi-Sumo"
	icon = "ww_sumo"


func _ort() -> void:
	ding("SumoRing")
	rohr(4.5, BODEN)
	kapis = [ding("SumoKapi"), ding("SumoKapi")]
	for k in kapis:
		rohr(1.6, 3.0, Vector3.ZERO, k)
	laterne(Vector3(0, 5.6, 0), 11.0)
	huhn = null
	blueten = []
	if hat("sumo_huhn"):
		huhn = ding("SumoHuhn", Vector3(0, BODEN, 3.0))
		faecher = ding("Faecher", Vector3(0.5, 0.8, -0.3), 0.0, huhn)
		blase_n = fk.blase(huhn, 2.5)
		blase_n.visible = false
	if hat("blueten_kanone"):
		for s in [-1.0, 1.0]:
			ding("BluetenKanone", Vector3(s * 5.9, 0, -1.2), s * 0.9)
			kiste(Vector3(1.0, 1.4, 1.4), Vector3(s * 5.9, 0.7, -1.2))
			var q := wolke(Color(1.0, 0.62, 0.78) if s > 0.0 else Color(1.0, 0.85, 0.92), 90, 3.2, Vector3(-s * 0.5, 1.3, -0.35) * 6.5, 0.2, 0.13, 4.0)
			q.position = Vector3(s * 5.4, 1.8, -1.6)
			q.spread = 22.0
			q.one_shot = true
			q.explosiveness = 0.75
			blueten.append(q)
	_stellen()


## Kapi k (0 links, 1 rechts), beide schauen zur Mitte
func kapi(k: int) -> Transform3D:
	var s := -1.0 if k == 0 else 1.0
	var x := s * 1.75 + schub_w * WEG
	var b := Basis(Vector3.UP, s * PI / 2.0)
	var y := BODEN
	var kampf := lz >= VOR and sieg_t < 0.0
	if kampf:
		b = b * Basis(Vector3.RIGHT, -0.06 - 0.05 * exp(-stoss[k] * 6.0)) * Basis(Vector3.BACK, 0.03 * sin(uhr * 9.0 + k))
	if sieg_t >= 0.0:
		if k == gewinner:
			y += 0.4 * absf(sin(sieg_t * 6.0)) * smoothstep(JUBEL, JUBEL - 0.6, sieg_t)
			b = b * Basis(Vector3.BACK, 0.09 * sin(sieg_t * 6.0))
		else:  # plumpst rückwärts auf den Po und steht am Ende wieder auf
			var u := smoothstep(0.0, 0.5, sieg_t) * smoothstep(JUBEL, JUBEL - 1.0, sieg_t)
			b = b * Basis(Vector3.RIGHT, 0.62 * u)
			y -= BODEN * u - 0.25 * u * exp(-maxf(0.0, sieg_t - 0.5) * 4.0) * absf(sin(sieg_t * 9.0))
			x += s * 0.5 * u
	elif lz >= 0.0 and lz < VOR:  # Beine heben und stampfen
		b = b * Basis(Vector3.BACK, 0.16 * sin(lz / VOR * TAU))
	return Transform3D(b, Vector3(x, y, 0))


func sitz(i: int) -> Vector3:
	return kapi(i / 2) * Vector3(-1.0 if i % 2 == 0 else 1.0, 2.76, 0.12)


func sitz_dreh(i: int) -> Basis:
	return kapi(i / 2).basis


func ausstieg(i: int) -> Vector3:
	return Vector3(-3.0 if i < 2 else 3.0, 0.3, -5.6 - 0.8 * (i % 2))


func lauf(delta: float) -> void:
	stoss[0] += delta
	stoss[1] += delta
	schub_w = move_toward(schub_w, schub, delta * 1.6)
	if lz >= 0.0:
		var alt := lz
		lz += delta
		if alt < VOR and lz >= VOR:
			ton("trillerpfeife", Vector3(0, 2, 3), -4.0)
			_sagen("Los!")
	if sieg_t >= 0.0:
		sieg_t += delta
		if sieg_t > JUBEL:
			sieg_t = -1.0
			lz = -1.0
			schub = 0.0


func _sagen(text: String) -> void:
	if huhn:
		blase_n.text = tr(text)


func _nah(_delta: float) -> void:
	_stellen()
	_schieben(Vector3(0, 0, 0), 4.6, 3.2)


func _stellen() -> void:
	for k in 2:
		kapis[k].transform = kapi(k)
	if huhn:
		huhn.rotation.y = 0.35 * sin(uhr * 1.3) if lz < 0.0 else 0.5 * schub_w * -1.0
		huhn.position.y = BODEN + (0.25 * absf(sin(uhr * 8.0)) if sieg_t >= 0.0 else 0.0)
		faecher.rotation = Vector3(0, 0, (0.9 if gewinner == 0 else -0.9) if sieg_t >= 0.0 else 0.25 * sin(uhr * 5.0))
		blase_n.visible = lz >= 0.0 and lz < VOR + 1.5 or sieg_t >= 0.0


func platz_da(_i: int) -> bool:
	return sieg_t < 0.0


## Host: das Kapi ohne Reiter drückt von selbst
func _host(delta: float) -> void:
	super(delta)
	if lz < VOR or sieg_t >= 0.0:
		return
	var links: bool = gaeste.values().any(func(i): return i < 2)
	var rechts: bool = gaeste.values().any(func(i): return i >= 2)
	if links == rechts and not links:
		schub += randf_range(-0.5, 0.5) * delta
	elif links != rechts:
		schub += (-stark if links else stark) * delta * (0.6 + 0.4 * sin(uhr * 1.7))
	_rand()


func _rand() -> void:
	if absf(schub) >= 1.0 and sieg_t < 0.0:
		fx.rpc("sieg", [0 if schub > 0.0 else 1])


func wunsch(s: int, was: String, _i: int) -> void:
	if was == "los" and lz < 0.0:
		stark = randf_range(0.14, 0.3)
		fx.rpc("los", [randi() % RUFE.size()])
	elif was == "druck" and gaeste.has(s) and lz >= VOR and sieg_t < 0.0 and frisch(s, 130):
		var k: int = gaeste[s] / 2
		var mit: int = gaeste.values().filter(func(i): return i / 2 == k).size()
		fx.rpc("druck", [k, clampf(schub + (DRUCK if k == 0 else -DRUCK) / mit, -1.0, 1.0)])
		_rand()


func passiert(was: String, d: Array) -> void:
	match was:
		"los":
			lz = 0.0
			sieg_t = -1.0
			schub = 0.0
			_sagen(RUFE[int(d[0])])
			ton("conga", Vector3(0, 1, 0), 2.0, 0.5)
			ton("kapi", Vector3(0, 3, 0), 0.0, 0.6)
		"druck":
			schub = float(d[1])
			stoss[int(d[0])] = 0.0
			ton("tapir" if randf() < 0.12 else "klopf", Vector3(0, 2, 0), -6.0, 0.6)
		"sieg":
			gewinner = int(d[0])
			sieg_t = 0.0
			schub = 1.0 if gewinner == 0 else -1.0
			_sagen(["Sieg für Moppel!", "Sieg für Knödel!"][gewinner])
			ton("plumps", Vector3(3.0 if gewinner == 0 else -3.0, 1, 0), 3.0, 0.6)
			ton("bumm", Vector3.ZERO, -4.0, 0.6)
			ton("applaus", Vector3(0, 2, 0), -3.0)
			for q in blueten:
				q.restart()
				q.emitting = true
			if not headless and fk.nah(node, 16.0):
				main.notify_local(["Moppel gewinnt das Kapi-Sumo!", "Knödel gewinnt das Kapi-Sumo!"][gewinner])


func stand() -> Array:
	return [schub, lz, sieg_t, gewinner]


func setze(d: Array) -> void:
	schub = float(d[0])
	gewinner = int(d[3])
	if absf(lz - float(d[1])) > 0.6:
		lz = float(d[1])
	if absf(sieg_t - float(d[2])) > 0.6:
		sieg_t = float(d[2])


func target(_p: Vector3) -> Array:
	if not steht() or gaeste.has(main._my_id()) or sieg_t >= 0.0:
		return []
	var k: int = main.interact.bester([[welt(Vector3(-2.0, 2.0, 0)), 6.5, 0.8], [welt(Vector3(2.0, 2.0, 0)), 6.5, 0.8]], self)
	if k < 0:
		return []
	for i in [k * 2, k * 2 + 1]:
		if not i in gaeste.values():
			return ["rein", i]
	return []


func fahrt_target() -> Array:
	return [] if sieg_t >= 0.0 or lz >= 0.0 and lz < VOR else ["druck"] if lz >= VOR else ["los"]


func prompt(p: Array) -> String:
	match p[0]:
		"rein":
			return ["[E] Auf Moppel klettern", "[E] Auf Knödel klettern"][int(p[1]) / 2]
		"los":
			return "[E] Kampf starten. Springen: absteigen"
		"druck":
			return "[E] Drücken, so schnell du kannst!"
	return ""


func _pruef() -> Array:
	var f := []
	_hin()
	req("los", 0)
	_sprung(0, VOR + 0.2)
	stark = 0.2
	var n := 0
	while sieg_t < 0.0 and n < 400:  # drückt fünfmal je Sekunde
		n += 1
		letzter.clear()
		req("druck", 0)
		for k in 6:
			uhr += 1.0 / 30.0
			_host(1.0 / 30.0)
			lauf(1.0 / 30.0)
	if sieg_t < 0.0 or gewinner != 0 or n < 20:
		f.append("sumo Sieg %d nach %d Mal Drücken" % [gewinner, n])
	if _sprung(2, JUBEL + 0.5) > 0.5 or lz >= 0.0:
		f.append("sumo springt oder endet nicht")
	req("los", 0)
	_sprung(0, VOR + 0.2)
	for i in 900:  # wer nichts tut, verliert. Die Uhr läuft mit, sonst bleibt das Kapi in einem schwachen Moment stehen
		uhr += 1.0 / 30.0
		_host(1.0 / 30.0)
		lauf(1.0 / 30.0)
		if sieg_t >= 0.0:
			break
	if sieg_t < 0.0 or gewinner != 1:
		f.append("sumo Gegner schläft")
	_sprung(0, JUBEL + 0.5)
	req("raus", 0)
	return f


func posen() -> void:
	bild("sumo", Vector3(-0.5, 0.3, -10.2), Vector3(0, 2.4, 0), 0.05, func():
		freunde([0, 1, 2])
		lz = VOR + 0.1
		schub = 0.2)
	bild("sumo_sieg", Vector3(0.5, 0.3, -10.2), Vector3(0, 2.6, 0), 0.08, func():
		freunde([0, 3])
		schub = 1.0
		schub_w = 1.0
		lz = 9.0
		passiert("sieg", [0])
		await get_tree().create_timer(1.1).timeout)
	bild("sumo_drauf", Vector3(6.0, 0.3, -8.0), Vector3(0, 1.8, 0), 0.0, func():
		lz = VOR + 0.1
		_setz_mich(1, -0.1))
