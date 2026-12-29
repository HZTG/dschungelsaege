extends "res://zielmodul.gd"
## Update 207: Sammelbuch im Rucksack-Fenster. Oben steht fest, was man gerade antippt (PC: Maus drüber): Bild und Name groß,
## bei Sachen, die noch fehlen, der Umriss und ein Satz, wo man suchen muss. Die Liste darunter rollt.
## Was drinsteht, sagt main.book_entries(). Die Bilder der Holzarten macht art/holzarten207.py (icons/ha_N.png).

const FELD := 53.0
const FELD_HANDY := 96.0      # main.FINGER
const ABSTAND := 6
const WO := {
	"inseln": "Fahrt mit dem Floß hinter dem Mega-Baum übers Wasser. Das geht, wenn er gefallen ist.", "aussicht": "Steig im Dschungel-Dorf auf den Inseln ganz nach oben auf den Turm.",
	"seilbahn": "Fahr auf den Inseln vom Schnee-Berg mit der Seilbahn hinunter.", "grotte": "Schau in der Mine hinter den Wasserfall. Dort glitzert etwas.",
	"zwerge": "Bring Erze zur Zwergen-Schmiede in der Mine.", "band": "Bleib im Camp eine Weile bei Fritz' Band stehen und hör zu.",
	"skelett": "In der dritten Etage der Mine geht manchmal die Gruft auf.", "goldbaum": "Such im Wald nach einem goldenen Lichtstrahl.", "juwelbaum": "Such im Wald nach einem blauen Lichtstrahl. Der Baum rennt weg!",
	"affe": "Wenn ein Affe dein Holz klaut: hinterher!", "goldaffe": "Unter den Affen ist manchmal einer aus Gold. Den musst du erwischen.", "koenig": "Bring dem Affen-König Bananen oder Geld.",
	"ent": "Ab Zone 6 stapft manchmal ein Baum durch den Wald. Such den grünen Lichtstrahl.", "waechter": "Er steht vor der nächsten Zone im Weg.", "expedition": "Geh durch das Nebel-Tor im Camp und halte bis zum Schluss durch.",
	"nebelriese": "Er wartet am Ende vom Nebeltal. Das Nebel-Tor steht im Camp.", "gross": "Verkauft alle zusammen so viele Stämme, wie auf dem Auftragsbrett steht."}

var gewaehlt := ""
var fest: VBoxContainer        # Reiter und Kopf-Kachel, stehen über der Liste und rollen nicht mit
var bild: TextureRect
var name_: Label
var satz: RichTextLabel
var rand := {}                 # Schlüssel -> StyleBoxFlat vom Feld


## Vor jedem Füllen eines Fensters (main._fill_overlay_inner)
func weg() -> void:
	if is_instance_valid(fest):
		fest.get_parent().remove_child(fest)
		fest.queue_free()
	fest = null


func hat(key: String) -> bool:
	return main.prog.get("book", {}).has(key)


## Wo man es findet, ein Satz
func wo(key: String) -> String:
	var n := key.get_slice("_", 1)
	match key.get_slice("_", 0):
		"holz":
			if int(n) > main.MAX_ZONE:
				return tr("Wächst auf den Inseln hinter dem Mega-Baum: %s.") % tr(main.ZONES[int(n)].name)
			return tr("Fäll einen Baum in Zone %d: %s.") % [int(n), tr(main.ZONES[int(n)].name)]
		"etage":
			return tr("Fahr mit dem Förderkorb in der Mine nach unten. Etage %d geht ab Zone %d auf.") % [int(n), int(main.ETAGEN[int(n) - 1].zone)]
		"boss":
			return tr(["Ab und zu wacht im Wald ein Boss auf. Achte auf den Boss-Alarm.", "Er wacht fast nur nachts auf. Achte auf den Boss-Alarm.", "Er wacht sehr selten auf. Achte auf den Boss-Alarm."][maxi(0, int(n) - 2)])
		"waffe":
			return tr("Gibt es in der Schmiede ab Zone %d.") % int(main.WEAPONS[int(n)].zone)
		"item":
			return tr(fk.gepaeck.WOHER[key.trim_prefix("item_")][0])
	if key.begins_with("helfer"):
		return tr("Setzt sich manchmal auf die Bank am Lagerfeuer. Stell ihn dort ein.")
	return tr(WO[key])


func fuellen(o: VBoxContainer) -> void:
	var g: Node = main.guistil
	var liste: Array = main.book_entries()
	fest = VBoxContainer.new()
	fest.add_theme_constant_override("separation", 8)
	var spalte: Node = main.overlay_scroll.get_parent()
	spalte.add_child(fest)
	spalte.move_child(fest, main.overlay_scroll.get_index())
	if o.get_child_count() > 0:  # die Reiter
		o.get_child(0).reparent(fest, false)
	_kopf(liste)
	var grid := GridContainer.new()
	var feld := FELD_HANDY if main.mobile else FELD
	grid.columns = int((g.breite() - 124.0 + ABSTAND) / (feld + ABSTAND))
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", ABSTAND)
	grid.add_theme_constant_override("v_separation", ABSTAND)
	main._card(o).add_child(grid)
	rand.clear()
	for e in liste.filter(func(x): return hat(x[0])) + liste.filter(func(x): return not hat(x[0])):  # Gefundenes zuerst, am Anfang sah man nur Fragezeichen
		_feld(grid, e, feld)
	zeigen(gewaehlt)
	g.glaetten(fest)
	main._parch_text(fest, false)


