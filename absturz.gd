extends Node
## Update 158 Fehlerbericht: geht das Spiel einfach aus, bietet der nächste Start einen kurzen Bericht zum Kopieren an.
## Es wird nie etwas verschickt. Der Bericht enthält keine Ordner, Namen, Codes oder Adressen.
## Merker: MARKE liegt da, solange das Spiel läuft. Sauberes Beenden nimmt sie weg, am Handy auch das Wegwischen.

const MARKE := "user://laeuft.cfg"
const PROTOKOLLE := "user://logs"
const ORDNER := "user://fehlerberichte"
const ZEILEN := 30
const TAKT := 20.0

var main: Node
var acc := TAKT


## Beim Start (main._ready): gab es einen Absturz, liegt der Bericht danach in Engine-Meta "absturz"
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.get_cmdline_user_args().is_empty() and not "--absturztest" in OS.get_cmdline_user_args():  # Testläufe werden oft hart beendet
		set_process(false)
		return
	if FileAccess.file_exists(MARKE) and not Engine.has_meta("absturz_geprueft"):
		Engine.set_meta("absturz", _bericht(MARKE))
	Engine.set_meta("absturz_geprueft", true)
	_merken()


func _exit_tree() -> void:
	if is_processing():
		_marke_weg()


func _notification(was: int) -> void:
	if not is_inside_tree() or not is_processing():
		return
	if was == NOTIFICATION_APPLICATION_PAUSED:
		_marke_weg()
	elif was == NOTIFICATION_APPLICATION_RESUMED:
		_merken()


func _process(delta: float) -> void:
	acc += delta
	if acc > TAKT and main.in_game:
		acc = 0.0
		_merken()


func _marke_weg() -> void:
	if FileAccess.file_exists(MARKE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MARKE))


## Was gerade los war: nur Zahlen und feste Wörter
func _merken(pfad := MARKE) -> void:
	var cf := ConfigFile.new()
	cf.set_value("lauf", "version", main.VERSION)
	cf.set_value("lauf", "minuten", int(Time.get_ticks_msec() / 60000.0))
	var wo := tr("Hauptmenü")
	if main.in_game and multiplayer.has_multiplayer_peer():
		wo = tr("%s, %d Spieler, Zone %d, Fenster %s") % [tr("eigene Welt") if multiplayer.is_server() else tr("zu Besuch"), main.players_node.get_child_count(), main.unlocked_zone, main.overlay_kind if main.overlay_kind != "" else tr("keins")]
	cf.set_value("lauf", "wo", wo)
	cf.set_value("lauf", "bild", tr("Grafik %d, %d Bilder pro Sekunde") % [int(main.cfg.quality), int(Engine.get_frames_per_second())])
	cf.save(pfad)


## Knopf "Fehler melden" in der Pause: Bild und Text in ORDNER, der Text dazu in die Zwischenablage. Verschickt wird nichts.
func melden() -> String:
	var stand := "user://melden.cfg"
	_merken(stand)
	var text := _bericht(stand, _protokoll("godot.log"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(stand))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ORDNER))
	var pfad := ORDNER + "/" + Time.get_datetime_string_from_system().replace(":", "-")
	if DisplayServer.get_name() != "headless":
		main.overlay_layer.visible = false  # aufs Bild soll das Spiel, nicht das Pause-Fenster
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		main.get_viewport().get_texture().get_image().save_png(pfad + ".png")
		main.overlay_layer.visible = true
		DisplayServer.clipboard_set(text)
	var f := FileAccess.open(pfad + ".txt", FileAccess.WRITE)
	if f:
		f.store_string(text)
	if not main.mobile and OS.get_cmdline_user_args().is_empty():
		OS.shell_open(ProjectSettings.globalize_path(ORDNER))
	return pfad


func _bericht(marke: String, protokoll := _letztes_protokoll()) -> String:
	var cf := ConfigFile.new()
	cf.load(marke)
	var geheim: Array = [str(main.cfg.name), OS.get_environment("USERNAME"), OS.get_environment("USER"), OS.get_environment("COMPUTERNAME")] + main.stats.keys()
	if main.einladen:
		geheim.append(str(main.einladen.code))
		for f in main.einladen.gemerkt:
			geheim.append_array([str(f.name), str(f.code)])
	var t := tr("Tree's a Crowd, Fehlerbericht\nVersion %s, %s %s\nGrafikkarte: %s\nProzessor: %s, %d Kerne\nGespielt: %s Minuten, %s\n%s\n") % [
		cf.get_value("lauf", "version", "?"), OS.get_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), OS.get_processor_name(), OS.get_processor_count(),
		cf.get_value("lauf", "minuten", "?"), cf.get_value("lauf", "wo", "?"), cf.get_value("lauf", "bild", "?")]
	var z := fehlerzeilen(protokoll)
	return sauber(t + (tr("Letzte Fehler:") + "\n" + "\n".join(z) if not z.is_empty() else tr("Keine Fehler im Protokoll.")), geheim)


