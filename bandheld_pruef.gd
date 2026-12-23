extends "res://bandheld.gd"
## Update 184: Selbsttest und Kontrollbilder zum Mitspielen. funktionen.gd lädt diese Datei, das Spiel selbst steht in bandheld.gd


# ---------------------------------------------------------------- Prüfen, Bilder

func selbsttest() -> Array:
	var f := []
	var dazu := []
	for i in range(main.juke.SONGS.size(), lieder().size()):
		dazu.append([lieder()[i], _noten(i)])
	f.append_array(BN.selbsttest(INSTR.keys(), false, dazu))
	f.append_array(preload("res://bandtakt.gd").selbsttest())
	var lp = main.local_player
	var ich: int = main._my_id()
	if lp == null or main.band_pause() or fremd():
		return f
	var alt: Vector3 = lp.global_position
	var prog0: Dictionary = main.prog.duplicate(true)
	var geld: float = main.money
	main.prog.erase("bandheld")
	lp.global_position = main.dorf.spot_pos() + Vector3(40, 0, 0)
	if platz_geben(ich, SATZ.FRITZ, 0, 2, false):
		f.append("bandheld: Platz von weit weg")
	lp.global_position = main.dorf.spot_pos()
	if not platz_geben(ich, SATZ.FRITZ, 0, 2, false) or not wer.has(ich) or main.juke.title != lieder()[2]:
		f.append("bandheld: Lied fängt nicht an (%s, %s)" % [str(wer), main.juke.title])
	elif main.juke.lied.ende < 45000 or main.juke.jetzt() > -1000:
		f.append("bandheld: Lied nur %d ms, Vorlauf %d" % [main.juke.lied.ende, main.juke.jetzt()])
	var gast: Node3D = main._spawn_player(77)
	gast.global_position = lp.global_position
	if platz_geben(77, SATZ.FRITZ, 0, -1, false) or not platz_geben(77, SATZ.TIKI, 0, -1, false) or wer[77][1] == wer[ich][1]:
		f.append("bandheld: zweiter Spieler %s" % str(wer))
	bahnen[77] = {"l": BN.Lauf.new(BN.bahn(main.juke.lied, SATZ.TIKI, 1))}
	if stimme(SATZ.TIKI) != 1 or stimme(SATZ.RONNY) != 0:
		f.append("bandheld: Stimme %d %d" % [stimme(SATZ.TIKI), stimme(SATZ.RONNY)])
	bahnen[77].l.verpasst(0)
	if stimme(SATZ.TIKI) != 2:
		f.append("bandheld: Stimme setzt nicht aus")
	bahnen.erase(77)
	var t: String = main.juke.title
	ergebnis(ich, t, SATZ.FRITZ, 90, 100, 40, 5000, true)
	ergebnis(ich, t, SATZ.FRITZ, 70, 100, 20, 3000, true)   # schlechter: bleibt
	ergebnis(77, t, SATZ.TIKI, 99, 100, 90, 8000, true)
	ergebnis(77, t, SATZ.TIKI, 101, 100, 90, 99000, true)   # geht nicht
	var l := bestenliste(t)
	if l.size() != 2 or int(l[0][2]) != 8000 or int(l[0][1]) != 5 or int(l[1][2]) != 5000 or int(l[1][1]) != 4:
		f.append("bandheld: Tafel %s" % str(l))
	if main.money != geld:
		f.append("bandheld: gibt Geld")
	weg(77)
	weg(ich)
	if not wer.is_empty():
		f.append("bandheld: Platz bleibt besetzt")
	gast.get_parent().remove_child(gast)
	gast.queue_free()
	main.juke.stop()
	main.prog = prog0
	main.sync_prog.rpc(main.prog)
	lp.global_position = alt
	return f


## Für Bilder: ich spiele, die Zeit steht bei ms, alles davor ist getroffen
func _szene(instr: int, ms: float, lied := 2, st := 2) -> void:
	var ma = main
	ma.day_time = 0.74
	ma.cfg["band_geuebt"] = true
	ma.local_player.global_position = ma.dorf.spot_pos()
	wer.clear()
	platz_geben(ma._my_id(), instr, st, lied, false)
	while ma.juke.lied.is_empty() or bahnen.is_empty() or bahnen[ma._my_id()].l == null:
		await get_tree().process_frame
	bild_t = 0.0
	_vor(ma._my_id(), ms)
	bild_t = ms
	await get_tree().create_timer(1.6).timeout
	anzeige.wort("Perfekt!", 0)
	_vor(ma._my_id(), ms)


