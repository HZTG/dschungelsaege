extends "res://wald216.gd"
## Update 216: Zehn Hiebe im Takt hintereinander, und die Axt glüht. Dann klatscht der Wald mit großen Blätter-Händen im Takt mit, und die Musik
## beim Hacken dreht ganz auf. Alle sehen und hören es. Am Handy hackt die Axt von allein, dort zählen zehn Treffer auf die weiche Stelle.
## Bei 20 regnet es Blüten, bei 30 jubelt der ganze Wald. Rekord je Spieler: prog.wald216.glut {Name: Hiebe}

const AB := 10
const KALT_MS := 4500          # so lange nicht gehackt: die Axt kühlt ab
const KLATSCH := 0.52          # Sekunden von Klatscher zu Klatscher
const WEIT := 46.0

var glut := {}                 # Spieler -> true (alle Rechner)
var bilder_ := {}              # Spieler -> [Funken, Werkzeug mit Überzug]
var stoff: StandardMaterial3D
var haende: Array = []         # [[links, rechts, Baum], ...]
var klatsch_t := 0.0
var such_t := 0.0
var beste := 0
var ich_an := false
var stufe := 0


func folge() -> int:
	var lp = main.local_player
	if lp == null or Time.get_ticks_msec() - int(main.hg.eigen_ms) > KALT_MS:
		return 0
	return maxi(int(lp.perfect_n), int(main.hg.krit_n) if main.mobile or lp.weiter else 0)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null or main.prog.is_empty():
		return
	var n := folge()
	if ich_an != (n >= (1 if ich_an else AB)):
		ich_an = not ich_an
		if ich_an:
			beste = n
			stufe = 0
		req_glut.rpc_id(1, ich_an, beste)
	if ich_an:
		beste = maxi(beste, n)
		if main.hg.ton:
			main.hg.ton.wald.schwung = 1.0
		if beste / 10 > stufe + 1:
			stufe = beste / 10 - 1
			req_stufe.rpc_id(1, beste)
	if headless:
		return
	uhr += delta
	_bild(delta)


