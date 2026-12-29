extends "res://kullertal.gd"
## Runde 219: Bad Schnarch, der Kurort für gestresste Tiere. Im Wald steht ein Koffer, so hoch wie ein Haus, und hinten im Koffer ist Urlaub:
## ein Nilpferd im Whirlpool, das Faultier-Rennen über drei Tage, die Eule, die alles weiß, die Flamingo-Turnstunde, die Kissenschlacht im Baumhaus,
## der Handtuch-Krieg am Pool und der Bauchplatscher-Wettbewerb. Zweiter Eingang: die Tür im Badehaus im Camp.
## Gebaut wird wie im Kullertal nur, solange man dort ist. Stand: prog.fern.kurbad {e: entdeckt}, prog.kur {siehe die Spiele}

const MODELLE := preload("res://kurmodelle.gd")
const TIER := preload("res://tierfigur.gd")
const MITTE := Vector3(-4200, 0, 5200)
const KUR := ["nilpferd", "faulrennen", "besserwisser", "turnstunde", "kissenkampf", "handtuch", "platscher"]
const KOFFER := ["Bitte nicht zumachen. Da ist noch jemand drin.", "Handgepäck. Für einen Riesen.", "Drinnen: Sonne, Pool und ein sehr strenges Nilpferd.", "Zoll? Welcher Zoll? Das ist alles Sand für den Eigenbedarf."]
const KELLNER := ["Einmal Wasser mit Wasser. Bitte sehr.", "Der Herr an Liege sieben hat schon wieder die Speisekarte gegessen.", "Trinkgeld nehme ich in Fisch.", "Hier riecht es nach Arbeit. Ach, das bist du.", "Nicht rennen am Pool! Ich darf das, ich bin im Dienst.", "Das Faultier hat gestern bestellt. Ich bringe es ihm morgen.", "Schönen Bart haben Sie. Ist der echt oder Notwehr?"]

var deckel: Node3D
var kellner: Node3D
var kellner_f := {}
var kellner_t := 5.0
var von_camp := false


func _init() -> void:
	glb = "res://models/kuller216.glb"
	_fern("kurbad", 2, 5.0, "Bad Schnarch", "Lumi: Riechst du das? Sonnencreme, mitten im Wald! Und da vorne steht ein Koffer, so groß wie ein Haus.")
	eigen_bild = "sz_kurbad"


## Auch vor dem Koffer ist frei, damit man ihn vom Weg aus sieht
func ort_da() -> bool:
	var alt := gerodet
	var da := super()
	if da and gerodet != alt and multiplayer.is_server():
		fk._roden(node, AABB(Vector3(-3.6, 0, -11.0), Vector3(7.2, 5.0, 7.0)))
	return da


func mitte() -> Vector3:
	return MITTE


func spiele() -> Array:
	return KUR


func frei_weit() -> bool:
	return false


# ---------------------------------------------------------------- Der Koffer im Wald

func aufbau() -> void:
	_koffer(drin, Vector3.ZERO, tr("BAD SCHNARCH\nKurort für\ngestresste Tiere"))
	fk.kollision(drin, [[Vector3(0.4, 5.4, 2.8), Vector3(-2.05, 2.7, 0.2)], [Vector3(0.4, 5.4, 2.8), Vector3(2.05, 2.7, 0.2)], [Vector3(4.4, 5.4, 0.4), Vector3(0, 2.7, 1.5)]])


func _koffer(eltern: Node3D, p: Vector3, text: String) -> void:
	stueck("k_koffer", p, eltern)
	var d := gelenk(p + Vector3(-2.2, 0, -1.1), eltern)
	d.rotation.y = 1.95
	stueck("k_deckel", Vector3.ZERO, d)
	var l: Label3D = fk.schild(d, text, Vector3(2.1, 2.7, -0.31), 62, Color(0.75, 0.2, 0.15))
	l.rotation.z = -0.04
	if eltern == drin:
		deckel = d


