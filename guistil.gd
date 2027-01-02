extends Node
## Update 107 GUI-Stil-Runde (Adrian: "GUIs im Holz-Stil, aber hübscher, größer, mehr Formen rein").
## Gemeinsame Stil-Helfer für alle alten Overlay-Fenster (Vorbild: upgfenster.gd):
## Holzbrett mit Messing-Nieten und abgeschrägten Ecken, Medaillon-Kopf, Holz-Plakette als Titel,
## dunkle Holz-Kacheln mit Kanten (bis Runde 217 helles Papier), Knöpfe mit Sockel, die sich beim Drücken sichtbar eindrücken.
## Dazu das neue Fabrik-Fenster (Produktionskette oben, eine Kachel pro Maschine).
## Low-poly-Look: Ecken sind abgeschrägt (corner_detail 1), Medaillons sind Achtecke.

var main: Node
const INK := Color(1.0, 0.94, 0.8)            # Schrift auf den dunklen Kacheln. Auf hellem Grund (Honig, Medaillon): INK_KNOPF
const DUNKEL := Color(0.13, 0.07, 0.03)
const GOLD := Color(1.0, 0.8, 0.35)
const CREME := Color(1.0, 0.95, 0.82)
const GRUEN := Color(0.64, 0.92, 0.42)
const ROT := Color(1.0, 0.66, 0.52)
const KONTRAST := 4.5                         # so viel muss jede Schrift gegen ihren Grund haben
const MUENZE := preload("res://ui/coin.png")
const BREITE := 780.0          # alte Fenster werden breiter (Adrian: "größer")
const BREITE_HANDY := 1080.0   # Update 207: am Handy quer war die halbe Breite leer, dafür musste man viel rollen
const KACHEL_BREIT := 320.0    # drei davon passen dann nebeneinander

var theme: Theme
var _brett: StyleBox
var _farbig: RegEx
const HOLZRAND := Color(0.6, 0.41, 0.2)       # Kante um Felder, Regler und Balken auf dunklem Holz
const BLATT := preload("res://fensterblatt.gd")
const LOOKS := preload("res://looks.gd")
const HOLZ := preload("res://holzsb.gd")
const KNOPF_ARTEN := ["Button", "SmallButton", "GhostButton", "TabButton", "AnKnopf", "AusKnopf", "LosKnopf", "KaufKnopf", "OffenKnopf"]
const INK_KNOPF := Color(0.18, 0.08, 0.0)
var look := 0
var _plakette: StyleBoxFlat
var _knoepfe := []  # [Brett, Rang, Zustand], die Farben kommen aus dem Look
var umgebaut := false
var fokus := StyleBoxFlat.new()   # Runde 212: Rahmen um den Knopf, auf dem man mit Pfeiltasten oder Controller steht
var tastatur := false
var kopf_med: Control          # Medaillon um overlay_icon
var schrift: Font              # eigene Kopien der Schrift: gestochen scharf, auch wenn das Fenster groß gezogen ist
var schrift_fett: Font


# ================================================================ Fenster-Rahmen

## aus main.open_overlay: beim ersten Mal das alte Fenster-Blatt umbauen, danach nur das Medaillon auffrischen
func fenster(kind: String) -> void:
	if main.overlay == null or kind == "":
		return
	if not umgebaut:
		_umbauen()
	kopf_med.queue_redraw()
	main.overlay.queue_redraw()


func _umbauen() -> void:
	umgebaut = true
	var m = main
	var ov: PanelContainer = m.overlay
	ov.add_theme_stylebox_override("panel", brett())
	schrift = _scharf(m.font_med)
	schrift_fett = _scharf(m.font_bold)
	var th := stil_theme().duplicate() as Theme
	th.default_font = schrift
	for typ in KNOPF_ARTEN:
		th.set_font("font", typ, schrift_fett)
	ov.theme = th
	ov.set_meta("guistil", true)
	ov.draw.connect(func(): LOOKS.zier(ov, ov.size.x, m.overlay_kind, look))
	# Kopf: Icon in ein Achteck-Medaillon, Titel auf eine Holz-Plakette, Geld auf ein Schild
	var head: Control = m.overlay_icon.get_parent()
	var idx: int = m.overlay_icon.get_index()
	kopf_med = _med_rahmen(GOLD, 96)
	kopf_med.draw.connect(func():
		if not m.overlay_icon.visible:  # kein Bild: Anfangsbuchstabe des Fensters
			var t: String = tr(m.overlay_title.text).strip_edges().left(1)
			var f: Font = m.font_bold
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
			kopf_med.draw_string(f, Vector2(48 - w * 0.5, 63), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, INK_KNOPF))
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
	ban.add_theme_stylebox_override("panel", plakette())
	m.overlay_title.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # sonst Striche neben den Ziffern
	m.overlay_title.add_theme_font_override("font", schrift_fett)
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
	m.overlay_money_lbl.add_theme_font_override("font", schrift_fett)
	# Hilfe-Satz als dunkles Band mit goldenem Strich (ein Satz: "Was mache ich hier?")
	var hb := schild(Color(0.1, 0.05, 0.02, 0.5), GOLD, 14, 8)
	hb.set_border_width_all(0)
	hb.border_width_left = 5
	m.overlay_help.add_theme_stylebox_override("normal", hb)
	_breite_setzen()
	m.overlay_help.add_theme_font_size_override("font_size", 18)
	ov.resized.connect(func(): ov.pivot_offset = Vector2(ov.size.x, ov.size.y * 0.5))
	m.ui_root.resized.connect(func():
		if m.overlay_kind != "" and ov.custom_minimum_size.x != breite():  # Klapp-Handy: andere Spalten
			m._fill_overlay()
		elif m.overlay_kind != "":
			m._fit_overlay.call_deferred())


## Handy quer (ab 16:9): die Fenster nutzen die Breite. PC und Tablet bleiben, wie sie sind
func breitbild() -> bool:
	return main.mobile and main.ui_root.size.x >= main.ui_root.size.y * 1.6


func breite() -> float:
	if breitbild() and main.overlay_kind == "einstellungen":  # so breit, dass zwei Spalten passen; links bleibt Platz für Zurück
		return clampf(main.ui_root.size.x - 240.0, BREITE_HANDY, 1320.0)
	if main.overlay_kind == "look":  # links die große Figur, rechts zwei Spalten Auswahl
		return clampf(main.ui_root.size.x - (170.0 if breitbild() else 60.0), BREITE, 1320.0 if breitbild() else 1120.0)
	return BREITE_HANDY if breitbild() else BREITE


