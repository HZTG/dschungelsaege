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
	var g: Node = main.guistil
	var ob: Node = main.overlay_body
	var me: int = main._my_id()
	var c: int = main.carry.get(me, 0)
	var wa := wert_alle()
	var zwei: GridContainer = g.raster(ob)
	var kh: PanelContainer = g.kachel(zwei, "st_holzlager", main.guistil.GOLD, "Holz", "Wert in der Sägemühle: [b]%s Geld[/b]" % main.fmt(float(main.carry_val.get(me, 0.0)) * main.mill_mult() * main.money_mult()), [])
	g.balken(g.spalte(kh), c, main.bag_cap(), "%d / %d" % [c, main.bag_cap()], Color(0.95, 0.68, 0.22))
	g.kachel(zwei, "item_juwel", main.guistil.GOLD, "%d Wertsachen" % int(wa[0]), "Zusammen: [b]%s Geld[/b]" % main.fmt(float(wa[1])), [["Alle verkaufen", true, func(): req_alles.rpc_id(1)]] if int(wa[0]) > 0 else [], "card_max" if int(wa[0]) > 0 else "card_off")
	var keys := []
	for nur_essen in [true, false]:  # erst was man benutzt, dann was man verkauft
		for key in main.ITEMS:
			if int(main.my_inv.get(key, 0)) > 0 and (main.ITEMS[key].use != "") == nur_essen:
				keys.append(key)
	if keys.is_empty():
		g.kachel(ob, "item_banane", main.guistil.GOLD, "Sonst noch leer", "Früchte fallen aus Baumkronen. Fische gibt es am Angelteich.", [], "card_off")
		return
	var near_fire: bool = main.local_player != null and main.local_player.global_position.distance_to(main.FIRE_POS) < 8.0
	var teil := -1
	var grid: GridContainer
	for key in keys:
		var n: int = main.my_inv.get(key, 0)
		var it: Dictionary = main.ITEMS[key]
		if int(it.use == "") != teil:
			teil = int(it.use == "")
			g.leiste(ob, "Zum Verkaufen" if teil else "Zum Benutzen")
			grid = g.raster(ob, 3)
		var hk: int = main.hotbar.platz_von(key)
		var val: float = main.item_value(key)
		var t := ""
		if it.use != "":
			t = it.use + ("\nTaste [b]%d[/b]" % (hk + 1) if hk >= 0 and not main.mobile else "")
		elif key == "fisch":
			t = "Am Lagerfeuer grillen" if not near_fire else "Hier kannst du ihn grillen"
		var k: PanelContainer = g.kachel(grid, "item_" + key, main.guistil.GOLD, "%d x %s" % [n, it.name], t, [])
		k.custom_minimum_size.x = 300
		var v: VBoxContainer = g.spalte(k)
		var br := HBoxContainer.new()
		br.add_theme_constant_override("separation", 8)
		if it.use != "":
			_klein(br, main.hotbar.verb(key), func(): main.hotbar.nutzen(key))
		if key == "fisch" and near_fire:
			_klein(br, "Grillen", func(): main.req_item.rpc_id(1, key, "cook"))
		if br.get_child_count() > 0:
			v.add_child(br)
		else:
			br.free()
		g.absatz(v, "Verkaufen: je [b]%s[/b]" % main.fmt(val), 16)
		var sr := HBoxContainer.new()
		sr.add_theme_constant_override("separation", 6)
		v.add_child(sr)
		for m in [1, 10, -1]:
			if (m == 10 and n < 11) or (m == -1 and n < 2):
				continue
			var cnt: int = n if m == -1 else m
			_klein(sr, "Alle" if m == -1 else str(m), func(): req_verkauf.rpc_id(1, key, cnt))


func _klein(parent: Node, text: String, cb: Callable) -> void:
	var b: Button = main._btn(parent, text, true, cb)
	b.theme_type_variation = "SmallButton"
	b.custom_minimum_size = Vector2(56, 40)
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
	_viel(s, n)


@rpc("any_peer", "call_local", "reliable")
func req_alles(behalten := []) -> void:  # Update 162: was ein Schloss hat, bleibt liegen
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var mine: Dictionary = main.inv.get(s, {})
	var sum := 0.0
	var n := 0
	for k in mine.keys():
		if main.ITEMS.has(k) and int(mine[k]) > 0 and not k in behalten and (main.ITEMS[k].use == "" or not behalten.is_empty()):
			sum += main.item_value(k) * int(mine[k])
			n += int(mine[k])
			mine[k] = 0
	if n <= 0:
		return
	main.money += sum
	main._send_inv(s)
	main._send_team(0, "%s verkauft %d Wertsachen auf einmal: +%s" % [main._pname(s), n, main.fmt(sum)])
	_viel(s, n)


