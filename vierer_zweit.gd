extends "res://koop_zweit.gd"
## Prüfung zu viert (Update 214): --host --port=7000 --viererzwei. So kommt eine echte Freundesrunde zusammen: Ada zuerst, dann zwei zugleich mit demselben Namen,
## Cleo spielt am Handy. Geschenke, Streiche, Gast-Axt, ein Riese zu viert, Aufträge, Tauziehen, die Bahn. Cleo geht mitten in Fahrt und Kampf und kommt wieder,
## und sieht, was die anderen ohne sie geschafft haben. Am Ende hört der Gastgeber auf (VIERERZWEI ...).
## Mit --code (und DS_NETZ=127.0.0.1, siehe werkzeug/netzprobe.py) treten alle über den Freundes-Code bei, vorher einmal mit einem falschen.

const STAMM_ZONE := 8

var codes := "--code" in OS.get_cmdline_user_args()
var hackt := -1               # Gast: diesen Riesen
var hack_t := 0.0


func _init() -> void:
	lauf = "viererzwei"


func _process(d: float) -> void:
	super(d)
	if hackt < 0 or not is_instance_valid(main) or not main.in_game:
		return
	hack_t -= d
	if hack_t <= 0.0:
		hack_t = 0.12   # der Host lässt nur durch, was die Axt hergibt
		main.req_chop_special.rpc_id(1, hackt, false)


## Cleo sitzt am Handy
func _starten(geraet: String, ich: String, r: int) -> void:
	var war := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", OS.get_user_data_dir().path_join(lauf + "_" + geraet))
	var a := ["--headless", "--path", ".", "--", "--" + lauf, "--rolle=%d" % r, "--ich=" + ich, "--port=%d" % (main.PORT + (r if codes else 0))]
	if codes:
		a.append("--code=" + main.einladen.mein_code())
	else:
		a.append("--join=127.0.0.1")
	if geraet == "cleo":
		a.append("--mobile")
	OS.create_process(OS.get_executable_path(), a)
	if war == "":
		OS.unset_environment("XDG_DATA_HOME")
	else:
		OS.set_environment("XDG_DATA_HOME", war)


func _host() -> void:
	fk = main.funktionen
	fk.orte_alle = true
	main.unlocked_zone = STAMM_ZONE
	main.stoerer.aus = true
	main.day_time = 0.4
	for k in main.baustellen.BAU:
		main.prog.get_or_add("gebaut", {})[k] = 1
	main.prog["spass169"] = {"da": ["tauziehen"], "t": 0.0}
	main.beute.geben(1, {"id": 0, "m": 14, "s": 3, "z": STAMM_ZONE, "st": 2, "w": 1.0, "t": {"scharf": 0.1}}, Vector3.ZERO, "start", true)
	main._send_team(0, "")
	var ada: int = await _dazu("ada", "Ada", 1)
	_pruef(ada != 0, "Ada ist da")
	_starten("ben", "Ben", 2)
	_starten("cleo", "Ben", 3)
	await _bis("zwei kommen zugleich mit demselben Namen und heißen Ben und Ben 2", func(): return _nr("Ben") != 0 and _nr("Ben 2") != 0 and pid.size() == 3, 240.0)
	if pid.size() < 3:
		return
	await _warte(6.0)
	for g in multiplayer.get_peers():
		var n = await _sieht(g, "[main.my_name, main.players_node.get_child_count(), main.mobile]")
		_pruef(n is Array and n[0] == main._pname(g) and n[1] == 4, "%s sieht vier Figuren: %s" % [main._pname(g), n])
	await _axt()
	await _schenken()
	await _streiche()
	await _riese()
	await _auftraege()
	await _tauziehen()
	await _band_zu_viert()
	await _leitung()
	await _bahn_und_kampf()
	await _schluss_zu_viert()


func _handy() -> int:
	for g in pid:
		if _mobil.get(g, false) and main._player(g):
			return g
	return 0


## Der dritte: weder Ada noch das Handy (wer von den beiden "Ben" heißt, entscheidet, wer schneller war)
func _ben() -> int:
	for g in pid:
		if g != _handy() and g != _nr("Ada") and main._player(g):
			return g
	return 0


var _mobil := {}


