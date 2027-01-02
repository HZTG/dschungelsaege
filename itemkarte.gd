extends Control
## Update 219 (Adrian: "Man soll besser mitbekommen, wenn man Items bekommt, was man für Items bekommt ... irgendwie am Rand angezeigt"):
## kleine Holzkarten am linken Rand mit Bild, Name, Menge und wofür es gut ist. Danach fliegt das Bild zur Leiste.
## Gerechnet wird nur aus altem und neuem Rucksack (main.set_inv). Fängt nie einen Klick ab.

const MAX := 3
const DAUER := 3.4
const NEU_DAUER := 5.0
const RUHE := 6.0            # so lange nach dem Laden kommt nichts, sonst steht dort der ganze Rucksack
const BREIT := 300.0
const HOCH := 78.0

var main: Node
var karten: Array = []       # [{k, n, neu, t, node, bild, name}]
var schlange: Array = []     # [[Item, Menge, neu]]
var dabei := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Was ist mehr geworden? neu = Items, die es in dieser Welt noch nie gab
func inventar(alt: Dictionary, jetzt: Dictionary, neu: Array) -> void:
	if dabei < RUHE:
		return
	for k in jetzt:
		var n := int(jetzt[k]) - int(alt.get(k, 0))
		if n > 0 and main.ITEMS.has(k):
			_dazu(k, n, k in neu)


func _dazu(k: String, n: int, neu: bool) -> void:
	for c in karten:
		if c.k == k and c.t < c.dauer:      # gleiches Item: die Karte zählt hoch
			c.n += n
			c.t = minf(c.t, 0.4)
			c.name.text = _titel(k, c.n)
			c.puls = 1.0
			return
	for s in schlange:
		if s[0] == k:
			s[1] += n
			s[2] = s[2] or neu
			return
	schlange.append([k, n, neu])


func _titel(k: String, n: int) -> String:
	return "+%d  %s" % [n, tr(main.sache(k, n))]


func _process(delta: float) -> void:
	dabei = dabei + delta if main.in_game and main.local_player else 0.0
	if dabei == 0.0 and not karten.is_empty():
		leer()
	visible = main.overlay_kind == "" and main.stats_panel.visible
	if not visible:
		return      # hinter einem Fenster warten die Karten
	if not schlange.is_empty() and karten.size() < (2 if main.mobile else MAX):
		var s: Array = schlange.pop_front()
		_bauen(s[0], s[1], s[2])
	var y := _oben()
	for c in karten.duplicate():
		c.t += delta
		c.puls = move_toward(c.puls, 0.0, delta * 3.0)
		var no: Control = c.node
		no.size = Vector2(BREIT, 0.0)  # Update 226: der Text rechnet zuerst ohne Breite und zog die Karte bis unten ins Bild, von allein schrumpft sie nie
		var rein := smoothstep(0.0, 0.25, c.t)
		var raus := smoothstep(c.dauer, c.dauer + 0.3, c.t)
		no.position = Vector2(14.0 - (BREIT + 40.0) * (1.0 - rein), lerpf(no.position.y, y, minf(1.0, delta * 12.0)))
		no.modulate.a = 1.0 - raus
		c.bild.scale = Vector2.ONE * (1.0 + 0.3 * c.puls)
		y += no.size.y + 6.0
		if c.t >= c.dauer and not c.flog:
			c.flog = true
			_flieg(c)
		if raus >= 1.0:
			karten.erase(c)
			no.queue_free()


## Unter der Geld-Tafel, aber nie über den Daumen am Handy
func _oben() -> float:
	var u: float = main.stats_panel.position.y + main.stats_panel.size.y * main.stats_panel.scale.y + 12.0
	if main.meld.seite and main.meld.karte and main.meld.karte.visible:      # dort steht gerade eine Meldung
		u = maxf(u, main.meld.karte.position.y + main.meld.karte.size.y * main.meld.karte.scale.y + 8.0)
	return u if main.mobile else maxf(u, size.y * 0.34)


func _bauen(k: String, n: int, neu: bool) -> void:
	var g = main.guistil
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.17, 0.11, 0.07, 0.93)
	sb.border_color = g.GOLD if neu else Color(0.5, 0.34, 0.18)
	sb.set_border_width_all(3 if neu else 2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(BREIT, (HOCH * 1.15 if neu else HOCH) * (0.85 if main.mobile else 1.0))
	p.position = Vector2(-BREIT - 40.0, _oben() + karten.size() * (HOCH + 6.0))
	add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var b := TextureRect.new()
	b.texture = main.icon_tex("item_" + k)
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(56, 56)
	b.pivot_offset = Vector2(28, 28)
	h.add_child(b)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	if neu:
		_zeile(v, "NEU! Steht jetzt im Sammelbuch", 15, g.GOLD)
	var na := _zeile(v, _titel(k, n), 21, Color(1, 0.96, 0.86))
	na.add_theme_font_override("font", main.font_bold)
	if neu or not main.mobile:      # am Handy ist wenig Platz über dem Daumen
		_zeile(v, str(main.ITEMS[k].use) if str(main.ITEMS[k].use) != "" else "Zum Bauen, Tauschen oder Verkaufen", 15, Color(0.86, 0.8, 0.68))
	for q in h.get_children() + v.get_children():
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karten.append({"k": k, "n": n, "neu": neu, "t": 0.0, "dauer": NEU_DAUER if neu else DAUER, "node": p, "bild": b, "name": na, "puls": 1.0, "flog": false})
	main.play_sfx("pop" if not neu else "klingel", null, -13.0, 1.15)


func _zeile(v: Control, t: String, gr: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", gr)
	l.add_theme_color_override("font_color", c)
	v.add_child(l)
	return l


## Das Bild hüpft von der Karte nach unten zur Leiste
func _flieg(c: Dictionary) -> void:
	var b := TextureRect.new()
	b.texture = c.bild.texture
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.size = Vector2(48, 48)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b)
	var von: Vector2 = c.node.position + Vector2(12, 12)
	var bis := Vector2(size.x * 0.5, size.y - 60.0)
	var tw := b.create_tween()
	tw.tween_method(func(f: float):
		b.position = von.lerp(bis, f) + Vector2(0, -90.0 * sin(PI * f))
		b.scale = Vector2.ONE * (1.0 - 0.6 * f)
		b.modulate.a = 1.0 - smoothstep(0.8, 1.0, f), 0.0, 1.0, 0.45)
	tw.tween_callback(b.queue_free)


## Leeren (neue Welt) und Selbsttest
func leer() -> void:
	schlange.clear()
	for c in karten:
		c.node.queue_free()
	karten.clear()


func pruefen() -> Array:
	var f := []
	leer()
	var d := dabei
	dabei = 0.0
	inventar({}, {"kokos": 9}, [])
	if not schlange.is_empty():
		f.append("itemkarte: beim Laden kam eine Karte")
	dabei = RUHE + 1.0
	inventar({"kokos": 2, "melone": 3}, {"kokos": 4, "melone": 1}, [])
	inventar({"kokos": 4}, {"kokos": 5}, ["kokos"])
	if schlange != [["kokos", 3, true]]:
		f.append("itemkarte: %s" % [schlange])
	for i in main.ITEMS:
		_bauen(i, 2, true)
		if karten[-1].bild.texture == null:
			f.append("itemkarte ohne Bild: " + i)
	leer()
	dabei = d
	return f
