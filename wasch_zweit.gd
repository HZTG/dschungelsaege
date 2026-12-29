extends Node
## Prüfung zu zweit: --host --port=7000 --waschzweit startet selbst ein zweites Spiel, das beitritt (Vorlage tier_zweit.gd). Nur mit DS_NETZ=127.0.0.1.
## Der Gast zieht Ronny an, bläst Kerzen aus, fängt ihn, fährt mit ihm Laster und raubt mit dem Host den Keks. Danach gleicher Stand (WASCHZWEIT ...).

var main: Node
var fk: Node
var fehler := []


func _ready() -> void:
	name = "WaschZweit"
	_lauf.call_deferred()


func _bis(was: String, f: Callable, s := 20.0) -> void:
	var gut := false
	while s > 0.0 and not gut:
		gut = f.call()
		if not gut:
			await get_tree().create_timer(0.1).timeout
			s -= 0.1
	print("WASCHZWEIT %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


@rpc("any_peer", "reliable")
func fertig(f: Array) -> void:
	fehler.append_array(f)
	set_meta("fertig", true)


## Der Gast bittet den Host um einen Auftritt oder den nächsten Schritt
@rpc("any_peer", "reliable")
func bitte(was: String) -> void:
	var g := multiplayer.get_remote_sender_id()
	match was:
		"feier":
			feier.rpc()
		"klau":
			fk.waschtour.los(main._player(g), "klau")
			fk.waschtour.ev.ph = 1
		"laster":
			fk.waschtour.aus_fx.rpc()
			main.day_time = 0.4
			fk.waschtour.los(main._player(g), "laster")
		"raub":
			main.local_player.global_position = fk.waschraub.tafel_ort() + Vector3(0, 0.3, 3.0)
			fk.waschraub.req_raub.call_deferred("tafel")   # sonst gilt der Gast als Absender


@rpc("authority", "call_local", "reliable")
func feier() -> void:
	fk.waschbande.probe = "feier"


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(5.0).timeout
	fk = main.funktionen
	main.baustellen.alle = true   # der Holzhof steht, sonst fehlt der Laster
	if multiplayer.is_server():
		main.unlocked_zone = 6
		main.prog["wasch"] = {}
		main.sync_prog.rpc(main.prog)
		OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--waschzweit"])
		await _bis("Gast ist fertig", func(): return has_meta("fertig"), 400.0)
		print("WASCHZWEIT ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	else:
		await _gast()
		fertig.rpc_id(1, fehler)
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func _hin(p: Vector3) -> void:
	main.local_player.global_position = Vector3(p.x, 0.3, p.z)
	await get_tree().create_timer(0.8).timeout


func _gast() -> void:
	var h: Node = fk.waschhaus
	var ra: Node = fk.waschraub
	var ich: int = main._my_id()
	await _bis("Bude steht", func(): return h.node != null, 40.0)
	await _hin(h.welt(Vector3(0.6, 0, -2.6)))
	h.req_look.rpc_id(1, "ho", 5)
	h.req_look.rpc_id(1, "hut", 99)
	await _bis("Ronny trägt den Rock", func(): return h.daten_().get("look", {}) == {"ho": 5})
	bitte.rpc_id(1, "feier")
	await _bis("Geburtstag beim Gast", func(): return fk.waschbande.geburtstag())
	for i in fk.waschbande.KERZEN:
		fk.waschbande.req_kerze.rpc_id(1)
	await _bis("alle Kerzen aus, ein Fund mehr", func(): return fk.waschbande.gefeiert() and h.funde() == 1)
	fk.waschbande.req_fam.rpc_id(1, "kruemel")
	await _bis("Flitzi reitet auf dem Gast", func(): return int(fk.waschbande.ritt.get("id", 0)) == ich)
	await _hin(main.FIRE_POS + Vector3(-20, 0, 6))
	bitte.rpc_id(1, "klau")
	await _bis("Ronny klaut", func(): return fk.waschtour.ev.get("art", "") == "klau")
	fk.waschtour.req_tour.rpc_id(1, "wt_fang")
	await _bis("gefangen, zweiter Fund", func(): return h.funde() == 2)
	if main.laster.node:
		await _hin(main.laster.node.global_transform * Vector3(-3.0, 0, -2.6))
		bitte.rpc_id(1, "laster")
		await _bis("Ronny steht am Laster", func(): return fk.waschtour.ev.get("art", "") == "laster")
		fk.waschtour.req_tour.rpc_id(1, "wt_laster")
		await _bis("Gast sitzt neben ihm", func(): return main.laster.platz_von(ich) == 1 and fk.waschtour.am_steuer())
		var von: Vector3 = main.laster.node.position
		await _bis("der Laster fährt", func(): return main.laster.node.position.distance_to(von) > 15.0, 40.0)
		await _bis("wieder eingeparkt und ausgestiegen", func(): return main.laster.platz_von(ich) < 0 and main.laster.helfer < 0 and main.laster.node.position.distance_to(von) < 4.0, 200.0)
		await _bis("er steigt aus", func(): return fk.waschtour.ev.is_empty(), 30.0)
	await _hin(ra.tafel_ort() + Vector3(-2.0, 0, 2.5))
	bitte.rpc_id(1, "raub")
	await _bis("Raub fängt an", func(): return int(ra.r.st) == 1)
	ra.req_raub.rpc_id(1, "tafel")
	await _bis("beide dabei", func(): return ra.r.wer.size() == 2)
	ra.req_raub.rpc_id(1, "tafel")
	await _bis("es geht los", func(): return int(ra.r.st) == 2)
	await _hin(ra.DOSE + Vector3(1.4, 0, -0.6))
	for i in 40:
		if int(ra.r.st) != 2:
			break
		if ra.b_art == 0:
			ra.req_raub.rpc_id(1, "keks")
		await get_tree().create_timer(0.4).timeout
	await _bis("Gast trägt den Keks", func(): return int(ra.r.st) == 3 and int(ra.r.tr) == ich)
	for i in 3:
		await _hin(ra.ziel_punkt(i))
		await _bis("Punkt %d" % (i + 1), func(): return int(ra.r.st) != 3 or int(ra.r.n) > i, 10.0)
	await _bis("Feier, vier Funde mehr oder gleich", func(): return int(ra.r.st) in [0, 4] and h.funde() >= 4 and ra.erledigt())
