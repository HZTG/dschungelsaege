extends Node


## Kontrollbilder (--u132): Kombo-Punkt an dicken Bäumen, steil nach oben schauen, Umriss am Ziel
static func posen(m: Node) -> void:
	var lp = m.local_player
	var ich := func(ego: bool):
		if lp.first_person != ego:
			lp.toggle_view()
	var baum := func(z: int, gr: int) -> int:
		for i in m.t_pos.size():
			if m.t_state[i] == 0 and int(m.t_zone[i]) == z and int(m.t_size[i]) == gr:
				return i
		return -1
	for z in [1, 3, 8, 16]:
		for ego in [false, true]:
			m.shot_posen.append(["kombo_z%d_%s" % [z, "ego" if ego else "drit"], func():
				var i: int = baum.call(z, 2)
				var p: Vector3 = m.tree_pos(i)
				m.unlocked_zone = maxi(m.unlocked_zone, z)
				m.build_all_near(p)
				m._pose(p + Vector3(0, 0.5, m.tree_r(i) + 1.6), p, -0.25)
				ich.call(ego)
				await m.get_tree().create_timer(1.0).timeout
				print("KOMBO z", z, " r ", m.tree_r(i), " key ", lp.weak_key, " weak ", lp.weak_pos - p)])
	for ego in [false, true]:
		for pi in [0.45, 0.9]:
			for ort in ["muehle", "baum", "huette", "spieler"]:
				m.shot_posen.append(["hoch_%s_%s_%d" % [ort, "ego" if ego else "drit", int(pi * 100)], func():
					var p: Vector3 = m.SPAWN
					var ab := 7.0
					if ort == "baum":
						var i: int = baum.call(3, 2)
						p = m.tree_pos(i)
						ab = m.tree_r(i) + 1.6
						m.build_all_near(p)
					elif ort != "spieler":
						p = m.station_pos[ort]
					m._pose(p + Vector3(0, 0.5, ab), p, pi)
					ich.call(ego)
					await m.get_tree().create_timer(1.0).timeout
					print("HOCH ", ort, " cam ", lp.cam.global_position - lp.global_position, " arm ", lp.spring.get_hit_length(), " hinweis ", m.prompt_label.text)])
