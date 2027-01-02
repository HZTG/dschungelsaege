extends Node
## Update 132 Ein Buch vor den Augen zum Durchblättern (wie das Tipps-Buch), für Blätter-Album und Foto-Album.
## zeigen(farbe, anzahl, fuellen, marken): fuellen(seite: Control, i) malt die Seite i, marken = [[Knopf-Text, Seite], ...].
## Blättern: A / D, Mausrad, Klick links/rechts oder die Knöpfe. [E] klappt zu.

const LEISTE := 112.0    # so hoch ist die Knopf-Leiste am Handy samt Abstand zum Rand
const LEISTE_PC := 92.0
const SEITE := Vector2(600, 800)  # so rechnen alle Bücher

var main: Node
var headless := DisplayServer.get_name() == "headless"
var aktiv := false
var anzahl := 0
var fuellen: Callable
var spread := 0
var halter: Node3D
var blatt: Node3D
var vps: Array = []      # linke, rechte Seite
var qs: Array = []       # linke, rechte, Blatt vorn, Blatt hinten
var flip := false
var layer: CanvasLayer
var schrift: FontFile    # eigene Kopien: so scharf, wie die Seite gerade groß ist
var schrift_fett: FontFile


func zeigen(farbe: Color, n: int, f: Callable, marken: Array, seite := 0) -> void:
	var __a := Time.get_ticks_usec()
	_x_zeigen(farbe, n, f, marken, seite)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  buch.zeigen"] = int(main.mt_log.get("  buch.zeigen", 0)) + __k


func _x_zeigen(farbe: Color, n: int, f: Callable, marken: Array, seite := 0) -> void:
	var p = main.local_player
	if p == null or main.overlay_kind != "":
		return
	main.open_overlay("tippbuch")  # diese Art zeigt kein Fenster-Blatt, nur das Ding vor den Augen
	aktiv = true
	anzahl = n
	fuellen = f
	spread = clampi(seite / 2, 0, maxi(0, (n - 1) / 2))
	p.model.visible = false
	p.view_pivot.visible = false
	halter = Node3D.new()
	p.cam.add_child(halter)
	halter.position = Vector3(0, -0.5, -0.52)
	vps = [_vp(), _vp()]
	for sx in [-1.0, 1.0]:
		var cv := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.37, 0.49, 0.012)
		cv.mesh = bm
		cv.material_override = main._mat(farbe)
		cv.position = Vector3(0.185 * sx, 0, -0.012)
		halter.add_child(cv)
	blatt = Node3D.new()
	blatt.position.z = 0.002
	halter.add_child(blatt)
	qs = [_quad(-0.172, halter), _quad(0.172, halter), _quad(0.172, blatt), _quad(0.172, blatt)]
	qs[3].rotation.y = PI
	blatt.visible = false
	neu()
	if not headless:
		_tex(0, vps[0].get_texture())
		_tex(1, vps[1].get_texture())
	var hoch := einpassen(halter)
	if not main.ui_root.resized.is_connected(_rand_neu):
		main.ui_root.resized.connect(_rand_neu)
	_leiste(marken)
	halter.create_tween().tween_property(halter, "position:y", hoch, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.play_sfx("papier", null, -8.0, 0.8)


## Das Buch füllt die Höhe zwischen Bildrand und Knopf-Leiste, auch wenn die wegen runder Ecken höher sitzt. Gibt die Höhe zurück
func einpassen(h: Node3D) -> float:
	var bild: Vector2 = main.get_viewport().get_visible_rect().size
	var ganz := bild.y
	var frei: Rect2 = main.ui_root.get_global_rect()
	var oben := (frei.position.y + 6.0) / ganz
	var unten := (frei.end.y - (LEISTE if main.mobile else LEISTE_PC)) / ganz
	var sicht: float = 2.0 * -h.position.z * tan(deg_to_rad(main.local_player.cam.fov * 0.5))
	h.scale = Vector3.ONE * minf((unten - oben) * sicht / 0.49, sicht * bild.x / ganz * 0.96 / 0.74)  # schmales Bild: beide Seiten müssen nebeneinander passen
	return (0.5 - (oben + unten) * 0.5) * sicht


func _rand_neu() -> void:
	if aktiv and is_instance_valid(halter):
		halter.position.y = einpassen(halter)


## Schrift fürs Buch, so fein wie der Bildschirm. menues.gd ruft das schon beim Laden auf, beim ersten Aufschlagen hielt es das Bild an
func schriften() -> float:
	var __a := Time.get_ticks_usec()
	var __r = _x_schriften()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  buch.schriften"] = int(main.mt_log.get("  buch.schriften", 0)) + __k
	return __r


func _x_schriften() -> float:
	var fein := clampf(ceilf(main.get_window().size.y * 0.85 / SEITE.y * 2.0) * 0.5, 1.0, 3.0)
	if schrift == null:
		schrift = main.ZEICHEN.an(main.font_med.duplicate())
		schrift_fett = main.ZEICHEN.an(main.font_bold.duplicate())
	for f in [schrift, schrift_fett]:
		main.ZEICHEN.scharf(f, fein)
		f.get_string_size("Aa", HORIZONTAL_ALIGNMENT_LEFT, -1, 25)
	return fein


## Eine Buchseite als Bild, so fein wie der Bildschirm: gerechnet wird immer mit 600 x 800
func _vp() -> SubViewport:
	var __a := Time.get_ticks_usec()
	var __r = _x__vp()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  buch._vp"] = int(main.mt_log.get("  buch._vp", 0)) + __k
	return __r


func _x__vp() -> SubViewport:
	var fein := schriften()
	var v := SubViewport.new()
	v.size = Vector2i(SEITE * fein)
	v.size_2d_override = Vector2i(SEITE)
	v.size_2d_override_stretch = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR  # sonst Striche an den Buchstaben
	add_child(v)
	return v


func _quad(x: float, parent: Node3D) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.34, 0.453)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	q.material_override = m
	q.set_meta("eigen", true)  # Update 129: eigenes Material, nicht mit Zwillingen teilen
	q.position.x = x
	parent.add_child(q)
	return q


