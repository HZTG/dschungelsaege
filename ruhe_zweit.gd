extends "res://sonder_zweit.gd"
## Update 223 mit Freunden: --host --port=7000 --ruhezwei startet Ada und Ben, später kommt Cleo dazu. Sieht jeder dasselbe? Wer spät kommt, auch?
## Was passiert, wenn jemand mittendrin verschwindet? Mit Bild (ohne --headless) stattdessen: eine Figur
## steht für Ada da, und der Host knipst, was er von ihr sieht (snap_ruhe_*.png). Mit echten Gästen ist das Malen ohne Grafikkarte zu langsam.


func _init() -> void:
	lauf = "ruhezwei"


func _gast() -> void:
	main.cfg["tut"] = main.tutor.FERTIG
	main.local_player.set_meta("reel", true)   # darf hacken, obwohl keiner an der Maus sitzt
	hier_bin_ich.rpc_id(1, OS.get_process_id())
	while schritt != "weg":
		await _warte(0.2)


## Für _sieht: dasselbe wird auf beiden Rechnern gerechnet
func baeume() -> int:
	var a: Node = main.funktionen.stimmung.atem
	return hash(range(0, main.t_size.size(), 37).map(func(i): return [a.haelt(i), main.hg.FA.art(main.t_zone[i])[0], snappedf(main.fall_time(i), 0.01)]))


func stuempfe(l: Array) -> Array:
	return l.map(func(i): return main.t_state[i])


func regen() -> Array:
	var g: Node = main.funktionen.stimmung.guss
	var nr: int = main.draussen.klima.tage() * 8 + int(main.day_time * 3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nr * 17 + 6)
	return [g.regnet(), nr, hash(str(g.tueren())), g._tanzplatz(rng).snapped(Vector3.ONE * 0.1)]


func morgen() -> Array:
	var w: Node = main.funktionen.stimmung.wach
	var l: Array = main.players_node.get_children().map(func(p): return [main._pname(p.peer_id), w.art_von(p, w.morgen_nr())])
	l.sort()
	return l


func hutlage() -> Array:
	var s: Dictionary = main.funktionen.hutwind.st
	return [] if s.is_empty() else [s.s, s.o.snapped(Vector3.ONE * 0.1), s.hop, s.tier]


func hacke(baum: int) -> void:
	var lp = main.local_player
	var o: Vector3 = main.tree_pos(baum)
	var ab: Vector3 = Vector3(main.tree_r(baum) + 0.9, 0, 0)
	lp.global_position = o + ab + Vector3(0, 0.1, 0)
	lp.yaw = atan2(ab.x, ab.z)
	lp.pitch = -0.1
	lp.set_meta("autochop", true)


