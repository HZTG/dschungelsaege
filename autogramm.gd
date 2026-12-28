extends "res://zielmodul.gd"
## Runde 215 Autogrammstunde: nach einem großen Konzert (konzert.gd) steht ein Tisch neben der Tanzfläche, und zehn Leute aus dem Publikum stellen
## sich an. Der Vorderste hält die Pfote hin, [E] drückt den Stempel darauf, alle dürfen stempeln. Manche wollen zwei Abdrücke.
## Der Host zählt die Stempel und sagt es allen. Dazu ein kleines Trinkgeld je Stempel, gemerkt wird nichts.

const PASSANTEN := preload("res://passanten.gd")
const G := "bandfans215"
const N := 10
const WILL := [1, 1, 2, 1, 1, 1, 3, 1, 2, 1]      # so viele Abdrücke will jeder
const SATZ_ := ["Danke! Diese Pfote wasche ich nie wieder.", "Für mich und für meine Tante, die Schildkröte!", "Die andere Pfote auch, bitte!", "Ich habe ganz vorne getanzt. Hast du mich gesehen?",
	"Der Bass war so schön, mein Bauch wackelt noch.", "Das zeige ich morgen allen im Wald!", "Noch einer! Und noch einer, das kitzelt so schön.", "Kommt ihr bald wieder?", "Einer für heute und einer für morgen!", "Ich bin extra hiergeblieben. Danke!"]
const NOCH := "Und noch einer, bitte!"
const ABSTAND := 1.0
const VORN := 1.05                # so weit steht der Vorderste von der Tischmitte
const MS := 800                   # so schnell hintereinander geht es
const MUEDE_S := 100.0            # stempelt so lange keiner, gehen sie nach Hause
const FARBEN := [Color(0.15, 0.32, 0.85), Color(0.85, 0.16, 0.2), Color(0.1, 0.55, 0.25), Color(0.6, 0.2, 0.7), Color(0.95, 0.5, 0.05)]

var laeuft := false
var platz := Transform3D.IDENTITY  # Tisch, -Z zeigt zur Schlange
var stempel := 0                   # so viele Abdrücke gibt es schon
var letzt := 0
var still_t := 0.0
var leute: RefCounted
var tisch: Node3D
var blase: Label3D
var blase_t := 0.0


# ---------------------------------------------------------------- Rechnen

static func summe() -> int:
	return WILL.reduce(func(a, b): return a + b, 0)


## [wer ist vorn, wie viele Abdrücke hat er schon]
static func dran(s: int) -> Array:
	for i in WILL.size():
		if s < WILL[i]:
			return [i, s]
		s -= WILL[i]
	return [WILL.size(), 0]


func ort(k: int) -> Vector3:
	return platz * Vector3(0, 0, -VORN - k * ABSTAND)


## Ein freier Platz neben der Tanzfläche, an dem Tisch und Schlange stehen können
func suchen() -> Transform3D:
	var ko: Node = fk.konzert
	var tanz: Vector3 = ko.feuer() + fk.campmusik.TANZ
	for r in [5.0, 6.5, 8.0, 10.0]:
		for i in 16:
			var c: Vector3 = tanz + Vector3(-1, 0, 0).rotated(Vector3.UP, i * TAU / 16.0 * (1 if i % 2 else -1)) * r
			for d in 8:
				var x := Transform3D(Basis(Vector3.UP, PI / 2 + d * PI / 4.0), c)
				if range(-1, N + 1).all(func(k): var p: Vector3 = x * Vector3(0, 0, -VORN - k * ABSTAND * 0.9); return p.distance_to(tanz) > 3.4 and ko._platz_frei(p, 0.55)):
					return x
	return Transform3D(Basis(Vector3.UP, PI / 2), tanz + Vector3(-1.0, 0, 5.0))


# ---------------------------------------------------------------- Host

## Aus konzert._host: das Konzert ist vorbei
func beginnt() -> void:
	var nah: bool = main.players_node.get_children().any(func(p): return p.global_position.distance_to(fk.konzert.feuer()) < fk.konzert.WEIT)
	if not laeuft and nah and not main.band_pause():
		still_t = 0.0
		los.rpc(suchen(), 0)


@rpc("any_peer", "call_local", "reliable")
func req_stempel() -> void:
	if host():
		stempeln(main._sender())


func stempeln(s: int) -> bool:
	var p = main._player(s)
	var jetzt := Time.get_ticks_msec()
	if not laeuft or p == null or jetzt - letzt < MS or p.global_position.distance_to(ort(0)) > 5.0:
		return false
	letzt = jetzt
	still_t = 0.0
	var g: float = fk.preis(0.12)
	main.money += g
	gestempelt.rpc(stempel, s)
	if stempel >= summe():
		main._send_team(0, "Alle %d Fans haben einen Stempel auf der Pfote. Sie winken noch, bis sie im Wald sind." % N)
		schluss.rpc()
	return true


