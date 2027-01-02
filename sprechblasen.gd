extends CanvasLayer
## Was Figuren sagen: eine cremefarbene Sprechblase mit dunkler Schrift und Zipfel zur Figur, im Stil von Lumis Tafel.
## Jede Figur hat ein Label3D aus neu() (funktionen.blase). Es wird selbst nie gezeichnet (layers = 0), sondern sagt nur, was wo steht:
## text, visible, position, modulate.a, visibility_range_end, no_depth_test. Gezeichnet wird hier, flach übers Bild. Darum ist die
## Schrift immer gleich groß und weder Nebel noch Nacht machen sie blass. Blasen weichen einander, Schildern und der Anzeige aus.

const GRUPPE := "sprechblase"
const PAPIER := Color(0.99, 0.95, 0.83)
const RAND := Color(0.42, 0.26, 0.1)
const TINTE := Color(0.2, 0.11, 0.04)
const EBENE := 19             # funktionen.SPRECH_EBENE: Kameras ohne diese Ebene (Bandheld) zeigen keine Blasen
const HOECHSTENS := 5         # die nächsten so vielen, mehr liest keiner. Am Handy ist nur Platz für 3
const LUFT := Vector2(14, 8)  # Rand ums Geschriebene
const ZIPFEL := 16.0
const FERN := 11.0            # ab hier kleinere Schrift
const TAKT := 0.1
const HART := INF
const KURZ := 18              # "HONK!" darf gleich wieder weg und steht nicht unter Nachlesen

var main: Node
var flaeche: Control
var kiste := StyleBoxFlat.new()
var takt := 0.0
var brabbeln: Node            # Update 217: die Stimmen dazu
var an := {}                  # Label3D -> {a: Deckung, zu: soll weg, i: Platz, v: Versatz, r: Kasten, s: Spitze, tp, key, g, gr}
var schilder: Array = []      # Label3D in der Nähe, die frei bleiben sollen
var schild_t := 0.0
var lege_t := 0.0              # der Platz wird 14 mal je Sekunde neu gesucht, dazwischen wandert die Blase mit der Figur


static func neu(eltern: Node3D, h: float) -> Label3D:
	var b := Label3D.new()
	b.font_size = 28
	b.pixel_size = 0.006
	b.layers = 0
	b.billboard = BaseMaterial3D.BILLBOARD_ENABLED  # schrift.gd: kein Schild
	b.position = Vector3(0, h, 0)
	b.visible = false
	b.add_to_group(GRUPPE)
	eltern.add_child(b)
	return b


func _ready() -> void:
	layer = -1  # über der Welt, unter Farbfilter, Fotolook und Anzeige
	flaeche = Control.new()
	flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flaeche.draw.connect(_malen)
	add_child(flaeche)
	kiste.bg_color = PAPIER
	kiste.border_color = RAND
	kiste.set_border_width_all(3)
	kiste.set_corner_radius_all(14)
	kiste.shadow_color = Color(0, 0, 0, 0.3)
	kiste.shadow_size = 5
	brabbeln = preload("res://brabbeln.gd").new()
	brabbeln.main = main
	add_child(brabbeln)
	set_process(DisplayServer.get_name() != "headless")


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or main.font_bold == null or not cam.get_cull_mask_value(EBENE) or main.overlay_kind == "tippbuch":  # ein Buch ist offen: keine Blase auf der Seite
		if not an.is_empty():
			an.clear()
			flaeche.queue_redraw()
		return
	takt -= delta
	if takt <= 0.0:
		takt = TAKT
		_suchen(cam)
		brabbeln.takt()
	schild_t -= TAKT if takt == TAKT else 0.0
	if an.is_empty() and not (main.hud2 and main.hud2.pill and main.hud2.pill.visible):
		return
	if schild_t <= 0.0:
		schild_t = 0.8
		_schilder_suchen(cam)
	if an.is_empty():
		return
	_setzen(cam, delta)
	flaeche.queue_redraw()


## Wie weit man das lesen soll. Große Schrift gehört zu großen Figuren
static func weite(b: Label3D) -> float:
	return b.visibility_range_end if b.visibility_range_end > 0.0 else clampf(b.font_size * b.pixel_size * 120.0, 18.0, 70.0)