func bild(delta: float) -> void:
	deckel.rotation.y = 1.95 + 0.06 * sin(uhr * 0.9)
	spruch_t -= delta
	if spruch_t <= 0.0 and ich_hier().length() < 11.0:
		spruch_t = randf_range(12.0, 20.0)
		sagen(tr(KOFFER.pick_random()), Vector3(0, 5.0, -1.6), 4.5)


func target(_p: Vector3) -> Array:
	var lp = main.local_player
	if tal and lp and lp.global_position.distance_to(MITTE + FASS) < 6.0:
		return ["heim"] if fk.schaut(MITTE + FASS + Vector3(0, 1.6, -1.2), 5.4, 0.7) else []
	return ["fass"] if drin and fk.schaut(wo(Vector3(0, 1.8, 0.4)), 5.0, 0.75) else []


func prompt(t: Array) -> String:
	return "[E] In den Koffer steigen" if t[0] == "fass" else "[E] Koffer packen und heim"


@rpc("authority", "call_local", "reliable")
func rein() -> void:
	if tal and innen(main.local_player.global_position):
		return
	von_camp = main._dist_c(main._flat(main.local_player.global_position)) < 80.0
	main.play_sfx("klack", null, -2.0, 0.7)
	main._fade(func():
		_errichten()
		main.teleport_to(MITTE + ANKUNFT + Vector3(randf_range(-2.0, 2.0), 0, 0))
		main.local_player.yaw = 0.0
		main.play_sfx("platsch", null, -4.0)
		main.show_banner("BAD SCHNARCH", "Baden, turnen, Kissen werfen. Bitte leise entspannen."))


func heim() -> void:
	fk.feld.lass(fk.feld.wer)
	main.play_sfx("klack", null, -2.0, 0.7)
	main._fade(func():
		var bad: Node3D = fk.get_node("Badehaus").node if fk.has_node("Badehaus") else null
		if von_camp and bad and bad.visible:
			main.teleport_to(bad.global_transform * Vector3(0, 0, -3.8))
		else:
			main.teleport_to(wo(Vector3(0, 0, -5.0)) if node.visible else main.SPAWN)
		main.play_sfx("tuer", null, -2.0))


# ---------------------------------------------------------------- Das Tal

## Modelle mit k_ kommen aus kurmodelle.gd
func stueck(name_: String, pos: Vector3, eltern: Node3D, gr := 1.0, ry := 0.0) -> MeshInstance3D:
	if not name_.begins_with("k_"):
		return super(name_, pos, eltern, gr, ry)
	var mi := MeshInstance3D.new()
	mi.mesh = MODELLE.netz(name_)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.rotation.y = ry
	mi.scale = Vector3.ONE * gr
	if mi.mesh.get_aabb().size.length() * gr < 1.9:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 60.0
	eltern.add_child(mi)
	return mi


func _fest() -> void:
	fk.kollision(tal, [[Vector3(4.8, 5.4, 0.6), FASS + Vector3(0, 2.7, 1.5)], [Vector3(0.5, 5.4, 2.8), FASS + Vector3(-2.05, 2.7, 0.2)], [Vector3(0.5, 5.4, 2.8), FASS + Vector3(2.05, 2.7, 0.2)]])


## Höhe der Wiese: der Platz ist flach, im Norden (-Z) fällt sie ins Meer, sonst liegen Hügel herum
static func hoehe(p: Vector2) -> float:
	var r := p.length()
	var h := smoothstep(44.0, 95.0, r) * (11.0 + 7.0 * sin(p.x * 0.05 + 1.0) * cos(p.y * 0.043) + 2.5 * sin(p.x * 0.13 + p.y * 0.11))
	return lerpf(h, -5.0, smoothstep(43.0, 62.0, -p.y))


