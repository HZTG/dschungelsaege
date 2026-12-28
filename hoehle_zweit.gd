extends "res://sonder_zweit.gd"
## Update 218: die Kopfüber-Höhle zu dritt: --host --port=7000 --hoehlezwei startet Ada und Ben. Beide sind unten, der Host bleibt im Camp (HOEHLEZWEI ...).


func _init() -> void:
	lauf = "hoehlezwei"


func _host() -> void:
	fk = main.funktionen
	var h: Node = fk.kopfhoehle
	var weg := str(main.get_path_to(h))
	var o: Vector3 = h.ort()
	main.unlocked_zone = 5
	main._send_team(0, "")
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
	_pruef(int(h.hiebe[1]) == 1 and await _sieht(ada, "fk.kopfhoehle.hiebe[1]") == 1, "ein Hieb zählt einmal, Ada sieht ihn")
	for i in 40:
		if not h.steht[1]:
			break
		los.rpc_id(ben, weg, "req_hack", [1], Vector3.INF)
		await _warte(0.6)
	_pruef(not h.steht[1] and await _sieht(ada, "fk.kopfhoehle.steht[1]") == false, "der Baum ist bei allen gefallen")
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
