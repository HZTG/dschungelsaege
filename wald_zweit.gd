extends Node
## Update 214, zu zweit: --host --port=7214 --waldzwei startet nach dem Aufbau selbst ein zweites Spiel, das beitritt (Vorlage fern_zweit.gd).
## Der Host macht vorher schon etwas kaputt und schubst das Domino, der Gast kommt später, benutzt die neuen Sachen, und am Ende müssen beide
## dasselbe wissen (WALDZWEI ...).

const ORTE := ["fern_tilda", "fern_streit", "fern_netz", "fern_domino"]

var main: Node
var fk: Node
var fehler := []
var host_stand := {}


func _ready() -> void:
	name = "WaldZweit"
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pruef(gut: bool, was: String) -> void:
	print("WALDZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _stand() -> Dictionary:
	var p: Dictionary = main.prog
	var kap: Array = fk.zerhau.kaputt.keys()
	kap.sort()
	return {"fern": p.get("fern", {}).duplicate(true), "stiefel": fk.stiefel.da_zonen(), "versteck": p.get("versteck", {}).duplicate(), "domino": p.get("domino214", []).duplicate(),
		"orte": ORTE.map(func(o): return p.get("fk_platz", {}).get(str(fk.get(o).node.name), [])), "kaputt": kap}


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


func _hin(p: Vector3) -> void:
	main.local_player.global_position = p + Vector3(0, 0.3, 0)
	main.local_player.velocity = Vector3.ZERO


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(4.0)
	fk = main.funktionen
	if multiplayer.is_server():
		main.unlocked_zone = 8
		for k in ["fern", "stiefel214", "versteck"]:
			main.prog.erase(k)
		for i in 120:
			if ORTE.all(func(o): return fk.get(o).node.visible) and not main.prog.get("domino214", []).is_empty():
				break
			await _warte(0.5)
		_pruef(main.prog.get("domino214", []).size() > 28, "Domino hat einen Weg")
		var k0: Vector2i = fk.waldplatz.liste(2, "zerhau").keys()[0]
		_hin(fk.waldplatz.platz(k0, "zerhau")[0] + Vector3(2, 0, 0))
		for i in 6:
			await _warte(0.15)
			fk.zerhau.req_hau(Vector3i(k0.x, k0.y, 0))
		_pruef(fk.zerhau.kaputt.has(Vector3i(k0.x, k0.y, 0)), "Kiste ist kaputt, bevor der Gast kommt")
		_hin(main.SPAWN)
		OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=%d" % main.PORT, "--waldzwei"])
		var t := 0.0
		while not has_meta("fertig") and t < 240.0:
			await _warte(0.5)
			t += 0.5
		_pruef(has_meta("fertig"), "Gast ist fertig geworden")
		print("WALDZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	else:
		await _gast()
		gast_fertig.rpc_id(1, fehler)
	await _warte(1.0)
	get_tree().quit()


func _gast() -> void:
	_pruef(fk.zerhau.kaputt.size() == 1, "sieht, was vorher zerhauen wurde: %s" % [fk.zerhau.kaputt.keys()])
	for o in ORTE:
		for i in 40:
			if fk.get(o).node.visible:
				break
			await _warte(0.5)
		_pruef(fk.get(o).node.visible, "%s steht" % o)
	var k: Vector2i = fk.waldplatz.liste(3, "zerhau").keys()[0]
	_hin(fk.waldplatz.platz(k, "zerhau")[0] + Vector3(2, 0, 0))
	await _warte(1.0)
	for i in 7:
		fk.zerhau.req_hau.rpc_id(1, Vector3i(k.x, k.y, 0))
		await _warte(0.2)
	_pruef(fk.zerhau.kaputt.has(Vector3i(k.x, k.y, 0)), "Gast zerhaut etwas")
	for m in [[fk.stiefel, "stiefel", 2], [fk.verstecke, "versteck", 3], [fk.verstecke, "schwer", 4], [fk.wegdinge, "ding", 2]]:
		k = fk.waldplatz.liste(m[2], m[1]).keys()[0]
		_hin(fk.waldplatz.platz(k, m[1])[0] + Vector3(1.8, 0, 0))
		await _warte(1.0)
		m[0].will(k)
		await _warte(1.0)
	_pruef(fk.stiefel.da_zonen() == [2], "Gast findet einen Stiefel: %s" % [fk.stiefel.da_zonen()])
	_pruef(main.prog.get("versteck", {}).size() == 2, "Gast öffnet zwei Verstecke")
	_hin(fk.fern_streit.wo(Vector3(0, 0, -4.0)))
	await _warte(1.5)
	fk.fern_streit.will(1)
	_hin.call_deferred(fk.fern_streit.wo(Vector3(0, 0, -4.0)))
	await _warte(1.0)
	_pruef(fk.fern_streit.x("b") == 1, "Bruno hat recht")
	_hin(fk.fern_netz.wo(Vector3(0, 1.6, 0)))
	await _warte(1.0)
	for i in 6:
		fk.fern_netz.req_sprung.rpc_id(1)
		await _warte(0.45)
	fk.fern_netz.req_unten.rpc_id(1)
	await _warte(1.0)
	_pruef(fk.fern_netz.x("k") >= 6, "Selma hat gezählt: %d" % fk.fern_netz.x("k"))
	_hin(fk.fern_domino.wo(Vector3(0, 0, -2.0)))
	await _warte(1.5)
	fk.fern_domino.will()
	await _warte(1.0)
	_pruef(fk.fern_domino.gefallen(), "Gast schubst das Domino")
	frage.rpc_id(1)
	for i in 40:
		if not host_stand.is_empty():
			break
		await _warte(0.25)
	var ich := _stand()
	for x in ich:
		_pruef(ich[x] == host_stand.get(x), "gleicher Stand %s: %s / %s" % [x, str(ich[x]).left(160), str(host_stand.get(x)).left(160)])
