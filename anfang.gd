extends Node
## Update 158 "Fester Boden": die ersten zehn Minuten.
## - Neue Welt: erst den eigenen Holzfäller gestalten (große Tafel, echte Figur daneben), dann eine Szene von 20 Sekunden:
##   Opa, seine alte Axt und ganz hinten der Mega-Baum. Danach steht man direkt vor dem ersten Baum am Waldrand.
## - Der erste dicke Baum: Opa kommt angestapft und drückt einem brummig seine Axt in die Hand (Stufe 1 von 5, Beute-Axt OPA_M).
## - Am Anfang stehen ein kleines Zelt und der Baumeister am Lagerfeuer, bis seine Hütte gebaut ist.
## - Die erste Kettensäge bekommt ihre eigene große Szene (aus saegebau.gd).
## Alle Szenen laufen nur beim Spieler selbst (film.gd), die Welt der anderen läuft weiter. Prüfung: --anfang (auch mit --host).
## Daten: prog.anfang {da: [Namen, die den Anfang gesehen haben], offen: neue Mitspieler sehen ihn noch}, prog.beute[Name].opa = true

const GLB := "res://models/anfang.glb"  # art/anfang.py
const Figuren := preload("res://figuren.gd")
const DAUER := 20.0
const MORSCH := 0.45        # so viel Kraft hat der allererste Baum noch: rund 12 Hiebe statt 26
const BRUMM := 2.0          # so lange nach dem Fällen stapft Opa los (erst muss der Baum liegen)
const GABE := 5.2           # Sekunden, bis die Axt den Besitzer wechselt
const OPA_WEG := 11.0       # Opa ist wieder im Wald verschwunden
const AFFE_AB := 60.0       # Sekunden nach Lumis ersten Schritten: der erste Affe schleicht sich an
const AFFE_WEIT := 13.0
const ZELT_ORT := Vector3(-7.4, 0, -6.0)      # vom Lagerfeuer aus, hinter Opas Baumstamm
const MEISTER_ORT := Vector3(-4.9, 0, -7.0)
const OPA_SZENE := [[0.8, "Hmpf."], [3.9, "Da. Nimm."], [5.7, "Guck nicht so."], [6.6, "Hmpf. Verwackelt."]]
const FILM_TEXT := [[0.6, "Opa: Die Axt und ich, wir haben alles gefällt."], [6.2, "Opa: Alles. Nur den da hinten nicht."],
	[11.0, "Opa: Tja. Jetzt bist du dran."], [15.5, "Opa: Fang klein an. Und jammer nicht."]]

var main: Node
var headless := DisplayServer.get_name() == "headless"
var neu := false            # diese Welt fängt gerade an (startmenu.gd oder --anfang)
var figur_ms := 0
var phase := ""             # "", "warten", "figur", "film"
var baum := -1              # der erste Baum
var saegt := false          # Figur sägt in der Szene (player.gd)
var nur_figur := false      # Gast in einer Welt, die schon läuft: keine Szene mit Opa, danach steht er wieder da, wo er war
var heim := Vector3.ZERO
var acc := 0.0
var seit := 0.0
var kam: Camera3D
var schicht: CanvasLayer
var brett: PanelContainer
var werte := {}             # Zeile -> Label
var opa := {}
var opa_frei := 0           # Host: ab dann (ms) hat Opa Zeit für den nächsten Spieler
var gang := {}              # Opa bringt die Axt: {t, peer, von, y, film}
var affe_t := AFFE_AB
var riese: Node3D
var lager: Node3D
var meister := {}


func _ready() -> void:
	neu = "--anfang" in OS.get_cmdline_user_args()


func aktiv() -> bool:
	return phase != ""


func _process(delta: float) -> void:
	if not main.in_game or main.local_player == null:
		return
	seit += delta
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		_lager()
		_erster_affe()
		if phase == "figur":  # die Büsche laden manchmal erst nach und nach
			_busch_weg(main.local_player.global_position, 3.2)
		if phase == "" and (neu or _gast_neu()):
			_beginnen()
	if phase == "warten" and not (main.menues and is_instance_valid(main.menues.lade_ebene)):
		_figur_auf()
	if phase == "figur":
		_brett_groesse()
	if not gang.is_empty():
		_opa_tick(delta)
	if meister.has("arm_r") and lager.visible:
		var t := Time.get_ticks_msec() * 0.001
		(meister.arm_r as Node3D).rotation.x = 1.0 + sin(t * 2.0) * 0.18
		(meister.kopf as Node3D).rotation.y = sin(t * 0.7) * 0.45


# ================================================================ Wer sieht den Anfang?

func _da() -> Array:
	return main.prog.get("anfang", {}).get("da", [])


## Mitspieler, die in den ersten Minuten einer neuen Welt dazukommen. Später bekommt nur noch seinen Holzfäller zu gestalten, wer ganz neu im Spiel ist
func _gast_neu() -> bool:
	if headless or seit >= 15.0 or multiplayer.is_server() or main.my_name in _da() or main.stats.has(main.my_name):
		return false
	nur_figur = not bool(main.prog.get("anfang", {}).get("offen", false))
	return not nur_figur or int(main.cfg.tut) == 0


@rpc("any_peer", "call_local", "reliable")
func req_da(baum_: int) -> void:
	if not multiplayer.is_server():
		return
	var pn: String = main._pname(main._sender())
	var neu_hier := not pn in _da()
	if neu_hier and baum_ >= 0 and baum_ < main.t_pos.size() and main.t_zone[baum_] == 1 and main.t_size[baum_] == 1 and main.t_state[baum_] == 0:
		main.set_tree_hp.rpc(baum_, minf(main.t_hp[baum_], main.tree_max_hp(baum_) * MORSCH))  # Runde 217: der allererste Baum ist halb morsch
	if not main.prog.has("anfang"):
		main.prog["anfang"] = {"da": [], "offen": true}
	if not pn in _da():
		main.prog.anfang.da.append(pn)
		main.sync_prog.rpc(main.prog)


