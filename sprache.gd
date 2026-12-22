extends Translation
## Englisch: übersetzt fertige deutsche Texte erst beim Anzeigen. Godot fragt für jedes Label, jeden Knopf und jedes Schild
## in der Welt hier nach (_get_message), im Code bleibt alles deutsch. Mitspieler sehen so jeder seine Sprache.
## uebersetzung/en.json: {deutscher Text aus dem Code: Englisch}, mit denselben Platzhaltern (%s, %d ...).
## Texte ohne Platzhalter werden nachgeschlagen, die anderen über Muster erkannt ("Zone %d frei" passt auf "Zone 4 frei").
## Selbst gemalte Schrift (draw_string) muss tr(...) aufrufen.

const DATEI := "res://uebersetzung/en.json"
const TRENNER := ["[E] ", " – ", "▼ ", "▲ ", "★ ", "✓ ", "○ ", "• ", "« ", " »", "  ·  ", " · ", "   ", "  ", ": ", ". ", "! ", "? ", ", ", " + "]
const SPEICHER := 6000

static var an: Translation = null
static var finger := false   # Handy: "[E]" und "Linksklick" heißen wie die Knöpfe auf dem Bildschirm (touch.gd)
static var nur_finger := false
static var offen_zeigen := "--englisch" in OS.get_cmdline_user_args()  # Kontrolle: was noch fehlt

var voll := {}      # ganzer Text -> Englisch
var muster := {}    # Anfang (3 Zeichen, "" = beginnt mit Platzhalter) -> [[RegEx, englische Teile, längstes festes Stück]]
var merken := {}
var platz_re := RegEx.create_from_string("%[-+0-9.]*[sdfx%]")
var tag_re := RegEx.create_from_string("\\[/?(?:b|i|u|bgcolor|center|color|img|font_size|right|url)\\b[^\\]]*\\]")
var zahl_re := RegEx.create_from_string("(?s)^([-+x×~]?[0-9][0-9.,]*(?: [KMBTx](?= ))?[x×%]? +)(.+)$")
var wort_re := RegEx.create_from_string("[A-Za-zÄÖÜäöüß]{2}")


## Sprache umschalten: 0 = Deutsch, 1 = Englisch
static func setzen(i: int) -> void:
	if an:
		TranslationServer.remove_translation(an)
		an = null
	TranslationServer.set_locale("de")  # ohne echten Wechsel meldet Godot den fertigen Schildern nichts (englischer Rechner)
	if i == 1 or finger:
		nur_finger = i != 1
		TranslationServer.set_locale("en" if nur_finger else "de")
		an = new()
		an.locale = "de" if nur_finger else "en"
		TranslationServer.add_translation(an)
	TranslationServer.set_locale("en" if i == 1 else "de")


## beim Beenden: sonst räumt Godot die Übersetzung zu spät weg und stürzt ab
static func weg() -> void:
	if an:
		TranslationServer.remove_translation(an)
		an = null


## Handy: Taste am PC -> Knopf auf dem Bildschirm [Muster, deutsch, englisch]. Von oben nach unten, das Genaueste zuerst
const KNOPF := [["\\[Mausrad-Klick\\]|\\[Mouse wheel click\\]", "[Helfer]", "[Helpers]"], ["(?i)Mausrad-Klick|mouse wheel click|wheel click", "Helfer-Knopf", "helper button"],
	["\\[Linksklick\\]|\\[Left[- ]click\\]", "[Axt]", "[Axe]"], ["Linksklick", "Axt-Knopf", ""], ["(?i)left[- ]click", "", "axe button"],
	["\\[Rechtsklick\\]|\\[Right[- ]click\\]", "[Waffe]", "[Weapon]"], ["Rechtsklick", "Waffen-Knopf", ""], ["(?i)right[- ]click", "", "weapon button"],
	["\\[Leertaste\\]|\\[Space\\]", "[Springen]", "[Jump]"], ["Leertaste", "Springen-Knopf", ""], ["\\bSpace\\b", "", "jump button"],
	["WASD", "Joystick", "joystick"], ["(Taste|Key) N\\b|\\[N\\]", "[Affen-Sache]", "[Monkey item]"],
	["\\[E\\]", "[Benutzen]", "[Use]"], ["\\[Q\\]", "[Stamm]", "[Log]"], ["\\[X\\]", "[Axtwurf]", "[Axe throw]"], ["\\[M\\]", "[Karte]", "[Map]"],
	["\\[Z\\]|\\[Y\\]", "[Tafel]", "[Tablet]"], ["\\[Tab\\]", "[Rucksack]", "[Backpack]"], ["\\[V\\]", "[Ansicht]", "[View]"], ["\\[P\\]", "[Kamera]", "[Camera]"],
	["\\[K\\]", "[Juwelen]", "[Jewels]"], ["\\[B\\]", "[Bauen]", "[Build]"], ["\\[H\\]", "[Reiten]", "[Ride]"], ["\\[G\\]", "[Haken]", "[Hook]"],
	["\\[O\\]", "[Werte]", "[Stats]"], ["\\[L\\]", "[Aufgaben]", "[Tasks]"], ["\\[J\\]", "[Tagebuch]", "[Diary]"], ["\\[T\\]", "[Team]", "[Team]"],
	["\\[C\\]", "[Lupe]", "[Zoom]"], ["\\[U\\]", "[Umziehen]", "[Move]"], ["\\[(Strg|Ctrl)\\]", "[Schleichen]", "[Sneak]"], ["\\[Alt\\]", "[Namen]", "[Names]"],
	["\\[F4\\]", "[Überspringen]", "[Skip]"], ["\\[F2\\]", "[Code]", "[Code]"], ["\\[R\\]", "[Drehen]", "[Turn]"], ["\\bEsc\\b", "Zurück", "Back"]]
