extends "res://wald216.gd"
## Update 216: der Regisseur im Wald. Alle acht bis vierzehn Minuten passiert bei jemandem, der im Wald ist, etwas Besonderes. Er nimmt aus einem
## großen Vorrat: die 19 kleinen Szenen aus waldzufall.gd, den Riesenspecht und neue eigene Auftritte (NEU). Nie zweimal hintereinander dasselbe,
## nie, während schon etwas läuft (Ereignis, großer Moment, Lied, Anfang), und nie steht man deswegen still.
## Bei Sturm fliegen Früchte und Hüte durch den Wald: Früchte liegen danach da, Hüte rollen weiter, bis man hineinläuft. Dann sitzen sie auf dem Kopf.

const PAUSE := [480.0, 840.0]
const NEU := ["hutsturm", "schatten", "laubmonster", "pilzchor", "tratsch", "gluehschrift", "entenparade", "huepfkiste"]
const DAUER := {"schatten": 13.0, "laubmonster": 15.0, "pilzchor": 17.0, "tratsch": 19.0, "gluehschrift": 16.0, "entenparade": 21.0, "huepfkiste": 14.0}
const MERKT := 5
const HUETE := ["Hut_spaeher", "Hut_saeger", "Hut_pflanzer", "Hut_koehler", "Hut_faeller"]
const FRUECHTE := ["kokos", "banane", "melone"]
const HUT_S := 70.0             # so lange rollt ein Hut herum
const TRAGE_S := 90.0
const TRATSCH := [["Psst! Da kommt %s.", "Der mit der Axt? Tu so, als wärst du ein Strauch!", "Zu spät. Er hat uns gesehen.", "Dann lächeln. Und bloß nicht rascheln!"],
	["Hast du gehört, was %s gestern gemacht hat?", "Nein! Erzähl!", "Ich auch nicht. Darum frage ich ja.", "Ach so. Schade."],
	["Ich finde, %s hat heute schöne Schuhe.", "Und so viele! Zwei Stück!", "Ich hatte noch nie welche.", "Du hast ja auch keine Füße, Gerlinde."]]
const LIED := [1.0, 1.25, 1.5, 1.25, 1.33, 1.68, 1.5, 1.33, 1.25, 1.5, 1.0]

var uhr_h := 240.0               # Host
var zuletzt: Array = []
var letzt_specht := -999.0
var sturm_t := 8.0
var st := {}                    # {art, n, t, f, gesagt, name}
var huete := {}                 # Nummer -> {n, p, bis}: alle Rechner
var hut_nr := 0
var weiter_t := 0.0
var traegt := {}                # Spieler -> Knoten


func offen() -> bool:
	return int(main.unlocked_zone) >= 1


# ---------------------------------------------------------------- Host

func stoert() -> bool:
	return main.world_event != "" or main.grossmomente and main.grossmomente.belegt() or main.anfangs_ruhe() or not main.tutor.fertig() or fk.im_lied() or fk.riesenspecht.t >= 0.0 or fk.wanderer.da() or not st.is_empty() or not fk.hutwind.st.is_empty() or fk.ringnacht.has_method("laeuft") and fk.ringnacht.laeuft()


func vorrat() -> Array:
	var v := NEU.filter(func(a): return a != "gluehschrift" or main.is_night())
	if fk.waldzufall.offen():
		v += ["szene", "szene", "szene", "szene"]
	v += ["wanderer", "wanderer", "meinhut"]
	if fk.riesenspecht.offen() and not main.is_night() and main.day_time < 0.7 and uhr - letzt_specht > 900.0:
		v.append("specht")
	return v


func naechstes() -> String:
	var l := vorrat().filter(func(a): return a in ["szene", "wanderer"] or main.ereignisse.reif("wald:" + a)).filter(func(a): return a != zuletzt.back() if a in ["szene", "wanderer"] and not zuletzt.is_empty() else not a in zuletzt)
	var a: String = l.pick_random()
	zuletzt = (zuletzt + [a]).slice(-MERKT)
	return a


