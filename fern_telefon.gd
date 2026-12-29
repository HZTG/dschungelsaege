extends "res://fern216.gd"
## Update 216, Zone 2: das Wurzel-Telefon. Eine dicke Wurzel mit Wählscheibe und Trichter. Wer abhebt, hat jemanden aus dem Wald dran: das Eichhörnchen,
## den Mond, den Bach ... Alle paar Minuten klingelt es von allein. Zwölf Leute rufen an, mancher legt etwas in den Trichter.
## Stand: prog.fern.telefon {n: Gespräche, d: welche schon dran waren (Bits)}

const PLATZ := AABB(Vector3(-2.6, 0, -2.6), Vector3(5.2, 3.4, 5.2))
const VORN := Vector3(0, 1.5, -1.6)
const HAKEN := Vector3(-0.9, 2.25, -0.35)
const SATZ_S := 3.1
const LEUTE := [
	["Hallo? Hier ist das Eichhörnchen aus Baum sieben.", "Hast du meine Nuss gesehen? Sie ist rund. Und braun.", "Ach. Ich sitze drauf. Tschüss!"],
	["Guten Tag, hier spricht der Bach.", "Ich laufe gerade. Ich rufe später noch mal an.", "Blubb. Nein, ich laufe immer noch."],
	["Pizza Tannenzapfen, was darf es sein?", "Einmal Zapfen mit Zapfen und extra Zapfen. Gern!", "Kommt in vierzig Jahren. Bitte nicht wegziehen."],
	["Psst. Hier ist der Pilz neben dir.", "Nicht hinsehen! Jetzt hast du hingesehen.", "Du stehst übrigens auf meinem Cousin."],
	["Hier ist deine linke Socke.", "Mir geht es gut. Ich wohne jetzt am Meer.", "Sag der rechten, ich schreibe ihr!"],
	["Krrr ... pschüü ... krrr ...", "Hm? Wer ist da? Hier ist das Murmeltier.", "Ruf im Frühling noch mal an. Krrr ..."],
	["Hallo, hier ist das Echo.", "Hallo, hier ist das Echo.", "Hör auf, mir nachzusprechen!"],
	["Bin ich im Radio?", "Mama! Ich bin im Radio! Grüße an alle Ameisen!", "Das sind viertausend Namen. Hast du Zeit?"],
	["Hier ist der Mond. Ist bei euch gerade dunkel?", "Gut. Dann habe ich mich nicht im Tag geirrt.", "Das passiert mir nämlich manchmal."],
	["Guten Tag, eine Umfrage: Mögen Sie Rinde?", "Sehr gut. Und wie viel Rinde am Tag?", "Danke. Sie sind jetzt zu zwölf Prozent ein Biber."],
	["Spreche ich mit dem Holzfäller?", "Hier ist der Baum hinter dir.", "Nur ein Scherz! Ich bin eine Birke aus Zone neun. Hihi!"],
	["Hier ist die Zukunft. Du machst das sehr gut.", "Morgen trittst du in eine Pfütze. Mit links.", "Mehr darf ich nicht sagen. Zieh Stiefel an!"]]

var hoerer: Node3D
var spricht := -1.0           # Sekunden seit dem Abheben, -1 = aufgelegt
var wer := -1
var klingel := 0.0
var bis := 0.0                # Host
var ruf_an := 60.0            # Host: dann klingelt es


func _init() -> void:
	_neu("telefon", 2, 4.2, "Wurzel-Telefon", "Lumi: Da klingelt eine Wurzel. Ja, eine Wurzel! Geht da mal jemand ran?", "tel")


func aufbau() -> void:
	fern("WurzelTel")
	saeule(1.25, 2.0)
	hoerer = fern("Hoerer", HAKEN)
	spricht = -1.0


func host(delta: float) -> void:
	bis -= delta
	ruf_an -= delta
	if ruf_an < 0.0:
		ruf_an = randf_range(70.0, 120.0)
		if bis <= 0.0 and not leute(28.0).is_empty():
			melde("klingeln")


