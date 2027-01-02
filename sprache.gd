extends Translation
## Englisch: übersetzt fertige deutsche Texte erst beim Anzeigen. Godot fragt für jedes Label, jeden Knopf und jedes Schild
## in der Welt hier nach (_get_message), im Code bleibt alles deutsch. Mitspieler sehen so jeder seine Sprache.
## uebersetzung/en.json: {deutscher Text aus dem Code: Englisch}, mit denselben Platzhaltern (%s, %d ...).
## Texte ohne Platzhalter werden nachgeschlagen, die anderen über Muster erkannt ("Zone %d frei" passt auf "Zone 4 frei").
## Selbst gemalte Schrift (draw_string) muss tr(...) aufrufen.

const DATEI := "res://uebersetzung/en.json"
const HARMLOS := "res://uebersetzung/harmlos.json"   # nur Steam: {deutscher Text aus dem Code: [neues Deutsch, neues Englisch]}
const PLATTFORM := preload("res://plattform.gd")
const TRENNER := ["[E] ", " – ", "▼ ", "▲ ", "★ ", "✓ ", "○ ", "• ", "« ", " »", "  ·  ", " · ", "   ", "  ", ": ", ". ", "! ", "? ", ", ", " + "]
const SPEICHER := 6000

static var an: Translation = null
static var finger := false   # Handy: "[E]" und "Linksklick" heißen wie die Knöpfe auf dem Bildschirm (touch.gd)
static var nur_finger := false
static var offen_zeigen := "--englisch" in OS.get_cmdline_user_args()  # Kontrolle: was noch fehlt

var deutsch := false # dieses Wörterbuch bleibt deutsch (Handy, umbelegte Tasten, Austausch für Steam)
var voll := {}      # ganzer Text -> Englisch
var muster := {}    # Anfang (3 Zeichen, "" = beginnt mit Platzhalter) -> [[RegEx, englische Teile, längstes festes Stück]]
var merken := {}
var fertig := {}     # schon übersetzte Texte: ein Label mit tr(...) fragt noch einmal
var platz_re := RegEx.create_from_string("%[-+0-9.]*[sdfx%]")
var tag_re := RegEx.create_from_string("\\[/?(?:b|i|u|bgcolor|center|color|img|font_size|right|url)\\b[^\\]]*\\]")
var zahl_re := RegEx.create_from_string("(?s)^([-+x×~]?[0-9][0-9.,]*(?: [KMBTx](?= ))?[x×%]? +)(.+)$")
const MEHRZAHL := "logs|trees|minutes|points|seconds|sheets|days|shards|bricks|slots|times|routes|players|jewels|entries|photos|helpers|songs|trophies|hits|parts|jobs|bananas|steps|pages|leaves|notes|axes|items|blades|wonders|planks|badges|hats|upgrades|chests|levels|seats|stars|jars|nights|knots|strikes|guardians|monkeys|things|prizes|stones|pellets|zones|throws|scraps|saplings|rounds|pieces|meters"
var eins_re := RegEx.create_from_string("(?<![0-9.,/\\-])(?<!Zone )(?<!Level )(1 (?:\\[/b\\])?(?:(?:more|new|free|golden|axe|talent|extra) )?)(%s)\\b" % MEHRZAHL)
var wort_re := RegEx.create_from_string("[A-Za-zÄÖÜäöüß]{2}")


## Sprache umschalten: 0 = Deutsch, 1 = Englisch
static func setzen(i: int) -> void:
	if an:
		TranslationServer.remove_translation(an)
		an = null
	TranslationServer.set_locale("de")  # ohne echten Wechsel meldet Godot den fertigen Schildern nichts (englischer Rechner)
	englisch_an = i == 1
	nur_finger = i != 1  # auch Deutsch läuft hier durch: Kommazahlen, Tasten, Streamer
	TranslationServer.set_locale("en" if nur_finger else "de")
	an = new()
	an.locale = "de" if nur_finger else "en"
	TranslationServer.add_translation(an)
	TranslationServer.set_locale("en" if i == 1 else "de")


## Steht im Text "[E]" und liegt Benutzen auf F, zeigt das Spiel "[F]" (main._andere_tasten)
static var tasten := {}
static var tasten_da := {}   # schon getauschte Texte: ein Label mit tr(...) fragt noch einmal
static var tasten_re := RegEx.create_from_string("\\[([^\\[\\]]{1,10})\\]|\\b(?:Taste|Key) (N)\\b|\\b(Linksklick|Rechtsklick|Mausrad-Klick|(?:[Ll]eft|[Rr]ight|[Mm]iddle|[Mm]ouse wheel)[ -]click)\\b")


static func tasten_setzen(neu: Dictionary, i: int) -> void:
	if neu == tasten:
		return
	tasten = neu
	tasten_da.clear()
	setzen(i)


static func tasten_text(s: String) -> String:
	if tasten_da.has(s) or not ("[" in s or " N" in s or "lick" in s):
		return s
	var foto := "Pose" in s or "pose" in s or "Selfie" in s   # dort sind Q und E fest
	var aus := ""
	var ab := 0
	for m in tasten_re.search_all(s):
		var gr := 1
		while m.get_start(gr) < 0:
			gr += 1
		var t: String = m.get_string(gr)
		t = {"space": "Leertaste", "ctrl": "Strg", "left click": "Linksklick", "right click": "Rechtsklick", "middle click": "Mausrad-Klick", "mouse wheel click": "Mausrad-Klick"}.get(t.to_lower().replace("-c", " c"), t)
		if t == "R" and not s.substr(m.get_end(), 8).to_lower().strip_edges().split(" ")[0] in ["drehen", "rotate", "turn"]:  # Look und Aufnehmen liegen fest auf R
			continue
		if not tasten.has(t) or (foto and t in ["Q", "E"]):
			continue
		var n: String = tasten[t]
		aus += s.substr(ab, m.get_start(gr) - ab) + (an.voll.get(n, n) if an else n)
		ab = m.get_end(gr)
	if ab == 0:
		return s
	aus += s.substr(ab)
	if tasten_da.size() > SPEICHER:
		tasten_da.clear()
	tasten_da[aus] = true
	return aus


## beim Beenden: sonst räumt Godot die Übersetzung zu spät weg und stürzt ab
static func weg() -> void:
	if an:
		TranslationServer.remove_translation(an)
		an = null


