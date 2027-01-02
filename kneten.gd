extends Control
## Kaugummi machen: auf Steam das Minispiel am Drehtisch (sonst roll.gd). Gleiche Signale, also gleiche Regeln: Qualität 0..1 -> main.req_roll.
## Drei Schritte: Teig rühren, Teig ziehen, im richtigen Moment einwickeln. Alles gemalt, Finger und Maus gehen gleich.

signal done(recipe: String, quality: float)
signal cancelled

const TITEL := {"zigarette": "MINZKAUGUMMI", "joint": "REGENBOGENKAUGUMMI", "zigarre": "RIESENKAUGUMMI"}
const HILFE := [["Rühren", "Maus gedrückt halten und in der Schüssel im Kreis rühren."], ["Ziehen", "Maus gedrückt halten und den Teig nach links und rechts ziehen."],
	["Einwickeln", "Klick, wenn der Zeiger im grünen Bereich ist."]]
const FARBEN := {"zigarette": [Color(0.42, 0.9, 0.8), Color(0.95, 1.0, 0.96)], "joint": [Color(1, 0.5, 0.68), Color(1, 0.85, 0.35), Color(0.4, 0.88, 0.8), Color(0.45, 0.65, 1.0)], "zigarre": [Color(1.0, 0.5, 0.7), Color(0.95, 0.32, 0.55)]}
const RUNDEN := 4.0        # so oft im Kreis
const ZUEGE := 8           # so oft hin und her
const TINTE := Color(0.2, 0.1, 0.08)

var recipe := "zigarette"
var font: Font
var sfx: Callable = func(_n): pass
var sanft := false
var si := 0
var t := 0.0               # Zeit in diesem Schritt
var weg := 0.0             # wie weit der Schritt ist, 0..1
var scores: Array = []
var pressed := false
var mouse := Vector2.ZERO
var winkel := 0.0
var gedreht := 0.0
var zug_x := 0.0
var zug_ri := 0.0
var breit := 0.0           # Teig, wie weit gerade gezogen
var fertig := false
var fertig_ms := 0
const TOR := preload("res://lesetor.gd")
var quality := 0.0


func start(r: String, f: Font, sound: Callable) -> void:
	recipe = r
	font = f if f else ThemeDB.fallback_font
	sfx = sound
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func add_3d(_m: Node) -> void:   # roll.gd hat hier seine Hände, hier ist alles gemalt
	pass


func _c() -> Vector2:
	return size * 0.5 + Vector2(0, 50)


func _nadel() -> float:
	return 0.5 + 0.5 * sin(t * 2.6)


func _next(note: float) -> void:
	scores.append(clampf(note, 0.15, 1.0))
	sfx.call("pop")
	si += 1
	t = 0.0
	weg = 0.0
	if si >= HILFE.size():
		fertig = true
		fertig_ms = Time.get_ticks_msec()
		quality = scores.reduce(func(a, b): return a + b) / scores.size()
		sfx.call("fanfare" if quality >= 0.7 else "pling")


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_ESCAPE:
			cancelled.emit()
		elif fertig and not event.echo and TOR.seit(fertig_ms) > TOR.LESEN_MIN and event.physical_keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
			done.emit(recipe, quality)
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse = event.position
		if pressed:
			_ziehen()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		mouse = event.position
		pressed = event.pressed
		winkel = (mouse - _c()).angle()
		zug_x = mouse.x
		if pressed and fertig:
			if TOR.seit(fertig_ms) > TOR.LESEN_MIN:
				done.emit(recipe, quality)
		elif pressed and si == 2 and t > 0.3:
			_next(1.0 - absf(_nadel() - 0.5) * 2.2)
	accept_event()


