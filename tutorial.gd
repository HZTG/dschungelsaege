extends Node
## Update 108 "Tutorial ohne Textwand" (Adrian: "Tutorial muss besser werden und darf keine Textwand sein").
## - Lumi fliegt zum Ziel und sagt EINEN kurzen Satz auf ihrer festen Sprechtafel oben in der Mitte.
## - Nur das aktuelle Ziel bekommt einen leuchtenden Pfeil darüber, dazu eine Leuchtspur am Boden.
## - Der Lehrling (junger Holzfäller, art/tutorial.py) macht die ersten Schritte in der Welt vor: hacken, tragen, verkaufen,
##   zeigt auf Stationen, werkelt an der Werkbank. Nach dem Tutorial steht er am Tipps-Pult.
## - Tipps-Buch auf einem Pult am Lagerfeuer: [E] hebt das Buch vor die Augen, blättern mit A/D, Mausrad oder Knöpfen.
## - Langsamer Start: nach jedem Kapitel eine Pause (frei spielen), dann meldet sich Lumi wieder ([E] bei ihr: sofort weiter).
## Fortschritt lokal in cfg.tut (Index in SCHRITTE). Altes Tutorial (17 Schritte) wird einmal umgerechnet (cfg.tutv = 2),
## wer es fertig hatte, bleibt fertig. [F4] überspringt. Nur lokal (jeder Spieler hat sein eigenes Tutorial).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/tutorial.glb"
const ALT_N := 17                 # so viele Schritte hatte das alte Tutorial
const FERTIG := 999
const PAUSE := 150.0              # Sekunden frei spielen zwischen den Kapiteln
const PULT_PLATZ := AABB(Vector3(-0.75, 0.1, -1.7), Vector3(1.5, 2.1, 2.4))  # Pult + Leseplatz vorne (-Z)
const KAPITEL := ["Erste Schritte", "Lager & Holzhof", "Stärker werden", "Helfer", "Bauen & Ziele", "Camp & Spaß", "Natur & Fotos", "Neues"]
const KURZ := ["Start", "Lager", "Stärker", "Helfer", "Bauen", "Camp", "Natur", "Neu"]
## [Kapitel, Satz (max. 12 Wörter), Ziel, Bedingung, Lehrling]
const SCHRITTE := [
	[0, "Hallo, ich bin Lumi! Hau diesen Baum mit [Linksklick] um.", "baum", "felled", "hacken"],
	[0, "Super! Lauf über die Stämme, dann trägst du sie.", "stamm", "carry", "tragen"],
	[0, "Lauf mit dem Holz in den grünen Kreis am Sägebock!", "muehle", "sold", "verkaufen"],
	[0, "Geld! Am Amboss in der Schmiede schleifst du die Axt mit [E].", "schmiede", "tool", "zeigen"],
	[0, "Klasse! Hack in Ruhe weiter, ich melde mich wieder.", "", "pause", "hacken"],
	[1, "Schau mal in deinen Rucksack: drück [Tab].", "", "inv", "folgen"],
	[1, "Im Holzlager hebst du Stämme auf. Lauf in den blauen Kreis!", "truhe", "store", "zeigen"],
	[1, "Am Karren-Stand wartet deine Schubkarre. Schieb sie mit [E]!", "karre", "karre", "zeigen"],
	[1, "Das ist der Holzhof. Hier kommt alles Holz an.", "holzhof", "nah", "zeigen"],
	[1, "Schau dir den Hebel an: Verkaufen oder Einlagern.", "hebel", "hebel", "zeigen"],
	[1, "Liefer auf vielen Wegen, dann gibt es den Vielfalt-Bonus!", "holzhof", "zeit", "zeigen"],
	[1, "Gut gemacht! Sammel erst mal Geld, bis gleich.", "", "pause", "hacken"],
	[2, "Das ist dein eigener Baum. Drück [E] für Upgrades!", "meinbaum", "upgbaum", "zeigen"],
	[2, "Jedes Upgrade lässt an deinem Baum Kristalle wachsen.", "meinbaum", "zeit", "zeigen"],
	[2, "In der Baumeister-Hütte baust du die Stationen aus.", "erfinder", "nah", "zeigen"],
	[2, "An der Werkbank bastelst du Keile, Sandalen und mehr.", "werkbank", "nah", "werkeln"],
	[2, "Mit [K] setzt du Juwelen in deine Axt.", "", "juwel", "folgen"],
	[2, "Stark! Werd noch etwas reicher, dann kommen die Helfer.", "", "pause", "hacken"],
	[3, "Am Lagerfeuer warten Bewerber an der Bank. [E] stellt einen ein.", "bank", "nah", "zeigen"],
	[3, "Trag ihn zum Sägebock. Wo du ihn absetzt, arbeitet er.", "werkplatz", "nah", "tragen"],
	[3, "Helfer sind ein kleiner Bonus. Bis später!", "", "pause", "hacken"],
	[4, "Mit [B] baust du Fließbänder. Probier es aus!", "", "bauen", "folgen"],
	[4, "Am Talent-Baum beim Ur-Altar lernst du Talente.", "talent", "nah", "zeigen"],
	[4, "Ganz im Norden wartet der Mega-Baum. Das ist euer Ziel!", "mega", "zeit", "folgen"],
	[4, "Alle Tipps stehen im Buch am Lagerfeuer. Viel Spaß!", "buch", "nah", "zeigen"],
]
## Höchstens so lange wartet ein Schritt, dann geht es von allein weiter (Bedingungen ohne Eintrag: nie)
const ZEIT_MAX := {"rennen": 40.0, "schauen": 40.0, "sicht": 40.0, "zeit": 7.0, "karre": 90.0, "hebel": 60.0, "upgbaum": 120.0, "juwel": 25.0, "bauen": 45.0, "inv": 60.0, "nah": 240.0, "tool": 300.0}
const NAH := {"holzhof": 9.0, "meinbaum": 7.0, "buch": 4.0}
const PFEIL_H := {"baum": -1.0, "stamm": 1.6, "hebel": 1.9, "karre": 3.0, "meinbaum": 9.0, "talent": 9.5, "buch": 2.8, "holzhof": 5.5}
## Tipps-Buch: Kapitel -> [Überschrift, Text]
const BUCH := [
	[["Bäume fällen", "[Linksklick] hackt. Der leuchtende Ring am Stamm macht dreifachen Schaden."],
	 ["Holz tragen", "Lauf über die Stämme, dann landen sie in deinem Rucksack."],
	 ["Stämme werfen [Q]", "Drück [Q] und ein Stamm fliegt nach vorn. Halten wirft mehrere. Freunde können sie aufheben."],
	 ["Das Camp wächst", "Am Anfang steht fast nur das Lagerfeuer. An jeder Bautafel lässt du mit [E] ein Gebäude bauen. Hämmer mit [E] mit, dann ist es schneller fertig. In jeder neuen Zone kommen Bauplätze dazu."],
	 ["Was soll ich verbessern?", "Rechts steht immer, was du als Nächstes verbessern kannst. Reicht das Geld, führen dich goldene Pfeile im Camp hin. Die ganze Liste steht auf der Holztafel."],
	 ["Neue Ansichten [V] und [F1]", "[V] wechselt die Ansicht: durch deine Augen oder von hinten. [F1] blendet alle Anzeigen aus und wieder ein."],
	 ["Helfer holen dein Holz", "Lass gefälltes Holz einfach liegen. Nach ein paar Sekunden kommen deine freien Helfer, sammeln es ein und verkaufen es für den halben Preis. Selbst tragen bringt mehr. Nachts schlafen sie."],
	 ["Helfer rufen [Mausrad-Klick]", "Klick mit dem Mausrad auf einen Baum oder einen Wächter. Um den Stamm liegt dann ein rot-weißes Band, und deine freien Helfer hacken mit. Noch ein Klick schickt sie zurück."],
	 ["Fähigkeiten", "In späteren Zonen lernst du sie in der Schmiede und verbesserst sie dort bis Stufe 5. Unten siehst du, welche Taste welche auslöst."],
	 ["Rauchen", "Zigarette, Joint oder Zigarre unten in der Leiste wählen. Der erste Klick zündet an, jeder weitere ist ein Zug. Gedrückt halten macht eine dicke Wolke."],
	 ["Schleichen [Strg]", "Halt [Strg] und schleich dich an einen Affen an. [E] greift in seine Taschen, [E] halten packt ihn am Schwanz. Dann Linksklick halten zum Schleudern und loslassen zum Werfen. Je länger du hältst, desto weiter fliegt er: bis zu 100 Meter!"],
	 ["Eigene Gitarre", "Fritz' zweite Gitarre steht neben der Bühne: kaufen oder mit 3 gut gespielten Liedern freispielen. In der Leiste wählen, Linksklick: Lied aussuchen oder frei spielen. Laufen geht dabei auch."],
	 ["Verkaufen", "Lauf mit dem Holz in einen grünen Kreis: an der Sägemühle, am Holzhof oder an einem Laster. Ist der Rucksack voll, zeigen Pfeile am Boden den Weg."],
	 ["Bessere Axt", "Am Amboss in der Schmiede mit [E]: erst Schleifen, dann Veredeln, dann schmiedest du eine neue Axt. Jeder Schritt macht spürbar mehr Schaden, die neue Axt hackt auch schneller."],
	 ["Holzfäller-Level", "Jeder Baum gibt Erfahrung. Jede neue Zone braucht ein Level: Zone 2 ab Level 2, dann alle 2 Level eine Zone."],
	 ["Äxte als Beute", "Gewöhnlich, Gut, Selten, Episch, Legendär. Aus Bäumen, Bossen, Wächtern, Truhen und alle 5 Level."],
	 ["Axt-Ständer", "Neben der Schmiede. [E]: Axt in die Hand, im Takt verbessern, umschmieden oder zu Splittern zerlegen."],
	 ["Nebeltal", "Nach 5 Wächtern. 5 Stufen in 15 Minuten: Nebelholz fällen, eine von 3 Karten nehmen, am Ende der Nebel-Riese und die Truhe."],
	 ["Wächter und Schild", "Der Wächter öffnet die Zone, kein Geld nötig. Bei Wurzel-Schild erst die leuchtenden Knoten zerschlagen."],
	 ["Preise", "Ab Zone 3 wird alles Geld kleiner: Preise, Holzwerte, Belohnungen. Erspartes ist in der neuen Zone mehr wert."],
	 ["Team-Ziele", "Jede Woche 3 Ziele für alle zusammen, unten auf dem Wettbewerbs-Brett. Jedes gibt allen eine Axt-Truhe."],
	 ["Essen", "Früchte isst du mit [1] bis [5]. Brot von Bäckerin Berta gibt mehr Schaden."],
	 ["Lumi", "Sprich mich mit [E] an, wenn du nicht weiter weißt. [F4] überspringt das Tutorial."]],
	[["Rucksack [Tab]", "Alles steckt in Fächern. Maus drüber zeigt, was es ist. Linksklick benutzt, Rechtsklick verkauft."],
	 ["Holztafel [Z]", "Deine Tafel für unterwegs: Preise, Helfer rufen, Affen-Kurier und Heimweg. Axt und Rucksack verbesserst du nur im Camp."],
	 ["Holzlager", "[E] hebt Stämme auf. Daneben steht das Rohstoff-Regal: [E] räumt Harz, Erze und Juwelen fürs Team ein."],
	 ["Schubkarre", "Am Karren-Stand beim Holzlager. [E] schieben, Stämme hüpfen rein, an der Mühle auskippen. Nicht zu schnell drehen!"],
	 ["Holzhof", "Hinter der Mühle kommt alles Holz an. Die Tafel zeigt, was heute über welchen Weg kam."],
	 ["Der Hebel", "Steht am Tor. VERKAUFEN macht Geld, EINLAGERN füllt das Holzlager."],
	 ["Vielfalt-Bonus", "Jeder weitere Lieferweg in 5 Minuten gibt +5 %, bis +30 %. Rucksack, Karre, Band, Turm, Helfer ..."],
	 ["Wackel-Turm", "Neben der Mühle. Jeder Stamm drauf gibt mehr Geld, aber er kann umkippen."]],
	[["Mein Baum", "Jeder hat einen eigenen Baum im Camp (Kompass: Mein Baum). [E] öffnet das Upgrade-Fenster."],
	 ["Kristalle", "Jedes Upgrade, das du kaufst, lässt an deinem Baum Kristalle wachsen."],
	 ["Baumeister-Hütte", "Drinnen steht ein Modelltisch pro Station. Schau ihn an und drück [E]: Der Baumeister baut die echte Station größer."],
	 ["Werkbank", "Hinschauen zeigt die Karte, [E] baut Keile, Sandalen und Scheuchen. Große Projekte geben dem Team Boni."],
	 ["Juwelen", "[K] hebt deine Axt vor die Augen. Zieh die Runen-Steine in andere Fassungen."],
	 ["Domino-Kraft", "Gibt es an der Schmiede. Jede Stufe reißt mehr Bäume mit um."]],
	[["Bewerber-Bank", "Am Lagerfeuer sitzen bis zu 3 Bewerber. Flink, stark, fleißig oder Träumer. [E] stellt einen ein, er sitzt dann auf deiner Schulter."],
	 ["Absetzen = Arbeit", "Wo du einen Helfer absetzt, arbeitet er: im Wald fällt er Bäume, am Sägebock sägt er, an der Baumschule pflanzt er."],
	 ["Sitze", "Jeder Arbeitsort hat Holzpflöcke. Ein Fähnchen heißt: besetzt. Ist kein Pflock frei, geht dort keiner mehr hin."],
	 ["Helfer-Level", "Helfer lernen bei der Arbeit, bis Level 10. Das Halstuch zeigt es: weiß, grün, blau, gold."],
	 ["Crew", "2 Plätze am Anfang. Jeder Ausbau des Helfer-Markts gibt einen mehr, bis 6. Entlassen: zur Bank tragen und [E]."],
	 ["Nur ein Bonus", "Helfer bringen etwas extra. Das meiste Holz machst du selbst. Nachts schlafen sie am Feuer."]],
	[["Bauen [B]", "Du hast den Hammer. Zeig auf eine Plattform oder Wand und bau weiter. Bau dir ein Zelt!"],
	 ["Fließbänder", "Im Bau-Modus: Anfang klicken, Ende klicken. Ein Trichter vorne schluckt Rucksack und Schubkarre."],
	 ["Talente", "Der Talent-Baum steht beim Ur-Altar. Hinschauen zeigt die Karte, [E] lernt."],
	 ["Neuer Look", "Gemalte Pixel auf allem, warme Sonne und leichter Dunst. Ruckelt es: Grafik in den Einstellungen eine Stufe runter."],
	 ["Karte [M]", "25 Zonen. Die braunen Trampelpfade führen vom Camp nach außen. Reinzoomen zeigt jedes Gebäude."],
	 ["Mega-Baum", "Ganz im Norden hinter Zone 25 (Kompass: Mega). Danach bringt euch ein Floß zu neuen Inseln."]],
	[["Sprungpilze", "Bunte Pilze auf den Wiesen: drauflaufen und hoch fliegen!"],
	 ["Gummi-Enten", "Zehn sind versteckt. Hör aufs Quaken!"],
	 ["Band", "Spielt Fritz' Band, leuchtet vorne ein Platz: [E] und mit [Linksklick] mitspielen."],
	 ["Kleiderschrank", "Im Wohnviertel an der Weststraße. Hut, Handschuhe, Tattoo, Gangart und Bart."],
	 ["Briefkasten", "Im gelben Briefkasten liegt jeden Tag Post."],
	 ["Glücks-Halle", "Schau einen Knopf an und stell den Einsatz ein. Dann schau den Hebel an und zieh ihn mit [E]."],
	 ["Badehaus und Wetter", "Ab Zone 2 und 3. Duschen macht flink, die Wetterstation zeigt Regen und Ereignisse vorher."],
	 ["Papier und Zeitung", "Ab Zone 5 und 6. Holz wird Papier, Papier wird Karten mit roten Kreuzen und eure eigene Zeitung."],
	 ["Harz und Leuchtturm", "Ab Zone 7 und 9. Harz wird Fackel, Seife, Leim. Nachts zeigt der Leuchtturm den Heimweg."],
	 ["Ruhmeshalle", "Ab Zone 11. Eure Rekorde als Figuren. Wer einen bricht, wird berühmt."],
	 ["Namen ritzen", "[E] an einem Baum ritzt deinen Namen in die Rinde."],
	 ["Stamm messen", "Ab Zone 2. Stamm mit roten Bändern: [E] an einem Ende, rüberlaufen, [E] am anderen. Rekorde an der Mess-Tafel."],
	 ["Musikanten", "In jeder Zone einer, neben einem Trampelpfad. Kurz zuhören füllt das Liederbuch."],
	 ["Wetter-Wette", "Ab Zone 3. Tipp mit einer Frucht aufs Wetter von morgen. Richtig: 3 Früchte zurück."],
	 ["Holzfäller-Duell", "Ab Zone 4. Sägen oder hacken im Takt der Trommel, gegen Hannes oder einen Freund. Kostet nichts."],
	 ["Affen-Flohmarkt", "Ab Zone 6. Jeden Tag neue Sachen. Eine Banane macht es halb so teuer. 12 Stücke fürs Kram-Regal."],
	 ["Wunschbrunnen", "Ab Zone 8. Münze rein, die Walzen drehen. Der erste Wurf am Tag ist frei, höchstens 5."]],
	[["Bonsai", "Auf der Bonsai-Bank im Camp steht eine Schale für dich. Einmal am Tag gießen, dann wächst er. Biegen und Schneiden geht immer."],
	 ["Blätter-Album", "Beim Fällen segelt manchmal ein Blatt herunter. Das grüne Buch an der Bonsai-Bank sammelt sie."],
	 ["Morgenrot-Bäume", "Bei Sonnenaufgang glühen ganz wenige Bäume rot. Fäll sie schnell, sie geben Morgenrot-Holz."],
	 ["Fotomodus [P]", "[1] wechselt zu freier Kamera und Selfie, [Q] und [E] ändern die Pose, [R] den Look. Alle Bilder kleben im roten Buch."],
	 ["Leute in den Zonen", "In jeder Zone wartet jemand am Trampelpfad mit einer kleinen Geschichte."]],
	[["Camp-Leben", "Gepflasterte Straßen führen zum Lagerfeuer. Die großen Tafeln an den Straßen zeigen die 10 nächsten Orte."],
	 ["Drei Welten", "Im Hauptmenü unter Welten liegen drei Spielstände. Weiterspielen öffnet immer die letzte Welt."],
	 ["Goldener Umriss", "Was golden leuchtet, benutzt [E]. So siehst du vorher, was passiert."],
	 ["Fenster-Looks", "Einstellungen, Reiter Grafik: Bambus ab Zone 3, später Stein, Dschungel-Tempel und Gold."],
	 ["Englisch", "In den Einstellungen stellst du die Sprache um. Jeder Mitspieler hat seine eigene."],
	 ["Wunder wecken", "Ab Zone 14 schläft in jeder Zone ein Wunder. Fäll dort Bäume, dann weck es mit [E]. Jedes hilft euch für immer."],
	 ["Schönere Häuser", "Papiermühle, Ruhmeshalle, Badehaus und Harz-Küche sind frisch gebaut. In der Ruhmeshalle stehen eure Rekorde."],
	 ["Satteres Hacken", "Die Kerbe wächst da, wo du stehst. Knackt der Baum und neigt sich, fällt er gleich."],
	 ["Neue Wälder", "Jede Zone hat eigene Bäume, eigenes Licht und etwas Besonderes zum Entdecken. Schau dich um!"],
	 ["Neue Fenster", "Preise, Knöpfe und Reiter sehen jetzt überall gleich aus. Bücher haben vorne ein Verzeichnis zum Anklicken."],
	 ["Anzeige", "Alles passt sich deinem Bildschirm an. Zu klein oder zu groß? Einstellungen, Reiter Grafik."]],
]
## Update 151, nur am Handy: vier Schritte vorweg, ein eigener erster Baum-Satz und ein eigenes Kapitel vorne im Buch
const HANDY_SCHRITTE := [
	[0, "Hallo, ich bin Lumi! Zieh links mit dem Daumen, dann läufst du.", "", "laufen", "folgen"],
	[0, "Prima! Zieh ganz weit über den Kreis hinaus, dann rennst du.", "", "rennen", "folgen"],
	[0, "Wisch rechts über den Bildschirm: So schaust du dich um.", "", "schauen", "folgen"],
	[0, "Tipp oben auf [Von oben]. Mit [Normal] schaust du wieder wie vorher.", "", "sicht", "folgen"],
	[0, "Jetzt hau diesen Baum um: Halt rechts den Axt-Knopf gedrückt.", "baum", "felled", "hacken"],
]
const HANDY_BUCH := [["Laufen und rennen", "Zieh links mit dem Daumen, dann läufst du. Zieh weit über den Kreis hinaus, dann rennst du."],
	["Umschauen", "Wisch rechts mit dem Daumen über den Bildschirm."],
	["Axt-Knopf", "Der große Knopf rechts. Halt ihn gedrückt, dann hackst du. Wisch dabei mit demselben Finger, dann zielst du."],
	["Benutzen-Knopf", "Er leuchtet, wenn vor dir etwas ist: reden, kaufen, bauen, aufheben."],
	["Normal und von oben", "Oben rechts wechselst du mit [Von oben] und [Normal] die Ansicht. Von oben hackt deine Axt von allein, sobald du vor einem Baum stehst."],
	["Leiste unten", "Tipp eine Sache an, dann hast du sie in der Hand. Noch mal antippen benutzt sie. Die Bilder darüber sind deine Fähigkeiten."],
	["Tafel", "[Tafel] zeigt Preise, Helfer, Affen-Kurier und den Heimweg."],
	["Mehr", "Unter [Mehr] liegen Rucksack, Bauen, Kamera, Juwelen, Team und alles andere. [Zurück] schließt jedes Fenster."],
	["Mit Freunden am PC", "Handy und PC spielen zusammen. Tipp im Hauptmenü auf Mit Freunden spielen und gib den Code ein. Startest du die Welt, kopiert [Mehr > Code] deinen Code."]]
