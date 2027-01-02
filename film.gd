extends Node
## Kurze Filmszene, wenn im Camp etwas fertig gebaut ist (Adrian: "sowas wie ne Cutscene, dass man mitbekommt, dass man was baut").
## Schwarze Balken, die Kamera fährt um das Gebäude, am Ende kommt das Schild mit Name und Sternen. Unter 7 Sekunden,
## jede Taste überspringt, Einstellungen -> Steuerung -> "Kurze Filme beim Bauen" schaltet es ganz aus. Läuft bei jedem Spieler für sich.

var main: Node
var an := false
var t := 0.0
var dauer := DAUER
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
var titel_ab := TITEL_AB
var fahrt: Callable         # Update 158: eigene Kamerafahrt (Sekunden) -> [Ort, Blickpunkt]; ohne sie der Bogen ums Gebäude
var worte: Label            # Untertitel im unteren Balken
var hinweis: Control        # das Brett zum Halten
var halten: RefCounted
const DAUER := 6.4
const TITEL_AB := 4.1
const BOGEN := 0.95
const VIELE := 300             # mehr Stücke sind Gras und Blumen


func kann() -> bool:
	var lp = main.local_player
	return not main.baustellen.headless and bool(main.cfg.get("filme", true)) and not an and lp != null and is_instance_valid(lp) and lp.cam != null and lp.cam.current \
			and main.overlay_kind == "" and not main.anfang.aktiv() and not main.build_mode and not main.ausbau.schaut_gerade() and not main.schmiede2.aktiv() and not main.funktionen.im_lied()


func starten(box: AABB, vorn: Vector3, titel: String, unter: String, tick: Callable, ende: Callable) -> void:
	dauer = DAUER
	titel_ab = TITEL_AB
	fahrt = Callable()
	mitte = box.get_center()
	mitte.y = box.position.y + box.size.y * 0.45
	var gr := maxf(maxf(box.size.x, box.size.z) * 0.62, box.size.y)
	weit = clampf(gr * 1.25 + 4.5, 7.0, 26.0)
	hoch = clampf(gr * 0.55 + 2.0, 3.0, 12.0)
	w0 = _bester_winkel(vorn)
	_los(titel, unter, tick, ende)


## Update 158: freie Szene mit eigener Kamerafahrt (Anfang, Opas Axt, erste Kettensäge). titel "" = kein Schild
func szene(sek: float, weg: Callable, titel: String, unter: String, ab: float, tick: Callable, ende: Callable) -> void:
	dauer = sek
	titel_ab = ab
	fahrt = weg
	_los(titel, unter, tick, ende)


## Untertitel (nur solange eine Szene läuft)
func sagen(txt: String) -> void:
	if worte and worte.text != txt:
		worte.text = txt


func _los(titel: String, unter: String, tick: Callable, ende: Callable) -> void:
	if schicht:  # läuft schon ein Film, blieben sonst sein Schild und seine Balken für immer stehen
		schicht.queue_free()
	an = true
	t = 0.0
	takt = tick
	schluss = ende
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


## Seite, von der die ganze Fahrt über nichts im Weg steht (sonst höher hinauf). Ist keine ganz frei, die mit dem wenigsten davor
func _bester_winkel(vorn: Vector3) -> float:
	var a := atan2(vorn.x, vorn.z)
	var best := a
	var best_n := INF
	var best_hoch := hoch
	var start := hoch
	for h in [hoch, hoch * 1.7]:
		hoch = h
		for ab in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
			var n := absf(ab) * 2.0 + (1.0 if h > start else 0.0)   # am liebsten von vorn: ein Pfosten im Bild ist besser als die Rückwand
			for f in [-0.5, 0.0, 0.5]:
				n += _davor(_ort(a + ab + f * BOGEN))
			if n < best_n:
				best_n = n
				best = a + ab
				best_hoch = h
	hoch = best_hoch
	return best


