extends "res://verr219.gd"
## Runde 219 (Idee i46): das fahrende Sofa im Wald (Zone 3). Vier Plätze, ein Motor, keine Bremse.
## Der Erste lenkt, die anderen lehnen sich in die Kurve und lenken so ein bisschen mit. Einmal angelassen fährt es, bis der Tank leer ist.
## An Bäumen prallt es ab wie eine Flipperkugel. Am Ende zählen Meter und Rempler, danach hüpft es zurück auf seinen Teppich.
## Wie laster.gd: der Host vergibt die Plätze, der Fahrer bewegt das Sofa selbst und schickt die Lage an alle.
## prog.verr219.sofa {m: weiteste Fahrt, r: meiste Rempler, n: Fahrten}

const PLATZ := AABB(Vector3(-4.0, 0.1, -3.4), Vector3(8.0, 2.6, 6.8))
const GR := 0.85
const SITZ := [Vector3(-0.425, 0.86, 0.1), Vector3(0.425, 0.86, 0.1), Vector3(-1.275, 0.86, 0.1), Vector3(1.275, 0.86, 0.1)]   # der Erste lenkt
const RAEDER := [Vector3(-1.6, 0.34, -0.42), Vector3(1.6, 0.34, -0.42), Vector3(-1.6, 0.34, 0.42), Vector3(1.6, 0.34, 0.42)]
const V := 11.0
const GAS := 4.0
const LENK := 1.9
const LEHN := 0.45             # so viel lenkt ein Mitfahrer
const DICK := 1.25             # Kugel, mit der es an Bäume stößt
const TANK_S := 50.0
const WEIT := 260.0            # weiter weg vom Teppich geht der Sprit sofort aus
const BREMST := ["Bremse? Welche Bremse?", "Das ist ein Sofa. Die Bremse ist ein Kissen.", "Da ist kein Pedal. Da ist ein Keks."]
const RUMMS := ["RUMMS!", "BOING!", "Verzeihung, Baum!", "Mein Rücken!", "Wer hat den da hingestellt?"]

var sofa: Node3D
var body: AnimatableBody3D
var raeder: Array = []
var motor: AudioStreamPlayer3D
var schild_l: Label3D
var sitze := [0, 0, 0, 0]
var an := false                # der Motor läuft
var tank := 0.0
var kurs := 0.0
var speed := 0.0
var meter := 0.0
var rempler := 0
var lehnen := {}               # beim Fahrer: Mitfahrer -> -1..1
var ziel_pos := Vector3.ZERO
var ziel_ry := 0.0
var send_t := 0.0
var lehn_t := 0.0
var puff := 0.0
var knirsch := 0.0             # so lange nach einem Stoß zählt keiner
var wackel := 0.0
var alt_t := ""
var heim_t := -1.0             # Host: leer seit
var check_t := 0.0
var spruch_t := 0.0


func _init() -> void:
	wild = 3
	radius = 4.5
	nr = 1
	titel = "Das fahrende Sofa"


func bauen() -> void:
	node = Node3D.new()
	node.name = "Sofa219"
	node.visible = false
	main.add_child(node)
	neu219("SoPlatz", node)
	fk.kollision(node, [[Vector3(0.5, 0.7, 0.5), Vector3(2.75, 0.35, 0.5)], [Vector3(0.2, 2.2, 0.2), Vector3(-2.75, 1.1, -0.7)]])
	schild_l = fk.schild(node, "", Vector3(-2.75, 1.75, -0.85), 24, Color(0.25, 0.14, 0.07))
	schild_l.width = 250.0
	schild_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sofa = Node3D.new()
	sofa.name = "FahrendesSofa"
	sofa.visible = false
	sofa.scale = Vector3.ONE * GR
	sofa.set_meta("darf_rein", true)
	main.add_child(sofa)
	neu219("SoSofa", sofa)
	for r in RAEDER:
		raeder.append(neu219("SoRad", sofa, r))
	body = AnimatableBody3D.new()
	body.sync_to_physics = false
	sofa.add_child(body)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(3.9, 0.8, 1.3)
	cs.shape = bx
	cs.position = Vector3(0, 0.45, 0)
	body.add_child(cs)
	body.collision_layer = 0       # erst, wenn es dasteht
	if not headless:
		motor = AudioStreamPlayer3D.new()
		motor.stream = main.sfx["l_motor"]
		motor.unit_size = 5.0
		motor.max_distance = 70.0
		sofa.add_child(motor)


