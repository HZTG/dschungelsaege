extends Node
## Update 163 Die Affen im Wald haben Namen und Macken (main.monkeys, drei je Zone):
## - i % 3 == 1 machen nach, was du tust: hackst du, holen sie einen Stock raus und hacken mit. Sind die Affen eure Freunde
##   (affendorf.gd, q = 3), winken sie auch und werfen ab und zu eine Banane herüber. Die anderen klauen weiter wie immer.
## - Langfinger Lothar ist immer der Affe, der zuletzt einen Hut geklaut hat. Er nimmt ihn nie wieder ab.
## - Krümel, das Affenkind, geht auf Wunsch mit und bringt beim Hacken stolz das Falsche.
## Host entscheidet, Zustände laufen in main.sync_monkeys mit (Bit 16 hackt nach, 32 winkt).

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var node: Node3D              # bleibt null
var dorf: Node
const ALLEIN_S := 60.0        # dann läuft Krümel zurück zu Mama Mimi
const Figuren := preload("res://figuren.gd")
const NAMEN := ["Kalle", "Bibi", "Rudi", "Mausi", "Fips", "Olga", "Schorsch", "Selma", "Pepe", "Ingeborg", "Knut", "Trine", "Emil", "Wanda", "Horst", "Minna", "Otto", "Rosi", "Zacke", "Elfi", "Juppi", "Hilde", "Socke", "Trudel", "Anton"]
const MACKEN := [["klaut alles, was glänzt", "macht alles nach", "lacht über seine eigenen Witze"], ["klaut nur montags. Heute ist Montag", "will Holzfäller werden", "hat Angst vor Blättern"],
	["sagt, er war es nicht", "übt heimlich mit dem Stock", "isst Bananen mit Schale"]]
const BRINGT := [["Quatsch2", "Holz!"], ["PappFisch", "Hab Holz gefangen!"], ["Quatsch6", "Bestes Holz!"], ["Quatsch3", "Holz. Bisschen kalt."], ["GeldSack", "Schweres Holz!"], ["Quatsch7", "Holz! Riecht komisch."]]
const NACHMACH_R := 13.0

var takt := 0.0
var schild: Label3D           # wandert über den Affen, den man ansieht
var stoecke := {}             # Affe -> Node3D
var hut_stand := []
var gruss := {}               # Host: peer -> Zeit
var kind: Dictionary          # Figur von Krümel als Begleiter
var kind_ding: MeshInstance3D
var kind_t := -1.0            # läuft gerade los und holt etwas (Sekunden), < 0 = geht neben dir
var kind_was := 0
var holt := 60.0              # Host
var allein := 0.0             # Host: so lange ist der Träger von Krümel schon weg


func bauen() -> void:
	dorf = fk.affendorf
	if headless:
		return
	schild = main._label("Kalle", Vector3.ZERO, main, 30)
	schild.name = "AffenName"
	kind = Figuren.bauen(main, main, "affe", Vector3.ZERO)
	kind.n.scale = Vector3.ONE * 0.55
	kind["sagt"] = fk.blase(kind.n, 2.5)
	kind.sagt.scale = Vector3.ONE * 1.8
	dorf.hut_auf(kind.kopf, main.glb_mesh(dorf.GLB, "BabyMuetze")).scale = Vector3.ONE * 1.12
	kind_ding = MeshInstance3D.new()
	kind.k.add_child(kind_ding)
	kind_ding.position = Vector3(0, 1.95, 0)
	kind_ding.scale = Vector3.ONE * 1.3
	kind.n.visible = false
	main.laufregel.dazu(kind.n, 1.2)


## w_14 Ruhiger Modus: jeder meldet dem Host, ob er Ruhe will. Wer sie will, den beklaut keiner.
var ruhige := {}              # Host: peer -> true
var ruhe_gesagt := []         # [eigene Nummer, an]


func mag_ruhe(peer: int) -> bool:
	return ruhige.has(peer)


@rpc("any_peer", "call_local", "reliable")
func req_ruhe(an: bool) -> void:
	if not multiplayer.is_server():
		return
	if an:
		ruhige[main._sender()] = true
	else:
		ruhige.erase(main._sender())


