extends Node
## Update 178: alle Tipps an einem Ort. Seit Update 84 war das Feld dafür unsichtbar, 122 Tipps sah nie jemand.
## Beim Laden steht einer da, im Spiel kommt höchstens alle sechs Minuten einer als kleine Meldung, wenn sonst nichts los ist.
## Gezeigt wird nur, was schon geht: Schlüssel = Zone (Zahl) oder Gebäude aus baustellen.BAU (erst wenn es steht).

const PAUSE := 360.0
const RUHE := 12.0          # so lange muss vorher alles still sein
const TIPPS := {
	1: [   # Update 224: nur, was es am ersten Tag schon gibt
		"Tipp: Die erste Hecke schlagt ihr in drei Stücken auf. Nach jedem Stück geht das Tor ein bisschen weiter auf.",
		"Tipp: Auf den Wiesen stehen bunte Sprungpilze. Drauflaufen = hoch fliegen!",
		"Psst... im Dschungel sind 10 Gummienten versteckt (%d gefunden). Hör aufs Quaken!",
		"Tipp: Willst du ein Foto machen? Drück [P], dann holst du die alte Kamera raus.",
		"Tipp: Unten in der Leiste liegen Axt, Waffe und Sachen. Zahl drücken oder Mausrad drehen, dann Linksklick.",
		"Tipp: Im Rucksack auf eine Sache zeigen und eine Zahl von 3 bis 9 drücken: schon liegt sie in der Leiste.",
		"Tipp: Jede Axt wird erst veredelt, danach schmiedest du eine ganz neue. Der Schaden springt jedes Mal deutlich hoch.",
		"Tipp: [M] öffnet die große Weltkarte. Mausrad zoomt: erst Zonen und Orte, dann jeder Baum, ganz nah jedes Gebäude im Camp mit Namen. Kompass und Maßstab zeigen dir Richtung und Entfernung.",
		"Tipp: Drück dreimal [E] an einem Stumpf, dann gräbst du ihn aus. Darunter wohnt manchmal jemand.",
		"Tipp: Opas allererster Stumpf steht in Zone 1 neben einem Waldweg. Da steckt noch etwas drin!",
		"Tipp: Hängt eine Kiste in einer Baumkrone? Fäll den Baum, dann fällt sie runter!",
		"Tipp: In Laubhaufen liegt manchmal etwas. Einfach durchlaufen!",
		"Tipp: Kommt ein Update, musst du das Spiel nicht schließen. Esc drücken und \"Jetzt updaten\" wählen!",
		"Tipp: Mit [C] gedrückt halten zoomst du wie mit einem Fernglas. Mausrad ändert die Stärke.",
		"Tipp: Schau ein Ding an. Goldener Rand: [E] geht. Grauer Rand: geht gerade nicht, der Grund steht darüber.",
		"Tipp: [Tab] öffnet deinen Rucksack: Sache anklicken = benutzen, Rechtsklick = verkaufen. Was du essen kannst, hängt am Gürtel.",
		"Tipp: Drück auf der Holztafel bei Verbessern auf einen Eintrag, dann zeigen dir gelbe Pfeile den Weg dorthin.",
		"Tipp: Im Rucksackfenster gibt es ein Sammelbuch. Fehlt dir etwas, dann steht dort, wo du suchen musst.",
		"Tipp: [O] zeigt deine Werte, [L] deine Aufgaben. Noch mal drücken macht das Fenster wieder zu.",
		"Tipp: Unter Aufgaben [L] steht alles, was gerade zu tun ist, und was im Camp auf dich wartet. Den Lohn für euer Ziel für heute bekommt ihr sofort.",
		"Tipp: Jeder gefällte Baum gibt Erfahrung fürs Holzfällerlevel (bis 50). Ein wenig gibt es jeden Tag auch für Lieder, Fische, Hilfe und Entdeckungen. Jede neue Zone braucht ein Level, Zone 2 ab Level 2, Zone 10 ab Level 18.",
		"Tipp: Hack ohne Pause, dann wächst die Combo. Ab 10, 25 und 50 Treffern haust du +10, +20 und +35 % fester zu, und die Axt glüht.",
		"Tipp: Holz hat Güte: rissig, normal, schön, prächtig. Scharfe Axt, Schläge im Takt und alte Bäume geben schöneres Holz, das mehr bringt.",
		"Tipp: [Q] wirft einen Stamm aus dem Rucksack nach vorn, halten wirft mehrere. Freunde können sie aufheben!",
		"Tipp: Die kleine Karte unten rechts zeigt Wege, Stationen und deine Freunde. [M] macht sie groß, in den Einstellungen kannst du sie abschalten.",
		"Tipp: Unter Einstellungen, Klang kannst du jeden Klang einzeln anhören und leiser stellen oder ganz ausschalten.",
		"Tipp: Hör auf deine Schritte. Im Camp klingt Erde, auf dem Steg Holz und in der Höhle Stein.",
		"Tipp: Baumkisten fallen mit dem Baum und bleiben liegen. Die Farbe am Beschlag zeigt, wie selten sie ist. Verschlossene brauchen einen Schlüssel aus Laub, Erz oder Holzkisten.",
		"Tipp: Schau mal in die Baumkronen: manche Bäume blühen rosa oder tragen orange Früchte. Bei Gewitter schüttelt der Sturm den ganzen Wald!",
		"Tipp: Schau einen Baum an und drück [E]: du ritzt deinen Namen in die Rinde. Wer den Baum fällt, kriegt doppeltes Holzgeld.",
		"Tipp: Rucksack voll? Lauf gegen Stämme am Boden und kick sie weg!",
		"Tipp: Freund platt oder festgesteckt? Stell dich hin und drück [E]: rausziehen! Sonst kannst du ihn sanft schubsen.",
		"Tipp: Opa Ewald sitzt am Lagerfeuer. Er erzählt die Dschungelsage, gibt Aufträge und nachts Lagerfeuergeschichten.",
		"Psst... auf den Wiesen wachsen Pilzringe. Stell dich in die Mitte: Feenkraft, +5 % Schaden für 3 Minuten!",
		"Tipp: An Feiertagen (Advent, Weihnachten, Silvester, Halloween, Spielgeburtstag) gibt es Deko, Geschenke und mehr Geld.",
		"Psst... dein Bart wächst, während du spielst. Nach 6 Stunden ist er richtig lang!",
		"Tipp: F3 zeigt die wichtigsten Tasten, F1 blendet alle Anzeigen aus. [V] wechselt die Ansicht: durch deine Augen oder von hinten. Mit dem Mausrad zoomst du die Kamera. Farbfilter und Vorlesen gibt es in den Einstellungen unter Komfort.",
	],
	"erfinder": [
		"Tipp: In der Baumeisterhütte steht für jede Station ein Modelltisch. Schau ihn an und drück [E], dann baut der Baumeister die Station größer.",
		"Tipp: Jede Station wächst mit ihren Sternen: neue Anbauten, höhere Dächer und am Ende ein Turm. Das Modell auf dem Tisch in der Baumeisterhütte wächst mit.",
	],
	"lager": [
		"Tipp: Für viele Ausbauten brauchst du auch Holz im Lager. Trag Stämme in den Kreis vor dem Holzlager, die Zielkarte sagt dir, wie viel noch fehlt.",
		"Tipp: Neben dem Holzlager steht das Regal Rohstoffe. Räum Harz, Erze und Juwelen ein: Amboss und Zwergenschmiede nehmen von dort, was dir fehlt.",
		"Tipp: Vorn im Holzlager steht deine Schubkarre. Schieb sie durch den Wald, Stämme hüpfen von selbst rein. Aber nicht zu schnell um die Kurven!",
		"Tipp: Ist die Schubkarre oft voll? Im Fenster vom Holzlager baust du sie in 4 Stufen größer. Das gilt für die Karren vom ganzen Team.",
		"Tipp: Lässt du Harz, Erze oder Juwelen liegen, tragen freie Helfer sie nach einer Weile ins Regal Rohstoffe.",
	],
	"muehle": [
		"Tipp: Die Sägemühle wächst mit ihrer Stufe: größeres Sägeblatt, große Schutzhaube und ein zweites Wasserrad.",
		"Tipp: Der Holzturm bei der Werkstatt: Jeder Stamm darauf gibt +5 % beim Verkauf. Ab 10 Stämmen kann er umkippen. Wie hoch traust du dich?",
	],
	"schmiede": [
		"Tipp: Am Axtständer bei der Werkstatt nimmst du eine Axt in die Hand, verbesserst sie im Takt, schmiedest sie um oder zerlegst sie zu Axtsplittern.",
		"Tipp: Beile sind schnell, Spalter langsam und wuchtig. Eine Axt aus einer höheren Zone macht deine Bäume viel weicher.",
		"Tipp: Am Amboss machst du die Axt besser: erst Veredeln, dann schmiedest du eine ganz neue Axt. Dabei im Takt hämmern gibt Geld zurück!",
		"Tipp: In der Schmiede gibt es die Axtsammlung: 20 Äxte zum Schmieden und Finden. Jede Axt an der Wand gibt dem Team +1 % Schaden!",
		"Tipp: Schmieden im Takt: Triff das grüne Feld genau, dann wird die Axt Meisterhaft. Bossbäume lassen manchmal seltene Äxte fallen.",
		"Tipp: Am Übungsstamm bei der Schmiede hackt dein Werkzeug gegen das nächste. So siehst du vor dem Kauf, was es bringt.",
	],
	"werkstatt": [
		"Tipp: Schau an der Werkbank auf die Sachen auf der Bank: mit [E] baust du Spaltkeil, Rindensandalen oder Affenscheuche aus Holz aus dem Lager.",
		"Tipp: An der Werkbank wartet ein großes Projekt: Werkzeugwand, dann Schnitzbank, dann Holzkran. Jedes fertige Projekt gibt dem ganzen Team einen Bonus.",
	],
	2: [
		"Tipp: Jedes 5. Upgrade-Level und jede neue Zone schenken dir eine Glückskarte. Keine Zeit? Sie wartet im Rucksack, bis du sie ziehst.",
		"Tipp: Spricht dich jemand mit [E] in der Sprechblase an? Mach mit! High Five gibt Geld, Geschenke gibt es auch.",
		"Tipp: Schau einen Musiker am Lagerfeuer an und drück [E], dann macht er Pause oder spielt wieder mit.",
		"Tipp: Wer das Schwert aus dem Stein zieht, haut damit Affen dreimal so fest. Die Stämme auf deinem Rücken haben die Farbe ihres Baums.",
		"Tipp: [Z] holt die Holztafel raus: Preise, Helfer rufen, Affenkurier fürs Holz und der Heimweg. Damit musst du weniger rennen.",
		"Tipp: Äxte gibt es in fünf Seltenheiten: Gewöhnlich, Gut, Selten, Episch und Legendär. Jede hat eigene Eigenschaften wie Funken, Wucht oder Glück.",
		"Tipp: Vom Lagerfeuer gehen vier Straßen ab, die Ringgasse verbindet sie. Es gibt vier Viertel: Handwerk, Handel, Wohnen und Spaß. Vor jedem Gebäude steht ein Holzschild.",
		"Tipp: Am Camprand hat jeder sein eigenes Grundstück. Lade Stämme am Holzstapel ab und bau am Schild dein Haus aus: Zelt, Hütte, Blockhaus.",
		"Tipp: In deinem Forst neben dem Haus pflanzt du Setzlinge. Sie wachsen nur, wenn die Erde nass ist: Kanne am Wasserfass füllen und gießen!",
		"Tipp: Ein Prachtbaum aus dem eigenen Forst gibt das beste Holz. Ein Zaun lässt die Bäume 50 % schneller wachsen.",
		"Tipp: In jeder Zone steht ein Musikant neben einem Trampelpfad. Hör kurz zu, dann steht sein Lied im Liederbuch. Findest du alle 25?",
		"Tipp: Am Camprand baut das ganze Team den Aussichtsturm. [E] an der Bautafel liefert Stämme und Holzkohle. Jeder fertige Abschnitt gibt für immer +1 % Holzwert.",
		"Tipp: Schon ab dem 1. Stockwerk kletterst du mit [E] auf den Aussichtsturm. Oben siehst du die Fahnen der Zonen, die ihr schon kennt.",
		"Tipp: [X] wirft die Axt, sie bleibt im Stamm stecken. Nochmal [X]: sie fliegt zurück und trifft unterwegs noch mehr Bäume!",
		"Tipp: Triffst du mit der Band fast alles, wird die Bahn voller. Dann gibt es auch mehr Trinkgeld.",
		"Tipp: Spielt ihr zu dritt oder mehr in der Band, darf bei jeder goldenen Stelle einer danebenhauen. Der Bandzauber klappt trotzdem.",
		"Tipp: Fritz und seine Band lernen mit der Zeit 55 Lieder. Das erste kennst du schon aus dem Startmenü.",
		"Tipp: Eigene MP3s ins Spielfenster ziehen und am Radio abspielen: alle Freunde hören mit.",
		"Tipp: Jeder Spieler hat im Camp seinen eigenen Baum. Jedes Upgrade, das du kaufst, lässt dort einen Kristall wachsen.",
		"Tipp: Dicke Bäume lassen manchmal einen Riesenstamm fallen. Allein schleppst du ihn langsam, zu zweit geht es schnell und gibt 25 % mehr.",
		"Psst... nachts leuchten Glühwürmchenschwärme ums Camp. Fang sie ins Glas: jedes Glas am Lagerfeuer gibt nachts +1 % Geld.",
		"Tipp: Geschenke ([T] Team) landen verpackt unterm Geschenkebaum. Dort gibt es auch jeden Tag ein Tagesgeschenk für dich!",
		"Tipp: Im Teamfenster [T] kannst du handeln, Freunden zuschauen und die Statistik vergleichen.",
		"Tipp: Abends am Lagerfeuer hinsetzen ([E] zwischen den Sitzstämmen). Stockbrot rösten, Feierabend machen: am nächsten Tag gibt es mehr Geld fürs Team.",
		"Tipp: Opas Axt wächst mit dir. Frag Opa am Lagerfeuer, was er für die nächste Stufe braucht.",
		"Tipp: Vor der Bühne leuchtet ein Platz. Stell dich drauf, such dir ein Instrument aus, und schon spielst du mit der Band im Nachtdschungel!",
		"Tipp: Kichert es im Gebüsch? Das ist Gnom Gustav. Renn ihm hinterher (Sprinten)!",
		"Tipp: Liegt nach dem Fällen ein Stamm mit roten Bändern da? [E] am Ende hakt das Maßband ein, am anderen Ende liest du ab. Die Rekorde hängen im Camp.",
		"Tipp: An deinem Upgrade-Baum siehst du alles auf einen Blick: Leuchtfrucht = gekauft, offene Blüte = kaufbar, grüne Knospe = noch zu.",
		"Tipp: Am Affenstand im Viertel Handel gibt es Krachmacher, Bambusspritze und Bananenköder. Taste N nimmt sie in die Hand, Rechtsklick benutzt sie.",
		"Tipp: Ein Bananenköder lockt die Affen weg vom Holz. Wer gerade Holz geklaut hat, lässt es für die Bananen fallen!",
		"Tipp: Rollt ein Ferkel deinen Stamm davon oder pickt ein Tukan Späne vom Rucksack? Krachmacher, Spritze oder Bananenköder vom Affenstand helfen!",
		"Tipp: Im Kapistall kaufst du dein Reittier Kapi. Mit einer Banane am Trog wird es satt und läuft schneller. Den Stall kann man 4 Stufen ausbauen.",
		"Tipp: Ritz deinen Namen zu dem eines Freundes dazu: Das gibt ein Herz, bis x3,5 Holzgeld und Herzkraft beim Fällen. Die Ritztafel am Feuer sammelt alle Erinnerungsbäume.",
		"Tipp: Bei einer Böe fallen Bäume 30 % schneller und das Windrad an der Sägemühle gibt +25 % beim Verkaufen. Die Wetterfahne zeigt es an.",
		"Tipp: Bank, Zaun, Ausguck, Brücke, Treppe ([B]) werden zuerst eine Baustelle. Bring Stämme im Rucksack hin und bau sie mit [E] ein.",
		"Tipp: Mit [B] bauen: zeig auf eine Plattform oder Wand, dann baust du oben drauf weiter. Treppen und Leitern führen hoch.",
		"Tipp: Bau dir ein Zelt und drück [E]: dann ist es DEIN Zelt. Hängematte und Nickerchen geben mehr Schaden.",
		"Psst... an jeder geheimen Lichtung steht eine Puzzletruhe mit Runenrädern. Drin: Geld, ein Juwel und Harz!",
		"Tipp: Die Laternen am Waldweg zeigen, wie weit ihr seid. Jede freie Zone zündet eine an. Am Ende wartet der Mega-Baum.",
		"Tipp: Im Bau-Modus [B] gibt es Fließbänder: Klick für Klick ziehst du ein Band vom Waldweg bis zur Sägemühle. Die Stämme fahren von selbst hin.",
		"Tipp: Stell einen Trichter an den Anfang eines Bandes. Rucksack oder Schubkarre reinkippen und das Band erledigt den Rest.",
		"Tipp: Helfer schieben ihr Holz mit grünen Schubkarren zum nächsten Trichter, wenn der näher ist als die Sägemühle.",
		"Tipp: Endet ein Band an der Lagerhalle oder einem Regal, landen die Stämme im Holzlager. Eine Lagerhalle fasst 120 Stämme mehr.",
		"Psst... auf jeder geheimen Lichtung ist eine Höhlenmalerei. Sie verrät, wo ein Schatz vergraben ist (X im Boden)!",
		"Tipp: Jede dritte Nacht ist Vollmond: +10 % Geld bis zum Morgen. Bei Nebel zahlt der Händler sogar 30 % mehr.",
		"Tipp: Auf dem Festplatz (südöstlich vom Camp, am Rundweg) gibt es Axtwerfen, eine Schnitzbank und die Holzbörse.",
		"Tipp: Manchmal kommt Händler Mo vorbei (lila Punkt auf der Karte). Er hat seltene Sachen, aber nur 4 Minuten!",
		"Tipp: In jeder neuen Zone werden alle Preise und Holzwerte kleiner. Euer gespartes Geld ist dort also mehr wert.",
		"Psst... jede zweite Nacht ist Nachtmarkt mit Laternen auf dem Festplatz. Ronnys Cousins verkaufen Tee, Sternstaub und Wunderkisten.",
	],
	"altar": [
		"Tipp: Am Steinaltar siehst du, wie viel noch bis zum nächsten goldenen Sägeblatt fehlt. Jedes Blatt kreist dort für immer um den Altar.",
		"Tipp: Neben dem Steinaltar steht der Talentbaum. Jedes goldene Sägeblatt aus einer neuen Runde ist dort ein Punkt.",
	],
	"badehaus": [
		"Tipp: Ab Zone 2 steht ein Badehaus im Camp. Bäume fällen macht schmutzig, duschen macht flink: +10 % Tempo.",
		"Tipp: Am Badehaus hängt eine Tafel mit dem Bauplan. [E] baut es aus: zweite Wanne, Dampfbad, Riesenente. Nach jeder Stufe bleibst du länger sauber.",
		"Tipp: Zieh die Kette der Riesenente auf dem Badehaus ruhig öfter. Beim fünften Mal passiert etwas.",
	],
	"fotowand": [
		"Tipp: [P] nimmt die Fotokamera hoch, nochmal [P] macht das Foto. Es hängt dann an der Fotowand.",
	],
	"holzhof": [
		"Tipp: Im Holzhof kommt alles Holz an. Liefert ihr über viele Wege (Rucksack, Karre, Band, Turm), gibt es bis zu 30 % Bonus.",
		"Tipp: Der Hebel am Holzhoftor stellt um: VERKAUFEN gibt Geld, EINLAGERN füllt das Holzlager zum Bauen. Ist das Lager voll, wird wieder verkauft.",
		"Tipp: Am Holzhof parkt ein Holzlaster. Hinten Holz aufladen, vorne einsteigen und mit [WASD] fahren. Im Holzhof anhalten, dann lädt er ab.",
		"Tipp: Stell dich ohne Holz hinter den Holzlaster und drück [E]. Dort baust du ihn in 4 Stufen aus, bis 130 Stämme daraufpassen.",
		"Tipp: Trag einen Helfer zum Holzlaster, dann wird er Fahrer. Er holt Holz vom Ladeplatz im Wald und bringt es zum Holzhof.",
		"Tipp: Fährt ein Helfer den Holzlaster, dann drück hinten [E]. So fährst du oben auf dem Holz mit.",
		"Tipp: Stammkunden wie Mara, Moritz und Lotte warten am Holzhoftor auf eine bestimmte Holzsorte. Bring sie hin und drück [E]: doppelter Preis und ein neues Kapitel ihrer Geschichte.",
	],
	"huette": [
		"Tipp: Drück kurz [U], dann pfeifst du, und deine Freunde sehen, wo du bist. Halt [U] gedrückt, dann rufst du deine Helfer.",
		"Tipp: Trag einen Helfer in den Wald und setz ihn ab: dort fällt er Bäume und bringt die Stämme weg.",
		"Tipp: Schau einen Helfer an und drück [Z]: dann gibst du ihm auf der Holztafel eine Arbeit.",
		"Tipp: An der Bank am Lagerfeuer warten bis zu 3 Bewerber. Alle 2 Minuten kommt ein neuer, wenn Platz ist.",
		"Tipp: Jeder Arbeitsort hat Holzpflöcke als Sitze. Ein Fähnchen heißt: besetzt. Gute Laune macht Helfer schneller!",
		"Tipp: Die Crew ist voll? Bau den Helfermarkt in der Baumeisterhütte aus. Entlassen: Helfer zur Bank am Feuer tragen und [E].",
		"Tipp: Wo du einen Helfer absetzt, arbeitet er: Wald = Fäller, Regal = Träger, Sägebock = Säger, Baumschule = Pflanzer, Meiler = Köhler, Ausguck = Späher, Holzlaster = Fahrer.",
		"Tipp: Helfer steigen durch Arbeit bis Level 10. Die Farbe vom Halstuch zeigt es: weiß, grün, blau, gold.",
	],
	"schrank": [
		"Tipp: Im Wohnviertel steht ein Kleiderschrank. Dort änderst du Gesicht, Körper, Kleidung, Haare und Hut und siehst dich dabei von allen Seiten.",
		"Tipp: Manchmal hängt in einem Baum ein Kleidungsstück. Hackst du ihn um, gehört es dir. Du findest es dann unter \"Mein Look\".",
	],
	3: [
		"Tipp: Bosse, Wächter, die Nebeltruhe und jedes fünfte Level geben sicher eine neue Axt. Manchmal steigt auch aus einem ganz normalen Baum eine heraus!",
		"Tipp: Begrüß alle Tiere im Camp (Katze, Pfau, Frosch, Eule, Ameisen, deinen Begleiter) und werde Tierfreund: +3 % Geld für immer.",
		"Tipp: Großauftrag und Jahreszeitenpfad am Auftragsbrett laufen über viele Stunden. Sie bleiben, bis ihr fertig seid.",
		"Tipp: Als Beute gibt es acht besondere Äxte, und jede kann etwas anderes. Findest du eine noch einmal, wird sie besser. Die 20 Äxte in der Axtsammlung zählen extra.",
		"Tipp: An der Werkzeugwand bei der Schmiede gibt es ab Zone 3 die Spitzhacke (Steinbäume, Erz +50 %) und ab Zone 5 die Zwei-Mann-Säge für dicke Bäume.",
		"Tipp: In den Einstellungen unter Anzeige gibt es Fensterlooks. Bambus ab Zone 3, später Stein, Dschungeltempel und Gold.",
		"Tipp: Im Wald stehen Totemplätze. Schau den Stamm an und schnitz mit [E] ein Totem: Wachstum, Glück oder Affenabwehr wirkt im leuchtenden Ring.",
		"Tipp: Totems brauchen Opfergaben! Schau die Schale an und leg mit [E] Bananen, Kokos, Melonen oder Goldfrüchte hinein.",
		"Tipp: Mit der Spitzhacke knackst du Erzfelsen im Wald. Das gibt Bergbaustufen und Erz. An der Erzbank wird die Spitzhacke besser.",
		"Tipp: Bei einer Sonnenfinsternis wird es kurz Nacht, und der Nachtschichtbonus gilt für alle!",
		"Tipp: Ab Zone 3 bewacht ein WÄCHTERBAUM den Weg in die nächste Zone. Er wehrt sich mit Wurzelwellen: drüberspringen!",
		"Tipp: Möbel, die du im Camp aufstellst, können nur du und der Gastgeber wieder einpacken.",
		"Tipp: Mit jeder neuen Zone wird vieles billiger. Hast du kurz davor eingekauft, bekommst du den Unterschied zurück.",
		"Tipp: Ab Zone 3 kostet eine neue Zone kein Geld mehr. Fällt ihren Wächter, dann geht die Hecke mit [E] auf.",
		"Tipp: Der Wurzelkönig zieht ab und zu einen Wurzelschild hoch. Zerschlagt die leuchtenden Knoten, dann trifft der Stamm wieder voll.",
		"Tipp: Kein Wächter kämpft wie der vor ihm. Schaut hin, was sich bewegt oder leuchtet, dann wisst ihr, was gegen seinen Trick hilft.",
		"Tipp: Die letzten Wächter können zwei Tricks. Sie machen sie immer abwechselnd.",
		"Tipp: Habt ihr den Trick eines Wächters gelöst, schaut er kurz verdutzt. Dann trifft jeder Hieb besonders gut.",
		"Tipp: Teilt euch beim Wurzelkönig auf. Wurzelhacker gehen an die Knoten, Fäller bleiben am Stamm.",
	],
	"gaertnerei": [
		"Tipp: In der Gärtnerei [E] pflanzen, gießen und ernten. Gegossen wächst es schneller und gibt eine Frucht mehr.",
		"Tipp: Im Baumhaus bei der Gärtnerei gibt es ein Fernrohr und eine Hängematte. Ausruhen gibt +10 % Schaden für 12 Minuten.",
	],
	"markthalle": [
		"Tipp: Bei der Holzauktion bieten Affe, Papagei, Faultier und Tukan. Je mehr Schilder hochgehen, desto mehr Geld!",
		"Tipp: An der Mühle stehen alle Holzpreise. Die Tafel Tagesangebot bei der Markthalle zeigt das Holz, das heute +25 % bringt.",
		"Tipp: Bäckerin Berta im Camp verkauft frisches Brot: +6 % Schaden. Einfach zum Stand gehen und [E] drücken.",
		"Tipp: Der gelbe Briefkasten im Camp hat jeden Tag einen Brief für dich. Manchmal ist ein Juwel drin!",
	],
	"taverne": [
		"Tipp: In der Taverne gibt es Getränke, die lange halten: Kokospunsch (Schaden), Bananenlimo (Tempo). Abends ist es voll und es gibt das Spezial vom Wirt.",
		"Tipp: Die Gäste in der Taverne haben kleine Dorfaufträge. Erledigt gibt es Geld und Ruf, und mit Ruf halten die Getränke länger.",
		"Tipp: Bruno baut die Taverne mit euch aus. Schau ihn an und drück [E]. Jede Stufe bringt mehr Gäste und alle Getränke halten länger.",
		"Tipp: Die Kuckucksuhr an der Taverne geht richtig: oben ist Mittag, unten Mitternacht. Zieh am Seil, dann wird gefeiert.",
	],
	"tierhaus": [
		"Tipp: Am Tierhaus im Camp suchst du dir einen Begleiter aus: Katze (mehr Geld), Kapi (schneller) oder Eule (nachts stärker).",
		"Tipp: Dein Begleiter läuft links neben dir. Zum Streicheln schau zu ihm runter und drück [E].",
		"Tipp: Füttere und streichle deinen Begleiter, sonst wird er hungrig. Lieblingsessen zählt doppelt für die Freundschaft!",
		"Tipp: Dein Begleiter zeigt seine Laune: froh wedelt er und hüpft (+2 % Geld), traurig trottet er mit hängendem Kopf hinterher. Streicheln und Füttern hilft.",
	],
	"wette": [
		"Tipp: An der Tafel Wetterwette (ab Zone 3) wettest du eine Frucht aufs Wetter von morgen. Barometer und Frosch auf der Leiter verraten etwas.",
	],
	"wetter": [
		"Tipp: Die Wetterstation (ab Zone 3) zeigt den nächsten Regen und das nächste Ereignis. Kurz vorher läutet die Glocke.",
	],
	4: [
		"Tipp: In der Schmiede gibt es Holzfällerwaffen gegen Affen: Wurfbeil, Flößerhaken, Keilarmbrust und mehr (Rechtsklick).",
		"Tipp: Runen vom Runenamboss sitzen als leuchtende Steine in deiner Axt. Beim Hacken strahlen sie hell auf!",
		"Tipp: In der Fabrik zeigt jede Maschine eine Ampel: grün läuft, gelb wartet, rot = Stau. Schau die Maschine an und bau sie mit [E] direkt dort aus.",
		"Tipp: Staut sich Ware auf einem Fabrikband, ist das Lager dahinter voll. Bau die nächste Maschine aus, dann läuft es wieder.",
		"Tipp: Schau in der Schmiede auf die Esse: dort schmiedest du die nächste Waffe gegen Affen selbst.",
		"Tipp: Drück [K]: Du hebst die Axt vor die Augen und kannst die Runen in andere Fassungen ziehen.",
		"Tipp: Auf jeder Etage der Mine fährt eine Lorenachterbahn. Sammel alle 8 leuchtenden Steine für einen Bonus!",
	],
	"duell": [
		"Tipp: Beim Holzfällerduell (ab Zone 3) sägst du gegen Hannes oder einen Freund. Immer genau auf den Trommelschlag [E] drücken!",
	],
	"halle": [
		"Tipp: In der Glückshalle spielst du direkt am Tisch: Knopf anschauen und Einsatz drücken, dann den Hebel ziehen.",
		"Tipp: Das Glücksrad dreht jeder Spieler einmal am Tag gratis. Und in der Glückshalle würfelt Willi mit dir, die erste Runde am Tag kostet nichts!",
	],
	"schule": [
		"Tipp: Rollen sind eine Karriere: Lehrling, Geselle, Meister, Altmeister, Legende. An der Tafel Zünfte steht, was du für deine Rollen tun kannst.",
		"Tipp: Pflanzer machen aus Samen Edelsetzlinge, Träger bringen das Edelholz zum Holzhof. 4 Kartenschnipsel ergeben am Logbuch eine Schatzkarte.",
	],
	"trophaeen": [
		"Tipp: Im Camp hängt die Rangliste. Bei den Trophäen steht für jeden Erfolg ein Pokal.",
	],
	5: [
		"Tipp: Steinbäume im Versteinerten Wald knackst du nur mit der Spitzhacke. Sie geben Erz und manchmal ein Juwel.",
		"Tipp: Die Zwei-Mann-Säge zieht man abwechselnd: einer zieht, dann der andere. Zu zweit viel schneller als allein.",
	],
	"koehler": [
		"Tipp: In der Köhlerei schichtest du Holz im Meiler auf, deckst es mit Erde ab und wartest. Bläulicher Rauch heißt: Die Holzkohle ist fertig!",
		"Tipp: Der Lehmofen brennt Kohle schneller. Lehm stechen gibt Ziegel, und Ziegel bauen den Ofen aus.",
		"Tipp: 3 Holzkohle ins Schmiedefeuer: 10 Minuten gehärtete Klingen, +15 % Schaden fürs ganze Team.",
	],
	"papier": [
		"Tipp: Die Papiermühle (ab Zone 5) macht aus Stämmen Papier. Kartograf Kuno zeichnet damit verborgene Orte auf deine Weltkarte [M].",
	],
	6: [
		"Tipp: Ist der Affenkönig beleidigt, schickt er seine Bande. Sie tanzt um dich herum und jongliert dein Holz. Tribut bringen oder mit dem Krachmacher verscheuchen!",
		"Tipp: Nach 5 Wächtern leuchtet das Nebeltor im Camp. Ein Lauf ins Nebeltal hat 5 Stufen und dauert 15 Minuten. Jeder darf dreimal am Tag hinein und auch später noch dazukommen. Hört ihr mittendrin auf, geht der Lauf beim nächsten Mal weiter.",
		"Tipp: Im Nebeltal stehen nach jeder Stufe 3 leuchtende Karten in der Mitte. Eine nehmen, sie hilft bis zum Ende des Laufs.",
		"Tipp: Auf Stufe 5 im Nebeltal wartet der Nebelriese. Fällt ihn zusammen, dann öffnet sich die Truhe mit seltenen Äxten.",
	],
	"expedition": [
		"Tipp: Am Erkundungstor am Camprand schickst du einen getragenen Helfer mit [E] in den Dschungel. Er kommt mit Samen, Edelholz und Kartenschnipseln zurück.",
	],
	"flohmarkt": [
		"Tipp: Der Affenflohmarkt (ab Zone 6) hat jeden Tag andere Sachen. Leg eine Banane drauf, dann kostet es die Hälfte.",
	],
	"museum": [
		"Tipp: Im Museum stellt der Kurator eure Fundstücke aus (Fossilien, Bernstein, Gummiente ...). Jede volle Sammlung gibt +5 % Geld fürs Team.",
		"Tipp: Im Museum stehen dunkle Schatten auf Baumstümpfen. Diese Sachen liegen noch irgendwo im Wald.",
	],
	"wettbewerb": [
		"Tipp: An der Tafel Wettbewerb steht die Aufgabe der Woche. Montags ist Siegerehrung am Podest, Pokale kommen ins Regal. Allein spielst du gegen deine Bestmarke.",
		"Tipp: Unten auf dem Brett vom Wochenwettbewerb stehen 3 Teamziele. Jedes geschaffte Ziel gibt allen eine Axttruhe.",
	],
	"zeitung": [
		"Tipp: In der Dschungelzeitung (ab Zone 15) steht, was ihr wirklich erlebt habt. Lesen gibt 8 Minuten +5 % Schaden.",
	],
	7: [
		"Tipp: Unter der Mine liegt die Tiefe. Jeden Tag warten dort fünf neue Kammern mit Hebeln, Loren und Rätseln.",
		"Tipp: In jeder Kammer in der Tiefe liegt eine verlorene Zwergensache. Sie kommen alle ins Regal bei Bruni.",
		"Tipp: Zwerg Bruni (Etage 2) tauscht Erz teurer ein, Fischer Fiete im Inseldorf zahlt doppelt für Fische.",
		"Tipp: Der Schneeberg auf den Inseln hat jetzt einen Wanderweg bis zur Gipfelglocke. Schau unterwegs genau ins Eis!",
		"Psst... hinter den Wasserfällen in der Mine liegt eine Grotte mit Schatztruhe. Und auf manchen Lichtungen gibt es enge Felsspalten...",
		"Tipp: In der Grotte hinter dem Wasserfall steht ein Hörstein. Hör ihm zu und spiel die vier Töne nach!",
	],
	"harz": [
		"Tipp: In der Harzküche (ab Zone 7) kochst du Fackeln, Seife, Leim und Bonbons. Umrühren macht den Kessel schneller.",
	],
	10: [
		"Tipp: Die erste Kettensäge kauft man nicht. Du baust sie an der Kettensägenbank im Viertel Handwerk und wirfst sie selbst an!",
		"Tipp: Pfleg deine Kettensäge mit [E]: Kette schärfen, Öl und Sprit rein. Dann sägt sie bis zu 10 % schneller. Stumpf wird sie nie.",
	],
	"brunnen": [
		"Tipp: Am Wunschbrunnen (ab Zone 8) ist der erste Wurf am Tag frei. Drei gleiche Walzen bringen einen kleinen Schatz.",
	],
	"leuchtturm": [
		"Tipp: Der Leuchtturm (ab Zone 9) brennt mit Harz. Bist du nachts draußen, zeigt sein Strahl auf dich: ihm entlang geht es heim.",
	],
	"skulptur": [
		"Tipp: Im Skulpturenpark schnitzt du aus Stämmen Figuren. Linksklick Kettensäge geht schnell, Rechtsklick Messer macht die Figur schöner.",
	],
	"ruhm": [
		"Tipp: In der Ruhmeshalle (ab Zone 11) stehen eure Rekorde. Wer einen bricht, ist 10 Minuten berühmt: +8 % Schaden.",
	],
	13: [
		"Tipp: Ab Zone 13 hat jede Zone ihr eigenes Gesicht: Bambusschlucht mit Hängebrücken, Mangrovenufer, Leuchtpilzwald, Wolkenwald und Kristallhain.",
		"Psst... im Leuchtpilzwald federn die blauen Sprungpilze dich hoch, bis auf die Riesenpilze. Im Wolkenwald zeigen Glühwürmchen den Weg.",
	],
	"sternwarte": [
		"Tipp: Nachts in der Sternwarte Sternbilder nachzeichnen. Bei Opa siehst du alle deine Abzeichen.",
	],
	14: [
		"Tipp: In den Zonen 14 bis 25 schlafen zwölf Wunder. Fäll dort Bäume, dann weck sie am besonderen Ort der Zone.",
	],
	12: [
		"Tipp: In Zone 12 hört man ein Klopfen aus einem Eisblock. Hackt ihn auf, da wartet jemand!",
	],
	16: [
		"Tipp: Der kleine Vulkan in Zone 16 mag Mais. Lauft danach herum und fangt das Popcorn, am besten zu mehreren.",
	],
	19: [
		"Tipp: Kitzle den Pilz in Zone 19 und stell dich vor ihn. Dann fliegst du weit und leuchtest eine Weile.",
	],
	21: [
		"Tipp: Der gefaltete Kranich in Zone 21 kennt geheime Orte, die ihr noch nicht gefunden habt.",
	],
	15: [
		"Tipp: Ab Zone 15 stehen im Wald große Dinge für viel Geld. Jedes hat seine eigenen Baukapis. Hämmer am Brett mit [E] mit, dann werden sie viel schneller fertig.",
	],
	20: [
		"Tipp: Die Wolkenschafe in Zone 20 laufen vor dir weg. Geh um sie herum, dann rennen sie von selbst ins Gehege.",
		"Tipp: In den Zonen 21 bis 25 steht neben den Trampelpfaden etwas zum Anschauen. Der goldene Pfau schlägt ein Rad, wenn du zu ihm gehst.",
		"Tipp: Eine neue Runde mit goldenen Sägeblättern gibt es erst, wenn ihr am Mega-Baum fertig seid. Sie beginnt, sobald alle Freunde Ja gesagt haben.",
		"Tipp: Der Mega-Baum wehrt sich! Über die lila Wurzelwelle springen und aus den Nuss-Schatten laufen.",
		"Tipp: Im Mega-Baum baut ihr auf jeder Etage einen Halt für den Korbaufzug. Wer abspringt, segelt sanft nach unten und fährt wieder hoch.",
		"Tipp: Springe während der Fahrt im Korbaufzug, dann hält er auf der nächsten Etage an.",
		"Tipp: Gefundene Herzsplitter passen in das Wurzeltor am Mega-Baum. Jeder Splitter öffnet sofort eine Wurzel.",
		"Tipp: Wer den Mega-Baum schafft, kommt aufs Denkmal im Camp. Für 3 Sterne hauen alle mit und ihr trödelt nicht. Am Denkmal steht, wie viele Stunden ihr habt.",
	],
	"kugelbahn": [
		"Tipp: Auf der Kugelbahn spielt jede Kugel eine Zeile. Vier Kugeln spielen das ganze Lied.",
	],
	"wolken": [
		"Tipp: Die Wolkenmaschine kann neun Formen. Schau nach oben, die Wolke zieht über das ganze Camp.",
	],
	"nussknacker": [
		"Tipp: Der Nussknacker hat acht Überraschungen. Einer gibt ihm die Nuss, einer zieht am Hebel.",
	],
	"seifenblasen": [
		"Tipp: In einer Riesenseifenblase hüpfst du bei jedem Schritt. Lauft gegeneinander, dann prallt ihr ab. Nach einer halben Minute macht es plopp.",
	],
	"spiegelhaus": [
		"Tipp: Im Spiegelhaus kannst du deine neue Form eine Minute lang mitnehmen. Alle anderen sehen sie auch.",
	],
	"minicamp": [
		"Tipp: Tippst du im kleinen Camp ein Haus an, hüpft das echte. Wer gerade davor steht, erschrickt ein bisschen.",
	],
	"spieluhr": [
		"Tipp: Auf der Riesenspieluhr tanzen Figuren mit euren Namen. Kurbelt viermal und setzt euch dazu.",
	],
	"waschbach": [
		"Tipp: Spring von oben in einen Laubhaufen! Mit Anlauf in ein Schlammloch: Schlammrutschen. Den Matsch wäschst du am Waschbach ab, frisch gewaschen läufst du schneller.",
	],
	"platz": [
		"Psst... nachts flattern Nachtfalter um die Lichter und im Wald wachsen Leuchtpilze. Alles kommt in den Falterkasten in der Erinnerungsecke am Lagerfeuer.",
		"Tipp: Die Tafeln am Lagerfeuer stehen in vier Gruppen: Teamwand, Aufgabenwand, Erinnerungsecke und Postecke. Die Schilder darüber zeigen dir, wo du bist.",
		"Tipp: Hast du einen Stuhl, einen Tisch, ein Fass, eine Leiter oder eine Hängematte im Rucksack? Wähl das Stück im Rucksack aus und stell es im Camp auf.",
	],
}
## Tipps aus anderen Modulen stehen dort ohne Zone. Steht eine im Satz ("ab Zone 9"), gilt die, sonst dieses hier
const WORT_ZONE := [["Winterinsel|Werft|Rodeln|Schneeball", 99], ["Mega-Baum|letzten Zonen", 20], ["Riesenaxt", 22], ["Holzfällerwut", 16], ["Fähigkeit|Erdstampfer", 12],
	["Waldbahn|im Zug", 9], ["Affenkönig|Affen|Trudi", 4], ["Schatzkarte|Wächter|Außenposten|Dorf|Inseln", 3], ["Sternwarte", 13], ["Obsidian|Vulkan", 10], ["Zigarre|Zünd", 5],
	["Händlerkarawane", 5], ["Meteorit|Sonnenfinsternis|etwas Großes|Zugewachsene|Nebelholz|Polarlicht|Leiter zum Mond|Baumhaus", 3],
	["Band|Lied |Mitspielen|Fritz|Schattentheater|Pino|Seifenkiste|Limbo|Kuhkostüm|Schlafbaum|Ronny|Keksraub|Lesepult|Rucksackladen|Holzhof", 2],
	["Helfer|Treffpunkt|Fernrohr|Geheime Orte|Fußspuren|Tapir|aus deinem Rucksack schenken|Rückenwind|Setzling|Riesenwurzel|Herzsplitter|Pfosten|Wanderriese|Riesen|berühmter|runden Steine|Vogelscheuche", 2]]

