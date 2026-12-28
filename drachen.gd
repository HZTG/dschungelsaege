extends "res://einfallort.gd"
## Update 168 (w_35) Drachen steigen lassen: oben auf dem fertigen Aussichtsturm weht immer Wind. [E] am Bock: Muster malen, dann fliegt er.
## Eine Taste: halten = ziehen (der Drachen steigt steil, die Schnur spannt), loslassen = Schnur geben (er fliegt weiter raus, sinkt aber).
## Böen spannen schneller. Reißt die Spannung, stürzt er ein Stück und fängt sich wieder, verloren ist nichts. Wegtreten = einholen.
## Jeder rechnet seinen Drachen selbst, der Host prüft und schickt ihn allen. Daten: prog.drachen {m {Name: Muster mit 81 Ziffern}, rek [Meter, Name]}

const PLATZ := AABB(Vector3(-0.6, 0, -0.4), Vector3(1.2, 1.6, 0.8))
const BOCK := Vector3(-2.9, 17.02, -2.7)
const N := 9
const FARBEN := [Color(0.97, 0.94, 0.86), Color(0.88, 0.2, 0.15), Color(0.98, 0.76, 0.16), Color(0.18, 0.48, 0.85), Color(0.25, 0.65, 0.28), Color(0.98, 0.5, 0.12), Color(0.16, 0.12, 0.14)]
const STANDARD := "111111111122212221122212221111111111333303333333030333330000033303333303133333331"
const LAENGE := [8.0, 75.0]
const REK_MAX := 75
const GROSS := 1.7

var flieger := {}                # peer -> {n, haken, schwanz, schnur, pos, ziel}
var bin := false                 # ich fliege gerade
var laenge := 8.0
var winkel := 0.6                # über dem Horizont
var seite := 0.0
var spann := 0.0
var zieht := false
var sturz := 0.0
var hoch_max := 0.0
var gemeldet := 0
var takt := 0.0
var start := Vector3.ZERO
var malt := ""
var farbe := 1
var brett_c: Control


func _init() -> void:
	_init_name("drachen")
	titel = "Drachen"


func bereit() -> bool:
	return main.bauwerk != null and main.bauwerk.node != null and main.bauwerk.fertig()


func bauen() -> void:
	node = Node3D.new()
	node.name = "DrachenBock"
	main.add_child(node)
	modell("DrachenBock")
	fk.kollision(node, [[Vector3(1.0, 1.4, 0.5), Vector3(0, 0.7, 0)]])
	fk.verstecken(self)


func ort_da() -> bool:
	if node == null or not main.in_game or main.prog.is_empty():
		return false
	if not node.visible and offen() and bereit():
		node.transform = main.bauwerk.node.global_transform * Transform3D(Basis(), BOCK)
		node.visible = true
	return node.visible


static func gueltig(s: String) -> bool:
	return s.length() == N * N and Array(s.split("")).all(func(c): return c in "0123456")


func muster(wer: String) -> String:
	var s := str(main.prog.get("drachen", {}).get("m", {}).get(wer, ""))
	return s if gueltig(s) else STANDARD


# ---------------------------------------------------------------- Bild

static func gewebe(s: String) -> ImageTexture:
	var b := Image.create(N, N, false, Image.FORMAT_RGB8)
	for i in N * N:
		b.set_pixel(i % N, i / N, FARBEN[int(s[i])])
	return ImageTexture.create_from_image(b)


