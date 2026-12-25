extends Node
## NUR ZUM PRÜFEN, nicht einchecken: spielt wie ein Neuling, der nur der Ziel-Karte folgt.
var main: Node
var t := 0.0
var nr := 0
var ende := 1200.0
var tempo := 6.0
var alt_f := ""
var alt_m := ""
var alt_z := ""
var zeit_z := 0.0
var bild_t := 0.0
var gesehen := {}
var fert := false
var n_m := []
var n_f := []
var ohne := false
var kauft := true
var wink := 0.0
var maxb := 150
var kauf_t := 0.0
var alt_lumi := ""
var alt_e := ""
var alt_blase := ""

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var an := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--neuling"): an = true
		if a.begins_with("--neuling="): ende = float(a.substr(10)) * 60.0
		if a.begins_with("--tempo="): tempo = float(a.substr(8))
		if a.begins_with("--maxb="): maxb = int(a.substr(7))
		if a == "--ohnekauf": kauft = false
	if not an:
		set_process(false)
		return
	_los.call_deferred()

func w(s := 0.0) -> void:
	if s <= 0.0:
		await get_tree().process_frame
	else:
		await get_tree().create_timer(s).timeout

func log_(s: String) -> void:
	print("NEU %02d:%02d  %s" % [int(t) / 60, int(t) % 60, s])

func bild(nm: String, wichtig := false) -> void:
	if DisplayServer.get_name() == "headless" or (nr >= maxb and not wichtig):
		return
	nr += 1
	var ts := Engine.time_scale
	Engine.time_scale = 1.0
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://snap_%03d_%02d%02d_%s.png" % [nr, int(t) / 60, int(t) % 60, nm.validate_filename().replace(" ", "_").left(30)])
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = ts

func taste(k: int) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = p
		Input.parse_input_event(e)
		await w()
		await w()

func _los() -> void:
	while main == null or not main.in_game or main.local_player == null:
		await w()
		main = get_tree().current_scene
		if main and not "in_game" in main: main = null
	Engine.max_physics_steps_per_frame = 40
	Engine.max_fps = 0
	get_window().size = Vector2i(1200, 540) if main.mobile else Vector2i(1600, 900)
	log_("drin")
	while main.anfang.phase != "figur":
		await w()
	await w(1.0)
	await bild("figur")
	if "--schnellzu" in OS.get_cmdline_user_args():
		await taste(KEY_ESCAPE)
	else:
		main.anfang._figur_zu()
	for i in 4:
		await w(4.5)
		await bild("film")
	if "--esc" in OS.get_cmdline_user_args():
		await taste(KEY_ESCAPE)
	while main.anfang.aktiv():
		await w()
	log_("Film zu Ende")
	await w(1.0)
	await bild("start")
	Engine.time_scale = tempo
	RenderingServer.render_loop_enabled = false
	if "--f4" in OS.get_cmdline_user_args():
		await taste(KEY_F4)
		await w(1.0)
		await bild("nach_f4", true)
	_spielen()

func _process(delta: float) -> void:
	if main == null or fert:
		return
	t += delta
	if t > ende:
		fert = true
		log_("ENDE Zone %d Level %d Geld %s" % [main.unlocked_zone, int(main.prog.get("lvl", 0)), main.fmt(main.money)])
		for gr in [10, 30, 60]:
			log_("ERSTE %d min: %d Meldungen, %d Fenster" % [gr, n_m.filter(func(x): return x < gr * 60).size(), n_f.filter(func(x): return x < gr * 60).size()])
		get_tree().quit()
		return
	var m: String = main.meld.jetzt.get("titel", "") + " | " + main.meld.jetzt.get("text", "") if not main.meld.jetzt.is_empty() else ""
	if m != alt_m:
		alt_m = m
		if m != "":
			n_m.append(t)
			log_("MELDUNG " + m + " | " + main.meld.jetzt.get("zeile", "") + "  (%d warten)" % main.meld.schlange.size())
	var f: String = main.overlay_kind + ("+film" if main.film.an else "")
	if f != alt_f:
		alt_f = f
		if f != "":
			n_f.append(t)
			log_("FENSTER " + f)
	var tu: Node = main.tutor
	var lu: String = tu.tafel_text.get_parsed_text() if tu.tafel and tu.tafel.visible else ""
	if lu != alt_lumi:
		alt_lumi = lu
		if lu != "": log_("LUMI " + lu)
	var z: Dictionary = main.hud2.quests.ziel if main.hud2.quests else {}
	var zs: String = "%s: %s / %s @%s" % [z.get("id", ""), tr(z.get("titel", "")), tr(z.get("text", "")), z.get("ort", "")]
	if z.get("id", "") != alt_z:
		log_("ZIEL %s  pos %s weit %d" % [zs, z.get("pos"), -1 if z.get("pos", Vector3.INF) == Vector3.INF else main._flat(z.pos).distance_to(main._flat(main.local_player.global_position))])
		alt_z = z.get("id", "")
		zeit_z = t
	var kf: String = main.hud2.quests.kauf.text if main.hud2.quests and main.hud2.quests.kauf.visible else ""
	if kf != alt_e:
		alt_e = kf
		if kf != "": log_("KAUFZEILE " + kf)

