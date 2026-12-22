extends Control
## Handy-Steuerung (Update 151, Adrian: "Mach das Spiel komplett Handy kompatibel ... das man wechseln kann zwischen so oben und normal").
## Links entsteht der Joystick, wo der Daumen hinkommt. Rechts wischen dreht den Blick, die Knöpfe zeigt die Lage (Spiel, Bauen, Foto, Fenster).
## Jeder Knopf schickt dieselbe Aktion, Taste oder Maustaste wie am PC, deshalb funktioniert alles Neue ohne eigenen Handy-Code.
## Jeder Finger zählt einzeln: laufen, umschauen und hacken gehen gleichzeitig.

const GERAET := 77          # Kennung unserer eigenen Maus-Ereignisse
const JOY_R := 82.0
const RENNEN := 1.3         # so weit über den Rand gezogen (mal JOY_R) heißt rennen
const WISCH := 1.7          # Blick-Tempo gegenüber der Maus
const NEBEN := Vector2(-9, -9)  # Klick ohne Ort: trifft keinen Knopf der Anzeige
const HOLZ := Color(0.24, 0.15, 0.07, 0.62)
const RAND := Color(0.86, 0.64, 0.3, 0.9)
const AN := Color(1.0, 0.78, 0.25, 0.92)
const HILFE := [["Links ziehen", "laufen, ganz weit ziehen heißt rennen"], ["Rechts wischen", "umschauen"], ["Axt", "halten und hacken, dabei wischen dreht den Blick"], ["Benutzen", "reden, kaufen, aufheben"],
	["Von oben", "wechselt zwischen normaler Ansicht und der von oben"], ["Tafel", "Helfer, Preise, Kurier und Heimweg"], ["Mehr", "Rucksack, Bauen, Kamera, Werte und alles andere"], ["Leiste", "antippen nimmt es in die Hand, noch mal antippen benutzt es"]]
const TIPPS := ["Tipp: Oben rechts wechselst du mit [Von oben] und [Normal] die Ansicht. Von oben hackt deine Axt von allein, sobald du vor einem Baum stehst.",
	"Tipp: Halt den Axt-Knopf und wisch dabei mit demselben Finger: So hackst du und schaust dich gleichzeitig um.",
	"Tipp: Zieh den Joystick weit über den Rand, dann rennst du.",
	"Tipp: Unter [Mehr] liegen Rucksack, Bauen, Kamera, Werte, Team und alles, was am PC eine eigene Taste hat.",
	"Tipp: Am Handy arbeiten deine Helfer auch weiter, wenn das Spiel zu ist (halbe Rate)."]
const TUT := ["act", "maus", "taste", "tu", "bleibt"]  # was ein Knopf tun kann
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
	return "spiel" if m.local_player._playing() and m.finale.flug_t < 0.0 else "warten"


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
			return [_zurueck(), _k("plus", "ru", Vector2(-70, -260), 40, "+", "", {"maus": MOUSE_BUTTON_WHEEL_UP, "mitte": true}),
				_k("minus", "ru", Vector2(-70, -160), 40, "-", "", {"maus": MOUSE_BUTTON_WHEEL_DOWN, "mitte": true}),
				_k("zumir", "ru", Vector2(-70, -60), 40, "Zu mir", "", {"taste": KEY_SPACE})]
		"fenster":
			return [_zurueck()]
		"warten":
			var l := [_zurueck()]
			if main.finale.flug_t >= 0.0 or (main.freunde and main.freunde.spec_pid != 0):
				l = [_k("weiter", "ru", Vector2(-80, -80), 48, "Weiter", "", {"taste": KEY_SPACE})]
			elif main.schmiede2 and main.schmiede2.aktiv() and main.schmiede2.phase in ["esse", "amboss"]:  # Tippen irgendwohin geht auch
				l.append(_axt("Hämmern" if main.schmiede2.phase == "amboss" else "Blasebalg", "hammer", {"maus": MOUSE_BUTTON_LEFT}))
			return l
	return []


func _zurueck() -> Dictionary:
	return _k("zurueck", "lo", Vector2(58, 58), 42, "Zurück", "", {"taste": KEY_ESCAPE})


func _axt(text: String, bild: String, was: Dictionary) -> Dictionary:
	was["blick"] = true
	return _k("axt", "ru", Vector2(-108, -112), 58, text, bild, was)