const PRO_SEITE := 3

# ---- Zustand
var schritte: Array = SCHRITTE
var kapitel: Array = KAPITEL
var kurz: Array = KURZ
var buch: Array = BUCH
var ab_yaw := 0.0          # Handy: Blick, Ort und Ansicht, als der Schritt anfing
var ab_oben := false
var ab_ort := Vector3.ZERO
var migriert := false
var shown := -1
var bau_k := ""            # Baustelle, auf die der Schritt wartet
var bau_satz := ""
var step_t := 0.0
var weiter := false
var ziel := Vector3.INF
var ziel_baum := -1
var ziel_t := 0.0
var spur_t := 0.0
var talk_t := 0.0          # nach dem Tutorial: Sprechtafel so lange
# ---- Welt
var pfeil: MeshInstance3D
const RAND := Color(0.45, 0.28, 0.12)
var tafel: PanelContainer
var tafel_sb: StyleBoxFlat
var tafel_bild: TextureRect
var tafel_text: RichTextLabel
var tafel_fuss: Label
var neu_t := 0.0           # so lange leuchtet der Rand nach einem neuen Satz
var platz_alt := 0.0       # um so viel sind Meldungen und Baum-Leiste gerade nach unten geschoben
var pult: Node3D
var deckel: MeshInstance3D
var platz_t := 0.0
var platziert := 0
# ---- Lehrling
var lehr: Node3D
var lt := {}               # Teile: rumpf, kopf, arml, armr, beinl, beinr, axt, stamm
var l_phase := 0.0
var l_boden_t := 0.0
var l_y := 0.0
var l_baum := -1
var l_baum_t := 0.0
var l_sub := 0
var l_sub_t := 0.0
var l_hieb := false
var l_wink := 0.0
var l_gewunken := false
# ---- Buch
var aktiv := false
var halter: Node3D
var vp_l: SubViewport
var vp_r: SubViewport
var q_l: MeshInstance3D
var q_r: MeshInstance3D
var blatt: Node3D
var b_vorn: MeshInstance3D
var b_hinten: MeshInstance3D
var layer: CanvasLayer
var seiten: Array = []
var kap_seite := {}
var spread := 0
var flip := false


