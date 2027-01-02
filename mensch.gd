extends Node
## Prüfung (Update 224): die erste Stunde so, wie ein Mensch sie spielt. Kein Geschenk, kein Zeitraffer, er läuft und hackt selbst.
## godot --path . -- --host --port=7000 --anfang --simbotmensch --echt [--minuten=60] [--fotos]   (frischer Spielstand)
## Er folgt nur dem, was zu sehen ist: Lumi, Ziel-Karte, Pfeile, "Schon bezahlbar". Jede Zeile "MENSCH mm:ss" sagt, was gerade neu zu sehen ist.
## shortcut: Fenster liest er 3 Sekunden und kauft dann am Gebäude direkt, die Fenster selbst prüfen andere.

var main: Node
var minuten := 60.0
var t := 0.0
var war := {}
var tat := ""
var tat_t := 0.0
var haengt := 0.0
var haengt_ort := Vector3.ZERO
var seite := 1.0
var umweg := 0.0
var baum := -1
var weg_m := 0.0
var letzter := Vector3.ZERO
var texte_ms := []        # [Sekunde, Text] für "zwei auf einmal"
var foto_n := 0
var foto_ab := 0.0
var zu_t := 0.0
var e_ab := 0.0
var spruenge := 0
var minute := 0
var bilder := "user://snap_m"
var gast_ab := INF
var geld_alt := 0.0
var offen := []
var alle_meld := ""
var drop_t := {}
var sprung_ort := Vector3.INF
var stand := 0.0           # so lange will er los und kommt nicht von der Stelle
var stand_ort := Vector3.INF
var leer := {}             # Ziel -> wie oft vergeblich


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--minuten="):
			minuten = float(a.substr(10))
		elif a.begins_with("--bilder="):
			bilder = a.substr(9)
		elif a.begins_with("--gastnach="):
			gast_ab = float(a.substr(11)) * 60.0


## Ein ganz neuer Freund kommt dazu, mit eigenem leerem Spielstand
func _gast() -> void:
	gast_ab = INF
	sag("FREUND STARTET")
	var hier := ProjectSettings.globalize_path("user://")
	OS.set_environment("XDG_DATA_HOME", hier + "gast")
	var a := ["--path", ".", "--", "--join=127.0.0.1", "--port=%d" % main.PORT, "--deutsch", "--lowq", "--simbotmensch", "--echt", "--minuten=15", "--bilder=" + hier + "snap_gast"]
	if headless():
		a = ["--headless"] + a
	OS.create_process(OS.get_executable_path(), a + (["--fotos"] if "--fotos" in OS.get_cmdline_user_args() else []))


func _los() -> void:
	letzter = main._flat(main.local_player.global_position)
	for k in ["--ab2", "--ab2tief", "--ab3", "--ab4"]:
		if k in OS.get_cmdline_user_args():
			_ab_zwei(k)
	if headless():
		main.local_player.set_meta("reel", 1)  # ohne Fenster gibt es keine gefangene Maus, sonst steht er


## --ab2: gleich kurz vor die offene Hecke, mit dem, was man nach gut 35 Minuten hat. --ab2tief: 50 Bäume vor dem Wächter,
## --ab3: vor dem Wächter, --ab4: gleich nach dem Tor zu Zone 3
func _ab_zwei(ab: String) -> void:
	main.cfg.tut = main.tutor.FERTIG
	for k in main.baustellen.BAU:
		if int(main.baustellen.BAU[k][1]) <= (2 if ab == "--ab4" else 1):
			main.baustellen._gebaut()[k] = true
	main.stationen.auffrischen()
	main.prog.merge({"hecke": 2, "lvl": 1, "spielzeit": 2100.0}, true)
	if ab != "--ab2":
		main.unlocked_zone = 3 if ab == "--ab4" else 2
		main.prog.lvl = 2 if ab == "--ab2tief" else 3
		main.prog.xp = main.xp_need(2) - 50.0 if ab == "--ab2tief" else 0.0
		main.prog.spielzeit = 7200.0
		main.prog.erase("hecke")
	main.tool_level = {"--ab2": 3, "--ab2tief": 9}.get(ab, 10)  # so weit kommt man, bis das Level reicht
	main.bag_level = 3
	main.mill_level = 3
	main.money = 1600.0
	main._send_team(0, "")


