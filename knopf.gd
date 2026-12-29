extends "res://verr219.gd"
## Runde 219 (Idee i47): ein roter Knopf mitten im Wald, auf dem Schild steht "NICHT DRÜCKEN!". Jedes Mal passiert etwas anderes.
## Der Host zieht aus einem Beutel, darum kommt nichts doppelt, bis alle WAS dran waren. Danach will das Schild gedrückt werden, und der Knopf mag nicht mehr.
## prog.verr219.knopf {n: gedrückt, m: Bits der gesehenen Sachen, r: volle Runden}

const PLATZ := AABB(Vector3(-2.6, 0.1, -2.4), Vector3(5.2, 2.2, 4.8))
const OBEN := Vector3(0, 0.6, 0)
const SCHILD := Vector3(-1.75, 0, 0.5)
const RAHMEN := Vector3(1.5, 0, 1.6)
const PAUSE_MS := 4200
const WAS := ["nichts", "rennt", "verbeugt", "tuer", "huepf", "dunkel", "klein", "pingu", "konfetti", "anruf", "schild", "platt", "geld", "weg", "huhn", "dreh"]
const DAUER := {"nichts": 9.0, "rennt": 7.0, "pingu": 11.0, "weg": 8.0, "dunkel": 5.0, "tuer": 6.0, "geld": 7.0, "anruf": 8.0, "klein": 6.0}   # sonst 4
const SAGT := ["He! Kannst du nicht lesen?", "Aua. Das war mein Gesicht.", "Schon wieder du.", "Da steht NICHT. Mit N!", "Ich sage das deiner Mutter.", "Das wird Folgen haben. Siehst du gleich."]
const PINGUS := ["Entschuldigung, geht es hier zum Südpol?", "Ich habe doch gesagt: links!", "Mir ist warm.", "Wer hat uns gerufen?", "Weitergehen. Nicht hinschauen."]
const ANRUF := ["Ring, ring!", "Hallo? Hier ist der Knopf.", "Ich wollte nur sagen: Hör auf damit.", "Tschüss. Und grüß den Baum."]

var knopf: Node3D
var kopf: Node3D               # der rote Teil
var schild: Node3D
var text_l: Label3D
var klein_l: Label3D
var rahmen: Node3D
var tuer: Node3D
var sitzer := {}
var bis_ms := 0                # Host: vorher wird nicht gedrückt
var bis := 0.0                 # alle: so lange läuft noch etwas
var spiel_ := ""
var kam_t := 0.0
var alt_t := ""


func _init() -> void:
	wild = 1
	radius = 3.0
	nr = 3
	titel = "Der rote Knopf"


func bauen() -> void:
	node = Node3D.new()
	node.name = "RoterKnopf"
	node.visible = false
	main.add_child(node)
	neu219("KnopfSockel", node)
	fk.kollision(node, [[Vector3(1.9, 0.6, 1.9), Vector3(0, 0.3, 0)], [Vector3(0.3, 2.0, 0.3), SCHILD + Vector3(0, 1.0, 0)]])
	knopf = Node3D.new()
	knopf.position = OBEN
	node.add_child(knopf)
	kopf = neu219("KnopfRot", knopf)
	schild = Node3D.new()
	schild.position = SCHILD
	schild.rotation.y = 0.25
	node.add_child(schild)
	neu219("KnopfSchild", schild)
	text_l = fk.schild(schild, "", Vector3(0, 1.74, -0.14), 46, Color(0.8, 0.12, 0.08))
	klein_l = fk.schild(schild, "", Vector3(0, 1.47, -0.14), 26, Color(0.3, 0.18, 0.08))
	for l in [text_l, klein_l]:
		l.width = 370.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func gesehen() -> int:
	return int(stand("knopf").get("m", 0))


static func zaehl(m: int) -> int:
	var n := 0
	for i in WAS.size():
		n += (m >> i) & 1
	return n


func _schrift() -> void:
	var n := int(stand("knopf").get("n", 0))
	var r := int(stand("knopf").get("r", 0))
	var t := "%d|%d" % [n, r]
	if t == alt_t:
		return
	alt_t = t
	text_l.text = tr("NICHT DRÜCKEN!") if r == 0 or zaehl(gesehen()) > 0 else tr("BITTE DRÜCKEN!")
	klein_l.text = tr("Es passiert nichts. Wirklich.") if n == 0 else tr("Schon %d Mal gedrückt. %d von %d Sachen passiert.") % [n, zaehl(gesehen()), WAS.size()]


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	if multiplayer.is_server():
		naechste(delta)
	if not laeuft() or not ort_da():
		return
	bis = maxf(0.0, bis - delta)
	if not hier(40.0):
		return
	uhr += delta
	_schrift()
	if spiel_ != "" and bis <= 0.0:
		_ruhig()
	if spiel_ == "":        # er atmet ein bisschen, damit man ihn sieht
		kopf.scale = Vector3(1, 1.0 + 0.05 * sin(uhr * 2.2), 1)