## Der Drachen: vier Ecken, Muster vorn und hinten, zwei Leisten. Spitze +Y, schaut nach -Z
func bauen_drachen(parent: Node3D, s: String) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var e := [Vector3(0, 1.5, 0), Vector3(1.15, 0.45, 0.12), Vector3(0, -1.7, 0), Vector3(-1.15, 0.45, 0.12), Vector3(0, 0.45, -0.1)]
	for d in [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]]:
		for i in d:
			st.set_uv(Vector2((e[i].x + 1.15) / 2.3, (1.5 - e[i].y) / 3.2))
			st.set_normal(Vector3(0, 0, -1))
			st.add_vertex(e[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = gewebe(s)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	n.add_child(mi)
	for q in 4:  # Rand aus Leisten
		var a: Vector3 = e[q]
		var b: Vector3 = e[(q + 1) % 4]
		var k: MeshInstance3D = fk.kiste(n, Vector3(0.07, a.distance_to(b), 0.07), (a + b) * 0.5, Color(0.5, 0.32, 0.16))
		k.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	return n


func _neu(peer: int, s: String) -> void:
	_weg(peer)
	var f := {"n": bauen_drachen(main, s), "schwanz": [], "von": Vector3.ZERO, "ziel": Vector3.ZERO}
	for i in 6:
		var sl := modell("Schleife", Vector3.ZERO, main, 3.0)
		sl.material_override = fk.mat(FARBEN[1 + (i + int(s[40])) % 5])
		f.schwanz.append(sl)
	f["schnur"] = fk.rolle(main, 0.006, 1.0, Vector3.ZERO, Color(0.95, 0.92, 0.85), 4)
	(f.schnur as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f["haspel"] = modell("Haspel", Vector3.ZERO, main)
	flieger[peer] = f


func _weg(peer: int) -> void:
	if flieger.has(peer):
		for n in [flieger[peer].n, flieger[peer].schnur, flieger[peer].haspel] + flieger[peer].schwanz:
			n.queue_free()
		flieger.erase(peer)


func _wind() -> Vector3:
	var a: float = main.welt3.wind_dir if main.welt3 else 0.0
	return Vector3(cos(a), 0, sin(a))


func _boe(u: float) -> float:
	return clampf(maxf(main.welt3.boe if main.welt3 else 0.0, smoothstep(0.55, 1.0, sin(u * 0.5) * 0.6 + sin(u * 0.83) * 0.5)), 0.0, 1.0)


## Ein Schritt der Drachen-Rechnung für den eigenen Drachen (auch vom Selbsttest benutzt)
func schritt(dt: float, zug: bool, b: float) -> void:
	if sturz > 0.0:
		sturz -= dt
		winkel = maxf(0.22, winkel - dt * 0.9)
		laenge = maxf(LAENGE[0], laenge - dt * 9.0)
		spann = maxf(0.0, spann - dt)
		return
	if zug:
		winkel = move_toward(winkel, 1.32, dt * (0.32 + b * 0.25))
		laenge = maxf(LAENGE[0], laenge - dt * 0.8)
		spann += dt * (0.16 + 0.42 * b + laenge * 0.002)
	else:
		winkel = move_toward(winkel, 0.42, dt * 0.16)
		laenge = minf(LAENGE[1], laenge + dt * (3.6 + b * 2.0))
		spann = maxf(0.0, spann - dt * 0.55)
	if spann >= 1.0:
		sturz = 1.3


func hoehe() -> float:
	return laenge * sin(winkel)


func _process(delta: float) -> void:
	if not ort_da():
		return
	var u := Time.get_ticks_msec() * 0.001
	if bin:
		_fliegen(delta, u)
	if headless:
		return
	for id in flieger.keys():
		var p = main._player(id)
		if p == null:
			_weg(id)
			continue
		_zeichnen(flieger[id], p, delta, u, id == ich_id())


func _fliegen(delta: float, u: float) -> void:
	var p = main.local_player
	if p == null or p.global_position.distance_to(start) > 3.2:
		_schluss()
		return
	var b := _boe(u)
	var vorher := sturz
	schritt(delta, zieht, b)
	if sturz > 0.0 and vorher <= 0.0 and not headless:
		main.play_sfx("huiii", null, -8.0, 0.8)
		main.notify_local("Zu fest gezogen! Der Drachen trudelt. Lass bei Wind die Schnur los.")
	seite = sin(u * 0.6) * 0.18 + sin(u * 1.7) * 0.05 * (1.0 + b) + sin(u * 9.0) * 0.12 * float(sturz > 0.0)
	var h := hoehe()
	if h > hoch_max:
		hoch_max = h
		if int(h / 10.0) > gemeldet:
			gemeldet = int(h / 10.0)
			main.play_sfx("pling", null, -8.0, 0.9 + gemeldet * 0.07)
	takt -= delta
	if takt <= 0.0:
		takt = 0.15
		req_ort.rpc_id(1, _ort(p))
	schau_zeigen(true, 760.0, 118.0)


func _ort(p: Node) -> Vector3:
	return p.global_position + Vector3(0, 1.4, 0) + _wind().rotated(Vector3.UP, seite) * laenge * cos(winkel) + Vector3(0, hoehe(), 0)


func _zeichnen(f: Dictionary, p: Node, delta: float, u: float, ich: bool) -> void:
	var hand: Vector3 = p.global_position + Vector3(0, 1.25, 0) + _wind() * 0.55
	var soll: Vector3 = _ort(p) if ich else f.ziel
	if soll == Vector3.ZERO:
		return
	var n: Node3D = f.n
	n.global_position = soll if ich or n.global_position == Vector3.ZERO else n.global_position.lerp(soll, minf(1.0, delta * 6.0))
	var d := n.global_position - hand
	if d.length() < 0.5:
		return
	n.look_at(hand + Vector3(0, -2, 0), Vector3.UP)
	n.scale = Vector3.ONE * GROSS
	n.rotate_object_local(Vector3.FORWARD, sin(u * 1.9) * 0.18 + (u * 9.0 if ich and sturz > 0.0 else 0.0))
	var s: Node3D = f.schnur
	s.global_position = (hand + n.global_position) * 0.5
	s.basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1.0 + d.length() * 0.04, d.length(), 1.0 + d.length() * 0.04))
	f.haspel.global_position = hand
	f.haspel.rotation = Vector3(u * (6.0 if zieht and ich else 0.0), atan2(d.x, d.z), 0)
	var vor: Vector3 = n.global_transform * Vector3(0, -1.7, 0)
	for i in f.schwanz.size():
		var sl: Node3D = f.schwanz[i]
		var z := vor + (_wind() * 0.35 + Vector3(0, -1.1, 0)).rotated(Vector3.UP, sin(u * 3.0 - i * 0.7) * 0.9)
		sl.global_position = z if sl.global_position.distance_to(z) > 6.0 else sl.global_position.lerp(z, minf(1.0, delta * 9.0))
		vor = sl.global_position
		sl.rotation = Vector3(0.3, u * 1.5 + i, sin(u * 4.0 + i) * 0.5)
	if p.emote_t <= 0.0:
		p.arm_l.rotation.x = 1.35
		p.arm_r.rotation.x = 1.35


# ---------------------------------------------------------------- Netz

@rpc("any_peer", "call_local", "reliable")
func req_los(s: String) -> void:
	var id: int = main._sender()
	var p = main._player(id)
	if not multiplayer.is_server() or not offen() or not node.visible or p == null or not gueltig(s) or p.global_position.distance_to(node.global_position) > 6.0:
		return
	var d: Dictionary = main.prog.get_or_add("drachen", {"m": {}, "rek": [0, ""]})
	(d.get_or_add("m", {}) as Dictionary)[main._pname(id)] = s
	los_fx.rpc(id, s)


@rpc("authority", "call_local", "reliable")
func los_fx(id: int, s: String) -> void:
	if id == ich_id():
		bin = true
		laenge = LAENGE[0]
		winkel = 0.6
		spann = 0.0
		sturz = 0.0
		hoch_max = 0.0
		gemeldet = 0
		start = main.local_player.global_position
	if not headless and gueltig(s):
		_neu(id, s)
		main.play_sfx("schwung", node.global_position, -7.0, 1.2)


@rpc("any_peer", "call_local", "unreliable")
func req_ort(o: Vector3) -> void:
	var id: int = main._sender()
	var p = main._player(id)
	if multiplayer.is_server() and p and o.is_finite() and o.distance_to(p.global_position) < 90.0:
		ort_fx.rpc(id, o)


## Host: wer dazukommt, sieht die Drachen, die gerade fliegen
func fuer_neue(id: int) -> void:
	for p in flieger:
		los_fx.rpc_id(id, p, muster(main._pname(p)))


@rpc("authority", "call_local", "unreliable")
func ort_fx(id: int, o: Vector3) -> void:
	if flieger.has(id):
		flieger[id].ziel = o


func _schluss() -> void:
	bin = false
	zieht = false
	schau_zeigen(false)
	req_ende.rpc_id(1, hoch_max)


@rpc("any_peer", "call_local", "reliable")
func req_ende(h: float) -> void:
	var id: int = main._sender()
	if not multiplayer.is_server() or not is_finite(h):
		return
	ende_fx.rpc(id)
	var m := clampi(int(h), 0, REK_MAX)
	if m < 10:
		return
	var d: Dictionary = main.prog.get_or_add("drachen", {"m": {}, "rek": [0, ""]})
	var rek: Array = d.get("rek", [0, ""])
	if m > int(rek[0]):
		d["rek"] = [m, main._pname(id)]
		main._send_team(0, "%s hat den Drachen %d Meter hoch fliegen lassen. So hoch war noch keiner!" % [main._pname(id), m])
	else:
		main._tell(id, "Dein Drachen war %d Meter hoch. Der Rekord sind %d Meter." % [m, int(rek[0])])


@rpc("authority", "call_local", "reliable")
func ende_fx(id: int) -> void:
	_weg(id)


# ---------------------------------------------------------------- Eine Taste

func taste() -> String:
	return "Ziehen (halten)" if bin else ""


func druck(an: bool) -> void:
	zieht = an


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var gold := Color(1, 0.84, 0.35)
	schrift(c, tr("%d Meter hoch" % int(hoehe())), Vector2(24, 40), 26, gold)
	schrift(c, tr("Halten: ziehen. Loslassen: Schnur geben. Weggehen: einholen."), Vector2(24, 104), 16, Color(1, 0.95, 0.84))
	var r := Rect2(24, 58, g.x - 48, 20)
	c.draw_rect(r, Color(0, 0, 0, 0.4))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(spann, 0.0, 1.0), r.size.y)), Color(0.5, 0.82, 0.4).lerp(Color(1, 0.3, 0.2), clampf(spann * 1.3 - 0.3, 0.0, 1.0)))
	schrift(c, tr("Böe! Loslassen!") if _boe(Time.get_ticks_msec() * 0.001) > 0.5 else tr("Spannung der Schnur"), Vector2(g.x * 0.4, 40), 20, Color(1, 0.6, 0.45) if spann > 0.6 else Color(1, 0.95, 0.84))