func sag(was: String) -> void:
	print("MENSCH %02d:%02d Z%d %s  %s" % [int(t) / 60, int(t) % 60, main.unlocked_zone, main.fmt(main.money), was])


func _neu(k: String, v: String, foto := false) -> void:
	if str(war.get(k, "")) == _ohne_zahl(v):
		return
	war[k] = _ohne_zahl(v)
	if v == "":
		return
	sag("%s: %s" % [k, v.replace("\n", " / ")])
	if k in ["LUMI", "MELDUNG"]:
		for x in texte_ms:
			if t - x[0] < 2.5 and x[1] != k:
				sag("ZWEI AUF EINMAL (%s und %s)" % [x[1], k])
		texte_ms = texte_ms.filter(func(x): return t - x[0] < 2.5) + [[t, k]]
	if foto:
		_foto()


func _foto() -> void:
	if not "--fotos" in OS.get_cmdline_user_args() or t < foto_ab or DisplayServer.get_name() == "headless":
		return
	foto_ab = t + (12.0 if t < 300.0 else 25.0)
	await get_tree().create_timer(1.2).timeout
	foto_n += 1
	get_viewport().get_texture().get_image().save_png("%s%03d_%02d%02d.png" % [bilder, foto_n, int(t) / 60, int(t) % 60])


func _schauen() -> void:
	var tu: Node = main.tutor
	_neu("LUMI", tu.tafel_text.get_parsed_text() if tu.tafel and tu.tafel.visible else "", true)
	var m: Dictionary = main.meld.jetzt
	alle_meld = (alle_meld + str(m.get("text", "")) + str(m.get("zeile", ""))).right(1500) if not m.is_empty() and not str(m.get("text", "")) in alle_meld else alle_meld
	_neu("MELDUNG", (str(m.get("titel", "")) + " | " + str(m.get("text", ""))).trim_prefix(" | ") if not m.is_empty() else "", true)
	_neu("FENSTER", main.overlay_kind, true)
	_neu("FILM", "läuft" if main.film.an else "", true)
	var q: Node = main.hud2.quests
	if not q.ziel.is_empty():
		_neu("KARTE", "%s. %s [%s]" % [q.ziel.titel, q.ziel.text, q.ziel.ort], true)
		_neu("KARTE2", "%s %s" % [q.spar_lbl.text if q.spar_box.visible else "", q.kauf.text if q.kauf.visible else ""] if q.spar_box.visible or q.kauf.visible else "")
	_neu("EREIGNIS", main.world_event, true)
	_neu("NACHT", "ja" if main.is_night() else "", true)
	for z in [["LEVEL", main.weg_level()], ["ZONE", main.unlocked_zone]]:
		if int(war.get(z[0], -1)) != z[1]:
			war[z[0]] = z[1]
			sag("%s: %d" % z)
			_foto()


## Geld, das ohne ein Wort kommt: eine Belohnung, die keiner merkt
func _geld() -> void:
	if main.money > geld_alt + 0.5 and main.money - geld_alt >= main.unlocked_zone * 10.0:
		offen.append([t, main.money - geld_alt])
	geld_alt = main.money
	for e in offen.duplicate():
		if t - e[0] > 3.0:
			offen.erase(e)
			if str(main.fmt(e[1])) not in alle_meld:
				sag("STUMMES GELD +%s" % main.fmt(e[1]))


func _ohne_zahl(s: String) -> String:
	return RegEx.create_from_string("\\d+").sub(s, "#", true)