func _ruhe_sagen() -> void:
	var jetzt := [multiplayer.get_unique_id(), main.hud2 != null and main.hud2.ruhe()]
	if ruhe_gesagt != jetzt:
		ruhe_gesagt = jetzt
		req_ruhe.rpc_id(1, jetzt[1])


func name_von(i: int) -> String:
	var h: Array = dorf.st().get("hut", [])
	if h.size() == 3 and int(h[2]) == i:
		return tr("Langfinger Lothar (das ist der Hut von %s)") % h[1]
	return "%s (%s)" % [NAMEN[i % NAMEN.size()], tr(MACKEN[(i / 3) % 3][i % 3])]


# ---------------------------------------------------------------- Host

## main._monkey_step fragt: steht er gerade und macht Quatsch?
func steht(m: Dictionary) -> bool:
	return Time.get_ticks_msec() < int(m.get("spass_bis", 0)) and m.state == "wander"


func bits(m: Dictionary) -> int:
	return int(m.get("spass", 0)) * 16 if steht(m) else 0


func _spass(m: Dictionary, art: int, ms: int, p: Vector3) -> void:
	m["spass"] = art
	m["spass_bis"] = Time.get_ticks_msec() + ms
	m.node.rotation.y = main._yaw_to(m.pos, p)


func _host() -> void:
	var jetzt := Time.get_ticks_msec()
	for pl in main.players_node.get_children():
		var s: int = pl.peer_id
		var hackt: bool = jetzt - int(main.last_hit.get(s, -99999)) < 900
		var winkt: bool = dorf.q() >= 3 and jetzt - int(gruss.get(s, -99999)) > 25000
		if not hackt and not winkt:
			continue
		var beute: bool = int(main.carry.get(s, 0)) > 0
		var pp: Vector3 = main._flat(pl.global_position)
		for i in range(1, main.monkeys.size(), 3):
			var m: Dictionary = main.monkeys[i]
			if m.state != "wander" or m.hold or steht(m) or (beute and m.cd < 3.0) or m.pos.distance_to(pp) > NACHMACH_R:
				continue
			if hackt:
				_spass(m, 1, 2600, pp)
			elif winkt:
				gruss[s] = jetzt
				_spass(m, 2, 2600, pp)
				if randf() < 0.35 and fk.heute_frei(s, "affenbanane", 6):
					fk.heute_plus(s, "affenbanane")
					main._server_spawn_drop(m.pos.lerp(pp, 0.6), "banane", 0)
			break


## Host: Affe i hat gerade einen Hut geklaut. Ab jetzt ist er Langfinger Lothar
func hut_geklaut(i: int, opfer: int) -> void:
	for m in main.monkeys:
		m.hat = false
	main.monkeys[i].hat = true
	var stil: int = dorf.kopf_von(opfer)
	if stil >= 0:
		dorf.kopf_fx.rpc(opfer, -1)
	dorf.daten()["hut"] = [stil, main._pname(opfer), i]
	main.sync_prog.rpc(main.prog)


func traegt_hut(i: int) -> bool:
	var h: Array = dorf.st().get("hut", [])
	return h.size() == 3 and int(h[2]) == i


@rpc("any_peer", "call_local", "reliable")
func req_kind() -> void:
	if not multiplayer.is_server() or dorf.q() < 2:
		return
	var s: int = main._sender()
	var wer: String = main._pname(s)
	var alt := str(dorf.st().get("baby", ""))
	if alt == "" and not dorf._nah(s, dorf.w(dorf.KRUEMEL), 7.0) or alt != "" and alt != wer:
		return
	dorf.daten()["baby"] = wer if alt == "" else ""
	holt = 35.0
	main.sync_prog.rpc(main.prog)
	main._tell(s, "Krümel kommt mit! Er will dir beim Holz helfen." if alt == "" else "Krümel läuft zurück zu Mama Mimi.")


@rpc("authority", "call_local", "reliable")
func bringt(i: int) -> void:
	kind_t = 0.0
	kind_was = clampi(i, 0, BRINGT.size() - 1)


