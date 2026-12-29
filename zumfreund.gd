extends "res://freunde217.gd"
## Runde 217: schnell zum Freund. Karte öffnen, Freund antippen: Berta, die große Schwester von Tukan Paule, packt dich am Kragen und trägt dich hin.
## Dasselbe über Team, Zuschauen, "Hinfliegen". Alle sehen den Flug. Von anderswo im Code: main.funktionen.zumfreund.hin(peer)

const NAH := 14.0
const HAENGT := 2.35          # so hoch über den Füßen des Spielers fliegt Berta
const LOS := ["Festhalten! Ich habe das schon einmal gemacht. Fast.", "Bitte nicht zappeln. Ich habe kitzlige Füße.", "Wohin? Ach, egal. Ich fliege einfach."]
const DA := ["Bitte aussteigen! Trinkgeld nehme ich in Bananen.", "Punktlandung! Der Punkt war nur woanders.", "Da wären wir. Dein Magen kommt gleich nach."]

var ziel_peer := 0
var fluege: Array = []        # alle Rechner: {f, peer, a, b, dur, sag, t}


func _init() -> void:
	titel = "Tukan-Flug"


func offen() -> bool:
	return main.players_node.get_child_count() > 1


## Draußen auf der Insel, wo Berta landen kann?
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
		return "Hier drin stößt sich Berta den Schnabel. Geh erst nach draußen."
	if not draussen_(p.global_position):
		return tr("%s ist gerade an einem Ort, an den Berta nicht kommt. Zu eng, zu dunkel, zu wenig Bananen.") % p.player_name
	if main._flat(p.global_position).distance_to(main._flat(lp.global_position)) < NAH:
		return tr("%s steht doch gleich da vorne! Berta fliegt nicht für ein paar Schritte.") % p.player_name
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
	var weit := a.distance_to(b)
	var dur := clampf(weit / 80.0, 2.6, 7.0)
	var sag := -clampf(weit * 0.14, 9.0, 60.0)      # negativ: Bogen über die Baumkronen
	ziel_peer = peer
	main._ride_start("tukan", a, b, dur, sag)
	flug_fx.rpc(ich_id(), a, b, dur, sag, randi() % 3)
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


## Rein zum Ansehen: der Flug selbst läuft über main._ride_start beim Fliegenden
@rpc("any_peer", "call_local", "reliable")
func flug_fx(peer: int, a: Vector3, b: Vector3, dur: float, sag: float, z: int) -> void:
	var s := multiplayer.get_remote_sender_id()   # 0 = direkt aufgerufen (Bilder, Prüfung)
	if s != 0 and s != peer or not a.is_finite() or not b.is_finite() or headless or fluege.any(func(x): return x.peer == peer):
		return
	var f := figur("tukan", main, a + Vector3(0, HAENGT, 0), 0.0, 3.2)
	f.n.set_meta("darf_rein", true)
	fluege.append({"f": f, "peer": peer, "a": a, "b": b, "dur": clampf(dur, 1.0, 9.0), "sag": clampf(sag, -80.0, 0.0), "t": 0.0, "z": absi(z)})
	pose_an(peer, dur, _haengt)
	sagt(f, 1.15, tr(LOS[absi(z) % LOS.size()]), 3.0)
	ton("schnatter", a, 0.0, 0.8)
	ton("huiii", a, -5.0)


## Am Kragen: die Beine strampeln, die Arme rudern
func _haengt(p: Node3D, t: float) -> void:
	p.model.rotation.x = 0.25
	p.leg_l.rotation.x = sin(t * 9.0) * 0.8
	p.leg_r.rotation.x = -sin(t * 9.0) * 0.8
	p.arm_l.rotation = Vector3(0.4 + sin(t * 7.0) * 0.5, 0, -1.1)
	p.arm_r.rotation = Vector3(0.4 - sin(t * 7.0) * 0.5, 0, 1.1)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null:
		return
	if ziel_peer != 0 and main.ride_kind != "tukan":
		_landen()
	for x in fluege.duplicate():
		x.t += delta / x.dur
		var k := clampf(x.t, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)                  # wie player.gd
		var ri: Vector3 = main._flat(x.b - x.a).normalized()
		var n: Node3D = x.f.n
		bewegen(x.f, delta, 0.0, "flug")
		dreht(x.f, ri, delta, 9.0)
		if x.t <= 1.0:
			var p = main._player(x.peer)
			var o: Vector3 = x.a.lerp(x.b, k) - Vector3(0, x.sag * sin(PI * k), 0)
			if p and x.t > 0.06 and x.t < 0.97 and p.global_position.distance_to(o) < 12.0:   # genau über dem, den sie trägt
				o = p.global_position
			n.global_position = o + ri * 0.55 + Vector3(0, HAENGT, 0)
		else:
			if not x.has("da"):
				x["da"] = true
				sagt(x.f, 1.15, tr(DA[x.z % DA.size()]), 2.6)
			n.global_position += (ri * 5.0 + Vector3(0, 5.5, 0)) * delta * minf(3.0, (x.t - 1.0) * x.dur)
			if (x.t - 1.0) * x.dur > 4.0:
				n.queue_free()
				fluege.erase(x)


## Der Freund ist inzwischen vielleicht weitergelaufen: dort absetzen, wo er jetzt ist
func _landen() -> void:
	var lp = main.local_player
	var p = main._player(ziel_peer)
	ziel_peer = 0
	if p and draussen_(p.global_position) and p.global_position.distance_to(lp.global_position) < 60.0:
		main.build_all_near(p.global_position)
		lp.global_position = landeplatz(p, lp.global_position - lp.global_basis.z) + Vector3(0, 0.15, 0)
	lp.velocity = Vector3.ZERO
	if headless:
		return
	main.chips(lp.global_position + Vector3(0, 0.4, 0), Color(0.75, 0.62, 0.42), 16)
	ton("plumps", lp.global_position, -3.0, 0.9)


func selbsttest() -> Array:
	var f := []
	if grund(ich_id()) == "" or grund(987654) == "":
		f.append("zumfreund fliegt zu niemandem")
	var a: Vector3 = main.local_player.global_position
	var q := landeplatz(main.local_player, a + Vector3(9, 0, 0))
	if q.distance_to(a) > 1.7:
		f.append("zumfreund landet daneben %s" % q)
	if draussen_(Vector3(main.CAVE_X, 0, 0)) or not draussen_(main.CENTER):
		f.append("zumfreund kennt draußen nicht")
	return f


func posen() -> void:
	main.shot_posen.append(["zumfreund_flug", func():
		main.day_time = 0.42
		main._pose(Vector3(2, 0.2, 300), Vector3(0, 0.2, 280), 0.1)
		flug_fx(ich_id(), Vector3(2, 0.2, 300), Vector3(0, 0.2, 240), 9.0, -30.0, 0)
		main._ride_start("tukan", Vector3(2, 0.2, 300), Vector3(0, 0.2, 240), 9.0, -30.0)
		await get_tree().create_timer(1.7).timeout
		var o: Vector3 = main.local_player.global_position
		bildkamera(o + Vector3(6.5, 1.5, -3.5), o + Vector3(0, 1.8, 0))
		await get_tree().create_timer(0.2).timeout])
	main.shot_posen.append(["zumfreund_aus", func(): bildkamera(Vector3.ZERO, Vector3.ZERO, true)])
