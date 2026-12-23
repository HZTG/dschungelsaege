extends Node
## Update 162: gemeinsames Gerüst für die Ziel-Module in funktionen.gd (kapitel, rueckkehr, lustig, momente, gerede, gepaeck).
## funktionen.gd ruft bauen(), target(), prompt(), use(), selbsttest(), innen_check() und posen() bei jedem Modul auf.

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var node: Node3D = null
var PLATZ := AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))


func bauen() -> void:
	pass


func target(_pos: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func selbsttest() -> Array:
	return []


func innen_check() -> Array:
	return []


func posen() -> void:
	pass


func host() -> bool:
	return multiplayer.multiplayer_peer != null and multiplayer.is_server()


## Host: Daten im Spielstand unter einem Schlüssel (wird angelegt)
func daten(schluessel: String) -> Dictionary:
	if not main.prog.has(schluessel):
		main.prog[schluessel] = {}
	return main.prog[schluessel]


func kopf(text: String, satz := "") -> void:
	main.overlay_title.text = text
	main.overlay_help.text = satz
