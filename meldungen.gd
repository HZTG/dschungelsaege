extends Node
## Update 158 (Adrian: "Meldungen leiser, die nerven", "nur eine Meldung auf einmal"): eine einzige Bühne oben in der Mitte.
## Kleine Zeile (main.notify_local), große Tafel (main.show_banner, gaensehaut.banner) und Zonen-Titel (zonen.gd) teilen sich
## denselben Platz und dieselbe Schlange. Die Karte wird einmal gebaut und wiederverwendet, sie fängt nie einen Klick ab.

const Y := 80.0            # unter den Namen am Kompass
const STREIFEN := 66.0     # so viel lassen alle Fenster oben frei
const MAX_KLEIN := 3       # mehr kleine Zeilen warten nie
const MAX_GROSS := 2
const ALT_MS := 45000      # so lange wartet eine Meldung höchstens, dann steht sie nur noch unter Nachlesen
const OFT := 2             # so oft kommt derselbe Satz, dann ist Schluss (w_16)
const OFT_MS := 600000     # erst wenn ihn zehn Minuten nichts mehr auslöst, darf er wieder
const FRAGE_MS := 1500     # Antworten auf [E] oder in einem Fenster kommen immer
const HANDY_MIN := 19
const WAECHTER_NAH := 35.0
const RAND_B := 400.0      # so breit höchstens am linken Rand
const GANZ := 150          # Update 224: bis hier bleibt eine Meldung ganz. Im zweiten Stück stand sonst nur noch "Die Weltkarte zeigt ihn."
const SATZ := 110          # was länger ist, kommt Satz für Satz (w_1)
const SATZ_TAFEL := 64     # die große Tafel am Handy bleibt klein
const TOR_NAH := 60.0
const EIN := 0.18
const AUS := 0.3
const GOLD := Color(1, 0.8, 0.25)

## Update 224 (Adrian: "Die meisten Texte sind immer so schnell weg. Ich verpasse immer Sachen zu lesen"): alles, was von allein
## verschwindet, steht so lange da, wie man zum Lesen braucht, und danach unter Holztafel > Nachlesen. Auch für sprechblasen.gd und Lumi.
const LESE_S := 2.0
const LESE_JE_S := 14.0    # Buchstaben je Sekunde
const MERKT := 40
const MERKT_LEUTE := 15    # Leute reden viel: sie verdrängen nie alle Meldungen
const BILDER := {"tipp": "f_buch", "erfolg": "f_pokal", "lumi": "fee", "leute": "f_sprechen", "zone": "ht_karte", "waechter": "x_waechter", "gross": "f_stern", "klein": "f_brief"}
var liste: Array = []      # [{art, titel, text, uhr, neu, key}] das Neueste zuerst

## Beim ersten Lernen spricht nur Lumi: diese Meldungen kommen erst nach den ersten Schritten (Adrian: "muss überlegen, was ich machen soll")
const NEBENBEI := ["NEUER REKORD", "ERFOLG:", "TAGESBONUS", "Holzpreise:", "NEU IM SAMMELBUCH", "Neu im Sammelbuch:", "GOLDBAUM", "Holzhoftor", "Freunde im selben WLAN", "Freunde können zu dir",
	"Holzqualität:", "[Tab] Rucksack", "Fällt Bäume, bringt", "Ein Affe hat", "Eure Axt", "Geld verdient!"]
## Update 178: in Zone 1 kamen alle zehn Sekunden Meldungen. Das hier zählt weiter mit, sagt es aber erst ab Zone 2
const AB_ZONE_2 := ["NEUER REKORD", "TAGESBONUS", "NEU IM SAMMELBUCH", "Neu im Sammelbuch:", "Holzqualität:", "eingesammelt! [Tab] Rucksack", "Eure Axt", "Geld verdient!",
	"ROLLE ", "-PFAD Stufe", "Neues Blatt fürs Album", " zerlegt: +", "MEISTERSCHAFT:", "lässt bauen:", " ist jetzt Geselle", "Aufgabe geschafft:",
	"Freunde im selben WLAN", "Hochzeitsringe", "voll Sägemehl", "neue Tiere eingezogen", "Die Jahreszeit wechselt"]
## Was man bekommen hat (Erfolg, Tagesbonus einmal am Tag, Opas Lohn), steht absichtlich nicht hier: sonst erfuhr man vier von fünf nie.
## Update 178: Nettes, das ständig passiert. Davon kommt alle fünf Minuten höchstens eins, das Seltenste zuerst. Alles andere kommt immer.
const BEIWERK := ["NEUER REKORD", "Holzqualität:", "DOMINO x", "ROLLE ", "Holzmarkt:", " hat eine Tagebuchseite gefunden", "Für Opas Axt:",
	"Opas Axt hat sich", " und arbeitet etwas schneller", "Eure Axt", " zerlegt: +", "Aus dem Fund werden Axtsplitter",
	" ist jetzt Stufe ", " lässt bauen: ", "Holzpreise:", "eingesammelt! [Tab] Rucksack", "Fritz spielt:", "Feierabend! Die Helfer", "-Samen! Bring ihn",
	"Geld verdient!", "-PFAD Stufe", "MEISTERSCHAFT:", "Neues Blatt fürs Album", " ist jetzt Geselle", "NEU IM SAMMELBUCH", "Neu im Sammelbuch:", "längeren Bart!",
	"Freunde im selben WLAN", "Tipp: ", "RUHMESHALLE:", "ist vieles billiger", "Neues Thema beim", "hängt ein neues Plakat", "ist zurück und hat ins Regal", "Die Baukapis sind bereit", "Mega-Baum hat sich gerührt"]
const BEI_PAUSE := 300.0
## Update 224: das sieht man sowieso (im Regal, am Geldzähler, am Himmel, am Helfer selbst), darum sagt es keiner mehr
const SIEHT_MAN := [" hat einen Affen K.O.", " hat dem Affen das Holz", "Der Affe rennt mit dem Holz", "Der Affe lässt vor Schreck", "Deine Helfer kommen und", " macht Pause.",
	" spielt wieder mit!", " lässt die Band wieder spielen", " hat die Band gestoppt", " wurde vom Baum plattgemacht", "Ein Regenbogen nach", " hat einen untoten Zwerg", " Rohstoffe ins Regal geräumt", "Holzbank: +", "Das Ereignis ist vorbei", "Das Luftschiff fliegt weiter", " fällt jetzt Bäume in Zone "]
## ... und das hier bleibt eine kleine Zeile statt der großen Tafel
const NUR_KLEIN := ["FERTIG: ", "FERTIG GESÄGT: ", "NEUER BAUPLATZ: ", "NEU IM CAMP: ", "REGENZEIT", "TROCKENZEIT", "ES SCHNEIT", "ENTDECKT: ", "NEUES ANDENKEN"]
const EILIG := ["Ein Affe hat", "Ein Tukan sitzt", "Ein Ferkel hat", "BÖRSENGLOCKE!"]  # sofort oder gar nicht, jede Art höchstens alle zehn Minuten
const ART_PAUSE := 600.0

