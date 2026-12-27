extends Node
## Messung am PC (--host --shot --lowq --laufmess): läuft alle Camp-Straßen und ein Raster durchs Camp ab und zählt, wo die Figur hängen bleibt.
## "LAUF" = Straßen, "KANTE" = an etwas gestoppt, das niedriger als ein Sprung ist (mit Name und Höhe).

const LP := preload("res://lagerplan.gd")
const DT := 1.0 / 120.0
var main: Node
var p: CharacterBody3D
var kanten := {}


func messen() -> void:
	p = main.local_player
	main.unlocked_zone = 25
	main.money = 1e12
	await get_tree().create_timer(40.0).timeout
	p.set_meta("reel", true)
	p.set_physics_process(false)
	Input.action_press("move_forward")
	if not "--nurkamera" in OS.get_cmdline_user_args():
		await _strassen()
		await _raster()
	p.set_physics_process(true)
	await _kamera()
	Input.action_release("move_forward")


## 40 s durch den Wald: wie oft springt die Kamera an Stämme heran und wieder weg?
func _kamera() -> void:
	main.unlocked_zone = 5
	p.global_position = main.CENTER + Vector3(20, 1, -95)
	p.pitch = -0.15
	var alt := 5.0
	var raus := 0
	var gross := 0
	var summe := 0.0
	var steht := 0
	for i in 40 * 120:
		p.yaw = 0.5 * sin(i / 300.0) + (PI if p.global_position.z < main.CENTER.z - 160.0 else 0.0)
		var o := p.global_position
		await get_tree().physics_frame
		steht += int(p.global_position.distance_to(o) < 0.01)
		var l: float = p.spring.get_hit_length()
		summe += absf(l - alt)
		if l - alt > 0.5:
			raus += 1
		if absf(l - alt) > 0.5:
			gross += 1
		alt = l
	print("KAMERA 40 s Wald: %d Sprünge über 0,5 m, davon %d nach hinten, Weg des Arms %.0f m, Takte im Stehen %d" % [gross, raus, summe, steht])


## Bis zu weit Meter nach dir laufen. Gibt die geschafften Meter in diese Richtung zurück
func _lauf(von: Vector3, dir: Vector3, weit: float) -> float:
	p.global_position = von
	p.velocity = Vector3.ZERO
	p.yaw = atan2(-dir.x, -dir.z)
	for i in ceili(weit / p.WALK / DT * 1.15):
		p._local_move(DT)
		var s := (p.global_position - von).dot(dir)
		if s >= weit:
			break
	return (p.global_position - von).dot(dir)


func _boden(q: Vector3) -> Vector3:
	var s := PhysicsRayQueryParameters3D.create(Vector3(q.x, 2.5, q.z), Vector3(q.x, -3.0, q.z), 1)
	s.exclude = [p.get_rid()]
	var h := p.get_world_3d().direct_space_state.intersect_ray(s)
	return Vector3(q.x, (h.position.y if not h.is_empty() else 0.0) + 0.02, q.z)


func _passt(q: Vector3) -> bool:
	return not p.test_move(Transform3D(Basis.IDENTITY, q + Vector3(0, 0.03, 0)), Vector3(0, 0.05, 0))


func _woran(dir: Vector3) -> String:
	var t := p.global_transform
	var k := KinematicCollision3D.new()
	if not p.test_move(t, dir * 0.25, k):
		return ""
	var c: Node = k.get_collider()
	var n := str(c.name)
	var o := c.get_parent()
	while o and o != main and o != get_tree().root and n.length() < 60:
		n = str(o.name) + "/" + n
		o = o.get_parent()
	for h in [0.15, 0.25, 0.35, 0.45, 0.6, 0.8]:
		if not p.test_move(t, Vector3(0, h, 0)) and not p.test_move(t.translated(Vector3(0, h, 0)), dir * 0.3):
			return "%.2f %s" % [h, n]
	return "wand " + n


