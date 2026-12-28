extends RefCounted
## Update 158: Kopien von Freunden in der Welten-Liste und die Frage "Welche Fassung willst du behalten?"

const KOPIE := preload("res://weltkopie.gd")
const WELTEN := preload("res://welten.gd")


static func _orte(main: Node) -> Array:
	return main.netzwelt._orte()


## Liste, die rollt, wenn sie zu lang wird
static func rollbar(v: VBoxContainer) -> VBoxContainer:
	var rolle := ScrollContainer.new()
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolle)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	rolle.add_child(box)
	return box


## Unter die eigenen Welten: was von Freunden kam, und Welten mit einer zweiten Fassung
static func zeilen(main: Node, v: VBoxContainer) -> void:
	var l := KOPIE.liste(_orte(main))
	if l.is_empty():
		return
	main._lbl(v, 24, main.startmenu.GOLD).text = "Welten mit Freunden"
	var box := v if main.mobile else rollbar(v)   # am Handy rollt schon die ganze Liste
	for e in l:
		var k := PanelContainer.new()
		k.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card"))
		box.add_child(k)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		k.add_child(r)
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_constant_override("separation", -2)
		r.add_child(t)
		var wo: int = _orte(main).find(e.pfad)
		var nl: Label = main.guistil._label(t, main.SPRACHE.verdecken(e.w.name) if e.w.name != "" else "Welt %d" % (wo + 1) if e.eigen else "Welt von %s" % main.SPRACHE.person(e.w.gruender), 20, main.guistil.INK, true)
		nl.clip_text = true
		if e.w.name != "":
			nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		main.guistil._label(t, "Zone %d  ·  %s" % [e.w.zone, WELTEN.wann(int(e.w.zeit))], 15, main.guistil.INK).clip_text = true
		if e.neu != "" or e.alt != "":
			var b: Button = main.startmenu._knopf(r, "Welche behalten?" if e.neu != "" else "Andere Fassung", 17, 54, func(): fragen(main, e))
			if e.neu == "":
				b.theme_type_variation = "GhostButton"
		if not e.eigen:
			main.startmenu._knopf(r, "Spielen", 20, 54, func(): spielen(main, e.pfad))
	if not main.mobile:
		box.get_parent().custom_minimum_size.y = minf(box.get_combined_minimum_size().y, 230.0)


## Handy: gleich zu den Welten mit Freunden rollen
static func nach_unten(main: Node) -> void:
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	if main.mobile:
		main.startmenu.tafel_rolle.scroll_vertical = 9999


static func spielen(main: Node, pfad: String) -> void:
	main.save_path = pfad
	if main.menues and not main.menues.headless:
		if is_instance_valid(main.menues.lade_ebene):
			return
		main.menues.ladebild()
		await main.get_tree().process_frame
		await main.get_tree().process_frame
	await main._host(true)
	if not main.in_game and main.menues:  # hat nicht geklappt, der Grund steht im Menü
		main.menues.lade_weg()


static func offene_frage(main: Node) -> void:
	for e in KOPIE.liste(_orte(main)):
		if e.neu != "":
			fragen(main, e)
			return