func _viel(s: int, n: int) -> void:
	if n >= 20 and main.funktionen:
		main.funktionen.lustig.geben("sorge", main._pname(s))


# ---------------------------------------------------------------- Werte

func fill_werte() -> void:
	var g: Node = main.guistil
	var ob: Node = main.overlay_body
	var me: int = main._my_id()
	var free: int = main.pstat_free(me)
	g.kachel(ob, "f_stern", main.guistil.GOLD, "%d freie Punkte" % free if free != 1 else "1 freier Punkt", "Klick unten auf [b]+[/b]. Jedes Team-Level gibt 1 neuen Punkt." if free > 0 else "Alles verteilt. Das nächste Team-Level gibt 1 neuen Punkt.", [], "card_max" if free > 0 else "card")
	var grid: GridContainer = g.raster(ob)
	for d in main.PSTATS:
		var k: String = d[0]
		var lv: int = main.ps(me, k)
		var mx := int(d[3])
		var t := "Jetzt: [color=#2f7a1f][b]+%s[/b][/color]" % (STAT_SUM[k] % (lv * int(STAT_PER[k]))) if lv > 0 else "Jeder Punkt: +%s" % (STAT_SUM[k] % int(STAT_PER[k]))
		var c: PanelContainer = g.kachel(grid, STAT_ICON[k], main.guistil.GOLD, d[1], t, [["+", free > 0 and lv < mx, func(): main.req_stat.rpc_id(1, k)]], "card_max" if lv >= mx else "card", -1, true)
		var b: Button = c.find_children("*", "Button", true, false)[0]
		b.custom_minimum_size = Vector2(56, 56)
		b.add_theme_font_size_override("font_size", 28)
		g.balken(g.spalte(c), lv, mx, "%d / %d" % [lv, mx])
	var alv := int(main.prog.get("axe_lvl", 0))
	var ac: PanelContainer = g.kachel(grid, "tool%d" % main.tool_m(main.tool_tier()), main.guistil.GOLD, "Axt \"%s\"  ·  Level %d" % [g.roh(str(main.prog.get("axe_name", "Berta"))), alv + 1], "[color=#2f7a1f][b]+%d %% Schaden[/b][/color]" % (alv * 3), [])
	g.balken(g.spalte(ac), float(main.prog.get("axe_xp", 0.0)), main.axe_need(alv), "", Color(0.95, 0.68, 0.22))
	g.leiste(ob, "Rollen: werden von selbst besser" + ("  ·  du bist %s" % main.main_role(me) if main.main_role(me) != "" else ""))
	var rg: GridContainer = g.raster(ob)
	for d in main.ROLES:
		var lv: int = main.role_lvl(me, d[0])
		var nx: Array = main.role_next(me, d[0])
		var voll: bool = lv >= main.ROLE_MAX
		var c: PanelContainer = g.kachel(rg, d[4], Color(0.6, 0.85, 0.5), "%s  %d / %d" % [d[1], lv, main.ROLE_MAX], (str(d[3]).replace("+1 %", "+%d %%" % lv).replace("+3 %", "+%d %%" % (3 * lv)) if lv > 0 else "Pro Stufe: " + str(d[3])) + ("  ·  %s" % main.zunft.stufe_name(lv) if main.zunft and lv > 0 else ""), [])  # Update 113
		g.balken(g.spalte(c), 1.0 if voll else float(nx[0]), 1.0 if voll else float(nx[1]))
	g.leiste(ob, "Holz-Meister: jeder Stern = +5 % Wert")
	var mg := _grid(g.blatt(ob), 4, 14)
	for z in range(1, main.unlocked_zone + 1):
		var n := int(main.prog.get("mast", {}).get(str(z), 0))
		var st: int = main.mastery_stars(z)
		var t := _vbox(mg, 0)
		t.custom_minimum_size = Vector2(160, 0)
		g._label(t, str(main.ZONES[z].wood), 17, main.guistil.INK, true)
		g._label(t, "★".repeat(st) + "☆".repeat(5 - st), 20, Color(0.75, 0.45, 0.02), true)
		if st < main.MASTERY_STEPS.size():
			g.balken(t, n, main.MASTERY_STEPS[st], "", Color(0.95, 0.68, 0.22))
