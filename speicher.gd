extends RefCounted
## Update 158 Spielstand-Dateien: das Einzige, was Weltdateien schreibt, liest und zurückholt.
## Aufbau: <pfad> ist der neueste Stand (JSON wie immer), <pfad>.alt1 bis .alt4 sind die Stände davor, <pfad>.tmp ist gerade
## im Schreiben, <pfad>.kaputt der letzte unlesbare. Alle zusammen: die letzten fünf Stände einer Welt.
## alt1 ist immer das vorige Speichern. Nach hinten rückt nur, was mindestens ABSTAND auseinander liegt, sonst wären bei
## 30 Sekunden Speicher-Takt alle fünf Stände gleich.

const ALTE := 4                # dazu der neueste: fünf
const ABSTAND := 600           # Sekunden
const VORWELT := 5             # <pfad>.alt5: die Welt vor dem letzten "Neu anfangen", rückt nie weg
const NAME_LANG := 24


static func alt(pfad: String, n: int) -> String:
	return "%s.alt%d" % [pfad, n]


## Spielstand als JSON. Eine einzige Rechnung ohne Ergebnis (nan, inf) machte sonst die ganze Datei unlesbar,
## und nach 40 Minuten auch alle früheren Stände.
static func als_text(stand: Dictionary) -> String:
	var text := JSON.stringify(stand)
	for vorn in [":", ",", "["]:
		for w in ["nan", "inf", "-inf"]:
			if text.contains(vorn + w):
				push_error("Spielstand: Zahl ohne Wert (%s) nahe %s" % [w, text.substr(maxi(0, text.find(vorn + w) - 60), 70)])
				return RegEx.create_from_string("(?<=[:,\\[])(-?)inf(?=[,\\]}])").sub(
					RegEx.create_from_string("(?<=[:,\\[])-?nan(?=[,\\]}])").sub(text, "0.0", true), "${1}1e300", true)
	return text


## Schreibt daneben, liest zur Kontrolle zurück und tauscht erst dann. false: der alte Stand gilt weiter.
static func schreiben(pfad: String, text: String) -> bool:
	if not _tmp_schreiben(pfad, text):
		return false
	if FileAccess.file_exists(pfad):
		if FileAccess.file_exists(alt(pfad, 1)):
			if not FileAccess.file_exists(alt(pfad, 2)) or _abstand(alt(pfad, 1), alt(pfad, 2)) >= ABSTAND:
				_platz(pfad, 1)
			else:
				_weg(alt(pfad, 1))
		_um(pfad, alt(pfad, 1))
	return _um(pfad + ".tmp", pfad)


## {daten: Dictionary (leer = nichts Lesbares da), ersatz: true, wenn der neueste kaputt war}
static func lesen(pfad: String) -> Dictionary:
	var da := FileAccess.file_exists(pfad)
	var d := datei_lesen(pfad)
	if not d.is_empty():
		return {"daten": d, "ersatz": false}
	d = datei_lesen(pfad + ".tmp")  # mitten im Tausch ausgegangen: der neue Stand liegt fertig daneben
	if not d.is_empty():
		return {"daten": d, "ersatz": false}
	for n in range(1, ALTE + 1):
		d = datei_lesen(alt(pfad, n))
		if not d.is_empty():
			return {"daten": d, "ersatz": true}
	return {"daten": {}, "ersatz": da}


## Vor dem Weiterspielen: ein unlesbarer neuester Stand kommt beiseite, damit er keinen guten verdrängt
static func aufraeumen(pfad: String) -> void:
	if FileAccess.file_exists(pfad) and datei_lesen(pfad).is_empty():
		_um(pfad, pfad + ".kaputt")
	if not FileAccess.file_exists(pfad) and not datei_lesen(pfad + ".tmp").is_empty():
		_um(pfad + ".tmp", pfad)


## Eine einzelne Datei; leer, wenn sie fehlt, abgeschnitten oder kaputt ist
static func datei_lesen(pfad: String) -> Dictionary:
	if not FileAccess.file_exists(pfad):
		return {}
	return pruefen(FileAccess.get_file_as_string(pfad))