## godot.log gehört schon zu diesem Start, das vorige trägt die Zeit im Namen
func _letztes_protokoll() -> String:
	if not DirAccess.dir_exists_absolute(PROTOKOLLE):
		return ""
	var da := Array(DirAccess.get_files_at(PROTOKOLLE)).filter(func(d: String): return d.ends_with(".log") and d != "godot.log")
	da.sort()
	return "" if da.is_empty() else _protokoll(str(da.back()))


func _protokoll(datei: String) -> String:
	var f := FileAccess.open(PROTOKOLLE + "/" + datei, FileAccess.READ)
	if f == null:
		return ""
	f.seek(maxi(0, f.get_length() - 200000))
	return f.get_buffer(200000).get_string_from_utf8()


## Nur Fehlerzeilen und wo sie passiert sind, jede einmal, die letzten ZEILEN
static func fehlerzeilen(protokoll: String) -> Array:
	var re := RegEx.create_from_string("^(SCRIPT ERROR|USER ERROR|ERROR|CrashHandlerException|handle_crash|\\[\\d+\\]|\\s+at: |\\s+\\[\\d+\\])")
	var out := []
	for z in protokoll.split("\n"):
		z = z.strip_edges(false, true).left(220)
		if re.search(z):
			out.erase(z)
			out.append(z)
	return out.slice(-ZEILEN)


## Ordner, Adressen, Codes und Namen raus
static func sauber(t: String, geheim: Array) -> String:
	for r in [["(?i)\\b[a-z]:[\\\\/](?!/)(?:[^\\\\/\\n:*?\"<>|]+[\\\\/])*", ""], ["(?<![\\w:/.])/(?:[^/\\n:]+/)+", ""], ["user://[^\\s'\")]*", "(Spielordner)"],
			["\\b\\d{1,3}(?:\\.\\d{1,3}){3}\\b(?!\\.)", "(Adresse)"], ["\\b(?:[0-9a-fA-F]{1,4}:){3,7}[0-9a-fA-F]{0,4}", "(Adresse)"], ["\\b[A-Z0-9]{3}-[A-Z0-9]{3,4}\\b", "(Code)"]]:
		t = RegEx.create_from_string(r[0]).sub(t, r[1], true)
	for g in geheim:
		if str(g).strip_edges().length() >= 3:
			t = t.replacen(str(g).strip_edges(), "(Name)")
	return t


# ---------------------------------------------------------------- Prüfen (main --selftest)

func selbsttest() -> Array:
	var f := []
	var log_text := "Menü: hallo\nERROR: Kaputt bei C:\\Users\\Max Muster\\AppData\\Roaming\\Godot\\x.gd\nSCRIPT ERROR: Lena fehlt\n   at: tun (res://main.gd:12)\nERROR: Kaputt 192.168.2.10 KQ3-7XBA /home/max/spiel/y.gd user://foto Max.jpg\nSCRIPT ERROR: Lena fehlt\n[17] error(-1): no debug info"
	var z := fehlerzeilen(log_text)
	var t := sauber("\n".join(z), ["Lena", "", "Max"])
	if z.size() != 5 or not "res://main.gd:12" in t:
		f.append("bericht-zeilen %s" % [z])
	for boese in ["Users", "Max", "Muster", "Lena", "192.168", "KQ3", "/home", "hallo"]:
		if boese in t:
			f.append("bericht-verrät " + boese)
	var probe := "user://laeuft_probe.cfg"
	var cf := ConfigFile.new()
	cf.set_value("lauf", "version", 158)
	cf.save(probe)
	if not _bericht(probe).contains("Version 158"):
		f.append("bericht-version")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(probe))
	var pfad: String = await melden()
	if not FileAccess.get_file_as_string(pfad + ".txt").contains("Version %d" % main.VERSION) or FileAccess.file_exists(pfad + ".png") == (DisplayServer.get_name() == "headless"):
		f.append("fehler-melden")
	for e in [".txt", ".png"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(pfad + e))
	return f
