extends "res://tier_zweit.gd"
## Prüfung zu zweit, Runde 217 Wintertal: --host --port=7000 --winterzwei startet selbst ein zweites Spiel mit eigenem Datenordner.
## Beide fahren Bob und Schlitten und spielen Eishockey, der Gast angelt, baut am Iglu und lässt sich vom Schneemann beschimpfen. Danach haben beide denselben Stand.

var gast := {}                 # Host: letzter Stand vom Gast
var melde_t := 0.0
var abstand: Array = []        # Meter zwischen dem Bob beim Host und beim Gast


func _ready() -> void:
	name = "WinterZweit"
	_lauf.call_deferred()


func _pruef(gut: bool, was: String) -> void:
	print("WINTERZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


@rpc("any_peer", "reliable")
func gast_stand(s: Dictionary) -> void:
	gast = s


@rpc("any_peer", "unreliable")
func echt(s: float) -> void:
	if fk and fk.bobfahrt.phase == "fahrt" and fk.bobfahrt.s > 40.0:
		abstand.append(absf(fk.bobfahrt.s - s))


## Beide drücken von allein mit
func _process(delta: float) -> void:
	if fk == null or main.local_player == null:
		return
	var bo: Node = fk.bobfahrt
	if bo.bin_dabei():
		if bo.phase == "schieb" and randf() < 0.2:
			bo.req_schieb.rpc_id(1)
		elif bo.phase == "fahrt":
			bo.req_lenk.rpc_id(1, bo.guter_lenker())
			if not multiplayer.is_server():
				bo.vorher_sagen(delta)   # ohne Bild läuft bild() nicht
				echt.rpc_id(1, bo.s)
	var ds: Node = fk.dackelschlitten
	if ds.bin_dabei() and ds.phase == "fahrt" and absf(ds.pendel(ds.uhr)) < 0.1:
		ds.req_wurst.rpc_id(1)
	var ho: Node = fk.eishockey
	if ho.bin_dabei() and ho.phase == "lauf":   # hinter den Puck laufen und schießen
		var ziel: Vector2 = ho.puck + Vector2(-0.9, 0.0)
		var l: Vector3 = ho.node_ort(main.local_player.global_position)
		var neu: Vector2 = Vector2(l.x, l.z).move_toward(ziel, delta * 6.0)
		main.local_player.global_position = ho.welt() + Vector3(neu.x, 0.1, neu.y)
		if neu.distance_to(ziel) < 0.6:
			ho.req_schuss.rpc_id(1, -PI * 0.5)
	melde_t -= delta
	if not multiplayer.is_server() and melde_t <= 0.0:
		melde_t = 0.25
		gast_stand.rpc_id(1, {"tal": fk.wintertal.tal != null, "winter": hash(str(main.prog.get("winter", {}))), "d": str([bo.d, ds.d, ho.d])})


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
	_pruef(await _bis(func(): return fk.wintertal.node.visible, 60.0), "der Kühlschrank steht im Wald")
	_ins_tal(1)
	var alt := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", ProjectSettings.globalize_path("user://") + "gast")
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=" + str(main.PORT), "--winterzwei"])
	OS.set_environment("XDG_DATA_HOME", alt)
	_pruef(await _bis(func(): return gast.get("tal", false), 240.0), "Gast ist im Tal")
	await _warte(2.0)
	for m in [[fk.bobfahrt, "Bob", 100.0], [fk.dackelschlitten, "Schlitten", 90.0], [fk.eishockey, "Eishockey", 260.0]]:
		main.local_player.global_position = m[0].welt(Vector3(-1.5, 0.3, 1.5))
		await _warte(0.4)
		m[0].req_dazu()
		_pruef(await _bis(func(): return not m[0].phase in ["", "warte"] and m[0].spieler.size() == 2, 25.0), "%s zu zweit" % m[1])
		_pruef(await _bis(func(): return m[0].phase == "ende", m[2]), "%s ist zu Ende: %s" % [m[1], m[0].d])
		await _gleich(m[1])
		m[0].setze("", [], [])
		await _warte(0.5)
	abstand.sort()
	if abstand.size() > 50:
		print("WINTERZWEI Messung: der Bob beim Gast im Mittel %.2f m neben dem echten, 95 von 100 Mal unter %.2f m (%d Werte)" % [abstand[abstand.size() / 2], abstand[int(abstand.size() * 0.95)], abstand.size()])
	_pruef(abstand.size() > 50 and abstand[int(abstand.size() * 0.95)] < 6.0, "der Bob ist bei beiden am selben Ort")
	set_meta("bau", true)
	bauen.rpc()
	_pruef(await _bis(func(): return fk.iglu.n() >= 2, 30.0), "der Gast baut am Iglu")
	_pruef(await _bis(func(): return not fk.eisangeln.fang().is_empty(), 30.0), "der Gast angelt: %s" % [fk.eisangeln.fang()])
	_pruef(await _bis(func(): return fk.schneemann.frage_n.size() > 0, 30.0), "der Gast fragt Herrn Flocke")
	await _gleich("Iglu und Angeln")
	print("WINTERZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	ende.rpc()
	await _warte(1.5)
	get_tree().quit()


func _gleich(was: String) -> void:
	_pruef(await _bis(func(): return gast.get("winter") == hash(str(main.prog.get("winter", {}))) and gast.get("d") == str([fk.bobfahrt.d, fk.dackelschlitten.d, fk.eishockey.d]), 5.0), "%s: beide haben denselben Stand" % was)


@rpc("authority", "reliable")
func ende() -> void:
	set_meta("ende", true)


@rpc("authority", "reliable")
func bauen() -> void:
	set_meta("bau", true)


func _ins_tal(x: float) -> void:
	fk.wintertal._errichten()
	main.local_player.global_position = fk.wintertal.MITTE + Vector3(x, 0.3, 28)


func _gast() -> void:
	_ins_tal(-1)
	while not has_meta("ende") and not multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		await _warte(0.3)
		for m in [fk.bobfahrt, fk.dackelschlitten, fk.eishockey]:
			if m.phase == "warte" and not m.bin_dabei():
				main.local_player.global_position = m.welt(Vector3(1.5, 0.3, 1.5))
				await _warte(0.4)
				m.req_dazu.rpc_id(1)
		if has_meta("bau"):
			for i in 2:
				main.local_player.global_position = fk.iglu.welt(Vector3(0, 0.3, -5))
				await _warte(0.5)
				fk.iglu.req_nimm.rpc_id(1)
				await _warte(0.3)
				fk.iglu.req_setz.rpc_id(1)
				await _warte(0.3)
			main.local_player.global_position = fk.eisangeln.welt(Vector3(0, 0.3, 2))
			await _warte(0.5)
			fk.eisangeln.req_fang.rpc_id(1, 0)
			main.local_player.global_position = fk.schneemann.welt(Vector3(0, 0.3, -3))
			await _warte(0.5)
			fk.schneemann.req_frage.rpc_id(1)
			remove_meta("bau")
	get_tree().quit()
