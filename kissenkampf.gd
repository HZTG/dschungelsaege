extends "res://kurspiel.gd"
## Runde 219 (Idee i41): Kissenschlacht im Baumhaus. Bis zu vier Leute gegen Tiere im Schlafanzug, immer mindestens vier Kämpfer. Eine Taste haut zu,
## und bei jedem Treffer fliegen Federn. Sie bleiben am Getroffenen kleben, und wer am Ende die meisten hat, läuft als Huhn herum: Kamm, Schnabel, Gegacker.
## Der Host rechnet Treffer und Tiere (12-mal je Sekunde an alle). Kämpfer sind Spieler-Nummern, Tiere sind -1 bis -3.
## Stand: prog.kur.kissen {Name: Siege}, prog.kur.huhn {Name: wie oft Huhn}

const HOCH := 3.2              # Boden vom Baumhaus
const HX := 4.9
const HZ := 3.4
const DAUER := 60.0
const WEITE := 2.3
const TIERE_ := [["Schnuffel", "faultier", 1.5, 3], ["Bongo", "affe", 3.6, 1], ["Kapitän Gähn", "pingu", 3.0, 1]]   # Name, Art, Tempo, Federn je Treffer
const TRIFFT := ["Gute Nacht!", "Das war fürs Schnarchen!", "Kopf hoch! Ach nein, runter!", "Ich bin müde, aber BÖSE!", "Mit Daunen! Extra weich!"]
const AUA := ["Meine Frisur!", "Ich hatte gerade geträumt!", "Das sage ich Mama!", "Feder im Schnabel!", "Autsch! Also, puff!"]

var bots: Array = []           # {p, v, cd, schlag, um}
var figs: Array = []
var federn := {}               # Kämpfer -> abbekommen
var hiebe := {}                # Host: Kämpfer -> gelandet
var klebt := {}                # Bild: Kämpfer -> Knoten
var kissen := {}               # Bild: Spieler -> Knoten
var schlag_ms := {}            # Kämpfer -> ms vom letzten Hieb
var huhn := 0                  # dieser Kämpfer ist gerade das Huhn
var huhn_teile: Array = []
var send_t := 0.0
var gack_t := 0.0
var tafel_: Label3D
var schnee: CPUParticles3D
var satz_t := 5.0
var war_ego := false           # wer aus den eigenen Augen schaut, sieht sonst weder Kissen noch Huhn


func _init() -> void:
	super()
	ort = Vector3(27, 0, -4)
	ort_ry = PI * 0.5
	weit = 13.0
	titel = "Kissenschlacht"


func aufbau() -> void:
	modell("k_baumhaus")
	var k: Node3D = fk.kollision(node, [[Vector3(11.0, 0.3, 8.4), Vector3(0, 3.05, 0)], [Vector3(11.0, 1.6, 0.2), Vector3(0, 4.0, 4.05)], [Vector3(0.2, 1.6, 8.4), Vector3(-5.45, 4.0, 0)], [Vector3(0.2, 1.6, 8.4), Vector3(5.45, 4.0, 0)],
		[Vector3(9.2, 1.6, 0.2), Vector3(-0.95, 4.0, -4.05)], [Vector3(2.4, 3.0, 2.4), Vector3(0, 1.5, 0.6)]])
	var cs := CollisionShape3D.new()   # die Rampe
	var b := BoxShape3D.new()
	b.size = Vector3(1.8, 0.2, 7.4)
	cs.shape = b
	cs.position = Vector3(4.75, 1.52, -7.05)
	cs.rotation.x = -atan2(3.25, 6.0)
	k.add_child(cs)
	for q in [[-4.3, 1], [-2.4, 7], [2.4, 2]]:
		modell("k_bett_%d" % q[1], Vector3(q[0], HOCH, 2.75), node, 0.95)
	tafel_ = tafel_schild(Vector3(2.6, 0, -8.4), 0.0)
	_schild()
	figs = []
	klebt = {}
	kissen = {}
	huhn_teile = []
	if headless:
		return
	for i in 3:
		var f: Dictionary
		match TIERE_[i][1]:
			"faultier": f = tier("faultier", Vector3.ZERO, 0.0, 1.35)
			"affe": f = affe()
			"pingu": f = pingu(Vector3.ZERO, 0.0, 1.35)
		modell("k_muetze_%d" % i, {"faultier": Vector3(0, 0.26, 0), "affe": Vector3(0, 0.12, 0), "pingu": Vector3(0, 0.12, 0)}[f.art], f.kopf, 0.9)
		var hand := modell("k_kissen_%d" % i, {"faultier": Vector3(0.05, -0.75, -0.1), "affe": Vector3(0, -0.5, 0), "pingu": Vector3(0.4, 0.75, -0.25)}[f.art], f.arm_r if f.has("arm_r") else f.k, 0.8)
		f["kissen"] = hand
		figs.append(f)
	schnee = CPUParticles3D.new()
	schnee.emitting = false
	schnee.amount = 26 if main.mobile else 60
	schnee.lifetime = 3.6
	schnee.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	schnee.emission_box_extents = Vector3(4.6, 0.6, 3.4)
	schnee.gravity = Vector3(0, -0.8, 0)
	schnee.direction = Vector3(1, 0.4, 0)
	schnee.spread = 180.0
	schnee.initial_velocity_max = 1.4
	schnee.angular_velocity_max = 160.0
	schnee.particle_flag_rotate_y = true
	schnee.angle_max = 360.0
	schnee.mesh = KM.netz("k_feder")
	schnee.material_override = main.zonen.blick_stoff
	schnee.position = Vector3(0, HOCH + 2.3, 0)
	node.add_child(schnee)
	_ruhe()


