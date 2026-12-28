extends Node
## Startet das Spiel. Liegt ein heruntergeladenes Update bereit, wird es vorher geladen.

const BUILD_VERSION := 211  # Spiel-Version, die in dieser .exe oder Handy-Datei steckt


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://grafik.cfg"))  # komfort.gd legt es wieder an: startet das Spiel damit nicht, gilt beim nächsten Mal wieder das normale Zeichnen
	var pck := "user://update.pck"
	# Update 167: im selben Ordner liegt vielleicht das Update der ganzen Version. Dasselbe wie probe.ist(),
	# aber hier selbst geprüft: was boot.gd vor dem Update lädt, bleibt sonst für immer alt.
	var probe := OS.has_feature("probe") or OS.get_cmdline_user_args().has("--probe")
	probe = probe or OS.has_feature("steam") or OS.get_cmdline_user_args().has("--steam")  # Steam lädt Updates selbst (wie plattform.steam)
	if not probe:
		_finish_pending()
	var ver := int(FileAccess.get_file_as_string("user://update_version.txt")) if FileAccess.file_exists("user://update_version.txt") else 0
	# Zweimal hintereinander kam das Spiel mit diesem Update nicht bis ins Menü (main._ready löscht den Zähler):
	# dann ohne. Das Menü holt sich danach das nächste, sonst ginge das Spiel nie wieder auf.
	var zaehler := "user://update_start.txt"
	var mal := int(FileAccess.get_file_as_string(zaehler)) if FileAccess.file_exists(zaehler) else 0
	if not probe and mal >= 2 and FileAccess.file_exists(pck):
		_update_weg(pck, ver)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(zaehler))
	if not probe and ver > BUILD_VERSION and FileAccess.file_exists(pck):
		var f := FileAccess.open(zaehler, FileAccess.WRITE)
		if f:
			f.store_string(str(mal + 1))
			f.close()
		if not ProjectSettings.load_resource_pack(pck, true):
			_update_weg(pck, ver)  # kaputtes Update: ohne starten
	await _vollbild()
	_startbild()
	await get_tree().process_frame
	await get_tree().process_frame  # erst wenn das Bild wirklich da ist: das Laden danach hält das Spiel an
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")


## Update 196: ist die Datei heil und startet trotzdem nicht, merkt sich main._check_update die Nummer. Sonst lädt das Menü sofort
## dieselbe wieder und startet neu, ohne Ende. Ist nur die Datei beschädigt, hilft neues Laden: dann merkt es sich nichts.
func _update_weg(pck: String, ver: int) -> void:
	if load("res://updatepruef.gd").pck_ok(pck):
		var f := FileAccess.open("user://update_kaputt.txt", FileAccess.WRITE)
		if f:
			f.store_string(str(ver))
			f.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pck))


## Am PC im Fenster starten; Vollbild nur, wer es in den Einstellungen gewählt hat
func _vollbild() -> void:
	if OS.has_feature("mobile") or DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().is_empty():
		return
	var cf := ConfigFile.new()
	cf.load("user://einstellungen.cfg")  # fehlt sie, gilt der Standard
	var bs = load("res://bildschirm.gd")
	var fenster = cf.get_value("einstellungen", "fenster", [])
	bs.setzen(bs.vollbild_gewollt(cf), fenster if fenster is Array else [])
	for i in 5:  # das Laden danach hält das Spiel an: vorher muss die neue Größe überall angekommen sein
		await get_tree().process_frame


## Steht, bis das Menü da ist (vorher blieb der Bildschirm so lange leer)
func _startbild() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.07, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	titelbild(bg)
	var hoch := get_viewport().get_visible_rect().size.y
	var schild := TextureRect.new()  # Runde 212: das geschnitzte Namensschild hängt oben in der Mitte (wie menues.gd _titelbild)
	schild.texture = load("res://ui/menue_schild.png")
	schild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	schild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	schild.set_anchors_preset(Control.PRESET_FULL_RECT)
	schild.anchor_top = -0.01
	schild.anchor_bottom = 0.3
	bg.add_child(schild)
	for z in [["Der Dschungel wächst ..." if OS.get_locale_language() == "de" else "The jungle is growing ...", 0.045, Color(1, 0.95, 0.85), 0.44]]:
		var l := Label.new()
		l.text = z[0]
		l.add_theme_font_override("font", load("res://fonts/Fredoka-Bold.ttf"))
		l.add_theme_font_size_override("font_size", int(hoch * z[1]))
		l.add_theme_color_override("font_color", z[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_top = hoch * z[3] * 2.0
		l.add_theme_constant_override("outline_size", int(hoch * 0.022))
		l.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.03))
		bg.add_child(l)


## Update 167: das Titelbild (art/titelbild.py) füllt den ganzen Bildschirm, ebenso in menues.ladebild.
## Absichtlich doppelt: nach einem Update läuft noch das alte boot.gd aus der exe, darum darf kein anderes Skript etwas daraus rufen.
func titelbild(bg: Control) -> void:
	var t := TextureRect.new()
	t.texture = load("res://ui/titel.jpg")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(t)


## Ein fertig geladenes Update, das im laufenden Spiel nicht ersetzt werden konnte
## (Windows sperrt die offene update.pck), wird hier eingesetzt, bevor etwas geladen ist.
func _finish_pending() -> void:
	if not FileAccess.file_exists("user://update_pending.txt") or not FileAccess.file_exists("user://update.tmp"):
		return
	var dir := ProjectSettings.globalize_path("user://")
	var want := FileAccess.get_file_as_string("user://update_pending.txt").strip_edges()
	DirAccess.remove_absolute(dir + "update.pck")
	if DirAccess.rename_absolute(dir + "update.tmp", dir + "update.pck") == OK:
		var f := FileAccess.open("user://update_version.txt", FileAccess.WRITE)
		if f:
			f.store_string(want)
			f.close()
	DirAccess.remove_absolute(dir + "update_pending.txt")