func _knips(name_: String, von: Vector3, zu: Vector3) -> void:
	main.ui_root.visible = false
	fk.stimmung.kamera(von, zu)
	await _warte(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://snap_ruhe_%s.png" % name_)
	fk.stimmung.kam.queue_free()
	fk.stimmung.kam = null
	main.local_player.cam.make_current()


## Nur mit Bild: der Freund, von außen gesehen
func _bilder() -> void:
	var ada: CharacterBody3D = main._spawn_player(77)
	ada.player_name = "Ada"
	ada.skin = 4
	ada.stille = -1.0   # meldet sich nie, fliegt aber auch nicht hinaus
	main.look._apply(ada)
	var hin := func(p: Vector3, blick: float) -> void:
		ada.global_position = p
		ada.target_pos = p
		ada.yaw = blick
		ada.target_yaw = blick
	var o: Vector3 = fk.stumpf.wegstelle(1, 1.0)
	var nah: Array = main._trees_near(o, 30.0).filter(func(i): return main.t_state[i] == 0 and main.t_zone[i] == 1)
	nah.sort_custom(func(a, b): return main.tree_r(a) * minf(0.9, main.tree_h(a) * 0.12) > main.tree_r(b) * minf(0.9, main.tree_h(b) * 0.12))
	var b0: int = nah[0]
	var bo: Vector3 = main.tree_pos(b0)
	main.local_player.global_position = bo + Vector3(5, 0.3, 5)
	hin.call(bo + Vector3(0, 0, 3.0), 0.0)
	main._set_carry_list(77, range(main.bag_cap(77)).map(func(_k): return [1, 5.0, 1]))
	await _warte(4.0)
	await _knips("sack", bo + Vector3(2.0, 1.8, 6.0), bo + Vector3(0, 1.0, 3.0))
	ada.chopping = true
	var s: Node = fk.stimmung.spaene
	await _bis("Späne hängen in Adas Bart", func(): return s.wer.get(77, {}).get("n", 0) >= 5, 60.0)
	await _knips("spaene", bo + Vector3(0.5, 1.8, 0.9), bo + Vector3(0, 1.5, 3.0))
	ada.chopping = false
	await _bis("und fliegen wieder weg", func(): return s.wer[77].n == 0, 40.0)
	main.set_tree_states(PackedInt32Array(nah), 1)
	fk.stumpfsitz.sitzt[77] = [b0, 0.0]
	hin.call(fk.stumpfsitz.ort([b0, 0.0]).origin, PI)
	await _warte(4.0)
	_pruef(not fk.stimmung.sack.wer[77].sack.visible and fk.stumpfsitz.bild.has(77), "im Sitzen liegt alles daneben, nichts auf dem Rücken")
	await _knips("sitzt", bo + Vector3(2.8, 1.8, 3.6), bo + Vector3(0, 0.6, 0.4))
	await _knips("sitzt_hinten", bo + Vector3(-2.6, 1.9, -2.8), bo + Vector3(0, 0.7, 0.2))
	fk.stumpfsitz.sitzt.erase(77)
	hin.call(bo + Vector3(0, 0, main.tree_r(b0) + 1.2), 0.0)
	await _warte(3.0)
	fk.stumpf.haken_fx(b0, 77, PackedInt32Array())
	if fk.stumpf.zieht.has(77):
		fk.stumpf.zieht[77][1] = Time.get_ticks_msec() + 200   # beim Foto ist er mitten im Ruck
	await _knips("haken", bo + Vector3(3.2, 1.8, 3.2), bo + Vector3(0, 0.8, 0.9))
	await _meister(ada, hin)
	var w: Vector3 = fk.stumpf.wegstelle(2, 1.0)
	main.local_player.global_position = w + Vector3(5, 0.3, 3)
	hin.call(w + Vector3(1.6, 0, 0), PI / 2)
	await _warte(3.0)
	fk.hutwind.flug(77, w + Vector3(0, 1.9, 0), w, 2, "kapi", 0)
	await _warte(5.0)
	await _knips("hut", w + Vector3(1.2, 1.9, 4.4), w + Vector3(0.7, 0.9, 0))
	fk.hutwind.zurueck(0)
	var g: Node = fk.stimmung.guss
	var heim: Vector3 = g.LP.MITTE
	main.local_player.global_position = heim + Vector3(260, 0.3, 0)
	main.set_event.rpc("", 0.0)   # hat es vorhin schon von selbst geregnet, war der Tänzer schon da
	await _bis("es ist trocken", func(): return not g.nass, 20.0)
	await _warte(2.0)
	main.set_event.rpc("regen", 300.0)
	await _bis("es regnet", func(): return g.nass, 20.0)
	_pruef(g.taenzer.is_empty(), "weit weg passiert nichts")
	main.local_player.global_position = heim + Vector3(3, 0.3, 3)
	await _bis("wer im Regen heimkommt, sieht den Tänzer", func(): return not g.taenzer.is_empty(), 20.0)
	if not g.taenzer.is_empty():
		_pruef(g.taenzer.ort.snapped(Vector3.ONE * 0.1) == regen()[3], "er tanzt da, wo ihn auch die anderen sehen")
		await _warte(2.0)
		for k in 3:
			var w_: Vector3 = Vector3(3.6, 2.4, 0).rotated(Vector3.UP, TAU * k / 3.0)
			await _knips("regen_%d" % k, g.taenzer.ort + w_, g.taenzer.ort + Vector3(0, 0.8, 0))
	main.set_event.rpc("", 0.0)
	main.day_time = 0.3
	var b: Node = fk.schlafplatz
	b.node.visible = true
	var p: Vector3 = b.neben(0)
	main.local_player.global_position = p + Vector3(4, 0.3, 4)
	var ab: Vector3 = (p - b.node.global_position) * Vector3(1, 0, 1)
	hin.call(p, atan2(-ab.x, -ab.z))
	await _warte(3.0)
	for art in [3, 10]:
		fk.stimmung.wach.los(ada, art)
		await _warte(1.2)
		await _knips("morgen_%d" % art, p + ab.normalized().rotated(Vector3.UP, 0.5) * 3.6 + Vector3(0, 1.7, 0), p + Vector3(0, 0.8, 0))


## Adas Meisterschlag, wie ihn ein Freund daneben sieht: ausholen, treffen, der Baum fällt
func _meister(ada: Node3D, hin: Callable) -> void:
	var o: Vector3 = fk.stumpf.wegstelle(3, 1.0)
	var l: Array = main._trees_near(o, 40.0).filter(func(i): return main.t_state[i] == 0 and main.t_size[i] == 2)
	if l.is_empty():
		_pruef(false, "kein dicker Baum für den Meisterschlag")
		return
	l.sort_custom(func(a, b): return main.tree_pos(a).distance_to(o) < main.tree_pos(b).distance_to(o))
	var i: int = l[0]
	var tp: Vector3 = main.tree_pos(i)
	var d: Vector3 = (o - tp).normalized()
	var bei: Vector3 = tp + d * (main.tree_r(i) + 1.2)
	hin.call(bei, atan2(d.x, d.z))
	main.local_player.global_position = bei + d * 6.0 + Vector3(0, 0.3, 0)
	await _warte(3.0)
	var ms_: Node = main.hs.ms
	ms_.los(77, i)
	_pruef(ms_.laeufe.has(77), "Adas Meisterschlag läuft beim Freund")
	var k: Vector3 = bei + d.rotated(Vector3.UP, 1.0) * 4.5 + Vector3(0, 1.8, 0)
	await _bis("sie holt aus", func(): return not ms_.laeufe.has(77) or ms_.laeufe[77].t > 1.9, 20.0)
	await _knips("meister_1", k, bei + Vector3(0, 1.3, 0))
	await _bis("sie schlägt", func(): return not ms_.laeufe.has(77) or ms_.laeufe[77].t >= 3.0, 20.0)
	main.hs.meister_fx(77, i)
	main.fell_tree(i, -d)
	await _knips("meister_2", k, bei + Vector3(0, 1.3, 0))
	await _warte(0.8)
	await _knips("meister_3", k + d * 4.0, bei + Vector3(0, 2.0, 0))
	await _bis("und es ist wieder vorbei", func(): return not ms_.laeufe.has(77), 30.0)


func _gleich(wer: Array, ausdruck: String, soll: Variant, was: String) -> void:
	for g in wer:
		var w = await _sieht(g, ausdruck)
		_pruef(str(w) == str(soll), "%s: %s sieht %s, Host %s" % [was, main._pname(g), w, soll])


func _host() -> void:
	fk = main.funktionen
	fk.orte_alle = true
	main.unlocked_zone = 6
	main.cfg["tut"] = main.tutor.FERTIG
	main.day_time = 0.4
	main.draussen.klima.force = "trocken"
	main.stoerer.aus = true
	main._send_team(0, "")
	if DisplayServer.get_name() != "headless":
		await _bilder()
		return
	_starten("ada", "Ada", 1)
	_starten("ben", "Ben", 2)
	await _bis("Ada und Ben sind da", func(): return _nr("Ada") != 0 and _nr("Ben") != 0 and pid.size() == 2, 240.0)
	if pid.size() < 2:
		return
	await _warte(6.0)
	var ada := _nr("Ada")
	var ben := _nr("Ben")
	await _gleiche_orte(ada)
	# Fallarten
	await _gleich([ada, ben], "baeume()", baeume(), "welcher Baum wie fällt und wo der Wald still wird")
	# ein Platz mit Stümpfen
	var o: Vector3 = fk.stumpf.wegstelle(1, 1.0)
	var nah: Array = main._trees_near(o, 30.0).filter(func(i): return main.t_state[i] == 0 and main.t_zone[i] == 1)
	nah.sort_custom(func(a, b): return main.tree_r(a) * minf(0.9, main.tree_h(a) * 0.12) > main.tree_r(b) * minf(0.9, main.tree_h(b) * 0.12))
	var b0: int = nah[0]
	var bo: Vector3 = main.tree_pos(b0)
	nah.sort_custom(func(a, b): return main.tree_pos(a).distance_to(bo) < main.tree_pos(b).distance_to(bo))
	var gruppe: Array = nah.slice(0, 7)
	main.local_player.global_position = bo + Vector3(4, 0.3, 4)
	await _spaene(ada, nah[12])
	for i in gruppe:
		main._damage_tree(ada, i, 1.0e9, main.tree_pos(i) + Vector3(0, 0, 3))
	await _warte(4.0)
	await _gleich([ada, ben], "stuempfe(%s)" % [gruppe], stuempfe(gruppe), "die Stümpfe")
	# sitzen mit vollem Rucksack
	var voll: int = main.bag_cap(ada)
	main.buffs.get_or_add(ada, {})["monkey"] = 1e9   # sonst klauen zwei Affen ihr in zwei Sekunden zwei Stämme, das gehört zum Spiel
	main._set_carry_list(ada, range(voll).map(func(_k): return [1, 5.0, 1]))
	await _sieht(ada, "main.local_player.set(\"global_position\", %s)" % var_to_str(bo + Vector3(0, 0.3, 3.0)))
	await _warte(2.0)
	_pruef(await _sieht(ben, "fk.stimmung.sack.voll(%d)" % ada) == 1.0, "Ben sieht Adas vollen Rucksack")
	var weg := str(main.get_path_to(fk.stumpfsitz))
	await _tu([ada], weg, "req_sitz", [b0], bo + Vector3(0, 0.3, main.tree_r(b0) + 0.9))
	_pruef(fk.stumpfsitz.sitzt.has(ada), "Ada sitzt: %s" % [fk.stumpfsitz.sitzt])
	await _gleich([ada, ben], "fk.stumpfsitz.sitzt", fk.stumpfsitz.sitzt, "wer sitzt")
	await _warte(1.0)
	var p = main._player(ada)
	_pruef(p.global_position.distance_to(fk.stumpfsitz.ort(fk.stumpfsitz.sitzt[ada]).origin) < 0.3, "Ada sitzt beim Host auf dem Stumpf")
	# Bens Hut fliegt, ein Tier setzt ihn auf, da kommt Cleo
	await _sieht(ben, "main.local_player.set(\"global_position\", %s)" % var_to_str(fk.stumpf.wegstelle(2, 1.0) + Vector3(0, 0.3, 0)))
	await _warte(2.0)
	var hut: Node = fk.hutwind
	_pruef(hut.los(main._player(ben), true), "Bens Hut fliegt weg")
	for k in hut.HOPSER:
		await _warte(1.8)
		await _sieht(ben, "main.local_player.set(\"global_position\", %s)" % var_to_str(hut.st.get("o", Vector3.ZERO) + Vector3(0, 0.3, 0)))
	await _warte(2.0)
	_pruef(int(hut.st.get("hop", -1)) == hut.HOPSER, "der Hut sitzt auf einem Tier: %s" % [hut.st])
	hut.st["t"] = -400.0   # so lange braucht Cleo zum Laden
	await _gleich([ada, ben], "hutlage()", hutlage(), "der Hut")
	main.local_player.global_position = hut.st.o + Vector3(6, 0.3, 2)
	await _warte(1.5)
	var cleo: int = await _dazu("cleo", "Cleo", 3)
	if cleo == 0:
		return
	await _warte(6.0)
	await _gleiche_orte(cleo)
	await _gleich([cleo], "hutlage()", hutlage(), "spät dazu, der Hut")
	await _gleich([cleo], "fk.stumpfsitz.sitzt", fk.stumpfsitz.sitzt, "spät dazu, wer sitzt")
	await _gleich([cleo], "stuempfe(%s)" % [gruppe], stuempfe(gruppe), "spät dazu, die Stümpfe")
	await _gleich([cleo], "main.carry.get(%d, 0)" % ada, voll, "spät dazu, Adas Rucksack")
	await _gleich([cleo], "baeume()", baeume(), "spät dazu, die Fallarten")
	# Ben (sein Hut ist weg) und Ada (sitzt) stürzen ab
	for g in [ada, ben]:
		OS.kill(pid[g])
	await _bis("Host merkt beide Abstürze", func(): return main._player(ada) == null and main._player(ben) == null, ABSTURZ_S + 5.0)
	await _warte(1.0)
	_pruef(hut.st.is_empty() and fk.stumpfsitz.sitzt.is_empty(), "Hut und Sitzplatz sind frei")
	await _gleich([cleo], "[fk.hutwind.st, fk.stumpfsitz.sitzt]", [{}, {}], "nach dem Absturz")
	await _haken(cleo, b0, gruppe)
	await _regen(cleo)
	await _schlafen(cleo)
	await _uhr(cleo)
	weiter.rpc("weg")


func _spaene(wer: int, baum: int) -> void:
	await _sieht(wer, "hacke(%d)" % baum)
	await _bis("Ada hackt auch beim Host", func(): return main._player(wer).chopping, 10.0)
	await _sieht(wer, "main.local_player.remove_meta(\"autochop\")")
	await _warte(1.0)
	_pruef(not main._player(wer).chopping, "und hört beim Host auch wieder auf")


## Cleo zieht, der Host steht daneben. Beim zweiten Mal ist sie mitten im Zug weg (am Ende, in _uhr)
func _haken(cleo: int, b0: int, gruppe: Array) -> void:
	var bo: Vector3 = main.tree_pos(b0)
	main._set_carry_list(cleo, [])
	main.local_player.global_position = bo + Vector3(-3.0, 0.3, 0)
	for k in 30:
		main._server_spawn_drop(bo + Vector3(2.0 + 0.1 * k, 0.3, 2.0), "holz", 1.0, 1)
	await _warte(0.5)
	var lager: int = main.wood_store
	los.rpc_id(cleo, str(main.get_path_to(fk.stumpf)), "req_haken", [b0], bo + Vector3(0, 0.3, main.tree_r(b0) + 1.2))
	await _bis("Cleos Haken greift beim Host", func(): return main.t_state[b0] == 3 or fk.stumpf.zieht.has(cleo), 5.0)
	await _warte(4.0)
	_pruef(stuempfe(gruppe).count(3) >= 3, "die Stümpfe sind draußen: %s" % [stuempfe(gruppe)])
	_pruef(int(main.carry.get(cleo, 0)) == main.bag_cap(cleo), "Cleos Rucksack ist voll: %d, Lager +%d" % [main.carry.get(cleo, 0), main.wood_store - lager])
	await _gleich([cleo], "stuempfe(%s)" % [gruppe], stuempfe(gruppe), "nach dem Haken, die Stümpfe")
	await _gleich([cleo], "[main.carry.get(ich, 0), main.wood_store, main.drops.size()]", [main.carry.get(cleo, 0), main.wood_store, main.drops.size()], "nach dem Haken, Rucksack, Lager und Boden")


func _regen(cleo: int) -> void:
	var g: Node = fk.stimmung.guss
	var heim: Vector3 = g.LP.MITTE
	main.local_player.global_position = heim + Vector3(260, 0.3, 0)
	main.set_event.rpc("regen", 90.0)
	await _warte(1.5)
	await _gleich([cleo], "regen()", regen(), "Regen, Nummer, Türen und Tanzplatz")
	main.set_event.rpc("", 0.0)


## Zu dritt ins Bett, Ada verschwindet im Schlaf. Dann schlafen die anderen zwei weiter, und es wird Morgen
func _schlafen(cleo: int) -> void:
	var ada: int = await _dazu("ada", "Ada", 1)
	if ada == 0:
		return
	await _warte(4.0)
	var s: Node = fk.schlafplatz
	main.day_time = 0.9
	main.sync_time.rpc(main.day_time, main.zeit())
	var tage: int = main.draussen.klima.tage()
	s.node.visible = true
	main.grossmomente.daten()["bett"] = 9   # heute wacht keiner als Affe auf
	var weg := str(main.get_path_to(s))
	await _gleich([cleo, ada], "morgen()", morgen(), "wer wie aufwacht")
	await _tu([ada], weg, "req_liegen", [true], s.wo(Vector3(0, 0.3, -3.2)))
	await _gleich([cleo], "fk.schlafplatz.liege", s.liege, "wer liegt")
	_pruef(s.liege.has(ada), "Ada schläft")
	main.tutor.setze(main.tutor.basis)   # Lumi hat gerade einen Tipp offen: früher blieb die Nacht dann stehen
	_pruef(not s.laeuft(), "beim Host ist ein Tipp offen")
	OS.kill(pid[ada])
	await _tu([cleo, 1], weg, "req_liegen", [true], s.wo(Vector3(0, 0.3, -3.2)))
	_pruef(s.liege.has(1) and s.liege.has(cleo), "Host und Cleo liegen: %s" % [s.liege])
	await _bis("die Nacht rauscht vorbei, obwohl Ada im Schlaf verschwunden ist", func(): return not s.rausch.is_empty(), ABSTURZ_S + 10.0)
	print("RUHEZWEI Lumi beim Host: Schritt %d von %d, läuft %s, alle im Bett seit %.1f s" % [main.tutor.schritt(), main.tutor.n(), s.laeuft(), s.ruhig_s])
	var nr: int = s.rausch.get("nr", -1)
	_pruef(await _sieht(cleo, "fk.schlafplatz.rausch.get(\"nr\", -2)") == nr, "derselbe Morgen bei beiden: %d" % nr)
	await _bis("Morgen", func(): return s.rausch.is_empty(), 15.0)
	await _warte(2.0)
	var z = await _sieht(cleo, "[main.day_time, main.draussen.klima.tage(), fk.schlafplatz.liege.size()]")
	_pruef(z is Array and absf(z[0] - main.day_time) < 0.01 and z.slice(1) == [tage + 1, 0] and main.draussen.klima.tage() == tage + 1 and s.liege.is_empty(), "beide sind wach, derselbe Tag und dieselbe Uhr: %s, Host %.3f Tag %d" % [z, main.day_time, main.draussen.klima.tage()])


## Die Ereignis-Uhr geht nur beim Host, und der Stand kommt bei Cleo an. Danach verschwindet sie mitten im Haken-Zug
func _uhr(cleo: int) -> void:
	var e: RefCounted = main.ereignisse
	e.frei = false
	await _sieht(cleo, "main.ereignisse.set(\"frei\", false)")
	e.stand()["t"] = 0.0
	e._lauf(e.SAMMELN + 1.0)
	e.fragt.clear()
	_pruef(await _sieht(cleo, "main.ereignisse.darf(\"probe:gast\")") == false, "ein Gast startet kein Ereignis")
	_pruef(e.darf("probe:host"), "der Host darf")
	await _warte(1.0)
	await _gleich([cleo], "main.ereignisse.heute(\"probe:host\")", true, "das Ereignis von heute")
	await _gleich([cleo], "str(main.prog.ereignisse.n)", str(main.prog.ereignisse.n), "die Liste der Ereignisse")
	e.frei = true
	var nah: Array = main._trees_near(main.local_player.global_position, 60.0).filter(func(i): return main.t_state[i] == 0 and main.t_zone[i] >= 1 and main.t_zone[i] <= 6)
	var i: int = nah[0]
	main._damage_tree(1, i, 1.0e9, main.tree_pos(i) + Vector3(0, 0, 3))
	await _warte(3.0)
	los.rpc_id(cleo, str(main.get_path_to(fk.stumpf)), "req_haken", [i], main.tree_pos(i) + Vector3(main.tree_r(i) + 1.2, 0.3, 0))
	await _warte(1.3)
	multiplayer.multiplayer_peer.disconnect_peer(cleo)
	OS.kill(pid[cleo])
	await _warte(4.0)
	_pruef(main.t_state[i] == 3 and fk.stumpf.zieht.is_empty(), "Cleo geht mitten im Zug, der Stumpf kommt trotzdem heraus (%d)" % main.t_state[i])
