extends Node
## Update 224 (Adrian: "ich drücke immer ganz viel aus Versehen weg"): das eine Tor für alles, was eine Taste oder ein Klick zumacht.
## Hacken heißt Maus halten und dauernd [E] und Leertaste. Darum gilt nur ein frischer Druck, und erst nach der Lesezeit. Ganze Szenen überspringt nur, wer hält.

const ZEICHEN_S := 15.0       # so schnell liest man
const LESEN_MIN := 1.5
const LESEN_MAX := 6.0        # länger sperrt kein Fenster, auch kein volles
const SELBST_S := 0.35        # selbst aufgemacht: nur gegen den Doppeldruck
const HALTEN_S := 1.0
const STUPS_MS := 600
const GEFRAGT_MS := 1000
## Diese Fenster kommen von allein, mitten in irgendetwas hinein
const UNGEFRAGT := ["frage", "ende", "fk_Rueckkehr", "fk_Rueckblick"]
const ZU_TASTEN := ["interact", "ui_cancel", "inventory", "werte", "aufgaben", "tagebuch", "weltkarte", "team", "juwelen", "holztafel", "build"]

var main: Node
var brett: Control            # im Fenster unten, füllt sich
var ab_ms := 0
var dauer := 0.0
var art := ""                 # Fenster, für das die Zeit läuft
var gefragt_ms := -GEFRAGT_MS


## So lange braucht man für diesen Text
static func lesezeit(zeichen: int) -> float:
	return clampf(zeichen / ZEICHEN_S, LESEN_MIN, LESEN_MAX)


## Frisch gedrückt, nicht gehalten
static func frisch(e: InputEvent) -> bool:
	return e.is_pressed() and not e.is_echo()


static func seit(ms: int) -> float:
	return (Time.get_ticks_msec() - ms) / 1000.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # allein gespielt hält ein Fenster die Welt an


## Ein Fenster geht auf. ungefragt: er hat es nicht selbst geöffnet, dann zählt die Lesezeit
func auf(kind: String, ungefragt: bool, inhalt: Node) -> void:
	art = kind
	ab_ms = Time.get_ticks_msec()
	dauer = SELBST_S
	if ungefragt:
		var n := 0
		for l in inhalt.find_children("*", "", true, false):
			n += tr(l.text).length() if l is Label or l is RichTextLabel else 0
		dauer = lesezeit(n)


func fenster(kind: String) -> void:
	auf(kind, kind in UNGEFRAGT and Time.get_ticks_msec() - gefragt_ms > GEFRAGT_MS, main.overlay_body)
	brett.visible = not main.mobile or dauer > SELBST_S  # am Handy steht der Zurück-Knopf daneben


func offen() -> bool:
	return art != "" and (main.overlay_kind == art or main.startmenu != null and not main.in_game and main.startmenu.seite == art)


func zu_frueh() -> bool:
	return offen() and seit(ab_ms) < dauer


## Kommt vor allen Fenstern und Knöpfen dran
func _input(e: InputEvent) -> void:
	if not frisch(e):
		return
	var klick: bool = e is InputEventMouseButton and e.button_index <= MOUSE_BUTTON_MIDDLE or e is InputEventScreenTouch
	var taste: bool = e is InputEventKey and e.physical_keycode == KEY_ESCAPE or not klick and ZU_TASTEN.any(func(a): return InputMap.has_action(a) and e.is_action(a))
	if not klick and not taste:
		return
	if zu_frueh():
		if taste and get_viewport().gui_get_focus_owner() is LineEdit:
			return
		get_viewport().set_input_as_handled()
		stups(brett)
	elif offen():
		gefragt_ms = Time.get_ticks_msec()  # was dieser Druck als Nächstes öffnet, wollte er


func _process(_delta: float) -> void:
	if brett and brett.is_visible_in_tree():
		brett.setze(clampf(seit(ab_ms) / maxf(dauer, 0.01), 0.0, 1.0) if offen() else 1.0)


## Zu früh gedrückt: das Brett wackelt kurz. Leise, und nie im Dauerfeuer
func stups(b: Control) -> void:
	if b == null or not b.is_visible_in_tree() or Time.get_ticks_msec() - b.stups_ms < STUPS_MS:
		return
	b.stups_ms = Time.get_ticks_msec()
	main.play_sfx("holzblock", null, -20.0, 0.7)


## Wie lange er eine Taste schon hält. druck() bekommt jedes Ereignis, true = gehörte dazu
class Halten:
	var ab := -1

	func druck(e: InputEvent, handy: bool) -> bool:
		var passt: bool = e.is_action("jump") or e.is_action("ui_cancel") or e is InputEventKey and e.physical_keycode == KEY_ESCAPE or handy and (e is InputEventScreenTouch or e is InputEventMouseButton)
		if passt and not e.is_echo():
			ab = Time.get_ticks_msec() if e.is_pressed() else -1
		return passt

	func anteil() -> float:
		return 0.0 if ab < 0 else clampf((Time.get_ticks_msec() - ab) / 1000.0 / HALTEN_S, 0.0, 1.0)


