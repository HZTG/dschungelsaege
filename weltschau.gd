extends RefCounted
## Kontrollbilder Welt außerhalb vom Camp (--weltschau=TEIL): jeder Ort mit freier Kamera.
## Teile: wald, fabrik, mine, inseln, bau, baeume, ego.

const BAU := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]  # Bauteile ohne eigenes Modell in PIECES


static func posen(main: Node, teil: String) -> void:
	var sp: Array = main.shot_posen
	var flug := Camera3D.new()
	flug.fov = 60.0
	flug.far = 400.0
	main.add_child(flug)
	var blick := func(p: Vector3, z: Vector3) -> void:
		main.day_time = 0.45
		var v: Vector3 = main._flat(p - z).normalized()
		main.local_player.position = p + v * 1.5 + Vector3(0, -1.4, 0)
		if not main.local_player.first_person:
			main.local_player.toggle_view()
		main.local_player.view_pivot.visible = false
		main.build_all_near(z)
		flug.look_at_from_position(p, z)
		flug.current = true
	var bild := func(nm: String, p: Vector3, z: Vector3, tun := Callable()) -> void:
		sp.append([nm, func():
			if tun.is_valid():
				tun.call()
			blick.call(p, z)
			await main.get_tree().create_timer(2.0).timeout
			blick.call(p, z)])
	main.draussen.klima.force = "trocken"
	main.world_event = ""
	match teil:
		"wald":
			_wald(main, bild)
		"fabrik":
			_fabrik(main, bild)
		"mine":
			_mine(main, bild)
		"inseln":
			_inseln(main, bild)
		"bau":
			_bau(main, bild)
		"baeume":
			_baeume(main, bild)
		"ego":
			_ego(main)
	if teil.begins_with("b198"):  # Aussehen 160 bis 175: --weltschau=b198 oder b198:tor,karte
		_b198(main, bild)
		var nur := teil.get_slice(":", 1).split(",") if ":" in teil else PackedStringArray()
		main.shot_posen = sp.filter(func(e): return nur.is_empty() or Array(nur).any(func(x): return str(e[0]).begins_with(x)))


## Richtung zum Camp
static func _heim(main: Node, p: Vector3) -> Vector3:
	return main._flat(main.CENTER - p).normalized()


static func _wald(main: Node, bild: Callable) -> void:
	main.unlocked_zone = 25
	var h: Vector3 = main.HAIN_POS
	bild.call("hain_zaun", h + Vector3(main.HAIN_HALF + 9.0, 3.0, 6.0), h + Vector3(main.HAIN_HALF, 0.8, -3.0))
	for k in 2:
		var l: Vector3 = main._truck_spots([2, 5][k])[0]
		bild.call("holzlaster%d" % k, l + [Vector3(-7, 3.2, -8), Vector3(7, 3.2, 8)][k], l + Vector3(0, 1.4, 0), func(): _roden(main, l, 9.0))
	var li: Vector3 = main.lichtung_pos(3)
	bild.call("lichtung", li + Vector3(-4, 3.0, 8), li + Vector3(0, 0.8, 0))
	var g: Transform3D = main.geheim_root.global_transform
	bild.call("huette", g * Vector3(3.0, 2.6, -11.0), g * Vector3(0, 1.8, 0))
	bild.call("huette_innen", g * Vector3(-2.6, 2.3, -2.2), g * Vector3(2.6, 0.6, 0.0))
	bild.call("huette_innen2", g * Vector3(2.4, 2.3, 0.4), g * Vector3(-3.0, 1.2, -0.6))
	var k: Transform3D = main.koenig.global_transform.orthonormalized()
	bild.call("koenig", k * Vector3(4.0, 4.0, -13.0), k * Vector3(0, 3.6, 0))
	var f: Vector3 = main._polar(2, -PI / 2, 0.45)
	bild.call("posten_fahne", f + Vector3(-1.5, 2.2, 4.5), f + Vector3(0, 1.4, 0), func():
		_roden(main, f, 6.0)
		main.prog["hw"] = [{"n": "Bodo", "lvl": 1, "post": [f.x, f.z], "beruf": "faeller", "task": "faellen"}])
	var s: Vector3 = main.station_pos.hafen
	bild.call("luftschiff", s + Vector3(-13, 5.0, -17), s + Vector3(0, 8.0, 0), func():
		main.ship = {"zone": 1, "want": 20, "got": 3, "bonus": 3.0, "left": 300.0, "paid": 0.0}
		main.ship_y = 8.0)
	bild.call("hafen", s + Vector3(-6, 3.4, -8), s + Vector3(0, 0.8, 0))


