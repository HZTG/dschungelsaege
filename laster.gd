extends Node
## Update 106 Holzlaster zum Selberfahren (Adrian Q25). Steht auf dem Parkplatz am Holzhof.
## [E] am Fahrerhaus = einsteigen (Fahrer, dann Beifahrer), [E] hinten = Rucksack-Holz auf die Ladefläche laden.
## Fahren: WASD, Kamera hinten, Leertaste = Hupe, [E] = aussteigen. Im Holzhof anhalten = automatisch abladen
## (holzhof.ankunft(..., "laster", ...)). Multiplayer: der Host vergibt die Plätze und hält die Ladung,
## der Fahrer bewegt den Laster selbst und schickt die Position an alle (pos_sync). Modell: art/laster.py.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/handel.glb"  # Update 149: art/handel.py
const PLATZ := AABB(Vector3(-1.7, 0.1, -4.4), Vector3(3.4, 3.7, 8.8))
const KAP := 40                 # Stämme auf der Ladefläche
const V_VOR := 16.0
const V_ZURUECK := 6.0
const GAS := 7.0
const BREMSE := 14.0
const LENK := 1.3
const SITZ := [Vector3(-0.55, 1.03, -1.75), Vector3(0.55, 1.03, -1.75)]  # Fahrer, Beifahrer
const TUER := [Vector3(-2.2, 0, -2.0), Vector3(2.2, 0, -2.0)]
const HINTEN := Vector3(0, 0, 4.6)
const RAEDER := [Vector3(-1.3, 0.55, -3.35), Vector3(1.3, 0.55, -3.35), Vector3(-1.3, 0.55, 1.8), Vector3(1.3, 0.55, 1.8), Vector3(-1.3, 0.55, 2.9), Vector3(1.3, 0.55, 2.9)]
const AUSPUFF := Vector3(1.15, 3.9, -0.85)
const HOF_R := 12.0

var node: Node3D
var body: AnimatableBody3D
var raeder: Array = []
var stamm_nodes: Array = []
var motor: AudioStreamPlayer3D
var hupe: AudioStreamWAV
var fahrer := 0
var beifahrer := 0
var menge := 0                  # Stämme auf der Ladefläche (alle)
var speed := 0.0
var lenk := 0.0
var ziel_pos := Vector3.ZERO    # Zuschauer: hierhin gleiten
var ziel_ry := 0.0
var bewegt := false             # schon gefahren: nicht mehr neu einparken
var send_t := 0.0
var ablade_t := 0.0
var puff_t := 0.0
var platz_t := 0.0
var platziert := 0
var check_t := 0.0
var cam_alt := []               # [spring_length, spring.x] vor dem Einsteigen


func ladung() -> Array:
	return main.prog.get("laster", [])


## Server: Wert der Ladung beim Verkaufen
func wert(s: int) -> float:
	var raw := 0.0
	for l in ladung():
		raw += float(l[1]) * main.market_f(int(l[0]))
	return raw * main.sell_mult(s)


