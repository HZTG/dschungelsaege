extends RefCounted
## Runde 207: Jedes Instrument der Band spielt sich anders. ART sagt für jede Nummer aus bandheld.instrumente(), was auf der Notenbahn passiert
## (gerechnet in bandnoten.bahn), und satz() sagt es dem Spieler, wenn er es nimmt.
## spur: wie die Scheiben auf die vier Saiten verteilt sind
##   kontur = hohe Töne rechts    hand = linker und rechter Daumen abwechselnd    spiegel = gleich noch einmal gegenüber
##   mitte = starke Schläge außen, der Rest in der Mitte    grund = wechselt mit dem Akkord    umta = Bass links, Rest rechts    triller = hin und her
##   takt = jeder Takt bleibt auf einer Saite
##   motiv = feste Läufe (m), nach jedem Lauf der nächste
## akk: spielt gleichmäßige Läufe aus den Tönen des Akkords statt der Melodie    anteil: spielt nur so viel vom Lied, die leichten Töne lässt es weg
## nur: am liebsten Anschläge mit diesem Gewicht (2 = auf dem Schlag)    halt: 0 nie, 1 lange Töne, 2 jeder Ton, 3 jeder zweite
## raum: so viele ms ist nach dem Anfang vom Takt Platz für einen langen Ton
## doppel: 0 nie, 1 am Taktanfang, 2 viele (auch auf der leichtesten Stufe ab und zu eine)    aussen: Doppelscheiben 0+3 und 1+2 statt 0+2 und 1+3
## static var statt const: feste Listen sind in Godot 4.4 nicht fadensicher

const SATZ := preload("res://bandsatz.gd")
const WENIG := 0.62         # Feld wenig: so viele Scheiben hat jedes Instrument mindestens und höchstens, gemessen an seiner Bahn ohne Eigenart
const VIEL := 1.35
const NUR_SCHWER := 0.85    # Runde 215: die Klangstäbe auf der dritten Stufe, auf der vierten spielen sie alles. Sonst waren es dort nicht mehr Scheiben als auf der leichtesten
const LANG := 700           # so viel Platz (ms) braucht ein langer Ton
const FREI := 280           # und so viel eine Doppelscheibe auf den schweren Stufen, davor und danach
const ENG := 260            # schneller als so viele ms spielt ein Daumen höchstens zwei Scheiben nacheinander

