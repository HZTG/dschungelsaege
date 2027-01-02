extends "res://alle_zweit.gd"
## Prüfung zu viert, wenn es nicht glatt läuft: --host --port=7000 --sonderzwei startet selbst Ada, Ben und Cleo.
## Alle drücken zugleich auf dasselbe, zwei stürzen mit vollen Händen ab, Ada kommt mitten hinein zurück, der Gastgeber hört auf und macht wieder auf (SONDERZWEI ...).
## Neue Fälle: der Host lässt einen Gast mit _tu etwas tun und fragt ihn mit _sieht, was er sieht.

const GAESTE := {"Ada": 1, "Ben": 2, "Cleo": 3}
const ABSTURZ_S := 12.0        # so lange darf es dauern, bis der Host einen Absturz merkt (netzwelt.STILL_WEG)
const KB_MAX := 60.0           # Kilobyte je Sekunde und Gast, die der Host höchstens senden darf

var fk: Node
var pid := {}                  # Host: Nummer -> Programm-Nummer
var antwort := {}              # Host: Nummer -> letzte Antwort
var laufen := false            # Gast: im Kreis gehen, damit es etwas zu senden gibt


func _init() -> void:
	lauf = "sonderzwei"


func _process(_d: float) -> void:
	if laufen and is_instance_valid(main) and main.local_player:
		var w := Time.get_ticks_msec() * 0.001 + rolle * 2.0
		main.local_player.global_position = main._flat(main.CENTER) + Vector3(cos(w), 0.02, sin(w)) * 9.0


# ---------------------------------------------------------------- Fernbedienung

@rpc("any_peer", "reliable")
func hier_bin_ich(p: int) -> void:
	pid[multiplayer.get_remote_sender_id()] = p


@rpc("any_peer", "reliable")
func meine_antwort(w: Variant) -> void:
	antwort[multiplayer.get_remote_sender_id()] = w


@rpc("authority", "reliable")
func auftrag(text: String) -> void:
	meine_antwort.rpc_id(1, _rechne(text))


func _rechne(text: String) -> Variant:
	var e := Expression.new()
	if e.parse(text, ["main", "fk", "ich"]) != OK:
		return "KAPUTT " + e.get_error_text()
	var w = e.execute([main, main.funktionen, main._my_id()], self, false)
	return "FEHLER " + e.get_error_text() if e.has_execute_failed() else (null if w is Object else w)


## Host: Was sieht dieser Gast? text ist ein Ausdruck mit main, fk und ich
func _sieht(gast: int, text: String) -> Variant:
	antwort.erase(gast)
	auftrag.rpc_id(gast, text)
	var t := 10.0
	while not antwort.has(gast) and t > 0.0:
		await _warte(0.05)
		t -= 0.05
	return antwort.get(gast, "KEINE ANTWORT")


## Host: diese Gäste rufen dasselbe im selben Moment beim Host auf, davor stehen sie bei ort
@rpc("authority", "call_local", "reliable")
func los(pfad: String, methode: String, args: Array, ort: Vector3) -> void:
	if ort.is_finite():
		main.local_player.global_position = ort
		main.local_player.velocity = Vector3.ZERO
		await _warte(0.8)
	(main if pfad == "" else main.get_node(pfad)).rpc_id.callv([1, methode] + args)


func _tu(wer: Array, pfad: String, methode: String, args := [], ort := Vector3.INF) -> void:
	for g in wer:
		if g == 1:
			los(pfad, methode, args, ort)
		else:
			los.rpc_id(g, pfad, methode, args, ort)
	await _warte(2.0 if ort.is_finite() else 1.0)


## Wer Netz-Aufrufe hat, muss auf jedem Rechner gleich heißen, sonst kommen sie nie an
func netz_orte() -> Array:
	var l := []
	for n in main.find_children("*", "", true, false):
		var s: Script = n.get_script()
		while s:
			if "\n@rpc" in s.source_code:
				l.append(str(main.get_path_to(n)))
				break
			s = s.get_base_script()
	l.sort()
	return l


func _gleiche_orte(gast: int) -> void:
	var meine := netz_orte()
	var seine = await _sieht(gast, "netz_orte()")
	_pruef(seine is Array and seine == meine, "%d Netz-Orte heißen bei %s genauso. Nur hier: %s, nur dort: %s" % [meine.size(), main._pname(gast),
		meine.filter(func(x): return not x in seine) if seine is Array else [], seine.filter(func(x): return not x in meine) if seine is Array else seine])


