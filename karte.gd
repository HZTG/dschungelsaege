extends Node
## Update 88 (Adrian: "das man die karte groß machen kann und sie detalierter ist"):
## [M] oeffnet die Weltkarte jetzt bildschirmfuellend. Mausrad zoomt (zur Maus hin), Ziehen verschiebt.
## Je naeher man zoomt, desto mehr steht drauf: Zonen-Namen, Stationen im Camp, Laster, Spezialbaeume,
## ganz nah sogar jeder einzelne Baum. Leertaste springt zurueck zu dir.

var feder := preload("res://kartenfeder.gd").new()  # Update 225: zeichnet sich selbst, mit Opas Notizen
var main: Node
var layer: CanvasLayer
var blatt: Control
var offen := false
var fokus := Vector2.ZERO   # Welt (x, z) in der Bildmitte
var zoom := 1.0             # 1 = ganze Karte passt aufs Blatt
var ziehen := false
var druck := Vector2.ZERO   # Update 159: wo die Maus gedrückt wurde (Antippen statt Ziehen)
var stempel := ""          # Update 160: dieses Zeichen setzt der nächste Klick ("weg" = Radierer)
var acc := 0.0

const ZOOM_MAX := 40.0
const BILD_N := 2048          # Update 128: Karte wird vorgemalt (vorher jeder Baum bei jedem Neuzeichnen -> Lag)
const CAMP_R := 150.0         # scharfes Nahbild ums Camp
const NAH_R := 420.0          # mittleres Bild rund um dich
var bilder := []              # [{vp, lagen, mitte: Vector2, rad: float, art: String}]
var bild_t := -999.0          # wann zuletzt gemalt (Sekunden)
var bild_sig := -1            # freie Zonen beim Malen
var fuss := []                # Grundrisse echter Gebäude: [PackedVector2Array (Welt x,z), Farbe, Höhe]
var malt := false             # die Bilder entstehen gerade, verteilt auf viele Bilder
var ende_us := 0
var vorab_t := 20.0
const PAPIER := Color(0.88, 0.8, 0.62)
const TINTE := Color(0.3, 0.2, 0.1)
const SPEZIAL := {"gold": Color(1, 0.82, 0.15), "boss": Color(0.9, 0.2, 0.15), "waechter": Color(0.6, 0.3, 0.9), "mega": Color(1, 0.35, 0.25)}


func _process(delta: float) -> void:
	if not offen:
		vorab_t -= delta
		if vorab_t <= 0.0:  # Update 224: nebenbei vormalen, sonst hielt das erste Öffnen das Bild fast eine halbe Sekunde an
			vorab_t = 5.0
			if main.in_game and main.local_player and not main.mobile and not malt and bild_sig != main.unlocked_zone and not main.funktionen.bandheld.ruhe.an:
				_zu_mir()
				_bilder_frisch()
		return
	acc += delta
	if feder.tick(delta):
		blatt.queue_redraw()
	if acc > 0.25:  # Mitspieler wandern
		acc = 0.0
		blatt.queue_redraw()


func zeigen(an: bool) -> void:
	if an == offen:
		return
	offen = an
	if layer == null:
		layer = CanvasLayer.new()
		layer.layer = 60
		main.add_child(layer)
		blatt = Control.new()
		blatt.set_anchors_preset(Control.PRESET_FULL_RECT)
		blatt.mouse_filter = Control.MOUSE_FILTER_STOP
		blatt.draw.connect(_malen)
		blatt.gui_input.connect(_eingabe)
		layer.add_child(blatt)
	layer.visible = an
	if an:
		leiste_auf = false
		_zu_mir()
		zoom = 3.0
		_bilder_frisch()
		feder.los(self)
		blatt.queue_redraw()


## Update 128: drei Bilder (ganze Welt, rund um dich, Camp) je einmal malen, danach nur noch Bild + Marker zeichnen
func _bilder_frisch() -> void:
	if DisplayServer.get_name() == "headless" or malt:
		return
	var jetzt := Time.get_ticks_msec() / 1000.0
	var ich := fokus
	if bilder.is_empty():
		var c0 := Vector2(main.CENTER.x, main.CENTER.z)
		for d in [[float(main.ZR[main.MAX_ZONE]) * 1.06, "welt", c0], [NAH_R, "nah", ich], [CAMP_R, "camp", c0]]:
			var vp := SubViewport.new()
			vp.size = Vector2i(BILD_N, BILD_N)
			vp.disable_3d = true
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			var b := {"vp": vp, "mitte": d[2], "rad": d[0], "art": d[1], "lagen": []}
			for teil in LAGEN:
				var leinwand := Control.new()
				leinwand.size = Vector2(BILD_N, BILD_N)
				leinwand.visible = false  # sonst malen alle schon beim Einhängen
				leinwand.draw.connect(func(): _bild_malen(leinwand, b, teil))
				vp.add_child(leinwand)
				b.lagen.append(leinwand)
			add_child(vp)
			bilder.append(b)
	elif bild_sig == main.unlocked_zone and jetzt - bild_t < 90.0 and bilder[1].mitte.distance_to(ich) < NAH_R * 0.4:
		return
	var welt_alt: bool = bild_sig == main.unlocked_zone  # die ganze Welt ändert sich nur mit einer neuen Zone
	bild_t = jetzt
	bild_sig = main.unlocked_zone
	malt = true
	ende_us = Time.get_ticks_usec() + _schritt()
	for i in main.MAX_ZONE + 1:
		_umriss(i)
		await _pause()
	await _grundrisse()
	for b in [bilder[1], bilder[2], bilder[0]]:  # eins pro Bild, das nötigste zuerst: kein langer Hänger
		if b.art == "welt" and welt_alt:
			continue
		var mitte: Vector2 = ich if b.art == "nah" else b.mitte
		await _baum_listen(b, mitte)
		b.mitte = mitte
		for lage in b.lagen:
			lage.visible = true
			lage.queue_redraw()
			if not offen:  # schaut schon jemand hin, zählt jedes Bild
				await get_tree().process_frame
		b.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await get_tree().process_frame
	malt = false
	if offen:
		blatt.queue_redraw()
		_bilder_frisch()  # inzwischen weit weg gegangen?


## So lange darf die Karte je Bild rechnen: nebenbei merkt man nichts, offen ist sie schnell da
func _schritt() -> int:
	return clampi(int(get_process_delta_time() * 400000.0), 12000, 60000) if offen else 1500  # langsame Bilder dürfen mehr schaffen, sonst bleibt der Rand lange leer


