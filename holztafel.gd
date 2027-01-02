extends Node
## Holztafel (Taste Z, auf englischen Tastaturen Y): ein geschnitztes Brett, das der Holzfäller in der Hand hält.
## Adrian: "so ein Handy oder so eine Steintafel, wo du navigieren kannst", "man muss viel zu viel rennen und suchen".
## Startseite = 8 große Kacheln. Fotos, Helfer (mit Befehlen), Preise, Kurier, Fähigkeiten, Heimweg, Karte, Aufgaben.
## - Das Brett ist ein echtes Modell (art/holztafel.py), einmal in einen eigenen SubViewport gemalt. Die Kacheln liegen als
##   normale Knöpfe darüber: so bleibt die Schrift scharf und die Maus trifft genau. Freunde sehen das Brett in der Hand.
## - Kurier und Helfer-Befehle prüft der Host. Der Heimweg läuft beim Spieler selbst (seine Position gehört ihm).
## - Die zwei Affen (Kurier, Lehrer) laufen bei allen gleich: affe_kommt / affe_geht.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const Figuren := preload("res://figuren.gd")
const GLB := "res://models/holztafel.glb"
const PX := 125.0                              # Bildpunkte je Modell-Einheit
const GR := Vector2(800, 1060)                 # Tafel in Bildpunkten
const FLAECHE := Rect2(105, 87, 590, 830)      # Öffnung im Rahmen
const KNOPF := Rect2(350, 910, 100, 100)       # Baumscheibe unten = Startseite
const INK := Color(1.0, 0.94, 0.8)      # helle Schrift auf den dunklen Kacheln; auf bunten Knöpfen dreht guistil.lesbar sie um
const GRUEN := Color(0.64, 0.92, 0.42)
const DUNKEL := Color(0.2, 0.11, 0.04)
const ROT := Color(1.0, 0.66, 0.52)
const KURIER_ANTEIL := 0.65                    # 35 % weniger als selbst verkaufen (und ohne Vielfalt-Bonus)
const KURIER_PAUSE := 300.0
const HEIM_PAUSE := 240.0
const HEIM_STEHEN := 3.0
const LAUF := 2.2                              # so lange läuft ein Affe heran (s)
const RUF_ZEIT := 45.0                         # so lange wartet ein gerufener Helfer bei dir
const PREISE_SEITE := 8
## [Seite, Name, Bild, Farbe]
const APPS := [["fotos", "Fotos", "ht_foto", Color(0.62, 0.85, 0.82)], ["helfer", "Meine Helfer", "helfer0", Color(0.99, 0.8, 0.5)],
	["preise", "Preise", "ht_preise", Color(0.98, 0.9, 0.52)], ["kurier", "Kurier", "ht_kurier", Color(0.68, 0.82, 0.97)],
	["lernen", "Fähigkeiten", "ht_lehrer", Color(0.87, 0.77, 0.95)], ["heim", "Heimweg", "ht_heim", Color(0.99, 0.74, 0.6)],
	["karte", "Karte", "ht_karte", Color(0.76, 0.9, 0.62)], ["aufgaben", "Aufgaben", "auftrag", Color(0.96, 0.9, 0.78)]]

var offen := false
var seite := ""            # "" = Startseite
var wer := ""              # Helfer, dessen Befehle offen sind (Name)
var blatt := 0             # Seite der Preisliste
var wurzel: Control        # die ganze Tafel
var heim_knopf: Button
var rolle: ScrollContainer # Handy: der Inhalt einer Seite rollt
var bild: TextureRect
var vp: SubViewport
var flaeche: Control
var schrift: Font
var schrift_fett: Font
var schrift_fein := 0.0
var auf := 0.0             # 0 = unten weg, 1 = in der Hand
var sig := ""
var acc := 0.0
var kurier_bis := 0.0      # lokal: Ende der Pause (s seit Start)
var kurier_da := {}        # Antwort vom Host: {n, hof, geld}
var heim_bis := 0.0
var heim_t := -1.0         # > 0: Stillstehen läuft
var heim_ort := Vector3.ZERO
var heim_lbl: Label
var lehrer_t := -1.0       # Lehrer ist unterwegs, dann geht das Fenster auf
var lehrer_da := false
var affen: Array = []      # alle: [{f, art, peer, start, t, geht, holz}]
var pausen := {}           # Host: Name -> Ende der Kurier-Pause
var gerufen := {}          # Host: Helfer-Name -> {peer, t}


func _jetzt() -> float:
	return Time.get_ticks_msec() / 1000.0


# ================================================================ Auf und zu

func umschalten() -> void:
	if main.overlay_kind == "holztafel":
		main.open_overlay("")
		return
	if main.local_player == null or heim_t > 0.0 or (main.funktionen and main.funktionen.fotos.oben) or (main.schmiede2 and main.schmiede2.aktiv()):
		return
	if not main.cfg.tafel_auf:
		main._set_cfg("tafel_auf", true)
	var z: Array = main.interact.ziel
	main.open_overlay("holztafel")
	if z.size() == 3 and z[0] == "hwt" and z[1] == "heben" and int(z[2]) < main.prog.get("hw", []).size():
		wer = str(main.prog.hw[int(z[2])].n)  # du schaust einen Helfer an: gleich seine Befehle
		gehe("helfer")
		return
	gehe("")


func gehe(s: String) -> void:
	seite = s
	if s != "helfer":
		wer = ""
	match s:
		"karte":
			main.open_overlay("weltkarte")
			return
		"aufgaben":
			main.inv_tab = 2
			main.open_overlay("inventar")
			return
		"", "kurier":
			req_kurier_stand.rpc_id(1)
		"lernen":
			_lehrer_rufen()
	if wurzel == null:
		_bauen()
	fuellen()


func _zeigen(an: bool) -> void:
	offen = an
	halten.rpc(an)
	if an:
		if wurzel == null:
			_bauen()
			fuellen()
		wurzel.visible = true
		auf = 0.0
		wurzel.move_to_front()
		main.play_sfx("klack", null, -8.0, 0.8)
		if not Input.get_connected_joypads().is_empty():
			var kn := flaeche.find_children("*", "Button", true, false)
			if not kn.is_empty():
				(kn[0] as Button).grab_focus()
	else:
		if lehrer_t >= 0.0:  # zugeklappt, bevor der Lehrer da war
			lehrer_t = -1.0
			_lehrer_weg()
		main.play_sfx("klack", null, -12.0, 0.6)


## Hinter dem Ladebild (netze.laden): das erste Aufklappen hielt sonst das Bild an
func vorab() -> void:
	if wurzel == null and main.local_player:
		_bauen()
		fuellen()


func _bauen() -> void:
	wurzel = Control.new()
	wurzel.name = "Holztafel"
	wurzel.size = GR
	wurzel.visible = false
	schrift = main.guistil._scharf(main.font_med)
	schrift_fett = main.guistil._scharf(main.font_bold)
	var th: Theme = main.guistil.stil_theme().duplicate()
	th.default_font = schrift
	for typ in main.guistil.KNOPF_ARTEN:
		th.set_font("font", typ, schrift_fett)
	wurzel.theme = th
	main.ui_root.add_child(wurzel)
	bild = TextureRect.new()
	bild.size = GR
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wurzel.add_child(bild)
	flaeche = Control.new()
	flaeche.position = FLAECHE.position
	flaeche.size = FLAECHE.size
	wurzel.add_child(flaeche)
	var heim := Button.new()  # die Baumscheibe im Modell ist der Knopf
	heim.position = KNOPF.position
	heim.size = KNOPF.size
	heim.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		heim.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	heim.pressed.connect(func():
		main.play_sfx("klack", null, -8.0, 1.0)
		if seite == "":
			main.open_overlay("")
		else:
			gehe(""))
	wurzel.add_child(heim)
	heim_knopf = heim
	if not headless:
		_modell()


