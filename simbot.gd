extends Node
## Prüf-Spieler (--simbot=STUNDEN, Adrian: "gründlich testen"): spielt ein neues Spiel im Zeitraffer mit den echten
## Regeln des Hosts. Er hackt über main.req_chop (alle Boni, Krit, Meisterschaft, Level, Aufträge), sammelt die echten
## Stämme ein, läuft zum nächsten Verkaufspunkt (Laufzeit = Weg / Tempo), verkauft über main.req_sell, stellt Helfer
## ein, kauft Werkzeug, Rucksack, Mühle, Upgrades, Stations-Ausbau und Zonen, fällt Wächter und verteilt Werte-Punkte.
## Er druckt jede Spielstunde eine Zeile "SIMBOT" und bei jeder neuen Zone "SIMBOT ZONE".
## Helfer (Helfer-Plan): stellt so viele ein, wie Plätze da sind, setzt 3 als Fäller in den Wald (aktuelle Zone),
## 1 an den Sägebock, schickt 1 auf Erkundung, 1 wird Träger. "SIMBOT HELFER" zeigt das Helfer-Geld getrennt
## (main.helfer_geld) und seinen Anteil an allem, was in der Stunde reinkam (Verkauf + sonst).
## Nicht drin: Früchte/Buffs essen, Minispiele, Fabrik, Schubkarre, Prestige (Grenzen der Messung).
## Update 158: die Uhr hängt nicht mehr an der Bildrate (Rest-Zeit wird mitgenommen, höchstens SCHRITT Spielzeit je Bild),
## er kauft auch Waffen, Fähigkeiten und Transport, fällt am Ende den Mega-Baum und druckt "SIMBOT NEU" (was ist neu?) und
## je Zone die längste Strecke ohne etwas Neues ("SIMBOT LEER"). Der volle Weg läuft damit auf GitHub in einem Lauf.
## --simrunden=N: nach dem Mega-Baum beginnt er die nächste Runde und spielt weiter, bis Runde N eine Stunde alt ist. "SIMBOT RUNDE"
## zeigt je Runde, was vom Spielstand wieder von vorn anfängt, "SIMBOT STAND" ist der Spielstand am Ende der Runde und der Messung (gzip, base64).
## --wurzelwaechter: alle Wächter kämpfen wie vor Update 199 (zum Vergleich der Kampf-Dauer).
## --nebenbei: holt jeden Spieltag die ganze Erfahrung für Lieder, Fische und Hilfe dazu (der schnellste mögliche Fall).
## --simstand=res://datei.json fängt mit einem solchen Spielstand an.

var main: Node
var stunden := 10.0
var aktiv := false
var uhr := 0.0
var mess := [0.0, 0.0, 0.0, 0.0, 0.0]
var warte := 0.0
var zustand := "suchen"
var ziel := -1
var ziel_pos := Vector3.ZERO
var schlaege := 0
var schlaege_liste: Array = []
var hackzeit := 0.0       # Sekunden am Baum in dieser Stunde
var listen := {}      # Zone -> Array der Baum-Indizes, nah an der Mitte zuerst
var zeiger := {}
var lager_noetig := 0
var std_naechste := 3600.0
var geld_alt := 0.0
var verkauf_std := 0.0
var lager_dran := false
var sonst_std := 0.0
var spruenge := {}  # Betrag (gerundet) -> wie oft: zeigt, welche Quelle das meiste bringt
var zone_alt := 1
var spar_naechste := 600.0
var reihe: Array = []
var helfer_alt := 0.0
var waechter_id := -1
var waechter_ab := 0.0            # Uhr, als er losging (der Weg zählt mit, spät sind das Minuten)
var kampf := [0.0, 0.0, 0.0, 0.0, 0]  # Update 224: Weg, Stamm, Knoten, Tricks in Sekunden, Zahl der Tricks
var letzter_ort := Vector3.ZERO
## Update 224: so schnell wie ein normaler Mensch, nicht wie ein perfekter. Vorher holte er Stämme ohne Weg, kaufte im Vorbeigehen und stand nie still,
## das waren 7,7 Bäume in der Minute. Der Prüfer mit Beinen (mensch.gd, läuft, sammelt und kauft wirklich) ist die Bremse nach unten.
const KRIT := 0.2       # so oft trifft man den leuchtenden Ring
const ZIELEN := 1.5     # Sekunden je Baum: hinstellen, hinschauen, um den Stamm herum
const STAMM := 0.7      # je Stamm, den man holt
const LADEN := 10.0     # am Verkaufs-Kreis: hinein, schauen, was es gab, wieder los
const KAUF := 8.0       # je Kauf: durchs Lager zum Gebäude, lesen, drücken
const PAUSE := 1.15     # Lumi zuhören, Meldungen, sich umsehen
const AUSWEICHEN := 1.25  # am Wächter: Wellen und Nüssen aus dem Weg gehen
const SCHRITT := 0.4     # so viel Spielzeit rechnet ein Bild
const MAX_SCALE := 150.0
var neu_t := 0.0          # wann zuletzt etwas Neues kam
var neu_was := "Start"
var kauf_t := 0.0
var spar_t := 0.0
var spar_leer := {}       # Zone -> Minuten ohne irgendeinen Kauf, auch ohne Schleifen
var nichts_naechste := 0.0
var nichts_t := 0.0
var nichts := {}          # Zone -> Minuten am Stück, in denen das Geld für gar nichts reicht
var kauf_leer := {}       # Zone -> [Minuten ohne Kauf, danach]
var leer := {}            # Zone -> [Minuten, davor, danach]
var zonen_t := {}         # Zone -> Stunde
var bilder := 0
var opa_bis := 0.0         # so lange ist er mit Opas Aufgaben beschäftigt und verkauft nichts
var gross := {}           # Länge aller Listen nach der ersten Stunde (technik)
var runden := 1            # --simrunden
var ab := 0.0             # uhr am Anfang dieser Runde
var meld_n: Array = []    # Meldungen je 10 Minuten (ohne "hat Holz verkauft")


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--simbot="):
			stunden = float(a.substr(9))
		elif a.begins_with("--simrunden="):
			runden = int(a.substr(12))
		elif a.begins_with("--opakraft="):  # Update 163: Tempo von Opas Axt ausprobieren
			main.beute.opa_kraft = float(a.substr(11))
		elif a.begins_with("--domino="):
			main.opa_domino = float(a.substr(9))


