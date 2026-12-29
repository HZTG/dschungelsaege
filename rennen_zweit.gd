extends "res://tier_zweit.gd"
## Prüfung zu zweit, Runde 215 Kullertal: --host --port=7000 --rennenzwei startet selbst ein zweites Spiel mit eigenem Datenordner.
## Beide spielen Limbo, Stille Post, Malen, das Kuh-Kostüm und ein Rennen, ziehen dem Yeti die Socke an und trösten die Affen vom Ufo.
## Gemessen wird, wie weit der fremde Wagen vom echten entfernt gezeigt wird und wie sehr er ruckelt.

var gast := {}                 # Host: letzter Stand vom Gast
var melde_t := 0.0
var abstand: Array = []        # Meter zwischen echtem und gezeigtem Wagen
var ruck: Array = []           # Sprung je Bild gegenüber gleichmäßiger Fahrt
var alt_weg := -1.0
var alt_tempo := -1.0


func _ready() -> void:
	name = "RennenZweit"
	_lauf.call_deferred()


func _pruef(gut: bool, was: String) -> void:
	print("RENNENZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _nr(s: int) -> int:
	return fk.seifenkiste.nummer(s)


@rpc("any_peer", "reliable")
func gast_stand(s: Dictionary) -> void:
	gast = s


## Der Gast sagt, wo sein Wagen wirklich ist
@rpc("any_peer", "unreliable")
func echt(m: float) -> void:
	var i := _nr(multiplayer.get_remote_sender_id())
	if i >= 0 and i < fk.seifenkiste.wagen.size() and m > 15.0:
		abstand.append(absf(fk.seifenkiste.wagen[i].weg() - m))


## Beide spielen von allein mit
func _process(delta: float) -> void:
	if fk == null or main.local_player == null:
		return
	var ich: int = main._my_id()
	var li: Node = fk.limbo
	if li.phase == "faellt" and li.bin_dabei() and li.node:
		var h: float = li.hoehe(li.uhr, int(li.d[1]), li.dauer())
		main.local_player.global_position = li.welt(Vector3(0, 0.1, -1.0 if h > (0.7 if ich == 1 else 0.9) else 1.0))
		li._messen(h)
	var sp: Node = fk.stillepost
	if sp.phase == "dran" and not sp.fertig and not sp.hoert_noch():
		sp.waehlen(randi() % 4)
	var ku: Node = fk.kostuem
	if ku.phase == "lauf" and ku.bin_dabei() and ku.uhr > 3.6 and ku.mein_tritt < 0.0 and ku.uhr - ku.schritt_t > 0.12:
		ku.mein_tritt = ku.uhr
		ku.treten(ku.fuss)
	var sk: Node = fk.seifenkiste
	sk.alleine = true
	if sk.phase == "rennen" and sk.uhr > 1.0 and sk.wagen.size() == sk.d[1].size():
		if not multiplayer.is_server():
			var m = sk.meiner()
			if m and m.zeit < 0.0:
				echt.rpc_id(1, m.weg())
		else:
			for i in sk.wagen.size():
				if sk.d[1][i][0] > 1:
					var w: float = sk.wagen[i].weg()
					var tempo := (w - alt_weg) / delta
					if alt_tempo > 0.0 and w > 30.0 and w < 280.0:
						ruck.append(absf(tempo - alt_tempo) * delta)
					alt_tempo = tempo
					alt_weg = w
	melde_t -= delta
	if not multiplayer.is_server() and melde_t <= 0.0:
		melde_t = 0.25
		gast_stand.rpc_id(1, {"ph": [li.phase, sp.phase, fk.saegemalen.phase, ku.phase, sk.phase, fk.ufo.phase], "kuller": hash(str(main.prog.get("kuller", {}))), "bild": hash(fk.saegemalen.feld_), "yeti": [fk.yeti.traeger, fk.yeti.gezogen, fk.yeti.warm()], "affen": main.monkeys.filter(func(m): return m.node.visible).size(), "gut": fk.ufo.gut.size(), "tal": fk.kullertal.tal != null, "s": ku.s_, "wagen": sk.wagen.size()})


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
	_pruef(await _bis(func(): return fk.kullertal.node.visible and fk.yeti.node.visible, 60.0), "Fass und Yeti stehen im Wald")
	fk.kullertal._errichten()
	main.local_player.global_position = fk.kullertal.M + Vector3(1, 0.3, 28)
	var alt := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", ProjectSettings.globalize_path("user://") + "gast")
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=" + str(main.PORT), "--rennenzwei"])
	OS.set_environment("XDG_DATA_HOME", alt)
	_pruef(await _bis(func(): return gast.get("tal", false), 240.0), "Gast ist im Tal")
	await _warte(2.0)
	await _spiele()
	await _rennen()
	await _wald()
	print("RENNENZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	ende.rpc()
	await _warte(1.5)
	get_tree().quit()


@rpc("authority", "reliable")
func ende() -> void:
	set_meta("ende", true)


@rpc("authority", "reliable")
func fahr_allein() -> void:
	main.local_player.global_position = fk.seifenkiste.welt(Vector3(0, 0.3, -3.0))
	await _warte(0.6)
	fk.seifenkiste.req_los.rpc_id(1, 0)


## Der Gast macht überall mit, wo gewartet wird
func _gast() -> void:
	fk.kullertal._errichten()
	main.local_player.global_position = fk.kullertal.M + Vector3(-1, 0.3, 28)
	while not has_meta("ende") and not multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		await _warte(0.3)
		for m in [fk.limbo, fk.stillepost, fk.saegemalen, fk.kostuem, fk.seifenkiste]:
			if m.phase == "warte" and not m.bin_dabei():
				main.local_player.global_position = m.welt(Vector3(1.5, 0.3, -3.0))
				m.req_dazu.rpc_id(1)
		var ma: Node = fk.saegemalen
		if ma.phase == "malt" and ma.d[1].size() == 6:
			if ma.ich_male():
				var a := PackedByteArray([1 + randi() % 6, randi() % 40, randi() % 30, randi() % 40, randi() % 30])
				ma._streuen(a)
				ma.req_strich.rpc_id(1, a)
			elif ma.sperre <= 0.0 and ma.getippt < 0:
				ma.raten(randi() % 6)
		if fk.yeti.gezogen > 0 and fk.yeti.traeger == 0 and not fk.yeti.warm():
			main.local_player.global_position = fk.yeti.socken_ort() + Vector3(1, 0.3, 0)
			fk.yeti.req_socke.rpc_id(1)
		if fk.yeti.traeger == main._my_id():
			main.local_player.global_position = fk.yeti.wo(Vector3(0, 0.3, -5))
			await _warte(0.6)
			fk.yeti.will(1)
		if fk.ufo.phase == "bringt" and fk.ufo.uhr > 9.0 and fk.ufo.gut.size() < 5:
			main.local_player.global_position = fk.ufo.pos + Vector3(2, 0.3, 0)
			await _warte(0.4)
			fk.ufo.req_trost.rpc_id(1, fk.ufo.gut.size())
	get_tree().quit()


func _hin_zu(m: Node) -> void:
	main.local_player.global_position = m.welt(Vector3(-1.5, 0.3, -3.0))
	await _warte(0.4)


func _gleich(was: String) -> void:
	_pruef(await _bis(func(): return gast.get("kuller") == hash(str(main.prog.get("kuller", {}))), 5.0), "%s: beide haben denselben Stand" % was)


func _spiele() -> void:
	var li: Node = fk.limbo
	await _hin_zu(li)
	li.req_dazu()
	_pruef(await _bis(func(): return li.phase == "faellt" and li.spieler.size() == 2, 25.0), "Limbo zu zweit")
	_pruef(await _bis(func(): return li.phase == "ende", 60.0), "Limbo ist zu Ende")
	var namen_: Array = li.d[2].map(func(e): return e[0]) if li.phase == "ende" else []
	_pruef(li.spieler.all(func(s): return main._pname(s) in namen_), "beide kamen durch: %s" % [li.d])
	await _bis(func(): return li.phase == "", 12.0)
	await _gleich("Limbo")
	var sp: Node = fk.stillepost
	await _hin_zu(sp)
	sp.req_dazu()
	_pruef(await _bis(func(): return sp.phase == "dran" and sp.spieler.size() == 2, 25.0), "Stille Post zu zweit")
	_pruef(await _bis(func(): return sp.phase == "ende", 120.0), "der Satz ist durch das Rohr")
	_pruef(fk.postschild.weiss() != null, "er steht auf dem Schild: %s" % [sp.text(main.prog.get("kuller", {}).get("satz", [0, [0, 0, 0, 0]])[1])])
	await _gleich("Stille Post")
	sp.setze("", [], [])
	var ma: Node = fk.saegemalen
	await _hin_zu(ma)
	ma.req_dazu()
	_pruef(await _bis(func(): return ma.phase == "malt" and ma.spieler.size() == 2, 25.0), "Malen zu zweit")
	var gemalt := 0
	var gleich := 0
	var s := 200.0
	while s > 0.0 and ma.phase != "ende" and gemalt < 3:
		await _warte(0.4)
		s -= 0.4
		if ma.phase == "malt" and ma.ich_male():
			var a := PackedByteArray([1 + randi() % 6, randi() % 40, randi() % 30, randi() % 40, randi() % 30])
			ma._streuen(a)
			ma.req_strich(a)
		elif ma.phase == "malt" and ma.getippt < 0 and ma.uhr > 6.0:
			ma.req_rat(ma.wort)
		if ma.phase == "zeigt":
			await _warte(1.0)
			gemalt += 1
			gleich += int(gast.get("bild") == hash(ma.feld_))
			await _bis(func(): return ma.phase != "zeigt", 8.0)
	_pruef(gemalt == 3 and gleich == 3, "drei Bilder, bei beiden Punkt für Punkt gleich (%d von %d)" % [gleich, gemalt])
	await _gleich("Malen")
	ma.setze("", [], [])
	var ku: Node = fk.kostuem
	await _hin_zu(ku)
	ku.req_dazu()
	_pruef(await _bis(func(): return ku.phase == "lauf" and ku.spieler.size() == 2, 25.0), "zu zweit in der Kuh")
	_pruef(await _bis(func(): return ku.phase == "ende", 90.0), "Knut ist am Ziel, längste Reihe %d Schritte" % ku.best)
	_pruef(await _bis(func(): return absf(float(gast.get("s", 0.0)) - ku.s_) < 0.01, 3.0), "Knut steht bei beiden gleich")
	await _gleich("Kuh")
	ku.setze("", [], [])


func _rennen() -> void:
	var sk: Node = fk.seifenkiste
	await _hin_zu(sk)
	main.wood_store += 60.0
	for k in 3:
		sk.req_teil(1, 1)
		await _warte(0.2)
	_pruef(sk.hat_teil(1, 1) and sk.mein_wagen()[1] == 1, "Fahrrad-Räder aus Holz gebaut")
	sk.req_los(0)
	_pruef(await _bis(func(): return sk.phase == "rennen" and sk.spieler.size() == 2, 25.0) and sk.d[1].size() == 4, "Rennen: zwei Leute und zwei Affen")
	_pruef(await _bis(func(): return int(gast.get("wagen", 0)) == 4, 5.0), "Gast sieht vier Wagen")
	_pruef(await _bis(func(): return sk.phase == "ende", 170.0), "alle im Ziel")
	var l: Array = sk.d[1] if sk.phase == "ende" else []
	print("RENNENZWEI Ergebnis %s" % [l])
	_pruef(l.filter(func(e): return e[0] > 0 and e[2] > 25.0).size() == 2, "beide haben eine Zeit")
	abstand.sort()
	ruck.sort()
	if abstand.size() > 50 and ruck.size() > 50:
		print("RENNENZWEI Messung: fremder Wagen im Mittel %.2f m neben dem echten, 95 von 100 Mal unter %.2f m, Ruckeln je Bild 95 von 100 Mal unter %.3f m, höchstens %.2f m (%d und %d Werte)" % [abstand[abstand.size() / 2], abstand[int(abstand.size() * 0.95)], ruck[int(ruck.size() * 0.95)], ruck[-1], abstand.size(), ruck.size()])
	_pruef(abstand.size() > 50 and abstand[int(abstand.size() * 0.95)] < 3.0, "der fremde Wagen fährt nah am echten")
	_pruef(main.prog.kuller.get("zeit", {}).size() == 2 and main.prog.kuller.get("geist", {}).size() == 2, "zwei Bestzeiten und zwei Geister gespeichert")
	await _gleich("Rennen")
	sk.setze("", [], [])
	await _warte(0.5)
	await _hin_zu(sk)
	sk.req_los(1)
	_pruef(sk.phase == "rennen" and sk.geister.size() >= 2 and sk.d[1].size() == 1, "Zeitfahrt gegen %d Geister" % sk.geister.size())
	await _warte(6.0)
	_pruef(sk.meiner() != null and sk.meiner().s > 10.0 and sk.geister[-1].w.weg() >= 0.0, "Zeitfahrt läuft")
	sk.raus()
	_pruef(await _bis(func(): return sk.phase == "" and sk.wagen.is_empty(), 5.0), "Aussteigen mittendrin")
	# der Host steht im Wald, der Gast fährt trotzdem gegen die Affen
	main.local_player.global_position = fk.yeti.wo(Vector3(0, 0.3, -5))
	await _warte(1.0)
	fahr_allein.rpc()
	_pruef(await _bis(func(): return sk.phase == "rennen", 10.0) and sk.node == null, "Gast startet, der Host ist im Wald")
	_pruef(await _bis(func(): return sk.phase == "ende", 170.0) and sk.d[1].size() == 4 and sk.d[1].all(func(e): return e[2] > 25.0 or e[2] < 0.0) and sk.d[1].filter(func(e): return e[2] > 0.0).size() >= 2, "alle kommen an: %s" % [sk.d])


func _wald() -> void:
	var ye: Node = fk.yeti
	main.local_player.global_position = ye.wo(Vector3(0, 0.3, -5))
	_pruef(await _bis(func(): return ye.entdeckt() and ye.x("st") == ye.tag(), 20.0), "Yeti gefunden, Socke liegt %.0f m weiter" % ye.socken_ort().distance_to(main._flat(ye.node.position)))
	main.local_player.global_position = ye.socken_ort() + Vector3(-1, 0.3, 0)
	await _warte(0.5)
	ye.req_socke()
	_pruef(await _bis(func(): return ye.warm(), 40.0), "Gast zieht, trägt und zieht dem Yeti die Socke an")
	_pruef(await _bis(func(): return gast.get("yeti", [0, 0, false])[2], 5.0), "beim Gast hat er auch warme Füße")
	var u: Node = fk.ufo
	main.day_time = 0.45
	main.world_event = ""
	_pruef(u.start(), "Ufo findet einen Platz")
	_pruef(await _bis(func(): return gast.get("ph", ["", "", "", "", "", ""])[5] == "weg", 30.0) and int(gast.get("affen", 1)) == 0, "beim Gast sind alle Affen weg")
	u.lage.rpc("weg", u.pos, [], u.WEG_S - 1.0)
	_pruef(await _bis(func(): return u.phase == "bringt", 10.0), "Ufo kommt zurück")
	_pruef(await _bis(func(): return u.gut.size() == 5, 40.0) and int(main.prog.get("ufo", {}).get("n", 0)) == 1, "Gast tröstet alle fünf, Andenken da")
	_pruef(await _bis(func(): return int(gast.get("affen", 0)) > 40, 10.0), "die Affen sind wieder im Wald")
