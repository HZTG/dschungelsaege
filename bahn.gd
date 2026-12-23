extends Node
var main: Node
var d: Node
func bauen() -> void:
	if "--bahnsuche" in OS.get_cmdline_user_args():
		var s = load("res://bahnsuche.gd").new()
		s.main = main
		s.d = d
		s.suche()
		get_tree().quit()