func _process(delta: float) -> void:
	if not aktiv:
		if main.in_game and main.local_player and not main.prog.is_empty():
			aktiv = true
			Engine.time_scale = 25.0
			Engine.max_physics_steps_per_frame = 16
			Engine.max_fps = 0
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--simstand="):
					main.save_path = a.substr(11)
					var wirt: String = str(main.SPEICHER.lesen(main.save_path).daten.get("prog", {}).get("wirt", ""))
					if wirt != "":  # sonst fehlen dem Prüf-Spieler Äxte und Werte-Punkte, die hängen am Namen
						main.local_player.player_name = wirt
					main.load_game()
			main.save_path = "user://sim.json"
			main.hud2.set_process(false)  # Anzeige braucht hier niemand
			geld_alt = main.money
			zone_alt = main.unlocked_zone
			letzter_ort = main._flat(main.station_pos.muehle)
			print("SIMBOT start geld=%s zone=%d" % [main.fmt(main.money), main.unlocked_zone])
		return
	uhr += delta
	bilder += 1
	meld_n.resize(maxi(meld_n.size(), int(uhr / 600.0) + 1))
	meld_n[int(uhr / 600.0)] = main.meld.gezaehlt
	Engine.time_scale = lerpf(Engine.time_scale, clampf(SCHRITT * Engine.time_scale / maxf(delta, 0.0001), 5.0, MAX_SCALE), 0.1)
	_buchen()
	_laeuft()
	if main.unlocked_zone != zone_alt:
		zone_alt = main.unlocked_zone
		zonen_t[zone_alt] = uhr / 3600.0
		neu("Zone %d" % zone_alt)
		print("SIMBOT ZONE %d nach %.2f Std (lvl %d, werkzeug %d %s, rucksack %d)" % [zone_alt, uhr / 3600.0, int(main.prog.get("lvl", 0)), main.tool_level, main.TOOL_TIERS[main.tool_tier()].name, main.bag_cap(1)])
	_reihen()
	if uhr >= spar_naechste:  # reicht das Geld zu lang oder zu kurz?
		var krumm: Array = main.KOPIE_FORM.falsch(JSON.parse_string(JSON.stringify(main.prog)), main.KOPIE_FORM.FORM)
		if not krumm.is_empty():
			push_error("SIMBOT KOPIE falsche Form: %s" % [krumm])
		spar_naechste += 600.0
		var preise: Array = _optionen().map(func(o): return float(o[0]))
		preise.sort()
		print("SIMBOT GELD %.2f Std Zone %d: %s da, %d Wünsche, der billigste %s, Level fehlt %d" % [uhr / 3600.0, main.unlocked_zone, main.fmt(main.money), preise.size(), main.fmt(preise[0]) if preise.size() > 0 else "keiner", main.lvl_fehlt(main.unlocked_zone + 1)])
	if "--wurzelwaechter" in OS.get_cmdline_user_args():
		main.waechter.trick.erzwungen = ["wurzel"]
	if uhr >= nichts_naechste:
		nichts_naechste = uhr + 60.0
		_brett_kauf()
		if "--nebenbei" in OS.get_cmdline_user_args():  # Update 199: jemand holt jeden Tag alles an Erfahrung neben dem Hacken
			while main.funktionen.erfahrung.geben(1, "lied") > 0:
				pass
	if uhr >= std_naechste:
		_bericht()
		std_naechste += 3600.0
	if main.won and main.season < runden:
		_neue_runde()
	if uhr >= stunden * 3600.0 or main.won or runden > 1 and main.season >= runden and uhr - ab > 3600.0:
		_ende()
		return
	warte -= delta / PAUSE
	for _n in 30:  # mehrere Schritte je Bild, die Zeit dazwischen geht nicht verloren
		if warte > 0.0:
			break
		match zustand:
			"suchen":
				_suchen()
			"hacken":
				_hacken()
			"sammeln":
				_sammeln()
			"waechter":
				_waechter()


## vv-kauf: jede Minute schauen, ob das Geld für irgendetwas reicht. Eine Rate am Holzbrett bezahlt man, sobald es geht, der Weg zählt mit 30 s.
func _brett_kauf() -> void:
	if zustand == "waechter" or uhr < opa_bis:  # der Kampf und Opas Aufgaben zählen nicht als Warten
		nichts_t = uhr
		spar_t = minf(uhr, spar_t + 60.0)
		return
	var w: Node = main.funktionen.wuensche
	for id in w.offen():
		if main.money >= w.preis(id):
			w.kaufen(id, main._pname(1))
			neu("Wunsch %s %d" % [id, w.teile(id)])
			spar_leer[main.unlocked_zone] = maxf(float(spar_leer.get(main.unlocked_zone, 0.0)), (uhr - spar_t) / 60.0)
			spar_t = uhr
			nichts_t = uhr
			geld_alt = main.money
			warte += 30.0
			break
	var preise: Array = _optionen().map(func(o): return float(o[0])).filter(func(x): return x > 0.0)
	if not preise.is_empty() and main.money < preise.min():
		nichts[main.unlocked_zone] = maxf(float(nichts.get(main.unlocked_zone, 0.0)), (uhr - nichts_t) / 60.0)
	else:
		nichts_t = uhr


func _kaufpause(was: String) -> void:
	var k := (uhr - kauf_t) / 60.0
	if k > float(kauf_leer.get(main.unlocked_zone, [0.0])[0]):
		kauf_leer[main.unlocked_zone] = [k, was]
	kauf_t = uhr


## etwas Neues für den Spieler: merkt sich die längste Strecke ohne Neues in jeder Zone
func neu(was: String) -> void:
	var m := (uhr - neu_t) / 60.0
	var z: int = main.unlocked_zone - (1 if was.begins_with("Zone ") else 0)
	if m > float(leer.get(z, [0.0])[0]):
		leer[z] = [m, neu_was, was]
	if ["Bau ", "Wunsch", "Upgrade", "Ausbau", "Waffe", "Fähig", "Transport"].any(func(x): return was.begins_with(x)):  # vv-mitte: so lange wartet man auf den nächsten Kauf
		_kaufpause(was)
	print("SIMBOT NEU %.2f Std Zone %d: %s (nach %.0f min)" % [uhr / 3600.0, main.unlocked_zone, was, m])
	neu_t = uhr
	neu_was = was


