extends RefCounted
## Einstellungen > "Über": wer mitgemacht hat, Hinweise zum Inhalt und die Lizenzen, die mit ausgeliefert werden müssen
## (Godot und seine Bausteine kommen aus der Engine selbst, die Schrift aus fonts/OFL.txt). Startmenü und Spiel, PC und Handy.

const OFL := "res://fonts/OFL.txt"
static var offen := false      # ganze Lizenztexte aufgeklappt


static func fuellen(main: Node, body: Node) -> void:
	var g: Node = main.guistil
	var v: VBoxContainer = g.blatt(body)
	g.absatz(v, "[center][b]TREE'S A CROWD[/b][/center]", 24)
	g.absatz(v, "[center]Idee, Spielleitung und Testspieler: Adrian und seine Freunde[/center]")
	g.absatz(v, "[center]Programm, Modelle, Bilder, Klänge und Lieder sind für dieses Spiel gemacht, mit Hilfe von KI.[/center]")
	g.absatz(v, "[center]Gebaut mit der Godot Engine. Schrift: Fredoka.[/center]")
	g.leiste(body, "Das kommt im Spiel vor")
	var h: VBoxContainer = g.blatt(body)
	for t in ["Rauchen: In der geheimen Hütte kann man Zigaretten, Zigarren und einen Joint drehen und rauchen.",
			"Glücksspiel mit Spielgeld: In der Glücks-Halle stehen Automaten. Echtes Geld kann man nicht einsetzen und nicht gewinnen.",
			"Blitze und Flackern: Gewitter, Feuerwerk und Blitzlicht. Unter Komfort kannst du sie sanfter machen.",
			"Freche Affen werden mit lustigen Waffen verjagt. Es gibt kein Blut, und niemand stirbt."]:
		g.absatz(h, "• " + main.tr(t))
	g.leiste(body, "Lizenzen")
	var l: VBoxContainer = g.blatt(body)
	g.absatz(l, "Das Spiel benutzt freie Bausteine von anderen. Vielen Dank! Ihre Lizenzen stehen hier.")
	g.knopf(l, "Lizenzen zuklappen" if offen else "Lizenzen lesen", true, func():
		offen = not offen
		main._fill_overlay())
	if offen:
		var t := TextEdit.new()  # malt nur die sichtbaren Zeilen, der Text ist sehr lang
		t.text = lizenzen()
		t.editable = false
		t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		t.custom_minimum_size = Vector2(0, 260 if main.mobile else 420)
		t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		t.add_theme_font_size_override("font_size", 16)
		t.add_theme_color_override("font_readonly_color", g.INK)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.04, 0.02)
		sb.set_content_margin_all(10)
		for k in ["normal", "read_only", "focus"]:
			t.add_theme_stylebox_override(k, sb)
		l.add_child(t)


static func lizenzen() -> String:
	var z := PackedStringArray(["FREDOKA (fonts)", "", FileAccess.get_file_as_string(OFL).strip_edges(), "", "", "GODOT ENGINE (godotengine.org/license)", "", Engine.get_license_text().strip_edges(), "", "", "THIRD-PARTY COMPONENTS OF GODOT ENGINE", ""])
	for k in Engine.get_copyright_info():
		for teil in k.parts:
			z.append("%s: %s" % [k.name, ", ".join(PackedStringArray(teil.copyright))])
			z.append("    License: %s" % teil.license)
	var texte := Engine.get_license_info()
	for name in texte:
		z.append_array(["", "", str(name).to_upper(), "", str(texte[name]).strip_edges()])
	return "\n".join(z)


static func selbsttest() -> Array:
	var t := lizenzen()
	return ["SIL OPEN FONT LICENSE", "Juan Linietsky", "FreeType", "Mbed TLS"].filter(func(w): return not w in t).map(func(w): return "lizenz fehlt: " + w)
