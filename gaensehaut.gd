extends Node
## Update 81 "Fortschritt mit Gaensehaut" (Adrian: "progression soll sich besonderer anfuehlen",
## "upgrades sollen sich besser anfuehlen ... glücksgefühle ... aber nicht zu schnell vorran"):
## - Banner bei besonderen Momenten (Zone, Meister, jede 5. Stufe), normale Stufen nur eine kleine Zeile (Update 147)
## - Probeschlag: der erste Schlag nach einer neuen Axt-Stufe zeigt alt gegen neu
## - Zonen-Tor-Zeremonie: Fanfare, Feuerwerk, neue Holzart und ihr Wert
## - Gluecks-Karten bei jedem 5. Upgrade-Level und jeder neuen Zone: 3 verdeckte Karten, eine ziehen,
##   danach werden alle aufgedeckt. Nur kleine Sachen (Fruechte, Juwel, kurzer Buff), kein schnellerer Fortschritt.

var main: Node
var headless := false
var queue: Array = []
var busy := false
var probe_alt := -1.0
var karten: Array = []        # Client: meine 3 Karten (Schluessel), leer = keine offen
var gezogen := -1
var war_offen := false
var pending := {}             # Host: peer -> [3 Schluessel]

const KARTEN := {
	"gold": {"name": "Goldene Frucht", "text": "Doppeltes Geld fürs Team, 30 s", "item": "gold", "n": 1, "icon": "item_gold"},
	"juwel": {"name": "Tempel-Juwel", "text": "Ein funkelndes Juwel", "item": "juwel", "n": 1, "icon": "item_juwel"},
	"goldfisch": {"name": "Goldfisch", "text": "Wertvoll beim Händler", "item": "goldfisch", "n": 1, "icon": "item_goldfisch"},
	"eis": {"name": "Eiskristall", "text": "Doppelt so stark hacken, 3 Min", "item": "eiskristall", "n": 1, "icon": "item_eiskristall"},
	"sporen": {"name": "Leuchtsporen", "text": "+1 Stamm pro Baum, 4 Min", "item": "sporen", "n": 1, "icon": "item_sporen"},
	"melonen": {"name": "3 Melonen", "text": "Je 60 s doppelt hacken", "item": "melone", "n": 3, "icon": "item_melone"},
	"schwung": {"name": "Glücks-Schwung", "text": "+15 % Schaden, 4 Min", "buff": "karte", "sek": 240.0, "icon": "t_krit"},
}


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


# ---------------------------------------------------------------- Banner

func banner(titel: String, unter: String, zeile: String, farbe: Color, icon: String, ton := "buy") -> void:
	if headless:
		return
	if queue.size() >= 3:  # nie eine lange Schlange alter Meldungen
		queue.pop_front()
	queue.append([titel, unter, zeile, farbe, icon, ton])
	if not busy:
		_naechstes()


func _naechstes() -> void:
	if queue.is_empty() or main.ui_root == null:
		busy = false
		return
	busy = true
	while main.overlay_kind != "":  # Update 147 (Adrian: "im Weg, wenn man was drücken will"): nie über einem offenen Fenster
		await get_tree().create_timer(0.3).timeout
	var d: Array = queue.pop_front()
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.12, 0.05, 0.95)
	sb.border_color = d[3]
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 6
	sb.content_margin_left = 16
	sb.content_margin_right = 18
	sb.content_margin_top = 7
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	p.add_child(r)
	if str(d[4]) != "":
		var ic := TextureRect.new()
		ic.texture = main.icon_tex(d[4])
		ic.custom_minimum_size = Vector2(48, 48)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.add_child(ic)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(v)
	var t: Label = main._lbl(v, 25, d[3])
	t.text = d[0]
	t.add_theme_font_override("font", main.font_bold)
	if str(d[1]) != "":
		main._lbl(v, 17, Color(1, 0.95, 0.85)).text = d[1]
	if str(d[2]) != "":
		main._lbl(v, 17, Color(0.55, 1, 0.5)).text = d[2]
	for c in p.find_children("*", "Control", true, false):  # sonst fängt das Banner den Mausklick ab
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.ui_root.add_child(p)
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.offset_top = 84.0 + (main.tutor.platz_alt if main.tutor else 0.0)
	await get_tree().process_frame
	if not is_instance_valid(p):
		_naechstes()
		return
	p.offset_left = -p.size.x * 0.5
	p.offset_right = p.size.x * 0.5
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2(0.2, 0.2)
	main.play_sfx(d[5], null, 0.0)
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2(1.05, 1.05), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "scale", Vector2.ONE, 0.12)
	tw.tween_property(p, "modulate", Color(1.4, 1.3, 1.0), 0.12)
	tw.tween_property(p, "modulate", Color.WHITE, 0.25)
	tw.tween_interval(1.8)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(p, "position:y", p.position.y - 30.0, 0.35)
	tw.tween_callback(func():
		p.queue_free()
		_naechstes())


