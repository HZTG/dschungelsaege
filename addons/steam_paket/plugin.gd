@tool
extends EditorPlugin
## Nur beim Export (nie im Spiel): In den Vorlagen mit dem Merkmal "steam" fehlen in den gemeinsamen Modell-Dateien die Teile,
## die Steam nie zeigt (plattform.gd ERSATZ und WEG), en.json trägt schon die neuen englischen Sätze
## aus harmlos.json, und die Lieder-Bibliothek liegt dabei.
## Ganze Dateien (alte Bilder, Dreh-Spiel) stehen in export_presets.cfg unter exclude_filter. Alle anderen Vorlagen bleiben unberührt.

var paket := Paket.new()


func _enter_tree() -> void:
	add_export_plugin(paket)


func _exit_tree() -> void:
	remove_export_plugin(paket)


class Paket extends EditorExportPlugin:
	const PLATTFORM := preload("res://plattform.gd")
	const EN := "res://uebersetzung/en.json"
	const HARMLOS := "res://uebersetzung/harmlos.json"
	var steam := false

	func _get_name() -> String:
		return "SteamPaket"

	func _export_begin(features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
		steam = "steam" in features
		if steam:   # die Lieder-Bibliothek holt sich Steam aus dem Paket statt aus dem Netz (jukebox.gd); .gdignore hält sie sonst draußen
			for d in DirAccess.get_files_at("res://lieder"):
				if d.ends_with(".mid") or d == "index.json":
					add_file("res://lieder/" + d, FileAccess.get_file_as_bytes("res://lieder/" + d), false)

	func _begin_customize_scenes(_platform: EditorExportPlatform, features: PackedStringArray) -> bool:
		return "steam" in features

	func _get_customization_configuration_hash() -> int:
		return hash([PLATTFORM.ERSATZ, PLATTFORM.WEG])

	func _customize_scene(scene: Node, path: String) -> Node:
		var weg: Array = PLATTFORM.ERSATZ.get(path, []) + PLATTFORM.WEG.get(path, [])
		if weg.is_empty():
			return null
		for n in weg:
			var teil := scene.get_node_or_null(NodePath(n))
			if teil == null:
				push_error("Steam-Paket: %s hat kein Teil %s mehr, bitte plattform.gd (ERSATZ, WEG) anpassen" % [path, n])
				continue
			scene.remove_child(teil)
			teil.free()
		print("Steam-Paket: %s ohne %s" % [path, ", ".join(weg)])
		return scene

	func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
		if steam and path == EN:
			var en: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EN))
			var neu: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HARMLOS))
			for k in neu:
				en[k] = neu[k][1]
			skip()
			add_file(EN, JSON.stringify(en, "\t", false).to_utf8_buffer(), false)
