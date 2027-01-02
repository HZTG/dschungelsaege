extends Node
## Update 158 Pause: wer allein spielt und das Esc-Fenster aufmacht, hält die Welt wirklich an. Mit Freunden läuft sie weiter.
## Angehalten wird doppelt: get_tree().paused für alle Knoten und time_scale 0, weil sonst jeder create_timer() weiterliefe.
## Dieser Knoten und das Fenster laufen weiter, dazu die Vermittlung und der LAN-Ruf: Freunde finden die Welt auch in der Pause.
## Verbindungen nimmt Godot in der Pause an; kommt jemand, geht die Welt sofort weiter.
## Auch hier: "Ich stecke fest" (setzt die Figur auf den nächsten Weg).

const FENSTER := "einstellungen"
const LP := preload("res://lagerplan.gd")

var main: Node
var an := false
var erlaubt := OS.get_cmdline_user_args().is_empty()  # Testläufe sollen nie stehen bleiben
var tempo := 1.0           # time_scale vor der Pause (Zeitlupe)
var lan_ms := 0
var weg := false            # Handy: gerade in einer anderen App
var uhr_ms := 0            # bis hierhin sind die Fristen schon verschoben


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(func(_id): setzen(false))
	if "--pausetest" in OS.get_cmdline_user_args():  # Host hält an, ein zweites Spiel tritt bei
		_beitritt_test()


func _exit_tree() -> void:
	setzen(false)


## Runde 208: Anruf oder andere App am Handy. Das Spiel bekommt dann keine Bilder mehr, die Uhr läuft aber weiter
func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_PAUSED and main and main.in_game and allein() and not an:
		weg = true
		uhr_ms = Time.get_ticks_msec()
	elif was == NOTIFICATION_APPLICATION_RESUMED and weg:
		weg = false
		if main.in_game and not an:
			_fristen()


func soll() -> bool:
	return erlaubt and main.in_game and main.overlay_kind == FENSTER and allein() and not main.update_laeuft


func allein() -> bool:
	return multiplayer.has_multiplayer_peer() and multiplayer.is_server() and main.players_node.get_child_count() == 1


func _process(_delta: float) -> void:
	if an != soll():
		setzen(not an)
	if not an:
		return
	var echt := (Time.get_ticks_msec() - uhr_ms) / 1000.0
	_fristen()
	main.meld._process(minf(echt, 0.1))  # Runde 211: Antworten auf Knöpfe ("Code kopiert") stehen sonst still wie die Welt
	if Engine.time_scale != 0.0:  # eine Zeitlupe ging in der Pause zu Ende
		tempo = Engine.time_scale
		Engine.time_scale = 0.0
	if Time.get_ticks_msec() - lan_ms > 1000:
		lan_ms = Time.get_ticks_msec()
		main._lan_tick(1.0)


func setzen(ein: bool) -> void:
	if ein == an:
		return
	an = ein
	if ein:
		uhr_ms = Time.get_ticks_msec()
	else:
		_fristen()
	var modus := Node.PROCESS_MODE_ALWAYS if ein else Node.PROCESS_MODE_INHERIT
	for n in [main.overlay_layer, main.einladen, main.menues]:
		if is_instance_valid(n):
			n.process_mode = modus
	if ein:
		if main.touch:  # sonst blieben Stick und Knöpfe am Handy über dem Pausenfenster stehen, die Welt hält ja noch im selben Bild an
			main.touch._process(0.0)
		tempo = Engine.time_scale
		Engine.time_scale = 0.0
	else:
		Engine.time_scale = tempo
	get_tree().paused = ein


## Update 196: Wirkungen, Ladezeiten und die Expedition rechnen mit der echten Uhr. In der Pause rückt ihr Ende deshalb in jedem Bild
## mit, so stimmt auch, was von hier aus gespeichert wird.
func _fristen() -> void:
	var ms := Time.get_ticks_msec() - uhr_ms
	uhr_ms += ms
	for d in main.buffs.values():
		for b in d:
			d[b] += ms / 1000.0
	for d in [main.my_buffs, main.faehig.bereit_ms, main.faehig.wut_ms]:
		for k in d:
			d[k] += ms
	main.handwerk.axt_cd_ms += ms
	if main.funktionen and main.juke:
		main.funktionen.bandheld.verschieben(ms)
	if main.waechter.exp_ende > 0.0:
		main.waechter.exp_ende += ms / 1000.0