## Neue Welt: Sonst hängt es vom Zufall ab, ob man in der ersten Stunde überhaupt einen Affen trifft. Der erste kommt von hinten,
## klaut ein Holz und kichert (alles Weitere macht main._monkey_step). Klappt es nicht, versucht er es nach einer Minute wieder.
func _erster_affe() -> void:
	var a: Dictionary = main.prog.get("anfang", {})
	var nest: Node = main.draussen.spaet.nest
	var zweiter: bool = a.get("affe", false) and nest.sucht()  # Zone 1, Minute 16: der Dieb, der zu seinem Nest läuft
	if not multiplayer.is_server() or a.is_empty() or a.get("affe", false) and not zweiter or main.unlocked_zone > 1 or main.anfangs_ruhe() or phase != "" or not main.tutor.fertig():
		return
	if main.monkeys.any(func(m): return m.zone == 1 and m.hold):
		a["affe"] = true
		return
	affe_t -= 1.0
	var lp = main.local_player
	if affe_t > 0.0 or main.is_night() or main.overlay_kind != "" or main.film.an or int(main.carry.get(main._my_id(), 0)) < 2 or main.zone_at(lp.global_position) != 1 or zweiter and not nest.erreichbar(lp.global_position) \
			or main.funktionen.affenbande.mag_ruhe(main._my_id()):
		return
	affe_t = AFFE_AB * (3.0 if zweiter else 1.0)
	var frei: Array = main.monkeys.filter(func(m): return m.zone == 1 and m.state == "wander")
	if frei.is_empty():
		return
	var m: Dictionary = frei[0]
	m.pos = main._flat(lp.global_position + Basis(Vector3.UP, lp.yaw) * Vector3(0, 0, AFFE_WEIT))
	m.merge({"state": "chase", "victim": main._my_id(), "fern": false}, true)


func _beginnen() -> void:
	neu = false
	if int(main.cfg.tut) != 99:
		main.tutor.von_vorn()
	baum = erster_baum()
	req_da.rpc_id(1, baum if not nur_figur else -1)
	if baum < 0:
		return
	heim = main.local_player.global_position
	_hinstellen()
	if headless:
		return
	phase = "warten"
	main.ui_root.visible = false


## Der erste Baum: mittelgroß, ganz am Waldrand, kurzer Weg zum Sägebock, und ein dicker steht gleich daneben
func erster_baum(tanne_ab := -1.0) -> int:
	var bock: Vector3 = main._flat(main.station_pos.muehle)
	var rand := []
	var dicke := []
	var tannen := []  # ihre Äste hängen bis zum Boden und verdecken alles
	for i in main.t_pos.size():
		if main.t_zone[i] != 1 or main.t_state[i] != 0:
			continue
		var d: float = main._dist_c(main.tree_pos(i))
		if d < main.ZR[0] + 20.0 and main._edge_kind(i) == 2:
			tannen.append(main.tree_pos(i))
		elif main.t_size[i] == 1 and d < main.ZR[0] + 14.0:  # der Wald beginnt etwa bei 77 m
			rand.append(i)
		elif main.t_size[i] == 2 and d < main.ZR[0] + 28.0:
			dicke.append(i)
	var best := -1
	var bs := 1e9
	# Mitspieler: in ihrer Nähe anfangen, aber nicht auf demselben Fleck (sonst steht man ihnen auf dem Kopf)
	var freunde: Array = main.players_node.get_children().filter(func(q): return q != main.local_player).map(func(q): return main._flat(q.global_position))
	if tanne_ab < 0.0:
		tanne_ab = 6.0 if freunde.is_empty() else 4.0
	for i in rand:
		var p: Vector3 = main.tree_pos(i)
		var s: float = p.distance_to(bock)
		for q in freunde:
			s += p.distance_to(q) * 2.0
		if s > bs + 30.0:
			continue
		var dn := 30.0
		for j in dicke:
			dn = minf(dn, p.distance_to(main.tree_pos(j)))
		s += dn
		var steh := _vor(i, 2.5)
		if s >= bs or tannen.any(func(q: Vector3) -> bool: return q.distance_to(steh) < tanne_ab):
			continue
		if freunde.any(func(q: Vector3) -> bool: return q.distance_to(steh) < 8.0):
			continue
		if s < bs and not _laterne(p, _vor(i, 6.5), 3.5) and not main._tree_near(_vor(i, 1.7), 0.4) and not main._tree_near(_vor(i, 3.6), 0.6) and not main._tree_near(_vor(i, 6.5), 0.8) and not main.LP.auf_strasse(_vor(i, 1.7), 1.0):
			bs = s
			best = i
	return best if best >= 0 or tanne_ab <= 1.0 else erster_baum(tanne_ab - 1.5)  # nichts frei: dann eben näher an einer Tanne


## Steht eine Laterne näher als r an der Strecke von a nach b?
func _laterne(a: Vector3, b: Vector3, r: float) -> bool:
	if main.viertel == null:
		return false
	for l in main.viertel.laternen_weg + main.viertel.laternen_fest:
		var p: Vector3 = main._flat(l.origin)
		if p.distance_to(Geometry3D.get_closest_point_to_segment(p, main._flat(a), main._flat(b))) < r:
			return true
	return false


func _raus(i: int) -> Vector3:
	return main._flat(main.tree_pos(i) - main.CENTER).normalized()


## Platz vor dem Baum, auf der Camp-Seite
func _vor(i: int, ab: float) -> Vector3:
	return main.tree_pos(i) - _raus(i) * (main.tree_r(i) + ab)


func _hinstellen(zum_camp := false) -> void:
	var lp = main.local_player
	var p := _vor(baum, 1.7)
	p.y = main._ground_y(p, 0.0) + 0.05
	var d := _raus(baum) * (-1.0 if zum_camp else 1.0)
	if not zum_camp and not lp.first_person and not lp.mob:  # die Kamera steht über der rechten Schulter: das Fadenkreuz soll auf dem Stamm liegen
		p -= d.cross(Vector3.UP) * lp.spring.position.x
	lp.global_position = p
	lp.velocity = Vector3.ZERO
	lp.yaw = atan2(-d.x, -d.z)
	lp.pitch = -0.04
	_busch_weg(p, 3.2)


