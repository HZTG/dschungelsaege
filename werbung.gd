extends Node
## Update 167: Szenen für den Steam-Film, aus dem echten Spiel. Nur mit --werbung=SZENE, sonst nie geladen.
## Aufruf (langsamer Rechner ist egal, jedes Bild bekommt genau 1/30 Sekunde, Ton kommt mit):
##   godot --write-movie x.avi --fixed-fps 30 --resolution 1920x1080 --path . -- --host --shot --nohud --werbung=band
## Bis "WERBUNG AB BILD n" wird nichts gezeichnet, dort beginnt die Szene. "WERBUNG BIS BILD n" ist das Ende.

const SEK := {"hacken": 4.6, "fall": 5.0, "huckepack": 4.4, "affen": 4.4, "theater": 5.0, "opa": 5.0, "saege": 5.6, "riese": 5.0, "band": 6.0, "schiff": 5.0, "mega": 6.0,
	"probe": 15.6, "tafel": 1.0}   # diese zwei nur zur Kontrolle der Probe-Version

var main: Node
var kam: Camera3D
var t := -1.0
var kontrolle := false
var weg: Callable    # Sekunde -> [Ort, Blickpunkt]
var takt: Callable   # Sekunde


func lauf(szene: String) -> void:
	main.get_viewport().disable_3d = true
	Engine.max_fps = 0
	kam = Camera3D.new()
	kam.fov = 48.0
	kam.far = 900.0
	main.add_child(kam)
	main.cfg.filme = true
	main.local_player.set_meta("reel", true)
	main.world_event = ""
	main.day_time = 0.42
	main.draussen.klima.force = "trocken"
	if main.local_player.first_person:
		main.local_player.toggle_view()
	main.local_player.model.visible = true
	await call("_" + szene)
	await warte(2.0)
	if weg.is_valid():
		var o: Array = weg.call(0.0)
		kam.look_at_from_position(o[0], o[1])
		kam.current = true
		main.build_all_near(o[1])
		main.build_all_near(o[0])
		main.zonen.sofort(o[1])
	await warte(4.0)
	main.get_viewport().disable_3d = false
	for i in 4:
		_ohne_schrift()
		await get_tree().process_frame
	print("WERBUNG AB BILD ", Engine.get_frames_drawn())
	t = 0.0
	while t < float(SEK[szene]):
		await get_tree().process_frame
	print("WERBUNG BIS BILD ", Engine.get_frames_drawn())
	get_tree().quit()