## So viel steht zwischen der Kamera und dem Gebäude. Dächer haben oft keinen Körper, darum zählt auch, was man nur sieht (Update 225)
func _davor(p: Vector3) -> int:
	var naeher := mitte + (p - mitte) * 0.45  # was am Gebäude selbst liegt, zählt nicht
	var welt: World3D = main.get_viewport().world_3d
	var n := 10 if main._tree_near(p, 1.0) or not welt.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, naeher, 1)).is_empty() else 0
	var von := mitte + (p - mitte) * 1.12
	for id in RenderingServer.instances_cull_ray(von, naeher, welt.scenario):
		var m = instance_from_id(id)
		if m is MeshInstance3D and m.mesh and m.is_visible_in_tree():
			var gr: Vector3 = (m.global_transform * m.get_aabb()).size
			n += int(gr.y > 0.6 and maxf(gr.x, gr.z) < 16.0)   # ohne Boden, Wege und was über das halbe Dorf reicht
		elif m is MultiMeshInstance3D and m.multimesh and m.multimesh.mesh and m.multimesh.instance_count <= VIELE and m.is_visible_in_tree():   # Tore und Gerüste
			var b: AABB = m.multimesh.mesh.get_aabb()
			if b.size.y < 0.6:
				continue
			for i in m.multimesh.instance_count:
				var zu: Transform3D = (m.global_transform * m.multimesh.get_instance_transform(i)).affine_inverse()
				if b.intersects_segment(zu * von, zu * naeher):
					n += 1
					break
	return n


func _ort(w: float) -> Vector3:
	return mitte + Vector3(sin(w) * weit, hoch, cos(w) * weit)


func _kamera() -> void:
	if fahrt.is_valid():
		var o: Array = fahrt.call(t)
		kam.look_at_from_position(o[0], o[1])
		return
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
	if fahrt.is_valid():
		var hell := smoothstep(0.3, 0.8, t) * (1.0 - smoothstep(dauer - 0.6, dauer - 0.2, t))
		worte.add_theme_font_size_override("font_size", maxi(18, int(h * 0.036)))
		worte.position = Vector2(0, h * 0.895)
		worte.size = Vector2(schicht.get_viewport().get_visible_rect().size.x, h * 0.105)
		worte.modulate.a = hell
	hinweis.gr = maxi(14, int(h * 0.022))
	hinweis.setze(halten.anteil())
	hinweis.size = hinweis.custom_minimum_size
	hinweis.position = Vector2(schicht.get_viewport().get_visible_rect().size.x - hinweis.size.x - h * 0.03 + main.ui_root.offset_right, (h * 0.105 - hinweis.size.y) * 0.5)
	hinweis.modulate.a = smoothstep(0.3, 0.8, t) * (1.0 - smoothstep(dauer - 0.6, dauer - 0.2, t))
	if halten.anteil() >= 1.0:
		beenden()
		return
	karte.visible = t > titel_ab and karte.has_meta("titel")
	if karte.visible:
		var br: Vector2 = schicht.get_viewport().get_visible_rect().size
		var s := h / 720.0
		karte.reset_size()
		karte.pivot_offset = karte.size * 0.5
		var auf := clampf((t - titel_ab) / 0.35, 0.0, 1.0)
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
	worte = null
	main.ui_root.visible = true
	var lp = main.local_player
	if lp and is_instance_valid(lp) and lp.cam:
		lp.cam.visible = true
		lp.cam.current = true
	else:  # die Welt ist schon weg: nicht auf dem letzten Bild stehen bleiben
		kam.clear_current()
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
	if titel != "":
		karte.set_meta("titel", true)
	schicht.add_child(karte)
	worte = _zeile(HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.93, 0.72))
	hinweis = main.tor.neues_brett("Halten: überspringen" if main.mobile else "[Leertaste] halten: überspringen", 16)
	hinweis.modulate.a = 0.0
	schicht.add_child(hinweis)
	halten = main.tor.Halten.new()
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


func _zeile(wo: HorizontalAlignment, farbe: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = wo
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", main.font_bold)
	l.add_theme_color_override("font_color", farbe)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.modulate.a = 0.0
	schicht.add_child(l)
	return l


## Überspringen: Leertaste oder Esc halten, am Handy den Finger (lesetor.gd). Ein kurzer Druck tut nichts, auch im Spiel dahinter nicht
func _input(event: InputEvent) -> void:
	if not an:
		return
	if event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
		return
	halten.druck(event, main.mobile)
	if not event.is_pressed() or not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch):
		return
	get_viewport().set_input_as_handled()
