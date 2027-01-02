extends Node
## Update 161: Helfer hören auf Rufe und haben Wünsche (Kind von team.gd).
## - Rufe "Komm mit", "Warte", "Geh heim": Pfeife [U] halten oder Holztafel. Wie viele mitkommen, stellt jeder selbst ein (prog.ruf_n {Name: Zahl}).
##   Wer mitkommt, läuft hinterher und hackt an deinem Baum ein bisschen mit. Nachts ist Feierabend, dann gehen alle heim.
## - Wünsche: ein Bett am Feuer, ein eigener Hut, das Lieblingsessen (hält 25 Minuten). Jeder erfüllte Wunsch: 4 % schneller, mehr nicht.
## Gemerkt am Helfer selbst: prog.hw[k].bett, .hut, .satt (Sekunden).

const RUFE := ["mit", "warte", "heim"]
const RUF_TEXT := {"mit": "Komm mit!", "warte": "Warte hier!", "heim": "Geh heim!"}
const ESSEN := ["banane", "kokos", "melone", "grillfisch"]
const SATT_ZEIT := 1500.0
const JE_WUNSCH := 0.04
const ANTEIL := 0.05           # so viel vom Hieb des Spielers macht ein Helfer, der mitkommt (trupp.gd: 0.1)
const TAKT := 1.2
const LAUF := 8.0
const HERAN := 26.0

var main: Node
var team: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var mit := {}                  # Host: Helfer-Name -> {peer, art, ort}
var kraft := {}                # Host: Spieler -> gesammelte Kraft
var baum := {}                 # Host: Spieler -> Baum, an dem er gerade hackt
var acc := 0.0
var satt_acc := 0.0
var letzter := "heim"          # lokal: der letzte Ruf
var letzte := {}               # Host: Spieler -> ms
var matten := {}               # Platz -> Knoten
var wunsch_t := 30.0
var schau_t := 0.0


func hw() -> Array:
	return main.prog.get("hw", [])


# ================================================================ Rufe

func ruf_zahl(name: String) -> int:
	return clampi(int(main.prog.get("ruf_n", {}).get(name, 2)), 1, main.WORKER_MAX)


## Pfeife gehalten: der nächste Ruf in der Reihe
func naechster_ruf() -> void:
	if hw().is_empty():
		main.notify_local("Du hast noch keine Helfer. An der Bank am Lagerfeuer warten Bewerber.")
		return
	letzter = RUFE[(RUFE.find(letzter) + 1) % 3]
	req_ruf.rpc_id(1, letzter)


@rpc("any_peer", "call_local", "reliable")
func req_zahl(n: int) -> void:
	if not multiplayer.is_server():
		return
	var d: Dictionary = main.prog.get("ruf_n", {}).duplicate()
	d[main._pname(main._sender())] = clampi(n, 1, main.WORKER_MAX)
	main.prog["ruf_n"] = d
	main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_ruf(was: String) -> void:
	var s: int = main._sender()
	var jetzt := Time.get_ticks_msec()
	if not multiplayer.is_server() or not was in RUFE or main._player(s) == null or jetzt - int(letzte.get(s, -9999)) < 400:
		return
	letzte[s] = jetzt
	rufen(s, was)


