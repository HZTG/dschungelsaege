extends Node
## Prüfung (Update 151): spielt das Tutorial am Handy von vorn bis hinten durch, nur mit Fingern auf dem Bildschirm (touch.gd).
## godot --path . -- --host --port=7000 --mobile --tutlauf [--vonoben] [--tutbild]   (frischer Spielstand: eigenes XDG_DATA_HOME)
## Update 225, am PC wie ein neuer Spieler, mit allen Filmen und ohne Abkürzung beim Geld: -- --host --port=7000 --anfang --tutlauf --tutspiel
## Abgekürzt wird nur das Warten: weite Wege springt die Figur, Geld und die nächste Zone kommen, wenn Lumi darauf wartet.

const ZEIT := 700.0        # Sekunden, dann gilt der Lauf als hängen geblieben
const PC_ZEIT := 900.0
const PC_SCHRITT := 100.0
const SCHRITT_ZEIT := 45.0   # bei einem Bild pro Sekunde (Bilder ohne Grafikkarte) zu knapp, dort nur einzelne Schritte mit --ab=NUMMER prüfen

var main: Node
var t := 0.0
var versuch := 0
var fehler := []
var alt_fenster := ""
var alt_meldung := " | "
var film_nr := 0
var film_war := 0.0


func _ready() -> void:
	var tu: Node = main.tutor
	main.get_window().size = Vector2i(1200, 540)
	if "--tutspiel" in OS.get_cmdline_user_args():
		await _pc()
		return
	await _warte(4.0)
	tu.von_vorn()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ab="):  # erst ab diesem Schritt
			tu.setze(int(a.substr(5)) - 1)
	if main.touch == null:  # Runde 217: am PC nur ansehen, die Finger gibt es dort nicht
		for i in tu.n():
			tu.setze(i)
			await _warte(0.6)
			if tu.ziel != Vector3.INF:
				_hin(tu.ziel, 4.0)
			await _warte(2.0)
			print("TUTLAUF PC Schritt %d  %s  [%s]" % [i + 1, tr(tu._satz()), main.interact.text])
			await _bild("%02d" % (i + 1))
		get_tree().quit(0)
		return
	var lp = main.local_player
	var args := OS.get_cmdline_user_args()
	for i in 1 if "--ichsicht" in args else (2 if "--vonoben" in args else 0):  # von hinten, Ich-Sicht, von oben
		await _tipp("sicht")
	var ab := 0.0
	var alt := ""
	while t < ZEIT:
		if tu.fertig():  # Update 158: der nächste Hinweis kommt (tutorial.alles) oder es war der letzte
			if tu._gesehen().size() >= tu.n() - tu.basis:
				break
			main.open_overlay("")
			if main.build_mode:
				main.toggle_build()
			await _warte(0.3)
			continue
		var i: int = tu.schritt()
		var d: Array = tu.schritte[i]
		var hier := "%d%s" % [i, tu.bau_k]
		if hier != alt:
			alt = hier
			ab = t
			versuch = 0
			print("TUTLAUF %5.0f s  Schritt %d/%d  %s  %s" % [t, i + 1, tu.n(), tu.bau_k, tr(tu.bau_satz if tu.bau_k != "" else d[1])])
			if i < tu.basis or tu.bau_k != "":
				await _bild("%02d%s" % [i + 1, tu.bau_k])
		if t - ab > SCHRITT_ZEIT * (3.0 if tu.bau_k != "" else 1.0):
			fehler.append("Schritt %d (%s %s) geht nicht: Figur %s, Ziel %s, Hinweis '%s', Lage %s" % [i + 1, d[3], tu.bau_k, lp.global_position, tu.ziel, main.interact.text, main.touch.lage()])
			tu.setze(i + 1)
		if bed_ohne_karre(str(d[3])):
			await _tipp("benutzen")  # Schubkarre abstellen, sonst ist der Knopf vergeben
		if main.overlay_kind != "" and not (d[3] in ["tool", "ausbau"]):
			await _tipp("zurueck")
		elif tu.bau_k != "":
			await _bauen(tu.bau_k)
		else:
			await _tu(str(d[3]), str(d[2]))
	if not tu.fertig():
		fehler.append("nicht fertig nach %d s, Schritt %d" % [t, tu.schritt() + 1])
	main.open_overlay("")
	await _warte(0.5)
	tu.oeffnen()  # das Handy-Kapitel im Tipps-Buch
	await _warte(1.0)
	await _bild("buch0")
	for i in 2:
		tu.blaettern(1)
		await _bild("buch%d" % (i + 1))
	print("TUTLAUF OK in %d s" % t if fehler.is_empty() else "TUTLAUF FAIL " + str(fehler))
	get_tree().quit(0 if fehler.is_empty() else 1)


