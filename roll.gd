# Dreh-Minispiel der geheimen Huette (v22): Zigarette, Joint oder Zigarre Schritt fuer Schritt selbst drehen.
# Alles wird live gezeichnet (keine Texturen). Ergebnis: Qualitaet 0..1 -> main.req_roll.
extends Control

signal done(recipe: String, quality: float)
signal cancelled

const STEPS := {
	"zigarette": ["grind", "paper", "filter", "fill", "roll", "lick"],
	"joint": ["grind", "paper", "tip", "fill", "roll", "lick"],
	"zigarre": ["stack", "roll", "wrap", "band"],
}
const TITLE := {"zigarette": "ZIGARETTE DREHEN", "joint": "JOINT BAUEN", "zigarre": "ZIGARRE ROLLEN"}
const HELP := {
	"grind": ["Zerbröseln", "Maus gedrückt halten und in der Drehschale im Kreis drehen."],
	"paper": ["Papes nehmen", "Klick auf das Papesheftchen."],
	"filter": ["Filter einlegen", "Den Filter mit der Maus ans linke Ende vom Paper ziehen."],
	"tip": ["Filter drehen", "Maus gedrückt halten und um die Pappe kreisen, bis sie aufgerollt ist."],
	"fill": ["Füllen", "Maus gedrückt halten und gleichmäßig über das Paper streichen."],
	"roll": ["Drehen", "Maus gedrückt halten und im Takt hoch und runter wackeln."],
	"lick": ["Anlecken", "Klick, wenn der Zeiger im grünen Bereich ist."],
	"stack": ["Blätter stapeln", "Klick 3x auf den Blätterstapel links."],
	"wrap": ["Deckblatt wickeln", "Maus gedrückt halten und um die Zigarre kreisen."],
	"band": ["Bauchbinde", "Klick, wenn der Zeiger im grünen Bereich ist."],
}
const BINS := 12
const WOOD := [Color(0.36, 0.23, 0.13), Color(0.42, 0.27, 0.15), Color(0.33, 0.21, 0.12)]

var recipe := "zigarette"
var font: Font
var sfx: Callable = func(_n): pass
var steps: Array = []
var si := 0
var t := 0.0
var prog := 0.0
var scores: Array = []
var pressed := false
var mouse := Vector2.ZERO
var last_ang := 0.0
var turned := 0.0
var drag := false
var filter_pos := Vector2.ZERO
var filter_set := false
var tip_set := false
var paper_k := 0.0        # 0 = im Heftchen, 1 = liegt auf dem Brett
var bins: Array = []
var roll_k := 0.0
var roll_y0 := 0.0
var roll_dir := 0
var roll_ext := 0.0
var roll_last := 0.0
var roll_n := 0
var roll_good := 0
var leaves := 0
var wrap_k := 0.0
var licked := 0.0
var banded := false
var crumbs: Array = []    # fallende Kruemel beim Fuellen [pos, vel, life]
var smoke: Array = []
var finished := false
var fertig_ms := 0
const TOR := preload("res://lesetor.gd")
var quality := 0.0
var flash := 0.0
var sanft := false             # Einstellung "Weniger Blitze"
var bits: Array = []      # feste Zufallspositionen fuer Knospen/Kruemel
var three_d := false      # v34: Tisch, Haende und Schale kommen als 3D-Ego-Ansicht von roll3d.gd


func start(r: String, f: Font, sound: Callable) -> void:
	recipe = r
	font = f if f else ThemeDB.fallback_font
	sfx = sound
	steps = STEPS[r]
	bins.resize(BINS)
	bins.fill(0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 22
	for i in 90:
		bits.append(Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).limit_length(1.0))
	if r == "zigarre":
		paper_k = 1.0
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


## v34: 3D-Ego-Ansicht direkt unter diese Steuerung legen (gleiche Bildschirm-Positionen fuer Klicks)
func add_3d(m: Node) -> void:
	var v: SubViewportContainer = load("res://roll3d.gd").new()
	get_parent().add_child(v)
	get_parent().move_child(v, get_index())
	v.setup(m, self)
	tree_exiting.connect(v.queue_free)
	three_d = true


