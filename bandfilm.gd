extends Node
## Runde 216 Musik zum Stummfilm: an einem aufgespannten Stück Zeltwand läuft ein alter Film, und deine Töne machen, was darin passiert.
## Affe Karlo geht durch den Dschungel. Saite 1: er springt. Saite 2: eine Torte fliegt. Saite 3: der Regenschirm geht auf. Saite 4: ein Huhn läuft mit.
## Daneben: er stolpert. Womit man am meisten spielt, das entscheidet, wie der Film ausgeht. Sechs Enden, der Host merkt sie sich je Spieler.
## Alle, die mitspielen, machen denselben Film. Gezeichnet wird in ein kleines Bild, nur ein paar Mal in der Sekunde: das kostet am Handy fast nichts.

const GROSS := Vector2i(400, 250)
const BILDER := [12.0, 10.0]    # in der Sekunde: PC, Handy
const ENDEN := ["Karlo springt bis zum Mond", "Die große Tortenschlacht", "Karlo fliegt davon", "Der König der Hühner", "Alle tanzen zusammen", "Die Bananenschale"]
const HELL := Color(0.93, 0.86, 0.7)
const DUNKEL := Color(0.17, 0.11, 0.07)
const GRAU := Color(0.55, 0.43, 0.3)
const HUEHNER := 7
const TITEL_MS := 5000
const ENDE_MS := 9000           # so lange vor dem Schluss fängt das Ende an

var main: Node
var fk: Node
var zahl := [0, 0, 0, 0]
var patzer := 0
var key := -1
var gemeldet := -1
var ende := -1
var weg := 0.0
var seit := {"sprung": 9.0, "torte": 9.0, "schirm": 9.0, "huhn": 9.0, "stolper": 9.0}
var huehner := 0
var flug := 0.0
var acc := 0.0
var uhr := 0.0
var bild: SubViewport
var blatt: Control
var tuch: Node3D
var gast := {}                  # Host: Spieler -> Lied, in dem er sein Ende schon gemeldet hat


func an() -> bool:
	return bool(main.cfg.get("band_film", true))


func meine(nm: String) -> Array:
	return main.prog.get("bandmehr", {}).get("film", {}).get(nm, []).map(func(x): return int(x))


func _neu() -> void:
	if key == main.juke.start_ms:
		return
	key = main.juke.start_ms
	zahl = [0, 0, 0, 0]
	patzer = 0
	ende = -1
	huehner = 0
	weg = 0.0


## Alle Rechner: jemand trifft diese Saite
func tipp(s: int) -> void:
	if not main.juke.playing:
		return
	_neu()
	zahl[s] += 1
	seit[["sprung", "torte", "schirm", "huhn"][s]] = 0.0
	if s == 3:
		huehner = mini(HUEHNER, 1 + zahl[3] / 4)


func stolpern() -> void:
	if main.juke.playing:
		_neu()
		patzer += 1
		seit.stolper = 0.0


## Wie der Film ausgeht: viel daneben die Bananenschale, alles gleich viel der Tanz, sonst was am meisten zu hören war
static func ausgang(z: Array, daneben: int) -> int:
	var alle: int = z[0] + z[1] + z[2] + z[3]
	if alle < 6 or daneben * 3 > alle:
		return 5
	var meist: int = z.find(z.max())
	return 4 if z[meist] < alle * 0.3 else meist


@rpc("any_peer", "call_local", "reliable")
func req_ende(e: int) -> void:
	if multiplayer.is_server():
		_merken(main._sender(), e)


func _merken(s: int, e: int) -> bool:
	if e < 0 or e >= ENDEN.size() or not fk.bandheld.wer.has(s) or not main.juke.playing or main.juke.auto or gast.get(s, -1) == main.juke.start_ms:
		return false
	gast[s] = main.juke.start_ms
	var nm: String = main._pname(s)
	if e in meine(nm):
		return false
	var d: Dictionary = fk.bandmehr.daten()
	d.film[nm] = meine(nm) + [e]
	fk.bandmehr.merken(d)
	neu.rpc_id(s, d.film[nm].size())
	return true