## Büsche rund um p verschwinden (nur bei dir), sonst steckt der Holzfäller mitten drin
func _busch_weg(p: Vector3, r: float) -> void:
	for mi in main.plants_root.get_children():
		if not mi is MultiMeshInstance3D or mi.multimesh == null or mi.multimesh.instance_count == 0:
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		if p.x < box.position.x - r or p.x > box.end.x + r or p.z < box.position.z - r or p.z > box.end.z + r:
			continue
		for i in mi.multimesh.instance_count:
			var t: Transform3D = mi.multimesh.get_instance_transform(i)
			if main._flat(mi.global_transform * t.origin).distance_to(main._flat(p)) < r:
				mi.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), t.origin))


# ================================================================ Eigener Holzfäller

func _zeilen() -> Array:
	return ["Hemd und Bart", "Körper", "Hautfarbe", "Augen", "Hose", "Hut"]


## [Auswahl als [Text, Werte für look.req_aussehen]] je Zeile, nur was schon frei ist. Zeile 0 ist das Start-Aussehen (main.SKINS)
func _auswahl(z: int) -> Array:
	var l: Node = main.look
	match z:
		0:
			return range(main.SKINS.size()).map(func(i): return [main.SKINS[i].name, i])
		1:
			return l.L.KOERPER.map(func(k): return [k[0], {"kg": k[1], "kb": k[2], "ks": k[3], "kl": k[4]}])
		2:
			return range(l.L.HAUT.size()).map(func(i): return [l.L.HAUT[i][0], {"hf": i}])
		3:
			return range(l.L.GESICHT.au.size()).map(func(i): return [l.L.GESICHT.au[i], {"au": i}])
		4:
			return range(l.L.STUECKE.ho.size()).filter(func(i): return l.stueck_frei(main.my_name, "ho", i)).map(func(i): return [l.L.STUECKE.ho[i][0], {"ho": i}])
	return [["Wollmütze", {"hut": -1}], ["Ohne Hut", {"hut": -2}]] + range(l.HUETE.size()).filter(func(i): return l.hut_frei(i)).map(func(i): return [l.HUETE[i], {"hut": i}])


## Welche Auswahl gerade gilt, -1 = etwas Eigenes (nach dem Würfeln)
func _jetzt(z: int) -> int:
	if z == 0:
		return main.my_skin
	return _auswahl(z).find_custom(func(e): return e[1].keys().all(func(k): return main.look.fenster.wert(k) == e[1][k]))


func _waehle(z: int, i: int) -> void:
	var a := _auswahl(z)
	var e: Array = a[posmod(i, a.size())]
	if z == 0:
		main.my_skin = e[1]
		main.skin_pick.selected = e[1]
		main.cfg.skin = e[1]
		main.local_player._apply_skin(e[1])
	else:
		main.look.req_aussehen.rpc_id(1, e[1])
	(werte[z] as Label).text = e[0]


func _wuerfeln() -> void:
	_waehle(0, randi() % main.SKINS.size())
	main.look.req_aussehen.rpc_id(1, main.look.fenster.zufall())
	main.play_sfx("wuerfel", null, -8.0, 1.0)


## Das Aussehen ist da (look.look_fx): Namen an den Pfeilen auffrischen
func look_da() -> void:
	for z in werte:
		_text(z)


func _text(z: int) -> void:
	var j := _jetzt(z)
	(werte[z] as Label).text = _auswahl(z)[j][0] if j >= 0 else "Bunt gemischt"


## Zwei kommen in derselben Sekunde und suchen sich denselben Baum aus: der mit der größeren Nummer sucht neu.
## (Beim Aussuchen standen die anderen noch am Startplatz.)
func _ausweichen(ich: int) -> void:
	var steh: Vector3 = main._flat(_vor(baum, 1.7))
	for q in main.players_node.get_children():
		if q != main.local_player and q.peer_id < ich and main._flat(q.global_position).distance_to(steh) < 6.0:
			var neuer := erster_baum()
			if neuer >= 0:
				baum = neuer
			return


func _figur_auf() -> void:
	phase = "figur"
	figur_ms = Time.get_ticks_msec()
	_ausweichen(multiplayer.get_unique_id())
	_hinstellen(true)
	var p: Vector3 = main.local_player.global_position
	var u := _freier_blick(p)
	main.local_player.yaw = atan2(u.x, u.z)
	if kam == null:
		kam = Camera3D.new()
		kam.fov = 45.0
		kam.far = 400.0
		main.add_child(kam)
	kam.look_at_from_position(p - u * 4.4 + Vector3(0, 1.75, 0), p + Vector3(0, 1.15, 0) + u.cross(Vector3.UP) * 1.15)
	kam.current = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	schicht = CanvasLayer.new()
	schicht.layer = 80
	add_child(schicht)
	var fang := Control.new()  # sonst fängt ein Klick daneben die Maus wieder ein
	fang.set_anchors_preset(Control.PRESET_FULL_RECT)
	schicht.add_child(fang)
	brett = PanelContainer.new()
	brett.theme = main.guistil.stil_theme()
	brett.add_theme_stylebox_override("panel", main.guistil.brett())
	schicht.add_child(brett)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	brett.add_child(v)
	var kopf: Label = main._lbl(v, 34, Color(1, 0.85, 0.4))
	kopf.text = "Das bist du!"
	kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for z in _zeilen().size():
		var t: Label = main._lbl(v, 18, Color(0.93, 0.9, 0.8))
		t.text = _zeilen()[z]
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var r := HBoxContainer.new()
		v.add_child(r)
		_knopf(r, "◀", 26, Vector2(64, 50), func(): _waehle(z, _jetzt(z) - 1))
		var w: Label = main._lbl(r, 24, Color(1, 0.97, 0.88))
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		w.custom_minimum_size.x = 270
		werte[z] = w
		_knopf(r, "▶", 26, Vector2(64, 50), func(): _waehle(z, _jetzt(z) + 1))
		_text(z)
	var u2 := HBoxContainer.new()
	u2.add_theme_constant_override("separation", 12)
	v.add_child(u2)
	_knopf(u2, "Überrasch mich!", 22, Vector2(190, 68), _wuerfeln)
	_knopf(u2, "Fertig!", 30, Vector2(200, 68), _figur_zu).grab_focus()
	_brett_groesse()


