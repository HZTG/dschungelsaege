extends Node
## Überarbeitung C (Adrian: "das ganze Spiel in viel höherer Qualität"): alles, was sich beim Hacken satt anfühlen soll.
## - Treffer: zwei Sorten Splitter (Rinde in Baumfarbe, helles Holz), Späne bleiben liegen, Kerbe zeigt zum Spieler
##   (shaders/rinde.gdshader), Schadenszahl, Kombo-Punkt mit Ring. Schnelle Sägen: Effekte höchstens alle 95 ms.
## - Baum: federt vom Hieb weg, neigt sich kurz vor dem Fall, knackt, kippt über den Stumpf, schlägt mit Staub und Laub auf.
## - Stämme fliegen beim Aufheben in den Rucksack.
## Klang dazu: hackton.gd
## Nur Bild und Ton: Schaden, Takt und Fallzeit bleiben in main.gd / player.gd. Alles kommt aus festen Vorräten.

const KL := preload("res://hackklang.gd")
const TON := preload("res://hackton.gd")
const FX_MS := 95           # schneller als so folgen keine vollen Treffer-Effekte
const FERN := 32.0          # Treffer von Mitspielern: nur so nah

var main: Node
var ton: Node               # hackton.gd
var headless := DisplayServer.get_name() == "headless"


func bauen() -> void:
	if headless:
		return
	ton = TON.new()
	ton.main = main
	add_child(ton)
	_splitter_bauen()
	_ringe_bauen()


func _process(delta: float) -> void:
	if headless or main == null:
		return
	_wackeln(delta)
	_fallen(delta)
	_zahlen(delta)
	_ringe(delta)
	_fluege(delta)


# ================================================================ Treffer

var letzt_ms := 0
var stau := 0.0             # Schaden, der seit der letzten Zahl dazukam
var eigen_baum := -1
var eigen_ms := 0
var fremd_ms := 0
var krit_ms := 0
var krit_n := 0             # Kombo-Punkte in Folge: Ton steigt
var takt_n := 0             # Update 158: Schläge im Takt in Folge
var halt := 0.0             # so lange bleibt die Axt im Holz stehen, der Stamm biegt sich und hält mit
var kerben := {}            # Baum -> Richtung der Kerbe (0.02..0.48, siehe rinde.gdshader)


## main.hit_fx: eigener Treffer, sofort
func treffer(pos: Vector3, crit: bool, dmg: float, c: Color, perfekt: int) -> void:
	var lp = main.local_player
	var jetzt := Time.get_ticks_msec()
	var baum := -1
	var aus := Vector3.BACK
	if lp:
		if str(lp.weak_key).begins_with("t"):
			baum = int(str(lp.weak_key).substr(1))
		aus = main._flat(lp.global_position) - main._flat(pos)
	eigen_baum = baum
	eigen_ms = jetzt
	if baum >= 0:
		ton.wald.schlag(main.t_zone[baum], crit or perfekt > 0)
	stau += dmg
	if jetzt - letzt_ms < FX_MS and not (crit and jetzt - krit_ms > 350):
		return
	letzt_ms = jetzt
	var tempo := _tempo(main.tool_cd())
	aus = aus.normalized() if aus.length() > 0.05 else Vector3.BACK
	splitter(pos, aus, _rinde(baum, c), _innen(baum, c), crit)
	if baum >= 0:
		_spaene_legen(baum, aus, _innen(baum, c), 3 if crit else 2)
	if randf() < 0.08:
		main._resin_drip(pos)
	takt_n = perfekt
	halt = 0.0 if ton.saege_in_hand() else (0.1 if crit else (0.08 if perfekt > 0 else 0.045)) * tempo
	if perfekt > 0:
		_puste("mehl", pos, _innen(baum, c).lightened(0.25), aus + Vector3(0, 0.6, 0))
		if baum >= 0 and perfekt % 3 == 0:  # Update 158: im Takt schwingt der ganze Baum mit, Laub rieselt
			laub(main.tree_pos(baum) + Vector3(0, main.tree_h(baum), 0), main._tree_colors(baum)[1], main.tree_r(baum) * 2.0)
		if perfekt == 1 or perfekt % 5 == 0:
			zahl(pos + Vector3(0, 0.95, 0), "Im Takt!" if perfekt < 2 else "%d mal im Takt!" % perfekt, Color(0.45, 1, 0.45), 58 + mini(perfekt, 10) * 4)
	if crit:
		krit_n = krit_n + 1 if jetzt - krit_ms < 2500 else 1
		krit_ms = jetzt
		var stufe := mini(krit_n - 1, 7)
		ring(pos + aus * 0.06, aus, KOMBO_FARBE[stufe / 2], 0.8 + 0.08 * stufe)
		if stau > 0.0:
			zahl(pos + Vector3(0, 0.45, 0), ("KRITISCH! " if krit_n == 1 else "") + main.fmt(stau) + "!", KOMBO_FARBE[stufe / 2], 74 + 3 * stufe)
	elif main.gh:  # Runde 212: gewöhnliche Treffer zeigen keine Zahl mehr, die Zahl ist etwas Besonderes
		main.gh.probeschlag(pos)
	stau = 0.0
	if stufe_c > 0 and not crit and baum >= 0:      # Update 219: je höher die Combo, desto größer der Einschlag
		ring(pos + aus * 0.05, aus, KOMBO_FARBE[mini(stufe_c, 3)], 0.5 + 0.22 * mini(stufe_c, 4))
		if stufe_c >= 2:
			splitter(pos, aus, _rinde(baum, c), _innen(baum, c), stufe_c >= 3)
	ton.hieb(pos, crit, lp, baum, 0.0, perfekt, krit_n if crit else 0)
	if lp:
		lp.halt = halt
		lp.stoss((1.25 if crit else (0.85 if perfekt > 0 else 0.7) + 0.1 * mini(stufe_c, 3)) * tempo)