func _host(delta: float) -> void:
	uhr_h -= delta
	# die beiden alten Uhren ruhen, solange der Regisseur sie nicht ruft
	if fk.waldzufall.uhr > 30.0 or zuletzt.is_empty() or zuletzt.back() != "szene":
		fk.waldzufall.uhr = maxf(fk.waldzufall.uhr, 200.0)
	fk.riesenspecht.warte = maxf(fk.riesenspecht.warte, 200.0)
	_sturm(delta)
	_huete_host(delta)
	if uhr_h > 0.0:
		return
	uhr_h = 12.0
	if stoert() or main.ereignisse.ruht():
		return
	var l := im_wald()
	if l.is_empty():
		return
	var a := "wanderer" if main.ereignisse.vorrang() == "wanderer" or not fk.wanderer.heute_da() and randf() < 0.5 else naechstes()  # der seltene Besucher kommt früh am Tag
	if not a in ["szene", "wanderer"] and not main.ereignisse.darf("wald:" + a):   # die zwei fragen selbst: es gibt viele davon
		zuletzt.pop_back()
	elif starte(a, l.pick_random()):
		uhr_h = randf_range(PAUSE[0], PAUSE[1]) if a != "szene" or main.ereignisse.frei else 12.0   # die Szene fragt selbst nach, bis dahin dürfen auch die anderen
	else:
		zuletzt.pop_back()
		main.ereignisse.doch_nicht("wald:" + a)


func starte(a: String, p: Node) -> bool:
	match a:
		"szene":
			fk.waldzufall.uhr = 0.0
			return true
		"specht":
			letzt_specht = uhr
			fk.riesenspecht.los()
			return true
		"wanderer":
			return fk.wanderer.komm(p)
		"meinhut":
			return fk.hutwind.los(p)
		"hutsturm":
			main._send_team(0, "Hui, ein Windstoß! Er hat Hüte dabei. Fangt sie!")
			return boe(p, 4, 4)
		"tratsch":
			var b := _zwei_baeume(p.global_position)
			if b.is_empty():
				return false
			auftritt.rpc(a, main.tree_pos(b[0]), main.tree_pos(b[1]), p.player_name, PackedFloat32Array([main.tree_r(b[0]), main.tree_r(b[1]), randi() % TRATSCH.size()]))
			return true
	var vor := Vector3(-sin(p.yaw), 0, -cos(p.yaw))
	var o := buehne(p.global_position, 10.0, 17.0, 2.2, vor)
	if o == Vector3.INF:
		return false
	auftritt.rpc(a, o, main._flat(p.global_position), p.player_name, PackedFloat32Array([randi() % 3]))
	return true


func _zwei_baeume(pp: Vector3) -> Array:
	var l: Array = main._trees_near(pp, 14.0).filter(func(i): return main.tree_pos(i).distance_to(main._flat(pp)) > 5.0 and main.tree_r(i) > 0.32 and main.tree_h(i) > 5.0)
	l.shuffle()
	for a in l:
		for b in l:
			var ab_: float = main.tree_pos(a).distance_to(main.tree_pos(b))
			if a != b and ab_ > 2.2 and ab_ < 7.0:
				return [a, b]
	return []


# ---------------------------------------------------------------- Sturm: Früchte und Hüte

func _sturm(delta: float) -> void:
	if main.unwetter == null or float(main.unwetter.ziel()[1]) < 0.5 or main.anfangs_ruhe():
		sturm_t = minf(sturm_t, 14.0)
		return
	sturm_t -= delta
	if sturm_t > 0.0:
		return
	sturm_t = randf_range(24.0, 40.0)
	var l := im_wald()
	if not l.is_empty():
		var wen: Node = l.pick_random()
		boe(wen, 2, 1 if huete.size() < 5 else 0)
		if not main.ereignisse.frei and not stoert() and main.ereignisse.darf("wald:meinhut") and not fk.hutwind.los(wen):  # Update 223: im Sturm ist dein Hut zuerst dran
			main.ereignisse.doch_nicht("wald:meinhut")


## Host: ein Windstoß an Spieler p vorbei
func boe(p: Node, frucht: int, hut: int) -> bool:
	var ri: Vector2 = main.unwetter.richtung if main.unwetter else Vector2(1, 0)
	var wind := Vector3(ri.x, 0, ri.y).normalized()
	var orte := PackedVector3Array()
	var was := PackedInt32Array()
	for k in frucht + hut:
		var o := buehne(p.global_position, 3.5, 10.0, 0.6)
		if o == Vector3.INF:
			continue
		orte.append(o)
		if k < frucht:
			was.append(randi() % FRUECHTE.size())
		else:
			hut_nr += 1
			was.append(100 + hut_nr)
	if orte.is_empty():
		return false
	boe_fx.rpc(orte, was, wind)
	for k in orte.size():
		if was[k] < 100:
			in_sek(1.5 + 0.25 * k, func(): main._server_spawn_drop(orte[k], FRUECHTE[was[k]], 1.0, main.zone_at(orte[k])))
	return true


