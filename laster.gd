extends Node
## Update 106 Holzlaster zum Selberfahren (Adrian Q25). Steht auf dem Parkplatz am Holzhof.
## [E] am Fahrerhaus = einsteigen (Fahrer, dann Beifahrer), [E] hinten = Rucksack-Holz auf die Ladefläche laden.
## Fahren: WASD, Kamera hinten, Leertaste = Hupe, [E] = aussteigen. Im Holzhof anhalten = automatisch abladen
## (holzhof.ankunft(..., "laster", ...)). Multiplayer: der Host vergibt die Plätze und hält die Ladung,
## der Fahrer bewegt den Laster selbst und schickt die Position an alle (pos_sync). Modell: art/laster.py.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/handel.glb"  # Update 149: art/handel.py
const PLATZ := AABB(Vector3(-1.7, 0.1, -4.4), Vector3(3.4, 4.0, 8.8))
const V_VOR := 16.0
const V_ZURUECK := 6.0
const GAS := 7.0
const BREMSE := 14.0
const LENK := 1.3
const SITZ := [Vector3(-0.55, 1.03, -1.75), Vector3(0.55, 1.03, -1.75)]  # Fahrer, Beifahrer
const TUER := [Vector3(-2.2, 0, -2.0), Vector3(2.2, 0, -2.0)]
const HINTEN := Vector3(0, 0, 4.6)
const LADEFLAECHE := [Vector3(-0.55, 0, 0.6), Vector3(0.55, 0, 0.6), Vector3(0, 0, 2.2)]  # Runde 204: Plätze hinten (oben auf dem Holz)
const BODEN := 1.1             # Höhe der Ladefläche
const RAEDER := [Vector3(-1.3, 0.55, -3.35), Vector3(1.3, 0.55, -3.35), Vector3(-1.3, 0.55, 1.8), Vector3(1.3, 0.55, 1.8), Vector3(-1.3, 0.55, 2.9), Vector3(1.3, 0.55, 2.9)]
const AUSPUFF := Vector3(1.15, 3.9, -0.85)
const HOF_R := 12.0
const RONNY := 900             # helfer: der Waschbär fährt (waschtour.gd). Den Sitz gibt er nicht her

var node: Node3D
var body: AnimatableBody3D
var raeder: Array = []
var staemme: MultiMeshInstance3D
var motor: AudioStreamPlayer3D
var hupe: AudioStreamWAV
var fahrer := 0
var beifahrer := 0
var hinten: Array = []          # Runde 204: wer auf der Ladefläche mitfährt
var helfer := -1                # Nummer des Helfers im Laster (Beruf Fahrer, fahrer.gd), -1 = keiner
var spur: Array = []            # Host: [x, z, Drehung] seit ein Spieler losgefahren ist. Auf ihr bringt der Helfer den Laster zurück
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
		staemme = MultiMeshInstance3D.new()
		staemme.multimesh = MultiMesh.new()
		staemme.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		staemme.multimesh.mesh = main.log_mesh
		staemme.material_override = main.log_mat
		node.add_child(staemme)
		motor = AudioStreamPlayer3D.new()
		motor.stream = main.sfx["l_motor"]
		motor.unit_size = 6.0
		motor.max_distance = 90.0
		motor.position = Vector3(0, 1.5, -3.2)
		node.add_child(motor)
	_platz()
	ziel_pos = node.position
	ziel_ry = node.rotation.y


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
	if fahrer != me and not (helfer >= 0 and fahrer == 0 and multiplayer.is_server()):  # Zuschauer: weich hinterher. Fährt der Helfer, stellt ihn der Host selbst (stellen)
		if node.position.distance_to(ziel_pos) > 20.0:
			node.position = ziel_pos
		var alt := node.position
		node.position = node.position.lerp(ziel_pos, minf(1.0, delta * 10.0))
		node.rotation.y = lerp_angle(node.rotation.y, ziel_ry, minf(1.0, delta * 10.0))
		if faehrt():
			speed = lerpf(speed, (node.position - alt).dot(-node.global_basis.z) / maxf(delta, 0.001), minf(1.0, delta * 5.0))
		else:
			speed = 0.0
	for pid in [fahrer, beifahrer] + hinten:  # alle sitzen fest auf ihrem Platz
		if pid != 0 and pid != me:
			var p = main._player(pid)
			if p:
				p.global_position = node.global_transform * sitz(platz_von(pid))
				p.yaw = node.rotation.y
	if multiplayer.is_server():
		check_t -= delta
		if check_t <= 0.0:
			check_t = 1.0
			if ([fahrer, beifahrer] + hinten).any(func(i): return i != 0 and main._player(i) == null):  # weg vom Spiel
				besetzt.rpc(fahrer if main._player(fahrer) else 0, beifahrer if main._player(beifahrer) else 0, hinten.filter(func(i): return main._player(i) != null))
	if multiplayer.is_server() and fahrer != 0:
		_spur_merken()
	if headless:
		return
	for i in raeder.size():
		var r: MeshInstance3D = raeder[i]
		r.rotation.x -= speed * delta / 0.55
		if i < 2:
			r.rotation.y = lerpf(r.rotation.y, lenk * 0.45, minf(1.0, delta * 8.0))
	if faehrt():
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
	if _nah(main.local_player) and platz_von(me) < 0:
		_karte()