## main bekommt in der Pause keine Eingaben: Tasten belegen und Fenster zu geht deshalb hier durch
func _input(event: InputEvent) -> void:
	if main.rebinding == "" and vollbild_taste(event):  # hier, weil es auch im Hauptmenü und in der Pause gehen muss
		get_viewport().set_input_as_handled()
		main._set_cfg("vollbild", not bool(main.cfg.vollbild))
		if main.overlay_kind == FENSTER:
			main._fill_overlay()
		return
	if an and main.rebinding != "":
		main._input(event)


## F11 (umbelegbar) oder Alt+Enter
func vollbild_taste(event: InputEvent) -> bool:
	if main.mobile or not event is InputEventKey or not event.pressed or event.echo:
		return false
	if event.alt_pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		return true
	if event.unicode > 0 and get_viewport().gui_get_focus_owner() is LineEdit:  # auf einen Buchstaben gelegt und er tippt gerade
		return false
	return event.is_action_pressed("vollbild")


func _unhandled_input(event: InputEvent) -> void:
	if an:
		main._unhandled_input(event)


# ---------------------------------------------------------------- Esc-Fenster (main._fill_settings)

func fenster(body: Node) -> void:
	if main.welten:
		main.welten.knipsen()
	var host: bool = multiplayer.has_multiplayer_peer() and multiplayer.is_server()
	var g: VBoxContainer = main.guistil.blatt(body)
	var oben := HBoxContainer.new()
	oben.add_theme_constant_override("separation", 12)
	g.add_child(oben)
	var l: Label = main.guistil._label(oben if main.mobile else g, "Pause. Die Welt wartet auf dich." if allein() else "Die Welt läuft weiter, du spielst mit Freunden.", 20, main.guistil.INK, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main._btn(oben, "Ich stecke fest", true, feststecken)
	var hin: Label = main.guistil._label(g, "Der Bericht ist kopiert. Füg ihn in eine Nachricht an den ein, der das Spiel baut, am besten mit einem Bildschirmfoto. Von allein wird nichts verschickt." if main.mobile
			else "Der Text ist kopiert, das Bild liegt daneben im Ordner. Schick beides dem, der das Spiel baut. Von allein wird nichts verschickt.", 17, main.guistil.INK)
	hin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hin.visible = false
	main._btn(oben, "Fehler melden", true, func():
		await main.absturz.melden()
		if is_instance_valid(hin):
			hin.visible = true)
	main._update_suchen_knopf(oben)
	main.sprache_knopf(oben)
	if not main.mobile:  # das Fenster ist am PC schmaler: Satz oben, darunter die Knöpfe über die ganze Breite
		g.move_child(l, 0)
		for b in oben.get_children():
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not host or main.welten == null:
		return
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	g.add_child(r)
	main.guistil._label(r, "Dein Camp heißt", 18, main.guistil.INK).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var e := LineEdit.new()
	e.text = main.welten.gezeigter_name()
	e.secret = main.SPRACHE.verdecken(e.text) != e.text
	e.max_length = main.welten.SPEICHER.NAME_LANG
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.04, 0.02)
	sb.border_color = main.guistil.HOLZRAND
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(8)
	e.add_theme_stylebox_override("normal", sb)
	for c in ["font_color", "caret_color"]:
		e.add_theme_color_override(c, main.guistil.INK)
	r.add_child(e)
	var b: Button = main._btn(r, "Umbenennen", true, func(): pass)
	var tun := func(_t := ""):
		b.text = "Fertig!" if main.welten.benennen(e.text) else "Der Name fehlt"
		e.text = main.welten.gezeigter_name()
	b.pressed.connect(tun)
	e.text_submitted.connect(tun)


