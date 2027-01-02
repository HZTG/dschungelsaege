extends Node
## Update 108 "Tutorial ohne Textwand" (Adrian: "Tutorial muss besser werden und darf keine Textwand sein").
## - Lumi fliegt zum Ziel und sagt EINEN kurzen Satz auf ihrer festen Sprechtafel oben in der Mitte.
## - Zum aktuellen Ziel laufen Pfeile am Boden, um das Ziel leuchtet ein Ring (kreise.gd, für alles im Spiel gleich).
## - Der Lehrling (junger Holzfäller, art/tutorial.py) macht die ersten Schritte in der Welt vor: hacken, tragen, verkaufen,
##   zeigt auf Stationen, werkelt an der Werkbank. Nach dem Tutorial steht er am Tipps-Pult.
## - Tipps-Buch auf einem Pult am Lagerfeuer: [E] hebt das Buch vor die Augen, blättern mit A/D, Mausrad oder Knöpfen.
## - Update 158: am Anfang sagt Lumi nur das Nötigste (Schritte ohne sechsten Eintrag). Alles andere erklärt sie genau dann,
##   wenn es das erste Mal wichtig wird (sechster Eintrag = Auslöser, siehe _dran). Jeder Hinweis kommt nur einmal (cfg.tutg).
## - Lumi ist frech, vor allem wenn etwas schiefgeht (FRECH).
## Fortschritt lokal in cfg.tut (Index der ersten Schritte, FERTIG = geschafft, 99 = ganz aus für Prüfungen) und cfg.tutg.
## [F4] überspringt. Nur lokal (jeder Spieler hat sein eigenes Tutorial).

