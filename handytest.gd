extends Node
## Runde 202: der Handy-Test sucht selbst, was bremst. Die Figur bleibt stehen, reihum fällt für drei Sekunden eine Sache weg.
## Dahinter steht, wie lange ein Bild dann braucht. Am Anfang und am Ende misst er normal: wird das Handy warm, sieht man das dort.

const RUHE_S := 0.8     # nach dem Umschalten: erst fertig umbauen lassen
const MESS_S := 2.2
const WARM_S := 5.0     # Update 213: am 28.12. war das erste „Normal“ 12 ms langsamer als das letzte, da lief das Handy erst warm

var main: Node
var laeuft := false
var ergebnis: Array = []  # [Name, Millisekunden je Bild, davon Skripte]
var schild: Label
var vor := 0              # Beginn des Bildes in µs, für ruckel.Letzter
var skript_ms := 0        # so lange rechneten die Skripte im letzten Bild
var letzter: Node


func _exit_tree() -> void:  # mitten im Test ins Menü: sonst bliebe die Welt ohne Licht
	if laeuft:
		get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED




func _ready() -> void:
	process_priority = -99999
	letzter = main.komfort.ruckel.Letzter.new()
	letzter.ruckel = self
	add_child(letzter)
	_zaehlen(false)


func _zaehlen(an: bool) -> void:
	set_process(an)
	letzter.set_process(an)


func _process(_delta: float) -> void:
	vor = Time.get_ticks_usec()


## [Name, aus, wieder an]. "aus" gibt zurück, was "wieder an" braucht
func _schritte() -> Array:
	var vp := get_viewport()
	return [
		["Normal", func(): return null, func(_x): pass],
		["Halbe Auflösung", func():
			var alt := vp.scaling_3d_scale
			vp.scaling_3d_scale = alt * 0.5
			return alt, func(x): vp.scaling_3d_scale = x],
		["Ohne Schatten", func():
			var alt: bool = main.sun.shadow_enabled
			main.sun.shadow_enabled = false
			return alt, func(x): main.sun.shadow_enabled = x],
		["Ohne Glanz und Kantenglättung", func():
			var alt := [main.env_res.glow_enabled, vp.screen_space_aa]
			main.env_res.glow_enabled = false
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			return alt, func(x):
			main.env_res.glow_enabled = x[0]
			vp.screen_space_aa = x[1]],
		["Ohne Licht", func():
			vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
			return null, func(_x): vp.debug_draw = Viewport.DEBUG_DRAW_DISABLED],
		["Ohne Himmel", func():
			var alt: int = main.env_res.background_mode
			main.env_res.background_mode = Environment.BG_COLOR
			return alt, func(x): main.env_res.background_mode = x],
		["Ohne Lampen", func(): return _weg(main.find_children("*", "OmniLight3D", true, false) + main.find_children("*", "SpotLight3D", true, false)), _da],
		["Ohne Bäume", func():
			var alles := []
			for k in main.chunk_vis:
				alles.append_array(main.chunk_vis[k].inst)
			return _weg(alles), _da],
		["Ohne Schilder und Funken", func(): return _weg(main.find_children("*", "Label3D", true, false) + main.find_children("*", "CPUParticles3D", true, false) + main.find_children("*", "Sprite3D", true, false)), _da],
		["Ohne Anzeigen", func(): return _weg([main.ui_root]), _da],
		["Ohne 3D-Welt", func():
			vp.disable_3d = true
			return null, func(_x): vp.disable_3d = false],
		["Halb so oft Physik", func():
			var alt := Engine.physics_ticks_per_second
			Engine.physics_ticks_per_second = alt / 2
			return alt, func(x): Engine.physics_ticks_per_second = x],
		["Ohne alles, was im Camp und Wald nebenher lebt", func():
			var alt: int = main.funktionen.process_mode
			main.funktionen.process_mode = Node.PROCESS_MODE_DISABLED
			return alt, func(x): main.funktionen.process_mode = x],
		["Noch einmal normal", func(): return null, func(_x): pass],
	]


func _weg(liste: Array) -> Array:
	var war := liste.filter(func(n): return is_instance_valid(n) and n.visible)
	for n in war:
		n.visible = false
	return war


func _da(liste: Array) -> void:
	for n in liste:
		if is_instance_valid(n):
			n.visible = true


