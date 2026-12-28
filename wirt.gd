extends RefCounted
## Update 149: Wem die Welt gehört. Persönliches (Haus, Äxte, Rucksack, Werte) hängt am Spielernamen; heißt der Besitzer
## der Welt heute anders, zieht alles auf den neuen Namen um. Bis 148 gab es ohne getippten Namen bei jedem Start einen
## neuen Zufallsnamen: diese Doppelgänger werden hier wieder ein Holzfäller.

const ZUFALL := "^Holzfäller\\d{1,2}$"
const DATEI := "user://geraet.txt"
const NAME_MAX := 20
## Hier steht nie ein Spieler, aber vielleicht dasselbe Wort (Helfer Kai)
const NIE := ["hw", "bew", "book", "buch", "upg", "welt"]
## Sicher nach Spielern geordnet. Heißt jemand wie ein Wort aus dem Spiel ("holz"), wird sonst nur neben anderen Spielern umbenannt
const TOEPFE := ["haus", "beute", "pst", "begl", "leute", "upg_von", "axt_eq", "look", "rol", "kapitel", "blatt", "forst", "stuehle", "griff", "mond168", "teich168",
	"brief", "gast", "axtwurf", "mitnahme", "streich_aus", "runde_zeit", "exp_wer"]


# ---------------------------------------------------------------- Update 197: Kennung des Geräts
## Jedes Gerät hat eine zufällige Kennung. Nur der Gastgeber bekommt sie zu sehen (netzwelt._kennung). In der Welt steht allein ihr Abdruck:
## {Abdruck: [[Name, getippter Name], ...]}, zuletzt gespielt vorn. Aus dem Abdruck kann niemand die Kennung machen, auch nicht aus einer Kopie der Welt.

static func kennung() -> String:
	var k := FileAccess.get_file_as_string(DATEI).strip_edges() if FileAccess.file_exists(DATEI) else ""
	if not echt(k):
		k = Crypto.new().generate_random_bytes(16).hex_encode()
		var f := FileAccess.open(DATEI, FileAccess.WRITE)
		if f:
			f.store_string(k)
	return k


static func echt(k: String) -> bool:
	return k.length() == 32 and RegEx.create_from_string("^[0-9a-f]{32}$").search(k) != null


static func abdruck(k: String) -> String:
	return ("geraet" + k).sha256_text() if echt(k) else ""


## Geladenes kann von einem Freund kommen
static func geraete_pruefen(g) -> Dictionary:
	var out := {}
	if g is Dictionary:
		for a in g:
			if a is String and a.length() == 64 and g[a] is Array:
				var l: Array = g[a].filter(func(e): return e is Array and e.size() == 2 and e[0] is String and e[1] is String and e[0] != "" and e[0].length() <= NAME_MAX)
				if not l.is_empty():
					out[a] = l
	return out


static func _vergeben(geraete: Dictionary) -> Dictionary:
	var v := {}
	for a in geraete:
		for e in geraete[a]:
			v[e[0]] = true
	return v


## Host: wer ist das? ab = Abdruck ("" = Kennung fehlt oder ist krumm), wunsch = getippter Name, da = wer schon im Spiel ist.
## {name: so heißt er hier, umbenannt: true, wenn seine Sachen mitgezogen sind (dazu alt), frage: der frühere Name, wenn vielleicht nur das Gerät neu ist}
static func ausweis(geraete: Dictionary, prog: Dictionary, stats: Dictionary, inv: Dictionary, ab: String, wunsch: String, da: Array) -> Dictionary:
	var alle: Array = geraete.get(ab, [])
	var meine := alle.filter(func(e): return not e[0] in da)
	for e in meine:
		if e[1] == wunsch or e[0] == wunsch:
			e[1] = wunsch
			alle.erase(e)
			alle.push_front(e)
			return {"name": e[0], "umbenannt": false, "frage": ""}
	var vergeben := _vergeben(geraete)
	var bekannt := _bekannt(prog, stats, inv)
	var frei := not vergeben.has(wunsch) and not wunsch in da
	var name := wunsch
	if not frei or bekannt.has(wunsch) and ab == "":
		var nr := 2
		while true:
			var ende := " %d" % nr
			name = wunsch.left(NAME_MAX - ende.length()) + ende
			if not vergeben.has(name) and not bekannt.has(name) and not name in da:
				break
			nr += 1
	if ab == "":
		return {"name": name, "umbenannt": false, "frage": ""}
	if meine.is_empty() or frei and bekannt.has(wunsch):   # neu hier, oder eine Welt von früher: Der Erste mit dem Namen bekommt, was daran hängt
		geraete[ab] = [[name, wunsch]] + alle
		return {"name": name, "umbenannt": false, "frage": wunsch if name != wunsch and vergeben.has(wunsch) and not wunsch in da else ""}
	var e: Array = meine[0]
	var alt: String = e[0]
	_umbenennen(prog, stats, inv, alt, name)
	for a in geraete:   # auch, wenn derselbe Spieler zwei Geräte hat
		for x in geraete[a]:
			if x[0] == alt:
				x[0] = name
	e[1] = wunsch
	return {"name": name, "umbenannt": true, "frage": "", "alt": alt}


