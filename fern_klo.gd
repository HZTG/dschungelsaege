extends "res://spaetort.gd"
## Runde 219, Zone 19: das einzige Klo im Leuchtpilz-Wald ist besetzt. Seit gestern. Vier Pilze stehen mit gekreuzten Beinen Schlange.
## Viermal klopfen, dann geht die Tür auf, und jedes Mal kommt jemand anders heraus. Und geht gleich noch mal hinein.

const PLATZ := AABB(Vector3(-4.6, 0, -2.6), Vector3(6.6, 3.6, 4.6))
const DRIN := ["BESETZT!", "Ich habe gerade erst angefangen! Vor Dienstag wird das nichts.", "Habt ihr da draußen noch Papier? … Frage für einen Freund.", "Ich singe jetzt ein Lied! Nummer eins von zwölf!"]
const DRAN := ["Bitte! Ich stehe hier seit GESTERN!", "Ich zähle jetzt nur noch in Tropfen.", "Nicht das Wort WASSERFALL sagen! Mist.", "Ich glaube, ich bin gleich ein Gießpilz."]
const KOMMT := [["baer", "br_tief", 0.95, "Ah, sechs Seiten Sport gelesen. Was gibt es denn hier zu gucken?", "Halt. Die Rätselseite! Bin gleich wieder da."],
	["frosch", "br_mann", 1.0, "Macht Platz für den König! Ich war auf dem Thron.", "Der König hat seine Krone gewaschen. Er muss … noch mal nachsehen."],
	["schwein", "br_frau", 1.1, "Entschuldigung. Ich habe drinnen renoviert. Neue Tapete!", "Ach je, die Farbe ist noch feucht. Ich setze mich noch mal rein."],
	["eule", "br_verschlafen", 1.0, "Uhuu. Ist schon Morgen? Ich habe da drin geschlafen. Drei Wochen.", "Licht aus, bitte. Ich habe noch ein Kapitel Schlaf."]]
const HAUS := Vector3(0.75, 0, 0.7)

var tuer: MeshInstance3D
var reihe: Array = []
var gast: Dictionary = {}


func _init() -> void:
	_spaet("klo", 19, 4.4, "Schlange vor dem Pilz-Klo", "Lumi: Da vorne steht eine lange Schlange. Keine echte. Und alle tanzen so komisch auf der Stelle.")
	bote_ = ["d_pilz_1", "br_hell", 1.2, "Aus dem Weg! Ist hier irgendwo noch ein Klo? Unseres ist seit GESTERN besetzt!"]
	schritte = 5
	pause = 3.6
	ende_s = 12.0
	reich = 3.6
	fokus = HAUS + Vector3(0, 1.1, -0.9)
	danke = "Die Pilze legen zusammen. Du bist jetzt der Held der Schlange."


func bauen_() -> void:
	reihe = []
	teil("d_klo", HAUS)
	tuer = teil("d_tuer", HAUS + Vector3(-0.46, 0.05, -0.86))
	for i in 4:
		reihe.append(teil("d_pilz_%d" % i, _reihe(i), null, [1.0, 0.85, 1.1, 0.75][i], -0.9))
	teil("d_rolle", HAUS + Vector3(1.05, 1.0, -0.5), null, 1.0, -0.4)
	tafel("KLO\nbitte nur\neinzeln", Vector3(1.95, 0, -1.6), -0.5, false, 36)
	saeule(0.95, 2.8, HAUS)


func _reihe(i: int) -> Vector3:
	return Vector3(-0.75 - 0.95 * i, 0, -0.55 - 0.22 * i * (1.0 if i < 3 else 0.7))


func regung(_delta: float) -> void:
	for i in 4:
		var p: Node3D = reihe[i]
		var eile := 6.0 + 2.0 * x("s") + i
		p.position = _reihe(i) + Vector3(0, 0.07 * absf(sin(uhr * eile)), 0)
		p.rotation.z = 0.1 * sin(uhr * eile * 0.7 + i)
	if sperre > 0.0 and sperre > pause - 0.8 and gast.is_empty():
		tuer.rotation.z = 0.02 * sin(uhr * 50.0)


func wort(st: int) -> String:
	return ["Anklopfen", "Lauter klopfen", "Noch lauter klopfen", "Trommeln", "Gegen die Tür hämmern"][st]


func _pilz(i: int, text: String, sek := 2.2) -> void:
	sagen(text, _reihe(i) + Vector3(0, 1.75, 0), sek)
	ton("br_hell", _reihe(i), 1.0, 1.1 + 0.1 * i)


func _klopfen(n: int) -> void:
	for k in n:
		spaeter(0.16 * k, func(): ton("klopf", fokus, 4.0, 0.9))


func schritt(st: int, _n: int, _s: int, _i: int) -> void:
	_klopfen(1 + st)
	spaeter(0.9, func():
		sagen(DRIN[st - 1], HAUS + Vector3(0, 2.2, -1.0), 2.2)
		ton("br_tief", HAUS, 1.0, 0.8))
	spaeter(3.0, func(): _pilz(st - 1, DRAN[st - 1], 1.9 if st < 4 else 3.0))


func ende(n: int, _s: int, _i: int) -> void:
	_klopfen(7)
	var k: Array = KOMMT[n % KOMMT.size()]
	spaeter(1.3, func():
		ton("rumpel", HAUS, 0.0, 1.3)
		ton("blubber", HAUS, 4.0, 0.7)
		sagen("Rauuuusch!", HAUS + Vector3(0, 2.2, -1.0), 1.2))
	spaeter(2.6, func():
		ton("tuer", HAUS, 3.0)
		gast = tier(k[0], HAUS + Vector3(0, 0.05, -0.15), 0.0, 1.05, k[1], k[2])
		if n % KOMMT.size() == 1:
			teil("d_krone", Vector3(0, 0.6, 0), gast.k)
		else:
			teil(["d_zeitung", "", "d_besen", "d_rolle"][n % KOMMT.size()], Vector3(0, -0.45, -0.25), gast.ar)
		tuer.create_tween().tween_property(tuer, "rotation:y", 1.9, 0.35).set_trans(Tween.TRANS_BACK)
		wolken(HAUS + Vector3(0, 0.6, -1.0), 4, 0.5, 0.45)
		huepf(gast, HAUS + Vector3(-0.1, 0, -1.75), 0.35, 0.7, func():
			gast.was = "stolz"
			rede(gast, k[3], 3.4)
			jubel_ende(Vector3(0, 2.6, 0))))
	spaeter(7.4, func():
		gast.was = "zeigt"
		rede(gast, k[4], 2.6))
	spaeter(9.6, func():
		gast.was = "steht"
		huepf(gast, HAUS + Vector3(0, 0.05, -0.15), 0.35, 0.6, func():
			tuer.create_tween().tween_property(tuer, "rotation:y", 0.0, 0.15)
			ton("plumps", HAUS, 5.0, 1.2)
			wesen.erase(gast)
			gast.n.queue_free()
			gast = {}
			_pilz(0, "NEIIIIN! … Gut. Dann eben der Busch.", 2.6)))


func plaudern() -> void:
	_pilz(randi() % 4, ["Hinten anstellen! Hinten ist da, wo keiner mehr hüpft.", "Ich war vor ihm da! Schon als kleine Spore!", "Wer sitzt da eigentlich drin?", "Denk an etwas Trockenes. Wüste. Zwieback. Tante Hilde."][randi() % 4], 3.2)
