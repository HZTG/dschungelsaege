extends Node
## Update 160 "Entdecken" (Adrian: "will am liebsten MEHR ZUM ENTDECKEN"): in jeder der 25 Zonen liegen zwei geheime Orte am Waldweg.
## Die 50 Plätze sind in jeder Welt gleich (dort wachsen keine Bäume), aber was dort steht, wird je Welt neu gemischt (prog.eck.s).
## Update 198: ab Zone 11 steht in jeder Zone zusätzlich eine von 15 neuen Arten (NEU, ecken_neu1 bis 3), in jeder Welt anders verteilt.
## 18 alte Arten: ecken_baum.gd (Tür, Gesicht, hohler Riese, Gold, Papagei), ecken_fels.gd (Wasserfall, Echo, Brücke, Hügel, Kegelhang),
## ecken_wesen.gd (Ameisen, Tiere, Wanderer, Seerosen), ecken_spur.gd (Schatz, Lager, Unbekannter, Regenbogen).
## Entdecker-Karte (karte.gd): Fragezeichen, sobald ihn jemand durchs Fernrohr gesehen hat, gefunden = kleine Zeichnung.
## Dazu Harz aus frischen Stümpfen und eigene Zeichen auf der Karte.
## Host entscheidet. Stand: prog.eck {"s": Mischung, "f": {Platz: 1 gesehen, 2 gefunden}, "x": {Platz: Zustand}, "m": [[x, z, Bild, Name]], "tag"}

const JE_ZONE := 2
const R := 7.6                # Radius eines Platzes
const ABSTAND := 4.3          # Rand bis zur Mitte vom Waldweg
const SICHT := 140.0
const WILD_NAH := 10.0        # so nah am Rand war man da, dann steht der Ort auf der Karte
const FERN := 750.0           # so weit reicht ein Fernrohr
const LOHN := 8.0             # x Holzwert der Zone, einmal je Ort
const SCHAELEN := 0.5         # x Holzwert je Rindenbahn, 6 am Tag
const HARZ_CHANCE := 0.07
const HARZ_MAX := 10
const MARKEN_MAX := 40
const MARKEN := ["fahne", "herz", "stern", "haus", "baum", "blume", "ausruf", "affe"]
const ARTEN := {
	"tuer": "Baum mit Tür", "gesicht": "Baum mit Gesicht", "schatz": "Vergrabener Schatz", "wasserfall": "Raum im Wasserfall", "hohl": "Hohler Riese",
	"huegel": "Schlafender Hügel", "lager": "Karls altes Lager", "echo": "Echoschlucht", "seerosen": "Riesenseerosen", "ameisen": "Ameisenstraße",
	"wanderer": "Verirrter Wanderer", "bruecke": "Stamm über der Schlucht", "papagei": "Papagei Plapper", "tiere": "Tapirkinder", "kegel": "Kegelhang",
	"gold": "Goldener Baum", "regenbogen": "Ende vom Regenbogen", "unbekannt": "Lager vom Unbekannten",
	"huhnhaus": "Haus auf Hühnerbeinen", "falter": "Schmetterlingsbaum", "glas": "Glas voller Glühwürmchen", "maulwurf": "Maulwurf Moritz", "katapult": "Melonenkatapult",
	"ballonigel": "Ballonigel", "froschchor": "Froschchor", "nachmacher": "Affe im Spiegel", "windrad": "Wiese der Windräder", "schnecken": "Schneckenrennbahn",
	"schaukel": "Faultierschaukel", "elefant": "Elfriede badet", "riesenei": "Riesenei", "turm": "Waschbärturm", "karussell": "Pilzkarussell"}
const NEU := ["huhnhaus", "falter", "glas", "maulwurf", "katapult", "ballonigel", "froschchor", "nachmacher", "windrad", "schnecken", "schaukel", "elefant", "riesenei", "turm", "karussell"]
const NEU_AB := 11            # Zone
const SELTEN := ["gold", "regenbogen", "unbekannt"]
const TIPPS := [
	"Tipp: Geheime Orte sind nur an manchen Tagen da, am Waldweg und jedes Mal woanders. Kein Pfeil führt dich hin, also halt die Augen offen!",
	"Tipp: Schau durch ein Fernrohr über den Wald. Geheime Orte, die du siehst, kommen als Fragezeichen auf die Karte.",
	"Tipp: Auf der Weltkarte [M] kannst du rechts ein Zeichen aussuchen und selbst auf die Karte setzen. Dein Team sieht es auch.",
	"Tipp: Aus manchem frischen Stumpf tropft Harz. Mit [E] zapfst du es ab.",
	"Tipp: Siehst du riesige Fußspuren am Waldweg? Geh ihnen nach. Sie führen durch vier Zonen.",
	"Tipp: Ab Zone 11 stehen im Wald geheime Orte, die es weiter vorne nicht gibt. Aber nicht jeden Tag.",
	"Tipp: Wer rennt, erschreckt die Tapirkinder. Schleich mit [Strg] oder bleib ganz still stehen.",
]

const Baum := preload("res://ecken_baum.gd")
const Fels := preload("res://ecken_fels.gd")
const Wesen := preload("res://ecken_wesen.gd")
const Spur := preload("res://ecken_spur.gd")
const Neu1 := preload("res://ecken_neu1.gd")
const Neu2 := preload("res://ecken_neu2.gd")
const Neu3 := preload("res://ecken_neu3.gd")
const Neu4 := preload("res://ecken_neu4.gd")
const Orte := preload("res://runde_orte.gd")     # Update 181: ab Runde 2 stehen hier auch andere Dinge
const Gross := preload("res://runde_gross.gd")
const Erinnern := preload("res://runde_erinnern.gd")
const Story := preload("res://runde_story.gd")

var main: Node
var d: Node                   # draussen.gd
var headless := DisplayServer.get_name() == "headless"
var dinge: Array = []         # Platz -> ecke.gd
var brief: Array = ["", ""]   # offener Brief [Titel, Text]
var _plaetze: Array = []      # [{p, ry, weg, k, seite, z}]
var _felder := {}
var _saat := -1
var _runde := 1
var _neu: Array = []
var takt := 0.0
var stand_t := 0.0
var harz := {}                # Baum -> Node3D (oder null ohne Bild)
var hinweis := false


# ---------------------------------------------------------------- Plätze

