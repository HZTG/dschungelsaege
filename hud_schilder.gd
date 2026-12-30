extends RefCounted
## Update 222 (Adrian: "die Anzeige oben hübscher"): Holzschilder an Seilen und ein angehefteter Zettel statt schwarzer Kästen.
## Nur am PC. Hier stehen Bretter, Seile und der Zettel, gebaut wird die Anzeige in hud2.gd und zielkarte.gd.

const BRETT := preload("res://ui/hud_brett.png")
const SEIL := preload("res://ui/hud_seil.png")
const ZETTEL := preload("res://ui/hud_zettel.png")
const TINTE := Color(0.2, 0.11, 0.04)


static func brett(rand := Vector2(26, 7)) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = BRETT
	s.texture_margin_left = 24
	s.texture_margin_right = 24
	s.texture_margin_top = 14
	s.texture_margin_bottom = 14
	s.content_margin_left = rand.x
	s.content_margin_right = rand.x
	s.content_margin_top = rand.y
	s.content_margin_bottom = rand.y
	return s


static func zettel() -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = ZETTEL
	s.set_texture_margin_all(16)
	s.content_margin_left = 18
	s.content_margin_right = 16
	s.content_margin_top = 18
	s.content_margin_bottom = 14
	return s


static func seil(c: CanvasItem, x: float, von: float, bis: float) -> void:
	c.draw_texture_rect(SEIL, Rect2(x - 4.0, von, 8.0, bis - von), true)


## Nagel mit Kopf, hält Zettel und Brett
static func nagel(c: CanvasItem, p: Vector2) -> void:
	c.draw_circle(p + Vector2(1, 3), 7.0, Color(0, 0, 0, 0.3))
	c.draw_circle(p, 6.5, Color(0.72, 0.18, 0.12))
	c.draw_circle(p - Vector2(1.5, 1.5), 3.0, Color(0.95, 0.45, 0.35))
