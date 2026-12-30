extends "res://zielmodul.gd"
## Runde 216: der Traum des Riesen. Der Riese in Zone 13 (spaet_riese.gd) schläft in seinem neuen Bett. Wer sich an sein Ohr lehnt, träumt mit:
## eine Wiese aus Wolken und Kissen, fünf Schafe, die über einen Zaun hüpfen und gezählt werden (springt man selbst drüber, zählt man mit),
## und hinten schnarcht ein Riese. Nur bist du das selbst. Der echte Riese ist im Traum winzig und kommt nicht an die Zehen. Fünfmal kitzeln,
## dann steht dein Riesen-Ich auf, und alle wachen auf. Gebaut wird erst, wenn man träumt (wie sockenland.gd), alles aus modelle216.gd.
## Der Host zählt Schafe und Kitzeln. Stand: main.prog.traum {n: gezählte Schafe, m: zu Ende geträumt}

const M := preload("res://modelle216.gd")
const LOOKS := preload("res://lookliste.gd")
const FIGUREN := preload("res://figuren.gd")
const TIEF := -3400.0
const START := Vector3(0, 0.3, 17.0)
const WEIT := 21.0                    # Halbmesser der Traumwiese
const OHR := Vector3(-6.6, 1.3, -7.2) # am Riesen, im Tal
const NEBEN := Vector3(-4.2, 0.3, -9.0)
const ZAUN := Vector3(-9.5, 0, 5.0)
const ZEHEN := Vector3(0, 0, -4.6)
const GROSS := 8.0
const KITZEL := 5
const SCHAFE := 5
const RUNDE := 14.0                   # so lange braucht ein Schaf für seine Runde
const LOHN := 4.0
const KISSEN := [Vector3(7.5, 0, 9.0), Vector3(11.5, 0, 3.0), Vector3(12.0, 0, -4.0), Vector3(-5.0, 0, 13.0), Vector3(-13.0, 0, -4.5)]
const FARBEN := [["c8b6f0", "b9a2ea", "f2c4de"], ["a9dcef", "8fcbe6", "f6e2a6"], ["f5bccb", "eda6bb", "cfe9b8"]]   # jede Nacht träumt er in anderen Farben
const KLEIN := ["Psst! Der Berg da schnarcht. Und ich komme nicht an die Zehen!", "Du bist so groß wie ich! Seltsam. Ich war doch immer groß.", "Kitzel du mal. Das hat mich letztes Mal auch geweckt.", "Kommt dir der Berg auch so bekannt vor?"]
const LACHT := ["Hihi!", "Hihihi! Nicht da!", "Hahaha! Aufhören!", "HOHOHO! Wer kitzelt mich?", "HAHAHA! Ist ja gut, ich steh auf!"]
const WACH := ["Ich habe geträumt, ich wäre klein. Und du warst ein Riese. Verrückt, oder?", "Schon wieder der Traum mit dem Berg, der aussieht wie du!", "Hast du auch von Schafen geträumt? Eins davon trug eine Axt."]

var innen_: Node3D
var gross: Dictionary = {}            # mein Riesen-Ich
var liegt := 1.0                      # 1 = liegt, 0 = steht
var steht_auf := false
var klein: Node3D
var blase_k: Label3D
var blase_g: Label3D
var blase_s: Label3D
var schafe: Array = []
var monde: Array = []
var wecker: Node3D
var kissen: Array = []
var uhr := 0.0
var plauder := 2.0
var wackel := 0.0
var schnarch := 1.0
var fern_alt := 0.0
var oben_alt := false
var drueben := 0.0                    # auf welcher Seite vom Zaun ich zuletzt war
var kitzel := 0                       # Host
var ruhe := {}                        # Host: Spieler -> ms
var auf_ms := -99999                  # Host


static func ort() -> Vector3:
	return Vector3(4000.0, 0, TIEF)


static func innen(p: Vector3) -> bool:
	return p.x > 3900.0 and absf(p.z - TIEF) < 100.0


func riese():
	return main.draussen.spaet.dinge.get(13)


func offen() -> bool:
	return int(main.unlocked_zone) >= 13 and riese() != null and riese().wach()


func st(k: String) -> int:
	return int(main.prog.get("traum", {}).get(k, 0))


static func boden(p: Vector2) -> float:
	var r := p.length()
	var ruhig := smoothstep(6.0, 11.0, r)
	return (0.55 * sin(p.x * 0.33) * cos(p.y * 0.29) + 0.35) * ruhig * smoothstep(WEIT + 1.0, WEIT - 5.0, r) if p.distance_to(Vector2(0, 17)) > 4.0 else 0.0


