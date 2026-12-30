extends Node
## Update 84 "Neue Anzeige" (Adrian: "das GUI ist Müll, überhaupt nicht übersichtlich ... viel zu langweilig ... denk tiefer"):
## Ziel-Karte rechts (zielkarte.gd), Rucksack als Holzstaemme, Geld pro Minute,
## Lebensring ums Fadenkreuz mit wechselndem Werkzeug-Symbol, [E] als Taste neben dem Fadenkreuz,
## Boni als runde Symbole mit ablaufendem Ring, Sonne-Mond-Uhr oben rechts.

var main: Node
var gebaut := false
var root: Control
var rate_lbl: Label
var logs: Control
var buffs: Control
var quests: Control         # zielkarte.gd: das eine nächste Ziel und wofür man spart
var ring: Control
var ring_sb: StyleBoxFlat
var kreuz: Control
var fake_aim: bool = "--u89aim" in OS.get_cmdline_user_args()
var pill: HBoxContainer
var pill_lbl: Label
var pill_taste: Control
var uhr: Control
var leiste: Control        # unten links: was man mit welcher Taste aufmacht
var code_lbl: Label
var acc := 0.0
var t0 := 0.0
var last_money := -1.0
var einnahmen: Array = []   # [sek, betrag]
var buff_total := {}        # buff -> ms Gesamtdauer (beim ersten Sehen gemerkt)
var buff_neu := {}          # buff -> ms bis wann der Name daneben steht
var karte: PanelContainer   # Erklär-Kärtchen unter der Maus
var maus_frei := false      # [Alt] gehalten: Mauszeiger da, zum Drüberfahren
var ziel := Vector3.INF     # Kompass-Ziel der Ziel-Karte
var ziel_name := ""
var brett: StyleBoxTexture  # nur am PC: Holz statt schwarzer Kasten (hud_schilder.gd)
var schaukel := 0.0         # so schnell schwingt das Schild mit dem Geld gerade

const SCHILDER := preload("res://hud_schilder.gd")

const BUFF_ICON := {"speed": "item_kokos", "power": "item_melone", "monkey": "item_banane", "sell": "item_grillfisch", "pilz": "item_pilz",
	"gold": "item_gold", "torte": "torte", "brot": "brot", "geschichte": "opa", "karte": "item_juwel", "scharf": "item_messer", "zig": "item_zigarette", "joint": "item_joint", "zigarre": "item_zigarre", "ausgeruht": "item_hocker", "nickerchen": "wk_haengematte",
	"pilzring": "fee", "tee": "item_trank_flink", "laune": "radio", "pfau": "tier_pfau", "duett": "faultier", "wut": "ab_wut"}
const BUFF_NAME := {"speed": "Kokos-Tempo", "power": "Melonen-Kraft", "monkey": "Bananen-Schutz", "sell": "Grillfisch-Bonus", "pilz": "Pilz-Kraft",
	"zig": "Zigaretten-Kraft", "joint": "Joint-Glück", "zigarre": "Zigarren-Boss", "ausgeruht": "Ausgeruht", "nickerchen": "Nickerchen",
	"pfau": "Pfauen-Glück", "geschichte": "Opas Geschichte", "pilzring": "Feenkraft", "torte": "Geburtstagstorte", "brot": "Bertas Brot",
	"tee": "Nachtmarkt-Tee", "laune": "Lagerfeuer-Laune", "duett": "Mit der Band gespielt", "karte": "Glücks-Schwung", "gold": "Doppeltes Geld", "scharf": "Scharfe Axt", "wut": "Holzfäller-Wut"}
## Was der Effekt wirklich macht (Zahlen: main.req_chop, sell_mult, player._local_move, werkstatt.REST, dorf.BUFF)
const BUFF_TEXT := {"speed": "Du läufst 60 % schneller.", "power": "Deine Schläge sind doppelt so stark.", "monkey": "Affen klauen dir kein Holz.", "sell": "Dein Holz bringt 30 % mehr Geld.",
	"pilz": "Jeder gefällte Baum gibt 1 Stamm mehr.", "gold": "Alle im Team bekommen doppeltes Geld.", "zig": "Deine Schläge sind 30 % stärker.", "joint": "Schwachstellen am Baum sind riesig. Essen wirkt doppelt so lange.",
	"zigarre": "Dein Holz bringt 50 % mehr Geld.", "ausgeruht": "Deine Schläge sind 10 % stärker.", "nickerchen": "Deine Schläge sind 15 % stärker.", "scharf": "Deine Schläge sind 25 % stärker, und das Holz wird schöner.",
	"pfau": "Deine Schläge sind 5 % stärker.", "geschichte": "Deine Schläge sind 5 % stärker.", "pilzring": "Deine Schläge sind 5 % stärker.", "torte": "Deine Schläge sind 10 % stärker.", "brot": "Deine Schläge sind 6 % stärker.",
	"tee": "Deine Schläge sind 8 % stärker.", "laune": "Deine Schläge sind 8 % stärker.", "duett": "Deine Schläge sind 10 % stärker.", "karte": "Deine Schläge sind 15 % stärker.",
	"kapisatt": "Dein Kapi läuft schneller, wenn du auf ihm reitest.", "fackel": "Deine Fackel aus Harz brennt.", "wut": "Du hackst doppelt so schnell."}
## [Taste (Aktion), Bild, Name]: Adrian "man soll so icons haben, dass man weiß, dass das Handy existiert"
const LEISTE := [["holztafel", "ht_tafel", "Holztafel"], ["inventory", "f_rucksack", "Rucksack"], ["weltkarte", "ht_karte", "Karte"], ["aufgaben", "f_buch", "Aufgaben"], ["photo", "ht_foto", "Foto"]]
const LEISTE_TEXT := ["Deine Tafel aus Holz: Helfer, Preise, Affen-Kurier, Weg nach Hause und mehr.", "Alles, was du dabei hast.", "Der ganze Dschungel von oben.", "Was gerade zu tun ist.", "Mit der alten Kamera Fotos machen."]
const LEISTE_B := 74.0
const CODE_S := 180.0       # so lange nach dem Start steht der Freunde-Code im Bild
const LEISTE_S := 300.0     # so lange bleibt die Leiste unten links auch im Wald da
const LOGS_B := 180.0       # so breit sind Rucksack- und Level-Balken
const NACH_S := 8.0         # so lange bleiben Rucksack, Level und Leiste nach einer Änderung noch stehen
const GRUEN := Color(0.62, 0.95, 0.45)
const GOLD := Color(1, 0.84, 0.35)


func _enter_tree() -> void:
	process_priority = 100  # nach allen anderen, damit _blick_namen das letzte Wort hat


