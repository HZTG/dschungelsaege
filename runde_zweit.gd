extends Node
## Prüfung zu zweit: --host --port=7000 --rundezwei startet nach dem Aufbau selbst ein zweites Spiel auf Englisch, das mittendrin beitritt.
## Der Host fängt an jedem Ort aus runde_erinnern.gd an, der Gast macht fertig. Beide schreiben auf, was sie sehen (RUNDEZWEI ...).

const ORTE := ["altlager", "museum", "kenner"]
var main: Node
var fehler := []


func _ready() -> void:
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ding(art: String) -> Node:
	var l: Array = main.draussen.ecken.dinge.filter(func(n): return n.art == art)
	return null if l.is_empty() else l[0]


func _pruef(gut: bool, was: String) -> void:
	print("RUNDEZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


## Hinstellen, warten bis der Ort steht. Der Gast steht daneben
func _hin(n: Node, seite: float) -> void:
	var a: Vector3 = n.welt(Vector3(seite, 0.3, -6.0))
	main._pose(a, n.welt(Vector3(0, 1.4, 0)), 0.0)
	main.zonen.sofort(a)
	for i in 40:
		await _warte(0.5)
		if n.node:
			break
	await _warte(3.0)


func _bild(was: String) -> void:
	get_viewport().get_texture().get_image().save_png("user://snap_zwei_%s.png" % was)


func _text(n: Node) -> String:
	return n._b.text if is_instance_valid(n._b) and n._b.visible else ""


func _lauf() -> void:
	var host: bool = "--host" in OS.get_cmdline_user_args()
	while main.local_player == null or not main.in_game or main.prog.is_empty():
		await _warte(1.0)
	await _warte(6.0)
	main.cfg.tut = 99
	main.cfg.filme = false
	if host:
		await _host()
	else:
		await _gast()
	print("RUNDEZWEI %s ENDE %s" % ["Host" if host else "Gast", "OK" if fehler.is_empty() else "FAIL %s" % [fehler]])
	await _warte(4.0 if host else 0.5)
	get_tree().quit()


func _host() -> void:
	main.unlocked_zone = 5
	main.prog["klima"] = {"tage": 3}
	main.day_time = 0.955
	await _warte(4.0)
	var g: Node = main.funktionen.gasthuette
	OS.create_process(OS.get_executable_path(), ["--rendering-driver", "opengl3", "--resolution", "960x540", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--lowq", "--englisch", "--streamer", "--rundezwei"])
	main._pose(g.welt(Vector3(-2.0, 0.4, -6.5)), g.welt(Vector3(0, 1.4, 0)), 0.0)
	while main.players_node.get_child_count() < 2:
		main.day_time = 0.955
		await _warte(1.0)
	main.sync_time.rpc(0.955)
	while g.klopf_t <= 0.0:
		await _warte(0.1)
	await _warte(1.5)
	_pruef(g.gast.n.visible and g.gast.blase.visible, "Gast klopft, Host sieht: " + g.gast.blase.text)
	_bild("host")
	await _warte(6.0)
	main.day_time = 0.4
	main.sync_time.rpc(0.4)
	await _warte(2.0)
	main.prog["klima"] = {"tage": 3}
	main.sync_prog.rpc(main.prog)
	await _warte(1.0)
	_pruef(g.gruss.visible, "Host sieht das Säckchen")
	await _warte(9.0)
	_pruef(not g.gruss.visible, "Säckchen ist beim Host weg, prog %s" % main.prog.get("gastgruss"))


func _gast() -> void:
	var g: Node = main.funktionen.gasthuette
	main._pose(g.welt(Vector3(1.0, 0.3, -5.0)), g.welt(Vector3(0, 1.3, -1.8)), 0.0)
	await _warte(4.0)
	_pruef(g.node != null and g.lage(main.day_time)[0] == "schlaeft" and g.licht.visible, "Nachzügler: Hütte, %s, Zeit %.3f" % [g.lage(main.day_time)[0], main.day_time])
	_pruef(g.target(Vector3.ZERO) == ["klopf"], "Ziel %s" % [g.target(Vector3.ZERO)])
	g.use(["klopf"])
	await _warte(1.5)
	_pruef(g.klopf_t > 0.0 and g.gast.n.visible, "Gast sieht: " + g.gast.blase.text)
	_bild("gast")
	while main.day_time > 0.5 or not g.gruss.visible:
		await _warte(0.3)
	await _warte(2.0)
	var war := str(main.my_inv)
	g.use(["gruss"])
	await _warte(2.5)
	_pruef(not g.gruss.visible and str(main.my_inv) != war, "Säckchen genommen: %s" % main.my_inv)
