extends "res://sonder_zweit.gd"
## Update 223 zu zweit: --host --port=7000 --seltenzwei. Ada sieht mit: der Bossbaum in einer alten Zone, die Jagd nach dem Hut, der Wurzelhaken,
## das Sitzen auf dem Stumpf. Ohne --headless bekommt auch sie ein Fenster, und beide machen Bilder (snap_ich_*, snap_ada_*).
## posen(): --shot --seltenbilder: Plätze, an denen heute nichts steht.

var mit_bild := DisplayServer.get_name() != "headless"


func _init() -> void:
	lauf = "seltenzwei"


func _ready() -> void:
	licht(false)
	super()


## Mit Bild braucht Ada fürs erste Bild länger als die 10 s, nach denen das Beitreten aufgibt
func _process(d: float) -> void:
	super(d)
	if rolle > 0 and not main.in_game:
		main.join_token += 1


## Zwei Fenster auf einem Rechner ohne Grafikkarte: gezeichnet wird nur kurz vor den Bildern
func licht(an: bool) -> bool:
	main.get_viewport().disable_3d = mit_bild and not an
	if an and main.sun:
		main.sun.shadow_enabled = false
	return an


func _licht(gast: int, an: bool) -> void:
	if mit_bild:
		licht(an)
		await _sieht(gast, "licht(%s)" % an)
		await _warte(6.0 if an else 0.0)


func _starten(geraet: String, ich: String, r: int) -> void:
	if not mit_bild:
		super(geraet, ich, r)
		return
	var war := OS.get_environment("XDG_DATA_HOME")
	OS.set_environment("XDG_DATA_HOME", OS.get_user_data_dir().path_join(lauf + "_" + geraet))
	OS.create_process(OS.get_executable_path(), ["--rendering-driver", "opengl3", "--resolution", "960x540", "--path", ".", "--", "--" + lauf, "--rolle=%d" % r, "--ich=" + ich, "--deutsch", "--join=127.0.0.1", "--port=%d" % main.PORT])
	OS.set_environment("XDG_DATA_HOME", war)


func _gast() -> void:
	main.cfg.filme = false
	main.cfg.tut = 99
	await _bis("darf gehen", func(): return schritt == "weg", 1500.0)


## Was dieser Spieler gerade sieht
func knips(pfad: String) -> bool:
	return main.get_viewport().get_texture().get_image().save_png(pfad) == OK


func _foto(gast: int, name_: String) -> void:
	if not mit_bild:
		return
	knips(OS.get_user_data_dir().path_join("snap_ich_%s.png" % name_))
	await _sieht(gast, "knips(%s)" % var_to_str(OS.get_user_data_dir().path_join("snap_ada_%s.png" % name_)))


## Ada steht bei o und schaut nach hin
func _stell(gast: int, o: Vector3, hin: Vector3, neig := -0.1) -> void:
	await _sieht(gast, "main._pose(%s, %s, %f)" % [var_to_str(o), var_to_str(hin), neig])


func _ruhig() -> void:
	main.unlocked_zone = 9
	main.prog["anfang"] = {"da": [main.my_name, "Ada"], "offen": false}
	main.day_time = 0.42
	main.world_event = ""
	main.cfg.filme = false
	main.cfg.tut = 99
	main.draussen.klima.force = "trocken"
	main.money = 0.0
	main._send_team(0, "")


func _host() -> void:
	fk = main.funktionen
	_ruhig()
	fk.stumpf.ruhe = true   # sonst wachsen die Stümpfe nach, bevor der Haken kommt
	_starten("ada", "Ada", 1)
	await _bis("Ada ist da", func(): return _nr("Ada") != 0, 400.0)
	var ada := _nr("Ada")
	if ada == 0:
		return
	await _warte(6.0)
	for k in 20:
		if await _sieht(ada, "main.anfang.phase") == "figur":
			await _sieht(ada, "main.anfang.set(\"nur_figur\", true)")
			await _sieht(ada, "main.anfang._figur_zu()")
			break
		await _warte(1.0)
	await _boss(ada)
	await _hut(ada)
	await _haken(ada)
	await _sitzen(ada)
	weiter.rpc_id(ada, "weg")
	await _bis("wer geht, steht auch vom Stumpf auf", func(): return main.players_node.get_child_count() == 1 and fk.stumpfsitz.sitzt.size() == 1, 40.0)


