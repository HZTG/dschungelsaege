extends Node
## Update 105 Upgrade-Fenster (Adrian 22:39: "Upgrade Fenster wie in dem Pyramiden Spiel nur in dem Style von dem Spiel
## hier und das überall wo Sachen zu Upgraden sind außer die Werkbank und Waffen").
## Pyramiden-Prinzip: das Fenster klappt NEBEN dem Ding auf, das man verbessert, ein Faden zeigt darauf.
## Neuer Aufbau (Adrian: "Upgrade-Fenster größer und klarer"): immer genau EINE Sache groß im Bild. Oben eine Reihe
## Symbole zum Auswählen, darunter eine Papier-Karte: großes Symbol, Name, Stufe, JETZT -> DANACH, Preis (grün = reicht,
## rot = fehlt noch) und ein großer Knopf, der sofort beim Drücken kauft. Das Fenster wächst mit dem Bildschirm mit.
## Neue Sachen anbieten: in fuellen() einen Eintrag anhängen (Felder siehe _stufe / _ausbau), die Karte macht den Rest.
## Orte: eigener Upgrade-Baum (Reiter pro Ast), Ur-Altar (Talente), Schmiede, Rucksack, Mühle, Garage, Zonen-Weg, Hain.
## Alles andere einer Station (Schleifstein, Runen, Waffen, Markt ...) bleibt im alten Blatt hinter "Mehr".

var main: Node
const ORTE := ["upgbaum", "altar", "schmiede", "rucksack", "muehle", "garage", "weg", "hain", "hacke", "posten"]  # Update 115: Erz-Bank (Spitzhacke)
const INK := Color(0.24, 0.14, 0.06)
const GRUEN := Color(0.18, 0.48, 0.12)
const ROT := Color(0.6, 0.22, 0.1)
const REICH := 11.0
const MUENZE := preload("res://ui/coin.png")

var art := ""            # welches Fenster gerade offen ist ("" = keins)
var anker := Vector3.ZERO
var tab := 0
var mehr := false        # true: das alte Blatt dieser Station zeigen
var panel: PanelContainer
var linie: Control
var inhalt: VBoxContainer
var blitz := ""          # Kachel, die gerade gekauft wurde (hüpft beim Neuaufbau)
var hover := ""          # Upgrade unter der Maus (der Baum lässt seinen Juwel pulsieren)
var mass := Vector2.ZERO # Größe des Fensters, wenn alles fertig umgebrochen ist
var misst := 0           # so viele Bilder nach dem Neuaufbau gilt noch die alte Größe
var pop := 1.0           # Aufklapp-Animation
var wahl := {}           # Fenster (und Ast) -> id der großen Karte
var geld_lbl: Label      # Team-Geld im Kopf, läuft zwischen zwei Neubauten mit (fenstertakt.gd)
var kauf_ms := 0         # letzter Kauf-Druck (kein Doppel-Kauf aus Versehen)
var schrift: Font        # gestochen scharf in jeder Größe (4K)
var schrift_fett: Font
var schrift_fein := 0.0
const KNOPF := 96.0      # Handy: das Fenster wird danach noch etwas verkleinert, übrig bleiben gut 7,5 mm
const BREIT := 700.0     # Innenbreite bei 720 Zeilen Bildschirm-Höhe
const BREIT_HANDY := 880.0  # Handy quer: Platz ist da, so passt größere Schrift in die sieben Reiter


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
	main.play_sfx("papier", null, -2.0, 0.8)


## Wo das Fenster hängt: am eigenen Baum, sonst an der Station; von weit weg geöffnet: vor dem Spieler
var frei := false
var unterwegs := false   # mit der Holztafel geöffnet: der Affen-Lehrer steht daneben, Axt, Rucksack und Ausbauten fehlen

func anker_fuer(kind: String) -> Vector3:
	var lp = main.local_player
	var p: Vector3 = lp.global_position if lp else Vector3.ZERO
	var w = null
	if kind == "upgbaum" and unterwegs and main.holztafel.lehrer_pos() != Vector3.INF:
		w = main.holztafel.lehrer_pos()
	elif kind == "upgbaum" and main.meinbaum:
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
	schrift = _scharf(main.ui_root.get_theme_default_font())
	schrift_fett = _scharf(main.font_bold)
	var th: Theme = main.guistil.stil_theme().duplicate()  # Knöpfe wie in den anderen Holz-Fenstern
	th.default_font = schrift
	th.set_font("font", "Button", schrift_fett)
	panel.theme = th
	panel.add_theme_stylebox_override("panel", main.guistil.brett())
	main.ui_root.add_child(panel)
	inhalt = VBoxContainer.new()
	inhalt.add_theme_constant_override("separation", 6 if main.mobile else 10)
	panel.add_child(inhalt)


## Eigene Kopie der Schrift: _folgen stellt ihre Auflösung auf die Fenster-Größe, so bleibt sie auch in 4K scharf
func _scharf(f: Font) -> Font:
	var ff := f as FontFile
	return ff.duplicate() if ff else f


