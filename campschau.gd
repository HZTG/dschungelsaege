extends RefCounted
## Kontrollbilder Camp (--campschau=TEIL): jedes Gebäude schräg von vorn, Straßen, Platz, Abend und Nacht.
## "laut": zehn Spielminuten Spaziergang im Camp, druckt jede Sprechblase und jede Meldung (Zeile LAUT).
## Teile: ein Viertel aus lagerplan.gd (handwerk, helfer, handel, wohnen, spass, abenteuer), "wege", "nacht", "figuren", "spass2" (Spaß-Viertel innen, hinten und aus der Nähe).
## Mit --campzahl: Meshes, Materialien, Lichter und Zeichen-Aufrufe zählen.

const LP := preload("res://lagerplan.gd")


static func posen(main: Node, teil: String) -> void:
	var sp: Array = main.shot_posen
	main.funktionen.orte_alle = true
	if "--ausbauvoll" in OS.get_cmdline_user_args():
		main.get_tree().create_timer(8.0).timeout.connect(main.ausbau.voll)
	var c: Vector3 = main._flat(main.CENTER)
	var flug := Camera3D.new()
	flug.fov = 60.0
	flug.far = 400.0
	main.add_child(flug)
	var luft := func(p: Vector3, z: Vector3) -> void:
		main.local_player.position = Vector3(z.x, 0.5, z.z) if p.y > 15.0 else c + Vector3(0, 0.5, 4)
		flug.look_at_from_position(p, z)
		flug.current = true
	if teil == "wege" or teil == "nacht":
		var zeiten: Array = [["", 0.5], ["abend_", 0.765]] if teil == "wege" else [["nacht_", 0.95]]
		for z in zeiten:
			var pose := func(nm: String, p: Vector3, zu: Vector3):
				sp.append([str(z[0]) + nm, func():
					main.day_time = float(z[1])
					luft.call(p, zu)])
			pose.call("oben", c + Vector3(0, 118, 74), c + Vector3(0, 0, 8))
			pose.call("platz", c + Vector3(-12, 15, 36), c)
			for w in [0, 90, 180, -90]:
				var d := Vector3(cos(deg_to_rad(w)), 0, sin(deg_to_rad(w)))
				pose.call("str%d" % w, c + d * 24.0 + Vector3(0, 1.7, 0), c + d * 56.0 + Vector3(0, 1.8, 0))
			for w in range(22, 360, 45):
				pose.call("ring%d" % w, LP.bei(w, LP.RING_R) + Vector3(0, 1.7, 0), LP.bei(w + 24.0, LP.RING_R) + Vector3(0, 1.8, 0))
		return
	if teil == "dorf":
		main.cfg.tut = main.tutor.AUS
		flug.environment = main.get_viewport().world_3d.environment.duplicate()   # von oben ohne Dunst
		flug.environment.fog_enabled = false
		flug.environment.volumetric_fog_enabled = false
		_dorf(main, luft)
		return
	if teil.begins_with("gang"):   # Update 225: auf Augenhöhe durchs Dorf: gang1 Tore und Platz, gang2 und gang3 jeder Ort von vorn, gang4 drinnen
		_gang(main, teil)
		return
	if teil == "laut":
		sp.append(["laut", func(): await _laut(main)])
		return
	if teil == "wild":  # Update 149: Sternwarte bei Nacht und im Fenster, Tempel, alle Bau-Stufen vom Aussichtsturm
		preload("res://wildschau.gd").posen(main, luft)
		return
	if teil == "lebt":  # Update 212: Figuren und Tiere mitten im Schritt
		_lebt(main, flug)
		return
	if teil == "camp2":  # Update 159: Museum-Funde, Bilder-Wand, Hütten, Turm-Ausblick, Haus
		_camp2(main, luft, flug)
		return
	if teil == "schilder":  # Update 196: Schilder und Aussehen, jedes aus der Nähe
		_schilder(main, luft, flug)
		return
	if teil == "acht":  # Update 200: acht Orte ohne gute Nahaufnahme, jeder aus Spielerhöhe, schräg von oben und von der Seite
		_acht(main, flug)
		return
	if teil == "treffer":  # Update 200: was --u109check --u122check mit allen Zonen offen meldet
		main.unlocked_zone = main.MAX_ZONE
		var bild := func(nm: String, wer: Callable, von: Vector3, hoch: float):
			sp.append(["treffer_" + nm, func():
				main.day_time = 0.5
				main.open_overlay("")
				main.ui_root.visible = false
				main.carry[main._my_id()] = 6  # sonst zeigen sich die Kreise nicht
				var p: Vector3 = wer.call()
				main.local_player.position = p + Vector3(von.x, 0.5, von.z)
				await main.get_tree().create_timer(3.0).timeout
				p = wer.call()
				flug.look_at_from_position(p + von, p + Vector3(0, hoch, 0))
				flug.current = true])
		var gitarre := func(): return (main.find_child("GitarrenStand", true, false) as Node3D).global_position
		var bogen := func(): return (main.find_child("KonzertBogen", true, false) as Node3D).global_position
		bild.call("gitarre", gitarre, Vector3(1.0, 4.2, -2.0), 0.0)
		bild.call("bogen", bogen, Vector3(-9.0, 2.6, 0.5), 1.8)
		bild.call("bogen_oben", bogen, Vector3(-5.0, 6.0, -4.0), 1.0)
		bild.call("gerda", func(): return (main.find_child("Gerda", true, false) as Node3D).global_position, Vector3(2.5, 2.6, -3.5), 0.4)
		bild.call("auktion", func(): return LP.ort("auktion") + Vector3(0, 0, -4.5), Vector3(0.0, 3.0, -4.2), 0.3)
		bild.call("auktion_oben", func(): return LP.ort("auktion") + Vector3(0, 0, -4.5), Vector3(-1.0, 8.0, -7.0), 0.0)
		return
	if teil == "tafeln":  # die vier Tafel-Gruppen am Lagerfeuer: von oben und jede aus der Sicht vom Feuer
		main.unlocked_zone = 10
		for v in [["oben", Vector3(0, 27, 0.1), Vector3.ZERO], ["schraeg", Vector3(0, 9, 21), Vector3(0, 0, -2)], ["schraeg2", Vector3(0, 9, -21), Vector3(0, 0, 2)],
				["sw", Vector3(-1.5, 1.7, 2.5), Vector3(-8.5, 1.4, 8.5)], ["nw", Vector3(-1.5, 1.7, -2.5), Vector3(-8.5, 1.4, -8.5)], ["no", Vector3(3.2, 4.6, -4.2), Vector3(8.8, 1.2, -9.2)], ["so", Vector3(3.2, 4.6, 4.2), Vector3(8.8, 1.2, 9.2)]]:
			sp.append(["tafeln_" + str(v[0]), func():
				main.day_time = 0.5
				main.funktionen.wetterwette.daten()["heute"] = "sonne"
				luft.call(c + (v[1] as Vector3), c + (v[2] as Vector3))
				main.local_player.position = c + Vector3(3.4, 0.5, 1.2)])
		return
	if teil == "figuren":
		for k in [5]:
			sp.append(["helfer%d" % k, func():
				main.day_time = 0.5
				var n: Node3D = main._make_helper(k)
				main.add_child(n)
				n.position = c + Vector3(0, 0.1, 9)
				n.rotation.y = 2.5
				luft.call(n.position + Vector3(0, 1.4, 3.2), n.position + Vector3(0, 0.7, 0))])
		sp.append(["musikant13", func():
			var mu: Node = main.funktionen.musikanten
			var o: Dictionary = mu.orte().duplicate()
			o["13"] = mu.suche(13, [])
			main.prog["musiker"] = o
			main.day_time = 0.5
			var p: Vector3 = mu.pos(13)
			main._pose(p + Vector3(6, 1, 0), p, 0.0)
			await main.get_tree().create_timer(8.0).timeout
			var n: Node3D = mu.da[13].n
			flug.look_at_from_position(n.global_transform * Vector3(2.0, 2.2, -5.0), n.position + Vector3(0, 0.9, 0))
			flug.current = true])
		return
	if teil == "spass2":
		for v in [["halle_innen", "Halle", Vector3(0, 2.2, -5.4), Vector3(0, 1.8, 6)], ["halle_ecke", "Halle", Vector3(-2, 2.4, 3.5), Vector3(5, 1.6, -0.5)], ["halle_hinten", "Halle", Vector3(9, 5, 19), Vector3(0, 3, 0)],
			["taverne_garten", "Taverne", Vector3(0.6, 2.2, -7.6), Vector3(-1.2, 1.4, -1)], ["taverne_krug", "Taverne", Vector3(6, 3, -10), Vector3(1, 3.5, 0)],
			["museum_innen", "Museum", Vector3(0, 2.4, -4.2), Vector3(0, 1.6, 4)], ["museum_vitrine", "Museum", Vector3(0.8, 2.2, 1.0), Vector3(-4.6, 1.0, 0)],
			["halle_wuerfel", "Halle", Vector3(-1.0, 2.0, -4.6), Vector3(-4.4, 1.9, -0.8)], ["ruhm_nah", "Ruhmeshalle", Vector3(-1.5, 2.6, -6), Vector3(0, 2.4, 1)], ["park_nah", "SkulpturenPark", Vector3(0, 5.5, -6.5), Vector3(0, 0.8, 1)],
			["duell_nah", "DuellPlatz", Vector3(2.5, 2.6, -5.5), Vector3(0, 1.6, 1)], ["brunnen_nah", "Wunschbrunnen", Vector3(-2, 2.4, -4), Vector3(0, 1.9, 0)],
			["wette_nah", "WetterWette", Vector3(0, 2, -5), Vector3(0, 2, 0)], ["teich_nah", "teich", Vector3(-3.5, 3.2, 8.5), Vector3(0, 0.8, 0)]]:
			sp.append([v[0], func():
				main.day_time = 0.5
				var b := Basis(Vector3.UP, LP.dreh(v[1]))
				luft.call(LP.ort(v[1]) + b * (v[2] as Vector3), LP.ort(v[1]) + b * (v[3] as Vector3))])
		var h: Node3D = main.halle  # Update 149: alle drei Spiele aus der Sicht dessen, der davorsteht
		var vor := func(o: Vector3, hin: Vector3):
			main.day_time = 0.5
			luft.call(h.wpos(o), h.wpos(hin))
		var am := Vector3(h.SLOT_X[1], 0, h.SLOT_Z)
		sp.append(["bandit_vorn", func():
			vor.call(am + Vector3(0, 1.75, -1.7), am + Vector3(0, 1.4, 0))])
		sp.append(["bandit_dreht", func():
			h.slot_spin(1, [96, 97, 98, 1] if h.harm else [2, 2, 2], 1, 3000.0, "DING! Volltreffer!" if h.harm else "3x Melone! x12", true)
			h.spins[1].t = 0.18
			vor.call(am + Vector3(0.3, 1.7, -1.5), am + Vector3(-0.1, 1.35, 0))])
		sp.append(["bandit_gewinn", func():
			vor.call(am + Vector3(0, 1.75, -1.6), am + Vector3(0, 1.3, 0))])
		sp.append(["halle_gewinne", func():
			vor.call(Vector3(0.75, 1.8, 2.6), Vector3(0.75, 2.0, 5.6))])
		sp.append(["huetchen_ruhe", func():
			vor.call(h.HUT_POS + Vector3(0, 1.75, -1.9), h.HUT_POS + Vector3(0, 1.25, 0.1))])
		sp.append(["huetchen_mischt", func():
			h.hut_shuffle(1, h.hut_mischplan(0))
			h.hut_t = 0.4
			vor.call(h.HUT_POS + Vector3(0, 1.75, -1.9), h.HUT_POS + Vector3(0, 1.25, 0.1))])
		sp.append(["huetchen_zeigt", func():
			h.hut_reveal(1, 0, 2, 0.0)
			h.hut_t = 1.2
			vor.call(h.HUT_POS + Vector3(0, 1.75, -1.9), h.HUT_POS + Vector3(0, 1.25, 0.1))])
		sp.append(["karte_ruhe", func():
			vor.call(h.HL_POS + Vector3(0, 1.75, -1.9), h.HL_POS + Vector3(0, 1.3, 0.1))])
		sp.append(["karte_spiel", func():
			h.hl_state(1, {"active": true, "card": 12, "bet": 250.0, "mult": 2.6, "streak": 2, "msg": "Richtig!\n2 in Folge" if h.harm else "Richtig! 2 in Folge\nGewinn  650"})
			vor.call(h.HL_POS + Vector3(0, 1.75, -1.9), h.HL_POS + Vector3(0, 1.3, 0.1))])
		sp.append(["konzert", func():
			main.day_time = 0.5
			luft.call(main.FIRE_POS + Vector3(-4.5, 3.4, -2.5), main.FIRE_POS + Vector3(8, 1.8, 0))])
		return
	for k in LP.PLAN:
		var e: Array = LP.PLAN[k]
		if e[6] != teil or (str(k)[-1] in ["1", "2", "3"]):
			continue
		sp.append(["h_" + str(k).to_lower(), func():
			main.day_time = 0.5
			var b := Basis(Vector3.UP, LP.dreh(k))
			var weit := maxf(6.5, maxf(float(e[3]), float(e[4])) * 0.95 + 3.5)
			luft.call(LP.ort(k) + b * Vector3(-weit * 0.5, 2.6 + weit * 0.16, -weit * 0.95 - float(e[4]) * 0.2), LP.ort(k) + Vector3(0, 1.5, 0))])
	if teil == "wohnen":
		_wohnen(main, luft)