func plaetze() -> Array:
	if _plaetze.is_empty():
		for z in range(1, main.MAX_ZONE + 1):
			for i in JE_ZONE:
				_plaetze.append(_suche(z, i))
	return _plaetze


func ort(i: int) -> Dictionary:
	return plaetze()[i]


func _suche(z: int, i: int) -> Dictionary:
	var meiden: Array = d.spaet._meiden(z)
	if d.spaet.DINGE.has(z):
		meiden.append([d.spaet.ort(z).p, float(d.spaet.DINGE[z][2]) + 2.0])
	for j in _plaetze.size():
		if int(_plaetze[j].z) >= z - 1:
			meiden.append([_plaetze[j].p, R + (24.0 if int(_plaetze[j].z) == z else 6.0)])
	var best := {}
	for dk in main.TRAILS:
		var k: int = (z * 2 + i * 3 + dk) % main.TRAILS
		for f in [0.5, 0.4, 0.6]:
			var q: float = lerpf(main.ZR[z - 1], main.ZR[z], f)
			var a: float = main.trail_angle(k, q)
			for w in 3:
				a = main.trail_angle(k, main._eucl_c(main._at_q(a, q)))
			var weg: Vector3 = main._at_q(a, q)
			var quer := Vector3(-sin(a), 0, cos(a))
			for seite in [1.0, -1.0]:
				var p: Vector3 = weg + quer * seite * (R + ABSTAND)
				var frei := 12.0
				for w in 12:
					var rp := p + Vector3(cos(w * TAU / 12.0), 0, sin(w * TAU / 12.0)) * R
					var qr: float = main._dist_c(rp)
					frei = minf(frei, minf(qr - float(main.ZR[z - 1]), float(main.ZR[z]) - qr) - 2.0)
					if main._on_trail(rp, 2.5):
						frei = minf(frei, -5.0)
				for m in meiden:
					frei = minf(frei, main._flat(p).distance_to(main._flat(m[0])) - float(m[1]) - R)
				if d.spaet.eigen_frei_halten(p, R + 1.0) or d.ww.frei_halten(p):
					frei = minf(frei, -3.0)
				if best.is_empty() or frei > float(best.frei):
					var zu: Vector3 = -quer * seite
					best = {"p": p, "ry": atan2(-zu.x, -zu.z), "weg": weg, "k": k, "seite": seite, "frei": frei, "z": z}
				if frei > 2.0:
					return best
	return best


func _felder_bauen() -> void:
	for o in plaetze():
		var kreise_ := [[o.p, R + 1.0], [o.weg.lerp(o.p, 0.2), 2.4], [o.weg.lerp(o.p, 0.4), 2.8]]
		for c in kreise_:
			var n := ceili(c[1] / 8.0)
			for dx in range(-n, n + 1):
				for dz in range(-n, n + 1):
					var key := Vector2i(floori(c[0].x / 8.0) + dx, floori(c[0].z / 8.0) + dz)
					if not _felder.has(key):
						_felder[key] = []
					_felder[key].append(c)


## spaetzonen.frei_halten fragt hier mit: Bäume, Gras, Landmarken und Figuren bleiben weg
func frei_halten(p: Vector3, r := 0.0) -> bool:
	if _felder.is_empty():
		_felder_bauen()
	var k := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
	var n := 0 if r <= 0.0 else ceili(r / 8.0)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for c in _felder.get(k + Vector2i(dx, dz), []):
				if Vector2(p.x - c[0].x, p.z - c[0].z).length() < float(c[1]) + r:
					return true
	return false


func kreise() -> Array:
	return plaetze().map(func(o): return [o.p, R + 0.5])


## Update 223: diese Plätze sind heute leer, da darf das Unterholz wachsen (unterholz.gd)
func leere() -> Array:
	return range(plaetze().size()).filter(func(i): return not steht(i)).map(func(i): return plaetze()[i].p)


# ---------------------------------------------------------------- Mischen

## Welche Art steht auf welchem Platz? Hängt nur von der Mischung ab, alle rechnen dasselbe aus.
## neu: Plätze mit einer Art aus NEU (prog.eck.n)
func mischen(saat: int, runde := 1, neu := []) -> PackedStringArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = saat
	var normal: Array = ARTEN.keys().filter(func(a): return not a in SELTEN and not a in NEU)
	var stapel: Array = []
	var n: int = main.MAX_ZONE * JE_ZONE
	var aus := PackedStringArray()
	for i in n:
		if stapel.is_empty():
			stapel = normal.duplicate()
			for j in range(stapel.size() - 1, 0, -1):
				var t := rng.randi_range(0, j)
				var h: String = stapel[j]
				stapel[j] = stapel[t]
				stapel[t] = h
		var wahl := stapel.size() - 1
		while wahl > 0 and stapel[wahl] in aus.slice(maxi(0, i - 5)):  # nichts zweimal kurz hintereinander
			wahl -= 1
		aus.append(stapel[wahl])
		stapel.remove_at(wahl)
	aus[rng.randi_range(5, 19) * JE_ZONE] = "gold"                    # Zone 6 bis 20
	aus[rng.randi_range(4, 11) * JE_ZONE + 1] = "unbekannt"           # Zone 5 bis 12: die Spuren laufen vier Zonen
	aus[rng.randi_range(1, 3) * JE_ZONE] = "regenbogen"               # Zone 2 bis 4
	aus[rng.randi_range(20, 24) * JE_ZONE] = "regenbogen"             # Zone 21 bis 25
	aus = Orte.legen(aus, Orte.jetzt(main) if runde == main.season else Orte.plan(runde), JE_ZONE, SELTEN)
	var arten := NEU.duplicate()   # Zone 11 bis 25: jede neue Art genau einmal
	for j in range(arten.size() - 1, 0, -1):
		var t := rng.randi_range(0, j)
		var h: String = arten[j]
		arten[j] = arten[t]
		arten[t] = h
	var zweite := []
	var fehlt := arten.duplicate()
	for platz in neu:
		var i := int(platz)
		if i >= (NEU_AB - 1) * JE_ZONE and i < n and _frei_fuer_neu(aus[i]):
			var art: String = arten[(i / JE_ZONE - NEU_AB + 1) % arten.size()]
			if art in fehlt:
				aus[i] = art
				fehlt.erase(art)
			else:
				zweite.append(i)
	for i in zweite.slice(0, fehlt.size()):   # Update 200: ihre eigene Zone ist von großen Orten voll, sie zieht in eine andere
		aus[i] = fehlt.pop_front()
	return aus


