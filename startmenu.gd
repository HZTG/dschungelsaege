extends Node
## Hauptmenü (Update 139): links große Holz-Knöpfe, rechts davon genau eine Tafel (Welten, Freunde, Tasten),
## unten rechts dein Holzfäller mit Name und Aussehen. Die Felder heißen in main.gd wie früher (name_edit, ip_edit ...).

const GOLD := Color(1, 0.85, 0.4)
const LEISE := Color(0.86, 0.88, 0.78)
const TASTEN := [["WASD", "laufen"], ["Shift", "rennen"], ["Leertaste", "springen"], ["Linksklick", "hacken"], ["Rechtsklick", "Waffe gegen Affen"], ["E", "benutzen, kaufen"],
	["Q", "Stamm werfen"], ["Tab", "Rucksack"], ["M", "Karte"], ["B", "bauen"], ["V", "Ego-Sicht"], ["P", "Fotos"], ["Z", "Holztafel"], ["N", "Affen-Sachen wechseln"], ["F2", "Beitritts-Code kopieren"], ["Esc", "Menü und Einstellungen"]]

const TOUCH := preload("res://touch.gd")

var main: Node
var seite := ""
var tafel: PanelContainer
var figur: PanelContainer
var tafel_titel: Label
var seiten := {}        # Name -> Control
var knoepfe := {}       # Name -> Button
var weiter: Button
var weiter_text: Label
var skin_lbl: Label
var sicher := -1        # Welt, bei der "Neu anfangen" schon einmal gedrückt wurde


func bauen(bg: Control) -> void:
	var m = main
	var stil: Theme = m.guistil.stil_theme()
	var hoch: int = 128 if m.mobile else 262  # Handy: flacher Bildschirm, alles rückt zusammen
	# Holzschild mit dem Namen
	var schild := PanelContainer.new()
	schild.add_theme_stylebox_override("panel", m.guistil.brett())
	schild.position = Vector2(56, 16 if m.mobile else 44)
	bg.add_child(schild)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", -6)
	schild.add_child(sv)
	var titel: Label = m._lbl(sv, 48 if m.mobile else 76, Color(1, 0.82, 0.26))
	titel.text = "DSCHUNGELSÄGE"
	titel.add_theme_constant_override("outline_size", 16)
	titel.add_theme_color_override("font_outline_color", Color(0.22, 0.1, 0.02))
	titel.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	titel.add_theme_constant_override("shadow_offset_y", 6)
	var unter: Label = m._lbl(sv, 21, Color(0.9, 1, 0.8))
	unter.text = "Fällt den ganzen Dschungel. Bis zum Mega-Baum."
	unter.visible = not m.mobile
	unter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Knopf-Spalte
	var spalte := VBoxContainer.new()
	spalte.theme = stil
	spalte.position = Vector2(56, hoch)
	spalte.custom_minimum_size = Vector2(400, 0)
	spalte.add_theme_constant_override("separation", 9 if m.mobile else 14)
	bg.add_child(spalte)
	weiter = _knopf(spalte, "Weiterspielen", 34, 92, func(): m._host(true))
	weiter_text = m._lbl(spalte, 18, LEISE)
	weiter_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for k in [["welten", "Welten"], ["freunde", "Mit Freunden spielen"], ["tasten", "Steuerung"]]:
		knoepfe[k[0]] = _knopf(spalte, k[1], 25, 66, func(): zeig("" if seite == k[0] else k[0]))
	_knopf(spalte, "Einstellungen", 25, 66, func():
		zeig("")
		m.open_overlay("einstellungen"))
	_knopf(spalte, "Beenden", 25, 66, func(): m.get_tree().quit()).theme_type_variation = "GhostButton"
	# Meldung und Version
	m.menu_status = m._lbl(bg, 21, Color(1, 0.72, 0.45))
	m.menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.menu_status.add_theme_constant_override("outline_size", 8)
	m.menu_status.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
	m.menu_status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	m.menu_status.offset_left = 58
	m.menu_status.offset_top = -170
	m.menu_status.offset_right = 1000
	m.menu_status.offset_bottom = -64
	m.menu_status.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	m.menu_status.text = Engine.get_meta("menu_msg", "")
	var ver: Label = m._lbl(bg, 16, LEISE)
	ver.text = "Version %d" % m.VERSION
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ver.offset_left = 58
	ver.offset_top = -46
	ver.offset_bottom = -20
	# Tafel
	tafel = PanelContainer.new()
	tafel.theme = stil
	tafel.add_theme_stylebox_override("panel", m.guistil.brett())
	tafel.position = Vector2(496, hoch)
	tafel.custom_minimum_size = Vector2(660, 0)
	tafel.visible = false
	bg.add_child(tafel)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 14)
	tafel.add_child(tv)
	tafel_titel = m._lbl(tv, 32, GOLD)
	for s in ["welten", "freunde", "tasten"]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		tv.add_child(v)
		seiten[s] = v
	_welten()
	_freunde(seiten.freunde)
	_tasten(seiten.tasten)
	_figur(bg, stil)
	m._pick_slot(_beste_welt())
	_weiter_neu()