var main: Node
var still := 0.0
var warte := PAUSE
var zone_re := RegEx.create_from_string("Zonen? (\\d+)")


## Was hier und heute stimmt: offene Zonen, stehende Gebäude, Handy oder PC
func passend() -> Array:
	var m = main
	var out: Array = load("res://touch.gd").TIPPS.duplicate() if m.mobile else preload("res://mausprobe.gd").TIPPS.duplicate()  # beim Laden gibt es m.touch noch nicht
	for k in TIPPS:
		if (m.unlocked_zone >= k) if k is int else (m.unlocked_zone >= int(m.baustellen.BAU[k][1]) and m.baustellen.steht(k)):
			out.append_array(TIPPS[k])
	var andere: Array = m.funktionen.affendorf.TIPPS + m.funktionen.spass_tipps() + preload("res://team.gd").TIPPS + m.grossmomente.TIPPS
	if m.draussen:
		for x in [m.draussen, m.draussen.verborgen, m.draussen.himmel, m.draussen.ecken, m.draussen.neu]:
			andere += x.TIPPS
		if m.season >= 2:  # Update 181
			andere += preload("res://runde_orte.gd").TIPPS
			andere.append("Tipp: Ab Runde 2 baut ihr neben einem Waldweg in Zone 5 zusammen eine Holzburg. Sie wächst in sechs Abschnitten, das Holzbrett zeigt den nächsten.")
	out.append_array(andere.filter(func(t): return m.unlocked_zone >= ab_zone(t)))
	if m.unlocked_zone > 1:
		out = out.filter(func(t): return not "Die erste Hecke" in t)
	if m.mobile:
		out = out.filter(func(t): return not "kleine Karte unten rechts" in t)
	if m.PLATTFORM.steam():
		out = out.filter(func(t): return not "Kommt ein Update" in t)
	return out.map(func(t): return (t % m.leben.enten_found().size()) if "(%d gefunden)" in t else t)