func _frei_fuer_neu(art: String) -> bool:
	return not art in SELTEN and not Orte.NAMEN.has(art)


## Host: in jeder Zone ab 11 bekommt ein Platz eine neue Art. In alten Spielständen nur Plätze, die noch keiner gesehen hat.
## Sind in einer Zone beide Plätze belegt, bekommt eine andere Zone zwei, damit jede Art da ist. schon: was der Spielstand schon hat
func neue_plaetze(saat: int, runde: int, schon := []) -> Array:
	var a := mischen(saat, runde)
	var aus := schon.map(func(i): return int(i))
	for i in aus:
		a[i] = ""
	for zo in range(NEU_AB - 1, main.MAX_ZONE):
		if aus.any(func(i): return i / JE_ZONE == zo):
			continue
		var wahl := -1   # von beiden Plätzen der, dessen alte Art es im Wald öfter gibt: keine soll ganz verschwinden
		for i in range(zo * JE_ZONE, (zo + 1) * JE_ZONE):
			if _frei_fuer_neu(a[i]) and stand_von(i) == 0 and a.count(a[i]) > (1 if wahl < 0 else a.count(a[wahl])):
				wahl = i
		if wahl >= 0:
			aus.append(wahl)
			a[wahl] = ""
	while aus.size() < NEU.size():
		var wahl := -1
		for i in range((NEU_AB - 1) * JE_ZONE, a.size()):
			if a[i] != "" and _frei_fuer_neu(a[i]) and stand_von(i) == 0 and a.count(a[i]) > (1 if wahl < 0 else a.count(a[wahl])):
				wahl = i
		if wahl < 0:
			break
		aus.append(wahl)
		a[wahl] = ""
	return aus


## Alte Art oder ein Ding der Runde
func name_von(art: String) -> String:
	return ARTEN.get(art, Orte.NAMEN.get(art, ""))


func _klasse(art: String) -> Object:
	if Orte.ist_kette(art):
		return Story
	return {"tuer": Baum.Tuer, "gesicht": Baum.Gesicht, "hohl": Baum.Hohl, "gold": Baum.Gold, "papagei": Baum.Papagei,
		"wasserfall": Fels.Wasserfall, "echo": Fels.Echo, "bruecke": Fels.Bruecke, "huegel": Fels.Huegel, "kegel": Fels.Kegelhang,
		"ameisen": Wesen.Ameisen, "tiere": Wesen.Tiere, "wanderer": Wesen.Wanderer, "seerosen": Wesen.Seerosen,
		"schatz": Spur.Schatz, "lager": Spur.Lager, "unbekannt": Spur.Unbekannt, "regenbogen": Spur.Regenbogen,
		"huhnhaus": Neu1.HuhnHaus, "falter": Neu1.FalterBaum, "glas": Neu1.Glas, "maulwurf": Neu1.Maulwurf, "katapult": Neu1.Katapult,
		"ballonigel": Neu2.BallonIgel, "froschchor": Neu2.Froschchor, "nachmacher": Neu2.Nachmacher, "windrad": Neu2.Windraeder, "schnecken": Neu2.Schnecken,
		"schaukel": Neu3.Schaukel, "elefant": Neu3.Elefant, "riesenei": Neu3.RiesenEi, "turm": Neu3.Turm, "karussell": Neu3.Karussell,
		"kaugummi": Gross.Kaugummi, "rad": Gross.Rad, "rakete": Gross.Rakete, "theater": Gross.Theater, "klang": Gross.Klang, "nuss": Gross.Nuss,
		"leuchtturm": Neu4.Leuchtturm, "uboot": Neu4.UBoot, "drache": Neu4.Drache, "klavier": Neu4.Klavier,
		"altlager": Erinnern.Altlager, "museum": Erinnern.Museum, "kenner": Erinnern.Kenner}[art]


func aufstellen(saat: int) -> void:
	_abraeumen()
	_saat = saat
	_runde = main.season
	_neu = daten().get("n", []).duplicate()
	var zahl := {}
	var arten := mischen(saat, _runde, _neu)
	for i in arten.size():
		var n: Node = _klasse(arten[i]).new()
		n.name = "Ecke%d" % i
		n.main = main
		n.sp = self
		n.z = i
		n.art = arten[i]
		n.nr = int(zahl.get(arten[i], 0))
		zahl[arten[i]] = n.nr + 1
		add_child(n)
		dinge.append(n)
		if arten[i] == "huegel":
			n.huelle()
		if arten[i] == "unbekannt":
			n.spuren_legen()
		_fernrohr_ziel(i)


## Die Fernrohre auf den Ausgucken (waldzonen.gd) zeigen auch diese Orte
func _fernrohr_ziel(i: int) -> void:
	var wald = d.get("wald")
	if wald and wald.get("ausguck"):
		wald.ausguck.ziel("ecke%d" % i, "Da hinten steckt ein Geheimnis im Wald!", func(): return ort(i).p if stand_von(i) == 0 and int(ort(i).z) <= int(main.unlocked_zone) and steht(i) else Vector3.INF, func(_s): gesehen(i))


func _abraeumen() -> void:
	for n in dinge:
		if n.node:
			n.node.queue_free()
		if n.has_method("weg_damit"):
			n.weg_damit()
		n.name = "Alt%d" % n.get_instance_id()
		n.queue_free()
	dinge = []
	_saat = -1


# ---------------------------------------------------------------- Stand

func daten() -> Dictionary:
	if typeof(main.prog.get("eck")) != TYPE_DICTIONARY:
		main.prog["eck"] = {}
	var e: Dictionary = main.prog.eck
	for k in [["f", {}], ["x", {}], ["w", {}], ["m", []]]:
		if not e.has(k[0]):
			e[k[0]] = k[1]
	return e


func stand_von(i: int) -> int:
	return int(main.prog.get("eck", {}).get("f", {}).get(str(i), 0))