func _suchen(cam: Camera3D) -> void:
	var kand := []
	for b: Label3D in get_tree().get_nodes_in_group(GRUPPE):
		if (not b.visible or b.text == "") and not _haelt(b):
			continue
		var d := b.global_position.distance_to(cam.global_position)
		if d < weite(b) and (b.is_visible_in_tree() or _haelt(b)) and not cam.is_position_behind(b.global_position):
			kand.append([d - (2.0 if an.has(b) else 0.0), b])
	kand.sort_custom(func(x, y): return x[0] < y[0])
	var soll := {}
	for k in kand:
		if soll.size() < (3 if main.mobile else HOECHSTENS) and (k[1].no_depth_test or _frei(cam, k[1].global_position)):
			soll[k[1]] = true
	for b in soll:
		if not an.has(b):
			an[b] = {"a": 0.0, "da": 0.0, "i": 0, "v": Vector2.INF, "key": "", "r": Rect2()}
	for b in an:
		an[b].zu = not soll.has(b)
		if not an[b].zu and not _haelt(b):
			brabbeln.neu(b, b.global_position.distance_to(cam.global_position))


## Update 224: Figuren nehmen ihren Satz oft weg, bevor man fertig ist. Dann bleibt er stehen, bis man ihn gelesen hat.
## Nicht, wenn man selbst weitergedrückt hat, die Figur weg ist oder nur eine Zahl weiterzählt
func _haelt(b: Label3D) -> bool:
	var e: Dictionary = an.get(b, {})
	if float(e.get("lese", 0.0)) <= 0.0 or Time.get_ticks_msec() - main.meld.e_ms < main.meld.FRAGE_MS:
		return false
	var p := b.get_parent() as Node3D
	if p == null or not p.is_visible_in_tree() or b.global_position.distance_to(e.ort) > 6.0:
		return false
	if not b.visible or b.text == "" or b.modulate.a < 0.99:
		return true
	var neu_: String = b.atr(b.text)
	return neu_ != e.satz and main.meld.ziffern.sub(neu_, "#", true) != main.meld.ziffern.sub(e.satz, "#", true)


## Steht eine Wand oder ein Stamm dazwischen? Was dicht vor der Figur ist, zählt nicht: das ist meist sie selbst
func _frei(cam: Camera3D, p: Vector3) -> bool:
	var von := cam.global_position
	for tief in [0.2, 1.0]:
		var q := PhysicsRayQueryParameters3D.create(von, p - Vector3(0, tief, 0), 1)
		if main.local_player:
			q.exclude = [main.local_player.get_rid()]
		var t := cam.get_world_3d().direct_space_state.intersect_ray(q)
		if t.is_empty() or t.position.distance_to(q.to) < 1.6:
			return true
	return false


func _schilder_suchen(cam: Camera3D) -> void:
	schilder = []
	var c := cam.global_position
	if main.schrift:
		for g in main.schrift.gruppen:
			if is_instance_valid(g.eltern) and g.eltern is Node3D and g.eltern.global_position.distance_squared_to(c) < 900.0:
				for e in g.alle:
					if is_instance_valid(e.l) and e.l.global_position.distance_squared_to(c) < 400.0:
						schilder.append(e.l)
	for l: Label3D in get_tree().get_nodes_in_group("schrift_fest"):
		if l.global_position.distance_squared_to(c) < 400.0:
			schilder.append(l)
	for p in main.players_node.get_children():
		if p.get("name_label"):
			schilder.append(p.name_label)
	if main.hud2:
		schilder.append_array(main.hud2.namen_an.keys())


func _punkt(cam: Camera3D, p: Vector3) -> Vector2:
	return cam.unproject_position(p)  # schon in den Maßen der Anzeige, auch mit content_scale_factor


## Bildpunkte je Meter in dieser Entfernung
func _meter(cam: Camera3D, p: Vector3) -> float:
	return flaeche.size.y / (2.0 * tan(deg_to_rad(cam.fov) * 0.5) * maxf(0.3, -(cam.global_transform.affine_inverse() * p).z))


## Wo eine Schrift aus der Welt im Bild steht. Leer, wenn man sie nicht sieht
func schrift_rect(cam: Camera3D, l) -> Rect2:
	if not is_instance_valid(l) or not l.is_visible_in_tree() or l.text == "" or l.modulate.a < 0.1 or cam.is_position_behind(l.global_position):
		return Rect2()
	var quer: float = 1.0 if l.billboard else l.global_basis.z.normalized().dot((cam.global_position - l.global_position).normalized())
	if quer < 0.25:
		return Rect2()
	var gr: Vector3 = l.get_aabb().size * l.global_basis.get_scale() * _meter(cam, l.global_position)
	return Rect2(_punkt(cam, l.global_position) - Vector2(gr.x * quer, gr.y) * 0.5, Vector2(gr.x * quer, gr.y)).grow(4.0)