static var knopf_re: Array = []
static var knopf_da := RegEx.create_from_string("(?i)\\[|klick|click|WASD|Leertaste|Space|Esc|Taste|Key")


static func fuer_finger(s: String, englisch: bool) -> String:
	if knopf_da.search(s) == null:
		return s
	if knopf_re.is_empty():
		knopf_re = KNOPF.map(func(k): return RegEx.create_from_string(k[0]))
	for i in KNOPF.size():
		var neu: String = KNOPF[i][2 if englisch else 1]
		if neu != "":
			s = knopf_re[i].sub(s, neu, true)
	return s


func _init() -> void:
	if nur_finger:
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(DATEI))
	if d is Dictionary:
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
	var s := String(src) if nur_finger else englisch(String(src))
	return StringName(fuer_finger(s, not nur_finger) if finger else s)


func englisch(s: String, tiefe := 0) -> String:
	if voll.has(s):
		return voll[s]
	if merken.has(s):
		return merken[s]
	if tiefe > 6 or wort_re.search(s) == null:
		return s
	var e := _suchen(s, tiefe)
	if merken.size() > SPEICHER:
		merken.clear()
	merken[s] = e
	return e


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
					if w in ["e", "en", "n"] and wort_re.search(aus.right(2)):
						w = "s"  # deutsche Mehrzahl-Endung: "Geschenk%s" -> "gift%s"
					aus += englisch(w, tiefe + 1) + m[1][i]
				return aus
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
	var z := zahl_re.search(s)  # "3 Baumharz", "4.21 K Stämme"
	if z:
		return z.get_string(1) + englisch(z.get_string(2), tiefe + 1)
	var i := s.rfind(" ")  # bekannter Anfang: "Holzaxt geschliffen" -> "Wooden Axe" + "sharpened"
	while i > 3:
		if voll.has(s.left(i)):
			return voll[s.left(i)] + " " + englisch(s.substr(i + 1), tiefe + 1)
		i = s.rfind(" ", i - 1)
	if offen_zeigen:
		print("OFFEN ", s.c_escape())
	return s


## "" = alles gut
func selbsttest() -> String:
	var t = get_script().new()
	t.voll = {}
	t.muster = {}
	t.merken = {}
	t.lernen({"Zone %d frei": "Zone %d open", "Bambus": "Bamboo", "[E] %s fällen": "[E] Chop %s", "%s hat %d %% mehr": "%s has %d %% more", "Weiter": "Go on", " kalt": " cold", "%d Stern%s": "%d star%s", "Fertig! Los.": "Done! Go.", "%s Geld": "%s money", "kostet %s Geld": "costs %s money", "[b]Weiter[/b] %d mal\nKalt": "[b]Go on[/b] %d times\nCold", "  (%d / %d Punkte)": "  (%d / %d points)", "NEU: ": "NEW: ", "%s  ·  %d von %d wach": "%s  ·  %d of %d awake"})
	for p in [["Zone 4 frei", "Zone 4 open"], ["[E] Bambus fällen", "[E] Chop Bamboo"], ["Bambus hat 5 % mehr", "Bamboo has 5 % more"], ["BAMBUS", "BAMBOO"],
			["[b]Weiter[/b]\nZone 2 frei", "[b]Go on[/b]\nZone 2 open"], ["  Weiter ", "  Go on "], ["12 / 30", "12 / 30"], ["Fertig! Los. Weiter", "Done! Go. Go on"], ["Mia", "Mia"], ["[b]Weiter[/b] %d mal\nBambus".replace("%d", "3"), "[b]Go on[/b] 3 times\nBamboo"], ["Bambus kalt", "Bamboo cold"], ["Bambus fällen", "Chop Bamboo"], ["3 Bambus", "3 Bamboo"], ["4.21 K Bambus", "4.21 K Bamboo"], ["3 Sternen", "3 stars"], ["1 Stern", "1 star"], ["NEU: BAMBUS", "NEW: BAMBOO"], ["Bambus  ·  2 von 3 wach", "Bamboo  ·  2 of 3 awake"], ["[b]Bambus[/b]  ·  Weiter [b]3[/b]  (1 / 2 Punkte)", "[b]Bamboo[/b]  ·  Go on [b]3[/b]  (1 / 2 points)"], ["[b]Bambus[/b]  ·  kostet 3 Geld", "[b]Bamboo[/b]  ·  costs 3 money"]]:
		if t.englisch(p[0]) != p[1]:
			return "%s -> %s" % [p[0], t.englisch(p[0])]
	return ""
