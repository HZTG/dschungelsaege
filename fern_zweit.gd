extends Node
## Prüfung zu zweit: --host --port=7000 --fernzwei startet nach dem Aufbau selbst ein zweites Spiel, das beitritt (Vorlage wunsch_zweit.gd).
## Der Host bleibt im Camp, der Gast geht allein zu den fünf Orten aus Runde 210 und benutzt sie. Danach müssen beide denselben Stand haben (FERNZWEI ...).

var main: Node
var fk: Node
var fehler := []
var host_stand := {}


func _ready() -> void:
	name = "FernZweit"
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pruef(gut: bool, was: String) -> void:
	print("FERNZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _stand() -> Dictionary:
	var pop: Node = fk.fern_popcorn
	return {"fern": main.prog.get("fern", {}).duplicate(true), "kolben": pop.kolben, "gegessen": pop.gegessen.size(), "geld": snappedf(main.money, 0.01)}


@rpc("any_peer", "reliable")
func frage() -> void:
	antwort.rpc_id(multiplayer.get_remote_sender_id(), _stand())


@rpc("authority", "reliable")
func antwort(s: Dictionary) -> void:
	host_stand = s


@rpc("any_peer", "reliable")
func gast_fertig(f: Array) -> void:
	fehler.append_array(f)
	set_meta("fertig", true)


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(5.0)
	fk = main.funktionen
	if multiplayer.is_server():
		main.unlocked_zone = 22
		main.prog.erase("fern")
		OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--fernzwei"])
		var t := 0.0
		while not has_meta("fertig") and t < 500.0:
			await _warte(0.5)
			t += 0.5
		_pruef(has_meta("fertig"), "Gast ist fertig geworden")
		print("FERNZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	else:
		await _gast()
		gast_fertig.rpc_id(1, fehler)
	await _warte(1.0)
	get_tree().quit()


func _hin(m: Node, l: Vector3) -> void:
	main.local_player.global_position = m.wo(l + Vector3(0, 0.3, 0))


func _gleich(m: Node, was: String) -> void:
	for v in 4:  # das Geld kommt nur ab und zu herüber: kurz warten, nochmal fragen
		host_stand = {}
		frage.rpc_id(1)
		for i in 40:
			if not host_stand.is_empty():
				break
			await _warte(0.25)
		if _stand() == host_stand:
			break
		await _warte(1.0)
	_pruef(_stand() == host_stand and m.entdeckt(), "%s: Gast %s, Host %s" % [was, _stand(), host_stand])


func _druck(m: Node, n: int, pause := 0.5) -> void:
	for i in n:
		m.will()
		await _warte(pause)


func _gast() -> void:
	for m in [fk.fern_mammut, fk.fern_popcorn, fk.fern_pilz, fk.fern_schafe, fk.fern_kranich]:
		for i in 60:
			if m.node.visible:
				break
			await _warte(0.5)
		_pruef(m.node.visible, "%s steht" % m.name_da)
		_hin(m, Vector3(0, 0, -m.radius + 0.5))
		await _warte(2.5)
	await _mammut(fk.fern_mammut)
	await _popcorn(fk.fern_popcorn)
	await _pilz(fk.fern_pilz)
	await _schafe(fk.fern_schafe)
	await _kranich(fk.fern_kranich)


func _mammut(m: Node) -> void:
	_hin(m, Vector3(0, 0, -5))
	await _warte(1.5)
	await _druck(m, m.JE * m.STUECKE, 0.4)
	await _warte(1.0)
	_pruef(m.frei(), "Momo ist frei")
	await _gleich(m, "Momo")


func _popcorn(m: Node) -> void:
	_hin(m, m.KORB + Vector3(0, 0, -1.6))
	await _warte(1.5)
	await _druck(m, m.NOETIG)
	_pruef(m.los >= 0.0, "Popcorn regnet")
	await _warte(m.GRUMMEL_S + m.ZAHL * m.TAKT + m.FLUG_S)
	for i in m.ZAHL:
		_hin(m, m.bahn(i)[0])
		await _warte(0.7)
	await _warte(1.0)
	_pruef(m.los < 0.0 and main.has_buff("hopser"), "alle Popcorn gefangen, der Gast hüpft")
	await _gleich(m, "Popcorn")


func _pilz(m: Node) -> void:
	_hin(m, Vector3(0, 0, -4))
	await _warte(1.5)
	await _druck(m, m.NOETIG)
	await _warte(m.LUFT_S + 1.5)
	_pruef(m.x("n") == 1, "Hatschi hat geniest")
	await _gleich(m, "Hatschi")


func _schafe(m: Node) -> void:
	_hin(m, Vector3(0, 0, -7))
	await _warte(1.5)
	var ich := Vector3(0, 0, -7)
	var t := 0.0
	while not m.alle_drin() and t < 200.0:
		ich = m.treiber(ich, 0.1)
		_hin(m, ich)
		await _warte(0.1)
		t += 0.1
	_pruef(m.alle_drin(), "Schafe im Gehege nach %.0f s" % t)
	await _warte(1.0)
	await _gleich(m, "Schafe")


func _kranich(m: Node) -> void:
	_hin(m, Vector3(0, 0, -4))
	await _warte(1.5)
	await _druck(m, m.FALTEN, 0.8)
	await _warte(1.0)
	_pruef(m.x("n") == 1, "Kranich fliegt")
	await _gleich(m, "Kranich")
