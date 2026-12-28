extends "res://zielmodul.gd"
## Update 162 Neues Rucksack-Fenster ([Tab]) mit Suche, Merkzettel und Einkaufsliste.
## - Große Kacheln, sortiert sich selbst: Neues zuerst (roter Punkt), dann was man benutzen kann, dann Wertvolles, dann Zutaten.
## - Rechts steht groß, was das gewählte Ding ist, wofür man es braucht und woher es kommt.
## - Schloss: was man behalten will, bleibt beim Knopf "Alles verkaufen" liegen. Zutaten sind von Anfang an abgeschlossen.
## - Suche: "Kohle" zeigt, wo es das gibt. "Zeig mir den Weg" merkt sich das Ziel, dann führen Ziel-Karte, Kompass und Pfeile hin (zielkarte.gd).
## - Einkaufsliste fürs ganze Team: main.prog.einkauf [[Sache, Anzahl, von wem]], höchstens 8.
## Je Rechner gemerkt: cfg.sperre {Sache: bool}, cfg.gesehen [Sachen], cfg.merk {art, id, von}

const SPALTEN := 5
const KACHEL := Vector2(118, 126)
const ROT := Color(0.9, 0.16, 0.1)
const LISTE_MAX := 8
const REITER := ["Alles", "Zum Benutzen", "Zum Verkaufen", "Zutaten", "Einkaufsliste"]
const FRUCHT := "Fällt manchmal aus einer Baumkrone."
const BANK := "Bastelst du an der Werkbank."
const INSEL := "Gibt es auf den Inseln hinter dem Mega-Baum."
const KESSEL := "Braust du im Hexenkessel der geheimen Hütte."
const SCHREINER := "Baust du in der Schreinerei."
const ANGELN := "Angelst du am Teich."
const MINE := "Findest du unten in der Mine."
## Sache -> [woher, Ort: "" = Wald, "mine", "geheim", "vulkan", "insel" oder ein Platz im Camp, wofür (Zutaten)]
const WOHER := {
	"kokos": [FRUCHT, ""], "melone": [FRUCHT, ""], "banane": [FRUCHT, ""], "gold": ["Fällt ganz selten aus einer Baumkrone.", ""],
	"juwel": ["Steckt in Tempeln und in großen Wächtern.", "", "Damit machst du deine Axt stärker."],
	"fisch": [ANGELN, "teich", "Grill ihn am Lagerfeuer."], "goldfisch": [ANGELN, "teich"], "stiefel": [ANGELN, "teich"], "ente": [ANGELN, "teich", "Der Kurator im Museum möchte eine."],
	"honig": ["Machen deine Bienen auf der Bienenwiese.", "Bienenwiese", "Je mehr Blumen blühen, desto mehr Honig gibt es."],
	"grillfisch": ["Grill einen Barsch am Lagerfeuer.", "feuer"],
	"stuhl": [SCHREINER, "schreinerei"], "tisch": [SCHREINER, "schreinerei"], "schrank": [SCHREINER, "schreinerei"], "pferd": [SCHREINER, "schreinerei"], "boot": [SCHREINER, "schreinerei"], "thron": [SCHREINER, "schreinerei"],
	"holzkiste": [SCHREINER, "schreinerei"], "leiter": [SCHREINER, "schreinerei"], "fass": [SCHREINER, "schreinerei"], "glaterne": [SCHREINER, "schreinerei"], "haengematte": [SCHREINER, "schreinerei"],
	"kohle": ["Macht der Meiler aus Holz.", "Kohlenmeiler", "Schmied Konrad kauft sie gern."],
	"karte": ["Bringen deine Helfer von einer Erkundung mit.", "ExpeditionsTor"], "schnipsel": ["Bringen deine Helfer von einer Erkundung mit.", "ExpeditionsTor", "Genug Schnipsel ergeben eine Schatzkarte."],
	"samen": ["Bringen deine Helfer von einer Erkundung mit.", "ExpeditionsTor", "Damit wächst in der Baumschule Edelholz."], "edelholz": ["Wächst in der Baumschule. Glühende Bäume geben es bei Sonnenaufgang.", "Baumschule", "Daraus baut der Tischler besonders Wertvolles."],
	"tabak": ["Wächst im Garten der geheimen Hütte.", "geheim", "Kommt in den Mischer der Hütte."], "gras": ["Wächst im Garten der geheimen Hütte.", "geheim", "Kommt in den Mischer der Hütte."],
	"zigarette": ["Drehst du in der geheimen Hütte.", "geheim"], "joint": ["Drehst du in der geheimen Hütte.", "geheim"], "zigarre": ["Drehst du in der geheimen Hütte.", "geheim"],
	"trank_kraft": ["Braust du im Hexenkessel der geheimen Hütte. Der sture Baum hat auch einen.", "geheim"], "trank_flink": [KESSEL, "geheim"], "trank_glueck": [KESSEL, "geheim"], "feuerwerk": [KESSEL, "geheim"],
	"sporen": [INSEL, "insel"], "fossil": [INSEL, "insel", "Der Kurator im Museum möchte eins."], "eiskristall": [INSEL, "insel"],
	"splitter": ["Bekommst du, wenn du eine alte Axt zerlegst.", "schmiede", "Damit machst du andere Äxte besser."],
	"kupfer": [MINE, "mine", "Die Zwergen-Schmiede braucht es."], "eisen": [MINE, "mine", "Die Zwergen-Schmiede braucht es."], "gluterz": [MINE, "mine", "Die Zwergen-Schmiede braucht es."],
	"kristall": [MINE, "mine", "Die Zwergen-Schmiede braucht ihn."], "bernstein": [MINE, "mine", "Die Zwergen-Schmiede braucht ihn."], "relikt": [MINE, "mine", "Der Kurator im Museum möchte eins."],
	"obsidian": ["Fliegt aus dem Vulkan.", "vulkan", "Der Kurator im Museum möchte einen."],
	"pilz": ["Wächst nach Regen im Wald.", ""], "goldpilz": ["Wächst ganz selten im Wald.", ""], "harz": ["Tropft beim Hacken manchmal aus dem Baum.", "", "Daraus kocht die Harz-Küche Fackeln und Leim."],
	"seite": ["Fällt manchmal aus einem Baum.", "", "Lies sie im Buch."],
	"kiste": ["Hängt manchmal in einer Baumkrone.", ""], "glueck": ["Gibt es bei jeder neuen Zone.", ""], "gitarre": ["Sie steht neben der Bühne am Lagerfeuer.", "feuer"],
	"keil": [BANK, "werkbank"], "sandale": [BANK, "werkbank"], "scheuche": [BANK, "werkbank"]}

