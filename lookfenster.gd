extends RefCounted
## Runde 218: Fenster "Mein Look". Links die große Figur zum Drehen, Zufall und drei gespeicherte Aussehen, rechts die Reiter.
## Angezogen wird über look.req_aussehen (der Host prüft). Was einem noch nicht gehört, kann man hier schon mal anprobieren.

const BAU := preload("res://figurbau.gd")
const L := preload("res://lookliste.gd")
const KREIS := preload("res://farbkreis.gd")
const REITER := ["Gesicht", "Körper", "Kleidung", "Hut und Haare", "Extras"]
const PLAETZE := 3
const SLOTS := ["ob", "ho", "sc", "ja", "um", "hl"]
## Kamera je Reiter: [Abstand, Höhe, wohin]. Beim Gesicht ganz nah
const BLICK := [[1.75, 1.72, 1.66], [4.3, 1.35, 1.0], [4.0, 1.3, 0.98], [2.4, 1.85, 1.6], [4.0, 1.3, 0.98]]

## Runde 215: ein Satz zu jedem lustigen Stück (Reihenfolge wie in lookliste ab NEU215)
const LUSTIG := {"ob": ["Mit Flügeln! Zum Fliegen reicht es nicht, zum Eierlegen auch nicht.", "Endlich sieht man, was in dir steckt.", "Kein Training nötig. Hinten ist ein Reißverschluss."],
	"ho": ["Für Pirouetten im Unterholz.", "Eigentlich zieht man noch etwas drüber. Eigentlich."],
	"sc": ["Watschelt wie von allein.", "Mit Krallen. Bitte nicht im Bett tragen.", "Größe 72. Vorsicht auf Treppen!"],
	"ja": ["Falls der Fluss heute mal zu dir kommt. Sie heißt Gudrun."],
	"um": ["Aus der Raupe ist doch noch etwas geworden.", "Im Gras sieht man nur die Flosse. Hoffentlich.", "Aus zwei Bohnendosen. Hebt fast ab."],
	"hl": ["Schmuck und Proviant in einem.", "Sehr elegant. Sehr, sehr, sehr lang."]}

var main: Node
var look: Node
var tab := 0
var slot := "ob"
var probe := {}                 # nur auf meinem Bild: gerade angefasster Regler oder ein Stück zum Anprobieren
var vorher := {}                # vor dem letzten Zufall
var bild: SubViewportContainer  # bleibt beim Umschalten erhalten, sonst blinkt die Figur
var dreher: Node3D
var kam: Camera3D
var figur := {}
var winkel := PI - 0.45
var nah := 1.0                  # Mausrad: so weit ist die Figur herangeholt (1 bis 4)
var rauf := 0.0                 # hoch und runter schieben, wenn sie nah ist
var kreis := ""                 # bei dieser Farbe ist der Farbkreis offen
var baut := false               # die Figur wird am Ende dieses Bilds neu gebaut, auch wenn der Regler öfter meldet
var merkt := false              # "Merken" gedrückt: der nächste Platz wird überschrieben
var knapp := 0.0                # so viel höher als das Fenster war mein Inhalt, dann gäbe es zwei Rollbalken
var rollt := {}                 # Reiter -> so weit war die Liste gerollt
var liste: ScrollContainer


func fill() -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "MEIN LOOK"
	if not is_instance_valid(bild) and not look.headless:   # gerade aufgemacht
		probe = {}
		vorher = {}
		merkt = false
	if is_instance_valid(liste):
		rollt[liste.get_meta("seite")] = liste.scroll_vertical
	g.reiter(main.overlay_kopf if g.breitbild() else main.overlay_body, REITER, tab, func(i: int):
		tab = i
		probe = {}
		kreis = ""
		nah = 1.0
		rauf = 0.0
		main._fill_overlay())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	main.overlay_body.add_child(h)
	var hoch := clampf(main.ui_root.size.y / g.groesse() - (215.0 if g.breitbild() else 330.0), 300.0, 760.0) - knapp
	var links: BoxContainer = HBoxContainer.new() if g.breitbild() else VBoxContainer.new()  # Handy: die Knöpfe stehen neben der Figur, darunter wären sie zu klein für den Finger
	links.add_theme_constant_override("separation", 8)
	links.custom_minimum_size = Vector2(470 if g.breitbild() else 330, hoch)
	h.add_child(links)
	_links(links)
	liste = ScrollContainer.new()
	liste.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	liste.custom_minimum_size.y = hoch
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.set_meta("seite", _seite())
	h.add_child(liste)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.add_child(v)
	match tab:
		0: _gesicht(v)
		1: _koerper(v)
		2: _kleidung(v)
		3: _haare(v)
		4: _extras(v)
	_passt.call_deferred(links, liste)
	_wieder_da.call_deferred(liste, int(rollt.get(_seite(), 0)))