func _landschaft() -> void:
	const FELD := 7.0
	const N := 34
	var ab_ := Vector2(-115.5, -115.5)
	var gras: Array = ["8cc152", "7fb648", "98c95c", "74ab42"].map(func(c): return f(c))
	var sand: Array = ["f2dda6", "ecd394"].map(func(c): return f(c))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for j in N - 1:
		for i in N - 1:
			var v := []
			for e in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var p := ab_ + Vector2(i + e[0], j + e[1]) * FELD
				v.append(Vector3(p.x, hoehe(p) - 0.03, p.y))
			for t in [[0, 1, 2], [0, 2, 3]]:
				var n := Plane(v[t[0]], v[t[1]], v[t[2]]).normal
				var m: Vector3 = (v[t[0]] + v[t[1]] + v[t[2]]) / 3.0
				var c: Color = sand[rng.randi() % 2] if m.z < -36.0 and m.y < 1.5 else gras[rng.randi() % 4]
				for z in t:
					st.set_color(c)
					st.set_normal(n)
					st.add_vertex(v[z])
	_netz(st.commit(), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	st = SurfaceTool.new()   # das Meer
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var meer: Array = ["2fa9bd", "35b3c6", "2a9db3"].map(func(c): return f(c))
	for j in 9:
		for i in 14:
			var o := Vector3(-280 + i * 40, -1.4, -390 + j * 40)
			for e in [[0, 0], [40, 0], [40, 40], [0, 0], [40, 40], [0, 40]]:
				st.set_color(meer[(i * 5 + j * 3) % 3])
				st.set_normal(Vector3.UP)
				st.add_vertex(o + Vector3(e[0], 0, e[1]))
	_netz(st.commit(), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stueck("k_fliesen", Vector3(0, 0.015, 2), tal).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_koffer(tal, FASS, tr("HEIM\nin den Wald.\nBitte Handtuch\nmitnehmen."))
	var hecke := []
	for i in 58:
		var w := i * TAU / 58.0
		var p := Vector3(cos(w), 0, sin(w)) * (RAND + 1.6)
		if p.distance_to(FASS) > 5.5:
			hecke.append(Transform3D(Basis(Vector3.UP, i * 1.9).scaled(Vector3.ONE * (1.5 + 0.3 * sin(i * 2.7))), p))
	for q in [[-6, 16], [6, 16], [-11, 5.5], [11, 5.5]]:   # Beete auf dem Platz
		for i in 5:
			var w: float = i * TAU / 5.0 + q[0]
			hecke.append(Transform3D(Basis(Vector3.UP, i * 1.9).scaled(Vector3.ONE * 0.75), Vector3(q[0] + cos(w) * 0.9, 0, q[1] + sin(w) * 0.9)))
	_viele("k_busch", hecke)
	var palmen := []
	for q in [[-7, 27], [7, 27], [-19, 24], [21, 25], [-33, 12], [34, 12], [-34, -20], [15, -33], [-15, -33], [-6, 16], [6, 16]]:
		palmen.append(Transform3D(Basis(Vector3.UP, q[0] * 1.3).scaled(Vector3.ONE * (1.0 + 0.012 * absi(q[0]))), Vector3(q[0], 0, q[1])))
	for v in 300:
		if palmen.size() >= 70:
			break
		var p := Vector3(rng.randf_range(-105, 105), 0, rng.randf_range(-52, 105))
		if Vector2(p.x, p.z).length() > RAND + 6.0:
			p.y = hoehe(Vector2(p.x, p.z)) - 0.9
			palmen.append(Transform3D(Basis(Vector3.UP, v * 2.4).scaled(Vector3.ONE * rng.randf_range(1.2, 2.0)), p))
	_viele("k_palme", palmen)
	for q in [[-4, 31], [4, 31], [-9, 21], [9, 21], [-19, 2], [19, 2], [-12, -9], [12, -9]]:
		stueck("k_lampe", Vector3(q[0], 0, q[1]), tal)
	kellner = TIER.neu(main, "pingu", tal)
	kellner_f = {"n": kellner}
	stueck("k_tablett", Vector3(0.36, 0.62, -0.25), kellner, 0.6)


func _viele(name_: String, wo_: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = MODELLE.netz(name_)
	mm.instance_count = wo_.size()
	for i in wo_.size():
		mm.set_instance_transform(i, wo_[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = main.zonen.blick_stoff
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tal.add_child(mmi)


## Der Kellner dreht seine Runde um die Rennbahn und serviert Frechheiten
func leben(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var w := t * 0.12
	var p := Vector3(cos(w) * 11.0, 0.02, 4.0 + sin(w) * 5.4)
	var lp: Vector3 = main.local_player.global_position
	var steht := kellner.global_position.distance_to(lp) < 2.2
	if not steht:
		kellner.rotation.y = atan2(sin(w) * 11.0, -cos(w) * 5.4)
		kellner.position = kellner.position.move_toward(p, delta * 4.0) if kellner.position.distance_to(p) < 12.0 else p
	if kellner.global_position.distance_to(lp) < 34.0:
		kellner.bewegen(delta, 0.0 if steht else 1.2, "")
	kellner_t -= delta
	if kellner_t <= 0.0 and kellner.global_position.distance_to(lp) < 9.0:
		kellner_t = randf_range(9.0, 15.0)
		fk.nilpferd.sagt(kellner_f, 1.3, tr(KELLNER.pick_random()), 4.5)


func karte_innen() -> Array:
	var a := [[MITTE, 42.0, Color(0.6, 0.78, 0.4)], [MITTE + Vector3(0, 0, 2), 27.0, Color(0.93, 0.84, 0.62)], [MITTE + fk.handtuch.ort, 7.0, Color(0.3, 0.75, 0.84)]]
	for n in KUR:
		a.append([MITTE + fk.get(n).ort, 3.0, Color(0.95, 0.4, 0.3)])
	a.append([MITTE + FASS, 3.0, Color(0.62, 0.33, 0.2)])
	return a


# ---------------------------------------------------------------- Prüfen

func probe() -> Array:
	var f_ := []
	if not innen(MITTE) or fk.wintertal.innen(MITTE) or fk.kullertal.innen(MITTE):
		f_.append("kurbad: das Tal liegt in einem anderen")
	for a in KUR:
		for c in KUR:
			if a < c and fk.get(a).ort.distance_to(fk.get(c).ort) < 5.0:
				f_.append("kurbad: %s steht in %s" % [a, c])
	for n in ["k_koffer", "k_deckel", "k_wanne", "k_baumhaus", "k_eule_kopf", "k_hippo_kopf", "k_an2_4"]:
		if MODELLE.netz(n).get_faces().size() < 60:
			f_.append("kurbad: Modell %s ist leer" % n)
	return f_


func bilder() -> Array:
	return [["kurbad_tor", Vector3(0.6, 0.3, -7.4), Vector3(0, 2.4, 0), 0.42, Callable(), 0.1]]


func posen() -> void:
	super()
	main.shot_posen = main.shot_posen.filter(func(q): return not q[0] in ["kullertal_platz", "kullertal_oben"])
	main.shot_posen.append(["kurbad_platz", func():
		await fuer_bild()
		main._pose(MITTE + Vector3(3, 0.2, 31), MITTE + Vector3(-1, 0, 0), 0.02)
		await get_tree().create_timer(1.0).timeout
		print("KURBAD Blick über den Platz: %d Zeichen-Aufrufe, %d Dreiecke" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])])
	main.shot_posen.append(["kurbad_oben", func():
		await fuer_bild()
		var c := Camera3D.new()
		main.add_child(c)
		get_tree().create_timer(2.5).timeout.connect(func():
			main.local_player.cam.make_current()
			c.queue_free())
		c.far = 900.0
		c.global_position = MITTE + Vector3(-18, 42, 48)
		c.look_at(MITTE + Vector3(2, 0, -4))
		c.make_current()
		await get_tree().create_timer(1.0).timeout])
