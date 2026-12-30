extends Node3D
## Update 55 Gluecks-Halle (Adrian: "mehr glueckspiel vieleicht ne glueckspiel halle mit automaten usw"):
## 4 Holz-Bandit-Automaten mit Team-Jackpot, Affen-Huetchenspiel (Kokosschalen) und Hoch oder Tief beim Papagei.
## Update 149 (Adrian: "beim holz bandit will ich den hebel drücken können und auf der maschine den einsatz einstellen kein hud dafür"):
## alles wird direkt am Automaten und am Tisch gespielt, es gibt kein Fenster. Was [E] tut, bestimmt das Teil, das man anschaut (teil_key).
## Auf Steam (plattform.harmlos) stehen statt der Banditen Kokos-Klopfer (klopfer.gd), und nichts kostet Einsatz: gratis(), Preise gibt es ein paarmal am Tag.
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
const HUT_BONUS := 8.0   # höchstens so viele Stämme Gewinn: wer gut aufpasst, gewinnt fast immer
const HUT_PREISE := 3    # so oft am Camp-Tag gibt es Geld, danach geht es um die Ehre
const HL_POS := Vector3(4.5, 0, -1.6)
const HL_EDGE := 0.95
const HL_MAX := 50.0
const BET_F := [0.01, 0.05, 0.1]
const GRATIS_NUSS := 4.0     # ohne Einsatz: so viele Stämme bringt die gefundene Nuss, höchstens HUT_PREISE-mal am Tag
const GRATIS_RATEN := 0.5    # und so viele jeder Treffer bei Hoch oder Tief
const GRATIS_RATEN_MAX := 8  # dann ist Schluss
const GRATIS_AM_TAG := 3

var hall: Node3D
var harm := false          # dieser Spieler sieht die harmlose Halle
var klopfer: RefCounted
# lokal / Anzeige
const KNOPF_POS := Vector3(0.3, 1.1, -0.585)     # erster Knopf am Automaten, die anderen je 0,3 weiter rechts
const HEBEL_POS := Vector3(-0.72, 1.15, 0)
const CHIP_POS := Vector3(0.34, 1.1, -0.55)      # Einsatz-Chips vorn auf beiden Tischen
const STAPEL_POS := Vector3(0, 1.1, -0.18)
const PFEIL_X := 0.66
const MISCHEN := 4.2       # Sekunden: zeigen, dann tauschen
const SCHALE_X := 0.7
const REIF_V := 13.0       # Bilder pro Sekunde auf den Walzen
var lvl := [0, 0, 0, 0, 0, 0]   # Einsatz-Stufe: vier Automaten, Hütchen, Hoch oder Tief (sehen alle)
var spins := {}            # Automat -> {t, res, peer, win, msg, von}
var walzen: Array = []     # je Automat [Material x3]
var walz_pos: Array = []   # je Automat [Bild oben in der Mitte x3]
var levers: Array = []
var glanz: StandardMaterial3D   # leuchtet auf dem gewählten Knopf
var knoepfe: Array = []    # je Automat [MeshInstance3D x3]
var einsatz_lbl: Array = []
var schild_lbl: Array = []
var schild_bis := [0.0, 0.0, 0.0, 0.0]   # so lange blinkt das Ergebnis auf dem Schild
var schild_gut := [false, false, false, false]
var jack_lbl: Label3D
var bulbs: Array = []
var bulb_mats: Array = []
var birne_an := -1
var shells: Array = []
var nut: MeshInstance3D
var chips := {1: [], 2: []}
var tafeln := {}           # Tisch -> Label3D
var hut_serie := {}        # Host: peer -> Treffer in Folge
var hut_wer := 0           # wer gerade spielt (0 = frei)
var hut_phase := ""        # "", "mischen", "waehlen", "zeigen"
var hut_msg := ""
var hut_t := 0.0
var hut_plan: Array = []   # [von, bis, Schale a, Schale b]
var hut_auf := {}          # Schale -> ab wann sie hochgeht (Phase "zeigen")
var dealer: Node3D
var dealer_arme: Array = []
var dealer_cheer := 0.0
var parrot: Node3D
var parrot_hops := 0.0
var card: Node3D
var card_lbl: Label3D
var card_dreh := 0.0
var deck: MeshInstance3D
var pfeile: Array = []
var geld: Node3D           # wachsender Münzhaufen beim Papagei
var hl_wer := 0
var hl_local := {}
var hl_msg := ""
var anim_t := 0.0
var text_acc := 0.0
# Host
var busy := {}
var hut := {}
var hl := {}
var tick_acc := 0.0
var hut_sperre := 0        # ms: solange werden noch die Schalen gezeigt


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	harm = main.PLATTFORM.harmlos()
	klopfer = preload("res://klopfer.gd").new()
	klopfer.main = main
	klopfer.h = self
	hall = Node3D.new()
	hall.position = POS
	hall.rotation.y = LP.dreh("Halle")  # Front der Halle (lokal -Z) zeigt zum Camp
	add_child(hall)
	_collision()
	if headless:
		return
	_build()


func wpos(local: Vector3) -> Vector3:
	return hall.to_global(local)


func jackpot() -> float:
	return float(main.prog.get("jackpot", 0.0))


## Spielt dieser Spieler ohne Einsatz? Der Gastgeber entscheidet für alle (prog.ohne_einsatz), wer die Steam-Fassung hat, setzt nie etwas
func gratis() -> bool:
	return harm or gastgeber_ohne()


## Nimmt der Gastgeber keine Einsätze (Steam)? Dann gibt es auch keine Kisten mit Zufalls-Inhalt zu kaufen. Alle im Spiel bekommen dieselbe Antwort
func gastgeber_ohne() -> bool:
	return harm if multiplayer.is_server() else bool(main.prog.get("ohne_einsatz", false))


## Host: Gäste mit der Steam-Fassung. Bei ihnen geht auch die Holz-Auktion ohne Glück (main.req_auction)
var steam_gast := {}

@rpc("any_peer", "reliable")
func req_steam_gast() -> void:
	if multiplayer.is_server():
		steam_gast[multiplayer.get_remote_sender_id()] = true


## Steam-Gast bei einem Gastgeber mit Einsätzen: er bekommt überall nur den kostenlosen Versuch des Tages
func nur_einmal() -> bool:
	return harm and not gastgeber_ohne()


func bet(lvl: int) -> float:
	if gratis():
		return 0.0
	return maxf(50.0, floorf(main.money * BET_F[clampi(lvl, 0, 2)]))


# ---------------------------------------------------------------- Bau