func _breite_setzen() -> void:
	main.overlay.custom_minimum_size.x = breite()
	main.overlay_help.custom_minimum_size.x = breite() - 80.0


func _scharf(f: Font) -> Font:
	var ff := f as FontFile
	return ff.duplicate() if ff else f


## Fette Schrift der Fenster, auch für die Bücher
func fett() -> Font:
	if not umgebaut:
		_umbauen()
	return schrift_fett


## Wie groß das Fenster gezeichnet wird: auf jedem Bildschirm gleich groß im Bild (wie upgfenster.gd), nie breiter als der Schirm
func groesse() -> float:
	var m = main
	var g: float = m.menu_s() * maxf(1.0, m.ui_root.size.y / 720.0)
	return clampf(minf(g, (m.ui_root.size.x - 36.0) / maxf(m.overlay.get_combined_minimum_size().x, breite())), 0.35, 6.0)


## Kacheln mit zwei Knöpfen oder langen (englischen) Wörtern: drei passen nicht nebeneinander, dann zwei
## Vier stehen zwei und zwei. Steht in der letzten Reihe nur eine Kachel, wird sie so breit wie das Fenster
func spalten_einpassen() -> void:
	for r: GridContainer in main.overlay_body.find_children("*", "GridContainer", true, false):
		if not r.get_meta("frei", false):
			continue
		if r.columns > 2 and (r.get_combined_minimum_size().x > BREITE_HANDY or r.get_child_count() == 4):
			r.columns = 2
		elif r.get_child_count() == 2 and r.columns > 2 and r.get_child(0) is PanelContainer:  # zwei Kacheln: halb und halb statt rechts leer
			r.columns = 2
		var letzte := r.get_child(-1) if r.get_child_count() > 1 else null
		if letzte is PanelContainer and r.get_child_count() % r.columns == 1 and r.get_parent() is VBoxContainer:
			letzte.reparent(r.get_parent(), false)
			r.get_parent().move_child(letzte, r.get_index() + 1)


## Größe und Schrift-Schärfe ans Bild anpassen (main._fit_overlay)
func anpassen() -> float:
	_breite_setzen()
	_titel_einpassen()
	var g := groesse()
	var fein := ceilf(g * main.get_window().content_scale_factor * 2.0) * 0.5
	for f in [schrift, schrift_fett]:
		if f is FontFile and f.oversampling != fein:
			f.oversampling = fein
	return g


## Lange Titel (vor allem auf Englisch) werden kleiner statt das Fenster breiter zu machen
func _titel_einpassen() -> void:
	var l: Label = main.overlay_title
	var b: float = main.font_bold.get_string_size(tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	l.add_theme_font_size_override("font_size", clampi(int(34.0 * (breite() - 380.0) / maxf(b, 1.0)), 22, 34))


## Nach jedem Füllen: macht aus allen Fenstern eine Familie. Keine Schrift unter 16, scharfe Schrift, Bilder auf Papier im Medaillon.
func glaetten(n: Node, papier := false, glatt := -1) -> void:
	if glatt < 0:
		lesbar(n, grund(n))
		var g: float = groesse() * main.get_window().content_scale_factor * 2.0
		glatt = CanvasItem.TEXTURE_FILTER_PARENT_NODE if is_equal_approx(g, roundf(g)) else CanvasItem.TEXTURE_FILTER_LINEAR  # krumme Größe: Schrift weichzeichnen, sonst fransen die Buchstaben aus
	for c in n.get_children():
		var p := papier or c.has_meta("parch")
		if c is Label or c is RichTextLabel:
			c.texture_filter = glatt
		if c is Button and c.toggle_mode and c.button_pressed and c.theme_type_variation == "TabButton":
			c.theme_type_variation = "OffenKnopf"  # offener Reiter: dunkle Schrift auf hellem Holz ohne Rand
		if c is Label or c is Button or c is LineEdit:
			if c.get_theme_font_size("font_size") < 16:
				c.add_theme_font_size_override("font_size", 16)
			if c.has_theme_font_override("font") and c.get_theme_font("font") == main.font_bold:
				c.add_theme_font_override("font", schrift_fett)
		elif c is RichTextLabel:
			c.add_theme_font_override("bold_font", schrift_fett)
		elif c is TextureRect and p and not c.has_meta("med") and c.texture and c.texture.resource_path.begins_with("res://icons/") and c.custom_minimum_size.x >= 40.0 and c.custom_minimum_size.x <= 110.0:
			_rahmen(c)
		glaetten(c, p, glatt)


## Schrift passend zu dem, worauf sie steht: auf dunklem Holz hell, auf hellem dunkel
func lesbar(n: Node, unten: Color) -> void:
	for c in n.get_children():
		var u := _grund_mit(c, unten)
		if c is Label:
			var war: Color = c.get_theme_color("font_color")
			var neu := passend(war, u)
			if neu != war:
				c.add_theme_color_override("font_color", neu)
		elif c is RichTextLabel:
			var war: Color = c.get_theme_color("default_color")
			var neu := passend(war, u)
			if neu != war:
				c.add_theme_color_override("default_color", neu)
			var t := bunt(c.text, u)
			if t != c.text:
				c.text = bunt(c.tr(c.text), u)   # erst übersetzen, siehe absatz()
		lesbar(c, u)


## Dieselbe Farbe, nur so hell oder dunkel, dass man sie auf diesem Grund lesen kann
static func passend(f: Color, unten: Color) -> Color:
	if kontrast(unten.lerp(f, f.a), unten) >= KONTRAST:
		return f
	if kontrast(INK, unten) < kontrast(INK_KNOPF, unten):
		return INK_KNOPF
	var h := Color.from_hsv(f.h, f.s * 0.55, 0.98)
	return h if kontrast(h, unten) >= KONTRAST else INK


## Farbige Stellen im Text ([color=#...]) genauso
func bunt(t: String, unten := kachel_farbe()) -> String:
	if _farbig == null:
		_farbig = RegEx.create_from_string("\\[color=(#[0-9a-fA-F]{6,8})\\]")
	for m in _farbig.search_all(t):
		var war := Color.html(m.get_string(1))
		var neu := passend(war, unten)
		if neu != war:
			t = t.replace(m.get_string(), "[color=#%s]" % neu.to_html(false))
	return t


static func kontrast(a: Color, b: Color) -> float:
	var x := a.srgb_to_linear().get_luminance()
	var y := b.srgb_to_linear().get_luminance()
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)


