extends Node
## Update 65 Menues mit Gefuehl: jede Station eigener Fenster-Ton, drehende 3D-Vorschau (Schmiede, Figur im Pausenmenue),
## Teures gedrueckt halten, Knoepfe klacken, Konfetti beim Kaufen, neue Sachen huepfen in der Leiste, Axt als Mauszeiger,
## Ladebild mit Tipp beim Start. main.gd legt den Knoten als "Menues" an und ruft die Haken auf.

var main: Node
var headless := false

const LADESZENE := preload("res://ladeszene.gd")
const HOLD_S := 0.6
## Fenster-Ton je Station (leichte Einfaerbung des Holzrahmens)
const STIL := {
	"schmiede": Color(1.0, 0.86, 0.78), "teich": Color(0.82, 0.93, 1.0), "altar": Color(0.9, 0.92, 0.95),
	"tierhaus": Color(1.0, 0.95, 0.82), "sterne": Color(0.78, 0.82, 1.0), "opa": Color(1.0, 0.9, 0.78), "geheim": Color(0.88, 1.0, 0.86),
	"erfinder": Color(0.86, 0.95, 1.0), "fabrik": Color(0.92, 0.92, 0.92), "aexte": Color(1.0, 0.88, 0.8), "rucksack": Color(0.95, 1.0, 0.88),
	"denkmal": Color(1.0, 0.95, 0.8), "einstellungen": Color(0.92, 0.95, 1.0),
}
const LADE_TIPPS := [
	"Ein Baum fällt in die Richtung, in die du schaust. Pass auf deine Freunde auf!",
	"Triff die weiche Stelle in der Rinde. Das macht dreifachen Schaden.",
	"Opa Ewald am Lagerfeuer kennt die ganze Dschungelsage.",
	"Dein Begleiter leuchtet nachts wie eine kleine Laterne.",
	"Unterm Geschenkebaum liegt jeden Tag ein Tagesgeschenk.",
	"Bananen schützen vor Affen. Melonen machen stark.",
	"Jede Axt an der Axtwand gibt dem Team +1 % Schaden.",
	"Ganz am Ende vom Waldweg wartet der Mega-Baum. Die Laternen zeigen den Weg.",
	"Bleib im Schwung: Je länger du hackst, desto wilder wird die Waldmusik.",
	"Triff genau im Takt, dann klingt der ganze Baum. Jedes Holz klingt anders.",
]



func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	if headless:
		return
	_axt_cursor()


# ---------------------------------------------------------------- Mauszeiger

## Update 88 (Adrian: "cursor als axt ist doof ... wie in minecraft dungeons nur duenner"):
## knackiger Pixel-Pfeil, cremefarben mit 1 px dunklem Rand und weichem Schatten
const ZEIGER := [Vector2(0, 0), Vector2(0, 17), Vector2(4.2, 13.2), Vector2(7, 19.5), Vector2(9.6, 18.4), Vector2(6.8, 12.2), Vector2(12.4, 12.2)]


func _axt_cursor() -> void:
	var n := 26
	var drin := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < n and y < n and Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5) - Vector2(1, 1), ZEIGER)
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			if drin.call(x, y):
				var rand: bool = not (drin.call(x - 1, y) and drin.call(x + 1, y) and drin.call(x, y - 1) and drin.call(x, y + 1))
				img.set_pixel(x, y, Color(0.16, 0.09, 0.05) if rand else Color(1.0, 0.96, 0.86).lerp(Color(0.98, 0.8, 0.45), float(y) / n))
			elif drin.call(x - 1, y - 1) or drin.call(x - 2, y - 2):
				img.set_pixel(x, y, Color(0, 0, 0, 0.3))
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(img), Input.CURSOR_ARROW, Vector2(1, 1))


# ---------------------------------------------------------------- Fenster

## ui_seele.appear ruft das bei jedem neuen Fenster auf
func stil(kind: String) -> void:
	if main.overlay and not main.guistil:  # im Holz-Stil sehen alle Fenster gleich aus
		main.overlay.self_modulate = STIL.get(kind, Color.WHITE)


## Klack beim Druecken (leise, damit es nicht nervt)
func klack() -> void:
	main.play_sfx("klack", null, -16.0, randf_range(1.25, 1.4))


## Teurer Kauf: Knopf muss kurz gedrueckt gehalten werden (fuellt sich), damit man nicht aus Versehen alles ausgibt
func hold(b: Button, cb: Callable) -> void:
	var bar := ColorRect.new()
	bar.color = Color(1, 0.85, 0.3, 0.45)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = Vector2(0, 0)
	b.add_child(bar)
	var state := {"tw": null}
	b.button_down.connect(func():
		bar.size = Vector2(0, b.size.y)
		var tw := b.create_tween()
		state.tw = tw
		tw.tween_property(bar, "size:x", b.size.x, HOLD_S)
		tw.tween_callback(func():
			bar.size.x = 0.0
			cb.call()))
	b.button_up.connect(func():
		if state.tw and state.tw.is_valid() and state.tw.is_running():
			state.tw.kill()
			main.notify_local("Gedrückt halten zum Kaufen (teuer!)")
		bar.size.x = 0.0)