## Der Platz wird auf dem normalen Weg gesucht, und der Baum kommt auf dem normalen Weg
func _boss(ada: int) -> void:
	main.boss_acc = 9999.0
	for k in main.specials.keys().filter(func(k): return main.specials[k].type == "boss"):  # der von eben zählt nicht
		main.remove_special.rpc(k)
	main.boss_will_alt = true
	main.boss_alt = Vector3.INF
	await _bis("ein Platz in einer alten Zone findet sich", func(): return main.boss_alt != Vector3.INF, 240.0)
	var o: Vector3 = main.boss_alt
	if o == Vector3.INF:
		return
	var zum_camp: Vector3 = (main._flat(main.CENTER) - o).normalized()
	main.set_tree_states.rpc(PackedInt32Array(main._trees_near(o + zum_camp * 11.0, 8.0)), 2)   # freie Sicht fürs Bild
	main._pose(o + zum_camp * 15.0 + Vector3(0, 0.3, 0), o, 0.12)
	await _stell(ada, o + zum_camp.rotated(Vector3.UP, 0.6) * 14.0 + Vector3(0, 0.3, 0), o, 0.2)
	await _warte(8.0)
	main.day_time = 0.42
	await _licht(ada, true)
	await _foto(ada, "boss_0")
	main.boss_acc = 0.0
	await _bis("er wacht auf", func(): return main.specials.values().any(func(s): return s.type == "boss"), 10.0)
	await _foto(ada, "boss_1")
	await _warte(0.4)
	await _foto(ada, "boss_2")
	await _warte(1.5)
	await _foto(ada, "boss_3")
	await _licht(ada, false)
	var id: int = main.specials.keys().filter(func(k): return main.specials[k].type == "boss").front()
	var s: Dictionary = main.specials[id]
	_pruef(int(s.zone) <= 6 and int(s.wert) == 8, "alte Zone %s, wertvoll wie Zone %s" % [s.zone, s.get("wert")])
	var g = await _sieht(ada, "[main.specials.has(%d), str(main.messages)]" % id)
	_pruef(g is Array and g[0] and ("alten Zone" in g[1] or "old zone" in g[1]), "Ada sieht ihn und liest: %s" % [g])
	_pruef(str(main.messages).contains("alten Zone") or str(main.messages).contains("old zone"), "ich lese: %s" % [main.messages.map(func(m): return m[0])])
	var geld: float = main.money
	main._damage_special(ada, id, s.max * 100.0)
	_pruef(not main.specials.has(id) and main.money - geld >= main.zone_value(8) * 79.0, "gefällt, Lohn %s (Zone 8: %s, hier wären es %s)" % [main.money - geld, main.zone_value(8) * 80.0, main.zone_value(int(s.zone)) * 80.0])
	await _warte(1.0)
	g = await _sieht(ada, "[main.specials.has(%d), main.money]" % id)
	_pruef(g is Array and not g[0] and absf(g[1] - main.money) < 1.0, "bei Ada ist er auch weg, das Geld stimmt: %s" % [g])
	_pruef(main.boss_acc > 800.0, "der nächste kommt erst in %.0f Minuten" % [main.boss_acc / 60.0])
	await _warte(6.0)


