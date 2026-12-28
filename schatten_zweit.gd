extends "res://sonder_zweit.gd"
## Update 213: das Schattentheater zu dritt: --host --port=7000 --schattenzwei startet Ada und Ben. Ada und Ben spielen, der Host schaut zu (SCHATTENZWEI ...).


func _init() -> void:
	lauf = "schattenzwei"


func _host() -> void:
	fk = main.funktionen
	var th: Node = fk.schattentheater
	var weg := str(main.get_path_to(th))
	main.day_time = 0.75
	main._send_team(0, "")
	_starten("ada", "Ada", 1)
	_starten("ben", "Ben", 2)
	await _bis("Ada und Ben sind da", func(): return _nr("Ada") != 0 and _nr("Ben") != 0 and pid.size() == 2, 240.0)
	if pid.size() < 2:
		return
	await _warte(6.0)
	var ada := _nr("Ada")
	var ben := _nr("Ben")
	var vorn: Vector3 = th.node.global_transform * Vector3(0, 0.3, -0.6)
	await _tu([ada, ben], weg, "req_platz", [], vorn)
	_pruef(ada in th.st.p and ben in th.st.p, "beide bekommen einen Platz an der Lampe: %s" % [th.st.p])
	await _tu([1], weg, "req_platz", [], vorn)
	_pruef(not 1 in th.st.p, "für den Dritten ist kein Platz")
	for g in [ada, ben]:
		_pruef(await _sieht(g, "fk.schattentheater.spiele") == true, "%s hat die Hände im Licht" % main._pname(g))
	await _sieht(ada, "fk.schattentheater.figur_waehlen(3)")
	await _sieht(ada, "fk.schattentheater.set(\"ziel\", Vector2(-80, 20))")
	await _warte(1.5)
	var z = await _sieht(ben, "[fk.schattentheater.hand[fk.schattentheater.platz(%d)].f, fk.schattentheater.hand[fk.schattentheater.platz(%d)].zx]" % [ada, ada])
	_pruef(z is Array and int(z[0]) == 3 and float(z[1]) < -70.0, "Ben sieht Adas Krokodil links auf der Wand: %s" % [z])
	await _tu([ada], weg, "req_stueck")
	_pruef(th.st.m == "stueck" and await _sieht(ben, "fk.schattentheater.st.m") == "stueck", "Ada startet ein Stück, Ben ist dabei")
	for s in 4:
		var sz: Array = th.STUECKE[int(th.st.s)][2][s]
		var eins: int = int(th.st.p[0])
		var zwei: int = int(th.st.p[1])
		for k in int(sz[4]):
			los.rpc_id(eins, weg, "tat", [th.REIHE.find(sz[2])], Vector3.INF)
		await _warte(1.0)
		_pruef(int(th.st.z) == s and th.st.m == "stueck", "Bild %d wartet auf die zweite Rolle" % (s + 1))
		if s == 3:   # der Zweite geht mittendrin, der Erste muss das Stück allein zu Ende bringen
			await _tu([zwei], weg, "req_weg")
			for k in int(sz[4]):
				los.rpc_id(eins, weg, "tat", [th.REIHE.find(sz[2])], Vector3.INF)
		else:
			for k in int(sz[4]):
				los.rpc_id(zwei, weg, "tat", [th.REIHE.find(sz[3])], Vector3.INF)
		await _warte(3.0)
	_pruef(th.st.m == "ende", "das Stück ist zu Ende, auch wenn einer vorher geht: %s" % [th.st])
	OS.kill(pid[ada])
	OS.kill(pid[ben])
	await _bis("nach einem Absturz ist die Lampe wieder frei", func(): return not th.jemand() and th.st.m == "frei", 30.0)