## Zeit für dieses Bild vorbei? Dann im nächsten weiter
func _pause() -> void:
	if Time.get_ticks_usec() > ende_us:
		await get_tree().process_frame
		ende_us = Time.get_ticks_usec() + _schritt()


## Echte Gebäude von oben: jedes stehende Teil (Hütte, Stand, Zaun, Kiste) als Grundriss in seiner eigenen Farbe
func _grundrisse() -> void:
	var neu := []
	var rmax: float = float(main.ZR[main.MAX_ZONE]) * 1.06
	var c0 := Vector2(main.CENTER.x, main.CENTER.z)
	var alle := []
	for kind in main.get_children():  # Stück für Stück: alle auf einmal suchen dauert 15 ms
		if is_instance_valid(kind):
			if kind is MeshInstance3D:
				alle.append(kind)
			alle.append_array(kind.find_children("*", "MeshInstance3D", true, false))
		await _pause()
	for nr in alle.size():
		if nr % 16 == 0 and Time.get_ticks_usec() > ende_us:
			await _pause()
		var mi = alle[nr]
		if not is_instance_valid(mi) or not mi.is_inside_tree() or mi.mesh == null or not mi.is_visible_in_tree() or main.players_node.is_ancestor_of(mi):
			continue
		var xf: Transform3D = mi.global_transform
		var bb: AABB = mi.get_aabb()
		var wb: AABB = xf * bb
		if wb.size.y < 0.35 or wb.size.x > 34.0 or wb.size.z > 34.0 or wb.position.y > 7.0 or wb.size.x * wb.size.z < 0.5:
			continue  # Boden, Riesiges, Fliegendes, Krümel
		var mp := Vector2(wb.get_center().x, wb.get_center().z)
		if mp.distance_to(c0) > rmax:
			continue  # Höhlen und Kulissen weit draußen
		var p := PackedVector2Array()
		for e in [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]:
			var w: Vector3 = xf * (bb.position + bb.size * e)
			p.append(Vector2(w.x, w.z))
		var col := Color(0.55, 0.4, 0.25)
		var mat = mi.get_active_material(0)
		if mat is StandardMaterial3D:
			col = mat.albedo_color
		neu.append([p, col, wb.end.y])
	fuss = neu
	fuss.sort_custom(func(x, y): return x[2] < y[2])  # Hohes liegt oben, wie von oben gesehen


var umrisse := {}             # Zone -> Rand in der Welt (x, z), einmal gerechnet

func _umriss(i: int) -> PackedVector2Array:
	if not umrisse.has(i):
		var n := 360 if i > 0 else 180
		var p := PackedVector2Array()
		for q in n:
			var w: Vector3 = main.grenze(TAU * q / n, float(main.ZR[i]))
			p.append(Vector2(w.x, w.z))
		umrisse[i] = p
	return umrisse[i]


## Zone als Fächer um die Mitte: draw_colored_polygon zerlegt so lange Umrisse viel langsamer
func _fuellen(c: Control, rand: PackedVector2Array, mitte: Vector2, farbe: Color) -> void:
	var punkte := rand.duplicate()
	punkte.append(mitte)
	var ecken := PackedInt32Array()
	for q in rand.size():
		ecken.append_array([rand.size(), q, (q + 1) % rand.size()])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), ecken, punkte, PackedColorArray([farbe]))


## In vier Lagen übereinander, jede in einem eigenen Bild gemalt: am Stück dauerte es bis 50 ms
const LAGEN := 4

func _bild_malen(c: Control, b: Dictionary, lage_nr: int) -> void:
	var m = main
	var k: float = BILD_N / (2.0 * float(b.rad))
	var mitte: Vector2 = b.mitte
	var art: String = b.art
	var halb := Vector2(BILD_N, BILD_N) * 0.5
	var zu := func(p: Vector3) -> Vector2: return (Vector2(p.x, p.z) - mitte) * k + halb
	var lage := Transform2D(0.0, Vector2(k, k), 0.0, halb - mitte * k)  # dasselbe für ganze Umrisse
	var rng := RandomNumberGenerator.new()
	rng.seed = 128
	match lage_nr:
		0:
			# Papier mit Körnung
			c.draw_rect(Rect2(0, 0, BILD_N, BILD_N), PAPIER.darkened(0.06))
			for i in 2600:
				c.draw_rect(Rect2(rng.randf() * BILD_N, rng.randf() * BILD_N, 2, 2), Color(TINTE, rng.randf_range(0.03, 0.08)))
		1:
			# Zonen als Flächen, gesperrte blass, mit Tinten-Rand
			for i in range(m.MAX_ZONE, 0, -1):
				var col: Color = m.ZONES[i].leaf.darkened(0.2).lerp(PAPIER, 0.45)
				if i > m.unlocked_zone:
					col = m.ZONES[i].leaf.lerp(PAPIER.darkened(0.12), 0.82)
				var poly: PackedVector2Array = lage * _umriss(i)
				_fuellen(c, poly, zu.call(m.CENTER), col)
				poly.append(poly[0])
				c.draw_polyline(poly, Color(TINTE, 0.6), maxf(2.0, 0.5 * k))
				c.draw_polyline(poly, Color(TINTE, 0.18), maxf(6.0, 1.6 * k))
			var camp: PackedVector2Array = lage * _umriss(0)
			_fuellen(c, camp, zu.call(m.CENTER), Color(0.72, 0.74, 0.48))
			camp.append(camp[0])
			c.draw_polyline(camp, Color(TINTE, 0.5), maxf(2.0, 0.4 * k))
		2:
			# Die Viertel leicht gefärbt (innen und außen vom Ringweg), Grundstücke, Straßen und der Dorfplatz
			for v in m.LP.SEKTOR:
				for q in 16:   # kleine Stücke, weil ein ganzer Bogen kein einfaches Vieleck ist
					var w1 := lerpf(float(v[1]), float(v[2]), q / 16.0)
					var w2 := lerpf(float(v[1]), float(v[2]), (q + 1) / 16.0)
					var innen := maxf(float(v[3]), m.LP.PLATZ_R)
					var aussen := minf(float(v[4]), m.LP.RUND_R)
					c.draw_colored_polygon(PackedVector2Array([zu.call(m.LP.bei(w1, innen)), zu.call(m.LP.bei(w1, aussen)), zu.call(m.LP.bei(w2, aussen)), zu.call(m.LP.bei(w2, innen))]), Color(m.LP.VIERTEL[v[0]][1], 0.25))
			for g in m.LP.PLAN:
				var e: Array = m.LP.PLAN[g]
				if e[6] == "mitte":
					continue
				var gp := PackedVector2Array()
				for ec in [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)]:
					gp.append(zu.call(m.LP.ort(g) + Basis(Vector3.UP, m.LP.dreh(g)) * (ec * Vector3(float(e[3]) + 1.0, 0, float(e[4]) + 1.0))))
				c.draw_colored_polygon(gp, Color(0.78, 0.66, 0.44))
			for breit in [[1.2, Color(0.45, 0.3, 0.15)], [0.0, Color(0.82, 0.68, 0.45)]]:
				for l in m.LP.linien():
					c.draw_line(zu.call(l[0]), zu.call(l[1]), breit[1], maxf(1.5, (float(l[2]) + float(breit[0])) * k))
					c.draw_circle(zu.call(l[1]), maxf(0.8, (float(l[2]) + float(breit[0])) * 0.5 * k), breit[1])
				c.draw_circle(zu.call(m.CENTER), (m.LP.PLATZ_R + float(breit[0]) * 0.5) * k, breit[1])
			# Lava am Vulkan
			for lp in m.lava_pools:
				c.draw_circle(zu.call(lp[0]), float(lp[1]) * k, Color(0.95, 0.4, 0.1))
				c.draw_arc(zu.call(lp[0]), float(lp[1]) * k, 0, TAU, 32, Color(0.4, 0.1, 0.05), maxf(1.5, 0.3 * k))
			# Trampelpfade als Wege
			for t in m.TRAILS:
				var line := PackedVector2Array()
				var rr := float(m.ZR[0])
				while rr <= float(m.ZR[m.MAX_ZONE]):
					var a: float = m.trail_angle(t, rr)
					line.append(zu.call(m.CENTER + Vector3(cos(a) * rr, 0, sin(a) * rr)))
					rr += 3.0 if art != "welt" else 8.0
				c.draw_polyline(line, Color(0.45, 0.3, 0.15), maxf(3.0, 3.4 * k))
				c.draw_polyline(line, Color(0.8, 0.66, 0.42), maxf(1.5, 2.2 * k))
			for e in b.get("mm", []):
				c.draw_multimesh(e[0], e[1])
		3:
			_gebaeude_malen(c, art, k, mitte, halb)