func _axt() -> void:
	var b: Node = main.beute
	var grenze: float = b.tempo_dmg(b.axt(main._pname(1)))
	for g in multiplayer.get_peers():
		var m = await _sieht(g, "main.mobile")
		_mobil[g] = m == true
		var a: Dictionary = b.axt(main._pname(g))
		var teil: float = b.tempo_dmg(a) / grenze
		_pruef(a.has("gast") and teil <= 1.0 and teil > 0.75, "%s hat eine gute Axt: %.0f %% von der des Gastgebers" % [main._pname(g), teil * 100.0])
		var n: int = b.aexte_von(main._pname(g)).size()
		b.mithalten(g)
		_pruef(b.aexte_von(main._pname(g)).size() == n, "noch einmal nachgesehen gibt keine zweite Axt")
	_pruef(_mobil.values().count(true) == 1, "einer spielt am Handy")


func _alle_haben(item: String) -> int:
	return ([1] + Array(multiplayer.get_peers())).reduce(func(s, g): return s + int(main.inv.get(g, {}).get(item, 0)), 0)


func _schenken() -> void:
	var s: Node = fk.team.schenken
	var ada := _nr("Ada")
	var ben := _ben()
	var cleo := _handy()
	var ort: Vector3 = main._flat(main.CENTER) + Vector3(6, 0.3, 8)
	await _tu([1, ada, ben, cleo], _weg(s), "req_schenken", [0, "", 0], ort)   # stellt nur alle zusammen
	main._give(ada, "stuhl", 4)
	main._give(ben, "kokos", 30)
	main.buffs.get_or_add(ada, {})["monkey"] = 1e9
	main._set_carry_list(ada, [[1, 5.0], [2, 6.0, 2], [3, 7.0]])
	main._set_carry_list(cleo, [])
	var stuehle := _alle_haben("stuhl")
	var nuesse := _alle_haben("kokos")
	for i in 3:   # wild durcheinander und viel öfter gedrückt, als etwas da ist
		los.rpc_id(ada, _weg(s), "req_schenken", [cleo, "stuhl", 2], Vector3.INF)
		los.rpc_id(ada, _weg(s), "req_schenken", [ben, "stuhl", 99], Vector3.INF)
		los.rpc_id(ben, _weg(s), "req_schenken", [cleo, "kokos", 12], Vector3.INF)
		los.rpc_id(ada, _weg(s), "req_schenken", [cleo, "holz", 2], Vector3.INF)
	await _warte(1.5)
	_pruef(_alle_haben("stuhl") == stuehle and _alle_haben("kokos") == nuesse, "beim Schenken wird nichts mehr und nichts weniger: %d Stühle, %d Nüsse" % [_alle_haben("stuhl"), _alle_haben("kokos")])
	_pruef(int(main.inv[ada].get("stuhl", 0)) == 0 and int(main.inv[cleo].get("stuhl", 0)) == 2 and int(main.inv[ben].get("stuhl", 0)) == 2 and int(main.inv[cleo].get("kokos", 0)) >= 30, "jeder hat, was er geschenkt bekam")
	_pruef(main.carry_list[ada].is_empty() and main.carry_list[cleo] == [[2, 6.0, 2], [3, 7.0], [1, 5.0]], "Adas Holz trägt jetzt Cleo: %s" % [main.carry_list[cleo]])
	var z = await _sieht(cleo, "[main.my_inv.get(\"stuhl\", 0), main.carry.get(ich, 0)]")
	_pruef(z == [2, 3], "am Handy steht dasselbe: %s" % [z])
	z = await _sieht(ben, "[main.freunde.target(main._player(%d).global_position).size(), fk.team.schenken.auf(%d), main.overlay_kind, main.overlay_title.text]" % [cleo, cleo])
	_pruef(z is Array and z[0] == 3 and z[2] == "fk_Team" and z[3] == "SCHENKEN", "[E] am Freund findet ihn, das Fenster Schenken geht auf: %s" % [z])
	await _sieht(ben, "main.open_overlay(\"\")")
	# weit weg: unter den Baum, dort genau einmal auspacken
	await _sieht(cleo, "main.local_player.set(\"global_position\", %s)" % var_to_str(ort + Vector3(60, 0.3, 0)))
	await _warte(1.5)
	await _tu([ben], _weg(s), "req_schenken", [cleo, "stuhl", 2])
	_pruef(main.prog.get("geschenke", []).size() == 1 and int(main.inv[ben].get("stuhl", 0)) == 0, "von weitem liegt es unter dem Baum")
	await _tu([cleo], str(main.get_path_to(main.freunde)), "req_open", [], main.freunde.BAUM_POS + Vector3(2.2, 0.3, 0))
	_pruef(int(main.inv[cleo].get("stuhl", 0)) == 4 and main.prog.geschenke.is_empty(), "Cleo packt beide Stühle aus")
	main._set_carry_list(cleo, [])