## Sitzt jemand am Steuer?
func faehrt() -> bool:
	return fahrer != 0 or helfer >= 0


## 0 = Fahrer, 1 = Beifahrer, 2 bis 4 = Ladefläche, -1 = nicht im Laster
func platz_von(id: int) -> int:
	return -1 if id == 0 else 0 if id == fahrer else 1 if id == beifahrer else 2 + hinten.find(id) if id in hinten else -1


func sitz(i: int) -> Vector3:
	if i < 2:
		return SITZ[i]
	var h := BODEN
	if menge > 0:
		var alle: Array = main.funktionen.fuhrpark.laster_stapel()
		h = alle[clampi(ceili(float(menge) / main.funktionen.fuhrpark.platz("laster") * alle.size()), 1, alle.size()) - 1].origin.y + 0.22
	return LADEFLAECHE[(i - 2) % LADEFLAECHE.size()] + Vector3(0, h, 0)


## Der Helfer sitzt am Steuer, neben dem Spieler oder hinten
func helfer_sitz() -> Vector3:
	return sitz(0 if fahrer == 0 else 1 if beifahrer == 0 else 2 + LADEFLAECHE.size() - 1)


## Host: der Helfer fährt, v = Tempo mit Vorzeichen
func stellen(t: Transform3D, v: float, delta: float) -> void:
	node.position = t.origin
	node.rotation = Vector3(0, t.basis.get_euler().y, 0)
	ziel_pos = node.position
	ziel_ry = node.rotation.y
	speed = v
	bewegt = true
	send_t -= delta
	if send_t <= 0.0:
		send_t = 0.05 if absf(v) > 0.05 else 1.0
		pos_sync.rpc(node.position, node.rotation.y)


## Host: Spur des Spielers. Kreuzt er sie, fällt der Umweg weg
func _spur_merken() -> void:
	var p := ziel_pos if fahrer != multiplayer.get_unique_id() else node.position
	var w := ziel_ry if fahrer != multiplayer.get_unique_id() else node.rotation.y
	if not spur.is_empty() and Vector2(p.x - spur[-1][0], p.z - spur[-1][1]).length() < 0.8 and absf(wrapf(w - spur[-1][2], -PI, PI)) < 0.12:
		return
	for i in spur.size() - 6:
		if Vector2(p.x - spur[i][0], p.z - spur[i][1]).length() < 0.8 and absf(wrapf(w - spur[i][2], -PI, PI)) < 0.15:
			spur.resize(i + 1)
			break
	spur.append([p.x, p.z, w])


func _nah(lp) -> bool:
	return lp != null and is_instance_valid(lp) and main._flat(lp.global_position).distance_to(main._flat(node.global_position)) < 7.0