## [Kasten, wie schlimm es ist, ihn zu verdecken]. HART = nie, lieber keine Blase. Winzige Schrift in der Ferne und Tafeln, die das halbe Bild füllen, sind nur schlimm
func _verboten(cam: Camera3D) -> Array:
	var aus := []
	for l in schilder:
		var r := schrift_rect(cam, l)
		if r.has_area():
			aus.append([r, HART if r.size.y > 20.0 and r.get_area() < flaeche.size.x * flaeche.size.y * 0.2 else 16.0])
	if main.ui_root.visible:
		var teile := [main.meld.karte if main.meld else null, main.tutor.tafel if main.tutor else null, main.stats_panel, main.info_label, main.hotbar.bar, main.minikarte.karte if main.minikarte else null, main.overlay, main.holztafel.wurzel if main.holztafel else null]
		teile.append_array(get_tree().get_nodes_in_group("schau"))   # Spieltafeln (spassort.schau_zeigen)
		if main.hud2:
			teile.append_array([main.hud2.pill, main.hud2.quests.kasten])
		for t in teile:
			if t and t.is_visible_in_tree():
				aus.append([t.get_global_rect().grow(6.0), HART])
		if main.mobile:
			for k in main.touch.knoepfe:
				aus.append([Rect2(main.touch.position + k.p - Vector2.ONE * (k.r + 8.0), Vector2.ONE * (k.r + 8.0) * 2.0), HART])
	return aus


func _setzen(cam: Camera3D, delta: float) -> void:
	var oben := 104.0 if main.mobile else 62.0  # Kompass und Knöpfe
	var bild := Rect2(10, oben, flaeche.size.x - 20.0, flaeche.size.y - oben - 10.0)
	lege_t -= delta
	var verboten := _verboten(cam) if lege_t <= 0.0 else []
	var liste := []
	for b in an.keys():
		if not is_instance_valid(b):
			an.erase(b)
			continue
		var e: Dictionary = an[b]
		if not b.is_inside_tree() or cam.is_position_behind(b.global_position):
			_mund(b, e, 0.0, true)
			an.erase(b)
			continue
		var haelt := _haelt(b)
		var weg: bool = e.zu or (not haelt and (not b.is_visible_in_tree() or b.text == ""))
		if e.a > 0.5 and not main.meld.fliegt() and main.overlay_kind == "" and e.has("lese") and e.r.has_area() and not e.get("draussen", true):
			e.lese -= delta
			if e.lese <= 0.0 and not e.fertig:
				e.fertig = true
				main.meld.gelesen("", e.satz)
		e.a = move_toward(e.a, 0.0 if weg else 1.0, delta * 7.0)
		if weg and (e.a <= 0.0 or not e.has("tp")):
			an.erase(b)
			continue
		if not weg and not haelt:
			_text(b, e, b.global_position.distance_to(cam.global_position))
		_mund(b, e, delta, weg)
		e.s = _punkt(cam, b.global_position - Vector3(0, 0.22, 0))
		e.draussen = e.s.x < -20.0 or e.s.x > flaeche.size.x + 20.0 or e.s.y > flaeche.size.y or e.s.y < -flaeche.size.y * 0.5
		if e.draussen:
			continue
		e.s = e.s.clamp(bild.position, bild.end)
		var m := _meter(cam, b.global_position)
		verboten.append([Rect2(e.s + Vector2(-0.28, 0.05) * m, Vector2(0.56, 0.6) * m), 16.0])  # das Gesicht
		verboten.append([Rect2(e.s + Vector2(-0.35, 0.6) * m, Vector2(0.7, 0.9) * m), 5.0])  # der Bauch
		if b.has_meta("gesicht"):   # Riesen: [Figur, Ort im Kasten der Figur, Umkreis]
			var g: Array = b.get_meta("gesicht")
			if is_instance_valid(g[0]):
				var gp: Vector3 = g[0].global_transform * (g[1] as Vector3)
				if not cam.is_position_behind(gp):
					var gr: float = g[2] * _meter(cam, gp)
					verboten.append([Rect2(_punkt(cam, gp) - Vector2(gr, gr), Vector2(gr, gr) * 2.0), 60.0])
		e.q = maxf(36.0, 0.4 * m)
		liste.append(e)
	if lege_t <= 0.0:
		lege_t = 0.07
		legen(liste, verboten, bild)
		for e in liste:
			e.o = e.r.position - e.s
	for e in liste:
		if not e.r.has_area():
			continue
		var v: Vector2 = e.o
		e.v = v if e.v == Vector2.INF else (e.v as Vector2).lerp(v, minf(1.0, delta * 14.0))