@rpc("authority", "call_local", "reliable")
func boe_fx(orte: PackedVector3Array, was: PackedInt32Array, wind: Vector3) -> void:
	for k in mini(orte.size(), was.size()):
		var i := was[k]
		if i >= 100:
			huete[i] = {"n": null, "p": orte[k], "bis": uhr + HUT_S, "ab": uhr + 1.6 + 0.25 * k}
	if headless or orte.is_empty() or ich_ab(orte[0]) > 60.0:
		return
	main.play_sfx("z_wind", null, -4.0, 1.1)
	main.play_sfx("raschel", orte[0], 0.0)
	for j in 3 if main.mobile else 6:
		main.chips(orte[0] - wind * 6.0 + Vector3(randf_range(-5, 5), 4.0, randf_range(-5, 5)), Color(0.45, 0.7, 0.3), 9)
	for i in main._trees_near(orte[0], 10.0).slice(0, 8):
		main.hg.federn(i)
	for k in orte.size():
		var n := Node3D.new()
		main.add_child(n)
		var i := was[k]
		if i < 100:
			var mi := MeshInstance3D.new()
			main.item_modell(mi, FRUECHTE[i], 0.9)
			n.add_child(mi)
		else:
			_hut_netz(n, i, 1.0)
			huete[i].n = n
		var von := orte[k] - wind * 17.0 + Vector3(0, 7.0 + randf() * 4.0, 0)
		n.global_position = von
		var tw := n.create_tween()
		tw.tween_interval(0.25 * k)
		tw.tween_method(func(t: float):
			n.global_position = von.lerp(orte[k] + Vector3(0, 0.12, 0), t) + Vector3(0, sin(t * PI * 3.0) * 0.8 * (1.0 - t), 0)
			n.rotation = Vector3(t * 14.0, t * 5.0, 0) * (1.0 - t), 0.0, 1.0, 1.5)
		tw.tween_callback(func(): main.play_sfx("plumps" if i < 100 else "stoff", orte[k], -4.0, 1.4))
		if i < 100:
			tw.tween_callback(n.queue_free)


func _hut_netz(n: Node3D, i: int, gr: float) -> void:
	fk.teil(n, "berufe", HUETE[i % HUETE.size()], Vector3.ZERO, 0.0, gr)


func _huete_host(delta: float) -> void:
	for i in huete.keys():
		if uhr > float(huete[i].bis):
			hut_weg.rpc(i, 0)
			continue
		if uhr < float(huete[i].ab):
			continue
		for p in main.players_node.get_children():
			if main._flat(p.global_position).distance_to(huete[i].p) < 1.35 and p.global_position.y < 2.5:
				hut_weg.rpc(i, p.peer_id)
				lohn(p.peer_id, "hutfang", 3, 1.5, "banane", 1, "Hut gefangen! In der Krempe steckte noch etwas.")
				break
	weiter_t -= delta
	if weiter_t <= 0.0:
		weiter_t = randf_range(4.0, 7.0)
		if not huete.is_empty():
			var i: int = huete.keys().pick_random()
			if uhr > float(huete[i].ab):
				var o := buehne(huete[i].p, 2.5, 5.0, 0.6)
				if o != Vector3.INF:
					hut_rollt.rpc(i, o)


@rpc("authority", "call_local", "reliable")
func hut_rollt(i: int, o: Vector3) -> void:
	if not huete.has(i):
		return
	var von: Vector3 = huete[i].p
	huete[i].p = o
	var n = huete[i].n
	if headless or not is_instance_valid(n):
		return
	var tw: Tween = n.create_tween()
	tw.tween_method(func(t: float):
		n.global_position = von.lerp(o, t) + Vector3(0, 0.12 + absf(sin(t * PI * 3.0)) * 0.55, 0)
		n.rotation = Vector3(0, t * 9.0, sin(t * PI * 6.0) * 0.6), 0.0, 1.0, 1.1)
	if ich_ab(o) < 20.0:
		main.play_sfx("huiii", o, -9.0, 1.5)


@rpc("authority", "call_local", "reliable")
func hut_weg(i: int, s: int) -> void:
	if not huete.has(i):
		return
	var n = huete[i].n
	var o: Vector3 = huete[i].p
	huete.erase(i)
	if headless:
		return
	if is_instance_valid(n):
		if s == 0:
			fort(n)
		else:
			n.queue_free()
	var p = main._player(s) if s != 0 else null
	if p == null:
		return
	if ich_ab(o) < 30.0:
		main.play_sfx("pop", o, 2.0, 1.2)
		main.play_sfx("kicher", o, -4.0)
		main.float_text(o + Vector3(0, 2.3, 0), "Hut gefangen!", Color(1, 0.9, 0.5), 54)
	if traegt.has(s) and is_instance_valid(traegt[s]):  # noch einer obendrauf
		var st_: Node3D = traegt[s]
		if st_.get_child_count() < 4:
			fk.teil(st_, "berufe", HUETE[i % HUETE.size()], Vector3(0, 0.24 * st_.get_child_count(), 0), 0.3 * i, 1.0)
		return
	var h := Node3D.new()
	p.head.add_child(h)
	h.position = Vector3(0, 0.44, 0)
	_hut_netz(h, i, 1.0)
	traegt[s] = h
	in_sek(TRAGE_S, func():
		if is_instance_valid(h):
			fort(h)
			if traegt.get(s) == h:
				traegt.erase(s))


