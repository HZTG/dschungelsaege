extends "res://ort7.gd"
## Runde 217: Axt-Malplatz, ab Zone 2. Igel Klecks (seine Stacheln sind Pinsel) hilft, die eigene Axt anzumalen: Klinge, Stiel, Griff, Muster, Musterfarbe.
## Die große Axt auf dem Gestell zeigt sofort, was man wählt. Jeder sieht dort seine eigene. Gespeichert: prog.malaxt {Name: Farben}, siehe aexte217.gd.

const BK := preload("res://baukasten.gd")
const X := preload("res://aexte217.gd")
const TEILE := ["Klinge", "Stiel", "Griff", "Muster", "Musterfarbe"]
const SPRUECHE := ["Meine Stacheln sind Pinsel. Bitte nicht umarmen.", "Eine Axt ohne Farbe ist nur ein kalter Löffel.", "Ich habe schon mal einen Biber angemalt. Er wollte das nicht.", "Kunst kommt von Klecksen.", "Nicht an die Farbe lecken! Ich weiß, wovon ich rede.", "Gestern war ich blau. Vorgestern grün. Heute bin ich sauber. Fast."]
const LOB := ["Oh! Das hat noch keiner gewagt. Zu Recht.", "Mutig. Sehr mutig. Ich mag es.", "Wunderschön. Ich schaue nur kurz weg.", "Da fallen die Bäume schon vor Schreck um.", "Besser als mein Selbstbild. Das war aber auch ein Fleck."]
const FARBNAMEN := 12          # Farbtöne je Reihe

var teil_nr := 0
var wahl_: Array = []          # was ich gerade male, leer = nichts offen
var axt: MeshInstance3D
var igel: Node3D
var pinsel: Node3D
var vorschau: SubViewportContainer   # nur im Fenster am Handy
var axt2: MeshInstance3D
var spruch := 6.0
var malt := 0.0


func _init() -> void:
	ab = 2
	titel = "Axt-Malplatz"
	neu_text = "Igel Klecks hat Farbe. Mal dir deine eigene Axt an!"
	icon = "sa_39"
	PLATZ = AABB(Vector3(-1.2, 0.1, -0.95), Vector3(2.4, 2.7, 1.9))


static func palette() -> Array:
	var l := [0xffffff, 0xd8dce0, 0xa0a8b0, 0x5a6470, 0x23262e, 0x5a3218, 0x8a5a2a, 0xc08a4a, 0xe8c48a, 0xffe0c0, 0xffd700, 0xb8f0e0]
	for st in [[0.35, 1.0], [0.75, 0.98], [0.9, 0.78], [0.8, 0.45]]:
		for i in FARBNAMEN:
			l.append(Color.from_hsv(i / float(FARBNAMEN), st[0], st[1]).to_rgba32() >> 8)
	return l


func meine() -> Array:
	return main.beute.verrueckt.x217.farben(fk.ich()).duplicate()


