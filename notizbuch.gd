extends "res://einfallort.gd"
## Update 172 (v_45) Opas Notizbuch: [J] zeigt ein Buch in deiner Hand (buch.gd). Darin steht, was sonst in fünf Fenstern steht:
## Aufgaben, Karte, Rucksack, Sammeln, Freunde, Mega-Baum. Je eine Doppelseite, die Lesezeichen springen hin, "Groß" öffnet das ganze Fenster dazu.
## Kommt ab Zone 3 über die Reihe (spassort.gd). Vorher öffnet [J] wie immer das Tagebuch. Das Buch merkt sich, wo man zuletzt war.

const PLATZ := AABB()
const SPRACHE := preload("res://sprache.gd")
const TEILE := [["Aufgaben", "inventar", 2], ["Karte", "weltkarte", -1], ["Rucksack", "inventar", 0], ["Sammeln", "tagebuch", 3], ["Freunde", "team", -1], ["Mega-Baum", "weltkarte", -1]]
const EINBAND := Color(0.42, 0.22, 0.12)
const ROT := Color(0.55, 0.2, 0.08)
const BRAUN := Color(0.4, 0.28, 0.14)

var letzte := 0
var weg_da := false              # Ziel-Karte gerade versteckt


func _ready() -> void:
	_init_name("notizbuch")


func _buch() -> Node:
	return fk.natur.buch


## [J] oder der Knopf auf dem Handy. false = es gibt das Buch noch nicht
func umschalten() -> bool:
	if not offen():
		return false
	if main.overlay_kind == "tippbuch":
		main.open_overlay("")
	else:
		auf(letzte)
	return true


func auf(teil: int) -> void:
	main.open_overlay("")
	if _buch().aktiv:
		_buch().zu()
	var marken: Array = range(TEILE.size()).map(func(i): return [TEILE[i][0], i * 2])
	marken.append(["Groß", _gross])
	_buch().zeigen(EINBAND, TEILE.size() * 2, _seite, marken, teil * 2)
	if _buch().aktiv:
		if not main.mobile:
			_buch().halter.scale = Vector3.ONE * 1.2   # viel Text: näher an die Augen


## Die Ziel-Karte oben rechts läge sonst über der rechten Seite, auch bei Fotos, Blättern und Lumis Tipps-Buch
func _ziel_karte(da: bool) -> void:
	if main.hud2 and main.hud2.quests:
		main.hud2.quests.visible = da
	weg_da = not da


func _process(_delta: float) -> void:
	if SPRACHE.notizbuch != offen():
		SPRACHE.notizbuch = offen()
		SPRACHE.knopf_merken.clear()
	var liest: bool = _buch().aktiv or main.tutor.aktiv
	if weg_da != liest:
		_ziel_karte(not liest)


func _gross() -> void:
	var t: Array = TEILE[_buch().spread]
	main.open_overlay("")
	if t[1] == "inventar":
		main.inv_tab = t[2]
	elif t[1] == "tagebuch":
		main.tb_tab = t[2]
	main.open_overlay(t[1])


func _seite(s: Control, i: int) -> void:
	letzte = _buch().spread
	match i:
		0: _ziel(s)
		1: _heute(s)
		2: _karte(s)
		3: _wege(s)
		4: _rucksack(s)
		5: _stand(s)
		6, 7: _sammeln(s, i - 6)
		8: _freunde(s)
		9: _legende(s)
		10: _riese(s)
		11: _wurzeln(s)


func _kopf(s: Control, t: String) -> void:
	_buch().text(s, t, Rect2(40, 26, 520, 50), 40, ROT, true)


func _zeile(s: Control, y: float, links: String, rechts: String, gr := 30) -> void:
	_buch().text(s, links, Rect2(46, y, 370, 32), gr, Color(0.25, 0.15, 0.06), false, false)
	var r: Label = _buch().text(s, rechts, Rect2(390, y, 164, 32), gr, ROT, true)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _balken(s: Control, y: float, teil: float) -> void:
	for f in [[508.0, Color(0.8, 0.7, 0.5)], [508.0 * clampf(teil, 0.0, 1.0), Color(0.42, 0.58, 0.24)]]:
		var c := ColorRect.new()
		c.color = f[1]
		c.position = Vector2(46, y)
		c.size = Vector2(f[0], 11)
		s.add_child(c)