## Im Sturm, über die Ereignis-Uhr: wie im Spiel
func _hut(ada: int) -> void:
	var p: Node = main.local_player
	var hw: Node = fk.hutwind
	var o: Vector3 = hw.wegstelle(2, 1.0)
	main._pose(o + Vector3(0, 0.2, 0), o + Vector3.RIGHT * 5.0, -0.1)
	await _stell(ada, o + Vector3(0, 0.2, 5.0), o, -0.1)
	await _warte(5.0)
	await _licht(ada, true)
	var uhr: RefCounted = main.ereignisse
	uhr.frei = false
	uhr.stand()["t"] = 0.0
	uhr.offen_s = 60.0
	main.draussen.klima.force = "regen"
	fk.wetterwette.daten()["heute"] = "regen"
	main.day_time = fposmod((0.1 - main.draussen.klima.tage() * 0.37) / 3.0, 1.0 / 3.0) + 1.0 / 3.0
	fk.waldregie.sturm_t = 2.0
	var t := 120.0
	var wind_ := 0.0
	while hw.st.is_empty() and t > 0.0:
		await _warte(0.1)
		t -= 0.1
		fk.waldregie.sturm_t = minf(fk.waldregie.sturm_t, 3.0)
		main.world_event = ""
		main.tutor.hinweis = -1
		if hw.st.is_empty():
			uhr.stand()["t"] = 0.0   # kommt ihm der Gnom zuvor, ist gleich wieder Platz
		wind_ = maxf(wind_, main.unwetter.ziel()[1])
	_pruef(not hw.st.is_empty(), "im Sturm klaut der Wind einen Hut (Wind %.1f, Uhr %s, stört %s %s)" % [wind_, uhr.stand(), fk.waldregie.stoert(), [main.world_event, main.grossmomente.belegt(), main.tutor.fertig(), fk.im_lied(), fk.riesenspecht.t, fk.wanderer.da(), fk.waldregie.st, fk.ringnacht.has_method("laeuft") and fk.ringnacht.laeuft()]])
	uhr.frei = true
	if hw.st.is_empty():
		hw.los(p, false)
	await _foto(ada, "hut_1")
	_pruef(float(uhr.stand().t) > 500.0, "danach ist erst einmal Ruhe: %s s" % [uhr.stand().t])
	var s := int(hw.st.s)
	var faenger := 1 if s == ada else ada
	hw.st.tier = ""
	for k in 3:
		await _warte(1.6)
		if hw.st.is_empty():
			break
		var z = await _sieht(ada, "[fk.hutwind.st.o, int(fk.hutwind.st.hop), fk.hutwind.ohne_hut(%d)]" % s)
		_pruef(z is Array and z[2] and z[1] == int(hw.st.hop) and z[0].distance_to(hw.st.o) < 0.1, "Ada sieht denselben Hut, der Kopf ist nackt: %s" % [z])
		await _stell(ada, hw.st.o + Vector3(0, 0.2, 4.6), hw.st.o, -0.25)
		main._pose(p.position, hw.st.o, -0.15)
		await _warte(0.5)
		await _foto(ada, "hut_hop%d" % k)
		if faenger == 1:
			p.global_position = hw.st.o + Vector3(0.5, 0.2, 0)
		else:
			await _sieht(ada, "main.local_player.set(\"global_position\", %s)" % var_to_str(hw.st.o + Vector3(0.5, 0.2, 0)))
	await _bis("der andere fängt den Hut", func(): return hw.st.is_empty())
	await _foto(ada, "hut_zurueck")
	var leer = await _sieht(ada, "fk.hutwind.st.is_empty()")
	_pruef(leer == true, "bei Ada ist die Jagd auch vorbei")
	_ruhig()
	# Adas Hut, ein Tier setzt ihn auf, sie verhandelt
	o = hw.wegstelle(3, 1.0)
	main._pose(o + Vector3(0, 0.2, 0), o + Vector3.RIGHT * 5.0, -0.1)
	await _stell(ada, o + Vector3(1.5, 0.2, 0), o, -0.1)
	await _warte(4.0)
	main._set_carry_list(ada, [[1, 5.0, 1], [1, 5.0, 1]])
	_pruef(hw.los(main._player(ada), true), "Adas Hut fliegt")
	for k in 2:
		await _warte(1.6)
		await _sieht(ada, "main.local_player.set(\"global_position\", %s)" % var_to_str(hw.st.o + Vector3(1.0, 0.2, 0)))
		await _warte(0.5)
	await _warte(1.4)
	await _stell(ada, hw.st.o + Vector3(0, 0.2, 2.6), hw.st.o, -0.1)
	main._pose(hw.st.o + Vector3(2.4, 0.2, 2.0), hw.st.o, -0.1)
	await _warte(2.0)
	for k in 5:
		await _tu([ada], str(main.get_path_to(hw)), "req_rede")
		if k in [0, 3]:
			await _foto(ada, "hut_rede%d" % k)
	await _licht(ada, false)
	_pruef(hw.st.is_empty() and int(main.carry.get(ada, 0)) == 1, "Ada handelt ihn für einen Stamm zurück: %s, %d Holz" % [hw.st, int(main.carry.get(ada, 0))])


