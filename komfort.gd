extends Node
## Update 70: Komfort. Farbblind-Filter, Vorlesen (Text-to-Speech), Kamera-Zoom mit dem Mausrad, Tastenhilfe (F3), F1 = Anzeigen aus,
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
var ruckel: Node               # Update 158: Ruckel-Messung (F9)
var handytest: Node            # Runde 202: probiert selbst durch, was am Handy bremst
var haenger: Node              # Update 168: wo ein neuer Spieler hängen bleibt (nur auf diesem Gerät)
var hund: Node                 # Update 195: schreibt auf, was los war, wenn das Spiel stehen bleibt
var last_kind := ""
var voice := ""
var stimme_in := 0             # Sprache der Stimme


func _ready() -> void:
	process_priority = 50  # nach allen, die Hände oder Anzeigen einblenden
	headless = DisplayServer.get_name() == "headless"
	ruckel = preload("res://ruckel.gd").new()
	ruckel.name = "Ruckel"
	ruckel.main = main
	add_child(ruckel)
	handytest = preload("res://handytest.gd").new()
	handytest.name = "Handytest"
	handytest.main = main
	add_child(handytest)
	haenger = preload("res://haenger.gd").new()
	haenger.name = "Haenger"
	haenger.main = main
	add_child(haenger)
	hund = preload("res://wachhund.gd").new()
	hund.name = "Wachhund"
	hund.main = main
	add_child(hund)


## Handy: Manche Grafikkarten ziehen riesige Flächen durchs Bild. Dann hilft die ältere Art zu zeichnen (OpenGL statt Vulkan).
## Godot liest die Datei beim Start (project.godot, project_settings_override), darum gibt es das erst ab der Handy-Datei 194.
func zeichnen() -> void:
	if main.mobile and cfg("einfach", false):
		var f := FileAccess.open("user://grafik.cfg", FileAccess.WRITE)
		if f:
			f.store_string("[rendering]\nrenderer/rendering_method=\"gl_compatibility\"\nrenderer/rendering_method.mobile=\"gl_compatibility\"\n")
	elif main.mobile:
		var f := FileAccess.open("user://grafik.cfg", FileAccess.WRITE)
		if f:
			f.store_string(main.HANDYFORMEN.VORGABE)
	elif DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty():
		main.BILDSCHIRM.vorab(bool(main.cfg.vollbild), main.cfg.fenster)


func cfg(k: String, d: Variant) -> Variant:
	return main.cfg.get(k, d)


func _process(delta: float) -> void:
	if main == null or headless:
		return
	_filter()
	_hilfe()
	_hud_weg()
	if main.overlay_kind != last_kind:
		last_kind = main.overlay_kind
		if last_kind != "" and not Input.get_connected_joypads().is_empty():
			get_tree().create_timer(0.1).timeout.connect(_fokus)
	var p: Node = main.local_player
	if not main.mobile and p and is_instance_valid(p):
		p.weich()
	if p and is_instance_valid(p) and p.spring and not p.mob and not p.first_person:
		p.spring.spring_length = p.arm_laenge(float(cfg("zoom", 5.0)) * p.zoom_k(), delta)
	_lupe(p, delta)


# ---------------------------------------------------------------- Alle Anzeigen aus (F1, wie in Minecraft)
var hud_aus := false
var hud_versteckt := false
var hud_info: CanvasLayer


func _hud_schalten() -> void:
	hud_aus = not hud_aus
	main.interact.um_key = ["neu"]  # goldenen Umriss gleich mit aus- oder einschalten
	if is_instance_valid(hud_info):
		hud_info.queue_free()
	if not hud_aus:
		return
	hud_info = CanvasLayer.new()  # damit niemand ratlos vor dem leeren Bild steht
	main.add_child(hud_info)
	var l := Label.new()
	l.text = "%s zeigt wieder alles an" % str(main._bind_text("hud_weg")).split(" / ")[0]
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -70
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	hud_info.add_child(l)
	var tw := hud_info.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(hud_info.queue_free)


## Fenster und Menüs bleiben bedienbar: sobald eines offen ist, sind die Anzeigen da
func _hud_weg() -> void:
	var weg: bool = hud_aus and main.in_game and main.overlay_kind == "" and main.steuert()
	if weg:
		main.ui_root.visible = false
	elif hud_versteckt and not main.film.an:
		main.ui_root.visible = true
	var lp = main.local_player
	if lp and is_instance_valid(lp) and lp.view_pivot:
		if main.hud2 and main.hud2.kreuz:
			main.hud2.kreuz.visible = not lp.mob and main.overlay_kind == ""  # sonst steht es mitten im Buch
		if weg or hud_versteckt:  # auch die Hände
			lp.view_pivot.visible = lp.first_person and not weg
			if main.haende.rig and weg:
				main.haende.rig.visible = false
	hud_versteckt = weg


# ---------------------------------------------------------------- Update 88: Zoom mit [C] (wie OptiFine)
## Adrian: "zoom einbauen wie in minecraft optifine mit c". C halten = ranzoomen, Mausrad dabei = staerker/schwaecher.
var lupe := 0.0
var lupe_f := 4.0


func lupe_an() -> bool:
	var fo := get_viewport().gui_get_focus_owner()
	return Input.is_action_pressed("lupe") and main.overlay_kind == "" and main.steuert() and not (fo is LineEdit or fo is TextEdit)


