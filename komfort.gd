extends Node
## Update 70: Komfort. Farbblind-Filter, Vorlesen (Text-to-Speech), Kamera-Zoom mit dem Mausrad, Tastenhilfe (F1),
## Speicher-Anzeige, Controller: Menues mit dem Steuerkreuz bedienen und Vibration.

var main: Node
var headless := false

const FARB := ["Aus", "Rot-Grün (Deuteranopie)", "Rot-Grün (Protanopie)", "Blau-Gelb (Tritanopie)", "Hoher Kontrast"]
const ZOOM_MIN := 2.5
const ZOOM_MAX := 9.0
const FILTER_SHADER := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform int modus = 0;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	if (modus == 4) {
		c = clamp((c - 0.5) * 1.35 + 0.5, 0.0, 1.0);
		float l = dot(c, vec3(0.3, 0.59, 0.11));
		c = mix(vec3(l), c, 1.25);
	} else {
		// Daltonisieren: Farbverlust simulieren, den Fehler in sichtbare Kanaele schieben
		vec3 lms = mat3(vec3(17.8824, 3.45565, 0.0299566), vec3(43.5161, 27.1554, 0.184309), vec3(4.11935, 3.86714, 1.46709)) * c;
		vec3 s;
		if (modus == 1) s = vec3(lms.x, 0.494207 * lms.x + 1.24827 * lms.z, lms.z);
		else if (modus == 2) s = vec3(2.02344 * lms.y - 2.52581 * lms.z, lms.y, lms.z);
		else s = vec3(lms.x, lms.y, -0.395913 * lms.x + 0.801109 * lms.y);
		vec3 sim = mat3(vec3(0.0809444479, -0.0102485335, -0.000365296938), vec3(-0.130504409, 0.0540193266, -0.00412161469), vec3(0.116721066, -0.113614708, 0.693511405)) * s;
		vec3 err = c - sim;
		c = clamp(c + vec3(0.0, err.r * 0.7 + err.g, err.r * 0.7 + err.b), 0.0, 1.0);
	}
	COLOR = vec4(c, 1.0);
}
"""

var filter_layer: CanvasLayer
var filter_rect: ColorRect
var hilfe: PanelContainer
var hilfe_lbl: Label
var save_lbl: Label
var last_kind := ""
var voice := ""


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func cfg(k: String, d: Variant) -> Variant:
	return main.cfg.get(k, d)


func _process(delta: float) -> void:
	if main == null or headless:
		return
	_filter()
	_hilfe()
	if main.overlay_kind != last_kind:
		last_kind = main.overlay_kind
		if last_kind != "" and not Input.get_connected_joypads().is_empty():
			get_tree().create_timer(0.1).timeout.connect(_fokus)
	var p: Node = main.local_player
	if p and is_instance_valid(p) and p.spring and not p.mob and not p.first_person:
		p.spring.spring_length = minf(lerpf(p.spring.spring_length, float(cfg("zoom", 5.0)), minf(1.0, delta * 10.0)), p.arm_max())
	_lupe(p, delta)


# ---------------------------------------------------------------- Update 88: Zoom mit [C] (wie OptiFine)
## Adrian: "zoom einbauen wie in minecraft optifine mit c". C halten = ranzoomen, Mausrad dabei = staerker/schwaecher.
var lupe := 0.0
var lupe_f := 4.0


func lupe_an() -> bool:
	var fo := get_viewport().gui_get_focus_owner()
	return Input.is_action_pressed("lupe") and main.overlay_kind == "" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not (fo is LineEdit or fo is TextEdit)


func _lupe(p: Node, delta: float) -> void:
	if p == null or not is_instance_valid(p) or p.cam == null or p.mob:
		return
	var alt := lupe
	lupe = move_toward(lupe, 1.0 if lupe_an() else 0.0, delta * 7.0)
	if lupe <= 0.0 and alt <= 0.0:
		return
	var basis := float(main.cfg.fov)
	p.cam.fov = lerpf(basis, basis / lupe_f, ease(lupe, -2.0))
	if p.view_pivot:
		p.view_pivot.visible = p.first_person and lupe < 0.5


# ---------------------------------------------------------------- Farbfilter

func _filter() -> void:
	var m := int(cfg("farb", 0))
	if m == 0:
		if filter_layer:
			filter_layer.visible = false
		return
	if filter_layer == null:
		filter_layer = CanvasLayer.new()
		filter_layer.layer = 120
		main.add_child(filter_layer)
		filter_rect = ColorRect.new()
		filter_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		filter_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = FILTER_SHADER
		var sm := ShaderMaterial.new()
		sm.shader = sh
		filter_rect.material = sm
		filter_layer.add_child(filter_rect)
	filter_layer.visible = true
	(filter_rect.material as ShaderMaterial).set_shader_parameter("modus", m)


# ---------------------------------------------------------------- Tastenhilfe (F1)

func _hilfe() -> void:
	var on: bool = bool(cfg("hilfe", false)) and main.in_game and main.overlay_kind == ""
	if not on:
		if hilfe:
			hilfe.visible = false
		return
	if hilfe == null:
		hilfe = PanelContainer.new()
		hilfe.add_theme_stylebox_override("panel", main.ui_sb("hud", Vector4(24, 24, 24, 24), Vector4(14, 10, 14, 10)))
		hilfe.anchor_top = 1.0
		hilfe.anchor_bottom = 1.0
		hilfe.offset_left = 12
		hilfe.offset_top = -290
		hilfe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hilfe_lbl = Label.new()
		hilfe_lbl.add_theme_font_size_override("font_size", 14)
		hilfe_lbl.add_theme_color_override("font_color", Color(0.95, 0.9, 0.75))
		hilfe.add_child(hilfe_lbl)
		main.ui_root.add_child(hilfe)
	hilfe.visible = true
	if Engine.get_process_frames() % 30 != 0:
		return
	var acts := [["move_forward", "Laufen"], ["jump", "Springen"], ["sprint", "Rennen"], ["chop", "Hacken"], ["interact", "Benutzen"], ["inventory", "Rucksack"],
		["weltkarte", "Karte"], ["lupe", "Zoom"], ["team", "Team"], ["build", "Bauen"], ["view", "Ansicht"]]
	if main.build_mode:
		acts = [["chop", "Bauteil setzen"], ["build", "Bauen beenden"], ["interact", "Benutzen"]]
	var t := "TASTEN  (F1 aus)\n"
	for a in acts:
		t += "%s: %s\n" % [str(main._bind_text(a[0])).split(" / ")[0], a[1]]
	t += "Mausrad: Kamera-Zoom" if not main.build_mode else "Mausrad: Bauteil wählen"
	hilfe_lbl.text = t


func _unhandled_input(event: InputEvent) -> void:
	if main == null or not main.in_game:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1:
		main._set_cfg("hilfe", not bool(cfg("hilfe", false)))
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed and not main.build_mode and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN) and lupe_an():
			lupe_f = clampf(lupe_f * (1.2 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.83), 2.0, 12.0)
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var z: float = float(cfg("zoom", 5.0)) + (-0.5 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.5)
			main.cfg["zoom"] = clampf(z, ZOOM_MIN, ZOOM_MAX)


# ---------------------------------------------------------------- Controller

func _fokus() -> void:
	if main.overlay_body == null:
		return
	var b := _erster_knopf(main.overlay_body)
	if b:
		b.grab_focus()


func _erster_knopf(n: Node) -> Control:
	for c in n.get_children():
		if c is BaseButton and (c as BaseButton).visible and not (c as BaseButton).disabled:
			return c
		var r := _erster_knopf(c)
		if r:
			return r
	return null


## player.gd shake: kurze Vibration am Controller
func rumble(amount: float) -> void:
	if headless or Input.get_connected_joypads().is_empty() or not bool(cfg("shake", true)):
		return
	var s := clampf(amount * 1.5, 0.1, 1.0)
	Input.start_joy_vibration(Input.get_connected_joypads()[0], s * 0.6, s, 0.12 + s * 0.2)


# ---------------------------------------------------------------- Vorlesen, Speichern

## main.notify_local
func vorlesen(text: String) -> void:
	if headless or not bool(cfg("tts", false)):
		return
	if voice == "":
		var v := DisplayServer.tts_get_voices_for_language("de")
		if v.is_empty():
			v = DisplayServer.tts_get_voices_for_language("en")
		if v.is_empty():
			return
		voice = v[0]
	DisplayServer.tts_speak(text, voice, int(clampf(float(main.cfg.vol), 0, 100)), 1.0, 1.1, 0, true)


@rpc("authority", "call_local", "unreliable")
func gespeichert() -> void:
	if headless or main.ui_root == null:
		return
	if save_lbl == null:
		save_lbl = Label.new()
		save_lbl.add_theme_font_size_override("font_size", 16)
		save_lbl.add_theme_color_override("font_color", Color(0.95, 0.9, 0.7))
		save_lbl.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.02))
		save_lbl.add_theme_constant_override("outline_size", 6)
		save_lbl.anchor_left = 1.0
		save_lbl.anchor_right = 1.0
		save_lbl.anchor_top = 1.0
		save_lbl.anchor_bottom = 1.0
		save_lbl.offset_left = -170
		save_lbl.offset_top = -100
		save_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		main.ui_root.add_child(save_lbl)
	save_lbl.text = "Gespeichert ✓"
	save_lbl.modulate.a = 1.0
	var tw := save_lbl.create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(save_lbl, "modulate:a", 0.0, 0.6)


func settings_tab(tabs: TabContainer) -> void:
	var k := VBoxContainer.new()
	k.name = "Komfort"
	k.add_theme_constant_override("separation", 10)
	tabs.add_child(k)
	main._settings_option(k, "Farbfilter (Farbblind)", FARB, int(cfg("farb", 0)), func(i: int): main._set_cfg("farb", i))
	main._settings_check(k, "Meldungen vorlesen", "tts")
	main._settings_check(k, "Tastenhilfe (F1)", "hilfe")
	main._settings_slider(k, "Kamera-Abstand (Mausrad)", "zoom", ZOOM_MIN, ZOOM_MAX, 0.5, " m")
	main._lbl(k, 14, Color(0.8, 0.85, 0.75)).text = "Schrift zu klein? Unter Steuerung \"Menü-Grösse\" hochstellen. Das Spiel speichert alle 30 Sekunden."