# ---------------------------------------------------------------- Ich stecke fest

func feststecken() -> void:
	var lp = main.local_player
	if lp == null:
		return
	main.open_overlay("")
	setzen(false)
	var me := multiplayer.get_unique_id()
	if main.laster and main.laster.platz_von(me) >= 0:
		main.laster.req_aussteigen.rpc_id(1)
		await get_tree().create_timer(0.4).timeout  # erst sagt der Gastgeber, dass der Sitz frei ist
	if main.draussen and main.draussen.bahn.platz_von(me) >= 0:
		main.draussen.bahn.req_aus.rpc_id(1)
		await get_tree().create_timer(0.4).timeout
	if main.funktionen.team.quatsch.traeger_von(me) != 0:  # huckepack: sonst hängt er gleich wieder oben
		main.funktionen.team.quatsch.req_quatsch.rpc_id(1, "runter", 0)
		await get_tree().create_timer(0.4).timeout
	var ort := weg_bei(lp.global_position)
	lp.ride_t = -1.0
	main.ride_kind = ""
	lp.hook_t = 0.0
	lp.push = Vector3.ZERO
	lp.stuck = false
	lp.velocity = Vector3.ZERO
	lp.global_position = ort
	main.play_sfx("pop", null, 0.0, 0.8)
	main.meld.sofort("Du stehst wieder auf dem Weg. " + _wie_weiter())


## Dasselbe Ziel wie auf der Karte oben rechts
func _wie_weiter() -> String:
	var z: Dictionary = main.hud2.quests.naechstes()
	return "Dein nächstes Ziel: %s." % main.tr(z.titel)


## Nächster freier Punkt auf einer Straße oder einem Trampelpfad, immer in offenen Zonen. Aus der Mine, vom Wasser und von den Inseln: ins Camp.
func weg_bei(p: Vector3) -> Vector3:
	var r: float = main._eucl_c(p)
	if p.y < -3.0 or p.y > 40.0 or main._dist_c(p) > main.ZR[main.MAX_ZONE]:
		return main.SPAWN
	var orte := []
	for s in main.campwege.strecken:
		var a := Vector3(s[0].x, 0, s[0].z)
		var b := Vector3(s[1].x, 0, s[1].z)
		var q := Geometry3D.get_closest_point_to_segment(main._flat(p), a, b)
		orte.append(q)
		for d in [4.0, -4.0, 9.0, -9.0]:
			var q2: Vector3 = q + (b - a).normalized() * d
			if Geometry3D.get_closest_point_to_segment(q2, a, b).distance_to(q2) < 0.1:
				orte.append(q2)
	for k in main.TRAILS:
		for d in [0.0, 4.0, -4.0, 9.0, -9.0, 16.0, -16.0]:
			var w: float = maxf(r + d, main.ZR[0] + 3.0)
			var a: float = main.trail_angle(k, w)
			orte.append(main.CENTER + Vector3(cos(a), 0, sin(a)) * w)
	var flach: Vector3 = main._flat(p)
	orte.sort_custom(func(x, y): return flach.distance_squared_to(x) < flach.distance_squared_to(y))
	for q in orte:
		if main._dist_c(q) < main.ZR[main.unlocked_zone] - 3.0 and _frei(q):
			return q + Vector3(0, 0.6, 0)
	return main.SPAWN


## Platz für eine Figur und nichts darüber
func _frei(q: Vector3) -> bool:
	var raum: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var ab := PhysicsRayQueryParameters3D.create(q + Vector3(0, 12, 0), q + Vector3(0, -2, 0))
	ab.exclude = [main.local_player.get_rid()]
	var t := raum.intersect_ray(ab)
	if t.is_empty() or absf(t.position.y) > 0.8:
		return false
	var s := PhysicsShapeQueryParameters3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.6
	k.height = 1.9
	s.shape = k
	s.transform.origin = q + Vector3(0, t.position.y + 1.2, 0)
	s.exclude = ab.exclude
	return raum.intersect_shape(s, 1).is_empty()