## Während des Kamera-Blicks aufs neue Teil (ausbau.gd) macht das Fenster Platz
func pause(an: bool) -> void:
	if panel:
		panel.visible = not an and art != ""
		linie.visible = panel.visible


## Faden vom Fenster zum Ding, mit Nagelkopf am Ding
func _faden() -> void:
	if art == "" or panel == null or not panel.visible:
		return
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(anker):
		return
	var sp: Vector2 = cam.unproject_position(anker) - main.ui_root.global_position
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
	var ecke := Vector2(116 if main.mobile else 16, 70)  # am Handy steht links oben der Zurück-Knopf
	if misst > 0 and mass != Vector2.ZERO:  # frisch gefüllt sind die Texte ein Bild lang viel zu hoch, das Fenster zuckte jede Sekunde klein
		misst -= 1
	else:
		mass = panel.size
	var platz: Vector2 = main.ui_root.size - Vector2(ecke.x + 24.0, 86 if main.mobile else 100)  # passt immer auf den Schirm (kleine Fenster, viele Kacheln)
	var gr: float = main.menu_s() * main.ui_root.size.y / 720.0  # auf jedem Bildschirm gleich groß im Bild
	var sk: float = clampf(minf(gr, minf(platz.x / maxf(mass.x, 1.0), platz.y / maxf(mass.y, 1.0))), 0.35, 6.0)
	panel.scale = Vector2.ONE * sk * pop
	var fein := ceilf(sk * main.get_window().content_scale_factor * 2.0) * 0.5
	if fein != schrift_fein:
		schrift_fein = fein
		for f in [schrift, schrift_fett]:
			if f is FontFile:
				f.oversampling = fein
	if panel.get_index() < panel.get_parent().get_child_count() - 1:  # Meldungen laufen hinter dem Fenster, nie quer über den Text
		linie.move_to_front()
		panel.move_to_front()
	var groesse: Vector2 = mass * sk
	var ende: Vector2 = (main.ui_root.size - groesse - Vector2(16, 20)).max(ecke)  # winziges Spielfenster: nicht hin und her springen
	if pop >= 0.999 and panel.position != Vector2.ZERO:  # Adrian: Fenster steht still, sobald es aufgeklappt ist (sonst wandert es beim Klicken weg)
		panel.position = panel.position.clamp(ecke, ende)
		return
	var ziel := Vector2(main.ui_root.size.x - groesse.x - 40.0, (main.ui_root.size.y - groesse.y) * 0.5)
	if not cam.is_position_behind(anker):
		var sp: Vector2 = cam.unproject_position(anker) - main.ui_root.global_position
		ziel = Vector2(sp.x + 90.0, sp.y - groesse.y * 0.5)
		if ziel.x + groesse.x > main.ui_root.size.x - 16.0:
			ziel.x = sp.x - 90.0 - groesse.x
	ziel = ziel.clamp(ecke, ende)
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
			if not unterwegs:
				tab = mini(tab, main.UPG_CATS.size() - 1)
				eintraege.append(_ausbau(main.stationen.KAT_ST[tab]))
			elif tab == main.UPG_CATS.size():
				eintraege = _kraefte()
			for k in main.UPGRADES:
				if int(main.UPGRADES[k][0]) == tab and not (unterwegs and k == "taschen"):
					eintraege.append(_upgrade(k))
		"altar":
			for k in main.TALENT_ICON:
				eintraege.append(_talent(k))
			mehr_text = "Neue Runde und Sonderregeln"
		"schmiede":
			eintraege.append(_werkzeug())
			eintraege.append(_ausbau("schmiede"))
			eintraege.append_array(_kraefte(main.unlocked_zone + 3))
			mehr_text = "Schleifstein, Äxte, Runen, Waffen"
		"rucksack":
			eintraege.append(_stufe("bag", "f_rucksack", "Rucksack", main.bag_level, main.up_cap(), "Platz für Stämme", str(main.bag_cap()), str(main.bag_cap() + 2), main.bag_price()))
			eintraege.append(_ausbau("rucksack"))
		"muehle":
			eintraege.append(_stufe("mill", "au_blatt", "Sägemühle", main.mill_level, main.up_cap(), "Holzpreis", "x%.2f" % main.mill_mult(), "x%.2f" % main.mill_mult_at(main.mill_level + 1), main.mill_price()))
			eintraege.append(_ausbau("muehle"))
			if main.unlocked_zone >= 2:
				mehr_text = "Holzmarkt"
		"garage":
			eintraege.append(_stufe("magnet", "au_magnet", "Holz-Magnet", main.magnet_level, mini(10, main.up_cap()), "Reichweite", "%d m" % int(main.magnet_r()), "%d m" % int(main.magnet_r() + 1.6), main.magnet_price(), 10))
			var pl: int = main.papagei_lvl()
			eintraege.append(_stufe("papagei", "papagei", "Papagei Paco", pl, main.PARROT_MAX, "Paco bringt dir Holz. So oft fliegt er los:", ("alle %.1f s" % main.parrot_interval(pl)) if pl > 0 else "noch gar nicht", "alle %.1f s" % main.parrot_interval(pl + 1), main.papagei_price()))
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
	var e := _gewaehlt(eintraege)
	if eintraege.size() > 1:
		_auswahl(eintraege, e)
	_karte(e, eintraege)
	if art == "weg" and main.unlocked_zone < main.MAX_ZONE:
		main.funktionen.aufgaben.vorschau(main.guistil.blatt(inhalt), main.unlocked_zone + 1)
	var fuss := HBoxContainer.new()  # unten wie in allen Fenstern: rechts, wie man es schließt
	inhalt.add_child(fuss)
	if mehr_text != "":
		var b: Button = main._btn(fuss, "%s  ▸" % mehr_text, true, func():
			var k := art
			schliessen()
			mehr = true  # gleiche Station, aber das alte Blatt (bis das Fenster zugeht)
			main.open_overlay(k))
		b.set_meta("finger", KNOPF)
		b.theme_type_variation = "TabButton"
		b.add_theme_font_size_override("font_size", 18)
	if not main.mobile:  # am Handy steht der Zurück-Knopf daneben
		var zu := _label(fuss, 16, Color(0.85, 0.85, 0.78))
		zu.text = "Schließen:  Esc  oder  [E]"
		zu.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		zu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	misst = 2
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
			titel = "Mein Upgrade-Baum" if not unterwegs else "Beim Affen-Lehrer"
			unter = "Mit jedem Kauf wächst dein Ast" if not unterwegs else "Axt und Rucksack verbesserst du nur im Camp."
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
			icon = "st_werkstatt" if art == "garage" else "st_" + art
	h.add_child(main.guistil.medaillon(icon, Color(1.0, 0.8, 0.35), 80))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var schild := PanelContainer.new()  # dieselbe Plakette wie in den anderen Fenstern
	schild.add_theme_stylebox_override("panel", main.guistil.plakette())
	schild.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(schild)
	var t := _label(schild, 30, Color(1.0, 0.93, 0.75))
	t.text = titel.to_upper()
	_fett(t, 350.0)
	t.add_theme_constant_override("outline_size", 8)
	t.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.03))
	if unter != "":
		var ul := _label(v, 17, Color(1.0, 0.85, 0.55))
		ul.text = unter
		ul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var geld := PanelContainer.new()  # Plakette mit dem Team-Geld
	geld.add_theme_stylebox_override("panel", main.guistil.schild(Color(0.2, 0.11, 0.04), Color(0.95, 0.72, 0.25), 14, 4))
	geld.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(geld)
	var gz := HBoxContainer.new()
	geld.add_child(gz)
	gz.add_child(_bild(main.icon_tex("ur_blatt") if art == "altar" else MUENZE, 28))
	var gl := _label(gz, 24, Color(1.0, 0.85, 0.3))
	geld_lbl = gl
	gl.text = geld_text()
	_fett(gl)
	var zu: Button = main._btn(h, "✕", true, func(): main.open_overlay(""))
	zu.add_theme_font_size_override("font_size", 44 if main.mobile else 28)
	zu.theme_type_variation = "GhostButton"
	zu.custom_minimum_size = Vector2(46, 46)
	zu.set_meta("finger", KNOPF)
	zu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return h