var main: Node
var lf: Node                # lehrfilm.gd: Filme, Seil und große Tasten der ersten Schritte
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/tutorial.glb"
const FERTIG := 999
const LehrFilm := preload("res://lehrfilm.gd")
const AUS := 99                   # Prüfungen und Bilder: Lumi schweigt
const HILFE_S := 90.0             # so lange an einem Schritt: dann hilft [F4] weiter
const SACK_GR := 0.52
const ERSTE := 11                 # so viele erste Schritte stehen in SCHRITTE vorn
const LEER_S := 6.0                # so lange darf Holz fehlen (es fällt noch), dann geht es einen Schritt zurück
const RUHE := 150.0               # Sekunden zwischen zwei Hinweisen
const FRECH_PAUSE := 40.0         # in den ersten Schritten, danach dreimal so lange
const SEITE := Vector2(600, 800)  # eine Buchseite (buch.gd)
const HANDY_LINKS := 124.0
const HANDY_LEISTE := 124.0
const PULT_PLATZ := AABB(Vector3(-0.75, 0.1, -1.7), Vector3(1.5, 2.1, 2.4))  # Pult + Leseplatz vorne (-Z)
const ARM_SATZ := "Für die Axt fehlt noch Geld. Fäll Bäume und verkauf das Holz!"
const KAPITEL := ["Erste Schritte", "Lager & Holzhof", "Stärker werden", "Helfer", "Bauen & Ziele", "Camp & Spaß", "Natur & Fotos", "Gut zu wissen"]
const KURZ := ["Start", "Holzlager", "Stärker", "Helfer", "Bauen", "Camp", "Natur", "Wissen"]
## [Kapitel, Satz (max. 12 Wörter), Ziel, Bedingung, Lehrling, Auslöser (nur bei Hinweisen)]
const SCHRITTE := [
	[0, "Na endlich wach! Ich bin Lumi. Beweg die Maus, schau dich um.", "", "schauen", "folgen"],
	[0, "Und jetzt die Beine: Mit W, A, S und D läufst du.", "", "laufen", "folgen"],
	[0, "Jetzt du! Hau den Baum um: [Linksklick]!", "baum", "felled", "hacken"],
	[0, "Geht doch! Lauf über die Stämme, dann trägst du sie.", "stamm", "carry", "tragen"],
	[0, "Rucksack voll? Ab in den grünen Kreis am Sägebock!", "muehle", "sold", "verkaufen"],
	[0, "Schleif die Axt am Amboss mit [E]. Nicht den Finger!", "schmiede", "tool", "zeigen"],
	[0, "Jetzt der Dicke da! Mit der scharfen Axt geht das ruckzuck.", "dick", "dick", "hacken"],
	[0, "Oh oh, da kommt Opa. Steh gerade und lächle!", "", "opa", "folgen"],
	[0, "Bring Holz ins Holzlager. Lauf einfach in den blauen Kreis!", "truhe", "store", "zeigen"],
	[0, "Mach das Holzlager größer. Geh hin und drück [E]!", "lagerhaus", "ausbau", "zeigen"],
	[0, "Den Rest schaffst du allein. Hoffe ich. Ich passe auf!", "", "zeit", "hacken"],
	[1, "Rückenweh? Im Holzlager steht eine Schubkarre. Schieb sie mit [E]!", "karre", "karre", "zeigen", "lager"],
	[1, "Du hast was Neues gefunden! Schau mit [Tab] in den Rucksack.", "", "inv", "folgen", "fund"],
	[1, "Der Holzhof steht! Hier kommt jetzt alles Holz an.", "holzhof", "nah", "zeigen", "holzhof"],
	[1, "Der Hebel hier: Verkaufen oder Einlagern. Such dir was aus.", "hebel", "hebel", "zeigen", "holzhof"],
	[2, "Das ist dein eigener Baum. Nicht fällen! Drück [E] für Upgrades.", "meinbaum", "upgbaum", "zeigen", "geld"],
	[2, "Du hast einen freien Punkt! Drück [O] und verteil ihn.", "", "werte", "folgen", "werte"],
	[3, "An der Bank warten Bewerber. [E] stellt einen ein.", "bank", "nah", "zeigen", "huette"],
	[4, "Mit [B] baust du Fließbänder. Dann läuft das Holz selbst!", "", "bauen", "folgen", "zone2"],
	[4, "Vergesslich? Alle Tipps stehen im Buch am Lagerfeuer.", "buch", "nah", "zeigen", "spaeter"],
]
## Lumi, wenn etwas schiefgeht. Auslöser siehe _frech_tick
const FRECH := {
	"platt": ["Autsch! Der Baum fällt. Du gehst weg. So herum!", "Jetzt bist du ein Pfannkuchen. Steht dir gut!", "Merk dir: Bäume haben immer Vorfahrt."],
	"luft": ["Die Luft ist jetzt tot. Der Baum lebt noch.", "Daneben! Der Baum ist das große Ding aus Holz.", "Toll, du hast eine Mücke erschreckt."],
	"steht": ["Schläfst du? Der Baum ist schon wach.", "Soll ich dir ein Kissen holen?", "Ich zähle bis drei. Eins. Zwei. Zweieinhalb."],
	"falsch": ["Falsche Richtung! Ich leuchte extra. Hallo?", "Schöner Spaziergang. Das Ziel ist hinter dir.", "Soll ich dir einen Kompass malen?"],
	"seil": ["Hiergeblieben! Draußen wird's erst nach dem Üben lustig.", "Opa pfeift. Das heißt: umdrehen.", "Hinter dem Seil ist auch nur Wald. Erst üben!"],
	"taste": ["Das kommt später dran. Eins nach dem anderen!", "Finger weg, das zeig ich dir noch."],
	"voll": ["Dein Rucksack platzt gleich! Verkauf erst mal was.", "Voll ist voll. Auch wenn du ganz lieb guckst."],
}
## Höchstens so lange wartet ein Schritt, dann geht es von allein weiter (Bedingungen ohne Eintrag: nie)
const ZEIT_MAX := {"rennen": 40.0, "schauen": 40.0, "sicht": 40.0, "freund": 90.0, "zeit": 10.0, "opa": 25.0, "store": 90.0, "karre": 60.0, "hebel": 60.0, "upgbaum": 60.0, "bauen": 30.0, "inv": 40.0, "werte": 40.0, "nah": 60.0}
const NAH := {"holzhof": 9.0, "meinbaum": 7.0, "buch": 4.0}
## Tipps-Buch: Kapitel -> [Überschrift, Text]
const BUCH := [
	[["Bäume fällen", "[Linksklick] hackt. Die weiche Stelle in der Rinde macht dreifachen Schaden."],
	 ["Im Takt hacken", "Hau genau dann zu, wenn der Rand der weichen Stelle hell aufblitzt. Das macht mehr Schaden. Einfach gedrückt halten geht aber auch."],
	 ["Rinde sprengen", "Triff bei dicken Bäumen dreimal die weiche Stelle, dann platzt die Rinde auf."],
	 ["Meisterschlag", "Hau bei einem dicken Baum im Takt auf die weiche Stelle. Einmal am Tag fällt er dann mit einem einzigen Hieb, und du siehst es wie im Film. Mit der Leertaste überspringst du das."],
	 ["Der sture Baum", "Manchmal wacht ein dicker Baum auf und ärgert dich. Hack einfach weiter. In seiner Nase steckt ein Krafttrank."],
	 ["Funde im Stamm", "Schau dir die Stämme an. Manchmal steckt eine alte Axt, ein Stiefel oder Bernstein drin. Fäll den Baum, dann fällt es heraus."],
	 ["Stümpfe", "Dreimal [E] gräbt einen Stumpf aus. Halt [E], dann räumt der Wurzelhaken ringsum alles weg, auch die Stämme. Mit [Strg] setzt du dich drauf."],
	 ["Wenn der Wald still wird", "Keine Vögel, kein Wind, nichts? Dann kracht gleich ein richtig dicker Baum hin."],
	 ["Dicke reißen junge mit", "Ein dicker Baum reißt manchmal einen jungen mit um."],
	 ["Holz tragen", "Lauf über die Stämme, dann landen sie in deinem Rucksack."],
	 ["Stämme werfen [Q]", "Drück [Q] und ein Stamm fliegt nach vorn. Halten wirft mehrere. Freunde können sie aufheben."],
	 ["Das Camp wächst", "Am Anfang steht fast nur das Lagerfeuer. An jeder Bautafel lässt du mit [E] ein Gebäude bauen. Hämmer mit [E] mit, dann ist es schneller fertig. In jeder neuen Zone kommen Bauplätze dazu."],
	 ["Was soll ich als Nächstes machen?", "Die Karte rechts oben sagt es dir immer. Darunter steht, wofür du gerade sparst. Im Camp führen dich Pfeile am Boden hin. Der drehbare Holzpfeil beim Tipps-Buch zeigt auch dorthin, und Opa hat immer eine Meinung dazu. Die ganze Liste steht auf der Holztafel."],
	 ["Ansichten [V] und [F1]", "[V] wechselt die Ansicht: durch deine Augen oder von hinten. [F1] blendet alle Anzeigen aus und wieder ein."],
	 ["Helfer holen dein Holz", "Lass gefälltes Holz einfach liegen. Nach ein paar Sekunden kommen deine freien Helfer, sammeln es ein und verkaufen es für den halben Preis. Selbst tragen bringt mehr. Nachts schlafen sie."],
	 ["Helfer rufen [Mausrad-Klick]", "Klick mit dem Mausrad auf einen Baum oder einen Wächter. Um den Stamm liegt dann ein rot-weißes Band, und deine freien Helfer hacken mit. Noch ein Klick schickt sie zurück."],
	 ["Fähigkeiten", "In späteren Zonen lernst du sie in der Schmiede und verbesserst sie dort bis Stufe 5. Unten siehst du, welche Taste welche auslöst."],
	 ["Rauchen", "Zigarette, Joint oder Zigarre unten in der Leiste wählen. Der erste Klick zündet an, jeder weitere ist ein Zug. Gedrückt halten macht eine dicke Wolke."],
	 ["Schleichen [Strg]", "Halt [Strg] und schleich dich an einen Affen an. [E] greift in seine Taschen, [E] halten packt ihn am Schwanz. Nimm ihn mit, wohin du willst. Dann Linksklick halten zum Schleudern und loslassen zum Werfen. Je länger du hältst, desto weiter fliegt er: bis zu 100 Meter! Und wer danach noch weiter dreht, schießt ihn bis zu den Sternen."],
	 ["Eigene Gitarre", "Fritz' zweite Gitarre steht neben der Bühne: kaufen oder mit 3 gut gespielten Liedern freispielen. In der Leiste wählen, Linksklick: Lied aussuchen oder frei spielen. Laufen geht dabei auch."],
	 ["Verkaufen", "Lauf mit dem Holz in einen grünen Kreis: an der Sägemühle, am Holzhof oder an einem Laster. Ist der Rucksack voll, zeigen Pfeile am Boden den Weg."],
	 ["Bessere Axt", "Am Amboss in der Schmiede mit [E]: erst machst du die Axt besser, dann schmiedest du eine neue. Jeder Schritt macht spürbar mehr Schaden, die neue Axt hackt auch schneller. Der Übungsstamm daneben zeigt dir vorher, was es bringt."],
	 ["Holzfällerlevel", "Jeder Baum gibt Erfahrung. Ein wenig gibt es jeden Tag auch für Lieder, Fische, Hilfe und Entdeckungen. Jede neue Zone braucht ein Level: Zone 2 ab Level 2, dann alle 2 Level eine Zone. Die erste Hecke schlagt ihr in drei Stücken auf."],
	 ["Opas Axt", "Fäll deinen ersten dicken Baum. Dann kommt Opa und gibt dir seine alte Axt. Sie ist stark gegen dicke Bäume."],
	 ["Die erste Kettensäge", "Bau sie an der Kettensägenbank Teil für Teil zusammen und zieh dann am Seil. Pflegst du sie mit [E], sägt sie bis zu 10 % schneller. Stumpf wird sie nie."],
	 ["Falsch gekauft?", "Manche Käufe kannst du ein paar Sekunden lang zurückgeben. Dafür erscheint links ein Knopf."],
	 ["Äxte als Beute", "Gewöhnlich, Gut, Selten, Episch, Legendär. Aus Bäumen, Bossen, Wächtern, Truhen und alle 5 Level."],
	 ["Axtständer", "[E]: Axt in die Hand, im Takt verbessern, umschmieden oder zu Splittern zerlegen."],
	 ["Nebeltal", "Nach 5 Wächtern. 5 Stufen in 15 Minuten: Nebelholz fällen, eine von 3 Karten nehmen, am Ende der Nebelriese und die Truhe. Wer nicht mitwill, bleibt im Camp."],
	 ["Wächter und ihre Tricks", "Der Wächter öffnet die Zone, kein Geld nötig. Es gibt zehn Arten, und jede macht mitten im Kampf ihren Stamm mit einem anderen Trick zu. Schau hin, was sich bewegt oder leuchtet. Dann weißt du, was hilft."],
	 ["Preise", "Ab Zone 3 wird alles Geld kleiner: Preise, Holzwerte, Belohnungen. Erspartes ist in der neuen Zone mehr wert."],
	 ["Teamziele", "Jede Woche 3 Ziele für alle zusammen, unten auf der Tafel Wettbewerb. Die Tafel könnt ihr ab Zone 12 bauen. Jedes Ziel gibt allen eine Axttruhe."],
	 ["Essen", "Früchte liegen unten in der Leiste auf [3] bis [9]. Zahl drücken nimmt eine in die Hand, [Linksklick] isst sie. Brot von Bäckerin Berta gibt mehr Schaden."],
	 ["Lumi", "Sprich mich mit [E] an, wenn du nicht weiter weißt. Am Anfang sage ich nur das Wichtigste, alles andere kommt, wenn du es brauchst. [F4] zeigt meinen letzten Satz noch einmal, [F4] halten überspringt."]],
	[["Rucksack [Tab]", "Neues hat einen roten Punkt. Oben kannst du suchen: Woher kommt Kohle? Das Ziel oben rechts bringt dich hin."],
	 ["Alles erklärt", "Halt [Alt] und zeig mit der Maus auf etwas. Dann steht da, was es ist."],
	 ["Opas Notizbuch [J]", "Ab Zone 3. Ziele für heute, Kapitel, Karte, Rucksack und Freunde in einem Buch."],
	 ["Holztafel [Z]", "Deine Tafel für unterwegs: Preise, Helfer rufen, Affenkurier und Heimweg. Axt und Rucksack verbesserst du nur im Camp."],
	 ["Holzlager", "[E] hebt Stämme auf. Ohne Holz auf dem Rücken baust du es mit [E] aus und sagst den Helfern, wie viel sie herbringen. Daneben räumt [E] Harz, Erze und Juwelen fürs Team ein."],
	 ["Schubkarre", "Sie steht bei den Schubkarren. [E] schieben, Stämme hüpfen rein, an der Sägemühle auskippen. Größer baust du sie im Fenster vom Holzlager."],
	 ["Holzhof", "Hier kommt alles Holz an. Die Tafel zeigt, was heute über welchen Weg kam."],
	 ["Holzlaster", "Er parkt am Holzhof. Hinten lädst du mit [E] Holz auf. Ohne Holz auf dem Rücken baust du ihn dort aus. Trägst du einen Helfer hin, fährt er für euch."],
	 ["Der Hebel", "Steht am Tor. VERKAUFEN macht Geld, EINLAGERN füllt das Holzlager."],
	 ["Bonus für viele Wege", "Jeder weitere Lieferweg in 5 Minuten gibt +5 %, bis +30 %. Rucksack, Karre, Band, Turm, Helfer ..."],
	 ["Holzturm", "Jeder Stamm drauf gibt mehr Geld, aber er kann umkippen."]],
	[["Mein Baum", "Jeder hat einen eigenen Baum im Camp (Kompass: Mein Baum). [E] öffnet das Upgrade-Fenster."],
	 ["Kristalle", "Jedes Upgrade, das du kaufst, lässt an deinem Baum Kristalle wachsen."],
	 ["Baumeister", "Drück [E] bei ihm und sag ihm, was er bauen soll. Er läuft hin und hämmert los. Stationen baust du auch direkt dort aus."],
	 ["Werkbank", "Hinschauen zeigt die Karte, [E] baut Keile, Sandalen und Scheuchen. Große Projekte geben dem Team Boni."],
	 ["Runen", "[K] hebt deine Axt vor die Augen. Zieh die Runen in andere Fassungen."],
	 ["Dominokraft", "Gibt es an deinem eigenen Baum im Camp. Jede Stufe reißt mehr Bäume mit um."]],
	[["Bewerberbank", "Am Lagerfeuer sitzen bis zu 3 Bewerber. Flink, stark, fleißig oder Träumer. [E] stellt einen ein, er sitzt dann auf deiner Schulter."],
	 ["Absetzen = Arbeit", "Wo du einen Helfer absetzt, arbeitet er: im Wald fällt er Bäume, am Sägebock sägt er, an der Baumschule pflanzt er."],
	 ["Sitze", "Jeder Arbeitsort hat Holzpflöcke. Ein Fähnchen heißt: besetzt. Ist kein Pflock frei, geht dort keiner mehr hin."],
	 ["Helferlevel", "Helfer lernen bei der Arbeit, bis Level 10. Das Halstuch zeigt es: weiß, grün, blau, gold."],
	 ["Crew", "2 Plätze am Anfang. Jeder Ausbau des Helfermarkts gibt einen mehr, bis 6. Entlassen: zur Bank tragen und [E]."],
	 ["Pfeifen [U]", "Kurz drücken: Du pfeifst, und deine Freunde sehen, wo du bist. Lange halten: Du rufst deine Helfer. Jedes Mal wechselt der Ruf zwischen mitkommen, warten und heimgehen."],
	 ["Nur ein Bonus", "Helfer bringen etwas extra: Holz vom Boden, und Harz oder Erze, die du liegen lässt, räumen sie ins Regal. Das meiste machst du selbst."]],
	[["Bauen [B]", "Du hast den Hammer. Zeig auf eine Plattform oder Wand und bau weiter. Bau dir ein Zelt!"],
	 ["Fließbänder", "Im Bau-Modus: Anfang klicken, Ende klicken. Ein Trichter vorne schluckt Rucksack und Schubkarre."],
	 ["Talente", "Es gibt einen Talentbaum. Hinschauen zeigt die Karte, [E] lernt."],
	 ["Es ruckelt?", "Stell in den Einstellungen die Grafik eine Stufe runter. Am Handy nimmst du Automatisch. Der Handytest darunter findet in 50 Sekunden, was bremst."],
	 ["Karte [M]", "25 Zonen. Die braunen Trampelpfade führen vom Camp nach außen. Reinzoomen zeigt jedes Gebäude."],
	 ["Mega-Baum", "Er steht hinter Zone 25 am Ende vom Waldweg (Kompass: Mega). Danach bringt euch ein Floß zu neuen Inseln."]],
	[["Sprungpilze", "Bunte Pilze auf den Wiesen: drauflaufen und hoch fliegen!"],
	 ["Gummienten", "Zehn sind versteckt. Hör aufs Quaken!"],
	 ["Band", "Spielt Fritz' Band, leuchtet vor der Bühne ein Platz. Dort suchst du dir ein Instrument aus und spielst mit."],
	 ["Kleiderschrank", "Hier änderst du deinen Holzfäller jederzeit: Gesicht, Körper, Kleidung, Haare und Hut. Drei Aussehen kannst du dir merken."],
	 ["Musik machen", "Am Ständer neben der Band liegen sechs Instrumente. Such dir eins aus und spiel mit. Du kannst auch dein eigenes Lied aufnehmen. Spielst du gut, tanzt das ganze Camp."],
	 ["Eure Lieder", "Der große Trichter neben der Band spielt eure Lieder ab. Du kannst dort auch einstellen, welches Lied beim Hacken läuft."],
	 ["Abends am Feuer", "Jeden Abend kommt ein anderer Gast ins Dorf und Opa erzählt etwas. Hör gut zu, er verrät geheime Orte."],
	 ["Tiere im Camp", "Gans Gerda bewacht das Holzlager. Schildkröte Moosi trägt einen Garten auf dem Panzer: Gieß ihn jeden Tag, dann wächst er. Und im Wald von Zone 2 braucht jemand Hilfe."],
	 ["Dein Tagebuch", "Es liegt auf dem Lesepult am Platz. Darin steht, was du jeden Tag angestellt hast. In die Bücher der anderen darfst du auch gucken."],
	 ["Geheime Orte", "Sie sind nur an manchen Tagen da und jedes Mal woanders. Siehst du etwas Komisches im Wald, dann geh gleich hin."],
	 ["Lieblingsplatz", "Steh oft an derselben Stelle im Camp. Dann bekommst du dort deinen eigenen Stuhl."],
	 ["Briefkasten", "Im gelben Briefkasten liegt jeden Tag Post."],
	 ["Tafeln im Dorf", "Teamwand, Aufgabenwand und Postecke stehen am Dorfplatz, die Erinnerungsecke steht im Westen. Über jeder Gruppe hängt ein Schild."],
	 ["Möbel aufstellen", "Stuhl, Tisch, Fass, Leiter und Hängematte aus dem Rucksack kannst du im Camp aufstellen. Einpacken können sie nur du und der Gastgeber."],
	 ["Glückshalle", "Schau einen Knopf an und stell den Einsatz ein. Dann schau den Hebel an und zieh ihn mit [E]."],
	 ["Badehaus und Wetter", "Ab Zone 2 und 3. Duschen macht flink. An der Tafel am Badehaus baust du es aus. Die Wetterstation zeigt Regen und Ereignisse vorher."],
	 ["Taverne", "Ab Zone 3. Bruno verkauft Getränke, die lange helfen. Schau ihn an und drück [E], dann baust du die Taverne aus: mehr Gäste, mehr Getränke, eine Glocke und eine Kuckucksuhr."],
	 ["Papier und Zeitung", "Ab Zone 5 und 15. Holz wird Papier, Papier wird Karten mit roten Kreuzen und eure eigene Zeitung."],
	 ["Harz und Leuchtturm", "Ab Zone 7 und 9. Harz wird Fackel, Seife, Leim. Nachts zeigt der Leuchtturm den Heimweg."],
	 ["Ruhmeshalle", "Ab Zone 11. Eure Rekorde als Figuren. Wer einen bricht, wird berühmt."],
	 ["Namen ritzen", "[E] an einem Baum ritzt deinen Namen in die Rinde."],
	 ["Stamm messen", "Ab Zone 2. Stamm mit roten Bändern: [E] an einem Ende, rüberlaufen, [E] am anderen. Rekorde an der Messtafel."],
	 ["Musikanten", "In jeder Zone einer, neben einem Trampelpfad. Kurz zuhören füllt das Liederbuch."],
	 ["Wetterwette", "Ab Zone 3. Tipp mit einer Frucht aufs Wetter von morgen. Richtig: 3 Früchte zurück."],
	 ["Holzfällerduell", "Ab Zone 3. Sägen oder hacken im Takt der Trommel, gegen Hannes oder einen Freund. Kostet nichts."],
	 ["Affenflohmarkt", "Ab Zone 6. Jeden Tag neue Sachen. Eine Banane macht es halb so teuer. 12 Stücke fürs Trödelregal."],
	 ["Wunschbrunnen", "Ab Zone 8. Münze rein, die Walzen drehen. Der erste Wurf am Tag ist frei, höchstens 5."],
	 ["Kugelbahn und Seifenblasen", "Ab Zone 12 kommen noch sieben Bauplätze nur zum Spielen: Kugelbahn, Wolkenmaschine, Nussknacker, Seifenwanne, Spiegelhaus, ein kleines Camp und eine Spieluhr."]],
	[["Bonsai", "Auf der Bonsaibank im Camp steht eine Schale für dich. Hat der Baum Durst, dann gieß ihn, so wächst er. Biegen und Schneiden geht immer."],
	 ["Blätteralbum", "Beim Fällen segelt manchmal ein Blatt herunter. Das grüne Buch an der Bonsaibank sammelt sie."],
	 ["Morgenrotbäume", "Bei Sonnenaufgang glühen ganz wenige Bäume rot. Fäll sie schnell, sie geben Edelholz."],
	 ["Fotomodus [P]", "[1] wechselt zu freier Kamera und Selfie, [Q] und [E] ändern die Pose, [R] den Look. Alle Bilder kleben im roten Buch."],
	 ["Leute in den Zonen", "In jeder Zone wartet jemand am Trampelpfad mit einer kleinen Geschichte."]],
	[["Campleben", "Gepflasterte Straßen führen zum Lagerfeuer. Die großen Tafeln an den Straßen zeigen die 10 nächsten Orte."],
	 ["Dein Camp hat einen Namen", "Er steht groß auf den Toren. Im Menü kannst du ihn jederzeit ändern."],
	 ["Ich stecke fest", "Steckst du fest? Im Pausenmenü bringt dich ein Knopf zurück auf den Weg."],
	 ["Pause", "Spielst du allein, hält das Menü die Welt an. Mit Freunden läuft sie weiter."],
	 ["Drei Welten", "Im Hauptmenü unter Welten liegen drei Spielstände. Weiterspielen öffnet immer die letzte Welt."],
	 ["Früherer Stand", "Etwas schiefgelaufen? Im Hauptmenü unter Welten und Mehr kommst du zu einem früheren Stand zurück."],
	 ["Verbindung weg?", "Warte kurz. Das Spiel geht von allein wieder zu deinem Freund. Rucksack und Platz sind noch da."],
	 ["Freund muss los?", "Hört dein Gastgeber auf, hast du eine Kopie der Welt. Sie steht unter Welten, dort spielst du sie selbst weiter. Habt ihr getrennt weitergespielt, fragt das Spiel, welche Fassung du behalten willst."],
	 ["Neue Version", "Hat dein Freund eine neuere Version, holt sich das Spiel sie beim Beitreten selbst. Am Handy entscheidest du, wann geladen wird."],
	 ["Neue Freunde", "Wer neu dazukommt, bekommt von Opa ein kleines Geschenk."],
	 ["Fehlerbericht", "Geht das Spiel einmal einfach aus, kannst du beim nächsten Start einen Bericht kopieren. Verschickt wird nichts."],
	 ["Goldener Umriss", "Was golden leuchtet, benutzt [E]. So siehst du vorher, was passiert."],
	 ["Fensterlooks", "Einstellungen, Reiter Anzeige: Bambus ab Zone 3, später Stein, Dschungeltempel und Gold."],
	 ["Englisch", "In den Einstellungen stellst du die Sprache um. Jeder Mitspieler hat seine eigene."],
	 ["Wunder wecken", "Ab Zone 14 schläft in jeder Zone ein Wunder. Fäll dort Bäume, dann weck es mit [E]. Jedes hilft euch für immer."],
	 ["Wann fällt der Baum?", "Die Kerbe wächst da, wo du stehst. Knackt der Baum und neigt sich, fällt er gleich."],
	 ["Jede Zone ist anders", "Jede Zone hat eigene Bäume, eigenes Licht und etwas Besonderes zum Entdecken. Schau dich um!"],
	 ["Verzeichnis", "Bücher haben vorne ein Verzeichnis. Von dort springst du zu jedem Kapitel."],
	 ["Anzeige", "Alles passt sich deinem Bildschirm an. Zu klein oder zu groß? Einstellungen, Reiter Anzeige."]],
]
## Update 151, nur am Handy: zwei Schritte vorweg und ein eigener erster Baum-Satz. Runde 217: nach 10 Sekunden steht man am Baum.
## Rennen kommt erst, wenn es weit ist, die Ansicht als Hinweis nach den ersten Schritten
const HANDY_SCHRITTE := [
	[0, "Na endlich wach! Ich bin Lumi. Zieh links, dann läufst du.", "", "laufen", "folgen"],
	[0, "Wisch rechts über den Bildschirm: So schaust du dich um.", "", "schauen", "folgen"],
	[0, "Jetzt fäll den Baum: Geh nah hin und tipp auf die Axt.", "baum", "felled", "hacken"],
]
const HANDY_RENNEN := [0, "Zieh ganz weit über den Kreis hinaus, dann rennst du.", "muehle", "rennen", "folgen"]
const HANDY_SICHT := [0, "Oben rechts wechselst du die Ansicht. Tipp mal auf [Ego-Sicht]!", "", "sicht", "folgen", "geld"]
## Runde 217: Wer neu in die Welt eines Freundes kommt, auch wenn dort schon viel steht. %s = der Gastgeber
const GAST_SCHRITTE := [
	[0, "Willkommen bei %s! Folge den Pfeilen und sag Hallo!", "freund", "freund", "folgen"],
	[0, "Fällt zusammen einen Baum! Zu zweit geht es viel schneller.", "gastbaum", "felled", "hacken"],
	[0, "Euer Baum! Lauf über die Stämme, dann trägst du sie.", "stamm", "carry", "tragen"],
	[0, "Ab in den grünen Kreis! Das Geld gehört euch allen.", "muehle", "sold", "verkaufen"],
	[0, "Fällen, bauen, Quatsch machen: Du darfst hier alles! Viel Spaß!", "", "zeit", "folgen"],
]
const LUMI_H := 1.4          # Schulterhöhe
const FREUND_NAH := 9.0
const FREUND_WEIT := 160.0   # weiter schickt Lumi keinen zu Fuß
const HANDY_BUCH := [["Laufen und rennen", "Zieh links mit dem Daumen, dann läufst du. Zieh weit über den Kreis hinaus, dann rennst du."],
	["Umschauen", "Wisch rechts mit dem Daumen über den Bildschirm. Langsam wischen zielt genau, schnell wischen dreht weit. Wischtempo und Knopfgröße stellst du in den Einstellungen ein."],
	["Axtknopf", "Der große Knopf rechts. Tipp ihn einmal an, dann hackst du von allein weiter, auch am nächsten Baum. Aufhören: weggehen, oder den Knopf lange halten und loslassen."],
	["Knopf zum Benutzen", "Er wird groß und hell, wenn vor dir etwas ist. Dann steht drauf, was er tut: Reden, Kaufen, Aufheben."],
	["Drei Ansichten", "Der Knopf oben rechts wechselt: von hinten, durch deine Augen, von oben. Von oben hackt deine Axt von allein, sobald du vor einem Baum stehst. Deine Wahl bleibt gemerkt."],
	["Leiste unten", "Tipp eine Sache an, dann hast du sie in der Hand. Noch mal antippen benutzt sie. Die Bilder darüber sind deine Fähigkeiten."],
	["Tafel", "[Tafel] zeigt Preise, Helfer, Affenkurier und den Heimweg."],
	["Rucksack", "Der Knopf unten links neben der Leiste. Ein roter Punkt heißt: Da ist etwas Neues drin."],
	["Mehr", "Unter [Mehr] liegen Bauen, Kamera, Runen, Team und alles andere. [Zurück] schließt jedes Fenster."],
	["Mit Freunden am PC", "Handy und PC spielen zusammen. Tipp im Hauptmenü auf Mit Freunden spielen und gib den Code ein. Startest du die Welt, kopiert [Mehr > Code] deinen Code."]]