## Eine Lichtung voller Stümpfe: {mitte, die Stümpfe, der weiteste Ort}
func _stuempfe(z: int) -> Array:
	var q := lerpf(main.ZR[z - 1], main.ZR[z], 0.45)
	var o: Vector3 = main._at_q(main.trail_angle(1, q), q)
	var b: Array = main._trees_near(o, 45.0)
	var n := {}   # einmal zählen: beim Sortieren stand der Host so lange still, dass er Ada hinauswarf
	for i in b:
		n[i] = main._trees_near(main.tree_pos(i), 10.0).size()
	b = b.filter(func(i): return n[i] < 25)
	b.sort_custom(func(a, c): return n[a] > n[c])
	return [b[0], main._trees_near(main.tree_pos(b[0]), 14.0)]


func _haken(ada: int) -> void:
	main.stoerer.aus = true       # Tukan, Waschbär und Ferkel nehmen auch Stämme
	main.stoerer.alle.clear()
	for wer in [1, ada]:  # erst ich und Ada hilft, dann Ada allein
		var l := _stuempfe(2 if wer == 1 else 3)
		var i: int = l[0]
		var o: Vector3 = main.tree_pos(i)
		main.set_tree_states.rpc(PackedInt32Array(l[1]), 1)
		main.wood_store = 0
		for p in [1, ada]:
			main._set_carry_list(p, [])
			main.klau_zeit[p] = float(main.prog.get("spielzeit", 0.0)) + 60.0   # kein Affe klaut hier mit (_gerade_beklaut gilt nur bis NEU_RUHE voraus)
		for k in 14:
			main._server_spawn_drop(o + Vector3(2.0 + 0.4 * (k % 5), 0.3, 0.5 * (k / 5)), "holz", 10.0, 2)
		var neben: Vector3 = o + Vector3(0, 0.2, main.tree_r(i) + 1.0)
		if wer == 1:
			main._pose(neben, o, -0.5)
			await _stell(ada, o + Vector3(1.5, 0.2, 3.6), o, -0.25)
		else:
			main._pose(o + Vector3(-9.0, 0.2, 9.0), o, -0.15)
			await _stell(ada, neben, o, -0.5)
		await _warte(5.0)
		await _licht(ada, true)
		var weit := 12.0 if wer == 1 else 9.0
		var nah: Array = l[1].filter(func(k): return main.tree_pos(k).distance_to(o) < weit - 0.1)
		var fern: Array = l[1].filter(func(k): return main.tree_pos(k).distance_to(o) > weit + 0.1)
		var vorher: int = main.drops.values().filter(func(d): return d.type == "holz" and main._flat(d.node.global_position).distance_to(o) < weit).size() + int(main.carry.get(1, 0)) + int(main.carry.get(ada, 0)) + main.wood_store   # Affen holen sich manchmal welche
		if wer == 1:
			fk.stumpf.req_haken(i)
		else:
			los.rpc_id(ada, str(main.get_path_to(fk.stumpf)), "req_haken", [i], Vector3.INF)
		await _warte(0.75)
		await _foto(ada, "haken%d_zug" % (1 if wer == 1 else 2))
		await _warte(0.5)
		await _foto(ada, "haken%d_raus" % (1 if wer == 1 else 2))
		await _warte(1.6)
		await _foto(ada, "haken%d_buendel" % (1 if wer == 1 else 2))
		await _licht(ada, false)
		await _warte(2.5)
		var was: String = "zu zweit 12 m" if wer == 1 else "Ada allein 9 m"
		_pruef(nah.all(func(k): return main.t_state[k] == 3) and fern.all(func(k): return main.t_state[k] != 3), "%s: %d Stümpfe weg, %d weiter draußen bleiben" % [was, nah.size(), fern.size()])
		var z = await _sieht(ada, "[main.drops.size(), main.carry.get(ich, 0), main.wood_store]")
		if not z is Array:
			_pruef(false, "Ada antwortet: %s" % z)
			continue
		var bei_ada = await _sieht(ada, "[" + ", ".join(nah.map(func(k): return "main.t_state[%d]" % k)) + "]")
		_pruef(bei_ada is Array and bei_ada.all(func(x): return x == 3), "bei Ada sind dieselben Stümpfe weg: %s" % [bei_ada])
		var liegt: int = main.drops.values().filter(func(d): return d.type == "holz" and main._flat(d.node.global_position).distance_to(o) < weit).size()
		var ich_hab := int(main.carry.get(1, 0))
		var ada_hat := int(main.carry.get(ada, 0))
		_pruef(ich_hab + ada_hat + main.wood_store == vorher and liegt == 0 and z[1] == ada_hat and z[2] == main.wood_store, "alle %d Stämme sind da: ich %d, Ada %d, Lager %d (Ada sieht %s, %d liegen noch)" % [vorher, ich_hab, ada_hat, main.wood_store, z, liegt])
		main.set_tree_states.rpc(PackedInt32Array(l[1]), 0)