func n() -> int:
	return schritte.size()


func schritt() -> int:
	return int(main.cfg.get("tut", 0))


func fertig() -> bool:
	return schritt() >= n()


## Altes Tutorial (17 Schritte, andere Reihenfolge) -> neuer Schritt
func alt_zu_neu(i: int) -> int:
	if i >= ALT_N:
		return FERTIG
	return [0, 1, 2, 3, 6, 5][i] if i < 6 else 8


func _migrieren() -> void:
	migriert = true
	var cf := ConfigFile.new()
	var v := 0
	if cf.load(main.SETTINGS_PATH) == OK:
		v = int(cf.get_value("einstellungen", "tutv", 0))
	var tutstep := false
	for a in OS.get_cmdline_user_args():
		tutstep = tutstep or a.begins_with("--tutstep=")
	if v < 2 and not tutstep:
		main.cfg.tut = alt_zu_neu(schritt())
	if main.mobile and v < 3 and not tutstep and schritt() > 0:  # Update 151: am Handy kamen vorne Schritte dazu
		main.cfg.tut = FERTIG if schritt() >= SCHRITTE.size() else schritt() + n() - SCHRITTE.size()
	main.cfg["tutv"] = 3 if main.mobile else 2  # wird ab jetzt mit gespeichert


func setze(i: int) -> void:
	main.cfg.tut = i
	shown = -1


func ueberspringen() -> void:
	main.cfg.tut = FERTIG
	main._save_settings()
	main.notify_local("Tutorial übersprungen. Alle Tipps stehen im Tipps-Buch am Lagerfeuer.")


## [E] bei Lumi: nur bei Pausen und Info-Sätzen (sonst würde sie das [E] an Stationen schlucken)
func will_e() -> bool:
	return not fertig() and main.lumi_near() and str(schritte[schritt()][3]) in ["pause", "zeit"]


func lumi_prompt() -> String:
	if fertig():
		return "[E] Mit Lumi reden"
	return "[E] Weiter lernen" if str(schritte[schritt()][3]) == "pause" else "[E] Weiter"


## Lumi angesprochen (Klick oder [E]). true = im Tutorial erledigt
func reden() -> bool:
	if fertig():
		return false
	if str(schritte[schritt()][3]) in ["pause", "zeit"]:
		weiter = true
	else:
		shown = -1  # Satz nochmal zeigen
	return true


## Lumi sagt etwas außerhalb des Tutorials (main.lumi_say)
func sagen(txt: String) -> void:
	if not fertig():
		return
	_sagen(txt, "")
	talk_t = 10.0
	main.play_sfx("coin", null, -10.0, 2.2)


# ================================================================ Aufbau

func bauen() -> void:
	if main.mobile:
		schritte = HANDY_SCHRITTE + SCHRITTE.slice(1)
		kapitel = ["Am Handy"] + KAPITEL
		kurz = ["Handy"] + KURZ
		buch = [HANDY_BUCH] + BUCH
	pfeil = MeshInstance3D.new()
	pfeil.mesh = main.glb_mesh(GLB, "TutPfeil")
	pfeil.scale = Vector3.ONE * 1.5
	pfeil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pfeil.visible = false
	main.add_child(pfeil)
	pult = Node3D.new()
	pult.name = "TippsPult"
	main.add_child(pult)
	var pm := MeshInstance3D.new()
	pm.mesh = main.glb_mesh("res://models/platz.glb", "TbPult")  # Update 149: art/platz.py
	pult.add_child(pm)
	var auf := Node3D.new()  # schräges Lesebrett
	auf.position = Vector3(0, 1.12, 0)
	auf.rotation.x = -0.35
	pult.add_child(auf)
	var bm := MeshInstance3D.new()
	bm.mesh = main.glb_mesh(GLB, "TbBuch")
	bm.position.y = 0.026
	auf.add_child(bm)
	deckel = MeshInstance3D.new()
	deckel.mesh = main.glb_mesh(GLB, "TbDeckel")
	deckel.position = main._glb_cache[GLB]["TbDeckel@pos"] + Vector3(0, 0.026, 0)
	auf.add_child(deckel)
	if not headless:
		var licht := OmniLight3D.new()
		licht.light_color = Color(1.0, 0.8, 0.45)
		licht.light_energy = 0.7
		licht.omni_range = 4.0
		licht.position = Vector3(0.58, 1.55, 0.42)
		pult.add_child(licht)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.7, 1.2, 0.55)
	cs.shape = bx
	cs.position = Vector3(0, 0.6, 0)
	body.add_child(cs)
	pult.add_child(body)
	_lehr_bauen()
	_platz()