## Aus dieser Richtung (Kamera nach Figur) steht kein Baum vor der Figur
func _freier_blick(p: Vector3) -> Vector3:
	var u := _raus(baum)
	for w in [0.0, 0.25, -0.25, 0.5, -0.5, 0.75, -0.75, 1.0, -1.0, 1.25, -1.25]:
		var d := u.rotated(Vector3.UP, w)
		if not _laterne(p - d * 4.4, p, 0.9) and not [0.25, 0.4, 0.55, 0.7, 0.85, 1.0].any(func(f): return main._tree_near(p - d * 4.4 * f, 0.75)):
			return d
	return u


func _knopf(parent: Node, text: String, gr: int, mass: Vector2, cb: Callable) -> Button:
	var b: Button = main._btn(parent, text, true, cb)
	b.custom_minimum_size = mass
	b.size_flags_horizontal = Control.SIZE_FILL if text.length() < 2 else Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", gr)
	return b


func _brett_groesse() -> void:
	var g := schicht.get_viewport().get_visible_rect().size
	var m := brett.get_combined_minimum_size()
	brett.size = m
	var s := minf(g.y / 720.0, (g.y - 24.0) / m.y)
	brett.scale = Vector2.ONE * s
	brett.position = Vector2(g.x - m.x * s - g.x * 0.05 + main.ui_root.offset_right, (g.y - m.y * s) * 0.5)


## Esc oder Eingabe: so nehmen, wie es ist
func _input(event: InputEvent) -> void:
	if phase != "figur" or not event is InputEventKey:
		return
	if event.physical_keycode == KEY_ESCAPE and main.tor.frisch(event) and main.tor.seit(figur_ms) > main.tor.LESEN_MIN:
		_figur_zu()
	if not event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		get_viewport().set_input_as_handled()


func _figur_zu() -> void:
	if phase != "figur":
		return
	main.look.zuletzt()   # speichert auch die Einstellungen
	schicht.queue_free()
	schicht = null
	werte.clear()
	if main.local_player.mob == false and not main.mobile:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if nur_figur:
		main.local_player.global_position = heim
		main.local_player.cam.current = true
		main.ui_root.visible = true
		phase = ""
		return
	_ausweichen(multiplayer.get_unique_id())
	_hinstellen()
	phase = "film"
	_film()


# ================================================================ Szene am Anfang

func _film() -> void:
	var lp = main.local_player
	var u := _raus(baum)
	var re := u.cross(Vector3.UP)
	var o: Vector3 = lp.global_position - u * 3.0 - re * 4.6
	o.y = main._ground_y(o, 0.0)
	var nord: Vector3 = main._flat(main.mega_pos() - o).normalized()
	riese = _mega_bild()
	riese.position += main._flat(o) + nord * 225.0
	_opa_da(o, atan2(u.x, u.z))
	var hin := func(t: float) -> Array:
		if t < 7.4:  # Opa und seine Axt, dahinter der Wald und du
			var f := smoothstep(0.0, 6.5, t)
			return [o - u * lerpf(3.3, 2.4, f) + re * lerpf(-1.7, -0.6, f) + Vector3(0, lerpf(1.35, 1.6, f), 0), o + Vector3(0, 1.35, 0) + re * 0.25]
		var g := smoothstep(7.4, 13.0, t)  # Schnitt: über den Baumkronen, weit hinten der Mega-Baum
		var a: Vector3 = o - nord * lerpf(4.0, 11.0, g) + Vector3(0, lerpf(19.0, 25.0, g), 0)
		var b: Vector3 = o + nord * 60.0 + Vector3(0, lerpf(26.0, 48.0, g), 0)
		if t > 13.5:  # und runter zu dir, genau in deinen Blick
			var k := smoothstep(13.5, DAUER, t)
			var c: Transform3D = lp.cam.global_transform
			a = a.lerp(c.origin, k)
			b = b.lerp(c.origin - c.basis.z * 6.0, minf(1.0, k * 1.35))
		return [a, b]
	var tick := func(t: float) -> void:
		for z in FILM_TEXT:
			if t > z[0]:
				main.film.sagen(z[1])
		var zeigt := smoothstep(6.2, 7.2, t)
		(opa.n as Node3D).rotation.y = lerp_angle(atan2(u.x, u.z), atan2(-nord.x, -nord.z), smoothstep(5.2, 6.2, t))
		_opa_arm(lerpf(1.05 + sin(t * 1.3) * 0.06, 1.75, zeigt), lerpf(0.05, -0.25, zeigt), 0.4)
		(opa.kopf as Node3D).rotation.x = lerpf(-0.3, 0.1, smoothstep(2.5, 4.0, t))
	main.film.szene(DAUER, hin, "", "", 99.0, tick, _film_aus)


func _film_aus() -> void:
	phase = ""
	riese.queue_free()
	main.draussen.wald.ferne.film = false
	_busch_weg(main.local_player.global_position, 3.2)
	_opa_weg()
	main.tutor.shown = -1


## Der Mega-Baum steht 1,4 Kilometer weg: hier steht für den Film derselbe Baum wie später am Horizont, nur näher
func _mega_bild() -> Node3D:
	var n: MeshInstance3D = main.draussen.wald.ferne.bild()
	main.add_child(n)
	var m: ShaderMaterial = n.material_override
	m.set_shader_parameter("luft", main.env_res.fog_light_color)
	m.set_shader_parameter("tag", main.licht_hell)
	m.set_shader_parameter("dunst", 0.12)
	m.set_shader_parameter("wolken", 0.0)
	m.set_shader_parameter("fuss", 0.75)
	n.scale = Vector3.ONE * 0.72
	n.position.y = -4.0
	n.rotation.y = main.specials[0].node.global_rotation.y
	main.draussen.wald.ferne.film = true
	return n


# ================================================================ Opa