# ---------------------------------------------------------------- Auftritte, auf jedem Rechner allein

@rpc("authority", "call_local", "reliable")
func auftritt(a: String, o: Vector3, zu: Vector3, name_: String, z: PackedFloat32Array) -> void:
	if not DAUER.has(a):
		return
	_schluss()
	if headless or main.local_player == null or ich_ab(o) > 70.0:
		if multiplayer.is_server():
			st = {"art": "", "n": null, "t": 0.0, "bis": DAUER[a]}
		return
	var n := Node3D.new()
	n.name = "WaldAuftritt"
	main.add_child(n)
	n.position = main._flat(o)
	var d := zu - o
	n.rotation.y = atan2(-d.x, -d.z)
	st = {"art": a, "n": n, "t": 0.0, "f": {}, "gesagt": {}, "name": name_, "z": z, "bis": DAUER[a]}
	var f: Dictionary = st.f
	match a:
		"schatten":
			f.s = MeshInstance3D.new()
			f.s.mesh = PlaneMesh.new()
			f.s.mesh.size = Vector2(13, 13)
			f.s.material_override = _schatten_stoff()
			f.s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(f.s)
			f.h = TIER.neu(main, "kueken", n)
			f.h.scale = Vector3.ONE * 0.5
			f.h.position = Vector3(0, 12, 0)
			f.h.rotation.y = PI
			main.play_sfx("schwung", o, 4.0, 0.5)
		"laubmonster":
			f.m = Node3D.new()
			n.add_child(f.m)
			f.h = ding("VLaub", f.m, Vector3.ZERO, 1.9, GW)
			for x in [-0.28, 0.28]:
				ding("StrAuge", f.m, Vector3(x, 0.95, -0.62), 0.75, GO)
				ding("StrPupille", f.m, Vector3(x, 0.95, -0.62), 0.75, GO)
			for x in [-1.0, 1.0]:
				var arm := ding("BlattHand", f.m, Vector3(x * 1.0, 0.7, -0.2), 0.9)
				f["a%d" % int(x)] = arm
			for k in 3:
				f["i%d" % k] = fk.teil(n, "ecken", "Igel", Vector3((k - 1) * 0.7, 0, -0.2), 0.0, 0.9)
				f["i%d" % k].visible = false
		"pilzchor":
			for k in 5:
				var w := deg_to_rad(-60.0 + 30.0 * k)
				var pi_ := Node3D.new()
				n.add_child(pi_)
				pi_.position = Vector3(sin(w) * 2.0, 0, cos(w) * 1.6 - 1.0)
				pi_.scale = Vector3.ONE * (1.25 - 0.14 * k)
				ding("KicherStiel", pi_, Vector3.ZERO, 1.0, GW)
				f["p%d" % k] = pi_
				f["h%d" % k] = ding("KicherHut", pi_, Vector3(0, 0.68, 0), 1.0, GW)
		"tratsch":
			n.rotation.y = 0.0
			var ich: Vector3 = main._flat(main.local_player.global_position)
			for k in 2:
				var b := Node3D.new()
				main.add_child(b)
				n.tree_exiting.connect(b.queue_free)
				var bo: Vector3 = main._flat(o) if k == 0 else main._flat(zu)
				var r: float = z[k]
				var hin: Vector3 = (ich - bo).normalized()
				b.position = bo + hin * r * 0.92 + Vector3(0, 2.1, 0)
				b.rotation.y = atan2(-hin.x, -hin.z)
				var g := clampf(r * 1.1, 0.42, 1.0)
				for x in [-0.34, 0.34]:
					ding("StrAuge", b, Vector3(x * g, 0.5 * g, 0), 0.8 * g, GO)
					f["p%d%d" % [k, int(x > 0)]] = ding("StrPupille", b, Vector3(x * g, 0.5 * g, 0), 0.8 * g, GO)
				f["m%d" % k] = ding("StrMund", b, Vector3(0, -0.35 * g, -0.05), 0.75 * g, GO)
				f["z%d" % k] = ding("StrMundZu", b, Vector3(0, -0.35 * g, -0.08), 0.75 * g, GO)
				f["b%d" % k] = {"n": b}
				plopp(b, 1.0, 0.4)
		"gluehschrift":
			f.l = fk.schild(n, name_.to_upper(), Vector3(0, 3.0, 0), 130, Color(0.85, 1.0, 0.45, 0.0))
			f.l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			f.l.outline_size = 26
			f.l.outline_modulate = Color(0.5, 0.9, 0.2, 0.0)
			f.g = _gluehwuermer(n, clampf(name_.length() * 0.24, 0.6, 2.6))
		"entenparade":
			for k in 6:
				var e: Node3D = TIER.neu(main, "kueken", n)
				e.scale = Vector3.ONE * (0.75 if k == 0 else 0.42)
				f["e%d" % k] = {"n": e}
			var tr_ := modell("Trompete", Vector3(0, 0.95, -0.75), f.e0.n, 1.1)
			tr_.rotation.y = 0.0
			fk.teil(f.e0.n, "berufe", "Hut_faeller", Vector3(0, 1.42, -0.12), 0.0, 0.8)
		"huepfkiste":
			f.k = Node3D.new()
			n.add_child(f.k)
			ding("Fass", f.k, Vector3.ZERO, 1.0, GW)
			f.a = FIG.bauen(main, n, "affe", Vector3(0, -3.0, 0), 0.0)


