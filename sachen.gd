extends RefCounted
## Update 194: Sachen, die es doppelt gab, sind zusammengelegt. Alte Kennungen aus Spielständen und Einstellungen werden
## beim Laden still umgerechnet, die Anzahl bleibt. Nur an genannten Stellen: "hocker" gibt es auch als Möbel im Haus.

const ALT := {"kugelfisch": "goldfisch", "morgenholz": "edelholz", "knubbel": "trank_kraft", "messer": "keil", "hocker": "keil", "klompen": "sandale", "kiepe": "pilz"}
const MUSEUM := ["fossil", "relikt", "obsidian"]  # gehören zusammen: Rucksack, Regal, Sammelbuch und Museum zeigen sie als Museums-Funde


static func neu(k: String) -> String:
	return ALT.get(k, k)


## {Sache: Anzahl}: Altes zählt zur neuen Sache dazu
static func _dazu(d) -> void:
	if not d is Dictionary:
		return
	for k in ALT:
		if d.has(k):
			d[ALT[k]] = int(d.get(ALT[k], 0)) + int(d[k])
			d.erase(k)


## Ohne Doppelte, Reihenfolge bleibt
static func _liste(l: Array) -> Array:
	var out := []
	for k in l:
		if not neu(str(k)) in out:
			out.append(neu(str(k)))
	return out


## Ganzer Spielstand (Host): Rucksäcke aller Spieler, Regal, Einkaufsliste, Sammelbuch, Märkte, Pakete und Zeitkapsel
static func spielstand(data: Dictionary) -> void:
	if data.get("inv") is Dictionary:
		for wer in data.inv:
			_dazu(data.inv[wer])
	var p = data.get("prog")
	if not p is Dictionary:
		return
	_dazu(p.get("regal"))
	if p.get("karawane") is Dictionary:
		_dazu(p.karawane.get("kauf"))
	if p.get("book") is Dictionary:
		for k in ALT:
			if p.book.has("item_" + k):
				p.book["item_" + ALT[k]] = maxi(int(p.book.get("item_" + ALT[k], 0)), int(p.book["item_" + k]))
				p.book.erase("item_" + k)
	if p.get("einkauf") is Array:
		var da := []
		for e in p.einkauf:
			if e is Array and not e.is_empty() and ALT.has(e[0]):
				e[0] = ALT[e[0]]
			if e is Array and not e.is_empty() and not da.any(func(x): return x[0] == e[0]):
				da.append(e)
		p.einkauf = da
	if p.get("floh") is Dictionary and p.floh.get("waren") is Array:
		for w in p.floh.waren:
			if w is Array and w.size() > 1 and str(w[0]) == "item":
				w[1] = neu(str(w[1]))
	for l in [p.get("pakete"), p.get("zeitkapsel")]:
		for e in (l if l is Array else (l.values() if l is Dictionary else [])):
			if e is Dictionary and e.has("item"):
				e.item = neu(str(e.item))


## Einstellungen auf diesem Rechner: Leiste, Schloss, "neu"-Punkte und Merkzettel
static func einstellungen(cfg: Dictionary) -> void:
	var l := []
	for k in cfg.leiste:
		var n := neu(str(k)) if k != null else ""
		l.append("" if n in l else n)
	cfg.leiste = l
	var s := {}
	for k in cfg.sperre:  # war eins davon abgeschlossen, bleibt es abgeschlossen
		s[neu(k)] = bool(cfg.sperre[k]) or bool(s.get(neu(k), false))
	cfg.sperre = s
	cfg.gesehen = _liste(cfg.gesehen)
	if cfg.merk.has("id"):
		cfg.merk.id = neu(str(cfg.merk.id))