func ab_zone(t: String) -> int:
	var z := 1
	var r := zone_re.search(t)
	if r:
		z = int(r.get_string(1))
	for w in WORT_ZONE:
		if RegEx.create_from_string(w[0]).search(t):
			z = maxi(z, int(w[1])) if not (w[1] == 99 and main.won) else z
	return z


## Ab welcher Zone ein Tipp gilt, egal aus welchem Modul er kommt
func zone_von(t: String) -> int:
	for k in TIPPS:
		if t in TIPPS[k]:
			return k if k is int else int(main.baustellen.BAU[k][1])
	return ab_zone(t)


## Der nächste. Zuerst die ungesehenen aus den letzten drei Zonen, dann die übrigen ungesehenen, dann von vorn.
## Jeder Rechner merkt sich, was er schon gezeigt hat (cfg.tipp_da)
func naechster(laenge := 9999) -> String:
	var l := passend().filter(func(t): return t.length() < laenge)
	var da: Array = main.cfg.get("tipp_da", []).duplicate()
	var offen := l.filter(func(t): return not _kurz(t) in da)
	if offen.is_empty():
		da = da.filter(func(k): return not k in l.map(_kurz))
		offen = l
	var neu := offen.filter(func(t): return zone_von(t) > main.unlocked_zone - 3)
	var t: String = (offen if neu.is_empty() else neu).pick_random()
	main.cfg["tipp_da"] = da + [_kurz(t)]
	return t


