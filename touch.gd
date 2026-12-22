extends Control
## Handy-Steuerung (Update 151, Adrian: "Mach das Spiel komplett Handy kompatibel ... das man wechseln kann zwischen so oben und normal").
## Links entsteht der Joystick, wo der Daumen hinkommt. Rechts wischen dreht den Blick, die Knöpfe zeigt die Lage (Spiel, Bauen, Foto, Fenster).
## Jeder Knopf schickt dieselbe Aktion, Taste oder Maustaste wie am PC, deshalb funktioniert alles Neue ohne eigenen Handy-Code.
## Jeder Finger zählt einzeln: laufen, umschauen und hacken gehen gleichzeitig.

const GERAET := 77          # Kennung unserer eigenen Maus-Ereignisse
const TIPP := 78            # Tippen des zweiten Fingers auf die Anzeige: kein Knopf, darf nicht bauen oder knipsen
const JOY_R := 82.0
const RENNEN := 1.3         # so weit über den Rand gezogen (mal JOY_R) heißt rennen
const WISCH := 1.7          # Blick-Tempo gegenüber der Maus
const NEBEN := Vector2(-9, -9)  # Klick ohne Ort: trifft keinen Knopf der Anzeige
const HOLZ := Color(0.24, 0.15, 0.07, 0.62)
const RAND := Color(0.86, 0.64, 0.3, 0.9)
const AN := Color(1.0, 0.78, 0.25, 0.92)
const REIHE := 88.0          # Abstand der Knöpfe oben rechts
const KACHEL := Vector2(168, 136)
const HILFE := [["Links ziehen", "laufen, ganz weit ziehen heißt rennen"], ["Rechts wischen", "umschauen"], ["Axt", "halten und hacken, dabei wischen dreht den Blick"], ["Benutzen", "reden, kaufen, aufheben"],
	["Von oben", "wechselt zwischen normaler Ansicht und der von oben"], ["Tafel", "Helfer, Preise, Kurier und Heimweg"], ["Mehr", "Rucksack, Bauen, Kamera, Werte und alles andere"], ["Leiste", "antippen nimmt es in die Hand, noch mal antippen benutzt es"]]
const TIPPS := ["Tipp: Oben rechts wechselst du mit [Von oben] und [Normal] die Ansicht. Von oben hackt deine Axt von allein, sobald du vor einem Baum stehst.",
	"Tipp: Halt den Axt-Knopf und wisch dabei mit demselben Finger: So hackst du und schaust dich gleichzeitig um.",
	"Tipp: Zieh den Joystick weit über den Rand, dann rennst du.",
	"Tipp: Unter [Mehr] liegen Rucksack, Bauen, Kamera, Werte, Team und alles, was am PC eine eigene Taste hat.",
	"Tipp: Am Handy arbeiten deine Helfer auch weiter, wenn das Spiel zu ist (halbe Rate)."]
const LAUFEN := ["move_left", "move_right", "move_forward", "move_back"]

var main: Node
var finger := {}            # Finger -> {"art": "joy"|"knopf"|"blick", "b": Knopf}
var knoepfe: Array = []     # was gerade zu sehen ist
var gehalten := {}          # Knöpfe, die an bleiben (Schleichen, Lupe, Namen)
var mehr := false           # das Feld mit allen übrigen Knöpfen ist offen
var letzte_lage := ""
var maus_weg := false       # die nachgemachte Maus gehört zu einem unserer Finger
var joy := Vector2.ZERO
var joy_mitte := Vector2.ZERO
var joy_ort := Vector2.ZERO
var acc := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.connect(_malen)


# ================================================================ Lage und Knöpfe

func lage() -> String:
	var m = main
	if not m.in_game or m.local_player == null or (m.film and m.film.an):
		return ""
	if m.overlay_kind != "":
		return "karte" if m.karte and m.karte.offen else "fenster"
	if m.build_mode:
		return "bauen"
	if m.funktionen and m.funktionen.fotos.oben:
		return "foto"
	return "spiel" if m.local_player._playing() else "warten"


## Knopf: Ecke ("ru" rechts unten ...), Abstand von ihr, Radius, Aufschrift, Bild, was er tut (act, maus, taste, tu)
func _k(id: String, ecke: String, ort: Vector2, r: float, text: String, bild: String, was: Dictionary) -> Dictionary:
	var ab := Vector2(size.x if ecke[0] == "r" else (size.x * 0.5 if ecke[0] == "m" else 0.0), size.y if ecke[1] == "u" else 0.0)
	var b := {"id": id, "p": ab + ort, "r": r, "text": text, "bild": bild}
	b.merge(was)
	return b


