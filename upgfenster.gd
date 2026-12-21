extends Node
## Update 105 Upgrade-Fenster (Adrian 22:39: "Upgrade Fenster wie in dem Pyramiden Spiel nur in dem Style von dem Spiel
## hier und das überall wo Sachen zu Upgraden sind außer die Werkbank und Waffen").
## Pyramiden-Prinzip: das Fenster klappt NEBEN dem Ding auf, das man verbessert, ein Faden zeigt darauf, und es
## wandert mit, wenn man sich bewegt. Holz-Stil wie das Spiel: Holzbrett mit Kopf-Schild, Papier-Kacheln mit rundem
## Symbol-Medaillon, Stufen-Perlen, vorher -> nachher und Preis-Knopf.
## Orte: eigener Upgrade-Baum (Reiter pro Ast), Ur-Altar (Talente), Schmiede, Rucksack, Mühle, Garage, Zonen-Weg, Hain.
## Alles andere einer Station (Schleifstein, Runen, Waffen, Markt ...) bleibt im alten Blatt hinter "Mehr".

var main: Node
const ORTE := ["upgbaum", "altar", "schmiede", "rucksack", "muehle", "garage", "weg", "hain", "hacke", "posten"]  # Update 115: Erz-Bank (Spitzhacke)
const INK := Color(0.24, 0.14, 0.06)
const GRUEN := Color(0.18, 0.48, 0.12)
const ROT := Color(0.6, 0.22, 0.1)
const REICH := 11.0

var art := ""            # welches Fenster gerade offen ist ("" = keins)
var anker := Vector3.ZERO
var tab := 0
var mehr := false        # true: das alte Blatt dieser Station zeigen
var panel: PanelContainer
var linie: Control
var inhalt: VBoxContainer
var blitz := ""          # Kachel, die gerade gekauft wurde (hüpft beim Neuaufbau)
var hover := ""          # Upgrade unter der Maus (der Baum lässt seinen Juwel pulsieren)
var pop := 1.0           # Aufklapp-Animation


func hat(kind: String) -> bool:
	return ORTE.has(kind) and not mehr


## aus main.open_overlay: das Fenster gehört zu diesem Ort
func oeffnen(kind: String, wo: Vector3) -> void:
	if kind != art:
		tab = 0 if kind != "upgbaum" else tab
	art = kind
	anker = wo
	_bauen()
	fuellen()
	panel.pivot_offset = Vector2.ZERO
	pop = 0.6
	panel.modulate.a = 0.0
	var tw := panel.create_tween().set_parallel()
	tw.tween_property(self, "pop", 1.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.14)
	main.play_sfx("pop", null, -6.0, 0.75)


## Wo das Fenster hängt: am eigenen Baum, sonst an der Station; von weit weg geöffnet: vor dem Spieler
var frei := false

func anker_fuer(kind: String) -> Vector3:
	var lp = main.local_player
	var p: Vector3 = lp.global_position if lp else Vector3.ZERO
	var w = null
	if kind == "upgbaum" and main.meinbaum:
		w = main.meinbaum.mein_pos()
		if w != null:
			w += Vector3(0, 3.4, 0)
	elif kind == "hacke" and main.welt6:
		w = main.welt6.hacke.bank_pos() + Vector3(0, 2.0, 0)
	elif kind == "posten" and main.draussen:  # Update 122
		w = main.draussen.posten.anker()
	elif main.station_pos.has(kind):
		w = main.station_pos[kind] + Vector3(0, 2.4, 0)
	frei = w == null or main._flat(w).distance_to(main._flat(p)) > REICH - 1.0
	if frei and lp and lp.cam:
		return lp.cam.global_position - lp.cam.global_transform.basis.z * 3.0 + lp.cam.global_transform.basis.x * -1.2
	return w


func schliessen() -> void:
	art = ""
	mehr = false
	hover = ""
	if panel:
		panel.visible = false
	if linie:
		linie.visible = false