static func pruefen(text: String) -> Dictionary:
	var j := JSON.new()  # parse_string() schreibt bei kaputten Dateien einen Fehler ins Protokoll
	if text == "" or j.parse(text) != OK or typeof(j.data) != TYPE_DICTIONARY or not j.data.has("money"):
		return {}
	return j.data


static func gibt_es(pfad: String) -> bool:
	if FileAccess.file_exists(pfad) or FileAccess.file_exists(pfad + ".tmp"):
		return true
	for n in range(1, ALTE + 1):
		if FileAccess.file_exists(alt(pfad, n)):
			return true
	return false


## Frühere Stände, der jüngste zuerst: [{nr, daten}]
static func fruehere(pfad: String) -> Array:
	var out := []
	for n in range(1, VORWELT + 1):
		var d := datei_lesen(alt(pfad, n))
		if not d.is_empty():
			out.append({"nr": n, "daten": d})
	return out


## Holt einen früheren Stand nach vorn. Der jetzige bleibt als früherer Stand liegen.
static func zurueck(pfad: String, nr: int) -> bool:
	if nr < 1 or nr > VORWELT:
		return false
	var text := FileAccess.get_file_as_string(alt(pfad, nr))
	aufraeumen(pfad)
	if pruefen(text).is_empty() or not _tmp_schreiben(pfad, text):
		return false
	if FileAccess.file_exists(pfad):  # ohne neuesten hielte festhalten() die frische .tmp dafür
		festhalten(pfad)
	return _um(pfad + ".tmp", pfad)


## Der neueste Stand rückt so weit nach hinten, dass ihn die nächsten Speicherungen nicht gleich ersetzen
## (vor "Neu anfangen" und vor dem Zurückholen). Danach gibt es bis zum nächsten Schreiben keinen neuesten.
static func festhalten(pfad: String, neue_welt := false) -> void:
	aufraeumen(pfad)
	if not FileAccess.file_exists(pfad):
		return
	# Zweimal aus Versehen neu angefangen: die länger gespielte Welt bleibt
	if neue_welt and _spielzeit(pfad) >= _spielzeit(alt(pfad, VORWELT)):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(pfad), ProjectSettings.globalize_path(alt(pfad, VORWELT)))
	if FileAccess.file_exists(alt(pfad, 1)) and _abstand(pfad, alt(pfad, 1)) < ABSTAND:
		_weg(alt(pfad, 1))
	_platz(pfad, 1)
	_platz(pfad, 2)
	_um(pfad, alt(pfad, 2))


## Einstellungen und Freundesliste: auch sie überstehen einen Stromausfall mitten im Schreiben
static func cfg_schreiben(cf: ConfigFile, pfad: String) -> bool:
	if not _tmp_schreiben(pfad, cf.encode_to_text()):
		return false
	if FileAccess.file_exists(pfad):
		_um(pfad, pfad + ".alt")
	return _um(pfad + ".tmp", pfad)


static func cfg_lesen(cf: ConfigFile, pfad: String) -> bool:
	for p in [pfad, pfad + ".tmp", pfad + ".alt"]:
		cf.clear()
		if FileAccess.file_exists(p) and not FileAccess.get_file_as_bytes(p).has(0) and cf.load(p) == OK and not cf.get_sections().is_empty():
			return true
	cf.clear()
	return false


## Name, den ein Spieler eingetippt hat (oder der vom Gastgeber kommt): eine kurze Zeile ohne unsichtbare Zeichen.
static func name_ordnen(t: String) -> String:
	var out := ""
	for c in t.left(200):
		var u := c.unicode_at(0)
		if u < 32 or (u >= 127 and u < 160) or (u >= 0x200b and u <= 0x200f) or (u >= 0x2028 and u <= 0x202e) or (u >= 0x2060 and u <= 0x206f) or u == 0xfeff:
			c = " "
		if c == " " and (out == "" or out.ends_with(" ")):
			continue
		out += c
	return out.left(NAME_LANG).strip_edges()


