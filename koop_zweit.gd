extends "res://sonder_zweit.gd"
## Prüfung zu viert (Runde 210): --host --port=7000 --koopzwei. Ada und Ben benutzen die fünf neuen Waldorte und die Band zugleich, Ben stürzt mittendrin ab
## und kommt wieder, Cleo kommt erst dazu, wenn schon alles läuft. Der Host steht im Camp und spielt nicht mit. Am Ende hört er mitten im Lied auf (KOOPZWEI ...).

const SATZ := preload("res://bandsatz.gd")


func _init() -> void:
	lauf = "koopzwei"


func _host() -> void:
	fk = main.funktionen
	main.unlocked_zone = 22
	main.stoerer.aus = true
	main.day_time = 0.4
	main.prog.erase("fern")
	main._send_team(0, "")
	_starten("ada", "Ada", 1)
	_starten("ben", "Ben", 2)
	await _bis("Ada und Ben sind da", func(): return _nr("Ada") != 0 and _nr("Ben") != 0 and pid.size() == 2, 240.0)
	if pid.size() < 2:
		return
	await _warte(6.0)
	await _momo()
	await _hatschi()
	await _kranich()
	await _popcorn()
	await _schafe()
	await _goldschnaebel()
	await _band()
	await _schluss()


func _weg(m: Node) -> String:
	return str(main.get_path_to(m))


## Beide drücken n mal im selben Moment. Der nächste Griff kommt erst, wenn der Host jeden gezählt hat und die Griffsperre (fernort.req_tat) vorbei ist:
## nach fester Zeit schluckte sie bei stockendem Netz manchmal einen. Nach 2 s geht es trotzdem weiter, dann ist der Ort schon fertig
func _zugleich(wer: Array, m: Node, n: int) -> void:
	for i in n:
		var ab := Time.get_ticks_msec()
		for g in wer:
			los.rpc_id(g, _weg(m), "req_tat", [0], Vector3.INF)
		while Time.get_ticks_msec() - ab < 2000 and not wer.all(func(g): return int(m.ms.get(g, -1)) >= ab):
			await _warte(0.05)
		await _warte(0.3)


func _hin(wer: Array, m: Node, l: Vector3) -> void:
	await _bis("%s steht" % m.name_da, func(): return m.node.visible, 30.0)
	for i in wer.size():
		# ohne Schwung (wen Hatschi gerade weggepustet hat, der flöge sonst gleich weiter) und nebeneinander: am selben Fleck schieben sich zwei gegenseitig weg
		var hier: Vector3 = l + Vector3((i - (wer.size() - 1) * 0.5) * 1.8, 0.3, 0)
		await _sieht(wer[i], "[main.local_player.set(\"velocity\", Vector3(0, 0, 0)), main.local_player.set(\"push\", Vector3(0, 0, 0)), main.local_player.set(\"global_position\", %s)]" % var_to_str(m.wo(hier)))
	await _bis("alle stehen bei %s" % m.name_da, func(): return wer.all(func(g): return m.spieler_nah(g, m.radius + 3.0)), 20.0)
	await _warte(1.5)
	print("KOOPZWEI bei %s: %s" % [m.name_da, wer.map(func(g): return m.node.global_transform.affine_inverse() * main._player(g).global_position)])


func _heute(g: int, m: Node) -> int:
	return fk.heute_n(g, "fern_" + m.art)


func _absturz_ben() -> void:
	var ben := _nr("Ben")
	OS.kill(pid[ben])
	await _bis("Host merkt, dass Ben weg ist", func(): return main._player(ben) == null, ABSTURZ_S)