func _schild() -> void:
	if tafel_ == null:
		return
	var h: Dictionary = weiss("huhn", {})
	var wer := ""
	for n in h:
		if wer == "" or int(h[n]) > int(h[wer]):
			wer = n
	tafel_.text = tr("KISSENSCHLACHT\nBitte Schuhe\nausziehen.\nUnd den Verstand.") if wer == "" else tr("KISSENSCHLACHT\nOberhuhn bisher:\n%s (%d Mal)") % [wer, int(h[wer])]


func _ruhe() -> void:   # ohne Spiel sitzen sie auf der Bettkante
	bots = []
	for i in 3:
		bots.append({"p": Vector2([-4.3, -2.4, 2.4][i], 1.25), "v": Vector2.ZERO, "cd": 0.0, "ziel": 0})


func name_von(k: int) -> String:
	return main._pname(k) if k > 0 else str(TIERE_[-1 - k][0])


## Ort eines Kämpfers im Baumhaus
func platz_von(k: int) -> Vector2:
	if k < 0:
		return bots[-1 - k].p if -1 - k < bots.size() else Vector2.ZERO
	var p = main._player(k)
	var l := hier(p.global_position) if p else Vector3.ZERO
	return Vector2(l.x, l.z)


func kaempfer() -> Array:
	return spieler + range(1, int(d[0]) + 1).map(func(i): return -i)


# ---------------------------------------------------------------- Host

func los() -> void:
	federn = {}
	hiebe = {}
	bots = []
	var n := clampi(4 - spieler.size(), 1, 3)
	for i in n:
		bots.append({"p": Vector2(-3.0 + 3.0 * i, -2.0), "v": Vector2.ZERO, "cd": randf_range(0.8, 1.6), "ziel": 0})
	setze("bereit", spieler, [n])


func host(delta: float) -> void:
	match phase:
		"bereit":
			if uhr > 3.0:
				setze("kampf", spieler, d)
		"kampf":
			_kampf(delta)
			if uhr > DAUER:
				_ende()
		"ende":
			if uhr > 9.0:
				setze("", [], [])
	if phase in ["bereit", "kampf"]:
		send_t -= delta
		if send_t <= 0.0:
			send_t = 0.083
			var a := PackedFloat32Array()
			for b in bots:
				a.append_array(PackedFloat32Array([b.p.x, b.p.y, b.v.x, b.v.y]))
			tiere_fx.rpc(a)