var tab := 0
var sucht := false   # Handy: Suchfeld und Sorten sind aufgeklappt
var gewaehlt := ""
var suche := ""
var war_fokus := false
var links: VBoxContainer
var rechts: VBoxContainer
var feld: LineEdit
var acc := 0.0
var liste_da := {}         # Einkaufsliste: schon gemeldet


# ---------------------------------------------------------------- Wissen über Sachen

static func zutat(k: String) -> bool:
	return WOHER.has(k) and (WOHER[k] as Array).size() > 2


## Bleibt beim Knopf "Alles verkaufen" liegen. Zutaten von Anfang an, alles andere nur, wenn man es abschließt.
func gesperrt(k: String) -> bool:
	return bool(main.cfg.get("sperre", {}).get(k, zutat(k) or str(main.ITEMS[k].use) != ""))


func sperren(k: String, an: bool) -> void:
	var d: Dictionary = main.cfg.get("sperre", {}).duplicate()
	d[k] = an
	main.cfg["sperre"] = d
	main._save_settings()
	main.play_sfx("kiste", null, -12.0, 1.4)
	_neu()


func ist_neu(k: String) -> bool:
	return not k in main.cfg.get("gesehen", [])


func angesehen(k: String) -> void:
	if ist_neu(k):
		main.cfg["gesehen"] = main.cfg.get("gesehen", []) + [k]
		main._save_settings()


## Gibt es etwas Neues im Rucksack? (Punkt am Rucksack in hud2.gd)
func neues() -> bool:
	return main.my_inv.keys().any(func(k): return int(main.my_inv[k]) > 0 and main.ITEMS.has(k) and ist_neu(k))


func menge(k: String) -> int:
	return int(main.my_inv.get(k, 0)) + int(main.prog.get("regal", {}).get(k, 0))


## Selbst sortiert: Neues, dann Benutzbares, dann Wertvolles, dann Zutaten. Innen das Wertvollste zuerst.
func sortiert(nur := 0) -> Array:
	var l: Array = main.ITEMS.keys().filter(func(k): return int(main.my_inv.get(k, 0)) > 0 and (nur == 0 or (nur == 1 and main.ITEMS[k].use != "") or (nur == 2 and not gesperrt(k)) or (nur == 3 and zutat(k))))
	var rang := func(k: String) -> int:
		if k in main.SACHEN.MUSEUM:  # Museums-Funde liegen immer nebeneinander
			return 1 if main.SACHEN.MUSEUM.any(func(x): return int(main.my_inv.get(x, 0)) > 0 and ist_neu(x)) else 5
		return 0 if ist_neu(k) else (2 if main.ITEMS[k].use != "" else (4 if zutat(k) else 3))
	l.sort_custom(func(a, b):
		var ra: int = rang.call(a)
		var rb: int = rang.call(b)
		return ra < rb if ra != rb else main.item_value(a) * main.my_inv[a] > main.item_value(b) * main.my_inv[b])
	return l


