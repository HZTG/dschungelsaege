extends Node
## Versteckter Kreativ-Modus (Adrian: "mach mir irgendwie nen kreativ modus rein, dass ich alles ordentlich testen kann,
## aber der muss versteckt sein"). [Strg]+[Umschalt]+[K], nur beim Gastgeber. Steht in keinem Menü und keinem Tipp.
## Beim Einschalten wird einmal gespeichert, danach nie mehr: der echte Spielstand bleibt, wie er war (main.save_game).

var main: Node
var an := false
var flug := false
var ein_schlag := false
const TEMPO := 16.0
const SCHNELL := 4.0
const ZEITEN := [["Morgen", 0.3], ["Mittag", 0.5], ["Abend", 0.72], ["Nacht", 0.95]]
const MENGE := 20


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed and event.shift_pressed and event.physical_keycode == KEY_K):
		return
	if main == null or not main.in_game:
		return
	get_viewport().set_input_as_handled()
	if not multiplayer.is_server():
		main.notify_local("Das geht nur bei dem, der die Welt gestartet hat.")
		return
	main.open_overlay("" if main.overlay_kind == "kreativ" else "kreativ")


func einschalten() -> void:
	if an:
		return
	main.save_game()
	an = true
	main.notify_local("Kreativ-Modus an. Ab jetzt wird nichts mehr gespeichert.")
	main._fill_overlay()


# ---------------------------------------------------------------- Fenster

func fuellen(ob: Node) -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "KREATIV-MODUS"
	if not an:
		g.kachel(ob, "f_zahnrad", g.GOLD, "Alles ausprobieren", "Dein Spielstand wird jetzt einmal gespeichert und danach in Ruhe gelassen. Was du hier änderst, ist beim nächsten Laden wieder weg.",
			[["Einschalten", true, einschalten]])
		return
	g.leiste(ob, "Bewegen und Fällen")
	var r: GridContainer = g.raster(ob, 4)
	_k(r, "Fliegen: %s" % _ja(flug), func(): flug = not flug)
	_k(r, "Ein Schlag fällt: %s" % _ja(ein_schlag), func(): ein_schlag = not ein_schlag)
	g.absatz(g.blatt(ob), "Fliegen: Leertaste hoch, Strg runter, Rennen-Taste für schnell. Du kommst dabei durch Wände.")
	g.leiste(ob, "Geld: %s   ·   Holz im Lager: %s" % [main.fmt(main.money), main.fmt(main.wood_store)])
	r = g.raster(ob, 5)
	for b in [["+1.000", 1e3], ["+100.000", 1e5], ["+10 Mio", 1e7]]:
		_k(r, b[0], func(): main.money += float(b[1]))
	_k(r, "Geld auf 0", func(): main.money = 0.0)
	_k(r, "+1.000 Holz", func(): main.wood_store += 1000)
	g.leiste(ob, "Zone %d   ·   Level %d" % [main.unlocked_zone, int(main.prog.get("lvl", 0)) + 1])
	r = g.raster(ob, 5)
	_k(r, "Nächste Zone", func(): zone(main.unlocked_zone + 1))
	_k(r, "5 Zonen weiter", func(): zone(main.unlocked_zone + 5))
	_k(r, "Alle Zonen", func(): zone(main.MAX_ZONE))
	_k(r, "+1 Level", func(): main.prog["lvl"] = int(main.prog.get("lvl", 0)) + 1)
	_k(r, "+10 Level", func(): main.prog["lvl"] = int(main.prog.get("lvl", 0)) + 10)
	g.leiste(ob, "Ausrüstung und Gebäude")
	r = g.raster(ob, 4)
	_k(r, "Nächste Axt", func(): main.tool_level = main.tool_ziel(main.tool_level))
	_k(r, "Beste Säge", func(): main.tool_level = (main.TOOL_TIERS.size() - 1) * 5)
	_k(r, "Nächste Waffe", func(): main.weapon_level = mini(main.weapon_level + 1, main.WEAPONS.size()))
	_k(r, "Alle Affen-Sachen", func():
		var a: Dictionary = main.prog.get("affen", {})
		for t in main.affen.REIHE:
			a[t] = true
		main.prog["affen"] = a)
	_k(r, "Fähigkeiten", func():
		for a in ["kapi", "gleiter", "haken"]:
			main.prog[a] = maxi(1, int(main.prog.get(a, 0)))
		for a in main.ABILITIES:  # nochmal drücken: alle eine Stufe höher
			main.prog[a] = mini(main.faehig.MAX_STUFE, int(main.prog.get(a, 0)) + 1))
	_k(r, "Alles gebaut", func(): main.baustellen.alles_bauen())
	_k(r, "Stationen ganz voll", func(): main.ausbau.voll())
	_k(r, "Nächste Camp-Stufe", func():
		if main.base_level < main.BASE_LEVELS.size():
			main.base_level += 1
			main._clear_camp.call_deferred(true))
	_k(r, "Je %d von allen Sachen" % MENGE, func():
		for k in main.ITEMS:
			main._give(1, k, MENGE))
	g.leiste(ob, "Tageszeit")
	r = g.raster(ob, 4)
	for z in ZEITEN:
		_k(r, z[0], func(): main.day_time = float(z[1]))
	g.leiste(ob, "Ereignisse")
	r = g.raster(ob, 4)
	for e in main.EVENTS:
		_k(r, str(main.EVENTS[e].name).capitalize(), func(): main.set_event.rpc(e, float(main.EVENTS[e].secs)))
	g.leiste(ob, "Hinspringen")
	r = g.raster(ob, 4)
	for o in orte():
		_k(r, o[0], func(): main.teleport_to(o[1]), false)


