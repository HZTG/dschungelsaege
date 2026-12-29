extends RefCounted
## Kontrollbilder der Anzeige im Spiel am PC (--shot --pchud): dieselben Lagen auf vielen Bildschirm-Größen.
## --pcgr=1280x720,3840x2160 · --pcwas=ruhe,hacken nur diese Lagen · --pcanz=0.7,1.6 Regler "Größe der Anzeige" · --pcspr=0,1 Deutsch, Englisch
## Dateien: snap_hud_<Breite>x<Höhe>_<Anzeige>_<Sprache>_<Lage>.png

static func _liste(args: PackedStringArray, name: String, sonst: Array) -> Array:
	for a in args:
		if a.begins_with(name):
			return Array(a.get_slice("=", 1).split(","))
	return sonst


static func posen(m: Node, args: PackedStringArray) -> void:
	var lagen := _lagen(m)
	var was := _liste(args, "--pcwas=", lagen.keys())
	for g: String in _liste(args, "--pcgr=", ["1280x720", "1920x1080", "2560x1440", "3840x2160", "3440x1440"]):
		for anz: String in _liste(args, "--pcanz=", ["1.0"]):
			for spr: String in _liste(args, "--pcspr=", ["0"]):
				for l: String in lagen:
					if l in was:
						m.shot_posen.append(["hud_%s_%s_%s_%s" % [g, anz, spr, l], func():
							_ruhe(m, Vector2i(int(g.get_slice("x", 0)), int(g.get_slice("x", 1))), float(anz), int(spr))
							await m.get_tree().create_timer(0.4).timeout
							await (lagen[l] as Callable).call()])


## Mittleres Spiel, alles zurück auf Anfang
static func _ruhe(m: Node, gr: Vector2i, anz: float, spr: int) -> void:
	m.get_window().size = gr
	m.cfg.hud = anz
	m.cfg.sprache = spr
	m.SPRACHE.setzen(spr)
	m._ui_groesse()
	m.open_overlay("")
	m.day_time = 0.45
	m.set_event("", 0.0)
	m.cfg.tut = 999
	m.cfg.tutg = range(200)
	m.tutor.setze(999)
	m.film.an = false
	m.funktionen.kapitel.set_process(false)  # sonst läuft der Film vom Ende eines Kapitels
	m.cfg.tafel_auf = true
	m.unlocked_zone = 9
	m.money = 1.284e6
	m.tool_level = 24
	m.weapon_level = 2
	m.bag_level = 3
	m.prog.lvl = 14
	m.prog.xp = m.xp_need(14) * 0.6
	m.carry[1] = 0
	m.carry_val[1] = 0.0
	m.my_buffs = {}
	m.double_until = 0.0
	m.my_inv = {"kokos": 3, "melone": 1, "banane": 12, "zigarre": 2, "trank_kraft": 1, "juwel": 2}
	m.hotbar.inventar(m.my_inv, {})
	m.hotbar.wahl = 0
	m.hud2.fake_aim = false
	m.hud2.t0 = 400.0
	m.aim_info = {}
	m.combo_label.visible = false
	for k in m.faehig.LISTE:
		m.prog[k] = 0
	for p in m.players_node.get_children():
		if p != m.local_player:
			p.queue_free()
	m.meld.schlange.clear()
	m.meld.jetzt = {}
	m.meld.nach = []
	m.meld.wartet = {}
	m.raten.rechnen()


static func _freunde(m: Node, wo: Vector3) -> void:
	var i := 0
	for n in ["Lina", "MaxDerHolzfäller", "Tom"]:
		var p: Node3D = m._spawn_player(70 + i)
		p.set_meta("drin", true)
		p.roh_name = n
		p.player_name = n
		p.position = wo + Vector3([-3.0, 2.5, 30.0][i], 0, [-6.0, -9.0, -40.0][i])
		i += 1


static func _baum(m: Node, z: int) -> int:
	var soll: Vector3 = m.zonen.bild_pose(z, "weg")[0]
	var best := -1
	for i in m.t_pos.size():
		if m.t_zone[i] == z and m.t_state[i] == 0 and m.t_size[i] >= 1 and (best < 0 or m.tree_pos(i).distance_squared_to(soll) < m.tree_pos(best).distance_squared_to(soll)):
			best = i
	return best


