extends Node
## Hauptmenü (Update 139): links große Holz-Knöpfe, rechts davon genau eine Tafel (Welten, Freunde, Tasten),
## unten rechts dein Holzfäller mit Name und Aussehen. Die Felder heißen in main.gd wie früher (name_edit, ip_edit ...).

const GOLD := Color(1, 0.85, 0.4)
const LEISE := Color(0.86, 0.88, 0.78)
const TASTEN := [["", "laufen"], ["sprint", "rennen"], ["jump", "springen"], ["chop", "hacken"], ["shoot", "Waffe gegen Affen"], ["interact", "benutzen, kaufen"],
	["stamm", "Stamm werfen"], ["inventory", "Rucksack"], ["weltkarte", "Karte"], ["aufgaben", "Aufgaben"], ["tagebuch", "Tagebuch"], ["build", "bauen"], ["view", "Ego-Sicht"], ["photo", "Fotos"], ["holztafel", "Holztafel"], ["affensache", "Affen-Sachen wechseln"], ["copy_ip", "deinen Code kopieren"], ["Esc", "Menü und Einstellungen"]]

const SPEICHER := preload("res://speicher.gd")
const WELTEN := preload("res://welten.gd")
const TOUCH := preload("res://touch.gd")
const WAHL := preload("res://weltwahl.gd")

var main: Node
var seite := ""
var tafel: PanelContainer
var figur: PanelContainer
var tafel_titel: Label
var tafel_rolle: ScrollContainer   # nur am Handy
var schild: PanelContainer
var ver: Label
var seiten := {}        # Name -> Control
var knoepfe := {}       # Name -> Button
var weiter: Button
var weiter_text: Label
var skin_lbl: Label
var stand_karte: PanelContainer   # Freunde-Tafel
var stand_text: Label
var stopp: Button
var eingabe: VBoxContainer
var freunde_titel: Label
var freunde_rolle: ScrollContainer
var freunde_liste: VBoxContainer
var eigen: HBoxContainer
var eigen_code: Label
var netz_zeile: HBoxContainer
var netz_hilfe: Label
var netz_knopf: Button
var eigen_hilfe: Label
var welt := 0            # Welt, um die es auf den Seiten "welt" und "name" geht
var sicher := -1         # früherer Stand, bei dem schon einmal gedrückt wurde (0 = "Neu anfangen")
var bericht_text := ""


func bauen(bg: Control) -> void:
	var m = main
	var stil: Theme = m.guistil.stil_theme()
	var hoch: int = 110 if m.mobile else 262  # Handy: flacher Bildschirm, alles rückt zusammen
	# Holzschild mit dem Namen
	schild = PanelContainer.new()
	schild.add_theme_stylebox_override("panel", m.guistil.brett())
	schild.position = Vector2(56, 12 if m.mobile else 44)
	bg.add_child(schild)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", -6)
	schild.add_child(sv)
	var titel: Label = m._lbl(sv, 42 if m.mobile else 76, Color(1, 0.82, 0.26))
	titel.text = "TREE'S A CROWD"
	titel.add_theme_constant_override("outline_size", 16)
	titel.add_theme_color_override("font_outline_color", Color(0.22, 0.1, 0.02))
	titel.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	titel.add_theme_constant_override("shadow_offset_y", 6)
	var unter: Label = m._lbl(sv, 21, Color(0.9, 1, 0.8))
	unter.text = "Two's company, tree's a crowd, four's a forest."
	unter.visible = not m.mobile
	unter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Knopf-Spalte
	var spalte := VBoxContainer.new()
	spalte.theme = stil
	spalte.position = Vector2(56, hoch)
	spalte.custom_minimum_size = Vector2(400, 0)
	spalte.add_theme_constant_override("separation", 6 if m.mobile else 14)
	bg.add_child(spalte)
	weiter = _knopf(spalte, "Weiterspielen", 34, 84 if m.mobile else 92, func(): m._host(true))
	weiter.theme_type_variation = "LosKnopf"
	weiter_text = m._lbl(spalte, 18, LEISE)
	weiter_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var kn: int = 80 if m.mobile else 66  # Handy: so hoch, wie sechs Knöpfe aufs Bild passen
	for k in [["welten", "Welten"], ["freunde", "Mit Freunden spielen"], ["tasten", "Steuerung"]]:
		knoepfe[k[0]] = _knopf(spalte, k[1], 25, kn, func(): zeig("" if seite == k[0] else k[0]))
	_knopf(spalte, "Einstellungen", 25, kn, func():
		zeig("")
		m.open_overlay("einstellungen"))
	knoepfe.update = _knopf(spalte, "Update laden", 25, kn, func(): zeig("update"))
	knoepfe.update.visible = false
	knoepfe.ende = _knopf(spalte, "Beenden", 25, kn, func(): m.get_tree().quit())
	knoepfe.ende.theme_type_variation = "GhostButton"
	# Sprache: oben rechts, wo sie jeder sucht
	var spr: Button = m.sprache_knopf(bg)
	spr.theme = stil
	spr.theme_type_variation = "GhostButton"
	spr.set_meta("finger", m.FINGER_ENG)
	spr.add_theme_font_size_override("font_size", 21)
	spr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	spr.offset_left = -188
	spr.offset_right = -48
	spr.offset_top = 14 if m.mobile else 44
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
	ver = m._lbl(bg, 16, LEISE)
	ver.text = "Version %d" % m.VERSION
	if m.probe.hier:
		ver.text = "Probe bis Zone %d  ·  Version %d" % [m.probe.ENDE, m.VERSION]
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ver.offset_left = 470 if m.mobile else 58
	ver.offset_top = -46
	ver.offset_bottom = -20
	# Tafel
	tafel = PanelContainer.new()
	tafel.theme = stil
	tafel.add_theme_stylebox_override("panel", m.guistil.brett())
	tafel.position = Vector2(496, 12 if m.mobile else hoch)
	tafel.custom_minimum_size = Vector2(660, 0)
	tafel.visible = false
	bg.add_child(tafel)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 14)
	tafel.add_child(tv)
	var tk := HBoxContainer.new()
	tv.add_child(tk)
	tafel_titel = m._lbl(tk, 32, GOLD)
	tafel_titel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tafel_titel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var zu := _knopf(tk, "✕", 40 if m.mobile else 26, 46, func(): zeig(""))
	zu.theme_type_variation = "GhostButton"
	tafel_titel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # lange Titel machten die Tafel am Handy bis an den Rand breit
	var platz: Control = tv
	if m.mobile:  # volle Höhe, und was nicht aufs Bild passt, rollt
		tafel_rolle = ScrollContainer.new()
		tafel_rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		tv.add_child(tafel_rolle)
		platz = VBoxContainer.new()
		platz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tafel_rolle.add_child(platz)
		m.ui_root.resized.connect(_passen)
	for s in ["welten", "freunde", "tasten", "welt", "name", "umzug", "bericht", "update", "neu", "gemuet"]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		platz.add_child(v)
		seiten[s] = v
	_welten()
	_freunde(seiten.freunde)
	_tasten(seiten.tasten)
	_figur(bg, stil)
	m._pick_slot(_beste_welt())
	_weiter_neu()
	if Engine.get_meta("menu_freunde", false):  # Beitreten hat nicht geklappt oder der Freund ist weg
		Engine.remove_meta("menu_freunde")
		_stand(m.menu_status.text, false)
		m.menu_status.text = ""
		zeig("freunde")


