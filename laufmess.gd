extends Node
## Messung am PC (--host --shot --lowq --laufmess): läuft alle Camp-Straßen und ein Raster durchs Camp ab und zählt, wo die Figur hängen bleibt.
## "LAUF" = Straßen, "KANTE" = an etwas gestoppt, das niedriger als ein Sprung ist (mit Name und Höhe).

const LP := preload("res://lagerplan.gd")
const DT := 1.0 / 120.0
var main: Node
var p: CharacterBody3D
var kanten := {}


func messen() -> void:
	p = main.local_player
	main.unlocked_zone = 25
	main.money = 1e12
	await get_tree().create_timer(40.0).timeout
	p.set_meta("reel", true)
	p.set_physics_process(false)
	Input.action_press("move_forward")
	await _strassen()
	await _raster()
	Input.action_release("move_forward")
	p.set_physics_process(true)


## Bis zu weit Meter nach dir laufen. Gibt die geschafften Meter in diese Richtung zurück
func _lauf(von: Vector3, dir: Vector3, weit: float) -> float:
	p.global_position = von
	p.velocity = Vector3.ZERO
	p.yaw = atan2(-dir.x, -dir.z)
	for i in ceili(weit / p.WALK / DT * 1.15):
		p._local_move(DT)
		var s := (p.global_position - von).dot(dir)
		if s >= weit:
			break
	return (p.global_position - von).dot(dir)


func _boden(q: Vector3) -> Vector3:
	var s := PhysicsRayQueryParameters3D.create(Vector3(q.x, 2.5, q.z), Vector3(q.x, -3.0, q.z), 1)
	s.exclude = [p.get_rid()]
	var h := p.get_world_3d().direct_space_state.intersect_ray(s)
	return Vector3(q.x, (h.position.y if not h.is_empty() else 0.0) + 0.02, q.z)


func _passt(q: Vector3) -> bool:
	return not p.test_move(Transform3D(Basis.IDENTITY, q + Vector3(0, 0.03, 0)), Vector3(0, 0.05, 0))


func _woran(dir: Vector3) -> String:
	var t := p.global_transform
	var k := KinematicCollision3D.new()
	if not p.test_move(t, dir * 0.25, k):
		return ""
	var c: Node = k.get_collider()
	var n := str(c.name)
	var o := c.get_parent()
	while o and o != main and o != get_tree().root and n.length() < 60:
		n = str(o.name) + "/" + n
		o = o.get_parent()
	for h in [0.15, 0.25, 0.35, 0.45, 0.6, 0.8]:
		if not p.test_move(t, Vector3(0, h, 0)) and not p.test_move(t.translated(Vector3(0, h, 0)), dir * 0.3):
			return "%.2f %s" % [h, n]
	return "wand " + n


func _strassen() -> void:
	var haenger := 0
	var meter := 0.0
	for l in LP.linien():
		await get_tree().physics_frame
		var quer: Vector3 = (l[1] - l[0]).normalized().cross(Vector3.UP)
		for spur in [-0.3, 0.0, 0.3]:
			for zurueck in [false, true]:
				var a: Vector3 = l[1 if zurueck else 0] + quer * spur * float(l[2])
				var b: Vector3 = l[0 if zurueck else 1] + quer * spur * float(l[2])
				var dir := (b - a).normalized()
				var weg := 0.0
				var ganz := a.distance_to(b)
				while weg < ganz - 0.3:
					var s := _boden(a + dir * weg)
					if not _passt(s):
						weg += 0.5
						continue
					var g := _lauf(s, dir, ganz - weg)
					meter += maxf(g, 0.0)
					weg += maxf(g, 0.0)
					if weg < ganz - 0.3:
						haenger += 1
						print("LAUF hängt bei %s nach %s an %s" % [p.global_position.snapped(Vector3.ONE * 0.1), dir.snapped(Vector3.ONE * 0.1), _woran(dir)])
						weg += 1.5
	print("LAUF fertig: %d Hänger auf %.0f m" % [haenger, meter])


func _raster() -> void:
	var n := 0
	var frei := 0
	var stopp := 0
	for x in range(-72, 73, 4):
		await get_tree().physics_frame
		for z in range(-72, 73, 4):
			if Vector2(x, z).length() > 74.0:
				continue
			var s := _boden(LP.MITTE + Vector3(x, 0, z))
			if not _passt(s):
				continue
			for k in 8:
				var dir := Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0))
				n += 1
				if _lauf(s, dir, 3.5) > 3.0:
					frei += 1
					continue
				var w := _woran(dir)
				if w == "" or w.begins_with("wand"):
					stopp += 1
					continue
				if not kanten.has(w):
					kanten[w] = [0, p.global_position.snapped(Vector3.ONE * 0.1)]
				kanten[w][0] += 1
	var summe := 0
	for w in kanten:
		summe += kanten[w][0]
		print("KANTE ", kanten[w][0], "x ", w, " bei ", kanten[w][1])
	print("KANTE fertig: %d Läufe, %d frei, %d an echten Wänden, %d an niedrigen Kanten" % [n, frei, stopp, summe])