const PRO_SEITE := 3
## Tipp -> Name im Lagerplan: der Ort steht dann von selbst richtig dabei
const WO := {"Axtständer": "AxtStaender", "Holzhof": "Holzhof", "Schubkarre": "KarrenStand", "Holzlaster": "Laster", "Holzlager": "truhe", "Holzturm": "HolzTurm", "Bessere Axt": "schmiede", "Baumeister": "erfinder", "Werkbank": "werkbank",
	"Kleiderschrank": "Kleiderschrank", "Badehaus und Wetter": "Badehaus", "Taverne": "Taverne", "Glückshalle": "Halle", "Ruhmeshalle": "Ruhmeshalle", "Wetterwette": "WetterWette", "Holzfällerduell": "DuellPlatz", "Affenflohmarkt": "Flohmarkt", "Wunschbrunnen": "Wunschbrunnen", "Stamm messen": "MessTafel"}

# ---- Zustand
var schritte: Array = SCHRITTE
var beim_freund := false
var gast := ""             # Runde 217: Einführung in der Welt dieses Freundes
var gast_id := 0
var gast_tut := 0          # cfg.tut der eigenen Welt, so lange die Einführung beim Freund läuft (main._save_settings)
var basis := 0             # so viele erste Schritte, danach kommen die Hinweise
var hinweis := -1          # Hinweis, der gerade läuft
var ruhe_t := 20.0
var alles := false         # Prüfung (tutlauf.gd): Hinweise kommen sofort und der Reihe nach
var frech_t := 0.0         # so lange steht noch ein frecher Spruch da
var frech_ab := 0.0
var frech_nr := {}
var luft_t := 0.0
var steh_t := 0.0
var voll_t := 0.0
var platt := false
var letzter_ort := Vector3.ZERO
var naechste := INF        # so nah war man dem Ziel schon
var frech_ziel := Vector3.INF
var kapitel: Array = KAPITEL
var kurz: Array = KURZ
var buch: Array = BUCH
var ab_yaw := 0.0          # Handy: Blick, Ort und Ansicht, als der Schritt anfing
var ab_sicht := 0
var ab_ort := Vector3.ZERO
var migriert := false
var shown := -1
var war_arm := false
var leer_t := 0.0
var bau_k := ""            # Baustelle, auf die der Schritt wartet
var bau_satz := ""
var holz_holen := false
var step_t := 0.0
var weiter := false
var ziel := Vector3.INF
var ziel_baum := -1
var ziel_t := 0.0
var spur_t := 0.0
var gesagt := ""           # Lumis letzter Satz nach dem Tutorial
var warten: Array = []     # der nächste, wenn der fertig gelesen ist
var lese_t := 0.0          # so lange steht der Satz sichtbar da
var getan := false         # Schritt erledigt, der Satz aber noch nicht gelesen
var letzter := ""          # Lumis letzter Satz, [F4] zeigt ihn wieder
var f4_ms := -1
var brett: Control         # "[E] Weiter", füllt sich (lesetor.gd)
const TALK_S := 10.0
var talk_t := 0.0          # nach dem Tutorial: Sprechtafel so lange
# ---- Welt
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
var lt := {}               # Teile: rumpf, kopf, arml, armr, beinl, beinr, axt, sack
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
var handy_blatt: Panel     # nur am Handy: die eine große Seite
var handy_vb: VBoxContainer
var handy_fuss: Control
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
	var i := int(main.cfg.get("tut", 0))
	return i if i < basis else (hinweis if hinweis >= 0 else FERTIG)