func bauen() -> void:
	node = Node3D.new()
	node.name = "Laster"
	main.add_child(node)
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(GLB, "Laster")
	var dreh: float = main.LP.dreh("Laster")
	for s in [-1.0, 1.0]:  # Balken am Parkplatz bleiben liegen, wenn der Laster fährt
		var balken: Node3D = main._part(main, main.glb_mesh(GLB, "LasterPlatz"), null, main.LP.ort("Laster") + Basis(Vector3.UP, dreh) * Vector3(s * 1.72, 0, 0))
		balken.rotation.y = dreh
	node.add_child(m)
	for p in RAEDER:
		var r := MeshInstance3D.new()
		r.mesh = main.glb_mesh(GLB, "LasterRad")
		r.position = p
		node.add_child(r)
		raeder.append(r)
	body = AnimatableBody3D.new()
	body.sync_to_physics = false
	node.add_child(body)
	for b in [[Vector3(2.7, 1.2, 7.9), Vector3(0, 1.05, 0.15)], [Vector3(2.7, 2.6, 2.1), Vector3(0, 2.25, -2.0)], [Vector3(2.2, 1.0, 1.0), Vector3(0, 1.55, -3.5)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[0]
		cs.shape = bx
		cs.position = b[1]
		body.add_child(cs)
	menge = ladung().size()
	if not headless:
		for k in 14:  # Stämme der Länge nach: Lagen mit 4, 3, 4, 3
			var lage := 0 if k < 4 else (1 if k < 7 else (2 if k < 11 else 3))
			var start: int = [0, 4, 7, 11][lage]
			var anz := 4 if lage % 2 == 0 else 3
			var l := MeshInstance3D.new()
			l.mesh = main.log_mesh
			l.material_override = main.log_mat
			l.rotation.x = PI / 2
			l.scale = Vector3(1, 2.6, 1)
			l.position = Vector3((k - start - (anz - 1) * 0.5) * 0.54, 1.33 + lage * 0.43, 1.55)
			l.visible = false
			node.add_child(l)
			stamm_nodes.append(l)
		motor = AudioStreamPlayer3D.new()
		motor.stream = _motor_wav()
		motor.unit_size = 6.0
		motor.max_distance = 90.0
		motor.position = Vector3(0, 1.5, -3.2)
		node.add_child(motor)
		hupe = _hupe_wav()
	_platz()
	ziel_pos = node.position
	ziel_ry = node.rotation.y
	_stapel()


func _motor_wav() -> AudioStreamWAV:
	var rate := 22050
	var s := PackedFloat32Array()
	s.resize(rate / 2)  # 0.5 s, 28 Brumm- und 14 Tuck-Perioden: läuft nahtlos im Kreis
	for i in s.size():
		var t := float(i) / rate
		var brumm := sin(TAU * 56.0 * t) * 0.5 + sin(TAU * 112.0 * t) * 0.25 + sin(TAU * 168.0 * t) * 0.12
		var tuck := 0.55 + 0.45 * pow(absf(sin(PI * 28.0 * t)), 4.0)
		s[i] = (brumm * tuck + randf_range(-0.06, 0.06)) * 0.55
	var w: AudioStreamWAV = main._wav(s, rate)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = s.size()
	return w


func _hupe_wav() -> AudioStreamWAV:
	var rate := 22050
	var s := PackedFloat32Array()
	s.resize(int(rate * 0.55))
	for i in s.size():
		var t := float(i) / rate
		var env := minf(1.0, t * 40.0) * minf(1.0, (0.55 - t) * 20.0)
		s[i] = (signf(sin(TAU * 349.0 * t)) * 0.3 + signf(sin(TAU * 440.0 * t)) * 0.3) * env * 0.6
	return main._wav(s, rate)


## Parkplatz neben dem Holzhof (nichts darf ineinander stecken). Nur solange noch keiner gefahren ist.
func _platz() -> void:
	if bewegt or fahrer != 0:
		return
	if main.lager_platz(node, PLATZ):  # Update 132: fester Platz im Lagerplan
		ziel_pos = node.position
		ziel_ry = node.rotation.y
		return
	var hof: Node3D = main.holzhof.node if main.holzhof else null
	var c: Vector3 = hof.global_position if hof else main.station_pos.get("muehle", main.CENTER)
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var rt = main.rangtafel.node if main.rangtafel else null
	var best := 1e9
	var wahl := node.position
	var dw := 0.0
	for abst in [9.0, 11.0, 13.0, 15.5, 18.0, 21.0, 25.0]:
		for w in 16:
			var ang := w * TAU / 16.0
			var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
			p.y = 0
			node.position = p
			node.rotation.y = ang  # quer zum Hof: Fahrerhaus zeigt an ihm vorbei
			var s: float = main.stationen._treffer(node, alle, PLATZ).size() * 1000.0 + p.distance_to(c) + main.lager_strafe(node) + main.funktionen.baeume_auf(node, PLATZ).size() * 300.0
			if rt and rt.is_inside_tree() and (rt.global_transform * main.rangtafel.PLATZ).intersects(node.global_transform * PLATZ):
				s += 1000.0
			if s < best:
				best = s
				wahl = p
				dw = ang
	node.position = wahl
	node.rotation.y = dw
	ziel_pos = wahl
	ziel_ry = dw


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 6.0) or (platziert == 1 and platz_t > 9.5):  # nach Holzhof und Ranglisten-Tafel
		platziert += 1
		_platz()
	var me := multiplayer.get_unique_id()
	if fahrer != me:  # Zuschauer: weich hinterher
		if node.position.distance_to(ziel_pos) > 20.0:
			node.position = ziel_pos
		var alt := node.position
		node.position = node.position.lerp(ziel_pos, minf(1.0, delta * 10.0))
		node.rotation.y = lerp_angle(node.rotation.y, ziel_ry, minf(1.0, delta * 10.0))
		if fahrer != 0:
			speed = lerpf(speed, (node.position - alt).dot(-node.global_basis.z) / maxf(delta, 0.001), minf(1.0, delta * 5.0))
		else:
			speed = 0.0
	for pid in [fahrer, beifahrer]:  # Fahrer und Beifahrer sitzen fest im Fahrerhaus
		if pid != 0 and pid != me:
			var p = main._player(pid)
			if p:
				p.global_position = node.global_transform * SITZ[0 if pid == fahrer else 1]
				p.yaw = node.rotation.y
	if multiplayer.is_server():
		check_t -= delta
		if check_t <= 0.0:
			check_t = 1.0
			if (fahrer != 0 and main._player(fahrer) == null) or (beifahrer != 0 and main._player(beifahrer) == null):  # weg vom Spiel
				fahrer = fahrer if main._player(fahrer) else 0
				beifahrer = beifahrer if main._player(beifahrer) else 0
				besetzt.rpc(fahrer, beifahrer)
	if headless:
		return
	for i in raeder.size():
		var r: MeshInstance3D = raeder[i]
		r.rotation.x -= speed * delta / 0.55
		if i < 2:
			r.rotation.y = lerpf(r.rotation.y, lenk * 0.45, minf(1.0, delta * 8.0))
	if fahrer != 0:
		if not motor.playing:
			motor.play()
		motor.pitch_scale = 0.75 + absf(speed) / V_VOR * 0.9
		motor.volume_db = -8.0 + linear_to_db(maxf(0.01, float(main.cfg.sfx) / 100.0))
		puff_t -= delta
		if puff_t <= 0.0:
			puff_t = 0.35 - absf(speed) / V_VOR * 0.2
			main.chips(node.global_transform * AUSPUFF, Color(0.35, 0.35, 0.38), 2)
	elif motor.playing:
		motor.stop()
	if _nah(main.local_player) and fahrer != me:
		_karte()


func _nah(lp) -> bool:
	return lp != null and is_instance_valid(lp) and main._flat(lp.global_position).distance_to(main._flat(node.global_position)) < 7.0


func _stapel() -> void:
	var n := ceili(float(menge) / KAP * stamm_nodes.size())
	for k in stamm_nodes.size():
		(stamm_nodes[k] as Node3D).visible = k < n


# ---------------------------------------------------------------- Fahren (nur beim Fahrer, aus player._local_move)

## true = der Spieler sitzt im Laster (dann bewegt player.gd ihn nicht selbst)
func faehrt_mich(p, delta: float) -> bool:
	var me := multiplayer.get_unique_id()
	if node == null or (fahrer != me and beifahrer != me) or me == 0:
		return false
	if fahrer == me:
		_fahren(p, delta)
	p.velocity = Vector3.ZERO
	p.riding = false
	p.global_position = node.global_transform * SITZ[0 if fahrer == me else 1]
	p.yaw = lerp_angle(p.yaw, node.rotation.y, minf(1.0, delta * 2.5))  # Kamera kommt von selbst hinter den Laster
	p.pivot.rotation = Vector3(p.pitch, p.yaw, 0)
	return true


func _fahren(p, delta: float) -> void:
	var inp := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if not p._playing():
		inp = Vector2.ZERO
	var gas := -inp.y
	if absf(gas) > 0.1:
		var maxv := V_VOR if gas > 0.0 else V_ZURUECK
		speed = move_toward(speed, gas * maxv, (BREMSE if signf(gas) != signf(speed) and absf(speed) > 0.5 else GAS) * delta)
	else:
		speed = move_toward(speed, 0.0, BREMSE * 0.4 * delta)
	lenk = -inp.x
	node.rotation.y += lenk * LENK * clampf(speed / 6.0, -1.0, 1.0) * delta
	var neu: Vector3 = node.position + (-node.global_basis.z) * speed * delta
	neu.y = 0.0
	if absf(speed) > 0.05 and (_stoesst(neu) or main._dist_c(neu) > float(main.ZR[main.unlocked_zone]) - 4.0):
		if absf(speed) > 4.0:
			main.play_sfx("klack", node.position + Vector3(0, 1, 0), -2.0, 0.6)
			p.shake(0.3)
		speed = -speed * 0.25
	else:
		node.position = neu
	if absf(speed) > 0.3:
		bewegt = true
	ziel_pos = node.position  # nach dem Aussteigen bleibt er hier stehen
	ziel_ry = node.rotation.y
	if Input.is_action_just_pressed("jump") and p._playing():
		hupe_fx.rpc()
	send_t -= delta
	if send_t <= 0.0:
		send_t = 0.05
		pos_sync.rpc(node.position, node.rotation.y)
	# Im Holzhof anhalten = abladen
	ablade_t -= delta
	var hof: Node3D = main.holzhof.node if main.holzhof else null
	if menge > 0 and ablade_t <= 0.0 and absf(speed) < 1.5 and hof and main._flat(node.global_transform * HINTEN).distance_to(main._flat(hof.global_position)) < HOF_R:
		ablade_t = 2.0
		req_abladen.rpc_id(1)


## Steht da was (Baum, Haus, Mauer)? Spieler zählen nicht.
func _stoesst(neu: Vector3) -> bool:
	var space := node.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.6, 2.6, 7.6)
	q.shape = bs
	q.transform = Transform3D(node.global_basis, neu + node.global_basis * Vector3(0, 1.75, 0.15))
	q.exclude = [body.get_rid()]
	for h in space.intersect_shape(q, 8):
		var co = h.get("collider")
		if co and not (co is CharacterBody3D) and not (co is Area3D):
			return true
	return false