## Update 149: vier Häuser in allen Baustufen, Baumhaus rundum und bei Nacht, Kapi-Stall voll ausgebaut
static func _wohnen(main: Node, luft: Callable) -> void:
	var sp: Array = main.shot_posen
	var bild := func(nm: String, ort: String, p: Vector3, zu: Vector3, zeit := 0.5):
		sp.append([nm, func():
			main.day_time = zeit
			var t := Transform3D(Basis(Vector3.UP, LP.dreh(ort)), LP.ort(ort))
			luft.call(t * p, t * zu)])
	bild.call("w_baumhaus", "Gaertnerei", Vector3(6.5, 4.5, -14.0), Vector3(3.2, 6.8, 0))
	bild.call("w_baumhaus_deck", "Gaertnerei", Vector3(0.0, 9.6, -7.0), Vector3(3.6, 7.6, 0.6))
	bild.call("w_baumhaus_unten", "Gaertnerei", Vector3(1.0, 1.7, -8.0), Vector3(4.0, 4.0, 0))
	bild.call("w_baumhaus_nacht", "Gaertnerei", Vector3(-1.5, 5.5, -13.0), Vector3(1.6, 5.8, 0), 0.95)
	bild.call("w_gewaechshaus", "Gaertnerei", Vector3(-6.0, 3.0, -10.5), Vector3(-3.0, 1.8, 0))
	for st in 4:
		sp.append(["w_stufe%d" % st, func():
			var alle := {}
			for n in [str(main.local_player.player_name), "Lina", "Ole", "Mia"]:
				alle[n] = {"st": st, "holz": 40.0, "m": {"bett": 1, "ofen": 1, "axtwand": 1, "trophaeen": 1} if st == 3 else {}}
			main.prog["haus"] = alle
			main.prog["forst"] = {str(main.local_player.player_name): {"z": true, "b": [[0, 0.0, 0.0], [1, 0.0, 0.0], [2, 0.0, 0.0], [3, 0.0, 0.0], [4, 0.0, 0.0], [5, 0.0, 0.0]]}}
			main.prog["kapistall"] = {"stufe": st + 1}
			main.prog["kapi"] = 3
			main.day_time = 0.5
			luft.call(LP.ort("Grundstueck0") + Vector3(5, 13, -2), LP.ort("Grundstueck0") + Vector3(3, 0, -12))])
		for i in ([] if st == 0 else range(4)):
			bild.call("w_haus%d_%d" % [i, st], "Grundstueck%d" % i, Vector3(-6.5 if i % 2 else 1.5, 3.4, -9.0), Vector3(-2.6, 1.7, 0))
	bild.call("w_forst", "Grundstueck0", Vector3(4.5, 4.0, -11.0), Vector3(2.6, 1.6, 0))
	for i in 4:
		bild.call("w_innen%d" % i, "Grundstueck%d" % i, Vector3(-2.6, 1.7, -1.3), Vector3(-3.2, 1.2, 2.5))
	bild.call("w_garten_innen", "Gaertnerei", Vector3(-3.0, 1.7, -3.0), Vector3(-3.0, 1.0, 1.0))
	bild.call("w_kapistall", "KapiStall", Vector3(-3.5, 3.4, -9.5), Vector3(0, 1.4, 0))


