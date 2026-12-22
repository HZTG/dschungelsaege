extends Node
## Update 107 GUI-Stil-Runde (Adrian: "GUIs im Holz-Stil, aber hübscher, größer, mehr Formen rein").
## Gemeinsame Stil-Helfer für alle alten Overlay-Fenster (Vorbild: upgfenster.gd):
## Holzbrett mit Messing-Nieten und abgeschrägten Ecken, Medaillon-Kopf, Holz-Plakette als Titel,
## Papier-Kacheln mit Kanten, Knöpfe mit Sockel, die sich beim Drücken sichtbar eindrücken.
## Dazu das neue Fabrik-Fenster (Produktionskette oben, eine Kachel pro Maschine).
## Low-poly-Look: Ecken sind abgeschrägt (corner_detail 1), Medaillons sind Achtecke.

var main: Node
const INK := Color(0.24, 0.14, 0.06)
const DUNKEL := Color(0.13, 0.07, 0.03)
const GOLD := Color(1.0, 0.8, 0.35)
const CREME := Color(1.0, 0.95, 0.82)
const GRUEN := Color(0.2, 0.5, 0.13)
const ROT := Color(0.62, 0.22, 0.1)
const BREITE := 760.0          # alte Fenster werden breiter (Adrian: "größer")

var theme: Theme
var _brett: StyleBoxTexture
var umgebaut := false
var kopf_med: Control          # Medaillon um overlay_icon


# ================================================================ Fenster-Rahmen

## aus main.open_overlay: beim ersten Mal das alte Fenster-Blatt umbauen, danach nur das Medaillon auffrischen
func fenster(kind: String) -> void:
	if main.overlay == null or kind == "":
		return
	if not umgebaut:
		_umbauen()
	kopf_med.queue_redraw()


func _umbauen() -> void:
	umgebaut = true
	var m = main
	var ov: PanelContainer = m.overlay
	ov.add_theme_stylebox_override("panel", brett())
	ov.theme = stil_theme()
	ov.custom_minimum_size.x = BREITE
	ov.set_meta("guistil", true)
	# Kopf: Icon in ein Achteck-Medaillon, Titel auf eine Holz-Plakette, Geld auf ein Schild
	var head: Control = m.overlay_icon.get_parent()
	var idx: int = m.overlay_icon.get_index()
	kopf_med = _med_rahmen(GOLD, 96)
	kopf_med.draw.connect(func():
		if not m.overlay_icon.visible:  # kein Bild: Anfangsbuchstabe des Fensters
			var t: String = tr(m.overlay_title.text).strip_edges().left(1)
			var f: Font = m.font_bold
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
			kopf_med.draw_string(f, Vector2(48 - w * 0.5, 63), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, INK))
	head.add_child(kopf_med)
	head.move_child(kopf_med, idx)
	m.overlay_icon.reparent(kopf_med, false)
	m.overlay_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in [SIDE_LEFT, SIDE_TOP]:
		m.overlay_icon.set_offset(s, 15)
	for s in [SIDE_RIGHT, SIDE_BOTTOM]:
		m.overlay_icon.set_offset(s, -15)
	m.overlay_icon.custom_minimum_size = Vector2.ZERO
	var ban: PanelContainer = m.overlay_title.get_parent()
	ban.add_theme_stylebox_override("panel", schild(Color(0.26, 0.14, 0.06), GOLD, 22, 8))
	m.overlay_title.add_theme_font_size_override("font_size", 34)
	m.overlay_title.add_theme_constant_override("outline_size", 8)
	m.overlay_title.add_theme_color_override("font_outline_color", DUNKEL)
	m.overlay_title.add_theme_color_override("font_color", Color(1.0, 0.93, 0.75))
	var geld := PanelContainer.new()
	geld.add_theme_stylebox_override("panel", schild(Color(0.2, 0.11, 0.04), Color(0.95, 0.72, 0.25), 14, 4))
	geld.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gi: int = m.overlay_money.get_index()
	head.add_child(geld)
	head.move_child(geld, gi)
	m.overlay_money.reparent(geld, false)
	# Hilfe-Satz als dunkles Band mit goldenem Strich (ein Satz: "Was mache ich hier?")
	var hb := schild(Color(0.1, 0.05, 0.02, 0.5), GOLD, 14, 8)
	hb.set_border_width_all(0)
	hb.border_width_left = 5
	m.overlay_help.add_theme_stylebox_override("normal", hb)
	m.overlay_help.custom_minimum_size.x = BREITE - 80.0


