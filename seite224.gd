extends RefCounted
# nur für die Bilderseite, kommt nicht ins Spiel


static func posen(m: Node, teil: String) -> void:
	m.cfg.filme = false
	m.unlocked_zone = 25
	if m.draussen.neu:
		m.draussen.neu.daten()["t"] = 99999.0
	var c: Vector3 = m._flat(m.CENTER)
	var flug := Camera3D.new()
	flug.fov = 62.0
	flug.far = 400.0
	m.add_child(flug)
	var warte := func(s: float): await m.get_tree().create_timer(s).timeout
	var ruhig := func(z: float):
		m.day_time = z
		m.world_event = ""
		m.draussen.klima.force = "trocken"
	var hud := func(an: bool): m.ui_root.visible = an
	var bild := func(nm: String, f: Callable): m.shot_posen.append([nm, f])
	var blick := func(nm: String, zeit: float, von: Vector3, zu: Vector3, figur: Vector3):  # freie Kamera, die Figur steht im Bild
		bild.call(nm, func():
			ruhig.call(zeit)
			hud.call(false)
			m._pose(figur, zu, 0.0)
			m.local_player.toggle_view()
			m.zonen.sofort(figur)
			await warte.call(5.0)
			flug.look_at_from_position(von, zu)
			flug.make_current()
			await warte.call(1.0))
	var weg := func(z: int, k: int, t: float) -> Array:
		var r: float = m.ZR[0]
		while r < m.ZR[25] * 1.3 and m._dist_c(m.zonen._weg_punkt(k, r)) < lerpf(m.ZR[z - 1], m.ZR[z], t):
			r += 1.0
		return [m.zonen._weg_punkt(k, r), m.zonen._weg_punkt(k, r + 15.0)]
	if teil.begins_with("w"):  # w3-11: Waldwege ohne Anzeigen, sonst wie zonenschau
		for z in Array(teil.substr(1).split("-")).map(func(x): return int(x)):
			for k in m.TRAILS:
				var a: Array = weg.call(z, k, 0.35 if k % 2 == 0 else 0.75)
				bild.call("%02d_w%d" % [z, k], func():
					ruhig.call(0.45)
					hud.call(false)
					m._pose(a[0] + Vector3(0, 0.2, 0), a[1], -0.05)
					m.zonen.sofort(a[0])
					await warte.call(4.0))
	if teil == "tal":
		var e: Vector3 = m.waechter.EXP_POS
		for k in 2:
			bild.call("tal%d" % k, func():
				ruhig.call(0.45)
				hud.call(false)
				m.local_player.cam.make_current()
				m._pose(e + Vector3(0, 0.3, 24).rotated(Vector3.UP, k * PI / 2.0), e, 0.06)
				await warte.call(6.0))
		for w in [["weit", 18.0], ["nah", 8.0]]:
			bild.call("riese_" + w[0], func():
				ruhig.call(0.45)
				hud.call(false)
				if w[0] == "weit":
					m.waechter.exp_ende = m.waechter._now() + 900.0
					m.waechter.stufe = 5
					m.waechter._stufe_spawn()
					await warte.call(1.0)
				var s: Dictionary = m.specials[m.waechter._riese_id()]
				m._pose(s.pos + Vector3(0.5, 0.3, float(s.r) + w[1]), s.pos, 0.22)
				await warte.call(5.0))
	if teil == "kampf":
		var tr_: Node = m.waechter.trick
		for a in tr_.ARTEN:
			for w in [["weit", 14.0], ["nah", 2.6]]:
				bild.call("w_%s_%s" % [a, w[0]], func():
					ruhig.call(0.45)
					hud.call(false)
					tr_._pose_art(a, 16.0)
					await warte.call(3.0)
					var s: Dictionary = m.specials[m.waechter._waechter_id()]
					var innen: Vector3 = (c - m._flat(s.pos)).normalized()
					m._pose(s.pos + innen * (float(s.r) + w[1]) + Vector3(0, 0.2, 0), s.pos, 0.18)
					await warte.call(1.0))
	if teil == "hand":
		var a: Array = weg.call(1, 0, 0.5)
		for i in ["banane", "honig", "trank_kraft", "kokos", "harz"]:
			bild.call("hand_" + i, func():
				ruhig.call(0.45)
				hud.call(false)
				m._pose(a[0] + Vector3(0, 0.2, 0), a[1], -0.05)
				m.zonen.sofort(a[0])
				if i in m.ITEMS:
					m.inv[1] = {i: 3}
					m.my_inv = {i: 3}
					m.hotbar.legen(i, 2)
					await warte.call(0.5)
					m.my_inv = {i: 3}
					m.hotbar.waehlen(0)
					m.hotbar.waehlen(2)
				await warte.call(2.0)
				print("HAND ", i, " ", m.hotbar.hand))
	if teil == "wand":
		for o in ["schreinerei", "erfinder", "huette", "rucksack", "muehle", "garage", "schmiede"]:
			if not m.station_pos.has(o):
				print("WAND ohne ", o)
				continue
			bild.call("wand_" + o, func():
				ruhig.call(0.45)
				hud.call(false)
				m.local_player.cam.make_current()
				var p: Vector3 = m._flat(m.station_pos[o])
				var hin := (c - p).normalized()
				m._pose(p + hin * 14.0 + Vector3(0, 0.3, 0), p + hin * 40.0, -0.05)
				m.local_player.toggle_view()
				await warte.call(1.0)
				for n in 120:  # rückwärts, bis die Wand im Rücken ist
					m.local_player.move_and_collide(-hin * 0.15)
				m.local_player.velocity = Vector3.ZERO
				await warte.call(2.5))
	if teil == "fenster":
		for o in ["einstellungen", "inventar"]:
			bild.call("f_" + o, func():
				preload("res://fensterbild.gd").stand(m)
				ruhig.call(0.45)
				m._pose(c + Vector3(-7, 0.5, 21), c, 0.0)
				m.inv_tab = 2
				m.open_overlay(o)
				await warte.call(2.0))
	if teil == "text":
		for t in ["Tipp: Gerade liegen am Platz Haufen zum Werfen. Fünfzehn Treffer bringen ein Schmuckstück. Pass auf, die Schneemänner und Melonenmänner werfen zurück.", "Tipp: Gerade liegen am Platz Haufen zum Werfen."]:
			bild.call("text%d" % t.length(), func():
				ruhig.call(0.45)
				var a: Array = weg.call(1, 0, 0.3)
				m._pose(a[0] + Vector3(0, 0.2, 0), a[1], -0.05)
				await warte.call(9.0)
				m.meld.schlange = []
				m.meld.jetzt = {}
				m.meld.sofort(t)
				await warte.call(0.5))
		bild.call("text_mitte", func():
			var a: Array = weg.call(1, 0, 0.5)
			var d: Vector3 = (a[1] - a[0]).normalized()
			m._pose(a[0] + Vector3(0, 0.2, 0), a[0] + d.cross(Vector3.UP) * 20.0, -0.05)
			await warte.call(9.0)
			m.meld.schlange = []
			m.meld.jetzt = {}
			m.meld.sofort("Tipp: Gerade liegen am Platz Haufen zum Werfen. Fünfzehn Treffer bringen ein Schmuckstück. Pass auf, die Schneemänner und Melonenmänner werfen zurück.")
			await warte.call(0.5)
			print("TEXT seite ", m.meld.seite, " ", m.meld.karte.get_global_rect(), " von ", m.ui_root.size))
	if teil == "dorf":
		for v in [["abend", 0.765], ["tag", 0.45], ["nacht", 0.95]]:
			blick.call("dorf_%s_a" % v[0], v[1], c + Vector3(-7, 8, 21), c, c + Vector3(-3, 0.5, 9))
			blick.call("dorf_%s_b" % v[0], v[1], c + Vector3(5, 3.2, 12), c + Vector3(-1, 1.4, 0), c + Vector3(2.5, 0.5, 8))
	if teil == "schoen":
		var q := func(l: Array) -> Vector3: return (l[1] - l[0]).normalized()
		for v in [["bambus", 1, 2, 0.5, 0.74], ["kiefern", 2, 1, 0.55, 0.3], ["bruecke", 2, 3, 0.9, 0.76], ["farn", 3, 2, 0.4, 0.3], ["zone5", 5, 0, 0.5, 0.74], ["zone8", 8, 1, 0.5, 0.45], ["zone12", 12, 2, 0.5, 0.95]]:
			var a: Array = weg.call(v[1], v[2], v[3])
			var d: Vector3 = q.call(a)
			var s := d.cross(Vector3.UP)
			blick.call("s_" + v[0], v[4], a[0] - d * 5.5 + s * 1.3 + Vector3(0, 2.1, 0), a[0] + d * 12.0 + Vector3(0, 2.2, 0), a[0] + Vector3(0, 0.2, 0))
		blick.call("s_dorf_abend", 0.765, c + Vector3(-9, 4.5, 23), c + Vector3(0, 1.5, 0), c + Vector3(-4, 0.5, 12))
		blick.call("s_dorf_morgen", 0.28, c + Vector3(20, 7, 24), c + Vector3(0, 1, 0), c + Vector3(8, 0.5, 12))
		blick.call("s_dorf_nacht", 0.95, c + Vector3(-3, 2.6, 14), c + Vector3(0, 1.6, 0), c + Vector3(-1.5, 0.5, 9))