# ---------------------------------------------------------------- Momente (Host ruft per rpc)

## "+8 % Schaden" -> 8.0 und die Einheit, damit man Gesamt vorher/nachher zeigen kann
static func zahl(desc: String) -> Array:
	var re := RegEx.new()
	re.compile("([+-]?[0-9]+(?:\\.[0-9]+)?)\\s*(%|x|s\\b|m\\b)?")
	var m := re.search(desc)
	if m == null:
		return []
	return [float(m.get_string(1)), m.get_string(2)]


static func gesamt(z: Array, lvl: int) -> String:
	var v: float = float(z[0]) * lvl
	var s := ("%d" % int(round(v))) if absf(v - round(v)) < 0.01 else ("%.2f" % v).rstrip("0")
	return ("+" if v > 0 else "") + s + (str(z[1]) if str(z[1]) in ["", "x"] else " " + str(z[1]))


@rpc("authority", "call_local", "reliable")
func upg_moment(k: String, lvl: int) -> void:
	if not main.UPGRADES.has(k):
		return
	var d: Array = main.UPGRADES[k]
	var z := zahl(str(d[2]))
	var zeile := "Insgesamt: %s  →  %s" % [gesamt(z, lvl - 1), gesamt(z, lvl)] if not z.is_empty() else str(d[2])
	var meilen := lvl % 5 == 0 or lvl >= int(d[4])
	if not meilen:  # normale Stufe: nur Ton, die kleine Zeile kommt schon als Team-Meldung
		main.play_sfx("buy", null, 0.0)
		return
	banner("%s  Stufe %d!" % [d[1], lvl] if lvl < int(d[4]) else "%s  MEISTER!" % d[1], "Meilenstein! Jeder darf eine Glückskarte ziehen." if lvl % 5 == 0 else "", zeile,
		Color(1, 0.8, 0.25), str(d[3]), "perfekt")


@rpc("authority", "call_local", "reliable")
func probe(alt: float, name: String, stufe: int) -> void:
	probe_alt = alt
	if stufe % 5 != 1:  # der Probeschlag zeigt alt gegen neu, ein Banner gibt es nur für eine neue Axt
		main.play_sfx("perfekt", null, 0.0)
		main.notify_local("%s  Stufe %d:  Schaden %s  →  %s" % [name, stufe, main.fmt(alt), main.fmt(main.tool_dmg())])
		return
	banner("NEU: %s!" % name, "Probier sie gleich aus!", "Schaden %s  →  %s" % [main.fmt(alt), main.fmt(main.tool_dmg())], Color(1, 0.75, 0.3), "tool%d" % main.tool_m(main.tool_tier()), "perfekt")


## aus main.hit_fx: der erste Schlag nach dem Kauf
func probeschlag(pos: Vector3, dmg: float) -> bool:
	if probe_alt <= 0.0:
		return false
	main.float_text(pos + Vector3(0, 0.6, 0), "PROBESCHLAG!  %s  (vorher %s)" % [main.fmt(dmg), main.fmt(probe_alt)], Color(1, 0.8, 0.2), 84)
	main.play_sfx("perfekt", pos, 0.0, 1.335)
	if main.local_player:
		main.local_player.shake(0.3)
	probe_alt = -1.0
	return true


@rpc("authority", "call_local", "reliable")
func zone_moment(z: int) -> void:
	if z < 1 or z >= main.ZONES.size():
		return
	var zd: Dictionary = main.ZONES[z]
	banner("ZONE %d IST FREI!" % z, str(zd.name), "%s: %s pro Stamm  (vorher %s)" % [zd.wood, main.fmt(main.zone_value(z)), main.fmt(main.zone_value(z - 1))],
		Color(1, 0.85, 0.3), "tool0", "fanfare")
	if main.local_player and not headless:
		for i in 3:
			get_tree().create_timer(0.35 * i).timeout.connect(func(): main._firework_launch(main.local_player.global_position + Vector3(randf_range(-3, 3), 1.2, randf_range(-3, 3))))


# ---------------------------------------------------------------- Glueckskarten

## Host: jeder Spieler bekommt 3 verdeckte Karten
func karten_start() -> void:
	if not multiplayer.is_server():
		return
	var peers: Array = [1] + Array(multiplayer.get_peers())
	for pid in peers:
		main._give(pid, "glueck", 1)
		karten_auslegen(pid)


