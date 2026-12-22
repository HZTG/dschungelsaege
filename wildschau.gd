extends RefCounted
## Kontrollbilder Abenteuer-Viertel (--campschau=wild), Update 149


static func posen(main: Node, luft: Callable) -> void:
	var sp: Array = main.shot_posen
	var LP := preload("res://lagerplan.gd")
	var pose := func(nm: String, ort: String, von: Vector3, zu: Vector3, zeit: float):
		sp.append([nm, func():
			main.day_time = zeit
			var b := Basis(Vector3.UP, LP.dreh(ort))
			luft.call(LP.ort(ort) + b * von, LP.ort(ort) + b * zu)])
	main.set_tree_states(main._clear_ids(main.TEMPLES[0], 24.0), 2)  # freie Sicht für die Kamera
	main.prog["waechter"] = 8  # Nebel im Wächter-Tor
	for z in [["tag", 0.5], ["nacht", 0.93]]:
		pose.call("w_warte_" + z[0], "Sternwarte", Vector3(-4.4, 3.4, -6.2), Vector3(0, 3.4, 0), z[1])
		pose.call("w_waechter_" + z[0], "Waechter", Vector3(-4.0, 3.0, -10.5), Vector3(-1, 3.6, 0), z[1])
	pose.call("w_warte_hinten", "Sternwarte", Vector3(5.0, 3.0, 3.5), Vector3(0, 2.8, 0), 0.5)
	pose.call("w_denkmal", "Denkmal", Vector3(-2.6, 2.2, -5.6), Vector3(0, 2.8, 0), 0.5)
	pose.call("w_wetter", "Wetterstation", Vector3(-1.5, 2.0, -6.0), Vector3(0, 1.9, 0), 0.5)
	pose.call("w_exp", "ExpeditionsTor", Vector3(-2.0, 2.2, -11.5), Vector3(0, 2.8, -3), 0.5)
	pose.call("w_portal_nacht", "portal", Vector3(-3.0, 2.0, -6.0), Vector3(0, 2.2, 0), 0.93)
	pose.call("w_altar", "altar", Vector3(-4.0, 3.4, -8.5), Vector3(0, 2.2, 0), 0.5)
	for n in [1, 3, 6, 8]:
		sp.append(["w_turm%d" % n, func():
			main.day_time = 0.5
			main.prog["bauwerk"] = {"stufe": n, "holz": 40, "brett": 20, "kohle": 2, "saege": 2, "bau": 0.0, "wer": {}}
			var k: Node3D = main.bauwerk.node
			luft.call(k.global_transform * Vector3(-9.0, 7.0 + n, -13.0 - n * 1.3), k.global_transform * Vector3(0, 2.0 + n * 1.1, 0))])
	sp.append(["w_turm_tafel", func():
		main.day_time = 0.5
		var k: Node3D = main.bauwerk.node
		main.prog["bauwerk"] = {"stufe": 2, "holz": 40, "brett": 20, "kohle": 2, "saege": 2, "bau": 0.0, "wer": {}}
		luft.call(k.global_transform * Vector3(-6.0, 1.9, -10.5), k.global_transform * Vector3(-5.8, 1.9, -6.0))
		await main.get_tree().create_timer(1.5).timeout])
	var tp: Vector3 = main.TEMPLES[0]
	for e in [["vorn", Vector3(-6.5, 5.0, -15.0), Vector3(0, 5.0, 0), 0.5], ["hinten", Vector3(11, 7, 11), Vector3(0, 4.5, 0), 0.5], ["nacht", Vector3(4.5, 3.0, -14.5), Vector3(0, 5.2, 0), 0.93], ["truhe", Vector3(0.3, 5.7, -4.6), Vector3(0, 4.6, -1.0), 0.5]]:
		sp.append(["w_tempel_" + e[0], func():
			main.day_time = e[3]
			luft.call(tp + e[1], tp + e[2])
			main.local_player.position = tp + Vector3(20, 0.5, 0)])
	# Laufprobe: Wendeltreppe und Tempeltreppe wirklich hochgehen (echte Physik)
	sp.append(["w_lauf", func():
		var w: Node3D = main.geschichten.warte
		var weg := []
		for i in 25:
			var g := lerpf(w.TREPPE_AB - 6.0, w.TREPPE_BIS + 60.0, i / 24.0)
			weg.append(w.global_transform * w.kreis(1.56, g, 0.0))
		print("WILDLAUF warte hoehe %.2f (soll 2.8)" % await _lauf(main, weg))
		weg = []
		for i in 10:
			weg.append(tp + Vector3(0, 0, lerpf(-9.4, -2.6, i / 9.0)))
		print("WILDLAUF tempel hoehe %.2f (soll 3.9)" % await _lauf(main, weg))])
	sp.append(["w_abschied", func():
		main.day_time = 0.5
		main.won = true
		await main.get_tree().create_timer(2.0).timeout
		var k: Node3D = main.get_node("Abschiedstafel")
		luft.call(k.global_transform * Vector3(-1.2, 1.9, -4.6), k.global_transform * Vector3(0, 1.8, 0))])
	sp.append(["w_himmel_a", func():
		main.day_time = 0.93
		main.prog["sternbilder"] = [0, 2]
		var w: Node3D = main.geschichten.warte
		main.local_player.position = w.global_transform * Vector3(0, 0.5, -3.2)
		main.local_player.cam.make_current()
		main.geschichten.use(["gesch", "warte"])
		await main.get_tree().create_timer(3.5).timeout
		for k in 4:
			w._stern(k, 1, main.geschichten.STERNBILDER[1].p, main.geschichten.star_sel)
		await main.get_tree().create_timer(1.5).timeout])
	sp.append(["w_himmel_b", func():
		var w: Node3D = main.geschichten.warte
		for k in [4, 5]:
			w._stern(k, 1, main.geschichten.STERNBILDER[1].p, main.geschichten.star_sel)
		await main.get_tree().create_timer(1.5).timeout])


## Kapsel wie der Spieler (r 0.4, 1.8 hoch) läuft die Punkte ab, Rückgabe = Fußhöhe am Ende
static func _lauf(main: Node, weg: Array) -> float:
	var c := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.4
	k.height = 1.8
	cs.shape = k
	cs.position.y = 0.9
	c.add_child(cs)
	main.add_child(c)
	c.global_position = weg[0] + Vector3(0, 0.3, 0)
	for p in weg:
		for i in 60:
			await main.get_tree().physics_frame
			var d := Vector3(p.x - c.global_position.x, 0, p.z - c.global_position.z)
			if d.length() < 0.12:
				break
			c.velocity = d.normalized() * 3.0 + Vector3(0, minf(c.velocity.y, 0.0) - 0.4, 0)
			c.move_and_slide()
			if c.is_on_floor():
				c.velocity.y = 0.0
	var y := c.global_position.y
	c.queue_free()
	return y
