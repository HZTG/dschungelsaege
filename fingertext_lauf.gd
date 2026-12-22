extends SceneTree


func _init() -> void:
	var r: Array = preload("res://fingertext.gd").reste()
	for x in r:
		print(x)
	print("REST ", r.size())
	quit()