func _lehr_bauen() -> void:
	lehr = Node3D.new()
	lehr.name = "Lehrling"
	main.add_child(lehr)
	for p in [["rumpf", "LehrRumpf"], ["kopf", "LehrKopf"], ["arml", "LehrArmL"], ["armr", "LehrArmR"], ["beinl", "LehrBeinL"], ["beinr", "LehrBeinR"]]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, p[1])
		mi.position = main._glb_cache[GLB][p[1] + "@pos"]
		lehr.add_child(mi)
		lt[p[0]] = mi
	var ax := MeshInstance3D.new()
	ax.mesh = main.glb_mesh(GLB, "LehrAxt")
	ax.position = Vector3(0, -0.45, -0.01)
	ax.rotation.x = -1.35
	(lt.armr as Node3D).add_child(ax)
	lt["axt"] = ax
	var st := MeshInstance3D.new()
	st.mesh = main.log_mesh
	st.material_override = main.log_mat
	st.rotation.z = PI / 2
	st.scale = Vector3(0.8, 0.75, 0.8)
	st.position = Vector3(0, 1.22, 0.05)
	lehr.add_child(st)
	lt["stamm"] = st
	lehr.position = main.SPAWN + Vector3(2.5, -1, 1)


## Lumis feste Sprechtafel oben in der Mitte unter dem Kompass (bis Update 153 eine Blase, die mit ihr durchs Bild flog)
func _tafel_bauen() -> void:
	tafel = PanelContainer.new()
	tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tafel_sb = StyleBoxFlat.new()
	tafel_sb.bg_color = Color(0.99, 0.95, 0.83, 0.97)
	tafel_sb.border_color = RAND
	tafel_sb.set_border_width_all(4)
	tafel_sb.set_corner_radius_all(18)
	tafel_sb.set_content_margin_all(10)
	tafel_sb.content_margin_right = 18
	tafel_sb.shadow_color = Color(0, 0, 0, 0.35)
	tafel_sb.shadow_size = 6
	tafel.add_theme_stylebox_override("panel", tafel_sb)
	tafel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tafel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tafel.custom_minimum_size.x = 620
	tafel.visible = false
	var quer := HBoxContainer.new()
	quer.add_theme_constant_override("separation", 12)
	tafel.add_child(quer)
	tafel_bild = TextureRect.new()
	var bild: Texture2D = main.icon_tex("fee")
	if bild:  # im Symbol ist Lumi klein mit viel Rand
		var nah := AtlasTexture.new()
		nah.atlas = bild
		nah.region = Rect2(bild.get_image().get_used_rect())
		tafel_bild.texture = nah
	tafel_bild.custom_minimum_size = Vector2(72, 72)
	tafel_bild.pivot_offset = Vector2(36, 36)
	tafel_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tafel_bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tafel_bild.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quer.add_child(tafel_bild)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 0)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quer.add_child(inner)
	tafel_text = RichTextLabel.new()
	tafel_text.bbcode_enabled = true
	tafel_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # _tut_bbcode übersetzt schon
	tafel_text.fit_content = true
	tafel_text.scroll_active = false
	tafel_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # sonst rutschen beim Tippen ganze Wörter in die nächste Zeile
	tafel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tafel_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tafel_text.add_theme_font_size_override("normal_font_size", 25)
	tafel_text.add_theme_font_size_override("bold_font_size", 25)
	tafel_text.add_theme_color_override("default_color", main.INK)
	if main.font_bold:
		tafel_text.add_theme_font_override("normal_font", main.font_bold)
		tafel_text.add_theme_font_override("bold_font", main.font_bold)
	inner.add_child(tafel_text)
	tafel_fuss = Label.new()
	tafel_fuss.add_theme_font_size_override("font_size", 16)
	tafel_fuss.add_theme_color_override("font_color", Color(0.42, 0.29, 0.15))
	tafel_fuss.add_theme_constant_override("outline_size", 0)
	tafel_fuss.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inner.add_child(tafel_fuss)
	main.ui_root.add_child(tafel)


func _sagen(txt: String, fuss: String) -> void:
	if tafel == null:
		return
	tafel_text.text = main._tut_bbcode(txt)
	tafel_text.visible_ratio = 0.0
	tafel_fuss.text = fuss
	tafel_fuss.visible = fuss != ""
	neu_t = 2.5


## Tippt den Satz, lässt den Rand bei einem neuen Satz golden leuchten und schiebt die anderen Anzeigen oben darunter
func _tafel_tick(delta: float) -> void:
	if tafel.visible:
		neu_t = maxf(0.0, neu_t - delta)
		var puls := absf(sin(neu_t * 5.0)) if neu_t > 0.0 else 0.0
		tafel_sb.border_color = RAND.lerp(Color(1.0, 0.74, 0.1), puls)
		tafel_bild.scale = Vector2.ONE * (1.0 + 0.12 * puls)
		if tafel_text.visible_ratio < 1.0:
			tafel_text.visible_characters += maxi(1, int(delta * 40.0))
			if tafel_text.visible_characters >= tafel_text.get_total_character_count():
				tafel_text.visible_ratio = 1.0
	var oben: float = main.compass.offset_bottom + 9.0 if main.compass else 58.0
	tafel.offset_top = oben
	tafel.offset_bottom = oben + tafel.get_combined_minimum_size().y
	var platz := tafel.size.y + 8.0 if tafel.visible else 0.0
	if platz == platz_alt:
		return
	for c in [main.hud2.ring if main.hud2 else null, main.zonen.titel if main.zonen else null, main.waechter.hud if main.waechter else null]:
		if c:
			c.offset_top += platz - platz_alt
			c.offset_bottom += platz - platz_alt
	platz_alt = platz


## Freier Platz am Lagerfeuer, Lesefläche zum Feuer (nichts darf ineinander stecken)
func _platz() -> void:
	if main.lager_platz(pult, PULT_PLATZ):  # Update 132: fester Platz im Lagerplan
		return
	var c: Vector3 = main.FIRE_POS
	c.y = 0
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var lv := lehr.visible
	lehr.visible = false
	var fee_v: bool = main.tut_fee != null and main.tut_fee.visible
	if main.tut_fee:
		main.tut_fee.visible = false
	var best := 1e9
	var wahl := pult.position
	var dw := 0.0
	for abst in [5.0, 6.5, 8.0, 9.5, 11.0, 13.0]:
		for w in 16:
			var ang := w * TAU / 16.0 + 0.2
			var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
			pult.position = p
			var zu: Vector3 = c - p
			pult.rotation.y = atan2(-zu.x, -zu.z)
			var s: float = main.stationen._treffer(pult, alle, PULT_PLATZ).size() * 1000.0 + float(abst)
			if s < best:
				best = s
				wahl = p
				dw = pult.rotation.y
	pult.position = wahl
	pult.rotation.y = dw
	lehr.visible = lv
	if main.tut_fee:
		main.tut_fee.visible = fee_v


## Prüf-Hilfe (--u108check)
func pruef() -> Array:
	var lv := lehr.visible
	lehr.visible = false
	var fv: bool = main.tut_fee != null and main.tut_fee.visible
	if main.tut_fee:
		main.tut_fee.visible = false  # Lumi schwebt frei neben dem Dach
	var out: Array = main.stationen._treffer(pult, main.find_children("*", "MeshInstance3D", true, false), PULT_PLATZ)
	lehr.visible = lv
	if main.tut_fee:
		main.tut_fee.visible = fv
	return out


# ================================================================ Ablauf

func _process(delta: float) -> void:
	if pult == null:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 5.0) or (platziert == 1 and platz_t > 9.0):  # nach Bäumen, Holzhof und Deko
		platziert += 1
		_platz()
	var lp = main.local_player
	if not main.in_game or lp == null:
		_alles_weg()
		return
	if tafel == null:
		_tafel_bauen()
	if not migriert:
		_migrieren()
	if main.tut_fee == null:
		main._tut_build()
	_pult_tick(delta)
	if aktiv:
		_buch_tick()
	if fertig():
		_fertig_tick(delta)
	else:
		_schritt_tick(delta)
	_lehr_tick(delta)
	_tafel_tick(delta)


func _alles_weg() -> void:
	if pfeil:
		pfeil.visible = false
	if tafel:
		tafel.visible = false
	if lehr:
		lehr.visible = false
	if main.tut_crumbs:
		for c in main.tut_crumbs:
			c.visible = false