## Großes Holzbrett über dem Menü mit beiden Fassungen nebeneinander
static func fragen(main: Node, e: Dictionary) -> void:
	var andere: String = e.neu if e.neu != "" else e.alt
	var a := KOPIE.kopf(e.pfad)
	var b := KOPIE.kopf(andere)
	if a.is_empty() or b.is_empty():
		return
	var bg: Control = main.startmenu.tafel.get_parent()
	var dunkel := ColorRect.new()
	dunkel.name = "WeltFrage"
	dunkel.color = Color(0.04, 0.03, 0.02, 0.72)
	main.randlos(dunkel)
	bg.add_child(dunkel)
	var tafel: Control = main.startmenu.tafel  # sonst schaut rings um die Frage halbe Schrift hervor
	tafel.modulate.a = 0.0
	dunkel.tree_exited.connect(func(): if is_instance_valid(tafel): tafel.modulate.a = 1.0)
	var mitte := CenterContainer.new()
	mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dunkel.add_child(mitte)
	var p := PanelContainer.new()
	p.theme = main.guistil.stil_theme()
	p.add_theme_stylebox_override("panel", main.guistil.brett())
	mitte.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var t: Label = main._lbl(v, 32, main.startmenu.GOLD)
	t.text = "Diese Welt gibt es zweimal"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s: Label = main._lbl(v, 20, Color(1, 0.96, 0.86))
	s.text = "Ihr habt getrennt weitergespielt. Welche willst du behalten? Die andere hebe ich für dich auf."
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 16)
	v.add_child(r)
	for x in [[a, false], [b, true]]:
		var w: Dictionary = x[0]
		var k := PanelContainer.new()
		k.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card"))
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(k)
		var kv := VBoxContainer.new()
		kv.add_theme_constant_override("separation", 6)
		k.add_child(kv)
		main.guistil._label(kv, "Deine Fassung" if w.wer == KOPIE.ich() else "Fassung von %s" % w.von, 25, main.guistil.INK, true)
		if w.zeit == maxf(a.zeit, b.zeit):
			main.guistil._label(kv, "Zuletzt gespielt", 17, main.guistil.GRUEN, true)
		else:
			main.guistil._label(kv, " ", 17, main.guistil.INK)
		main.guistil._label(kv, WELTEN.wann(int(w.zeit)), 20, main.guistil.INK)
		main.guistil._label(kv, WELTEN.dauer(w.spielzeit) if w.spielzeit >= 60 else "Gerade erst angefangen", 20, main.guistil.INK)
		main.guistil._label(kv, "Zone %d, %s Geld" % [w.zone, main.fmt(w.geld)], 20, main.guistil.INK)
		main.startmenu._knopf(kv, "Diese behalten", 23, 62, func():
			dunkel.queue_free()
			var gut := KOPIE.waehlen(e.id, e.pfad, andere, x[1])
			main.menu_status.text = "Alles klar. Die andere Fassung findest du unter Welten." if gut else "Das konnte ich nicht speichern. Es ist noch alles da, versuch es noch einmal."
			main.startmenu.zeig(main.startmenu.seite)
			main.startmenu._weiter_neu())
	main.startmenu._knopf(v, "Später entscheiden", 20, 54, dunkel.queue_free).theme_type_variation = "GhostButton"


# ---------------------------------------------------------------- Kontrollbilder (--menuebild)

static func posen(main: Node, vorn: String) -> void:
	var weg := func():
		var f: Node = main.startmenu.tafel.get_parent().get_node_or_null("WeltFrage")
		if f:
			f.free()
	main.shot_posen.append([vorn + "_kopien", func():
		if not "--englisch" in OS.get_cmdline_user_args():
			main.SPRACHE.setzen(0)
		KOPIE.ordner = "user://kopien_bild"
		DirAccess.make_dir_recursive_absolute(KOPIE.ordner)
		var prog := {}
		KOPIE.anfang(prog, "Lena")
		KOPIE.weiter(prog)
		prog.merge({"weltname": "Affenfels", "spielzeit": 12000.0})
		prog.welt.wer = "bbbbbbbbbbbbbbbb"
		var pfad := "%s/%s.json" % [KOPIE.ordner, prog.welt.id]
		KOPIE.SPEICHER.schreiben(pfad, KOPIE._probe(prog, 5200.0))
		var meins: Dictionary = prog.duplicate(true)
		KOPIE.anfang(meins, "Tom")
		KOPIE.weiter(meins)
		meins.spielzeit = 13500.0
		meins.welt.zeit -= 90000.0
		KOPIE.SPEICHER.schreiben(pfad.replace(".json", ".neu.json"), KOPIE._probe(meins, 990.0))
		main.startmenu.zeig("welten")])
	if main.mobile:
		main.shot_posen.append([vorn + "_unten", func(): nach_unten(main)])
	main.shot_posen.append([vorn + "_frage", func(): offene_frage(main)])
	main.shot_posen.append([vorn + "_wieder", func():
		weg.call()
		main.startmenu.zeig("freunde")
		main.startmenu._stand("Die Verbindung zu %s ist weg. Ich versuche es in %d Sekunden (%d von %d)." % ["Lena", 4, 2, 8], true)])
