extends "res://sonder_zweit.gd"
## Update 218: die Kopfüber-Höhle zu dritt: --host --port=7000 --hoehlezwei startet Ada und Ben. Beide sind unten, der Host bleibt im Camp (HOEHLEZWEI ...).
## Mit --mobile --hoehlezwei --allein läuft der Host stattdessen selbst den ganzen Weg ab.


func _init() -> void:
	lauf = "hoehlezwei"


func _host() -> void:
	fk = main.funktionen
	var h: Node = fk.kopfhoehle
	var weg := str(main.get_path_to(h))
	var o: Vector3 = h.ort()
	main.unlocked_zone = 5
	main._send_team(0, "")
	await _bis("Gastgeber ist da", func(): return main.in_game and main.local_player != null, 60.0)
	await _warte(4.0)
	if "--allein" in OS.get_cmdline_user_args():  # mit --mobile, dort geht das Laufen auch ohne Fenster
		await _weg(h)
		return
	_starten("ada", "Ada", 1)
	_starten("ben", "Ben", 2)
	await _bis("Ada und Ben sind da", func(): return _nr("Ada") != 0 and _nr("Ben") != 0 and pid.size() == 2, 240.0)
	if pid.size() < 2:
		return
	await _warte(6.0)
	var ada := _nr("Ada")
	var ben := _nr("Ben")
	await _tu([ada], weg, "req_rein", [], Vector3(0, 0.3, 0))
	_pruef(not h.innen(main._player(ada).global_position), "vom Camp aus kommt niemand hinein")
	var vorn: Vector3 = h.EINGANG + Basis(Vector3.UP, h.EINGANG_RY) * Vector3(0, 0.3, -6.0)
	await _tu([ada, ben], weg, "req_rein", [], vorn)
	await _warte(2.0)
	_pruef(h.leute().size() == 2 and h.drin == null and await _sieht(ada, "fk.kopfhoehle.drin.baum.size()") == 6, "Ada und Ben sind unten, beim Host im Camp ist die Höhle nicht gebaut")
	# Drehen
	await _sieht(ada, "main.local_player.set(\"global_position\", Vector3(%f, 0.1, %f))" % [o.x, o.z + 6.6])
	await _sieht(ada, "fk.kopfhoehle.drehen(0)")
	await _warte(3.5)
	_pruef(main._player(ada).kopf and main._player(ada).global_position.y > 9.0, "der Host sieht Ada an der Decke: %s" % [main._player(ada).global_position])
	var y = await _sieht(ben, "[main._player(%d).kopf, main._player(%d).basis.y.y, main._player(%d).global_position.y]" % [ada, ada, ada])
	_pruef(y is Array and y[0] and y[1] < -0.9 and y[2] > 9.0, "Ben sieht Ada kopfüber: %s" % [y])
	# Blumen: Ben am Boden darf die Deckenblume nicht wecken
	var b: Array = h.DRIN.BLUMEN
	await _tu([ben], weg, "req_blume", [0], o + Vector3(b[0][0].x, 0.1, b[0][0].z + 1.0))
	_pruef(h.blumen[0] == 0, "für Ben am Boden schläft die Deckenblume weiter")
	await _tu([ben], weg, "req_schatz", [], o + h.DRIN.SOCKEL + Vector3(0, 0.1, 2.5))
	_pruef(not h.hat_baum("Ben"), "ohne die Blumen gibt es keinen Baum")
	await _tu([ada], weg, "req_blume", [0], o + b[0][0] + Vector3(0, -0.05, 1.0))
	await _tu([ben], weg, "req_blume", [1], o + Vector3(0.4, 0.4, -4.6))
	await _tu([ada], weg, "req_blume", [2], o + b[2][0] + Vector3(0, -0.05, 1.0))
	_pruef(h.tor_auf() and await _sieht(ben, "fk.kopfhoehle.tor_auf()") == true, "alle drei sind wach, das Tor ist für beide offen: %s" % [h.blumen])
	# Baum: beide hacken, er fällt einmal und gibt einmal Holz
	var vor: int = main.drops.size()
	var p: Vector3 = o + h.DRIN.BAEUME[1] + Vector3(0, 0.1, 1.6)
	await _tu([ben], weg, "req_hack", [1], p)
	_pruef(int(h.hiebe[1]) == 1 and await _sieht(ada, "fk.kopfhoehle.hiebe.max()") == 1, "ein Hieb zählt einmal, Ada sieht ihn")
	for i in 40:
		if not h.steht[1]:
			break
		los.rpc_id(ben, weg, "req_hack", [1], Vector3.INF)
		await _warte(0.6)
	_pruef(not h.steht[1] and await _sieht(ada, "fk.kopfhoehle.steht.has(false)") == true, "der Baum ist bei allen gefallen")
	await _tu([ben], weg, "req_hack", [1], p)
	await _warte(h.WEG_S)
	var da: Array = main.drops.values().filter(func(d): return is_instance_valid(d.node) and h.innen(d.node.global_position)) if main.drops is Dictionary else []
	_pruef(da.size() == h.STAEMME, "unten liegen %d Stämme (vorher %d Sachen in der Welt)" % [da.size(), vor])
	if not da.is_empty():
		print("HOEHLEZWEI liegt bei %s" % [da.map(func(d): return d.node.global_position - o)])
	# Belohnung: jeder bekommt seinen Baum genau einmal
	var geld: float = main.money
	await _tu([ada, ben], weg, "req_schatz", [], o + h.DRIN.SOCKEL + Vector3(0, 0.1, 2.5))
	await _tu([ada, ben], weg, "req_schatz", [], o + h.DRIN.SOCKEL + Vector3(0, 0.1, 2.5))
	_pruef(h.hat_baum("Ada") and h.hat_baum("Ben") and await _sieht(ada, "fk.einrichten.gibt_es(\"kopfbaum\")") == true and not fk.einrichten.gibt_es("kopfbaum"), "Ada und Ben haben den Baum, der Host noch nicht, Geld +%s" % main.fmt(main.money - geld))
	await _sieht(ada, "fk.kopfhoehle.raus()")
	await _warte(3.0)
	var z = await _sieht(ada, "[main.local_player.kopf, main.local_player.up_direction.y, fk.kopfhoehle.drin == null]")
	_pruef(z is Array and not z[0] and z[1] > 0.9 and z[2] and main._flat(main._player(ada).global_position).distance_to(h.EINGANG) < 12.0, "Ada steht wieder richtig herum im Wald: %s" % [z])
	OS.kill(pid[ben])
	await _bis("nach 45 Sekunden ohne Leute schlafen die Blumen wieder", func(): return h.blumen.max() == 0, 90.0)
	OS.kill(pid[ada])