func bed_ohne_karre(bed: String) -> bool:
	return bed != "karre" and main.holz2 != null and main.holz2.schiebe_ich()


func _process(delta: float) -> void:
	t += delta
	if "--tutspiel" in OS.get_cmdline_user_args() and main.film and main.film.an:  # aus jedem Film ein paar Bilder
		if main.film.t < film_war:
			film_nr += 1
			film_war = 0.0
		if int(main.film.t / 1.6) != int(film_war / 1.6):
			_bild("film%02d_%03d" % [film_nr, int(main.film.t * 10)])
		film_war = main.film.t
	# Protokoll: welche Fenster und Meldungen kommen in den ersten Minuten (Update 162)
	var f: String = main.overlay_kind + ("+film" if main.film and main.film.an else "")
	if f != alt_fenster:
		alt_fenster = f
		print("TUTFENSTER %5.0f s  %s" % [t, f if f != "" else "zu"])
	var m: String = main.meld.jetzt.get("titel", "") + " | " + main.meld.jetzt.get("text", "")
	if m != alt_meldung:
		alt_meldung = m
		if m != " | ":
			print("TUTMELDUNG %5.0f s  %s  (%d warten)" % [t, m, main.meld.schlange.size()])


## Maus und Tastatur. Jeder Schritt muss ohne Mogeln klappen: kein geschenktes Geld, kein Überspringen
func _pc() -> void:
	var tu: Node = main.tutor
	var lp = main.local_player
	if DisplayServer.get_name() == "headless":  # ohne Fenster lässt sich die Maus nicht fangen
		Engine.set_meta("tutspiel", true)
	Engine.time_scale = 1.0 if DisplayServer.get_name() == "headless" else 0.5  # ohne Grafikkarte nur wenige Bilder pro Sekunde
	while main.anfang.phase != "" or main.anfang.neu:
		if main.anfang.phase == "figur":
			await _warte(1.0)
			await _bild("figur")
			main.anfang._figur_zu()
		await _warte(0.5)
	var alt := -1
	var ab := t
	var raus := false
	while t < PC_ZEIT and int(main.cfg.tut) < tu.basis:
		await _warte(0.25)
		if main.film.an or main.anfang.aktiv():
			ab = t
			continue
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if main.overlay_kind == "" else Input.MOUSE_MODE_VISIBLE
		var i: int = tu.schritt()
		if i >= tu.basis:
			break
		var d: Array = tu.schritte[i]
		if i != alt:
			alt = i
			ab = t
			print("TUTSPIEL %5.0f s  Schritt %d/%d  %s  Ziel %s  Geld %.0f" % [t, i + 1, tu.basis, tr(tu.bau_satz if tu.bau_k != "" else tu._satz()), tu.ziel, main.money])
			await _bild("%02d" % (i + 1))
		if t - ab > PC_SCHRITT:
			fehler.append("Schritt %d (%s %s) hängt: Figur %s, Ziel %s, Hinweis '%s', Fenster '%s'" % [i + 1, d[3], tu.bau_k, lp.global_position, tu.ziel, main.interact.text, main.overlay_kind])
			await _bild("haengt")
			tu.setze(i + 1)
		if str(d[3]) == "carry" and not raus:  # wegrennen: das Seil hält
			raus = true
			var weit: float = tu.lf.weit
			lp.global_position = tu.lf.mitte + Vector3(0.707, 0, 0.707) * (weit - 1.0) + Vector3(0, 0.5, 0)
			lp.yaw = atan2(-0.7, -0.7)
			Input.action_press("move_forward")
			await _warte(1.5)
			await _bild("seil")
			Input.action_release("move_forward")
			if main._flat(lp.global_position).distance_to(tu.lf.mitte) > tu.lf.weit + 1.0:
				fehler.append("das Seil hält nicht: %.1f von %.1f" % [main._flat(lp.global_position).distance_to(tu.lf.mitte), tu.lf.weit])
		if main.schmiede2.aktiv():
			main.schmiede2.klick()
			continue
		if main.overlay_kind != "" and not str(d[3]) in ["tool", "ausbau"]:  # das Fenster vom letzten Schritt
			main.open_overlay("")
			continue
		if tu.bau_k != "":
			await _pc_e(tu.ziel, 3.0)
			continue
		match str(d[3]):
			"schauen":
				lp.yaw += 0.2
			"laufen", "rennen":
				await _pc_vor(0.8)
				lp.yaw += 0.9  # gleich neben dem Startplatz steht ein Totem im Weg
			"felled", "dick":
				if tu.ziel_baum >= 0:
					await _pc_hack(tu.ziel_baum)
			"carry", "sold", "store":
				if tu.ziel != Vector3.INF:
					_hin(tu.ziel, 3.0, versuch * 1.1)
					versuch += 1
					await _pc_vor(0.9)
			"tool":
				if main.overlay_kind == "":
					await _pc_e(tu.ziel, 2.4)
				else:
					await _bild("schmiedefenster")
					_pc_knopf("VERBESSERN")
					await _warte(0.5)
					main.open_overlay("")
			"ausbau":
				if main.overlay_kind == "":
					await _pc_e(tu.ziel, 4.2)
				elif main.overlay_kind != "truhe":
					main.open_overlay("")
				else:
					await _bild("lagerfenster")
					_pc_knopf("Ausbauen")
					await _warte(0.5)
	for f in main.tutor.lf.filmzeit:
		print("TUTSPIEL Film %s %.1f s" % f)
	if int(main.cfg.tut) < tu.basis:
		fehler.append("nicht fertig nach %d s" % t)
	await _warte(2.0)
	await _bild("ende")
	print("TUTSPIEL OK in %d s, Axt %d, Holzlager Stufe %d, Geld %.0f" % [t, main.tool_level, main.funktionen.lagerhaus.stufe(), main.money] if fehler.is_empty() else "TUTSPIEL FAIL " + str(fehler))
	get_tree().quit(0 if fehler.is_empty() else 1)