## Kleines Holzbrett mit Schrift, das sich von links füllt und dann leuchtet. tippen: am Handy drückt man darauf
class Brett extends Control:
	var text := ""
	var schrift: Font
	var gr := 16
	var wert := 0.0
	var stups_ms := -10000
	var breit_fuer := ""
	var sb := StyleBoxFlat.new()

	func setze(w: float) -> void:
		var neu := "%d|%s" % [gr, atr(text)]
		if neu != breit_fuer:
			breit_fuer = neu
			custom_minimum_size = Vector2(schrift.get_string_size(atr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x + gr * 2.0, gr * 1.9)
		if w != wert or Time.get_ticks_msec() - stups_ms < 400:
			wert = w
			queue_redraw()

	func _draw() -> void:
		var s := (Time.get_ticks_msec() - stups_ms) / 1000.0
		var r := Rect2(Vector2(sin(s * 50.0) * 4.0 * maxf(0.0, 1.0 - s / 0.3) if s < 0.3 else 0.0, 0), size)
		var da := wert >= 1.0
		sb.set_corner_radius_all(7)
		sb.bg_color = Color(0.3, 0.18, 0.08)
		sb.border_color = Color(1.0, 0.82, 0.3) if da else Color(0.17, 0.09, 0.03)
		sb.set_border_width_all(3)
		draw_style_box(sb, r)
		if wert > 0.0:
			var i := r.grow(-3.0)
			draw_rect(Rect2(i.position, Vector2(i.size.x * wert, i.size.y)), Color(0.86, 0.56, 0.14) if da else Color(0.58, 0.37, 0.15))
		for k in [0.36, 0.68]:  # Maserung
			draw_line(r.position + Vector2(8, size.y * k), r.position + Vector2(size.x - 8, size.y * k), Color(0, 0, 0, 0.13), 1.5)
		var p := r.position + Vector2(0, size.y * 0.5 + gr * 0.36)
		draw_string_outline(schrift, p, atr(text), HORIZONTAL_ALIGNMENT_CENTER, size.x, gr, 6, Color(0.14, 0.08, 0.04))
		draw_string(schrift, p, atr(text), HORIZONTAL_ALIGNMENT_CENTER, size.x, gr, Color(1, 0.97, 0.86) if da else Color(0.93, 0.84, 0.68))


func neues_brett(text: String, gr: int, tippen := Callable()) -> Brett:
	var b := Brett.new()
	b.text = text
	b.gr = gr
	b.schrift = main.font_bold if main.font_bold else ThemeDB.fallback_font
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tippen.is_valid():
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and frisch(e):
				tippen.call())
	b.setze(0.0)
	return b


func selbsttest() -> Array:
	var f := []
	if lesezeit(3) != LESEN_MIN or not is_equal_approx(lesezeit(60), 4.0) or lesezeit(9000) != LESEN_MAX:
		f.append("lesezeit")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_SPACE
	e.pressed = true
	e.echo = true
	var h := Halten.new()
	h.druck(e, false)
	if frisch(e) or h.ab >= 0:
		f.append("lesetor: gehalten zählt")
	e.echo = false
	h.druck(e, false)
	if not frisch(e) or h.ab < 0 or h.anteil() >= 1.0:
		f.append("lesetor: frisch zählt nicht")
	h.ab -= int(HALTEN_S * 1000.0)
	if h.anteil() < 1.0:
		f.append("halten reicht nicht")
	e.pressed = false
	h.druck(e, false)
	var k := InputEventMouseButton.new()
	k.button_index = MOUSE_BUTTON_LEFT
	k.pressed = true
	if h.ab >= 0 or h.druck(k, false):
		f.append("lesetor: losgelassen zählt weiter")
	# Fenster: zu früh gedrückt bleibt es offen, danach geht es zu
	var war: String = main.overlay_kind
	for w in [["ende", LESEN_MIN], ["team", SELBST_S]]:
		gefragt_ms = -GEFRAGT_MS * 10
		main.open_overlay("")
		main.open_overlay(w[0])
		e.physical_keycode = KEY_ESCAPE
		e.pressed = true
		get_viewport().push_input(e.duplicate())
		if main.overlay_kind != w[0] or dauer < w[1] or w[0] == "team" and dauer != SELBST_S:
			f.append("Fenster %s sofort weg (%.2f s)" % [w[0], dauer])
		ab_ms -= int(LESEN_MAX * 1000.0) + 1
		get_viewport().push_input(e.duplicate())
		if main.overlay_kind != "":
			f.append("Fenster %s geht nach der Lesezeit nicht zu" % w[0])
	main.open_overlay(war)
	return f
