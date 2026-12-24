extends Node
## Update 167: Szenen für den Steam-Film, aus dem echten Spiel. Nur mit --werbung=SZENE, sonst nie geladen.
## Aufruf (langsamer Rechner ist egal, jedes Bild bekommt genau 1/30 Sekunde, Ton kommt mit):
##   godot --write-movie x.avi --fixed-fps 30 --resolution 1920x1080 --path . -- --host --shot --nohud --werbung=band
## Bis "WERBUNG AB BILD n" wird nichts gezeichnet, dort beginnt die Szene. "WERBUNG BIS BILD n" ist das Ende.

const SEK := {"hacken": 4.6, "fall": 5.0, "huckepack": 4.4, "affen": 4.4, "theater": 5.0, "opa": 6.0, "saege": 4.6, "riese": 5.0, "band": 6.0, "schiff": 5.0, "mega": 5.5,
	"bahn": 5.5, "erwacht": 9.0, "konzert": 6.0, "dorf": 6.0,   # Update 177
	"vier": 4.0, "camp": 4.0, "saegewerk": 4.0, "riesenbaum": 4.0, "lava": 4.0, "kristall": 4.0, "rodel": 4.0,   # Standbilder für die Steam-Seite
	"pruefe": 30.0, "probe": 15.6, "tafel": 1.0}   # diese zwei nur zur Kontrolle der Probe-Version

const SCHILD := preload("res://namensschild.gd")

var main: Node
var kam: Camera3D
var t := -1.0
var kontrolle := false
var weg: Callable    # Sekunde -> [Ort, Blickpunkt]
var takt: Callable   # Sekunde


func lauf(szene: String) -> void:
	process_priority = 900   # nach den Figuren, sonst nehmen sie die Arme gleich wieder herunter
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
	main.jz_force = 1   # Sommer: der Dschungel ist grün
	main.draussen.klima.force = "trocken"
	if main.local_player.first_person:
		main.local_player.toggle_view()
	main.local_player.model.visible = true
	main.interact.set_process(false)   # kein Umriss um das, was er gerade ansieht
	await call("_" + szene)
	await warte(2.0)
	if weg.is_valid():
		var o: Array = weg.call(0.0)
		kam.look_at_from_position(o[0], o[1])
		kam.current = true
		if szene != "schiff":  # mitten auf dem Meer wächst nichts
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
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--standbild="):  # Bilder für die Steam-Seite: snap_SZENE_SEKUNDE.png statt Film
			for s in a.get_slice("=", 1).split(","):
				while t < float(s):
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				main.get_viewport().get_texture().get_image().save_png("user://snap_%s_%s.png" % [szene, s])
				print("STANDBILD ", szene, " ", s)
			get_tree().quit()
			return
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
	if not kontrolle:
		main.env_res.fog_density = 0.0012   # klare Luft fürs Bild
	_ohne_schrift()
	if not kontrolle:   # dicht vor der Kamera sind sie nur helle Flecken
		for n in [main.rain, main.leben.bf_mm, main.leben.leaves, main.draussen.wald.wetter, main.draussen.klima.staub]:
			if n:
				n.visible = false
		for n in main.find_children("*", "CPUParticles3D", true, false):
			if n.global_position.distance_to(kam.global_position) < 5.0:
				n.visible = false
		if main.funktionen.wegvogel.vogel:
			main.funktionen.wegvogel.vogel.visible = false


## Kein Fenster, keine Meldung, keine schwebenden Namen und Zahlen
func _ohne_schrift() -> void:
	if kontrolle:
		return
	for l in get_tree().root.find_children("*", "CanvasLayer", true, false):
		l.visible = false
	main.ui_root.visible = false
	for h in main.interact.huellen:   # goldener Umriss
		h[0].visible = false
		h[2].visible = false
	for l in main.find_children("*", "Label3D", true, false):
		if l.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			l.visible = false
	for n in main.players_node.find_children("*", "Node3D", true, false):
		if n.get_script() == SCHILD:
			n.visible = false


## Das Unterholz steht sonst vor der Kamera
func _ohne_kraut() -> void:
	for k in main.plant_vis:
		for mi in main.plant_vis[k]:
			mi.visible = false


## Pfosten, Schilder und Laternen dicht vor der Kamera
func _nah_frei(r: float) -> void:
	for m in main.find_children("*", "MeshInstance3D", true, false):
		var k: AABB = m.global_transform * m.get_aabb()
		if k.get_longest_axis_size() < 7.0 and k.grow(r).has_point(kam.global_position) and not main.players_node.is_ancestor_of(m):
			m.visible = false