func _nr(name_: String) -> int:
	for p in main.players_node.get_children():
		if p.peer_id != 1 and p.bekannt() and main._pname(p.peer_id) == name_:
			return p.peer_id
	return 0


# ---------------------------------------------------------------- Host

func _host() -> void:
	fk = main.funktionen
	fk.orte_alle = true
	main.unlocked_zone = 15
	for k in main.baustellen.BAU:
		main.prog.get_or_add("gebaut", {})[k] = 1
	main.day_time = 0.4
	main._send_team(0, "")
	for n in GAESTE:
		_starten(n.to_lower(), n, GAESTE[n])
	await _bis("alle drei Gäste sind da", func(): return GAESTE.keys().all(func(n): return _nr(n) != 0) and pid.size() == 3, 240.0)
	if pid.size() < 3:
		return
	await _warte(6.0)
	await _gleichzeitig()
	await _haeuser()
	await _leitung()
	await _absturz()
	await _wieder_da()
	await _feierabend()


## Vier drücken im selben Moment
func _gleichzeitig() -> void:
	var alle := [1] + Array(multiplayer.get_peers())
	for kauf in [["req_upg", "taschen", func(): return main.u("taschen"), func(): return main.upg_price("taschen")],
			["req_buy", "bag", func(): return main.bag_level, func(): return main.bag_price()]]:
		var vor: int = kauf[2].call()
		main.money = kauf[3].call() * 1.2
		await _tu(alle, "", kauf[0], [kauf[1]])
		_pruef(kauf[2].call() == vor + 1 and main.money >= 0.0, "vier kaufen zugleich %s, das Geld reicht für einmal: Stufe %d auf %d, Geld %.1f" % [kauf[1], vor, kauf[2].call(), main.money])
	for g in alle.slice(1):
		var z = await _sieht(g, "[main.money, main.bag_level, main.unlocked_zone]")
		_pruef(z is Array and absf(z[0] - main.money) < 1.0 and z[1] == main.bag_level and z[2] == 15, "%s sieht Geld, Rucksack und Zone des Gastgebers: %s" % [main._pname(g), z])
	var ort: Vector3 = main._flat(main.CENTER) + Vector3(6, 0.3, 8)
	var hat := func() -> int: return alle.reduce(func(s, g): return s + int(main.inv.get(g, {}).get("kokos", 0)), 0)
	var kokos: int = hat.call()
	var id: int = main.next_drop_id
	main._server_spawn_drop(ort, "kokos", 0)
	await _tu(alle, "", "req_pickup", [id], ort)
	_pruef(hat.call() == kokos + 1 and not main.drops.has(id), "vier greifen nach einer Kokosnuss, es gibt sie einmal (%d)" % (hat.call() - kokos))
	var fa: Node = main.campleben.teil("Feierabend")
	main.day_time = 0.93   # Feierabend ist erst abends
	await _tu(alle, str(main.get_path_to(fa)), "req_sitzen", [0], fa.sitz_pos(0) + Vector3(0, 0.3, 0.4))
	_pruef(fa.sitz.values().count(0) == 1, "vier wollen denselben Platz am Feuer: %s" % [fa.sitz])
	main.day_time = 0.4
	main.laster.fahrer = 0
	await _tu(alle, str(main.get_path_to(main.laster)), "req_einsteigen", [], main._flat(main.laster.node.global_position) + Vector3(3.0, 0.3, 0))
	_pruef(main.laster.fahrer != 0 and main.laster.beifahrer != 0 and main.laster.fahrer != main.laster.beifahrer, "vier steigen in den Laster, zwei passen hinein: %d %d" % [main.laster.fahrer, main.laster.beifahrer])
	await _tu(alle, str(main.get_path_to(main.laster)), "req_aussteigen")
	var fp: Node = main.funktionen.fuhrpark  # Update 203
	main.wood_store = fp.holz("laster") + 1
	main.money = fp.preis("laster") + 1.0
	await _tu(alle, str(main.get_path_to(fp)), "req_ausbau", ["laster"])
	_pruef(fp.stufe("laster") == 1 and main.wood_store == 1 and main.money >= 0.0, "vier bauen den Laster aus, bezahlt wird einmal: Stufe %d, %d Holz" % [fp.stufe("laster"), main.wood_store])
	for g in alle.slice(1):
		var st = await _sieht(g, "[main.funktionen.fuhrpark.platz(\"laster\"), main.funktionen.fuhrpark.platz(\"karre\")]")
		_pruef(st == [fp.platz("laster"), fp.platz("karre")], "%s sieht die Stufe vom Laster: %s" % [main._pname(g), st])


