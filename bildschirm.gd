extends RefCounted
## Fenster oder Vollbild am PC. boot.gd lädt es erst nach dem Update (load, nicht preload), damit es nie veraltet.

const VOLL := [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

const KLEINSTES := Vector2i(960, 540)  # darunter passen die Fenster vom Spiel nicht mehr hinein


## Bis Update 173 stand Vollbild ungefragt in jeder Datei, darum zählt es erst, wenn "vb174" dabei steht
static func vollbild_gewollt(cf: ConfigFile) -> bool:
	return cf.has_section_key("einstellungen", "vb174") and bool(cf.get_value("einstellungen", "vollbild", false))


## fenster: eigene Größe und Lage vom letzten Mal (lage()), [] = Vorgabe
static func setzen(voll: bool, fenster := []) -> void:
	var war := DisplayServer.window_get_mode()
	if voll:
		if war != DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:  # das einfache Vollbild lässt unter Windows am Rand einen grauen Strich
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
			_pruefen()
	elif war in VOLL:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		einpassen(fenster)
	elif war == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_size() == start_groesse():
		einpassen(fenster)  # frisch geöffnet; wer selbst zieht, behält seine Größe


static func start_groesse() -> Vector2i:
	return Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))


static func _vorgabe() -> Rect2i:
	var platz := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var groesse := Vector2i(Vector2(platz.size) * 0.8)
	return Rect2i(platz.position + (platz.size - groesse) / 2, groesse)


## Das eigene Fenster, wenn es noch auf einen Schirm passt, sonst füllt es den Schirm (Update 225: vorher vier Fünftel, das war ihm zu klein).
## Die vier Fünftel bleiben die Größe, auf die man es mit dem Knopf am Fenster verkleinert
static func einpassen(fenster := []) -> void:
	var schirme := range(DisplayServer.get_screen_count()).map(func(i): return DisplayServer.screen_get_usable_rect(i))
	var r := Rect2i(fenster[0], fenster[1], fenster[2], fenster[3]) if passt(fenster, schirme) else _vorgabe()
	DisplayServer.window_set_size(r.size)
	DisplayServer.window_set_position(r.position)
	if fenster == GROESSTES or fenster.is_empty():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)


const GROESSTES := [0, 0, 0, 0]  # das Fenster füllte den Schirm


## Update 225: das Fenster geht beim nächsten Start gleich so auf, wie es sein soll, statt klein anzufangen und dann zu springen.
## Godot liest die Datei vor dem Öffnen (project_settings_override), boot.gd löscht sie bei jedem Start: geht es damit nicht, gilt danach die Vorgabe
static func vorab(voll: bool, fenster: Array) -> void:
	if not voll and not fenster.is_empty() and fenster != GROESSTES:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://grafik.cfg"))  # selbst gezogen: einpassen() prüft, ob es noch auf den Schirm passt
		return
	var f := FileAccess.open("user://grafik.cfg", FileAccess.WRITE)
	if f:
		f.store_string("[display]\nwindow/size/mode=%d\n" % (Window.MODE_EXCLUSIVE_FULLSCREEN if voll else Window.MODE_MAXIMIZED))


## Ist das Fenster in Wahrheit anders groß, als das Spiel glaubt, trifft die Maus daneben. Dann angleichen, true = war nötig
static func abgleichen(w: Window) -> bool:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
		return false
	var echt := DisplayServer.window_get_size()
	if echt == w.size or echt.x < 64 or echt.y < 64:
		return false
	w.size = echt
	return true


## Was man sich fürs nächste Mal merkt: [x, y, breit, hoch], [] = wie von allein, null = gerade Vollbild oder in der Taskleiste
static func lage() -> Variant:
	var modus := DisplayServer.window_get_mode()
	if modus == DisplayServer.WINDOW_MODE_MAXIMIZED:
		return GROESSTES.duplicate()
	if modus != DisplayServer.WINDOW_MODE_WINDOWED:
		return null
	var p := DisplayServer.window_get_position()
	var g := DisplayServer.window_get_size()
	var v := _vorgabe()
	if g == v.size and (p - v.position).length() < 50.0:  # manche Systeme rücken es um den Rahmen
		return []
	return [p.x, p.y, g.x, g.y]


## Liegt das Fenster fast ganz auf einem Schirm? Sonst ist der zweite Bildschirm weg oder die Auflösung kleiner
static func passt(fenster: Array, schirme: Array) -> bool:
	if fenster.size() != 4 or not fenster.all(func(x): return x is int) or fenster[2] < KLEINSTES.x or fenster[3] < KLEINSTES.y:
		return false
	var r := Rect2i(fenster[0], fenster[1], fenster[2], fenster[3])
	return schirme.any(func(s: Rect2i): return s.grow(16).intersection(r).get_area() >= r.get_area() * 0.9)


## Füllt das Vollbild den Bildschirm nicht aus, lieber ein ordentliches Fenster als ein halbes Bild
static func _pruefen() -> void:
	var baum := Engine.get_main_loop() as SceneTree
	for i in 20:
		await baum.process_frame
	if DisplayServer.window_get_mode() not in VOLL:
		return
	var soll := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	var ist := DisplayServer.window_get_size()
	if ist.x < soll.x * 0.95 or ist.y < soll.y * 0.95:
		push_warning("Vollbild nur %s von %s, zurück ins Fenster" % [ist, soll])
		setzen(false)