## Der Mega-Baum ist geschafft: Bilanz, dann über den Ur-Altar in die nächste Runde
func _neue_runde() -> void:
	_bilanz()
	_stand()
	var vor: Dictionary = main.prog.duplicate(true)
	main.req_prestige()
	var anders: Array = vor.keys().filter(func(k): return not main.prog.has(k) or main.prog[k] != vor[k])
	print("SIMBOT RUNDE %d beginnt: %s Geld, %d Blätter, Zone %d, Level %d. Neu angefangen: %s" % [main.season, main.fmt(main.money), main.blades, main.unlocked_zone, int(main.prog.get("lvl", 0)) + 1, anders])
	while true:  # die goldenen Sägeblätter ausgeben, immer das Billigste
		var kauf: Array = main.TALENTS.keys().filter(func(k): return main.talent_open(k) and main.tal(k) < int(main.TALENTS[k].max) and main.talent_cost(k) <= main.talent_points())
		if kauf.is_empty():
			break
		kauf.sort_custom(func(a, b): return main.talent_cost(a) < main.talent_cost(b))
		main.req_talent(kauf[0])
	print("SIMBOT RUNDE %d Baum der Fähigkeiten: %s" % [main.season, main.talents])
	print("SIMBOT RUNDE %d behält: %s" % [main.season, vor.keys().filter(func(k): return not k in anders and str(vor[k]).length() > 2)])
	ab = uhr
	neu_t = uhr
	neu_was = "Runde %d" % main.season
	leer = {}
	spar_leer = {}
	nichts = {}
	zonen_t = {}
	zone_alt = main.unlocked_zone
	listen = {}
	zeiger = {}
	waechter_id = -1
	lager_noetig = 0
	geld_alt = main.money
	zustand = "suchen"
	letzter_ort = main._flat(main.station_pos.muehle)
	var herz: Array = main.draussen.megawelt.KEYS.map(func(k): return main.draussen.spaet.DINGE[k][1])
	reihe = reihe.filter(func(k): return not k.begins_with("Ecke") and not k in herz)


func _stand() -> void:
	var roh: PackedByteArray = main.SPEICHER.als_text(main.spielstand()).to_utf8_buffer()
	print("SIMBOT STAND %d %d %s" % [main.season, roh.size(), Marshalls.raw_to_base64(roh.compress(FileAccess.COMPRESSION_GZIP))])


## Eine Zeile je Zone und was in dieser Runde da war
func _bilanz() -> void:
	print("SIMBOT SPARPAUSE je Zone in Minuten, Schleifen zählt mit, ohne den Wächter-Kampf: ", spar_leer)
	print("SIMBOT NICHTS BEZAHLBAR je Zone, Minuten am Stück: ", nichts)
	for z in leer:
		print("SIMBOT LEER Zone %d: %.0f min zwischen %s und %s" % [z, leer[z][0], leer[z][1], leer[z][2]])
	print("SIMBOT RUNDE %d WEG %s Mega-Baum %s nach %.1f Std" % [main.season, ", ".join(zonen_t.keys().map(func(z): return "z%d %.1f" % [z, zonen_t[z] - ab / 3600.0])), "gefallen" if main.won else "steht", (uhr - ab) / 3600.0])
	var d: Node = main.draussen
	var orte: Array = preload("res://runde_orte.gd").jetzt(main)
	print("SIMBOT RUNDE %d INHALT Kapitel %s, Wächter %s, Szenen %s, Leute fertig %d, Ereignisse %s, Jahr %s, Orte %s, fehlen %s, Insel %s" % [main.season, main.prog.kap.get("r", main.prog.kap.n) if main.prog.has("kap") else 0,
		main.prog.get("waechter"), d.neu.teile.zwischen.fertige().size(), range(1, 26).filter(func(z): return main.funktionen.zonenleute.fertig(z)).size(), main.prog.get("spaet", {}).get("er"), d.insel.runde.wuchs.jahr(),
		orte.map(func(o): return "%s z%d" % [o[0], o[1]]), orte.filter(func(o): return not d.ecken.dinge.any(func(n): return n.art == o[0] and n.zone() == int(o[1]))).map(func(o): return o[0]), main.prog.get("insel", {}).get("teil", 0)])


## Was von allein dazukommt (spassort, neuort, waldneu), und was ein Mensch in der Zone findet, wenn 8 Minuten nichts Neues war
func _reihen() -> void:
	if uhr > 1500.0 and main.tutor and not main.tutor.fertig():  # Lumis Schritte klickt der Prüf-Spieler nicht, sonst käme die Reihe nie
		main.cfg["tut"] = main.tutor.FERTIG
	var da: Array = main.prog.get("spass169", {}).get("da", []).duplicate()
	for i in int(main.prog.get("r170", {}).get("n", 0)):
		da.append(preload("res://neuort.gd").REIHE[i][0])
	da.append_array(main.draussen.neu.AB.keys().filter(main.draussen.neu.frei))
	for k in da:
		if not k in reihe:
			reihe.append(k)
			neu("Reihe " + k)
	if uhr - neu_t < 480.0:
		return
	var z: int = main.unlocked_zone
	var funde := []
	for k in main.draussen.spaet.DINGE:
		if main.draussen.spaet.zn(k) == z and not k in main.draussen.spaet.EREIGNISSE:
			funde.append(main.draussen.spaet.DINGE[k][1])
	for o in main.draussen.verborgen.ORTE:
		if o[2] == z and o[0] != "tuer":
			funde.append(o[4])
	funde.append_array(["Ecke %d a" % z, "Ecke %d b" % z, "Leute %d" % z, "Musikant %d" % z])
	for k in funde:
		if not k in reihe:
			reihe.append(k)
			neu("Fund " + k)
			return


## Wächst etwas über Stunden? Knoten, Objekte, Speicher und jede Liste, die seit der ersten Stunde größer wurde
func technik() -> void:
	var t := Time.get_ticks_usec()
	var text: String = main.SPEICHER.als_text(main.spielstand())
	t = Time.get_ticks_usec() - t
	print("SIMBOT TECHNIK h=%.0f knoten=%d verwaist=%d objekte=%d dateien=%d speicher=%.1f MB stand=%d KB in %.1f ms" % [uhr / 3600.0,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		OS.get_static_memory_usage() / 1048576.0, text.length() / 1024, t / 1000.0])
	var jetzt := _groessen()
	if gross.is_empty():
		gross = jetzt
		return
	var mehr := jetzt.keys().filter(func(k): return jetzt[k] > 30 and jetzt[k] > gross.get(k, 0) * 1.3)
	mehr.sort_custom(func(a, b): return jetzt[a] - gross.get(a, 0) > jetzt[b] - gross.get(b, 0))
	print("SIMBOT WUCHS h=%.0f %s" % [uhr / 3600.0, ", ".join(mehr.slice(0, 25).map(func(k): return "%s %d>%d" % [k, gross.get(k, 0), jetzt[k]]))])


## Länge jeder Liste in main und allen Modulen, dazu die Kinder je Knoten mit Skript
func _groessen() -> Dictionary:
	var out := {}
	for k in main.prog:
		if main.prog[k] is Dictionary or main.prog[k] is Array:
			out["prog.%s" % k] = JSON.stringify(main.prog[k]).length()
	var offen: Array = [main]
	while not offen.is_empty():
		var n: Node = offen.pop_back()
		offen.append_array(n.get_children())
		if n.get_script() == null or n == self:
			continue
		var wo: String = n.get_script().resource_path.get_file().get_basename()
		out[wo + "/kinder"] = out.get(wo + "/kinder", 0) + n.get_child_count()
		for e in n.get_property_list():
			if e.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and e.type >= TYPE_DICTIONARY or e.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and e.type == TYPE_NIL:
				var w = n.get(e.name)
				if typeof(w) >= TYPE_DICTIONARY:
					var id := "%s.%s" % [wo, e.name]
					out[id] = maxi(out.get(id, 0), w.size())
	return out