func _streiche() -> void:
	var q: Node = fk.team.quatsch
	var s: Node = q.streiche
	var ada := _nr("Ada")
	var ben := _ben()
	var cleo := _handy()
	var ort: Vector3 = main._flat(main.CENTER) + Vector3(6, 0.3, 8)
	await _tu([1, ada, ben, cleo], _weg(q), "req_quatsch", ["", 0], ort)
	los.rpc_id(ada, _weg(q), "req_quatsch", ["enten", cleo], Vector3.INF)
	los.rpc_id(ben, _weg(q), "req_quatsch", ["wolke", cleo], Vector3.INF)
	await _tu([cleo], _weg(q), "req_quatsch", ["ballon", 1])
	_pruef(s.an.size() == 2 and s.an.has(cleo) and s.an.get(1, {}).get("art", "") == "ballon", "zwei ärgern Cleo zugleich, einer kommt durch, Cleo ärgert den Gastgeber: %s, Abstand %.1f und %.1f" % [s.an.keys(), main._player(ada).global_position.distance_to(main._player(cleo).global_position), main._player(ben).global_position.distance_to(main._player(cleo).global_position)])
	for g in [ada, ben, cleo] if s.an.has(cleo) else []:
		var z = await _sieht(g, "[fk.team.quatsch.streiche.an.size(), fk.team.quatsch.streiche.an[%d].art, fk.team.quatsch.streiche.an.get(1).art]" % cleo)
		_pruef(z == [2, s.an[cleo].art, "ballon"], "%s sieht beide Streiche: %s" % [main._pname(g), z])
	await _tu([cleo], _weg(q), "req_schuetteln")
	_pruef(not s.an.has(cleo), "Cleo schüttelt ihn ab")
	await _tu([ben], _weg(q), "req_schalter", [true])
	await _warte(3.0)
	await _tu([ada], _weg(q), "req_quatsch", ["zettel", ben])
	_pruef(not s.an.has(ben), "Ben hat Streiche aus, bei ihm klebt nichts")


