extends RefCounted
## Prüfung --formen: jedes Kontrollbild (--fensterbild, --menuebild, --formhud ...) wird auf allen Bildschirm-Formen der Käufer nachgemessen.
## Meldet je Bild, welche Schrift auf anderer Schrift liegt, halb verdeckt ist, abgeschnitten wird oder aus dem Bild läuft:
## FORM bild | was | auf welchen Formen. --formen=1280x720,3440x1440 nur diese. --formfoto: ein Bild je Form.

const HOLZ := preload("res://holzsb.gd")
const FORMEN := {  # Name -> [Größe, Einstellung Anzeigen, Einstellung Fenster]
	"1280x720": [Vector2i(1280, 720), 1.0, 1.0], "1280x800": [Vector2i(1280, 800), 1.0, 1.0], "1366x768": [Vector2i(1366, 768), 1.0, 1.0],
	"1920x1080": [Vector2i(1920, 1080), 1.0, 1.0], "1920x1200": [Vector2i(1920, 1200), 1.0, 1.0], "2560x1440": [Vector2i(2560, 1440), 1.0, 1.0], "2560x1080": [Vector2i(2560, 1080), 1.0, 1.0],
	"3440x1440": [Vector2i(3440, 1440), 1.0, 1.0], "5120x1440": [Vector2i(5120, 1440), 1.0, 1.0], "1024x768": [Vector2i(1024, 768), 1.0, 1.0], "1600x1200": [Vector2i(1600, 1200), 1.0, 1.0],
	"3840x2160": [Vector2i(3840, 2160), 1.0, 1.0], "klein": [Vector2i(1920, 1080), 0.7, 0.7], "gross": [Vector2i(1920, 1080), 1.6, 1.5],
	"deckgross": [Vector2i(1280, 800), 1.6, 1.5], "breitgross": [Vector2i(2560, 1080), 1.6, 1.5]}
## Mit --mobile: die Handy-Formen 16:9 bis 21:9, dazu eins mit Kamera-Loch und runden Ecken. Gemessen wird auch, wie groß die Knöpfe sind
const HANDYS := {"16zu9": Vector2i(1280, 720), "18zu9": Vector2i(1440, 720), "19zu9": Vector2i(1560, 720), "20zu9": Vector2i(1600, 720), "21zu9": Vector2i(1680, 720), "loch": Vector2i(1600, 720), "4zu3": Vector2i(960, 720)}
const HANDY_MM := 65.0       # so hoch ist das Bild, wenn man es quer hält
const KNOPF_MM := 7.45      # Tablets (4 zu 3) sind fast doppelt so hoch, siehe _knopf_mm

var main: Node
var foto := false
var nur: PackedStringArray
var texte: Array = []   # {r, t, o: Reihenfolge, n}
var decken: Array = []  # {r, o, n}: undurchsichtige Flächen
var nr := 0
var klein := {}


func _init(m: Node) -> void:
	main = m
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--formen="):
			nur = a.get_slice("=", 1).split(",")
		foto = foto or a == "--formfoto"


## --formteil=1/3: nur jedes dritte Bild, für Läufe nebeneinander
func teilen() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--formteil="):
			var t := a.get_slice("=", 1).split("/")
			var alle: Array = main.shot_posen
			main.shot_posen = range(alle.size()).filter(func(i): return i % int(t[1]) == int(t[0]) - 1).map(func(i): return alle[i])


func pruefe(name: String) -> void:
	var alles := {}  # Befund -> Formen
	var formen: Dictionary = HANDYS if main.mobile else FORMEN
	for f in formen:
		if not nur.is_empty() and not f in nur:
			continue
		var e: Array = [HANDYS[f], 1.0, 1.0] if main.mobile else FORMEN[f]
		main.cfg.hud = e[1]
		main.cfg.menu = e[2]
		main.get_window().size = e[0]
		main._ui_groesse()
		if main.mobile:
			main.rand_setzen(Vector2(90, 0) if f == "loch" else Vector2.ZERO, Vector2(40, 30) if f == "loch" else Vector2.ZERO)
		if main.overlay_kind != "" and main.overlay.is_visible_in_tree():
			main._fit_overlay.call_deferred()
		await main.get_tree().create_timer(0.35).timeout
		for b in messen():
			if not alles.has(b):
				alles[b] = []
			alles[b].append(f)
		if foto:
			main.get_viewport().get_texture().get_image().save_png("user://snap_%s_%s.png" % [name, f])
	for b in alles:
		print("FORM %s | %s | %s" % [name, b, "alle" if alles[b].size() == formen.size() else " ".join(alles[b])])
	print("FORMFERTIG ", name, " ", alles.size())


