extends RefCounted
## Prüfung für die Handy-Version: Welcher Text nennt nach sprache.fuer_finger() noch eine Taste, die Maus oder einen Klick?
## Liest alle Texte aus *.gd und uebersetzung/en.json. Läuft im Selbsttest mit und allein:
## godot --headless --path . --script res://fingertext_lauf.gd

const SPRACHE := preload("res://sprache.gd")
const VERDACHT := "\\[(?:[A-Z0-9^ß]|F\\d+|Tab|Esc|Strg|Ctrl|Alt|Shift|Space|Enter|\\d-\\d)\\]|(?i:klick|\\bclick|\\bTasten?\\b|\\bkeys?\\b|\\bMaus|mouse|scroll wheel|Leertaste|WASD|umschalttaste|pfeiltaste|arrow key|tastatur|keyboard)|\\b(?:Esc|Strg|Ctrl|Shift|Tab|Space(?! (?:%d|per))|Alt|F\\d{1,2})\\b|\\bA ?/ ?D\\b|[Dd]rück(?:t|e)? [A-Z0-9]\\b|[Pp]ress [A-Z0-9]\\b"


## Hier ist das Wort richtig: das Katzen-Märchen, der Knopf "Klick!", die Firewall beim Freund am PC, der Kreativ-Modus (nur am PC)
const RICHTIG := ["eine Maus gebracht", "brought a mouse", "Maus Mila", "Mila the mouse", "Klick! ", "Click! ", "Klick!", "Click!", "Windows-Firewall", "Windows firewall", "Fliegen: ", "Flying: ", "Tasten-Hilfe zeigen", "key help", "Key help", "Eine Maus! Sie", "A mouse! She", "Meister Maus", "Master Mouse", "schreit eine Maus", "A mouse over there", "EINE Maus! EIN", "ONE mouse! ONE", "einzige Maus", "single mouse"]
## Dateien mit Noten, Prüfregeln oder reinen PC-Listen (Tastenbelegung im Startmenü, Tasten-Hilfe auf F3)
const OHNE := ["fingertext.gd", "laufmess.gd", "meldungen.gd", "sprache.gd", "jukebox.gd", "gaensehaut.gd"]
const NUR_PC := ["Ruckel-Messung starten (F9)", "Ruckel-Messung beenden (F9)", "Ruckel-Messung läuft. Spiel ganz normal weiter. F9 beendet sie.", "TASTEN  (F3 aus)\n", "Mausrad: Kamera-Zoom", "Mausrad: Bauteil wählen", "Maus %d", "Maus-Tempo", "Rechtsklick: benutzen. Right-click", "F10: benutzen. F10", "Kamera-Abstand (Mausrad)", "Tasten", "Taste", "Maus", "Strg", "Klick auf eine Taste und drück dann die neue. [b]Esc[/b] bricht ab. Ist die Taste schon vergeben, tauschen die beiden.", "Alle Tasten wie am Anfang", "Maus: bewegen · Linksklick: %s · Rechtsklick: umdrehen · Mausrad: größer · [T] Stück spielen · [E] aufhören"]

static var noten_re := RegEx.create_from_string("^([A-GR]#?\\d?(-[\\d.]+)? ?)+$")  # "F4 A4-2" sind Töne, keine Tasten


static func reste() -> Array:
	var aus := []
	if not FileAccess.file_exists("res://touch.gd"):   # fertiges Spiel: der Quelltext liegt nicht im Paket
		return aus
	var code := ""
	var re := RegEx.create_from_string(VERDACHT)
	var text := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var da := {}
	for datei in DirAccess.get_files_at("res://"):
		if not datei.ends_with(".gd") or datei in OHNE:
			continue
		var nr := 0
		var inhalt := FileAccess.get_file_as_string("res://" + datei)
		code += inhalt
		for zeile in inhalt.split("\n"):
			nr += 1
			if zeile.strip_edges().begins_with("#"):
				continue
			for m in text.search_all(zeile):
				if " " in m.get_string(1).strip_edges() or "[" in m.get_string(1) or m.get_string(1).length() > 8:  # Wörter wie "key" sind Code
					_pruefe(m.get_string(1), false, "%s:%d" % [datei, nr], re, da, aus)
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://uebersetzung/en.json"))
	for k in d:
		if not "chlüssel" in k and not k in NUR_PC and not RICHTIG.any(func(w): return k.begins_with(w)) and code.contains(k.c_escape().replace("\\'", "'")):  # Schlüssel heißt auch "key"; was im Code fehlt, sieht niemand
			_pruefe(str(d[k]).c_escape(), true, "en.json", re, da, aus)
	# jeder genannte Knopf muss auf dem Bildschirm auch so heißen, in beiden Sprachen
	var touch := FileAccess.get_file_as_string("res://touch.gd")
	var name_re := RegEx.create_from_string("\\[([^\\]]+)\\]")
	var englisch := []
	for zeile in SPRACHE.KNOPF:
		for m in name_re.search_all(zeile[1]):
			var nm := m.get_string(1).trim_prefix("Mehr > ")
			englisch.append(str(d.get(nm, nm)))
			if not nm in ["b", "/b", "+", "-"] and not touch.contains("\"%s\"" % nm) and not touch.contains("◀ " + nm):
				aus.append("Knopf fehlt in touch.gd: " + nm)
	for zeile in SPRACHE.KNOPF:
		for m in name_re.search_all(zeile[3]):
			var nm := m.get_string(1).trim_prefix("More > ")
			if not nm in englisch and not nm in ["b", "/b", "+", "-", "Pose"]:
				aus.append("Knopf heißt auf Englisch anders: " + nm)
	return aus


static func _pruefe(roh: String, englisch: bool, wo: String, re: RegEx, da: Dictionary, aus: Array) -> void:
	var s := roh.c_unescape()
	if englisch:
		s = s.replace("taste", "")
	s = s.replace("|", "")  # Silben im Karaoke
	if noten_re.search(s) or re.search(s) == null or da.has(s) or s in NUR_PC or RICHTIG.any(func(w): return s.begins_with(w) or (w.length() > 8 and w in s)):
		return
	da[s] = true
	var neu: String = SPRACHE.fuer_finger(s, englisch)
	if re.search(neu.replace("[Klick!]", "").replace("[Click!]", "")):
		aus.append("%s: %s" % [wo, neu.c_escape()])
