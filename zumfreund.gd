extends "res://freunde217.gd"
## Runde 217: schnell zum Freund, ganz am Boden. Karte öffnen, Freund antippen: Maulwurf Berta zieht dich in ein Loch, ein Erdhügel saust durch den
## Wald, und neben deinem Freund ploppst du wieder heraus. Dasselbe über Team, Zuschauen, "Hinsausen". Alle sehen Loch und Hügel.
## Von anderswo im Code: main.funktionen.zumfreund.hin(peer)

const NAH := 14.0
const REIN_S := 0.7           # so lange versinkt man, erst dann geht der Tunnel los
const LOS := ["Kopf einziehen! Ich sehe nämlich nichts.", "Einsteigen! Der Tunnel ist fast fertig.", "Festhalten! Da vorne ist eine Wurzel. Oder ein Dackel."]
const DA := ["Endstation! Bitte Erde aus den Ohren nehmen.", "Punktlandung! Der Punkt war nur woanders.", "Da wären wir. Dein Hut kommt gleich nach."]
const IM_TUNNEL := ["Links! Nein, das andere Links!", "Riecht es hier nach Käse?", "Gleich da! Glaube ich!"]
const ERDE := Color(0.36, 0.24, 0.14)

var ziel_peer := 0
var fahrten: Array = []       # alle Rechner: {n: Berta mit Loch, huegel, peer, a, b, dur, t, z}
var dunkel: Control           # nur bei mir: der Tunnel von innen
var tunnel_s := 0.0
var satz := 0


func _init() -> void:
	titel = "Maulwurf-Tunnel"


func offen() -> bool:
	return main.players_node.get_child_count() > 1


## Draußen auf der Insel, wo Berta graben kann?
func draussen_(p: Vector3) -> bool:
	return main.cave_of(p) < 0 and p.x < main.CAVE_X - 200.0 and p.y < 25.0 and main._dist_c(p) < main.ZR[main.MAX_ZONE]


## "" = es geht, sonst der Grund
func grund(peer: int) -> String:
	var p = main._player(peer)
	var lp = main.local_player
	if p == null or lp == null or p == lp:
		return "Dein Freund ist gerade nicht da."
	if lp.ride_t >= 0.0 or fk.im_lied() or fk.spiel() != null or main.film.an or fk.schlafplatz.liege.has(ich_id()):
		return "Mach erst fertig, was du gerade tust. Berta wartet."
	if not draussen_(lp.global_position):
		return "Hier drin ist der Boden zu hart zum Graben. Geh erst nach draußen."
	if not draussen_(p.global_position):
		return tr("%s ist gerade an einem Ort, an den Maulwurf Berta nicht kommt. Sie hat es versucht. Mit dem Kopf.") % p.player_name
	if main._flat(p.global_position).distance_to(main._flat(lp.global_position)) < NAH:
		return tr("%s steht doch gleich da vorne! Für ein paar Schritte gräbt Berta keinen Tunnel.") % p.player_name
	return ""


func hin(peer: int) -> bool:
	var g := grund(peer)
	main.open_overlay("")
	if g != "":
		main.notify_local(g)
		ton("schnatter", main.local_player.global_position, -4.0, 0.7)
		return false
	var a: Vector3 = main.local_player.global_position
	var b := landeplatz(main._player(peer), a)
	var dur := clampf(a.distance_to(b) / 120.0, 2.4, 5.0) + REIN_S
	ziel_peer = peer
	satz = randi() % 3
	tunnel_s = 0.0
	main._ride_start("tunnel", a, b, dur, 0.0)
	tunnel_fx.rpc(ich_id(), a, b, dur, satz)
	return true


## Eine freie Stelle neben dem Freund, sonst genau bei ihm (da steht er ja, also ist dort Platz)
func landeplatz(p: Node3D, von: Vector3) -> Vector3:
	var form := SphereShape3D.new()
	form.radius = 0.45
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = form
	var raum: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var ri: Vector3 = main._flat(von - p.global_position).normalized()
	for k in 8:
		var q: Vector3 = p.global_position + ri.rotated(Vector3.UP, (k + 1) / 2 * (1.0 if k % 2 else -1.0) * PI / 4.0) * 1.6
		frage.transform = Transform3D(Basis(), q + Vector3(0, 1.0, 0))
		if raum.intersect_shape(frage, 1).is_empty():
			return q
	return p.global_position