func _process(delta: float) -> void:
	if not main.in_game or main.local_player == null or main.hud2 == null or main.hud2.quests == null:
		return
	if t == 0.0:
		_los()
	t += delta
	_schauen()
	_geld()
	if t > gast_ab:
		_gast()
	var lp = main.local_player
	weg_m += minf(main._flat(lp.global_position).distance_to(letzter), 2.0)
	letzter = main._flat(lp.global_position)
	if int(t / 60.0) > minute:
		minute = int(t / 60.0)
		sag("MINUTE %d  Axt %d  Level %d  Rucksack %d/%d  gelaufen %d m  tut %d  macht %s  bei %s  noch %d Bäume  Bilder/s %d" % [minute, main.tool_level, main.weg_level(), int(main.carry.get(main._my_id(), 0)), main.bag_cap(), roundi(weg_m), main.tutor.schritt(), tat, Vector3i(main.local_player.global_position), main.baeume_fehlen(main.unlocked_zone + 1), Engine.get_frames_per_second()])
		weg_m = 0.0
		if main.waechter._waechter_id() >= 0 and main.hud2.quests.ziel.get("id", "") == "waechter":
			var w: Dictionary = main.specials[main.waechter._waechter_id()]
			sag("WÄCHTER %d von %d Leben, Knoten %d" % [w.hp, w.max, main.waechter.knoten_ids().size()])
	if t > minuten * 60.0:
		sag("ENDE, %d Mal feststeckend versetzt" % spruenge)
		set_process(false)
		get_tree().quit()
		return
	_handeln(delta)


func _still() -> void:
	for a in ["move_forward", "sprint", "chop"]:
		Input.action_release(a)
	main.local_player.remove_meta("autochop")


func _wechsel(neu_: String) -> void:
	if neu_ != tat:
		tat = neu_
		tat_t = 0.0
		haengt = 0.0
		umweg = 0.0


func _handeln(delta: float) -> void:
	var lp = main.local_player
	var tu: Node = main.tutor
	var schritt_ := str(tu.schritte[tu.schritt()][3]) if not tu.fertig() else ""
	if main.anfang.phase == "figur":
		_still()
		zu_t += delta
		if zu_t > 6.0:
			zu_t = 0.0
			main.anfang._figur_zu()
		return
	if main.anfang.aktiv() or main.film.an:
		_still()
		return
	if main.overlay_kind != "":
		_still()
		zu_t += delta
		if zu_t > 3.0:
			zu_t = 0.0
			if main.overlay_kind == "schmiede" and main.money >= main.schmiede2.preis("tool") and main.schmiede2.sperre("tool") == "":
				var vor: float = main.money
				main.schmiede2.starten("tool")
				sag("AM AMBOSS für %s" % main.fmt(vor - main.money))
				if main.schmiede2.aktiv():
					return
			main.open_overlay("")
		return
	if main.schmiede2.aktiv():
		zu_t += delta
		if zu_t > 0.8:
			zu_t = 0.0
			main.schmiede2.klick()
		return
	if main.holz2.schiebe_ich() and schritt_ != "karre":  # Karre ausprobiert, wieder abstellen
		zu_t += delta
		if zu_t > 2.0:
			zu_t = 0.0
			main.holz2.req_karre(false)
		return
	zu_t = 0.0
	if not headless() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	tat_t += delta
	var z: Dictionary = main.hud2.quests.ziel
	var schritt := str(tu.schritte[tu.schritt()][3]) if not tu.fertig() else ""
	if tu.fertig() == false and tu.bau_k != "":
		schritt = "bau"
	var hat: int = int(main.carry.get(main._my_id(), 0))
	if schritt == "inv" and tu.step_t > 4.0:
		main.open_overlay("inventar")
	elif schritt == "werte" and tu.step_t > 4.0:
		main.inv_tab = 1
		main.open_overlay("inventar")
		while main.pstat_free(main._my_id()) > 0:
			main.req_stat("kraft")
	elif schritt == "bauen" and tu.step_t > 4.0:
		main.toggle_build()
		await get_tree().create_timer(2.0).timeout
		if main.build_mode:
			main.toggle_build()
	elif schritt == "opa":
		_still()
	elif hat >= main.bag_cap() or schritt == "sold" and hat > 0 or tat == "verkaufen" and hat > 0:
		_wechsel("verkaufen")
		_geh(main.hud2.abgabe(lp.global_position), 0.6, delta)
	elif _sammeln(delta, hat):
		pass
	elif (schritt in ["nah", "karre", "hebel", "upgbaum", "tool", "store", "freund"] or schritt == "bau" and tu.ziel != Vector3.INF) and tu.ziel != Vector3.INF and not tu.weit_weg() and int(leer.get(schritt + str(tu.ziel), 0)) < 3:
		_wechsel("lumi " + schritt)
		_ziel_tun(tu.ziel, schritt + str(tu.ziel), delta, "tool" if schritt == "tool" else "")
	elif z.get("wichtig", false) and z.pos != Vector3.INF and z.id != "faellen" and not str(z.id).begins_with("lumi") and int(leer.get(z.id, 0)) < 3:
		_wechsel("karte " + str(z.id))
		if z.id == "waechter" and main._flat(lp.global_position).distance_to(main._flat(z.pos)) < 9.0:
			_waechter(delta)
		else:
			_ziel_tun(z.pos, z.id, delta)
	elif tu.fertig() and not main.hud2.quests.leisten().is_empty() and int(leer.get(main.hud2.quests.leisten().id, 0)) < 2:
		var e: Dictionary = main.hud2.quests.leisten()
		_wechsel("kauf " + str(e.id))
		_ziel_tun(e.pos, e.id, delta, e.id)
	else:
		_hacken(delta, schritt)


