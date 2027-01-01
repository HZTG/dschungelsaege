extends Node
## Update 75 "Schoene Menues", Teil 1 (Adrian: "sachen in mengen verkaufen, das werte menue ist arsch, alles was ein gui hat bessermachen"):
## Rucksack als Kachel-Raster mit Mengen-Verkauf (1 / 10 / alle) und "Alle Wertsachen verkaufen".
## Werte als Uebersicht: oben was du insgesamt hast, darunter 5 Attribut-Kacheln mit grossem [+],
## Rollen und Lieblingsaxt nebeneinander, Meisterschaft als kleines Holz-Raster.

var main: Node

const STAT_ICON := {"kraft": "tool3", "tragen": "st_rucksack", "tempo": "item_stiefel", "haendler": "st_muehle", "glueck": "t_gold"}
const STAT_SUM := {"kraft": "%d %% Schaden", "tragen": "%d Plätze mehr", "tempo": "%d %% schneller", "haendler": "%d %% mehr Geld", "glueck": "%d %% Chance auf einen Stamm extra"}
const STAT_PER := {"kraft": 3, "tragen": 1, "tempo": 3, "haendler": 3, "glueck": 3}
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
	main._send_team(0, "%s hat %d x %s verkauft: +%s" % [main._pname(s), n, main.sache(item, n), main.fmt(v)])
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
	g.kachel(ob, "f_stern", main.guistil.GOLD, "%d freie Punkte" % free if free != 1 else "1 freier Punkt", "Klick unten auf [b]+[/b]. Jedes Teamlevel gibt 1 neuen Punkt." if free > 0 else "Alles verteilt. Das nächste Teamlevel gibt 1 neuen Punkt.", [], "card_max" if free > 0 else "card")
	var grid: GridContainer = g.raster(ob)
	for d in main.PSTATS:
		var k: String = d[0]
		var lv: int = main.ps(me, k)
		var mx := int(d[3])
		var t := "Jetzt: [color=#2f7a1f][b]+%s[/b][/color]" % (STAT_SUM[k] % (main.stufen_prozent(main.KRAFT, lv) if k == "kraft" else lv * int(STAT_PER[k]))) if lv > 0 else "Jeder Punkt: +%s" % (STAT_SUM[k] % int(STAT_PER[k]))
		var c: PanelContainer = g.kachel(grid, STAT_ICON[k], main.guistil.GOLD, d[1], t, [["+", free > 0 and lv < mx, func(): main.req_stat.rpc_id(1, k)]], "card_max" if lv >= mx else "card", -1, true)
		var b: Button = c.find_children("*", "Button", true, false)[0]
		b.custom_minimum_size = Vector2(56, 56)
		b.add_theme_font_size_override("font_size", 28)
		g.balken(g.spalte(c), lv, mx, "%d / %d" % [lv, mx])
	var alv := int(main.prog.get("axe_lvl", 0))
	var ac: PanelContainer = g.kachel(grid, "tool%d" % main.tool_m(main.tool_tier()), main.guistil.GOLD, "Axt \"%s\"  ·  Level %d" % [g.roh(str(main.prog.get("axe_name", "Hedwig"))), alv + 1], "[color=#2f7a1f][b]+%d %% Schaden[/b][/color]" % main.stufen_prozent(main.AXT_LEVEL, alv), [])
	g.balken(g.spalte(ac), float(main.prog.get("axe_xp", 0.0)), main.axe_need(alv), "", Color(0.95, 0.68, 0.22))
	g.leiste(ob, "Rollen: werden von selbst besser" + ("  ·  du bist %s" % main.main_role(me) if main.main_role(me) != "" else ""))
	var rg: GridContainer = g.raster(ob)
	for d in main.ROLES:
		var lv: int = main.role_lvl(me, d[0])
		var nx: Array = main.role_next(me, d[0])
		var voll: bool = lv >= main.ROLE_MAX
		var c: PanelContainer = g.kachel(rg, d[4], Color(0.6, 0.85, 0.5), "%s  %d / %d" % [d[1], lv, main.ROLE_MAX], (str(d[3]).replace("+1 %", "+%d %%" % (main.stufen_prozent(1.0, lv) if d[0] == "faeller" else lv)).replace("+3 %", "+%d %%" % (3 * lv)) if lv > 0 else "Pro Stufe: " + str(d[3])) + ("  ·  %s" % main.zunft.stufe_name(lv) if main.zunft and lv > 0 else ""), [])  # Update 113
		g.balken(g.spalte(c), 1.0 if voll else float(nx[0]), 1.0 if voll else float(nx[1]))
	g.leiste(ob, "Holzmeister: jeder Stern = +5 % Wert")
	var mg := _grid(g.blatt(ob), 4, 14)
	for z in range(1, main.unlocked_zone + 1):
		var n := int(main.prog.get("mast", {}).get(str(z), 0))
		var st: int = main.mastery_stars(z)
		var t := _vbox(mg, 0)
		t.custom_minimum_size = Vector2(160, 0)
		g._label(t, str(main.ZONES[z].wood), 17, main.guistil.INK, true)
		g._label(t, "★".repeat(st) + "☆".repeat(5 - st), 20, main.guistil.GOLD, true)
		if st < main.MASTERY_STEPS.size():
			g.balken(t, n, main.MASTERY_STEPS[st], "", Color(0.95, 0.68, 0.22))