@rpc("authority", "call_local", "reliable")
func neu(n: int) -> void:
	if fk.bandheld.spiele and not fk.bandheld.headless:
		fk.bandshow.sagen(tr("Du kennst alle Enden! Deine Leinwand hat jetzt einen goldenen Rahmen.") if n >= ENDEN.size() else tr("Ein neues Ende! Du kennst jetzt %d von %d.") % [n, ENDEN.size()])
		main.play_sfx("applaus", main.drum_p, -6.0)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.juke == null or fk.bandheld == null:
		return
	var b: Node = fk.bandheld
	var da: bool = b.spiele and not b.headless and an() and not fk.bandmehr.frage.an and b.ruhe.an and b.bahnen.has(main._my_id())
	if tuch and is_instance_valid(tuch):
		tuch.visible = da
	if not da:
		return
	if tuch == null or not is_instance_valid(tuch):
		_bauen(b.bahnen[main._my_id()].n)
	uhr += delta
	for k in seit:
		seit[k] += delta
	var sch: float = 0.0 if seit.stolper < 1.0 else (1.0 if main.juke.playing else 0.0)
	weg += delta * 62.0 * sch
	flug = move_toward(flug, 1.0 if seit.schirm < 0.7 else 0.0, delta * 2.4)
	if main.juke.playing and not main.juke.auto and not main.juke.lied.is_empty():
		_neu()
		if ende < 0 and main.juke.jetzt() > int(main.juke.lied.ende) - ENDE_MS and main.juke.jetzt() > 15000:
			ende = ausgang(zahl, patzer)
			if gemeldet != key:
				gemeldet = key
				req_ende.rpc_id(1, ende)
	acc -= delta
	if acc <= 0.0:
		acc = 1.0 / BILDER[int(main.mobile)]
		blatt.queue_redraw()
		bild.render_target_update_mode = SubViewport.UPDATE_ONCE


# ---------------------------------------------------------------- Leinwand

func _bauen(bahn: Node3D) -> void:
	if bild == null:
		bild = SubViewport.new()
		bild.size = GROSS
		bild.disable_3d = true
		bild.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(bild)
		blatt = Control.new()
		blatt.size = GROSS
		blatt.draw.connect(_malen)
		bild.add_child(blatt)
	tuch = Node3D.new()
	tuch.name = "Stummfilm"
	bahn.add_child(tuch)
	var links: bool = fk.bandheld.wer[main._my_id()][1] in [1, 3]
	tuch.position = Vector3(-3.75 if links else 3.75, 1.35, -5.0)   # daneben bleiben die Affen, die Boxen und der Riese zu sehen
	tuch.rotation.y = 0.5 if links else -0.5
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 1.25)
	var st := StandardMaterial3D.new()
	st.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st.albedo_texture = bild.get_texture()
	st.albedo_color = Color(0.95, 0.95, 0.95)
	_flaeche(q, st, Vector3.ZERO)
	var gold: bool = meine(fk.ich()).size() >= ENDEN.size()
	var holz := StandardMaterial3D.new()
	holz.albedo_color = Color(1.0, 0.74, 0.18) if gold else Color(0.36, 0.2, 0.1)
	for e in [[Vector3(2.16, 0.08, 0.06), Vector3(0, 0.66, 0)], [Vector3(2.16, 0.08, 0.06), Vector3(0, -0.66, 0)], [Vector3(0.08, 1.4, 0.06), Vector3(-1.04, 0, 0)], [Vector3(0.08, 1.4, 0.06), Vector3(1.04, 0, 0)],
			[Vector3(0.07, 1.9, 0.05), Vector3(-0.85, -0.9, -0.06)], [Vector3(0.07, 1.9, 0.05), Vector3(0.85, -0.9, -0.06)]]:
		var bm := BoxMesh.new()
		bm.size = e[0]
		_flaeche(bm, holz, e[1])


