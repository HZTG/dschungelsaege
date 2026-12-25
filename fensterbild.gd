extends RefCounted
## Kontrollbilder aller Fenster (--shot --fensterbild): Spielstand Mitte (Zone 8), Bildschirm 1920x1080, jedes Fenster einmal.
## --fensterbild=erfinder,muehle nur diese (Anfang des Namens), --fblook=0..4 Fenster-Look, --fbklein 1280x720, --englisch englisch.
## Dazu je Fenster eine Zeile FBILD: Größe, Wörter, kleinste Schrift, was abgeschnitten ist oder übersteht.

static func posen(m: Node, args: PackedStringArray) -> void:
	if "--b196" in args:
		m.cfg.sprache = 1 if "--englisch" in args else 0
		m.SPRACHE.setzen(int(m.cfg.sprache))
		var fang := func(stueck: int, lvl: int, geld: float):
			m.get_window().size = Vector2i(1600, 900)
			m.day_time = 0.4
			m.season = 1
			m.unlocked_zone = 1
			m.prog["lvl"] = lvl
			m.prog["xp"] = 0.0
			m.prog["hecke"] = stueck
			m.money = geld
			m.tutor.setze(99)
			m.open_overlay("")
			var w: Vector3 = m._polar(1, 0.4, 0.4)
			m._pose(w, w + Vector3(3, 1.5, 0), -0.05)
			await m.get_tree().create_timer(3.0).timeout
		m.shot_posen.append(["x_baeume", func(): await fang.call(0, 0, 0.0)])
		m.shot_posen.append(["x_hecke", func():
			await fang.call(1, 9, 100.0)
			await m.get_tree().create_timer(2.0).timeout])
		m.shot_posen.append(["x_weg", func():
			await fang.call(0, 9, 100.0)
			m.unlocked_zone = 3
			m.open_overlay("weg")
			await m.get_tree().create_timer(1.2).timeout])
		m.shot_posen.append(["x_tafel", func():
			await fang.call(0, 2, 5000.0)
			m.holztafel.umschalten()
			await m.get_tree().create_timer(1.5).timeout])
		for t in ["Früchte liegen", "Kurz drücken", "Bücher haben"]:
			m.shot_posen.append(["x_buch%d" % m.shot_posen.size(), func():
				m.open_overlay("")
				m.tutor.oeffnen()
				await m.get_tree().create_timer(0.5).timeout
				for i in m.tutor.seiten.size():
					if t in str(m.tutor.seiten[i]):
						m.tutor.blaettern(i / m.tutor.auf_einmal() - m.tutor.spread)
						print("B196 ", t, " ", i)
						break
				await m.get_tree().create_timer(1.0).timeout])
		return
	var nur := PackedStringArray()
	var gr := Vector2i(1920, 1080)
	for a in args:
		if a.begins_with("--fensterbild="):
			nur = a.get_slice("=", 1).split(",")
		elif a.begins_with("--fblook="):
			m.cfg.look = int(a.get_slice("=", 1))
			m.guistil.setze_look(int(m.cfg.look))
		elif a == "--fbklein":
			gr = Vector2i(1280, 720)
		elif a.begins_with("--fbgr="):
			var t := a.get_slice("=", 1).split("x")
			gr = Vector2i(int(t[0]), int(t[1]))
	if not "--englisch" in args:
		m.cfg.sprache = 0  # die Test-Rechner sind englisch
		m.SPRACHE.setzen(0)
	stand(m)
	for a in args:
		if a.begins_with("--platzbild="):  # jede Station aus der Nähe, zum Beispiel --platzbild=0-28
			var t := a.get_slice("=", 1).split("-")
			_plaetze(m, gr, m.LP.PLAN.keys().slice(int(t[0]), int(t[1])))
			return
	for f in liste(m):
		var name: String = f[0]
		if not nur.is_empty() and not Array(nur).any(func(x): return name.begins_with(x)):
			continue
		m.shot_posen.append(["f_" + name, func():
			m.get_window().size = gr
			m.get_viewport().disable_3d = not (f.size() > 2 and f[2])
			m.open_overlay("")
			await m.get_tree().create_timer(0.35).timeout
			stand(m)
			await (f[1] as Callable).call()
			m.meld.oft = {}
			m.meld.sofort("Imker Moritz wartet am Holzhof-Tor und will Teak-Stämme (Zone 6).")
			await m.get_tree().create_timer(0.9).timeout
			if m.overlay_kind == "":
				print("FBILD ", name, " ohne Fenster" if f.size() > 2 else " NICHT OFFEN")
			else:
				pruefen(m, name)])


