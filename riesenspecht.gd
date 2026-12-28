extends "res://einfallort.gd"
## Update 214 "Riesiger Specht": alle zwanzig Minuten ungefähr (nur am Tag) fliegt ein Specht so groß wie ein Haus über den Wald zum
## Mega-Baum und klopft daran. Das hört und spürt man auf der ganzen Insel, und neben jedem, der im Wald ist, fallen Früchte von den Bäumen.
## Der Host sagt an und lässt die Früchte liegen, alle zeigen dasselbe. Modelle: art/waldorte214.py (Sp...)

const PLATZ := AABB()
const GLB_ORT := "res://models/waldorte214.glb"
const PAUSE := [960.0, 1500.0]
const ERSTE := 480.0
const GROSS := 6.5
const FLUG := 9.0             # Sekunden vom Auftauchen bis hinter die Kronen
const KLOPF_AB := 12.0        # dann sitzt er am Stamm
const SCHLAEGE := [0.0, 0.42, 0.84, 1.26, 3.0, 3.42, 3.84, 4.26, 6.0, 6.3, 6.6, 6.9, 7.2, 7.5]
const ENDE := 22.0
const HOCH_AM := 30.0
const FRUECHTE := ["kokos", "banane", "melone", "banane", "kokos"]
const SAGT := ["Tock, tock, tock! Jemand zu Hause?", "Ein sehr großer Baum. Aber ein bisschen hohl.", "Hmm. Schmeckt nach Rinde."]

var warte := ERSTE            # Host
var t := -1.0                 # läuft seit
var n: Node3D                 # der Vogel
var kopf: Node3D
var fl: Array = []
var schwanz: Node3D
var bahn: Array = []          # [von, über, hin]
var schlag := 0
var stoff: ShaderMaterial
var spruch := 0
var gefallen := {}            # Host: diese Spieler haben ihre Früchte


func offen() -> bool:
	return int(main.unlocked_zone) >= 2 and main.specials.values().any(func(s): return s.type == "mega")  # liegt der Mega-Baum schon, hat er nichts zum Klopfen


func bauen() -> void:
	pass


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	if multiplayer.is_server():
		_host(delta)
	if t < 0.0:
		return
	t += delta
	if not headless:
		_bild(delta)
	if t > ENDE:
		t = -1.0
		if n:
			n.queue_free()
			n = null


func _host(delta: float) -> void:
	if t >= 0.0:
		if t > KLOPF_AB + SCHLAEGE[4] and gefallen.is_empty():
			_fruechte()
		return
	if not offen() or main.is_night() or main.day_time > 0.72 or main.world_event != "" or fk.im_lied():
		return
	warte -= delta
	if warte <= 0.0:
		los()


func los() -> void:
	warte = randf_range(PAUSE[0], PAUSE[1])
	gefallen = {}
	los_fx.rpc(randi() % SAGT.size())
	main._send_team(0, "Der Riesenspecht fliegt zum Mega-Baum! Gleich klopft er, und dann fallen überall Früchte herunter.")


## Host: neben jedem, der im Wald ist, fallen fünf Früchte von den nächsten Bäumen
func _fruechte() -> void:
	gefallen = {0: true}
	for p in im_wald():
		var pp: Vector3 = main._flat(p.global_position)
		var baeume: Array = Array(main._trees_near(pp, 16.0)).filter(func(i): return main.tree_pos(i).distance_to(pp) > main.tree_r(i) + 1.5)
		baeume.shuffle()
		gefallen[p.peer_id] = true
		var orte := PackedVector3Array()
		var hoch := PackedFloat32Array()
		for k in mini(FRUECHTE.size(), baeume.size()):
			var i: int = baeume[k]
			var zu: Vector3 = (pp - main.tree_pos(i)).normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))
			orte.append(main.tree_pos(i) + zu * (main.tree_r(i) + randf_range(0.9, 1.6)))
			hoch.append(minf(main.tree_h(i) * 0.75, 14.0))
		if orte.is_empty():
			continue
		fall_fx.rpc(orte, hoch)
		for k in orte.size():
			get_tree().create_timer(0.3 * k + 0.95).timeout.connect(func():
				if main.in_game:
					main._server_spawn_drop(orte[k], FRUECHTE[k], 1.0, main.zone_at(orte[k])))