func _schritt_tick(delta: float) -> void:
	var i := schritt()
	var d: Array = schritte[i]
	var bed: String = d[3]
	bau_k = main.baustellen.fehlt(str(d[2]))
	if bau_k != "":  # Update 149: das Gebäude dafür muss erst gebaut werden
		_bau_tick(delta)
		return
	if shown != i:
		shown = i
		step_t = 0.0
		weiter = false
		ziel_baum = -1
		ziel_t = 0.0
		ab_yaw = main.local_player.yaw
		ab_ort = main.local_player.global_position
		ab_oben = bool(main.cfg.oben)
		_sagen(d[1], "Lumi  %d/%d   ·   [F4] überspringen" % [i + 1, n()])
		main.play_sfx("coin", null, -10.0, 2.2)
	if main.overlay_kind == "" or bed != "pause":
		step_t += delta
	var pause := bed == "pause"
	main.tut_fee.visible = true
	tafel.visible = main.overlay_kind == "" and (not pause or step_t < 8.0)
	ziel_t -= delta
	if ziel_t <= 0.0:
		ziel_t = 0.25
		ziel = Vector3.INF if pause else ziel_pos(str(d[2]))
	_lumi_fliegen(delta, pause)
	_spur(delta)
	if _erfuellt(bed, str(d[2])):
		main.cfg.tut = i + 1
		main._save_settings()
		main.play_sfx("coin", null, -4.0, 1.5)
		if main.tut_fee:
			main.chips(main.tut_fee.global_position, Color(1, 0.95, 0.5), 10)


## Der Schritt braucht ein Gebäude, das noch nicht steht: Lumi zeigt auf die Bautafel und sagt, wie es entsteht
func _bau_tick(delta: float) -> void:
	var satz: String = main.baustellen.tut_satz(bau_k)
	if shown != -2 or satz != bau_satz:
		shown = -2
		bau_satz = satz
		step_t = 0.0
		_sagen(satz, "Lumi  %d/%d   ·   [F4] überspringen" % [schritt() + 1, n()])
		main.play_sfx("coin", null, -10.0, 2.2)
	step_t += delta
	var arm: bool = main.money < main.baustellen.preis(bau_k) and not main.baustellen.offen().has(bau_k)
	main.tut_fee.visible = true
	tafel.visible = main.overlay_kind == ""
	ziel = Vector3.INF if arm else main.baustellen.tafel_ort(bau_k)
	_lumi_fliegen(delta, false)
	_spur(delta)


func _erfuellt(bed: String, zk: String) -> bool:
	if step_t > float(ZEIT_MAX.get(bed, 1e9)):
		return true
	var lp = main.local_player
	var me: int = main._my_id()
	match bed:
		"laufen":
			return main._flat(lp.global_position).distance_to(main._flat(ab_ort)) > 2.5
		"rennen":
			return Input.is_action_pressed("sprint") and step_t > 0.5
		"schauen":  # von oben schaut man ohne Wischen
			return lp.mob or absf(angle_difference(lp.yaw, ab_yaw)) > 0.5
		"sicht":
			return bool(main.cfg.oben) != ab_oben
		"felled":
			return main.tut_flags.get("felled", false)
		"carry":
			return int(main.carry.get(me, 0)) > 0 or main.tut_flags.get("sold", false)
		"sold":
			return main.tut_flags.get("sold", false)
		"tool":
			return main.tool_level >= 1
		"store":
			return main.wood_store > 0
		"inv":
			return main.overlay_kind == "inventar" or main.overlay_kind == "rucksack3d"
		"karre":
			return main.holz2 != null and main.holz2.schiebe_ich()
		"hebel":
			return main.holzhof != null and not main.holzhof.target(lp.global_position).is_empty()
		"upgbaum":
			return main.overlay_kind == "upgbaum"
		"juwel":
			return main.overlay_kind == "juwel"
		"bauen":
			return main.build_mode
		"nah":
			return ziel != Vector3.INF and main._flat(lp.global_position).distance_to(main._flat(ziel)) < float(NAH.get(zk, 7.5))
		"zeit":
			return weiter
		"pause":
			return weiter or step_t > PAUSE
	return true


## Weltposition des Ziels (INF = keins)
func ziel_pos(k: String) -> Vector3:
	var lp = main.local_player
	match k:
		"":
			return Vector3.INF
		"baum":
			if ziel_baum < 0 or main.t_state[ziel_baum] != 0:
				ziel_baum = main._worker_find_tree(lp.global_position)
			return main.tree_pos(ziel_baum) if ziel_baum >= 0 else Vector3.INF
		"stamm":
			var best := Vector3.INF
			var bd := 30.0
			for id in main.drops:
				var dr: Dictionary = main.drops[id]
				if str(dr.type) == "holz" and is_instance_valid(dr.node):
					var dd: float = (dr.node as Node3D).global_position.distance_to(lp.global_position)
					if dd < bd:
						bd = dd
						best = (dr.node as Node3D).global_position
			return best
		"karre":
			return main.holz2.stand_pos() if main.holz2 else Vector3.INF
		"holzhof":
			return main.holzhof.node.global_position if main.holzhof and main.holzhof.node else Vector3.INF
		"hebel":
			return main.holzhof.node.global_transform * main.holzhof.HEBEL if main.holzhof and main.holzhof.node else Vector3.INF
		"meinbaum":
			var mp = main.meinbaum.mein_pos() if main.meinbaum else null
			return mp if mp != null else Vector3.INF
		"werkplatz":
			return main.helfer2.node.global_position if main.helfer2 and main.helfer2.node else main.station_pos.get("huette", Vector3.INF)
		"bank":
			return main.hmarkt.bank_pos() if main.hmarkt else Vector3.INF
		"talent":
			return main.tbaum.node.global_position if main.tbaum and main.tbaum.node else main.station_pos.get("altar", Vector3.INF)
		"mega":
			return main.mega_pos()
		"buch":
			return pult.global_position
		"muehle", "truhe":  # Update 147: der Pfeil zeigt genau auf den Kreis
			for kr in main.kreise.liste:
				if kr.id == k:
					return kr.pos
	return main.station_pos.get(k, Vector3.INF)


func _schwebe_h(k: String) -> float:
	match k:
		"baum":
			return clampf(main.tree_h(ziel_baum) * 0.45, 2.0, 5.0) if ziel_baum >= 0 else 3.0
		"hebel", "stamm", "buch":
			return 1.8
		"meinbaum", "talent":
			return 6.0
	return 4.5


## Lumi fliegt voraus, bleibt im Bild, kreist am Ziel (wie im alten Tutorial)
func _lumi_fliegen(delta: float, pause: bool) -> void:
	var lp = main.local_player
	var p: Vector3 = lp.global_position
	var t := Time.get_ticks_msec() * 0.001
	var want: Vector3
	var zk: String = schritte[schritt()][2]
	if pause:
		want = _ruheplatz(t)
	elif ziel == Vector3.INF or zk == "mega":
		want = p - lp.global_basis.z * 2.2 - lp.global_basis.x * 1.0 + Vector3(0, 2.0, 0)
	else:
		var flat := Vector3(ziel.x - p.x, 0, ziel.z - p.z)
		if flat.length() > 8.0:
			var dir := flat.normalized()
			var cam := get_viewport().get_camera_3d()
			var cf := Vector3(-cam.global_basis.z.x, 0, -cam.global_basis.z.z).normalized() if cam else dir
			var cr := Vector3(cf.z, 0, -cf.x) * -1.0
			if dir.dot(cf) > 0.5:
				want = p + dir * 6.0 + Vector3(0, 2.4, 0)
			else:
				want = p + cf * 4.5 + cr * signf(dir.dot(cr) + 0.001) * 3.0 + Vector3(0, 2.6, 0)
		else:
			want = ziel + Vector3(cos(t * 1.5) * 1.6, _schwebe_h(zk), sin(t * 1.5) * 1.6)
	want.y += sin(t * 3.0) * 0.18
	_fee_hin(want, delta, 3.0)


func _ruheplatz(t: float) -> Vector3:
	return pult.global_transform * Vector3(-1.5 + cos(t * 0.6) * 0.4, 2.4 + sin(t * 2.5) * 0.15, -0.6 + sin(t * 0.6) * 0.5)


func _fee_hin(want: Vector3, delta: float, k: float) -> void:
	var fee: Node3D = main.tut_fee
	var old := fee.global_position
	fee.global_position = want if old.distance_to(want) > 40.0 else old.lerp(want, 1.0 - exp(-k * delta))
	var lp = main.local_player
	var look: Vector3 = ziel if ziel != Vector3.INF and old.distance_to(want) < 1.0 and not fertig() else lp.global_position + Vector3(0, 1.5, 0)
	var lf := Vector3(look.x, fee.global_position.y, look.z)
	if lf.distance_to(fee.global_position) > 0.2:
		fee.look_at(lf, Vector3.UP)
	var flap := sin(Time.get_ticks_msec() * 0.028) * 0.6
	main.tut_wings[0].rotation.y = -0.3 - flap
	main.tut_wings[1].rotation.y = 0.3 + flap


