extends Node
## Update 107 Minikarte (Adrian: klein, ordentlich, eine Ecke, im Stil des Spiels; HUD bleibt minimal).
## Achteck mit Holzrahmen unten rechts. Blickrichtung ist oben (passt zum Kompass), "N" wandert am Rand mit.
## Zeigt: dich als Pfeil, Mitspieler als Punkte in ihrer Farbe (am Rand, wenn weit weg), Camp-Stationen als kleine Symbole,
## Camp-Wege und Trampelpfade, Bäume in der Nähe. [M] öffnet die große Weltkarte (karte.gd).
## Abschaltbar + Größe in den Einstellungen (Steuerung). Neu gezeichnet nur 10x pro Sekunde.

var main: Node
var karte: Control
var acc := 0.0
var gr_jetzt := -1.0
var icons := {}               # Station -> Texture2D (oder null)
var sicht := 0.0
var gemalt := 0               # für den Selbsttest
var ort := ""                 # "mine", "grotte", "inseln" oder "" (Wald und Camp)

const DEF := {"minikarte": true, "minikarte_gr": 1.0}
const BASIS := 190.0          # Kantenlänge in Pixeln bei Größe 1
const SICHT := 70.0           # Meter von der Mitte bis zum Rand
const SICHT_ORT := {"mine": 34.0, "grotte": 16.0, "hoehle": 20.0, "inseln": 70.0, "camp": 46.0}  # Höhlen sind klein, da geht die Karte näher ran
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
	main._settings_slider(parent, "Größe der Minikarte", "minikarte_gr", 0.6, 1.6, 0.05, "x")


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


## Wo bin ich? Mine, Grotte und Inseln liegen weit weg vom Wald und haben ihre eigene kleine Karte
func wo(p: Vector3) -> String:
	if main.funktionen and (main.funktionen.kopfhoehle.innen(p) or main.funktionen.sockenland.innen(p) or main.funktionen.riesentraum.innen(p)):
		return "hoehle"
	if main.funktionen and (main.funktionen.kullertal.innen(p) or main.funktionen.wintertal.innen(p)):
		return "tal"
	if p.x > 3900.0 and p.z < -2600.0:  # Update 216: die drei kleinen Höhlen (fern_loch.gd)
		return "raum"
	if main.cave_of(p) >= 0:
		return "grotte" if p.z > main.minen2.GROTTE_Z - 50.0 else "mine"
	return "inseln" if p.z < main.DOCK_END.z + 25.0 and p.z > main.INSELN[2].pos.z - 60.0 and absf(p.x) < 200.0 else ""


## Fläche aus Weltpunkten, am Rand der Karte abgeschnitten
func _flaeche(auf: Callable, c: Vector2, rin: float, mitte: Vector3, r: float, farbe: Color, zack := 0.0) -> void:
	var land := PackedVector2Array()
	for k in 32:
		var rr := r * (1.0 + zack * sin(k * 2.4) * cos(k * 1.1))
		var q: Vector2 = auf.call(mitte + Vector3(cos(TAU * k / 32.0), 0, sin(TAU * k / 32.0)) * rr) - c
		land.append(c + q.limit_length(rin))
	if not Geometry2D.triangulate_polygon(land).is_empty():
		karte.draw_colored_polygon(land, farbe)


## Rundes Bildchen; wichtige bleiben am Rand der Karte stehen
func _marke(auf: Callable, c: Vector2, rin: float, p: Vector3, bild: String, am_rand := false) -> void:
	var q: Vector2 = auf.call(p)
	if q.distance_to(c) > rin - 10.0:
		if not am_rand:
			return
		q = c + (q - c).limit_length(rin - 10.0)
	karte.draw_circle(q, 10.5, DUNKEL)
	karte.draw_circle(q, 9.0, Color(0.98, 0.9, 0.7))
	var tex := _icon(bild)
	if tex:
		karte.draw_texture_rect(tex, Rect2(q - Vector2(7.6, 7.6), Vector2(15.2, 15.2)), false)


## Ausgang: grünes Feld mit einer Tür
func _ausgang(auf: Callable, c: Vector2, rin: float, p: Vector3) -> void:
	var q: Vector2 = c + ((auf.call(p) as Vector2) - c).limit_length(rin - 10.0)
	karte.draw_circle(q, 10.5, DUNKEL)
	karte.draw_circle(q, 9.0, Color(0.35, 0.72, 0.36))
	karte.draw_rect(Rect2(q - Vector2(4, 6), Vector2(8, 11)), Color(1, 0.97, 0.85))
	karte.draw_circle(q + Vector2(2, 0), 1.2, DUNKEL)