@rpc("any_peer", "call_local", "reliable")
func req_glut(an: bool, n: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or main._player(s) == null or glut.has(s) == an:
		return
	var nm: String = main._pname(s)
	n = clampi(n, 0, 999)
	var rekord: int = int(stand("glut").get(nm, 0))
	if not an and n > rekord:
		merke("glut", nm, n)
	glut_fx.rpc(s, an, n, rekord)


@rpc("any_peer", "call_local", "reliable")
func req_stufe(n: int) -> void:
	if multiplayer.is_server() and glut.has(main._sender()):
		stufe_fx.rpc(main._sender(), clampi(n, 0, 999))


@rpc("authority", "call_local", "reliable")
func glut_fx(s: int, an: bool, n: int, rekord: int) -> void:
	var p = main._player(s)
	if an:
		glut[s] = true
	else:
		glut.erase(s)
	if headless or p == null:
		return
	var o: Vector3 = p.global_position
	if an:
		klatsch_t = 0.3
		such_t = 0.0
		if ich_ab(o) < WEIT:
			main.play_sfx("feuerwerk", o, -4.0, 1.3)
			main.play_sfx("applaus", o, 0.0)
			main.float_text(o + Vector3(0, 3.0, 0), "DIE AXT GLÜHT!", Color(1, 0.6, 0.15), 84)
	else:
		_kalt(s)
		if s == main._my_id():
			main.play_sfx("dampf", null, -6.0)
			main.float_text(o + Vector3(0, 2.4, 0), tr("%d mal im Takt!") % n + ("  " + tr("Neuer Rekord!") if n > rekord and rekord > 0 else ""), Color(0.7, 0.9, 1.0), 54)
		elif ich_ab(o) < WEIT:
			main.play_sfx("dampf", o, -4.0)


@rpc("authority", "call_local", "reliable")
func stufe_fx(s: int, n: int) -> void:
	var p = main._player(s)
	if headless or p == null or ich_ab(p.global_position) > WEIT:
		return
	var o: Vector3 = p.global_position
	main.float_text(o + Vector3(0, 3.0, 0), tr("%d mal im Takt!") % n, Color(1, 0.75, 0.2), 80)
	main.play_sfx("applaus", o, 2.0)
	for i in 3 if main.mobile else 6:
		main.chips(o + Vector3(randf_range(-4, 4), 4.5, randf_range(-4, 4)), [Color(1, 0.6, 0.75), Color(1, 0.85, 0.3), Color(1, 1, 1)][i % 3], 12)
	if n >= 30:
		main.confetti_at(o + Vector3(0, 2.5, 0))
		main.play_sfx("fanfare", o, -4.0)
		if s == main._my_id():
			main.show_banner("DER GANZE WALD JUBELT!", tr("%d Hiebe genau im Takt.") % n)


# ---------------------------------------------------------------- Bild

## Alles, was in der Hand steckt (auch die gerade versteckten Werkzeuge, falls er wechselt)
func _werkzeuge(p: Node) -> Array:
	var a: Array = p.tool_pivot.find_children("*", "MeshInstance3D", true, false)
	if p.view_pivot and p.get("vtool"):
		a += p.vtool.find_children("*", "MeshInstance3D", true, false)
	return a


func _kalt(s: int) -> void:
	if not bilder_.has(s):
		return
	for w in bilder_[s]:
		if is_instance_valid(w):
			if w is CPUParticles3D or w is OmniLight3D:
				w.queue_free()
			else:
				w.material_overlay = null
	bilder_.erase(s)


func _funken(eltern: Node3D) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.amount = 8 if main.mobile else 16
	f.lifetime = 0.6
	f.mesh = SphereMesh.new()
	(f.mesh as SphereMesh).radius = 0.022
	(f.mesh as SphereMesh).height = 0.044
	(f.mesh as SphereMesh).radial_segments = 4
	(f.mesh as SphereMesh).rings = 2
	f.material_override = stoff_funken()
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.16
	f.gravity = Vector3(0, 1.2, 0)
	f.initial_velocity_min = 0.2
	f.initial_velocity_max = 0.7
	f.position = Vector3(0, 0.62, 0)
	eltern.add_child(f)
	return f


var _funkstoff: StandardMaterial3D
func stoff_funken() -> StandardMaterial3D:
	if _funkstoff == null:
		_funkstoff = StandardMaterial3D.new()
		_funkstoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_funkstoff.albedo_color = Color(1, 0.75, 0.25)
	return _funkstoff


func _bild(delta: float) -> void:
	if glut.is_empty() and haende.is_empty():
		return
	if stoff == null:
		stoff = StandardMaterial3D.new()
		stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		stoff.albedo_color = Color(1.0, 0.45, 0.08, 0.58 + 0.17 * sin(uhr * 9.0))
	such_t -= delta
	if such_t <= 0.0:
		such_t = 0.9
		for s in glut.keys():
			var p = main._player(s)
			if p == null:
				_kalt(s)
				glut.erase(s)
				continue
			if ich_ab(p.global_position) > WEIT:
				continue
			if bilder_.has(s):      # Werkzeug gewechselt oder neu gebaut: das neue glüht mit
				for w in _werkzeuge(p):
					if w.material_overlay != stoff:
						w.material_overlay = stoff
						bilder_[s].append(w)
				continue
			var ws := _werkzeuge(p)
			for w in ws:
				w.material_overlay = stoff
			ws.append(_funken(p.vtool if p.view_pivot and p.get("vtool") else p.tool_pivot))
			if not main.mobile:
				var li := OmniLight3D.new()
				li.light_color = Color(1, 0.55, 0.15)
				li.light_energy = 1.4
				li.omni_range = 4.5
				li.position = Vector3(0.3, 1.3, -0.6)
				p.add_child(li)
				ws.append(li)
			bilder_[s] = ws
		_haende_setzen()
	klatsch_t -= delta
	if klatsch_t <= 0.0:
		klatsch_t += KLATSCH
		for i in haende.size():
			main.hg.federn(haende[i][2])
			if i < 2:
				main.play_sfx("klatsch", haende[i][0].global_position, -5.0, 0.8 + 0.12 * i)
	var zu := clampf(absf(klatsch_t / KLATSCH - 0.5) * 2.0, 0.0, 1.0)  # 1 = Hände zusammen
	zu = pow(zu, 2.2)
	for h in haende:
		for k in 2:
			var hand: Node3D = h[k]
			var sx := -1.0 if k == 0 else 1.0
			hand.position.x = sx * lerpf(0.62, 0.16, zu)
			hand.rotation = Vector3(-0.55, sx * lerpf(0.5, 1.35, zu), -sx * lerpf(0.7, 0.08, zu))


## Die nächsten Bäume rund um den, dessen Axt glüht, bekommen Hände
func _haende_setzen() -> void:
	var o := Vector3.INF
	for s in glut:
		var p = main._player(s)
		if p and (s == main._my_id() or o == Vector3.INF) and ich_ab(p.global_position) < WEIT:
			o = p.global_position
	var soll := []
	if o != Vector3.INF:
		soll = main._trees_near(o, 13.0).filter(func(i): return i != main.stur.baum and main.tree_h(i) > 3.4 and main.tree_pos(i).distance_to(main._flat(o)) > 3.0)
		soll.sort_custom(func(a, b): return main.tree_pos(a).distance_squared_to(o) < main.tree_pos(b).distance_squared_to(o))
		soll = soll.slice(0, 3 if main.mobile else 7)
	for h in haende.duplicate():
		if not h[2] in soll:
			fort(h[3])
			haende.erase(h)
	for i in soll:
		if haende.any(func(h): return h[2] == i):
			continue
		var n := Node3D.new()
		main.add_child(n)
		var zu: Vector3 = main._flat(o) - main.tree_pos(i)
		var gr := clampf(main.tree_r(i) * 1.4 + 0.8, 1.1, 2.0)
		n.position = main.tree_pos(i) + zu.normalized() * (main.tree_r(i) * 0.95 + 0.25 * gr) + Vector3(0, minf(main.tree_h(i) * 0.36, 2.3), 0)
		n.rotation.y = atan2(-zu.x, -zu.z)
		plopp(n, gr, 0.4)
		haende.append([ding("BlattHand", n), ding("BlattHand", n), i, n])


func fuer_neue(id: int) -> void:
	for s in glut:
		glut_fx.rpc_id(id, s, true, AB, 0)


func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var alt := [lp.perfect_n, main.hg.eigen_ms, stand("glut").duplicate()]
	main.hg.eigen_ms = Time.get_ticks_msec()
	lp.perfect_n = 9
	_process(0.01)
	if ich_an:
		f.append("glutaxt: glüht schon bei neun")
	lp.perfect_n = 10
	_process(0.01)
	if not ich_an or not glut.has(main._my_id()):
		f.append("glutaxt: glüht nicht bei zehn")
	lp.perfect_n = 23
	_process(0.01)
	lp.perfect_n = 0
	main.hg.krit_n = 0
	_process(0.01)
	if glut.has(main._my_id()) or int(stand("glut").get(fk.ich(), 0)) < 23:
		f.append("glutaxt: kühlt nicht ab oder merkt sich den Rekord nicht %s" % stand("glut"))
	lp.perfect_n = alt[0]
	main.hg.eigen_ms = alt[1]
	main.prog.wald216.glut = alt[2]
	return f


func posen() -> void:
	main.shot_posen.append(["glutaxt", func():
		main.day_time = 0.45
		main.world_event = ""
		main.draussen.klima.force = "trocken"
		var o: Vector3 = main._at_q(main.trail_angle(1, lerpf(main.ZR[1], main.ZR[2], 0.5)), lerpf(main.ZR[1], main.ZR[2], 0.5))
		var l: Array = main._trees_near(o, 25.0)
		l.sort_custom(func(a, b): return main.tree_pos(a).distance_squared_to(o) < main.tree_pos(b).distance_squared_to(o))
		var i: int = l[0]
		main._pose(o.lerp(main.tree_pos(i), 0.0) if o.distance_to(main.tree_pos(i)) < 4.0 else main.tree_pos(i) + (o - main.tree_pos(i)).normalized() * 3.6, main.tree_pos(i), 0.12)
		set_process(true)
		main.hg.eigen_ms = Time.get_ticks_msec() + 99999
		main.local_player.perfect_n = 12
		await get_tree().create_timer(1.7).timeout
		main.local_player.perfect_n = 12])
	_tmp()


#TMPA
func _tmp() -> void:
	var k := [[Vector3(0.38, -0.42, -0.65), Vector3(0.15, 0.35, 0.0)], [Vector3(0.42, -0.46, -0.62), Vector3(-0.1, -0.35, 0.25)], [Vector3(0.44, -0.5, -0.7), Vector3(-0.25, 0.9, 0.2)], [Vector3(0.44, -0.5, -0.7), Vector3(-0.35, -0.9, 0.1)], [Vector3(0.46, -0.5, -0.7), Vector3(0.0, 1.5, 0.35)], [Vector3(0.46, -0.5, -0.7), Vector3(-0.45, 0.2, 0.35)], [Vector3(0.46, -0.52, -0.7), Vector3(-0.2, 2.2, 0.3)], [Vector3(0.46, -0.52, -0.7), Vector3(-0.45, -1.5, 0.0)]]
	for i in k.size():
		main.shot_posen.append(["vm%d" % i, func():
			var lp = main.local_player
			lp.vm_ort = k[i][0]
			lp.vm_dreh = k[i][1]
			await get_tree().create_timer(1.2).timeout])
