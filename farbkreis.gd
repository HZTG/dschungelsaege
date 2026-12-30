extends Control
## Runde 222: stufenloser Farbkreis für "Mein Look": außen kräftig, innen blass. Dazu gehört ein Regler für hell und dunkel (lookfenster.gd).

signal gewaehlt(fertig: bool)     # false = noch am Ziehen

const GR := 168.0
static var _bild: ImageTexture

var farbton := 0.0
var satt := 1.0
var hell := 1.0
var zieht := false


static func neu(c: Color) -> Control:
	var k: Control = load("res://farbkreis.gd").new()
	k.farbton = c.h
	k.satt = c.s
	k.hell = maxf(0.05, c.v)
	k.custom_minimum_size = Vector2.ONE * GR
	k.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return k


func farbe() -> Color:
	return Color.from_hsv(farbton, satt, hell)


func _draw() -> void:
	if _bild == null:
		var n := 128
		var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var v := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
				if v.length() <= 1.0:
					im.set_pixel(x, y, Color.from_hsv(fposmod(v.angle() / TAU, 1.0), v.length(), 1.0))
		_bild = ImageTexture.create_from_image(im)
	var m := size / 2.0
	draw_circle(m, GR / 2.0, Color(0.16, 0.09, 0.04), true, -1.0, true)
	draw_texture_rect(_bild, Rect2(m - Vector2.ONE * (GR / 2.0 - 5.0), Vector2.ONE * (GR - 10.0)), false, Color(hell, hell, hell))
	draw_arc(m, GR / 2.0 - 4.0, 0.0, TAU, 64, Color(0.75, 0.55, 0.22), 3.0, true)
	var p := m + Vector2.from_angle(farbton * TAU) * satt * (GR / 2.0 - 7.0)
	draw_circle(p, 10.0, Color.WHITE, true, -1.0, true)
	draw_circle(p, 7.5, farbe(), true, -1.0, true)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		zieht = e.pressed
		if e.pressed:
			_nimm(e.position)
		else:
			gewaehlt.emit(true)
		accept_event()
	elif e is InputEventMouseMotion and zieht:
		_nimm(e.position)
		accept_event()


func _nimm(p: Vector2) -> void:
	var v := (p - size / 2.0) / (GR / 2.0 - 7.0)
	farbton = fposmod(v.angle() / TAU, 1.0)
	satt = minf(1.0, v.length())
	queue_redraw()
	gewaehlt.emit(false)