## main.set_tree_hp: jemand hat getroffen (auch Mitspieler und Helfer)
func baum_treffer(i: int, vorher: float, jetzt_hp: float) -> void:
	if headless or main.local_player == null:
		return
	var tp: Vector3 = main.tree_pos(i)
	if main.local_player.global_position.distance_to(tp) > FERN:
		return
	var mx: float = maxf(1.0, main.tree_max_hp(i))
	main.hs.stufe(i, vorher, jetzt_hp, mx)
	if vorher > mx * 0.62 and jetzt_hp <= mx * 0.62:
		ton.spiel("hk_krach_%d" % (randi() % 2), tp + Vector3(0, 1.2, 0), -15.0, randf_range(1.15, 1.35))
	if vorher > mx * 0.3 and jetzt_hp <= mx * 0.3 and jetzt_hp > 0.0:  # gleich ist er fällig
		ton.spiel("hk_aechz_%d" % (randi() % 2), tp + Vector3(0, main.tree_h(i) * 0.4, 0), -7.0, _dick_ton(i) * randf_range(0.95, 1.1))
		laub(tp + Vector3(0, main.tree_h(i), 0), main._tree_colors(i)[1], main.tree_r(i) * 2.5)
	var ms := Time.get_ticks_msec()
	if i == eigen_baum and ms - eigen_ms < 400:
		return
	var wer: Node3D = _hacker(i)
	if wer == null or wer == main.local_player:
		return
	wer.schlag_neu(0.0)  # Arm trifft genau jetzt
	if ms - fremd_ms < FX_MS:
		return
	fremd_ms = ms
	var aus: Vector3 = (main._flat(wer.global_position) - tp).normalized()
	var r: float = main.tree_r(i)
	var c: Color = main._tree_colors(i)[0]
	splitter(tp + aus * r + Vector3(0, 1.1, 0), aus, c, _innen(i, c), false)
	_spaene_legen(i, aus, _innen(i, c), 1)
	ton.hieb(tp + aus * r + Vector3(0, 1.1, 0), false, wer, i, -5.0)


## wer hackt gerade an diesem Baum?
func _hacker(i: int) -> Node3D:
	var best: Node3D = null
	var bd: float = main.tree_r(i) + 5.0
	for p in main.players_node.get_children():
		var d: float = main._flat(p.global_position).distance_to(main.tree_pos(i))
		if p.chopping and d < bd:
			bd = d
			best = p
	return best


## Richtung der Kerbe für rinde.gdshader: beim ersten Treffer zum Hackenden hin, bleibt dann
func kerbe(i: int) -> float:
	return kerben.get(i, 0.0)


func kerbe_setzen(i: int, wer: Node3D = null) -> void:
	if headless or kerben.has(i):
		return
	if wer == null:
		wer = main.local_player if i == eigen_baum else _hacker(i)
	if wer == null:
		return
	if kerben.size() > 600:
		kerben.clear()
	var d: Vector3 = (main._flat(wer.global_position) - main.tree_pos(i)).rotated(Vector3.UP, -float(main.t_rot[i]))
	kerben[i] = 0.02 + 0.46 * (atan2(d.z, d.x) + PI) / TAU


## schnelle Werkzeuge: jeder einzelne Schlag kleiner
func _tempo(cd: float) -> float:
	return clampf(cd / 0.36, 0.35, 1.0)


func _rinde(baum: int, c: Color) -> Color:
	return main._tree_colors(baum)[0] if baum >= 0 else c


func _innen(baum: int, c: Color) -> Color:
	var art := _holzart(baum)
	if art == 4:
		return c.lerp(Color(0.85, 0.96, 1.0), 0.55)
	return Color(0.94, 0.77, 0.52).lerp(c, 0.12 if art != 5 else 0.3)


func _holzart(baum: int) -> int:
	return KL.HOLZ_VON[clampi(main.t_zone[baum], 0, KL.HOLZ_VON.size() - 1)] if baum >= 0 else 0


# ================================================================ Splitter, Späne am Boden, Staub, Laub

const N_SPLITTER := 6
const N_SPAENE := 220
var vorrat := {}            # Art -> [Emitter...]
var naechst := {}
var spaene: MultiMesh
var spaene_i := 0
var spaene_mi: MultiMeshInstance3D


func _stoff() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = RenderingServer.get_current_rendering_method() != "gl_compatibility"  # Späne und Laub in den gleichen Farben wie der Baum
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER  # Ich-Sicht: kein Splitter klebt vor der Linse
	m.distance_fade_min_distance = 0.45
	m.distance_fade_max_distance = 1.0
	return m


## weiche Staubwolke: runder Fleck, der zur Kamera schaut
func _staub_stoff() -> StandardMaterial3D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.55, Color(1, 1, 1, 0.8))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var m := _stoff()
	m.albedo_texture = t
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	return m


