extends RefCounted
## Die eine Uhr für alles, was von selbst passiert (Wunsch Adrian: "Ereignisse passieren viel zu oft"). Nur der Host fragt sie, Aufruf main.ereignisse.
## Höchstens ein kleines Ereignis je 10 bis 15 Minuten und ein großes je 60, dazwischen ist Ruhe. Dasselbe kommt frühestens nach 10 Camp-Tagen wieder,
## und erst, wenn alle anderen dran waren, die gerade auch können. Wer nicht fragt, hält niemanden auf.
##   darf("gruppe:was") direkt vor dem Start, true = los (und verbraucht). Bei false in spätestens 60 Sekunden noch einmal fragen.
##   doch_nicht(k), wenn danach kein Platz da war. waehle() sucht aus, was dran sein darf. ruht() spart die Platzsuche.
## Stand: prog.ereignisse {t: Sekunden bis zum nächsten, g: bis zum nächsten großen, n: {Name: Camp-Tag}}
##
## GROSS: grossmomente (8 Arten), Sonnenfinsternis und Vulkanausbruch (wetterhaus), ufo, riesen217
## KLEIN: die 8 anderen Welt-Ereignisse (wetterhaus), nachtregie (5), gespenst, waldregie (8), waldzufall (19), wanderer (13), riesenspecht, waschtour (6),
##   affenstreich (3), hackwunder (13), campbesuch (je Gast), schwein, Gnom (leben), Händler Mo und Börsen-Glocke (feste), hausgast, campstreit,
##   sondertag, sturbaum, stoerer (3), bettbaum, radiospur, leuchtspur, tagesding, tagesbaum, lichtung216, kasduell, opafotos, zwischen
## FREI: was der Spieler startet (streiche, wochenende, grossmomente "affe" beim Schlafen, tagwahl, waschraub, wunschabend, dorffest, pech), Kapitel, die
##   durchs Fällen kommen (spaet_ereignis), Regen und Wind, Tageszeit, Wächter, Tutorial, Quests, Mega-Baum, Feiertage, Gold- und Bossbäume, ringnacht,
##   Kunden, Karawane, Tiere und Gerede (begegnung, wildtiere, gerede), der Fehlerbericht (absturz)

const KLEIN := Vector2(600.0, 900.0)
const GROSS := 3600.0
const ERSTES := 300.0
const TAGE := 10
const SAMMELN := 30.0        # so lange dürfen sich erst alle melden
const WARTET := 90.0         # so lange gilt eine Frage
const SCHLAF := 60.0         # nach doch_nicht
const NEBEN := 100.0         # so weit sind Goldbaum, Boss und Luftschiff mindestens auseinander

## Update 224: nachts kam nur etwa ein Abenteuer in 24 Stunden, Wanderer noch seltener: meist hatte sich die Uhr kurz vorher etwas anderes genommen.
## Wer so viele Camp-Tage nicht da war, hat Vorrang. Die anderen warten dann höchstens HALTEN Sekunden. Zeitfenster als Tageszeit, über 1 = nach Mitternacht
const VORRANG := {"nacht": [1, 0.5, 1.08], "wanderer": [7, 0.1, 0.35]}  # so gerechnet kommt eine von dreieinhalb Nächten dran
const HALTEN := 330.0
const IM_CAMP := ["gast", "hausgast", "kasduell", "besuch"]  # können nur fragen, solange jemand tagsüber im Camp ist, und dann war die Uhr fast nie offen
const CAMP := 5400.0         # darum haben sie so oft einen eigenen Platz. Nur kurz nach einem anderen Ereignis warten sie noch
const CAMP_RUHE := 240.0
const HALTEN_GROSS := 1800.0  # die großen Momente gehen nur zu ihrer Tageszeit und brauchen viel Platz