## Kauf geklappt: Konfetti aus der Maus
func konfetti() -> void:
	if headless or main.overlay_layer == null or not main.overlay_layer.visible:
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = 40
	p.lifetime = 1.2
	p.explosiveness = 0.95
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 220.0
	p.initial_velocity_max = 420.0
	p.gravity = Vector2(0, 700)
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 7.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.85, 0.3))
	g.set_color(1, Color(1, 0.4, 0.6))
	g.add_point(0.5, Color(0.4, 0.8, 1.0))
	p.color_initial_ramp = g
	p.position = main.get_viewport().get_mouse_position()
	main.overlay_layer.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


# ---------------------------------------------------------------- 3D-Vorschau

## Kleines Fenster mit eigener Welt, in dem ein Modell sich langsam dreht
func preview(parent: Node, root: Node3D, px: Vector2, cam_dist: float, cam_h: float, look_h: float) -> SubViewportContainer:
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = px
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(svc)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_2X
	svc.add_child(sv)
	var spin := Node3D.new()
	sv.add_child(spin)
	spin.add_child(root)
	var cam := Camera3D.new()
	cam.position = Vector3(0, cam_h, cam_dist)
	cam.fov = 40.0
	sv.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, look_h, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.2
	sv.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.72, 0.65)
	e.ambient_light_energy = 0.8
	env.environment = e
	sv.add_child(env)
	var tw := spin.create_tween().set_loops()
	tw.tween_property(spin, "rotation:y", TAU, 6.0).from(0.0)
	return svc


func mesh_root(mesh: Mesh, scale := 1.0) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = Vector3.ONE * scale
	if mesh:  # Feinschliff: Mitte des Modells auf den Drehpunkt, breite Seite zur Kamera
		var bb := mesh.get_aabb()
		mi.rotation.y = PI / 2 if bb.size.z > bb.size.x else 0.0
		mi.position = -(mi.basis * (bb.get_center() * scale))
	n.add_child(mi)
	return n


## Schmiede: Axt jetzt und nach dem Upgrade nebeneinander, beide drehen sich
func schmiede_vorschau() -> void:
	if headless:
		return
	var card: PanelContainer = main._card(main.overlay_body)
	var r: HBoxContainer = main._row(card)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	var now: int = main.tool_tier()
	var nxt: int = mini(main.tool_ziel(main.tool_level) / 5, main.TOOL_TIERS.size() - 1)
	var g := "res://models/werkzeug.glb"
	var v1 := VBoxContainer.new()
	r.add_child(v1)
	preview(v1, mesh_root(main.glb_mesh(g, "Tool%d" % main.tool_m(now)), 2.2), Vector2(170, 150), 4.2, 0.3, 0.0)
	main._lbl(v1, 16, main.INK).text = "Jetzt: %s" % main.TOOL_TIERS[now].name
	var ar: Label = main._lbl(r, 34, main.guistil.GRUEN)
	ar.text = "  →  "
	var v2 := VBoxContainer.new()
	r.add_child(v2)
	preview(v2, mesh_root(main.glb_mesh(g, "Tool%d" % main.tool_m(nxt)), 2.2), Vector2(170, 150), 4.2, 0.3, 0.0)
	main._lbl(v2, 16, main.guistil.GRUEN).text = ("Neu: %s!" % main.TOOL_TIERS[nxt].name) if nxt != now else ("Gleiche Axt, geschliffen" if main.tool_schritt(main.tool_level) == "Schleifen" else "Gleiche Axt, veredelt")


## Pausenmenue: deine Figur dreht sich
func figur(parent: Node, ausschnitt := 4.0, hoehe := 1.0, px := Vector2(260, 180)) -> void:
	if headless or main.local_player == null or main.local_player.model == null:
		return
	var copy: Node3D = main.local_player.model.duplicate()
	copy.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * float(main.local_player.bau.g)), Vector3.ZERO)  # zuerst das Gesicht, die Kamera steht hinter dem Rücken
	copy.visible = true  # in der Ich-Sicht ist die eigene Figur aus
	var root := Node3D.new()
	root.add_child(copy)
	var c := preview(parent, root, px, ausschnitt, 1.5, hoehe)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


# ---------------------------------------------------------------- Ladebild