func _im_blick() -> String:
	var lp = main.local_player
	var c: Object = lp._fest_oder(lp._magnet(lp._aim(8.0))).get("collider")
	return "%s %s, hackt %s, Hand %s, Axt frei %s" % [(c as Node).get_path() if c is Node else "nichts", c.get_meta_list() if c else [], lp.chopping, main.haende._trage_zustand(), lp._axt_frei()]


func headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _blick(p: Vector3, d: float, von := Vector3.INF) -> void:
	var lp = main.local_player
	var w: Vector3 = (lp.global_position if von == Vector3.INF else von) - p
	lp.yaw = lerp_angle(lp.yaw, atan2(w.x, w.z), minf(1.0, d * 7.0))
	lp.pitch = clampf(atan2(-w.y - (1.5 if von == Vector3.INF else 0.0), maxf(0.6, main._flat(w).length())), -0.7, 0.5)


func _stoesst(lp: Node) -> void:
	for k in lp.get_slide_collision_count():
		var c: KinematicCollision3D = lp.get_slide_collision(k)
		if c.get_collider() is CollisionObject3D and c.get_normal().y < 0.7:
			var wer: CollisionObject3D = c.get_collider()
			var fs := wer.shape_find_owner(c.get_collider_shape_index())
			var eltern: Node = wer.get_parent()
			sag("  stößt an %s in %s bei %s, Form %s, Schilder %s" % [wer.name, eltern.get_path(), (wer.global_transform * wer.shape_owner_get_transform(fs)).origin.snapped(Vector3.ONE * 0.1), wer.shape_owner_get_shape(fs, 0).get_class(), eltern.find_children("*", "Label3D", false, false).map(func(l): return l.text.left(20)).slice(0, 2)])