func _ort() -> void:
	fk.kollision(node, [[Vector3(1.5, 1.9, 0.5), Vector3(-0.35, 0.95, 0.1)], [Vector3(0.7, 1.0, 0.7), Vector3(0.75, 0.5, 0.1)]])
	if headless:
		return
	var n := BK.new(3)
	var holz := BK.f("8a5a30")
	var hell_ := BK.f("b9824a")
	for s in [-1.0, 1.0]:   # Staffelei: zwei Beine vorn, eins hinten, Leiste, Brett
		n.kiste(Vector3(-0.35 + s * 0.5, 1.0, 0.08), Vector3(0.09, 2.05, 0.09), holz, Vector3(-0.08, 0, s * 0.06))
	n.kiste(Vector3(-0.35, 0.95, 0.42), Vector3(0.08, 1.95, 0.08), holz, Vector3(0.22, 0, 0))
	n.kiste(Vector3(-0.35, 0.5, -0.06), Vector3(1.4, 0.1, 0.22), hell_)
	n.kiste(Vector3(-0.35, 1.3, 0.05), Vector3(1.3, 1.4, 0.05), BK.f("f2e2c0"), Vector3(-0.08, 0, 0))
	for y in [0.62, 1.98]:
		n.kiste(Vector3(-0.35, y, 0.03 + (y - 1.3) * 0.08), Vector3(1.42, 0.09, 0.09), hell_, Vector3(-0.08, 0, 0))
	n.kiste(Vector3(-0.35, 2.2, 0.07), Vector3(1.4, 0.27, 0.07), BK.f("e8c48a"))
	for i in 9:   # Kleckse auf dem Brett
		var p := Vector3(-0.35 + n.rng.randf_range(-0.58, 0.58), n.rng.randf_range(0.72, 1.9), 0)
		p.z = 0.012 + (p.y - 1.3) * 0.08
		n.kugel(p, n.rng.randf_range(0.03, 0.08), BK.f(["ff6b81", "ffd24a", "5ac8fa", "7ad06a", "b07aff"][i % 5]), 7, 3, Vector3(1, 1, 0.12))
	for i in 5:   # Farbtöpfe auf der Leiste und am Boden
		var f := BK.f(["ff4d5e", "ffc93c", "3ca0f0", "58c04a", "a060f0"][i])
		var o := Vector3(-0.9 + i * 0.28, 0.55, -0.1) if i < 4 else Vector3(0.45, 0.02, -0.55)
		var g := 0.075 if i < 4 else 0.15
		n.rohr([o, o + Vector3(0, g * 1.7, 0)], [g, g * 1.1], 9, BK.f("c8ccd2"))
		n.rohr([o + Vector3(0, g * 1.5, 0), o + Vector3(0, g * 1.75, 0)], [g * 1.0, g * 0.95], 9, f)
		n.kiste(o + Vector3(0, g * 1.1, -g * 1.02), Vector3(g * 0.5, g * 1.3, 0.012), f)   # übergelaufen
	n.rohr([Vector3(0.75, 0.0, 0.1), Vector3(0.75, 0.42, 0.1)], [0.36, 0.33], 10, [BK.f("7a5030"), BK.f("a87848")])   # Klecks steht auf einem Stumpf
	node.add_child(_mi(n.mesh("malplatz", main.zonen.blick_stoff)))
	axt = _mi(null)
	axt.position = Vector3(-0.25, 0.62, -0.16)
	axt.rotation = Vector3(-0.08, PI / 2, 0)
	axt.scale = Vector3.ONE * 1.2
	node.add_child(axt)
	igel = Node3D.new()
	igel.position = Vector3(0.75, 0.42, 0.1)
	node.add_child(igel)
	igel.add_child(_mi(_igel_netz()))
	pinsel = _mi(_pinsel_netz())
	pinsel.position = Vector3(-0.2, 0.36, -0.12)
	igel.add_child(pinsel)
	figur = {"n": igel, "k": igel, "blase": fk.blase(node, 2.5)}
	schild("AXT-MALPLATZ", Vector3(-0.35, 2.2, 0.025), 27)
	_zeigen()