func platz_von(id: int) -> int:
	return sitze.find(id) if id != 0 else -1


func ich_fahre_mit() -> bool:
	return platz_von(main._my_id()) >= 0


func _process(delta: float) -> void:
	if not laeuft() or not ort_da():
		return
	if not sofa.visible:
		sofa.visible = true
		body.collision_layer = 1
		_hinstellen()
	var ich: int = main._my_id()
	var t := "%s" % stand("sofa")
	if t != alt_t:
		alt_t = t
		schild_l.text = tr("4 Plätze, 1 Motor, 0 Bremsen") if int(stand("sofa").get("n", 0)) == 0 else tr("Rekord: %d Meter\nMeiste Rempler: %d") % [int(stand("sofa").get("m", 0)), int(stand("sofa").get("r", 0))]
	if sitze[0] != ich:        # Zuschauer und Mitfahrer: weich hinterher
		var vor := sofa.position
		sofa.position = ziel_pos if sofa.position.distance_to(ziel_pos) > 15.0 else sofa.position.lerp(ziel_pos, minf(1.0, delta * 10.0))
		sofa.rotation.y = lerp_angle(sofa.rotation.y, ziel_ry, minf(1.0, delta * 10.0))
		speed = lerpf(speed, vor.distance_to(sofa.position) / maxf(delta, 0.001), minf(1.0, delta * 5.0)) if an else 0.0
	for i in 4:
		if sitze[i] != 0 and sitze[i] != ich:
			var p = main._player(sitze[i])
			if p:
				p.global_position = sofa.global_transform * SITZ[i]
				p.yaw = sofa.rotation.y
	if multiplayer.is_server():
		_host(delta)
	if headless or ich_ab(sofa.global_position) > 70.0:
		if motor and motor.playing:
			motor.stop()
		return
	_bild(delta)


func _hinstellen() -> void:
	sofa.global_position = main._flat(node.global_position)
	sofa.rotation.y = node.rotation.y
	ziel_pos = sofa.position
	ziel_ry = sofa.rotation.y
	kurs = ziel_ry


func _bild(delta: float) -> void:
	uhr += delta
	wackel = move_toward(wackel, 0.0, delta * 1.6)
	var ru := (0.03 if an else 0.0) + wackel * 0.25
	sofa.rotation.x = ru * sin(uhr * 31.0)
	sofa.rotation.z = ru * sin(uhr * 23.0 + 1.0)
	for i in 4:
		raeder[i].rotation.x -= speed * delta / 0.3
	if an:
		if not motor.playing:
			motor.play()
		motor.pitch_scale = 1.1 + speed / V * 0.9 - (0.5 * absf(sin(uhr * 19.0)) if tank < 5.0 else 0.0)
		motor.volume_db = -9.0 + linear_to_db(maxf(0.01, float(main.cfg.sfx) / 100.0))
		puff -= delta
		if puff < 0.0:
			puff = 0.16
			main.chips(sofa.global_transform * Vector3(0.78 if randf() < 0.5 else -0.78, 1.6, 1.3), Color(0.35, 0.35, 0.38), 2)
	elif motor.playing:
		motor.stop()
	if ich_fahre_mit():
		schau_zeigen(main.overlay_kind == "", 520.0, 64.0)
	elif schau and schau.visible:
		schau_zeigen(false)