## Update 204: Gäste bauen Taverne und Badehaus aus, baden, läuten und ziehen am Seil
func _haeuser() -> void:
	var alle := [1] + Array(multiplayer.get_peers())
	var ada := _nr("Ada")
	var ben := _nr("Ben")
	var tav: Node = fk.taverne
	var bad: Node = fk.badehaus
	main.prog["lager"] = {"st": 5}
	for m in [tav, bad]:
		var st: Node = m.stufen
		main.prog.get_or_add("hausst", {})[st.key] = 0
		main.wood_store = st.HOLZ[1]
		main.money = st.preis()
		await _tu(alle, str(main.get_path_to(st)), "req_ausbau")
		_pruef(st.stufe() == 1 and main.money < 1.0 and main.wood_store == 0, "vier bauen %s zugleich aus, bezahlt wird eine Stufe: %d" % [st.titel, st.stufe()])
		var z = await _sieht(ada, "[fk.%s.stufen.stufe(), fk.%s.stufen.gezeigt]" % [st.key, st.key])
		_pruef(z == [1, 1], "Ada sieht %s auf Stufe 1: %s" % [st.titel, z])
	main.prog.hausst = {"taverne": 5, "badehaus": 4}
	main.sync_prog.rpc(main.prog)
	var vorn: Vector3 = bad.node.global_transform * Vector3(0, 0.3, -4.2)
	los.rpc_id(ada, str(main.get_path_to(bad)), "req_dusche", [0], vorn)
	await _tu([ben], str(main.get_path_to(bad)), "req_dusche", [1], vorn)
	_pruef(bad.wer == [ada, ben] and bad.lauf.all(func(x): return x > 0.0), "Ada duscht, Ben sitzt zugleich in der Wanne: %s" % [bad.wer])
	await _warte(5.0)
	var sauber = await _sieht(ben, "main.has_buff('sauber')")   # das Baden selbst läuft ohne Fenster nicht, das Aussteigen prüft der Selbsttest
	_pruef(sauber == true, "Ben ist nach der Wanne sauber")
	main.money = 1e12
	var platz: Vector3 = tav.node.global_transform * Vector3(-0.3, 0.3, -3.6)
	await _tu([ada], str(main.get_path_to(tav)), "req_runde", [], platz)
	var trinkt = await _sieht(ben, "main.has_buff('punsch')")
	_pruef(trinkt == true, "Ada gibt eine Runde aus, auch Ben bekommt ein Getränk")
	await _tu([ben], str(main.get_path_to(tav)), "req_uhr", [], platz)
	var feiert = await _sieht(ada, "fk.taverne.feier_t > 0.0")
	_pruef(feiert == true, "Ben zieht am Seil, auch bei Ada wird gefeiert")
	await _tu([ada], str(main.get_path_to(tav)), "req_trinken", [4], platz)
	_pruef(main.buffs.get(ada, {}).has("leucht"), "Ada trinkt Glühlimo")
	main.money = 500.0


## Wie viel schickt der Host je Gast, und wie lange rechnet er an einem Bild?
func _leitung() -> void:
	var h: ENetConnection = multiplayer.multiplayer_peer.host
	for g in multiplayer.get_peers():
		await _sieht(g, "set(\"laufen\", true)")
	h.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	h.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)
	var t0 := Time.get_ticks_msec()
	var bild := []
	while Time.get_ticks_msec() - t0 < 10000:
		await get_tree().process_frame
		bild.append((Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0)
	bild.sort()
	var kb: float = h.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) / 10240.0 / 3.0
	_pruef(kb < KB_MAX, "Host schickt %.1f KB je Sekunde und Gast, bekommt %.1f. Rechenzeit je Bild: Mitte %.1f ms, 99 von 100 unter %.1f ms" % [kb,
		h.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA) / 10240.0 / 3.0, bild[bild.size() / 2], bild[int(bild.size() * 0.99)]])
	for g in multiplayer.get_peers():
		await _sieht(g, "set(\"laufen\", false)")