## Holzbrett: Bretter mit Fugen und Maserung, dicker Rahmen mit heller Kante, abgeschrägte Ecken, Messing-Nieten
func brett() -> StyleBoxTexture:
	if _brett:
		return _brett
	const R := 10   # Rahmenbreite (Pixel vor dem Hochskalieren)
	const N := 56   # R + 36 (drei Bretter, kachelt sauber) + R
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var holz := [Color(0.34, 0.21, 0.11), Color(0.3, 0.18, 0.09), Color(0.36, 0.23, 0.12)]
	for y in N:
		for x in N:
			var yy := posmod(y - R, 36)
			var xx := posmod(x - R, 36)
			var brett_nr := yy / 12
			var c: Color = holz[brett_nr]
			var h := (xx * 7 + yy * 13 + brett_nr * 5) % 17
			if h < 2:
				c = c.darkened(0.12)  # Maserung
			elif h == 9:
				c = c.lightened(0.05)
			if yy % 12 == 0:
				c = Color(0.16, 0.09, 0.04)  # Fuge
			var rand := mini(mini(x, y), mini(N - 1 - x, N - 1 - y))
			if rand < R:
				c = Color(0.27, 0.15, 0.07) if (x + y) % 9 != 0 else Color(0.23, 0.13, 0.06)
				if rand < 2:
					c = DUNKEL
				elif rand == 2:
					c = Color(0.55, 0.36, 0.18)  # helle Kante außen
				elif rand == R - 1:
					c = Color(0.12, 0.06, 0.02)  # Schatten zum Brett hin
			# abgeschrägte Ecken (Kanten statt rund)
			var ex := mini(x, N - 1 - x)
			var ey := mini(y, N - 1 - y)
			if ex + ey < 5:
				c = Color(0, 0, 0, 0)
			elif ex + ey < 7:
				c = DUNKEL
			img.set_pixel(x, y, c)
	for p in [Vector2i(5, 5), Vector2i(N - 6, 5), Vector2i(5, N - 6), Vector2i(N - 6, N - 6)]:  # Messing-Nieten
		for d in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
			img.set_pixelv(p + d, Color(0.95, 0.76, 0.32))
		img.set_pixelv(p + Vector2i(-1, -1), Color(1, 0.95, 0.7))
		img.set_pixelv(p + Vector2i(1, 0), Color(0.35, 0.22, 0.06))
		img.set_pixelv(p + Vector2i(0, 1), Color(0.35, 0.22, 0.06))
	img.resize(N * 2, N * 2, Image.INTERPOLATE_NEAREST)  # grobe Pixel wie die Welt-Texturen
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.set_texture_margin_all(R * 2)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.content_margin_left = 32
	sb.content_margin_right = 32
	sb.content_margin_top = 26
	sb.content_margin_bottom = 24
	_brett = sb
	return sb