func _sitzen(ada: int) -> void:
	var q := lerpf(main.ZR[1], main.ZR[2], 0.45)
	var b: Array = main._trees_near(main._at_q(main.trail_angle(2, q), q), 45.0)
	b.sort_custom(func(a, c): return main.tree_r(a) > main.tree_r(c))
	var i: int = b[0]
	var o: Vector3 = main.tree_pos(i)
	main.set_tree_states.rpc(PackedInt32Array(main._trees_near(o, 6.0)), 2)
	main.set_tree_states.rpc(PackedInt32Array([i]), 1)
	var r: float = main.tree_r(i) + 0.9
	for p in [1, ada]:
		main._set_carry_list(p, [[1, 5.0, 1], [1, 5.0, 1], [1, 5.0, 1]])
	main._pose(o + Vector3(r, 0.2, 0), o, -0.3)
	await _stell(ada, o + Vector3(0, 0.2, r), o, -0.3)
	await _warte(4.0)
	await _licht(ada, true)
	var pf := str(main.get_path_to(fk.stumpfsitz))
	fk.stumpfsitz.req_sitz(i)
	await _warte(1.5)
	await _foto(ada, "sitz_ich")
	await _tu([ada], pf, "req_sitz", [i])
	await _warte(1.0)
	var z = await _sieht(ada, "[fk.stumpfsitz.sitzt.size(), main.local_player.global_position, main._player(1).global_position]")
	_pruef(z is Array and z[0] == 2 and fk.stumpfsitz.sitzt.size() == 2, "zwei auf einem dicken Stumpf: %s" % [z])
	if z is Array:
		_pruef(z[1].distance_to(fk.stumpfsitz.ort(fk.stumpfsitz.sitzt[ada]).origin) < 0.3 and z[2].distance_to(main.local_player.global_position) < 0.3, "beide sitzen bei Ada am selben Platz wie bei mir")
	if mit_bild:
		fk.stumpfsitz.aussen(o + Vector3(3.6, 1.9, 3.6), o + Vector3(0, 0.7, 0))
		await _sieht(ada, "fk.stumpfsitz.aussen(%s, %s)" % [var_to_str(o + Vector3(4.0, 1.6, 1.0)), var_to_str(o + Vector3(0, 0.7, 0))])
		await _warte(1.5)
		await _foto(ada, "sitz_beide")
		await _licht(ada, false)
	main._set_carry_list(ada, [])
	main.set_tree_states.rpc(PackedInt32Array([i]), 3)
	await _warte(1.0)
	z = await _sieht(ada, "[fk.stumpfsitz.sitzt.size(), fk.stumpfsitz.bild.size()]")
	_pruef(z == [0, 0] and fk.stumpfsitz.sitzt.is_empty() and fk.stumpfsitz.bild.is_empty(), "ohne Stumpf steht jeder auf, nichts bleibt liegen: %s" % [z])
	main.set_tree_states.rpc(PackedInt32Array([i]), 1)
	main.local_player.global_position = o + Vector3(r, 0.2, 0)
	await _tu([ada], pf, "req_sitz", [i], o + Vector3(0, 0.2, r))
	fk.stumpfsitz.req_sitz(i)
	_pruef(fk.stumpfsitz.sitzt.size() == 2, "und wieder hinsetzen geht")