## Update 146: ein Stapel je Bild. Vorher war jeder Baum ein eigenes Grafik-Objekt, bei 230.000 Bäumen
## lief die Grafikkarte über ("Element limit reached") und das Spiel schloss sich.
func _baum_listen(b: Dictionary, mitte: Vector2) -> void:
	var m = main
	var k: float = BILD_N / (2.0 * float(b.rad))
	var halb := Vector2(BILD_N, BILD_N) * 0.5
	var farben := PackedColorArray()   # je Zone: Krone, winziger Punkt
	for z in 256:
		var leaf: Color = m.ZONES[z].leaf if z >= 1 and z <= m.MAX_ZONE else Color(0.3, 0.5, 0.3)
		var frei: bool = z <= m.unlocked_zone
		farben.append(leaf if frei else leaf.lerp(PAPIER, 0.5))
		farben.append(leaf.darkened(0.45 if frei else 0.15).lerp(PAPIER, 0.0 if frei else 0.55))
	var rad: float = float(b.rad)
	var schritt := 2 if b.art == "welt" else 1  # auf der ganzen Welt sind es Pünktchen, jeder zweite reicht
	var gross := PackedFloat32Array()
	var klein := PackedFloat32Array()
	for i in range(0, m.t_pos.size(), schritt):
		if i % 512 == 0 and Time.get_ticks_usec() > ende_us:
			await _pause()
		if m.t_state[i] != 0:
			continue
		var d: Vector2 = m.t_pos[i] - mitte
		if absf(d.x) > rad or absf(d.y) > rad:
			continue
		var q := d * k + halb
		var r: float = m.tree_r(i) * 2.2 * k
		var z: int = m.t_zone[i]
		if r >= 2.5:
			var f := farben[z * 2]
			var g := r * 2.6
			gross.append_array([g, 0.0, 0.0, q.x, 0.0, g, 0.0, q.y, f.r, f.g, f.b, 1.0])
		else:
			var f := farben[z * 2 + 1]
			var g := maxf(1.5, r) * schritt
			klein.append_array([g, 0.0, 0.0, q.x, 0.0, g, 0.0, q.y, f.r, f.g, f.b, 1.0])
	var mms := []
	for e in [[klein, null], [gross, _kronen_bild()]]:
		var n: int = e[0].size() / 12
		if n == 0:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_2D
		mm.use_colors = true
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		mm.mesh = quad
		mm.instance_count = n
		mm.buffer = e[0]
		mms.append([mm, e[1]])
	b["mm"] = mms  # festhalten, bis das Bild gemalt ist


var _krone: ImageTexture

## Eine Baumkrone von oben mit Schatten und Licht (Grautöne, die Farbe kommt vom Baum)
func _kronen_bild() -> ImageTexture:
	if _krone:
		return _krone
	const N := 32
	var im := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for x in N:
		for y in N:
			var p := (Vector2(x + 0.5, N - y - 0.5) / N - Vector2(0.5, 0.5)) * 2.6  # Einheit = Kronen-Radius, QuadMesh steht im Bild auf dem Kopf
			var f := Color(0, 0, 0, 0)
			if p.distance_to(Vector2(0.3, 0.3)) < 1.0: f = Color(0.05, 0.05, 0.05, 0.3)
			if p.length() < 1.0: f = Color(0.6, 0.6, 0.6)
			if p.distance_to(Vector2(-0.22, -0.22)) < 0.6: f = Color(0.88, 0.88, 0.88)
			if p.distance_to(Vector2(-0.38, -0.38)) < 0.25: f = Color.WHITE
			im.set_pixel(x, y, f)
	_krone = ImageTexture.create_from_image(im)
	return _krone