func _process(delta: float) -> void:
	if main == null or main.ui_root == null or main.money_label == null:
		return
	if root:
		root.visible = main.in_game and main.stats_panel.visible
	if not main.in_game:
		return
	if not gebaut:
		_bau()
	t0 += delta
	_blick_namen(delta)
	_geld_tick()
	_schaukeln(delta)
	acc += delta
	if acc > 0.4:
		acc = 0.0
		_code_zeile()
		_ziel_tick()
		_ruhig_tick(0.4)
	mal_nr += 1
	var malen: bool = mal_nr % (4 if main.mobile else 3) == 0  # nicht jedes Bild neu malen
	if logs and (malen if not main.mobile else mal_nr % 4 == 0 and _logs_neu()):
		logs.queue_redraw()
	if buffs and (malen if not main.mobile else mal_nr % 12 == 1):
		buffs.queue_redraw()
	if uhr and (malen if not main.mobile else mal_nr % 60 == 2):  # der Tag läuft langsam
		uhr.queue_redraw()
	_erklaeren()
	if leiste:
		leiste.visible = not main.build_mode and main.overlay_kind != "tippbuch"  # dort liegen die Lesezeichen
		if not main.mobile:  # dort durchsichtig, siehe _bau()
			leiste.modulate.a = move_toward(leiste.modulate.a, leiste_a, delta * 1.5)
			if leiste.modulate.a > 0.0 and malen:
				leiste.queue_redraw()
	if ring:
		_ring_tick()
	if pill:
		_pill_tick()
	if not main.mobile:  # dort touch._anzeigen
		_fenster_frei()


## Was ein offenes Fenster (oder die Meldung darüber) anschneidet, verschwindet so lange ganz. Der Rest der Anzeige bleibt da.
func _fenster_frei() -> void:
	var m = main
	var w: Array[Rect2] = []
	if m.overlay_kind == "tippbuch":  # Bücher liegen in der Hand, mitten im Bild
		w.append(Rect2(Vector2.ZERO, m.ui_root.size))
	if m.overlay.is_visible_in_tree():
		w.append(m.overlay.get_global_rect())
	if m.upgf and m.upgf.art != "" and m.upgf.panel:
		w.append(m.upgf.panel.get_global_rect())
	if not w.is_empty() and m.meld.karte and m.meld.karte.visible:
		w.append(m.meld.karte.get_global_rect())
	for c: Control in [m.compass, m.stats_panel, m.info_label, m.hotbar.bar, quests.kasten, uhr, code_lbl]:
		var r := c.get_global_rect()
		c.modulate.a = 0.0 if w.any(func(f): return f.intersects(r)) else 1.0
	for c: Control in [leiste, m.komfort.save_lbl]:  # modulate gehört hier schon dem Ausblenden
		if c:
			c.self_modulate.a = 0.0 if w.any(func(f): return f.intersects(c.get_global_rect())) else 1.0


# ---------------------------------------------------------------- Aufbau

func _bau() -> void:
	gebaut = true
	var m = main
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.ui_root.add_child(root)
	if m.overlay_layer:
		m.ui_root.move_child(root, m.overlay_layer.get_index())  # Fenster liegen darueber
	# Geld pro Minute neben dem Geld
	rate_lbl = m._lbl(m.money_label.get_parent(), 20, GRUEN)
	if not m.mobile:
		m.stats_panel.custom_minimum_size.x = 370.0  # immer gleich breit, sonst zuckt es bei jeder Zahl
		m.bag_bar.custom_minimum_size.x = LOGS_B
		m.xp_bar.custom_minimum_size.x = LOGS_B
	m.stats_panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	m.money_label.add_theme_font_size_override("font_size", 38)
	m.hud_coin.custom_minimum_size = Vector2(40, 40)
	m.bag_lbl.add_theme_font_size_override("font_size", 20)
	for l in [m.money_label, rate_lbl, m.bag_lbl, m.info_label]:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		l.add_theme_constant_override("outline_size", 6)
	rate_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Rucksack als Staemme
	var bag_row: Control = m.bag_bar.get_parent()
	logs = Control.new()
	logs.custom_minimum_size = Vector2(150, 18)
	logs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logs.draw.connect(_logs_draw)
	bag_row.add_child(logs)
	bag_row.move_child(logs, m.bag_bar.get_index())
	# Boni als Symbole
	var sv: Control = m.hud.get_parent()
	buffs = Control.new()
	buffs.custom_minimum_size = Vector2(0, 0)
	buffs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buffs.draw.connect(_buffs_draw)
	sv.add_child(buffs)
	sv.move_child(buffs, m.hud.get_index())
	# Ziel-Karte rechts
	quests = preload("res://zielkarte.gd").new()
	quests.main = m
	root.add_child(quests)
	quests.bauen()
	quests.offset_left = -14
	quests.offset_right = -14
	quests.offset_top = 64
	quests.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Uhr oben rechts, im selben Kästchen wie Ort und Zeit (info_label)
	uhr = Control.new()
	uhr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	uhr.offset_left = -54
	uhr.offset_right = -20
	uhr.offset_top = 13
	uhr.offset_bottom = 47
	uhr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	uhr.draw.connect(_uhr_draw)
	root.add_child(uhr)
	m.info_label.offset_right = -14
	m.info_label.offset_top = 10
	if not m.mobile:
		_schilder()
	m.info_label.modulate.a = 1.0
	m.info_label.add_theme_font_size_override("font_size", 21)
	if m.mobile:  # oben rechts ist die Knopf-Reihe (touch.gd): Uhrzeit und Aufgaben rutschen darunter
		uhr.modulate.a = 0.0
		m.info_label.offset_right = -18
		m.info_label.offset_top = 96
		m.info_label.add_theme_font_size_override("font_size", 20)
		quests.offset_top = 124
	leiste = Control.new()
	leiste.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	leiste.offset_left = 14
	leiste.offset_right = 14 + LEISTE_B * LEISTE.size()
	leiste.offset_top = -92
	leiste.offset_bottom = -10
	leiste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leiste.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	leiste.draw.connect(_leiste_draw)
	leiste.modulate.a = 0.0 if m.mobile else 1.0  # am Handy gibt es dafür Knöpfe (touch.gd)
	root.add_child(leiste)
	code_lbl = m._lbl(root, 18, Color(1, 0.96, 0.85))
	code_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	code_lbl.add_theme_constant_override("outline_size", 7)
	code_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	code_lbl.offset_left = 18
	code_lbl.offset_top = -34 if m.mobile else -126  # Handy: unter dem Joystick, PC: über der Leiste
	code_lbl.offset_bottom = code_lbl.offset_top + 26
	# Update 89 (Adrian: Leiste nicht am Fadenkreuz): Baum-Leiste oben unter dem Kompass
	ring = Control.new()
	ring.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ring.offset_left = -160
	ring.offset_right = 160
	ring.offset_top = 144 if m.mobile else 58  # Handy: unter den Meldungen
	ring.offset_bottom = ring.offset_top + 50
	ring.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring_sb = m.hud_sb()
	ring.draw.connect(_ring_draw)
	root.add_child(ring)
	# kleines gezeichnetes Fadenkreuz statt "+" (haengt am alten Label, damit Ein-/Ausblenden gleich bleibt)
	m.crosshair.text = ""
	kreuz = Control.new()
	kreuz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kreuz.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	kreuz.draw.connect(_kreuz_draw)
	m.crosshair.add_child(kreuz)
	m.aim_label.offset_top = 26
	m.aim_label.add_theme_font_size_override("font_size", 17)
	# [E] als Taste neben dem Fadenkreuz
	pill = HBoxContainer.new()
	pill.add_theme_constant_override("separation", 8)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grund_sb: StyleBoxFlat = m.hud_sb()  # dunkler Grund: über Laub und Brettern gut lesbar
	pill.draw.connect(func(): pill.draw_style_box(grund_sb, Rect2(Vector2.ZERO, pill.size).grow_individual(9, 5, 9, 5)))
	root.add_child(pill)
	var kp := PanelContainer.new()
	pill_taste = kp
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(0.96, 0.93, 0.86)
	ks.set_corner_radius_all(6)
	ks.border_width_bottom = 4
	ks.border_color = Color(0.55, 0.42, 0.24)
	ks.content_margin_left = 9
	ks.content_margin_right = 9
	ks.content_margin_top = 0
	ks.content_margin_bottom = 0
	kp.add_theme_stylebox_override("panel", ks)
	kp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_child(kp)
	var kl: Label = m._lbl(kp, 20, Color(0.18, 0.11, 0.05))
	kl.text = "Benutzen" if m.mobile else "E"
	kl.add_theme_font_override("font", m.font_bold)
	kl.add_theme_constant_override("outline_size", 0)
	pill_lbl = m._lbl(pill, 19, Color(1, 0.96, 0.85))
	pill_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	pill_lbl.add_theme_constant_override("outline_size", 7)
	pill_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pill.visible = false