## Streamer-Schalter (Einstellungen, Komfort): Codes, Internet-Adressen und die Namen der Mitspieler sind auf dem Bild verdeckt.
## Es ändert sich nur die Anzeige. Alles, was übersetzt wird, läuft von selbst hier durch, der Rest ruft verdecken().
static var streamer := false
static var englisch_an := false
static var geheim := {}      # Name (auch in Großbuchstaben) -> Nummer, Code -> 0
static var geheim_re: RegEx = null


static func person(n: String) -> String:
	if n.length() > 1 and not n.is_valid_int() and not geheim.has(n):
		var nr: int = geheim.values().max() + 1 if not geheim.is_empty() else 1
		_geheim_neu({n: nr, n.to_upper(): nr})
	return n


static func geheimcode(c: String) -> String:
	if c.length() > 5 and not geheim.has(c):
		_geheim_neu({c: 0})
	return c


static func _geheim_neu(d: Dictionary) -> void:
	geheim.merge(d)
	geheim_re = null
	if streamer:  # was schon auf dem Bild steht, fragt noch einmal
		(func(): if geheim_re == null: setzen(1 if englisch_an else 0)).call_deferred()


static func verdecken(s: String) -> String:
	if not streamer or s == "":
		return s
	if geheim_re == null:
		var alle := geheim.keys()
		alle.sort_custom(func(a, b): return a.length() > b.length())
		geheim_re = RegEx.create_from_string("(?<![\\p{L}\\d])(?:%s)(?=s?(?![\\p{L}\\d]))|(?<![\\d.])\\d{1,3}(?:\\.\\d{1,3}){3}(?![\\d.])" % "|".join(alle.map(_fest) + ["(?!)"]))
	var aus := ""
	var ab := 0
	for m in geheim_re.search_all(s):
		var nr := int(geheim.get(m.get_string(), 0))
		aus += s.substr(ab, m.get_start() - ab) + ("•••" if nr == 0 else ("Player %d" if englisch_an else "Spieler %d") % nr)
		ab = m.get_end()
	return aus + s.substr(ab)


static func streamer_test() -> Array:
	var alt := [streamer, geheim, geheim_re, englisch_an]
	streamer = false
	geheim = {}
	englisch_an = false
	person("Mia")
	person("Mia Lu")
	geheimcode("KQ3-7XBA")
	var aus := verdecken("Mia")
	streamer = true
	var ein := verdecken("Mia Lu und MIA sind auf Mias Insel, nicht in Miami. Code: KQ3-7XBA, 192.168.0.12, Version 1.2.3")
	streamer = alt[0]
	geheim = alt[1]
	geheim_re = alt[2]
	englisch_an = alt[3]
	return [] if aus == "Mia" and ein == "Spieler 2 und Spieler 1 sind auf Spieler 1s Insel, nicht in Miami. Code: •••, •••, Version 1.2.3" else ["streamer: " + ein]