@rpc("any_peer", "call_remote", "unreliable_ordered")
func pos_sync(p: Vector3, ry: float) -> void:
	var s := multiplayer.get_remote_sender_id()
	if s != fahrer and s != 1:
		return  # nur der Fahrer (oder der Host für Neue) bewegt den Laster
	ziel_pos = Vector3(p.x, 0.0, p.z)
	ziel_ry = ry
	bewegt = true


@rpc("any_peer", "call_local", "unreliable")
func hupe_fx() -> void:
	var s: int = main._sender()
	if headless or node == null or s != fahrer:
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = hupe
	a.unit_size = 10.0
	a.position = Vector3(0, 1.6, -3.9)
	a.volume_db = linear_to_db(maxf(0.01, float(main.cfg.sfx) / 100.0))
	node.add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	if node == null:
		return []
	var me := multiplayer.get_unique_id()
	if fahrer == me or beifahrer == me:
		return ["laster", "aus"]
	var pp: Vector3 = main._flat(pos)
	if main.carry.get(me, 0) > 0 and pp.distance_to(main._flat(node.global_transform * HINTEN)) < 3.2:
		return ["laster", "laden"]
	for t in TUER:
		if pp.distance_to(main._flat(node.global_transform * t)) < 2.2:
			return ["laster", "ein"]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"aus":
			return "[E] Aussteigen" + (("   ·   [Hupe], im Holzhof anhalten = abladen" if main.mobile else "   ·   WASD fahren, Leertaste hupen, im Holzhof anhalten = abladen") if fahrer == multiplayer.get_unique_id() else "")
		"laden":
			return "[E] Holz auf den Laster laden (%d / %d)" % [menge, KAP]
	if fahrer == 0:
		return "[E] Einsteigen und fahren"
	return "[E] Als Beifahrer mitfahren" if beifahrer == 0 else "Der Laster ist voll besetzt"


