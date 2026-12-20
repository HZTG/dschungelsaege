extends Node
## Update 88 (Adrian: "das man die karte groß machen kann und sie detalierter ist"):
## [M] oeffnet die Weltkarte jetzt bildschirmfuellend. Mausrad zoomt (zur Maus hin), Ziehen verschiebt.
## Je naeher man zoomt, desto mehr steht drauf: Zonen-Namen, Stationen im Camp, Laster, Spezialbaeume,
## ganz nah sogar jeder einzelne Baum. Leertaste springt zurueck zu dir.

var main: Node
var layer: CanvasLayer
var blatt: Control
var offen := false
var fokus := Vector2.ZERO   # Welt (x, z) in der Bildmitte
var zoom := 1.0             # 1 = ganze Karte passt aufs Blatt
var ziehen := false
var acc := 0.0

const ZOOM_MAX := 40.0
const PAPIER := Color(0.88, 0.8, 0.62)
const TINTE := Color(0.3, 0.2, 0.1)
const SPEZIAL := {"gold": Color(1, 0.82, 0.15), "boss": Color(0.9, 0.2, 0.15), "waechter": Color(0.6, 0.3, 0.9), "mega": Color(1, 0.35, 0.25)}


func _process(delta: float) -> void:
	if not offen:
		return
	acc += delta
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
		_zu_mir()
		zoom = 3.0
		blatt.queue_redraw()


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
		elif ev.button_index == MOUSE_BUTTON_LEFT or ev.button_index == MOUSE_BUTTON_RIGHT:
			ziehen = ev.pressed
	elif ev is InputEventMouseMotion and ziehen:
		fokus -= ev.relative / _sc()
		blatt.queue_redraw()
	elif ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_SPACE:
		_zu_mir()
		blatt.queue_redraw()


func _text(t: String, p: Vector2, gr: int, c: Color, mitte := true) -> void:
	var f: Font = main.font_bold
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x if mitte else 0.0
	blatt.draw_string_outline(f, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 4, Color(PAPIER, 0.85))
	blatt.draw_string(f, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, c)