## Geld, Rucksack und Level: je ein Brett an zwei Seilen. Dazu Uhr und Kompass aus demselben Holz
func _schilder() -> void:
	var m = main
	brett = SCHILDER.brett()
	var sp: Control = m.stats_panel
	var leer := StyleBoxEmpty.new()
	leer.content_margin_left = 26
	leer.content_margin_right = 22
	leer.content_margin_top = 12
	leer.content_margin_bottom = 10
	sp.add_theme_stylebox_override("panel", leer)
	sp.pivot_offset = Vector2(185, -24)
	var sv: Control = sp.get_child(0)
	sv.add_theme_constant_override("separation", 20)
	sv.sort_children.connect(sp.queue_redraw)
	sp.draw.connect(func():
		var y := 0.0
		var reihen: Array = sv.get_children().filter(func(c): return c.visible and c.size.y > 4.0)
		for c in reihen:
			y = maxf(y, sv.position.y + c.position.y + c.size.y)
		for x in [40.0, 262.0]:
			SCHILDER.seil(sp, x, -24.0, y)
		for i in reihen.size():
			var r := Rect2(sv.position + reihen[i].position, Vector2(330.0 if i == 0 else 270.0, reihen[i].size.y)).grow_individual(22, 8, 10, 8)
			sp.draw_style_box(brett, r))
	var ub: StyleBoxTexture = SCHILDER.brett(Vector2(20, 6))
	ub.content_margin_right = 50
	m.info_label.add_theme_stylebox_override("normal", ub)
	m.info_label.draw.connect(func():
		for x in [28.0, m.info_label.size.x - 60.0]:
			SCHILDER.seil(m.info_label, x, -16.0, 5.0))


## Kommt Geld dazu, schwingt das Schild einmal leicht aus
func _schaukeln(delta: float) -> void:
	var sp: Control = main.stats_panel
	if brett == null or schaukel == 0.0 and sp.rotation == 0.0:
		return
	schaukel -= (sp.rotation * 60.0 + schaukel * 3.0) * minf(delta, 0.05)
	sp.rotation += schaukel * minf(delta, 0.05)
	if absf(schaukel) < 0.004 and absf(sp.rotation) < 0.0008:
		schaukel = 0.0
		sp.rotation = 0.0


## Der Gastgeber sieht unten links seinen Code zum Einladen, aber nur in den ersten Minuten und solange er allein ist.
## Danach steht er im Pausenmenü (main._invite_row).
func _code_zeile() -> void:
	code_lbl.visible = not main.mobile and t0 < CODE_S and not main.build_mode and multiplayer.is_server() and main.players_node.get_child_count() < 2
	if not code_lbl.visible:
		return
	var code: String = main.einladen.mein_code()
	code_lbl.text = ("Dein Code: %s" if main.mobile else "Dein Code: %s  ·  [F2] kopiert ihn") % code if code != "" else "Code wird geholt ..."


# ---------------------------------------------------------------- Was man gerade nicht braucht, blendet weg

var ruhig := {}   # Zeile -> [letzter Wert, Sekunden seit der Änderung]


## true, solange sich der Wert gerade erst geändert hat
func _neulich(k: String, wert: Variant, dt: float) -> bool:
	if not ruhig.has(k) or ruhig[k][0] != wert:
		ruhig[k] = [wert, 0.0]
	ruhig[k][1] += dt
	return ruhig[k][1] < NACH_S


## Leerer Rucksack, unverändertes Level und die Leiste unten links (im Wald, nach den ersten Minuten) verschwinden
func _ruhig_tick(dt: float) -> void:
	var m = main
	var n: int = int(m.carry.get(m._my_id(), 0))
	var auf: bool = m.overlay_kind != "" or maus_frei
	m.bag_bar.get_parent().visible = _neulich("holz", n, dt) or n > 0 or auf
	m.xp_bar.get_parent().visible = _neulich("level", [m.prog.get("lvl", 0), m.prog.get("xp", 0.0)], dt) or auf
	if not m.mobile and m.local_player:
		var im_camp: bool = m._dist_c(m.local_player.global_position) < m.ZR[0]  # zone_at() kennt kein Camp, dort verschwand die Leiste nach fünf Minuten auch
		var da: bool = _neulich("fenster", auf, dt) or auf or im_camp or t0 < LEISTE_S or not m.cfg.tafel_auf
		leiste_a = 1.0 if da else 0.0


var leiste_a := 1.0


# ---------------------------------------------------------------- Geld pro Minute

func _geld_tick() -> void:
	var m = main
	if m.unlocked_zone < 2 and not m.tut_flags.get("sold", false):  # Runde 201: das Tagesgeschenk am Anfang ist kein Verdienst
		last_money = m.money
		rate_lbl.text = ""
		return
	if last_money < 0.0:
		last_money = m.money
	if m.money > last_money:
		einnahmen.append([t0, m.money - last_money])
		if m.money - last_money > m.money * 0.01:
			schaukel = clampf(schaukel + 0.16, -0.16, 0.16)
	last_money = m.money
	while not einnahmen.is_empty() and t0 - float(einnahmen[0][0]) > 60.0:
		einnahmen.pop_front()
	var sum := 0.0
	for e in einnahmen:
		sum += float(e[1])
	var pro_min := sum * 60.0 / clampf(t0, 10.0, 60.0)
	rate_lbl.text = "+%s / Min" % m.fmt(pro_min) if pro_min >= 1.0 else ""


