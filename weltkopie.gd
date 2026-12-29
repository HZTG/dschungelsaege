extends RefCounted
## Update 158: Kopien von Welten. Jede Welt trägt in prog.welt eine feste Nummer (id) und ihre Linie: für jedes Mal
## Aufmachen [Zufallswort, wie oft gespeichert]. Daran sieht man, ob ein Stand den anderen fortsetzt oder ob beide
## getrennt weitergegangen sind. Kopien von Freunden liegen in user://kopien:
##   <id>.json = spielbar, <id>.neu.json = andere Fassung, der Spieler muss wählen, <id>.alt<Zeit>.json = aufgehoben
## Was übers Netz kommt, ist fremd: nur JSON (keine Objekte), feste Höchstgrößen, jede Angabe wird geprüft.

const SPEICHER := preload("res://speicher.gd")   # schreibt und liest alle Weltdateien
const WELTEN := preload("res://welten.gd")
const MAX_GEPACKT := 3 * 1024 * 1024
const MAX_ROH := 24 * 1024 * 1024
const MAX_KOPIEN := 8       # ungespielte Kopien, die älteste fliegt raus
const MAX_LINIE := 60
const MAX_ALT := 3
const MAX_ZONE := 25
const WER := "user://netz_wer.txt"
## So müssen die Angaben aussehen, mit denen das Spiel gleich beim Laden rechnet (_passt). Eine Zahl über 0 ist die Obergrenze,
## [x] = beliebig viele wie x, [x, y] = genau diese zwei, {"*": x} = alle Werte wie x. Was fehlt, ist in Ordnung.
## static var statt const, was Hintergrund-Aufgaben lesen: feste Listen sind in Godot 4.4 nicht fadensicher (falsche Werte, Absturz)
static var KAMMER := {"h": [1, 1, 1, 1], "s": 4, "z": ""}
static var FORM := {
	"insel": {"teil": 5, "holz": 0, "schlag": 0, "farbe": 5, "bug": 3, "wer": {"*": 0}, "da": 1, "ziel": 20, "baum": 0, "scheit": 0, "feuer": [1, 1, 1], "licht": [1, 1, 1], "tanz": 1, "hallo": 1, "funde": [20], "luft": 3, "burg": 0, "hw": {"tag": 0, "art": 5, "n": 99, "f": 63, "ok": 1}},
	"spaet": {"wd": {"*": [0, [0]]}, "kn": {"*": 1}, "zier": {"*": {"da": [7], "an": 0}}},
	"runde": {"plan": [""], "an": [""], "ge": [""], "wild": 1, "orte": [["", 25]]},
	"affendorf": {"q": 3, "holz": 0, "baby": "", "hut": [0, "", 500], "quatsch": [7], "tat": {"*": {"*": 0}}},
	"zf": {"*": [0, 0, 0]}, "eigene_lieder": [{"t": "", "by": "", "i": 40, "n": [256]}], "hackmusik": {"*": ""}, "stuehle": {"*": [0, 0, 0]}, "gast": {"*": 0}, "moosi": {"n": 0},
	"quest": {"z": 25, "n": 0, "k": 0, "a": 5, "b": 10, "soll": 0, "mal": 3}, "pfad": {"jid": 0, "p": 0, "got": 10, "s": 0}, "gross": {"day": "", "n": 0, "have": 0}, "auf": [{"k": "", "z": 25, "i": "", "n": 0, "have": 0}],
	"schneeball": {"w": 0, "l": 0, "neu": 1}, "rodeln": {"rek": [0, ""], "neu": 1}, "kuerbisball": {"sp": 0, "w": 0}, "flagge": {"px": "", "an": 1, "wer": ""}, "fotowett": {"w": 0, "ein": [{"id": 0, "von": "", "p": [10, 10, 10]}], "herz": {"*": 0}, "sieg": [{"id": 0, "von": "", "th": 0, "p": 0}]},
	"winter": {"fang": {"*": 0}, "stoepsel": 0, "lob": 0, "dackel": [0, ""], "schnecke": 0, "iglu": 24, "bob": [0, ""], "hockey": {"n": 0, "v": 0, "r": 3}},
	"kur": {"enten": 12, "bad": {"*": 0}, "eule": {"*": 0}, "rennen": {"t": 0, "s": 0, "x": [0, 0, 0], "wer": {"*": 2}, "tag": 0, "sieg": 3}, "trainer": {"*": 0}, "turnen": [0, ""], "kissen": {"*": 0}, "huhn": {"*": 0}, "tuch": [14, ""], "platsch": [30, ""]},   # Runde 219: Bad Schnarch
	"kuller": {"limbo": [0, ""], "satz": [[19], [19], ""], "post": 0, "bild": ["", 25, ""], "gemalt": 0, "kuh": [0, "", 0], "teil": {"*": 0}, "wagen": {"*": [5]}, "pokal": {"*": [0, 0, 0]}, "zeit": {"*": 0}, "geist": {"*": [0, [5], "", 4000]}}, "ufo": {"t": 0, "n": 0},
	"spass169": {"da": [""], "t": 0}, "witz": {"n": 0, "s": 0}, "teich168": {"*": 0}, "fern": {"*": {"*": 0}}, "sternaffe": {"n": 0, "a": 63, "wer": ""}, "versteck": {"*": 0}, "domino214": [0.0], "stiefel214": [0], "knochen": {"z": [25], "n": 12, "f": "", "p": 0}, "traum": {"n": 0, "m": 0}, "riesenei": {"s": 10, "o": 5, "tag": 0, "da": 1, "n": 0, "w": {"*": 0}}, "sterne": 0, "abenteuer": [""], "flasche": {"n": 0, "b": [0], "frage": 0, "tag": 0, "ph": "", "von": ""}, "drachen": {"m": {"*": ""}, "rek": [0, ""]}, "ruhe": {"fig": [0]}, "mond168": {"*": 0}, "karaoke": {"*": [0, ""]}, "bowling": {"rek": [0, ""]}, "kasi": {"w": 0, "l": 0, "hut": "", "tag": 0, "zul": [""], "st": {"*": 0}}, "tauziehen": {"w": 0, "l": 0},
	"geschenke": [{"to": "", "from": "", "item": "", "n": 999}], "da": {"*": {"t": 0, "e": {"b": 0, "h": 0, "z": MAX_ZONE, "l": 0, "m": 0, "w": 300, "f": {"*": 0}}}},
	"heute": {"d": 0, "ziele": [["", 0, 0]], "n": {"*": 0}, "da": [""], "besuch": [0]}, "quests": [{"type": "", "goal": 0, "have": 0, "reward": 0}],
	"bandname": "", "bandzugabe": 0, "bandgesicht": {"*": [8, 11, 11]}, "bandzettel": {"n": 0, "rad": 0}, "bandaxt": {"*": 0}, "bandsprung": {"*": 0}, "bandduell": {"s": 0, "n": 0}, "bandvertrag": {"i": 7, "n": 0, "rest": 0, "alt": [7]}, "bandgross": {"s": 5, "o": 0, "tag": 0, "wer": "", "w": {"*": 0}},   # Runde 219
	"bandheld": {"*": [["", 5, 0, 125]]}, "klangholz": [25], "goldplatten": {"*": [""]}, "strasse": {"z": [25], "n": 0}, "bandkampf": {"*": 0}, "vogelband": {"r": 0, "f": 0, "n": 0}, "inselkonzert": {"l": [0], "n": 0, "b": 5, "ein": [0], "zug": ""}, "bandtour": {"n": {"*": 0}, "l": {"*": ""}}, "bandbuch": {"s": {"*": [20]}}, "banddschungel": {"*": [11]}, "bandkleid": {"*": 8}, "bandmehr": {"chor": {"*": 0}, "regen": 0, "film": {"*": [5]}, "frage": {"*": [0, ""]}}, "bandshow": {"w": {"*": [0, ""]}, "r": 0}, "waldlied": {"g": [25], "b": 6}, "wunschabend": {"n": 0, "g": [[7, "", 1]], "da": [7], "froh": 0}, "bandhut": [0, 0], "tageslohn": {"tag": "", "da": [""]}, "konzert": {"s": {"*": [5, ""]}, "hin": 5, "r": 0, "zug": "", "zn": 0, "zh": 0, "alt": {"*": 25}}, "konzert_lauf": {"ph": "", "seit": 0, "stim": 1, "kap": 4, "n": 3, "insel": 1, "lieder": [0], "pause": 0, "ms": 0, "schluss": 5},
	"nebel_lauf": {"rest": 0, "st": 5, "wahl": [""], "k": [""], "auf": 1, "geld": 1, "da": [""], "b": [[0, 0, 1]]},
	"waechter_kampf": {"z": 25, "hp": 1, "acc": 0, "n": 0, "art": "", "t": 0, "fehlt": 0, "weg": 0, "orte": [[0, 0, 0]], "x": [0], "knoten": [[0, 0, 0, 1, 1]]}, "bandsuche": {"da": [5], "aus": [5], "o": {"*": [0, 0, 0]}},
	"teamtag": {"team": {"*": 1}, "z": [[0], [0]], "n": [0, 0], "schief": [0, 0], "deko": [0, 0], "siege": [0, 0]},
	"auftrag": {"ph": "", "l": [["", 0, [0]]], "rat": {"*": {"*": 0}}, "ende": [["", 0, 0, 0]]},
	"tagesgabe": {"tag": "", "ding": "", "n": 2, "wer": [""], "geld": 0},
	"tapir": {"n": 0, "x": 0, "z": 0}, "begl": {"*": {"a": "", "g": 0, "f": 0, "n": "", "ue": {"*": 0}}}, "tierbuch": {"*": {"von": "", "n": 0}}, "klatsch": {"tag": 0, "alt": {}, "zeilen": [""]},
	"campfilm": {"t": {"*": [0, 0]}}, "waldradio": {"tag": 0, "lief": 0, "alt": {"*": {"*": 0}}, "pz": {"*": {"*": 0}}},
	"andenken": {"o": 3, "f": 1, "m": 1, "fest": [""]},
	"mieter": {"*": [3, 0, 0]},
	"bettbaum": {"*": {"tag": 0, "n": 0, "w": 0}},
	"fundbuero": {"h": [[0]], "i": {"*": 0}, "frag": {"*": 0}},
	"schmuck": {"*": ""}, "schmuck_da": [""],
	"sondertag": {"tag": 0, "art": "", "vor": 0, "n": 0, "wer": {"*": 0}, "wahl": 1, "morgen": ""},
	"hoehle": {"f": 1, "wer": {"*": 1}},
	"schatten": {"w": 0, "st": {"*": [0]}, "tag": 0,
"mal": 0, "eigen": {"*": [{"n": 7, "e": 5, "b": [[7, 17, 9, 9, 5]]}]}},
	"wasch": {"look": {"*": 0}, "funde": 0, "leine": 0, "feier": 0, "kerzen": 5, "ktag": 0, "feste": 0, "raub": 0, "raube": 0},   # Update 217: Ronnys Bude
	"rudi": {"k": 13, "ok": 1, "tag": 0, "n": 0, "m": [0], "l": [[0, 0]], "wer": {"*": 0}, "b": 0, "v": 0, "pf": "", "von": "", "o": [0]}, "eis": {"*": [""]}, "quatsch": {"tag": 0, "akt": "", "n": {"*": 0}, "ges": [""], "aus": [""], "stag": 0, "strafe": "", "star": ""}, "erfinder": {"p": {"*": ""}, "n": 0, "tag": 0}, "pizza": {"tag": 0, "ok": 1, "b": [""], "n": 0}, "flohzirkus": {"*": [0]}, "chamaeleon": {"tag": 0, "x": 0, "z": 0, "r": 0, "art": "", "wer": [""], "n": {"*": 0}},
	"antwort": {"*": {"*": [2, 0, 1]}},   # Runde 219
	"zank": {"tag": 0, "s": 0, "wer": ""},
	"scheuche": {"wer": "", "sk": 0, "hut": 0, "n": 0, "tag": 0},
	"emma": {"*": 9}, "wummbo": {"n": 0}, "affenteam": {"l": 5, "p": 0}, "affenurlaub": {"s": 4, "k": 0},
	"tiername": {"*": ""}, "tierton": {"*": [["", ""]]},
	"fest217": {"tag": 0, "bis": 6, "art": "", "wer": {"*": 0}},   # Runde 217
	"verr219": {"*": {"*": 0}},   # Runde 219
	"wald216": {"*": {"*": 0}}, "neu216": [""], "fotoraetsel": {"id": 0, "von": "", "p": [0, 0], "b": [0, 0, 0], "tag": "", "gef": ""}, "affenwurf": {"b": {"*": 0}, "w": ["", 0]}, "wackelturm": {"r": ["", 0], "h": {"*": 0}}, "schnecken": {"*": 0}, "kapimehr": {"bau": 1, "an": [""]},
	"tagding": {"tag": 0, "art": "", "x": 0, "z": 0, "r": 0, "vor": [""]},
	"zeitkapsel": {"*": {"i": 5, "item": "", "text": "", "tag": 0, "zone": 0, "baeume": 0}},
	"pakete": [{"id": 0, "von": "", "fuer": "", "item": "", "text": "", "farbe": 3}],
	"tiefe": {"tag": 0, "dran": 5, "tief": 0, "fund": [""], "k": [KAMMER, KAMMER, KAMMER, KAMMER, KAMMER]}, "grossmom": {"t": 0, "letzt": "", "kommt": "", "n": {"*": 0}},
	"exp_wer": {"*": 0}, "runde_zeit": {"*": 0}, "geraete": {"*": [["", ""]]},
	"haus": {"*": {"st": 3, "holz": 0, "m": {"*": 0}, "f": {"*": [0]}}},
	"hochzeit": {"paare": [{"a": "", "b": "", "tag": 0, "fest": 0}], "camp": {"i": 2, "ba": 5, "bl": 63, "ga": 7, "ho": 8, "tag": 0, "n": 0}},
	"dackel": {"tag": 0, "sp": 3, "hu": 7, "raus": 31, "gel": 1, "n": 0},
	"stube": {"*": {"auf": 1, "tag": 0, "mt": 0, "mn": 0, "zt": 0, "zs": 5, "sk": 0, "st": 0}},
	"look": {"*": preload("res://lookliste.gd").form()}, "look_da": {"*": [""]},
	"riesen217": {"n": 0, "art": 3, "zone": 25, "x": 0, "z": 0, "ry": 0, "ph": 2, "an": 1, "tag": 0, "alter": 0, "k": 15, "zz": 2, "d": {"h": [2], "s": 0, "f": 1}},
	"malaxt": {"*": [16777215, 16777215, 16777215, 8, 16777215]}, "beute": {"*": {"a": [{"id": 0, "m": 39, "s": 4, "z": 0, "st": 0, "w": 0, "t": {"*": 0}, "gast": 1}], "eq": 0, "n": 0, "opa_n": {"*": 0}}},
}