func _mine(auf: Callable, c: Vector2, rin: float, sc: float, k: int) -> void:
	var m = main
	var mitte: Vector3 = m.cave_center(k)
	_flaeche(auf, c, rin, mitte, m.CAVE_R + 1.6, Color(0.13, 0.1, 0.09), 0.04)  # Felswand
	_flaeche(auf, c, rin, mitte, m.CAVE_R - 0.6, Color(0.56, 0.46, 0.36), 0.05)
	if k < 2:  # Wasserfall mit Teich
		_flaeche(auf, c, rin, m.minen2.fall_pos(k), 3.0, Color(0.4, 0.72, 0.92))
	for lp in m.lava_pools:
		if m.cave_of(lp[0]) == k:
			_flaeche(auf, c, rin, lp[0], float(lp[1]), Color(1.0, 0.48, 0.12))
	var alt := Vector2.INF  # Gleis der Lore
	for i in 41:
		var q: Vector2 = auf.call(m.minen2.lore_pos(i / 40.0, k))
		if alt != Vector2.INF and q.distance_to(c) < rin and alt.distance_to(c) < rin:
			karte.draw_line(alt, q, DUNKEL.lerp(HOLZ, 0.5), 2.5)
		alt = q
	for i in m.ore_pos.size():  # Erzadern in ihrer Farbe, abgebaute fehlen
		if m.ore_cave[i] != k or m.ore_state[i] != 0:
			continue
		var q: Vector2 = auf.call(m.ore_pos[i])
		if q.distance_to(c) < rin - 5.0:
			karte.draw_circle(q, 4.6, DUNKEL)
			karte.draw_circle(q, 3.4, (m.ITEMS[m.ore_kind[i]].color as Color).lightened(0.15))
	_marke(auf, c, rin, m.minen2.lore_station(k), "mine")
	if k == 1:
		_marke(auf, c, rin, m.amboss_pos(), "zwerge")
	_ausgang(auf, c, rin, m.korb_pos(k))


func _grotte(auf: Callable, c: Vector2, rin: float, k: int) -> void:
	var g: Vector3 = main.minen2.grotte(k)
	_flaeche(auf, c, rin, g, 12.6, Color(0.1, 0.08, 0.13), 0.03)
	_flaeche(auf, c, rin, g, 11.2, Color(0.42, 0.4, 0.55), 0.04)
	_flaeche(auf, c, rin, g, main.minen2.TEICH_R, Color(0.3, 0.78, 0.82), 0.05)
	_flaeche(auf, c, rin, g, 1.7, Color(0.5, 0.62, 0.45))
	_marke(auf, c, rin, g + main.minen2.TRUHE, "st_truhe")
	_ausgang(auf, c, rin, g + main.minen2.RAUS)


func _inseln(auf: Callable, c: Vector2, rin: float, sc: float) -> void:
	var m = main
	var dorf: Vector3 = m.INSELN[0].pos
	for k in range(1, m.INSELN.size()):  # Hängebrücken
		var bis: Vector3 = m.INSELN[k].pos
		var alt: Vector2 = auf.call(dorf)
		for i in range(1, 13):
			var q: Vector2 = auf.call(dorf.lerp(bis, i / 12.0))
			if q.distance_to(c) < rin and alt.distance_to(c) < rin:
				karte.draw_line(alt, q, WEG, maxf(3.0, sc * 1.9))
			alt = q
	for isl in m.INSELN:
		_flaeche(auf, c, rin, isl.pos, float(isl.r) + 1.6, Color(0.93, 0.84, 0.6))  # Ufer
		_flaeche(auf, c, rin, isl.pos, float(isl.r), isl.col)
	_flaeche(auf, c, rin, m.INSELN[3].pos, 36.5, Color(0.62, 0.68, 0.78), 0.05)
	_flaeche(auf, c, rin, m.INSELN[3].pos, 14.0, Color.WHITE, 0.08)
	var alt2 := Vector2.INF  # Weg zum Gipfel
	for i in 33:
		var q: Vector2 = auf.call(m.schneeberg.pfad(m.schneeberg.T * i / 32.0))
		if alt2 != Vector2.INF and q.distance_to(c) < rin and alt2.distance_to(c) < rin:
			karte.draw_line(alt2, q, WEG, maxf(2.0, sc * 2.0))
		alt2 = q
	var s0: Vector2 = auf.call(m.DOCK_END + Vector3(0, 0, 1))  # Steg
	var s1: Vector2 = auf.call(m.DOCK_END + Vector3(0, 0, -11))
	if s0.distance_to(c) < rin and s1.distance_to(c) < rin:
		karte.draw_line(s0, s1, WEG, maxf(3.0, sc * 2.6))
	_marke(auf, c, rin, m.TURM_POS, "st_sternwarte")
	_marke(auf, c, rin, m.SEIL_TAL, "zk_seil")
	_marke(auf, c, rin, m.seil_top(), "zk_seil")
	_marke(auf, c, rin, m.minen2.fiete_pos(), "fiete")
	_ausgang(auf, c, rin, m.DOCK_END + Vector3(2.6, 0, 0.5))


