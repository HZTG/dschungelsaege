extends Node
## Update 149 (Adrian: "wenn ich einen Wächter oder Baum markiere, dann sollen die Helfer den abbauen helfen kommen").
## Mausrad-Klick auf einen Baum: um den Stamm liegt ein rot-weißes Band, alle freien Helfer kommen angerannt und hacken mit.
## Noch mal markieren = zurück an die Arbeit. Der Host rechnet, das Band sieht jeder.

var main: Node
var headless := DisplayServer.get_name() == "headless"
var marken := {}          # Host: Spieler -> {wild, id, t, hieb, kraft}
var baender := {}         # Alle: Spieler -> Knoten
const ZEIT := 45.0        # so lange bleiben sie an einem Baum
const REICH := 70.0       # so weit weg darf man markieren
const LAUF := 8.0
const HERAN := 28.0       # wer weit weg ist, kommt aus dieser Entfernung angelaufen
const TAKT := 1.2         # gemeinsamer Hieb alle 1,2 s
const ANTEIL := 0.1       # ein Helfer macht so viel vom Hieb des Spielers
const NICHT := ["nebel", "nebelriese"]  # ins Nebeltal kommen keine Helfer


func zeit() -> float:
	return ZEIT + 10.0 * main.u("trupp_zeit")


## [Ort, Radius] oder [] (gefällt, gesperrt, weg)
func _ziel(m: Dictionary) -> Array:
	if m.wild:
		var s: Dictionary = main.special_info(int(m.id))
		return [main._flat(s.pos), float(s.r)] if not s.is_empty() and s.alive and not s.locked else []
	var i := int(m.id)
	if i < 0 or i >= main.t_pos.size() or main.t_state[i] != 0 or main._tz_locked(i):
		return []
	return [main.tree_pos(i), main.tree_r(i)]


@rpc("any_peer", "call_local", "reliable")
func req_markieren(wild: bool, id: int) -> void:
	if not multiplayer.is_server():
		return
	var wer: int = main._sender()
	var p: Node3D = main._player(wer)
	if p == null:
		return
	var alt: Dictionary = marken.get(wer, {})
	if not alt.is_empty():
		_fertig(wer)
		if alt.wild == wild and int(alt.id) == id:
			main._tell(wer, "Die Helfer gehen zurück an die Arbeit.")
			return
	var m := {"wild": wild, "id": id, "t": zeit(), "hieb": TAKT, "kraft": 0.0}
	var z := _ziel(m)
	if z.is_empty() or z[0].distance_to(main._flat(p.global_position)) > REICH:
		return
	if wild and str(main.specials[id].type) in NICHT:
		main._tell(wer, "Ins Nebeltal trauen sich die Helfer nicht.")
		return
	var frei := 0
	for k in main.prog.get("hw", []).size():
		frei += int(k < main.workers.size() and _kann(k, main.workers[k], main.prog.hw[k]))
	if frei == 0:
		main._tell(wer, "Stell am Lagerfeuer Helfer ein, dann kommen sie zu markierten Bäumen." if main.prog.get("hw", []).is_empty() else "Deine Helfer sind auf Erkundung. Sie kommen, sobald sie zurück sind.")
		return
	marken[wer] = m
	band.rpc(wer, wild, id, true)
	main._tell(wer, "1 Helfer kommt und hackt mit!" if frei == 1 else "%d Helfer kommen und hacken mit!" % frei)


## Update 156: wer gerufen wird, kommt. Auch müde Helfer (die hacken langsamer) und solche, die gerade Holz tragen.
## Nur wer auf Erkundung ist oder selbst getragen wird, kann nicht.
func _kann(k: int, w: Dictionary, hw: Dictionary) -> bool:
	return int(w.state) != 8 and not main.hmarkt.traeger.has(k) and not hw.has("exp")


## Was er gerade trägt, wird noch bezahlt, dann rennt er los
func _ladung_weg(k: int, w: Dictionary, hw: Dictionary) -> void:
	if w.has("samm"):
		main.sammler._abliefern(k, w, hw)
	elif int(w.state) == 7 and w.has("val"):
		var ziel: Vector3 = w.get("goal", w.pos)
		var geld: float = main.holzhof.ankunft(1, 1, float(w.val) * main.mill_mult() * main.money_mult(), "helfer", ziel)
		print("MP trupp.gd:79 ", main.money)
		main.money += geld
		main.post_fx.rpc(ziel, geld)


