extends RefCounted
## Fenster oder Vollbild am PC. boot.gd lädt es erst nach dem Update (load, nicht preload), damit es nie veraltet.

const VOLL := [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

const KLEINSTES := Vector2i(960, 540)  # darunter passen die Fenster vom Spiel nicht mehr hinein


## Bis Update 173 stand Vollbild ungefragt in jeder Datei, darum zählt es erst, wenn "vb174" dabei steht
static func vollbild_gewollt(cf: ConfigFile) -> bool:
	return cf.has_section_key("einstellungen", "vb174") and bool(cf.get_value("einstellungen", "vollbild", false))


static func setzen(voll: bool) -> void:
	var war := DisplayServer.window_get_mode()
	if voll:
		if war != DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:  # das einfache Vollbild lässt unter Windows am Rand einen grauen Strich
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
			_pruefen()
	elif war in VOLL:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		einpassen()
	elif war == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_size() == start_groesse():
		einpassen()  # frisch geöffnet; wer selbst zieht, behält seine Größe


static func start_groesse() -> Vector2i:
	return Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))


## Vier Fünftel des Bildschirms, in der Mitte
static func einpassen() -> void:
	var platz := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var groesse := Vector2i(Vector2(platz.size) * 0.8)
	DisplayServer.window_set_size(groesse)
	DisplayServer.window_set_position(platz.position + (platz.size - groesse) / 2)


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