## Kein Rezept, kein Auftrag, kein Handel und keine Prozent-Zeile braucht etwas, das es nicht mehr gibt
static func selbsttest(main: Node) -> Array:
	var f := []
	var orte := {"basteln": main.CRAFTS, "werkbank": main.werkbank2.STUECKE, "herkunft": main.funktionen.gepaeck.WOHER, "regal": main.regal.SORTEN + main.regal.FUND,
		"karawane": main.draussen.karawane.WAREN, "tausch": main.minen2._tausch_items("fiete") + main.minen2._tausch_items("bruni") + main.minen2.FIETE_WANT + main.minen2.BRUNI_WANT,
		"flohmarkt": main.funktionen.flohmarkt.NUTZ, "markt": main.dorf.KISTE, "fest": main.feste.ANGEBOTE.map(func(a): return a[0]).filter(func(k): return k != "show"), "teich": main.FISH_TABLE.map(func(a): return a[0]),
		"museum": main.funktionen.museum.SAMMLUNGEN.fossil.stuecke + main.funktionen.museum.SAMMLUNGEN.fund.stuecke, "mehrzahl": main.ITEMS_VIELE,
		"sturer Baum": [main.stur.NASE], "neu": ALT.values(), "museums-funde": MUSEUM}
	for a in main.aexte.SAMMEL:
		orte["axt %s" % a.get("n", "")] = a.get("cost", {}).keys().filter(func(k): return k != "geld" and k != "holz")
	for r in [main.MIX, main.RAUCH]:
		for k in r:
			orte["mischen " + k] = r[k].need.keys() + [k]
	for t in main.KG_TRADES:
		orte["Affenkönig " + t.get] = [t.get, t.give]
	for wo in orte:
		for k in orte[wo]:
			if not main.ITEMS.has(k):
				f.append("sachen %s: %s gibt es nicht" % [wo, k])
	for k in ALT:
		if main.ITEMS.has(k):
			f.append("sachen: %s ist noch da" % k)
	if str(main.ITEMS.holzkiste.name) in main.welt6.kisten.NAMEN:
		f.append("sachen: Möbel und Baum-Kiste heißen gleich")
	# alter Spielstand, einmal durch JSON wie aus der Datei
	var d: Dictionary = JSON.parse_string(JSON.stringify({"inv": {"Ich": {"messer": 2, "hocker": 1, "keil": 3, "kokos": 4}, "Gast": {"kugelfisch": 5, "goldfisch": 1, "knubbel": 1}},
		"prog": {"regal": {"morgenholz": 2, "edelholz": 1}, "book": {"item_kiepe": 1, "item_pilz": 1, "item_klompen": 1, "holz_1": 1}, "einkauf": [["messer", 5, "Ich"], ["keil", 2, "Gast"]],
		"floh": {"waren": [["item", "messer", true, false], ["kram", "uhr", false, false]]}, "karawane": {"kauf": {"kugelfisch": 1}}, "pakete": [{"item": "kiepe"}], "zeitkapsel": {"Ich": {"item": "klompen"}},
		"haus": {"hocker": 1}}}))
	spielstand(d)
	var soll := {"keil": 6, "kokos": 4}
	for k in soll:
		if int(d.inv.Ich.get(k, 0)) != soll[k]:
			f.append("sachen: Rucksack %s" % str(d.inv.Ich))
	if int(d.inv.Gast.get("goldfisch", 0)) != 6 or int(d.inv.Gast.get("trank_kraft", 0)) != 1 or int(d.prog.regal.edelholz) != 3:
		f.append("sachen: Gast %s, Regal %s" % [str(d.inv.Gast), str(d.prog.regal)])
	var buch: Array = main.book_entries().map(func(e): return e[0])
	if d.prog.book.size() != 3 or not d.prog.book.keys().all(func(k): return k in buch):
		f.append("sachen: Sammelbuch %s" % str(d.prog.book))
	if d.prog.einkauf.size() != 1 or d.prog.floh.waren[0][1] != "keil" or int(d.prog.karawane.kauf.goldfisch) != 1 or d.prog.pakete[0].item != "pilz" or d.prog.zeitkapsel.Ich.item != "sandale" or not d.prog.haus.has("hocker"):
		f.append("sachen: Spielstand %s" % str(d.prog))
	var c := {"leiste": ["messer", "keil", "", "kokos", "", "", ""], "sperre": {"messer": true, "keil": false}, "gesehen": ["hocker", "keil"], "merk": {"art": "ding", "id": "kiepe", "von": 0}}
	einstellungen(c)
	if c.leiste != ["keil", "", "", "kokos", "", "", ""] or not c.sperre.keil or c.gesehen != ["keil"] or c.merk.id != "pilz":
		f.append("sachen: Einstellungen %s" % str(c))
	print("SACHEN selbsttest ", "ok" if f.is_empty() else str(f))
	return f
