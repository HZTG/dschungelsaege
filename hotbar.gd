extends Node
## Leiste unten in der Mitte (Adrian: "ich möchte eine hotbar für die items waffen usw").
## Platz 1 Axt oder Säge, Platz 2 Waffe und Affen-Sachen, Platz 3 bis 9 Sachen zum Benutzen.
## Zahl oder Mausrad (Ich-Sicht) nimmt etwas in die Hand, Linksklick benutzt es. Gleiche Zahl nochmal: gleich benutzen.
## Belegung: main.cfg.leiste (7 Schlüssel aus main.ITEMS). Neue Sachen legen sich von allein auf den ersten freien Platz.

const FELDER := 9
const ERSTE := 2           # ab hier Sachen
const BREIT := 58.0
const HOCH := 54.0
const RAND := 12.0         # so weit daneben zählt ein Finger noch
const NAME_MS := 2200
const PAUSE_MS := 450
const NOCHMAL_MS := 600
const ESSEN := ["kokos", "melone", "banane", "honig", "grillfisch", "gold", "pilz", "goldpilz"]
const ESSEN_MS := 1200     # so lange dauert das Abbeißen (haende.ESS_DAUER)

var main: Node
var headless := DisplayServer.get_name() == "headless"
var bar: Control
var wahl := 0
var name_bis := 0
var frei_ab := 0           # ms: vorher zählt kein Benutzen
var huepfer := {}          # Platz -> ms Start
var hand := {}             # Spieler -> Schlüssel in der Hand ("" Axt, "#waffe", sonst Item)
var gemeldet := ""


func bauen() -> void:
	bar = Control.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -FELDER * BREIT / 2.0
	bar.offset_right = FELDER * BREIT / 2.0
	bar.offset_top = -HOCH - 12
	bar.offset_bottom = -12
	bar.visible = false
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # verkleinerte Bilder waren sonst körnig
	bar.draw.connect(_malen)
	bar.gui_input.connect(_klick)
	main.ui_root.add_child(bar)
	if not main.mobile:  # am PC: zwischen die Tasten unten links und die Minikarte
		bar.pivot_offset = Vector2(FELDER * BREIT * 0.5, HOCH)
		var passt := func(): bar.scale = Vector2.ONE * clampf((main.ui_root.size.x - 768.0) / (FELDER * BREIT), 0.6, 1.0)
		main.ui_root.resized.connect(passt)
		passt.call()


## Handy: nur belegte Plätze, so groß, wie zwischen Joystick und Knöpfen Platz ist
var plaetze := range(FELDER)
var finger := -1           # liegt auf der Leiste
var ruhe_bis := 0          # ms: gleich nach dem Finger rückt noch nichts, der zweite Tipp trifft dasselbe Feld


static func mass(breit: float, n: int) -> float:
	return clampf((breit - 770.0) / (n * BREIT), 0.85, 1.45)


func voll(i: int) -> bool:
	return i == 0 or (i == 1 and hat_waffe()) or (i >= ERSTE and da(item(i)))


## Beim Aufheben und Verbrauchen rückt nichts, solange der Finger darauf liegt
func ruht() -> bool:
	return finger >= 0 or Time.get_ticks_msec() < ruhe_bis


func anpassen() -> void:
	if not ruht():
		plaetze = range(FELDER).filter(voll)
	var halb := plaetze.size() * BREIT * 0.5
	bar.offset_left = -halb
	bar.offset_right = halb
	bar.pivot_offset = Vector2(halb, HOCH)
	bar.scale = Vector2.ONE * mass(main.ui_root.size.x, plaetze.size())


## Ein Daumen trifft ungenau: ringsum zählt etwas Rand mit, nach unten alles bis zur Kante
func trifft(p: Vector2) -> bool:
	return bar != null and bar.is_visible_in_tree() and bar.modulate.a > 0.0 and bar.get_global_rect().grow_individual(RAND, RAND, RAND, 60).has_point(p)


func tippen(p: Vector2) -> void:
	_tipp((bar.get_global_transform().affine_inverse() * p).x)


func _tipp(x: float) -> void:
	waehlen(plaetze[clampi(int(x / BREIT), 0, plaetze.size() - 1)], main.mobile)


## touch.gd meldet jeden Finger
func beruehrt(e: InputEventScreenTouch) -> void:
	if e.pressed and trifft(e.position):
		finger = e.index
	elif not e.pressed and e.index == finger:
		finger = -1
		ruhe_bis = Time.get_ticks_msec() + NOCHMAL_MS