## Update 188: auf See und auf der Winterinsel ist das Camp weit weg. Was dort passiert, wartet, bis man zurück ist.
const CAMP := ["Affenkönig", "Der Meiler ist durch", "Wunsch vom Zettelbaum", "Turmrekord", "NEU IM SAMMELBUCH", "Neu im Sammelbuch:", "Zu viele Helfer", "arbeitet etwas schneller", "Das Camp wächst", "Geschenk vom König", "WÄCHTERBAUM", "macht Pause.", "Die Jahreszeit wechselt", "Im Beet wächst",
	"DIE WALDBAHN FÄHRT!", "FERTIG: ", "FERTIG GESÄGT: ", "NEUER BAUPLATZ: ", "NEU IM CAMP: ", "DIE BIBER HABEN GEBAUT", "DAS CAMP HAT GEWÄHLT", "REGENZEIT", "TROCKENZEIT", "EIN NEUER FREUND"]
## das ist bald vorbei: später sagt es nur noch, wer schnell zurück ist
const CAMP_KURZ := ["Luftschiff", "GOLDBAUM", "GOLDAFFE", "JUWELENBAUM", "WALD-ENT", "BOSSALARM", "GRUFT DER ZWERGE", "TEAM-COMBO!", "Feierabend! Die Helfer", "Holzpreise:", "Holzmarkt:", "Auktion:", "Der Affe ", "Ein Affe hat", "einen Affen K.O.",
	"dem Affen das Holz", "Deine Helfer kommen", "Die Affen", " fällt jetzt Bäume in Zone", "untoten Zwerg", "Tauziehen", "Holz verkauft", "Das Ereignis ist vorbei", "Karawane kommt", "Die Wetterglocke", " läutet die Essensglocke", "BÖRSENGLOCKE!", "glüht ein Baum im Morgenrot", "Da leuchtet eine Spur", "Affe klaut Holz am Lager", "DAS WUNDER ERWACHT GLEICH!",
	"HOLZRAUSCH", "GOLDREGEN", "GEWITTER", "METEORIT", "ERDBEBEN", "VULKANAUSBRUCH", "NEBELTAG", "SONNENFINSTERNIS", "AFFENPARTY", "DSCHUNGELREGEN"]
const FERN_EIGEN := ["WINTERINSEL", "Schiff", "Pinguin", "Hauke", "Riesentanne", "Das Feuer brennt", "Pip"]  # das gehört zur Reise
const KURZ_S := 60.0

## Runde 201: nach einer neuen Zone kamen 15 Meldungen in einer Minute. Wächter und nächster Schritt kommen sofort, das hier
## mit Abstand, das Nützlichste (weiter vorn) zuerst. Neue Hinweise, die nach einer Zone kommen, hier eintragen.
const NACH_KURZ := ["GOLDBAUM", "WALD-ENT", "JUWELENBAUM", "BOSSALARM", "Folge den Pfeilen am Boden!", "Der wandernde Händler", "glüht ein Baum im Morgenrot", "das Maßband ein", "kichert im Gebüsch"]  # bald vorbei, danach fällt es weg
const NACH_ZONE := ["Neue Bauplätze im Camp:", "Neuer Bauplatz im Camp:", "NEUER BAUPLATZ: ", "NEU: Die Mine", "NEU: Mine Etage", "NEU: In der Schmiede", "NEU IM CAMP: ", "Die Glückskarte liegt", "steht ein neues Fragezeichen",
	"schnüffelt ein Schweinchen", "Heute steht im Camp etwas Komisches", "Heute ist Fest auf der Festwiese", "schnieft sehr laut", "Ein Glühwürmchen fliegt"]
const NACH_DAUER := 300.0   # so lange nach dem Öffnen wird verteilt
const NACH_ABSTAND := 30.0
const NACH_KURZ_S := 90.0
const NACH_LANG_S := 420.0

var zone_alt := 0
var verteilt_bis := 0.0
var nach_ab := 0.0
var nach: Array = []       # [{rang, a, zeit}] kommt später dran

var post: Array = []       # [{art, a, zeit, kurz}] wartet aufs Heimkommen
var heim := 0.0            # so lange ist man schon zurück

var main: Node
var schlange: Array = []   # [{art: klein|gross|zone, titel, text, zeile, farbe, icon, ton, n, ms, key}]
var jetzt := {}            # was gerade zu sehen ist
var alter := 0.0
var fuell_platz := Rect2()
var seite := false         # Update 200: oben oder in der Mitte steht schon etwas, diese Meldung bleibt klein am linken Rand
var karte: PanelContainer
var sb: StyleBoxFlat
var rand: Color
var bild: TextureRect
var titel: Label
var text: Label
var zeile: Label
var oft := {}              # Satz -> [wie oft gezeigt, zuletzt ausgelöst]
var e_ms := -99999
var zeit := 0.0            # Spielzeit seit dem Laden
var bei_ab := 0.0         # ab dann darf das nächste Beiwerk kommen
var bei := {}              # Art -> [wie oft gezeigt, ab wann wieder]
var wartet := {}           # Art -> [Text, seit wann]
var gezaehlt := 0         # für den Prüf-Spieler: so viele Meldungen kamen bisher
var saetze := RegEx.create_from_string("(?<=[^0-9.][.!?]|[0-9][!?])\\s+(?=[A-ZÄÖÜ+])")
var ziffern := RegEx.create_from_string("[0-9][0-9.,]*[KMBTQ]?")


static func lesezeit(buchstaben: int) -> float:
	return LESE_S + buchstaben / LESE_JE_S


## Für Nachlesen. neu = noch nicht zu Ende gelesen
func merken(art: String, ueber: String, t: String, neu: bool) -> void:
	var key := ziffern.sub(ueber + "|" + t, "#", true)
	liste = liste.filter(func(e): return e.key != key)
	var mins := int(main.day_time * 24.0 * 60.0)
	liste.push_front({"art": art, "titel": ueber, "text": t, "uhr": "%02d:%02d" % [mins / 60, mins % 60], "neu": neu, "key": key, "ms": Time.get_ticks_msec()})
	var leute := liste.filter(func(e): return e.art == "leute")
	if leute.size() > MERKT_LEUTE:
		liste.erase(leute[-1])
	liste = liste.slice(0, MERKT)


func gelesen(ueber: String, t: String) -> void:
	var key := ziffern.sub(ueber + "|" + t, "#", true)
	for e in liste:
		if e.key == key:
			e.neu = false


## Fürs Zeichen am Knopf: nur was wirklich durchgerutscht ist. Was noch dasteht oder wartet, zählt nicht, und Leute reden ständig
func ungelesen() -> int:
	var bis := Time.get_ticks_msec() - ALT_MS - 15000
	return liste.filter(func(e): return e.neu and e.art != "leute" and e.ms < bis).size()