func _bauen() -> void:
	if panel != null:
		panel.visible = true
		linie.visible = true
		return
	linie = Control.new()
	linie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linie.set_anchors_preset(Control.PRESET_FULL_RECT)
	linie.draw.connect(_faden)
	main.ui_root.add_child(linie)
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()  # Holzbrett mit dunklem Rand
	sb.bg_color = Color(0.5, 0.32, 0.16)
	sb.border_color = Color(0.22, 0.12, 0.05)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(4, 6)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	main.ui_root.add_child(panel)
	inhalt = VBoxContainer.new()
	inhalt.add_theme_constant_override("separation", 10)
	panel.add_child(inhalt)


## Faden vom Fenster zum Ding, mit Nagelkopf am Ding
func _faden() -> void:
	if art == "" or panel == null or not panel.visible:
		return
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(anker):
		return
	var sp: Vector2 = cam.unproject_position(anker) / main.get_window().content_scale_factor
	var r := Rect2(panel.position, panel.size * panel.scale)
	var von := Vector2(r.position.x if sp.x < r.get_center().x else r.end.x, clampf(sp.y, r.position.y + 30.0, r.end.y - 30.0))
	linie.draw_line(von, sp, Color(0.22, 0.12, 0.05), 6.0, true)
	linie.draw_line(von, sp, Color(0.85, 0.66, 0.38), 3.0, true)
	linie.draw_circle(sp, 9.0, Color(0.22, 0.12, 0.05))
	linie.draw_circle(sp, 6.0, Color(1.0, 0.8, 0.3))
	linie.draw_circle(von, 7.0, Color(0.22, 0.12, 0.05))


func _process(delta: float) -> void:
	if art == "" or panel == null:
		return
	if main.overlay_kind != art or mehr:
		schliessen()
		return
	var lp = main.local_player
	if frei and lp and lp.cam:
		anker = lp.cam.global_position - lp.cam.global_transform.basis.z * 3.0 - lp.cam.global_transform.basis.x * 1.2
	elif lp and main._flat(lp.global_position).distance_to(main._flat(anker)) > REICH:
		main.open_overlay("")  # weggegangen: Fenster klappt zu
		return
	_folgen(delta)
	linie.queue_redraw()


## Pyramiden-Prinzip: das Fenster hängt rechts (oder links) neben dem Ding und wandert mit
func _folgen(delta: float) -> void:
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam == null:
		return
	var platz: Vector2 = main.ui_root.size - Vector2(40, 190)  # passt immer auf den Schirm (kleine Fenster, viele Kacheln)
	var sk: float = clampf(minf(main.menu_s(), minf(platz.x / maxf(panel.size.x, 1.0), platz.y / maxf(panel.size.y, 1.0))), 0.35, 3.0)
	panel.scale = Vector2.ONE * sk * pop
	var groesse: Vector2 = panel.size * sk
	if pop >= 0.999 and panel.position != Vector2.ZERO:  # Adrian: Fenster steht still, sobald es aufgeklappt ist (sonst wandert es beim Klicken weg)
		panel.position = panel.position.clamp(Vector2(16, 70), main.ui_root.size - groesse - Vector2(16, 110))
		return
	var ziel := Vector2(main.ui_root.size.x - groesse.x - 40.0, (main.ui_root.size.y - groesse.y) * 0.5)
	if not cam.is_position_behind(anker):
		var sp: Vector2 = cam.unproject_position(anker) / main.get_window().content_scale_factor
		ziel = Vector2(sp.x + 90.0, sp.y - groesse.y * 0.5)
		if ziel.x + groesse.x > main.ui_root.size.x - 16.0:
			ziel.x = sp.x - 90.0 - groesse.x
	ziel = ziel.clamp(Vector2(16, 70), main.ui_root.size - groesse - Vector2(16, 110))
	panel.position = panel.position.lerp(ziel, minf(1.0, delta * 10.0)) if panel.position != Vector2.ZERO else ziel


# ================================================================ Inhalt

