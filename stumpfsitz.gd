extends "res://wald216.gd"
## Update 223: Stümpfe sind zu etwas gut. [Strg] an einem Stumpf: hinsetzen. Die Axt steckt so lange locker im Holz, und was du auf dem Rücken hast,
## liegt ordentlich daneben. Auf dicke Stümpfe passen zwei und mehr. Loslaufen oder springen = aufstehen, alles kommt wieder mit.
## Der Host vergibt die Plätze: sitzt {Spieler: [Stumpf, Richtung]}.

const HUEFTE := 0.52
const WEIT := 2.6
const PLATZ_M := 0.85          # so viel Abstand brauchen zwei Hintern
const LIEGT := 6               # so viele Stämme sieht man daneben
const RUF := ["Ahhh.", "Kurz sitzen. Nur kurz.", "Mein Hintern sagt danke."]

var sitzt := {}
var bild := {}                 # Spieler -> [Axt, Stapel, Zahl der Stämme]
var ruf_ms := 0


func hoehe(i: int) -> float:   # wie in main.tree_teile
	return minf(0.9, main.tree_h(i) * 0.12)


func ort(s: Array) -> Transform3D:
	var i := int(s[0])
	var v := Vector3(sin(float(s[1])), 0, cos(float(s[1])))
	return Transform3D(Basis(Vector3.UP, float(s[1]) + PI), main.tree_pos(i) + v * maxf(0.0, main.tree_r(i) - 0.12) + Vector3(0, hoehe(i) - HUEFTE, 0))


func taugt(i: int) -> bool:
	return i >= 0 and i < main.t_state.size() and main.t_state[i] == 1 and hoehe(i) > 0.22 and main.tree_r(i) > 0.22 and main.t_zone[i] >= 1 and main.t_zone[i] <= int(main.unlocked_zone)


func ich_sitze() -> bool:
	return sitzt.has(main._my_id())


func axt_weg(peer: int) -> bool:
	return sitzt.has(peer) or fk.stumpf.zieht.has(peer)