## Läuft hin, am Hindernis außen herum. true = da
func _geh(o: Vector3, nah: float, delta: float) -> bool:
	var lp = main.local_player
	lp.remove_meta("autochop")
	Input.action_release("chop")
	var ab: float = main._flat(lp.global_position).distance_to(main._flat(o))
	if ab < nah:
		_still()
		return true
	_blick(Vector3(o.x, lp.global_position.y + 1.3, o.z), delta)
	if umweg > 0.0:
		umweg -= delta
		lp.yaw += seite * 1.3 * minf(1.0, delta * 7.0) * 3.0
	Input.action_press("move_forward")
	if ab > 6.0:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")
	haengt += delta
	stand += delta
	if stand > 15.0:
		stand = -45.0
		sag("KOMMT NICHT WEG bei %s auf dem Weg nach %s, Tempo %s, Boden %s, spielt %s" % [lp.global_position, o.snapped(Vector3.ONE), lp.velocity, lp.is_on_floor(), lp._playing()])
		_stoesst(lp)
		var fk: Node = main.funktionen
		sag("  ZUSTAND platt %s ride %s kipp %s haken %s boden %s lauf %s push %s laster %s hält %s eis %s flug %s form %s achse %s" % [lp.squash_t, lp.ride_t, lp.kipp_t, lp.hook_t, lp.get_platform_velocity(), lp.lauf, lp.push, main.laster.platz_von(main._my_id()), [fk.team.haelt(lp, 0.0), fk.festwiese.haelt(lp), fk.hausbesuch.mein, fk.stumpfsitz.sitzt, fk.schlafplatz.liege], fk.eis.auf_eis(lp.global_position), main.kreativ.flug, lp.auge_k, Input.get_vector("move_left", "move_right", "move_forward", "move_back")])
		_foto()
	if lp.global_position.distance_to(stand_ort) > 1.5:
		stand = 0.0
		stand_ort = lp.global_position
	if lp.global_position.distance_to(haengt_ort) > 1.5:
		haengt = 0.0
		haengt_ort = lp.global_position
	elif haengt > 1.0 and umweg <= 0.0:
		if haengt_ort.distance_to(sprung_ort) > 1.5:  # erst einmal hüpfen, ein niedriger Zaun hält keinen Menschen auf
			sprung_ort = haengt_ort
			haengt = 0.0
			Input.action_press("jump")
			get_tree().create_timer(0.3).timeout.connect(func(): Input.action_release("jump"))
			return false
		umweg = randf_range(0.8, 2.2)
		seite = -seite if randf() < 0.6 else seite
	if tat_t > 75.0:
		tat_t = 0.0
		spruenge += 1
		sag("FESTGESTECKT bei %s auf dem Weg nach %s (%s, %d m)" % [lp.global_position.snapped(Vector3.ONE), o.snapped(Vector3.ONE), tat, ab])
		_foto()
		_stoesst(lp)
		lp.global_position = o + (lp.global_position - o).normalized() * 3.0 + Vector3(0, 0.5, 0)
	return false


func _ziel_tun(o: Vector3, id: String, delta: float, kauf := "") -> void:
	if not _geh(o, 2.6 if kauf == "" else 3.2, delta):
		return
	_blick(o + Vector3(0, 1.2, 0), delta)
	e_ab += delta
	if e_ab < 1.2:
		return
	e_ab = 0.0
	leer[id] = int(leer.get(id, 0)) + (0 if id.begins_with("bau") or id.begins_with("zone") else 1)
	_neu("TASTE", "%s (%s)" % [main.interact.text if not main.interact.ziel.is_empty() else "nichts zu drücken", tat])
	if main.interact.ziel.is_empty() and headless() or id.begins_with("bau"):
		for k in main.baustellen.dran() + main.baustellen.offen().keys():
			if main._flat(main.baustellen.tafel_ort(k)).distance_to(main._flat(o)) < 1.0:
				main.baustellen.use(["", k])
				return
	if kauf != "" and not (kauf.begins_with("tool") and main.interact.text.begins_with("[E]")):
		_kaufen(kauf)
	elif not main.interact.ziel.is_empty():
		main._interact()


func _kaufen(id: String) -> void:
	var vor: float = main.money
	id = id.rstrip("0123456789")
	if id == "helfer":
		main.hmarkt.req_hire(0)
	if id in ["tool", "bag", "mill", "weapon"]:
		main.req_buy(id)
	elif id.begins_with("upg_") or main.UPGRADES.has(id):
		main.req_upg(id.trim_prefix("upg_"))
	if main.money < vor:
		sag("GEKAUFT %s für %s" % [id, main.fmt(vor - main.money)])
		leer.erase(id)
	else:
		sag("KAUF GING NICHT %s" % id)


func _sammeln(delta: float, hat: int) -> bool:
	var lp = main.local_player
	var best := Vector3.INF
	var bd := 14.0
	for id in main.drops:
		var d: Dictionary = main.drops[id]
		if is_instance_valid(d.node) and not leer.has("drop%d" % id):
			var ab: float = main._flat(d.node.global_position).distance_to(main._flat(lp.global_position))
			if ab < bd:
				bd = ab
				best = d.node.global_position
				war["drop"] = id
	if best == Vector3.INF or hat >= main.bag_cap():
		return false
	_wechsel("sammeln")
	_geh(best, 0.4, delta)
	drop_t[war.drop] = float(drop_t.get(war.drop, 0.0)) + delta
	if drop_t[war.drop] > 20.0:
		leer["drop%d" % war.drop] = 1
		sag("UNERREICHBAR %s %s, ich %s" % [main.drops[war.drop].type, main.drops[war.drop].node.global_position, lp.global_position] if main.drops.has(war.drop) else "UNERREICHBAR weg")
		tat_t = 0.0
	return true