# ---------------------------------------------------------------- Belegung

func item(platz: int) -> String:
	var l: Array = main.cfg.leiste
	return str(l[platz - ERSTE]) if platz >= ERSTE and platz - ERSTE < l.size() else ""


func menge(k: String) -> int:
	if k == "gitarre":  # gehört einem oder nicht, liegt nie im Rucksack
		return int(main.funktionen != null and main.funktionen.gitarre.meine())
	return int(main.my_inv.get(k, 0))


## Hat man das in der Hand, auch wenn es das letzte war und gerade brennt (rauchen.gd)
func da(k: String) -> bool:
	return k != "" and (menge(k) > 0 or main.rauchen.brennt(main._my_id()) == k)


## Platz (0..8) einer Sache oder -1
func platz_von(k: String) -> int:
	var i: int = (main.cfg.leiste as Array).find(k)
	return i + ERSTE if i >= 0 else -1


func legen(k: String, platz: int) -> void:
	if platz < ERSTE or platz >= FELDER:
		return
	var l: Array = main.cfg.leiste.duplicate()
	l.resize(FELDER - ERSTE)
	var alt: int = l.find(k)
	if alt >= 0:
		l[alt] = l[platz - ERSTE]
	l[platz - ERSTE] = k
	main._set_cfg("leiste", l.map(func(x): return str(x) if x != null else ""))
	huepfer[platz] = Time.get_ticks_msec()


## main.set_inv: neue Sachen bekommen einen Platz, mehr geworden = hüpft
func inventar(neu: Dictionary, alt: Dictionary) -> void:
	var l: Array = main.cfg.leiste.duplicate()
	l.resize(FELDER - ERSTE)
	var geaendert := false
	neu = neu.duplicate()
	neu["gitarre"] = menge("gitarre")
	for k in main.ITEMS:
		if str(main.ITEMS[k].use) == "" or int(neu.get(k, 0)) <= 0 or l.has(k):
			continue
		for i in l.size():
			if l[i] == null or str(l[i]) == "" or (int(neu.get(l[i], 0)) <= 0 and main.rauchen.brennt(main._my_id()) != l[i]):
				l[i] = k
				geaendert = true
				break
	if geaendert:
		main.cfg.leiste = l.map(func(x): return str(x) if x != null else "")
		main._save_settings()
	if not alt.is_empty():
		for i in l.size():
			if l[i] != null and l[i] != "gitarre" and int(neu.get(l[i], 0)) > int(alt.get(l[i], 0)):
				huepfer[i + ERSTE] = Time.get_ticks_msec()


# ---------------------------------------------------------------- Auswählen und benutzen

func hat_waffe() -> bool:
	return main.weapon_level > 0 or (main.affen and main.affen.REIHE.any(func(t): return main.affen.hat(t)))


func waffe_dran() -> bool:
	return wahl == 1


func item_dran() -> String:
	return item(wahl) if wahl >= ERSTE else ""


## Taste 1 bis 9. true = war für die Leiste
func taste(event: InputEvent) -> bool:
	if main.overlay_kind != "" or main.build_mode:  # hinter dem Fenster oder mit dem Hammer in der Hand wechselt man nichts heimlich
		return false
	if main.funktionen and main.funktionen.gitarre.taste(event):
		return true
	for i in FELDER:
		if event.is_action_pressed("item%d" % (i + 1)):
			waehlen(i, true)
			return true
	return false


func waehlen(i: int, taste_nochmal := false) -> void:
	if i == 1 and not hat_waffe():
		main.notify_local("Noch keine Waffe. Die erste schmiedest du in Zone %d in der Schmiede." % int(main.WEAPONS[0].zone))
		return
	if i >= ERSTE and not da(item(i)):
		main.notify_local("Dieser Platz ist leer. Neue Sachen legen sich von allein hinein." if item(i) == "" else "%s ist gerade alle." % main.ITEMS[item(i)].name)
		return
	if i == wahl and taste_nochmal:
		if i == 1 and main.affen:
			main.affen.wechseln()
		elif i >= ERSTE:
			benutzen()
		elif i == 0 and main.mobile and main.local_player:  # wie der große Knopf: hackt von allein weiter
			main.local_player.weiter_hacken()
		return
	wahl = i
	name_bis = Time.get_ticks_msec() + NAME_MS
	frei_ab = maxi(frei_ab, Time.get_ticks_msec() + 120)
	main.play_sfx("klack", null, -14.0, 1.6)