## Anzeige unten: Meter, Rempler und wie viel noch im Tank ist
func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	if not an:
		var ich0: bool = sitze[0] == main._my_id()
		schrift(c, tr("Nach vorn lenken lässt den Motor an") if ich0 else tr("Gleich geht es los. Festhalten!"), Vector2(16, 40), 22, Color(1, 0.95, 0.8), g.x - 32, HORIZONTAL_ALIGNMENT_CENTER)
		return
	schrift(c, tr("%d m") % int(meter), Vector2(18, 41), 26, Color(1, 0.9, 0.5))
	schrift(c, tr("Rempler: %d") % rempler, Vector2(120, 41), 24, Color(1, 0.7, 0.5))
	var r := Rect2(g.x - 210, 22, 190, 22)
	c.draw_rect(r, Color(0, 0, 0, 0.5))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(tank / TANK_S, 0, 1), r.size.y)), Color(0.45, 0.85, 0.35) if tank > 12.0 else Color(0.95, 0.35, 0.2))


# ---------------------------------------------------------------- Fahren (player._local_move)

## true = der Spieler sitzt auf dem Sofa
func faehrt_mich(p, delta: float) -> bool:
	var i := platz_von(main._my_id())
	if i < 0 or sofa == null:
		return false
	var inp := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if p._playing() else Vector2.ZERO
	spruch_t -= delta
	if inp.y > 0.6 and an and spruch_t < 0.0 and i == 0:
		spruch_t = 5.0
		spruch_fx.rpc(randi() % BREMST.size())
	if Input.is_action_just_pressed("jump") and p._playing():
		hup_fx.rpc()
	if i == 0:
		if not an and inp.y < -0.4 and tank <= 0.0:
			tank = TANK_S
			req_an.rpc_id(1)
		if an:
			_fahren(p, inp, delta)
	else:
		lehn_t -= delta
		if lehn_t < 0.0:
			lehn_t = 0.12
			lehn_fx.rpc_id(sitze[0] if sitze[0] != 0 else 1, inp.x)
	p.velocity = Vector3.ZERO
	p.riding = false
	p.global_position = sofa.global_transform * SITZ[i]
	p.yaw = lerp_angle(p.yaw, sofa.rotation.y, minf(1.0, delta * 3.0))
	p.pivot.rotation = Vector3(p.pitch, p.yaw, 0)
	return true


func _fahren(p, inp: Vector2, delta: float) -> void:
	tank -= delta
	knirsch -= delta
	var weit: float = main._flat(sofa.position).distance_to(main._flat(node.global_position))
	if weit > WEIT:
		tank = minf(tank, 0.0)
	if tank <= 0.0:
		speed = move_toward(speed, 0.0, 5.0 * delta)     # rollt aus. Die einzige Bremse ist ein leerer Tank
		if speed <= 0.1:
			tank = 0.0
			req_leer.rpc_id(1, int(meter), rempler)
			speed = 0.0
			return
	else:
		speed = move_toward(speed, V, GAS * delta)
	var lenkt := -inp.x
	for id in lehnen:
		if platz_von(id) > 0:
			lenkt -= LEHN * float(lehnen[id])
	kurs += clampf(lenkt, -1.5, 1.5) * LENK * clampf(speed / 6.0, 0.0, 1.0) * delta
	var dir := Vector3(-sin(kurs), 0, -cos(kurs))
	var neu_: Vector3 = main._flat(sofa.position) + dir * speed * delta
	var n := _stoss(neu_)
	if n != Vector3.ZERO and dir.dot(n) < 0.0:
		dir = dir - 2.0 * dir.dot(n) * n
		dir = (dir + n * 0.25).normalized()          # nicht am Baum entlangschrammen
		kurs = atan2(-dir.x, -dir.z)
		neu_ = main._flat(sofa.position) + n * 0.12
		if knirsch < 0.0:
			knirsch = 0.35
			rempler += 1
			speed = maxf(speed * 0.75, minf(speed, 5.0))
			p.shake(0.35)
			rums_fx.rpc(sofa.position - n * DICK, rempler, randi() % 100)
	meter += main._flat(sofa.position).distance_to(neu_)
	sofa.position = neu_
	sofa.rotation.y = lerp_angle(sofa.rotation.y, kurs, minf(1.0, delta * 7.0))
	ziel_pos = sofa.position
	ziel_ry = sofa.rotation.y
	send_t -= delta
	if send_t <= 0.0:
		send_t = 0.05
		lage_fx.rpc(sofa.position, sofa.rotation.y, meter, rempler, tank)