## Ein Riese, vier hacken zugleich
func _riese() -> void:
	var alle := [1] + Array(multiplayer.get_peers())
	var o: Vector3 = main._flat(main.CENTER) + Vector3(70, 0, 70)
	var id: int = main.next_special
	main.next_special += 1
	var hp: float = main.zone_hp_roh(STAMM_ZONE) * 12.0
	main.spawn_special.rpc(id, "boss", 0, o, hp, hp)
	await _warte(1.0)
	var r: float = main.specials[id].r
	for i in alle.size():
		var p := o + Vector3(r + 1.5, 0.3, 0).rotated(Vector3.UP, i * TAU / 4.0)
		if alle[i] == 1:
			main.local_player.global_position = p
		else:
			await _sieht(alle[i], "[main.local_player.set(\"global_position\", %s), main.local_player.set(\"velocity\", Vector3(0, 0, 0)), set(\"hackt\", %d)]" % [var_to_str(p), id])
	hackt = id
	var t0 := Time.get_ticks_msec()
	await _warte(1.5)
	if main.specials.has(id):
		var soll: float = main.specials[id].hp
		var z = await _sieht(_handy(), "main.specials[%d].hp" % id)
		_pruef(z is float and absf(z - soll) < hp * 0.35 and soll < hp, "alle sehen den Riesen wackeln: %.0f von %.0f, am Handy %s" % [soll, hp, z])
	await _bis("der Riese fällt zu viert", func(): return not main.specials.has(id) or main.specials[id].hp <= 0.0, 90.0)
	print("VIERERZWEI Riese nach %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	hackt = -1
	for g in alle.slice(1):
		await _sieht(g, "set(\"hackt\", -1)")
		_pruef(int(main.stats.get(main._pname(g), {}).get("boss", 0)) > 0, "%s hat mitgehackt" % main._pname(g))
		var z = await _sieht(g, "main.specials.get(%d, {\"hp\": 0.0}).hp <= 0.0" % id)
		_pruef(z is bool and z, "auch bei %s ist er gefallen" % main._pname(g))


## Vier geben zugleich am Brett ab, der Lohn kommt einmal
func _auftraege() -> void:
	var alle := [1] + Array(multiplayer.get_peers())
	main.prog["auf"] = [{"k": "item", "i": "kokos", "n": 5, "have": 0}]
	main.prog["stempel"] = 0
	for g in alle:
		main.inv.get_or_add(g, {})["kokos"] = 2
		main._send_inv(g)
	var geld: float = main.money
	var lohn: float = main.auftrag_lohn(main.prog.auf[0])
	await _tu(alle, "", "req_auftrag", [0], main._flat(main.AUF_POS) + Vector3(1.0, 0.3, 1.5))
	if int(main.prog.stempel) == 2:   # der nächste Auftrag wollte zufällig auch Nüsse und war klein
		_pruef(main.money > geld + lohn, "zwei Aufträge, zweimal Lohn")
		return
	_pruef(int(main.prog.stempel) == 1 and absf(main.money - geld - lohn) < lohn * 0.01 + 0.1, "Auftrag zu viert: ein Stempel, einmal Lohn (%.1f von %.1f)" % [main.money - geld, lohn])
	var rest: int = alle.reduce(func(s, g): return s + int(main.inv[g].get("kokos", 0)), 0)
	var neu: Dictionary = main.prog.auf[0]
	_pruef(rest == 3 or (neu.get("i", "") == "kokos" and rest + int(neu.have) == 3), "drei Nüsse bleiben übrig (%d)" % rest)


func _tauziehen() -> void:
	var m: Node = fk.tauziehen
	var alle := [1] + Array(multiplayer.get_peers())
	await _bis("Tauziehen steht", func(): return m.node and m.node.visible, 30.0)
	await _tu(alle, _weg(m), "req_dazu", [], m.wo(m.BLAU) + Vector3(0, 0.3, 0))
	_pruef(m.leute.size() == 4 and m.phase == "lauf", "alle vier stehen am Seil: %s %s" % [m.leute, m.phase])
	await _tu(alle, _weg(m), "req_ziehen", [true])
	for i in 60:   # im Takt loslassen, sonst geht allen die Puste aus
		if m.phase != "lauf":
			break
		await _tu(alle, _weg(m), "req_ziehen", [not m.stark])
	_pruef(m.phase == "ende", "das Tauziehen ist entschieden, gewonnen: %s" % m.sieg)
	for g in alle.slice(1):
		var z = await _sieht(g, "[fk.tauziehen.phase, fk.tauziehen.sieg]")
		_pruef(z == ["ende", m.sieg], "%s sieht dasselbe Ende: %s" % [main._pname(g), z])
	await _warte(8.0)


## Gastgeber und drei Gäste spielen ein Lied: jeder sein Instrument, alle hören dieselbe Stelle, vier Einträge auf der Tafel, Trinkgeld je Spieler einmal
func _band_zu_viert() -> void:
	var b: Node = fk.bandheld
	var alle := [1] + Array(multiplayer.get_peers())
	var spot: Vector3 = main.dorf.spot_pos() + Vector3(0, 0.3, 0)
	var instr := [SATZ.FRITZ, SATZ.TIKI, SATZ.BONGO, SATZ.RONNY]
	await _tu([alle[0]], _weg(b), "req_platz", [instr[0], 0, 3, false], spot)
	for i in range(1, 4):
		await _tu([alle[i]], _weg(b), "req_platz", [instr[i], 0, -1, false], spot)
	_pruef(b.wer.size() == 4 and main.juke.playing, "alle vier spielen: %s" % [b.wer])
	var lied: String = main.juke.title
	for g in alle.slice(1):
		var s = await _sieht(g, "[fk.bandheld.wer.size(), main.juke.title, main.juke.playing, main.juke.jetzt()]")
		_pruef(s is Array and s.slice(0, 3) == [4, lied, true] and absi(s[3] - main.juke.jetzt()) < 400, "%s hört dieselbe Stelle: %s, Host bei %d" % [main._pname(g), s, main.juke.jetzt()])
	var geld: float = main.money
	await _tu(alle, _weg(b), "req_ergebnis", [30, 30, 30, 5000, true])
	var einmal: float = main.money - geld
	await _tu(alle, _weg(b), "req_ergebnis", [30, 30, 30, 5000, true])
	_pruef(einmal > 0.0 and absf(main.money - geld - einmal) < 0.01 and b.bestenliste(lied).size() == mini(4, b.MERKEN), "Trinkgeld für vier, jeder einmal (%.1f), auf der Tafel: %d" % [einmal, b.bestenliste(lied).size()])
	await _tu(alle, _weg(b), "req_weg")
	main.stop_song.rpc()


## Ada und Ben fahren Bahn, ein Riese ist angehackt, eine Entenkette läuft hinter dem Gastgeber her: Cleo geht und kommt mitten hinein
func _bahn_und_kampf() -> void:
	var b: Node = main.draussen.bahn
	var ada := _nr("Ada")
	var ben := _ben()
	var cleo := _handy()
	var name_: String = main._pname(cleo)
	main.unlocked_zone = 10
	main.prog["bahn"] = {"teil": b.T.stuecke_bis(2), "holz": 0, "ladung": [], "hin": true}
	main._send_team(0, "")
	await _bis("die Strecke liegt", func(): return b.n > 0, 10.0)
	if b.n > 0:
		var tuer: Vector3 = main._flat(b.zug.wagen_xf(0).origin) + Vector3(1.8, 0.4, 0)
		await _tu([ada], _weg(b), "req_ein", ["lok"], tuer)
		await _tu([ben], _weg(b), "req_ein", ["heizer"], tuer)
		_pruef(b.plaetze.get(0, 0) == ada and b.plaetze.values().has(ben), "Ada fährt die Lok, Ben heizt: %s" % [b.plaetze])
	# Cleo sagt Tschüss
	main._give(cleo, "stuhl", 1)
	var stuehle := int(main.inv[cleo].stuhl)
	los_heim.rpc_id(cleo)
	await _bis("Cleo ist ordentlich gegangen", func(): return main._player(cleo) == null, 15.0)
	pid.erase(cleo)
	# sie war "gestern" da, inzwischen hat Ada viel gefällt und eine Zone ist offen
	var rk: Node = fk.rueckkehr
	main.prog.da[name_]["t"] = int(Time.get_unix_time_from_system()) - 86400
	main.prog.da[name_]["e"] = main.prog.da[name_].e.merged({"z": STAMM_ZONE - 1}, true)
	main.stats[main._pname(ada)]["baeume"] = int(main.stats[main._pname(ada)].get("baeume", 0)) + 200
	main.unlocked_zone = 11
	main.prog["beute"][main._pname(1)].a.append({"id": 990, "m": 14, "s": 4, "z": 11, "st": 5, "w": 1.0, "t": {}})
	main.prog.beute[main._pname(1)].eq = 990
	main._send_team(0, "")
	var o: Vector3 = main._flat(main.CENTER) + Vector3(70, 0, 70)
	var id: int = main.next_special
	main.next_special += 1
	main.spawn_special.rpc(id, "boss", 0, o, 1e7, 1e7)
	main._damage_special(1, id, 4e6)
	fk.team.quatsch.streiche.streich_fx.rpc(1, "enten", 90.0, 0)
	if b.n > 0:
		await _tu([ada], _weg(b), "req_hebel", [1])
	cleo = await _dazu("cleo", "Ben", 3)
	if cleo == 0:
		return
	var halt := Time.get_ticks_msec()
	await _bis("Cleo ist bereit", func(): return pid.has(cleo) and not main._player(cleo).laedt, 60.0)
	await _warte(12.0)
	_pruef(main._pname(cleo) == name_ and int(main.inv[cleo].get("stuhl", 0)) == stuehle, "sie heißt wie vorher und hat alles: %s, %d Stühle" % [main._pname(cleo), int(main.inv[cleo].get("stuhl", 0))])
	var z = await _sieht(cleo, "[main.specials.has(%d), main.specials[%d].hp, main.unlocked_zone, fk.team.quatsch.aus(\"%s\")]" % [id, id, main._pname(ben)])
	_pruef(z is Array and z[0] and absf(z[1] - main.specials[id].hp) < 1.0 and z[2] == 11 and z[3], "sie sieht den angehackten Riesen und die offene Zone: %s" % [z])
	if b.n > 0:
		z = await _sieht(cleo, "[main.draussen.bahn.plaetze, main.draussen.bahn.s, main.draussen.bahn.v]")
		var u: float = b.T.rund(b.n)
		_pruef(z is Array and z[0] == b.plaetze and absf(fposmod(z[1] - b.s + u * 0.5, u) - u * 0.5) < 12.0, "sie sieht die Bahn da, wo sie fährt: %s, Host %s" % [z, [b.plaetze, b.s, b.v]])
	z = await _sieht(cleo, "[fk.rueckkehr.gruss.get(\"ohne\", []), fk.rueckkehr.gruss.get(\"anteil\", 0), fk.rueckkehr.gruss.jetzt.z, fk.rueckkehr.gruss.e.z, main.my_inv.get(\"splitter\", 0)]")
	_pruef(z is Array and not z[0].is_empty() and z[0][0][0] == "Ada" and z[0][0][1] >= 200 and z[1] >= 5 and z[2] == 11 and z[3] == STAMM_ZONE - 1 and z[4] >= z[1], "sie liest, was ohne sie passiert ist, und bekommt ihren Anteil: %s" % [z])
	var be: Node = main.beute
	var gast: Array = be.aexte_von(name_).filter(func(a): return a.has("gast"))
	_pruef(gast.size() == 1 and int(gast[0].z) == 11 and be.tempo_dmg(gast[0]) <= be.tempo_dmg(be.axt(main._pname(1))), "ihre Gast-Axt passt wieder zur Zone, es bleibt eine: %s" % [gast])
	print("VIERERZWEI Wiederkommen fertig nach %.0f s" % ((Time.get_ticks_msec() - halt) / 1000.0))


@rpc("authority", "reliable")
func los_heim() -> void:
	await main.netzwelt.geht()
	await _warte(0.5)
	get_tree().quit()


## Der Gastgeber hört auf, drei Gäste schauen zu. Alles ist gespeichert, jeder liest einen klaren Satz und hat eine Kopie der Welt
func _schluss_zu_viert() -> void:
	var geld: float = main.money
	var stand := {}
	for g in multiplayer.get_peers():
		stand[main._pname(g)] = int(main.inv.get(g, {}).get("stuhl", 0))
	nach_dem_ende.rpc()
	await _warte(1.0)
	_pruef(multiplayer.get_peers().size() == 3, "drei Gäste sind bis zum Schluss da")
	var t0 := Time.get_ticks_msec()
	await main.netzwelt.geht()
	print("VIERERZWEI Aufhören dauert %.1f s, Kopie bestätigt: %d von 3" % [(Time.get_ticks_msec() - t0) / 1000.0, main.netzwelt.bestaetigt.size()])
	_pruef(main.netzwelt.bestaetigt.size() == 3, "alle drei haben die Welt")
	var d = JSON.parse_string(FileAccess.get_file_as_string(main.save_path))
	_pruef(d is Dictionary and absf(float(d.get("money", -1.0)) - geld) < maxf(1.0, geld * 0.01), "das Geld steht im Spielstand: %.1f" % geld)
	var text := FileAccess.get_file_as_string(main.save_path)
	_pruef(stand.keys().all(func(n): return ("\"%s\"" % n) in text), "alle drei stehen im Spielstand: %s" % [stand])
	main.netzwelt.geht_gerade = false   # die Prüfung oben hat schon einmal Tschüss gesagt
	_nach_oben()
	main._show_menu("", true)
	await _neues_menue()
	await _warte(20.0)


# ---------------------------------------------------------------- Gast

func _lauf() -> void:
	var c := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--code="):
			c = a.trim_prefix("--code=")
	if c != "" and not main.in_game:   # erst ein falscher, dann der richtige
		var satz := []
		main.einladen.stand.connect(func(t, _l): satz.append(t))
		main.einladen.internet(true)
		main.einladen.beitreten("ABC")
		_pruef(not satz.is_empty() and "gibt es nicht" in satz[-1], "Gast %d liest beim kaputten Code: %s" % [rolle, satz.slice(-1)])
		main.einladen.beitreten("ZZZ-ZZ%d" % (rolle + 1))
		var t := 0.0
		while t < 12.0 and not satz.any(func(x): return "spielt gerade nicht" in x):
			await _warte(0.5)
			t += 0.5
		_pruef(satz.any(func(x): return "spielt gerade nicht" in x), "Gast %d liest beim falschen Code: %s" % [rolle, satz.slice(-1)])
		main.lan_games.clear()
		main.einladen.beitreten(c)
	await super()


func _gast() -> void:
	hier_bin_ich.rpc_id(1, OS.get_process_id())
	var ich: String = main.my_name
	while not has_meta("ende"):
		await _warte(0.2)
	await _neues_menue()
	_pruef(not main.in_game and "aufgehört" in main.menu_status.text and "Unter Welten" in main.menu_status.text, "%s steht im Menü: %s" % [ich, main.menu_status.text])
	get_tree().quit()