func _stapel() -> void:
	if staemme == null:
		return
	var alle: Array[Transform3D] = main.funktionen.fuhrpark.laster_stapel()
	var n := mini(ceili(float(menge) / main.funktionen.fuhrpark.platz("laster") * alle.size()), alle.size())
	staemme.multimesh.instance_count = n
	for k in n:
		staemme.multimesh.set_instance_transform(k, alle[k])


# ---------------------------------------------------------------- Fahren (nur beim Fahrer, aus player._local_move)

## true = der Spieler sitzt im Laster (dann bewegt player.gd ihn nicht selbst)
func faehrt_mich(p, delta: float) -> bool:
	var me := multiplayer.get_unique_id()
	if node == null or platz_von(me) < 0:
		return false
	if fahrer == me:
		_fahren(p, delta)
	p.velocity = Vector3.ZERO
	p.riding = false
	p.global_position = node.global_transform * sitz(platz_von(me))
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
	if absf(speed) > 0.05 and _stoesst(neu):  # auch die Hecke und ein Tor, das noch zu ist
		if absf(speed) > 4.0:
			main.play_sfx("kiste", node.position + Vector3(0, 1, 0), -6.0, 0.8)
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


## Wie weit ist p von der Karosserie weg (0 = drin)?
func _abstand(p: Vector3) -> float:
	var l := node.global_transform.affine_inverse() * p
	return Vector2(maxf(absf(l.x) - 1.35, 0.0), maxf(absf(l.z) - 4.1, 0.0)).length()


## Steht da was (Baum, Haus, Mauer)? Spieler zählen nicht.
func _stoesst(neu: Vector3) -> bool:
	return steckt(Transform3D(node.global_basis, neu))


var im_weg := ""   # woran er zuletzt hing (für die Prüfung)


func steckt(t: Transform3D) -> bool:
	var space := node.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.9, 3.55, 7.8)  # Update 203: bis über die Bügel, damit er nirgends hineinragt
	q.shape = bs
	q.transform = t * Transform3D(Basis(), Vector3(0, 2.225, 0.15))
	q.exclude = [body.get_rid()]
	q.collision_mask = 1  # Affen (Schicht 2) sind keine Mauer: sonst bleibt er vor einem stehen, der auf dem Weg hockt
	for h in space.intersect_shape(q, 8):
		var co = h.get("collider")
		if co and not (co is CharacterBody3D) and not (co is Area3D):
			var form: Node3D = co.shape_owner_get_owner(co.shape_find_owner(int(h.shape))) if co is CollisionObject3D else co
			im_weg = "%s %s" % [co.get_path(), form.global_position]
			return true
	return false


@rpc("any_peer", "call_remote", "unreliable_ordered")
func pos_sync(p: Vector3, ry: float) -> void:
	var s := multiplayer.get_remote_sender_id()
	if s != fahrer and s != 1 or not p.is_finite() or not is_finite(ry):
		return  # nur der Fahrer (oder der Host für Neue) bewegt den Laster
	ziel_pos = Vector3(p.x, 0.0, p.z)
	ziel_ry = ry
	bewegt = true


@rpc("any_peer", "call_local", "unreliable")
func hupe_fx() -> void:
	if main._sender() == fahrer:
		hupen()


