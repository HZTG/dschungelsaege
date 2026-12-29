extends Node
## Update 217 (Adrian: "jeder brabbelt anders, aber kein Roboter-Brabbeln"): wer eine Sprechblase zeigt, brabbelt dazu. Der Text bleibt immer dabei.
## Runde 214 ("Zu sehr nach Roboter"): neue Stimmen aus art/klang/reden.py und mund.py, ein durchgerechneter Mund mit Zunge, Lippen und Atem.
## Je Figur eine Datei br_<Stimme> mit elf Aufnahmen hintereinander (STELLEN in klaenge/liste.gd), jede ein ganzer Satz am Stück.
## sprechblasen.gd meldet neue Sätze, hier kommt je Satz eine passende Aufnahme: kurz, lang, Frage, Ausruf oder Lachen.
## Es reden höchstens zwei zugleich. Aus: Einstellungen > Klang, dazu Regler "Effekte" und das Urteil aus klangliste.gd.

const WEIT := 16.0           # weiter weg brabbelt keiner
const LAUT := -9.0
const WIEDER := 45000        # ms: derselbe Satz aus derselben Blase ist so lange stumm
const STELLEN := preload("res://klaenge/liste.gd").STELLEN
const SAETZE := 11           # Aufnahmen je Stimme: 0-1 kurz, 2-5 Satz, 6-7 Frage, 8-9 Ausruf, 10 lachen (müde: gähnen, brummig: brummeln)
const LACHT := ["haha", "hihi", "hoho", "hehe", "höhö", "kicher", "gähn", "hmpf", "uaah"]
const MENSCH := ["mann", "brummig", "frau", "hektisch", "hell", "opa", "tief", "verschlafen", "oma"]
const ALLE := ["mann", "brummig", "frau", "hektisch", "hell", "opa", "tief", "verschlafen", "oma", "kind", "tier", "affe", "waschbaer"]
## Leute der Zonen 1 bis 25 (zonentexte.gd), zu Hause und als Besuch im Camp
const ZONE := ["mann", "mann", "tief", "kind", "hektisch", "frau", "brummig", "hell", "oma", "mann", "hektisch", "hell", "tief", "frau", "frau", "mann", "hektisch", "brummig",
	"mann", "oma", "verschlafen", "frau", "brummig", "verschlafen", "hell", "opa"]
## Was im Namen des Modells steckt -> Stimme. Das Erste, das passt, gilt
const MODELL := {"Affe": "affe", "Kalle": "affe", "Momo": "affe", "GastOma": "oma", "Frieda": "oma", "GastFred": "hektisch", "GastGitti": "hell", "GastKlara": "frau", "Kuno": "brummig", "Lotte": "hell",
	"Opa": "opa", "Lampenopa": "opa", "Herr": "opa", "SkMara": "frau", "SkBruno": "tief", "Kasi": "mann", "Fritz": "verschlafen", "Fine": "verschlafen", "Beni": "brummig", "Mika": "frau", "Palma": "oma", "Pepe": "kind",
	"Kuller": "tief", "Hannes": "brummig", "Trude": "oma", "Fiete": "brummig", "Dachs": "tief", "Igel": "kind", "Has": "hell", "Baer": "tief", "Fleder": "tier", "Otter": "mann", "Mila": "tier", "Biber": "hektisch",
	"Kroete": "verschlafen", "Tapir": "brummig", "Gans": "tier", "Huhn": "tier", "Kueken": "kind", "Pingu": "tier", "Ferkel": "tier", "Frosch": "tier", "Krabbe": "tier", "Tukan": "tier", "Papagei": "tier", "Eule": "opa",
	"Riese": "tief", "Drache": "tief", "Elefant": "tief", "Nk": "tief", "Mond": "verschlafen", "Witz": "opa", "Lehr": "mann", "Oma": "oma", "Dino": "kind", "Wasch": "waschbaer", "Wb": "waschbaer",
	"Kunde0": "mann", "Kunde1": "frau", "Kunde2": "opa", "Kunde3": "hell", "Kunde4": "tief", "Kunde5": "brummig", "Helfer5": "mann", "Helfer6": "hektisch", "Helfer7": "frau"}

var main: Node
var schnatter := [Vector3.INF, -9999]   # wo und wann (ms) zuletzt ein Affe geschnattert hat
var kanal := []              # zwei Stimmen: {pl, b: Label3D, folge: [Nummern], ton, name, bis: Ende der Aufnahme in s}


func _ready() -> void:
	for i in 2:
		var pl := AudioStreamPlayer3D.new()
		pl.unit_size = 5.0
		pl.max_distance = WEIT + 8.0
		pl.max_db = -3.0
		add_child(pl)
		var k := {"pl": pl, "b": null, "folge": [], "ton": 1.0, "name": "", "bis": 0.0}
		kanal.append(k)


## main.play_sfx: ein Affe schnattert schon selbst, dann brabbelt er nicht auch noch
func geschnattert(p: Vector3) -> void:
	schnatter = [p, Time.get_ticks_msec()]


