extends "res://spaet_zweit.gd"
## Prüfung zu zweit (Runde 204): --host --port=7000 --burgzwei startet selbst ein zweites Spiel, das mitten in der Fahrt vom Helfer-Laster beitritt.
## Der Gast sieht ihn fahren, fährt hinten mit, übernimmt das Steuer und gibt den Laster wieder her. Danach schießen beide in der Holzburg (BURGZWEI ...).

const W := preload("res://fahrer_weg.gd")


func _ready() -> void:
	name = "BurgZweit"
	_lauf.call_deferred()


func _pruef(gut: bool, was: String) -> void:
	print("BURGZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(0.5)
	await _warte(4.0)
	fk = main.funktionen
	main.baustellen.alle = true  # der Holzhof steht
	if multiplayer.is_server():
		await _host()
		print("BURGZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	else:
		multiplayer.server_disconnected.connect(get_tree().quit)
		await _gast()
		gast_fertig.rpc_id(1, fehler)
	await _warte(1.0)
	get_tree().quit()


func _host() -> void:
	var L = main.laster
	var F = main.berufe.fahrer
	main.unlocked_zone = 22
	main.day_time = 0.3
	main.prog.hw = [{"n": "Kurt", "xp": 0.0, "mood": 100.0, "task": "faellen", "tr": "flink", "k": 0, "beruf": "fahrer"}]
	main.sync_prog.rpc(main.prog)
	main.local_player.global_position = Vector3(-12, 0.3, 270)
	await _bis("der Helfer fährt los", func(): return F.ph == F.HIN and L.helfer == 0 and absf(L.speed) > 1.0, 60.0)
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--burgzwei"])
	var t := 0.0
	while multiplayer.get_peers().is_empty() and t < 240.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		main.day_time = 0.3
	if multiplayer.get_peers().is_empty():
		_pruef(false, "kein Gast")
		return
	var g: int = multiplayer.get_peers()[0]
	await _bis("Gast ist auf der Ladefläche", func(): return g in L.hinten, 90.0)
	await _bis("Gast sitzt am Steuer, der Helfer daneben", func(): return L.fahrer == g and L.helfer_sitz() == L.SITZ[1], 40.0)
	var ab: float = F.d().s
	await _bis("Gast steigt aus", func(): return L.fahrer == 0 and L.platz_von(g) < 0, 40.0)
	_pruef(F.d().s == ab, "die Fahrt wartet, solange ein Spieler lenkt")
	await _bis("der Helfer fährt danach weiter", func(): return absf(F.d().s - ab) > 5.0 or F.ph != F.HIN, 60.0)
	var alt: int = F.ph
	await _bis("er kommt beim nächsten Halt an", func(): main.day_time = 0.3; return F.ph != alt, 150.0)
	for id in fk.wuensche.LISTE:
		if fk.wuensche.LISTE[id][3] == "burg" and id != "burg_drache":
			main.prog.get_or_add("wuensche", {})[id] = true
	main.sync_prog.rpc(main.prog)
	var b: Node = fk.burg
	var o: Vector3 = b.xf() * Vector3(-5.6, 3.3, 3.3)
	_hin("burg", o)
	await _bis("die Burg steht", func(): return b.node != null, 20.0)
	main.local_player.global_position = o
	fk.wuensche.kaufen("burg_drache", "Test")
	while not fk.wuensche.hat("burg_drache"):
		main.prog.wubau.uhr.clear()
		main.money = 1.0e30
		fk.wuensche.kaufen("burg_drache", "Test")
	await _bis("Fauchi sitzt auf dem Dach", func(): return b.kopf_n != null or b.gebaut & 1 == 1)
	await _bis("Gast sitzt an der Schleuder", func(): return b.gaeste.get(g, -1) == 3, 60.0)
	b.req.rpc_id(1, "rein", 0)
	await _bis("Gast läutet und trifft", func(): return b.kampf > 0.0 and b.punkte >= 5, 60.0)
	var p: int = b.punkte
	for i in 40:
		var wen: Array = b.nummern().filter(func(n): return not b.um.has(n) and not b.vor.has(n) and b.ritter(n, b.kampf) != Vector3.INF)
		var c: int = b._zielen(0, wen[0]) if not wen.is_empty() else -1
		if c >= 0:
			b.req.rpc_id(1, "schuss", c)
		await _warte(0.55)
	_pruef(b.punkte > p + 5, "beide schießen: %d Treffer" % b.punkte)
	punkte_da.rpc(b.punkte, b.kampf)
	await _bis("Gast ist fertig", func(): return has_meta("fertig"), 60.0)


@rpc("authority", "reliable")
func punkte_da(n: int, kampf: float) -> void:
	var b: Node = fk.burg
	_pruef(absi(b.punkte - n) <= 1 and absf(b.kampf - kampf) < 0.6, "gleiche Treffer und gleiche Uhr: %d %d, %.1f %.1f" % [b.punkte, n, b.kampf, kampf])
	set_meta("ende", true)


func _gast() -> void:
	var L = main.laster
	var F = main.berufe.fahrer
	await _bis("Gast sieht den Helfer am Steuer", func(): return L.helfer == 0 and F.ph > 0, 30.0)
	_pruef(L.node.position.distance_to(F.stand.position) > 3.0, "der Laster steht nicht mehr am Parkplatz: %s" % L.node.position)
	var a: Vector3 = L.node.position
	var weiteste := 0.0
	var dt := 0.0
	for i in 60:
		var v: Vector3 = L.node.position
		var davor := dt
		await get_tree().process_frame
		dt = get_process_delta_time()
		var weg: float = v.distance_to(L.node.position)
		if weg > 0.3:   # darunter sieht es keiner, und ein kurzes Bild nach einem langen täuscht ein hohes Tempo vor
			weiteste = maxf(weiteste, weg / maxf(0.001, maxf(dt, davor)))
	_pruef(weiteste < 16.0, "er fährt ohne Sprünge, höchstens %.1f m/s, %.1f m" % [weiteste, a.distance_to(L.node.position)])
	for i in 60:
		main.local_player.global_position = L.node.global_transform * (L.HINTEN + Vector3(0, 0.3, 0))
		if L.platz_von(main._my_id()) >= 2:
			break
		if i % 5 == 4:
			L.req_hinten.rpc_id(1)
		await _warte(0.1)
	_pruef(L.platz_von(main._my_id()) >= 2, "ich fahre hinten mit")
	await _warte(3.0)
	_pruef(main.local_player.global_position.distance_to(L.node.global_transform * L.sitz(2)) < 0.6, "ich sitze auf dem Holz")
	L.req_aussteigen.rpc_id(1)
	await _warte(1.0)
	for i in 60:
		main.local_player.global_position = L.node.global_transform * (L.TUER[0] + Vector3(0, 0.3, 0))
		if L.fahrer == main._my_id():
			break
		if i % 5 == 4:
			L.req_einsteigen.rpc_id(1)
		await _warte(0.1)
	_pruef(L.fahrer == main._my_id(), "ich habe das Steuer, der Helfer macht Platz")
	await _warte(3.0)
	L.req_aussteigen.rpc_id(1)
	await _warte(1.0)
	main.local_player.global_position = Vector3(-10, 0.3, 270)
	await _bis("weiter zur Burg", func(): return schritt == "burg", 260.0)
	var b: Node = fk.burg
	await _bis("Gast sieht die Burg", func(): return b.node != null, 20.0)
	await _bis("Gast sieht den Drachen", func(): return fk.wuensche.hat("burg_drache") and b.gebaut & 1 == 1, 30.0)
	main.local_player.global_position = b.welt(b.ausstieg(3))
	await _warte(1.5)
	b.req.rpc_id(1, "laeuten", 0)
	b.req.rpc_id(1, "rein", 3)
	await _bis("Gast hört die Glocke", func(): return b.kampf >= 0.0)
	while not has_meta("ende") and b.kampf < 70.0 and b.kampf >= 0.0:
		var wen: Array = b.nummern().filter(func(n): return not b.um.has(n) and b.ritter(n, b.kampf) != Vector3.INF)
		var c: int = b._zielen(3, wen[-1]) if not wen.is_empty() else -1
		if c >= 0:
			b.req.rpc_id(1, "schuss", c)
		await _warte(0.6)
	_pruef(has_meta("ende"), "Schlacht zu zweit")
