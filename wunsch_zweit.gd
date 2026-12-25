extends Node
## Prüfung zu zweit: --host --port=7000 --wunschzwei startet nach dem Aufbau selbst ein zweites Spiel, das beitritt.
## Der Gast bezahlt Krabbe Berta am Brett Teil für Teil und drückt jedes Mal doppelt. Das Geld darf nur einmal abgehen,
## und beide müssen denselben Stand haben (WUNSCHZWEI ...).

const ID := "krabbe"
var main: Node
var w: Node
var fehler := []
var host_stand := []


func _ready() -> void:
	name = "WunschZweit"
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pruef(gut: bool, was: String) -> void:
	print("WUNSCHZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _stand() -> Array:
	return [w.teile(ID), w.hat(ID), w.bau_min(ID), snappedf(main.money, 0.01), w.offen()]


@rpc("authority", "reliable")
func stand(s: Array) -> void:
	host_stand = s


@rpc("any_peer", "reliable")
func gast_fertig(f: Array) -> void:
	fehler.append_array(f)
	set_meta("fertig", true)


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(5.0)
	w = main.funktionen.wuensche
	if multiplayer.is_server():
		await _host()
		print("WUNSCHZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	else:
		await _gast()
		gast_fertig.rpc_id(1, fehler)
	await _warte(1.0)
	get_tree().quit()


func _host() -> void:
	main.unlocked_zone = 15
	main.prog.erase("wuensche")
	main.prog.erase("wubau")
	main.money = 1.0e6
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--wunschzwei"])
	var t := 0.0
	for teil in range(1, w.alle_teile(ID) + 1):
		var vor: float = main.money
		var fertig: bool = teil == w.alle_teile(ID)
		while not (w.hat(ID) or w.teile(ID) >= teil):
			vor = main.money
			await get_tree().process_frame
			t += get_process_delta_time()
			if t > 240.0:
				_pruef(false, "Teil %d kam nicht an" % teil)
				return
		_pruef(absf(vor - main.money - w.preis(ID)) < 0.01, "Teil %d: %.2f abgezogen, Preis %.2f" % [teil, vor - main.money, w.preis(ID)])
		await _warte(2.0)  # Zeit für den zweiten Druck
		_pruef(w.hat(ID) == fertig and w.teile(ID) == (0 if fertig else teil) and vor - main.money < w.preis(ID) * 1.5, "Teil %d nur einmal bezahlt" % teil)
		stand.rpc(_stand())
		await _warte(2.0)
		w._bauen(w.BAUZEIT)
	while not has_meta("fertig") and t < 300.0:
		await _warte(0.5)
		t += 0.5
	_pruef(has_meta("fertig"), "Gast hat alles gesehen")


func _gast() -> void:
	main.local_player.global_position = w.ort(ID) * Vector3(0, 0.3, -1.5)
	await _warte(4.0)
	for teil in range(1, w.alle_teile(ID) + 1):
		for i in 40:
			if w.bau_min(ID) == 0:
				break
			await _warte(0.5)
		_pruef(w.bau_min(ID) == 0 and ID in w.offen(), "Teil %d ist dran" % teil)
		main.local_player.global_position = w.ort(ID) * Vector3(0, 0.3, -1.5)
		host_stand = []
		w.use([ID])
		w.use([ID])
		for i in 40:
			if not host_stand.is_empty():
				break
			await _warte(0.25)
		var ich := _stand()
		_pruef(ich == host_stand, "Teil %d gleicher Stand: Gast %s, Host %s" % [teil, ich, host_stand])
		if teil == 1:  # Update 197: der Gast hämmert mit
			var vor: float = w.rest(ID)
			for i in 3:
				w.use([ID])
				await _warte(0.3)
			_pruef(w.rest(ID) < vor - 3.0 * w.SCHLAG and w.teile(ID) == 1, "Mithämmern: %.1f vorher, %.1f nachher" % [vor, w.rest(ID)])