func verkaufbar() -> Array:
	var n := 0
	var g := 0.0
	for k in main.ITEMS:
		var c := int(main.my_inv.get(k, 0))
		if c > 0 and not gesperrt(k):
			n += c
			g += main.item_value(k) * c
	return [n, g]


## Welt-Punkt für ein Kürzel aus WOHER, ein Gebäude oder eine Baustelle
func punkt(o: String) -> Vector3:
	var m = main
	match o:
		"":
			var z: int = m.unlocked_zone
			var d: Vector3 = m.local_player.global_position - m.CENTER if m.local_player else Vector3(0, 0, -50)
			return m._at_q(atan2(d.z, d.x) if d.length() > 30.0 else -PI / 2, (float(m.ZR[z - 1]) + float(m.ZR[z])) * 0.5)
		"feuer":
			return m._flat(m.FIRE_POS)
		"mine":
			return m.mine_door()
		"geheim":
			return m.GEHEIM_POS
		"vulkan":
			return m.VULKAN_POS
		"insel":
			return m.mega_pos()
	if m.LP.PLAN.has(o):
		return m.LP.ort(o)
	return m._flat(m.station_pos.get(o, m.FIRE_POS))


func ortsname(o: String) -> String:
	if main.LP.PLAN.has(o):
		return main.LP.PLAN[o][5]
	return {"": "Wald", "feuer": "Lagerfeuer", "mine": "Mine", "geheim": "Geheime Hütte", "vulkan": "Vulkan", "insel": "Inseln", "werkbank": "Werkbank"}.get(o, "Camp")


# ---------------------------------------------------------------- Merkzettel (zielkarte.naechstes fragt gemerkt())

func merken(art: String, id: String) -> void:
	main.cfg["merk"] = {} if art == "" else {"art": art, "id": id, "von": menge(id) if art == "ding" else 0}
	main._save_settings()
	if art != "":
		main.notify_local("Gemerkt! Folge der Karte oben rechts.")
		main.open_overlay("")
	else:
		_neu()


## Das gemerkte Ziel für die Ziel-Karte oder {}
func gemerkt() -> Dictionary:
	var d: Dictionary = main.cfg.get("merk", {})
	var id := str(d.get("id", ""))
	match str(d.get("art", "")):
		"ding":
			if main.ITEMS.has(id) and WOHER.has(id):
				var w: Array = WOHER[id]
				return {"id": "merk_" + id, "icon": "item_" + id, "titel": tr("Gemerkt: %s") % tr(main.ITEMS[id].name), "text": w[0], "pos": punkt(w[1]), "ort": ortsname(w[1]), "wichtig": true}
		"ort":
			if main.baustellen.BAU.has(id):
				var b: Array = main.baustellen.BAU[id]
				return {"id": "merk_" + id, "icon": bild_bau(id), "titel": tr("Gemerkt: %s") % tr(b[0]), "text": b[4] + ".", "pos": punkt(b[3][0]), "ort": b[0], "wichtig": true}
		"holz":
			var z := int(id)
			if z >= 1 and z <= main.unlocked_zone:
				return {"id": "merk_z" + id, "icon": "ha_%d" % z, "titel": tr("Gemerkt: %s") % tr(main.ZONES[z].wood), "text": tr("Wächst in Zone %d." % z), "pos": main._at_q(-PI / 2, (float(main.ZR[z - 1]) + float(main.ZR[z])) * 0.5), "ort": "Zone %d" % z, "wichtig": true}
		"kauf":
			for e in main.raten.liste:
				if e.id == id:
					return {"id": "merk_" + id, "icon": e.icon, "titel": tr("Gemerkt: %s") % tr(e.name), "text": tr("Dein Geld reicht dafür.") if e.geht else main.raten.holz_satz(e) if main.raten.nur_holz(e, main.money) else tr("Es fehlen noch %s Geld.") % main.fmt(maxf(0.0, e.preis - main.money)),
						"pos": e.pos if e.geht else main.kreise.lager() if main.raten.nur_holz(e, main.money) else Vector3.INF, "ort": e.ort if e.geht or not main.raten.nur_holz(e, main.money) else "Holzlager", "wichtig": e.geht or main.raten.nur_holz(e, main.money)}
	return {}


