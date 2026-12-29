extends "res://tier_zweit.gd"
## Prüfung zu zweit, Runde 219 Bad Schnarch: --host --port=7000 --tiere219zwei startet selbst ein zweites Spiel mit eigenem Datenordner.
## Beide turnen, hauen sich Kissen, belegen Liegen, springen vom Turm und hören der Eule zu. Der Gast badet beim Nilpferd und wählt ein Faultier.

var gast := {}                 # Host: letzter Stand vom Gast
var melde_t := 0.0
var hau_t := 0.0


func _ready() -> void:
	name = "KurZweit"
	_lauf.call_deferred()


func _pruef(gut: bool, was: String) -> void:
	print("KURZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


@rpc("any_peer", "reliable")
func gast_stand(s: Dictionary) -> void:
	gast = s


func _kur() -> int:
	return hash(str(main.prog.get("kur", {})))


func _d() -> String:
	return str([fk.turnstunde.d, fk.kissenkampf.d, fk.handtuch.d, fk.platscher.d, fk.besserwisser.d])


## Beide drücken von allein mit
func _process(delta: float) -> void:
	if fk == null or main.local_player == null:
		return
	var lp = main.local_player
	var tu: Node = fk.turnstunde
	tu.auto = multiplayer.is_server()   # der Gast fällt um und fängt von vorn an
	tu.turnen(delta)
	hau_t -= delta
	var ka: Node = fk.kissenkampf
	if ka.bin_dabei() and ka.phase == "kampf" and hau_t <= 0.0:
		hau_t = 0.6
		var b: Vector2 = ka.platz_von(-1)
		var ich := Vector2(clampf(b.x + 1.0, -4.0, 4.0), clampf(b.y + 0.4, -3.0, 1.0))
		lp.global_position = ka.welt(Vector3(ich.x, ka.HOCH + 0.1, ich.y))
		ka.req_hau.rpc_id(1, main._yaw_to(lp.global_position, ka.welt(Vector3(b.x, ka.HOCH, b.y))))
	var ha: Node = fk.handtuch
	if ha.bin_dabei() and ha.phase == "krieg" and hau_t <= 0.0:
		hau_t = 0.8
		var k: int = randi() % 14
		if ha.liegen[k] != ha.spieler.find(main._my_id()):
			lp.global_position = ha.welt(ha.liege(k)[0] + Vector3(0, 0.6, 0))
			_tuch.call_deferred(ha, k)
	var pl: Node = fk.platscher
	if pl.phase == "sprung" and pl.dran() == main._my_id():
		var ab := float(pl.d[2])
		if ab < 0.0 and pl.uhr > 1.2 and pl.hoch(pl.uhr) > 0.95 or ab >= 0.0 and pl.uhr - ab > pl.flugzeit(ab) - 0.3:
			pl.drueck()
	var eu: Node = fk.besserwisser
	if eu.bin_dabei() and eu.phase == "rede" and eu.uhr > 4.5 and eu.uhr < 6.5 and hau_t <= 0.0:
		hau_t = 1.0
		if eu.satz(int(eu.d[0]), int(eu.d[1]))[1]:
			eu.req_nick.rpc_id(1)
	melde_t -= delta
	if not multiplayer.is_server() and melde_t <= 0.0:
		melde_t = 0.25
		gast_stand.rpc_id(1, {"tal": fk.kurbad.tal != null, "kur": _kur(), "d": _d(), "federn": ka.federn.size(), "liegen": str(ha.liegen), "bots": ka.bots.size()})


func _tuch(ha: Node, k: int) -> void:
	await _warte(0.25)   # erst muss der Host den neuen Ort kennen
	ha.req_tuch.rpc_id(1, k)


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(5.0)
	fk = main.funktionen
	if not multiplayer.is_server():
		await _gast()
		return
	main.unlocked_zone = 5
	main.sync_prog.rpc(main.prog)
	_pruef(await _bis(func(): return fk.kurbad.node.visible, 60.0), "der Koffer steht im Wald")
	_ins_tal(1)
	var alt := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", ProjectSettings.globalize_path("user://") + "gast")
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=" + str(main.PORT), "--tiere219zwei"])
	OS.set_environment("XDG_DATA_HOME", alt)
	_pruef(await _bis(func(): return gast.get("tal", false), 240.0), "Gast ist im Tal")
	await _warte(2.0)
	for m in [[fk.turnstunde, "Turnstunde", 95.0], [fk.kissenkampf, "Kissenschlacht", 80.0], [fk.handtuch, "Handtuch-Krieg", 80.0], [fk.platscher, "Sprungturm", 90.0], [fk.besserwisser, "Vortrag", 100.0]]:
		main.local_player.global_position = m[0].welt(Vector3(-1.5, 0.3, -5.5) if m[0] != fk.platscher else Vector3(-2, 0.3, 2))
		await _warte(0.4)
		m[0].req_dazu()
		_pruef(await _bis(func(): return not m[0].phase in ["", "warte"] and m[0].spieler.size() == 2, 25.0), "%s zu zweit" % m[1])
		_pruef(await _bis(func(): return m[0].phase == "ende", m[2]), "%s ist zu Ende: %s" % [m[1], m[0].d])
		if m[0] == fk.kissenkampf:
			_pruef(int(m[0].hiebe.get(1, 0)) > 5 and int(m[0].hiebe.get(m[0].spieler[1], 0)) > 5, "beide treffen: %s" % [m[0].hiebe])
			_pruef(gast.get("federn", 0) > 1 and gast.get("bots") == m[0].bots.size(), "der Gast sieht dieselben Kämpfer")
		if m[0] == fk.handtuch:
			_pruef(gast.get("liegen") == str(m[0].liegen) or await _bis(func(): return gast.get("liegen") == str(m[0].liegen), 3.0), "beide sehen dieselben Handtücher")
			_pruef(m[0].d[2].filter(func(x): return x[2] > 0 and x[1] > 0).size() == 2, "beide haben Liegen")
		if m[0] == fk.platscher:
			_pruef(m[0].d[5].filter(func(x): return x[2] > 0 and x[1] > 18).size() == 2, "beide springen gut, auch über die Leitung")
		await _gleich(m[1])
		m[0].setze("", [], [])
		await _warte(0.5)
	set_meta("bad", true)
	baden.rpc()
	_pruef(await _bis(func(): return fk.nilpferd.phase == "bad", 40.0), "der Gast darf in den Whirlpool")
	_pruef(await _bis(func(): return not fk.faulrennen.r().get("wer", {}).is_empty(), 30.0), "der Gast wählt ein Faultier: %s" % [fk.faulrennen.r()])
	await _gleich("Whirlpool und Rennen")
	_pruef(load("res://weltkopie.gd").falsch(main.prog.get("kur", {}), load("res://weltkopie.gd").FORM.kur).is_empty(), "der Spielstand passt zur Form: %s" % [main.prog.get("kur", {})])
	print("KURZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	ende.rpc()
	await _warte(1.5)
	get_tree().quit()


func _gleich(was: String) -> void:
	_pruef(await _bis(func(): return gast.get("kur") == _kur() and gast.get("d") == _d(), 5.0), "%s: beide haben denselben Stand" % was)


@rpc("authority", "reliable")
func ende() -> void:
	set_meta("ende", true)


@rpc("authority", "reliable")
func baden() -> void:
	set_meta("bad", true)


func _ins_tal(x: float) -> void:
	fk.kurbad._errichten()
	main.local_player.global_position = fk.kurbad.MITTE + Vector3(x, 0.3, 28)


func _gast() -> void:
	_ins_tal(-1)
	while not has_meta("ende") and not multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		await _warte(0.3)
		for m in [fk.turnstunde, fk.kissenkampf, fk.handtuch, fk.platscher, fk.besserwisser]:
			if m.phase == "warte" and not m.bin_dabei():
				main.local_player.global_position = m.welt(Vector3(1.5, 0.3, -5.5) if m != fk.platscher else Vector3(-3, 0.3, 2))
				await _warte(0.4)
				m.req_dazu.rpc_id(1)
		if has_meta("bad"):
			remove_meta("bad")
			var ni: Node = fk.nilpferd
			main.local_player.global_position = ni.welt(Vector3(-3.4, 0.3, 0.9))
			await _warte(0.6)
			ni.req_rein.rpc_id(1)   # ohne Badesachen: das geht nicht
			await _warte(0.6)
			_pruef(not ni.bin_dabei(), "ohne Badesachen kommt keiner hinein")
			var w: Array = ni.wunsch(main.draussen.klima.tage(), main._pname(main._my_id()))
			for i in 3:
				for k in int(w[i]):
					ni.req_zieh.rpc_id(1, i)
					await _warte(0.25)
			ni.req_rein.rpc_id(1)
			await _warte(1.0)
			main.local_player.global_position = fk.faulrennen.welt(Vector3(0, 0.3, 3))
			await _warte(0.6)
			fk.faulrennen.req_start.rpc_id(1)
			await _warte(0.5)
			fk.faulrennen.req_ruf.rpc_id(1, 0)
	get_tree().quit()