func _ziel(s: Control) -> void:
	_kopf(s, "Aufgaben")
	var z: Dictionary = main.hud2.quests.naechstes()
	_buch().text(s, z.titel, Rect2(40, 90, 520, 84), 34, Color(0.25, 0.15, 0.06), true)
	_buch().text(s, z.text, Rect2(46, 176, 508, 112), 28, BRAUN)
	_buch().text(s, "Aufgaben von heute", Rect2(40, 300, 520, 40), 30, ROT, true)
	var y := 352.0
	for q in (main.prog.get("quests", []) as Array).slice(0, 3):
		_buch().text(s, ("✓ " if q.claimed else "") + main.tr(main.quest_text(q)), Rect2(46, y, 508, 76), 29, Color(0.25, 0.15, 0.06), false, false)
		_balken(s, y + 80, float(q.have) / maxf(1.0, float(q.goal)))
		y += 112.0
	if y < 353.0:
		_buch().text(s, "Heute ist alles geschafft. Um Mitternacht (echte Uhr) gibt es neue Aufgaben.", Rect2(60, 380, 480, 130), 29, BRAUN)


func _heute(s: Control) -> void:
	_buch().text(s, "Ziel für heute", Rect2(40, 30, 520, 44), 34, ROT, true)
	var y := 96.0
	for z in fk.rueckkehr.ziele():
		var soll := int(z[1]) - int(z[2])
		var ist := clampi(fk.rueckkehr.wert(z[0]) - int(z[2]), 0, soll)
		_buch().text(s, ("✓ " if ist >= soll else "") + main.tr(fk.rueckkehr.ziel_text(z)), Rect2(46, y, 508, 76), 29, Color(0.25, 0.15, 0.06), false, false)
		_balken(s, y + 80, float(ist) / maxf(1.0, soll))
		y += 112.0
	_buch().text(s, "Kapitel", Rect2(40, 440, 520, 40), 32, ROT, true)
	y = 494.0
	for k in 5:
		_buch().text(s, ("✓ " if k < fk.kapitel.fertig() else "") + "%d. %s" % [k + 1, main.tr(fk.kapitel.NAMEN[k])], Rect2(46, y, 508, 36), 30,
			ROT if k == fk.kapitel.fertig() else BRAUN, k == fk.kapitel.fertig(), false)
		y += 48.0


func _karte(s: Control) -> void:
	_kopf(s, "Karte")
	var mv := Control.new()
	mv.position = Vector2(30, 100)
	mv.size = Vector2(530, 560)
	mv.draw.connect(func(): main._draw_map(mv))
	s.add_child(mv)
	_buch().text(s, main.tr("Zone %d von %d ist offen.") % [main.unlocked_zone, main.MAX_ZONE], Rect2(40, 688, 520, 40), 30, BRAUN)


## Wo ist was? Richtung und Meter von da, wo du stehst. Freunde zuerst
func wege() -> Array:
	var ich: Vector3 = main.local_player.global_position
	var l := []
	for p in main.players_node.get_children():
		if p != main.local_player:
			l.append([p.player_name, p.global_position])
	l.append_array([["Camp", main.CENTER], ["Holzhof", main.holzhof.node.global_position if main.holzhof.node else main.CENTER], ["Mega-Baum", main.mega_pos()]])
	if main.unlocked_zone >= int(main.ETAGEN[0].zone):
		l.append(["Mine", main.mine_door()])
	if main.inseln_open():
		l.append(["Floß zu den Inseln", main.FLOSS_POS])
	for m in fk.module:
		if m.get("titel") and m.node and m.node.visible and m.get("wild"):
			l.append([m.titel, m.node.global_position])
	return l.slice(0, 13).map(func(e): return [e[0], main._flat(e[1]).distance_to(main._flat(ich)), _pfeil(e[1] - ich)])