static var ordner := "user://kopien"
static var _ich := ""
static var _re_id := RegEx.create_from_string("^[0-9a-f]{16}$")
static var _merker := {}    # Datei -> [Änderungszeit, Kopfdaten]


static func _hex(n: int) -> String:
	return Crypto.new().generate_random_bytes(n).hex_encode()


## Zufallswort dieses Rechners, damit der Host einen Rückkehrer sicher erkennt (Namen kann jeder tippen)
static func ich() -> String:
	if _ich == "":
		_ich = FileAccess.get_file_as_string(WER).strip_edges() if FileAccess.file_exists(WER) else ""
		if not _re_id.search(_ich):
			_ich = _hex(8)
			var f := FileAccess.open(WER, FileAccess.WRITE)
			if f:
				f.store_string(_ich)
	return _ich


# ---------------------------------------------------------------- Kopfdaten im Spielstand

static func _zahl(x) -> bool:
	return (x is float or x is int) and is_finite(float(x)) and float(x) >= 0.0


static func kopf_ok(w) -> bool:
	if not w is Dictionary or not w.get("id") is String or _re_id.search(w.id) == null:
		return false
	if not w.get("linie") is Array or w.linie.is_empty() or w.linie.size() > MAX_LINIE:
		return false
	for e in w.linie:
		if not e is Array or e.size() != 2 or not e[0] is String or e[0].length() != 8 or not _zahl(e[1]):
			return false
	for k in ["von", "gruender", "wer"]:
		if not w.get(k) is String or w[k].length() > 20:
			return false
	return _zahl(w.get("zeit"))