## Brett und Hand in einer eigenen kleinen Welt (nur gemalt, wenn sich die Größe ändert)
func _modell() -> void:
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	for t in ["Tafel", "Hand"]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, t)
		vp.add_child(mi)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = GR.y / PX
	cam.position = Vector3(0, 0, -10)
	cam.rotation.y = PI
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.86, 0.95)
	env.ambient_light_energy = 0.55
	cam.environment = env
	vp.add_child(cam)
	var sonne := DirectionalLight3D.new()  # von links oben, warm
	sonne.light_color = Color(1.0, 0.95, 0.86)
	sonne.light_energy = 0.95
	sonne.shadow_enabled = true
	vp.add_child(sonne)
	sonne.look_at_from_position(Vector3(5, 7, -9), Vector3.ZERO)
	bild.texture = vp.get_texture()


func _process(delta: float) -> void:
	_affen_tick(delta)
	_heim_tick(delta)
	if lehrer_t >= 0.0 and offen:
		lehrer_t -= delta
		if lehrer_t < 0.0:
			_lernen_auf()
	if lehrer_da and main.overlay_kind != "upgbaum":
		_lehrer_weg()
	var an: bool = main.overlay_kind == "holztafel" and main.local_player != null
	if an != offen:
		_zeigen(an)
	if wurzel == null or not wurzel.visible:
		return
	auf = move_toward(auf, 1.0 if offen else 0.0, delta * (4.0 if offen else 6.0))
	if auf <= 0.0 or (not offen and main.overlay_kind != ""):
		wurzel.visible = false
		return
	_lage()
	acc -= delta
	if offen and acc <= 0.0:
		acc = 0.5
		if _signatur() != sig and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			fuellen()


## Rechts im Bild, wächst mit der Einstellung "Größe: Fenster", ragt nie über den Rand
func groesse() -> float:
	var u: Vector2 = main.ui_root.size
	return minf(minf(u.y * (1.0 if main.mobile else 0.92) * main.menu_s(), u.y - 12.0) / GR.y, u.x * 0.46 / GR.x)


## Handy: die Tafel ist verkleinert, also muss ein Knopf in ihren eigenen Maßen größer sein, damit er am Bild fingergroß ist
func _finger(mass: float) -> float:
	return mass / groesse()


func _lage() -> void:
	var s := groesse()
	var u: Vector2 = main.ui_root.size
	var k := 1.0 - pow(1.0 - auf, 3.0)  # schwingt von unten herein
	if main.mobile and not is_equal_approx(wurzel.scale.y, s):
		acc = 0.0  # andere Bildgröße: Knöpfe gleich neu messen
	wurzel.scale = Vector2.ONE * s
	wurzel.position = Vector2(u.x - GR.x * s - minf(24.0, u.x * 0.01), (u.y - GR.y * s) * 0.5 + (1.0 - k) * u.y * 0.95)
	wurzel.rotation = (1.0 - k) * 0.22
	if main.mobile:  # die Baumscheibe ist kleiner als ein Finger, ihr Knopf nicht
		heim_knopf.size = Vector2.ONE * _finger(main.FINGER_ENG)
		heim_knopf.position = Vector2(KNOPF.get_center().x - heim_knopf.size.x * 0.5, GR.y - 20.0 - heim_knopf.size.y)
	var fein: float = ceilf(s * main.get_window().content_scale_factor * 2.0) * 0.5
	if fein != schrift_fein:
		schrift_fein = fein
		for f in [schrift, schrift_fett]:
			main.ZEICHEN.scharf(f, fein)
	if vp:
		var px := Vector2i((GR * s * main.get_window().content_scale_factor).ceil()).clamp(Vector2i(64, 64), Vector2i(2400, 3180))
		if vp.size != px:
			vp.size = px
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# ================================================================ Inhalt

func _signatur() -> String:
	var s := seite + wer + str(blatt) + ("%.2f" % groesse() if main.mobile else "")
	match seite:
		"":
			s += str(main.raten.moeglich()) + "p%d" % main.pstat_free(main._my_id()) + main._clock() + main.fmt(main.money) + _pause_text(kurier_bis) + _pause_text(heim_bis) + "l%d" % main.meld.ungelesen()
		"lesen":
			s += str(main.meld.liste.map(func(e): return e.key + e.uhr))
		"besser":
			s += main.fmt(main.money) + str(main.raten.liste.slice(0, BESSER_ZEILEN).map(func(e): return [e.id, e.fehlt]))
		"helfer":
			for i in main.prog.get("hw", []).size():
				var h: Dictionary = main.prog.hw[i]
				s += "%s%d%s%d" % [h.n, main.hw_lvl(h), _tut_gerade(i), int(float(h.get("mood", 100.0)) / 10.0)]
			s += str(_wald_hier()) + str(main.hmarkt.traeger) + main.funktionen.team.helfer.signatur()
		"preise":
			s += str(main.market) + str(main.kurs.tages_zone()) + main.fmt(main.money)
		"kurier":
			s += str(kurier_da) + _pause_text(kurier_bis) + str(main.carry.get(main._my_id(), 0))
		"heim":
			s += _pause_text(heim_bis) + _heim_grund()
		"fotos":
			s += str(main.funktionen.fotos.bilder.size()) + str(main.funktionen.fotos.album().size())
	return s


func fuellen() -> void:
	if flaeche == null:
		return
	var stelle := rolle.scroll_vertical if is_instance_valid(rolle) and rolle.name == _rollname() else 0
	rolle = null
	for c in flaeche.get_children():
		flaeche.remove_child(c)
		c.queue_free()
	sig = _signatur()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.position = Vector2(14, 12)
	v.size = FLAECHE.size - Vector2(28, 24)
	flaeche.add_child(v)
	if seite == "":
		_start(v)
	else:
		_seite(v, stelle)
	main.guistil.lesbar(wurzel, main.guistil.LOOKS.LOOKS[0].brett)
	if main.mobile:  # main._fingergross kommt erst nach dem Aufbau
		for k in flaeche.find_children("*", "BaseButton", true, false):
			k.set_meta("finger", _finger(main.FINGER if rolle and rolle.is_ancestor_of(k) else main.FINGER_ENG))


func _rollname() -> String:
	return ("Rolle_%s_%s" % [seite, wer]).validate_node_name()


## Handy: große Knöpfe brauchen mehr Platz, darum rollt der Inhalt. Beim Auffrischen bleibt er an seiner Stelle
func _rollen(p: Node, stelle: int) -> Node:
	rolle = ScrollContainer.new()
	rolle.name = _rollname()
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(rolle)
	if stelle > 0:
		var r := rolle
		r.get_v_scroll_bar().changed.connect(func(): r.scroll_vertical = stelle)
	return rolle


func _seite(v: VBoxContainer, stelle: int) -> void:
	_kopf(v)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card"))
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(p)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 10)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(_rollen(p, stelle) if main.mobile or seite == "lesen" else p).add_child(b)
	match seite:
		"fotos":
			_fotos(b)
		"lesen":
			_lesen(b)
		"besser":
			_besser(b)
		"helfer":
			_helfer(b)
		"preise":
			_preise(b)
		"kurier":
			_kurier(b)
		"lernen":
			_gross_bild(b, "ht_lehrer", 260)
			_text(b, "Der Affenlehrer kommt ...", 34, INK, true)
			_text(b, "Bei ihm lernst du überall. Nur Axt und Rucksack verbesserst du im Camp.", 24)
		"heim":
			_heim(b)


func _text(parent: Node, s: String, gr: int, col := INK, fett := false, mitte := true) -> Label:
	if main.mobile and gr < 30:  # Update 195: am Handy war die kleine Schrift nur gut einen Millimeter hoch. Die Seiten rollen, Platz ist da
		gr = 27 if gr < 24 else 30
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 60
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", gr)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if fett:
		l.add_theme_font_override("font", schrift_fett)
	if mitte:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = s
	parent.add_child(l)
	return l


