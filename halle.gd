extends Node3D
## Update 55 Gluecks-Halle (Adrian: "mehr glueckspiel vieleicht ne glueckspiel halle mit automaten usw"):
## 4 Holz-Bandit-Automaten mit Team-Jackpot, Affen-Huetchenspiel (Kokosschalen) und Hoch oder Tief beim Papagei.
## Alles wird beim Host entschieden (das Geld ist Team-Geld). main.gd legt den Knoten als "Halle" auf jedem Rechner an.

var main: Node
var headless := false

const LP := preload("res://lagerplan.gd")
const POS := Vector3(LP.PLAN.Halle[0], 0, LP.PLAN.Halle[1])
const GLB := "res://models/halle.glb"  # art/halle.py
const SYM_ICON := ["item_banane", "item_kokos", "item_melone", "affe", "item_gold", "item_juwel"]
const SYM_NAME := ["Banane", "Kokos", "Melone", "Affe", "Gold", "Juwel"]
const SYM_W := [30, 25, 19, 12, 7, 7]
const PAY3 := [5.0, 8.0, 12.0, 25.0, 60.0, 0.0]  # 3x Juwel = Jackpot
const PAY2 := [0.6, 0.8, 1.0, 1.5, 2.0, 3.0]     # zwei gleiche. Im Schnitt ~85 % zurueck, 10 % wandern in den Jackpot
const JACKPOT_CUT := 0.1
const JACKPOT_BASE := 100.0  # Jackpot = Topf + 100x Einsatz
const SLOT_X := [-6.4, -4.8, -3.2, -1.6]
const SLOT_Z := 5.0
const SPIN_SECS := 1.7
const HUT_POS := Vector3(4.0, 0, 2.6)
const HUT_PAY := 2.7   # 1 von 3 Schalen
const HL_POS := Vector3(4.5, 0, -1.6)
const HL_EDGE := 0.95
const HL_MAX := 50.0
const BET_F := [0.01, 0.05, 0.1]
const BET_NAME := ["Klein", "Mittel", "Gross"]
const KARTE := ["", "", "2", "3", "4", "5", "6", "7", "8", "9", "10", "B", "D", "K", "A"]

var hall: Node3D
# lokal / Anzeige
var tab := 0
var slot_k := 0
var bet_lvl := 0
var slot_msg := ""
var slot_res := [5, 5, 5]
var spins := {}            # Automat -> {t, res, peer, win, msg}
var reels3d: Array = []    # je Automat [Sprite3D x3]
var levers: Array = []
var ui_reels: Array = []   # TextureRect x3 im Fenster
var jack_lbl: Label3D
var bulbs: Array = []
var bulb_mats: Array = []
var shells: Array = []
var nut: MeshInstance3D
var hut_t := 0.0           # > 0: Schalen werden gemischt
var hut_phase := ""        # "", "mischen", "waehlen", "zeigen"
var hut_msg := ""
var hut_reveal_t := 0.0
var dealer: Node3D
var dealer_cheer := 0.0
var parrot: Node3D
var card_lbl: Label3D
var hl_local := {}
var hl_msg := ""
var anim_t := 0.0
# Host
var busy := {}
var hut := {}
var hl := {}


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	hall = Node3D.new()
	hall.position = POS
	hall.rotation.y = LP.dreh("Halle")  # Front der Halle (lokal -Z) zeigt zum Camp
	add_child(hall)
	_collision()
	if headless:
		return
	_make_sounds()
	_build()


func wpos(local: Vector3) -> Vector3:
	return hall.to_global(local)


func jackpot() -> float:
	return float(main.prog.get("jackpot", 0.0))


func bet(lvl: int) -> float:
	return maxf(50.0, floorf(main.money * BET_F[clampi(lvl, 0, 2)]))


# ---------------------------------------------------------------- Bau