## Handy: Taste oder Maus am PC -> Knopf oder Geste auf dem Bildschirm [deutsches Muster, neu, englisches Muster, neu].
## Von oben nach unten, das Genaueste zuerst. Was in [Mehr] liegt, heißt "[Mehr > Bauen]". fingertext.gd prüft, ob eine Taste übrig bleibt.
const KNOPF := [
	["", "", "(?i)left[- ]click (?:picks|to pick) a song", "[Use] lets you pick a song"],
	["", "", "(?i)left[- ]click(?=: (?:choose|pick) a song)", "[Use]"],
	["", "", "mouse wheel button", "helper button"],
	["Mit Linksklick suchst", "Mit [Benutzen] suchst", "(?i)with (?:a )?left[- ]click(?= you pick)", "With [Use]"],
	["\\[W\\] fährt los, \\[S\\] bremst", "Joystick nach vorn fährt los, zurück bremst", "\\[W\\] drives off, \\[S\\] brakes", "Joystick forward drives off, back brakes"],
	["\\[W\\] fahren, \\[S\\] bremsen", "Joystick: fahren und bremsen", "\\[W\\] drive, \\[S\\] brake", "Joystick: drive and brake"],
	["mit \\[WASD\\]", "mit dem Joystick", "with \\[WASD\\]", "with the joystick"],
	["\\s*\\[Tab\\] zu\\b", " ", "\\s*\\[Tab\\] (?:to close|close|closes)\\b", " "],
	["Schließen:?  (?:\\[E\\]|Esc  oder  \\[?E\\]?)", "Schließen", "(Close|Shut):?  (?:\\[E\\]|Esc  or  \\[?E\\]?)", "$1"],
	["\\[F4\\] zeigt meinen letzten Satz noch einmal, \\[F4\\] halten überspringt", "[Mehr > Überspringen] macht Schluss", "\\[F4\\] shows my last line again, hold \\[F4\\] to skip", "[More > Skip] ends it"],
	["\\[F4\\] nochmal, halten: überspringen", "Überspringen: unter [Mehr]", "\\[F4\\] again, hold: skip", "Skip: under [More]"],
	["\\[F4\\] überspringen", "Überspringen: unter [Mehr]", "\\[F4\\] skip(?!s)", "Skip: under [More]"],
	[" \\(oder Leertaste\\)", "", " \\(or (?:the )?(?:space ?bar|Space)\\)", ""],
	["\\[Leertaste\\] überspringen|\\[Leertaste\\] oder \\[Esc\\]", "[Weiter]", "\\[Space\\] (?:to )?skip|\\[Space\\] or \\[Esc\\]", "[Next]"],
	["(?:\\[Rechtsklick\\]|Rechtsklick)( =)? abbrechen|Rechtsklick bricht ab", "[Abbrechen] bricht ab", "(?i)(?:\\[right click\\]|right[- ]click)( =)? cancels?", "[Cancel] stops it"],
	["\\[Mausrad\\] Teil wählen", "[◀] [▶] Teil wählen", "\\[Mouse wheel\\] (?:pick|choose) part", "[◀] [▶] pick part"],
	["\\[Linksklick\\] bauen", "[Bauen] bauen", "\\[Left click\\] build", "[Build] build"],
	["\\[Rechtsklick\\] abreißen", "[Abreißen] weg damit", "\\[Right click\\] tear down", "[Remove] take down"],
	["\\[B\\] beendet", "Mit [Fertig] hörst du auf", "\\[B\\] to finish", "Press [Done] to stop"],
	["\\[B\\] (fertig|beendet)", "[Fertig] Bauen beenden", "\\[B\\] (?:to )?(done|end|finish)", "[Done] stop building"],
	["im Bau-Modus \\[B\\] mit Rechtsklick", "im Bau-Modus [Mehr > Bauen] mit [Abreißen]", "(?i)(build mode) \\[B\\] with right[- ]click", "$1 [More > Build] with [Remove]"],
	["(?:Rechtsklick bricht|Waffen-Knopf bricht) ab", "[Abbrechen] bricht ab", "", ""],
	["das Ende anklicken", "das Ende zeigen und [Bauen] drücken", "now click the end", "now point at the end and press [Build]"],
	["Anfang klicken, Ende klicken", "Auf den Anfang zeigen, [Bauen], auf das Ende zeigen, [Bauen]", "(?i)click the start, click the end", "point at the start, [Build], point at the end, [Build]"],
	["\\(klick zwischendurch\\)", "(dazwischen [Bauen] drücken)", "\\(click in between\\)", "(press [Build] in between)"],
	["Klick für Klick", "Stück für Stück", "click by click", "piece by piece"],
	["(Erdstampfer|Holzfällerwut|Riesenaxt|Wirbelwind|Holzsog|Abprallaxt) \\[.\\]", "$1 (Bild über der Leiste antippen)", "(?i)(Earth stomp|Lumberjack rage|Giant axe|Whirlwind|Wood pull|Bounce axe|Ricochet axe) \\[.\\]", "$1 (tap its picture above the bar)"],
	["welche Taste welche auslöst", "was du antippen kannst", "shows which key triggers which", "shows what you can tap"],
	["Taste \\[[^\\]]{0,12}\\]$", "Bild über der Leiste antippen", "Key \\[[^\\]]{0,12}\\]$", "Tap its picture above the bar"],
	["", "", "Key (?:\\[b\\])?\\[[^\\]]{1,4}\\](?:\\[/b\\])?(?=,|  \\()", "Tap its picture above the bar"],
	["", "", "press the key to use", "tap the picture to use"],
	["\\nTaste \\[b\\](\\d+|%d)\\[/b\\]", "\nPlatz [b]$1[/b] in der Leiste", "\\nKey \\[b\\](\\d+|%d)\\[/b\\]", "\nSlot [b]$1[/b] in the bar"],
	["Tasten \\[b\\]1\\[/b\\] bis \\[b\\]6\\[/b\\]: C", "Die Knöpfe unten sind die Akkorde: C", "Keys \\[b\\]1\\[/b\\] to \\[b\\]6\\[/b\\]: C", "The buttons at the bottom are the chords: C"],
	["Tasten 1 bis 6 sind Akkorde", "die Knöpfe unten sind Akkorde", "keys 1 to 6 are chords", "the buttons at the bottom are chords"],
	["Zahl drücken oder Mausrad drehen, dann Linksklick", "Tipp eins an, dann nimmst du es in die Hand. Noch mal antippen benutzt es", "Press a number or turn the mouse wheel, then left[- ]click", "Tap one to take it in your hand. Tap it again to use it"],
	["Umlegen: im Rucksack auf eine Sache zeigen und die Zahl drücken\\.", "", "(?i) To move[^.]*number[^.]*\\.", ""],
	["Früchte liegen unten in der Leiste auf \\[3\\] bis \\[9\\]\\. Zahl drücken nimmt eine in die Hand, \\[Linksklick\\] isst sie\\.", "Früchte liegen unten in der Leiste. Zweimal antippen isst sie.", "Fruit is in the bar at the bottom on \\[3\\] to \\[9\\]\\. Press the number to hold one, \\[Left click\\] eats it\\.", "Fruit is in the bar at the bottom. Tap it twice to eat it."],
	["", "", "Eat with key 4", "Tap it twice in the bar to eat it"],
	["Linksklick: benutzen\\. Nochmal \\[2\\]: wechseln", "[Waffe] benutzt sie. Noch mal antippen wechselt", "(?i)Left[- ]click: use\\. \\[2\\] again: switch", "[Weapon] uses it. Tap again to switch"],
	["Taste N: in die Hand", "[Mehr > Affenabwehr]: in die Hand", "Key N: take in hand", "[More > Monkey item]: take in hand"],
	["Taste N\\b|\\[N\\]", "[Mehr > Affenabwehr]", "Key N\\b|\\[N\\]", "[More > Monkey item]"],
	["Linksklick(?=: Lied aussuchen)", "[Benutzen]", "then left[- ]click: pick a song|(?i)left[- ]click (?:picks|to pick) a song", "then [Use]: pick a song"],
	["(Dm, Em\\.) Linksklick hört auf", "$1 [Benutzen] hört auf", "(Dm, Em\\.) Left[- ]click stops", "$1 [Use] stops"],
	["Der erste Klick zündet an, jeder weitere ist ein Zug", "[Benutzen] zündet an, jedes weitere Mal ist ein Zug", "The first click lights it, every further click is a puff", "[Use] lights it, every further press is a puff"],
	["Der erste Klick steckt ihn in den Mund, jeder weitere macht eine Blase", "[Benutzen] steckt ihn in den Mund, jedes weitere Mal macht eine Blase", "The first click puts it in your mouth, every further click blows a bubble", "[Use] puts it in your mouth, every further press blows a bubble"],
	["Nochmal klicken: eine Blase", "Noch mal [Benutzen]: eine Blase", "Click again: one bubble", "[Use] again: one bubble"],
	["klick für jede Blase", "drück für jede Blase [Benutzen]", "click for every bubble", "press [Use] for every bubble"],
	["Nochmal klicken: ein Zug", "Noch mal [Benutzen]: ein Zug", "Click again: one puff", "[Use] again: one puff"],
	["klick für jeden Zug", "drück für jeden Zug [Benutzen]", "click for every puff", "press [Use] for every puff"],
	["\\[P\\] nimmt die Kamera hoch\\.\\n\\[1\\] wechselt", "[Mehr > Kamera] nimmt die Kamera hoch.\n[Modus] wechselt", "\\[P\\] raises the camera\\.\\n\\[1\\] switches", "[More > Camera] raises the camera.\n[Mode] switches"],
	["\\[Q\\]\\[E\\] Pose|\\[Q\\] und \\[E\\] ändern die Pose", "[Pose] ändert die Haltung", "\\[Q\\]\\[E\\] Pose|\\[Q\\] and \\[E\\] change the pose", "[Pose] changes how you stand"],
	["\\[P\\] (?:oder Klick löst aus)", "[Klick!] macht das Foto", "\\[P\\] or click takes the shot", "[Click!] takes the picture"],
	["nochmal \\[P\\] auslösen", "dann [Klick!] fürs Foto", "\\[P\\] again to shoot", "then [Click!] for the picture"],
	["\\[P\\] (?:auslösen|Klick!)", "[Klick!] Foto", "\\[P\\] (?:shoot|Click!)", "[Click!] photo"],
	["nochmal \\[P\\](?= macht)", "dann [Klick!]", "\\[P\\] again(?= takes| to shoot)", "then [Click!]"],
	["\\[R\\] (?:Look|den Look)", "[Look] die Farben", "\\[R\\] (?:Look|the look)", "[Look] the colors"],
	["\\[R\\] ändert den Look", "[Look] ändert die Farben", "", ""],
	["\\[1\\](?= (?:Freie Kamera|Selfie|Sucher|wechselt|Frei))", "[Modus]", "\\[1\\](?= (?:Free Camera|Selfie|selfie|Viewfinder|switches))", "[Mode]"],
	["zweimal \\[1\\]", "zweimal [Modus]", "\\[1\\] twice", "[Mode] twice"],
	["Maus drehen   Mausrad näher", "Wischen dreht   [+] näher", "Mouse to turn   Wheel to zoom", "Swipe to turn   [+] closer"],
	["\\[W\\]\\[S\\] hoch, runter", "Joystick: hin und her", "\\[W\\]\\[S\\] up, down", "Joystick: move around"],
	["\\[Esc\\] weg", "[Zurück] weg", "\\[Esc\\] away", "[Back] away"],
	["F3 zeigt die wichtigsten Tasten, F1 blendet alle Anzeigen aus\\. ", "", "F3 shows the most important keys, F1 hides the whole display\\. ", ""],
	[" \\[F1\\] blendet alle Anzeigen aus und wieder ein\\.", " [Von oben] zeigt alles von oben.", " \\[F1\\] hides everything on the screen and shows it again\\.", " [From above] shows everything from above."],
	["\\[V\\] und \\[F1\\]", "(Knopf oben rechts)", "\\[V\\] and \\[F1\\]", "(button at the top right)"],
	[" Mit dem Mausrad zoomst du die Kamera\\.", " Wie weit die Kamera weg ist, stellst du in den Einstellungen ein.", " The mouse wheel zooms the camera\\.", " You set the camera distance in the settings."],
	["Halte? \\[C\\](?: zum Ranzoomen)?\\. Mausrad dabei zoomt stärker oder schwächer", "Mit [Mehr > Lupe] zoomst du heran. Noch mal antippen macht sie wieder aus", "Hold \\[C\\] to zoom in\\. The mouse wheel zooms more or less", "[More > Zoom] zooms in. Tap it again to switch it off"],
	["Mit \\[C\\] gedrückt halten zoomst du wie mit einem Fernglas\\. Mausrad ändert die Stärke", "Mit [Mehr > Lupe] zoomst du wie mit einem Fernglas. Noch mal antippen macht sie wieder aus", "Hold \\[C\\] to zoom like binoculars\\. The mouse wheel changes the strength", "[More > Zoom] works like binoculars. Tap it again to switch it off"],
	["Mausrad: zoomen     Ziehen: verschieben     Klick auf ein Haus: Weg zeigen     Leertaste: zu dir     M oder Esc: zu", "[+] und [-]: zoomen     Ziehen: verschieben     Haus antippen: Weg zeigen     [Zu mir]: zu dir", "Mouse wheel: zoom     Drag: move     Click a building: show the way     Space: to you     M or Esc: close", "[+] and [-]: zoom     Drag: move     Tap a building: show the way     [To me]: to you"],
	["Mausrad zoomt: erst", "Mit [+] und [-] zoomst du: erst", "The mouse wheel zooms: first", "[+] and [-] zoom: first"],
	["Halte? \\[Alt\\](?=, dann siehst)", "Drück [Mehr > Namen]", "Hold \\[Alt\\](?= (?:to see|and you see))", "Press [More > Names]"],
	["Halt \\[Alt\\] und zeig mit der Maus auf etwas\\. Dann steht da, was es ist\\.", "Tipp im Rucksack auf eine Sache. Dann steht da, wofür sie gut ist und woher sie kommt.", "Hold \\[Alt\\] and point at something with the mouse\\. Then you can read what it is\\.", "Tap a thing in the backpack. Then you can read what it is good for and where it comes from."],
	["Halt \\[Alt\\] gedrückt und zeig mit der Maus auf ein Symbol: dann steht da, was es macht\\.", "Unter [Tafel] stehen Preise, Helfer, Kurier und der Heimweg.", "Hold \\[Alt\\] and point the mouse at a symbol to read what it does\\.", "[Tablet] shows prices, helpers, the courier and the way home."],
	["Fernrohr: Maus bewegen zum Umschauen", "Fernrohr: Wisch zum Umschauen", "Telescope: move the mouse to look around", "Telescope: swipe to look around"],
	["Schau einen Helfer an und drück \\[Z\\]", "Schau einen Helfer an und drück [Tafel]", "", ""],
	["Klick mit dem Mausrad auf einen Baum oder einen Wächter", "Schau einen Baum oder einen Wächter an und drück den Helfer-Knopf rechts", "Click a tree or a guardian with the mouse wheel", "Look at a tree or a guardian and press the helper button on the right"],
	["Noch ein Klick schickt sie zurück", "Noch mal drücken schickt sie zurück", "Another click sends them back", "Pressing it again sends them back"],
	["\\[Mausrad-Klick\\]", "[Helfer]", "\\[(?:Mouse wheel click|Middle click)\\]", "[Helper]"],
	["(?i)Mausrad-Klick", "Helfer-Knopf", "(?i)mouse wheel (?:click|button)|wheel click|middle click", "[Helper]"],
	["Pausenmenü \\(Esc\\)|Esc-Menü", "[Menü]", "(?i)pause menu \\(Esc\\)|Esc menu", "[Menu]"],
	["Esc drücken und", "[Menü] drücken und", "Press Esc and", "Press [Menu] and"],
	["Esc drücken:", "[Menü] drücken:", "Press Esc:", "Press [Menu]:"],
	["Sache anklicken = benutzen, Rechtsklick = verkaufen", "Unter jeder Sache stehen Knöpfe zum Benutzen und Verkaufen", "click an item = use, right[- ]click = sell", "the buttons under each item use it or sell it"],
	["Maus drüber zeigt, was es ist\\. Linksklick benutzt, Rechtsklick verkauft", "Unter jeder Sache stehen Knöpfe zum Benutzen und Verkaufen", "(?:Hover to see|Hovering shows|Point the mouse|Mouse over)[^.]*\\. Left[- ]click uses(?: it)?, right[- ]click sells(?: it)?", "The buttons under each item use it or sell it"],
	["Linksklick: benutzen   ·   Rechtsklick: 1 verkaufen", "Antippen: benutzen", "Left[- ]click: use   ·   Right[- ]click: sell 1", "Tap: use"],
	["Linksklick: benutzen   ·   Zahl 3 bis 9: in die Leiste", "Antippen: benutzen", "Left[- ]click: use   ·   (?:Number|Key) 3 to 9: [a-z ]+", "Tap: use"],
	["  \\[color=#6b4a1e\\]\\(Rechtsklick: 1 verkaufen\\)\\[/color\\]", "", "  \\[color=#6b4a1e\\]\\(Right[- ]click: sell 1\\)\\[/color\\]", ""],
	["   ·   Mausrad: Seite", "   ·   Seite", "   ·   Mouse wheel: page", "   ·   page"],
	["", "", "hover to see what it is", "with buttons to use and sell it"],
	["", "", "\\[1-5\\] Food", "Food: tap it in the bar"],
	["", "", "\\(Tab\\)", "[Backpack]"],
	["", "", "\\(key M\\)", "[Map]"],
	["Linksklick am grünen Rand", "[Axt] am grünen Rand", "(?i)left[- ]click at the green edge", "[Axe] at the green edge"],
	["Abwechselnd klicken", "Abwechselnd [Axt] drücken", "Click alternately", "Take turns pressing [Axe]"],
	["dann im Takt klicken", "dann im Takt [Axt] drücken", "then click to the beat", "then press [Axe] to the beat"],
	["\\[E\\] oder Esc(?=:)", "[Benutzen]", "\\[E\\] or Esc(?=:)", "[Use]"],
	["Die Axt steckt fest!  Klick, um", "Die Axt steckt fest!  Drück [Axt], um", "The axe is stuck!  Click to", "The axe is stuck!  Press [Axe] to"],
	["   \\(oder Rechtsklick: schießen\\)", "   (oder [Waffe]: schießen)", "(?i)   \\(or right[- ]click: shoot\\)", "   (or [Weapon]: shoot)"],
	["JETZT KLICKEN!", "JETZT [Axt] drücken!", "CLICK NOW!", "Press [Axe] NOW!"],
	["", "", "wait until the fish bites, then click", "wait until the fish bites, then press [Axe]"],
	["Klick oder \\[E\\] = einpacken", "Antippen = einpacken", "Click or \\[E\\] = pack it", "Tap = pack it"],
	["Klick, wenn", "Tipp drauf, wenn", "Click when", "Tap when"],
	["Klick: Blasebalg drücken", "Antippen: Blasebalg drücken", "Click: pump", "Tap: pump"],
	["Klick auf eine Taste und drück dann die neue", "Tipp auf einen Eintrag", "", ""],
	["Klick(?= auf| 3x| unten)", "Tipp", "\\bClick(?= (?:on |STRIKE|HIT|a |the |\\[|below))", "Tap"],
	["Klick(?= die Sterne)", "Tipp", "with (?:one|1) click", "with one tap"],
	["Klick = weiter", "Antippen = weiter", "Click = next", "Tap = next"],
	["mit einem Klick", "mit einem Fingertipp", "", ""],
	["(?i)\\bNochmal klicken", "Noch mal antippen", "Click again", "Tap again"],
	["anklicken", "antippen", "(?i)then click Buy", "then tap Buy"],
	["Anklicken", "Antippen", "a clickable table of contents", "a table of contents you can tap"],
	["Den Filter mit der Maus", "Den Filter mit dem Finger", "with the mouse to the left", "with your finger to the left"],
	["Maus gedrückt halten", "Finger drauf halten", "Hold the mouse", "Hold your finger down"],
	["Maus auf (einen Knoten|ein Bild)(:| zeigt,)", "Tipp auf $1$2", "Mouse over a", "Tap a"],
	["Tipp auf (einen Knoten) zeigt,", "Tipp auf $1, dann siehst du,", "", ""],
	["Blättern: A / D, Mausrad\\noder die Knöpfe unten\\.", "Blättern: Tipp auf die rechte\noder linke Seite.", "Turn pages: A / D, mouse wheel\\nor the buttons below\\.", "Turn pages: tap the right\nor left page."],
	["\\[WASD\\] fahren, \\[Leertaste\\] hupen", "Joystick fahren, [Springen] hupen", "(?i)\\[WASD\\] (?:to )?drive, \\[Space\\] (?:to )?honk", "Joystick drives, [Jump] honks"],
	["Taste: \\[b\\](?:\\[H\\]|\\[%s\\]|%s)\\[/b\\]", "Knopf: [b]%s[/b]", "Key: \\[b\\]%s\\[/b\\]", "Button: [b]%s[/b]"],
	["\\[Leertaste\\] Kräftig abstoßen", "[Abstoßen] schaukelt höher", "\\[Space\\] Push off hard", "[Push off] swings higher"],
	["\\[Leertaste\\](?= stößt du dich ab)", "[Abstoßen]", "\\[Space\\](?= to push off)", "[Push off]"],
	["\\[Leertaste\\](?= im Takt, dann paddelt)", "[Paddeln]", "\\[Space\\](?= in rhythm to paddle)", "[Paddle]"],
	["\\[Leertaste\\](?= springst du ab)", "[Absteigen]", "\\[Space\\](?= to jump off)", "[Get off]"],
	["\\[Linksklick\\]", "[Axt]", "(?i)\\[Left[- ]click\\]", "[Axe]"],
	["Linksklick halten", "Axtknopf halten", "(?i)(hold|release) the left mouse button", "$1 [Axe]"],
	["Linksklick", "Axtknopf", "(?i)left[- ]click", "[Axe]"],
	["\\[Rechtsklick\\]", "[Waffe]", "(?i)\\[Right[- ]click\\]", "[Weapon]"],
	["Rechtsklick", "Waffen-Knopf", "(?i)right[- ]click", "[Weapon]"],
	["\\[Leertaste\\]", "[Springen]", "\\[Space\\]", "[Jump]"],
	["Leertaste", "Springen-Knopf", "\\bSpace\\b(?! (?:-?\\d|%d|per))", "[Jump]"],
	["\\.? Springen: absteigen", "", "\\.? Jump: get off", ""],  # am Handy heißt der Knopf dann selbst so
	["\\[E\\]", "[Benutzen]", "\\[E\\]", "[Use]"],
	["\\[Q\\]", "[Stamm]", "\\[Q\\]", "[Trunk]"],
	["\\[X\\]", "[Axtwurf]", "\\[X\\]", "[Axe throw]"],
	["\\[M\\]", "[Karte]", "\\[M\\]", "[Map]"],
	["WASD", "Joystick", "WASD", "the joystick"],
	["\\[[ZY]\\]", "[Tafel]", "\\[[ZY]\\]", "[Tablet]"],
	["[\\[(]H[\\])]", "[Mehr > Reiten]", "[\\[(]H[\\])]", "[More > Ride]"],
	["\\[G\\]", "[Haken]", "\\[G\\]", "[Hook]"],
	["Halte? \\[Strg\\]", "Drück [Schleichen]", "Hold \\[Ctrl\\]", "Press [Sneak]"],
	["\\[Strg\\]", "[Schleichen]", "\\[Ctrl\\]", "[Sneak]"],
	["\\[R\\]", "[Umdrehen]", "\\[R\\]", "[Turn]"],
	["\\[Tab\\]", "[Rucksack]", "\\[Tab\\]", "[Backpack]"],
	["\\[V\\]", "Der Knopf oben rechts", "\\[V\\]", "The button at the top right"],
	["\\[P\\]", "[Mehr > Kamera]", "\\[P\\]", "[More > Camera]"],
	["\\[K\\]", "[Mehr > Runen]", "\\[K\\]", "[More > Runes]"],
	["\\[B\\]", "[Mehr > Bauen]", "\\[B\\]", "[More > Build]"],
	["Drück kurz \\[U\\], dann pfeifst du, und deine Freunde sehen, wo du bist\\. Halt \\[U\\] gedrückt, dann rufst du deine Helfer\\.", "Mit [Mehr > Pfeifen] sehen deine Freunde, wo du bist. Mit [Mehr > Helfer rufen] rufst du deine Helfer.", "Tap \\[U\\] to whistle, so your friends see where you are\\. Hold \\[U\\] to call your helpers\\.", "[More > Whistle] shows your friends where you are. [More > Call helpers] calls your helpers."],
	["Kurz drücken: Du pfeifst, und deine Freunde sehen, wo du bist\\. Lange halten: Du rufst deine Helfer\\.", "Mit [Mehr > Pfeifen] sehen deine Freunde, wo du bist. Mit [Mehr > Helfer rufen] rufst du deine Helfer.", "Tap: you whistle and your friends see where you are\\. Hold: you call your helpers\\.", "[More > Whistle] shows your friends where you are. [More > Call helpers] calls your helpers."],
	["\\[U\\]", "[Mehr > Pfeifen]", "\\[U\\]", "[More > Whistle]"],
	["\\[O\\]", "[Mehr > Werte]", "\\[O\\]", "[More > Stats]"],
	["\\[L\\]", "[Mehr > Aufgaben]", "\\[L\\]", "[More > Tasks]"],
	["\\[J\\]", "[Mehr > Notizbuch]", "\\[J\\]", "[More > Notebook]"],
	["\\[T\\]", "[Mehr > Team]", "\\[T\\]", "[More > Team]"],
	["\\[C\\]", "[Mehr > Lupe]", "\\[C\\]", "[More > Zoom]"],
	["\\[Alt\\]", "[Mehr > Namen]", "\\[Alt\\]", "[More > Names]"],
	["\\[F2\\]", "[Mehr > Code]", "\\[F2\\]", "[More > Code]"],
	["\\[F4\\]", "[Mehr > Überspringen]", "\\[F4\\]", "[More > Skip]"],
	["\\bEsc\\b", "Zurück", "\\bEsc\\b", "Back"],
]
static var knopf_re := {}      # Sprache -> [[RegEx, neuer Text]]
static var knopf_merken := {}
static var knopf_da := RegEx.create_from_string("\\[(?!/|b\\]|color)|(?i:klick|click|WASD|Leertaste|Space|Esc|Taste|Key|Maus|mouse|\\bF[1-9]\\b|\\(Tab|\\(H\\)|hover)|Springen: ab|Jump: get")