func _kampf(delta: float) -> void:
	for i in bots.size():
		var b: Dictionary = bots[i]
		b.cd -= delta
		var best := 1e9
		var opfer := 0
		for k in kaempfer():
			if k == -1 - i:
				continue
			var ab_: float = platz_von(k).distance_to(b.p) + (1.8 if k < 0 else 0.0) + (3.0 if k == b.ziel else 0.0)   # nicht immer denselben hauen
			if ab_ < best:
				best = ab_
				opfer = k
		if opfer == 0:
			continue
		var zu: Vector2 = platz_von(opfer) - b.p
		var soll := zu.normalized() * float(TIERE_[i][2]) if zu.length() > 1.4 else Vector2(-zu.y, zu.x).normalized() * 0.8
		b.v = (b.v as Vector2).move_toward(soll, delta * 12.0)
		b.p = (b.p + b.v * delta).clamp(Vector2(-HX, -HZ), Vector2(HX, 1.4))
		if b.cd <= 0.0 and zu.length() < 1.9:
			b.cd = randf_range(1.1, 2.0) * (1.7 if i == 0 else 1.0)
			b.ziel = opfer
			treffer(-1 - i, opfer, int(TIERE_[i][3]))


## Kämpfer von trifft opfer (0 = daneben)
func treffer(von: int, opfer: int, n := 1) -> void:
	if opfer != 0:
		federn[opfer] = int(federn.get(opfer, 0)) + n
		hiebe[von] = int(hiebe.get(von, 0)) + 1
		if opfer < 0:
			var b: Dictionary = bots[-1 - opfer]
			b.v = (b.p - platz_von(von)).normalized() * 9.0
			b.cd = maxf(b.cd, 0.5)
	hau_fx.rpc(von, opfer, int(federn.get(opfer, 0)))


## Wen trifft ein Hieb von o in Richtung ri? 0 = niemand
func getroffen(von: int, o: Vector2, ri: Vector2) -> int:
	var best := WEITE
	var wer := 0
	for k in kaempfer():
		var zu := platz_von(k) - o
		if k != von and zu.length() < best and (zu.length() < 0.7 or zu.normalized().dot(ri) > 0.25):
			best = zu.length()
			wer = k
	return wer


@rpc("any_peer", "call_local", "reliable")
func req_hau(yaw: float) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or phase != "kampf" or not s in spieler or not is_finite(yaw):
		return
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(schlag_ms.get(-1000 - s, -9999)) < 420:
		return
	schlag_ms[-1000 - s] = jetzt
	var ri := Basis(Vector3.UP, yaw - ort_ry) * Vector3(0, 0, -1)
	treffer(s, getroffen(s, platz_von(s), Vector2(ri.x, ri.z).normalized()))


func _ende() -> void:
	var l := []
	for k in kaempfer():
		l.append([name_von(k), int(hiebe.get(k, 0)), int(federn.get(k, 0)), k])
	l.sort_custom(func(a, b): return a[1] - a[2] > b[1] - b[2])
	var h := 0
	for x in l:
		if h == 0 or int(x[2]) > int(federn.get(h, 0)):
			h = x[3]
	for s in spieler:
		lohn(s, "kissen", 4.0 if l[0][3] == s else 1.5, "Du bist der Kissen-König. Schlaf gut. Mit einem Auge offen." if l[0][3] == s else "Schöne Schlacht. Du hast da noch eine Feder. Und da. Und da.")
	if l[0][3] > 0:
		_plus("kissen", l[0][0])
	if h > 0:
		_plus("huhn", name_von(h))
	setze("ende", spieler, [d[0], l, h])


func _plus(k: String, nm: String) -> void:
	var a: Dictionary = weiss(k, {}).duplicate()
	a[nm] = int(a.get(nm, 0)) + 1
	merken(k, a)


func _process(delta: float) -> void:
	super(delta)
	if huhn != 0 and phase == "" and (node == null or uhr > 80.0 or main._player(huhn) == null and huhn > 0 or huhn > 0 and not talort().innen(main._player(huhn).global_position)):
		_kein_huhn()


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_remote", "unreliable_ordered")
func tiere_fx(a: PackedFloat32Array) -> void:
	if a.size() % 4 != 0 or a.size() > 12 or not Array(a).all(func(x): return is_finite(x)):
		return
	while bots.size() < a.size() / 4:
		bots.append({"p": Vector2.ZERO, "v": Vector2.ZERO, "cd": 0.0, "ziel": 0})
	for i in a.size() / 4:
		var q := Vector2(a[i * 4], a[i * 4 + 1])
		bots[i].p = q if q.distance_to(bots[i].p) > 2.5 else (bots[i].p as Vector2).lerp(q, 0.5)
		bots[i].v = Vector2(a[i * 4 + 2], a[i * 4 + 3])


