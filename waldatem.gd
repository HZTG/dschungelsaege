extends "res://zielmodul.gd"
## Update 223: Der Wald hält die Luft an. Nach dem letzten Schlag an einem dicken Baum wird es ganz still: keine Blätter, kein Wind, keine Musik.
## Nach und nach fliegen die Vögel auf. Ein einziges Knacken. Dann kracht er los. Nicht jedes Mal, sonst nervt es: jeder JEDER. dicke Baum.
## Welche Bäume es sind, hängt nur an ihrer Nummer: so ist die Fallzeit (main.fall_time) auf jedem Rechner gleich.

const JEDER := 3
const STILL := 1.5             # s Stille (hackgefuehl.gd hält den Baum so lange fest)
const FALL := 2.6              # s vom letzten Schlag bis zum Aufschlag
const WEIT := 40.0

var rest := 0.0                # so lange steht die Luft noch
var wind := 1.0


func haelt(i: int) -> bool:
	return int(main.t_size[i]) == 2 and i % JEDER == 0 and i != main.stur.baum and not main.hs.ms.faellt_langsam(i)


## hackgefuehl.faellen, auf jedem Rechner. ab = Meter bis zum eigenen Spieler
func los(i: int, ab: float) -> void:
	if ab > WEIT:
		return
	main.hg.ton.stille_t = STILL
	rest = STILL
	var o: Vector3 = main.tree_pos(i)
	_spaeter(0.3, func(): main.vogel_weg(o + Vector3(0, main.tree_h(i) + 0.5, 0)))
	var nachbarn: Array = main._trees_near(o, 16.0).filter(func(j): return j != i)
	for k in mini(2, nachbarn.size()):
		var j: int = nachbarn[(k * 7 + i) % nachbarn.size()]
		_spaeter(0.65 + 0.3 * k, func(): main.vogel_weg(main.tree_pos(j) + Vector3(0, main.tree_h(j) + 0.5, 0)))
	_spaeter(1.2, func(): main.play_sfx("knack", o + Vector3(0, 1.0, 0), -3.0, 0.75))


func _spaeter(s: float, f: Callable) -> void:
	get_tree().create_timer(s).timeout.connect(f)


## Die Blätter bleiben stehen, danach kommt der Wind zurück
func _process(delta: float) -> void:
	if headless or rest <= 0.0 and wind >= 1.0:
		return
	rest -= delta
	wind = move_toward(wind, 0.0 if rest > 0.0 else 1.0, delta * (6.0 if rest > 0.0 else 1.2))
	main.leaf_shader.set_shader_parameter("wind", main.wind_now * wind)
	main.unterholz.stoff.set_shader_parameter("wind", main.wind_now * wind)


func selbsttest() -> Array:
	var f := []
	var n := 0
	for i in main.t_size.size():
		if haelt(i):
			n += 1
			if absf(main.fall_time(i) - FALL) > 0.001:
				f.append("waldatem: Baum %d fällt in %.1f s" % [i, main.fall_time(i)])
			if main.t_size[i] != 2 or n > 50:
				break
	if n == 0:
		f.append("waldatem: nie still")
	return f


func posen() -> void:
	main.shot_posen.append(["atem", func():
		main.day_time = 0.42
		var i := _frei(5, func(k): return haelt(k))
		var o: Vector3 = main.tree_pos(i)
		main._pose(o + Vector3(2.0, 0.1, 12.0), o + Vector3(-1.0, 2, 0), 0.3)
		await get_tree().create_timer(1.2).timeout
		main.fell_tree(i, Vector3(-1, 0, 0.2).normalized())
		await get_tree().create_timer(1.1).timeout])
	for z in [3, 7, 8, 13, 18, 24]:  # jede Sorte fällt anders (fallart.gd)
		main.shot_posen.append(["fall_%02d" % z, func():
			main.unlocked_zone = maxi(main.unlocked_zone, z)
			main.day_time = 0.45
			var r: float = lerpf(main.ZR[z - 1], main.ZR[z], 0.5)
			main.zonen.sofort(main._at_q(main.trail_angle(1, r), r))
			var i := _frei(z, func(k): return main.t_size[k] == 1)
			var o: Vector3 = main.tree_pos(i)
			main._pose(o + Vector3(1.5, 0.1, 8.5), o + Vector3(-1.5, 2, 0), 0.2)
			await get_tree().create_timer(1.5).timeout
			main.fell_tree(i, Vector3(-1, 0, 0.1).normalized())])


## Ein Baum, vor dem möglichst wenig andere stehen
func _frei(z: int, darf: Callable) -> int:
	var best := -1
	var wenig := 99
	var n := 0
	for k in main.t_pos.size():
		if main.t_zone[k] != z or main.t_state[k] != 0 or not darf.call(k):
			continue
		n += 1
		var o: Vector3 = main.tree_pos(k)
		var voll: int = main._trees_near(o + Vector3(0, 0, 6.0), 5.0).size() * 3 + main._trees_near(o + Vector3(-5, 0, 0), 5.0).size()
		if voll < wenig:
			wenig = voll
			best = k
		if n > 400:
			break
	return best