## Wo stößt es an? Gibt die Richtung weg vom Hindernis zurück, ZERO = frei. Spieler und Affen zählen nicht
func _stoss(o: Vector3) -> Vector3:
	var q := PhysicsShapeQueryParameters3D.new()
	var k := SphereShape3D.new()
	k.radius = DICK
	q.shape = k
	q.transform = Transform3D(Basis(), o + Vector3(0, 1.55, 0))
	q.collision_mask = 1
	var aus: Array[RID] = [body.get_rid()]
	for pl in main.players_node.get_children():
		aus.append(pl.get_rid())
	q.exclude = aus
	var r: Dictionary = sofa.get_world_3d().direct_space_state.get_rest_info(q)
	if r.is_empty():
		return Vector3.ZERO
	var n: Vector3 = main._flat(o) - main._flat(r.point)
	return n.normalized() if n.length() > 0.02 else -Vector3(-sin(kurs), 0, -cos(kurs))


@rpc("any_peer", "call_remote", "unreliable_ordered")
func lage_fx(o: Vector3, ry: float, m: float, r: int, t: float) -> void:
	if multiplayer.get_remote_sender_id() != sitze[0] or not o.is_finite() or not is_finite(ry):
		return
	ziel_pos = Vector3(o.x, 0, o.z)
	ziel_ry = ry
	meter = m
	rempler = r
	tank = t


@rpc("any_peer", "call_local", "unreliable_ordered")
func lehn_fx(x: float) -> void:
	if is_finite(x):
		lehnen[main._sender()] = clampf(x, -1.0, 1.0)


@rpc("any_peer", "call_local", "unreliable")
func rums_fx(o: Vector3, n: int, z: int) -> void:
	if main._sender() != sitze[0] or headless or ich_ab(o) > 60.0:
		return
	wackel = 1.0
	ton("boing", o, 2.0, 0.8 + 0.05 * (z % 8))
	ton("st_patsch", o, -2.0, 0.7)
	main.chips(o + Vector3(0, 1.0, 0), Color(0.45, 0.75, 0.3), 14)
	for i in main._trees_near(o, 1.5):
		main.hg.federn(i)
	if ich_fahre_mit():
		main.local_player.shake(0.3)
	var f := neu219("SoFeder", main, Vector3.ZERO, 1.3)    # eine Feder schießt aus dem Polster
	f.set_meta("darf_rein", true)
	var von: Vector3 = sofa.global_transform * Vector3(randf_range(-1.2, 1.2), 1.0, 0)
	bogen(f, von, main._flat(von) + Vector3(randf_range(-3, 3), 0.05, randf_range(-3, 3)), 2.4, 0.9, func(): fort(f, 2.0))
	if n % 3 == 1:
		rede(sofa, 2.6, RUMMS[z % RUMMS.size()], 1.6)


@rpc("any_peer", "call_local", "unreliable")
func hup_fx() -> void:
	var i := platz_von(main._sender())
	if i >= 0 and ich_ab(sofa.global_position) < 60.0:
		ton("hupe" if i == 0 else ["ente", "huhn", "quiek"][i - 1], sofa.global_position, -4.0, 1.4)


@rpc("any_peer", "call_local", "unreliable")
func spruch_fx(z: int) -> void:
	if platz_von(main._sender()) == 0 and ich_ab(sofa.global_position) < 40.0:
		rede(sofa, 2.6, BREMST[absi(z) % BREMST.size()], 2.2)
		ton("st_ohh", sofa.global_position, 0.0, 1.2)


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	check_t -= delta
	if check_t < 0.0:
		check_t = 1.0
		if sitze.any(func(i): return i != 0 and main._player(i) == null):
			_setzen(sitze.map(func(i): return i if i != 0 and main._player(i) != null else 0))
	if heim_t >= 0.0:
		heim_t -= delta
		if heim_t < 0.0:
			heim_fx.rpc()


