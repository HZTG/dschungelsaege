extends Node
## Startet das Spiel. Liegt ein heruntergeladenes Update bereit, wird es vorher geladen.

const BUILD_VERSION := 151  # Spiel-Version, die in dieser .exe oder Handy-Datei steckt


func _ready() -> void:
	var pck := "user://update.pck"
	_finish_pending()
	var ver := int(FileAccess.get_file_as_string("user://update_version.txt")) if FileAccess.file_exists("user://update_version.txt") else 0
	if ver > BUILD_VERSION and FileAccess.file_exists(pck):
		if not ProjectSettings.load_resource_pack(pck, true):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(pck))  # kaputtes Update: ohne starten
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")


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
