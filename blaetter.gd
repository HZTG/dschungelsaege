extends Node
## Update 132 Blätter-Album: beim Fällen segelt manchmal ein Blatt herunter, das im grünen Buch an der Bonsai-Bank landet.
## Je Baumsorte (25 Zonen und die drei Inseln) drei Blätter: junger, normaler und dicker Baum. Dazu eins vom Morgenrot-Baum.
## Die Blätter sind kleine gemalte Pixelbilder (hier gerechnet, keine Bilddateien).
## Daten: main.prog.blatt {name: {"<zone>": Bits}}, Bit 0-2 = Größe, Bit 3 = Morgenrot, Bit 4 = Seiten-Belohnung schon da

var main: Node
var fk: Node
var natur: Node
var headless := DisplayServer.get_name() == "headless"

const CHANCE := 0.15
const GROESSE := ["junger Baum", "normaler Baum", "dicker Baum", "bei Morgenrot"]
## Blattform je Zone: lanze nadel farn oval paddel saege bluete ahorn herz kristall stern
const FORM := ["", "lanze", "nadel", "farn", "oval", "paddel", "saege", "oval", "bluete", "saege", "oval", "herz", "nadel", "lanze", "ahorn", "oval", "ahorn",
	"nadel", "kristall", "herz", "saege", "bluete", "oval", "stern", "kristall", "ahorn", "herz", "saege", "nadel"]
const PX := 40

var _bilder := {}


func daten(who: String) -> Dictionary:
	return main.prog.get("blatt", {}).get(who, {})


func bits(who: String, z: int) -> int:
	return int(daten(who).get(str(z), 0))


func hat_zone(who: String, z: int) -> bool:
	return bits(who, z) & 15 != 0


func zahl(who: String) -> int:
	var n := 0
	for z in daten(who):
		for b in 4:
			n += (int(daten(who)[z]) >> b) & 1
	return n


func alle() -> int:
	return (FORM.size() - 1) * 3 + main.MAX_ZONE - 1  # Morgenrot gibt es ab Zone 2, nicht auf den Inseln


# ---------------------------------------------------------------- Host

func on_fell(s: int, idx: int, glut: bool) -> void:
	var z: int = main.t_zone[idx]
	if z < 1 or z >= FORM.size():
		return
	if glut:
		_geben(s, z, 3, main.tree_pos(idx) + Vector3(0, main.tree_h(idx) * 0.8, 0))
	elif randf() < CHANCE:
		_geben(s, z, clampi(main.t_size[idx], 0, 2), main.tree_pos(idx) + Vector3(0, main.tree_h(idx) * 0.8, 0))


func _geben(s: int, z: int, b: int, von: Vector3) -> void:
	var who: String = main._pname(s)
	if bits(who, z) & (1 << b):
		return
	var a: Dictionary = main.prog.get("blatt", {})
	var d: Dictionary = a.get(who, {})
	var neu := bits(who, z) | (1 << b)
	var voll: bool = neu & 7 == 7 and not neu & 16
	if voll:
		neu |= 16
		main.money += main.zone_value(int(main.unlocked_zone)) * 10.0 * main.lohn_mult()
	d[str(z)] = neu
	a[who] = d
	main.prog["blatt"] = a
	main.sync_prog.rpc(main.prog)
	blatt_fx.rpc(s, z, b, von)
	fk.ereignis(s, "blatt")
	main._tell(s, "Neues Blatt fürs Album: %s (%s)." % [main.ZONES[z].wood, GROESSE[b]] + ("  Die Seite ist voll, dafür gibt es ein kleines Taschengeld!" if voll else ""))


## das Blatt schaukelt vom Baum zum Spieler
@rpc("authority", "call_local", "reliable")
func blatt_fx(peer: int, z: int, b: int, von: Vector3) -> void:
	var p: Node3D = main._player(peer)
	if headless or p == null or z < 1 or z >= FORM.size() or not fk.nah(p, 60.0):
		return
	var sp := Sprite3D.new()
	sp.texture = bild(z, clampi(b, 0, 3))
	sp.pixel_size = 0.7 / PX
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.double_sided = true
	main.add_child(sp)
	sp.global_position = von
	var tw := sp.create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(p):
			return
		var o := von.lerp(p.global_position + Vector3(0, 1.3, 0), t * t)
		sp.global_position = o + Vector3(sin(t * 16.0), 0, cos(t * 13.0)) * (1.0 - t) * 0.9
		sp.rotation = Vector3(sin(t * 14.0) * 0.8, t * 7.0, cos(t * 11.0) * 0.6)
		sp.scale = Vector3.ONE * (1.0 - t * 0.45), 0.0, 1.0, 2.4)
	tw.tween_callback(func():
		main.play_sfx("pop", sp.global_position, -4.0, 1.5)
		sp.queue_free())


# ---------------------------------------------------------------- Blatt malen

