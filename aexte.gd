## Update 60 "Aexte sammeln & schmieden" (Plan: 20+ Aexte aus Kopf, Stiel und Griff, Axt-Wand, Gravur, selbst
## schmieden im Takt, Upgrades brauchen Material, legendaere Aexte). Modelle: art/aexte.py -> models/aexte.glb.
## Jede gesammelte Axt: +1 % Schaden fuers Team. Ausgeruestete Axt (pro Spieler): eigener Bonus und man haelt sie in der Hand.
## Team-Daten in prog: aexte {id: Qualitaet}, axt_eq {Name: id}, axt_grav {id: Gravur}.
extends Node

var main: Node
const GLB := "res://models/aexte.glb"
const Q_NAME := {1.0: "Normal", 1.2: "Gut", 1.4: "Meisterhaft"}
const SAMMEL := [
	{"n": "Kiefern-Beil", "src": "schmied", "cost": {"harz": 5}, "p": {"dmg": 0.05}},
	{"n": "Kupfer-Beil", "src": "schmied", "cost": {"harz": 3, "kupfer": 4}, "p": {"geld": 0.05}},
	{"n": "Bart-Berta", "src": "schmied", "cost": {"harz": 10, "kupfer": 3}, "p": {"dmg": 0.08}},
	{"n": "Harz-Hacker", "src": "schmied", "cost": {"harz": 25}, "p": {"krit": 0.3}},
	{"n": "Obsidian-Spalter", "src": "schmied", "cost": {"obsidian": 4}, "p": {"dmg": 0.12}},
	{"n": "Glut-Doppelaxt", "src": "schmied", "cost": {"gluterz": 5, "obsidian": 2}, "p": {"krit": 0.5}},
	{"n": "Eisenbart", "src": "schmied", "cost": {"eisen": 6}, "p": {"dmg": 0.1}},
	{"n": "Bernstein-Sichel", "src": "schmied", "cost": {"bernstein": 2, "harz": 15}, "p": {"geld": 0.1}},
	{"n": "Kristall-Sichel", "src": "schmied", "cost": {"kristall": 4}, "p": {"krit": 0.6}},
	{"n": "Kupfer-Wikinger", "src": "schmied", "cost": {"kupfer": 12, "eisen": 4}, "p": {"dmg": 0.14}},
	{"n": "Gold-Wikinger", "src": "schmied", "cost": {"juwel": 2, "eisen": 6}, "p": {"geld": 0.15}},
	{"n": "Mond-Beil", "src": "schmied", "cost": {"kristall": 6, "juwel": 1}, "p": {"krit": 0.8}},
	{"n": "Boss-Brecher", "src": "drop", "p": {"dmg": 0.15}},
	{"n": "Goldener Bart", "src": "drop", "p": {"geld": 0.12}},
	{"n": "Lava-Schnitter", "src": "drop", "p": {"dmg": 0.18}},
	{"n": "Dschungel-Zahn", "src": "drop", "p": {"krit": 0.7}},
	{"n": "Raetsel-Beil", "src": "puzzle", "p": {"dmg": 0.06, "geld": 0.08}},
	{"n": "Ent-Spalter", "src": "ent", "p": {"dmg": 0.25}},
	{"n": "Ur-Axt", "src": "saison", "p": {"dmg": 0.2, "krit": 0.5}},
	{"n": "Weltenbaum-Axt", "src": "mega", "p": {"dmg": 0.3, "geld": 0.2}},
]
const SRC_TEXT := {"drop": "Fällt manchmal aus Boss-Bäumen", "puzzle": "In den Puzzle-Truhen (4 Truhen knacken)", "ent": "Legendär: vom Wald-Ent",
	"saison": "Legendär: beim Start einer neuen Saison am Ur-Altar", "mega": "Legendär: wer den Mega-Baum fällt"}
const FORGE_HITS := 5

var tab := 0
var forge_id := -1            # Schmieden laeuft (lokal)
var forge_t := 0.0
var forge_hits: Array = []
var forge_bar: Control
var forge_needle: ColorRect
var forge_zone: ColorRect
var forge_lbl: Label
var wall_nodes: Array = []    # Axt-Waende (Node3D), Aexte haengen dran


func owned() -> Dictionary:
	return main.prog.get("aexte", {})


func has(id: int) -> bool:
	return owned().has(str(id))


func quality(id: int) -> float:
	return float(owned().get(str(id), 1.0))


func eq_of(pname: String) -> int:
	var id := int(main.prog.get("axt_eq", {}).get(pname, -1))
	return id if id >= 0 and has(id) else -1


