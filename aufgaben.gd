extends "res://zielmodul.gd"
## Runde 209 (D3) Fenster Aufgaben ([L], am Handy Mehr > Aufgaben): alles, was gerade zu tun ist, auf einen Blick.
## Das große Ziel (gross), Ziel für heute (rueckkehr.gd), Aufträge (geschichten.gd, Auftragsbrett) und was im Camp fertig ist und wartet.
## Rechnet und zeigt nur, jeder Spieler für sich aus dem gemeinsamen Spielstand. Die Regeln bleiben bei den Orten selbst.


func fuellen(ob: Control) -> void:
	var g: Node = main.guistil
	_gross(ob)
	fk.rueckkehr.heute_kachel(ob)
	var tage := int(main.prog.get("streak", 0))
	if tage > 1:
		g.hinweis(ob, "Ihr spielt schon %d Tage am Stück." % tage)
	_auftraege(ob)
	_camp(ob)


func _gross(ob: Control) -> void:
	var g: Node = main.guistil
	var z := gross()
	g.leiste(ob, "Das große Ziel")
	var k: PanelContainer = g.kachel(ob, z.icon, g.GOLD, z.titel, z.text, [], "card_max")
	if z.has("balken"):
		g.balken(g.spalte(k), z.balken[0], z.balken[1], z.balken[2])
	vorschau(g.spalte(k), main.unlocked_zone + 1)
	var spar: Dictionary = main.hud2.quests.sparen()
	if spar.is_empty() or spar.ort == "Hecke" or main.raten.nur_holz(spar, main.money):
		return
	g.balken(g.spalte(k), main.money, spar.preis, tr("%s von %s Geld" % [main.fmt(main.money), main.fmt(spar.preis)]))
	var reihe: Control = g.spalte(k).get_child(-1)   # alles in einer Zeile, sonst rutschen die Ziele für heute aus dem Fenster
	reihe.move_child(g._label(reihe, tr("Du sparst für: %s" % spar.name), 17, g.INK), 0)


## Runde 210: wofür sich die nächste Zone lohnt, als Bilderreihe. Auch im Fenster an der Hecke
const VORSCHAU := 5  # so viele passen in eine Reihe

func neues(nz: int) -> Array:
	if nz > main.MAX_ZONE or nz > main.probe.grenze():
		return []
	var bau: Dictionary = main.baustellen.BAU
	return [["ha_%d" % nz, main.ZONES[nz].wood]] + bau.keys().filter(func(k): return int(bau[k][1]) == nz and not main.baustellen.steht(k)).map(func(k): return [fk.gepaeck.bild_bau(k), bau[k][0]])