## Kommazahl in einem fertigen Text: auf Deutsch 6,12, auf Englisch 6.12. Im Code und im Netz steht immer 6.12.
## Alles Übersetzte läuft von selbst hier durch, nur selbst gemalte Schrift und Schilder ohne Übersetzung rufen es auf.
## Kein Komma bekommen: 1.2.3 und Adressen, das Datum 02.01., "Version 1.1", Namen wie Mia1.5
static var komma_re := RegEx.create_from_string("(?<![\\d.,_A-Za-wyzÄÖÜäöüß])(?<!Version |Linux |Godot )(?!\\d\\d\\.\\d\\d\\. )(\\d+)\\.(\\d{1,2})(?!\\d|\\.\\d)")


static func komma(s: String) -> String:
	return s if englisch_an or not "." in s else komma_re.sub(s, "$1,$2", true)


static func fuer_finger(s: String, englisch: bool) -> String:
	if knopf_da.search(s) == null:
		return s
	var merk := s + ("e" if englisch else "d")
	if knopf_merken.has(merk):
		return knopf_merken[merk]
	if not knopf_re.has(englisch):
		var i := 2 if englisch else 0
		knopf_re[englisch] = KNOPF.filter(func(k): return k[i] != "").map(func(k): return [RegEx.create_from_string(k[i]), k[i + 1]])
	for k in knopf_re[englisch]:
		s = k[0].sub(s, k[1], true)
	if knopf_merken.size() > SPEICHER:
		knopf_merken.clear()
	knopf_merken[merk] = s
	return s