func _collision() -> void:
	var sb := StaticBody3D.new()
	hall.add_child(sb)
	var boxes := [[Vector3(16, 5, 0.4), Vector3(0, 2.5, 6)], [Vector3(0.4, 5, 12), Vector3(-8, 2.5, 0)], [Vector3(0.4, 5, 12), Vector3(8, 2.5, 0)],
		[Vector3(4.8, 1.2, 0.3), Vector3(-5.6, 0.6, -6)], [Vector3(4.8, 1.2, 0.3), Vector3(5.6, 0.6, -6)],
		[Vector3(0.7, 5.3, 0.6), Vector3(-3.1, 2.65, -6.05)], [Vector3(0.7, 5.3, 0.6), Vector3(3.1, 2.65, -6.05)],
		[Vector3(1.7, 7.4, 1.7), Vector3(-7.75, 3.7, -5.9)], [Vector3(1.7, 7.4, 1.7), Vector3(7.75, 3.7, -5.9)],  # Ecktürme
		[Vector3(1.4, 6.0, 1.4), Vector3(-7.65, 3.0, 5.65)], [Vector3(1.4, 6.0, 1.4), Vector3(7.65, 3.0, 5.65)],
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


## Rundes Brett an zwei Seilen von der Decke (Update 147: die Schrift schwebte frei in der Luft)
func _haengeschild(text: String, c: Color, pos: Vector3, size := 40) -> void:
	_label(text, size, c, pos + Vector3(0, 0, -0.02))
	_mi("HaengeSchild", pos + Vector3(0, 0, 0.05))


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
	_label("GLÜCKSHALLE", 150, Color(1.0, 0.85, 0.4) if harm else Color(1.0, 0.45, 0.9), Vector3(0, 7.15, -6.8))
	_label("Einarmiger Bandit  ·  Hütchenspiel  ·  Hoch oder Tief", 46, Color(0.5, 0.9, 1.0), Vector3(0, 6.15, -6.8))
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
		if harm:
			klopfer.bauen(i, Vector3(x, 0, SLOT_Z))
			schild_lbl.append(_anzeige("KOKOS-KLOPFER", 0.86, 0.2, Color(1, 0.95, 0.6), Vector3(x, 2.62, SLOT_Z - 0.09)))
			_anzeige("Oben zuschlagen!", 0.76, 0.17, Color(1, 0.85, 0.3), Vector3(x, 0.24, SLOT_Z - 0.66))
			continue
		_mi("Automat%d" % i, Vector3(x, 0, SLOT_Z))
		levers.append(_mi("Hebel", Vector3(x, 0, SLOT_Z) + HEBEL_POS))
		var rs := []
		for r in 3:
			rs.append(_walze(Vector3(x + (1 - r) * 0.3, 1.55, SLOT_Z - 0.405)))
		walzen.append(rs)
		walz_pos.append([5.0, 5.0, 5.0])
		for r in 3:
			_walze_stellen(i, r, 5.0)
		var kn := []
		for b in 3:
			kn.append(_mi("Knopf%d" % b, Vector3(x, 0, SLOT_Z) + KNOPF_POS - Vector3(b * 0.3, 0, 0)))
		knoepfe.append(kn)
		schild_lbl.append(_anzeige("EINARMIGER BANDIT", 0.6, 0.2, Color(1, 0.95, 0.6), Vector3(x, 2.18, SLOT_Z - 0.44)))
		einsatz_lbl.append(_anzeige("", 0.8, 0.2, Color(1, 0.85, 0.3), Vector3(x, 0.76, SLOT_Z - 0.545)))
	_gewinn_tafel()
	# Affen-Huetchenspiel: Tisch, drei Kokosschalen, goldene Nuss, Affe als Croupier mit Fliege
	_mi("Spieltisch", HUT_POS)
	for i in 3:
		shells.append(_mi("Schale", HUT_POS + Vector3((i - 1) * SCHALE_X, 1.1, 0)))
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
		var teil := _mi(pn, main.glb_pos("res://models/affe.glb", pn), dealer, "res://models/affe.glb")
		if pn.begins_with("AffeArm"):
			dealer_arme.append(teil)
	if not harm:
		_mi("Fliege", Vector3(0, 1.08, -0.3), dealer)
	_haengeschild("Hütchenspiel", Color(1, 0.8, 0.4), HUT_POS + Vector3(0, 2.6, 0.9))
	# Hoch oder Tief: Tisch, grosse Spielkarte, Papagei als Kartengeber
	_mi("Spieltisch", HL_POS)
	card = _mi("Spielkarte", HL_POS + Vector3(0, 1.55, 0.2))
	card.rotation.x = -0.15
	card_lbl = _label("?", 120, Color(0.75, 0.1, 0.1), Vector3(0, 0, -0.03), card)
	card_lbl.outline_size = 0
	parrot = Node3D.new()
	parrot.position = HL_POS + Vector3(0.95, 1.1, 0.45)
	parrot.rotation.y = PI
	parrot.scale = Vector3.ONE * 1.0  # Figuren-Baukasten: Papagei in echter Größe wie überall
	hall.add_child(parrot)
	_mi("Papagei", Vector3.ZERO, parrot, "res://models/papagei.glb")  # art/papagei.py
	_haengeschild("Hoch oder Tief", Color(0.5, 0.9, 1.0), HL_POS + Vector3(0, 2.6, 0.6))
	deck = _mi("KartenStapel", HL_POS + STAPEL_POS)
	for i in 2:
		pfeile.append(_mi(["PfeilHoch", "PfeilTief"][i], HL_POS + Vector3(PFEIL_X * (1 - 2 * i), 1.1, 0.05)))
	var messing := StandardMaterial3D.new()
	messing.albedo_color = Color(0.85, 0.6, 0.18)
	glanz = StandardMaterial3D.new()
	glanz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glanz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glanz.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glanz.albedo_color = Color(1, 0.95, 0.6, 0.4)
	geld = Node3D.new()
	geld.position = HL_POS + Vector3(0, 1.1, -0.5)
	hall.add_child(geld)
	for t in [[1, HUT_POS, 0.88, 0.82], [2, HL_POS, -0.88, 0.82]]:  # zuletzt: so hoch steht die Tafel auf ihrer Stange, damit nichts davor ist
		for i in (0 if harm else 3):
			chips[t[0]].append(_mi("Chips%d" % i, t[1] + CHIP_POS - Vector3(i * 0.34, 0, 0)))
		var tt := _mi("TischTafel", t[1] + Vector3(t[2], 1.1 + t[3], 0.42))
		tt.scale = Vector3.ONE * 0.85
		tt.rotation.x = 0.12
		var stange := MeshInstance3D.new()
		var zy := CylinderMesh.new()
		zy.top_radius = 0.035
		zy.bottom_radius = 0.05
		zy.height = t[3] + 0.12
		zy.radial_segments = 8
		stange.mesh = zy
		stange.material_override = messing
		stange.position = t[1] + Vector3(t[2], 1.1 + zy.height * 0.5, 0.45)
		hall.add_child(stange)
		tafeln[t[0]] = _anzeige("", 0.84, 0.28, Color(1, 0.93, 0.7), Vector3(0, 0.25, -0.05), tt)
	_tische_zeigen()
	for d in [[Vector3(-3.5, 4.2, 0), Color(1.0, 0.45, 0.8)], [Vector3(3.5, 4.2, 0), Color(0.4, 0.8, 1.0)]]:
		var l := OmniLight3D.new()
		l.position = d[0]
		l.light_color = d[1]
		l.light_energy = 1.6
		l.omni_range = 10.0
		hall.add_child(l)


## Feste Fläche mit Schrift, die sich ändert: passt sich immer selbst in w x h ein
func _anzeige(text: String, w: float, h: float, c: Color, pos: Vector3, parent: Node3D = null) -> Label3D:
	var l := _label("", 96, c, pos, parent)
	l.set_meta("schrift_frei", true)
	l.set_meta("feld", Vector2(w, h))
	l.outline_size = 14
	_schreibe(l, text)
	return l


func _schreibe(l: Label3D, text: String) -> void:
	if l.text == text and l.has_meta("da"):
		return
	l.set_meta("da", true)
	l.text = text
	var f: Font = l.font if l.font else ThemeDB.fallback_font
	var gr := f.get_multiline_string_size(tr(text), HORIZONTAL_ALIGNMENT_CENTER, -1, 96)
	var feld: Vector2 = l.get_meta("feld")
	l.pixel_size = minf(feld.x / maxf(gr.x, 1.0), feld.y / maxf(gr.y, 1.0))


static var _streifen: ImageTexture
static var _schatten: GradientTexture2D

## Alle sechs Bilder untereinander, so rollen sie wirklich an der Scheibe vorbei
func _streifen_bild() -> ImageTexture:
	if _streifen:
		return _streifen
	var im := Image.create(96, 96 * SYM_ICON.size(), true, Image.FORMAT_RGBA8)
	im.fill(Color(0.98, 0.93, 0.8))
	for i in SYM_ICON.size():
		im.fill_rect(Rect2i(0, i * 96, 96, 2), Color(0.8, 0.7, 0.5))
		var t: Texture2D = main.icon_tex(SYM_ICON[i])
		if t == null:
			continue
		var b := t.get_image()
		if b.is_compressed():
			b.decompress()
		b.convert(Image.FORMAT_RGBA8)
		b.resize(80, 80, Image.INTERPOLATE_LANCZOS)
		im.blend_rect(b, Rect2i(0, 0, 80, 80), Vector2i(8, i * 96 + 8))
	im.generate_mipmaps()
	_streifen = ImageTexture.create_from_image(im)
	return _streifen


func _walze(pos: Vector3) -> StandardMaterial3D:
	var q := QuadMesh.new()
	q.size = Vector2(0.28, 0.6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _streifen_bild()
	m.uv1_scale = Vector3(1, 0.6 / (0.28 * SYM_ICON.size()), 1)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = pos
	mi.rotation.y = PI
	hall.add_child(mi)
	if _schatten == null:  # oben und unten dunkel, das wirkt rund
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
		g.colors = PackedColorArray([Color(0.1, 0.05, 0.02, 0.9), Color(0.1, 0.05, 0.02, 0.0), Color(0.1, 0.05, 0.02, 0.0), Color(0.1, 0.05, 0.02, 0.9)])
		_schatten = GradientTexture2D.new()
		_schatten.gradient = g
		_schatten.width = 4
		_schatten.height = 64
		_schatten.fill_to = Vector2(0, 1)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = _schatten
	var s := MeshInstance3D.new()
	s.mesh = q
	s.material_override = sm
	s.position = pos - Vector3(0, 0, 0.006)
	s.rotation.y = PI
	hall.add_child(s)
	return m


## Bild p (auch Zwischenwerte) steht in der Mitte der Scheibe
func _walze_stellen(k: int, r: int, p: float) -> void:
	walz_pos[k][r] = p
	var m: StandardMaterial3D = walzen[k][r]
	m.uv1_offset.y = fposmod((p + 0.5) / SYM_ICON.size(), 1.0) - m.uv1_scale.y * 0.5


func _gewinn_tafel() -> void:
	var gt := _mi("GewinnTafel", Vector3(0.75, 2.0, 5.66))
	if harm:
		_anzeige("SO GEHT ES", 0.95, 0.26, Color(1, 0.85, 0.3), Vector3(0, 0.95, -0.09), gt)
		_anzeige("Alles hier ist umsonst.\n\nKokos-Klopfer:\nHau zu, wenn die\nNuss ganz oben ist.\n\nAffennuss:\nSchau genau hin,\nwo sie steckt.\n\nPapageienzahlen:\nIst die nächste\nhöher oder tiefer?", 1.05, 1.75, Color(1, 0.95, 0.8), Vector3(0, -0.18, -0.09), gt)
		return
	_anzeige("GEWINNE", 0.75, 0.24, Color(1, 0.85, 0.3), Vector3(0, 1.08, -0.09), gt)
	for k in 6:
		var i := 5 - k  # oben der Jackpot
		var y := 0.76 - k * 0.345
		for r in 3:
			var sp := Sprite3D.new()
			sp.texture = main.icon_tex(SYM_ICON[i])
			sp.pixel_size = 0.21 / maxf(1.0, sp.texture.get_width()) if sp.texture else 0.002
			sp.position = Vector3(0.5 - r * 0.22, y, -0.1)
			sp.rotation.y = PI
			sp.shaded = false
			gt.add_child(sp)
		var l := _anzeige("JACKPOT" if i == 5 else "x%d" % int(PAY3[i]), 0.5, 0.23, Color(1, 0.96, 0.82), Vector3(-0.34, y, -0.1), gt)
		l.outline_size = 34
		l.outline_modulate = Color(0.1, 0.05, 0.02)


# ---------------------------------------------------------------- Laufen (nur Bild)

func _process(delta: float) -> void:
	if not main.in_game:
		return
	if multiplayer.multiplayer_peer and multiplayer.is_server():
		_host_tick(delta)
	if headless:
		return
	var pl: Node3D = main.local_player
	if pl == null or not is_instance_valid(pl) or pl.global_position.distance_to(POS) > 90.0:
		return
	anim_t += delta
	var on := int(anim_t * 3.0) % 2
	if on != birne_an:  # Runde 214: nur beim Wechsel, vorher ging in jedem Bild zweimal dieselbe Farbe an den Grafikchip
		birne_an = on
		bulb_mats[on].albedo_color = Color(1.0, 0.85, 0.35)
		bulb_mats[1 - on].albedo_color = Color(0.35, 0.22, 0.12)
	if not main.mobile or text_acc - delta <= 0.0 and pl.global_position.distance_to(POS) < 40.0:  # jede neue Farbe baut die Schrift neu
		jack_lbl.modulate = Color(1, 0.85, 0.25).lerp(Color(1, 1, 0.7), 0.5 + 0.5 * sin(anim_t * 4.0))
	text_acc -= delta
	if text_acc <= 0.0:
		text_acc = 0.15
		_texte()
	for k in spins.keys():
		_spin_tick(k, delta)
	for k in knoepfe.size():
		for b in 3:
			var tief := 0.045 if b == lvl[k] else 0.0  # der gewählte Knopf bleibt gedrückt
			knoepfe[k][b].position.y = move_toward(knoepfe[k][b].position.y, KNOPF_POS.y - tief, delta * 0.5)
			var ueber: Material = glanz if b == lvl[k] else null
			if knoepfe[k][b].material_overlay != ueber:
				knoepfe[k][b].material_overlay = ueber
	if harm:
		klopfer.tick(delta)
	_hut_tick(delta)
	_hl_tick(delta)
	var cheer := dealer_cheer > 0.0
	dealer.position.y = absf(sin(anim_t * (14.0 if cheer else 2.0))) * (0.35 if cheer else 0.04)
	dealer_cheer = maxf(0.0, dealer_cheer - delta)


## Alles, was geschrieben steht: Jackpot, Einsatz an den Automaten, Ergebnis, Tafeln auf den Tischen
func _texte() -> void:
	var ohne := gratis()
	jack_lbl.text = "KOKOS-KLOPFER\nBring die Glocke zum Läuten!" if harm else ("Heute ist hier\nalles umsonst!" if ohne else "JACKPOT\nBis zu %s" % main.fmt(jackpot() + bet(2) * JACKPOT_BASE))
	for k in schild_lbl.size():
		if not harm:
			_schreibe(einsatz_lbl[k], "Gratis!" if ohne else "Einsatz  %s" % main.fmt(bet(lvl[k])))
		var l: Label3D = schild_lbl[k]
		if schild_bis[k] > 0.0 and anim_t > schild_bis[k]:
			schild_bis[k] = 0.0
			_schreibe(l, "KOKOS-KLOPFER" if harm else "EINARMIGER BANDIT")
			l.modulate = Color(1, 0.95, 0.6)
		elif schild_bis[k] > 0.0 and schild_gut[k]:
			l.modulate = Color(1, 0.95, 0.5) if main.cfg.sanft or int(anim_t * 6.0) % 2 == 0 else Color(0.5, 1.0, 0.5)
	_schreibe(tafeln[1], hut_msg if hut_msg != "" else ("Wo ist\ndie Nuss?" if ohne else "Wo ist die Nuss?\nEinsatz  %s" % main.fmt(bet(lvl[4]))))
	_schreibe(tafeln[2], hl_msg if hl_msg != "" else ("Höher oder\ntiefer?" if ohne else "Höher oder tiefer?\nEinsatz  %s" % main.fmt(bet(lvl[5]))))


func _spin_tick(k: int, delta: float) -> void:
	var s: Dictionary = spins[k]
	s.t += delta
	for r in (0 if harm else 3):
		var stop := 0.6 + 0.5 * r
		var ziel := float(s.res[r])
		if s.t < stop:
			var weg := floorf(REIF_V * stop / 6.0) * 6.0 + fposmod(float(s.von[r]) - ziel, 6.0)
			var f: float = s.t / stop
			_walze_stellen(k, r, ziel + weg * (1.0 - f))
		else:
			_walze_stellen(k, r, ziel - 0.16 * sin(PI * minf(1.0, (s.t - stop) / 0.16)))  # kleiner Ruck beim Anhalten
			if not s.get("stop%d" % r, false):
				s["stop%d" % r] = true
				main.play_sfx("ratter", wpos(Vector3(SLOT_X[k], 1.5, SLOT_Z)), -2.0, 0.8 + 0.1 * r)
	if not harm:
		levers[k].rotation.x = -1.35 * (smoothstep(0.0, 0.22, s.t) - smoothstep(0.3, 0.75, s.t))
	if s.t < SPIN_SECS:
		return
	spins.erase(k)
	if not harm:
		levers[k].rotation.x = 0.0
		for r in 3:
			_walze_stellen(k, r, float(s.res[r]))
	schild_bis[k] = anim_t + (6.0 if s.gut else 3.0)
	schild_gut[k] = s.gut
	schild_lbl[k].modulate = Color(1, 0.6, 0.45)
	_schreibe(schild_lbl[k], s.msg)
	var ort := wpos(Vector3(SLOT_X[k], 1.0, SLOT_Z - 0.6))
	if s.gut:  # Update 89: nur bei echtem Plus klingelt es
		main.play_sfx("klingel", ort, 0.0, 1.0)
		main.play_sfx("coin", ort, -2.0, 1.2)
	else:
		main.play_sfx("pop", ort, -2.0, 0.6)
	if s.win > 0.0 and not harm:
		_muenzen(k, 14 if s.gut else 4)


## Münzen klimpern in die Schale unten am Automaten
func _muenzen(k: int, n: int) -> void:
	for i in n:
		var m := _mi("HallenMuenze", Vector3(SLOT_X[k], 0.44, SLOT_Z - 0.42))
		m.visible = false
		var ziel := Vector3(SLOT_X[k] + randf_range(-0.19, 0.19), 0.275 + 0.026 * (i / 4), SLOT_Z - 0.6 + randf_range(-0.03, 0.03))
		var tw := m.create_tween()
		tw.tween_interval(i * 0.07)
		tw.tween_callback(m.show)
		tw.tween_property(m, "position", ziel, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(m, "rotation", Vector3(TAU, randf() * TAU, 0), 0.28)
		tw.tween_interval(4.0)
		tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.2)
		tw.tween_callback(m.queue_free)


func _schale_ort(x: float, y := 0.0, z := 0.0) -> Vector3:
	return HUT_POS + Vector3(x * SCHALE_X, 1.1 + y, z)


func _hut_tick(delta: float) -> void:
	var arm := 0.0
	if hut_phase != "":
		hut_t += delta
	match hut_phase:
		"mischen":
			arm = 1.2
			_hut_mischen()
			if int(hut_t * 8.0) != int((hut_t - delta) * 8.0) and hut_t > 1.0:
				main.play_sfx("ratter", wpos(HUT_POS), -10.0, 0.5)
			if hut_t >= MISCHEN:
				hut_phase = "waehlen"
				hut_msg = "Unter welcher\nSchale ist sie?"
		"waehlen":
			var z := _ziel_teil(1)
			for i in 3:
				var hoch: float = 0.07 if hut_wer == main._my_id() and z == 20 + i else 0.0
				shells[i].position = _schale_ort(i - 1, move_toward(shells[i].position.y - HUT_POS.y - 1.1, hoch, delta * 0.6))
		"zeigen":
			for i in 3:
				var h := 0.0
				if hut_auf.has(i):
					h = 0.42 * (smoothstep(hut_auf[i], hut_auf[i] + 0.25, hut_t) - smoothstep(3.0, 3.3, hut_t))
				shells[i].position = _schale_ort(i - 1, h)
			if hut_t > 3.3:
				hut_phase = ""
				hut_msg = ""
				hut_wer = 0
				nut.visible = false
				_tische_zeigen()
	for i in dealer_arme.size():
		var a: Node3D = dealer_arme[i]
		a.rotation.x = lerpf(a.rotation.x, arm + (0.35 * sin(hut_t * 11.0 + i * PI) if arm > 0.0 else 0.0), minf(1.0, delta * 9.0))


## Erst zeigt der Affe die Nuss, dann tauscht er die Schalen. Wer hinschaut, weiß am Ende, wo sie liegt
func _hut_mischen() -> void:
	var platz := [0.0, 1.0, 2.0]
	var tiefe := [0.0, 0.0, 0.0]
	for sw in hut_plan:
		if hut_t < sw[0]:
			break
		var f := smoothstep(sw[0], sw[1], hut_t)
		var a: float = platz[sw[2]]
		var b: float = platz[sw[3]]
		platz[sw[2]] = lerpf(a, b, f)
		platz[sw[3]] = lerpf(b, a, f)
		tiefe[sw[2]] = 0.27 * sin(PI * f)
		tiefe[sw[3]] = -0.27 * sin(PI * f)
	for i in 3:
		shells[i].position = _schale_ort(platz[i] - 1.0, 0.0, tiefe[i])
	var auf := smoothstep(0.1, 0.35, hut_t) - smoothstep(0.75, 0.95, hut_t)
	shells[1].position.y += 0.42 * auf
	nut.visible = hut_t < 0.95
	nut.position = _schale_ort(0, 0.08)


func _hl_tick(delta: float) -> void:
	parrot_hops = maxf(0.0, parrot_hops - delta)
	parrot.position.y = HL_POS.y + 1.1 + absf(sin(anim_t * 12.0)) * 0.16 * minf(1.0, parrot_hops * 2.0)
	parrot.rotation.z = sin(anim_t * 1.7) * 0.12
	if card_dreh > 0.0:  # die Karte dreht sich um, auf halbem Weg wechselt das Bild
		var vor := card_dreh
		card_dreh = maxf(0.0, card_dreh - delta * 2.6)
		if vor > 0.5 and card_dreh <= 0.5:
			_karte_malen()
		card.rotation.y = sin(card_dreh * PI) * PI * 0.5
	if pfeile[0].visible:
		var z := _ziel_teil(2)
		for i in 2:
			pfeile[i].scale = pfeile[i].scale.lerp(Vector3.ONE * (1.12 if z == 10 + i else 1.0), minf(1.0, delta * 12.0))


func _karte_malen() -> void:
	var c := int(hl_local.get("card", 0))
	card_lbl.text = str(c) if c > 1 else "?"
	card_lbl.modulate = Color(0.75, 0.1, 0.1) if c % 2 == 0 else Color(0.1, 0.1, 0.12)


## Welche Teile auf den Tischen liegen: vor dem Spiel Chips und Stapel, im Spiel Pfeile und der Gewinn
func _tische_zeigen() -> void:
	var an: bool = hl_local.get("active", false)
	for i in chips[1].size():
		chips[1][i].visible = not gratis() and (hut_phase == "" or i == lvl[4])
		chips[2][i].visible = not gratis() and not an
		for t in 2:
			chips[t + 1][i].position.z = (HUT_POS if t == 0 else HL_POS).z + CHIP_POS.z + (0.14 if i == lvl[4 + t] else 0.0)  # der gewählte Stapel ist zum Affen geschoben
	for p in pfeile:
		p.visible = an
	for c in geld.get_children():
		c.free()
	if an and not harm:
		var n := clampi(3 + int(float(hl_local.mult) * 4.0), 3, 36)
		for i in n:
			var m := _mi("HallenMuenze", Vector3([0.0, 0.17, -0.17][i % 3], 0.014 + 0.028 * (i / 3), 0.0), geld)
			m.rotation.y = i * 1.3


# ---------------------------------------------------------------- Ansprechen

## Rückfall, wenn man nur davor steht und nichts Bestimmtes anschaut (main._interact_target)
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


## Alle anfassbaren Teile gerade jetzt: [Nummer, Ort in der Halle]. 0 = Hebel / Mischen / Karte ziehen, 1..3 = Einsatz,
## 10, 11, 12 = höher, tiefer, Geld nehmen, 20..22 = Schalen, 99 = nur zuschauen
func teile(spiel: int, k := 0) -> Array:
	if spiel == 0:
		var o := Vector3(SLOT_X[k], 0, SLOT_Z)
		if harm:
			return [[0, o + Vector3(0, 1.4, -0.2)]]
		var l := [[0, o + HEBEL_POS + Vector3(0, 0.45, 0)], [0, o + Vector3(0, 1.6, -0.4)]]
		for b in (0 if gratis() else 3):
			l.append([b + 1, o + KNOPF_POS - Vector3(b * 0.3, 0, 0)])
		return l
	var tisch := HUT_POS if spiel == 1 else HL_POS
	if spiel == 1 and hut_phase != "":
		if hut_phase != "waehlen" or hut_wer != main._my_id():
			return [[99, tisch]]
		return range(3).map(func(i): return [20 + i, tisch + Vector3((i - 1) * SCHALE_X, 1.25, 0)])
	if spiel == 2 and hl_local.get("active", false):
		if hl_wer != main._my_id():
			return [[99, tisch]]
		return [[10, tisch + Vector3(PFEIL_X, 1.55, 0.05)], [11, tisch + Vector3(-PFEIL_X, 1.55, 0.05)], [12, tisch + Vector3(0, 1.15, -0.5)]]
	var l := [[0, tisch + Vector3(0, 1.6, 1.0)], [0, tisch + Vector3(0, 1.2, 0)]] if spiel == 1 else [[0, tisch + STAPEL_POS + Vector3(0, 0.2, 0)], [0, tisch + Vector3(0, 1.6, 0.2)]]
	for b in (0 if gratis() else 3):
		l.append([b + 1, tisch + CHIP_POS + Vector3(-b * 0.34, 0.08, 0)])
	return l


## Das Teil, das der Blick am genauesten trifft
static func naechstes(von: Vector3, fw: Vector3, punkte: Array) -> int:
	var best := 99
	var bw := -2.0
	for p in punkte:
		var w := fw.dot((p[1] - von).normalized())
		if w > bw:
			bw = w
			best = p[0]
	return best


func teil_key(spiel: int, k: int) -> Array:
	var inv := hall.global_transform.affine_inverse()
	return ["halle", spiel, k, naechstes(inv * main.interact.auge(), inv.basis * main.interact.richtung(), teile(spiel, k))]


func _ziel_teil(spiel: int) -> int:
	var z: Array = main.interact.ziel
	return int(z[3]) if z.size() > 3 and str(z[0]) == "halle" and int(z[1]) == spiel else -1


## Für den goldenen Umriss (interact.gd)
func teil_node(t: Array) -> Node3D:
	if headless or t.size() < 4:
		return null
	var n := int(t[3])
	if int(t[1]) == 0 and harm:
		return klopfer.hammer[t[2]]
	if int(t[1]) == 0:
		return levers[t[2]] if n == 0 else knoepfe[t[2]][n - 1]
	if n >= 1 and n <= 3:
		return chips[int(t[1])][n - 1]
	match n:
		0: return dealer if int(t[1]) == 1 else deck
		10, 11: return pfeile[n - 10]
		12: return geld
		20, 21, 22: return shells[n - 20]
	return null


func prompt(t: Array) -> String:
	var spiel := int(t[1])
	if spiel == 0 and harm:
		return klopfer.prompt(int(t[2]))
	if t.size() < 4 and gratis():
		return ["Schau den Hebel an", "Schau den Affen an", "Schau die Zahlen an"][spiel]
	if t.size() < 4:
		return ["Schau den Hebel oder einen Knopf an", "Schau den Affen oder die Chips an", "Schau die Karten oder die Chips an"][spiel]
	var n := int(t[3])
	var i := int(t[2]) if spiel == 0 else 3 + spiel
	if spiel == 0 and spins.has(i):
		return "Die Walzen drehen sich ..."
	if n >= 1 and n <= 3:
		return "%s %s: %s" % ["Eingestellt: Einsatz" if lvl[i] == n - 1 else "[E] Einsatz", ["klein", "mittel", "groß"][n - 1], main.fmt(bet(n - 1))]
	match n:
		0:
			if gratis():
				return ["[E] Hebel ziehen, das kostet nichts", "[E] Mischen lassen", "[E] Eine Zahl aufdecken"][spiel]
			if main.money < bet(lvl[i]):
				return main.geld_fehlt(bet(lvl[i]))
			return ["[E] Hebel ziehen: %s", "[E] Mischen lassen: %s", "[E] Karte ziehen: %s"][spiel] % main.fmt(bet(lvl[i]))
		10:
			return "[E] Die nächste Karte ist höher" if int(hl_local.card) < 14 else "Höher als 14 geht nicht"
		11:
			return "[E] Die nächste Karte ist tiefer" if int(hl_local.card) > 2 else "Tiefer als 2 geht nicht"
		12 when hl_local.get("frei", false):
			return "[E] Aufhören mit %d richtigen" % int(hl_local.streak) if int(hl_local.streak) > 0 else "Rate erst einmal"
		12:
			return "[E] Geld nehmen: %s" % main.fmt(float(hl_local.bet) * float(hl_local.mult)) if int(hl_local.streak) > 0 else "Rate erst einmal, dann kannst du Geld nehmen"
		20, 21, 22:
			return "[E] Diese Schale aufdecken"
	if spiel == 1 and hut_wer == main._my_id():
		return "Gut aufpassen ..."
	return "%s spielt gerade. Schau zu!" % main._pname(hut_wer if spiel == 1 else hl_wer)


func use(t: Array) -> void:
	if t.size() < 4 or not prompt(t).begins_with("[E]"):
		return
	var spiel := int(t[1])
	var n := int(t[3])
	var i := int(t[2]) if spiel == 0 else 3 + spiel
	if main.haende:
		main.haende.greifen("hebel" if spiel == 0 and n == 0 else "knopf")
	if n >= 1 and n <= 3:
		setze_einsatz.rpc(i, n - 1)
		return
	match n:
		0:
			if spiel == 0:
				if harm:
					klopfer.druecken(i)
				else:
					req_slot.rpc_id(1, i, lvl[i])
			elif spiel == 1:
				req_hut_start.rpc_id(1, -1 if harm else lvl[4])
			else:
				req_hl_start.rpc_id(1, -1 if harm else lvl[5])
		10, 11:
			req_hl_guess.rpc_id(1, n == 10)
		12:
			req_hl_cash.rpc_id(1)
		20, 21, 22:
			req_hut_pick.rpc_id(1, n - 20)


## Der Einsatz steht am Automaten oder Tisch, also sehen ihn alle
@rpc("any_peer", "call_local", "reliable")
func setze_einsatz(i: int, l: int) -> void:
	if i < 0 or i >= lvl.size():
		return
	lvl[i] = clampi(l, 0, 2)
	if headless:
		return
	main.play_sfx("pop", wpos(Vector3(SLOT_X[i], 1.1, SLOT_Z) if i < 4 else (HUT_POS if i == 4 else HL_POS)), -6.0, 1.2 + 0.15 * lvl[i])
	text_acc = 0.0
	if i >= 4:
		_tische_zeigen()


# ---------------------------------------------------------------- Host

const LANGE_WEG := 90.0    # Sekunden ohne Entscheidung, dann ist der Tisch wieder frei

## Geht jemand mitten im Spiel weg, bekommt er sein Geld, und der Tisch ist wieder frei
func _host_tick(delta: float) -> void:
	tick_acc += delta
	if tick_acc < 1.0:
		return
	tick_acc = 0.0
	if bool(main.prog.get("ohne_einsatz", false)) != harm and not main.prog.is_empty():  # auch wenn der Spielstand aus der anderen Fassung kommt
		if harm:
			main.prog["ohne_einsatz"] = true
		else:
			main.prog.erase("ohne_einsatz")
		main.sync_prog.rpc(main.prog)
	for s in hut.keys():
		hut[s].t += 1.0
		if hut[s].t > LANGE_WEG or not _near(s, HUT_POS, 7.0):
			var b: float = hut[s].bet
			hut.erase(s)
			_pay(s, b, false)
			hut_ende.rpc()
	for s in hl.keys():
		hl[s].t = float(hl[s].get("t", 0.0)) + 1.0
		if hl[s].t > LANGE_WEG or not _near(s, HL_POS, 7.0):
			hl_cash_for(s)


func _near(peer: int, local: Vector3, r: float) -> bool:
	var p: Node3D = main._player(peer)
	return p != null and main._flat(p.global_position).distance_to(main._flat(wpos(local))) < r


## Einsatz abziehen (pay) oder Gewinn gutschreiben
func _pay(peer: int, amount: float, pay: bool) -> bool:
	if pay:
		if main.money < amount:
			main._tell(peer, "Nicht genug Teamgeld für diesen Einsatz.")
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
	var res := []
	var ev := []
	if lvl < 0:  # Kokos-Klopfer: -1 - Kraft
		var q := clampi(-1 - lvl, 0, 100)
		ev = klopfer.host(s, q) + [false]
		res = [q, q + 1, q + 2, 1]
	else:
		if gratis():  # Freund mit Automaten-Fassung beim Steam-Gastgeber: ein paarmal am Tag, kein Topf
			if not main.funktionen.heute_frei(s, "klopfer", GRATIS_AM_TAG):
				main._tell(s, "Für heute ist hier Schluss. Morgen darfst du wieder!")
				return
			main.funktionen.heute_plus(s, "klopfer")
			b = main.funktionen.preis(1.0)
		elif not _pay(s, b, true):
			return
		res = [_roll(), _roll(), _roll()]
		if gratis() and res == [5, 5, 5]:
			res = [4, 4, 4]
		main.prog["jackpot"] = jackpot() + (0.0 if gratis() else b * JACKPOT_CUT)
		ev = slot_eval(res, b)
	busy[k] = true
	slot_spin.rpc(k, res, s, float(ev[0]), String(ev[1]), res[0] >= klopfer.GLOCKE if lvl < 0 else float(ev[0]) > b)
	await get_tree().create_timer(SPIN_SECS).timeout
	busy[k] = false
	if not main.in_game:
		return
	if ev[2]:
		main.prog["jackpot"] = 0.0
		main.play_fanfare.rpc()
		main.leben.coin_rain.rpc(wpos(Vector3(SLOT_X[k], 2.5, SLOT_Z - 1.0)), 0.0)
		main._send_team(0, "JACKPOT!!! %s knackt am Einarmigen Banditen %s!" % [main._pname(s), main.fmt(ev[0])])
	if float(ev[0]) > 0.0:
		_pay(s, float(ev[0]), false)
	elif lvl >= 0:
		main.funktionen.pech.reinfall(s)


@rpc("authority", "call_local", "reliable")
func slot_spin(k: int, res: Array, peer: int, win: float, msg: String, gut: bool = true) -> void:
	if headless:
		return
	var txt := msg if win <= 0.0 else "%s\n+%s" % [msg, main.fmt(win)]
	spins[k] = {"t": 0.0, "res": res, "peer": peer, "win": win, "msg": txt, "gut": gut, "von": [] if harm else walz_pos[k].duplicate()}
	schild_bis[k] = 0.0
	if harm:
		if res.size() < 4:
			spins[k].msg = "Volltreffer!" if gut else "Fast bis oben!"
		klopfer.treffer(k, res, gut)
	schild_lbl[k].modulate = Color(1, 0.95, 0.6)
	_schreibe(schild_lbl[k], "Zack!" if harm else "Viel Glück!")
	main.play_sfx("ratter", wpos(Vector3(SLOT_X[k], 1.5, SLOT_Z)), 0.0, 0.6)


@rpc("any_peer", "call_local", "reliable")
func req_hut_start(lvl: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not hut.is_empty() and not hut.has(s):
		main._tell(s, "Der Tisch ist gerade besetzt.")
		return
	if not hut.is_empty() or hut_sperre > Time.get_ticks_msec() or not _near(s, HUT_POS - Vector3(0, 0, 1.2), 3.5):
		return
	var b := 0.0 if lvl < 0 else bet(lvl)
	if b > 0.0 and not _pay(s, b, true):
		return
	var plan := hut_mischplan(int(hut_serie.get(s, 0)))
	hut[s] = {"bet": b, "t": 0.0, "ball": hut_ball(plan)}
	hut_shuffle.rpc(s, plan)


## Welche Schalen wann den Platz tauschen. Mit jedem Treffer in Folge geht es schneller.
func hut_mischplan(serie: int) -> Array:
	var plan := []
	var d := maxf(0.24, 0.52 * pow(0.88, serie))
	var t := 1.05
	while t + d <= MISCHEN - 0.1:
		var a := randi() % 3
		plan.append([t, t + d, a, (a + 1 + randi() % 2) % 3])
		t += d
	return plan


## Wo die Nuss (Schale 1) nach allen Tauschen liegt: 0 links, 1 Mitte, 2 rechts
func hut_ball(plan: Array) -> int:
	var platz := [0, 1, 2]
	for sw in plan:
		var a: int = platz[sw[2]]
		platz[sw[2]] = platz[sw[3]]
		platz[sw[3]] = a
	return platz[1]


@rpc("authority", "call_local", "reliable")
func hut_shuffle(peer: int, plan: Array) -> void:
	if headless:
		return
	hut_wer = peer
	hut_phase = "mischen"
	hut_t = 0.0
	hut_msg = "Pass gut auf\ndie Nuss auf!"
	hut_plan = plan
	_tische_zeigen()


@rpc("any_peer", "call_local", "reliable")
func req_hut_pick(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i > 2:
		return
	var s: int = main._sender()
	if not hut.has(s):
		return
	var b: float = hut[s].bet
	var ball: int = hut[s].ball
	hut.erase(s)
	hut_sperre = Time.get_ticks_msec() + 3400
	var win := i == ball
	var g := 0.0
	hut_serie[s] = int(hut_serie.get(s, 0)) + 1 if win else 0
	if win:
		g = b
		if main.funktionen.heute_frei(s, "huetchen", HUT_PREISE):
			main.funktionen.heute_plus(s, "huetchen")
			g += minf(b, main.funktionen.preis(HUT_BONUS)) if b > 0.0 else main.funktionen.preis(GRATIS_NUSS)
		elif b <= 0.0:
			main._tell(s, "Der Affe hat heute nichts mehr zu verschenken. Aber du hast gute Augen!")
		else:
			main._tell(s, "Der Affe hat heute nichts mehr zu verschenken. Deinen Einsatz bekommst du zurück.")
		if g > 0.0:
			_pay(s, g, false)
	hut_reveal.rpc(s, i, ball, g)


@rpc("authority", "call_local", "reliable")
func hut_reveal(peer: int, pick: int, ball: int, won: float) -> void:
	if headless:
		return
	hut_phase = "zeigen"
	hut_t = 0.0
	hut_auf = {pick: 0.0}
	if ball != pick:
		hut_auf[ball] = 0.9  # erst deine Schale, dann die richtige
	nut.position = _schale_ort(ball - 1, 0.08)
	nut.visible = true
	var gut := pick == ball
	dealer_cheer = 0.0 if gut else 1.6  # der Affe freut sich, wenn du verlierst
	hut_msg = ("Richtig!\n+%s" % main.fmt(won) if won > 0.0 else "Richtig!") if gut else "Daneben!\nDer Affe kichert."
	main.play_sfx("klingel" if gut else "pop", wpos(HUT_POS), 0.0, 1.0 if gut else 0.6)


@rpc("authority", "call_local", "reliable")
func hut_ende() -> void:
	hut_phase = ""
	hut_wer = 0
	hut_msg = ""
	if headless:
		return
	nut.visible = false
	for i in 3:
		shells[i].position = _schale_ort(i - 1)
	_tische_zeigen()


## Alle sehen die Karte, nur wer spielt, darf raten
func _hl_send(peer: int, d: Dictionary) -> void:
	hl_state.rpc(peer, d)


@rpc("any_peer", "call_local", "reliable")
func req_hl_start(lvl: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not hl.is_empty() and not hl.has(s):
		main._tell(s, "Der Tisch ist gerade besetzt.")
		return
	if not hl.is_empty() or not _near(s, HL_POS - Vector3(0, 0, 1.2), 3.5):
		return
	var b := 0.0 if lvl < 0 else bet(lvl)
	if b > 0.0 and not _pay(s, b, true):
		return
	hl[s] = {"bet": b, "frei": b <= 0.0, "card": randi_range(2, 14), "mult": 1.0, "streak": 0, "t": 0.0}
	_hl_send(s, hl[s].merged({"active": true, "msg": "Höher oder\ntiefer?"}))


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
	st.t = 0.0
	var c2 := randi_range(2, 14)
	if c2 == int(st.card):
		_hl_send(s, st.merged({"active": true, "msg": "Gleich!\nRate nochmal."}))
		return
	if (c2 > int(st.card)) != up:
		if st.frei:  # ohne Einsatz verliert man auch nichts: was bis hier richtig war, zählt
			st.card = c2
			hl_cash_for(s, "Leider falsch!")
			return
		hl.erase(s)
		_hl_send(s, st.merged({"active": false, "card": c2, "msg": "Leider falsch,\nalles weg!"}))
		return
	st.card = c2
	st.mult = float(st.mult) * HL_EDGE / p
	st.streak = int(st.streak) + 1
	if st.frei:
		st.mult = 1.0 + 0.5 * int(st.streak)
	if float(st.mult) >= HL_MAX or (st.frei and int(st.streak) >= GRATIS_RATEN_MAX):
		hl_cash_for(s)
		return
	if st.frei:
		_hl_send(s, st.merged({"active": true, "msg": "Richtig!\n%d in Folge" % int(st.streak)}))
		return
	_hl_send(s, st.merged({"active": true, "msg": "Richtig! %d in Folge\nGewinn  %s" % [int(st.streak), main.fmt(float(st.bet) * float(st.mult))]}))


@rpc("any_peer", "call_local", "reliable")
func req_hl_cash() -> void:
	if multiplayer.is_server():
		hl_cash_for(main._sender())


func hl_cash_for(s: int, warum := "Gut geraten!") -> void:
	if not hl.has(s):
		return
	var st: Dictionary = hl[s]
	hl.erase(s)
	if st.frei:
		var g := 0.0
		if int(st.streak) > 0 and main.funktionen.heute_frei(s, "hochtief", GRATIS_AM_TAG):
			main.funktionen.heute_plus(s, "hochtief")
			g = main.funktionen.preis(GRATIS_RATEN * int(st.streak))
			_pay(s, g, false)
		_hl_send(s, st.merged({"active": false, "msg": "%s\n+%s" % [warum, main.fmt(g)] if g > 0.0 else warum, "won": g}))
		return
	var win := float(st.bet) * float(st.mult)
	_pay(s, win, false)
	_hl_send(s, st.merged({"active": false, "msg": "Kasse gemacht!\n+%s" % main.fmt(win), "won": win}))
	if int(st.streak) >= 5:
		main._send_team(0, "%s hat bei Hoch oder Tief %d richtig geraten: +%s!" % [main._pname(s), int(st.streak), main.fmt(win)])


@rpc("authority", "call_local", "reliable")
func hl_state(peer: int, d: Dictionary) -> void:
	hl_wer = peer
	hl_local = d
	if headless:
		return
	hl_msg = String(d.get("msg", ""))
	text_acc = 0.0
	card_dreh = 1.0
	var gut: bool = float(d.get("won", 0.0)) > 0.0
	parrot_hops = 1.6 if gut or int(d.get("streak", 0)) > 0 and d.get("active", false) else 0.0
	main.play_sfx("klingel" if gut else "pop", wpos(HL_POS), -4.0, 1.0)
	_tische_zeigen()
	if not d.get("active", false):
		get_tree().create_timer(5.0).timeout.connect(func():
			if hl_local == d:  # Tisch wieder frei: Einsatz steht auf der Tafel, Karte liegt verdeckt
				hl_local = {}
				hl_msg = ""
				card_dreh = 1.0)


# ---------------------------------------------------------------- Prüfen (--selftest)

func selbsttest() -> Array:
	var f := []
	for spiel in 3:  # jedes Teil ist vom Stehplatz aus einzeln zu treffen
		for p in teile(spiel, 1):
			var auge := Vector3(SLOT_X[1], 1.75, SLOT_Z - 1.3) if spiel == 0 else (HUT_POS if spiel == 1 else HL_POS) + Vector3(0, 1.75, -1.5)
			if naechstes(auge, (p[1] - auge).normalized(), teile(spiel, 1)) != p[0]:
				f.append("halle teil %d/%d" % [spiel, p[0]])
	var p1: Node3D = main._player(1)
	var alt := p1.global_position
	var war := harm
	harm = false
	main.money = 100000.0
	setze_einsatz(4, 2)
	p1.global_position = wpos(HUT_POS - Vector3(0, 0, 1.4)) + Vector3(0, 0.3, 0)
	var g: float = main.money
	var b := bet(2)
	req_hut_start(lvl[4])
	req_hut_start(lvl[4])  # doppelt gedrückt kostet nur einmal
	if absf(g - main.money - b) > 0.01 or not hut.has(1):
		f.append("halle hut-start")
	req_hut_pick(0)
	if not hut.is_empty() or (absf(g - main.money - b) > 0.01 and absf(main.money - (g + minf(b, main.funktionen.preis(HUT_BONUS)))) > 0.01):
		f.append("halle hut-pick %f" % (g - main.money))
	var plan := [[0.0, 1.0, 1, 2], [1.0, 2.0, 0, 1]]  # die Nuss geht nach rechts, dann nach links
	if hut_ball([]) != 1 or hut_ball(plan.slice(0, 1)) != 2 or hut_ball(plan) != 0 or hut_mischplan(6).size() <= hut_mischplan(0).size():
		f.append("halle hut-nuss")
	hut_serie.clear()
	hut_sperre = 0
	req_hut_start(0)
	g = main.money
	hut_sperre = 0
	req_hut_pick(int(hut[1].ball))
	if main.money <= g or int(hut_serie.get(1, 0)) != 1:
		f.append("halle hut-treffer")
	hut_serie.clear()
	hut_sperre = 0
	g = main.money
	b = bet(0)
	req_hut_start(0)
	p1.global_position = alt + Vector3(200, 0, 0)
	tick_acc = 1.0
	_host_tick(0.1)  # weggelaufen: Einsatz zurück, Tisch frei
	if not hut.is_empty() or absf(g - main.money) > 0.01:
		f.append("halle weggelaufen %f" % (g - main.money))
	p1.global_position = alt
	setze_einsatz(4, 0)
	harm = war
	return f
