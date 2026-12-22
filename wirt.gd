extends RefCounted
## Update 149: Wem die Welt gehört. Persönliches (Haus, Äxte, Rucksack, Werte) hängt am Spielernamen; heißt der Besitzer
## der Welt heute anders, zieht alles auf den neuen Namen um. Bis 148 gab es ohne getippten Namen bei jedem Start einen
## neuen Zufallsnamen: diese Doppelgänger werden hier wieder ein Holzfäller.

const ZUFALL := "^Holzfäller\\d{1,2}$"


static func wiedererkennen(prog: Dictionary, stats: Dictionary, inv: Dictionary, ich: String) -> void:
	var alt := str(prog.get("wirt", ""))
	prog["wirt"] = ich
	if alt != "":
		if alt != ich and not _bekannt(prog, stats, inv).has(ich):
			_umbenennen(prog, stats, inv, alt, ich)
		return
	var re := RegEx.create_from_string(ZUFALL)
	var wir := _bekannt(prog, stats, inv).keys().filter(func(n): return n == ich or re.search(n) != null)
	if wir.is_empty() or wir == [ich]:
		return
	wir.sort_custom(func(a, b): return _baeume(stats, a) > _baeume(stats, b))
	var haupt: String = wir[0]
	for n in wir.slice(1):  # Rucksack und Rangliste zusammenzählen, Haus und Äxte bleiben die vom Haupt-Holzfäller
		for topf in [stats, inv]:
			if topf.has(n):
				topf[haupt] = _summe(topf.get(haupt, {}), topf[n])
				topf.erase(n)
		for k in prog:
			if prog[k] is Dictionary:
				prog[k].erase(n)
	if haupt != ich:
		_umbenennen(prog, stats, inv, haupt, ich)


static func _baeume(stats: Dictionary, n: String) -> float:
	return float(stats.get(n, {}).get("baeume", 0))


static func _bekannt(prog: Dictionary, stats: Dictionary, inv: Dictionary) -> Dictionary:
	var da := {}
	for topf in [stats, inv, prog.get("beute", {}), prog.get("haus", {}), prog.get("pst", {})]:
		for n in topf:
			da[str(n)] = true
	return da


static func _summe(a: Dictionary, b: Dictionary) -> Dictionary:
	var s := a.duplicate()
	for k in b:
		if b[k] is float or b[k] is int:
			s[k] = s.get(k, 0) + b[k]
		elif not s.has(k):
			s[k] = b[k]
	return s


static func _umbenennen(prog: Dictionary, stats: Dictionary, inv: Dictionary, alt: String, neu: String) -> void:
	_schluessel(stats, alt, neu)
	_schluessel(inv, alt, neu)
	for k in prog:
		if prog[k] is Dictionary:
			_schluessel(prog[k], alt, neu)
		if prog[k] is Dictionary or prog[k] is Array:
			_werte(prog[k], alt, neu)


## Reihenfolge bleibt (sie bestimmt das Grundstück am Camp-Rand)
static func _schluessel(d: Dictionary, alt: String, neu: String) -> void:
	if not d.has(alt):
		return
	var kopie := d.duplicate()
	d.clear()
	for k in kopie:
		if k is String and k == neu:
			continue
		d[neu if k is String and k == alt else k] = kopie[k]


## Namen, die als Text gespeichert sind (Rekord von, Foto von, Namensbaum ...)
static func _werte(c, alt: String, neu: String) -> void:
	for k in (c.keys() if c is Dictionary else range(c.size())):
		if c[k] is String and c[k] == alt:
			c[k] = neu
		elif c[k] is Dictionary or c[k] is Array:
			_werte(c[k], alt, neu)


static func selbsttest() -> Array:
	var f := []
	# alter Spielstand mit drei Doppelgängern, Freundin Lina bleibt unberührt
	var prog := {"haus": {"Holzfäller7": {"st": 0}, "Lina": {"st": 1}, "Holzfäller41": {"st": 2}}, "rek": {"fisch": [3, "Holzfäller41"]}, "beute": {"Holzfäller41": {"n": 5}}}
	var stats := {"Holzfäller7": {"baeume": 5}, "Holzfäller41": {"baeume": 90}, "Lina": {"baeume": 200}}
	var inv := {"Holzfäller7": {"melone": 2}, "Holzfäller41": {"melone": 1}}
	wiedererkennen(prog, stats, inv, "Holzfäller93")
	if prog.haus.keys() != ["Lina", "Holzfäller93"] or prog.haus["Holzfäller93"].st != 2 or prog.haus.Lina.st != 1:
		f.append("wirt haus %s" % [prog.haus])
	if stats != {"Holzfäller93": {"baeume": 95}, "Lina": {"baeume": 200}} or inv != {"Holzfäller93": {"melone": 3}}:
		f.append("wirt summe %s %s" % [stats, inv])
	if prog.rek.fisch[1] != "Holzfäller93" or prog.beute["Holzfäller93"].n != 5:
		f.append("wirt namen %s" % [prog])
	# neuer Name im Menü: alles zieht mit; ein schon bekannter Name bleibt, wer er ist
	wiedererkennen(prog, stats, inv, "Adrian")
	if not prog.haus.has("Adrian") or stats.Adrian.baeume != 95 or prog.wirt != "Adrian":
		f.append("wirt umbenannt %s" % [prog])
	wiedererkennen(prog, stats, inv, "Lina")
	if stats.Lina.baeume != 200 or stats.Adrian.baeume != 95:
		f.append("wirt bekannt %s" % [stats])
	return f