## Host, für sich selbst. Ihm gehört die Welt: Auf einem neuen Gerät bleibt er, wer er dem Namen nach ist
static func gastgeber(geraete: Dictionary, prog: Dictionary, stats: Dictionary, inv: Dictionary, ab: String, ich: String) -> String:
	if not geraete.has(ab):
		wiedererkennen(prog, stats, inv, ich)
		geraete[ab] = [[ich, ich]]
		return ich
	var name: String = ausweis(geraete, prog, stats, inv, ab, ich, []).name
	prog["wirt"] = name
	return name


## Host hat bestätigt: Der neue Name gehört zu jemandem von früher. Was er seitdem gesammelt hat, kommt dazu
static func zusammen(geraete: Dictionary, prog: Dictionary, stats: Dictionary, inv: Dictionary, ab: String, neu: String, alt: String) -> void:
	for topf in [stats, inv]:
		if topf.has(neu):
			topf[alt] = _summe(topf.get(alt, {}), topf[neu])
			topf.erase(neu)
	for k in prog:
		if prog[k] is Dictionary and not k in NIE:
			prog[k].erase(neu)
	for e in geraete.get(ab, []):
		if e[0] == neu:
			e[0] = alt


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
	for topf in [stats, inv, prog.get("beute", {}), prog.get("haus", {}), prog.get("pst", {}), prog.get("leute", {}), prog.get("mitnahme", {})]:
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
	var andere := {}
	if RegEx.create_from_string("^[a-z0-9_]+$").search(alt):
		andere = _bekannt(prog, stats, inv)
		andere.erase(alt)
		andere[""] = true   # nie leer: der Name sieht aus wie ein Wort aus dem Spiel
	_schluessel(stats, alt, neu, {})
	_schluessel(inv, alt, neu, {})
	for k in prog:
		if (prog[k] is Dictionary or prog[k] is Array) and not k in NIE:
			if k in TOEPFE:
				_schluessel(prog[k], alt, neu, {})
			_tief(prog[k], alt, neu, andere)


## "Tom", "Tom|bank", "Tom/3", "p:Tom" (Rathaus) und "haus_Tom" (Gartenzaun)
static func _neu(s: String, alt: String, neu: String, genau: bool) -> String:
	if s == alt:
		return neu if genau else s
	if s.begins_with(alt + "|") or s.begins_with(alt + "/"):
		return neu + s.substr(alt.length())
	for vorn in ["p:", "haus_"]:
		if s == vorn + alt:
			return vorn + neu
	return s


## Reihenfolge bleibt (sie bestimmt das Grundstück am Camp-Rand). andere = leer: immer, sonst nur neben einem dieser Namen
static func _schluessel(d: Dictionary, alt: String, neu: String, andere: Dictionary) -> void:
	var genau: bool = andere.is_empty() or d.keys().any(func(k): return andere.has(k))
	var ziel := {}
	for k in d:
		if k is String and _neu(k, alt, neu, genau) != k:
			ziel[k] = _neu(k, alt, neu, genau)
	if ziel.is_empty():
		return
	var kopie := d.duplicate()
	d.clear()
	for k in kopie:
		if not k in ziel.values():
			d[ziel.get(k, k)] = kopie[k]


## Auch, was weiter innen steht: Rekord von, Foto von, Namensbaum, Stimmen ...
static func _tief(c, alt: String, neu: String, andere: Dictionary) -> void:
	if c is Dictionary:
		_schluessel(c, alt, neu, andere)
	for k in (c.keys() if c is Dictionary else range(c.size())):
		if c[k] is String:
			c[k] = _neu(c[k], alt, neu, andere.is_empty())
		elif c[k] is Dictionary or c[k] is Array:
			_tief(c[k], alt, neu, andere)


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
	f.append_array(_ausweis_test())
	return f