static func _fabrik(main: Node, bild: Callable) -> void:
	main.unlocked_zone = 25
	var f: Vector3 = main.FAB_POS
	bild.call("fab_zu", f + Vector3(-main.FAB_HALF - 9.0, 3.0, 5.0), f + Vector3(-main.FAB_HALF, 1.0, -4.0), func():
		main.sync_fab({"open": false, "lvl": [0, 0, 0, 0, 0], "helper": [false, false, false, false, false], "power": 0, "lager": 0}))
	bild.call("fab_leer", f + Vector3(-4, 3.4, -11), f + Vector3(1, 0.8, 0), func():
		main.sync_fab({"open": true, "lvl": [0, 0, 0, 0, 0], "helper": [false, false, false, false, false], "power": 0, "lager": 0}))
	var voll := func(kraft: int):
		main.sync_fab({"open": true, "lvl": [3, 2, 5, 1, 2], "helper": [true, false, true, false, true], "power": kraft, "lager": 0})
		main.fab_view.active = true
		main.fab_view.buf = {"in": 9, "brett": 30, "spaene": 6, "pellet": 4, "trocken": 60, "moebel": 20}
	bild.call("fab_ganz", f + Vector3(-9, 5, -13), f + Vector3(1, 2, 0), voll.bind(1))
	bild.call("fab_wasserrad", f + Vector3(-11, 2.8, -14), f + Vector3(-8, 1.8, -8), voll.bind(1))
	bild.call("fab_dampf", f + Vector3(-11, 2.8, -14), f + Vector3(-8, 1.8, -8), voll.bind(2))
	for i in 5:
		var m: Vector3 = main.fab_machines[i].global_position
		bild.call("fab_m%d" % i, m + Vector3(-2.6, 2.6, -5.5), m + Vector3(0, 1.4, 0), voll.bind(2))
	bild.call("fab_trichter", f + Vector3(-14.5, 2.6, -5), f + Vector3(-10.5, 1.4, 0), voll.bind(2))


static func _mine(main: Node, bild: Callable) -> void:
	main.unlocked_zone = 25
	var m: Vector3 = main.MINE_POS
	var d: Vector3 = main.mine_dir()
	bild.call("mine_aussen", m + d * 27.0 + d.cross(Vector3.UP) * 5.0 + Vector3(0, 4, 0), m + d * 4.0 + Vector3(0, 2.6, 0))
	for k in 3:
		var c: Vector3 = main.cave_center(k)
		bild.call("etage%d" % (k + 1), c + Vector3(3, 3.2, 17), c + Vector3(0, 2.6, 0))
		bild.call("etage%d_korb" % (k + 1), c + Vector3(-3, 3.0, 9), main.korb_pos(k) + Vector3(0, 1.8, 0))
	var a: Vector3 = main.amboss_pos()
	bild.call("zwerg_schmiede", a + Vector3(-1.5, 3.0, 9.0), a + Vector3(0, 1.6, 0))
	bild.call("zwerg_esse", a + Vector3(-1.0, 2.2, 3.4), a + Vector3(-4.5, 1.2, -2.0))
	var c2: Vector3 = main.cave_center(2)
	bild.call("gruft", c2 + Vector3(3, 2.6, -13), c2 + Vector3(0, 2.0, -main.CAVE_R + 3.0))
	bild.call("lava", c2 + Vector3(-3, 2.6, -1), c2 + Vector3(-8, 0.3, -6))
	bild.call("wasserfall", main.cave_center(0) + Vector3(-14, 2.4, 3), main.cave_center(0) + Vector3(-main.CAVE_R + 2.0, 2.4, 0))
	bild.call("grotte", main.minen2.grotte(0) + Vector3(-2, 2.6, 6), main.minen2.grotte(0) + Vector3(0, 1.0, -4))