func step() -> String:
	return "" if finished else steps[si]


func _c() -> Vector2:
	return size * 0.5


func bowl() -> Vector2:
	return _c() + Vector2(-330, 60)


func paper_rect() -> Rect2:
	var h := lerpf(130.0, 34.0 if recipe != "zigarre" else 48.0, roll_k)
	var ctr := _c() + Vector2(40, 60)
	return Rect2(ctr - Vector2(200, h * 0.5), Vector2(400, h))


func pack_rect() -> Rect2:
	return Rect2(_c() + Vector2(270, -60), Vector2(130, 84))


func filter_home() -> Vector2:
	return _c() + Vector2(335, 150)


func filter_target() -> Vector2:
	var pr := paper_rect()
	return Vector2(pr.position.x + 22, pr.get_center().y)


func _next(score: float) -> void:
	scores.append(clampf(score, 0.15, 1.0))
	sfx.call("pop")
	flash = 0.35
	si += 1
	t = 0.0
	prog = 0.0
	turned = 0.0
	pressed = false
	if si >= steps.size():
		finished = true
		fertig_ms = Time.get_ticks_msec()
		var s := 0.0
		for v in scores:
			s += v
		quality = s / scores.size()
		sfx.call("coin")


func _time_score(expect: float) -> float:
	return clampf(1.25 - t / (expect * 2.0), 0.55, 1.0)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_ESCAPE:
			cancelled.emit()
		elif finished and not event.echo and TOR.seit(fertig_ms) > TOR.LESEN_MIN and event.physical_keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
			done.emit(recipe, quality)
		get_viewport().set_input_as_handled()  # keine Spieltasten waehrend dem Drehen


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse = event.position
		if drag:
			filter_pos = mouse
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		mouse = event.position
		pressed = event.pressed
		if event.pressed:
			_click()
		else:
			_release()
	accept_event()


func _click() -> void:
	if finished:
		if TOR.seit(fertig_ms) > TOR.LESEN_MIN:
			done.emit(recipe, quality)
		return
	match step():
		"paper":
			if pack_rect().grow(20).has_point(mouse):
				_next(1.0)
		"filter":
			if mouse.distance_to(filter_home()) < 60.0:
				drag = true
				filter_pos = mouse
		"grind", "tip", "wrap":
			last_ang = (mouse - _circle_center()).angle()
		"roll":
			roll_y0 = mouse.y
			roll_ext = mouse.y
			roll_last = t
		"lick", "band":
			var was := step()
			_next(1.0 - absf(_needle() - 0.5) * 2.2)
			if was == "band":
				banded = true
		"stack":
			if mouse.distance_to(bowl()) < 130.0:
				leaves += 1
				sfx.call("pop")
				if leaves >= 3:
					_next(_time_score(2.5))


func _release() -> void:
	if step() == "filter" and drag:
		drag = false
		var d := filter_pos.distance_to(filter_target())
		if d < 80.0:
			filter_set = true
			_next(1.0 - d / 160.0)


func _circle_center() -> Vector2:
	match step():
		"grind":
			return bowl()
		"tip":
			return filter_home()
	return paper_rect().get_center()


func _needle() -> float:
	return (sin(t * 2.8 - PI / 2) + 1.0) * 0.5