## Update 159: Funde im Museum, Bilder-Wand, Freunde-Hütten, Haus-Möbel, Ausblick vom Turm
static func _camp2(main: Node, luft: Callable, flug: Camera3D) -> void:
	var sp: Array = main.shot_posen
	var bild := func(nm: String, ort: String, p: Vector3, zu: Vector3, vorher := Callable()):
		sp.append([nm, func():
			main.day_time = 0.5
			if vorher.is_valid():
				vorher.call()
				await main.get_tree().create_timer(2.0).timeout
			var t := Transform3D(Basis(Vector3.UP, LP.dreh(ort)), LP.ort(ort))
			luft.call(t * p, t * zu)])
	var funde := func(alle: bool):
		var ids: Array = main.funktionen.museum.FUNDE.keys()
		main.prog["museum"] = {"stuecke": ["fossil", "ente"], "funde": ids if alle else ["saege", "feder", "laterne", "gebiss", "helm"]}
	bild.call("c2_museum_halb", "Museum", Vector3(0.6, 2.3, -5.2), Vector3(0, 0.8, 0.5), funde.bind(false))
	bild.call("c2_museum_voll", "Museum", Vector3(-3.6, 2.6, -3.9), Vector3(0.4, 0.7, 0), funde.bind(true))
	bild.call("c2_museum_schild", "Museum", Vector3(0.3, 1.7, -4.9), Vector3(0.1, 0.9, -2.0))
	bild.call("c2_wand", "BilderWand", Vector3(0.2, 1.8, -3.3), Vector3(0, 2.0, 0), main.funktionen.mitspieler.probe)
	bild.call("c2_huetten", "FreundeHuetten", Vector3(-3.0, 3.4, -11.0), Vector3(0, 1.4, 0))
	bild.call("c2_huette_nah", "FreundeHuetten", Vector3(4.5, 1.8, -5.5), Vector3(5.4, 1.5, 0))
	bild.call("c2_haus_a", "Grundstueck0", Vector3(-2.7, 1.9, -0.9), Vector3(-1.6, 1.1, 1.6), func():
		main.unlocked_zone = 21
		main.prog["haus"] = {str(main.local_player.player_name): {"st": 3, "holz": 50.0, "m": {"bett": 1, "ofen": 1, "axtwand": 1, "trophaeen": 1, "andenken": 1, "zaehl": 1, "tisch": 1, "teppich": 1}}})
	bild.call("c2_haus_b", "Grundstueck0", Vector3(-1.4, 1.9, 1.9), Vector3(-4.6, 1.1, -0.4))
	bild.call("c2_haus_c", "Grundstueck0", Vector3(-4.4, 1.9, 1.5), Vector3(-1.2, 1.0, -0.2))
	for st in [3, 8]:
		for w in 3:
			sp.append(["c2_turm%d_%d" % [st, w], func():
				var bw: Node = main.bauwerk
				main.unlocked_zone = 12
				main.local_player.scale = Vector3.ONE * 0.01  # nicht im eigenen Kopf stehen
				main.prog["bauwerk"] = {"stufe": st, "holz": 40, "brett": 20, "kohle": 2, "saege": 0, "bau": 0.0, "wer": {}}
				await main.get_tree().create_timer(1.0).timeout
				main.local_player.position = bw.node.global_transform * Vector3(0, bw.deck() + 0.3, 0)
				await main.get_tree().create_timer(5.0).timeout
				var o: Vector3 = bw.node.global_position + Vector3(0, bw.deck() + 1.8, 0)
				var d := Vector3(sin(w * TAU / 3.0), 0.08, cos(w * TAU / 3.0))
				flug.fov = 75.0
				flug.look_at_from_position(o, o + d)
				flug.current = true])