## Alle Bäume der Karte in einem Stück: es dreht und schiebt sich mit. Neu gesucht wird erst nach drei Punkten Weg oder einer Sekunde
## (vorher malte jeder Baum zehnmal je Sekunde seinen eigenen Kreis, das waren die kleinen Hänger beim Laufen durch den Wald)
var wald: MultiMesh
var wald_m := Vector3.INF
var wald_sc := 1.0
var wald_bis := 0


func _baeume(pos: Vector3, c: Vector2, rin: float, sc: float, dreh: float) -> void:
	if wald_m == Vector3.INF or main._flat(pos - wald_m).length() * sc > 3.0 or absf(sc - wald_sc) > 0.02 * sc or Time.get_ticks_msec() > wald_bis:
		_wald_neu(pos, rin, sc)
	if wald.instance_count > 0:
		karte.draw_set_transform(c + Vector2(wald_m.x - pos.x, wald_m.z - pos.z).rotated(dreh) * sc, dreh, Vector2(sc, sc))
		karte.draw_multimesh(wald, null)
		karte.draw_set_transform(Vector2.ZERO)


func _wald_neu(pos: Vector3, rin: float, sc: float) -> void:
	if wald == null:
		wald = MultiMesh.new()
		wald.mesh = _punkt(Color(0.14, 0.3, 0.12, 0.7))
	wald_m = pos
	wald_sc = sc
	wald_bis = Time.get_ticks_msec() + 1000
	var r := maxf(1.2, sc * 0.9) / sc
	var weit := rin / sc - r
	var o := Vector2(pos.x, pos.z)
	var t_pos: PackedVector2Array = main.t_pos
	var t_state: PackedByteArray = main.t_state
	var da := PackedVector2Array()
	for cx in range(floori((pos.x - weit) / main.CHUNK), floori((pos.x + weit) / main.CHUNK) + 1):
		for cz in range(floori((pos.z - weit) / main.CHUNK), floori((pos.z + weit) / main.CHUNK) + 1):
			for i in main.chunk_trees.get(Vector2i(cx, cz), PackedInt32Array()):
				if t_state[i] == 0 and t_pos[i].distance_squared_to(o) < weit * weit:
					da.append(t_pos[i] - o)
	wald.instance_count = da.size()
	for i in da.size():
		wald.set_instance_transform_2d(i, Transform2D(0.0, Vector2(r, r), 0.0, da[i]))