@rpc("authority", "call_local", "reliable")
func hau_fx(von: int, opfer: int, n: int) -> void:
	schlag_ms[von] = Time.get_ticks_msec()
	if opfer != 0:
		federn[opfer] = n
	if headless or node == null:
		return
	var o := platz_von(opfer if opfer != 0 else von)
	var p := Vector3(o.x, HOCH + 1.1, o.y)
	ton("st_wusch" if opfer == 0 else "slap", p, -4.0, 0.8 if opfer else 1.2)
	if opfer == 0:
		return
	ton("stoff", p, 2.0, 0.8)
	_puff(welt(p))
	_kleben(opfer, n)
	if opfer == ich_id():
		main.local_player.push = (main.local_player.global_position - welt(Vector3(platz_von(von).x, HOCH, platz_von(von).y))).normalized() * 6.0
		main.local_player.shake(0.25)
	if von < 0 and randf() < 0.35 and -1 - von < figs.size():
		rede(figs[-1 - von], 2.0, TRIFFT.pick_random(), 1.8)
	elif opfer < 0 and randf() < 0.35 and -1 - opfer < figs.size():
		rede(figs[-1 - opfer], 2.0, AUA.pick_random(), 1.8)


## Federn, die herumfliegen: ein Stoß aus wenigen Teilchen
func _puff(p: Vector3) -> void:
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.explosiveness = 0.95
	c.amount = 14
	c.lifetime = 1.5
	c.mesh = KM.netz("k_feder")
	c.material_override = main.zonen.blick_stoff
	c.direction = Vector3.UP
	c.spread = 85.0
	c.initial_velocity_min = 2.0
	c.initial_velocity_max = 4.5
	c.gravity = Vector3(0, -3.0, 0)
	c.damping_min = 1.5
	c.damping_max = 3.0
	c.angle_max = 360.0
	c.angular_velocity_max = 260.0
	c.particle_flag_rotate_y = true
	main.add_child(c)
	c.global_position = p
	c.emitting = true
	get_tree().create_timer(1.8).timeout.connect(c.queue_free)


func _koerper(k: int) -> Node3D:
	if k < 0:
		return figs[-1 - k].k if -1 - k < figs.size() else null
	var p = main._player(k)
	return p.model if p else null


func _kleben(k: int, n: int) -> void:
	var m: Node3D = klebt.get(k) if is_instance_valid(klebt.get(k)) else null
	if m == null:
		var t := _koerper(k)
		if t == null:
			return
		m = modell("k_federn", Vector3(0, 0.85 if k > 0 else 0.6, 0), t)
		klebt[k] = m
	m.scale = Vector3(1, 1, 1) * (0.8 + 0.035 * mini(n, 16))
	m.visible = n > 0


func _putzen() -> void:
	for l in [klebt, kissen]:
		for k in l:
			if is_instance_valid(l[k]):
				l[k].queue_free()
		l.clear()


func _kein_huhn() -> void:
	huhn = 0
	for n in huhn_teile:
		if is_instance_valid(n):
			main.chips((n as Node3D).global_position, Color(1, 1, 0.95), 8)
			n.queue_free()
	huhn_teile = []


func _wird_huhn(k: int) -> void:
	_kein_huhn()
	huhn = k
	if headless or node == null:
		return
	var t := _koerper(k)
	if t == null:
		return
	var kopf: Node3D = main._player(k).head if k > 0 else figs[-1 - k].kopf
	var da_: Vector3 = Vector3(0, 0.16, 0) if k > 0 else {"faultier": Vector3(0, 0.2, 0), "affe": Vector3(0, 0.02, 0), "pingu": Vector3(0, 0.1, 0)}[figs[-1 - k].art]
	huhn_teile = [modell("k_huhn", da_, kopf, 1.15 if k > 0 else 0.95), modell("k_huhnpo", Vector3(0, 0.7 if k > 0 else 0.4, 0.1), t, 1.2)]
	var f := modell("k_federn", Vector3(0, 0.85 if k > 0 else 0.6, 0), t, 1.15)
	huhn_teile.append(f)
	gack_t = 0.6