var main: Node
## Tests und Kontrollbilder starten alles direkt. Der Prüf-Spieler (--simbot) spielt wie ein echter
var frei: bool = pruefung()
var uhr := 0.0
var offen_s := 0.0
var offen_g := 0.0
var offen_c := 0.0           # so lange will schon einer ins Camp
var seit := 0.0              # letztes Ereignis
var fragt := {}              # Gruppe -> [wann, Rang, Los]
var schlaeft := {}           # Gruppe -> bis wann
var letzte := {}             # für doch_nicht
var neben_bis := 0.0


static func pruefung() -> bool:
	return not OS.get_cmdline_user_args().is_empty() and not Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--simbot"))


func stand() -> Dictionary:
	if not main.prog.get("ereignisse") is Dictionary:
		main.prog["ereignisse"] = {"t": ERSTES, "g": GROSS, "n": {}}
	return main.prog.ereignisse


func tag() -> int:
	return int(main.draussen.klima.tage())


## Host, aus main._server_tick
func tick(delta: float) -> void:
	if not frei and main.players_node.get_child_count() > 0 and main.tutor.fertig() and not main.anfangs_ruhe():
		_lauf(delta)


func _lauf(delta: float) -> void:
	var d := stand()
	uhr += delta
	d["t"] = maxf(0.0, float(d.t) - delta)
	d["g"] = maxf(0.0, float(d.g) - delta)
	d["camp"] = maxf(0.0, float(d.get("camp", CAMP * 0.5)) - delta)
	seit += delta
	offen_c = offen_c + delta if IM_CAMP.any(func(g): return fragt.has(g) and uhr - fragt[g][0] < 20.0) else 0.0
	offen_s = offen_s + delta if d.t <= 0.0 else 0.0
	offen_g = offen_g + delta if d.g <= 0.0 else 0.0


func ruht(gross := false) -> bool:
	return not frei and (float(stand().t) > 0.0 or gross and float(stand().g) > 0.0)


## Sekunden, bis die Uhr wieder aufgeht
func rest(gross := false) -> float:
	return 0.0 if frei else maxf(float(stand().t), float(stand().g) if gross else 0.0)


func reif(k: String) -> bool:
	var her: int = tag() - int(stand().n.get(k, -TAGE))
	return frei or her >= TAGE or her < 0


## Lief es heute? Für alles, was jeder Rechner aus der Tageszeit rechnet
func heute(k: String) -> bool:
	return frei or int(stand().n.get(k, -1)) == tag()


## Diese Gruppe ist überfällig, und jetzt ist ihre Zeit ("" = keine)
func vorrang() -> String:
	if frei or offen_s > HALTEN:
		return ""
	var n: Dictionary = stand().n
	for g in VORRANG:
		var v: Array = VORRANG[g]
		var da: Array = n.keys().filter(func(k): return k.begins_with(g + ":")).map(func(k): return int(n[k]))
		var z: float = main.day_time
		if tag() - (maxi(0, da.max()) if not da.is_empty() else 0) >= int(v[0]) and (z >= v[1] and z <= v[2] or z + 1.0 <= v[2]):
			return g
	return ""


## Muss das hier gerade warten?
func _wartet(g: String, gross: bool) -> bool:
	if main.draussen.karawane.zieht_ein(300.0 if gross else 120.0):
		return true
	# Update 224: große Momente und die anderen Großen wechseln sich ab, sonst kamen Ufo und Riesen fast jedes Mal
	var moment: bool = g != "gross" and float(stand().g) <= 0.0 and stand().get("gl", "") != "gross" and offen_g < HALTEN_GROSS and main.grossmomente and main.grossmomente.faellig()
	if gross:
		return moment
	if moment and offen_s < HALTEN and main.grossmomente.bald():
		return true
	var v := vorrang()
	return v != "" and v != g


## Von diesen das, was am längsten nicht da war
func waehle(gruppe: String, l: Array) -> Array:
	if frei:
		return l
	var n: Dictionary = stand().n
	var gut := l.filter(func(x): return reif("%s:%s" % [gruppe, x]))
	var alt = gut.map(func(x): return int(n.get("%s:%s" % [gruppe, x], -1))).min()
	return gut.filter(func(x): return int(n.get("%s:%s" % [gruppe, x], -1)) == alt)