## Ada schiebt einen Riesenstamm auf der Karre, Ben trägt einen mit Cleo. Dann sind Ada und Ben weg, ohne Tschüss
func _absturz() -> void:
	var h2: Node = main.holz2
	var ada := _nr("Ada")
	var ben := _nr("Ben")
	var cleo := _nr("Cleo")
	var o: Vector3 = main._flat(main.CENTER) + Vector3(70, 0, 70)   # weit weg von den Kreisen, sonst wird gleich verkauft
	h2.riese_neu.rpc(9001, o, 0.0, 3, 100.0)
	h2.riese_neu.rpc(9002, o + Vector3(12, 0, 0), 0.0, 3, 100.0)
	h2.next_riese = 9003
	var weg := str(main.get_path_to(h2))
	h2.karren[ada].pos = o + Vector3(1.5, 0, 0)
	await _tu([ada], weg, "req_karre", [true], o + Vector3(1.5, 0.3, 0))
	await _tu([ada], weg, "req_karre_riese", [9001])
	await _tu([ben], weg, "req_anpacken", [9002], o + Vector3(12, 0.3, -1.5))
	await _tu([cleo], weg, "req_anpacken", [9002], main._flat(h2.riesen[9002].pos) + Vector3(0.5, 0.3, 0))
	main._give(ada, "stuhl", 3)
	main.buffs.get_or_add(ada, {})["monkey"] = 1e9   # kein Affe klaut ihr hier einen Stamm
	main.stoerer.aus = true   # auch kein Störer
	main._set_carry_list(ada, [[3, 10.0, 1], [2, 5.0, 1]])
	_pruef(int(h2.riesen[9001].karre) == ada and h2.riesen[9002].tr == [ben, cleo], "Ada schiebt einen Riesenstamm, Ben und Cleo tragen einen: %d %s" % [h2.riesen[9001].karre, h2.riesen[9002].tr])
	await _schild(cleo, ada)
	for g in [ada, ben]:
		OS.kill(pid[g])
	var t0 := Time.get_ticks_msec()
	await _bis("Host merkt beide Abstürze", func(): return main._player(ada) == null and main._player(ben) == null, ABSTURZ_S)
	print("SONDERZWEI Absturz gemerkt nach %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _warte(1.5)
	_pruef(int(h2.riesen[9001].karre) == 0, "Adas Riesenstamm ist wieder frei (gehört %d)" % h2.riesen[9001].karre)
	var c = await _sieht(cleo, "[main.holz2.riesen[9001].karre, main.holz2.riesen[9002].tr, main.holz2.karren.size()]")
	_pruef(c == [0, [cleo], 2], "Cleo sieht dasselbe und trägt allein weiter: %s" % [c])
	_pruef(main.prog.get("mitnahme", {}).get("Ada", {}).get("sack", []).size() == 2, "Adas Stämme sind aufgehoben: %s" % [main.prog.get("mitnahme", {}).get("Ada")])
	await _tu([cleo], weg, "req_anpacken", [9002])
	await _tu([cleo], weg, "req_anpacken", [9001], main._flat(h2.riesen[9001].pos) + Vector3(0.8, 0.3, 0))
	_pruef(h2.riesen[9001].tr == [cleo], "Cleo kann Adas Riesenstamm nehmen: %s" % [h2.riesen[9001].tr])


## Ein neuer Gast heißt anfangs noch "Holzfaeller". Danach steht auf seiner Karre sein Name
func _schild(gast: int, wessen: int) -> void:
	await _sieht(gast, "main.holz2._karren_zeigen(0.0)")   # ohne Bild läuft das nicht von selbst
	var s = await _sieht(gast, "main.holz2.karren[%d].get(\"name\", \"\")" % wessen)
	_pruef(s == main._pname(wessen), "auf der Schubkarre steht %s: %s" % [main._pname(wessen), s])


## Ada startet ihr Spiel neu und platzt mitten hinein
func _wieder_da() -> void:
	var cleo := _nr("Cleo")
	await _tu([cleo], str(main.get_path_to(fk.team.quatsch)), "req_schaue", [1])
	var ada: int = await _dazu("ada", "Ada", 1)
	if ada == 0:
		return
	var platz_da = await _sieht(ada, "main.funktionen.fuhrpark.platz(\"laster\")")
	_pruef(platz_da == main.funktionen.fuhrpark.platz("laster"), "wer neu dazukommt, sieht die Stufe vom Laster: %s" % platz_da)
	await _warte(6.0)
	_pruef(main._pname(ada) == "Ada" and int(main.inv.get(ada, {}).get("stuhl", 0)) == 3, "Ada hat ihren Namen und ihren Rucksack wieder")
	var s = await _sieht(ada, "[main.my_name, main.my_inv.get(\"stuhl\", 0), main.carry.get(ich, 0), main.money, main.unlocked_zone, main.bag_level, main.u(\"taschen\")]")
	_pruef(s is Array and s.slice(0, 3) == ["Ada", 3, 2] and absf(s[3] - main.money) < 1.0 and s.slice(4) == [15, main.bag_level, main.u("taschen")], "Ada sieht ihre Sachen und den Stand der Welt: %s" % [s])
	s = await _sieht(ada, "[fk.taverne.stufen.gezeigt, fk.badehaus.stufen.gezeigt]")
	_pruef(s == [5, 4], "Ada sieht nach dem Wiederkommen alle Stufen von Taverne und Badehaus: %s" % [s])
	s = await _sieht(ada, "main.holz2.riesen[9001].tr")
	_pruef(s == [cleo], "Ada sieht, wer den Riesenstamm trägt: %s" % [s])
	s = await _sieht(ada, "fk.team.quatsch.tun.get(%d, {}).get(\"art\", \"\")" % cleo)
	_pruef(s == "schau", "Ada sieht Cleo im Sitzen zuschauen: %s" % [s])
	await _schild(cleo, ada)
	s = await _sieht(ada, "main.hat(ich, \"stuhl\")")
	_pruef(s == 3, "Ada sieht im Laden ihre drei Stühle: %s" % s)
	s = await _sieht(ada, "main._srv_buff(ich, \"monkey\")")
	_pruef(s == true, "Ada kennt ihre eigenen Wirkungen, sonst zeigt der Laden zu wenig Schaden: %s" % [s])
	var wz: int = main.draussen.karawane.wunsch_zone()
	var holz := range(6).map(func(_i): return [wz - 1, 5.0, 1])
	main._set_carry_list(ada, holz + [[wz, 5.0, 1]])
	s = await _sieht(ada, "main.kreise._wunschholz()")
	_pruef(s == true, "Ada kann der Karawane ihr Wunschholz im Kreis verkaufen: %s" % [s])


## Der Gastgeber hört auf. Die Gäste stehen mit einem klaren Satz im Menü und kommen wieder, sobald er wieder aufmacht
func _feierabend() -> void:
	var geld: float = main.money
	nach_dem_ende.rpc()
	await _warte(1.0)
	_nach_oben()
	main._show_menu("", true)
	await _neues_menue()
	main._host(true)
	await _bis("der Gastgeber ist wieder in seiner Welt", func(): return main.in_game and main.local_player != null, 30.0)
	_pruef(absf(main.money - geld) < 1.0, "sein Geld ist noch da: %.1f" % main.money)
	var war := {}   # Wer zufrieden ist, geht. Auf langsamen Rechnern ist der eine schon weg, wenn der andere kommt
	await _bis("Ada und Cleo sind von selbst durchs Menü zurückgekommen", func():
		for n in ["Ada", "Cleo"]:
			if _nr(n) != 0:
				war[n] = maxi(int(war.get(n, 0)), int(main.inv.get(_nr(n), {}).get("stuhl", 0)))
		return war.size() == 2, 120.0)
	_pruef(int(war.get("Ada", 0)) == 3, "Ada hat nach dem Speichern und Laden noch alles")
	await _bis("beide sind zufrieden", func(): return fertig == 2, 30.0)


## Diese Prüfung überlebt den Weg ins Menü
func _nach_oben() -> void:
	if get_parent() != get_tree().root:
		reparent(get_tree().root)


func _neues_menue() -> void:
	var alt := main.get_instance_id()
	var da := func() -> bool:
		var s := get_tree().current_scene
		return s != null and s.get_instance_id() != alt and s.get("menu_status") != null
	await _bis("das Menü steht", da, 90.0)
	main = get_tree().current_scene
	await _warte(2.0)


# ---------------------------------------------------------------- Gast

@rpc("authority", "reliable")
func nach_dem_ende() -> void:
	_nach_oben()
	set_meta("ende", true)


func _gast() -> void:
	hier_bin_ich.rpc_id(1, OS.get_process_id())
	var ich: String = main.my_name
	while not has_meta("ende"):
		await _warte(0.2)
	await _neues_menue()
	_pruef(not main.in_game and "aufgehört" in main.menu_status.text, "%s steht im Menü: %s" % [ich, main.menu_status.text])
	await _warte(20.0)   # der Gastgeber macht inzwischen wieder auf
	main.name_edit.text = ich
	main.einladen.beitreten("127.0.0.1")
	await _bis("%s ist wieder in der Welt" % ich, func(): return main.in_game and main.local_player != null and main.unlocked_zone == 15, 60.0)
	await _warte(5.0)
	_pruef(main.my_name == ich, "heißt noch %s" % ich)