# ---------------------------------------------------------------- Malen am Bock

func target(_p: Vector3) -> Array:
	return ["drachen"] if node and node.visible and not bin and fk.schaut(wo(Vector3(0, 0.9, 0)), 3.0, 0.78) else []


func prompt(_t: Array) -> String:
	return "[E] Drachen bemalen und steigen lassen"


func use(_t: Array) -> void:
	malt = muster(main._pname(ich_id()))
	fk.oeffnen(self, wo(Vector3(0, 1.0, 0)))


func fill() -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "DRACHEN BEMALEN"
	var body: VBoxContainer = main.overlay_body
	if malt == "":
		malt = STANDARD
	var teile: Array = g.zwei_spalten(body, 420.0)
	brett_c = Control.new()
	brett_c.custom_minimum_size = Vector2(0, 312 if teile[0] == body else 400)
	brett_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brett_c.draw.connect(_brett_malen)
	brett_c.gui_input.connect(_brett_druck)
	teile[0].add_child(brett_c)
	var r: GridContainer = g.raster(teile[1], FARBEN.size() if teile[0] == body else 4)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in FARBEN.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(58, 58)
		var sb := StyleBoxFlat.new()
		sb.bg_color = FARBEN[i]
		sb.set_corner_radius_all(12)
		sb.set_border_width_all(6 if i == farbe else 2)
		sb.border_color = Color(1, 0.84, 0.35) if i == farbe else Color(0.25, 0.14, 0.06)
		for z in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(z, sb)
		b.pressed.connect(func():
			farbe = i
			main._fill_overlay())
		r.add_child(b)
	var k: BoxContainer = HBoxContainer.new() if teile[0] == body else VBoxContainer.new()
	k.alignment = BoxContainer.ALIGNMENT_CENTER
	k.add_theme_constant_override("separation", 10)
	teile[1].add_child(k)
	g.knopf(k, "Alles in dieser Farbe", true, func():
		malt = str(farbe).repeat(N * N)
		brett_c.queue_redraw())
	g.knopf(k, "Steigen lassen", true, func():
		main.open_overlay("")
		req_los.rpc_id(1, malt)).theme_type_variation = "LosKnopf"