func _momo() -> void:
	var m: Node = fk.fern_mammut
	var wer := [_nr("Ada"), _nr("Ben")]
	await _hin(wer, m, Vector3(0, 0, -5))
	var geld: float = main.money
	var h: ENetConnection = multiplayer.multiplayer_peer.host
	h.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	await _zugleich(wer, m, 6)
	print("KOOPZWEI zwölf Hiebe: %.0f KB gesendet, ganzer Stand %.0f KB" % [h.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) / 1024.0, var_to_bytes(main.prog).size() / 1024.0])
	await _zugleich(wer, m, 4)
	_pruef(m.frei() and m.x("n") == m.JE * m.STUECKE and m.frei_ab > 0.0, "zu zweit freigehackt, %d Hiebe" % m.x("n"))
	_pruef(wer.all(func(g): return _heute(g, m) == 1), "jeder hat Momos Dank genau einmal")
	var lohn: float = main.money - geld
	await _warte(4.0)
	await _zugleich(wer, m, 3)
	_pruef(absf(main.money - geld - lohn) < 0.01, "noch einmal kraulen gibt kein Geld mehr")
	for g in wer:
		var s = await _sieht(g, "main.prog.fern.momo")
		_pruef(s == main.prog.fern.momo, "%s hat denselben Stand von Momo: %s" % [main._pname(g), s])


func _hatschi() -> void:
	var m: Node = fk.fern_pilz
	var wer := [_nr("Ada"), _nr("Ben")]
	await _hin(wer, m, Vector3(0, 0, -4))
	await _zugleich(wer, m, 4)
	await _warte(m.LUFT_S + 1.0)
	_pruef(m.x("n") == 1, "zu zweit gekitzelt: ein Nieser, eine Lampe (%d)" % m.x("n"))
	_pruef(wer.all(func(g): return _heute(g, m) == 1 and main._srv_buff(g, "leucht")), "beide leuchten und bekommen einmal etwas")


func _kranich() -> void:
	var m: Node = fk.fern_kranich
	var wer := [_nr("Ada"), _nr("Ben")]
	await _hin(wer, m, Vector3(0, 0, -4))
	await _zugleich(wer, m, 12)
	_pruef(m.x("n") == 1 and m.x("f") == 0, "zu zweit gefaltet: ein Kranich, keine Falte im neuen Papier %s" % [main.prog.fern.kranich])


## Ben stürzt ab, während es regnet, Cleo kommt mitten hinein
func _popcorn() -> void:
	var m: Node = fk.fern_popcorn
	var wer := [_nr("Ada"), _nr("Ben")]
	await _hin(wer, m, m.KORB + Vector3(0, 0, -1.6))
	await _zugleich(wer, m, 2)
	_pruef(m.los >= 0.0 and m.kolben == m.NOETIG, "vier Griffe zugleich, drei Kolben im Vulkan (%d)" % m.kolben)
	await _warte(m.GRUMMEL_S + 1.0)
	for i in 3:
		await _warte(1.0)
		await _sieht(wer[1], "main.local_player.set(\"global_position\", %s)" % var_to_str(m.wo(m.bahn(i)[0] + Vector3(0, 0.3, 0))))
	await _warte(1.0)
	_pruef(m.esser.has(wer[1]), "Ben hat gegessen %s" % [m.gegessen])
	_starten("cleo", "Cleo", 3)
	await _absturz_ben()
	var halt := func(): m.los = maxf(m.los, m.uhr - 12.0)   # das Laden dauert länger als der Regen: solange bleibt er liegen
	get_tree().process_frame.connect(halt)
	await _bis("Cleo ist da", func(): return _nr("Cleo") != 0 and pid.has(_nr("Cleo")), 200.0)
	get_tree().process_frame.disconnect(halt)
	var cleo := _nr("Cleo")
	await _warte(1.0)
	var s = await _sieht(cleo, "[fk.fern_popcorn.kolben, fk.fern_popcorn.saat, fk.fern_popcorn.gegessen, fk.fern_popcorn.uhr - fk.fern_popcorn.los, fk.fern_popcorn.los >= 0.0]")
	_pruef(s is Array and s[0] == m.kolben and s[1] == m.saat and s[2] == m.gegessen and s[4], "Cleo sieht denselben Regen: %s, Host %s seit %.1f s" % [s, [m.kolben, m.saat, m.gegessen], m.uhr - m.los])
	var ada_auch: bool = m.esser.has(wer[0])   # manche fallen neben den Korb, wo sie steht
	for i in m.ZAHL:
		if m.los >= 0.0 and not i in m.gegessen:
			await _sieht(cleo, "main.local_player.set(\"global_position\", %s)" % var_to_str(m.wo(m.bahn(i)[0] + Vector3(0, 0.3, 0))))
			await _bis("Cleo fängt Nummer %d" % i, func(): return i in m.gegessen or m.los < 0.0, 3.0)
	await _warte(0.5)
	_pruef(m.los < 0.0 and m.kolben == 0 and main._srv_buff(cleo, "hopser") and main._srv_buff(wer[0], "hopser") == ada_auch, "Cleo hat mitgegessen und hüpft, Ada %s" % ("auch" if ada_auch else "nicht"))
	for g in [wer[0], cleo]:
		s = await _sieht(g, "[fk.fern_popcorn.kolben, fk.fern_popcorn.los, fk.fern_popcorn.gegessen]")
		_pruef(s == [0, -1.0, []], "bei %s ist der Vulkan wieder hungrig: %s" % [main._pname(g), s])
	# Ben ist wieder da: heute gibt es bei Momo nichts mehr für ihn
	var ben: int = await _dazu("ben", "Ben", 2)
	_pruef(ben != 0 and main._pname(ben) == "Ben" and _heute(ben, fk.fern_mammut) == 1, "Ben ist wieder da und bekommt Momos Dank nicht zweimal")