# ---------------------------------------------------------------- Prüfen (main --selftest, Host, allein)

## Runde 211: jeden Schalter, Schieber und jede Auswahl auf allen Seiten einmal verstellen. Kommt es in cfg an und steht es danach in der Datei?
func _regler_pruef() -> Array:
	var f := []
	var alt: Dictionary = main.cfg.duplicate(true)
	var tab: int = main.einst_tab
	for t in 5:
		var i := 0
		while true:
			main.einst_tab = t
			main._fill_overlay()  # manche Auswahl baut die Seite neu
			var da: Array = main.overlay_body.find_children("*", "Control", true, false).filter(func(n): return n is HSlider or n is OptionButton and not n.has_meta("nur_wahl") or n is Button and n.toggle_mode and n.theme_type_variation in ["AnKnopf", "AusKnopf"])
			if i >= da.size():
				break
			var r: Control = da[i]
			i += 1
			var name_: String = "Seite %d %s" % [t, r.get_parent().find_children("*", "Label", true, false).map(func(l): return l.text)]
			var vor: Dictionary = main.cfg.duplicate(true)
			if r is HSlider:
				r.value = r.min_value if r.value > r.min_value else r.max_value
			elif r is OptionButton:
				r.item_selected.emit((r.selected + 1) % r.item_count)
			else:
				r.button_pressed = not r.button_pressed
			var neu: Array = vor.keys().filter(func(k): return main.cfg[k] != vor[k])
			var cf := ConfigFile.new()
			main.SPEICHER.cfg_lesen(cf, main.SETTINGS_PATH)
			if neu.is_empty() or neu.any(func(k): return cf.get_value("einstellungen", k, null) != main.cfg[k]):
				f.append("regler %s: %s" % [name_, neu])
		if i < 2:
			f.append("regler Seite %d ist leer" % t)
	# Alles wie am Anfang: die Einstellungen ja, Name, Aussehen, Sprache und Gemerktes nein
	var bleibt := {"name": "Prüfer", "skin": 2, "look": 1, "sprache": 1, "merk": {"x": 1}, "tut": 3, "toene": {"pop": "gut"}}
	main.cfg.merge(bleibt.merged({"vol": 5.0, "keys": {"springen": [KEY_P]}, "farb": 2}), true)
	var karte := [main.save_path, main.einladen.gemerkt.duplicate(true)]
	main.einst_anfang()
	for k in main.EINST_WERTE:
		if not main.cfg.has(k) or main.cfg[k] != main.cfg_anfang.get(k):
			f.append("anfang: %s ist %s" % [k, main.cfg.get(k)])
	if not main.cfg.keys.is_empty() or bleibt.keys().any(func(k): return main.cfg[k] != bleibt[k]) or karte != [main.save_path, main.einladen.gemerkt]:
		f.append("anfang: zu viel oder zu wenig zurückgestellt")
	main.cfg.merge(alt, true)
	main._load_settings()
	main._save_settings()
	main.einst_tab = tab
	main._fill_overlay()
	await get_tree().process_frame
	return f


