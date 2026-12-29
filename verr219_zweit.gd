extends "res://tier_zweit.gd"
## Prüfung zu zweit, Runde 219 Verrückt: --host --port=7000 --verrzwei startet selbst ein zweites Spiel mit eigenem Datenordner.
## Der Gast drückt den Knopf, wird kopiert, fährt auf dem Sofa mit, macht die Axt glücklich, erwischt den Erzähler und trägt einen Riesenbaum.

var loesung: Array = []


func _ready() -> void:
	name = "VerrZweit"
	_lauf.call_deferred()


func _pruef(gut: bool, was: String) -> void:
	print("VERRZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _process(_d: float) -> void:
	pass


func _stand() -> Dictionary:
	return {"verr": main.prog.get("verr219", {}), "tag": fk.sondertag.an, "g": fk.verkehrt.g, "ph": fk.kopierer.ph, "sitze": fk.sofa.sitze, "geld": snappedf(main.money, 0.01),
		"orte": [fk.knopf, fk.kopierer, fk.sofa].map(func(m): return main._flat(m.node.global_position).snappedf(0.1))}


func _frisch() -> void:
	host_stand = {}
	frage.rpc_id(1)
	await _bis(func(): return not host_stand.is_empty(), 5.0)


@rpc("any_peer", "reliable")
func bitte(was: String) -> void:
	var s := multiplayer.get_remote_sender_id()
	var so: Node = fk.sofa
	match was:
		"redet", "luege", "gross":
			main.prog["sondertag"] = {"tag": main.draussen.klima.tage(), "art": was, "vor": 0}
			main.day_time = 0.4
			main.sync_time.rpc(main.day_time, main.zeit())
			main.sync_prog.rpc(main.prog)
		"loesung":
			geloest.rpc_id(s, fk.erzaehler.quiz[s].l.map(func(q): return q[2]) if fk.erzaehler.quiz.has(s) else [])
		"sofa":
			main.local_player.global_position = so.sofa.global_position + Vector3(0, 0.3, -2.2)
			await _warte(0.4)
			so.req_sitz()
		"los":
			await _warte(0.2)
			so.req_an()
			await _warte(5.0)
			so.tank = 0.3
		"nimm":
			if fk.verkehrt.g.steht.size() > 0:
				var e: Array = fk.verkehrt.g.steht[0]
				main.local_player.global_position = Vector3(e[0], 0.3, e[1] + 1.0)
				await _warte(0.4)
				fk.verkehrt.req_nehmen(0)


@rpc("authority", "reliable")
func geloest(l: Array) -> void:
	loesung = l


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
	for r in fk.knopf.REIHE219:
		fk.knopf.merke("da", r[0], 1)
	main.sync_prog.rpc(main.prog)
	var alt := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", ProjectSettings.globalize_path("user://") + "gast")
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=" + str(main.PORT), "--verrzwei"])
	OS.set_environment("XDG_DATA_HOME", alt)
	_pruef(await _bis(func(): return has_meta("fertig"), 420.0), "Gast ist fertig geworden")
	print("VERRZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	await _warte(1.0)
	get_tree().quit()


func _bei(o: Vector3) -> void:
	main.local_player.global_position = Vector3(o.x, 0.3, o.z)
	await _warte(0.9)


func _gast() -> void:
	var ich: int = main._my_id()
	var nm := str(fk.ich())
	for m in [fk.knopf, fk.kopierer, fk.sofa]:
		_pruef(await _bis(func(): return m.node.visible, 60.0), "%s steht" % m.node.name)
	# Knopf
	var k: Node = fk.knopf
	await _bei(k.wo(Vector3(0, 0, -2.2)))
	k.req_druck.rpc_id(1)
	_pruef(await _bis(func(): return int(k.stand("knopf").get("n", 0)) == 1 and k.gesehen() > 0, 6.0), "der Knopf zählt beim Gast %s" % k.stand("knopf"))
	# Kopierer
	var c: Node = fk.kopierer
	await _bei(c.wo(Vector3(0, 0, -2.2)))
	c.req_kopie.rpc_id(1)
	_pruef(await _bis(func(): return c.ph == "druck" and c.wer == ich, 6.0), "der Gast wird kopiert")
	_pruef(await _bis(func(): return c.ph == "arbeit", 12.0), "die Kopie arbeitet")
	var b: int = c.baum
	_pruef(await _bis(func(): return c.ph == "plan", 45.0) and b >= 0 and main.t_state[b] != 0, "die Kopie hat Baum %d gefällt und macht jetzt %s" % [b, c.plan])
	await _bei(c.wo(c.PLAN_ORT + Vector3(0, 0, -2.0)))
	for i in 3:
		c.req_reden.rpc_id(1)
		await _warte(0.9)
	_pruef(await _bis(func(): return c.ph == "", 12.0) and c._zahl() == 1, "die Kopie ist heimgeflogen, %d Plan gesehen" % c._zahl())
	# Sofa
	var s: Node = fk.sofa
	bitte.rpc_id(1, "sofa")
	_pruef(await _bis(func(): return s.sitze[0] == 1, 6.0), "der Host lenkt")
	await _bei(s.sofa.global_position + Vector3(0, 0, -2.4))
	s.req_sitz.rpc_id(1)
	_pruef(await _bis(func(): return s.platz_von(ich) == 1, 6.0), "der Gast sitzt daneben %s" % str(s.sitze))
	var von: Vector3 = s.sofa.position
	bitte.rpc_id(1, "los")
	_pruef(await _bis(func(): return s.an and s.meter > 12.0, 12.0), "das Sofa fährt, %.0f Meter, %d Rempler" % [s.meter, s.rempler])
	_pruef(main.local_player.global_position.distance_to(s.sofa.global_position) < 2.5 and s.sofa.position.distance_to(von) > 1.0, "der Gast fährt mit")
	_pruef(await _bis(func(): return not s.an and s.platz_von(ich) < 0, 25.0) and int(s.stand("sofa").get("n", 0)) == 1, "Tank leer, beide stehen wieder %s" % s.stand("sofa"))
	_pruef(await _bis(func(): return main._flat(s.sofa.position).distance_to(main._flat(s.node.global_position)) < 0.5, 12.0), "das Sofa ist wieder auf dem Teppich")
	# Alles-redet-Tag
	bitte.rpc_id(1, "redet")
	_pruef(await _bis(func(): return fk.sondertag.an == "redet", 8.0), "Alles-redet-Tag beim Gast")
	fk.redetag.req_froh.rpc_id(1)
	_pruef(await _bis(func(): return int(fk.redetag.stand("axt").get(nm, 0)) == 1, 6.0), "die Axt ist zufrieden")
	# Erzähler
	var e: Node = fk.erzaehler
	bitte.rpc_id(1, "luege")
	_pruef(await _bis(func(): return fk.sondertag.an == "luege" and e.node.visible, 20.0), "Erzähler-Tag beim Gast")
	await _bei(e.wo(Vector3(0, 0, -2.2)))
	e.req_quiz.rpc_id(1)
	_pruef(await _bis(func(): return not e.frage.is_empty(), 6.0), "der Erzähler fragt")
	bitte.rpc_id(1, "loesung")
	await _bis(func(): return loesung.size() == 3, 5.0)
	for i in loesung.size():
		e.req_antwort.rpc_id(1, i, loesung[i])
		await _warte(0.5)
	_pruef(await _bis(func(): return int(e.stand("wahr").get(nm, 0)) == 1, 6.0) and e.frage.is_empty(), "eine wahre Seite")
	# Verkehrter Tag
	var v: Node = fk.verkehrt
	bitte.rpc_id(1, "gross")
	_pruef(await _bis(func(): return fk.sondertag.an == "gross" and v.an_, 10.0), "Verkehrter Tag beim Gast")
	var baum := -1
	for i in main.t_size.size():
		if v.riesenbaum(i) and main.t_zone[i] == 1:
			baum = i
			break
	await _bei(main.tree_pos(baum) + Vector3(2.0, 0, 0))
	_pruef(await _bis(func(): return main.klein_f.has(baum), 12.0) and main.tree_h(baum) < 3.0, "Riese %d ist nur noch %.1f m hoch" % [baum, main.tree_h(baum)])
	v.req_pfluecken.rpc_id(1, baum)
	_pruef(await _bis(func(): return v.g.hand.get(ich, -1) == baum, 6.0), "der Gast hat ihn in der Hand")
	await _warte(0.5)
	v.req_setzen.rpc_id(1)
	_pruef(await _bis(func(): return v.g.steht.size() == 1, 6.0), "hingestellt")
	bitte.rpc_id(1, "nimm")
	_pruef(await _bis(func(): return v.g.hand.has(1) and v.g.steht.is_empty(), 8.0), "der Host nimmt ihn mit")
	await _warte(2.0)
	await _frisch()
	_pruef(str(_stand()) == str(host_stand), "gleicher Stand: Gast %s, Host %s" % [_stand(), host_stand])