func _art(d: Dictionary) -> String:
	var t: String = d.titel + d.text
	if t.begins_with("Tipp") or t.begins_with("Psst"):
		return "tipp"
	if "ERFOLG" in t or "REKORD" in t:
		return "erfolg"
	return "waechter" if "ächter" in t or "WÄCHTER" in t else str(d.art)


## Mitten im Kampf liest keiner. Dann kommt nur, was eilt (Warnungen und Antworten), der Rest danach
func _kampf() -> bool:
	if not _waechter_nah():
		return false
	var s: Dictionary = main.specials[main.waechter._waechter_id()]
	return s.hp < s.max and s.hp > 0.0


## Umgehauen oder weggeschubst: so lange steht die Lese-Uhr
func fliegt() -> bool:
	var lp: Node = main.local_player
	return lp != null and (lp.squash_t > 0.0 or lp.push.length() > 2.0)


func _darf(d: Dictionary) -> bool:
	if main.overlay_kind != "":
		return d.art == "klein" and d.get("eilt", false)  # große Tafeln nie über einem offenen Fenster
	return d.get("eilt", false) or not _kampf()


## Je kleiner, desto eher. Beiwerk und Tipps lassen allem anderen den Vortritt
func _rang(d: Dictionary) -> int:
	if d.get("eilt", false) or d.art == "zone":
		return 0
	if d.art == "gross":
		return 1
	return 3 if BEIWERK.any(func(a): return a in d.text) else 2


## Was noch nicht gelesen ist, kommt danach wieder
func _zurueck() -> void:
	if not jetzt.is_empty() and alter < dauer() * 0.8:
		jetzt.ms = Time.get_ticks_msec()
		schlange.push_front(jetzt)
	jetzt = {}


func _lernt() -> bool:
	return main != null and main.tutor != null and int(main.cfg.get("tut", 0)) < main.tutor.basis


## w_16: Hat man diesen Satz jetzt wirklich oft genug gelesen?
func genug(t: String) -> bool:
	var ms := Time.get_ticks_msec()
	var o: Array = oft.get(t, [0, ms])
	if ms - int(o[1]) > OFT_MS:
		o[0] = 0
	o[1] = ms
	oft[t] = o
	if main.overlay_kind != "" or ms - e_ms < FRAGE_MS:
		return false
	o[0] += 1
	return o[0] > OFT


## w_1: lange Meldungen in kurze Stücke, jedes ganze Sätze
func _teile(t: String, ganz := GANZ, lang := SATZ) -> Array:
	if t.length() <= ganz:
		return [t]
	var teile := []
	for satz in saetze.sub(t, "\n", true).split("\n", false):
		if teile.is_empty() or teile[-1].length() + satz.length() >= lang:
			teile.append(satz)
		else:
			teile[-1] += " " + satz
	return teile if not teile.is_empty() else [t]


## Update 178: was man selbst kauft, sieht man schon im Fenster. Nur die Freunde bekommen es gesagt. Update 224: genauso, was man selbst ausbaut,
## am Holzbrett bezahlt oder verkauft
func _selbst_gekauft(t: String) -> bool:
	var ich: String = main._pname(main._my_id())
	if t.begins_with(ich + " hat ") and (" hat Teil " in t or " Holz verkauft: +" in t or "ausgebaut" in t or " hat etwas für alle gekauft" in t):
		return true
	return (t.begins_with(ich + ": ") and " Stufe " in t) or t.begins_with(ich + " lässt bauen: ") or (t.begins_with(ich + " hat ") and t.ends_with(" gekauft!"))


## Beiwerk stellt sich an, Eiliges kommt gleich. Was auf [E] oder in einem Fenster antwortet, kommt immer.
func _gebremst(t: String) -> bool:
	if main.overlay_kind != "" or Time.get_ticks_msec() - e_ms < FRAGE_MS:
		return false
	for a in EILIG:
		if a in t:
			var b: Array = bei.get(a, [0, 0.0])
			if zeit < float(b[1]):
				return true
			bei[a] = [int(b[0]) + 1, zeit + ART_PAUSE]
			return false
	for a in BEIWERK:
		if a in t:
			wartet[a] = [t, zeit]
			merken(_art({"titel": "", "text": t, "art": "klein"}), "", tr(t), false)  # vielleicht kommt es nie dran: nachlesen kann man es, ohne Zeichen am Knopf
			return true
	return false


## das Seltenste, was gerade ansteht ("" = nichts)
func _beiwerk() -> String:
	if zeit < bei_ab:
		return ""
	var best := ""
	for a in wartet.keys():
		if zeit - float(wartet[a][1]) > BEI_PAUSE:
			wartet.erase(a)
		elif zeit >= float(bei.get(a, [0, 0.0])[1]) and (best == "" or int(bei.get(a, [0])[0]) < int(bei.get(best, [0])[0])):
			best = a
	if best == "":
		return ""
	var t: String = wartet[best][0]
	wartet.erase(best)
	bei[best] = [int(bei.get(best, [0])[0]) + 1, zeit + ART_PAUSE]
	bei_ab = zeit + BEI_PAUSE
	return t


func _zone_merken() -> void:
	var z: int = main.unlocked_zone
	if z > zone_alt and zone_alt > 0 and zeit > 5.0:
		verteilt_bis = zeit + NACH_DAUER
		nach_ab = zeit + NACH_ABSTAND
	zone_alt = z


## Gerade ging eine Zone auf und das hier hat Zeit? Dann kommt es später dran (true). a = was später gezeigt wird
func _spaeter(t: String, a: Array) -> bool:
	_zone_merken()
	if zeit >= verteilt_bis:
		return false
	var rang: int = (NACH_KURZ + NACH_ZONE).find_custom(func(s): return s in t or tr(s) in t)
	if rang < 0:
		return false
	nach = nach.filter(func(d): return d.a != a)
	nach.append({"rang": rang, "a": a, "zeit": zeit})
	return true


## Das Nützlichste, was jetzt dran ist ([] = nichts). Veraltetes fällt weg
func _nach() -> Array:
	nach = nach.filter(func(d): return zeit - float(d.zeit) < (NACH_KURZ_S if d.rang < NACH_KURZ.size() else NACH_LANG_S))
	if nach.is_empty() or zeit < nach_ab:
		return []
	var best: Dictionary = nach.reduce(func(x, y): return y if y.rang < x.rang else x)
	nach.erase(best)
	nach_ab = zeit + NACH_ABSTAND
	return best.a


## Die allerersten Schritte: da zeigt Lumi alles selbst, und was es gebracht hat, steht unten groß im Bild (lehrfilm.gd)
func _stumm() -> bool:
	return _lernt() and main.tutor.lf != null and main.tutor.lf.voll() and main.overlay_kind == "" and Time.get_ticks_msec() - e_ms >= FRAGE_MS