func _malen() -> void:
	var m = main
	var sz := blatt.size
	var sc := _sc()
	blatt.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.06, 0.04, 0.82))
	blatt.draw_rect(Rect2(Vector2(14, 14), sz - Vector2(28, 28)), PAPIER)
	blatt.draw_rect(Rect2(Vector2(14, 14), sz - Vector2(28, 28)), Color(0.55, 0.4, 0.22), false, 3.0)
	# Zonen als Flaechen, freie in ihrer Laubfarbe
	for i in range(m.MAX_ZONE, 0, -1):
		var col: Color = m.ZONES[i].leaf.darkened(0.25).lerp(Color(0.78, 0.68, 0.48), 0.3)
		if i > m.unlocked_zone:
			col = m.ZONES[i].leaf.lerp(Color(0.62, 0.53, 0.38), 0.8).darkened(0.05 * (i % 2))
		var poly := PackedVector2Array()
		for k in 160:
			poly.append(_s(m._at_q(TAU * k / 160.0, float(m.ZR[i]))))
		blatt.draw_colored_polygon(poly, col)
		poly.append(poly[0])
		blatt.draw_polyline(poly, Color(0, 0, 0, 0.35), 1.5)
	blatt.draw_circle(_s(m.CENTER), float(m.ZR[0]) * sc, Color(0.55, 0.42, 0.25))
	# Baeume einzeln, wenn man nah dran ist
	if sc >= 2.2:
		var lo: Vector2 = fokus - sz * 0.5 / sc
		var hi: Vector2 = fokus + sz * 0.5 / sc
		var r := clampf(sc * 0.9, 1.0, 5.0)
		for cx in range(floori(lo.x / m.CHUNK), floori(hi.x / m.CHUNK) + 1):
			for cz in range(floori(lo.y / m.CHUNK), floori(hi.y / m.CHUNK) + 1):
				for i in m.chunk_trees.get(Vector2i(cx, cz), PackedInt32Array()):
					if m.t_state[i] == 0:
						var q := _s(m.tree_pos(i))
						blatt.draw_circle(q, r, Color(0.16, 0.32, 0.14, 0.75))
	# Trampelpfade
	for k in m.TRAILS:
		var line := PackedVector2Array()
		var rr := float(m.ZR[0])
		while rr <= float(m.ZR[m.MAX_ZONE]):
			var a: float = m.trail_angle(k, rr)
			line.append(_s(m.CENTER + Vector3(cos(a) * rr, 0, sin(a) * rr)))
			rr += 15.0
		blatt.draw_polyline(line, Color(0.62, 0.45, 0.25, 0.9), clampf(sc * 1.6, 2.0, 6.0))
	# Zonen-Namen auf ihrem Ring (Norden)
	for i in range(1, m.MAX_ZONE + 1):
		var breite := (float(m.ZR[i]) - float(m.ZR[i - 1])) * sc
		if breite < 14.0:
			continue
		var mp: Vector3 = m._at_q(-PI / 2.0, (float(m.ZR[i - 1]) + float(m.ZR[i])) * 0.5)
		var t := str(i) if breite < 60.0 else "%d  %s" % [i, m.ZONES[i].name]
		_text(t, _s(mp) + Vector2(0, 5), 13 if breite < 60.0 else 17, Color(1, 1, 1, 0.9) if i <= m.unlocked_zone else Color(0.25, 0.2, 0.12, 0.6))
	# Orte mit Namen
	var orte := [[m.VULKAN_POS, Color(1, 0.45, 0.15), m.VULKAN_ZONE, "Vulkan"], [m.KOENIG_POS, Color(1, 0.85, 0.2), 1, "Affen-König"],
		[m.MINE_POS, Color(0.6, 0.6, 0.65), m.ETAGEN[0].zone, "Mine"], [m.halle.POS, Color(1, 0.4, 0.9), 1, "Glücks-Halle"], [m.feste.FEST, Color(0.95, 0.85, 0.3), 1, "Festplatz"]]
	for tp in m.TEMPLES:
		orte.append([tp, Color(0.7, 0.4, 0.95), 1, "Tempel"])
	for o in orte:
		if m.unlocked_zone >= int(o[2]) - 1:
			var q := _s(o[0])
			blatt.draw_rect(Rect2(q - Vector2(6, 6), Vector2(12, 12)), o[1])
			blatt.draw_rect(Rect2(q - Vector2(6, 6), Vector2(12, 12)), TINTE, false, 1.5)
			if zoom >= 2.0:
				_text(o[3], q + Vector2(0, -10), 14, TINTE)
	for z in range(2, m.MAX_ZONE + 1):
		if m.lichtung_found(z):
			blatt.draw_circle(_s(m.lichtung_pos(z)), 6.0, Color(0.5, 1, 0.4))
			if zoom >= 3.0:
				_text("Lichtung", _s(m.lichtung_pos(z)) + Vector2(0, -9), 12, TINTE)
		if z <= m.unlocked_zone and zoom >= 2.0:
			var lp: Vector3 = m._truck_spots(z)[0]
			var lq := _s(lp)
			blatt.draw_rect(Rect2(lq - Vector2(7, 4), Vector2(14, 8)), Color(0.85, 0.3, 0.15))
			if zoom >= 5.0:
				_text("Laster", lq + Vector2(0, -7), 12, TINTE)
	# Spezialbaeume
	for id in m.specials:
		var s: Dictionary = m.specials[id]
		var ty := str(s.get("type", ""))
		if SPEZIAL.has(ty) and s.has("pos"):
			var q := _s(s.pos)
			blatt.draw_circle(q, 7.0, TINTE)
			blatt.draw_circle(q, 5.5, SPEZIAL[ty])
			if zoom >= 4.0:
				_text({"gold": "Goldbaum", "boss": "Boss-Baum", "waechter": "Wächter", "mega": "MEGA-BAUM"}[ty], q + Vector2(0, -10), 13, TINTE)
	blatt.draw_circle(_s(m.mega_pos()), 10.0, Color(1, 0.35, 0.25))
	# Camp: Stationen mit Namen, wenn man nah genug ist
	if zoom >= 8.0:
		for k in m.station_pos:
			var q := _s(m.station_pos[k])
			blatt.draw_rect(Rect2(q - Vector2(5, 5), Vector2(10, 10)), Color(0.95, 0.85, 0.5))
			blatt.draw_rect(Rect2(q - Vector2(5, 5), Vector2(10, 10)), TINTE, false, 1.5)
			if zoom >= 20.0:  # vorher stehen die Namen zu dicht
				_text(str(m.BUILDINGS.get(k, {"name": k}).name), q + Vector2(0, -8), 14, TINTE)
		blatt.draw_circle(_s(m.FIRE_POS), 6.0, Color(1, 0.55, 0.1))
		_text("Lagerfeuer", _s(m.FIRE_POS) + Vector2(0, 18), 13, TINTE)
	else:
		blatt.draw_circle(_s(m.CENTER), 8.0, Color(1, 0.8, 0.3))
		_text("Camp", _s(m.CENTER) + Vector2(0, -12), 15, TINTE)
	# Spieler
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
			blatt.draw_circle(q, 7.0, Color(0.5, 0.8, 1))
			_text(p.player_name, q + Vector2(10, 5), 14, Color(0.1, 0.25, 0.5), false)
	# Kopf und Hilfe
	blatt.draw_rect(Rect2(Vector2(14, 14), Vector2(sz.x - 28, 44)), Color(0.36, 0.24, 0.12, 0.92))
	_text("WELTKARTE   ·   Zone %d / %d frei   ·   %s" % [m.unlocked_zone, m.MAX_ZONE, m.finale.progress_text()], Vector2(sz.x * 0.5, 44), 20, Color(1, 0.88, 0.55))
	_text("Mausrad: zoomen     Ziehen: verschieben     Leertaste: zu dir     M oder Esc: zu", Vector2(sz.x * 0.5, sz.y - 26), 15, TINTE)