func _collision() -> void:
	var sb := StaticBody3D.new()
	hall.add_child(sb)
	var boxes := [[Vector3(16, 5, 0.4), Vector3(0, 2.5, 6)], [Vector3(0.4, 5, 12), Vector3(-8, 2.5, 0)], [Vector3(0.4, 5, 12), Vector3(8, 2.5, 0)],
		[Vector3(4.8, 1.2, 0.3), Vector3(-5.6, 0.6, -6)], [Vector3(4.8, 1.2, 0.3), Vector3(5.6, 0.6, -6)],
		[Vector3(0.7, 5.3, 0.6), Vector3(-3.1, 2.65, -6.05)], [Vector3(0.7, 5.3, 0.6), Vector3(3.1, 2.65, -6.05)],
		[Vector3(1.7, 7.4, 1.7), Vector3(-7.75, 3.7, -5.9)], [Vector3(1.7, 7.4, 1.7), Vector3(7.75, 3.7, -5.9)],  # Ecktürme
		[Vector3(17.4, 0.4, 13.8), Vector3(0, 5.2, -0.4)], [Vector3(2.6, 1.1, 1.5), HUT_POS + Vector3(0, 0.55, 0)],
		[Vector3(2.6, 1.1, 1.5), HL_POS + Vector3(0, 0.55, 0)]]
	for x in SLOT_X:
		boxes.append([Vector3(1.3, 2.6, 1.0), Vector3(x, 1.3, SLOT_Z)])
	for b in boxes:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b[0]
		cs.shape = bs
		cs.position = b[1]
		sb.add_child(cs)


func _mi(mesh_name: String, pos: Vector3, parent: Node3D = null, file := GLB) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(file, mesh_name)
	mi.position = pos
	(parent if parent else hall).add_child(mi)
	return mi


## Dunkles Brett an zwei Stangen von der Decke (Update 147: die Schrift schwebte frei in der Luft)
func _haengeschild(text: String, c: Color, pos: Vector3) -> void:
	_label(text, 40, c, pos)
	for b in [[Vector3(2.3, 0.44, 0.06), Vector3(0, 0, 0.05)], [Vector3(0.05, 1.8, 0.05), Vector3(-0.9, 1.1, 0.05)], [Vector3(0.05, 1.8, 0.05), Vector3(0.9, 1.1, 0.05)]]:
		var bm := BoxMesh.new()
		bm.size = b[0]
		bm.material = main._mat(Color(0.2, 0.11, 0.06))
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.position = pos + b[1]
		hall.add_child(mi)


func _label(text: String, size: int, c: Color, pos: Vector3, parent: Node3D = null) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = maxi(6, size / 6)
	l.modulate = c
	l.outline_modulate = c.darkened(0.75)
	if main.font_bold:
		l.font = main.font_bold
	l.position = pos
	l.rotation.y = PI  # Modelle schauen nach -Z
	l.shaded = false
	l.pixel_size = 0.006
	(parent if parent else hall).add_child(l)
	return l