func _process(delta: float) -> void:
	t += delta
	flash = maxf(0.0, flash - delta)
	if licked > 0.0 and licked < 1.0:
		licked = minf(1.0, licked + delta * 2.0)
	var s := step()
	if s in ["grind", "tip", "wrap"] and pressed:
		var a := (mouse - _circle_center()).angle()
		turned += absf(wrapf(a - last_ang, -PI, PI))
		last_ang = a
		var need := TAU * (4.0 if s == "grind" else 3.0)
		prog = minf(1.0, turned / need)
		if s == "wrap":
			wrap_k = prog
		if prog >= 1.0:
			if s == "tip":
				tip_set = true
			_next(_time_score(3.0))
	elif s == "fill" and pressed:
		_fill_tick(delta)
	elif s == "roll" and pressed:
		_roll_tick()
	if finished and steps[-1] == "lick" and licked == 0.0:
		licked = 0.01
	if si > steps.find("paper") or recipe == "zigarre":
		paper_k = minf(1.0, paper_k + delta * 3.0)
	for c in crumbs:
		c[1].y += 500.0 * delta
		c[0] += c[1] * delta
		c[2] -= delta
	crumbs = crumbs.filter(func(c): return c[2] > 0.0 and c[0].y < paper_rect().get_center().y + 10.0)
	if randf() < delta * 3.0:  # lila Lampen-Dunst
		smoke.append([Vector2(randf_range(-500, 500), 330) + _c(), randf_range(18, 40), 3.0])
	for p in smoke:
		p[0].y -= 22.0 * delta
		p[2] -= delta
	smoke = smoke.filter(func(p): return p[2] > 0.0)
	queue_redraw()


func _fill_tick(delta: float) -> void:
	if paper_rect().grow(30).has_point(mouse):
		var bi := clampi(int((mouse.x - paper_rect().position.x) / paper_rect().size.x * BINS), 0, BINS - 1)
		for k in [-1, 0, 1]:
			var j: int = bi + k
			if j >= 0 and j < BINS:
				bins[j] = minf(1.7, bins[j] + delta * (2.0 if k == 0 else 0.8))
		if randf() < 0.7:
			crumbs.append([mouse + Vector2(randf_range(-14, 14), -10), Vector2(randf_range(-20, 20), 60), 0.5])
	var sum := 0.0
	var mean := 0.0
	for b in bins:
		sum += minf(b, 1.0)
		mean += b
	prog = sum / BINS
	if prog < 0.97:
		return
	mean /= BINS
	var vari := 0.0
	for b in bins:
		vari += (b - mean) * (b - mean)
	_next(1.0 - clampf(sqrt(vari / BINS) * 1.6, 0.0, 0.7))  # gleichmaessig = gut, Klumpen = schlecht


func _roll_tick() -> void:
	var dir := signi(int(mouse.y - roll_ext))
	if dir != 0 and dir != roll_dir and absf(mouse.y - roll_ext) > 32.0:
		var gap := t - roll_last
		roll_last = t
		roll_n += 1
		if gap > 0.15 and gap < 0.75:  # im Takt
			roll_good += 1
		roll_dir = dir
		roll_ext = mouse.y
		sfx.call("pop")
	elif dir == roll_dir and dir != 0:
		roll_ext = mouse.y  # weiter in dieselbe Richtung: Umkehrpunkt wandert mit
	prog = minf(1.0, roll_n / 10.0)
	roll_k = prog
	if prog >= 1.0:
		_next(0.35 + 0.65 * float(roll_good) / roll_n)


# ---------------------------------------------------------------- Zeichnen