func _lupe(p: Node, delta: float) -> void:
	if p == null or not is_instance_valid(p) or p.cam == null or p.mob:
		return
	var alt := lupe
	lupe = move_toward(lupe, 1.0 if lupe_an() else 0.0, delta * 7.0)
	if lupe <= 0.0 and alt <= 0.0:
		return
	var basis: float = p.sichtfeld()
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


# ---------------------------------------------------------------- Tastenhilfe (F3)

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
		hilfe.offset_top = -385  # über den Symbolen unten links
		hilfe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hilfe_lbl = Label.new()
		hilfe_lbl.add_theme_font_size_override("font_size", 14)
		hilfe_lbl.add_theme_color_override("font_color", Color(0.95, 0.9, 0.75))
		hilfe.add_child(hilfe_lbl)
		main.ui_root.add_child(hilfe)
	hilfe.visible = true
	if Engine.get_process_frames() % 30 != 0:
		return
	var acts := [["move_forward", "Laufen"], ["jump", "Springen"], ["sprint", "Rennen"], ["schleichen", "Schleichen (halten)"], ["chop", "Hacken"], ["interact", "Benutzen"], ["inventory", "Rucksack"],
		["weltkarte", "Karte"], ["lupe", "Zoom"], ["team", "Team"], ["build", "Bauen"], ["view", "Ansicht"], ["hud_weg", "Anzeigen aus"], ["vollbild", "Vollbild"]]
	if main.build_mode:
		acts = [["chop", "Bauteil setzen"], ["build", "Bauen beenden"], ["interact", "Benutzen"]]
	var t := "TASTEN  (F3 aus)\n"
	for a in acts:
		t += "%s: %s\n" % [str(main._bind_text(a[0])).split(" / ")[0], a[1]]
	t += "Mausrad: Kamerazoom" if not main.build_mode else "Mausrad: Bauteil wählen"
	hilfe_lbl.text = t


func _unhandled_input(event: InputEvent) -> void:
	if main == null or not main.in_game:
		return
	if event.is_action_pressed("hud_weg"):
		_hud_schalten()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		main._set_cfg("hilfe", not bool(cfg("hilfe", false)))
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed and not main.build_mode and main.steuert():
		if (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN) and lupe_an():
			lupe_f = clampf(lupe_f * (1.2 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.83), 2.0, 12.0)
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if main.local_player and main.local_player.first_person:
				main.hotbar.rad(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
				return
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
	text = main.tr(text)
	if voice == "" or stimme_in != int(main.cfg.sprache):
		stimme_in = int(main.cfg.sprache)
		var v := DisplayServer.tts_get_voices_for_language("en" if stimme_in == 1 else "de")
		if v.is_empty():
			v = DisplayServer.tts_get_voices_for_language("en")
		if v.is_empty():
			return
		voice = v[0]
	DisplayServer.tts_speak(main.SPRACHE.verdecken(text), voice, int(clampf(float(main.cfg.vol), 0, 100)), 1.0, 1.1, 0, true)


@rpc("authority", "call_local", "unreliable")
func gespeichert() -> void:
	if headless or main.ui_root == null or main.overlay_kind != "":   # ein Fenster ist offen: die Schrift läge halb darunter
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
	var mk: Control = main.minikarte.karte if main.minikarte else null
	save_lbl.offset_top = mk.offset_top - 34.0 if mk and mk.visible else -100.0  # über der Minikarte
	if main.mobile:  # unten rechts liegt der Axt-Knopf: links unter den Joystick
		save_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		save_lbl.offset_left = 18.0
		save_lbl.offset_top = -62.0
	save_lbl.text = "Gespeichert ✓"
	save_lbl.modulate.a = 1.0
	var tw := save_lbl.create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(save_lbl, "modulate:a", 0.0, 0.6)


func settings_tab(k: Node) -> void:
	hund.settings(k)  # ganz oben, sonst findet es keiner
	main._settings_option(k, "Farben für Farbenblinde", FARB, int(cfg("farb", 0)), func(i: int): main._set_cfg("farb", i))
	main._settings_check(k, "Kamera wackelt (Hacken, Beben, Donner)", "shake")
	main._settings_check(k, "Weniger Blitze und Flackern", "sanft")
	main._settings_check(k, "Kurze Filme beim Bauen", "filme")
	main._settings_check(k, "Verrückte Tage (Mondtag, Riesenköpfe, Stummfilm, Musical)", "tage")
	if main.mobile:
		main._settings_check(k, "Kurze Runden mit Baumziel", "runden")
	main._settings_check(k, "Meldungen vorlesen", "tts")
	main._settings_check(k, "Für Streamer: Codes und Namen verdecken", "streamer")
	if not main.mobile:
		main._settings_check(k, "Tastenhilfe zeigen (F3)", "hilfe")
	if main.in_game:
		var was := ["Ruckelmessung starten", "Ruckelmessung beenden"] if main.mobile else ["Ruckelmessung starten (F9)", "Ruckelmessung beenden (F9)"]
		main._btn(k, was[1] if ruckel.an else was[0], true, func():
			ruckel.schalten(not ruckel.an)
			main.open_overlay(""))
	main.guistil.absatz(k, "Schrift zu klein? Unter [b]Anzeige[/b] kannst du alles größer machen.")
	haenger.settings(main.guistil.blatt(main.overlay_body) if main.mobile else k)