## Steht der Ort heute im Wald? (fundplan.gd)
func steht(i: int) -> bool:
	if i >= dinge.size():  # noch nicht gebaut
		return false
	return stand_von(i) == 1 or stand_von(i) == 0 and dinge[i].x() > 0 or Orte.ist_kette(dinge[i].art) or main.fundplan.da("ecke%d" % i, int(ort(i).z), ort(i).p)


func zahl_gefunden() -> int:
	var f: Dictionary = main.prog.get("eck", {}).get("f", {})
	return f.values().filter(func(v): return int(v) == 2).size()


## Host: das Fragezeichen
func gesehen(i: int) -> bool:
	if stand_von(i) > 0:
		return false
	daten().f[str(i)] = 1
	return true


## Host: jemand hat die Überraschung erlebt. nach = Sekunden, bis die Meldung kommt (erst schauen, dann lesen)
func fertig(i: int, s: int, nach := 1.6) -> void:
	if stand_von(i) == 2:
		return
	daten().f[str(i)] = 2
	daten().get_or_add("w", {})[str(i)] = d.klima.tage()  # Update 198: ab morgen wohnt hier Mila (wanderstempel.gd)
	var art: String = dinge[i].art
	var m: float = LOHN * main.zone_value(int(main.unlocked_zone)) * main.lohn_mult()  # wie 8 Stämme von heute, auch wenn man zurückgeht
	main.money += m
	var mu: Node = main.funktionen.museum if main.funktionen else null
	if mu and mu.has_method("fund"):  # Update 159: das Museum im Camp nimmt zu jeder Art ein Stück
		mu.fund("eck_" + art, s, ort(i).p)
	d.insel.runde.gefunden(art)
	main.funktionen.erfahrung.geben(s, "fund")
	main.sync_prog.rpc(main.prog)
	entdeckt_fx.rpc(art, main._pname(s), main.fmt(m), zahl_gefunden(), nach)


@rpc("authority", "call_local", "reliable")
func entdeckt_fx(art: String, wer: String, geld: String, n: int, nach: float) -> void:
	if headless or name_von(art) == "":
		return
	await get_tree().create_timer(nach).timeout
	if not main.in_game:
		return
	main.meld.gross("ENTDECKT: " + tr(name_von(art)).to_upper(), "%s hat den Ort gefunden. +%s Geld" % [wer, geld], "%d von %d geheimen Orten gefunden" % [n, plaetze().size()], main.meld.GOLD, "eck_" + art, "")
	main.play_fanfare()


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	var host: bool = multiplayer.is_server()
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		if host and not daten().has("s"):
			daten()["s"] = randi() % 1000000000
			main.sync_prog.rpc(main.prog)
		var saat := int(main.prog.get("eck", {}).get("s", -1))
		if host and (saat != _saat or main.season != _runde or not daten().has("n")):
			var n := neue_plaetze(saat, main.season, daten().get("n", []))
			if not daten().has("n") or n.size() > daten().n.size():   # Update 200: auch alte Stände bekommen, was fehlt
				daten()["n"] = n
				main.sync_prog.rpc(main.prog)
		if saat >= 0 and (saat != _saat or main.season != _runde or daten().get("n", []) != _neu):
			aufstellen(saat)
		if host:
			_nah_sehen()
		_strom()
		_harz_pruefen()
		if not headless and _am_fernrohr():
			durchs_rohr()
	for n in dinge:
		if n.node or n.wach:
			n.lauf(delta)
			if n.node:
				n.bild(delta)
	if host:
		stand_t -= delta
		if stand_t <= 0.0:
			stand_t = 2.0
			for n in dinge:
				if n.wach:
					var s: Array = n.stand()
					if not s.is_empty():
						stand_rpc.rpc(n.z, n.art, s)


## Bewegte Böden (Riesenrad)
func _physics_process(delta: float) -> void:
	for n in dinge:
		if n.node:
			n.physik(delta)


## Host: wer an einem Ort im Wald war, findet ihn auf der Karte wieder. Geheime Orte (dinge) kommen erst mit dem Fund dorthin,
## vorher höchstens durchs Fernrohr oder von Maus Mila
func _nah_sehen() -> void:
	var __a := Time.get_ticks_usec()
	_x__nah_sehen()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  ecken._nah_sehen"] = int(main.mt_log.get("  ecken._nah_sehen", 0)) + __k


func _x__nah_sehen() -> void:
	var neu := false
	for w in main.funktionen.module:
		if not w.get("wild") or not w.node or not w.node.visible or war_dort(w) or w.has_method("liegt_heute") and not w.liegt_heute():
			continue
		for p in main.players_node.get_children():
			if main.cave_of(p.global_position) < 0 and main._flat(p.global_position).distance_to(main._flat(w.node.position)) < float(w.get("radius") if w.get("radius") else 3.0) + WILD_NAH:
				daten().w[str(w.node.name)] = _wo(w)
				neu = true
				break
	if neu:
		main.sync_prog.rpc(main.prog)


## mit Stelle, weil manche Orte wandern
func _wo(w: Node) -> String:
	return "%d,%d" % [int(w.node.position.x), int(w.node.position.z)]


func war_dort(w: Node) -> bool:
	return main.prog.get("eck", {}).get("w", {}).get(str(w.node.name), "") == _wo(w)


@rpc("authority", "call_local", "reliable")
func neu_fx() -> void:
	if headless or hinweis or main.meld._lernt():  # beim ersten Lernen spricht nur Lumi, der Satz kommt beim nächsten Fund
		return
	hinweis = true  # einmal je Spielrunde reicht, danach sieht man es auf der Karte
	main.notify_local("Auf der Weltkarte [M] steht ein neues Fragezeichen.")
	main.play_sfx("funkeln", null, -6.0)


func _strom() -> void:
	var __a := Time.get_ticks_usec()
	_x__strom()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  ecken._strom"] = int(main.mt_log.get("  ecken._strom", 0)) + __k


func _x__strom() -> void:
	if headless or main.local_player == null:
		return
	var pp: Vector3 = main._flat(main.local_player.global_position)
	var gebaut := false
	for n in dinge:
		var o := ort(n.z)
		var weit: float = pp.distance_to(o.p)
		if n.node == null and not gebaut and int(o.z) <= int(main.unlocked_zone) and weit < SICHT and steht(n.z):
			errichten(n.z)
			gebaut = true  # höchstens einer je Takt
		elif n.node and (weit > SICHT + 30.0 or not steht(n.z)):
			abreissen(n.z)
		elif n.node:
			n.zeigen()
			for l in n.lichter:
				l.visible = main.is_night()