## Bäume weg, die der Kamera im Bild stehen
func _frei(orte: Array, r: float) -> void:
	main.set_tree_states(PackedInt32Array(range(main.t_pos.size()).filter(func(i): return orte.any(func(o): return main._flat(main.tree_pos(i)).distance_to(main._flat(o)) < r))), 2)


func _freund(i: int, wo: Vector3, zu: Vector3) -> Node3D:
	var neu: bool = not main.players_node.has_node(str(71 + i))
	var p: Node3D = main._spawn_player(71 + i)
	if neu:
		p.player_name = ["Mara", "Jonas", "Ole"][i]
		p._apply_skin([9, 2, 3][i])
		p.position = wo
		p.collision_layer = 0   # sonst findet _ground_y ihn selbst und er steigt in die Luft
		for l in p.find_children("*", "Label3D", true, false):
			l.visible = false
	p.target_pos = wo
	p.yaw = main._yaw_to(wo, zu)
	p.target_yaw = p.yaw
	return p


func _figur(i: int) -> Node3D:
	return main.players_node.get_node(str(71 + i))


func _baum(z: int) -> int:
	var ziel: Vector3 = main._polar(z, -PI / 2, 0.55)
	var b := -1
	for i in main.t_pos.size():
		if main.t_zone[i] == z and main.t_size[i] == 2 and main.t_state[i] == 0 and (b < 0 or main.tree_pos(i).distance_to(ziel) < main.tree_pos(b).distance_to(ziel)):
			b = i
	return b


