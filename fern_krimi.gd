extends "res://fern216.gd"
## Update 216, Zone 11: der Kuchen-Krimi. Auf dem Tisch lag ein Kuchen, jetzt liegen da Krümel. Drei Verdächtige sagen je einen Satz, und nur einer
## lügt: der war es. Man hört zu und zeigt auf den Dieb. Der rülpst dann. Jeden Tag ein neuer Fall. Stand: prog.fern.krimi {t: Tag, f: gelöst, n: Fälle}

const PLATZ := AABB(Vector3(-3.6, 0, -2.6), Vector3(7.2, 2.8, 5.2))
const TISCH := Vector3(0, 0, -0.9)
const ORTE := [Vector3(-2.6, 0, 0.9), Vector3(0, 0, 1.7), Vector3(2.6, 0, 0.9)]
const NAMEN := ["Frosch", "Maulwurf", "Tanzbär"]
## Je Dieb zwei Fälle: was Frosch, Maulwurf und Bär sagen. Immer lügt nur der Dieb
const FAELLE := [
	[0, ["Ich war den ganzen Tag im Teich. Darum bin ich so trocken.", "Ich sehe nichts. Aber ich habe es quaken gehört.", "Ich bin auf Diät. Leider wirklich."]],
	[0, ["Ich mag gar keinen Kuchen mit Kirschen. Oh, wusste keiner, dass da Kirschen drin waren?", "Bei mir unten war es ruhig.", "Ich habe getanzt. Alle haben geklatscht."]],
	[1, ["Ich habe eine Fliege gegessen. Eine! Mehr passt nicht hinein.", "Ich war es nicht! Und die Kerzen haben sowieso nicht geschmeckt.", "Meine Pfoten sind sauber. Riech mal!"]],
	[1, ["Unter dem Tisch war vorhin noch kein Loch. Komisch, oder?", "Ich war heute noch gar nicht oben. Die Sonne scheint ja heute so schön.", "Ich habe die Musik gemacht. Hört man doch."]],
	[2, ["Es hat gewackelt, als jemand Großes kam.", "Von unten klang es nach sehr schweren Schritten.", "Ich? Ich habe nur kurz am Kuchen gerochen. Mit dem ganzen Mund."]],
	[2, ["Ich passe in den Kuchen hinein. Aber er nicht in mich.", "Mir hat er nicht einmal ein Stück angeboten!", "Welcher Kuchen? Der mit der Sahne, links oben, zweite Schicht? Nie gesehen."]]]
const UNSCHULD := ["Ich? NIEMALS! Schau in meinen Bauch! Leer!", "Ich bin beleidigt. Aber nur ein bisschen.", "Falsch! Der echte Dieb kichert schon."]
const GESTEHT := ["Na gut! Ich war es! Er hat mich so angeschaut! Mit Sahne! BÖÖÖRPS!", "Ja, ja, ja! Es war ein Notfall! Ein Kuchen-Notfall! BÖÖÖRPS!", "Ertappt. Aber er war sooo lecker. BÖÖÖRPS! Entschuldigung."]

var figur: Array = []
var gehoert := 0              # Bits: wen habe ich schon gefragt (nur ich)
var ge_tag := -1
var pause := 0.0
var rot := [0.0, 0.0, 0.0]


func _init() -> void:
	_neu("krimi", 11, 5.0, "Der Kuchen-Krimi", "Lumi: Ein Tisch, ein leerer Teller und drei, die in die Luft schauen. Hier fehlt ein Kuchen!", "hecken")
	bild_ = "torte"


func fall() -> Array:
	return FAELLE[posmod(hash("krimi%d" % tag()), FAELLE.size())]


func geloest() -> bool:
	return x("f") > 0 and x("t") == tag() + 1


func aufbau() -> void:
	fern("TeeTisch", TISCH, null, 1.0)
	saeule(0.85, 0.8, TISCH)
	figur = []
	for i in 3:
		var g := gelenk(ORTE[i])
		match i:
			0:
				fk.teil(g, "zonen", "UferFrosch", Vector3(0, 0, 0), 0.0, 2.6)
			1:
				fern("Maulwurf", Vector3.ZERO, g, 1.1)
			2:
				fern("TanzBaer", Vector3.ZERO, g, 0.85)
		saeule(0.6, 1.4, ORTE[i])
		figur.append(g)
	fk.schild(drin, "WER HAT MEINEN\nKUCHEN GEGESSEN?", TISCH + Vector3(0, 1.75, 0), 60, Color(1.0, 0.92, 0.7))


