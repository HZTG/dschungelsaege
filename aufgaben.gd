extends "res://zielmodul.gd"
## Runde 209 (D3) Fenster Aufgaben ([L], am Handy Mehr > Aufgaben): alles, was gerade zu tun ist, auf einen Blick.
## Das große Ziel (zielkarte.gd), Ziel für heute (rueckkehr.gd), Aufträge (geschichten.gd, Auftragsbrett) und was im Camp fertig ist und wartet.
## Rechnet und zeigt nur, jeder Spieler für sich aus dem gemeinsamen Spielstand. Die Regeln bleiben bei den Orten selbst.


func fuellen(ob: Control) -> void:
	var g: Node = main.guistil
	_gross(ob)
	if fk.rueckkehr.ziele().is_empty():
		g.leiste(ob, "Ziel für heute")
		g.kachel(ob, "fee", g.GOLD, "Erst zeigt euch Lumi alles", "Danach steht hier jeden Tag ein neues Ziel.", [])
	else:
		fk.rueckkehr.heute_kachel(ob)
	var tage := int(main.prog.get("streak", 0))
	if tage > 1:
		g.hinweis(ob, "Ihr spielt schon %d Tage am Stück." % tage)
	_auftraege(ob)
	_camp(ob)


func _gross(ob: Control) -> void:
	var g: Node = main.guistil
	var z: Dictionary = main.hud2.quests.naechstes()
	g.leiste(ob, "Das große Ziel")
	var k: PanelContainer = g.kachel(ob, z.icon, g.GOLD, z.titel, z.text, [], "card_max")
	var spar: Dictionary = main.hud2.quests.sparen()
	if spar.is_empty() or main.raten.nur_holz(spar, main.money):
		return
	g.absatz(g.spalte(k), tr("Du sparst für: %s" % spar.name))
	g.balken(g.spalte(k), main.money, spar.preis, tr("%s von %s Geld" % [main.fmt(main.money), main.fmt(spar.preis)]))


func _auftraege(ob: Control) -> void:
	var g: Node = main.guistil
	var ge: Node = main.geschichten
	g.leiste(ob, "Aufträge")
	var r: GridContainer = g.raster(ob)
	var q: Dictionary = ge.quest()
	var k: PanelContainer = g.kachel(r, "opa", g.GOLD, "Opas Auftrag", ge.quest_satz(q), [])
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
	dazu.call("GeschenkeBaum", geschenke > 0 or int(p.get("gbaum_tag", {}).get(ich, -1)) != heute, "st_gbaum", "Ein Geschenk für dich" if geschenke > 0 else "Dein Geschenk von heute", "Es liegt unter dem Geschenke-Baum.")
	dazu.call("Post", main.dorf.brief_da(), "f_brief", "Ein neuer Brief", "Der Tukan hat Post gebracht.")
	if main.feste.feiertag() != "" and int(p.get("feier_tag", {}).get(ich, -1)) != heute:
		out.append(["f_pokal", "Heute ist ein Fest", "Auf dem Festplatz gibt es etwas für dich.", ""])
	dazu.call("RathausBaum", str(fk.rathaus.stand().bm) != "" and fk.heute_frei(main._my_id(), "rathaus", 1), "rh_baum", "Geschenk vom Bürgermeister", "Es liegt vor dem Rathaus.")
	if fk.zeitkapsel.st().has(ich) and fk.zeitkapsel.rest(ich) == 0:
		out.append(["ein_truhe", "Deine Zeitkapsel", "Du kannst sie jetzt ausgraben.", ""])
	dazu.call("Gaertnerei", range(fk.garten.BEETE.size()).any(func(i): return fk.garten.stand(i) >= 1.0), "item_melone", "Reifes Obst", "Ernte es in der Gärtnerei.")
	dazu.call("Bienenwiese", fk.bienen.stand().k.any(func(n): return float(n) >= 1.0), "item_honig", "Frischer Honig", "Die Bienen haben ein Glas voll gemacht.")
	dazu.call("Zuchtgarten", range(fk.zucht.stand().b.size()).any(func(i): return fk.zucht.stufe(i) == 3 and fk.heute_frei(main._my_id(), "zucht%d" % i, 1)), "item_samen", "Schüttel deinen Baum", "Im Zuchtgarten hängt etwas dran.")
	dazu.call("Harzkueche", not fk.harzkueche.topf().is_empty() and fk.harzkueche.rest() <= 0.0, "item_harz", "Der Topf ist fertig", "Füll ihn in der Harz-Küche ab.")
	var ko: Dictionary = p.get("koehl", {})
	dazu.call("Kohlenmeiler", str(ko.get("m", {}).get("s", "")) == "fertig", "item_kohle", "Holzkohle ist fertig", "Brich den Kohlenmeiler auf.")
	dazu.call("Koehlerplatz", str(ko.get("o", {}).get("s", "")).begins_with("fertig_"), "item_kohle", "Der Ofen ist fertig", "Räum ihn in der Köhlerei aus.")
	dazu.call("Museum", not fk.museum.spendbar_lokal().is_empty(), "item_fossil", "Neues fürs Museum", "Du hast ein Stück dabei, das dort noch fehlt.")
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
	main.shot_posen.append(["auf_oben", func(): await auf.call("inventar", 0)])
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
