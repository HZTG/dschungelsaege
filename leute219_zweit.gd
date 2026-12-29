extends "res://leute_zweit.gd"
## Prüfung zu zweit (Runde 219): --host --port=7000 --leute219zwei startet selbst ein zweites Spiel. Der Gast richtet, stempelt, sitzt in der Jury,
## lässt sich wegzaubern, klettert auf die unsichtbare Leiter und antwortet den Leuten; der Host merkt sich alles (LEUTEZWEI ...).

var q: Node


func _ready() -> void:
	name = "Leute219Zweit"
	_lauf.call_deferred()


func _host() -> void:
	q = fk.quatschplatz
	main.unlocked_zone = 6
	main.day_time = 0.4
	main.money = 1.0e6
	await _bis("Quatschplatz steht", func(): return q.node != null, 60.0)
	main.prog["quatsch"] = {"tag": q.tag(), "akt": "gericht"}
	main.prog["antwort"] = {}
	main.local_player.global_position = q.welt(Vector3(0, 0.2, -2.6))
	var tor: String = Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("--port="))[0]
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", tor, "--leute219zwei"])
	var t := 0.0
	while not has_meta("da") and t < 240.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		main.day_time = 0.4
	_pruef(has_meta("da"), "Gast ist da")
	if not has_meta("da"):
		return
	var nm: String = main._pname(multiplayer.get_peers()[0])
	var vorn: Vector3 = q.welt(Vector3(0.6, 0.2, -2.6))
	_schicken("gericht", vorn)
	await _bis("Affe muss fegen, beim Host gespeichert", func(): return q.strafe() == "fegen", 60.0)
	_pruef(fk.antwort.gemerkt(nm).get("q_bananen", [])== [0, q.tag(), 0], "Host merkt sich das Urteil vom Gast %s" % [fk.antwort.gemerkt(nm)])
	for a in ["talentshow", "zauberer", "verkaeufer"]:
		await _bis("Nummer davor ist zu Ende", func(): return q.lauf.is_empty(), 30.0)
		_schicken(a, vorn)
		await _bis("Gast hat umgestellt: %s" % a, func(): return q.heute() == a, 30.0)
		await _bis("Antwort vom Gast ist da: %s" % a, func(): return q.lauf.get("ph", "") == "folge", 90.0)
	await _bis("Nummer davor ist zu Ende", func(): return q.lauf.is_empty(), 30.0)
	# Der Host antwortet, der Gast sieht zu
	_schicken("zusehen", vorn)
	q.req_akt("beschwerde")
	q.req_los()
	await _bis("Beschwerde fragt", func(): return q.lauf.get("ph", "") == "frage", 30.0)
	q.req_wahl(0)
	_pruef(q.lauf.get("ph", "") == "folge" and q.st().aus == ["mond"], "Aushang am Brett %s" % [q.st().get("aus", [])])
	main.prog.antwort[nm]["q_bananen"][1] = q.tag() - 1
	main.sync_prog.rpc(main.prog)
	_schicken("rueck", vorn)
	await _bis("Die Leute sind darauf zurückgekommen", func(): return int(fk.antwort.gemerkt(nm)["q_bananen"][2]) == 1, 30.0)
	var geld: float = main.money
	_schicken("glocke", q.welt(q.GLOCKE + Vector3(-0.6, 0.2, 0)))
	await _bis("Gast läutet die Glocke, es gibt Geld", func(): return main.money > geld, 30.0)
	_schicken("ende", vorn)
	await _bis("Gast ist fertig", func(): return has_meta("fertig"), 30.0)


func _spielen(i: int) -> void:
	q.req_los.rpc_id(1)
	await _bis("Gast hört die Frage", func(): return q.lauf.get("ph", "") == "frage", 40.0)
	await _warte(0.6)
	q.req_wahl.rpc_id(1, i)
	await _bis("Gast sieht, was passiert", func(): return q.lauf.get("ph", "") == "folge")


func _gast() -> void:
	q = fk.quatschplatz
	await _bis("Quatschplatz steht auch beim Gast", func(): return q.node != null, 60.0)
	await _bis("Gast sieht, was der Host eingestellt hat", func(): return q.akt == "gericht")
	gast_da.rpc_id(1)
	await _auf_schritt("gericht")
	await _spielen(0)
	await _bis("Gast sieht die Strafe", func(): return q.strafe() == "fegen")
	for a in ["talentshow", "zauberer", "verkaeufer"]:
		await _auf_schritt(a)
		q.req_akt.rpc_id(1, a)
		await _bis("Gast sieht %s" % a, func(): return q.akt == a, 30.0)
		await _spielen(0)
		if a == "zauberer":
			_pruef(not q.weg.is_empty() and not q.da(main._my_id(), 8.0), "Gast ist weggezaubert")
			q.weg.t = q.SUCHT_S - 0.5
			await _bis("und kommt zurück", func(): return q.weg.is_empty() and q.da(main._my_id(), 8.0))
	await _bis("die unsichtbare Leiter steht beim Gast", func(): return q.leiter_da(q.welt(q.LEITER + Vector3(0, 1, 0))))
	await _auf_schritt("zusehen")
	await _bis("Gast sieht die Beschwerde vom Host", func(): return q.lauf.get("ph", "") == "folge" and q.akt == "beschwerde", 40.0)
	await _bis("Gast sieht den Aushang", func(): return q.st().get("aus", []) == ["mond"])
	await _auf_schritt("rueck")
	await _bis("Gast weiß noch, was er gesagt hat", func(): return fk.antwort.rueck_fuer("") == "q_bananen")
	fk.antwort.req_merken.rpc_id(1, "q_bananen", 0, true)
	await _bis("nur einmal", func(): return fk.antwort.rueck_fuer("") == "")
	await _auf_schritt("glocke")
	q.req_glocke.rpc_id(1)
	await _auf_schritt("ende")