func darf(k: String, gross := false) -> bool:
	if frei:
		return true
	var g := k.get_slice(":", 0)
	var d := stand()
	if not main.multiplayer.is_server() or not reif(k) or gross and float(d.g) > 0.0 or float(schlaeft.get(g, 0.0)) > uhr:
		return false
	var camp: bool = g in IM_CAMP and float(d.get("camp", 0.0)) <= 0.0
	if camp and main.draussen.karawane.zieht_ein(120.0) or not camp and _wartet(g, gross):
		return false
	var ich: Array = [uhr, int(d.n.get(k, -1)) - (1000000 if gross else 0), fragt[g][2] if fragt.has(g) else randf()]
	if camp:  # wer von ihnen am längsten nicht da war
		ich[1] = d.n.keys().filter(func(x): return x.get_slice(":", 0) == g).map(func(x): return int(d.n[x])).reduce(func(a, b): return maxi(a, b), -1) - 1000
	fragt[g] = ich
	if offen_c < SAMMELN or seit < CAMP_RUHE or main.world_event != "" or main.grossmomente and main.grossmomente.laeuft() if camp else ruht() or offen_s < SAMMELN:
		return false
	for b in fragt:
		var e: Array = fragt[b]
		if b != g and uhr - e[0] < WARTET and (e[1] < ich[1] or e[1] == ich[1] and e[2] < ich[2]):
			return false
	letzte = {"k": k, "t": d.t, "g": d.g, "n": d.n.get(k), "s": offen_s, "gl": d.get("gl", ""), "sg": offen_g, "camp": d.get("camp", 0.0), "seit": seit}
	d["t"] = randf_range(KLEIN.x, KLEIN.y)
	if gross:
		d["g"] = GROSS
		d["gl"] = g
	if g in IM_CAMP:
		d["camp"] = CAMP
	d.n[k] = tag()
	seit = 0.0
	offen_s = 0.0
	fragt.clear()
	print("EREIGNIS %.1f min %s %s" % [float(main.prog.get("spielzeit", 0.0)) / 60.0, "GROSS" if gross else "klein", k])
	if not main.multiplayer.get_peers().is_empty():
		main.sync_prog.rpc(main.prog)
	return true


## Gold-, Juwelen- und Bossbäume, Ent und Luftschiff kommen nach ihrer eigenen Zeit, aber nur mitten in der Ruhe zwischen zwei Ereignissen
## und nie zwei auf einmal. Ja heißt: jetzt, und der Platz ist weg
func luecke() -> bool:
	if frei or not main.tutor.fertig() or main.anfangs_ruhe():
		return true
	if float(stand().t) > KLEIN.x - 60.0 or float(stand().t) < 210.0 or uhr < neben_bis or main.draussen.karawane.zieht_ein(60.0):
		return false
	neben_bis = uhr + NEBEN
	return true


## Angefangenes geht vor: k kommt beim nächsten Mal zuerst dran und braucht keine zehn Tage Pause
func zuerst(k: String) -> void:
	stand().n[k] = -1000


## Es ging doch nicht: die Uhr bleibt offen, und die anderen kommen zuerst dran
func doch_nicht(k: String) -> void:
	if letzte.get("k", "") != k:
		return
	var d := stand()
	d["t"] = letzte.t
	d["g"] = letzte.g
	d["gl"] = letzte.gl
	d["camp"] = letzte.camp
	seit = letzte.seit
	if letzte.n == null:
		d.n.erase(k)
	else:
		d.n[k] = letzte.n
	offen_s = letzte.s
	offen_g = letzte.sg
	schlaeft[k.get_slice(":", 0)] = uhr + SCHLAF
	letzte = {}
	print("EREIGNIS zurueck %s" % k)