func messen() -> Array:
	texte = []
	decken = []
	klein = {}
	nr = 0
	_gehen(main.get_tree().root, 0, 0, 1.0, Rect2(-1e5, -1e5, 2e5, 2e5))
	var reihe := func(a, b): return a.o < b.o
	texte.sort_custom(reihe)
	decken.sort_custom(reihe)
	var aus := {}
	var bild: Rect2 = main.ui_root.get_global_rect()
	var da := []
	for t in texte:
		var weg := false
		var von := ""
		for d in decken:
			if d.o > t.o and d.r.intersects(t.r):
				if d.r.encloses(t.r.grow(-2.0)):
					weg = true
					break
				var s: Rect2 = d.r.intersection(t.r)
				if s.size.x > 4.0 and s.size.y > 5.0:
					von = d.n
		if weg:
			continue
		if von != "":
			aus["HALB VERDECKT \"%s\" von %s" % [t.t, von]] = 1
		if not bild.grow(1.0).encloses(t.r):
			aus["AUS DEM BILD \"%s\"" % t.t] = 1
		if t.get("ab", false):
			aus["ABGESCHNITTEN \"%s\"" % t.t] = 1
		da.append(t)
	for i in da.size():
		for j in i:
			var s: Rect2 = da[i].r.intersection(da[j].r)
			if s.size.x > 4.0 and s.size.y > 5.0 and not da[i].n.begins_with(da[j].n) and not da[j].n.begins_with(da[i].n):
				aus["ÜBEREINANDER \"%s\" und \"%s\"" % [da[j].t, da[i].t]] = 1
	aus.merge(klein)
	return aus.keys()


func _gehen(n: Node, ebene: int, z: int, a: float, clip: Rect2) -> void:
	if n is Window and n != main.get_tree().root or n is SubViewport:
		return
	if n is CanvasLayer:
		if not n.visible:
			return
		ebene = n.layer
		z = 0
	if n is CanvasItem:
		if not n.visible:
			return
		a *= n.modulate.a
		if a < 0.15:
			return
		z = z + n.z_index if n.z_as_relative else n.z_index
	nr += 1
	if n is Control:
		if main.mobile and n is BaseButton:
			_knopf_mm(n, clip)
		var t: Transform2D = n.get_global_transform_with_canvas()
		var r := t * Rect2(Vector2.ZERO, n.size)
		if (n is ColorRect or n is TextureRect) and r.is_equal_approx(main.ui_root.get_global_rect()) and not r.is_equal_approx(main.get_viewport().get_visible_rect()):
			klein["DECKT NICHT BIS ZUM BILDRAND %s" % str(main.get_path_to(n)).right(50)] = 1  # Abdunklung: main.randlos
		_control(n, t, r, [ebene, z, nr], a * n.self_modulate.a, clip)
		if n.clip_contents or n is ScrollContainer:
			clip = clip.intersection(r)
	for k in n.get_children():
		_gehen(k, ebene, z, a, clip)


func _knopf_mm(b: BaseButton, clip: Rect2) -> void:
	var r: Rect2 = b.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, b.size)
	if not clip.intersects(r):
		return
	var mm: Vector2 = r.size / main.get_viewport().get_visible_rect().size.y * HANDY_MM
	if minf(mm.x, mm.y) * (1.8 if main.ui_root.size.x < main.ui_root.size.y * 1.5 else 1.0) < KNOPF_MM:
		klein["ZU KLEIN %.1f x %.1f mm \"%s\" %s" % [mm.x, mm.y, str(b.get("text")).left(30), str(main.get_path_to(b)).right(50)]] = 1