## Alles wieder an seinen Platz
func _ruhig() -> void:
	spiel_ = ""
	knopf.position = OBEN
	knopf.rotation = Vector3.ZERO
	knopf.scale = Vector3.ONE
	kopf.position = Vector3.ZERO
	schild.rotation = Vector3(0, 0.25, 0)
	for n in knopf.get_children():
		if n.has_meta("weg"):
			n.queue_free()
	if rahmen:
		rahmen.visible = false


# ---------------------------------------------------------------- [E]

func target(p: Vector3) -> Array:
	if not node.visible or main._flat(p).distance_to(main._flat(node.global_position)) > 3.6 or not fk.schaut(wo(Vector3(0, 0.8, 0)), 3.6, 0.72):
		return []
	return ["druck"]


func prompt(_t: Array) -> String:
	return "[E] Den Knopf drücken. Obwohl da steht: Nicht!"


func use(_t: Array) -> void:
	req_druck.rpc_id(1)


## Host
@rpc("any_peer", "call_local", "reliable")
func req_druck() -> void:
	var s: int = main._sender()
	if not node.visible or Time.get_ticks_msec() < bis_ms or not darf(s, node.global_position, 5.0):
		return
	var m := gesehen()
	var offen_ := range(WAS.size()).filter(func(i): return (m >> i) & 1 == 0)
	var i: int = offen_.pick_random()
	bis_ms = Time.get_ticks_msec() + maxi(PAUSE_MS, int(DAUER.get(WAS[i], 4.0) * 1000.0) + 300)
	m |= 1 << i
	merke("knopf", "n", int(stand("knopf").get("n", 0)) + 1)
	druck_fx.rpc(WAS[i], s, randi() % 1000)
	if zaehl(m) == WAS.size():
		m = 0
		merke("knopf", "r", int(stand("knopf").get("r", 0)) + 1)
		var erst := int(stand("knopf").r) == 1
		in_sek(6.0, func():
			voll_fx.rpc()
			if erst:
				main.money += fk.preis(25.0)
				main._send_team(0, "Alle %d Sachen vom roten Knopf sind passiert! +%s Geld fürs Team." % [WAS.size(), main.fmt(fk.preis(25.0))])
				main.sync_prog.rpc(main.prog))
	merke("knopf", "m", m)


@rpc("authority", "call_local", "reliable")
func voll_fx() -> void:
	if headless or not node.visible or ich_ab(node.global_position) > 60.0:
		return
	alt_t = ""
	main.play_fanfare()
	main.confetti_at(wo(Vector3(0, 2.5, 0)))
	rede(knopf, 0.9, "Was? BITTE drücken? Jetzt habe ich aber keine Lust mehr.", 5.0)