func _flaeche(m: Mesh, st: Material, wo: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = st
	mi.position = wo
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tuch.add_child(mi)


func _malen() -> void:
	var c := blatt
	var g := Vector2(GROSS)
	var flacker := 0.94 + 0.06 * sin(uhr * 31.0)
	c.draw_rect(Rect2(Vector2.ZERO, g), HELL * Color(flacker, flacker, flacker))
	var jetzt: int = main.juke.jetzt()
	if not main.juke.playing:
		_karte(c, tr("Gleich beginnt der Film") if fk.bandheld.lied_da[0] == "" else tr("Ende"), "")
	elif jetzt < TITEL_MS:
		_karte(c, tr("Karlo geht spazieren"), tr("Ein Film mit Musik von euch"))
	elif ende >= 0:
		if int(main.juke.lied.ende) - jetzt < ENDE_MS - 6300:
			_karte(c, tr(ENDEN[ende]), tr("Ende"))
		else:
			_schluss(c, g)
	else:
		_gang(c, g)
	# alter Film: Kratzer, Staub, dunkler Rand
	var z := int(uhr * 11.0)
	for i in 2:
		var x := float(absi(hash(z / 5 + i * 31)) % GROSS.x)
		c.draw_line(Vector2(x, 0), Vector2(x + 2, g.y), Color(DUNKEL, 0.16), 1.0)
	for i in 6:
		c.draw_circle(Vector2(absi(hash(z + i * 17)) % GROSS.x, absi(hash(z * 3 + i * 7)) % GROSS.y), 1.5 + i % 2, Color(DUNKEL, 0.45))
	c.draw_rect(Rect2(Vector2.ZERO, g), Color(DUNKEL, 0.75), false, 14.0)


func _karte(c: Control, gross: String, klein: String) -> void:
	var f: Font = main.font_bold
	c.draw_rect(Rect2(0, 0, GROSS.x, GROSS.y), DUNKEL)
	c.draw_rect(Rect2(20, 20, GROSS.x - 40, GROSS.y - 40), HELL, false, 3.0)
	c.draw_multiline_string(f, Vector2(34, 112), gross, HORIZONTAL_ALIGNMENT_CENTER, GROSS.x - 68, 30, -1, HELL)
	c.draw_string(f, Vector2(30, 206), klein, HORIZONTAL_ALIGNMENT_CENTER, GROSS.x - 60, 18, HELL)


func _wald(c: Control, g: Vector2, x: float) -> void:
	c.draw_circle(Vector2(330, 52), 20, Color(HELL.lightened(0.6)))
	for i in 7:
		var p := fposmod(i * 90.0 - x * 0.35, 630.0) - 60.0
		c.draw_rect(Rect2(p, 90, 11, 110), GRAU.lightened(0.25))
		for k in 3:
			c.draw_circle(Vector2(p + 5 + (k - 1) * 22, 84 - (12 if k == 1 else 0)), 23, GRAU.lightened(0.32))
	c.draw_rect(Rect2(0, 196, g.x, g.y - 196), GRAU)
	for i in 9:
		var p := fposmod(i * 60.0 - x, 540.0) - 40.0
		c.draw_line(Vector2(p, 196), Vector2(p - 5, 186), DUNKEL, 2.0)
		c.draw_line(Vector2(p, 196), Vector2(p + 6, 187), DUNKEL, 2.0)


## Karlo mit Hut, Schwanz und Stock. p = Füße
func _affe(c: Control, p: Vector2, w: float, s := 1.0, schritt := 0.0, hut := true) -> void:
	c.draw_set_transform(p, w, Vector2(s, s))
	c.draw_arc(Vector2(-26, -34), 13, 0.4, 4.6, 10, DUNKEL, 4.0)
	for k in 2:
		var b := sin(schritt + k * PI) * 13.0
		c.draw_line(Vector2(0, -26), Vector2(b, -1), DUNKEL, 7.0)
		c.draw_line(Vector2(b, -2), Vector2(b + 9, -2), DUNKEL, 6.0)
		c.draw_line(Vector2(0, -46), Vector2(-b + 9 * k, -30), DUNKEL, 5.0)
	c.draw_circle(Vector2(0, -36), 15, DUNKEL)
	c.draw_circle(Vector2(3, -62), 16, DUNKEL)
	c.draw_circle(Vector2(-12, -63), 6, GRAU)
	c.draw_circle(Vector2(9, -59), 10, HELL)
	c.draw_circle(Vector2(8, -63), 2.4, DUNKEL)
	c.draw_circle(Vector2(14, -63), 2.4, DUNKEL)
	c.draw_arc(Vector2(11, -57), 4.5, 0.3, 2.6, 6, DUNKEL, 2.0)
	if hut:
		c.draw_rect(Rect2(-15, -80, 36, 5), DUNKEL)
		c.draw_circle(Vector2(3, -82), 11, DUNKEL)
	c.draw_set_transform(Vector2.ZERO)


func _huhn(c: Control, p: Vector2, n: int, krone := false) -> void:
	p.y -= absf(sin(uhr * 11.0 + n)) * 5.0
	c.draw_circle(p + Vector2(0, -12), 10, HELL.lightened(0.5))
	c.draw_circle(p + Vector2(8, -23), 6, HELL.lightened(0.5))
	c.draw_line(p + Vector2(13, -23), p + Vector2(19, -21), DUNKEL, 3.0)
	c.draw_circle(p + Vector2(9, -24), 1.5, DUNKEL)
	c.draw_line(p + Vector2(-9, -15), p + Vector2(-17, -23), DUNKEL, 3.0)
	for k in 2:
		c.draw_line(p + Vector2(-3 + k * 6, -3), p + Vector2(-3 + k * 6 + sin(uhr * 14.0 + n + k * 3) * 4, 3), DUNKEL, 2.0)
	if krone:
		_krone(c, p + Vector2(8, -30), 0.5)


func _krone(c: Control, p: Vector2, s: float) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-14, 0) * s, p + Vector2(-16, -16) * s, p + Vector2(-6, -8) * s, p + Vector2(0, -20) * s, p + Vector2(6, -8) * s, p + Vector2(16, -16) * s, p + Vector2(14, 0) * s]), HELL.lightened(0.6))