func errichten(i: int) -> void:
	var __a := Time.get_ticks_usec()
	_x_errichten(i)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  errichten "+str(dinge[i].art)] = int(main.mt_log.get("  errichten "+str(dinge[i].art), 0)) + __k


func _x_errichten(i: int) -> void:
	var n: Node = dinge[i]
	n.node = Node3D.new()
	n.node.name = "Eck%d" % i
	main.add_child(n.node)
	n.node.global_transform = n.xf()
	n.lichter = []
	n.bauen()
	n.zeigen()
	main.unterholz.platz_da(plaetze()[i].p, R)


func abreissen(i: int) -> void:
	var n: Node = dinge[i]
	n.node.queue_free()
	n.node = null
	n.lichter = []
	n.zeigen_fern()


# ---------------------------------------------------------------- Fernrohr

func _am_fernrohr() -> bool:
	return (main.bauwerk != null and main.bauwerk.rohr_an) or (main.funktionen != null and main.funktionen.garten != null and main.funktionen.garten.fernrohr_an)


## Jedes Fernrohr ruft das auf (auch Aussichtspunkte): was gerade im Rohr liegt, kommt auf die Karte
func durchs_rohr() -> void:
	var lp = main.local_player
	if lp == null or lp.cam == null:
		return
	var v: Vector3 = main._flat(-lp.cam.global_basis.z).normalized()
	var liste := []
	for i in plaetze().size():
		var w: Vector3 = main._flat(ort(i).p - lp.global_position)
		if stand_von(i) == 0 and int(ort(i).z) <= int(main.unlocked_zone) + 1 and w.length() < FERN and w.normalized().dot(v) > 0.992:
			liste.append(i)
	if not liste.is_empty():
		req_gesehen.rpc_id(1, liste.slice(0, 6))


@rpc("any_peer", "call_local", "reliable")
func req_gesehen(liste: Array) -> void:
	if not multiplayer.is_server():
		return
	var p: Node3D = main._player(main._sender())
	var neu := false
	for i in liste.slice(0, 6):
		if p and typeof(i) == TYPE_INT and i >= 0 and i < plaetze().size() and int(ort(i).z) <= int(main.unlocked_zone) + 1 and main._flat(p.global_position).distance_to(ort(i).p) < FERN + 20.0:
			neu = gesehen(i) or neu
	if neu:
		main.sync_prog.rpc(main.prog)
		neu_fx.rpc()


# ---------------------------------------------------------------- Netz