func _pc_vor(s: float) -> void:
	Input.action_press("move_forward")
	await _warte(s)
	Input.action_release("move_forward")


func _pc_hack(baum: int) -> void:
	var lp = main.local_player
	_hin(main.tree_pos(baum), main.tree_r(baum) + 1.5, versuch * 0.8)
	versuch += 1
	lp.pitch = -0.1
	await _warte(0.4)
	for w in [0.0, 0.15, 0.3, -0.15, -0.3]:
		lp.yaw += w
		await _warte(0.3)
		if main.aim_info.get("near", false):
			break
	Input.action_press("chop")
	var bis := t + 14.0
	while t < bis and main.t_state[baum] == 0 and not main.film.an:
		await _warte(0.3)
	Input.action_release("chop")


## davor stellen, hinschauen, [E]
func _pc_e(z: Vector3, abstand: float) -> void:
	if z == Vector3.INF:
		return
	_hin(z, abstand, versuch * TAU / 6.0)
	versuch += 1
	await _warte(0.5)
	if main.interact.ziel.is_empty():
		return
	for i in 12 if main.tutor.bau_k != "" and main.baustellen.offen().has(main.tutor.bau_k) else 1:
		for an in [true, false]:
			var e := InputEventAction.new()
			e.action = "interact"
			e.pressed = an
			Input.parse_input_event(e)
		await _warte(0.3)
	await _bild("e_" + str(main.tutor.schritt()) + main.tutor.bau_k)


func _pc_knopf(text: String) -> void:
	for b: Button in main.get_tree().root.find_children("*", "Button", true, false):
		if is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and (b.text.begins_with(text) or tr(b.text).begins_with(tr(text))):
			b.pressed.emit()
			return