func _torte(c: Control, p: Vector2) -> void:
	c.draw_rect(Rect2(p + Vector2(-13, -6), Vector2(26, 11)), HELL.lightened(0.6))
	c.draw_rect(Rect2(p + Vector2(-15, 4), Vector2(30, 4)), DUNKEL)
	c.draw_circle(p + Vector2(0, -9), 4, DUNKEL)


func _schirm(c: Control, p: Vector2) -> void:
	c.draw_line(p, p + Vector2(0, -44), DUNKEL, 3.0)
	var pu := PackedVector2Array()
	for i in 11:
		pu.append(p + Vector2(0, -40) + Vector2(cos(PI + PI * i / 10.0) * 34.0, sin(PI + PI * i / 10.0) * 24.0))
	c.draw_colored_polygon(pu, DUNKEL)


func _gang(c: Control, g: Vector2) -> void:
	_wald(c, g, weg)
	for n in huehner:
		_huhn(c, Vector2(118 - n * 27, 214 + (n % 2) * 8), n)
	var hoch := 0.0
	if seit.sprung < 0.6:
		hoch = 62.0 * sin(seit.sprung / 0.6 * PI)
	hoch += 58.0 * smoothstep(0.0, 1.0, flug)
	# ein Baumstamm oder eine Pfütze, über die er springen könnte
	var hin := fposmod(420.0 - weg, 520.0) - 40.0
	c.draw_circle(Vector2(hin, 200), 13, DUNKEL)
	c.draw_circle(Vector2(hin, 200), 8, GRAU.lightened(0.3))
	var p := Vector2(168, 216 - hoch)
	if hin > 150 and hin < 186 and hoch < 14:
		p.y -= 16   # sonst steigt er drüber
	var w := 0.0
	if seit.stolper < 1.0:   # plumps: er liegt, der Hut fliegt
		w = -PI / 2.0 * smoothstep(0.0, 0.2, seit.stolper) * (1.0 - smoothstep(0.75, 1.0, seit.stolper))
		c.draw_circle(Vector2(176, 120 - 60 * sin(minf(seit.stolper, 1.0) * PI)), 10, DUNKEL)
		for k in 4:
			c.draw_circle(Vector2(208 + 22 * cos(uhr * 7.0 + k * 1.57), 168 + 8 * sin(uhr * 7.0 + k * 1.57)), 3, HELL.lightened(0.7))
	if flug > 0.05:
		_schirm(c, p + Vector2(14, -58))
	_affe(c, p, w, 1.0, uhr * 9.0 if hoch < 5.0 else 1.2, seit.stolper >= 1.0)
	if seit.torte < 0.8:   # die Torte kommt von rechts und klatscht ihm manchmal ins Gesicht
		var k: float = seit.torte / 0.8
		var trifft: bool = zahl[1] % 3 == 0
		var o := Vector2(lerpf(410, 188 if trifft else -20, minf(1.0, k * (1.6 if trifft else 1.0))), 150 - 46 * sin(k * PI))
		if trifft and k > 0.62:
			for i in 7:
				c.draw_circle(p + Vector2(12, -60) + Vector2.from_angle(i * 0.9) * (6 + 22 * (k - 0.6)), 6, HELL.lightened(0.6))
		else:
			_torte(c, o)
	for i in 4:   # womit gerade am meisten gespielt wird
		var voll: float = float(zahl[i]) / maxf(1.0, zahl.max())
		c.draw_rect(Rect2(150 + i * 28, 232 - 12 * voll, 20, 12 * voll + 1), HELL if i == zahl.find(zahl.max()) else DUNKEL)