## Update 214: wer redet, bewegt den Mund, Silbe für Silbe und mit kleinen Pausen
func _mund(b: Label3D, e: Dictionary, delta: float, weg: bool) -> void:
	var rest: float = e.get("mund", 0.0)
	if rest <= 0.0:
		return
	e.mund = 0.0 if weg else rest - delta
	var wer = b.get_meta("wer") if b.has_meta("wer") else b.get_parent()
	if is_instance_valid(wer):
		preload("res://gesicht.gd").reden(wer, absf(sin(rest * 11.0)) * (0.6 + 0.4 * sin(rest * 4.1)) if e.mund > 0.0 else 0.0)


## Sucht für jede Blase {s: Spitze, g: Größe, i: letzter Platz} einen Kasten r. Kein Platz mehr frei: r bleibt leer, sie kommt später dran.
## Reihenfolge = wer zuerst sprach, der bleibt liegen
static func legen(liste: Array, verboten: Array, bild: Rect2) -> void:
	var fest: Array[Rect2] = []
	for e in liste:
		var g: Vector2 = e.g
		var hoch := g.y + ZIPFEL
		var q: float = e.get("q", 36.0)  # neben der Figur, nicht auf ihr
		var best := INF
		var kasten := Rect2()
		var platz: int = e.i
		var orte := [Vector2(-g.x * 0.5, -hoch), Vector2(-g.x * 0.15, -hoch), Vector2(-g.x * 0.85, -hoch), Vector2(q, -g.y * 0.6), Vector2(-g.x - q, -g.y * 0.6),
			Vector2(-g.x * 0.5, -hoch - g.y), Vector2(20, -hoch - g.y), Vector2(-g.x - 20, -hoch - g.y), Vector2(-g.x * 0.5, -hoch - g.y * 2.2), Vector2(70, g.y * 0.6), Vector2(-g.x - 70, g.y * 0.6),
			Vector2(q + 74, -g.y * 0.6), Vector2(-g.x - q - 74, -g.y * 0.6), Vector2(90, -hoch), Vector2(-g.x - 90, -hoch), Vector2(-g.x * 0.5, g.y * 1.2)]
		for i in orte.size():
			var r := Rect2((e.s + orte[i]).clamp(bild.position, (bild.end - g).max(bild.position)), g)
			if fest.any(func(f): return f.intersects(r.grow(5.0))) or verboten.any(func(v): return v[1] == HART and v[0].intersects(r)):
				continue
			var p: float = i * 0.5 - (1.2 if i == e.i else 0.0) + r.position.distance_to(e.s + orte[i]) * 0.01
			for v in verboten:
				p += v[1] * minf(1.0, 0.15 + 2.0 * r.intersection(v[0]).get_area() / maxf(1.0, minf(v[0].get_area(), r.get_area()))) if v[1] != HART and r.intersects(v[0]) else 0.0
			if p < best:
				best = p
				kasten = r
				platz = i
		e.r = kasten
		e.i = platz
		if kasten.has_area():
			fest.append(kasten)