func _build() -> void:
	_mi("Halle", Vector3.ZERO)
	_label("GLÜCKS-HALLE", 150, Color(1.0, 0.45, 0.9), Vector3(0, 7.15, -6.8))
	_label("Holz-Bandit  ·  Affen-Hütchen  ·  Hoch oder Tief", 46, Color(0.5, 0.9, 1.0), Vector3(0, 6.15, -6.8))
	for i in 2:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.85, 0.4)
		bulb_mats.append(m)
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	sm.radial_segments = 6
	sm.rings = 3
	var k := 0
	for y in [8.25, 5.75]:
		for i in 13:
			var b := MeshInstance3D.new()
			b.mesh = sm
			b.position = Vector3(-5.4 + i * 0.9, y, -6.85)
			b.material_override = bulb_mats[k % 2]
			hall.add_child(b)
			bulbs.append(b)
			k += 1
	jack_lbl = _label("JACKPOT", 70, Color(1, 0.85, 0.25), Vector3(-3.2, 3.75, 5.5))
	for i in SLOT_X.size():
		var x: float = SLOT_X[i]
		_mi("Automat", Vector3(x, 0, SLOT_Z))
		levers.append(_mi("Hebel", Vector3(x + 0.72, 1.15, SLOT_Z)))
		var rs := []
		for r in 3:
			var sp := Sprite3D.new()
			sp.texture = main.icon_tex(SYM_ICON[5])
			sp.pixel_size = 0.26 / maxf(1.0, sp.texture.get_width()) if sp.texture else 0.002
			sp.position = Vector3(x + (r - 1) * 0.3, 1.55, SLOT_Z - 0.41)
			sp.rotation.y = PI
			sp.shaded = false
			hall.add_child(sp)
			rs.append(sp)
		reels3d.append(rs)
		_label("HOLZ-BANDIT", 24, Color(1, 0.95, 0.6), Vector3(x, 2.18, SLOT_Z - 0.42))
	# Affen-Huetchenspiel: Tisch, drei Kokosschalen, goldene Nuss, Affe als Croupier mit Fliege
	_mi("Spieltisch", HUT_POS)
	for i in 3:
		shells.append(_mi("Schale", HUT_POS + Vector3((i - 1) * 0.7, 1.1, 0)))
	nut = MeshInstance3D.new()
	var ns := SphereMesh.new()
	ns.radius = 0.09
	ns.height = 0.16
	nut.mesh = ns
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1, 0.8, 0.2)
	gm.emission_enabled = true
	gm.emission = Color(0.6, 0.4, 0.0)
	nut.material_override = gm
	nut.visible = false
	hall.add_child(nut)
	dealer = Node3D.new()
	dealer.position = HUT_POS + Vector3(0, 0, 1.15)
	dealer.scale = Vector3.ONE * 1.1
	hall.add_child(dealer)
	for pn in ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:  # art/affe.py
		_mi(pn, main.glb_pos("res://models/affe.glb", pn), dealer, "res://models/affe.glb")
	var fl := MeshInstance3D.new()  # Fliege
	var fb := BoxMesh.new()
	fb.size = Vector3(0.36, 0.14, 0.06)
	fl.mesh = fb
	fl.material_override = main._mat(Color(0.85, 0.1, 0.12))
	fl.position = Vector3(0, 1.08, -0.3)
	dealer.add_child(fl)
	_haengeschild("Affen-Hütchen", Color(1, 0.8, 0.4), HUT_POS + Vector3(0, 2.6, 0.9))
	# Hoch oder Tief: Tisch, grosse Spielkarte, Papagei als Kartengeber
	_mi("Spieltisch", HL_POS)
	var card := MeshInstance3D.new()
	var cq := BoxMesh.new()
	cq.size = Vector3(0.6, 0.85, 0.03)
	card.mesh = cq
	card.material_override = main._mat(Color(0.97, 0.95, 0.9))
	card.position = HL_POS + Vector3(0, 1.55, 0.2)
	card.rotation.x = -0.15
	hall.add_child(card)
	card_lbl = _label("?", 120, Color(0.75, 0.1, 0.1), Vector3(0, 0, -0.03), card)
	card_lbl.outline_size = 0
	parrot = Node3D.new()
	parrot.position = HL_POS + Vector3(0.95, 1.1, 0.45)
	parrot.rotation.y = PI
	parrot.scale = Vector3.ONE * 1.0  # Figuren-Baukasten: Papagei in echter Größe wie überall
	hall.add_child(parrot)
	_mi("Papagei", Vector3.ZERO, parrot, "res://models/papagei.glb")  # art/papagei.py
	_haengeschild("Hoch oder Tief", Color(0.5, 0.9, 1.0), HL_POS + Vector3(0, 2.6, 0.6))
	for d in [[Vector3(-3.5, 4.2, 0), Color(1.0, 0.45, 0.8)], [Vector3(3.5, 4.2, 0), Color(0.4, 0.8, 1.0)]]:
		var l := OmniLight3D.new()
		l.position = d[0]
		l.light_color = d[1]
		l.light_energy = 1.6
		l.omni_range = 10.0
		hall.add_child(l)