func _vor(s: int, ms: float) -> void:
	var l: RefCounted = bahnen[s].l
	for i in l.noten.size():
		if l.noten[i][0] <= ms and l.st[i] == 0:
			l.druck(l.noten[i][1], l.noten[i][0])
			if l.noten[i][4] >= 0:
				l.druck(l.noten[i][4], l.noten[i][0])
			l.lauf(l.noten[i][0] + 1.0)
			bahnen[s].n.blitz[l.noten[i][1]] = 1.0


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["bh_platz", func():
		ma.day_time = 0.74
		ma._pose(ma.dorf.anker_xf() * Vector3(-10.5, 0.2, 3.4), ma.dorf.anker_xf() * Vector3(0, 0.5, 0.3), -0.1)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["bh_fenster", func():
		ma._pose(ma.dorf.spot_pos(), ma.FIRE_POS, -0.1)
		fenster = "platz"
		fk.zeig_fenster(self, ma.dorf.spot_pos())
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["bh_bahn", func(): await _szene(SATZ.FRITZ, 15200.0)])
	ma.shot_posen.append(["bh_anfang", func():
		bild_t = 1500.0
		bahnen[ma._my_id()].l = BN.Lauf.new(BN.bahn(ma.juke.lied, SATZ.FRITZ, 2))
		await get_tree().create_timer(1.0).timeout
		_vor(ma._my_id(), 1500.0)
		anzeige.wort("Perfekt!", 0)])
	ma.shot_posen.append(["bh_harz", func():
		bild_t = 15200.0
		_vor(ma._my_id(), bild_t)
		var l: RefCounted = bahnen[ma._my_id()].l
		l.gold = 12
		l.zuenden(bild_t)
		fest(ma._my_id())
		await get_tree().create_timer(0.8).timeout])
	ma.shot_posen.append(["bh_karte", func():
		anzeige.ergebnis(bahnen[ma._my_id()].l, ma.juke.title, true)
		anzeige.karte.st = 5
		anzeige.karte_t = 4.0
		await get_tree().create_timer(0.3).timeout
		anzeige.karte_t = 4.0])
	ma.shot_posen.append(["bh_zusammen", func():
		anzeige.karte_t = 0.0
		var k := 0
		for g in [[201, "Adrian", SATZ.FINE], [202, "Lumi", SATZ.BONGO]]:
			var p: Node3D = ma._spawn_player(g[0])
			p.player_name = g[1]
			p.global_position = ma.dorf.spot_pos()
			platz_geben(g[0], g[2], 1, -1, false)
			wer[g[0]][3] = 0
			for i in 3:
				await get_tree().process_frame
			p.global_position = ort(wer[g[0]][1]) * STEHT
			p.model.rotation.y = ort(wer[g[0]][1]).basis.get_euler().y
			_vor(g[0], bild_t)
			pkt[g[0]] = [3150 + k * 820, 7]
			k += 1
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["bh_seite", func():
		ebene.visible = false
		cam.global_position = ma.dorf.anker_xf() * Vector3(-13.0, 4.2, 5.5)
		cam.look_at(ma.dorf.anker_xf() * Vector3(-2.0, 0.6, -0.8))
		await get_tree().create_timer(0.8).timeout])
	ma.shot_posen.append(["bh_tafel", func():
		weg(201)
		weg(202)
		weg(ma._my_id())
		for x in [[ma._my_id(), 5, 12400, SATZ.FRITZ], [201, 4, 9100, SATZ.FINE], [202, 3, 6200, SATZ.BONGO]]:
			ergebnis(x[0], lieder()[2], x[3], x[1] * 19, 100, 30, x[2], true)
		await get_tree().create_timer(1.2).timeout
		_tafel_tick()
		var o: Transform3D = tafel.global_transform
		ma._pose(ma._flat(o * Vector3(0.6, 0, -3.4)), ma._flat(o.origin), -0.03)
		await get_tree().create_timer(0.8).timeout])