## Zum gemerkten Kauf wird auch der Spar-Balken gestellt
func sparziel() -> Dictionary:
	var d: Dictionary = main.cfg.get("merk", {})
	if str(d.get("art", "")) == "kauf":
		for e in main.raten.liste:
			if e.id == d.id and (e.preis > main.money or main.raten.nur_holz(e, main.money)):
				return e
	return {}


## Runde 210: ohne eigenes Bild sah jedes Gebäude im Sammelbuch aus wie der Helfer-Markt
const BAU_BILD := {"lager": "st_holzlager", "holzhof": "st_laster", "platz": "auftrag", "badehaus": "ein_zuber", "fotowand": "ht_foto", "freunde": "wk_zelt", "garage": "st_werkstatt",
	"wetter": "wetter_sonne", "markthalle": "st_auktion", "gaertnerei": "pc_beet", "wette": "wetter_regen", "duell": "wz_zms", "natur": "ein_farn", "waschbach": "waschbaer", "schule": "helfer3",
	"hafen": "x_schiff", "koehler": "item_kohle", "karawane": "haendler", "papier": "f_brief", "museum": "eck_museum", "wettbewerb": "f_pokal", "zeitung": "f_buch", "flohmarkt": "kram_teekanne",
	"expedition": "f_karten", "skulptur": "fig_baer", "harz": "item_harz", "brunnen": "t_gold", "leuchtturm": "eck_leuchtturm", "ruhm": "f_wappen", "wippe": "wd_wippe", "karussell": "wd_karussell",
	"klausi": "skelettzwerg", "elefant": "wd_elefant", "wunder": "wu_14", "kugelbahn": "sb_kugel", "wolken": "sb_wolke", "nussknacker": "sb_nuss", "seifenblasen": "sb_seife",
	"spiegelhaus": "sb_spiegel", "minicamp": "sb_mini", "spieluhr": "sb_uhr"}

func bild_bau(id: String) -> String:
	for k in [BAU_BILD.get(id, ""), "st_" + id, "pc_" + id, "st_" + str(main.baustellen.BAU[id][3][0]), "x_" + id]:
		if main.icon_tex(k):
			return k
	return "st_huette"


## Erledigt? Dann verschwindet der Zettel von selbst.
func _merk_tick() -> void:
	var d: Dictionary = main.cfg.get("merk", {})
	if d.is_empty() or main.local_player == null:
		return
	var weg := ""
	var z := gemerkt()
	if str(d.art) == "ding" and menge(str(d.id)) > int(d.get("von", 0)):
		weg = "Gefunden! Der Merkzettel ist erledigt."
	elif z.is_empty():
		weg = "Der Merkzettel ist erledigt."
	elif str(d.art) in ["ort", "holz"] and z.pos != Vector3.INF and main._flat(main.local_player.global_position).distance_to(main._flat(z.pos)) < 9.0:
		weg = "Da ist es! Der Merkzettel ist erledigt."
	if weg != "":
		main.cfg["merk"] = {}
		main._save_settings()
		main.notify_local(weg)
		main.play_sfx("pling", null, -8.0)


# ---------------------------------------------------------------- Einkaufsliste (Team)

func einkauf() -> Array:
	return main.prog.get("einkauf", [])


@rpc("any_peer", "call_local", "reliable")
func req_einkauf(k: String, n: int) -> void:
	if not multiplayer.is_server() or not main.ITEMS.has(k) or not WOHER.has(k):
		return
	var s: int = main._sender()
	var l: Array = einkauf().filter(func(e): return e[0] != k)
	n = clampi(n, 0, 99)
	if n > 0:
		if l.size() >= LISTE_MAX:
			main._tell(s, "Die Einkaufsliste ist voll. Streicht erst etwas weg.")
			return
		l.append([k, n, main._pname(s)])
	main.prog["einkauf"] = l
	main.sync_prog.rpc(main.prog)
	main.overlay_auffrischen()


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or headless:
		return
	acc += delta
	if acc < 1.0:
		return
	acc = 0.0
	_merk_tick()
	for e in einkauf():
		var da := menge(e[0]) >= int(e[1])
		if da and not liste_da.get(e[0], false):
			main.notify_local(tr("Einkaufsliste: %s habt ihr jetzt.") % tr(main.ITEMS[e[0]].name))
			main.play_sfx("pling", null, -8.0)
		liste_da[e[0]] = da


# ---------------------------------------------------------------- Fenster