func _liste(wo: String) -> Array:
	match wo:
		"spiel":
			return _spiel()
		"bauen":
			return _bauen()
		"foto":
			return _foto()
		"karte":
			return [_zurueck(), _k("plus", "ru", Vector2(-76, -290), 44, "+", "", {"maus": MOUSE_BUTTON_WHEEL_UP, "mitte": true}),
				_k("minus", "ru", Vector2(-76, -184), 44, "-", "", {"maus": MOUSE_BUTTON_WHEEL_DOWN, "mitte": true}),
				_k("zumir", "ru", Vector2(-76, -74), 44, "Zu mir", "u_ziel", {"taste": KEY_SPACE})]
		"fenster":
			return [_zurueck()]
		"warten":
			var l := [_zurueck()]
			if main.finale.flug_t >= 0.0 or (main.freunde and main.freunde.spec_pid != 0):
				l = [_k("weiter", "ru", Vector2(-80, -80), 48, "Weiter", "kn_fertig", {"taste": KEY_SPACE})]
			return l
	return []


func _zurueck() -> Dictionary:
	return _k("zurueck", "lo", Vector2(58, 56), 42, "Zurück", "kn_zurueck", {"taste": KEY_ESCAPE})


func _axt(text: String, bild: String, was: Dictionary) -> Dictionary:
	was["blick"] = true
	return _k("axt", "ru", Vector2(-108, -118), 62, text, bild, was)


func _oben(platz: int) -> Vector2:
	return Vector2(-50 - platz * REIHE, 46)


func _spiel() -> Array:
	var m = main
	var oben: bool = m.local_player.mob
	var w: int = m.hotbar.wahl
	var kn_mehr := _k("mehr", "ro", _oben(1), 36, "Mehr", "kn_mehr", {"tu": func(): mehr = not mehr, "hell": mehr})
	if mehr:
		return _mehr() + [kn_mehr]
	var l := [_axt("Axt" if w == 0 else ("Waffe" if w == 1 else "Benutzen"), ("tool%d" % m.tool_m(m.tool_tier())) if w == 0 else ("wurfbeil" if w == 1 else "item_" + m.hotbar.item_dran()), {"act": "chop", "maus": MOUSE_BUTTON_LEFT}),
		_k("springen", "ru", Vector2(-240, -62), 42, "Springen", "kn_springen", {"act": "jump"}),
		_k("benutzen", "ru", Vector2(-248, -176), 48, "Benutzen", "kn_benutzen", {"act": "interact", "hell": not m.interact.ziel.is_empty()}),
		_k("schleichen", "lu", Vector2(306, -234), 38, "Schleichen", "kn_schleichen", {"act": "schleichen", "bleibt": true}),
		_k("menue", "ro", _oben(0), 36, "Menü", "f_zahnrad", {"taste": KEY_ESCAPE}), kn_mehr,
		_k("tafel", "ro", _oben(2), 36, "Tafel", "ht_tafel", {"act": "holztafel"}),
		_k("karte", "ro", _oben(3), 36, "Karte", "ht_karte", {"act": "weltkarte"}),
		_k("sicht", "ro", _oben(4), 36, "Normal" if oben else "Von oben", "t_krit" if oben else "pc_ausguck", {"tu": func(): main.sicht_oben(not main.cfg.oben)})]
	if m.hotbar.hat_waffe() or (m.bauwerk and m.bauwerk.park.schnitzt):
		l.append(_k("waffe", "ru", Vector2(-180, -284), 40, "Waffe", "wurfbeil", {"act": "shoot", "maus": MOUSE_BUTTON_RIGHT, "blick": true}))
	if int(m.carry.get(m._my_id(), 0)) > 0:
		l.append(_k("stamm", "ru", Vector2(-64, -250), 38, "Stamm", "st_holzlager", {"act": "stamm"}))
	if not m.aim_info.is_empty() and not m.prog.get("hw", []).is_empty():
		l.append(_k("helfer", "ru", Vector2(-76, -350), 38, "Helfer", "helfer0", {"act": "ping"}))
	if m.unlocked_zone >= 2:
		l.append(_k("axtwurf", "ru", Vector2(-352, -152), 38, "Axtwurf", "ab_abprall", {"act": "werfen"}))
	if m.has_gear("haken"):
		l.append(_k("haken", "ru", Vector2(-342, -54), 36, "Haken", "st_haken", {"act": "haken"}))
	if m.umzug and m.umzug.ziel != "":
		l.append(_k("umziehen", "ru", Vector2(-290, -300), 38, "Umziehen", "kn_umziehen", {"act": "umzug"}))
	if m.funktionen and m.funktionen.gitarre.frei:
		var i := 0
		for a in ["C", "G", "Am", "F", "Dm", "Em"]:
			l.append(_k("akkord%d" % i, "mu", Vector2(-225 + i * 90, -240), 38, a, "", {"act": "item%d" % (i + 1)}))
			i += 1
	return l


