extends "res://spassort.gd"
## Update 168 Eigene Flagge malen (v_25): Alle malen zusammen an einem Bild aus 24 mal 16 Kästchen. Jeder Strich ist sofort bei allen zu sehen,
## am Fahnenmast, auf den großen Camp-Toren, auf dem Aussichtsturm und am Mast vom Schiff.
## - Eimer am Fuß vom Fahnenmast [E] -> Team-Wappen -> "Eigene Flagge malen" (main._fill_wappen).
## - "Hissen!": Die Flaggen gehen überall herunter und wieder hoch, mit Fanfare. Das alte Wappen kommt mit einem Knopf zurück.
## Daten: main.prog.flagge {px: 384 Zeichen (Farbe 0 bis b), an: 1 = weht, wer: Name}

const PLATZ := AABB(Vector3(-0.6, 0, -0.55), Vector3(1.2, 0.9, 1.1))
const RINGE := [58.0]
const B := 24
const H := 16
const LEER := "7"
const FARBEN := [Color(0.13, 0.12, 0.15), Color(0.45, 0.28, 0.16), Color(0.83, 0.2, 0.17), Color(0.96, 0.52, 0.14), Color(1.0, 0.82, 0.2), Color(0.4, 0.72, 0.28), Color(0.13, 0.42, 0.25),
	Color(0.96, 0.94, 0.88), Color(0.35, 0.72, 0.92), Color(0.16, 0.32, 0.68), Color(0.52, 0.28, 0.66), Color(0.95, 0.55, 0.7)]
const TUCH := "shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D bild : source_color, filter_nearest;
void vertex() {
	float w = TIME * 3.2 + MODEL_MATRIX[3].x * 0.7;
	VERTEX += NORMAL * sin(w - UV.x * 6.0) * 0.14 * UV.x;
	VERTEX.y += sin(w * 0.7 - UV.x * 4.0) * 0.05 * UV.x - UV.x * UV.x * 0.08;
}
void fragment() {
	vec2 u = FRONT_FACING ? UV : vec2(1.0 - UV.x, UV.y);  // von beiden Seiten richtig herum
	ALBEDO = texture(bild, u).rgb * (0.86 + 0.14 * sin(UV.x * 12.0 - TIME * 3.2));
	ROUGHNESS = 0.95;
}"

var img: Image
var tex: ImageTexture
var stoff: ShaderMaterial
var traeger: Array = []         # [Knoten, altes Netz, unser Tuch]
var tore: Node3D
var alt_px := ""
var alt_an := false
# Malen
var farbe := 2
var fuellen := false
var spiegeln := false
var letzte := Vector2i(-1, -1)
var warten := {}                # Kästchen -> Farbe, geht gleich an den Host
var zurueck: Array = []         # je Strich {Kästchen: alte Farbe}
var strich := {}
var acc := 0.0
var leinwand: Control


func _init() -> void:
	_init_ort(6)


func px() -> String:
	var s := str(main.prog.get("flagge", {}).get("px", ""))
	return s if s.length() == B * H else LEER.repeat(B * H)


func hat() -> bool:
	return int(main.prog.get("flagge", {}).get("an", 0)) == 1


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_malen(wo_: PackedInt32Array, wie: PackedByteArray) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or wo_.size() != wie.size() or wo_.size() > B * H or not fk.steht_bei(s, node, 14.0):
		return
	for i in wo_.size():
		if wo_[i] < 0 or wo_[i] >= B * H or wie[i] >= FARBEN.size():
			return
	mal_fx.rpc(wo_, wie, main._pname(s))


## Weht die eigene Flagge (an) oder das alte Wappen?
@rpc("any_peer", "call_local", "reliable")
func req_hissen(an: bool) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or not fk.steht_bei(s, node, 14.0):
		return
	main.prog["flagge"] = {"px": px(), "an": int(an), "wer": main._pname(s)}
	main.sync_prog.rpc(main.prog)
	hissen_fx.rpc(an)
	if an:
		main._send_team(0, "%s hisst eure eigene Flagge! Sie weht jetzt auch auf den Toren, auf dem Turm und am Schiff." % main._pname(s))


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func mal_fx(wo_: PackedInt32Array, wie: PackedByteArray, wer: String) -> void:
	var p := px()
	for i in wo_.size():
		p[wo_[i]] = "%x" % wie[i]
	var d: Dictionary = main.prog.get("flagge", {}).duplicate()
	d.merge({"px": p, "an": int(d.get("an", 1)), "wer": wer}, true)
	main.prog["flagge"] = d
	_bild()


