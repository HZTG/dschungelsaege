extends Node
var m: Node


func p(n: String, f: Callable) -> void:
	m.shot_posen.append([n, f])


func warte(s: float) -> void:
	await get_tree().create_timer(s).timeout


func posen() -> void:
	m.prog["earned"] = 4.8e6
	m.prog["ms"] = 99
	m.unlocked_zone = 25
	m.cfg.tut = 99
	var teil := "alle"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--b3="):
			teil = a.substr(5)
	if teil in ["alle", "klein"]:
		_klein()
	if teil in ["alle", "gross"]:
		_gross()
	if teil == "mega":
		_mega()
	if teil == "drei":
		_drei()


func _klein() -> void:
	p("name", func():
		m.day_time = 0.5
		var o: Vector3 = m._at_q(0.4, m.ZR[0] + 16.0) + Vector3(0, 0.1, 0)
		m._pose(o, o + Vector3(0, 0, -20), 0.12)
		for i in 3:
			var d: Node3D = load("res://player.gd").new()
			d.main = m
			d.peer_id = 2 + i
			d.player_name = ["Lena", "Tobias", "Mia"][i]
			m.add_child(d)
			d.position = o + Vector3(-3.0 + i * 2.4, 0, -5.0 - i * 1.2)
			d.set_physics_process(false)
			d.set_process(false)
			d._apply_skin(i)
			d.name_label.text = "Lv %d  %s" % [12 + i * 7, d.player_name] + ("\n« Baumflüsterer »" if i == 1 else "")
		await warte(1.0))
	p("axt", func():
		var o: Vector3 = m._at_q(0.42, m.ZR[1] + 20.0) + Vector3(0, 0.1, 0)
		m._pose(o, o + Vector3(20, 0, 3), 0.02)
		await warte(5.0))
	for k in [["tag", 0.45, 0.42], ["mittag", 0.5, 0.9], ["abend", 0.72, 0.3]]:
		p("himmel_" + k[0], func():
			m.day_time = k[1]
			var o: Vector3 = m.CENTER + Vector3(3, 0.2, 30)
			m._pose(o, o + Vector3(6, 0, 20), k[2])
			await warte(1.5))
	var n: Node3D = m.funktionen.museum.node
	for k in [["eingang", Vector3(0.6, 0.3, -4.0), Vector3(0, 0, 0), -0.2], ["links", Vector3(-3.0, 0.3, -2.6), Vector3(-1.2, 0, 1.0), -0.35], ["vitrine", Vector3(-2.6, 0.3, 0.2), Vector3(-5, 0, 0.2), -0.3], ["hinten", Vector3(1.6, 0.3, 2.3), Vector3(0, 0, -1.0), -0.35], ["rechts", Vector3(3.0, 0.3, -1.0), Vector3(0.0, 0, 0.0), -0.35]]:
		p("museum_" + k[0], func():
			m.day_time = 0.5
			m.prog["museum"] = {"stuecke": ["fossil", "bernstein", "obsidian", "ente", "juwel"], "funde": m.funktionen.museum.FUNDE.keys().slice(0, 9)}
			m.funktionen.museum._auffrischen()
			m._pose(n.global_transform * k[1], n.global_transform * k[2], k[3])
			await warte(1.0))
	p("meldung", func():
		m.day_time = 0.5
		var o: Vector3 = m.CENTER + Vector3(3, 0.2, 30)
		m._pose(o, o + Vector3(6, 0, -20), 0.0)
		m.meld.schlange.clear()
		m.meld.jetzt = {}
		m.notify_local("Puh, ist der schwer! Allein schleppst du ihn langsam. Mit einem Freund am anderen Ende geht es schneller und gibt mehr Geld.")
		await warte(0.7))
	p("vogel", func():
		m.meld.schlange.clear()
		m.meld.jetzt = {}
		var o: Vector3 = m.CENTER + Vector3(3, 0.2, 30)
		m._pose(o, o + Vector3(-14, 0, -20), 0.12)
		if m.funktionen.get("wegvogel"):
			m.funktionen.wegvogel.zeig(o + Vector3(-50, 0, -70))
		await warte(3.0))