@rpc("any_peer", "call_local", "reliable")
func req(i: int, was: String, n: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= dinge.size() or int(ort(i).z) > int(main.unlocked_zone) or main._player(main._sender()) == null:
		return
	dinge[i].bitte(main._sender(), was, n)


@rpc("authority", "call_local", "reliable")
func fx(i: int, was: String, dat: Array) -> void:
	if i >= 0 and i < dinge.size() and (dinge[i].node != null or dinge[i].art in ["wanderer", "kegel", "ameisen"] or Orte.NAMEN.has(dinge[i].art)):
		dinge[i].fx(was, dat)


@rpc("authority", "unreliable_ordered")
func stand_rpc(i: int, art: String, s: Array) -> void:
	if i >= 0 and i < dinge.size() and dinge[i].art == art:  # in den ersten Sekunden einer Runde steht hier noch das Alte
		dinge[i].setze(s)


# ---------------------------------------------------------------- Harz aus frischen Stümpfen

## Host, aus main._after_fall
func baum_faellt(idx: int) -> void:
	if harz.size() < HARZ_MAX and main.t_size[idx] >= 1 and main.t_zone[idx] >= 1 and main.t_zone[idx] <= main.MAX_ZONE and randf() < HARZ_CHANCE:
		harz_fx.rpc(idx, true)


@rpc("authority", "call_local", "reliable")
func harz_fx(idx: int, da: bool) -> void:
	if idx < 0 or idx >= main.t_pos.size():
		return
	if not da:
		if harz.get(idx) != null:
			main.chips(harz[idx].global_position, Color(1.0, 0.6, 0.15), 14)
			harz[idx].queue_free()
		harz.erase(idx)
		return
	harz[idx] = null
	if headless:
		return
	var r: float = main.tree_r(idx)
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh("res://models/ecken.glb", "Harz")
	mi.material_override = main.zonen.blick_stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 60.0
	add_child(mi)
	mi.global_position = main.tree_pos(idx) + Vector3(0, minf(0.9, main.tree_h(idx) * 0.12), 0)
	mi.scale = Vector3.ONE * 0.05
	mi.create_tween().tween_property(mi, "scale", Vector3.ONE * clampf(r * 1.5, 0.9, 2.6), 6.0).set_delay(2.5).set_trans(Tween.TRANS_SINE)
	harz[idx] = mi


## Host, main._on_peer_connected: wer dazukommt, sieht das Harz an den Stümpfen
func an_neuen(id: int) -> void:
	for i in harz:
		harz_fx.rpc_id(id, i, true)


func _harz_pruefen() -> void:
	for i in harz.keys():
		if i >= main.t_state.size() or main.t_state[i] != 1:  # nachgewachsen
			if harz[i] != null:
				harz[i].queue_free()
			harz.erase(i)


@rpc("any_peer", "call_local", "reliable")
func req_harz(idx: int) -> void:
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	if not multiplayer.is_server() or not harz.has(idx) or p == null or main._flat(p.global_position).distance_to(main.tree_pos(idx)) > main.tree_r(idx) + 5.0:
		return
	harz_fx.rpc(idx, false)
	main._give(s, "harz", 1)
	main._tell(s, "Du hast 1 Harz abgezapft.")


# ---------------------------------------------------------------- Eigene Zeichen auf der Karte

@rpc("any_peer", "call_local", "reliable")
func req_marke(px: float, pz: float, bild: String) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not bild in MARKEN or not is_finite(px) or not is_finite(pz) or Vector2(px - main.CENTER.x, pz - main.CENTER.z).length() > float(main.ZR[main.MAX_ZONE]) * 1.1:
		return
	var m: Array = daten().m
	if m.size() >= MARKEN_MAX:
		m.pop_front()
	m.append([snappedf(px, 0.5), snappedf(pz, 0.5), bild, str(main._pname(s))])
	main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_marke_weg(px: float, pz: float) -> void:
	if not multiplayer.is_server() or main._player(main._sender()) == null:
		return
	var m: Array = daten().m
	for i in m.size():
		if absf(float(m[i][0]) - px) < 0.6 and absf(float(m[i][1]) - pz) < 0.6:
			m.remove_at(i)
			main.sync_prog.rpc(main.prog)
			return


func marken() -> Array:
	return main.prog.get("eck", {}).get("m", [])


## Für die Weltkarte: [Ort, Name, Art, gefunden]
func karte() -> Array:
	var a := []
	for n in dinge:
		var s := stand_von(n.z)
		if s > 0 and steht(n.z):
			a.append([ort(n.z).p, name_von(n.art), n.art, s == 2])
	return a


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	for n in dinge:
		if n.node:
			var t: Array = n.target()
			if not t.is_empty():
				return ["c3", self, n.z] + t
	for i in harz:
		if harz[i] != null and d.schaut(harz[i].global_position + Vector3(0, 0.1, 0), 2.6 + main.tree_r(i), 0.86):
			return ["c3", self, -1, i]
	return []


func prompt(t: Array) -> String:
	return "[E] Harz abzapfen" if t[2] < 0 else dinge[t[2]].prompt(t.slice(3))


func use(t: Array) -> void:
	if t[2] < 0:
		req_harz.rpc_id(1, t[3])
	else:
		dinge[t[2]].use(t.slice(3))


## main._fill_overlay: Karls Brief
func fenster(ob: Node) -> void:
	main.overlay_title.text = "ALTER BRIEF"
	main.guistil.kachel(ob, "f_brief", main.guistil.GOLD, brief[0], "[font_size=21]%s[/font_size]" % tr(brief[1]), [])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var zone: int = main.unlocked_zone
	var geld: float = main.money
	var inv: Dictionary = main.inv.duplicate(true)
	main.unlocked_zone = main.MAX_ZONE
	main.prog["eck"] = {"s": 160}
	daten()["n"] = neue_plaetze(160, 1)
	var eng := 99.0
	for i in plaetze().size():
		var o := ort(i)
		eng = minf(eng, float(o.frei))
		if float(o.frei) < -0.5 or main.zone_at(o.p) != int(o.z):
			f.append("ecken platz %d z%d frei %.1f" % [i, o.z, o.frei])
		for j in range(maxi(0, i - 4), i):
			if ort(j).p.distance_to(o.p) < R * 2.0 + 2.0:
				f.append("ecken %d zu nah an %d" % [i, j])
		if not frei_halten(o.p) or not d.frei_halten(o.p):
			f.append("ecken frei %d" % i)
	for t in main.t_pos.size():  # kein Baum im Platz
		if _drin(main.t_pos[t]):
			f.append("ecken baum %d" % t)
			break
	for saat in [1, 160, 999]:
		var a := mischen(saat)
		if a != mischen(saat) or a.count("gold") != 1 or a.count("unbekannt") != 1 or a.count("regenbogen") != 2:
			f.append("ecken mischen %d" % saat)
		for i in range(1, a.size()):
			if a[i] == a[i - 1]:
				f.append("ecken doppelt %d %d" % [saat, i])
		var neu := neue_plaetze(saat, 1)
		var b := mischen(saat, 1, neu)
		for art in NEU:
			if b.count(art) != 1 or b.find(art) < (NEU_AB - 1) * JE_ZONE:
				f.append("ecken neu %d %s" % [saat, art])
		if ARTEN.keys().any(func(q): return not q in b):
			f.append("ecken Art fehlt %d" % saat)
		for i in a.size():
			if not i in neu and a[i] != b[i]:
				f.append("ecken alt bleibt %d" % i)
	for r in range(1, 6):   # Update 200: jede Art in jeder Welt, und kein anderer Ort verschwindet
		for saat in range(1, 41):
			var a := mischen(saat, r)
			var neu := neue_plaetze(saat, r)
			var b := mischen(saat, r, neu)
			for art in NEU:
				if b.count(art) != 1:
					f.append("ecken Runde %d Welt %d: %s steht %d mal da" % [r, saat, art, b.count(art)])
			for i in a.size():
				if not i in neu and a[i] != b[i] or i in neu and not a[i] in b:
					f.append("ecken Runde %d Welt %d: %s ist weg" % [r, saat, a[i]])
			if neue_plaetze(saat, r, neu) != neu:
				f.append("ecken Runde %d Welt %d: Plätze wechseln" % [r, saat])
			var halb := neu.slice(0, 9)   # ein Stand von früher behält, was dasteht
			var c := mischen(saat, r, halb)
			var voll := mischen(saat, r, neue_plaetze(saat, r, halb))
			if halb.any(func(i): return c[i] != voll[i]) or NEU.any(func(q): return not q in voll):
				f.append("ecken Runde %d Welt %d: alter Stand" % [r, saat])
	daten().f = {"20": 2, "21": 2}   # alter Spielstand: was schon gefunden ist, bleibt stehen
	if neue_plaetze(160, 1).any(func(q): return q < 22):
		f.append("ecken gefunden ersetzt")
	daten().f = {}
	if mischen(1) == mischen(2):
		f.append("ecken immer gleich")
	aufstellen(160)
	for art in ARTEN:
		if main.icon_tex("eck_" + art) == null:
			f.append("ecken bild " + art)
	var gebaut := {}
	for n in dinge:
		if gebaut.has(n.art):
			continue
		gebaut[n.art] = true
		errichten(n.z)
		n.bild(0.1)
		n.lauf(0.1)
		if n.node.get_child_count() < 2:
			f.append("ecken bau " + n.art)
		if n.art in NEU:
			f.append_array(_probe(n))
			daten().f.erase(str(n.z))
		abreissen(n.z)
		if n.art in ["maulwurf", "ballonigel", "turm"]:   # wer später dazukommt, bekommt den Stand
			n.setze([3])
			errichten(n.z)
			if n.stand() != [3] or n.art != "maulwurf" and n.n != 3:
				f.append("ecken stand " + n.art)
			n.setze([0])
			abreissen(n.z)
	if gebaut.size() != ARTEN.size():
		f.append("ecken arten %d" % gebaut.size())
	var g0: float = main.money
	if not gesehen(3) or gesehen(3) or karte().size() != 1 or karte()[0][3]:
		f.append("ecken gesehen")
	fertig(3, 1)
	var g1: float = main.money
	fertig(3, 1)
	if g1 <= g0 or main.money != g1 or zahl_gefunden() != 1 or not karte()[0][3]:
		f.append("ecken lohn")
	var wald_: Array = main.funktionen.module.filter(func(m): return m.get("wild") and m.node)
	if not wald_.is_empty():  # Update 221: erst wer da war, sieht den Ort auf der Karte, und wandert er weiter, steht dort nichts mehr
		var w0: Node = wald_[0]
		var vor: Vector3 = w0.node.position
		var neu_hier := not war_dort(w0)
		daten().w[str(w0.node.name)] = _wo(w0)
		var war := war_dort(w0)
		w0.node.position += Vector3(5, 0, 0)
		if not neu_hier or not war or war_dort(w0):
			f.append("ecken war_dort")
		w0.node.position = vor
	req_marke(main.CENTER.x + 10.0, main.CENTER.z, "herz")
	req_marke(1e9, 0.0, "herz")
	req_marke(0.0, 0.0, "boese")
	if marken().size() != 1:
		f.append("ecken marke")
	req_marke_weg(main.CENTER.x + 10.0, main.CENTER.z)
	if not marken().is_empty():
		f.append("ecken marke weg")
	_abraeumen()
	main.unlocked_zone = zone
	main.money = geld
	main.inv = inv
	print("ECKEN %d Plätze, engster %.1f m Luft, Fehler: %s" % [plaetze().size(), eng, f])
	return f


func _drin(p: Vector2) -> bool:
	for c in _felder.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
		if c[1] > R and Vector2(p.x - c[0].x, p.y - c[0].z).length() < R:
			return true
	return false


## So spielt man jede neue Art zu Ende: [Wunsch, wie oft, was dann bei allen ankommt]
const PROBE := {"huhnhaus": ["still", 1, [1]], "falter": ["r", 1, [2]], "glas": ["d", 1, [0]], "maulwurf": ["tipp", 5, [1, 5, 0]], "katapult": ["los", 1, [0.0, 1]], "ballonigel": ["p", 6, [6]], "froschchor": ["d", 1, []],
	"nachmacher": ["salto", 1, []], "windrad": ["alle", 1, []], "schnecken": ["los", 1, [160]], "schaukel": ["s", 6, [6]], "elefant": ["s", 4, [4, 1]], "riesenei": ["warm", 3, [3]], "turm": ["s", 60, [8]], "karussell": ["s", 3, [0.9, 0.4]]}


## Selbsttest: anfangen, zu Ende spielen, muss gefunden sein
func _probe(n: Node) -> Array:
	var lp: Node3D = main._player(1)
	if lp == null:
		return []
	var ort_: Vector3 = lp.global_position
	lp.global_position = n.welt(Vector3(0, 0.2, -3.0))
	for k in int(PROBE[n.art][1]):
		n.ms = {}
		n.bitte(1, PROBE[n.art][0], n.loch if n.art == "maulwurf" else (3142 * 2 - 1605 if n.art == "katapult" else 0))
		n.bild(0.1)
		n.lauf(0.1)
		n.physik(0.1)
	if n.art == "schnecken":   # Zieleinlauf
		n.ms = {"ab": Time.get_ticks_msec() - 20000}
		n.bitte(1, "ziel", 0)
	for k in 200:
		n.bild(0.1)
	n.target()
	lp.global_position = ort_
	return [] if stand_von(n.z) == 2 else ["ecken probe " + n.art]


## --ecken oder --ecken=tuer,echo: Kontrollbilder
const BLICK := {"schatz": [Vector3(2.6, 0, -4.4), Vector3(0, 1, 0)], "wasserfall": [Vector3(2.0, 0, -11.0), Vector3(0, 2, -4)], "tuer": [Vector3(2.6, 0, -9.5), Vector3(0, 3, 0)], "gesicht": [Vector3(1.6, 0, -6.0), Vector3(0, 3, 0)], "lager": [Vector3(1.4, 0, -6.4), Vector3(0.6, 0.6, 0)], "papagei": [Vector3(-1.0, 0, -5.5), Vector3(-0.6, 3, 0)], "tiere": [Vector3(0.4, 0, -3.6), Vector3(0, 0.6, 2)], "wanderer": [Vector3(0.6, 0, -4.6), Vector3(0.3, 1, 0)], "huegel": [Vector3(1.4, 0, -8.6), Vector3(0, 1.6, 0)],
	"echo": [Vector3(0, 0, -7.5), Vector3(0, 2, 0)], "bruecke": [Vector3(0.6, 0, -11.0), Vector3(0, 3, 0)], "ameisen": [Vector3(0.4, 0, -7.2), Vector3(0, 0, -2)], "regenbogen": [Vector3(3.5, 0, -8.0), Vector3(0, 1, 3)],
	"huhnhaus": [Vector3(3.0, 0, -8.5), Vector3(0, 3.2, 0.6)], "falter": [Vector3(3.0, 0, -10.0), Vector3(0, 4, 0)], "glas": [Vector3(2.0, 0, -9.0), Vector3(0, 4.2, 0)], "maulwurf": [Vector3(1.4, 0, -6.0), Vector3(-0.3, 0.8, 0)], "katapult": [Vector3(4.6, 0, -8.5), Vector3(0, 2.4, 1)],
	"ballonigel": [Vector3(1.6, 0, -8.0), Vector3(0, 3.0, 0.8)], "froschchor": [Vector3(1.6, 0, -8.0), Vector3(0, 1.0, 0)], "nachmacher": [Vector3(1.0, 0, -6.0), Vector3(0, 2.2, 1)], "windrad": [Vector3(1.0, 0, -8.5), Vector3(0, 2.4, 0)], "schnecken": [Vector3(3.0, 0, -7.0), Vector3(-0.4, 0.8, 0.6)],
	"schaukel": [Vector3(3.4, 0, -10.5), Vector3(0, 4.0, 1)], "elefant": [Vector3(3.0, 0, -8.5), Vector3(0, 2.4, 1)], "riesenei": [Vector3(1.8, 0, -7.5), Vector3(0, 1.4, 0)], "turm": [Vector3(1.0, 0, -7.5), Vector3(0.3, 2.0, 0.4)], "karussell": [Vector3(3.0, 0, -10.5), Vector3(0, 2.4, 0.8)],
	"leuchtturm": [Vector3(3.5, 0, -14.0), Vector3(0, 5.5, 1.6)], "uboot": [Vector3(1.5, 0, -8.5), Vector3(0, 1.5, 0.9)], "drache": [Vector3(3.0, 0, -8.5), Vector3(0, 2.4, 1)], "klavier": [Vector3(3.0, 0, -8.5), Vector3(0, 1.2, 1)]}

func posen(nur: PackedStringArray) -> void:
	for a in ARTEN.keys() + Orte.SPAET:
		if not nur.is_empty() and not a in nur:
			continue
		for teil in ["", "_b"]:
			main.shot_posen.append(["eck_%s%s" % [a, teil], _bild.bind(a, teil)])
	if nur.is_empty() or "karte" in nur:
		main.shot_posen.append(["eck_karte", func():
			_vorbereiten()
			for n in dinge:
				if n.z < 14:
					daten().f[str(n.z)] = 2 if n.z % 3 else 1
			for i in MARKEN.size():
				daten().m.append([main.CENTER.x - 160.0 + i * 45.0, main.CENTER.z + 120.0, MARKEN[i], "Test"])
			main.unlocked_zone = 25
			main.open_overlay("weltkarte")
			main.karte.fokus = Vector2(main.CENTER.x, main.CENTER.z)
			main.karte.zoom = 4.5
			await get_tree().create_timer(3.0).timeout
			main.karte.blatt.queue_redraw()])


func _vorbereiten() -> void:
	main.unlocked_zone = 25
	if _saat != 160:
		main.prog["eck"] = {"s": 160}
		daten()["n"] = neue_plaetze(160, 1)
		aufstellen(160)


func _bild(art: String, teil: String) -> void:
	if art in Orte.SPAET:   # erst ab Runde 2
		main.unlocked_zone = 25
		main.season = 2 if Orte.zone_von(art, Orte.plan(2)) > 0 else 3
		main.prog["eck"] = {"s": 160}
		daten()["n"] = neue_plaetze(160, main.season)
		aufstellen(160)
	else:
		_vorbereiten()
	main.open_overlay("")
	main.day_time = 0.92 if teil != "" and art in ["glas", "leuchtturm"] else 0.45   # was leuchtet, sieht man nachts
	main.world_event = ""
	d.klima.force = "trocken"
	var n: Node = dinge.filter(func(e): return e.art == art)[0]
	var b: Array = BLICK.get(art, [Vector3(2.4, 0, -10.0), Vector3(0, 1.6, 0)])
	if art == "wasserfall" and teil != "":
		b = [Vector3(-1.4, 0, -2.6), Vector3(0.4, 1, 1.6)]
	elif art == "tuer" and teil != "":
		b = [Vector3(0, 0.1, -2.2), Vector3(0, 1, 1)]
	elif art == "hohl" and teil != "":
		b = [Vector3(0, 0.1, -4.8), Vector3(0, 1.5, 3)]
	elif art == "huhnhaus" and teil != "":   # nah genug, um durch die offene Tür zu schauen
		b = [Vector3(1.6, 0, -4.8), Vector3(0, 3.2, 0.6)]
	elif art == "leuchtturm" and teil != "":
		b = [Vector3(-1.0, 0, -11.0), Vector3(0, 5.5, 1.6)]
	elif art == "echo" and teil != "":
		b = [Vector3(1.6, 0, -3.4), Vector3(-3.4, 2, 0)]
	elif art == "unbekannt" and teil != "":
		b = [Vector3(0.6, 0, -4.6), Vector3(0, 3, 4)]
	elif art == "kegel" and teil != "":
		b = [Vector3(4.6, 0, -9.0), Vector3(-0.4, 1, -2)]
	elif art == "seerosen" and teil != "":
		b = [Vector3(1.0, 0, -9.0), Vector3(0, 0.6, 0)]
	main._pose(n.welt(b[0]), n.welt(b[1]), 0.42 if teil != "" and art in ["glas", "leuchtturm", "huhnhaus"] else -0.12)
	main.zonen.sofort(n.mitte())
	if n.node == null:
		errichten(n.z)
	if teil != "":
		match art:
			"tuer", "schatz": daten().x[str(n.z)] = 3
			"bruecke": daten().x[str(n.z)] = 1
			"regenbogen": daten().x[str(n.z)] = 2
			"lager":
				daten().x[str(n.z)] = n.heute_nr() * 10 + 3
				daten()["tag"] = n.heute_nr()
				n.fx("brief", [])
			"gesicht": n.fx("kitzel", [4])
			"huegel": n.fx("streichel", [3])
			"echo": n.fx("ruf", [0])
			"ameisen": n.fx("krume", [])
			"kegel": n.fx("los", [])
			"papagei": n.fx("sag", [1, "Opa hat 12 Bäume gefällt"])
			"gold": n.fx("schuettel", [])
			"seerosen": n.fx("auf", [])
			"unbekannt": n.fx("stiefel", [])
			"wasserfall": n.fx("sag", [1])
			"hohl": n.fx("lied", [])
	n.zeigen()
	if teil != "" and art in Orte.SPAET:
		daten().x[str(n.z)] = 1
		n.fx("vor" if art == "klavier" else "tipp", [1])
	if teil != "" and art in NEU:
		n.fx(PROBE[art][0], PROBE[art][2])
		if art == "riesenei":
			daten().x[str(n.z)] = 3
	await get_tree().create_timer(1.5 if art == "katapult" else (4.6 if art in ["uboot", "drache", "glas"] else 3.2)).timeout
	main._pose(n.welt(b[0]), n.welt(b[1]), 0.42 if teil != "" and art in ["glas", "leuchtturm", "huhnhaus"] else -0.12)
	if teil == "":
		for t in main.stationen._treffer(n.node, main.find_children("*", "MeshInstance3D", true, false), AABB(Vector3(-5.2, 0.4, -5.2), Vector3(10.4, 4.0, 10.4))):
			print("ECKCHECK %s %s %s" % [art, t.get_path(), n.hier(t.global_position)])