func klein(t: String) -> void:
	if _stumm():
		return
	if _selbst_gekauft(t) or SIEHT_MAN.any(func(n): return n in t) or (_lernt() and NEBENBEI.any(func(n): return n in t)) or (main.unlocked_zone < 2 and AB_ZONE_2.any(func(n): return n in t)) or _spaeter(t, [t]) or _gebremst(t):
		return
	_klein(t)


func _klein(t: String) -> void:
	_dazu({"art": "klein", "titel": "", "text": t, "zeile": "", "farbe": GOLD, "icon": "", "ton": ""})


## Antwort auf einen Knopf: kommt sofort, nicht erst hinter allem anderen
func sofort(t: String) -> void:
	if main.komfort:
		main.komfort.vorlesen(t)
	schlange = schlange.filter(func(d): return d.text != t)
	if jetzt.get("text", "") == t or jetzt.get("eilt", false):
		jetzt = {}
	_zurueck()
	_klein(t)  # eine Antwort wird nie weggefiltert
	_vor(t)


## Die Kleine, die gerade dasteht, macht Platz und kommt gleich danach wieder
func _hinter() -> void:
	var vorn: Dictionary = schlange.pop_front()
	_zurueck()
	schlange.push_front(vorn)


func _vor(t: String) -> void:
	var i := schlange.find_custom(func(d): return d.text == t)
	if i < 0:
		return
	schlange[i].eilt = true
	schlange.push_front(schlange.pop_at(i))
	if jetzt.is_empty() or jetzt.art == "klein":
		_hinter()
		_naechste()


## Gleich passiert dir etwas (Wächter): ganz nach vorn, eine kleine Meldung macht dafür Platz. Nach OFT Mal kennt man es (genug)
func warnung(t: String) -> void:
	main.notify_local(t)
	_vor(t)


func _fern() -> bool:
	return main != null and main.draussen != null and main.draussen.insel != null and main.draussen.insel.winterlich()


## Kommt das aus dem Camp, während man auf See ist? Dann wartet es hier (true). team = Nachricht an alle, die wartet auch ohne Stichwort,
## außer es geht um jemanden, der mit auf der Reise ist.
func aufheben(t: String, a: Array, team := false) -> bool:
	if not _fern():
		return false
	var hat := func(s: String) -> bool: return s in t or tr(s) in t
	var kurz := CAMP_KURZ.any(hat)
	if not kurz and not CAMP.any(hat):
		if not team or FERN_EIGEN.any(hat):
			return false
		for p in main.players_node.get_children():
			if p.player_name in t and (p == main.local_player or main.draussen.insel.ort.hier(p.global_position)):
				return false
	var key := ziffern.sub(t, "#", true)
	post = post.filter(func(d): return d.key != key)
	post.append({"art": a.size(), "a": a, "zeit": zeit, "kurz": kurz, "key": key})
	for art in [1, 6]:  # von jeder Sorte nur so viele, wie danach gezeigt werden
		var l := post.filter(func(d): return d.art == art)
		if l.size() > (MAX_KLEIN if art == 1 else MAX_GROSS):
			post.erase(l[0])
	return true


func _post(delta: float) -> void:
	heim = 0.0 if _fern() else heim + delta
	if heim < 3.0:
		return
	var alle := post
	post = []
	for d in alle:
		if not d.kurz or zeit - float(d.zeit) < KURZ_S:
			if d.art == 1:
				main.notify_local(d.a[0])
			else:
				gross.callv(d.a)


func gross(t: String, unter: String, z := "", farbe := GOLD, icon := "", ton := "") -> void:
	if aufheben(t, [t, unter, z, farbe, icon, ton]) or _spaeter(t, [t, unter, z, farbe, icon, ton]):
		return
	_gross(t, unter, z, farbe, icon, ton)


func _gross(t: String, unter: String, z: String, farbe: Color, icon: String, ton: String) -> void:
	if NUR_KLEIN.any(func(s): return t.begins_with(s) or t.begins_with(tr(s))):
		_klein(tr(t))
		return
	_dazu({"art": "gross", "titel": t, "text": unter, "zeile": z, "farbe": farbe, "icon": icon, "ton": ton})


func zone(t: String, unter: String) -> void:
	if _stumm():
		return
	schlange = schlange.filter(func(d): return d.art != "zone")  # nur der neueste Ort zählt
	_dazu({"art": "zone", "titel": t, "text": unter, "zeile": "", "farbe": GOLD, "icon": "", "ton": ""})


## Wieder im Camp: der Name vom Wald blendet sofort aus
func zone_weg() -> void:
	schlange = schlange.filter(func(d): return d.art != "zone")
	if jetzt.get("art", "") == "zone":
		alter = maxf(alter, dauer())


## Gleiche Meldungen werden eine: derselbe Text zählt hoch (x2), bei anderen Zahlen gilt die neueste
func _dazu(d: Dictionary) -> void:
	if not "Holz verkauft" in d.text:
		gezaehlt += 1
	d.n = 1
	d.teil = 0
	d.ms = Time.get_ticks_msec()
	d.eilt = d.ms - e_ms < FRAGE_MS
	merken(_art(d), tr(d.titel), tr(d.text) + ("\n" + tr(d.zeile) if d.zeile != "" else ""), true)
	d.key = ziffern.sub(d.titel + "|" + d.text, "#", true)
	for alt in [jetzt] + schlange:
		if alt.get("key", "") != d.key:
			continue
		if alt.titel == d.titel and alt.text == d.text:
			alt.n += 1
		alt.titel = d.titel
		alt.text = d.text
		alt.zeile = d.zeile
		alt.teil = 0
		if is_same(alt, jetzt) and karte:
			_fuellen()
			alter = minf(alter, EIN)
		return
	if d.art == "zone":
		schlange.push_front(d)
		return
	schlange.append(d)
	var gleiche := schlange.filter(func(e): return e.art == d.art)
	if gleiche.size() > (MAX_KLEIN if d.art == "klein" else MAX_GROSS):
		schlange.erase(gleiche.reduce(func(a, b): return b if _rang(b) > _rang(a) else a))  # das Unwichtigste, davon das Älteste: es steht unter Nachlesen


## Runde 210: der Satz gilt nicht mehr (Bau-Modus schon wieder aus)
func zurueckziehen(anfang: String) -> void:
	schlange = schlange.filter(func(d): return not d.text.begins_with(anfang))
	if str(jetzt.get("text", "")).begins_with(anfang):
		alter = maxf(alter, dauer())
		jetzt.teil = jetzt.stuecke.size() - 1


func frei() -> bool:
	return jetzt.is_empty()


func _satz() -> String:
	return jetzt.get("stuecke", [jetzt.text])[jetzt.teil]


