extends "res://spaet_zweit.gd"
## Prüfung zu zweit (Runde 215): --host --port=7000 --leutezwei startet selbst ein zweites Spiel. Der Gast bäckt Pizza, isst Eis, baut eine Maschine,
## klatscht, findet Karl und spielt mit Pumpel das erste Kapitel (LEUTEZWEI ...).

const LP := preload("res://lagerplan.gd")


func _ready() -> void:
	name = "LeuteZweit"
	_lauf.call_deferred()


func _pruef(gut: bool, was: String) -> void:
	print("LEUTEZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(0.5)
	await _warte(5.0)
	fk = main.funktionen
	main.baustellen.alle = true
	fk.orte_alle = true
	if multiplayer.is_server():
		await _host()
		print("LEUTEZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	else:
		multiplayer.server_disconnected.connect(get_tree().quit)
		await _gast()
		gast_fertig.rpc_id(1, fehler)
	await _warte(1.0)
	get_tree().quit()


func _host() -> void:
	main.unlocked_zone = 6
	main.day_time = 0.4
	main.money = 1.0e9
	await _bis("Eisdiele, Bühne und Pizza-Tisch stehen", func(): return fk.eisdiele.node != null and fk.erfinder215.node != null and fk.pizza.node != null, 60.0)
	main.local_player.global_position = fk.pizza.welt(fk.pizza.MITTE + Vector3(0, 0, -1.3))
	fk.pizza.req_backen(["kaese", "ananas"])
	_pruef(fk.pizza.lage.s == "ofen", "Host bäckt eine Pizza")
	var tor: String = Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("--port="))[0]
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", tor, "--leutezwei"])
	var t := 0.0
	while not has_meta("da") and t < 240.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		main.day_time = 0.4
	_pruef(has_meta("da"), "Gast ist da")
	if not has_meta("da"):
		return
	var g: int = multiplayer.get_peers()[0]
	var nm: String = main._pname(g)
	fk.pizza._leer(false)
	_schicken("pizza", fk.pizza.welt(fk.pizza.MITTE + Vector3(0, 0, -1.3)))
	await _bis("Pizza vom Gast ist im Ofen", func(): return fk.pizza.lage.s != "frei" and fk.pizza.lage.koch == nm)
	_schicken("eis", fk.eisdiele.node.to_global(Vector3(0, 0.2, -2.0)))
	await _bis("Gast hat ein Eis und seine Wirkung", func(): return fk.eisdiele.eis.has(g) and main._srv_buff(g, "hopser"))
	_schicken("bau", fk.erfinder215.welt(fk.erfinder215.MASCHINE + Vector3(0, 0.2, -2.0)))
	await _bis("Maschine vom Gast läuft", func(): return fk.erfinder215.lauf.get("wer", "") == nm and fk.erfinder215.patent().size() == 1)
	var o: Vector3 = LP.MITTE + Vector3(-2.0, 0.2, 24.0)
	main.prog["chamaeleon"] = {"tag": fk.chamaeleon.tag(), "x": o.x + 1.0, "z": o.z, "r": 0.0, "art": "stein", "wer": [], "n": {}}
	main.sync_prog.rpc(main.prog)
	_schicken("karl", o)
	await _bis("Gast hat Karl gefunden", func(): return int(main.prog.chamaeleon.n.get(nm, 0)) == 1)
	var r: Node = fk.rudi
	main.prog["rudi"] = {}
	r._kapitel(1)
	main.sync_prog.rpc(main.prog)
	await _warte(0.5)
	_schicken("pumpel", LP.MITTE + r.ORT1 + Vector3(0, 0.2, 1.5))
	await _bis("Gast hat Kapitel 1 geschafft", func(): return r.k() == 1 and not r.aktiv(), 60.0)
	main.prog.rudi["tag"] = r.tag() - 1
	r._weiter()
	_pruef(r.k() == 2 and r.aktiv(), "am nächsten Tag kommt Kapitel 2")
	r._kapitel(10)
	main.sync_prog.rpc(main.prog)
	await _warte(0.5)
	_schicken("gericht", LP.MITTE + r.GERICHT + Vector3(0, 0.2, 1.5))
	await _bis("Gast hat Pumpel verteidigt", func(): return r.k() == 10 and not r.aktiv(), 60.0)
	_schicken("ende", LP.MITTE + r.GERICHT + Vector3(0, 0.2, 1.5))
	await _bis("Gast ist fertig", func(): return has_meta("fertig"), 30.0)


func _schicken(s: String, o: Vector3) -> void:
	weiter.rpc(s, o)


@rpc("any_peer", "reliable")
func gast_da() -> void:
	set_meta("da", true)


func _auf_schritt(s: String) -> void:
	await _bis("Schritt %s" % s, func(): return schritt == s, 60.0)
	await _warte(1.5)   # bis der Host weiß, wo ich stehe


func _gast() -> void:
	await _bis("alles steht auch beim Gast", func(): return fk.eisdiele.node != null and fk.erfinder215.node != null and fk.pizza.node != null, 60.0)
	await _bis("Gast sieht die Pizza, die schon da war", func(): return fk.pizza.lage.s != "frei")
	gast_da.rpc_id(1)
	await _auf_schritt("pizza")
	fk.pizza.req_backen.rpc_id(1, ["kaese", "tomate"])
	await _bis("Gast sieht seine Pizza im Ofen", func(): return fk.pizza.lage.s != "frei")
	await _auf_schritt("eis")
	fk.eisdiele.req_eis.rpc_id(1, ["harz", "moos"])
	await _bis("Gast hält sein Eis", func(): return fk.eisdiele.eis.has(main._my_id()))
	await _auf_schritt("bau")
	fk.erfinder215.req_bau.rpc_id(1, "schaeler", "dampf")
	await _bis("Gast sieht seine Maschine laufen", func(): return not fk.erfinder215.lauf.is_empty())
	await _auf_schritt("karl")
	fk.chamaeleon.req_finden.rpc_id(1)
	await _auf_schritt("pumpel")
	var r: Node = fk.rudi
	for i in 12:
		if r.k() == 1 and not r.aktiv():
			break
		var z: Array = r.ziele()
		if not z.is_empty():
			main.local_player.global_position = main._flat(z[0][2]) + Vector3(0, 0.2, 0)
			await _warte(1.2)
			r.req_tat.rpc_id(1, z[0][0], z[0][1])
		await _warte(0.8)
	await _auf_schritt("gericht")
	_pruef(r.k() == 10, "Gast sieht das Gericht")
	for i in 3:
		r.req_antwort.rpc_id(1, i, 1)
		await _warte(0.8)
	await _auf_schritt("ende")
	_pruef(not r.aktiv() and r.k() == 10 and int(main.prog.chamaeleon.n.get(fk.ich(), 0)) == 1, "Gast hat den gleichen Spielstand")