func _init() -> void:
	deutsch = nur_finger
	var d: Dictionary = {} if deutsch else JSON.parse_string(FileAccess.get_file_as_string(DATEI))
	if PLATTFORM.harmlos():
		var h: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HARMLOS))
		for k in h:
			d[k] = h[k][0 if deutsch else 1]
	if not d.is_empty():
		lernen(d)


func lernen(d: Dictionary) -> void:
	d = d.duplicate()
	for k: String in d.keys():  # die Taste malt die Anzeige oft selbst, dann fehlt sie im Text
		if k.begins_with("[E] ") and str(d[k]).begins_with("[E] ") and not d.has(k.substr(4)):
			d[k.substr(4)] = str(d[k]).substr(4)
	for k: String in d.keys():  # Karten setzen sich aus Stücken zusammen: jede Zeile auch einzeln kennen
		var von := k.split("\n")
		var nach := str(d[k]).split("\n")
		if von.size() > 1 and von.size() == nach.size():
			for i in von.size():
				if wort_re.search(von[i]) and not d.has(von[i]):
					d[von[i]] = nach[i]
	for roh: String in d:
		var k := roh if _teile(roh).size() == 1 else roh.strip_edges()  # gesucht wird immer ohne Rand
		var teile := _teile(k)
		if teile.size() == 1:
			voll[teile[0]] = str(d[roh]).replace("%%", "%")
			var kurz := teile[0].strip_edges()
			if kurz != teile[0] and not d.has(kurz):
				voll[kurz] = voll[teile[0]].strip_edges()
			if kurz.ends_with(":") and not d.has(kurz.left(-1)):  # "NEU IM CAMP: " + Name
				voll[kurz.left(-1)] = voll[teile[0]].strip_edges().trim_suffix(":")
			continue
		var laengstes := ""
		for t in teile:
			if t.length() > laengstes.length() and wort_re.search(t):
				laengstes = t
		if wort_re.search(laengstes) == null:
			continue  # "%s  %s" passt auf alles
		var re := "(?s)^"
		var i := 0
		for m in platz_re.search_all(k):
			if m.get_string() == "%%":
				continue
			re += _fest(teile[i]) + ("(-?[0-9]+)" if m.get_string().ends_with("d") else ("(-?[0-9.,]+)" if m.get_string().ends_with("f") else "(.*?)"))
			i += 1
		re += _fest(teile[i]) + "$"
		var anfang := teile[0].left(3) if teile[0].length() >= 3 else ""
		if not muster.has(anfang):
			muster[anfang] = []
		muster[anfang].append([RegEx.create_from_string(re), _teile(str(d[roh]) if k == roh else str(d[roh]).strip_edges()), laengstes, k.length(), k.contains("\n")])
	for a in muster:  # das genaueste Muster zuerst
		muster[a].sort_custom(func(x, y): return x[3] > y[3])
	for k: String in voll.keys():
		var gross := k.to_upper()
		if not voll.has(gross):
			voll[gross] = str(voll[k]).to_upper()
	for roh: String in d:  # tr("%d Prozent geschafft") % 5: der Satz kommt noch mit Platzhaltern an
		if _teile(roh).size() > 1:
			voll[roh] = str(d[roh])