func fertig() -> bool:
	return schritt() >= n()


func _schluessel(d: Array) -> String:
	return "%s:%s" % [d[2], d[3]]


func _gesehen() -> Array:
	return main.cfg.tutg


func _alles_gesehen() -> void:
	main.cfg.tut = FERTIG
	hinweis = -1
	if not beim_freund:
		main.cfg.tutg = schritte.slice(basis).map(_schluessel)


## Wer schon früher gespielt hat: fertig bleibt fertig, wer mittendrin war, bekommt nur noch die Hinweise
func _migrieren() -> void:
	migriert = true
	var cf := ConfigFile.new()
	var v := 0
	if main.SPEICHER.cfg_lesen(cf, main.SETTINGS_PATH):
		v = int(cf.get_value("einstellungen", "tutv", 0))
	var i := int(main.cfg.get("tut", 0))
	if v < 4 and i > 0 and i != AUS:
		if i >= (25 if v >= 2 else 17):
			_alles_gesehen()
		else:
			main.cfg.tut = FERTIG
	if v == 4 and i == FERTIG and main.mobile:  # Runde 217: die Ansicht kennt er schon, sie war früher ein erster Schritt
		main.cfg.tutg.append(_schluessel(HANDY_SICHT))
	main.cfg["tutv"] = 5  # wird ab jetzt mit gespeichert


## Neue Welt: Lumi fängt von vorn an ([F4] überspringt)
func von_vorn() -> void:
	main.tut_flags.clear()
	_migrieren()
	if int(main.cfg.tut) >= basis or not (main.cfg.tutg as Array).is_empty():
		main.cfg.tutk = true
	lf.neu()
	main.cfg.tut = 0
	main.cfg.tutg = []
	hinweis = -1
	shown = -1


func setze(i: int) -> void:
	main.cfg.tut = i if i < basis else FERTIG
	hinweis = i if i >= basis and i < n() else -1
	shown = -1


## Beim Freund (netzwelt._drin): nur Hacken, Tragen und Verkaufen, keine Hinweise zu seinem Lager
func beim_freund_kurz() -> void:
	beim_freund = true
	schritte = schritte.slice(0, _nr("sold") + 1).filter(func(d): return d[3] != "rennen")
	basis = schritte.size()


## Ganz neu in dieser Welt (netzwelt.willkommen): die kurze Führung zum Freund, zum ersten gemeinsamen Baum und zum Sägebock
func gast_los(name_: String, peer: int) -> void:
	if int(main.cfg.tut) == AUS:
		return
	beim_freund = true
	gast_id = peer
	gast_tut = int(main.cfg.tut)
	gast = name_
	var g := GAST_SCHRITTE.map(func(d): return d.duplicate())
	g[0][1] = tr(g[0][1]) % name_.left(16)
	if gast_tut < basis and main.mobile:   # noch nie gespielt: erst laufen und schauen
		g = HANDY_SCHRITTE.slice(0, 2) + g
		g[3][1] = "Fällt zusammen einen Baum! Geh nah hin, tipp auf die Axt."
	elif gast_tut < basis:
		g[1][1] = "Fällt zusammen einen Baum! Geh nah hin, dann [Linksklick]."
	schritte = g
	basis = g.size()
	main.tut_flags.clear()
	setze(0)


func _nr(bed: String) -> int:
	return schritte.find_custom(func(d): return d[3] == bed)


## So steht der eigene Fortschritt in der Datei: die Führung beim Freund zählt dort erst, wenn sie zu Ende ist
func tut_merken() -> int:
	return gast_tut if gast != "" and int(main.cfg.tut) < basis else int(main.cfg.tut)


## [F4] tippen: Lumis letzten Satz noch einmal zeigen. Halten: überspringen. Am Handy ist es ein eigener Knopf unter [Mehr], der springt gleich
func f4(an: bool) -> void:
	if main.mobile:
		if an and not fertig():
			ueberspringen()
	elif an:
		f4_ms = Time.get_ticks_msec()
	elif f4_ms >= 0:
		f4_ms = -1
		nochmal()


func _f4_tick() -> void:
	if f4_ms >= 0 and not fertig() and main.tor.seit(f4_ms) >= main.tor.HALTEN_S:
		f4_ms = -1
		ueberspringen()


## Weggedrückt oder verpasst: den letzten Satz wieder zeigen (auch Tipp auf die Ziel-Karte am Handy)
func nochmal() -> void:
	if not fertig():
		if gelesen():
			shown = -1
	elif letzter != "":
		_sagen(letzter, "")
		talk_t = TALK_S
	else:
		main.notify_local("Alle Tipps stehen im Buch am Lagerfeuer.")


## Stand der Satz lange genug da?
func gelesen() -> bool:
	return lese_t >= main.tor.lesezeit(tafel_text.get_total_character_count()) if tafel_text else true


## Ein Druck auf "weiter": der erste zeigt den ganzen Satz, zu früh wackelt nur das Brett
func _darf_weiter() -> bool:
	if tafel_text == null or not tafel.visible:
		return true
	if tafel_text.visible_ratio < 1.0:
		tafel_text.visible_ratio = 1.0
		return false
	if not gelesen():
		main.tor.stups(brett)
		return false
	return true


func ueberspringen() -> void:
	if hinweis >= 0:  # nur diesen einen Hinweis
		_geschafft(schritt())
		return
	if not darf_weg():  # wer das Spiel noch nicht kennt, lässt höchstens den Schritt aus, an dem er hängt
		if step_t > HILFE_S:
			_geschafft(schritt())
		else:
			frech_ab = 0.0
			frech("taste")
		return
	_alles_gesehen()
	main._save_settings()
	main.notify_local("Na gut, dann eben ohne mich. Alle Tipps stehen im Buch am Lagerfeuer.")


## [E] bei Lumi: nur bei Pausen und Info-Sätzen (sonst würde sie das [E] an Stationen schlucken)
## Bei den ersten Schritten bezahlt Opa Schmiede, Holzlager und dessen ersten Ausbau (baustellen.gd, lagerhaus.gd)
func opa_zahlt(k: String) -> bool:
	return lf != null and lf.opa_zahlt(k)


## Die ganze Einführung auslassen: nur wer sie schon einmal hinter sich hat (oder bei einem Freund spielt)
func darf_weg() -> bool:
	return main.mobile or not lf.voll() or bool(main.cfg.get("tutk", false))


func will_e() -> bool:
	return not fertig() and main.lumi_near() and str(schritte[schritt()][3]) == "zeit"


func lumi_prompt() -> String:
	if fertig():
		return "[E] Mit Lumi reden"
	return "[E] Weiter"


## Lumi angesprochen (Klick oder [E]). true = im Tutorial erledigt
func reden() -> bool:
	if fertig():
		return talk_t > 0.0 and not _darf_weiter()
	if not _darf_weiter():
		return true
	if str(schritte[schritt()][3]) == "zeit":
		weiter = true
	else:
		shown = -1  # Satz nochmal zeigen
	return true


## Lumi sagt etwas außerhalb des Tutorials (main.lumi_say)
func sagen(txt: String) -> void:
	if not fertig():
		return
	if talk_t > 0.5 and txt != gesagt:  # erst zu Ende lesen lassen
		main.meld.merken("lumi", "Lumi", tr(txt), true)
		if not txt in warten and warten.size() < 2:
			warten.append(txt)
		return
	_sagen(txt, "")
	gesagt = txt
	letzter = txt
	main.meld.merken("lumi", "Lumi", tr(txt), true)
	talk_t = main.meld.lesezeit(tr(txt).length())
	main.play_sfx("coin", null, -10.0, 2.2)


# ================================================================ Aufbau