## Update 196: jedes Schild aus der Nähe. Namen mit z_ brauchen die Anzeige (ohne --nohud laufen lassen)
static func _schilder(main: Node, luft: Callable, flug: Camera3D) -> void:
	var sp: Array = main.shot_posen
	main.unlocked_zone = maxi(main.unlocked_zone, 12)
	main.local_player.scale = Vector3.ONE * (1.0 if "--posen=z_" in OS.get_cmdline_user_args() else 0.01)  # nicht im eigenen Kopf stehen
	var bild := func(nm: String, ort: String, p: Vector3, zu: Vector3, zeit := 0.5, wetter := "sonne"):
		sp.append([nm, func():
			main.day_time = zeit
			main.prog["wetter"] = {"tag": main.draussen.klima.tage(), "heute": wetter}
			var t := Transform3D(Basis(Vector3.UP, LP.dreh(ort)), LP.ort(ort))
			main.local_player.position = t * Vector3(p.x, 0.5, p.z) + (t.basis.x * 1.5)
			await main.get_tree().create_timer(2.5).timeout  # schrift.gd passt Schilder erst in der Nähe ein
			flug.look_at_from_position(t * p, t * zu)
			flug.current = true])
	bild.call("a_wetter", "WetterWette", Vector3(0, 1.9, -4.2), Vector3(0, 1.8, 0))
	bild.call("a_team", "TeamBrett", Vector3(0, 2.0, -3.4), Vector3(0, 1.8, 0))
	bild.call("a_tierhaus", "Tierhaus", Vector3(-1.5, 2.0, -7.0), Vector3(0, 1.8, 0))
	bild.call("a_hofkreis", "Holzhof", Vector3(0, 3.2, -9.5), Vector3(0, 0, -5.0))
	bild.call("a_hoftafel", "Holzhof", Vector3(-2.7, 1.8, -5.0), Vector3(-2.7, 1.7, -1.4))
	bild.call("a_muehle", "muehle", Vector3(0, 3.2, -10.5), Vector3(0, 0, -5.5))
	bild.call("a_ameisen", "OpasGarten", Vector3(1.0, 1.7, -5.0), Vector3(3.6, 0, -4.0))
	bild.call("a_garten", "OpasGarten", Vector3(-1.4, 1.5, -5.2), Vector3(-1.4, 0.7, 0))
	bild.call("a_gartenweit", "OpasGarten", Vector3(0, 2.6, -8.0), Vector3(0, 0.6, 0))
	var ameisen: Vector3 = (main.tiere.ANT_A + main.tiere.ANT_B) * 0.5
	for v in [["a_ameisen1", Vector3(1.4, 1.7, 2.4)], ["a_ameisen2", Vector3(0.6, 0.9, 1.1)]]:
		sp.append([v[0], func():
			main.local_player.position = ameisen + Vector3(3.0, 0.5, 3.0)
			flug.look_at_from_position(ameisen + v[1], ameisen)
			flug.current = true])
	bild.call("a_laterne", "RitzTafel", Vector3(-1.0, 1.7, -4.6), Vector3(0, 1.6, 0))
	bild.call("a_kette2", "Aufgaben", Vector3(0.6, 1.7, -5.0), Vector3(0, 1.6, 0))
	bild.call("a_kette3", "TeamBrett", Vector3(0.6, 1.7, -5.0), Vector3(0, 1.6, 0))
	bild.call("b_pokale", "Rangtafel", Vector3(2.75, 1.7, -3.2), Vector3(2.75, 1.5, 0))
	bild.call("b_zunft", "ZunftTafel", Vector3(0, 1.8, -3.0), Vector3(0, 1.5, 0))
	bild.call("b_zunftweit", "ZunftTafel", Vector3(1.2, 1.7, -5.0), Vector3(0, 1.5, 0))
	sp.append(["b_kunden", func():
		main.day_time = 0.5
		main.prog["orders"] = [{"k": 0, "i": "holz", "n": 5, "got": 0}, {"k": 1, "i": "holz", "n": 5, "got": 0}, {"k": 2, "i": "holz", "n": 5, "got": 0}]
		main.local_player.position = LP.ort("schreinerei") + Vector3(-4, 0.5, -8)
		await main.get_tree().create_timer(1.0).timeout
		for f in main.kunden.figs.values():
			f.n.position = f.ziel
			f.weg = []
		await main.get_tree().create_timer(1.5).timeout
		flug.look_at_from_position(LP.ort("schreinerei") + Vector3(0.6, 1.8, -9.5), LP.ort("schreinerei") + Vector3(0.6, 1.3, 0))
		flug.current = true])
	bild.call("b_museum", "Museum", Vector3(1.8, 2.2, 0.2), Vector3(-4.6, 1.8, -0.4))
	bild.call("b_museummitte", "Museum", Vector3(0, 1.8, -4.6), Vector3(0, 1.8, 3))
	bild.call("b_erzbank", "ErzBank", Vector3(0.8, 1.9, -3.6), Vector3(0, 0.8, 0))
	bild.call("b_erzbanknah", "ErzBank", Vector3(0.4, 1.4, -2.4), Vector3(0, 0.4, -0.8))
	bild.call("b_laster", "Laster", Vector3(-3.5, 2.6, -12.0), Vector3(2.0, 1.2, -4.0))
	bild.call("b_karawane", "Karawane", Vector3(4.0, 2.2, -13.0), Vector3(1.0, 1.0, 0))
	bild.call("b_gesichter", "BilderWand", Vector3(0.2, 1.8, -3.6), Vector3(0, 1.9, 0))
	sp.insert(sp.size() - 1, ["b_gesichter0", func(): main.funktionen.mitspieler.probe()])
	sp.append(["c_huette0", func(): main.funktionen.mitspieler.probe()])
	bild.call("c_huette", "FreundeHuetten", Vector3(4.5, 1.8, -5.5), Vector3(5.4, 1.9, 0))
	bild.call("c_huette2", "FreundeHuetten", Vector3(2.6, 4.2, -5.0), Vector3(5.6, 2.6, 0))
	bild.call("c_turm0", "AussichtsTurm", Vector3(0, 2, -9), Vector3(0, 2, 0))
	for w in 6:
		sp.append(["c_turm%d" % (w + 1), func():
			var bw: Node = main.bauwerk
			main.prog["bauwerk"] = {"stufe": 8, "holz": 40, "brett": 20, "kohle": 2, "saege": 0, "bau": 0.0, "wer": {}}
			await main.get_tree().create_timer(1.0).timeout
			main.local_player.position = bw.node.global_transform * Vector3(0, bw.deck() + 0.3, 0)
			await main.get_tree().create_timer(5.0 if w == 0 else 0.5).timeout
			var o: Vector3 = bw.node.global_position + Vector3(0, bw.deck() + 1.8, 0)
			flug.look_at_from_position(o, o + Vector3(sin(w * TAU / 6.0), 0.08, cos(w * TAU / 6.0)))
			flug.current = true])
	var haus := func():
		main.prog["haus"] = {str(main.local_player.player_name): {"st": 3, "holz": 50.0, "m": {"bett": 1, "ofen": 1, "axtwand": 1, "trophaeen": 1, "andenken": 1, "zaehl": 1, "tisch": 1, "teppich": 1}}}
	sp.append(["c_haus0", func(): haus.call()])
	bild.call("c_haus_a", "Grundstueck0", Vector3(-2.7, 1.9, -0.9), Vector3(-1.6, 1.1, 1.6))
	bild.call("c_haus_b", "Grundstueck0", Vector3(-1.4, 1.9, 1.9), Vector3(-4.6, 1.1, -0.4))
	bild.call("c_haus_c", "Grundstueck0", Vector3(-4.4, 1.9, 1.5), Vector3(-1.2, 1.0, -0.2))
	bild.call("c_haus_vorn", "Grundstueck0", Vector3(-2.2, 1.8, 1.4), Vector3(-3.4, 1.3, -3.0))
	bild.call("c_haus_tuer", "Grundstueck0", Vector3(-2.9, 1.8, 1.6), Vector3(-2.9, 1.0, -3.0))
	bild.call("c_haus_links", "Grundstueck0", Vector3(-1.6, 1.8, 0.2), Vector3(-6.0, 1.6, 0.2))
	bild.call("c_haus_rechts", "Grundstueck0", Vector3(-4.4, 1.8, 0.0), Vector3(0.0, 1.5, -0.2))
	bild.call("c_haus_aussen", "Grundstueck0", Vector3(3.0, 1.8, -4.0), Vector3(-2.6, 1.6, 0))
	bild.call("c_haus_aussen_abend", "Grundstueck0", Vector3(3.0, 1.8, -4.0), Vector3(-2.6, 1.6, 0), 0.95)
	var str_a := LP.MITTE + Vector3(-13.0, 1.7, 0)
	for v in [["d_tag", 0.5, "sonne"], ["d_nebel", 0.5, "nebel"], ["d_nacht", 0.95, "sonne"]]:
		sp.append([v[0], func():
			main.day_time = v[1]
			main.prog["leuchtturm"] = {"naechte": 5}
			main.prog["wetter"] = {"tag": main.draussen.klima.tage(), "heute": v[2]}
			main.local_player.position = str_a + Vector3(2, -1.2, 0)
			await main.get_tree().create_timer(4.0).timeout
			flug.look_at_from_position(str_a, str_a + Vector3(-32, 0.1, 0))
			flug.current = true])
	for v in [["d_strahl1", Vector3(-9, 1.7, -30), Vector3(0, 11, 0)], ["d_strahl2", Vector3(16, 1.7, -14), Vector3(0, 13, 0)], ["d_strahl3", Vector3(-14, 6, -20), Vector3(0, 13, 0)]]:
		sp.append([v[0], func():
			main.local_player.position = LP.ort("Leuchtturm") + Vector3(v[1].x, 0.5, v[1].z)
			flug.look_at_from_position(LP.ort("Leuchtturm") + (v[1] as Vector3), LP.ort("Leuchtturm") + (v[2] as Vector3))
			flug.current = true])
	var h: Node3D = main.halle
	var am := func(o: Vector3, hin: Vector3) -> void:
		main.day_time = 0.5
		main.local_player.position = h.wpos(Vector3(o.x, 0.3, o.z))
		flug.look_at_from_position(h.wpos(o), h.wpos(hin))
		flug.current = true
	sp.append(["d_gewinne", func(): am.call(Vector3(0.75, 1.8, 3.2), Vector3(0.75, 2.0, 5.6))])
	sp.append(["d_jackpot", func(): am.call(Vector3(0, 1.9, -5.0), Vector3(0, 2.6, 4))])
	sp.append(["d_karte1", func(): am.call(h.HL_POS + Vector3(0, 1.75, -2.2), h.HL_POS + Vector3(0, 1.3, 0.1))])
	sp.append(["d_karte2", func():
		h.hl_state(1, {"active": true, "card": 12, "bet": 250.0, "mult": 2.6, "streak": 2, "msg": "Richtig!\n2 in Folge" if h.harm else "Richtig! 2 in Folge\nGewinn  650"})
		await main.get_tree().create_timer(1.0).timeout
		am.call(h.HL_POS + Vector3(0, 1.75, -2.2), h.HL_POS + Vector3(0, 1.3, 0.1))])
	sp.append(["z_tisch", func():
		main.local_player.scale = Vector3.ONE
		main.local_player.position = h.wpos(h.HL_POS + Vector3(0, 0.6, -1.6))
		await main.get_tree().create_timer(1.0).timeout
		h.hl_state(1, {"active": true, "card": 12, "bet": 250.0, "mult": 2.6, "streak": 2, "msg": "Richtig!\n2 in Folge" if h.harm else "Richtig! 2 in Folge\nGewinn  650"})
		main._pose(h.wpos(h.HL_POS + Vector3(0, 0.3, -1.6)), h.wpos(h.HL_POS), -0.1)
		await main.get_tree().create_timer(2.0).timeout])
	sp.append(["z_bandit", func():
		main.local_player.scale = Vector3.ONE
		main._pose(h.wpos(Vector3(h.SLOT_X[1], 0.3, h.SLOT_Z - 1.6)), h.wpos(Vector3(h.SLOT_X[1], 0, h.SLOT_Z)), 0.0)
		await main.get_tree().create_timer(2.0).timeout])
	sp.append(["z_schild", func():
		var o := LP.ort("Post")
		main._pose(o + Basis(Vector3.UP, LP.dreh("Post")) * Vector3(1.9, 0.3, -2.6), o + Basis(Vector3.UP, LP.dreh("Post")) * Vector3(1.9, 0, 0), 0.0)
		await main.get_tree().create_timer(2.0).timeout])


