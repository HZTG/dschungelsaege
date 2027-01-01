extends "res://fernort.gd"
## Zone 21: auf einem runden Stein liegt ein riesiges Blatt Papier. Fünfmal falten (gern zu mehreren), dann ist es ein Kranich. Er wacht auf,
## fliegt zwei Runden und zeigt allen in der Nähe den Weg zu einem geheimen Ort, den ihr noch nicht gefunden habt. Danach liegt neues Papier da.
## Für jeden Kranich hängt ein kleiner an der Leine. Stand: prog.fern.kranich {f: Falten, n: fertige Kraniche}

const PLATZ := AABB(Vector3(-5.0, 0, -5.4), Vector3(10.0, 7.0, 10.4))
const FALTEN := 5
const LEINE := 7
const FLUG_S := 11.0
const PAPIER := Vector3(0, 0.5, 0)
const GR_VOGEL := 1.8
const GR_FORM := [1.25, 1.25, 1.6, 1.8, 1.8]  # je öfter gefaltet, desto kleiner das Modell
const RUNDE_R := 6.5

var form: Array = []
var gezeigt := -1
var dreh := 0.0
var vogel: Node3D
var fluegel: Array = []
var kleine: Array = []
var flug := -1.0              # Sekunden seit dem Aufwachen (-1 = schläft)
var frei_ab := 0.0            # Host


func _init() -> void:
	_fern("kranich", 21, 5.0, "Faltkranich", "Lumi: Da liegt ein Blatt Papier, so groß wie ein Zelt. Wer faltet denn so etwas?")


func aufbau() -> void:
	fern("FaltPlatz")
	saeule(2.6, 0.42)
	form = []
	for i in FALTEN:
		var p := fern("Falt%d" % i, PAPIER, null, GR_FORM[i])
		p.visible = false
		form.append(p)
	gezeigt = -1
	vogel = _kranich(drin, GR_VOGEL)
	vogel.visible = false
	kleine = []
	for i in LEINE:
		var u := (i - (LEINE - 1) * 0.5) / 3.6
		var k := _kranich(drin, 0.2)
		k.position = Vector3(u * 2.6, 3.0 - 0.5 * (1.0 - u * u) - 0.28, 2.2)
		k.rotation.y = 0.5 * sin(i * 2.0)
		kleine.append(k)
	fluegel = [vogel.get_meta("r"), vogel.get_meta("l")]


func _kranich(e: Node3D, gr: float) -> Node3D:
	var k := gelenk(Vector3.ZERO, e)
	k.scale = Vector3.ONE * gr
	fern("KranichLeib", Vector3.ZERO, k)
	for s in [1.0, -1.0]:
		var g := gelenk(Vector3(0.06 * s, 0.6, 0), k)
		fern("KranichFluegel", Vector3.ZERO, g).rotation.y = 0.0 if s > 0.0 else PI
		k.set_meta("r" if s > 0.0 else "l", g)
	return k