## Gebäude von oben: Schatten, Tinten-Rand, Dach in der echten Farbe, alles in einem Netz
func _gebaeude_malen(c: Control, art: String, k: float, mitte: Vector2, halb: Vector2) -> void:
	var ecken := PackedVector2Array()
	var farbe := PackedColorArray()
	var idx := PackedInt32Array()
	var blatt_r := Rect2(Vector2.ZERO, Vector2(BILD_N, BILD_N))
	for f in fuss:
		var pp := PackedVector2Array()
		var drin := false
		for w in f[0]:
			var v: Vector2 = (w - mitte) * k + halb
			pp.append(v)
			drin = drin or blatt_r.has_point(v)
		if not drin or absf((pp[1] - pp[0]).cross(pp[3] - pp[0])) < 3.0:
			continue
		var off := Vector2.ONE * clampf(float(f[2]) * 0.25 * k, 1.0, 10.0)
		var mi := (pp[0] + pp[2]) * 0.5
		for lage in ([0, 2] if art == "welt" else [0, 1, 2]):
			var n := ecken.size()
			for v in pp:
				ecken.append(v + off if lage == 0 else (v + (v - mi).normalized() * 1.4 if lage == 1 else v))
				farbe.append([Color(0.1, 0.07, 0.03, 0.35), Color(TINTE, 0.8), Color(f[1], 1.0).darkened(0.1)][lage])
			idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, ecken, farbe)


func _zu_mir() -> void:
	var p: Vector3 = main.local_player.global_position if main.local_player else main.SPAWN
	fokus = Vector2(p.x, p.z)


func _basis() -> float:  # Pixel pro Meter bei zoom 1
	return (minf(blatt.size.x, blatt.size.y) * 0.5 - 30.0) / (float(main.ZR[main.MAX_ZONE]) * 1.12)


func _sc() -> float:
	return _basis() * zoom


func _s(p: Vector3) -> Vector2:
	return blatt.size * 0.5 + (Vector2(p.x, p.z) - fokus) * _sc()