static func _acht(main: Node, flug: Camera3D) -> void:
	main.unlocked_zone = 12
	main.local_player.scale = Vector3.ONE * 0.01  # nicht im eigenen Kopf stehen
	main.prog["park"] = {"figuren": [{"m": "Baer", "q": 92.0, "von": "Adrian"}, {"m": "Affe", "q": 70.0, "von": "Lumi"}, {"m": "Totem", "q": 85.0, "von": "Adrian"}], "bock": {}}
	main.prog["bauwerk"] = {"stufe": 8, "holz": 40, "brett": 20, "kohle": 2, "saege": 0, "bau": 0.0, "wer": {}}
	main.prog["denkmal"] = [{"s": 1, "st": 2, "n": "Adrian, Lumi", "w": "Lumi", "h": 6.2}]
	main.prog["haus"] = {str(main.local_player.player_name): {"st": 3, "holz": 50.0, "m": {"bett": 1, "ofen": 1}}}
	for k in ["AussichtsTurm", "SkulpturenPark", "NaturEcke", "trophaeen", "Denkmal", "Grundstueck0", "Waechter", "DuellPlatz"]:
		var e: Array = LP.PLAN[k]
		var gr := maxf(e[3], e[4])
		for v in [["auge", Vector3(gr * 0.15, 1.7, -float(e[4]) * 0.5 - 2.0 - gr * 0.35), 1.6], ["oben", Vector3(-gr * 0.55, 3.5 + gr * 0.55, -float(e[4]) * 0.5 - gr * 0.55), 0.8], ["seite", Vector3(gr * 0.5 + 2.5, 2.4, -float(e[4]) * 0.5 - 1.0), 1.2]]:
			main.shot_posen.append(["acht_%s_%s" % [k.to_lower(), v[0]], func():
				main.day_time = 0.5
				main.open_overlay("")
				main.ui_root.visible = false
				var t := Transform3D(Basis(Vector3.UP, LP.dreh(k)), LP.ort(k))
				main.local_player.position = t * Vector3(v[1].x, 0.5, v[1].z)
				await main.get_tree().create_timer(2.5).timeout  # schrift.gd passt Schilder erst in der Nähe ein
				flug.look_at_from_position(t * (v[1] as Vector3), t * Vector3(0, v[2] * (3.0 if k == "AussichtsTurm" else 1.0), 0))
				flug.current = true])
	var vorn: Callable = main.shot_posen.filter(func(x): return x[0] == "acht_trophaeen_auge")[0][1]
	main.shot_posen.append(["acht_trophaeen_voll", func():
		main.trophies = [0, 1, 2, 3, 4]
		main._update_trophies()
		await vorn.call()])