## Update 115: in der Hand liegt die eigene Beute-Axt (beute.gd); Sammler-Äxte hängen nur noch an der Wand (+1 % Team)
func hand_modell(pname: String) -> int:
	if bool(main.TOOL_TIERS[main.tool_tier()].get("saw", false)):
		return -1  # mit der Kettensäge hält man die Säge
	var m: int = main.beute.modell(pname) if main.beute else -1
	return m if m >= 0 else eq_of(pname)


func _perk(peer: int, k: String) -> float:
	if main.beute and main.beute.modell(main._pname(peer)) >= 0:
		return 0.0
	var id := eq_of(main._pname(peer))
	if id < 0:
		return 0.0
	return float(SAMMEL[id].p.get(k, 0.0)) * quality(id)


## Schaden: +1 % je gesammelte Axt (Team) und der Bonus der eigenen Axt
func dmg_mult(peer: int) -> float:
	return (1.0 + 0.01 * owned().size()) * (1.0 + _perk(peer, "dmg"))


func krit_add(peer: int) -> float:
	return _perk(peer, "krit")


func geld_mult(peer: int) -> float:
	return 1.0 + _perk(peer, "geld")


func perk_text(id: int, q := 1.0) -> String:
	var p: Dictionary = SAMMEL[id].p
	var t := []
	if p.has("dmg"):
		t.append("+%d %% Schaden" % int(round(p.dmg * q * 100.0)))
	if p.has("krit"):
		t.append("Kritisch +%.1fx" % (p.krit * q))
	if p.has("geld"):
		t.append("+%d %% Geld beim Verkaufen" % int(round(p.geld * q * 100.0)))
	return ", ".join(t)


func cost_text(c: Dictionary) -> String:
	var t := []
	for k in c:
		t.append("%d %s" % [int(c[k]), main.ITEMS[k].name])
	return ", ".join(t)


# ---------------------------------------------------------------- Host: bekommen

func grant(id: int, q: float, who: String) -> void:
	if not multiplayer.is_server() or id < 0 or id >= SAMMEL.size():
		return
	var o: Dictionary = main.prog.get("aexte", {})
	var neu := not o.has(str(id))
	if not neu and float(o[str(id)]) >= q:
		return
	o[str(id)] = q
	main.prog["aexte"] = o
	main._send_team(0, ("%s hat eine neue Axt für die Axt-Wand: %s (%s)!  Jetzt %d von %d." if neu else "%s hat %s noch besser geschmiedet: %s!  (%d/%d)") % [who, SAMMEL[id].n, Q_NAME.get(q, "Normal"), o.size(), SAMMEL.size()])
	axe_fx.rpc(id, neu)


@rpc("authority", "call_local", "reliable")
func axe_fx(id: int, neu: bool) -> void:
	refresh_walls()
	if DisplayServer.get_name() == "headless":
		return
	main.play_sfx("klingel" if neu else "buy", null, -2.0)
	if neu:
		main.show_banner("NEUE AXT!", "%s  (%s)" % [SAMMEL[id].n, perk_text(id)])


func on_special(kind: String, sender: int) -> void:
	var who: String = main._pname(sender)
	match kind:
		"boss":
			var miss := []
			for i in SAMMEL.size():
				if SAMMEL[i].src == "drop" and not has(i):
					miss.append(i)
			if not miss.is_empty() and randf() < 0.3:
				grant(miss[randi() % miss.size()], 1.0, who)
		"ent":
			grant(_find("ent"), 1.0, who)
		"mega":
			grant(_find("mega"), 1.0, who)


func on_puzzle(done: int, sender: int) -> void:
	if done >= 4:
		grant(_find("puzzle"), 1.0, main._pname(sender))
	if main.beute:
		main.beute.truhe(sender, main._player(sender).global_position if main._player(sender) else Vector3.ZERO, 1)  # Update 115


func on_season() -> void:
	grant(_find("saison"), 1.0, "Der Ur-Altar")


func _find(src: String) -> int:
	for i in SAMMEL.size():
		if SAMMEL[i].src == src:
			return i
	return -1


@rpc("any_peer", "call_local", "reliable")
func req_schmied(id: int, score: float) -> void:
	if not multiplayer.is_server() or id < 0 or id >= SAMMEL.size() or SAMMEL[id].src != "schmied":
		return
	var s: int = main._sender()
	var inv: Dictionary = main.inv.get(s, {})
	var cost: Dictionary = SAMMEL[id].cost
	for k in cost:
		if int(inv.get(k, 0)) < int(cost[k]):
			main._tell(s, "Dir fehlt Material: %s" % cost_text(cost))
			return
	for k in cost:
		inv[k] = int(inv[k]) - int(cost[k])
	main._send_inv(s)
	var q := 1.4 if score >= 0.85 else (1.2 if score >= 0.6 else 1.0)
	grant(id, q, main._pname(s))