func _ende() -> void:
	set_process(false)
	if not main.won:
		neu("Ende der Messung")
	_bilanz()
	if runden > 1:
		_stand()
	var weg := []
	for z in zonen_t:
		weg.append("z%d %.1f" % [z, zonen_t[z]])
	for z in kauf_leer:
		print("SIMBOT KAUFPAUSE Zone %d: %.0f min bis %s" % [z, kauf_leer[z][0], kauf_leer[z][1]])
	print("SIMBOT WUNDER %d von 12 wach, Bäume %s" % [main.funktionen.wunder.anzahl(), main.prog.get("wunder", {}).get("n", {})])
	var je := []
	for i in meld_n.size():
		je.append(int(meld_n[i] if meld_n[i] else 0) - int(meld_n[i - 1] if i > 0 and meld_n[i - 1] else 0))
	print("SIMBOT MELDUNGEN je 10 min: %s" % [je])
	print("SIMBOT WEG %s %s" % [", ".join(weg), "Mega-Baum %.1f" % (uhr / 3600.0) if main.won else ""])
	print("SIMBOT ERFOLGE %d von %d, offen: %s" % [main.prog.get("erf", []).size(), main.ERFOLGE.size(), ", ".join(main.ERFOLGE.filter(func(e): return not e[0] in main.prog.get("erf", [])).map(func(e): return e[0]))])
	print("SIMBOT ende nach %.1f Std (%d Bilder)" % [uhr / 3600.0, bilder])
	Engine.time_scale = 1.0
	get_tree().quit()


## Geld, das nicht vom Verkauf kommt (Helfer, Aufträge, Level-Geschenke ...)
func _buchen() -> void:
	var d: float = main.money - geld_alt
	if d > 0.0:
		sonst_std += d
		var kl := snappedf(d, pow(10.0, floorf(log(d) / log(10.0))) * 0.5)
		spruenge[kl] = spruenge.get(kl, 0) + 1
	geld_alt = main.money


func _spieler() -> Node3D:
	return main.local_player


func _tempo() -> float:
	return 6.5 * (1.0 + 0.03 * main.ps(1, "tempo"))


func _zone() -> int:
	for z in range(main.unlocked_zone, 0, -1):
		if main.hard_mult(z) >= 1.0:
			return z
	return 1


func _liste(z: int) -> Array:
	if listen.has(z):
		return listen[z]
	var l: Array = []
	for i in main.t_pos.size():
		if int(main.t_zone[i]) == z:
			l.append(i)
	var c: Vector3 = main._flat(main.CENTER)
	l.sort_custom(func(a, b): return main.tree_pos(a).distance_squared_to(c) < main.tree_pos(b).distance_squared_to(c))
	listen[z] = l
	zeiger[z] = 0
	return l


var _camp_t := 3600.0
var _b := -1
var _b_t := 0.0
var _b_d := {}
func _boss() -> bool:
	if _b >= 0 and (not main.specials.has(_b) or float(main.specials[_b].hp) <= 0.0):
		print("BOSS %.2f h offen %d Zone %d wert %d %s: %.0f s" % [uhr / 3600.0, main.unlocked_zone, _b_d.zone, _b_d.wert, _b_d.type, _b_t])
		_b = -1
	if _b < 0:
		for id in main.specials:
			if main.specials[id].type in ["boss", "gold", "juwel", "ent"] and float(main.specials[id].hp) > 0.0:
				_b = id
				_b_t = 0.0
				_b_d = {"zone": int(main.specials[id].get("zone", -1)), "wert": int(main.specials[id].get("wert", -1)), "type": str(main.specials[id].type)}
				break
		if _b < 0:
			return false
	var s: Dictionary = main.specials[_b]
	var st: Vector3 = main._flat(s.pos) + Vector3(float(s.r) + 2.8, 0, 0)
	_spieler().global_position = st + Vector3(0, 1, 0)
	letzter_ort = st
	warte += main.tool_cd()
	_b_t += main.tool_cd()
	main.last_hit[1] = 0
	main.req_chop_special(_b, randf() < KRIT)
	if _b_t > 900.0:
		print("BOSS %.2f h offen %d Zone %d wert %d %s: UEBER 900 s, %.2f Rest" % [uhr / 3600.0, main.unlocked_zone, _b_d.zone, _b_d.wert, _b_d.type, float(s.hp) / float(s.max)])
		main.remove_special(_b)
	return true
func _suchen() -> void:
	if "--simcamp" in OS.get_cmdline_user_args() and uhr > _camp_t:
		_camp_t = uhr + 3600.0
		if main.unlocked_zone > 7 and not main.prog.has("kasi"):
			main.prog["kasi"] = {}
		for z in main.funktionen.campbesuch.LEUTE:
			if z <= main.unlocked_zone:
				main.prog.get_or_add("zq", {})[str(z)] = [1, 0, 0]
		_spieler().global_position = Vector3(0, 1, 275)
		letzter_ort = Vector3(0, 0, 275)
		warte += 500.0
		return
	for k in main.draussen.spaet.EREIGNISSE:  # Update 165: große Ereignisse und der lange Mega-Baum
		if main.draussen.spaet.zn(k) <= main.unlocked_zone and not main.won:
			var dg: Node = main.draussen.spaet.dinge[k]
			var alt := [dg.kap(), dg.s() if k == 25 else 0, dg.wd()[0]]
			var sek: float = dg.bot()
			if sek > 0.0:
				warte += sek
				var nun := [dg.kap(), dg.s() if k == 25 else 0, dg.wd()[0]]
				if alt != nun:
					neu("%s %s" % [main.draussen.spaet.DINGE[k][1], nun])
				return
	if _boss():
		return
	var zh: Node = main.draussen.neu.teile.zwischen  # vv-spaet: die kleinen Szenen in Zone 16 bis 20
	var zh_id: String = zh.akt.get("id", "")
	var zh_s: float = zh.bot()
	if zh_s > 0.0:
		warte += zh_s
		neu("Zwischenhalt " + zh_id)
		return
	var nz: int = main.unlocked_zone + 1
	if waechter_id < 0 and nz <= main.MAX_ZONE and main.lvl_fehlt(nz) <= 0 and main.waechter.blockiert(nz):  # Update 200: das Ziel steht auf der Karte, dafür muss der Rucksack nicht voll sein
		waechter_id = main.waechter._waechter_id()
		waechter_ab = uhr
	if waechter_id >= 0:
		zustand = "waechter"
		return
	var z := _zone()
	var l := _liste(z)
	var k: int = zeiger[z]
	while k < l.size() and (main.t_state[l[k]] != 0 or main._tz_locked(l[k])):
		k += 1
	zeiger[z] = k
	if k >= l.size():
		print("SIMBOT keine Bäume mehr in Zone %d" % z)
		warte += 60.0
		return
	# wie ein Mensch: unter den 60 lagernächsten Bäumen den, der gerade am nächsten steht (sonst springt er quer übers Camp)
	ziel = l[k]
	var best := INF
	for n in range(k, mini(k + 60, l.size())):
		var d: float = letzter_ort.distance_squared_to(main.tree_pos(l[n]))
		if d < best and main.t_state[l[n]] == 0 and not main._tz_locked(l[n]):
			best = d
			ziel = l[n]
	ziel_pos = main.tree_pos(ziel)
	var weg: Vector3 = letzter_ort - ziel_pos
	var stand: Vector3 = ziel_pos + (weg.normalized() if weg.length() > 0.1 else Vector3.BACK) * (main.tree_r(ziel) + 1.0)
	warte += letzter_ort.distance_to(stand) / _tempo()
	_spieler().global_position = stand + Vector3(0, 1, 0)
	letzter_ort = stand
	schlaege = 0
	main.combo.erase(1)  # auf dem Weg reißt die Serie ab, im Zeitraffer hielt sie ewig
	zustand = "hacken"