func use(t: Array) -> void:
	match str(t[1]):
		"aus":
			req_aussteigen.rpc_id(1)
		"laden":
			req_aufladen.rpc_id(1)
		_:
			req_einsteigen.rpc_id(1)


func _karte() -> void:
	var st = main.stationen
	if st == null:
		return
	var s := "[b]Holzlaster[/b]  ·  Ladung: [b]%d / %d[/b] Stämme\n" % [menge, KAP]
	s += "Vorne einsteigen, hinten Holz aus dem Rucksack aufladen.\nIm Holzhof anhalten: der Laster lädt von selbst ab."
	if fahrer != 0:
		s += "\n[color=#6b4a1e]Am Steuer: [b]%s[/b][/color]" % main._pname(fahrer)
	st.fremd = [node.global_transform * Vector3(-2.0, 3.6, 0), main.icon_tex("st_truhe"), s]


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_einsteigen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or s == fahrer or s == beifahrer or main._flat(p.global_position).distance_to(main._flat(node.global_position)) > 7.0:
		return
	if fahrer == 0:
		fahrer = s
	elif beifahrer == 0:
		beifahrer = s
	else:
		main._tell(s, "Der Laster ist schon voll besetzt.")
		return
	if s == fahrer and main.carry.get(s, 0) > 0:
		_aufladen(s)  # wer mit vollem Rucksack einsteigt, wirft das Holz gleich hinten drauf
	besetzt.rpc(fahrer, beifahrer)


@rpc("any_peer", "call_local", "reliable")
func req_aussteigen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if s == fahrer:
		fahrer = 0
	elif s == beifahrer:
		beifahrer = 0
	else:
		return
	besetzt.rpc(fahrer, beifahrer)


@rpc("any_peer", "call_local", "reliable")
func req_aufladen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or main._flat(p.global_position).distance_to(main._flat(node.global_transform * HINTEN)) > 4.5:
		return
	_aufladen(s)


