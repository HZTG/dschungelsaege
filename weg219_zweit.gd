extends "res://leute_zweit.gd"
## Prüfung zu zweit (Runde 219): --host --port=7000 --wegzwei startet selbst ein zweites Spiel. Der Gast geht zu allen Auftritten am Weg in den Zonen 1 bis 12 (weg219.gd)
## und macht mit. Der Host zählt, beide sehen denselben Auftritt am selben Platz, und Boot und Liane sind bei beiden an derselben Stelle (LEUTEZWEI ...).

## Modul -> [Stand, der steigen muss, Auftritt, den der Gast dann sieht]
const SOLL := {"fern_reise": ["n", "foto"], "fern_zoll": ["n", "kontrolle"], "fern_fahrschule": ["v", ""], "fern_mucki": ["n", "flitsch"], "fern_rutsche": ["n", "noten"], "fern_stuehle": ["", "sammeln"],
	"fern_kahn": ["n", "wach"], "fern_duft": ["n", "sprueh"], "fern_klavier": ["n", "ab"], "fern_freibad": ["n", "welle"], "fern_schwinger": ["n", "flug"], "fern_gipfel": ["n", "oben"]}


func _ready() -> void:
	name = "Weg219Zweit"
	_lauf.call_deferred()


## Wo Boot und Liane gerade sind
@rpc("any_peer", "reliable")
func uhren() -> void:
	uhren_da.rpc_id(multiplayer.get_remote_sender_id(), main.zeit())


@rpc("authority", "reliable")
func uhren_da(t: float) -> void:
	set_meta("uhr", absf(t - main.zeit()))


func _host() -> void:
	main.unlocked_zone = 12
	main.day_time = 0.4
	main.prog["fern"] = {}
	for m in SOLL:
		fk.get(m).headless = false   # auch ohne Bildschirm alles aufbauen und bewegen
		await _bis("%s hat einen Platz" % m, func(): return fk.get(m).ort_da(), 40.0)
	var tor: String = Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("--port="))[0]
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", tor, "--wegzwei"])
	var t := 0.0
	while not has_meta("da") and t < 240.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		main.day_time = 0.4
	_pruef(has_meta("da"), "Gast ist da")
	if not has_meta("da"):
		return
	for nm in SOLL:
		var m: Node = fk.get(nm)
		var o: Vector3 = m.wo(Vector3(0, 0.3, -m.radius - 1.0))
		main.local_player.global_position = o + Vector3(1.2, 0, 0)
		_schicken(nm, o)
		var k: String = SOLL[nm][0]
		if k != "":
			await _bis("%s: Gast hat mitgemacht" % nm, func(): return m.x(k) > 0, 70.0)
		else:
			await _bis("%s: Gast ist dabei" % nm, func(): return m.ph != "" and -int(multiplayer.get_peers()[0]) in m.dabei, 40.0)
		if nm == "fern_freibad":   # zusammen springen, eine große Welle
			await _bis("freibad wieder frei", func(): return m.ruhe <= 0.0, 20.0)
			m.tat(1, 1)
			m.tat(multiplayer.get_peers()[0], 1)
			await _bis("freibad: zu zweit eine Welle über 1,80 m", func(): return m.x("k") >= 180, 5.0)
	_schicken("ende", main.local_player.global_position)
	await _bis("Gast ist fertig", func(): return has_meta("fertig"), 60.0)


func _gast() -> void:
	await _bis("Gast kennt die Plätze", func(): return main.prog.get("fk_platz", {}).has("FernGipfel"), 60.0)
	for m in SOLL:
		fk.get(m).headless = false
	gast_da.rpc_id(1)
	uhren.rpc_id(1)
	await _bis("die Uhren gehen gleich", func(): return float(get_meta("uhr", 9.0)) < 0.35)
	for nm in SOLL:
		await _auf_schritt(nm)
		var m: Node = fk.get(nm)
		await _bis("%s steht beim Gast" % nm, func(): return m.drin != null and m.node.visible, 20.0)
		if m.drin == null:
			continue
		var f: Array = main.prog.fk_platz[str(m.node.name)]
		_pruef(Vector2(m.node.position.x - f[0], m.node.position.z - f[1]).length() < 0.1, "%s am selben Platz" % nm)
		var soll: String = SOLL[nm][1]
		var gesehen := {}
		for i in 240:
			if m.akt != "":
				gesehen[m.akt] = true
			if nm == "fern_rutsche":
				if i == 0:
					m.use(["rutsch", 0])
			elif nm == "fern_freibad":
				if i == 0:
					m.use(["freibad", 0])
			elif nm == "fern_schwinger":
				if i == 0:
					m.use(["schwinger", 0])
			elif soll not in gesehen and (soll != "" or i % 4 == 0 and m.x("v") == 0):
				m.will(0)
			if soll in gesehen or soll == "" and m.x("v") > 0:
				break
			await _warte(0.22)
		_pruef(soll == "" or soll in gesehen, "Gast sieht %s: %s" % [nm, gesehen.keys()])
	await _auf_schritt("ende")
	_pruef(SOLL.keys().filter(func(n): return SOLL[n][0] != "" and fk.get(n).x(SOLL[n][0]) < 1).is_empty(), "Gast hat denselben Stand %s" % [main.prog.get("fern", {})])
