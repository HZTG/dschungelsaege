extends Node
## Update 187: der eigene Klang des Spiels.

var main: Node


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--klangdump="):
			_dump(a.trim_prefix("--klangdump="))


## --klangdump=ORDNER: alles, was im Spiel klingt, als Datei zum Nachmessen (art/klang/messen.py), dann Schluss
func _dump(ordner: String) -> void:
	await get_tree().create_timer(25.0).timeout
	DirAccess.make_dir_recursive_absolute(ordner)
	var n := 0
	for k in main.sfx:
		var st: AudioStream = main.sfx[k]
		if st is AudioStreamWAV:
			st.save_to_wav(ordner.path_join(k + ".wav"))
			n += 1
	print("KLANGDUMP %d von %d" % [n, main.sfx.size()])
	get_tree().quit()