func fuellen() -> void:
	if art == "" or inhalt == null:
		return
	for c in inhalt.get_children():
		inhalt.remove_child(c)
		c.queue_free()
	var kopf := _kopf()
	var eintraege: Array = []
	var mehr_text := ""
	match art:
		"upgbaum":
			_reiter()
			var st: String = main.stationen.KAT_ST[tab]
			eintraege.append(_ausbau(st))
			for k in main.UPGRADES:
				if int(main.UPGRADES[k][0]) == tab:
					eintraege.append(_upgrade(k))
		"altar":
			for k in main.TALENT_ICON:
				eintraege.append(_talent(k))
			mehr_text = "Prestige & Saison"
		"schmiede":
			eintraege.append(_werkzeug())
			eintraege.append(_ausbau("schmiede"))
			mehr_text = "Schleifstein, Äxte, Runen, Waffen"
		"rucksack":
			eintraege.append(_stufe("bag", "st_rucksack", "Rucksack", main.bag_level, main.up_cap(), "Platz für Stämme", str(main.bag_cap()), str(main.bag_cap() + 2), main.bag_price()))
			eintraege.append(_ausbau("rucksack"))
		"muehle":
			eintraege.append(_stufe("mill", "st_muehle", "Sägemühle", main.mill_level, main.up_cap(), "Holzpreis", "x%.2f" % main.mill_mult(), "x%.2f" % main.mill_mult_at(main.mill_level + 1), main.mill_price()))
			eintraege.append(_ausbau("muehle"))
			if main.unlocked_zone >= 2:
				mehr_text = "Holz-Markt"
		"garage":
			eintraege.append(_stufe("magnet", "st_werkstatt", "Holz-Magnet", main.magnet_level, mini(10, main.up_cap()), "Reichweite", "%d m" % int(main.magnet_r()), "%d m" % int(main.magnet_r() + 1.6), main.magnet_price(), 10))
			var pl: int = main.papagei_lvl()
			eintraege.append(_stufe("papagei", "papagei", "Papagei Paco", pl, main.PARROT_MAX, "Holt Holz alle", ("%.1f s" % main.parrot_interval(pl)) if pl > 0 else "–", "%.1f s" % main.parrot_interval(pl + 1), main.papagei_price()))
			eintraege.append(_ausbau("garage"))
			mehr_text = "Laster & Transport"
		"weg":
			eintraege.append(_zone())
		"hain":
			eintraege.append(_hain())
		"hacke":
			if main.welt6:
				eintraege = main.welt6.hacke.eintraege()
		"posten":
			eintraege.append(main.draussen.posten.eintrag())
	var grid := GridContainer.new()
	grid.columns = 2 if eintraege.size() > 1 else 1
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	inhalt.add_child(grid)
	for e in eintraege:
		_kachel(grid, e)
	var fuss := HBoxContainer.new()
	fuss.add_theme_constant_override("separation", 10)
	inhalt.add_child(fuss)
	var hint := _label(fuss, 14, Color(1.0, 0.9, 0.7))
	hint.text = "[E] oder Esc: zuklappen"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if mehr_text != "":
		var b: Button = main._btn(fuss, "%s  ▸" % mehr_text, true, func():
			var k := art
			schliessen()
			mehr = true  # gleiche Station, aber das alte Blatt (bis das Fenster zugeht)
			main.open_overlay(k))
		b.custom_minimum_size = Vector2(0, 44)
	kopf.queue_sort()
	panel.size = Vector2.ZERO
	panel.reset_size.call_deferred()