## Loch im Boden mit Berta darin. ry = wohin sie schaut
func _loch(o: Vector3, ry: float, spruch: String) -> Node3D:
	var n := Node3D.new()
	main.add_child(n)
	n.set_meta("darf_rein", true)
	n.global_position = o
	n.rotation.y = ry
	fk.rolle(n, 0.8, 0.05, Vector3(0, 0.02, 0), Color(0.1, 0.07, 0.05), 12)
	for k in 7:
		var h := ding("WoSchlamm", n, Vector3(cos(k * 0.9) * 0.95, 0.06, sin(k * 0.9) * 0.95), 0.75)
		h.rotation = Vector3(PI / 2, 0, k * 1.7)
	var m := ding("Maulwurf", n, Vector3(0.95, -0.12, 0.5), 0.8, "wald216")
	sagt({"n": m, "blase": fk.blase(m, 1.5)}, 1.5, tr(spruch), 3.2)
	plopp(n, 1.0, 0.25)
	main.chips(o + Vector3(0, 0.3, 0), ERDE, 26)
	fort(n, 4.5)
	return n


## Rein zum Ansehen: die Reise selbst läuft über main._ride_start beim Reisenden
@rpc("any_peer", "call_local", "reliable")
func tunnel_fx(peer: int, a: Vector3, b: Vector3, dur: float, z: int) -> void:
	var s := multiplayer.get_remote_sender_id()   # 0 = direkt aufgerufen (Bilder, Prüfung)
	if s != 0 and s != peer or not a.is_finite() or not b.is_finite() or headless or fahrten.any(func(x): return x.peer == peer):
		return
	var ri: Vector3 = main._flat(b - a).normalized()
	_loch(a, atan2(-ri.x, -ri.z), LOS[absi(z) % LOS.size()])
	var hu := Node3D.new()
	main.add_child(hu)
	hu.set_meta("darf_rein", true)
	for k in 3:                   # der Hügel, der durch den Wald saust, und zwei kleinere dahinter
		ding("WoSchlamm", hu, Vector3(0, 0.05, k * 1.0), 2.6 - k * 0.6).rotation = Vector3(PI / 2, 0, k * 2.0)
	hu.global_position = a
	hu.rotation.y = atan2(-ri.x, -ri.z)
	hu.visible = false
	fahrten.append({"huegel": hu, "peer": peer, "a": a, "b": b, "dur": clampf(dur, 1.0, 8.0), "t": 0.0, "z": absi(z), "ry": hu.rotation.y})
	pose_an(peer, dur, _versinkt)
	ton("ritsch", a, 0.0, 0.6)
	ton("huiii", a, -6.0, 0.8)


## Erst zappelnd ins Loch, dann ist er unter der Erde
func _versinkt(p: Node3D, t: float) -> void:
	var k := clampf(t / REIN_S, 0.0, 1.0)
	p.model.position.y = -2.6 * k * k
	p.arm_l.rotation = Vector3(2.9, 0, 0.3 + 0.3 * sin(t * 30.0))
	p.arm_r.rotation = Vector3(2.9, 0, -0.3 - 0.3 * sin(t * 30.0))


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null:
		return
	if ziel_peer != 0:
		tunnel_s += delta
		if main.ride_kind != "tunnel":
			_landen()
	_innen(ziel_peer != 0 and tunnel_s > REIN_S * 0.8)
	for x in fahrten.duplicate():
		x.t += delta / x.dur
		var hu: Node3D = x.huegel
		if x.t < 1.0:
			var k: float = x.t * x.t * (3.0 - 2.0 * x.t)          # wie player.gd
			hu.visible = x.t * x.dur > REIN_S
			hu.global_position = (x.a as Vector3).lerp(x.b, k) + Vector3(0, 0.05 * absf(sin(x.t * x.dur * 22.0)), 0)
			x["krach"] = float(x.get("krach", 0.0)) - delta
			if hu.visible and x.krach < 0.0 and ich_ab(hu.global_position) < 50.0:
				x["krach"] = 0.09
				main.chips(hu.global_position + Vector3(0, 0.3, 0), ERDE, 5)
		else:
			var p = main._player(x.peer)
			var o: Vector3 = p.global_position if p and p.global_position.distance_to(x.b) < 60.0 else x.b
			hu.queue_free()
			fahrten.erase(x)
			if p:
				p.model.position.y = 0.0
			ton("plumps", o, 0.0, 1.2)
			ton("pop", o, 0.0, 0.7)
			_loch(main._flat(o) + Vector3(0, o.y - 0.1, 0) + Vector3(1.1, 0, 0).rotated(Vector3.UP, x.ry), x.ry + PI, DA[x.z % DA.size()])


## Von innen: runde Erdringe rasen vorbei, vorne wackelt Bertas Hinterteil
func _innen(an: bool) -> void:
	if headless or dunkel == null and not an:
		return
	if dunkel == null:
		dunkel = Control.new()
		dunkel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dunkel.set_anchors_preset(Control.PRESET_FULL_RECT)
		dunkel.draw.connect(_tunnel_malen)
		main.ui_root.add_child(dunkel)
	dunkel.visible = an
	if an:
		dunkel.queue_redraw()