# ---------------------------------------------------------------- Rucksack

var mal_nr := 0
var logs_war := [-1, -1]


## Runde 214: am Handy nur neu malen, wenn sich die Stämme ändern (ein voller Rucksack pulsiert weiter)
func _logs_neu() -> bool:
	var ist := [int(main.bag_cap()), int(main.carry.get(main._my_id(), 0))]
	var neu: bool = ist != logs_war or ist[1] >= ist[0]
	logs_war = ist
	return neu


func _logs_draw() -> void:
	var m = main
	var cap: int = m.bag_cap()
	var n: int = int(m.carry.get(m._my_id(), 0))
	m.bag_bar.visible = cap > 14
	if cap > 14:
		logs.custom_minimum_size.x = 0
		return
	var gap := 3.0
	var w := 15.0 if m.mobile else LOGS_B / cap - gap
	logs.custom_minimum_size.x = cap * (w + gap)
	var voll := n >= cap
	var puls := 0.5 + 0.5 * sin(t0 * 8.0) if voll else 0.0
	for i in cap:
		var r := Rect2(i * (w + gap), 4.0 - (3.0 * puls if voll else 0.0), w, 10)
		if i < n:
			var c := Color(0.78, 0.52, 0.27).lerp(Color(1, 0.4, 0.25), puls * 0.6)
			logs.draw_rect(r, c)
			logs.draw_rect(Rect2(r.position + Vector2(0, 6), Vector2(w, 4)), c.darkened(0.25))
			logs.draw_circle(r.position + Vector2(w - 3, 5), 3.2, Color(0.95, 0.8, 0.55))
			logs.draw_circle(r.position + Vector2(w - 3, 5), 1.2, Color(0.6, 0.38, 0.18))
		else:
			logs.draw_rect(r, Color(0, 0, 0, 0.45))
			logs.draw_rect(r, Color(0.6, 0.45, 0.3, 0.5), false, 1.0)


# ---------------------------------------------------------------- Boni

func _aktive_buffs() -> Array:
	var m = main
	var now := Time.get_ticks_msec()
	var a := []
	for b in m.my_buffs:
		var end := int(m.my_buffs[b])
		if end > now:
			if not buff_total.has(b) or end - now > int(buff_total[b]):
				buff_total[b] = end - now
				buff_neu[b] = now + 4000
			a.append([b, float(end - now) / maxf(1.0, float(buff_total[b]))])
		else:
			buff_total.erase(b)
	if m.double_until > 0.0:
		a.append(["gold", clampf(m.double_until / 30.0, 0.0, 1.0)])
	return a


var alt_ms := 0
var alt_bekannt := false   # hat in diesem Spiel schon einmal [Alt] gehalten