const LADE_RUHIG := 8        # so viele flüssige Bilder hintereinander, dann ist die Welt da
const LADE_MAX_MS := 20000    # dann geht es auf jeden Fall los
const LADE_MAX_HANDY := 60000 # Runde 201: ein Handy rechnet fünfmal so lange. Wird die Welt nicht fertig, ruckelt es danach minutenlang
const LADE_TEST_MS := 2500   # Testläufe und Kontrollbilder zählen ihre Sekunden ab dem Start

var lade_ebene: CanvasLayer
func ladebild() -> void:
	if headless or is_instance_valid(lade_ebene):
		return
	var cl := CanvasLayer.new()
	lade_ebene = cl
	cl.layer = 90
	add_child(cl)
	var gr: float = maxf(1.0, get_viewport().get_visible_rect().size.y / 720.0)  # auf großen Bildschirmen größere Schrift
	var bg := _titelbild(cl)
	var szene: Control = null if main.mobile else LADESZENE.neu(main, bg)  # Update 225
	if szene:
		bg.move_child(szene, 1)  # vor das stille Titelbild, hinter Namensschild und Brett
	var foto: Texture2D = main.welten.lade_bild() if main.welten and multiplayer.is_server() else null  # Update 158: eigenes Foto statt Bildchen
	if foto:  # wie ein Abzug auf Papier, das Titelbild dahinter etwas dunkler
		(szene if szene else bg.get_child(0)).modulate = Color(0.72, 0.72, 0.74)
		var hoch := get_viewport().get_visible_rect().size.y
		var papier := PanelContainer.new()
		papier.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card"))
		bg.add_child(papier)
		var tr := TextureRect.new()
		tr.texture = foto
		tr.custom_minimum_size = Vector2(16, 9) * roundf(minf(hoch * 0.27, get_viewport().get_visible_rect().size.x * 0.15) / 9.0)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		papier.add_child(tr)
		papier.set_anchors_and_offsets_preset(Control.PRESET_CENTER)  # links neben dem Holzfäller
		papier.anchor_left = 0.16
		papier.anchor_right = 0.16
		papier.grow_horizontal = Control.GROW_DIRECTION_BOTH
		papier.grow_vertical = Control.GROW_DIRECTION_BOTH
		papier.rotation = -0.04
	var k := randi() % LADE_TIPPS.size()
	var v := _ladebrett(bg, gr)
	var l: Label = main._lbl(v, roundi(20 * gr), Color(1, 0.95, 0.85))
	l.text = main.tipps.fuers_laden() if main.tipps and main.funktionen else "Tipp: " + LADE_TIPPS[k]
	if main.HANDYFORMEN.erster_start(main):
		l.text = "Einmalige Vorbereitung: Dein Handy richtet die Grafik ein. Beim nächsten Mal geht es schneller."
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 760.0 * gr
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tag: String = main.funktionen.rueckkehr.lade_zeile() if main.funktionen else ""
	if tag != "":  # Update 162: Tag 14, 326 Bäume
		var tl: Label = main._lbl(v, roundi(22 * gr), Color(1, 0.85, 0.3))
		tl.text = tag
		tl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Update 196: der Balken läuft mit, das Bild bleibt, bis die Welt aufgeräumt ist und mehrere Bilder hintereinander flüssig kamen
	main.guistil.balken(v, 0.0, 100.0, "", Color(1, 0.8, 0.25))
	lade_balken = v.get_child(-1).get_child(0)
	lade_balken.custom_minimum_size = Vector2(760, 22) * gr
	var ab := Time.get_ticks_msec()
	if OS.get_cmdline_user_args().is_empty() or "--ladetest" in OS.get_cmdline_user_args():
		get_viewport().disable_3d = true  # sieht ja noch keiner, so läuft der Balken flüssig
		while not main.in_game:  # _host fragt erst noch die Vermittlung. Klappt es nicht, nimmt lade_weg() das Bild weg
			await _lade_bild(30.0)
			if not is_instance_valid(cl):
				return
		ab = Time.get_ticks_msec()
		main.netze.speicher_lesen()
		for i in 3:  # Runde 203: ruhig muss es erst am Ende sein, bis dahin zählt jede Sekunde
			await _lade_bild(45.0)
		if not multiplayer.is_server():  # beim Gast kommt die Welt erst über die Leitung
			await get_tree().create_timer(1.0).timeout
		_welt_aufraeumen()
		while not (main.netze.fertig or main.netze.aus) and Time.get_ticks_msec() - ab < (LADE_MAX_HANDY if main.mobile else LADE_MAX_MS) - 6000:
			await _lade_bild(85.0)
		main.perf_us = 1500
		main.netze.eilig = false
		get_viewport().disable_3d = false
		if main.mobile:
			await main.HANDYFORMEN.waermen(main)
		await _lade_ruhig(ab, 100.0)
	else:
		await _lade_ruhig(ab, 100.0, LADE_TEST_MS)
	Engine.set_meta("lade_ms", Time.get_ticks_msec() - ab)  # für die Ruckel-Messung (ruckel.gd)
	var tw := bg.create_tween()
	tw.tween_property(bg, "modulate:a", 0.0, 0.3)
	tw.tween_callback(cl.queue_free)