func _label(parent: Node, size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


## Kopf-Schild: Medaillon, Titel, Sterne/Info, Geld-Plakette
func _kopf() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	inhalt.add_child(h)
	var titel := ""
	var unter := ""
	var icon := ""
	match art:
		"upgbaum":
			titel = "Mein Upgrade-Baum"
			unter = "Jeder Kauf lässt einen Juwel an deinem Ast wachsen"
			icon = "st_erfinder"
		"altar":
			titel = "Ur-Altar  ·  Talente"
			unter = "%d goldene Sägeblätter  ·  %d Punkte frei" % [main.blades, main.talent_points()]
			icon = "ur_blatt"
		"weg":
			titel = "Zonen-Weg"
			unter = "Zone %d von %d" % [main.unlocked_zone, main.MAX_ZONE]
			icon = "tool0"
		"hain":
			titel = "Ewiger Hain"
			icon = "st_huette"
		"hacke":
			var hk = main.welt6.hacke if main.welt6 else null
			titel = "Erz-Bank  ·  Spitzhacke"
			unter = ("Hacken-Stufe %d  ·  %d / %d Erfahrung" % [hk.stufe(), int(hk.xp()), int(hk.xp_fuer(hk.stufe() + 1))]) if hk else ""
			icon = "wz_spitzhacke"
		"posten":
			var pz: int = main.draussen.posten.aktiv_z
			titel = "Außenposten"
			unter = "Zone %d: %s" % [pz, main.ZONES[pz].name]
			icon = "st_truhe"
		_:
			titel = main.BUILDINGS[art].name if main.BUILDINGS.has(art) else art.capitalize()
			if main.stationen.KAT_ST.has(art):
				var lv: int = main.stationen.stufe(art)
				unter = "Station " + "★".repeat(lv) + "☆".repeat(main.stationen.MAX_STUFE - lv)
			icon = "st_" + art
	h.add_child(_medaillon(icon, Color(1.0, 0.8, 0.35), 64))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var t := _label(v, 28, Color(1.0, 0.93, 0.75))
	t.text = titel.to_upper()
	t.add_theme_font_override("font", main.font_bold)
	t.add_theme_constant_override("outline_size", 8)
	t.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.03))
	if unter != "":
		_label(v, 16, Color(1.0, 0.85, 0.55)).text = unter
	var geld := PanelContainer.new()  # Plakette mit dem Team-Geld
	geld.add_theme_stylebox_override("panel", _rund(Color(0.25, 0.14, 0.05), Color(0.95, 0.72, 0.25), 14, 3))
	geld.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(geld)
	var gl := _label(geld, 20, Color(1.0, 0.85, 0.3))
	gl.text = ("%d Punkte" % main.talent_points()) if art == "altar" else ("● " + main.fmt(main.money))
	return h


## Reiter = Äste des Baums, jeder in seiner Juwel-Farbe
func _reiter() -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	inhalt.add_child(r)
	for g in main.UPG_CATS.size():
		var kann := 0
		for k in main.UPGRADES:
			if int(main.UPGRADES[k][0]) == g and main.upg_lock(k) == "" and main.money >= main.upg_price(k):
				kann += 1
		var farbe: Color = main.meinbaum.FARBE[g]
		var b := Button.new()
		b.text = ("%s  %d" % [main.UPG_CATS[g], kann]) if kann > 0 else str(main.UPG_CATS[g])
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", INK if g == tab else Color(1, 0.93, 0.8))
		b.add_theme_color_override("font_hover_color", INK)
		for s in ["normal", "hover", "pressed", "focus"]:
			var sb := _rund(farbe.lerp(Color(1, 0.97, 0.88), 0.55) if (g == tab or s == "hover") else farbe.darkened(0.45), farbe.darkened(0.6) if g != tab else Color(0.22, 0.12, 0.05), 12, 3 if g == tab else 2)
			sb.content_margin_left = 10
			sb.content_margin_right = 10
			sb.content_margin_top = 6
			sb.content_margin_bottom = 6
			if s == "focus":
				sb.draw_center = false
				sb.border_color = Color(0, 0, 0, 0)
			b.add_theme_stylebox_override(s, sb)
		b.pressed.connect(func():
			tab = g
			main.play_sfx("klack", null, -10.0, 1.3)
			fuellen())
		r.add_child(b)