func _bild(parent: Node, icon: String, gr: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = main.icon_tex(icon)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(gr, gr)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


func _gross_bild(parent: Node, icon: String, gr: float) -> void:
	_bild(parent, icon, gr).size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _knopf(parent: Node, text: String, an: bool, cb: Callable, haupt := false) -> Button:
	var b: Button = main._btn(parent, text, an, cb)
	b.add_theme_font_size_override("font_size", 32 if haupt else 25)
	b.custom_minimum_size = Vector2(0, 86 if haupt else 66)
	b.theme_type_variation = "LosKnopf" if haupt else ""
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return b


# ---------------------------------------------------------------- Startseite

func _start(v: VBoxContainer) -> void:
	var k := _schild(v, 0)
	k.custom_minimum_size.y = 36
	_text(k, main._clock(), 28, INK, true, false)
	var geld := HBoxContainer.new()
	geld.add_theme_constant_override("separation", 8)
	k.add_child(geld)
	var m := _bild(geld, "", 34)
	m.texture = main.guistil.MUENZE
	m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var gl := _text(geld, main.fmt(main.money), 28, INK, true, false)
	gl.autowrap_mode = TextServer.AUTOWRAP_OFF
	var geht: int = main.raten.moeglich()
	var frei: int = main.pstat_free(main._my_id())  # Update 196
	var oben: Node = v
	if main.mobile:  # alle nebeneinander: mit Knöpfen in Fingergröße passt sonst die letzte Reihe nicht auf die Tafel
		oben = HBoxContainer.new()
		oben.add_theme_constant_override("separation", 12)
		v.add_child(oben)
	_knopf(oben, ("Verbessern: %d Sachen gehen jetzt!" % geht) if geht > 1 else ("Verbessern: 1 Sache geht jetzt!" if geht == 1 else "Was kann ich verbessern?"), true, gehe.bind("besser"), geht > 0)
	if frei > 0:
		_knopf(oben, "Werte: %d Punkte frei" % frei if frei > 1 else "Werte: 1 Punkt frei", true, func():
			main.inv_tab = 1
			main.open_overlay("inventar"))
	var neu: int = main.meld.ungelesen()
	_knopf(oben, "Nachlesen: %d neu" % neu if neu > 0 else "Nachlesen", true, gehe.bind("lesen"))
	if oben != v:
		for b: Button in oben.get_children():
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.add_theme_font_size_override("font_size", 25)
			b.custom_minimum_size.x = 100
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(g)
	for a in APPS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(275, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		main.guistil.anmalen(b, Color.from_hsv(a[3].h, minf(a[3].s * 1.8, 0.75), 0.48))  # dieselbe Farbe, nur dunkel gebeizt
		var i := _bild(b, a[2], 0)
		i.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		i.offset_top = 8
		i.offset_bottom = -50
		var warte := _pause_text(kurier_bis if a[0] == "kurier" else (heim_bis if a[0] == "heim" else 0.0))
		if warte != "":
			i.modulate = Color(1, 1, 1, 0.45)
		var l := _text(b, a[1], 30, INK, true)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_top = -52
		l.offset_bottom = -12
		if warte != "":
			var w := _text(b, warte, 40, ROT, true)
			w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			w.offset_bottom = -44
			w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.pressed.connect(func():
			main.play_sfx("pop", null, -8.0, 1.2)
			gehe(a[0]))
		g.add_child(b)


## Dunkles Schild hinter der Kopfzeile: auf den Brettern wäre die Schrift schwer zu lesen
func _schild(v: Node, rand: int) -> HBoxContainer:
	var p := PanelContainer.new()
	var sb: StyleBox = main.guistil.kachel_sb("card").duplicate()
	for s in [SIDE_TOP, SIDE_BOTTOM]:
		sb.set_content_margin(s, 5 + rand)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(p)
	var h := HBoxContainer.new()
	p.add_child(h)
	return h


func _kopf(v: VBoxContainer) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.custom_minimum_size.y = 62
	v.add_child(h)
	var b := Button.new()
	b.custom_minimum_size = Vector2(92, 62)
	b.tooltip_text = "Zurück"
	main.guistil.anmalen(b, Color(0.98, 0.76, 0.3))
	b.draw.connect(func():
		var c := b.size * 0.5 - Vector2(0, 3)
		b.draw_line(c + Vector2(-20, 0), c + Vector2(24, 0), DUNKEL, 9.0)
		b.draw_colored_polygon(PackedVector2Array([c + Vector2(-32, 0), c + Vector2(-8, -20), c + Vector2(-8, 20)]), DUNKEL))
	b.pressed.connect(func():
		main.play_sfx("pop", null, -8.0, 0.9)
		if wer != "":
			wer = ""
			fuellen()
		else:
			gehe(""))
	h.add_child(b)
	var name := wer
	if name == "":
		for a in APPS:
			if a[0] == seite:
				name = a[1]
		if seite == "besser":
			name = "Verbessern"
		if seite == "lesen":
			name = "Nachlesen"
	_text(_schild(h, 0), name, 36, INK, true)


# ---------------------------------------------------------------- Verbessern (raten.gd rechnet)

const BESSER_ZEILEN := 7

## Update 224: was zuletzt auf dem Bildschirm stand (meldungen.gd merkt es sich). Der helle Punkt: das hast du noch nicht gelesen
func _lesen(b: VBoxContainer) -> void:
	if main.meld.liste.is_empty():
		_text(b, "Hier steht später alles, was dir jemand gesagt hat.", 24)
	for e in main.meld.liste:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		b.add_child(h)
		_bild(h, main.meld.BILDER[e.art], 46).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 0)
		h.add_child(v)
		var kopf := str(e.uhr) + (" · " + str(e.titel) if e.titel != "" else "")
		for z in [[kopf + ("  ● " + tr("neu") if e.neu else ""), 20, GRUEN if e.neu else Color(INK, 0.75)], [e.text, 24, INK]]:
			if z[0] != "":
				var l := _text(v, z[0], z[1], z[2], e.neu and z[1] == 20, false)
				l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for e in main.meld.liste:  # einmal gesehen ist gelesen
		e.neu = false


func _besser(b: VBoxContainer) -> void:
	if main.raten.liste.is_empty():
		_text(b, "Alles gekauft! In der nächsten Zone geht es weiter.", 30, INK, true)
		return
	_text(b, "Goldene gehen jetzt:" if main.mobile else "Drück auf etwas, dann zeigen dir Pfeile den Weg. Goldene kannst du jetzt bezahlen:", 24)
	var cm: Node = main.funktionen.campmitte
	for e in main.raten.liste.slice(0, BESSER_ZEILEN):
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card_max" if e.geht else "card"))
		b.add_child(p)
		var laeuft: bool = cm.wunsch.get("id", "") == e.id
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_constant_override("separation", 12)
		p.add_child(h)
		var i := _bild(h, e.icon, 46)
		i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		_text(v, e.name, 25, INK, true, false)
		_text(v, "Pfeile sind an. Noch mal drücken: aus" if laeuft else main.raten.holz_satz(e) if e.fehlt > 0 else "%s · %s" % [tr(e.text), tr(e.ort)], 19, INK, false, false)
		var g := _text(h, main.fmt(e.preis), 27, GRUEN if e.geht else INK, true, false)
		g.autowrap_mode = TextServer.AUTOWRAP_OFF
		g.size_flags_horizontal = Control.SIZE_SHRINK_END
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_weg_knopf(p, e)
	var mehr: int = main.raten.liste.size() - BESSER_ZEILEN
	if mehr > 0:
		_text(b, "und %d weitere" % mehr if mehr > 1 else "und eine weitere", 24)
	if main.mobile:  # die Liste zuerst, der Satz dazu danach
		_text(b, "Drück auf etwas, dann zeigen dir Pfeile den Weg.", 24)


## Update 176: die ganze Zeile ist ein Knopf und führt hin
func _weg_knopf(p: PanelContainer, e: Dictionary) -> void:
	var k := Button.new()
	for s in ["normal", "disabled"]:
		k.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for s in ["hover", "pressed", "hover_pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.0 if s == "focus" else 0.1)
		sb.border_color = Color(1.0, 0.8, 0.35)
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(10)
		sb.set_expand_margin_all(6)
		k.add_theme_stylebox_override(s, sb)
	k.pressed.connect(func():
		main.play_sfx("pop", null, -8.0, 1.1)
		main.open_overlay("")
		main.funktionen.campmitte.fuehren(e))
	k.add_to_group("weg_knopf")  # für die Kontrollbilder
	p.add_child(k)


# ---------------------------------------------------------------- Fotos

func _fotos(b: VBoxContainer) -> void:
	var fo: Node = main.funktionen.fotos
	_knopf(b, "Foto machen", true, func():
		main.open_overlay("")
		fo.taste(), true)
	var al: Array = fo.album()
	if al.is_empty():
		_gross_bild(b, "ht_foto", 220)
		_text(b, "Noch kein Foto. Mach dein erstes!", 26)
		return
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(g)
	for i in mini(6, al.size()):
		var e: Dictionary = al[al.size() - 1 - i]
		var id := int(e.id)
		var p := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 0.98)
		sb.border_color = Color(0.45, 0.32, 0.2)
		sb.set_border_width_all(2)
		sb.set_content_margin_all(7)
		p.add_theme_stylebox_override("panel", sb)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(p)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		p.add_child(v)
		var t := _bild(v, "", 0)
		t.custom_minimum_size = Vector2(235, 132)
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if fo.bilder.has(id):
			t.texture = fo.bilder[id]
		elif not fo.angefragt.has(id):
			fo.angefragt[id] = true
			fo.req_bild.rpc_id(1, id)
		_text(v, str(fo.MOTIV_NAME.get(str(e.motiv), "Foto")), 20, INK, true)
	_knopf(b, "Album öffnen", true, func():
		main.open_overlay("")
		fo.album_oeffnen())


# ---------------------------------------------------------------- Helfer

## Was der Helfer gerade macht (die Arbeit steht in prog, der Zustand kommt mit sync_workers)
func _tut_gerade(i: int) -> String:
	var h: Dictionary = main.prog.hw[i]
	if main.hmarkt.traeger.has(i):
		return "Sitzt auf einer Schulter"
	if i < main.worker_vis.size() and int(main.worker_vis[i].state) == 4 and main.hw_job(h) not in ["pause", ""]:
		return "Schläft am Feuer" if main.helfer_nacht() else "Ruht sich am Feuer aus"
	if i < main.worker_vis.size() and int(main.worker_vis[i].state) == 6:
		return "Sammelt dein Holz ein"
	return main.hw_job_text(h)


func _wald_hier() -> bool:
	return main.local_player != null and main.hmarkt.absetz_art(main.local_player.global_position, -1)[0] == "wald"


func _laune(parent: Node, h: Dictionary) -> void:
	var m := float(h.get("mood", 100.0))
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 14)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		c.draw_rect(Rect2(0, 0, c.size.x, 14), DUNKEL)
		c.draw_rect(Rect2(2, 2, (c.size.x - 4) * clampf(m / 100.0, 0.04, 1.0), 10), Color(0.4, 0.75, 0.25) if m >= 40.0 else (Color(0.98, 0.72, 0.2) if m >= 15.0 else Color(0.88, 0.3, 0.18))))
	parent.add_child(c)