## Alles, was man seltener braucht, als große Kacheln auf einem Brett in der Mitte
func _mehr() -> Array:
	var m = main
	var k := [["Rucksack", "f_rucksack", {"act": "inventory"}], ["Bauen", "hammer", {"act": "build"}], ["Kamera", "ht_foto", {"act": "photo"}],
		["Ansicht", "t_krit", {"act": "view"}], ["Lupe", "kn_lupe", {"act": "lupe", "bleibt": true}], ["Namen", "f_sprechen", {"act": "namen", "bleibt": true}],
		["Werte", "f_stern", {"act": "werte"}], ["Aufgaben", "auftrag", {"act": "aufgaben"}], ["Team", "helfer0", {"act": "team"}],
		["Tagebuch", "f_buch", {"act": "tagebuch"}], ["Juwelen", "item_juwel", {"act": "juwelen"}]]
	if m.has_gear("kapi"):
		k.append(["Reiten", "st_kapi", {"act": "mount"}])
	if m.affen and m.affen.REIHE.any(func(t): return m.affen.hat(t)):
		k.append(["Affen-Sache", "af_topf", {"taste": KEY_N}])
	if multiplayer.is_server():
		k.append(["Speichern", "f_wappen", {"act": "save"}])
		k.append(["Code", "f_brief", {"act": "copy_ip"}])
	if m.tutor and not m.tutor.fertig():
		k.append(["Überspringen", "fee", {"act": "tut_skip"}])
	var l := []
	var spalten := 6
	var brett := _mehr_brett(k.size())
	for i in k.size():
		var b := {"id": "m_" + str(k[i][0]), "p": brett.position + Vector2(30, 30) + KACHEL * (Vector2(i % spalten, i / spalten) + Vector2(0.5, 0.5)), "kachel": KACHEL - Vector2(12, 12), "r": 0.0, "text": k[i][0], "bild": k[i][1], "zu": true}
		b.merge(k[i][2])
		l.append(b)
	return l


func _mehr_brett(n: int) -> Rect2:
	var gr := KACHEL * Vector2(6, ceili(n / 6.0)) + Vector2(60, 60)
	return Rect2(Vector2((size.x - gr.x) * 0.5, 100.0 + (size.y - 100.0 - gr.y) * 0.5), gr)


func _bauen() -> Array:
	var zieht: bool = main.moving_station != ""
	var l := [_axt("Abstellen" if zieht else "Bauen", "hammer", {"maus": MOUSE_BUTTON_LEFT}),
		_k("weg", "ru", Vector2(-248, -176), 44, "Abbrechen" if zieht else "Abreißen", "kn_weg", {"maus": MOUSE_BUTTON_RIGHT}),
		_k("drehen", "ru", Vector2(-76, -250), 44, "Umdrehen", "kn_drehen", {"taste": KEY_R}),
		_k("springen", "ru", Vector2(-240, -62), 42, "Springen", "kn_springen", {"act": "jump"})]
	if not zieht:
		l.append_array([_k("vor", "mu", Vector2(-60, -58), 42, "◀", "", {"maus": MOUSE_BUTTON_WHEEL_UP}), _k("nach", "mu", Vector2(60, -58), 42, "▶", "", {"maus": MOUSE_BUTTON_WHEEL_DOWN}),
			_k("haus", "ru", Vector2(-190, -286), 42, "Umziehen", "kn_umziehen", {"taste": KEY_G}), _k("fertig", "ro", Vector2(-62, 56), 42, "Fertig", "kn_fertig", {"act": "build"})])
	return l


func _foto() -> Array:
	var f = main.funktionen.fotos
	var l := [_zurueck(), _axt("Klick!", "ht_foto", {"act": "photo"}), _k("modus", "ru", Vector2(-248, -72), 44, "Modus", "t_krit", {"taste": KEY_1}),
		_k("look", "ru", Vector2(-76, -250), 44, "Look", "f_karten", {"taste": KEY_R})]
	if f.modus == 1:
		l.append_array([_k("pose1", "ru", Vector2(-360, -190), 42, "◀ Pose", "", {"taste": KEY_Q}), _k("pose2", "ru", Vector2(-252, -190), 42, "Pose ▶", "", {"taste": KEY_E})])
	if f.modus > 0:
		l.append_array([_k("nah", "ru", Vector2(-76, -360), 42, "+", "", {"maus": MOUSE_BUTTON_WHEEL_UP}), _k("weit", "ru", Vector2(-180, -300), 42, "-", "", {"maus": MOUSE_BUTTON_WHEEL_DOWN})])
	return l