## Liegt der Punkt (x, y in -1..1, Stiel unten) im Blatt?
func _drin(form: String, x: float, y: float) -> bool:
	var ax := absf(x)
	var r := Vector2(x, y).length()
	var w := atan2(x, y)  # 0 = nach oben
	match form:
		"lanze":
			return ax < 0.2 * (1.0 - y * y)
		"nadel":
			return ax < 0.05 or (ax < 0.62 * (0.95 - y) * 0.75 and fposmod((y - ax * 0.7) * 5.0, 1.0) < 0.42 and y > -0.75)
		"farn":
			return ax < 0.045 or (ax < 0.7 * (1.0 - y) * 0.6 and fposmod((y - ax * 0.25) * 4.0, 1.0) < 0.68 and y > -0.8)
		"paddel":
			return ax < 0.42 * sqrt(maxf(0.0, 1.0 - y * y)) and not (ax > 0.16 and fposmod(y * 3.0 + ax, 1.0) < 0.16)
		"saege":
			return ax < 0.52 * sqrt(maxf(0.0, 1.0 - y * y)) * (0.86 + 0.14 * fposmod(y * 6.0, 1.0))
		"bluete":
			return r < 0.42 + 0.48 * absf(cos(w * 2.5))
		"ahorn":
			return r < 0.34 + 0.56 * pow(absf(cos(w * 2.5)), 1.6) * (1.0 if absf(w) < 2.2 else 0.45)
		"herz":
			var hy := -(y - 0.05)  # Herzspitze nach oben
			return pow(x * x * 1.7 + hy * hy * 1.5 - 0.55, 3.0) - x * x * 1.7 * pow(hy, 3.0) * 1.6 < 0.0
		"kristall":
			return ax / 0.5 + absf(y) / 0.95 < 1.0
		"stern":
			return r < 0.36 + 0.55 * pow(absf(cos(w * 2.5)), 4.0)
	return ax < 0.46 * sqrt(maxf(0.0, 1.0 - y * y)) * (1.0 - y * 0.25)


func bild(z: int, b: int) -> ImageTexture:
	var key := z * 10 + b
	if _bilder.has(key):
		return _bilder[key]
	var im := Image.create(PX, PX, false, Image.FORMAT_RGBA8)
	_bilder[key] = ImageTexture.create_from_image(im)
	var nr := [0]  # malt nebenbei, 20 ms je Blatt: fünf auf einer Seite hielten das Bild an
	nr[0] = WorkerThreadPool.add_task(_malen.bind(im, FORM[z], Color(1.0, 0.45, 0.34) if b == 3 else main.ZONES[z].leaf, [0.62, 0.8, 0.98, 0.9][b], b == 3, _gemalt.bind(key, im, nr)))
	return _bilder[key]


func _gemalt(key: int, im: Image, nr: Array) -> void:
	WorkerThreadPool.wait_for_task_completion(nr[0])
	_bilder[key].update(im)


func _malen(im: Image, form: String, c: Color, gr: float, rot: bool, danach := Callable()) -> void:
	var stiel := c.darkened(0.45)
	var adern := form == "oval" or form == "saege" or form == "herz" or form == "paddel" or form == "ahorn"  # keine feste Liste: das läuft im Faden
	for py in PX:
		for px in PX:
			var x := ((px + 0.5) / PX * 2.0 - 1.0) / gr
			var y := (1.0 - (py + 0.5) / PX * 2.0 + 0.06) / gr
			if _drin(form, x, y):
				var hell := 0.12 * x + 0.1 * y + 0.06 * sin(px * 1.7 + py * 2.3)
				var col := c.lightened(hell) if hell > 0.0 else c.darkened(-hell)
				if absf(x) < 0.045 or (fposmod((y - absf(x) * 0.8) * 3.4, 1.0) < 0.14 and adern):
					col = c.darkened(0.25)  # Adern
				if rot and (px * 7 + py * 5) % 11 == 0:
					col = Color(1.0, 0.86, 0.6)
				im.set_pixel(px, py, col)
			elif absf(x) < 0.06 and y < -0.5 and y > -1.05:
				im.set_pixel(px, py, stiel)
	if danach.is_valid():
		danach.call_deferred()


# ---------------------------------------------------------------- Buch

func oeffnen(seite := 0) -> void:
	natur.buch.zeigen(natur.EINBAND.blatt, FORM.size() + 1, _seite, [["Zone 1-9", 2], ["Zone 10-19", 11], ["Zone 20-25", 21], ["Inseln", 27]], seite)


func _seite(s: Control, i: int) -> void:
	var __a := Time.get_ticks_usec()
	_x__seite(s, i)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  blaetter._seite"] = int(main.mt_log.get("  blaetter._seite", 0)) + __k


