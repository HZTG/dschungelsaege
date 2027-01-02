extends Node
## Nur zum Fotografieren, kommt nicht ins Spiel
const LP := preload("res://lagerplan.gd")
var main: Node

func los() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var je := {}
	for po in main.shot_posen:
		je[po[0]] = po[1]
	var st: Node = main.funktionen.stimmung
	var ui := ["tagebuch_1", "tagebuch_3"]
	var l := [
		["dorf_im_regen", func():
			await je.regen_tanz.call()
			st.guss.schauer(5)
			for i in 30:
				st.guss.leute.tick(0.05, 0.0, 0.0, true)
			var t0: Vector3 = st.guss.taenzer.f.n.position if st.guss.taenzer else LP.MITTE
			var k := 0
			for f in st.guss.leute.liste:   # für das Gruppenbild zusammengerückt
				f.warte = 0.0
				f.n.visible = true
				f.n.position = t0 + [Vector3(-2.6, 0, 1.4), Vector3(2.5, 0, 0.6), Vector3(-1.3, 0, 3.0), Vector3(1.5, 0, 2.7), Vector3(-4.3, 0, -0.8), Vector3(4.4, 0, -1.6), Vector3(3.4, 0, 2.9), Vector3(-3.6, 0, 3.2)][k % 8]
				f.ziel = f.n.position + Vector3(2.0 - k % 3, 0, 9.0)
				k += 1
			for i in 4:
				st.guss.leute.tick(0.02, 0.0, 0.0, true)
				for f in st.guss.leute.liste:
					f.n.rotation.y = PI + 0.35 * sin(f.i * 2.0)
					st.guss._haelt(f)
			st.guss.process_mode = Node.PROCESS_MODE_DISABLED
			if st.guss.taenzer:
				st.guss.taenzer.f.n.rotation.y = PI
			st.kamera(t0 + Vector3(0.6, 1.9, 8.6), t0 + Vector3(0.2, 1.0, 0))],
		["tanz_von_vorn", func():
			st.guss.process_mode = Node.PROCESS_MODE_INHERIT
			await je.regen_tanz.call()
			await _spielzeit(1.0)
			st.guss.process_mode = Node.PROCESS_MODE_DISABLED
			var n: Node3D = st.guss.taenzer.f.n
			st.kamera(n.position + Vector3(0, 1.0, 0) - n.basis.z.normalized() * 3.6 + Vector3(0.9, 0.5, 0), n.position + Vector3(0, 0.9, 0))],
		["regen_a", _dorf.bind(0.5)], ["regen_b", _dorf.bind(2.0)], ["regen_c", _dorf.bind(3.6)], ["regen_d", _dorf.bind(5.1)],
		["haken_a", _haken.bind(0.7)], ["haken_b", _haken.bind(2.2)], ["haken_c", _haken.bind(-0.8)], ["haken_d", _haken.bind(3.5)],
		["tanz_in_der_pfuetze", je.regen_tanz], ["brett_ueber_dem_kopf", je.regen_brett], ["blatt_ueber_dem_kopf", je.regen_blatt], ["eimer_ueber_dem_kopf", je.regen_eimer],
		["nebel_1_0", _nebel.bind(1, 0.0)],
		["nebel_1_1", _nebel.bind(1, 0.6)],
		["nebel_1_2", _nebel.bind(1, -0.6)],
		["nebel_1_3", _nebel.bind(1, 1.2)],
		["nebel_2_0", _nebel.bind(2, 0.0)],
		["nebel_2_1", _nebel.bind(2, 0.6)],
		["nebel_2_2", _nebel.bind(2, -0.6)],
		["nebel_2_3", _nebel.bind(2, 1.2)],
		["morgennebel_zone2", je.nebel_z2_30], ["morgennebel_zone5", je.nebel_z5_32], ["morgennebel_zone1", je.nebel_z1_27],
		["spaene_im_bart", je.spaene_voll], ["spaene_schuetteln", je.spaene_schuettelt], ["voller_rucksack", je.sack_voll], ["voller_rucksack_vorn", je.sack_voll_vorn],
		["aufwachen_huhn", je.wach_01_huhn], ["aufwachen_eimer", je.wach_05_eimer], ["aufwachen_holz", je.wach_07_holz], ["aufwachen_hahn", je.wach_09_hahn], ["aufwachen_zaehne", je.wach_11_putzen],
		["ende", je.wach_ende],
		["baum_faellt", je.fall_03], ["baum_faellt_zone8", je.fall_08], ["baum_faellt_zone13", je.fall_13],
		["tagebuch", je.tagebuch_1], ["tagebuch_mehr", je.tagebuch_3], ["zu", je.tagebuch_zu],
		["wurzelhaken_zieht", je.stumpf_haken_zug], ["wurzelhaken_stuempfe_fliegen", je.stumpf_haken_raus], ["wurzelhaken_buendel", je.stumpf_haken_buendel],
		["auf_dem_stumpf_sitzen", je.stumpfsitz_dick], ["hut_fliegt_weg", je.hutwind_flug], ["kapi_hat_den_hut", je.hutwind_kapi], ["pinguin_hat_den_hut", je.hutwind_pingu], ["kueken_im_hut", je.hutwind_kueken]]
	main.cfg.auto_q = false
	main.cfg.spar = 0
	main.cfg.quality = 2
	main._apply_settings()
	var nur := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nur223="):
			nur = a.substr(9).split(",")
	for b in l:
		if nur and not b[0] in nur:
			continue
		get_window().size = Vector2i(480, 270)
		get_tree().paused = false
		get_viewport().disable_3d = true   # bis zum Foto läuft das Spiel so schnell wie im echten Leben
		await get_tree().create_timer(0.3).timeout
		await b[1].call()
		if b[0] == "baum_faellt" or b[0].begins_with("baum_faellt_"):
			await _spielzeit(0.95)
		elif b[0] in ["spaene_schuetteln"]:
			await _spielzeit(0.9)
		else:
			await _spielzeit(0.25)
		if b[0] in ["ende", "zu"]:
			continue
		get_tree().paused = true
		get_viewport().disable_3d = false
		get_viewport().scaling_3d_scale = 1.0
		get_window().size = Vector2i(1600, 900)
		get_viewport().msaa_3d = Viewport.MSAA_4X
		var buch: bool = b[0].begins_with("tagebuch")
		main.ui_root.visible = buch
		var weg: Array = main.find_children("*", "Label3D", true, false).filter(func(x): return x.billboard != 0 and x.is_visible_in_tree())
		for x in weg:
			x.visible = false
		main.funktionen.sprechblasen.visible = false
		for i in 4:
			await get_tree().process_frame
		var im := get_viewport().get_texture().get_image()
		im.save_png("user://snap_b_%s.png" % b[0])
		print("B223 ", b[0], " ", im.get_size())
		for x in weg:
			if is_instance_valid(x):
				x.visible = true
	get_tree().quit()