## Nur die rechte Liste rollt, nie das ganze Fenster
func _passt(links: Control, sc: Control) -> void:
	for i in 3:   # Handy-Knöpfe bekommen ihre Größe erst danach
		await main.get_tree().process_frame
		if not is_instance_valid(sc) or not is_instance_valid(links):
			return
		var zu: float = main.overlay_body.get_combined_minimum_size().y - main.overlay_scroll.size.y
		if zu > 0.5 and sc.custom_minimum_size.y - zu > 200.0:
			knapp += zu
			sc.custom_minimum_size.y -= zu
			links.custom_minimum_size.y -= zu


func _seite() -> String:
	return str(tab) + (slot if tab == 2 else "")


func _wieder_da(sc: ScrollContainer, y: int) -> void:
	for i in 2:   # Handy-Knöpfe bekommen ihre Größe erst danach
		if is_instance_valid(sc):
			sc.scroll_vertical = y
			await main.get_tree().process_frame


## Mein Aussehen hat sich geändert (look.look_fx)
func neu() -> void:
	probe = {}
	look.zuletzt()
	main._fill_overlay()


func d() -> Dictionary:
	return look.data(look.ich())


func wert(k: String) -> int:
	match k:
		"hut", "hand":
			return int(d().get(k, -1))
		"gurt", "gang":
			return int(d().get(k, 0))
	return L.wert(d(), k)


func setze(neu_: Dictionary) -> void:
	look.req_aussehen.rpc_id(1, neu_)


# ---------------------------------------------------------------- Links: Figur, Zufall, Plätze

func _links(v: BoxContainer) -> void:
	var g: Node = main.guistil
	if not look.headless:
		if not is_instance_valid(bild):
			_bild_bauen()
		if bild.get_parent():
			bild.get_parent().remove_child(bild)
		var rahmen: PanelContainer = main._card(v)
		rahmen.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rahmen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rahmen.add_child(bild)
		if bild.get_child_count() < 2:
			var lupe := HBoxContainer.new()
			for z in [["−", 0.8], ["+", 1.25]]:
				var b := _klein(lupe, z[0], true, func(): _holen(z[1]))
				b.custom_minimum_size = Vector2(50, 46)
				b.clip_text = false
				b.tooltip_text = "Näher heran oder weiter weg. Das Mausrad geht auch."
			bild.add_child(lupe)
		_figur_neu()
		_blick()
	var quer := v is HBoxContainer
	if quer:
		v = _spalte(v, 104.0 if not probe.has("stueck") else 190.0)
	if probe.has("stueck"):
		var k: String = probe.stueck[0]
		var i: int = probe.stueck[1]
		var preis: float = look.stueck_preis(k, i)
		var kauf := func(): look.req_kauf.rpc_id(1, k, i)
		if preis >= 0.0:
			g.knopf(v, "Kaufen", true, kauf, preis).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			g.hinweis(v, woher(k, i))
		var weg: Button = g.knopf(v, "Zurücklegen", true, func():
			probe = {}
			main._fill_overlay())
		weg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return
	var r: Node = v if quer else _zeile(v)
	_klein(r, "Zufall", true, func():
		vorher = _alles()
		main.play_sfx("wuerfel", null, -8.0, 1.0)
		setze(zufall()))
	_klein(r, "Zurück", not vorher.is_empty(), func():
		var w := vorher
		vorher = {}
		setze(w))
	var plaetze := _plaetze()
	var r2: Node = v if quer else _zeile(v)
	var mb := _klein(r2, "Wohin?" if merkt else "Merken", true, func():
		merkt = not merkt
		main._fill_overlay())
	mb.tooltip_text = "Merkt sich, was du gerade anhast. Wähle danach 1, 2 oder 3."
	mb.theme_type_variation = "AnKnopf" if merkt else ""
	mb.custom_minimum_size.x = 104
	if quer:
		r2 = _spalte(v.get_parent(), 96.0)
	for i in PLAETZE:
		var da: bool = not (plaetze[i] as Dictionary).is_empty()
		var b := _klein(r2, str(i + 1), da or merkt, func():
			if not merkt:
				vorher = _alles()
				setze(plaetze[i])
				return
			merkt = false
			plaetze[i] = _alles()
			main._set_cfg("look_plaetze", plaetze)
			main.notify_local("Gemerkt! Auf Platz %d wartet dieses Aussehen, auch in anderen Welten." % (i + 1))
			main._fill_overlay())
		b.tooltip_text = "Hier hinein merken" if merkt else "Dieses Aussehen anziehen" if da else "Noch nichts gemerkt"


