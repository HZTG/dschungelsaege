extends RefCounted
## nur zum Prüfen (Runde 196), kommt nicht in den Zweig
var m
func posen(main) -> void:
	m = main
	var sp: Array = m.shot_posen
	var w := func(t: float) -> void: await m.get_tree().create_timer(t).timeout
	var fk = m.funktionen
	var vor := func(n: Node3D, ab: Vector3, auf: Vector3, pitch := 0.0) -> void:
		m.open_overlay("")
		m.build_all_near(n.global_position)
		m._pose(n.global_transform * ab, n.global_transform * auf, pitch)
		await w.call(3.0)
	m.unlocked_zone = 10
	m.prog["kap"] = {"n": 1, "wahl": {"0": 0}}
	m.cfg.filme = false
	m.base_level = 4
	m.wood_store = 500
	m.money = 1e7
	m.prog.inseln = true
	m.day_time = 0.5
	sp.append(["kuebel", func():
		var n := Node3D.new()
		n.position = m.SPAWN + Vector3(0, 0, 4)
		m.add_child(n)
		m._build_piece(8, n, true)
		m._pose(n.position + Vector3(0, 0.3, 2.6), n.position, -0.35)
		m.build_mode = true
		m.build_sel = 2
		await w.call(2.0)])
	sp.append(["kuebel8", func():
		m.build_sel = 7
		await w.call(1.0)])
	sp.append(["fiete", func():
		m.build_mode = false
		m.build_all_near(m.DOCK_END)
		m._pose(m.DOCK_END + Vector3(0, 0.5, -10), m.DOCK_END + Vector3(-2, 0, -2.5), -0.1)
		await w.call(3.0)])
	var ph: Vector3 = m.INSELN[0].pos + Vector3(8, 0, -12)
	var dr := Basis(Vector3.UP, -2.4)
	sp.append(["leiter", func():
		m._pose(ph + dr * Vector3(3.5, 0.5, -8.5), ph, 0.05)
		await w.call(3.0)])
	sp.append(["leiter_seite", func():
		m._pose(ph + dr * Vector3(7, 0.5, -3), ph + dr * Vector3(0, 0, -2), 0.05)
		await w.call(3.0)])
	sp.append(["grotte", func():
		var g: Vector3 = m.minen2.grotte(0)
		m._pose(g + Vector3(-1.6, 0.5, 5.0), g + Vector3(-7, 0, 6.6), 0.0)
		await w.call(3.0)])
	for k in 2:
		sp.append(["kompass%d" % k, func():
			m._pose(m.FIRE_POS + Vector3(0, 0.5, 8), m.FIRE_POS, 0.0)
			await w.call(1.0)
			var d: Vector3 = m.hud2.ziel - m.local_player.global_position if m.hud2.ziel != Vector3.INF else Vector3.FORWARD
			m.local_player.yaw = atan2(-d.x, -d.z) + (1.3 if k else -1.3)
			await w.call(1.0)])
	sp.append(["wette", func():
		m.prog.wetter = {}
		await vor.call(fk.wetterwette.node, Vector3(-0.6, 0.3, -2.0), Vector3(-0.6, 0, 0), 0.05)
		fk.wetterwette.set_process(false)
		for a in fk.wetterwette.ARTEN:
			(fk.wetterwette.symbole[a][0] as Node3D).visible = a == "regen"])
	sp.append(["wette2", func():
		for a in fk.wetterwette.ARTEN:
			(fk.wetterwette.symbole[a][0] as Node3D).visible = a == "wind"
		await w.call(0.5)])
	sp.append(["album", func():
		m.prog.fotowand = {"album": [{"id": 1, "motiv": "baum", "von": "Holzfäller89", "z": 1}, {"id": 2, "motiv": "opa", "von": "Holzfäller89", "z": 1}, {"id": 3, "motiv": "", "von": "Mo", "z": 9}]}
		fk.fotos.album_oeffnen()
		fk.natur.buch.blaettern(1)
		await w.call(2.0)])
	sp.append(["sterne", func():
		if fk.natur.buch.has_method("zu"):
			fk.natur.buch.zu()
		m.prog.sternbilder = [0, 1]
		m._pose(m.geschichten.WARTE_POS + Vector3(0, 0.5, 12), m.geschichten.WARTE_POS, 0.0)
		m.open_overlay("sterne")
		await w.call(2.0)])
	sp.append(["sterne2", func():
		m.geschichten.warte.geschafft = 2
		m._fill_overlay()
		await w.call(2.0)])
	for d in [2.2, 8.0]:
		sp.append(["name_%d" % int(d), func():
			m.open_overlay("")
			var o := Vector3.ZERO
			for l in m.get_tree().get_nodes_in_group("wname"):
				if l is Label3D and "LAGER" in l.text.to_upper():
					print("NAME ", l.text, " ", l.font_size, " ", l.global_position)
					if o == Vector3.ZERO and "/" in l.text:
						o = l.global_position
			var zu: Vector3 = (m._flat(m.FIRE_POS) - o) * Vector3(1, 0, 1)
			m._pose(o * Vector3(1, 0, 1) + zu.normalized() * d + Vector3(0, 0.3, 0), o, atan2(o.y - 1.8, d))
			await w.call(2.0)])
	for lv in [0, 2]:
		sp.append(["fabrik%d" % lv, func():
			m.sync_fab({"open": true, "lvl": [lv, lv, lv, lv, lv], "helper": [false, false, false, false, false], "power": 0, "lager": 0})
			m._pose(m.FAB_POS + Vector3(2, 0.3, 8), m.FAB_POS + Vector3(2, 0, 0), 0.0)
			m.build_all_near(m.local_player.position)
			await w.call(3.0)])
		sp.append(["fabrik%dh" % lv, func():
			m._pose(m.FAB_POS + Vector3(2, 0.3, -9), m.FAB_POS + Vector3(2, 0, 0), 0.0)
			await w.call(2.0)])
	sp.append(["bank", func():
		var b: Node3D = m.hmarkt.bank
		await vor.call(b, Vector3(1.0, 0.4, -7.0), Vector3.ZERO, -0.1)
		print("BANK ", b.global_position, " FEUER ", m.FIRE_POS, " TROMMEL ", m.drum_p)])
	sp.append(["bank_oben", func():
		var b: Node3D = m.hmarkt.bank
		m._pose(b.global_position + Vector3(0, 14, 9), b.global_position, -1.0)
		m.local_player.set_physics_process(false)
		await w.call(1.5)
		m.local_player.set_physics_process(true)])
	sp.append(["schnitz", func():
		m._pose(m.SPAWN + Vector3(0, 0.3, 4), m.FIRE_POS, 0.0)
		m.feste.sch_fig = -1
		m.open_overlay("schnitzen")
		await w.call(1.5)])
	sp.append(["upg_rucksack", func():
		m.open_overlay("")
		await w.call(0.5)
		m.open_overlay("rucksack")
		await w.call(2.0)])
	sp.append(["upg_paco", func():
		m.open_overlay("")
		await w.call(0.5)
		m.upgf.wahl["garage"] = "papagei"
		m.open_overlay("garage")
		await w.call(2.0)])
	sp.append(["vorher", func():
		m.open_overlay("")
		await w.call(0.5)
		fk.campmitte.fenster_art = "bilder"
		fk.oeffnen(fk.campmitte, m.local_player.global_position)
		await w.call(1.5)])
	for k in 1:
		sp.append(["hoehle%d" % k, func():
			m.open_overlay("")
			await w.call(0.3)
			m.set_meta("bild_k", k)
			m.open_overlay("bild")
			await w.call(1.0)])
	sp.append(["malfels", func():
		m.open_overlay("")
		var p: Vector3 = m.geschichten.bild_pos(0)
		var l: Vector3 = m._flat(m.lichtung_pos(2))
		m.build_all_near(p)
		m._pose(p + (l - p).normalized() * 3.2 + Vector3(0, 0.3, 0), p, -0.05)
		await w.call(2.5)])
	sp.append(["pfahl", func(): await vor.call(fk.kapitel.node, Vector3(0.6, 0.3, -2.6), Vector3.ZERO, -0.1)])
	sp.append(["juwel", func():
		m._pose(m.SPAWN + Vector3(0, 0.3, 4), m.FIRE_POS, 0.0)
		m.juwelen.aktiv = true
		m.open_overlay("juwel")
		m.juwelen._bauen()
		await w.call(1.5)])
	sp.append(["titel", func():
		m.juwelen.zu()
		m.open_overlay("")
		m._pose(m.lichtung_pos(5) + Vector3(0, 0.5, 0), m.FIRE_POS, 0.0)
		m.build_all_near(m.local_player.position)
		await w.call(2.0)
		m._pose(m.SPAWN + Vector3(0, 0.5, 4), m.FIRE_POS, 0.0)
		await w.call(1.2)])