func _strassen() -> void:
	var haenger := 0
	var meter := 0.0
	for l in LP.linien():
		await get_tree().physics_frame
		var quer: Vector3 = (l[1] - l[0]).normalized().cross(Vector3.UP)
		for spur in [-0.3, 0.0, 0.3]:
			for zurueck in [false, true]:
				var a: Vector3 = l[1 if zurueck else 0] + quer * spur * float(l[2])
				var b: Vector3 = l[0 if zurueck else 1] + quer * spur * float(l[2])
				var dir := (b - a).normalized()
				var weg := 0.0
				var ganz := a.distance_to(b)
				while weg < ganz - 0.3:
					var s := _boden(a + dir * weg)
					if not _passt(s):
						weg += 0.5
						continue
					var g := _lauf(s, dir, ganz - weg)
					meter += maxf(g, 0.0)
					weg += maxf(g, 0.0)
					if weg < ganz - 0.3:
						haenger += 1
						print("LAUF hängt bei %s nach %s an %s" % [p.global_position.snapped(Vector3.ONE * 0.1), dir.snapped(Vector3.ONE * 0.1), _woran(dir)])
						weg += 1.5
	print("LAUF fertig: %d Hänger auf %.0f m" % [haenger, meter])


func _raster() -> void:
	var n := 0
	var frei := 0
	var stopp := 0
	for x in range(-72, 73, 4):
		await get_tree().physics_frame
		for z in range(-72, 73, 4):
			if Vector2(x, z).length() > 74.0:
				continue
			var s := _boden(LP.MITTE + Vector3(x, 0, z))
			if not _passt(s):
				continue
			for k in 8:
				var dir := Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0))
				n += 1
				if _lauf(s, dir, 3.5) > 3.0:
					frei += 1
					continue
				var w := _woran(dir)
				if w == "" or w.begins_with("wand"):
					stopp += 1
					continue
				if not kanten.has(w):
					kanten[w] = [0, p.global_position.snapped(Vector3.ONE * 0.1)]
				kanten[w][0] += 1
	var summe := 0
	for w in kanten:
		summe += kanten[w][0]
		print("KANTE ", kanten[w][0], "x ", w, " bei ", kanten[w][1])
	print("KANTE fertig: %d Läufe, %d frei, %d an echten Wänden, %d an niedrigen Kanten" % [n, frei, stopp, summe])


# ---------------------------------------------------------------- --tastmess: jede Taste in jeder Lage
## "TASTE lage taste: was sich geändert hat". Braucht ein Fenster (xvfb), ohne Fenster ist die Maus nie gefangen.

const TASTEN := {"Esc": KEY_ESCAPE, "E": KEY_E, "Leer": KEY_SPACE, "Tab": KEY_TAB, "B": KEY_B, "P": KEY_P, "Q": KEY_Q, "R": KEY_R, "F": KEY_F, "G": KEY_G, "H": KEY_H,
	"V": KEY_V, "X": KEY_X, "J": KEY_J, "M": KEY_M, "T": KEY_T, "U": KEY_U, "K": KEY_K, "Y": KEY_Y, "Z": KEY_Z, "O": KEY_O, "L": KEY_L, "N": KEY_N, "I": KEY_I, "1": KEY_1, "2": KEY_2, "3": KEY_3, "0": KEY_0,
	"^": KEY_QUOTELEFT, "ß": KEY_MINUS, "F1": KEY_F1, "F3": KEY_F3, "Enter": KEY_ENTER, "RadHoch": -4, "RadRunter": -5, "Rechts": -2, "Links": -1, "Mitte": -3, "A": KEY_A, "W": KEY_W}


func _stand() -> Dictionary:
	var fk: Node = main.funktionen
	return {"fenster": main.overlay_kind, "bauen": main.build_mode, "teil": main.build_sel, "dreh": main.build_rot, "reitet": p.riding, "ich": p.first_person, "leiste": main.hotbar.wahl,
		"maus": Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "angel": main.fish_state, "saege": main.wz2.saegt, "foto": fk.fotos.oben, "fotomodus": fk.fotos.modus, "look": fk.fotos.look, "pose": fk.fotos.pose_nr,
		"musik": fk.campmusik.ich, "moebel": fk.einrichten.hand, "affensache": main.affen.hand, "hud": main.ui_root.visible, "zoom": main.cfg.zoom, "band": fk.bandheld.spiele, "laster": main.laster.platz_von(1),
		"hilfe": main.cfg.hilfe, "reiter": main.inv_tab, "hoch": p.velocity.y > 1.0, "haken": p.hook_t > 0.0,
		"meldung": main.messages.back() if not main.messages.is_empty() else []}