## nur mit --tutbild: Kontrollbilder
func _bild(nm: String) -> void:
	if "--tutbild" in OS.get_cmdline_user_args():
		if not "--tutspiel" in OS.get_cmdline_user_args():
			await _warte(3.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://snap_tut_%s.png" % nm)


func _warte(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _tu(bed: String, zk: String) -> void:
	var lp = main.local_player
	var tu: Node = main.tutor
	match bed:
		"laufen":
			await _joystick(Vector2(0, -80), 0.6)
		"rennen":
			await _joystick(Vector2(0, -150), 0.8)
		"schauen":
			main.touch._tipp(1, _mitte(), true)
			main.touch._wisch(1, _mitte(), Vector2(200, 0))
			main.touch._tipp(1, _mitte(), false)
			await _warte(0.3)
		"sicht":
			for i in 3:  # einmal herum, dann wieder wie vorher
				await _tipp("sicht")
		"opa":  # stehen bleiben, die Szene mit Opa läuft
			await _warte(1.0)
		"felled", "dick":
			if tu.ziel != Vector3.INF:
				await _hacken(tu.ziel_baum)
		"ausbau":
			if main.overlay_kind == "":
				await _benutzen(tu.ziel)
			elif main.overlay_kind != "truhe":  # danebengegriffen (Kapitel-Tafel)
				await _tipp("zurueck")
			else:
				_pc_knopf("Ausbauen")
				await _warte(0.5)
		"carry", "sold", "store", "nah", "hebel":
			if bed in ["sold", "store"] and int(main.carry.get(main._my_id(), 0)) == 0:  # wieder Holz holen
				if tu.ziel_pos("stamm") == Vector3.INF:
					await _hacken(main._worker_find_tree(main.SPAWN))
				else:
					await _tu("carry", "stamm")
				return
			var z: Vector3 = tu.ziel_pos("stamm" if bed == "carry" else zk)
			if z == Vector3.INF:
				await _hacken(main._worker_find_tree(lp.global_position))
				return
			_hin(z, 4.0, versuch * 1.1)  # steht ein Baum im Weg: beim nächsten Mal von einer anderen Seite
			versuch += 1
			await _vor(1.2)
			await _warte(1.0)
		"karre", "upgbaum":
			if bed == "upgbaum" and DisplayServer.get_name() == "headless":  # meinbaum.gd sucht ohne Bild nicht nach dem Blick
				main.open_overlay("upgbaum")
			await _benutzen(tu.ziel)
		"tool":
			main.money = maxf(main.money, main.tool_price() * 2.0)
			if main.overlay_kind == "":
				await _benutzen(tu.ziel)
				await _warte(1.0)
			else:
				await _kaufen()
		"inv":
			await _tipp("rucksack")
		"werte":
			await _mehr("m_Werte")
		"bauen":
			await _mehr("m_Bauen")
			await _tipp("fertig")
		"zeit":  # zu Lumi gehen und [Benutzen]
			await _benutzen(main.tut_fee.global_position)


## hinlaufen und den Axt-Knopf halten (von oben hackt die Axt von allein)
func _hacken(baum: int) -> void:
	var lp = main.local_player
	_hin(main.tree_pos(baum), main.tree_r(baum) + 1.6)
	lp.pitch = -0.25
	await _vor(0.35)
	for w in [0.0, 0.15, 0.3, 0.45, 0.6, -0.15, -0.3]:  # die Kamera steht neben der Schulter: Fadenkreuz auf den Stamm wischen
		if lp.mob or main.aim_info.get("near", false):
			break
		_hin(main.tree_pos(baum), main.tree_r(baum) + 1.0)
		lp.pitch = -0.25
		lp.yaw += w
		await _warte(0.4)
	if not lp.mob:
		main.touch._tipp(0, main.touch._finde("axt"), true)
	await _warte(4.0)
	main.touch._tipp(0, Vector2.ZERO, false)


## Lumi zeigt auf eine Bautafel: bezahlen, dann mithämmern, bis es steht
func _bauen(k: String) -> void:
	var b: Node = main.baustellen
	main.unlocked_zone = maxi(main.unlocked_zone, int(b.BAU[k][1]))
	if not b.offen().has(k):
		main.money = maxf(main.money, b.preis(k))
		await _benutzen(b.tafel_ort(k))
		await _warte(0.5)
		if b.offen().has(k):
			print("TUTLAUF   Baumeister fängt an: ", k)
	else:
		var vorher: float = b.offen()[k][0]
		await _benutzen(b.tafel_ort(k))
		for i in 8:
			await _tipp("benutzen")
		if b.offen().has(k) and not b.has_meta("gemessen"):
			b.set_meta("gemessen", true)
			print("TUTLAUF   Mithämmern: %.1f -> %.1f s" % [vorher, b.offen()[k][0]])
		if b.offen().has(k):
			b.offen()[k][0] = minf(b.offen()[k][0], 3.0)  # die Bauzeit selbst wartet niemand ab


# ---------------------------------------------------------------- Finger

func _mitte() -> Vector2:
	return main.touch.size * Vector2(0.55, 0.3)


func _joystick(weg: Vector2, s: float) -> void:
	var p: Vector2 = main.touch.size * Vector2(0.12, 0.75)
	main.touch._tipp(0, p, true)
	main.touch._wisch(0, p, weg)
	await _warte(s)
	main.touch._tipp(0, p, false)
	await _warte(0.1)


## geradeaus, dahin, wo die Figur schaut (von oben heißt "hoch" auf dem Joystick immer Norden)
func _vor(s: float) -> void:
	var lp = main.local_player
	await _joystick(Vector2(-sin(lp.yaw), -cos(lp.yaw)) * 80.0 if lp.mob else Vector2(0, -80), s)


func _tipp(id: String) -> void:
	var p: Vector2 = main.touch._finde(id)
	if p == Vector2.INF:
		await _warte(0.3)
		return
	main.touch._tipp(0, p, true)
	await _warte(0.15)
	main.touch._tipp(0, p, false)
	await _warte(0.3)


## im offenen Fenster die Knöpfe der Reihe nach antippen, bis die Axt besser ist
func _kaufen() -> void:
	for b: Button in main.get_tree().root.find_children("*", "Button", true, false):
		if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled or b.text != "VERBESSERN":
			continue
		var p := b.get_global_rect().get_center()
		if not Rect2(Vector2.ZERO, main.touch.size).has_point(p):
			continue
		var wie := b.text
		main.touch._tipp(1, p, true)
		main.touch._tipp(1, p, false)
		await _warte(0.6)
		if main.tool_level >= 1 or main.overlay_kind == "":
			print("TUTLAUF   Knopf angetippt: ", wie, "  Axt-Stufe ", main.tool_level)
			return
	await _warte(0.5)


func _mehr(id: String) -> void:
	await _tipp("mehr")
	await _tipp(id)
	await _warte(0.5)


## vor z stellen und hinschauen
func _hin(z: Vector3, abstand: float, winkel := 0.0) -> void:
	var lp = main.local_player
	var weg: Vector3 = main._flat(main.FIRE_POS - z)
	weg = (weg.normalized() if weg.length() > 0.5 else Vector3.BACK).rotated(Vector3.UP, winkel)
	var p: Vector3 = main._flat(z) + weg * abstand
	p.y = main._ground_y(p, 0.0) + 0.3
	lp.global_position = p
	lp.velocity = Vector3.ZERO
	lp.yaw = atan2(weg.x, weg.z)
	lp.pitch = clampf(atan2(z.y + 1.2 - (p.y + 1.6), abstand), -0.7, 0.4)


## rundherum suchen, bis der Benutzen-Knopf etwas zu tun hat, dann drücken
func _benutzen(z: Vector3) -> void:
	if z == Vector3.INF:
		await _warte(0.3)
		return
	var i: int = main.tutor.schritt()
	for abstand in [2.4, 3.4, 1.6, 5.0, 6.5]:
		for w in 6:
			_hin(z, abstand, w * TAU / 6.0)
			await _warte(0.35)
			if main.interact.ziel.is_empty() or str(main.interact.ziel[0]) == "fk":  # Tafeln, die nur daneben stehen
				continue
			var war: String = str(main.interact.ziel) + " " + str(main.interact.text)
			await _tipp("benutzen")
			await _warte(0.4)
			if main.tutor.schritt() != i or main.overlay_kind != "" or (main.tutor.bau_k != "" and main.baustellen.offen().has(main.tutor.bau_k)):
				print("TUTLAUF   [Benutzen]: ", war)
				return
