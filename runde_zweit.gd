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
	main.season = 2
	main.unlocked_zone = 25
	main.prog["weltname"] = "Lager Sieben"
	main.prog["eck"] = {"s": 160}
	main.draussen.insel.runde.d()["erinn"] = {"nr": 1, "w": "Ada", "h": 14.0, "b": 812, "tag": 0, "l": [["Ada", 402, 0, 0, 0, 0, 0], ["Bo", 251, 0, 0, 0, 0, 0]]}
	await _warte(3.0)
	for art in ORTE:  # angefangen, bevor der Gast da ist
		var n := _ding(art)
		await _hin(n, -1.0)
		n.will("tipp", int(n.frage()[2]) if art == "kenner" else 0)
		await _warte(4.0)
	var sp: Node = main.draussen.spaet  # Runde 207: die neuen Aufgaben an den Ereignissen, mittendrin angefangen, und ein alter Freund
	for z in [21, 22, 123, 24]:
		sp.dinge[z].setze_er(3, 0)
	sp.dinge[21].daten()["wd"] = {"21": [90, [2, 2, 2, 2, 1]], "22": [90, [2, 0]], "123": [90, [6]], "24": [90, [2, 3]]}
	main.prog["zq"] = {"13": [9, 0, 0]}
	main.prog["zf"] = {"13": [0, 1, 1]}
	main.sync_prog.rpc(main.prog)
	OS.create_process(OS.get_executable_path(), ["--rendering-driver", "opengl3", "--resolution", "960x540", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--lowq", "--englisch", "--streamer", "--rundezwei"])
	while main.players_node.get_child_count() < 2:
		await _warte(1.0)
	print("RUNDEZWEI Host: Gast ist da")
	var kenner := _ding("kenner")  # hier wartet der Host und schaut dem Gast zu
	var gast: int = main.multiplayer.get_peers()[0]
	while main.players_node.get_child_count() > 1 and not kenner.gefunden():
		await _warte(0.2)
	await _warte(2.0)
	for art in ORTE:
		_pruef(_ding(art).gefunden(), "%s gefunden durch den Gast" % art)
	for z in [21, 22, 123, 24]:
		_pruef(int(main.prog.spaet.wd[str(z)][0]) == -1, "Ereignis %d in der neuen Runde fertig %s" % [z, main.prog.spaet.wd[str(z)]])
	_pruef(int(main.prog.zf["13"][0]) == 1, "alter Freund 13 beim zweiten Schritt %s" % [main.prog.zf["13"]])
	_pruef(kenner.node != null and _text(kenner) == kenner.ENDE, "Host sieht den Baum reden: " + _text(kenner))
	for g in ["kohle", "banane", "kokos"]:
		_pruef(int(main.inv.get(gast, {}).get(g, 0)) > 0, "Geschenk %s beim Gast" % g)
	_bild("host")
	await _warte(8.0)


func _gast() -> void:
	_pruef(main.season == 2, "Runde %d" % main.season)
	_pruef(str(main.draussen.insel.runde.wuchs.jahr()) != "", "Jahr %s, %d Gruppen" % [main.draussen.insel.runde.wuchs.jahr(), main.draussen.insel.runde.wuchs.da.size()])
	_pruef(main.welten.welt_name() == "Lager Sieben", "Name vom Lager " + main.welten.welt_name())
	await _ereignisse()
	var a := _ding("altlager")
	await _hin(a, 1.0)
	_pruef(a.node != null and a.ab == 1 and not a.moos[0].visible and a.moos[1].visible, "Altlager mittendrin ab=%d" % a.ab)
	a.will("tipp", 1)
	await _warte(1.0)
	_pruef(a.ab == 3 and "812" in _text(a), "Altlager gekratzt ab=%d %s" % [a.ab, _text(a)])
	_bild("altlager")
	a.will("tipp", 2)
	await _warte(3.0)
	_pruef(a.ab == 7 and a.gefunden() and not a.moos[2].visible, "Altlager fertig ab=%d" % a.ab)
	var m := _ding("museum")
	await _hin(m, 1.0)
	_pruef(m.gesehen == 1, "Museum mittendrin %d" % m.gesehen)
	for i in [1, 2, 3]:
		m.will("tipp", i)
		await _warte(1.5)
		if i == 1:
			_bild("museum")
	_pruef(m.gesehen == 15 and _text(m) == m.STUECK[m.auswahl()[3]][2], "Museum %d %s" % [m.gesehen, _text(m)])
	await _warte(5.0)
	_pruef(m.gefunden() and _text(m) == m.ENDE, "Museum fertig: " + _text(m))
	var k := _ding("kenner")
	await _hin(k, 1.0)
	_pruef(k.nr_frage == 1 and k.mal == 0 and k.tafel[0].text != "", "Kenner mittendrin Frage %d: %s %s" % [k.nr_frage, _text(k), k.tafel.map(func(l): return l.text)])
	k.will("tipp", (int(k.frage()[2]) + 1) % 3)
	await _warte(1.0)
	_pruef(k.nr_frage == 1 and _text(k) in k.FALSCH, "Kenner falsch: " + _text(k))
	await _warte(4.0)
	for i in 2:
		_bild("kenner%d" % i)
		k.will("tipp", int(k.frage()[2]))  # Gast rechnet auf Englisch, der Host auf Deutsch: gleiche Antwort
		await _warte(1.0)
		_pruef(k.nr_frage == 2 + i, "Kenner richtig %d: %s" % [k.nr_frage, _text(k)])
		await _warte(4.0)
	_pruef(k.gefunden(), "Kenner fertig")
	await _warte(3.0)
	_pruef(int(main.my_inv.get("kohle", 0)) > 0 and int(main.my_inv.get("banane", 0)) > 0 and int(main.my_inv.get("kokos", 0)) > 0, "Geschenke im Rucksack %s" % main.my_inv)


## Runde 207: der Gast macht zu Ende, was der Host angefangen hat
func _ereignisse() -> void:
	var sp: Node = main.draussen.spaet
	for z in [21, 22, 123, 24]:
		var n: Node = sp.dinge[z]
		var stelle: Vector3 = n.samen_ort(4) if z == 21 else n.welt(n.BECHER[1] + Vector3(0, 0.3, -2.0)) if z == 22 else n.welt(n.MOND + Vector3(0, 0.3, -1.8)) if z == 123 else n.welt(n._tasten_ort() + Vector3(0, 0.3, -1.5))
		main._pose(stelle, n.mitte(), 0.0)
		main.zonen.sofort(stelle)
		await _warte(5.0)
		main._pose(stelle, n.mitte(), 0.0)
		await _warte(1.0)
		_pruef(n.wd_da() and n.node != null and is_instance_valid(n.wd_n), "Ereignis %d mittendrin %s" % [z, main.prog.spaet.get("wd")])
		match z:
			21:
				n.use(["n_fang", 41])
			22:
				n.use(["n_misch"])
				await _warte(9.0)
				n.use(["n_wahl", n._kugel_platz()])
			123:
				n.use(["n_mond", 0])
				await _warte(0.6)
				_pruef(n.wd_zahl(0) == 6, "kalter Schlag zählt nicht")
				for i in 2:
					n.use(["n_mond", 1])
					await _warte(0.8)
			24:
				var l: Array = n._stueck()
				for i in range(3, l.size()):
					n.use(["n_rohr", l[i]])
					await _warte(0.8)
		await _warte(4.0)
		_pruef(not n.wd_da(), "Ereignis %d fertig %s" % [z, main.prog.spaet.wd[str(z)]])
		_bild("ereignis%d" % z)
	var zl: Node = main.funktionen.zonenleute
	for i in [1, 2]:
		var p: Vector3 = zl.freund_orte(13)[i]
		main._pose(p + Vector3(0, 0.3, -1.5), p, 0.0)
		main.zonen.sofort(p)
		await _warte(3.0)
		zl.use(["ding", 13, i])
		await _warte(1.0)
	_pruef(int(main.prog.zf["13"][0]) == 1, "alter Freund: Gast hat die letzten Mützen %s" % [main.prog.zf["13"]])