## Alle Rechner
@rpc("authority", "call_local", "reliable")
func druck_fx(was: String, wer: int, z: int) -> void:
	if not node.visible or not WAS.has(was) or main.local_player == null:
		return
	var nah_: bool = ich_ab(node.global_position) < 22.0
	if nah_ and was == "huepf":
		in_sek(0.9, _huepf)
	if nah_ and was == "dreh":
		in_sek(0.9, func():
			if _noch_da(main.local_player):
				main.local_player.yaw += PI)
	if was == "platt":
		in_sek(1.0, func(): _platt(wer))
	if headless or ich_ab(node.global_position) > 70.0:
		return
	_ruhig()
	spiel_ = was
	bis = DAUER.get(was, 4.0)
	ton("klack", wo(OBEN), 4.0, 0.7)
	var tw := kopf.create_tween()
	kopf.scale = Vector3.ONE
	tw.tween_property(kopf, "position:y", -0.24, 0.08)
	tw.tween_property(kopf, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if not was in ["nichts", "anruf", "weg", "rennt", "platt"]:
		rede(knopf, 0.9, SAGT[z % SAGT.size()], 2.2)
	in_sek(0.8, Callable(self, "_f_" + was).bind(z))


## Steht er noch beim Knopf, wenn es losgeht? Sonst träfe es jemanden, der inzwischen im Camp ist
func _noch_da(p) -> bool:
	return p != null and node.visible and main._flat(p.global_position).distance_to(main._flat(node.global_position)) < 22.0


func _huepf() -> void:
	if not _noch_da(main.local_player):
		return
	main.local_player.velocity.y = 11.0
	ton("boing", main.local_player.global_position, 2.0, 0.8)


func _platt(wer: int) -> void:
	var p = main._player(wer)
	if not _noch_da(p):
		return
	p.squash_t = 2.5
	if not headless:
		ton("st_patsch", p.global_position, 4.0, 0.8)
		main.chips(p.global_position, Color(0.6, 0.5, 0.35), 20)


# ---------------------------------------------------------------- Was passiert

func _f_nichts(_z: int) -> void:
	rede(knopf, 0.9, "Siehst du? Es passiert nichts.", 2.6)
	in_sek(4.2, func():
		ton("st_wusch", wo(Vector3.ZERO), 2.0, 0.6)
		ton("blubber", wo(Vector3.ZERO), 4.0, 0.7)
		for k in 5:
			in_sek(k * 0.25, func(): main.chips(wo(Vector3(randf_range(-1, 1), 0.9, randf_range(-1, 1))), Color(0.5, 0.8, 1.0), 14))
		rede(knopf, 0.9, "Ach so. Das war die Spülung.", 3.0))


func _f_rennt(_z: int) -> void:
	rede(knopf, 1.4, "Nicht schon wieder! Ich bin WEG!", 2.4)
	for q in [-0.24, 0.24]:
		var b := neu219("KnopfBein", knopf, Vector3(q, 0.1, 0))
		b.set_meta("weg", true)
		b.create_tween().set_loops(26).tween_method(func(t: float): b.rotation.x = sin(t) * 0.9 * signf(q), 0.0, TAU, 0.22)
	var tw := knopf.create_tween()
	tw.tween_property(knopf, "position", Vector3(0, 1.2, -0.4), 0.25)
	tw.tween_method(func(t: float):
		var w := t * TAU * 2.0 - PI * 0.5
		knopf.position = Vector3(cos(w) * 1.75, 0.62 + absf(sin(t * 60.0)) * 0.12, sin(w) * 1.75)
		knopf.rotation = Vector3(0, -w - PI, 0.12 * sin(t * 60.0)), 0.0, 1.0, 4.4)
	tw.tween_property(knopf, "position", OBEN + Vector3(0, 0.6, 0), 0.25)
	tw.tween_property(knopf, "position", OBEN, 0.15)
	tw.tween_callback(func():
		ton("plumps", wo(OBEN))
		rede(knopf, 0.9, "Puh. Ich muss mehr Sport machen.", 2.2))
	for k in 16:
		in_sek(0.3 + k * 0.27, func(): ton("step_gras", knopf.global_position, 2.0, 1.6))


## Alle Bäume ringsum verbeugen sich, die nahen zuerst
func _f_verbeugt(_z: int) -> void:
	ton("fanfare", wo(OBEN), -4.0, 0.8)
	for i in fk.stumpf.baeume_um(node.global_position, 30.0, 0).slice(0, 40):
		in_sek(ich_ab(main.tree_pos(i)) * 0.05, func():
			if main.t_state[i] == 0:
				main.hg.federn(i)
				ton("creak", main.tree_pos(i), -8.0, 0.8))
	rede(schild, 2.2, "Majestät. Der Wald grüßt.", 3.0)


func _f_tuer(_z: int) -> void:
	if rahmen == null:
		rahmen = Node3D.new()
		node.add_child(rahmen)
		rahmen.set_meta("darf_rein", true)
		neu219("KnopfRahmen", rahmen)
		tuer = neu219("KnopfTuer", rahmen, Vector3(-0.55, 0, -0.06))
		sitzer = FIG.bauen(main, rahmen, "affe", Vector3(0, 0.55, 0.0), 0.0)
		sitzer.n.scale = Vector3.ONE * 0.8
		neu219("ErSeite", sitzer.arm_l, Vector3(0, -0.6, -0.1))
	rahmen.position = RAHMEN + Vector3(0, -2.6, 0)
	rahmen.visible = true
	tuer.rotation.y = 0.0
	sitzer.bein_l.rotation.x = 1.4
	sitzer.bein_r.rotation.x = 1.4
	sitzer.arm_l.rotation.x = 1.2
	sitzer.arm_r.rotation.x = 1.2
	ton("rumpel", wo(RAHMEN), 2.0)
	var tw := rahmen.create_tween()
	tw.tween_property(rahmen, "position:y", 0.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.3)
	tw.tween_callback(func(): ton("creak", wo(RAHMEN), 2.0))
	tw.tween_property(tuer, "rotation:y", 2.0, 0.4)
	tw.tween_callback(func():
		ton("quiek", wo(RAHMEN), 2.0, 1.2)
		rede(sitzer.n, 1.9, "BESETZT! Kann man hier nicht einmal in Ruhe lesen?", 2.6))
	tw.tween_interval(2.2)
	tw.tween_property(tuer, "rotation:y", 0.0, 0.12)
	tw.tween_callback(func(): ton("tuer", wo(RAHMEN), 4.0))
	tw.tween_property(rahmen, "position:y", -2.6, 0.7).set_ease(Tween.EASE_IN)


func _f_huepf(_z: int) -> void:
	rede(schild, 2.2, "Und jetzt alle: HOPP!", 2.4)
	knopf.create_tween().tween_property(knopf, "position:y", OBEN.y + 1.4, 0.3).set_trans(Tween.TRANS_BACK)


## Jemand hat das Licht ausgemacht
func _f_dunkel(_z: int) -> void:
	if ich_ab(node.global_position) > 25.0:
		return
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.ui_root.add_child(c)
	main.ui_root.move_child(c, 0)
	c.modulate.a = 0.0
	c.draw.connect(func():
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.01, 0.01, 0.03))
		var t := Time.get_ticks_msec() * 0.001
		for k in 4:            # Augenpaare im Dunkeln
			if fmod(t + k * 0.7, 2.3) > 0.18:
				var o := c.size * Vector2(0.18 + 0.21 * k, 0.3 + 0.16 * (k % 2))
				for q in [-16.0, 16.0]:
					c.draw_circle(o + Vector2(q, 0), 11.0, Color(1, 0.95, 0.6))
					c.draw_circle(o + Vector2(q + 4.0 * sin(t * 2.0 + k), 1), 5.0, Color.BLACK))
	ton("klack", wo(OBEN), 2.0, 0.6)
	var tw := c.create_tween()
	tw.tween_property(c, "modulate:a", 0.97, 0.12)
	tw.tween_method(func(_t: float): c.queue_redraw(), 0.0, 1.0, 2.9)
	tw.tween_callback(func(): ton("klack", wo(OBEN), 2.0, 0.8))
	tw.tween_property(c, "modulate:a", 0.0, 0.15)
	tw.tween_callback(c.queue_free)
	main.notify_local(tr("Wer hat das Licht ausgemacht? Entschuldigung, falscher Schalter."))