# ---------------------------------------------------------------- Bauen

func _stk(nm: String, p: Vector3, gr := 1.0, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = M.netz(nm)
	mi.material_override = stoff
	mi.position = p
	mi.scale = Vector3.ONE * gr
	mi.rotation.y = ry
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(eltern if eltern else innen_).add_child(mi)
	return mi


var stoff: ShaderMaterial

func _bauen_innen() -> void:
	innen_ = Node3D.new()
	innen_.name = "Riesentraum"
	main.add_child(innen_)
	innen_.global_position = ort()
	stoff = main.zonen.blick_stoff.duplicate()
	stoff.set_shader_parameter("tag", 1.0)
	var fa: Array = FARBEN[posmod(int(main.draussen.klima.tage()), FARBEN.size())]
	var b := M.B.new(7)
	var n := 34
	var s := WEIT * 2.0 / n
	for i in n:
		for j in n:
			var q := []
			for e in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var p := Vector2(-WEIT + (i + e[0]) * s, -WEIT + (j + e[1]) * s)
				q.append(Vector3(p.x, boden(p), p.y))
			if Vector2((q[0].x + q[2].x) * 0.5, (q[0].z + q[2].z) * 0.5).length() < WEIT:
				b.viereck(q[0], q[1], q[2], q[3], M.B.f(fa[2] if hash(Vector2i(i, j)) % 9 == 0 else fa[(i + j) % 2]), Vector3(q[0].x, -50, q[0].z))
	var me := b.mesh("wiese")
	var mi := MeshInstance3D.new()
	mi.name = "Wiese"
	mi.mesh = me
	mi.material_override = stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	innen_.add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var form: ConcavePolygonShape3D = me.create_trimesh_shape()
	form.backface_collision = true
	cs.shape = form
	sb.add_child(cs)
	innen_.add_child(sb)
	for i in 20:   # Wolken rundherum, dahinter eine unsichtbare Wand
		var w := TAU * i / 20.0
		_stk("tr_wolke", Vector3(cos(w) * (WEIT + 0.6), 0.3 + 0.5 * sin(i * 2.0), sin(w) * (WEIT + 0.6)), 3.1 + 0.6 * sin(i * 1.3), i * 1.1)
		fk.kollision(innen_, [[Vector3(0.6, 14.0, 7.4), Vector3.ZERO]]).transform = Transform3D(Basis(Vector3.UP, -w), Vector3(cos(w) * (WEIT - 1.6), 6.0, sin(w) * (WEIT - 1.6)))
	for i in 7:
		_stk("tr_wolke", Vector3(cos(i * 0.9) * 34.0, 13.0 + 4.0 * sin(i * 2.2), sin(i * 0.9) * 34.0), 4.0, i)
	for i in 14:
		var w := i * 2.4
		var r := 9.5 + 9.0 * fmod(i * 0.618, 1.0)
		var p := Vector2(cos(w) * r, sin(w) * r)
		if p.distance_to(Vector2(ZAUN.x, ZAUN.z)) > 5.0 and p.distance_to(Vector2(0, 17)) > 3.0:
			_stk("tr_blume", Vector3(p.x, boden(p), p.y), 0.9 + 0.5 * fmod(i * 0.37, 1.0), w)
	monde = [_stk("tr_mond", Vector3(-15, 24, -38), 1.9), _stk("tr_mond", Vector3(19, 19, -36), 1.1, PI)]
	kissen = []
	for k in KISSEN:
		var q: Vector3 = k + Vector3(0, boden(Vector2(k.x, k.z)), 0)
		kissen.append(_stk("tr_kissen", q, 1.0, q.x))
	_stk("tr_zaun", ZAUN + Vector3(0, boden(Vector2(ZAUN.x, ZAUN.z)), 0), 1.0)
	schafe = []
	for i in SCHAFE:
		schafe.append(_stk("tr_schaf", Vector3.ZERO, 1.05))
	blase_s = fk.blase(innen_, 0.0)
	blase_s.position = ZAUN + Vector3(0, 3.4, 0)
	blase_s.visible = false
	klein = Node3D.new()
	klein.position = ZEHEN + Vector3(2.6, 0, 1.6)
	innen_.add_child(klein)
	_stk("tr_riese", Vector3.ZERO, 0.85, 0.0, klein)
	blase_k = fk.blase(klein, 2.0)
	blase_k.visible = false
	wecker = Node3D.new()
	wecker.position = Vector3(3.4, 1.0, 17.2)
	wecker.rotation.y = PI + 0.5
	innen_.add_child(wecker)
	_stk("zm_uhr", Vector3.ZERO, 0.8, 0.0, wecker)
	_stk("zm_zeiger", Vector3(0, 0, -0.16), 0.75, 0.0, wecker).rotation.z = -1.9
	_stk("tr_kissen", Vector3(3.4, -0.25, 17.2), 0.7)
	var lp = main.local_player
	var kleider: Dictionary = main.look.aussehen(fk.ich(), lp.skin, lp).duplicate()
	kleider["sc"] = 3   # Sandalen, die verschwinden ganz im nackten Fuß
	gross = FIGUREN.bauen(main, innen_, "holz", ZEHEN, 0.0, lp.skin, "", kleider)
	(gross.n as Node3D).set_meta("darf_rein", true)
	gross.n.scale = Vector3.ONE * GROSS
	var haut: Color = LOOKS.farbe(LOOKS.HAUT, LOOKS.wert(kleider, "hf"))
	for bein in [gross.bein_l, gross.bein_r]:   # im Traum hat man die Schuhe aus
		var kasten: AABB = (bein as MeshInstance3D).mesh.get_aabb()
		_stk("tr_fuss_" + haut.to_html(false), Vector3(kasten.get_center().x, kasten.position.y - 0.05, -0.02), maxf(1.1, kasten.size.x / 0.27), 0.0, bein)
	blase_g = fk.blase(innen_, 0.0)
	blase_g.pixel_size *= 2.0
	blase_g.visible = false
	fk.kollision(innen_, [[Vector3(6.0, 4.0, 15.0), ZEHEN + Vector3(0, 2.0, -8.0)]])
	liegt = 1.0
	steht_auf = false
	_himmel(fa)
	for l in [[Vector3(0, 9, 7), 28.0], [Vector3(11, 5, -8), 24.0], [Vector3(-11, 5, -8), 24.0]]:   # auch von den Seiten, sonst ist das Riesen-Ich schwarz
		var li := OmniLight3D.new()
		li.position = l[0]
		li.omni_range = l[1]
		li.light_color = Color(1.0, 0.93, 0.98)
		li.light_energy = 2.4
		li.omni_attenuation = 0.6
		li.light_specular = 0.0
		innen_.add_child(li)


func _himmel(fa: Array) -> void:
	var sm := SphereMesh.new()
	sm.radius = 75.0
	sm.height = 150.0
	sm.radial_segments = 24
	sm.rings = 12
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color("3b2f73"), Color(fa[1]).darkened(0.25), Color(fa[2])])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.34, 0.52])
	g.fill_from = Vector2(0, 0)
	g.fill_to = Vector2(0, 1)
	g.width = 8
	g.height = 128
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	m.albedo_texture = g
	m.disable_fog = true
	var mi := MeshInstance3D.new()
	mi.name = "Traumhimmel"
	mi.mesh = sm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	innen_.add_child(mi)