func _control(c: Control, t: Transform2D, r: Rect2, o: Array, a: float, clip: Rect2) -> void:
	var name := str(main.get_path_to(c))
	var satz := ""
	var tr2 := Rect2()  # in Maßen vom Control
	var ab := false
	if c is Label and c.text.strip_edges() != "":
		satz = c.atr(c.text)
		for i in mini(satz.length(), 400):
			var b: Rect2 = c.get_character_bounds(i)
			if b.size.x > 0.0 and satz[i] != " ":
				b = b.grow_individual(0, -b.size.y * 0.15, 0, -b.size.y * 0.15)  # die Zeile ist höher als ihre Buchstaben
				tr2 = b if tr2.size == Vector2.ZERO else tr2.merge(b)
		ab = c.get_visible_line_count() < c.get_line_count() or c.clip_text and tr2.size.x > c.size.x + 2.0
	elif c is RichTextLabel and c.get_parsed_text().strip_edges() != "":
		satz = c.get_parsed_text()
		tr2 = Rect2(0, 0, c.get_content_width(), c.get_content_height())
		ab = not c.scroll_active and c.visible_ratio >= 1.0 and tr2.size.y > c.size.y + 12.0
	elif c is Button and c.text != "":
		satz = c.atr(c.text)
		var g: Vector2 = c.get_theme_font("font").get_multiline_string_size(satz, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size"))
		tr2 = Rect2((c.size - g) * 0.5, g)
		if c.icon or c.alignment != HORIZONTAL_ALIGNMENT_CENTER:
			tr2 = Rect2(4.0, tr2.position.y, c.size.x - 8.0, g.y)
		ab = g.x > c.size.x + 2.0 and c.autowrap_mode == TextServer.AUTOWRAP_OFF
	elif a > 0.15 and _gemalt(c):
		satz = "<%s>" % _gemalt(c)
		tr2 = Rect2(Vector2.ZERO, c.size)
		if c == main.compass:
			tr2 = tr2.grow_individual(8, 0, 8, 0)
	if satz != "":
		var q := (t * tr2).intersection(clip)
		if q.size.x > 3.0 and q.size.y > 5.0:
			texte.append({"r": q, "t": satz.replace("\n", " / ").left(44), "o": o, "n": name, "ab": ab})
	var sb: StyleBox = null
	if c is PanelContainer or c is Panel:
		sb = c.get_theme_stylebox("panel")
	elif c is Button and not c.flat:
		sb = c.get_theme_stylebox("normal")
	if sb is StyleBoxFlat and sb.bg_color.a * a > 0.75 and sb.draw_center or (sb is StyleBoxTexture or sb is HOLZ) and a > 0.75 or c is ColorRect and c.color.a * a > 0.75 and c.material == null:
		var q2 := r.intersection(clip)
		if q2.has_area():
			decken.append({"r": q2, "o": o, "n": name.right(60)})


## Was sich selbst malt und Schrift enthält
func _gemalt(c: Control) -> String:
	if main.compass == c:
		return "Kompass"
	if main.hotbar and c == main.hotbar.bar:
		return "Leiste"
	if main.hud2:
		for k in ["leiste", "uhr", "buffs", "ring"]:
			if c == main.hud2.get(k):
				return k
	if main.get("minikarte") and c == main.minikarte.get("karte"):
		return "Minikarte"
	return ""


## --formhud: die Anzeige beim Spielen, so voll wie möglich
func hud_posen() -> void:
	var lang := 1
	for z in range(1, main.MAX_ZONE + 1):
		if tr(main.ZONES[z].name).length() > tr(main.ZONES[lang].name).length():
			lang = z
	for p in ["leer", "meldung", "gross", "tafel", "bau", "geld"]:
		main.shot_posen.append(["hud_" + p, func():
			main.open_overlay("")
			main.unlocked_zone = lang
			main.build_mode = p == "bau"
			main.meld.oft = {}
			if p in ["meldung", "tafel"]:
				main.meld.sofort("Imker Moritz wartet am Holzhoftor und will Teak-Stämme (Zone 6).")
			if p == "gross":
				main.tutor.sagen("Siehst du den leuchtenden Platz vor der Bühne? Stell dich drauf und drück [E]. Dann suchst du dir ein Instrument aus und spielst mit der Band!")
				main.tutor.talk_t = 60.0
				main.meld.gross("ENTDECKT: DER BAUM, DER EUCH KENNT", "Holzfäller-Lena hat den Ort gefunden. +12.4 Mio Geld", "12 von 50 geheimen Orten gefunden")
			if p == "geld":
				main.money = 8.88e14
			main.cfg.show_fps = p == "geld"
			for k in ["speed", "power", "monkey", "sell", "pilz"]:
				main.my_buffs[k] = Time.get_ticks_msec() + 900000
			await main.get_tree().create_timer(0.5).timeout])
	for p in ["zone", "tafel", "klein"]:  # Update 200: Ding im Blick, Lumi spricht, und dazu kommt noch eine Meldung
		main.shot_posen.append(["hud_blick_" + p, func():
			main.open_overlay("")
			main.build_mode = false
			main.my_buffs.clear()
			main.meld.jetzt = {}
			main.meld.schlange = []
			main.meld.oft = {}
			main.tutor.talk_t = 0.0
			var ln: Node3D = main.laster.node
			main._pose(ln.global_transform * Vector3(-4.6, 0.5, 1.0), ln.global_transform * Vector3(0, 1.0, 1.0), -0.1)
			await main.get_tree().create_timer(5.0).timeout  # der Name der Zone ist vorbei
			if p != "klein":
				main.tutor.sagen("Unter [Mehr] liegt [Was ist das?]. Damit tippst du auf einen Baum und liest, was es ist.")
				main.tutor.talk_t = 60.0
			if p == "zone":
				main.meld.zone("VULKAN-HANG", "Heißes Holz: Fällt zwei Bäume nacheinander, dann gibt jeder vierte einen Stamm mehr.")
			elif p == "tafel":
				main.meld.gross("ENTDECKT: DER BAUM, DER EUCH KENNT", "Holzfäller-Lena hat den Ort gefunden. +12.4 Mio Geld", "12 von 50 geheimen Orten gefunden", main.meld.GOLD, "t_zone")
			else:
				main.meld.sofort("Ein uralter WÄCHTERBAUM bewacht den Weg in Zone 7! Erst wenn er fällt, geht es weiter.")
			await main.get_tree().create_timer(0.8).timeout])