func _spiel() -> Array:
	var m = main
	var lp = m.local_player
	var oben: bool = lp.mob
	var w: int = m.hotbar.wahl
	var l := [_axt("Axt" if w == 0 else ("Waffe" if w == 1 else "Benutzen"), ("tool%d" % m.tool_m(m.tool_tier())) if w == 0 else ("wurfbeil" if w == 1 else "item_" + m.hotbar.item_dran()), {"act": "chop", "maus": MOUSE_BUTTON_LEFT}),
		_k("springen", "ru", Vector2(-226, -62), 40, "Springen", "", {"act": "jump"}),
		_k("benutzen", "ru", Vector2(-240, -166), 46, "Benutzen", "", {"act": "interact", "hell": not m.interact.ziel.is_empty()}),
		_k("schleichen", "lu", Vector2(52, -330), 34, "Schleichen", "", {"act": "schleichen", "bleibt": true}),
		_k("menue", "ro", Vector2(-40, 40), 30, "Menü", "", {"taste": KEY_ESCAPE}),
		_k("mehr", "ro", Vector2(-112, 40), 30, "Mehr", "", {"tu": func(): mehr = not mehr, "hell": mehr}),
		_k("tafel", "ro", Vector2(-184, 40), 30, "Tafel", "ht_tafel", {"act": "holztafel"}),
		_k("karte", "ro", Vector2(-256, 40), 30, "Karte", "ht_karte", {"act": "weltkarte"}),
		_k("sicht", "ro", Vector2(-328, 40), 30, "Normal" if oben else "Von oben", "", {"tu": func(): main.sicht_oben(not main.cfg.oben)})]
	if m.hotbar.hat_waffe() or (m.bauwerk and m.bauwerk.park.schnitzt):
		l.append(_k("waffe", "ru", Vector2(-176, -262), 36, "Waffe", "wurfbeil", {"act": "shoot", "maus": MOUSE_BUTTON_RIGHT, "blick": true}))
	if int(m.carry.get(m._my_id(), 0)) > 0:
		l.append(_k("stamm", "ru", Vector2(-76, -226), 34, "Stamm", "st_holzlager", {"act": "stamm"}))
	if not m.aim_info.is_empty() and not m.prog.get("hw", []).is_empty():
		l.append(_k("helfer", "ru", Vector2(-76, -308), 34, "Helfer", "helfer0", {"act": "ping"}))
	if m.unlocked_zone >= 2:
		l.append(_k("axtwurf", "ru", Vector2(-332, -150), 32, "Axtwurf", "", {"act": "werfen"}))
	if m.has_gear("haken"):
		l.append(_k("haken", "ru", Vector2(-318, -66), 32, "Haken", "st_haken", {"act": "haken"}))
	if m.umzug and m.umzug.ziel != "":
		l.append(_k("umziehen", "ru", Vector2(-270, -268), 34, "Umziehen", "", {"act": "umzug"}))
	if m.funktionen and m.funktionen.gitarre.frei:
		var i := 0
		for a in ["C", "G", "Am", "F", "Dm", "Em"]:
			l.append(_k("akkord%d" % i, "mu", Vector2(-225 + i * 90, -150), 38, a, "", {"act": "item%d" % (i + 1)}))
			i += 1
	l = _mit_sonder(l)
	return _mehr() + l if mehr else l


func _mit_sonder(l: Array) -> Array:
	for s in _sonder():
		if s.has("weg"):
			l = l.filter(func(b): return not b.id in s.weg)
		elif s.has("statt"):
			l = l.map(func(b): return _tauschen(b, s))
		else:
			l.append(s)
	return l


func _tauschen(b: Dictionary, s: Dictionary) -> Dictionary:
	if b.id != s.statt:
		return b
	var neu := b.duplicate()
	if TUT.any(func(t): return s.has(t)):
		for t in TUT:
			neu.erase(t)
	neu.merge(s, true)
	return neu


## Eine Reihe großer Knöpfe unten in der Mitte: [id, Aufschrift, was er tut]
func _reihe(was: Array) -> Array:
	var l := []
	for i in was.size():
		l.append(_k(was[i][0], "mu", Vector2((i - (was.size() - 1) * 0.5) * 96.0, -240), 42, was[i][1], "", was[i][2]))
	return l