func _druecken(code: int, echo := false) -> void:
	for an in [true, false]:
		var e: InputEvent
		if code < 0:
			e = InputEventMouseButton.new()
			e.button_index = -code
			e.position = main.get_viewport().get_visible_rect().size * 0.5
			e.global_position = e.position
		else:
			e = InputEventKey.new()
			e.physical_keycode = code
			e.keycode = code
			if code >= KEY_A and code <= KEY_Z:
				e.unicode = code + 32
		e.pressed = an
		Input.parse_input_event(e)
		for i in 3:
			await get_tree().physics_frame
		if an and echo:
			for i in 5:
				var w: InputEventKey = e.duplicate()
				w.echo = true
				Input.parse_input_event(w)
				await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _ruhe() -> void:
	var fk: Node = main.funktionen
	if fk.fotos.oben:
		fk.fotos._hoch(false)
	if main.build_mode:
		main.toggle_build()
	if p.riding:
		p.toggle_ride()
	if p.first_person:
		p.toggle_view()
	fk.campmusik.weglegen()
	if fk.einrichten.hand != "":
		fk.einrichten.loslassen()
	if main.fish_state != "":
		main.fish_stop("")
	if fk.bandheld.spiele:
		fk.bandheld.req_weg.rpc_id(1)
	if main.laster.platz_von(1) >= 0:
		main.laster.req_aussteigen.rpc_id(1)
	main.wz2.stop()
	main.ui_root.visible = true
	main.hotbar.wahl = 0
	main.open_overlay("")
	main.messages.clear()
	await get_tree().create_timer(0.1).timeout


func tasten() -> void:
	p = main.local_player
	main.unlocked_zone = 25
	main.money = 1e12
	await get_tree().create_timer(25.0).timeout
	var fk: Node = main.funktionen
	main.prog.zms = 1
	var frei: Vector3 = main.CENTER + Vector3(0, 0.3, 58)
	var lagen := {
		"laufen": func(): pass,
		"ich-sicht": func(): p.toggle_view(),
		"reiten": func():
			p.riding = true,
		"bauen": func(): main.toggle_build(),
		"foto": func(): fk.fotos._hoch(true),
		"selfie": func():
			fk.fotos._hoch(true)
			fk.fotos._modus_setzen(2),
		"freie-kamera": func():
			fk.fotos._hoch(true)
			fk.fotos._modus_setzen(1),
		"saegen": func():
			for i in main.t_size.size():
				if main.wz2._dick(i):
					p.global_position = main.tree_pos(i) + Vector3(0, 0.2, main.tree_r(i) + 1.0)
					main.wz2.starte(i)
					break,
		"angeln": func():
			p.global_position = main.station_pos.teich + Vector3(0, 0.3, 4)
			main.fish_start(),
		"instrument": func():
			p.global_position = fk.campmusik.node.position + Vector3(0, 0.3, 3)
			fk.campmusik.nehmen(0),
		"band": func():
			p.global_position = main.dorf.spot_pos() + Vector3(0, 0.3, 0)
			fk.bandheld.platz_geben(1, 0, 0, 0, false)
			await get_tree().create_timer(1.5).timeout,
		"laster": func():
			main.laster.besetzt(1, 0)
			await get_tree().create_timer(0.3).timeout,
	}
	for f in ["inventar", "schmiede", "einstellungen", "weltkarte", "team", "holztafel", "tagebuch"]:
		lagen["fenster-" + f] = func(): main.open_overlay(f)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lagen="):
			var nur := a.get_slice("=", 1).split(",")
			for l in lagen.keys():
				if not l in nur:
					lagen.erase(l)
	for l in lagen:
		for t in TASTEN:
			await _ruhe()
			p.global_position = frei
			p.velocity = Vector3.ZERO
			await lagen[l].call()
			await get_tree().create_timer(0.15).timeout
			var vor := _stand()
			if t == "Esc":
				print("TASTE %s Anfang %s" % [l, vor])
			await _druecken(TASTEN[t])
			var nach := _stand()
			var neu := []
			for k in vor:
				if str(vor[k]) != str(nach[k]):
					neu.append("%s %s -> %s" % [k, vor[k], nach[k]])
			print("TASTE %s %s: %s" % [l, t, " | ".join(neu) if not neu.is_empty() else "-"])
		if l in ["laufen", "fenster-schmiede"]:
			await _ruhe()
			await lagen[l].call()
			await _druecken(KEY_ESCAPE, true)
			print("TASTE %s Esc-gehalten: Fenster '%s'" % [l, main.overlay_kind])
	await _ruhe()
	main.open_overlay("inventar")
	await get_tree().create_timer(0.5).timeout
	var feld: LineEdit = main.funktionen.gepaeck.feld
	if is_instance_valid(feld):
		feld.grab_focus()
		await _druecken(KEY_E)
		await _druecken(KEY_M)
		print("TASTE textfeld: '%s' Fenster '%s' schreibt %s" % [feld.text, main.overlay_kind, feld.is_editing()])
	print("TASTE fertig")