## Schild/Plakette mit abgeschrägten Ecken
func schild(bg: Color, rand: Color, radius: int, breite: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = rand
	sb.set_border_width_all(maxi(2, breite / 2))
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 1
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(2, 3)
	return sb


## Papier-Kachel (ersetzt die flache Karte): Kanten, Tinten-Rand, dicker Rand unten wie ein Stapel
func kachel_sb(style := "card") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = {"card": Color(0.96, 0.91, 0.78), "card_off": Color(0.78, 0.74, 0.67), "card_max": Color(1.0, 0.88, 0.52)}.get(style, Color(0.96, 0.91, 0.78))
	sb.border_color = {"card_max": Color(0.6, 0.4, 0.08)}.get(style, Color(0.36, 0.22, 0.1))
	sb.set_border_width_all(3)
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(12)
	sb.corner_detail = 1
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(2, 3)
	return sb


## Theme nur für das Fenster: Knöpfe mit Sockel, beim Drücken sinkt der Knopf 4 px ein
func stil_theme() -> Theme:
	if theme:
		return theme
	var th := Theme.new()
	var knopf := func(bg: Color, rand: Color, unten: int) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = rand
		sb.set_border_width_all(3)
		sb.border_width_bottom = unten
		sb.set_corner_radius_all(10)
		sb.corner_detail = 1
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		sb.content_margin_top = 9
		sb.content_margin_bottom = 9
		return sb
	var n: StyleBoxFlat = knopf.call(Color(0.98, 0.72, 0.24), Color(0.32, 0.16, 0.04), 8)
	var h: StyleBoxFlat = knopf.call(Color(1.0, 0.84, 0.4), Color(0.32, 0.16, 0.04), 8)
	var p: StyleBoxFlat = knopf.call(Color(0.86, 0.56, 0.14), Color(0.32, 0.16, 0.04), 4)
	p.expand_margin_top = -4.0  # eingedrückt: oben 4 px tiefer, Sockel kleiner
	p.content_margin_top = 13
	var d: StyleBoxFlat = knopf.call(Color(0.46, 0.4, 0.33), Color(0.26, 0.2, 0.14), 6)
	for typ in ["Button", "SmallButton"]:
		th.set_stylebox("normal", typ, n)
		th.set_stylebox("hover", typ, h)
		th.set_stylebox("pressed", typ, p)
		th.set_stylebox("hover_pressed", typ, p)
		th.set_stylebox("disabled", typ, d)
		th.set_stylebox("focus", typ, StyleBoxEmpty.new())
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			th.set_color(c, typ, Color(0.22, 0.1, 0.0))
		th.set_color("font_disabled_color", typ, Color(0.82, 0.78, 0.72))
		th.set_font("font", typ, main.font_bold)
	th.set_type_variation("SmallButton", "Button")
	th.set_font_size("font_size", "Button", 20)
	th.set_font_size("font_size", "SmallButton", 15)
	# Zweitrangige Knöpfe (Schließen-X): dunkles Holz mit Goldrand, rot beim Drüberfahren
	th.set_type_variation("GhostButton", "Button")
	var gn: StyleBoxFlat = knopf.call(Color(0.22, 0.12, 0.05), Color(0.85, 0.65, 0.25), 6)
	var gh: StyleBoxFlat = knopf.call(Color(0.62, 0.2, 0.1), Color(1.0, 0.8, 0.35), 6)
	var gp: StyleBoxFlat = knopf.call(Color(0.5, 0.15, 0.08), Color(1.0, 0.8, 0.35), 3)
	gp.expand_margin_top = -3.0
	for s in [["normal", gn], ["hover", gh], ["pressed", gp], ["hover_pressed", gp], ["disabled", gn], ["focus", StyleBoxEmpty.new()]]:
		th.set_stylebox(s[0], "GhostButton", s[1])
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		th.set_color(c, "GhostButton", Color(1, 0.9, 0.6))
	# Reiter: dunkles Holz, der aktive leuchtet golden
	th.set_type_variation("TabButton", "Button")
	var tn: StyleBoxFlat = knopf.call(Color(0.3, 0.17, 0.08), Color(0.16, 0.08, 0.03), 5)
	var ta: StyleBoxFlat = knopf.call(Color(0.98, 0.78, 0.32), Color(0.32, 0.16, 0.04), 5)
	for s in [["normal", tn], ["hover", ta], ["pressed", ta], ["hover_pressed", ta], ["disabled", tn], ["focus", StyleBoxEmpty.new()]]:
		th.set_stylebox(s[0], "TabButton", s[1])
	for c in ["font_color", "font_focus_color"]:
		th.set_color(c, "TabButton", Color(1, 0.92, 0.75))
	for c in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		th.set_color(c, "TabButton", Color(0.22, 0.1, 0.0))
	# Schalter und Häkchen behalten ihr eigenes Aussehen (sonst erben sie den Knopf-Sockel)
	for typ in ["CheckButton", "CheckBox"]:
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			th.set_stylebox(s, typ, StyleBoxEmpty.new())
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			th.set_color(c, typ, Color(1, 0.95, 0.85))
	theme = th
	return th


# ================================================================ Formen

func _achteck(mitte: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		pts.append(mitte + Vector2(cos(a), sin(a)) * r)
	return pts


## Achteck-Medaillon (ohne Inhalt); gr = Kantenlänge des Quadrats
func _med_rahmen(farbe: Color, gr: int) -> Control:
	var m := Control.new()
	m.custom_minimum_size = Vector2(gr, gr)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.draw.connect(func():
		var c := Vector2(gr, gr) * 0.5
		var r := gr * 0.5 / cos(PI / 8.0) - 1.0
		m.draw_colored_polygon(_achteck(c + Vector2(2, 3), r), Color(0, 0, 0, 0.35))  # Schatten
		m.draw_colored_polygon(_achteck(c, r), DUNKEL)
		m.draw_colored_polygon(_achteck(c, r - 4.0), farbe.darkened(0.15))
		m.draw_colored_polygon(_achteck(c, r - 9.0), farbe.lerp(CREME, 0.6))
		var glanz := _achteck(c, r - 9.0)  # heller Schein oben links
		m.draw_colored_polygon(PackedVector2Array([glanz[4], glanz[5], glanz[6], c]), Color(1, 1, 1, 0.25))
		for i in 8:  # Nieten auf dem Ring
			var a := TAU * i / 8.0
			m.draw_circle(c + Vector2(cos(a), sin(a)) * (r - 6.5), 1.8, Color(1, 0.92, 0.6)))
	return m


## Medaillon mit Bild; stufe >= 0 setzt ein kleines Stufen-Schild unten rechts dran
func medaillon(icon: String, farbe := GOLD, gr := 72, stufe := -1) -> Control:
	var m := _med_rahmen(farbe, gr)
	var tr := TextureRect.new()
	tr.texture = main.icon_tex(icon)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rand := gr * 0.17
	tr.offset_left = rand
	tr.offset_top = rand
	tr.offset_right = -rand
	tr.offset_bottom = -rand
	m.add_child(tr)
	if stufe >= 0:
		var b := Control.new()
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.position = Vector2(gr - 26, gr - 24)
		b.size = Vector2(30, 26)
		b.draw.connect(func():  # Schild-Form: oben gerade, unten spitz
			var s := PackedVector2Array([Vector2(0, 0), Vector2(30, 0), Vector2(30, 16), Vector2(15, 26), Vector2(0, 16)])
			b.draw_colored_polygon(s, DUNKEL)
			var i := PackedVector2Array([Vector2(3, 3), Vector2(27, 3), Vector2(27, 14), Vector2(15, 22), Vector2(3, 14)])
			b.draw_colored_polygon(i, Color(0.62, 0.2, 0.1) if stufe == 0 else GOLD.darkened(0.1))
			var t := str(stufe)
			var f: Font = main.font_bold
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			b.draw_string(f, Vector2(15 - w * 0.5, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CREME if stufe == 0 else INK))
		m.add_child(b)
	return m


func _label(parent: Node, text: String, gr: int, col: Color, fett := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", gr)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)
	if fett:
		l.add_theme_font_override("font", main.font_bold)
	parent.add_child(l)
	return l


## Kachel: Medaillon | Name, Zeilen (BBCode) | Knöpfe darunter.  knoepfe = [[text, aktiv, Callable], ...]
func kachel(parent: Node, icon: String, farbe: Color, titel: String, text: String, knoepfe: Array, style := "card", stufe := -1) -> PanelContainer:
	var k := PanelContainer.new()
	k.add_theme_stylebox_override("panel", kachel_sb(style))
	k.custom_minimum_size = Vector2(340, 0)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k.set_meta("parch", true)
	parent.add_child(k)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	k.add_child(h)
	h.add_child(medaillon(icon, farbe, 76, stufe))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_label(v, titel, 21, INK, true)
	if text != "":
		var tx := RichTextLabel.new()
		tx.bbcode_enabled = true
		tx.fit_content = true
		tx.scroll_active = false
		tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tx.custom_minimum_size = Vector2(220, 0)
		tx.add_theme_color_override("default_color", INK)
		tx.add_theme_font_size_override("normal_font_size", 16)
		tx.add_theme_font_size_override("bold_font_size", 17)
		tx.text = text
		v.add_child(tx)
	if not knoepfe.is_empty():
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		v.add_child(r)
		for kn in knoepfe:
			var b: Button = main._btn(r, kn[0], kn[1], kn[2])
			b.custom_minimum_size = Vector2(0, 48)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return k


## Zwei-Spalten-Raster für Kacheln
func raster(parent: Node, spalten := 2) -> GridContainer:
	var g := GridContainer.new()
	g.columns = spalten
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	parent.add_child(g)
	return g


## Abschnitts-Überschrift: kleine Holzleiste mit Text
func leiste(parent: Node, text: String) -> void:
	var p := PanelContainer.new()
	var sb := schild(Color(0.2, 0.11, 0.04, 0.85), Color(0.75, 0.55, 0.22), 8, 4)
	sb.content_margin_top = 3
	sb.content_margin_bottom = 4
	sb.shadow_size = 0
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(p)
	_label(p, text.to_upper(), 17, Color(1, 0.86, 0.5), true)


# ================================================================ Fabrik-Fenster

const FAB_FARBE := [Color(0.85, 0.6, 0.3), Color(0.55, 0.7, 0.35), Color(0.95, 0.45, 0.2), Color(0.6, 0.4, 0.8), Color(0.95, 0.8, 0.3)]
const FAB_KURZ := ["1 Stamm → 2 Bretter + Späne", "3 Späne → 1 Pellet für den Ofen", "Brett → Trockenbrett (x1,35 Wert)",
	"3 Trockenbretter → 1 Möbel (x1,8 Wert)", "verkauft fertige Ware von selbst"]


## Adrian: "Fabrik-Fenster unübersichtlich". Jetzt: oben die Kette (was liegt wo), dann eine Kachel pro Maschine.
func fabrik() -> void:
	var m = main
	var body: VBoxContainer = m.overlay_body
	m.overlay_title.text = "FABRIK"
	if not m.fab_open:
		if m.unlocked_zone < m.FAB_ZONE:
			kachel(body, "fab_m0", FAB_FARBE[0], "Fabrik-Gelände", "Kann man ab [b]Zone %d[/b] kaufen." % m.FAB_ZONE, [], "card_off")
		else:
			m._shop_row("Fabrik-Gelände kaufen", "Holz wird zu Brettern, Trockenbrettern und Möbeln. Viel mehr Geld pro Stamm!", m.FAB_PRICE * m.geld_s(), "fabrik")
		return
	var buf: Dictionary = m.fab_view.get("buf", {})
	_kette(body, buf)
	var rate: Dictionary = m.fab_view.get("rate", {})
	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 10)
	body.add_child(status)
	var laeuft: bool = m.fab_view.get("active", false)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", schild(Color(0.2, 0.45, 0.14) if laeuft else Color(0.55, 0.18, 0.08), Color(0.1, 0.05, 0.02), 10, 4))
	status.add_child(pill)
	_label(pill, "LÄUFT" if laeuft else "STEHT: niemand da", 17, CREME, true)
	var geld := ""
	if rate.has("Geld"):
		geld = "Letzte Minute: +%s Geld" % m.fmt(rate["Geld"])
	elif rate.is_empty():
		geld = "Zahlen nach der ersten Minute"
	_label(status, geld, 17, GOLD, true).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	leiste(body, "Maschinen")
	var g := raster(body)
	for i in m.MACHINES.size():
		_maschine(g, i)
	leiste(body, "Ausbau")
	var g2 := raster(body)
	kachel(g2, "fab_trichter", Color(0.7, 0.55, 0.35), "Lagerhaus", "Platz je Ware: %d [b][color=#2f7a1f]→ %d[/color][/b]" % [m.lager_cap(), m.lager_cap() * 2],
		[["Ausbauen  %s" % m.fmt(m.lager_price()), m.money >= m.lager_price(), func(): m.req_buy.rpc_id(1, "lager")]], "card", m.fab_lager + 1)
	if m.fab_power + 1 < m.POWER.size():
		var np: Dictionary = m.POWER[m.fab_power + 1]
		kachel(g2, "fab_m2", Color(0.45, 0.65, 0.9), "Strom: " + str(np.name), "Alle Maschinen [b][color=#2f7a1f]x%.1f[/color][/b] schneller\n(jetzt: %s)" % [np.mult, m.POWER[m.fab_power].name],
			[["Kaufen  %s" % m.fmt(np.price * m.geld_s()), m.money >= np.price * m.geld_s(), func(): m.req_buy.rpc_id(1, "strom")]], "card")
	else:
		kachel(g2, "fab_m2", Color(0.45, 0.65, 0.9), "Strom: " + str(m.POWER[m.fab_power].name), "Voll ausgebaut!", [], "card_max")


func _maschine(g: Node, i: int) -> void:
	var m = main
	var mc: Dictionary = m.MACHINES[i]
	var lv: int = m.fab_lvl[i]
	var preis: float = m.machine_price(i)
	var kurz: String = FAB_KURZ[i] if i < FAB_KURZ.size() else str(mc.desc)
	if lv == 0:
		kachel(g, "fab_m%d" % i, FAB_FARBE[i], str(mc.name), kurz + "\n[color=#9a3b1e]noch nicht gebaut[/color]",
			[["Bauen  %s" % m.fmt(preis), m.money >= preis, func(): m.req_buy.rpc_id(1, "masch%d" % i)]], "card_off", 0)
		return
	var t := "%s\nTempo [b]%.1f/s[/b]" % [kurz, m.machine_speed(i)]
	if m.fab_helper[i]:
		t += "  ·  [color=#2f7a1f]Helfer da[/color]"
	var kn := [["Verbessern  %s" % m.fmt(preis), m.money >= preis, func(): m.req_buy.rpc_id(1, "masch%d" % i)]]
	if not m.fab_helper[i]:
		var hp: float = m.fab_helper_price(i)
		kn.append(["Helfer  %s" % m.fmt(hp), m.money >= hp, func(): m.req_buy.rpc_id(1, "fhelf%d" % i)])
	kachel(g, "fab_m%d" % i, FAB_FARBE[i], str(mc.name), t, kn, "card", lv)


## Produktionskette: Trichter › Bretter › Trockenbretter › Möbel, darunter Späne/Pellets
func _kette(body: Node, buf: Dictionary) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", kachel_sb("card"))
	p.set_meta("parch", true)
	body.add_child(p)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 4)
	p.add_child(h)
	var cap: int = main.lager_cap()
	var glieder := [["fab_trichter", "Stämme", int(buf.get("in", 0)), cap * 2, FAB_FARBE[0]], ["fab_m0", "Bretter", int(buf.get("brett", 0)), cap, FAB_FARBE[0]],
		["fab_m2", "Trocken", int(buf.get("trocken", 0)), cap, FAB_FARBE[2]], ["fab_m3", "Möbel", int(buf.get("moebel", 0)), cap, FAB_FARBE[3]], ["fab_m4", "Verkauf", -1, 0, FAB_FARBE[4]]]
	for j in glieder.size():
		var gl: Array = glieder[j]
		if j > 0:
			var pf := Control.new()  # Pfeil als Form statt Zeichen
			pf.custom_minimum_size = Vector2(30, 60)
			pf.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pf.draw.connect(func():
				pf.draw_colored_polygon(PackedVector2Array([Vector2(4, 22), Vector2(16, 22), Vector2(16, 14), Vector2(28, 30), Vector2(16, 46), Vector2(16, 38), Vector2(4, 38)]), Color(0.36, 0.22, 0.1)))
			h.add_child(pf)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		h.add_child(v)
		var md := medaillon(gl[0], gl[4], 60)
		md.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(md)
		var n := _label(v, str(gl[1]), 14, INK, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var z := _label(v, ("%d/%d" % [gl[2], gl[3]]) if gl[2] >= 0 else "Geld", 15, ROT if gl[2] >= gl[3] and gl[3] > 0 else INK)
		z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var neben := _label(body, "Nebenbei: %d Späne, %d Pellets (heizen den Ofen)" % [int(buf.get("spaene", 0)), int(buf.get("pellet", 0))], 15, Color(1, 0.9, 0.7))
	neben.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