## Unterkante der Karte in der Mitte (für die Baum-Leiste darunter), 0 = nichts zu sehen
func unten() -> float:
	return karte.position.y + karte.size.y * karte.scale.y if karte and karte.visible and not seite else 0.0


## Update 200 (Adrian: "Popups klein, am Rand, nie im Weg, nie zwei übereinander"): Spricht Lumi, schaut man ein Ding an oder hackt man,
## gehört die Mitte dem. Fenster und Spieltische haben ihren eigenen Streifen.
func _mitte_belegt() -> bool:
	var h: Node = main.hud2
	if main.overlay_kind != "" or h == null or h.pill == null or not main.stats_panel.visible or (main.mobile and main.bauwerk and main.bauwerk.park.schnitzt):
		return false
	var lumi: bool = main.tutor != null and main.tutor.tafel != null and main.tutor.tafel.visible
	var info: bool = main.stationen != null and main.stationen.karte != null and main.stationen.karte.visible
	var tal: bool = main.waechter != null and main.waechter.hud != null and main.waechter.hud.visible
	return lumi or info or tal or h.pill.visible or h.ring.visible or _waechter_nah() or _tor_vorn()


## Update 224: geht man auf ein Tor zu, ist sein Schild zu lesen und nicht die Meldung davor
func _tor_vorn() -> bool:
	var cam := main.get_viewport().get_camera_3d()
	if cam == null or main.draussen == null or main.draussen.wald == null:
		return false
	var tor: Node = main.draussen.wald.tor
	var feld := platz().grow(20.0)
	for k in tor.tore:
		var n: Node3D = tor.tore[k].n
		var ort := n.to_global(Vector3(0, tor.BAU[tor.ART[k.x]].s[0], 0))
		if ort.distance_to(cam.global_position) < TOR_NAH and not cam.is_position_behind(ort) and feld.has_point(cam.unproject_position(ort)):
			return true
	return false


# ein Wächter steht oben in der Mitte: dort soll nichts vor seinem Gesicht liegen
func _waechter_nah() -> bool:
	if main.waechter == null or main.local_player == null:
		return false
	var wid: int = main.waechter._waechter_id()
	return wid >= 0 and main.local_player.global_position.distance_to(main.specials[wid].pos) < WAECHTER_NAH


func dauer() -> float:
	if jetzt.is_empty():
		return 0.0
	var lang: int = jetzt.titel.length() + _satz().length() + (jetzt.zeile.length() if jetzt.get("stuecke", []).size() < 2 else 0)
	return lesezeit(lang)


func _process(delta: float) -> void:
	if main == null or main.ui_root == null:
		return
	if not main.in_game:
		zone_alt = 0
		if main.overlay_kind == "":
			jetzt = {}
			if karte:
				karte.visible = false
			return
	else:
		zeit += delta
		_zone_merken()
	if not post.is_empty():
		_post(delta)
	if jetzt.is_empty() and schlange.is_empty() and main.overlay_kind == "" and not _fern():
		var n := _nach() if not verdeckt() else []
		var b := _beiwerk() if nach.is_empty() and n.is_empty() else ""
		if n.size() == 1:
			_klein(n[0])
		elif not n.is_empty():
			_gross.callv(n)
		elif b != "":
			_klein(b)
	if Input.is_action_pressed("interact"):
		e_ms = Time.get_ticks_msec()
	elif main.overlay_kind != "" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		e_ms = Time.get_ticks_msec()
	if verdeckt():  # Buch, große Karte, Kamera: warten, bis wieder Platz ist
		if karte:
			karte.visible = false
		for d in schlange:
			d.ms = Time.get_ticks_msec()
		return
	if karte and not jetzt.is_empty():
		karte.visible = true
	if not jetzt.is_empty() and not _darf(jetzt):  # Fenster oder Kampf: danach kommt sie wieder
		_zurueck()
	for d in schlange:
		if not _darf(d):
			d.ms = Time.get_ticks_msec()
	if not jetzt.is_empty():
		alter += delta if not fliegt() or alter < EIN else 0.0
		if alter > dauer() and jetzt.teil + 1 < jetzt.stuecke.size():
			jetzt.teil += 1
			alter = EIN
			_fuellen()
		if alter > dauer() + AUS:
			_fertig_gelesen(jetzt)
			jetzt = {}
	if jetzt.is_empty():
		if karte:
			karte.visible = false
		_naechste()
		return
	_ort()
	karte.modulate.a = clampf(alter / EIN, 0.0, 1.0) * clampf((dauer() + AUS - alter) / AUS, 0.0, 1.0)


func _fertig_gelesen(d: Dictionary) -> void:
	gelesen(tr(d.titel), tr(d.text) + ("\n" + tr(d.zeile) if d.zeile != "" else ""))


func _naechste() -> void:
	if verdeckt():
		return
	var ms := Time.get_ticks_msec()
	schlange = schlange.filter(func(d): return ms - int(d.ms) <= ALT_MS)
	var dran := schlange.filter(_darf)
	if not dran.is_empty():
		var d: Dictionary = dran.reduce(func(a, b): return b if _rang(b) < _rang(a) else a)
		schlange.erase(d)
		jetzt = d
		alter = 0.0
		seite = false
		if karte == null:
			_bauen()
		_fuellen()
		_ort()
		karte.modulate.a = 0.0
		karte.visible = true
		if d.ton != "":
			main.play_sfx(d.ton, null, -8.0)
		return


func _ort() -> void:
	seite = seite or _mitte_belegt()  # einmal am Rand, bleibt sie dort und springt nicht zurück
	karte.reset_size()
	karte.scale = Vector2.ONE * (main.hud2.lesbar() if main.hud2 else 1.0)
	if fuell_platz != platz():  # ein Fenster ging auf oder zu: Text neu umbrechen
		_fuellen()
		karte.reset_size()
	var r := platz()
	karte.scale *= minf(1.0, minf(r.size.x / (karte.size.x * karte.scale.x), r.size.y / (karte.size.y * karte.scale.y)))
	var b := karte.size.x * karte.scale.x
	karte.position = Vector2(r.position.x if _am_rand() else roundf(clampf((main.ui_root.size.x - b) * 0.5, r.position.x, r.end.x - b)), r.position.y)


## Hier liegt gar kein Fleck frei: die Meldung wartet
func verdeckt() -> bool:
	return (main.menues != null and is_instance_valid(main.menues.lade_ebene)) or main.film.an or main.anfang.aktiv() or (main.schmiede2 != null and main.schmiede2.aktiv()) or (main.funktionen != null and main.funktionen.viersaiten != null and main.funktionen.viersaiten.wer != null) or (main.funktionen != null and main.funktionen.feld != null and main.funktionen.feld.wer != null) or main.overlay_kind in ["tippbuch", "weltkarte"] or (main.funktionen != null and main.funktionen.fotos != null and main.funktionen.fotos.oben)