func _kind_host(dt: float) -> void:
	var wer := str(dorf.st().get("baby", ""))
	if wer == "":
		return
	# Wer Krümel trägt und länger weg ist, gibt ihn wieder frei. Sonst käme nie wieder jemand anderes an ihn heran
	allein = 0.0 if main.players_node.get_children().any(func(p): return p.player_name == wer) else allein + dt
	if allein > ALLEIN_S:
		dorf.daten()["baby"] = ""
		main.sync_prog.rpc(main.prog)
		return
	for pl in main.players_node.get_children():
		if pl.player_name == wer and Time.get_ticks_msec() - int(main.last_hit.get(pl.peer_id, -99999)) < 20000:
			holt -= dt  # nur wenn du wirklich hackst
			if holt <= 0.0:
				holt = randf_range(70.0, 130.0)
				bringt.rpc(randi() % BRINGT.size())
				if randf() < 0.3 and fk.heute_frei(pl.peer_id, "kruemel", 8):  # manchmal ist etwas Gutes dabei
					fk.heute_plus(pl.peer_id, "kruemel")
					get_tree().create_timer(6.4).timeout.connect(func():
						if is_instance_valid(pl):
							main._server_spawn_drop(pl.global_position + Vector3(0.8, 0, 0.8), ["banane", "kokos"].pick_random(), 0))


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if dorf == null or not main.in_game or main.prog.is_empty():
		return
	takt -= delta
	if takt <= 0.0:
		takt = 0.4
		_ruhe_sagen()
		if multiplayer.is_server():
			_host()
			_kind_host(0.4)
			var h: Array = dorf.st().get("hut", [])
			if h.size() == 3 and int(h[2]) < main.monkeys.size():
				main.monkeys[int(h[2])].hat = true
		if not headless:
			_name_zeigen()
			_hut_zeigen()
	if not headless:
		_kind(delta)


func _name_zeigen() -> void:
	var lp = main.local_player
	if lp == null or lp.cam == null:
		return
	var best := -1
	var wert := 0.9
	var cp: Vector3 = lp.cam.global_position
	var fw: Vector3 = -lp.cam.global_basis.z
	for i in main.monkeys.size():
		var m: Dictionary = main.monkeys[i]
		if m.pos.distance_squared_to(lp.global_position) > 196.0:
			continue
		var d: float = fw.dot((m.node.global_position + Vector3(0, 1.0, 0) - cp).normalized())
		if d > wert:
			wert = d
			best = i
	schild.visible = best >= 0
	if best >= 0:
		if schild.get_parent() != main.monkeys[best].vis:
			schild.reparent(main.monkeys[best].vis, false)
			schild.position = Vector3(0, 2.15, 0)
		schild.text = name_von(best)


## Lothar trägt genau den Hut, den er geklaut hat (auch einen Quatsch-Hut)
func _hut_zeigen() -> void:
	var h: Array = dorf.st().get("hut", [])
	if h.size() != 3 or h == hut_stand or int(h[2]) >= main.monkeys.size():
		return
	hut_stand = h.duplicate()
	var hn: Node3D = main.monkeys[int(h[2])].hat_node
	for c in hn.get_children():
		if c.has_meta("quatsch"):
			c.queue_free()
		else:
			c.visible = int(h[0]) < 0
	if int(h[0]) >= 0:
		var q := MeshInstance3D.new()
		q.mesh = main.glb_mesh(dorf.GLB, "Quatsch%d" % clampi(int(h[0]), 0, 7))
		q.scale = Vector3.ONE * 1.25
		q.position.y = -0.05
		q.set_meta("quatsch", true)
		hn.add_child(q)