func _buffs_draw() -> void:
	var m = main
	var a := _aktive_buffs()
	var extra := []
	if m.is_night():
		extra.append("Nachtschicht +50 %")
	buffs.custom_minimum_size.y = (38.0 if not a.is_empty() else 0.0) + (20.0 if not extra.is_empty() else 0.0)
	var x := 17.0
	var now := Time.get_ticks_msec()
	var neu := ""
	for e in a:
		var c := Vector2(x, 18)
		buffs.draw_circle(c, 16.0, Color(0, 0, 0, 0.55))
		buffs.draw_arc(c, 15.0, -PI / 2, -PI / 2 + TAU * float(e[1]), 32, GOLD, 3.0, true)
		var tex: Texture2D = m.icon_tex(str(BUFF_ICON.get(e[0], m.funktionen.buff_icon(e[0]) if m.funktionen else "")))
		if tex:
			m.guistil.bild_eng(buffs, tex, Rect2(c - Vector2(10, 10), Vector2(20, 20)))
		else:
			var nm: String = buff_name(e[0])
			buffs.draw_string(m.font_bold, c + Vector2(-6, 6), tr(nm).left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		if int(buff_neu.get(e[0], 0)) > now:
			neu = buff_name(e[0])
		x += 38.0
	if m.mobile and m.tutor and m.tutor.tafel.visible:
		neu = ""  # sonst läuft das Feld am Handy unter Lumis Tafel
	var satz: String = tr(neu) + "!" if neu != "" else ""
	if neu != "":
		alt_ms = now + 8000
	elif not a.is_empty() and not m.mobile and not alt_bekannt and now < alt_ms:  # nur kurz nach einer neuen Wirkung und nur, bis man es einmal getan hat
		satz = tr("[Alt]: Was ist das?")
		buffs.draw_string(m.font_med, Vector2(x, 23), satz, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.96, 0.88, 0.85))
	# so breit ist das Feld, sonst läuft der Satz hinaus
	buffs.custom_minimum_size.x = x - 17.0 + m.font_bold.get_string_size(satz, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 6.0 if satz != "" else x - 17.0  # auch ohne Text: die Tafel ist nie schmaler als ihre Symbole
	if neu != "":
		buffs.draw_string(m.font_bold, Vector2(x, 24), tr(neu) + "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	if not extra.is_empty():
		buffs.draw_string(m.font_med, Vector2(2, (38.0 if not a.is_empty() else 0.0) + 15), tr(", ".join(extra)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.75, 0.85, 1.0))


func buff_name(b: String) -> String:
	return str(BUFF_NAME.get(b, main.funktionen.buff_name(b) if main.funktionen else b))


func buff_text(b: String) -> String:
	if BUFF_TEXT.has(b):
		return tr(BUFF_TEXT[b])
	var t := []
	var fu: Node = main.funktionen
	if fu.BUFF_DMG.has(b):
		t.append(tr("Deine Schläge sind %d %% stärker.") % roundi((float(fu.BUFF_DMG[b]) - 1.0) * 100.0))
	if fu.BUFF_TEMPO.has(b):
		t.append(tr("Du läufst %d %% schneller.") % roundi((float(fu.BUFF_TEMPO[b]) - 1.0) * 100.0))
	return " ".join(t)


func _rest(b: String) -> String:
	var s := int(main.double_until) if b == "gold" else int((int(main.my_buffs.get(b, 0)) - Time.get_ticks_msec()) / 1000.0)
	return "%d:%02d" % [maxi(s, 0) / 60, maxi(s, 0) % 60]


## Wo der Zeiger (am Handy der Finger) auf diesem Stück Anzeige liegt
func _zeiger(c: Control) -> Vector2:
	return c.get_global_transform().affine_inverse() * main.touch.erklaer_ort if main.mobile else c.get_local_mouse_position()


## [Titel, Text] von dem, was unter der Maus liegt: Effekte, Leiste, Symbole unten links, Fähigkeiten
func _unter_maus() -> Array:
	var p := _zeiger(buffs)
	var a := _aktive_buffs()
	for i in a.size():
		if p.distance_to(Vector2(17.0 + i * 38.0, 18)) < 19.0:
			var b: String = a[i][0]
			return [tr(buff_name(b)), buff_text(b) + "\n" + tr("Noch %s Minuten") % _rest(b)]
	if main.is_night() and Rect2(0, 38.0 if not a.is_empty() else 0.0, 200, 20).has_point(p):
		return [tr("Nachtschicht"), tr("Nachts bringt alles 50 % mehr Geld.")]
	var hb: Node = main.hotbar
	if hb.bar.is_visible_in_tree():
		var q: Vector2 = _zeiger(hb.bar)
		for i in hb.FELDER:
			if hb.feld(i).has_point(q):
				return hb.erklaeren(i)
	if leiste and leiste.is_visible_in_tree() and not main.mobile:
		var q := _zeiger(leiste)
		for i in LEISTE.size():
			if Rect2(i * LEISTE_B, 6, 58, 56).has_point(q):
				return [LEISTE[i][2], LEISTE_TEXT[i]]
	for k in main.faehig.slots:
		var pc: Control = main.faehig.slots[k].panel
		if pc.is_visible_in_tree() and Rect2(Vector2.ZERO, pc.size).has_point(_zeiger(pc)):
			return [main.ABILITIES[k].name, main.tr(main.ABILITIES[k].desc) + "\n" + main.tr(main.faehig.werte(k, main.faehig.stufe(k)))]
	return main.funktionen.erklaer.welt(main.touch.erklaer_ort if main.mobile else Vector2.INF) if (maus_frei or main.mobile) and main.funktionen else []  # Update 162: auch Dinge in der Welt


## Update 162 Ruhiger Modus: keine Zwischenrufe, nur das Wichtige
func ruhe() -> bool:
	return bool(main.cfg.get("ruhe", false))


## Maus drüber = Kärtchen. Im Spiel ist der Zeiger weg: [Alt] halten holt ihn her
var unter := []              # was unter der Maus liegt


func _erklaeren() -> void:
	if main.mobile:
		if main.touch and (main.touch.erklaert or main.touch.lang or (karte and karte.visible)):
			_karte_zeigen(_unter_maus() if main.touch.erklaer_ort != Vector2.INF else [], main.touch.erklaer_ort)
		return
	var alt: bool = Input.is_action_pressed("namen") and main.overlay_kind == "" and not main.build_mode and get_window().has_focus()
	if alt and not maus_frei and main.steuert():
		maus_frei = true
		alt_bekannt = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif maus_frei and not alt:
		maus_frei = false
		if main.overlay_kind == "":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		unter = []
	elif Engine.get_process_frames() % 6 == 0:  # die Suche unter der Maus ist teuer, die Karte selbst folgt in jedem Bild
		unter = _unter_maus()
	_karte_zeigen(unter, main.ui_root.get_global_mouse_position())


func _karte_zeigen(was: Array, wo: Vector2) -> void:
	if karte == null:
		karte = PanelContainer.new()
		karte.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card"))
		karte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		karte.z_index = 200
		main.ui_root.add_child(karte)
		var t: RichTextLabel = main.guistil.absatz(karte, "")
		t.custom_minimum_size = Vector2(300, 0)
	karte.visible = not was.is_empty()
	if was.is_empty():
		return
	var tx: RichTextLabel = karte.get_child(0)
	var neu := "[b]%s[/b]\n%s" % [tr(str(was[0])), tr(str(was[1]))]
	if tx.text != neu:
		tx.text = neu
		karte.reset_size()
	var feld: Vector2 = main.ui_root.size
	var pos: Vector2 = wo - main.ui_root.global_position + Vector2(18, 22)
	karte.position = Vector2(clampf(pos.x, 8, feld.x - karte.size.x - 8), pos.y if pos.y + karte.size.y < feld.y - 8 else pos.y - karte.size.y - 40)


# ---------------------------------------------------------------- Ziel

## Kleines Fenster und Anzeige ganz klein gestellt: das Wichtigste bleibt lesbar (im normalen kleinen Fenster hilft schon main._ui_groesse)
func lesbar() -> float:
	return 1.0 if main.mobile else clampf(0.7 / main.get_window().content_scale_factor, 1.0, 1.3)


func _ziel_tick() -> void:
	var gr := Vector2.ONE * lesbar()
	quests.scale = gr
	if leiste.scale != gr:  # wächst von unten links; die Zeile mit dem Code rückt mit
		leiste.pivot_offset = Vector2(0, leiste.size.y)
		leiste.scale = gr
		leiste.queue_redraw()
		if not main.mobile:
			code_lbl.offset_top = -44 - 82 * gr.y
			code_lbl.offset_bottom = code_lbl.offset_top + 26
	var tisch: bool = main.overlay_kind == "" and not main.halle.target(main.local_player.global_position).is_empty() if main.halle and main.local_player else false
	var bunt: bool = main.mobile and main.funktionen != null and main.funktionen.campmusik.ich >= 0  # Instrument: die bunten Felder brauchen den Platz
	quests.modulate.a = 0.0 if tisch or bunt else 1.0  # Glücks-Halle: das Ergebnis und der Jackpot stehen genau dahinter
	main.stats_panel.scale = gr
	quests.tick()
	ziel = quests.ziel.pos
	ziel_name = quests.ziel.ort
	var wv: Node = main.funktionen.wegvogel if main.funktionen else null
	if wv and wv.ziel != Vector3.INF and not main.raten.lernt_noch():  # Runde 217: dorthin laufen gerade die Pfeile am Boden
		ziel = wv.ziel
		ziel_name = "Neuer Ort"


func abgabe(pp: Vector3) -> Vector3:
	var m = main
	var best: Vector3 = m.kreise.verkauf(m._flat(pp)) if m.kreise else Vector3.INF  # in den Kreis, nicht hinter den Stand: dort stand "Du bist da!" und nichts passierte
	if best == Vector3.INF:
		best = m.station_pos.get("muehle", m.SPAWN)
	var bd: float = m._flat(pp).distance_to(m._flat(best))
	for z in range(2, m.unlocked_zone + 1):
		for q in m._truck_spots(z):
			var p: Vector3 = m._flat(q) + m.kreise.LKW_VOR
			var d: float = m._flat(pp).distance_to(p)
			if d < bd:
				bd = d
				best = p
	return best


func mauer(pp: Vector3) -> Vector3:
	var m = main
	var d: Vector3 = pp - m.CENTER
	return m.grenze(atan2(d.z, d.x), m.ZR[m.unlocked_zone])


# ---------------------------------------------------------------- Fadenkreuz

func _ring_tick() -> void:
	if fake_aim:  # nur fuer Testbilder (--u89aim)
		main.aim_info = {"hp": 6, "max": 10, "key": "t", "near": true}
	var inf: Dictionary = main.aim_info
	var an: bool = not inf.is_empty() and main.overlay_kind == "" and not main.build_mode
	ring.visible = an
	if an:
		ring.queue_redraw()
	if kreuz:
		var gold: bool = _kreuz_gold()
		if gold != kreuz_war:  # Runde 214: sieht sonst in jedem Bild gleich aus
			kreuz_war = gold
			kreuz.queue_redraw()


var kreuz_war := false
func _kreuz_gold() -> bool:
	return not main.aim_info.is_empty() or (main.interact.geht and main.prompt_label.text != "")


## Fadenkreuz: vier kurze Striche mit Luecke und Punkt, dunkel umrandet. Zielt man auf etwas, wird es golden und enger.
func _kreuz_draw() -> void:
	var ziel := _kreuz_gold()
	var gap := 3.0 if ziel else 4.5
	var ln := 5.0
	var col := Color(1.0, 0.85, 0.4) if ziel else Color(1, 1, 1, 0.92)
	var dunkel := Color(0.08, 0.05, 0.02, 0.75)
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var a: Vector2 = d * gap
		var b: Vector2 = d * (gap + ln)
		kreuz.draw_line(a - d * 1.0, b + d * 1.0, dunkel, 4.0)
		kreuz.draw_line(a, b, col, 2.0)
	kreuz.draw_rect(Rect2(-1.5, -1.5, 3, 3), dunkel)
	kreuz.draw_rect(Rect2(-0.75, -0.75, 1.5, 1.5), col)


func _ring_draw() -> void:
	var m = main
	ring.position.y = maxf((144.0 if m.mobile else 82.0) + (m.tutor.platz_alt if m.tutor else 0.0), m.meld.unten() + 8.0)  # unter der Meldung
	var inf: Dictionary = m.aim_info
	if inf.is_empty():
		return
	var w := ring.size.x
	var frac := clampf(float(inf.hp) / maxf(1.0, float(inf.max)), 0.0, 1.0)
	var col := Color(0.45, 0.95, 0.4).lerp(Color(1, 0.35, 0.25), 1.0 - frac)
	ring.draw_style_box(ring_sb, Rect2(Vector2.ZERO, ring.size))
	var k: String = str(inf.get("key", "t"))
	var icon := "tool%d" % m.tool_m(m.tool_tier())
	if (k.begins_with("o") or k.begins_with("z")) and m.wz2 and m.wz2.hat("spitz"):
		icon = "wz_spitzhacke"
	var tex: Texture2D = m.icon_tex(icon)
	if tex:
		m.guistil.bild_eng(ring, tex, Rect2(10, 9, 32, 32))
	# Name und Leben stehen zusammen hier, unter dem Fadenkreuz nur noch, was man tun soll
	var stand: String = "%s / %s" % [m.fmt(inf.hp), m.fmt(inf.max)]
	var sb: float = m.font_bold.get_string_size(stand, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	ring.draw_string(m.font_bold, Vector2(w - 12.0 - sb, 22), stand, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.96, 0.85))
	var name: String = m.tr(str(inf.get("name", "")).get_slice("  (", 0))  # "(Wächter der Zone 4)" passt nicht hinein und steht über seinem Kopf
	var platz := w - 72.0 - sb
	var gr := 17
	while gr > 12 and m.font_bold.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x > platz:
		gr -= 1
	ring.draw_string(m.font_bold, Vector2(50, 22), name, HORIZONTAL_ALIGNMENT_LEFT, platz, gr, GOLD)
	var bar := Rect2(50, 31, w - 62, 9)
	ring.draw_rect(bar.grow(1), Color(0, 0, 0, 0.6))
	ring.draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), col)
	ring.draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, 3)), Color(1, 1, 1, 0.25))
	if not bool(inf.get("near", true)):
		ring.draw_rect(bar.grow(2), Color(1, 1, 1, 0.25 + 0.2 * sin(t0 * 6.0)), false, 2.0)