func _tex(i: int, tex: Texture2D) -> void:
	(qs[i].material_override as StandardMaterial3D).albedo_texture = tex


## beide offenen Seiten neu malen (auch wenn ein Bild nachkommt)
func neu() -> void:
	var __a := Time.get_ticks_usec()
	_x_neu()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  buch.neu"] = int(main.mt_log.get("  buch.neu", 0)) + __k


func _x_neu() -> void:
	if not aktiv or vps.is_empty():
		return
	for k in 2:
		var vp: SubViewport = vps[k]
		for c in vp.get_children():
			c.queue_free()
		var i := spread * 2 + k
		var bg := Panel.new()
		bg.size = SEITE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.96, 0.91, 0.76)
		sb.border_color = Color(0.72, 0.58, 0.36)
		sb.set_border_width_all(3)
		bg.add_theme_stylebox_override("panel", sb)
		vp.add_child(bg)
		var falz := ColorRect.new()  # Schatten am Buchrücken
		falz.color = Color(0.35, 0.22, 0.1, 0.16)
		falz.size = Vector2(22, SEITE.y)
		falz.position.x = SEITE.x - 22 if k == 0 else 0
		bg.add_child(falz)
		if i < anzahl:
			text(bg, "- %d -" % (i + 1), Rect2(0, 748, 600, 30), 20, Color(0.38, 0.26, 0.13))
			fuellen.call(bg, i)


## So groß wie möglich im Feld: bis zu einem Viertel größer als gewünscht, und kleiner, wenn der Text (Englisch) sonst übersteht
func _passend(s: String, r: Rect2, gr: int, f: Font) -> int:
	var __a := Time.get_ticks_usec()
	var __r = _x__passend(s, r, gr, f)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  buch._passend"] = int(main.mt_log.get("  buch._passend", 0)) + __k
	return __r


func _x__passend(s: String, r: Rect2, gr: int, f: Font) -> int:
	if r.size.y <= 0.0:
		return gr
	var t := tr(s)
	var g := int(gr * 0.6)
	var zu_gross := int(gr * 1.25) + 1
	while zu_gross - g > 1:  # halbieren statt jede Größe zu messen: eine volle Seite hielt das Bild 100 ms an
		var n := (g + zu_gross) / 2
		var m := f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, n, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
		if m.x <= r.size.x and m.y <= r.size.y * (1.0 if n > gr else 1.3):  # enge einzeilige Felder: die Schrift darf oben und unten etwas überstehen
			g = n
		else:
			zu_gross = n
	return g


