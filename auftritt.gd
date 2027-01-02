extends "res://zielmodul.gd"
## Update 224: Großer Auftritt am Kleiderschrank. Wer sich etwas Neues ausgesucht hat, verschwindet hinter dem roten Vorhang, Sachen fliegen heraus,
## der Vorhang geht auf, und er stellt sich vor den Spiegel. Alle im Camp sehen es. Loslaufen bricht ab. kleiderschrank.gd ruft los().

const R := 1.35
const MITTE := Vector3(0, 2.33, -0.55)   # Mitte des Bogens, am Schrank
const BAHNEN := 14
const DRIN := Vector3(0, 0.05, -1.3)
const SPIEGEL := Vector3(2.15, 0.05, -1.55)
const ZU := 0.5
const AUF := 3.3
const GEHT := 3.9
const STEHT := 5.0
const DREHT := 5.9
const ENDE := 8.2
const SACHEN := ["WurfHemd", "WurfSocke", "WurfHose", "WurfSchal", "WurfSocke", "WurfHemd", "WurfSocke"]
const DRINNEN := ["Uff! Wer hat das so eng gemacht?", "Das ist doch ein Ärmel! Oder?", "Aua. Der Bügel war noch drin.", "Nein. Nein. Auch nein. Oh!"]
const STOLZ := ["Ja. Genau so ein Typ bin ich.", "Hallo, schöner Mensch!", "Die Bäume werden Augen machen.", "Von hinten auch gut? Bestimmt."]

var bahnen: Array = []
var lauf := {}               # {p: peer, t, w: Sätze, geworfen}
var zu := 0.0


func _wurzel() -> Node3D:
	return main.schrank.root if main.schrank else null


func _vorhang() -> void:
	var w := _wurzel()
	fk.teil(w, "leben224", "VorhangStange", MITTE).visibility_range_end = 60.0
	for i in BAHNEN:
		var b: Node3D = fk.teil(w, "leben224", "VorhangBahn", MITTE)
		b.visibility_range_end = 60.0
		bahnen.append(b)
	_falten(0.0, 0.0)