## So viel Spielzeit, egal wie langsam der Rechner malt (main deckelt ein Bild bei 0,133 s)
func _spielzeit(s: float) -> void:
	while s > 0.0:
		await get_tree().process_frame
		s -= minf(get_process_delta_time(), 0.133)


func _nebel(z: int, w: float) -> void:
	var st: Node = main.funktionen.stimmung
	main.unlocked_zone = 3
	main.world_event = ""
	main.draussen.klima.force = "trocken"
	while st.nebel.morgen(main.draussen.klima.tage()) < 1.0:
		main.prog.get_or_add("klima", {})["tage"] = main.draussen.klima.tage() + 1
	main.day_time = 0.3
	var r: float = lerpf(main.ZR[z - 1], main.ZR[z], 0.35)
	var o: Vector3 = main._at_q(main.trail_angle(1 + (1 if w > 1.0 else 0), r), r)
	var hin: Vector3 = (o - main._flat(main.CENTER)).normalized().rotated(Vector3.UP, w)
	main._pose(o + Vector3(0, 0.1, 0), o + hin * 10.0, 0.0)
	main.zonen.sofort(o)
	await get_tree().create_timer(7.0).timeout
	main.day_time = 0.3
	main._pose(o + Vector3(0, 0.1, 0) + hin * 4.0, o + hin * 14.0, 0.0)
	main.local_player.model.visible = true
	main.local_player.rotation.y = atan2(-hin.x, -hin.z)
	st.kamera(o - hin * 1.5 + Vector3(0, 2.3, 0) + hin.cross(Vector3.UP) * 1.2, o + hin * 9.0 + Vector3(0, 2.2, 0))


func _dorf(w: float) -> void:
	var g: Node = main.funktionen.stimmung.guss
	g.process_mode = Node.PROCESS_MODE_INHERIT
	main.day_time = 0.5
	g.zeigen = true
	main.world_event = "regen"
	main.event_left = 900.0
	main._pose(LP.MITTE + Vector3(0, 0.1, 12), LP.MITTE, 0.0)
	await get_tree().create_timer(2.5).timeout
	g.schauer(5)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	var t0: Vector3 = g.taenzer.ort if g.taenzer else LP.MITTE
	var vor := Vector3(sin(w), 0, cos(w))      # dort steht die Kamera
	var quer := Vector3(vor.z, 0, -vor.x)
	var l: Array = g.leute.liste.filter(func(f): return f.has("schutz")).slice(0, 7)
	for i in g.leute.liste.size():
		g.leute.liste[i].n.visible = false
	for i in 4:
		g.leute.tick(0.03, 0.0, 0.0, true)
	for i in l.size():
		var f: Dictionary = l[i]
		var x: Array = [[-1.9, 1.0], [1.9, 0.7], [-3.4, -1.0], [3.6, -1.4], [-1.2, -2.6], [1.5, -2.9], [0.2, -4.6]][i]
		f.n.visible = true
		f.n.position = t0 + quer * x[0] + vor * x[1]
		f.n.rotation.y = atan2(-vor.x, -vor.z) + 0.5 * sin(i * 2.3)
		if f.has("bein_l"):
			f.bein_l.rotation.x = 0.6 if i % 2 else -0.6
			f.bein_r.rotation.x = -f.bein_l.rotation.x
		g._haelt(f)
	if g.taenzer:
		g.taenzer.f.n.position = t0 + Vector3(0, 0.3, 0)
		g.taenzer.f.n.rotation.y = atan2(-vor.x, -vor.z)
	main.funktionen.stimmung.kamera(t0 + vor * 6.0 + Vector3(0, 2.0, 0), t0 - vor * 1.0 + Vector3(0, 1.0, 0))


func _haken(w: float) -> void:
	main.set_tree_states(PackedInt32Array(Array(main._trees_near(main.local_player.global_position, 14.0))), 1)
	await main.shot_posen.filter(func(p): return p[0] == "stumpf_haken_raus")[0][1].call()
	var p: Node3D = main.local_player
	p.model.visible = true
	var vor: Vector3 = -p.global_basis.z.rotated(Vector3.UP, w)
	main.funktionen.stimmung.kamera(p.global_position + vor * 6.5 + Vector3(0, 2.9, 0), p.global_position + Vector3(0, 0.9, 0) + vor * 1.0)