func _draw() -> void:
	var c := _c()
	if three_d:
		_draw_ui(c)
		return
	draw_rect(get_global_transform().affine_inverse() * get_viewport_rect(), Color(0.05, 0.02, 0.08, 0.86))
	var tb := Rect2(c - Vector2(520, 300), Vector2(1040, 640))
	for i in 16:  # Brett aus Planken
		var y := tb.position.y + i * 40.0
		draw_rect(Rect2(tb.position.x, y, tb.size.x, 39), WOOD[i % 3])
		draw_line(Vector2(tb.position.x, y + 39), Vector2(tb.end.x, y + 39), Color(0.18, 0.1, 0.05), 2)
		for k in 3:
			var gx := tb.position.x + fmod(i * 173.0 + k * 311.0, tb.size.x - 90.0)
			draw_line(Vector2(gx, y + 12), Vector2(gx + 90, y + 15 + k * 4), Color(0.25, 0.15, 0.08, 0.6), 1.5)
	draw_circle(c + Vector2(0, -330), 420.0, Color(0.7, 0.25, 1.0, 0.10))  # Lampen-Schein von oben
	draw_circle(c + Vector2(0, -330), 260.0, Color(0.85, 0.35, 1.0, 0.10))
	for p in smoke:
		draw_circle(p[0], p[1], Color(0.8, 0.6, 1.0, 0.05 * p[2]))
	draw_rect(tb, Color(0.12, 0.06, 0.03), false, 8.0)
	_draw_bowl()
	if recipe != "zigarre":
		_draw_pack()
		_draw_filter()
	_draw_paper()
	for cr in crumbs:
		draw_circle(cr[0], 3.0, _herb())
	_draw_header(c)
	if step() in ["lick", "band"]:
		_draw_needle(c + Vector2(40, 200))
	if step() in ["grind", "tip", "wrap", "fill", "roll"]:
		_bar(c + Vector2(-150, 255), 300.0, prog)
	if step() == "roll" and pressed:
		_hand(Vector2(paper_rect().position.x - 10, mouse.y), false)
		_hand(Vector2(paper_rect().end.x + 10, mouse.y), true)
	elif not finished:
		_hand(mouse, false)
	if finished:
		_draw_result(c)
	if flash > 0.0 and not sanft:
		draw_rect(get_global_transform().affine_inverse() * get_viewport_rect(), Color(1, 0.9, 1.0, flash * 0.35))


func _draw_ui(c: Vector2) -> void:  # nur Texte und Anzeigen ueber der 3D-Ansicht
	draw_rect(Rect2(Vector2(0, c.y - 300), Vector2(size.x, 190)), Color(0.05, 0.02, 0.08, 0.55))
	_draw_header(c)
	if step() in ["lick", "band"]:
		_draw_needle(c + Vector2(40, 200))
	if step() in ["grind", "tip", "wrap", "fill", "roll"]:
		_bar(c + Vector2(-150, 255), 300.0, prog)
	if step() == "stack":
		_text(bowl() + Vector2(0, 140), "Tabakblätter", 20, Color(1, 0.9, 0.7))
	if finished:
		_draw_result(c + Vector2(0, -40))
	if flash > 0.0 and not sanft:
		draw_rect(get_global_transform().affine_inverse() * get_viewport_rect(), Color(1, 0.9, 1.0, flash * 0.35))


func _herb() -> Color:
	return Color(0.42, 0.62, 0.25) if recipe == "joint" else Color(0.55, 0.36, 0.16)


func _text(pos: Vector2, s: String, sz: int, col: Color) -> void:
	s = tr(s)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var p := pos - Vector2(w * 0.5, 0)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 8, Color(0.08, 0.03, 0.1))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func _draw_header(c: Vector2) -> void:
	_text(c + Vector2(0, -250), TITLE[recipe], 40, Color(0.95, 0.75, 1.0))
	if finished:
		return
	var h: Array = HELP[step()]
	_text(c + Vector2(0, -200), "Schritt %d/%d: %s" % [si + 1, steps.size(), h[0]], 30, Color(1, 0.9, 0.55))
	_text(c + Vector2(0, -165), h[1], 22, Color(1, 1, 1))
	for i in steps.size():  # Schritt-Punkte
		var p := c + Vector2((i - (steps.size() - 1) * 0.5) * 34.0, -135)
		draw_circle(p, 9.0, Color(0.2, 0.1, 0.2))
		if i < si:
			draw_circle(p, 7.0, Color(0.6, 1.0, 0.5))
		elif i == si:
			draw_circle(p, 7.0 + sin(t * 6.0) * 1.5, Color(1, 0.85, 0.3))
	_text(c + Vector2(0, 300), "Esc = abbrechen", 18, Color(0.8, 0.75, 0.85))