func _helfer(b: VBoxContainer) -> void:
	var hw: Array = main.prog.get("hw", [])
	if wer != "":
		for i in hw.size():
			if str(hw[i].n) == wer:
				_befehle(b, i)
				return
		wer = ""
	if hw.is_empty():
		_gross_bild(b, "helfer0", 240)
		_text(b, "Du hast noch keine Helfer.", 32, INK, true)
		_text(b, "An der Bank am Lagerfeuer warten Bewerber. Drück dort [E].", 25)
		return
	var zahl: Node = main.funktionen.team.helfer.tafel_rufe(b)  # Update 161: Komm mit, Warte, Geh heim und wie viele
	for i in hw.size():
		var h: Dictionary = hw[i]
		var k := Button.new()
		k.custom_minimum_size = Vector2(0, 104 if hw.size() < 6 else 78)
		main.guistil.anmalen(k, Color(0.42, 0.26, 0.14))
		b.add_child(k)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.add_child(r)
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.offset_left = 12
		r.offset_right = -16
		r.offset_top = 5
		r.offset_bottom = -11
		_bild(r, "helfer%d" % clampi(int(h.get("k", 0)), 0, 7), 84)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(v)
		var z := HBoxContainer.new()
		v.add_child(z)
		_text(z, str(h.n), 27, INK, true, false)
		var lv := _text(z, "Level %d" % main.hw_lvl(h), 21, INK, true, false)
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var t := _text(v, _tut_gerade(i), 21, INK, false, false)
		t.autowrap_mode = TextServer.AUTOWRAP_OFF  # mit Umbruch wäre die Zeile 0 hoch
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_laune(v, h)
		k.pressed.connect(func():
			main.play_sfx("pop", null, -8.0, 1.2)
			wer = str(h.n)
			fuellen())
	if main.mobile:  # zuerst die Helfer, sonst sieht man nur zwei
		b.move_child(zahl, -1)
	_text(b, "Antippen und Befehl geben.  Crew: %d von %d" % [hw.size(), main.hmarkt.plaetze()], 22)


func _befehle(b: VBoxContainer, i: int) -> void:
	var h: Dictionary = main.prog.hw[i]
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 14)
	b.add_child(r)
	_bild(r, "helfer%d" % clampi(int(h.get("k", 0)), 0, 7), 120)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(v)
	_text(v, _tut_gerade(i), 24, INK, true, false)
	_text(v, "Level %d, %s" % [main.hw_lvl(h), main._hw_mood_word(float(h.get("mood", 100.0)))], 23, INK, false, false)
	_laune(v, h)
	var geht: bool = not h.has("exp") and not main.hmarkt.traeger.has(i)
	if not geht:
		_text(b, "Er hört dich gerade nicht.", 25, ROT, true)
		return
	var befehl := func(was: String) -> Callable:
		return func(): req_befehl.rpc_id(1, i, str(h.n), was)
	var z := HBoxContainer.new()
	z.add_theme_constant_override("separation", 10)
	b.add_child(z)
	_knopf(z, "Komm her!", true, befehl.call("ruf"), true)
	_knopf(z, "Ans Feuer", true, befehl.call("pause"), true)
	main.funktionen.team.helfer.tafel_wunsch(b, i)  # Update 161
	_text(b, "Arbeit geben:", 26, INK, true, false)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	b.add_child(g)
	var job: String = main.hw_job(h)
	for a in ["traeger", "saeger", "pflanzer", "koehler", "spaeher", "fahrer"]:
		var frei: bool = main.sitze.ort(a) != null and main.sitze.frei(a, i)
		var kn := _knopf(g, main.berufe.name_von(a), frei and job != a, befehl.call(a))
		if job == a:
			kn.text = "✓ " + main.berufe.name_von(a)
		elif not frei:
			kn.text = "%s: voll" % main.berufe.name_von(a)
	_knopf(g, "Hier Bäume fällen", _wald_hier(), befehl.call("faeller"))
	if not _wald_hier():
		_text(b, "Bäume fällen: geh erst in den Wald.", 21)


# ---------------------------------------------------------------- Preise