func _am_rand() -> bool:
	return seite and main.overlay_kind == "" and main.stats_panel != null and main.stats_panel.visible and not (main.mobile and main.touch and (main.touch.mehr or main.touch.am_tisch()))


## Update 178: der Platz für Meldungen. Nie hinter oder über einem Fenster, Lumis Tafel oder der Ziel-Karte.
## Fenster offen: der Streifen darüber, den alle Fenster frei lassen. Holztafel: links daneben. Sonst: Mitte oben.
func platz() -> Rect2:
	var u: Vector2 = main.ui_root.size
	var links := 116.0 if main.mobile else 16.0  # Zurück-Knopf
	if main.overlay_kind != "" and main.overlay_kind != "holztafel":
		return Rect2(links, 4.0, u.x - links - 16.0, STREIFEN - 8.0)
	if main.mobile and main.touch and main.touch.mehr:
		return Rect2(links, 4.0, u.x - links - 16.0, STREIFEN - 8.0)
	if main.mobile and main.touch and main.touch.am_tisch():  # schmal über den Kompass, zwischen Geld und Knöpfen
		return Rect2(u.x * 0.28, 4.0, u.x * 0.36, STREIFEN - 8.0)
	if _am_rand():  # unter Geld und Rucksack, am Handy über dem Joystick
		var sp: Rect2 = main.stats_panel.get_global_rect()
		sp.position -= main.ui_root.global_position
		var breit := RAND_B
		if main.tutor and main.tutor.tafel and main.tutor.tafel.visible:
			breit = minf(breit, main.tutor.tafel.position.x - sp.position.x - 10.0)
		var oben_l := sp.end.y + 8.0
		var mess: Label = main.komfort.ruckel.schild if main.komfort and main.komfort.ruckel else null
		if mess and mess.visible:  # die Ruckel-Messung steht am selben Rand
			oben_l = maxf(oben_l, mess.get_global_rect().end.y + 6.0)
		return Rect2(sp.position.x, oben_l, breit, u.y * 0.3)
	if (main.overlay_kind == "" or not main.mobile) and main.stats_panel and main.stats_panel.visible:   # auch neben der Holztafel
		links = maxf(links, main.stats_panel.get_global_rect().end.x - main.ui_root.global_position.x + 10.0)
	var rechts: float = u.x - 16.0
	if main.overlay_kind == "holztafel":
		rechts = main.holztafel.wurzel.position.x - 12.0
	elif main.hud2 and main.hud2.quests and main.hud2.quests.visible:
		rechts = u.x - main.hud2.quests.breite() * main.hud2.lesbar() - 28.0
	var oben: float = Y
	if main.tutor and main.tutor.tafel and main.tutor.tafel.visible:
		oben = maxf(oben, main.tutor.tafel.get_rect().end.y + 8.0)
	elif main.mobile:  # unter der Zeile mit Zone und Uhrzeit
		oben = maxf(oben, main.info_label.get_rect().end.y + 4.0)
	return Rect2(links, oben, rechts - links, u.y * 0.4)


func _bauen() -> void:
	karte = PanelContainer.new()
	karte.name = "Meldung"
	sb = main.hud_sb(8)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	rand = sb.border_color
	karte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	karte.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	karte.add_child(h)
	bild = TextureRect.new()
	bild.custom_minimum_size = Vector2(46, 46)
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bild.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bild)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	titel = _zeile(v, _gr(27), GOLD)
	titel.add_theme_font_override("font", main.font_bold)
	text = _zeile(v, _gr(22), Color(1, 0.96, 0.88))
	zeile = _zeile(v, _gr(19), Color(0.6, 1.0, 0.5))
	for c in [karte, h, bild, v]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.ui_root.add_child(karte)


## Am Handy ist der Bildschirm klein: dort alles ein wenig größer
func _gr(gr: int) -> int:
	return int(gr * (0.9 if _am_rand() else 1.0) * (1.1 if main.mobile else 1.0))


## Runde 196: am Handy höchstens zwei Zeilen (kleine Meldung) oder Überschrift und eine Zeile (Tafel). Ein langer Satz wird dafür etwas kleiner
func _passt(l: Label, t: String, gr: int, zeilen: int) -> int:
	while main.mobile and gr > HANDY_MIN and l.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x > _breite() * (zeilen - 0.12 * (zeilen - 1)) - 14.0:
		gr -= 1
	return gr


## Was nacheinander in der Karte steht. Handy: auch die Tafel zeigt Satz für Satz, die grüne Zeile kommt zuletzt
func _stuecke() -> Array:
	if jetzt.art == "klein":
		return _teile(tr(jetzt.text))
	if not main.mobile or jetzt.art == "zone":
		return [tr(jetzt.text)]
	var l: Array = _teile(tr(jetzt.text), SATZ_TAFEL, SATZ_TAFEL) if jetzt.text != "" else []
	if jetzt.zeile != "":
		l.append(tr(jetzt.zeile))
	return l if not l.is_empty() else [""]


func _zeile(v: Node, gr: int, farbe: Color) -> Label:
	var l: Label = main._lbl(v, gr, farbe)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.01, 0.95))
	return l


## So breit darf der Text sein, damit die Tafel in ihren Platz passt. Im Streifen über einem Fenster ist es eine lange Zeile
func _breite() -> float:
	var r := platz()
	var innen: float = r.size.x / (main.hud2.lesbar() if main.hud2 else 1.0) - 90.0
	return maxf(innen, 240.0) if r.size.y < STREIFEN else clampf(innen, 200.0 if _am_rand() else 240.0, 640.0)


func _fuellen() -> void:
	fuell_platz = platz()
	var ort: bool = jetzt.art == "zone" and not _am_rand()  # groß und ohne Tafel nur, wenn die Mitte frei ist
	jetzt.stuecke = _stuecke()
	var tafel: bool = main.mobile and jetzt.art == "gross"
	sb.bg_color.a = 0.0 if ort else 0.9
	sb.border_color = Color(rand, 0.0 if ort else 1.0)
	bild.texture = main.icon_tex(jetzt.icon) if jetzt.icon != "" else null
	bild.visible = bild.texture != null
	titel.add_theme_color_override("font_color", Color(1, 0.95, 0.8) if ort else jetzt.farbe)
	for e in [[titel, tr(jetzt.titel), 40 if ort else _gr(27)], [text, _satz(), _gr(22)], [zeile, tr(jetzt.zeile) if not tafel else "", _gr(19)]]:
		var l: Label = e[0]
		var t: String = e[1]
		if l == (titel if jetzt.titel != "" else text) and jetzt.n > 1:
			t += "  x%d" % jetzt.n
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.text = t
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _am_rand() else HORIZONTAL_ALIGNMENT_CENTER
		var gr: int = e[2] if ort else _passt(l, t, e[2], 2 if jetzt.art == "klein" else 1)
		l.add_theme_font_size_override("font_size", gr)
		l.visible = t != ""
		l.add_theme_constant_override("outline_size", 10 if ort else 5)
		l.custom_minimum_size.x = minf(_breite(), l.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x + 14.0)


