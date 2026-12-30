extends "res://tier_zweit.gd"
## Prüfung zu zweit, Runde 217: --host --port=7000 --freundezwei startet selbst ein zweites Spiel mit eigenem Datenordner.
## Der Gast wählt einen verrückten Tag, legt sich schlafen, saust durch den Tunnel zum Host, schläft im Stehen ein, klopft beim Macher und feiert alle drei Feste.


func _ready() -> void:
	name = "FreundeZweit"
	_lauf.call_deferred()


func _pruef(gut: bool, was: String) -> void:
	print("FREUNDEZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _process(_d: float) -> void:
	pass


func _stand() -> Dictionary:
	return {"tag": fk.sondertag.an, "liege": str(fk.schlafplatz.liege), "uhr": main.day_time, "tage": main.draussen.klima.tage(), "stufe": str(fk.faulpelz.stufe), "fest": str(main.prog.get("fest217")), "sonder": str(main.prog.get("sondertag")), "geld": snappedf(main.money, 1.0)}


func _frisch() -> void:
	host_stand = {}
	frage.rpc_id(1)
	await _bis(func(): return not host_stand.is_empty(), 5.0)


@rpc("any_peer", "reliable")
func bitte(was: String) -> void:
	match was:
		"lage":
			var g: Node3D = main._player(multiplayer.get_remote_sender_id())
			print("FREUNDEZWEI Lage beim Host: ph '%s', Fest %s, Gast an %s" % [fk.wochenende.ph, fk.wochenende.st(), fk.wochenende.node.to_local(g.global_position)])
		"nacht":
			main.day_time = 0.9
			main.sync_time.rpc(main.day_time, main.zeit())
		"schlafen":
			_hin(fk.schlafplatz, Vector3(0, 0, -3.2))
			await _warte(0.6)
			fk.schlafplatz.req_liegen.rpc_id(1, true)
		"affe":
			main.grossmomente.daten()["bett"] = 1
			main.world_event = ""
		"mensch":
			main.grossmomente.ding.will("form", 0)
		"weit":
			main.local_player.global_position = main._at_q(main.trail_angle(1, 90.0), 90.0) + Vector3(0, 0.4, 0)
		"kapi", "tafel", "huhn":
			main.prog["fest217"] = {"tag": main.echter_tag(), "bis": 0, "art": was, "wer": {}}
			main.sync_prog.rpc(main.prog)
			_hin(fk.wochenende, Vector3(2.0, 0, 3.0))


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	main.cfg.tut = main.tutor.FERTIG
	main.cfg.tage = true
	await _warte(4.0)
	fk = main.funktionen
	if not multiplayer.is_server():
		await _gast()
		gast_fertig.rpc_id(1, fehler)
		await _warte(1.0)
		get_tree().quit()
		return
	main.unlocked_zone = 6
	main.prog.get_or_add("klima", {})["tage"] = 9
	fk.wochenende.set_process(true)
	fk.wochenende.probe_tag = 6
	main.sync_prog.rpc(main.prog)
	var alt := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", ProjectSettings.globalize_path("user://") + "gast")
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=" + str(main.PORT), "--freundezwei"])
	OS.set_environment("XDG_DATA_HOME", alt)
	_pruef(await _bis(func(): return has_meta("fertig"), 420.0), "Gast ist fertig geworden")
	print("FREUNDEZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	await _warte(1.0)
	get_tree().quit()


func _gast() -> void:
	for nm in ["tagwahl", "schlafplatz", "macher", "wochenende"]:
		var m: Node = fk.get(nm)
		_pruef(await _bis(func(): return m.node != null and m.node.visible, 60.0), "%s steht beim Gast" % nm)
	var me: int = main._my_id()
	# 1. Kalender
	var tw: Node = fk.tagwahl
	_hin(tw, Vector3(0, 0, -2.4))
	await _warte(1.2)
	tw.req_tag.rpc_id(1, "heute", "kopf")
	_pruef(await _bis(func(): return fk.sondertag.an == "kopf", 5.0), "Riesenkopf-Tag gewählt")
	await _warte(1.2)   # jeder schaut nur einmal in der Sekunde nach
	await _frisch()
	_pruef(host_stand.tag == "kopf", "gilt auch beim Host")
	await _warte(1.3)
	tw.req_tag.rpc_id(1, "morgen", "musical")
	await _warte(1.5)
	tw.req_tag.rpc_id(1, "heute", "")
	_pruef(await _bis(func(): return fk.sondertag.an == "", 5.0), "wieder abgeschaltet")
	# 2. Schlafen
	var sp: Node = fk.schlafplatz
	bitte.rpc_id(1, "nacht")
	_hin(sp, Vector3(0, 0, -3.2))
	await _warte(1.2)
	sp.req_liegen.rpc_id(1, true)
	_pruef(await _bis(func(): return sp.liege.has(me), 4.0), "Gast liegt")
	await _warte(4.0)
	await _frisch()
	_pruef(host_stand.uhr > 0.85 and sp.wache() == [1], "solange der Host wach ist, bleibt es Nacht (%.3f)" % host_stand.uhr)
	var t0: int = host_stand.tage
	bitte.rpc_id(1, "schlafen")
	_pruef(await _bis(func(): return sp.liege.is_empty() and main.day_time > 0.25 and main.day_time < 0.3, 14.0), "alle schlafen, es wird hell (%.3f)" % main.day_time)
	await _warte(2.0)
	await _frisch()
	_pruef(absf(host_stand.uhr - main.day_time) < 0.01 and host_stand.tage == t0 + 1 and main.draussen.klima.tage() == t0 + 1, "gleiche Uhr und genau ein Tag mehr")
	_pruef(await _bis(func(): return fk.sondertag.an == "musical", 5.0), "der bestellte Musical-Tag ist da")
	# Update 220: Affentag
	bitte.rpc_id(1, "affe")
	bitte.rpc_id(1, "nacht")
	_hin(sp, Vector3(0, 0, -3.2))
	await _warte(1.2)
	sp.req_liegen.rpc_id(1, true)
	await _warte(1.0)
	bitte.rpc_id(1, "schlafen")
	var gm: Node = main.grossmomente
	_pruef(await _bis(func(): return gm.form(me) == "affe" and gm.form(1) == "affe" and main.local_player.has_meta("grossmoment_affe"), 16.0), "beide wachen als Affen auf")
	await _warte(1.0)
	gm.ding.will("form", 0)
	_pruef(await _bis(func(): return gm.form(me) == "" and not main.local_player.has_meta("grossmoment_affe"), 5.0) and gm.form(1) == "affe", "Gast ist wieder Mensch, der Host noch Affe")
	bitte.rpc_id(1, "mensch")
	_pruef(await _bis(func(): return not gm.laeuft(), 6.0), "alle wieder Menschen: der Affentag ist vorbei")
	# 3. zum Freund
	bitte.rpc_id(1, "weit")
	await _warte(2.0)
	var weit: float = main.local_player.global_position.distance_to(main._player(1).global_position)
	_pruef(fk.zumfreund.hin(1), "Berta gräbt los (%d m)" % int(weit))
	_pruef(await _bis(func(): return fk.zumfreund.ziel_peer == 0, 12.0) and main.local_player.global_position.distance_to(main._player(1).global_position) < 4.0, "neben dem Host gelandet")
	_pruef(not fk.zumfreund.hin(1), "zu nah: kein Tunnel")
	# 4. herumstehen
	var fa: Node = fk.faulpelz
	fa.req_stufe.rpc_id(1, 1)
	await _warte(0.6)
	_pruef(not fa.stufe.has(me), "gerade erst gelandet: der Host sagt nein")
	_pruef(await _bis(func(): 
		fk.statue.letzt_ms = Time.get_ticks_msec()   # ohne Tasten stünde er hier längst als Statue
		return int(fa.stufe.get(me, 0)) == 2, 70.0), "schläft ein und bekommt ein Nest")
	for i in 4:   # der Host steht auch herum und kann gerade eine Stufe weiter sein
		await _frisch()
		if host_stand.stufe == str(fa.stufe):
			break
		await _warte(0.7)
	_pruef(host_stand.stufe == str(fa.stufe), "beim Host genauso %s" % host_stand.stufe)
	main.local_player.global_position += Vector3(2.5, 0.2, 0)
	_pruef(await _bis(func(): return not fa.stufe.has(me), 6.0), "beim Bewegen vorbei")
	# 5. Macher
	var ma: Node = fk.macher
	_hin(ma, Vector3(0, 0, 2.0))
	await _warte(1.2)
	ma.req_klopf.rpc_id(1)
	_pruef(await _bis(func(): return ma.auf, 4.0), "der Macher macht auf")
	# 6. Feste
	var w: Node = fk.wochenende
	for art in w.ARTEN:
		_hin(w, Vector3(-1.0, 0, 2.6))
		bitte.rpc_id(1, art)
		await _bis(func(): return str(w.st().get("art", "")) == art and w.ph == "", 14.0)
		await _warte(1.2)
		bitte.rpc_id(1, "lage")
		w.req_fest.rpc_id(1, "start", 0)
		_pruef(await _bis(func(): return w.ph == "los" and w.art == art, 5.0), "%s: Start, Ziel %d" % [art, w.ziel])
		var n := 0
		while w.ph == "los" and n < 200:
			n += 1
			await _zug(w, art, n)
		_pruef(w.ph == "ende" and w.punkte >= w.ziel, "%s geschafft, %d von %d in %d s" % [art, w.punkte, w.ziel, int(w.DAUER[art] - w.rest)])
		await _warte(0.6)
		_pruef((w.st().get("wer", {}) as Dictionary).size() == 2, "%s: Lohn für beide %s" % [art, w.st().get("wer")])
	await _frisch()
	_pruef(host_stand.fest == str(main.prog.get("fest217")) and absf(host_stand.geld - main.money) < 2.0, "gleicher Stand am Ende (Geld %.1f und %.1f) %s | %s" % [host_stand.geld, main.money, host_stand.fest, main.prog.get("fest217")])


func _zug(w: Node, art: String, n: int) -> void:
	match art:
		"kapi":
			var l := range(w.ziel).filter(func(k): return w.zustand[k] > 0)
			if l.is_empty():
				await _warte(0.2)
				return
			_hin(w, w._fleck_ort(l[0]) * Vector3(1.25, 0, 1.25))
			await _warte(0.32)
			w.req_fest.rpc_id(1, "wisch", l[0])
		"tafel":
			var i := n % 6
			_hin(w, Vector3(w.KORB_X[w.zustand[i]], 0, 0.8))
			await _warte(0.4)
			w.req_fest.rpc_id(1, "korb", w.zustand[i])
			await _warte(0.4)
			_hin(w, Vector3(w._sitz(i), 0, -0.6))
			await _warte(0.4)
			w.req_fest.rpc_id(1, "gib", i)
			await _warte(0.3)
		"huhn":
			var i: int = w.zustand.find(0)
			if i < 0:
				await _warte(0.2)
				return
			_hin(w, w.huhn_ort(i, w.uhr - w.start_uhr + 0.3))
			await _warte(0.4)
			w.req_fest.rpc_id(1, "fang", i)
			await _warte(0.4)
			_hin(w, Vector3(-3.0, 0, 0.6))
			await _warte(0.4)
			w.req_fest.rpc_id(1, "haus", 0)
			await _warte(0.3)