func _splitter_bauen() -> void:
	var span := PrismMesh.new()  # spitzer Keil: so sehen Holzspäne aus
	span.size = Vector3(0.1, 0.035, 0.15)
	span.left_to_right = 0.15
	var rinde := BoxMesh.new()
	rinde.size = Vector3(0.11, 0.025, 0.075)
	var mehl := BoxMesh.new()
	mehl.size = Vector3(0.045, 0.045, 0.045)
	var puff := QuadMesh.new()
	puff.material = _staub_stoff()
	var blatt := PrismMesh.new()
	blatt.size = Vector3(0.24, 0.02, 0.34)
	var m := _stoff()
	var schrumpf := Curve.new()
	schrumpf.add_point(Vector2(0, 1))
	schrumpf.add_point(Vector2(0.7, 0.9))
	schrumpf.add_point(Vector2(1, 0))
	var wolke := Curve.new()  # Staub quillt auf und verweht
	wolke.add_point(Vector2(0, 0.3))
	wolke.add_point(Vector2(0.2, 0.75))
	wolke.add_point(Vector2(1, 1))
	var blass := Gradient.new()
	blass.set_color(0, Color(1, 1, 1, 1))
	blass.set_color(1, Color(1, 1, 1, 0))
	#          Art       Stück Netz  Teile Leben  v-min v-max Streu Schwere Kurve
	for a in [["span", N_SPLITTER, span, 6, 0.75, 2.6, 5.2, 34.0, -15.0, schrumpf],
			["span_gross", 3, span, 14, 0.9, 3.4, 7.4, 42.0, -15.0, schrumpf],
			["rinde", N_SPLITTER, rinde, 4, 0.7, 2.0, 4.2, 46.0, -15.0, schrumpf],
			["rinde_gross", 3, rinde, 9, 0.85, 2.6, 6.0, 55.0, -15.0, schrumpf],
			["mehl", N_SPLITTER, mehl, 12, 0.55, 1.4, 4.4, 26.0, -11.0, schrumpf],
			["staub", 5, puff, 20, 1.0, 1.6, 4.2, 88.0, -0.4, wolke],
			["laub", 5, blatt, 22, 1.9, 0.8, 3.4, 180.0, -3.4, schrumpf]]:
		vorrat[a[0]] = []
		naechst[a[0]] = 0
		for k in a[1]:
			var p := CPUParticles3D.new()
			p.one_shot = true
			p.emitting = false
			p.explosiveness = 0.95 if a[0] != "laub" else 0.8
			p.mesh = a[2]
			p.material_override = m if a[0] != "staub" else null
			p.amount = a[3]
			p.lifetime = a[4]
			p.initial_velocity_min = a[5]
			p.initial_velocity_max = a[6]
			p.spread = a[7]
			p.gravity = Vector3(0, a[8], 0)
			p.scale_amount_min = 0.55
			p.scale_amount_max = 1.25
			p.scale_amount_curve = a[9]
			p.angle_max = 360.0
			p.particle_flag_rotate_y = false
			p.angular_velocity_min = -500.0
			p.angular_velocity_max = 500.0
			p.set_meta("perf", true)
			if a[0] == "laub":
				p.damping_min = 1.0
				p.damping_max = 2.2
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			elif a[0] == "staub":
				p.damping_min = 2.0
				p.damping_max = 4.0
				p.color_ramp = blass
				p.angular_velocity_min = -40.0
				p.angular_velocity_max = 40.0
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
				p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			main.add_child(p)
			vorrat[a[0]].append(p)
	spaene = MultiMesh.new()
	spaene.transform_format = MultiMesh.TRANSFORM_3D
	spaene.use_colors = true
	spaene.mesh = span
	spaene.instance_count = N_SPAENE
	for i in N_SPAENE:
		spaene.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = spaene
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	mi.visible = false  # Runde 215: bis zum ersten Hieb nichts zu zeichnen
	main.add_child(mi)
	spaene_mi = mi


func _puste(art: String, pos: Vector3, c: Color, dir: Vector3) -> CPUParticles3D:
	var v: Array = vorrat[art]
	var p: CPUParticles3D = v[naechst[art] % v.size()]
	naechst[art] += 1
	p.color = c
	p.direction = dir
	p.global_position = pos
	p.restart()
	return p


func splitter(pos: Vector3, aus: Vector3, rinde: Color, innen: Color, gross: bool) -> void:
	if headless:
		return
	var dir := (aus * 0.8 + aus.rotated(Vector3.UP, PI * 0.5) * (0.7 if randf() < 0.5 else -0.7) + Vector3(0, 0.8, 0)).normalized()  # schräg am Hackenden vorbei
	if ton.saege_in_hand():
		_puste("mehl", pos, innen, dir)
		if not gross:
			return
	_puste("span_gross" if gross else "span", pos + aus * 0.05, innen, dir)
	_puste("rinde_gross" if gross else "rinde", pos, rinde.lightened(0.06), dir)


## ein paar Späne bleiben am Stammfuß liegen, die ältesten verschwinden
func _spaene_legen(baum: int, aus: Vector3, c: Color, n: int) -> void:
	var tp: Vector3 = main.tree_pos(baum)
	var r: float = main.tree_r(baum)
	spaene_mi.visible = true
	for k in n:
		var d := aus.rotated(Vector3.UP, randf_range(-1.1, 1.1))
		var b := Basis.from_euler(Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.3, 0.3))).scaled(Vector3.ONE * randf_range(0.7, 1.3))
		spaene.set_instance_transform(spaene_i, Transform3D(b, tp + d * (r * 1.15 + randf_range(0.15, 1.5)) + Vector3(0, 0.03, 0)))
		spaene.set_instance_color(spaene_i, c.darkened(randf() * 0.2))
		spaene_i = (spaene_i + 1) % N_SPAENE


func laub(pos: Vector3, c: Color, radius: float) -> void:
	if headless:
		return
	_puste("laub", pos, c, Vector3.UP).emission_sphere_radius = radius


# ================================================================ Baum federt, neigt sich

const W_N := 24
const W_DAUER := 0.55
const W_TEILE := 2          # Stamm und Krone (main.tree_teile)
var w_baum := PackedInt32Array()
var w_t := PackedFloat32Array()
var w_kraft := PackedFloat32Array()
var w_neig := PackedFloat32Array()
var w_achse := PackedVector3Array()
var w_basis: Array[Transform3D] = []
var w_i := 0