# ---------------------------------------------------------------- Prüfen (--selftest)

func selbsttest() -> Array:
	var f := []
	var alt := [schlange, jetzt, liste]
	schlange = []
	jetzt = {}
	schlange = [{"text": "BAU-MODUS: Test"}, {"text": "Anderes"}]
	zurueckziehen("BAU-MODUS:")
	if schlange != [{"text": "Anderes"}]:
		f.append("meldungen: zurückziehen %s" % str(schlange))
	schlange = []
	var tut: int = int(main.cfg.get("tut", 0))
	main.cfg.tut = 0
	klein("NEUER REKORD!  Test")
	klein("Neu im Sammelbuch: Test")
	if not schlange.is_empty() and main.tutor:
		f.append("meldungen: beim ersten Lernen redet noch jemand dazwischen")
	main.cfg.tut = main.tutor.FERTIG if main.tutor else tut
	var uz: int = main.unlocked_zone
	main.unlocked_zone = 1
	klein("ROLLE FÄLLER: Stufe 2!  +1 % Schaden")
	klein(main._pname(main._my_id()) + ": Scharfe Schneide Stufe 2")
	if not schlange.is_empty():
		f.append("meldungen: Rollen-Stufe oder eigener Kauf in Zone 1")
	main.unlocked_zone = maxi(uz, 2)
	klein("Affe klaut Holz")
	klein("Affe klaut Holz")
	klein("Du hast 3 Stämme")
	klein("Du hast 14 Stämme")
	if schlange.size() != 2 or schlange[0].n != 2 or schlange[1].text != "Du hast 14 Stämme":
		f.append("meldungen: gleiche werden nicht zusammengelegt %s" % [schlange])
	var merk := [oft, e_ms, main.overlay_kind, bei, wartet, zeit, bei_ab]
	oft = {}
	e_ms = -99999
	main.overlay_kind = ""
	if [genug("Hihi"), genug("Hihi"), genug("Hihi")] != [false, false, true]:
		f.append("meldungen: derselbe Satz kommt öfter als zweimal")
	e_ms = Time.get_ticks_msec()
	if genug("Hihi"):
		f.append("meldungen: Antwort auf [E] verschluckt")
	e_ms = -99999
	bei = {"NEUER REKORD": [5, 0.0]}
	wartet = {}
	zeit = 1000.0
	bei_ab = 0.0
	schlange = []
	klein("NEUER REKORD!  Test")
	klein("Horst ist jetzt Level 3 und arbeitet etwas schneller.")
	klein("Horst hat 9 Rohstoffe ins Regal geräumt.")
	klein(main._pname(main._my_id()) + " hat 9 Holz verkauft: +5 Geld")
	if not schlange.is_empty() or _beiwerk() != "Horst ist jetzt Level 3 und arbeitet etwas schneller." or _beiwerk() != "":
		f.append("meldungen: Beiwerk nicht gebremst oder Seltenes nicht zuerst")
	klein("Der WÄCHTER von Zone 3 ist gefallen!")
	klein("Ein Affe hat Mia ein Holz geklaut!")
	klein("Ein Affe hat Tom ein Holz geklaut!")
	klein("Opas Auftrag geschafft! +5 Geld.")
	if schlange.size() != 3:
		f.append("meldungen: Wichtiges oder Eiliges falsch %s" % [schlange])
	schlange = []
	bei = merk[3]
	wartet = merk[4]
	zeit = merk[5]
	bei_ab = merk[6]
	oft = merk[0]
	e_ms = merk[1]
	main.overlay_kind = merk[2]
	var puh := "Puh, ist der schwer! Allein schleppst du ihn langsam. Mit einem Freund am anderen Ende geht es schneller und gibt mehr Geld."
	var stuecke := _teile(puh + " " + puh)
	if stuecke.size() < 2 or _teile(puh) != [puh] or _teile("Kurz. Und gut.") != ["Kurz. Und gut."]:
		f.append("meldungen: Sätze falsch geteilt %s" % [stuecke])
	for i in 9:
		klein("Zeile " + "abcdefghi"[i])
		gross("Tafel " + "abcdefghi"[i], "")
	zone("WALD", "")
	if schlange.size() != MAX_KLEIN + MAX_GROSS + 1 or schlange[0].art != "zone":
		f.append("meldungen: Schlange zu lang %d" % schlange.size())
	_naechste()
	if main.overlay_kind == "" and (jetzt.get("art", "") != "zone" or karte == null):
		f.append("meldungen: Zonen-Titel kommt nicht zuerst")
	jetzt = {}
	schlange = []
	klein("Der WÄCHTER von Zone 3 ist gefallen!")
	_naechste()
	sofort("Antwort")
	if main.overlay_kind == "" and jetzt.get("text", "") != "Antwort":
		f.append("meldungen: Antwort kommt nicht sofort")
	if schlange.size() != 1 or liste.filter(func(e): return e.neu).size() < 2 or ungelesen() > liste.filter(func(e): return e.ms < Time.get_ticks_msec() - ALT_MS).size():
		f.append("meldungen: was noch keiner gelesen hat, ist weg %s" % [schlange])
	_fertig_gelesen({"titel": "", "text": "Antwort", "zeile": ""})
	if liste.any(func(e): return e.text == tr("Antwort") and e.neu) or absf(lesezeit(140) - 12.0) > 0.01:
		f.append("meldungen: Lesezeit oder gelesen falsch")
	for i in MERKT + 5:
		merken("leute" if i % 2 else "klein", "", "Probe " + "abcdefghijklmnopqrstuvwxyz"[i % 26] + "abc"[i / 26], false)
	if liste.size() > MERKT or liste.filter(func(e): return e.art == "leute").size() != MERKT_LEUTE:
		f.append("meldungen: Nachlesen hat %d" % liste.size())
	liste = []
	klein("Wartet")
	_naechste()
	main.overlay_kind = "team"
	if main.waechter and (_darf(jetzt) or dauer() < LESE_S):
		f.append("meldungen: läuft hinter dem Fenster weiter")
	main.overlay_kind = merk[2]
	jetzt = {}
	schlange = []
	merk = [main.overlay_kind, main.overlay.visible]
	var merk_e := e_ms
	main.overlay_kind = "team"  # Update 178: über jedem Fenster bleibt der Streifen frei, auch für den längsten Satz
	e_ms = Time.get_ticks_msec()
	klein("Wartet am Tor und will Teak. ".repeat(6))
	e_ms = merk_e
	_naechste()
	if karte and karte.position.y + karte.size.y * karte.scale.y > STREIFEN:
		f.append("meldungen: ragt ins Fenster %.0f" % (karte.position.y + karte.size.y * karte.scale.y))
	main.overlay_kind = "weltkarte"
	if not verdeckt():
		f.append("meldungen: läuft hinter der großen Karte")
	main.overlay_kind = merk[0]
	if karte:
		for c in [karte] + karte.find_children("*", "Control", true, false):
			if c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				f.append("meldungen: %s fängt Klicks ab" % c.name)
		karte.visible = false
	if main.mobile:  # Runde 196: Tafel am Handy zeigt Satz für Satz, die grüne Zeile zuletzt
		jetzt = {"art": "gross", "titel": "ZIEL", "text": "Ihr habt alle Aufgaben erledigt. Um Mitternacht (echte Uhr) gibt es neue.", "zeile": "+5 Geld"}
		if _stuecke().size() < 2 or not "5" in _stuecke()[-1] or karte and _passt(text, "Wartet am Tor. ".repeat(20), _gr(22), 2) != HANDY_MIN:
			f.append("meldungen: Tafel am Handy zu groß %s" % [_stuecke()])
	f.append_array(_rand_probe())
	f.append_array(_see_probe())
	f.append_array(_zonen_probe())
	schlange = alt[0]
	jetzt = alt[1]
	liste = alt[2]
	main.unlocked_zone = uz
	main.cfg.tut = tut
	return f