## --gehtest: nur der Selbsttest von hier
func gehtest() -> void:
	await get_tree().create_timer(8.0).timeout
	print("GEHTEST ", await selbsttest())


## --fahrbild: Kamera im Holzlaster, "alt" ist der Abstand von vorher
func fahrbild() -> void:
	p = main.local_player
	main.unlocked_zone = 25
	await get_tree().create_timer(25.0).timeout
	main.laster.besetzt(1, 0)
	for b in [["alt", main.cfg.zoom / 2.2], ["neu", main.cfg.zoom]]:
		main.cfg.zoom = b[1]
		await get_tree().create_timer(4.0).timeout
		await RenderingServer.frame_post_draw
		main.get_viewport().get_texture().get_image().save_png("user://snap_laster_%s.png" % b[0])


# ---------------------------------------------------------------- Selbsttest

func selbsttest() -> Array:
	var f := []
	p = main.local_player
	var ort0 := p.global_position
	var yaw0: float = p.yaw
	var meta0 := p.has_meta("reel")
	p.set_meta("reel", true)
	p.set_physics_process(false)
	var wo := Vector3(0, 90, 0) + ort0
	var bau := StaticBody3D.new()
	for k in [[Vector3(8, 1, 8), Vector3(0, -0.5, 0)], [Vector3(8, 0.35, 2), Vector3(0, 0.175, -3)], [Vector3(8, 0.7, 2), Vector3(0, 0.35, 3)]]:
		var form := CollisionShape3D.new()
		form.shape = BoxShape3D.new()
		form.shape.size = k[0]
		form.position = k[1]
		bau.add_child(form)
	main.add_child(bau)
	bau.global_position = wo
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("sprint")
	Input.action_press("move_forward")
	_lauf(wo + Vector3(0, 0.05, 0), Vector3.FORWARD, 2.6)
	if absf(p.global_position.y - wo.y - 0.35) > 0.1:
		f.append("gehen: kommt die Stufe nicht hoch (%.2f)" % (p.global_position.y - wo.y))
	_lauf(wo + Vector3(0, 0.05, 0), Vector3.BACK, 2.6)
	if p.global_position.y - wo.y > 0.1:
		f.append("gehen: läuft über eine hohe Kiste (%.2f)" % (p.global_position.y - wo.y))
	p.global_position = wo + Vector3(0, 0.05, 0)  # wie weit springt das Bild der Figur beim Hochsteigen in einem Takt?
	p.yaw = 0.0
	p._update_visuals(DT)
	var ruck := 0.0
	var alt: float = p.global_position.y + p.model.position.y
	for i in 100:
		p._local_move(DT)
		p._update_visuals(DT)
		if p.global_position.z < wo.z - 3.5:
			break
		var sprung := absf(p.global_position.y + p.model.position.y - alt)
		if sprung > 0.1 and "--gehtest" in OS.get_cmdline_user_args():
			print("RUCK %d: %.3f, y %.3f, Bild %.3f, stufe %.3f, z %.3f" % [i, sprung, p.global_position.y - wo.y, p.model.position.y, p.stufe_y, p.global_position.z - wo.z])
		ruck = maxf(ruck, sprung)
		alt = p.global_position.y + p.model.position.y
	if ruck > 0.1:
		f.append("gehen: Figur ruckt beim Hochsteigen um %.2f m" % ruck)
	var zaun := CollisionShape3D.new()  # so hoch wie der Zaun am Hain und an der Fabrik, davor eine Stufe: Stufen-Steigen hilft beim Springen nicht mit
	zaun.shape = BoxShape3D.new()
	var vj: float = p.JUMP * (1.0 + 0.06 * main.u("sprung")) * main.sprung_wunder()
	var zh := maxf(1.4, 0.35 + vj * vj / p.GRAVITY * 0.5 + 0.2)  # ein gelernter Sprung kam schon immer drüber, und die runde Kapsel rollt über die letzten 12 cm
	zaun.shape.size = Vector3(8, zh, 0.4)
	zaun.position = Vector3(0, zh * 0.5, -3.8)
	bau.add_child(zaun)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_press("sprint")
	p.global_position = wo + Vector3(0, 0.05, 0)
	for i in 600:
		p.sprung_t = p.SPRUNG_S  # hüpft die ganze Zeit dagegen
		p._local_move(DT)
		if "--gehtest" in OS.get_cmdline_user_args() and i % 10 == 0:
			print("ZAUN %d hoch %.2f: x %.2f y %.2f z %.2f v %s stufe %.2f" % [i, zh, p.global_position.x - wo.x, p.global_position.y - wo.y, p.global_position.z - wo.z, p.velocity, p.stufe_y])
	Input.action_release("sprint")
	if p.global_position.z < wo.z - 3.8:
		f.append("gehen: kommt mit Springen über den Zaun")
	p.global_position = wo + Vector3(0, 0.02, 0)
	for i in 30:  # erst auf den Boden, dann aus dem Stand los
		p._local_move(DT)
	p.lauf = Vector2.ZERO
	p.global_position = Vector3(wo.x, p.global_position.y, wo.z)
	for i in 13:
		p._local_move(DT)
	var schnell := Vector2(p.velocity.x, p.velocity.z).length()
	for i in 30:
		p._local_move(DT)
	if schnell < Vector2(p.velocity.x, p.velocity.z).length() * 0.95:
		f.append("gehen: nach 0,11 s noch nicht im vollen Tempo")
	Input.action_release("move_forward")
	for i in 13:
		p._local_move(DT)
	if Vector2(p.velocity.x, p.velocity.z).length() > 0.1:
		f.append("gehen: rutscht nach")
	p.global_position = wo + Vector3(0, 0.08, 0)
	p.velocity = Vector3(0, -2, 0)
	p.sprung_t = p.SPRUNG_S  # Leertaste kurz vor der Landung
	var hoch := false
	for i in 12:
		p._local_move(DT)
		hoch = hoch or p.velocity.y > 3.0
	if not hoch:
		f.append("gehen: Sprung kurz vor der Landung geht verloren")
	bau.queue_free()
	p.global_position = ort0
	p.velocity = Vector3.ZERO
	p.yaw = yaw0
	p.set_physics_process(true)
	if not meta0:
		p.remove_meta("reel")
	if not main.mobile:
		f.append_array(_fenster_tasten())
	return f


## Mit offenem Fenster ändert keine Spieltaste die Figur, und gehaltenes Esc klappt nicht auf und zu
func _fenster_tasten() -> Array:
	var f := []
	main.open_overlay("team")
	var e := InputEventKey.new()
	e.pressed = true
	for t in [KEY_V, KEY_H]:
		e.physical_keycode = t
		var vor := [p.first_person, p.riding]
		p._unhandled_input(e)
		if [p.first_person, p.riding] != vor:
			f.append("tasten: %s wirkt hinter dem Fenster" % OS.get_keycode_string(t))
	e.physical_keycode = KEY_ESCAPE
	e.echo = true
	main._unhandled_input(e)
	if main.overlay_kind != "team":
		f.append("tasten: gehaltenes Esc macht das Fenster zu")
	e.echo = false
	main._unhandled_input(e)
	if main.overlay_kind != "":
		f.append("tasten: Esc macht das Fenster nicht zu")
	return f