## Runde Scheibe mit Radius 1
func _punkt(farbe: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(farbe)
	for k in 12:
		for w in [-1, k, k + 1]:
			st.add_vertex(Vector3.ZERO if w < 0 else Vector3(cos(TAU * w / 12.0), sin(TAU * w / 12.0), 0))
	return st.commit()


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
	var pos: Vector3 = lp.global_position
	ort = wo(pos)
	# Im Camp lagen die Bildchen übereinander: dort geht die Karte näher heran, weich beim Hinein- und Hinausgehen
	var ziel: float = SICHT_ORT.get("camp" if ort == "" and m._dist_c(pos) < m.ZR[0] - 8.0 else ort, SICHT)
	sicht = ziel if sicht <= 0.0 or absf(ziel - sicht) < 0.5 or ort != "" else lerpf(sicht, ziel, 0.25)
	var sc: float = rin / sicht
	var f := Vector2(-sin(lp.yaw) * lp.basis.x.x, -cos(lp.yaw))  # kopfüber (Update 218) ist links und rechts vertauscht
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
	if ort in ["mine", "grotte", "hoehle"]:
		boden = Color(0.2, 0.16, 0.14)
	karte.draw_colored_polygon(_achteck(c, ri), Color(0.42, 0.68, 0.8) if auf_see or ort == "inseln" else boden)
	match ort:
		"mine":
			_mine(auf, c, rin, sc, m.cave_of(pos))
		"grotte":
			_grotte(auf, c, rin, m.cave_of(pos))
		"hoehle", "tal":
			if m.funktionen.wintertal.innen(pos):
				karte.draw_circle(c, rin, Color(0.84, 0.9, 0.98))
			for k in (m.funktionen.wintertal if m.funktionen.wintertal.innen(pos) else m.funktionen.kullertal if ort == "tal" else m.funktionen.sockenland if m.funktionen.sockenland.innen(pos) else m.funktionen.riesentraum if m.funktionen.riesentraum.innen(pos) else m.funktionen.kopfhoehle).karte_innen():
				var q: Vector2 = auf.call(k[0])
				if q.distance_to(c) + k[1] * sc < rin:
					karte.draw_circle(q, k[1] * sc, k[2])
		"raum":
			var q: Vector2 = auf.call(Vector3(4000.0, 0, -2700.0 - 60.0 * roundf((-2700.0 - pos.z) / 60.0)))
			karte.draw_circle(q, minf(9.0 * sc, rin * 0.8), Color(0.5, 0.38, 0.27))
		"inseln":
			_inseln(auf, c, rin, sc)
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
			var q1: Vector2 = auf.call(m.grenze(a0 - spanne + spanne * 2.0 * k / 24.0, float(m.ZR[i])))
			var q2: Vector2 = auf.call(m.grenze(a0 - spanne + spanne * 2.0 * (k + 1) / 24.0, float(m.ZR[i])))
			if q1.distance_to(c) < rin and q2.distance_to(c) < rin:
				karte.draw_line(q1, q2, Color(0.15, 0.1, 0.05, 0.45), 2.0)
	# Bäume in der Nähe
	_baeume(pos, c, rin, sc, dreh)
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
	if m.campwege and "strecken" in m.campwege and d_c < float(m.ZR[0]) + SICHT * 1.5:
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
	if m.hud2 and m.hud2.ziel != Vector3.INF and m._flat(m.hud2.ziel).distance_to(m._flat(pos)) > 7.0:  # Runde 217: dein Ziel, weit weg am Rand
		var q: Vector2 = auf.call(m.hud2.ziel)
		if q.distance_to(c) > rin - 7.0:
			q = c + (q - c).normalized() * (rin - 7.0)
		karte.draw_circle(q, 7.5, DUNKEL)
		karte.draw_circle(q, 6.0, Color(1.0, 0.8, 0.2))
		karte.draw_circle(q, 2.5, DUNKEL)
	# Mitspieler: Punkte in der Farbe ihres Schilds, weit weg am Rand
	var peers: Array = m.players_node.get_children().map(func(p): return p.peer_id)
	for p in m.players_node.get_children():
		if p == lp:
			continue
		var q: Vector2 = auf.call(p.global_position)
		if q.distance_to(c) > rin - 6.0:
			q = c + (q - c).normalized() * (rin - 6.0)
		karte.draw_circle(q, 7.5, DUNKEL)
		karte.draw_circle(q, 6.0, m.SCHILD.farbe(peers, p.peer_id).lightened(0.25))
		var kurz := str(p.player_name).left(8)   # Runde 217: mit Namen
		var b: float = m.font_bold.get_string_size(kurz, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var o := Vector2(clampf(q.x - b * 0.5, 2.0, karte.size.x - b - 2.0), q.y - 9.0 if q.y > c.y else q.y + 19.0)
		karte.draw_string_outline(m.font_bold, o, kurz, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, DUNKEL)
		karte.draw_string(m.font_bold, o, kurz, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.97, 0.88))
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
	if m.hud2 and m.hud2.leiste_a > 0.0:
		return  # unten links steht die Karte samt Taste schon
	# Hinweis darunter
	var t := tr("[M] Karte")
	var tw := f2.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	karte.draw_string_outline(f2, Vector2(c.x - tw * 0.5, s + 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, DUNKEL)
	karte.draw_string(f2, Vector2(c.x - tw * 0.5, s + 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.9, 0.65))