func ich() -> Vector3:
	return main._flat(main.local_player.global_position)

func schau(p: Vector3, hoch := 1.0) -> void:
	var lp = main.local_player
	var d := main._flat(p) - ich() as Vector3
	if d.length() > 0.05:
		lp.yaw = atan2(-d.x, -d.z)
	lp.pitch = clampf(atan2(p.y + hoch - (lp.global_position.y + 1.6), maxf(1.0, d.length())), -0.8, 0.5)

func frei_() -> bool:
	return main.overlay_kind == "" and not main.film.an and not main.build_mode

func geh(p: Vector3, da := 2.0, max_s := 90.0) -> bool:
	if not p.is_finite():
		await w(0.5)
		return false
	var ab := t
	var alt := ich()
	var fest := 0.0
	var pr := t
	var seite := "move_left"
	while ich().distance_to(main._flat(p)) > da and t - ab < max_s:
		if not frei_():
			Input.action_release("move_forward")
			return false
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not main.mobile:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		schau(p)
		Input.action_press("move_forward")
		if ich().distance_to(main._flat(p)) > 12: Input.action_press("sprint")
		else: Input.action_release("sprint")
		if t - pr > 1.0:
			pr = t
			if ich().distance_to(alt) < 0.8:
				fest += 1.0
				Input.action_press("jump")
				Input.action_press(seite)
				await w(0.9)
				Input.action_release(seite)
				Input.action_release("jump")
				seite = "move_right" if seite == "move_left" else "move_left"
			alt = ich()
			if fest > 14.0:
				log_("FESTGELAUFEN bei %s Ziel %s, Rest %.1f m" % [ich(), p, ich().distance_to(main._flat(p))])
				await bild("fest")
				Input.action_release("move_forward")
				Input.action_release("sprint")
				var q := main._flat(p) + (main._flat(main.FIRE_POS) - main._flat(p)).normalized() * da as Vector3
				q.y = main._ground_y(q, 0.0) + 0.3
				main.local_player.global_position = q
				return true
		await w()
	Input.action_release("move_forward")
	Input.action_release("sprint")
	return ich().distance_to(main._flat(p)) <= da + 0.5

func hacke(i: int) -> void:
	if i < 0: return
	if not await geh(main.tree_pos(i), main.tree_r(i) + 1.5, 60.0): return
	var ab := t
	while main.t_state[i] == 0 and t - ab < 40.0 and frei_():
		if not main.aim_info.get("near", false):
			var lp = main.local_player
			schau(main.tree_pos(i), 1.2)
			lp.pitch = -0.12
			for k in 3:
				await get_tree().physics_frame
				await w()
				var von: Vector3 = main._flat(lp.cam.global_position)
				var hin: Vector3 = main._flat(main.tree_pos(i)) - von
				lp.yaw += angle_difference(lp.cam.global_rotation.y, atan2(-hin.x, -hin.z))
			await get_tree().physics_frame
			await w()
			if not main.aim_info.get("near", false):
				Input.action_press("move_left" if randf() < 0.5 else "move_forward")
				await w(0.15)
				Input.action_release("move_left")
				Input.action_release("move_forward")
		Input.action_press("chop")
		await w()
		if int(main.carry.get(1, 0)) >= main.bag_cap(): break
	Input.action_release("chop")
	if t - ab >= 40.0:
		log_("BAUM %d fällt nach 40 s nicht, Kraft %s" % [i, main.tool_dmg()])
	# weg vom Fall
	Input.action_press("move_back")
	await w(1.0)
	Input.action_release("move_back")
	await w(2.0)
	await sammle()

func sammle() -> void:
	for n in 12:
		if int(main.carry.get(1, 0)) >= main.bag_cap(): return
		var p: Vector3 = main.tutor.ziel_pos("stamm")
		if p == Vector3.INF or p.distance_to(main.local_player.global_position) > 18.0: return
		if not await geh(p, 0.8, 8.0): return
		await w(0.2)

