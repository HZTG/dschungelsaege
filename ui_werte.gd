extends Node
## Update 75 "Schoene Menues", Teil 1 (Adrian: "sachen in mengen verkaufen, das werte menue ist arsch, alles was ein gui hat bessermachen"):
## Rucksack als Kachel-Raster mit Mengen-Verkauf (1 / 10 / alle) und "Alle Wertsachen verkaufen".
## Werte als Uebersicht: oben was du insgesamt hast, darunter 5 Attribut-Kacheln mit grossem [+],
## Rollen und Lieblingsaxt nebeneinander, Meisterschaft als kleines Holz-Raster.

var main: Node

const STAT_ICON := {"kraft": "tool3", "tragen": "st_rucksack", "tempo": "item_stiefel", "haendler": "st_muehle", "glueck": "t_gold"}
const STAT_SUM := {"kraft": "%d %% Schaden", "tragen": "%d Plätze mehr", "tempo": "%d %% schneller", "haendler": "%d %% mehr Geld", "glueck": "%d %% Extra-Stamm"}
const STAT_PER := {"kraft": 5, "tragen": 1, "tempo": 3, "haendler": 3, "glueck": 3}
const GOLD := Color(1, 0.82, 0.3)


func _icon(parent: Node, name: String, sz: int) -> TextureRect:
	var ic := TextureRect.new()
	ic.texture = main.icon_tex(name)
	ic.custom_minimum_size = Vector2(sz, sz)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parent.add_child(ic)
	return ic


func _bar(parent: Node, v: float, mx: float, fill: String, h := 14) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = maxf(1.0, mx)
	b.value = v
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main._bar_fill(b, fill)
	parent.add_child(b)
	return b


func _grid(parent: Node, cols: int, gap := 10) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap)
	parent.add_child(g)
	return g