@rpc("any_peer", "call_local", "reliable")
func req_equip(id: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if id >= 0 and not has(id):
		return
	var e: Dictionary = main.prog.get("axt_eq", {})
	e[main._pname(s)] = id
	main.prog["axt_eq"] = e
	main._send_team(0, "")


@rpc("any_peer", "call_local", "reliable")
func req_gravur(id: int, text: String) -> void:
	if not multiplayer.is_server() or not has(id):
		return
	var g: Dictionary = main.prog.get("axt_grav", {})
	g[str(id)] = text.strip_edges().left(18)
	main.prog["axt_grav"] = g
	main._send_team(0, "")


# ---------------------------------------------------------------- Aussehen

func mesh(id: int) -> Mesh:
	return main.glb_mesh(GLB, "SAxt%d" % id)


func wall_piece(n: Node3D, collide: bool) -> void:
	wall_nodes.append(n)
	if collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(4.8, 3.2, 0.4)
		cs.shape = bs
		cs.position = Vector3(0, 1.6, 0.1)
		body.add_child(cs)
		n.add_child(body)
	_fill_wall(n)


func refresh_walls() -> void:
	for n in wall_nodes.duplicate():
		if not is_instance_valid(n):
			wall_nodes.erase(n)
		else:
			_fill_wall(n)


func _fill_wall(n: Node3D) -> void:
	for c in n.get_children():
		if c.has_meta("wand_axt"):
			c.queue_free()
	for id in SAMMEL.size():
		if not has(id):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh(id)
		mi.set_meta("wand_axt", true)
		# Haken: 2 Reihen a 10, Blender (x, y=0.08, z) -> Godot (x, z, -y). Axt steht mit dem Kopf am Haken, Schneide zur Seite
		mi.position = Vector3(-2.0 + (id % 10) * 0.444, 2.35 - (id / 10) * 1.25 - 0.72, -0.14)
		mi.rotation = Vector3(0, -PI / 2.0, 0)
		n.add_child(mi)


# ---------------------------------------------------------------- Fenster "aexte"

func fill() -> void:
	main.overlay_title.text = "AXT-SAMMLUNG"
	var body: VBoxContainer = main.overlay_body
	var tr: HBoxContainer = main._row(body)
	for i in 2:
		main._btn(tr, ("» %s «" if tab == i else "%s") % ["Sammlung", "Schmieden im Takt"][i], true, func():
			tab = i
			forge_id = -1
			main._fill_overlay())
	main._btn(tr, "Meine Äxte (Beute)", true, func(): main.open_overlay("beute"))  # Update 115
	main._lbl(body, 17, Color(1, 0.9, 0.6)).text = "%d von %d Äxten an der Wand: +%d %% Schaden fürs ganze Team." % [owned().size(), SAMMEL.size(), owned().size()]
	if tab == 0:
		_fill_sammlung(body)
	else:
		_fill_schmieden(body)


func _fill_sammlung(body: VBoxContainer) -> void:
	var me: String = main.local_player.player_name if main.local_player else ""
	var mine := eq_of(me)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	for id in SAMMEL.size():
		var got := has(id)
		var c: PanelContainer = main._card(grid, "card" if got else "card_off")
		c.custom_minimum_size = Vector2(230, 0)
		var v := VBoxContainer.new()
		c.add_child(v)
		var ic := TextureRect.new()
		ic.texture = main.icon_tex("sa_%d" % id)
		ic.custom_minimum_size = Vector2(64, 64)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = Color.WHITE if got else Color(0, 0, 0, 0.55)
		v.add_child(ic)
		var ink := Color(0.3, 0.18, 0.08)
		var l: Label = main._lbl(v, 16, ink)
		l.add_theme_constant_override("outline_size", 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var grav: String = main.prog.get("axt_grav", {}).get(str(id), "")
		if got:
			l.text = "%s%s\n%s\n%s" % [SAMMEL[id].n, ("  \"%s\"" % grav) if grav != "" else "", Q_NAME.get(quality(id), "Normal"), perk_text(id, quality(id))]
			if id == mine:
				main._btn(v, "In der Hand  (ablegen)", true, func(): req_equip.rpc_id(1, -1))
			else:
				main._btn(v, "In die Hand nehmen", true, func(): req_equip.rpc_id(1, id))
			var le := LineEdit.new()
			le.placeholder_text = "Gravur ..."
			le.text = grav
			le.max_length = 18
			le.text_submitted.connect(func(t: String): req_gravur.rpc_id(1, id, t))
			v.add_child(le)
		else:
			l.text = "%s\n%s" % [SAMMEL[id].n, ("Schmieden: " + cost_text(SAMMEL[id].cost)) if SAMMEL[id].src == "schmied" else SRC_TEXT.get(SAMMEL[id].src, "")]


func _fill_schmieden(body: VBoxContainer) -> void:
	if forge_id >= 0:
		_fill_forge(body)
		return
	main._lbl(body, 17).text = "Wähle eine Axt. Dann schlägst du %d mal im Takt auf den Amboss: je genauer, desto besser wird sie (bis Meisterhaft)." % FORGE_HITS
	var my_inv: Dictionary = main.my_inv
	for id in SAMMEL.size():
		if SAMMEL[id].src != "schmied":
			continue
		var r: HBoxContainer = main._row(main._card(body))
		var ic := TextureRect.new()
		ic.texture = main.icon_tex("sa_%d" % id)
		ic.custom_minimum_size = Vector2(48, 48)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.add_child(ic)
		var l: Label = main._lbl(r, 16, Color(0.3, 0.18, 0.08))
		l.add_theme_constant_override("outline_size", 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st: String = ("schon da: " + Q_NAME.get(quality(id), "Normal")) if has(id) else "neu"
		l.text = "%s  (%s)\n%s\nMaterial: %s" % [SAMMEL[id].n, st, perk_text(id), cost_text(SAMMEL[id].cost)]
		var ok := true
		for k in SAMMEL[id].cost:
			ok = ok and int(my_inv.get(k, 0)) >= int(SAMMEL[id].cost[k])
		main._btn(r, "Schmieden!" if ok else "Material fehlt", ok and quality(id) < 1.4, func():
			forge_id = id
			forge_hits = []
			forge_t = 0.0
			main._fill_overlay())


func _fill_forge(body: VBoxContainer) -> void:
	main._lbl(body, 20, Color(1, 0.85, 0.5)).text = "%s schmieden: Schlag %d von %d" % [SAMMEL[forge_id].n, forge_hits.size() + 1, FORGE_HITS]
	main._lbl(body, 16).text = "Klick auf SCHLAG (oder Leertaste), wenn der Hammer im grünen Feld ist!"
	forge_bar = Control.new()
	forge_bar.custom_minimum_size = Vector2(620, 46)
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.12, 0.06)
	bg.size = Vector2(620, 46)
	forge_bar.add_child(bg)
	forge_zone = ColorRect.new()
	forge_zone.color = Color(0.3, 0.8, 0.3, 0.85)
	forge_bar.add_child(forge_zone)
	forge_needle = ColorRect.new()
	forge_needle.color = Color(1, 0.85, 0.3)
	forge_needle.size = Vector2(10, 46)
	forge_bar.add_child(forge_needle)
	body.add_child(forge_bar)
	var hr: HBoxContainer = main._row(body)
	for h in forge_hits:
		main._lbl(hr, 22, Color(0.5, 1, 0.5) if h >= 0.85 else (Color(1, 0.9, 0.4) if h >= 0.6 else Color(1, 0.5, 0.4))).text = "★" if h >= 0.85 else ("●" if h >= 0.6 else "○")
	forge_lbl = main._lbl(body, 16)
	main._btn(body, "SCHLAG!", true, strike)
	_forge_layout()


func _zone_w() -> float:
	return 150.0 - forge_hits.size() * 18.0


func _forge_layout() -> void:
	if not is_instance_valid(forge_bar):
		return
	var w := _zone_w()
	forge_zone.position = Vector2(310.0 - w / 2.0, 0)
	forge_zone.size = Vector2(w, 46)
	var x := 310.0 + sin(forge_t * (2.4 + forge_hits.size() * 0.35)) * 300.0
	forge_needle.position = Vector2(x - 5.0, 0)


func strike() -> void:
	if forge_id < 0 or not is_instance_valid(forge_needle):
		return
	var x := forge_needle.position.x + 5.0
	var score := clampf(1.0 - absf(x - 310.0) / (_zone_w() / 2.0 + 60.0), 0.0, 1.0)
	forge_hits.append(score)
	main.play_sfx("klack", null, 2.0, 0.6 + score * 0.5)
	if main.local_player:
		main.chips(main.local_player.global_position + Vector3(0, 1.2, 0), Color(1, 0.7, 0.2), 8)
	if forge_hits.size() >= FORGE_HITS:
		var avg := 0.0
		for h in forge_hits:
			avg += h
		avg /= forge_hits.size()
		req_schmied.rpc_id(1, forge_id, avg)
		main.notify_local("Fertig geschmiedet! Treffer: %d %%" % int(avg * 100.0))
		forge_id = -1
	main._fill_overlay()


func _process(delta: float) -> void:
	if forge_id >= 0 and main.overlay_kind == "aexte":
		forge_t += delta
		_forge_layout()


func _unhandled_key_input(event: InputEvent) -> void:
	if forge_id >= 0 and main.overlay_kind == "aexte" and event.pressed and not event.echo and event.physical_keycode == KEY_SPACE:
		strike()
		get_viewport().set_input_as_handled()