func _hacken() -> void:
	_spieler().global_position = letzter_ort + Vector3(0, 1, 0)
	if main.t_state[ziel] != 0:
		schlaege_liste.append(schlaege)
		warte += main.fall_time(ziel) + 2.0 + ZIELEN
		zustand = "sammeln"
		return
	warte += main.tool_cd()
	hackzeit += main.tool_cd()
	main.last_hit[1] = 0
	main.req_chop(ziel, randf() < (1.0 if main.funktionen.opaaxt.spuert(main._pname(1)) else KRIT))  # Update 163: Opas Herz-Axt trifft immer weich
	schlaege += 1


func _sammeln() -> void:
	for id in main.drops.keys():
		var d: Dictionary = main.drops[id]
		if d.type == "holz" and is_instance_valid(d.node) and main._flat(d.node.global_position).distance_to(ziel_pos) < 16.0:
			main._server_take(1, id)
			warte += STAMM
	if int(main.carry.get(1, 0)) >= main.bag_cap(1):
		_verkaufen()
	zustand = "suchen"


func _verkaufen() -> void:
	var best := Vector3.ZERO
	var bd := 1e9
	for p in main.sell_points():
		var d: float = main._flat(p).distance_to(letzter_ort)
		if d < bd:
			bd = d
			best = main._flat(p)
	warte += bd / _tempo() + LADEN
	_spieler().global_position = best + Vector3(0, 1, 0)
	lager_dran = not lager_dran
	if lager_noetig > 0 and lager_dran:  # für den Stations-Ausbau: jede zweite Ladung ins Holzlager, den Rest verkauft er
		main.wood_store += int(main.carry.get(1, 0))
		lager_noetig -= int(main.carry.get(1, 0))
		main._set_carry_list(1, [])
	else:
		_buchen()
		var w: float = float(main.carry_val.get(1, 0.0))
		var mz: int = _zone()
		var alt: float = ((1.5 + 0.1 * main.u("nachtschicht")) if main.is_night() else 1.0) * (2.0 if main.double_until > 0.0 else 1.0) * (2.0 if main.world_event == "rausch" else 1.0) * (1.3 if main.world_event == "nebel" else 1.0) * main.welt2.vollmond_mult() * main.market[mz] * main.kurs.tages_f(mz)
		mess[0] += w
		mess[1] += w * alt
		mess[2] += w * main.glueck() * main.market_f(mz)
		mess[3] = maxf(mess[3], alt)
		mess[4] = maxf(mess[4], main.glueck() * main.market_f(mz))
		var vor: float = main.money
		main.req_sell()
		verkauf_std += main.money - vor
		geld_alt = main.money
	letzter_ort = best
	_kaufen()


func _kaufen() -> void:
	_aexte()
	_helfer_jobs()
	for z in main.funktionen.wunder.WUNDER:  # der Weg zur Landmarke zählt mit 60 s
		if main.funktionen.wunder.wecken(z):
			neu("Wunder %d" % z)
			print("SIMBOT WUNDER %d wach nach %.2f Std" % [z, uhr / 3600.0])
			warte += 60.0
	for st in ["kraft", "haendler", "tragen"]:
		while main.pstat_free(1) > 0 and main.ps(1, st) < 30:
			main.req_stat(st)
	for _n in 40:
		var opt := _optionen()
		if opt.is_empty():
			return
		opt.sort_custom(func(a, b): return a[0] * (0.5 if a.size() > 2 else 1.0) < b[0] * (0.5 if b.size() > 2 else 1.0))  # für etwas Neues spart ein Mensch lieber
		var vor: float = main.money
		var stand := _kaufstand()
		for o in opt:
			if main.money < float(o[0]):
				return
			(o[1] as Callable).call()
			if main.money < vor:
				break  # Update 224: sonst ging es nicht (eine Sperre, die der Prüf-Spieler nicht kennt), dann nimmt er das Nächste
			print("SIMBOT SPERRE %.2f Std Zone %d Preis %s %s" % [uhr / 3600.0, main.unlocked_zone, main.fmt(float(o[0])), main.UPGRADES.keys().filter(func(k): return main.upg_price(k) == float(o[0]))])
		if main.money < vor:
			var nun := _kaufstand()
			_kaufpause("einer Stufe")  # Update 224: auch Rucksack, Mühle und Karten sind ein Kauf, vorher sahen die Pausen doppelt so lang aus
			print("SIMBOT KAUF %.2f Std Zone %d: %s für %s (nach %.0f min)" % [uhr / 3600.0, main.unlocked_zone, ", ".join(nun.keys().filter(func(k): return nun[k] != stand.get(k, 0)).map(func(k): return "%s %s" % [k, nun[k]])), main.fmt(vor - main.money), (uhr - spar_t) / 60.0])
		if main.money >= vor:
			return
		spar_leer[main.unlocked_zone] = maxf(float(spar_leer.get(main.unlocked_zone, 0.0)), (uhr - spar_t) / 60.0)
		spar_t = uhr
		nichts_t = uhr
		geld_alt = main.money
		warte += KAUF


## Runde 212: für die Zeile "SIMBOT KAUF", auch Schleifen und höhere Stufen
func _kaufstand() -> Dictionary:
	var d: Dictionary = main.prog.get("upg", {}).duplicate()
	d.merge({"Axt": main.tool_level, "Rucksack": main.bag_level, "Mühle": main.mill_level})
	return d