func _make_sounds() -> void:
	var rate := 22050
	var s := PackedFloat32Array()  # Ratter: kurzer Klick
	s.resize(int(rate * 0.06))
	for i in s.size():
		var t := float(i) / rate
		s[i] = (randf() * 2.0 - 1.0) * exp(-t * 90.0) * 0.5 + sin(TAU * 1800.0 * t) * exp(-t * 120.0) * 0.3
	main.sfx["ratter"] = main._wav(s, rate)
	var b := PackedFloat32Array()  # Klingel: zwei helle Toene
	b.resize(int(rate * 0.7))
	for i in b.size():
		var t := float(i) / rate
		var f := 1318.5 if t < 0.12 else 1760.0
		var te := t if t < 0.12 else t - 0.12
		b[i] = (sin(TAU * f * t) + 0.4 * sin(TAU * f * 2.0 * t)) * exp(-te * 6.0) * 0.35
	main.sfx["klingel"] = main._wav(b, rate)


# ---------------------------------------------------------------- Laufen (nur Bild)

func _process(delta: float) -> void:
	if headless or not main.in_game:
		return
	var pl: Node3D = main.local_player
	if pl == null or not is_instance_valid(pl) or pl.global_position.distance_to(POS) > 90.0:
		return
	anim_t += delta
	var on := int(anim_t * 3.0) % 2
	bulb_mats[on].albedo_color = Color(1.0, 0.85, 0.35)
	bulb_mats[1 - on].albedo_color = Color(0.35, 0.22, 0.12)
	jack_lbl.text = "JACKPOT\n%s + 100x Einsatz" % main.fmt(jackpot())
	jack_lbl.modulate = Color(1, 0.85, 0.25).lerp(Color(1, 1, 0.7), 0.5 + 0.5 * sin(anim_t * 4.0))
	for k in spins.keys():
		_spin_tick(k, delta)
	_hut_tick(delta)
	var cheer := dealer_cheer > 0.0
	dealer.position.y = absf(sin(anim_t * (14.0 if cheer else 2.0))) * (0.35 if cheer else 0.04)
	dealer_cheer = maxf(0.0, dealer_cheer - delta)
	parrot.rotation.z = sin(anim_t * 1.7) * 0.12


func _spin_tick(k: int, delta: float) -> void:
	var s: Dictionary = spins[k]
	s.t += delta
	var mine: bool = int(s.peer) == main._my_id()
	var shown := []
	for r in 3:
		var stop := 0.6 + 0.5 * r
		var sym: int = int(s.res[r]) if s.t >= stop else (int(s.t * 14.0) + r * 2 + k) % SYM_ICON.size()
		shown.append(sym)
		reels3d[k][r].texture = main.icon_tex(SYM_ICON[sym])
		if s.t >= stop and not s.get("stop%d" % r, false):
			s["stop%d" % r] = true
			main.play_sfx("ratter", wpos(Vector3(SLOT_X[k], 1.5, SLOT_Z)), -2.0, 0.8 + 0.1 * r)
	levers[k].rotation.x = -0.9 * clampf(1.0 - absf(s.t - 0.2) * 4.0, 0.0, 1.0)
	if mine and tab == 0 and ui_reels.size() == 3 and is_instance_valid(ui_reels[0]):
		for r in 3:
			ui_reels[r].texture = main.icon_tex(SYM_ICON[shown[r]])
	if s.t >= SPIN_SECS:
		spins.erase(k)
		if mine:
			slot_res = s.res
			slot_msg = s.msg
			if s.get("gut", true):  # Update 89: nur bei echtem Plus klingelt es
				main.play_sfx("klingel", null, -2.0, 1.0)
				main.play_sfx("coin", null, -4.0, 1.2)
			else:
				main.play_sfx("pop", null, -2.0, 0.6)
			if main.overlay_kind == "halle":
				main._fill_overlay()