## Welche Anzeigen zu welcher Lage gehören: hinter Fenstern, Karte und Sucher stört alles andere, dort liegen auch die Knöpfe.
## Durchsichtig statt unsichtbar, weil andere Module .visible selbst schalten.
func _anzeigen(wo: String) -> void:
	var m = main
	if m.hud2 == null or m.hud2.root == null:
		return
	var spiel := wo in ["spiel", ""]
	var bauen := wo == "bauen"
	m.stats_panel.modulate.a = float(spiel or bauen)
	m.compass.modulate.a = float(spiel or bauen)
	m.info_label.modulate.a = 0.85 * float(spiel)
	m.hud2.quests.modulate.a = float(spiel)
	m.hud2.root.modulate.a = float(spiel or bauen)
	m.hotbar.bar.modulate.a = float(spiel)
	if m.faehig.bar:
		m.faehig.bar.modulate.a = float(spiel)
	var halb := minf(310.0 * clampf(float(m.cfg.get("kompass", 0.9)), 0.8, 2.0), size.x * 0.5 - 50.0 - 4.0 * REIHE - 60.0)  # neben der Knopf-Reihe
	if m.compass.offset_right != halb:
		m.compass.offset_left = -halb
		m.compass.offset_right = halb
	m.hotbar.anpassen()
	m.aim_label.offset_top = 70.0 if m.local_player and m.local_player.mob else 26.0  # von oben steht in der Mitte die Figur


# ================================================================ Finger

func _input(e: InputEvent) -> void:
	if eingabe(e):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if main == null:
		return
	var neu := lage()
	if neu != letzte_lage:
		letzte_lage = neu
		loslassen()
		acc = 0.0
	visible = neu != ""
	if not visible:
		return
	acc -= delta
	if acc <= 0.0:  # genügt achtmal pro Sekunde
		acc = 0.12
		_anzeigen(neu)
		knoepfe = _liste(neu)
		queue_redraw()


## Anruf, Zurück-Geste, andere App: das Loslassen kommt dann nie an
func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_FOCUS_OUT or was == NOTIFICATION_APPLICATION_PAUSED or was == NOTIFICATION_WM_GO_BACK_REQUEST:
		if main and is_inside_tree():
			loslassen()
			maus_weg = false


## Verbindung weg oder zurück ins Menü: sonst läuft die Figur im nächsten Spiel von allein los
func _exit_tree() -> void:
	for a in InputMap.get_actions():
		Input.action_release(a)


## Fenster geht auf, Film startet ...: nichts darf gedrückt hängen bleiben
func loslassen() -> void:
	for f in finger.values():
		if f.art == "knopf":
			_druck(f.b, false)
	finger.clear()
	for id in gehalten:
		_druck(gehalten[id], false)
	gehalten.clear()
	mehr = false
	_joy_setzen(Vector2.ZERO)


func _darf_laufen() -> bool:
	return letzte_lage in ["spiel", "bauen", "foto"]


func _knopf_bei(p: Vector2) -> Dictionary:
	for b in knoepfe:
		if b.has("kachel"):
			if Rect2(b.p - b.kachel * 0.5, b.kachel).has_point(p):
				return b
		elif b.p.distance_to(p) <= b.r + 8.0:
			return b
	return {}


func _joy_feld(p: Vector2) -> bool:
	return _darf_laufen() and p.x < size.x * 0.3 and p.y > size.y * 0.36


## true = gehört uns. Unsere Ebene liegt im Baum hinter dem Spiel, deshalb kommt jeder Finger zuerst hier an
func eingabe(e: InputEvent) -> bool:
	if not visible:
		return false
	if e is InputEventMouse and e.device == TIPP:
		return letzte_lage == "foto"
	if e is InputEventMouse and e.device != GERAET:
		if letzte_lage == "foto" or (e is InputEventMouseMotion and _darf_laufen()):
			return true  # beim Umschauen darf die nachgemachte Maus nicht auch noch drehen oder knipsen
		if e is InputEventMouseButton:
			if e.pressed:
				maus_weg = not _knopf_bei(e.position - position).is_empty() or _joy_feld(e.position - position)
				return maus_weg
			var war := maus_weg
			maus_weg = false
			return war
		return maus_weg
	if e is InputEventScreenTouch:
		return _an(e.index, e.position - position) if e.pressed else _aus(e.index)
	if e is InputEventScreenDrag and finger.has(e.index):
		var f: Dictionary = finger[e.index]
		if f.art == "joy":
			joy_ort = e.position - position
			_joy_setzen((e.position - joy_mitte) / JOY_R)
		elif f.art == "blick" or f.b.has("blick"):
			_blick(e.relative)
		return true
	return false