func _optionen() -> Array:
	var o: Array = []
	var cap: int = main.up_cap()
	if main.axt_zu() == "" and not main.baustellen.zu("schmiede"):  # Schleifen / Veredeln / neue Axt: der ganze Sprung muss passen
		if main.tool_ziel(main.tool_level) >= main.sbau.STUFE and not main.sbau.fertig():
			var s: Dictionary = main.prog.get("saege", {})
			s["an"] = true  # Kettensäge zusammenbauen (die Teile-Suche zählt hier nicht als Zeit)
			main.prog["saege"] = s
			print("SIMBOT %.1f Std: Kettensäge gebaut (ohne Teile-Suche)" % (uhr / 3600.0))
		o.append([main.tool_price(), func():
			main.req_buy("tool")
			if main.tool_level % 5 == 0:
				neu(main.TOOL_TIERS[main.tool_tier()].name)] + ([true] if main.tool_schritt(main.tool_level) == "Neue Axt" else []))
	if main.bag_level < cap and not main.baustellen.zu("rucksack"):
		o.append([main.bag_price(), func(): main.req_buy("bag")])
	if main.mill_level < cap and not main.baustellen.zu("muehle"):
		o.append([main.mill_price(), func(): main.req_buy("mill")])
	var nz: int = main.unlocked_zone + 1
	if nz <= main.MAX_ZONE and main.lvl_fehlt(nz) <= 0 and main.zone_kosten(nz) > 0.0:
		return [[main.zone_kosten(nz), func():
			main.req_buy("zone")
			neu("Hecke")]]  # Update 178: wie auf der Ziel-Karte, jetzt wird für die Zone gespart
	for k in main.baustellen.dran():
		o.append([main.baustellen.preis(k), func():
			main.money -= main.baustellen.preis(k)
			main.baustellen.beginnen(k, main.baustellen.dauer(k), "Bot")
			neu("Bau " + k)])
	if main.unlocked_zone >= 7:
		main.prog.get_or_add("spaet", {}).get_or_add("e", {})["6"] = 1  # der Prüf-Spieler sucht das Schiff im Baum nicht selbst
	for id in main.funktionen.wuensche.offen():  # vv-mitte: Sachen nur zum Spaß, erst wenn nichts Nützliches billiger ist
		o.append([main.funktionen.wuensche.preis(id), func():
			main.funktionen.wuensche.kaufen(id, main._pname(1))
			neu("Wunsch %s %d" % [id, main.funktionen.wuensche.teile(id)])])
	if nz <= main.MAX_ZONE:
		if main.lvl_fehlt(nz) > 0:
			pass  # Update 115: erst das Level
		elif main.waechter.blockiert(nz):
			if waechter_id < 0:  # Update 117: Wächter-Zonen kosten kein Geld, gleich hin
				waechter_id = main.waechter._waechter_id()
				waechter_ab = uhr
		else:
			o.append([main.zone_kosten(nz), func(): main.req_buy("zone")])
	for k in main.UPGRADES:
		if main.upg_lock(k) == "":
			o.append([main.upg_price(k), func():
				main.req_upg(k)
				if main.u(k) == 1:
					neu("Upgrade " + str(main.UPGRADES[k][1]))])
	for st in main.stationen.KAT_ST if not main.baustellen.zu("erfinder") else []:
		if main.stationen.ausbau_lock(st) == "":
			var h: int = main.stationen.ST_HOLZ[main.stationen.stufe(st) + 1]
			if main.wood_store < h:
				lager_noetig = maxi(lager_noetig, h - main.wood_store)
			else:
				o.append([main.stationen.ausbau_preis(st), func():
					main.stationen.req_ausbau(st)
					neu("Ausbau %s %d" % [st, main.stationen.stufe(st)]), true])
	var lh = main.funktionen.lagerhaus
	if lh.sperre() == "":
		if main.wood_store < lh.HOLZ[lh.stufe() + 1]:
			lager_noetig = maxi(lager_noetig, lh.HOLZ[lh.stufe() + 1] - main.wood_store)
		else:
			o.append([lh.preis(), func():
				lh.req_ausbau()
				neu("Holzlager %d" % lh.stufe()), true])
	var fp = main.funktionen.fuhrpark
	for k in fp.D:  # Update 203: kostet Holz und Geld, das mehr an Platz rechnet er nicht mit
		if fp.sperre(k) == "":
			if main.wood_store < fp.holz(k):
				lager_noetig = maxi(lager_noetig, fp.holz(k) - main.wood_store)
			else:
				o.append([fp.preis(k), func():
					fp.req_ausbau(k)
					neu("%s %d" % [k, fp.stufe(k)]), true])
	for h in [main.funktionen.badehaus.stufen, main.funktionen.taverne.stufen]:  # Update 204
		if h.sperre() != "":
			continue
		if main.wood_store < h.HOLZ[h.stufe() + 1]:
			lager_noetig = maxi(lager_noetig, h.HOLZ[h.stufe() + 1] - main.wood_store)
		else:
			o.append([h.preis(), func():
				h.req_ausbau()
				neu("%s Stufe %d" % [h.titel, h.stufe()]), true])
	if main.schmiede2.sperre("weapon") == "":
		var w: Dictionary = main.WEAPONS[main.weapon_level]
		o.append([w.price * main.geld_s(), func():
			main.req_buy("weapon")
			neu("Waffe " + str(w.name)), true])
	for k in main.faehig.LISTE:
		if main.faehig.stufe(k) < main.faehig.grenze(k):
			o.append([main.faehig.preis(k), func():
				main.req_buy(k)
				neu("Fähigkeit %s %d" % [main.faehig.LISTE[k].name, main.faehig.stufe(k)]), true])
	for k in main.TRANSPORT_ZONE:
		if main._transport_can(k):
			o.append([main.transport_price(k), func():
				main.req_buy(k)
				neu("Transport " + str(k)), true])
	var hm = main.hmarkt
	if hm and not main.baustellen.zu("huette") and hm.crew().size() < hm.plaetze() and not main.prog.get("bew", []).is_empty():
		o.append([hm.preis(main.prog.bew[0]), func():
			hm.req_hire(0)
			hm.traeger.clear()  # der Prüf-Spieler setzt ihn gleich ab (_helfer_jobs)
			_helfer_jobs()])
	return o