## Neue Belegung. Steigt der Fahrer unterwegs ab, rutscht der Nächste ans Steuer
func _setzen(s: Array) -> void:
	if s[0] == 0:
		for i in range(1, 4):
			if s[i] != 0:
				s[0] = s[i]
				s[i] = 0
				break
	if s.max() == 0:
		an = false
		heim_t = 4.0
	besetzt.rpc(s, an)


@rpc("any_peer", "call_local", "reliable")
func req_sitz() -> void:
	var s: int = main._sender()
	if not sofa.visible or platz_von(s) >= 0 or heim_t >= 0.0 or not darf(s, sofa.global_position, 6.0) or main.laster.platz_von(s) >= 0:
		return
	var i := sitze.find(0)
	if i < 0:
		main._tell(s, "Das Sofa ist voll. Vier Plätze, vier Popos.")
		return
	var l := sitze.duplicate()
	l[i] = s
	_setzen(l)


@rpc("any_peer", "call_local", "reliable")
func req_ab() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and platz_von(s) >= 0:
		_setzen(sitze.map(func(i): return 0 if i == s else i))


@rpc("any_peer", "call_local", "reliable")
func req_an() -> void:
	if multiplayer.is_server() and main._sender() == sitze[0] and not an:
		an_fx.rpc()


## Host: der Tank ist leer. Meter und Rempler kommen vom Fahrer, mehr als möglich zählt nicht
@rpc("any_peer", "call_local", "reliable")
func req_leer(m: int, r: int) -> void:
	if not multiplayer.is_server() or main._sender() != sitze[0] or not an:
		return
	m = clampi(m, 0, int(V * (TANK_S + 5.0)))
	r = clampi(r, 0, int(TANK_S / 0.3))
	an = false
	var leute_: Array = sitze.filter(func(i): return i != 0)
	merke("sofa", "n", int(stand("sofa").get("n", 0)) + 1)
	var neu_ := m > int(stand("sofa").get("m", 0))
	if neu_:
		merke("sofa", "m", m)
	merke("sofa", "r", maxi(r, int(stand("sofa").get("r", 0))))
	leer_fx.rpc(m, r, neu_)
	for s in leute_:
		lohn(s, "sofa219", 6.0, "Tank leer, Sofa heil, alle noch dran!")
	in_sek(3.5, func(): _setzen([0, 0, 0, 0]))


func fuer_neue(id: int) -> void:
	besetzt.rpc_id(id, sitze, an)
	lage_neu.rpc_id(id, sofa.position, sofa.rotation.y)


@rpc("authority", "call_remote", "reliable")
func lage_neu(o: Vector3, ry: float) -> void:
	if sofa.visible:
		ziel_pos = o
		ziel_ry = ry


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func besetzt(s: Array, laeuft_: bool) -> void:
	var ich: int = main._my_id()
	var vor := platz_von(ich)
	sitze = s.duplicate()
	an = laeuft_
	lehnen.clear()
	var jetzt := platz_von(ich)
	var lp = main.local_player
	if jetzt == 0 and vor != 0:
		kurs = sofa.rotation.y
		if not an:
			meter = 0.0
			rempler = 0
			speed = 0.0
			tank = 0.0
	if lp == null or (vor >= 0) == (jetzt >= 0):
		return
	if jetzt >= 0:
		if lp.first_person:
			lp.toggle_view()
		lp.spring.add_excluded_object(body.get_rid())
		lp.spring.spring_length = 8.0
		lp.spring.position.x = 0.0
		lp.pitch = -0.28
		ton("st_hmpf", sofa.global_position, 0.0, 0.8)
		wackel = 0.5
		if jetzt == 0:
			main.notify_local("Du lenkst! Nach vorn, dann springt der Motor an. Eine Bremse gibt es nicht.")
		else:
			main.notify_local("Lehn dich nach links und rechts, dann lenkst du ein bisschen mit!")
	else:
		lp.kamera_normal()
		lp.spring.remove_excluded_object(body.get_rid())
		lp.global_position = _neben(vor)
		lp.velocity = Vector3(0, 3.0, 0)
		schau_zeigen(false)


