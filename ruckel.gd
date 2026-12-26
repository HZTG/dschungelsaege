extends Node
## Update 158: Ruckel-Messung (Einstellungen > Komfort oder F9, sonst aus). Misst, wie lange jedes Bild braucht. Beim Ausschalten
## liegt ein kurzer Text in der Zwischenablage und in user://ruckeln.txt, den man einfach verschicken kann.
## Pro Bild nur ein paar Zahlen, keine neuen Objekte. Persönliches (Name, Code, Ordner) steht nicht drin.

var main: Node
var an := false
var schild: Label
var zeiten := PackedInt32Array()   # [ms] = so viele Bilder dauerten so lange
var orte := {}                     # Ort -> [Bilder, Millisekunden, Ruckler]
var ruckler: Array = []            # [ms, Sekunde, Ort], die längsten
var ab := 0
var vor := 0
var bilder := 0
var ort := ""
var acc := 0.0
const HAENGT := 40                 # ab so vielen ms merkt man es
const TOP := 8
const HANDY_S := 60.0              # Update 195: am Handy gibt es kein F9, da hört die Messung von selbst auf
var rest := 0.0
# Runde 201: woran ein langes Bild lag. grund() vergleicht diese Zähler mit denen vom Bild davor
var skript_ms := 0                 # so lange rechneten die Skripte im letzten Bild
var zaehler: Array = [0, 0, 0, 0]  # Formen zum Zeichnen vorbereitet, gespeichert, Fenster gebaut, Wald gebaut
var gruende := {}                  # Grund -> Ruckler
var letzter: Node


## der Letzte in jedem Bild (wie in wachhund.gd): was zwischen dem Ersten und ihm liegt, haben die Skripte gebraucht
class Letzter extends Node:
	var ruckel: Node
	func _ready() -> void:
		process_priority = 99999
	func _process(_delta: float) -> void:
		ruckel.skript_ms = (Time.get_ticks_usec() - ruckel.vor) / 1000


func _ready() -> void:
	process_priority = -99999
	letzter = Letzter.new()
	letzter.ruckel = self
	add_child(letzter)
	letzter.set_process(false)
	set_process(false)


func _unhandled_key_input(event: InputEvent) -> void:
	if main.in_game and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F9:
		schalten(not an)
		get_viewport().set_input_as_handled()


func schalten(ein: bool) -> void:
	if an == ein:
		return
	an = ein
	set_process(an)
	letzter.set_process(an)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), an)
	if an:
		zeiten = PackedInt32Array()
		zeiten.resize(1001)
		orte = {}
		ruckler = []
		gruende = {}
		zaehler = _zaehler()
		bilder = 0
		vor = 0
		acc = 0.0
		rest = HANDY_S
		if schild == null:
			schild = main._lbl(main.ui_root, 18, Color(1, 0.95, 0.8))
			schild.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.03))
			schild.add_theme_constant_override("outline_size", 6)
			schild.position = Vector2(16, 190)  # unter der Karte mit Geld und Rucksack
			schild.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if main.mobile:  # schmal am Rand, sonst liegt es unter Lumi und den Meldungen
				schild.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				schild.size.x = 200.0
		schild.text = "Ruckel-Messung läuft eine Minute. Spiel ganz normal weiter." if main.mobile else "Ruckel-Messung läuft. Spiel ganz normal weiter. F9 beendet sie."
	elif bilder > 0:
		var t := bericht()
		DisplayServer.clipboard_set(t)
		var f := FileAccess.open("user://ruckeln.txt", FileAccess.WRITE)
		if f:
			f.store_string(t)
		if main.mobile:
			main.open_overlay("ruckel")
		else:
			main.notify_local("Die Messung ist fertig und kopiert. Du kannst sie jetzt einfügen und verschicken.")
	schild.visible = an