func _eingabe(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and ev.pressed:
			var vor: Vector2 = fokus + (ev.position - blatt.size * 0.5) / _sc()
			zoom = clampf(zoom * (1.25 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 1.0, ZOOM_MAX)
			fokus = vor - (ev.position - blatt.size * 0.5) / _sc()  # Punkt unter der Maus bleibt stehen
			blatt.queue_redraw()
		elif ev.pressed and _marke_klick(ev.position, ev.button_index):
			ziehen = false
			blatt.queue_redraw()
		elif ev.button_index == MOUSE_BUTTON_LEFT or ev.button_index == MOUSE_BUTTON_RIGHT:
			ziehen = ev.pressed
			if ev.pressed:
				druck = ev.position
			elif ev.button_index == MOUSE_BUTTON_LEFT and druck.distance_to(ev.position) < 8.0:
				_antippen(ev.position)
	elif ev is InputEventMouseMotion and ziehen:
		fokus -= ev.relative / _sc()
		blatt.queue_redraw()
	elif ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_SPACE:
		_zu_mir()
		blatt.queue_redraw()


## Runde 217: hier steht ein Freund auf dem Blatt. Wer gerade außerhalb ist, steht am Rand
func _freund(p: Node3D) -> Vector2:
	return _s(p.global_position).clamp(Vector2(40, 110), blatt.size - Vector2(40, 90))


## Update 159: ein Gebäude auf der Karte antippen, dann führen Pfeile am Boden dorthin
func _antippen(q: Vector2) -> void:
	var freunde: Array = main.players_node.get_children().filter(func(p): return p != main.local_player and _freund(p).distance_to(q) < 38.0)
	if not freunde.is_empty():   # Runde 217: Freund antippen, der Maulwurf bringt dich hin
		freunde.sort_custom(func(a, b): return _freund(a).distance_to(q) < _freund(b).distance_to(q))
		main.funktionen.zumfreund.hin(freunde[0].peer_id)
		return
	if zoom < 10.0:
		return
	var best := ""
	var bw := 34.0
	for k in main.LP.PLAN:
		var e: Array = main.LP.PLAN[k]
		if e[6] == "mitte" or main.baustellen.zu(k) or main.funktionen.noch_zu(k) > 0:
			continue
		var w := _s(main.LP.ort(k)).distance_to(q)
		if w < bw:
			bw = w
			best = k
	if best != "":
		main.open_overlay("")
		main.funktionen.campmitte.suchen(best)


func _text(t: String, p: Vector2, gr: int, c: Color, mitte := true) -> void:
	t = tr(t)
	var f: Font = main.font_bold
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x if mitte else 0.0
	var hell := c.get_luminance() > 0.5  # helle Schrift braucht einen dunklen Rand, dunkle einen hellen
	blatt.draw_string_outline(f, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 5, Color(0.2, 0.12, 0.06) if hell else PAPIER)
	blatt.draw_string(f, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, c)


var schilder: Array[Rect2] = []  # schon beschriftete Stellen auf dem Blatt


## Name nur, wenn er keinen anderen verdeckt
func _schild(t: String, p: Vector2, gr: int, c: Color) -> void:
	if p.y < 74.0 or p.y > blatt.size.y - 50.0:
		return  # da sind Kopf und Hilfe
	t = tr(t)
	var w: float = main.font_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var r := Rect2(p - Vector2(w * 0.5 + 3, gr), Vector2(w + 6, gr + 4))
	for o in schilder:
		if o.intersects(r):
			return
	schilder.append(r)
	if c.get_luminance() < 0.5 and c.a > 0.9:
		blatt.draw_rect(r, Color(PAPIER, 0.88))  # kleiner Zettel, sonst geht der Name in den Bäumen unter
	_text(t, p, gr, c)


## Kartenzeichen wie auf einer echten Karte
func _zeichen(art: String, q: Vector2, col: Color, gr := 1.0) -> void:
	var s := 7.0 * gr
	var pts: PackedVector2Array
	match art:
		"berg":
			pts = PackedVector2Array([q + Vector2(-s * 1.2, s * 0.8), q + Vector2(0, -s * 1.1), q + Vector2(s * 1.2, s * 0.8)])
		"haus":
			pts = PackedVector2Array([q + Vector2(-s, s * 0.8), q + Vector2(-s, -s * 0.1), q + Vector2(0, -s), q + Vector2(s, -s * 0.1), q + Vector2(s, s * 0.8)])
		"krone":
			pts = PackedVector2Array([q + Vector2(-s, s * 0.6), q + Vector2(-s, -s * 0.6), q + Vector2(-s * 0.5, 0), q + Vector2(0, -s), q + Vector2(s * 0.5, 0), q + Vector2(s, -s * 0.6), q + Vector2(s, s * 0.6)])
		"fahne":
			pts = PackedVector2Array([q + Vector2(-s * 0.6, s), q + Vector2(-s * 0.6, -s), q + Vector2(s, -s * 0.5), q + Vector2(-s * 0.3, 0), q + Vector2(-s * 0.3, s)])
		"stern":
			for i in 10:
				var rr := s if i % 2 == 0 else s * 0.45
				pts.append(q + Vector2.from_angle(-PI / 2 + i * TAU / 10.0) * rr)
		"laster":
			pts = PackedVector2Array([q + Vector2(-s, s * 0.5), q + Vector2(-s, -s * 0.5), q + Vector2(s * 0.4, -s * 0.5), q + Vector2(s * 0.4, -s * 0.1), q + Vector2(s, -s * 0.1), q + Vector2(s, s * 0.5)])
		"feuer":
			pts = PackedVector2Array([q + Vector2(0, -s * 1.2), q + Vector2(s * 0.7, 0), q + Vector2(s * 0.5, s * 0.7), q + Vector2(-s * 0.5, s * 0.7), q + Vector2(-s * 0.7, 0)])
		"herz":
			for i in 20:
				var w := i * TAU / 20.0
				pts.append(q + Vector2(pow(sin(w), 3.0), -(13.0 * cos(w) - 5.0 * cos(2.0 * w) - 2.0 * cos(3.0 * w) - cos(4.0 * w)) / 15.0) * s * 1.15)
		"blume":
			blatt.draw_line(q, q + Vector2(0, s * 1.4), Color(0.25, 0.5, 0.2), 3.0)
			for i in 5:
				blatt.draw_circle(q + Vector2.from_angle(i * TAU / 5.0 - PI / 2) * s * 0.6, s * 0.5, TINTE)
			for i in 5:
				blatt.draw_circle(q + Vector2.from_angle(i * TAU / 5.0 - PI / 2) * s * 0.6, s * 0.4, col)
			blatt.draw_circle(q, s * 0.35, Color(1, 0.85, 0.3))
			return
		"ausruf":
			pts = PackedVector2Array([q + Vector2(-s * 0.4, -s * 1.2), q + Vector2(s * 0.4, -s * 1.2), q + Vector2(s * 0.18, s * 0.35), q + Vector2(-s * 0.18, s * 0.35)])
			blatt.draw_circle(q + Vector2(0, s * 0.85), s * 0.34, TINTE)
			blatt.draw_circle(q + Vector2(0, s * 0.85), s * 0.24, col)
		"affe":
			for x in [-0.85, 0.85]:
				blatt.draw_circle(q + Vector2(x * s, -s * 0.1), s * 0.42, TINTE)
				blatt.draw_circle(q + Vector2(x * s, -s * 0.1), s * 0.3, Color(0.95, 0.75, 0.55))
			blatt.draw_circle(q, s * 0.95, TINTE)
			blatt.draw_circle(q, s * 0.82, col)
			blatt.draw_circle(q + Vector2(0, s * 0.2), s * 0.52, Color(0.95, 0.75, 0.55))
			for x in [-0.25, 0.25]:
				blatt.draw_circle(q + Vector2(x * s, -s * 0.05), s * 0.13, TINTE)
			blatt.draw_arc(q + Vector2(0, s * 0.2), s * 0.28, 0.3, PI - 0.3, 8, TINTE, 1.6)
			return
		_:  # baum
			blatt.draw_rect(Rect2(q + Vector2(-s * 0.15, 0), Vector2(s * 0.3, s * 0.9)), TINTE)
			blatt.draw_circle(q, s * 0.75 + 1.5, TINTE)
			blatt.draw_circle(q, s * 0.75, col)
			return
	blatt.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	blatt.draw_polyline(pts, TINTE, 1.8)


# ---------------------------------------------------------------- Update 160: Entdecker-Karte

const MARKE_FARBE := {"fahne": Color(0.88, 0.25, 0.2), "herz": Color(0.93, 0.35, 0.5), "stern": Color(1, 0.8, 0.2), "haus": Color(0.75, 0.5, 0.3),
	"baum": Color(0.35, 0.65, 0.3), "blume": Color(0.8, 0.45, 0.85), "ausruf": Color(1, 0.55, 0.15), "affe": Color(0.55, 0.35, 0.22)}
const FELD := 46.0
const FELD_HANDY := 96.0      # main.FINGER
var leiste_auf := false      # Handy: die Zeichen liegen hinter einem Knopf, sonst verdecken sie die halbe Karte


func _marke_feld(i: int) -> Rect2:
	if main.mobile:  # drei mal drei links neben dem Knopf
		var auf := _marke_knopf()
		return Rect2(auf.position + Vector2((i % 3 - 3) * (FELD_HANDY + 6.0) - 6.0, (i / 3) * (FELD_HANDY + 6.0)), Vector2.ONE * FELD_HANDY)
	return Rect2(Vector2(blatt.size.x - FELD - 24.0, 164.0 + i * (FELD + 4.0)), Vector2(FELD, FELD))


## Handy: unter der Windrose, über den Zoom-Knöpfen von touch.gd
func _marke_knopf() -> Rect2:
	return Rect2(blatt.size.x + main.ui_root.offset_right - FELD_HANDY - 26.0, 156.0, FELD_HANDY, FELD_HANDY)


## Klick auf die Leiste oder mit einem Zeichen in der Hand auf die Karte. true = verbraucht
func _marke_klick(p: Vector2, taste: int) -> bool:
	var ek: Node = main.draussen.ecken
	if main.mobile and _marke_knopf().has_point(p):
		leiste_auf = not leiste_auf
		main.play_sfx("klack", null, -8.0)
		return true
	for i in (ek.MARKEN.size() + 1 if leiste_auf or not main.mobile else 0):
		if _marke_feld(i).has_point(p):
			leiste_auf = false
			var wahl: String = ek.MARKEN[i] if i < ek.MARKEN.size() else "weg"
			stempel = "" if stempel == wahl else wahl
			main.play_sfx("klack", null, -8.0)
			return true
	if taste == MOUSE_BUTTON_RIGHT or stempel == "weg":
		for m in ek.marken():
			if _s(Vector3(m[0], 0, m[1])).distance_to(p) < (44.0 if main.mobile else 18.0):
				ek.req_marke_weg.rpc_id(1, float(m[0]), float(m[1]))
				main.play_sfx("pop", null, -6.0, 0.8)
				return true
	elif stempel != "" and taste == MOUSE_BUTTON_LEFT:
		var w: Vector2 = fokus + (p - blatt.size * 0.5) / _sc()
		ek.req_marke.rpc_id(1, w.x, w.y, stempel)
		main.play_sfx("pop", null, -6.0, 1.2)
		stempel = ""  # danach zieht die Maus wieder die Karte
		return true
	return false


func _marken_leiste() -> void:
	var ek: Node = main.draussen.ecken
	var felder := range(ek.MARKEN.size() + 1).map(func(i): return [_marke_feld(i), ek.MARKEN[i] if i < ek.MARKEN.size() else "weg"])
	if main.mobile:
		felder = (felder if leiste_auf else []) + [[_marke_knopf(), stempel if stempel != "" else "fahne"]]
	var gr := 2.0 if main.mobile else 1.0
	for feld in felder:
		var r: Rect2 = feld[0]
		var wahl: String = feld[1]
		blatt.draw_rect(r, Color(0.36, 0.24, 0.12, 0.92))
		blatt.draw_rect(r.grow(-3.0), Color(1, 0.86, 0.45) if stempel == wahl else Color(PAPIER, 0.95))
		if wahl == "weg":  # Radierer
			blatt.draw_set_transform(r.get_center(), 0.0, Vector2.ONE * gr)
			var c := Vector2.ZERO
			blatt.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 3), c + Vector2(3, -11), c + Vector2(13, -3), c + Vector2(-3, 11)]), Color(0.93, 0.5, 0.55))
			blatt.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 3), c + Vector2(-7, -2), c + Vector2(3, 6), c + Vector2(-3, 11)]), Color(0.95, 0.95, 0.92))
			blatt.draw_set_transform(Vector2.ZERO)
		else:
			_zeichen(wahl, r.get_center(), MARKE_FARBE[wahl], 1.5 * gr)
	if main.mobile and not leiste_auf and stempel == "":
		_text("Zeichen setzen", _marke_knopf().position + Vector2(FELD_HANDY * 0.5, 90.0), 13, TINTE)
	if stempel != "":
		_text("Klick auf die Karte" if stempel != "weg" else "Klick auf ein Zeichen, dann ist es weg", Vector2(blatt.size.x * 0.5, 84), 18, TINTE)