@rpc("authority", "call_local", "reliable")
func fall_fx(orte: PackedVector3Array, hoch: PackedFloat32Array) -> void:
	if headless or orte.is_empty() or main.local_player.global_position.distance_to(orte[0]) > 60.0:
		return
	for k in mini(orte.size(), FRUECHTE.size()):
		var mi := MeshInstance3D.new()
		main.item_modell(mi, FRUECHTE[k], 0.9)
		main.add_child(mi)
		var o := orte[k]
		mi.global_position = o + Vector3(0, hoch[k], 0)
		mi.visible = false
		var tw := mi.create_tween()
		tw.tween_interval(0.3 * k)
		tw.tween_callback(func():
			mi.visible = true
			main.play_sfx("raschel", mi.global_position, -4.0))
		tw.tween_property(mi, "global_position", o + Vector3(0, 0.1, 0), 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(mi, "rotation", Vector3(5, 3, 2), 0.65)
		tw.tween_callback(func():
			main.play_sfx("plumps", o, -2.0, randf_range(0.9, 1.3))
			main.chips(o + Vector3(0, 0.2, 0), Color(0.45, 0.65, 0.3), 6))
		tw.tween_property(mi, "global_position", o + Vector3(0, 0.5, 0), 0.14).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "global_position", o + Vector3(0, 0.1, 0), 0.14).set_ease(Tween.EASE_IN)
		tw.tween_callback(mi.queue_free)  # ab hier liegt die echte Frucht vom Host da


@rpc("authority", "call_local", "reliable")
func los_fx(z: int) -> void:
	t = 0.0
	schlag = 0
	spruch = z
	if headless:
		return
	_bauen()
	# Er fliegt über die Gruppe: alle, die beisammen stehen, sehen ihn an derselben Stelle
	var um: Node3D = main.local_player
	for p in main.players_node.get_children():
		if p.global_position.distance_to(main.local_player.global_position) < 60.0 and p.peer_id < um.peer_id:
			um = p
	var c: Vector3 = main._flat(um.global_position)
	var zu: Vector3 = (main._flat(main.mega_pos()) - c)
	zu = zu.normalized() if zu.length() > 60.0 else Vector3(0, 0, -1)
	bahn = [c - zu * 150.0 + Vector3(0, 46, 0), c + zu.cross(Vector3.UP) * 5.0 + Vector3(0, 25, 0), c + zu * 210.0 + Vector3(0, 60, 0)]


func _teil(mesh: String, eltern: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB_ORT, mesh)
	mi.material_override = _stoff_klar()
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(mi)
	return mi


## Wie alle Figuren im Wald, nur ohne Nebel: so hoch oben verschwände er sonst im Dunst
func _stoff_klar() -> ShaderMaterial:
	if stoff == null:
		stoff = main.zonen.blick_stoff.duplicate()
		var s := Shader.new()
		s.code = stoff.shader.code.replace("specular_disabled;", "specular_disabled, fog_disabled;") \
				.replace("clamp(dot(NORMAL, VIEW), 0.0, 1.0)", "abs(dot(NORMAL, VIEW))")  # ein Flügel ist gespiegelt, seine Normalen schauen nach innen
		stoff.shader = s
		main.zonen.blick_stoffe.append(stoff)
	return stoff


func _bauen() -> void:
	if n:
		n.queue_free()
	n = Node3D.new()
	main.add_child(n)
	n.scale = Vector3.ONE * GROSS
	_teil("SpLeib", n)
	kopf = Node3D.new()
	kopf.position = Vector3(0, 0.16, -0.56)
	n.add_child(kopf)
	_teil("SpKopf", kopf)
	schwanz = Node3D.new()
	schwanz.position = Vector3(0, 0, 0.62)
	n.add_child(schwanz)
	_teil("SpSchwanz", schwanz)
	fl = []
	for s in [1.0, -1.0]:
		var g := Node3D.new()
		g.position = Vector3(0.24 * s, 0.14, 0)
		g.scale = Vector3(s, 1, 1)
		n.add_child(g)
		_teil("SpFluegel", g)
		fl.append(g)
	n.visible = false


