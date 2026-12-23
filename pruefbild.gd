extends RefCounted
static func posen(m: Node) -> void:
	var sp: Array = m.shot_posen
	var stell := func(z: int, tag: float):
		m.open_overlay("")
		m.unlocked_zone = maxi(z, 1)
		m.prog["lvl"] = 2 * z
		m.world_event = ""
		m.draussen.klima.force = "trocken"
		m.day_time = tag
	for z in [12, 16, 18, 23]:
		for i in 2:
			sp.append(["pr_z%d_%d" % [z, i], func():
				stell.call(z, 0.45)
				var k: int = [1, 4][i]
				var q: float = lerpf(m.ZR[z - 1], m.ZR[z], 0.35)
				var a: float = m.trail_angle(k, q)
				for n in 3:
					a = m.trail_angle(k, m._eucl_c(m._at_q(a, q)))
				var p: Vector3 = m._at_q(a, q)
				var p2: Vector3 = m._at_q(m.trail_angle(k, m._eucl_c(m._at_q(a, q + 12.0))), q + 12.0)
				m._pose(p, p2, 0.02)
				await m.get_tree().create_timer(9.0).timeout])
	sp.append(["pr_blume_fertig", func():
		stell.call(21, 0.45)
		var d: Node = m.draussen.spaet.dinge[21]
		d.setze_er(3, 0)
		m._pose(d.welt(d.P(0.0, 7.0, 0.2)), d.welt(Vector3(0, 2.0, 0)), 0.05)
		await m.get_tree().create_timer(9.0).timeout])
	sp.append(["pr_banner", func():
		stell.call(22, 0.45)
		m._pose(m._at_q(1.0, 1210.0), m._at_q(1.0, 1240.0), 0.0)
		await m.get_tree().create_timer(6.0).timeout
		m.draussen.spaet.dinge[22].fx("bereit", [0])
		await m.get_tree().create_timer(1.0).timeout])
	sp.append(["pr_schmiede", func():
		stell.call(18, 0.45)
		m.tool_level = 45
		m.money = 5.0e5
		m._pose(m.st_ort("schmiede", Vector3(0, 0.3, -5.0)), m.st_ort("schmiede", Vector3.ZERO), 0.0)
		m.open_overlay("schmiede")
		await m.get_tree().create_timer(2.0).timeout])
	sp.append(["pr_schild", func():
		m.open_overlay("")
		m.won = true
		m.prog["inseln"] = true
		m.draussen.insel.daten().teil = 5
		m.draussen.insel.daten().da = 1
		m.draussen.insel.daten().ziel = 8
		var o: Node = m.draussen.insel.ort
		await o._pose(o.SCHILD + Vector3(0.5, 0.3, 5.0), o.SCHILD, 0.05)
		o.zeigen()
		await m.get_tree().create_timer(3.0).timeout])
	sp.append(["pr_runde", func():
		m.open_overlay("")
		m.won = true
		m.season_earned = 1.1e7
		m._pose(m.SPAWN, m._flat(m.CENTER), 0.0)
		m.upgf.mehr = true
		m.open_overlay("altar")
		await m.get_tree().create_timer(2.0).timeout])
