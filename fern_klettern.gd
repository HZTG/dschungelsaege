extends "res://fern216.gd"
## Update 216, Zone 4 (und fern_klettern9.gd, fern_klettern13.gd): ein Kletterbaum. Nur auf diese drei Bäume kommt man hinauf: Brettchen rund um den
## Stamm, jedes knarrt anders. Oben liegt ein Riesennest mit einem Ei, das schimpft. Hinunter geht es mit einem großen Blatt, langsam wie ein Segler.
## Stand: prog.fern.klettern4 {n: wie oft oben}

const PLATZ := AABB(Vector3(-3.0, 0, -3.0), Vector3(6.0, 14.0, 6.0))
const STUFEN := 15
const HUB := 0.66
const WINKEL := 0.62
const WEIT := 1.72
const NEST := Vector3(0, 10.15, 0)
const EI := [["Tür zu! Es zieht!", "Ich schlüpfe morgen. Oder im Herbst. Oder gar nicht.", "Bist du meine Mama? Du hast einen Bart."],
	["Psst, ich bin ein Stein. Ein ovaler.", "Nicht schütteln! Sonst werde ich Rührei.", "Schöne Aussicht, oder? Ich habe leider kein Fenster."],
	["Ich zähle Wolken. Bis jetzt: eins. Es ist dunkel hier.", "Klopf noch einmal, und ich klopfe zurück!", "KLOPF KLOPF! Ha! Siehst du!"]]
const OBEN := ["Hier oben gibt es keine Post und keine Affen. Herrlich!", "Von hier sieht das Camp aus wie Spielzeug.", "Wer hier hochkommt, darf sich König nennen. Bis zum Abstieg."]

var nr216 := 0
var ei: Node3D
var krone: Node3D
var stufen: Array = []
var auf_ := -1
var rede := 0
var war_oben := false


func _init() -> void:
	_ort(4, 0)


func _ort(z: int, n: int) -> void:
	nr216 = n
	_neu("klettern%d" % z, z, 4.2, ["Kletterbaum", "Hoher Kletterbaum", "Großer Kletterbaum"][n], ["Lumi: An dem Baum da vorne sind kleine Bretter. Rundherum, bis ganz nach oben!", "Lumi: Noch ein Baum mit Brettern. Und oben schimpft jemand.", "Lumi: Dieser Baum hat Stufen. Und eine Meinung."][n], "klett")


func ecke(i: int) -> Vector3:
	var w := i * WINKEL
	return Vector3(sin(w) * WEIT, 0.55 + i * HUB, -cos(w) * WEIT)


func aufbau() -> void:
	fern("KletterStamm")
	saeule(0.98, 9.9)
	krone = fern("KletterKrone", Vector3(0, 9.6, 0))
	stufen = []
	for i in STUFEN:
		var g := gelenk(ecke(i))
		g.rotation.y = -i * WINKEL
		fern("KletterStufe", Vector3(0, 0, 0.15), g)
		planke(Vector3(1.24, 0.16, 1.2), Vector3(0, -0.08, -0.25), g)
		stufen.append(g)
	fern("Riesennest", NEST - Vector3(0, 0.15, 0))
	for w in 2:                    # zwei Kästen über Kreuz: durch einen Zylinder fällt man genau in der Mitte hindurch
		planke(Vector3(2.9, 0.5, 2.9), NEST - Vector3(0, 0.2, 0)).rotation.y = w * PI / 4.0
	ei = fern("Riesenei", NEST + Vector3(0.6, 0.05, 0.5))


func tat(s: int, i: int) -> void:
	if not bei(s, Vector3.ZERO, 4.5, 14.0) or main._player(s).global_position.y < 8.5:
		return
	if i == 0:
		merke("n", x("n") + 1)
		melde("oben", [randi() % OBEN.size()])
		lohn([main._player(s)], ["honig", "goldpilz", "gold"][nr216], 1, "Im Nest lag etwas Glänzendes. Das Ei sagt, du darfst es haben.")
	else:
		rede = (rede + 1) % 3
		melde("ei", [rede])


