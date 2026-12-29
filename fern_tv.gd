extends "res://spaetort.gd"
## Runde 219, Zone 23: zwei Eulen sitzen auf dem Sofa und sehen fern. Der Fernseher ist ein hohler Stamm, und darin spielt EINE Maus alle Sender.
## Mit der großen Fernbedienung schaltet man um: Die Maus duckt sich, zieht sich um und moderiert weiter. Nach fünf Sendern bricht sie zusammen.
## Acht Sendungen gibt es, jede Runde beginnt woanders im Programm.

const PLATZ := AABB(Vector3(-2.7, 0, -3.0), Vector3(5.4, 4.8, 6.0))
const BUEHNE := Vector3(0, 0.83, 2.05)
## [Kostüm, Haltung, was sie sagt]
const SENDER := [[0, "haende", "Guten Abend. Heute ist nichts passiert. Morgen auch nicht. Gute Nacht."], [1, "zeigt", "Das Wetter: Oben hell, unten nass, in der Mitte Bäume."], [2, "zeigt", "Man nehme einen Topf. Man gebe ihn wieder zurück. Fertig!"],
	[3, "jubel", "Und er läuft! Und er läuft! Und er … steht. Das ist ja ein Baum."], [4, "heult", "Oh Kunibert! Du liebst eine andere! … Die bin ja auch ich!"], [5, "stolz", "Diese Stadt ist zu klein für uns zwei. Es ist ein Baumstamm."],
	[2, "wut", "Kaufen Sie LUFT! Jetzt mit NOCH mehr nichts drin! Nur heute!"], [0, "schlaf", "Sie sehen jetzt: Farbe beim Trocknen. Teil neun."]]
const EULEN := ["Ist das eine Wiederholung?", "Nimm deinen Flügel aus dem Popcorn!", "Der Film war im Buch besser.", "Schalt um! Da redet einer."]
const SCHLUSS := ["ACHT Rollen! EINE Maus! EIN Stück Käse am Tag! Ich kündige!", "Meine Haare sind Perücken! Meine Tränen sind Zwiebeln! Und ich muss aufs Klo!", "Schnitt! SCHNITT! Wo ist mein Wohnwagen? Ich habe keinen? WARUM NICHT?"]

var maus: Dictionary
var hut: MeshInstance3D
var eulen: Array = []
var dran := -1


func _init() -> void:
	_spaet("tv", 23, 4.2, "Sternen-Fernsehen", "Lumi: Zwei Eulen auf einem Sofa, und davor flimmert ein Baumstamm. Ich glaube, da läuft gerade die Werbung.")
	bote_ = ["spieler", "br_hektisch", 1.4, "Werbepause! Ich habe vier Minuten! Komm fernsehen, sonst schaut nur die Eule zu!"]
	schritte = 5
	pause = 4.0
	ende_s = 11.5
	reich = 3.8
	fokus = Vector3(1.75, 1.2, -1.0)
	danke = "Die Eulen geben dir etwas aus der Sofaritze. Da ist auch noch ein Keks von 1998."


func bauen_() -> void:
	eulen = []
	teil("d_fernseher", Vector3(0, 0, 2.0))
	teil("d_sofa", Vector3(0, 0, -1.3), null, 1.0, PI)
	for i in 2:
		var e := tier(["eule", "eule2"][i], Vector3(-0.72 + 1.3 * i, 0.4, -1.2), PI, [1.1, 1.0][i], ["br_brummig", "br_oma"][i], [1.0, 1.2][i])
		eulen.append(e)
	teil("d_fernbedienung", Vector3(1.6, 1.12, -1.35), null, 1.2, 0.4)
	maus = tier("spieler", BUEHNE, 0.0, 0.85, "br_hektisch", 1.4)
	hut = teil("d_hut_0", Vector3(0, 0.56, 0), maus.k)
	maus.hut = 1.9
	planke(Vector3(3.2, 0.9, 1.2), Vector3(0, 0.45, -1.3))
	planke(Vector3(3.6, 3.0, 1.4), Vector3(0, 1.5, 2.3))
	_sender(_nr(x("s"), x("n")), false)


func _nr(st: int, n: int) -> int:
	return (st + n * 5) % SENDER.size()


func _sender(i: int, laut := true) -> void:
	dran = i
	hut.mesh = MODELL.netz("d_hut_%d" % SENDER[i][0])
	maus.was = SENDER[i][1]
	if laut:
		rede(maus, SENDER[i][2], 3.4)


func wort(_st: int) -> String:
	return "Umschalten"


func regung(_delta: float) -> void:
	for e in eulen:
		if e.was == "steht":
			e.blick = Vector3.INF


func schritt(st: int, n: int, _s: int, _i: int) -> void:
	ton("klack", fokus, 3.0, 1.4)
	ton("schere", BUEHNE, -4.0, 0.7)
	huepf(maus, BUEHNE + Vector3(0, -0.02, 0.1), -1.15, 0.6, func():
		_sender(_nr(st, n))
		main.chips(wo(BUEHNE + Vector3(0, 1.0, -0.4)), Color(0.7, 0.8, 1.0), 12))


func ende(n: int, _s: int, _i: int) -> void:
	ton("klack", fokus, 3.0, 1.4)
	eulen[0].was = "wut"
	rede(eulen[0], "Überall Quatsch! Mach AUS!", 2.0)
	spaeter(2.2, func():
		eulen[0].was = "steht"
		maus.was = "wut"
		rede(maus, SCHLUSS[n % SCHLUSS.size()], 3.8))
	spaeter(6.2, func():
		maus.was = "schlaf"
		maus.neig = Vector3(1.3, 0, 0)
		ton("plumps", BUEHNE, 3.0, 1.2))
	spaeter(7.2, func():
		for e in eulen:
			e.was = "jubel"
		ton("applaus", Vector3.ZERO, 2.0)
		rede(eulen[1], "DAS war mal gut! Endlich etwas Echtes!", 2.6)
		main.confetti_at(wo(Vector3(0, 2.8, 1.4))))
	spaeter(10.6, func():
		for e in eulen:
			e.was = "steht"
		maus.neig = Vector3.ZERO
		_sender(_nr(0, n + 1)))


func plaudern() -> void:
	if randf() < 0.45:
		rede(maus, SENDER[dran][2], 3.4)
	else:
		rede(eulen[randi() % 2], EULEN[randi() % EULEN.size()], 3.0)


func bilder() -> Array:
	return [["tv", Vector3(2.6, 0, -6.4), Vector3(0, 1.4, 0.6), 0.45, gestellt(2, 1.6), 0.2], ["tv_nah", Vector3(1.5, 0, -2.2), Vector3(0, 1.5, 2.0), 0.95, gestellt(0, 1.6), 0.1]]