static func _lagen(m: Node) -> Dictionary:
	var warte := func(s: float): await m.get_tree().create_timer(s).timeout
	var camp := func(): m._pose(m.FIRE_POS + Vector3(0, 0.3, 11), m.FIRE_POS + Vector3(0, 1.5, 0), -0.05)
	var wald := func(z: int):
		var b: Array = m.zonen.bild_pose(z, "weg")
		m._pose(b[0] + Vector3(0, 0.1, 0), b[1], 0.0)
	var baum := func(z: int, ab := 1.5) -> int:
		var i := _baum(m, z)
		var tp: Vector3 = m.tree_pos(i)
		m._pose(tp + Vector3(0.0, 0.3, ab + m.tree_r(i)), tp, 0.0)
		return i
	return {
		"ruhe": func():
			camp.call()
			m.hud2.t0 = 20.0
			await warte.call(1.5),
		"wald": func():
			wald.call(5)
			await warte.call(3.0),
		"karten": func():
			var i: int = baum.call(1)
			m.itemkarte.leer()
			m.itemkarte.dabei = 99.0
			await warte.call(1.0)
			m.itemkarte.inventar({}, {"kokos": 3, "harz": 1, "juwel": 1}, ["juwel"])
			m.my_combo = 24
			m.my_combo_t = 1.0
			m.show_combo(25)
			await warte.call(0.5)
			m.my_combo_t = 2.0
			m.hit_fx(m.tree_pos(i) + Vector3(0, 1.3, m.tree_r(i)), false, 48.0, Color(0.6, 0.4, 0.2), 3),
		"hacken": func():
			var i: int = baum.call(9)
			m.carry[1] = 5
			m.carry_val[1] = 5200.0
			await warte.call(2.0)
			m.hud2.fake_aim = true
			m.show_combo(12)
			for w in 4:
				m.get_tree().create_timer(0.7 + w * 0.12).timeout.connect(func(): m.hit_fx(m.tree_pos(i) + Vector3(0, 1.3, m.tree_r(i)), true, 48200.0, Color(0.6, 0.4, 0.2), 3)),
		"kampf": func():
			for k in m.faehig.LISTE:
				m.prog[k] = 2
			m.waechter.trick._pose_art("trommel", 9.0)
			m.unlocked_zone = 24
			m.faehig.bereit_ms["ab_sog"] = Time.get_ticks_msec() + 23000
			await warte.call(4.0)
			m.get_tree().create_timer(1.0).timeout.connect(func(): m.float_text(m.local_player.global_position + m.local_player.blick().basis.z * -5.0 + Vector3(0, 1.5, 0), "-1,2 M", Color(1, 0.9, 0.5), 64)),
		"verkauf": func():
			m.money = 38000.0
			var k: Vector3 = m.kreise.verkauf(m.SPAWN)
			m._pose(k + Vector3(0, 0.3, 0), m.station_pos.muehle, 0.0)
			await warte.call(1.0)
			m.carry[1] = 0
			m.money += 12400.0
			m.get_tree().create_timer(0.9).timeout.connect(func(): m.sold_fx(12400.0)),
		"laden": func():
			m._pose(m.station_nodes.schmiede.global_transform * Vector3(2.5, 0.5, 4.9), m.station_nodes.schmiede.global_transform * m.schmiede2.P_AMBOSS, -0.5)
			await warte.call(2.5),
		"tisch": func():  # Kärtchen am Ausbau-Tisch
			var t: Node3D = m.stationen.tische.values()[0].node
			m._pose(t.global_transform * Vector3(0, 0.3, -2.4), t.global_position, -0.25)
			await warte.call(2.0),
		"nacht": func():
			camp.call()
			m.day_time = 0.95
			var i := 0
			for b in ["speed", "scharf", "tee", "zigarre"]:
				m.my_buffs[b] = Time.get_ticks_msec() + 60000 + i * 40000
				i += 1
			m.notify_local("Freund hat 12 Stämme verkauft: +340 Geld")
			await warte.call(1.2),
		"regen": func():
			wald.call(7)
			m.set_event("regen", 60.0)
			m.carry[1] = 9999
			await warte.call(3.0),
		"freunde": func():
			camp.call()
			_freunde(m, m.FIRE_POS + Vector3(0, 0.3, 11))
			await warte.call(2.0),
		"meldung": func():
			wald.call(9)
			m.meld.gross("ZONE 9 IST FREI!", "Bambushain", "Holz: 40 pro Stamm (vorher 25)", Color(1, 0.8, 0.25), "tool0")
			await warte.call(1.0),
		"lumi": func():
			m.cfg.tut = 0
			m.unlocked_zone = 1
			m.money = 12.0
			m.tool_level = 0
			m.tutor.setze(0)
			m._pose(m.SPAWN + Vector3(0, 1, 0), m.CENTER, -0.05)
			await warte.call(4.0),
		"alt": func():
			camp.call()
			m.my_buffs = {"speed": Time.get_ticks_msec() + 60000, "tee": Time.get_ticks_msec() + 90000}
			await warte.call(1.5)
			m.hud2._karte_zeigen(["Kokos-Tempo", m.hud2.buff_text("speed") + "\nNoch 0:58 Minuten"], m.hud2.buffs.get_global_transform() * Vector2(17, 18)),
		"stadt": func():
			m._pose(m.SPAWN + Vector3(0, 1, 0), m.CENTER, -0.05)
			m.hotbar.waehlen(2)
			await warte.call(1.5),
	}
