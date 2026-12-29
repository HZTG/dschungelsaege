extends "res://zielmodul.gd"
## Runde 219 Leute: du antwortest selbst. Zwei bis drei Antworten stehen klein am linken Rand, am PC mit den Tasten 1 bis 3, am Handy als große Knöpfe.
## Die Leute merken sich je Spieler, was du gesagt hast, und kommen an einem späteren Camp-Tag frech darauf zurück (Texte: antwort_texte.gd).
## Wer fragt, bestimmt gerede.gd (Vorbeigehen), campleute.gd (Gast am Feuer, feiner Herr), marotten.gd (Helfer) und quatschplatz.gd (eigene Knöpfe).
## Host: prog.antwort {Name: {Frage: [Antwort, Camp-Tag, 1 = schon darauf zurückgekommen]}}

const T := preload("res://antwort_texte.gd")
const TASTEN := {KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_KP_1: 0, KEY_KP_2: 1, KEY_KP_3: 2}
const PAD := {JOY_BUTTON_DPAD_LEFT: 0, JOY_BUTTON_DPAD_UP: 1, JOY_BUTTON_DPAD_RIGHT: 2}
const FRIST := 25.0          # keine Antwort ist auch eine Antwort
const WEG := 7.5             # weggegangen
const SPERRE := 0.35         # wer gerade noch hackt, tippt nichts aus Versehen
const KLEIN := 300.0         # Breite am PC
const GROSS := 380.0         # Breite am Handy
const DAUMEN := 66.0
const UNTER_GELD := 148.0   # am Handy: darüber stehen Geld, Rucksack und Level, auch wenn sie gerade eingeklappt sind

var kasten: VBoxContainer
var cb := Callable()         # (Nummer) nach dem Drücken
var ort: Node3D              # wer gefragt hat
var auf_t := 0.0
var g := {}                  # laufendes Gespräch {wer, id, hoch, spaeter}
var zuletzt := []            # die letzten Fragen, damit sich nichts wiederholt


# ---------------------------------------------------------------- Die Knöpfe

func offen() -> bool:
	return cb.is_valid()


## Zeigt die Antworten (schon übersetzt). f bekommt die Nummer, wo = wer gefragt hat (weggehen macht sie zu)
func zeigen(antworten: Array, f: Callable, wo: Node3D) -> void:
	zu()
	cb = f
	ort = wo
	auf_t = 0.0
	if headless:
		return
	if kasten == null:
		kasten = VBoxContainer.new()
		kasten.name = "Antworten"
		kasten.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kasten.add_theme_constant_override("separation", 10 if main.mobile else 6)
		main.ui_root.add_child(kasten)
	var breit := GROSS if main.mobile else KLEIN
	kasten.position = Vector2(14, maxf(UNTER_GELD, main.stats_panel.get_rect().end.y + 10.0) if main.mobile else main.ui_root.size.y * 0.57)
	kasten.size = Vector2(breit, 0)
	for i in antworten.size():
		kasten.add_child(_knopf(i, antworten[i], breit))
	kasten.visible = true


func _knopf(i: int, text: String, breit: float) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(breit, DAUMEN if main.mobile else 40.0)
	b.text = text if main.mobile else "%d   %s" % [i + 1, text]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_override("font", main.font_bold)
	b.add_theme_font_size_override("font_size", 24 if main.mobile else 18)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color(1.0, 0.94, 0.8))
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = main.guistil.leiste_sb(st != "normal").duplicate()
		sb.bg_color.a = 1.0
		sb.content_margin_left = 14
		sb.content_margin_right = 10
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(druecken.bind(i))
	return b


func zu() -> void:
	cb = Callable()
	ort = null
	if kasten:
		kasten.visible = false
		for c in kasten.get_children():
			kasten.remove_child(c)
			c.queue_free()


func druecken(i: int) -> bool:
	if not offen() or auf_t < SPERRE or i >= (kasten.get_child_count() if kasten else 3):
		return false
	var f := cb
	zu()
	if not headless:
		main.play_sfx("pop", null, -8.0, 1.0 + i * 0.12)
	f.call(i)
	return true


func frei() -> bool:
	return main.overlay_kind == "" and not main.build_mode and fk.feld.wer == null and not fk.bandheld.spiele


func _input(e: InputEvent) -> void:
	if not offen() or not e.is_pressed() or e.is_echo() or not frei():
		return
	var i := -1
	if e is InputEventKey:
		i = TASTEN.get(e.physical_keycode if e.physical_keycode != 0 else e.keycode, -1)
	elif e is InputEventJoypadButton:
		i = PAD.get(e.button_index, -1)
	if i >= 0 and i < kasten.get_child_count():   # solange sie dastehen, gehören die Zahlen den Antworten
		get_viewport().set_input_as_handled()
		druecken(i)