static func _plaetze(m: Node, gr: Vector2i, namen: Array) -> void:
	var L = m.LP
	m.funktionen.orte_alle = true
	m.get_tree().create_timer(8.0).timeout.connect(m.ausbau.voll)
	for k in namen:
		var e: Array = L.PLAN[k]
		m.shot_posen.append(["p_" + str(k), func():
			m.get_window().size = gr
			m.get_viewport().disable_3d = false
			m.day_time = 0.5
			m.open_overlay("")
			var o: Vector3 = L.ort(k)
			var b := Basis(Vector3.UP, L.dreh(k))
			m._pose(o + b * Vector3(0, 0.5, -float(e[4]) * 0.5 - 2.4), o + Vector3(0, 1.5, 0), -0.04)
			await m.get_tree().create_timer(1.0).timeout
			print("PLATZ ", k, " schild=", e[5], " ziel=", m.interact.ziel, " text=", m.aim_label.text if m.aim_label.visible else "")])


## Spielstand Mitte: Zone 8, etwas Geld, von allem etwas dabei
static func stand(m: Node) -> void:
	m.unlocked_zone = 8
	m.money = 2.4e5
	m.wood_store = 260
	m.base_level = 3
	m.tool_level = 24
	m.bag_level = 12
	m.mill_level = 9
	m.magnet_level = 4
	m.blades = 24
	m.season = 2
	m.season_earned = 3.2e6
	m.hain_open = true
	m.fab_open = true
	m.fab_lvl = [4, 2, 1, 0, 1]
	m.fab_helper = [true, false, false, false, false]
	m.fab_power = 1
	m.talents = {"axt": 4, "start": 1}
	var ich: String = m._pname(1)
	m.stats = {ich: {"holz": 4210, "baeume": 812, "gross": 21.4, "boss": 14, "geld": 3.1e6}, "Lena": {"holz": 2100, "baeume": 933, "gross": 18.0, "boss": 9, "geld": 2.2e6}}
	m.prog["regal"] = {"harz": 40, "juwel": 3, "kupfer": 12, "eisen": 6, "kristall": 2, "bernstein": 1, "eiskristall": 2, "fossil": 1, "relikt": 1, "obsidian": 3, "tabak": 9, "gras": 2}
	m.inv[1] = {"banane": 6, "kokos": 4, "melone": 3, "harz": 9, "juwel": 4, "pilz": 5, "fisch": 2, "grillfisch": 1, "tabak": 3, "gras": 2, "kohle": 3, "eisen": 6, "kupfer": 4, "gold": 1, "splitter": 14, "tisch": 1, "stuhl": 2, "edelholz": 1, "fossil": 1, "relikt": 1, "obsidian": 2}
	var p: Dictionary = m.prog
	p.merge({"upg": {"schaerfe": 5, "tempo": 2, "kritkraft": 1, "taschen": 4, "preis": 7, "laufen": 3}, "st_lvl": {"schmiede": 3, "rucksack": 2, "muehle": 2},
		"streak": 3, "lvl": 9, "pst": {ich: {"kraft": 3, "tragen": 2, "tempo": 1}}, "axe_lvl": 4, "axe_xp": 30.0, "buch": [0, 1, 2], "erf": [m.ERFOLGE[0][0], m.ERFOLGE[2][0]],
		"rek": {"combo": [37, ich], "domino": [9, "Lena"], "verkauf": [12800.0, ich]}, "ruhm": {"domino": {"v": 9, "von": "Lena", "vor": [[7, ich], [4, "Tom"]]}},
		"aexte": {"0": 1.4, "2": 1.2, "3": 1.0, "4": 1.0, "7": 1.2, "9": 1.0}, "axt_eq": {ich: 3}, "axt_grav": {"3": "Für Oma"},
		"denkmal": [{"s": 1, "st": 2, "n": ich + ", Lena", "w": "Lena", "h": 6.2}], "mast": {"1": 900, "2": 240, "3": 60}, "figuren": [[0, 3, ich], [2, 1, "Lena"]], "axtwurf": {ich: 42, "Lena": 37},
		"book": {"holz_1": 1, "holz_2": 1, "holz_3": 1, "affe": 1, "goldbaum": 1, "band": 1, "item_banane": 1}, "lieder": [1, 2, 5], "messen": {"1": [612, ich, 110, ich], "3": [840, "Lena", 152, ich]},
		"bonsai": {ich: {"art": 2, "bieg": [2, -3, 1], "ast": [2, 3, 1, 2, 1], "dreh": 0, "schale": 1, "tage": 12, "giess": ""}},
		"papier": {"brei": 25, "blatt": 42, "leim": 0.0}, "harzkueche": {},
		"begl": {ich: {"a": "katze", "n": "Mieze", "f": 6, "g": 72.0}}}, true)
	m._hw_ensure(3)
	if not p.has("beute"):
		var b: Dictionary = m.beute.daten(ich)
		seed(7)
		for i in 5:
			var a: Dictionary = m.beute.wurf(4 + i, mini(i, 3))
			a["id"] = i + 1
			b.a.append(a)
		b["eq"] = 3
		b["n"] = 6
	m._send_inv(1)
	m.fab_view = m._fab_data() if m.has_method("_fab_data") else {}
	if m.fab_view is Dictionary:
		m.fab_view["rate"] = {"Geld": 1840.0, "Bretter": 22.0}