func neu(war: String) -> void:
	_schild()
	if phase == "bereit":
		_kein_huhn()
		_putzen()
		federn = {}
		if d.size() == 1:
			while bots.size() > int(d[0]):
				bots.pop_back()
		if bin_dabei():
			if not headless and main.local_player.first_person:
				war_ego = true
				main.local_player.toggle_view()
			var i := spieler.find(ich_id())
			hinstellen(Vector3([-3.6, 3.6, -1.2, 1.2][i % 4], HOCH, 0.8), Vector3(0, HOCH, -3))
			if war == "warte":
				main.notify_local("Hau zu, wenn jemand vor dir steht. Die meisten Federn sind schlecht!")
	elif phase == "kampf":
		ton("trillerpfeife", Vector3(0, HOCH, 0), -4.0)
	elif phase == "ende" and d.size() == 3:
		_putzen()
		_wird_huhn(int(d[2]))
		ton("huhn", Vector3(0, HOCH + 1, 0), 2.0)
		if not headless and node:
			main.confetti_at(welt(Vector3(0, HOCH + 2.2, 0)))
	elif phase == "":
		if war_ego and not main.local_player.first_person:
			main.local_player.toggle_view()
		war_ego = false
		_putzen()
		_ruhe()


func bild(delta: float) -> void:
	if phase == "" and huhn == 0 and not nah(40.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	var kampf := phase == "kampf"
	schnee.emitting = kampf
	if kampf and not multiplayer.is_server():
		for b in bots:
			b.p += b.v * delta
	for i in figs.size():
		_fig(figs[i], i, delta, t)
	if phase in ["bereit", "kampf"]:
		for s in spieler:
			var p = main._player(s)
			if p == null:
				continue
			if not kissen.has(s) or not is_instance_valid(kissen[s]):
				kissen[s] = modell("k_kissen_%d" % (3 + spieler.find(s)), Vector3(0, -0.5, 0), p.arm_r, 1.0)
			var u := clampf((Time.get_ticks_msec() - int(schlag_ms.get(s, -9999))) / 380.0, 0.0, 1.0)
			p.arm_r.rotation = Vector3(lerpf(2.9, 0.5, smoothstep(0.0, 0.5, u)), 0, 0.15) if u < 1.0 else Vector3(1.0, 0, 0.3)
		if bin_dabei():
			_im_haus()
	if huhn != 0:
		_gackern(delta, t)
	satz_t -= delta
	if phase == "" and satz_t < 0.0:
		satz_t = randf_range(14.0, 22.0)
		if nah(14.0):
			rede(figs[randi() % 3], 2.0, ["Wir schlafen! Wehe, jemand kommt hoch und haut uns!", "Ich habe ein Kissen, und ich weiß, wo du stehst.", "Mama sagt, wir sollen ruhen. Mama ist nicht da."].pick_random(), 4.5)
	tafel(bin_dabei() and phase != "", 600.0, 104.0 if phase != "ende" else 72.0 + 32.0 * (d[1].size() if d.size() == 3 else 0))


func _im_haus() -> void:
	var lp = main.local_player
	var l := hier(lp.global_position)
	var x := clampf(l.x, -HX, HX)
	var z := clampf(l.z, -HZ, 1.5)
	if x != l.x or z != l.z or l.y < HOCH - 0.5:
		lp.global_position = welt(Vector3(x, maxf(l.y, HOCH + 0.05), z))


func _fig(f: Dictionary, i: int, delta: float, t: float) -> void:
	var dabei := phase == "" or i < bots.size()
	f.n.visible = dabei
	if not dabei:
		return
	var b: Dictionary = bots[i]
	var tempo: float = b.v.length() if phase == "kampf" else 0.0
	f.n.position = Vector3(b.p.x, HOCH, b.p.y) if phase != "" else Vector3(b.p.x, HOCH + (0.3 if f.art != "pingu" else 0.52), 1.5)
	if tempo > 0.5:
		f.n.rotation.y = lerp_angle(f.n.rotation.y, atan2(-b.v.x, -b.v.y), minf(1.0, delta * 9.0))
	elif phase == "":
		f.n.rotation.y = 0.2 * sin(t * 0.5 + i)
	var u := clampf((Time.get_ticks_msec() - int(schlag_ms.get(-1 - i, -9999))) / 420.0, 0.0, 1.0)
	var arm := lerpf(2.9, 0.5, smoothstep(0.0, 0.5, u)) if u < 1.0 else 0.9
	f.kissen.visible = phase != "" and phase != "ende"
	if f.art == "pingu":
		f.n.bewegen(delta, tempo, "freude" if phase == "ende" else "")
		f.kissen.rotation.x = (arm - 0.9) * 0.9 if u < 1.0 else 0.0
	else:
		f.arm_r.rotation.x = arm if phase != "" else 0.2
		f.arm_l.rotation.x = 0.4 * sin(t * 8.0) if tempo > 0.5 else (2.6 if phase == "ende" else 0.2)
		f.bein_l.rotation.x = 0.7 * sin(t * 9.0 + i) if tempo > 0.5 else (1.35 if phase == "" else 0.0)
		f.bein_r.rotation.x = -f.bein_l.rotation.x if tempo > 0.5 else f.bein_l.rotation.x
		f.kopf.rotation.x = -0.35 + 0.1 * sin(t * 1.4 + i) if phase == "" else 0.0


## Das Huhn: ruckt mit dem Kopf, schlägt mit den Armen und legt manchmal beinahe ein Ei
func _gackern(delta: float, t: float) -> void:
	if huhn > 0:
		var p = main._player(huhn)
		if p == null:
			return
		p.head.rotation.x = 0.25 * signf(sin(t * 9.0))
		var hoch := 0.9 + 0.8 * sin(t * 22.0) if fmod(t, 2.4) < 0.9 else 0.35
		p.arm_l.rotation = Vector3(0.4, 0, -hoch)
		p.arm_r.rotation = Vector3(0.4, 0, hoch)
	gack_t -= delta
	if gack_t <= 0.0:
		gack_t = randf_range(2.2, 4.5)
		var k := _koerper(huhn)
		if k:
			main.play_sfx("huhn", k.global_position, 0.0, randf_range(0.8, 1.1))
			if huhn < 0 and randf() < 0.6:   # über Spielern schwebt nichts, die gackern nur
				rede(figs[-1 - huhn], 2.0, ["GACK!", "Gaaack?", "BOOOOOK!", "Ich lege gleich ein Ei!"].pick_random(), 1.8)


# ---------------------------------------------------------------- Taste

func taste() -> String:
	return "Hauen!" if phase == "kampf" and bin_dabei() and node else ""


func druck(an: bool) -> void:
	if an:
		req_hau.rpc_id(1, main.local_player.yaw)


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	match phase:
		"warte":
			schrift(c, tr("Kissenschlacht: %d von 4 dabei") % spieler.size(), Vector2(0, 46), 27, GOLD, g.x, MITTIG)
			schrift(c, tr("Die Tiere schütteln schon die Kissen auf."), Vector2(0, 82), 20, CREME, g.x, MITTIG)
		"bereit":
			schrift(c, tr("KISSEN HOCH!"), Vector2(0, 62), 38, GOLD, g.x, MITTIG)
		"kampf":
			schrift(c, tr("Noch %d Sekunden") % maxi(0, ceili(DAUER - uhr)), Vector2(0, 42), 27, GOLD, g.x, MITTIG)
			var schlimm := 0
			for k in kaempfer():
				if schlimm == 0 or int(federn.get(k, 0)) > int(federn.get(schlimm, 0)):
					schlimm = k
			schrift(c, tr("An dir kleben %d Federn. Fast ein Huhn: %s") % [int(federn.get(ich_id(), 0)), tr(name_von(schlimm))], Vector2(0, 80), 20, CREME, g.x, MITTIG)
		"ende":
			if d.size() == 3:
				for i in d[1].size():
					var x: Array = d[1][i]
					schrift(c, tr("%d.  %s: %d Treffer, %d Federn") % [i + 1, tr(str(x[0])), int(x[1]), int(x[2])], Vector2(0, 42 + i * 32), 22, GOLD if i == 0 else CREME, g.x, MITTIG)
				schrift(c, tr("%s ist jetzt ein Huhn!") % tr(name_von(int(d[2]))), Vector2(0, 48 + d[1].size() * 32), 24, Color(1, 0.6, 0.5), g.x, MITTIG)


func target(_p: Vector3) -> Array:
	if node == null or not phase in ["", "warte"] or bin_dabei():
		return []
	var oben := hier(main.local_player.global_position).y > 2.0
	return ["hau"] if fk.schaut(welt(Vector3(2.6, 1.4, -8.4)), 6.0, 0.6) or fk.schaut(welt(Vector3(4.75, 1.4, -8.0)), 5.0, 0.6) or oben and fk.schaut(welt(Vector3(-1, HOCH + 1.0, 1.0)), 9.0, 0.5) else []


func prompt(_t: Array) -> String:
	return "[E] Kissenschlacht im Baumhaus" if phase == "" else "[E] Mitmachen: Kissenschlacht"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	var alt := [bots, spieler, d, federn, hiebe, phase]
	spieler = []
	d = [3]
	federn = {}
	hiebe = {}
	bots = []
	for i in 3:
		bots.append({"p": Vector2(-3.0 + 3.0 * i, -1.0), "v": Vector2.ZERO, "cd": 1.0, "ziel": 0})
	if getroffen(-1, Vector2(-1.5, -1.0), Vector2(1, 0)) != -2 or getroffen(-1, Vector2(-1.5, -1.0), Vector2(0, 1)) != 0:
		f.append("kissenkampf: trifft den Falschen")
	for i in 1200:   # eine Minute nur Tiere
		_kampf(0.05)
	var n := 0
	for k in federn:
		n += int(federn[k])
	print("KISSENKAMPF nur Tiere: %s" % [federn])
	if federn.size() != 3 or n < 20:
		f.append("kissenkampf: Tiere hauen nicht %s" % [federn])
	for b in bots:
		if absf(b.p.x) > HX + 0.01 or absf(b.p.y) > HZ + 0.01:
			f.append("kissenkampf: ein Tier fällt aus dem Haus")
	_putzen()
	bots = alt[0]
	spieler = alt[1]
	d = alt[2]
	federn = alt[3]
	hiebe = alt[4]
	return f


func posen() -> void:
	bild_pose("kissen_haus", Vector3(5.5, 0, -14.5), Vector3(0, 0, 0), -0.12)
	bild_pose("kissen_kampf", Vector3(3.6, HOCH, 1.0), Vector3(-1.5, HOCH, -1.5), 0.05, func():
		main.ui_root.visible = true
		stand("bereit", [1], [3], 0.0)
		bots = [{"p": Vector2(-1.6, -1.4), "v": Vector2(1, 0), "cd": 3.0, "ziel": 0}, {"p": Vector2(0.4, -0.6), "v": Vector2(1, 1), "cd": 3.0, "ziel": 0}, {"p": Vector2(-0.2, -2.6), "v": Vector2(1, 0.5), "cd": 3.0, "ziel": 0}]
		stand("kampf", [1], [3], 0.0)
		main._pose(welt(Vector3(2.4, HOCH, 0.9)), welt(Vector3(-1, HOCH, -1.6)), 0.05)
		hau_fx(-1, 1, 6)
		hau_fx(1, -2, 7), 0.35)
	bild_pose("kissen_huhn", Vector3(1.4, HOCH, 0.9), Vector3(-1.5, HOCH, -1.5), 0.0, func():
		main.ui_root.visible = true
		stand("ende", [1], [3, [["Bongo", 14, 6, -2], ["Schnuffel", 9, 7, -1], ["Du", 8, 12, 1], ["Kapitän Gähn", 5, 9, -3]], 1], 0.0), 0.8)