func _process(delta: float) -> void:
	if not offen() or headless:
		return
	auf_t += delta
	kasten.visible = frei()
	if auf_t > FRIST or not is_instance_valid(ort) or not ort.is_visible_in_tree() or main.local_player == null or main._flat(ort.global_position).distance_to(main._flat(main.local_player.global_position)) > WEG:
		var war: Node3D = ort
		zu()
		if not g.is_empty() and is_instance_valid(war):   # wer einfach geht, hört noch etwas hinterher
			fk.gerede.sagt(war, tr(T.STUMM.pick_random()), 3.5, g.hoch)
		g = {}


# ---------------------------------------------------------------- Ein Gespräch

func tag() -> int:
	return int(main.draussen.klima.tage())


func gemerkt(name_: String) -> Dictionary:
	return main.prog.get("antwort", {}).get(name_, {})


## Welche Frage passt zu dieser Person? nm = ihr Name oder "" (irgendwer). Erst, was man noch nicht gefragt wurde
func frage_fuer(nm: String) -> String:
	var d := gemerkt(fk.ich())
	var l: Array = T.D.keys().filter(func(k): return not k.begins_with("_") and nm != "" and T.D[k].get("wer", "") == nm and not d.has(k))
	if l.is_empty():   # seine eigene Frage ist beantwortet: dann eine, die jeder stellen kann
		l = T.D.keys().filter(func(k): return not k.begins_with("_") and not T.D[k].has("wer"))
	var neu := l.filter(func(k): return not d.has(k))
	if not neu.is_empty():
		l = neu
	var ohne := l.filter(func(k): return not k in zuletzt)
	return (l if ohne.is_empty() else ohne).pick_random()


## Was man früher gesagt hat und worauf noch keiner zurückgekommen ist. Eigene Fragen einer Person nur bei ihr selbst
func rueck_fuer(nm: String) -> String:
	var d := gemerkt(fk.ich())
	var l: Array = d.keys().filter(func(k): return T.spaeter(k, int(d[k][0])) != "" and int(d[k][2]) == 0 and int(d[k][1]) < tag() and T.D.get(k, {}).get("wer", "") in ["", nm])
	return "" if l.is_empty() else l.pick_random()


## Spricht den Spieler an. Am Handy stehen die Antworten gleich da, am PC erst nach [E] (sonst wären die Zahlentasten plötzlich weg)
func ansprechen(wer: Node3D, nm := "", hoch := 3.05, sofort := false) -> void:
	if offen():
		return
	var rueck := rueck_fuer(nm)
	var id := rueck if rueck != "" else frage_fuer(nm)
	g = {"wer": wer, "id": id, "hoch": hoch, "spaeter": rueck != ""}
	var text: String = T.spaeter(id, int(gemerkt(fk.ich())[id][0])) if g.spaeter else T.D[id].f
	zuletzt = (zuletzt + [id]).slice(-6)
	_sagen(text, 14.0)
	if sofort or main.mobile:
		antworten_zeigen()


## Eine bestimmte Frage stellen (Schlüssel aus den Texten), zum Beispiel der Streit im Camp
func stellen(id: String, wer: Node3D, hoch := 3.05) -> void:
	if offen():
		return
	g = {"wer": wer, "id": id, "hoch": hoch, "spaeter": false}
	_sagen(T.D[id].f, 14.0)
	if main.mobile:
		antworten_zeigen()


func _sagen(text: String, sek: float) -> void:
	var s := tr(text)
	fk.gerede.sagt(g.wer, s % fk.ich() if "%s" in s else s, sek, g.hoch)


## Wartet gerade jemand auf ein [E]?
func wartet() -> bool:
	return not g.is_empty() and not offen() and is_instance_valid(g.wer) and fk.gerede.rest > 0.0 and fk.gerede.sprecher == g.wer


func antworten_zeigen() -> void:
	var a: Array = T.AUSREDEN if g.spaeter else T.D[g.id].a
	fk.gerede.rest = maxf(fk.gerede.rest, FRIST)   # die Frage bleibt stehen, bis man antwortet
	zeigen(a.map(func(x): return tr(x[0])), _antwort, g.wer)