# ---------------------------------------------------------------- Hinein und hinaus

func hinein() -> void:
	main.play_sfx("sz_schnarch", riese().welt(OHR), 4.0, 0.6)
	await get_tree().create_timer(0.7).timeout
	main._fade(func():
		main.play_sfx("ei_mond", null, -2.0, 0.8)
		main.teleport_to(ort() + START)
		main.local_player.yaw = 0.0
		main.show_banner("IM TRAUM DES RIESEN", "Alles ist weich. Und hinten schnarcht noch jemand."))


func aufwachen(ganz: bool) -> void:
	main._fade(func():
		main.teleport_to(riese().welt(NEBEN))
		if ganz:
			riese()._sagen(WACH[st("m") % WACH.size()], 7.0)
			main.play_sfx("sz_wal", riese().welt(OHR), 4.0, 0.5)
		else:
			main.play_sfx("bell", null, -4.0, 1.7))


func _process(delta: float) -> void:
	var lp = main.local_player if main else null
	if headless or main == null or not main.in_game or lp == null or not is_instance_valid(lp):
		return
	var hier := innen(lp.global_position)
	if hier and innen_ == null:
		_bauen_innen()
		fern_alt = lp.cam.far
	elif not hier and innen_ != null:
		innen_.queue_free()
		innen_ = null
		lp.cam.far = fern_alt
		if oben_alt:
			oben_alt = false
			lp.sicht_oben(true)
	if innen_ == null:
		return
	lp.cam.far = 180.0
	if lp.mob:
		oben_alt = true
		lp.sicht_oben(false)
	uhr += delta
	_bild(delta, lp)