## Kleine Spiele und besondere Lagen: {"statt": id} macht aus einem Knopf etwas anderes (gleicher Platz), {"weg": [ids]} räumt Knöpfe weg,
## alles andere kommt dazu. Was auf dem Knopf steht, steht auch in den Hinweisen des Spiels.
func _sonder() -> Array:
	var m = main
	var lp = m.local_player
	var ich: int = m._my_id()
	var ruhe := {"weg": ["axtwurf", "haken", "helfer", "umziehen", "stamm", "waffe"]}
	var l := []
	if m.fish_state != "":
		return [{"statt": "axt", "text": "Ziehen", "bild": "item_fisch", "hell": m.fish_state == "bite"}, ruhe]
	if m.dorf and m.dorf.modus != "":
		return [{"statt": "axt", "text": "Spielen", "bild": "item_gitarre", "maus": MOUSE_BUTTON_LEFT}, ruhe, {"weg": ["benutzen"]}]
	if m.wz2 and m.wz2.saegt >= 0:
		return [{"statt": "axt", "text": "Sägen", "bild": "wz_zms", "maus": MOUSE_BUTTON_LEFT}, {"statt": "benutzen", "text": "Loslassen", "tu": m.wz2.stop}, ruhe]
	if m.bauwerk and m.bauwerk.park.schnitzt:
		return [{"statt": "axt", "text": "Säge", "bild": "", "act": "chop"}, {"statt": "waffe", "text": "Messer", "bild": "", "act": "shoot"}, {"weg": ["axtwurf", "haken", "helfer", "umziehen", "stamm"]}]
	if m.schleichen.haelt(ich):
		if lp.mob:
			return [{"statt": "axt", "text": "Werfen", "bild": "affe", "act": "interact"}, {"weg": ["benutzen"]}, ruhe]
		return [{"statt": "axt", "text": "Schleudern", "bild": "affe", "act": "chop"}, {"statt": "benutzen", "text": "Laufen lassen"}, ruhe]
	if m.feste and m.feste.wurf_aktiv:
		return [{"statt": "axt", "text": "Werfen", "act": "interact"}, {"weg": ["benutzen"]}, ruhe]
	if m.funktionen and m.funktionen.duell and m.funktionen.duell.phase == "lauf" and m.funktionen.duell.meine_seite() >= 0:
		return [{"statt": "axt", "text": "Zug!", "bild": "wz_zms", "act": "interact"}, {"weg": ["benutzen"]}, ruhe]
	if m.laster and ich in [m.laster.fahrer, m.laster.beifahrer]:
		return [{"statt": "benutzen", "text": "Aussteigen"}, {"statt": "springen", "text": "Hupe"}, {"weg": ["axt", "schleichen"]}, ruhe]
	if gehalten.has("m_Lupe") or gehalten.has("m_Namen"):
		var aus := func(id: String): return {"tu": func():
			_druck(gehalten[id], false)
			gehalten.erase(id)}
		var was := [["lupe_weg", "-", {"maus": MOUSE_BUTTON_WHEEL_DOWN}], ["lupe_aus", "Lupe aus", aus.call("m_Lupe")], ["lupe_ran", "+", {"maus": MOUSE_BUTTON_WHEEL_UP}]] if gehalten.has("m_Lupe") else []
		if gehalten.has("m_Namen"):
			was.append(["namen_aus", "Namen aus", aus.call("m_Namen")])
		return _reihe(was)
	var z: Array = m.interact.ziel
	if z.size() > 2 and str(z[0]) == "halle":
		l = _halle(int(z[1]), int(z[2]))
		if not l.is_empty():
			return l + [ruhe]
	if lp.riding:
		l.append({"statt": "schleichen", "id": "absteigen", "text": "Absteigen", "bild": "st_kapi", "act": "mount"})
	if m.affen and m.affen.hand != "":
		l.append({"statt": "waffe", "bild": "af_" + m.affen.hand})
	var k: String = m.hotbar.item_dran()
	if k == "gitarre":
		l.append({"statt": "axt", "text": "Aufhören" if m.funktionen.gitarre.spieler.has(ich) else "Lieder"})
		if m.funktionen.gitarre.frei:
			l.append(ruhe)
	elif k != "":
		l.append({"statt": "axt", "text": m.hotbar.verb(k)})
	return l