func tat(s: int, i: int) -> void:
	if not bei(s, Vector3.ZERO, 7.0) or pause > uhr:
		return
	if i < 3:
		melde("frag", [i])
	elif i < 6 and not geloest():
		if i - 3 == int(fall()[0]):
			merke("t", tag() + 1)
			merke("f", 1)
			merke("n", x("n") + 1)
			pause = uhr + 5.0
			melde("ja", [i - 3, randi() % 3])
			lohn(leute(12.0), ["honig", "karte", "goldpilz"][x("n") % 3], 1, "Für die Wahrheit gibt es ein Stück vom Ersatzkuchen. Und das hier.")
		else:
			pause = uhr + 3.0
			melde("nein", [i - 3, randi() % 3])


func bild(delta: float) -> void:
	for i in 3:
		rot[i] = maxf(0.0, rot[i] - delta)
		var g: Node3D = figur[i]
		var h := ich_hier() - g.position
		if h.length() < 7.0:
			g.rotation.y = lerp_angle(g.rotation.y, atan2(-h.x, -h.z), minf(1.0, delta * 4.0))
		var dieb: bool = int(fall()[0]) == i and not geloest()
		g.scale = Vector3.ONE * (1.0 + 0.03 * sin(uhr * (2.0 + i * 0.4))) * Vector3(1.0 + 0.25 * minf(1.0, rot[i]), 1, 1.0 + 0.25 * minf(1.0, rot[i]))
		g.rotation.z = 0.02 * sin(uhr * 25.0) if dieb and fposmod(uhr, 4.0) < 0.5 else 0.0   # wer genau hinsieht: der Dieb zappelt


func fx(was: String, d: Array) -> void:
	var i := clampi(int(d[0]), 0, 2)
	var o: Vector3 = ORTE[i] + Vector3(0, [1.9, 2.2, 3.1][i], 0)
	match was:
		"frag":
			pop(figur[i], 0.1)
			ton(["quak", "schnatter", "grunz"][i], ORTE[i], 0.0, [0.8, 1.0, 0.7][i])
			sagen(GESTEHT[i] if geloest() and int(fall()[0]) == i else fall()[1][i], o, 4.6)
		"nein":
			pop(figur[i], 0.25)
			ton("ausruf", ORTE[i], 0.0)
			sagen(UNSCHULD[int(d[1]) % 3], o, 3.0)
			spaeter(1.6, func(): ton("kicher", ORTE[int(fall()[0])], 2.0, 1.2))
		"ja":
			rot[i] = 4.5
			ton("fanfare", TISCH, -2.0)
			sagen(GESTEHT[i], o, 5.0)
			spaeter(1.6, func():
				ton("grunz", ORTE[i], 5.0, 0.45)
				spritz(ORTE[i] + Vector3(0, 1.3, -0.6), Color(1.0, 0.92, 0.75), 30)
				main.confetti_at(wo(TISCH + Vector3(0, 2.0, 0))))


func target(p: Vector3) -> Array:
	if drin == null or main._flat(p).distance_to(node.position) > 7.0:
		return []
	if ge_tag != tag():
		ge_tag = tag()
		gehoert = 0
	for i in 3:
		if fk.schaut(wo(ORTE[i] + Vector3(0, 0.9, 0)), 3.4, 0.82):
			return ["krimi", i + 3 if gehoert == 7 and not geloest() else i]
	return []


func prompt(t: Array) -> String:
	return tr("[E] %s fragen") % tr(NAMEN[t[1]]) if t[1] < 3 else tr("[E] %s war es!") % tr(NAMEN[t[1] - 3])


func use(t: Array) -> void:
	if t[1] < 3:
		gehoert |= 1 << int(t[1])
		if gehoert == 7 and not geloest():
			main.notify_local("Alle drei haben geredet. Einer schwindelt. Zeig auf den Dieb!")
	will(int(t[1]))


func probe() -> Array:
	var f := []
	for e in FAELLE:
		if e.size() != 2 or e[1].size() != 3:
			f.append("krimi: Fall unvollständig")
	var dieb := int(fall()[0])
	tat(1, (dieb + 1) % 3 + 3)
	if geloest():
		f.append("krimi: der Falsche war es")
	uhr += 10.0
	tat(1, dieb + 3)
	bild(0.1)
	if not geloest() or x("n") != 1:
		f.append("krimi: nicht gelöst")
	for i in 3:
		fx("frag", [i])
		fx("nein", [i, 0])
		fx("ja", [i, 0])
	pause = 0.0
	return f


func bilder() -> Array:
	return [["krimi", Vector3(0.6, 0, -6.0), Vector3(0, 0, 0), 0.45, func():
		fx("frag", [2])
		await get_tree().create_timer(0.8).timeout, -0.02]]