## Die beste Sorte: wo der Preis heute am weitesten über normal liegt
func beste() -> int:
	var best := 1
	for z in range(1, main.unlocked_zone + 1):
		if main.market_f(z) > main.market_f(best) + 0.0001:
			best = z
	return best


func _preise(b: VBoxContainer) -> void:
	var top := beste()
	var zs := [top]
	for z in range(main.unlocked_zone, 0, -1):
		if z != top:
			zs.append(z)
	var seiten := 1 if main.mobile else ceili(zs.size() / float(PREISE_SEITE))  # am Handy rollt die Liste
	blatt = clampi(blatt, 0, seiten - 1)
	_text(b, "So viel gibt es für einen Stamm:", 24)
	for z in (zs if seiten == 1 else zs.slice(blatt * PREISE_SEITE, (blatt + 1) * PREISE_SEITE)):
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card_max" if z == top else "card"))
		b.add_child(p)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		p.add_child(h)
		var c := Control.new()  # Stamm-Scheibe in der Farbe der Sorte
		c.custom_minimum_size = Vector2(44, 44)
		var rinde: Color = main.ZONES[z].bark
		c.draw.connect(func():
			c.draw_circle(Vector2(22, 22), 21, DUNKEL)
			c.draw_circle(Vector2(22, 22), 18, rinde)
			c.draw_circle(Vector2(22, 22), 13, Color(0.95, 0.82, 0.58))
			c.draw_arc(Vector2(22, 22), 7, 0, TAU, 16, Color(0.62, 0.42, 0.22), 2.0))
		h.add_child(c)
		var n := _text(h, str(main.ZONES[z].wood) + ("  ·  heute stark!" if z == top else ""), 25, INK, true, false)
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pr := roundi((main.market_f(z) - 1.0) * 100.0)
		if pr != 0:
			var d := _text(h, "%+d %%" % pr, 22, GRUEN if pr > 0 else ROT, true, false)
			d.autowrap_mode = TextServer.AUTOWRAP_OFF
			d.size_flags_horizontal = Control.SIZE_SHRINK_END
		var g := _text(h, main.fmt(main.kurs.preis(z)), 28, INK, true, false)
		g.autowrap_mode = TextServer.AUTOWRAP_OFF
		g.size_flags_horizontal = Control.SIZE_SHRINK_END
	if seiten > 1:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		r.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		b.add_child(r)
		for d in [["Vorherige", -1], ["Weitere", 1]]:
			_knopf(r, d[0], blatt + d[1] >= 0 and blatt + d[1] < seiten, func():
				blatt += d[1]
				fuellen())


# ================================================================ Kurier

func _pause_text(bis: float) -> String:
	var r := ceili(bis - _jetzt())
	return "" if r <= 0 else "%d:%02d" % [r / 60, r % 60]


func _kurier(b: VBoxContainer) -> void:
	var n := int(main.carry.get(main._my_id(), 0))
	var warte := _pause_text(kurier_bis)
	_gross_bild(b, "ht_kurier", 210)
	_text(b, "Dein Rucksack ist leer." if n == 0 else ("Du trägst %d Stämme." % n if n > 1 else "Du trägst 1 Stamm."), 30, INK, true)
	if n > 0 and int(kurier_da.get("n", -1)) != n:
		req_kurier_stand.rpc_id(1)
	if n > 0 and not kurier_da.is_empty():
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		b.add_child(r)
		for x in [["Der Affe zahlt", kurier_da.geld, "card"], ["Selbst hinlaufen", kurier_da.hof, "card_max"]]:
			var p := PanelContainer.new()
			p.add_theme_stylebox_override("panel", main.guistil.kachel_sb(x[2]))
			p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(p)
			var v := VBoxContainer.new()
			p.add_child(v)
			_text(v, x[0], 22)
			_text(v, main.fmt(float(x[1])), 38, INK, true)
	_knopf(b, "Affe rufen" if warte == "" else "Pause: %s" % warte, n > 0 and warte == "", func():
		req_kurier.rpc_id(1, _start_ort())
		main.open_overlay(""), true)
	_text(b, "Der Affe holt dein Holz ab und verkauft es. Er behält ein Drittel. Danach macht er 5 Minuten Pause.", 23)


## Host: was das Holz im Rucksack gerade wert ist, wenn man selbst zum Holzhof läuft
func _wert(s: int) -> float:
	var raw := 0.0
	for l in main.carry_list.get(s, []):
		raw += float(l[1]) * main.market_f(int(l[0]))
	return raw * main.sell_mult(s)


@rpc("any_peer", "call_local", "reliable")
func req_kurier_stand() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var w := _wert(s)
	kurier_stand.rpc_id(s, main.carry_list.get(s, []).size(), w, w * KURIER_ANTEIL, maxf(0.0, float(pausen.get(main._pname(s), 0.0)) - _jetzt()))


@rpc("authority", "call_local", "reliable")
func kurier_stand(n: int, hof: float, geld: float, rest: float) -> void:
	kurier_da = {"n": n, "hof": hof, "geld": geld}
	kurier_bis = _jetzt() + rest