## main.wobble_tree: neuer Hieb. Setzt den Baum erst gerade (vorher sammelten sich bei schnellen Schlägen Schieflagen an).
func federn(i: int) -> void:
	if headless or main.t_state[i] != 0:
		return
	if i == main.stur.baum:  # Update 158: der bewegt sich selbst
		main.stur.zuckt()
		return
	var key: Vector2i = main._chunk_of(i)
	if not main.chunk_vis.has(key):
		return
	if w_baum.is_empty():
		for v in [w_t, w_kraft, w_neig]:
			v.resize(W_N)
		w_baum.resize(W_N)
		w_baum.fill(-1)
		w_achse.resize(W_N)
		w_basis.resize(W_N * W_TEILE)
	var s := w_baum.find(i)
	if s < 0:
		s = w_i
		w_i = (w_i + 1) % W_N
		if w_baum[s] >= 0:
			_stellen(s, w_neig[s])
	main._set_tree_visual(i)
	var teile: Array = main.tree_teile(i)
	for k in W_TEILE:
		w_basis[s * W_TEILE + k] = teile[k][1]
	w_baum[s] = i
	var eigen: bool = i == eigen_baum and Time.get_ticks_msec() - eigen_ms < 400
	w_t[s] = -halt if eigen else 0.0
	var weg := _weg(i)
	w_achse[s] = Vector3.UP.cross(weg).normalized()
	w_neig[s] = neigung(i)
	var r: float = main.tree_r(i)
	w_kraft[s] = (0.062 + 0.006 * mini(takt_n, 6) if eigen else 0.05) * clampf(0.55 / r, 0.35, 1.1) * _tempo(main.tool_cd()) * (1.6 if i == eigen_baum and Time.get_ticks_msec() - krit_ms < 60 else 1.0)
	_stellen(s, w_neig[s] + w_kraft[s])


## vom Hackenden weg (gegenüber der Kerbe)
func _weg(i: int) -> Vector3:
	var g: float = kerben.get(i, 0.0)
	if g <= 0.0:
		return Vector3.RIGHT.rotated(Vector3.UP, main.t_rot[i])
	var a := (g - 0.02) / 0.46 * TAU - PI
	return -Vector3(cos(a), 0, sin(a)).rotated(Vector3.UP, main.t_rot[i])


## unter 30 % Leben neigt sich der Stamm langsam (bis 2 Grad)
func neigung(i: int) -> float:
	var f: float = main.t_hp[i] / maxf(1.0, main.tree_max_hp(i))
	return clampf(1.0 - f / 0.3, 0.0, 1.0) * 0.035


func _wackeln(delta: float) -> void:
	for s in w_baum.size():
		if w_baum[s] < 0:
			continue
		w_t[s] += delta
		var t := maxf(0.0, w_t[s])
		if t >= W_DAUER or main.t_state[w_baum[s]] != 0:
			if main.t_state[w_baum[s]] == 0:
				_stellen(s, w_neig[s])
			w_baum[s] = -1
			continue
		_stellen(s, w_neig[s] + w_kraft[s] * exp(-t * 7.5) * cos(t * 30.0))


func _stellen(s: int, winkel: float) -> void:
	var i := w_baum[s]
	var key: Vector2i = main._chunk_of(i)
	if not main.chunk_vis.has(key):
		return
	var ck: Dictionary = main.chunk_vis[key]
	var form: Array = main._baum(i)
	var p: Vector3 = main.tree_pos(i)
	var b := Basis(w_achse[s], winkel)
	for k in W_TEILE:
		var x := w_basis[s * W_TEILE + k]
		(ck.mm[form[k * 2]] as MultiMesh).set_instance_transform(ck.platz[i][k], Transform3D(b * x.basis, p + b * (x.origin - p)))


# ================================================================ Der Baum fällt

const FALL_N := 10
const STILLE := [0.05, 0.1, 0.34]  # Update 158: so lange passiert nach dem letzten Schlag gar nichts (klein, mittel, dick), steckt in main.FALL_ZEIT
const FA := preload("res://fallart.gd")  # Update 223: jede Baumsorte fällt auf ihre Art
var faelle: Array = []      # Vorrat: {n, teile, mats, scheibe, an, ...}
var fall_i := 0
var rumms_ms := 0


## main.fell_tree, BEVOR der Stumpf gesetzt wird: der stehende Baum wird genau so übernommen, wie er aussieht.
func faellen(i: int, dir: Vector3) -> void:
	if headless or main.local_player == null:
		return
	var tp: Vector3 = main.tree_pos(i)
	var key: Vector2i = main._chunk_of(i)
	var ab: float = main.local_player.global_position.distance_to(tp)
	if ab > main.vis_r or not main.chunk_vis.has(key):
		kerben.erase(i)
		return
	var s := w_baum.find(i)
	if s >= 0:
		w_baum[s] = -1
	kerbe_setzen(i)
	main._set_tree_visual(i)
	if faelle.size() < FALL_N:
		faelle.append(_fall_neu())
	var e: Dictionary = faelle[fall_i % faelle.size()]
	for f in faelle:
		if not f.an:
			e = f
			break
	fall_i += 1
	var r: float = main.tree_r(i)
	var h: float = main.tree_h(i)
	var sh := minf(0.9, h * 0.12)  # Stumpfhöhe wie in main._tree_xf
	var angel := tp + dir * r * 0.95 + Vector3(0, sh, 0)
	var teile: Array = main.tree_teile(i)
	for k in W_TEILE:
		if k >= e.teile.size():
			e.teile.append(_teil_neu(e.n))
		var mi: MultiMeshInstance3D = e.teile[k]
		var x: Transform3D = teile[k][1]
		var cd: Color = teile[k][3]
		if k == 0:
			cd.b = 1.0  # Kerbe ganz durch
		mi.multimesh.mesh = main.baum_mesh[teile[k][0]]
		mi.multimesh.set_instance_transform(0, Transform3D(x.basis, x.origin - angel))
		mi.multimesh.set_instance_color(0, teile[k][2])
		mi.multimesh.set_instance_custom_data(0, cd)
		mi.material_override = _fall_mat(e, main.bark_shader if k == 0 else main.leaf_shader, x, sh)
	var cols: Array = main._tree_colors(i)
	e.scheibe.scale = Vector3(r * 0.93, 1.0, r * 0.93)
	e.scheibe.position = tp + Vector3(0, sh + 0.01, 0) - angel
	(e.scheibe.material_override as StandardMaterial3D).albedo_color = _innen(i, cols[0]).darkened(0.12)
	e.n.transform = Transform3D(Basis(), angel)
	e.n.visible = true
	e.achse = Vector3.UP.cross(dir).normalized() if absf(dir.y) < 0.9 else Vector3.RIGHT
	e.a0 = neigung(i)
	var krone := r * 3.2 + 1.2
	e.a1 = PI * 0.5 - atan((krone * 0.42 - sh) / h)  # Krone drückt sich in den Boden, der Stamm liegt fast flach
	e.angel = angel
	e.dir = dir
	e.r = r
	e.h = h
	e.dick = int(main.t_size[i])
	e.c0 = cols[0]
	e.c1 = cols[1]
	e.innen = _innen(i, cols[0])
	e.T = main.fall_time(i)
	e.t = 0.0
	e.baum = i
	e.stur = i == main.stur.baum
	e.weise = "gerade" if e.stur or main.hs.ms.faellt_langsam(i) else FA.art(main.t_zone[i])[0]
	e.zone = int(main.t_zone[i])
	e.atem = main.funktionen != null and main.funktionen.stimmung.atem.haelt(i)  # Update 223: der Wald hält die Luft an
	e.still = 0.0 if e.stur else (main.funktionen.stimmung.atem.STILL if e.atem else STILLE[e.dick])
	e.laut = ab <= 45.0
	e.ton = _dick_ton(i)
	e.unten = false
	e.an = true
	kerben.erase(i)
	if e.atem:
		main.funktionen.stimmung.atem.los(i, ab)
	elif e.dick == 2 and ab < 14.0:
		ton.stille_t = STILLE[2]


