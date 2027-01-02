extends "res://ruhe_zweit.gd"
## Update 224: die Spiele im Camp und auf der Insel mit Freunden: --host --port=7000 --spielezwei. Ada spielt mit, Ben kommt mittendrin dazu,
## dann stürzt Ada ab. Sieht jeder dasselbe, und geht das Spiel ohne sie weiter?


func _init() -> void:
	lauf = "spielezwei"


func _host() -> void:
	fk = main.funktionen
	fk.orte_alle = true
	main.unlocked_zone = 10
	main.cfg["tut"] = main.tutor.FERTIG
	main.day_time = 0.4
	main.draussen.klima.force = "trocken"
	main.stoerer.aus = true
	for s in [fk.bowling, fk.kuerbisball]:
		s.alle = true
	main.prog["inseln"] = true
	main._send_team(0, "")
	_starten("ada", "Ada", 1)
	await _bis("Ada ist da", func(): return _nr("Ada") != 0 and pid.size() == 1, 240.0)
	if pid.is_empty():
		return
	await _warte(6.0)
	var ada := _nr("Ada")
	# Rodeln. Ohne Bild hat die Insel keinen Boden und das Meer trägt jeden weg, darum rodelt nur Ada
	# shortcut: die Schneeballschlacht fehlt hier aus demselben Grund, sie fragt den Gastgeber genauso ab
	var ro: Node = fk.rodeln
	for k in 8:
		if ada in ro.leute:
			break
		await _sieht(ada, "main.local_player.set(\"global_position\", %s)" % var_to_str(ro.insel.ort.M + ro.LIFT + Vector3(0, 2.0, 0)))
		await _warte(0.15 + 0.05 * k)
		await _tu([ada], str(main.get_path_to(ro)), "req_dazu")
	await _bis("der Lift fährt", func(): return ro.phase == "hoch", 20.0)
	await _warte(0.5)
	await _gleich([ada], "[fk.rodeln.phase, fk.rodeln.leute]", [ro.phase, ro.leute], "Rodeln")
	# der Gastgeber fährt mit dem Schiff, Ada rodelt allein weiter
	ro.insel.fahrt = {"t": 0.0, "dauer": 999.0, "hin": false, "ende": false}
	main.local_player.global_position = ro.insel.SEE + Vector3(0, 1.0, 0)
	await _warte(1.5)
	_pruef(ro.leute == [ada] and ro.phase != "", "der Gastgeber fährt Schiff, Ada rodelt weiter: %s %s" % [ro.phase, ro.leute])
	ro.insel.fahrt = {}
	ro.stand.rpc("", [], [])
	await _warte(1.0)
	# Bowling und Kürbisball: Ben kommt mitten hinein, Ada verschwindet
	var bo: Node = fk.bowling
	var ku: Node = fk.kuerbisball
	await _tu([ada, 1], str(main.get_path_to(bo)), "req_dazu", [], bo.node.global_position + Vector3(0, 0.3, 0))
	_pruef(bo.leute.size() == 2, "beide bowlen: %s" % [bo.leute])
	await _bis("das Bowling beginnt", func(): return bo.phase == "ziel", 25.0)
	var ben: int = await _dazu("ben", "Ben", 2)
	if ben == 0:
		return
	await _warte(4.0)
	for g in [ada, ben]:
		await _gleich([g], "fk.bowling.leute", bo.leute, "Bowling, wer spielt")
	OS.kill(pid[ada])
	await _bis("Ada ist weg", func(): return main._player(ada) == null, 40.0)
	await _bis("das Bowling geht ohne Ada weiter", func(): return not bo.leute.any(func(l): return l[0] == ada) and bo.phase != "", 40.0)
	await _warte(1.0)
	await _gleich([ben], "fk.bowling.leute", bo.leute, "ohne Ada")
	main.local_player.global_position = ku.node.global_position + Vector3(0, 0.3, 0)
	await _bis("keiner mehr an der Bahn: Schluss", func(): return bo.phase == "", 20.0)
	for g in [1, ben]:
		await _tu([g], str(main.get_path_to(ku)), "req_dazu", [0 if g == 1 else 1], ku.node.global_position + Vector3(0, 0.3, 0))
	await _bis("der Kürbis rollt", func(): return ku.phase == "lauf", 25.0)
	await _warte(1.0)
	await _gleich([ben], "[fk.kuerbisball.phase, fk.kuerbisball.leute]", [ku.phase, ku.leute], "Kürbisball")
	OS.kill(pid[ben])
	await _bis("der Gastgeber spielt allein weiter", func(): return ku.leute.size() == 1 and ku.phase == "lauf", 40.0)