## zu 0 = an beide Seiten gerafft, 1 = rundherum zu. wackel: innen stößt jemand dagegen
func _falten(k: float, wackel: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in BAHNEN:
		var halb := BAHNEN / 2
		var links := i >= halb
		var j := BAHNEN - 1 - i if links else i
		var a := lerpf(0.03 + j * 0.035, (j + 0.5) * PI / BAHNEN, k)
		if links:
			a = PI - a
		var b: Node3D = bahnen[i]
		var r := R + wackel * 0.1 * maxf(0.0, sin(t * 11.0 + i * 1.7))
		b.position = MITTE + Vector3(cos(a) * r, 0, -sin(a) * r)
		b.rotation = Vector3(wackel * 0.07 * sin(t * 9.0 + i), a - PI / 2, 0)
		b.scale.x = lerpf(0.45, 1.0, k)


func los() -> void:
	if lauf.is_empty():
		req_auftritt.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_auftritt() -> void:
	if not host() or not lauf.is_empty() or _wurzel() == null:
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p and main._flat(p.global_position).distance_to(main._flat(_wurzel().global_position)) < 5.0:
		auftritt_fx.rpc(s, randi() % DRINNEN.size(), randi() % STOLZ.size())


@rpc("authority", "call_local", "reliable")
func auftritt_fx(peer: int, a: int, b: int) -> void:
	lauf = {"p": peer, "t": 0.0, "a": a, "b": b, "n": 0, "sagt": 0}
	if headless:
		return
	main.play_sfx("stoff", _wurzel().to_global(MITTE), 0.0, 0.8)
	fk.team.quatsch.tun[peer] = {"art": "fn", "t": 0.0, "dauer": ENDE, "f": _pose}
	if peer == main._my_id():
		var c: Camera3D = main.schrank.cam
		c.fov = 50.0
		c.look_at_from_position(_wurzel().to_global(Vector3(0.9, 1.75, -6.2)), _wurzel().to_global(Vector3(0.9, 1.15, -0.8)))
		c.current = true
		main.local_player.model.visible = true


func _ort(t: float) -> Vector3:
	return DRIN.lerp(SPIEGEL, smoothstep(GEHT, STEHT, t))


func _process(delta: float) -> void:
	if main == null or not main.in_game or _wurzel() == null:
		lauf = {}
		bahnen = [] if _wurzel() == null else bahnen
		return
	if headless:
		if not lauf.is_empty():
			lauf.t += delta
			if lauf.t > ENDE:
				lauf = {}
		return
	if bahnen.is_empty():
		_vorhang()
	if lauf.is_empty():
		return
	var p = main._player(lauf.p)
	lauf.t += delta
	var t: float = lauf.t
	var ich: bool = lauf.p == main._my_id()
	zu = smoothstep(0.0, ZU, t) * (1.0 - smoothstep(AUF, AUF + 0.5, t))
	_falten(zu, 1.0 if t > ZU and t < AUF else 0.0)
	if p == null or t > ENDE or ich and t > 0.4 and (main.overlay_kind != "" or Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5):
		_schluss(ich)
		return
	if ich:
		p.global_position = _wurzel().to_global(_ort(t))
		p.velocity = Vector3.ZERO
	if t > 0.7 + lauf.n * 0.37 and lauf.n < SACHEN.size():
		_wirf(lauf.n)
		lauf.n += 1
	for s in [[1, 1.0, DRINNEN[lauf.a], 2.0], [2, AUF + 0.3, "Tadaa!", 1.4], [3, DREHT + 0.3, STOLZ[lauf.b], 2.2]]:
		if lauf.sagt < s[0] and t > s[1]:
			lauf.sagt = s[0]
			fk.team.quatsch.sagen(lauf.p, tr(s[2]), s[3])
			if s[0] == 2:
				main.play_sfx("stoff", p.global_position, 0.0, 1.1)
				main.play_sfx("perfekt", p.global_position, -6.0)
				main.chips(p.global_position + Vector3(0, 1.9, 0), Color(1, 0.85, 0.35), 18)


func _schluss(ich: bool) -> void:
	var war: int = lauf.p
	lauf = {}
	_falten(0.0, 0.0)
	if fk.team.quatsch.tun.get(war, {}).get("f", Callable()) == _pose:
		fk.team.quatsch.tun.erase(war)
	if ich and main.schrank.cam.current:
		var lp = main.local_player
		main.schrank.cam.current = false
		lp.cam.current = true
		lp.yaw = _wurzel().global_rotation.y
		lp.model.visible = not lp.first_person


## Ein Stück fliegt über den Vorhang, landet auf der Wiese und ist nach einer Weile aufgeräumt
func _wirf(k: int) -> void:
	var w := _wurzel()
	var n: Node3D = fk.teil(w, "leben224", SACHEN[k], Vector3(0, 1.4, -1.0))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := -1.0 if k % 2 else 1.0
	var von := Vector3(0.3 * s, 1.5, -1.1)
	var nach := Vector3(s * (0.7 + 0.35 * (k % 4)), 0.06, -2.55 - 0.3 * (k % 3))
	var dreh := randf_range(4.0, 9.0) * s
	var tw := n.create_tween()
	tw.tween_method(func(t: float):
		n.position = von.lerp(nach, t) + Vector3(0, sin(t * PI) * (1.9 - t * 0.6), 0)
		n.rotation = Vector3((1.0 - t) * dreh, dreh * 0.5 * t, (1.0 - t) * 3.0), 0.0, 1.0, 0.9)
	tw.tween_interval(5.5)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(n.queue_free)
	main.play_sfx("stoff", w.to_global(von), -4.0, randf_range(1.2, 1.6))


## Hinter dem Vorhang zappelt er, dann geht er zum Spiegel, schaut hinein, dreht sich um und stemmt die Hände in die Hüften
func _pose(p: Node3D, t: float) -> void:
	if lauf.is_empty():
		return
	var ry := 0.0
	var y := 0.0
	p.arm_l.rotation = Vector3.ZERO
	p.arm_r.rotation = Vector3.ZERO
	p.leg_l.rotation = Vector3.ZERO
	p.leg_r.rotation = Vector3.ZERO
	p.head.rotation = Vector3.ZERO
	if t < AUF:
		ry = sin(t * 5.0) * 0.8
		y = absf(sin(t * 9.0)) * 0.1
		p.arm_l.rotation = Vector3(2.4 + sin(t * 12.0) * 0.6, 0, -0.3)
		p.arm_r.rotation = Vector3(2.2 + cos(t * 11.0) * 0.7, 0, 0.3)
	elif t < GEHT:
		p.arm_l.rotation.z = -1.9   # Tadaa, Arme weit
		p.arm_r.rotation.z = 1.9
	elif t < STEHT:
		var d := SPIEGEL - DRIN
		ry = atan2(-d.x, -d.z)
		p.leg_l.rotation.x = sin(t * 11.0) * 0.55
		p.leg_r.rotation.x = -sin(t * 11.0) * 0.55
		p.arm_l.rotation.x = -sin(t * 11.0) * 0.4
		p.arm_r.rotation.x = sin(t * 11.0) * 0.4
	elif t < DREHT:
		ry = PI
		p.head.rotation = Vector3(0, sin(t * 5.0) * 0.4, 0.15 * sin(t * 3.0))
		p.arm_r.rotation = Vector3(2.6, 0, 0.5)   # Haare zurecht
	else:
		ry = lerp_angle(PI, 0.25, smoothstep(DREHT, DREHT + 0.4, t))
		p.arm_l.rotation = Vector3(0.35, 0, -0.75)
		p.arm_r.rotation = Vector3(0.35, 0, 0.75)
		p.head.rotation = Vector3(0.18, 0.1 * sin(t * 2.0), 0)
		y = absf(sin((t - DREHT) * 4.0)) * 0.05
	p.model.global_rotation = Vector3(0, _wurzel().global_rotation.y + ry, 0)
	p.model.position.y = y


func selbsttest() -> Array:
	var f := []
	if _wurzel() == null:
		return ["auftritt: kein Schrank"]
	for s in SACHEN + ["VorhangBahn", "VorhangStange"]:
		if main.glb_mesh("res://models/leben224.glb", s) == null:
			f.append("auftritt " + s)
	var alt: Vector3 = main.local_player.global_position
	lauf = {}
	req_auftritt()
	if not lauf.is_empty() and main._flat(alt).distance_to(main._flat(_wurzel().global_position)) > 5.0:
		f.append("auftritt von weit weg")
	lauf = {}
	main.local_player.global_position = _wurzel().to_global(DRIN)
	req_auftritt()
	if lauf.get("p", 0) != 1:
		f.append("auftritt beginnt nicht")
	lauf = {}
	main.local_player.global_position = alt
	return f


func posen() -> void:
	for e in [["zu", 2.1], ["tadaa", 3.85], ["spiegel", 5.5], ["stolz", 7.0]]:
		main.shot_posen.append(["auftritt_" + e[0], func():
			main.open_overlay("")
			main.day_time = 0.45
			if lauf.is_empty():
				main.local_player.global_position = _wurzel().to_global(DRIN)
				req_auftritt()
			while not lauf.is_empty() and lauf.t < e[1]:
				await get_tree().process_frame])