## nach der Stille: Fasern reißen, er ächzt, die Krone rauscht
func _bricht(e: Dictionary) -> void:
	e.still = -1.0
	if not e.laut:
		return
	var hoehe: float = e.ton
	splitter(e.angel, e.dir * -1.0, e.c0, e.innen, e.dick > 0)
	ton.spiel("hk_krach_%d" % (randi() % 2), e.angel, 1.0 if e.dick > 0 else -5.0, hoehe * randf_range(0.95, 1.08))
	if e.dick > 0:
		ton.spiel("hk_aechz_%d" % (randi() % 2), e.angel + Vector3(0, e.h * 0.4, 0), -4.0, hoehe * randf_range(0.85, 0.95))
	if not e.stur:
		ton.spiel("hk_sturz", e.angel + e.dir * e.h * 0.4 + Vector3(0, e.h * 0.4, 0), -9.0 + 2.0 * e.dick, 1.0)
		_sortenklang(FA.art(e.zone)[1], e.angel + Vector3(0, e.h * 0.5, 0), e)


## Update 223: der eigene Klang der Baumsorte, dicke Bäume tiefer und lauter
func _sortenklang(name: String, wo: Vector3, e: Dictionary) -> void:
	if name != "" and main.sfx.has(name):
		ton.spiel(name, wo, -8.0 + 3.5 * e.dick, float(FA.art(e.zone)[3]) * lerpf(1.0, e.ton, 0.6) * randf_range(0.95, 1.05))


## sturbaum.gd: sein Gesicht hängt am fallenden Stamm
func fall_von(i: int) -> Dictionary:
	for e in faelle:
		if e.an and e.baum == i:
			return e
	return {}


## dicke Bäume klingen tiefer
func _dick_ton(i: int) -> float:
	return clampf(1.22 - 0.24 * main.tree_r(i), 0.68, 1.15)


func _fall_neu() -> Dictionary:
	var n := Node3D.new()
	n.visible = false
	main.add_child(n)
	var sch := MeshInstance3D.new()  # Schnittfläche am unteren Ende
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	cm.radial_segments = 10
	cm.rings = 1
	sch.mesh = cm
	sch.material_override = main._mat(Color.WHITE)
	n.add_child(sch)
	return {"n": n, "teile": [], "mats": {}, "scheibe": sch, "an": false, "t": 0.0, "ab": 0.0, "baum": -1}


