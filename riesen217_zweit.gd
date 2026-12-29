extends Node
## Runde 217, zu zweit: --host --port=7217 --riesezwei prüft Äxte, Malplatz und Wander-Riesen, läuft auf dem gefallenen Riesen herum und holt dann einen Gast dazu.
## Beide hacken einen Riesen in echter Zeit um, der Gast malt eine Axt an und schlichtet im Dorf. Danach müssen beide dasselbe sehen (RIESEZWEI ...).

var main: Node
var fk: Node
var r: Node
var gast := false
var fehler := []
var fertig := false


func _ready() -> void:
	name = "RieseZwei"
	gast = "--join=127.0.0.1" in OS.get_cmdline_user_args()
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pruef(gut: bool, was: String) -> void:
	print("RIESEZWEI %s %s %s" % ["Gast" if gast else "Host", "ok   " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _bis(was: String, f: Callable, sek: float) -> bool:
	var t := 0.0
	while t < sek and not f.call():
		await _warte(0.25)
		t += 0.25
	_pruef(f.call(), was)
	return f.call()


func _hin(p: Vector3) -> void:
	main.local_player.global_position = p + Vector3(0, 0.3, 0)
	main.local_player.velocity = Vector3.ZERO


@rpc("any_peer", "reliable")
func gast_fertig(f: Array) -> void:
	fehler.append_array(f)
	fertig = true


@rpc("authority", "reliable")
func vergleich(s: String) -> void:
	var ich := JSON.stringify([main.prog.get("riesen217", {}).get("d"), main.prog.get("malaxt")], "", true)
	_pruef(s == ich, "gleicher Stand wie der Host")
	if s != ich:
		print("HOST ", s, "\nICH  ", ich)
	gast_fertig.rpc_id(1, fehler)


## Hackt so schnell, wie die Axt es erlaubt, bis er liegt. Schlichtet auch, wenn er sich zuhält
func _hacken(sek: float) -> float:
	var t0 := Time.get_ticks_msec()
	var t := 0.0
	while r.ph() == 1 and t < sek:
		r.req_hack.rpc_id(1, false)
		if r.zu and randf() < 0.05:
			r.req_auf.rpc_id(1)
		var cd: float = main.tool_cd()
		await _warte(cd)
		t = (Time.get_ticks_msec() - t0) / 1000.0
	return t


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(4.0)
	fk = main.funktionen
	r = fk.riesen217
	main.cfg["tut"] = main.tutor.FERTIG
	if gast:
		await _gast()
		return
	main.unlocked_zone = 4
	if "--vier" in OS.get_cmdline_user_args():
		await _vier()
		return
	await _bis("der Malplatz steht", func(): return fk.axtmalplatz.node != null, 60.0)
	for m in [main.beute.verrueckt, fk.axtmalplatz, r]:
		var f: Array = m.selbsttest()
		_pruef(f.is_empty(), "%s Selbsttest %s" % [m.name, f])
	_pruef(r.probe(1, 2), "ein Riese steht")
	r.naechst = 9999.0
	_hin(r.w(Vector3(2.5, 0, -3.4)))
	await _bis("ich sehe ihn", func(): return r.fig != null, 5.0)
	var frage := PhysicsRayQueryParameters3D.create(r.w(Vector3(0, 1.2, -5)), r.w(Vector3(0, 1.2, 0)))
	var tr_: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(frage)
	_pruef(not tr_.is_empty() and tr_.collider.has_meta("riese_id"), "der Stamm ist fest und hackbar (%s)" % [tr_.get("collider")])
	r.last_ms.clear()
	r.st()["an"] = 0.999
	r.sperr = 0.0
	r.req_hack(false)
	await _warte(1.0)
	_pruef(r.ph() == 2, "er fällt")
	await _laufen()
	var war := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", OS.get_user_data_dir().path_join("riesegast"))
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=%d" % main.PORT, "--riesezwei"])
	if war == "":
		OS.unset_environment("XDG_DATA_HOME")
	else:
		OS.set_environment("XDG_DATA_HOME", war)
	await _bis("ein Gast ist da", func(): return main.players_node.get_child_count() == 2, 180.0)
	await _warte(30.0)   # so lange sieht der Gast den liegenden Riesen
	r.aufraeumen()
	await _warte(4.0)
	_pruef(r.probe(2, 2), "das Haus steht")
	_hin(r.w(Vector3(1.0, 0, -4.4)))
	await _bis("der Gast hat überall geklingelt", func(): return int(r.st().get("k", 0)) == 15, 90.0)
	var t: float = await _hacken(420.0)
	_pruef(r.ph() == 2, "zu zweit gefällt nach %.0f s" % t)
	await _bis("der Gast hat geschlichtet", func(): return 1 in r.dorf.h().map(func(x): return int(x)), 90.0)
	await _bis("der Gast hat gemalt", func(): return main.prog.get("malaxt", {}).size() > 0, 60.0)
	await _warte(2.0)
	r.dorf.warte = 999.0
	vergleich.rpc(JSON.stringify([r.st().get("d"), main.prog.get("malaxt")], "", true))
	await _bis("der Gast ist fertig", func(): return fertig, 30.0)
	print("RIESEZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	if OS.is_process_running(pid):
		OS.kill(pid)
	get_tree().quit()


## Wirklich hinauflaufen: Rampe, Moosweg entlang, stehen bleiben, seitlich herunter
func _laufen() -> void:
	var lp: Node3D = main.local_player
	_hin(r.w(Vector3(-5.6, 0, 0)))
	await _warte(0.5)
	lp.yaw = main._yaw_to(lp.global_position, r.w(Vector3(10, 0, 0)))
	main.open_overlay("")
	lp.set_meta("reel", true)   # ohne Bild gibt es keine gefangene Maus, sonst liefe er nicht
	Input.action_press("move_forward")
	var hoch := 0.0
	for i in 60:
		await _warte(0.1)
		var q: Vector3 = r.node.to_local(lp.global_position)
		hoch = maxf(hoch, q.y)
		if q.x > 6.0:
			break
	Input.action_release("move_forward")
	lp.remove_meta("reel")
	await _warte(1.0)
	var q: Vector3 = r.node.to_local(lp.global_position)
	_pruef(q.x > 5.0 and q.y > 2.2, "die Rampe hinauf und oben entlang (%s, höchstens %.1f)" % [q, hoch])
	for e in [2.0, 5.0, 8.0, 10.0]:
		_hin(r.w(r.dorf.ort(e, 0.0)) + Vector3(0, 0.5, 0))
		await _warte(1.0)
		var h: float = lp.global_position.y - r.dorf.ort(e, 0.0).y
		_pruef(absf(h) < 0.15, "der Moosweg trägt bei %.0f m (Abstand %.2f)" % [e, h])


## --riesezwei --vier: drei Gäste kommen dazu, alle vier hacken ohne Pause. Wie lange dauert ein Riese?
func _vier() -> void:
	r.naechst = 9999.0
	_pruef(r.probe(0, 2), "ein Riese steht")
	var pids := []
	var war := OS.get_environment("XDG_DATA_HOME")
	for i in 3:
		OS.set_environment("XDG_DATA_HOME", OS.get_user_data_dir().path_join("riesevier_%d" % i))
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=%d" % main.PORT, "--riesezwei", "--vier"]))
	if war == "":
		OS.unset_environment("XDG_DATA_HOME")
	else:
		OS.set_environment("XDG_DATA_HOME", war)
	await _bis("vier Spieler sind da", func(): return main.players_node.get_child_count() == 4, 240.0)
	_hin(r.w(Vector3(0, 0, -3.6)))
	await _bis("alle hacken mit", func(): return r.hackt.size() == 3, 60.0)
	r.st()["an"] = 0.0
	r.st()["zz"] = 0
	var t: float = await _hacken(500.0)
	_pruef(r.ph() == 2 and t > 170.0 and t < 330.0, "zu viert gefällt nach %.0f s ohne Pause" % t)
	print("RIESEZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	await _warte(3.0)
	for pid in pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	get_tree().quit()


func _gast() -> void:
	if "--vier" in OS.get_cmdline_user_args():
		await _bis("der Gast sieht den Riesen", func(): return r.ph() == 1, 60.0)
		_hin(r.w(Vector3(randf_range(-3.0, 3.0), 0, -3.4)))
		await _warte(1.0)
		await _hacken(600.0)
		return
	await _bis("der Gast sieht den liegenden Riesen im Stand", func(): return r.ph() == 2, 30.0)
	_hin(r.w(Vector3(4, 0, -4)))
	await _bis("und als Bild mit Boden", func(): return r.fig != null and r.fig.liegt and r.gross != null, 10.0)
	await _bis("er ist weg", func(): return r.ph() != 2, 60.0)
	await _bis("das Haus steht", func(): return r.ph() == 1, 60.0)
	for i in 4:
		_hin(r.w(r._vor_tuer(i, 1.3)))
		await _warte(1.5)
		for k in 3:
			r.req_klingeln.rpc_id(1, i)
			await _warte(0.8)
	await _bis("alle vier sind draußen", func(): return int(r.st().get("k", 0)) == 15, 10.0)
	_hin(r.w(Vector3(-1.0, 0, -4.4)))
	await _warte(1.0)
	await _hacken(420.0)
	await _bis("beim Gast liegt er auch", func(): return r.ph() == 2 and r.fig != null and r.fig.liegt, 15.0)
	_hin(r.w(r.dorf.ort(2.3, -0.3)) + Vector3(0, 0.5, 0))
	if await _bis("zwei streiten sich", func(): return r.dorf.s() >= 0, 60.0):
		r.dorf.req_dorf.rpc_id(1, r.dorf.s())
		await _bis("Haus gebaut", func(): return r.dorf.h().size() == 1, 10.0)
	_hin(fk.axtmalplatz.welt(Vector3(0, 0, -2.0)))
	await _warte(2.0)
	fk.axtmalplatz.req_malen.rpc_id(1, [0xff0000, 0x00ff00, 0x0000ff, 4, 0xffffff])
	await _bis("der Gast hält seine bunte Axt", func(): return main.local_player.shown_sammel == 39, 20.0)
	await _warte(60.0)
	get_tree().quit()