## Farbe hinter der Schrift eines Knotens, soweit sie aus unseren Kästen kommt. Durchsichtig heißt: kein Kasten, dahinter liegt die Welt oder ein Bild
func grund(n: Node) -> Color:
	return _grund_mit(n, grund(n.get_parent())) if n is Control else Color(LOOKS.LOOKS[look].plakette, 0.0)


func _grund_mit(c: Node, unten: Color) -> Color:
	if c.has_meta("grund"):   # selbst gemaltes Brett (startmenu._brett)
		return c.get_meta("grund")
	var sb: StyleBox
	if c is PanelContainer or c is Panel:
		sb = c.get_theme_stylebox("panel")
	elif c is Button and not c is CheckButton:
		sb = c.get_theme_stylebox("disabled" if c.disabled else ("pressed" if c.button_pressed else "normal"))
	elif c is Label or c is LineEdit:
		sb = c.get_theme_stylebox("normal")
	elif c is TextEdit:
		sb = c.get_theme_stylebox("read_only")
	elif c is ColorRect:
		return unten.lerp(c.color, c.color.a)
	if sb is StyleBoxFlat and sb.draw_center:
		return unten.lerp(Color(sb.bg_color, 1.0), sb.bg_color.a)
	if sb is StyleBox and sb.get_script() == HOLZ:
		return Color(sb.farbe * HOLZ.TON[sb.teil], 1.0).clamp()
	if sb is StyleBox and sb.get_script() == BLATT:
		return LOOKS.LOOKS[look].brett
	return unten


## Prüfung: jede sichtbare Schrift unter n, die auf ihrem Grund schlecht zu lesen ist
func schlecht_lesbar(n: Node) -> PackedStringArray:
	var f := PackedStringArray()
	for c in n.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree():
			continue
		var farben := []
		if c is Label and c.text.strip_edges() != "":
			farben = [c.get_theme_color("font_color")]
		elif c is Button and c.text.strip_edges() != "":
			farben = [c.get_theme_color("font_disabled_color" if c.disabled else ("font_pressed_color" if c.button_pressed else "font_color"))]
		elif c is LineEdit:
			farben = [c.get_theme_color("font_color")]
		elif c is TextEdit:
			farben = [c.get_theme_color("font_readonly_color")]
		elif c is RichTextLabel and c.text != "":
			farben = [c.get_theme_color("default_color")]
			bunt("")
			for m in _farbig.search_all(c.text):
				farben.append(Color.html(m.get_string(1)))
		if farben.is_empty():
			continue
		var u := grund(c)
		if u.a < 0.8:
			continue
		for x: Color in farben:
			var k := kontrast(u.lerp(Color(x, 1.0), x.a), u)
			if not c is LineEdit and not c is TextEdit and c.get_theme_constant("outline_size") >= 4:  # ein dicker Rand ist der Grund, gegen den man liest
				k = maxf(k, kontrast(x, c.get_theme_color("font_outline_color")))
			if k < KONTRAST:
				f.append("%.1f '%s'" % [k, str(c.text).replace("\n", " ").left(28)])
	return f


## Ein Hauptknopf je Fenster: gibt es genau eine Sache zu tun und nichts zu kaufen, ist ihr Knopf aus Honig (Pfeile zählen nicht). Sonst setzt ihn das Fenster selbst (LosKnopf)
func hauptknopf(n: Node) -> void:
	var frei: Array = []
	for b: Button in n.find_children("*", "Button", true, false):
		if b.theme_type_variation in ["LosKnopf", "KaufKnopf"] or b.has_meta("zeichen"):
			return
		if b.get_class() == "Button" and b.theme_type_variation == "" and not b.toggle_mode and b.text.length() > 2 and not b.has_theme_stylebox_override("normal"):
			frei.append(b)
	if frei.size() == 1:
		frei[0].theme_type_variation = "LosKnopf"


## Ein schon eingesetztes Bild in ein Medaillon stecken (der Knoten bleibt derselbe)
func _rahmen(t: TextureRect) -> void:
	var gr := int(maxf(56.0, t.custom_minimum_size.x * 1.25))
	var m := _med_rahmen(GOLD, gr)
	var eltern := t.get_parent()
	var platz := t.get_index()
	m.size_flags_horizontal = t.size_flags_horizontal
	m.modulate.a = 1.0 if t.modulate.a > 0.9 else 0.8
	t.reparent(m, false)
	eltern.add_child(m)
	eltern.move_child(m, platz)
	_einpassen(t, gr)


func _einpassen(t: TextureRect, gr: int) -> void:
	t.set_meta("med", true)
	t.custom_minimum_size = Vector2.ZERO
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rand := gr * 0.14
	t.offset_left = rand
	t.offset_top = rand
	t.offset_right = -rand
	t.offset_bottom = -rand


## Fenster-Blatt im gewählten Look (looks.gd); alle Fenster teilen sich dieses eine
func brett() -> StyleBox:
	if _brett:
		return _brett
	_brett = BLATT.new()
	_brett.texture = LOOKS.blatt(look)
	_brett.content_margin_left = 32
	_brett.content_margin_right = 32
	_brett.content_margin_top = 26
	_brett.content_margin_bottom = 24
	return _brett


## Titel-Plakette, für alle Fenster dieselbe
func plakette() -> StyleBoxFlat:
	if _plakette == null:
		_plakette = schild(LOOKS.LOOKS[look].plakette, LOOKS.LOOKS[look].rand, 22, 8)
	return _plakette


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


## Farbe der Kacheln: das dunkle Holz des Looks, noch tiefer als das Brett dahinter. Gold = gewählt oder fertig, grau = geht nicht
func kachel_farbe(style := "card") -> Color:
	var c := Color(LOOKS.LOOKS[look].plakette * 0.8, 1.0)
	return {"card_off": c.lerp(Color(0.2, 0.19, 0.18), 0.6), "card_max": c.lerp(Color(0.56, 0.38, 0.1), 0.48)}.get(style, c)