## Pfeil über dem Ziel + Leuchtspur am Boden (Boden-Strahlen nur 10x pro Sekunde)
func _spur(delta: float) -> void:
	var lp = main.local_player
	var zk: String = schritte[schritt()][2]
	var an: bool = ziel != Vector3.INF and zk != "mega" and main.overlay_kind == ""
	pfeil.visible = an
	var t := Time.get_ticks_msec() * 0.001
	if an:
		var h: float = float(PFEIL_H.get(zk, 6.5))
		if zk == "baum":
			h = main.tree_h(ziel_baum) + 1.0 if ziel_baum >= 0 else 5.0
		pfeil.global_position = ziel + Vector3(0, h + 0.3 + absf(sin(t * 3.0)) * 0.5, 0)
		pfeil.rotation.y = t * 1.8
	spur_t -= delta
	var p: Vector3 = lp.global_position
	var flat: Vector3 = Vector3(ziel.x - p.x, 0, ziel.z - p.z) if an else Vector3.ZERO
	var dist: float = flat.length()
	for i in main.tut_crumbs.size():
		var c: MeshInstance3D = main.tut_crumbs[i]
		var k: float = 2.0 + i * 2.5
		c.visible = an and dist > 4.0 and k < dist - 2.0
		if c.visible:
			if spur_t <= 0.0:
				var cp: Vector3 = p + flat.normalized() * k
				cp.y = main._ground_y(cp, p.y - 1.0) + 0.06
				c.global_position = cp
			var pulse := 0.75 + 0.35 * sin(t * 6.0 - i * 0.7)
			c.scale = Vector3(pulse, 1, pulse)
	if spur_t <= 0.0:
		spur_t = 0.1


func _fertig_tick(delta: float) -> void:
	pfeil.visible = false
	for c in main.tut_crumbs:
		c.visible = false
	main.tut_fee.visible = true
	ziel = Vector3.INF
	_fee_hin(_ruheplatz(Time.get_ticks_msec() * 0.001), delta, 2.0)
	talk_t -= delta
	tafel.visible = talk_t > 0.0 and main.overlay_kind == ""


# ================================================================ Lehrling

func _lehr_modus() -> String:
	if fertig():
		return "pult"
	return str(schritte[schritt()][4])


func _lehr_tick(delta: float) -> void:
	lehr.visible = true
	var lp = main.local_player
	var p: Vector3 = lp.global_position
	var modus := _lehr_modus()
	var t := Time.get_ticks_msec() * 0.001
	var stand := Vector3.INF
	var blick := Vector3.INF
	var pose := "steh"
	var fwd := -(lp.global_basis.z as Vector3)
	fwd.y = 0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var rechts := Vector3(-fwd.z, 0, fwd.x)
	var folge := p - fwd * 2.5 - rechts * 1.8
	match modus:
		"hacken":
			l_baum_t -= delta
			var zk: String = schritte[schritt()][2] if not fertig() else ""
			if zk == "baum" and ziel_baum >= 0:
				l_baum = ziel_baum
			elif l_baum < 0 or main.t_state[l_baum] != 0 or (l_baum_t <= 0.0 and main._flat(main.tree_pos(l_baum)).distance_to(main._flat(p)) > 25.0):
				l_baum_t = 2.0
				l_baum = main._worker_find_tree(p + fwd * 6.0)
			if l_baum >= 0:
				var tp: Vector3 = main.tree_pos(l_baum)
				var seite := Vector3(p.x - tp.x, 0, p.z - tp.z).normalized().rotated(Vector3.UP, 1.4)
				stand = tp + seite * (main.tree_r(l_baum) + 0.75)
				blick = tp
				pose = "hack"
		"tragen":
			stand = p + rechts * 2.2 - fwd * 0.8
			pose = "trag"
		"verkaufen":
			var m: Vector3 = main.station_pos.muehle
			var vorn: Vector3 = main._flat(main.st_ort("muehle", Vector3(0, 0, -5.0)))
			if l_sub == 0:
				stand = vorn
				blick = m
				pose = "trag"
				if main._flat(lehr.global_position).distance_to(main._flat(vorn)) < 0.5:
					l_sub = 1
					l_sub_t = 0.0
					_lehr_wurf(m)
			elif l_sub == 1:
				pose = "wurf"
				blick = m
				l_sub_t += delta
				if l_sub_t > 1.0:
					l_sub = 2
			else:
				stand = vorn + main._flat(p - vorn).normalized() * 9.0
				pose = "steh"
				if main._flat(lehr.global_position).distance_to(main._flat(stand)) < 0.6:
					l_sub = 0
		"zeigen":
			if ziel != Vector3.INF:
				var zu: Vector3 = main._flat(p - ziel)
				zu = zu.normalized() if zu.length() > 0.1 else Vector3.BACK
				stand = ziel + zu * 4.5 + Vector3(-zu.z, 0, zu.x) * 2.5
				blick = ziel
				pose = "zeig"
			else:
				stand = folge
		"werkeln":
			var wb: Vector3 = main.station_pos.get("werkbank", p)
			stand = main._flat(main.st_ort("werkbank", Vector3(0, 0, -1.6)))
			blick = wb
			pose = "werk"
		"pult":
			stand = pult.global_transform * Vector3(-1.25, 0, -0.5)
			var ab: float = main._flat(p).distance_to(main._flat(stand))
			blick = p if ab < 7.0 else pult.global_position
			if ab < 7.0 and not l_gewunken:  # winkt einmal, wenn man kommt
				l_gewunken = true
				l_wink = 2.0
			elif ab > 9.0:
				l_gewunken = false
			pose = "wink" if l_wink > 0.0 else "steh"
		_:
			stand = folge
	if modus != "verkaufen":
		l_sub = 0
	l_wink -= delta
	if stand == Vector3.INF:
		stand = folge
	# Laufen
	var flat: Vector3 = main._flat(stand - lehr.global_position)
	var dist: float = flat.length()
	var lauf := 0.0
	if dist > 45.0:
		lehr.global_position = stand if modus == "pult" else p - fwd * 4.0
		l_y = lehr.global_position.y
	elif dist > 0.25:
		var v := 6.0 if dist > 8.0 else 3.2
		lehr.global_position += flat.normalized() * minf(dist, v * delta)
		lauf = clampf(dist, 0.0, 1.0)
		blick = stand if dist > 0.8 else blick
	l_boden_t -= delta
	if l_boden_t <= 0.0:
		l_boden_t = 0.3
		l_y = main._ground_y(lehr.global_position, p.y - 1.0)
	lehr.global_position.y = lerpf(lehr.global_position.y, l_y, minf(1.0, delta * 10.0))
	if blick == Vector3.INF:
		blick = p
	var bd: Vector3 = main._flat(blick - lehr.global_position)
	if bd.length() > 0.1:
		lehr.rotation.y = lerp_angle(lehr.rotation.y, atan2(-bd.x, -bd.z), minf(1.0, delta * 8.0))
	if dist > 0.8 and pose in ["hack", "zeig", "werk", "wink"]:
		pose = "steh"
	_lehr_anim(pose, lauf, t, delta)


func _lehr_anim(pose: String, lauf: float, t: float, delta: float) -> void:
	l_phase += delta * 9.0 * lauf
	var sw := sin(l_phase) * 0.6 * lauf
	var al := -sw * 0.8
	var ar := sw * 0.8
	var al_z := 0.0
	var ar_z := 0.0
	(lt.axt as Node3D).visible = pose == "hack"
	(lt.stamm as Node3D).visible = pose == "trag"
	match pose:
		"hack":
			var c := fmod(t * 1.3, 1.0)
			ar = lerpf(0.3, 2.9, smoothstep(0.0, 0.6, c)) if c < 0.6 else lerpf(2.9, 0.85, clampf((c - 0.6) / 0.1, 0.0, 1.0))
			al = ar * 0.9
			al_z = -0.25
			ar_z = 0.25
			if c > 0.7 and not l_hieb:
				l_hieb = true
				var ap: Vector3 = lehr.global_transform * Vector3(0, 1.0, -0.9)
				if not headless and main.local_player.global_position.distance_to(ap) < 25.0:
					main.chips(ap, Color(0.9, 0.75, 0.5), 5)
					main.play_sfx("chop", ap, -14.0, randf_range(1.1, 1.3))
			elif c < 0.7:
				l_hieb = false
		"trag":
			al = 2.8
			ar = 2.8
			al_z = -0.35
			ar_z = 0.35
		"wurf":
			al = 1.5
			ar = 1.5
		"zeig":
			ar = 1.55 + sin(t * 3.0) * 0.08
			al = 0.15
		"werk":
			ar = 1.0 + absf(sin(t * 8.0)) * 0.6
			al = 0.9
		"wink":
			ar = 2.8
			ar_z = sin(t * 9.0) * 0.4
	var k := minf(1.0, delta * 14.0)
	var arml: Node3D = lt.arml
	var armr: Node3D = lt.armr
	arml.rotation.x = lerp_angle(arml.rotation.x, al, k)
	armr.rotation.x = lerp_angle(armr.rotation.x, ar, k)
	arml.rotation.z = lerp_angle(arml.rotation.z, al_z, k)
	armr.rotation.z = lerp_angle(armr.rotation.z, ar_z, k)
	(lt.beinl as Node3D).rotation.x = sw
	(lt.beinr as Node3D).rotation.x = -sw
	(lt.rumpf as Node3D).position.y = absf(sin(l_phase)) * 0.04 * lauf
	(lt.kopf as Node3D).rotation.x = 0.15 if pose == "werk" else sin(t * 1.7) * 0.05


## Lehrling wirft seinen Stamm in die Mühle (nur Anzeige)
func _lehr_wurf(m: Vector3) -> void:
	if headless:
		return
	var l := MeshInstance3D.new()
	l.mesh = main.log_mesh
	l.material_override = main.log_mat
	main.add_child(l)
	var a: Vector3 = (lt.stamm as Node3D).global_position
	l.global_position = a
	l.rotation = Vector3(0, lehr.rotation.y, PI / 2)
	var z := m + Vector3(0, 1.4, 0)
	var mitte := (a + z) * 0.5 + Vector3(0, 2.0, 0)
	var tw := l.create_tween()
	tw.tween_method(func(x: float):
		l.global_position = a.lerp(mitte, x).lerp(mitte.lerp(z, x), x)
		l.rotation.x += 0.12, 0.0, 1.0, 0.7)
	tw.tween_callback(func():
		l.queue_free()
		main.play_sfx("klack", z, -10.0, 0.9))