## 0 = klein und breit im Gleitflug bis 1 = weit ausgeschlagen
func _fluegel(w: float, an: float) -> void:
	for g in fl:
		g.rotation.z = w * signf(g.scale.x)
		g.rotation.y = -an * 1.25 * signf(g.scale.x)  # angelegt: Spitzen nach hinten


func _bild(_delta: float) -> void:
	if n == null:
		return
	if t < FLUG:
		var u := t / FLUG
		var p := _kurve(u)
		var v := (_kurve(u + 0.01) - p).normalized()
		n.visible = true
		n.global_position = p
		n.basis = Basis.looking_at(v, Vector3.UP).scaled(Vector3.ONE * GROSS)
		_fluegel(0.15 + 0.62 * sin(t * 5.2), 0.0)
		kopf.rotation = Vector3(0.05 * sin(t * 5.2 + 1.0), 0.35 * sin(t * 1.1), 0)
		schwanz.rotation.x = 0.1 * sin(t * 5.2)
		var s := int(t * 5.2 / TAU + 0.4)
		if s != schlag:
			schlag = s
			main.play_sfx("wusch", p, 9.0, 0.5)
			if s == 3:
				main.play_sfx("schnatter", p, 8.0, 0.55)
		return
	if t < KLOPF_AB - 0.6:
		n.visible = false
		schlag = 0
		return
	# Am Mega-Baum, auf der Seite zum Camp: Bauch zum Stamm, Kopf klopft
	var am: Vector3 = main.mega_pos() + Vector3(0, HOCH_AM, preload("res://mega_masse.gd").aussen(HOCH_AM) + 0.4 * GROSS)
	var k := t - KLOPF_AB
	var ab_ := smoothstep(9.2, 12.0, k)
	n.visible = k < 9.9
	n.global_position = am + Vector3(0, 40.0 * ab_, 60.0 * ab_)
	n.basis = Basis(Vector3.RIGHT, lerpf(1.2, 0.3, ab_)).scaled(Vector3.ONE * GROSS)
	_fluegel(0.0 if ab_ <= 0.0 else 0.7 * sin(t * 6.0), 1.0 - minf(1.0, ab_ * 5.0))
	schwanz.rotation.x = -0.45
	var hieb := 0.0
	for s in SCHLAEGE:
		hieb = maxf(hieb, 1.0 - absf(k - s) / 0.16)
	kopf.rotation = Vector3(-1.2 + 0.55 * (1.0 - hieb), 0, 0)
	while schlag < SCHLAEGE.size() and k > SCHLAEGE[schlag]:
		_tock(schlag)
		schlag += 1


## Ein Schnabelhieb, den man überall hört. Weit weg klingt er dumpfer
func _tock(i: int) -> void:
	var lp = main.local_player
	var o: Vector3 = main._flat(lp.global_position)
	var weit: float = clampf(o.distance_to(main.mega_pos()) / 1200.0, 0.0, 1.0)
	main.play_sfx("specht", null, 0.0 - 6.0 * weit, 0.42)
	main.play_sfx("holzblock", null, 3.0 - 7.0 * weit, 0.45)
	if main.cfg.shake:
		lp.shake(0.12 - 0.06 * weit)
	var b: PackedInt32Array = main._trees_near(o, 12.0)
	for k in mini(b.size(), 2 if main.mobile else 4):  # die Bäume ringsum zittern mit
		main.hg.federn(b[(i * 3 + k) % b.size()])
	if i == 4:
		var ort: Vector3 = n.global_position
		if ort.distance_to(lp.global_position) < 90.0:
			sagt({"n": n}, 1.4, SAGT[spruch % SAGT.size()], 3.0)


func _kurve(u: float) -> Vector3:
	return bahn[0].lerp(bahn[1], u * 2.0).lerp(bahn[1].lerp(bahn[2], u * 2.0 - 1.0), smoothstep(0.3, 0.7, u))