func _schafe() -> void:
	var m: Node = fk.fern_schafe
	var ada := _nr("Ada")
	await _hin([ada], m, Vector3(0, 0, -7))
	await _warte(6.0)
	await _hin([_nr("Cleo")], m, Vector3(5, 0, -6))
	var s = await _sieht(_nr("Cleo"), "fk.fern_schafe.ort")
	var weit := 9.0
	if s is Array and s.size() == m.ZAHL:
		weit = range(m.ZAHL).map(func(i): return s[i].distance_to(m.ort[i])).max()
	_pruef(weit < 1.0, "Cleo sieht die Schafe da, wo der Host sie rechnet (%.2f m)" % weit)
	m._ist_drin(0)
	m._ist_drin(0)
	for i in [1, 2, 3]:
		m._ist_drin(i)
	await _warte(0.5)
	s = await _sieht(ada, "[fk.fern_schafe.alle_drin(), main.prog.fern.schafe]")
	_pruef(s == [true, main.prog.fern.schafe], "Ada sieht alle vier im Gehege: %s" % [s])


## Runde 215: Ada fordert die Vogelband heraus, Cleo steigt mit ein. Der Host spielt nicht mit, der Beste zählt, und wer geht, hält keinen auf
func _goldschnaebel() -> void:
	var m: Node = fk.vogelband
	var ada := _nr("Ada")
	var cleo := _nr("Cleo")
	main.prog.erase("vogelband")
	await _hin([ada, cleo], m, Vector3(0, 0, -5))
	los.rpc_id(ada, _weg(m), "req_tat", [1], Vector3.INF)
	await _warte(0.6)
	los.rpc_id(cleo, _weg(m), "req_tat", [2], Vector3.INF)
	await _bis("die erste Runde läuft", func(): return m.phase == "runde", 12.0)
	_pruef(m.spieler.size() == 2, "Ada und Cleo spielen gegen die Vögel: %s" % [m.spieler.keys()])
	for g in [ada, cleo]:
		var s = await _sieht(g, "[fk.vogelband.phase, fk.vogelband.saat, fk.vogelband.spieler.size(), fk.viersaiten.wer == fk.vogelband]")
		_pruef(s == ["runde", m.saat, 2, true], "%s sieht dieselbe Runde: %s, Host %d" % [main._pname(g), s, m.saat])
	await _tu([ada], _weg(m), "req_ergebnis", [0, m.noten(m.saat, 0)])
	await _tu([cleo], _weg(m), "req_ergebnis", [0, 1])
	m.t0 = Time.get_ticks_msec() - int(m.runde_ms(0)) - 10
	await _bis("Urteil", func(): return m.phase == "urteil", 5.0)
	var s = await _sieht(cleo, "[fk.vogelband.phase, fk.vogelband.gut, main.prog.get(\"vogelband\", {}).get(\"r\", 0)]")
	_pruef(m.gut and s == ["urteil", true, 1], "der Beste zählt, die Runde ist gewonnen: %s" % [s])
	await _tu([ada], _weg(m), "req_tat", [9])
	s = await _sieht(ada, "[fk.vogelband.spieler.size(), fk.viersaiten.wer == null]")
	_pruef(m.spieler.keys() == [cleo] and s == [1, true], "Ada hört auf, Cleo spielt weiter: %s" % [s])
	await _tu([cleo], _weg(m), "req_tat", [9])
	_pruef(m.phase == "" and m.spieler.is_empty(), "keiner mehr da, die Vögel haben Pause")
	main.prog.erase("vogelband")