func rufen(s: int, was: String) -> int:
	var p: Node3D = main._player(s)
	var ort: Vector3 = main._flat(p.global_position)
	var n := 0
	if was == "mit":
		if main.helfer_nacht():
			main._tell(s, "Nachts haben die Helfer frei. Morgen früh kommen sie wieder mit.")
			return 0
		var frei := []
		for k in mini(hw().size(), main.workers.size()):
			var h: Dictionary = hw()[k]
			var bei := int(mit.get(str(h.n), {}).get("peer", s))
			if bei == s and main.trupp._kann(k, main.workers[k], h):
				frei.append([main._flat(main.workers[k].pos).distance_to(ort) - (1000.0 if mit.has(str(h.n)) else 0.0), k])
		frei.sort()
		for e in frei.slice(0, ruf_zahl(main._pname(s))):
			var k: int = e[1]
			if not mit.has(str(hw()[k].n)):
				main.trupp._ladung_weg(k, main.workers[k], hw()[k])
			main.holztafel.gerufen.erase(str(hw()[k].n))
			mit[str(hw()[k].n)] = {"peer": s, "art": "mit", "ort": ort}
			n += 1
		main._tell(s, "Gerade kann kein Helfer mitkommen." if n == 0 else ("1 Helfer kommt mit." if n == 1 else "%d Helfer kommen mit." % n))
	else:
		for name in mit.keys():
			if int(mit[name].peer) != s:
				continue
			n += 1
			if was == "warte":
				mit[name].art = "warte"
				mit[name].ort = ort + Vector3(cos(n * 2.1), 0, sin(n * 2.1)) * 2.0
			else:
				_heim(name)
		main._tell(s, "Es ist gerade kein Helfer bei dir. Ruf zuerst: Komm mit!" if n == 0 else ("Deine Helfer warten hier auf dich." if was == "warte" else "Deine Helfer gehen heim und an ihre Arbeit."))
	if n > 0:
		main._stat(s, "rufe", 1)
		ruf_fx.rpc(s, was)
	return n


func _heim(name: String) -> void:
	mit.erase(name)
	for k in mini(hw().size(), main.workers.size()):
		if str(hw()[k].n) == name:
			var w: Dictionary = main.workers[k]
			w.state = 0
			w.t = 0.0
			w.erase("tz")


@rpc("authority", "call_local", "reliable")
func ruf_fx(peer: int, was: String) -> void:
	if headless or main._player(peer) == null or not RUF_TEXT.has(was):
		return
	var q: Node = team.quatsch
	q.tun[peer] = {"art": "pfiff", "t": 0.0, "dauer": 0.9}
	q.sagen(peer, RUF_TEXT[was], 2.2)
	main.play_sfx("pfiff", main._player(peer).global_position + Vector3(0, 1.6, 0), -2.0, {"mit": 1.15, "warte": 0.85, "heim": 0.7}[was])


## Host, aus main._workers_tick. true = der Helfer ist hier beschäftigt
func tick(k: int, w: Dictionary, h: Dictionary, delta: float) -> bool:
	if mit.is_empty():
		return false
	var name := str(h.get("n", ""))
	if not mit.has(name):
		return false
	var m: Dictionary = mit[name]
	var p = main._player(int(m.peer))
	if p == null or main.helfer_nacht() or not main.trupp._kann(k, w, h):
		_heim(name)
		if p and main.helfer_nacht():
			main._tell(int(m.peer), "%s macht Feierabend. Gute Nacht!" % name)
		return false
	if m.art == "warte":
		if main._worker_walk(w, m.ort, delta, LAUF):
			w.state = 0
			w.yaw = main._yaw_to(m.ort, main._flat(p.global_position))
		else:
			w.state = 5
		return true
	if main.hw_job(h) in main.sammler.FREI and not p.chopping and main.sammler.tick(k, w, h, delta):
		return true  # unterwegs Holz aufladen darf er auch
	var ort: Vector3 = main._flat(p.global_position)
	if main._flat(w.pos).distance_to(ort) > HERAN + 12.0:  # du bist schnell weg: er holt dich ein
		w.pos = ort + (main._flat(w.pos) - ort).normalized() * HERAN
	var idx := int(baum.get(int(m.peer), -1))
	if idx >= 0 and main.t_state[idx] == 0:
		var tp: Vector3 = main.tree_pos(idx)
		var a: float = k * TAU / main.WORKER_MAX + 0.4
		if main._worker_walk(w, tp + Vector3(cos(a), 0, sin(a)) * (main.tree_r(idx) + 1.0), delta, LAUF):
			w.state = 9
			w.yaw = main._yaw_to(w.pos, tp)
			kraft[int(m.peer)] = float(kraft.get(int(m.peer), 0.0)) + delta * main.hw_speed(h)
			h.mood = maxf(0.0, float(h.mood) - delta * 0.08)
		else:
			w.state = 5
		return true
	var platz := ort + Basis(Vector3.UP, p.yaw) * Vector3(-1.6 + 1.1 * (k % 4), 0, 2.4 + 1.2 * (k / 4))
	if main._flat(w.pos).distance_to(platz) > 1.2:
		w.state = 5
		main._worker_walk(w, platz, delta, LAUF)
	else:
		w.state = 0
		w.yaw = p.yaw
	return true