func tat(s: int, _i: int) -> void:
	if bis > 0.0 or not bei(s, Vector3.ZERO, 5.0):
		return
	var alle_ := range(LEUTE.size())
	var neu_ := alle_.filter(func(k): return not x("d") & (1 << k))
	var k: int = (neu_ if not neu_.is_empty() else alle_).pick_random()
	bis = SATZ_S * 3 + 3.0
	ruf_an = 90.0
	merke("n", x("n") + 1)
	merke("d", x("d") | (1 << k))
	melde("ab", [k, s])
	var p = main._player(s)
	in_s(SATZ_S * 3 + 1.5, func():
		lohn([p] if is_instance_valid(p) else [], ["kokos", "banane", "honig"][k % 3], 1, "Aus dem Trichter kullert etwas heraus. Mit lieben Grüßen!")
		if x("d") == (1 << LEUTE.size()) - 1 and neu_.size() == 1:
			main.money += fk.preis(20.0)
			main._send_team(0, "Ihr habt mit dem ganzen Wald telefoniert! Die Wurzel sagt: Leitung frei. +%s Geld" % main.fmt(fk.preis(20.0))))


func in_s(sek: float, f: Callable) -> void:
	if headless:
		f.call()
	else:
		get_tree().create_timer(sek).timeout.connect(f)


func bild(delta: float) -> void:
	klingel = maxf(0.0, klingel - delta)
	if klingel > 0.0:
		hoerer.rotation.z = 0.3 * sin(uhr * 45.0) * (1.0 if fposmod(uhr, 1.0) < 0.6 else 0.0)
		hoerer.position = HAKEN + Vector3(0, 0.08 * absf(sin(uhr * 20.0)), 0)
	if spricht < 0.0:
		return
	spricht += delta
	var weg_ := minf(minf(1.0, spricht * 2.5), maxf(0.0, (SATZ_S * 3 + 1.2 - spricht) * 2.5))
	hoerer.position = HAKEN.lerp(Vector3(-0.55, 1.6, -2.3), weg_)
	hoerer.rotation = Vector3(0, weg_ * 1.2, 0.12 * sin(uhr * 13.0) * weg_)
	if spricht > SATZ_S * 3 + 1.3:
		spricht = -1.0
		ton("klack", HAKEN, 0.0)


func fx(was: String, d: Array) -> void:
	match was:
		"klingeln":
			klingel = 5.0
			for i in 3:
				spaeter(i * 1.6, func(): ton("klingel", Vector3(0, 2, 0), 3.0, 0.8))
			sagen("RING! RING!", Vector3(0, 3.6, 0), 4.5)
		"ab":
			klingel = 0.0
			spricht = 0.0
			wer = int(d[0]) % LEUTE.size()
			ton("klack", HAKEN, 0.0, 1.3)
			for i in 3:
				spaeter(0.7 + i * SATZ_S, func():
					sagen(LEUTE[wer][i], VORN + Vector3(0, 2.3, -0.4), SATZ_S - 0.2)
					ton(["schnatter", "blubber", "grunz", "kicher", "quiek", "sz_schnarch", "huhu", "pling", "funkeln", "holzblock", "raschel", "marimba"][wer], VORN, -3.0, 1.2)
					spritz(VORN, Color(1, 0.9, 0.5), 5))
			spaeter(SATZ_S * 3 + 1.4, func(): spritz(VORN + Vector3(0, -0.3, -0.5), Color(0.55, 0.36, 0.2), 14))


func target(p: Vector3) -> Array:
	if drin == null or spricht >= 0.0 or main._flat(p).distance_to(node.position) > 4.6 or not fk.schaut(wo(VORN), 4.6, 0.72):
		return []
	return ["tel"]


func prompt(_t: Array) -> String:
	return "[E] Rangehen" if klingel > 0.0 else "[E] Den Hörer abheben"


func use(_t: Array) -> void:
	will()


func probe() -> Array:
	var f := []
	for i in LEUTE.size():
		bis = 0.0
		tat(1, 0)
		tat(1, 0)
		fx("ab", [i, 1])
		bild(0.5)
	fx("klingeln", [])
	bild(0.1)
	if x("n") != LEUTE.size() or x("d") != (1 << LEUTE.size()) - 1:
		f.append("telefon: %d Gespräche, Bits %d" % [x("n"), x("d")])
	bis = 0.0
	return f


func bilder() -> Array:
	return [["telefon", Vector3(1.6, 0, -6.2), Vector3(0, 0.6, 0), 0.45, func():
		fx("ab", [4, 1])
		await get_tree().create_timer(1.8).timeout, 0.1]]