func hupen() -> void:
	if headless or node == null:
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = main.sfx["hupe"]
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
	if platz_von(me) >= 0:
		return ["laster", "aus"]
	var pp: Vector3 = main._flat(pos)
	if pp.distance_to(main._flat(node.global_transform * HINTEN)) < 3.2:
		return ["laster", "laden" if main.carry.get(me, 0) > 0 else "hinten" if faehrt() else "ausbau"]
	for t in TUER:
		if pp.distance_to(main._flat(node.global_transform * t)) < 2.2:
			return ["laster", "ein"]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"aus":
			return "[E] Aussteigen" + (("   ·   [Hupe], im Holzhof anhalten = abladen" if main.mobile else "   ·   [WASD] fahren, [Leertaste] hupen, im Holzhof anhalten = abladen") if fahrer == multiplayer.get_unique_id() else "")
		"laden":
			return "[E] Holz auf den Laster laden (%d / %d)" % [menge, main.funktionen.fuhrpark.platz("laster")]
		"ausbau":
			return "[E] Holzlaster ausbauen   (%d / %d)" % [menge, main.funktionen.fuhrpark.platz("laster")]
		"hinten":
			return "[E] Hinten auf dem Holz mitfahren" if hinten.size() < LADEFLAECHE.size() else "Hinten ist kein Platz mehr"
	if helfer == RONNY:
		return "[E] Neben Ronny einsteigen" if beifahrer == 0 else "Vorn sitzt schon jemand, der schreit. Hinten ist Platz"
	if fahrer == 0:
		return "[E] Einsteigen und fahren" if helfer < 0 else "[E] Einsteigen und fahren, %s rutscht zur Seite" % main.berufe.fahrer.wer()
	return "[E] Als Beifahrer mitfahren" if beifahrer == 0 else "Der Laster ist voll besetzt"


func use(t: Array) -> void:
	match str(t[1]):
		"aus":
			req_aussteigen.rpc_id(1)
		"laden":
			req_aufladen.rpc_id(1)
		"ausbau":
			main.funktionen.oeffnen(main.funktionen.fuhrpark, node.global_position)
		"hinten":
			req_hinten.rpc_id(1)
		_:
			req_einsteigen.rpc_id(1)


func _karte() -> void:
	var st = main.stationen
	if st == null:
		return
	var s := "[b]Holzlaster[/b]  ·  Ladung: [b]%d / %d[/b] Stämme\n" % [menge, main.funktionen.fuhrpark.platz("laster")]
	s += "Vorne einsteigen, hinten Holz aus dem Rucksack aufladen.\nOhne Holz auf dem Rücken baust du ihn hinten aus.\nIm Holzhof anhalten: der Laster lädt von selbst ab."
	if fahrer != 0:
		s += "\n[color=#6b4a1e]Am Steuer: [b]%s[/b][/color]" % main._pname(fahrer)
	else:
		s += main.berufe.fahrer.karte() if helfer != RONNY else "\n[color=#6b4a1e]Am Steuer: [b]Ronny[/b]. Wirklich.[/color]"
	st.fremd = [node.global_transform * Vector3(-2.0, 3.6, 0), main.icon_tex("st_truhe"), s]


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_einsteigen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or platz_von(s) >= 0 or main._flat(p.global_position).distance_to(main._flat(node.global_position)) > 7.0:
		return
	if fahrer == 0 and helfer != RONNY:
		fahrer = s
	elif beifahrer == 0:
		beifahrer = s
	else:
		main._tell(s, "Der Laster ist schon voll besetzt.")
		return
	if s == fahrer:
		_spur_merken()
	if s == fahrer and main.carry.get(s, 0) > 0:
		_aufladen(s)  # wer mit vollem Rucksack einsteigt, wirft das Holz gleich hinten drauf
	besetzt.rpc(fahrer, beifahrer, hinten)


## Runde 204: oben auf dem Holz mitfahren, während ein Helfer oder ein Freund fährt
@rpc("any_peer", "call_local", "reliable")
func req_hinten() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or platz_von(s) >= 0 or not faehrt() or hinten.size() >= LADEFLAECHE.size() or main._flat(p.global_position).distance_to(main._flat(node.global_transform * HINTEN)) > 6.0:
		return
	besetzt.rpc(fahrer, beifahrer, hinten + [s])