## sprechblasen.gd: diese Blase ist gerade zu sehen
func neu(b: Label3D, weit: float) -> void:
	if weit > WEIT or not main.cfg.brabbeln or float(main.cfg.sfx) <= 0.0:
		return
	var text := _worte(b.text)
	var war: Array = b.get_meta("gebrabbelt", ["", -WIEDER])
	var jetzt := Time.get_ticks_msec()
	if main.funktionen.sondertag.an == "stumm":
		return
	if text == "" or text == war[0] and jetzt - int(war[1]) < WIEDER:
		return
	b.set_meta("gebrabbelt", [text, jetzt])
	var frei: Array = kanal.filter(func(x): return x.b == b)
	if frei.is_empty():
		frei = kanal.filter(func(x): return x.b == null)
	if frei.is_empty():
		return  # zwei reden schon
	var k: Dictionary = frei[0]
	var st := stimme(b)
	if st[0] == "affe" and jetzt - int(schnatter[1]) < 1500 and b.global_position.distance_to(schnatter[0]) < 12.0:
		return
	k.name = "br_" + st[0]
	k.ton = st[1] * (0.8 if main.funktionen.sondertag.an == "kopf" else 1.0)  # Runde 216: aus Riesenköpfen klingt es dumpf
	k.b = b
	k.folge = folge(b.text)
	if k.folge.size() in [1, 2] and k.folge[-1] < 6 and randf() < 0.12:
		k.folge.append(10)  # ab und zu lacht oder gähnt einer von selbst hinterher
	_spiel(k)


## Zehnmal je Sekunde: die Stimme wandert mit, und wer nicht mehr zu sehen ist, hört auf
func takt() -> void:
	for k in kanal:
		if k.b == null:
			continue
		if not is_instance_valid(k.b) or not k.b.is_visible_in_tree():
			k.folge = []
			k.pl.volume_db -= 9.0  # klingt in einer halben Sekunde aus, statt abzureißen
			if k.pl.volume_db < -45.0 or not k.pl.playing:
				k.pl.stop()
				k.b = null
		else:
			k.pl.global_position = k.b.global_position
			if main.funktionen.sondertag.an == "musical" and main.funktionen.sondertag.schau:  # Runde 216: alle singen
				k.pl.pitch_scale = k.ton * main.funktionen.sondertag.schau.ton()
			if k.pl.playing and k.pl.get_playback_position() > k.bis:  # danach kommen 0,35 s Stille, dann schon die nächste Aufnahme
				k.pl.stop()
				_weiter(k)


func _spiel(k: Dictionary) -> void:
	var st: AudioStream = main.sfx.get(k.name)
	var urteil: float = main.KLANGLISTE.db(main, k.name)
	if k.folge.is_empty() or st == null or urteil <= main.KLANGLISTE.STUMM:
		k.b = null
		return
	var wo: Array = STELLEN[k.name][k.folge.pop_front()]
	k.pl.stream = st
	k.bis = wo[0] + wo[1]
	k.pl.volume_db = LAUT + urteil + linear_to_db(maxf(0.001, float(main.cfg.sfx) / 100.0))
	k.pl.pitch_scale = k.ton * randf_range(0.96, 1.04)
	k.pl.global_position = k.b.global_position
	k.pl.play(maxf(0.0, wo[0] - 0.02))


func _weiter(k: Dictionary) -> void:
	if k.folge.is_empty():
		k.b = null
		return
	var b = k.b
	await get_tree().create_timer(randf_range(0.12, 0.4)).timeout  # Luft holen
	if is_instance_valid(b) and is_same(k.b, b) and not k.pl.playing:
		_spiel(k)


## Nur was gesprochen wird: ohne "Name:" davor, ohne Knöpfe, ohne Zahlen (eine Uhr in der Blase soll nicht jede Sekunde losreden)
static func _worte(t: String) -> String:
	if t.contains(":\n"):
		t = t.get_slice(":\n", 1)
	if t.contains("[E]"):
		t = t.get_slice("[E]", 0)
	var aus := ""
	for z in t.strip_edges():
		if not z in "0123456789":
			aus += z
	return aus if aus.length() > 1 else ""


## Text -> Nummern der Aufnahmen, eine je Satz, höchstens vier
static func folge(t: String) -> Array:
	var aus := []
	var satz := ""
	var worte := _worte(t)
	var lustig := LACHT.any(func(l): return l in worte.to_lower())
	for z in worte + ".":
		satz += z
		if not z in ".!?\n":
			continue
		var n := satz.length()
		if n > 2 and aus.size() < 4:
			if lustig:
				aus.append(10)
				lustig = false
			elif z == "?":
				aus.append(6 if n < 22 else 7)
			elif z == "!":
				aus.append(8 if n < 14 else 9)
			else:
				aus.append(0 if n < 7 else (1 if n < 14 else _anders([2, 4] if n < 34 else [3, 5], aus)))
		satz = ""
	return aus


## nie zweimal hintereinander derselbe Satz
static func _anders(wahl: Array, vor: Array) -> int:
	return wahl.filter(func(x): return vor.is_empty() or x != vor[-1]).pick_random()