func _gross() -> void:
	var ort: Node = m.draussen.insel.ort
	for k in [["steg", Vector3(0.5, 0.3, 45), Vector3(0, 0, 10), 0.0], ["mitte", Vector3(-10, 0.3, 10), Vector3(20, 0, -20), 0.0], ["oben", Vector3(10, 22, 50), Vector3(0, 0, 0), -0.4], ["hinten", Vector3(14, 0.3, -20), Vector3(-20, 0, 5), 0.0]]:
		p("insel_" + k[0], func(): await ort._pose(k[1], k[2], k[3]))
	var mp: Vector3 = m.mega_pos()
	var zu: Vector3 = (m.CENTER - mp).normalized()
	p("mega_nah", func():
		m.day_time = 0.5
		m._pose(mp + zu * 24.0 + Vector3(0, 0.3, 0), mp, 0.22)
		await warte(3.0))
	p("mega_seite", func():
		m._pose(mp + zu.rotated(Vector3.UP, 0.9) * 22.0 + Vector3(0, 0.3, 0), mp, 0.22)
		await warte(4.0))
	p("mega_schlag", func():
		m.set_special_hp(0, m.specials[0].hp * 0.98)
		await warte(0.12))
	for z in [3, 6, 10, 14, 19, 24]:
		p("wald_z%d" % z, func():
			m.day_time = 0.5
			var o: Vector3 = m._at_q(-PI / 2.0 + 0.12, m.ZR[z] - 8.0) + Vector3(0, 0.1, 0)
			m._pose(o, mp, 0.15)
			await warte(3.0))
	for z in [3, 9, 14, 17, 21, 22]:
		p("blick_z%d" % z, func():
			m.day_time = 0.5
			var b: Array = m.zonen.bild_pose(z, "blick")
			if not b.is_empty():
				await m.zonen._bild(b)
			m.day_time = 0.5
			await warte(1.0))


func _drei() -> void:
	var ort: Node = m.draussen.insel.ort
	for k in [] if true else [["huette", Vector3(22, 0.3, -9), Vector3(30, 0, -20), 0.0], ["spuren", Vector3(8, 0.3, 13), Vector3(33, 0, 21), -0.2], ["huegel", Vector3(-2, 0.3, -4), Vector3(-12, 0, -13), 0.0]]:
		p("insel_" + k[0], func(): await ort._pose(k[1], k[2], k[3]))
	var g: Node = m.draussen.wald.luecken
	var mp: Vector3 = m.mega_pos()
	for z: int in [3, 4, 8, 12, 17, 21, 23]:
		var k: int = (3 - z % 3) % 3
		p("luecke_z%d" % z, func():
			m.day_time = 0.5
			m._pose(g.ort(z, k) + Vector3(0, 0.1, 0), mp, 0.2)
			await warte(3.0)
			var c: Camera3D = m.get_viewport().get_camera_3d()
			print("LUECKBILD z%d fern=%s bei %s" % [z, g.w.fern.visible, c.unproject_position(g.w.fern.global_position + Vector3(0, g.w.fern.scale.y * 60.0, 0))]))


func _mega() -> void:
	var mp: Vector3 = m.mega_pos()
	var zu: Vector3 = (m.CENTER - mp).normalized()
	for i in 5:
		p("mega_%d" % i, func():
			m.day_time = 0.5
			m._pose(mp + zu.rotated(Vector3.UP, 0.3) * 19.0 + Vector3(0, 0.3, 0), mp, 0.3)
			await warte(2.0)
			var ge: Node = null
			for c in m.specials[0].face.get_children():
				if c.has_method("schlag"):
					ge = c
			ge.set_process(false)
			ge.zu = 0.0
			ge.aua = 0.0
			if i > 0:
				m.set_special_hp(0, m.specials[0].hp * 0.99)
				var vor: int = ge.nr
				ge._process(0.01)
				print("MEGABILD Grimasse nach Schlag: %d -> %d" % [vor, ge.nr])
				ge.aua = 1.0
				ge.zu = 0.0
			ge._stellen()
			await warte(0.3))