## Runde 215: das Camp aus der Sicht des Spielers und von oben, mit Zeichen-Aufrufen je Bild. --jahr=3 = Winter, --fest=laternen, --zeit=0.82
static func _dorf(main: Node, luft: Callable) -> void:
	var c: Vector3 = main._flat(main.CENTER)
	var zeit := 0.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--zeit="):
			zeit = float(a.substr(7))
		elif a.begins_with("--jahr="):
			main.prog["klima"] = {"tage": int(a.substr(7)) * 3}
	main.funktionen.wetterwette.daten()["heute"] = "sonne"
	var pose := func(nm: String, los: Callable):
		main.shot_posen.append(["dorf_" + nm, func():
			main.day_time = zeit
			if main.tutor.tafel:
				main.tutor.tafel.modulate.a = 0.0   # ohne Blase von der Waldfee
			los.call()
			await main.get_tree().create_timer(2.5).timeout
			main.get_tree().create_timer(1.0).timeout.connect(func(): print("DORF %s aufrufe=%d" % [nm, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]))])
	for v in [["ankunft", Vector3(0, 0, -20), Vector3.ZERO], ["mitte_w", Vector3(6, 0, 3), Vector3(-20, 0, 2)], ["mitte_o", Vector3(-6, 0, 0), Vector3(20, 0, 0)],
			["str_ost", Vector3(24, 0, 0), Vector3(60, 0, 0)], ["str_west", Vector3(-24, 0, 0), Vector3(-60, 0, 0)], ["str_sued", Vector3(0, 0, 24), Vector3(0, 0, 60)], ["str_nord", Vector3(0, 0, -30), Vector3(0, 0, -60)],
			["ring_wohnen", Vector3(-7.5, 0, -53.5), Vector3(-38.2, 0, -38.2)], ["ring_ruhe", Vector3(-50.7, 0, -18.5), Vector3(-53.2, 0, 9.4)], ["ring_spass", Vector3(7.5, 0, -53.5), Vector3(38.2, 0, -38.2)], ["ring_handwerk", Vector3(52.2, 0, 14.0), Vector3(38.2, 0, 38.2)], ["ring_handel", Vector3(-52.2, 0, 14.0), Vector3(-34.7, 0, 41.4)], ["ring_wiese", Vector3(-25.4, 0, 47.7), Vector3(4.7, 0, 53.8)]]:
		pose.call(v[0], func(): main._pose(c + (v[1] as Vector3) + Vector3(0, 0.2, 0), c + (v[2] as Vector3), -0.02))
	for h in LP.HALLEN:   # Runde 224: vom Weg aus und in der ersten und letzten Bucht
		var e: Array = LP.HALLEN[h]
		var b: float = e[3]
		var t: float = -float(e[4]) * 0.5
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[2]))), Vector3(e[0], 0.2, e[1]))
		for v in [["weg", Vector3(b * 0.3, 0, t - 9.0), Vector3(0, 2.5, 0)], ["links", Vector3(b * 0.32, 0, t + 0.6), Vector3(b * 0.4, 1.0, 3)], ["rechts", Vector3(-b * 0.32, 0, t + 0.6), Vector3(-b * 0.4, 1.0, 3)]]:
			pose.call("%s_%s" % [h.to_lower(), v[0]], func(): main._pose(xf * (v[1] as Vector3), xf * (v[2] as Vector3), 0.04 if v[0] == "weg" else -0.02))
	pose.call("oben", func(): luft.call(c + Vector3(0, 125, 80), c + Vector3(0, 0, 8)))
	pose.call("oben_mitte", func(): luft.call(c + Vector3(0, 42, 38), c))
	pose.call("oben_nw", func(): luft.call(c + Vector3(-36, 46, 4), c + Vector3(-40, 0, -38)))
	pose.call("oben_no", func(): luft.call(c + Vector3(36, 46, 4), c + Vector3(40, 0, -38)))
	pose.call("oben_so", func(): luft.call(c + Vector3(36, 46, 82), c + Vector3(40, 0, 38)))
	pose.call("oben_sw", func(): luft.call(c + Vector3(-36, 46, 82), c + Vector3(-40, 0, 38)))