## Host, alle 1,2 Sekunden: woran hackt der Spieler, und der gemeinsame Hieb der Helfer
func _hiebe() -> void:
	baum.clear()
	for name in mit:
		var s := int(mit[name].peer)
		var p = main._player(s)
		if baum.has(s) or mit[name].art != "mit" or p == null or not p.chopping:
			continue
		baum[s] = -1
		var bd := 6.0
		for i in main._trees_near(p.global_position, 6.0):
			var d: float = main.tree_pos(i).distance_to(main._flat(p.global_position)) - main.tree_r(i)
			if main.t_state[i] == 0 and not main._tz_locked(i) and d < bd:
				bd = d
				baum[s] = i
	for s in kraft.keys():
		var idx := int(baum.get(s, -1))
		if idx >= 0 and main._player(s) and main.t_state[idx] == 0:
			main._damage_tree(s, idx, main.tool_dmg_fuer(s) * float(kraft[s]) / main.tool_cd_fuer(s) * ANTEIL * main.hard_mult(main.tree_zone(idx)), main._player(s).global_position)
	kraft.clear()


# ================================================================ Wünsche

func lieblingsessen(h: Dictionary) -> String:
	return ESSEN[absi(str(h.get("n", "")).hash()) % ESSEN.size()]


func lieblingshut(h: Dictionary) -> int:
	return absi(str(h.get("n", "")).hash() / 7) % main.look.HUETE.size()


## Wie viele Wünsche sind erfüllt (0 bis 3)?
func erfuellt(h: Dictionary) -> int:
	return int(bool(h.get("bett", false))) + int(int(h.get("hut", -1)) >= 0) + int(float(h.get("satt", 0.0)) > 0.0)


## main.hw_speed: Zufriedene arbeiten etwas besser, höchstens 12 %
func fleiss(h: Dictionary) -> float:
	return 1.0 + JE_WUNSCH * erfuellt(h)


## Was fehlt ihm noch? "" = wunschlos glücklich
func wunsch(h: Dictionary) -> String:
	if not bool(h.get("bett", false)):
		return "bett"
	if int(h.get("hut", -1)) < 0:
		return "hut"
	return "essen" if float(h.get("satt", 0.0)) <= 0.0 else ""


func wunsch_text(h: Dictionary) -> String:
	match wunsch(h):
		"bett":
			return "Ein eigenes Bett am Feuer wäre schön."
		"hut":
			return tr("Ich träume von einem Hut: %s!") % tr(main.look.HUETE[lieblingshut(h)])
		"essen":
			return tr("Ich hab Hunger auf %s.") % tr(main.ITEMS[lieblingsessen(h)].name)
	return "Mir geht es richtig gut hier!"


func preis(was: String) -> float:
	return fk.preis(30.0 if was == "bett" else 20.0)


@rpc("any_peer", "call_local", "reliable")
func req_wunsch(k: int, name: String, was: String) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or main._player(s) == null or k < 0 or k >= hw().size() or str(hw()[k].n) != name:
		return
	erfuellen(s, hw()[k], was)