@rpc("any_peer", "call_local", "reliable")
func req_kurier(start: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	var name: String = main._pname(s)
	if p == null or main.carry_list.get(s, []).is_empty() or float(pausen.get(name, 0.0)) > _jetzt():
		return
	pausen[name] = _jetzt() + KURIER_PAUSE
	kurier_stand.rpc_id(s, 0, 0.0, 0.0, KURIER_PAUSE)
	affe_kommt.rpc(s, "kurier", _start_pruefen(p, start))
	get_tree().create_timer(LAUF + 0.4).timeout.connect(_kurier_nimmt.bind(s, name))


## Host: der Affe ist da, nimmt das Holz und zahlt. Erst hier wird verkauft, was wirklich im Rucksack ist.
func _kurier_nimmt(s: int, name: String) -> void:
	var n: int = main.carry_list.get(s, []).size()
	if main._player(s) == null or n == 0:  # Holz inzwischen weg: kein Verkauf, keine Pause
		pausen.erase(name)
		affe_geht.rpc(s, "kurier", false)
		if main._player(s):
			kurier_stand.rpc_id(s, 0, 0.0, 0.0, 0.0)
			main._tell(s, "Der Affenkurier hat kein Holz gefunden.")
		return
	main.verkauf_buchen(s, _wert(s) * KURIER_ANTEIL, "%s: Der Affenkurier hat %d Holz geholt: +%s Geld")
	affe_geht.rpc(s, "kurier", true)


# ================================================================ Lehrer und Fähigkeiten

func _lehrer_rufen() -> void:
	lehrer_t = LAUF + 0.3
	req_lehrer.rpc_id(1, true, _start_ort())


func _lehrer_weg() -> void:
	lehrer_da = false
	main.upgf.unterwegs = false
	req_lehrer.rpc_id(1, false, Vector3.ZERO)


## Er steht da: das Upgrade-Fenster klappt neben ihm auf (ohne Axt und Rucksack)
func _lernen_auf() -> void:
	lehrer_t = -1.0
	lehrer_da = true
	main.upgf.unterwegs = true
	if main.upgf.tab == 0:  # Werkzeug gibt es nur im Camp
		main.upgf.tab = 1
	main.open_overlay("upgbaum")


@rpc("any_peer", "call_local", "reliable")
func req_lehrer(an: bool, start: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	if p == null:
		return
	if an:
		affe_kommt.rpc(s, "lehrer", _start_pruefen(p, start))
	else:
		affe_geht.rpc(s, "lehrer", false)


# ================================================================ Die zwei Affen (alle)

## Von wo der Affe kommt: schräg vor mir, damit man ihn sieht, in die freieste Richtung
func _start_ort() -> Vector3:
	var lp = main.local_player
	var o: Vector3 = lp.global_position
	var best := o
	var weit := 0.0
	for w in [0.45, 0.8, 0.15, -0.3, 1.3, -0.8, 2.2, -2.2]:
		var ri := Vector3(-sin(lp.yaw + w), 0, -cos(lp.yaw + w))
		var q := PhysicsRayQueryParameters3D.create(o + Vector3(0, 0.9, 0), o + Vector3(0, 0.9, 0) + ri * 13.0, 1)
		q.exclude = [lp.get_rid()]
		var t: Dictionary = lp.get_world_3d().direct_space_state.intersect_ray(q)
		var d: float = 13.0 if t.is_empty() else o.distance_to(t.position) - 1.4
		if d > weit + 0.5:
			weit = d
			best = o + ri * d
		if d >= 12.0:
			break
	return best


func _start_pruefen(p: Node3D, start: Vector3) -> Vector3:
	return start if start.is_finite() and start.distance_to(p.global_position) < 16.0 else p.global_position + Vector3(8, 0, 0)


func _affe(peer: int, art: String) -> Dictionary:
	for a in affen:
		if a.peer == peer and a.art == art and not a.geht:
			return a
	return {}


@rpc("authority", "call_local", "reliable")
func affe_kommt(peer: int, art: String, start: Vector3) -> void:
	if headless or not _affe(peer, art).is_empty():
		return
	var f: Dictionary = Figuren.bauen(main, main, "affe")
	(f.n as Node3D).global_position = start
	var holz: MeshInstance3D = null
	if art == "kurier":
		_teil(f.kopf, "KurierHut")
		_teil(f.k, "KurierTrage")
		holz = _teil(f.k, "KurierHolz")
		holz.visible = false
	else:
		_teil(f.kopf, "LehrerHut")
		Figuren.in_hand(f, "arm_r", _teil(f.k, "Zeigestock", false), Vector3(0.04, 0, 0), Vector3(-1.9, 0, 0))
	affen.append({"f": f, "art": art, "peer": peer, "start": start, "t": 0.0, "geht": false, "holz": holz})
	main.play_sfx("kicher", start + Vector3(0, 1, 0), -4.0, 1.15 if art == "kurier" else 0.85)


func _teil(parent: Node3D, name: String, dran := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, name)
	if dran:
		parent.add_child(mi)
	return mi


@rpc("authority", "call_local", "reliable")
func affe_geht(peer: int, art: String, voll: bool) -> void:
	var a := _affe(peer, art)
	if a.is_empty():
		return
	a.geht = true
	a.t = 0.0
	a.von = (a.f.n as Node3D).global_position
	if voll:
		a.holz.visible = true
		main.play_sfx("coin", a.von + Vector3(0, 1, 0), -2.0, 1.1)
		main.chips(a.von + Vector3(0, 1.2, 0), Color(1.0, 0.8, 0.25), 14)


func _affen_tick(delta: float) -> void:
	for i in range(affen.size() - 1, -1, -1):
		var a: Dictionary = affen[i]
		var n: Node3D = a.f.n
		var p: Node3D = main._player(a.peer)
		a.t += delta
		if p == null or (a.geht and a.t > LAUF):
			n.queue_free()
			affen.remove_at(i)
			continue
		var weg: Vector3 = a.start - p.global_position
		weg.y = 0.0
		var stand: Vector3 = p.global_position + weg.normalized() * 1.6 + Vector3.UP.cross(weg.normalized()) * 1.1  # links daneben: hinter der Figur sähe man ihn nicht
		var k: float = clampf(a.t / LAUF, 0.0, 1.0)
		var blick := p.global_position - n.global_position
		var rennt := k < 1.0
		if a.geht:
			n.global_position = (a.von as Vector3).lerp(a.start, k * k)
			blick = a.start - a.von
			n.scale = Vector3.ONE * clampf((1.0 - k) * 6.0, 0.01, 1.0)  # am Ende flitzt er weg
		else:
			n.global_position = (a.start as Vector3).lerp(stand, 1.0 - (1.0 - k) * (1.0 - k))
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-blick.x, -blick.z), minf(1.0, delta * 12.0))
		var s: float = sin(a.t * 15.0)
		var f: Dictionary = a.f
		f.k.position.y = absf(s) * 0.16 if rennt else absf(sin(a.t * 2.5)) * 0.03
		f.k.rotation.x = -0.22 if rennt else 0.0
		f.k.get_child(1).rotation.x = s * 0.9 if rennt else 0.0
		f.k.get_child(2).rotation.x = -s * 0.9 if rennt else 0.0
		f.arm_l.rotation.x = -s if rennt else 0.0
		if rennt:
			f.arm_r.rotation.x = s
		elif a.art == "lehrer":  # erklärt mit dem Zeigestock
			f.arm_r.rotation.x = 1.5 + sin(a.t * 3.0) * 0.25
		else:  # streckt die Hände nach dem Holz
			f.arm_l.rotation.x = 1.6
			f.arm_r.rotation.x = 1.6
		f.kopf.rotation.z = 0.0 if rennt else sin(a.t * 1.7) * 0.1


## Wo der Lehrer steht (upgfenster.gd hängt das Fenster an ihn)
func lehrer_pos() -> Vector3:
	var a := _affe(main._my_id(), "lehrer")
	return (a.f.n as Node3D).global_position + Vector3(0, 1.3, 0) if not a.is_empty() else Vector3.INF


# ================================================================ Heimweg

## Warum es gerade nicht geht ("" = geht)
func _heim_grund() -> String:
	var lp = main.local_player
	if lp == null:
		return ""
	if lp.riding or lp.gliding or lp.ride_t >= 0.0 or (main.laster and main.laster.platz_von(lp.peer_id) >= 0) or (main.draussen and main.draussen.bahn.platz_von(lp.peer_id) >= 0):
		return "Steig erst ab."
	match main.haende._trage_zustand():
		"riese":
			return "Leg erst den Riesenstamm ab."
		"karre":
			return "Stell erst die Karre ab."
	return ""


func _heim(b: VBoxContainer) -> void:
	var warte := _pause_text(heim_bis)
	var grund := _heim_grund()
	_gross_bild(b, "ht_heim", 270)
	_text(b, "Zurück ans Lagerfeuer", 34, INK, true)
	_text(b, "Bleib 3 Sekunden still stehen, dann bist du da.", 26)
	_knopf(b, "Nach Hause!" if warte == "" else "Pause: %s" % warte, warte == "" and grund == "", heim_start, true)
	if grund != "":
		_text(b, grund, 26, ROT, true)
	else:
		_text(b, "Geht alle 4 Minuten.", 23)


func heim_start() -> void:
	if _pause_text(heim_bis) != "" or _heim_grund() != "" or main.local_player == null:
		return
	main.open_overlay("")
	heim_t = HEIM_STEHEN
	heim_ort = main.local_player.global_position
	if heim_lbl == null:
		heim_lbl = main._lbl(main.ui_root, 44, Color(1, 0.93, 0.7))
		heim_lbl.add_theme_font_override("font", main.font_bold)
		heim_lbl.add_theme_constant_override("outline_size", 14)
		heim_lbl.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.02))
		heim_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heim_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heim_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		heim_lbl.anchor_top = 0.62
		heim_lbl.anchor_bottom = 0.62
	heim_lbl.visible = true


func _heim_tick(delta: float) -> void:
	if heim_t < 0.0:
		return
	var lp = main.local_player
	var weg: Vector3 = lp.global_position - heim_ort if lp else Vector3.INF
	weg.y *= 0.3  # auf dem Boden aufsetzen zählt nicht als Laufen
	if weg.length() > 0.4 or main.overlay_kind != "" or _heim_grund() != "":
		heim_t = -1.0
		heim_lbl.visible = false
		main.notify_local("Heimweg abgebrochen: du hast dich bewegt.")
		return
	var alt := ceili(heim_t)
	heim_t -= delta
	if ceili(heim_t) != alt and heim_t > 0.0 or alt == HEIM_STEHEN and heim_lbl.text == "":
		main.play_sfx("klack", null, -8.0, 1.0)
	heim_lbl.text = "Stillstehen ... %d" % ceili(heim_t)
	if heim_t > 0.0:
		return
	heim_t = -1.0
	heim_lbl.visible = false
	heim_lbl.text = ""
	heim_bis = _jetzt() + HEIM_PAUSE
	ans_feuer()