func _knopf(parent: Node, text: String, gr: int, hoch: int, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, hoch)
	b.set_meta("finger", main.FINGER_ENG)
	b.add_theme_font_size_override("font_size", gr)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func zeig(s: String) -> void:
	seite = s
	sicher = -1
	tafel.visible = s != ""
	for c in [figur, schild, ver]:
		c.visible = not (main.mobile and tafel.visible)
	for k in seiten:
		seiten[k].visible = k == s
	for k in ["welten", "freunde", "tasten", "update"]:  # welcher Knopf gehört zu der Tafel, die offen ist?
		knoepfe[k].theme_type_variation = "OffenKnopf" if k == ("welten" if s in ["welt", "name", "umzug"] else s) else ""
	if tafel_rolle:
		tafel_rolle.scroll_vertical = 0
	if s == "":
		return
	tafel_titel.text = {"welten": "Deine Welten", "freunde": "Mit Freunden spielen", "tasten": "Steuerung", "welt": "Deine Welt", "name": "Wie soll dein Camp heißen?", "umzug": "Welt mitnehmen",
		"bericht": "Das Spiel ist letztes Mal einfach ausgegangen", "update": "Ein Update ist da", "neu": "Was ist neu?", "gemuet": "Mach es dir gemütlich"}[s]
	if s == "welten":
		_welten()
	if s == "welt":
		_welt_seite()
	if s == "name":
		_name_seite()
	if s == "tasten":  # vielleicht gerade umbelegt
		_leer(seiten.tasten)
		_tasten(seiten.tasten)
	if s == "umzug":  # Update 166
		_leer(seiten.umzug)
		preload("res://umzug.gd").seite(main, seiten.umzug)
	if s == "freunde":
		_freunde_neu()
		main.einladen.nachsehen()
		if main.ip_edit.text == "" and not main.mobile:  # am Handy würde das Lesen eine Warnung zeigen
			main.ip_edit.text = _code_aus(DisplayServer.clipboard_get(), false)
	_passen.call_deferred()
	tafel.pivot_offset = Vector2(0, 60)
	tafel.scale = Vector2(0.94, 0.94)
	tafel.create_tween().tween_property(tafel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Umbrechende Texte kennen ihre Höhe erst einen Moment später
func _passen() -> void:
	await get_tree().process_frame
	if tafel_rolle:
		var rest := tafel.get_combined_minimum_size().y - tafel_rolle.get_combined_minimum_size().y  # Rahmen und Kopf
		tafel_rolle.custom_minimum_size.y = minf(tafel_rolle.get_child(0).get_combined_minimum_size().y, main.ui_root.size.y - tafel.position.y * 2.0 - rest)
	tafel.reset_size()


# ---------------------------------------------------------------- Welten

## Zuletzt gespielte Welt; ohne Merker die erste, die es gibt
func _beste_welt() -> int:
	var i := int(Engine.get_meta("slot", main.cfg.get("welt", 0)))
	if SPEICHER.gibt_es(main._slot_path(i)):
		return i
	for k in 3:
		if SPEICHER.gibt_es(main._slot_path(k)):
			return k
	return i


func _weiter_neu() -> void:
	var i := int(Engine.get_meta("slot", 0))
	var da: bool = SPEICHER.gibt_es(main.save_path)
	weiter.text = "Weiterspielen" if da else "Neues Spiel"
	weiter_text.text = "Deine erste Welt wartet auf dich."
	weiter_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED if da else Node.AUTO_TRANSLATE_MODE_ALWAYS
	if da:
		var d := _kurz(i)
		weiter_text.text = main.SPRACHE.verdecken(_welt_name(i, d)) + "  ·  " + tr(_wo(d))
	for c in weiter.pressed.get_connections():
		weiter.pressed.disconnect(c.callable)
	weiter.pressed.connect(func(): _los(i, true) if da else _neu(i))


func _kurz(i: int) -> Dictionary:
	return WELTEN.kurz(SPEICHER.lesen(main._slot_path(i)).daten)


func _welt_name(i: int, d: Dictionary) -> String:
	return d.name if d.name != "" else tr("Welt %d" % (i + 1))


func _wo(d: Dictionary) -> String:
	var z := clampi(d.zone, 1, main.MAX_ZONE)
	return "Zone %d, %s" % [z, main.ZONES[z].name]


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
	main.anfang.neu = not laden  # Update 158: Holzfäller gestalten, Szene, erster Baum
	await main._host(laden)
	if not main.in_game and main.menues:  # hat nicht geklappt, der Grund steht im Menü
		main.menues.lade_weg()


func _neu(i: int) -> void:
	welt = i
	zeig("name")


func _leer(v: Node) -> void:
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()


func _karte(parent: Node, style := "card") -> HBoxContainer:
	var k := PanelContainer.new()
	k.add_theme_stylebox_override("panel", main.guistil.kachel_sb(style))
	parent.add_child(k)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	k.add_child(r)
	return r


## Bild der Welt in einem dunklen Rahmen; ohne Bild steht dort ein Baum
func _weltbild(parent: Node, i: int, gr: Vector2) -> void:
	var rahmen := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.36, 0.22, 0.1)
	sb.set_content_margin_all(4)
	sb.set_corner_radius_all(5)
	rahmen.add_theme_stylebox_override("panel", sb)
	rahmen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(rahmen)
	var t := TextureRect.new()
	t.custom_minimum_size = gr
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var b: Texture2D = WELTEN.bild(main._slot_path(i))
	t.texture = b if b else main.icon_tex("t_zone")
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if b else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rahmen.add_child(t)