func _kurz(t: String) -> String:
	return t.md5_text().left(8)


## Das Ladebild ist nur zwei Sekunden da: dort nur kurze Sätze
func fuers_laden() -> String:
	return naechster(130)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null:
		return
	warte -= delta
	var m = main
	var frei: bool = m.meld.frei() and m.meld.schlange.is_empty() and m.overlay_kind == "" and not m.build_mode and not m.film.an and m.unlocked_zone >= 2 and (m.tutor == null or m.tutor.fertig()) \
			and m.world_event == "" and not m.grossmomente.belegt()
	still = still + delta if frei else 0.0
	if warte > 0.0 or still < RUHE:
		return
	warte = PAUSE
	still = 0.0
	m.notify_local(naechster())


# ---------------------------------------------------------------- Prüfen (--selftest)

func selbsttest() -> Array:
	var f := []
	var m = main
	var uz: int = m.unlocked_zone
	var da: Array = m.cfg.get("tipp_da", [])
	for k in TIPPS:
		if k is String and not m.baustellen.BAU.has(k):
			f.append("tipps: kein Gebäude %s" % k)
	var n := []
	for z in [1, 3, 8, 25]:
		m.unlocked_zone = z
		var l := passend()
		n.append(l.size())
		if l.any(func(t): return "Die erste Hecke" in t) != (z == 1) or (m.season < 2 and l.any(func(t): return "neu bemalen" in t)):
			f.append("tipps: Hecke oder Bemalen zur falschen Zeit in Zone %d" % z)
		for t in l:
			var r := RegEx.create_from_string("(?i)ab Zone (\\d+)").search(t)
			if r and int(r.get_string(1)) > z:
				f.append("tipps: Zone %d zeigt \"%s\"" % [z, t.left(60)])
			if t.contains("%d") or not (t.begins_with("Tipp: ") or t.begins_with("Psst... ")):
				f.append("tipps: Satz \"%s\"" % t.left(60))
		m.cfg["tipp_da"] = []
		var frisch := l.filter(func(t): return zone_von(t) > z - 3).size()
		for i in l.size():
			if (zone_von(naechster()) > z - 3) != (i < frisch):
				f.append("tipps: Zone %d, der %d. Tipp kommt nicht in der Reihenfolge neu vor alt" % [z, i + 1])
				break
		if m.cfg.tipp_da.size() != l.size():
			f.append("tipps: Zone %d wiederholt sich zu früh" % z)
	if n[0] < 25 or n[0] >= n[1] or n[1] >= n[2] or n[2] >= n[3]:
		f.append("tipps: Anzahl %s" % [n])
	m.cfg["tipp_da"] = da
	m.unlocked_zone = uz
	print("TIPPS passend in Zone 1, 3, 8, 25: %s" % [n])
	return f