func bauen() -> void:
	if main.mobile:
		schritte = HANDY_SCHRITTE + SCHRITTE.slice(3, 4) + [HANDY_RENNEN] + SCHRITTE.slice(4, ERSTE) + [HANDY_SICHT] + SCHRITTE.slice(ERSTE)
		kapitel = ["Am Handy"] + KAPITEL
		kurz = ["Handy"] + KURZ
		buch = [HANDY_BUCH] + BUCH
	basis = schritte.filter(func(d): return d.size() < 6).size()
	lf = LehrFilm.new()
	lf.name = "LehrFilm"
	lf.main = main
	lf.tu = self
	add_child(lf)
	alles = "--tutlauf" in OS.get_cmdline_user_args()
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
	var st := MeshInstance3D.new()  # derselbe Sack wie beim Spieler, die Form kommt erst beim ersten Tragen
	st.scale = Vector3.ONE * SACK_GR
	st.position = Vector3(0, 0.42, 0.33)
	lehr.add_child(st)
	lt["sack"] = st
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
	tafel.custom_minimum_size.x = 520 if main.mobile else 620  # Handy: links steht das Geld, rechts die Ziel-Karte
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
	tafel_text.custom_minimum_size.x = 408 if main.mobile else 508  # sonst rechnet der erste Moment mit Breite 0: haushohe leere Tafel
	tafel_text.scroll_active = false
	tafel_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # sonst rutschen beim Tippen ganze Wörter in die nächste Zeile
	tafel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tafel_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for gr in ["normal_font_size", "bold_font_size"]:
		tafel_text.add_theme_font_size_override(gr, 22 if main.mobile else 25)
	tafel_text.add_theme_color_override("default_color", main.guistil.INK_KNOPF)
	if main.font_bold:
		tafel_text.add_theme_font_override("normal_font", main.font_bold)
		tafel_text.add_theme_font_override("bold_font", main.font_bold)
	inner.add_child(tafel_text)
	tafel_fuss = Label.new()
	tafel_fuss.add_theme_font_size_override("font_size", 16)
	tafel_fuss.add_theme_color_override("font_color", Color(0.42, 0.29, 0.15))
	tafel_fuss.add_theme_constant_override("outline_size", 0)
	tafel_fuss.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tafel_fuss.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var unten := HBoxContainer.new()
	unten.add_theme_constant_override("separation", 12)
	unten.add_child(tafel_fuss)
	brett = main.tor.neues_brett("Weiter" if main.mobile else "[E] Weiter", 20 if main.mobile else 16, reden if main.mobile else Callable())
	brett.visible = false
	unten.add_child(brett)
	inner.add_child(unten)
	main.ui_root.add_child(tafel)
	lf.bauen()


func _sagen(txt: String, fuss: String) -> void:
	if tafel == null:
		return
	tafel_text.text = main._tut_bbcode(txt)
	tafel_text.visible_ratio = 0.0
	tafel_fuss.text = fuss
	tafel_fuss.visible = fuss != ""
	lese_t = 0.0
	neu_t = 2.5


## Tippt den Satz, lässt den Rand bei einem neuen Satz golden leuchten und schiebt die anderen Anzeigen oben darunter
func _tafel_tick(delta: float) -> void:
	_f4_tick()
	if tafel.is_visible_in_tree():  # nur was man sieht, kann man lesen: hinter Fenstern und Filmen steht die Zeit
		lese_t += delta
	var halt := 0.0 if f4_ms < 0 or fertig() else clampf((main.tor.seit(f4_ms) - 0.2) / (main.tor.HALTEN_S - 0.2), 0.0, 1.0)
	brett.visible = halt > 0.0 or not fertig() and bau_k == "" and frech_t <= 0.0 and str(schritte[schritt()][3]) == "zeit" and (main.mobile or main.lumi_near())
	if brett.visible:
		brett.text = "Überspringen" if halt > 0.0 else "Weiter" if main.mobile else "[E] Weiter"
		brett.setze(halt if halt > 0.0 else clampf(lese_t / main.tor.lesezeit(tafel_text.get_total_character_count()), 0.0, 1.0))
	if tafel.visible:
		neu_t = maxf(0.0, neu_t - delta)
		var puls := absf(sin(neu_t * 5.0)) if neu_t > 0.0 else 0.0
		tafel_sb.border_color = RAND.lerp(Color(1.0, 0.74, 0.1), puls)
		tafel_bild.scale = Vector2.ONE * (1.0 + 0.12 * puls)
		if tafel_text.visible_ratio < 1.0:
			tafel_text.visible_characters += maxi(1, int(delta * 40.0))
			if tafel_text.visible_characters >= tafel_text.get_total_character_count():
				tafel_text.visible_ratio = 1.0
	var oben: float = main.compass.offset_bottom + (9.0 if main.mobile else 6.0 + 0.75 * main.compass.size.y) if main.compass else 58.0
	if main.mobile:
		oben = maxf(oben, main.touch.UNTER_KNOEPFEN) if main.touch else oben
	if not main.mobile and main.hud2.quests:  # große Anzeige oder 4:3: schmaler, sonst liegt sie auf der Ziel-Karte
		var breit := clampf(main.ui_root.size.x - 2.0 * (main.hud2.quests.breite() * main.hud2.lesbar() + 34.0), 360.0, 620.0)
		if tafel.custom_minimum_size.x != breit:
			tafel.custom_minimum_size.x = breit
			tafel_text.custom_minimum_size.x = breit - 112.0
			tafel.offset_left = -breit * 0.5
			tafel.offset_right = breit * 0.5
	tafel.offset_top = oben
	tafel.offset_bottom = oben + tafel.get_combined_minimum_size().y
	var platz := tafel.size.y + 8.0 if tafel.visible else 0.0
	if platz == platz_alt:
		return
	for c in [main.hud2.ring if main.hud2 else null, main.waechter.hud if main.waechter else null]:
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
	if main.anfang.aktiv():  # Update 158: der Holzfäller wird gestaltet oder die Szene am Anfang läuft
		_alles_weg()
		if main.tut_fee:
			main.tut_fee.visible = false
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
		_hinweis_suchen(delta)
		_fertig_tick(delta)
	else:
		_schritt_tick(delta)
	_frech_tick(delta)
	if not lf.laeuft:  # im Film führt ihn lehrfilm.gd
		_lehr_tick(delta)
	_tafel_tick(delta)
	lf.tick(delta)


func _alles_weg() -> void:
	if tafel:
		tafel.visible = false
	if lehr:
		lehr.visible = false


## An Esse und Amboss läge Lumis Tafel genau auf der Glut
func _schmiedet() -> bool:
	return main.schmiede2 != null and main.schmiede2.aktiv()


## Die Axt ist noch zu teuer: erst fällen und verkaufen. So lange zeigt die Ziel-Karte das große Ziel und den Preis.
func arm() -> bool:
	return not fertig() and bau_k == "" and str(schritte[schritt()][3]) == "tool" and main.tool_level < 1 and main.money < main.tool_price()


func _satz() -> String:
	return ARM_SATZ if arm() else str(schritte[schritt()][1])


func _schritt_tick(delta: float) -> void:
	var i := schritt()
	var d: Array = schritte[i]
	var bed: String = d[3]
	bau_k = main.baustellen.fehlt(str(d[2]))
	if shown != i and (shown != -2 or bau_k == ""):
		step_t = 0.0
		lf.geld_ab = main.money
	lf.hilfe(bed)
	if not arm() and lf.dran(bed, str(d[2]), delta):
		main.tut_fee.visible = false
		return
	if bau_k != "":  # Update 149: das Gebäude dafür muss erst gebaut werden
		_bau_tick(delta)
		return
	if shown != i or war_arm != arm():
		shown = i
		war_arm = arm()
		step_t = 0.0
		weiter = false
		getan = false
		ziel_baum = -1
		ziel_t = 0.0
		ab_yaw = main.local_player.yaw
		ab_ort = main.local_player.global_position
		ab_sicht = main.touch.ansicht() if main.touch else 0
		_sagen(_satz(), _fuss())
		main.play_sfx("coin", null, -10.0, 2.2)
	main.tut_fee.visible = true
	tafel.visible = main.overlay_kind == "" and not _schmiedet()
	if tafel.is_visible_in_tree():  # hinter einem Fenster oder Film läuft kein Schritt von allein ab
		step_t += delta
	ziel_t -= delta
	if ziel_t <= 0.0:
		ziel_t = 0.25
		ziel = ziel_pos(str(d[2])) if not war_arm else Vector3.INF
	_lumi_fliegen(delta)
	getan = getan or _erfuellt(bed, str(d[2]))
	if getan and (gelesen() or not tafel.visible):  # schneller als der Satz: er bleibt stehen, bis man ihn lesen konnte
		_geschafft(i)
		return
	leer_t = leer_t + delta if _ohne_holz(bed) >= 0 else 0.0
	if leer_t > LEER_S:
		leer_t = 0.0
		main.tut_flags.erase("felled")
		holz_holen = bed == "store" or holz_holen  # verkauft hat man schon, jetzt fehlt Holz fürs Lager
		setze(_ohne_holz(bed))


## Spiel mitten in der Einführung beendet oder Holz weg: welcher Schritt holt neues? Sonst zeigt Lumi auf nichts. -1 = alles gut
func _ohne_holz(bed: String) -> int:
	if bed == "carry" and ziel_pos("stamm") == Vector3.INF:
		return _nr("felled")
	if bed == "sold" and int(main.carry.get(main._my_id(), 0)) == 0 and not main.kreise._karre_voll():
		return _nr("carry")
	if bed == "store" and int(main.carry.get(main._my_id(), 0)) == 0 and bau_k == "":
		return _nr("carry")
	return -1


func _fuss() -> String:
	var i := schritt()
	if i < basis and not darf_weg():
		return "Lumi  %d/%d" % [i + 1, basis]
	return tr("Lumi  %d/%d   ·   [F4] nochmal, halten: überspringen") % [i + 1, basis] if i < basis else "Lumi   ·   [F4] nochmal, halten: überspringen"


func _geschafft(i: int) -> void:
	letzter = _satz()
	if i < basis:
		lf.lohn(str(schritte[i][3]))
		holz_holen = holz_holen and str(schritte[i][3]) != "store"
		main.cfg.tut = i + 1 if i + 1 < basis else FERTIG
		if holz_holen and str(schritte[i][3]) == "carry":  # das Holz ist fürs Lager: nicht noch einmal "Ab in den grünen Kreis" sagen, sonst verkauft man es wieder
			main.cfg.tut = _nr("store")
	else:
		_gesehen().append(_schluessel(schritte[i]))
		hinweis = -1
	ruhe_t = RUHE
	naechste = INF
	main._save_settings()
	main.play_sfx("coin", null, -4.0, 1.5)
	if main.tut_fee:
		main.chips(main.tut_fee.global_position, Color(1, 0.95, 0.5), 10)


## Update 158: einmal pro Sekunde schauen, ob etwas zum ersten Mal wichtig ist
func _hinweis_suchen(delta: float) -> void:
	if int(main.cfg.tut) == AUS or main.overlay_kind != "" or main.build_mode or main.film.an:
		return
	ruhe_t -= delta
	if main.meld._waechter_nah():
		ruhe_t = maxf(ruhe_t, 20.0)  # auch nicht in der Sekunde, in der er fällt
	if (ruhe_t > 0.0 or not main.meld.frei() or (main.hud2.quests and main.hud2.quests.ziel.get("id", "") == "zone")) and not alles:  # nicht mitten im Kampf, nie zugleich mit einer Meldung ("Fertig gebaut" und Lumi kamen in derselben Sekunde)
		return
	ruhe_t = maxf(ruhe_t, 1.0)
	for i in range(basis, n()):
		var hat: int = int(main.carry.get(main._my_id(), 0))
		if not alles and (hat == 0 if schritte[i][3] == "store" else hat >= main.bag_cap() and schritte[i][2] != ""):
			continue  # leer gibt es nichts einzulagern, und mit vollem Rucksack will man erst verkaufen
		if not _schluessel(schritte[i]) in _gesehen() and (alles or _dran(str(schritte[i][5]))):
			hinweis = i
			shown = -1
			talk_t = 0.0
			return