func _vbox(parent: Node, sep := 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(v)
	return v


# ---------------------------------------------------------------- Rucksack

func wert_alle() -> Array:
	var sum := 0.0
	var n := 0
	for key in main.ITEMS:
		var c: int = main.my_inv.get(key, 0)
		if c > 0 and main.ITEMS[key].use == "":
			sum += main.item_value(key) * c
			n += c
	return [n, sum]


func fill_rucksack() -> void:
	var ob: Node = main.overlay_body
	var me: int = main._my_id()
	var head: PanelContainer = main._card(ob)
	var hr: HBoxContainer = main._row(head)
	var bi := TextureRect.new()
	bi.texture = load("res://ui/bag.png")
	bi.custom_minimum_size = Vector2(48, 48)
	bi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hr.add_child(bi)
	var hv := _vbox(hr, 2)
	var c: int = main.carry.get(me, 0)
	main._lbl(hv, 20, main.INK).text = "Holz: %d / %d Stämme" % [c, main.bag_cap()]
	_bar(hv, c, main.bag_cap(), "fill_gold", 12)
	main._lbl(hv, 14, main.INK).text = "Wert im Sägewerk: %s" % main.fmt(float(main.carry_val.get(me, 0.0)) * main.mill_mult() * main.money_mult())
	var wa := wert_alle()
	if int(wa[0]) > 0:
		var sb: Button = main._btn(hr, "Alle Wertsachen\nverkaufen  +%s" % main.fmt(float(wa[1])), true, func(): req_alles.rpc_id(1))
		sb.custom_minimum_size = Vector2(210, 60)
	var keys := []
	for key in main.ITEMS:
		if int(main.my_inv.get(key, 0)) > 0:
			keys.append(key)
	if keys.is_empty():
		main._lbl(ob, 17, Color(0.95, 0.9, 0.75)).text = "Noch leer. Früchte fallen aus Baumkronen, Affen und Tempeln. Fische gibt es am Angelteich."
		return
	var near_fire: bool = main.local_player != null and main.local_player.global_position.distance_to(main.FIRE_POS) < 8.0
	var grid := _grid(ob, 3)
	for key in keys:
		var n: int = main.my_inv.get(key, 0)
		var it: Dictionary = main.ITEMS[key]
		var card: PanelContainer = main._card(grid, "card")
		card.custom_minimum_size = Vector2(250, 0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := _vbox(card, 6)
		var top: HBoxContainer = main._row(v)
		_icon(top, "item_" + key, 60)
		var tv := _vbox(top, 0)
		main._lbl(tv, 19, main.INK).text = it.name
		var cnt: Label = main._lbl(tv, 26, Color(0.55, 0.3, 0.08))
		cnt.text = "x%d" % n
		var hk: int = main.HOTBAR.find(key)
		var d: Label = main._lbl(v, 14, main.INK)
		d.text = (it.use + ("  [Taste %d]" % (hk + 1) if hk >= 0 else "")) if it.use != "" else ("Am Lagerfeuer grillen" if key == "fisch" else "Wertsache: verkaufen!")
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(220, 0)
		var br: HBoxContainer = main._row(v)
		if it.use != "":
			main._btn(br, "Essen", true, func(): main.req_item.rpc_id(1, key, "use")).theme_type_variation = "SmallButton"
		if key == "fisch":
			main._btn(br, "Grillen" if near_fire else "Grillen (Feuer)", near_fire, func(): main.req_item.rpc_id(1, key, "cook")).theme_type_variation = "SmallButton"
		var val: float = main.item_value(key)
		main._lbl(v, 14, Color(0.45, 0.3, 0.1)).text = "Verkaufen: je %s" % main.fmt(val)
		var sr: HBoxContainer = main._row(v)
		for m in [1, 10, -1]:
			if m == 10 and n < 10:
				continue
			if m == -1 and n < 2:
				continue
			var cnt2: int = n if m == -1 else m
			var t := ("Alle %s" % main.fmt(val * n)) if m == -1 else ("%d Stück" % m)
			var b: Button = main._btn(sr, t, true, func(): req_verkauf.rpc_id(1, key, cnt2))
			b.theme_type_variation = "SmallButton"
			if m == -1:
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


@rpc("any_peer", "call_local", "reliable")
func req_verkauf(item: String, n: int) -> void:
	if not multiplayer.is_server() or not main.ITEMS.has(item):
		return
	var s: int = main._sender()
	var have: int = main.inv.get(s, {}).get(item, 0)
	n = clampi(n, 0, have)
	if n <= 0:
		return
	var v: float = main.item_value(item) * n
	main.inv[s][item] = have - n
	main.money += v
	main._send_inv(s)
	main._send_team(0, "%s hat %d x %s verkauft: +%s" % [main._pname(s), n, main.ITEMS[item].name, main.fmt(v)])


@rpc("any_peer", "call_local", "reliable")
func req_alles() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var mine: Dictionary = main.inv.get(s, {})
	var sum := 0.0
	var n := 0
	for k in mine.keys():
		if main.ITEMS.has(k) and main.ITEMS[k].use == "" and int(mine[k]) > 0:
			sum += main.item_value(k) * int(mine[k])
			n += int(mine[k])
			mine[k] = 0
	if n <= 0:
		return
	main.money += sum
	main._send_inv(s)
	main._send_team(0, "%s verkauft %d Wertsachen auf einmal: +%s" % [main._pname(s), n, main.fmt(sum)])


# ---------------------------------------------------------------- Werte

func fill_werte() -> void:
	var ob: Node = main.overlay_body
	var me: int = main._my_id()
	var free: int = main.pstat_free(me)
	# 1. Kopf: freie Punkte + was du insgesamt hast
	var head: PanelContainer = main._card(ob, "card_max" if free > 0 else "card")
	var hr: HBoxContainer = main._row(head)
	var badge := _vbox(hr, 0)
	badge.size_flags_horizontal = Control.SIZE_FILL
	badge.custom_minimum_size = Vector2(130, 0)
	var big: Label = main._lbl(badge, 44, Color(0.75, 0.42, 0.05) if free > 0 else main.INK)
	big.text = str(free)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bl: Label = main._lbl(badge, 14, main.INK)
	bl.text = "freie Punkte" if free != 1 else "freier Punkt"
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sv := _vbox(hr, 6)
	main._lbl(sv, 18, main.INK).text = "Setz deine Punkte unten mit [+]. Jedes Team-Level gibt 1 neuen." if free > 0 else "Alles verteilt. Das nächste Team-Level bringt einen neuen Punkt."
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 6)
	sv.add_child(chips)
	var any := false
	for d in main.PSTATS:
		var lv: int = main.ps(me, d[0])
		if lv <= 0:
			continue
		any = true
		var ch: PanelContainer = main._card(chips, "card_off")
		var cr: HBoxContainer = main._row(ch)
		_icon(cr, STAT_ICON[d[0]], 22)
		main._lbl(cr, 15, main.INK).text = "+" + (STAT_SUM[d[0]] % (lv * int(STAT_PER[d[0]])))
	if not any:
		main._lbl(chips, 15, main.INK).text = "Noch keine Boni. Setz deinen ersten Punkt!"
	# 2. Attribut-Kacheln
	var grid := _grid(ob, 3)
	for d in main.PSTATS:
		var k: String = d[0]
		var lv: int = main.ps(me, k)
		var mx := int(d[3])
		var card: PanelContainer = main._card(grid, "card_max" if lv >= mx else "card")
		card.custom_minimum_size = Vector2(250, 0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := _vbox(card, 4)
		var tr: HBoxContainer = main._row(v)
		_icon(tr, STAT_ICON[k], 44)
		var tv := _vbox(tr, 0)
		main._lbl(tv, 21, main.INK).text = d[1]
		main._lbl(tv, 13, main.INK).text = "%s pro Punkt" % d[2]
		var b: Button = main._btn(tr, "+", free > 0 and lv < mx, func(): main.req_stat.rpc_id(1, k))
		b.custom_minimum_size = Vector2(52, 52)
		b.add_theme_font_size_override("font_size", 30)
		var br: HBoxContainer = main._row(v)
		_bar(br, lv, mx, "fill_green", 14)
		main._lbl(br, 15, main.INK).text = "%d/%d" % [lv, mx]
		main._lbl(v, 14, Color(0.4, 0.25, 0.06)).text = ("Jetzt: +" + STAT_SUM[k] % (lv * int(STAT_PER[k]))) if lv > 0 else "Noch nicht gelernt"
	# 3. Rollen + Lieblingsaxt nebeneinander
	var two := _grid(ob, 2)
	var rc: PanelContainer = main._card(two)
	rc.custom_minimum_size = Vector2(380, 0)
	var rv := _vbox(rc, 6)
	var rt := "Rollen (leveln von selbst)"
	if main.main_role(me) != "":
		rt += "   Titel: " + main.main_role(me)
	main._lbl(rv, 19, main.INK).text = rt
	for d in main.ROLES:
		var lv: int = main.role_lvl(me, d[0])
		var nx: Array = main.role_next(me, d[0])
		var r: HBoxContainer = main._row(rv)
		_icon(r, d[4], 34)
		var iv := _vbox(r, 0)
		main._lbl(iv, 15, main.INK).text = "%s  %d/%d   %s" % [d[1], lv, main.ROLE_MAX, str(d[3]).replace("+1 %", "+%d %%" % lv).replace("+3 %", "+%d %%" % (3 * lv))] + ("   · %s" % main.zunft.stufe_name(lv) if main.zunft and lv > 0 else "")  # Update 113
		_bar(iv, float(nx[0]) if lv < main.ROLE_MAX else 1.0, float(nx[1]) if lv < main.ROLE_MAX else 1.0, "fill_green", 10)
	var ac: PanelContainer = main._card(two)
	ac.custom_minimum_size = Vector2(300, 0)
	var av := _vbox(ac, 6)
	var alv := int(main.prog.get("axe_lvl", 0))
	main._lbl(av, 19, main.INK).text = "Lieblingsaxt \"%s\"" % str(main.prog.get("axe_name", "Berta"))
	var ar: HBoxContainer = main._row(av)
	_icon(ar, "tool%d" % main.tool_m(main.tool_tier()), 56)
	var aiv := _vbox(ar, 2)
	main._lbl(aiv, 26, Color(0.55, 0.3, 0.08)).text = "Level %d" % (alv + 1)
	main._lbl(aiv, 14, main.INK).text = "+%d %% Schaden. Lernt mit jedem Treffer." % (alv * 3)
	_bar(av, float(main.prog.get("axe_xp", 0.0)), main.axe_need(alv), "fill_gold", 12)
	# 4. Meisterschaft als Holz-Raster
	var mc: PanelContainer = main._card(ob)
	var mv := _vbox(mc, 6)
	main._lbl(mv, 19, main.INK).text = "Meisterschaft: jeder Stern = +5 % Wert für diese Holzart"
	var mg := _grid(mv, 4, 8)
	for z in range(1, main.unlocked_zone + 1):
		var n := int(main.prog.get("mast", {}).get(str(z), 0))
		var st: int = main.mastery_stars(z)
		var nxt: int = main.MASTERY_STEPS[st] if st < main.MASTERY_STEPS.size() else n
		var t := _vbox(mg, 0)
		t.custom_minimum_size = Vector2(150, 0)
		main._lbl(t, 14, main.INK).text = str(main.ZONES[z].wood)
		var sl: Label = main._lbl(t, 16, Color(0.8, 0.5, 0.05))
		sl.text = "★".repeat(st) + "☆".repeat(5 - st)
		if st < main.MASTERY_STEPS.size():
			_bar(t, n, nxt, "fill_gold", 6)