func fill() -> void:
	var ob: Control = main.overlay_body
	var g: Node = main.guistil
	war_fokus = is_instance_valid(feld) and feld.has_focus() or suche != ""
	sucht = sucht or suche != ""
	var oben := HBoxContainer.new()
	oben.add_theme_constant_override("separation", 12)
	ob.add_child(oben)
	feld = LineEdit.new()
	feld.placeholder_text = tr("Suchen, zum Beispiel: Kohle")
	feld.text = suche
	feld.clear_button_enabled = true
	feld.custom_minimum_size = Vector2(340, 50)
	feld.max_length = 24
	feld.size_flags_horizontal = Control.SIZE_EXPAND_FILL if main.mobile else Control.SIZE_FILL
	feld.add_theme_font_size_override("font_size", 20)
	feld.text_changed.connect(func(t: String):
		suche = t
		_neu())
	if main.mobile:  # nur eine Reihe Knöpfe, der Platz gehört den Sachen
		var auf: Button = g.knopf(oben, REITER[tab] if tab > 0 and not sucht else "Suchen und sortieren", true, func():
			sucht = not sucht
			suche = ""
			main._fill_overlay())
		auf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if sucht:
			oben.add_child(feld)  # daneben statt darunter: sonst bleibt nur eine halbe Reihe Sachen im Bild
		else:
			feld.free()
	else:
		oben.add_child(feld)
	if war_fokus and not main.mobile:
		feld.grab_focus.call_deferred()
		feld.set_deferred("caret_column", suche.length())
	var me: int = main._my_id()
	var c := int(main.carry.get(me, 0))
	var bh := VBoxContainer.new()
	bh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	oben.add_child(bh)
	bh.visible = not main.mobile  # steht dort immer oben links
	g.balken(bh, c, main.bag_cap(), tr("Holz auf dem Rücken: %d / %d" % [c, main.bag_cap()]), Color(0.95, 0.68, 0.22))
	for l in bh.find_children("*", "Label", true, false):  # steht auf dunklem Holz, nicht auf Papier
		l.add_theme_color_override("font_color", Color(1, 0.93, 0.75))
	var v := verkaufbar()
	var vk: Button = g.knopf(oben, tr("Alles verkaufen: %s Geld") % main.fmt(v[1]), int(v[0]) > 0, func(): main.uiw.req_alles.rpc_id(1, _behalten()))
	vk.tooltip_text = tr("Was ein Schloss hat, behältst du.")
	vk.custom_minimum_size.x = 260
	vk.visible = not (main.mobile and sucht)
	if sucht or not main.mobile:
		g.reiter(ob, REITER, tab, func(i: int):
			tab = i
			suche = ""
			sucht = false
			main._fill_overlay())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	ob.add_child(h)
	links = VBoxContainer.new()
	links.custom_minimum_size = Vector2(SPALTEN * (KACHEL.x + 8), 400)
	links.add_theme_constant_override("separation", 8)
	h.add_child(links)
	rechts = VBoxContainer.new()
	rechts.custom_minimum_size = Vector2(350, 0)
	h.add_child(rechts)
	_malen()


func _behalten() -> Array:
	return main.ITEMS.keys().filter(func(k): return gesperrt(k))


## Nur den Inhalt neu malen, das Suchfeld behält den Cursor
func _neu() -> void:
	if not is_instance_valid(links) or not links.is_inside_tree():
		return
	for b in [links, rechts]:
		for c in b.get_children():
			b.remove_child(c)
			c.queue_free()
	_malen()
	main.guistil.glaetten(links)
	main.guistil.glaetten(rechts)
	main._parch_text(links, false)
	main._parch_text(rechts, false)
	main._fit_overlay.call_deferred()


func _malen() -> void:
	if suche.strip_edges().length() >= 2:
		_treffer(finden(suche))
	elif tab == 4:
		_einkauf_malen()
	else:
		var l := sortiert(tab)
		if l.is_empty():
			main.guistil.kachel(links, "item_banane", main.guistil.GOLD, "Hier ist noch nichts", "Früchte fallen aus Baumkronen. Fische gibt es am Angelteich." if main.baustellen.steht("teich") else "Früchte fallen aus Baumkronen.", [], "card_off")
		else:
			if not gewaehlt in l:
				gewaehlt = l[0]
			var r := GridContainer.new()
			r.columns = SPALTEN
			r.add_theme_constant_override("h_separation", 8)
			r.add_theme_constant_override("v_separation", 8)
			links.add_child(r)
			for k in l:
				_kachel(r, k)
	_zettel()
	if gewaehlt != "" and main.ITEMS.has(gewaehlt):
		_genau(gewaehlt)