## Ist der Auslöser da? Schlüssel aus baustellen.BAU: sobald das Gebäude steht
func _dran(k: String) -> bool:
	match k:
		"fund":
			return main.my_inv.values().any(func(x): return int(x) > 0)
		"werte":  # Update 196: der erste ist zum Start da, gezeigt wird er nach dem ersten Level
			return int(main.prog.get("lvl", 0)) >= 1 and main.pstat_free(main._my_id()) > 0
		"juwel":
			return int(main.my_inv.get("juwel", 0)) > 0 and int(main.unlocked_zone) >= main.RUNE_ZONE
		"helfer":
			return not (main.prog.get("hw", []) as Array).is_empty()
		"geld":
			return main.tool_level >= 1 and main.meinbaum != null and main.meinbaum.mein_pos() != null
		"huette":  # wer schon einen Helfer hat, weiß, wie man ihn einstellt
			return main.baustellen.steht(k) and (main.prog.get("hw", []) as Array).is_empty()
		"zone2":  # erst wenn die Meldungen zur neuen Zone durch sind
			return main.unlocked_zone >= 2 and main.meld.zeit > main.meld.verteilt_bis
		"zone3":
			return main.unlocked_zone >= 3
		"spaeter":
			return main.tool_level >= 3 or main.unlocked_zone >= 2
	return main.baustellen.steht(k)


# ================================================================ Lumi ist frech

## Merkt, wenn etwas schiefgeht. Kostet fast nichts: nur Zahlen vom eigenen Spieler
func _frech_tick(delta: float) -> void:
	if frech_t > 0.0:
		frech_t -= delta
		if frech_t <= 0.0 and not fertig():  # wieder der Satz zum Schritt
			_sagen(bau_satz if bau_k != "" else _satz(), _fuss())
	frech_ab -= delta
	if int(main.cfg.tut) == AUS or main.film.an or main.overlay_kind != "":
		return
	var lp = main.local_player
	var erst := int(main.cfg.tut) < basis
	var jetzt_platt: bool = lp.squash_t > 0.0
	if jetzt_platt and not platt:
		frech_ab = 0.0
		frech("platt")
	platt = jetzt_platt
	luft_t = luft_t + delta if lp.chopping and not main.aim_info.get("near", false) and not lp.mob else 0.0
	if luft_t > 3.0:
		luft_t = 0.0
		frech("luft")
	voll_t = voll_t + delta if lp.chopping and int(main.carry.get(main._my_id(), 0)) >= main.bag_cap() else maxf(0.0, voll_t - delta * 0.2)
	if voll_t > 12.0:
		voll_t = 0.0
		frech("voll")
	if not erst:
		return
	steh_t = 0.0 if lp.chopping or lp.global_position.distance_to(letzter_ort) > 0.5 else steh_t + delta
	if steh_t == 0.0:
		letzter_ort = lp.global_position
	if steh_t > 40.0:
		steh_t = 0.0
		frech("steht")
	if ziel != Vector3.INF:
		if ziel.distance_to(frech_ziel) > 3.0:
			frech_ziel = ziel
			naechste = INF  # Lumi zeigt woanders hin: dafür kann keiner etwas
		var ab: float = main._flat(lp.global_position).distance_to(main._flat(ziel))
		naechste = minf(naechste, ab)
		if ab > naechste + 30.0:
			naechste = ab
			frech("falsch")
	else:
		naechste = INF  # solange das Geld fehlt, darf man überall hin: danach zählt der Weg neu


func frech(k: String) -> void:
	if frech_ab > 0.0 or tafel == null or (not fertig() or talk_t > 0.0) and not gelesen():  # nicht mitten in einen Satz hinein
		return
	var l: Array = FRECH[k]
	frech_nr[k] = int(frech_nr.get(k, -1)) + 1
	var satz: String = l[int(frech_nr[k]) % l.size()]
	frech_ab = FRECH_PAUSE * (1.0 if int(main.cfg.tut) < basis else 3.0)
	if fertig():
		var merk := letzter  # [F4] soll den Tipp zeigen, nicht die Frechheit
		sagen(satz)
		letzter = merk
	else:
		_sagen(satz, "Lumi")
		frech_t = 4.5
	main.play_sfx("kicher", null, -8.0, 1.5)


## Der Schritt braucht ein Gebäude, das noch nicht steht: Lumi zeigt auf die Bautafel und sagt, wie es entsteht
func _bau_tick(delta: float) -> void:
	var satz: String = main.baustellen.tut_satz(bau_k)
	if shown != -2 or satz != bau_satz:
		shown = -2
		bau_satz = satz
		step_t = 0.0
		_sagen(satz, _fuss())
		main.play_sfx("coin", null, -10.0, 2.2)
	step_t += delta
	var arm: bool = main.money < main.baustellen.preis(bau_k) and not main.baustellen.offen().has(bau_k)
	main.tut_fee.visible = true
	tafel.visible = main.overlay_kind == "" and not _schmiedet()
	ziel = Vector3.INF if arm else main.baustellen.tafel_ort(bau_k)
	_lumi_fliegen(delta)


func _erfuellt(bed: String, zk: String) -> bool:
	if step_t > float(ZEIT_MAX.get(bed, 1e9)) and (bed in ["opa", "zeit"] or not lf.voll()):  # Update 225: bei den ersten Schritten zählt nur, was man wirklich gemacht hat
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
			return main.touch != null and main.touch.ansicht() != ab_sicht
		"freund":
			return ziel == Vector3.INF and step_t > 8.0 or ziel != Vector3.INF and main._flat(lp.global_position).distance_to(main._flat(ziel)) < FREUND_NAH
		"felled":
			return main.tut_flags.get("felled", false)
		"dick":
			return main.tut_flags.get("dick", false) or main.prog.get("beute", {}).get(main._pname(me), {}).get("opa", false)
		"opa":
			return main.beute.aexte_von(main._pname(me)).any(func(x): return int(x.m) == main.beute.OPA_M) and not main.film.an
		"carry":
			return int(main.carry.get(me, 0)) > 0 or main.tut_flags.get("sold", false) and not holz_holen
		"sold":
			return main.tut_flags.get("sold", false)
		"tool":
			return main.tool_level >= 1
		"store":
			return main.wood_store > 0
		"ausbau":
			return main.funktionen.lagerhaus.stufe() >= 1
		"inv":
			return main.overlay_kind == "inventar" or main.overlay_kind == "rucksack3d"
		"werte":
			return main.overlay_kind == "inventar" and main.inv_tab == 1
		"karre":
			return main.holz2 != null and main.holz2.schiebe_ich()
		"hebel":
			return main.holzhof != null and not main.holzhof.target(lp.global_position).is_empty()
		"upgbaum":
			return main.overlay_kind == "upgbaum"
		"bauen":
			return main.build_mode
		"nah":
			return ziel != Vector3.INF and main._flat(lp.global_position).distance_to(main._flat(ziel)) < float(NAH.get(zk, 7.5))
		"zeit":
			return weiter
	return true


## Weltposition des Ziels (INF = keins)
func ziel_pos(k: String) -> Vector3:
	var lp = main.local_player
	match k:
		"":
			return Vector3.INF
		"baum":
			if ziel_baum < 0 or main.t_state[ziel_baum] != 0:
				var eb: int = main.anfang.baum
				ziel_baum = eb if eb >= 0 and main.t_state[eb] == 0 else main._worker_find_tree(lp.global_position)
			return main.tree_pos(ziel_baum) if ziel_baum >= 0 else Vector3.INF
		"dick":
			if ziel_baum < 0 or main.t_state[ziel_baum] != 0:
				ziel_baum = _dicker(lp.global_position)
			return main.tree_pos(ziel_baum) if ziel_baum >= 0 else Vector3.INF
		"freund":  # weg, oder tief im Wald: dann ohne ihn weiter
			var fr = main._player(gast_id)
			return fr.global_position if fr and fr.global_position.distance_to(lp.global_position) < FREUND_WEIT else Vector3.INF
		"gastbaum":  # ein kleiner Baum beim Freund, wenn er in der Nähe ist
			if ziel_baum < 0 or main.t_state[ziel_baum] != 0:
				var fg = main._player(gast_id)
				ziel_baum = main._worker_find_tree(fg.global_position if fg and fg.global_position.distance_to(lp.global_position) < 40.0 else lp.global_position)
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
			if main.holz2 == null:
				return Vector3.INF
			var kar: Dictionary = main.holz2.karren.get(main._my_id(), {})   # Update 225: genau auf die eigene Karre, in der Mitte vom Stand gab es nichts zu drücken
			var mitte: Vector3 = main.holz2.stand_pos()
			return mitte if kar.is_empty() or main._flat(kar.pos).distance_to(mitte) > 8.0 else main._flat(kar.pos)
		"lagerhaus":
			return main.station_pos.get("truhe", Vector3.INF)
		"schmiede":  # Update 201: genau auf den Amboss, sonst schwebt der Pfeil über dem Dach und man steht vor dem Waffen-Regal
			if main.schmiede2 and main.schmiede2.st:
				return main.schmiede2.st.global_transform * main.schmiede2.P_AMBOSS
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


## Nächster dicker Baum in einer offenen Zone (nur beim Zielwechsel gesucht)
func _dicker(p: Vector3) -> int:
	var c := Vector2i(floori(p.x / main.CHUNK), floori(p.z / main.CHUNK))
	var best := -1
	var bd := 1e9
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			for i in main.chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if main.t_state[i] != 0 or main.t_size[i] != 2 or main.t_zone[i] < 1 or main.t_zone[i] > main.unlocked_zone:
					continue
				var d: float = main.tree_pos(i).distance_to(p)
				if d < bd:
					bd = d
					best = i
	return best


## Lumi ist nie über oder dicht vor dir (Runde 217): nah am Ziel wartet sie dort daneben, sonst ist sie rechts von dir auf Schulterhöhe
func _lumi_fliegen(delta: float) -> void:
	var p: Vector3 = main.local_player.global_position
	var weg: Vector3 = main._flat(ziel - p) if ziel != Vector3.INF else Vector3.INF
	var want := _neben_dir()
	if weg != Vector3.INF and weg.length() < 14.0 and not weit_weg():
		var am_baum: bool = ziel_baum >= 0 and main._flat(main.tree_pos(ziel_baum)).distance_to(main._flat(ziel)) < 0.5
		var r: float = main.tree_r(ziel_baum) + 1.3 if am_baum else 1.9
		var zu: Vector3 = weg.normalized() if weg.length() > 0.5 else -main.local_player.global_basis.z
		want = Vector3(ziel.x, p.y + LUMI_H, ziel.z) + zu.cross(Vector3.UP) * r + zu * 0.4
	want.y += sin(Time.get_ticks_msec() * 0.003) * 0.12
	_fee_hin(want, delta, 3.0)