static func _pfeil(v: Vector3) -> String:
	return ["O", "SO", "S", "SW", "W", "NW", "N", "NO"][posmod(roundi(atan2(v.z, v.x) / (PI / 4.0)), 8)]


func _wege(s: Control) -> void:
	_buch().text(s, "Wo ist was?", Rect2(40, 30, 520, 44), 34, ROT, true)
	var y := 100.0
	for w in wege():
		_zeile(s, y, w[0], "%d m  %s" % [int(w[1]), main.tr(w[2])])
		y += 48.0


func _rucksack(s: Control) -> void:
	_kopf(s, "Rucksack")
	var da: Array = main.ITEMS.keys().filter(func(k): return int(main.my_inv.get(k, 0)) > 0)
	if da.is_empty():
		_buch().text(s, "Noch ist nichts drin.", Rect2(60, 330, 480, 60), 28, BRAUN)
	var y := 96.0
	for k in da.slice(0, 13):
		if main.icon_tex("item_" + k):
			_buch().bild(s, main.icon_tex("item_" + k), Rect2(46, y - 4, 40, 40), Color.WHITE, 0.0, true)
		_buch().text(s, main.ITEMS[k].name, Rect2(98, y, 330, 36), 30, Color(0.25, 0.15, 0.06), false, false)
		_buch().text(s, str(int(main.my_inv[k])), Rect2(440, y, 114, 36), 30, ROT, true)
		y += 48.0
	if da.size() > 13:
		_buch().text(s, main.tr("und %d andere Sachen") % (da.size() - 13), Rect2(46, y, 508, 34), 27, BRAUN)


func _stand(s: Control) -> void:
	_buch().text(s, "So steht es gerade", Rect2(40, 30, 520, 44), 34, ROT, true)
	var id: int = main._my_id()
	var y := 100.0
	for z in [["Geld", main.fmt(main.money)], ["Holz auf dem Rücken", "%d / %d" % [int(main.carry.get(id, 0)), main.bag_cap()]],
			["Freie Zonen", "%d / %d" % [main.unlocked_zone, main.MAX_ZONE]], ["Goldene Sägeblätter", str(int(main.blades))]]:
		_zeile(s, y, z[0], z[1], 30)
		y += 56.0


func _sammeln(s: Control, blatt: int) -> void:
	if blatt == 0:
		_kopf(s, "Sammeln")
	else:
		_buch().text(s, main.tr("%d Prozent geschafft") % int(fk.rueckkehr.prozent()), Rect2(40, 30, 520, 44), 34, ROT, true)
	var l: Array = fk.rueckkehr.alles()
	var halb := ceili(l.size() / 2.0)
	var y := 100.0
	for e in l.slice(blatt * halb, (blatt + 1) * halb):
		var ist := mini(int(e[2]), int(e[3]))
		_zeile(s, y, ("✓ " if ist >= int(e[3]) else "") + main.tr(e[1]), "%d / %d" % [ist, int(e[3])])
		_balken(s, y + 44, float(ist) / maxf(1.0, float(e[3])))
		y += 88.0


func _freunde(s: Control) -> void:
	_kopf(s, "Freunde")
	if main.stats.is_empty():
		_buch().text(s, "Noch keine Zahlen. Fällt ein paar Bäume!", Rect2(60, 330, 480, 90), 30, BRAUN)
	var y := 96.0
	for n in main.stats.keys().slice(0, 5):
		var st: Dictionary = main.stats[n]
		var l: Label = _buch().text(s, SPRACHE.verdecken(str(n)), Rect2(46, y, 508, 40), 34, ROT, true, false)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_zeile(s, y + 42, "Bäume", str(int(st.get("baeume", 0))), 29)
		_zeile(s, y + 78, "Holz", str(int(st.get("holz", 0))), 29)
		y += 124.0