func fuer_neue(id: int) -> void:
	if laeuft:
		los.rpc_id(id, platz, stempel)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func los(x: Transform3D, s: int) -> void:
	laeuft = true
	platz = x
	stempel = clampi(s, 0, summe())
	letzt = Time.get_ticks_msec() + 3500    # so lange brauchen sie bis zum Tisch
	if headless:
		return
	_weg()
	tisch = Node3D.new()
	tisch.transform = x
	main.add_child(tisch)
	fk.teil(tisch, G, "Tisch", Vector3.ZERO)
	for ry in [PI, 0.0]:
		fk.schild(tisch, "Autogramme", Vector3(1.25, 1.3, -0.07 if ry > 0.0 else 0.03), 32, Color(0.5, 0.14, 0.1), ry)
	if main.local_player and main.local_player.global_position.distance_to(x.origin) > 1.6:
		fk.kollision(tisch, [[Vector3(1.4, 0.85, 0.75), Vector3(0, 0.42, 0)]])
	tisch.scale = Vector3.ONE * 0.05
	tisch.create_tween().tween_property(tisch, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	leute = PASSANTEN.new(main)
	leute.hin = x * Vector3(0, 0, 1.0)
	var da: Array = fk.konzert.leute.filter(func(f): return is_instance_valid(f.n) and f.n.visible)
	var vorn: int = dran(stempel)[0]
	for i in range(vorn, N):
		if i < da.size():      # sie kommen direkt aus dem Publikum
			var f: Dictionary = da[i]
			fk.konzert.leute.erase(f)
			f.erase("weg")
			f["i"] = i
			f.warte = (i - vorn) * 0.25
			leute.schick(f, ort(i - vorn))
			leute.liste.append(f)
		else:
			leute.dazu(i, ort(i - vorn) + x.basis * Vector3(1.5, 0, -6.0 - i * 0.6), ort(i - vorn), (i - vorn) * 0.25)
	if main.local_player and main.local_player.global_position.distance_to(x.origin) < fk.konzert.RUF:
		main.notify_local("Die Leute wollen Autogramme! Geh zum Tisch neben der Tanzfläche und stemple ihnen die Pfote.")


func _vorn() -> Dictionary:
	var i: int = dran(stempel)[0]
	for f in leute.liste if leute else []:
		if f.i == i and not f.has("weg"):
			return f
	return {}


@rpc("authority", "call_local", "reliable")
func gestempelt(war: int, wer: int) -> void:
	var f := _vorn()
	stempel = war + 1
	if headless or leute == null or f.is_empty():
		return
	var d := dran(stempel)
	var fertig: bool = d[0] != f.i
	f["fest"] = true
	_abdruck(f, dran(war)[1], wer)
	_sagt(f, SATZ_[f.i] if fertig else NOCH)
	if fertig:
		var l := leute
		get_tree().create_timer(0.7).timeout.connect(func():
			if l != leute or not is_instance_valid(f.n):
				return
			f.erase("fest")
			f.klatsch = 0.0
			l.schick(f, platz * Vector3(4.5 if f.i % 2 else -4.5, 0, -18.0), true)
			for g in l.liste:
				if not g.has("weg"):
					l.schick(g, ort(g.i - f.i - 1)))


func _sagt(f: Dictionary, t: String) -> void:
	if blase and is_instance_valid(blase):
		blase.queue_free()
	blase = fk.blase(f.n, 2.5)
	blase.text = tr(t)
	blase.visible = true
	blase_t = 3.2


## Der Stempel fliegt vom Kissen auf die Pfote und zurück, der Abdruck bleibt
func _abdruck(f: Dictionary, k: int, wer: int) -> void:
	var st: MeshInstance3D = fk.teil(main, G, "Stempel", Vector3.ZERO)
	var a: Vector3 = platz * Vector3(-0.4, 0.9, -0.02)
	var arm: Node3D = f.arm_l if k % 2 else f.arm_r
	var pfote := func() -> Vector3: return arm.global_transform * (f.hand + Vector3(0, 0, 0.0)) if is_instance_valid(arm) else a
	var farbe: Color = FARBEN[posmod(wer, FARBEN.size())]
	var tw := st.create_tween()
	tw.tween_method(func(t: float): st.global_position = a.lerp(pfote.call() + Vector3(0, 0.12, 0), t) + Vector3(0, sin(t * PI) * 0.5, 0), 0.0, 1.0, 0.24)
	tw.tween_callback(func():
		main.play_sfx("holzblock", st.global_position, -4.0, 0.7)
		main.chips(st.global_position, farbe, 6)
		if is_instance_valid(arm):
			var m: MeshInstance3D = fk.teil(arm, G, "Abdruck%d" % (posmod(wer, 3)), f.hand + Vector3(0, 0.02, -0.1 - 0.0))
			m.material_override = fk.mat(farbe)
			m.scale = Vector3.ONE * 1.3
			m.rotation.x = -PI / 2)
	tw.tween_method(func(t: float): st.global_position = (pfote.call() + Vector3(0, 0.12, 0)).lerp(a, t) + Vector3(0, sin(t * PI) * 0.4, 0), 0.0, 1.0, 0.26)
	tw.tween_callback(st.queue_free)


@rpc("authority", "call_local", "reliable")
func schluss() -> void:
	laeuft = false
	if headless or leute == null:
		return
	for f in leute.liste:
		if not f.has("weg") and not f.has("fest"):
			leute.schick(f, platz * Vector3(4.0 if f.i % 2 else -4.0, 0, -18.0), true)
	if is_instance_valid(tisch):
		var t := tisch
		tisch = null
		var tw := t.create_tween()
		tw.tween_interval(6.0)
		tw.tween_property(t, "scale", Vector3.ONE * 0.05, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(t.queue_free)


func _weg() -> void:
	if leute:
		leute.leeren()
	leute = null
	if tisch and is_instance_valid(tisch):
		tisch.queue_free()
	tisch = null


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if laeuft and host():
		still_t += delta
		if still_t > MUEDE_S or main.band_pause() or fk.konzert.phase != "":
			schluss.rpc()
	if leute == null:
		return
	leute.tick(delta, 0.0, 0.0, true)
	blase_t -= delta
	if blase_t <= 0.0 and blase and is_instance_valid(blase):
		blase.queue_free()
		blase = null
	if laeuft:   # der Vorderste streckt die Pfote über den Tisch
		var f := _vorn()
		if not f.is_empty() and f.da:
			f["fest"] = true
			var k: int = dran(stempel)[1]
			var w := minf(1.0, delta * 9.0)
			f.arm_r.rotation.x = lerpf(f.arm_r.rotation.x, 1.45 if k % 2 == 0 else 0.1, w)
			f.arm_l.rotation.x = lerpf(f.arm_l.rotation.x, 1.45 if k % 2 == 1 else 0.1, w)
			f.k.position.y = absf(sin(leute.zeit * 5.0)) * 0.05
	elif leute.liste.is_empty():
		_weg()


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	if headless or not laeuft or leute == null:
		return []
	var f := _vorn()
	return ["pfote"] if not f.is_empty() and f.da and fk.schaut(ort(0) + platz.basis * Vector3(0, 1.0, 0.4), 4.2, 0.72) else []


func prompt(_t: Array) -> String:
	return "[E] Stempel auf die Pfote drücken"


func use(_t: Array) -> void:
	req_stempel.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if SATZ_.size() != N or WILL.size() != N or dran(0) != [0, 0] or dran(3) != [2, 1] or dran(summe()) != [N, 0]:
		f.append("autogramm: Reihenfolge")
	for m in ["Tisch", "Stempel", "Abdruck0", "Abdruck1", "Abdruck2", "Koffer", "Muenze", "Spieldose", "Kurbel"]:
		if main.glb_mesh("res://models/%s.glb" % G, m) == null:
			f.append("autogramm: Modell %s fehlt" % m)
	if fk.konzert.phase != "" or laeuft:
		return f
	var ort0: Vector3 = main.local_player.position
	var geld: float = main.money
	var x := suchen()
	for k in range(-1, N):
		if not fk.konzert._platz_frei(x * Vector3(0, 0, -VORN - k * ABSTAND * 0.9), 0.4):
			f.append("autogramm: die Schlange steht in etwas drin (%d)" % k)
			break
	main.local_player.position = fk.konzert.feuer() + Vector3(-3, 0.3, 0)
	beginnt()
	if not laeuft or stempeln(1):
		f.append("autogramm: beginnt falsch")
	main.local_player.position = platz * Vector3(0, 0.3, 1.2)
	for k in summe() + 3:
		letzt = -9999
		stempeln(1)
	if laeuft or stempel != summe() or main.money <= geld:
		f.append("autogramm: %d Stempel, läuft %s" % [stempel, laeuft])
	still_t = 0.0
	los(suchen(), 0)
	main.local_player.position = platz * Vector3(0, 0.3, 12.0)
	letzt = -9999
	if stempeln(1):
		f.append("autogramm: stempelt von weitem")
	schluss()
	_weg()
	main.money = geld
	main.local_player.position = ort0
	return f


func posen() -> void:
	var ma = main
	var blick := func(von: Vector3, zu: Vector3): ma._pose(platz * von, platz * zu, -0.12)
	ma.shot_posen.append(["ag_schlange", func():
		ma.day_time = 0.62
		ma.local_player.position = fk.konzert.feuer() + Vector3(-3, 0.3, 0)
		fk.konzert.leute_kommen(fk.konzert.plaetze(26), fk.konzert.bogen_xf(), fk.konzert.feuer() + Vector3(-30, 0, 0))
		for l in fk.konzert.leute:
			l.n.position = l.ziel
			l.n.visible = true
		los(suchen(), 0)
		blick.call(Vector3(2.6, 0.1, 2.2), Vector3(-0.6, 0.9, -2.4))
		await get_tree().create_timer(6.0).timeout])
	ma.shot_posen.append(["ag_stempel", func():
		blick.call(Vector3(0.7, 0.1, 1.6), Vector3(0, 1.0, -1.0))
		for k in 3:
			letzt = -9999
			gestempelt(stempel, 1)
			await get_tree().create_timer(1.7).timeout])
	ma.shot_posen.append(["ag_abdruck", func():
		gestempelt(stempel, 1)
		await get_tree().create_timer(0.33).timeout])
