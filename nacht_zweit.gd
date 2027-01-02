extends Node
## Runde 217, zu dritt: --host --port=7217 --nachtzwei startet zwei weitere Spiele (Vorlage wald216_zweit.gd). Gast 1 spielt jedes Abenteuer der
## Nacht wirklich durch, Gast 2 kommt mittendrin dazu und muss denselben Stand sehen (NACHTZWEI ...).

var main: Node
var fk: Node
var rolle := 0
var fehler := []
var fertig := 0


func _ready() -> void:
	name = "NachtZwei"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rolle="):
			rolle = int(a.get_slice("=", 1))
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pruef(gut: bool, was: String) -> void:
	print("NACHTZWEI %d %s %s" % [rolle, "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append("%d: %s" % [rolle, was])


func _hin(p: Vector3) -> void:
	main.local_player.global_position = p + Vector3(0, 0.3, 0)
	main.local_player.velocity = Vector3.ZERO


func _bis(f: Callable, t: float) -> bool:
	while t > 0.0 and not f.call():
		await _warte(0.1)
		t -= 0.1
	return f.call()


@rpc("any_peer", "reliable")
func gast_fertig(f: Array) -> void:
	fehler.append_array(f)
	fertig += 1


func _gast_los(r: int) -> void:
	var war := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", OS.get_user_data_dir().path_join("nachtzwei_%d" % r))
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=%d" % main.PORT, "--nachtzwei", "--rolle=%d" % r])
	if war == "":
		OS.unset_environment("XDG_DATA_HOME")
	else:
		OS.set_environment("XDG_DATA_HOME", war)


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(4.0)
	fk = main.funktionen
	main.cfg["tut"] = main.tutor.FERTIG
	if rolle > 0:
		await call("_gast%d" % rolle)
		gast_fertig.rpc_id(1, fehler)
		await _warte(3.0)
		get_tree().quit()
		return
	main.unlocked_zone = 5
	main.prog.erase("wald216")
	var nr: Node = fk.nachtregie
	_gast_los(1)
	await _bis(func(): return main.players_node.get_child_count() == 2, 120.0)
	await _warte(6.0)
	for a in ["schlafwandler", "gespenst", "polarlicht", "nachtparty", "mondleiter"]:
		main.day_time = 0.85
		nr.gewesen = true
		_pruef(nr.starte(a, fk.stumpf.wegstelle(2)), a + " beginnt")
		if a == "polarlicht":
			_gast_los(2)
		if a == "nachtparty":           # nicht alle acht Runden
			await _bis(func(): return fk.nachtparty.st.get("ph", "") == "party", 60.0)
			fk.nachtparty.st["n"] = 5
		if a == "mondleiter":
			await _bis(func(): return fk.mondleiter.st.get("ph", "") == "bau", 60.0)
			await _warte(6.0)
			fk.mondleiter.st["n"] = 34.0
			await _bis(func(): return fk.mondleiter.st.get("ph", "") == "bereit", 90.0)
			_hin(fk.mondleiter.boden)
			await _warte(0.5)
			fk.mondleiter.req("rein", 0)
		var gut: bool = await _bis(func(): main.day_time = 0.85; return int(nr.stand("nacht").get(a, 0)) > 0, 170.0)
		_pruef(gut, "%s geschafft, Gast bekommt den Dank (%s)" % [a, fk.get(a).st.get("ph", "-")])
		await _warte(5.0)
		nr.beenden()
		await _warte(2.0)
	_pruef(main.local_player.global_position.y < 4.0 and main.local_player.ride_t < 0.0, "Host ist wieder unten")
	await _bis(func(): return fertig == 2, 60.0)
	_pruef(fertig == 2, "beide Gäste sind fertig (%d)" % fertig)
	print("NACHTZWEI ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	get_tree().quit()


func _an(a: String) -> Node:
	await _bis(func(): return fk.nachtregie.dran == a and fk.get(a).laeuft(), 240.0)
	_pruef(fk.nachtregie.dran == a, a + " ist beim Gast da")
	return fk.get(a)


func _gast1() -> void:
	var lp = main.local_player
	var m: Node = await _an("schlafwandler")
	_hin(m.st.p + Vector3(1.0, 0, 0))
	await _warte(0.8)
	m.use(["hand", 0])
	await _bis(func(): return m.st.ph == "hand", 4.0)
	_pruef(m.st.ph == "hand", "hält die Hand")
	for i in 400:
		if m.st.get("ph", "") != "hand":
			break
		var ri: Vector3 = main._flat(m.st.bett - lp.global_position).normalized()
		var war: Vector3 = lp.global_position
		lp.global_position = war.move_toward(m.st.bett + Vector3(0, 0.3, 0), 0.45)
		await _warte(0.1)
		if i % 25 == 0:
			var q_ := PhysicsShapeQueryParameters3D.new()
			var ku := SphereShape3D.new()
			ku.radius = 1.0
			q_.shape = ku
			q_.transform.origin = lp.global_position + Vector3(0, 1.1, 0)
			print("SPUR %d gast %s wandler %s bett %s ph %s um mich %s" % [i, lp.global_position.snapped(Vector3.ONE * 0.1), m.st.p.snapped(Vector3.ONE * 0.1), m.st.bett.snapped(Vector3.ONE * 0.1), m.st.ph, lp.get_world_3d().direct_space_state.intersect_shape(q_, 6).map(func(r): return [str(r.collider.get_path()).right(50), r.collider.get_meta_list()])])
		if main._flat(lp.global_position - war).length() < 0.2:   # ein Stamm: außen herum
			var quer := randf_range(1.0, 2.2) * (1.0 if randf() < 0.5 else -1.0)
			for k in randi_range(3, 10):
				lp.global_position += ri.rotated(Vector3.UP, quer) * 0.45
				await _warte(0.1)
	await _warte(0.5)
	if m.st.ph == "bett":
		_hin(m.st.bett + Vector3(2.0, 0, 0))
		await _warte(0.6)
		m.use(["decke", 0])
		await _warte(0.6)
	_pruef(m.st.get("ph", "") == "zu", "zugedeckt (%s, noch %.1f m, Gast %.1f m)" % [m.st.get("ph", ""), m.st.get("p", m.st.get("bett", Vector3.ZERO)).distance_to(m.st.get("bett", Vector3.ZERO)), main._flat(lp.global_position).distance_to(m.st.get("bett", Vector3.ZERO))])
	m = await _an("gespenst")
	await _warte(1.0)
	_hin(m.st.b + (m.st.o - m.st.b).normalized() * 2.0)
	await _bis(func(): return m.st.ph == "redet", 8.0)
	for i in 4:
		await _warte(0.9)
		m.use(["sag", i])
	await _bis(func(): return m.st.ph == "uebt", 3.0)
	_pruef(m.st.ph == "uebt", "Bettina übt (%s)" % m.st.ph)
	_hin(m.st.b + Vector3(2.0, 0, 1.0))
	for i in 140:
		if m.st.get("ph", "") != "uebt":
			break
		if lp.is_on_floor():              # sonst steigt er bei jedem Mal höher
			lp.velocity.y = 9.0
		await _warte(0.4)
	_pruef(m.st.get("ph", "") in ["spukt", "froh"], "Bettina spukt")
	m = await _an("polarlicht")
	for k in 3:
		_hin(m.hier() + Vector3(1.5, 0, 0))
		await _bis(func(): return m.st.get("ph", "") == "reif", 25.0)
		await _warte(1.2)
		m.use(["ernte", 0])
		await _warte(0.8)
	_pruef(m.st.get("ph", "") == "ende", "drei Mal geerntet")
	m = await _an("nachtparty")
	_hin(m.st.tuer + (m.st.tuer - m.st.o).normalized() * 1.5)
	await _warte(2.5)
	m.use(["rein", 0])
	await _bis(func(): return m.st.ph == "party", 5.0)
	_pruef(m.st.ph == "party", "Igel lässt herein (%s)" % m.st.ph)
	_hin(m.st.o + Vector3(1.0, 0, 0))
	var u := 0.0
	while m.st.get("ph", "") == "party" and u < 60.0:
		match str(m.st.was):
			"spring":
				if lp.is_on_floor():
					lp.velocity.y = 9.0
			"dreh": lp.yaw += 0.5
			"schleich": Input.action_press("schleichen")
			"tanz": m.use(["tanz", 0])
			"lauf": lp.global_position = m.st.o + Vector3(cos(u * 2.0), 0.15, sin(u * 2.0)) * 2.0
		await _warte(0.1)
		u += 0.1
	_pruef(m.st.get("ph", "") == "finale", "Finale")
	m = await _an("mondleiter")
	_hin(m.st.o + m._richt() * Vector3(0.5, 0, 3.6))
	await _warte(1.0)
	m.use(["hallo", 0])
	await _bis(func(): return m.st.ph == "bau", 4.0)
	for i in 300:
		if m.st.get("ph", "") != "bau":
			break
		m.use(["halt" if float(m.st.wa) > 0.55 else "hau", 0])
		await _warte(0.45)
	_pruef(m.st.ph == "bereit", "Leiter fertig")
	m.use(["rein", 0])
	await _bis(func(): return m.st.ph == "oben", 60.0)
	_pruef(lp.global_position.y > 70.0 and lp.ride_t >= 0.0, "Gast ist oben (%.1f)" % lp.global_position.y)
	_pruef(m.st.korb.size() == 2, "zu zweit im Korb (%d)" % m.st.korb.size())
	await _warte(1.2)
	for i in 40:
		if m.st.get("ph", "") != "oben":
			break
		m.use(["dreh", 0])
		await _warte(0.45)
	await _bis(func(): return m.st.get("ph", "") == "fertig", 40.0)
	await _warte(1.0)
	_pruef(lp.global_position.y < 4.0 and lp.ride_t < 0.0, "Gast ist wieder unten (%.1f)" % lp.global_position.y)


## Kommt dazu, während das Polarlicht schon läuft
func _gast2() -> void:
	await _bis(func(): return fk.nachtregie.dran != "", 30.0)      # zwischen zwei Abenteuern ist kurz nichts los
	_pruef(fk.nachtregie.dran != "" and fk.nachtregie.modul_().laeuft(), "sieht, was gerade los ist (%s)" % fk.nachtregie.dran)
	await _bis(func(): return fk.nachtregie.dran == "mondleiter", 240.0)
	await _bis(func(): return fk.mondleiter.st.get("ph", "") == "fertig", 240.0)
	_pruef(fk.mondleiter.st.get("ph", "") == "fertig" and fk.mondleiter.st.korb.is_empty(), "sieht das Ende vom Mond")
	_pruef(int(fk.nachtregie.stand("nacht").get("mondleiter", 0)) == 1, "kennt den Stand der Nacht %s" % [fk.nachtregie.stand("nacht")])