func erfuellen(s: int, h: Dictionary, was: String) -> bool:
	match was:
		"bett", "hut":
			if (was == "bett" and bool(h.get("bett", false))) or (was == "hut" and int(h.get("hut", -1)) >= 0):
				return false
			if main.money < preis(was):
				main._tell(s, main.geld_fehlt(preis(was)))
				return false
			main.money -= preis(was)
			if was == "bett":
				h["bett"] = true
			else:
				h["hut"] = lieblingshut(h)
		"essen":
			var e := lieblingsessen(h)
			var iv: Dictionary = main.inv.get(s, {})
			if float(h.get("satt", 0.0)) > SATT_ZEIT * 0.5 or int(iv.get(e, 0)) < 1:
				main._tell(s, "%s ist noch satt." % h.n if float(h.get("satt", 0.0)) > SATT_ZEIT * 0.5 else "Dafür brauchst du 1 %s im Rucksack." % main.ITEMS[e].name)
				return false
			iv[e] = int(iv[e]) - 1
			main._send_inv(s)
			h["satt"] = SATT_ZEIT
		_:
			return false
	h["mood"] = minf(100.0, float(h.get("mood", 100.0)) + 20.0)
	main._stat(s, "wuensche", 1)
	main._send_team(0, "%s freut sich über das Geschenk von %s!" % [h.n, main._pname(s)])
	main.sync_prog.rpc(main.prog)
	freu_fx.rpc(str(h.n))
	return true


func _figur(name: String) -> Node3D:
	for k in mini(hw().size(), main.worker_vis.size()):
		if str(hw()[k].n) == name:
			return main.worker_vis[k].node
	return null


@rpc("authority", "call_local", "reliable")
func freu_fx(name: String) -> void:
	var n := _figur(name)
	if headless or n == null:
		return
	main.confetti_at(n.global_position + Vector3(0, 1.8, 0))
	main.play_sfx("kicher", n.global_position, -4.0, 1.2)
	_sagt(n, ["Danke! Du bist der beste Chef!", "Für mich? Juhu!", "Jetzt arbeite ich doppelt so gern!"][randi() % 3])


func _sagt(n: Node3D, text: String) -> void:
	var b: Label3D = n.get_node_or_null("Wunschblase")
	if b == null:
		b = fk.blase(n, 2.5)
		b.name = "Wunschblase"
	b.text = text
	b.visible = true
	var tw := b.create_tween()
	tw.tween_interval(5.0)
	tw.tween_callback(func(): b.visible = false)


# ================================================================ Takt und Bilder

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if multiplayer.is_server() and not hw().is_empty():
		acc += delta
		if acc >= TAKT:
			acc = 0.0
			if not mit.is_empty() or not kraft.is_empty():
				_hiebe()
		satt_acc += delta
		if satt_acc >= 5.0:
			for h in hw():
				if float(h.get("satt", 0.0)) > 0.0:
					h["satt"] = maxf(0.0, float(h.satt) - satt_acc)
			satt_acc = 0.0
	if headless:
		return
	schau_t += delta
	if schau_t >= 1.0:
		schau_t = 0.0
		_matten_zeigen()
	wunsch_t -= delta
	if wunsch_t <= 0.0:
		wunsch_t = randf_range(50.0, 90.0)
		for k in mini(hw().size(), main.worker_vis.size()):
			if fk.nah(main.worker_vis[k].node, 10.0) and wunsch(hw()[k]) != "":
				_sagt(main.worker_vis[k].node, wunsch_text(hw()[k]))
				break


## Schlafmatten im Kreis ums Feuer, hinter den Sitzplätzen
func matten_ort(k: int) -> Vector3:
	var f: Vector3 = main._flat(main.FIRE_POS)
	return f + (main._hw_seat(k) - f).normalized() * 5.3