## Host macht die Welt auf. true = zuletzt hat sie ein anderer Rechner gespielt
static func anfang(prog: Dictionary, name: String) -> bool:
	if not kopf_ok(prog.get("welt")):
		prog["welt"] = {"id": _hex(8), "linie": [], "zeit": 0.0, "gruender": name.left(20), "von": name.left(20), "wer": ich()}
	var w: Dictionary = prog.welt
	var fremd: bool = w.wer != ich()
	w.linie.append([_hex(4), 0])
	w.linie = w.linie.slice(-MAX_LINIE)
	w.von = name.left(20)
	w.wer = ich()
	return fremd


static func weiter(prog: Dictionary) -> void:
	var w: Dictionary = prog.welt
	w.linie[-1][1] = int(w.linie[-1][1]) + 1
	w.zeit = Time.get_unix_time_from_system()


static func _enthaelt(linie: Array, e: Array) -> bool:
	for x in linie:
		if x[0] == e[0]:
			return int(x[1]) >= int(e[1])
	return false


## "gleich", "neuer" (b setzt a fort), "aelter" (a setzt b fort) oder "streit" (beide getrennt weitergespielt)
static func vergleich(a: Dictionary, b: Dictionary) -> String:
	var ab := _enthaelt(b.linie, a.linie[-1])
	var ba := _enthaelt(a.linie, b.linie[-1])
	return "gleich" if ab and ba else "neuer" if ab else "aelter" if ba else "streit"