func _text(b: Label3D, e: Dictionary, d: float) -> void:
	var gross: int = 22 if main.mobile else 25
	if d > FERN - (1.5 if e.get("gr", 99) < gross else 0.0):  # etwas Spiel, damit sie an der Grenze nicht springt
		gross -= 4
	var s := b.atr(b.text)  # übersetzt, und der Streamer-Schalter verdeckt Namen
	var key := "%d|%s" % [gross, s]
	if e.key == key:
		return
	if e.get("satz", "") != s:
		e.satz = s
		e.mund = 0.4 + s.length() * 0.05  # so lange redet er
		e.ort = b.global_position
		e.lese = main.meld.lesezeit(s.length()) if s.length() >= KURZ else 0.0
		e.fertig = s.length() < KURZ
		if s.length() >= KURZ:
			main.meld.merken("leute", "", s, true)
	e.key = key
	e.gr = gross
	var tp := TextParagraph.new()
	tp.alignment = HORIZONTAL_ALIGNMENT_CENTER
	tp.add_string(s, main.font_bold, gross)
	var breit := minf(gross * 15.0, flaeche.size.x * 0.42)
	if tp.get_non_wrapped_size().x > breit:
		tp.width = breit
		var zeilen := tp.get_line_count()  # gleich lange Zeilen statt eines einzelnen Worts am Ende
		tp.width = tp.get_non_wrapped_size().x / zeilen * 1.12
		if tp.get_line_count() > zeilen:
			tp.width = breit
	var z: Vector2 = tp.get_size()
	if tp.width > 0.0:  # so schmal, wie die Zeilen wirklich sind
		z.x = 0.0
		for i in tp.get_line_count():
			z.x = maxf(z.x, tp.get_line_width(i))
		tp.width = ceilf(z.x) + 1.0
		z = Vector2(tp.width, tp.get_size().y)
	e.tp = tp
	e.g = z + LUFT * 2.0


func _malen() -> void:
	var tag: String = main.funktionen.sondertag.an if main.funktionen else ""  # Runde 216
	if tag == "stumm":  # der Text steht auf der Tafel (sonderschau.gd)
		return
	for b in an:
		var e: Dictionary = an[b]
		var a: float = e.a * (0.0 if not is_instance_valid(b) else 1.0 if _haelt(b) else b.modulate.a)
		if a <= 0.01 or e.get("draussen", true) or not e.r.has_area() or not e.has("tp"):
			continue
		var r := Rect2(e.s + e.v, e.g)
		kiste.bg_color.a = a
		kiste.border_color.a = a
		kiste.shadow_color.a = 0.3 * a
		var zip := zipfel(r, e.s)
		flaeche.draw_style_box(kiste, r)
		if not zip.is_empty():
			flaeche.draw_colored_polygon(zip, Color(PAPIER, a))
			flaeche.draw_polyline(PackedVector2Array([zip[0], zip[1], zip[2]]), Color(RAND, a), 3.0, true)
		e.tp.draw(flaeche.get_canvas_item(), r.position + LUFT, Color(TINTE, a))
		if tag == "musical":
			for i in 2:
				preload("res://sonderschau.gd").note(flaeche, r.position + Vector2(r.size.x + 6.0, 14.0) if i else r.position + Vector2(-16.0, r.size.y * 0.6), a, Time.get_ticks_msec() * 0.001)


## Dreieck vom Rand der Blase zur Figur: [Fuß, Spitze, Fuß]. Leer, wenn die Spitze in der Blase liegt
static func zipfel(r: Rect2, s: Vector2) -> PackedVector2Array:
	if r.grow(2.0).has_point(s):
		return PackedVector2Array()
	const B := 9.0
	const R := 16.0   # Rundung der Ecken
	var fuss := Vector2(clampf(s.x, r.position.x + R + B, r.end.x - R - B), clampf(s.y, r.position.y + R, r.end.y - R))
	var quer := Vector2(B, 0)
	if s.y > r.end.y:
		fuss.y = r.end.y - 2.0
	elif s.y < r.position.y:
		fuss.y = r.position.y + 2.0
	else:
		fuss.x = r.end.x - 2.0 if s.x > r.end.x else r.position.x + 2.0
		quer = Vector2(0, minf(B, r.size.y * 0.25))
	return PackedVector2Array([fuss - quer, fuss + (s - fuss).limit_length(30.0), fuss + quer])


func selbsttest() -> Array:
	var f := []
	var bild := Rect2(10, 58, 1260, 652)
	var eng := []
	for i in 7:  # sieben Leute auf einem Fleck
		eng.append({"s": Vector2(640 + i * 12, 400), "g": Vector2(300, 80), "i": 0})
	legen(eng, [], bild)
	var liegen: Array = eng.filter(func(e): return e.r.has_area())
	for a in liegen.size():
		for b in a:
			if liegen[a].r.intersects(liegen[b].r):
				f.append("sprechblasen übereinander %d %d" % [a, b])
		if not bild.encloses(liegen[a].r):
			f.append("sprechblase aus dem Bild %s" % liegen[a].r)
	if liegen.size() < 4:
		f.append("sprechblasen: nur %d von 7" % liegen.size())
	var schild := Rect2(560, 280, 160, 60)
	var eine := [{"s": Vector2(640, 400), "g": Vector2(300, 80), "i": 0}]
	legen(eine, [[schild, 12.0]], bild)
	if eine[0].r.intersects(schild):
		f.append("sprechblase vor dem Schild %s" % eine[0].r)
	legen(eine, [[bild, HART]], bild)
	if eine[0].r.has_area():
		f.append("sprechblase unter der Anzeige")
	return f + brabbeln.selbsttest()


