extends Node
## Update 195: Bleibt das Spiel stehen, kann es selbst nichts mehr aufschreiben. Darum schaut ein zweiter Faden jede Sekunde, ob noch Bilder
## kommen. Kommt STILL_S Sekunden keins, schreibt er nach user://stehen.txt, was zuletzt los war. Geht es doch weiter, ist die Datei wieder weg
## (Laden, Fenster verschieben). Beim nächsten Start steht unter Einstellungen > Komfort ein Knopf zum Kopieren. Nichts geht ins Netz.
## Kind von komfort.gd. Der Faden liest nur stand (Text), schlag und wo, nie das Spiel selbst.

const DATEI := "user://stehen.txt"
const GESEHEN := "user://stehen_alt.txt"  # Update 196: schon einmal gemeldet, liegt nur noch zum Kopieren da
const STILL_S := 15.0
const MERKEN := 12

var main: Node
var gesagt := 0.0             # wie lange schon im Spiel, für die Meldung nach dem Einfrieren
var bericht := ""             # vom letzten Mal, "" = alles gut
var letztes: Array = []       # [ms, was]
var takt := 0.0
var zone := -1
var kind_alt := ""
var ziel_alt := ""
var faden: Thread
var sperre := Mutex.new()
# ab hier nur mit sperre
var stand := ""
var schlag := 0               # wann zuletzt ein Bild kam (ms)
var wo := ""
var wach := false             # nur im Spiel, nicht im Menü und nicht im Hintergrund
var ende := false
var geschrieben := false


func _ready() -> void:
	process_priority = -100000  # als Erster in jedem Bild
	process_mode = Node.PROCESS_MODE_ALWAYS  # Update 196: in der Pause kommen weiter Bilder, das ist kein Einfrieren
	if FileAccess.file_exists(DATEI):
		bericht = FileAccess.get_file_as_string(DATEI)
	elif FileAccess.file_exists(GESEHEN):
		bericht = FileAccess.get_file_as_string(GESEHEN)
		gesagt = -1.0
	if DisplayServer.get_name() == "headless":
		return
	var letzter := Letzter.new()
	letzter.hund = self
	add_child(letzter)
	faden = Thread.new()
	faden.start(_wachen, Thread.PRIORITY_LOW)


## der Letzte in jedem Bild: danach kommen nur noch Zeichnen und Netz
class Letzter extends Node:
	var hund: Node
	func _ready() -> void:
		process_priority = 100000
	func _process(_delta: float) -> void:
		hund.setze("nach den Skripten (Zeichnen, Physik, Netz)")


func _exit_tree() -> void:
	if faden and faden.is_started():
		sperre.lock()
		ende = true
		sperre.unlock()
		faden.wait_to_finish()
	if geschrieben:  # normal beendet, also nicht eingefroren
		_weg(DATEI)


func _weg(datei: String) -> void:
	if FileAccess.file_exists(datei):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(datei))


func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_PAUSED:  # Handy: das Spiel liegt im Hintergrund, da kommen keine Bilder
		sperre.lock()
		wach = false
		sperre.unlock()


func setze(ort: String) -> void:
	sperre.lock()
	wo = ort
	sperre.unlock()


func _process(delta: float) -> void:
	sperre.lock()
	schlag = Time.get_ticks_msec()
	wo = "in den Skripten"
	wach = main.in_game and main.local_player != null
	sperre.unlock()
	if not wach:
		return
	_ereignisse()
	if bericht != "" and gesagt >= 0.0:
		gesagt += delta
		if gesagt > 20.0:
			gesagt = -1.0
			_weg(GESEHEN)
			DirAccess.rename_absolute(ProjectSettings.globalize_path(DATEI), ProjectSettings.globalize_path(GESEHEN))
			main.notify_local("Letztes Mal ist das Spiel stehen geblieben. Den Bericht findest du unter Einstellungen, Komfort.")
	takt -= delta
	if takt <= 0.0:
		takt = 1.0
		var t := _stand()
		sperre.lock()
		stand = t
		sperre.unlock()


## Fenster, angeschautes Ding, Zone: was sich ändert, kommt in die Liste
func _ereignisse() -> void:
	if main.overlay_kind != kind_alt:
		kind_alt = main.overlay_kind
		merken("Fenster " + kind_alt if kind_alt != "" else "Fenster zu")
	var z := str(main.interact.ziel) if main.interact else ""
	if z != ziel_alt:
		ziel_alt = z
		if z != "[]" and z != "":
			merken("schaut auf " + z)
	if int(main.unlocked_zone) != zone:
		zone = int(main.unlocked_zone)
		merken("Zone %d offen" % zone)


