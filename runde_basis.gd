extends "res://ecke.gd"
## Update 181: gemeinsames für die Dinge ab Runde 2 (runde_gross.gd, runde_story.gd)

const O := preload("res://runde_orte.gd")
var ms := {}


func _init() -> void:
	wach = true


func teil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi := modell(O.GLB, mesh, pos, ry, eltern)
	mi.material_override = main.zonen.blick_stoff
	return mi


## Host: höchstens so oft, und nur aus der Nähe
func darf(s: int, weit := 8.0, pause := 300) -> bool:
	if not bei(s, mitte(), weit) or Time.get_ticks_msec() - int(ms.get(s, -9999)) < pause:
		return false
	ms[s] = Time.get_ticks_msec()
	return true


## Host: einmal je Camp-Tag eine Kleinigkeit
func geschenk(s: int, item: String, n: int, text: String) -> void:
	var heute: int = main.draussen.klima.tage() + 1
	if x() == heute or main._player(s) == null:
		return
	merke(heute)
	main._give(s, item, n)
	main._tell(s, text)


func note(n: int, p: Vector3, laut := -2.0) -> void:
	ton("marimba", welt(p), laut, pow(2.0, n / 12.0) * 0.9)


## Zu sehen und zu hören gibt es nur etwas, wenn der Ort hier steht
func hoert() -> bool:
	return node != null and not headless