# ---------------------------------------------------------------- Bilder: hier steht heute nichts

static func posen(m: Node) -> void:
	var e: Node = m.draussen.ecken
	var v: Node = m.draussen.verborgen
	m.cfg.filme = false
	m.fundplan.frei = false
	m.unlocked_zone = 25
	m.draussen.neu.daten()["t"] = 99999.0
	if e._saat != 160:
		m.prog["eck"] = {"s": 160}
		e.daten()["n"] = e.neue_plaetze(160, 1)
		e.aufstellen(160)
	var l := []
	for z in [2, 4, 8, 13]:
		for i in range((z - 1) * e.JE_ZONE, z * e.JE_ZONE):
			if not e.steht(i):
				l.append(["ecke_%s" % e.dinge[i].art, e.plaetze()[i].p, e.R])
				break
	for i in [0, 3, 6, 9]:
		if i < v.GANG and not v.steht(i):
			l.append(["verb_%d" % i, v.ort(i).p, float(v.ORTE[i][3])])
	for f in m.funktionen.module:
		if f.has_method("liegt_heute") and not f.liegt_heute() and int(f.wild) in [1, 3, 6, 11, 16, 20]:
			l.append(["fern_" + f.art, f, f.radius])
	for p in l.map(func(q): return q + [false]) + [l[0] + [true], l[-1] + [true]]:
		for nah in [false, true]:
			m.shot_posen.append(["leer_%s%s%s" % [p[0], "_da" if p[3] else "", "_nah" if nah else ""], func():
				m.day_time = 0.45
				m.world_event = ""
				m.draussen.klima.force = "trocken"
				m.fundplan.frei = p[3]
				if not p[3]:
					m.fundplan.halt.clear()
				if p[1] is Node:
					for k in 300:  # der Host sucht den Platz erst noch
						if p[1].node.visible:
							break
						await m.get_tree().create_timer(0.2).timeout
				var o: Vector3 = m._flat(p[1].node.position if p[1] is Node else p[1])
				var hin: Vector3 = (m._flat(m.CENTER) - o).normalized()
				m._pose(o + hin * (float(p[2]) + 2.0) + Vector3(0, 0.3, 0), o, -0.15)
				m.zonen.sofort(o)
				await m.get_tree().create_timer(2.0 if nah else 7.0).timeout
				if nah:
					m._pose(o + hin * (float(p[2]) + 2.0) + Vector3(0, 0.3, 0), o, -0.15)
				else:
					m.funktionen.hutwind.aussen(o + hin * (float(p[2]) + 3.0) + Vector3(0, 9.0, 0), o)
				var n := [0, 0]
				for mi in m.plants_root.get_children():
					if mi is MultiMeshInstance3D and mi.multimesh:
						for k in mi.multimesh.instance_count:
							var ab: float = m._flat(mi.global_transform * mi.multimesh.get_instance_transform(k).origin).distance_to(o)
							if ab < float(p[2]):
								n[0] += 1
							elif ab < float(p[2]) + 10.0:
								n[1] += 1
				var innen := PI * pow(p[2], 2.0)
				print("LEERPLATZ %s %s innen %.1f, ringsum %.1f Pflanzen je 100 m2" % [p[0], "da" if p[3] else "leer", n[0] * 100.0 / innen, n[1] * 100.0 / (PI * pow(float(p[2]) + 10.0, 2.0) - innen)])])