func _schluss(c: Control, g: Vector2) -> void:
	var t: float = clampf((ENDE_MS - (int(main.juke.lied.ende) - main.juke.jetzt())) / 6300.0, 0.0, 1.0)
	match ende:
		0:
			c.draw_rect(Rect2(0, 0, g.x, g.y), DUNKEL)
			for i in 26:
				c.draw_circle(Vector2(absi(hash(i * 71)) % GROSS.x, absi(hash(i * 37)) % 190), 1.6, HELL)
			c.draw_circle(Vector2(290, 96), 52, HELL)
			c.draw_circle(Vector2(272, 82), 9, GRAU.lightened(0.4))
			c.draw_circle(Vector2(308, 112), 12, GRAU.lightened(0.4))
			if t < 0.55:
				c.draw_set_transform(Vector2.ZERO)
				var p := Vector2(lerpf(40, 285, t / 0.55), lerpf(250, 60, sin(t / 0.55 * PI * 0.5)))
				c.draw_circle(p, 17, HELL)
				_affe(c, p + Vector2(0, 30), t * 24.0, 0.7)
			else:
				_affe(c, Vector2(288, 50), 0.12 * sin(uhr * 6.0), 0.8, uhr * 8.0)
		1:
			_wald(c, g, 0.0)
			_affe(c, Vector2(80, 216), 0.0, 1.0, uhr * 9.0)
			c.draw_set_transform(Vector2(400, 0), 0.0, Vector2(-1, 1))
			for i in 3:
				_huhn(c, Vector2(60 + i * 34, 214), i)
			for i in 9:
				var k := fposmod(uhr * 0.9 + i * 0.13, 1.0)
				_torte(c, Vector2(lerpf(110, 330, k) if i % 2 == 0 else lerpf(330, 90, k), 170 - 90 * sin(k * PI)))
			for i in int(t * 26):
				c.draw_circle(Vector2(30 + absi(hash(i * 13)) % 340, 60 + absi(hash(i * 29)) % 170), 7 + i % 6, HELL.lightened(0.6))
		2:
			c.draw_rect(Rect2(0, 0, g.x, g.y), HELL)
			for i in 6:
				var p := Vector2(i * 80 - 10, fposmod(i * 67 + uhr * 60.0, 300.0) - 30.0)
				for k in 3:
					c.draw_circle(p + Vector2(k * 18, -6 if k == 1 else 0), 15, GRAU.lightened(0.55))
			var p := Vector2(200 + 40 * sin(uhr * 1.6), lerpf(210, 118, t))
			_schirm(c, p + Vector2(14, -58))
			_affe(c, p, 0.16 * sin(uhr * 2.0), 1.0, sin(uhr * 3.0))
			_huhn(c, p + Vector2(-60, 26), 2)
		3:
			_wald(c, g, 0.0)
			c.draw_rect(Rect2(168, 150, 64, 66), DUNKEL)
			_affe(c, Vector2(200, 168), 0.0, 1.0, 0.4, false)
			_krone(c, Vector2(203, lerpf(-20, 92, minf(1.0, t * 2.2))), 1.1)
			for i in 10:
				_huhn(c, Vector2(30 + (i % 5) * 32 + (210 if i >= 5 else 0), 214 + (i % 2) * 10), i, t > 0.7)
		4:
			_wald(c, g, 0.0)
			for i in 3:
				_affe(c, Vector2(90 + i * 110, 216 - 22 * absf(sin(uhr * 6.0 + i))), 0.25 * sin(uhr * 6.0 + i), 1.0 if i == 1 else 0.8, uhr * 9.0 + i)
			for i in 4:
				_huhn(c, Vector2(42 + i * 108, 224), i)
			for i in 14:
				c.draw_rect(Rect2(Vector2(absi(hash(i * 41)) % GROSS.x, fposmod(i * 53 + uhr * 90.0, 250.0)), Vector2(6, 6)), DUNKEL if i % 2 == 0 else HELL.lightened(0.6))
		_:
			_wald(c, g, minf(t, 0.35) * 300.0)
			if t < 0.35:
				_affe(c, Vector2(lerpf(60, 200, t / 0.35), 216), 0.0, 1.0, uhr * 9.0)
			else:
				var k := clampf((t - 0.35) / 0.3, 0.0, 1.0)
				_affe(c, Vector2(lerpf(200, 300, k), 216 - 110 * sin(k * PI)), -1.6 + k * TAU * 2.0 if k < 1.0 else -PI / 2.0, 1.0, 0.0, false)
			c.draw_arc(Vector2(214, 206), 9, 0.2, PI - 0.2, 8, HELL.lightened(0.6), 6.0)


