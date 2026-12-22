extends Node
## Kurze Filmszene, wenn im Camp etwas fertig gebaut ist (Adrian: "sowas wie ne Cutscene, dass man mitbekommt, dass man was baut").
## Schwarze Balken, die Kamera fährt um das Gebäude, am Ende kommt das Schild mit Name und Sternen. Unter 7 Sekunden,
## jede Taste überspringt, Einstellungen -> Steuerung -> "Kurze Filme beim Bauen" schaltet es ganz aus. Läuft bei jedem Spieler für sich.

var main: Node
var an := false
var t := 0.0
var dauer := 6.4
var takt: Callable          # bekommt jede Bildzeit (Sekunden seit Anfang)
var schluss: Callable
var kam: Camera3D
var mitte := Vector3.ZERO
var weit := 10.0
var hoch := 5.0
var w0 := 0.0
var schicht: CanvasLayer
var balken: Array = []
var karte: PanelContainer
const TITEL_AB := 4.1
const BOGEN := 0.95


func kann() -> bool:
	var lp = main.local_player
	return not main.baustellen.headless and bool(main.cfg.get("filme", true)) and not an and lp != null and is_instance_valid(lp) and lp.cam != null and lp.cam.current \
			and main.overlay_kind == "" and not main.build_mode and not main.ausbau.schaut_gerade() and not main.schmiede2.aktiv()


func starten(box: AABB, vorn: Vector3, titel: String, unter: String, tick: Callable, ende: Callable) -> void:
	an = true
	t = 0.0
	takt = tick
	schluss = ende
	mitte = box.get_center()
	mitte.y = box.position.y + box.size.y * 0.45
	var gr := maxf(maxf(box.size.x, box.size.z) * 0.62, box.size.y)
	weit = clampf(gr * 1.25 + 4.5, 7.0, 26.0)
	hoch = clampf(gr * 0.55 + 2.0, 3.0, 12.0)
	w0 = _bester_winkel(vorn)
	if kam == null:
		kam = Camera3D.new()
		kam.far = 400.0
		kam.fov = 52.0
		main.add_child(kam)
	var lp = main.local_player
	lp.velocity = Vector3.ZERO
	lp.cam.visible = false
	if main.upgf:
		main.upgf.pause(true)
	main.ui_root.visible = false
	_oberflaeche(titel, unter)
	_kamera()
	kam.current = true


## Seite, von der die ganze Fahrt über nichts im Weg steht (sonst höher hinauf)
func _bester_winkel(vorn: Vector3) -> float:
	var a := atan2(vorn.x, vorn.z)
	var raum: PhysicsDirectSpaceState3D = main.get_viewport().world_3d.direct_space_state
	for h in [hoch, hoch * 1.7]:
		hoch = h
		for ab in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
			var frei := true
			for f in [-0.5, 0.0, 0.5]:
				var p := _ort(a + ab + f * BOGEN)
				var naeher := mitte + (p - mitte) * 0.45  # was am Gebäude selbst liegt, zählt nicht
				if main._tree_near(p, 1.0) or not raum.intersect_ray(PhysicsRayQueryParameters3D.create(p, naeher, 1)).is_empty():
					frei = false
					break
			if frei:
				return a + ab
	return a


func _ort(w: float) -> Vector3:
	return mitte + Vector3(sin(w) * weit, hoch, cos(w) * weit)


func _kamera() -> void:
	var f := smoothstep(0.0, 1.0, t / dauer)
	var p := _ort(w0 + (f - 0.5) * BOGEN)
	p = mitte + (p - mitte) * lerpf(1.12, 0.92, f)
	kam.look_at_from_position(p, mitte)


func _process(delta: float) -> void:
	if not an:
		return
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		beenden()
		return
	t += delta
	takt.call(t)
	_kamera()
	var h: float = schicht.get_viewport().get_visible_rect().size.y
	var b := h * 0.105 * smoothstep(0.0, 0.45, t) * (1.0 - smoothstep(dauer - 0.35, dauer, t))
	balken[0].size.y = b
	balken[1].position.y = h - b
	balken[1].size.y = b
	karte.visible = t > TITEL_AB
	if karte.visible:
		var br: Vector2 = schicht.get_viewport().get_visible_rect().size
		var s := h / 720.0
		karte.reset_size()
		karte.pivot_offset = karte.size * 0.5
		var auf := clampf((t - TITEL_AB) / 0.35, 0.0, 1.0)
		karte.scale = Vector2.ONE * s * (1.0 + 0.25 * sin(auf * PI)) * maxf(auf, 0.05)
		karte.position = Vector2(br.x * 0.5, br.y * 0.76) - karte.size * 0.5
	if t >= dauer:
		beenden()


func beenden() -> void:
	if not an:
		return
	an = false
	schicht.queue_free()
	schicht = null
	main.ui_root.visible = true
	var lp = main.local_player
	if lp and is_instance_valid(lp) and lp.cam:
		lp.cam.visible = true
		lp.cam.current = true
	if main.upgf:
		main.upgf.pause(false)
	schluss.call()


func _oberflaeche(titel: String, unter: String) -> void:
	schicht = CanvasLayer.new()
	schicht.layer = 90
	add_child(schicht)
	balken = []
	for i in 2:
		var c := ColorRect.new()
		c.color = Color(0.03, 0.02, 0.02)
		c.set_anchors_preset(Control.PRESET_TOP_WIDE)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		schicht.add_child(c)
		balken.append(c)
	karte = PanelContainer.new()
	karte.add_theme_stylebox_override("panel", main.guistil.brett())
	karte.visible = false
	schicht.add_child(karte)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	karte.add_child(v)
	for z in [[titel, 40, Color(1.0, 0.9, 0.62)], [unter, 22, Color(0.98, 0.95, 0.88)]]:
		if z[0] == "":
			continue
		var l := Label.new()
		l.text = z[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", main.font_bold)
		l.add_theme_font_size_override("font_size", z[1])
		l.add_theme_color_override("font_color", z[2])
		l.add_theme_color_override("font_outline_color", Color(0.14, 0.08, 0.04))
		l.add_theme_constant_override("outline_size", 8)
		v.add_child(l)


## Überspringen: jede Taste, jeder Klick
func _input(event: InputEvent) -> void:
	if not an:
		return
	if event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
		return
	if not event.is_pressed() or event.is_echo() or not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch):
		return
	get_viewport().set_input_as_handled()
	if t > 0.5:  # der Klick, mit dem man gerade noch gehämmert hat, zählt nicht
		beenden()