## Mausrad: nächster belegter Platz
func rad(schritt: int) -> void:
	for n in range(1, FELDER + 1):
		var i := posmod(wahl + schritt * n, FELDER)
		if voll(i):
			waehlen(i)
			return


func benutzen() -> void:
	var k := item_dran()
	var jetzt := Time.get_ticks_msec()
	if not da(k) or jetzt < frei_ab or main.schleichen.haelt(main._my_id()):
		return
	frei_ab = jetzt + (ESSEN_MS if k in ESSEN else PAUSE_MS)
	huepfer[wahl] = jetzt
	nutzen(k)


## Eine Sache benutzen (auch aus dem Rucksack)
func nutzen(k: String) -> void:
	if k == "gitarre":
		main.funktionen.gitarre.klick()
		return
	if main.RAUCH.has(k):
		main.rauchen.benutzen(k)
		return
	main.req_item.rpc_id(1, k, "use")
	main.play_sfx("pop", null, -2.0, 0.7)
	if k in ESSEN:
		if main.look:
			main.look.essen(k)
		if main.local_player:
			main.float_text(main.local_player.global_position + Vector3(0, 2.4, 0), "Mampf! " + main.ITEMS[k].name, main.ITEMS[k].color)


static func verb(k: String) -> String:
	if k in ESSEN:
		return "Aufessen"
	if k.begins_with("trank"):
		return "Trinken"
	return {"zigarette": "Rauchen", "joint": "Rauchen", "zigarre": "Rauchen", "feuerwerk": "Zünden", "karte": "Lesen", "kiste": "Aufmachen", "glueck": "Ziehen", "gitarre": "Spielen"}.get(k, "Benutzen")


func _unhandled_input(event: InputEvent) -> void:
	if wahl < ERSTE or main == null or not main.in_game or main.build_mode or main.overlay_kind != "" or main.local_player == null:
		return
	if event.is_action_pressed("chop") and main.steuert() and main.local_player._playing():
		benutzen()