## Host, aus main._workers_tick. true = der Helfer ist hier beschäftigt
func tick(k: int, w: Dictionary, hw: Dictionary, delta: float) -> bool:
	if marken.is_empty() or not _kann(k, w, hw):
		return _heim(w)
	var wer: int = marken.keys()[k % marken.size()]  # markieren mehrere, teilen sich die Helfer auf
	var z := _ziel(marken[wer])
	if z.is_empty():
		return _heim(w)
	var ort: Vector3 = z[0]
	var platz := ort + Vector3(cos(k * TAU / main.WORKER_MAX + 0.4), 0, sin(k * TAU / main.WORKER_MAX + 0.4)) * (float(z[1]) + 1.0)
	if not w.has("trupp"):
		w.trupp = true
		_ladung_weg(k, w, hw)
		w.erase("tz")
	var heim: Vector3 = main._flat(main.FIRE_POS) - ort
	if main._flat(w.pos).distance_to(ort) > HERAN + 8.0:
		w.pos = ort + heim.limit_length(HERAN) + Vector3(sin(k * 2.4), 0, cos(k * 2.4)) * 3.0
	if not main._worker_walk(w, platz, delta, LAUF):
		w.state = 5
		return true
	w.state = 9
	w.yaw = atan2(-(ort.x - w.pos.x), -(ort.z - w.pos.z))
	hw.mood = maxf(0.0, float(hw.mood) - delta * 0.12)
	marken[wer].kraft += delta * main.hw_speed(hw)
	return true


func _heim(w: Dictionary) -> bool:
	if w.has("trupp"):
		w.erase("trupp")
		w.state = 0
		w.t = 0.0
	return false


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	_baender_folgen()
	if marken.is_empty() or not multiplayer.is_server():
		return
	for wer in marken.keys():
		var m: Dictionary = marken[wer]
		m.t -= delta
		var z := _ziel(m)
		if m.t <= 0.0 or z.is_empty() or main._player(wer) == null:
			_fertig(wer)
			continue
		m.hieb -= delta
		if m.hieb > 0.0 or m.kraft <= 0.0:
			continue
		m.hieb = TAKT
		var dmg: float = main.tool_dmg_fuer(wer) * m.kraft / main.tool_cd_fuer(wer) * ANTEIL * (1.0 + 0.2 * main.u("trupp"))
		m.kraft = 0.0
		if m.wild:
			main._damage_special(wer, int(m.id), dmg * main.waechter.schild_mult(str(main.specials[int(m.id)].type)))
		else:
			main._damage_tree(wer, int(m.id), dmg * main.hard_mult(main.tree_zone(int(m.id))), main._player(wer).global_position)


func _fertig(wer: int) -> void:
	marken.erase(wer)
	band.rpc(wer, false, -1, false)


## Host: wer später dazukommt, sieht die Bänder an den markierten Bäumen auch
func an_neuen(id: int) -> void:
	for wer in marken:
		band.rpc_id(id, wer, marken[wer].wild, int(marken[wer].id), true)


@rpc("authority", "call_local", "reliable")
func band(wer: int, wild: bool, id: int, an: bool) -> void:
	if baender.has(wer) and is_instance_valid(baender[wer].node):
		baender[wer].node.queue_free()
	baender.erase(wer)
	if an:
		baender[wer] = {"wild": wild, "id": id, "node": null}


## Jeder schaut selbst nach seinem Baum: das Band geht mit, wenn der Baum sich bewegt, und ist weg, sobald er weg ist
func _baender_folgen() -> void:
	for wer in baender:
		var b: Dictionary = baender[wer]
		var z := _ziel(b)
		if not z.is_empty() and b.node == null:
			b.node = _band_bauen(float(z[1]))
		if b.node:
			b.node.visible = not z.is_empty()
			if not z.is_empty():
				b.node.global_position = z[0] + Vector3(0, 1.75, 0)


