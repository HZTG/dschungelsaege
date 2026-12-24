extends Node
## Update 107 Minikarte (Adrian: klein, ordentlich, eine Ecke, im Stil des Spiels; HUD bleibt minimal).
## Achteck mit Holzrahmen unten rechts. Blickrichtung ist oben (passt zum Kompass), "N" wandert am Rand mit.
## Zeigt: dich als Pfeil, Mitspieler als blaue Punkte (am Rand, wenn weit weg), Camp-Stationen als kleine Symbole,
## Camp-Wege und Trampelpfade, Bäume in der Nähe. [M] öffnet die große Weltkarte (karte.gd).
## Abschaltbar + Größe in den Einstellungen (Steuerung). Neu gezeichnet nur 10x pro Sekunde.

var main: Node
var karte: Control
var acc := 0.0
var gr_jetzt := -1.0
var icons := {}               # Station -> Texture2D (oder null)
var gemalt := 0               # für den Selbsttest

const DEF := {"minikarte": true, "minikarte_gr": 1.0}
const BASIS := 190.0          # Kantenlänge in Pixeln bei Größe 1
const SICHT := 70.0           # Meter von der Mitte bis zum Rand
const RAND := 18.0            # Abstand zur Bildschirm-Ecke
const TAKT := 0.1             # Sekunden zwischen zwei Zeichnungen
const HOLZ := Color(0.42, 0.26, 0.13)
const DUNKEL := Color(0.13, 0.07, 0.03)
const WEG := Color(0.66, 0.5, 0.3)


func _ready() -> void:
	var cf := ConfigFile.new()  # eigene Einstellungen nachladen (main lädt nur Schlüssel, die es schon kennt)
	var ok: bool = main.SPEICHER.cfg_lesen(cf, main.SETTINGS_PATH)
	for k in DEF:
		main.cfg[k] = cf.get_value("einstellungen", k, DEF[k]) if ok else DEF[k]


func an() -> bool:
	var m = main
	return m.in_game and m.ui_root != null and m.local_player != null and not m.mobile and bool(m.cfg.get("minikarte", true)) \
		and m.overlay_kind == "" and not (m.karte and m.karte.offen) and m.stats_panel != null and m.stats_panel.visible


func _process(delta: float) -> void:
	var sichtbar := an()
	if karte == null:
		if not sichtbar:
			return
		_bauen()
	karte.visible = sichtbar
	if not sichtbar:
		return
	acc -= delta
	if acc > 0.0:
		return
	acc = TAKT
	var g := clampf(float(main.cfg.get("minikarte_gr", 1.0)), 0.6, 1.6)
	if g != gr_jetzt:
		_groesse(g)
	karte.queue_redraw()


func _bauen() -> void:
	karte = Control.new()
	karte.name = "Minikarte"
	karte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karte.anchor_left = 1.0
	karte.anchor_right = 1.0
	karte.anchor_top = 1.0
	karte.anchor_bottom = 1.0
	karte.draw.connect(_malen)
	main.ui_root.add_child(karte)
	if main.overlay_layer:
		main.ui_root.move_child(karte, main.overlay_layer.get_index())  # Fenster liegen darüber
	_groesse(clampf(float(main.cfg.get("minikarte_gr", 1.0)), 0.6, 1.6))


func _groesse(g: float) -> void:
	gr_jetzt = g
	var s := BASIS * g
	karte.offset_left = -s - RAND
	karte.offset_right = -RAND
	karte.offset_top = -s - RAND - 20.0
	karte.offset_bottom = -RAND - 20.0


## für die Einstellungen (Reiter Steuerung)
func einstellungen(parent: Node) -> void:
	main._settings_check(parent, "Minikarte (unten rechts)", "minikarte")
	main._settings_slider(parent, "Minikarte-Größe", "minikarte_gr", 0.6, 1.6, 0.05, "x")