func starten() -> void:
	if laeuft:
		return
	laeuft = true
	ergebnis = []
	main.open_overlay("")
	main.komfort.ruckel.schalten(false)
	var hoechst := Engine.max_fps
	Engine.max_fps = 0  # sonst sehen alle Schritte gleich aus, sobald es flüssig ist
	var takt := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # im Takt der Anzeige gäbe es nur 8, 17 oder 25 ms
	schild = Label.new()
	schild.add_theme_font_size_override("font_size", 40)
	schild.add_theme_constant_override("outline_size", 12)
	schild.add_theme_color_override("font_outline_color", Color.BLACK)
	schild.set_anchors_preset(Control.PRESET_CENTER_TOP)
	schild.grow_horizontal = Control.GROW_DIRECTION_BOTH
	schild.position.y = 160.0
	schild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ebene := CanvasLayer.new()  # nicht in ui_root: die ist in einem Schritt aus
	ebene.layer = 100
	ebene.add_child(schild)
	add_child(ebene)
	_zaehlen(true)
	var alle := _schritte()
	schild.text = tr("Handy-Test %d von %d. Bitte kurz stehen bleiben.") % [1, alle.size()]
	await get_tree().create_timer(WARM_S).timeout
	for i in alle.size():
		var s: Array = alle[i]
		schild.text = tr("Handy-Test %d von %d. Bitte kurz stehen bleiben.") % [i + 1, alle.size()]
		var alt = s[1].call()
		var ms := await _messen()
		s[2].call(alt)
		if not main.in_game:
			break
		ergebnis.append([s[0], ms[0], ms[1]])
	_zaehlen(false)
	ebene.queue_free()
	Engine.max_fps = hoechst
	DisplayServer.window_set_vsync_mode(takt)
	laeuft = false
	if main.in_game:
		DisplayServer.clipboard_set(text())
		main.open_overlay("handytest")


## Mittlere Dauer eines Bildes in ms, und wie viel davon die Skripte rechnen
func _messen() -> Array:
	var ab := Time.get_ticks_usec()
	while Time.get_ticks_usec() - ab < RUHE_S * 1e6:
		await get_tree().process_frame
	ab = Time.get_ticks_usec()
	var n := 0
	var sk := 0.0
	while n < 3 or Time.get_ticks_usec() - ab < MESS_S * 1e6:
		await get_tree().process_frame
		sk += skript_ms
		n += 1
	return [(Time.get_ticks_usec() - ab) / 1000.0 / n, sk / n]


func text() -> String:
	var z := PackedStringArray([
		tr("Tree's a Crowd, Version %d, Handy-Test") % main.VERSION,
		"%s, %s, %d x %d" % [OS.get_model_name(), RenderingServer.get_video_adapter_name(), get_window().size.x, get_window().size.y],
		main.komfort.ruckel.einstellung(),
		"%s, %s" % [main.komfort.ruckel._ort(), tr("Physik %.1f ms") % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)]])
	for e in ergebnis:
		z.append(zeile(e))
	return "\n".join(z)


func zeile(e: Array) -> String:
	var i := ergebnis.find(e)
	var normal: float = lerpf(ergebnis[0][1], ergebnis[-1][1], i / maxf(1.0, ergebnis.size() - 1.0)) if ergebnis[-1][0] == "Noch einmal normal" else ergebnis[0][1]  # wird es unterwegs schneller oder langsamer, zählt das nicht als gespart
	var weniger: float = normal - e[1]
	return "%s: %.1f ms" % [tr(e[0]), e[1]] + (tr(", spart %.1f") % weniger if i > 0 and e[0] != "Noch einmal normal" else "") + tr(", Skripte %.1f") % e[2]


func karte(k: Node) -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "HANDY-TEST"
	main.overlay_help.text = "Das Ergebnis ist schon kopiert. Füg es einfach in eine Nachricht ein."
	for e in ergebnis:
		g.absatz(k, zeile(e), 18)


## für --selftest: jeder Schritt räumt hinter sich auf
func selbsttest() -> Array:
	var f := []
	var vp := get_viewport()
	var stand := func(): return [vp.scaling_3d_scale, main.sun.shadow_enabled, main.env_res.glow_enabled, vp.screen_space_aa, vp.debug_draw, main.env_res.background_mode, main.ui_root.visible, vp.disable_3d,
		main.find_children("*", "Node3D", true, false).filter(func(n): return n.visible).size()]
	for s in _schritte():
		var vor: Array = stand.call()
		var alt = s[1].call()
		var mitte: Array = stand.call()
		s[2].call(alt)
		if stand.call() != vor:
			f.append("handytest: %s räumt nicht auf" % s[0])
		if mitte == vor and s[0] in ["Halbe Auflösung", "Ohne Licht", "Ohne Himmel", "Ohne Bäume", "Ohne Anzeigen", "Ohne 3D-Welt"]:
			f.append("handytest: %s schaltet nichts ab" % s[0])
	ergebnis = [["Normal", 40.0, 5.0], ["Ohne Himmel", 30.0, 5.0]]
	if not "10.0" in zeile(ergebnis[1]):
		f.append("handytest rechnet falsch: " + zeile(ergebnis[1]))
	ergebnis = [["Normal", 40.0, 5.0], ["Ohne Himmel", 30.0, 5.0], ["Noch einmal normal", 20.0, 5.0]]
	if not "0.0" in zeile(ergebnis[1]):
		f.append("handytest: Warmlaufen zählt als gespart: " + zeile(ergebnis[1]))
	ergebnis = []
	return f