func _plaetze() -> Array:
	var p: Array = main.cfg.get("look_plaetze", []).duplicate()
	p.resize(PLAETZE)
	return p.map(func(x): return x if x is Dictionary else {})


## Alles, was man wählen kann, auch was wie am Anfang ist: damit setzt ein Platz wirklich alles
func _alles() -> Dictionary:
	var a := {"tat": str(d().get("tat", ""))}
	for k in L.WERTE.keys() + ["hut", "hand", "gurt", "gang"]:
		a[k] = wert(k)
	return a


## Ein buntes, aber nicht verrücktes Aussehen aus dem, was mir gehört
func zufall() -> Dictionary:
	var a := {}
	for k in L.WERTE:
		var gr: int = L.WERTE[k][0]
		if L.STUECKE.has(k):
			var da := range(gr + 1).filter(func(i): return look.stueck_frei(look.ich(), k, i))
			a[k] = da.pick_random() if k in ["ob", "ho", "sc"] or randf() < 0.4 else 0
		elif k in ["kg", "kb", "ks", "kl", "hs", "hw", "hv", "bv", "tg"]:
			a[k] = clampi(int(randfn(50.0, 26.0)), 0, 100)
		elif k.ends_with("_a") or k.ends_with("_b") or k.ends_with("_m") or k == "mf":
			a[k] = randi_range(1, gr) if randf() < 0.45 else 0
		elif k in ["so", "nr", "bl", "tr", "ae"]:
			a[k] = randi_range(1, gr) if randf() < 0.3 else 0
		elif k == "hf":
			a[k] = randi_range(0, 7) if randf() < 0.92 else randi_range(8, 9)
		else:
			a[k] = randi_range(0, gr)
	var huete := [-2, -1] + range(look.HUETE.size()).filter(func(i): return look.hut_frei(i))
	a["hut"] = huete.pick_random()
	a["hand"] = ([-1, -1, -1] + range(look.HAND.size()).filter(func(i): return look.hand_frei(i))).pick_random()
	a["tat"] = (["", "", ""] + look.TATTOOS).pick_random()
	if a.tat != "":
		a["ae"] = maxi(int(a.ae), aermel_fuer(a.tp, a))
	a["gurt"] = randi_range(0, look.GURT.size() - 1)
	return a


func _bild_bauen() -> void:
	figur = {}
	bild = SubViewportContainer.new()
	bild.stretch = true
	bild.custom_minimum_size = Vector2(200, 150)
	bild.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bild.mouse_default_cursor_shape = Control.CURSOR_DRAG
	bild.gui_input.connect(_ziehen)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X if not main.mobile else Viewport.MSAA_2X
	sv.handle_input_locally = false
	bild.add_child(sv)
	dreher = Node3D.new()
	sv.add_child(dreher)
	kam = Camera3D.new()
	kam.fov = 32.0
	sv.add_child(kam)
	var sonne := DirectionalLight3D.new()
	sonne.rotation = Vector3(-0.7, 0.5, 0)
	sonne.light_energy = 1.3
	sv.add_child(sonne)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.78, 0.74)
	e.ambient_light_energy = 1.0
	we.environment = e
	sv.add_child(we)


