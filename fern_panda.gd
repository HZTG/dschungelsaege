extends "res://spaetort.gd"
## Runde 219, Zone 13: Panda Paul liegt auf der Bambusliege und sucht den Weltmeister im Nichtstun. Wer sich als Letzter bewegt, gewinnt.
## Alle, die beim Start in der Nähe stehen, machen mit. Paul versucht, euch mit dummen Tricks zum Zucken zu bringen. Umschauen ist erlaubt.
## Der Host misst: weiter als ZUCK weg vom Startplatz = raus. Jeder Sieg macht die nächste Runde länger.

const PLATZ := AABB(Vector3(-3.6, 0, -3.3), Vector3(7.4, 3.0, 5.8))
const FERTIG := 3.0           # so lange hat man Zeit, sich hinzustellen
const ZUCK := 0.6
const TRICKS := [["Achtung, hinter dir! … War nichts.", "raschel"], ["BUUUMM! Hihi. Das war nur mein Bauch.", "bumm"], ["Da krabbelt etwas an deinem Bein. Vielleicht.", "kicher"], ["Oh, ein Goldbarren! Schade, schon weg.", "geldregen"],
	["Gleich kommt der Höhepunkt. Warte. Warte. Das war er.", "trillerpfeife"], ["Deine Mutter hat angerufen. Du sollst dein Zimmer aufräumen.", "klingel"], ["Nicht an deine Nase denken. Sie juckt gar nicht.", "summ"]]
const TITEL := ["Noch viel zu fleißig", "Faulpelz in Ausbildung", "Geprüfter Rumsteher", "Doktor der Pause", "Meister vom Nichts", "Großmeister der Couch", "Legende: Man hielt ihn für einen Busch"]

var paul: Dictionary
var anzeige: Label3D
var pokale: Array = []
var los := -1.0               # Host und alle: Start (uhr)
var dauer := 0.0
var dabei := {}               # Host: Spieler -> Startplatz
var trick := 0


func _init() -> void:
	_spaet("panda", 13, 4.2, "Panda Pauls Nichtstun-Meisterschaft", "Lumi: Psst. Da vorne passiert gerade nichts. Und zwar sehr gründlich.")
	bote_ = ["panda", "br_verschlafen", 0.8, "Paul schickt mich. Also … er IST ich. Ich laufe hier nur, damit mal jemand läuft. Komm nichts tun!"]
	schritte = 1
	fokus = Vector3(0, 0.9, -0.3)
	danke = "Paul schiebt dir mit dem Fuß etwas herüber. Aufstehen wäre zu viel verlangt."


func laenge() -> float:
	return 12.0 + 3.0 * mini(x("n"), 6)


func bauen_() -> void:
	pokale = []
	teil("d_liege", Vector3(0, 0, 0.6))
	paul = tier("panda", Vector3(0, 0.42, 0.05), 0.0, 1.15, "br_verschlafen", 0.8)
	paul.neig = Vector3(1.12, 0, 0)
	for i in 4:
		teil("d_matte_%d" % i, Vector3(-2.55 + 1.7 * i, 0, -2.0 - 0.35 * (1.0 if i in [1, 2] else 0.0)), null, 0.9, [0.35, 0.1, -0.1, -0.35][i])
	anzeige = tafel("", Vector3(2.5, 0, 1.3), -0.35, true, 30)
	for i in 6:
		pokale.append(teil("d_pokal", Vector3(-1.4 - 0.42 * (i % 3), 0.0, 1.0 + 0.5 * (i / 3)), null, 0.9))
	saeule(0.9, 1.0, Vector3(0, 0, 0.6))
	_anzeigen()


func _anzeigen() -> void:
	anzeige.text = tr("WELTMEISTER IM\nNICHTSTUN\nRekord: %d Sekunden\n%s") % [int(laenge() - 3.0) if x("n") > 0 else 0, tr(TITEL[mini(x("n"), TITEL.size() - 1)])]
	for i in pokale.size():
		pokale[i].visible = i < x("n")


func wort(_st: int) -> String:
	return "Beim Nichtstun mitmachen"


func darf(_s: int, _i: int) -> bool:
	return los < 0.0


func tat(s: int, i: int) -> void:
	if uhr < frei_ab or not darf(s, i):
		return
	dabei = {}
	los = uhr
	trick = 0
	dauer = laenge()
	melde("los", [dauer])


