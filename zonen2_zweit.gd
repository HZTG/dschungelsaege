extends "res://tier_zweit.gd"
## Prüfung zu zweit, Runde 219: --host --port=7000 --zonen2zwei startet selbst ein zweites Spiel mit eigenem Datenordner.
## Der Gast geht allein zu den dreizehn neuen Orten in Zone 13 bis 25 und macht überall bis zum Höhepunkt mit. Danach muss bei beiden dasselbe
## im Spielstand stehen (ZONENZWEI ...). --zonenweg misst nur, wie viel an den sieben Wegen jeder Zone steht, und hört dann auf. --zonenzahl (mit Bild) geht alle Wege
## ab und zählt Zeichen-Aufrufe ohne und mit den neuen Orten.

const NAMEN := ["panda", "igel", "krebse", "sauna", "kraehen", "optiker", "klo", "echo", "karate", "statue", "tv", "esel", "zoll"]
const ORT := preload("res://spaetort.gd")

var durch := false


func _ready() -> void:
	name = "ZonenZweit"
	_lauf.call_deferred()


func _process(_d: float) -> void:
	pass


func _pruef(gut: bool, was: String) -> void:
	print("ZONENZWEI %s %s %s" % ["Host" if multiplayer.is_server() else "Gast", "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append(was)


func _stand() -> Dictionary:
	var d := {"geld": snappedf(main.money, 1.0)}
	for a in NAMEN:
		d[a] = main.prog.get("fern", {}).get(a)
	return d


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(5.0)
	fk = main.funktionen
	if "--zonenweg" in OS.get_cmdline_user_args() or "--zonenzahl" in OS.get_cmdline_user_args():
		main.unlocked_zone = main.MAX_ZONE
		if "--zonenzahl" in OS.get_cmdline_user_args():
			await _zahl()
		else:
			await _wege()
		get_tree().quit()
		return
	if not multiplayer.is_server():
		await _gast()
		if not durch:
			fehler.append("der Gast ist mittendrin stehen geblieben")
		gast_fertig.rpc_id(1, fehler)
		await _warte(1.0)
		get_tree().quit()
		return
	main.unlocked_zone = main.MAX_ZONE
	main.prog.erase("fern")
	main.sync_prog.rpc(main.prog)
	var alt := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", ProjectSettings.globalize_path("user://") + "gast")
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=" + str(main.PORT), "--zonen2zwei"])
	OS.set_environment("XDG_DATA_HOME", alt)
	_pruef(await _bis(func(): return has_meta("fertig"), 600.0), "Gast ist fertig geworden")
	print("ZONENZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	await _warte(1.0)
	get_tree().quit()


func _gast() -> void:
	for a in NAMEN:
		var m: Node = fk.get("fern_" + a)
		if not await _bis(func(): return m.node != null and m.node.visible, 60.0):
			_pruef(false, "%s steht im Wald" % m.name_da)
			continue
		var hier := Vector3(m.fokus.x, 0.3, m.fokus.z - 2.0)
		_hin(m, hier)
		_pruef(await _bis(func(): return m.entdeckt(), 8.0), "%s entdeckt" % m.name_da)
		var los := Time.get_ticks_msec()
		match a:
			"panda":
				m.will()
				await _warte(m.FERTIG + 1.0)
			"karate":
				var gerufen := [false]
				var horch := func(was: String, _d: Array): if was == "ha": gerufen[0] = true
				m.gehoert.connect(horch)
				m.will()
				await _bis(func(): return gerufen[0], 8.0)
				m.will()
				m.gehoert.disconnect(horch)
			_:
				for k in m.schritte:
					if a == "krebse":
						_hin(m, m._platz_f(k % 3) + Vector3(0, 0.3, -1.0))
						await _warte(0.8)
					m.will(k % 3 if a == "krebse" else 0)
					var soll: int = (k + 1) % int(m.schritte)
					await _bis(func(): return m.x("s") == soll, 4.0)
					await _warte(m.pause + 0.2)
		_pruef(await _bis(func(): return m.x("n") == 1, 20.0), "%s bis zum Höhepunkt (%.0f s)" % [m.name_da, (Time.get_ticks_msec() - los) / 1000.0])
	for v in 6:   # das Geld kommt nur ab und zu herüber
		host_stand = {}
		frage.rpc_id(1)
		await _bis(func(): return not host_stand.is_empty(), 5.0)
		if _stand() == host_stand:
			break
		await _warte(1.0)
	_pruef(_stand() == host_stand, "gleicher Stand: Gast %s, Host %s" % [_stand(), host_stand])
	durch = true


func _hin(m: Node, l: Vector3) -> void:
	main.local_player.global_position = m.wo(l)


# ---------------------------------------------------------------- Lücken messen

func _wege() -> void:
	var neu := NAMEN.map(func(a): return fk.get("fern_" + a))
	for i in 600:   # die Plätze suchen sich nach und nach
		if fk.module.all(func(m): return m.get("sicht") == null or m.node == null or m.node.visible):
			break
		await _warte(0.1)
	for z in range(1, main.MAX_ZONE + 1):
		var alt_: Array = ORT.sehenswert(main, z, neu)
		var dazu: Array = neu.filter(func(m): return m.wild == z).map(func(m): return m.node.position)
		print("WEGE Zone %d Orte %d Länge %.0f m | leere Wege %d -> %d | längste Lücke %.0f -> %.0f m | %s" % ([z, alt_.size(), _laenge(z)] + _luecke(z, alt_, dazu)))


func _laenge(z: int) -> float:
	var l := 0.0
	for k in main.TRAILS:
		l += ORT.am_weg(main, k, main.ZR[z - 1]).distance_to(ORT.am_weg(main, k, main.ZR[z]))
	return l / main.TRAILS


## [Wege ohne einen Ort vorher, nachher, längste Lücke vorher, nachher, je Weg wie viele]
func _luecke(z: int, alt_: Array, dazu: Array) -> Array:
	var leer := [0, 0]
	var lang := [0.0, 0.0]
	var je := []
	for k in main.TRAILS:
		for v in 2:
			var orte: Array = alt_ if v == 0 else alt_ + dazu
			var nah: Array = orte.filter(func(o): return range(0, 101, 4).any(func(t): return main._flat(o).distance_to(main._flat(ORT.am_weg(main, k, lerpf(main.ZR[z - 1], main.ZR[z], t / 100.0)))) < ORT.WEG_SICHT))
			if nah.is_empty():
				leer[v] += 1
			var luft := 0.0
			for t in range(0, 101, 2):
				var p := ORT.am_weg(main, k, lerpf(main.ZR[z - 1], main.ZR[z], t / 100.0))
				if not nah.any(func(o): return main._flat(o).distance_to(main._flat(p)) < ORT.WEG_SICHT):
					luft += _laenge(z) / 50.0
					lang[v] = maxf(lang[v], luft)
				else:
					luft = 0.0
			if v == 1:
				je.append(nah.size())
	return [leer[0], leer[1], lang[0], lang[1], je]


# ---------------------------------------------------------------- Zeichen-Aufrufe auf allen Wegen

func _zahl() -> void:
	main.day_time = 0.45
	main.draussen.klima.force = "trocken"
	fk.kapitel.set_process(false)
	for z in range(13, main.MAX_ZONE + 1):
		var m: Node = fk.module.filter(func(o): return o.get_script().get_base_script() == ORT and o.wild == z)[0]
		var summe := [0.0, 0.0]
		var hoch := [0, 0]
		var nah := 0
		for k in main.TRAILS:
			for t in 6:
				var p := ORT.am_weg(main, k, lerpf(main.ZR[z - 1], main.ZR[z], (t + 0.5) / 6.0))
				main._pose(p + Vector3(0, 0.1, 0), ORT.am_weg(main, k, lerpf(main.ZR[z - 1], main.ZR[z], (t + 1.0) / 6.0)) + Vector3(0, 1.5, 0), 0.0)
				main.zonen.sofort(p)
				main.world_event = ""
				await _warte(0.6)
				if m.drin == null:
					var n := await _rufe()
					for v in 2:
						summe[v] += n
						hoch[v] = maxi(hoch[v], n)
					continue
				nah += 1
				for v in 2:
					m.drin.visible = v == 1
					var n := await _rufe()
					summe[v] += n
					hoch[v] = maxi(hoch[v], n)
		print("ZONENZAHL Zone %d im Mittel %.0f -> %.0f (%+.1f %%), höchster Wert %d -> %d (%+.1f %%), Ort in der Nähe an %d von %d Stellen" % [z, summe[0] / (6 * main.TRAILS), summe[1] / (6 * main.TRAILS), 100.0 * (summe[1] / summe[0] - 1.0), hoch[0], hoch[1], 100.0 * (float(hoch[1]) / hoch[0] - 1.0), nah, 6 * main.TRAILS])


func _rufe() -> int:
	var a := []
	for i in 5:
		await get_tree().process_frame
		a.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	a.sort()
	return a[1]