func _hut_tick(delta: float) -> void:
	if hut_t > 0.0:
		hut_t -= delta
		for i in 3:
			var ph := anim_t * 9.0 + i * TAU / 3.0
			shells[i].position = HUT_POS + Vector3((i - 1) * 0.7 * cos(ph * 0.5) + sin(ph) * 0.2, 1.1, sin(ph * 0.5) * 0.3)
		if int(hut_t * 8.0) != int((hut_t + delta) * 8.0):
			main.play_sfx("ratter", wpos(HUT_POS), -10.0, 0.5)
		if hut_t <= 0.0:
			for i in 3:
				shells[i].position = HUT_POS + Vector3((i - 1) * 0.7, 1.1, 0)
			if hut_phase == "mischen":
				hut_phase = "waehlen"
				hut_msg = "Unter welcher Schale ist die goldene Nuss?"
				if main.overlay_kind == "halle":
					main._fill_overlay()
	if hut_reveal_t > 0.0:
		hut_reveal_t -= delta
		if hut_reveal_t <= 0.0:
			nut.visible = false
			for i in 3:
				shells[i].create_tween().tween_property(shells[i], "position:y", 1.1, 0.25)


# ---------------------------------------------------------------- Ansprechen (main._interact_target)

func target(pp: Vector3) -> Array:
	if hall == null or main._flat(pp).distance_to(POS) > 12.0:
		return []
	var lp := hall.to_local(pp)
	for i in SLOT_X.size():
		if Vector2(lp.x - SLOT_X[i], lp.z - (SLOT_Z - 1.1)).length() < 1.0:
			return ["halle", 0, i]
	if Vector2(lp.x - HUT_POS.x, lp.z - (HUT_POS.z - 1.2)).length() < 1.6:
		return ["halle", 1, 0]
	if Vector2(lp.x - HL_POS.x, lp.z - (HL_POS.z - 1.2)).length() < 1.6:
		return ["halle", 2, 0]
	return []


func prompt(t: Array) -> String:
	return ["[E] Holz-Bandit spielen", "[E] Affen-Hütchenspiel", "[E] Hoch oder Tief"][int(t[1])]


func use(t: Array) -> void:
	tab = int(t[1])
	if tab == 0:
		slot_k = int(t[2])
	main.open_overlay("halle")


# ---------------------------------------------------------------- Fenster

func fill() -> void:
	var g: Node = main.guistil
	ui_reels = []
	main.overlay_title.text = "GLÜCKS-HALLE"
	var body: VBoxContainer = main.overlay_body
	g.reiter(body, ["Holz-Bandit", "Affen-Hütchen", "Hoch oder Tief"], tab, func(i: int):
		tab = i
		main._fill_overlay())
	match tab:
		0:
			_fill_slot(body)
		1:
			_fill_hut(body)
		2:
			_fill_hl(body)
	g.leiste(body, "Einsatz wählen")
	g.reiter(body, range(3).map(func(i): return "%s  %s" % [BET_NAME[i], main.fmt(bet(i))]), bet_lvl, func(i: int):
		bet_lvl = i
		main._fill_overlay())
	if tab == 0:
		g.leiste(body, "Das kannst du gewinnen")
		var ra: GridContainer = g.raster(body, 3)
		for i in 5:
			g.kachel(ra, SYM_ICON[i], main.guistil.GOLD, "x%d" % int(PAY3[i]), "3 x %s" % SYM_NAME[i], []).custom_minimum_size.x = 225
		g.kachel(ra, "item_juwel", main.guistil.GOLD, "JACKPOT", main.fmt(jackpot() + 100.0 * bet(bet_lvl)), [], "card_max").custom_minimum_size.x = 225
	g.hinweis(body, "Meistens gewinnt die Halle.")


