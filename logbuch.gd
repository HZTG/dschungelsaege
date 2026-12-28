extends RefCounted
## vv-mitte: das Logbuch im Schiff im Baum (spaet_schiff.gd). Käpt'n Schiefmast hat beim Ausziehen alle Seiten mitgenommen und schickt sie zurück,
## jeden Camp-Tag eine per Flaschenpost. So erfahrt ihr nach und nach, wie ein Schiff in einen Baum kommt. Stand: prog.spaet.log [gelesene Seiten, Tag]

const EINBAND := Color(0.62, 0.16, 0.13)
const VORN := 2          # Seiten vor der ersten Geschichte: Umschlag-Blatt und Vorwort
## [Überschrift, Bild, Text]
const SEITEN := [
	["Tag 1", "w_schiff", "Heute gehen wir auf große Fahrt! Mein Schiff heißt Morsche Marie. Die Mannschaft sind drei Affen und ich. Nur einer von uns kann schwimmen. Ich bin es nicht."],
	["Tag 4", "fund_kompass", "Die Affen haben die Seekarte aufgegessen. Sie sagen, der Norden hat nach Banane geschmeckt. Jetzt steuern wir nach Gefühl."],
	["Tag 9", "tukan", "Ein Tukan ist an Bord gekommen. Er weiß angeblich den Weg. Seit drei Tagen fahren wir im Kreis, aber er ist sehr überzeugt davon."],
	["Tag 12", "wetter_sonne", "Kein Wind. Zum Mittag gab es Bohnensuppe für alle. Danach hatten wir doch Wind. Mehr schreibe ich dazu nicht."],
	["Tag 17", "sz_20", "Land in Sicht! Nein, doch nicht. Es war ein Wal. Er hat gesagt, das passiert ihm oft."],
	["Tag 20", "wetter_wind", "Ein Sturm kommt! Ich habe die Segel festgebunden, die Fässer, die Affen und den Tukan. Nur mich habe ich vergessen."],
	["Tag 21", "wetter_regen", "Es regnet und regnet. Das Wasser steigt immer höher. Unter uns sehe ich Baumkronen. Das ist bestimmt ganz normal."],
	["Tag 23", "affe", "Wir haben den Anker geworfen. Er ist in einem Vogelnest gelandet. Der Vogel will jetzt Miete von mir."],
	["Tag 24", "sz_6", "Heute früh war das Wasser weg. Alles! Wir stehen mitten im Baum. Die Affen klatschen. Sie sagen, so gut hat noch nie einer eingeparkt."],
	["Tag 26", "item_feuerwerk", "Ich wollte mit der Kanone um Hilfe rufen. Leider schlief ein Affe darin. Er ist weich gelandet, hat gewunken und will gleich noch einmal."],
	["Tag 30", "opa", "Ein Mann mit einer großen Axt stand unten. Ich bat ihn, diesen Baum bitte nicht zu fällen. Er lachte und baute uns eine Treppe. Alle nennen ihn Opa."],
	["Letzter Tag", "kram_flaschenpost", "Die Affen ziehen ins Dorf, ich baue mir ein Floß. Die Morsche Marie gehört jetzt euch. Bitte gießt den Baum und lasst die Glocke läuten, dann höre ich euch. Euer Käpt'n Schiefmast"],
]


static func zahl(main: Node) -> int:
	return clampi(int(main.prog.get("spaet", {}).get("log", [0])[0]), 0, SEITEN.size())


## Liegt heute eine neue Flasche da?
static func neu(main: Node) -> bool:
	var l: Array = main.prog.get("spaet", {}).get("log", [0, ""])
	return int(l[0]) < SEITEN.size() and str(l[1]) != main.funktionen.camp_tag()


static func auf(main: Node, seite: int) -> void:
	var n := zahl(main)
	var marken := [["Anfang", 0]]
	if n > 0:
		marken.append(["Neueste", VORN + n - 1])
	main.funktionen.natur.buch.zeigen(EINBAND, VORN + SEITEN.size(), malen.bind(main), marken, seite)


static func malen(s: Control, i: int, main: Node) -> void:
	var b: Node = main.funktionen.natur.buch
	var n := zahl(main)
	if i == 0:
		b.text(s, "LOGBUCH", Rect2(40, 110, 520, 70), 58, EINBAND, true)
		b.text(s, "der Morschen Marie", Rect2(40, 190, 520, 50), 34)
		b.bild(s, main.icon_tex("w_schiff"), Rect2(180, 290, 240, 240), Color.WHITE, 0.0, true)
		b.text(s, "%d von %d Seiten sind da." % [n, SEITEN.size()], Rect2(40, 620, 520, 40), 26)
	elif i == 1:
		b.text(s, "Wer das hier findet", Rect2(40, 90, 520, 50), 38, EINBAND, true)
		b.text(s, "Beim Ausziehen habe ich aus Versehen alle Seiten mitgenommen. Ich schicke sie euch zurück, jeden Tag eine. Mehr passt nicht in die Flasche.", Rect2(60, 190, 480, 330), 31)
		b.text(s, "Käpt'n Schiefmast", Rect2(60, 560, 480, 40), 31, EINBAND, true)
	elif i - VORN < n:
		var e: Array = SEITEN[i - VORN]
		b.text(s, e[0], Rect2(40, 60, 520, 50), 40, EINBAND, true)
		b.bild(s, main.icon_tex(e[1]), Rect2(215, 125, 170, 170), Color.WHITE, 0.06 if i % 2 else -0.06, true)
		b.text(s, e[2], Rect2(50, 320, 500, 400), 31)
	else:
		b.text(s, "?", Rect2(40, 220, 520, 200), 130, Color(0.72, 0.58, 0.36), true)
		b.text(s, "Diese Seite fehlt noch.", Rect2(40, 430, 520, 50), 30, Color(0.38, 0.26, 0.13))