func _rund(bg: Color, rand: Color, radius: int, breite: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = rand
	sb.set_border_width_all(breite)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _medaillon(icon: String, farbe: Color, gr: int) -> PanelContainer:
	var m := PanelContainer.new()
	var sb := _rund(farbe.lerp(Color(1, 0.96, 0.85), 0.55), Color(0.22, 0.12, 0.05), gr / 2, 4)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	m.add_theme_stylebox_override("panel", sb)
	m.custom_minimum_size = Vector2(gr, gr)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tr := TextureRect.new()
	tr.texture = main.icon_tex(icon)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(tr)
	return m


## Eine Kachel: Medaillon | Name, Perlen, Wirkung vorher -> nachher | Preis-Knopf
func _kachel(parent: Node, e: Dictionary) -> void:
	var lock: String = e.get("lock", "")
	var fertig := lock == "MAX"
	var k := PanelContainer.new()
	k.add_theme_stylebox_override("panel", main.ui_sb("card_max" if fertig else ("card" if lock == "" else "card_off"), Vector4(30, 30, 30, 30), Vector4(14, 12, 14, 12)))
	k.custom_minimum_size = Vector2(360, 0)
	parent.add_child(k)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	k.add_child(h)
	h.add_child(_medaillon(e.icon, e.get("farbe", Color(1.0, 0.75, 0.3)), 68))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var n := _label(v, 20, INK)
	n.text = e.name
	n.add_theme_font_override("font", main.font_bold)
	n.add_theme_constant_override("outline_size", 0)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(230, 0)
	var perlen := Control.new()
	perlen.custom_minimum_size = Vector2(230, 16)
	perlen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perlen.draw.connect(_perlen.bind(perlen, int(e.stufe), int(e.max), int(e.get("cap", e.max)), e.get("farbe", Color(1.0, 0.75, 0.3))))
	v.add_child(perlen)
	var tx := RichTextLabel.new()
	tx.bbcode_enabled = true
	tx.fit_content = true
	tx.scroll_active = false
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tx.custom_minimum_size = Vector2(230, 0)
	tx.add_theme_color_override("default_color", INK)
	tx.add_theme_font_size_override("normal_font_size", 15)
	tx.add_theme_font_size_override("bold_font_size", 16)
	var s: String = str(e.get("effekt", "")).replace("[", "(").replace("]", ")")
	if str(e.get("nachher", "")) != "" and not fertig:
		s += "\n%s  [b][color=#2f7a1f]→ %s[/color][/b]" % [e.get("vorher", ""), e.nachher]
	tx.text = s
	v.add_child(tx)
	var unten := HBoxContainer.new()
	v.add_child(unten)
	if fertig:
		var l := _label(unten, 17, GRUEN)
		l.text = "Fertig ausgebaut!"
		l.add_theme_font_override("font", main.font_bold)
	elif lock != "":
		var l := _label(unten, 15, ROT)
		l.text = lock
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(250, 0)
	else:
		var kann: bool = e.get("kann", false)
		var teuer: bool = e.get("teuer", false) and kann
		var kauf: Callable = e.kaufen
		var id: String = e.get("id", "")
		var b: Button = main._btn(unten, ("Halten  %s" if teuer else "Kaufen  %s") % e.preis, kann, (func(): pass) if teuer else func():
			blitz = id
			main.play_sfx("buy", null, -6.0, 1.1)
			kauf.call())
		b.custom_minimum_size = Vector2(190, 46)
		if teuer and main.menues:
			main.menues.hold(b, func():
				blitz = id
				kauf.call())
		if not kann:
			var fehlt := _label(unten, 14, ROT)
			fehlt.text = str(e.get("fehlt", ""))
	var id2: String = e.get("id", "")
	k.mouse_entered.connect(func(): hover = id2)
	if id2 != "" and id2 == blitz:  # gerade gekauft: Kachel hüpft und leuchtet
		blitz = ""
		k.pivot_offset = Vector2(195, 50)
		k.scale = Vector2(1.08, 1.08)
		k.modulate = Color(1.4, 1.3, 0.9)
		var tw := k.create_tween().set_parallel()
		tw.tween_property(k, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(k, "modulate", Color.WHITE, 0.5)


## Stufen-Perlen: voll = gekauft, Ring = jetzt möglich, blass = braucht mehr Sterne an der Station
func _perlen(c: Control, stufe: int, mx: int, cap: int, farbe: Color) -> void:
	if mx <= 0:
		return
	if mx > 12:  # viele Stufen: Balken mit Kerben
		var w := 180.0
		c.draw_rect(Rect2(0, 3, w, 11), Color(0.3, 0.2, 0.1, 0.35))
		c.draw_rect(Rect2(0, 3, w * float(cap) / float(mx), 11), Color(0.3, 0.2, 0.1, 0.25))
		c.draw_rect(Rect2(0, 3, w * float(stufe) / float(mx), 11), farbe.darkened(0.1))
		for i in range(1, mx):
			c.draw_line(Vector2(w * i / mx, 3), Vector2(w * i / mx, 14), Color(0.25, 0.14, 0.06, 0.35), 1.0)
		c.draw_rect(Rect2(0, 3, w, 11), Color(0.25, 0.14, 0.06), false, 2.0)
		c.draw_string(main.font_bold, Vector2(w + 8, 14), "%d/%d" % [stufe, mx], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)
		return
	for i in mx:
		var p := Vector2(8 + i * 19, 8)
		if i < stufe:
			c.draw_circle(p, 7.0, Color(0.22, 0.12, 0.05))
			c.draw_circle(p, 5.0, farbe)
			c.draw_circle(p + Vector2(-1.5, -1.5), 1.6, Color(1, 1, 1, 0.8))
		elif i < cap:
			c.draw_arc(p, 6.0, 0, TAU, 16, Color(0.22, 0.12, 0.05), 2.0)
		else:
			c.draw_arc(p, 5.0, 0, TAU, 12, Color(0.3, 0.2, 0.1, 0.3), 1.5)


# ================================================================ Einträge

func _fehlt(preis: float) -> String:
	return "" if main.money >= preis else "fehlen %s" % main.fmt(preis - main.money)


func _upgrade(k: String) -> Dictionary:
	var d: Array = main.UPGRADES[k]
	var p: float = main.upg_price(k)
	var lock: String = main.upg_lock(k)
	return {"id": k, "icon": d[3], "name": d[1], "stufe": main.u(k), "max": int(d[4]), "cap": main.stationen.cap(k), "effekt": "%s pro Stufe" % d[2],
		"farbe": main.meinbaum.FARBE[int(d[0])], "lock": lock, "kann": main.money >= p, "preis": main.fmt(p), "fehlt": _fehlt(p),
		"teuer": p > 1000.0 and p >= main.money * 0.5, "kaufen": func(): main.req_upg.rpc_id(1, k)}


func _ausbau(st: String) -> Dictionary:
	var S = main.stationen
	var lv: int = S.stufe(st)
	var lock: String = S.ausbau_lock(st)
	if lv >= S.MAX_STUFE:
		lock = "MAX"
	var h: int = S.ST_HOLZ[mini(lv + 1, S.MAX_STUFE)]
	var p: float = S.ausbau_preis(st)
	var kann: bool = main.wood_store >= h and main.money >= p
	return {"id": "st_" + st, "icon": "st_" + st, "name": "%s ausbauen" % main.BUILDINGS[st].name, "stufe": lv, "max": S.MAX_STUFE,
		"effekt": "Mehr Stufen für die Upgrades dieses Astes, die echte Station wächst", "vorher": "★".repeat(lv), "nachher": "★".repeat(mini(lv + 1, S.MAX_STUFE)),
		"farbe": Color(1.0, 0.8, 0.35), "lock": lock, "kann": kann, "preis": "%d Holz + %s" % [h, main.fmt(p)],
		"fehlt": "" if kann else ("fehlt Holz im Lager" if main.wood_store < h else _fehlt(p)), "kaufen": func(): S.req_ausbau.rpc_id(1, st)}


func _talent(k: String) -> Dictionary:
	var t: Dictionary = main.TALENTS[k]
	var lock := ""
	if main.tal(k) >= int(t.max):
		lock = "MAX"
	elif not main.talent_open(k):
		lock = "Erst %s lernen" % main.TALENTS[main.TALENT_REQ[k]].name
	var kosten: int = main.talent_cost(k)
	return {"id": "t_" + k, "icon": main.TALENT_ICON[k], "name": t.name, "stufe": main.tal(k), "max": int(t.max), "effekt": "%s pro Stufe" % t.desc,
		"farbe": Color(1.0, 0.78, 0.2), "lock": lock, "kann": main.talent_points() >= kosten, "preis": "%d Punkte" % kosten,
		"fehlt": "" if main.talent_points() >= kosten else "zu wenig Sägeblätter", "kaufen": func(): main.req_talent.rpc_id(1, k)}


## Einfache Stufen-Sachen der Stationen (Rucksack, Mühle, Magnet, Papagei)
func _stufe(kind: String, icon: String, name: String, lv: int, cap: int, was: String, vorher: String, nachher: String, preis: float, mx := -1) -> Dictionary:
	var lock := ""
	if mx > 0 and lv >= mx:
		lock = "MAX"
	elif lv >= cap:
		lock = "Nächste Zone bringt 5 neue Stufen" if main.unlocked_zone < main.MAX_ZONE else "MAX"
	return {"id": kind, "icon": icon, "name": name, "stufe": lv, "max": mx if mx > 0 else cap, "cap": cap, "effekt": was, "vorher": vorher, "nachher": nachher,
		"lock": lock, "kann": main.money >= preis, "preis": main.fmt(preis), "fehlt": _fehlt(preis), "teuer": preis > 1000.0 and preis >= main.money * 0.5,
		"kaufen": func(): main.req_buy.rpc_id(1, kind)}


func _werkzeug() -> Dictionary:
	var neu: bool = main.tool_schritt(main.tool_level) == "Neue Axt"  # Schleifen -> Veredeln -> neue Axt
	var e := _stufe("tool", main._shop_icon("tool"), "Werkzeug: " + main.tool_name(), main.tool_level, main.up_cap(),
		"%s%s. Schaden pro Schlag" % [main.tool_kauf_name(), ", dazu schneller hacken" if neu else ""], main.fmt(main.tool_dmg()), main.fmt(main.tool_dmg_naechst()), main.tool_price())
	if e.lock == "" and main.tool_ziel(main.tool_level) > main.up_cap():  # der ganze Sprung muss in die Zone passen
		e.lock = "%s gibt es in der nächsten Zone" % main.tool_kauf_name()
	if main.tool_ziel(main.tool_level) >= main.sbau.STUFE and not main.sbau.fertig():
		e.lock = "Die Kettensäge kauft man nicht: bau sie an der Säge-Werkbank in der Handwerker-Gasse!"
	if main.schmiede2:  # Update 106: an der Schmiede schmiedet man selbst (Esse, Amboss, Wasser, Schleifstein)
		e.kaufen = func(): main.schmiede2.starten("tool")
	return e


func _zone() -> Dictionary:
	var z: int = main.unlocked_zone
	if z >= main.MAX_ZONE:
		return {"id": "zone", "icon": "tool0", "name": "Alle Zonen offen", "stufe": z, "max": main.MAX_ZONE, "effekt": "", "lock": "MAX"}
	var nz := z + 1
	var p: float = main.zone_kosten(nz)
	var lk := ("Ab Holzfäller-Level %d" % main.lvl_fuer_zone(nz)) if main.lvl_fehlt(nz) > 0 else ""
	if lk == "" and main.waechter.blockiert(nz):
		lk = "Erst den Wächter fällen"
	return {"id": "zone", "icon": "tool0", "name": "Zone %d: %s" % [nz, main.ZONES[nz].name], "stufe": z, "max": main.MAX_ZONE,
		"effekt": "Neue Holzart %s, dickere Bäume. Holz pro Stamm" % main.ZONES[nz].wood, "vorher": main.fmt(main.zone_value(z)), "nachher": main.fmt(main.zone_value(nz)),
		"lock": lk, "kann": main.money >= p, "preis": main.fmt(p), "fehlt": _fehlt(p), "teuer": p > 1000.0 and p >= main.money * 0.5,
		"kaufen": func(): main.req_buy.rpc_id(1, "zone")}


func _hain() -> Dictionary:
	var lock := ""
	if main.hain_open:
		lock = "MAX"
	elif main.unlocked_zone < 4:
		lock = "Ab Zone 4"
	var p: float = main.HAIN_PRICE * main.geld_s()
	return {"id": "hain", "icon": "st_huette", "name": "Ewigen Hain freischalten", "stufe": 1 if main.hain_open else 0, "max": 1,
		"effekt": "Bambus, der nach 40 Sekunden nachwächst (60 % vom Holzwert deiner besten Zone)", "lock": lock, "kann": main.money >= p,
		"preis": main.fmt(p), "fehlt": _fehlt(p), "kaufen": func(): main.req_buy.rpc_id(1, "hain")}
