extends RefCounted
## Kontrollbilder für das Hacken: --hacken=ZONE [--axt=STUFE]. Echter Schlag, echter Fall in starker Zeitlupe,
## je Ablauf ein Bogen snap_<name>.png mit mehreren Bildern (links oben nach rechts unten).

var main: Node
var kam: Camera3D
var baum := -1
const B := Vector2i(480, 270)


func bauen(args: PackedStringArray) -> void:
	var z := 2
	var axt := 0
	var nur := ""  # --nur=dritte: nur dieser eine Bogen
	for a in args:
		if a.begins_with("--hacken="):
			z = int(a.substr(9))
		elif a.begins_with("--axt="):
			axt = int(a.substr(6))
		elif a.begins_with("--nur="):
			nur = a.substr(6)
	main.sync_team([0.0, axt * 5, 20, 0, z, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
	var ziel: Vector3 = main._polar(z, -PI / 2, 0.55)
	for i in main.t_pos.size():
		if main.t_zone[i] == z and main.t_size[i] == 2 and main.t_state[i] == 0 and (baum < 0 or main.tree_pos(i).distance_to(ziel) < main.tree_pos(baum).distance_to(ziel)):
			baum = i
	var tp: Vector3 = main.tree_pos(baum)
	var weg := PackedInt32Array()  # freie Sicht: Nachbarn weg
	for i in main.t_pos.size():
		if i != baum and main.tree_pos(i).distance_to(tp) < 6.0 + main.tree_h(baum) * 1.8:
			weg.append(i)
	main.set_tree_states(weg, 2)
	for a in args:
		if a == "--hackton":  # mit --write-movie: Klangprobe für die Pegel-Messung
			main.shot_posen.append(["ton", _klangprobe])
			main.local_player.position = tp + Vector3(0, 0.1, main.tree_r(baum) + 1.3)
			main.local_player.set_meta("reel", true)
			return
	kam = Camera3D.new()
	main.add_child(kam)
	kam.fov = 60.0
	var lp = main.local_player
	lp.set_meta("reel", true)
	lp.position = tp + Vector3(0, 0.1, main.tree_r(baum) + 1.35)
	lp.yaw = 0.0
	lp.pitch = -0.12
	for p in [["kerbe", _kerbe], ["ich", _ablauf.bind("ich", 16, 0.045, true, false)], ["dritte", _ablauf.bind("dritte", 16, 0.045, false, false)], ["fall", _ablauf.bind("fall", 20, 0.1, false, true)]]:
		if nur == "" or nur == p[0]:
			main.shot_posen.append(p)


func _hol(bogen: Image, k: int) -> void:
	await RenderingServer.frame_post_draw
	var im: Image = main.get_viewport().get_texture().get_image()
	im.resize(B.x, B.y)
	im.convert(Image.FORMAT_RGB8)
	bogen.blit_rect(im, Rect2i(Vector2i.ZERO, B), Vector2i(k % 4 * B.x, k / 4 * B.y))


func _voll() -> void:
	main.t_state[baum] = 0
	main.t_hp[baum] = main.tree_max_hp(baum)
	main._set_tree_visual(baum)


func _kerbe() -> void:
	var tp: Vector3 = main.tree_pos(baum)
	var r: float = main.tree_r(baum)
	var bogen := Image.create(B.x * 4, B.y * 2, false, Image.FORMAT_RGB8)
	for k in main.plant_vis:
		for mi in main.plant_vis[k]:
			mi.visible = false
	main.hg.eigen_baum = baum
	main.hg.kerbe_setzen(baum)
	main.local_player.model.visible = false
	for k in 8:
		main.t_hp[baum] = main.tree_max_hp(baum) * [0.96, 0.75, 0.5, 0.25, 0.08, 0.08, 0.08, 0.5][k]
		main._set_tree_visual(baum)
		kam.position = tp + Vector3([0.0, 0.0, 0.0, 0.0, 0.0, 1.5, -2.4, 1.2][k] * (r + 0.6), 1.7, (r + 2.4) * (0.75 if k > 4 else 1.0))
		kam.look_at(tp + Vector3(0, 1.0, 0))
		kam.current = true
		await main.get_tree().create_timer(0.3).timeout
		await _hol(bogen, k)
	bogen.save_png("user://snap_kerbe_bogen.png")


func _ablauf(name: String, n: int, dt: float, ich: bool, fall: bool) -> void:
	var lp = main.local_player
	for k in main.plant_vis:  # kein Busch vor der Linse
		for mi in main.plant_vis[k]:
			mi.visible = false
	var tp: Vector3 = main.tree_pos(baum)
	var r: float = main.tree_r(baum)
	_voll()
	lp.model.visible = true
	if lp.first_person != ich:
		lp.toggle_view()
	lp.position = tp + Vector3(0.0 if ich else -0.75, 0.1, r + 1.3)  # die Schulterkamera zielt 0,9 m rechts von der Figur
	lp.set_meta("autochop", true)
	if ich:
		lp.cam.current = true
	else:
		var h: float = main.tree_h(baum)
		kam.position = tp + (Vector3(h * 0.95 + 4.0, h * 0.3 + 1.5, h * 0.15) if fall else Vector3(3.6, 1.9, r + 2.6))
		kam.look_at(tp + (Vector3(0, h * 0.3, -h * 0.45) if fall else Vector3(0, 1.2, r * 0.7)))
		kam.current = true
	await main.get_tree().create_timer(1.0).timeout
	if name == "ich" or name == "dritte":
		print("HACKEN %s treffer bisher %d" % [name, int(main.combo.get(1, [0, 0])[0])])
	if fall:
		main.t_hp[baum] = 0.5
		var warte := 0
		while main.t_state[baum] == 0 and warte < 200:
			warte += 1
			await main.get_tree().process_frame
		print("HACKEN fall nach %d Bildern, umgehauen %s" % [warte, main.t_state[baum] != 0])
		if main.t_state[baum] == 0:
			main.fell_tree(baum, Vector3.FORWARD)
	Engine.time_scale = 0.35 if fall else 0.16  # Software-Bild: Schrittweite je Bild höchstens 0,13 s mal Zeitlupe
	var bogen := Image.create(B.x * 4, B.y * ((n + 3) / 4), false, Image.FORMAT_RGB8)
	var t := 0.0
	for k in n:
		await _hol(bogen, k)
		print("HACKEN bild %d" % k)
		t = 0.0
		while t < dt:
			await main.get_tree().process_frame
			t += main.get_process_delta_time()
	Engine.time_scale = 1.0
	bogen.save_png("user://snap_%s_bogen.png" % name)
	lp.remove_meta("autochop")


## Alle Werkzeug-Klassen nacheinander, dazu drei gedachte Mitspieler, die mithacken, und Domino-Fälle
func _klangprobe() -> void:
	var lp = main.local_player
	var tp: Vector3 = main.tree_pos(baum)
	if not lp.first_person:
		lp.toggle_view()
	main.get_viewport().disable_3d = true  # nur Ton: Bild kostet sonst Stunden
	main.vis_r = 60.0
	var viele := [baum]
	for i in main.t_pos.size():
		if viele.size() < 6 and main.t_zone[i] == main.t_zone[baum] and main.t_state[i] == 0 and main.tree_pos(i).distance_to(tp) < 30.0:
			viele.append(i)
	for runde in 2:  # 0 allein, 1 zu viert
		for st in [0, 3, 4, 5, 6, 9, 14]:
			main.tool_level = st * 5
			main.saw_heat = 0.0
			_voll()
			main.t_hp[baum] = 1e30
			lp.set_meta("autochop", true)
			print("HACKTON %.2f runde %d stufe %d" % [Engine.get_frames_drawn() / 30.0, runde, st])
			var t := 0.0
			var mit := 0.0
			while t < 3.0:
				await main.get_tree().process_frame
				var d: float = main.get_process_delta_time()
				t += d
				mit -= d
				lp.stuck = false
				if runde == 1 and mit <= 0.0:
					mit = maxf(0.095, main.tool_cd())
					for k in 3:
						main.hg.ton.hieb(tp + Vector3(k * 2 - 2, 1, 1.5), randf() < 0.3, lp, baum, -5.0)
			lp.remove_meta("autochop")
			main.saw_heat = 0.0
			print("HACKTON %.2f fall" % (Engine.get_frames_drawn() / 30.0))
			for k in (1 if runde == 0 else viele.size()):
				main.t_state[viele[k]] = 0
				main.t_hp[viele[k]] = 0.0
				main.fell_tree(viele[k], Vector3.FORWARD)
			await main.get_tree().create_timer(2.2).timeout
			for k in viele:
				main.t_state[k] = 0
				main._set_tree_visual(k)
	print("HACKTON %.2f ende" % (Engine.get_frames_drawn() / 30.0))


# ================================================================ Update 158: --sturbaum=ZONE [--nur=wach,weicht,...]

func stur_bauen(z: int, args: PackedStringArray) -> void:
	var nur := PackedStringArray()
	for a in args:
		if a.begins_with("--nur="):
			nur = a.substr(6).split(",")
	main.sync_team([0.0, 15, 20, 0, maxi(z, 2), 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
	var ziel: Vector3 = main._polar(z, -PI / 2, 0.55)
	for i in main.t_pos.size():
		if main.t_zone[i] == z and main.t_size[i] == 2 and main.t_state[i] == 0 and (baum < 0 or main.tree_pos(i).distance_to(ziel) < main.tree_pos(baum).distance_to(ziel)):
			baum = i
	var tp: Vector3 = main.tree_pos(baum)
	var weg := PackedInt32Array()
	for i in main.t_pos.size():
		if i != baum and main.tree_pos(i).distance_to(tp) < (7.0 if not "fall" in nur else 32.0):
			weg.append(i)
	main.set_tree_states(weg, 2)
	kam = Camera3D.new()
	main.add_child(kam)
	kam.fov = 50.0
	var lp = main.local_player
	lp.set_meta("reel", true)
	lp.position = tp + Vector3(-1.3, 0.1, main.tree_r(baum) + 1.9)
	lp.yaw = -0.35
	for p in [["wach", _stur_folge.bind("wach", "", 0.0, 12, 0.25)], ["weicht", _stur_folge.bind("weicht", "weicht", 0.0, 8, 0.19)], ["faengt", _stur_folge.bind("faengt", "faengt", 0.0, 12, 0.26)],
			["gaehnt", _stur_folge.bind("gaehnt", "gaehnt", 0.0, 12, 0.22)], ["fall", _stur_folge.bind("fall", "fall", 0.0, 24, 0.29)], ["weich", _weich], ["funde", _funde]]:
		if nur.is_empty() or p[0] in nur:
			main.shot_posen.append(p)


func _stur_folge(name: String, streich: String, _x: float, n: int, dt: float) -> void:
	var s: Node = main.stur
	var tp: Vector3 = main.tree_pos(baum)
	var r: float = main.tree_r(baum)
	var h: float = main.tree_h(baum)
	for k in main.plant_vis:
		for mi in main.plant_vis[k]:
			mi.visible = false
	kam.current = true
	kam.position = tp + Vector3(1.6, 2.2, r + 4.6 + s.gross)
	kam.look_at(tp + Vector3(0, 2.1, 0))
	if s.baum != baum:
		s.wecken(baum, 1)
		if name != "wach":
			await main.get_tree().create_timer(3.2).timeout
	kam.position = tp + Vector3(-0.1, 2.3, r + 3.6 + 1.6 * s.gross)
	kam.look_at(tp + Vector3(0, s.kopf_y - 0.2, 0))
	if streich == "fall":
		kam.position = tp + Vector3(2.6, 2.6, r + 5.6)
		kam.look_at(tp + Vector3(0, 2.6, -1.0))
		s.rest = 1
		s.plan = {}
		s.sperr = 0.0
		s.uhr += 5.0
		main._damage_tree(1, baum, 1.0, tp + Vector3(0, 0, 2))
	elif streich != "":
		s.stur_streich(streich, 1)
	Engine.time_scale = 0.12  # nur fürs Foto: das Software-Bild ist langsam
	var bogen := Image.create(B.x * 4, B.y * ((n + 3) / 4), false, Image.FORMAT_RGB8)
	for k in n:
		if streich == "fall" and k == 14:  # unten: näher ran
			var f: Vector3 = Vector3(0, 0, -h * 0.35)
			kam.position = tp + Vector3(3.4, 4.2, 3.4)
			kam.look_at(tp + f * 0.35 + Vector3(0, 1.6, 0))
		await _hol(bogen, k)
		if k == 5:
			main.get_viewport().get_texture().get_image().save_png("user://snap_%s_gross.png" % name)
		var t := 0.0
		while t < dt:
			await main.get_tree().process_frame
			t += main.get_process_delta_time()
	Engine.time_scale = 1.0
	bogen.save_png("user://snap_%s_bogen.png" % name)


## Ich-Sicht am dicken Baum mit frischer Kerbe: weiche Stelle in Ruhe und genau im Takt ("jetzt!"), auch direkt neben der Kerbe
func _weich() -> void:
	var lp = main.local_player
	var j := _anderer()
	var tp: Vector3 = main.tree_pos(j)
	for k in main.plant_vis:
		for mi in main.plant_vis[k]:
			mi.visible = false
	lp.model.visible = true
	if not lp.first_person:
		lp.toggle_view()
	lp.position = tp + Vector3(0, 0.1, main.tree_r(j) + 1.6)
	lp.yaw = 0.0
	lp.pitch = -0.05
	lp.cam.current = true
	await main.get_tree().create_timer(1.0).timeout
	main.hg.eigen_baum = j
	main.hg.kerbe_setzen(j)
	main.t_hp[j] = main.tree_max_hp(j) * 0.6
	main._set_tree_visual(j)
	await main.get_tree().create_timer(0.8).timeout
	for bild in ["ruhe", "jetzt", "kerbe_ruhe", "kerbe_jetzt"]:
		print("WEICH ", bild, " ", lp.weak != null, " ", lp.weak_key)
		if lp.weak == null:
			return
		if bild == "kerbe_ruhe":  # schlimmster Fall: genau neben der Kerbe
			lp.weak_pos = tp + Vector3(0.3, 1.25, main.tree_r(j) + 0.05)
			lp.weak.global_position = lp.weak_pos
		lp.chop_timer = 0.0
		for f in 4:
			lp.ready_at = Time.get_ticks_msec() + (5000 if "jetzt" in bild else -5000)
			await main.get_tree().process_frame
		await RenderingServer.frame_post_draw
		main.get_viewport().get_texture().get_image().save_png("user://snap_weich_%s.png" % bild)


func _anderer() -> int:
	for i in main.t_pos.size():
		if i != baum and main.t_zone[i] == main.t_zone[baum] and main.t_size[i] == 2 and main.t_state[i] == 0:
			return i
	return baum


func _funde() -> void:
	var bogen := Image.create(B.x * 4, B.y * 2, false, Image.FORMAT_RGB8)
	kam.current = true
	var schon := {}
	var n := 0
	for i in main.t_pos.size():
		var f: int = main.hs.fund(i)
		if f < 0 or schon.has(f) or main.t_state[i] != 0:
			continue
		schon[f] = true
		var l: Transform3D = main.hs._fund_lage(i)
		var aus := -l.basis.z
		var weg := PackedInt32Array()
		for j in main.t_pos.size():
			if j != i and main.tree_pos(j).distance_to(main.tree_pos(i)) < 8.0:
				weg.append(j)
		main.set_tree_states(weg, 2)
		main.local_player.position = main.tree_pos(i) + aus * 6.0 + aus.cross(Vector3.UP) * 3.0 + Vector3(0, 0.3, 0)
		kam.position = l.origin + aus * 2.3 + aus.cross(Vector3.UP) * 1.2 + Vector3(0, 0.2, 0)
		kam.look_at(l.origin)
		await main.get_tree().create_timer(3.0).timeout
		await _hol(bogen, n)
		n += 1
	bogen.save_png("user://snap_funde_bogen.png")