func _ziehen() -> void:
	if fertig:
		return
	if si == 0:
		var w := (mouse - _c()).angle()
		gedreht += absf(angle_difference(winkel, w)) if mouse.distance_to(_c()) > 20.0 else 0.0
		winkel = w
		weg = gedreht / (TAU * RUNDEN)
		if weg >= 1.0:
			_next(1.0 - maxf(0.0, t - 7.0) * 0.06)
	elif si == 1:
		var ri := signf(mouse.x - zug_x)
		breit = clampf(absf(mouse.x - _c().x) / 260.0, 0.0, 1.0)
		if absf(mouse.x - zug_x) > 70.0 and ri != zug_ri:
			zug_ri = ri
			zug_x = mouse.x
			weg += 1.0 / ZUEGE
			sfx.call("stoff")
			if weg >= 0.999:
				_next(1.0 - maxf(0.0, t - 7.0) * 0.06)
		elif ri == zug_ri:
			zug_x = mouse.x


func _process(delta: float) -> void:
	t += delta
	if not pressed:
		breit = move_toward(breit, 0.0, delta * 2.0)
	queue_redraw()


func _text(pos: Vector2, s: String, gr: int, col: Color) -> void:
	s = tr(s)
	var p := pos - Vector2(font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x * 0.5, 0)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 8, TINTE)
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, col)


func _draw() -> void:
	var ganz := get_global_transform().affine_inverse() * get_viewport_rect()
	draw_rect(ganz, Color(0.55, 0.36, 0.22))  # bis zum Bildrand, auch neben dem Kamera-Loch
	for i in 9:   # Tischplatte aus Brettern
		var y := size.y * i / 9.0
		draw_rect(Rect2(ganz.position.x, y, ganz.size.x, size.y / 9.0 - 4.0), Color(0.62, 0.42, 0.26).lightened(0.05 * (i % 3)))
	var c := _c()
	var fa: Array = FARBEN[recipe]
	if fertig:
		_kugel(c, fa)
	else:
		[_schuessel, _teig, _wickeln][si].call(c, fa)
		if si < 2:
			var b := Rect2(c + Vector2(-160, 185), Vector2(320, 22))
			draw_rect(b.grow(4), TINTE)
			draw_rect(Rect2(b.position, Vector2(b.size.x * clampf(weg, 0.0, 1.0), b.size.y)), Color(0.55, 0.9, 0.45))
	draw_rect(Rect2(0, c.y - 340, size.x, 125), Color(0.25, 0.12, 0.08, 0.72))
	_text(c + Vector2(0, -300), TITEL[recipe], 38, Color(1, 0.8, 0.88))
	if fertig:
		var sterne := 1 + int(quality >= 0.7) + int(quality >= 0.88)
		for i in 3:
			_stern(c + Vector2((i - 1) * 80.0, -165), 32.0, Color(1, 0.85, 0.3) if i < sterne else Color(0.35, 0.25, 0.2))
		_text(c + Vector2(0, -240), "Fertig geknetet!", 26, Color(1, 0.95, 0.75))
		_text(c + Vector2(0, 220), "Klick = weiter", 22, Color.WHITE)
	else:
		_text(c + Vector2(0, -262), "Schritt %d/%d: %s" % [si + 1, HILFE.size(), tr(HILFE[si][0])], 28, Color(1, 0.9, 0.55))
		_text(c + Vector2(0, -230), HILFE[si][1], 21, Color.WHITE)
		_text(c + Vector2(0, 250), "Esc = abbrechen", 18, Color(0.95, 0.85, 0.75))


func _schuessel(c: Vector2, fa: Array) -> void:
	draw_circle(c + Vector2(8, 14), 166.0, Color(0, 0, 0, 0.25))
	draw_circle(c, 162.0, Color(0.95, 0.9, 0.82))
	draw_circle(c, 144.0, Color(0.85, 0.78, 0.68))
	for i in 28:   # der Teig läuft als Strudel zusammen
		var a := i * TAU / 28.0 + gedreht * 0.7
		var r := lerpf(118.0, 92.0, weg) * (0.55 + 0.45 * float(i % 4) / 3.0)
		draw_circle(c + Vector2.from_angle(a) * r * 0.75, lerpf(20.0, 44.0, weg), fa[i % fa.size()])
	var k := c + (mouse - c).limit_length(105.0) if pressed else c + Vector2(60, -30)
	draw_line(k, k + Vector2(120, -150), Color(0.4, 0.24, 0.12), 20.0)
	draw_line(k, k + Vector2(120, -150), Color(0.8, 0.56, 0.32), 13.0)
	draw_circle(k, 26.0, Color(0.4, 0.24, 0.12))
	draw_circle(k, 21.0, Color(0.8, 0.56, 0.32))