# ---------------------------------------------------------------- Packen und Prüfen (läuft im Neben-Thread)

static func packen(text: String) -> PackedByteArray:
	return text.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)


## Spielstand als Dictionary oder {} wenn irgendetwas daran nicht stimmt
static func pruefen(text: String) -> Dictionary:
	var d: Dictionary = SPEICHER.pruefen(text)
	if d.is_empty() or int(d.get("version", 0) if _zahl(d.get("version")) else 0) != 4 or not d.get("prog") is Dictionary or not kopf_ok(d.prog.get("welt")):
		return {}
	for k in ["money", "tool", "bag", "mill", "zone", "time", "trees"]:
		if not _zahl(d.get(k)):
			return {}
	if d.prog.has("weltname") and not d.prog.weltname is String or d.prog.has("spielzeit") and not _zahl(d.prog.spielzeit):
		return {}
	if int(d.zone) < 1 or int(d.zone) > MAX_ZONE or not d.get("felled") is String:
		return {}
	for k in ["stats", "inv", "talents"]:
		if not d.get(k) is Dictionary:
			return {}
	for k in ["helpers", "trophies", "pieces"]:
		if not d.get(k) is Array:
			return {}
	return d if _passt(d.prog, FORM) else {}


static func _passt(v, m) -> bool:
	if m is Dictionary:
		return v is Dictionary and v.keys().all(func(k): return _passt(v[k], m["*"]) if m.has("*") else not m.has(k) or _passt(v[k], m[k]))
	if m is Array:
		return v is Array and (v.all(func(x): return _passt(x, m[0])) if m.size() == 1 else v.size() == m.size() and range(m.size()).all(func(i): return _passt(v[i], m[i])))
	if m is String:
		return v is String
	return (v is float or v is int) and is_finite(float(v)) and (m == 0 or _zahl(v) and v <= m)