## Freie Stelle neben dem Sofa
func _neben(i: int) -> Vector3:
	for o in [Vector3(-3.0 if i % 2 == 0 else 3.0, 0, 0), Vector3(3.0 if i % 2 == 0 else -3.0, 0, 0), Vector3(0.8 * i - 1.2, 0, -2.2), Vector3(0.8 * i - 1.2, 0, 2.6)]:
		var w: Vector3 = sofa.global_transform * o
		if _stoss(w) == Vector3.ZERO:
			return main._flat(w) + Vector3(0, 0.3, 0)
	return main._flat(sofa.global_position) + Vector3(0, 1.6, 0)


@rpc("authority", "call_local", "reliable")
func an_fx() -> void:
	an = true
	if sitze[0] == main._my_id():
		tank = TANK_S
		meter = 0.0
		rempler = 0
		kurs = sofa.rotation.y
	if headless or ich_ab(sofa.global_position) > 60.0:
		return
	wackel = 1.0
	ton("bumm", sofa.global_position, 0.0, 1.4)
	main.chips(sofa.global_transform * Vector3(0, 1.4, 1.3), Color(0.3, 0.3, 0.33), 26)
	rede(sofa, 2.6, "BRRRUMM! Ihr seid alle angeschnallt? Schade.", 2.6)


@rpc("authority", "call_local", "reliable")
func leer_fx(m: int, r: int, rekord: bool) -> void:
	an = false
	speed = 0.0
	if headless or ich_ab(sofa.global_position) > 60.0:
		return
	for i in 3:
		in_sek(i * 0.3, func(): ton("st_wusch", sofa.global_position, -2.0, 0.7 - 0.1 * i))
	rede(sofa, 2.6, "Tank leer. Bitte alle aufstehen. Ich brauche ein Schläfchen.", 3.2)
	if ich_fahre_mit():
		main.show_banner(tr("%d Meter, Rempler: %d") % [m, r], tr("Neuer Sofa-Rekord!") if rekord else tr("Rekord: %d Meter") % int(stand("sofa").get("m", 0)))
		if rekord:
			main.play_fanfare()
			main.confetti_at(sofa.global_position + Vector3(0, 2.4, 0))


## Zurück auf den Teppich: es hüpft weg und landet zu Hause
@rpc("authority", "call_local", "reliable")
func heim_fx() -> void:
	heim_t = -1.0
	an = false
	meter = 0.0
	tank = 0.0
	if headless:
		_hinstellen()
		return
	var tw := sofa.create_tween()
	tw.tween_property(sofa, "scale", Vector3.ONE * 0.02, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		ton("pop", sofa.global_position, 0.0, 0.7)
		_hinstellen())
	tw.tween_property(sofa, "scale", Vector3.ONE * GR, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): ton("st_hmpf", sofa.global_position, 0.0, 0.7))


# ---------------------------------------------------------------- [E]

func target(p: Vector3) -> Array:
	if not sofa.visible or ich_fahre_mit() or main._flat(p).distance_to(main._flat(sofa.global_position)) > 4.0 or not fk.schaut(sofa.global_position + Vector3(0, 0.8, 0), 4.0, 0.7):
		return []
	return ["sitz"]


func prompt(t: Array) -> String:
	if t[0] == "ab":
		return "[E] Abspringen" if an else "[E] Aufstehen"
	return "[E] Ans Steuer setzen" if sitze[0] == 0 else ("[E] Mitfahren" if sitze.has(0) else "Das Sofa ist voll besetzt")


func use(t: Array) -> void:
	if t[0] == "ab":
		req_ab.rpc_id(1)
	else:
		req_sitz.rpc_id(1)


# ---------------------------------------------------------------- Prüfung