# ================================================================ Tipps-Pult und Buch

func _pult_tick(delta: float) -> void:
	var lp = main.local_player
	var nah: bool = main._flat(lp.global_position).distance_to(main._flat(pult.global_position)) < 5.0 or aktiv
	deckel.rotation.z = lerp_angle(deckel.rotation.z, PI * 0.93 if nah else 0.0, minf(1.0, delta * 4.0))
	if _schaut(3.5) and main.stationen:
		main.stationen.fremd = [pult.global_transform * Vector3(-0.9, 1.5, 0), main.icon_tex("st_truhe"),
			"[b]Tipps-Buch[/b]\nAlles zum Nachlesen, nach Kapiteln.\n[color=#2f7a1f][E] lesen[/color]"]


func _schaut(reich: float) -> bool:
	var lp = main.local_player
	if pult == null or lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	var z: Vector3 = pult.global_position + Vector3(0, 1.15, 0)
	if main._flat(lp.global_position).distance_to(main._flat(z)) > reich:
		return false
	return main.interact.blick(z, self) > 0.8


func target(_pos: Vector3) -> Array:
	return ["tippbuch"] if _schaut(3.5) else []


func prompt(_t: Array) -> String:
	return "[E] Tipps-Buch lesen"


func use(_t: Array) -> void:
	oeffnen()


func oeffnen() -> void:
	if main.overlay_kind != "" or main.local_player == null:
		return
	main.open_overlay("tippbuch")
	aktiv = true
	_buch_bauen()
	main.play_sfx("creak", null, -8.0, 1.6)


func _seiten() -> void:
	seiten = [{"inhalt": true}]
	kap_seite = {}
	var kaps: Array = buch
	for k in kaps.size():
		kap_seite[k] = seiten.size()
		var tipps: Array = kaps[k]
		var j := 0
		while j < tipps.size():
			seiten.append({"kap": k, "tipps": tipps.slice(j, j + PRO_SEITE), "erste": j == 0})
			j += PRO_SEITE


func max_spread() -> int:
	return (seiten.size() - 1) / 2


func _buch_bauen() -> void:
	_buch_weg()
	_seiten()
	var p = main.local_player
	p.model.visible = false
	p.view_pivot.visible = false
	halter = Node3D.new()
	p.cam.add_child(halter)
	halter.position = Vector3(0, -0.5, -0.52)
	halter.rotation.x = 0.12
	vp_l = _vp()
	vp_r = _vp()
	for sx in [-1.0, 1.0]:  # Einband
		var cv := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.37, 0.49, 0.012)
		cv.mesh = bm
		var cm := StandardMaterial3D.new()
		cm.albedo_color = Color(0.5, 0.12, 0.1)
		cv.material_override = cm
		cv.position = Vector3(0.185 * sx, 0, -0.012)
		halter.add_child(cv)
	q_l = _quad(vp_l.get_texture(), Vector3(-0.172, 0, 0))
	q_r = _quad(vp_r.get_texture(), Vector3(0.172, 0, 0))
	blatt = Node3D.new()
	blatt.position.z = 0.002
	halter.add_child(blatt)
	b_vorn = _quad(null, Vector3(0.172, 0, 0), blatt)
	b_hinten = _quad(null, Vector3(0.172, 0, 0), blatt)
	b_hinten.rotation.y = PI
	blatt.visible = false
	spread = clampi(spread, 0, max_spread())
	_fuellen()
	if layer == null:
		_leiste_bauen()
	layer.visible = true
	halter.create_tween().tween_property(halter, "position:y", -0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _vp() -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(600, 800)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR  # sonst Striche an den Buchstaben
	add_child(v)
	return v


func _quad(tex: Texture2D, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.34, 0.453)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = null if headless else tex  # ohne Bildschirm gibt es keine Viewport-Bilder
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	q.material_override = m
	q.position = pos
	(parent if parent else halter).add_child(q)
	return q


func _tex(q: MeshInstance3D, tex: Texture2D) -> void:
	q.set_meta("eigen", true)  # Update 129: eigenes Material, nicht mit Zwillingen teilen
	(q.material_override as StandardMaterial3D).albedo_texture = tex


func _fuellen() -> void:
	_seite_bauen(vp_l, spread * 2)
	_seite_bauen(vp_r, spread * 2 + 1)


func _seite_bauen(vp: SubViewport, i: int) -> void:
	for c in vp.get_children():
		c.queue_free()
	var bg := Panel.new()
	bg.size = Vector2(vp.size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.91, 0.76)
	sb.border_color = Color(0.72, 0.58, 0.36)
	sb.set_border_width_all(3)
	bg.add_theme_stylebox_override("panel", sb)
	vp.add_child(bg)
	var falz := ColorRect.new()  # Schatten am Buchrücken
	falz.color = Color(0.35, 0.22, 0.1, 0.16)
	falz.size = Vector2(22, vp.size.y)
	falz.position.x = vp.size.x - 22 if i % 2 == 0 else 0
	bg.add_child(falz)
	var vb := VBoxContainer.new()
	vb.position = Vector2(48, 40)
	vb.size = Vector2(vp.size.x - 96, vp.size.y - 100)
	vb.add_theme_constant_override("separation", 12)
	bg.add_child(vb)
	var nr := Label.new()
	nr.text = "- %d -" % (i + 1) if i < seiten.size() else ""
	nr.add_theme_color_override("font_color", Color(0.5, 0.38, 0.22))
	nr.add_theme_font_size_override("font_size", 20)
	nr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nr.position = Vector2(0, vp.size.y - 52)
	nr.size = Vector2(vp.size.x, 30)
	bg.add_child(nr)
	if i >= seiten.size():
		var luft := _lbl(vb, "", 20, Color.BLACK)
		luft.custom_minimum_size.y = 260
		_lbl(vb, "~ Ende ~", 34, Color(0.55, 0.4, 0.2), true, true)
		_lbl(vb, "Lumi schreibt weiter,\nwenn es Neues gibt.", 22, Color(0.5, 0.38, 0.22), false, true)
		return
	var s: Dictionary = seiten[i]
	if s.has("inhalt"):
		_lbl(vb, "Tipps-Buch", 52, Color(0.45, 0.16, 0.1), true, true)
		_lbl(vb, "aufgeschrieben von Lumi", 22, Color(0.5, 0.38, 0.22), false, true)
		_linie(vb)
		for k in kap_seite:
			var h := HBoxContainer.new()
			vb.add_child(h)
			var a := _lbl(h, "%d.  %s" % [k + 1, kapitel[mini(k, kapitel.size() - 1)]], 28, main.INK, true)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_lbl(h, "Seite %d" % (int(kap_seite[k]) + 1), 22, Color(0.5, 0.38, 0.22)).autowrap_mode = TextServer.AUTOWRAP_OFF  # sonst ein Buchstabe pro Zeile
		_lbl(vb, "", 10, Color.BLACK)
		_lbl(vb, "Blättern: A / D, Mausrad\noder die Knöpfe unten.", 22, Color(0.3, 0.45, 0.25), false, true)
		return
	var k: int = s.kap
	if s.erste:
		_lbl(vb, "%d. %s" % [k + 1, kapitel[mini(k, kapitel.size() - 1)]], 42, Color(0.45, 0.16, 0.1), true)
	else:
		_lbl(vb, kapitel[mini(k, kapitel.size() - 1)], 22, Color(0.55, 0.4, 0.2))
	_linie(vb)
	for tp in s.tipps:
		var kopf: String = tr(str(tp[0]))  # erst übersetzen, dann die Klammern weg
		if main.mobile:
			kopf = kopf.get_slice(" [", 0)  # der Knopf steht im Text darunter
		var kl := _lbl(vb, "", 30, Color(0.2, 0.42, 0.18), true)
		kl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		kl.text = kopf.replace("[", "").replace("]", "")
		var r := RichTextLabel.new()
		r.bbcode_enabled = true
		r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # _tut_bbcode übersetzt schon
		r.fit_content = true
		r.scroll_active = false
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.add_theme_font_size_override("normal_font_size", 25)
		r.add_theme_font_size_override("bold_font_size", 25)
		r.add_theme_color_override("default_color", main.INK)
		if main.font_bold:
			r.add_theme_font_override("bold_font", main.guistil.fett())
		r.text = main._tut_bbcode(str(tp[1]))
		vb.add_child(r)


func _lbl(parent: Node, txt: String, size: int, col: Color, fett := false, mitte := false) -> Label:
	var l := Label.new()
	if mitte:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if fett and main.font_bold:
		l.add_theme_font_override("font", main.guistil.fett())
	parent.add_child(l)
	return l


func _linie(parent: Node) -> void:
	var c := ColorRect.new()
	c.color = Color(0.6, 0.45, 0.25)
	c.custom_minimum_size = Vector2(0, 3)
	parent.add_child(c)


func _leiste_bauen() -> void:
	layer = CanvasLayer.new()
	layer.layer = 20
	main.add_child(layer)
	var box: HBoxContainer = main.guistil.fuss(layer)
	var b0: Button = main._btn(box, "<  Zurück", true, func(): blaettern(-1))
	b0.custom_minimum_size = Vector2(130, 46)
	for k in kurz.size():
		var kk := k
		var b: Button = main._btn(box, kurz[k], true, func(): springe(kk))
		b.custom_minimum_size = Vector2(92, 46)
		b.set_meta("kap", k)
	var b1: Button = main._btn(box, "Weiter  >", true, func(): blaettern(1))
	b1.custom_minimum_size = Vector2(130, 46)
	var b2: Button = main._btn(box, "Schließen  [E]", true, func(): main.open_overlay(""))
	b2.custom_minimum_size = Vector2(100, 46)


func springe(k: int) -> void:
	if kap_seite.has(k):
		blaettern(int(kap_seite[k]) / 2 - spread)


func blaettern(d: int) -> void:
	var neu := clampi(spread + d, 0, max_spread())
	if neu == spread or flip or vp_l == null:
		return
	main.play_sfx("pop", null, -10.0, 1.6 if d > 0 else 1.4)
	var alt_l: Image = vp_l.get_texture().get_image() if not headless else null
	var alt_r: Image = vp_r.get_texture().get_image() if not headless else null
	spread = neu
	_fuellen()
	if alt_l == null or alt_r == null:
		return
	var tl := ImageTexture.create_from_image(alt_l)
	var tr := ImageTexture.create_from_image(alt_r)
	flip = true
	blatt.visible = true
	if d > 0:  # Blatt hebt sich rechts und legt sich links ab
		_tex(q_l, tl)
		_tex(b_vorn, tr)
		_tex(b_hinten, vp_l.get_texture())
		blatt.rotation.y = 0.0
	else:
		_tex(q_r, tr)
		_tex(b_hinten, tl)
		_tex(b_vorn, vp_r.get_texture())
		blatt.rotation.y = -PI
	var tw := blatt.create_tween()
	tw.tween_property(blatt, "rotation:y", -PI if d > 0 else 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		flip = false
		if blatt == null:
			return
		blatt.visible = false
		_tex(q_l, vp_l.get_texture())
		_tex(q_r, vp_r.get_texture()))


func _buch_tick() -> void:
	if main.overlay_kind != "tippbuch":
		_buch_zu()
		return
	if layer:  # aktuelles Kapitel im Knopf markieren
		var k := -1
		var s := spread * 2 + 1
		if s < seiten.size() and seiten[s].has("kap"):
			k = int(seiten[s].kap)
		elif spread * 2 < seiten.size() and seiten[spread * 2].has("kap"):
			k = int(seiten[spread * 2].kap)
		for b in layer.get_child(0).get_child(0).get_children():
			if b.has_meta("kap"):
				(b as Button).visible = kap_seite.has(int(b.get_meta("kap")))
				(b as Button).modulate = Color(1.25, 1.15, 0.7) if int(b.get_meta("kap")) == k else Color.WHITE


func _unhandled_input(event: InputEvent) -> void:
	if not aktiv:
		return
	var d := 0
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_DOWN:
				d = 1
			MOUSE_BUTTON_WHEEL_UP:
				d = -1
			MOUSE_BUTTON_LEFT:
				d = 1 if event.position.x > get_viewport().get_visible_rect().size.x * 0.5 else -1
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_D, KEY_RIGHT]:
			d = 1
		elif event.physical_keycode in [KEY_A, KEY_LEFT]:
			d = -1
	if d != 0:
		blaettern(d)
		get_viewport().set_input_as_handled()


