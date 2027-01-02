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
			for i in 90:
				st.guss.leute.tick(0.05, 0.0, 0.0, true)
				for f in st.guss.leute.liste:
					st.guss._haelt(f)
			var mitte := Vector3.ZERO
			var da: Array = st.guss.leute.liste.filter(func(f): return f.n.visible)
			print("B223 ", da.map(func(f): return [f.n.position, f.get("schutz")]))
			da.sort_custom(func(a, b): return a.n.position.distance_to(LP.MITTE) < b.n.position.distance_to(LP.MITTE))
			for f in da.slice(0, 3):
				mitte += f.n.position / 3.0
			st.kamera(mitte + Vector3(3.0, 2.6, 8.5), mitte + Vector3(0, 0.9, 0))],
		["tanz_in_der_pfuetze", je.regen_tanz], ["brett_ueber_dem_kopf", je.regen_brett], ["blatt_ueber_dem_kopf", je.regen_blatt], ["eimer_ueber_dem_kopf", je.regen_eimer],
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