func _an(i: int, p: Vector2) -> bool:
	_aus(i)
	var b := _knopf_bei(p)
	if not b.is_empty():
		finger[i] = {"art": "knopf", "b": b}
		if b.has("bleibt"):
			finger.erase(i)
			if gehalten.has(b.id):
				_druck(gehalten[b.id], false)
				gehalten.erase(b.id)
			else:
				gehalten[b.id] = b
				_druck(b, true)
		else:
			_druck(b, true)
		if b.has("zu"):
			mehr = false
		acc = 0.0
		return true
	if mehr:
		mehr = false
		acc = 0.0
	if _joy_feld(p) and not finger.values().any(func(f): return f.art == "joy"):
		finger[i] = {"art": "joy"}
		joy_mitte = p
		joy_ort = p
		return true
	if i > 0:  # nur der erste Finger macht eine Maus nach: die anderen tippen die Anzeige selbst an
		for an in [true, false]:
			_maus.call_deferred(MOUSE_BUTTON_LEFT, an, p + position, TIPP)  # später: ein Ereignis im Ereignis gälte sonst als erledigt und der Finger dürfte nicht mehr umschauen
	return false


func _aus(i: int) -> bool:
	if not finger.has(i):
		return false
	var f: Dictionary = finger[i]
	finger.erase(i)
	if f.art == "knopf":
		_druck(f.b, false)
	elif f.art == "joy":
		_joy_setzen(Vector2.ZERO)
	return true


## Was kein Knopf und keine Anzeige wollte, dreht den Blick
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed and visible and _darf_laufen() and not finger.has(e.index):
		finger[e.index] = {"art": "blick"}


func _druck(b: Dictionary, an: bool) -> void:
	if b.has("tu"):
		if an:
			b.tu.call()
	if b.has("act"):
		var ev := InputEventAction.new()
		ev.action = b.act
		ev.pressed = an
		Input.parse_input_event(ev)
	if b.has("maus"):
		_maus(b.maus, an, size * 0.5 if b.has("mitte") else NEBEN)
	if b.has("taste"):
		var t := InputEventKey.new()
		t.physical_keycode = b.taste
		t.keycode = b.taste
		t.pressed = an
		Input.parse_input_event(t)


func _maus(knopf: int, an: bool, wo: Vector2, geraet := GERAET) -> void:
	var ev := InputEventMouseButton.new()
	ev.device = geraet
	ev.button_index = knopf
	ev.pressed = an
	ev.position = wo
	ev.global_position = wo
	get_viewport().push_input(ev, true)


func _blick(weg: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.device = GERAET
	ev.position = NEBEN
	ev.global_position = NEBEN
	ev.relative = weg * WISCH
	get_viewport().push_input(ev, true)


func _joy_setzen(v: Vector2) -> void:
	joy = v.limit_length(1.0)
	if joy.length() < 0.15:
		joy = Vector2.ZERO
	var staerke := [-joy.x, joy.x, -joy.y, joy.y]
	for i in 4:
		if staerke[i] > 0.0:
			Input.action_press(LAUFEN[i], staerke[i])
		else:
			Input.action_release(LAUFEN[i])
	if v.length() > RENNEN:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")
	queue_redraw()


# ================================================================ Malen

func _malen() -> void:
	if main == null or not visible:
		return
	if mehr:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.02, 0.55))
		draw_style_box(main.guistil.brett(), _mehr_brett(knoepfe.size() - 1))
	elif _darf_laufen():
		var tippt := finger.values().any(func(f): return f.art == "joy")
		var c := joy_mitte if tippt else Vector2(170, size.y - 160)
		draw_circle(c, JOY_R, HOLZ)
		draw_arc(c, JOY_R, 0, TAU, 40, RAND, 3.0, true)
		var k := c + (joy_ort - joy_mitte).limit_length(JOY_R) if tippt else c
		draw_circle(k, 36, AN if Input.is_action_pressed("sprint") else Color(0.95, 0.88, 0.72, 0.8))
	for b in knoepfe:
		var an: bool = gehalten.has(b.id) or b.get("hell", false) or finger.values().any(func(f): return f.art == "knopf" and f.b.id == b.id)
		if b.has("kachel"):
			draw_style_box(main.guistil.leiste_sb(an), Rect2(b.p - b.kachel * 0.5, b.kachel))
		else:
			draw_circle(b.p, b.r, HOLZ)
			draw_arc(b.p, b.r, 0, TAU, 40, AN if an else RAND, 5.0 if an else 3.0, true)
		_inhalt(b)


