extends "res://waldwunsch.gd"
## vv-kauf, Zone 17: der Riesen-Schaukelstuhl. Fünf Freunde sitzen nebeneinander und sehen aus wie Zwerge. [E] gibt Schwung: am meisten
## bringt es, wenn der Stuhl gerade unten durchschwingt. Zugaben: eine riesige Katze, die beim Kraulen schnurrt, und eine Stehlampe zum
## Anknipsen, so hoch wie ein Haus.

const KUFE := 8.5            # Radius der Kufen, wie art/waldwunsch.py
const TAKT := 2.0            # Schwingung (Bogenmaß je Sekunde)
const WEIT := 0.29
const KATZE := Vector3(-5.6, 0, -2.0)
const LAMPE := Vector3(5.6, 0, 1.6)

var neig := 0.0              # + = nach hinten gelehnt
var dreh := 0.0
var licht_an := true
var schnurr := -1.0
var stuhl: Node3D
var katze: Node3D
var schwanz: Node3D
var birne: OmniLight3D
var schirm: MeshInstance3D
var knarrt := 0.0


func _init() -> void:
	wer = "schaukelstuhl"
	z = -16
	ab = 17
	plaetze = 5
	titel = "Riesen-Schaukelstuhl"
	icon = "ww_stuhl"


func _ort() -> void:
	stuhl = ding("RiesenStuhl")
	kiste(Vector3(5.6, 0.3, 3.6), Vector3(0, 3.0, 0), stuhl)
	kiste(Vector3(5.6, 5.0, 0.4), Vector3(0, 5.6, 2.2), stuhl)
	laterne(Vector3(-2.7, 9.2, 2.7), 9.0)
	laterne_n.reparent(stuhl, false)
	katze = null
	if hat("riesen_katze"):
		katze = ding("RiesenKatze", KATZE)
		schwanz = ding("KatzenSchwanz", KATZE + Vector3(-1.8, 0.6, 0))
		kiste(Vector3(3.6, 1.8, 2.2), KATZE + Vector3(0, 0.9, 0))
	birne = null
	if hat("riesen_lampe"):
		schirm = ding("RiesenLampe", LAMPE)
		rohr(0.9, 6.0, LAMPE)
		birne = OmniLight3D.new()
		birne.light_color = Color(1.0, 0.82, 0.5)
		birne.omni_range = 15.0
		birne.position = LAMPE + Vector3(0, 5.0, 0)
		node.add_child(birne)
	_stellen()


## Der Stuhl rollt auf seinen Kufen: nach hinten gelehnt steht er ein Stück weiter hinten
static func gerollt(a: float) -> Transform3D:
	var b := Basis(Vector3.RIGHT, a)
	return Transform3D(b, Vector3(0, KUFE, KUFE * a) + b * Vector3(0, -KUFE, 0))


func sitz(i: int) -> Vector3:
	return gerollt(neig) * Vector3((i - 2) * 1.02, 2.98, -0.05)


func sitz_dreh(_i: int) -> Basis:
	return gerollt(neig).basis


func ausstieg(i: int) -> Vector3:
	return Vector3((i - 2) * 1.02, 0.3, -4.6)


func lauf(delta: float) -> void:
	var alt := neig
	dreh -= (neig * TAKT * TAKT + dreh * 0.09) * delta
	neig = clampf(neig + dreh * delta, -WEIT * 1.1, WEIT * 1.1)
	if signf(alt) != signf(neig) and absf(dreh) > 0.12 and uhr - knarrt > 0.4:
		knarrt = uhr
		ton("creak", Vector3(0, 1, 0), -10.0 + 14.0 * absf(dreh), 0.6 if dreh > 0.0 else 0.72)
	if schnurr >= 0.0:
		schnurr += delta
		if schnurr > 4.0:
			schnurr = -1.0


func _nah(_delta: float) -> void:
	_stellen()
	if absf(dreh) > 0.05:
		_schieben(Vector3(0, 0, 0), 4.0, 2.6)


func _stellen() -> void:
	stuhl.transform = gerollt(neig)
	if katze:
		var atem := 0.02 * sin(uhr * 1.6) + (0.012 * sin(uhr * 40.0) if schnurr >= 0.0 else 0.0)
		katze.scale = Vector3(1.0, 1.0 + atem, 1.0 + atem)
		schwanz.rotation = Vector3(0, 0.25 * sin(uhr * (4.0 if schnurr >= 0.0 else 0.9)), 0)
	if birne:
		birne.visible = licht_an
		birne.light_energy = 3.0 if main.is_night() else 1.0