## Name eines Spielers, auch von fremden Rechnern: höchstens 20 Zeichen, keine eckigen Klammern (die wären in Textfeldern Befehle)
static func spieler_name(t: String) -> String:
	var n := name_ordnen(t.left(20)).replace("[", "(").replace("]", ")")
	return n if n != "" else "Holzfaeller"


static func _tmp_schreiben(pfad: String, text: String) -> bool:
	var f := FileAccess.open(pfad + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(pfad + ".tmp") == text:
		return true
	_weg(pfad + ".tmp")  # Platte voll oder Schreibfehler
	return false


## Macht Platz n frei; rückt nur bis zur ersten Lücke nach hinten, der älteste fällt weg
static func _platz(pfad: String, n: int) -> void:
	if not FileAccess.file_exists(alt(pfad, n)):
		return
	if n == ALTE:
		_weg(alt(pfad, n))
		return
	_platz(pfad, n + 1)
	_um(alt(pfad, n), alt(pfad, n + 1))


static func _spielzeit(pfad: String) -> float:
	var g = datei_lesen(pfad).get("prog", {})
	return float(g.get("spielzeit", 0.0)) if g is Dictionary else 0.0


static func _abstand(a: String, b: String) -> int:
	return absi(FileAccess.get_modified_time(a) - FileAccess.get_modified_time(b))


static func _um(von: String, nach: String) -> bool:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(von), ProjectSettings.globalize_path(nach)) == OK


static func _weg(pfad: String) -> void:
	if FileAccess.file_exists(pfad):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(pfad))


# ---------------------------------------------------------------- Prüfen (main --selftest)