func _process(delta: float) -> void:
	var jetzt := Time.get_ticks_usec()
	if not main.in_game:
		schalten(false)
		return
	if acc <= 0.0:
		acc = 1.0
		ort = _ort()
	acc -= delta
	schild.visible = main.overlay_kind == "" and main.funktionen.campmusik.ich < 0  # läge sonst halb unter Fenstern und den Feldern der Instrumente
	rest -= delta / maxf(Engine.time_scale, 0.01)
	if main.mobile and rest <= 0.0:
		schalten(false)
		return
	if vor == 0:
		ab = jetzt
	else:
		bild((jetzt - vor) / 1000, (jetzt - ab) / 1000000, _grund((jetzt - vor) / 1000))
	vor = jetzt


func _zaehler() -> Array:
	var formen := 0
	for art in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW]:
		formen += RenderingServer.get_rendering_info(art)
	return [formen, main.netzwelt.speicher_n, main.fen_takt.neubauten, main.chunk_vis.size() + main.plant_vis.size()]


func _grund(ms: int) -> String:
	var neu := _zaehler()
	var alt := zaehler
	zaehler = neu
	if ms < HAENGT:
		return ""
	for k in 3:
		if neu[k] != alt[k]:
			return ["Neues zum ersten Mal gezeichnet", "Spielstand gespeichert", "Fenster aufgebaut"][k]
	if skript_ms * 2 < ms:
		return "Zeichnen"
	return "Wald aufgebaut" if neu[3] > alt[3] else "Spiel gerechnet"


func bild(ms: int, sekunde: int, grund := "") -> void:
	bilder += 1
	zeiten[clampi(ms, 0, 1000)] += 1
	if not orte.has(ort):
		orte[ort] = [0, 0, 0]
	var o: Array = orte[ort]
	o[0] += 1
	o[1] += ms
	if ms < HAENGT:
		return
	o[2] += 1
	gruende[grund] = int(gruende.get(grund, 0)) + 1
	if ruckler.size() >= TOP and ms <= int(ruckler[-1][0]):
		return
	ruckler.append([ms, sekunde, ort, grund])
	ruckler.sort_custom(func(a, b): return a[0] > b[0])
	ruckler.resize(mini(ruckler.size(), TOP))


func _ort() -> String:
	var p: Vector3 = main.local_player.global_position
	if main._dist_c(p) < main.ZR[0]:
		return tr("Camp")
	if main._flat(p).distance_to(main.FAB_POS) < main.FAB_HALF + 15.0:
		return tr("Fabrik")
	return tr("Zone %d" % main.zone_at(p))


## so lange dauerten die meisten Bilder höchstens (anteil 0.99 = 99 von 100)
func grenze(anteil: float) -> int:
	var n := 0
	for ms in zeiten.size():
		n += zeiten[ms]
		if n >= bilder * anteil:
			return ms
	return 1000


func bericht() -> String:
	var sek := maxi(1, (vor - ab) / 1000000)
	var v := get_viewport().get_viewport_rid()
	var z := PackedStringArray([
		tr("Tree's a Crowd, Version %d, Ruckel-Messung über %d Sekunden" % [main.VERSION, sek]),
		"%s, %s, %d x %d" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), get_window().size.x, get_window().size.y],
		"%s %s, %s, %s" % [OS.get_name(), OS.get_version(), OS.get_model_name(), RenderingServer.get_current_rendering_method()],  # Update 195: welches Handy
		tr("Grafik-Stufe %d, höchstens %d Bilder pro Sekunde" % [int(main.cfg.quality), Engine.max_fps]),
		einstellung() + ", " + tr("Skripte %d ms") % skript_ms,
		tr("Im Schnitt %d Bilder pro Sekunde. 99 von 100 Bildern brauchten höchstens %d ms." % [bilder / sek, grenze(0.99)]),
		tr("Letztes Bild: Prozessor %.1f ms, Grafikkarte %.1f ms, %d Zeichen-Aufrufe, %d Knoten" % [RenderingServer.viewport_get_measured_render_time_cpu(v), RenderingServer.viewport_get_measured_render_time_gpu(v), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])])
	z.append(tr("Start bis zum Menü: %.1f Sekunden. Welt laden: %.1f Sekunden" % [int(Engine.get_meta("start_ms", 0)) / 1000.0, int(Engine.get_meta("lade_ms", 0)) / 1000.0]))
	for k in orte:
		z.append(tr("%s: %d Bilder pro Sekunde, %d Ruckler" % [k, int(1000.0 * orte[k][0] / maxi(1, orte[k][1])), orte[k][2]]))
	z.append(tr("Die längsten Ruckler:") if not ruckler.is_empty() else tr("Kein einziger Ruckler."))
	for r in ruckler:
		z.append(tr("%d ms nach %d Sekunden, %s" % [r[0], r[1], r[2]]) + (": " + tr(r[3]) if r[3] != "" else ""))
	return "\n".join(z)


