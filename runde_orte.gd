extends RefCounted
## Update 181: was in der wievielten Runde im Wald steht. Alle rechnen das gleich aus (nur aus der Runde).
## Große Dinge: runde_gross.gd, kleine Geschichten: runde_story.gd, Modelle: art/runden.py. Sie stehen auf Plätzen von ecken.gd.

const GLB := "res://models/runden.glb"
const GROSS := ["kaugummi", "rad", "rakete", "theater", "klang", "nuss"]
const KETTEN := ["zapf", "suppe", "loch"]
## Runde 207: Neues gibt es jetzt über die ganze Runde verteilt. Wer noch in einer Runde von davor steckt, behält deren Zonen (ALT)
const GROSS_ZONEN := [5, 11, 17]
const KETTEN_ZONEN := [2, 8, 14, 20]
## Drei Orte, die sich an die Runde davor erinnern (runde_erinnern.gd). Jede Runde in anderen Zonen
const ERINNERN := ["altlager", "museum", "kenner"]
const ERINNERN_ZONEN := [[3, 9, 16], [4, 12, 24], [3, 10, 16]]
const ALT := [[4, 9, 15], [2, 5, 8, 12], [[3, 7, 11], [6, 10, 13], [3, 10, 14]]]
## Update 198: weit hinten steht in jeder neuen Runde auch etwas Neues (ecken_neu4.gd)
const SPAET := ["leuchtturm", "uboot", "drache", "klavier"]
const SPAET_ZONEN := [18, 22]
const NAMEN := {
	"leuchtturm": "Leuchtturm im Wald", "uboot": "U-Boot im Teich", "drache": "Drache Zündel", "klavier": "Das Riesenklavier",
	"altlager": "Euer altes Lager", "museum": "Das Affen-Museum", "kenner": "Der Baum, der euch kennt",
	"kaugummi": "Kaugummi-Gustav", "rad": "Riesenrad", "rakete": "Baum-Rakete", "theater": "Puppentheater", "klang": "Klangtreppe", "nuss": "Der Nussknacker",
	"zapf1": "Zapfs altes Haus", "zapf2": "Der Umzugswagen", "zapf3": "Herr Zapf steckt fest", "zapf4": "Zapfs Traumhaus",
	"suppe1": "Der riesige Löffel", "suppe2": "Die Zwiebel, die weint", "suppe3": "Die sture Rübe", "suppe4": "Bodos Suppe",
	"loch1": "Das Loch im Zaun", "loch2": "Das kichernde Loch", "loch3": "Das Loch unterm Tisch", "loch4": "Das Loch im Rahmen"}
const KETTEN_NAMEN := {"zapf": "Herr Zapf zieht um", "suppe": "Die Suppe vom Bären", "loch": "Das entlaufene Loch"}
## Diese Funde stehen danach für immer als kleines Modell im Regal vom Runden-Chor: Art -> Modell
const ANDENKEN := {"kaugummi": "GummiHaus", "rad": "RadRad", "rakete": "RaketeKoerper", "theater": "TheaterBuehne", "klang": "KlangStamm", "nuss": "NussMann",
	"zapf4": "Zapf", "suppe4": "Baer", "loch4": "Loch"}
