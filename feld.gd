extends "res://zielmodul.gd"
## Runde 215: ein Spiel nimmt sich die ganze Steuerung (Seifenkiste, Malen, Stille Post, Riesen-Kostüm). Solange steht die Figur still (player._playing),
## am Handy zeigt touch.gd nur die Knöpfe, die das Spiel mit finger() liefert. Auf Wunsch mit eigener Kamera.
## Das Spiel hat: knopf(code, gedrückt), raus(), finger(touch) und, wenn es will, maus(weg).

var wer: Node = null
var frei: Node = null          # ein Spiel, in dem man selbst läuft: nur Esc gehört ihm (talspiel.frei)
var kam: Camera3D
var war_ego := false
var weg_: Array = []           # so lange sind Ziel-Karte und Knopfleiste weg, das Spiel braucht den Platz


func _enter_tree() -> void:
	process_priority = 101   # nach hud2.gd


func _process(_delta: float) -> void:
	if wer != null and not headless and main.hud2 and main.hud2.quests:
		weg_ = [main.hud2.quests.kasten, null if main.mobile else main.hud2.leiste, main.hud2.code_lbl].filter(func(c): return c != null)
		for c in weg_:
			c.modulate.a = 0.0
	elif not weg_.is_empty():
		for c in weg_:
			c.modulate.a = 1.0
		weg_ = []


func nimm(m: Node, mit_kamera := false) -> void:
	if wer != m:
		if wer:
			lass(wer)
		wer = m
		if headless:
			return
		if main.overlay_kind != "":
			main.open_overlay("")
		var lp = main.local_player
		war_ego = mit_kamera and lp.first_person   # sonst fehlt die eigene Figur im Bild
		if war_ego:
			lp.toggle_view()
	if mit_kamera and not headless and kam == null:
		kam = Camera3D.new()
		kam.far = 420.0
		main.add_child(kam)
		kam.global_transform = main.local_player.cam.global_transform
		kam.make_current()


func lass(m: Node) -> void:
	if wer != m or wer == null:
		return
	wer = null
	var lp = main.local_player
	if kam:
		kam.queue_free()
		kam = null
		if is_instance_valid(lp):
			lp.cam.make_current()
	if war_ego and is_instance_valid(lp) and not lp.first_person:
		lp.toggle_view()
	war_ego = false


func _input(e: InputEvent) -> void:
	if wer == null and frei != null and not headless and main.overlay_kind == "":
		if e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode == KEY_ESCAPE or e.keycode == KEY_ESCAPE) or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_BACK:
			frei.raus()
			get_viewport().set_input_as_handled()
		return
	if wer == null or headless or main.overlay_kind != "":
		return
	if e is InputEventKey:
		var c: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if c >= KEY_F1 and c <= KEY_F12 or e.echo:
			return
		if c == KEY_ESCAPE:
			if e.pressed:
				wer.raus()
		elif not wer.knopf(c, e.pressed):
			return
	elif e is InputEventJoypadButton:
		if e.button_index in [JOY_BUTTON_START, JOY_BUTTON_BACK]:
			if e.pressed:
				wer.raus()
		elif not wer.knopf({JOY_BUTTON_A: KEY_E, JOY_BUTTON_LEFT_SHOULDER: KEY_A, JOY_BUTTON_RIGHT_SHOULDER: KEY_D, JOY_BUTTON_DPAD_LEFT: KEY_A, JOY_BUTTON_DPAD_RIGHT: KEY_D,
				JOY_BUTTON_X: KEY_1, JOY_BUTTON_Y: KEY_2, JOY_BUTTON_B: KEY_3}.get(e.button_index, 0), e.pressed):
			return
	elif main.mobile or not wer.has_method("maus"):
		return
	elif e is InputEventMouseMotion:
		wer.maus(e.relative)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		wer.knopf(KEY_SPACE, e.pressed)
	else:
		return
	get_viewport().set_input_as_handled()


func selbsttest() -> Array:
	var f := []
	nimm(self)
	if main.local_player._playing():
		f.append("feld: die Figur läuft beim Spielen weg")
	lass(self)
	if wer != null or not main.local_player._playing() and main.steuert():
		f.append("feld: lässt nicht los")
	return f


func knopf(_c: int, _an: bool) -> bool:
	return false


func raus() -> void:
	lass(self)


func finger(_t: Control) -> Array:
	return []