## Schildchen mit der Aufschrift: am Knopf unten auf dem Rand, auf der Kachel unten drin. Leer, wenn es keins gibt
func _schild(b: Dictionary) -> Dictionary:
	var t := tr(b.text)
	if t.length() <= 2:
		return {}
	var f: Font = main.font_bold
	var gr := 20 if b.has("kachel") else (18 if b.r >= 48 else 16)
	var platz: float = b.kachel.x - 12.0 if b.has("kachel") else b.r * 2.0 + 8.0
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	while w > platz - 8.0 and gr > 12:
		gr -= 1
		w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var h := gr + 6.0
	var y: float = b.p.y + (b.kachel.y * 0.5 - h * 0.5 - 8.0 if b.has("kachel") else (b.r - h * 0.5 + 4.0 if b.bild != "" else 0.0))
	return {"t": t, "gr": gr, "w": w, "r": Rect2(b.p.x - w * 0.5 - 6.0, y - h * 0.5, w + 12.0, h)}


func _inhalt(b: Dictionary) -> void:
	var f: Font = main.font_bold
	var bild: Texture2D = main.icon_tex(b.bild) if b.bild != "" else null
	if bild:
		var s: float = 84.0 if b.has("kachel") else b.r * 1.4
		var hoch: float = 14.0 if b.has("kachel") else b.r * 0.14
		draw_texture_rect(bild, Rect2(b.p - Vector2(s * 0.5, s * 0.5 + hoch), Vector2(s, s)), false)
	var sch := _schild(b)
	if sch.is_empty():  # ein, zwei Zeichen: groß in die Mitte
		var t := tr(b.text)
		var gr := int(b.r * 0.9)
		var p: Vector2 = b.p + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x * 0.5, gr * 0.36)
		draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 7, Color(0.08, 0.04, 0.02, 0.95))
		draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, Color(1, 0.96, 0.86))
		return
	if bild and not b.has("kachel"):
		draw_style_box(_brettchen(), sch.r)
	draw_string(f, Vector2(sch.r.position.x + 6.0, sch.r.get_center().y + sch.gr * 0.35), sch.t, HORIZONTAL_ALIGNMENT_LEFT, -1, sch.gr, Color(1, 0.96, 0.86))


var _sb: StyleBoxFlat
func _brettchen() -> StyleBoxFlat:
	if _sb == null:
		_sb = StyleBoxFlat.new()
		_sb.bg_color = Color(0.24, 0.14, 0.06, 0.95)
		_sb.border_color = Color(0.6, 0.42, 0.18)
		_sb.set_border_width_all(1)
		_sb.set_corner_radius_all(6)
	return _sb


# ================================================================ Prüfen