## Holzfäller am dicken Baum, Platz drum herum. Kamera von schräg vorn.
func _hacken(frei := 7.0, zone := 2, axt := 15) -> int:
	main.sync_team([0.0, axt, 20, 0, zone, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
	var b := _baum(zone)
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


## Drei Freunde rennen den Waldweg entlang, einer lässt sich tragen
func _huckepack() -> void:
	main.unlocked_zone = 3
	main.local_player.position = main.zonen._weg_punkt(1, 70.0) + Vector3(0, 0.5, 0)
	for i in 3:
		_freund(i, _pfad(0.0, 0.0), _pfad(1.0, 0.0))
	main.funktionen.team.quatsch.traegt = {72: [71, "huckepack"]}
	_frei(range(0, 9).map(func(i): return _pfad(i, -0.8)), 4.6)
	takt = func(s: float) -> void:
		_freund(0, _pfad(s, -0.6), _pfad(s + 1.0, -0.6))
		_freund(2, _pfad(s - 0.45, 1.1), _pfad(s + 0.55, 1.1))
	weg = func(s: float) -> Array:
		return [_pfad(s + 1.05 - s * 0.05, -1.5) + Vector3(0, 1.75, 0), _pfad(s - 0.1, 0.0) + Vector3(0, 1.3, 0)]


## Waldweg 1 aus Zone 1 zum Camp, s Sekunden im Laufschritt, x Meter neben der Mitte
func _pfad(s: float, x: float) -> Vector3:
	var r := 102.0 - s * 4.6
	var a: Vector3 = main.zonen._weg_punkt(1, r)
	var v: Vector3 = main._flat(main.zonen._weg_punkt(1, r - 1.0) - a).normalized()
	var p: Vector3 = main._flat(a) + v.cross(Vector3.UP) * x
	p.y = main._ground_y(p, 0.0)
	return p


## Affen rennen mit dem Holz davon, der Holzfäller hinterher
func _affen() -> void:
	main.unlocked_zone = 3
	main.shot_freeze = true
	main.local_player.collision_layer = 0   # sonst trifft die Suche nach dem Boden (_pfad) ihn selbst und er steigt in die Luft
	_frei(range(0, 9).map(func(i): return _pfad(i, -0.8)), 4.6)
	var lp = main.local_player
	takt = func(s: float) -> void:
		for k in 3:
			var m: Dictionary = main.monkeys[k]
			m.state = "flee"
			m.hold = true
			m.held.visible = true
			m.pos = _pfad(s + [0.75, 1.05, 0.85][k], [-1.15, -0.1, 1.5][k])
			var v: Vector3 = _pfad(s + 2.0, 0.0) - _pfad(s + 1.0, 0.0)
			m.target = m.pos + v
			m.node.position = m.pos
			m.node.rotation.y = atan2(-v.x, -v.z)
			m.node.visible = true
		var p := _pfad(s, 0.1)
		var w: Vector3 = _pfad(s + 1.0, 0.1) - p
		lp.position = p + Vector3(0, 0.05, 0)
		lp.velocity = w
		lp.yaw = atan2(-w.x, -w.z)
	takt.call(0.0)
	weg = func(s: float) -> Array:
		return [_pfad(s + 2.05 - s * 0.06, -1.7) + Vector3(0, 1.5, 0), _pfad(s + 0.5, 0.1) + Vector3(0, 0.95, 0)]


func _theater() -> void:
	var fk: Node = main.funktionen
	main.unlocked_zone = 20
	main._pose(fk.affendorf.w(Vector3(2.4, 0.5, 1.35)), fk.affendorf.w(fk.affentheater.BUEHNE), 0.0)
	main.local_player.toggle_view()
	main.local_player.model.visible = false
	await warte(3.0)
	fk.affentheater.los([["affen", "Adrian", 34]])
	fk.affentheater.akt_da = -1
	fk.affentheater.halt = fk.affentheater.VOR + 0.6   # sonst läuft das Stück beim Laden schon durch
	takt = func(s: float) -> void:
		fk.affentheater.halt = fk.affentheater.VOR + 0.6 + s
		fk.affentheater.titel.visible = false   # nennt einen Namen
	var b: Vector3 = fk.affendorf.w(fk.affentheater.BUEHNE)
	var v: Vector3 = (fk.affendorf.w(Vector3(2.4, 0.5, 1.35)) - b).normalized()
	weg = func(s: float) -> Array: return [b + v * (6.4 - s * 0.35) + Vector3(0, 2.0, 0), b + Vector3(0, 1.45, 0)]


## Opa bringt die Axt (anfang.opa_kommt), aber mit eigener ruhiger Kamera von der Seite
func _opa() -> void:
	var an: Node = main.anfang
	an.baum = an.erster_baum()
	an._hinstellen()
	await warte(1.0)
	main.cfg.filme = false
	an.set_process(false)
	an.opa_kommt(main._my_id(), main.tree_pos(an.baum))
	var p: Vector3 = main._flat(main.local_player.position)
	var zu: Vector3 = main._flat(an.gang.von - p).normalized()
	main.local_player.yaw = atan2(-zu.x, -zu.z)
	var ort: Vector3 = an._seite(p + zu * 0.8 + Vector3(0, 1.15, 0), zu)
	if ort == Vector3.INF:
		ort = p + zu.cross(Vector3.UP) * 3.6 + Vector3(0, 1.5, 0)
	an._busch_weg(p + zu * 0.8, 3.0)
	var letzte := [0.0]
	an._opa_tick(2.0)
	takt = func(s: float) -> void:
		an._opa_tick(s - letzte[0])
		letzte[0] = s
	weg = func(s: float) -> Array: return [ort + zu * (0.6 - s * 0.1), p + zu * (0.8 + 0.5 * smoothstep(2.0, 0.0, s)) + Vector3(0, 1.2, 0)]


## Kettensäge am dicken Baum
func _saege() -> void:
	var b := _hacken(9.0, 3, int(main.sbau.STUFE))
	var tp: Vector3 = main.tree_pos(b)
	var r: float = main.tree_r(b)
	weg = func(s: float) -> Array:
		var w := lerpf(1.25, 0.8, s / 4.6)
		return [tp + Vector3(sin(w) * (r + 2.9), 1.35, r * 0.5 + cos(w) * (r + 2.9)), tp + Vector3(-0.3, 1.3, r + 0.55)]


func _riese() -> void:
	var r: Node = main.draussen.wald.riesen
	main.unlocked_zone = 25
	if not main.prog.get("wald", {}).has("b"):
		main.prog["wald"] = {"b": r.suchen()}
	r.setzen()
	r.schneise()
	var z := 4   # Dicker Detlef
	var p: Vector3 = r.ort(z)
	var v: Vector3 = r._zum_weg(p)
	main.local_player.position = p + v * 6.0 + v.cross(Vector3.UP) * 3.4 + Vector3(0, 0.3, 0)
	main.local_player.yaw = atan2(v.x, v.z)
	main.build_all_near(p)
	await warte(3.0)
	main.stur.wecken(r.baum[z], 1)
	var gemacht := [false]
	takt = func(s: float) -> void:
		if s > 1.6 and not gemacht[0]:
			gemacht[0] = true
			main.stur.stur_streich("flext", 1)
	weg = func(s: float) -> Array: return [p + v * (12.0 - s * 0.45) + v.cross(Vector3.UP) * 0.6 + Vector3(0, 1.6, 0), p + v.cross(Vector3.UP) * 0.9 + Vector3(0, 3.9, 0)]


func _band() -> void:
	var f: Vector3 = main._flat(main.FIRE_POS)
	main.unlocked_zone = 6
	main.day_time = 0.86
	main.funktionen.campfest.feiern("", true)
	main.funktionen.campmusik.tanz_n = 8
	var b := Vector3.ZERO    # Mitte der Musiker
	var pl: Dictionary = main.dorf.plaetze()
	for k in pl:
		b += main._flat(pl[k]) / pl.size()
	var v: Vector3 = (f - b).normalized()
	var q := v.cross(Vector3.UP)
	main.local_player.position = f + v * 12.0 + Vector3(0, 0.3, 0)
	main.local_player.yaw = atan2(-v.x, -v.z)
	for i in 3:
		_freund(i, b + v * (2.6 + 0.3 * (i % 2)) + q * (i * 1.7 - 2.9), b)
	main.wish_song(main.juke.SONGS[4].t, main.juke.text_notes(main.juke.SONGS[4].n, main.juke.SONGS[4].bpm))
	await warte(6.0)
	takt = func(_s: float) -> void: main.day_time = 0.86
	weg = func(s: float) -> Array: return [b + v * (7.6 - s * 0.3) + q * (2.4 - s * 0.5) + Vector3(0, 2.3, 0), b + Vector3(0, 1.25, 0)]


func _schiff() -> void:
	var i: Node = main.draussen.insel
	main.prog["inseln"] = true
	main.unlocked_zone = main.MAX_ZONE
	await i._pose_see(Vector3(0.6, i.DECK + 0.1, 2.2), 0.25, 6.0)
	main.local_player.toggle_view()
	main.local_player.model.visible = true
	takt = func(s: float) -> void:
		i.fahrt.t = 6.0 + s
		for k in main.plant_vis:  # das Unterholz lädt sonst auch auf dem Wasser
			for mi in main.plant_vis[k]:
				mi.visible = false
	weg = func(s: float) -> Array: return [i.SEE + Vector3(15.0 - s * 0.7, 4.2, -15.0 + s * 1.2), i.SEE + Vector3(0, 3.6, -1.0)]


## Nur ein Blick von weit weg, das Ende verrät er nicht. Hier in seinen echten Farben statt im Dunst
func _mega() -> void:
	main.unlocked_zone = 20
	var w: Node = main.draussen.wald
	var z := 6
	main.day_time = 0.73
	kam.fov = 23.0
	var p: Vector3 = main._at_q(-PI / 2.0, main.ZR[z] - 4.0)
	var m: Vector3 = main.mega_pos()
	main.local_player.position = p + Vector3(0, 0.3, 0)
	takt = func(_s: float) -> void:
		main.env_res.volumetric_fog_enabled = false
		main.day_time = 0.73
		if w.fern:
			w.fern.get_child(2).visible = false   # die Wolken verdecken sonst die Krone
		for i in w.fern_mat.size():
			w.fern_mat[i].set_shader_parameter("dunst", 0.03 if i < 2 else 0.3)
			w.fern_mat[i].set_shader_parameter("farbe", [Color(0.36, 0.17, 0.2), Color(0.5, 0.13, 0.66), Color(0.75, 0.72, 0.85)][i])
	weg = func(s: float) -> Array:
		var u := smoothstep(-1.0, 7.0, s)
		return [p + Vector3(6.0 - 6.0 * u, w.wipfel(z) + 3.0 + 5.0 * u, 26.0 - 34.0 * u), m + Vector3(0, w.wipfel(z) + 34.0 + p.distance_to(m) * 0.055, 0)]


## Update 177: die Waldbahn kommt angefahren, der Holzfäller fährt, drei Freunde sitzen hinten
func _bahn() -> void:
	var b: Node = main.draussen.bahn
	var trasse: GDScript = b.T
	main.unlocked_zone = 12
	b.daten().merge({"teil": trasse.stuecke.size(), "holz": 0}, true)
	b._abgleich()
	b.ladung_setzen(40)
	var s0 := 330.0
	main.local_player.position = trasse.lage(s0, b.n).origin
	for i in 3:
		_freund(i, trasse.lage(s0, b.n).origin, trasse.lage(s0 + 5.0, b.n).origin)
	b.plaetze = {0: 1, 3: 71, 4: 72, 5: 73}
	b.besetzt(b.plaetze)
	main.build_all_near(trasse.lage(s0 + 40.0, b.n).origin)
	_frei(range(6, 60, 2).map(func(i): return trasse.lage(s0 + i, b.n) * Vector3(-2.6, 0, 0)), 3.4)
	takt = func(s: float) -> void:
		main.env_res.volumetric_fog_enabled = false
		b.s = s0 + 9.0 * s
		b.v = 9.0
		b.dampf = 1.0
		b.faehrt = true
		b.hebel = 1
		b.warte = 0.0
		for i in 3:   # sie sitzen, wo der Wagen gerade ist
			var x: Transform3D = b.sitz_xf(3 + i)
			_freund(i, x.origin, x.origin - x.basis.z)
	takt.call(0.0)
	weg = func(s: float) -> Array:
		return [trasse.lage(s0 + 9.0 + s * 7.7, b.n) * Vector3(-3.2, 2.0, 0), trasse.lage(s0 - 1.0 + s * 8.6, b.n) * Vector3(0, 1.7, 0)]


## Der schlafende Riese steht auf (bis Sekunde 4.5) und winkt den Freunden
func _erwacht() -> void:
	var r: Node = main.draussen.spaet.dinge[13]
	main.unlocked_zone = 14
	main.local_player.position = r.welt(Vector3(1.6, 0.3, -21.0))
	main.local_player.yaw = main._yaw_to(r.welt(Vector3(1.6, 0, -21.0)), r.welt(Vector3(0, 0, -2)))
	main.build_all_near(r.welt(Vector3.ZERO))
	await warte(3.0)
	for i in 3:
		_freund(i, r.welt(Vector3([-0.6, 3.4, 5.0][i], 0, [-20.2, -20.0, -21.4][i])), r.welt(Vector3(0, 0, -2)))
	_frei([r.welt(Vector3(-5, 0, -27)), r.welt(Vector3(-4, 0, -21)), r.welt(Vector3(4, 0, -27)), r.welt(Vector3(4, 0, -21))], 6.5)
	r.daten()["riese"] = 1
	r.halt = true
	r.t_auf = 3.0
	r.getan = {18.6: true}   # ohne Sprechblase
	takt = func(s: float) -> void:
		main.env_res.volumetric_fog_enabled = false
		for k in main.plant_vis:   # das hohe Gras steht sonst vor der Kamera
			for mi in main.plant_vis[k]:
				mi.visible = false
		r.t_auf = 3.0 + s * 2.6 if s < 4.5 else 17.8 + (s - 4.5)
	weg = func(s: float) -> Array:
		if s < 4.5:
			return [r.welt(Vector3(-5.0 + s * 0.6, 2.4, -29.0)), r.welt(Vector3(-0.6, lerpf(4.0, 9.8, smoothstep(0.8, 3.6, s)), -4))]
		return [r.welt(Vector3(4.0 - (s - 4.5) * 0.3, 1.9, -31.0)), r.welt(Vector3(0.6, 9.6, -2))]


## Großes Konzert: voller Platz am Abend, Kamera schwebt über die Köpfe zur Bühne
func _konzert() -> void:
	var k: Node = main.funktionen.konzert
	main.unlocked_zone = 6
	main.day_time = 0.72
	var f: Vector3 = k.feuer()
	main.local_player.position = f + Vector3(-4.6, 0.2, 2.9)
	main.local_player.yaw = -PI / 2
	main.funktionen.campfest.rakete = 99.0   # Raketen platzen sonst als weiße Kugeln vor der Kamera
	kam.fov = 38.0
	k.stand("einlass", 0.0, 1, 0.1, 0)
	for l in k.leute:
		l.n.position = l.ziel
		l.warte = 0.0
	k.stand("haupt", 0.0, 1, 0.95, 0)
	k._spiele(1)
	for i in 3:
		_freund(i, f + Vector3(-5.0 + i * 0.5, 0, [-2.4, -1.1, 1.6][i]), k.bogen_xf())
	await warte(6.0)
	takt = func(_s: float) -> void:
		main.day_time = 0.74
		main.env_res.volumetric_fog_enabled = false
		k.stim = 0.95
		main.env_res.tonemap_exposure = maxf(main.env_res.tonemap_exposure, 1.6)
		if main.has_node("BuehnenAnker"):   # der Mitmachen-Lichtkreis steht genau in der Blickachse
			main.get_node("BuehnenAnker").visible = false
		for n in main.find_children("*", "CPUParticles3D", true, false):   # Konfetti und Funken dicht vor der Kamera sind nur weiße Flecken
			if n.global_position.distance_to(f) > 2.5:
				n.visible = false
	weg = func(s: float) -> Array: return [f + Vector3(-9.6 + s * 0.5, 3.6 - s * 0.08, 0.3), f + Vector3(6.0, 1.7, -0.2)]


## Versunkenes Dorf: das Wasser sinkt, und unten steht ein ganzes Dorf mit Licht in den Fenstern
func _dorf() -> void:
	var v: Node = main.draussen.verborgen
	var o: Node = null
	for x in v.dinge:
		if x.art == "dorf":
			o = x
	main.unlocked_zone = 25
	main.day_time = 0.76
	main.draussen.klima.force = "trocken"
	v.daten()["d"] = [0, 1, 2, 3, 4]
	main.local_player.position = o.welt(Vector3(0, 6, 12))
	main.zonen.sofort(o.mitte())
	v.errichten(o.z)
	o.zeigen()
	takt = func(s: float) -> void:
		main.day_time = 0.76
		main.env_res.volumetric_fog_enabled = false
		main.local_player.model.visible = false
		o.pegel = lerpf(o.VOLL, o.LEER, smoothstep(0.4, 3.6, s))
		o.zeigen()
		for l in o.lichter:
			l.visible = true
	weg = func(s: float) -> Array:
		var u := smoothstep(1.0, 6.5, s)
		return [o.welt(o.P(328, lerpf(14.6, 8.5, u), lerpf(6.4, 3.0, u))), o.welt(Vector3(0, lerpf(2.4, 1.6, u), 1.0))]


# ---------------------------------------------------------------- Standbilder für die Steam-Seite (--standbild=...)

## Vier Freunde rennen um ihr Leben, hinter ihnen kippt der Baum in die Kamera
func _vier() -> void:
	var b: int = _hacken(24.0)
	var tp: Vector3 = main.tree_pos(b)
	var h: float = main.tree_h(b)
	var lp = main.local_player
	lp.collision_layer = 0
	kam.fov = 62.0
	var ri := Vector3(0.84, 0, 0.54)   # er kippt nach rechts vorn, quer durchs Bild
	var lauf := func(i: int, s: float) -> Vector3:
		var p: Vector3 = tp + ri * (h * [0.72, 0.62, 0.42, 0.52][i] + s * 1.4) + Vector3(0.5, 0, -0.8) * [1.6, -1.4, 0.9, -0.4][i]
		p.y = main._ground_y(p, 0.0)
		return p
	takt = func(s: float) -> void:
		lp.stuck = false
		main.env_res.volumetric_fog_enabled = false
		if s > 0.3 and main.t_state[b] == 0:
			main.fell_tree(b, ri)
		for i in 3:
			_freund(i, lauf.call(i, s), tp + Vector3(h * 0.5, 0, h * 0.44 + 6.0))
		lp.position = lauf.call(3, s) + Vector3(0, 0.05, 0)
		lp.velocity = ri * 4.6
		lp.yaw = PI + 0.15
		for p in [lp, _figur(0), _figur(1), _figur(2)]:   # Arme hoch: Hilfe!
			p.arm_l.rotation = Vector3(0, 0, -2.5 + sin(s * 21.0) * 0.2)
			p.arm_r.rotation = Vector3(0, 0, 2.6 + cos(s * 19.0) * 0.2)
			p.tool_pivot.visible = false   # sonst hält jeder die Axt vors Gesicht
		_nah_frei(4.5)
	takt.call(0.0)
	weg = func(_s: float) -> Array:
		return [tp + Vector3(h * 0.38, 2.0, h * 0.44 + 5.6), tp + Vector3(h * 0.41, 3.3, 0.0)]


## Abend im Camp: die Straße nach Norden, vier Freunde kommen heim, hinten steht der Mega-Baum
func _camp() -> void:
	main.unlocked_zone = 12
	var c: Vector3 = main._flat(main.CENTER)
	var o := func(x: float, z: float) -> Vector3:
		var p := c + Vector3(z, 0, x)
		p.y = main._ground_y(p, 0.0)
		return p
	main.local_player.collision_layer = 0
	main.carry[71] = 3
	main.carry[73] = 2
	takt = func(s: float) -> void:
		main.day_time = 0.745
		main.env_res.volumetric_fog_enabled = false
		main.env_res.tonemap_exposure = maxf(main.env_res.tonemap_exposure, 1.6)
		for i in 3:
			_freund(i, o.call([-1.6, 1.3, 2.9][i], 21.6 + [0.0, -0.4, 1.4][i]), o.call([-1.2, 0.8, 1.8][i], 12.0))
		main.local_player.position = o.call(-0.2, 22.8) + Vector3(0, 0.05, 0)
		main.local_player.velocity = Vector3(-1, 0, 0) * 3.0
		main.local_player.yaw = main._yaw_to(o.call(0.0, 23.0), o.call(0.0, 12.0))
	takt.call(0.0)
	weg = func(_s: float) -> Array: return [[o.call(-1.0, 15.4) + Vector3(0, 1.5, 0), o.call(0.4, 24.0) + Vector3(0, 2.2, 0)],
		[o.call(0.6, 30.5) + Vector3(0, 2.2, 0), o.call(-0.6, 16.0) + Vector3(0, 2.2, 0)]][mini(int(_s), 1)]


## Sägewerk: voller Betrieb, vier Freunde schleppen Holz an
func _saegewerk() -> void:
	main.unlocked_zone = 8
	main.day_time = 0.40
	main.mill_level = 24
	main.local_player.collision_layer = 0
	kam.fov = 50.0
	for i in 4:
		main.carry[[71, 72, 73, 1][i]] = [4, 0, 5, 0][i]
	var o := func(x: float, z: float) -> Vector3:
		var p: Vector3 = main.st_ort("muehle", Vector3(x, 0, z))
		p.y = main._ground_y(p, 0.0)
		return p
	takt = func(s: float) -> void:
		main.day_time = 0.40
		main.env_res.volumetric_fog_enabled = false
		main.env_res.tonemap_exposure = maxf(main.env_res.tonemap_exposure, 1.35)
		main.saw_busy = 2.0
		for i in 3:
			var x: float = [2.6, 0.6, -1.2][i]
			_freund(i, o.call(x, [-7.0, -5.6, -6.8][i]), o.call(6.4, -13.0))
		main.local_player.position = o.call(4.4, -5.9) + Vector3(0, 0.05, 0)
		main.local_player.yaw = main._yaw_to(o.call(4.4, -5.9), o.call(6.8, -13.0))
		main.local_player.arm_l.rotation = Vector3(2.7, 0, 0.3)
		_figur(1).arm_r.rotation = Vector3(2.7, 0, -0.3)
	takt.call(0.0)
	weg = func(_s: float) -> Array: return [o.call(6.7, -13.0) + Vector3(0, 1.7, 0), o.call(-0.2, -2.0) + Vector3(0, 3.6, 0)]


## Vier winzige Freunde vor dem Mega-Baum, Blick steil nach oben
func _riesenbaum() -> void:
	var d: Node = main.draussen.spaet.dinge[25]
	main.unlocked_zone = 25
	main.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0}}
	main.local_player.position = d.welt(Vector3(2.0, 0.4, -50.0))
	main.zonen.sofort(d.welt(Vector3(0, 0, -50)))
	main.build_all_near(d.welt(Vector3(0, 0, -50)))
	await warte(3.0)
	d._stell(0, 0, [], "", 1)
	kam.fov = 78.0
	main.local_player.collision_layer = 0
	var wo := 4.6   # Winkel um den Stamm
	var o := func(x: float, z: float) -> Vector3:
		var p: Vector3 = d.welt(Basis(Vector3.UP, wo) * Vector3(x, 0, z))
		p.y = main._ground_y(p, 0.0)
		return p
	_frei([o.call(0.0, -64.0), o.call(3.0, -56.0), o.call(1.0, -48.0)], 11.0)
	takt = func(_s: float) -> void:
		main.day_time = 0.42
		_ohne_kraut()
		for i in 3:
			_freund(i, o.call([0.2, 4.1, 5.6][i], [-55.6, -55.2, -56.4][i]), o.call(0, 0))
		main.local_player.position = o.call(2.0, -56.2) + Vector3(0, 0.05, 0)
		main.local_player.yaw = main._yaw_to(o.call(2.0, -56.2), o.call(0, 0))
		_figur(1).arm_r.rotation = Vector3(2.7, 0, -0.3)
		main.local_player.arm_r.rotation = Vector3(2.6, 0, 0)
	takt.call(0.0)
	weg = func(_s: float) -> Array: return [o.call(2.2, -61.4) + Vector3(0, 0.8, 0), d.welt(Vector3(0, 30.0, 0))]