## fester Text zwischen den Platzhaltern
func _teile(s: String) -> PackedStringArray:
	var aus := PackedStringArray()
	var ab := 0
	for m in platz_re.search_all(s):
		if m.get_string() == "%%":
			continue
		aus.append(s.substr(ab, m.get_start() - ab).replace("%%", "%"))
		ab = m.get_end()
	aus.append(s.substr(ab).replace("%%", "%"))
	return aus


static func _fest(s: String) -> String:
	var aus := ""
	for c in s:
		aus += ("\\" + c) if c in "\\^$.|?*+()[]{}/-" else c
	return aus


func _get_message(src: StringName, _ctx: StringName) -> StringName:
	var roh := String(src)
	var s := roh if deutsch and voll.is_empty() else englisch(roh)
	if finger:
		s = fuer_finger(s, not deutsch)
	elif not tasten.is_empty():
		s = tasten_text(s)
	s = verdecken(s)
	if deutsch:
		s = komma(s)
	if s != roh:
		if fertig.size() > SPEICHER:
			fertig.clear()
		fertig[s] = true
		fertig[s.to_upper()] = true
	return StringName(s)


func englisch(s: String, tiefe := 0) -> String:
	if voll.has(s):
		merken[voll[s]] = voll[s]
		return voll[s]
	if merken.has(s):
		return merken[s]
	if tiefe > 6 or fertig.has(s) or wort_re.search(s) == null:
		return s
	var e := _suchen(s, tiefe)
	if merken.size() > SPEICHER:
		merken.clear()
	merken[s] = e
	merken[e] = e  # Englisches nicht noch einmal übersetzen, wenn es in einem zusammengesetzten Text steckt
	return e