func _kachel(r: Node, k: String) -> void:
	var g: Node = main.guistil
	var b: Button = main._btn(r, "", true, func():
		gewaehlt = k
		angesehen(k)
		_neu())
	var flach: bool = not main.mobile  # am PC stehen oben mehr Knöpfe: so passen drei ganze Reihen ins Bild
	b.custom_minimum_size = Vector2(KACHEL.x, 92) if flach else KACHEL
	b.toggle_mode = true
	b.button_pressed = k == gewaehlt
	b.tooltip_text = tr(main.ITEMS[k].name)
	for z in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb: StyleBoxFlat = g.kachel_sb("card_max" if z.contains("pressed") else "card")
		if z.contains("pressed"):
			sb.border_color = g.GOLD
			sb.set_border_width_all(5)
		b.add_theme_stylebox_override(z, sb)
	var t := TextureRect.new()
	t.texture = main.icon_tex("item_" + k)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = Vector2(31, 2) if flach else Vector2(23, 6)
	t.size = Vector2(56, 56) if flach else Vector2(72, 72)
	t.set_meta("med", true)
	b.add_child(t)
	var n: Label = g._label(b, tr(main.ITEMS[k].name), 16, g.INK, true)
	n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	n.offset_top = -40 if flach else -46
	n.offset_left = 5
	n.offset_right = -5
	n.offset_bottom = -4 if flach else -6
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.max_lines_visible = 2
	n.add_theme_constant_override("line_spacing", -5)
	var z: Label = g._label(b, "%d" % int(main.my_inv.get(k, 0)), 22, g.INK, true)
	z.position = Vector2(KACHEL.x - 42, 4)
	z.size = Vector2(36, 26)
	z.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var neu := ist_neu(k)
	var zu: bool = gesperrt(k)
	if neu or zu:
		var p := Control.new()
		p.position = Vector2(6, 6)
		p.size = Vector2(24, 26)
		p.draw.connect(func():
			if neu:
				p.draw_circle(Vector2(11, 11), 10.0, Color.WHITE)
				p.draw_circle(Vector2(11, 11), 8.0, ROT)
			else:
				_schloss(p, g.INK))
		b.add_child(p)
	for c in b.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE


static func _schloss(p: Control, c: Color) -> void:
	p.draw_arc(Vector2(10, 10), 5.0, PI, TAU, 9, c, 2.6)
	p.draw_rect(Rect2(3, 10, 14, 11), c)


