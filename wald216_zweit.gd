extends Node
## Update 216, zu viert: --host --port=7216 --waldvier startet nach dem Aufbau drei weitere Spiele, die beitreten (Vorlage wald_zweit.gd). Jeder Gast
## benutzt andere neue Sachen im Wald, danach müssen alle vier denselben Stand haben (WALDVIER ...).

const FERNS := ["fern_telefon", "fern_maulwurf", "fern_windrad", "fern_hecken", "fern_brief", "fern_klettern", "fern_froesche", "fern_loch", "fern_treibsand", "fern_krimi", "fern_pilzlift"]

var main: Node
var fk: Node
var rolle := 0                 # 0 = Host, 1 bis 3 = Gast
var fehler := []
var fertig := 0
var gleich := 0


func _ready() -> void:
	name = "WaldVier"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rolle="):
			rolle = int(a.get_slice("=", 1))
	_lauf.call_deferred()


func _warte(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pruef(gut: bool, was: String) -> void:
	print("WALDVIER %d %s %s" % [rolle, "ok  " if gut else "FEHLT", was])
	if not gut:
		fehler.append("%d: %s" % [rolle, was])


func _hin(p: Vector3) -> void:
	main.local_player.global_position = p + Vector3(0, 0.3, 0)
	main.local_player.velocity = Vector3.ZERO


func _stand() -> String:
	return JSON.stringify([main.prog.get("fern", {}), main.prog.get("wald216", {})], "", true)


@rpc("any_peer", "reliable")
func gast_fertig(f: Array) -> void:
	fehler.append_array(f)
	fertig += 1


@rpc("authority", "reliable")
func vergleich(s: String) -> void:
	var gut := s == _stand()
	_pruef(gut, "gleicher Stand wie der Host")
	if not gut:
		print("HOST ", s, "\nICH  ", _stand())
	verglichen.rpc_id(1, gut)


@rpc("any_peer", "reliable")
func verglichen(gut: bool) -> void:
	gleich += 1
	if not gut:
		fehler.append("ein Gast hat einen anderen Stand")


func _lauf() -> void:
	while main.local_player == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		await _warte(1.0)
	await _warte(4.0)
	fk = main.funktionen
	if rolle > 0:
		await call("_gast%d" % rolle)
		gast_fertig.rpc_id(1, fehler)
		await _warte(240.0)
		get_tree().quit()
		return
	main.unlocked_zone = 13
	main.cfg["tut"] = main.tutor.FERTIG   # in einer frischen Welt läuft sonst noch die Anleitung, bis dahin stehen keine Stempelpulte
	main.prog.erase("fern")
	main.prog.erase("wald216")
	for i in 120:
		if FERNS.all(func(o): return fk.get(o).node.visible):
			break
		await _warte(0.5)
	_pruef(FERNS.all(func(o): return fk.get(o).node.visible), "alle Orte stehen")
	fk.fern_klettern.headless = false   # ohne Bild baut sonst niemand den Baum, und man fällt durch
	var kb: Node = await _an("fern_klettern", Vector3(0, 0, -3.5))
	for i in kb.STUFEN:            # wirklich hinauf, Brett für Brett: wer durchfällt, steht danach unten
		_hin(kb.wo(kb.ecke(i)))
		await _warte(0.6)
		if absf(kb.ich_hier().y - kb.ecke(i).y) > 0.5:
			_pruef(false, "Brett %d trägt nicht (%s)" % [i, kb.ich_hier()])
	_hin(kb.wo(kb.NEST))
	await _warte(1.5)
	_pruef(kb.ich_hier().y > 9.5, "das Riesennest trägt (%s)" % kb.ich_hier())
	fk.fern_pilzlift.headless = false
	var pl: Node = await _an("fern_pilzlift", Vector3(0, 0, -5.0))
	_hin(pl.wo(pl.LIFT))
	await _warte(12.5)
	_pruef(pl.ich_hier().y > 11.0, "der Pilz-Aufzug bringt mich hoch (%s)" % pl.ich_hier())
	_hin(pl.wo(pl.BALKON))
	await _warte(1.5)
	_pruef(pl.ich_hier().y > 11.0, "der Balkon trägt (%s)" % pl.ich_hier())
	var o: Vector3 = fk.stumpf.wegstelle(2)
	main.set_tree_states(PackedInt32Array([main._trees_near(o, 40.0)[0]]), 1)
	fk.stumpf.ruhe = true          # sonst wächst er dem Gast vor der Nase nach
	var war := OS.get_environment("XDG_DATA_HOME")
	for r in [1, 2, 3]:            # jeder Gast mit eigenem Speicher-Ordner, sonst hält der Host sie für denselben Spieler
		OS.set_environment("XDG_DATA_HOME", OS.get_user_data_dir().path_join("waldvier_%d" % r))
		OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=%d" % main.PORT, "--waldvier", "--rolle=%d" % r])
	if war == "":
		OS.unset_environment("XDG_DATA_HOME")
	else:
		OS.set_environment("XDG_DATA_HOME", war)
	var t := 0.0
	while fertig < 3 and t < 420.0:
		for p in main.players_node.get_children():
			if p.peer_id != 1 and int(main.inv.get(p.peer_id, {}).get("karte", 0)) == 0 and not has_meta("k%d" % p.peer_id):
				set_meta("k%d" % p.peer_id, true)
				main._give(p.peer_id, "karte", 1)
		await _warte(0.5)
		t += 0.5
	_pruef(fertig == 3, "alle drei Gäste sind fertig (%d)" % fertig)
	_pruef(main.players_node.get_child_count() == 4, "vier Spieler")
	var sch: Node = fk.wanderer
	_hin(sch.wegstelle(2))
	sch._abbau()
	_pruef(sch.komm(main.local_player, "rolf"), "ein Wanderer kommt")
	await _warte(3.0)
	for i in 3:
		vergleich.rpc(_stand())
		await _warte(4.0)
		if gleich >= 3:
			break
	_pruef(gleich >= 3, "alle haben verglichen (%d)" % gleich)
	print("WALDVIER ENDE %s" % ("OK" if fehler.is_empty() else "FAIL %s" % [fehler]))
	get_tree().quit()


func _an(o: String, p := Vector3.ZERO) -> Node:
	var m: Node = fk.get(o)
	for i in 60:
		if m.node.visible:
			break
		await _warte(0.5)
	_hin(m.wo(p))
	await _warte(1.2)
	return m


func _gast1() -> void:
	var m: Node = await _an("fern_telefon", Vector3(0, 0, -3.0))
	m.will(0)
	await _warte(1.0)
	_pruef(m.x("n") == 1, "Wurzel-Telefon: ein Gespräch")
	m = await _an("fern_hecken", Vector3(-3.5, 0, -2.0))
	for i in 4:
		m.will(0)
		await _warte(0.5)
	_pruef(m.c(0) == 4 and m.x("n") == 1, "Hecke geschnitten (%d)" % m.c(0))
	m = await _an("fern_loch", Vector3(0, 0, -2.0))
	m.will(0)
	await _warte(3.0)
	_pruef(m.drinnen(main.local_player.global_position) and m.raum != null, "in der Socken-Höhle")
	for k in 5:
		m.req_innen.rpc_id(1, k)
		await _warte(0.4)
	_pruef(m.geschafft() and m.x("n") == 1, "fünf Socken gefangen")
	m.raus()
	await _warte(2.5)
	_pruef(not m.drinnen(main.local_player.global_position) and m.raum == null, "wieder draußen")


func _gast2() -> void:
	var m: Node = await _an("fern_windrad", Vector3(0, 0, -3.5))
	for i in 3:
		m.will(0)
		await _warte(0.6)
	_pruef(m.x("n") == 1 and m.wach > 0.0, "Windrad ist wach")
	m = await _an("fern_brief", Vector3(1.5, 0, -2.6))
	m.will(9)
	await _warte(1.0)
	var b: int = m.x("o") - 1
	_pruef(b >= 0, "ein Brief ist offen")
	_hin(m.wo(m.NACHBAR[m.BRIEFE[b][0]] + Vector3(0, 0, -1.4)))
	await _warte(1.0)
	m.will(m.BRIEFE[b][0])
	await _warte(1.0)
	_pruef(m.x("n") == 1, "Beschwerde erledigt")
	m = await _an("fern_krimi", Vector3(0, 0, -2.8))
	m.will(int(m.fall()[0]) + 3)
	await _warte(1.0)
	_pruef(m.geloest(), "Kuchen-Dieb gefunden")
	_hin(fk.stempelheft.wegstelle(2))
	for i in 90:
		if fk.stempelheft.ort_z(2) != Vector3.INF:
			break
		await _warte(0.5)
	_pruef(fk.stempelheft.ort_z(2) != Vector3.INF, "ein Stempelpult steht da")
	if fk.stempelheft.ort_z(2) != Vector3.INF:
		_hin(fk.stempelheft.ort_z(2) + Vector3(0.9, 0, 0.9))
	await _warte(1.2)
	fk.stempelheft.req_stempel.rpc_id(1)
	await _warte(1.0)
	_pruef(fk.stempelheft.hat(fk.ich(), 2), "Stempel im eigenen Heft")


func _gast3() -> void:
	var m: Node = await _an("fern_froesche", Vector3(0, 0, -2.5))
	m.will(9)
	await _warte(4.0)
	for l in m.LANG:
		for n in m.melodie(l):
			m.will(n)
			await _warte(0.4)
		await _warte(7.0)
	_pruef(m.stufe_() == 3, "Frosch-Lied gelöst (%d)" % m.stufe_())
	fk.fern_klettern.headless = false
	m = await _an("fern_klettern", Vector3(0, 0, -3.5))   # erst davor stehen, sonst ist der Baum noch gar nicht gebaut
	var vorher: int = m.x("n")
	_hin(m.wo(Vector3(0, 10.3, 0)))
	await _warte(1.0)
	m.will(0)
	await _warte(1.0)
	_pruef(m.x("n") > vorher, "oben auf dem Kletterbaum (%s, %s)" % [m.ich_hier(), m.drin != null])
	var stumpf_ := -1
	for k in main.t_state.size():
		if main.t_state[k] == 1:
			stumpf_ = k
			break
	_pruef(stumpf_ >= 0, "der Stumpf vom Host ist da")
	if stumpf_ >= 0:
		_hin(main.tree_pos(stumpf_) + Vector3(1.6, 0, 0))
		await _warte(1.2)
		for k in 9:                # unter einem Stumpf kann noch ein Stumpf stecken
			if main.t_state[stumpf_] == 3:
				break
			fk.stumpf.req_graben.rpc_id(1, stumpf_)
			await _warte(0.5)
		await _warte(0.8)
		_pruef(main.t_state[stumpf_] == 3, "Stumpf ausgegraben (%d)" % main.t_state[stumpf_])
	main.req_item.rpc_id(1, "karte", "use")
	await _warte(1.5)
	var sk: Node = fk.schatzkarte
	_pruef(sk.aktiv(0), "die Schatzkarte zeigt ein Kreuz")
	_hin(sk.ort_k(0) + Vector3(1, 0, 0))
	await _warte(1.2)
	for k in 4:  # dreimal graben, einmal aufmachen
		sk.req_grab.rpc_id(1, 0)
		await _warte(0.5)
	_pruef(not sk.aktiv(0) and int(sk.stand("schatz").get("n", 0)) == 1, "Schatz ausgegraben")