## Glücks-Halle: jedes Teil des Automaten oder Tisches auch als Knopf, in der Reihenfolge, in der sie vor einem stehen. Hebel und Mischen stehen rechts
func _halle(spiel: int, k: int) -> Array:
	var h = main.halle
	var i := k if spiel == 0 else 3 + spiel
	if spiel == 0 and h.spins.has(k):
		return []
	var teile: Array = h.teile(spiel, k)
	var ort := func(t: Array) -> float: return -99.0 if int(t[0]) == 0 else t[1].x
	teile.sort_custom(func(a, b): return ort.call(a) > ort.call(b))
	var was := []
	for t in teile:
		var n := int(t[0])
		if n == 99 or (n == 12 and int(h.hl_local.get("streak", 0)) <= 0) or was.any(func(w): return w[0] == "halle%d" % n):
			continue
		var text: String = {0: ["Hebel", "Mischen", "Karte ziehen"][spiel], 1: "Klein", 2: "Mittel", 3: "Groß", 10: "Höher", 11: "Tiefer", 12: "Geld nehmen"}.get(n, ["Links", "Mitte", "Rechts"][was.size() % 3])
		was.append(["halle%d" % n, text, {"tu": func(): h.use(["halle", spiel, k, n]), "hell": n == h.lvl[i] + 1}])
	return _reihe(was)


## Die Tastatur vom Handy verdeckt oft das Feld, in das man schreibt: dann steht der Text oben noch einmal
func _schreibfeld() -> String:
	var c := main.get_viewport().gui_get_focus_owner() as LineEdit
	return "" if c == null or DisplayServer.virtual_keyboard_get_height() <= 0 else (c.text if c.text != "" else c.placeholder_text) + "|"


