extends RefCounted
## Update 222 (Adrian: "die Anzeige oben hübscher", gewählt: "Geschnitztes Holz"): Holztafeln mit Seilrand wie bei den Fenstern statt schwarzer Kästen. Nur am PC.

const GROSS := preload("res://ui/hud_rahmen.png")
const SCHMAL := preload("res://ui/hud_rahmen_s.png")


static func rahmen(schmal := false) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = SCHMAL if schmal else GROSS
	s.set_texture_margin_all(16 if schmal else 25)
	s.content_margin_left = 28
	s.content_margin_right = 24
	s.content_margin_top = 18
	s.content_margin_bottom = 18
	return s