func _klick(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and bar.modulate.a > 0.0:
		_tipp(e.position.x)
		bar.accept_event()


# ---------------------------------------------------------------- In der Hand (alle Spieler sehen es)

@rpc("any_peer", "call_local", "reliable")
func zeige(k: String) -> void:
	if k != "" and k != "#waffe" and not main.ITEMS.has(k):
		return
	var s := multiplayer.get_remote_sender_id()
	hand[s if s != 0 else multiplayer.get_unique_id()] = k


var mal_nr := 0
var mal_wahl := -1


func _process(_delta: float) -> void:
	if main == null or bar == null:
		return
	bar.visible = main.in_game and main.stats_panel.visible and not main.build_mode and main.funktionen.viersaiten.wer == null and main.funktionen.feld.wer == null and not (main.mobile and main.local_player and main.local_player.haende_voll()) and not (main.mobile and main.interact and main.interact.ziel.size() > 2 and str(main.interact.ziel[0]) == "halle")  # am Handy liegen dort die Knöpfe vom Tisch (wie faehig.gd)
	if not main.in_game or main.players_node == null:
		return
	if wahl >= ERSTE and not da(item(wahl)) and Time.get_ticks_msec() > frei_ab:
		wahl = 0  # alles verbraucht: Axt wieder in die Hand
	if wahl == 1 and not hat_waffe():
		wahl = 0
	_axt_zurueck()
	var k := "#waffe" if wahl == 1 else item_dran()
	if k != gemeldet:
		gemeldet = k
		zeige.rpc(k)
	if headless:
		return
	mal_nr += 1
	var bewegt: bool = finger >= 0 or Time.get_ticks_msec() < maxi(name_bis, 0 if huepfer.is_empty() else int(huepfer.values().max()) + 400)
	if not main.mobile or wahl != mal_wahl or mal_nr % (4 if bewegt else 12) == 0:  # Runde 214: ohne Bewegung reicht es dreimal pro Sekunde
		mal_wahl = wahl
		bar.queue_redraw()
	for p in main.players_node.get_children():
		if p.get("tool_pivot"):
			_in_hand(p, str(hand.get(p.peer_id, "")))


## Handy: der große Knopf heißt nach ein paar ruhigen Sekunden wieder Axt. Sonst drückt man am nächsten Baum und isst eine Banane
const ZURUECK_MS := 8000
var genutzt := 0
func _axt_zurueck() -> void:
	if not main.mobile or wahl == 0 or main.touch == null:
		return
	var jetzt := Time.get_ticks_msec()
	if (wahl == 1 and main.touch._affe_nah()) or item_dran() == "gitarre" or main.rauchen.brennt(main._my_id()) != "":
		genutzt = jetzt
	elif jetzt - maxi(genutzt, maxi(name_bis, frei_ab)) > ZURUECK_MS:
		wahl = 0


func _in_hand(p: Node, k: String) -> void:
	var arbeitet: bool = p.hammer_t > 0.0 or (p.is_local() and main.build_mode)
	var affe: bool = main.schleichen.haelt(p.peer_id)  # hat einen Affenschwanz in der Hand
	p.tool_pivot.visible = (k == "" or arbeitet) and not affe and not p.haende_voll() and not main.funktionen.stimmung.wach.wer.has(p.peer_id)
	var ist: bool = k != "" and k != "#waffe" and k != "gitarre" and not arbeitet and not affe and not main.rauchen.zeigt(p.peer_id, k)  # Gitarre: gitarre.gd hält sie mit beiden Händen
	_modell(p.arm_r, k if ist else "", Vector3(0, -0.5, -0.12), 0.3, Vector3(PI / 2, 0, 0))
	if p.view_pivot:
		var klopft: bool = main.affen and main.affen.klopft()
		p.vtool.visible = p.tool_pivot.visible and not klopft
		p.hand.visible = (k != "#waffe" or arbeitet) and not klopft   # die Waffe hat ihre eigene Hand (affen.gd)
		var isst: bool = main.haende and main.haende.anim == "essen"
		_modell(p.view_pivot, k if ist and not isst else "", Vector3(0, 0.0, -0.05), 0.26, Vector3(0.1, 0.6, 0))


func _modell(an: Node3D, k: String, pos: Vector3, gr: float, dreh: Vector3) -> void:
	var mi := an.get_node_or_null("LeisteHand") as MeshInstance3D
	if mi == null:
		if k == "":
			return
		mi = MeshInstance3D.new()
		mi.name = "LeisteHand"
		mi.position = pos
		mi.rotation = dreh
		an.add_child(mi)
	mi.visible = k != ""
	if k != "" and str(mi.get_meta("k", "")) != k:
		mi.set_meta("k", k)
		main.item_modell(mi, k, gr)


# ---------------------------------------------------------------- Zeichnen

func feld(i: int) -> Rect2:
	var n := plaetze.find(i)
	return Rect2(n * BREIT + 2, 0, BREIT - 4, HOCH) if n >= 0 else Rect2()


## [Titel, Text] fürs Erklär-Kärtchen (hud2.gd), wenn die Maus drüber ist
func erklaeren(i: int) -> Array:
	if i == 0:
		return [main.tool_name(), "Damit fällst du Bäume. Linksklick: hacken."]
	if i == 1:
		if not hat_waffe():
			return ["Waffe", "Gegen freche Affen. Die erste schmiedest du ab Zone %d in der Schmiede." % int(main.WEAPONS[0].zone)]
		return [_waffen_name(), "Gegen freche Affen. Linksklick: benutzen. Nochmal [2]: wechseln."]
	var k := item(i)
	if k == "":
		return ["Freier Platz", "Neue Sachen legen sich von allein hinein. Umlegen: im Rucksack auf eine Sache zeigen und die Zahl drücken."]
	return ["%s  x%d" % [tr(main.ITEMS[k].name), menge(k)], str(main.ITEMS[k].use)]


func _waffen_name() -> String:
	var a: String = main.affen.hand if main.affen else ""
	return str(main.affen.WZ[a].name) if a != "" else str(main.WEAPONS[maxi(main.weapon_level - 1, 0)].name)


func _bild(i: int) -> Texture2D:
	if i == 0:
		return main.icon_tex("tool%d" % main.tool_m(main.tool_tier()))
	if i == 1:
		var a: String = main.affen.hand if main.affen else ""
		return main.icon_tex("af_" + a) if a != "" else main.icon_tex(str(main.WEAPONS[maxi(main.weapon_level - 1, 0)].model).to_lower())
	return main.icon_tex("item_" + item(i)) if item(i) != "" else null


func _malen() -> void:
	var f: Font = main.font_bold
	var jetzt := Time.get_ticks_msec()
	for i in plaetze:
		var r := feld(i)
		var h := float(jetzt - int(huepfer.get(i, -9999))) / 350.0
		if h < 1.0 and finger < 0:
			r.position.y -= sin(h * PI) * 12.0
		if i == wahl:
			r = r.grow(3)
		var belegt := voll(i)
		bar.draw_style_box(main.guistil.leiste_sb(i == wahl) if belegt or i == wahl else main.guistil.leer_sb(), r)
		var bild := _bild(i)
		if bild:
			main.guistil.bild_eng(bar, bild, r.grow(-8.0), Color.WHITE if belegt else Color(0.4, 0.36, 0.32, 0.45))
		if not main.mobile and belegt:  # am Handy tippt man das Feld an
			main.guistil.kappe(bar, r.position + Vector2(-4, -5), str(i + 1))
		if i >= ERSTE and belegt and main.rauchen.brennt(main._my_id()) == item(i):  # brennt: so viel ist noch übrig
			var br: float = (r.size.x - 14.0) * main.rauchen.rest(main._my_id())
			bar.draw_rect(Rect2(r.position.x + 7, r.position.y + 21, r.size.x - 14, 4), Color(0.1, 0.05, 0.02, 0.7))
			bar.draw_rect(Rect2(r.position.x + 7, r.position.y + 21, br, 4), Color(0.97, 0.95, 0.88))
			bar.draw_rect(Rect2(r.position.x + 5 + br, r.position.y + 20, 5, 6), Color(1, 0.45, 0.1))
		if i >= ERSTE and menge(item(i)) > 0:
			var t := str(menge(item(i)))
			var b := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			var p := r.end - Vector2(b + 6, 6)
			bar.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(0.1, 0.05, 0.02))
			bar.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	if jetzt < name_bis:
		var a := clampf(float(name_bis - jetzt) / 400.0, 0.0, 1.0)
		var k := item_dran()
		var zeile: String = tr(main.tool_name()) if wahl == 0 else (tr(_waffen_name()) if wahl == 1 else "%s: %s" % [tr(main.ITEMS[k].name), tr(str(main.ITEMS[k].use))] if k != "" else "")
		if wahl > 0 and zeile != "" and not main.mobile:
			zeile += "   " + tr("(Linksklick)")
		var pos := Vector2(-150, -14)
		if main.mobile and main.faehig.slots.keys().any(func(s): return main.faehig.stufe(s) > 0):
			pos.y -= (main.faehig.FINGER + 12.0) / bar.scale.y  # über den Fähigkeiten
		bar.draw_string_outline(f, pos, zeile, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x + 300, 18, 8, Color(0.08, 0.04, 0.02, a))
		bar.draw_string(f, pos, zeile, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x + 300, 18, Color(1, 0.96, 0.85, a))