## Zwei Zeilen: Name (nie übersetzen), darunter wo und wie lange
func _zeilen(parent: Node, name_text: String, zeilen: Array) -> void:
	var n := VBoxContainer.new()
	n.add_theme_constant_override("separation", 0)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(n)
	var nl: Label = main.guistil._label(n, main.SPRACHE.verdecken(name_text), 24, main.guistil.INK, true)
	nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for z in zeilen:
		if z != "":
			main.guistil._label(n, z, 17, main.guistil.INK)


func _welten() -> void:
	var v: VBoxContainer = seiten.welten
	_leer(v)
	for i in 3:
		var da := SPEICHER.gibt_es(main._slot_path(i))
		var r := _karte(v, "card" if da else "card_off")
		if not da:
			_zeilen(r, tr("Welt %d" % (i + 1)), ["Hier ist noch Platz für eine neue Welt."])
			_knopf(r, "Anfangen", 20, 54, func(): _neu(i)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
			continue
		var d := _kurz(i)
		_weltbild(r, i, Vector2(112, 63) if main.mobile else Vector2(176, 99))
		_zeilen(r, _welt_name(i, d), [_wo(d), WELTEN.dauer(d.spielzeit)])
		var mehr := _knopf(r, "Mehr", 18, 54, func():
			welt = i
			zeig("welt"))
		mehr.theme_type_variation = "GhostButton"
		mehr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_knopf(r, "Spielen", 22, 58, func(): _los(i, true)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	WAHL.zeilen(main, v)
	_knopf(v, "Welt auf ein anderes Gerät mitnehmen", 18, 50, func(): zeig("umzug")).theme_type_variation = "GhostButton"


## Eine Welt: umbenennen, zu einem früheren Stand zurück, neu anfangen
func _welt_seite() -> void:
	var v: VBoxContainer = seiten.welt
	_leer(v)
	var pfad: String = main._slot_path(welt)
	var d := _kurz(welt)
	var kopf := _karte(v)
	_weltbild(kopf, welt, Vector2(112, 63) if main.mobile else Vector2(208, 117))
	_zeilen(kopf, _welt_name(welt, d), [_wo(d), WELTEN.dauer(d.spielzeit), WELTEN.wann(d.zeit)])
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	v.add_child(r)
	var e := _name_feld(r, d.name)
	var um := func(_t := ""):
		if WELTEN.datei_benennen(pfad, e.text):
			_weiter_neu()
			_welt_seite()
	e.text_submitted.connect(um)
	_knopf(r, "Umbenennen", 20, 54, um)
	var alte := SPEICHER.fruehere(pfad)
	if not alte.is_empty():
		_satz(v, "Etwas ist schiefgelaufen? Hier kannst du zu einem früheren Stand zurück:", 18)
	var rolle := ScrollContainer.new()
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if main.mobile:  # dort rollt die ganze Tafel
		rolle.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	else:
		rolle.custom_minimum_size.y = minf(330.0, alte.size() * 82.0)
	rolle.visible = not alte.is_empty()
	v.add_child(rolle)
	var liste := VBoxContainer.new()
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolle.add_child(liste)
	for a in alte:
		var k := WELTEN.kurz(a.daten)
		var z := _karte(liste)
		var links := VBoxContainer.new()
		links.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		links.add_theme_constant_override("separation", -2)
		z.add_child(links)
		main.guistil._label(links, WELTEN.wann(k.zeit), 19, main.guistil.INK, true)
		var u: Array = [_wo(k), WELTEN.dauer(k.spielzeit)].filter(func(t): return t != "").map(func(t): return tr(t))
		main.guistil._label(links, "  ·  ".join(u), 16, main.guistil.INK).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_knopf(z, "Wirklich zurück?" if sicher == a.nr else "Dahin zurück", 18, 50, func():
			if sicher != a.nr:
				_fragen(a.nr)
				return
			sicher = -1
			_stand_holen(pfad, a.nr))
	var frage: Label = null
	if sicher > 0:
		frage = _satz(v, "Drück noch einmal. Dein jetziger Stand bleibt in der Liste, du kannst also wieder zurück.", 18)
	elif sicher == 0:
		frage = _satz(v, "Drück noch einmal. Dein jetziger Stand bleibt als früherer Stand liegen.", 18)
	var unten := HBoxContainer.new()
	unten.add_theme_constant_override("separation", 10)
	v.add_child(unten)
	_knopf(unten, "Alle Welten", 20, 54, func(): zeig("welten")).theme_type_variation = "GhostButton"
	var neu := _knopf(unten, "Wirklich neu?" if sicher == 0 else "Neu anfangen", 20, 54, func(): _neu(welt) if sicher == 0 else _fragen(0))
	neu.theme_type_variation = "GhostButton"
	var platz := Control.new()
	platz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unten.add_child(platz)
	_knopf(unten, "Spielen", 24, 58, func(): _los(welt, true))
	if main.mobile:  # unter den früheren Ständen wäre die Reihe halb abgeschnitten
		v.move_child(unten, 2)
		if frage:
			v.move_child(frage, 3)
	_passen()


func _fragen(nr: int) -> void:
	sicher = nr
	_welt_seite()


func _stand_holen(pfad: String, nr: int) -> void:
	var ging := SPEICHER.zurueck(pfad, nr)
	_weiter_neu()
	_welt_seite()
	_satz(seiten.welt, "Fertig. Du spielst jetzt mit dem früheren Stand weiter." if ging else "Das hat nicht geklappt. Dein jetziger Stand ist noch da.", 19)
	_passen()


func _name_feld(parent: Node, text: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = "Name von deinem Camp"
	e.text = text
	e.max_length = SPEICHER.NAME_LANG
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.custom_minimum_size = Vector2(0, 54)
	e.add_theme_font_size_override("font_size", 23)
	parent.add_child(e)
	return e


func _name_seite() -> void:
	var v: VBoxContainer = seiten.name
	_leer(v)
	_satz(v, "Der Name steht groß am Eingang. Du kannst ihn später ändern.", 20)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	v.add_child(r)
	var e := _name_feld(r, tr(WELTEN.NAME_OHNE))
	var i := welt
	var los := func(_t := ""):
		main.welten.neuer_name = e.text
		_los(i, false)
	e.text_submitted.connect(los)
	_knopf(r, "Los geht's", 24, 58, los)
	if not main.mobile:
		e.grab_focus.call_deferred()
		e.select_all.call_deferred()


# ---------------------------------------------------------------- Fehlerbericht und Update-Frage (Update 158)

## Gleich nach dem Start (main._ready), wenn das Spiel letztes Mal abgestürzt ist
func bericht() -> void:
	if not Engine.has_meta("absturz"):
		return
	bericht_text = str(Engine.get_meta("absturz"))
	Engine.remove_meta("absturz")
	print("Fehlerbericht liegt bereit, %d Zeilen" % bericht_text.count("\n"))
	var v: VBoxContainer = seiten.bericht
	_leer(v)
	_satz(v, "Das tut mir leid. Dein Spielstand ist sicher. Wenn du magst, kopier den Bericht und schick ihn dem, der das Spiel baut. Von allein wird nichts verschickt.", 20)
	var k := _karte(v)
	var rolle := ScrollContainer.new()
	rolle.custom_minimum_size = Vector2(590, 110 if main.mobile else 220)
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	k.add_child(rolle)
	var t: Label = main.guistil._label(rolle, bericht_text, 15, main.guistil.INK)
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	v.add_child(r)
	var kop := _knopf(r, "Bericht kopieren", 24, 60, func(): pass)
	kop.pressed.connect(func():
		DisplayServer.clipboard_set(bericht_text)
		kop.text = "Kopiert!")
	_knopf(r, "Weiter ohne Bericht", 20, 60, func(): zeig("")).theme_type_variation = "GhostButton"
	zeig("bericht")


## Drei kurze Zeilen nach einem Update, nur ein Mal. NEU_DATEI wird je Update neu gefüllt: version = VERSION des Updates,
## de und en je drei Zeilen ohne Tasten. Bleibt die Datei, wie sie war, kommt nichts.
const NEU_DATEI := "res://uebersetzung/neu.json"


static func neu_lesen() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(NEU_DATEI))
	if not d is Dictionary or not d.get("version") is float or not ["de", "en"].all(func(s): return d.get(s) is Array and not d[s].is_empty()):
		return {}
	return d


static func neu_test() -> Array:
	var d := neu_lesen()
	return [] if not d.is_empty() and ["de", "en"].all(func(s): return d[s].size() == 3 and d[s].all(func(z): return z is String and z.length() <= 90)) else ["neu.json: version, de und en mit je drei Zeilen bis 90 Zeichen"]


## Gleich nach dem Start (main._ready). In der Probe nicht, dort liegt das Neue oft hinter dem letzten Tor. Fehlerbericht und Freunde-Seite gehen vor, dann kommt es beim nächsten Mal
func neues() -> void:
	var d := neu_lesen()
	if main.probe.hier or d.is_empty() or int(d.version) > main.VERSION or int(d.version) <= int(main.cfg.neu_gesehen) or seite != "" or not OS.get_cmdline_user_args().is_empty():
		return
	main.cfg.neu_gesehen = int(d.version)
	main._save_settings()
	if range(3).any(func(i): return SPEICHER.gibt_es(main._slot_path(i))):  # wer neu anfängt, kennt das Alte nicht
		_neu_seite(d)
		zeig("neu")


func _neu_seite(d: Dictionary) -> void:
	var v: VBoxContainer = seiten.neu
	_leer(v)
	for z in d["en" if int(main.cfg.sprache) == 1 else "de"]:
		var l := _satz(v, "•  " + str(z), 22)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_knopf(v, "Alles klar", 24, 60, func(): zeig(""))


## Allererster Start: drei Fragen, eine Tafel, ein Knopf. Jede Wahl gilt sofort und ändert nur Einstellungen, die es sowieso gibt.
## [Frage, [[Antwort, {Einstellung: Wert}], ...]]   Die erste Antwort ist der Zustand am Anfang
## "hud" vergrößert auch das Startmenü: ab 1.2 liegt dort die Holzfäller-Tafel über dieser Seite, am Handy ist gar kein Platz mehr
const GEMUET := [
	["Wie groß soll die Schrift sein?", [["Normal", {"menu": 1.0, "hud": 1.0}], ["Größer", {"menu": 1.2, "hud": 1.1}], ["Riesig", {"menu": 1.4, "hud": 1.15}]]],
	["Darf das Bild wackeln und blitzen?", [["Ja, gern", {"shake": true, "sanft": false}], ["Lieber ruhig", {"shake": false, "sanft": true}]]],
	["Welche Farben siehst du schlecht?", [["Keine", {"farb": 0}], ["Rot und Grün", {"farb": 1}], ["Blau und Gelb", {"farb": 3}]]]]


## Gleich nach dem Start (main._ready). Nur wer hier noch nie gespielt hat, wird gefragt, und nur ein Mal
func gemuetlich() -> void:
	if main.cfg.gemuet or seite != "" or not OS.get_cmdline_user_args().is_empty():
		return
	main.cfg.gemuet = true
	main._save_settings()
	if not range(3).any(func(i): return SPEICHER.gibt_es(main._slot_path(i))):
		_gemuet_seite()
		zeig("gemuet")


func _gemuet_seite() -> void:
	var v: VBoxContainer = seiten.gemuet
	_leer(v)
	for frage in GEMUET:
		_satz(v, frage[0], 22)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		v.add_child(r)
		for a in frage[1]:
			var werte: Dictionary = a[1].duplicate()
			if main.mobile:
				werte.erase("hud")
			var an: bool = werte.keys().all(func(k): return main.cfg[k] == werte[k])
			var b := _knopf(r, ("✓ " if an else "") + tr(a[0]), 20, 52, func(): _gemuet_wahl(werte))
			b.theme_type_variation = "AnKnopf" if an else "AusKnopf"
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_satz(v, "So groß ist die Schrift im Spiel.", int(18 * float(main.cfg.menu)))
	_satz(v, "Du kannst das später in den Einstellungen ändern.", 18)
	_knopf(v, "Passt so", 26, 60, func(): zeig(""))


func _gemuet_wahl(werte: Dictionary) -> void:
	main.cfg.merge(werte, true)
	main._apply_settings()
	main._save_settings()
	_gemuet_seite.call_deferred()   # der gedrückte Knopf darf nicht mitten im Druck verschwinden
	_passen.call_deferred()


static func gemuet_test(cfg: Dictionary) -> Array:
	var f := []
	for frage in GEMUET:
		for a in frage[1]:
			for k in a[1]:
				if not cfg.has(k) or typeof(cfg[k]) != typeof(a[1][k]):
					f.append("Erste Fragen: Einstellung %s passt nicht" % k)
	return f


## Handy: Godot weiß nicht, ob WLAN da ist. Also einmal fragen, mit Größe; die Antwort gilt für alle Updates danach.
func update_frage() -> void:
	var gr := await _update_groesse()
	if main.in_game or main.update_laeuft:
		return
	var v: VBoxContainer = seiten.update
	_leer(v)
	var schon := int(main.cfg.upd_handy) == 2
	_satz(v, "Update %d ist etwa %d MB groß. Ohne WLAN verbraucht das dein Datenvolumen." % [main.update_neu, gr], 22)
	_knopf(v, "Jetzt laden", 24, 62, func(): _update_antwort(2, true))
	if not schon:
		_knopf(v, "Updates immer gleich laden", 20, 58, func(): _update_antwort(1, true))
	_knopf(v, "Jetzt nicht", 20, 58, func(): _update_antwort(2, false)).theme_type_variation = "GhostButton"
	if schon or seite == "bericht":  # er wollte selbst entscheiden: nur ein Knopf, keine Tafel im Weg
		_update_knopf()
		return
	zeig("update")


func _update_knopf() -> void:
	knoepfe.update.visible = true
	knoepfe.ende.visible = not main.mobile  # dort ist nur für sechs Knöpfe Platz, zu geht das Spiel mit der Zurück-Geste


func _update_antwort(merken: int, laden: bool) -> void:
	main._set_cfg("upd_handy", merken)
	zeig("")
	if laden:
		main._do_update()
	else:
		_update_knopf()


## Größe in MB, ohne die Datei zu laden
func _update_groesse() -> int:
	var h := HTTPRequest.new()
	h.accept_gzip = false
	h.timeout = 6.0
	add_child(h)
	var mb := 50
	if h.request(main.update_url, [], HTTPClient.METHOD_HEAD) == OK:
		var a: Array = await h.request_completed
		if a[0] == HTTPRequest.RESULT_SUCCESS and a[1] == 200:
			for z: String in a[2]:
				if z.to_lower().begins_with("content-length:"):
					mb = maxi(1, ceili(float(z.get_slice(":", 1)) / 1e6))
	h.queue_free()
	return mb


# ---------------------------------------------------------------- Freunde

func _freunde(v: VBoxContainer) -> void:
	var m = main
	# Fortschritt beim Beitreten, danach der Grund, falls es nicht geklappt hat
	stand_karte = PanelContainer.new()
	stand_karte.add_theme_stylebox_override("panel", m.guistil.kachel_sb("card"))
	stand_karte.visible = false
	v.add_child(stand_karte)
	var sr := HBoxContainer.new()
	sr.add_theme_constant_override("separation", 12)
	stand_karte.add_child(sr)
	stand_text = m.guistil._label(sr, "", 22, m.guistil.INK, true)
	stand_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stand_text.custom_minimum_size = Vector2(340, 0)
	stand_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stand_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stopp = _knopf(sr, "Abbrechen", 22, 58, func():
		m.einladen.abbrechen()
		_stand("", false))
	stopp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Code eintippen
	eingabe = VBoxContainer.new()
	eingabe.add_theme_constant_override("separation", 10)
	v.add_child(eingabe)
	_satz(eingabe, "Tipp den Code von deinem Freund ein:", 20)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	eingabe.add_child(r)
	m.ip_edit = LineEdit.new()
	m.ip_edit.placeholder_text = "z. B. KQ3-7XBA"
	m.ip_edit.text = Engine.get_meta("freundcode", "")
	m.ip_edit.secret = m.cfg.streamer
	m.ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.ip_edit.custom_minimum_size = Vector2(0, 64)
	m.ip_edit.add_theme_font_size_override("font_size", 28)
	m.ip_edit.text_submitted.connect(func(_t): _beitreten(m.ip_edit.text))
	r.add_child(m.ip_edit)
	_knopf(r, "Einfügen", 18, 64, func(): m.ip_edit.text = _code_aus(DisplayServer.clipboard_get(), true)).theme_type_variation = "GhostButton"
	_knopf(r, "Beitreten", 26, 64, func(): _beitreten(m.ip_edit.text))
	# Freunde
	freunde_titel = m._lbl(eingabe, 24, GOLD)
	freunde_titel.text = "Deine Freunde"
	freunde_rolle = ScrollContainer.new()
	freunde_rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	eingabe.add_child(freunde_rolle)
	freunde_liste = VBoxContainer.new()
	freunde_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	freunde_liste.add_theme_constant_override("separation", 8)
	freunde_rolle.add_child(freunde_liste)
	# eigener Code, sobald es einen gibt
	eigen = HBoxContainer.new()
	eigen.add_theme_constant_override("separation", 14)
	eingabe.add_child(eigen)
	m._lbl(eigen, 24, GOLD).text = "Dein Code"
	eigen_code = m._lbl(eigen, 40, Color.WHITE)
	eigen_code.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	eigen_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var kop := _knopf(eigen, "Kopieren", 22, 58, func(): pass)
	kop.pressed.connect(func():
		DisplayServer.clipboard_set(m.einladen.mein_code())
		kop.text = "Kopiert!"
		await get_tree().create_timer(1.5).timeout
		kop.text = "Kopieren")
	eigen_hilfe = _satz(eingabe, "", 22)
	netz_zeile = HBoxContainer.new()
	netz_zeile.add_theme_constant_override("separation", 14)
	eingabe.add_child(netz_zeile)
	netz_hilfe = _satz(netz_zeile, "", 18)
	netz_hilfe.custom_minimum_size = Vector2(340, 0)
	netz_hilfe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	netz_knopf = _knopf(netz_zeile, "", 20, 58, func():
		m.einladen.internet(m.einladen.netz == null)
		_freunde_neu()
		m.einladen.nachsehen())
	netz_knopf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.einladen.stand.connect(_stand)
	m.einladen.freunde_neu.connect(func(): if seite == "freunde": _freunde_neu())


func _satz(parent: Node, text: String, gr: int) -> Label:
	var l: Label = main._lbl(parent, gr, LEISE)
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(590, 0)
	return l


## Findet einen Code auch mitten in einer Nachricht. alles: sonst den Text selbst nehmen
static func _code_aus(text: String, alles: bool) -> String:
	var t := RegEx.create_from_string("\\b[A-Z0-9]{3}-[A-Z0-9]{3,4}\\b").search(text.to_upper())
	return t.get_string() if t else (text.strip_edges().left(40) if alles else "")


## " kq3 7xba " -> "KQ3-7XBA"; Adressen mit Punkt bleiben, wie sie sind
static func _code_ordnen(text: String) -> String:
	var c := text.to_upper().replace(" ", "").strip_edges()
	return c.left(3) + "-" + c.right(4) if c.length() == 7 and not "-" in c and not "." in c else c


func _beitreten(text: String) -> void:
	var code := _code_ordnen(text)
	if code == "":
		_stand("Tipp zuerst den Code von deinem Freund ein.", false)
		return
	Engine.set_meta("freundcode", main.ip_edit.text)  # nach einem Fehler baut sich das Menü neu auf
	main.einladen.beitreten(code)


## Beim Verbinden bleibt nur Text und Abbrechen, ein Fehler steht über dem Code-Feld
func _stand(text: String, laeuft: bool) -> void:
	stand_karte.visible = text != ""
	stand_text.text = text
	stopp.visible = laeuft
	eingabe.visible = not laeuft
	_eigener_code()
	_passen()


func _freunde_neu(alle: Array = main.einladen.freunde()) -> void:
	for c in freunde_liste.get_children():
		freunde_liste.remove_child(c)
		c.queue_free()
	for f in alle:
		var k := PanelContainer.new()
		k.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card"))
		freunde_liste.add_child(k)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		k.add_child(r)
		var n := VBoxContainer.new()
		n.add_theme_constant_override("separation", -2)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.alignment = BoxContainer.ALIGNMENT_CENTER
		r.add_child(n)
		var nl: Label = main.guistil._label(n, main.SPRACHE.verdecken(main.SPRACHE.person(str(f.name))), 22, main.guistil.INK, true)
		nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		nl.clip_text = true
		nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if f.an:
			main.guistil._label(n, "● spielt gerade (%d Spieler)" % int(f.spieler), 17, main.guistil.GRUEN, true)
		elif main.einladen.netz:  # nur dann weiß es das Spiel sicher
			main.guistil._label(n, "gerade nicht da", 17, main.guistil.INK)
		_knopf(r, "Beitreten", 22, 54, func(): _beitreten(f.code)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var weg := _knopf(r, "✕", 24, 54, func(): pass)
		weg.pressed.connect(func():  # liegt neben Beitreten: erst fragen, der Code ist sonst weg
			if weg.text == "✕":
				weg.text = "Löschen?"
				get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_valid(weg): weg.text = "✕")
			else:
				main.einladen.vergessen(f.code))
		weg.theme_type_variation = "GhostButton"
		weg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	freunde_titel.visible = not alle.is_empty()
	freunde_rolle.visible = not alle.is_empty()
	_eigener_code()
	_passen()


func _eigener_code() -> void:
	var code: String = main.einladen.mein_code()
	var platz: bool = not stand_karte.visible  # Meldung und Einladen passen nicht zusammen aufs Bild
	if main.mobile:
		freunde_rolle.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	else:  # mit eigenem Code und Schalter bleibt Platz für zwei Freunde, die anderen rollen
		freunde_rolle.custom_minimum_size.y = minf(freunde_liste.get_combined_minimum_size().y, 360.0 if stand_karte.visible or main.einladen.netz == null else 165.0)
	eigen.visible = platz and code != ""
	eigen_hilfe.visible = platz
	eigen_code.text = main.SPRACHE.verdecken(code)
	var an: bool = main.einladen.netz != null
	netz_zeile.visible = platz
	netz_knopf.text = "Über das Internet: an" if an else "Über das Internet: aus"
	netz_hilfe.text = "Zum Ausprobieren: Ihr müsst es beide anhaben. Fremde Server verbinden euch und sehen dabei eure Internet-Adresse." if an else "Klappt es nicht? Macht beide diesen Schalter an."
	eigen_hilfe.text = ("Starte deine Welt und schick deinem Freund den Code." if main.einladen.netz else "Schick ihn deinen Freunden.") if code != "" else "Willst du einladen? Starte deine Welt, dein Code steht dann links unten im Spiel."


## Name der Taste, wie sie gerade belegt ist und auf dieser Tastatur heißt ("" = die vier Lauftasten, zum Beispiel WASD)
func _taste(akt: String) -> String:
	if akt == "":
		var vier := ["move_forward", "move_left", "move_back", "move_right"].map(_taste)
		return ("" if vier.all(func(x): return x.length() == 1) else " ").join(vier)
	return main._bind_text(akt).split(" / ")[0] if InputMap.has_action(akt) else akt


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
		main.guistil._label(kappe, t[0] if main.mobile else _taste(t[0]), 17, main.guistil.INK, true)
		var l: Label = main._lbl(g, 18, Color(1, 0.96, 0.86))
		l.text = t[1]
		l.custom_minimum_size = Vector2(160, 0)
		if main.mobile:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 440
	if not main.mobile:
		_knopf(v, "Belegung ändern", 20, 54, func():
			zeig("")
			main.einst_tab = 5
			main.open_overlay("einstellungen"))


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
		m.cfg.name = ("Lumberjack%d" if int(m.cfg.sprache) == 1 else "Holzfäller%d") % (randi() % 100)
		m._save_settings()
	m.name_edit.text = m.cfg.name
	m.name_edit.max_length = 20
	m.name_edit.secret = m.cfg.streamer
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
	if range(3).all(func(i): return not SPEICHER.gibt_es(main._slot_path(i))):  # frischer Test-Rechner: zwei Beispiel-Welten
		var jetzt := int(Time.get_unix_time_from_system())
		for e in [[0, 5, "Affenfels", 12400, 4000], [0, 5, "Affenfels", 13100, 2400], [0, 6, "Affenfels", 13900, 60], [1, 1, "", 900, 90000]]:
			SPEICHER._platz(main._slot_path(e[0]), 1)
			SPEICHER.schreiben(main._slot_path(e[0]), JSON.stringify({"money": 1200, "zone": e[1], "time": jetzt - e[4], "prog": {"weltname": e[2], "spielzeit": e[3]}}))
		main.get_viewport().get_texture().get_image().save_jpg(WELTEN.bild_pfad(main._slot_path(0)))
		_weiter_neu()
	Engine.set_meta("absturz", main.absturz._bericht("user://gibtsnicht.cfg"))
	bericht()
	_neu_seite(neu_lesen())
	_gemuet_seite()
	main.shot_posen.append(["gemuet_riesig", func():
		seiten.gemuet.get_child(1).get_child(2).pressed.emit()
		zeig("gemuet")])
	main.update_neu = 159
	main.update_url = "http://127.0.0.1:9/nichts"
	update_frage()
	var eigen := Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--fenster="))
	if main.mobile:
		if not eigen:
			main.get_window().size = Vector2i(1200, 540)
		main.shot_posen.append(["handy_menue", func(): zeig("")])
		for s in seiten:
			main.shot_posen.append(["handy_menue_" + s, func(): zeig(s)])
		_freunde_posen("handy_menue_freunde")
		WAHL.posen(main, "handy_menue_welten")
		return
	if not eigen:
		main.get_window().size = Vector2i(1920, 1080)
	main.shot_posen.append(["menue_start", func(): zeig("")])
	for s in seiten:
		main.shot_posen.append(["menue_" + s, func(): zeig(s)])
	main.shot_posen.append(["menue_welt_sicher", func():
		zeig("welt")
		_fragen(2)])
	_freunde_posen("menue_freunde")
	WAHL.posen(main, "menue_welten")
	main.shot_posen.append(["menue_klein", func():
		main.get_window().size = Vector2i(1280, 720)
		zeig("welten")])
	main.shot_posen.append(["menue_klein_welt", func(): zeig("welt")])


func _freunde_posen(vorn: String) -> void:
	main.shot_posen.append([vorn + "_drei", func():
		zeig("freunde")
		_freunde_neu([{"code": "KQ3-7XBA", "name": "Lena", "an": true, "spieler": 2, "version": 0}, {"code": "KQ3-7XBB", "name": "Tom", "an": true, "spieler": 1, "version": 0}, {"code": "KQ3-7XBC", "name": "Holzfäller42", "an": false, "spieler": 0, "version": 0}])])
	main.shot_posen.append([vorn + "_netz", func():
		zeig("freunde")
		main.einladen.internet(true)
		_freunde_neu([{"code": "KQ3-7XB", "name": "Lena", "an": true, "spieler": 2, "version": 0}, {"code": "KQ3-7XC", "name": "Tom", "an": false, "spieler": 0, "version": 0}, {"code": "KQ3-7XD", "name": "Mia", "an": false, "spieler": 0, "version": 0}])])
	main.shot_posen.append([vorn + "_laeuft", func(): _stand("Suche deinen Freund ...", true)])
	main.shot_posen.append([vorn + "_fehler", func(): _stand("Das hat nicht geklappt. Stimmt der Code? Spielt dein Freund gerade?", false)])
