extends RefCounted
## Update 166: "Welt mitnehmen", vom PC aufs Handy und zurück, ohne fremden Rechner dazwischen.
## Weg 1: gleiches WLAN. Wer einer Welt beitritt, bekommt seit 158 von allein eine Kopie (netzwelt.gd, weltkopie.gd).
## Weg 2: als Datei (<Name>.dsw = gepackter Spielstand). Beim Öffnen prüft weltkopie.ablegen() alles: nichts Fremdes kommt durch,
## und gibt es schon eine andere Fassung, fragt weltwahl.gd, welche man behalten will. Nie geht etwas verloren.

const KOPIE := preload("res://weltkopie.gd")
const SPEICHER := preload("res://speicher.gd")
const WELTEN := preload("res://welten.gd")


## Packt eine Welt. Leer, wenn sie noch nie mit Update 158 oder neuer gespielt wurde.
static func packen(pfad: String) -> PackedByteArray:
	var text := JSON.stringify(SPEICHER.lesen(pfad).daten)
	return KOPIE.packen(text) if not KOPIE.pruefen(text).is_empty() else PackedByteArray()


## Antwort wie weltkopie.ablegen(), dazu "eigene": auf diesem Gerät zuletzt selbst gespielt
static func auspacken(roh: PackedByteArray, orte: Array) -> String:
	if roh.size() < 18 or roh.size() > KOPIE.MAX_GEPACKT or roh[0] != 0x1f or roh[1] != 0x8b or roh.decode_u32(roh.size() - 4) > KOPIE.MAX_ROH:
		return "schlecht"
	var d := KOPIE.pruefen(roh.decompress_dynamic(KOPIE.MAX_ROH, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	if d.is_empty():
		return "schlecht"
	if d.prog.welt.wer == KOPIE.ich():
		return "eigene"
	return KOPIE.ablegen(roh, d.prog.welt.id, KOPIE._sha(roh), orte)


const SAETZE := {
	"neu": "Geschafft! Die Welt steht jetzt bei deinen Welten, unter Welten mit Freunden.",
	"neuer": "Geschafft! Deine Welt ist jetzt auf dem neuesten Stand.",
	"gleich": "Diese Welt hast du schon, genau so.",
	"aelter": "Dein Stand hier ist neuer. Es bleibt alles, wie es ist.",
	"streit": "Du hast auf beiden Geräten weitergespielt. Geh zu deinen Welten und such dir aus, welche du behältst.",
	"eigene": "Diese Datei kommt von diesem Gerät. Öffne sie auf dem anderen.",
	"schlecht": "Das ist keine Welt aus diesem Spiel, oder die Datei ist kaputt.",
}


# ================================================================ Seite im Startmenü

static func seite(main: Node, v: VBoxContainer) -> void:
	var s: Node = main.startmenu
	if main.mobile:
		v = preload("res://weltwahl.gd").rollbar(v)
		v.get_parent().custom_minimum_size = Vector2(0, 330)
	_weg(main, v, "Am einfachsten: beide Geräte im gleichen WLAN", ["1.  Starte die Welt auf dem Gerät, auf dem du sie hast.", "2.  Geh auf dem anderen Gerät zu Mit Freunden spielen und tritt deiner Welt bei.", "3.  Warte eine Minute. Die Welt wird von allein kopiert und steht dann bei deinen Welten."])
	var k := _weg(main, v, "Oder als Datei, zum Beispiel per USB-Kabel oder Mail an dich selbst", ["1.  Speichere hier deine Welt als Datei.", "2.  Bring die Datei auf das andere Gerät.", "3.  Drück dort auf Datei öffnen."])
	var ant: Label = s._satz(v, "", 19)
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 10)
	k.add_child(r)
	for i in 3:
		var pfad: String = main._slot_path(i)
		if SPEICHER.gibt_es(pfad):
			var b: Button = s._knopf(r, tr_("%s speichern") % s._welt_name(i, s._kurz(i)), 18, 52, func(): _sichern(main, pfad, ant))
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	s._knopf(r, "Datei öffnen", 18, 52, func(): _oeffnen(main, ant))
	s._knopf(v, "Alle Welten", 20, 54, func(): s.zeig("welten")).theme_type_variation = "GhostButton"


static func tr_(t: String) -> String:
	return TranslationServer.translate(t)


static func _weg(main: Node, v: Node, titel: String, schritte: Array) -> VBoxContainer:
	var k := PanelContainer.new()
	k.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card"))
	v.add_child(k)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 3)
	k.add_child(b)
	for i in schritte.size() + 1:
		var l: Label = main.guistil._label(b, titel if i == 0 else schritte[i - 1], 22 if i == 0 else 18, main.guistil.INK, i == 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


static func _sichern(main: Node, pfad: String, ant: Label) -> void:
	var roh := packen(pfad)
	if roh.is_empty():
		ant.text = "Spiel diese Welt erst einmal kurz. Danach kannst du sie mitnehmen."
		return
	var n: String = WELTEN.kurz(SPEICHER.lesen(pfad).daten).name
	n = (n if n != "" else "Dschungelsaege").validate_filename() + ".dsw"
	_fenster(main, true, n, func(ziel: String):
		var f := FileAccess.open(ziel, FileAccess.WRITE)
		if f == null or not f.store_buffer(roh):
			ant.text = "Das Speichern hat nicht geklappt. Nimm den Weg über das WLAN."
			return
		f.close()
		ant.text = "Gespeichert. Bring die Datei jetzt auf das andere Gerät.", ant)


static func _oeffnen(main: Node, ant: Label) -> void:
	_fenster(main, false, "", func(ort: String):
		var f := FileAccess.open(ort, FileAccess.READ)
		if f == null or f.get_length() > KOPIE.MAX_GEPACKT:
			ant.text = SAETZE.schlecht
			return
		ant.text = SAETZE[auspacken(f.get_buffer(f.get_length()), main.netzwelt._orte())], ant)


## Das Datei-Fenster vom Gerät
static func _fenster(main: Node, sichern: bool, name: String, cb: Callable, ant: Label) -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		var fd := FileDialog.new()
		fd.access = FileDialog.ACCESS_FILESYSTEM
		fd.file_mode = FileDialog.FILE_MODE_SAVE_FILE if sichern else FileDialog.FILE_MODE_OPEN_FILE
		fd.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
		fd.current_file = name
		fd.filters = ["*.dsw"]
		main.add_child(fd)
		fd.file_selected.connect(func(p):
			cb.call(p)
			fd.queue_free())
		fd.canceled.connect(fd.queue_free)
		fd.popup_centered(Vector2i(760, 480))
		return
	var ok := DisplayServer.file_dialog_show(tr_("Welt mitnehmen"), OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), name, false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE if sichern else DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
		[] if OS.has_feature("mobile") else ["*.dsw"], func(gut: bool, pfade: PackedStringArray, _filter: int):
			if gut and not pfade.is_empty() and is_instance_valid(ant):
				cb.call(pfade[0]))
	if ok != OK:
		ant.text = "Hier geht das leider nicht. Nimm den Weg über das WLAN."