func bild(delta: float) -> void:
	krone.rotation.z = 0.02 * sin(uhr * 0.9)
	ei.rotation.z = 0.12 * sin(uhr * 3.0) * maxf(0.0, sin(uhr * 0.7))
	var l := ich_hier()
	var im_nest: bool = l.y > 8.0 and l.y < 14.0 and Vector2(l.x, l.z).length() < 3.2
	krone.scale = krone.scale.lerp(Vector3(1.1, 0.13, 1.1) if im_nest else Vector3.ONE, minf(1.0, delta * 4.0))   # die Blätter machen Platz, sonst sieht man oben nur Grün
	var neu_ := -1
	for i in STUFEN:
		var g: Node3D = stufen[i]
		var drauf: bool = Vector2(l.x - g.position.x, l.z - g.position.z).length() < 0.85 and absf(l.y - ecke(i).y) < 0.35
		if drauf:
			neu_ = i
		g.rotation.x = lerpf(g.rotation.x, 0.06 if drauf else 0.0, minf(1.0, delta * 9.0))
	if neu_ != auf_ and neu_ >= 0:
		ton("creak", ecke(neu_), -6.0, 0.8 + neu_ * 0.05)
		ton("marimba", ecke(neu_), -10.0, pow(2.0, [0, 2, 4, 7, 9][neu_ % 5] / 12.0 + neu_ / 5 - 1.0))   # eine Tonleiter nach oben
	auf_ = neu_
	var hoch: bool = l.y > 9.5 and Vector2(l.x, l.z).length() < 2.2
	if hoch and not war_oben:
		will(0)
	war_oben = hoch or war_oben and l.y > 3.0


func fx(was: String, d: Array) -> void:
	if was == "oben":
		ton("fanfare", NEST, -3.0)
		main.confetti_at(wo(NEST + Vector3(0, 1.5, 0)))
		sagen(OBEN[int(d[0]) % OBEN.size()], NEST + Vector3(0, 2.6, 0), 3.5)
	else:
		pop(ei, 0.15)
		ton("klopf", ei.position, 0.0, 1.3)
		ton("quiek", ei.position, -4.0, 1.4)
		sagen(EI[nr216][int(d[0]) % 3], ei.position + Vector3(0, 1.7, 0), 3.2)


func target(_p: Vector3) -> Array:
	if drin == null:
		return []
	var l := ich_hier()
	if l.y < 9.2 or Vector2(l.x, l.z).length() > 2.4 or blatt_t > 0.0:
		return []
	return ["klett", 1] if fk.schaut(wo(ei.position + Vector3(0, 0.5, 0)), 2.6, 0.9) else ["klett", 2]


func prompt(t: Array) -> String:
	return "[E] An das Ei klopfen" if t[1] == 1 else "[E] Mit dem großen Blatt hinuntersegeln"


func use(t: Array) -> void:
	if t[1] == 1:
		will(1)
		return
	blatt_nehmen()
	var v: Vector3 = Basis(Vector3.UP, main.local_player.yaw) * Vector3(0, 0, -1)
	main.local_player.velocity.y = 7.0
	main.local_player.push = v * 9.0


func probe() -> Array:
	var f := []
	for i in STUFEN - 1:
		var a := ecke(i)
		var b := ecke(i + 1)
		if b.y - a.y > 1.0 or Vector2(b.x - a.x, b.z - a.z).length() > 1.6:
			f.append("%s: Stufe %d zu weit" % [art, i])
	if NEST.y - ecke(STUFEN - 1).y > 1.0:
		f.append("%s: Nest zu hoch über der letzten Stufe (%.2f)" % [art, NEST.y - ecke(STUFEN - 1).y])
	main.local_player.global_position = wo(NEST + Vector3(0, 0.1, 0))
	tat(1, 0)
	tat(1, 1)
	if x("n") != 1:
		f.append("%s: oben zählt nicht" % art)
	blatt_nehmen()
	_physics_process(BLATT_S + 1.0)
	if main.local_player.has_meta("blatt216"):
		f.append("%s: das Blatt bleibt hängen" % art)
	return f


func bilder() -> Array:
	return [["kletterbaum%d" % wild, Vector3(3.0, 0, -13.0), Vector3(0, 0, 0), 0.45, func(): pass, 0.4],
		["kletterbaum%d_oben" % wild, NEST + Vector3(-0.6, 0.1, -0.9), NEST + Vector3(0.6, 0, 0.5), 0.45, func():
			fx("ei", [1])
			await get_tree().create_timer(1.0).timeout, -0.2]]