func _draw_bowl() -> void:
	var b := bowl()
	if recipe == "zigarre":  # Blaetterstapel statt Schale
		for k in 3 - leaves:
			_leaf(b + Vector2(k * 6, -k * 8), 1.4, Color(0.5, 0.32, 0.15).lightened(k * 0.06), 0.3 * k)
		_text(b + Vector2(0, 140), "Tabakblätter", 20, Color(1, 0.9, 0.7))
		return
	draw_circle(b + Vector2(6, 10), 112.0, Color(0, 0, 0, 0.35))
	draw_circle(b, 108.0, Color(0.6, 0.6, 0.65))  # Drehschale aus Metall
	draw_circle(b, 96.0, Color(0.32, 0.32, 0.36))
	draw_arc(b, 102.0, 0, TAU, 48, Color(0.85, 0.85, 0.9), 3.0)
	var gi := steps.find("grind")
	var g := 1.0 if si > gi else (prog if step() == "grind" else 0.0)
	var fi := steps.find("fill")
	var left := 1.0 - (prog if step() == "fill" else (1.0 if si > fi else 0.0))
	var spin := turned if step() == "grind" else 0.0
	for i in 7:  # ganze Knospen/Blaetter werden kleiner
		var p: Vector2 = b + bits[i].rotated(spin * 0.3) * 55.0
		var r := 22.0 * (1.0 - g)
		if r > 1.0:
			if recipe == "joint":
				draw_circle(p, r, Color(0.45, 0.7, 0.3))
				draw_circle(p + Vector2(-r * 0.3, -r * 0.3), r * 0.4, Color(0.62, 0.82, 0.42))
				for k in 4:
					draw_line(p, p + Vector2.from_angle(k * 1.6 + i) * r * 1.1, Color(0.95, 0.55, 0.2), 2)
			else:
				_leaf(p, r / 30.0, Color(0.6, 0.4, 0.17), i * 0.9)
	var n := int(80.0 * g * left)
	for i in n:  # Kruemel
		var bp: Vector2 = bits[i % bits.size()]
		draw_circle(b + bp.rotated(spin * 0.5 + i) * 80.0 * (0.3 + 0.7 * fmod(i * 0.37, 1.0)), 3.0, _herb().lightened(fmod(i * 0.13, 0.3)))
	for k in 6:  # Zaehne der Drehschale
		var a := spin + k * TAU / 6
		draw_line(b + Vector2.from_angle(a) * 60.0, b + Vector2.from_angle(a) * 92.0, Color(0.78, 0.78, 0.82, 0.55), 4)
	if step() == "grind":
		draw_arc(b, 118.0 + sin(t * 6) * 3, 0, TAU, 48, Color(1, 0.9, 0.3), 3)
	_text(b + Vector2(0, 140), "Drehschale", 20, Color(1, 0.9, 0.7))


func _leaf(p: Vector2, s: float, col: Color, a: float) -> void:
	var pts := PackedVector2Array()
	for k in 12:
		var u := k / 11.0
		pts.append(Vector2(lerpf(-60, 60, u), -sin(u * PI) * 26.0))
	for k in range(1, 11):
		var u := 1.0 - k / 11.0
		pts.append(Vector2(lerpf(-60, 60, u), sin(u * PI) * 26.0))
	var xf := Transform2D(a, p).scaled_local(Vector2(s, s))
	draw_colored_polygon(xf * pts, col)
	draw_line(xf * Vector2(-60, 0), xf * Vector2(60, 0), col.darkened(0.35), 2)