## Mit Maus oder Finger drehen
func _ziehen(e: InputEvent) -> void:
	var dx := 0.0
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		dx = e.relative.x
	elif e is InputEventScreenDrag:
		dx = e.relative.x
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_holen(1.12 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12)
		bild.accept_event()
	if dx != 0.0 or (e is InputEventMouseMotion or e is InputEventScreenDrag) and e.relative.y != 0.0 and nah > 1.0 and (e is InputEventScreenDrag or e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		rauf = clampf(rauf + e.relative.y * 0.004 / nah, -1.3, 0.7)
		_blick()
		winkel += dx * 0.012
		dreher.rotation.y = winkel
		bild.accept_event()


func _holen(f: float) -> void:
	nah = clampf(nah * f, 1.0, 4.0)
	if nah == 1.0:
		rauf = 0.0
	_blick()


## Beim Ziehen an Reglern: höchstens einmal je Bild
func _figur_gleich() -> void:
	if not baut:
		baut = true
		(func():
			baut = false
			_figur_neu()).call_deferred()


func _figur_neu() -> void:
	if look.headless or not is_instance_valid(dreher):
		return
	var lp: Node = main.local_player
	var a: Dictionary = look.aussehen(look.ich(), lp.skin if lp else 0, lp, probe.get("werte", {}))
	if not figur.is_empty():
		figur.n.free()
	figur = BAU.bauen(main, dreher, a)
	figur.arm_l.rotation = Vector3(0, 0, -0.15)
	figur.arm_r.rotation = Vector3(0, 0, 0.15)
	dreher.rotation.y = winkel


func _blick() -> void:
	var b: Array = BLICK[tab]
	var gr: float = float(BAU.koerper(look.aussehen(look.ich(), 0, null, probe.get("werte", {}))).g)
	if tab == 1:
		gr = 1.0   # beim Körper bleibt die Kamera stehen, sonst sieht man die Größe nicht
	kam.keep_aspect = Camera3D.KEEP_WIDTH if tab == 0 and main.guistil.breitbild() else Camera3D.KEEP_HEIGHT  # Handy: das Bild ist schmal, sonst fehlen die Ohren
	var ziel := Vector3(0, b[2] * gr + (rauf if nah > 1.0 else 0.0), 0)
	kam.look_at_from_position(ziel + Vector3(0, (b[1] - b[2]) * gr, b[0] * gr) / nah, ziel)


# ---------------------------------------------------------------- Bausteine

func _spalte(v: Node, breit: float) -> VBoxContainer:
	var s := VBoxContainer.new()
	s.add_theme_constant_override("separation", 8)
	s.alignment = BoxContainer.ALIGNMENT_CENTER
	s.custom_minimum_size.x = breit
	v.add_child(s)
	return s


func _zeile(v: Node) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	v.add_child(r)
	return r


func _klein(r: Node, text: String, an: bool, cb: Callable) -> Button:
	var b: Button = main._btn(r, text, an, cb)
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("finger", main.FINGER_ENG)
	b.add_theme_font_size_override("font_size", 17)
	b.clip_text = true
	return b


func _paare(v: Node) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	return g


## Blättern: ◀ Name ▶, darüber klein, worum es geht
func _blaettern(v: Node, titel: String, namen: Array, jetzt: int, cb: Callable) -> void:
	var p: PanelContainer = main._card(v)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var r := _zeile(p)
	var n := namen.size()
	var pfeil := func(t: String, dazu: int):
		var b: Button = main._btn(r, t, n > 1, func(): cb.call(posmod(jetzt + dazu, n)))
		b.custom_minimum_size = Vector2(50, 46)
		b.set_meta("finger", main.FINGER_ENG)
	pfeil.call("◀", -1)
	var m := VBoxContainer.new()
	m.add_theme_constant_override("separation", -2)
	m.alignment = BoxContainer.ALIGNMENT_CENTER
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(m)
	for z in [[titel, 16, Color(1.0, 0.84, 0.55)], [namen[clampi(jetzt, 0, n - 1)], 18 if tr(namen[clampi(jetzt, 0, n - 1)]).length() < 15 else 16, main.INK]]:
		var l: Label = main._lbl(m, z[1], z[2])
		l.text = z[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # langer Name: zwei Zeilen statt abgeschnitten
	pfeil.call("▶", 1)


## Farbpunkte. farben = [[Name, Farbe], ...]; erste = Farbe für "wie von allein"
func _farben(v: Node, titel: String, farben: Array, k: String, erste := Color.TRANSPARENT) -> void:
	main.guistil.leiste(v, titel)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	v.add_child(f)
	var jetzt := wert(k)
	for i in farben.size():
		var b: Button = main._btn(f, "", true, func(): setze({k: i}))
		b.custom_minimum_size = Vector2(42, 38)
		b.set_meta("finger", main.FINGER_ENG)
		b.tooltip_text = farben[i][0]
		var c: Color = erste if i == 0 and erste.a > 0.0 else farben[i][1]
		if i == jetzt:
			b.text = "✓"
			b.add_theme_font_size_override("font_size", 22)
		for z in [["normal", 0.0], ["hover", 0.18], ["pressed", -0.15], ["focus", 0.0]]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = c.lightened(z[1]) if z[1] >= 0.0 else c.darkened(-z[1])
			sb.set_corner_radius_all(9)
			sb.corner_detail = 1
			sb.set_border_width_all(4 if i == jetzt else 2)
			sb.border_color = Color(1.0, 0.84, 0.3) if i == jetzt else Color(0.16, 0.09, 0.04)
			b.add_theme_stylebox_override(z[0], sb)
		var hell := c.get_luminance() > 0.45
		for z in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(z, Color(0.15, 0.08, 0.03) if hell else Color.WHITE)
	# Runde 222: jede andere Farbe vom Kreis
	var frei := jetzt >= L.FREI
	var auf := _klein(f, "✓ Farbkreis" if frei else "Farbkreis", true, func():
		kreis = "" if kreis == k else k
		main._fill_overlay())
	auf.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	auf.custom_minimum_size = Vector2(170, 38)
	auf.theme_type_variation = "AnKnopf" if kreis == k else ""
	if kreis != k:
		return
	var r := _zeile(v)
	var kr: Control = KREIS.neu(L.farbe(farben, jetzt) if jetzt > 0 or erste.a == 0.0 else erste)
	r.add_child(kr)
	var rechts := _spalte(r, 220.0)
	rechts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s := _schieber(rechts, ["Helligkeit", "", "dunkel", "hell"], int(kr.hell * 100.0))
	s.min_value = 5
	var zeig := func(fertig: bool):
		var w: int = L.FREI + (kr.farbe().to_rgba32() >> 8)
		if fertig:
			setze({k: w})
		else:
			probe = {"werte": {k: w}}
			_figur_gleich()
	kr.gewaehlt.connect(zeig)
	var zieht := [false]
	s.drag_started.connect(func(): zieht[0] = true)
	s.value_changed.connect(func(x: float):
		kr.hell = x / 100.0
		kr.queue_redraw()
		zeig.call(not zieht[0]))
	s.drag_ended.connect(func(_neu: bool):
		zieht[0] = false
		zeig.call(true))


func _wahl(v: Node, text: String, an: bool, frei: bool, cb: Callable, bild_ := "") -> Button:
	var b: Button = main._btn(v, ("✓ " if an else "") + tr(text), true, cb)
	b.theme_type_variation = "AnKnopf" if an else ("" if frei else "TabButton")
	b.custom_minimum_size = Vector2(150, 88 if bild_ != "" else 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_FILL
	b.set_meta("finger", main.FINGER_ENG)
	b.add_theme_font_size_override("font_size", 16)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if bild_ != "":
		b.icon = main.icon_tex(bild_)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	return b


func _raster(v: Node, spalten: int) -> GridContainer:
	var g: GridContainer = main.guistil.raster(v, spalten)
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	return g


# ---------------------------------------------------------------- Reiter

func _gesicht(v: Node) -> void:
	_farben(v, "Hautfarbe", L.HAUT, "hf")
	var p := _paare(v)
	for z in [["Augen", "au"], ["Augenbrauen", "br"], ["Nase", "na"], ["Mund", "mu"], ["Brille", "bl"], ["Sommersprossen", "so"], ["Narben", "nr"], ["Bart", "bs"]]:
		_blaettern(p, z[0], L.GESICHT[z[1]], wert(z[1]), func(i: int): setze({z[1]: i}))
	_farben(v, "Augenfarbe", L.IRIS, "af")


func _koerper(v: Node) -> void:
	var g: Node = main.guistil
	g.leiste(v, "Fertige Körper")
	var ra := _raster(v, 4)
	for k in L.KOERPER:
		var an: bool = wert("kg") == k[1] and wert("kb") == k[2] and wert("ks") == k[3] and wert("kl") == k[4]
		_wahl(ra, k[0], an, true, func(): setze({"kg": k[1], "kb": k[2], "ks": k[3], "kl": k[4]})).custom_minimum_size.x = 120
	g.leiste(v, "Oder selbst einstellen")
	_reglerkarte(v, [["Größe", "kg", "klein", "groß"], ["Bauch", "kb", "flach", "rund"], ["Schultern", "ks", "schmal", "breit"], ["Beine", "kl", "kurz", "ganz lang"]])
	g.hinweis(v, "Das ändert nur dein Aussehen. Tempo, Kraft und Reichweite sind für alle gleich.")


## Mehrere Regler auf einer Karte: [Name, Schlüssel, links, rechts]
func _reglerkarte(v: Node, zeilen: Array) -> void:
	var card: PanelContainer = main._card(v)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	card.add_child(box)
	for z in zeilen:
		_regler(box, z)


## Beschrifteter Schieber von 0 bis 100, ohne Stufen
func _schieber(v: Node, z: Array, wert_: int) -> HSlider:
	var r := _zeile(v)
	for t in [[z[0], 110, 18], [z[2], 64, 16]]:
		var l: Label = main._lbl(r, t[2], main.INK)
		l.text = t[0]
		l.custom_minimum_size.x = t[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if t[2] == 18 else HORIZONTAL_ALIGNMENT_RIGHT
	var s := HSlider.new()
	s.max_value = 100
	s.step = 1
	s.value = wert_
	s.custom_minimum_size = Vector2(160, 30)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.set_meta("finger", main.FINGER_ENG)
	r.add_child(s)
	var l2: Label = main._lbl(r, 16, main.INK)
	l2.text = z[3]
	l2.custom_minimum_size.x = 72
	return s


func _regler(v: Node, z: Array) -> void:
	var s := _schieber(v, z, wert(z[1]))
	# Beim Ziehen ändert sich nur mein Bild, erst beim Loslassen sagt es der Host allen
	var zieht := [false]
	s.drag_started.connect(func(): zieht[0] = true)
	s.value_changed.connect(func(x: float):
		if zieht[0]:
			probe = {"werte": {z[1]: int(x)}}
			_figur_gleich()
		else:
			setze({z[1]: int(x)}))
	s.drag_ended.connect(func(_neu: bool):
		zieht[0] = false
		setze({z[1]: int(s.value)}))


func _kleidung(v: Node) -> void:
	var r := _zeile(v)
	for k in SLOTS:
		var b := _klein(r, L.ART[k], true, func():
			slot = k
			probe = {}
			main._fill_overlay())
		b.theme_type_variation = "TabButton"
		b.toggle_mode = true
		b.button_pressed = k == slot
		b.set_meta("finger", main.FINGER_ENG)
		b.add_theme_font_size_override("font_size", 16)
	if slot in ["ob", "ja"]:
		_aermel(v)
	var st: Array = L.STUECKE[slot]
	var ra := _raster(v, 3)
	var an: int = wert(slot)
	for i in st.size():
		var frei: bool = look.stueck_frei(look.ich(), slot, i)
		var b := _wahl(ra, st[i][0], an == i and not probe.has("stueck"), frei, func():
			if frei:
				setze({slot: i})
			else:
				probe = {"stueck": [slot, i], "werte": {slot: i}}
				main._fill_overlay())
		if not frei:   # dunkel mit Preis oder Weg: antippen heißt anprobieren
			var preis: float = look.stueck_preis(slot, i)
			b.text = tr(st[i][0]) + "\n" + (main.fmt(preis) if preis >= 0.0 else tr(woher(slot, i)))
			b.button_pressed = probe.get("stueck", []) == [slot, i]
			if preis >= 0.0:
				b.icon = main.guistil.MUENZE
				b.add_theme_constant_override("icon_max_width", 24)
	if an == 0 and slot in ["ja", "um", "hl"]:
		return
	var eigen: Array = st[an]
	var e2: Color = main.SKINS[clampi(main.local_player.skin, 0, main.SKINS.size() - 1)].a if slot == "ob" and an == 0 and main.local_player else eigen[2]
	_farben(v, "Farbe", L.FARBEN, slot + "_a", e2)
	if L.WERTE.has(slot + "_m"):
		_blaettern(v, "Muster", L.MUSTER, wert(slot + "_m"), func(i: int): setze({slot + "_m": i}))
	_farben(v, "Zweite Farbe", L.FARBEN, slot + "_b", eigen[3])


func _aermel(v: Node) -> void:
	_blaettern(v, "Ärmel", L.AERMEL_WAHL, wert("ae"), func(i: int): setze({"ae": i}))


## Wie man an ein Stück kommt, das man nicht kaufen kann
func woher(k: String, i: int) -> String:
	var w = L.STUECKE[k][i][1]
	if w is Array:
		match w[0]:
			"b":
				return tr("Ab %d Bäumen") % w[1]
			"r":
				return tr("Ab %d Riesen") % w[1] if w[1] > 1 else "Nach dem ersten Riesen"
			"z":
				return tr("Ab Zone %d") % w[1]
			"k":
				return tr("Nach Kapitel %d") % w[1]
			"f":
				return "Hängt in einem Baum"
	return ""


## Runde 215: die lustigen Stücke am Affen-Flohmarkt (flohmarkt.gd), mit Bild. Anprobieren öffnet "Mein Look" mit der Figur
func laden(body: Node) -> void:
	var g: Node = main.guistil
	var r: GridContainer = g.raster(body)
	for k in L.NEU215:
		for i in range(L.NEU215[k], L.STUECKE[k].size()):
			var frei: bool = look.stueck_frei(look.ich(), k, i)
			var an: bool = wert(k) == i
			var kn := [["Ausziehen" if an else "Anziehen", true, func():
				setze({k: 0 if an else i})
				main.overlay_auffrischen()]]
			if not frei:
				kn = [["Kaufen", true, func(): look.req_kauf.rpc_id(1, k, i), look.stueck_preis(k, i)], ["Anprobieren", true, func():
					slot = k
					tab = REITER.find("Kleidung")
					main.open_overlay("look")
					probe = {"stueck": [k, i], "werte": {k: i}}   # erst danach: beim Aufmachen ist nichts anprobiert
					main._fill_overlay()]]
			g.kachel(r, main.icon_tex("kl_%s%d" % [{"hl": "ha"}.get(k, k), i]), g.GOLD, L.STUECKE[k][i][0], tr(LUSTIG[k][i - int(L.NEU215[k])]), kn, "card_max" if frei else "card")


func _haare(v: Node) -> void:
	var g: Node = main.guistil
	var ra := _raster(v, 4)
	var hut := wert("hut")
	_wahl(ra, "Ohne Hut", hut == -2, true, func(): setze({"hut": -2}))
	_wahl(ra, "Wollmütze", hut == -1, true, func(): setze({"hut": -1}))
	var n := 0
	for i in look.HUETE.size():
		var frei: bool = look.hut_frei(i)
		n += int(frei)
		var b := _wahl(ra, look.HUETE[i] if frei else "Ab Zone %d" % (1 + 2 * i), hut == i, frei, func(): setze({"hut": i}), "hut_%d" % i if frei else "")
		b.disabled = not frei
	for b in ra.get_children():
		b.custom_minimum_size.x = 120
	if n < look.HUETE.size():
		g.hinweis(v, "%d von %d Hüten. Alle 2 Zonen gibt es einen neuen." % [n, look.HUETE.size()])
	if hut > -2:
		_reglerkarte(v, [["Hut sitzt", "hs", "tief", "im Nacken"], ["Hutgröße", "hw", "klein", "riesig"]])
	var p := _paare(v)
	_blaettern(p, "Frisur", L.GESICHT.ha, wert("ha"), func(i: int): setze({"ha": i}))
	_blaettern(p, "Bart", L.GESICHT.bs, wert("bs"), func(i: int): setze({"bs": i}))
	_reglerkarte(v, [["Haare", "hv", "kurz", "schön lang"], ["Bart", "bv", "kurz", "schön lang"]])
	_farben(v, "Haare und Bart", L.HAARFARBE, "bf", main.SKINS[clampi(main.local_player.skin, 0, main.SKINS.size() - 1)].get("beard", L.HAARFARBE[0][1]) if main.local_player else Color.TRANSPARENT)
	if hut == -1:
		_farben(v, "Wollmütze", L.FARBEN, "mf", main.SKINS[clampi(main.local_player.skin, 0, main.SKINS.size() - 1)].hat if main.local_player else Color.TRANSPARENT)
	var m := int(main.prog.get("bart", {}).get(look.ich(), 0))
	var s: int = look.bart_stufe(look.ich())
	g.kachel(v, "opa", g.GOLD, "Bart: Stufe %d von 3" % s, "Voll ausgewachsen!" if s >= look.BART_MIN.size() else "Der Vollbart wächst beim Spielen. Nächste Stufe in %d Minuten." % (look.BART_MIN[s] - m), [["Rasieren", m > 0, func(): look.req_look.rpc_id(1, "rasur", 0)]], "card", -1, true)


## Runde 222: Motiv, Platz, Größe, Farbe. Wer eins wählt, krempelt gleich so weit hoch, dass man es sieht
func _tattoo(v: Node) -> void:
	main.guistil.leiste(v, "Tattoo")
	var tats: Array = [""] + look.TATTOOS
	var tat := str(d().get("tat", ""))
	var p := _paare(v)
	_blaettern(p, "Motiv", ["Kein Tattoo"] + look.TATTOOS, maxi(0, tats.find(tat)), func(i: int): _zeigen({"tat": tats[i]}, wert("tp")))
	if tat == "":
		return
	_blaettern(p, "Wo?", L.TAT_PLATZ, wert("tp"), func(i: int): _zeigen({"tp": i}, i))
	_aermel(v)
	var kap: Array = look.kapitel_teile(look.ich())
	if wert("tp") > 1 and (wert("ja") > 0 or wert("tp") == 3 and (wert("um") > 0 or 3 in kap or 4 in kap)):
		main.guistil.hinweis(v, "Da liegt etwas darüber: Jacke, Umhang oder ein Stück aus den Kapiteln. Zieh es aus, dann sieht man das Tattoo.")
	_reglerkarte(v, [["Wie groß?", "tg", "klein", "riesig"]])
	_farben(v, "Farbe vom Tattoo", L.FARBEN, "tc", look.TAT_FARBE[tat])


## Tattoo ändern, Ärmel passend dazu, und die Figur dreht sich so, dass man es sieht
func _zeigen(neu_: Dictionary, platz: int) -> void:
	var noetig := aermel_fuer(platz, d())
	if neu_.get("tat", "x") != "" and noetig > 0:
		neu_["ae"] = noetig
	winkel = [PI - 1.0, PI - 1.0, PI - 0.3, 0.3][platz]
	setze(neu_)


## So müssen die Ärmel sein, damit man ein Tattoo an diesem Platz sieht. 0 = man sieht es schon
func aermel_fuer(platz: int, a: Dictionary) -> int:
	if platz > 1:
		return 3 if L.wert(a, "ae") < 3 else 0
	return 0 if L.arm_frei(a) > platz and (platz > 0 or L.wert(a, "ae") > 0 or L.wert(a, "ob") != 0) else platz + 1


func _extras(v: Node) -> void:
	var g: Node = main.guistil
	var p := _paare(v)
	_blaettern(p, "Gangart", look.GANG, wert("gang"), func(i: int): setze({"gang": i}))
	var hand := range(look.HAND.size()).filter(func(i): return look.hand_frei(i))
	_blaettern(p, "Handschuhe", ["Keine"] + hand.map(func(i): return look.HAND[i][0]), hand.find(wert("hand")) + 1, func(i: int): setze({"hand": hand[i - 1] if i > 0 else -1}))
	_blaettern(p, "Hosenträger", L.TRAEGER, wert("tr"), func(i: int): setze({"tr": i}))
	_blaettern(p, "Farbe vom Gürtel", look.GURT.map(func(x): return x[0]), wert("gurt"), func(i: int): setze({"gurt": i}))
	_tattoo(v)
	g.leiste(v, "Aus den Kapiteln")
	var fertig: int = main.funktionen.kapitel.fertig()
	var aus := int(d().get("kap", 0))
	var ra := _raster(v, 3)
	for i in look.KAPITEL.size():
		_wahl(ra, look.KAPITEL[i] if i < fertig else "Nach Kapitel %d" % (i + 1), i < fertig and not aus & (1 << i), i < fertig, func(): setze({"kap": aus ^ (1 << i)})).disabled = i >= fertig
	g.hinweis(v, "Nach jedem Kapitel bekommst du ein eigenes Stück für deine Kleidung. Drück darauf, dann ziehst du es an oder aus.")