func geld_text() -> String:
	return str(main.talent_points()) if art == "altar" else main.fmt(main.money)


## Reiter = Äste des Baums, jeder in seiner Juwel-Farbe
func _breit() -> float:
	return BREIT_HANDY if main.guistil.breitbild() else BREIT


func _reiter() -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	inhalt.add_child(r)
	for g in range(1, main.UPG_CATS.size() + 1) if unterwegs else range(main.UPG_CATS.size()):
		var kann := 0
		for k in main.UPGRADES:
			if int(main.UPGRADES[k][0]) == g and main.upg_lock(k) == "" and main.money >= main.upg_price(k):
				kann += 1
		var farbe: Color = main.meinbaum.FARBE[g] if g < main.UPG_CATS.size() else Color(1.0, 0.6, 0.3)
		var b := Button.new()
		b.set_meta("finger", KNOPF)
		var name: String = main.UPG_CATS[g] if g < main.UPG_CATS.size() else "Kräfte"
		b.text = ("%s  %d" % [name, kann]) if kann > 0 else name
		b.add_theme_font_size_override("font_size", 18 if main.guistil.breitbild() else 16)
		_fett(b, (_breit() - 36.0) / 7.0 - 12.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_color_override("font_color", INK if g == tab else Color(1, 0.93, 0.8))
		b.add_theme_color_override("font_hover_color", INK)
		for s in ["normal", "hover", "pressed", "focus"]:
			var sb := _rund(farbe.lerp(Color(1, 0.97, 0.88), 0.55) if (g == tab or s == "hover") else farbe.darkened(0.45), farbe.darkened(0.6) if g != tab else Color(0.22, 0.12, 0.05), 12, 3 if g == tab else 2)
			sb.content_margin_left = 5
			sb.content_margin_right = 5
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


func _bild(tex: Texture2D, gr: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(gr, gr)
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Fette Schrift; mit breite > 0 wird sie so klein, dass der Text in eine Zeile passt
func _fett(l: Control, breite := 0.0) -> void:
	l.add_theme_font_override("font", schrift_fett)
	var gr: int = l.get_theme_font_size("font_size")
	while breite > 0.0 and gr > 13 and schrift_fett.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x > breite:
		gr -= 1
	l.add_theme_font_size_override("font_size", gr)


# ================================================================ Auswahl und große Karte

func _platz_key() -> String:
	return art + (str(tab) if art == "upgbaum" else "")


## Was groß im Bild steht: das zuletzt Gewählte, sonst das Erste, das man gerade kaufen kann
func _gewaehlt(eintraege: Array) -> Dictionary:
	var id: String = wahl.get(_platz_key(), "")
	for e in eintraege:
		if str(e.get("id", "")) == id:
			return e
	var best: Dictionary = eintraege[0]
	for stufe in ["kann", "offen"]:
		for e in eintraege:
			if str(e.get("lock", "")) == "" and (stufe == "offen" or e.get("kann", false)):
				wahl[_platz_key()] = str(e.id)
				return e
	return best


func _waehlen(id: String) -> void:
	wahl[_platz_key()] = id
	main.play_sfx("holzblock", null, -10.0, 1.0)
	fuellen()


## Reihe großer Symbole: gewählt = golden, grüner Punkt = kaufbar, Schloss-grau = gesperrt
func _auswahl(eintraege: Array, jetzt: Dictionary) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	inhalt.add_child(r)
	for e in eintraege:
		var id: String = e.get("id", "")
		var an: bool = e == jetzt
		var lock: String = e.get("lock", "")
		var b := Button.new()
		b.set_meta("finger", KNOPF)
		b.custom_minimum_size = Vector2(minf(92.0, (_breit() - 6.0 * (eintraege.size() - 1)) / eintraege.size()), 78)
		b.tooltip_text = str(e.name)
		var farbe := Color(1.0, 0.82, 0.4) if an else (Color(0.93, 0.87, 0.74) if lock == "" else (Color(0.98, 0.86, 0.5) if lock == "MAX" else Color(0.62, 0.55, 0.46)))
		for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var sb := _rund(farbe.lightened(0.25) if s == "hover" else farbe, Color(1.0, 0.95, 0.75) if an else Color(0.22, 0.12, 0.05), 12, 5 if an else 3)
			b.add_theme_stylebox_override(s, sb if s != "focus" else StyleBoxEmpty.new())
		var bild := _bild(main.icon_tex(e.icon), 46)
		bild.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_KEEP_SIZE, 7)
		bild.offset_left = -23.0
		bild.offset_right = 23.0
		bild.offset_top = 6.0
		bild.offset_bottom = 52.0
		if lock != "" and lock != "MAX":
			bild.modulate = Color(0.55, 0.5, 0.45, 0.8)
		b.add_child(bild)
		var l := _label(b, 16, INK)
		l.text = "fertig" if lock == "MAX" else "%d/%d" % [int(e.stufe), int(e.max)]
		_fett(l)
		l.add_theme_constant_override("outline_size", 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_top = -25.0
		l.offset_bottom = -4.0
		if lock == "" and e.get("kann", false):
			var p := Panel.new()
			p.add_theme_stylebox_override("panel", _rund(Color(0.35, 0.8, 0.25), Color(0.12, 0.3, 0.06), 9, 3))
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			p.offset_left = -23.0
			p.offset_right = -5.0
			p.offset_top = 5.0
			p.offset_bottom = 23.0
			b.add_child(p)
		b.mouse_entered.connect(func(): hover = id)
		b.pressed.connect(_waehlen.bind(id))
		r.add_child(b)


## Die eine große Karte
func _karte(e: Dictionary, alle: Array) -> void:
	var lock: String = e.get("lock", "")
	var fertig := lock == "MAX"
	var frisch: bool = blitz != "" and str(e.get("id", "")) == blitz
	hover = str(e.get("id", ""))
	var k := PanelContainer.new()
	k.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card_max" if fertig else "card"))
	k.custom_minimum_size = Vector2(_breit(), 0)
	inhalt.add_child(k)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6 if main.mobile else 12)
	k.add_child(v)
	# 1. Was ist es? Großes Symbol, Name, ein Satz, Stufe
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	h.add_child(main.guistil.medaillon(e.icon, e.get("farbe", Color(1.0, 0.75, 0.3)), 96 if main.mobile else 128))
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 6)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var n := _label(t, 30, INK)
	n.text = e.name
	n.add_theme_constant_override("outline_size", 0)
	_fett(n, 500.0)
	if str(e.get("effekt", "")) != "":
		var tx := _label(t, 19, INK.lightened(0.12))
		tx.text = e.effekt
		tx.add_theme_constant_override("outline_size", 0)
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.custom_minimum_size = Vector2(500, 0)
	var perlen := Control.new()
	perlen.custom_minimum_size = Vector2(500, 26)
	perlen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perlen.draw.connect(_perlen.bind(perlen, int(e.stufe), int(e.max), int(e.get("cap", e.max)), e.get("farbe", Color(1.0, 0.75, 0.3))))
	t.add_child(perlen)
	# 2. Was bringt es? JETZT -> DANACH
	if str(e.get("nachher", "")) != "":
		var w := HBoxContainer.new()
		w.add_theme_constant_override("separation", 14)
		v.add_child(w)
		var jetzt := _wert(w, "JETZT", str(e.get("vorher", "")), false)
		if not fertig:
			var pf := _label(w, 44, GRUEN)
			pf.text = "→"
			pf.add_theme_constant_override("outline_size", 0)
			pf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_wert(w, "DANACH", str(e.nachher), true)
		if frisch:  # gerade gekauft: der neue Wert leuchtet auf
			jetzt.modulate = Color(1.5, 1.4, 0.8)
			jetzt.create_tween().tween_property(jetzt, "modulate", Color.WHITE, 0.6)
	blitz = ""
	# 3. Preis und der eine Knopf
	var u := HBoxContainer.new()
	u.add_theme_constant_override("separation", 16)
	u.custom_minimum_size = Vector2(0, 76)
	v.add_child(u)
	if lock != "":
		var l := _label(u, 22, GRUEN if fertig else ROT)
		l.text = "Fertig ausgebaut!" if fertig else lock
		l.add_theme_font_override("font", schrift_fett)
		l.add_theme_constant_override("outline_size", 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var statt: String = e.get("statt", "")  # gesperrt, weil etwas anderes zuerst dran ist: Knopf führt dorthin
		if not fertig and alle.any(func(x): return statt != "" and str(x.get("id", "")) == statt):
			_knopf(u, "Dorthin  ▸", true, _waehlen.bind(statt), false)
		return
	var kann: bool = e.get("kann", false)
	var ks := VBoxContainer.new()
	ks.alignment = BoxContainer.ALIGNMENT_CENTER
	ks.add_theme_constant_override("separation", 2)
	ks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	u.add_child(ks)
	var kz := HBoxContainer.new()
	kz.add_theme_constant_override("separation", 8)
	ks.add_child(kz)
	for c in e.get("kosten", [[null, str(e.preis), kann]]):
		_preis(kz, c)
	if not kann:
		var f := _label(ks, 18, ROT)
		f.text = str(e.get("fehlt", ""))
		f.add_theme_constant_override("outline_size", 0)
		_fett(f, 330.0)
	var kauf: Callable = e.kaufen
	var id: String = e.get("id", "")
	_knopf(u, str(e.get("knopf", "VERBESSERN")) if kann else "Noch zu teuer", kann, func():
		var ms := Time.get_ticks_msec()
		if ms - kauf_ms < 300:
			return
		kauf_ms = ms
		blitz = id
		main.ausbau.bestellen(id)
		main.play_sfx("buy", null, -6.0, 1.1)
		kauf.call(), true)


func _wert(parent: Node, titel: String, wert: String, neu: bool) -> Control:
	var p := PanelContainer.new()
	var sb := _rund(Color(0.82, 0.93, 0.68) if neu else Color(0.88, 0.8, 0.64), Color(0.3, 0.55, 0.16) if neu else Color(0.55, 0.4, 0.22), 12, 4 if neu else 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(290, 66 if main.mobile else 84)
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -4)
	p.add_child(v)
	var farbe := GRUEN if neu else INK
	for z in [[titel, 17], [wert, 34]]:
		var l := _label(v, z[1], farbe)
		l.text = z[0]
		l.add_theme_constant_override("outline_size", 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_fett(l, 262.0)
	return p


## Preis-Schild: [Bild, Text, reicht es?]
func _preis(parent: Node, c: Array) -> void:
	var p := PanelContainer.new()
	var ok: bool = c[2]
	var sb := _rund(Color(0.82, 0.93, 0.68) if ok else Color(0.97, 0.78, 0.68), Color(0.3, 0.55, 0.16) if ok else ROT, 12, 3)
	sb.content_margin_right = 12
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	if c[0] != null:
		h.add_child(_bild(c[0], 32))
	var l := _label(h, 25, GRUEN.darkened(0.15) if ok else ROT)
	l.text = c[1]
	l.add_theme_constant_override("outline_size", 0)
	_fett(l, 150.0)


func _knopf(parent: Node, text: String, an: bool, cb: Callable, haupt: bool) -> void:
	var b: Button = main._btn(parent, text, an, cb)  # löst beim Drücken aus (main._on_node_added)
	b.set_meta("finger", KNOPF)
	b.add_theme_font_size_override("font_size", 27 if haupt and an else 21)
	b.custom_minimum_size = Vector2(290 if haupt else 180, 74)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if haupt and an:
		for s in [["normal", Color(0.42, 0.78, 0.26)], ["hover", Color(0.54, 0.9, 0.34)], ["pressed", Color(0.32, 0.62, 0.18)], ["hover_pressed", Color(0.32, 0.62, 0.18)]]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(s[0]).duplicate()
			sb.bg_color = s[1]
			sb.border_color = Color(0.12, 0.28, 0.06)
			b.add_theme_stylebox_override(s[0], sb)


## Stufen-Perlen: voll = gekauft, Ring = jetzt möglich, blass = braucht mehr Sterne an der Station
func _perlen(c: Control, stufe: int, mx: int, cap: int, farbe: Color) -> void:
	if mx <= 0:
		return
	if mx > 12:  # viele Stufen: Balken mit Kerben
		var w := 380.0
		c.draw_rect(Rect2(0, 5, w, 16), Color(0.3, 0.2, 0.1, 0.3))
		c.draw_rect(Rect2(0, 5, w * minf(1.0, float(cap) / mx), 16), Color(0.3, 0.2, 0.1, 0.25))
		c.draw_rect(Rect2(0, 5, w * minf(1.0, float(stufe) / mx), 16), farbe.darkened(0.1))
		if mx <= 40:
			for i in range(1, mx):
				c.draw_line(Vector2(w * i / mx, 5), Vector2(w * i / mx, 21), Color(0.25, 0.14, 0.06, 0.35), 1.0)
		c.draw_rect(Rect2(0, 5, w, 16), Color(0.25, 0.14, 0.06), false, 2.5)
		c.draw_string(schrift_fett, Vector2(w + 12, 21), "%d / %d" % [stufe, mx], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
		return
	for i in mx:
		var p := Vector2(12 + i * 28, 13)
		if i < stufe:
			c.draw_circle(p, 11.0, Color(0.22, 0.12, 0.05))
			c.draw_circle(p, 8.0, farbe)
			c.draw_circle(p + Vector2(-2.5, -2.5), 2.5, Color(1, 1, 1, 0.8))
		elif i < cap:
			c.draw_arc(p, 9.5, 0, TAU, 20, Color(0.22, 0.12, 0.05), 3.0)
		else:
			c.draw_arc(p, 8.0, 0, TAU, 16, Color(0.3, 0.2, 0.1, 0.3), 2.0)
	c.draw_string(schrift_fett, Vector2(8 + mx * 28 + 8, 20), "%d / %d" % [stufe, mx], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)


# ================================================================ Einträge

func _fehlt(preis: float) -> String:
	return "" if main.money >= preis else "Es fehlen %s Geld" % main.fmt(preis - main.money)


func _geld(p: float) -> Array:
	return [MUENZE, main.fmt(p), main.fen_takt.reicht(p)]


## "+8 % Schaden" und Stufe 3 -> ["+24 %", "+32 %"]; ohne Zahl im Text zählt die Stufe selbst
func _jetzt_danach(txt: String, stufe: int) -> Array:
	var z: Array = main.gh.zahl(txt)
	if z.is_empty():
		return ["Stufe %d" % stufe, "Stufe %d" % (stufe + 1)]
	return [main.gh.gesamt(z, stufe, txt), main.gh.gesamt(z, stufe + 1, txt)]


func _upgrade(k: String) -> Dictionary:
	var d: Array = main.UPGRADES[k]
	var p: float = main.upg_price(k)
	var lock: String = main.upg_lock(k)
	var jd := _jetzt_danach(d[2], main.u(k))
	return {"id": k, "vorher": jd[0], "nachher": jd[1], "kosten": [_geld(p)], "statt": "st_" + main.stationen.station_von(k) if main.u(k) >= main.stationen.cap(k) else str((d[8] + [""])[0]),
		 "icon": d[3], "name": d[1], "stufe": main.u(k), "max": int(d[4]), "cap": main.stationen.cap(k), "effekt": "%s pro Stufe" % d[2],
		"farbe": main.meinbaum.FARBE[int(d[0])], "lock": lock, "kann": main.money >= p, "preis": main.fmt(p), "fehlt": _fehlt(p),
		"kaufen": func(): main.req_upg.rpc_id(1, k)}


## Fähigkeiten: lernen und bis Stufe 5 verbessern (faehig.gd). bis: nur die, die in den nächsten Zonen dran sind
func _kraefte(bis := 99) -> Array:
	return main.ABILITIES.keys().filter(func(k): return int(main.ABILITIES[k].zone) <= bis).map(main.faehig.eintrag)


func _ausbau(st: String) -> Dictionary:
	var S = main.stationen
	var lv: int = S.stufe(st)
	var lock: String = S.ausbau_lock(st)
	if lv >= S.MAX_STUFE:
		lock = "MAX"
	var h: int = S.ST_HOLZ[mini(lv + 1, S.MAX_STUFE)]
	var p: float = S.ausbau_preis(st)
	var kann: bool = main.wood_store >= h and main.money >= p
	return {"id": "st_" + st, "icon": main.ausbau.icon(st, lv + 1), "name": "%s ausbauen" % main.BUILDINGS[st].name, "stufe": lv, "max": S.MAX_STUFE,
		"effekt": ("Neu an der Station: %s. Dazu mehr Stufen für die Upgrades%s." % [main.ausbau.teil_name(st, lv + 1), " und +1 Platz in der Helfer-Crew" if st == "huette" else ""]) if lv < S.MAX_STUFE else "Schöner geht es nicht.",
		"kosten": [[main.icon_tex("st_holzlager"), "%d Holz" % h, main.wood_store >= h], _geld(p)], "knopf": "AUSBAUEN", "vorher": "★".repeat(lv), "nachher": "★".repeat(mini(lv + 1, S.MAX_STUFE)),
		"farbe": Color(1.0, 0.8, 0.35), "lock": lock, "kann": kann, "preis": "%d Holz + %s" % [h, main.fmt(p)],
		"fehlt": "" if kann else ("Es fehlen %d Holz im Lager" % (h - main.wood_store) if main.wood_store < h else _fehlt(p)), "kaufen": func(): S.req_ausbau.rpc_id(1, st)}


func _talent(k: String) -> Dictionary:
	var t: Dictionary = main.TALENTS[k]
	var lock := ""
	if main.tal(k) >= int(t.max):
		lock = "MAX"
	elif not main.talent_open(k):
		lock = "Erst %s lernen" % main.TALENTS[main.TALENT_REQ[k]].name
	var kosten: int = main.talent_cost(k)
	var jd := _jetzt_danach(t.desc, main.tal(k))
	return {"id": "t_" + k, "vorher": jd[0], "nachher": jd[1], "kosten": [[main.icon_tex("ur_blatt"), ("1 Punkt" if kosten == 1 else "%d Punkte" % kosten), main.talent_points() >= kosten]], "knopf": "LERNEN",
		"statt": "t_" + str(main.TALENT_REQ.get(k, "")), "icon": main.TALENT_ICON[k], "name": t.name, "stufe": main.tal(k), "max": int(t.max), "effekt": "%s pro Stufe" % t.desc,
		"farbe": Color(1.0, 0.78, 0.2), "lock": lock, "kann": main.talent_points() >= kosten, "preis": ("1 Punkt" if kosten == 1 else "%d Punkte" % kosten),
		"fehlt": "" if main.talent_points() >= kosten else "Zu wenig Punkte", "kaufen": func(): main.req_talent.rpc_id(1, k)}


## Einfache Stufen-Sachen der Stationen (Rucksack, Mühle, Magnet, Papagei)
func _stufe(kind: String, icon: String, name: String, lv: int, cap: int, was: String, vorher: String, nachher: String, preis: float, mx := -1) -> Dictionary:
	var lock := ""
	if mx > 0 and lv >= mx:
		lock = "MAX"
	elif lv >= cap:
		lock = "Nächste Zone bringt %d neue Stufen" % main.UP_PER_ZONE if main.unlocked_zone < main.MAX_ZONE else "MAX"
	return {"id": kind, "icon": icon, "name": name, "stufe": lv, "max": mx if mx > 0 else cap, "cap": cap, "effekt": was, "vorher": vorher, "nachher": nachher,
		"lock": lock, "kann": main.money >= preis, "preis": main.fmt(preis), "kosten": [_geld(preis)], "fehlt": _fehlt(preis),
		"kaufen": func(): main.req_buy.rpc_id(1, kind)}


func _werkzeug() -> Dictionary:
	var neu: bool = main.tool_schritt(main.tool_level) == "Neue Axt"  # Schleifen -> Veredeln -> neue Axt
	var e := _stufe("tool", main._shop_icon("tool"), "Werkzeug: " + main.tool_name(), main.tool_level, main.axt_cap(),
		"%s%s. Schaden pro Schlag" % [main.tool_kauf_name(), ", dazu schneller hacken" if neu else ""], main.fmt(main.tool_dmg()), main.fmt(main.tool_dmg_naechst()), main.tool_price())
	if main.unlocked_zone in main.AXT_MITTE:
		e.lock = main.axt_zu()
	elif e.lock == "" and main.axt_zu() != "":  # der ganze Sprung muss in die Zone passen
		e.lock = "%s gibt es in der nächsten Zone" % main.tool_kauf_name()
	if main.tool_ziel(main.tool_level) >= main.sbau.STUFE and not main.sbau.fertig():
		e.lock = "Die Kettensäge kauft man nicht: bau sie an der Kettensägen-Bank im Viertel Handwerk!"
	if main.schmiede2:  # Update 106: an der Schmiede schmiedet man selbst (Esse, Amboss, Wasser, Schleifstein)
		e.kaufen = func(): main.schmiede2.starten("tool")
	return e


func _zone() -> Dictionary:
	var z: int = main.unlocked_zone
	if z >= main.MAX_ZONE:
		return {"id": "zone", "icon": "tool0", "name": "Alle Zonen offen", "stufe": z, "max": main.MAX_ZONE, "effekt": "", "lock": "MAX"}
	var nz := z + 1
	var p: float = main.zone_kosten(nz)
	var lk: String = (("Ab Holzfäller-Level %d" if main.season < 2 else "Ab Runden-Level %d") % main.lvl_fuer_zone(nz)) if main.lvl_fehlt(nz) > 0 else ""
	if lk == "" and main.waechter.blockiert(nz):
		lk = "Erst den Wächter fällen"
	return {"id": "zone", "icon": "tool0", "name": tr("Hecke, Stück %d von %d" % [main.hecke_teil() + 1, main.HECKE_TEILE]) if nz == 2 else "Zone %d: %s" % [nz, main.ZONES[nz].name], "stufe": z, "max": main.MAX_ZONE,
		"effekt": "Neue Holzart %s, dickere Bäume. Danach ist vieles billiger. Ein Beispiel, in Stämmen gerechnet:" % main.ZONES[nz].wood,
		"vorher": main.staemme_text(100), "nachher": main.staemme_text(main.staemme_danach(z)),
		"lock": lk, "kann": main.money >= p, "preis": main.fmt(p), "kosten": [_geld(p)], "knopf": "FREISCHLAGEN", "fehlt": _fehlt(p),
		"kaufen": func(): main.req_buy.rpc_id(1, "zone")}


func _hain() -> Dictionary:
	var lock := ""
	if main.hain_open:
		lock = "MAX"
	elif main.unlocked_zone < 4:
		lock = "Ab Zone 4"
	var p: float = main.preis_heute(main.HAIN_PRICE)
	return {"id": "hain", "icon": "st_huette", "name": "Ewiger Hain", "stufe": 1 if main.hain_open else 0, "max": 1,
		"effekt": "Bambus, der in 40 Sekunden nachwächst. Er bringt 60 % vom Holzwert eurer besten Zone.", "lock": lock, "kann": main.money >= p,
		"vorher": "offen" if main.hain_open else "zu", "nachher": "offen", "preis": main.fmt(p), "kosten": [_geld(p)], "knopf": "FREISCHALTEN", "fehlt": _fehlt(p), "kaufen": func(): main.req_buy.rpc_id(1, "hain")}


# ================================================================ Prüfung

## Jedes Fenster: genau eine große Karte, kaufbar = grüner Knopf, der beim Drücken auslöst, zu teuer = Knopf aus
func selbsttest() -> Array:
	var f := []
	var geld: float = main.money
	for reich in [true, false]:
		main.money = 1e15 if reich else 0.0
		main.open_overlay("rucksack")
		wahl["rucksack"] = "bag"
		fuellen()
		var knoepfe := inhalt.find_children("*", "Button", true, false).filter(func(b): return b.text in ["VERBESSERN", "Noch zu teuer"])
		if knoepfe.size() != 1 or knoepfe[0].disabled == reich or knoepfe[0].action_mode != BaseButton.ACTION_MODE_BUTTON_PRESS:
			f.append("upgf-knopf %s" % reich)
		elif reich:
			var vor: int = main.bag_level
			kauf_ms = 0
			knoepfe[0].pressed.emit()
			knoepfe[0].pressed.emit()  # schneller Doppel-Klick kauft nur einmal
			if main.bag_level != vor + 1:
				f.append("upgf-kauf %d" % (main.bag_level - vor))
			main.bag_level = vor
		main.open_overlay("")
	main.money = geld
	return f


## Kontrollbilder (--upgbild): alle Fenster auf mehreren Bildschirm-Größen, ohne 3D (schnell)
func posen() -> void:
	main.get_viewport().disable_3d = true
	var rein := func(kind: String, id: String, groesse: Vector2i, reich: bool, t := 0) -> void:
		main.get_window().size = groesse
		main.money = 5.0e6 if reich else 40.0
		main.wood_store = 500 if reich else 10
		main.blades = 9
		main.talents = {"axt": 4, "start": 1}
		main.unlocked_zone = 6
		main.prog.upg = {"schaerfe": 5, "tempo": 2, "kritkraft": 1, "taschen": 4, "preis": 7, "laufen": 3}
		main.prog.st_lvl = {"schmiede": 3, "rucksack": 2, "muehle": 2}
		main.open_overlay("")
		await main.get_tree().create_timer(0.3).timeout
		tab = t
		wahl[kind + (str(t) if kind == "upgbaum" else "")] = id
		if kind == "posten":
			main.draussen.posten.aktiv_z = 4
		main.open_overlay(kind)
		await main.get_tree().create_timer(0.7).timeout
		print("UPGPOSE ", kind, " ", main.ui_root.size, " fenster ", panel.position, " ", panel.size * panel.scale, " sk ", panel.scale.x)
	var hd := Vector2i(1280, 720)
	for z in [["baum", "upgbaum", "schaerfe", hd, true, 0], ["baum_zu", "upgbaum", "combo", hd, false, 0], ["baum_ausbau", "upgbaum", "st_muehle", hd, true, 2], ["altar", "altar", "t_axt", hd, true, 0],
			["schmiede", "schmiede", "tool", hd, true, 0], ["rucksack_arm", "rucksack", "bag", hd, false, 0], ["muehle", "muehle", "mill", hd, true, 0], ["garage", "garage", "papagei", hd, true, 0],
			["weg", "weg", "zone", hd, true, 0], ["hain", "hain", "hain", hd, false, 0], ["hacke", "hacke", "h_spitze", hd, true, 0], ["posten", "posten", "", hd, false, 0],
			["baum_1080", "upgbaum", "domino", Vector2i(1920, 1080), true, 0], ["rucksack_1080", "rucksack", "bag", Vector2i(1920, 1080), true, 0],
			["baum_4k", "upgbaum", "schaerfe", Vector2i(3840, 2160), true, 0], ["muehle_4k", "muehle", "st_muehle", Vector2i(3840, 2160), false, 0]]:
		main.shot_posen.append(["f_" + z[0], rein.bind(z[1], z[2], z[3], z[4], z[5])])