## Ort eines Schafs auf seiner Runde, bei jedem gleich: läuft im Kreis und springt über den Zaun
func _schaf(i: int, t: float) -> Array:
	var u := fposmod(t / RUNDE + float(i) / SCHAFE, 1.0)
	var w := u * TAU
	var p := ZAUN + Vector3(-3.4 + 3.4 * cos(w), 0, 4.6 * sin(w))
	var nahe := absf(p.z - ZAUN.z)
	var hoch := 1.7 * maxf(0.0, 1.0 - pow(nahe / 1.7, 2.0)) if p.x > ZAUN.x - 3.0 else 0.0
	return [p + Vector3(0, boden(Vector2(p.x, p.z)) + hoch, 0), atan2(3.4 * sin(w), -4.6 * cos(w)), hoch]


func _netz_uhr() -> float:
	return fmod(Time.get_unix_time_from_system(), 86400.0)


func _bild(delta: float, lp) -> void:
	var l: Vector3 = lp.global_position - ort()
	wackel = maxf(0.0, wackel - delta)
	for i in schafe.size():
		var s := _schaf(i, _netz_uhr())
		schafe[i].position = s[0]
		schafe[i].rotation.y = s[1]
		schafe[i].position.y += 0.1 * absf(sin(uhr * 6.0 + i)) if s[2] <= 0.0 else 0.0
	for m in monde:
		m.rotation.z = 0.12 * sin(uhr * 0.5)
	wecker.rotation.z = 0.08 * sin(uhr * 9.0)
	# Kissen werfen einen hoch
	for i in kissen.size():
		var k: Vector3 = kissen[i].position
		if Vector2(l.x - k.x, l.z - k.z).length() < 1.7 and l.y < k.y + 1.0 and lp.velocity.y <= 0.1:
			lp.velocity.y = 12.0
			main.play_sfx("boing", ort() + k, 0.0, randf_range(0.9, 1.1))
			var tw: Tween = kissen[i].create_tween()
			tw.tween_property(kissen[i], "scale", Vector3(1.2, 0.5, 1.2), 0.07)
			tw.tween_property(kissen[i], "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# selbst über den Zaun: man wird mitgezählt
	var seite := signf(l.z - ZAUN.z)
	if absf(l.x - ZAUN.x) < 1.6 and seite != drueben and drueben != 0.0 and l.y > boden(Vector2(l.x, l.z)) + 0.5:
		req_schaf.rpc_id(1)
	drueben = seite if absf(l.z - ZAUN.z) < 2.5 and absf(l.x - ZAUN.x) < 1.6 else 0.0
	# mein Riesen-Ich
	liegt = move_toward(liegt, 0.0 if steht_auf else 1.0, delta * 0.55)
	var u := smoothstep(0.0, 1.0, liegt)
	gross.n.basis = (Basis(Vector3.RIGHT, -PI / 2 * u) * Basis(Vector3.UP, PI)).scaled(Vector3.ONE * GROSS)
	gross.n.position = ZEHEN + Vector3(0, 1.7 * u, -2.5 * (1.0 - u))
	var zap := minf(1.0, wackel * 2.0)
	gross.bein_l.rotation.x = 0.25 * zap * sin(uhr * 23.0)
	gross.bein_r.rotation.x = -0.25 * zap * sin(uhr * 21.0)
	var g0: float = gross.get_or_add("g0", gross.k.scale.x)
	gross.k.scale = Vector3(g0, g0, g0 * (1.0 + 0.05 * sin(uhr * 1.4) * u))   # atmet
	if steht_auf:
		gross.arm_l.rotation.x = 2.8 * (1.0 - u)
		gross.arm_r.rotation.x = 2.8 * (1.0 - u)
	schnarch -= delta
	if schnarch < 0.0 and not steht_auf:
		schnarch = 5.5
		main.play_sfx("sz_schnarch", ort() + ZEHEN + Vector3(0, 3, -12), 3.0, 0.9)
	# der kleine Riese
	klein.position.y = 0.5 * absf(sin(uhr * 4.0))
	var zu := l - klein.position
	klein.rotation.y = atan2(-zu.x, -zu.z) if zu.length() < 7.0 else 0.6
	plauder -= delta
	if plauder < 0.0 and zu.length() < 11.0 and not steht_auf:
		plauder = 8.0
		blase_k.text = KLEIN[int(uhr / 8.0) % KLEIN.size()]
		blase_k.visible = true
		main.play_sfx("br_kind", klein.global_position, -2.0, 1.3)
	if plauder < 3.0:
		blase_k.visible = false


# ---------------------------------------------------------------- Host

func _frisch(s: int, ms: int) -> bool:
	if Time.get_ticks_msec() < int(ruhe.get(s, 0)):
		return false
	ruhe[s] = Time.get_ticks_msec() + ms
	return true


func _setz(k: String, v: int) -> void:
	main.prog.get_or_add("traum", {})[k] = v
	stand.rpc(main.prog.traum)


@rpc("authority", "call_local", "reliable")
func stand(d: Dictionary) -> void:
	main.prog["traum"] = d


@rpc("any_peer", "call_local", "reliable")
func req_schaf() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if host() and p != null and innen(p.global_position) and _frisch(s, 900):
		_setz("n", st("n") + 1)
		schaf_fx.rpc(s, st("n"))


@rpc("authority", "call_local", "reliable")
func schaf_fx(s: int, n: int) -> void:
	if innen_ == null:
		return
	blase_s.text = tr("Schaf Nummer %d hieß %s und hatte gar keine Wolle.") % [n, main._pname(s)]
	blase_s.visible = true
	main.play_sfx("pling", ort() + ZAUN, 0.0, 1.0 + 0.05 * (n % 8))
	var b := blase_s
	get_tree().create_timer(3.5).timeout.connect(func():
		if is_instance_valid(b):
			b.visible = false)


@rpc("any_peer", "call_local", "reliable")
func req_zeh() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not host() or p == null or not innen(p.global_position) or p.global_position.distance_to(ort() + ZEHEN) > 9.0 or Time.get_ticks_msec() - auf_ms < 9000 or not _frisch(s, 700):
		return
	kitzel += 1
	zeh_fx.rpc(kitzel)
	if kitzel < KITZEL:
		return
	kitzel = 0
	auf_ms = Time.get_ticks_msec()
	_setz("m", st("m") + 1)
	for q in main.players_node.get_children():
		if innen(q.global_position) and fk.heute_frei(q.peer_id, "traum", 1):
			fk.heute_plus(q.peer_id, "traum")
			var g: float = fk.preis(LOHN)
			main.money += g
			main._give(q.peer_id, "honig", 1)
			main._tell(q.peer_id, "In deiner Hand liegt ein Glas Traum-Honig. War das doch kein Traum?  +%s Geld" % main.fmt(g))
	if st("m") == 1:
		main._send_team(0, "%s hat den Traum des Riesen zu Ende geträumt." % main._pname(s))


@rpc("authority", "call_local", "reliable")
func zeh_fx(n: int) -> void:
	if innen_ == null:
		return
	wackel = 1.0
	blase_g.text = LACHT[clampi(n - 1, 0, KITZEL - 1)]
	blase_g.position = ZEHEN + Vector3(0, 6.5, -5.0)
	blase_g.visible = true
	main.play_sfx("kicher", ort() + ZEHEN, 5.0, 0.55 + 0.05 * n)
	main.play_sfx("rumpel", ort() + ZEHEN, -2.0, 1.2)
	if n < KITZEL:
		return
	steht_auf = true
	blase_k.text = "Ich wusste es! Der Berg bist DU!"
	blase_k.visible = true
	plauder = 9.0
	main.play_sfx("fanfare", null, -5.0, 0.7)
	var i := innen_
	await get_tree().create_timer(2.6).timeout
	if i != innen_ or innen_ == null:
		return
	blase_g.text = "Guten Morgen, ihr Kleinen!"
	blase_g.position = ZEHEN + Vector3(0, 16.5, 1.0)
	main.play_sfx("sz_wal", ort() + ZEHEN, 6.0, 0.6)
	main.local_player.shake(0.5)
	await get_tree().create_timer(3.4).timeout
	if i == innen_ and innen_ != null:
		aufwachen(true)


# ---------------------------------------------------------------- Benutzen

func target(p: Vector3) -> Array:
	if innen(p):
		if innen_ == null:
			return []
		if not steht_auf and (p - ort()).distance_to(ZEHEN) < 6.5 and fk.schaut(ort() + ZEHEN + Vector3(0, 1.6, 0), 6.5, 0.75):
			return ["zeh"]
		return ["wecker"] if fk.schaut(ort() + wecker.position, 3.6, 0.8) else []
	if not offen() or not riese().frei() or main._flat(p).distance_to(main._flat(riese().welt(OHR))) > 5.5:
		return []
	return ["traum"] if fk.schaut(riese().welt(OHR), 5.5, 0.72) else []


func prompt(t: Array) -> String:
	return {"zeh": "[E] Dir selbst die Riesenzehen kitzeln", "wecker": "[E] Den Wecker klingeln lassen und aufwachen"}.get(t[0], "[E] An das Riesenohr lehnen und mitträumen")


func use(t: Array) -> void:
	match t[0]:
		"zeh":
			req_zeh.rpc_id(1)
		"wecker":
			aufwachen(false)
		_:
			hinein()


func karte_innen() -> Array:
	return [[ort(), WEIT - 2.0, Color(0.78, 0.7, 0.94)], [ort() + ZEHEN + Vector3(0, 0, -7), 3.0, Color(0.95, 0.75, 0.86)], [ort() + ZAUN, 2.0, Color(1, 0.98, 0.9)], [ort() + Vector3(3.4, 0, 17), 1.2, Color(0.95, 0.75, 0.3)]]


func selbsttest() -> Array:
	var f := []
	var alt := [main.local_player.global_position, main.prog.get("traum"), main.money, main.prog.get("tag_limit"), main.inv.duplicate(true)]
	main.prog.erase("traum")
	main.prog.erase("tag_limit")
	req_zeh()
	req_schaf()
	if kitzel != 0 or st("n") != 0:
		f.append("traum: zählt auch wach")
	main.local_player.global_position = ort() + ZEHEN + Vector3(0, 0.5, 3.0)
	if not innen(main.local_player.global_position) or fk.sockenland.innen(main.local_player.global_position) or fk.kopfhoehle.innen(main.local_player.global_position):
		f.append("traum: liegt in einer anderen Welt")
	for i in KITZEL:
		ruhe.clear()
		req_zeh()
	ruhe.clear()
	req_schaf()
	if st("m") != 1 or st("n") != 1 or fk.heute_n(1, "traum") != 1:
		f.append("traum: Ende %d, Schafe %d" % [st("m"), st("n")])
	for i in 60:
		var a := _schaf(0, i * 0.25)
		if (a[0] as Vector3).distance_to(_schaf(0, i * 0.25 + 0.05)[0]) > 0.6:
			f.append("traum: Schaf springt")
			break
	auf_ms = -99999
	main.local_player.global_position = alt[0]
	for k in [["traum", alt[1]], ["tag_limit", alt[3]]]:
		main.prog.erase(k[0])
		if k[1] != null:
			main.prog[k[0]] = k[1]
	main.money = alt[2]
	main.inv = alt[4]
	return f


func posen() -> void:
	for b in [["traum", Vector3(4.5, 0.3, 13.5), Vector3(-1.5, 2.0, -4), 0.02], ["traum_zehen", Vector3(4.0, 0.3, 3.5), ZEHEN + Vector3(0.8, 1.4, 0), 0.08], ["traum_schafe", Vector3(-3.6, 0.3, 9.0), ZAUN + Vector3(0, 0.6, 0), 0.0]]:
		main.shot_posen.append([b[0], func():
			main.world_event = ""
			main.prog.erase("knochen")   # sonst steht Klapperich im Bild
			main._pose(ort() + b[1], ort() + b[2], b[3])
			await get_tree().create_timer(1.6).timeout
			main._pose(ort() + b[1], ort() + b[2], b[3])
			await get_tree().create_timer(0.5).timeout])
	main.shot_posen.append(["traum_ohr", func():
		main.unlocked_zone = main.MAX_ZONE
		main.prog.erase("knochen")
		main.prog.get_or_add("spaet", {})["riese"] = 1
		main.prog.get_or_add("fern", {})["karla"] = {"r": int(main.season), "e": 1, "n": 16}
		main.day_time = 0.45
		main._pose(riese().welt(Vector3(-0.5, 0.2, -11.0)), riese().welt(Vector3(-9, 1, -2)), 0.05)
		main.zonen.sofort(riese().mitte())
		await get_tree().create_timer(2.5).timeout
		main._pose(riese().welt(Vector3(-0.5, 0.2, -11.0)), riese().welt(Vector3(-9, 1, -2)), 0.05)])