static func _gang(main: Node, teil: String) -> void:
	main.unlocked_zone = main.MAX_ZONE
	main.cfg.tut = main.tutor.AUS
	main.cfg.filme = false
	main.funktionen.wetterwette.daten()["heute"] = "sonne"
	var zeit := 0.45
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--zeit="):
			zeit = float(a.substr(7))
	var c: Vector3 = main._flat(main.CENTER)
	var pose := func(nm: String, von: Vector3, zu: Vector3, neig := 0.0):
		main.shot_posen.append([teil + "_" + nm, func():
			main.day_time = zeit
			main.open_overlay("")
			if main.tutor.tafel:
				main.tutor.tafel.modulate.a = 0.0
			main.local_player.cam.make_current()
			if "--regen" in OS.get_cmdline_user_args() and main.world_event != "regen":
				main.set_event("regen", 9000.0)
			main._pose(von + Vector3(0, 0.15, 0), zu, neig)
			await main.get_tree().create_timer(2.5).timeout
			])
	if teil == "gang6":   # schöne Bilder, mit --fenster=1600x900
		var kam := Camera3D.new()
		kam.fov = 62.0
		kam.far = 420.0
		main.add_child(kam)
		for b in [["01_ankunft", 0.42, Vector3(2.2, 3.4, 73), Vector3(0, 2.6, 20)], ["02_dorfplatz", 0.45, Vector3(-17, 5.5, 20), Vector3(4, 0.8, -6)],
				["03_werkstatt", 0.5, Vector3(33, 3.4, 50), Vector3(14, 2.6, 45)], ["04_handwerk", 0.4, Vector3(54.5, 3.2, 6), Vector3(45, 2.5, 11)],
				["05_markthalle", 0.55, Vector3(-5.0, 3.2, 60), Vector3(-19, 2.4, 41)], ["06_wohnen", 0.42, Vector3(-18, 3.2, -59), Vector3(-12, 3.4, -44)],
				["07_ruhe", 0.6, Vector3(-54.5, 3.6, 4.5), Vector3(-64, 1.0, 13)], ["08_museum", 0.55, Vector3(35.5, 3.0, -33), Vector3(48, 3.2, -44)],
				["09_abend_platz", 0.765, Vector3(-14, 4.5, -18), Vector3(5, 1.0, 6)], ["10_taverne", 0.775, Vector3(3.5, 3.4, -13), Vector3(13, 1.8, -33)],
				["11_von_oben", 0.5, Vector3(0, 74, 84), Vector3(0, 0, 4)]]:
			main.shot_posen.append(["schoen_" + b[0], func():
				main.day_time = float(b[1])
				main.ui_root.visible = false
				main.prog["st_lvl"] = {}
				for st in main.funktionen.stationswuchs.GROESSE:
					main.prog.st_lvl[st] = 4
				main.open_overlay("")
				if main.tutor.tafel:
					main.tutor.tafel.modulate.a = 0.0
				var von: Vector3 = c + b[2]
				var zu: Vector3 = c + b[3]
				main.local_player.position = main._flat(von + (von - zu).normalized() * 3.0) + Vector3(0, 0.2, 0) if von.y < 20.0 else c + Vector3(0, 0.2, 4)
				kam.environment = null
				if von.y > 20.0:   # von oben ohne Dunst
					kam.environment = main.get_viewport().world_3d.environment.duplicate()
					kam.environment.fog_enabled = false
					kam.environment.volumetric_fog_enabled = false
				kam.look_at_from_position(von, zu)
				kam.make_current()
				await main.get_tree().create_timer(6.0).timeout
				main.day_time = float(b[1])])
		return
	if teil == "gang1":
		for w in 4:
			var d := Vector3.BACK.rotated(Vector3.UP, w * PI * 0.5)
			var tor: float = LP.TOR_R if w % 2 == 0 else LP.TOR_X
			for v in [["vor", tor + 9.0], ["tor", tor - 2.0], ["weg", 52.0], ["platz", 27.0]]:
				pose.call("%s_%s" % [["sued", "ost", "nord", "west"][w], v[0]], c + d * float(v[1]) + Vector3(0.8, 0, 0.8), c)
		for w in range(45, 360, 90):
			pose.call("mitte%d" % w, c + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(w)) * 23.0, c)
			pose.call("rand%d" % w, c + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(w)) * 7.0, c + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(w)) * 30.0)
		for w in range(15, 360, 30):
			pose.call("ring%d" % w, LP.bei(w, LP.RING_R), LP.bei(w + 24.0, LP.RING_R))
		return
	if teil == "gang5":   # Gerüst im Film: passt es zu dem, was entsteht?
		for k in ["schmiede", "muehle", "garage", "taverne", "badehaus"]:
			main.shot_posen.append(["gang5_" + k, func():
				main.day_time = zeit
				main.baustellen.s_wurzeln[k] = main.funktionen.richtfest._haus(k)
				main.baustellen.zeigen(k, main.baustellen._grund(k))
				await main.get_tree().create_timer(1.6).timeout])
			main.shot_posen.append(["gang5_%s_danach" % k, func(): await main.get_tree().create_timer(9.0).timeout])
		return
	for k in LP.PLAN:
		var e: Array = LP.PLAN[k]
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[2]))), Vector3(e[0], 0, e[1]))
		if teil == "gang4":
			if float(e[3]) * float(e[4]) > 50.0 and float(e[3]) > 6.5:
				pose.call("%s_rein" % k, xf * Vector3(0, 0, -float(e[4]) * 0.3), xf * Vector3(0, 0, 9))
				pose.call("%s_raus" % k, xf * Vector3(0, 0, float(e[4]) * 0.25), xf * Vector3(0, 0, -9))
		elif (teil == "gang2") == (e[6] in ["handwerk", "helfer", "handel", "mitte"]):
			pose.call("%s_%s" % [e[6], k], xf * Vector3(float(e[3]) * 0.3, 0, -float(e[4]) * 0.5 - clampf(float(e[3]) * 0.6, 3.0, 8.0)), xf.origin, 0.06 if float(e[3]) > 5.0 else 0.0)