func vorschau(ob: Control, nz: int) -> void:
	var l := neues(nz)
	if l.is_empty():
		return
	var g: Node = main.guistil
	var satz := tr("Das ist neu in Zone %d:" % nz)
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 6)
	if l.size() > 2:
		g.absatz(ob, satz)
	else:   # wenige Bilder: der Satz steht davor
		g._label(r, satz, 17, g.INK).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ob.add_child(r)
	for i in mini(l.size(), VORSCHAU):
		var v := VBoxContainer.new()
		v.custom_minimum_size.x = 108
		r.add_child(v)
		var m: Control = g.medaillon(l[i][0], g.GOLD, 64)
		m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(m)
		var t: Label = g._label(v, l[i][1], 16, g.INK, true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if l.size() > VORSCHAU:
		g._label(ob, "und %d weitere" % (l.size() - VORSCHAU), 16, g.INK)


## Immer das Hauptziel der Runde, egal was sonst gerade dringend ist (das zeigt die Ziel-Karte): die nächste Zone, am Ende der Mega-Baum
func gross() -> Dictionary:
	var m = main
	var nz: int = m.unlocked_zone + 1
	if m.probe.zu() and m.probe.gesehen():
		return {"icon": "t_zone", "titel": "Fäll Bäume in Zone %d" % m.unlocked_zone, "text": "Du hast die Probe geschafft. Spiel weiter, so lange du magst."}
	if nz > m.MAX_ZONE:
		return _mega()
	var z := {"icon": "t_zone", "titel": "Öffne Zone %d" % nz}
	var waechter: bool = m.waechter.blockiert(nz)
	if m.lvl_fehlt(nz) > 0:
		z["text"] = m.hud2.quests._baeume_satz(m.baeume_fehlen(nz), nz) if m.season < 2 else tr(m.runden_satz(nz))
		if waechter:
			z.text += " " + tr("Danach wartet noch der Wächter.")
		z["balken"] = [_level_teil(nz), 1.0, tr("Level %d von %d" % [m.weg_level(), m.lvl_fuer_zone(nz)])]
	elif waechter:
		var id: int = m.waechter._waechter_id()
		var leben: float = clampf(m.specials[id].hp / m.specials[id].max, 0.0, 1.0) if id >= 0 else 1.0
		z["text"] = tr("Fäll den Wächter vor Zone %d" % nz) + ". " + tr(m.waechter.trick.tipp(nz - 1))
		z["balken"] = [1.0 - leben, 1.0, tr("Wächter: noch %d %%" % ceili(leben * 100.0))]
	elif m.probe.zu():
		z["text"] = "Dort wartet etwas Großes auf euch. Drück [E]."
	else:
		var preis: float = m.zone_kosten(nz)
		z["text"] = "Geh zur Hecke und drück [E]." if m.money >= preis else "Verkauf dein Holz und heb das Geld für die Hecke auf."
		if nz == 2:
			z.text = tr("Hecke, Stück %d von %d" % [m.hecke_teil() + 1, m.HECKE_TEILE]) + ". " + tr(z.text)
		var lv: int = m.lvl_fuer_zone(nz)
		z["balken"] = [minf(m.money, preis), preis, tr("%s von %s Geld" % [m.fmt(minf(m.money, preis)), m.fmt(preis)])] if preis > 0.0 else [1.0, 1.0, tr("Level %d von %d" % [lv, lv])]
	return z


## 0 = die Zone ging gerade auf, 1 = das Level reicht für die nächste
func _level_teil(nz: int) -> float:
	var ist: float = float(main.prog.get("rxp", 0.0)) if main.season >= 2 else main.runden_xp(main.weg_level()) + float(main.prog.get("xp", 0.0))
	return clampf(inverse_lerp(main.runden_xp(main.lvl_fuer_zone(nz - 1)), main.runden_xp(main.lvl_fuer_zone(nz)), ist), 0.0, 1.0)


func _mega() -> Dictionary:
	if main.won:
		return {"icon": "x_altar", "titel": "Starte eine neue Runde", "text": "Du hast den Mega-Baum geschafft. Am Steinaltar geht es weiter."}
	var mb: Node = main.draussen.spaet.dinge[25]
	var jetzt: Dictionary = mb.ziel()
	var schritt: int = mb.kap() + clampi(mb.s() - 1, 0, 7)  # drei Kapitel im Lager, dann sieben Stufen am Baum
	return {"icon": "sz_25", "titel": "Auf zum Mega-Baum", "balken": [schritt, 10, "%d / 10" % schritt],
		"text": jetzt.text if not jetzt.is_empty() else tr("Er schläft noch. Fällt noch %d Bäume in Zone 25, dann geht es an eurem Lager weiter." % mb.fehlt())}


func _auftraege(ob: Control) -> void:
	var g: Node = main.guistil
	var ge: Node = main.geschichten
	g.leiste(ob, "Aufträge")
	var r: GridContainer = g.raster(ob)
	var q: Dictionary = ge.quest()
	var k: PanelContainer = g.kachel(r, "opa", g.GOLD, "Opas Auftrag", ge.quest_satz(q) + "\n" + tr(ge.quest_hilfe(q)), [])
	g.balken(g.spalte(k), int(q.n), ge.quest_need(q), "%d / %d" % [int(q.n), ge.quest_need(q)])
	var gr: Dictionary = main.prog.get("gross", {})
	if gr.is_empty():
		return
	var gut := bool(gr.done)
	k = g.kachel(r, "helfer0", g.GOLD, "Großauftrag fürs Team", "Geschafft!" if gut else "Verkauft zusammen so viele Stämme:", [], "card_max" if gut else "card")
	if not gut:
		g.balken(g.spalte(k), int(gr.have), int(gr.n), "%d / %d" % [int(gr.have), int(gr.n)])


func _camp(ob: Control) -> void:
	var g: Node = main.guistil
	var l := wartet()
	g.leiste(ob, "Wartet im Camp")
	if l.is_empty():
		g.kachel(ob, "x_lichtung", g.GOLD, "Gerade ist alles abgeholt", "Was fertig wird, steht dann hier.", [])
		return
	var r: GridContainer = g.raster(ob)
	for e in l:
		g.kachel(r, e[0], g.GOLD, e[1], e[2], [["Zeig mir den Weg", true, _hin.bind(e[3])]] if e[3] != "" else [])


func _hin(ort: String) -> void:
	main.open_overlay("")
	fk.campmitte.suchen(ort)


## Steht der Ort schon?
func _steht(k: String) -> bool:
	if main.baustellen.zu(k) or fk.noch_zu(k) > 0:
		return false
	var n: Node = main.get_node_or_null(NodePath(k))
	return main.station_pos.has(k) or n != null and n.is_visible_in_tree()


## Was für mich bereitliegt: [Bild, Name, Satz, Ort im Lagerplan oder ""]
func wartet() -> Array:
	var ich: String = fk.ich()
	var heute: int = main.echter_tag()
	var p: Dictionary = main.prog
	var out := []
	var dazu := func(ort: String, da: bool, icon: String, titel: String, satz: String) -> void:
		if da and _steht(ort):
			out.append([icon, titel, satz, ort])
	dazu.call("schreinerei", not main.kunden.wartet_auf_mich().is_empty(), "st_schreinerei", "Ein Kunde wartet", "Du hast sein Möbel dabei. Gib es ab.")
	if fk.opaaxt.bereit(ich):
		out.append(["opa", "Opa wartet auf dich", "Er macht deine Axt besser. Er sitzt am Lagerfeuer.", ""])
	dazu.call("Aufgaben", p.get("auf", []).any(func(a): return a.k == "item" and int(main.my_inv.get(a.i, 0)) >= int(a.n) - int(a.have)), "auftrag", "Lieferung ist komplett", "Du hast alles dabei. Gib es am Auftragsbrett ab.")
	var pakete: int = fk.pakete.vor_haus(ich).size()
	dazu.call("Grundstueck%d" % main.haus.index_von(ich), pakete > 0, "f_brief", "Ein Päckchen für dich", "Es steht vor deiner Hütte.")
	var geschenke: int = main.freunde.my_gifts(ich).size()
	dazu.call("GeschenkeBaum", geschenke > 0 or int(p.get("gbaum_tag", {}).get(ich, -1)) != heute, "st_gbaum", "Ein Geschenk für dich" if geschenke > 0 else "Dein Geschenk von heute", "Es liegt unter dem Geschenkebaum.")
	dazu.call("Post", main.dorf.brief_da(), "f_brief", "Ein neuer Brief", "Der Tukan hat Post gebracht.")
	if main.feste.feiertag() != "" and int(p.get("feier_tag", {}).get(ich, -1)) != heute:
		out.append(["f_pokal", "Heute ist ein Fest", "Auf dem Festplatz gibt es etwas für dich.", ""])
	dazu.call("RathausBaum", str(fk.rathaus.stand().bm) != "" and fk.heute_frei(main._my_id(), "rathaus", 1), "rh_baum", "Geschenk vom Bürgermeister", "Es liegt vor dem Rathaus.")
	if fk.zeitkapsel.st().has(ich) and fk.zeitkapsel.rest(ich) == 0:
		out.append(["ein_truhe", "Deine Zeitkapsel", "Du kannst sie jetzt ausgraben.", ""])
	dazu.call("Gaertnerei", range(fk.garten.BEETE.size()).any(func(i): return fk.garten.stand(i) >= 1.0), "item_melone", "Reifes Obst", "Ernte es in der Gärtnerei.")
	dazu.call("Bienenwiese", fk.bienen.stand().k.any(func(n): return float(n) >= 1.0), "item_honig", "Frischer Honig", "Die Bienen haben ein Glas voll gemacht.")
	dazu.call("Zuchtgarten", range(fk.zucht.stand().b.size()).any(func(i): return fk.zucht.stufe(i) == 3 and fk.heute_frei(main._my_id(), "zucht%d" % i, 1)), "item_samen", "Schüttel deinen Baum", "Im Zuchtgarten hängt etwas dran.")
	dazu.call("Harzkueche", not fk.harzkueche.topf().is_empty() and fk.harzkueche.rest() <= 0.0, "item_harz", "Der Topf ist fertig", "Füll ihn in der Harzküche ab.")
	var ko: Dictionary = p.get("koehl", {})
	dazu.call("Kohlenmeiler", str(ko.get("m", {}).get("s", "")) == "fertig", "item_kohle", "Holzkohle ist fertig", "Brich den Kohlenmeiler auf.")
	dazu.call("Koehlerplatz", str(ko.get("o", {}).get("s", "")).begins_with("fertig_"), "item_kohle", "Der Ofen ist fertig", "Räum ihn in der Köhlerei aus.")
	dazu.call("Museum", not fk.museum.spendbar_lokal().is_empty(), "item_fossil", "Neues fürs Museum", "Du hast ein Stück dabei, das dort noch fehlt.")
	var ru: Array = fk.rudi.wartet()   # Runde 215: das Eichhörnchen mit Schulden
	if not ru.is_empty():
		out.append(["eck_nuss", ru[0], ru[1], ""])
	if int(main.my_inv.get("glueck", 0)) > 0:
		out.append(["item_glueck", "Eine Glückskarte", "Sie wartet in deinem Rucksack.", ""])
	if main.pstat_free(main._my_id()) > 0:
		out.append(["f_stern", "Freie Punkte", "Verteil sie oben unter Werte.", ""])
	return out


## Wartendes kommt und geht mit dem Spielstand, jedes Bild gibt es, jeder Weg führt an einen Ort im Plan
func selbsttest() -> Array:
	var f := []
	var ich: String = fk.ich()
	var alt := {}
	for k in ["gbaum_tag", "brief", "koehl", "feier_tag"]:
		alt[k] = main.prog.get(k)
	main.prog["gbaum_tag"] = {}
	main.prog["koehl"] = {"m": {"s": "fertig", "t": 0.0}, "o": {"s": "fertig_kohle", "t": 0.0}, "lehm": 0, "st": 0, "esse": 0.0}
	var titel := func() -> Array: return wartet().map(func(e): return e[1])
	for e in wartet():
		if main.icon_tex(e[0]) == null or e[3] != "" and not main.LP.PLAN.has(e[3]):
			f.append("aufgaben %s" % [e])
	var vorher: Array = titel.call()
	main.prog["gbaum_tag"] = {ich: main.echter_tag()}
	main.prog.koehl.m.s = "leer"
	var nachher: Array = titel.call()
	if _steht("GeschenkeBaum") and (not "Dein Geschenk von heute" in vorher or "Dein Geschenk von heute" in nachher) or "Holzkohle ist fertig" in nachher:
		f.append("aufgaben Camp %s -> %s" % [vorher, nachher])
	f.append_array(_gross_test())
	var steht_alles: bool = main.baustellen.alle
	main.baustellen.alle = false  # sonst fehlen in der Vorschau alle Gebäude
	for z in range(2, main.MAX_ZONE + 1):
		for e in neues(z):
			if main.icon_tex(e[0]) == null or str(e[1]) == "" or (e[0] == "st_huette" and e[1] != "Helfermarkt"):
				f.append("aufgaben Vorschau Zone %d: %s" % [z, e])
	main.baustellen.alle = steht_alles
	main.inv_tab = 2
	main.open_overlay("inventar")
	if main.overlay_body.get_child_count() < 9:
		f.append("aufgaben Fenster zu leer: %d" % main.overlay_body.get_child_count())
	main.open_overlay("")
	main.inv_tab = 0
	for k in alt:
		if alt[k] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = alt[k]
	return f


## Oben steht immer das Hauptziel, auch mit vollem Rucksack und einem Wunsch von der Holztafel: [Zone, Runde, Level, Wächter weg, Geld, gewonnen, Titel, Balken]
func _gross_test() -> Array:
	var f := []
	var m = main
	var mm: Node = fk.campmitte
	var alt := [m.unlocked_zone, m.season, m.money, m.won, mm.wunsch, m.carry.get(m._my_id(), 0)]
	var p := {}
	for k in ["lvl", "xp", "rxp", "waechter", "hecke"]:
		p[k] = m.prog.get(k)
	mm.wunsch = {"id": "test", "icon": "sz_6", "name": "Test", "preis": 1.0, "pos": Vector3.ZERO, "ort": "Camp"}
	m.carry[m._my_id()] = 9999
	for c in [[1, 1, 0, 1, 0.0, false, "Öffne Zone 2", "Level 1 von 2"], [1, 1, 9, 1, 0.0, false, "Öffne Zone 2", " K "], [9, 1, 0, 9, 0.0, false, "Öffne Zone 10", "Level 1 von 18"],
			[9, 1, 99, 9, 0.0, false, "Öffne Zone 10", "Wächter: noch 100 %"], [9, 1, 99, 10, 0.0, false, "Öffne Zone 10", "Level 18 von 18"], [9, 2, 99, 9, 0.0, false, "Öffne Zone 10", "Level 1 von 18"],
			[25, 1, 99, 25, 0.0, false, "Auf zum Mega-Baum", "/ 10"], [25, 2, 99, 25, 0.0, true, "Starte eine neue Runde", ""]]:
		m.unlocked_zone = c[0]
		m.season = c[1]
		m.prog.merge({"lvl": c[2], "xp": 0.0, "rxp": 0.0, "waechter": c[3], "hecke": 0}, true)
		m.money = c[4]
		m.won = c[5]
		var z := gross()
		var b: Array = z.get("balken", [0.0, 1.0, ""])
		if z.titel != c[6] or str(z.text) == "" or m.icon_tex(z.icon) == null or z.has("balken") == (c[7] == "") or c[7] != "" and not tr(c[7]) in b[2] or b[0] < 0.0 or (b[0] >= b[1]) != (c[3] > c[0]):
			f.append("aufgaben großes Ziel %s -> %s" % [c, z])
	m.unlocked_zone = alt[0]
	m.season = alt[1]
	m.money = alt[2]
	m.won = alt[3]
	mm.wunsch = alt[4]
	m.carry[m._my_id()] = alt[5]
	for k in p:
		if p[k] == null:
			m.prog.erase(k)
		else:
			m.prog[k] = p[k]
	return f


## Kontrollbilder: --spass=aufgaben
func posen() -> void:
	preload("res://fensterbild.gd").stand(main)
	var auf := func(art: String, y: int) -> void:
		main.prog["quest"] = {"z": int(main.unlocked_zone), "n": 12, "k": 1}
		main.prog["gross"] = {"day": main._today(), "n": 120, "have": 47, "done": false}
		main.prog["heute"] = {"d": fk.rueckkehr.tag_nr(), "ziele": [["holz", 264, 0], ["affen", 9, 0], ["special", 1, 0], ["zone", main.unlocked_zone + 2, main.unlocked_zone], ["lied", 3, 0], ["besuch", 3, 0]], "n": {"holz": 264.0, "affen": 4.0}, "da": ["holz"], "besuch": [1]}
		main.prog["gbaum_tag"] = {}
		main.prog["koehl"] = {"m": {"s": "fertig", "t": 0.0}, "o": {"s": "leer", "t": 0.0}, "lehm": 0, "st": 0, "esse": 0.0}
		main.inv_tab = 2
		main.open_overlay(art)
		await get_tree().create_timer(0.8).timeout
		main.overlay_scroll.scroll_vertical = y
	main.shot_posen.append(["auf_oben", func():
		main.season = 2
		main.prog["rxp"] = lerpf(main.runden_xp(main.lvl_fuer_zone(main.unlocked_zone)), main.runden_xp(main.lvl_fuer_zone(main.unlocked_zone + 1)), 0.4)
		await auf.call("inventar", 0)])
	main.shot_posen.append(["auf_runde1", func():
		main.season = 1
		main.prog.merge({"lvl": 2 * main.unlocked_zone - 2, "xp": 0.0}, true)
		await auf.call("inventar", 0)])
	main.shot_posen.append(["auf_mitte", func(): await auf.call("inventar", 420)])
	main.shot_posen.append(["auf_unten", func(): await auf.call("inventar", 9999)])
	main.shot_posen.append(["auf_karte", func():
		main.open_overlay("")
		main.hud2.quests.tippen()
		main.hud2.quests.gleich_s = 0.0
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["auf_karte_zu", func():
		main.hud2.quests.gleich_s = INF
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["auf_meldung", func():
		main.prog.heute.n["affen"] = 9.0
		await get_tree().create_timer(1.6).timeout])
	main.shot_posen.append(["auf_besser", func():
		main.raten.rechnen()
		main.holztafel.umschalten()
		main.holztafel.gehe("besser")
		await get_tree().create_timer(0.8).timeout
		if main.holztafel.rolle:
			main.holztafel.rolle.scroll_vertical = 9999])