@rpc("authority", "call_local", "reliable")
func hissen_fx(an: bool) -> void:
	if headless:
		return
	_bild()
	var m: Vector3 = main.FLAG_POS
	main.play_sfx("fanfare" if an else "stoff", m + Vector3(0, 3, 0), 0.0)
	if not an:
		return
	for t in traeger:
		if is_instance_valid(t[0]) and (t[0] as Node3D).is_inside_tree():
			var f: Node3D = t[2]
			var y: float = f.get_meta("y")
			f.position.y = y - 1.8
			f.create_tween().tween_property(f, "position:y", y, 2.4).set_trans(Tween.TRANS_SINE)
	get_tree().create_timer(2.3).timeout.connect(func(): main.confetti_at(m + Vector3(0.8, 6.0, 0)))


## Farben in die Textur, Tücher zeigen oder verstecken. Rechnet nur, wenn sich etwas geändert hat
func _bild() -> void:
	if headless or img == null:
		return
	var p := px()
	if p != alt_px:
		alt_px = p
		for i in B * H:
			img.set_pixel(i % B, i / B, FARBEN[clampi(p[i].hex_to_int(), 0, FARBEN.size() - 1)])
		tex.update(img)
		if leinwand and is_instance_valid(leinwand):
			leinwand.queue_redraw()
	if hat() != alt_an:
		alt_an = hat()
		for t in traeger:
			if is_instance_valid(t[0]):
				_tausch(t)
		tore.visible = alt_an


func _tausch(t: Array) -> void:
	(t[0] as MeshInstance3D).mesh = null if alt_an else t[1]
	(t[2] as Node3D).visible = alt_an


func tuch(eltern: Node3D, breit: float, hoch_: float, lage: Transform3D) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(breit, hoch_)
	q.center_offset = Vector3(breit * 0.5, 0, 0)
	q.subdivide_width = 12
	q.subdivide_depth = 2
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = stoff
	mi.extra_cull_margin = 0.5
	mi.transform = lage
	mi.set_meta("y", lage.origin.y)
	eltern.add_child(mi)
	return mi


## Eine Fahne, die es schon gibt, trägt ab jetzt auch das eigene Bild (insel.schiff meldet den Wimpel an)
func an(alt: MeshInstance3D, lage: Transform3D, breit: float, hoch_: float) -> void:
	if headless or stoff == null:
		return
	traeger = traeger.filter(func(t): return is_instance_valid(t[0]))
	var t := [alt, alt.mesh, tuch(alt, breit, hoch_, lage)]
	traeger.append(t)
	_tausch(t)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "MalSachen"
	node.position = main.FLAG_POS + Vector3(1.05, 0, -0.1)
	main.add_child(node)
	fk.teil(node, "spass5", "MalSachen", Vector3.ZERO)
	node.visible = false
	if headless:
		return
	img = Image.create(B, H, false, Image.FORMAT_RGB8)
	img.fill(FARBEN[7])
	tex = ImageTexture.create_from_image(img)
	stoff = ShaderMaterial.new()
	stoff.shader = Shader.new()
	stoff.shader.code = TUCH
	stoff.set_shader_parameter("bild", tex)
	tore = Node3D.new()
	tore.name = "TorFlaggen"
	tore.visible = false
	main.add_child(tore)
	for v in main.campwege.TORE:
		if main.campwege.WAHRZEICHEN.has(v[0]):
			continue
		var a := deg_to_rad(float(v[2]))
		var dir := Vector3(cos(a), 0, sin(a))
		var t := Node3D.new()
		tore.add_child(t)
		t.position = main._flat(main.FIRE_POS) + dir * float(v[3])
		t.rotation.y = atan2(dir.x, dir.z)
		fk.rolle(t, 0.06, 2.3, Vector3(0, 6.4, 0), Color(0.45, 0.28, 0.14), 6)
		fk.rolle(t, 0.1, 0.12, Vector3(0, 7.6, 0), Color(0.95, 0.74, 0.25), 6)
		tuch(t, 1.8, 1.2, Transform3D(Basis(), Vector3(0.05, 6.85, 0)))


func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty():
		return
	if node.visible != offen():
		node.visible = offen()
	if headless:
		return
	acc += delta
	if acc < 0.1:
		return
	acc = 0.0
	if traeger.is_empty() and main.band.has("flag") and main.bauwerk.fahne:  # steht erst, wenn das Camp fertig ist
		an(main.band.flag, Transform3D(Basis(), Vector3(-1.2, 0, 0)), 2.4, 1.6)
		an(main.bauwerk.fahne, Transform3D(Basis(), Vector3(0, -0.1, 0)), 2.1, 1.4)
	_bild()
	if not warten.is_empty():
		req_malen.rpc_id(1, PackedInt32Array(warten.keys()), PackedByteArray(warten.values()))
		warten = {}