static func zahl(main: Node) -> void:
	var meshes := {}
	var mats := {}
	var n := {"MeshInstance3D": 0, "MultiMeshInstance3D": 0, "OmniLight3D": 0, "GPUParticles3D": 0, "CPUParticles3D": 0, "Label3D": 0}
	for o in main.find_children("*", "Node3D", true, false):
		if n.has(o.get_class()):
			n[o.get_class()] += 1
		var me: Mesh = o.mesh if o is MeshInstance3D else (o.multimesh.mesh if o is MultiMeshInstance3D and o.multimesh else null)
		if me:
			meshes[me] = true
			for i in me.get_surface_count():
				mats[me.surface_get_material(i)] = true
		if o is GeometryInstance3D and o.material_override:
			mats[o.material_override] = true
	print("CAMPZAHL ", n, " verschiedene Meshes ", meshes.size(), " Materialien ", mats.size(), " Zeichen-Aufrufe ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Dreiecke ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


## Wie viel wird im Camp geredet? Runde für Runde um den Platz und die Straßen hinauf, jede neue Blase und Meldung eine Zeile
static func _laut(main: Node) -> void:
	const DAUER := 600.0
	load("res://fensterbild.gd").stand(main)
	main.cfg.tut = 999
	main.open_overlay("")
	var c: Vector3 = main._flat(main.CENTER)
	var alt := {}
	var zahl := {}
	var meld := ""
	var t := 0.0
	Engine.time_scale = 5.0
	while t < DAUER:
		t += main.get_process_delta_time()
		var w := t * 4.0 / 11.0  # 4 m je Sekunde auf dem Platz, alle zwei Minuten eine Straße hinauf
		var r := 11.0 + maxf(0.0, sin(t * TAU / 120.0)) * 30.0
		main.local_player.position = c + Vector3(cos(w) * r, 0.5, sin(w) * r)
		main.local_player.yaw = -w
		var m: String = main.meld.jetzt.get("titel", "") + " " + main.meld.jetzt.get("text", "")
		if m != meld and m != " ":
			print("LAUT %.0f MELDUNG %s" % [t, m])
		meld = m
		var redet := 0
		for b in main.find_children("*", "Label3D", true, false):
			if not b.is_in_group("sprechblase"):
				continue
			var da: bool = b.is_visible_in_tree() and b.text != "" and b.global_position.distance_to(main.local_player.global_position) < 25.0
			redet += int(da)
			if da and alt.get(b, "") != b.text:
				zahl[b.text] = int(zahl.get(b.text, 0)) + 1
				print("LAUT %.0f %s: %s" % [t, main.get_path_to(b.get_parent()), str(b.text).replace("\n", " / ")])
			alt[b] = b.text if da else ""
		if redet > 2:
			print("LAUT %.0f GLEICHZEITIG %d" % [t, redet])
		await main.get_tree().create_timer(1.0).timeout
		t += 1.0
	Engine.time_scale = 1.0
	for k in zahl:
		if zahl[k] > 2:
			print("LAUT OFT %dx %s" % [zahl[k], k])


static func h_arm(n: Node3D, x: float) -> void:
	for a in n.find_children("arm", "", true, false):
		(a as Node3D).rotation.x = x


## Helfer, Begleiter, Spaziergänger und die Pausen der Waldaffen, mitten in der Bewegung von schräg vorn
static func _lebt(main: Node, flug: Camera3D) -> void:
	var F := preload("res://figuren.gd")
	var o: Vector3 = main._flat(main.CENTER) + Vector3(0, 0, 9)
	var reihe := func(nm: String, wer: Array, weite: float, breit: float):
		main.shot_posen.append([nm, func():
			main.day_time = 0.5
			main.ui_root.visible = false
			main.local_player.position = o + Vector3(0, 0.3, -9)
			for alt in main.get_tree().get_nodes_in_group("lebt"):
				alt.queue_free()
			for i in wer.size():
				var n := Node3D.new()
				main.add_child(n)
				n.add_to_group("lebt")
				n.position = o + Vector3((i - (wer.size() - 1) * 0.5) * breit, 0.05, 0)
				n.rotation.y = PI - 0.9
				var beine: Array = []
				if wer[i] is int:
					var h: Node3D = main._make_helper(wer[i])
					n.add_child(h)
					beine = h.get_meta("beine")
				else:
					var mi := MeshInstance3D.new()
					mi.mesh = main.glb_mesh("res://models/%s.glb" % wer[i][0], wer[i][1])
					n.add_child(mi)
					beine = F.mit_beinen(mi, wer[i][1])
				if wer[i] is int and nm == "lebt_helfer_karre":
					h_arm(n, 0.7)
					var k := MeshInstance3D.new()
					k.mesh = main.glb_mesh("res://models/foerder.glb", "HelferKarre")
					k.position = Vector3(0, 0, -1.15)
					n.add_child(k)
				if weite > 1.0:  # Feierabend
					h_arm(n, 1.3)
					n.position.y -= F.sitz_tief(beine)
					for b in beine:
						b.rotation.x = 1.4
				else:
					F.schritt(beine, 1.3, weite)
					n.rotation.z = 0.07 * signf(weite)
			flug.look_at_from_position(o + Vector3(0.4, 1.5, 4.6), o + Vector3(0, 0.7, 0))
			flug.current = true
			await main.get_tree().create_timer(1.0).timeout])
	reihe.call("lebt_helfer_steht", [0, 1, 2, 3], 0.0, 1.5)
	reihe.call("lebt_helfer_geht", [0, 1, 2, 3], 0.8, 1.5)
	reihe.call("lebt_helfer_geht2", [4, 5, 6, 7], 0.8, 1.5)
	reihe.call("lebt_kunden", [["kunden", "Kunde0"], ["kunden", "Kunde1"], ["kunden", "Kunde2"], ["kunden", "Kunde3"], ["kunden", "Kunde4"], ["kunden", "Kunde5"]], 0.65, 1.4)
	reihe.call("lebt_stamm", [["campleben", "SkMara"], ["campleben", "SkBruno"], ["campleben", "SkLotte"], ["camp2", "Katze"]], 0.65, 1.4)
	reihe.call("lebt_helfer_karre", [0, 1, 3], 0.8, 2.2)
	reihe.call("lebt_helfer_sitzt", [0, 1, 2, 3, 4, 5, 6], 1.4, 1.1)
	reihe.call("lebt_andere", [["camp2", "Katze"], ["tiere", "Pfau"], ["dorf", "Lampenopa"], ["campleben159", "Herr"]], 0.6, 1.4)
	main.shot_posen.append(["lebt_affen", func():  # drei Pausen und einer am Bananenkorb
		main.day_time = 0.5
		main.local_player.position = o + Vector3(0, 0.3, -9)
		for alt in main.get_tree().get_nodes_in_group("lebt"):
			alt.queue_free()
		main.shot_freeze = true  # sonst springen sie zurück in ihre Zone
		var i := 0
		for k in [0, 1, 2, 7]:
			var m: Dictionary = main.monkeys[k]
			m.state = "wander"
			m.hop = float(i)
			m.pos = o + Vector3(i * 1.6 - 2.4, 0, 0)
			m.node.position = m.pos
			m.node.rotation.y = PI - 0.5
			if i == 3:
				main.affen.halten = true
				main.affen.reakt_fx(k, "mampf")
			i += 1
		flug.look_at_from_position(o + Vector3(0.4, 1.5, 4.6), o + Vector3(0, 0.7, 0))
		flug.current = true
		await main.get_tree().create_timer(2.2).timeout])