## Sofort ans Lagerfeuer, auch für die Einladung zum Konzert (frage.gd)
func ans_feuer() -> void:
	if _heim_grund() != "":
		main.notify_local(_heim_grund())
		return
	main._fade(func():
		main.teleport_to(main._flat(main.SPAWN))  # hier starten alle: der Platz vor dem Feuer ist immer frei
		main.local_player.yaw = main._yaw_to(main.SPAWN, main.FIRE_POS))


# ================================================================ Helfer-Befehle (Host)

@rpc("any_peer", "call_local", "reliable")
func req_befehl(k: int, name: String, was: String) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	var hw: Array = main.prog.get("hw", [])
	if p == null or k < 0 or k >= mini(hw.size(), main.workers.size()) or str(hw[k].n) != name:  # Nummern rücken nach dem Entlassen nach
		return
	var h: Dictionary = hw[k]
	if h.has("exp") or main.hmarkt.traeger.has(k):
		main._tell(s, "%s hört dich gerade nicht." % name)
		return
	if was == "faeller" and main.hmarkt.absetz_art(p.global_position, k)[0] != "wald":
		main._tell(s, "Geh erst in den Wald, dann fällt %s dort Bäume." % name)
		return
	if main.sitze.ORTE.has(was) and (main.sitze.ort(was) == null or not main.sitze.frei(was, k)):
		main._tell(s, "Dort ist kein Platz mehr frei.")
		return
	if not (was in ["ruf", "pause", "faeller"] or main.sitze.ORTE.has(was)):
		return
	main.hmarkt.ladung_ablegen(main.workers[k])
	gerufen.erase(name)
	match was:
		"ruf":
			var w: Dictionary = main.workers[k]
			w.state = 0
			w.erase("tz")
			var von: Vector3 = main._flat(w.pos) - main._flat(p.global_position)
			if von.length() > 25.0:  # weit weg: er kommt aus seiner Richtung angerannt, du wartest nicht ewig
				w.pos = main._flat(p.global_position) + von.normalized() * 25.0
			gerufen[name] = {"peer": s, "t": 0.0}
			main._send_team(0, "%s kommt zu %s gelaufen." % [name, main._pname(s)])
		"pause":
			main.berufe.setzen(k, "")
			h.task = "pause"
			main._send_team(0, "%s macht Pause am Feuer." % name)
		"faeller":
			main.berufe.setzen(k, "faeller")
			main.req_hw_post(k, main._flat(p.global_position))
		_:
			main.berufe.setzen(k, was)
			main._send_team(0, "%s ist jetzt %s %s." % [name, main.berufe.name_von(was), main.berufe.INFO[was].ort])
	main.sync_prog.rpc(main.prog)


## Host, aus main._workers_tick: gerufene Helfer laufen zum Spieler und warten dort. true = hier versorgt
func helfer_tick(k: int, w: Dictionary, hw: Dictionary, delta: float) -> bool:
	var name := str(hw.get("n", ""))
	if not gerufen.has(name):
		return false
	var r: Dictionary = gerufen[name]
	var p: Node3D = main._player(int(r.peer))
	r.t += delta
	if p == null or r.t > RUF_ZEIT or main.hmarkt.traeger.has(k):
		gerufen.erase(name)
		if int(w.state) != 8:
			w.state = 0
		return false
	var pp: Vector3 = main._flat(p.global_position)
	var zu: Vector3 = main._flat(w.pos) - pp
	if zu.length() > 2.2:
		w.state = 5
		main._worker_walk(w, pp + zu.normalized() * 1.7, delta, 8.0)
	else:
		w.state = 0
		w.yaw = atan2(zu.x, zu.z)
	return true


# ================================================================ Tafel in der Hand (alle sehen sie)

@rpc("any_peer", "call_local", "reliable")
func halten(an: bool) -> void:
	var p: Node3D = main._player(multiplayer.get_remote_sender_id() if multiplayer.get_remote_sender_id() != 0 else main._my_id())
	if p == null or headless:
		return
	if not an:
		if p.has_meta("holztafel"):
			(p.get_meta("holztafel") as Node).queue_free()
			p.remove_meta("holztafel")
			p.arm_l.rotation.z = 0.0
		return
	if p.has_meta("holztafel"):
		return
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, "Tafel")
	mi.transform = Transform3D(Basis(Vector3.RIGHT, -1.84) * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * 0.062), Vector3(0.12, -0.6, -0.12))
	p.arm_l.add_child(mi)
	p.set_meta("holztafel", mi)


## player._update_visuals ruft das zum Schluss, solange die Tafel in der Hand ist
func arm(p: Node3D) -> void:
	p.arm_l.rotation = Vector3(1.2, 0, 0.3)
	p.head.rotation.x = -0.25


# ================================================================ Prüfen

## Selbsttest (Host): alle Seiten, Kurier (Abschlag, Pause), Befehle, Heimweg
func selbsttest() -> Array:
	var f := []
	var lp: Node3D = main.local_player
	var ort0 := lp.global_position
	var hw0 = main.prog.get("hw")
	var geld0: float = main.money
	var pl0: Array = main.workers.duplicate()
	main.prog.hw = [{"n": "Testhilde", "xp": 9.0, "mood": 80.0, "task": "faellen", "tr": "flink", "k": 0}]
	main.workers.clear()
	main._workers_tick(0.0)
	umschalten()
	await get_tree().process_frame
	for a in APPS.slice(0, 6) + [["besser"], ["lesen"]]:
		gehe(a[0])
		if flaeche.get_child_count() == 0 or main.overlay_kind != "holztafel":
			f.append("seite " + a[0])
	if not ("ab_sog" in main.upgf._kraefte().map(func(e): return e.id)):
		f.append("kraefte")
	lehrer_t = -1.0
	await get_tree().create_timer(0.6).timeout
	if not Rect2(Vector2.ZERO, main.ui_root.size).encloses(Rect2(wurzel.position, GR * wurzel.scale)):
		f.append("ragt raus %s" % wurzel.position)
	umschalten()
	if main.overlay_kind != "":
		f.append("zu")
	# Kurier
	main._set_carry_list(1, [[1, 10.0, 1], [1, 10.0, 1]])
	pausen.clear()
	main.money = 0.0
	var voll := _wert(1)
	req_kurier(_start_ort())
	if main.carry_list.get(1, []).size() != 2 or main.money != 0.0:
		f.append("kurier zu früh")
	var bis := Time.get_ticks_msec() + int((LAUF + 0.8) * 1000.0)
	var vor := 0.0
	while not main.carry_list.get(1, []).is_empty() and Time.get_ticks_msec() < bis:
		vor = main.money
		await get_tree().process_frame
	var lohn: float = main.money - vor  # nur das Geld aus dem Bild, in dem er ankommt: Meilensteine und Helfer zahlen auch gerade
	if not main.carry_list.get(1, []).is_empty() or lohn <= 0.0 or lohn > voll * 0.75 + 0.01:
		f.append("kurier %.2f von %.2f" % [lohn, voll])
	main._set_carry_list(1, [[1, 10.0, 1]])
	var pause_vor := pausen.duplicate()
	req_kurier(_start_ort())  # ein angenommener Ruf setzt die Pause neu; Holz zählen geht nicht, im Wald hebt man nebenbei auf
	if pause_vor.is_empty() or pausen != pause_vor:
		f.append("kurier-pause")
	main._set_carry_list(1, [])
	# Befehle
	req_befehl(0, "Falsch", "pause")
	if main.hw_job(main.prog.hw[0]) == "pause":
		f.append("befehl fremd")
	req_befehl(0, "Testhilde", "pause")
	if main.hw_job(main.prog.hw[0]) != "pause":
		f.append("befehl pause")
	req_befehl(0, "Testhilde", "saeger")
	if main.hw_job(main.prog.hw[0]) != "saeger":
		f.append("befehl saeger")
	req_befehl(0, "Testhilde", "ruf")
	for i in 60:
		main._workers_tick(0.1)
	if not gerufen.has("Testhilde") or main._flat(main.workers[0].pos).distance_to(main._flat(lp.global_position)) > 3.0:
		f.append("ruf %s" % str(gerufen))
	for i in 480:
		main._workers_tick(0.1)
	if gerufen.has("Testhilde"):
		f.append("ruf endet nicht")
	# Heimweg: Bewegen bricht ab, Stehen bringt heim
	heim_bis = 0.0
	lp.position = main._flat(main.SPAWN) + Vector3(20, 0.3, 0)
	await get_tree().create_timer(0.6).timeout
	heim_start()
	await get_tree().create_timer(0.5).timeout
	lp.position.x += 2.0
	await get_tree().create_timer(0.2).timeout
	if heim_t > 0.0 or heim_bis > 0.0:
		f.append("heim bricht nicht ab")
	heim_start()
	await get_tree().create_timer(HEIM_STEHEN + 1.2).timeout
	if main._flat(lp.global_position).distance_to(main._flat(main.SPAWN)) > 2.0 or _pause_text(heim_bis) == "":
		f.append("heim %s" % str(lp.global_position))
	heim_bis = 0.0
	pausen.clear()
	gerufen.clear()
	main.workers = pl0
	if hw0 == null:
		main.prog.erase("hw")
	else:
		main.prog.hw = hw0
	main.money = geld0
	lp.global_position = ort0
	return f