func _opa_da(p: Vector3, ry: float) -> void:
	if opa.is_empty():
		var n := Node3D.new()
		n.name = "OpaLaeuft"
		main.add_child(n)
		opa = {"n": n}
		for t in [["", "OpaRumpf"], ["kopf", "OpaKopf"], ["arm_l", "OpaArmL"], ["arm_r", "OpaArmR"], ["bein_l", "OpaBeinL"], ["bein_r", "OpaBeinR"]]:
			opa[t[0]] = Figuren._teil(main, n, GLB, t[1])
		opa["hand"] = Vector3(0, -0.52, 0)
		var a := MeshInstance3D.new()
		a.mesh = main.glb_mesh(GLB, "OpasAxt")
		Figuren.in_hand(opa, "arm_r", a, Vector3(0, 0, -0.03))
		opa["axt"] = a
	opa.n.position = p
	opa.n.rotation.y = ry
	opa.n.visible = true
	opa.axt.visible = true
	_opa_hand("arm_r")
	if main.geschichten.opa:  # am Feuer sitzt er so lange nicht
		main.geschichten.opa.visible = false


func _opa_weg() -> void:
	if not opa.is_empty():
		opa.n.visible = false
	if main.geschichten.opa:
		main.geschichten.opa.visible = true


## In welcher Hand er die Axt trägt
func _opa_hand(arm: String) -> void:
	opa["gib"] = arm
	opa["frei"] = "arm_l" if arm == "arm_r" else "arm_r"
	(opa.axt as Node3D).reparent(opa[arm], false)


## griff = so viel weiter oben fasst er den Stiel an. Vorgestreckt zeigt die Axt nach vorn, sonst steht sie genau vor seinem Gesicht
func _opa_arm(arm: float, axt: float, griff := 0.0) -> void:
	(opa[opa.gib] as Node3D).rotation.x = arm
	var a: Node3D = opa.axt
	a.rotation.x = axt
	a.position = opa.hand + Vector3(0, 0, -0.03) - a.basis.y * griff


var opa_zu := []  # Host: zu diesen Spielern ist Opa gerade unterwegs


## Host (beute.on_fell): dein erster dicker Baum liegt. Opa bringt seine Axt.
func dick(sender: int, idx: int) -> void:
	if main.t_size[idx] != 2:
		return
	var d: Dictionary = main.beute.daten(main._pname(sender))
	if d.get("opa", false) or sender in opa_zu:
		return
	opa_zu.append(sender)  # gemerkt wird erst die Übergabe: geht das Spiel vorher zu, kommt er beim nächsten dicken Baum
	if main.prog.has("anfang"):
		main.prog.anfang["offen"] = false
	var warte := maxf(main.funktionen.mieter.OPA_WARTET if main.funktionen.mieter.waldszene(sender) else BRUMM, (opa_frei - Time.get_ticks_msec()) / 1000.0)  # zwei dicke Bäume zugleich: einer nach dem anderen
	opa_frei = Time.get_ticks_msec() + int((warte + OPA_WEG + 1.0) * 1000.0)
	await get_tree().create_timer(warte).timeout
	if not main.in_game:
		opa_zu.erase(sender)
		return
	opa_kommt.rpc(sender, main.tree_pos(idx))
	await get_tree().create_timer(GABE).timeout
	opa_zu.erase(sender)
	if not main.in_game or main._player(sender) == null:  # inzwischen gegangen: beim nächsten dicken Baum
		return
	d["opa"] = true
	main.beute.opas_axt(sender)


## Alle sehen Opa, nur der Beschenkte bekommt die Kamera dazu
@rpc("authority", "call_local", "reliable")
func opa_kommt(peer: int, stumpf: Vector3) -> void:
	var pl = main._player(peer)
	if headless or pl == null:
		return
	var ich: bool = pl == main.local_player
	var von := _opa_start(pl, stumpf)
	gang = {"t": 0.0, "peer": peer, "von": von, "wort": 0, "film": false}
	_opa_da(von, 0.0)
	if not ich:
		return
	main.play_sfx("tuer", von, -8.0, 1.0)
	var zu: Vector3 = main._flat(von - pl.global_position).normalized()
	var mitte: Vector3 = pl.global_position + zu * 0.8 + Vector3(0, 1.15, 0)
	var ort := _seite(mitte, zu)
	if ort == Vector3.INF or not main.film.kann():
		return
	gang.film = true
	if (ort - mitte).dot(-zu.cross(Vector3.UP)) < 0.0:
		_opa_hand("arm_l")  # die Hand auf der Kamera-Seite, sonst verdeckt er die Axt
	_busch_weg(mitte, 2.4)
	_busch_weg(mitte.lerp(ort, 0.7), 2.0)
	pl.yaw = atan2(-zu.x, -zu.z)
	pl.model.visible = true
	main.film.szene(7.6, func(t: float) -> Array:
		var auf: Vector3 = (opa.n as Node3D).global_position + Vector3(0, 1.3, 0)
		return [ort.lerp(mitte + (ort - mitte) * 0.8, smoothstep(2.5, 7.0, t)), auf.lerp(mitte, smoothstep(1.5, 4.0, t))],
		"OPAS AXT", "Schwer, schartig und uralt. Jetzt gehört sie dir.", 5.7, func(_t: float) -> void: pass, func() -> void:
			gang.film = false
			if pl == main.local_player and is_instance_valid(pl):
				pl.model.visible = not pl.first_person
				pl.emote_kind = "jubel"
				pl.emote_t = 1.6)


## Längste freie Gerade zum Spieler, am liebsten dort, wo er hinschaut (aber nicht über den gefallenen Stamm)
func _opa_start(pl: Node3D, stumpf: Vector3) -> Vector3:
	var p: Vector3 = main._flat(pl.global_position)
	var sicht := Vector3(-sin(pl.yaw), 0, -cos(pl.yaw))
	var fall: Vector3 = (main._flat(stumpf) - p).normalized()
	var best := p - sicht * 3.0
	var bs := -1e9
	for w in 24:
		var d := Vector3(sin(w * TAU / 24.0), 0, cos(w * TAU / 24.0))
		if d.dot(fall) > 0.85:
			continue
		var weit := 0.0
		while weit < 10.0 and not main._tree_near(p + d * (weit + 1.0), 0.5):
			weit += 1.0
		var s := weit + d.dot(sicht) * 2.0
		if s > bs and weit >= 2.0:
			bs = s
			best = p + d * weit
	best.y = main._ground_y(best, pl.global_position.y)
	return best