func _teil_neu(n: Node3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.instance_count = 1
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	n.add_child(mi)
	return mi


## gleiche Rinde/Blätter wie stehend: das Muster hängt am Stamm (uniform ruhe) statt beim Kippen durchzurutschen
func _fall_mat(e: Dictionary, quelle: Material, x: Transform3D, sh: float) -> Material:
	var id := quelle.get_instance_id()
	if not e.mats.has(id):
		e.mats[id] = quelle.duplicate()
	var m = e.mats[id]
	if m is ShaderMaterial:
		m.set_shader_parameter("faellt", true)
		m.set_shader_parameter("ruhe", x)
		m.set_shader_parameter("schnitt", sh)
		m.set_shader_parameter("riss", Vector3.ZERO)  # vom Meisterschlag davor
		for name in ["tint", "tag"]:  # Jahreszeit, Tageslicht
			var wert = quelle.get_shader_parameter(name)
			if wert != null:
				m.set_shader_parameter(name, wert)
	return m


func _fallen(delta: float) -> void:
	for e in faelle:
		if not e.an:
			continue
		e.t += delta
		if e.still >= 0.0:
			if e.t < e.still:
				e.n.basis = Basis(e.achse, e.a0 + (0.003 * sin(e.t * 47.0) * smoothstep(0.4, 1.0, e.t / e.still) if e.atem else 0.0))
				continue
			e.ab = e.still
			_bricht(e)
		var u: float = (e.t - e.ab) / (e.T - e.ab)
		var w: float
		var schmal := 1.0
		if e.stur and u < 1.0:
			w = main.stur.fallwinkel(u, e.a1)
		elif u < 1.0:
			w = FA.winkel(e.weise, u, e.a0, e.a1) + (sin(e.t * 60.0) * 0.004 * (u / 0.25) if u < 0.25 else 0.0)
		else:
			var k: float = e.t - e.T
			if not e.unten:
				e.unten = true
				aufprall(e.angel, e.dir, e.h, e.r, e.dick, e.c1, 0.0 if e.stur else float(FA.art(e.zone)[4]))
				if e.laut and not e.stur:
					_sortenklang(FA.art(e.zone)[2], e.angel + e.dir * e.h * 0.6, e)
			w = e.a1 - FA.feder(e.weise, k, e.dick)
			var liegt: float = 1.5 if e.stur else FA.liegt(e.weise)
			if k > liegt:
				var q := (k - liegt) / 0.16
				if q >= 1.0:
					e.an = false
					e.n.visible = false
					continue
				if q * 0.16 <= delta:
					splitter(e.angel + e.dir * e.h * 0.35 + Vector3(0, 0.4, 0), Vector3.UP, e.c0, e.innen, e.dick > 0)
				schmal = 1.0 - q
		var d := Vector2.ZERO if e.stur else FA.drall(e.weise, u if u < 1.0 else 1.0 + e.t - e.T)  # dreht sich um den eigenen Stamm, schwankt zur Seite
		var mitte: Vector3 = -e.dir * e.r * 0.95
		var lage := Basis(e.dir, d.y) * Basis(e.achse, w)
		var rund := Basis(Vector3.UP, d.x)
		e.n.transform = Transform3D(lage * rund * Basis.from_scale(Vector3(schmal, 1.0, schmal)), e.angel + lage * (mitte - rund * mitte))


## Aufschlag: Staub entlang des Stamms, Laub, Rumms, Bodenbeben. Kleine Bäume klein, dicke groß.
func aufprall(von: Vector3, dir: Vector3, h: float, r: float, dick: int, laubfarbe: Color, lauter := 0.0) -> void:
	if headless or main.local_player == null:
		return
	var mitte := main._flat(von) + dir * h * 0.6 as Vector3
	var ab: float = main.local_player.global_position.distance_to(mitte)
	var g := clampf((r - 0.25) / 1.6, 0.0, 1.0)
	_beben(mitte, dick, g)  # trägt weiter als Staub und Laub
	if ab > 60.0:
		return
	var erde := Color(0.78, 0.68, 0.53)
	for k in (1 if dick == 0 else 2):
		var p := _puste("staub", von + dir * h * (0.75 if k == 0 else 0.3) + Vector3(0, 0.15 - von.y, 0), erde, Vector3(0, 0.25, 0))
		p.emission_box_extents = Vector3(absf(dir.x), 0.0, absf(dir.z)) * h * 0.22 + Vector3(r, 0.05, r)
		p.scale_amount_min = 0.9 + 0.8 * g
		p.scale_amount_max = 1.7 + 2.0 * g
	laub(von + dir * h * 0.95 + Vector3(0, 0.8 - von.y, 0), laubfarbe, r * 2.4 + 0.8)
	var ms := Time.get_ticks_msec()
	var leiser := -7.0 if ms - rumms_ms < 160 else 0.0  # Domino: viele auf einmal bleiben angenehm
	rumms_ms = ms
	var stufe := 0 if r < 0.5 else (1 if r < 1.15 else 2)
	ton.spiel("hk_rumms_%d" % stufe, von + dir * h * 0.5, [-5.0, -1.0, 2.0][stufe] + leiser + lauter, randf_range(0.94, 1.06))
	if dick == 2:  # Update 158: der Boden bebt nach, Erde spritzt, die Nachbarn zittern
		_puste("rinde_gross", von + dir * h * 0.8 + Vector3(0, 0.2 - von.y, 0), Color(0.36, 0.26, 0.17), Vector3.UP)
		if ab < 16.0:
			main.local_player.stoss(2.2 * (1.0 - ab / 20.0))
		var n := 0
		for j in main._trees_near(mitte, 7.0):
			if n < 5 and j != eigen_baum:
				n += 1
				federn(j)


## Runde 212: [Stärke, Reichweite in m]. Kleine Bäume nur leicht, je dicker der Baum, desto kräftiger und weiter (g = Dicke 0..1)
static func bebt(dick: int, g: float) -> Array:
	return [[0.1 + 0.1 * g, 22.0], [0.22 + 0.3 * g, 30.0 + 14.0 * g], [0.8 + 1.1 * g, 45.0 + 45.0 * g]][dick]


## Der Boden bebt nach Größe und Entfernung, richtig dicke Bäume rollen zweimal nach. Der Schalter "Kamera wackelt" sitzt in _shake_near
func _beben(wo: Vector3, dick: int, g: float) -> void:
	var b := bebt(dick, g)
	main._shake_near(wo, b[0], b[1])
	if dick == 2:
		var tw := create_tween()
		for e in [[0.38, 0.55], [0.42, 0.3]]:
			tw.tween_interval(e[0])
			tw.tween_callback(func(): main._shake_near(wo, b[0] * e[1], b[1]))


# ================================================================ Zahlen (Vorrat statt neuer Knoten)

const Z_N := 26
var z_l: Array[Label3D] = []
var z_t := PackedFloat32Array()
var z_pos := PackedVector3Array()
var z_i := 0


func zahl(pos: Vector3, text: String, c: Color, size: int) -> void:
	if headless or main.hs.ms.laeufe.has(main._my_id()):  # keine Zahlen mitten im Meisterschlag
		return
	if z_l.size() < Z_N:
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.outline_size = 14
		if main.font_bold:  # Runde 211: hier stand die Schrift vom Rechner statt die vom Spiel
			l.font = main.font_bold
		main.add_child(l)
		z_l.append(l)
		z_t.append(0.0)
		z_pos.append(Vector3.ZERO)
		z_i = z_l.size() - 1
	else:
		z_i = (z_i + 1) % Z_N
	var l := z_l[z_i]
	l.text = text
	l.font_size = size
	l.modulate = c
	l.outline_modulate = Color(c.r * 0.16, c.g * 0.1, c.b * 0.08)
	l.scale = Vector3.ONE * 0.3
	l.visible = true
	z_t[z_i] = 0.0
	var lp: Node3D = main.local_player
	if lp and lp.first_person and Vector2(pos.x - lp.global_position.x, pos.z - lp.global_position.z).length() < 0.6:
		pos = lp.cam.global_transform * Vector3(0, 0.35, -3.2)  # über dem eigenen Kopf sieht man in der Ich-Sicht nichts
	z_pos[z_i] = pos + Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.25, 0.25))
	l.global_position = z_pos[z_i]