## Aus dem Knopf wächst ein kleinerer Knopf, daraus noch einer, daraus noch einer
func _f_klein(_z: int) -> void:
	var y := 0.4
	var gr := 0.62
	for k in 5:
		var b := neu219("KnopfRot", knopf, Vector3(0, y, 0), gr)
		b.set_meta("weg", true)
		b.scale = Vector3.ONE * 0.01
		var tw := b.create_tween()
		tw.tween_interval(0.5 * k)
		tw.tween_callback(func(): ton("pling", knopf.global_position, 0.0, 0.8 + 0.2 * k))
		tw.tween_property(b, "scale", Vector3.ONE * gr, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(2.4 + 0.5 * (4 - k))
		tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.2)
		y += 0.4 * gr
		gr *= 0.66
	in_sek(2.6, func(): rede(schild, 2.2, "Den bitte auch nicht drücken. Und den auch nicht.", 3.0))


## Acht Pinguine marschieren vorbei. Im Dschungel
func _f_pingu(z: int) -> void:
	for k in 8:
		var p: Node3D = load("res://tierfigur.gd").neu(main, "pingu", node)
		p.set_meta("darf_rein", true)
		p.scale = Vector3.ONE * (1.15 if k == 0 else 0.7 + 0.05 * (k % 4))
		var von := Vector3(-13.0 - k * 1.1, 0, -2.9)
		var nach := Vector3(13.0 - k * 1.1, 0, -2.9)
		p.position = von
		p.rotation.y = -PI / 2
		plopp(p, p.scale.x)
		var tw := p.create_tween()
		tw.tween_method(func(t: float):
			p.position = von.lerp(nach, t) + Vector3(0, absf(sin(t * 70.0 + k)) * 0.1, 0)
			p.rotation.z = 0.16 * sin(t * 70.0 + k), 0.0, 1.0, 9.0)
		tw.tween_callback(p.queue_free)
		if k in [0, 2, 4]:
			in_sek(3.2 + k * 0.7, func(): rede(p, 1.3, PINGUS[(z + k) % PINGUS.size()], 2.4))
	for k in 6:
		in_sek(k * 1.2, func(): ton("ente", wo(Vector3(-6 + k * 2, 0.5, -2.9)), -2.0, 1.4))