static func selbsttest() -> Array:
	var f := []
	var p := "user://speicher_probe.json"
	var alle := [p, p + ".tmp", p + ".kaputt"]
	for n in range(1, VORWELT + 1):
		alle.append(alt(p, n))
	for x in alle:
		_weg(x)
	var geld := func(pf: String) -> int: return int(datei_lesen(pf).get("money", -1))
	var roh := func(pf: String, t: String):
		var d := FileAccess.open(pf, FileAccess.WRITE)
		if t == "NULLEN":  # so sehen Dateien nach einem Stromausfall aus
			var n := PackedByteArray()
			n.resize(500)
			d.store_buffer(n)
		else:
			d.store_string(t)
		d.close()
	if gibt_es(p) or not lesen(p).daten.is_empty() or lesen(p).ersatz:
		f.append("speicher-leer")
	for i in 3:
		if not schreiben(p, JSON.stringify({"money": i})):
			f.append("speicher-schreiben")
	if geld.call(p) != 2 or geld.call(alt(p, 1)) != 1 or geld.call(alt(p, 2)) != 0:
		f.append("speicher-vorige %d %d %d" % [geld.call(p), geld.call(alt(p, 1)), geld.call(alt(p, 2))])
	schreiben(p, JSON.stringify({"money": 3}))  # gleich danach: verdrängt nur alt1
	if geld.call(alt(p, 1)) != 2 or geld.call(alt(p, 2)) != 0 or FileAccess.file_exists(alt(p, 3)):
		f.append("speicher-takt")
	# kaputt, abgeschnitten, leer, voller Nullen, fremder Inhalt: immer gilt der vorige
	for k in ["{kaputt", JSON.stringify({"money": 9, "prog": {"a": [1, 2]}}).left(20), "", "NULLEN", "[1, 2]", "{}"]:
		roh.call(p, k)
		var l := lesen(p)
		if int(l.daten.get("money", -1)) != 2 or not l.ersatz:
			f.append("speicher-ersatz '%s'" % k.left(12).c_escape())
	roh.call(alt(p, 1), "")
	if int(lesen(p).daten.get("money", -1)) != 0:
		f.append("speicher-ersatz2")
	aufraeumen(p)
	schreiben(p, JSON.stringify({"money": 4}))  # der kaputte verdrängt keinen guten
	if geld.call(p) != 4 or geld.call(alt(p, 2)) != 0 or not FileAccess.file_exists(p + ".kaputt"):
		f.append("speicher-kaputt-weg")
	# mitten im Tausch ausgegangen
	_um(p, p + ".tmp")
	if int(lesen(p).daten.get("money", -1)) != 4 or lesen(p).ersatz:
		f.append("speicher-tausch")
	aufraeumen(p)
	if geld.call(p) != 4:
		f.append("speicher-tausch2")
	# fünf Stände: mit genug Abstand rückt alles nach hinten, der älteste fällt weg
	for x in alle:
		_weg(x)
	for i in 7:
		_platz(p, 1)
		schreiben(p, JSON.stringify({"money": i}))
	var reihe := [geld.call(p)]
	for n in range(1, ALTE + 1):
		reihe.append(geld.call(alt(p, n)))
	if reihe != [6, 5, 4, 3, 2]:
		f.append("speicher-fuenf %s" % [reihe])
	# zurückholen: der jetzige bleibt, auch nach weiterem Speichern
	if not zurueck(p, 4) or geld.call(p) != 2 or geld.call(alt(p, 2)) != 6:
		f.append("speicher-zurueck")
	for i in 5:
		schreiben(p, JSON.stringify({"money": 100 + i}))
	if geld.call(p) != 104 or not fruehere(p).any(func(e): return int(e.daten.money) == 6):
		f.append("speicher-zurueck-weg")
	if zurueck(p, 0) or zurueck(p, 9) or geld.call(p) != 104:
		f.append("speicher-zurueck-falsch")
	roh.call(alt(p, 3), "{ab")
	if zurueck(p, 3) or geld.call(p) != 104:
		f.append("speicher-zurueck-kaputt")
	var ohne := pruefen(als_text({"money": INF, "a": [NAN, -INF, 2.5], "b": {"c": NAN}, "t": "x,nane"}))
	if ohne.get("money", 0.0) < 1e299 or ohne.get("a") != [0.0, -ohne.money, 2.5] or ohne.b.c != 0.0 or ohne.t != "x,nane":
		f.append("speicher-ohne-wert %s" % ohne)
	festhalten(p)
	if FileAccess.file_exists(p) or int(lesen(p).daten.get("money", -1)) != 104:
		f.append("speicher-festhalten")
	# neu angefangen: die alte Welt bleibt, egal wie lange in der neuen gespielt wird
	schreiben(p, JSON.stringify({"money": 700, "prog": {"spielzeit": 50}}))
	festhalten(p, true)
	for i in 7:
		_platz(p, 1)
		schreiben(p, JSON.stringify({"money": i, "prog": {"spielzeit": i}}))
	festhalten(p, true)
	if not zurueck(p, VORWELT) or geld.call(p) != 700:
		f.append("speicher-vorwelt")
	for x in alle:
		_weg(x)
	var cf := ConfigFile.new()
	var c := "user://speicher_probe.cfg"
	for i in 2:
		cf.set_value("a", "n", i)
		cfg_schreiben(cf, c)
	var gelesen := ConfigFile.new()
	if not cfg_lesen(gelesen, c) or gelesen.get_value("a", "n") != 1:
		f.append("speicher-cfg")
	for k in ["", "NULLEN", "[a]\n\nn="]:
		roh.call(c, k)
		if not cfg_lesen(gelesen, c) or gelesen.get_value("a", "n") != 0:
			f.append("speicher-cfg-kaputt '%s'" % k)
	for x in [c, c + ".alt", c + ".tmp"]:
		_weg(x)
	for e in [["  Affen\n\tInsel ", "Affen Insel"], ["../../x", "../../x"], ["\u202eabc\u200b", "abc"], ["a".repeat(99), "a".repeat(NAME_LANG)], ["\n\t", ""]]:
		if name_ordnen(e[0]) != e[1]:
			f.append("weltname '%s'" % name_ordnen(e[0]))
	if spieler_name("[img]x\n[/img]") != "(img)x (/img)" or spieler_name("\u200b") != "Holzfaeller" or spieler_name("ab".repeat(20)).length() != 20:
		f.append("spielername")
	return f