## Für Tests: an welchen Stellen passt der Spielstand nicht zur Form? (Update 213: "geld" stand auf höchstens 1, da nahm kein Freund mehr eine Kopie an)
static func falsch(v, m, wo := "prog") -> Array:
	if _passt(v, m):
		return []
	var f := []
	if v is Dictionary and m is Dictionary:
		for k in v:
			if m.has("*") or m.has(k):
				f.append_array(falsch(v[k], m["*"] if m.has("*") else m[k], wo + "/" + str(k)))
	return f if not f.is_empty() else ["%s = %s" % [wo, str(v).left(80)]]


## Datei samt früheren Ständen und Bild weg
static func _loeschen(pfad: String) -> void:
	for p in [pfad, pfad + ".tmp", pfad + ".kaputt", WELTEN.bild_pfad(pfad)] + range(1, SPEICHER.VORWELT + 1).map(func(n): return SPEICHER.alt(pfad, n)):
		SPEICHER._weg(p)


static func _dateien() -> PackedStringArray:
	return DirAccess.get_files_at(ordner) if DirAccess.dir_exists_absolute(ordner) else PackedStringArray()


## Wo liegt die Welt mit dieser Nummer schon? orte = die eigenen Welten
static func finde(id: String, orte: Array) -> String:
	for p in orte:
		if kopf(p).get("id", "") == id:
			return p
	var p := "%s/%s.json" % [ordner, id]
	return p if SPEICHER.gibt_es(p) else ""