## Rechts: das gewählte Ding groß erklärt
func _genau(k: String) -> void:
	var g: Node = main.guistil
	var it: Dictionary = main.ITEMS[k]
	var n := int(main.my_inv.get(k, 0))
	var v: VBoxContainer = g.blatt(rechts)
	var o := _zeile(v)
	o.add_child(g.medaillon("item_" + k, g.GOLD, 76))
	var na: Label = g._label(o, tr(it.name), 24, g.INK, true)
	na.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	na.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	na.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var w: Array = WOHER.get(k, [])
	if k in main.SACHEN.MUSEUM:
		g._label(v, "Museums-Fund", 17, Color(0.62, 0.36, 0.1), true)
	var t := tr("Du hast [b]%d[/b]. Ein Stück bringt [b]%s Geld[/b]." % [n, main.fmt(main.item_value(k))])
	if it.use != "":
		t += "\n[color=#2f7a1f][b]" + tr(it.use) + "[/b][/color]"
	if w.size() > 2:
		t += "\n" + tr(w[2])
	if main.funktionen.aufstellen.MOEBEL.has(k):
		t += "\n" + tr("Du kannst es im Camp aufstellen und wieder einpacken.")
	if w.size() > 0:
		t += "\n[color=#6b4a1e]" + tr(w[0]) + "[/color]"
	g.absatz(v, t, 17)
	if n > 0:
		if it.use != "":
			g.knopf(v, main.hotbar.verb(k), true, func(): main.hotbar.nutzen(k)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if not main.mobile and main.hotbar.platz_von(k) < 0:
				g.knopf(v, "In die Leiste legen", true, func():
					main.hotbar.legen(k, _freier_platz())
					_neu()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif k == "fisch" and main.local_player and main.local_player.global_position.distance_to(main.FIRE_POS) < 8.0:
			g.knopf(v, "Grillen", true, func(): main.req_item.rpc_id(1, k, "cook"))
		if main.funktionen.aufstellen.MOEBEL.has(k):  # Update 194
			g.knopf(v, "Im Camp aufstellen", true, main.funktionen.aufstellen.los.bind(k)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if k != "gitarre":
			var r := _zeile(v)
			_knopf(r, "1 verkaufen", func(): main.uiw.req_verkauf.rpc_id(1, k, 1))
			if n > 1:
				_knopf(r, tr("Alle %d" % n), func(): main.uiw.req_verkauf.rpc_id(1, k, n))
			_knopf(v, "Aufschließen: darf verkauft werden" if gesperrt(k) else "Abschließen: behalten", func(): sperren(k, not gesperrt(k)))
	if WOHER.has(k):
		var r := _zeile(v)
		_knopf(r, "Weg zeigen", func(): merken("ding", k))
		var auf: bool = einkauf().any(func(e): return e[0] == k)
		_knopf(r, "Von der Liste" if auf else "Auf die Liste", func(): req_einkauf.rpc_id(1, k, 0 if auf else 5))


func _zeile(v: Node) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	v.add_child(r)
	return r


func _knopf(r: Node, t: String, cb: Callable) -> void:
	var b: Button = main._btn(r, t, true, cb)
	b.theme_type_variation = "SmallButton"
	b.custom_minimum_size = Vector2(60, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _freier_platz() -> int:
	for i in range(main.hotbar.ERSTE, main.hotbar.FELDER):
		if not main.hotbar.da(main.hotbar.item(i)):
			return i
	return main.hotbar.FELDER - 1


## Oben rechts klebt der Merkzettel, solange etwas gemerkt ist
func _zettel() -> void:
	var z := gemerkt()
	if z.is_empty():
		return
	main.guistil.kachel(rechts, "", main.guistil.GOLD, z.titel, tr(z.text), [["Zettel weg", true, func(): merken("", "")]], "card_max")


func _einkauf_malen() -> void:
	var g: Node = main.guistil
	var l := einkauf()
	if l.is_empty():
		g.kachel(links, "f_brief", g.GOLD, "Die Einkaufsliste ist leer", "Such oben eine Sache und leg sie auf die Liste. Das ganze Team sieht sie.", [], "card_off")
	for e in l:
		var k: String = e[0]
		var da := menge(k)
		var c: PanelContainer = g.kachel(links, "item_" + k, g.GOLD, ("✓ " if da >= int(e[1]) else "") + tr(main.ITEMS[k].name), tr("Aufgeschrieben von %s") % g.roh(str(e[2])), [], "card_max" if da >= int(e[1]) else "card")
		g.balken(g.spalte(c), mini(da, int(e[1])), int(e[1]), "%d / %d" % [da, int(e[1])])
		var r := _zeile(g.spalte(c))
		_knopf(r, "Weg zeigen", func(): merken("ding", k))
		_knopf(r, "5 mehr", func(): req_einkauf.rpc_id(1, k, int(e[1]) + 5))
		_knopf(r, "Streichen", func(): req_einkauf.rpc_id(1, k, 0))


# ---------------------------------------------------------------- Suche

## Alles, was passt: [Art, Kürzel, Bild, Name, Satz, offen]
func finden(t: String) -> Array:
	var s := t.strip_edges().to_lower()
	var out := []
	var passt := func(n: String) -> bool:
		return n.to_lower().contains(s) or tr(n).to_lower().contains(s)
	for k in main.ITEMS:
		if WOHER.has(k) and passt.call(main.ITEMS[k].name):
			out.append(["ding", k, "item_" + k, main.ITEMS[k].name, WOHER[k][0], true])
	for k in main.baustellen.BAU:
		var b: Array = main.baustellen.BAU[k]
		if passt.call(b[0]) or passt.call(b[4]) or b[3].any(func(o): return main.LP.PLAN.has(o) and passt.call(main.LP.PLAN[o][5])):
			var auf: bool = main.unlocked_zone >= int(b[1])
			out.append(["ort", k, bild_bau(k), b[0], b[4] + ".", auf] if auf else ["ort", k, bild_bau(k), b[0], tr("Gibt es ab Zone %d." % int(b[1])), false])
	for z in range(1, main.ZONES.size()):
		if z <= main.MAX_ZONE and (passt.call(main.ZONES[z].wood) or passt.call(main.ZONES[z].name)):
			var auf: bool = z <= main.unlocked_zone
			out.append(["holz", str(z), "ha_%d" % z if auf else "tool0", main.ZONES[z].wood if auf else "???", (tr("Wächst in Zone %d.") if auf else tr("Gibt es ab Zone %d.")) % z, auf])
	for e in main.raten.liste:
		if passt.call(e.name):
			out.append(["kauf", e.id, e.icon, e.name, tr("Kostet %s Geld.") % main.fmt(e.preis), true])
	var rang := func(e: Array) -> int:  # was so anfängt, steht oben
		return 0 if tr(e[3]).to_lower().begins_with(s) or str(e[3]).to_lower().begins_with(s) else 1
	out.sort_custom(func(a, b): return rang.call(a) < rang.call(b))
	return out.slice(0, 8)


func _treffer(l: Array) -> void:
	var g: Node = main.guistil
	if l.is_empty():
		g.kachel(links, "f_buch", g.GOLD, "Nichts gefunden", "Versuch es mit einem kürzeren Wort.", [], "card_off")
	for e in l:
		var kn := []
		if e[5]:
			kn = [["Zeig mir den Weg" if e[0] != "kauf" else "Darauf sparen", true, func(): merken(e[0], e[1])]]
		g.kachel(links, e[2], g.GOLD, tr(e[3]), tr(e[4]), kn, "card" if e[5] else "card_off", -1, true)
	if not l.is_empty() and l[0][0] == "ding":
		gewaehlt = l[0][1]


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for k in main.ITEMS:
		if not WOHER.has(k):
			f.append("gepaeck: %s hat kein Woher" % k)
		elif not punkt(WOHER[k][1]).is_finite():
			f.append("gepaeck: %s hat keinen Ort" % k)
	var alt := [main.my_inv, main.cfg.get("sperre", {}), main.cfg.get("gesehen", []), main.cfg.get("merk", {}), main.money, main.prog.get("einkauf", []).duplicate(true), main.inv.get(1, {}).duplicate()]
	main.my_inv = {"kohle": 4, "stuhl": 2, "banane": 3}
	main.cfg.sperre = {}
	main.cfg.gesehen = ["kohle", "stuhl", "banane"]
	if sortiert() != ["banane", "stuhl", "kohle"] or sortiert(2) != ["stuhl"]:
		f.append("gepaeck sortiert %s %s" % [sortiert(), sortiert(2)])
	main.cfg.gesehen = ["stuhl", "banane"]
	if sortiert()[0] != "kohle" or not neues():
		f.append("gepaeck neu %s" % [sortiert()])
	main.inv[1] = {"kohle": 4, "stuhl": 2, "banane": 3}
	var g0: float = main.money
	main.uiw.req_alles(_behalten())
	if int(main.inv[1].kohle) != 4 or int(main.inv[1].stuhl) != 0 or int(main.inv[1].banane) != 3 or main.money <= g0:
		f.append("gepaeck schloss %s" % [main.inv[1]])
	var t := finden("kohl")
	if t.is_empty() or t[0][1] != "kohle" or not finden("schmied").any(func(e): return e[0] == "ort") or not finden("xyzq").is_empty():
		f.append("gepaeck suche %s" % [t])
	main.cfg.merk = {"art": "ding", "id": "kohle", "von": 0}
	if gemerkt().is_empty() or gemerkt().ort != "Kohlenmeiler" or main.hud2.quests.naechstes().get("titel", "") == "":
		f.append("gepaeck merkzettel %s" % [gemerkt()])
	main.prog["einkauf"] = []
	req_einkauf("kohle", 5)
	req_einkauf("kohle", 9)
	req_einkauf("gibtsnicht", 5)
	if einkauf().size() != 1 or int(einkauf()[0][1]) != 9:
		f.append("gepaeck liste %s" % [einkauf()])
	req_einkauf("kohle", 0)
	if not einkauf().is_empty():
		f.append("gepaeck liste streichen")
	main.my_inv = alt[0]
	main.cfg.sperre = alt[1]
	main.cfg.gesehen = alt[2]
	main.cfg.merk = alt[3]
	main.money = alt[4]
	main.prog["einkauf"] = alt[5]
	main.inv[1] = alt[6]
	return f


func posen() -> void:
	var inv := {"kokos": 4, "banane": 12, "juwel": 2, "kohle": 7, "stuhl": 1, "kupfer": 5, "trank_kraft": 1, "goldfisch": 1, "harz": 9, "feuerwerk": 2, "samen": 3, "keil": 1, "schrank": 2}
	var auf := func(t: int, s: String, wahl: String) -> void:
		main.my_inv = inv.duplicate()
		main.cfg["gesehen"] = inv.keys().filter(func(k): return not k in ["juwel", "keil"])
		main.cfg["merk"] = {}
		tab = t
		suche = s
		gewaehlt = wahl
		main.inv_tab = 0
		main.open_overlay("inventar")
	main.shot_posen.append(["gepaeck", func(): auf.call(0, "", "juwel")])
	main.shot_posen.append(["gepaeck_suche", func(): auf.call(0, "Kohl", "")])
	main.shot_posen.append(["gepaeck_liste", func():
		main.prog["einkauf"] = [["kohle", 5, "Timo"], ["harz", 20, "Lena"]]
		auf.call(4, "", "harz")])
	main.shot_posen.append(["gepaeck_merk", func():
		main.open_overlay("")
		main.cfg["merk"] = {"art": "ding", "id": "kohle", "von": 99}
		main.prog["heute"] = {"d": 1, "ziele": fk.rueckkehr.neue_ziele(), "fertig": false}])
