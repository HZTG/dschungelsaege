extends "res://tier_zweit.gd"
## Prüfung zu zweit, Runde 219: --host --port=7000 --zonen2zwei startet selbst ein zweites Spiel mit eigenem Datenordner.
## Der Gast geht allein zu den dreizehn neuen Orten in Zone 13 bis 25 und macht überall bis zum Höhepunkt mit. Danach muss bei beiden dasselbe
## im Spielstand stehen (ZONENZWEI ...). --zonenweg misst nur, wie viel an den sieben Wegen jeder Zone steht, und hört dann auf.

const NAMEN := ["panda", "igel", "krebse", "sauna", "kraehen", "optiker", "klo", "echo", "karate", "statue", "tv", "esel", "zoll"]
const SEHEN := 24.0            # so weit vom Weg sieht man einen Ort noch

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
	if "--zonenweg" in OS.get_cmdline_user_args():
		main.unlocked_zone = main.MAX_ZONE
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
		if fk.module.all(func(m): return not m is preload("res://fernort.gd") or m.node == null or m.node.visible):
			break
		await _warte(0.1)
	var sp: Node = main.draussen.spaet
	for z in range(1, main.MAX_ZONE + 1):
		var alt_: Array = []
		for k in sp.DINGE:
			if sp.zn(k) == z:
				alt_.append(sp.ort(k).p)
		for k in sp.WALDWUNSCH:
			if int(sp.WALDWUNSCH[k][0]) == z and sp.wald_orte().has(k):
				alt_.append(sp.wald_orte()[k].p)
		for m in fk.module:
			if m.get("wild") and int(m.wild) == z and m.node and m.node.visible and not m in neu:
				alt_.append(m.node.position)
		alt_.append(fk.zonenleute.ort(z).p)
		alt_.append(fk.musikanten.pos(z))
		for k in main.draussen.ecken.kreise():
			if main.zone_at(k[0]) == z:
				alt_.append(k[0])
		var dazu: Array = neu.filter(func(m): return m.wild == z).map(func(m): return m.node.position)
		print("WEGE Zone %d Orte %d Länge %.0f m | leere Wege %d -> %d | längste Lücke %.0f -> %.0f m | %s" % ([z, alt_.size(), _laenge(z)] + _luecke(z, alt_, dazu)))


func _punkt(k: int, q: float) -> Vector3:
	return main._at_q(main.trail_angle(k, main._eucl_c(main._at_q(main.trail_angle(k, q), q))), q)


func _laenge(z: int) -> float:
	var l := 0.0
	for k in main.TRAILS:
		l += _punkt(k, main.ZR[z - 1]).distance_to(_punkt(k, main.ZR[z]))
	return l / main.TRAILS


## [Wege ohne einen Ort vorher, nachher, längste Lücke vorher, nachher, je Weg wie viele]
func _luecke(z: int, alt_: Array, dazu: Array) -> Array:
	var leer := [0, 0]
	var lang := [0.0, 0.0]
	var je := []
	for k in main.TRAILS:
		for v in 2:
			var orte: Array = alt_ if v == 0 else alt_ + dazu
			var nah: Array = orte.filter(func(o): return range(0, 101, 4).any(func(t): return main._flat(o).distance_to(main._flat(_punkt(k, lerpf(main.ZR[z - 1], main.ZR[z], t / 100.0)))) < SEHEN))
			if nah.is_empty():
				leer[v] += 1
			var luft := 0.0
			for t in range(0, 101, 2):
				var p := _punkt(k, lerpf(main.ZR[z - 1], main.ZR[z], t / 100.0))
				if not nah.any(func(o): return main._flat(o).distance_to(main._flat(p)) < SEHEN):
					luft += _laenge(z) / 50.0
					lang[v] = maxf(lang[v], luft)
				else:
					luft = 0.0
			if v == 1:
				je.append(nah.size())
	return [leer[0], leer[1], lang[0], lang[1], je]