func _buch_weg() -> void:
	if halter:
		halter.queue_free()
	halter = null
	blatt = null
	flip = false
	for v in [vp_l, vp_r]:
		if v:
			v.queue_free()
	vp_l = null
	vp_r = null


func _buch_zu() -> void:
	aktiv = false
	_buch_weg()
	if layer:
		layer.visible = false
	var p = main.local_player
	if p:
		p.model.visible = not p.first_person
		p.view_pivot.visible = p.first_person


# ================================================================ Prüfen

## Selbsttest (main._selftest): gibt Fehler-Liste zurück
func selbsttest() -> Array:
	var f := []
	var bed_ok := ["felled", "carry", "sold", "tool", "store", "inv", "karre", "hebel", "upgbaum", "juwel", "bauen", "nah", "zeit", "pause", "laufen", "rennen", "schauen", "sicht"]
	for i in n():
		var d: Array = schritte[i]
		var woerter := str(d[1]).split(" ", false).size()
		if woerter > 12:
			f.append("satz%d=%d" % [i, woerter])
		if not str(d[3]) in bed_ok:
			f.append("bed%d" % i)
		if not str(d[2]) in ["", "baum", "stamm", "meinbaum"] and ziel_pos(str(d[2])) == Vector3.INF:
			f.append("ziel%d %s" % [i, d[2]])
	if alt_zu_neu(0) != 0 or alt_zu_neu(ALT_N) < n() or alt_zu_neu(ALT_N - 1) >= n() or alt_zu_neu(99) < n():
		f.append("migration")
	var alles := str(buch)
	for w in ["Holzhof", "Hebel", "Vielfalt", "Mein Baum", "Kristalle", "Talent", "Werkbank", "Rucksack", "Bewerber-Bank", "Fließbänder", "Schubkarre", "Baumeister", "Juwelen"]:
		if not w in alles:
			f.append("buch ohne " + w)
	if pult == null or main._flat(pult.global_position).distance_to(main._flat(main.FIRE_POS)) > 15.0:
		f.append("pult")
	if lt.size() != 8:
		f.append("lehrling %d" % lt.size())
	var alt: int = schritt()
	setze(0)
	main.tut_flags["felled"] = true
	if not _erfuellt("felled", "baum") or will_e():
		f.append("schritt0")
	setze(4)
	weiter = true
	step_t = 0.0
	if not _erfuellt("pause", ""):
		f.append("pause")
	weiter = false
	setze(alt)
	main.tut_flags.erase("felled")
	if main.local_player and main.ui_root:
		main.open_overlay("")
		oeffnen()
		if not aktiv or vp_l == null or main.overlay_kind != "tippbuch" or seiten.size() <= buch.size():
			f.append("buch auf")
		blaettern(1)
		if spread != 1:
			f.append("blättern %d" % spread)
		springe(4)
		if spread != int(kap_seite[4]) / 2:
			f.append("kapitel %d" % spread)
		main.open_overlay("")
		_buch_tick()
		if aktiv or halter != null:
			f.append("buch zu")
	return f


## Kontrollbild-Posen (--u108tut)
func posen() -> Array:
	var out := []
	out.append(["tut_lumi_station", func():
		setze(8 + n() - SCHRITTE.size())
		var hn: Node3D = main.holzhof.node
		main._pose(hn.global_transform * Vector3(0.5, 0.5, -8.5), hn.global_position + Vector3(0, 3.5, 0), 0.15)
		await get_tree().create_timer(3.0).timeout])
	out.append(["tut_pfeil", func():
		setze(2 + n() - SCHRITTE.size())
		var m: Vector3 = main.station_pos.muehle
		var p: Vector3 = main.st_ort("muehle", Vector3(4, 0.5, -22.0))
		main._pose(p, m + Vector3(0, 2.0, 0), -0.12)
		await get_tree().create_timer(3.0).timeout])
	out.append(["tut_lehrling", func():
		setze(n() - SCHRITTE.size())
		var bi := -1
		var bd := 1e9
		for i in main.t_pos.size():
			if main.t_state[i] == 0 and main.t_zone[i] == 1:
				var d: float = main.tree_pos(i).distance_to(main._flat(main.SPAWN))
				if d < bd:
					bd = d
					bi = i
		if bi < 0:
			return
		var tp: Vector3 = main.tree_pos(bi)
		var zu: Vector3 = main._flat(main.SPAWN - tp).normalized()
		main._pose(tp + zu * 5.5 + Vector3(0, 0.5, 0), tp + Vector3(0, 1.4, 0), 0.05)
		await get_tree().create_timer(0.3).timeout
		lehr.global_position = tp + zu.rotated(Vector3.UP, 1.4) * (main.tree_r(bi) + 0.75)
		await get_tree().create_timer(2.5).timeout])
	out.append(["tut_buch", func():
		setze(FERTIG)
		main._pose(pult.global_transform * Vector3(0.7, 0.5, -2.8), pult.global_position + Vector3(0, 1.1, 0), -0.1)
		await get_tree().create_timer(3.0).timeout])
	out.append(["tut_buch_offen", func():
		oeffnen()
		await get_tree().create_timer(0.6).timeout
		springe(1)
		await get_tree().create_timer(0.8).timeout])
	return out


## Kontrollbilder der ersten Minuten (--startbild): so wie ein neuer Spieler steht und schaut, Schritt für Schritt
func start_posen() -> void:
	main.get_window().size = Vector2i(1920, 1080)
	main.shot_posen.append(["start_00", func(): await get_tree().create_timer(3.0).timeout])
	for i in n():
		main.shot_posen.append(["start_%02d" % (i + 1), func():
			setze(i)
			await get_tree().create_timer(0.5).timeout
			var z := ziel_pos(str(schritte[i][2]))
			if z != Vector3.INF:
				var weg: Vector3 = main._flat(main.FIRE_POS - z).normalized() * 9.0
				main._pose(main._flat(z) + weg + Vector3(0, 0.5, 0), z + Vector3(0, 1.5, 0), -0.05)
			await get_tree().create_timer(3.0).timeout])