## Fragezeichen für Orte, die jemand gesehen hat, kleine Zeichnungen für gefundene, dazu die eigenen Zeichen
func _geheimnisse() -> void:
	for k in main.draussen.ecken.karte() + main.draussen.verborgen.karte() + main.funktionen.kopfhoehle.karte():
		var q := _s(k[0])
		if not Rect2(Vector2.ZERO, blatt.size).has_point(q):
			continue
		if not k[3]:
			blatt.draw_circle(q, 10.0, TINTE)
			blatt.draw_circle(q, 8.5, Color(0.98, 0.95, 0.85))
			_text("?", q + Vector2(0, 6), 16, Color(0.75, 0.25, 0.12))
			continue
		var g: float = 22.0 if zoom < 3.0 else (34.0 if zoom < 7.0 else 52.0)
		blatt.draw_circle(q, g * 0.58, Color(TINTE, 0.8))
		blatt.draw_circle(q, g * 0.53, Color(0.97, 0.92, 0.76))
		blatt.draw_texture_rect(main.icon_tex(k[2] if str(k[2]).begins_with("vb_") else "eck_" + str(k[2])), Rect2(q - Vector2(g, g) * 0.48, Vector2(g, g) * 0.96), false)
		if zoom >= 4.0:
			_schild(k[1], q + Vector2(0, -g * 0.6 - 3), 13, TINTE)
	for w in main.funktionen.module:  # Update 168: Witze-Baum, Spiegel-Teich, Flaschen-Bach
		if w.get("wild") and w.titel != "" and w.node and w.node.visible and (not w.has_method("liegt_heute") or w.liegt_heute()) and (w == main.funktionen.riesen217 or main.draussen.ecken.war_dort(w)):
			var q := _s(w.node.position)
			blatt.draw_circle(q, 9.0, TINTE)
			blatt.draw_circle(q, 7.0, Color(1, 0.78, 0.3))
			if zoom >= 3.0:
				_schild(w.titel, q + Vector2(0, -13), 13, TINTE)
	for k in main.draussen.ecken.marken():
		if MARKE_FARBE.has(k[2]):
			_zeichen(k[2], _s(Vector3(k[0], 0, k[1])), MARKE_FARBE[k[2]], 1.4)


func _kompass(q: Vector2) -> void:
	blatt.draw_circle(q, 34.0, Color(PAPIER, 0.9))
	blatt.draw_arc(q, 34.0, 0, TAU, 40, TINTE, 2.0)
	blatt.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -28), q + Vector2(7, 0), q + Vector2(-7, 0)]), Color(0.75, 0.2, 0.12))
	blatt.draw_colored_polygon(PackedVector2Array([q + Vector2(0, 28), q + Vector2(7, 0), q + Vector2(-7, 0)]), TINTE)
	_text("N", q + Vector2(0, -38), 16, TINTE)


func _massstab(q: Vector2, sc: float) -> void:
	var m := 10.0
	for v in [10.0, 25.0, 50.0, 100.0, 250.0, 500.0, 1000.0]:
		if v * sc <= 160.0:
			m = v
	var w := m * sc
	blatt.draw_rect(Rect2(q - Vector2(8, 26), Vector2(w + 16, 40)), Color(PAPIER, 0.9))
	for i in 4:
		blatt.draw_rect(Rect2(q + Vector2(w * i / 4.0, 0), Vector2(w / 4.0, 6)), TINTE if i % 2 == 0 else PAPIER)
	blatt.draw_rect(Rect2(q, Vector2(w, 6)), TINTE, false, 1.5)
	_text("%d m" % int(m), q + Vector2(w * 0.5, -6), 14, TINTE)