var _sst: StandardMaterial3D
func _schatten_stoff() -> StandardMaterial3D:
	if _sst == null:
		_sst = StandardMaterial3D.new()
		_sst.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sst.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for x in 64:
			for y in 64:  # ein Vogel von unten: Leib, zwei Flügel, Schwanz
				var p := Vector2(x - 32, y - 32) / 32.0
				var leib := Vector2(p.x / 0.2, p.y / 0.55).length()
				var fl := Vector2(p.x / 0.95, (p.y + 0.12 + 0.25 * absf(p.x)) / 0.22).length()
				var a := 1.0 - minf(minf(leib, fl), Vector2(p.x / 0.3, (p.y - 0.6) / 0.16).length())
				im.set_pixel(x, y, Color(0.02, 0.03, 0.05, clampf(a * 4.0, 0.0, 0.55)))
		_sst.albedo_texture = ImageTexture.create_from_image(im)
	return _sst


func _gluehwuermer(n: Node3D, breit: float) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = 24 if main.mobile else 60
	c.lifetime = 2.4
	c.mesh = SphereMesh.new()
	(c.mesh as SphereMesh).radius = 0.035
	(c.mesh as SphereMesh).height = 0.07
	(c.mesh as SphereMesh).radial_segments = 5
	(c.mesh as SphereMesh).rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 1.0, 0.35)
	c.material_override = m
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(breit, 0.45, 0.3)
	c.gravity = Vector3.ZERO
	c.initial_velocity_max = 0.35
	c.spread = 180.0
	c.position = Vector3(0, 3.0, 0)
	n.add_child(c)
	return c


func _schluss() -> void:
	if st.is_empty():
		return
	if is_instance_valid(st.n):
		main.chips(st.n.global_position + Vector3(0, 0.5, 0), Color(0.42, 0.6, 0.25), 14)
		st.n.queue_free()
	st = {}


func _einmal(k: String, ab_: float) -> bool:
	if st.t < ab_ or st.gesagt.has(k):
		return false
	st.gesagt[k] = true
	return true


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	uhr += delta
	if multiplayer.is_server():
		_host(delta)
	if st.is_empty():
		return
	st.t += delta
	if st.t > float(st.bis):
		_schluss()
		return
	if st.art != "" and is_instance_valid(st.n):
		_bild(delta)