func _mi(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.visibility_range_end = 60.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _igel_netz() -> Mesh:
	var n := BK.new(9)
	var fell := BK.f("e2b98a")
	n.kugel(Vector3(0, 0.3, 0.04), 0.23, BK.f("6a4630"), 10, 7, Vector3(1, 1.15, 1))
	n.kugel(Vector3(0, 0.26, -0.07), 0.18, fell, 9, 6, Vector3(0.95, 1.15, 0.9))
	n.kugel(Vector3(0, 0.55, -0.1), 0.16, fell, 9, 6)
	n.rohr([Vector3(0, 0.53, -0.2), Vector3(0, 0.52, -0.31)], [0.075, 0.03], 7, fell)
	n.kugel(Vector3(0, 0.525, -0.325), 0.034, BK.f("241a1a"), 6, 4)
	for s in [-1.0, 1.0]:
		n.kugel(Vector3(s * 0.065, 0.6, -0.225), 0.045, BK.f("ffffff"), 7, 5)
		n.kugel(Vector3(s * 0.06, 0.6, -0.262), 0.022, BK.f("1a1420"), 6, 4)
		n.kugel(Vector3(s * 0.13, 0.67, -0.06), 0.045, BK.f("c89468"), 6, 4)
		n.kugel(Vector3(s * 0.1, 0.03, -0.1), 0.07, BK.f("c89468"), 6, 4, Vector3(1, 0.6, 1.4))
		n.kugel(Vector3(s * 0.2, 0.34, -0.13), 0.055, fell, 6, 4)
	n.kugel(Vector3(0, 0.69, -0.08), 0.15, BK.f("2f4a8a"), 9, 4, Vector3(1.15, 0.35, 1.1))   # Malermütze
	n.kugel(Vector3(0, 0.75, -0.08), 0.025, BK.f("2f4a8a"), 5, 3)
	var bunt := ["ff4d5e", "ffc93c", "3ca0f0", "58c04a", "a060f0", "ff8ac0"]
	for i in 30:   # Stacheln sind Pinsel
		var w := i * 2.39996
		var h := 0.12 + 0.46 * (i / 30.0)
		var r := Vector3(sin(w), 0.5 + h * 0.6, absf(cos(w)) * 0.9 + 0.25).normalized()
		var a := Vector3(r.x * 0.17, h + 0.03, 0.05 + r.z * 0.15)
		n.rohr([a, a + r * 0.17], [0.012, 0.012], 4, BK.f("d8a868"))
		n.rohr([a + r * 0.17, a + r * 0.24], [0.02, 0.004], 4, BK.f(bunt[i % 6]))
	return n.mesh("klecks", main.zonen.blick_stoff)


func _pinsel_netz() -> Mesh:
	var n := BK.new(4)
	n.rohr([Vector3(0, -0.1, 0), Vector3(-0.05, 0.3, -0.08)], [0.018, 0.016], 5, BK.f("d8a868"))
	n.rohr([Vector3(-0.05, 0.3, -0.08), Vector3(-0.06, 0.36, -0.092)], [0.03, 0.03], 6, BK.f("c8ccd2"))
	n.rohr([Vector3(-0.06, 0.36, -0.092), Vector3(-0.08, 0.48, -0.12)], [0.034, 0.006], 6, BK.f("ff4d5e"))
	return n.mesh("kleckspinsel", main.zonen.blick_stoff)


func _zeigen() -> void:
	if axt:
		axt.mesh = main.beute.verrueckt.x217.netz_aus(meine() if wahl_.is_empty() else wahl_)
		if vorschau and is_instance_valid(vorschau) and is_instance_valid(axt2):
			axt2.mesh = axt.mesh


func _nah(delta: float) -> void:
	var lp = main.local_player
	malt = maxf(0.0, malt - delta)
	if not wahl_.is_empty() and main.overlay_kind != "ort7":   # Fenster zu: wieder die gespeicherte
		wahl_ = []
	if wahl_.is_empty() and Engine.get_process_frames() % 60 == 0:
		_zeigen()
	igel.position.y = 0.42 + (absf(sin(uhr * 9.0)) * 0.05 if ruf > 0.0 else 0.0)
	var zu: Vector3 = node.to_local(lp.global_position) - igel.position
	igel.rotation.y = lerp_angle(igel.rotation.y, 1.0 if malt > 0.0 else clampf(atan2(-zu.x, -zu.z), -1.0, 1.0), minf(1.0, delta * 4.0))
	pinsel.rotation.z = sin(uhr * 14.0) * 0.5 if malt > 0.0 else 0.0
	spruch -= delta
	if spruch < 0.0:
		spruch = randf_range(16.0, 28.0)
		if ruf <= 0.0 and fk.nah(node, 8.0) and main.overlay_kind == "":
			sagen(tr(SPRUECHE.pick_random()), 4.5)


# ---------------------------------------------------------------- Fenster

func target(_pos: Vector3) -> Array:
	return ["mal"] if node and fk.schaut(welt(Vector3(0, 1.1, -0.1)), 3.6, 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] Axt anmalen"


func use(_t: Array) -> void:
	wahl_ = meine()
	auf()
	sagen(tr("Was wird es heute? Frech oder ganz frech?"), 4.0)


func fuellen() -> void:
	if wahl_.is_empty():
		wahl_ = meine()
	kopf("AXT-MALPLATZ", icon, "Such dir aus, was du anmalst, und dann die Farbe. Die Axt daneben zeigt es sofort.")
	var g: Node = main.guistil
	var sp: Array = g.zwei_spalten(main.overlay_body, 250.0)   # Handy: das Fenster verdeckt die echte Axt, darum steht sie links noch einmal
	var handy: bool = sp[0] != sp[1]
	if handy:
		if vorschau == null or not is_instance_valid(vorschau) or vorschau.get_parent() != null:
			_vorschau_bauen()
		sp[0].add_child(vorschau)
	var body: Node = sp[1]
	if handy:
		var ra: GridContainer = g.raster(body, 5)
		ra.add_theme_constant_override("h_separation", 4)
		for i in TEILE.size():
			var b: Button = _knopf(ra, TEILE[i], func():
				teil_nr = i
				_neu(), 52)
			b.add_theme_font_size_override("font_size", 15)
			b.set_meta("finger", main.FINGER_ENG)
			if i != teil_nr:
				b.theme_type_variation = "TabButton"
	else:
		g.reiter(body, TEILE, teil_nr, func(i: int):
			teil_nr = i
			_neu())
	if teil_nr == 3:
		var r: GridContainer = g.raster(body, 3)
		for i in X.MUSTER.size():
			var b: Button = main._btn(r, ("✓ " if int(wahl_[3]) == i else "") + tr(X.MUSTER[i]), true, _setze.bind(i))
			b.custom_minimum_size = Vector2(150, 58)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if int(wahl_[3]) != i:
				b.theme_type_variation = "TabButton"
	else:
		var gi := GridContainer.new()
		gi.columns = FARBNAMEN if not handy else FARBNAMEN / 2 + 3
		gi.add_theme_constant_override("h_separation", 4)
		gi.add_theme_constant_override("v_separation", 4)
		gi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(gi)
		for c in palette():
			_farbknopf(gi, c)
	var h: Node = sp[0]
	if not handy:
		h = HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		body.add_child(h)
	_knopf(h, "Überrasch mich", _zufall, 56)
	_knopf(h, "Fertig, her damit!", _fertig, 60)


func _knopf(an: Node, text: String, cb: Callable, hoch: int) -> Button:
	var b: Button = main._btn(an, text, true, cb)
	b.custom_minimum_size = Vector2(0, hoch)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## Fenster neu füllen, das Bild der Axt bleibt dabei dasselbe
func _neu() -> void:
	if vorschau and is_instance_valid(vorschau) and vorschau.get_parent():
		vorschau.get_parent().remove_child(vorschau)
	main._fill_overlay()


func _vorschau_bauen() -> void:
	vorschau = SubViewportContainer.new()
	vorschau.stretch = true
	vorschau.custom_minimum_size = Vector2(250, 165)
	vorschau.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	vorschau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	vorschau.add_child(sv)
	axt2 = MeshInstance3D.new()
	axt2.rotation.y = PI / 2
	sv.add_child(axt2)
	var k := Camera3D.new()
	k.fov = 30.0
	sv.add_child(k)
	k.look_at_from_position(Vector3(0.1, 0.52, 2.7), Vector3(0.1, 0.48, 0))
	var sonne := DirectionalLight3D.new()
	sonne.rotation = Vector3(-0.6, 0.4, 0)
	sv.add_child(sonne)
	_zeigen()


func _farbknopf(g: Node, zahl: int) -> void:
	var da_: bool = int(wahl_[teil_nr]) == zahl
	var b: Button = main._btn(g, "✓" if da_ else "", true, _setze.bind(zahl))
	b.custom_minimum_size = Vector2(46, 54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("finger", main.FINGER_ENG)
	var c := Color.hex((zahl << 8) | 255)
	for z in [["normal", 0.0], ["hover", 0.18], ["pressed", -0.15], ["focus", 0.0]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c.lightened(z[1]) if z[1] >= 0.0 else c.darkened(-z[1])
		sb.set_corner_radius_all(9)
		sb.corner_detail = 1
		sb.set_border_width_all(4 if da_ else 2)
		sb.border_color = Color(1.0, 0.84, 0.3) if da_ else Color(0.16, 0.09, 0.04)
		b.add_theme_stylebox_override(z[0], sb)
	for z in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(z, Color(0.15, 0.08, 0.03) if c.get_luminance() > 0.45 else Color.WHITE)


func _setze(x: int) -> void:
	wahl_[teil_nr] = x
	malt = 0.7
	_zeigen()
	main.play_sfx("st_patsch", welt(Vector3(-0.3, 1.2, 0)), -10.0, randf_range(1.2, 1.5))
	main.chips(welt(Vector3(-0.3, 1.5, -0.25)), Color.hex((x << 8) | 255) if teil_nr != 3 else Color(1, 0.8, 0.3), 6)
	_neu()


func _zufall() -> void:
	var p := palette()
	wahl_ = [p.pick_random(), p.pick_random(), p.pick_random(), randi_range(1, X.MUSTER.size() - 1), p.pick_random()]
	malt = 1.0
	_zeigen()
	main.play_sfx("boing", welt(Vector3(-0.3, 1.2, 0)), -10.0, 1.4)
	_neu()


func _fertig() -> void:
	req_malen.rpc_id(1, wahl_)
	main.open_overlay("")


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_malen(f: Array) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not da(s) or not X.gueltig(f):
		return
	var pn: String = main._pname(s)
	daten("malaxt")[pn] = f.map(func(x): return int(x))
	var b: Node = main.beute
	var mal := func(): return b.aexte_von(pn).filter(func(a): return int(a.m) == X.MAL)
	if mal.call().is_empty():
		b.verrueckt.gib(X.MAL, pn, s)
	var l: Array = mal.call()
	if not l.is_empty():
		b.daten(pn)["eq"] = int(l[0].id)
	main._send_team(0, "")
	main.sync_prog.rpc(main.prog)
	mal_fx.rpc(pn, daten("malaxt")[pn])


@rpc("authority", "call_local", "reliable")
func mal_fx(pn: String, f: Array) -> void:
	main.prog.get_or_add("malaxt", {})[pn] = f
	main.beute.verrueckt.x217.neu_bemalt(pn)
	if headless or node == null or not fk.nah(node, 30.0):
		return
	wahl_ = []
	_zeigen()
	main.confetti_at(welt(Vector3(-0.3, 1.8, 0)))
	main.play_sfx("funkeln", welt(Vector3(-0.3, 1.4, 0)), -4.0)
	sagen(tr(LOB.pick_random()), 5.0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var pn: String = main._pname(1)
	var war: Dictionary = main.prog.get("malaxt", {}).duplicate(true)
	var beu: Dictionary = main.beute.daten(pn).duplicate(true)
	var p: Node3D = main.local_player
	var wo: Vector3 = p.global_position
	p.global_position = welt(Vector3(0, 0.2, -2.0))
	main.prog["malaxt"] = {}
	req_malen([1, 2, 3, 99, 5])
	if daten("malaxt").has(pn):
		f.append("axtmalplatz nimmt falsches Muster")
	req_malen([0xff0000, 0x00ff00, 0x0000ff, 3, 0xffffff])
	if main.prog.malaxt.get(pn, []) != [0xff0000, 0x00ff00, 0x0000ff, 3, 0xffffff] or int(main.beute.axt(pn).get("m", -1)) != X.MAL:
		f.append("axtmalplatz malt nicht: %s %s" % [main.prog.malaxt, main.beute.axt(pn)])
	req_malen([0x123456, 0x00ff00, 0x0000ff, 0, 0xffffff])
	if main.beute.aexte_von(pn).filter(func(a): return int(a.m) == X.MAL).size() != 1:
		f.append("axtmalplatz gibt zwei")
	p.global_position = wo + Vector3(0, 0, 40)
	req_malen([1, 2, 3, 4, 5])
	if int(main.prog.malaxt[pn][0]) != 0x123456:
		f.append("axtmalplatz malt aus der Ferne")
	for c in palette():
		if c < 0 or c > 0xffffff:
			f.append("axtmalplatz Farbe %s" % c)
	p.global_position = wo
	main.prog["malaxt"] = war
	main.prog.beute[pn] = beu
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("malplatz", Vector3(0.2, 0.2, -3.6), Vector3(0, 1.2, 0), 0.0, func():
		main.day_time = 0.45
		sagen(tr(SPRUECHE[0]), 30.0))
	for t_ in [0, 3]:
		main.shot_posen.append(["malplatz_fenster%d" % t_, func():
			main._pose(welt(Vector3(-0.2, 0.2, -3.2)), welt(Vector3(0, 1.2, 0)), 0.0)
			wahl_ = [0x4ae8c8, 0xff8ac0, 0x6a4ae8, 4, 0xffe14a]
			teil_nr = t_
			auf()
			_zeigen()
			main.overlay_layer.visible = true
			main.overlay.visible = true
			await get_tree().create_timer(1.0).timeout])
	for m in [X.FUNKEN, X.MECKER, X.MAL]:   # die drei neuen Äxte in der Hand
		main.shot_posen.append(["axt%d" % m, func():
			main.open_overlay("")
			main._pose(welt(Vector3(-0.2, 0.2, -7.0)), welt(Vector3(0, 1.5, -20)), 0.0)
			main.prog["malaxt"] = {fk.ich(): [0x4ae8c8, 0xff8ac0, 0x6a4ae8, 4, 0xffe14a]}
			var b: Node = main.beute
			var pn: String = main._pname(1)
			if not b.aexte_von(pn).any(func(a): return int(a.m) == m):
				b.verrueckt.gib(m, pn, 1)
			for a in b.aexte_von(pn):
				if int(a.m) == m:
					b.daten(pn)["eq"] = int(a.id)
			await get_tree().create_timer(4.5).timeout
			if m == X.MECKER:
				b.verrueckt.x217.req_mecker("hieb", 0)
				await get_tree().create_timer(0.6).timeout])