func _achteck(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func _icon(k: String) -> Texture2D:
	if not icons.has(k):
		icons[k] = main.icon_tex(OVERLAY_ICON.get(k, "st_" + k))
	return icons[k]

const OVERLAY_ICON := {"altar": "x_altar", "hafen": "x_schiff", "garage": "st_werkstatt", "werkbank": "st_werkbank", "fiete": "fiete"}


## Auf der Winterinsel: Schnee, Teich, Bäume, Hütte, Hauke und das Schiff statt einer leeren Fläche
func _winterinsel(o: Node, auf: Callable, c: Vector2, rin: float, sc: float) -> void:
	for f in [[Vector3.ZERO, o.R, Color(0.9, 0.95, 1.0)], [o.TEICH, 6.6, Color(0.6, 0.83, 0.95)]]:
		var land := PackedVector2Array()
		for k in 32:
			var q: Vector2 = auf.call(o.M + f[0] + Vector3(cos(TAU * k / 32.0), 0, sin(TAU * k / 32.0)) * f[1]) - c
			land.append(c + q.limit_length(rin))
		if not Geometry2D.triangulate_polygon(land).is_empty():
			karte.draw_colored_polygon(land, f[2])
	for i in o.baeume.size():
		var q: Vector2 = auf.call(o.M + o.baeume[i].p)
		if o.steht[i] and q.distance_to(c) < rin - 3.0:
			karte.draw_circle(q, 4.0 if o.baeume[i].art == 2 else 2.4, Color(0.2, 0.42, 0.36))
	for f in [[Vector3(-4.5, 0, 57), "hafen"], [o.HUETTE, "fiete"]]:
		var q: Vector2 = auf.call(o.M + f[0])
		if q.distance_to(c) > rin - 10.0:
			q = c + (q - c).limit_length(rin - 10.0)
		karte.draw_circle(q, 10.5, DUNKEL)
		karte.draw_circle(q, 9.0, Color(0.98, 0.9, 0.7))
		var tex := _icon(f[1])
		if tex:
			karte.draw_texture_rect(tex, Rect2(q - Vector2(7.6, 7.6), Vector2(15.2, 15.2)), false)


func _malen() -> void:
	var m = main
	var lp = m.local_player
	if lp == null or not is_instance_valid(lp):
		return
	gemalt += 1
	var s := karte.size.x
	var c := Vector2(s, s) * 0.5
	var ra := s * 0.5 / cos(PI / 8.0) - 2.0       # äußeres Achteck
	var ri := ra - s * 0.075                      # Kartenfläche
	var rin := ri * cos(PI / 8.0) - 3.0            # Innenkreis: hier wird gezeichnet
	var sc := rin / SICHT
	var pos: Vector3 = lp.global_position
	var f := Vector2(-sin(lp.yaw), -cos(lp.yaw))
	var dreh := -PI * 0.5 - f.angle()             # Blickrichtung nach oben
	var auf := func(p: Vector3) -> Vector2:
		return c + Vector2(p.x - pos.x, p.z - pos.z).rotated(dreh) * sc
	# Rahmen: Schatten, dunkler Rand, Holzring mit Nieten, Boden in der Farbe der Zone
	karte.draw_colored_polygon(_achteck(c + Vector2(3, 4), ra), Color(0, 0, 0, 0.35))
	karte.draw_colored_polygon(_achteck(c, ra), DUNKEL)
	karte.draw_colored_polygon(_achteck(c, ra - 3.0), HOLZ)
	var zone: int = m.zone_at(pos)
	var boden: Color = m.ZONES[zone].leaf.darkened(0.3).lerp(Color(0.6, 0.52, 0.36), 0.45)
	karte.draw_colored_polygon(_achteck(c, ri + 2.0), DUNKEL)
	var wi: Node = m.draussen.insel.ort if m.draussen else null
	var auf_see: bool = wi != null and (wi.hier(pos) or not m.draussen.insel.fahrt.is_empty())
	karte.draw_colored_polygon(_achteck(c, ri), Color(0.42, 0.68, 0.8) if auf_see else boden)
	if auf_see and wi.hier(pos):
		_winterinsel(wi, auf, c, rin, sc)
	var ringpts := _achteck(c, (ra + ri) * 0.5)
	for p in ringpts:
		karte.draw_circle(p, 2.2, Color(0.95, 0.76, 0.32))
	# Zonen-Grenzen als gestrichelte Linie
	var d_c: float = m._dist_c(pos)
	for i in range(1, m.MAX_ZONE + 1):
		if absf(float(m.ZR[i]) - d_c) > SICHT * 1.5:
			continue
		var a0 := atan2(pos.z - m.CENTER.z, pos.x - m.CENTER.x)
		var spanne := SICHT * 1.6 / float(m.ZR[i])
		for k in 24:
			if k % 2 == 1:
				continue
			var q1: Vector2 = auf.call(m._at_q(a0 - spanne + spanne * 2.0 * k / 24.0, float(m.ZR[i])))
			var q2: Vector2 = auf.call(m._at_q(a0 - spanne + spanne * 2.0 * (k + 1) / 24.0, float(m.ZR[i])))
			if q1.distance_to(c) < rin and q2.distance_to(c) < rin:
				karte.draw_line(q1, q2, Color(0.15, 0.1, 0.05, 0.45), 2.0)
	# Bäume in der Nähe
	var tr := maxf(1.2, sc * 0.9)
	var cs := cos(dreh) * sc
	var sn := sin(dreh) * sc
	var grenze := (rin - tr) * (rin - tr)
	var t_pos: PackedVector2Array = m.t_pos
	var t_state: PackedByteArray = m.t_state
	for cx in range(floori((pos.x - SICHT) / m.CHUNK), floori((pos.x + SICHT) / m.CHUNK) + 1):
		for cz in range(floori((pos.z - SICHT) / m.CHUNK), floori((pos.z + SICHT) / m.CHUNK) + 1):
			for i in m.chunk_trees.get(Vector2i(cx, cz), PackedInt32Array()):
				if t_state[i] != 0:
					continue
				var rx: float = t_pos[i].x - pos.x  # ohne Lambda: das sind ein paar hundert Bäume
				var rz: float = t_pos[i].y - pos.z
				var q := Vector2(rx * cs - rz * sn, rx * sn + rz * cs)
				if q.length_squared() < grenze:
					karte.draw_circle(c + q, tr, Color(0.14, 0.3, 0.12, 0.7))
	# Trampelpfade zwischen den Zonen
	for k in m.TRAILS:
		var rr := maxf(float(m.ZR[0]), d_c - SICHT * 1.5)
		var alt := Vector2.INF
		while rr <= minf(float(m.ZR[m.MAX_ZONE]), d_c + SICHT * 1.5):
			var a: float = m.trail_angle(k, rr)
			var q: Vector2 = auf.call(m.CENTER + Vector3(cos(a) * rr, 0, sin(a) * rr))
			if alt != Vector2.INF and q.distance_to(c) < rin and alt.distance_to(c) < rin:
				karte.draw_line(alt, q, WEG, 3.0)
			alt = q
			rr += 4.0
	# Camp: Platz und Wege
	var fp: Vector2 = auf.call(m.FIRE_POS)
	var pr: float = m.campwege.PLATZ_R * sc
	if fp.distance_to(c) + pr < rin:
		karte.draw_circle(fp, pr, Color(0.55, 0.47, 0.36))
		karte.draw_circle(fp, maxf(2.0, sc * 1.2), Color(1, 0.55, 0.15))
	if m.campwege and "strecken" in m.campwege:
		for st in m.campwege.strecken:
			var von: Vector3 = st[0]
			var bis: Vector3 = st[1]
			var n := maxi(1, int(von.distance_to(bis) / 3.0))
			for j in n:
				var q1: Vector2 = auf.call(von.lerp(bis, float(j) / n))
				var q2: Vector2 = auf.call(von.lerp(bis, float(j + 1) / n))
				if q1.distance_to(c) < rin and q2.distance_to(c) < rin:
					karte.draw_line(q1, q2, WEG, maxf(2.0, sc * float(st[2])))
	# Stationen als kleine Medaillons
	var ir := clampf(s * 0.05, 7.0, 12.0)
	for k in m.station_pos:
		if m.baustellen.zu(k):
			continue
		var q: Vector2 = auf.call(m.station_pos[k])
		if q.distance_to(c) > rin - ir:
			continue
		karte.draw_circle(q, ir + 1.5, DUNKEL)
		karte.draw_circle(q, ir, Color(0.98, 0.9, 0.7))
		var tex := _icon(str(k))
		if tex:
			karte.draw_texture_rect(tex, Rect2(q - Vector2(ir, ir) * 0.85, Vector2(ir, ir) * 1.7), false)
	if m.holzhof and m.holzhof.node:
		var q: Vector2 = auf.call(m.holzhof.node.global_position)
		if q.distance_to(c) < rin - 5.0:
			karte.draw_rect(Rect2(q - Vector2(5, 5), Vector2(10, 10)), Color(0.95, 0.7, 0.4))
			karte.draw_rect(Rect2(q - Vector2(5, 5), Vector2(10, 10)), DUNKEL, false, 1.5)
	# Mitspieler: blaue Punkte, weit weg am Rand
	for p in m.players_node.get_children():
		if p == lp:
			continue
		var q: Vector2 = auf.call(p.global_position)
		var weit := q.distance_to(c) > rin - 6.0
		if weit:
			q = c + (q - c).normalized() * (rin - 6.0)
		karte.draw_circle(q, 6.0, DUNKEL)
		karte.draw_circle(q, 4.5, Color(0.45, 0.75, 1.0) if not weit else Color(0.45, 0.75, 1.0, 0.75))
	# du: Pfeil in der Mitte, zeigt immer nach oben
	var pf := PackedVector2Array([c + Vector2(0, -11), c + Vector2(8, 7), c + Vector2(0, 3), c + Vector2(-8, 7)])
	karte.draw_colored_polygon(pf, Color.WHITE)
	pf.append(pf[0])
	karte.draw_polyline(pf, DUNKEL, 2.0)
	# Norden am Rand
	var nq := c + Vector2(0, -1).rotated(dreh) * ((ra + ri) * 0.5)
	karte.draw_circle(nq, 9.0, DUNKEL)
	karte.draw_circle(nq, 7.5, Color(0.75, 0.22, 0.12))
	var f2: Font = m.font_bold
	var nw := f2.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	karte.draw_string(f2, nq + Vector2(-nw * 0.5, 4.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.95, 0.85))
	# Hinweis darunter
	var t := tr("[M] Karte")
	var tw := f2.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	karte.draw_string_outline(f2, Vector2(c.x - tw * 0.5, s + 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, DUNKEL)
	karte.draw_string(f2, Vector2(c.x - tw * 0.5, s + 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.9, 0.65))