func _f_konfetti(_z: int) -> void:
	main.play_fanfare()
	main.confetti_at(wo(Vector3(0, 2.4, 0)))
	in_sek(0.5, func(): main.confetti_at(wo(Vector3(1.5, 2.4, 1.0))))
	rede(schild, 2.2, "Glückwunsch! Du bist der Millionste, der nicht hören kann.", 4.0)


func _f_anruf(_z: int) -> void:
	for k in ANRUF.size():
		in_sek(k * 1.8, func():
			ton("klingel" if k == 0 else "klack", wo(OBEN), 0.0, 1.0)
			huepf(kopf, 0.1)
			rede(knopf, 0.9, ANRUF[k], 1.7))


## Das Schild dreht sich um sich selbst und schubst alle, die zu nah stehen
func _f_schild(_z: int) -> void:
	schild.create_tween().tween_property(schild, "rotation:y", 0.25 + TAU * 3.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ton("wusch", schild.global_position, 4.0, 0.7)
	in_sek(0.35, func():
		if ich_ab(schild.global_position) < 5.0:
			main.local_player.push = (main._flat(main.local_player.global_position) - main._flat(node.global_position)).normalized() * 14.0
			ton("klatsch", schild.global_position, 4.0, 0.9)
			main.local_player.shake(0.3))
	in_sek(1.2, func(): rede(schild, 2.2, "ICH HABE ES DOCH GESAGT!", 2.6))


## Der Knopf drückt zurück
func _f_platt(_z: int) -> void:
	rede(knopf, 2.2, "So. Und jetzt drücke ich DICH.", 2.8)
	var tw := knopf.create_tween()
	tw.tween_property(knopf, "scale", Vector3.ONE * 2.2, 0.15).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(1.4)
	tw.tween_property(knopf, "scale", Vector3.ONE, 0.3)
	ton("bumm", wo(OBEN), 0.0, 1.2)


## Fünf dicke Münzen rollen heraus. Dann kommt der Besitzer
func _f_geld(_z: int) -> void:
	var m := []
	for k in 5:
		var c := MeshInstance3D.new()
		c.mesh = CylinderMesh.new()
		(c.mesh as CylinderMesh).top_radius = 0.17
		(c.mesh as CylinderMesh).bottom_radius = 0.17
		(c.mesh as CylinderMesh).height = 0.05
		c.material_override = fk.mat(Color(1.0, 0.8, 0.2))
		node.add_child(c)
		m.append(c)
		bogen(c, wo(OBEN), wo(Vector3(-1.6 + k * 0.8, 0.06, -1.7)), 1.6, 0.6, func(): ton("coin", c.global_position, -4.0))
	in_sek(1.8, func():
		var a: Dictionary = FIG.bauen(main, node, "affe", Vector3(-7, 0, -1.9), -PI / 2)
		a.n.scale = Vector3.ONE * 0.9
		a.n.set_meta("darf_rein", true)
		rede(a.n, 1.6, "Finger weg! Das ist mein Taschengeld!", 2.6)
		var tw := (a.n as Node3D).create_tween()
		tw.tween_method(func(t: float):
			a.n.position.x = lerpf(-7.0, 7.0, t)
			a.k.position.y = absf(sin(t * 40.0)) * 0.15
			a.arm_r.rotation.x = sin(t * 40.0)
			a.arm_l.rotation.x = -sin(t * 40.0)
			for c in m:
				if is_instance_valid(c) and c.position.x < a.n.position.x:
					ton("coin", c.global_position, -4.0, 1.3)
					c.queue_free(), 0.0, 1.0, 2.8)
		tw.tween_callback(func():
			for c in m:
				if is_instance_valid(c):
					c.queue_free()
			a.n.queue_free()))


func _f_weg(_z: int) -> void:
	rede(schild, 2.2, "Heute kein Knopf da.", 2.6)
	var tw := knopf.create_tween()
	tw.tween_property(knopf, "position:y", -0.3, 0.3)
	tw.tween_callback(func(): ton("plopp" if main.sfx.has("plopp") else "pop", wo(OBEN), 0.0, 0.7))
	tw.tween_interval(3.4)
	tw.tween_property(knopf, "position:y", OBEN.y - 0.26, 0.5)   # er lugt heraus
	tw.tween_interval(1.0)
	tw.tween_callback(func(): rede(knopf, 0.9, "Ist er weg? Oh nein.", 2.2))
	tw.tween_interval(1.0)
	tw.tween_property(knopf, "position:y", OBEN.y, 0.2)


## Kistenteufel: ein Huhn auf einer Feder
func _f_huhn(_z: int) -> void:
	kopf.create_tween().tween_property(kopf, "position", Vector3(0.75, -0.1, 0), 0.2)
	var f := neu219("SoFeder", knopf, Vector3(0, 0, 0), 2.6)
	f.set_meta("weg", true)
	f.scale.y = 0.1
	var h := Node3D.new()
	f.add_sibling(h)
	h.set_meta("weg", true)
	fk.teil(h, "campdeko", "HuhnWeiss", Vector3.ZERO, 0.0, 1.5)
	fk.teil(h, "campdeko", "HuhnWeissKopf", main.glb_pos("res://models/campdeko.glb", "HuhnWeissKopf") * 1.5, 0.0, 1.5)
	ton("boing", wo(OBEN), 4.0, 0.9)
	ton("huhn", wo(OBEN), 2.0, 1.2)
	f.create_tween().tween_method(func(t: float):
		var y := 1.0 - exp(-t * 2.0) * cos(t * 11.0)
		f.scale.y = 2.6 * maxf(0.1, y)
		h.position.y = 0.4 * f.scale.y
		h.rotation.z = 0.3 * sin(t * 9.0) * exp(-t), 0.0, 3.0, 3.0)
	rede(h, 1.2, "GACK? Wo ist mein Badezimmer?", 3.0)


func _f_dreh(_z: int) -> void:
	rede(schild, 2.2, "Dreh dich mal um. Genau so.", 2.6)
	ton("wusch", wo(OBEN), 2.0, 1.2)
	knopf.create_tween().tween_property(knopf, "rotation:y", TAU * 2.0, 1.2).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- Prüfung

func selbsttest() -> Array:
	var f := []
	for w in WAS:
		if not has_method("_f_" + w):
			f.append("knopf: %s fehlt" % w)
	var merk := [main.prog.get("verr219"), node.visible, main.local_player.global_position, main.money, bis_ms]
	node.visible = true
	main.local_player.global_position = node.global_position + Vector3(0, 0, -2)
	main.prog["verr219"] = {}
	var was := {}
	for k in WAS.size():
		bis_ms = 0
		ms.clear()
		var vor := gesehen()
		req_druck()
		was[gesehen() ^ vor] = true
		if int(stand("knopf").get("n", 0)) != k + 1:
			f.append("knopf: Druck %d zählt nicht" % k)
		req_druck()            # sofort noch einmal darf nicht gehen
		if int(stand("knopf").n) != k + 1:
			f.append("knopf: geht zu schnell")
	if was.size() != WAS.size() or gesehen() != 0 or int(stand("knopf").r) != 1:
		f.append("knopf: nicht jedes Mal etwas anderes %d %s" % [was.size(), stand("knopf")])
	main.prog["verr219"] = merk[0]
	if merk[0] == null:
		main.prog.erase("verr219")
	node.visible = merk[1]
	main.local_player.global_position = merk[2]
	main.local_player.squash_t = 0.0
	main.money = merk[3]
	bis_ms = merk[4]
	return f


func posen() -> void:
	for w in [["huhn", 1.6], ["klein", 3.0], ["tuer", 3.0], ["pingu", 5.6]]:
		main.shot_posen.append(["knopf_" + w[0], func():
			for i in 40:
				if node.visible:
					break
				await get_tree().create_timer(0.25).timeout
			main.day_time = 0.45
			main._pose(wo(Vector3(-0.4, 0.1, -6.2 if w[0] == "pingu" else -4.4)), wo(Vector3(0.1, 1.0, 0)), 0.0)
			await get_tree().create_timer(0.6).timeout
			druck_fx(w[0], 1, 3)
			await get_tree().create_timer(w[1]).timeout])