## Host: drei Karten hinlegen. Weggedrückte liegen beim nächsten Mal genauso wieder da.
func karten_auslegen(pid: int) -> void:
	if not pending.has(pid):
		var keys: Array = KARTEN.keys()
		keys.shuffle()
		pending[pid] = keys.slice(0, 3)
	karten_zeigen.rpc_id(pid)


@rpc("authority", "call_local", "reliable")
func karten_zeigen() -> void:
	karten = ["?", "?", "?"]
	gezogen = -1
	war_offen = false
	if not headless and main.overlay_kind != "" and main.overlay_kind != "karten":
		main.notify_local("Glückskarten warten auf dich, sobald du das Fenster schließt!")


## Karten öffnen, sobald kein anderes Fenster offen ist. Wer sie wegdrückt, hat sie im Rucksack.
func _process(_d: float) -> void:
	if headless or main == null or not main.in_game or not offen():
		return
	if main.overlay_kind == "karten":
		war_offen = true
	elif war_offen and not "…" in karten:
		weglegen()
		main.notify_local("Die Glückskarte liegt im Rucksack [Tab]. Zieh sie, wann du magst!")
	elif main.overlay_kind == "" and not war_offen:
		main.open_overlay("karten")


func weglegen() -> void:
	karten = []
	war_offen = false


@rpc("any_peer", "call_local", "reliable")
func req_karte(i: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var da: int = int(main.inv.get(s, {}).get("glueck", 0))
	if not pending.has(s) or da <= 0 or i < 0 or i > 2:
		return
	main.inv[s]["glueck"] = da - 1
	main._send_inv(s)
	var opts: Array = pending[s]
	pending.erase(s)
	var c: Dictionary = KARTEN[opts[i]]
	if c.has("item"):
		main._give(s, c.item, int(c.n))
	else:
		main.buffs[s] = main.buffs.get(s, {})
		main.buffs[s][c.buff] = Time.get_ticks_msec() / 1000.0 + float(c.sek)
		main._send_inv(s)
	main._send_team(0, "%s zieht die Glückskarte: %s!" % [main._pname(s), c.name])
	karte_auf.rpc_id(s, i, opts)


@rpc("authority", "call_local", "reliable")
func karte_auf(i: int, opts: Array) -> void:
	karten = opts
	gezogen = i
	main.play_sfx("fanfare" if opts[i] in ["juwel", "goldfisch", "gold"] else "perfekt")
	if main.overlay_kind == "karten":
		main._fill_overlay()
	get_tree().create_timer(3.5).timeout.connect(func():
		if main.overlay_kind == "karten" and gezogen >= 0:
			main.open_overlay("")
			karten = [])


func offen() -> bool:
	return not karten.is_empty() and gezogen < 0


func fill() -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "GLÜCKSKARTEN"
	var body: VBoxContainer = main.overlay_body
	if karten.is_empty():
		g.kachel(body, "f_karten", main.guistil.GOLD, "Gerade keine Karten da", "Schau später wieder vorbei.", [], "card_off")
		return
	if gezogen >= 0:
		g.leiste(body, "Glückwunsch! Das lag auf dem Tisch")
	else:
		var n: int = int(main.my_inv.get("glueck", 0))
		g.leiste(body, "Keine Zeit? Schließen, die Karte wartet im Rucksack%s" % (" (%d Stück)" % n if n > 1 else ""))
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 24)
	body.add_child(r)
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(210, 280)
		r.add_child(b)
		var k: String = str(karten[i])
		var mein := i == gezogen
		var sb: StyleBoxFlat = g.kachel_sb("card_max" if mein else ("card_off" if gezogen >= 0 else "card"))
		if mein:
			sb.border_color = Color(1.0, 0.75, 0.15)
			sb.set_border_width_all(7)
		for st in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, sb)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		if KARTEN.has(k):
			var c: Dictionary = KARTEN[k]
			var med: Control = g.medaillon(c.icon, main.guistil.GOLD, 110)
			med.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(med)
			for z in [[c.name, 20, true], [c.text, 17, false]]:
				var l: Label = g._label(v, z[0], z[1], main.guistil.INK, z[2])
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.disabled = not mein
		else:
			var med: Control = g.medaillon("f_karten", main.guistil.GOLD, 130)
			med.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(med)
			g._label(v, "?" if k == "?" else "...", 46, main.guistil.INK, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.disabled = k != "?"
			var ii := i
			b.pressed.connect(func():
				karten[ii] = "…"
				req_karte.rpc_id(1, ii))
		if gezogen >= 0 and k != "?":  # umdrehen
			b.pivot_offset = Vector2(105, 140)
			b.scale = Vector2(0.0, 1.0)
			var tw := b.create_tween()
			tw.tween_interval(0.15 * i + (0.0 if mein else 0.4))
			tw.tween_property(b, "scale", Vector2(1.08 if mein else 1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK)