## Hinstellen vor eine Station und Fenster öffnen
static func _vor(m: Node, kind: String) -> void:
	if m.station_pos.has(kind):
		m._pose(m.lplan.vor(m.station_pos[kind], 7.5), m.station_pos[kind] + Vector3(0, 1.5, 0), -0.05)
	await m.get_tree().process_frame
	m.open_overlay(kind)


static func liste(m: Node) -> Array:
	var fk = m.funktionen
	var auf := func(kind: String, vorher := Callable()) -> Callable:
		return func():
			if vorher.is_valid():
				vorher.call()
			await _vor(m, kind)
	var l := []
	for i in 4:
		l.append(["inventar%d" % i, auf.call("inventar", func(): m.inv_tab = i)])
	for i in 7:
		l.append(["einstellungen%d" % i, auf.call("einstellungen", func(): m.einst_tab = i)])
	l.append(["einstellungen_lizenz", func():
		m.einst_tab = 6
		m.UEBER.offen = true
		await _vor(m, "einstellungen")
		await m.get_tree().create_timer(0.5).timeout
		m.overlay_scroll.scroll_vertical = 9999])
	for i in 3:
		l.append(["upgbaum%d" % i, auf.call("upgbaum", func(): m.upgf.tab = i)])
	for k in ["altar", "schmiede", "rucksack", "muehle", "garage", "weg", "hain", "hacke"]:
		l.append([k, auf.call(k)])
	l.append(["posten", auf.call("posten", func(): m.draussen.posten.aktiv_z = 4)])
	for k in ["altar", "schmiede", "muehle", "garage"]:
		l.append(["mehr_" + k, func():
			await _vor(m, k)
			await m.get_tree().create_timer(0.2).timeout
			m.upgf.schliessen()
			m.upgf.mehr = true
			m.open_overlay(k)])
	for k in ["fabrik", "teich", "erfinder", "brief", "ende", "koenig", "wappen", "auftraege", "mine", "zwerge", "puzzle", "denkmal", "tierhaus", "bild", "sterne", "schnitzen", "bruni", "fiete",
			"truhe", "werkbank", "portal", "huette", "bonsai", "weltkarte", "beute"]:
		l.append([k, auf.call(k)])
	l.append(["tierhaus_leer", auf.call("tierhaus", func(): m.prog["begl"] = {})])
	l.append(["hafen", auf.call("hafen", func(): m.ship = {"zone": 6, "want": 32, "got": 11, "bonus": 3.0, "left": 140.0, "paid": 0.0})])
	l.append(["hafen_leer", auf.call("hafen", func(): m.ship = {})])
	l.append(["haendler", auf.call("haendler", func(): m.prog["haendler"] = {"p": [12.0, 8.0], "t": Time.get_unix_time_from_system() + 300.0, "o": [0, 1, 2], "k": {}})])
	for i in m.TB_TABS.size():
		l.append(["tagebuch%d" % i, auf.call("tagebuch", func(): m.tb_tab = i)])
	for i in 2:
		l.append(["schreinerei%d" % i, auf.call("schreinerei", func(): m.schrein_tab = i)])
		l.append(["aexte%d" % i, auf.call("aexte", func():
			m.aexte.forge_id = -1
			m.aexte.tab = i)])
	l.append(["aexte_takt", auf.call("aexte", func():
		m.aexte.tab = 1
		m.aexte.forge_id = 3)])
	for i in 3:
		l.append(["geheim%d" % i, auf.call("geheim", func(): m.geheim_tab = i)])
	for i in 4:
		l.append(["fritz%d" % i, auf.call("fritz", func(): m.fritz_tab = i)])
		l.append(["team%d" % i, auf.call("team", func(): m.freunde.tab = i)])
		l.append(["opa%d" % i, auf.call("opa", func(): m.geschichten.opa_tab = i)])
	for i in 5:
		l.append(["look%d" % i, auf.call("look", func(): m.look.tab = i)])
	l.append(["karten", auf.call("karten", func():
		m.gh.karten = ["?", "?", "?"]
		m.gh.gezogen = -1)])
	l.append(["karten_auf", auf.call("karten", func():
		m.gh.karten = m.gh.KARTEN.keys().slice(0, 3)
		m.gh.gezogen = 1)])
	for k in ["harzkueche", "papier", "ruhm", "wetterhaus", "zeitung"]:
		l.append(["ort_" + k, func():
			var o: Node = fk.get(k)
			if o.node:
				m._pose(o.welt(Vector3(0, 0.5, -6.0)), o.node.global_position + Vector3(0, 1.5, 0), 0.0)
			if k == "zeitung":
				m.prog["zeitung"] = {}
				for t in ["NEUER REKORD!  Größte Domino-Kette: 9 von Timo", "Timo hat die Fäller-Aufgabe geschafft: Fälle 25 Bäume!", "Lena hat eine Puzzle-Truhe geknackt: +240, 1 Juwel, 3 Harz! (2/8 Truhen)"]:
					o.ereignis(t)
				o.setzen()
			o.auf()])
	l.append(["zonenquest", auf.call("zonenquest", func(): fk.zonenleute.fenster_z = 3)])
	l.append(["zonenquest_raetsel", auf.call("zonenquest", func(): fk.zonenleute.fenster_z = 7)])
	# Update 159 bis 166: Fenster der neuen Module
	for w in [["musik_stand", "stand"], ["musik_fertig", "fertig"], ["musik_lieder", "lieder"]]:
		l.append([w[0], func():
			fk.campmusik.fenster = w[1]
			fk.oeffnen(fk.campmusik, m.local_player.global_position)])
	for w in ["suchen", "farben", "bilder"]:
		l.append(["platz_" + w, func():
			fk.campmitte.fenster_art = w
			fk.oeffnen(fk.campmitte, m.local_player.global_position)])
	for w in ["brett", "brief"]:
		l.append(["leute_" + w, func():
			fk.campleute.fenster = w
			if w == "brief":
				fk.campleute.brief_jetzt = ["Von Oma", "Mein lieber Schatz, vergiss die Mütze nicht!", "Dabei war: 3 Harz"]
			fk.oeffnen(fk.campleute, m.local_player.global_position)])
	for w in ["zettel", "kiste", "barbier", "griff", "foto", "freund", "ende"]:
		l.append(["zusammen_" + w, func():
			if w == "ende":
				fk.team.rueck.stand = fk.team.rueck.probe() if fk.team.rueck.has_method("probe") else {}
			fk.team.zeig(w)])
	for w in ["ins_schiff", "ins_fiete", "kreativ", "eckbrief"]:
		l.append([w, auf.call(w)])
	for k in ["wunder"]:
		l.append(["ort_" + k, func(): fk.get(k).auf()])
	for k in fk.SPASS.filter(func(x): return not x in ["team", "momente", "lustig", "gerede", "gepaeck"] and fk.get(x) != null and fk.get(x).has_method("fill")):  # die haben kein eigenes Fenster
		l.append(["fk_" + k, func():
			if k == "musikanten":
				fk.musikanten.fenster_z = 3
			if k == "flohmarkt" and fk.flohmarkt.daten().get("waren", []).is_empty():
				fk.flohmarkt.neue_waren(1)
			fk.oeffnen(fk.get(k), m.local_player.global_position + Vector3(0, 0, -4))])
	# Bücher, Infokarten in der Welt, Hilfe-Tafel
	l.append(["buch_blaetter", func():
		var d := {}
		for z in range(1, fk.natur.blaetter.FORM.size()):
			d[str(z)] = [15, 7, 5, 3][z % 4]
		m.prog["blatt"] = {m._pname(1): d}
		fk.natur.blaetter.oeffnen(14), true])
	l.append(["buch_fotos", func(): fk.fotos.album_oeffnen(), true])
	l.append(["buch_tipps", func(): m.tutor.oeffnen(), true])
	for i in 4:  # die Seiten mit den längsten Tipps
		l.append(["buch_tipps_%d" % i, func():
			m.tutor.oeffnen()
			await m.get_tree().create_timer(0.6).timeout
			m.tutor.springe(0 if i < 2 else 7)
			await m.get_tree().create_timer(0.9).timeout
			if i % 2 == 1:
				m.tutor.blaettern(1)
				await m.get_tree().create_timer(0.9).timeout, true])
	for i in 5:
		l.append(["buch_notiz%d" % i, func(): m.funktionen.notizbuch.auf(i), true])
	for s in ["start", "besser", "fotos", "preise", "kurier", "heim", "lernen", "helfer", "befehle", "befehle_unten", "helfer8"]:  # Holztafel, jede Seite
		l.append(["tafel_" + s, func():
			var t: Node = m.holztafel
			m._hw_ensure(8 if s == "helfer8" else 3)
			if s == "kurier":
				m._set_carry_list(1, [[8, 900.0, 1], [8, 900.0, 1], [7, 400.0, 1]])
			if m.overlay_kind != "holztafel":
				t.umschalten()
			t.wer = str(m.prog.hw[0].n) if s.begins_with("befehle") else ""
			t.gehe("" if s == "start" else ("helfer" if s in ["befehle", "befehle_unten", "helfer8"] else s))
			t.lehrer_t = -1.0  # sonst geht nach zwei Sekunden das Fenster auf
			await m.get_tree().create_timer(0.9).timeout
			if t.rolle and s in ["befehle_unten", "helfer8"]:  # ganz unten, und dort bleibt es auch beim Auffrischen
				t.rolle.scroll_vertical = 9999
				var y: int = t.rolle.scroll_vertical
				t.fuellen()
				await m.get_tree().create_timer(0.3).timeout
				print("TAFELROLLE ", s, " ", y, " ", t.rolle.scroll_vertical), true])
	for w in [["holzhof", m.holzhof], ["regal", m.regal], ["rangtafel", m.rangtafel], ["zunft", m.zunft], ["affen", m.affen], ["laster", m.laster]]:
		l.append(["welt_" + w[0], func():
			var n: Node3D = w[1].node
			m._pose(n.global_transform * Vector3(0, 0.5, -4.5), n.global_position + Vector3(0, 1.6, 0), 0.0)
			_halten(m, w[1]), true])
	return l