## "1 players" -> "1 player"
func _einzahl(s: String) -> String:
	var m := eins_re.search(s)
	if m == null:
		return s
	var w := m.get_string(2)
	var eins: String = {"leaves": "leaf", "entries": "entry", "trophies": "trophy", "axes": "axe"}.get(w, w.left(-1))
	return s.left(m.get_start(2)) + eins + _einzahl(s.substr(m.get_end(2)))


func _suchen(s: String, tiefe: int) -> String:
	var kern := s.strip_edges().lstrip("· -")
	if kern != s and kern != "":
		var i := s.find(kern)
		return s.left(i) + englisch(kern, tiefe + 1) + s.substr(i + kern.length())
	if s.length() > 2 and s.count("\"") == 2 and s[0] == "\"" and s.ends_with("\""):  # wörtliche Rede
		return "\"%s\"" % englisch(s.substr(1, s.length() - 2), tiefe + 1)
	var zeilen := s.contains("\n")
	for a in [s.left(3), ""]:
		for m in muster.get(a, []):
			if not s.contains(m[2]) or (zeilen and not m[4]):  # "%s von %s" darf nicht über mehrere Zeilen greifen
				continue
			if m[3] < 12 and (s.contains("·  ") or s.contains("[/")):  # "%s Geld" darf keine ganze Karte schlucken
				continue
			var t: RegExMatch = m[0].search(s)
			if t:
				var aus: String = m[1][0]
				for i in range(1, m[1].size()):
					var w := t.get_string(i)
					if not deutsch and w in ["e", "en", "n"] and wort_re.search(aus.right(2)):
						w = "s"  # deutsche Mehrzahl-Endung: "Geschenk%s" -> "gift%s"
					aus += englisch(w, tiefe + 1) + m[1][i]
				return aus if deutsch else _einzahl(aus)
	if s.begins_with("(") and s.find(")") == s.length() - 1:  # "(Kiefer)"
		return "(%s)" % englisch(s.substr(1, s.length() - 2), tiefe + 1)
	if zeilen:
		return "\n".join(Array(s.split("\n")).map(func(z): return englisch(z, tiefe + 1)))
	var tags := tag_re.search_all(s)
	if not tags.is_empty():
		var aus := ""
		var ab := 0
		for t in tags:
			aus += englisch(s.substr(ab, t.get_start() - ab), tiefe + 1) + t.get_string()
			ab = t.get_end()
		return aus + englisch(s.substr(ab), tiefe + 1)
	for tr_ in TRENNER:
		if s.contains(tr_):
			var teile := s.split(tr_)
			var satz: bool = tr_ in [". ", "! ", "? "]
			for i in teile.size():
				var mit: String = teile[i] + (tr_[0] if satz and i < teile.size() - 1 else "")
				var e := englisch(mit, tiefe + 1)
				teile[i] = e.left(-1) if satz and i < teile.size() - 1 and e.ends_with(tr_[0]) else e
			return tr_.join(teile)
	var z := zahl_re.search(s)  # "3 Harz", "4.21 K Stämme"
	if z:
		return z.get_string(1) + englisch(z.get_string(2), tiefe + 1)
	var i := s.rfind(" ")  # bekannter Anfang: "Holzaxt geschliffen" -> "Wooden Axe" + "sharpened"
	while i > 3:
		if voll.has(s.left(i)):
			return voll[s.left(i)] + " " + englisch(s.substr(i + 1), tiefe + 1)
		i = s.rfind(" ", i - 1)
	if offen_zeigen and not deutsch:
		print("OFFEN ", s.c_escape())
	return s