static var ART := {
	SATZ.FRITZ: {"spur": "kontur", "doppel": 2, "satz": "Die Gitarre schlägt Griffe. Oft kommen zwei Scheiben auf einmal."},
	SATZ.RONNY: {"spur": "grund", "satz": "Der Bass bleibt gern auf einer Saite und springt, wenn sich der Akkord ändert."},
	SATZ.BONGO: {"spur": "kontur", "doppel": 1, "satz": "Bei den Trommeln hat jede Trommel ihre eigene Saite. Tiefe sind links, helle rechts."},
	SATZ.FINE: {"spur": "hand", "satz": "Die Marimba spielst du mit zwei Schlegeln. Links und rechts wechseln sich immer ab."},
	SATZ.TIKI: {"spur": "kontur", "halt": 1, "satz": "Die Flöte folgt der Melodie. Lange Töne hältst du, bis sie zu Ende sind."},
	10: {"spur": "motiv", "m": [[1, 2, 1, 2], [2, 1, 2, 1]], "doppel": 2, "aussen": true, "satz": "Die Pauke wirbelt in der Mitte. Am Anfang vom Takt schlagen beide Hände ganz außen."},
	11: {"spur": "triller", "satz": "Die kleine Flöte trillert. Es geht viermal schnell hin und her, dann zwitschert sie woanders."},
	12: {"spur": "takt", "raum": 800, "halt": 2, "satz": "Beim Singen hältst du die langen Töne. Jeder Takt bleibt auf seiner Saite."},
	13: {"spur": "motiv", "akk": true, "m": [[0, 2, 1, 3], [0, 2, 1, 3], [3, 1, 2, 0]], "satz": "Das Banjo wechselt schnell. Deine Hände sind immer abwechselnd dran."},
	14: {"spur": "spiegel", "satz": "Die Glöckchen haben ein Echo. Jede Scheibe kommt auf der anderen Seite noch einmal."},
	15: {"spur": "umta", "satz": "Die Tuba macht Um-ta-ta. Das Um liegt links, das Ta-ta liegt rechts."},
	16: {"spur": "motiv", "m": [[0, 1, 3], [3, 2, 0]], "raum": 850, "halt": 2, "satz": "Die Säge singt, wenn du sie biegst. Halte die langen Töne, dann gleiten sie ineinander."},
	17: {"spur": "motiv", "m": [[0, 1, 3, 2]], "nur": 2.0, "doppel": 1, "satz": "Du bist der Dirigent! Unten, links, rechts, oben: Bei jeder Saite singt eine andere Tiergruppe. Je besser du bist, desto mehr Tiere machen mit."},
	# Flöten: halten
	103: {"spur": "motiv", "m": [[2, 3, 2, 1, 0, 1]], "raum": 1000, "halt": 2, "satz": "Diese Flöte weht wie Wind. Lange Töne gleiten von Saite zu Saite, hin und wieder zurück."},
	107: {"spur": "hand", "raum": 1400, "halt": 2, "satz": "Diese Flöte hat einen langen Atem. Halte einen Ton links, dann einen rechts."},
	113: {"spur": "motiv", "m": [[0, 2, 3, 1]], "raum": 700, "halt": 3, "satz": "Diese Flöte wechselt ab: außen ein langer Ton, innen ein kurzer."},
	120: {"spur": "motiv", "m": [[0, 0], [2, 2], [1, 1], [3, 3]], "raum": 1000, "halt": 2, "satz": "Diese Flöte schwebt. Jeden langen Ton spielst du zweimal."},
	# Klaviere: beide Hände zugleich
	109: {"spur": "hand", "doppel": 2, "aussen": true, "satz": "Dieses Klavier klingt voll. Auf den starken Schlägen greifen beide Hände zugleich."},
	112: {"spur": "motiv", "m": [[1, 2, 0, 3]], "doppel": 2, "satz": "Dieses Klavier läuft links und rechts im Wechsel. Dazwischen greifen beide Hände zugleich."},
	121: {"spur": "motiv", "m": [[2, 3, 1, 0]], "doppel": 2, "aussen": true, "satz": "Dieses Klavier spielt zwei Töne rechts, dann zwei Töne links. Auf den starken Schlägen kommen beide Hände dazu."},
	125: {"spur": "mitte", "doppel": 2, "aussen": true, "satz": "Dieses Klavier spielt große Griffe ganz außen und leise Töne in der Mitte."},
	# Harfen: Läufe über alle Saiten
	102: {"spur": "motiv", "akk": true, "m": [[0, 1, 2, 3]], "satz": "Diese Harfe läuft immer von links nach rechts über alle vier Saiten."},
	106: {"spur": "motiv", "akk": true, "m": [[0, 1, 2, 3], [3, 2, 1, 0]], "satz": "Diese Harfe läuft über alle vier Saiten hin und wieder zurück."},
	108: {"spur": "motiv", "akk": true, "m": [[3, 2, 1, 0]], "satz": "Diese Harfe rieselt immer von rechts nach links herunter."},
	111: {"spur": "motiv", "akk": true, "m": [[0, 1, 2, 3, 2, 1]], "satz": "Diese Harfe schaukelt wie ein Boot, hinüber und herüber."},
	119: {"spur": "motiv", "akk": true, "m": [[0, 1, 3, 2]], "satz": "Diese Harfe macht am Ende von jedem Lauf einen kleinen Hüpfer."},
	124: {"spur": "motiv", "akk": true, "m": [[0, 1, 2, 3], [0, 3, 1, 2], [3, 2, 1, 0], [3, 0, 2, 1]], "satz": "Diese Harfe hat vier Läufe. Jeder ist anders, und sie kommen immer der Reihe nach."},
	# Klangstäbe: nur starke Schläge
	101: {"spur": "motiv", "m": [[0, 2, 0, 2], [1, 3, 1, 3]], "nur": 2.0, "doppel": 1, "satz": "Diese Klangstäbe klingen am liebsten auf den starken Schlägen, im Zickzack."},
	105: {"spur": "takt", "nur": 2.0, "doppel": 1, "satz": "Diese Klangstäbe klingen am liebsten auf den starken Schlägen. Jeder Takt hat seine eigene Saite."},
	114: {"spur": "motiv", "m": [[0, 3, 1, 2]], "nur": 2.0, "doppel": 1, "aussen": true, "satz": "Diese Klangstäbe klingen am liebsten auf den starken Schlägen, erst außen, dann innen."},
	117: {"spur": "motiv", "m": [[0, 0], [3, 3], [1, 1], [2, 2]], "nur": 2.0, "doppel": 1, "satz": "Diese Klangstäbe klingen am liebsten auf den starken Schlägen, immer zweimal auf derselben Saite."},
	118: {"spur": "motiv", "m": [[3, 3, 1, 1], [2, 2, 0, 0]], "nur": 2.0, "doppel": 1, "satz": "Diese Klangstäbe klingen am liebsten auf den starken Schlägen und tropfen immer zu zweit."},
	123: {"spur": "motiv", "m": [[1, 0], [2, 3]], "nur": 2.0, "doppel": 1, "aussen": true, "satz": "Diese Klangstäbe klingen am liebsten auf den starken Schlägen, immer von innen nach außen."},
	# Hörner: wenige lange Töne
	104: {"spur": "grund", "anteil": 0.65, "halt": 2, "satz": "Dieses Horn spielt wenige lange Töne. Es springt, wenn sich der Akkord ändert."},
	110: {"spur": "motiv", "m": [[3, 2, 1, 0]], "anteil": 0.65, "halt": 2, "satz": "Dieses Horn spielt wenige lange Töne. Sie wandern von rechts nach links."},
	115: {"spur": "motiv", "m": [[0, 3]], "anteil": 0.65, "halt": 2, "satz": "Dieses Horn spielt wenige lange Töne, immer ganz außen, links und rechts."},
	116: {"spur": "motiv", "m": [[2, 1]], "anteil": 0.65, "halt": 2, "satz": "Dieses Horn spielt wenige lange Töne, immer in der Mitte, rechts und links."},
	122: {"spur": "kontur", "anteil": 0.65, "halt": 2, "satz": "Dieses Horn spielt wenige lange Töne und folgt damit der Melodie."},
}