## Infokarte in der Welt, wie beim Anschauen. Sie hält nur ein Bild, also in jedem neu, bis das nächste Kontrollbild drankommt
static var halten_nr := 0
static func _halten(m: Node, wer: Node) -> void:
	halten_nr += 1
	var nr := halten_nr
	while nr == halten_nr and m.overlay_kind == "":
		wer._karte()
		m.stationen.karte_zuletzt = Time.get_ticks_msec()  # die Test-Rechner sind so langsam, dass das Hinschauen sonst jedes Bild neu anfängt
		m.stationen.karte_seit = 0
		await m.get_tree().process_frame


## Findet abgeschnittene, überstehende und winzige Texte im offenen Fenster
static func pruefen(m: Node, name: String) -> void:
	var wurzel: Control = m.upgf.panel if m.upgf.art != "" else m.overlay
	if m.karte and m.overlay_kind == "weltkarte" and not m.overlay_layer.visible:
		print("FBILD ", name, " große Karte")
		return
	var r := wurzel.get_global_rect()
	var karte: Control = m.meld.karte
	if karte and karte.visible and (karte.get_global_rect().grow(-2.0).intersects(r) or not Rect2(Vector2.ZERO, m.ui_root.size).encloses(karte.get_global_rect())):
		print("FBILD ", name, " Meldung liegt über dem Fenster oder ragt hinaus ", karte.get_global_rect(), r)
	var schirm: Vector2 = m.ui_root.size
	var f := []
	if r.position.x < -1 or r.position.y < -1 or r.end.x > schirm.x + 1 or r.end.y > schirm.y + 1:
		f.append("Fenster ragt aus dem Bild %s" % r)
	var klein := 99
	var woerter := 0
	for c in wurzel.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree():
			continue
		if c is TextureRect and c.texture == null and c.get_parent().get_script() == null and c.size.x > 20:
			f.append("Bild fehlt")
		var t := ""
		var g := 99
		if c is Label or c is Button:
			t = c.text
			g = c.get_theme_font_size("font_size")
		elif c is RichTextLabel:
			t = c.get_parsed_text()
			g = c.get_theme_font_size("normal_font_size")
		if t.strip_edges() == "":
			continue
		woerter += t.split(" ", false).size()
		klein = mini(klein, g)
		var kurz := t.replace("\n", " ").left(30)
		if g < 15:
			f.append("klein %d '%s'" % [g, kurz])
		if t.to_lower().contains("ue") or t.contains("ae") or t.contains("oe"):
			f.append("umlaut? '%s'" % t.replace("\n", " ").left(60))
		if c is RichTextLabel and c.get_content_height() > c.size.y + 2:
			f.append("abgeschnitten '%s'" % kurz)
		var cr: Rect2 = c.get_global_rect()
		if cr.position.x < r.position.x + 8 or cr.end.x > r.end.x - 8:
			f.append("breiter als Fenster '%s'" % kurz)
	var sc: ScrollContainer = m.overlay_scroll
	var rollt: float = 0.0 if wurzel != m.overlay else m.overlay_body.size.y - sc.size.y
	print("FBILD %s  %dx%d  Wörter %d  kleinste Schrift %d  rollt %d  %s" % [name, r.size.x, r.size.y, woerter, klein, int(rollt), " | ".join(f)])