const TIPPS := [
	"Tipp: Ab Runde 2 könnt ihr die großen Spaß-Sachen neu bemalen lassen, Stück für Stück von unten nach oben. Jede Runde hat eine eigene Farbe.",
	"Tipp: In jeder neuen Runde nach dem Mega-Baum stehen andere große Dinge im Wald. Und eine neue kleine Geschichte zieht durch vier Zonen.",
	"Tipp: Auch ganz hinten im Wald steht in jeder neuen Runde etwas anderes. Schau in Zone 18 und in Zone 22 nach.",
	"Tipp: Knospe, Goldkäfer, Sternen-Schmiede und Kristall-Orgel haben in jeder neuen Runde noch einmal etwas für euch zu tun, und zwar etwas ganz anderes als beim ersten Mal.",
	"Tipp: Ab Runde 2 melden sich alte Freunde aus Zone 13 bis 25 und brauchen euch noch einmal. Wer es ist und in welcher Zone, steht beim Runden-Chor am Platz.",
	"Tipp: Der Runden-Chor am Platz bekommt in jeder Runde einen neuen Kopf. In seinen Regalen stehen Andenken an alles Große, das ihr gefunden habt.",
	"Tipp: Ab Runde 2 öffnet euer Runden-Level die Hecken. Es fängt in jeder Runde bei 1 an und wächst mit jedem gefällten Baum. Was noch fehlt, steht auf der Zielkarte.",
	"Tipp: In jeder neuen Runde kosten Axt, Rucksack, Sägemühle und Upgrades mehr. Mit euren goldenen Sägeblättern verdient ihr dafür viel mehr Geld.",
]


## [[Art, Zone]] für diese Runde. In Runde 1 leer
static func plan(runde: int, alt := false) -> Array:
	var aus := []
	if runde < 2:
		return aus
	var zonen: Array = ALT if alt else [GROSS_ZONEN, KETTEN_ZONEN, ERINNERN_ZONEN]
	for i in gross(runde).size():
		aus.append([gross(runde)[i], zonen[0][i]])
	for i in 4:
		aus.append(["%s%d" % [kette(runde), i + 1], zonen[1][i]])
	for i in ERINNERN.size():
		aus.append([ERINNERN[(i + runde - 2) % 3], zonen[2][(runde - 2) % 3][i]])
	for i in SPAET_ZONEN.size():  # Runde 2 und 3 je zwei neue, danach tauschen sie die Zonen
		aus.append([SPAET[((runde - 2) * 2 + (i + (runde - 2) / 2) % 2) % SPAET.size()], SPAET_ZONEN[i]])
	return aus


## Was in der laufenden Runde gilt: beim Start aufgeschrieben (prog.runde.orte), so verschiebt ein Update später nichts mehr.
## Steht dort nichts, hat die Runde vor Runde 207 angefangen
static func jetzt(main: Node) -> Array:
	var r = main.prog.get("runde")
	if r is Dictionary and r.has("orte") and int(r.get("nr", 0)) == main.season:
		return r.orte.map(func(e): return [str(e[0]), int(e[1])])
	return plan(main.season, true)


## Gab es das schon in einer Runde davor?
static func schon_da(art: String, runde: int) -> bool:
	return range(2, runde).any(func(r): return plan(r).any(func(p): return p[0] == art))


## In welcher Zone steht das? 0 = gar nicht
static func zone_von(art: String, orte: Array) -> int:
	for p in orte:
		if p[0] == art:
			return p[1]
	return 0


## Runde 2 bis 4 je zwei neue, ab Runde 5 drei in immer neuer Mischung
static func gross(runde: int) -> Array:
	var k := runde - 2
	if k < 3:
		return [GROSS[k * 2], GROSS[k * 2 + 1]]
	return [GROSS[k % 6], GROSS[(k + 2) % 6], GROSS[(k + 5) % 6]]


static func kette(runde: int) -> String:
	return KETTEN[(runde - 2) % KETTEN.size()]


static func ist_kette(art: String) -> bool:
	return art.left(-1) in KETTEN


## Setzt die Dinge der Runde auf Plätze, ohne die seltenen Orte zu verdrängen
static func legen(arten: PackedStringArray, orte: Array, je_zone: int, selten: Array) -> PackedStringArray:
	var aus := arten.duplicate()
	for e in orte:
		var ab: int = (int(e[1]) - 1) * je_zone
		var frei := range(ab, aus.size()).filter(func(i): return not aus[i] in selten and not NAMEN.has(aus[i]))
		if frei[0] >= ab + je_zone:  # beide Plätze sind selten: das Gold zieht um, Chor und Opa nennen ja diese Zone
			aus[frei[0]] = aus[ab]
			frei[0] = ab
		aus[frei[0]] = e[0]
	return aus