## Eine Fassung aufheben (Kopie), die ältesten fliegen raus
static func aufheben(id: String, pfad: String) -> bool:
	var d: Dictionary = SPEICHER.lesen(pfad).daten
	if d.is_empty():
		return false
	var t := int(Time.get_unix_time_from_system())
	while FileAccess.file_exists("%s/%s.alt%d.json" % [ordner, id, t]):
		t += 1
	if not SPEICHER.schreiben("%s/%s.alt%d.json" % [ordner, id, t], JSON.stringify(d)):
		return false
	var alte := Array(_dateien()).filter(func(f): return f.begins_with(id + ".alt") and f.ends_with(".json"))
	var selbst := alte.filter(func(f): return kopf("%s/%s" % [ordner, f]).get("wer", "") == ich())
	alte = alte.filter(func(f): return not f in selbst)
	alte.sort()
	for f in alte.slice(0, maxi(0, alte.size() - MAX_ALT)) + selbst.slice(0, maxi(0, selbst.size() - MAX_ALT)):  # getrennt gezählt: fremde verdrängen nie eigene
		_loeschen("%s/%s" % [ordner, f])
	return true


## Eine Kopie ist angekommen. Antwort: "neu", "neuer", "gleich", "aelter", "streit" oder "schlecht"
static func ablegen(roh: PackedByteArray, id: String, sha: PackedByteArray, orte: Array) -> String:
	if roh.is_empty() or roh.size() > MAX_GEPACKT:
		return "schlecht"
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(roh)
	if hc.finish() != sha or roh.size() < 18 or roh[0] != 0x1f or roh[1] != 0x8b or roh.decode_u32(roh.size() - 4) > MAX_ROH:
		return "schlecht"
	var text := roh.decompress_dynamic(MAX_ROH, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	var d := pruefen(text)
	# Wer hostet, steht selbst als Letzter drin. Mit unserer Kennung wäre es gefälscht und würde alte Fassungen verdrängen.
	if d.is_empty() or d.prog.welt.id != id or d.prog.welt.wer == ich():
		return "schlecht"
	DirAccess.make_dir_recursive_absolute(ordner)
	var pfad := finde(id, orte)
	var neu := "%s/%s.neu.json" % [ordner, id]
	if pfad == "":
		if not SPEICHER.schreiben("%s/%s.json" % [ordner, id], text):
			return "schlecht"
		_aufraeumen(id)
		return "neu"
	var w := kopf(pfad)
	var wie := vergleich(w, d.prog.welt) if not w.is_empty() else "neuer"
	if wie == "neuer":
		if w.get("wer", "") == ich():  # selbst gespielt: die alte Fassung bleibt liegen
			if not aufheben(id, pfad):
				return "schlecht"
			SPEICHER.festhalten(pfad)
		if not SPEICHER.schreiben(pfad, text):
			return "schlecht"
	elif wie == "streit":
		var da := kopf(neu)
		if not da.is_empty() and vergleich(da, d.prog.welt) == "streit":
			aufheben(id, neu)
		if not SPEICHER.schreiben(neu, text):
			return "schlecht"
	return wie


static func _aufraeumen(behalten: String) -> void:
	var l := []
	for f in _dateien():
		if f.length() == 21 and f.ends_with(".json") and not f.begins_with(behalten):
			var w := kopf("%s/%s" % [ordner, f])
			if not w.is_empty() and w.wer != ich():
				l.append([float(w.zeit), f])
	l.sort()
	for e in l.slice(0, maxi(0, l.size() + 1 - MAX_KOPIEN)):
		_loeschen("%s/%s" % [ordner, e[1]])


# ---------------------------------------------------------------- Fürs Menü

## Kopfdaten einer Datei mit Zone und Geld, {} wenn sie keine Welt mit Nummer ist
static func kopf(pfad: String) -> Dictionary:
	if not SPEICHER.gibt_es(pfad):
		return {}
	var stand := [FileAccess.get_modified_time(pfad) if FileAccess.file_exists(pfad) else 0]
	if _merker.has(pfad) and _merker[pfad][0] == stand and stand[0] > 0 and Time.get_unix_time_from_system() - stand[0] > 2:
		return _merker[pfad][1]
	var d: Dictionary = SPEICHER.lesen(pfad).daten
	var w := {}
	if d.get("prog") is Dictionary and kopf_ok(d.prog.get("welt")):
		w = d.prog.welt.duplicate(true)
		w.merge(WELTEN.kurz(d).merged({"zeit": w.zeit}, true), true)
		for k in ["von", "gruender"]:
			w[k] = SPEICHER.spieler_name(w[k])
		w.zone = clampi(w.zone, 1, MAX_ZONE)
	_merker = _merker.merged({pfad: [stand, w]}, true)
	return w


## [{pfad, id, w (Kopfdaten), neu (Pfad oder ""), alt (Pfad oder ""), eigen}]: Kopien von Freunden und eigene Welten mit zweiter Fassung
static func liste(orte: Array) -> Array:
	var out := []
	var da := _dateien()
	for p in orte + Array(da).filter(func(f): return f.length() == 21 and f.ends_with(".json")).map(func(f): return "%s/%s" % [ordner, f]):
		if not p in orte or not da.is_empty():
			var w := kopf(p)
			if w.is_empty():
				continue
			var e := {"pfad": p, "id": w.id, "w": w, "neu": "", "alt": "", "eigen": p in orte}
			for f in da:  # sortiert: die jüngste aufgehobene Fassung gewinnt
				if f == w.id + ".neu.json":
					e.neu = "%s/%s" % [ordner, f]
				elif f.begins_with(w.id + ".alt") and f.ends_with(".json"):
					e.alt = "%s/%s" % [ordner, f]
			if not e.eigen or e.neu != "" or e.alt != "":
				out.append(e)
	return out


## Der Spieler hat gewählt. andere = Pfad der zweiten Fassung; nimm = true: sie wird die Welt. Nichts geht verloren.
static func waehlen(id: String, pfad: String, andere: String, nimm: bool) -> bool:
	if nimm:
		var text := JSON.stringify(SPEICHER.lesen(andere).daten)
		if pruefen(text).is_empty() or not aufheben(id, pfad):
			return false
		SPEICHER.festhalten(pfad)
		if not SPEICHER.schreiben(pfad, text):
			return false
	elif andere.ends_with(".neu.json") and not aufheben(id, andere):
		return false
	if nimm or andere.ends_with(".neu.json"):
		_loeschen(andere)
	return true


# ---------------------------------------------------------------- Selbsttest

static func _probe(prog: Dictionary, geld: float) -> String:
	return JSON.stringify({"version": 4, "money": geld, "tool": 1, "bag": 0, "mill": 0, "zone": 2, "time": 5, "trees": 9, "felled": "", "stats": {}, "inv": {}, "talents": {}, "helpers": [], "trophies": [], "pieces": [], "prog": prog})


static func _senden(text: String, id: String, orte: Array) -> String:
	var roh := packen(text)
	return ablegen(roh, id, _sha(roh), orte)


static func _sha(roh: PackedByteArray) -> PackedByteArray:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(roh)
	return hc.finish()


static func selbsttest() -> Array:
	var f := []
	var echt := ordner
	ordner = "user://kopien_probe"
	DirAccess.make_dir_recursive_absolute(ordner)
	for d in _dateien():
		DirAccess.remove_absolute("%s/%s" % [ordner, d])
	var host := {}
	anfang(host, "Adrian")
	host.welt.wer = "bbbbbbbbbbbbbbbb"
	weiter(host)
	var id: String = host.welt.id
	var eigen := "%s/eigene.json" % ordner
	SPEICHER.schreiben(eigen, _probe(host, 10.0))
	# Gast bekommt die Kopie, dieselbe noch einmal, dann eine neuere
	var erg := [_senden(_probe(host, 10.0), id, []), _senden(_probe(host, 10.0), id, [])]
	weiter(host)
	erg.append(_senden(_probe(host, 20.0), id, []))
	if erg != ["neu", "gleich", "neuer"]:
		f.append("Weltkopie: Ablegen %s" % [erg])
	# Gast macht weiter, der Host auch: Streit, beide Fassungen bleiben erhalten
	var gast: Dictionary = host.duplicate(true)
	gast.welt.wer = "aaaaaaaaaaaaaaaa"
	if not anfang(gast, "Tom") or vergleich(host.welt, gast.welt) != "neuer":
		f.append("Weltkopie: Fortsetzung nicht erkannt")
	gast.welt.wer = "aaaaaaaaaaaaaaaa"
	weiter(gast)
	weiter(host)
	SPEICHER.schreiben(eigen, _probe(host, 30.0))
	if _senden(_probe(gast, 99.0), id, [eigen]) != "streit":
		f.append("Weltkopie: getrennte Stände nicht erkannt")
	var l := liste([eigen])
	var e: Dictionary = l[0] if not l.is_empty() else {}
	if e.get("neu", "") == "" or not e.get("eigen", false):
		f.append("Weltkopie: Frage fehlt %s" % [l])
	elif not waehlen(id, eigen, e.neu, true) or int(kopf(eigen).get("geld", 0)) != 99 or int(kopf(liste([eigen])[0].alt).get("geld", 0)) != 30:
		f.append("Weltkopie: Auswahl verliert einen Stand")
	# Viele fremde Fassungen verdrängen keine eigene, und keiner gibt sich als dieser Rechner aus
	for x in _dateien():
		DirAccess.remove_absolute("%s/%s" % [ordner, x])
	var ich_prog := {}
	anfang(ich_prog, "Ich")
	weiter(ich_prog)
	var iid: String = ich_prog.welt.id
	SPEICHER.schreiben(eigen, _probe(ich_prog, 77.0))
	if _senden(_probe(ich_prog, 1.0), iid, [eigen]) != "schlecht":
		f.append("Weltkopie: eigene Kennung von fremd angenommen")
	aufheben(iid, eigen)
	for i in 6:
		var fremd: Dictionary = ich_prog.duplicate(true)
		fremd.welt.linie = [[_hex(4), 1]]
		fremd.welt.wer = "cccccccccccccccc"
		_senden(_probe(fremd, float(i)), iid, [eigen])
	var alle := Array(_dateien()).filter(func(d): return d.begins_with(iid + ".alt") and d.ends_with(".json"))
	if alle.size() != MAX_ALT + 1 or not alle.any(func(d): return int(kopf("%s/%s" % [ordner, d]).geld) == 77):
		f.append("Weltkopie: eigene Fassung verdrängt %s" % [alle])
	# Fremder Müll kommt nicht durch
	var roh := packen(_probe(host, 1.0))
	var falsch := host.duplicate(true)
	falsch.welt.id = "../../spielstand"
	var bombe := PackedByteArray()
	bombe.resize(MAX_ROH + 1000)
	bombe = bombe.compress(FileAccess.COMPRESSION_GZIP)
	for x in [[roh, id, _sha(PackedByteArray([1]))], [packen("[1,2]"), id, _sha(packen("[1,2]"))], [packen(_probe(falsch, 1.0)), falsch.welt.id, _sha(packen(_probe(falsch, 1.0)))],
			[packen(_probe({}, 1.0)), id, _sha(packen(_probe({}, 1.0)))], [bombe, id, _sha(bombe)]]:
		if ablegen(x[0], x[1], x[2], []) != "schlecht":
			f.append("Weltkopie: Müll angenommen")
	if not _passt({"insel": {"feuer": [1.0, 0, 0], "neu": "x"}, "eigene_lieder": [], "affendorf": {"hut": [-1, "Tom", 4.0]}, "bandsuche": {"da": range(load("res://bandsuche.gd").LEUTE.size())}, "tagesgabe": {"tag": "2026-12-24", "ding": "kokos", "n": 2, "wer": ["Tom"], "geld": 24.0}, "zank": {"tag": 3, "s": 41.5, "wer": "Tom"}}, FORM):
		f.append("Weltkopie: gute Welt abgelehnt")
	for x in [{"insel": {"feuer": 5}}, {"insel": {"teil": 99}}, {"insel": {"licht": [1]}}, {"runde": []}, {"stuehle": {"Tom": [1]}}, {"eigene_lieder": [{"n": [60, 2e9, 1]}]}, {"begl": {"Tom": 5}}, {"moosi": {"n": NAN}}, {"tiefe": {"k": []}}, {"beute": {"Tom": {"a": [{"m": 99}]}}}]:
		if _passt(x, FORM):
			f.append("Weltkopie: krumme Welt angenommen %s" % [x])
	for d in _dateien():
		DirAccess.remove_absolute("%s/%s" % [ordner, d])
	DirAccess.remove_absolute(ordner)
	ordner = echt
	return f