## Update 200: sieht man etwas an, liegt die Meldung am Rand und auf nichts anderem
func _rand_probe() -> Array:
	var f := []
	var h: Node = main.hud2
	if h == null or h.pill == null or main.overlay_kind != "" or verdeckt() or main.ui_root.size.x < 800.0:  # ohne Fenster ist das Handy-Bild winzig, dafür gibt es --formhud
		return f
	var merk: Array = [h.pill.visible, main.stats_panel.visible]
	main.stats_panel.visible = true
	h.pill.visible = true
	jetzt = {}
	schlange = []
	zone("VULKAN-HANG", "Heißes Holz: Fällt zwei Bäume nacheinander, dann gibt jeder vierte einen Stamm mehr.")
	_naechste()
	var r := Rect2(karte.position, karte.size * karte.scale)
	for c: Control in [main.stats_panel, h.quests.kasten, main.tutor.tafel if main.tutor else null, main.compass]:
		if c and c.is_visible_in_tree() and c.get_global_rect().grow(-1.0).intersects(Rect2(r.position + main.ui_root.global_position, r.size)):
			f.append("meldungen: am Rand liegt sie auf %s" % c.name)
	if not seite or r.end.x > main.ui_root.size.x * 0.42 or r.end.y > main.ui_root.size.y * 0.6 or unten() != 0.0:
		f.append("meldungen: nicht am Rand %s" % r)
	seite = false
	h.pill.visible = merk[0]
	main.stats_panel.visible = merk[1]
	karte.visible = false
	jetzt = {}
	schlange = []
	return f


## auf See: das Camp wartet, die Reise und Antworten nicht. Zurück: das Bleibende kommt, das Vorbeie nicht
func _see_probe() -> Array:
	var f := []
	var insel = main.draussen.insel if main.draussen else null
	if insel == null:
		return f
	var alt := [insel.fahrt, post, oft, zeit, schlange, main.messages.duplicate()]
	insel.fahrt = {"t": 0.0, "dauer": 9.0, "hin": true}
	post = []
	oft = {}
	schlange = []
	main.notify_local("Ein Wunsch vom Zettelbaum ist erfüllt. Hol dir dort deinen Dank ab.")
	main.notify_local("Ein GOLDBAUM ist in Zone 7 erschienen! Folgt dem goldenen Lichtstrahl!")
	gross("REGENZEIT", "")
	if not aufheben("Mia hat das Foto-Haus auf Stufe 2 ausgebaut!", ["Mia hat das Foto-Haus auf Stufe 2 ausgebaut!"], true) or not schlange.is_empty() or post.size() != 4:
		f.append("meldungen: Camp redet auf See %d %d" % [schlange.size(), post.size()])
	if aufheben("Der Hebel klemmt.", ["Der Hebel klemmt."]) or aufheben("Die Lichter gehen an! Eine Riesentanne leuchtet wieder.", [""], true) or aufheben(main.local_player.player_name + " hat etwas gefunden", [""], true):
		f.append("meldungen: die Reise selbst ist stumm")
	insel.fahrt = {}
	zeit += KURZ_S + 1.0
	if not _fern():
		_post(0.0)
		if post.is_empty() == false and heim < 3.0:
			_post(3.1)
		if not post.is_empty() or schlange.size() != 3:
			f.append("meldungen: nach der Reise falsch %s" % [schlange])
	insel.fahrt = alt[0]
	post = alt[1]
	oft = alt[2]
	zeit = alt[3]
	schlange = alt[4]
	main.messages.assign(alt[5])
	return f


## Runde 201: Zone 2 geht auf. Der Wächter kommt sofort, der Rest einzeln mit Abstand, das Nützlichste zuerst, Vorbeies gar nicht
func _zonen_probe() -> Array:
	var alt := [schlange, zeit, zone_alt, verteilt_bis, nach_ab, nach, bei, wartet, main.unlocked_zone]
	schlange = []
	nach = []
	zeit = 1000.0
	verteilt_bis = 0.0
	zone_alt = 1
	main.unlocked_zone = 2
	klein("Auf der Weltkarte [M] steht ein neues Fragezeichen.")
	gross("NEUER BAUPLATZ: TEST", "")
	klein("Was war das? Ein kleiner Gnom kichert im Gebüsch... Fang ihn!")
	klein("Ein uralter WÄCHTERBAUM bewacht den Weg in Zone 3! Erst wenn er fällt, geht es weiter (Kompass: Wächter).")
	var f := [] if schlange.size() == 1 and "WÄCHTER" in schlange[0].text and nach.size() == 3 else ["meldungen: neue Zone, sofort kommt %s" % [schlange]]
	var folge := [_nach()]
	zeit += NACH_KURZ_S + 1.0
	for i in 2:
		folge.append(_nach())
		folge.append(_nach())
		zeit += NACH_ABSTAND
	if folge.map(func(a): return "" if a.is_empty() else str(a[0]).left(9)) != ["", "NEUER BAU", "", "Auf der W", ""]:
		f.append("meldungen: neue Zone, danach falsch verteilt %s" % [folge])
	zeit += NACH_DAUER
	klein("Auf der Weltkarte [M] steht ein neues Fragezeichen.")
	if not nach.is_empty() or schlange.size() != 2:
		f.append("meldungen: wartet auch lange nach der neuen Zone")
	schlange = alt[0]
	zeit = alt[1]
	zone_alt = alt[2]
	verteilt_bis = alt[3]
	nach_ab = alt[4]
	nach = alt[5]
	bei = alt[6]
	wartet = alt[7]
	main.unlocked_zone = alt[8]
	return f