func _antwort(i: int) -> void:
	if g.is_empty() or not is_instance_valid(g.wer):
		return
	var a: Array = (T.AUSREDEN if g.spaeter else T.D[g.id].a)[i]
	req_merken.rpc_id(1, g.id, i, bool(g.spaeter))
	var text: String = a[1].pick_random() if a[1] is Array else a[1]
	_sagen(text, 3.0 + text.length() * 0.05)
	fk.campstreit.huepfen(g.wer)
	if a.size() > 3 and not g.spaeter:   # das Gespräch geht weiter
		var wer: Node3D = g.wer
		var weiter: String = a[3]
		var hoch: float = g.hoch
		g = {}
		await get_tree().create_timer(2.6 + text.length() * 0.045).timeout
		if is_instance_valid(wer) and not offen() and fk.nah(wer, WEG):
			g = {"wer": wer, "id": weiter, "hoch": hoch, "spaeter": false}
			_sagen(T.D[weiter].f, 14.0)
			antworten_zeigen()
		return
	g = {}


@rpc("any_peer", "call_local", "reliable")
func req_merken(id: String, i: int, spaeter: bool) -> void:
	if host():
		merken(main._pname(main._sender()), id, i, spaeter)


## Host. spaeter = die Leute sind gerade darauf zurückgekommen, dann ist es erledigt
func merken(name_: String, id: String, i: int, spaeter := false) -> void:
	if T.spaeter(id, i) == "" and not (spaeter and gemerkt(name_).has(id)):
		return
	var alt: Array = gemerkt(name_).get(id, [])
	gemerkt_da.rpc(name_, id, [int(alt[0]), int(alt[1]), 1] if spaeter and not alt.is_empty() else [i, tag(), 0])


@rpc("authority", "call_local", "reliable")
func gemerkt_da(name_: String, id: String, wert: Array) -> void:
	var d: Dictionary = main.prog.get_or_add("antwort", {})
	d.get_or_add(name_, {})[id] = wert


# ---------------------------------------------------------------- Ziel, Prüfen

func target(_p: Vector3) -> Array:
	return ["antwort"] if wartet() and fk.schaut(g.wer.global_position + Vector3(0, g.hoch * 0.45, 0), 5.0, 0.86) else []


func prompt(_t: Array) -> String:
	return "[E] Antworten"


func use(_t: Array) -> void:
	if wartet():
		antworten_zeigen()


func selbsttest() -> Array:
	var f := []
	for k in T.D:
		var d: Dictionary = T.D[k]
		if not d.a.size() in [2, 3] or d.f.count("%s") > 1:
			f.append("antwort %s: Form" % k)
		for a in d.a:
			if a.size() < 3 or a.slice(0, 3).any(func(x): return not x is String or x == "") or a.size() > 3 and not T.D.has(a[3]):
				f.append("antwort %s: Antwort %s" % [k, a])
	var alt = main.prog.get("antwort")
	main.prog["antwort"] = {}
	var ich_: String = fk.ich()
	var id := frage_fuer("")
	req_merken(id, 1, false)
	req_merken("gibtsnicht", 1, false)
	req_merken(id, 9, false)
	if gemerkt(ich_) != {id: [1, tag(), 0]} or rueck_fuer("") != "":
		f.append("antwort merken %s" % [gemerkt(ich_)])
	main.prog.antwort[ich_][id][1] = tag() - 1
	if rueck_fuer("") != id or rueck_fuer("Koch Kuno") != id:
		f.append("antwort: niemand kommt darauf zurück")
	req_merken(id, 0, true)
	if gemerkt(ich_)[id] != [1, tag() - 1, 1] or rueck_fuer("") != "":
		f.append("antwort: zweimal darauf zurück %s" % [gemerkt(ich_)])
	if frage_fuer("Koch Kuno") != "kuno" or T.D[frage_fuer("Unbekannt")].has("wer"):
		f.append("antwort: falsche Frage für Kuno")
	var gedrueckt := []
	zeigen(["A", "B"], func(i): gedrueckt.append(i), main.local_player)
	druecken(0)
	auf_t = 1.0
	druecken(1)
	druecken(1)
	if gedrueckt != [1] or offen():
		f.append("antwort Knöpfe %s" % [gedrueckt])
	main.prog["antwort"] = alt
	if alt == null:
		main.prog.erase("antwort")
	return f


func posen() -> void:
	var hin := func(nm: String) -> Node3D:
		main.open_overlay("")
		var n: Node3D = fk.museum.kurator.n
		var v: Vector3 = n.global_basis.z.normalized()
		main._pose(main._flat(n.global_position) + v * -3.0 + Vector3(0, 0.1, 0), n.global_position + Vector3(0, 1.6, 0), 0.05)
		zu()
		g = {"wer": n, "id": nm, "hoch": 3.05, "spaeter": false}
		return n
	main.shot_posen.append(["antwort_frage", func():
		hin.call("riechen")
		_sagen(T.D.riechen.f, 30.0)
		antworten_zeigen()])
	main.shot_posen.append(["antwort_spaeter", func():
		hin.call("riechen")
		g.spaeter = true
		_sagen(T.spaeter("riechen", 0), 30.0)
		antworten_zeigen()])