func merken(was: String) -> void:
	letztes.append([Time.get_ticks_msec(), was.left(90)])
	if letztes.size() > MERKEN:
		letztes.pop_front()


func _stand() -> String:
	var p: Vector3 = main.local_player.global_position
	var z := PackedStringArray([
		"Tree's a Crowd, Version %d, %s %s, %s" % [main.VERSION, OS.get_name(), OS.get_model_name(), RenderingServer.get_video_adapter_name()],
		"%s, %d Spieler, Runde %d, Zone %d offen" % ["Gastgeber" if multiplayer.is_server() else "Gast", main.players_node.get_child_count(), main.season, main.unlocked_zone],
		"Ort: %s (%d, %d, %d), Uhr im Spiel %.2f, Fenster: %s" % [main.komfort.haenger.ort(p), p.x, p.y, p.z, main.day_time, main.overlay_kind],
		"Knoten %d, liegende Stämme %d" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), main.drops.size()], "Zuletzt:"])
	var jetzt := Time.get_ticks_msec()
	for e in letztes:
		z.append("  vor %d s: %s" % [(jetzt - e[0]) / 1000, e[1]])
	return main.komfort.haenger._ohne_namen("\n".join(z))


# ---------------------------------------------------------------- der zweite Faden

func _wachen() -> void:
	var n := 0
	while true:
		OS.delay_msec(200)  # kurz, damit das Beenden nicht wartet
		sperre.lock()
		var schluss := ende
		sperre.unlock()
		if schluss:
			return
		n += 1
		if n % 5 == 0:
			schauen(Time.get_ticks_msec())


func schauen(jetzt: int) -> void:
	sperre.lock()
	var still := (jetzt - schlag) / 1000.0 if wach else 0.0
	var t := stand
	var hier := wo
	sperre.unlock()
	if still >= STILL_S:
		var f := FileAccess.open(DATEI, FileAccess.WRITE)
		if f:
			geschrieben = true
			f.store_string("%s\nSteht seit %d Sekunden, %s. Speicher %d MB." % [t, still, hier, OS.get_static_memory_usage() / 1048576])
	elif geschrieben:
		geschrieben = false
		_weg(DATEI)


# ---------------------------------------------------------------- Zeigen

func settings(k: Node) -> void:
	if bericht == "":
		return
	var g: Node = main.guistil
	g.absatz(k, "[b]Letztes Mal ist das Spiel stehen geblieben[/b]", 20)
	g.absatz(k, "Es hat sich gemerkt, was gerade los war. Kopiere den Bericht und schick ihn uns, dann finden wir den Fehler.")
	main._btn(k, "Bericht kopieren", true, func():
		DisplayServer.clipboard_set(bericht)
		main.notify_local("Der Bericht ist kopiert. Du kannst ihn jetzt irgendwo einfügen."))
	main._btn(k, "Bericht löschen", true, func():
		bericht = ""
		_weg(DATEI)
		_weg(GESEHEN)
		main._fill_overlay())


## für --selftest: 14 Sekunden still ist nichts, 16 Sekunden schreibt, danach räumt er auf
func selbsttest() -> Array:
	var f := []
	if process_mode != Node.PROCESS_MODE_ALWAYS:
		f.append("wachhund: schläft in der Pause")
	var alt := [schlag, wach, stand, FileAccess.get_file_as_string(DATEI) if FileAccess.file_exists(DATEI) else ""]
	merken("Prüfung")
	stand = _stand()
	schlag = 1000
	wach = true
	schauen(15000)
	if geschrieben:
		f.append("wachhund: schreibt zu früh")
	schauen(17000)
	var t := FileAccess.get_file_as_string(DATEI)
	if not "Prüfung" in t or not "seit 16 Sekunden" in t:
		f.append("wachhund: Bericht fehlt: %s" % t)
	schlag = 17000
	schauen(17100)
	if FileAccess.file_exists(DATEI):
		f.append("wachhund: räumt nicht auf")
	wach = false
	schauen(90000)
	if geschrieben:
		f.append("wachhund: schreibt im Menü")
	if alt[3] != "":
		FileAccess.open(DATEI, FileAccess.WRITE).store_string(alt[3])
	schlag = alt[0]
	wach = alt[1]
	stand = alt[2]
	return f
