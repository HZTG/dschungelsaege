extends Node
## Startet das Spiel. Liegt ein heruntergeladenes Update bereit, wird es vorher geladen.

const BUILD_VERSION := 4  # Version, die in dieser .exe steckt


func _ready() -> void:
	var pck := "user://update.pck"
	var ver := int(FileAccess.get_file_as_string("user://update_version.txt")) if FileAccess.file_exists("user://update_version.txt") else 0
	if ver > BUILD_VERSION and FileAccess.file_exists(pck):
		if not ProjectSettings.load_resource_pack(pck, true):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(pck))  # kaputtes Update: ohne starten
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")