static func fuer(wer: int) -> Dictionary:
	return ART.get(wer, {"spur": "kontur", "halt": 1, "doppel": 1, "satz": ""})


static func satz(wer: int) -> String:
	return fuer(wer).satz


## Gleichmäßige Anschläge auf jedem halben Schlag, solange das Lied Akkorde hat. Der Ton kommt mit der Saite (toene)
static func laeufe(lied: Dictionary) -> Array:
	var out := []
	var sch: PackedInt32Array = lied.schlag
	for i in sch.size() / 4:
		for h in 2:
			var t: int = sch[i * 4] + sch[i * 4 + 1] * h / 2
			if t >= 0 and t < int(lied.ende) - 100:
				out.append({"t": t, "n": 60, "d": sch[i * 4 + 1], "auf": false})
	return out


## Aus allen Anschlägen die aussuchen, die zu diesem Instrument passen. norm: so viele hätte es ohne Eigenart.
## duenn: bandnoten._ausduennen (Liste, Schläge, Abstand). Reicht es nicht, wird es enger, sind es zu viele, wird es weiter
static func waehlen(a: Dictionary, roh: Array, sch: PackedInt32Array, gap: int, norm: int, duenn: Callable) -> Array:
	var f := 1.0
	var min_: float = maxf(8.0, norm * float(a.get("wenig", WENIG)))
	var alles: Array = duenn.call(roh, sch, int(gap * f))
	var wahl := alles
	if a.has("nur"):
		wahl = alles.filter(func(e): return e.gewicht >= a.nur)
		var soll := int(min_ if gap >= 400 else maxf(min_, norm * (NUR_SCHWER if gap > 200 else 1.0)))
		return wahl if wahl.size() >= soll else _dazu(wahl, alles, soll)
	if a.has("raum"):
		for raum in [a.raum, a.raum * 0.8, LANG]:
			wahl = _raum(alles, maxi(LANG, int(raum)))
			if wahl.size() >= norm * 0.75:
				break
		return wahl
	while f > 1.0 and wahl.size() < min_:
		f = maxf(1.0, f * 0.88)
		wahl = duenn.call(roh, sch, int(gap * f))
	while f < 6.0 and wahl.size() > maxi(8, int(norm * VIEL)):
		f *= 1.12
		wahl = duenn.call(roh, sch, int(gap * f))
	if a.get("halt", 0) == 2 and _platz(wahl, LANG) < wahl.size() * 0.3:  # schnelles Lied: wenigstens am Taktanfang ein langer Ton
		wahl = _raum(duenn.call(roh, sch, gap), LANG)
	if a.get("doppel", 0) == 2 and gap < 400 and _platz(wahl, FREI) < wahl.size() * 0.4:
		wahl = _raum(wahl, FREI, FREI)
	return wahl


## Runde 215: zu den starken Schlägen kommen leichtere Töne dazu, gleichmäßig verteilt, die auf den halben Schlägen zuerst
static func _dazu(wahl: Array, alles: Array, soll: int) -> Array:
	var drin := {}
	for e in wahl:
		drin[e.t] = true
	for gew in [1.0, 0.0]:
		var rest := alles.filter(func(e): return e.gewicht >= gew and not drin.has(e.t))
		var n := mini(soll - drin.size(), rest.size())
		for i in n:
			drin[rest[i * rest.size() / n].t] = true
	return alles.filter(func(e): return drin.has(e.t))


## Nach wie vielen Scheiben ist so viel Platz (ms)?
static func _platz(l: Array, ms: int) -> int:
	return range(1, l.size()).filter(func(i): return l[i].t - l[i - 1].t >= ms).size()