## Kontrollbilder (--tafelbild)
func posen() -> void:
	preload("res://fensterbild.gd").stand(main)
	main.cfg.sprache = 1 if "--englisch" in OS.get_cmdline_user_args() else 0
	main.SPRACHE.setzen(int(main.cfg.sprache))
	var wald: Vector3 = main._polar(1, 0.4, 0.4)
	var hin := func(s: String) -> void:
		main.get_window().size = Vector2i(1920, 1080)
		main.day_time = 0.4
		main._hw_ensure(4)
		main.prog.hw[0].merge({"beruf": "saeger"}, true)
		main.prog.hw[1].merge({"beruf": "traeger", "mood": 30.0}, true)
		if main.overlay_kind != "holztafel":
			umschalten()
		gehe(s)
		await get_tree().create_timer(0.8).timeout
		print("TAFEL ", s, " ", main.ui_root.size, " ", wurzel.position, " ", GR * wurzel.scale)
	main.shot_posen.append(["ht_start", func():
		main._pose(main._flat(main.SPAWN) + Vector3(0, 0.4, 2), main.FIRE_POS, -0.1)
		main.local_player.toggle_view()
		for i in 2:
			main.meld.merken("klein", "", "Probe" + "ab"[i], true)
			main.meld.liste[0].ms -= 99999
		await hin.call("")])
	for s in ["helfer", "preise", "heim", "fotos"]:
		main.shot_posen.append(["ht_" + s, hin.bind(s)])
	main.shot_posen.append(["ht_besser", hin.bind("besser")])
	main.shot_posen.append(["ht_lesen", func():
		for z in [["zone", "FARNSENKE", "Junge Bäume sind hier großzügig. Jeder fünfte gibt einen Stamm extra."], ["leute", "", "Kennst du noch Ada? Letzte Runde 402 Bäume! Die Bäume kennen Ada auch noch."], ["lumi", "Lumi", "Da vorne klappert etwas zwischen den Farnen."],
				["tipp", "", "Tipp: In Laubhaufen liegt manchmal etwas. Einfach durchlaufen!"], ["erfolg", "", "ERFOLG: Hundert Stämme!  +1,94 K Geld"], ["waechter", "", "Ein uralter WÄCHTERBAUM bewacht den Weg in Zone 7! Erst wenn er fällt, geht es weiter."], ["klein", "", "Imker Moritz wartet am Holzhoftor und will Teak-Stämme (Zone 6)."]]:
			main.meld.merken(z[0], z[1], z[2], z[0] in ["klein", "tipp"])
			main.meld.liste[0].ms -= 99999
		await hin.call("lesen")])
	main.shot_posen.append(["ht_weg", func():  # echter Klick auf die dritte Zeile
		await hin.call("besser")
		var zeile: Button = get_tree().get_nodes_in_group("weg_knopf").filter(func(k): return k.is_visible_in_tree())[2]
		for an in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = an
			ev.position = zeile.get_global_transform_with_canvas() * (zeile.size * 0.5)
			ev.global_position = ev.position
			Input.parse_input_event(ev)
			await get_tree().create_timer(0.3).timeout
		print("WEG ", main.funktionen.campmitte.wunsch, " offen=", main.overlay_kind)
		main._pose(main.local_player.global_position, main.funktionen.campmitte.such_ort, -0.25)
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["ht_befehl", func():
		wer = str(main.prog.hw[0].n)
		await hin.call("helfer")])
	main.shot_posen.append(["ht_kurier", func():
		main._set_carry_list(1, [[8, 900.0, 1], [8, 900.0, 1], [7, 400.0, 1], [8, 900.0, 2]])
		await hin.call("kurier")])
	main.shot_posen.append(["ht_affe", func():
		main.open_overlay("")
		await get_tree().create_timer(0.4).timeout
		req_kurier(_start_ort())
		await get_tree().create_timer(LAUF + 0.1).timeout])
	main.shot_posen.append(["ht_affe_weg", func(): await get_tree().create_timer(0.9).timeout])
	main.shot_posen.append(["ht_lehrer", func():
		await get_tree().create_timer(2.0).timeout
		await hin.call("lernen")])
	main.shot_posen.append(["ht_lernen", func(): await get_tree().create_timer(3.0).timeout])
	main.shot_posen.append(["ht_kraefte", func():
		main.upgf.tab = main.UPG_CATS.size()
		main.upgf.fuellen()
		await get_tree().create_timer(0.4).timeout])
	main.shot_posen.append(["ht_pause", func():
		main.open_overlay("")
		await get_tree().create_timer(0.3).timeout
		await hin.call("")])
	main.shot_posen.append(["ht_wald", func():
		main.open_overlay("")
		main._pose(wald + Vector3(0, 0.5, 0), wald + Vector3(5, 0, 5), -0.05)
		await get_tree().create_timer(1.5).timeout
		heim_bis = 0.0
		heim_start()
		await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["ht_hand", func():  # so sieht es ein Freund
		main.open_overlay("")
		main._pose(main._flat(main.SPAWN) + Vector3(0, 0.4, 2), main.FIRE_POS, -0.1)
		await get_tree().create_timer(0.6).timeout
		var lp = main.local_player
		if lp.first_person:
			lp.toggle_view()
		halten(true)
		await get_tree().create_timer(0.3).timeout
		var c := Camera3D.new()
		main.add_child(c)
		c.look_at_from_position(lp.global_position + Basis(Vector3.UP, lp.yaw) * Vector3(-1.6, 2.1, -1.9), lp.global_position + Vector3(0, 1.15, 0))
		c.make_current()])
	for u in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(2560, 1080)]:
		main.shot_posen.append(["ht_%d" % u.x, func():
			main.local_player.cam.make_current()
			main.open_overlay("")
			await hin.call("helfer")
			main.get_window().size = u
			await get_tree().create_timer(0.6).timeout
			print("TAFEL ", u, " ", main.ui_root.size, " ", wurzel.position, " ", GR * wurzel.scale)])