# ---------------------------------------------------------------- Malen

func _setze(i: int, f: int) -> void:
	var alt := px()[i].hex_to_int()
	if warten.has(i):
		alt = warten[i]
	if alt == f:
		return
	if not strich.has(i):
		strich[i] = alt
	warten[i] = f


func _tupfer(c: Vector2i) -> void:
	if c.x < 0 or c.y < 0 or c.x >= B or c.y >= H:
		return
	for s in ([c, Vector2i(B - 1 - c.x, c.y)] if spiegeln else [c]):
		if fuellen:
			for i in flaeche(px(), s):
				_setze(i, farbe)
		else:
			_setze(s.x + s.y * B, farbe)


## Alle Kästchen gleicher Farbe, die zusammenhängen
static func flaeche(p: String, c: Vector2i) -> Array:
	var ziel := p[c.x + c.y * B]
	var offen_ := [c]
	var da := {}
	while not offen_.is_empty():
		var q: Vector2i = offen_.pop_back()
		var i := q.x + q.y * B
		if q.x < 0 or q.y < 0 or q.x >= B or q.y >= H or da.has(i) or p[i] != ziel:
			continue
		da[i] = true
		offen_.append_array([q + Vector2i.LEFT, q + Vector2i.RIGHT, q + Vector2i.UP, q + Vector2i.DOWN])
	return da.keys()


func _maus(ev: InputEvent) -> void:
	var gr := leinwand.size.x / B
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			strich = {}
			letzte = Vector2i((ev.position / gr).floor())
			_tupfer(letzte)
		else:
			letzte = Vector2i(-1, -1)
			if not strich.is_empty():
				zurueck.append(strich)
				zurueck = zurueck.slice(-30)
				strich = {}
		leinwand.accept_event()
	elif ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT and letzte.x >= 0 and not fuellen:
		var c := Vector2i((ev.position / gr).floor())
		var n := maxi(absi(c.x - letzte.x), absi(c.y - letzte.y))
		for k in n:  # schnelle Striche ohne Lücken
			_tupfer(Vector2i((Vector2(letzte).lerp(Vector2(c), (k + 1.0) / n)).round()))
		letzte = c
		leinwand.accept_event()


func _zurueck() -> void:
	if zurueck.is_empty():
		return
	warten.merge(zurueck.pop_back(), true)


func _leeren() -> void:
	strich = {}
	for i in B * H:
		_setze(i, farbe)
	zurueck.append(strich)
	strich = {}