@rpc("any_peer", "call_local", "reliable")
func req_aussteigen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if s == fahrer:
		fahrer = 0
	elif s == beifahrer:
		beifahrer = 0
	elif not s in hinten:
		return
	besetzt.rpc(fahrer, beifahrer, hinten.filter(func(i): return i != s))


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
	var platz: int = main.funktionen.fuhrpark.platz("laster") - ladung().size()
	if lst.is_empty():
		return
	if platz <= 0:
		main._tell(s, "Der Laster ist voll (%d Stämme). Fahrt ihn zum Holzhof!" % main.funktionen.fuhrpark.platz("laster"))
		return
	var l: Array = ladung().duplicate()
	l.append_array(lst.slice(0, platz))
	main.prog["laster"] = l
	main._set_carry_list(s, lst.slice(platz))
	ladung_fx.rpc(l.size(), mini(lst.size(), platz))
	if lst.size() >= platz:
		main.funktionen.fuhrpark.war_voll("laster")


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
func besetzt(f: int, b: int, h: Array = []) -> void:
	var me := multiplayer.get_unique_id()
	var vorher := platz_von(me)
	var war := vorher >= 0
	var vorher_f := fahrer
	fahrer = f
	beifahrer = b
	hinten = h
	var ist := platz_von(me) >= 0
	var lp = main.local_player
	if fahrer != 0 and fahrer != vorher_f and fahrer != me:
		speed = 0.0
	if lp == null or not is_instance_valid(lp) or war == ist:
		return
	if ist:  # eingestiegen: Kamera hinter den Laster, weiter weg
		if lp.first_person:
			lp.toggle_view()
		cam_alt = [lp.spring.spring_length, lp.spring.position.x]
		lp.arm_ausser(body.get_rid(), true)
		lp.spring.spring_length = 11.0
		lp.spring.position.x = 0.0
		lp.pitch = -0.3
		speed = 0.0
		ziel_pos = node.position
		ziel_ry = node.rotation.y
		main.play_sfx("kiste", node.position + Vector3(0, 1.5, 0), -8.0, 0.8)
		main.notify_local(("Fahr mit dem Joystick. Im Holzhof anhalten = abladen." if main.mobile else "[WASD] fahren, [Leertaste] hupen, [E] aussteigen. Im Holzhof anhalten = abladen.") if fahrer == me else ("Ronny fährt! Mit [Springen] kannst du schreien. Mehr kannst du nicht tun." if main.mobile else "Ronny fährt! Mit [Leertaste] kannst du schreien. Mehr kannst du nicht tun.") if helfer == RONNY else "Du fährst mit. [E] aussteigen.")
	else:  # ausgestiegen: neben die Tür stellen
		if not cam_alt.is_empty():
			lp.kamera_normal()
		lp.arm_ausser(body.get_rid(), false)
		lp.global_position = node.global_transform * (TUER[vorher] if vorher < 2 else HINTEN) + Vector3(0, 0.3, 0)
		lp.velocity = Vector3.ZERO
		if vorher == 0:
			pos_sync.rpc(node.position, node.rotation.y)  # letzte Stelle für alle


@rpc("authority", "call_local", "reliable")
func ladung_fx(n: int, dazu: int) -> void:
	menge = n
	if headless or node == null:
		return
	_stapel()
	var p: Vector3 = node.global_transform * Vector3(0, 2.2, 1.5)
	if dazu > 0:
		main.play_sfx("kiste", p, -7.0, 0.9)
		main.chips(p, Color(0.6, 0.4, 0.22), 8)
		if _nah(main.local_player):
			main.float_text(p + Vector3(0, 1.2, 0), "+%d auf dem Laster (%d / %d)" % [dazu, n, main.funktionen.fuhrpark.platz("laster")], Color(0.95, 0.75, 0.4), 60)


## Host: einem Neuen den Stand schicken
func an_neuen(id: int) -> void:
	if node == null:
		return
	besetzt.rpc_id(id, fahrer, beifahrer, hinten)
	main.berufe.fahrer.an_neuen(id)
	ladung_fx.rpc_id(id, ladung().size(), 0)
	if bewegt:
		pos_sync.rpc_id(id, node.position, node.rotation.y)


## Prüf-Hilfe (--u112check)
func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)


## Host, neue Runde: das alte Holz ist weg (sonst zahlt es die ganze neue Runde), auch auf dem Holzwagen der Waldbahn
func neue_runde() -> void:
	main.prog["laster"] = []
	if main.prog.has("bahn"):
		main.prog.bahn["ladung"] = []
	ladung_fx.rpc(0, 0)
