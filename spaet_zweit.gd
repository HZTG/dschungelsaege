extends Node
## Prüfung zu zweit: --host --port=7000 --spaetzwei startet selbst ein zweites Spiel auf Englisch, das mitten im Geschehen beitritt.
## Der Gast muss sehen, was schon läuft (Feuer, Steinbäume, Duell, Theater, Fackel, Radio, Mess-Stamm, Liederwünsche, Trick des Wächters).
## Danach machen beide zusammen weiter: Runen, Gürtel, Band, Zirkus, Turm, Skulptur, Kasimir (SPAETZWEI ...).

const FELS := 4711
const RUNEN := ["schatz", "wind", "gier", "blitz"]
const STUFEN := {"schmiede": 3, "muehle": 2, "garage": 5, "rucksack": 1}   # Update 225: so groß sind die Stationen, wenn der Gast kommt
var main: Node
var fk: Node
var fehler := []
var schritt := ""      # Gast: wo der Host gerade ist


func _ready() -> void:
	name = "SpaetZweit"
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pruef(gut: bool, was: String) -> void:
	print("SPAETZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


## Bis zu t Sekunden warten, bis es stimmt
func _bis(was: String, frage: Callable, t := 12.0) -> void:
	while t > 0.0 and not frage.call():
		await _warte(0.25)
		t -= 0.25
	_pruef(frage.call(), was)


@rpc("authority", "reliable")
func weiter(s: String, ort: Vector3) -> void:
	main.local_player.global_position = ort
	schritt = s


@rpc("any_peer", "reliable")
func gast_fertig(f: Array) -> void:
	fehler.append_array(f)
	set_meta("fertig", true)


## Update 225: Dorf und Stationen sehen beim Gast genauso gewachsen aus wie beim Host
@rpc("any_peer", "reliable")
func wuchs(dorf: int, da: Dictionary, was: String) -> void:
	_pruef(dorf == fk.dorfwuchs.steht_auf and da == fk.stationswuchs.da, "%s: Dorf %d/%d, Stationen %s/%s" % [was, dorf, fk.dorfwuchs.steht_auf, da, fk.stationswuchs.da])


func _lauf() -> void:
	if not "--host" in OS.get_cmdline_user_args():
		main.uhr_ab = 500.0  # als ginge die Uhr hier falsch
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(0.5)
	await _warte(5.0)
	fk = main.funktionen
	fk.orte_alle = true   # Festwiese und Kasimirs Tafel stehen sonst noch nicht
	if multiplayer.is_server():
		await _host()
		print("SPAETZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	else:
		multiplayer.server_disconnected.connect(get_tree().quit)   # sonst bleibt der Gast nach einem Fehler übrig
		await _gast()
		gast_fertig.rpc_id(1, fehler)
	await _warte(1.0)
	get_tree().quit()


func _hin(s: String, o: Vector3) -> void:
	main.local_player.global_position = o
	weiter.rpc(s, o + Vector3(0.5, 0, 0.5))
	await _warte(1.0)


## Alles, was der Gast beim Beitreten vorfinden soll. Jedes Bild neu, damit nichts vorher abläuft
func _halten(log_id: int) -> void:
	main.local_player.global_position = fk.duell.node.global_position + Vector3(0, 0.3, -2)   # sonst gelten Duell und Messung als verlassen
	if fk.duell.phase == "":
		fk.duell.stand_fx("warte", "hacken", 1, 0, "Lena", "wer traut sich?")
	if not fk.messen.logs.has(log_id):
		fk.messen.neu_fx(log_id, main.local_player.global_position, 0.0, main.local_player.global_position, 6.0, 0.4, 2)
	if int(fk.messen.logs[log_id].messer) == 0:
		fk.messen.haken_fx(log_id, 1, 1)
	fk.duell.warte = 40.0
	main.waechter.trick.t = 0.0
	fk.affentheater.gong_cd = 20.0
	fk.waldradio.zeilen = ["Hier ist Radio Wald!", "Zwei", "Drei", "Vier"]
	fk.waldradio.zeile = 1
	fk.waldradio.rest = 60.0
	fk.messen.logs[log_id].t = 0.0
	fk.messen.logs[log_id].mt = 0.0


func _host() -> void:
	main.unlocked_zone = 15
	main.day_time = 0.4
	await _bis("Duellplatz steht", func(): return fk.duell.node.global_position.y > -5.0, 60.0)
	main.wood_store = 100
	main.money = 1.0e6
	main.prog["st_lvl"] = STUFEN.duplicate()
	main.prog["gebaut"] = {}
	for k in main.baustellen.BAU.keys().slice(0, 17):
		main.prog.gebaut[k] = true
	main.cfg.rune_ord = RUNEN
	main._give(1, "melone", 1)
	main.campleben.teil("Feierabend").sitz_fx.rpc(1, 2)
	main.wz2.stein_fx(1, 0.0, true)
	main.wz2.s_hp[1] = 0.0
	main.wz2.s_hp[2] = 7.0
	main.welt6.hacke.tot[FELS] = true
	fk.affentheater.los([["schlaf", "Lena", 0]])
	fk.buff(1, "fackel", 600.0)
	fk.harzkueche.fackel_fx(1, 600.0)
	main.song_queue = [{"t": "Testlied", "n": PackedInt32Array(), "by": "Lena"}]
	main.waechter.trick.erzwungen = ["wolke"]  # Update 199: mitten im Trick eines Wächters
	main.waechter.trick.start(main._spawn_random_special("waechter", main.waechter.waechter_pos(4)))
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--spaetzwei", "--englisch"])
	var t := 0.0
	while multiplayer.get_peers().is_empty() and t < 240.0:
		_halten(77)
		await get_tree().process_frame
		t += get_process_delta_time()
	if multiplayer.get_peers().is_empty():
		_pruef(false, "kein Gast")
		return
	var gast: int = multiplayer.get_peers()[0]
	while not has_meta("da") and t < 300.0:
		_halten(77)
		await get_tree().process_frame
		t += get_process_delta_time()
	_pruef(has_meta("da"), "Gast hat nachgesehen")
	main.prog.st_lvl["muehle"] = 4   # und wenn etwas wächst, während beide da sind
	main.sync_prog.rpc(main.prog)
	main.song_queue.clear()
	fk.duell.stand_fx.rpc("", "hacken", 0, 0, "", "")
	await _bis("Runen des Gastes", func(): return main.rune_reihe(gast) == ["wind", "blitz", "gier", "schatz"])
	main._give(gast, "kokos", 1)
	await _bis("Kokosnuss am Gürtel des Gastes", func(): return "kokos" in fk.main.rucksack3d.am_guertel.get(gast, []))
	# Band: der Erste übt, der Zweite übt mit
	main.prog["bandpause"] = false
	await _hin("band", main.dorf.spot_pos() + Vector3(0, 0.3, 0))
	_pruef(fk.bandheld.platz_geben(1, fk.bandheld.SATZ.FRITZ, 0, -1, true) and fk.bandheld.uebt == 1, "Host übt an der Bahn")
	await _bis("Gast steht an der zweiten Bahn", func(): return fk.bandheld.wer.has(gast))
	await _warte(2.0)
	fk.bandheld.weg(1)
	fk.bandheld.weg(gast)
	# Zirkus
	fk.festwiese.zwang = "zirkus"
	await _hin("zirkus", fk.festwiese.welt(Vector3(0, 0.3, 0)))
	fk.festwiese.zirkus.los_fx.rpc(1, "Lena", 0)
	await _bis("Gast klatscht", func(): return fk.festwiese.zirkus.klatscht.has(gast))
	fk.festwiese.zirkus.ende_fx.rpc(-1.0)
	# Dosenwerfen
	var st: RefCounted = main.spiel.stand
	await _hin("dosen", main.station_pos.rad + Vector3(0, 0.3, 2.5))
	st.zug(st.DOSEN, 1, Vector2.ZERO)
	await _bis("Gast stellt sich an", func(): return gast in st.warten[st.DOSEN])
	st._ende(st.DOSEN)
	_pruef(st.warten[st.DOSEN].is_empty(), "Gast ist als Nächster dran")
	# Skulptur
	var park: Node = main.bauwerk.park
	main.prog.erase("park")
	_pruef(park.starten(1, "Pilz", false), "Host fängt eine Figur an")
	await _hin("park", park.node.global_transform * (park.BOCK + Vector3(0.6, 0.3, -1.4)))
	await _bis("Gast schnitzt mit", func(): return float(park.pd().bock.get("hp", 0.0)) > 0.02)
	park.req_pause()
	_pruef(int(park.pd().bock.peer) == gast, "Gast macht allein weiter")
	# Kasimir
	fk.kasduell.zwang = "faellen"
	await _hin("kasimir", fk.kasduell.node.global_position + Vector3(0, 0.3, -2))
	fk.kasduell._stand("da", "faellen")
	await _bis("Nein vom Gast", func(): return fk.kasduell.nein.has(gast))
	await _warte(1.0)
	_pruef(fk.kasduell.phase == "da", "Kasimir bleibt nach einem Nein")
	fk.kasduell.nein_t = 0.0
	await _bis("Kasimir geht, wenn keiner Ja sagt", func(): return fk.kasduell.phase == "heim", 4.0)
	fk.kasduell._stand("da", "faellen")
	fk.kasduell._nein(1)
	weiter.rpc("ja", main.local_player.global_position)
	await _bis("Ein Ja zählt mehr als ein Nein", func(): return fk.kasduell.phase == "lauf" and fk.kasduell.nein.is_empty())
	# Runde 209: Lohn vom Ziel für heute kommt sofort und bei beiden an, das Geld nur einmal
	main.prog["heute"] = {"d": fk.rueckkehr.tag_nr(), "ziele": [["holz", 5, 0], ["affen", 5, 0], ["special", 1, 0], ["lied", 9, 0]], "n": {"holz": 5.0, "affen": 5.0, "special": 1.0}, "da": []}
	var geld: float = main.money
	fk.rueckkehr._auszahlen()
	fk.rueckkehr._auszahlen()
	_pruef(is_equal_approx(main.money - geld, fk.rueckkehr.lohn() * 3.0), "Tageslohn genau einmal")
	weiter.rpc("ende", main.local_player.global_position)
	await _bis("Gast hat alles gesehen", func(): return has_meta("fertig"), 30.0)


@rpc("any_peer", "reliable")
func gast_da() -> void:
	set_meta("da", true)


func _auf(s: String) -> void:
	var t := 60.0
	while schritt != s and t > 0.0:
		await _warte(0.25)
		t -= 0.25
	_pruef(schritt == s, "Schritt " + s)
	await _warte(1.0)


func _gast() -> void:
	_pruef(fk.stationswuchs.da.get("schmiede") == 3 and fk.stationswuchs.da.get("garage") == 5, "225 Stationen stehen gewachsen da")
	wuchs.rpc_id(1, fk.dorfwuchs.steht_auf, fk.stationswuchs.da, "225 beim Beitreten")
	_pruef(main.campleben.teil("Feierabend").sitz == {1: 2}, "14 Freund sitzt am Feuer %s" % main.campleben.teil("Feierabend").sitz)
	_pruef(main.wz2.s_tot[1] and not main.wz2.steine[1].node.visible and not main.wz2.s_tot[2] and main.wz2.steine[2].hp == 7.0, "15 Steinbaum ist zerbrochen")
	_pruef(main.welt6.hacke.tot.has(FELS), "15 Erzfels ist zerbrochen")
	_pruef(fk.duell.phase == "warte" and fk.duell.namen[0] == "Lena" and fk.duell.art == "hacken", "16 Duell wartet")
	_pruef(fk.affentheater.stueck.size() == 1 and Time.get_ticks_msec() * 0.001 - fk.affentheater.t0 > 1.0, "17 Theater läuft")
	_pruef(fk.harzkueche.fackeln.has(1), "18 Fackel des Freundes brennt")
	_pruef(fk.waldradio.zeilen.size() == 4, "19 Radio läuft %s" % [fk.waldradio.zeilen])
	_pruef(fk.messen.logs.has(77) and int(fk.messen.logs[77].messer) == 1, "20 Mess-Stamm mit Maßband")
	_pruef(main.queue_view == [["Testlied", "Lena"]], "21 Liederwünsche %s" % [main.queue_view])
	var tk: Node = main.waechter.trick
	_pruef(main.waechter.schild_an and tk.art == "wolke" and tk.n == tk.schritte and main.specials.has(tk.id), "22 Trick des Wächters"  + " %s %d" % [tk.art, tk.n])
	_pruef(absf(main.uhr_ab) < 5.0, "24 Uhr des Gastgebers %.1f" % main.uhr_ab)
	_pruef(main.rune_reihe(1) == RUNEN, "25 Runen des Gastgebers %s" % [main.rune_reihe(1)])
	_pruef("melone" in main.rucksack3d.am_guertel.get(1, []), "26 Melone am Gürtel des Gastgebers")
	# 23: der Host schickt Deutsch, hier steht alles auf Englisch
	for s in ["Mia hat etwas für alle gekauft: %s!" % fk.wuensche.eintrag("krabbe")[0], "Fertig gebaut: %s!" % main.baustellen.titel("st:schmiede"),
			"Mia hat etwas entdeckt: %s! +5 Geld" % main.draussen.spaet.DINGE[3][1],
			"Dafür braucht ihr 6 Scheite. Ihr habt 2. Fäll Bäume hier auf der Insel.", "Das gehört Mia. Nur der Besitzer oder der Gastgeber kann es einpacken.",
			"In dieser Runde gilt: %s." % ", ".join(main.draussen.insel.runde.REGELN.values().map(func(r): return r[0]))]:
		var e: String = tr(s)
		_pruef(e != s and not RegEx.create_from_string("[äöüßÄÖÜ]|\\b(?:hat|ist|der|die|das|für|und)\\b").search(e), "23 %s -> %s" % [s, e])
	main.cfg.rune_ord = ["wind", "blitz", "gier", "schatz"]
	main.juwelen.reihe.rpc(main.cfg.rune_ord)
	gast_da.rpc_id(1)
	await _bis("225 Mühle wächst beim Gast mit", func(): return fk.stationswuchs.da.get("muehle") == 4)
	await _warte(1.5)   # der Host schaut selbst nur jede halbe Sekunde nach
	wuchs.rpc_id(1, fk.dorfwuchs.steht_auf, fk.stationswuchs.da, "225 danach")
	await _auf("band")
	await _warte(1.0)
	fk.bandheld.req_platz.rpc_id(1, fk.bandheld.SATZ.RONNY, 0, -1, false)
	await _bis("28 Gast übt mit", func(): return fk.bandheld.ueb_freund != "")
	await _auf("zirkus")
	await _bis("29 Auftritt läuft", func(): return not fk.festwiese.zirkus.kuer.is_empty())
	fk.festwiese.zirkus.req_klatschen.rpc_id(1)
	await _auf("dosen")
	await _warte(1.0)
	main.spiel.req_stand.rpc_id(1, 0, Vector2.ZERO)
	await _auf("park")
	var park: Node = main.bauwerk.park
	park.req_start.rpc_id(1, "Baer")
	await _bis("31 Gast steht mit am Bock", func(): return int(main.prog.get("park", {}).get("bock", {}).get("peer2", 0)) == main._my_id())
	for i in 3:
		await _warte(0.5)
		park.req_hilfe.rpc_id(1, 0.05, 0.0)
	await _auf("kasimir")
	await _bis("32 Kasimir wartet", func(): return fk.kasduell.phase == "da")
	fk.kasduell.req_antwort.rpc_id(1, false)
	await _auf("ja")
	fk.kasduell.req_antwort.rpc_id(1, true)
	var gold := int(main.my_inv.get("gold", 0))
	await _auf("ende")
	_pruef(fk.rueckkehr.fertige() == 3 and int(main.my_inv.get("gold", 0)) == gold + 1, "33 Ziel für heute bezahlt, eine Goldene Frucht %d -> %d" % [gold, int(main.my_inv.get("gold", 0))])