## 25 Stunden im Zeitraffer: Abstände, 10 Tage Pause, jeder kommt dran, auch wer nur selten fragt und wer nie einen Platz findet
func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("ereignisse"), main.prog.get("klima"), frei, main.prog.get("spielzeit"), main.day_time]
	main.prog.erase("ereignisse")
	frei = false
	uhr = 0.0
	offen_s = 0.0
	offen_g = 0.0
	fragt.clear()
	schlaeft.clear()
	var war := {}
	var klein := -INF
	var daneben := -INF
	var gross := -INF
	for s in range(0, 90000, 10):
		main.prog["klima"] = {"tage": s / 720}
		main.prog["spielzeit"] = float(s)
		main.day_time = fmod(s, 720.0) / 720.0
		_lauf(10.0)
		if s > 1200 and main.tutor.fertig() and not main.anfangs_ruhe() and luecke() and (s - klein < 60.0 or s - daneben < NEBEN):
			f.append("ereignisuhr: Lücke bei %d s liegt falsch" % s)
		daneben = s if neben_bis == uhr + NEBEN else daneben
		for a in ["viele:%s" % str(waehle("viele", range(20)).front()), "eins", "nachts", "platzlos", "gross:%s" % str(waehle("gross", range(3)).front()), "nacht:%s" % str(waehle("nacht", range(5)).front()), "wanderer:%s" % str(waehle("wanderer", range(13)).front()), "gast:%s" % str(waehle("gast", range(8)).front()), "kasduell"]:
			var camp: bool = a == "kasduell" or a.begins_with("gast:")   # einmal je Stunde ist jemand acht Minuten im Camp
			if camp and (s % 3600 > 480 or main.day_time < 0.27 or main.day_time > 0.55) or a == "nachts" and s % 720 > 120 or a.ends_with("<null>") or a.begins_with("nacht:") and s % 720 < 590:
				continue
			var g: bool = a.begins_with("gross")
			if not darf(a, g):
				continue
			if a == "platzlos":
				doch_nicht(a)
				continue
			if s - klein < (CAMP_RUHE if camp else KLEIN.x) or g and s - gross < GROSS or s - float(war.get(a, [-INF]).back()) < (TAGE - 1) * 720.0:
				f.append("ereignisuhr: %s zu früh bei %d s" % [a, s])
			klein = s
			gross = s if g else gross
			war.get_or_add(a, []).append(s)
	var n: int = war.values().reduce(func(a, l): return a + l.size(), 0)
	print("EREIGNISUHR 25 h: %d Ereignisse, %d Arten" % [n, war.size()])
	var zahl := func(g: String) -> int: return war.keys().filter(func(k): return k.begins_with(g)).reduce(func(a, k): return a + war[k].size(), 0)
	if zahl.call("nacht:") < 25 or zahl.call("nacht:") > 55 or zahl.call("wanderer:") < 10:
		f.append("ereignisuhr: %d Nächte mit Abenteuer, %d Wanderer" % [zahl.call("nacht:"), zahl.call("wanderer:")])
	if zahl.call("gast:") + zahl.call("kasduell") < 6 or zahl.call("gast:") + zahl.call("kasduell") > 17 or zahl.call("kasduell") < 2:
		f.append("ereignisuhr: %d Gäste, %d mal Kasimir" % [zahl.call("gast:"), zahl.call("kasduell")])
	var oft: Array = range(20).map(func(i): return war.get("viele:%d" % i, []).size())
	if n < 80 or n > 150 or oft.min() < 1 or oft.max() - oft.min() > 2:  # erst sind die anderen dran
		f.append("ereignisuhr: %d Ereignisse, %d Arten" % [n, war.size()])
	for i in 2:
		var k: String = ["ereignisse", "klima"][i]
		if alt[i] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = alt[i]
	main.prog["spielzeit"] = alt[3] if alt[3] != null else 0.0
	main.day_time = alt[4]
	frei = alt[2]
	fragt.clear()
	schlaeft.clear()
	return f