func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var merk := [main.prog.get("verr219"), main.prog.get("tag_limit"), main.money, lp.global_position, node.visible, sofa.visible, lp.first_person]
	node.visible = true
	sofa.visible = true
	main.prog["verr219"] = {}
	main.prog["tag_limit"] = {}
	var platz: Vector3 = node.position
	node.position = Vector3(0, 0, 3000)      # leere Wiese weit weg, da steht nichts im Weg
	_hinstellen()
	lp.global_position = sofa.global_position + Vector3(0, 0.3, -2)
	ms.clear()
	req_sitz()
	if platz_von(1) != 0 or not lp._faehrt_mit():
		f.append("sofa: man sitzt nicht %s" % str(sitze))
	_setzen([1, 77, 78, 79])
	ms.clear()
	an = false
	req_an()
	var vor := sofa.position
	for i in 60:
		_fahren(lp, Vector2(0.0, 1.0), 0.05)        # rückwärts drücken bremst nicht
	if not an or meter < 5.0 or sofa.position.distance_to(vor) < 1.0 or speed < 3.0:
		f.append("sofa: fährt nicht (%f m, %f)" % [meter, speed])
	var w := kurs
	lehnen = {77: 1.0}
	_fahren(lp, Vector2.ZERO, 0.05)
	if kurs >= w:
		f.append("sofa: Mitfahrer lenken nicht mit")
	tank = 0.05
	for i in 80:
		if an:
			_fahren(lp, Vector2.ZERO, 0.05)
	if an or int(stand("sofa").get("n", 0)) != 1 or int(stand("sofa").get("m", 0)) < 5:
		f.append("sofa: Tank leer zählt nicht %s" % stand("sofa"))
	req_ab()
	_setzen([0, 0, 0, 0])
	if ich_fahre_mit():
		f.append("sofa: man kommt nicht herunter")
	heim_fx()
	heim_t = -1.0
	node.position = platz
	_hinstellen()
	for k in 2:
		var nm: String = ["verr219", "tag_limit"][k]
		if merk[k] == null:
			main.prog.erase(nm)
		else:
			main.prog[nm] = merk[k]
	main.money = merk[2]
	lp.global_position = merk[3]
	node.visible = merk[4]
	sofa.visible = merk[5]
	if lp.first_person != merk[6]:
		lp.toggle_view()
	return f


func posen() -> void:
	main.shot_posen.append(["sofa_steht", func():
		main.unlocked_zone = maxi(int(main.unlocked_zone), 3)
		main.day_time = 0.45
		for i in 60:
			if sofa.visible:
				break
			await get_tree().create_timer(0.25).timeout
		main._pose(wo(Vector3(-1.6, 0.1, -4.6)), wo(Vector3(0, 0.9, 0)), 0.0)
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["sofa_faehrt", func():
		req_sitz()
		await get_tree().create_timer(0.8).timeout
		req_an()
		for i in 30:
			_fahren(main.local_player, Vector2(0, 0), 0.05)
			await get_tree().create_timer(0.05).timeout
		print("DBG ", sofa.global_transform, sofa.is_visible_in_tree(), " kam ", get_viewport().get_camera_3d().global_position, " sp ", main.local_player.global_position)
		for c in sofa.get_children():
			if c is MeshInstance3D:
				print("DBG ", c.name, c.visible, c.global_transform, c.mesh, c.get_surface_override_material(0) if c.mesh else null, c.material_override, c.transparency, c.visibility_range_end, c.get_aabb())])
	main.shot_posen.append(["sofa_vorn", func():
		an = false       # steht fürs Bild still
		var o: Vector3 = sofa.global_position
		bildkamera(o + Basis(Vector3.UP, sofa.rotation.y) * Vector3(1.6, 1.7, -4.2), o + Vector3(0, 0.9, 0))
		await get_tree().create_timer(0.4).timeout])
	main.shot_posen.append(["sofa_aus", func():
		bildkamera(Vector3.ZERO, Vector3.ZERO, true)
		an = true
		tank = 0.01
		for i in 90:
			if an:
				_fahren(main.local_player, Vector2.ZERO, 0.05)
		await get_tree().create_timer(1.0).timeout])