func _zahlen(delta: float) -> void:
	var cam := main.get_viewport().get_camera_3d()
	if cam == null:
		return
	for i in z_l.size():
		var l := z_l[i]
		if not l.visible:
			continue
		z_t[i] += delta
		var t := z_t[i]
		if t > 1.1:
			l.visible = false
			continue
		var s := lerpf(0.3, 1.18, t / 0.07) if t < 0.07 else lerpf(1.18, 1.0, minf(1.0, (t - 0.07) / 0.1))
		l.scale = Vector3.ONE * s * clampf(cam.global_position.distance_to(z_pos[i]) / 4.5, 0.3, 1.0)  # nah vor der Nase nicht riesig
		l.global_position = z_pos[i] + Vector3(0, 1.5 * (1.0 - pow(1.0 - t / 1.1, 2.2)), 0)
		var a := clampf((1.1 - t) / 0.4, 0.0, 1.0)
		l.modulate.a = a
		l.outline_modulate.a = a


# ================================================================ Ring am Kombo-Punkt

const KOMBO_FARBE := [Color(1, 0.86, 0.2), Color(1, 0.66, 0.15), Color(1, 0.42, 0.18), Color(1, 0.3, 0.55)]
const R_N := 3
var r_n: Array[MeshInstance3D] = []
var r_t := PackedFloat32Array()
var r_gr := PackedFloat32Array()
var r_i := 0


func _ringe_bauen() -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	tm.rings = 20
	tm.ring_segments = 5
	for i in R_N:
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = true
		m.render_priority = 11
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		main.add_child(mi)
		r_n.append(mi)
		r_t.append(0.0)
		r_gr.append(1.0)


var stufe_c := 0
var glut_c: StandardMaterial3D


## Update 219: die Combo ist eine Stufe höher (oder vorbei): die Axt bekommt die Farbe der Stufe, dazu ein heller Klang
func combo_stufe(s: int, hoch: bool) -> void:
	if headless or main.local_player == null:
		return
	if hoch:
		main.play_sfx("klingel", null, -7.0, 0.9 + 0.15 * mini(s, 4))
		main.local_player.stoss(0.5)
	if s == stufe_c and not hoch:
		return
	stufe_c = s
	if glut_c == null:
		glut_c = StandardMaterial3D.new()
		glut_c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glut_c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glut_c.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glut_c.albedo_color = Color(KOMBO_FARBE[mini(s, 3)], 0.1 + 0.07 * mini(s, 3))
	var p = main.local_player
	for a in [p.sammel, p.vsammel] + p.tools + p.view_tools:
		if a and (a.material_overlay == null or a.material_overlay == glut_c):   # Glutaxt und Glanz behalten ihren eigenen Schein
			a.material_overlay = glut_c if s > 0 else null


func ring(pos: Vector3, aus: Vector3, c: Color, gross: float) -> void:
	if headless:
		return
	r_i = (r_i + 1) % R_N
	var mi := r_n[r_i]
	mi.global_transform = Transform3D(Basis(Vector3.UP.cross(aus).normalized(), aus, Vector3.UP), pos)
	(mi.material_override as StandardMaterial3D).albedo_color = c
	mi.visible = true
	r_t[r_i] = 0.0
	var cam := main.get_viewport().get_camera_3d()
	r_gr[r_i] = gross * (clampf(cam.global_position.distance_to(pos) / 4.5, 0.4, 1.0) if cam else 1.0)


func _ringe(delta: float) -> void:
	for i in r_n.size():
		if not r_n[i].visible:
			continue
		r_t[i] += delta / 0.26
		var t := r_t[i]
		if t >= 1.0:
			r_n[i].visible = false
			continue
		r_n[i].scale = Vector3.ONE * lerpf(0.16, 0.62,  1.0 - pow(1.0 - t, 3.0)) * r_gr[i]
		(r_n[i].material_override as StandardMaterial3D).albedo_color.a = 1.0 - t * t


# ================================================================ Aufheben: Stamm fliegt in den Rucksack

const F_MAX := 14
var f_n: Array[Node3D] = []
var f_t := PackedFloat32Array()
var f_von := PackedVector3Array()
var f_gr := PackedVector3Array()
var f_wer: Array[Node3D] = []
var auf_n := 0
var auf_ms := 0


## main.remove_drop: true = der Knoten gehört jetzt mir (wird nach dem Flug gelöscht)
func einsammeln(n: Node3D) -> bool:
	if headless or f_n.size() >= F_MAX:
		return false
	var wer: Node3D = null
	var bd: float = main.magnet_r() + 4.0
	for p in main.players_node.get_children():
		var d: float = p.global_position.distance_to(n.global_position)
		if d < bd:
			bd = d
			wer = p
	if wer == null:
		return false
	for tw in n.get_meta("tw", []):  # Plumps-Animation anhalten
		if tw is Tween and tw.is_valid():
			tw.kill()
	f_n.append(n)
	f_t.append(0.0)
	f_von.append(n.global_position)
	f_gr.append(n.scale)
	f_wer.append(wer)
	return true