## Mitte der Pille, notfalls unter Lumis Tafel geschoben
static func _neben_tafel(ort: Vector2, gr: Vector2, tafel: Rect2) -> Vector2:
	if tafel.has_area() and tafel.grow(6.0).intersects(Rect2(ort - gr * 0.5, gr)):
		return Vector2(ort.x, tafel.end.y + gr.y * 0.5 + 8.0)
	return ort


## Kontrollbilder (--hinweisbild): liegt der Hinweis auf dem Titel vom Schild?
func hinweis_posen() -> void:
	var m = main
	m.cfg.sprache = 0
	m.SPRACHE.setzen(0)
	m.unlocked_zone = 6
	m.money = 1e6
	m.baustellen.alles_bauen()
	var h = m.halle
	var w: Node3D = m.funktionen.wetterwette.node
	for e in [["karten", h.hall, h.HL_POS], ["huetchen", h.hall, h.HUT_POS], ["wetter", w, Vector3(0, 0, -0.6)]]:
		if e[1] == null:
			continue
		for hoch in [1.3, 2.1]:
			m.shot_posen.append(["hinweis_%s_%d" % [e[0], int(hoch * 10)], func():
				m.day_time = 0.5
				var n: Node3D = e[1]
				for i in 60:  # neue Orte tauchen erst nach ein paar Sekunden auf
					if n.is_visible_in_tree():
						break
					await get_tree().create_timer(0.5).timeout
				m._pose(n.global_transform * (e[2] + Vector3(0.3, 0.3, -2.0)), n.global_transform * (e[2] + Vector3(0, hoch, 0)), 0.05)
				m.local_player.pitch = atan2(hoch - 1.6, 2.0)])


## Titel auf Schildern bleiben lesbar: der Hinweis rutscht darunter, ohne Platz darüber. Ist nirgends frei, bleibt er, wo er war
static func _unter_schrift(ort: Vector2, gr: Vector2, felder: Array, tief: float, hoch := 130.0) -> float:
	for runter in [true, false]:
		var y := ort.y
		for n in felder.size() + 1:
			var im_weg := felder.filter(func(r): return r.intersects(Rect2(Vector2(ort.x, y) - gr * 0.5, gr)))
			if im_weg.is_empty():
				if y <= tief and (y >= hoch or y == ort.y):
					return y
				break
			y = im_weg[0].end.y + gr.y * 0.5 + 6.0 if runter else im_weg[0].position.y - gr.y * 0.5 - 6.0
	return ort.y


## Links neben die Info-Karte, und wenn dort kein Platz ist, darunter
static func _neben_karte(ort: Vector2, gr: Vector2, karte: Rect2) -> Vector2:
	if not karte.grow(6.0).intersects(Rect2(ort - gr * 0.5, gr)):
		return ort
	var x := karte.position.x - gr.x * 0.5 - 10.0
	return Vector2(x, ort.y) if x - gr.x * 0.5 >= 16.0 else Vector2(ort.x, karte.end.y + gr.y * 0.5 + 8.0)


## Der Hinweis hängt als Taste mit Text über dem Ding in der Welt (interact.gd). Grau ohne Taste = geht gerade nicht, mit Grund.
var pill_form := []
var pill_felder: Array = []
var pill_frisch := 0


