extends Node
## Prüfung zu zweit: --host --port=7000 --allezwei startet nacheinander selbst drei Gäste, die beitreten. Jeder hat einen eigenen Speicher-Ordner, also ein eigenes Gerät.
## 1: Gerät A heißt wie der Gastgeber. Neue Runde, Nebeltal, Abstimmung, Lied, Fund, Boss.  2: Gerät A heißt jetzt Lina und hat noch alles, dazu Gerät B mit demselben Namen.
## 3: Gerät C ist Lina mit einem neuen Gerät, der Gastgeber erkennt sie (ALLEZWEI ...).

var lauf := "allezwei"         # so heißt der Lauf auf der Befehlszeile
var main: Node
var fehler := []
var fertig := 0                # Host: so viele Gäste sind durch
var rolle := 0                 # Gast
var schritt := ""              # Gast: wo der Host gerade ist


func _ready() -> void:
	name = "AlleZweit"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rolle="):
			rolle = int(a.trim_prefix("--rolle="))
		elif a.begins_with("--ich="):
			main.name_edit.text = a.trim_prefix("--ich=")
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pruef(gut: bool, was: String) -> void:
	print("%s %s %s %s" % [lauf.to_upper(), "Host" if multiplayer.is_server() else "Gast %d" % rolle, "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _bis(was: String, frage: Callable, t := 15.0) -> void:
	while t > 0.0 and not frage.call():
		await _warte(0.25)
		t -= 0.25
	_pruef(frage.call(), was)


@rpc("authority", "reliable")
func weiter(s: String) -> void:
	schritt = s


@rpc("any_peer", "reliable")
func gast_fertig(f: Array) -> void:
	fehler.append_array(f)
	fertig += 1


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(0.5)
	await _warte(4.0)
	if multiplayer.is_server():
		await _host()
		print("%s ENDE %s" % [lauf.to_upper(), "OK" if fehler.is_empty() else "FAIL %s" % [fehler]])
	else:
		await _gast()
		gast_fertig.rpc_id(1, fehler)
	await _warte(1.5)
	get_tree().quit()


func _gast() -> void:
	_pruef(not main.prog.has("geraete") and multiplayer.get_peers().size() >= 1, "die Liste der Geräte bleibt beim Gastgeber")
	match rolle:
		1: await _gast_eins()
		2: await _bis("darf gehen", func(): return schritt == "weg", 90.0)
		3: await _bis("heißt wieder Lina", func(): return main.my_name == "Lina" and int(main.my_inv.get("stuhl", 0)) == 1, 60.0)
		4: await _bis("Zweiter mit dem Namen", func(): return main.my_name == "Lina 2" and int(main.my_inv.get("stuhl", 0)) == 0)


## Host: ein Gast mit eigenem Ordner
func _starten(geraet: String, ich: String, r: int) -> void:
	var war := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", OS.get_user_data_dir().path_join(lauf + "_" + geraet))
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--" + lauf, "--rolle=%d" % r, "--ich=" + ich, "--join=127.0.0.1", "--port=%d" % main.PORT])
	if war == "":
		OS.unset_environment("XDG_DATA_HOME")
	else:
		OS.set_environment("XDG_DATA_HOME", war)


## Startet einen Gast und wartet, bis er da ist. Gibt seine Nummer zurück
func _dazu(geraet: String, ich: String, r: int) -> int:
	var vor := multiplayer.get_peers()
	_starten(geraet, ich, r)
	var t := 0.0
	while t < 200.0:
		await _warte(0.5)
		t += 0.5
		for p in main.players_node.get_children():
			if not p.peer_id in vor and p.peer_id != 1 and p.bekannt():
				await _warte(1.0)
				return p.peer_id
	_pruef(false, "Gast %d kommt nicht" % r)
	return 0


func _allein() -> void:
	await _bis("Gast ist weg", func(): return main.players_node.get_child_count() == 1, 40.0)


func _host() -> void:
	var fk: Node = main.funktionen
	var ich: String = main.my_name
	var gast: int = await _dazu("a", ich, 1)
	if gast == 0:
		return
	# 134: gleicher Name
	_pruef(main._pname(gast) == ich + " 2" and main.my_name == ich, "zwei gleiche Namen: %s" % main._pname(gast))
	main._give(gast, "stuhl", 1)
	_pruef(main.spielstand().prog.geraete.size() == 2 and not main.prog.has("geraete"), "zwei Geräte in der Welt, nicht in dem, was Gäste bekommen")
	# 138
	var ort: Vector3 = main.local_player.global_position
	weiter.rpc_id(gast, "weit")
	await _bis("Freund weit weg macht nichts zäher", func(): return fk.team.quatsch.hier(ort) == 1)
	weiter.rpc_id(gast, "nah")
	await _bis("Freund in der Nähe zählt", func(): return fk.team.quatsch.hier(ort) == 2)
	# 137
	var j: Array = [1, gast].map(func(p): return int(main.inv[p].get("juwel", 0)))
	main._give_alle({"juwel": 1})
	_pruef([1, gast].map(func(p): return int(main.inv[p].get("juwel", 0))) == [j[0] + 1, j[1] + 1], "Fund für alle")
	# 132
	weiter.rpc_id(gast, "lied")
	await _warte(1.0)
	main.gh.karten_auslegen(gast)
	await _bis("Lied fertig", func(): return main.has_meta("lied_aus"), 30.0)
	# 136
	var k: Node = fk.kapitel
	main.won = true   # alle Kapitel sind damit fertig
	k.daten("kap")["n"] = k.rechnen()
	main.sync_prog.rpc(main.prog)
	k.req_stimme(0, 1)
	_pruef(k.gewaehlt(0) == -1 and k.frist.has(0), "allein abgestimmt, noch nichts gebaut")
	k.frist[0] = 2.0
	await _bis("nach der Frist zählt die Mehrheit", func(): return k.gewaehlt(0) == 1)
	# 130, 131
	var w: Node = main.waechter
	main.prog["waechter"] = main.MAX_ZONE
	main.sync_prog.rpc(main.prog)
	w.req_start()
	await _bis("Gastgeber ist im Nebeltal", func(): return w.im_tal(1))
	await _warte(3.0)
	_pruef(not w.im_tal(gast) and w.dabei == [ich], "Gast bleibt im Camp")
	weiter.rpc_id(gast, "nebel")
	await _bis("Gast kommt später dazu", func(): return w.im_tal(gast) and w.dabei.size() == 2)
	var ax := [ich, ich + " 2"].map(func(n): return int(main.beute.daten(n).get("n", 0)))
	w._exp_schluss(true)
	_pruef(int(main.beute.daten(ich).n) == ax[0] + 1 and int(main.beute.daten(ich + " 2").n) == ax[1] + 1, "wer dabei war, bekommt eine Axt")
	await _bis("beide wieder im Camp", func(): return not w.im_tal(gast) and main._flat(main._player(gast).global_position).distance_to(main._flat(w.EXP_POS)) > 200.0)
	# 135
	main.prog["runde_zeit"] = {ich: 5000.0, ich + " 2": 700.0, "Ole": 900.0, "Kurz": 20.0}
	_pruef(main.finale.mitgespielt() == [ich, "Ole", ich + " 2"], "Denkmal: %s" % [main.finale.mitgespielt()])
	# 129: erst Nein, dann Ja
	var s0: int = main.season
	main.won = true
	main.frage.pause_bis = 0
	weiter.rpc_id(gast, "nein")
	main.frage.neue_runde(1)
	_pruef(main.season == s0 and not main.frage.runde.is_empty(), "neue Runde wartet auf den Gast")
	await _bis("Gast sagt Nein", func(): return main.frage.runde.is_empty())
	_pruef(main.season == s0, "nach dem Nein geht es normal weiter")
	main.frage.pause_bis = 0
	weiter.rpc_id(gast, "ja")
	w.exp_ende = w._now() + 500.0   # Runde 205: mitten in einem Lauf im Nebeltal
	w.stufe = 1
	w._stufe_spawn()
	main.frage.neue_runde(1)
	await _bis("Gast sagt Ja, neue Runde", func(): return main.season == s0 + 1)
	_pruef(w.exp_ende <= 0.0 and w._nebel_rest() == 0, "der Lauf im Nebeltal hört mit der alten Runde auf und hängt nicht ohne Bäume fest")
	_pruef(int(main.inv[gast].get("stuhl", 0)) == 1, "Stuhl ist noch da")
	weiter.rpc_id(gast, "ende")
	await _bis("Gast 1 fertig", func(): return fertig == 1, 60.0)
	await _allein()
	# 133: dasselbe Gerät, neuer Name
	gast = await _dazu("a", "Lina", 2)
	if gast == 0:
		return
	_pruef(main._pname(gast) == "Lina" and int(main.inv[gast].get("stuhl", 0)) == 1, "umbenannt, alles noch da: %s" % main._pname(gast))
	_pruef(not str(main.spielstand()).contains(ich + " 2"), "vom alten Namen bleibt nichts übrig")
	# 134: ein anderes Gerät mit demselben Namen bekommt nichts davon
	var zwei: int = await _dazu("b", "Lina", 4)
	_pruef(zwei != 0 and main._pname(zwei) == "Lina 2" and int(main.inv[zwei].get("stuhl", 0)) == 0, "zweite Lina heißt anders")
	_pruef(main.frage.fragen.is_empty(), "die echte Lina ist da, also keine Frage")
	await _bis("Gast 2b fertig", func(): return fertig == 2, 60.0)
	weiter.rpc_id(gast, "weg")
	await _bis("Gast 2 fertig", func(): return fertig == 3, 60.0)
	await _allein()
	# 133: Lina mit einem neuen Gerät, der Gastgeber sagt Ja
	gast = await _dazu("c", "Lina", 3)
	if gast == 0:
		return
	_pruef(main._pname(gast) == "Lina 3" and int(main.inv[gast].get("stuhl", 0)) == 0, "neues Gerät bekommt nichts ungefragt: %s" % main._pname(gast))
	_pruef(main.frage.fragen.size() == 1 and main.frage.fragen[0][0] == "geraet", "Gastgeber wird gefragt")
	main.frage.antworten(true)
	_pruef(main._pname(gast) == "Lina" and int(main.inv[gast].get("stuhl", 0)) == 1, "nach dem Ja hat sie alles wieder")
	await _bis("Gast 3 fertig", func(): return fertig == 4, 60.0)


func _gast_eins() -> void:
	var fk: Node = main.funktionen
	var f: Node = main.frage
	f.headless = false   # hier sollen die Fenster wirklich aufgehen
	main.gh.headless = false
	_pruef(main.my_name.ends_with(" 2") and main.local_player.player_name == main.my_name, "ich heiße hier %s" % main.my_name)
	var ort: Vector3 = main.local_player.global_position
	await _bis("weit", func(): return schritt == "weit", 60.0)
	main.local_player.global_position = ort + Vector3(120, 0, 0)
	await _bis("nah", func(): return schritt == "nah", 30.0)
	main.local_player.global_position = ort
	await _bis("Lied", func(): return schritt == "lied", 30.0)
	main.open_overlay("")
	fk.bandheld.spiele = true
	await _bis("Glückskarten sind da", func(): return main.gh.offen())
	await _warte(2.0)
	_pruef(main.overlay_kind == "", "im Lied geht kein Fenster auf")
	fk.bandheld.spiele = false
	await _bis("nach dem Lied kommen die Karten", func(): return main.overlay_kind == "karten")
	main.gh.weglegen()
	main.open_overlay("")
	lied_aus.rpc_id(1)
	await _bis("Frage zum Nebeltal", func(): return main.overlay_kind == "frage" and f.fragen[0][0] == "nebel", 60.0)
	_pruef(not main.waechter.im_tal(multiplayer.get_unique_id()), "nicht ungefragt mitgenommen")
	f.antworten(false)
	await _bis("Nebeltal später", func(): return schritt == "nebel", 60.0)
	main.waechter.use(["waechter", "tor"])
	await _bis("neue Runde: Frage", func(): return schritt == "nein" and main.overlay_kind == "frage" and f.fragen[0][0] == "runde", 60.0)
	f.antworten(false)
	await _bis("neue Runde: zweite Frage", func(): return schritt == "ja" and main.overlay_kind == "frage", 60.0)
	f.antworten(true)
	await _bis("Ende", func(): return schritt == "ende", 60.0)


@rpc("any_peer", "reliable")
func lied_aus() -> void:
	main.set_meta("lied_aus", true)