func bild(delta: float) -> void:
	var f := x("f")
	for i in LEINE:
		kleine[i].visible = i < x("n")
		kleine[i].rotation.z = sin(uhr * 1.4 + i) * 0.12
	if flug >= 0.0:
		flug += delta
		_fliegen(flug)
		if flug > FLUG_S:
			flug = -1.0
			vogel.visible = false
			gezeigt = -1
	var soll := f if flug < 0.0 and f < FALTEN else -1
	if soll != gezeigt:
		for i in FALTEN:
			form[i].visible = i == soll
		if soll >= 0:
			var p: Node3D = form[soll]
			var g: float = GR_FORM[soll]
			p.scale = Vector3(0.05, g, g)
			var tw := p.create_tween()
			tw.tween_property(p, "scale", Vector3.ONE * g, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		gezeigt = soll
	if soll >= 0:
		form[soll].position.y = PAPIER.y + 0.04 + 0.03 * sin(uhr * 2.0)
		form[soll].rotation.z = 0.02 * sin(uhr * 1.7)


## Aufrichten, abheben, zwei Runden, dann über die Bäume davon
func _fliegen(t: float) -> void:
	vogel.visible = true
	var auf := smoothstep(0.6, 3.0, t)
	var fort := smoothstep(FLUG_S - 2.5, FLUG_S, t)
	var w := maxf(0.0, t - 1.6) * 1.35
	var r := RUNDE_R * smoothstep(1.4, 4.0, t) + fort * 26.0
	var p := Vector3(sin(w) * r, PAPIER.y + 0.3 + auf * 7.5 + fort * 9.0 + sin(t * 2.0) * 0.3, -cos(w) * r)
	var v := p - vogel.position
	vogel.position = p
	if t > 1.7 and Vector2(v.x, v.z).length() > 0.001:
		vogel.rotation.y = lerp_angle(vogel.rotation.y, atan2(-v.x, -v.z), 0.12)
		vogel.rotation.z = lerpf(vogel.rotation.z, -0.35, 0.05)
	else:
		vogel.rotation.z = 0.0
	var s := sin(t * (6.5 if t < 5.0 else 4.0)) * 0.65 + 0.15
	if t < 0.6:
		s = lerpf(1.35, 0.4, t / 0.6)
	fluegel[0].rotation.z = s
	fluegel[1].rotation.z = -s


func tat(_s: int, _i: int) -> void:
	if uhr < frei_ab:
		return
	var f := x("f") + 1
	if f < FALTEN:
		frei_ab = uhr + 0.45
		merke("f", f)
		melde("falt", [f])
		return
	frei_ab = uhr + FLUG_S + 1.0
	merke("f", 0)
	merke("n", mini(LEINE, x("n") + 1))
	melde("los", [_geheim()])
	var da := leute(14.0)
	lohn(da, "kokos", 3, "Unter dem Papier lag noch etwas für dich.")


## Host: ein geheimer Ort in offenen Zonen, den ihr noch nicht gefunden habt, am liebsten in dieser Zone. INF = alle gefunden
func _geheim() -> Vector3:
	var e: Node = main.draussen.ecken
	var best := Vector3.INF
	var nr_ := -1
	var ab_ := INF
	for n in e.dinge:
		var o: Dictionary = e.ort(n.z)
		if int(o.z) <= int(main.unlocked_zone) and e.stand_von(n.z) != 2 and o.p.distance_to(node.position) < ab_:
			ab_ = o.p.distance_to(node.position)
			best = o.p
			nr_ = n.z
	if nr_ >= 0:
		e.gesehen(nr_)   # sonst wäre er morgen vielleicht nicht mehr da
	return best


func fx(was: String, d: Array) -> void:
	match was:
		"falt":
			ton("papier", PAPIER, 4.0, 0.7 + 0.08 * int(d[0]))
			main.chips(wo(PAPIER + Vector3(0, 0.4, 0)), Color(1.0, 0.75, 0.85), 8)
		"los":
			flug = 0.0
			vogel.position = PAPIER
			vogel.rotation = Vector3.ZERO
			for p in form:
				p.visible = false
			gezeigt = -1
			ton("sz_stern", PAPIER, 2.0)
			for k in 4:
				spaeter(0.9 + k * 1.1, func():
					ton("wusch", vogel.position, 0.0, 0.8)
					main.chips(vogel.global_position, Color(1.0, 0.7, 0.82), 12))
			if ich_hier().length() > 18.0:
				return
			if d[0] == Vector3.INF:
				spaeter(3.0, func(): main.notify_local("Der Kranich fliegt eine Ehrenrunde. Ihr habt schon jeden geheimen Ort gefunden, den er kennt."))
			else:
				spaeter(FLUG_S - 2.5, func():
					main.notify_local("Der Kranich kennt einen geheimen Ort! Folge den Pfeilen am Boden, die Rauchsäule steht genau dort.")
					fk.wegvogel.zeig(d[0]))


func target(_p: Vector3) -> Array:
	return ["falten"] if drin and flug < 0.0 and fk.schaut(wo(PAPIER), 4.6, 0.6) else []


func prompt(_t: Array) -> String:
	return tr("[E] Das große Papier falten (%d/%d)") % [x("f"), FALTEN]


func use(_t: Array) -> void:
	will()


func probe() -> Array:
	var f := []
	for k in FALTEN:
		frei_ab = 0.0
		tat(1, 0)
	if x("n") != 1 or x("f") != 0:
		f.append("kranich: %d gefaltet, %d Falten" % [x("n"), x("f")])
	frei_ab = 0.0
	if _geheim() != Vector3.INF and main.zone_at(_geheim()) < 1:
		f.append("kranich zeigt ins Leere")
	return f


func bilder() -> Array:
	return [["falt0", Vector3(2.6, 0.3, -7.0), Vector3(0, 1.0, 0), 0.45, Callable()], ["falt3", Vector3(-2.0, 0.3, -5.6), Vector3(0, 0.7, 0), 0.45, func():
			merke("f", 3)
			merke("n", 4)
			await get_tree().create_timer(0.8).timeout],
		["kranich", Vector3(2.6, 0.3, -7.0), Vector3(0, 3.0, 0), 0.45, func():
			flug = 0.0
			vogel.position = PAPIER
			await get_tree().create_timer(2.5).timeout]]