## Alles, was man seltener braucht, als große Kacheln in der Mitte
func _mehr() -> Array:
	var m = main
	var k := [["Rucksack", "f_rucksack", {"act": "inventory"}], ["Bauen", "hammer", {"act": "build"}], ["Kamera", "ht_foto", {"act": "photo"}],
		["Ansicht", "", {"act": "view"}], ["Lupe", "", {"act": "lupe", "bleibt": true}], ["Namen", "helfer1", {"act": "namen", "bleibt": true}],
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
	var kachel := Vector2(118, 96)
	var ab := Vector2(size.x * 0.5 - kachel.x * (spalten - 1) * 0.5, 150)
	for i in k.size():
		var b := {"id": "m_" + str(k[i][0]), "p": ab + Vector2(i % spalten, i / spalten) * kachel, "kachel": kachel - Vector2(10, 10), "r": 0.0, "text": k[i][0], "bild": k[i][1], "zu": true}
		b.merge(k[i][2])
		l.append(b)
	return l


func _bauen() -> Array:
	var zieht: bool = main.moving_station != ""
	var l := [_axt("Abstellen" if zieht else "Bauen", "hammer", {"maus": MOUSE_BUTTON_LEFT}),
		_k("weg", "ru", Vector2(-240, -166), 42, "Abbrechen" if zieht else "Abreißen", "", {"maus": MOUSE_BUTTON_RIGHT}),
		_k("drehen", "ru", Vector2(-76, -236), 40, "Drehen", "", {"taste": KEY_R}),
		_k("springen", "ru", Vector2(-226, -62), 40, "Springen", "", {"act": "jump"})]
	if not zieht:
		l.append_array([_k("vor", "mu", Vector2(-60, -56), 38, "◀", "", {"maus": MOUSE_BUTTON_WHEEL_UP}), _k("nach", "mu", Vector2(60, -56), 38, "▶", "", {"maus": MOUSE_BUTTON_WHEEL_DOWN}),
			_k("haus", "ru", Vector2(-180, -262), 38, "Umziehen", "", {"taste": KEY_G}), _k("fertig", "ro", Vector2(-58, 58), 42, "Fertig", "", {"act": "build"})])
	return l


func _foto() -> Array:
	var f = main.funktionen.fotos
	var l := [_zurueck(), _axt("Klick!", "ht_foto", {"act": "photo"}), _k("modus", "ru", Vector2(-240, -80), 40, "Modus", "", {"taste": KEY_1}),
		_k("look", "ru", Vector2(-76, -230), 40, "Look", "", {"taste": KEY_R})]
	if f.modus == 1:
		l.append_array([_k("pose1", "ru", Vector2(-330, -170), 36, "◀ Pose", "", {"taste": KEY_Q}), _k("pose2", "ru", Vector2(-240, -190), 36, "Pose ▶", "", {"taste": KEY_E})])
	if f.modus > 0:
		l.append_array([_k("nah", "ru", Vector2(-76, -330), 36, "+", "", {"maus": MOUSE_BUTTON_WHEEL_UP}), _k("weit", "ru", Vector2(-160, -300), 36, "-", "", {"maus": MOUSE_BUTTON_WHEEL_DOWN})])
	return l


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
		knoepfe = _liste(neu)
		queue_redraw()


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
	if e is InputEventMouse and e.device != GERAET:
		if letzte_lage == "foto" or (e is InputEventMouseMotion and _darf_laufen()):
			return true  # beim Umschauen darf die nachgemachte Maus nicht auch noch drehen oder knipsen
		if e is InputEventMouseButton:
			if e.pressed:
				maus_weg = not _knopf_bei(e.position).is_empty() or _joy_feld(e.position)
				return maus_weg
			var war := maus_weg
			maus_weg = false
			return war
		return maus_weg
	if e is InputEventScreenTouch:
		return _an(e.index, e.position) if e.pressed else _aus(e.index)
	if e is InputEventScreenDrag and finger.has(e.index):
		var f: Dictionary = finger[e.index]
		if f.art == "joy":
			joy_ort = e.position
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
			_maus(MOUSE_BUTTON_LEFT, an, p)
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


func _maus(knopf: int, an: bool, wo: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.device = GERAET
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
	if _darf_laufen():
		var tippt := finger.values().any(func(f): return f.art == "joy")
		var c := joy_mitte if tippt else Vector2(170, size.y - 160)
		draw_circle(c, JOY_R, HOLZ)
		draw_arc(c, JOY_R, 0, TAU, 40, RAND, 3.0, true)
		var k := c + (joy_ort - joy_mitte).limit_length(JOY_R) if tippt else c
		draw_circle(k, 36, AN if Input.is_action_pressed("sprint") else Color(0.95, 0.88, 0.72, 0.8))
	if mehr:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
	for b in knoepfe:
		var an: bool = gehalten.has(b.id) or b.get("hell", false) or finger.values().any(func(f): return f.art == "knopf" and f.b.id == b.id)
		if b.has("kachel"):
			var sb: StyleBox = main.guistil.brett()
			draw_style_box(sb, Rect2(b.p - b.kachel * 0.5, b.kachel))
			if an:
				draw_rect(Rect2(b.p - b.kachel * 0.5, b.kachel), Color(AN, 0.35))
			_inhalt(b, b.kachel.y * 0.5, 17)
			continue
		draw_circle(b.p, b.r, HOLZ)
		draw_arc(b.p, b.r, 0, TAU, 40, AN if an else RAND, 5.0 if an else 3.0, true)
		_inhalt(b, b.r, 15 if b.r < 50 else 18)
	var schreibt := _schreibfeld()
	if schreibt != "":
		var brett := Rect2(size.x * 0.2, 8, size.x * 0.6, 56)
		draw_style_box(main.guistil.brett(), brett)
		draw_string(main.font_bold, brett.position + Vector2(16, 38), schreibt, HORIZONTAL_ALIGNMENT_CENTER, brett.size.x - 32, 26, Color(1, 0.96, 0.86))


func _inhalt(b: Dictionary, r: float, gr: int) -> void:
	var f: Font = main.font_bold
	var t := tr(b.text)
	var bild: Texture2D = main.icon_tex(b.bild) if b.bild != "" else null
	var y: float = b.p.y + gr * 0.36
	if bild:
		var s := r * 1.15
		draw_texture_rect(bild, Rect2(b.p - Vector2(s * 0.5, s * 0.72), Vector2(s, s)), false)
		y = b.p.y + r * 0.72
	elif t.length() <= 2:
		gr = int(r * 0.8)
		y = b.p.y + gr * 0.36
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var platz: float = (b.kachel.x - 8.0) if b.has("kachel") else r * 2.0 + 10.0
	if w > platz:
		gr = maxi(12, int(gr * platz / w))
		w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var p := Vector2(b.p.x - w * 0.5, y)
	draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 7, Color(0.08, 0.04, 0.02, 0.95))
	draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, Color(1, 0.96, 0.86))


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