func _kopf(liste: Array) -> void:
	var g: Node = main.guistil
	var n: int = main.prog.get("book", {}).size()
	var k: PanelContainer = g.kachel(fest, "", g.GOLD, " ", " ", [])
	var med: Control = g.medaillon("f_buch", g.GOLD, 108)
	var sp: VBoxContainer = g.spalte(k)
	sp.get_parent().add_child(med)
	sp.get_parent().move_child(med, 0)
	bild = med.get_child(0)
	name_ = sp.get_child(0)
	satz = sp.get_child(1)
	satz.custom_minimum_size.y = 48.0  # zwei Zeilen: sonst hüpft die Liste beim Drüberfahren
	g.balken(sp, n, liste.size(), "%d / %d" % [n, liste.size()])


func _feld(grid: Node, e: Array, gr: float) -> void:
	var da := hat(e[0])
	var b: Button = main._btn(grid, "", true, func(): zeigen(e[0]))
	b.custom_minimum_size = Vector2(gr, gr)
	b.set_meta("finger", gr)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1, 0.8, 0.3) if da else Color(0.07, 0.04, 0.02, 0.6)
	st.set_corner_radius_all(8)
	st.corner_detail = 1
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, st)
	rand[e[0]] = st
	_rand(e[0], false)
	if not main.mobile:
		b.mouse_entered.connect(zeigen.bind(e[0]))
		b.focus_entered.connect(zeigen.bind(e[0]))
	var tex: Texture2D = main.icon_tex(e[2]) if da else null
	if tex == null:
		b.text = main.tr(e[1]).left(2) if da else "?"
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_constant_override("outline_size", 0)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, main.guistil.INK_KNOPF if da else Color(0.78, 0.68, 0.52))
		return
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_meta("med", true)
	b.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)


func _rand(key: String, an: bool) -> void:
	var st: StyleBoxFlat = rand[key]
	st.border_color = Color(1.0, 0.97, 0.88) if an else Color(main.guistil.HOLZRAND, 1.0 if hat(key) else 0.5)
	st.set_border_width_all(4 if an else 2)


## Ein Feld groß in die Kopf-Kachel, "" = der Überblick
func zeigen(key: String) -> void:
	if not is_instance_valid(fest):
		return
	if rand.has(gewaehlt):
		_rand(gewaehlt, false)
	gewaehlt = key
	bild.self_modulate = Color.WHITE
	if not rand.has(key):
		bild.texture = main.icon_tex("f_buch")
		name_.text = "Such dir unten ein Bild aus"
		satz.text = "Funde aus dem Wald bringen +2 %% Geld für immer. Jetzt: [b]+%d %%[/b]" % (main.book_bonus() * 2)
		return
	_rand(key, true)
	for e in main.book_entries():
		if e[0] == key:
			bild.texture = main.icon_tex(e[2])
			name_.text = e[1] if hat(key) else "Noch nicht gefunden"
	if not hat(key):
		bild.self_modulate = Color(0.2, 0.12, 0.06, 0.55)  # nur der Umriss
	satz.text = wo(key)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var bilder := {}
	for e in main.book_entries():
		if e[0].begins_with("holz_"):
			bilder[e[2]] = true
		if main.icon_tex(e[2]) == null:
			f.append("sammelbuch: Bild %s fehlt" % e[0])
		if wo(e[0]).length() < 10 or "%" in wo(e[0]):
			f.append("sammelbuch: Hinweis %s fehlt" % e[0])
	if bilder.size() != main.ZONES.size() - 1:
		f.append("sammelbuch: nur %d verschiedene Holz-Bilder" % bilder.size())
	var war := [main.prog.get("book", {}), main.inv_tab]
	main.prog.book = {"holz_3": 1}
	main.inv_tab = 3
	main.open_overlay("inventar")
	if fest == null or rand.size() != main.book_entries().size():
		f.append("sammelbuch: Fenster leer")
	else:
		if rand.keys()[0] != "holz_3":
			f.append("sammelbuch: Gefundenes steht nicht oben")
		zeigen("holz_3")
		if name_.text != main.ZONES[3].wood or bild.texture != main.icon_tex("ha_3"):
			f.append("sammelbuch: Antippen zeigt %s" % name_.text)
		zeigen("holz_4")
		if name_.text != "Noch nicht gefunden" or not "4" in satz.text:
			f.append("sammelbuch: Hinweis zeigt %s" % satz.text)
	main.inv_tab = 1
	main._fill_overlay()
	if fest != null:
		f.append("sammelbuch: Kopf bleibt auf anderen Seiten stehen")
	main.open_overlay("")
	gewaehlt = ""
	main.prog.book = war[0]
	main.inv_tab = war[1]
	return f


func posen() -> void:
	var auf := func(key: String, rollen := 0) -> void:
		main.prog.book = {}
		for e in main.book_entries().slice(0, 31):
			main.prog.book[e[0]] = 1
		main.inv_tab = 3
		gewaehlt = key
		main.open_overlay("inventar")
		main.overlay_layer.visible = true
		await get_tree().create_timer(0.9).timeout
		main.overlay_scroll.scroll_vertical = rollen
	main.shot_posen.append(["sammelbuch", auf.bind("holz_21")])
	main.shot_posen.append(["sternwarte_da", func():
		main.prog["sternbilder"] = [0, 1, 3]
		main.geschichten.warte._aussuchen(1, true, [])
		main.open_overlay("sterne")
		main.overlay_layer.visible = true
		await get_tree().create_timer(0.9).timeout])
	main.shot_posen.append(["sammelbuch_leer", auf.bind("")])
	main.shot_posen.append(["sammelbuch_fehlt", auf.bind("grotte", 300)])