# ---------------------------------------------------------------- Prüfen (main.selftest)

func selbsttest() -> Array:
	var f := []
	var inv0: Dictionary = main.my_inv
	var cfg0: Array = main.cfg.leiste
	main.cfg.leiste = ["", "", "", "", "", "", ""]
	main.my_inv = {"kokos": 2, "zigarre": 1, "juwel": 3}
	inventar(main.my_inv, {})
	if platz_von("kokos") != ERSTE or platz_von("zigarre") != ERSTE + 1 or platz_von("juwel") != -1:
		f.append("leiste-füllen")
	legen("zigarre", ERSTE)
	if platz_von("zigarre") != ERSTE or platz_von("kokos") != ERSTE + 1:
		f.append("leiste-tauschen")
	wahl = 0
	rad(-1)
	if item_dran() != "kokos":
		f.append("leiste-rad")
	main.my_inv = {}
	frei_ab = 0
	_process(0.0)
	if wahl != 0:
		f.append("leiste-leer")
	# Handy: nur Belegtes, und unter dem Finger rückt nichts
	if main.mobile:
		main.my_inv = {"kokos": 2}
		main.cfg.leiste = ["", "kokos", "zigarre", "", "", "", ""]
		finger = -1
		ruhe_bis = 0
		anpassen()
		if not plaetze.has(ERSTE + 1) or plaetze.has(ERSTE) or plaetze.has(ERSTE + 2):
			f.append("leiste-belegt %s" % [plaetze])
		var vorher := plaetze.duplicate()
		var ort := bar.position
		finger = 1
		main.my_inv = {"kokos": 2, "zigarre": 1}
		anpassen()
		if plaetze != vorher or bar.position != ort:
			f.append("leiste-springt")
		finger = -1
		anpassen()
		if not plaetze.has(ERSTE + 2):
			f.append("leiste-neu")
	main.my_inv = inv0
	main.cfg.leiste = cfg0
	main._save_settings()
	return f