## Kachel aus dunklem Holz, in das Brett eingelassen, mit feiner heller Kante (Adrian: "das Helle im Menü gefällt mir nicht")
func kachel_sb(style := "card") -> StyleBox:
	var sb: StyleBox = HOLZ.new()
	sb.teil = "papier"
	sb.farbe = kachel_farbe(style)
	sb.rahmen = Color(LOOKS.LOOKS[look].rand, 0.75 if style == "card_max" else 0.28)
	sb.rahmen_breit = 2.0
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	return sb


## Kleines Bild aus einer Form: innen(q von 0 bis 1) sagt, wie viele Punkte q vom Rand weg ist (unter 0 = außen). Zwei Punkte Rand
func _malen(gr: Vector2i, innen: Callable, farbe: Color, rand: Color) -> ImageTexture:
	var img := Image.create(gr.x, gr.y, false, Image.FORMAT_RGBA8)
	for y in gr.y:
		for x in gr.x:
			var d: float = innen.call(Vector2(x + 0.5, y + 0.5) / Vector2(gr))
			img.set_pixel(x, y, Color(rand.lerp(farbe, clampf(d - 2.5, 0.0, 1.0)), clampf(d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## Theme nur für das Fenster: Knöpfe mit Sockel, beim Drücken sinkt der Knopf 4 px ein
func stil_theme() -> Theme:
	if theme:
		return theme
	var th := Theme.new()
	fokus.draw_center = false
	fokus.border_color = Color(1, 0.97, 0.82, 0.0)
	fokus.set_border_width_all(4)
	fokus.set_corner_radius_all(12)
	fokus.corner_detail = 1
	fokus.set_expand_margin_all(4)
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
		sb.content_margin_top = 15 if main.mobile else 9  # Finger brauchen mehr Fläche als ein Mauszeiger
		sb.content_margin_bottom = 15 if main.mobile else 9
		return sb
	# Update 213: Rangordnung in allen Fenstern. Honig = der eine Knopf, um den es geht. Grün = bezahlbar oder gewählt.
	# Nussbraun = alles andere. Dunkel = Nebensache. Grau und ohne Sockel = geht gerade nicht. Helles Holz = die offene Seite
	const HELL := Color(1, 0.95, 0.8)
	for x in [["Button", "ruhig", HELL], ["SmallButton", "ruhig", HELL], ["LosKnopf", "haupt", INK_KNOPF], ["KaufKnopf", "gruen", INK_KNOPF], ["AnKnopf", "gruen", INK_KNOPF],
			["AusKnopf", "aus", HELL], ["GhostButton", "neben", HELL], ["TabButton", "neben", HELL], ["OffenKnopf", "papier", INK_KNOPF]]:
		var typ: String = x[0]
		if typ != "Button":
			th.set_type_variation(typ, "Button")
		for z in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			th.set_stylebox(z, typ, _knopf_sb(x[1], z))
		th.set_stylebox("focus", typ, fokus)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			th.set_color(c, typ, x[2])
		th.set_color("font_disabled_color", typ, Color(0.86, 0.82, 0.75))
		th.set_color("font_outline_color", typ, Color(0.13, 0.07, 0.03))
		th.set_constant("outline_size", typ, 5 if x[2] == HELL else 0)
		th.set_font("font", typ, main.font_bold)
	th.set_font_size("font_size", "Button", 20)
	th.set_font_size("font_size", "SmallButton", 17)
	for z in ["pressed", "hover_pressed"]:  # der offene Reiter leuchtet
		th.set_stylebox(z, "TabButton", _knopf_sb("papier", z))
		th.set_color("font_%s_color" % z, "TabButton", INK_KNOPF)
	# Schließen: eine Baumscheibe
	th.set_type_variation("ZuKnopf", "Button")
	for z in [["normal", Color.WHITE], ["hover", Color(1.25, 0.8, 0.66)], ["pressed", Color(0.85, 0.6, 0.5)], ["hover_pressed", Color(0.85, 0.6, 0.5)]]:
		var sb: StyleBox = HOLZ.new()
		sb.teil = "scheibe"
		sb.farbe = z[1]
		th.set_stylebox(z[0], "ZuKnopf", sb)
	th.set_stylebox("focus", "ZuKnopf", fokus)
	th.set_constant("outline_size", "ZuKnopf", 10)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		th.set_color(c, "ZuKnopf", Color(1, 0.97, 0.88))
	th.set_color("font_outline_color", "ZuKnopf", Color(0.3, 0.13, 0.05))
	# Schalter und Häkchen behalten ihr eigenes Aussehen (sonst erben sie den Knopf-Sockel)
	for typ in ["CheckButton", "CheckBox"]:
		for z in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			th.set_stylebox(z, typ, StyleBoxEmpty.new())
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			th.set_color(c, typ, Color(1, 0.95, 0.85))
	# Regler: dicke Holzrinne, goldener Griff-Streifen links; Auswahl-Listen: dunkles Holz mit goldenem Pfeil
	var rinne := func(bg: Color, rand := Color(0.25, 0.14, 0.06)) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = rand
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(5)
		sb.corner_detail = 1
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		return sb
	th.set_stylebox("slider", "HSlider", rinne.call(Color(0.07, 0.04, 0.02), HOLZRAND))
	th.set_stylebox("grabber_area", "HSlider", rinne.call(Color(0.95, 0.68, 0.22)))
	th.set_stylebox("grabber_area_highlight", "HSlider", rinne.call(Color(1.0, 0.78, 0.35)))
	# Rollbalken: breit und golden, damit man sieht, dass es unten weitergeht
	var rb: StyleBoxFlat = rinne.call(Color(0.16, 0.08, 0.03))
	rb.content_margin_left = 8
	rb.content_margin_right = 8
	th.set_stylebox("scroll", "VScrollBar", rb)
	for z in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var gb: StyleBox = HOLZ.new()
		gb.teil = "tief"
		_knoepfe.append([gb, "haupt", "normal" if z == "grabber" else "hover"])
		th.set_stylebox(z, "VScrollBar", gb)
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		var ob: StyleBoxFlat = knopf.call(Color(0.33, 0.2, 0.1) if s == "normal" else Color(0.43, 0.27, 0.13), HOLZRAND, 5)
		ob.content_margin_right = 40
		th.set_stylebox(s, "OptionButton", ob)
	# Runde 211: Pfeil, Griff und aufgeklappte Liste waren fast unsichtbar oder blieben im grauen Godot-Aussehen
	th.set_icon("arrow", "OptionButton", _malen(Vector2i(24, 16), func(q: Vector2) -> float: return (1.0 - absf(q.x * 2.0 - 1.0) - q.y) * 9.0, GOLD, GOLD))
	th.set_constant("arrow_margin", "OptionButton", 14)
	var scheibe: Image = HOLZ.BILD.get_image()  # der Griff ist eine kleine Baumscheibe
	if scheibe.is_compressed():
		scheibe.decompress()
	scheibe = scheibe.get_region(Rect2i(HOLZ.TEILE.scheibe[0].grow(-20.0)))
	scheibe.resize(38, 38, Image.INTERPOLATE_LANCZOS)
	var griff := ImageTexture.create_from_image(scheibe)
	for s in ["grabber", "grabber_highlight"]:
		th.set_icon(s, "HSlider", griff)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		th.set_color(c, "OptionButton", INK)
	th.set_constant("outline_size", "OptionButton", 0)
	var liste: StyleBoxFlat = knopf.call(Color(0.2, 0.115, 0.055), HOLZRAND, 3)
	liste.set_content_margin_all(8)
	th.set_stylebox("panel", "PopupMenu", liste)
	var drauf := StyleBoxFlat.new()
	drauf.bg_color = Color(0.5, 0.31, 0.12)
	drauf.set_corner_radius_all(6)
	th.set_stylebox("hover", "PopupMenu", drauf)
	for c in ["font_color", "font_hover_color"]:
		th.set_color(c, "PopupMenu", INK)
	th.set_font("font", "PopupMenu", main.font_med)
	th.set_font_size("font_size", "PopupMenu", 22 if main.mobile else 19)
	th.set_constant("v_separation", "PopupMenu", 48 if main.mobile else 12)  # am Handy muss jede Zeile einen Finger breit sein
	# Was man selbst getippt hat, ist hell; nur die Vorgabe ("z. B. ...") bleibt blass
	th.set_color("font_color", "LineEdit", Color(1, 0.96, 0.86))
	th.set_color("font_placeholder_color", "LineEdit", Color(1, 0.96, 0.86, 0.45))
	theme = th
	_faerben()
	return th


## Ein Zustand eines Knopfs. Die Farbe kommt aus dem gewählten Look (_faerben)
func _knopf_sb(art: String, zustand: String) -> StyleBox:
	var sb: StyleBox = HOLZ.new()
	var tief: bool = zustand.contains("pressed") or zustand == "disabled"
	sb.teil = "tief" if tief else "knopf"
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	var mm := 15.0 if main.mobile else 9.0  # Finger brauchen mehr Fläche als ein Mauszeiger
	sb.content_margin_top = mm + 3.0 if tief else mm - 2.0  # die Schrift sinkt mit dem Brett
	sb.content_margin_bottom = mm - 1.0 if tief else mm + 4.0
	_knoepfe.append([sb, art, zustand])
	return sb


## Brett in eigener Farbe für alle Zustände eines Knopfs (Reiter am Upgrade-Baum, bemalte Knöpfe)
func anmalen(b: Button, farbe: Color, rand := 18.0) -> void:
	for z in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb: StyleBox = theme.get_stylebox(z, "Button").duplicate()
		sb.farbe = _hell(farbe, z)
		sb.content_margin_left = rand
		sb.content_margin_right = rand
		b.add_theme_stylebox_override(z, sb)
	if farbe.get_luminance() > 0.62:  # auf hellem Holz wäre die helle Schrift kaum zu lesen
		_dunkle_schrift(b)


## Kachel als Knopf (Karten zum Anklicken): rand = farbige Linie, wenn er gewählt oder besonders ist
func papier_knopf(b: Button, style := "card", rand := Color(0, 0, 0, 0), dick := 4.0) -> void:
	var sb := kachel_sb(style)
	if rand.a > 0.0:
		sb.rahmen = rand
		sb.rahmen_breit = dick
	sb.set_content_margin_all(10)
	for z in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(z, sb)
	_dunkle_schrift(b, INK)


func _dunkle_schrift(b: Button, farbe := INK_KNOPF) -> void:
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, farbe)
	b.add_theme_constant_override("outline_size", 0)


func _hell(c: Color, zustand: String) -> Color:
	return Color(c * (1.18 if zustand == "hover" else (0.86 if zustand.contains("pressed") else 1.0)), c.a)


## Den Rahmen sieht nur, wer mit Pfeiltasten, Tab oder Controller durch die Fenster geht. Maus und Finger brauchen ihn nicht
func taste(e: InputEvent) -> void:
	var neu := tastatur
	if e is InputEventMouse or e is InputEventScreenTouch:
		neu = false
	elif e.is_pressed() and ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev"].any(func(a): return e.is_action(a)):
		neu = true
	if neu != tastatur:
		tastatur = neu
		fokus.border_color.a = float(neu)


## Look wechseln: tauscht nur Bild und Farben, offene Fenster ändern sich sofort mit
func setze_look(i: int) -> void:
	look = clampi(i, 0, LOOKS.LOOKS.size() - 1)
	if _brett:
		_brett.texture = LOOKS.blatt(look)
	_faerben()


func _faerben() -> void:
	var l: Dictionary = LOOKS.LOOKS[look]
	if _plakette:
		_plakette.bg_color = l.plakette
		_plakette.border_color = l.rand
	for k in _knoepfe:
		var c: Color = {"haupt": l.knopf * 1.12, "ruhig": l.ruhig, "neben": Color(l.ruhig * 0.6, 1.0), "gruen": Color(0.66, 0.96, 0.38), "aus": Color(0.6, 0.54, 0.47), "papier": (l.ruhig as Color).lerp(l.knopf, 0.6) * 1.1}[k[1]]
		k[0].farbe = Color(0.4, 0.36, 0.32) if k[2] == "disabled" else _hell(c, k[2] if k[1] != "papier" else "normal")


## Namen für die Einstellungen; gesperrte sagen, ab wann es sie gibt
func look_namen(zone: int) -> Array:
	return LOOKS.LOOKS.map(func(l): return l.name if zone >= int(l.ab) else "%s (ab Zone %d)" % [l.name, l.ab])


func selbsttest() -> String:
	var war := look
	var bilder := {}
	for i in LOOKS.LOOKS.size():
		setze_look(i)
		bilder[hash(LOOKS.blatt(i).get_image().get_data())] = true
	setze_look(99)
	var oben := look
	setze_look(war)
	for k in main.OVERLAY_HELP:  # jedes Fenster braucht ein Bild und einen kurzen Satz; upgfenster.gd hat eigene
		if main.icon_tex(main.OVERLAY_ICONS.get(k, "st_" + k)) == null or str(main.OVERLAY_HELP[k]).length() > 70:
			return "Fenster %s ohne Bild oder Satz zu lang" % k
	for k in main.ITEMS:
		if main.icon_tex("item_" + k) == null:
			return "Bild fehlt: item_%s" % k
	# Update 213: ein Hauptknopf je Fenster, helle Bretter mit dunkler Schrift
	var kasten := VBoxContainer.new()
	main._btn(kasten, "<", true, func(): pass)
	var b1: Button = main._btn(kasten, "Los", true, func(): pass)
	hauptknopf(kasten)
	var eins: bool = b1.theme_type_variation == "LosKnopf"
	b1.theme_type_variation = ""
	var b2: Button = main._btn(kasten, "Halt", true, func(): pass)
	hauptknopf(kasten)
	var zwei: bool = b1.theme_type_variation == "" and b2.theme_type_variation == ""
	anmalen(b1, Color(0.9, 0.9, 0.84))
	anmalen(b2, Color(0.2, 0.4, 0.7))
	var schrift: bool = b1.has_theme_color_override("font_color") and not b2.has_theme_color_override("font_color")
	kasten.free()
	if not (eins and zwei and schrift):
		return "Hauptknopf %s %s, Schrift %s" % [eins, zwei, schrift]
	for i in LOOKS.LOOKS.size():  # Runde 218: in jedem Look steht helle Schrift auf dunklen Kacheln
		look = i
		for s in ["card", "card_off", "card_max"]:
			var u := kachel_farbe(s)
			for f in [INK, GRUEN, ROT, passend(Color.html("6b4a1e"), u), passend(Color.html("2f7a1f"), u), passend(Color.html("9a3b1e"), u)]:
				if u.get_luminance() > 0.35 or kontrast(f, u) < KONTRAST:
					look = war
					return "Look %d %s: Schrift %s auf %s nur %.1f" % [i, s, f, u, kontrast(f, u)]
	look = war
	if passend(INK, Color(0.98, 0.76, 0.3)) != INK_KNOPF or bunt("[color=#2f7a1f]a[/color]") == "[color=#2f7a1f]a[/color]":
		return "Schrift passt sich dem Grund nicht an"
	for lang in [70.0, 130.0, 333.0, 1080.0]:  # das Brett deckt jede Größe ohne Lücke
		var bis := 0.0
		for t in BLATT.teile(lang, minf(0.5, lang / 160.0)):
			if absf(t[0] - bis) > 0.01 or t[1] <= 0.0:
				return "Fenster-Brett %d hat eine Lücke bei %.1f" % [lang, bis]
			bis = t[0] + t[1]
		if absf(bis - lang) > 0.01:
			return "Fenster-Brett %d endet bei %.1f" % [lang, bis]
	return "" if bilder.size() == LOOKS.LOOKS.size() and oben == LOOKS.LOOKS.size() - 1 and look_namen(1)[1].contains("3") and look_namen(3)[1] == "Bambus" else "Looks %d %d" % [bilder.size(), oben]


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
	m.add_child(tr)
	_einpassen(tr, gr)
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
			var f: Font = schrift_fett if schrift_fett else main.font_bold
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			b.draw_string(f, Vector2(15 - w * 0.5, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CREME if stufe == 0 else INK_KNOPF))
		m.add_child(b)
	return m


func _label(parent: Node, text: String, gr: int, col: Color, fett := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", gr)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)
	if fett:
		l.add_theme_font_override("font", schrift_fett if schrift_fett else main.font_bold)
	parent.add_child(l)
	return l


## Kachel: Medaillon | Name, Zeilen (BBCode) | Knöpfe.  knoepfe = [[text, aktiv, Callable, Preis (oder nichts)], ...]
## Knöpfe stehen in halben Kacheln (raster) unten, in ganzen (breit) rechts.
func kachel(parent: Node, icon: String, farbe: Color, titel: String, text: String, knoepfe: Array, style := "card", stufe := -1, breit := false) -> PanelContainer:
	var k := PanelContainer.new()
	k.add_theme_stylebox_override("panel", kachel_sb(style))
	k.custom_minimum_size = Vector2(KACHEL_BREIT if breitbild() else 340.0, 0)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k.set_meta("parch", true)
	parent.add_child(k)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	k.add_child(h)
	if icon != "":
		var med := medaillon(icon, farbe, 76, stufe)
		h.add_child(med)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	k.set_meta("spalte", v)
	if titel != "":
		var t := _label(v, titel, 21, INK, true)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if text != "":
		absatz(v, text)
	if not knoepfe.is_empty():
		var stapel: bool = breit and not (main.mobile and knoepfe.size() == 2)  # am Handy sind Knöpfe so hoch, dass zwei übereinander das halbe Fenster füllen
		var r: BoxContainer = VBoxContainer.new() if stapel else HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		(h if breit else v).add_child(r)
		for kn in knoepfe:
			var b := knopf(r, kn[0], kn[1], kn[2], kn[3] if kn.size() > 3 else -1.0)
			b.custom_minimum_size.x = 170.0 if breit else 0.0
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return k


## Leeres Blatt Papier für alles, was keine Kachel ist
func blatt(parent: Node, style := "card") -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var k: PanelContainer = main._card(parent, style)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k.add_child(v)
	return v


## Schläge im Takt als Punkte: Stern = perfekt, voll = gut, leer = daneben oder noch offen
func treffer(parent: Node, hits: Array, voll: int) -> void:
	var t := ""
	for h in hits:
		t += "[color=#c98a00]★[/color] " if h >= 0.85 else ("[color=#2f7a1f]●[/color] " if h >= 0.6 else "[color=#9a3b1e]●[/color] ")
	absatz(parent, "[center]%s%s[/center]" % [t, "○ ".repeat(voll - hits.size())], 28)


## Die Text-Spalte einer Kachel (für Balken und Extras darunter)
func spalte(k: PanelContainer) -> VBoxContainer:
	return k.get_meta("spalte")


## Fremder Text (Spielernamen, Dateinamen) ohne BBCode-Klammern
static func roh(t: String) -> String:
	return t.replace("[", "(").replace("]", ")")


## Was etwas kostet, als Text: grün = hast du, rot = fehlt noch
func kosten(c: Dictionary) -> String:
	var t := []
	for k in c:
		var da := int(main.my_inv.get(k, 0))
		t.append("[color=%s][b]%d %s[/b][/color] (du hast %d)" % ["#2f7a1f" if da >= int(c[k]) else "#9a3b1e", int(c[k]), main.sache(k, int(c[k])), da])
	return "\n".join(t)


func reicht(c: Dictionary) -> bool:
	for k in c:
		if int(main.my_inv.get(k, 0)) < int(c[k]):
			return false
	return true


## Fließtext auf einer Kachel
func absatz(parent: Node, text: String, gr := 17) -> RichTextLabel:
	var tx := RichTextLabel.new()
	tx.bbcode_enabled = true
	tx.fit_content = true
	tx.scroll_active = false
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.custom_minimum_size = Vector2(200, 0)
	tx.add_theme_color_override("default_color", INK)
	tx.add_theme_font_size_override("normal_font_size", gr)
	tx.add_theme_font_size_override("bold_font_size", gr + 1)
	tx.text = bunt(tr(text))   # erst übersetzen: mit getauschter Farbe findet das Wörterbuch den Satz nicht mehr
	parent.add_child(tx)
	return tx


## Knopf, in allen Fenstern gleich. Mit Preis: Münze davor; ist er zu teuer, geht der Knopf aus und die Zahl wird rot
func knopf(parent: Node, text: String, aktiv: bool, cb: Callable, preis := -1.0) -> Button:
	var reicht: bool = preis < 0.0 or main.fen_takt.reicht(preis)
	var b: Button = main._btn(parent, text if preis < 0.0 else "%s  %s" % [text, main.fmt(preis)], aktiv and reicht, cb)
	b.custom_minimum_size = Vector2(130, 48)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if preis >= 0.0:
		b.theme_type_variation = "KaufKnopf"
		b.icon = MUENZE
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 26)
		b.add_theme_constant_override("h_separation", 6)
		if not reicht:
			b.add_theme_color_override("font_disabled_color", Color(1.0, 0.74, 0.62))
			b.tooltip_text = "Es fehlen noch %s Geld" % main.fmt(preis - main.money)
	return b


## Reiter-Zeile, in allen Fenstern gleich: der offene leuchtet golden
func reiter(parent: Node, namen: Array, offen: int, cb: Callable) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	parent.add_child(r)
	for i in namen.size():
		var b: Button = main._btn(r, str(namen[i]), true, func():
			main.overlay_scroll.scroll_vertical = 0  # neue Seite: oben anfangen
			cb.call(i))
		b.theme_type_variation = "TabButton"
		b.toggle_mode = true
		b.button_pressed = i == offen
		b.custom_minimum_size = Vector2(0, 46)
		b.set_meta("finger", main.FINGER_ENG)
		b.add_theme_font_size_override("font_size", 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reiter_passend(r)


## Jeder Reiter so breit wie sein (übersetztes) Wort. Reicht der Platz nicht, werden Rand und Schrift kleiner, abgeschnitten wird nichts
func _reiter_passend(r: HBoxContainer) -> void:
	var platz: float = breite() - 64.0
	for stufe in [[18, 0.0], [17, 8.0], [16, 6.0]]:
		var summe := -6.0
		for b: Button in r.get_children():
			b.add_theme_font_size_override("font_size", stufe[0])
			if stufe[1] > 0.0:
				for z in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
					var sb: StyleBox = b.get_theme_stylebox(z).duplicate()
					sb.content_margin_left = stufe[1]
					sb.content_margin_right = stufe[1]
					b.add_theme_stylebox_override(z, sb)
			b.custom_minimum_size.x = ceilf(fett().get_string_size(b.atr(b.text), HORIZONTAL_ALIGNMENT_LEFT, -1, stufe[0]).x + b.get_theme_stylebox("normal").get_minimum_size().x + 6.0)  # 6: mit scharfer Schrift ist ein Wort etwas breiter als gemessen
			summe += b.custom_minimum_size.x + 6.0
		if summe <= platz:
			return


## Knopf-Leiste unten am Bildschirm für die Bücher (Blättern, Kapitel, Schließen)
func fuss(ebene: CanvasLayer) -> HBoxContainer:
	if not umgebaut:
		_umbauen()
	var p := PanelContainer.new()
	p.theme = main.overlay.theme
	p.add_theme_stylebox_override("panel", schild(LOOKS.LOOKS[look].plakette, LOOKS.LOOKS[look].rand, 22, 8))
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.position.y -= 14
	main.im_rand(ebene).add_child(p)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 5 if main.mobile else 8)
	p.add_child(box)
	box.child_entered_tree.connect(func(n: Node):
		n.set_meta("finger", main.FINGER_ENG)
		if main.mobile and n is Button:  # schmaler Rand: sonst schrumpft die volle Leiste unter Fingergröße
			for s in ["normal", "hover", "pressed", "disabled"]:
				var sb: StyleBox = n.get_theme_stylebox(s).duplicate()
				sb.content_margin_left = 7
				sb.content_margin_right = 7
				n.add_theme_stylebox_override(s, sb))
	p.resized.connect(func():  # viele Knöpfe auf schmalem Bild: lieber kleiner als abgeschnitten
		p.pivot_offset = Vector2(p.size.x * 0.5, p.size.y)
		p.scale = Vector2.ONE * minf(1.0, (main.ui_root.size.x - 16.0) / p.size.x))
	return box


## Kleiner Satz direkt auf dem Holz (Tipp, Zählerstand)
func hinweis(parent: Node, text: String) -> Label:
	var l := _label(parent, text, 16, Color(1, 0.93, 0.78))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 300
	return l


## Fortschritts-Balken in Holzrahmen, wert/voll steht daneben (leer = nur der Balken)
func balken(parent: Node, wert: float, voll: float, text := "", farbe := Color(0.45, 0.72, 0.25)) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	parent.add_child(r)
	var b := ProgressBar.new()
	b.max_value = maxf(voll, 0.001)
	b.value = wert
	b.show_percentage = false
	b.custom_minimum_size = Vector2(120, 18)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for s in [["background", Color(0.07, 0.04, 0.02)], ["fill", farbe]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = s[1]
		sb.border_color = HOLZRAND
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(5)
		sb.corner_detail = 1
		b.add_theme_stylebox_override(s[0], sb)
	r.add_child(b)
	if text != "":
		_label(r, text, 17, INK, true)


## Raster für Kacheln: zwei Spalten, am Handy quer drei
func raster(parent: Node, spalten := 0) -> GridContainer:
	var g := GridContainer.new()
	g.columns = spalten if spalten > 0 else (3 if breitbild() else 2)
	g.set_meta("frei", spalten == 0)
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	parent.add_child(g)
	return g


## Handy quer: links das Bild, rechts die Auswahl daneben, sonst schiebt das Bild alles unter den Rand. PC und Hochformat: alles untereinander
func zwei_spalten(parent: Node, links: float) -> Array:
	if not breitbild():
		return [parent, parent]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	parent.add_child(h)
	var teile := []
	for i in 2:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL if i == 1 else Control.SIZE_FILL
		h.add_child(v)
		teile.append(v)
	teile[0].custom_minimum_size.x = links
	return teile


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
	_label(p, tr(text).to_upper(), 17, Color(1, 0.86, 0.5), true).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # Großbuchstaben erst nach dem Übersetzen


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
			kachel(body, "fab_m0", FAB_FARBE[0], "Fabrikgelände", "Kann man ab [b]Zone %d[/b] kaufen." % m.FAB_ZONE, [], "card_off")
		else:
			m._shop_row("Fabrikgelände kaufen", "Holz wird zu Brettern, Trockenbrettern und Möbeln. Viel mehr Geld pro Stamm!", m.preis_heute(m.FAB_PRICE), "fabrik")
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
		[["Ausbauen", true, func(): m.req_buy.rpc_id(1, "lager"), m.lager_price()]], "card", m.fab_lager + 1)
	if m.fab_power + 1 < m.POWER.size():
		var np: Dictionary = m.POWER[m.fab_power + 1]
		kachel(g2, "fab_m2", Color(0.45, 0.65, 0.9), "Strom: " + str(np.name), "Alle Maschinen [b][color=#2f7a1f]x%s[/color][/b] schneller\nJetzt: %s" % [m.SPRACHE.komma(str(np.mult)), m.POWER[m.fab_power].name],
			[["Kaufen", true, func(): m.req_buy.rpc_id(1, "strom"), m.preis_heute(np.price)]], "card")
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
			[["Bauen", true, func(): m.req_buy.rpc_id(1, "masch%d" % i), preis]], "card_off", 0)
		return
	var t := "%s\nTempo [b]%s/s[/b]" % [kurz, m.SPRACHE.komma("%.1f" % m.machine_speed(i))]
	if m.fab_helper[i]:
		t += "  ·  [color=#2f7a1f]Helfer da[/color]"
	var kn := [["Verbessern", true, func(): m.req_buy.rpc_id(1, "masch%d" % i), preis]]
	if not m.fab_helper[i]:
		var hp: float = m.fab_helper_price(i)
		kn.append(["Helfer", true, func(): m.req_buy.rpc_id(1, "fhelf%d" % i), hp])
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
				pf.draw_colored_polygon(PackedVector2Array([Vector2(4, 22), Vector2(16, 22), Vector2(16, 14), Vector2(28, 30), Vector2(16, 46), Vector2(16, 38), Vector2(4, 38)]), GOLD))
			h.add_child(pf)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		h.add_child(v)
		var md := medaillon(gl[0], gl[4], 60)
		md.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(md)
		var n := _label(v, str(gl[1]), 17, INK, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var z := _label(v, ("%d/%d" % [gl[2], gl[3]]) if gl[2] >= 0 else "Geld", 16, ROT if gl[2] >= gl[3] and gl[3] > 0 else INK)
		z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var neben := _label(body, "Nebenbei: %d Späne, %d Pellets (heizen den Ofen)" % [int(buf.get("spaene", 0)), int(buf.get("pellet", 0))], 17, Color(1, 0.9, 0.7))
	neben.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Kleine Felder und Tasten-Kappen für die Symbole am Bildrand (hud2._leiste_draw), einmal gebaut
var _leiste := {}

func leiste_sb(hell: bool) -> StyleBoxFlat:
	if not _leiste.has(hell):
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.42, 0.28, 0.16, 0.94)  # hell genug, dass dunkle Äxte sich abheben
		s.border_color = GOLD if hell else Color(0.16, 0.09, 0.04)
		s.set_border_width_all(3)
		s.set_corner_radius_all(12)
		_leiste[hell] = s
	return _leiste[hell]