## Das schärfere Bild rund um dich läuft am Rand weich aus, sonst liegt ein Viereck auf der Karte
func _weich_malen(tex: Texture2D, r: Rect2) -> void:
	const N := 64
	const INNEN := 0.72
	var m := r.get_center()
	var h := r.size.x * 0.5
	for ring in [[0.0, INNEN, 1.0, 1.0], [INNEN, 1.0, 1.0, 0.0]]:
		for i in N:
			var a := Vector2.from_angle(TAU * i / N)
			var b := Vector2.from_angle(TAU * (i + 1) / N)
			var p := [a * ring[1], b * ring[1]]
			var c := [Color(1, 1, 1, ring[3]), Color(1, 1, 1, ring[3])]
			if ring[0] == 0.0:
				p.append(Vector2.ZERO)
				c.append(Color.WHITE)
			else:
				p.append_array([b * ring[0], a * ring[0]])
				c.append_array([Color.WHITE, Color.WHITE])
			blatt.draw_polygon(PackedVector2Array(p.map(func(v): return m + v * h)), PackedColorArray(c), PackedVector2Array(p.map(func(v): return v * 0.5 + Vector2(0.5, 0.5))), tex)


func _malen() -> void:
	var m = main
	var sz := blatt.size
	var sc := _sc()
	blatt.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.06, 0.04, 0.82))
	blatt.draw_rect(Rect2(Vector2(14, 14), sz - Vector2(28, 28)), PAPIER)
	blatt.draw_rect(Rect2(Vector2(14, 14), sz - Vector2(28, 28)), Color(0.55, 0.4, 0.22), false, 3.0)
	schilder.clear()
	for b in bilder:  # Update 128: vorgemalte Karte, je näher, desto schärferes Bild darüber
		if (b.art == "nah" and zoom < 2.0) or (b.art == "camp" and zoom < 5.0):
			continue
		var ecke: Vector2 = blatt.size * 0.5 + (b.mitte - Vector2.ONE * float(b.rad) - fokus) * sc
		var r := Rect2(ecke, Vector2.ONE * 2.0 * float(b.rad) * sc)
		if b.art == "nah":
			_weich_malen(b.vp.get_texture(), r)
		else:
			blatt.draw_texture_rect(b.vp.get_texture(), r, false)
	if bilder.is_empty():  # ohne Bild (headless): nur die Zonen-Ringe
		for i in range(m.MAX_ZONE, 0, -1):
			var poly := PackedVector2Array()
			for k in 120:
				poly.append(_s(m.grenze(TAU * k / 120.0, float(m.ZR[i]))))
			blatt.draw_colored_polygon(poly, m.ZONES[i].leaf.lerp(PAPIER, 0.5))
	# Zonen-Namen auf ihrem Ring (Norden)
	for i in range(1, m.MAX_ZONE + 1):
		var breite := (float(m.ZR[i]) - float(m.ZR[i - 1])) * sc
		if breite < 14.0:
			continue
		var mp: Vector3 = m._at_q(-PI / 2.0, (float(m.ZR[i - 1]) + float(m.ZR[i])) * 0.5)
		var t := str(i) if breite < 60.0 else "%d  %s" % [i, m.ZONES[i].name]
		_schild(t, _s(mp) + Vector2(0, 5), 13 if breite < 60.0 else 17, Color(1, 1, 1, 0.95) if i <= m.unlocked_zone else Color(0.25, 0.2, 0.12, 0.6))
	# Orte mit Zeichen und Namen
	var orte := [[m.VULKAN_POS, Color(1, 0.45, 0.15), m.VULKAN_ZONE, "Vulkan", "berg"], [m.KOENIG_POS, Color(1, 0.85, 0.2), 1, "Affenkönig", "krone"],
		[preload("res://affendorf.gd").ORT, Color(0.95, 0.7, 0.3), 4, "Affendorf", "haus"],
		[m.MINE_POS, Color(0.6, 0.6, 0.65), m.ETAGEN[0].zone, "Mine", "berg"], [m.halle.POS, Color(1, 0.4, 0.9), 1, "Glückshalle", "haus"], [m.feste.FEST, Color(0.95, 0.85, 0.3), 1, "Festplatz", "fahne"]]
	for tp in m.TEMPLES:
		orte.append([tp, Color(0.7, 0.4, 0.95), 1, "Tempel", "haus"])
	for o in orte:
		if m.unlocked_zone >= int(o[2]) - 1:
			var q := _s(o[0])
			_zeichen(o[4], q, o[1])
			if zoom >= 1.5:
				_schild(o[3], q + Vector2(0, -14), 14, TINTE)
	for z in range(2, m.MAX_ZONE + 1):
		if m.lichtung_found(z):
			var lq := _s(m.lichtung_pos(z))
			_zeichen("stern", lq, Color(0.5, 1, 0.4))
			if zoom >= 3.0:
				_schild("Lichtung", lq + Vector2(0, -12), 12, TINTE)
		if z <= m.unlocked_zone and zoom >= 2.0:
			var lq := _s(m._truck_spots(z)[0])
			_zeichen("laster", lq, Color(0.85, 0.3, 0.15))
			if zoom >= 5.0:
				_schild("Laster", lq + Vector2(0, -10), 12, TINTE)
	if m.draussen:  # Update 172: Waldbahn
		m.draussen.bahn.auf_karte(blatt, _s)
	# Spezialbaeume
	for id in m.specials:
		var s: Dictionary = m.specials[id]
		var ty := str(s.get("type", ""))
		if SPEZIAL.has(ty) and s.has("pos"):
			var q := _s(s.pos)
			_zeichen("baum", q, SPEZIAL[ty])
			if zoom >= 4.0:
				_schild({"gold": "Goldbaum", "boss": "Bossbaum", "waechter": "Wächter", "mega": "MEGA-BAUM"}[ty], q + Vector2(0, -13), 13, TINTE)
	for k in m.funktionen.papier.marken():  # Karten vom Kartografen: rotes Kreuz
		var q := _s(k[0])
		for i in 2:
			for f in [[TINTE, 8.0], [Color(0.85, 0.15, 0.1), 4.5]]:
				var v := Vector2(9, 9 if i == 0 else -9)
				blatt.draw_line(q - v, q + v, f[0], f[1])
		if zoom >= 1.5:
			_schild(k[1], q + Vector2(0, -16), 14, Color(0.6, 0.1, 0.05))
	for k in m.draussen.spaet.karte():  # Update 149: Entdeckungen, bis dahin steht dort nichts
		var q := _s(k[0])
		if k[3]:
			var g: float = 30.0 if zoom < 3.0 else 44.0
			blatt.draw_circle(q, g * 0.56, TINTE)
			blatt.draw_circle(q, g * 0.5, Color(0.97, 0.92, 0.76))
			blatt.draw_texture_rect(m.icon_tex("sz_%d" % k[2]), Rect2(q - Vector2(g, g) * 0.5, Vector2(g, g)), false)
			if zoom >= 2.0:
				_schild(k[1], q + Vector2(0, -g * 0.5 - 4), 14, TINTE)
	for k in m.funktionen.wuensche.karte():  # vv-kauf: die großen Spaß-Wünsche im Wald, blass heißt noch nicht gekauft
		var q := _s(k[0])
		var g: float = 28.0 if zoom < 3.0 else 42.0
		blatt.draw_circle(q, g * 0.56, TINTE)
		blatt.draw_circle(q, g * 0.5, Color(0.97, 0.92, 0.76) if k[3] else Color(0.62, 0.74, 0.84))
		blatt.draw_texture_rect(m.icon_tex(k[2]), Rect2(q - Vector2(g, g) * 0.5, Vector2(g, g)), false, Color(1, 1, 1, 1.0 if k[3] else 0.45))
		if zoom >= 2.0:
			_schild(k[1], q + Vector2(0, -g * 0.5 - 4), 14, TINTE)
	_geheimnisse()
	var mg := clampf(44.0 + 5.0 * m.funktionen.kapitel.fertig() + zoom * 3.0, 44.0, 90.0)  # megawelt186: derselbe Baum wie am Horizont
	var mq := _s(m.mega_pos())
	if mq.y > 0.0:
		mq.y = maxf(mq.y, 64.0 + mg * 0.85)  # nicht unter der Kopfzeile
	blatt.draw_texture_rect(m.icon_tex("mw_baum"), Rect2(mq - Vector2(mg * 0.5, mg * 0.85), Vector2(mg, mg)), false, {"da": Color.WHITE, "stehen": Color(1, 0.85, 0.95), "faellen": Color(1, 1, 1, 0.35)}[m.draussen.megawelt.baum_ist()])
	# Camp: Stationen mit Namen, sobald sie Platz haben (Namen weichen einander aus)
	if zoom >= 10.0:
		for k in m.station_pos:
			if m.baustellen.zu(k):
				continue
			var q := _s(m.station_pos[k])
			blatt.draw_circle(q, 4.0, TINTE)
			blatt.draw_circle(q, 2.8, Color(1, 0.9, 0.55))
			_schild(str(m.BUILDINGS.get(k, {"name": k}).name), q + Vector2(0, -7), 13 if zoom < 16.0 else 15, TINTE)
		for g in m.LP.PLAN:  # Update 132: auch die Gebäude, die keine Station sind
			var e: Array = m.LP.PLAN[g]
			if not m.station_pos.has(g) and e[6] != "mitte" and not m.baustellen.zu(g) and m.funktionen.noch_zu(g) == 0 and (float(e[3]) * float(e[4]) > 20.0 or zoom >= 16.0):
				_schild(str(e[5]), _s(m.LP.ort(g)), 12, TINTE)
		_zeichen("feuer", _s(m.FIRE_POS), Color(1, 0.55, 0.1))
		_schild("Lagerfeuer", _s(m.FIRE_POS) + Vector2(0, 22), 13, TINTE)
	else:
		_zeichen("feuer", _s(m.CENTER), Color(1, 0.6, 0.15), 1.3)
		_schild("Camp", _s(m.CENTER) + Vector2(0, -16), 16, TINTE)
		if zoom >= 5.0:
			for v in m.LP.VIERTEL:
				if v != "mitte":
					_schild(str(m.LP.VIERTEL[v][0]), _s(m.LP.bei(float(m.LP.VIERTEL[v][2]), 58.0)), 14, TINTE)
	feder.malen(self)
	_kompass(Vector2(sz.x - 70, 110))
	_massstab(Vector2(40, sz.y - 70), sc)
	_marken_leiste()
	# Spieler
	var peers: Array = m.players_node.get_children().map(func(p): return p.peer_id)
	for p in m.players_node.get_children():
		var q := _s(p.global_position)
		if p == m.local_player:
			var f := Vector2(-sin(p.yaw), -cos(p.yaw))
			var r := Vector2(f.y, -f.x)
			var pf := PackedVector2Array([q + f * 15, q - f * 7 + r * 9, q - f * 7 - r * 9])
			blatt.draw_colored_polygon(pf, Color.WHITE)
			pf.append(pf[0])
			blatt.draw_polyline(pf, TINTE, 2.0)
		else:
			var fa: Color = m.SCHILD.farbe(peers, p.peer_id).lightened(0.15)   # Runde 217: so groß wie ein Daumen, in seiner Farbe, mit Namen
			q = _freund(p)
			blatt.draw_circle(q, 21.0, TINTE)
			blatt.draw_circle(q, 18.0, fa)
			blatt.draw_circle(q + Vector2(0, -4), 6.0, PAPIER)
			blatt.draw_arc(q + Vector2(0, 11), 9.0, PI, TAU, 12, PAPIER, 5.0)
			_text(p.player_name, q + Vector2(0, -28), 20, TINTE)
			_text("Antippen: hinsausen", q + Vector2(0, 38), 14, TINTE)
	# Kopf und Hilfe
	var links: float = m.ui_root.offset_left + (120.0 if m.mobile else 14.0)  # Platz für Kamera-Loch und Zurück-Knopf
	blatt.draw_rect(Rect2(Vector2(links, 14), Vector2(sz.x - links - 14.0 + m.ui_root.offset_right, 44)), Color(0.36, 0.24, 0.12, 0.92))
	_text("WELTKARTE   ·   Zone %d / %d frei   ·   %s" % [m.unlocked_zone, m.MAX_ZONE, m.finale.progress_text() + "   ·   %d von %d geheimen Orten" % [m.draussen.ecken.zahl_gefunden(), m.draussen.ecken.plaetze().size()]], Vector2(sz.x * 0.5, 44), 20, Color(1, 0.88, 0.55))
	if not m.mobile:  # am Handy sagen es die Knöpfe
		blatt.draw_rect(Rect2(Vector2(sz.x * 0.5 - 420.0, sz.y - 48), Vector2(840, 32)), Color(0.36, 0.24, 0.12, 0.92))
		_text("Mausrad: zoomen     Ziehen: verschieben     Klick auf ein Haus: Weg zeigen     Leertaste: zu dir     M oder Esc: zu", Vector2(sz.x * 0.5, sz.y - 26), 15, Color(1, 0.88, 0.55))