func _bild(delta: float) -> void:
	var t: float = st.t
	var n: Node3D = st.n
	var f: Dictionary = st.f
	var o := n.global_position
	match str(st.art):
		"schatten":
			var u := clampf(t / 5.0, 0.0, 1.0)
			f.s.visible = t < 5.6
			f.s.position = Vector3(0, 0.12, lerpf(-19.0, 0.0, u))
			f.s.rotation.y = PI
			f.s.scale = Vector3.ONE * (lerpf(1.5, 1.0, u) if t < 5.0 else maxf(0.02, 1.0 - (t - 5.0) * 1.8))
			if _einmal("a", 0.8): main.play_sfx("quak", o + Vector3(0, 12, 0), 6.0, 0.35)
			if _einmal("b", 2.6): main._shake_near(o, 0.25, 30.0); main.play_sfx("z_grollen", o, 0.0)
			f.h.position.y = lerpf(9.0, 0.0, clampf((t - 5.0) / 1.1, 0.0, 1.0)) if t > 5.0 else 40.0
			f.h.bewegen(delta, 0.0, "kunst" if t < 6.1 else ("freude" if t > 9.6 else ""))
			if _einmal("c", 6.1): main.play_sfx("plumps", o, 0.0, 1.6); main.play_sfx("pop", o, 0.0)
			if _einmal("d", 6.6): sagt({"n": f.h}, 2.6, "Und? Habt ihr euch gefürchtet?", 2.8); main.play_sfx("kueken" if main.sfx.has("kueken") else "quiek", o, 0.0, 1.3)
			if _einmal("e", 9.6): sagt({"n": f.h}, 2.6, "Alles nur eine Frage vom Licht!", 2.8); main.play_sfx("kicher", o, 0.0, 1.4)
		"laubmonster":
			var ist_m: bool = t < 8.4
			f.m.visible = ist_m
			if ist_m:
				var naeher := smoothstep(1.0, 7.0, t)
				f.m.position = Vector3(sin(t * 5.0) * 0.12, absf(sin(t * 5.0)) * 0.16, lerpf(0.0, -4.2, naeher))
				f.m.rotation.z = sin(t * 5.0) * 0.12
				for x in [-1, 1]:
					f["a%d" % x].rotation = Vector3(-0.5, 0, -x * (0.5 + 0.4 * sin(t * 7.0)))
			if _einmal("a", 0.6): sagt({"n": f.m}, 2.1, "UUUAAAH! Ich bin ein Laubmonster!", 2.6); main.play_sfx("tapir", o, 4.0, 0.5)
			if _einmal("b", 4.4): sagt({"n": f.m}, 2.1, "Ich fresse Holzfäller! Und Kekse!", 2.6); main.play_sfx("tapir", o, 4.0, 0.6); main.play_sfx("raschel", o, 2.0)
			if _einmal("c", 8.4):
				main.play_sfx("plumps", o, 3.0)
				main.play_sfx("raschel", o, 4.0)
				for k in 4:
					main.chips(f.m.global_position + Vector3(0, 0.7, 0), [Color(0.8, 0.5, 0.2), Color(0.45, 0.6, 0.25)][k % 2], 14)
				for k in 3:
					f["i%d" % k].visible = true
			if t > 8.4:
				for k in 3:
					f["i%d" % k].position = Vector3((k - 1) * (0.7 + maxf(0.0, t - 12.0) * 1.2), absf(sin(t * 9.0 + k)) * 0.12, -4.2 + maxf(0.0, t - 12.0) * 2.0)
					f["i%d" % k].rotation.y = sin(t * 6.0 + k) * 0.4 + (PI if t > 12.0 else 0.0)
			if _einmal("d", 9.0): sagt({"n": f.i1}, 1.3, "Mist. Kevin, du hast schon wieder geniest!", 3.0); main.play_sfx("quiek", o, 0.0, 1.2)
			if _einmal("e", 11.6): sagt({"n": f.i0}, 1.3, "Ihr habt nichts gesehen!", 2.4); main.play_sfx("kicher", o, 0.0, 1.5)
		"pilzchor":
			var schritt := int(t / 0.62)
			for k in 5:
				var singt: bool = schritt % 5 == k or t > 11.0
				var h: Node3D = f["h%d" % k]
				h.position.y = 0.68 + (0.2 * absf(sin(t * 5.0)) if singt else 0.0)
				(f["p%d" % k] as Node3D).rotation.z = 0.12 * sin(t * 5.0 + k)
			if t < 11.0 and _einmal("n%d" % schritt, schritt * 0.62):
				main.play_sfx("blubber", o, 0.0, LIED[schritt % LIED.size()] * 0.9)
				main.play_sfx("marimba", o, -2.0, LIED[schritt % LIED.size()])
			if _einmal("a", 2.0): sagt({"n": f.p0}, 1.7, tr("La, la, %s, la!") % st.name, 3.0)
			if _einmal("b", 6.5): sagt({"n": f.p4}, 1.3, "Der hackt so schön, der hackt so schön!", 3.0)
			if _einmal("c", 11.0): sagt({"n": f.p2}, 1.5, "UND ALLE!", 1.8); main.play_sfx("fanfare", o, -4.0, 1.2); main.confetti_at(o + Vector3(0, 1.4, 0))
			if _einmal("d", 13.6): sagt({"n": f.p1}, 1.5, "Danke, danke! Wir sind den ganzen Regen da.", 3.0); main.play_sfx("applaus", o, -6.0, 1.3)
		"tratsch":
			var s: Array = TRATSCH[int(st.z[2]) % TRATSCH.size()]
			var i := int((t - 1.0) / 4.0)
			for k in 2:
				var redet: bool = t > 1.0 and i % 2 == k and i < 4 and fposmod(t - 1.0, 4.0) < 2.8
				var auf: bool = redet and fposmod(t * 6.0, 1.0) < 0.6
				f["m%d" % k].visible = auf
				f["z%d" % k].visible = not auf
				for x in 2:  # erst schielen sie zueinander, beim letzten Satz schauen beide dich an
					f["p%d%d" % [k, x]].rotation.y = lerp_angle(f["p%d%d" % [k, x]].rotation.y, 0.0 if i >= 3 or fposmod(t, 5.0) < 1.0 else (-0.7 if k == 0 else 0.7), minf(1.0, delta * 8.0))
			if i >= 0 and i < 4 and _einmal("s%d" % i, 1.0 + i * 4.0):
				sagt(f["b%d" % (i % 2)], 1.2, tr(s[i]) % st.name if "%s" in s[i] else s[i], 3.2)
				main.play_sfx("grunz", (f["b%d" % (i % 2)].n as Node3D).global_position, -2.0, 0.7 if i % 2 == 0 else 1.2)
		"gluehschrift":
			var a_ := smoothstep(1.5, 4.5, t) * (1.0 - smoothstep(12.5, 14.5, t)) * (0.85 + 0.15 * sin(t * 5.0))
			f.l.modulate.a = a_
			f.l.outline_modulate.a = a_ * 0.45
			f.g.emitting = t < 13.0
			if _einmal("a", 2.0): main.play_sfx("funkeln", o, 0.0)
			if _einmal("b", 5.0): main.play_sfx("spieluhr", o, -4.0)
		"entenparade":
			for k in 6:
				var e: Dictionary = f["e%d" % k]
				var x := 7.0 - t * 0.85 + k * (1.05 if k == 1 else 0.72) + (0.4 if k > 0 else 0.0)
				if k == 5 and t > 9.0:   # der letzte trödelt und rennt dann hinterher
					x += 1.6 * sin(clampf((t - 9.0) / 5.0, 0.0, 1.0) * PI)
				e.n.position = Vector3(x, 0, 0.25 * sin(x * 0.8))
				e.n.rotation.y = PI / 2
				e.n.bewegen(delta, 0.9 if k < 5 or t < 9.0 or t > 11.5 else 0.0, "")
			var takt := int(t / 0.7)
			if _einmal("m%d" % takt, takt * 0.7):
				main.play_sfx("bongo", (f.e0.n as Node3D).global_position, -5.0, 0.8 if takt % 2 == 0 else 1.1)
			if _einmal("a", 0.8): main.play_sfx("ei_trompete", o, 2.0); sagt(f.e0, 2.3, "Kompanie! Watscheln!", 2.6)
			if _einmal("b", 6.0): main.play_sfx("ei_trompete", o, 2.0, 1.1); sagt(f.e0, 2.3, "Links, links, und noch mal links!", 3.0)
			if _einmal("c", 10.2): sagt(f.e5, 2.4, "Schmetterling!", 2.0); main.play_sfx("quiek", o, 0.0, 1.5)
			if _einmal("d", 14.0): main.play_sfx("ei_trompete", o, 2.0, 0.9); sagt(f.e0, 2.3, tr("Augen rechts! Da steht %s!") % st.name, 3.0)
		"huepfkiste":
			var spr := absf(sin(t * 5.2)) if t < 7.0 else 0.0
			f.k.position = Vector3(sin(t * 1.3) * 1.2 if t < 7.0 else f.k.position.x, spr * 0.45, 0)
			f.k.scale = Vector3(1.0 + 0.12 * (1.0 - spr), 1.0 - 0.12 * (1.0 - spr), 1.0 + 0.12 * (1.0 - spr))
			f.k.rotation.z = sin(t * 5.2) * 0.12 if t < 7.0 else 0.0
			var h := int(t * 5.2 / PI)
			if t < 7.0 and _einmal("h%d" % h, 0.0): main.play_sfx("holzblock", o, -3.0, 0.7 + 0.1 * (h % 3))
			if _einmal("a", 1.4): sagt({"n": f.k}, 1.7, "Ich bin ein ganz normales Fass.", 2.4)
			if _einmal("b", 4.6): sagt({"n": f.k}, 1.7, "Nichts zu sehen! Bitte weitergehen!", 2.4)
			if t > 7.4:
				f.a.n.position = Vector3(f.k.position.x, lerpf(-0.6, 0.75, clampf((t - 7.4) * 3.0, 0.0, 1.0)) if t < 12.4 else lerpf(0.75, -0.8, clampf((t - 12.4) * 3.0, 0.0, 1.0)), 0)
				f.a.arm_l.rotation.x = 2.6 + 0.3 * sin(t * 10.0)
				f.a.arm_r.rotation.x = 2.6 - 0.3 * sin(t * 10.0)
			if _einmal("c", 7.4): main.play_sfx("pop", o, 3.0); main.play_sfx("schnatter", o, 2.0); sagt(f.a, 1.6, "Überraschung! Ich hatte Hunger.", 2.4)
			if _einmal("d", 10.4): sagt(f.a, 1.6, "Das Fass war leider leer. Jetzt nicht mehr.", 2.6); main.play_sfx("kicher", o, 0.0)
			if t > 13.0:
				f.k.scale = Vector3.ONE * maxf(0.02, 14.0 - t)