func kachel(o: Control) -> void:
	var g: Node = main.guistil
	var n: int = meine(fk.ich()).size()
	var text: String = tr("Neben deiner Bahn läuft ein alter Film, und deine Töne machen, was darin passiert. Jede Saite tut etwas anderes. Der Film kann auf sechs Arten ausgehen, du kennst %d davon.") % n
	for e in meine(fk.ich()):
		text += "\n" + tr(ENDEN[clampi(e, 0, ENDEN.size() - 1)])
	g.kachel(o, "bi_film", g.GOLD, "Musik zum Stummfilm", text, [["Film ausmachen" if an() else "Film anmachen", true, func():
		main.cfg["band_film"] = not an()
		main._save_settings()
		main._fill_overlay()]], "card_max" if n >= ENDEN.size() else "card")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for e in [[[20, 5, 5, 5], 2, 0], [[5, 20, 5, 5], 2, 1], [[5, 5, 20, 5], 0, 2], [[5, 5, 5, 20], 0, 3], [[10, 10, 10, 10], 3, 4], [[10, 10, 10, 10], 20, 5], [[0, 0, 0, 0], 0, 5]]:
		if ausgang(e[0], e[1]) != e[2]:
			f.append("bandfilm: %s geht falsch aus" % [e])
	var ich: int = main._my_id()
	var b: Node = fk.bandheld
	var merk := [b.wer, main.juke.playing, main.juke.auto, main.juke.start_ms]
	main.juke.playing = true
	main.juke.auto = false
	b.wer = {}
	gast = {}
	if _merken(ich, 1):
		f.append("bandfilm: Ende ohne Mitspielen")
	b.wer = {ich: [0, 0, 0, 0]}
	if _merken(ich, 9) or not _merken(ich, 1) or _merken(ich, 2) or meine(main._pname(ich)) != [1]:
		f.append("bandfilm: Enden falsch gemerkt %s" % [meine(main._pname(ich))])
	gast = {}
	b.wer = merk[0]
	main.juke.playing = merk[1]
	main.juke.auto = merk[2]
	main.juke.start_ms = merk[3]
	return f


## Für Bilder: mitten im Film
func szene(_art: String) -> void:
	_neu()
	zahl = [6, 9, 4, 12]
	huehner = 4
	seit = {"sprung": 9.0, "torte": 0.35, "schirm": 0.3, "huhn": 0.0, "stolper": 9.0}
	flug = 0.8