func _ja(b: bool) -> String:
	return "an" if b else "aus"


func _k(parent: Node, text: String, cb: Callable, danach := true) -> void:
	var b: Button = main._btn(parent, text, true, func():
		cb.call()
		if danach:
			main._send_team(0, "")
			main._fill_overlay())
	b.custom_minimum_size = Vector2(130, 46)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func zone(z: int) -> void:
	main.unlocked_zone = clampi(z, 1, main.probe.grenze())
	main.prog["waechter"] = maxi(int(main.prog.get("waechter", 0)), main.unlocked_zone)


## [Name, Punkt daneben]: Camp-Gebäude, besondere Orte, alle Zonen
func orte() -> Array:
	var out := [["Camp-Platz", main._flat(main.SPAWN)]]
	for st in main.station_pos:
		if main.BUILDINGS.has(st) and main.station_nodes.has(st) and is_instance_valid(main.station_nodes[st]):
			out.append([main.BUILDINGS[st].name, main.station_nodes[st].global_transform * Vector3(0, 0, -7.0)])
	for n in main.funktionen.orte:
		if is_instance_valid(n):
			out.append([String(n.name).capitalize(), n.global_transform * Vector3(0, 0, -7.0)])
	out.append(["Ewiger Hain", main.HAIN_POS + Vector3(main.HAIN_HALF + 3.0, 0, 0)])
	out.append(["Fabrik", main.FAB_POS + Vector3(-15, 0, 0)])
	out.append(["Inseln", main.DOCK_END + Vector3(0, 0, -2)])
	out.append(["Mine", main.mine_door() + main.mine_dir() * 2.0])
	out.append(["Geheime Hütte", main.GEHEIM_POS + Basis(Vector3.UP, main.GEHEIM_ROT) * Vector3(-3.0, 0, -7.5)])
	for z in range(1, main.MAX_ZONE + 1):
		out.append(["Zone %d" % z, main._truck_spots(z)[0] + Vector3(4.5, 0, 0)])
	return out


# ---------------------------------------------------------------- Fliegen (player._local_move)

func fliege(p: Node, delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if p._playing() else Vector2.ZERO
	var v := Basis.from_euler(Vector3(p.pitch, p.yaw, 0)) * Vector3(input.x, 0, input.y)
	if p._playing():
		v.y += float(Input.is_action_pressed("jump")) - float(Input.is_physical_key_pressed(KEY_CTRL))
	p.global_position += v * TEMPO * (SCHNELL if Input.is_action_pressed("sprint") else 1.0) * delta
	p.global_position.y = maxf(p.global_position.y, 0.1)
	p.velocity = Vector3.ZERO
	p.pivot.rotation = Vector3(p.pitch, p.yaw, 0)


# ---------------------------------------------------------------- Prüfen (main.selftest)

func selbsttest() -> Array:
	var f := []
	an = true
	var vorher := FileAccess.get_file_as_string(main.save_path)
	var geld: float = main.money
	print("MP kreativ.gd:161 ", main.money)
	main.money += 12345.0
	main.save_game()
	if FileAccess.get_file_as_string(main.save_path) != vorher:
		f.append("kreativ-speichert")
	print("MP kreativ.gd:165 ", main.money)
	main.money = geld
	var ov: Node = VBoxContainer.new()
	main.add_child(ov)
	fuellen(ov)
	if ov.get_child_count() < 12:
		f.append("kreativ-fenster")
	ov.queue_free()
	an = false
	return f