## Am Taktanfang (spätestens alle 2,4 Sekunden) Platz schaffen: ms danach, davor ms davor
static func _raum(l: Array, ms: int, davor := 0) -> Array:
	var out := []
	var bis := -1
	var start := -9999
	for e in l:
		if e.t < bis:
			continue
		if e.gewicht >= 3.0 or e.gewicht >= 2.0 and e.t - start >= 2400:
			while not out.is_empty() and out[-1].t > start and e.t - out[-1].t < davor:
				out.pop_back()
			start = e.t
			bis = e.t + ms
		out.append(e)
	return out


## kontur: Saiten nach der Tonhöhe (bandnoten._saiten). Gibt die Saiten, wie dieses Instrument sie spielt
static func saiten(a: Dictionary, l: Array, kontur: PackedInt32Array, lied: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	var akk: PackedInt32Array = lied.akk
	var lauf := []
	var nr := 0
	var takt_t := -9999
	for i in l.size():
		var s: int = kontur[i]
		var vor: int = out[i - 1] if i > 0 else -1
		var eins: bool = l[i].gewicht >= 3.0
		match a.spur:
			"hand":
				s = i % 2 * 2 + (1 if kontur[i] >= 2 else 0)
			"spiegel":
				if i % 2 == 1:
					s = 3 - vor
			"takt":
				if i > 0 and not (eins and l[i].t - takt_t > 900):  # kurze Takte (Walzer) teilen sich eine Saite
					s = vor
				else:
					s = (s + 1) % 4 if s == vor else s
					takt_t = l[i].t
			"mitte":
				s = [0, 3][i / 2 % 2] if l[i].gewicht >= 2.0 else (1 if kontur[i] < 2 else 2)
			"triller":
				if i % 4 > 0:
					s = out[i - i % 4] if i % 2 == 0 else [2, 2, 1, 1][out[i - i % 4]]
			"grund", "umta":
				var g := 0
				if not akk.is_empty():
					g = {0: 1, 5: 0, 7: 2, 9: 3, 2: 0, 4: 3}.get(posmod(akk[SATZ.schlag_nr(lied.schlag, l[i].t + 5) * 3] - akk[0], 12), 2)
				if a.spur == "umta":
					s = 1 - g % 2 if eins or i == 0 else (2 if vor == 3 else 3)
				else:
					s = g if eins or i % 4 != 3 else (g + 2) % 4
			"motiv":
				if lauf.is_empty():
					lauf = a.m[nr % a.m.size()].duplicate()
					nr += 1
				s = lauf.pop_front()
		if i > 0 and s == vor and l[i].t - l[i - 1].t < 230:
			s = (s + 2) % 4
		if i > 1 and s / 2 == vor / 2 and vor / 2 == out[i - 2] / 2 and l[i].t - l[i - 1].t < ENG and l[i - 1].t - l[i - 2].t < ENG:
			s = (s + 2) % 4
		out.append(s)
	return out


## Läufe klingen, wie sie aussehen: links der Grundton, nach rechts Terz, Quinte, Oktave
static func toene(l: Array, saiten_: PackedInt32Array, lied: Dictionary) -> void:
	for i in l.size():
		if l[i].get("frei", false) or lied.akk.is_empty():
			continue
		var k: int = SATZ.schlag_nr(lied.schlag, l[i].t + 5) * 3
		l[i].n = 57 + posmod(lied.akk[k] - 57, 12) + [0, lied.akk[k + 1], lied.akk[k + 2], 12][saiten_[i]]


static func partner(a: Dictionary, s: int) -> int:
	return 3 - s if a.get("aussen", false) else (s + 2) % 4


## Kommt hier eine Doppelscheibe? seit: so viele Scheiben ist die letzte her
static func doppelt(a: Dictionary, gewicht: float, stufe: int, seit: int) -> bool:
	match int(a.get("doppel", 0)):
		1:
			return stufe > 0 and gewicht >= (3.0 if stufe < 3 else 2.0) and seit >= 2
		2:
			return gewicht >= (3.0 if stufe == 0 else 2.0) and seit >= [5, 3, 2, 2][stufe]
	return false


## So viel Platz (ms) braucht eine Doppelscheibe davor und danach. Klavier, Gitarre und Pauke greifen auf den schweren Stufen auch im schnellen Lied
static func doppel_frei(a: Dictionary, stufe: int, sonst: int) -> int:
	return FREI if stufe >= 2 and a.get("doppel", 0) == 2 else sonst


## So lange hält man diese Scheibe (ms), 0 = kurz. platz: bis kurz vor die nächste Scheibe
static func halten(a: Dictionary, dauer: int, platz: int, i: int, ab: int) -> int:
	match int(a.get("halt", 0)):
		1:
			return mini(dauer - 80, platz) if dauer >= ab else 0
		2:
			return mini(platz, 2200)
		3:
			return mini(platz, 2200) if i % 2 == 0 else 0
	return 0