@rpc("any_peer", "call_local", "reliable")
func req_sitz(i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server():
		return
	if i < 0:
		sitzt.erase(s)
	elif taugt(i) and darf(s, main.tree_pos(i), WEIT + main.tree_r(i) + 1.0):
		var p = main._player(s)
		var ab_: Vector3 = main._flat(p.global_position) - main.tree_pos(i)
		var neu := [i, atan2(ab_.x, ab_.z)]
		if p.riding or sitzt.keys().any(func(k): return k != s and ort(sitzt[k]).origin.distance_to(ort(neu).origin) < PLATZ_M):
			return
		sitzt[s] = neu
	sitz_fx.rpc(sitzt)


@rpc("authority", "call_local", "reliable")
func sitz_fx(d: Dictionary) -> void:
	var war := sitzt if not multiplayer.is_server() else {}
	sitzt = d
	var ich: int = main._my_id()
	if sitzt.has(ich) and not war.has(ich) and not bild.has(ich):
		main.local_player.yaw = ort(sitzt[ich]).basis.get_euler().y


func fuer_neue(id: int) -> void:
	if not sitzt.is_empty():
		sitz_fx.rpc_id(id, sitzt)


## player._local_move: bleibt sitzen, bis er loslaufen oder springen will
func haelt(p: CharacterBody3D) -> bool:
	if not sitzt.has(p.peer_id):
		return false
	var s: Array = sitzt[p.peer_id]
	if not taugt(int(s[0])) or p.riding or p._playing() and (Input.is_action_just_pressed("jump") or Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5):
		sitzt.erase(p.peer_id)
		req_sitz.rpc_id(1, -1)
		var v := Vector3(sin(float(s[1])), 0, cos(float(s[1])))
		p.global_position = main.tree_pos(int(s[0])) + v * (main.tree_r(int(s[0])) + 0.6) + Vector3(0, 0.1, 0)
		return false
	p.global_position = ort(s).origin
	p.velocity = Vector3.ZERO
	p.pivot.rotation = Vector3(p.MOB_PITCH, 0, 0) if p.mob else Vector3(p.pitch, p.yaw, 0)
	return true


func _process(_delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null:
		return
	if multiplayer.is_server():
		for s in sitzt.keys():
			if main._player(s) == null or not taugt(int(sitzt[s][0])):
				sitzt.erase(s)
				sitz_fx.rpc(sitzt)
	if headless:
		return
	if Input.is_action_just_pressed("schleichen") and not ich_sitze() and main.overlay_kind == "" and main.local_player._playing():
		var t: Array = fk.stumpf.target(main.local_player.global_position)
		if not t.is_empty() and taugt(int(t[1])):
			req_sitz.rpc_id(1, int(t[1]))
	for s in sitzt:
		if not bild.has(s):
			_hinlegen(s)
	for s in bild.keys():
		if not sitzt.has(s):
			_aufheben(s)


func _hinlegen(s: int) -> void:
	var p = main._player(s)
	if p == null or ich_ab(main.tree_pos(int(sitzt[s][0]))) > 90.0:
		return
	var i := int(sitzt[s][0])
	var o: Transform3D = ort(sitzt[s])
	var rechts: Vector3 = o.basis.x
	var r: float = main.tree_r(i)
	var oben := Vector3(0, hoehe(i), 0)
	var axt := MeshInstance3D.new()
	axt.mesh = p.axt_netz()
	axt.scale = Vector3.ONE * 1.3
	main.add_child(axt)
	var wo: Vector3 = main.tree_pos(i) + oben + (o.origin - main.tree_pos(i)) * Vector3(0.3, 0, 0.3) + rechts * clampf(r - 0.05, 0.28, 0.6)
	var dreh := Vector3(-PI / 2 - 0.75, o.basis.get_euler().y + PI / 2, 0)
	axt.rotation = dreh  # Klinge (-Z) nach unten, der Stiel zeigt schräg nach oben weg
	var kopf: AABB = axt.mesh.get_aabb()
	wo -= axt.basis * Vector3(0, kopf.end.y - 0.12, kopf.position.z + 0.07)  # die Schneide steckt im Holz
	bogen(axt, p.global_position + Vector3(0, 1.3, 0), wo, 0.7, 0.35, func():
		main.play_sfx("chop", wo, -2.0, 1.1)
		main.chips(wo, Color(0.6, 0.42, 0.25), 8)
		var fest := axt.basis
		axt.create_tween().tween_method(func(w: float): axt.basis = fest * Basis(Vector3.RIGHT, 0.14 * w * sin(w * 20.0)), 1.0, 0.0, 0.6))
	var st := Node3D.new()
	main.add_child(st)
	st.global_transform = Transform3D(o.basis, main.tree_pos(i) - rechts * (r + 0.55))
	var n: int = mini(int(main.carry.get(s, 0)), LIEGT)
	for k in n:
		var l := MeshInstance3D.new()
		var q: MeshInstance3D = p.back_logs[mini(k, p.back_logs.size() - 1)]
		var z := CylinderMesh.new()
		z.top_radius = 0.14
		z.bottom_radius = 0.14
		z.height = 1.1
		z.radial_segments = 8
		l.mesh = z
		l.material_override = q.material_override
		st.add_child(l)
		l.rotation.x = PI / 2
		var hin := st.to_global(Vector3(-0.29 * ((k % 3) + 0.5 * (k / 3)), 0.14 + 0.25 * (k / 3), 0))
		bogen(l, p.global_position + Vector3(0, 1.2, 0), hin, 0.5, 0.3 + 0.07 * k, func(): main.play_sfx("plumps", hin, -8.0, 1.3))
	var gepaeck: Dictionary = fk.stimmung.sack.wer.get(s, {})
	if not gepaeck.is_empty() and is_instance_valid(gepaeck.sack) and gepaeck.z > fk.stimmung.sack.AB:  # der dicke Sack steht dahinter
		var sack: Node3D = gepaeck.sack.duplicate()
		st.add_child(sack)
		sack.visible = true
		sack.rotation = Vector3.ZERO
		var ab_: Vector3 = st.to_global(Vector3(-0.5, 0.1 * sack.scale.y, 1.3))
		bogen(sack, p.global_position + Vector3(0, 0.6, 0), ab_, 0.4, 0.45, func(): main.play_sfx("plumps", ab_, -4.0, 0.8))
	bild[s] = [axt, st]
	main.play_sfx("stoff", p.global_position, 0.0, 0.8)
	if s == main._my_id() and Time.get_ticks_msec() > ruf_ms:
		ruf_ms = Time.get_ticks_msec() + 240000
		main.float_text(p.global_position + o.basis.z * -0.9 + Vector3(0, 1.0, 0), RUF.pick_random(), Color(1, 0.95, 0.8), 44)


func _aufheben(s: int) -> void:
	for n in bild[s]:
		if is_instance_valid(n):
			n.queue_free()
	bild.erase(s)
	var p = main._player(s)
	if p:
		p.shown_tier = -1  # Werkzeug wieder in die Hand
		p.shown_sammel = -9
		main.play_sfx("stoff", p.global_position, -2.0, 1.2)


## player._update_visuals: der Rücken ist leer, die Hände liegen auf den Knien
func haltung(p: Node3D) -> void:
	if not sitzt.has(p.peer_id):
		return
	for l in p.back_logs:
		l.visible = false
	var gepaeck: Dictionary = fk.stimmung.sack.wer.get(p.peer_id, {})  # auch der dicke Sack ist abgelegt
	if not gepaeck.is_empty() and is_instance_valid(gepaeck.sack):
		gepaeck.sack.visible = false
	if p.emote_t <= 0.0:
		p.arm_l.rotation.x = 0.75
		p.arm_r.rotation.x = 0.75
		p.bew.elle = Vector2(0.35, 0.35)
		p.head.rotation.x = 0.08 + sin(Time.get_ticks_msec() * 0.0009) * 0.06


func selbsttest() -> Array:
	var f := []
	var i := -1
	for k in main.t_state.size():
		if main.t_state[k] == 0 and main.t_zone[k] == 1 and main.tree_r(k) > 0.3 and minf(0.9, main.tree_h(k) * 0.12) > 0.3:
			i = k
			break
	if i < 0:
		return f
	var p = main.local_player
	var alt: Vector3 = p.global_position
	main.t_state[i] = 1
	p.global_position = main.tree_pos(i) + Vector3(main.tree_r(i) + 1.0, 0.1, 0)
	ms.clear()
	req_sitz(i)
	if not ich_sitze() or not haelt(p) or absf(p.global_position.y - (hoehe(i) - HUEFTE)) > 0.01:
		f.append("stumpfsitz: sitzt nicht")
	main.t_state[i] = 3
	if haelt(p) or ich_sitze():
		f.append("stumpfsitz: bleibt ohne Stumpf sitzen")
	main.t_state[i] = 0
	p.global_position = alt
	return f


func posen() -> void:
	for w in [["duenn", 1, 3], ["dick", 2, 6], ["ich", 2, 6]]:
		main.shot_posen.append(["stumpfsitz_" + w[0], func():
			main.day_time = 0.45
			main.draussen.klima.force = "trocken"
			var o: Vector3 = main._at_q(main.trail_angle(1, lerpf(main.ZR[1], main.ZR[2], 0.4)), lerpf(main.ZR[1], main.ZR[2], 0.4))
			var b: Array = main._trees_near(o, 45.0)
			b.sort_custom(func(a, c): return main.tree_r(a) < main.tree_r(c))
			b = b.filter(func(k): return main.tree_r(k) > 0.3 and minf(0.9, main.tree_h(k) * 0.12) > 0.3)
			var i: int = b[0] if int(w[1]) == 1 else b[-1]
			main.set_tree_states(PackedInt32Array([i]), 1)
			var im_weg: Array = main._trees_near(main.tree_pos(i), 7.0).filter(func(k): return k != i)
			main.set_tree_states(PackedInt32Array(im_weg), 2)
			var v: Vector3 = (o - main.tree_pos(i)).normalized()
			main._pose(main.tree_pos(i) + v * (main.tree_r(i) + 1.2), main.tree_pos(i), -0.25)
			main._set_carry_list(main._my_id(), range(int(w[2])).map(func(_k): return [2, 1.0, 1]))
			if w[0] == "ich":
				main.local_player.cam.current = true
			else:
				aussen(main.tree_pos(i) + v.rotated(Vector3.UP, 0.5) * (main.tree_r(i) + 4.2) + Vector3(0, 1.8, 0), main.tree_pos(i) + Vector3(0, 0.8, 0))
			await get_tree().create_timer(1.5).timeout
			main.local_player.global_position = main.tree_pos(i) + v * (main.tree_r(i) + 1.0) + Vector3(0, 0.1, 0)
			ms.clear()
			req_sitz(i)
			await get_tree().create_timer(1.6).timeout])