func _feld() -> Rect2:
	var s := minf(brett_c.size.y - 8.0, brett_c.size.x)
	return Rect2((brett_c.size.x - s) * 0.5, 4, s, s)


## Nur was in der Drachen-Form liegt, sieht man später
static func in_form(x: int, y: int) -> bool:
	var px := absf((x + 0.5) / N - 0.5) * 2.0
	var py := (y + 0.5) / N
	return px <= (py / 0.33 if py < 0.33 else (1.0 - py) / 0.67) + 0.14


func _brett_malen() -> void:
	var f := _feld()
	var k := f.size.x / N
	for i in N * N:
		var c: Color = FARBEN[int(malt[i])]
		if not in_form(i % N, i / N):
			c = Color(c, 0.1)
		brett_c.draw_rect(Rect2(f.position + Vector2(i % N, i / N) * k, Vector2(k - 2, k - 2)), c)
	var e := [Vector2(0.5, 0), Vector2(1, 0.33), Vector2(0.5, 1), Vector2(0, 0.33), Vector2(0.5, 0)].map(func(v): return f.position + v * f.size.x)
	brett_c.draw_polyline(PackedVector2Array(e), Color(0.35, 0.2, 0.08), 6.0)


func _brett_druck(ev: InputEvent) -> void:
	if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var f := _feld()
		var q := Vector2i(((ev.position - f.position) / (f.size.x / N)).floor())
		if q.x >= 0 and q.y >= 0 and q.x < N and q.y < N:
			malt[q.y * N + q.x] = str(farbe)
			brett_c.queue_redraw()