const TIER := preload("res://tierfigur.gd")


func selbsttest() -> Array:
	var f := []
	var alt := [zuletzt, uhr_h, main.local_player.global_position, main.money, main.inv.duplicate(true), main.prog.get("tag_limit"), main.unlocked_zone]
	main.unlocked_zone = maxi(3, main.unlocked_zone)
	zuletzt = []
	var vor := ""
	var kam := {}
	for i in 60:
		var a := naechstes()
		if a == vor:
			f.append("waldregie: zweimal hintereinander %s" % a)
		vor = a
		kam[a] = true
	if kam.size() < NEU.size():
		f.append("waldregie: nur %s" % [kam.keys()])
	var o := wegstelle()
	for z in [1, 2, 3, 6]:  # wie oft klappt es wirklich?
		main.unlocked_zone = maxi(6, main.unlocked_zone)
		var q0: float = lerpf(main.ZR[z - 1], main.ZR[z], 0.6)
		var n := 0
		for i in 30:
			var q: Vector3 = main._at_q(main.trail_angle(i % main.TRAILS, q0 + i), q0 + i)
			n += int(buehne(q, 10.0, 17.0, 2.2) != Vector3.INF)
		print("REGIE Zone %d: Platz in %d von 30 Fällen" % [z, n])
		if n < 9:
			f.append("waldregie: in Zone %d findet er nur %d von 30 mal Platz" % [z, n])
	main.local_player.global_position = o + Vector3(0, 0.3, 0)
	for a in NEU:
		if a == "hutsturm":
			if not boe(main.local_player, 2, 2) or huete.is_empty():
				f.append("waldregie: der Windstoß bringt keinen Hut")
			for i in huete.keys():
				huete[i].ab = 0.0
				main.local_player.global_position = huete[i].p + Vector3(0, 0.3, 0)
				_huete_host(0.0)
				if huete.has(i):
					f.append("waldregie: Hut lässt sich nicht fangen")
			huete.clear()
			main.local_player.global_position = o + Vector3(0, 0.3, 0)
		elif not starte(a, main.local_player):
			f.append("waldregie: %s findet keinen Platz" % a)
		st = {}
	zuletzt = alt[0]
	uhr_h = alt[1]
	main.local_player.global_position = alt[2]
	main.money = alt[3]
	main.inv = alt[4]
	main.unlocked_zone = alt[6]
	main.prog.erase("tag_limit")
	if alt[5] != null:
		main.prog["tag_limit"] = alt[5]
	return f