## Helfer verteilen wie ein Spieler: 0-1 Fäller in der aktuellen Zone, 2 Fahrer, 3 Säger, 4 Erkundung, 5 Träger
func _helfer_jobs() -> void:
	var hw: Array = main.prog.get("hw", [])
	var z := _zone()
	var l := _liste(z)
	for k in hw.size():
		var h: Dictionary = hw[k]
		if h.has("exp"):
			continue
		if k == 2 and main.unlocked_zone >= 2 and main.baustellen.steht("holzhof"):  # Update 204: der dritte fährt den Holzlaster
			if main.hw_job(h) != "fahrer":
				main.berufe.setzen(k, "fahrer")
		elif k <= 2:
			var post: Vector3 = main._hw_post(h)
			var leer: bool = post != Vector3.INF and main._worker_find_tree_r(post, main.POST_R) < 0  # Ecke leer gefällt: weitertragen
			if (post == Vector3.INF or leer or main.zone_at(post) != z) and l.size() > 0:
				var j := l.size() - 1 - k * 25
				while j > 0 and (main.t_state[l[j]] != 0 or main._worker_find_tree_r(main.tree_pos(l[j]), main.POST_R) < 0):
					j -= 7  # von außen nach innen: die nächste Ecke mit stehenden Bäumen
				main.req_hw_post(k, main.tree_pos(l[maxi(0, j)]))  # weit weg vom Spieler, der von innen anfängt
		elif k == 3 and main.hw_job(h) != "saeger":
			main.berufe.setzen(k, "saeger")
		elif k == 4 and k < main.workers.size():
			main.hmarkt.traeger[k] = 1
			main.berufe.erk.req_los(k)
			main.hmarkt.traeger.erase(k)
		elif k == 5 and main.hw_job(h) != "traeger":
			main.berufe.setzen(k, "traeger")


func _waechter() -> void:
	if waechter_id < 0 or not main.specials.has(waechter_id) or float(main.specials[waechter_id].hp) <= 0.0:
		if waechter_id >= 0:
			neu("Wächter")
			print("SIMBOT %.2f Std: Wächter vor Zone %d gefällt nach %.0f s" % [uhr / 3600.0, main.unlocked_zone + 1, uhr - waechter_ab])
			print("SIMBOT KAMPF Zone %d: Weg dorthin %.0f s, dann Stamm %.0f s, Knoten %.0f s, %d Tricks %.0f s" % [main.unlocked_zone + 1, kampf[0], kampf[1], kampf[2], kampf[4], kampf[3]])
			kampf = [0.0, 0.0, 0.0, 0.0, 0]
		waechter_id = -1
		zustand = "suchen"
		main.req_buy("zone")  # Update 200: die Hecke ist gleich daneben, da geht ein Mensch sofort durch
		return
	if main.waechter.trick.laeuft():  # Update 199: der Trick kostet so viel Zeit wie ein Mensch dafür braucht
		warte += main.waechter.trick.bot_sekunden()
		kampf[3] += main.waechter.trick.bot_sekunden()
		kampf[4] += 1
		main.waechter.trick.schluss(true)
		return
	var ziel_id := waechter_id
	var kn: Array = main.waechter.knoten_ids()  # Update 117: erst die Wurzel-Knoten, dann der Stamm
	if not kn.is_empty():
		ziel_id = int(kn[0])
	var s: Dictionary = main.specials[ziel_id]
	var stand: Vector3 = main._flat(s.pos) + Vector3(float(s.r) + 2.8, 0, 0)
	if letzter_ort.distance_to(stand) > 3.0:
		warte += letzter_ort.distance_to(stand) / _tempo()
		kampf[0 if kampf[1] + kampf[2] == 0.0 else 2] += letzter_ort.distance_to(stand) / _tempo()
		letzter_ort = stand
		return
	_spieler().global_position = stand + Vector3(0, 1, 0)
	warte += main.tool_cd() * AUSWEICHEN
	kampf[2 if ziel_id != waechter_id else 1] += main.tool_cd() * AUSWEICHEN
	main.last_hit[1] = 0
	main.req_chop_special(ziel_id, randf() < KRIT)


func _bericht() -> void:
	var sch := 0.0
	for v in schlaege_liste:
		sch += float(v)
	sch = sch / maxf(1.0, schlaege_liste.size())
	var ax: Dictionary = main.beute.axt(main._pname(1))
	print("SIMBOT axt=%s z%d +%d" % [main.beute.SELTEN[int(ax.get("s", 0))].n, int(ax.get("z", 0)), int(ax.get("st", 0))] if not ax.is_empty() else "SIMBOT axt=keine")
	print("SIMBOT h=%.0f zone=%d lvl=%d geld=%s werkzeug=%d %s rucksack=%d muehle=%d helfer=%d baeume=%d schlaege/baum=%.1f verkauf/min=%s sonst/min=%s" % [
		uhr / 3600.0, main.unlocked_zone, int(main.prog.get("lvl", 0)), main.fmt(main.money), main.tool_level,
		main.TOOL_TIERS[main.tool_tier()].name, main.bag_cap(1), main.mill_level, main.hmarkt.crew().size() if main.hmarkt else 0,
		schlaege_liste.size(), sch, main.fmt(verkauf_std / 60.0), main.fmt(sonst_std / 60.0)])
	var hg: float = main.helfer_geld - helfer_alt  # Helfer-Geld dieser Stunde, getrennt gemessen (steckt auch in sonst)
	helfer_alt = main.helfer_geld
	var jobs := []
	for h in main.prog.get("hw", []):
		jobs.append("%s L%d" % [main.hw_job(h) if not h.has("exp") else "erkundung", main.hw_lvl(h)])
	var menge: Dictionary = main.stats.get(main._pname(1), {})
	var gr: Dictionary = main.prog.get("gross", {})
	var pfa: Dictionary = main.prog.get("pfad", {})
	print("SIMBOT MENGE h=%.0f zone=%d baeume=%d holz=%d gross=%d/%d pfad=%.0f von %d" % [uhr / 3600.0, main.unlocked_zone, int(menge.get("baeume", 0)), int(menge.get("holz", 0)),
		int(gr.get("have", 0)), int(gr.get("n", 0)), float(pfa.get("p", 0.0)), 10 * int(pfa.get("s", main.PFAD_STEP))])
	gr["day"] = ""  # Runde 209: im Zeitraffer wird es nie Mitternacht, hier gibt es jede Stunde einen neuen Tag
	pfa["jid"] = -1
	main._ensure_auftraege()
	print("SIMBOT VERDIENT h=%.0f gesamt=%.0f preis1=%.2f" % [uhr / 3600.0, float(main.prog.get("earned", 0.0)), main.funktionen.preis(1.0)])
	print("SIMBOT HELFER h=%.0f zone=%d crew=%d helfer/min=%s verkauf/min=%s sonst/min=%s anteil=%.1f%% %s" % [uhr / 3600.0, main.unlocked_zone,
		main.hmarkt.crew().size() if main.hmarkt else 0, main.fmt(hg / 60.0), main.fmt(verkauf_std / 60.0), main.fmt(sonst_std / 60.0), 100.0 * hg / maxf(1.0, verkauf_std + sonst_std), str(jobs)])
	_helfer_jobs()
	print("SIMBOT HACKZEIT h=%.0f zone=%d %.2f Sekunden je Baum, Axt %d" % [uhr / 3600.0, main.unlocked_zone, hackzeit / maxf(1.0, schlaege_liste.size()), int(ax.get("m", -1))])
	print("SIMBOT TEILE runde=%d boni0=%.2f talent=%d schneide=%d level=%d axtlevel=%d wetz=%d fest=%.2f kraft=%d faeller=%d aexte=%.2f tiere=%.2f gesch=%.2f welt=%.2f feste=%.2f dorf=%.2f" % [main.season, float(main.prog.get("boni0", 1.0)), main.tal("axt"), main.u("schaerfe"), int(main.prog.get("lvl", 0)), int(main.prog.get("axe_lvl", 0)), main.zw_lvl("wetz"), main.perm_bonus(), main.ps(1, "kraft"), main.role_lvl(1, "faeller"), main.aexte.dmg_mult(1), main.tiere.dmg_mult(1), main.geschichten.dmg_mult(1), main.welt2.dmg_mult(1), main.feste.dmg_mult(1), main.dorf.dmg_mult(1)])
	print("SIMBOT BONI h=%.0f zone=%d mal %.2f, Bäume mal %.2f" % [uhr / 3600.0, main.unlocked_zone, main.dauer_mult(1), main.boni_norm(main.unlocked_zone) * main.zaeh(main.unlocked_zone)])
	hackzeit = 0.0
	schlaege_liste.clear()
	print("MESS alt %.3f neu %.3f max alt %.2f neu %.2f" % [mess[1] / maxf(1.0, mess[0]), mess[2] / maxf(1.0, mess[0]), mess[3], mess[4]])
	mess = [0.0, 0.0, 0.0, 0.0, 0.0]
	verkauf_std = 0.0
	var top := spruenge.keys()
	top.sort_custom(func(a, b): return a * spruenge[a] > b * spruenge[b])
	print("SIMBOT SONST h=%.0f %s" % [uhr / 3600.0, ", ".join(top.slice(0, 6).map(func(x): return "%dx %s" % [spruenge[x], main.fmt(x)]))])
	spruenge = {}
	sonst_std = 0.0
	technik()