## Freier Platz: nur angedeutet
func leer_sb() -> StyleBoxFlat:
	if not _leiste.has("leer"):
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.1, 0.07, 0.045, 0.4)
		s.set_corner_radius_all(12)
		_leiste["leer"] = s
	return _leiste["leer"]


## Bild ohne seinen durchsichtigen Rand, so groß es in das Feld passt (die Symbole haben verschieden viel Luft ringsum)
var _eng := {}

func bild_eng(c: CanvasItem, t: Texture2D, r: Rect2, farbe := Color.WHITE) -> void:
	if not _eng.has(t):
		var im := t.get_image()
		if im.is_compressed():
			im.decompress()
		var u := im.get_used_rect()
		_eng[t] = Rect2(u) if u.has_area() else Rect2(Vector2.ZERO, t.get_size())
	var q: Rect2 = _eng[t]
	var gr := q.size * minf(r.size.x / q.size.x, r.size.y / q.size.y)
	c.draw_texture_rect_region(t, Rect2(r.get_center() - gr * 0.5, gr), q, farbe)


## Taste als helle Kappe an der Ecke eines Felds, wie auf der Tastatur.
func kappe(c: CanvasItem, ecke: Vector2, taste: String, gr := 15) -> void:
	var f: Font = main.font_bold
	var b := maxf(f.get_string_size(taste, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x + 10.0, 20.0)
	c.draw_style_box(taste_sb(), Rect2(ecke, Vector2(b, 20)))
	c.draw_string(f, ecke + Vector2(0, 14), taste, HORIZONTAL_ALIGNMENT_CENTER, b, gr, Color(0.18, 0.11, 0.05))


func taste_sb() -> StyleBoxFlat:
	if not _leiste.has("taste"):
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.96, 0.93, 0.86)
		s.border_color = Color(0.55, 0.42, 0.24)
		s.border_width_bottom = 3
		s.set_corner_radius_all(5)
		_leiste["taste"] = s
	return _leiste["taste"]