## Titelbild im ganzen Bild, oben hängt das Namensschild. Gleich gebaut wie boot.gd _startbild
func _titelbild(cl: CanvasLayer) -> Control:
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.07, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(bg)
	for b in [[preload("res://ui/titel.jpg"), TextureRect.STRETCH_KEEP_ASPECT_COVERED], [main.startmenu.SCHILD, TextureRect.STRETCH_KEEP_ASPECT_CENTERED]]:
		var t := TextureRect.new()
		t.texture = b[0]
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = b[1]
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.add_child(t)
	bg.get_child(1).anchor_top = -0.01
	bg.get_child(1).anchor_bottom = 0.3
	return bg


## Holztafel unten in der Mitte
func _ladebrett(bg: Control, gr: float) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", main.guistil.brett())
	bg.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_top = -24.0 * gr
	p.offset_bottom = -24.0 * gr
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", roundi(10 * gr))
	p.add_child(v)
	return v


## Zurück ins Hauptmenü: die Welt wird neu gebaut, das Bild steht so lange still. Dann lieber das Titelbild als ein eingefrorenes Spiel
func zurueckbild() -> void:
	if headless:
		return
	var cl := CanvasLayer.new()
	cl.layer = 130
	cl.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(cl)
	var gr: float = maxf(1.0, get_viewport().get_visible_rect().size.y / 720.0)
	var l: Label = main._lbl(_ladebrett(_titelbild(cl), gr), roundi(28 * gr), Color(1, 0.95, 0.85))
	l.text = "Das Hauptmenü kommt gleich ..."
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 3:  # erst wenn das Bild wirklich zu sehen ist
		await get_tree().process_frame


var lade_balken: ProgressBar


func _exit_tree() -> void:
	get_viewport().disable_3d = false  # beim Laden rausgeflogen: das Menü zeichnet wieder alles


func lade_weg() -> void:
	if is_instance_valid(lade_ebene):
		lade_ebene.free()
		get_viewport().disable_3d = false


## Ein Bild warten, der Balken rückt ein Stück auf ziel zu
func _lade_bild(ziel: float) -> int:
	var t0 := Time.get_ticks_msec()
	await get_tree().process_frame
	if is_instance_valid(lade_balken):
		lade_balken.value = lerpf(lade_balken.value, ziel, 0.06)
	return Time.get_ticks_msec() - t0


## Wartet, bis LADE_RUHIG Bilder hintereinander ohne Ruckler kamen (auch ein langsames Handy wird so fertig)
func _lade_ruhig(ab: int, ziel: float, hoechstens := LADE_MAX_MS) -> void:
	if main.mobile and hoechstens == LADE_MAX_MS:
		hoechstens = LADE_MAX_HANDY
	var ruhig := 0
	var vor := 0
	while ruhig < LADE_RUHIG and Time.get_ticks_msec() - ab < hoechstens:
		var ms := await _lade_bild(ziel)
		ruhig = ruhig + 1 if ms < maxi(50, vor * 3 / 2) else 0
		vor = ms


## Update 196: Sichtweiten und große Netze gleich hinter dem Ladebild (vorher eine Minute lang nebenbei, am Handy ruckelte es so lange)
func _welt_aufraeumen() -> void:
	for z in range(maxi(1, main.unlocked_zone - 2) if main.mobile else 1, mini(main.MAX_ZONE, main.unlocked_zone + (1 if main.mobile else 3)) + 1):  # was sonst mitten im Laufen rechnet und das Bild anhält, je Zone bis 40 ms
		if main.funktionen:
			main.funktionen.zonenleute.ort(z)
		await get_tree().process_frame
	if main.funktionen:
		main.funktionen.camptiere.tapir_ort()
		if not main.mobile:
			main.funktionen.natur.buch.schriften()
	main.perf_us = main.netze.SCHRITT_EILIG_HANDY if main.mobile else main.netze.SCHRITT_EILIG  # vor dem Warten: ein Durchgang aus dem Menü läuft sonst mit 1,5 ms je Bild zu Ende
	while main.perf_laeuft:
		await get_tree().process_frame
	await main.perf_tune()
	main.perf_us = 1500
	await main.netze.laden(_modelle)


## Modelle, die sonst mitten im Laufen laden und das Bild anhalten
func _modelle() -> void:
	for pfad in ["ecken198", "runden", "winter", "spezial"] + ([] if main.mobile else ["besuch199", "verborgen", "mega_innen", "einrichtung"]):
		main.glb_mesh("res://models/%s.glb" % pfad, "")
		await get_tree().process_frame