## [Stimme, eigene Tonlage] der Figur. Jede Figur behält ihre: sie hängt am Modell und am Platz, nicht am Zufall
func stimme(b: Label3D) -> Array:
	if b.text.begins_with("Zzz") or b.text.begins_with("Chrr"):
		return ["verschlafen", 0.95]
	var wer = b.get_meta("wer") if b.has_meta("wer") else b.get_parent()
	if not is_instance_valid(wer):
		return ["mann", 1.0]
	if wer.has_meta("stimme"):
		return wer.get_meta("stimme")
	var teile: Array = wer.find_children("*", "MeshInstance3D", true, false)
	if teile.is_empty() or teile.size() > 30 or not b.has_meta("wer") and Vector2(b.position.x, b.position.z).length() > 0.5:  # ein Ort mit mehreren Leuten: es spricht, wer unter der Blase steht
		return waehlen("%s %s" % [wer.name if not "@" in wer.name else "", Vector2i(roundi(b.position.x), roundi(b.position.z))], _namen(_darunter(teile, b.global_position)))
	var namen := _namen(teile)
	var p: Vector3 = wer.position
	var st := waehlen("%s %d %d" % [namen[0] if not namen.is_empty() else "", roundi(p.x), roundi(p.z)], namen)
	wer.set_meta("stimme", st)
	return st


static func _namen(teile: Array) -> Array:
	return teile.filter(func(m): return m.mesh != null).map(func(m): return m.mesh.resource_name.get_slice("_", m.mesh.resource_name.get_slice_count("_") - 1))


## Die Modelle bis 3 m um die Blase, das nächste zuerst
static func _darunter(teile: Array, p: Vector3) -> Array:
	var l := []
	for m: MeshInstance3D in teile:
		var weit := (m.global_transform * m.get_aabb().get_center()).distance_to(p)
		if weit < 3.0 and m.is_visible_in_tree():
			l.append([weit, m])
	l.sort_custom(func(x, y): return x[0] < y[0])
	return l.map(func(x): return x[1])


static func waehlen(wer: String, namen: Array) -> Array:
	var h := absi(hash(wer))
	var lage := 0.92 + 0.16 * float(h / 64 % 17) / 16.0
	for n: String in namen:
		for v in ["Zone", "Besuch"]:
			if n.begins_with(v) and int(n) > 0 and int(n) < ZONE.size():
				return [ZONE[int(n)], 1.0]
	for n: String in namen:
		for m in MODELL:
			if n.trim_prefix("Sk").begins_with(m.trim_prefix("Sk")):
				return [MODELL[m], lage]
	var wahl: Array = MENSCH if "Torso" in namen or "Head" in namen else ALLE.slice(0, 11)
	return [wahl[h % wahl.size()], lage]


func selbsttest() -> Array:
	var f := []
	var liste: Dictionary = preload("res://klaenge/liste.gd").LISTE
	for s in ALLE + ZONE + MODELL.values():
		if not liste.has("br_" + s) or STELLEN.get("br_" + s, []).size() != SAETZE:
			f.append("brabbeln: Stimme %s fehlt" % s)
	if folge("Hm.") != [0] or folge("Hast du mich gesehen?") != [6] or folge("Wer hat denn hier die ganze Zeit gehackt?") != [7] or _anders([2, 4], [6, 4]) != 2 or folge("Los!") != [8] or folge("Haha!") != [10] or folge("Opa Ewald:\n[E] reden") != [] or folge("A. Bb! Ccc? Dddd. Eeee. Ffff. Gggg.").size() != 4:
		f.append("brabbeln: Sätze %s" % [folge("Hast du mich gesehen?")])
	if _worte("Noch 12 Sekunden") != _worte("Noch 11 Sekunden") or _worte("Berta:\nHallo!") != "Hallo!":
		f.append("brabbeln: Worte")
	if waehlen("x", ["Zone25Rumpf", "Torso"])[0] != "opa" or waehlen("x", ["AffeKoerper"])[0] != "affe" or waehlen("x", ["SkBruno"])[0] != "tief" or waehlen("Torso 3 4", ["Torso"]) != waehlen("Torso 3 4", ["Torso"]):
		f.append("brabbeln: falsche Stimme")
	var ort := Node3D.new()  # zwei an einem Ort mit einer Blase: es spricht, wer darunter steht
	add_child(ort)
	for e in [["x_AffeKopf", 0.0], ["x_Oma", 6.0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.mesh.resource_name = e[0]
		ort.add_child(mi)
		mi.position = Vector3(e[1], 1.0, 2.0)
	var bl := Label3D.new()
	ort.add_child(bl)
	for e in [["affe", 0.0], ["oma", 6.0]]:
		bl.position = Vector3(e[1], 2.4, 2.0)
		if stimme(bl)[0] != e[0]:
			f.append("brabbeln: am Ort spricht %s statt %s" % [stimme(bl)[0], e[0]])
	ort.free()
	return f