func _teig(c: Vector2, fa: Array) -> void:
	var b := 110.0 + 190.0 * breit
	var h := 74.0 - 34.0 * breit
	for i in 24:
		var f := i / 23.0 * 2.0 - 1.0
		var dick := h * (1.0 - 0.45 * breit * (1.0 - f * f))
		var p := c + Vector2(f * b, sin(f * 5.0 + t * 2.0) * 6.0)
		draw_circle(p + Vector2(4, 8), dick, Color(0, 0, 0, 0.12))
	for i in 24:
		var f := i / 23.0 * 2.0 - 1.0
		var dick := h * (1.0 - 0.45 * breit * (1.0 - f * f))
		draw_circle(c + Vector2(f * b, sin(f * 5.0 + t * 2.0) * 6.0), dick, fa[(i / 3) % fa.size()])
	for s in [-1.0, 1.0]:   # Pfeile: hier entlang
		var p := c + Vector2(s * 350.0, 0)
		draw_colored_polygon([p + Vector2(s * 26, 0), p + Vector2(-s * 14, -26), p + Vector2(-s * 14, 26)], Color(1, 0.9, 0.55, 0.6 + 0.4 * sin(t * 5.0)))


func _wickeln(c: Vector2, fa: Array) -> void:
	_kugel(c + Vector2(0, -20), fa, 0.8)
	var b := Rect2(c + Vector2(-200, 130), Vector2(400, 30))
	draw_rect(b.grow(5), TINTE)
	draw_rect(b, Color(0.9, 0.5, 0.35))
	draw_rect(Rect2(b.position + Vector2(120, 0), Vector2(160, 30)), Color(1, 0.85, 0.35))
	draw_rect(Rect2(b.position + Vector2(170, 0), Vector2(60, 30)), Color(0.45, 0.85, 0.4))
	var x := b.position.x + b.size.x * _nadel()
	draw_rect(Rect2(x - 5, b.position.y - 12, 10, 54), TINTE)
	draw_rect(Rect2(x - 2.5, b.position.y - 9, 5, 48), Color.WHITE)


## Bonbon-Kugel im Papier
func _kugel(c: Vector2, fa: Array, gr := 1.0) -> void:
	var r := (112.0 if recipe == "zigarre" else 88.0) * gr
	for s in [-1.0, 1.0]:
		for i in 5:
			var a := (i - 2) * 0.24
			var e := Vector2(s * r * 1.9, 0)
			draw_colored_polygon([c + Vector2(s * r * 0.8, 0), c + e.rotated(a - 0.13), c + e.rotated(a + 0.13)], fa[i % fa.size()] if i % 2 else Color(1, 0.98, 0.94))
	draw_circle(c + Vector2(5, 8), r, Color(0, 0, 0, 0.2))
	for i in 16:
		var a := i * TAU / 16.0 + 0.2
		draw_colored_polygon([c, c + Vector2.from_angle(a) * r, c + Vector2.from_angle(a + TAU / 32.0) * r, c + Vector2.from_angle(a + TAU / 16.0 + 0.01) * r], fa[i % fa.size()])
	draw_circle(c + Vector2(-r * 0.35, -r * 0.4), r * 0.16, Color(1, 1, 1, 0.65))


func _stern(p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(p + Vector2.from_angle(-PI / 2 + i * TAU / 10.0) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)


## Nur für Kontrollbilder (--drehsi=N): springt zu Schritt n, Teil k davon ist geschafft
func jump(n: int, k: float) -> void:
	while si < mini(n, HILFE.size()):
		_next(0.95)
	weg = k
	gedreht = k * TAU * RUNDEN
	breit = k