func _malen(c: Control) -> void:
	c.draw_texture_rect(tex, Rect2(Vector2.ZERO, c.size), false)
	var gr := c.size.x / B
	for x in B + 1:
		c.draw_line(Vector2(x * gr, 0), Vector2(x * gr, c.size.y), Color(0, 0, 0, 0.32 if x == B / 2 else 0.1), 1.0)
	for y in H + 1:
		c.draw_line(Vector2(0, y * gr), Vector2(c.size.x, y * gr), Color(0, 0, 0, 0.1), 1.0)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "EIGENE FLAGGE"
	var gr := clampi(int((main.ui_root.size.y / g.groesse() - (365.0 if g.breitbild() else 480.0)) / H), 13, 30)
	var fr: GridContainer = g.raster(body, FARBEN.size())  # die Farben stehen über dem Bild, damit sie auch auf kleinen Bildschirmen zu sehen sind
	var teile: Array = g.zwei_spalten(body, 0.0)
	var rahmen: PanelContainer = main._card(teile[0])
	rahmen.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leinwand = Control.new()
	leinwand.custom_minimum_size = Vector2(B, H) * gr
	leinwand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	leinwand.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leinwand.mouse_default_cursor_shape = Control.CURSOR_CROSS
	leinwand.draw.connect(_malen.bind(leinwand))
	leinwand.gui_input.connect(_maus)
	rahmen.add_child(leinwand)
	fr.add_theme_constant_override("h_separation", 6)
	fr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in FARBEN.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(52, 52)
		b.set_meta("finger", main.FINGER_ENG)
		b.focus_mode = Control.FOCUS_NONE
		var sb := StyleBoxFlat.new()
		sb.bg_color = FARBEN[i]
		sb.set_corner_radius_all(10)
		sb.corner_detail = 1
		sb.set_border_width_all(7 if farbe == i else 3)
		sb.border_color = Color(1, 0.75, 0.15) if farbe == i else Color(0.2, 0.12, 0.05)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func():
			farbe = i
			main._fill_overlay())
		fr.add_child(b)
	var kr: Container
	if g.breitbild():  # Handy: die Knöpfe neben dem Bild, "Hissen!" lag sonst unter dem Rand
		kr = g.raster(teile[1], 2)
	else:
		kr = main._row(body)
		kr.alignment = BoxContainer.ALIGNMENT_CENTER
	var neu: Callable = main._fill_overlay
	g.knopf(kr, "Füllen: an" if fuellen else "Füllen: aus", true, func():
		fuellen = not fuellen
		neu.call())
	g.knopf(kr, "Spiegeln: an" if spiegeln else "Spiegeln: aus", true, func():
		spiegeln = not spiegeln
		neu.call())
	g.knopf(kr, "Zurück", true, _zurueck)
	g.knopf(kr, "Alles in dieser Farbe", true, _leeren)
	if not g.breitbild():
		kr = main._row(body)
		kr.alignment = BoxContainer.ALIGNMENT_CENTER
	g.knopf(kr, "Hissen!", true, func():
		req_hissen.rpc_id(1, true)
		main.open_overlay("")).theme_type_variation = "LosKnopf"
	g.knopf(kr, "Altes Wappen zeigen", hat(), func():
		req_hissen.rpc_id(1, false)
		main.open_overlay("wappen"))
	if g.breitbild():
		kr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for b in kr.get_children():
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var da = main.prog.get("flagge")
	main.prog.erase("flagge")
	var lp = main.local_player
	var ort: Vector3 = lp.global_position
	var merk = main.prog.get("spass169")
	main.prog["spass169"] = {"da": ["flagge"], "t": 0.0}
	lp.global_position = node.global_position
	req_malen(PackedInt32Array([0, 25]), PackedByteArray([2, 11]))
	if px()[0] != "2" or px()[25] != "b" or px()[1] != LEER or not hat():
		f.append("flagge malen %s" % px().left(30))
	req_malen(PackedInt32Array([999]), PackedByteArray([2]))
	req_malen(PackedInt32Array([3]), PackedByteArray([99]))
	if px()[3] != LEER or px().length() != B * H:
		f.append("flagge prüft nicht")
	if flaeche(px(), Vector2i(5, 5)).size() != B * H - 2:
		f.append("flagge füllen")
	req_hissen(false)
	if hat():
		f.append("flagge altes Wappen")
	lp.global_position = ort
	for z in [["flagge", da], ["spass169", merk]]:
		if z[1] == null:
			main.prog.erase(z[0])
		else:
			main.prog[z[0]] = z[1]
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["fl_mast", func():
		ma.day_time = 0.42
		var p := ""
		for y in H:
			for x in B:
				var d := Vector2(x - 11.5, (y - 7.5) * 1.1).length()
				var c := 9 if y < 11 else 6
				if d < 5.4:
					c = 4
				if d < 5.4 and (y == 6 and x in [9, 14] or y == 9 and x > 9 and x < 14):
					c = 0
				if x < 2 or x > 21:
					c = 2
				p += "%x" % c
		ma.prog["flagge"] = {"px": p, "an": 1, "wer": "Adrian"}
		ma._pose(ma.FLAG_POS + Vector3(1.0, 0.4, 7.5), ma.FLAG_POS + Vector3(0.6, 0, 0), 0.38)
		await get_tree().create_timer(1.5).timeout])
	ma.shot_posen.append(["fl_malen", func(): await fk.zeig_fenster(self, node.global_position)])
	ma.shot_posen.append(["fl_turm", func():
		ma.prog["bauwerk"] = {"stufe": 8}
		await get_tree().create_timer(1.0).timeout
		var fa: Vector3 = ma.bauwerk.fahne.global_position
		ma._pose(fa * Vector3(1, 0, 1) + Vector3(-4, 1.0, 12), fa, 0.0)
		var c := Camera3D.new()
		ma.add_child(c)
		c.global_position = fa + Vector3(3.5, 0.6, 7.0)
		c.look_at(fa + Vector3(0.8, -0.8, 0))
		c.make_current()
		get_tree().create_timer(3.0).timeout.connect(ma.local_player.cam.make_current)
		await get_tree().create_timer(1.2).timeout])