# ================================================================ Prüfen

static func selbsttest() -> Array:
	var f := []
	var echt := KOPIE.ordner
	KOPIE.ordner = "user://umzug_probe"
	DirAccess.make_dir_recursive_absolute(KOPIE.ordner)
	var prog := {}
	KOPIE.anfang(prog, "Adrian")
	KOPIE.weiter(prog)
	var datei := KOPIE.ordner + "/eigene.json"
	SPEICHER.schreiben(datei, KOPIE._probe(prog, 12.0))
	if auspacken(packen(datei), []) != "eigene":
		f.append("umzug eigene")
	prog.welt.wer = "dddddddddddddddd"      # kommt vom anderen Gerät
	SPEICHER.schreiben(datei, KOPIE._probe(prog, 34.0))
	var roh := packen(datei)
	var a := [auspacken(roh, []), auspacken(roh, []), auspacken(PackedByteArray([1, 2, 3]), []), auspacken(KOPIE.packen("[1]"), [])]
	if a != ["neu", "gleich", "schlecht", "schlecht"]:
		f.append("umzug %s" % [a])
	for d in KOPIE._dateien():
		DirAccess.remove_absolute(KOPIE.ordner + "/" + d)
	DirAccess.remove_absolute(KOPIE.ordner)
	KOPIE.ordner = echt
	return f
