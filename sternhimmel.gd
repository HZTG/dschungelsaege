extends Control
## Update 149 Sternwarte: der Nachthimmel im Fenster. Hintergrund (Verlauf, Milchstraße, Hügel) wird einmal gemalt,
## darüber liegt eine Ebene mit Funkeln, Linien und Sternen, die sich 12x pro Sekunde neu malt.
## klein = true: nur die Vorschau eines Sternbilds (Leiste unter dem Himmel).

signal stern(k: int)

const GOLD := Color(1.0, 0.84, 0.36)
const TAKT := 1.0 / 12.0

var punkte: Array = []      # [[x, y], ...] in 0..1, Reihenfolge = Linie
var gewaehlt: Array = []    # schon verbundene Punkte
var fertig := false         # ganzes Bild golden
var klein := false
var bekannt := true
var schrift: Font
var vorn: Control
var acc := 0.0
var t := 0.0
var sterne: Array = []      # [x, y, Größe, Phase]


func _ready() -> void:
	clip_contents = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 1864
	for k in (14 if klein else 110):
		sterne.append([rng.randf(), rng.randf() * 0.86, rng.randf_range(0.6, 1.7), rng.randf() * TAU])
	vorn = Control.new()
	vorn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vorn.set_anchors_preset(Control.PRESET_FULL_RECT)
	vorn.draw.connect(_malen)
	add_child(vorn)
	if klein or fertig:
		return
	for k in punkte.size():
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.size = Vector2(56, 56)
		b.position = _ort(k) - b.size * 0.5
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(func(): stern.emit(k))
		add_child(b)


func _ort(k: int) -> Vector2:
	return Vector2(float(punkte[k][0]), 0.04 + float(punkte[k][1]) * 0.9) * custom_minimum_size


func _process(delta: float) -> void:
	if klein:
		set_process(false)
		return
	t += delta
	acc += delta
	if acc >= TAKT:
		acc = 0.0
		vorn.queue_redraw()


func _draw() -> void:
	var s := size
	var oben := Color(0.035, 0.05, 0.18)
	var unten := Color(0.20, 0.17, 0.42)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), PackedColorArray([oben, oben, unten, unten]))
	if not klein:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for k in 260:  # Milchstraße: viele winzige Sterne und zarter Dunst schräg über den Himmel
			var u := rng.randf_range(-0.05, 1.05)
			var p := Vector2(u * s.x, s.y * (0.82 - u * 0.75) + rng.randfn(0.0, 22.0))
			draw_circle(p, rng.randf_range(8.0, 30.0), Color(0.6, 0.55, 1.0, 0.012))
			draw_circle(p + Vector2(rng.randf_range(-20, 20), rng.randf_range(-8, 8)), rng.randf_range(0.4, 1.1), Color(0.95, 0.9, 1.0, 0.5))
	for e in sterne:
		draw_circle(Vector2(e[0], e[1]) * s, e[2], Color(0.9, 0.93, 1.0, 0.55))
	if klein:
		return
	var h := PackedVector2Array([Vector2(0, s.y)])  # Hügel und Tannen am Horizont
	var n := int(s.x / 14.0)
	for k in n + 1:
		var x := s.x * k / n
		var y := s.y - 20.0 - 9.0 * sin(k * 0.31) - (11.0 + 5.0 * sin(k * 1.9) if k % 2 else 0.0)
		h.append(Vector2(x, y))
	h.append(s)
	draw_colored_polygon(h, Color(0.03, 0.06, 0.12))
	draw_rect(Rect2(Vector2(2, 2), s - Vector2(4, 4)), Color(0.93, 0.68, 0.28), false, 4.0)  # Messing-Rahmen
	draw_rect(Rect2(Vector2(6, 6), s - Vector2(12, 12)), Color(0.35, 0.2, 0.1), false, 3.0)


func _malen() -> void:
	if punkte.is_empty():
		return
	if klein:
		_malen_klein()
		return
	for k in range(0, sterne.size(), 6):  # ein paar funkeln
		var e: Array = sterne[k]
		var g := 0.5 + 0.5 * sin(t * 2.2 + float(e[3]))
		vorn.draw_circle(Vector2(e[0], e[1]) * size, float(e[2]) + g * 1.3, Color(1, 1, 1, 0.25 + 0.6 * g))
	var bis: int = punkte.size() if fertig else gewaehlt.size()
	for k in range(1, bis):
		var a := _ort(k - 1)
		var b := _ort(k)
		vorn.draw_line(a, b, Color(1.0, 0.7, 0.25, 0.16), 15.0, true)
		vorn.draw_line(a, b, Color(1.0, 0.76, 0.3, 0.35), 8.0, true)
		vorn.draw_line(a, b, Color(1.0, 0.93, 0.66), 3.0, true)
	for k in punkte.size():
		var p := _ort(k)
		var an: bool = k < bis
		var dran: bool = k == bis and not fertig
		var puls := 0.5 + 0.5 * sin(t * 4.0)
		vorn.draw_circle(p, 19.0 + (6.0 * puls if dran else 0.0), Color(1.0, 0.75, 0.3, 0.2) if an or dran else Color(0.6, 0.75, 1.0, 0.13))
		if dran:
			vorn.draw_arc(p, 23.0 + 4.0 * puls, 0, TAU, 32, GOLD, 2.5, true)
		_zacken(vorn, p, 13.0 if an else 11.0, GOLD if an else Color(0.93, 0.96, 1.0))
		if schrift and not fertig:
			var zt := str(k + 1)
			var o := p + Vector2(14, -12)
			vorn.draw_string_outline(schrift, o, zt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Color(0.03, 0.04, 0.14))
			vorn.draw_string(schrift, o, zt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, GOLD if an or dran else Color.WHITE)


func _malen_klein() -> void:
	var ps := PackedVector2Array()
	for k in punkte.size():
		ps.append(Vector2(0.1 + 0.8 * float(punkte[k][0]), 0.05 + 0.9 * float(punkte[k][1])) * size)
	if bekannt:
		vorn.draw_polyline(ps, Color(1.0, 0.86, 0.5), 2.0, true)
	for p in ps:
		vorn.draw_circle(p, 3.2 if bekannt else 2.0, GOLD if bekannt else Color(0.6, 0.68, 0.9, 0.6))


## vierzackiger Funkelstern
func _zacken(c: Control, p: Vector2, r: float, f: Color) -> void:
	var v := PackedVector2Array()
	for i in 8:
		var a := i * PI / 4.0 - PI / 2.0
		v.append(p + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.38))
	c.draw_colored_polygon(v, f)
	c.draw_circle(p, r * 0.3, Color(1, 1, 1, 0.95))