func _x__seite(s: Control, i: int) -> void:
	var b: Node = natur.buch
	var who: String = main.local_player.player_name
	if i == 0:
		b.text(s, "Blätteralbum", Rect2(40, 90, 520, 70), 54, Color(0.2, 0.4, 0.18), true)
		b.text(s, "gesammelt von %s" % who, Rect2(40, 165, 520, 40), 26, Color(0.38, 0.26, 0.13))
		for k in 5:
			b.bild(s, bild([14, 8, 3, 22, 1][k], 2), Rect2(70 + k * 92, 250 + absi(k - 2) * 26, 120, 120), Color.WHITE, (k - 2) * 0.3)
		b.text(s, "%d von %d Blättern" % [zahl(who), alle()], Rect2(40, 450, 520, 50), 36, Color(0.25, 0.15, 0.06), true)
		b.text(s, "Beim Fällen segelt manchmal ein Blatt herunter. Jede Baumsorte hat drei: vom jungen, vom normalen und vom dicken Baum.", Rect2(60, 540, 480, 160), 25)
		return
	if i == 1:
		b.text(s, "Das besondere Blatt", Rect2(40, 60, 520, 50), 40, Color(0.75, 0.3, 0.2), true)
		b.bild(s, bild(21, 3), Rect2(190, 140, 220, 220), Color.WHITE, 0.15)
		b.text(s, "Ganz selten glüht ein Baum im Morgenrot. Fäll ihn, solange die Sonne aufgeht: er schenkt dir ein rotes Blatt und Edelholz. Ab Zone 2.", Rect2(60, 390, 480, 170), 25)
		b.text(s, "Volle Seiten bringen ein kleines Taschengeld. Blätter aus Zone 19, 22 und 24 geben neue Bonsaisorten.", Rect2(60, 590, 480, 130), 25)
		return
	var z := i - 1
	var hab := bits(who, z)
	var da: bool = z <= main.unlocked_zone or hab & 15 != 0 or z > main.MAX_ZONE
	b.text(s, str(main.ZONES[z].wood) if da else "? ? ?", Rect2(40, 34, 520, 50), 42, Color(0.2, 0.4, 0.18), true)
	b.text(s, ("Zone %d  ·  %s" % [z, main.ZONES[z].name]) if z <= main.MAX_ZONE else "Insel  ·  %s" % main.ZONES[z].name, Rect2(40, 88, 520, 30), 22, Color(0.38, 0.26, 0.13))
	for k in (4 if z >= 2 and z <= main.MAX_ZONE else 3):
		var o := Vector2(60 + (k % 2) * 260, 140 + (k / 2) * 300)
		var pap := ColorRect.new()  # aufgeklebtes Papier
		pap.color = Color(1, 0.985, 0.93) if hab & (1 << k) else Color(0.9, 0.84, 0.68)
		pap.position = o
		pap.size = Vector2(220, 270)
		s.add_child(pap)
		var hat_es: bool = hab & (1 << k) != 0
		b.bild(s, bild(z, k), Rect2(o + Vector2(15, 14), Vector2(190, 190)), Color.WHITE if hat_es else Color(0, 0, 0, 0.13), [-0.12, 0.1, 0.06, -0.08][k])
		if hat_es:  # zwei Klebestreifen
			for kl in [Vector2(8, 4), Vector2(162, 186)]:
				var kr := ColorRect.new()
				kr.color = Color(0.95, 0.85, 0.5, 0.75)
				kr.position = o + kl
				kr.size = Vector2(50, 16)
				kr.rotation = -0.5
				s.add_child(kr)
		b.text(s, GROESSE[k] if hat_es else "fehlt: " + GROESSE[k], Rect2(o + Vector2(4, 212), Vector2(212, 54)), 24, Color(0.25, 0.15, 0.06) if hat_es else Color(0.42, 0.32, 0.18))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if FORM.size() != main.ZONES.size():
		f.append("blatt formen %d/%d" % [FORM.size(), main.ZONES.size()])
	var alt = main.prog.get("blatt", null)
	var geld: float = main.money
	main.prog["blatt"] = {}
	var who: String = main._pname(1)
	for b in [0, 1, 1]:
		_geben(1, 5, b, Vector3.ZERO)
	if zahl(who) != 2 or main.money != geld:
		f.append("blatt zählen %d" % zahl(who))
	_geben(1, 5, 2, Vector3.ZERO)
	var g2: float = main.money
	_geben(1, 5, 3, Vector3.ZERO)
	if g2 <= geld or main.money != g2 or zahl(who) != 4 or not hat_zone(who, 5) or hat_zone(who, 6):
		f.append("blatt seite voll")
	for z in range(1, FORM.size()):  # jede Form malt wirklich ein Blatt
		var im := Image.create(PX, PX, false, Image.FORMAT_RGBA8)
		_malen(im, FORM[z], Color.GREEN, 0.8, false)
		var n := 0
		for x in PX:
			for y in PX:
				n += int(im.get_pixel(x, y).a > 0.5)
		if n < 60 or n > PX * PX * 0.7:
			f.append("blatt form %s %d" % [FORM[z], n])
	main.money = geld
	if alt == null:
		main.prog.erase("blatt")
	else:
		main.prog["blatt"] = alt
	return f


func posen() -> void:
	var ma = main
	for p in [["blatt_titel", 0], ["blatt_seite", 14], ["blatt_seite2", 22]]:
		ma.shot_posen.append([p[0], func():
			ma.open_overlay("")
			await get_tree().create_timer(0.3).timeout
			var d := {}
			for z in range(1, FORM.size()):
				d[str(z)] = [15, 7, 5, 3][z % 4]
			ma.prog["blatt"] = {ma.local_player.player_name: d}
			oeffnen(p[1])
			await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["blatt_zu", func(): ma.open_overlay("")])