func posen() -> void:
	var zeit := {"hutsturm": 1.5, "schatten": 7.2, "laubmonster": 5.0, "pilzchor": 11.6, "tratsch": 2.2, "gluehschrift": 7.0, "entenparade": 7.0, "huepfkiste": 8.6}
	for a in NEU:
		main.shot_posen.append(["regie_" + a, func():
			main.unlocked_zone = maxi(main.unlocked_zone, 5)
			main.day_time = 0.92 if a == "gluehschrift" else 0.45
			main.world_event = ""
			main.draussen.klima.force = "trocken"
			uhr_h = 999.0
			var o := wegstelle()
			main.local_player.global_position = o
			if a == "tratsch":
				var b := _zwei_baeume(o)
				if b.is_empty():
					return
				var m: Vector3 = (main.tree_pos(b[0]) + main.tree_pos(b[1])) * 0.5
				main._pose(m + (o - m).normalized() * 6.0, m, 0.1)
				starte(a, main.local_player)
				_schluss()
				auftritt(a, main.tree_pos(b[0]), main.tree_pos(b[1]), main.local_player.player_name, PackedFloat32Array([main.tree_r(b[0]), main.tree_r(b[1]), 0]))
			elif a == "hutsturm":
				main._pose(o, o + Vector3(0, 0, -5), -0.15)
				boe(main.local_player, 4, 4)
			else:
				var z := buehne(o, 5.5, 7.5, 2.0)
				if z == Vector3.INF:
					z = o + Vector3(6, 0, 0)
				main._pose(o, z, 0.02)
				auftritt(a, z, o, main.local_player.player_name, PackedFloat32Array([0]))
			await get_tree().create_timer(zeit[a]).timeout])