## Kamera-Platz neben den beiden: der mit den wenigsten Bäumen dazwischen
func _seite(mitte: Vector3, zu: Vector3) -> Vector3:
	var raum: PhysicsDirectSpaceState3D = main.get_viewport().world_3d.direct_space_state
	var best := Vector3.INF
	var bs := 1e9
	for ab in [4.6, 3.8, 3.0]:
		for k in 24:
			var w := k * TAU / 24.0
			if absf(sin(w)) < 0.5:  # nicht genau vor oder hinter ihnen
				continue
			var o := mitte + zu.rotated(Vector3.UP, w) * float(ab) + Vector3(0, 0.55, 0)
			if main._tree_near(o, 0.7) or _laterne(o, mitte, 0.9):
				continue
			var s := 0.0 if absf(w - PI) > 1.6 else 0.3  # lieber von der Seite, wo Opa herkommt
			for ziel in [mitte, mitte + zu * 1.2, mitte - zu * 1.0]:
				for f in [0.2, 0.4, 0.6, 0.8]:
					if main._tree_near(o.lerp(ziel, f), 0.15):
						s += 1.0
					elif main._tree_near(o.lerp(ziel, f), 0.45):  # verdeckt eine Schulter
						s += 0.5
			if s < bs and raum.intersect_ray(PhysicsRayQueryParameters3D.create(o, mitte + (o - mitte) * 0.25, 1)).is_empty():
				bs = s
				best = o
	return best if bs < 4.0 else Vector3.INF


func _opa_tick(delta: float) -> void:
	gang.t += delta
	var t: float = gang.t
	var pl = main._player(gang.peer)
	if pl == null or t > OPA_WEG:
		gang = {}
		_opa_weg()
		return
	var n: Node3D = opa.n
	var von: Vector3 = gang.von
	var zu: Vector3 = main._flat(von - pl.global_position)
	var da: Vector3 = pl.global_position + zu.normalized() * 1.45
	var f := clampf(t / 3.8, 0.0, 1.0) if t < 6.4 else 1.0 - clampf((t - 6.6) / 4.2, 0.0, 1.0)
	var ziel := von.lerp(da, f)
	var lauf: bool = main._flat(ziel - n.position).length() / maxf(delta, 0.001) > 0.3
	n.position = ziel
	var blick := zu if t < 6.4 else -zu
	n.rotation.y = lerp_angle(n.rotation.y, atan2(blick.x, blick.z), minf(1.0, delta * 9.0))
	var s := sin(t * 7.5) * 0.55 if lauf else 0.0
	(opa.bein_l as Node3D).rotation.x = s
	(opa.bein_r as Node3D).rotation.x = -s
	(opa[opa.frei] as Node3D).rotation.x = -s * 0.7
	n.position.y += absf(s) * 0.06
	var geben := smoothstep(3.7, 4.4, t)
	(opa.kopf as Node3D).rotation.x = -0.12 + 0.1 * sin(t * 9.0) * float(t < 1.6)
	if t < GABE:
		_opa_arm(lerpf(0.5, 1.5, geben) + s * 0.2 * (1.0 - geben), lerpf(-0.5, -0.4, geben), 0.42 * geben)
	else:
		if (opa.axt as Node3D).visible:
			opa.axt.visible = false
			main.play_sfx("klack", n.position, 0.0, 0.7)
			main.chips(n.position + zu.normalized() * -0.7 + Vector3(0, 1.1, 0), Color(1.0, 0.8, 0.35), 14)
			if pl == main.local_player:
				main.play_sfx("fanfare", null, -4.0)
				if not gang.film:
					main.show_banner("OPAS AXT", "Schwer, schartig und uralt. Jetzt gehört sie dir.")
		(opa[opa.gib] as Node3D).rotation.x = lerpf((opa[opa.gib] as Node3D).rotation.x, 2.6 + sin(t * 10.0) * 0.3 if t < 7.4 and t > 6.4 else -s * 0.7, minf(1.0, delta * 8.0))
	if t > 6.5 and pl == main.local_player and not gang.get("bild", false):
		gang["bild"] = true
		var k := preload("res://opaknips.gd").new()
		k.main = main
		add_child(k)
		k.los((opa.kopf as Node3D).global_position + zu.normalized() * -0.45 + Vector3(0, 0.1, 0), pl.global_position + Vector3(0, 1.2, 0))
	if gang.wort < OPA_SZENE.size() and t > OPA_SZENE[gang.wort][0]:
		var w: String = OPA_SZENE[gang.wort][1]
		gang.wort += 1
		if gang.film:
			main.film.sagen("Opa: " + tr(w))
		else:
			main.float_text(n.position + Vector3(0, 2.5, 0), w, Color(1.0, 0.93, 0.72), 60)


# ================================================================ Camp am Anfang: Zelt und Baumeister

func _lager() -> void:
	var da: bool = not headless and not main.baustellen.steht("erfinder")
	if da and lager == null:
		lager = Node3D.new()
		lager.name = "AnfangsLager"
		main.add_child(lager)
		lager.global_position = main._flat(main.FIRE_POS)
		var zelt := MeshInstance3D.new()
		zelt.mesh = main.glb_mesh("res://models/draussen.glb", "PostenZelt")
		zelt.position = ZELT_ORT
		zelt.rotation.y = atan2(ZELT_ORT.x, ZELT_ORT.z)  # Eingang zum Feuer
		lager.add_child(zelt)
		var s := {"n": lager, "leute": []}
		main.baustellen._arbeiter(s, "holz", MEISTER_ORT, atan2(MEISTER_ORT.x, MEISTER_ORT.z), 3)
		meister = s.leute[0]
	elif not da and lager:
		lager.queue_free()
		lager = null
		meister = {}
	if lager:
		meister.n.visible = main.baustellen.offen().is_empty()


# ================================================================ Die erste Kettensäge