func _matten_zeigen() -> void:
	for k in main.WORKER_MAX:
		var da: bool = k < hw().size() and bool(hw()[k].get("bett", false))
		if da and not matten.has(k):
			var m: MeshInstance3D = fk.teil(main, "team", "Schlafmatte", matten_ort(k), main._yaw_to(matten_ort(k), main._flat(main.FIRE_POS)))
			m.visibility_range_end = 70.0
			matten[k] = m
		elif not da and matten.has(k):
			matten[k].queue_free()
			matten.erase(k)


## Aus main._workers_visual: eigener Hut, nachts auf der Matte schlafen
func visual(k: int, v: Dictionary, n: Node3D) -> void:
	if k >= hw().size():
		return
	var h: Dictionary = hw()[k]
	var nr := int(h.get("hut", -1))
	if int(v.get("wunschhut", -1)) != nr:
		v.wunschhut = nr
		var alt := n.get_node_or_null("Wunschhut")
		if alt:
			alt.free()
		var kp: Array = main.berufe.koerper(n)
		if nr >= 0 and not kp.is_empty():
			var bb: AABB = kp[0]
			var mi: MeshInstance3D = fk.teil(n, "look", "Hut%d" % nr, Vector3(bb.get_center().x, bb.end.y - 0.05, bb.get_center().z), 0.0, float(kp[1]) / 0.34)
			mi.name = "Wunschhut"
	if nr >= 0:  # der geschenkte Hut geht vor dem Berufs-Hut
		var g := n.get_node_or_null("BerufGear")
		if g and g.get_child_count() > 0:
			(g.get_child(0) as Node3D).visible = false
	if matten.has(k) and int(v.state) == 4 and main.helfer_nacht():
		n.global_position = matten_ort(k) + Vector3(0, 0.32, 0)
		n.rotation = Vector3(PI / 2.0, main._yaw_to(matten_ort(k), main._flat(main.FIRE_POS)), 0)


# ================================================================ Holztafel: Rufe und Wünsche

func tafel_rufe(b: Node) -> Node:
	var t: Node = main.holztafel
	var z := HBoxContainer.new()
	z.add_theme_constant_override("separation", 6)
	b.add_child(z)
	for was in RUFE:
		t._knopf(z, RUF_TEXT[was].trim_suffix("!"), true, func(): req_ruf.rpc_id(1, was)).add_theme_font_size_override("font_size", 28 if main.mobile else 23)
	if main.mobile:  # fingergroß passen nicht alle nebeneinander
		z = HBoxContainer.new()
		z.add_theme_constant_override("separation", 6)
		z.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(z)
		t._text(z, "So viele kommen mit:", 27, t.INK, false)
	var n := ruf_zahl(fk.ich())
	for d in [["−", -1], ["%d" % n, 0], ["+", 1]]:
		if d[1] == 0:
			var l: Label = t._text(z, d[0], 30, t.INK, true)
			l.custom_minimum_size.x = 34
			l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			continue
		var k: Button = t._knopf(z, d[0], n + d[1] >= 1 and n + d[1] <= main.WORKER_MAX, func(): req_zahl.rpc_id(1, n + int(d[1])))
		k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		k.custom_minimum_size.x = 54
		if main.mobile:
			k.add_theme_font_size_override("font_size", 44)
	return z


func tafel_wunsch(b: Node, i: int) -> void:
	var t: Node = main.holztafel
	var h: Dictionary = hw()[i]
	t._text(b, tr("„%s“") % tr(wunsch_text(h)), 23, t.INK, false)
	var z := HBoxContainer.new()
	z.add_theme_constant_override("separation", 8)
	b.add_child(z)
	var los := func(was: String) -> Callable:
		return func(): req_wunsch.rpc_id(1, i, str(h.n), was)
	var bett := bool(h.get("bett", false))
	var hut := int(h.get("hut", -1)) >= 0
	var satt := float(h.get("satt", 0.0)) > SATT_ZEIT * 0.5
	var e := lieblingsessen(h)
	for k in [["✓ Bett" if bett else "%s: %s" % [tr("Bett"), main.fmt(preis("bett"))], not bett and main.money >= preis("bett"), "bett"],
			["✓ Hut" if hut else "%s: %s" % [tr("Hut"), main.fmt(preis("hut"))], not hut and main.money >= preis("hut"), "hut"],
			["✓ Satt" if satt else "1 " + tr(main.ITEMS[e].name), not satt and int(main.my_inv.get(e, 0)) > 0, "essen"]]:
		t._knopf(z, k[0], k[1], los.call(k[2])).add_theme_font_size_override("font_size", 21)