func drueck(p: Vector3, was: String) -> bool:
	## hingehen, hinschauen, E
	if not await geh(p, 3.0): return false
	for i in 14:
		schau(p, 1.2)
		await w(0.35)
		if not main.interact.ziel.is_empty():
			var tx: String = main.interact.text
			if tx != alt_blase:
				log_("HINWEIS bei %s: %s (geht %s)" % [was, tx.replace("\n", " / "), main.interact.geht])
				alt_blase = tx
			await bild("vor_" + was)
			await taste(KEY_E)
			await w(0.6)
			return true
		if i % 2 == 1:
			Input.action_press("move_forward"); await w(0.15); Input.action_release("move_forward")
		else:
			var d := (ich() - main._flat(p) as Vector3).rotated(Vector3.UP, 0.7)
			await geh(main._flat(p) + d.normalized() * 2.6, 0.5, 3.0)
	log_("KEIN HINWEIS bei %s, Ort %s, steht %s" % [was, p, ich()])
	await bild("nix_" + was, true)
	return false

func fenster_tun() -> void:
	var k: String = main.overlay_kind
	await w(0.8)
	if not gesehen.has("f" + k):
		gesehen["f" + k] = 1
		await bild("fenster_" + k, true)
	if kauft:
		for b: Button in main.get_tree().root.find_children("*", "Button", true, false):
			if is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and tr(b.text).to_upper() in ["VERBESSERN", "KAUFEN", "BAUEN", "FREISCHALTEN", "EINSTELLEN", "UPGRADE", "BUY", "BUILD"]:
				log_("KNOPF " + b.text)
				b.pressed.emit()
				await w(1.0)
				await bild("gekauft_" + k)
				break
	for v in ["esc", "e", "zwang"]:
		if main.overlay_kind == "" and not main.schmiede2.aktiv(): break
		if v == "esc": await taste(KEY_ESCAPE)
		elif v == "e": await taste(KEY_E)
		else:
			log_("FENSTER GEHT NICHT ZU mit Esc/E: " + main.overlay_kind)
			main.open_overlay("")
		await w(0.5)
	if main.overlay_kind != "": main.open_overlay("")

func _spielen() -> void:
	var tun := {}
	while not fert:
		await w()
		if t - bild_t > 60.0:
			bild_t = t
			await bild("minute")
		if main.film.an:
			if not gesehen.has("film%d" % n_f.size()):
				gesehen["film%d" % n_f.size()] = 1
				await w(3.0)
				await bild("szene")
			await w(0.5)
			continue
		if main.overlay_kind != "" or main.schmiede2.aktiv():
			await fenster_tun()
			continue
		if main.build_mode:
			await w(1.0); await bild("baumodus"); main.toggle_build(); continue
		if not main.meld.jetzt.is_empty() and not gesehen.has(alt_m):
			gesehen[alt_m] = 1
			await bild("meld_" + alt_m.left(20))
		var z: Dictionary = main.hud2.quests.ziel
		var id: String = z.id
		tun[id] = int(tun.get(id, 0)) + 1
		if tun[id] == 1:
			await bild("ziel_" + id, true)
		if tun[id] > 12 and not (id in ["faellen", "sparen", "voll", "zone"]) and tun[id] % 12 == 1:
			log_("ZIEL KLEMMT %s nach %d Versuchen (%.0f s)" % [id, tun[id], t - zeit_z])
			await bild("klemmt_" + id, true)
			for k in 3: await hacke(naechster())
		var tu: Node = main.tutor
		if id == "faellen" or id == "sparen":
			if kauft and main.hud2.quests.kauf.visible and t - kauf_t > 90.0:
				kauf_t = t
				var e: Dictionary = main.hud2.quests.leisten()
				if not e.is_empty():
					log_("GEHT KAUFEN %s bei %s" % [e.name, e.ort])
					if e.pos == Vector3.INF: log_("KAUF OHNE ORT " + e.name)
					else: await drueck(e.pos, "kauf_" + e.id)
					continue
			if z.pos != Vector3.INF and main.zone_at(main.local_player.global_position) != main.unlocked_zone:
				await geh(z.pos, 4.0, 60.0)
			await hacke(naechster())
		elif id == "voll" or tu.schritt() < tu.n() and tu.hinweis < 0 and id.begins_with("lumi") and str(tu.schritte[tu.schritt()][3]) in ["sold", "carry", "opa"]:
			if id != "voll" and str(tu.schritte[tu.schritt()][3]) == "opa": await w(1.0)
			elif id != "voll" and str(tu.schritte[tu.schritt()][3]) == "carry": await sammle()
			else:
				await geh(z.pos, 1.0)
				await w(1.5)
		elif id.begins_with("lumi") and str(tu.schritte[mini(tu.schritt(), tu.n() - 1)][3]) in ["felled", "dick"]:
			await hacke(tu.ziel_baum)
		elif z.pos != Vector3.INF:
			await drueck(z.pos, id)
		else:
			await hacke(naechster())

func naechster() -> int:
	return main._worker_find_tree(main.local_player.global_position)