func _klotz(o: Vector3, gr: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = gr
	c.shape = x
	b.add_child(c)
	main.add_child(b)
	b.global_position = o
	return b


func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var ort: Vector3 = lp.global_position
	erlaubt = true
	main.open_overlay(FENSTER)
	await get_tree().process_frame
	await get_tree().process_frame
	var t0: float = main.autosave_acc
	var tag: float = main.day_time
	var wecker := [false]
	get_tree().create_timer(0.05).timeout.connect(func(): wecker[0] = true)
	if not an or not get_tree().paused:
		f.append("pause-an")
	var merk: Array = [main.my_buffs.duplicate(), main.buffs.duplicate(true), main.faehig.bereit_ms.duplicate(), main.waechter.exp_ende]
	var t_an := Time.get_ticks_msec()
	main.buffs[1] = {"speed": t_an / 1000.0 + 60.0}
	main.my_buffs["speed"] = t_an + 60000
	main.faehig.bereit_ms["ab_sog"] = t_an + 20000
	main.waechter.exp_ende = main.waechter._now() + 500.0
	uhr_ms = t_an
	main.meld.sofort("Code kopiert")
	for i in 40:
		await get_tree().process_frame
	OS.delay_msec(80)
	for i in 3:
		await get_tree().process_frame
	var jetzt := Time.get_ticks_msec()  # Update 196: 80 ms Pause und mehr, alles hat noch gleich viel Rest
	var rest := [main.buffs[1].speed - jetzt / 1000.0 - 60.0, (main.my_buffs.speed - jetzt - 60000) / 1000.0, (main.faehig.bereit_ms.ab_sog - jetzt - 20000) / 1000.0, main.waechter.exp_ende - main.waechter._now() - 500.0]
	if jetzt - t_an < 80 or rest.any(func(r): return absf(r) > 0.03):
		f.append("pause: Fristen laufen weiter %s" % [rest])
	main.my_buffs = merk[0]
	main.buffs = merk[1]
	main.faehig.bereit_ms = merk[2]
	main.waechter.exp_ende = merk[3]
	if main.meld.jetzt.get("text", "") != "Code kopiert" or main.meld.alter < 0.08 or not main.meld.karte.visible:  # Runde 211: Antworten auf Knöpfe kommen auch in der Pause
		f.append("pause: Meldung steht still %s %s" % [main.meld.jetzt, main.meld.alter])
	if wecker[0] or main.autosave_acc != t0 or main.day_time != tag:
		f.append("pause-steht %s %s" % [wecker, main.autosave_acc - t0])
	var gast: Node = main._spawn_player(99)  # jemand kommt dazu: läuft weiter, auch mit offenem Fenster
	await get_tree().process_frame
	await get_tree().process_frame
	if an or get_tree().paused or Engine.time_scale != 1.0:
		f.append("pause-zu-zweit")
	gast.free()
	await get_tree().process_frame
	await get_tree().process_frame
	if not an:
		f.append("pause-wieder-allein")
	f.append_array(await _regler_pruef())
	main.open_overlay("")
	await get_tree().process_frame
	await get_tree().process_frame
	if an or get_tree().paused or Engine.time_scale != 1.0:
		f.append("pause-aus")
	erlaubt = OS.get_cmdline_user_args().is_empty()
	# Eingeklemmt von allen Seiten: nach drei Sekunden Laufen ist man draußen. An einer Wand bleibt man stehen
	var frei_ort: Vector3 = main.CENTER + Vector3(0, 60, 0)
	var boden := _klotz(frei_ort + Vector3(0, -0.5, 0), Vector3(12, 1, 12))
	var wand := _klotz(frei_ort + Vector3(0, 1, 0.75), Vector3(1.8, 2, 0.6))
	lp.set_physics_process(false)
	lp.global_position = frei_ort + Vector3(0, 0.02, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var schieben := func():
		lp.klemm_ort = lp.global_position
		for i in 190:
			lp.velocity = Vector3(0, -1, 3)
			lp.move_and_slide()
			lp._freikommen(1.0 / 60.0, Vector2(0, 3))
	schieben.call()
	if main._flat(lp.global_position - frei_ort).length() > 0.3:
		f.append("freikommen: an der Wand versetzt %s" % [lp.global_position - frei_ort])
	lp.global_position = frei_ort + Vector3(0, 0.02, 0)
	var kiste := [wand, boden, _klotz(frei_ort + Vector3(0, 1, -0.75), Vector3(1.8, 2, 0.6)), _klotz(frei_ort + Vector3(0.75, 1, 0), Vector3(0.6, 2, 1.8)), _klotz(frei_ort + Vector3(-0.75, 1, 0), Vector3(0.6, 2, 1.8))]
	await get_tree().physics_frame
	await get_tree().physics_frame
	schieben.call()
	if main._flat(lp.global_position - frei_ort).length() < 1.0 or absf(lp.global_position.y - frei_ort.y) > 0.5:
		f.append("freikommen: sitzt noch fest %s" % [lp.global_position - frei_ort])
	for k in kiste:
		k.free()
	lp.set_physics_process(true)
	lp.global_position = ort
	# Ich stecke fest: von überall auf einen Weg in offenen Zonen
	await get_tree().physics_frame
	for p in [main.CENTER + Vector3(30, 0, 30), main.CENTER + Vector3(0, -200, 0), main._polar(1, 1.0, 0.5), main._polar(main.unlocked_zone, 2.3, 0.6), Vector3(9999, 0, 9999)]:
		var w := weg_bei(p)
		if main._dist_c(w) > main.ZR[main.unlocked_zone] or w.y > 1.5 or w.y < 0.0 or (w != main.SPAWN and not (main._on_trail(w, 3.0) or LP.auf_strasse(w, 0.5))):
			f.append("feststecken %s → %s" % [p, w])
	lp.global_position = ort
	# Vollbild: F11 und Alt+Enter ja, Enter allein und gehaltene Tasten nein
	for w in [[KEY_F11, false, false, true], [KEY_ENTER, true, false, true], [KEY_ENTER, false, false, false], [KEY_F11, false, true, false]]:
		var t := InputEventKey.new()
		t.keycode = w[0]
		t.physical_keycode = w[0]
		t.alt_pressed = w[1]
		t.echo = w[2]
		t.pressed = true
		if vollbild_taste(t) != (w[3] and not main.mobile):
			f.append("vollbild %s" % [w])
	if not main.BIND_NAMES.any(func(b): return b[0] == "vollbild"):
		f.append("vollbild: fehlt in BIND_NAMES")
	return f


## Kontrollbilder (--pausebild): in der Pause stehen auch die Wecker von main._shot, deshalb eigene Bilder
func posen() -> void:
	var tor := func(name_text: String, weit: float):
		main.welten.benennen(name_text)
		var lp = main.local_player
		lp.position = main.CENTER + Vector3(0.8, 0.5, LP.TOR_R + weit)
		lp.yaw = 0.0
		lp.pitch = 0.12
	main.shot_posen.append(["camp_name", tor.bind("Affenfels", 15.0)])
	main.shot_posen.append(["camp_name_lang", tor.bind("Zum brummigen Waschbären", 15.0)])
	main.shot_posen.append(["camp_name_weit", tor.bind("Adrians Holzcamp", 34.0)])
	for gr in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		main.shot_posen.append(["zurueck", func():
			main.ui_root.visible = true
			main.get_window().size = gr
			main.welten.bild_ms = -main.welten.BILD_ALLE_MS
			erlaubt = true
			main.einst_tab = -1
			main.open_overlay(FENSTER)
			for i in 40:
				await get_tree().process_frame
			(main.overlay_body.find_children("*", "Button", true, false).filter(func(x): return x.text == "Fehler melden")[0] as Button).pressed.emit()
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			main.get_viewport().get_texture().get_image().save_png("user://snap_pause_%d.png" % gr.y)
			var b: Texture2D = main.welten.bild(main.save_path)
			if b:
				b.get_image().save_png("user://snap_weltbild.png")
			erlaubt = false
			main.open_overlay("")
			await get_tree().process_frame
			await get_tree().process_frame])
	main.shot_posen.append(["feststecken", func():
		main.local_player.global_position = main._polar(1, 1.0, 0.5)
		feststecken()])
	main.shot_posen.append(["ladebild", func():
		main.menues.ladebild()
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		main.get_viewport().get_texture().get_image().save_png("user://snap_lade.png")
		await get_tree().create_timer(3.0).timeout])


func _beitritt_test() -> void:
	await get_tree().create_timer(6.0).timeout
	erlaubt = true
	main.open_overlay(FENSTER)
	for i in 5:
		await get_tree().process_frame
	print("PAUSETEST steht ", an, " ", get_tree().paused)
	while an:
		await get_tree().process_frame
	print("PAUSETEST läuft wieder, Spieler ", main.players_node.get_child_count(), " Fenster ", main.overlay_kind)