func warte(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _process(delta: float) -> void:
	if t < 0.0:
		return
	t += delta
	if takt.is_valid():
		takt.call(t)
	if weg.is_valid():
		var o: Array = weg.call(t)
		kam.look_at_from_position(o[0], o[1])
		kam.current = true
	_ohne_schrift()


## Kein Fenster, keine Meldung, keine schwebenden Namen und Zahlen
func _ohne_schrift() -> void:
	if kontrolle:
		return
	for l in get_tree().root.find_children("*", "CanvasLayer", true, false):
		l.visible = false
	main.ui_root.visible = false
	for l in main.find_children("*", "Label3D", true, false):
		if l.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			l.visible = false


func _freund(i: int, wo: Vector3, zu: Vector3) -> Node3D:
	var neu: bool = not main.players_node.has_node(str(71 + i))
	var p: Node3D = main._spawn_player(71 + i)
	if neu:
		p.player_name = ["Mara", "Jonas", "Ole"][i]
		p._apply_skin(1 + i * 2)
		p.position = wo
		for l in p.find_children("*", "Label3D", true, false):
			l.visible = false
	p.target_pos = wo
	p.yaw = main._yaw_to(wo, zu)
	p.target_yaw = p.yaw
	return p


func _baum(z: int) -> int:
	var ziel: Vector3 = main._polar(z, -PI / 2, 0.55)
	var b := -1
	for i in main.t_pos.size():
		if main.t_zone[i] == z and main.t_size[i] == 2 and main.t_state[i] == 0 and (b < 0 or main.tree_pos(i).distance_to(ziel) < main.tree_pos(b).distance_to(ziel)):
			b = i
	return b


## Holzfäller am dicken Baum, Platz drum herum. Kamera von schräg vorn.
func _hacken(frei := 7.0) -> int:
	main.sync_team([0.0, 15, 20, 0, 2, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
	var b := _baum(2)
	var tp: Vector3 = main.tree_pos(b)
	main.set_tree_states(PackedInt32Array(range(main.t_pos.size()).filter(func(i): return i != b and main.tree_pos(i).distance_to(tp) < frei)), 2)
	var lp = main.local_player
	var r: float = main.tree_r(b)
	lp.position = tp + Vector3(-0.75, 0.1, r + 1.3)
	lp.yaw = 0.0
	lp.pitch = -0.12
	main.t_hp[b] = 1.0e9
	takt = func(_t: float) -> void:
		lp.set_meta("autochop", true)
		lp.stuck = false
	weg = func(s: float) -> Array:
		var w := lerpf(0.95, 0.55, s / 4.6)
		return [tp + Vector3(sin(w) * (r + 3.4), 2.0, r * 0.4 + cos(w) * (r + 3.4)), tp + Vector3(-0.35, 1.45, r + 0.6)]
	return b


func _fall() -> void:
	var b: int = _hacken(22.0)
	var tp: Vector3 = main.tree_pos(b)
	var h: float = main.tree_h(b)
	var lp = main.local_player
	takt = func(s: float) -> void:
		lp.set_meta("autochop", true)
		lp.stuck = false
		if s > 0.7 and main.t_state[b] == 0:
			main.t_hp[b] = 0.5
		if s > 1.6 and main.t_state[b] == 0:
			main.fell_tree(b, Vector3.FORWARD)
	weg = func(s: float) -> Array:
		return [tp + Vector3(h * 0.85 + 2.0 + s * 0.3, h * 0.22 + 1.2, h * 0.32), tp + Vector3(0, h * lerpf(0.42, 0.2, smoothstep(1.2, 3.2, s)), -h * lerpf(0.05, 0.4, smoothstep(1.2, 3.2, s)))]


## Drei Freunde rennen durchs Camp, einer lässt sich tragen
func _huckepack() -> void:
	var c: Vector3 = main.CENTER
	main.local_player.position = c + Vector3(-60, 0.5, -30)
	var pfad := func(s: float, x: float) -> Vector3: return Vector3(c.x + 9.0 + x, 0.0, c.z + 14.0 - s * 4.6)
	for i in 3:
		_freund(i, pfad.call(0.0, 0.0), pfad.call(1.0, 0.0))
	main.funktionen.team.quatsch.traegt = {72: [71, "huckepack"]}
	takt = func(s: float) -> void:
		_freund(0, pfad.call(s, 0.0), pfad.call(s + 1.0, 0.0))
		_freund(2, pfad.call(s - 0.5, 1.7), pfad.call(s + 0.5, 1.7))
	weg = func(s: float) -> Array:
		var p: Vector3 = pfad.call(s, 0.3)
		return [p + Vector3(-2.6, 1.7, -5.2 + s * 0.4), p + Vector3(0.2, 1.25, 0)]


## Affen rennen mit dem Holz davon, der Holzfäller hinterher
func _affen() -> void:
	var c: Vector3 = main.CENTER
	main.shot_freeze = true
	var lp = main.local_player
	var pfad := func(s: float, x: float) -> Vector3: return Vector3(c.x + 9.0 + x, 0.0, c.z + 14.0 - s * 4.4)
	takt = func(s: float) -> void:
		for k in 3:
			var m: Dictionary = main.monkeys[k]
			m.state = "flee"
			m.hold = k != 1
			m.pos = pfad.call(s + 0.75 - k * 0.12, (k - 1) * 1.25)
			m.target = pfad.call(s + 3.0, (k - 1) * 1.25)
			m.node.position = m.pos
			m.node.rotation.y = 0.0
			m.node.visible = true
		lp.position = pfad.call(s - 0.5, 0.2) + Vector3(0, lp.position.y - lp.global_position.y + 0.05, 0)
		lp.velocity = Vector3(0, 0, -4.4)
		lp.yaw = 0.0
	takt.call(0.0)
	weg = func(s: float) -> Array:
		var p: Vector3 = pfad.call(s, 0.0)
		return [p + Vector3(-2.2, 1.5, -8.2 + s * 0.3), p + Vector3(0, 1.0, -1.0)]


func _theater() -> void:
	var fk: Node = main.funktionen
	main.unlocked_zone = 20
	main._pose(fk.affendorf.w(Vector3(2.4, 0.5, 1.35)), fk.affendorf.w(fk.affentheater.BUEHNE), 0.0)
	main.local_player.toggle_view()
	main.local_player.model.visible = false
	await warte(3.0)
	fk.affentheater.los([["affen", "Adrian", 34]])
	fk.affentheater.akt_da = -1
	takt = func(s: float) -> void: fk.affentheater.halt = fk.affentheater.VOR + 0.6 + s
	var b: Vector3 = fk.affendorf.w(fk.affentheater.BUEHNE)
	var v: Vector3 = (fk.affendorf.w(Vector3(2.4, 0.5, 1.35)) - b).normalized()
	weg = func(s: float) -> Array: return [b + v * (6.4 - s * 0.35) + Vector3(0, 2.0, 0), b + Vector3(0, 1.45, 0)]


## Opa bringt die Axt (anfang.opa_kommt), mit der Kamera aus dem Spiel
func _opa() -> void:
	var an: Node = main.anfang
	an._hinstellen()
	await warte(1.0)
	an.opa_kommt(main._my_id(), main.tree_pos(an.baum))
	await _aus_film(1.6)


func _saege() -> void:
	main.tool_level = main.sbau.STUFE
	main.prog.gebaut["werkstatt"] = true
	await warte(2.0)
	main.sbau.zug_fx(3, true, main._my_id())
	await warte(0.7)
	await _aus_film(4.6)


func _aus_film(ab: float) -> void:
	while main.film.an and main.film.t < ab - 6.0:   # lauf() wartet noch 6 Sekunden, bis dahin steht der Film
		await get_tree().process_frame
	var f: Callable = main.film.fahrt
	main.film.set_process(false)
	main.film.t = ab
	takt = func(_s: float) -> void:
		main.film.set_process(true)
	weg = func(_s: float) -> Array: return f.call(main.film.t)


func _riese() -> void:
	var r: Node = main.draussen.wald.riesen
	main.unlocked_zone = 25
	if not main.prog.get("wald", {}).has("b"):
		main.prog["wald"] = {"b": r.suchen()}
	r.setzen()
	r.schneise()
	var z := 12
	var p: Vector3 = r.ort(z)
	var v: Vector3 = r._zum_weg(p)
	main.local_player.position = p + v * 6.5 + v.cross(Vector3.UP) * 1.2 + Vector3(0, 0.3, 0)
	main.local_player.yaw = atan2(v.x, v.z)
	main.build_all_near(p)
	await warte(3.0)
	main.stur.wecken(r.baum[z], 1)
	var gemacht := [false]
	takt = func(s: float) -> void:
		if s > 1.6 and not gemacht[0]:
			gemacht[0] = true
			main.stur.stur_streich("gaehnt", 1)
	weg = func(s: float) -> Array: return [p + v * (12.5 - s * 0.5) + v.cross(Vector3.UP) * 3.2 + Vector3(0, 1.5, 0), p + Vector3(0, 4.6, 0)]


func _band() -> void:
	var f: Vector3 = main._flat(main.FIRE_POS)
	main.unlocked_zone = 6
	main.day_time = 0.86
	main.funktionen.campfest.feiern("", true)
	main.funktionen.campmusik.tanz_n = 8
	main.local_player.position = f + Vector3(-7.0, 0.3, 1.5)
	for i in 3:
		_freund(i, f + Vector3(-9.0 + i * 1.6, 0, -1.8 - (i % 2)), f + Vector3(-2, 0, 8))
	main.wish_song("Drunken Sailor", main.juke.text_notes(main.juke.SONGS[4].n, 150.0))
	await warte(6.0)
	takt = func(_s: float) -> void: main.day_time = 0.86
	weg = func(s: float) -> Array: return [f + Vector3(-1.6 - s * 0.5, 2.0 + s * 0.12, 7.6 - s * 0.25), f + Vector3(-6.0, 1.5, -3.0)]


func _schiff() -> void:
	var i: Node = main.draussen.insel
	main.prog["inseln"] = true
	main.unlocked_zone = main.MAX_ZONE
	await i._pose_see(Vector3(0.6, i.DECK + 0.1, 2.2), 0.25, 6.0)
	main.local_player.toggle_view()
	main.local_player.model.visible = true
	takt = func(s: float) -> void: i.fahrt.t = 6.0 + s
	weg = func(s: float) -> Array: return [i.SEE + Vector3(15.0 - s * 0.7, 4.2, -15.0 + s * 1.2), i.SEE + Vector3(0, 3.6, -1.0)]


## Nur ein Blick von weit weg, das Ende verrät er nicht
func _mega() -> void:
	main.unlocked_zone = 20
	var w: Node = main.draussen.wald
	var z := 21
	var p: Vector3 = main._at_q(-PI / 2.0, main.ZR[z] - 4.0)
	var m: Vector3 = main.mega_pos()
	main.local_player.position = p + Vector3(0, 0.3, 0)
	main.day_time = 0.34
	weg = func(s: float) -> Array:
		var u := smoothstep(0.0, 6.0, s)
		return [p + Vector3(6.0 - 6.0 * u, w.wipfel(z) + 3.0 + 9.0 * u, 26.0 - 30.0 * u), m + Vector3(0, w.wipfel(z) + 14.0 + 10.0 * u, 0)]


## Kontrolle: der große Moment am Tor (mit --probe)
func _probe() -> void:
	kontrolle = true
	_am_tor()
	takt = func(s: float) -> void:
		if s < 0.1:
			main.probe.moment()


func _tafel() -> void:
	kontrolle = true
	var x := _am_tor()
	weg = func(_s: float) -> Array: return [x * Vector3(2.6, 2.0, -10.2), x * Vector3(2.4, 1.9, -5.4)]


func _am_tor() -> Transform3D:
	main.sync_team([1.0e6, 15, 20, 0, 5, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
	main.prog["waechter"] = 6
	var x: Transform3D = main.draussen.wald.tor.ort(6, 1)
	var p: Vector3 = x * Vector3(0, 0.3, -9)
	main.local_player.position = p
	main.build_all_near(x.origin)
	return x
