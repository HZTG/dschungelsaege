extends "res://bandheld.gd"
## Update 184: Selbsttest und Kontrollbilder zum Mitspielen. funktionen.gd lädt diese Datei, das Spiel selbst steht in bandheld.gd
## --bahnzwei (mit --host, mit Bild): startet ein zweites Spiel, das beitritt. Beide spielen von selbst ein Lied und schreiben BAHNZWEI ins Protokoll


# ---------------------------------------------------------------- Prüfen, Bilder

func selbsttest() -> Array:
	_probe206()
	var f := []
	var dazu := []
	for i in range(main.juke.SONGS.size(), lieder().size()):
		dazu.append([lieder()[i], _noten(i)])
	for z in range(1, 26):  # Update 198
		dazu.append([fk.waldlieder.titel(z), fk.waldlieder.noten(z)])
	if main.juke.SONGS.size() + fk.karaoke.LIEDER.size() != FEST:
		f.append("bandheld: FEST passt nicht zu den Liedern")
	f.append_array(BN.selbsttest(INSTR.keys() + [10, 11, 12, BN.HOLZ + 1], false, dazu))
	f.append_array(preload("res://bandtakt.gd").selbsttest())
	zupf_lied = [-1, 0, 0]
	var z1 := zupf_wahl(1000)
	var z2 := zupf_wahl(9000)
	if z1[1] != -1200 or z2 != [z1[0], 6800] or zupf_wahl(int(zupf_lied[2]))[1] != -1200:
		f.append("bandheld: Fritz zupft nicht für alle dasselbe %s %s" % [z1, z2])
	zupf_lied = [-1, 0, 0]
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
	if wer[77][3] != 0:  # stieg noch vor dem ersten Ton ein: spielt ganz mit
		f.append("bandheld: Einstieg im Vorlauf ab %d" % wer[77][3])
	wer[77][3] = 9000
	var uhr := Time.get_ticks_msec()  # ein langsamer Rechner braucht fürs Vorbereiten selbst schon 60 ms
	main.juke.play("Prüfung", main.juke.daten, false, 5000)  # dazugekommen: gleicher Takt wie die anderen
	var soll := 5000 + Time.get_ticks_msec() - uhr
	if absi(main.juke.jetzt() - soll) > 60 or wer[77][3] != 9000:
		f.append("bandheld: mitten im Lied bei %d, ab %d" % [main.juke.jetzt(), wer[77][3]])
	main.juke.play(lieder()[2], main.juke.daten)
	if wer[77][3] != 0:
		f.append("bandheld: neues Lied ab %d" % wer[77][3])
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
	var trink: float = (main.money - geld) / fk.preis(fk.bandhut.lohn(main.unlocked_zone)) / main.draussen.insel.runde.tempo()  # Runde 204: Trinkgeld, aber wenig
	main.money = geld
	if trink < 0.5 or trink > 3.0:
		f.append("bandheld: Trinkgeld %.2f" % trink)
	weg(77)
	var holz: Variant = main.prog.get("klangholz")  # Update 198: ein selbst gebautes Instrument
	main.prog["klangholz"] = []
	if platz_geben(77, BN.HOLZ + 4, 0, -1, false):
		f.append("bandheld: Instrument, das es nicht gibt")
	main.prog["klangholz"] = [4]
	if not platz_geben(77, BN.HOLZ + 4, 0, -1, false) or stimme(BN.HOLZ + 4) != 0:
		f.append("bandheld: eigenes Instrument geht nicht")
	weg(77)
	main.prog["klangholz"] = holz if holz != null else []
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
	for w in ["platz", "lieder"]:
		ma.shot_posen.append(["bh_fenster" if w == "platz" else "bh_lieder", func():
			ma._pose(ma.dorf.spot_pos(), ma.FIRE_POS, -0.1)
			fk.zeig_fenster(self, ma.dorf.spot_pos())
			fenster = w
			ma._fill_overlay()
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
		anzeige.karte.merge({"st": 5, "p": 14850, "q": 96, "s": 47}, true)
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
	ma.shot_posen.append(["bh_fuenf", func():  # alle Plätze besetzt
		var k := 0
		for instr in INSTR.keys().filter(func(i): return not wer.values().any(func(e): return int(e[0]) == int(i))):
			var p: Node3D = ma._spawn_player(203 + k)
			p.player_name = ["Tom", "Holzfäller-Lena"][k]
			p.global_position = ma.dorf.spot_pos()
			platz_geben(203 + k, instr, 1, -1, false)
			for i in 3:
				await get_tree().process_frame
			p.global_position = ort(wer[203 + k][1]) * STEHT
			p.model.rotation.y = ort(wer[203 + k][1]).basis.get_euler().y
			_vor(203 + k, bild_t)
			pkt[203 + k] = [2200 - k * 700, 3]
			k += 1
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["bh_eigen", func():  # Update 198: Pauke, Mikrofon und ein Horn aus eigenem Holz
		for s in wer.keys():
			weg(s)
		ma.prog["klangholz"] = [4, 9]
		ma.prog["bandsuche"] = {"da": [0, 1, 2]}
		_spiel_lied(2)
		var k := 0
		for g in [[211, "Ben", 10], [212, "Lena", 12], [213, "Tom", BN.HOLZ + 4], [214, "Mia", BN.HOLZ + 9]]:
			var p: Node3D = ma._spawn_player(g[0])
			p.player_name = g[1]
			p.global_position = ma.dorf.spot_pos()
			platz_geben(g[0], g[2], 1, -1, false)
			for i in 3:
				await get_tree().process_frame
			p.global_position = ort(wer[g[0]][1]) * STEHT
			p.model.rotation.y = ort(wer[g[0]][1]).basis.get_euler().y
			_vor(g[0], bild_t)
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
		weg(203)
		weg(204)
		weg(ma._my_id())
		for x in [[ma._my_id(), 5, 12400, SATZ.FRITZ], [201, 4, 9100, SATZ.FINE], [202, 3, 6200, SATZ.BONGO]]:
			ergebnis(x[0], lieder()[2], x[3], x[1] * 19, 100, 30, x[2], true)
		await get_tree().create_timer(1.2).timeout
		_tafel_tick()
		var o: Transform3D = tafel.global_transform
		ma._pose(ma._flat(o * Vector3(0.3, 0, -2.1)), ma._flat(o.origin), -0.08)
		await get_tree().create_timer(0.8).timeout])
	ma.shot_posen.append(["zw_ueben", func():  # der Erste übt noch, ich übe mit
		bild_t = -1.0
		var p: Node3D = ma._spawn_player(201)
		p.player_name = "Lumi"
		p.global_position = ma.dorf.spot_pos()
		ma.local_player.global_position = ma.dorf.spot_pos()
		if ma.juke.playing:
			ma.stop_song()
		stand({201: [SATZ.FINE, 1, 1, 0]})
		uebt = 201
		uebt_t = 0.0
		platz_geben(ma._my_id(), SATZ.FRITZ, 0, -1, false)
		p.global_position = ort(1) * STEHT
		p.model.rotation.y = ort(1).basis.get_euler().y
		await get_tree().create_timer(2.6).timeout])


func bauen() -> void:
	super()
	if "--bahnzwei" in OS.get_cmdline_user_args():
		_zu_zweit.call_deferred()


func _zu_zweit() -> void:
	var host: bool = "--host" in OS.get_cmdline_user_args()
	var warte := func(t: float): await get_tree().create_timer(t).timeout
	if host:
		await warte.call(8.0)
		OS.create_process(OS.get_executable_path(), ["--rendering-driver", "opengl3", "--resolution", "480x270", "--path", ".", "--", "--join=127.0.0.1", "--port=7000", "--lowq", "--bahnzwei"])
		while main.players_node.get_child_count() < 2:
			await warte.call(1.0)
	while main.local_player == null or not main.in_game:
		await warte.call(1.0)
	await warte.call(12.0)
	main.cfg["band_geuebt"] = true
	main.local_player.global_position = main.dorf.spot_pos()
	await warte.call(1.0 if host else 3.0)
	req_platz.rpc_id(1, SATZ.FRITZ if host else SATZ.TIKI, 0, 2 if host else -1, false)
	var gesehen := {}
	var ende := Time.get_ticks_msec() + 110000
	while Time.get_ticks_msec() < ende and not (gesehen.has("karte") and not main.juke.playing):
		await get_tree().process_frame
		var b = bahnen.get(main._my_id())
		if b == null or b.l == null:
			continue
		var t := meine_zeit()
		for s in b.l.haelt.keys():
			if t > b.l.noten[b.l.haelt[s]][0] + b.l.noten[b.l.haelt[s]][2]:
				druck(s, false)
		for i in range(b.l.i0, b.l.noten.size()):
			var e: Array = b.l.noten[i]
			if e[0] > t:
				break
			if b.l.st[i] == 0 and t - e[0] < 135.0:
				druck(e[1], true)
				if e[4] >= 0:
					druck(e[4], true)
		harz()
		if anzeige.karte_t > 0.0 and not gesehen.has("karte"):
			gesehen["karte"] = [anzeige.karte.st, anzeige.karte.p, anzeige.karte.q]
		for s in wer:
			if s != main._my_id() and bahnen.has(s) and bahnen[s].l:
				gesehen["andere"] = [int(bahnen[s].l.punkte), bahnen[s].l.st.count(1), bahnen[s].l.noten.size()]
	print("BAHNZWEI %s wer=%s gesehen=%s tafel=%s" % ["Host" if host else "Gast", str(wer), str(gesehen), str(main.prog.get("bandheld", {}))])
	await warte.call(4.0)
	if not host:
		req_weg.rpc_id(1)
		await warte.call(2.0)
		print("BAHNZWEI Gast weg: wer=%s spiele=%s" % [str(wer), spiele])
		get_tree().quit()
		return
	await warte.call(8.0)
	print("BAHNZWEI Host danach: wer=%s spielt=%s %s" % [str(wer), main.juke.playing, main.juke.title])
	get_tree().quit()


## Probe 206: Noten je Instrument und Stufe, gleiche Bahnen, Rekord mit weniger Sternen
func _probe206() -> void:
	seed(5)
	var weniger := {}
	var n_ := {}
	for i in lieder().size():
		var lied: Dictionary = SATZ.satz(SATZ.auspacken(SATZ.packen(BN.laenger(_noten(i)))))
		var je := []
		var bilder := {}
		for w in INSTR.keys() + [10, 11, 12, 13, 14, 15, BN.HOLZ + 1, BN.HOLZ + 12]:
			var z := []
			var b2 := BN.bahn(lied, w, 2)
			var schl := str(b2.map(func(e): return [e[0], e[1], e[2], e[4]]))
			bilder[schl] = bilder.get(schl, []) + [w]
			for st in 4:
				z.append(BN.bahn(lied, w, st).size())
			je.append([w, z])
		print("P206 ", lieder()[i], " ", int(lied.ende) / 1000, "s ", je, " GLEICH ", bilder.values())
		for st in 3:
			for q in [0.9, 0.85, 0.8]:
				for v in 40:
					var a := _wuerfel(BN.bahn(lied, SATZ.FRITZ, st), 0.97)
					var b := _wuerfel(BN.bahn(lied, SATZ.FRITZ, st + 1), q)
					var k := "%d->%d %.2f" % [st, st + 1, q]
					n_[k] = n_.get(k, 0) + 1
					if a[0] == 5 and b[1] > a[1] and b[0] < 5:
						weniger[k] = weniger.get(k, 0) + 1
	print("P206 WENIGER ", weniger, " VON ", n_)
	var prog1: Dictionary = main.prog.duplicate(true)
	var geld1: float = main.money
	main.prog.erase("bandheld")
	var s: int = main._my_id()
	ergebnis(s, "Probe", SATZ.FRITZ, 95, 100, 40, 14000, true)
	print("P206 TAFEL vorher ", bestenliste("Probe"), " Sterne ", fk.buehne.sterne())
	ergebnis(s, "Probe", SATZ.FRITZ, 100, 150, 40, 16000, true)
	print("P206 TAFEL nachher ", bestenliste("Probe"), " Sterne ", fk.buehne.sterne())
	main.prog = prog1
	main.money = geld1


## Trifft im Schnitt q, Fehler einzeln verteilt: [Sterne, Punkte]
func _wuerfel(b: Array, q: float) -> Array:
	var l := BN.Lauf.new(b.duplicate(true))
	for e in b:
		if randf() < q:
			var d: float = randf_range(0.0, 90.0)
			l.druck(e[1], e[0] + d)
			if e[4] >= 0:
				l.druck(e[4], e[0] + d)
		l.lauf(e[0] + 141.0)
	return [l.sterne(), l.punkte]