static func _inseln(main: Node, bild: Callable) -> void:
	main.unlocked_zone = 25
	main.prog["inseln"] = true
	var f: Vector3 = main.FLOSS_POS
	bild.call("floss", f + Vector3(-5, 2.8, 7), f + Vector3(0, 0.6, 0))
	var d: Vector3 = main.DOCK_END
	bild.call("insel_dorf", d + Vector3(-4, 5, 15), d + Vector3(0, 2, -14))
	bild.call("steg", d + Vector3(-5, 2.6, 6), d + Vector3(0, 0.8, -2))
	var c: Vector3 = main.INSELN[0].pos
	bild.call("pfahlhaus", c + Vector3(4.0, 3.0, -3.0), c + Vector3(8, 2.6, -12))
	bild.call("turm", main.TURM_POS + Vector3(9, 4, 14), main.TURM_POS + Vector3(0, 6, 0))
	bild.call("seil_tal", main.SEIL_TAL + Vector3(-5, 3, 8), main.SEIL_TAL + Vector3(0, 2.4, 0))
	for k in [1, 2, 3]:
		var p: Vector3 = main.INSELN[k].pos
		var zu: Vector3 = main._flat(c - p).normalized()
		bild.call("insel%d" % k, p + zu * (float(main.INSELN[k].r) + 8.0) + Vector3(0, 9.0, 0), p + Vector3(0, 3.0, 0))
		bild.call("bruecke%d" % k, c - zu * (float(main.INSELN[0].r) - 5.0) + Vector3(1.6, 2.6, 0), c - zu * (float(main.INSELN[0].r) + 8.0) + Vector3(0, 1.0, 0))
	bild.call("berg_station", main.seil_top() + Vector3(-5, 3.0, 7), main.seil_top() + Vector3(0, 2.0, 0))


## Alle Bauteile auf einer freien Bühne
static func _bau(main: Node, bild: Callable) -> void:
	var start := Vector3(0, 150, 300)
	var boden := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 40)
	boden.mesh = pm
	boden.material_override = main._mat(Color(0.45, 0.58, 0.32))
	boden.position = start + Vector3(0, -0.02, 0)
	main.add_child(boden)
	var x := -42.0
	for t in BAU:
		var n := Node3D.new()
		main.add_child(n)
		n.position = start + Vector3(x, 0, 0)
		n.rotation.y = PI + 0.0
		main._build_piece(t, n, false)
		var hoch: float = {10: 7.0, 13: 9.0, 11: 4.0}.get(t, 2.6)
		bild.call("bau%02d" % t, n.position + Vector3(-1.6 - hoch * 0.35, hoch * 0.6 + 0.8, 3.0 + hoch * 1.25), n.position + Vector3(0, hoch * 0.45, 0))
		x += 6.0


static func _roden(main: Node, p: Vector3, r: float) -> void:
	var ids: PackedInt32Array = main._clear_ids(p, r)
	for i in ids:
		main.t_state[i] = 2
	main.set_tree_states(ids, 2)