## "" = alles gut
func selbsttest() -> String:
	var t = get_script().new()
	t.deutsch = false
	t.voll = {}
	t.muster = {}
	t.merken = {}
	t.lernen({"Zone %d frei": "Zone %d open", "Bambus": "Bamboo", "[E] %s fällen": "[E] Chop %s", "%s hat %d %% mehr": "%s has %d %% more", "Weiter": "Go on", " kalt": " cold", "%d Stern%s": "%d star%s", "Fertig! Los.": "Done! Go.", "%s Geld": "%s money", "kostet %s Geld": "costs %s money", "[b]Weiter[/b] %d mal\nKalt": "[b]Go on[/b] %d times\nCold", "  (%d / %d Punkte)": "  (%d / %d points)", "NEU: ": "NEW: ", "%s  ·  %d von %d wach": "%s  ·  %d of %d awake"})
	for p in [["Zone 4 frei", "Zone 4 open"], ["Zone %d frei", "Zone %d open"], ["%s hat %d %% mehr", "%s has %d %% more"], ["[E] Bambus fällen", "[E] Chop Bamboo"], ["Bambus hat 5 % mehr", "Bamboo has 5 % more"], ["BAMBUS", "BAMBOO"],
			["[b]Weiter[/b]\nZone 2 frei", "[b]Go on[/b]\nZone 2 open"], ["  Weiter ", "  Go on "], ["12 / 30", "12 / 30"], ["Fertig! Los. Weiter", "Done! Go. Go on"], ["Mia", "Mia"], ["[b]Weiter[/b] %d mal\nBambus".replace("%d", "3"), "[b]Go on[/b] 3 times\nBamboo"], ["Bambus kalt", "Bamboo cold"], ["Bambus fällen", "Chop Bamboo"], ["(Bambus)", "(Bamboo)"], ["3 Bambus", "3 Bamboo"], ["4.21 K Bambus", "4.21 K Bamboo"], ["3 Sternen", "3 stars"], ["1 Stern", "1 star"], ["NEU: BAMBUS", "NEW: BAMBOO"], ["Bambus  ·  2 von 3 wach", "Bamboo  ·  2 of 3 awake"], ["[b]Bambus[/b]  ·  Weiter [b]3[/b]  (1 / 2 Punkte)", "[b]Bamboo[/b]  ·  Go on [b]3[/b]  (1 / 2 points)"], ["[b]Bambus[/b]  ·  kostet 3 Geld", "[b]Bamboo[/b]  ·  costs 3 money"]]:
		if t.englisch(p[0]) != p[1]:
			return "%s -> %s" % [p[0], t.englisch(p[0])]
	var war := englisch_an
	englisch_an = false
	for p in [["x3.98 → x4.26", "x3,98 → x4,26"], ["[b]4.21 K[/b] von -1.10 Mio.", "[b]4,21 K[/b] von -1,10 Mio."], ["Preis x4.2. Los", "Preis x4,2. Los"], ["02.01. um 02:31 Uhr", "02.01. um 02:31 Uhr"], ["24.12.2026", "24.12.2026"],
			["192.168.1.5:7000", "192.168.1.5:7000"], ["Version 1.1", "Version 1.1"], ["Zone 5. 3 Bäume", "Zone 5. 3 Bäume"], ["4,21 K", "4,21 K"]]:
		if komma(p[0]) != p[1]:
			englisch_an = war
			return "komma %s -> %s" % [p[0], komma(p[0])]
	englisch_an = true
	var eng := komma("x3.98")
	englisch_an = war
	return "" if eng == "x3.98" else "komma englisch " + eng