## Animation im Wald (affen.anim fragt zuerst hier): mit dem Stock nachhacken oder winken
func anim(m: Dictionary, delta: float) -> bool:
	var an: bool = steht(m)
	var stock: Node3D = m.get("stock")
	if stock:
		stock.visible = an and int(m.spass) == 1
	if not an:
		return false
	var pa: Dictionary = m.parts
	var t := Time.get_ticks_msec() * 0.001 + float(m.hop)
	m.vis.rotation = m.vis.rotation.lerp(Vector3.ZERO, minf(1.0, delta * 8.0))
	pa.AffeBeinL.rotation.x = 0.0
	pa.AffeBeinR.rotation.x = 0.0
	if int(m.spass) == 1:
		if stock == null:
			stock = dorf.teil(pa.AffeArmR, "Stock")
			stock.position = Vector3(0.06, -0.68, -0.25)
			stock.rotation = Vector3(-1.2, 0, 0)
			m["stock"] = stock
		var h := fmod(t, 0.85) / 0.85
		pa.AffeArmR.rotation = Vector3(0.7 + 2.1 * smoothstep(0.0, 0.45, h) - 2.1 * smoothstep(0.55, 0.7, h), 0, 0)
		pa.AffeArmL.rotation = Vector3(0.5, 0, -0.2)
		m.vis.rotation.x = -0.2 * smoothstep(0.5, 0.75, h)
		pa.AffeKopf.rotation = Vector3(0.1, sin(t * 0.9) * 0.2, 0)
		m.vis.position.y = main.Gang.BODEN
	else:
		pa.AffeArmR.rotation = Vector3(2.8, 0, 0.3 + sin(t * 11.0) * 0.45)
		pa.AffeArmL.rotation = Vector3(0, 0, -0.2)
		m.vis.position.y = absf(sin(t * 6.0)) * 0.12
		pa.AffeKopf.rotation = Vector3(0.12, 0, sin(t * 5.0) * 0.12)
	pa.AffeSchwanz.rotation.y = sin(t * 6.0) * 0.6
	return true


## Krümel als Begleiter: hüpft rechts hinter dir her, rennt los und kommt mit dem falschen Ding zurück
func _kind(delta: float) -> void:
	var wer := str(dorf.st().get("baby", ""))
	var p: Node3D = null
	if wer != "":
		for pl in main.players_node.get_children():
			if pl.player_name == wer:
				p = pl
	var n: Node3D = kind.n
	if p == null or p.global_position.y < -30.0 or p.global_position.distance_to(main.local_player.global_position) > 80.0:
		n.visible = false
		return
	var t := Time.get_ticks_msec() * 0.001
	var seite := Basis(Vector3.UP, p.yaw)
	var ziel: Vector3 = p.global_position + seite * Vector3(1.3, 0, 1.0)
	if not n.visible:
		n.visible = true
		n.global_position = ziel
	var traegt := false
	if kind_t >= 0.0:
		kind_t += delta
		if kind_t < 2.6:
			ziel = p.global_position + seite * Vector3(5.5, 0, 6.5)
		elif kind_t < 6.0:
			traegt = true
			ziel = p.global_position + seite * Vector3(0.9, 0, -1.5)
		elif kind_t < 11.0:
			traegt = kind_t < 6.4
			ziel = n.global_position
			if kind_t - delta < 6.4 and kind_t >= 6.4:
				_ablegen()
		else:
			kind_t = -1.0
	kind_ding.visible = traegt
	if traegt and kind_ding.get_meta("was", -1) != kind_was:
		kind_ding.mesh = main.glb_mesh(dorf.GLB, BRINGT[kind_was][0])
		kind_ding.set_meta("was", kind_was)
	var alt := n.global_position
	var weg: Vector3 = ziel - alt
	n.global_position = ziel if weg.length() > 25.0 else main.lplan.geh(kind, alt, Vector3(ziel.x, alt.y, ziel.z), delta * (4.5 if weg.length() < 3.0 else 8.5), delta, true)
	n.global_position.y = p.global_position.y if absf(p.global_position.y - alt.y) < 0.6 or p.is_on_floor() else alt.y
	var lauf := main._flat(n.global_position - alt).length() > 0.004 as bool
	if lauf:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-weg.x, -weg.z), minf(1.0, delta * 9.0))
	elif kind_t >= 6.0:
		n.rotation.y = lerp_angle(n.rotation.y, main._yaw_to(n.global_position, p.global_position), minf(1.0, delta * 9.0))
	var stolz: bool = kind_t >= 6.4
	kind.k.position.y = absf(sin(t * (11.0 if lauf else 7.0))) * (0.16 if lauf else (0.4 if stolz else 0.02))
	kind.arm_l.rotation = Vector3(2.9, 0, -0.2) if traegt or stolz else Vector3(sin(t * 11.0) * 0.8 if lauf else 0.0, 0, -0.1)
	kind.arm_r.rotation = Vector3(2.9, 0, 0.2) if traegt or stolz else Vector3(-sin(t * 11.0) * 0.8 if lauf else 0.0, 0, 0.1)
	kind.bein_l.rotation.x = -sin(t * 11.0) * 0.8 if lauf else 0.0
	kind.bein_r.rotation.x = -kind.bein_l.rotation.x
	kind.sagt.visible = stolz