## Schwung in Fahrt-Richtung: unten durch zählt voll, am Umkehrpunkt fast nichts
static func schub(a: float, v: float) -> float:
	var weit := sqrt(a * a + (v / TAKT) * (v / TAKT))
	if weit < 0.03:
		return 0.09
	return signf(v) * (0.02 + 0.09 * clampf(1.0 - absf(a) / weit, 0.0, 1.0))


func wunsch(s: int, was: String, _i: int) -> void:
	if was == "schwung" and gaeste.has(s) and frisch(s, 500):
		var v := dreh + schub(neig, dreh)
		var weit := sqrt(neig * neig + (v / TAKT) * (v / TAKT))
		fx.rpc("schwung", [neig, v * minf(1.0, WEIT / maxf(weit, 0.01))])
	elif was == "licht" and hat("riesen_lampe"):
		fx.rpc("licht", [not licht_an])
	elif was == "katze" and hat("riesen_katze") and schnurr < 0.0:
		fx.rpc("katze", [])


func passiert(was: String, d: Array) -> void:
	match was:
		"schwung":
			neig = lerpf(neig, float(d[0]), 0.5) if absf(neig - float(d[0])) < 0.15 else float(d[0])
			dreh = float(d[1])
			ton("schwung", Vector3(0, 4, 0), -8.0, 0.6)
		"licht":
			licht_an = d[0]
			ton("klack", LAMPE + Vector3(0, 4, 0), 0.0, 1.4)
		"katze":
			schnurr = 0.0
			ton("schnurr", KATZE + Vector3(0, 1, 0), 4.0, 0.6)
			if not headless:
				main.chips(welt(KATZE + Vector3(1.6, 2.2, 0)), Color(0.98, 0.5, 0.65), 14)


func stand() -> Array:
	return [neig, dreh, licht_an]


func setze(d: Array) -> void:
	if absf(neig - float(d[0])) > 0.12 or absf(dreh - float(d[1])) > 0.2:
		neig = float(d[0])
		dreh = float(d[1])
	licht_an = d[2]


func target(_p: Vector3) -> Array:
	if not steht() or gaeste.has(main._my_id()):
		return []
	var p := [[welt(Vector3(0, 2.6, -1.0)), 6.5, 0.6], [welt(KATZE + Vector3(1.0, 1.0, 0)), 4.0, 0.75], [welt(LAMPE + Vector3(-0.3, 1.6, -0.6)), 3.4, 0.75]]
	var k: int = main.interact.bester(p, self)
	if k == 1 and katze:
		return ["katze"]
	if k == 2 and birne:
		return ["licht"]
	return ["rein", frei()] if k == 0 and frei() >= 0 else []


func fahrt_target() -> Array:
	return ["schwung"]


func prompt(p: Array) -> String:
	return {"rein": "[E] Auf den Schaukelstuhl klettern", "katze": "[E] Katze kraulen", "licht": "[E] An der Lampenschnur ziehen",
		"schwung": "[E] Schwung geben. Springen: absteigen"}[p[0]]


func _pruef() -> Array:
	var f := []
	_hin()
	var weit := 0.0
	for i in 60:
		_druecken("schwung", 1, 0.5)
		weit = maxf(weit, absf(neig))
	if weit < WEIT * 0.75 or weit > WEIT * 1.12:
		f.append("stuhl schaukelt %.2f weit" % weit)
	if _sprung(0, 5.0) > 0.25:
		f.append("stuhl springt")
	_sprung(0, 60.0)
	if absf(neig) > 0.06:
		f.append("stuhl hört nicht auf %.2f" % neig)
	var war := licht_an
	req("licht", 0)
	if licht_an == war:
		f.append("lampe geht nicht")
	req("raus", 0)
	return f


func posen() -> void:
	bild("schaukelstuhl", Vector3(1.0, 0.3, -11.5), Vector3(0, 4.2, 0), 0.15, func():
		freunde([0, 2, 3, 4]))
	bild("schaukelstuhl_nacht", Vector3(5.0, 0.3, -11.5), Vector3(0.5, 3.8, 0), 0.05, Callable(), 0.95)
	bild("schaukelstuhl_drauf", Vector3(6.0, 0.3, -8.0), Vector3(0, 1.8, 0), 0.0, func():
		_setz_mich(1, -0.25))