## Runde 201: am Handy liegt am Ende eine Karte da, die man abfotografieren kann. Alles Wichtige ohne Scrollen.
func karte(k: Node) -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "RUCKEL-MESSUNG"
	main.overlay_help.text = "Mach ein Foto von dieser Karte und schick es uns."
	for z in zeilen():
		g.absatz(k, "[b]%s:[/b] %s" % [tr(z[0]), z[1]], 20)
	main._btn(k, "Noch einmal messen", true, func():
		main.open_overlay("")
		schalten(true))


func zeilen() -> Array:
	var v := get_viewport().get_viewport_rid()
	var z := []
	z.append(["Gerät", "%s, %s %s, Version %d" % [OS.get_model_name(), OS.get_name(), OS.get_version(), main.VERSION]])
	z.append(["Grafikchip", "%s, %d x %d" % [RenderingServer.get_video_adapter_name(), get_window().size.x, get_window().size.y]])
	z.append(["Bilder pro Sekunde", tr("%d im Schnitt, 99 von 100 Bildern in höchstens %d ms" % [bilder / maxi(1, (vor - ab) / 1000000), grenze(0.99)])])
	if ruckler.is_empty():
		z.append(["Längster Hänger", tr("Kein einziger Ruckler.")])
	else:
		z.append(["Längster Hänger", "%d ms, %s, %s" % [ruckler[0][0], ruckler[0][2], tr(ruckler[0][3])]])
		var gr := gruende.keys()
		gr.sort_custom(func(a, b): return gruende[a] > gruende[b])
		z.append(["Alle Hänger", ", ".join(gr.map(func(x): return "%d x %s" % [gruende[x], tr(x)]))])
	z.append(["Ein Bild gerade", tr("Skripte %d ms, Zeichnen vorbereiten %.1f ms, Grafikchip %.1f ms, %d Zeichen-Aufrufe" % [skript_ms, RenderingServer.viewport_get_measured_render_time_cpu(v),
		RenderingServer.viewport_get_measured_render_time_gpu(v), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])])
	z.append(["Einstellungen", einstellung()])
	return z


func einstellung() -> String:
	return "%s %s, %d %%, %d m, %d FPS" % [tr(main.tempo.NAMEN[mini(int(main.cfg.quality), 2) + 1]), "(" + tr("Automatisch") + " %d)" % int(main.cfg.spar) if main.cfg.auto_q else "",
		roundi(get_viewport().scaling_3d_scale * 100.0), roundi(main.vis_r), int(main.cfg.fps)]


## für --selftest
func selbsttest() -> Array:
	var f: Array = []
	schalten(true)
	ort = "Camp"
	for i in 99:
		bild(8, i)
	bild(250, 99, "Zeichnen")
	if grenze(0.99) != 8 or grenze(1.0) != 250 or ruckler.size() != 1 or orte["Camp"][2] != 1:
		f.append("ruckel: falsch gezählt %d %d %s" % [grenze(0.99), grenze(1.0), str(orte)])
	if not OS.get_model_name() in bericht():
		f.append("ruckel: Bericht ohne Gerät")
	if not "250 ms" in bericht():
		f.append("ruckel: Bericht ohne Ruckler")
	if not zeilen().any(func(z): return "250 ms" in z[1] and tr("Zeichnen") in z[1]):
		f.append("ruckel: Karte ohne Grund")
	bilder = 0  # nichts kopieren
	schalten(false)
	return f