## Kontrollbilder (--mobile --handybild)
func posen() -> void:
	var m = main
	m.get_window().size = Vector2i(1200, 540)
	var sp: Array = m.shot_posen
	var lp = m.local_player
	m.weapon_level = 3
	m.unlocked_zone = 6
	m.my_inv = {"kokos": 3, "melone": 1, "juwel": 2, "banane": 4}
	var baum: Vector3 = m.tree_pos(m._trees_near(m.SPAWN + Vector3(0, 0, -60), 80.0)[0])
	var hin := func(oben: bool) -> void:
		m.open_overlay("")
		m.sicht_oben(oben)
		lp.position = Vector3(baum.x, 0.6, baum.z + 2.2)
		lp.yaw = 0.0
		lp.pitch = -0.05
	sp.append(["hb_normal", hin.bind(false)])
	sp.append(["hb_oben", hin.bind(true)])
	sp.append(["hb_ich", func():
		hin.call(false)
		lp.ansicht_weiter()
		lp.ansicht_weiter()])
	sp.append(["hb_mehr", func():
		hin.call(false)
		mehr = true])
	sp.append(["hb_bauen", func():
		hin.call(false)
		m.toggle_build()])
	sp.append(["hb_foto", func():
		if m.build_mode:
			m.toggle_build()
		m.funktionen.fotos.taste()])
	for k in ["holztafel", "weltkarte", "inventar", "einstellungen", "juwel", "tippbuch", "team", "schmiede", "muehle", "schreinerei"]:
		sp.append(["hf_" + k, func():
			if m.funktionen.fotos.oben:
				m.funktionen.fotos._hoch(false)
			if m.station_pos.has(k):
				lp.position = m.station_pos[k] + Vector3(0, 0.6, 5)
				lp.yaw = 0.0
			if k == "holztafel":
				m.holztafel.umschalten()
			elif k == "juwel":
				m.juwelen.umschalten()
			else:
				m.open_overlay(k)])

	# kleine Spiele (_sonder)
	var h = m.halle
	var hin_halle := func(p: Vector3) -> void:
		m.open_overlay("")
		m.sicht_oben(false)
		m.money = 1000000.0
		lp.position = h.wpos(p) + Vector3(0, 0.4, 0)
		var v: Vector3 = h.hall.global_basis * Vector3(0, 0, 1)
		lp.yaw = atan2(-v.x, -v.z)
		lp.pitch = -0.1
	sp.append(["hs_automat", hin_halle.bind(Vector3(h.SLOT_X[1], 0, h.SLOT_Z - 1.6))])
	sp.append(["hs_huetchen", func():
		hin_halle.call(h.HUT_POS + Vector3(0, 0, -1.6))
		h.hut_wer = 1
		h.hut_phase = "waehlen"])
	sp.append(["hs_karten", func():
		h.hut_phase = ""
		h.hut_wer = 0
		hin_halle.call(h.HL_POS + Vector3(0, 0, -1.6))
		h.req_hl_start(1)])
	sp.append(["hs_laster", func():
		m.laster.besetzt.rpc(1, 0)])
	sp.append(["hs_schnitzen", func():
		m.laster.besetzt.rpc(0, 0)
		var park = m.bauwerk.park
		lp.position = park.node.global_transform * (park.BOCK + park.DREH) + Vector3(0, 0.3, 2.0)
		lp.yaw = 0.0
		m.wood_store = 1000.0
		park.req_start(park.wahl)])
	sp.append(["hs_amboss", func():
		m.bauwerk.park._ende(false)
		m.sicht_oben(false)
		lp.position = m.schmiede2.st.global_transform * Vector3(0, 0.3, -3.0)
		m.schmiede2.phase = ""
		m.money = 1e12
		m.tool_level = 3
		m.schmiede2.starten("tool")])


func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var warte := func(s: float): await get_tree().create_timer(s).timeout
	main.open_overlay("")
	main.sicht_oben(false)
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
	if lp.global_position.distance_to(ab) < 0.8:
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
	for paar in [["tafel", "holztafel"], ["karte", "weltkarte"], ["menue", "einstellungen"], ["m_Rucksack", "inventar"], ["m_Team", "team"], ["m_Juwelen", "juwel"]]:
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
	# Ansicht von oben und zurück
	for an in [true, false]:
		main.sicht_oben(an)
		await warte.call(0.2)
		if lp.mob != an or lp.spring.spring_length < 1.0 or (absf(lp.pivot.rotation.x - lp.MOB_PITCH) < 0.01) != an:
			f.append("touch: Ansicht von oben = %s stimmt nicht" % str(an))
	# nichts überdeckt sich
	for wo in ["spiel", "bauen"]:
		var l: Array = _liste(wo)
		for i in l.size():
			for j in i:
				if l[i].p.distance_to(l[j].p) < l[i].r + l[j].r:
					f.append("touch: %s liegt auf %s" % [l[i].id, l[j].id])
					f.append("touch: %s liegt auf %s" % [l[i].id, l[j].id])
	f.append_array(await _spiele_test())
	return f