func _neben_dir() -> Vector3:
	var lp = main.local_player
	var cam := get_viewport().get_camera_3d()
	var vor := Vector3(-cam.global_basis.z.x, 0, -cam.global_basis.z.z) if cam and not lp.mob else Vector3(0, 0, -1)
	vor = vor.normalized() if vor.length() > 0.1 else Vector3(0, 0, -1)
	return lp.global_position + vor.cross(Vector3.UP) * 2.3 + vor * (3.0 if lp.first_person else 0.5) + Vector3(0, LUMI_H, 0)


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


## Der Mega-Baum steht über einen Kilometer weg: dahin führen keine Pfeile
func weit_weg() -> bool:
	return bau_k == "" and str(schritte[schritt()][2]) == "mega"


func _fertig_tick(delta: float) -> void:
	main.tut_fee.visible = true
	ziel = Vector3.INF
	_fee_hin(_ruheplatz(Time.get_ticks_msec() * 0.001), delta, 2.0)
	var tisch: bool = _schmiedet() or (main.mobile and main.touch.am_tisch())  # sie wartet, bis man fertig gespielt hat
	if talk_t > 0.0 and not tisch and main.overlay_kind == "" and not main.meld.fliegt():
		talk_t -= delta
		if talk_t <= 0.0:
			main.meld.gelesen("Lumi", tr(gesagt))
	elif talk_t <= 0.0 and not warten.is_empty() and main.overlay_kind == "":
		sagen(warten.pop_front())
	if main.mobile and not tisch and gelesen() and talk_t < 4.0 and not main.interact.ziel.is_empty():
		talk_t = 0.0  # Handy: Sprechblasen und Hinweise der Leute lägen sonst unter Lumis Tafel
	tafel.visible = talk_t > 0.0 and main.overlay_kind == "" and not tisch


# ================================================================ Lehrling

func _lehr_modus() -> String:
	if fertig():
		return "pult"
	return str(schritte[schritt()][4])


func _lehr_tick(delta: float) -> void:
	lehr.visible = not main.film.an  # Opas Szene: sonst steht er vor der Kamera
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
	var folge := p + fwd * 1.2 - rechts * 2.6  # Runde 217: seitlich vor dir. Schräg hinter dir stand er genau vor der Kamera
	match modus:
		"hacken":
			l_baum_t -= delta
			var zk: String = schritte[schritt()][2] if not fertig() else ""
			if zk in ["baum", "dick", "gastbaum"] and ziel_baum >= 0:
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
			stand = p + rechts * 2.8 + fwd * 1.2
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
	var sack: MeshInstance3D = lt.sack
	sack.visible = pose == "trag"
	if sack.visible and sack.mesh == null and not headless:
		sack.mesh = main.funktionen.stimmung.sack._sack()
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


## Lehrling wirft einen Stamm aus dem Sack in die Mühle (nur Anzeige)
func _lehr_wurf(m: Vector3) -> void:
	if headless:
		return
	var l := MeshInstance3D.new()
	l.mesh = main.log_mesh
	l.material_override = main.log_mat
	main.add_child(l)
	var a: Vector3 = (lt.sack as Node3D).global_position + Vector3(0, 0.5, 0)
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
		main.play_sfx("kiste", z, -14.0, 0.9))


# ================================================================ Tipps-Pult und Buch

func _pult_tick(delta: float) -> void:
	var lp = main.local_player
	var nah: bool = main._flat(lp.global_position).distance_to(main._flat(pult.global_position)) < 5.0 or aktiv
	deckel.rotation.z = lerp_angle(deckel.rotation.z, PI * 0.93 if nah else 0.0, minf(1.0, delta * 4.0))
	if _schaut(3.5) and main.stationen:
		main.stationen.fremd = [pult.global_transform * Vector3(-0.9, 1.5, 0), main.icon_tex("st_truhe"),
			"[b]Buch mit Tipps[/b]\nAlles zum Nachlesen, nach Kapiteln.\n[color=#2f7a1f][E] lesen[/color]"]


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
	return "[E] Buch mit Tipps lesen"


func use(_t: Array) -> void:
	oeffnen()


func oeffnen() -> void:
	if main.overlay_kind != "" or main.local_player == null:
		return
	main.open_overlay("tippbuch")
	aktiv = true
	_buch_bauen()
	main.play_sfx("papier", null, -8.0, 0.8)


func _seiten() -> void:
	var pro := 2 if main.mobile else PRO_SEITE
	seiten = [{"inhalt": true}]
	kap_seite = {}
	var kaps: Array = buch
	for k in kaps.size():
		kap_seite[k] = seiten.size()
		var tipps: Array = kaps[k]
		var j := 0
		while j < tipps.size():
			seiten.append({"kap": k, "tipps": tipps.slice(j, j + pro), "erste": j == 0})
			j += pro


func max_spread() -> int:
	return (seiten.size() - 1) / auf_einmal()


## Handy: eine große Seite, sonst zwei
func auf_einmal() -> int:
	return 1 if main.mobile else 2


func _buch_bauen() -> void:
	_buch_weg()
	_seiten()
	if main.mobile:
		_handy_bauen()
		return
	var p = main.local_player
	p.model.visible = false
	p.view_pivot.visible = false
	halter = Node3D.new()
	p.cam.add_child(halter)
	halter.position = Vector3(0, -0.5, -0.52)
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
	halter.create_tween().tween_property(halter, "position:y", main.funktionen.natur.buch.einpassen(halter), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _vp() -> SubViewport:
	return main.funktionen.natur.buch._vp()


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


func _fett() -> Font:
	return main.guistil.fett() if main.mobile else main.funktionen.natur.buch.schrift_fett


## Runde Schrift wie in den Fenstern, scharf in der Größe des Buchs
func _buch_theme() -> Theme:
	var th := Theme.new()
	th.default_font = main.funktionen.natur.buch.schrift
	return th


func _seite_bauen(vp: SubViewport, i: int) -> void:
	for c in vp.get_children():
		c.queue_free()
	var bg := Panel.new()
	bg.size = SEITE
	bg.theme = _buch_theme()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.91, 0.76)
	sb.border_color = Color(0.72, 0.58, 0.36)
	sb.set_border_width_all(3)
	bg.add_theme_stylebox_override("panel", sb)
	vp.add_child(bg)
	var falz := ColorRect.new()  # Schatten am Buchrücken
	falz.color = Color(0.35, 0.22, 0.1, 0.16)
	falz.size = Vector2(22, SEITE.y)
	falz.position.x = SEITE.x - 22 if i % 2 == 0 else 0
	bg.add_child(falz)
	var vb := VBoxContainer.new()
	vb.position = Vector2(48, 40)
	vb.size = Vector2(SEITE.x - 96, SEITE.y - 100)
	vb.add_theme_constant_override("separation", 12)
	bg.add_child(vb)
	var nr := Label.new()
	nr.text = "- %d -" % (i + 1) if i < seiten.size() else ""
	nr.add_theme_color_override("font_color", Color(0.38, 0.26, 0.13))
	nr.add_theme_font_size_override("font_size", 20)
	nr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nr.position = Vector2(0, SEITE.y - 52)
	nr.size = Vector2(SEITE.x, 30)
	bg.add_child(nr)
	_inhalt(vb, i)


func _inhalt(vb: VBoxContainer, i: int) -> void:
	if i >= seiten.size():
		var luft := _lbl(vb, "", 20, Color.BLACK)
		luft.custom_minimum_size.y = 260
		_lbl(vb, "~ Ende ~", 34, Color(0.55, 0.4, 0.2), true, true)
		_lbl(vb, "Lumi schreibt weiter,\nwenn es Neues gibt.", 22, Color(0.38, 0.26, 0.13), false, true)
		return
	var s: Dictionary = seiten[i]
	if s.has("inhalt"):
		_lbl(vb, "Buch mit Tipps", 52, Color(0.45, 0.16, 0.1), true, true)
		_lbl(vb, "aufgeschrieben von Lumi", 22, Color(0.38, 0.26, 0.13), false, true)
		_linie(vb)
		for k in kap_seite:
			var h := HBoxContainer.new()
			vb.add_child(h)
			var a := _lbl(h, "%d.  %s" % [k + 1, kapitel[mini(k, kapitel.size() - 1)]], 28, main.guistil.INK_KNOPF, true)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_lbl(h, "Seite %d" % (int(kap_seite[k]) + 1), 22, Color(0.38, 0.26, 0.13)).autowrap_mode = TextServer.AUTOWRAP_OFF  # sonst ein Buchstabe pro Zeile
		_lbl(vb, "", 10, Color.BLACK)
		_lbl(vb, "Blättern: A / D, Mausrad\noder die Knöpfe unten.", 22, Color(0.26, 0.4, 0.22), false, true)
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
		var kl := _lbl(vb, "", 38 if main.mobile else 30, Color(0.17, 0.37, 0.15), true)
		kl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		kl.text = kopf.replace("[", "").replace("]", "")
		var r := RichTextLabel.new()
		r.bbcode_enabled = true
		r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # _tut_bbcode übersetzt schon
		r.fit_content = true
		r.scroll_active = false
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for gr in ["normal_font_size", "bold_font_size"]:
			r.add_theme_font_size_override(gr, 30 if main.mobile else 25)
		r.add_theme_color_override("default_color", main.guistil.INK_KNOPF)
		if main.font_bold:
			r.add_theme_font_override("bold_font", _fett())
		r.text = main._tut_bbcode(str(tp[1]))
		if WO.has(tp[0]):
			r.text += " [color=#8a5a1e]%s[/color]" % main.LP.wo(WO[tp[0]])
		vb.add_child(r)


## Update 178: Am Handy war das Buch halb so breit wie der Bildschirm und kaum zu lesen. Dort ist es jetzt eine einzige große Seite.
func _handy_bauen() -> void:
	var u: Vector2 = main.ui_root.size
	layer = CanvasLayer.new()
	layer.layer = 20
	main.add_child(layer)
	handy_blatt = Panel.new()
	handy_blatt.position = Vector2(HANDY_LINKS, 12)  # links steht der Zurück-Knopf
	handy_blatt.size = Vector2(u.x - HANDY_LINKS - 14.0, u.y - 12.0 - HANDY_LEISTE)
	handy_blatt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.91, 0.76)
	sb.border_color = Color(0.5, 0.12, 0.1)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(10)
	handy_blatt.add_theme_stylebox_override("panel", sb)
	handy_blatt.theme = main.overlay.theme  # runde Schrift wie in den Fenstern
	main.im_rand(layer).add_child(handy_blatt)
	var box: HBoxContainer = main.guistil.fuss(layer)
	handy_fuss = box.get_parent()
	for k in [["<  Zurück", func(): blaettern(-1)], ["Inhalt", func(): blaettern(-spread)], ["Weiter  >", func(): blaettern(1)], ["Schließen  [E]", func(): main.open_overlay("")]]:
		(main._btn(box, k[0], true, k[1]) as Button).custom_minimum_size = Vector2(180, 56)
	spread = clampi(spread, 0, max_spread())
	_handy_seite()