static func _baeume(main: Node, bild: Callable) -> void:
	main.unlocked_zone = 25
	var arten := ["gold", "juwel", "ent", "waechter", "nebel", "nebelriese", "knoten", "boss", "boss", "boss", "boss", "boss"]
	for i in arten.size():
		var p: Vector3 = main._polar(3, -PI / 2 + i * 0.12, 0.5)
		var g: Vector2 = main._special_size(arten[i])
		var weit: float = g.y * 1.25 + g.x * 3.0 + 4.0
		var v := _heim(main, p)
		bild.call("baum%02d_%s" % [i, arten[i]], p + v.rotated(Vector3.UP, 0.35) * weit + Vector3(0, g.y * 0.4 + 1.0, 0), p + Vector3(0, g.y * 0.55, 0), func():
			_roden(main, p, 24.0)
			_roden(main, p + v * 18.0, 18.0)
			_roden(main, p + v * 40.0, 16.0)
			main._make_special(9000 + i, arten[i], maxi(0, i - 7), p, 100.0, 100.0))
	var mg: Vector3 = main.mega_pos()
	bild.call("mega", mg + _heim(main, mg) * 215.0 + Vector3(0, 45, 0), mg + Vector3(0, 80, 0))
	bild.call("mega_nah", mg + _heim(main, mg) * 48.0 + Vector3(0, 5, 0), mg + Vector3(0, 14, 0))


static func _ego(main: Node) -> void:
	var sp: Array = main.shot_posen
	var hin := func() -> void:
		main.day_time = 0.45
		main._pose(main.CENTER + Vector3(6, 0.5, 6), main.CENTER + Vector3(0, 1.0, 0), 0.0)
	# Runde 210: ohne gefundene Axt sieht man das Werkzeug jeder Stufe (vorher lag Opas Axt darüber), danach Opas Axt mit der Zier der Stufe
	var zeig := func(tier: int, opa: int):
		main.beute.daten(main._pname(1))["eq"] = -1
		main.prog.erase("axt_eq")
		if opa >= 0:
			main.prog["beute"][main._pname(1)] = {"a": [{"id": 1, "m": 20 + opa, "s": 2, "z": 1, "st": 0, "t": {}}], "eq": 1, "n": 2}
		main.tool_level = tier * 5
		hin.call()
		var lp = main.local_player
		lp.set_process(true)
		await main.get_tree().create_timer(0.8).timeout
		lp.set_process(false)
		lp.hub = 0.0 if main.saege_hand(main._pname(1)) else -0.8
		for i in 20:
			lp._viewmodel(0.05, 0.0, true, main.saege_hand(main._pname(1)))
		await main.get_tree().create_timer(0.2).timeout
	for t in main.TOOL_TIERS.size():
		sp.append(["ego_stufe%02d" % t, zeig.bind(t, -1)])
	for i in 5:
		sp.append(["ego_opa%d" % i, zeig.bind([1, 3, 5, 8, 13][i], i)])
	sp.append(["ego_schlag", func():
		var lp = main.local_player
		lp.set_process(false)
		lp.set_physics_process(false)
		lp.hub = -0.8
		for i in 20:
			lp._viewmodel(0.05, 0.0, true, false)])
	sp.append(["ego_ausholen", func():
		var lp = main.local_player
		lp.hub = 1.0
		for i in 20:
			lp._viewmodel(0.05, 0.0, true, false)])
	sp.append(["ego_waffe", func():
		var lp = main.local_player
		lp.hub = 0.0
		lp.set_process(true)
		lp.set_physics_process(true)
		main.weapon_level = 1
		main.hotbar.waehlen(1)
		await main.get_tree().create_timer(1.5).timeout])
	sp.append(["ego_waffe2", func():
		main.weapon_level = 4
		await main.get_tree().create_timer(1.0).timeout])
	sp.append(["ego_frucht", func():
		main._give(1, "banane", 3)
		main.hotbar.waehlen(2)
		await main.get_tree().create_timer(1.5).timeout])
	sp.append(["ego_topf", func():
		main.affen.hand = "topf"
		main.affen.ego_art = "topf"
		main.affen.ego_halt = 0.08
		await main.get_tree().create_timer(1.0).timeout])
	sp.append(["ego_spritze", func():
		main.affen.hand = "spritze"
		main.affen.ego_art = "spritze"
		main.affen.ego_halt = 0.15
		await main.get_tree().create_timer(1.0).timeout])