## true = die große Szene läuft (sonst zeigt saegebau.gd sein Schild)
func saege(bank: Node3D) -> bool:
	if bank == null or not main.film.kann():
		return false
	var lp = main.local_player
	var platz := func(x: float, y: float, z: float) -> Vector3: return bank.global_transform * Vector3(x, y, z)
	var fp: Vector3 = platz.call(0.0, 0.0, -3.0)
	fp.y = main._ground_y(fp, 0.0) + 0.05
	lp.global_position = fp
	lp.velocity = Vector3.ZERO
	var vorn: Vector3 = -bank.global_basis.z
	lp.yaw = atan2(-vorn.x, -vorn.z)
	lp.model.visible = true
	# ein dicker Stamm auf zwei Klötzen, vor der Figur
	var requisit := Node3D.new()
	main.add_child(requisit)
	requisit.global_transform = bank.global_transform * Transform3D(Basis(), Vector3(0, 0, -4.35))
	var haelften := []
	for sx in [-1.0, 1.0]:
		var h := _stamm(requisit, Vector3(sx * 0.95, 1.15, 0), Vector3(2.0, 1.19, 2.0))
		haelften.append(h)
		_stamm(requisit, Vector3(sx * 1.35, 0.32, 0), Vector3(1.4, 0.7, 1.4)).rotation = Vector3(PI / 2, 0, 0)
	var spaene: CPUParticles3D = main._fire_emitter(Color(0.95, 0.78, 0.42, 0.95), 60, 0.8, 0.09, 4.5, 38.0)
	requisit.add_child(spaene)
	spaene.position = Vector3(0, 1.1, 0.3)
	spaene.emitting = false
	var merk := {"n": 0}
	var hin := func(t: float) -> Array:
		if t < 3.0:  # die Säge zittert auf der Bank
			var z := Vector3(sin(t * 53.0), cos(t * 61.0), 0) * 0.012
			return [platz.call(1.5 - t * 0.15, 1.75, -2.1) + z, platz.call(0.0, 1.15, 0.0) + z]
		if t < 6.0:  # du hältst sie hoch, die Kamera schaut von unten
			var w := (t - 4.5) * 0.35
			return [fp + vorn.rotated(Vector3.UP, w) * lerpf(3.0, 3.7, (t - 3.0) / 3.0) + Vector3(0, 0.5, 0), fp + Vector3(0, 1.75, 0)]
		var k := smoothstep(6.0, 13.5, t)
		return [fp + vorn.rotated(Vector3.UP, lerpf(0.75, 0.45, k)) * lerpf(4.9, 6.2, k) + Vector3(0, lerpf(2.9, 2.7, k), 0), fp + vorn * 0.8 + Vector3(0, 1.05, 0)]
	var tick := func(t: float) -> void:
		requisit.visible = t > 6.0
		if merk.n == 0 and t > 3.0:
			merk.n = 1
			lp.emote_kind = "jubel"
			lp.emote_t = 2.9
			main.play_sfx("saege_heult", fp, 4.0, 1.1)
			main._shake_near(fp, 0.4, 20.0)
		elif merk.n == 1 and t > 6.0:
			merk.n = 2
			saegt = true
			spaene.emitting = true
			main.play_sfx("saege_heult", fp, 4.0, 0.9)
		elif merk.n == 2 and t > 9.2:
			merk.n = 3
			saegt = false
			spaene.emitting = false
			main.play_sfx("fall", fp, 4.0, 0.7)
			main._shake_near(fp, 0.7, 25.0)
			main.chips(requisit.global_position + Vector3(0, 0.9, 0), Color(0.95, 0.78, 0.42), 40)
			for i in 2:
				var tw := (haelften[i] as Node3D).create_tween().set_parallel(true)
				var sx := -1.0 if i == 0 else 1.0
				tw.tween_property(haelften[i], "position", Vector3(sx * 1.05, 0.5, -0.95), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				tw.tween_property(haelften[i], "rotation:y", sx * 0.45, 0.45)
		elif merk.n == 3 and t > 10.2:
			merk.n = 4
			main.play_sfx("fanfare", null)
			main.confetti_at(fp + Vector3(0, 3.0, 0))
			lp.emote_kind = "jubel"
			lp.emote_t = 3.0
	main.film.szene(13.5, hin, "DIE KETTENSÄGE LÄUFT!", "Selbst gebaut. Ab jetzt wird gesägt statt gehackt.", 10.4, tick, func() -> void:
		saegt = false
		requisit.queue_free()
		if is_instance_valid(lp):
			lp.model.visible = not lp.first_person)
	return true


func _stamm(n: Node3D, p: Vector3, gr: Vector3) -> MeshInstance3D:
	var l := MeshInstance3D.new()
	l.mesh = main.log_mesh
	l.material_override = main.log_mat
	l.position = p
	l.rotation.z = PI / 2
	l.scale = gr
	n.add_child(l)
	return l


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	var i := erster_baum()
	if i < 0 or main.t_size[i] != 1 or main._tree_near(_vor(i, 1.7), 0.4):
		f.append("anfang: erster Baum %d" % i)
	else:
		var alt := baum
		var p: Vector3 = main.local_player.global_position
		baum = i
		_hinstellen()
		var lp = main.local_player
		var zum: Vector3 = main._flat(main.tree_pos(i) - lp.global_position)
		if zum.length() > main.tree_r(i) + 2.5 or zum.normalized().dot(Vector3(-sin(lp.yaw), 0, -cos(lp.yaw))) < 0.8:
			f.append("anfang: schaut nicht auf den Baum")
		# zwei am selben Baum: nur der mit der größeren Nummer geht woanders hin
		var q: Node3D = main._spawn_player(2)
		q.global_position = _vor(i, 1.7)
		_ausweichen(1)
		var bleibt := baum == i
		_ausweichen(3)
		if not bleibt or baum == i or _vor(baum, 1.7).distance_to(_vor(i, 1.7)) < 6.0:
			f.append("anfang: zwei am selben Baum %s %d %d" % [bleibt, i, baum])
		q.free()
		lp.global_position = p
		baum = alt
	f.append_array(_affe_test())
	for z in _zeilen().size():
		if _auswahl(z).size() < 2 or _jetzt(z) >= _auswahl(z).size():
			f.append("anfang: Auswahl %d" % z)
	var pn: String = main._pname(main._my_id())
	main.beute.opas_axt(main._my_id())
	var o: Dictionary = main.beute.aexte_von(pn)[-1]
	if int(o.m) != main.beute.OPA_M or main.beute.name_von(o) != "Opas Axt" or main.beute.wert(o) <= 0.0:
		f.append("anfang: Opas Axt")
	main.beute.req_zerlegen(int(o.id))
	if main.beute.finde(pn, int(o.id)).is_empty():
		f.append("anfang: Opas Axt zerlegt")
	return f


## Der erste Affe kommt genau einmal, und nur wenn man Holz trägt
func _affe_test() -> Array:
	var lp = main.local_player
	var me: int = main._my_id()
	var alt := [main.prog.get("anfang"), main.unlocked_zone, int(main.cfg.tut), lp.global_position, main.day_time, main.monkeys.map(func(m): return [m.state, m.pos, m.hold, m.victim]), main.carry.get(me, 0), main.prog.get("spielzeit", 0.0)]
	main.prog["spielzeit"] = 60.0
	main.prog["anfang"] = {"da": [], "offen": true}
	main.unlocked_zone = 1
	main.tutor.setze(999)
	main.day_time = 0.4
	lp.global_position = main._polar(1, 1.0, 0.5)
	for m in main.monkeys:
		m.merge({"state": "wander", "hold": false}, true)
	var jagt := func() -> int: return main.monkeys.filter(func(m): return m.state == "chase").size()
	affe_t = 0.0
	main.carry[me] = 0
	_erster_affe()
	main.carry[me] = 3
	_erster_affe()  # Runde 201: die ersten zehn Minuten bleibt er weg, der Goldbaum auch
	var gold: float = main.gold_acc
	main._specials_tick(0.01)
	var gold_ruht: bool = main.gold_acc == gold
	main.prog["spielzeit"] = main.ANFANGS_RUHE
	main.carry[me] = 0
	_erster_affe()
	var ohne: int = jagt.call()
	main.carry[me] = 3
	_erster_affe()
	var mit: int = jagt.call()
	main.monkeys[0].hold = true
	_erster_affe()
	main.monkeys[0].merge({"hold": false, "state": "wander"}, true)
	affe_t = 0.0
	_erster_affe()
	var f := [] if gold_ruht and [ohne, mit, jagt.call()] == [0, 1, 0] else ["anfang: erster Affe %s, Goldbaum ruht %s" % [[ohne, mit, jagt.call()], gold_ruht]]
	if alt[0] == null:
		main.prog.erase("anfang")
	else:
		main.prog["anfang"] = alt[0]
	main.unlocked_zone = alt[1]
	main.cfg.tut = alt[2]
	lp.global_position = alt[3]
	main.day_time = alt[4]
	for i in main.monkeys.size():
		var a: Array = alt[5][i]
		main.monkeys[i].merge({"state": a[0], "pos": a[1], "hold": a[2], "victim": a[3]}, true)
	main.carry[me] = alt[6]
	main.prog["spielzeit"] = alt[7]
	affe_t = AFFE_AB
	return f


## Kontrollbilder (--camp0 --anfangbild): Figur, Szene, erster Blick, Opa bringt die Axt, Zelt, Kettensäge
func posen(sp: Array) -> void:
	main.baustellen.alle = false
	var warte := func(t: float) -> void: await get_tree().create_timer(t).timeout
	var film_bei := func(zt: float) -> void:  # Film auf die Sekunde stellen, egal wie langsam die Bilder kommen
		main.film.set_process(true)
		while main.film.an and main.film.t < zt - 0.3:
			main.film._process(0.1)
		await get_tree().process_frame
		main.film.set_process(false)
	sp.append(["anfang_figur", func():
		neu = true
		while phase != "figur":
			await get_tree().process_frame
		await warte.call(1.0)])
	sp.append(["anfang_figur2", func():
		_waehle(0, 9)
		_waehle(1, 1)
		_waehle(3, 2)
		await warte.call(1.5)])
	for zt in [3.0, 5.5, 8.0, 12.8, 17.0]:
		sp.append(["anfang_film_%02d" % int(zt), func():
			if phase == "figur":
				_figur_zu()
			await film_bei.call(zt)])
	sp.append(["anfang_blick", func():
		if phase == "figur":
			_figur_zu()
			await warte.call(1.0)
		main.film.set_process(true)
		main.film.beenden()
		await warte.call(3.0)])
	sp.append(["anfang_zelt", func():
		main._pose(main.FIRE_POS + Vector3(-9.5, 0.3, 0.5), main.FIRE_POS + Vector3(-6.0, 0, -6.5), -0.02)
		await warte.call(2.0)])
	for zt in [2.5, 4.9, 6.9]:
		sp.append(["anfang_opa_%02d" % int(zt * 10), func():
			if gang.is_empty():
				if main.local_player.first_person:
					main.local_player.toggle_view()
				_hinstellen()
				await warte.call(1.0)
				opa_kommt(main._my_id(), main.tree_pos(baum))
			while gang.t < zt - 0.2:
				_opa_tick(0.1)
				if main.film.an:
					main.film._process(0.1)
			set_process(false)
			main.film.set_process(false)
			await get_tree().process_frame])
	sp.append(["anfang_foto", func():
		main.film.set_process(true)
		main.film.beenden()
		await warte.call(1.0)
		main.funktionen.fotos.album_oeffnen()
		main.funktionen.natur.buch.blaettern(1)
		await warte.call(2.0)])
	sp.append(["anfang_axt", func():
		set_process(true)
		main.film.set_process(true)
		main.film.beenden()
		main.beute.opas_axt(main._my_id())
		await warte.call(2.0)
		main._pose(main.FIRE_POS + Vector3(9.0, 0.3, 6.0), main.FIRE_POS + Vector3(20.0, 1.0, 9.0), -0.02)
		await warte.call(6.0)])
	for zt in [1.5, 4.5, 8.0, 11.5]:
		sp.append(["anfang_saege_%03d" % int(zt * 10), func():
			main.film.set_process(true)
			if not main.film.an:
				if main.local_player.first_person:
					main.local_player.toggle_view()
				main.tool_level = main.sbau.STUFE
				main.prog.gebaut["werkstatt"] = true
				await warte.call(1.5)
				main.sbau.zug_fx(3, true, main._my_id())
				await warte.call(0.6)
			while main.film.an and main.film.t < zt - 0.3:
				main.film._process(0.1)
			await get_tree().process_frame
			main.film.set_process(false)])