func _handy_seite() -> void:
	for c in handy_blatt.get_children():
		c.queue_free()
	var vb := VBoxContainer.new()
	vb.position = Vector2(34, 18)
	vb.size = handy_blatt.size - Vector2(68, 36)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 10)
	handy_blatt.add_child(vb)
	handy_vb = vb
	if not seiten[spread].has("inhalt"):
		_inhalt(vb, spread)
		var nr := _lbl(vb, "- %d -" % (spread + 1), 24, Color(0.4, 0.28, 0.14), false, true)
		nr.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		for c in vb.find_children("*", "Control", true, false):
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	_lbl(vb, "Buch mit Tipps", 50, Color(0.45, 0.16, 0.1), true, true)
	_lbl(vb, "Tipp ein Kapitel an.", 28, Color(0.4, 0.28, 0.14), false, true)
	_linie(vb)
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for a in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(a, 14)
	g.theme = main.overlay.theme
	vb.add_child(g)
	for k in kap_seite:
		var b: Button = main._btn(g, kapitel[mini(k, kapitel.size() - 1)], true, func(): springe(k))
		b.add_theme_font_size_override("font_size", 28)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _lbl(parent: Node, txt: String, size: int, col: Color, fett := false, mitte := false) -> Label:
	var l := Label.new()
	if mitte:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if fett and main.font_bold:
		l.add_theme_font_override("font", _fett())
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
		blaettern(int(kap_seite[k]) / auf_einmal() - spread)


func blaettern(d: int) -> void:
	var neu := clampi(spread + d, 0, max_spread())
	if neu == spread or flip or (vp_l == null and handy_blatt == null):
		return
	main.play_sfx("papier", null, -6.0, 1.0)
	if handy_blatt:
		spread = neu
		_handy_seite()
		return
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


## Die Seite endet immer über der Knopfleiste, auch bei großer Anzeige. Reicht der Platz nicht, wird der Inhalt kleiner
func _handy_passen() -> void:
	handy_blatt.size.y = handy_fuss.position.y + handy_fuss.size.y * (1.0 - handy_fuss.scale.y) - 10.0 - handy_blatt.position.y
	var platz := handy_blatt.size - Vector2(68, 36)
	var k := minf(1.0, platz.y / handy_vb.get_combined_minimum_size().y)
	handy_vb.scale = Vector2.ONE * k
	handy_vb.size = platz / k


func _buch_tick() -> void:
	if main.overlay_kind != "tippbuch":
		_buch_zu()
		return
	if handy_blatt:
		_handy_passen()
	if layer and handy_blatt == null:  # aktuelles Kapitel im Knopf markieren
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
	if handy_blatt:  # die Knopfleiste hängt mit daran
		layer.queue_free()
		layer = null
		handy_blatt = null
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
	if tafel_text and tafel_text.custom_minimum_size.x < 300.0:
		f.append("Lumis Tafel hat keine feste Textbreite, sie wird haushoch")
	var bed_ok := ["felled", "carry", "dick", "opa", "sold", "tool", "store", "ausbau", "inv", "werte", "karre", "hebel", "upgbaum", "bauen", "nah", "zeit", "laufen", "rennen", "schauen", "sicht", "freund"]
	for d in GAST_SCHRITTE:
		if d[1].split(" ", false).size() > 12 or not d[3] in bed_ok:
			f.append("gast " + d[1])
	for i in n():
		var d: Array = schritte[i]
		var woerter := str(d[1]).split(" ", false).size()
		if woerter > 12:
			f.append("satz%d=%d" % [i, woerter])
		if not str(d[3]) in bed_ok:
			f.append("bed%d" % i)
		if not str(d[2]) in ["", "baum", "dick", "stamm", "meinbaum"] and ziel_pos(str(d[2])) == Vector3.INF:
			f.append("ziel%d %s" % [i, d[2]])
		if d.size() > 5 and not str(d[5]) in ["fund", "werte", "juwel", "helfer", "geld", "zone2", "zone3", "spaeter"] and not main.baustellen.BAU.has(d[5]):
			f.append("auslöser%d" % i)
	var saetze := []
	for k in FRECH:
		saetze.append_array(FRECH[k])
	for z in saetze:
		if str(z).split(" ", false).size() > 12:
			f.append("frech " + z)
	if basis < 7 or basis >= n():
		f.append("basis %d" % basis)
	var text := str(buch)
	for w in ["Holzhof", "Hebel", "viele Wege", "Mein Baum", "Kristalle", "Talent", "Werkbank", "Rucksack", "Bewerberbank", "Fließbänder", "Schubkarre", "Baumeister", "Runen"]:
		if not w in text:
			f.append("buch ohne " + w)
	if pult == null or main._flat(pult.global_position).distance_to(main._flat(main.FIRE_POS)) > 32.0:
		f.append("pult")
	if lt.size() != 8:
		f.append("lehrling %d" % lt.size())
	var alt: int = main.cfg.tut
	var alt_g: Array = main.cfg.tutg
	main.cfg.tutg = []
	setze(0)
	main.tut_flags["felled"] = true
	if not _erfuellt("felled", "baum") or will_e():
		f.append("schritt0")
	var phase: String = main.anfang.phase
	main.anfang.phase = "film"
	if not main.meld.verdeckt():
		f.append("meldungen laufen in der Anfangs-Szene ungesehen durch")
	main.anfang.phase = phase
	var alt_c: int = main.carry.get(main._my_id(), 0)
	var alt_d: Dictionary = main.drops
	main.drops = {}
	main.carry[main._my_id()] = 0
	if _ohne_holz("carry") != _nr("felled") or _ohne_holz("sold") != _nr("carry"):
		f.append("Einführung ohne Holz hängt")
	main.carry[main._my_id()] = 1
	if _ohne_holz("sold") != -1:
		f.append("Einführung geht trotz Holz zurück")
	main.carry[main._my_id()] = alt_c
	main.drops = alt_d
	var ti := schritte.find_custom(func(x): return x[3] == "tool")
	var alt_w := [main.money, main.tool_level, bau_k]
	setze(ti)
	bau_k = ""
	main.tool_level = 0
	main.money = main.tool_price() - 1.0
	if not arm() or not main.hud2.quests._lumi(self).is_empty() or main.hud2.quests.sparen().get("ort", "") != "Schmiede":
		f.append("Lumi schickt ohne Geld an den Amboss")
	main.money += 1.0
	if arm() or main.hud2.quests._lumi(self).is_empty():
		f.append("Lumi schickt mit Geld nicht an den Amboss")
	main.money = alt_w[0]
	main.tool_level = alt_w[1]
	bau_k = alt_w[2]
	setze(basis - 1)
	step_t = 0.0
	weiter = true
	if not _erfuellt("zeit", ""):
		f.append("letzter Schritt")
	weiter = false
	_geschafft(basis - 1)
	if not fertig() or int(main.cfg.tut) != FERTIG:
		f.append("fertig")
	ruhe_t = 0.0
	alles = true
	_hinweis_suchen(0.1)
	if hinweis != basis or fertig():
		f.append("hinweis %d" % hinweis)
	var satz_b := _satz()
	_geschafft(basis)
	if tafel:  # Update 224: nicht aus Versehen weg, und [F4] holt ihn wieder
		tafel.visible = true
		nochmal()
		if letzter != satz_b or talk_t != TALK_S or tafel_text.text != main._tut_bbcode(satz_b):
			f.append("letzter Satz kommt nicht wieder")
		if not reden() or not reden() or tafel_text.visible_ratio < 1.0:
			f.append("Lumis Satz ist mit zwei Drückern weg")
		lese_t = 99.0
		if reden():
			f.append("Lumis Satz geht nach dem Lesen nicht weiter")
		talk_t = 0.0
	ruhe_t = 0.0
	_hinweis_suchen(0.1)
	if hinweis != basis + 1:
		f.append("hinweis kommt doppelt")
	ueberspringen()
	if not fertig() or main.cfg.tutg.size() != 2:
		f.append("hinweis überspringen")
	alles = false
	for k in ["fund", "werte", "juwel", "helfer", "geld", "zone2", "zone3", "spaeter", "lager"]:
		_dran(k)
	main.cfg.tut = alt
	main.cfg.tutg = alt_g
	hinweis = -1
	shown = -1
	f.append_array(main.anfang.selbsttest())
	main.tut_flags.erase("felled")
	if main.local_player and main.ui_root:
		main.open_overlay("")
		oeffnen()
		if not aktiv or (vp_l == null and handy_blatt == null) or main.overlay_kind != "tippbuch" or seiten.size() <= buch.size():
			f.append("buch auf")
		blaettern(1)
		if spread != 1:
			f.append("blättern %d" % spread)
		springe(4)
		if spread != int(kap_seite[4]) / auf_einmal():
			f.append("kapitel %d" % spread)
		if handy_blatt:  # jede Seite muss ganz auf das Blatt passen
			handy_blatt.size.x = 1062.0  # kleinstes Handy-Bild (16:9); ohne Bildschirm ist das Fenster winzig
			var leiste := func(oben: float) -> void: handy_fuss.position.y = oben - handy_fuss.size.y * (1.0 - handy_fuss.scale.y)
			for i in seiten.size():
				leiste.call(handy_blatt.position.y + 569.0)
				spread = i
				_handy_seite()
				for t in 3:
					await main.get_tree().process_frame
				var vb: Control = handy_blatt.get_child(handy_blatt.get_child_count() - 1)
				if vb.get_combined_minimum_size().y > handy_blatt.size.y - 36.0:
					f.append("tipps-buch: Seite %d ist %d zu hoch" % [i + 1, vb.get_combined_minimum_size().y - handy_blatt.size.y + 36.0])
				leiste.call(handy_blatt.position.y + 400.0)  # größte Anzeige: kleiner statt unter der Leiste
				_handy_passen()
				if handy_blatt.size.y != 390.0 or vb.get_combined_minimum_size().y * vb.scale.y > 355.0:
					f.append("tipps-buch: Seite %d liegt unter der Leiste" % [i + 1])
		for tp in WO:
			if not main.LP.PLAN.has(WO[tp]) or not buch.any(func(kp): return kp.any(func(t): return t[0] == tp)):
				f.append("tipps-buch: Ort von %s fehlt" % tp)
		main.open_overlay("")
		_buch_tick()
		if aktiv or halter != null:
			f.append("buch zu")
	return f


## Kontrollbild-Posen (--u108tut)
func posen() -> Array:
	var out := []
	out.append(["tut_lumi_station", func():
		setze(_nr("nah"))
		var hn: Node3D = main.holzhof.node
		main._pose(hn.global_transform * Vector3(0.5, 0.5, -8.5), hn.global_position + Vector3(0, 3.5, 0), 0.15)
		await get_tree().create_timer(3.0).timeout])
	out.append(["tut_pfeil", func():
		setze(_nr("sold"))
		var m: Vector3 = main.station_pos.muehle
		var p: Vector3 = main.st_ort("muehle", Vector3(4, 0.5, -22.0))
		main._pose(p, m + Vector3(0, 2.0, 0), -0.12)
		await get_tree().create_timer(3.0).timeout])
	out.append(["tut_lehrling", func():
		setze(_nr("felled"))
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