func _pill_tick() -> void:
	var m = main
	var p: String = m.prompt_label.text
	var it: Node = m.interact
	var frage: bool = m.touch != null and m.touch.erklaert  # [Was ist das?]: dort steht schon die Erklärung
	if frage or m.build_mode or p == "" or it.ziel.is_empty() or not (it.geht or it.text != ""):
		pill.visible = false
		m.prompt_label.visible = not frage
		return
	pill.visible = true
	m.prompt_label.visible = false
	var schuss: bool = it.ziel[-1] is String and it.ziel[-1] == "schuss"
	pill_taste.visible = p.begins_with("[E]") and not (schuss and m.mobile)  # dort heißt der große Knopf selbst "Schießen"
	if not m.mobile:
		(pill_taste.get_child(0) as Label).text = m._bind_text("interact").split(" / ")[0]  # die eigene Taste
	var t := p.trim_prefix("[E]").strip_edges()
	if t != pill_lbl.text:
		pill_lbl.text = t
		pill_lbl.custom_minimum_size.x = minf(330.0, m.font_bold.get_string_size(tr(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 14.0)
	pill_lbl.modulate = Color.WHITE if it.geht else Color(0.78, 0.78, 0.76)
	var form := [t, pill_taste.visible, tr(t)]
	if form != pill_form:
		pill_form = form
		pill_frisch = 4
	if pill_frisch > 0:  # nur nach einem neuen Text, sonst rechnet Godot die Größe in jedem Bild neu
		pill_frisch -= 1
		pill.reset_size()
	var bild: Vector2 = root.size
	var mitte := bild * 0.5
	var wo: Vector3 = it.oben()
	var cam: Camera3D = m.local_player.cam if m.local_player else null
	var ort := mitte + Vector2(44.0 + pill.size.x * 0.5, 0)  # Ziel ohne Ort: neben dem Fadenkreuz
	if wo != Vector3.INF and cam and not cam.is_position_behind(wo):
		ort = cam.unproject_position(wo) - root.global_position - Vector2(0, pill.size.y * 0.5 + 6.0)
		if absf(ort.x - mitte.x) < pill.size.x * 0.5 + 16.0 and absf(ort.y - mitte.y) < pill.size.y * 0.5 + 22.0:
			ort.y = mitte.y - pill.size.y * 0.5 - 22.0  # Fadenkreuz bleibt frei
		var blasen: Node = m.funktionen.sprechblasen if m.funktionen else null
		if blasen:
			if pill_felder.is_empty() or not m.mobile or mal_nr % 4 == 0:  # Runde 214: am Handy reicht das zehnmal pro Sekunde
				pill_felder = [Rect2(mitte - Vector2(16, 22), Vector2(32, 44))]
				for l in blasen.schilder:
					var r: Rect2 = blasen.schrift_rect(cam, l)
					if r.size.y > 20.0 and r.size.y < bild.y * 0.4:
						pill_felder.append(Rect2(r.position - root.global_position, r.size))
			ort.y = _unter_schrift(ort, pill.size, pill_felder, bild.y - 200.0)
	if it.ziel.size() > 1 and str(it.ziel[1]) in ["ritzen", "wuerfel"]:
		ort = Vector2(mitte.x, bild.y - (200.0 if m.mobile else 150.0))  # am Baum bleibt der Stamm frei, da sitzt der Kombo-Punkt; am Spieltisch das Schild darüber
	if schuss:
		ort = Vector2(mitte.x, 0)  # an der Schleuder der Holzburg liegt das Feld rund ums Fadenkreuz: Treffer und Zeit stehen oben
	var rand := pill.size * 0.5 + Vector2(16, 16)
	ort = ort.clamp(rand + Vector2(0, 80), bild - rand - Vector2(0, 90))  # erst ins Bild, dann den Karten ausweichen
	var karte: Control = m.stationen.karte if m.stationen else null
	if karte and karte.is_visible_in_tree() and Rect2(ort - pill.size * 0.5, pill.size).grow(6.0).intersects(Rect2(karte.position, karte.size * karte.scale)):
		var hoch := karte.position.y - pill.size.y - 10.0  # nicht hinter die Info-Karte
		if m.meld and hoch < m.meld.unten() + 8.0 and m.meld.unten() > 0.0:  # darüber liegt eine Meldung: links neben die Karte
			ort.x = karte.position.x - pill.size.x * 0.5 - 10.0
		else:
			ort.y = hoch + pill.size.y * 0.5
	var ziele := Rect2(quests.kasten.global_position - root.global_position, quests.kasten.size * quests.scale)
	if quests.visible and ziele.intersects(Rect2(ort - pill.size * 0.5, pill.size)):
		ort.x = ziele.position.x - pill.size.x * 0.5 - 10.0
	if m.tutor and m.tutor.tafel and m.tutor.tafel.visible:
		ort = _neben_tafel(ort.max(rand + Vector2(0, 80)), pill.size, Rect2(m.tutor.tafel.global_position - root.global_position, m.tutor.tafel.size))
	var meld: Control = m.meld.karte if m.meld else null
	if meld and meld.visible:
		ort = _neben_tafel(ort.max(rand + Vector2(0, 80)), pill.size, Rect2(meld.position, meld.size * meld.scale))
	if karte and karte.is_visible_in_tree():  # Meldung oder Lumi haben ihn vielleicht erst dahinter geschoben
		ort = _neben_karte(ort.clamp(rand + Vector2(0, 80), bild - rand - Vector2(0, 90)), pill.size, Rect2(karte.position, karte.size * karte.scale))
	if m.mobile and m.touch and not schuss:  # Runde 214: nie unter einem Knopf, sonst fehlt der halbe Satz
		for b in m.touch.knoepfe:
			var kn: Rect2 = m.touch._flaeche(b)
			kn.position += m.touch.global_position - root.global_position
			if kn.grow(6.0).intersects(Rect2(ort - pill.size * 0.5, pill.size)):
				ort.x = kn.end.x + pill.size.x * 0.5 + 8.0 if kn.get_center().x < mitte.x else kn.position.x - pill.size.x * 0.5 - 8.0
	if m.mobile and m.touch and m.touch.am_tisch():  # Glücks-Halle: das Schild oben und die Walzen bleiben frei
		ort = Vector2(mitte.x, bild.y + m.touch.TISCH_Y - 50.0 - pill.size.y * 0.5)  # zwischen Tisch und Knöpfen
	pill.position = (ort.clamp(rand + Vector2(0, 80), bild - rand - Vector2(0, 90)) - pill.size * 0.5).round()


# ---------------------------------------------------------------- Symbole mit Taste unten links

func _leiste_draw() -> void:
	var f: Font = main.font_bold
	var g := leiste.scale.x  # in kleinen Fenstern ist die Leiste größer: Schrift gleich in der echten Größe malen, gestreckt wird sie matschig
	var schrift := func(pos: Vector2, text: String, breit: float, gross: int, farbe: Color, rand := 0) -> void:
		leiste.draw_set_transform(pos, 0.0, Vector2.ONE / g)
		if rand > 0:
			leiste.draw_string_outline(f, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_CENTER, breit * g, roundi(gross * g), rand, Color(0, 0, 0, 0.9))
		leiste.draw_string(f, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_CENTER, breit * g, roundi(gross * g), farbe)
		leiste.draw_set_transform(Vector2.ZERO)
	for i in LEISTE.size():
		var e: Array = LEISTE[i]
		var neu: bool = i == 0 and not main.cfg.tafel_auf  # die Holztafel hüpft und leuchtet, bis man sie einmal offen hatte
		var x := i * LEISTE_B
		var hopp := absf(sin(t0 * 3.2)) * 6.0 if neu else 0.0
		var feld := Rect2(x, 6 - hopp, 58, 56)
		leiste.draw_style_box(main.guistil.leiste_sb(neu), feld)
		var bild: Texture2D = main.icon_tex(e[1])
		if bild:
			main.guistil.bild_eng(leiste, bild, Rect2(feld.position + Vector2(8, 7), Vector2(42, 42)))
		main.guistil.kappe(leiste, feld.position + Vector2(-4, -5), main._bind_text(e[0]).get_slice(" / ", 0))
		schrift.call(Vector2(x - 8, 78), tr(e[2]), LEISTE_B, 15, GOLD if neu else Color(1, 0.96, 0.85), 5)
		var geht: int = main.raten.moeglich() if i == 0 else 0
		if geht > 0:  # so viele Verbesserungen kann man gerade bezahlen
			var mitte := feld.position + Vector2(feld.size.x - 9, feld.size.y - 10)
			leiste.draw_circle(mitte, 13.0, Color(0.13, 0.07, 0.03))
			leiste.draw_circle(mitte, 11.0, Color(0.24, 0.6, 0.2))
			schrift.call(mitte + Vector2(-13, 5), str(mini(geht, 99)), 26, 14, Color.WHITE)


# ---------------------------------------------------------------- Uhr

func _uhr_draw() -> void:
	var m = main
	var c := uhr.size * 0.5
	var r := c.x - 2.0
	# obere Haelfte Himmel: Sonne laeuft am Tag ueber den Bogen, nachts der Mond
	var a := PI + TAU * fmod(m.day_time + 0.75, 1.0)
	var tag: bool = not m.is_night()
	uhr.draw_circle(c, r, Color(0.45, 0.72, 0.95) if tag else Color(0.1, 0.14, 0.32))
	uhr.draw_rect(Rect2(c.x - r, c.y + 2, r * 2, r - 2), Color(0.3, 0.55, 0.22) if tag else Color(0.08, 0.18, 0.1))
	var sp := c + Vector2(cos(a), sin(a)) * r * 0.62
	if tag:
		uhr.draw_circle(sp, r * 0.32, Color(1, 0.86, 0.3), true, -1.0, true)
	else:
		uhr.draw_circle(sp, r * 0.32, Color(0.95, 0.95, 0.85), true, -1.0, true)
		uhr.draw_circle(sp + Vector2(r * 0.14, -r * 0.08), r * 0.26, Color(0.1, 0.14, 0.32), true, -1.0, true)
	uhr.draw_arc(c, r + 1, 0, TAU, 40, Color(1, 0.9, 0.6, 0.6), 2.0, true)


## Update 87 (Testlauf: ueberall schwebende Namen): Namen und Schilder in der Welt erscheinen nur,
## wenn man in ihre Richtung schaut und nah genug ist, hoechstens 3 auf einmal. Alles andere blendet weg.
var namen_acc := 0.0
var namen_an := {}


## Update 147: in den Hallen steht der Name am Balken, der schwebende wäre doppelt
func _in_halle(l: Node) -> bool:
	if not l.has_meta("halle"):
		var p := l.get_parent()
		while p.get_parent() != main and p.get_parent() != null:
			p = p.get_parent()
		l.set_meta("halle", main.hallen.BUCHT.has(str(p.name).trim_prefix("station_")))
	return l.get_meta("halle")


var namen_alle: Array = []


func _blick_namen(delta: float) -> void:
	var cam := main.get_viewport().get_camera_3d()
	if cam == null:
		return
	namen_acc += delta
	if namen_acc >= 0.12:
		namen_acc = 0.0
		var cp: Vector3 = cam.global_position
		var fw: Vector3 = -cam.global_basis.z
		var kand := []
		for l in get_tree().get_nodes_in_group("wname"):
			var lb := l as Label3D
			if lb == null or lb.has_meta("doppelt") or _in_halle(lb) or not lb.is_visible_in_tree():
				continue
			var v: Vector3 = lb.global_position - cp
			var d := v.length()
			var gross: bool = lb.font_size >= 44
			if d > (24.0 if gross else 10.0) or d < (4.0 if gross else 1.5):  # direkt davor wäre der Name riesig, dort sagt der Hinweis schon alles
				continue
			var dot := fw.dot(v / maxf(d, 0.01))
			if (d > 2.5 or dot < 0.2) and dot < (0.93 if gross else 0.965):
				continue
			kand.append([(1.0 - dot) * 40.0 + d * 0.15, lb])
		kand.sort_custom(func(a, b): return a[0] < b[0])
		namen_an.clear()
		namen_alle = get_tree().get_nodes_in_group("wname").filter(func(l): return l is Label3D and (l.visibility_range_end <= 0.0 or l.global_position.distance_to(cp) < l.visibility_range_end + 5.0))
		for i in mini(3, kand.size()):
			namen_an[kand[i][1]] = true
		for lb: Label3D in namen_alle:  # Runde 215: ganz durchsichtig kostete jeder Name trotzdem zwei Zeichen-Aufrufe
			var stumm: bool = lb.modulate.a == 0.0 and lb.outline_modulate.a == 0.0 and not namen_an.has(lb)
			if stumm != lb.has_meta("stumm"):
				lb.set_meta("stumm", true) if stumm else lb.remove_meta("stumm")
				RenderingServer.instance_set_layer_mask(lb.get_instance(), 0 if stumm else lb.layers)
	var k := clampf(delta * 8.0, 0.0, 1.0)
	for l in namen_alle:  # weiter weg zeichnet Godot sie ohnehin nicht
		if is_instance_valid(l):
			var lb: Label3D = l
			if lb.modulate.a == 0.0 and lb.outline_modulate.a == 0.0 and not namen_an.has(lb):
				continue  # Update 129: unsichtbar und bleibt es, nichts zu tun (spart die meiste Zeit)
			# eigener Alpha-Wert, weil andere Skripte die Farbe (samt Alpha) neu setzen; hud2 laeuft zuletzt
			var a := lerpf(float(lb.get_meta("na", 0.0)), 1.0 if namen_an.has(lb) else 0.0, k)
			if a < 0.004 and not namen_an.has(lb):
				a = 0.0
			lb.set_meta("na", a)
			lb.modulate.a = a
			lb.outline_modulate.a = a