func _draw_pack() -> void:
	var r := pack_rect()
	draw_rect(Rect2(r.position + Vector2(5, 6), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, Color(0.85, 0.2, 0.25) if recipe == "zigarette" else Color(0.95, 0.6, 0.15))
	draw_rect(r.grow(-6), Color(0.98, 0.95, 0.85), false, 2)
	_text(r.get_center() + Vector2(0, -2), "PAPES", 26, Color(1, 1, 1))
	_text(r.get_center() + Vector2(0, 26), "extra dünn", 14, Color(1, 0.95, 0.8))
	if step() == "paper":
		draw_rect(r.grow(10 + sin(t * 6) * 3), Color(1, 0.9, 0.3), false, 3)
	if paper_k > 0.0 and paper_k < 1.0:  # Paper fliegt raus
		var pr := paper_rect()
		var p := r.get_center().lerp(pr.get_center(), paper_k)
		var sz := Vector2(130, 60).lerp(pr.size, paper_k)
		draw_rect(Rect2(p - sz * 0.5, sz), Color(0.98, 0.97, 0.93))


func _draw_filter() -> void:
	var h := filter_home()
	if recipe == "zigarette":
		if filter_set:
			return
		var p := filter_pos if drag else h
		_cyl(Rect2(p - Vector2(32, 13), Vector2(64, 26)), Color(0.95, 0.62, 0.28))
		if not drag:
			_text(h + Vector2(0, 50), "Filter", 18, Color(1, 0.9, 0.7))
		if step() == "filter":
			draw_arc(filter_target(), 30.0 + sin(t * 6) * 4, 0, TAU, 32, Color(1, 0.9, 0.3), 3)
		return
	if tip_set:  # Joint: aufgerollte Pappe liegt schon im Paper
		return
	var k := prog if step() == "tip" else 0.0
	var w := lerpf(110.0, 26.0, k)
	draw_rect(Rect2(h - Vector2(w * 0.5, 22), Vector2(w, 44)), Color(0.88, 0.82, 0.66))
	for z in 3:
		draw_line(h + Vector2(-w * 0.5 + 10 + z * 8, -22), h + Vector2(-w * 0.5 + 10 + z * 8, 22), Color(0.6, 0.52, 0.38), 2)
	if k > 0.0:  # Spirale waechst
		var pts := PackedVector2Array()
		for i in 40:
			var a := i / 39.0 * TAU * (1.0 + 3.0 * k) + turned
			pts.append(h + Vector2.from_angle(a) * (3.0 + i * 0.4 * k))
		draw_polyline(pts, Color(0.5, 0.42, 0.3), 2)
	if step() == "tip":
		draw_arc(h, 70.0 + sin(t * 6) * 3, 0, TAU, 40, Color(1, 0.9, 0.3), 3)
	_text(h + Vector2(0, 50), "Pappe", 18, Color(1, 0.9, 0.7))


func _cyl(r: Rect2, col: Color) -> void:
	draw_rect(r, col)
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.3)), col.lightened(0.25))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.75), Vector2(r.size.x, r.size.y * 0.25)), col.darkened(0.25))


func _draw_paper() -> void:
	if paper_k < 1.0:
		return
	var pr := paper_rect()
	var wob := 0.0
	if step() == "roll" and pressed:
		wob = clampf((mouse.y - roll_y0) / 200.0, -0.08, 0.08)
	draw_set_transform(pr.get_center(), wob, Vector2.ONE)
	var lr := Rect2(-pr.size * 0.5, pr.size)
	draw_rect(Rect2(lr.position + Vector2(6, 8), lr.size), Color(0, 0, 0, 0.3))
	if recipe == "zigarre":
		_draw_cigar(lr)
	else:
		_draw_roll(lr)
	if step() == "fill":
		draw_rect(lr.grow(6), Color(1, 0.9, 0.3, 0.5 + sin(t * 6) * 0.2), false, 3)
	draw_set_transform(Vector2.ZERO)