## Update 197: zwei Leute mit demselben Namen, Umbenennen, Welt von früher, krumme und fremde Kennungen
static func _ausweis_test() -> Array:
	var f := []
	var ab := range(5).map(func(i): return abdruck(str(i).repeat(32)))
	var prog := {"haus": {"Wirt": {"st": 1}, "Tom": {"st": 2}, "Lina": {"st": 0}}, "tag_limit": {"n": {"Tom|bank": 2}}, "rathaus": {"st": {"Tom": "huhn"}, "bm": "p:Tom"},
		"kasi": {"st": {"Tom": 3, "Lina": 1}}, "hw": [{"n": "Tom"}], "upg": {"holz": 4}, "wn": {"holz": 7}, "bretter": {"haus_Tom": 1}, "denkmal": [{"w": "Tom"}]}
	var stats := {"Wirt": {"baeume": 9}, "Tom": {"baeume": 50, "holz": 8}, "holz": {"holz": 3}}
	var inv := {"Tom": {"melone": 2}}
	var g := {}
	var da := ["Wirt"]
	var war := prog.duplicate(true)
	if gastgeber(g, prog, stats, inv, ab[0], "Wirt") != "Wirt" or prog.haus != war.haus:
		f.append("ausweis wirt")
	var a := ausweis(g, prog, stats, inv, ab[1], "Tom", da)
	if a.name != "Tom" or a.frage != "" or prog.haus != war.haus:   # Welt von früher: der erste Tom bekommt, was an dem Namen hängt
		f.append("ausweis erster %s" % a)
	var b := ausweis(g, prog, stats, inv, ab[2], "Tom", da + ["Tom"])
	if b.name != "Tom 2" or b.frage != "":
		f.append("ausweis zweiter %s" % b)
	if ausweis(g, prog, stats, inv, ab[2], "Tom", da).name != "Tom 2" or ausweis(g, prog, stats, inv, ab[1], "Tom", da).name != "Tom":
		f.append("ausweis wiedergekommen %s" % g)
	var c := ausweis(g, prog, stats, inv, ab[1], "Max", da)
	if c != {"name": "Max", "umbenannt": true, "frage": "", "alt": "Tom"} or prog.haus.keys() != ["Wirt", "Max", "Lina"] or stats.Max.baeume != 50 or inv != {"Max": {"melone": 2}} \
			or prog.tag_limit.n != {"Max|bank": 2} or prog.rathaus != {"st": {"Max": "huhn"}, "bm": "p:Max"} or prog.kasi.st.Max != 3 or prog.bretter != {"haus_Max": 1} or prog.denkmal[0].w != "Max" or prog.hw[0].n != "Tom":
		f.append("ausweis umbenannt %s %s %s" % [c, prog, stats])
	if ausweis(g, prog, stats, inv, ab[1], "Lina", da).name != "Lina" or not prog.haus.has("Max") or ausweis(g, prog, stats, inv, ab[1], "Max", da).name != "Max":
		f.append("ausweis zwei Leute an einem Gerät %s" % g)
	var d := ausweis(g, prog, stats, inv, ab[3], "Max", da)
	if d.name != "Max 2" or d.frage != "Max":
		f.append("ausweis neues Gerät %s" % d)
	stats["Max 2"] = {"baeume": 1}
	zusammen(g, prog, stats, inv, ab[3], "Max 2", "Max")
	if stats.Max.baeume != 51 or stats.has("Max 2") or ausweis(g, prog, stats, inv, ab[3], "Max", da).name != "Max":
		f.append("ausweis bestätigt %s" % g)
	if ausweis(g, prog, stats, inv, "", "Max", da).name != "Max 2" or ausweis(g, prog, stats, inv, "", "Wirt", da).name != "Wirt 2" or abdruck("xyz") != "" or abdruck("G".repeat(32)) != "":
		f.append("ausweis krumme Kennung")
	# Ein Name wie ein Wort aus dem Spiel nimmt beim Umbenennen nichts anderes mit
	if ausweis(g, prog, stats, inv, ab[4], "holz", da).name != "holz" or ausweis(g, prog, stats, inv, ab[4], "Ole", da).name != "Ole":
		f.append("ausweis holz")
	if prog.upg != {"holz": 4} or prog.wn != {"holz": 7} or stats.Ole.holz != 3 or stats.Max.holz != 8:
		f.append("ausweis wort %s %s" % [prog, stats])
	if gastgeber(g, prog, stats, inv, abdruck("a".repeat(32)), "Wirt") != "Wirt" or gastgeber(g, prog, stats, inv, ab[0], "Chef") != "Chef" or not prog.haus.has("Chef") or prog.wirt != "Chef":
		f.append("ausweis wirt neues Gerät %s" % prog)
	if geraete_pruefen({"x": 1, ab[0]: [["A", "A"], 3, ["", ""]], ab[1]: "b"}) != {ab[0]: [["A", "A"]]} or not echt(kennung()) or kennung() != kennung():
		f.append("ausweis laden")
	return f