func _tippe(id: String, halten := 0.0) -> bool:
	var p := _finde(id)
	if p == Vector2.INF:
		return false
	_tipp(3, p, true)
	if halten > 0.0:
		await get_tree().create_timer(halten).timeout
	_tipp(3, p, false)
	await get_tree().create_timer(0.15).timeout
	return true


## Kein Knopf der jetzigen Lage liegt auf einem anderen
func _frei_test(wo: String) -> Array:
	var f := []
	var l: Array = _liste(lage())
	for i in l.size():
		for j in i:
			if l[i].p.distance_to(l[j].p) < l[i].r + l[j].r:
				f.append("touch %s: %s liegt auf %s" % [wo, l[i].id, l[j].id])
	return f


## Jedes kleine Spiel mit dem Finger: starten, spielen, aufhören
func _spiele_test() -> Array:
	var f := []
	var m = main
	var lp = m.local_player
	var warte := func(s: float): await get_tree().create_timer(s).timeout
	var ort: Vector3 = lp.global_position
	var geld: float = m.money
	var prog0: Dictionary = m.prog.duplicate(true)
	var zone: int = m.unlocked_zone
	var wahl: int = m.hotbar.wahl
	m.hotbar.wahl = 0
	m.unlocked_zone = 6
	m.money = 1000000.0
	# Glücks-Halle, in beiden Ansichten
	var h = m.halle
	for oben in [false, true]:
		m.sicht_oben(oben)
		var zu := func(p: Vector3):
			lp.global_position = h.wpos(p) + Vector3(0, 0.4, 0)
			lp.velocity = Vector3.ZERO
			var hin: Vector3 = h.hall.global_basis * Vector3(0, 0, 1)
			lp.yaw = atan2(-hin.x, -hin.z)
		zu.call(Vector3(h.SLOT_X[1], 0, h.SLOT_Z - 1.2))
		await warte.call(0.5)
		if not await _tippe("halle3") or h.lvl[1] != 2:
			f.append("touch halle: Einsatz groß geht nicht (Ziel %s)" % str(m.interact.ziel))
		f.append_array(_frei_test("automat"))
		if not await _tippe("halle0") or not h.busy.has(1):
			f.append("touch halle: Hebel geht nicht")
		h.busy.clear()
		h.spins.clear()
		h.setze_einsatz(1, 0)
		zu.call(h.HUT_POS + Vector3(0, 0, -1.4))
		await warte.call(0.5)
		h.hut_sperre = 0
		if not await _tippe("halle0") or h.hut.is_empty():
			f.append("touch halle: Mischen geht nicht")
		h.hut_wer = 1
		h.hut_phase = "waehlen"
		var reihe := []
		for b in _liste("spiel"):
			if str(b.id).begins_with("halle"):
				reihe.append(b.text)
		if reihe != ["Links", "Mitte", "Rechts"]:
			f.append("touch halle: Schalen %s" % str(reihe))
		if not await _tippe("halle21") or not h.hut.is_empty():
			f.append("touch halle: Schale geht nicht")
		h.hut_phase = ""
		h.hut_wer = 0
		h.hut_sperre = 0
		zu.call(h.HL_POS + Vector3(0, 0, -1.4))
		await warte.call(0.5)
		if not await _tippe("halle0") or not h.hl_local.get("active", false):
			f.append("touch halle: Karte ziehen geht nicht")
		else:
			var hoch: bool = int(h.hl_local.card) < 8
			f.append_array(_frei_test("karten"))
			h.hl_local.streak = 0
			if not await _tippe("halle10" if hoch else "halle11") or (h.hl_local.get("active", false) and int(h.hl_local.streak) == 0):
				f.append("touch halle: Höher oder Tiefer geht nicht")
		h.hl_cash_for(1)
		h.hl.clear()
		h.hl_local = {}
		h.hl_wer = 0
	m.sicht_oben(false)
	lp.global_position = ort
	# Säge zu zweit, Schnitzen, Band, Laster, Amboss: der große Knopf kommt im Spiel an
	var baum := -1
	for i in m._trees_near(ort, 400.0):
		if m.wz2._dick(i):
			baum = i
			break
	if baum >= 0:
		lp.global_position = m.tree_pos(baum) + Vector3(m.tree_r(baum) + 1.2, 0.4, 0)
		m.wz2.starte(baum)
		m.wz2.phase = PI * 0.5
		await warte.call(0.1)
		m.wz2.bar_txt = ""
		await _tippe("axt")
		if m.wz2.bar_txt == "":
			f.append("touch säge: Knopf zieht nicht")
		await _tippe("benutzen")
		if m.wz2.saegt >= 0:
			f.append("touch säge: Loslassen geht nicht")
			m.wz2.stop()
		lp.global_position = ort
	m.fish_start()
	m.fish_state = "wait"
	m.fish_t = 99.0
	m.fish_spot = lp.global_position
	await _tippe("axt")
	if m.fish_state != "":
		f.append("touch angel: Ziehen geht nicht")
		m.fish_stop("")
	# Kapi: aufsteigen über Mehr, absteigen über den eigenen Knopf
	lp.riding = true
	if not await _tippe("absteigen") or lp.riding:
		f.append("touch: Absteigen geht nicht")
		lp.riding = false
	# Lupe an, näher, aus
	mehr = true
	await _tippe("m_Lupe")
	var nah: float = m.komfort.lupe_f
	await _tippe("lupe_ran")
	if not Input.is_action_pressed("lupe") or m.komfort.lupe_f <= nah:
		f.append("touch: Lupe geht nicht näher")
	await _tippe("lupe_aus")
	if Input.is_action_pressed("lupe"):
		f.append("touch: Lupe geht nicht aus")
	# Laster: einsteigen, hupen, aussteigen
	m.laster.besetzt.rpc(1, 0)
	await warte.call(0.2)
	var l0: Vector3 = m.laster.node.global_position
	_tipp(3, _finde("springen"), true)
	_tipp(3, Vector2.ZERO, false)
	var links := Vector2(size.x * 0.12, size.y * 0.75)
	_tipp(0, links, true)
	_wisch(0, links, Vector2(0, JOY_R))
	await warte.call(0.8)
	_tipp(0, links, false)
	if m.laster.node.global_position.distance_to(l0) < 0.1 and absf(m.laster.speed) < 0.1:
		f.append("touch laster: fährt nicht")
	await _tippe("benutzen")
	await warte.call(0.3)
	if m.laster.fahrer != 0:
		f.append("touch laster: Aussteigen geht nicht")
		m.laster.besetzt.rpc(0, 0)
	m.laster.node.global_position = l0
	m.laster.ziel_pos = l0
	m.laster.speed = 0.0
	lp.global_position = ort
	# Gitarre: Akkord-Knöpfe da und frei
	m.funktionen.gitarre.frei = true
	f.append_array(_frei_test("gitarre"))
	m.funktionen.gitarre.frei = false
	# Affe am Schwanz: Knopf halten schwingt, loslassen wirft
	var s = m.schleichen
	var a: Dictionary = m.monkeys[5]
	var alt := {"state": a.state, "pos": a.pos, "hold": a.hold, "target": a.target, "cd": a.cd, "zone": a.zone}
	s.griffe.clear()
	a.pos = m._flat(lp.global_position) + Vector3(0, 0, 1.5)
	a.state = "wander"
	a.hold = false
	s.klau_ms.erase(5)
	s.ich_ms.erase(1)
	s.req_griff(5)
	if s.haelt(1):
		await warte.call(0.5)
		var p := _finde("axt")
		_tipp(3, p, true)
		await warte.call(0.6)
		if not s.griffe.has(5) or s.griffe[5].ph != "schwung":
			f.append("touch affe: Schleudern geht nicht")
		_tipp(3, p, false)
		await warte.call(0.2)
		if s.haelt(1):
			f.append("touch affe: Werfen geht nicht")
	else:
		f.append("touch affe: nicht gepackt")
	if s.griffe.has(5):
		s.ende_fx(5)
	s._aufraeumen(a)
	for k in alt:
		a[k] = alt[k]
	# Wurfaxt, Haken und Waffe treffen von oben auch weiter weg als die Axt
	m.sicht_oben(true)
	lp.yaw = 0.0
	a.pos = m._flat(lp.global_position) + Vector3(0, 0, -9)
	a.state = "wander"
	if lp.affe_vorn(30.0) < 0 or lp.affe_vorn(5.0) == 5:
		f.append("touch: von oben zielt die Waffe nicht")
	for k in alt:
		a[k] = alt[k]
	m.sicht_oben(false)
	m.hotbar.wahl = wahl
	m.unlocked_zone = zone
	m.money = geld
	m.prog = prog0
	lp.global_position = ort
	lp.velocity = Vector3.ZERO
	return f