func _aufladen(s: int) -> void:
	var lst: Array = main.carry_list.get(s, [])
	var platz := KAP - ladung().size()
	if lst.is_empty():
		return
	if platz <= 0:
		main._tell(s, "Der Laster ist voll (%d Stämme). Fahrt ihn zum Holzhof!" % KAP)
		return
	var l: Array = ladung().duplicate()
	l.append_array(lst.slice(0, platz))
	main.prog["laster"] = l
	main._set_carry_list(s, lst.slice(platz))
	ladung_fx.rpc(l.size(), mini(lst.size(), platz))


@rpc("any_peer", "call_local", "reliable")
func req_abladen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var hof: Node3D = main.holzhof.node if main.holzhof else null
	var n := ladung().size()
	if s != fahrer or n <= 0 or hof == null or main._flat(node.global_transform * HINTEN).distance_to(main._flat(hof.global_position)) > HOF_R + 3.0:
		return
	var earned: float = main.holzhof.ankunft(s, n, wert(s), "laster", node.global_transform * Vector3(0, 2.5, 1.5))
	main.money += earned
	main._stat(s, "geld", earned)
	main._stat(s, "holz", n)
	main._record("verkauf", earned, s)
	main.prog_event("holz", float(n))
	main.prog["laster"] = []
	ladung_fx.rpc(0, -n)
	main._send_team(0, "%s hat den Laster abgeladen: %d Stämme, +%s Geld" % [main._pname(s), n, main.fmt(earned)])


@rpc("authority", "call_local", "reliable")
func besetzt(f: int, b: int) -> void:
	var me := multiplayer.get_unique_id()
	var war := fahrer == me or beifahrer == me
	var vorher_f := fahrer
	fahrer = f
	beifahrer = b
	var ist := fahrer == me or beifahrer == me
	var lp = main.local_player
	if fahrer != 0 and fahrer != vorher_f and fahrer != me:
		speed = 0.0
	if lp == null or not is_instance_valid(lp) or war == ist:
		return
	if ist:  # eingestiegen: Kamera hinter den Laster, weiter weg
		if lp.vorne:
			lp.toggle_view()
		if lp.first_person:
			lp.toggle_view()
		cam_alt = [lp.spring.spring_length, lp.spring.position.x]
		lp.spring.add_excluded_object(body.get_rid())
		lp.spring.spring_length = 11.0
		lp.spring.position.x = 0.0
		lp.pitch = -0.3
		speed = 0.0
		ziel_pos = node.position
		ziel_ry = node.rotation.y
		main.play_sfx("klack", node.position + Vector3(0, 1.5, 0), -4.0, 0.8)
		main.notify_local(("Fahr mit dem Joystick. Im Holzhof anhalten = abladen." if main.mobile else "WASD fahren, Leertaste hupen, [E] aussteigen. Im Holzhof anhalten = abladen.") if fahrer == me else "Du fährst mit. [E] aussteigen.")
	else:  # ausgestiegen: neben die Tür stellen
		if not cam_alt.is_empty():
			lp.spring.spring_length = cam_alt[0]
			lp.spring.position.x = cam_alt[1]
		lp.spring.remove_excluded_object(body.get_rid())
		lp.global_position = node.global_transform * TUER[0 if vorher_f == me else 1] + Vector3(0, 0.3, 0)
		lp.velocity = Vector3.ZERO
		pos_sync.rpc(node.position, node.rotation.y)  # letzte Stelle für alle


@rpc("authority", "call_local", "reliable")
func ladung_fx(n: int, dazu: int) -> void:
	menge = n
	if headless or node == null:
		return
	_stapel()
	var p: Vector3 = node.global_transform * Vector3(0, 2.2, 1.5)
	if dazu > 0:
		main.play_sfx("klack", p, -3.0, 0.9)
		main.chips(p, Color(0.6, 0.4, 0.22), 8)
		if _nah(main.local_player):
			main.float_text(p + Vector3(0, 1.2, 0), "+%d auf dem Laster (%d / %d)" % [dazu, n, KAP], Color(0.95, 0.75, 0.4), 60)


## Host: einem Neuen den Stand schicken
func an_neuen(id: int) -> void:
	if node == null:
		return
	besetzt.rpc_id(id, fahrer, beifahrer)
	ladung_fx.rpc_id(id, ladung().size(), 0)
	if bewegt:
		pos_sync.rpc_id(id, node.position, node.rotation.y)


## Prüf-Hilfe (--u112check)
func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)