func _knopf(parent: Node, text: String, gr: int, hoch: int, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, hoch)
	b.add_theme_font_size_override("font_size", gr)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func zeig(s: String) -> void:
	seite = s
	sicher = -1
	tafel.visible = s != ""
	figur.visible = not (main.mobile and tafel.visible)
	for k in seiten:
		seiten[k].visible = k == s
	if s == "":
		return
	tafel_titel.text = {"welten": "Deine Welten", "freunde": "Mit Freunden spielen", "tasten": "Steuerung"}[s]
	if s == "welten":
		_welten()
	_passen.call_deferred()
	tafel.pivot_offset = Vector2(0, 60)
	tafel.scale = Vector2(0.94, 0.94)
	tafel.create_tween().tween_property(tafel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Umbrechende Texte kennen ihre Höhe erst einen Moment später
func _passen() -> void:
	await get_tree().process_frame
	tafel.reset_size()


# ---------------------------------------------------------------- Welten

## Zuletzt gespielte Welt; ohne Merker die erste, die es gibt
func _beste_welt() -> int:
	var i := int(Engine.get_meta("slot", main.cfg.get("welt", 0)))
	if FileAccess.file_exists(main._slot_path(i)):
		return i
	for k in 3:
		if FileAccess.file_exists(main._slot_path(k)):
			return k
	return i


func _weiter_neu() -> void:
	var i := int(Engine.get_meta("slot", 0))
	var da: bool = FileAccess.file_exists(main.save_path)
	weiter.text = "Weiterspielen" if da else "Neues Spiel"
	weiter_text.text = _beschreibung(i) if da else "Deine erste Welt wartet auf dich."
	for c in weiter.pressed.get_connections():
		weiter.pressed.disconnect(c.callable)
	weiter.pressed.connect(func(): _los(i, da))


func _beschreibung(i: int) -> String:
	var d = JSON.parse_string(FileAccess.get_file_as_string(main._slot_path(i)))
	if typeof(d) != TYPE_DICTIONARY:
		return "Welt %d" % (i + 1)
	var z := clampi(int(d.get("zone", 1)), 1, main.MAX_ZONE)
	return "Welt %d  ·  Zone %d, %s  ·  %s Geld" % [i + 1, z, main.ZONES[z].name, main.fmt(float(d.get("money", 0)))]


func _los(i: int, laden: bool) -> void:
	main._pick_slot(i)
	main.cfg.welt = i
	main._save_settings()
	if main.menues and not main.menues.headless:  # erst das Ladebild zeigen: das erste Bild der Welt dauert am längsten
		if is_instance_valid(main.menues.lade_ebene):
			return  # doppelt getippt
		main.menues.ladebild()
		await get_tree().process_frame
		await get_tree().process_frame
	main._host(laden)


func _welten() -> void:
	var v: VBoxContainer = seiten.welten
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	for i in 3:
		var da := FileAccess.file_exists(main._slot_path(i))
		var k := PanelContainer.new()
		k.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card" if da else "card_off"))
		v.add_child(k)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		k.add_child(r)
		var t: Label = main.guistil._label(r, _beschreibung(i) if da else "Welt %d  ·  noch leer" % (i + 1), 20, main.guistil.INK, true)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not da:
			_knopf(r, "Anfangen", 20, 54, func(): _los(i, false))
			continue
		var neu := _knopf(r, "Wirklich neu?" if sicher == i else "Neu", 18, 54, func():
			if sicher == i:
				_los(i, false)
			else:
				sicher = i
				_welten()
				_passen())
		neu.theme_type_variation = "GhostButton"
		_knopf(r, "Spielen", 20, 54, func(): _los(i, true))
	if sicher >= 0:
		var w: Label = main._lbl(v, 18, Color(1, 0.75, 0.5))
		w.text = "Achtung: Der alte Stand von Welt %d wird dann überschrieben." % (sicher + 1)


# ---------------------------------------------------------------- Freunde

func _freunde(v: VBoxContainer) -> void:
	var m = main
	var a: Label = m._lbl(v, 19, LEISE)
	a.text = "Dein Freund startet seine Welt. Links unten im Spiel steht sein Code, den tippst du hier ein."
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	a.custom_minimum_size = Vector2(590, 0)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	v.add_child(r)
	m.ip_edit = LineEdit.new()
	m.ip_edit.placeholder_text = "Code, zum Beispiel KQ3-7XBA"
	m.ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.ip_edit.custom_minimum_size = Vector2(0, 58)
	m.ip_edit.add_theme_font_size_override("font_size", 24)
	m.ip_edit.text_submitted.connect(func(_t): m._join())
	r.add_child(m.ip_edit)
	_knopf(r, "Beitreten", 22, 58, m._join)
	var zuletzt: Array = m._recent_hosts()
	if not zuletzt.is_empty():
		var z := HBoxContainer.new()
		z.add_theme_constant_override("separation", 8)
		v.add_child(z)
		m._lbl(z, 18, LEISE).text = "Zuletzt: "
		for code in zuletzt:
			var b := _knopf(z, code, 17, 42, func():
				m.ip_edit.text = code
				m._join())
			b.theme_type_variation = "GhostButton"
	m._lbl(v, 21, GOLD).text = "Spiele in deinem WLAN"
	m.lan_box = VBoxContainer.new()
	m.lan_box.add_theme_constant_override("separation", 8)
	v.add_child(m.lan_box)
	m._lbl(m.lan_box, 17, LEISE).text = "Suche..."
	var b2: Label = m._lbl(v, 17, LEISE)
	b2.text = "Willst du einladen? Starte einfach deine Welt und gib deinen Code weiter ([F2] kopiert ihn)."
	b2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b2.custom_minimum_size = Vector2(590, 0)


func _tasten(v: VBoxContainer) -> void:
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 9)
	v.add_child(g)
	if main.mobile:
		g.columns = 2
	for t in (TOUCH.HILFE if main.mobile else TASTEN):
		var kappe := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.95, 0.72, 0.13)
		sb.border_color = Color(0.4, 0.22, 0.05)
		sb.border_width_bottom = 4
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(5)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		kappe.add_theme_stylebox_override("panel", sb)
		kappe.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		g.add_child(kappe)
		main.guistil._label(kappe, t[0] if t[0] != "Z" else main._bind_text("holztafel"), 17, main.guistil.INK, true)
		var l: Label = main._lbl(g, 18, Color(1, 0.96, 0.86))
		l.text = t[1]
		l.custom_minimum_size = Vector2(160, 0)
		if main.mobile:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 440