## Update 115: beste Axt in die Hand, schwache zerlegen, ausgerüstete verbessern (Takt 0.7)
func _aexte() -> void:
	var b = main.beute
	var pn: String = main._pname(1)
	var liste: Array = b.aexte_von(pn)
	if liste.is_empty():
		return
	var ox: Node = main.funktionen.opaaxt  # Update 163: Opas Aufgaben schafft ein Mensch etwa eine Zone später, nebenbei in 10 Minuten extra
	var os: int = ox.stufe(pn)
	if os >= 1 and os < ox.ST.size() and main.unlocked_zone > int(ox.ST[os].ab):
		ox.machen(pn)
		warte += 600.0
		opa_bis = uhr + warte
		neu("Opas Axt Stufe %d" % ox.stufe(pn))
	var best: Dictionary = liste[0]
	for a in liste:
		if b.wert(a) > b.wert(best):
			best = a
	if int(best.id) != int(b.axt(pn).get("id", -1)):
		b.req_ausruesten(int(best.id))
		print("SIMBOT %.1f Std: neue Axt in der Hand: %s %s Zone %d" % [uhr / 3600.0, b.SELTEN[int(best.s)].n, b.name_von(best), int(best.z)])
	for a in liste.duplicate():
		if int(a.id) != int(best.id) and b.wert(a) < b.wert(best) * 0.8:
			b.req_zerlegen(int(a.id))
	var p: Array = b.verbessern_preis(best)
	if int(best.st) < b.MAX_ST and main.money >= float(p[0]) * 3.0 and int(main.inv.get(1, {}).get("splitter", 0)) >= int(p[1]):
		b.req_verbessern(int(best.id), 0.7)


var _l_alt := {}
var _l_t := 0.0
var _topf_tag := -1
var _alter := {}
func _laeuft() -> void:
	if uhr < _l_t:
		return
	_l_t = uhr + 5.0
	var fk: Node = main.funktionen
	var jetzt_ := {}
	if main.world_event != "":
		jetzt_["welt:" + main.world_event] = 1
	if main.draussen.karawane.phase() in ["kommt", "aufbau"]:
		jetzt_["KARAWANE zieht ein"] = 1
	if main.grossmomente and main.grossmomente.laeuft():
		jetzt_["gross:" + str(main.grossmomente.akt.get("k", ""))] = 1
	if main.grossmomente and main.grossmomente.belegt() and not main.grossmomente.laeuft():
		jetzt_["(grossmomente belegt, laeuft nicht)"] = 1
	if fk.riesenspecht.t >= 0.0:
		jetzt_["riesenspecht"] = 1
	if fk.wanderer.da():
		jetzt_["wanderer"] = 1
	if not fk.hutwind.st.is_empty():
		jetzt_["hutwind"] = 1
	if fk.ringnacht.an():
		jetzt_["ringnacht"] = 1
	for m in fk.module:
		var nm: String = str(m.get_script().resource_path).get_file().get_basename()
		if nm == "nachtregie" and m.dran != "":
			jetzt_["nacht:" + m.dran] = 1
		elif nm == "hausgast" and not m.b.is_empty():
			jetzt_["hausgast"] = 1
		elif nm == "schwein" and not m.p.is_empty():
			jetzt_["schwein"] = 1
		elif nm == "kasduell" and m.phase != "":
			jetzt_["kasduell"] = 1
		elif nm == "ufo" and m.phase != "":
			jetzt_["ufo"] = 1
		elif nm == "campbesuch" and not m.gaeste.is_empty():
			jetzt_["gast"] = 1
		elif nm == "riesen217" and m.has_method("ph") and int(m.ph()) > 0:
			jetzt_["riese"] = 1
	if not main.prog.get("haendler", {}).is_empty():
		jetzt_["haendler"] = 1
	for id in main.specials:
		var s: Dictionary = main.specials[id]
		if s.type in ["boss", "gold", "juwel", "ent"]:
			jetzt_["%s %d Zone %d wert %d" % [s.type, id, int(s.get("zone", -1)), int(s.get("wert", -1))]] = 1
	var tag: int = main.draussen.klima.tage()
	for k in jetzt_:
		if not _l_alt.has(k):
			print("LAUF + %.1f min Tag %d Zone %d %s" % [uhr / 60.0, tag, main.unlocked_zone, k])
			_l_alt[k] = uhr
	for k in _l_alt.keys():
		if not jetzt_.has(k):
			print("LAUF - %.1f min %s (%.1f min)" % [uhr / 60.0, k, (uhr - _l_alt[k]) / 60.0])
			_l_alt.erase(k)
	if tag != _topf_tag:
		_topf_tag = tag
		print("VERSTECKT Tag %d %.1f min: %s" % [tag, uhr / 60.0, range(1, main.unlocked_zone + 1).map(func(z): return main.fundplan.wahl(z))])