func _waechter(delta: float) -> void:
	var lp = main.local_player
	var o: Vector3 = main.hud2.quests.ziel.pos
	var w: int = main.waechter._waechter_id()
	var r: float = maxf(main.specials[w].r, main.waechter.trick.dick(main.unlocked_zone)) if w >= 0 else 1.0
	var dick := r
	var wen := w
	for k in main.waechter.knoten_ids():  # erst die Wurzelknoten
		var q: Vector3 = main.specials[k].pos
		if r > 1.0 or main._flat(q).distance_to(main._flat(lp.global_position)) < main._flat(o).distance_to(main._flat(lp.global_position)):
			o = q
			wen = k
			r = 0.6
	var ab: Vector3 = main._flat(lp.global_position - main.specials[w].pos) if w >= 0 else Vector3.ZERO
	var hin: Vector3 = main._flat(o - main.specials[w].pos) if w >= 0 else Vector3.ZERO
	if r < 1.0 and ab.angle_to(hin) > 0.7:  # der Knoten liegt auf der anderen Seite: um den Stamm herum
		o = main.specials[w].pos + ab.normalized().rotated(Vector3.UP, 0.6 * signf(ab.signed_angle_to(hin, Vector3.UP))) * (dick + 2.5)
		_geh(o, 0.5, delta)
		return
	if _geh(o, r + 1.6, delta):
		_hau(o, delta, "s%d" % wen)
	elif main._flat(o).distance_to(main._flat(lp.global_position)) < r + 1.7:
		_hau(o, delta, "s%d" % wen)


func _hau(o: Vector3, delta: float, wer: String) -> void:
	var lp = main.local_player
	_blick(lp.weak.global_position if is_instance_valid(lp.weak) and lp.weak.visible and lp.weak_key == wer else o + Vector3(0, 1.3, 0), delta, main.local_player.cam.global_position)  # die Kamera steht neben der Schulter
	main.local_player.set_meta("autochop", true)
	Input.action_press("chop")


func _hacken(delta: float, schritt: String) -> void:
	var lp = main.local_player
	if baum < 0 or main.t_state[baum] != 0 or tat_t > 60.0 or schritt in ["felled", "dick"] and main.tutor.ziel_baum >= 0 and main.tutor.ziel_baum != baum:
		var zu_lange := tat == "hacken" and tat_t > 60.0
		if zu_lange:
			sag("60 s am selben Baum %d, Leben %.0f, %.1f m weg, im Blick: %s" % [baum, main.t_hp[baum], main._flat(lp.global_position).distance_to(main._flat(main.tree_pos(baum))), _im_blick()])
		tat_t = 0.0
		var z: int = main.unlocked_zone
		var hier: Vector3 = lp.global_position
		if zu_lange:   # etwas steht vor dem Baum: ein Mensch nimmt dann einen anderen
			hier += Vector3(18.0, 0, 0).rotated(Vector3.UP, randf() * TAU)
		if main.zone_at(hier) != z and not main.hud2.quests.ziel.is_empty() and main.hud2.quests.ziel.pos != Vector3.INF:
			hier = main.hud2.quests.ziel.pos
		baum = main.tutor.ziel_baum if schritt in ["felled", "dick"] else main._worker_find_tree(hier)
		if baum < 0:
			_wechsel("kein Baum")
			_geh(main.hud2.quests.ziel.pos if main.hud2.quests.ziel.pos != Vector3.INF else main._at_q(0.0, 60.0), 2.0, delta)
			return
	_wechsel("hacken")
	var o: Vector3 = main.tree_pos(baum)
	if main._flat(o).distance_to(main._flat(lp.global_position)) > main.tree_r(baum) + 1.5:
		_geh(o, main.tree_r(baum) + 1.4, delta)
	else:
		Input.action_release("move_forward")
		Input.action_release("sprint")
		_hau(o, delta, "t%d" % baum)
