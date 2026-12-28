extends "res://zielmodul.gd"
## Update 162 Alles antippen und erklären lassen: [Alt] halten und auf etwas in der Welt zeigen (hud2._unter_maus fragt welt()).
## Baum, Gebäude, Affe, Mitspieler. Schaut nur 8 Mal in der Sekunde nach und nur, solange der Zeiger da ist.

const TAKT_MS := 125
const WEIT := 70.0
var zuletzt := 0
var antwort := []


## Am Handy (touch.gd) statt des Mauszeigers der Ort des Fingers
func welt(ort := Vector2.INF) -> Array:
	var ms := Time.get_ticks_msec()
	var vp := main.get_viewport()
	var cam := vp.get_camera_3d()
	if ms - zuletzt < TAKT_MS or cam == null:
		return antwort
	zuletzt = ms
	var m: Vector2 = ort if ort != Vector2.INF else vp.get_mouse_position()
	var von: Vector3 = cam.project_ray_origin(m)
	var hin: Vector3 = cam.project_ray_normal(m)
	antwort = _affe(von, hin)
	if antwort.is_empty():
		var q := PhysicsRayQueryParameters3D.create(von, von + hin * WEIT)
		if main.local_player:
			q.exclude = [main.local_player.get_rid()]
		var t: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
		antwort = bei(t.position, t.collider) if not t.is_empty() else []
	return antwort


func _affe(von: Vector3, hin: Vector3) -> Array:
	for a in main.monkeys:
		var w: Vector3 = a.pos + Vector3(0, 0.9, 0) - von
		var l := w.dot(hin)
		if l > 1.0 and l < WEIT * 0.6 and (w - hin * l).length() < 0.9:
			return ["Affe", "Er klaut dir Holz vom Rücken. Hau ihn, dann lässt er es fallen."]
	return []


## Was steht an dieser Stelle?
func bei(p: Vector3, wer = null) -> Array:
	if wer != null and wer.get("player_name") != null:
		return [str(wer.player_name), "Das ist jemand aus deinem Team."]
	var best := ""
	for o in main.LP.PLAN:
		var e: Array = main.LP.PLAN[o]
		var d: Vector3 = (p - main.LP.ort(o)).rotated(Vector3.UP, -deg_to_rad(float(e[2])))
		if absf(d.x) <= float(e[3]) * 0.5 + 0.6 and absf(d.z) <= float(e[4]) * 0.5 + 0.6:
			best = o
			break
	if best != "":
		var satz := str(main.OVERLAY_HELP.get(best, ""))
		if satz == "":
			for k in main.baustellen.BAU:
				if best in main.baustellen.BAU[k][3]:
					satz = str(main.baustellen.BAU[k][4]) + "."
					break
		return [main.LP.PLAN[best][5], satz if satz != "" else "Geh hin und drück [E]."]
	for i in main._trees_near(p, 0.8):
		var z := int(main.t_zone[i])
		return [main.ZONES[clampi(z, 1, main.MAX_ZONE)].wood, tr("Ein Baum aus Zone %d. Ein Stamm ist %s Geld wert." % [z, main.fmt(main.stamm_geld(z, main.unlocked_zone))])]
	return []


func selbsttest() -> Array:
	var f := []
	for o in ["schmiede", "muehle", "teich"]:
		var a := bei(main.LP.ort(o))
		if a.is_empty() or a[0] != main.LP.PLAN[o][5]:
			f.append("erklaer: %s ergibt %s" % [o, a])
	welt(main.get_viewport().get_visible_rect().size * 0.5)  # läuft ohne Fehler durch
	if not bei(Vector3(0, 500, 9000)).is_empty():
		f.append("erklaer: findet etwas im Nichts")
	return f