func _fluege(delta: float) -> void:
	for i in range(f_n.size() - 1, -1, -1):
		var n = f_n[i]  # ohne Typ: Mitspieler kann mitten im Flug gehen
		var wer = f_wer[i]
		f_t[i] += delta / 0.24
		var t := f_t[i]
		if t >= 1.0 or not is_instance_valid(n) or not is_instance_valid(wer):
			if is_instance_valid(n):
				n.queue_free()
			if is_instance_valid(wer):
				_angekommen(wer)
			f_n.remove_at(i)
			f_t.remove_at(i)
			f_von.remove_at(i)
			f_gr.remove_at(i)
			f_wer.remove_at(i)
			continue
		var ich: bool = wer == main.local_player and wer.first_person  # Ich-Sicht: flach zur Hüfte, nie durch die Linse
		var ziel: Vector3 = wer.global_position + Vector3(0, 0.35 if ich else 1.15, 0) + Basis(Vector3.UP, wer.yaw) * (Vector3(0.45, 0, -0.1) if ich else Vector3(0, 0, 0.45))
		n.global_position = f_von[i].lerp(ziel, t * t) + Vector3(0, sin(PI * t) * (0.15 if ich else 1.0), 0)
		n.rotation.z += delta * 14.0
		n.scale = f_gr[i] * lerpf(1.0, 0.2 if ich else 0.45, t if ich else t * t)


func _angekommen(wer: Node3D) -> void:
	wer.ruck_t = 1.0
	if wer != main.local_player:
		return
	var ms := Time.get_ticks_msec()
	auf_n = auf_n + 1 if ms - auf_ms < 900 else 0
	if ms - auf_ms < 60 and auf_n > 0:
		return
	auf_ms = ms
	main.play_sfx("hk_auf", null, -5.0 - minf(6.0, auf_n * 0.4), main.COIN_SCALE[auf_n % main.COIN_SCALE.size()])  # Tonleiter, bleibt angenehm


# ================================================================ Prüfen (main._selftest)

func selbsttest() -> Array:
	var f := []
	if KL.HOLZ_VON.size() != main.ZONES.size() or TON.BETT.size() != main.ZONES.size():
		f.append("hacken: Zonen-Tabellen %d %d %d" % [KL.HOLZ_VON.size(), TON.BETT.size(), main.ZONES.size()])
	if TON.KLASSE.size() != main.TOOL_TIERS.size():
		f.append("hacken: Axt-Klassen")
	var gebacken: Dictionary = preload("res://klaenge/liste.gd").LISTE
	for a in KL.HOLZ.size():  # Update 217
		if int(gebacken.get("pf_%d" % a, 0)) < 5:
			f.append("hacken: kein perfekter Treffer für Holzart %d" % a)
	var probe := TON.new()  # ohne Bild gibt es ton nicht
	probe.main = main
	if probe.leiter(3, 8) > 1.4 or probe.leiter(4, 8) < 1.9 or probe.leiter(4, 0) != 1.0:
		f.append("hacken: Leiter")
	if TON.saege_laut(true, true, true, 0.0) != [-60.0, -60.0, -11.0] or TON.saege_laut(false, false, false, 0.0).max() > -60.0 or not (TON.saege_dreh(0.0) < 0.85 and TON.saege_dreh(1.0) > 1.05):
		f.append("hacken: Kettensäge")
	probe.free()
	var wald := preload("res://waldmusik.gd").new()
	wald.main = main
	add_child(wald)
	f.append_array(wald.selbsttest())
	wald.queue_free()
	var klang := {}
	for z in range(1, main.ZONES.size()):  # Update 158: jedes Holz klingt anders
		var k := "%d %.2f" % [KL.HOLZ_VON[z], KL.TON_VON[z]]
		if klang.has(k) or KL.HOLZ_VON[z] >= KL.HOLZ.size():
			f.append("hacken: Zone %d klingt wie %s" % [z, str(klang.get(k))])
		klang[k] = z
	if not (bebt(0, 1.0)[0] < bebt(1, 0.0)[0] and bebt(1, 1.0)[0] < bebt(2, 0.0)[0] and bebt(2, 1.0)[1] > bebt(2, 0.0)[1]):
		f.append("hacken: Beben passt nicht zur Größe")
	f.append_array(FA.selbsttest(main))
	# _tree_near schaut nur in die Nähe: es muss dasselbe finden wie die Suche über alle Bäume
	for k in 9:
		var b := randi() % int(main.t_pos.size())
		var wo: Vector3 = main.tree_pos(b) + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
		var weit: float = [0.2, 1.0, 5.0][k % 3]
		var q := Vector2(wo.x, wo.z)
		var alle: Array = range(main.t_pos.size()).filter(func(j): return main.t_state[j] == 0 and q.distance_to(main.t_pos[j]) < weit + main.tree_r(j))
		var offen: Array = alle.filter(func(j): return not main._tz_locked(j))
		if alle.is_empty() == main._tree_near(wo, weit) or offen.size() != main._trees_near(wo, weit).size():
			f.append("hacken: _tree_near übersieht einen Baum bei %s" % wo)
	if KL.messen("") > 0:
		f.append("hacken: Klang zu laut, zu leise oder knackst")
	var i := 0
	main.t_hp[i] = main.tree_max_hp(i) * 0.15
	if neigung(i) < 0.015 or neigung(i) > 0.035:
		f.append("hacken: Neigung")
	main.t_hp[i] = main.tree_max_hp(i)
	if neigung(i) != 0.0:
		f.append("hacken: Neigung bei vollem Leben")
	kerben[i] = 0.02 + 0.46 * 0.25
	if absf(_weg(i).length() - 1.0) > 0.01:
		f.append("hacken: Kerbe")
	kerben.erase(i)
	# Schlag-Pose: am Treffer im Holz, kurz davor ausgeholt, losgelassen in Ruhe
	var P := preload("res://player.gd")
	if P.pose(0.0, true, 0.1) > -0.9 or P.pose(0.8, true, 0.1) < 0.9 or absf(P.pose(1.0, false, 0.1)) > 0.05 or P.pose(0.999, true, 0.1) > -0.4:
		f.append("hacken: Schlag-Pose")
	return f