func _fill_slot(body: VBoxContainer) -> void:
	var g: Node = main.guistil
	var c: VBoxContainer = g.blatt(body)
	var rr := HBoxContainer.new()
	rr.alignment = BoxContainer.ALIGNMENT_CENTER
	rr.add_theme_constant_override("separation", 40)
	c.add_child(rr)
	for r in 3:
		var tx := TextureRect.new()
		tx.texture = main.icon_tex(SYM_ICON[int(slot_res[r])])
		tx.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tx.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tx.custom_minimum_size = Vector2(96, 96)
		tx.set_meta("med", true)
		rr.add_child(tx)
		ui_reels.append(tx)
	g._label(c, slot_msg if slot_msg != "" else "Drei gleiche Bilder gewinnen!", 22, main.guistil.INK, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b: Button = g.knopf(c, "Hebel ziehen", not spins.has(slot_k), func():
		slot_msg = ""
		req_slot.rpc_id(1, slot_k, bet_lvl), bet(bet_lvl))
	b.custom_minimum_size = Vector2(300, 60)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _fill_hut(body: VBoxContainer) -> void:
	var g: Node = main.guistil
	var c: VBoxContainer = g.blatt(body)
	g._label(c, hut_msg if hut_msg != "" else "Wo ist die goldene Nuss?", 22, main.guistil.INK, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.absatz(c, "[center]Der Affe mischt drei Schalen. Richtig geraten: [b]%s-mal[/b] dein Einsatz.[/center]" % ("%.1f" % HUT_PAY).replace(".", ","))
	var row: HBoxContainer = main._row(c)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if hut_phase == "waehlen":
		for i in 3:
			g.knopf(row, ["Links", "Mitte", "Rechts"][i], true, func():
				hut_phase = "zeigen"
				req_hut_pick.rpc_id(1, i)).custom_minimum_size = Vector2(180, 60)
	else:
		g.knopf(row, "Mischen", hut_phase == "" and hut_t <= 0.0, func():
			hut_msg = ""
			req_hut_start.rpc_id(1, bet_lvl), bet(bet_lvl)).custom_minimum_size = Vector2(300, 60)


func _fill_hl(body: VBoxContainer) -> void:
	var g: Node = main.guistil
	var c: VBoxContainer = g.blatt(body)
	var an: bool = hl_local.get("active", false)
	if hl_msg != "" or not an:
		g._label(c, hl_msg if hl_msg != "" else "Ist die nächste Karte höher oder tiefer?", 22, main.guistil.INK, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	if an:
		var cd := int(hl_local.card)
		g._label(c, "Karte: %s" % KARTE[cd], 40, main.guistil.INK, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.absatz(c, "[center]Gewinn jetzt: [color=#2f7a1f][b]%s Geld[/b][/color][/center]" % main.fmt(float(hl_local.bet) * float(hl_local.mult)), 20)
		c.add_child(row)
		g.knopf(row, "Höher", cd < 14, func(): req_hl_guess.rpc_id(1, true)).custom_minimum_size = Vector2(170, 60)
		g.knopf(row, "Tiefer", cd > 2, func(): req_hl_guess.rpc_id(1, false)).custom_minimum_size = Vector2(170, 60)
		g.knopf(row, "Geld nehmen", int(hl_local.streak) > 0, func(): req_hl_cash.rpc_id(1)).custom_minimum_size = Vector2(170, 60)
	else:
		g.absatz(c, "[center]Jeder Treffer macht den Gewinn größer. Falsch geraten: alles weg![/center]")
		c.add_child(row)
		g.knopf(row, "Karte ziehen", true, func():
			hl_msg = ""
			req_hl_start.rpc_id(1, bet_lvl), bet(bet_lvl)).custom_minimum_size = Vector2(300, 60)


# ---------------------------------------------------------------- Host

func _near(peer: int, local: Vector3, r: float) -> bool:
	var p: Node3D = main._player(peer)
	return p != null and main._flat(p.global_position).distance_to(main._flat(wpos(local))) < r


## Einsatz abziehen (pay) oder Gewinn gutschreiben
func _pay(peer: int, amount: float, pay: bool) -> bool:
	if pay:
		if main.money < amount:
			main._tell(peer, "Nicht genug Team-Geld für diesen Einsatz.")
			return false
		main.money -= amount
	else:
		main.money += amount
	main._send_team(0, "")
	return true


func _roll() -> int:
	var r := randi() % 100
	for i in SYM_W.size():
		r -= int(SYM_W[i])
		if r < 0:
			return i
	return 0


## [Gewinn, Text, Jackpot?]
func slot_eval(r: Array, b: float) -> Array:
	if r[0] == r[1] and r[1] == r[2]:
		if int(r[0]) == 5:
			return [jackpot() + b * JACKPOT_BASE, "JACKPOT!!!", true]
		return [b * PAY3[r[0]], "3x %s! x%d" % [SYM_NAME[r[0]], int(PAY3[r[0]])], false]
	var s := -1
	if r[0] == r[1] or r[0] == r[2]:
		s = r[0]
	elif r[1] == r[2]:
		s = r[1]
	if s >= 0:
		return [b * PAY2[s], "2x %s: x%.1f zurück" % [SYM_NAME[s], PAY2[s]], false]
	return [0.0, "Niete!", false]


@rpc("any_peer", "call_local", "reliable")
func req_slot(k: int, lvl: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= SLOT_X.size() or busy.get(k, false):
		return
	var s: int = main._sender()
	if not _near(s, Vector3(SLOT_X[k], 0, SLOT_Z - 1.1), 3.0):
		return
	var b := bet(lvl)
	if not _pay(s, b, true):
		return
	busy[k] = true
	main.prog["jackpot"] = jackpot() + b * JACKPOT_CUT
	var res := [_roll(), _roll(), _roll()]
	var ev := slot_eval(res, b)
	slot_spin.rpc(k, res, s, float(ev[0]), String(ev[1]), float(ev[0]) > b)
	await get_tree().create_timer(SPIN_SECS).timeout
	busy[k] = false
	if not main.in_game:
		return
	if ev[2]:
		main.prog["jackpot"] = 0.0
		main.play_fanfare.rpc()
		main.leben.coin_rain.rpc(wpos(Vector3(SLOT_X[k], 2.5, SLOT_Z - 1.0)), 0.0)
		main._send_team(0, "JACKPOT!!! %s knackt am Holz-Bandit %s!" % [main._pname(s), main.fmt(ev[0])])
	if float(ev[0]) > 0.0:
		_pay(s, float(ev[0]), false)


@rpc("authority", "call_local", "reliable")
func slot_spin(k: int, res: Array, peer: int, win: float, msg: String, gut: bool = true) -> void:
	if headless:
		return
	var txt := msg if win <= 0.0 else "%s  +%s" % [msg, main.fmt(win)]
	spins[k] = {"t": 0.0, "res": res, "peer": peer, "win": win, "msg": txt, "gut": gut}
	main.play_sfx("ratter", wpos(Vector3(SLOT_X[k], 1.5, SLOT_Z)), 0.0, 0.6)


@rpc("any_peer", "call_local", "reliable")
func req_hut_start(lvl: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if hut.has(s) or not _near(s, HUT_POS - Vector3(0, 0, 1.2), 3.5):
		return
	var b := bet(lvl)
	if not _pay(s, b, true):
		return
	hut[s] = b
	hut_shuffle.rpc(s)


@rpc("authority", "call_local", "reliable")
func hut_shuffle(peer: int) -> void:
	if headless:
		return
	hut_t = 1.8
	nut.visible = false
	if peer == main._my_id():
		hut_phase = "mischen"
		hut_msg = "Der Affe mischt... gut aufpassen!"
		if main.overlay_kind == "halle":
			main._fill_overlay()


@rpc("any_peer", "call_local", "reliable")
func req_hut_pick(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i > 2:
		return
	var s: int = main._sender()
	if not hut.has(s):
		return
	var b: float = hut[s]
	hut.erase(s)
	var win := randf() < 1.0 / 3.0
	var ball := i if win else (i + 1 + randi() % 2) % 3
	if win:
		_pay(s, b * HUT_PAY, false)
	hut_reveal.rpc(s, i, ball, b * HUT_PAY if win else 0.0)


@rpc("authority", "call_local", "reliable")
func hut_reveal(peer: int, pick: int, ball: int, won: float) -> void:
	if headless:
		return
	nut.position = HUT_POS + Vector3((ball - 1) * 0.7, 1.18, 0)
	nut.visible = true
	for i in [pick, ball]:
		shells[i].create_tween().tween_property(shells[i], "position:y", 1.55, 0.25).set_trans(Tween.TRANS_BACK)
	hut_reveal_t = 2.5
	dealer_cheer = 0.0 if won > 0.0 else 1.2  # der Affe freut sich, wenn du verlierst
	if peer == main._my_id():
		hut_phase = ""
		hut_msg = "Richtig! +%s" % main.fmt(won) if won > 0.0 else "Daneben! Der Affe kichert."
		main.play_sfx("klingel" if won > 0.0 else "pop", null, -2.0, 1.0 if won > 0.0 else 0.6)
		if main.overlay_kind == "halle":
			main._fill_overlay()


func _hl_send(peer: int, d: Dictionary) -> void:
	if peer == main._my_id():
		hl_state(d)
	else:
		hl_state.rpc_id(peer, d)


@rpc("any_peer", "call_local", "reliable")
func req_hl_start(lvl: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if hl.has(s) or not _near(s, HL_POS - Vector3(0, 0, 1.2), 3.5):
		return
	var b := bet(lvl)
	if not _pay(s, b, true):
		return
	hl[s] = {"bet": b, "card": randi_range(2, 14), "mult": 1.0, "streak": 0}
	_hl_send(s, hl[s].merged({"active": true, "msg": "Deine Karte. Höher oder tiefer?"}))


## Chance, dass die naechste Karte (ohne Gleichstand) hoeher bzw. tiefer ist
static func hl_chance(card: int, up: bool) -> float:
	return float(14 - card if up else card - 2) / 12.0


@rpc("any_peer", "call_local", "reliable")
func req_hl_guess(up: bool) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not hl.has(s):
		return
	var st: Dictionary = hl[s]
	var p := hl_chance(int(st.card), up)
	if p <= 0.0:
		return
	var c2 := randi_range(2, 14)
	if c2 == int(st.card):
		_hl_send(s, st.merged({"active": true, "msg": "Gleich! (%s) Nochmal raten." % KARTE[c2]}))
		return
	if (c2 > int(st.card)) != up:
		hl.erase(s)
		_hl_send(s, st.merged({"active": false, "card": c2, "msg": "%s! Leider falsch, Einsatz weg." % KARTE[c2]}))
		return
	st.card = c2
	st.mult = float(st.mult) * HL_EDGE / p
	st.streak = int(st.streak) + 1
	if float(st.mult) >= HL_MAX:
		hl_cash_for(s)
		return
	_hl_send(s, st.merged({"active": true, "msg": "%s! Richtig, %d in Folge." % [KARTE[c2], int(st.streak)]}))


@rpc("any_peer", "call_local", "reliable")
func req_hl_cash() -> void:
	if multiplayer.is_server():
		hl_cash_for(main._sender())


func hl_cash_for(s: int) -> void:
	if not hl.has(s):
		return
	var st: Dictionary = hl[s]
	hl.erase(s)
	var win := float(st.bet) * float(st.mult)
	_pay(s, win, false)
	_hl_send(s, st.merged({"active": false, "msg": "Kasse gemacht: +%s" % main.fmt(win), "won": win}))
	if int(st.streak) >= 5:
		main._send_team(0, "%s hat bei Hoch oder Tief %d richtig geraten: +%s!" % [main._pname(s), int(st.streak), main.fmt(win)])


@rpc("authority", "call_local", "reliable")
func hl_state(d: Dictionary) -> void:
	if headless:
		return
	hl_local = d
	hl_msg = String(d.get("msg", ""))
	card_lbl.text = KARTE[int(d.get("card", 2))]
	card_lbl.modulate = Color(0.75, 0.1, 0.1) if int(d.get("card", 2)) % 2 == 0 else Color(0.1, 0.1, 0.12)
	main.play_sfx("klingel" if float(d.get("won", 0.0)) > 0.0 else "pop", wpos(HL_POS), -4.0, 1.0)
	if main.overlay_kind == "halle":
		main._fill_overlay()
