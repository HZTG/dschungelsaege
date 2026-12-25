extends "res://mitfahrt.gd"
## Update 199: Grundlage der sieben Gebäude für die späten Zonen (kugelbahn, wolkenmaschine, nussknacker, seifenblasen, spiegelhaus, minicamp,
## spieluhr). Sie stehen auf festen Plätzen im Lagerplan und werden über baustellen.gd gebaut. Der Host entscheidet, alle rechnen gleich weiter,
## wer dazukommt, bekommt den Stand (mitfahrt.gd). Kein Geld, keine Prozente: nur zum Tun und Staunen.

const SB := "res://models/spaetbauten.glb"


func ding(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi := teil(mesh, pos, ry, eltern, SB)
	mi.material_override = main.zonen.blick_stoff
	return mi


## Schaut man auf einen dieser Punkte? [Ort (lokal), Reichweite, wie genau]
func im_blick(punkte: Array) -> int:
	return main.interact.bester(punkte.map(func(p): return [welt(p[0]), p[1], p[2]]), self)


func in_der_naehe(weit: float) -> bool:
	return main.local_player != null and node != null and main._flat(main.local_player.global_position).distance_to(main._flat(node.global_position)) < weit


## Wie blickfang: Winkel 0 = vorne, dann nach +x
static func rund(w: float, r: float, h: float) -> Vector3:
	return Vector3(sin(deg_to_rad(w)) * r, h, -cos(deg_to_rad(w)) * r)


## Eine Klangstab-Note aus der Tonleiter (0 bis 7)
func note(i: int, lokal: Vector3, laut := -4.0) -> void:
	if i >= 0 and not headless:
		fk.campmusik.klinge(0, fk.campmusik.NOTEN[i], welt(lokal), laut, 420)


## Prüfung: der Host tut etwas, als stünde er davor
func _davor(tun: Callable) -> void:
	var lp = main.local_player
	var o: Vector3 = lp.global_position
	lp.global_position = welt(Vector3(0, 0.3, PLATZ.position.z - 0.5))
	tun.call()
	lp.global_position = o