func _lava() -> void: await _spaete(16)


func _kristall() -> void: await _spaete(18)


## Späte Zone: vier Freunde mit Holz auf dem Heimweg
func _spaete(z: int) -> void:
	main.unlocked_zone = 25
	main.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0}}
	var b: Array = main.zonen.bild_pose(z, "weg")
	var v: Vector3 = main._flat(b[1] - b[0]).normalized()
	var q := v.cross(Vector3.UP)
	var o := func(x: float, w: float) -> Vector3:
		var p: Vector3 = main._flat(b[0]) + v * w + q * x
		p.y = main._ground_y(p, 0.0)
		return p
	main.local_player.collision_layer = 0
	main.local_player.position = b[0]
	main.sync_team([0.0, 15, 20, 0, 25, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
	main.zonen.sofort(b[0])
	_frei(range(0, 8).map(func(i): return o.call(0.0, i)), 2.6)
	for i in 4:
		main.carry[[71, 72, 73, 1][i]] = [3, 0, 4, 0][i]
	takt = func(s: float) -> void:
		main.day_time = 0.45
		main.zonen.zone_jetzt = z
		main.zonen.w = 0.0
		main.zonen.licht_ziel(10.0)
		main.welt2.deep = smoothstep(16.0, 23.0, float(z))
		for i in 3:
			_freund(i, o.call([-1.7, 1.6, 3.1][i], [5.6, 5.4, 7.2][i]), o.call([-1.7, 1.6, 3.1][i], 0.0))
		main.local_player.position = o.call(-0.1, 6.6) + Vector3(0, 0.05, 0)
		main.local_player.velocity = -v * 3.0
		main.local_player.yaw = atan2(v.x, v.z)
	takt.call(0.0)
	weg = func(_s: float) -> Array: return [o.call(-0.8, -0.4) + Vector3(0, 1.5, 0), o.call(0.5, 8.0) + Vector3(0, 2.5, 0)]


## Vier Schlitten und drei Pinguine auf der Rodelbahn
func _rodel() -> void:
	var i: Node = main.draussen.insel
	var r: Node = main.funktionen.rodeln
	main.prog["inseln"] = true
	main.unlocked_zone = main.MAX_ZONE
	await i.ort._pose(r.BERG + Vector3(0, 0.5, 30), r.BERG, 0.0, 0.42)
	main.local_player.toggle_view()
	main.local_player.model.visible = true
	await warte(2.0)
	for k in 3:
		_freund(k, i.ort.M + r.lage(6.0).origin, i.ort.M + r.lage(9.0).origin)
	r.stand("fahrt", [1, 71, 72, 73], [])
	var s0: float = r.lang() * 0.3
	takt = func(s: float) -> void:
		main.day_time = 0.36
		main.env_res.tonemap_exposure = 0.84   # Schnee blendet sonst
		var a := s0 + s * 6.0
		r.uhr = (a + 2.4 - 3.0) / 9.2
		r.s_ = a
		r.v = 6.0
		r.quer = 0.0
		for k in 3:
			var x: Transform3D = r.lage(a + [-1.6, 1.2, -3.8][k], [1.6, -1.9, 0.75][k])
			_freund(k, i.ort.M + x.origin + r.SITZ, i.ort.M + (x * Vector3(0, 0, -3)))
	takt.call(0.0)
	weg = func(s: float) -> Array:
		var a := s0 + s * 6.0
		return [i.ort.M + r.lage(a + 8.4) * Vector3(-0.9, 1.1, 0), i.ort.M + r.lage(a - 1.0).origin + Vector3(0, 1.5, 0)]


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
	main.prog["kap"] = {"n": 1, "wahl": {"0": 0}}
	var x: Transform3D = main.draussen.wald.tor.ort(6, 1)
	var p: Vector3 = x * Vector3(0, 0.3, -9)
	main.local_player.position = p
	main.build_all_near(x.origin)
	return x


func _pruefe() -> void:
	main.unlocked_zone = 8
	main.day_time = 0.42
	await warte(8.0)
	takt = func(_s: float) -> void: main.day_time = 0.42
	var o := [[Vector3(92,4,294), Vector3(97,1,302)], [Vector3(103,6,294), Vector3(97,1,302)], [Vector3(12,29,166), Vector3(25,27.5,175)], [Vector3(3.5,2.6,270), Vector3(8.2,2.5,270)], [Vector3(7.6,2.6,267.8), Vector3(8.2,2.4,270)], [Vector3(23,4,172.5), Vector3(24.8,1,178.4)], [Vector3(29,4,174), Vector3(24.8,1,178.4)], [Vector3(3.5,4.0,266.5), Vector3(3.5,0.1,264.8)], [Vector3(-8.5,2.4,273.0), Vector3(-8.5,1.0,274.6)], [Vector3(24.3,1.9,254.0), Vector3(24.3,1.6,256.5)]]
	weg = func(s: float) -> Array: return o[mini(int(s), o.size() - 1)]