func _tipp(i: int, p: Vector2, an: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = an
	get_viewport().push_input(e, true)


func _wisch(i: int, p: Vector2, weg: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p + weg
	e.relative = weg
	get_viewport().push_input(e, true)


func _finde(id: String) -> Vector2:
	knoepfe = _liste(lage())
	for b in knoepfe:
		if b.id == id:
			return b.p
	return Vector2.INF


## Kontrollbilder (--mobile --handybild), deutsch; mit --englisch englisch
func posen() -> void:
	var m = main
	m.get_window().size = Vector2i(1200, 540)
	if not "--englisch" in OS.get_cmdline_user_args():  # die Test-Rechner sind englisch
		m.cfg.sprache = 0
		m.SPRACHE.setzen(0)
	var sp: Array = m.shot_posen
	var lp = m.local_player
	m.weapon_level = 3
	m.unlocked_zone = 6
	m.my_inv = {"kokos": 3, "melone": 1, "juwel": 2, "banane": 4}
	m.prog.rune = {m.RUNES.keys()[0]: 1}  # sonst bleibt das Juwelen-Bild zu
	var hin := func(ort: Vector3, yaw: float, oben: bool) -> void:
		mehr = false
		if m.build_mode:
			m.toggle_build()
		m.funktionen.fotos._hoch(false)
		m.open_overlay("")
		m.sicht_oben(oben)
		lp.position = ort
		lp.yaw = yaw
		lp.pitch = -0.12
	# am Baum: einer, hinter dem Platz für die Kamera ist
	var wald: Vector3 = m.SPAWN + Vector3(0, 0, -70)
	var baeume: Array = m._trees_near(wald, 60.0).filter(func(i): return m._trees_near(m.tree_pos(i) + Vector3(0, 0, 6.0), 4.5).is_empty())
	var bi: int = baeume[0] if not baeume.is_empty() else m._trees_near(wald, 80.0)[0]
	var am_baum: Vector3 = m.tree_pos(bi) + Vector3(0, 0.6, m.tree_r(bi) + 1.4)
	# am Weg im Camp: vor der Mühle
	var am_weg: Vector3 = m.station_pos.muehle + Vector3(4, 0.6, 8.5)
	for o in [["", false], ["_oben", true]]:
		sp.append(["hb_weg" + o[0], hin.bind(am_weg, 0.5, o[1])])
		sp.append(["hb_baum" + o[0], hin.bind(am_baum, 0.0, o[1])])
	sp.append(["hb_mehr", func():
		hin.call(am_weg, 0.5, false)
		mehr = true])
	sp.append(["hb_bauen", func():
		hin.call(am_weg, 0.5, false)
		m.toggle_build()])
	for i in 3:
		sp.append(["hb_foto%d" % i, func():
			hin.call(am_weg, 0.5, false)
			m.funktionen.fotos.taste()
			await get_tree().create_timer(0.4).timeout
			m.funktionen.fotos._modus_setzen(i)])
	sp.append(["hb_voll", func():  # alles auf einmal: volle Tasche, Helfer, Haken, Fähigkeiten
		hin.call(am_baum, 0.0, false)
		m.carry[m._my_id()] = 3
		m.prog.haken = 1
		m.prog.kapi = 1
		for k in m.faehig.LISTE.keys().slice(0, 5):
			m.prog[k] = 1])
	for k in ["holztafel", "weltkarte", "inventar", "einstellungen", "juwel", "tippbuch", "team", "schmiede", "muehle", "schreinerei"]:
		sp.append(["hf_" + k, func():
			hin.call(m.station_pos[k] + Vector3(0, 0.6, 5) if m.station_pos.has(k) else am_weg, 0.0, false)
			if k == "holztafel":
				m.holztafel.umschalten()
			elif k == "juwel":
				m.juwelen.umschalten()
			elif k == "tippbuch":
				m.tutor.oeffnen()
			else:
				m.open_overlay(k)])
	sp.append(["hb_breit", func():  # kürzeres Handy, 16 zu 9
		m.get_window().size = Vector2i(1200, 675)
		hin.call(am_baum, 0.0, false)])


func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var warte := func(s: float): await get_tree().create_timer(s).timeout
	main.open_overlay("")
	main.sicht_oben(false)
	var fenster: Window = main.get_window()
	if fenster.size.x < 600:  # ohne Bildschirm ist das Fenster nur 64 Punkte groß, da liegt alles übereinander
		fenster.size = Vector2i(1200, 540)
		main._ui_groesse()
	await warte.call(0.3)
	if lage() != "spiel":
		return ["touch: Lage %s statt spiel" % lage()]
	# laufen, umschauen und hacken gleichzeitig mit drei Fingern
	var ab: Vector3 = lp.global_position
	var y0: float = lp.yaw
	var links := Vector2(size.x * 0.12, size.y * 0.75)
	_tipp(0, links, true)
	_wisch(0, links, Vector2(0, -JOY_R * 1.5))
	_tipp(1, size * Vector2(0.6, 0.35), true)
	_wisch(1, size * Vector2(0.6, 0.35), Vector2(120, 0))
	var axt := _finde("axt")
	_tipp(2, axt, true)
	await warte.call(0.5)
	if lp.global_position.distance_to(ab) < 0.4:
		f.append("touch: Joystick bewegt nicht (%.2f m)" % lp.global_position.distance_to(ab))
	if not Input.is_action_pressed("sprint"):
		f.append("touch: weit ziehen rennt nicht")
	if absf(lp.yaw - y0) < 0.2:
		f.append("touch: Wischen dreht nicht")
	if not Input.is_action_pressed("chop") or not lp.chopping:
		f.append("touch: Axt-Knopf hackt nicht")
	for i in 3:
		_tipp(i, Vector2.ZERO, false)
	await warte.call(0.2)
	for a in ["chop", "sprint", "move_forward"]:
		if Input.is_action_pressed(a):
			f.append("touch: %s bleibt hängen" % a)
	# jeder Knopf öffnet, Zurück schließt
	for paar in [["tafel", "holztafel"], ["karte", "weltkarte"], ["menue", "einstellungen"], ["m_Rucksack", "inventar"], ["m_Team", "team"], ["m_Juwelen", "juwel" if main.rune_glow() != "" else ""]]:  # ohne Runen-Stein kommt nur ein Hinweis
		if paar[0].begins_with("m_"):
			mehr = true
		var p := _finde(paar[0])
		_tipp(0, p, true)
		_tipp(0, p, false)
		await warte.call(0.6)
		if main.overlay_kind != paar[1]:
			f.append("touch: %s öffnet '%s'" % [paar[0], main.overlay_kind])
		var z := _finde("zurueck")
		_tipp(0, z, true)
		_tipp(0, z, false)
		await warte.call(0.6)
		if main.overlay_kind != "":
			f.append("touch: Zurück schließt %s nicht" % main.overlay_kind)
			main.open_overlay("")
			await warte.call(0.3)
	# bleibt gedrückt, bis man noch einmal tippt
	for soll in [true, false]:
		var p := _finde("schleichen")
		_tipp(0, p, true)
		_tipp(0, p, false)
		await warte.call(0.15)
		if Input.is_action_pressed("schleichen") != soll:
			f.append("touch: Schleichen ist %s" % str(not soll))
	# Bauen hin und zurück, Kamera hoch und weg
	for paar in [["m_Bauen", "bauen", "fertig"], ["m_Kamera", "foto", "zurueck"]]:
		mehr = true
		for id in [paar[0], paar[2]]:
			var p := _finde(id)
			_tipp(0, p, true)
			_tipp(0, p, false)
			await warte.call(0.5)
			var soll: String = paar[1] if id == paar[0] else "spiel"
			if lage() != soll:
				f.append("touch: nach %s ist die Lage %s" % [id, lage()])
	# beim Bauen: der zweite Finger setzt nichts, der Bauen-Knopf schon
	main.toggle_build()
	await warte.call(0.3)
	for paar in [[TIPP, false], [GERAET, true]]:
		var e := InputEventMouseButton.new()
		e.device = paar[0]
		e.button_index = MOUSE_BUTTON_WHEEL_UP
		e.pressed = true
		if main._build_input(e) != paar[1]:
			f.append("touch: Bauen hört auf Gerät %d falsch" % paar[0])
	main.toggle_build()
	await warte.call(0.3)
	# Rand für das Kamera-Loch: Knöpfe rücken mit und treffen noch. Anruf: nichts bleibt gedrückt
	main.rand_setzen(Vector2(60, 0), Vector2(40, 0))
	await warte.call(0.3)
	_tipp(0, _finde("axt") + position, true)
	await warte.call(0.2)
	if position.x < 1.0 or not Input.is_action_pressed("chop"):
		f.append("touch: Axt mit Rand nicht getroffen (%.0f)" % position.x)
	_tipp(1, position + size * Vector2(0.12, 0.75), true)
	_wisch(1, position + size * Vector2(0.12, 0.75), Vector2(0, -JOY_R * 1.5))
	notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await warte.call(0.2)
	for a in ["chop", "sprint", "move_forward"]:
		if Input.is_action_pressed(a):
			f.append("touch: %s hängt nach Anruf" % a)
	main.rand_setzen(Vector2.ZERO, Vector2.ZERO)
	await warte.call(0.2)
	# Ansicht von oben und zurück
	for an in [true, false]:
		main.sicht_oben(an)
		await warte.call(0.2)
		if lp.mob != an or lp.spring.spring_length < 1.0 or (absf(lp.pivot.rotation.x - lp.MOB_PITCH) < 0.01) != an:
			f.append("touch: Ansicht von oben = %s stimmt nicht" % str(an))
	# nichts überdeckt sich, auf langen und kurzen Handys, auf Deutsch und Englisch: Knöpfe, ihre Schilder und die Anzeigen
	var gr0 := size
	for breit in [1227.0, 1533.0]:
		size = Vector2(breit, 690.0)
		for wo in ["spiel", "mehr", "bauen", "foto", "karte"]:
			mehr = wo == "mehr"
			_ueberdeckt(wo, _liste("spiel" if mehr else wo), f)
	mehr = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = gr0
	return f


func _flaeche(b: Dictionary) -> Rect2:
	var halb: Vector2 = b.kachel * 0.5 if b.has("kachel") else Vector2(b.r, b.r)
	return Rect2(b.p - halb, halb * 2.0)


func _ueberdeckt(wo: String, l: Array, f: Array) -> void:
	for i in l.size():
		var a: Dictionary = l[i]
		var sa := _schild(a)
		var ganz := _flaeche(a) if sa.is_empty() else _flaeche(a).merge(sa.r)
		if not Rect2(Vector2.ZERO, size).encloses(ganz):
			f.append("touch %s %d: %s ragt aus dem Bild" % [wo, size.x, a.id])
		if not sa.is_empty() and sa.w > _flaeche(a).size.x + 8.0:
			f.append("touch %s: Schrift von %s zu breit" % [wo, a.id])
		for j in i:
			var b: Dictionary = l[j]
			var sb := _schild(b)
			var kreis: bool = not a.has("kachel") and not b.has("kachel")
			if (a.p.distance_to(b.p) < a.r + b.r if kreis else _flaeche(a).intersects(_flaeche(b))) or (not sa.is_empty() and not sb.is_empty() and sa.r.intersects(sb.r)):
				f.append("touch %s %d: %s liegt auf %s" % [wo, size.x, a.id, b.id])