func _draw_roll(lr: Rect2) -> void:
	var col := Color(0.98, 0.97, 0.93)
	if recipe == "joint" and roll_k > 0.5:  # Tuete: vorne dicker
		var h := lr.size.y
		var pts := PackedVector2Array([lr.position + Vector2(0, h * 0.3), Vector2(lr.end.x, lr.position.y - h * 0.25), Vector2(lr.end.x, lr.end.y + h * 0.25), Vector2(lr.position.x, lr.end.y - h * 0.3)])
		draw_colored_polygon(pts, col)
	else:
		draw_rect(lr, col)
	if roll_k < 0.5:
		draw_line(Vector2(lr.position.x, 0), Vector2(lr.end.x, 0), Color(0.85, 0.84, 0.8), 1.5)  # Knick
		draw_rect(Rect2(lr.position.x, lr.position.y, lr.size.x, 10), Color(0.93, 0.9, 0.8))  # Klebestreifen
	for i in BINS:  # Fuellung
		var cnt := int(minf(bins[i], 1.7) * 14.0 * (1.0 - roll_k * 0.8))
		for k in cnt:
			var bx := lr.position.x + (i + fmod(k * 0.618, 1.0)) * lr.size.x / BINS
			var by := lerpf(-lr.size.y * 0.3, lr.size.y * 0.3, fmod(k * 0.37 + i * 0.11, 1.0))
			draw_circle(Vector2(bx, by), 3.5, _herb().lightened(fmod(k * 0.21, 0.3)))
	if roll_k > 0.0:  # Paper rollt sich ein: Glanz oben, Schatten unten
		draw_rect(Rect2(lr.position.x, lr.position.y, lr.size.x, lr.size.y * 0.25), Color(1, 1, 1, 0.6 * roll_k))
		draw_rect(Rect2(lr.position.x, lr.end.y - lr.size.y * 0.25, lr.size.x, lr.size.y * 0.25), Color(0.7, 0.68, 0.64, 0.5 * roll_k))
	if filter_set or tip_set:
		var full := roll_k > 0.6
		_cyl(Rect2(Vector2(lr.position.x, -lr.size.y * (0.5 if full else 0.2)), Vector2(46, lr.size.y * (1.0 if full else 0.4))),
			Color(0.95, 0.62, 0.28) if filter_set else Color(0.88, 0.82, 0.66))
	if licked > 0.0:
		draw_rect(Rect2(lr.position.x, -3, lr.size.x * licked, 5), Color(1, 1, 1, 0.8))
		if licked < 1.0:  # Zunge
			draw_circle(Vector2(lr.position.x + lr.size.x * licked, -24), 18.0, Color(1, 0.45, 0.55))


func _draw_cigar(lr: Rect2) -> void:
	if roll_k < 0.05:
		if leaves == 0:
			draw_rect(lr, Color(0.25, 0.15, 0.08, 0.35), false, 2)
		for k in leaves:
			_leaf(Vector2(k * 10, -k * 6), 3.0, Color(0.5, 0.32, 0.15).lightened(k * 0.07), 0.0)
		return
	draw_rect(lr, Color(0.45, 0.28, 0.13))
	draw_rect(Rect2(lr.position, Vector2(lr.size.x, lr.size.y * 0.3)), Color(0.58, 0.38, 0.18))
	var wraps := int(14 * wrap_k) + (14 if si > steps.find("wrap") else 0)
	for k in mini(wraps, 14):  # Deckblatt-Wicklung
		var x := lr.position.x + fmod(k * 29.0, lr.size.x - 18.0)
		draw_line(Vector2(x, lr.position.y), Vector2(x + 18, lr.end.y), Color(0.3, 0.18, 0.08), 3)
	draw_circle(Vector2(lr.end.x, 0), lr.size.y * 0.5, Color(0.42, 0.26, 0.12))
	if banded:
		draw_rect(Rect2(lr.position.x + 60, lr.position.y - 2, 40, lr.size.y + 4), Color(0.8, 0.12, 0.12))
		draw_rect(Rect2(lr.position.x + 74, lr.position.y - 2, 12, lr.size.y + 4), Color(1, 0.8, 0.25))


func _draw_needle(p: Vector2) -> void:
	var w := 420.0
	var r := Rect2(p - Vector2(w * 0.5, 16), Vector2(w, 32))
	draw_rect(r, Color(0.2, 0.08, 0.1))
	draw_rect(Rect2(p - Vector2(w * 0.12, 16), Vector2(w * 0.24, 32)), Color(0.4, 0.85, 0.35))
	draw_rect(Rect2(p - Vector2(w * 0.04, 16), Vector2(w * 0.08, 32)), Color(0.7, 1.0, 0.5))
	var x := r.position.x + _needle() * w
	draw_rect(Rect2(x - 4, r.position.y - 10, 8, 52), Color(1, 1, 1))
	draw_rect(r, Color(1, 0.9, 0.6), false, 3)