## Host allein: läuft den ganzen Weg wirklich ab (gedrückte Tasten, echte Kollision)
func _weg(h: Node) -> void:
	var lp = main.local_player
	var o: Vector3 = h.ort()
	main.day_time = 0.4
	lp.global_position = h.EINGANG + Basis(Vector3.UP, h.EINGANG_RY) * Vector3(0, 0.3, -9.0)
	await _warte(1.0)
	lp.yaw = h.EINGANG_RY + PI
	await _geh(1.6)
	_pruef(main._flat(lp.global_position).distance_to(h.EINGANG) < 6.0, "vom Weg aus steht nichts vor dem Eingang: noch %.1f m" % main._flat(lp.global_position).distance_to(h.EINGANG))
	h.req_rein.rpc_id(1)
	await _warte(2.5)
	_pruef(h.innen(lp.global_position) and lp.is_on_floor(), "unten angekommen, steht auf dem Boden")
	lp.yaw = 0.0
	await _geh(4.0)
	var l: Vector3 = lp.global_position - o
	_pruef(l.z < 20.0 and absf(l.y) < 0.3, "unter dem Felsbogen durch: %s" % l)
	await _geh(8.0)
	l = lp.global_position - o
	_pruef(l.z > 4.4 and l.z < 6.6 and absf(l.y) < 0.4, "am See ist unten Schluss: %s" % l)
	h.drehen(0)
	await _warte(2.4)
	_pruef(lp.kopf and lp.is_on_floor() and absf(lp.global_position.y - 10.0) < 0.3, "steht an der Decke: %.2f" % lp.global_position.y)
	Input.action_press("jump")
	await _warte(0.25)
	Input.action_release("jump")
	var y1: float = lp.global_position.y
	await _warte(1.2)
	_pruef(y1 < 9.8 and absf(lp.global_position.y - 10.0) < 0.3, "springt an der Decke und fällt zurück nach oben: %.2f -> %.2f" % [y1, lp.global_position.y])
	lp.global_position = o + Vector3(0, 9.95, 5.0)
	lp.yaw = 0.0
	await _geh(6.5)
	l = lp.global_position - o
	_pruef(l.z < -12.6 and absf(l.y - 10.0) < 0.4, "läuft an der Decke über den See: %s" % l)
	for i in 3:
		lp.kippen(h.DRIN.BLUMEN[i][1], Vector3.INF, true)
		lp.global_position = o + h.DRIN.BLUMEN[i][0] + Vector3(0, -0.05 if h.DRIN.BLUMEN[i][1] else 0.2, 1.2)
		await _warte(0.5)
		lp.yaw = 0.0
		lp.pitch = 0.0
		await _warte(0.3)
		_pruef(h.drin.target() == ["blume", i], "Blume %d lässt sich anschauen und wecken: %s" % [i, h.drin.target()])
		h.req_blume.rpc_id(1, i)
	lp.kippen(false, Vector3.INF, true)
	lp.global_position = o + Vector3(0, 0.1, -19.0)
	await _warte(4.0)
	lp.yaw = 0.0
	await _geh(3.0)
	l = lp.global_position - o
	_pruef(l.z < -26.0, "durch das runde Tor in die Kammer: %s" % l)
	_pruef(h.drin.target() == ["schatz"], "vor dem Baum: %s" % [h.drin.target()])
	# echter Axthieb, vom Boden und von der Decke aus
	for k in [false, true]:
		var i := 4 if k else 1
		lp.kippen(k, Vector3.INF, true)
		lp.global_position = o + h.DRIN.BAEUME[i] + Vector3(0, 9.95 if k else 0.1, 1.5)
		lp.yaw = 0.0
		lp.pitch = -0.1
		await _warte(0.6)
		Input.action_press("chop")
		await _warte(20.0)
		Input.action_release("chop")
		_pruef(not h.steht[i], "Baum %d mit der Axt gefällt, %s (Hiebe %d)" % [i, "an der Decke" if k else "vom Boden aus", h.hiebe[i]])
	lp.kippen(false, Vector3.INF, true)
	await _warte(1.0)
	var vor: int = main.carry.get(1, 0)
	lp.global_position = o + h.DRIN.AUSGABE + Vector3(0, 0.1, 0)
	await _warte(12.0)
	_pruef(main.carry.get(1, 0) >= vor + 2 or main.carry.get(1, 0) >= main.bag_cap(), "das Holz lässt sich unten aufheben: %d -> %d" % [vor, main.carry.get(1, 0)])
	h.raus()
	await _warte(2.5)
	_pruef(not h.innen(lp.global_position) and h.drin == null, "wieder draußen")
	h.blumen_stand([0, 0, 0], -1)
	h.stand_an([0, 0, 0], h.steht.map(func(_x): return true))
	lp.global_position = Vector3(0, 0.3, 0)


func _geh(sek: float) -> void:
	Input.action_press("move_forward")
	await _warte(sek)
	Input.action_release("move_forward")
	await _warte(0.2)