func selbsttest() -> Array:
	var f := []
	var sc: String = _stoff_klar().shader.code
	if not "fog_disabled" in sc or not "abs(dot(NORMAL" in sc:
		f.append("riesenspecht verschwindet im Nebel")
	for m in ["SpLeib", "SpKopf", "SpFluegel", "SpSchwanz"]:
		if main.glb_mesh(GLB_ORT, m) == null:
			f.append("riesenspecht ohne %s" % m)
	for x in FRUECHTE:
		if not main.ITEMS.has(x) or main.glb_mesh("res://models/items.glb", x) == null:
			f.append("riesenspecht: %s fehlt" % x)
	var alt := [main.day_time, main.world_event, main.unlocked_zone, main.local_player.global_position, warte]
	main.day_time = 0.4
	main.world_event = ""
	main.unlocked_zone = maxi(main.unlocked_zone, 4)
	var o: Vector3 = main._at_q(main.trail_angle(1, 120.0), 120.0)
	main.local_player.global_position = o + Vector3(0, 0.3, 0)
	warte = 0.05
	_host(0.1)
	if t < 0.0 or warte < PAUSE[0]:
		f.append("riesenspecht kommt nicht")
	t = KLOPF_AB + 5.0
	_host(0.1)
	if not gefallen.has(1):
		f.append("riesenspecht: keine Früchte im Wald")
	var war := gefallen.size()
	_host(0.1)
	if gefallen.size() != war:
		f.append("riesenspecht: Früchte doppelt")
	bahn = [Vector3(-150, 46, 0), Vector3(0, 25, 5), Vector3(210, 60, 0)]
	var tief := 999.0
	for i in 40:
		tief = minf(tief, _kurve(i / 40.0).y)
	if tief < 24.0:
		f.append("riesenspecht fliegt zu tief (%.0f m)" % tief)
	t = -1.0
	main.day_time = 0.95
	warte = 0.05
	_host(0.1)
	if t >= 0.0:
		f.append("riesenspecht fliegt nachts")
	main.day_time = alt[0]
	main.world_event = alt[1]
	main.unlocked_zone = alt[2]
	main.local_player.global_position = alt[3]
	warte = alt[4]
	gefallen = {}
	return f


func posen() -> void:
	fk.kapitel.set_process(false)   # sonst feiert jedes Bild erst ein Kapitel
	var hin := func(z: float):
		main.unlocked_zone = maxi(main.unlocked_zone, 4)
		main.day_time = 0.42
		main.world_event = ""
		main.draussen.klima.force = "trocken"
		var o: Vector3 = main._at_q(main.trail_angle(1, z), z)
		var zu: Vector3 = (main._flat(main.mega_pos()) - o).normalized()
		main._pose(o, o + zu * 5.0, 0.55)
		main.zonen.sofort(o)
		await get_tree().create_timer(2.0).timeout
	var hinsehen := func():  # nach der Pose wartet main noch 1,2 s bis zum Bild
		for i in 4:
			await get_tree().create_timer(0.2).timeout
			var lp = main.local_player
			var zu: Vector3 = n.global_position - lp.cam.global_position
			lp.yaw = atan2(-zu.x, -zu.z)
			lp.pitch = atan2(zu.y, main._flat(zu).length()) - 0.1
	main.shot_posen.append(["specht_fruechte", func():
		await hin.call(120.0)
		main.local_player.pitch = 0.05
		gefallen = {}
		_fruechte()])
	main.shot_posen.append(["specht_flug", func():
		await hin.call(120.0)
		los_fx(0)
		t = FLUG * 0.5
		hinsehen.call()])
	main.shot_posen.append(["specht_baum", func():
		main.unlocked_zone = main.MAX_ZONE
		var m: Vector3 = main._flat(main.mega_pos())
		for k in 6:  # freie Sicht fürs Bild
			for i in main._trees_near(m + Vector3(2, 0, 9) * k, 13.0):
				main.fell_tree(i, Vector3(1, 0, 0))
		main._pose(m + Vector3(9, 0, 44), m, 0.5)
		main.zonen.sofort(m)
		await get_tree().create_timer(2.0).timeout
		los_fx(0)
		t = KLOPF_AB + 2.2
		schlag = 4
		hinsehen.call()])