func _tunnel_malen() -> void:
	var g := dunkel.size
	var weit := g.length()
	var c := g * 0.5 + Vector2(sin(tunnel_s * 3.1) * 40.0, cos(tunnel_s * 4.3) * 26.0)
	dunkel.draw_rect(Rect2(-g, g * 3.0), ERDE)
	for k in 9:                   # von außen nach innen, jeder Ring etwas dunkler
		var z := fposmod(k / 9.0 - tunnel_s * 0.9, 1.0)
		z = 1.0 - z
		var r := weit * 0.62 * pow(z, 2.4)
		dunkel.draw_arc(c, r, 0.0, TAU, 28, ERDE.darkened(0.25 + 0.55 * (1.0 - z)), 10.0 + 70.0 * z)
		for j in 5:               # Steine und Wurzeln in der Wand
			var w := j * 1.26 + k * 2.1
			dunkel.draw_circle(c + Vector2(cos(w), sin(w)) * r, 3.0 + 16.0 * z, Color(0.55, 0.47, 0.38) if (j + k) % 3 else Color(0.62, 0.42, 0.22))
	dunkel.draw_circle(c, g.y * 0.13, Color(0.08, 0.05, 0.03))
	var hin_ := Vector2(sin(tunnel_s * 17.0) * 6.0, 0)
	dunkel.draw_circle(c + hin_, g.y * 0.085, Color(0.3, 0.25, 0.27))
	for q in [-1.0, 1.0]:
		dunkel.draw_circle(c + hin_ + Vector2(q * g.y * 0.05, g.y * 0.07 + q * sin(tunnel_s * 17.0) * 8.0), g.y * 0.026, Color(0.95, 0.65, 0.65))
	dunkel.draw_line(c + hin_, c + hin_ * 3.0 + Vector2(0, -g.y * 0.06), Color(0.95, 0.65, 0.65), 7.0)
	schrift(dunkel, tr(IM_TUNNEL[satz % 3]), Vector2(0, g.y * 0.8), 34, Color(1, 0.95, 0.82), g.x, HORIZONTAL_ALIGNMENT_CENTER)


## Der Freund ist inzwischen vielleicht weitergelaufen: dort absetzen, wo er jetzt ist
func _landen() -> void:
	var lp = main.local_player
	var p = main._player(ziel_peer)
	ziel_peer = 0
	if p and draussen_(p.global_position) and p.global_position.distance_to(lp.global_position) < 60.0:
		main.build_all_near(p.global_position)
		lp.global_position = landeplatz(p, lp.global_position - lp.global_basis.z) + Vector3(0, 0.15, 0)
	lp.velocity = Vector3(0, 4.5, 0)      # ploppt aus dem Loch


func selbsttest() -> Array:
	var f := []
	if grund(ich_id()) == "" or grund(987654) == "":
		f.append("zumfreund gräbt zu niemandem")
	var a: Vector3 = main.local_player.global_position
	var q := landeplatz(main.local_player, a + Vector3(9, 0, 0))
	if q.distance_to(a) > 1.7:
		f.append("zumfreund landet daneben %s" % q)
	if draussen_(Vector3(main.CAVE_X, 0, 0)) or not draussen_(main.CENTER):
		f.append("zumfreund kennt draußen nicht")
	return f


func posen() -> void:
	main.shot_posen.append(["zumfreund_loch", func():
		main.day_time = 0.42
		main._pose(Vector3(2, 0.2, 300), Vector3(0, 0.2, 280), 0.1)
		tunnel_fx(ich_id(), Vector3(2, 0.2, 300), Vector3(0, 0.2, 240), 8.0, 0)
		bildkamera(Vector3(5.0, 2.2, 295.5), Vector3(2, 0.7, 300))
		await get_tree().create_timer(0.55).timeout])
	main.shot_posen.append(["zumfreund_huegel", func():
		for x in fahrten:
			x.t = 0.99
		await get_tree().create_timer(0.4).timeout
		tunnel_fx(ich_id(), Vector3(2, 0.2, 300), Vector3(0, 0.2, 240), 8.0, 0)
		await get_tree().create_timer(1.8).timeout
		var o: Vector3 = fahrten[0].huegel.global_position if not fahrten.is_empty() else Vector3(2, 0, 290)
		bildkamera(o + Vector3(1.5, 2.4, 3.5), o)
		await get_tree().create_timer(0.1).timeout])
	main.shot_posen.append(["zumfreund_innen", func():
		bildkamera(Vector3.ZERO, Vector3.ZERO, true)
		ziel_peer = ich_id()
		tunnel_s = 1.0
		main.ride_kind = "tunnel"
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["zumfreund_karte", func():
		ziel_peer = 0
		main.ride_kind = ""
		main.open_overlay("weltkarte")
		await get_tree().create_timer(0.8).timeout])