static func _b198(main: Node, bild: Callable) -> void:
	main.unlocked_zone = 25
	main.prog["inseln"] = true
	var sp: Array = main.shot_posen
	var LP = main.LP
	for z in [2, 3, 5, 6, 21]:
		var x: Transform3D = main.draussen.wald.tor.ort(z, 0)
		bild.call("tor%d" % z, x * Vector3(1.0, 2.4, 12.0), x * Vector3(0, 4.6, 0))
	# Mini-Karte: eigene Figur, echte Kamera, Anzeige an
	var steh := func(nm: String, p: Vector3, zu: Vector3, ich := false):
		sp.append([nm, func():
			main.day_time = 0.45
			main.ui_root.visible = true
			main.cfg.minikarte = true
			main.cfg.minikarte_gr = 1.5
			main.build_all_near(p)
			main._pose(p, zu, -0.08)  # stellt auf eigene Augen um
			if main.local_player.first_person != ich:
				main.local_player.toggle_view()
			main.local_player.cam.current = true
			await main.get_tree().create_timer(2.5).timeout])
	for k in 3:
		steh.call("karte_mine%d" % k, main.cave_center(k) + Vector3(3, 0.5, 9), main.cave_center(k), true)
	steh.call("karte_grotte", main.minen2.grotte(0) + Vector3(0, 0.5, 7.0), main.minen2.grotte(0), true)
	steh.call("karte_dorf", main.DOCK_END + Vector3(0, 0.6, -6), main.INSELN[0].pos, true)
	steh.call("karte_berg", main.INSELN[3].pos + Vector3(-40, 0.5, 10), main.INSELN[3].pos, true)
	# Blätter vor der Kamera (dritte Person am Waldrand)
	for i in 5:
		var p: Vector3 = main._polar([1, 2, 3, 5, 6][i], 1.0 + i * 0.7, 0.5)
		for t in 40:  # dicht neben einen Baum, die Kamera hängt in der Krone
			p += Vector3(0.7, 0, 0.45)
			if main._tree_near(p, 3.2):
				break
		steh.call("blatt%d" % i, p + Vector3(0, 0.5, 0), p + Vector3(8, 0, 3))
	for k in main.minen2.grotten.N:
		var g: Vector3 = main.minen2.grotte(k)
		var fest := func(an: bool): main.minen2.grotten.raum[k].fest = Time.get_ticks_msec() + 60000 if an else 0
		bild.call("grotte%d" % k, g + Vector3(-0.8, 2.2, 8.0), g + Vector3(0, 1.6, -4), fest.bind(false))
		bild.call("grotte%d_seite" % k, g + Vector3(-6.4, 1.8, 2.0), g + Vector3(4, 1.2, -3), fest.bind(false))
		bild.call("grotte%d_boden" % k, g + Vector3(-7.4, 1.9, 5.6), g + Vector3(-8.0, 0, -1.5), fest.bind(false))
		bild.call("grotte%d_fest" % k, g + Vector3(0.8, 2.2, 8.0), g + Vector3(0, 2.2, -5), fest.bind(true))
	var b: Vector3 = main.INSELN[3].pos
	var zu: Vector3 = main._flat(main.INSELN[0].pos - b).normalized()
	bild.call("berg_fern", b + zu * 54.0 + Vector3(0, 9, 0), b + Vector3(0, 8, 0))
	bild.call("berg_seite", b + zu.rotated(Vector3.UP, 1.9) * 50.0 + Vector3(0, 7, 0), b + Vector3(0, 8, 0))
	bild.call("berg_fuss", b + zu * 36.0 + Vector3(0, 1.8, 0), b + Vector3(0, 7, 0))
	bild.call("berg_oben", main.seil_top() + Vector3(-5, 3.0, 7), main.seil_top() + Vector3(0, 1.5, 0))
	var sb: Node = main.schneeberg
	bild.call("berg_start", sb.pfad(sb.T + 0.02, 6.0) + Vector3(0, 3.0, 0), sb.pfad(sb.T - 0.03) + Vector3(0, 0.8, 0))
	bild.call("berg_pfad", sb.pfad(0.12) + Vector3(0, 2.0, 0), sb.pfad(0.3) + Vector3(0, 1.2, 0))
	bild.call("berg_pfad2", sb.pfad(0.62) + Vector3(0, 2.0, 0), sb.pfad(0.78) + Vector3(0, 1.2, 0))
	bild.call("berg_mammut", sb.pfad(sb.U_MAMMUT, 5.5) + Vector3(0, 2.4, 0), sb.eis_pos() + Vector3(0, 1.8, 0))
	bild.call("berg_mammut_wach", sb.pfad(sb.U_MAMMUT - 0.03, 3.0) + Vector3(0, 2.0, 0), sb.eis_pos() + Vector3(0, 1.6, 0), func(): sb.wach_bis = Time.get_ticks_msec() + 60000)
	bild.call("berg_glocke", sb.pfad(1.55) + Vector3(0, 2.2, 0), sb.glocke_pos() + Vector3(0, 1.4, 0))
	var camp := func(nm: String, ort: String, p: Vector3, z2: Vector3, vor := Callable()):
		var t := Transform3D(Basis(Vector3.UP, LP.dreh(ort)), LP.ort(ort))
		bild.call(nm, t * p, t * z2, vor)
	var anfang := func(): main.unlocked_zone = 1
	var preis: Node3D = main.price_title.get_parent()
	bild.call("preis", preis.global_transform * Vector3(1.0, 2.6, -8.5), preis.global_transform * Vector3(0, 3.0, 0), func():
		main.unlocked_zone = 1
		main._update_price_board())
	camp.call("kurs", "HolzKurs", Vector3(0.6, 1.9, -6.5), Vector3(0, 2.4, 0), anfang)
	camp.call("gesicht", "BilderWand", Vector3(0.2, 1.8, -4.2), Vector3(0, 2.0, 0), main.funktionen.mitspieler.probe)
	camp.call("fotowand", "FotoWand", Vector3(0.4, 1.9, -5.0), Vector3(0, 1.9, 0))
	camp.call("aufgaben", "Aufgaben", Vector3(0.4, 1.8, -4.6), Vector3(0, 1.7, 0), main._ensure_auftraege)
	camp.call("ritz", "RitzTafel", Vector3(0.3, 1.8, -4.4), Vector3(0, 1.7, 0))
	camp.call("nacht", "Schaukasten", Vector3(0.2, 1.8, -3.0), Vector3(0, 1.3, 0))
	camp.call("karawane", "Karawane", Vector3(2.5, 3.0, -11.0), Vector3(0, 1.0, 0))
	camp.call("karawane_nah", "Karawane", Vector3(0.0, 1.8, -6.5), Vector3(0, 1.2, 0))
	var wohnen := func():
		main.unlocked_zone = 12
		var alle := {}
		for n in [str(main.local_player.player_name), "Lina", "Ole", "Mia"]:
			alle[n] = {"st": 2 if n in ["Lina", "Mia"] else 3, "holz": 40.0, "m": {"bett": 1, "ofen": 1, "teppich": 1, "tisch": 1}}
		main.prog["haus"] = alle
	for i in 4:
		camp.call("innen%d" % i, "Grundstueck%d" % i, Vector3(-2.9, 1.8, -1.15), Vector3(-3.0, 2.0, 2.5), wohnen)
		camp.call("innen%db" % i, "Grundstueck%d" % i, Vector3(-4.3, 1.9, 2.0), Vector3(-1.4, 1.7, -0.9), wohnen)