func _ablegen() -> void:
	kind.sagt.text = tr(BRINGT[kind_was][1])
	main.play_sfx("schnatter", kind.n.global_position, 4.0, 1.7)
	var h := MeshInstance3D.new()
	h.mesh = kind_ding.mesh
	h.scale = Vector3.ONE * 0.8
	main.add_child(h)
	var von: Vector3 = kind.n.global_position + Vector3(0, 1.1, 0)
	var zu: Vector3 = kind.n.global_position + Vector3(0, 0.05, 0) + Basis(Vector3.UP, kind.n.rotation.y) * Vector3(0, 0, -0.75)
	var tw := h.create_tween()
	tw.tween_method(func(u: float): h.global_position = von.lerp(zu, u) + Vector3(0, sin(u * PI) * 0.3, 0), 0.0, 1.0, 0.35)
	tw.tween_interval(16.0)
	tw.tween_property(h, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(h.queue_free)


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	if dorf == null or dorf.q() < 2 or main.local_player == null:
		return []
	var wer := str(dorf.st().get("baby", ""))
	if wer == "" and main._flat(pos).distance_to(dorf.w(dorf.KRUEMEL)) < 5.0 and fk.schaut(dorf.w(dorf.KRUEMEL + Vector3(0, 0.6, 0)), 3.5, 0.85):
		return ["mit"]
	if wer == main.local_player.player_name and not kind.is_empty() and kind.n.visible and kind_t < 0.0 and main.local_player.pitch < -0.3 and fk.schaut(kind.n.global_position + Vector3(0, 0.5, 0), 2.8, 0.93):
		return ["heim"]
	return []


func prompt(t: Array) -> String:
	return "[E] Krümel mitnehmen" if str(t[0]) == "mit" else "[E] Krümel zu Mama Mimi schicken"


func use(_t: Array) -> void:
	req_kind.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

## Update 224: drei Affen stehen direkt am Spieler, trotzdem fehlt danach nur ein Stamm. Nach der Pause wieder einer
func _klau_test() -> Array:
	var me = main._player(1)
	var drei: Array = main.monkeys.slice(0, 3)
	var alt := [drei.map(func(m): return m.duplicate()), main.carry_list.get(1, []), main.prog.get("spielzeit", 0.0), main.klau_zeit]
	main.klau_zeit = {}
	main.prog["spielzeit"] = 5000.0
	main._set_carry_list(1, [[1, 5.0], [1, 5.0], [1, 5.0], [1, 5.0], [1, 5.0]])
	var da := []
	for zeit_ in [5000.0, 5000.0 + main.KLAU_PAUSE + 1.0]:
		main.prog["spielzeit"] = zeit_
		for i in 3:
			main.monkeys[i].merge({"state": "chase", "victim": 1, "hold": false, "pos": main._flat(me.global_position)}, true)
			main._monkey_step(i, 0.05)
		da.append(main.carry_list[1].size())
	for i in 3:
		main.monkeys[i].clear()
		main.monkeys[i].merge(alt[0][i])
	main._set_carry_list(1, alt[1])
	main.prog["spielzeit"] = alt[2]
	main.klau_zeit = alt[3]
	return [] if da == [4, 3] else ["affenbande: drei Affen auf einmal, danach noch %s Stämme statt 4 und 3" % [da]]


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("affendorf", null)
	req_ruhe(true)
	if not mag_ruhe(1) or not main.stoerer._ruhe_fuer(main._player(1)):
		f.append("affenbande: ruhiger Modus hält die Affen nicht ab")
	req_ruhe(false)
	if mag_ruhe(1):
		f.append("affenbande: ruhiger Modus geht nicht aus")
	f.append_array(_klau_test())
	main.prog["affendorf"] = {"q": 3}
	var m: Dictionary = main.monkeys[1]
	var merk := [m.state, m.pos, m.hold, main.last_hit.get(1, -99999), m.cd]
	var me = main._player(1)
	var pos: Vector3 = me.position
	var cr: Dictionary = main.carry.duplicate()
	m.state = "wander"
	m.hold = false
	me.position = m.pos + Vector3(4, 0.5, 0)
	main.carry[1] = 0
	main.last_hit[1] = Time.get_ticks_msec()
	_host()
	if not range(1, main.monkeys.size(), 3).any(func(i): return bits(main.monkeys[i]) == 16):
		f.append("affenbande nachmachen")
	for k in main.monkeys:
		k.erase("spass_bis")
	dorf.kopf_fx(1, 4)
	hut_geklaut(5, 1)
	if not main.monkeys[5].hat or int(dorf.st().hut[0]) != 4 or dorf.kopf_von(1) != -1 or not traegt_hut(5):
		f.append("affenbande lothar")
	hut_geklaut(8, 1)
	if main.monkeys[5].hat or not main.monkeys[8].hat:
		f.append("affenbande lothar wechselt")
	me.position = dorf.w(dorf.KRUEMEL)
	req_kind()
	if str(dorf.st().get("baby", "")) != me.player_name:
		f.append("affenbande kruemel mit")
	req_kind()
	if str(dorf.st().get("baby", "")) != "":
		f.append("affenbande kruemel heim")
	m.state = merk[0]
	m.pos = merk[1]
	m.hold = merk[2]
	main.last_hit[1] = merk[3]
	m.cd = merk[4]
	main.carry = cr
	main.monkeys[8].hat = false
	me.position = pos
	if alt == null:
		main.prog.erase("affendorf")
	else:
		main.prog["affendorf"] = alt
	return f


func posen() -> void:
	var ma = main
	var sp: Array = ma.shot_posen
	var vor := func(idx: Array, abst: float):
		var lp = ma.local_player
		var fw := Basis(Vector3.UP, lp.yaw) * Vector3(0, 0, -abst)
		for j in idx.size():
			var m: Dictionary = ma.monkeys[idx[j]]
			m.pos = ma._flat(lp.position + fw + Basis(Vector3.UP, lp.yaw) * Vector3((j - (idx.size() - 1) * 0.5) * 1.8, 0, 0))
			m.node.position = m.pos
			m.node.rotation.y = lp.yaw + PI
			m.state = "wander"
			m.hold = false
			m.hat = false
	sp.append(["wald_nachmachen", func():
		ma.shot_freeze = true
		ma.day_time = 0.45
		ma.unlocked_zone = maxi(ma.unlocked_zone, 5)
		ma.prog["affendorf"] = {"ruf": true, "q": 3}
		ma._pose(dorf.w(Vector3(0, 0.5, 0)), dorf.w(Vector3(0, 0, -20)), -0.05)
		vor.call([1, 0, 7], 4.0)
		for k in [[1, 1], [7, 2]]:
			ma.monkeys[k[0]]["spass"] = k[1]
			ma.monkeys[k[0]]["spass_bis"] = Time.get_ticks_msec() + 60000
		hut_geklaut(0, 1)
		ma.prog.affendorf["hut"] = [4, "Adrian", 0]])
	sp.append(["kruemel_bringt", func():
		for i in [0, 1, 7]:
			ma.monkeys[i].pos = ma._polar(2, i, 0.5)
			ma.monkeys[i].node.position = ma.monkeys[i].pos
		ma.prog.affendorf["baby"] = ma.my_name
		await ma.get_tree().create_timer(0.3).timeout
		bringt(1)
		await ma.get_tree().create_timer(5.5).timeout])
	sp.append(["kruemel_stolz", func(): await ma.get_tree().create_timer(1.6).timeout])