# ================================================================ Kontrollbilder (--sprechblasen)

const PROBE := ["Willkommen im Affenmuseum! Alles hier ist uralt. Von letzter Woche.", "HONK! Halt, wer da? Ach, du bist es.", "Kennst du noch Ada? Letzte Runde 402 Bäume! Die Bäume kennen Ada auch noch.",
	"Ein Affe hat Berta gewinkt. Danach fehlte ein Brot.", "So spät noch wach? Hut ab.", "Gesucht: ein linker Stiefel. Er riecht nach Käse.", "Das war alles! Der Eintritt kostet zwei Bananen. Ach was, hier, nehmt welche."]

func posen() -> void:
	#      Name      wie viele  Meter  Tageszeit  Wetter   wo
	for p in [["zwei", 2, 5.0, 0.45, "trocken", "platz"], ["voll", 7, 7.0, 0.45, "trocken", "platz"], ["nah", 1, 1.6, 0.45, "trocken", "platz"], ["fern", 3, 16.0, 0.45, "trocken", "platz"], ["nacht", 2, 5.0, 0.0, "trocken", "platz"],
			["regen", 2, 5.0, 0.45, "regen", "platz"], ["nebel", 2, 6.0, 0.3, "trocken", "wald"], ["schild", 2, 6.0, 0.45, "trocken", "tor"]]:
		main.shot_posen.append(["blase_" + p[0], _bild.bind(p)])


func _bild(p: Array) -> void:
	for n in get_tree().get_nodes_in_group("blasenprobe"):
		n.queue_free()
	main.open_overlay("")
	main.day_time = p[3]
	main.world_event = "nebel" if p[0] == "nebel" else ""
	main.draussen.klima.force = p[4]
	var a: Vector3 = main._flat(main.CENTER) + Vector3(0, 0.2, 9)
	var b: Vector3 = a + Vector3(0, 0, 10)
	if p[5] == "wald":
		main.unlocked_zone = 12
		a = main.zonen._weg_punkt(1, main.ZR[10] + 8.0) + Vector3(0, 0.2, 0)
		b = main.zonen._weg_punkt(1, main.ZR[10] + 18.0)
	elif p[5] == "tor":
		a = main.LP.MITTE + Vector3(0, 0.2, 52)
		b = main.LP.MITTE + Vector3(0, 0.2, 70)
	main._pose(a, b, 0.0)
	main.zonen.sofort(a)
	var vorn := (b - a).slide(Vector3.UP).normalized()
	var quer := vorn.cross(Vector3.UP)
	for i in p[1]:
		var wo: Vector3 = main._flat(a) + vorn * (p[2] + 0.7 * (i % 3)) + quer * (i - (p[1] - 1) * 0.5) * 1.1
		var f: Dictionary = preload("res://figuren.gd").bauen(main, main, "affe" if i % 2 else "holz", wo, atan2(vorn.x, vorn.z), i)
		f.n.add_to_group("blasenprobe")
		var l := neu(f.n, 2.75 if i % 2 == 0 else 2.0)
		l.text = PROBE[i] if p[0] != "nah" else "Kennst du noch %s? Letzte Runde %d Bäume! Die Bäume kennen %s auch noch." % [main._pname(1), 402, main._pname(1)]
		l.visible = true
	await get_tree().create_timer(1.5).timeout
	if p[0] == "voll":
		var t := Time.get_ticks_usec()
		for i in 100:
			_setzen(get_viewport().get_camera_3d(), 0.016)
		print("BLASEN %d da, Setzen %.2f ms, Schilder %d" % [an.size(), (Time.get_ticks_usec() - t) / 100000.0, schilder.size()])
		t = Time.get_ticks_usec()
		for i in 20:
			_suchen(get_viewport().get_camera_3d())
		print("BLASEN Suchen %.2f ms alle 0,1 s, Labels %d" % [(Time.get_ticks_usec() - t) / 20000.0, get_tree().get_nodes_in_group(GRUPPE).size()])