func _legende(s: Control) -> void:
	_buch().text(s, "Die Legende", Rect2(40, 30, 520, 44), 34, ROT, true)
	var b: Array = main.prog.get("buch", [])
	_buch().text(s, main.TAGEBUCH[b.size() - 1] if not b.is_empty() else "Beim Bäumefällen fällt manchmal eine Seite herunter. Dann steht sie hier.", Rect2(50, 110, 500, 560), 30)
	_buch().text(s, main.tr("%d von %d Seiten gefunden") % [b.size(), main.TAGEBUCH.size()], Rect2(40, 688, 520, 40), 28, BRAUN)


## megawelt186: Opas Zeichnung vom Mega-Baum. Mit jedem Kapitel wird sie größer, mit jedem Herzsplitter leuchtet sie mehr
func _riese(s: Control) -> void:
	var m: Node = main.draussen.megawelt
	_kopf(s, "Der Mega-Baum")
	var g: float = 300.0 + 36.0 * fk.kapitel.fertig()
	var farbe := Color(0.62, 0.5, 0.4).lerp(Color.WHITE, 0.3 + 0.14 * m.herzen().size())
	match m.baum_ist():
		"faellen":
			farbe = Color(0.6, 0.45, 0.3, 0.35)
		"stehen":
			farbe = Color(1.0, 0.86, 0.95)
	_buch().bild(s, main.icon_tex("mw_baum"), Rect2(300.0 - g * 0.5, 590.0 - g, g, g), farbe, 0.0, true)
	_buch().text(s, m.opa_satz(), Rect2(50, 606, 500, 130), 28, BRAUN)


func _wurzeln(s: Control) -> void:
	var m: Node = main.draussen.megawelt
	_buch().text(s, main.tr("%d von 5 Herzsplittern") % m.herzen().size(), Rect2(40, 30, 520, 44), 34, ROT, true)
	var y := 100.0
	for k in 5:
		var z: Array = m.wurzel_zeile(k)
		_buch().bild(s, main.icon_tex("mw_herz"), Rect2(42, y + 6, 76, 76), Color.WHITE if z[1] else Color(0.25, 0.18, 0.12, 0.28), 0.0, true)
		_buch().text(s, z[0], Rect2(132, y, 424, 36), 30, ROT if z[1] else Color(0.25, 0.15, 0.06), true, false)
		_buch().text(s, z[2], Rect2(132, y + 38, 424, 88), 23, BRAUN, false, false)
		y += 128.0


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if _pfeil(Vector3(0, 0, -5)) != "N" or _pfeil(Vector3(5, 0, 0)) != "O" or _pfeil(Vector3(-5, 0, 5)) != "SW":
		f.append("notizbuch: Himmelsrichtung falsch")
	if main.local_player == null:
		return f
	var vorher: Dictionary = main.prog.get("spass169", {}).duplicate(true)
	var d: Dictionary = main.prog.get_or_add("spass169", {"da": [], "t": 0.0})
	(d.get_or_add("da", []) as Array).erase("notizbuch")
	if not alle and umschalten():
		f.append("notizbuch: geht schon vor Zone 3 auf")
	d.da.append("notizbuch")
	for i in TEILE.size():
		auf(i)
		if not _buch().aktiv or _buch().spread != i or _buch().vps[0].get_child(0).get_child_count() < 3:
			f.append("notizbuch: Seite %s ist leer" % TEILE[i][0])
		main.open_overlay("")
		_buch().zu()
	if wege().size() < 3:
		f.append("notizbuch: Wo ist was fehlt")
	if letzte != TEILE.size() - 1:
		f.append("notizbuch: merkt sich die Seite nicht")
	letzte = 0
	main.prog["spass169"] = vorher
	return f


func posen() -> void:
	for i in TEILE.size():
		main.shot_posen.append(["notizbuch%d" % i, func():
			main.cfg["filme"] = false
			main.unlocked_zone = maxi(main.unlocked_zone, 8)
			auf(i)])