func _bar(p: Vector2, w: float, v: float) -> void:
	draw_rect(Rect2(p, Vector2(w, 18)), Color(0.15, 0.06, 0.15))
	draw_rect(Rect2(p, Vector2(w * v, 18)), Color(0.8, 0.45, 1.0))
	draw_rect(Rect2(p, Vector2(w, 18)), Color(1, 0.9, 1.0), false, 2)


func _hand(p: Vector2, flip: bool) -> void:
	var s := -1.0 if flip else 1.0
	var skin := Color(0.98, 0.78, 0.62)
	for k in 4:  # Finger
		draw_rect(Rect2(p + Vector2(s * (4 + k * 9) - 4, -30 - (6 if k in [1, 2] else 0)), Vector2(8, 26)), skin.darkened(0.08))
	draw_circle(p + Vector2(s * 16, 0), 20.0, skin)
	draw_rect(Rect2(p + Vector2(s * 16 - 13, 12), Vector2(26, 30)), Color(0.75, 0.2, 0.15))  # Holzfaeller-Aermel
	draw_circle(p + Vector2(-s * 4, -6), 8.0, skin.darkened(0.05))  # Daumen


func _draw_result(c: Vector2) -> void:
	var box := Rect2(c - Vector2(330, 215), Vector2(660, 215))
	draw_rect(box, Color(0.12, 0.05, 0.14, 0.92))
	draw_rect(box, Color(0.85, 0.5, 1.0), false, 4)
	var stars := stars_of(quality)
	for i in 3:
		var p := c + Vector2((i - 1) * 70, -170)
		var col := Color(1, 0.85, 0.2) if i < stars else Color(0.3, 0.25, 0.3)
		var pts := PackedVector2Array()
		for k in 10:
			pts.append(p + Vector2.from_angle(-PI / 2 + k * PI / 5) * (30.0 if k % 2 == 0 else 13.0))
		draw_colored_polygon(pts, col)
	var nm: String = {"zigarette": "Zigarette", "joint": "Joint", "zigarre": "Zigarre"}[recipe]
	var word: String = ["Krumm, aber rauchbar", "Sauber gedreht!", "MEISTERWERK!"][stars - 1]
	_text(c + Vector2(0, -100), "%s fertig: %s" % [nm, word], 32, Color(1, 0.92, 0.6))
	_text(c + Vector2(0, -64), "Qualität %d %%" % int(quality * 100.0), 24, Color(0.9, 0.8, 1.0))
	if stars >= 2:
		_text(c + Vector2(0, -30), "Bonus: +%d extra!" % (stars - 1), 24, Color(0.6, 1.0, 0.5))
	_text(c + Vector2(0, 200), "Klick oder [E] = einpacken", 22, Color(1, 1, 1))


static func stars_of(q: float) -> int:
	return 1 + int(q >= 0.7) + int(q >= 0.88)


## Nur fuer Screenshots (--drehsi=N): springt zu Schritt n, Teil k davon schon erledigt
func jump(n: int, k: float) -> void:
	for i in n:
		match steps[i]:
			"filter":
				filter_set = true
			"tip":
				tip_set = true
			"fill":
				for b in BINS:
					bins[b] = 0.9 + 0.2 * sin(b)
			"roll":
				roll_k = 1.0
			"stack":
				leaves = 3
			"wrap":
				wrap_k = 1.0
		scores.append(0.9)
	si = n
	finished = si >= steps.size()
	turned = k * TAU * 4.0
	prog = k
	match step():
		"fill":
			for b in BINS:
				bins[b] = clampf(k * 2.0 - b / float(BINS), 0.0, 1.2)
		"roll":
			roll_k = k
		"wrap":
			wrap_k = k
	if si >= steps.size():
		finished = true
		fertig_ms = Time.get_ticks_msec()
		quality = 0.93
		licked = 1.0
		banded = true
	mouse = _c() + Vector2(60, 40)