func host(_delta: float) -> void:
	if los < 0.0:
		return
	var t := uhr - los
	if t < FERTIG:
		return
	if dabei.is_empty() and trick == 0:
		for p in leute(radius + 2.0):
			dabei[p.peer_id] = p.global_position
	for s in dabei.keys():
		var p = main._player(s)
		if p == null or p.global_position.distance_to(dabei[s]) > ZUCK:
			dabei.erase(s)
			melde("raus", [s])
	if t > FERTIG + 3.0 + 4.0 * trick and t < FERTIG + dauer - 1.5:
		trick += 1
		melde("trick", [randi() % TRICKS.size()])
	if dabei.is_empty() or t > FERTIG + dauer:
		los = -1.0
		frei_ab = uhr + 7.0
		if dabei.is_empty():
			melde("verloren")
		else:
			fertig(1, 0, dabei.keys().map(func(s): return main._player(s)))


func extra(was: String, d: Array) -> void:
	match was:
		"los":
			los = uhr
			dauer = float(d[0])
			sperre = FERTIG + dauer + 1.0
			plauder = 99.0
			rede(paul, tr("Hinstellen! Ab gleich tut keiner mehr was, %d Sekunden lang. Drei, zwei, eins …") % int(dauer), FERTIG)
			spaeter(FERTIG, func():
				ton("trillerpfeife", paul.p, 0.0)
				rede(paul, "NICHTS!", 1.6))
		"raus":
			spieler_sagt(int(d[0]), "Mist! Gezuckt!", 1.6)
			ton("hupe", Vector3.ZERO, -4.0, 1.3)
			paul.was = "zeigt"
			spaeter(1.6, func(): rede(paul, tr("%s hat sich bewegt! RAUS! So ein Fleiß ist ja ekelhaft.") % main._pname(int(d[0])), 2.6))
			spaeter(4.0, func(): paul.was = "steht")
		"trick":
			var k: Array = TRICKS[int(d[0])]
			rede(paul, k[0], 2.8)
			ton(k[1], paul.p, 2.0)
		"verloren":
			los = -1.0
			sperre = 6.0
			plauder = 12.0
			paul.was = "lacht"
			spaeter(1.8, func(): rede(paul, "Alle raus! Ihr seid mir zu fleißig. Übt zu Hause, am besten im Bett.", 4.0))
			spaeter(6.0, func(): paul.was = "steht")


func ende(n: int, _s: int, _i: int) -> void:
	los = -1.0
	paul.was = "jubel"
	paul.neig = Vector3(0.5, 0, 0)
	rede(paul, tr("%d Sekunden NICHTS! Wahnsinn! Ich bin fast aufgestanden!") % int(12 + 3 * mini(n, 6)), 3.6)
	jubel_ende(Vector3(0, 2.0, 0))
	spaeter(4.0, func():
		rede(paul, tr("Ab heute heißt du: %s.") % tr(TITEL[mini(n + 1, TITEL.size() - 1)]), 3.6)
		_anzeigen()
		if n < pokale.size():
			pop(pokale[n], 0.5))
	spaeter(8.0, func():
		paul.was = "steht"
		paul.neig = Vector3(1.12, 0, 0))


func plaudern() -> void:
	rede(paul, ["Ich trainiere gerade. Sieht man, oder?", "Früher habe ich mal gearbeitet. Ein Mittwoch war das. Schlimm.", "Kannst du mir die Fliege von der Nase nehmen? Nein? Dann wohnt sie jetzt da.", "Ich wollte heute aufstehen. Dann habe ich noch mal darüber geschlafen."][randi() % 4], 4.0)


func probe() -> Array:
	var f := []
	for k in 2:
		frei_ab = 0.0
		tat(1, 0)
		uhr += FERTIG + 0.1
		host(0.1)
		if k == 0:   # einmal zucken, einmal stillhalten
			main.local_player.global_position += Vector3(2, 0, 0)
			host(0.1)
			if los >= 0.0 or x("n") != 0:
				f.append("panda: Zucken zählt nicht")
		else:
			for i in 40:
				uhr += 0.5
				host(0.5)
	if x("n") != 1 or los >= 0.0:
		f.append("panda: nicht gewonnen (%d)" % x("n"))
	return f


func bilder() -> Array:
	return [["panda", Vector3(1.6, 0, -7.2), Vector3(0, 1.1, 0), 0.45, func():
		merke("n", 3)
		_anzeigen()
		extra("trick", [3])
		await get_tree().create_timer(0.8).timeout, 0.12]]