func selbsttest() -> Array:
	var f := []
	if not gueltig(STANDARD) or gueltig("12") or gueltig("9".repeat(81)):
		f.append("drachen Muster")
	var erg := {}
	for art in ["klug", "immer", "nie"]:
		laenge = LAENGE[0]
		winkel = 0.6
		spann = 0.0
		sturz = 0.0
		var hm := 0.0
		var zug := false
		for i in 60 * 30:
			zug = art == "immer" or art == "klug" and (spann < 0.2 or zug and spann < 0.75) and (laenge > 40.0 or winkel < 0.6)
			schritt(1.0 / 30.0, zug, _boe(i / 30.0))
			hm = maxf(hm, hoehe())
		erg[art] = int(hm)
	print("DRACHEN Meter: ", erg)
	if erg.klug < 40 or erg.klug <= erg.immer or erg.klug <= erg.nie:
		f.append("drachen Höhe %s" % str(erg))
	laenge = LAENGE[0]
	spann = 0.0
	sturz = 0.0
	return f


func posen() -> void:
	main.shot_posen.append(["drachen_malen", func():
		main.day_time = 0.45
		main.prog["bauwerk"] = {"stufe": 9, "holz": 0, "brett": 0, "kohle": 0, "saege": 0, "bau": 0.0, "wer": {}}
		ort_da()
		malt = STANDARD
		main.local_player.global_position = wo(Vector3(0, 0.1, -1.6))
		await fk.zeig_fenster(self, wo(Vector3(0, 1.0, 0)))])
	main.shot_posen.append(["drachen", func():
		main.local_player.global_position = wo(Vector3(1.0, 0.1, -1.4))
		await get_tree().create_timer(0.4).timeout
		req_los(STANDARD)
		laenge = 13.0
		winkel = 0.75
		var p = main.local_player
		p.yaw = atan2(-_wind().x, -_wind().z)
		p.pitch = 0.35
		await get_tree().create_timer(1.2).timeout])
