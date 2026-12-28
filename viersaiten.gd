extends "res://zielmodul.gd"
## Runde 215: die vier Saiten von der Notenbahn (D, F, J, K, am Handy vier große bunte Felder) auch anderswo: Straßenmusik und Vogelband.
## Ein Modul nimmt sie sich mit nimm(self) und bekommt zupf(saite, an) und aufhoeren(). Solange steht die Figur still (player._playing).

var wer: Node = null
var hell := [0.0, 0.0, 0.0, 0.0]
var war_ego := false


func nimm(m: Node) -> void:
	wer = m
	hell = [0.0, 0.0, 0.0, 0.0]
	if headless:
		return
	if main.overlay_kind != "":
		main.open_overlay("")
	var lp = main.local_player
	war_ego = lp.first_person and not main.mobile
	if war_ego:
		lp.toggle_view()


func lass(m: Node) -> void:
	if wer != m:
		return
	wer = null
	if war_ego and is_instance_valid(main.local_player) and not main.local_player.first_person:
		main.local_player.toggle_view()
	war_ego = false


func _process(delta: float) -> void:
	for i in 4:
		hell[i] = maxf(0.0, hell[i] - delta * 5.0)


func _input(e: InputEvent) -> void:
	if wer == null or headless or main.overlay_kind != "":
		return
	var b: Node = fk.bandheld
	if e is InputEventKey:
		var c: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if c >= KEY_F1 and c <= KEY_F12:
			return
		if e.echo:
			pass
		elif b.TASTE.has(c):
			_druck(b.TASTE[c], e.pressed)
		elif e.pressed and c in [KEY_E, KEY_ESCAPE]:
			wer.aufhoeren()
	elif e is InputEventJoypadButton:
		if b.PAD.has(e.button_index):
			_druck(b.PAD[e.button_index], e.pressed)
		elif e.pressed and e.button_index in [JOY_BUTTON_START, JOY_BUTTON_BACK]:
			wer.aufhoeren()
	else:
		return
	get_viewport().set_input_as_handled()


func _druck(s: int, an: bool) -> void:
	if an:
		hell[s] = 1.0
	wer.zupf(s, an)


## Die vier Tasten unten in der Anzeige von wer (nur am PC, am Handy malt touch.gd die Felder)
func malen(c: Control, m: Vector2) -> void:
	if main.mobile:
		return
	var bahn = fk.bandheld.BAHN
	for i in 4:
		var r := Rect2(m.x + (i - 2) * 76.0 + 6.0, m.y, 64.0, 58.0)
		c.draw_style_box(main.guistil.taste_sb(), r)
		c.draw_rect(Rect2(r.position + Vector2(8, 44), Vector2(48, 7)), bahn.FARBEN[i])
		if hell[i] > 0.0:
			c.draw_rect(r.grow(-3.0), Color(bahn.FARBEN[i], 0.7 * hell[i]))
		var t: String = bahn.TASTEN[i]
		var b: float = main.font_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		c.draw_string(main.font_bold, r.position + Vector2(32.0 - b * 0.5, 36.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.18, 0.11, 0.05))


func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	nimm(self)
	if lp._playing():
		f.append("viersaiten: die Figur läuft beim Spielen weg")
	lass(fk)
	if wer != self:
		f.append("viersaiten: ein anderer lässt los")
	lass(self)
	if wer != null:
		f.append("viersaiten: lässt nicht los")
	return f