func signatur() -> String:
	return "%d %s" % [ruf_zahl(fk.ich()), str(hw().map(func(h): return [erfuellt(h), int(float(h.get("satt", 0.0)) / 300.0)]))]


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	var lp: Node3D = main.local_player
	var hw0 = main.prog.get("hw")
	var alt: Array = main.workers.duplicate()
	var geld: float = main.money
	var inv0: Dictionary = main.inv.get(1, {}).duplicate()
	var zeit: float = main.day_time
	var ort := lp.global_position
	var rn = main.prog.get("ruf_n")
	main.day_time = 0.4
	main.prog.hw = []
	for i in 4:
		main.prog.hw.append({"n": "Test%d" % i, "xp": 0.0, "mood": 90.0, "task": "faellen", "tr": "flink", "k": 0})
	main.workers.clear()
	main._workers_tick(0.0)
	main.prog["ruf_n"] = {main._pname(1): 3}
	if rufen(1, "mit") != 3 or mit.size() != 3:
		f.append("helfer: Zahl der Rufe %d" % mit.size())
	for i in 150:
		main._workers_tick(0.1)
	var bei := 0
	for w in main.workers:
		bei += int(main._flat(w.pos).distance_to(main._flat(lp.global_position)) < 6.0)
	if bei < 3:
		f.append("helfer: nur %d sind mitgekommen" % bei)
	rufen(1, "warte")
	lp.global_position += Vector3(20, 0, 0)
	for i in 40:
		main._workers_tick(0.1)
	if mit.values().any(func(m): return m.art != "warte") or not range(4).any(func(k): return main._flat(main.workers[k].pos).distance_to(main._flat(ort)) < 5.0):
		f.append("helfer: warten nicht")
	main.day_time = 0.95 if main.is_night() == false else main.day_time
	if main.is_night():
		main._workers_tick(0.1)
		if not mit.is_empty() or rufen(1, "mit") != 0:
			f.append("helfer: arbeiten nachts")
	main.day_time = 0.4
	letzte.clear()
	rufen(1, "mit")
	rufen(1, "heim")
	if not mit.is_empty():
		f.append("helfer: gehen nicht heim")
	var h: Dictionary = main.prog.hw[0]
	h.mood = 90.0
	var v0: float = main.hw_speed(h)
	main.money = 0.0
	if erfuellen(1, h, "bett") or erfuellen(1, h, "quatsch"):
		f.append("helfer: Wunsch ohne Geld")
	main.money = 1e15
	main.inv[1] = {lieblingsessen(h): 1}
	if not erfuellen(1, h, "bett") or not erfuellen(1, h, "hut") or not erfuellen(1, h, "essen") or erfuellen(1, h, "essen") or erfuellen(1, h, "bett"):
		f.append("helfer: Wünsche erfüllen")
	h.mood = 90.0
	if erfuellt(h) != 3 or wunsch(h) != "" or absf(main.hw_speed(h) / v0 - 1.12) > 0.001:
		f.append("helfer: Fleiß %.3f" % (main.hw_speed(h) / v0))
	mit.clear()
	kraft.clear()
	if hw0 == null:
		main.prog.erase("hw")
	else:
		main.prog.hw = hw0
	if rn == null:
		main.prog.erase("ruf_n")
	else:
		main.prog["ruf_n"] = rn
	main.workers = alt
	main.money = geld
	main.inv[1] = inv0
	main.day_time = zeit
	lp.global_position = ort
	return f