# ---------------------------------------------------------------- Band. Der Host spielt nicht mit

func _band() -> void:
	var b: Node = fk.bandheld
	var weg_ := _weg(b)
	var ada := _nr("Ada")
	var ben := _nr("Ben")
	var cleo := _nr("Cleo")
	var spot: Vector3 = main.dorf.spot_pos() + Vector3(0, 0.3, 0)
	var wahl := _weg(fk.bandwahl)
	await _tu([ada, ben], weg_, "req_platz", [SATZ.FRITZ, 0, 3, false], spot)
	_pruef(b.wer.size() == 1, "zwei greifen zugleich nach der Gitarre, einer bekommt sie %s" % [b.wer])
	var erste: int = b.wer.keys()[0] if not b.wer.is_empty() else ada
	var zweite: int = ben if erste == ada else ada
	await _tu([zweite], weg_, "req_platz", [SATZ.TIKI, 0, -1, false])
	await _tu([cleo], weg_, "req_platz", [SATZ.BONGO, 0, -1, false], spot)
	_pruef(b.wer.size() == 3 and main.juke.playing, "drei spielen, der Host nicht: %s" % main.juke.title)
	# goldene Stelle: einer geht, bevor er etwas gemeldet hat
	var o: Array = b.BN.stellen(main.juke.lied.schlag)
	main.juke.start_ms = Time.get_ticks_msec() - int(o[0][0]) - 500
	b.lied_da[1] = main.juke.start_ms
	await _tu([erste, zweite], _weg(b.zauber), "req_stelle", [0, b.zauber.GETROFFEN])
	_pruef(b.zauber.n == 0, "zwei von drei sind fertig, die Stelle wartet auf Cleo")
	await _tu([cleo], weg_, "req_weg")
	_pruef(b.zauber.n == 1 and b.wer.size() == 2, "Cleo geht mitten im Lied, die Stelle zählt für die anderen (%d)" % b.zauber.n)
	# scheue Tiere
	var bd: Node = fk.banddschungel
	await _tu([erste, zweite], _weg(bd), "req_kommt", [bd.IGEL])
	await _tu([cleo], _weg(bd), "req_kommt", [bd.TIGER])
	_pruef(bd.da == [bd.IGEL] and bd.stuecke(main._pname(erste)) == [bd.IGEL] and bd.stuecke(main._pname(zweite)) == [bd.IGEL] and bd.stuecke("Cleo") == [], "der Igel kommt einmal, beide kennen ihn, Cleo nicht: %s %s" % [bd.da, main.prog.get("banddschungel")])
	# Cleo startet neu und kommt mitten im Lied dazu
	OS.kill(pid[cleo])
	await _bis("Host merkt, dass Cleo weg ist", func(): return main._player(cleo) == null, ABSTURZ_S)
	var lied: String = main.juke.title
	var halt := func():
		if main.juke.playing and main.juke.jetzt() > 40000:   # das Laden dauert länger als ein Lied
			b.verschieben(20000)
	get_tree().process_frame.connect(halt)
	cleo = await _dazu("cleo", "Cleo", 3)
	await _warte(1.0)
	get_tree().process_frame.disconnect(halt)
	for g in multiplayer.get_peers():   # die beiden anderen haben die angehaltene Uhr nicht mitbekommen
		b.takt.rpc_id(g, main.juke.title, main.juke.jetzt())
	await _warte(6.0)
	var s = await _sieht(cleo, "[fk.bandheld.wer, fk.banddschungel.da, fk.bandheld.zauber.n, main.juke.title, main.juke.playing, main.juke.jetzt()]")
	var soll := [b.wer, bd.da, b.zauber.n, lied, true]
	_pruef(s is Array and s.slice(0, 5) == soll and absi(s[5] - main.juke.jetzt()) < 400, "Cleo sieht Plätze, Tiere, Band-Zauber und hört dieselbe Stelle: %s, Host %s bei %d" % [s, soll, main.juke.jetzt()])
	# Lied vorbei: jeder meldet doppelt, gezählt wird einmal
	var geld: float = main.money
	var melde := [30, 30, 30, 5000, true]
	var kampf: Node = fk.bandkampf
	await _tu([erste], _weg(kampf), "req_modus", [kampf.GEGEN])
	_pruef(kampf.modus == kampf.ZUSAMMEN, "mitten im Lied schaltet keiner auf Gegeneinander um")
	kampf.stand.rpc(kampf.GEGEN, "")
	await _tu([erste, zweite], weg_, "req_ergebnis", melde)
	s = await _sieht(cleo, "[fk.bandkampf.urteil, fk.bandkampf.satz]")
	_pruef(kampf.urteil.size() == kampf.N and kampf.urteil.count(b.wer[erste][1]) + kampf.urteil.count(b.wer[zweite][1]) == kampf.N and s == [kampf.urteil, kampf.satz], "das Publikum hat entschieden, Cleo sieht dasselbe: %s" % [s])
	var einmal: float = main.money - geld
	await _tu([erste, zweite], weg_, "req_ergebnis", melde)
	_pruef(einmal > 0.0 and absf(main.money - geld - einmal) < 0.01 and b.bestenliste(lied).size() == 2, "das Trinkgeld kommt je Spieler einmal (%.1f), auf der Tafel stehen zwei" % einmal)
	# Aussuchen: der Host spielt nicht mit und wartet trotzdem, bis Ada oder Ben fertig ist
	main.stop_song.rpc()
	await _warte(0.5)
	await _tu([zweite], _weg(kampf), "req_modus", [kampf.ZUSAMMEN])
	_pruef(kampf.modus == kampf.ZUSAMMEN, "nach dem Lied schaltet einer um")
	await _tu([erste, zweite], wahl, "req", [fk.bandwahl.AUSSUCHEN, ""])
	_pruef(fk.bandwahl.sucht in [erste, zweite], "zwei wollen aussuchen, einer sucht")
	var sucht: int = fk.bandwahl.sucht
	await _warte(fk.bandwahl.FRIST + 2.0)
	_pruef(not main.juke.playing and fk.bandwahl.sucht == sucht, "nach zwölf Sekunden wartet die Band noch")
	if sucht == 0:
		return
	OS.kill(pid[sucht])
	await _bis("wer aussucht, stürzt ab: die Band spielt von selbst weiter", func(): return main.juke.playing and b.wer.size() == 1 and fk.bandwahl.sucht == 0, ABSTURZ_S + fk.bandwahl.FRIST)
	s = await _sieht(cleo, "[fk.bandheld.wer.size(), main.juke.title]")
	_pruef(s == [1, main.juke.title], "Cleo sieht das auch: %s" % [s])


## Der Host hört mitten im Lied auf
func _schluss() -> void:
	nach_dem_ende.rpc()
	await _warte(1.0)
	var n := multiplayer.get_peers().size()
	_nach_oben()
	main._show_menu("", true)
	await _neues_menue()
	_pruef(n == 2 and not main.in_game, "der Host ist im Menü")
	await _warte(25.0)


func _gast() -> void:
	hier_bin_ich.rpc_id(1, OS.get_process_id())
	var ich: String = main.my_name
	while not has_meta("ende"):
		await _warte(0.2)
	await _neues_menue()
	_pruef(not main.in_game and "aufgehört" in main.menu_status.text, "%s steht im Menü: %s" % [ich, main.menu_status.text])
	get_tree().quit()