## Rot-weißes Band um den Stamm mit flatternden Enden
func _band_bauen(r: float) -> Node3D:
	var n := Node3D.new()
	main.add_child(n)
	for i in 12:
		var a := i * TAU / 12.0
		_stueck(n, Vector3(TAU * (r + 0.1) / 12.0 * 1.06, 0.2, 0.04), Vector3(sin(a), 0, cos(a)) * (r + 0.1), Vector3(0, a, 0), i)
	for s in [-1.0, 1.0]:
		var ende := Node3D.new()
		ende.position = Vector3(s * 0.12, 0, r + 0.14)
		n.add_child(ende)
		for i in 3:
			_stueck(ende, Vector3(0.18, 0.24, 0.03), Vector3(s * 0.05 * i, -0.2 - 0.23 * i, 0), Vector3(0, 0, s * 0.2), i)
		var tw := ende.create_tween().set_loops()
		tw.tween_property(ende, "rotation:x", -0.35, 0.5 + 0.1 * s).set_trans(Tween.TRANS_SINE)
		tw.tween_property(ende, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	n.scale = Vector3(1.6, 1.6, 1.6)
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return n


func _stueck(p: Node3D, gr: Vector3, pos: Vector3, rot: Vector3, i: int) -> void:
	var b := BoxMesh.new()
	b.size = gr
	b.material = main._mat(Color(0.86, 0.16, 0.12) if i % 2 == 0 else Color(0.97, 0.94, 0.86))
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)


## Selbsttest (Host): markieren, hinlaufen, mithacken, fällen, zurück an die Arbeit
func selbsttest() -> Array:
	var f := []
	var lp: Node3D = main.local_player
	var war := [lp.global_position, main.prog.get("hw", []).duplicate(true), main.workers.duplicate(true)]
	var idx := -1
	for i in main.t_pos.size():
		if main.t_state[i] == 0 and main.t_zone[i] == 1:
			idx = i
			break
	lp.global_position = main.tree_pos(idx) + Vector3(3, 0.2, 0)
	main.prog.hw = [{"n": "Testtrude", "k": 0, "xp": 0.0, "mood": 100.0}]
	main.workers = [{"kind": 0, "pos": main._flat(main.FIRE_POS), "yaw": 0.0, "state": 4, "tree": -1, "t": 0.0, "sector": 0.0, "drop": -1}]
	for st in [4, 7]:  # ein müder und einer mit voller Karre müssen auch kommen
		main.prog.hw.append({"n": "Test%d" % st, "k": 0, "xp": 0.0, "mood": 5.0, "tired": true})
		main.workers.append({"kind": 0, "pos": main._flat(main.FIRE_POS), "yaw": 0.0, "state": st, "tree": -1, "t": 0.0, "sector": 0.0, "drop": -1})
	var geld: float = main.money
	var w: Dictionary = main.workers[0]
	req_markieren(false, idx)
	if marken.is_empty():
		f.append("trupp: Markieren geht nicht")
	else:
		for i in 80:
			for k in 3:
				tick(k, main.workers[k], main.prog.hw[k], 0.1)
		if main.workers.any(func(x): return int(x.state) != 9):
			f.append("trupp: nicht alle Helfer hacken %s" % str(main.workers.map(func(x): return int(x.state))))
		main.t_hp[idx] = 0.001
		for i in 200:
			tick(0, w, main.prog.hw[0], 0.1)
			_process(0.1)
		if main.t_state[idx] == 0 or not marken.is_empty():
			f.append("trupp: Baum steht noch (Helfer %.1f m weg, Zustand %d)" % [main._flat(w.pos).distance_to(main.tree_pos(idx)), int(w.state)])
		tick(0, w, main.prog.hw[0], 0.1)
		if w.has("trupp"):
			f.append("trupp: Helfer geht nicht zurück")
	main.t_state[idx] = 0  # Band am Baum, der ohne Bescheid verschwindet
	band(99, false, idx, true)
	_baender_folgen()
	var da: bool = baender[99].node != null and baender[99].node.visible
	main.t_state[idx] = 1
	_baender_folgen()
	if not da or baender[99].node.visible:
		f.append("trupp: Band bleibt ohne Baum hängen")
	band(99, false, -1, false)
	marken.clear()
	lp.global_position = war[0]
	main.prog.hw = war[1]
	main.workers = war[2]
	print("MP trupp.gd:258 ", main.money)
	main.money = geld
	return f