# ---------------------------------------------------------------- Dein Holzfäller

func _figur(bg: Control, stil: Theme) -> void:
	var m = main
	var p := PanelContainer.new()
	figur = p
	p.theme = stil
	p.add_theme_stylebox_override("panel", m.guistil.brett())
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_right = -48
	p.offset_bottom = -44
	bg.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	m._lbl(v, 24, GOLD).text = "Dein Holzfäller"
	m.name_edit = LineEdit.new()
	m.name_edit.placeholder_text = "Dein Name"
	if str(m.cfg.name).strip_edges() == "":  # einmal würfeln und behalten: am Namen hängen Haus, Äxte und Rucksack
		m.cfg.name = "Holzfäller%d" % (randi() % 100)
		m._save_settings()
	m.name_edit.text = m.cfg.name
	m.name_edit.max_length = 20
	m.name_edit.custom_minimum_size = Vector2(380, 52)
	m.name_edit.add_theme_font_size_override("font_size", 23)
	v.add_child(m.name_edit)
	m.skin_pick = OptionButton.new()  # hält nur die Auswahl, gezeigt werden die Pfeile
	for sk in m.SKINS:
		m.skin_pick.add_item(sk.name)
	m.skin_pick.selected = clampi(int(Engine.get_meta("last_skin", int(m.cfg.get("skin", 0)))), 0, m.SKINS.size() - 1)
	m.skin_pick.visible = false
	v.add_child(m.skin_pick)
	var r := HBoxContainer.new()
	v.add_child(r)
	_knopf(r, "◀", 24, 52, func(): _skin(-1)).custom_minimum_size.x = 58
	skin_lbl = m._lbl(r, 21, Color(1, 0.96, 0.86))
	skin_lbl.text = m.SKINS[m.skin_pick.selected].name
	skin_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skin_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_knopf(r, "▶", 24, 52, func(): _skin(1)).custom_minimum_size.x = 58
	m.name_edit.text_changed.connect(func(t: String):
		m.cfg.name = t.strip_edges()
		m._save_settings()
		if is_instance_valid(m.menu_dummy):
			m.menu_dummy.player_name = t)


func _skin(d: int) -> void:
	var m = main
	var i := posmod(m.skin_pick.selected + d, m.SKINS.size())
	m.skin_pick.selected = i
	skin_lbl.text = m.SKINS[i].name
	m.cfg.skin = i
	m._save_settings()
	if is_instance_valid(m.menu_dummy):
		m.menu_dummy._apply_skin(i)


# ---------------------------------------------------------------- Prüfen

## Kontrollbilder (--menuebild, ohne --host)
func posen() -> void:
	if main.mobile:
		main.get_window().size = Vector2i(1200, 540)
		main.shot_posen.append(["handy_menue", func(): zeig("")])
		for s in seiten:
			main.shot_posen.append(["handy_menue_" + s, func(): zeig(s)])
		return
	main.get_window().size = Vector2i(1920, 1080)
	main.shot_posen.append(["menue_start", func(): zeig("")])
	for s in seiten:
		main.shot_posen.append(["menue_" + s, func(): zeig(s)])
	main.shot_posen.append(["menue_klein", func():
		main.get_window().size = Vector2i(1280, 720)
		zeig("welten")])