## Schrift auf einer Seite (Rechteck in Seiten-Pixeln, 600 x 800)
func text(seite: Control, s: String, r: Rect2, groesse: int, col := Color(0.25, 0.15, 0.06), fett := false, mitte := true) -> Label:
	var l := Label.new()
	var f := schrift_fett if fett else schrift
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", _passend(s, r, groesse, f))
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if mitte:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = r.size.x  # erst Umbruch, dann Text, sonst wird die Zeile endlos
	l.text = s
	l.position = r.position
	l.size = r.size
	seite.add_child(l)
	return l


func bild(seite: Control, tex: Texture2D, r: Rect2, farbe := Color.WHITE, dreh := 0.0, weich := false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if weich else CanvasItem.TEXTURE_FILTER_NEAREST
	t.position = r.position
	t.size = r.size
	t.pivot_offset = r.size * 0.5
	t.rotation = dreh
	t.modulate = farbe
	seite.add_child(t)
	return t


func _leiste(marken: Array) -> void:
	var __a := Time.get_ticks_usec()
	_x__leiste(marken)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  buch._leiste"] = int(main.mt_log.get("  buch._leiste", 0)) + __k


func _x__leiste(marken: Array) -> void:
	layer = CanvasLayer.new()
	layer.layer = 20
	main.add_child(layer)
	var box: HBoxContainer = main.guistil.fuss(layer)
	var kn := [["<  Zurück", func(): blaettern(-1)]]
	for m in marken:
		kn.append([str(m[0]), m[1] if m[1] is Callable else func(): blaettern(int(m[1]) / 2 - spread)])
	kn.append(["Weiter  >", func(): blaettern(1)])
	kn.append(["Schließen  [E]", func(): main.open_overlay("")])
	for k in kn:
		(main._btn(box, k[0], true, k[1]) as Button).custom_minimum_size = Vector2(96 if main.mobile else 110, 46)


func blaettern(d: int) -> void:
	var ziel := clampi(spread + d, 0, maxi(0, (anzahl - 1) / 2))
	if ziel == spread or flip or not aktiv:
		return
	main.play_sfx("papier", null, -6.0, 1.0)
	if headless:
		spread = ziel
		neu()
		return
	var tl := ImageTexture.create_from_image(vps[0].get_texture().get_image())
	var tr := ImageTexture.create_from_image(vps[1].get_texture().get_image())
	spread = ziel
	neu()
	flip = true
	blatt.visible = true
	if d > 0:  # Blatt hebt sich rechts und legt sich links ab
		_tex(0, tl)
		_tex(2, tr)
		_tex(3, vps[0].get_texture())
		blatt.rotation.y = 0.0
	else:
		_tex(1, tr)
		_tex(3, tl)
		_tex(2, vps[1].get_texture())
		blatt.rotation.y = -PI
	var tw := blatt.create_tween()
	tw.tween_property(blatt, "rotation:y", -PI if d > 0 else 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		flip = false
		if aktiv:
			blatt.visible = false
			_tex(0, vps[0].get_texture())
			_tex(1, vps[1].get_texture()))


func _process(_delta: float) -> void:
	if aktiv and main.overlay_kind != "tippbuch":
		zu()


func zu() -> void:
	aktiv = false
	flip = false
	halter.queue_free()
	layer.queue_free()
	for v in vps:
		v.queue_free()
	vps = []
	qs = []
	var p = main.local_player
	if p:
		p.model.visible = not p.first_person
		p.view_pivot.visible = p.first_person


func _unhandled_input(event: InputEvent) -> void:
	if not aktiv:
		return
	var d := 0
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_DOWN:
				d = 1
			MOUSE_BUTTON_WHEEL_UP:
				d = -1
			MOUSE_BUTTON_LEFT:
				d = 1 if event.position.x > get_viewport().get_visible_rect().size.x * 0.5 else -1
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_D, KEY_RIGHT]:
			d = 1
		elif event.physical_keycode in [KEY_A, KEY_LEFT]:
			d = -1
	if d != 0:
		blaettern(d)
		get_viewport().set_input_as_handled()
