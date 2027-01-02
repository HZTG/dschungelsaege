extends "res://zielmodul.gd"
## Update 162 Ziel für heute, "Was war zuletzt?" und die Übersicht in Prozent.
## - Ziel für heute: die einzige Liste für den Tag. Drei kleine Ziele, dann eine große (Zone oder Bäume) und zwei bunte, möglichst andere als gestern, zusammen etwa zwei Stunden.
##   Jedes Ziel zahlt seinen Lohn von selbst (_auszahlen). Neue gibt es am nächsten echten Tag. Steht klein auf der Ziel-Karte (zielkarte.gd) und groß im Fenster Aufgaben (aufgaben.gd).
## - Was war zuletzt?: wer nach mehr als einer halben Stunde wiederkommt, sieht seine letzten Taten, die letzten Bilder und das nächste Ziel.
##   Nach zwei Wochen erklärt Lumi das Wichtigste noch einmal.
## - 100 Prozent: alles, was man sammeln und schaffen kann, mit Balken. Fenster: Buch [J].
## Daten: main.prog.heute {d: Tag, ziele: [[art, soll, von]], n: {kleine Art: Zähler von heute}, da: [bezahlte Arten], frucht: bool, fertig: bool, besuch: [geheime Orte von heute]}, main.prog.da {Name: {t: Zeit, a: Zahlen beim Kommen, e: Zahlen beim Gehen}}

const PAUSE_S := 1800
const LANG_S := 14 * 86400
const NEUES_S := 3 * 3600         # Runde 209: ab so viel Pause drei Dinge zum Ausprobieren (nochnie.gd)
const NOCHNIE := preload("res://nochnie.gd")
const TAG_AB_S := 6 * 3600        # Update 213: ab so viel Pause und an einem neuen Tag erzählt das Fenster auch von den Helfern
const TAKT := 5.0
var fest_nr := 0
const ANTEIL_JE := 40              # Update 214: von je so vielen Bäumen der anderen bekommt man einen Axt-Splitter, wenn man wiederkommt
const ANTEIL_MAX := 12
## Kleine Ziele: Menge in Zone 0, wächst mit der Zone. Gezählt wird ab dem Morgen (zaehlen, aus main.prog_event)
const KLEIN := {"baeume": 60.0, "holz": 120.0, "affen": 4.0, "geld": 0.0, "special": 1.0}
const BILD := {"baeume": "tool0", "holz": "st_holzlager", "affen": "affe", "geld": "item_gold", "special": "st_gbaum", "zone": "t_zone", "baum": "tool0", "eck": "x_lichtung", "besuch": "x_lichtung",
	"zettel": "f_brief", "taverne": "pc_taverne", "lied": "item_gitarre", "tour": "mu_trommel", "konzert": "band", "museum": "item_fossil", "neu": "f_pokal"}
const LOHN := 10.0          # Stämme der besten Zone je Ziel
const LOHN_ALLE := 20.0     # noch einmal dazu, wenn alles geschafft ist
const FRUCHT_AB := 3        # so viele Ziele bringen jedem eine Goldene Frucht
const LUMI := [["tool0", "Bäume", "Halte beim Hacken den Takt. Leuchtet eine Stelle, ziel genau dorthin."],
	["st_muehle", "Holz", "Ist der Rucksack voll, bring das Holz zu einem grünen Kreis im Camp."],
	["st_schmiede", "Axt", "In der Schmiede wird deine Axt besser. Das hilft am meisten."],
	["t_zone", "Neue Zone", "Fällt Bäume, bis euer Level reicht. Fällt dann den Wächter und öffnet die Hecke."],
	["f_buch", "Verirrt?", "Die Karte oben rechts zeigt dir immer genau ein Ziel. Die Pfeile am Boden führen hin."]]

var acc := 0.0
var zahl_t := 0.0
var da := {}              # Host: peer -> true (schon begrüßt)
var gruss := {}           # was der Host über mich erzählt
var probe := false
var mehr := false         # das kurze Fenster ist aufgeklappt
var ausgepackt := false


# ---------------------------------------------------------------- Ziel für heute

static func tag_nr() -> int:
	var d := Time.get_date_dict_from_system()
	return int(d.year) * 10000 + int(d.month) * 100 + int(d.day)


func _baeume() -> int:
	var n := 0
	for k in main.stats:
		if not str(k).begins_with("_"):
			n += int(main.stats[k].get("baeume", 0))
	return n


func wert(art: String) -> float:
	if KLEIN.has(art):
		return float(main.prog.get("heute", {}).get("n", {}).get(art, 0.0))
	match art:
		"zone":
			return int(main.unlocked_zone)
		"baum":
			return _baeume()
		"eck":
			return main.draussen.ecken.zahl_gefunden()
		"besuch":
			return main.prog.get("heute", {}).get("besuch", []).size()
		"zettel":
			return int(main.prog.get("wn", {}).get("zettel", {}).get("zahl", 0))
		"taverne":
			return fk.taverne.ruf()
		"lied":
			return int(main.prog.get("bandlieder", 0))
		"tour":
			return fk.bandtour.daten().n.values().reduce(func(s, x): return int(s) + int(x), 0)
		"konzert":
			return fk.konzert.daten().get("s", {}).size()
		"museum":
			return fk.museum.gesamt()
	return main.prog.get("erf", []).size() + main.prog.get("lustig", []).size() + fk.kapitel.fertig()


## Was heute überhaupt geht: Art -> wie viel
func bunte() -> Dictionary:
	var e: Node = main.draussen.ecken
	var offen_ := 0
	var bekannt := 0
	for i in e.plaetze().size():
		if not i / e.JE_ZONE < main.unlocked_zone or e.dinge.size() <= i or not e.steht(i):   # heute nicht im Wald
			continue
		if e.stand_von(i) == 2:
			bekannt += 1
		else:
			offen_ += 1
	var out := {}
	if wert("neu") + 4 <= main.ERFOLGE.size() + fk.lustig.LISTE.size() + 5:  # wer fast alles hat, bekommt sonst ein Ziel, das nicht mehr geht
		out["neu"] = 2
	if offen_ > 0:
		out["eck"] = 1
	if bekannt >= 4:
		out["besuch"] = 3
	if main.draussen.neu.frei("zettel"):
		out["zettel"] = 2
	if fk.taverne.node and fk.taverne.node.visible:
		out["taverne"] = 2
	if fk.bandheld.offen():
		out["lied"] = 3
	if fk.bandtour.offen() and main.draussen.wald.RAST.any(func(z): return z <= int(main.unlocked_zone) and not fk.bandtour.war_erst(z)):
		out["tour"] = 1
	if fk.konzert.offen() and fk.konzert.hindernis() == "":
		out["konzert"] = 1
	if fk.museum.gesamt() > 0 and fk.museum.gesamt() + 6 < _museum_alle():
		out["museum"] = 2
	return out


## Drei kleine Ziele. "baeume" nicht neben dem großen Bäume-Ziel
func kleine_ziele(ohne: String) -> Array:
	var arten: Array = KLEIN.keys().filter(func(a): return a != ohne)
	arten.shuffle()
	return arten.slice(0, 3).map(func(a):
		var soll: float = float(KLEIN[a]) * (1.0 + 0.15 * main.unlocked_zone)
		if a == "geld":
			soll = main.zone_value(main.unlocked_zone) * 400.0 * main.lohn_mult()
		elif a == "special":
			soll = 1.0
		return [a, ceilf(soll), 0.0])


## Drei kleine, dazu drei für etwa zwei Stunden: am Anfang gehen Zonen schneller, später sind es zwei
func neue_ziele() -> Array:
	var gestern: Array = ziele().map(func(x): return x[0])
	var z: int = main.unlocked_zone
	var hin: int = mini(z + (3 if z < 3 else 2), main.probe.grenze())  # in der Probe nie ein Ziel hinter dem letzten Tor
	var lv := int(main.prog.get("lvl", 0))
	var b := 0.0
	for i in 3:
		b += main.xp_need(lv + i)
	var out := [["baum", _baeume() + clampi(int(round(b * 0.8 / 50.0)) * 50, 100, 1500), _baeume()]]
	if hin > z and not "zone" in gestern:
		out = [["zone", hin, z]]
	var da_ := bunte()
	var arten: Array = da_.keys()
	arten.shuffle()
	arten.sort_custom(func(x, y): return int(x in gestern) < int(y in gestern))  # was gestern dran war, nur im Notfall
	for a in arten.slice(0, 2):
		var von := 0.0 if a == "besuch" else wert(a)
		out.append([a, von + int(da_[a]), von])
	return kleine_ziele("baeume" if out[0][0] == "baum" else "") + out


## Host: wer an einem schon bekannten geheimen Ort steht, hat ihn heute besucht
func _besuche(h: Dictionary) -> void:
	if not ziele().any(func(z): return z[0] == "besuch" and not geschafft(z)):
		return
	var e: Node = main.draussen.ecken
	var b: Array = h.get("besuch", [])
	for p in main.players_node.get_children():
		for i in e.plaetze().size():
			if e.stand_von(i) == 2 and e.steht(i) and not i in b.map(func(x): return int(x)) and main._flat(p.global_position).distance_to(main._flat(e.ort(i).p)) < e.R + 2.0:
				b.append(i)
				h["besuch"] = b
				main.sync_prog.rpc(main.prog)


func ziele() -> Array:
	return main.prog.get("heute", {}).get("ziele", [])


## Was bezahlt ist, bleibt geschafft, auch wenn der Zähler in der neuen Runde wieder von vorn anfängt
func geschafft(z: Array) -> bool:
	return z[0] in main.prog.get("heute", {}).get("da", []) or wert(z[0]) >= float(z[1])


## [so weit, so viel]
func fortschritt(z: Array) -> Array:
	var soll := float(z[1]) - float(z[2])
	return [soll if geschafft(z) else clampf(wert(z[0]) - float(z[2]), 0.0, soll), soll]


func stand_text(z: Array) -> String:
	var s := fortschritt(z)
	return "%s / %s" % [main.fmt(s[0]), main.fmt(s[1])] if z[0] == "geld" else "%d / %d" % [int(s[0]), int(s[1])]


func fertige() -> int:
	return ziele().filter(func(z): return geschafft(z)).size()


func ziel_text(z: Array) -> String:
	return tr(_satz(z))


## Deutsch, wie es an alle geht: jeder übersetzt es bei sich
func _satz(z: Array) -> String:
	match z[0]:
		"baeume":
			return "Fällt %d Bäume" % int(z[1])
		"holz":
			return "Liefert %d Holz ab" % int(z[1])
		"affen":
			return "Haut %d Affen K.O." % int(z[1])
		"geld":
			return "Verdient %s Geld" % main.fmt(float(z[1]))
		"special":
			return "Fällt einen Goldbaum oder Bossbaum"
		"zone":
			return "Öffnet Zone %d" % int(z[1])
		"baum":
			return "Fällt %d Bäume" % (int(z[1]) - int(z[2]))
		"eck":
			return "Findet einen geheimen Ort"
		"besuch":
			return "Besucht drei geheime Orte wieder"
		"zettel":
			return "Erfüllt zwei Wünsche vom Zettelbaum"
		"taverne":
			return "Bringt zwei Bestellungen in die Taverne"
		"lied":
			return "Spielt drei Lieder mit der Band"
		"tour":
			return "Fahrt mit dem Bandwagen in den Wald"
		"konzert":
			return "Gebt ein großes Konzert"
		"museum":
			return "Bringt zwei neue Stücke ins Museum"
	return "Holt zwei Erfolge oder Medaillen"


## Zeile für die Ziel-Karte: das erste, was noch fehlt
func kurz(knapp := false) -> String:
	var l := ziele()
	if l.is_empty() or main.unlocked_zone < 2:  # in den ersten Minuten hilft "Öffnet Zone 4" niemandem
		return ""
	var n := fertige()
	if n == l.size():
		return tr("Heute: alles geschafft!")
	if knapp:
		return tr("Heute (%d von %d)" % [n, l.size()])
	for z in l:
		if not geschafft(z):
			var stand := "" if z[0] == "zone" or fortschritt(z)[1] <= 1.0 else "  " + stand_text(z).replace(" ", "\u00a0")  # die Zahlen bleiben in einer Zeile
			return tr("Heute (%d von %d)" % [n, l.size()]) + ": " + ziel_text(z) + stand
	return ""


## Host, aus main.prog_event: etwas ist passiert. true = ein kleines Ziel ist weiter. Bezahlt wird im nächsten Takt
func zaehlen(art: String, menge: float) -> bool:
	if not KLEIN.has(art):
		return false
	for z in ziele():
		if z[0] == art and not geschafft(z):
			var h := daten("heute")
			h["n"] = h.get("n", {}).merged({art: minf(float(z[1]), wert(art) + menge)}, true)
			return true
	return false


func lohn(staemme := LOHN) -> float:
	return main.zone_value(main.unlocked_zone) * staemme * main.lohn_mult()


## Host: jedes geschaffte Ziel genau einmal. Was bezahlt ist, steht in heute.da und kommt mit dem Geld zusammen in den Spielstand
func _auszahlen() -> void:
	var h := daten("heute")
	var bezahlt: Array = h.get("da", [])
	var neu: Array = ziele().filter(func(z): return not z[0] in bezahlt and geschafft(z))
	if neu.is_empty():
		return
	for z in neu:
		bezahlt.append(z[0])
		main.money += lohn()
		main.notify.rpc("Ziel geschafft: %s (+%s Geld)" % [_satz(z), main.fmt(lohn())])
	h["da"] = bezahlt
	var satz := ""
	if bezahlt.size() >= FRUCHT_AB and not bool(h.get("frucht", false)):
		h["frucht"] = true
		for peer in main._all_peers():
			main._give(peer, "gold", 1)
		satz = "%d Ziele für heute geschafft! Jeder bekommt eine Goldene Frucht." % FRUCHT_AB
	if bezahlt.size() >= ziele().size() and not bool(h.get("fertig", false)):
		h["fertig"] = true
		main.money += lohn(LOHN_ALLE)
		satz = "ZIEL FÜR HEUTE GESCHAFFT! +%s Geld" % main.fmt(lohn(LOHN_ALLE))
		heute_fertig.rpc()
		fk.momente.merken("Ziel für heute geschafft", 1.0)
	else:
		main.play_fanfare.rpc()
	main._send_team(0, satz)


## Host: Spielstände vor Runde 209 hatten daneben eine zweite Liste (prog.quests). Fertiges wird bezahlt, der Rest zieht hierher um
func _alte_liste() -> void:
	var h := daten("heute")
	if h.has("ziele") and not h.has("da"):
		h["da"] = ziele().map(func(z): return z[0]) if bool(h.get("fertig", false)) else []
	if not main.prog.has("quests"):
		return
	var heutig: bool = str(main.prog.get("qday", "")) == main._today() and int(h.get("d", 0)) == tag_nr()
	var klein := []
	var alle := true
	for q in main.prog.quests:
		var gut: bool = float(q.have) >= float(q.goal)
		alle = alle and gut
		if gut and not bool(q.claimed):
			main.money += float(q.reward)
		if heutig and KLEIN.has(q.type):
			klein.append([q.type, float(q.goal), 0.0])
			h["n"] = h.get("n", {}).merged({q.type: float(q.have)}, true)
			if gut:
				h.da.append(q.type)
	if alle and main.prog.quests.any(func(q): return not bool(q.claimed)):  # die Goldene Frucht fürs letzte Abholen
		h["frucht"] = true
		for peer in main._all_peers():
			main._give(peer, "gold", 1)
	elif alle and not main.prog.quests.is_empty():
		h["frucht"] = true
	if heutig:
		h["ziele"] = klein + ziele()
	main.prog.erase("quests")
	main.prog.erase("qday")
	main._send_team(0, "")


func _host() -> void:
	_alte_liste()
	var h := daten("heute")
	for z in h.get("ziele", []):  # neue Runde: manches zählt wieder von vorn
		if not geschafft(z) and wert(z[0]) < float(z[2]):
			z[1] = float(z[1]) - float(z[2]) + wert(z[0])
			z[2] = wert(z[0])
	for id in da.keys():  # wer gegangen ist, hält die neuen Ziele um Mitternacht nicht auf
		if main._player(id) == null:
			da.erase(id)
	_besuche(h)
	_auszahlen()  # vor dem Tageswechsel, sonst ginge Lohn verloren
	if (main.tutor == null or main.tutor.fertig()) and int(h.get("d", 0)) != tag_nr() and (da.size() <= 1 or not h.has("ziele") or bool(h.get("fertig", false))):
		h["d"] = tag_nr()
		h["ziele"] = neue_ziele()
		h.merge({"besuch": [], "n": {}, "da": [], "frucht": false, "fertig": false}, true)
		main.sync_prog.rpc(main.prog)
	for p in main.players_node.get_children():
		var nm: String = p.player_name
		if nm == "" or nm == "Jemand" or not p.bekannt():
			continue
		if not da.has(p.peer_id) or not main.prog.da.has(nm):
			da[p.peer_id] = true
			_willkommen(p.peer_id, nm)
		main.prog.da[nm]["t"] = int(Time.get_unix_time_from_system())
		main.prog.da[nm]["e"] = zahlen(nm)


@rpc("authority", "call_local", "reliable")
func heute_fertig() -> void:
	if headless:
		return
	main.meld.gross("ZIEL FÜR HEUTE GESCHAFFT!", "Ihr habt alle Aufgaben erledigt. Um Mitternacht (echte Uhr) gibt es neue.", "Weiterspielen darfst du natürlich trotzdem.", Color(1, 0.84, 0.35), "f_pokal", "fanfare")
	if main.local_player:
		main._firework_launch(main.local_player.global_position + Vector3(2, 1, 2))


# ---------------------------------------------------------------- Was war zuletzt?

func zahlen(nm: String) -> Dictionary:
	var s: Dictionary = main.stats.get(nm, {})
	return {"b": int(s.get("baeume", 0)), "h": int(s.get("holz", 0)), "z": int(main.unlocked_zone), "l": int(main.prog.get("lvl", 0)) + 1, "m": fk.momente.liste().size(), "w": int(main.tool_level), "f": _andere(nm)}


## Bäume von allen anderen: beim nächsten Besuch sieht man, was sie allein geschafft haben
func _andere(nm: String) -> Dictionary:
	var d := {}
	for n in main.stats:
		if n != nm and not str(n).begins_with("_") and int(main.stats[n].get("baeume", 0)) > 0:
			d[n] = int(main.stats[n].baeume)
	return d


## Was die anderen seit e gefällt haben: [[Name, Bäume]], die Fleißigsten zuerst
func _ohne_dich(nm: String, e: Dictionary) -> Array:
	if not e.get("f") is Dictionary:   # Stand von früher
		return []
	var jetzt := _andere(nm)
	var l: Array = jetzt.keys().map(func(n): return [n, jetzt[n] - int(e.f.get(n, 0))]).filter(func(x): return x[1] > 0)
	l.sort_custom(func(x, y): return x[1] > y[1])
	return l


## Host: jemand ist da. War er schon einmal hier, bekommt er seinen Rückblick.
func _willkommen(peer: int, nm: String) -> void:
	var buch := daten("da")
	var alt: Dictionary = buch.get(nm, {})
	if not alt.is_empty():
		var weg := int(Time.get_unix_time_from_system()) - int(alt.get("t", 0))
		var ohne := _ohne_dich(nm, alt.get("e", {}))
		var anteil := clampi(int(ohne.reduce(func(s, x): return s + x[1], 0) / ANTEIL_JE), 0, ANTEIL_MAX)
		if weg > PAUSE_S:
			if anteil > 0:
				main._give(peer, "splitter", anteil)
			zuletzt.rpc_id(peer, _tag_gruss(weg).merged({"weg": weg, "a": alt.get("a", {}), "e": alt.get("e", {}), "jetzt": zahlen(nm), "ohne": ohne.slice(0, 3), "anteil": anteil, "punkte": main.pstat_free(peer), "neu": NOCHNIE.wahl(main) if weg >= NEUES_S else []}))
	buch[nm] = {"t": int(Time.get_unix_time_from_system()), "a": zahlen(nm), "e": zahlen(nm)}


## Host, Update 213: nach einem Tag Pause kommen die Helfer und der Tages-Bonus mit ins Fenster (das Geld ist genau der Bonus von heute, nichts dazu)
func _tag_gruss(weg: int) -> Dictionary:
	var g: Dictionary = main.prog.get("tagesgabe", {})
	if weg < TAG_AB_S or str(g.get("tag", "")) != main._today() or not main.ITEMS.has(str(g.get("ding", ""))):
		return {}
	var l: Array = main.prog.get("hw", []).map(func(h): return [str(h.n), int(h.get("k", 0))])
	l.shuffle()
	return {"helfer": l.slice(0, 3), "geld": float(g.get("geld", 0.0)), "ding": g.ding, "n": int(g.n), "serie": int(main.prog.get("streak", 1))}


## Host: kommt gleich so ein Fenster? Dann braucht der Tages-Bonus keine eigene Meldung
func empfang() -> bool:
	if not da.is_empty() or not main.tutor.fertig() or main.local_player == null:
		return false
	var alt: Dictionary = daten("da").get(main.local_player.player_name, {})
	return not alt.is_empty() and int(Time.get_unix_time_from_system()) - int(alt.get("t", 0)) >= TAG_AB_S


@rpc("authority", "call_local", "reliable")
func zuletzt(d: Dictionary) -> void:
	gruss = d
	mehr = false
	ausgepackt = false
	if headless or not (OS.get_cmdline_user_args().is_empty() or main.mobile):
		return
	while main.menues and is_instance_valid(main.menues.lade_ebene):
		await get_tree().process_frame
	await get_tree().create_timer(1.2).timeout
	if main.overlay_kind == "" and not main.film.an and not main.anfang.aktiv() and main.tutor.fertig():
		main.open_overlay("fk_Rueckkehr")


func dauer_text(s: int) -> String:
	if s < 7200:
		return tr("1 Minute") if s < 120 else tr("%d Minuten" % (s / 60))
	if s < 2 * 86400:
		return tr("%d Stunden" % (s / 3600))
	return tr("%d Tage" % (s / 86400))


func fill() -> void:
	kopf("DA BIST DU JA WIEDER!", "Kurz das Wichtigste, dann geht es los.")
	var ob: Control = main.overlay_body
	var g: Node = main.guistil
	var weg := int(gruss.get("weg", 0))
	var a: Dictionary = gruss.get("a", {})
	var e: Dictionary = gruss.get("e", {})
	var j: Dictionary = gruss.get("jetzt", {})
	var t := []
	var b := int(e.get("b", 0)) - int(a.get("b", 0))
	if b > 0:
		t.append(tr("Letztes Mal hast du %d Bäume gefällt." % b))
	if int(e.get("z", 0)) > int(a.get("z", 0)):
		t.append(tr("Ihr habt Zone %d geöffnet." % int(e.z)))
	if int(e.get("l", 0)) > int(a.get("l", 0)):
		t.append(tr("Euer Level stieg auf %d." % int(e.l)))
	if t.is_empty():
		t.append(tr("Letztes Mal hast du dich nur ein bisschen umgeschaut."))
	_empfang_kachel(ob, tr("Du warst %s weg.") % dauer_text(weg), t[0] if not mehr else "\n".join(t))
	_ohne_kachel(ob, e, j)
	var z: Dictionary = main.hud2.quests.naechstes()
	g.kachel(ob, z.icon, g.GOLD, tr("Als Nächstes:") + " " + tr(z.titel), tr(z.text), [["Los geht's!", true, _los]], "card", -1, true)
	if not mehr:
		g.knopf(ob, "Mehr anschauen", true, func():
			mehr = true
			main._fill_overlay())
		return
	_nochnie(ob)
	var mom: Array = fk.momente.liste().filter(func(m): return fk.momente.bild(int(m.id)) != null)
	if not mom.is_empty():
		g.leiste(ob, "Eure letzten Momente")
		var r: GridContainer = g.raster(ob, 3)
		for m in mom.slice(-3):
			fk.momente._bild(g.blatt(r), m, Vector2(230, 130))
	if weg >= LANG_S:
		g.leiste(ob, "Lumi sagt: Das Wichtigste noch einmal")
		var r: GridContainer = g.raster(ob)
		for l in LUMI:
			g.kachel(r, l[0], g.GOLD, l[1], l[2], [])
	heute_kachel(ob)


## Update 214: das haben die anderen allein geschafft, und das hast du davon
func _ohne_kachel(ob: Control, e: Dictionary, j: Dictionary) -> void:
	var l: Array = gruss.get("ohne", [])
	if l.is_empty():
		return
	var g: Node = main.guistil
	var t: Array = l.map(func(x): return tr("%s hat %d Bäume gefällt.") % [g.roh(str(x[0])), int(x[1])])
	if int(j.get("z", 0)) > int(e.get("z", 0)):
		t.append(tr("Zone %d ist jetzt offen, auch für dich.") % int(j.z))
	if int(j.get("w", 0)) > int(e.get("w", 0)):
		t.append(tr("Alle hacken jetzt mit besserem Werkzeug: %s.") % tr(main.TOOL_TIERS[main.tool_tier()].name))
	if int(j.get("l", 0)) > int(e.get("l", 0)) and int(gruss.get("punkte", 0)) > 0:
		t.append(tr("Euer Level ist %d. Punkte zum Verteilen: %d.") % [int(j.l), int(gruss.punkte)])
	if int(gruss.get("anteil", 0)) > 0:
		t.append(tr("Dein Anteil: %d Axtsplitter für die Schmiede.") % int(gruss.anteil))
	g.kachel(ob, "st_gbaum", g.GOLD, "Das ist ohne dich passiert", "\n".join(t), [], "card_max", -1, true)


func _los() -> void:
	main.open_overlay("")
	fk.campstreit.feiern("Da bist du ja wieder, %s!")


## Update 213: ein kleines Bild mit bis zu drei Helfern und ihrem Paket, darunter, was sie angestellt haben
func _empfang_kachel(ob: Control, titel: String, text: String) -> void:
	var g: Node = main.guistil
	if not gruss.has("ding"):
		g.kachel(ob, "x_lichtung", g.GOLD, titel, text, [], "card_max")
		return
	var v: VBoxContainer = g.blatt(ob, "card_max")
	var hf: Array = gruss.helfer
	var buehne: Array = [] if headless else _bild(v, hf)
	var l: Label = g._label(v, titel + " " + text, 19, g.INK, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not hf.is_empty():
		g.absatz(v, "\n".join(hf.map(func(h): return tr(fk.marotten.ALLEIN.get(h[0], "%s hat das Feuer gehütet.")) % g.roh(h[0]))))
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(r)
	var inhalt_ := tr("%s Geld und %d x %s für dich. Das ist Tag %d am Stück!") % [main.fmt(float(gruss.geld)), int(gruss.n), tr(main.ITEMS[gruss.ding].name), int(gruss.serie)]
	if ausgepackt:
		_auf_text(v, inhalt_)
		return
	var b: Button
	b = g.knopf(r, "Das Paket auspacken", true, func():
		if ausgepackt:
			return
		ausgepackt = true
		b.visible = false
		_auf_text(v, inhalt_)
		if not buehne.is_empty():
			_auspacken(buehne))


func _auf_text(v: Control, s: String) -> void:
	var l: Label = main.guistil._label(v, s, 21, main.guistil.INK, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Kleine Bühne im Fenster: Helfer mit ihrer Marotte winken hinter dem Paket. Gibt [Paket-Deckel, Ding, Helfer] zurück
func _bild(v: VBoxContainer, hf: Array) -> Array:
	var c := SubViewportContainer.new()
	c.stretch = true
	c.custom_minimum_size = Vector2(0, 160)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(c)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	c.add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 19.0
	cam.position = Vector3(0, 1.35, -7.2)
	cam.rotation = Vector3(-0.035, PI, 0)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.75
	cam.environment = env
	vp.add_child(cam)
	var li := DirectionalLight3D.new()
	li.rotation = Vector3(-0.7, PI + 0.5, 0)
	vp.add_child(li)
	var figs := []
	for i in hf.size():
		var n: Node3D = main._make_helper(clampi(int(hf[i][1]), 0, main.HELPERS.size() - 1))
		vp.add_child(n)
		n.position = Vector3([-1.6, 1.6, -3.2][i], 0, 0.6)
		var m: Node3D = fk.marotten.dran(n, hf[i][0])
		if m and m.top_level:  # die Ente sitzt hier daneben
			m.top_level = false
			m.position = Vector3(0.8, 0, -0.2)
		var tw := n.create_tween().set_loops()
		tw.tween_property(n, "position:y", 0.12, 0.22 + i * 0.03).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "position:y", 0.0, 0.2).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.5 + i * 0.2)
		figs.append(n)
	var p := Node3D.new()
	vp.add_child(p)
	p.rotation.y = 0.3
	p.scale = Vector3.ONE * 1.5
	fk.teil(p, "freunde", "Paket", Vector3.ZERO)
	var deckel: MeshInstance3D = fk.teil(p, "freunde", "PaketDeckel", Vector3(0, 0.42, 0))
	var ding := MeshInstance3D.new()
	p.add_child(ding)
	main.item_modell(ding, gruss.ding, 0.5)
	ding.position.y = 0.05
	ding.visible = ausgepackt
	if ausgepackt:
		deckel.visible = false
		ding.position.y = 0.55
	return [deckel, ding, p]


func _auspacken(b: Array) -> void:
	var deckel: Node3D = b[0]
	var ding: Node3D = b[1]
	main.play_sfx("klingel", main.local_player.global_position, -6.0)
	var tw := deckel.create_tween()
	for i in 4:  # erst ruckelt es
		tw.tween_property(b[2], "rotation:z", 0.09 * (1 if i % 2 == 0 else -1), 0.07)
	tw.tween_property(b[2], "rotation:z", 0.0, 0.05)
	tw.tween_callback(func(): ding.visible = true)
	tw.set_parallel()
	tw.tween_property(deckel, "position", Vector3(1.5, 1.3, 0.4), 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(deckel, "rotation:z", -5.0, 0.7)
	tw.tween_property(ding, "position:y", 0.62, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ding, "rotation:y", TAU * 2.0, 2.2).set_ease(Tween.EASE_OUT)


## Drei Dinge, die es schon gibt und die diese Welt noch nie gemacht hat
func _nochnie(ob: Control) -> void:
	var keys: Array = gruss.get("neu", [])
	if keys.is_empty():
		return
	var g: Node = main.guistil
	g.leiste(ob, "Das habt ihr noch nie ausprobiert")
	var r: GridContainer = g.raster(ob, 3)
	for e in NOCHNIE.alle(main).filter(func(x): return x[0] in keys):
		var ort: Vector3 = e[6]
		g.kachel(r, e[1], g.GOLD, e[2], e[3], [["Zeig mir den Weg", true, func():
			main.open_overlay("")
			fk.wegvogel.zeig(ort)]] if ort != Vector3.INF else [])


## Was die Ziele bringen. Im Fenster Ziele steht der Satz oben unter dem Titel (main.gd _fill_overlay), sonst unter den Kacheln
func lohn_satz() -> String:
	return tr("Jedes Ziel bringt %s Geld, drei eine Goldene Frucht, alle noch %s Geld." % [main.fmt(lohn()), main.fmt(lohn(LOHN_ALLE))])


func heute_kachel(ob: Control, satz := true) -> void:
	var g: Node = main.guistil
	if ziele().is_empty():
		g.leiste(ob, "Ziel für heute")
		g.kachel(ob, "fee", g.GOLD, "Erst zeigt euch Lumi alles", "Danach steht hier jeden Tag ein neues Ziel.", [])
		return
	g.leiste(ob, tr("Ziel für heute") + "  ·  " + tr("%d von %d geschafft" % [fertige(), ziele().size()]))
	var r: GridContainer = g.raster(ob)
	for z in ziele():
		var gut := geschafft(z)
		var k: PanelContainer = g.kachel(r, BILD.get(z[0], "f_pokal"), g.GOLD, ("✓ " if gut else "") + ziel_text(z), "", [], "card_max" if gut else "card")
		g.balken(g.spalte(k), fortschritt(z)[0], fortschritt(z)[1], stand_text(z))
	if satz:
		g.hinweis(ob, lohn_satz())


# ---------------------------------------------------------------- 100 Prozent

const NUR_ZU_ZWEIT := ["rempler", "schenker"]  # aus lustig.LISTE

## Die einzige Zählung für 100 Prozent (Buch [J], Ur-Altar, verrückter Modus in runde.gd): fürs ganze Team, beim Host und beim Gast gleich.
## [Bild, Name, geschafft, alle, wo es das gibt]
func alles() -> Array:
	var p: Dictionary = main.prog
	var m = main
	var mega: bool = not p.get("denkmal", []).is_empty()  # einmal geschafft gilt auch in der neuen Runde
	var mit: bool = "team" in p.get("erf", [])  # war je ein Mitspieler da? Wer immer allein spielt, soll 100 % auch schaffen
	var insel_n: int = m.draussen.insel.ort.ZIELE.size()
	return [["t_zone", "Zonen", m.MAX_ZONE if mega else int(m.unlocked_zone), m.MAX_ZONE, "Fällt die Wächter und öffnet die Hecken."],
		["st_gbaum", "Mega-Baum", int(mega), 1, "Er steht ganz am Ende vom Waldweg."],
		["w_pinguin", "Winterinsel", mini(int(m.draussen.insel.st("ziel")), insel_n), insel_n, "Baut nach dem Mega-Baum ein Schiff und fahrt hin."],
		["f_buch", "Kapitel", fk.kapitel.fertig(), 5, "Nach jeder fünften Zone endet ein Kapitel."],
		["f_pokal", "Erfolge", p.get("erf", []).size(), m.ERFOLGE.size() - int(not mit), "Sie stehen als Pokale im Regal bei der Rangliste."],
		["f_stern", "Quatschmedaillen", p.get("lustig", []).size(), fk.lustig.LISTE.filter(func(e): return mit or not e[0] in NUR_ZU_ZWEIT or fk.lustig.hat(e[0])).size(), "Macht lauter unvernünftige Sachen."],
		["pc_buecher" if main.icon_tex("pc_buecher") else "f_buch", "Sammelbuch", p.get("book", {}).size(), m.book_entries().size(), "Alles, was ihr zum ersten Mal findet, kommt hinein."],
		["tool8", "Äxte", m.aexte.owned().size(), m.aexte.SAMMEL.size(), "Sammelt sie und hängt sie an die Wand."],
		["x_lichtung", "Geheime Lichtungen", p.get("licht", []).size(), m.MAX_ZONE - 1, "In jeder Zone liegt eine versteckt."],
		["item_seite", "Tagebuchseiten", p.get("buch", []).size(), m.TAGEBUCH.size(), "Sie fallen manchmal aus einem Baum."],
		["item_fossil", "Museum", fk.museum.gesamt(), _museum_alle(), "Bringt eure Funde zum Kurator."],
		["opa", "Abzeichen von Opa", m.geschichten.BADGES.filter(func(b): return ([m.my_name] + m.stats.keys()).any(func(n): return m.geschichten.badge_has(b[0], str(n)))).size(), m.geschichten.BADGES.size(), "Opa sitzt am Lagerfeuer und hat immer Arbeit."],
		["st_trophaeen", "Bossbäume", range(m.BOSSES.size()).filter(func(i): return i in m.trophies).size(), m.BOSSES.size(), "Jeder Bossbaum gibt eine Trophäe."]] + neue()


## Update 198: was es sonst noch zu entdecken gibt. Zeilen gehören hier unten hin, die Liste oben ist der alte Stand (_festhalten)
func neue() -> Array:
	var p: Dictionary = main.prog
	var bl := 0  # das Blätter-Album hat jeder für sich, fürs Team zählt das vollste
	for n in p.get("blatt", {}):
		bl = maxi(bl, fk.natur.blaetter.zahl(n))
	var ecken_n: int = main.draussen.ecken.plaetze().size()
	return [["x_lichtung", "Geheime Orte", mini(ecken_n, maxi(main.draussen.ecken.zahl_gefunden(), int(p.get("eck", {}).get("best", 0)))), ecken_n, "Halt am Waldweg die Augen offen oder schau durch ein Fernrohr."],
		["f_sprechen", "Geschichten der Leute aus den Zonen", range(1, main.MAX_ZONE + 1).filter(func(z): return fk.zonenleute.fertig(z)).size(), main.MAX_ZONE, "In jeder Zone braucht jemand Hilfe."],
		["mu_banjo", "Lieder aus dem Wald", p.get("lieder", []).size(), main.MAX_ZONE, "In jeder Zone macht jemand Musik."],
		["mu_trommel", "Band", fk.bandbuch.geschafft()[0], fk.bandbuch.geschafft()[1], "Spielt jedes Lied mit mindestens drei Sternen. Im Bandbuch neben der Bühne steht, was fehlt."],
		["wu_25", "Wunderbäume", fk.wunder.anzahl(), fk.wunder.WUNDER.size(), "Sie erwachen im Wundergarten."],
		["eck_tiere", "Tierbuch", p.get("tierbuch", {}).size(), fk.tierbuch.ARTEN.size(), "Macht von jedem Tier ein Foto."],
		["ur_blatt", "Blätteralbum", bl, fk.natur.blaetter.alle(), "Beim Fällen segelt manchmal ein Blatt herunter."],
		["sf_opa", "Fische vom Bibersee", p.get("seefische", {}).get("r", {}).size(), fk.seefische.ARTEN.size(), "Jeder Fisch kommt zu einer anderen Zeit."],
		["ht_foto", "Opas Fotos", p.get("wn", {}).get("fotos", {}).get("f", {}).size(), main.draussen.neu.teile.fotos.FOTOS.size(), "Findet die Stelle auf dem alten Bild."],
		["ww_sumo", "Bronze an den Spielgeräten", fk.spassrekorde.DINGE.keys().filter(func(wo): return wo != "burg" and fk.spassrekorde.stufe(wo) > 0).size(), fk.spassrekorde.DINGE.size() - 1, "Neben jedem großen Ding hängt eine Rekordtafel."]]


func _museum_alle() -> int:
	var n := 0
	for sm in fk.museum.SAMMLUNGEN:
		n += fk.museum.SAMMLUNGEN[sm].stuecke.size()
	return n


## Wer die 100 Prozent einmal hatte, behält sie: Neues zum Entdecken nimmt niemandem etwas weg (prog.hundert, der Host merkt es sich)
func prozent() -> float:
	return 100.0 if int(main.prog.get("hundert", 0)) == 1 else _schnitt(alles())


static func _schnitt(l: Array) -> float:
	var s := 0.0
	for e in l:
		s += clampf(float(e[2]) / maxf(1.0, float(e[3])), 0.0, 1.0)
	return 100.0 * s / l.size()


## Host: alte Spielstände zählen beim ersten Laden noch einmal nach der alten Liste, der verrückte Modus gab es auch nur mit 100 Prozent
func _festhalten() -> void:
	if int(main.prog.get("hundert", 0)) == 1:
		return
	var l := alles()
	if not main.prog.has("hundert"):
		l = l.slice(0, l.size() - neue().size())
	main.prog["hundert"] = int(_schnitt(l) > 99.99 or main.draussen.insel.runde.wild())


func inhalt(ob: Control) -> void:
	var g: Node = main.guistil
	var pz := prozent()
	var k: PanelContainer = g.kachel(ob, "f_pokal", g.GOLD, tr("%d Prozent geschafft" % int(pz)), "Ganz unten steht, was euch noch am meisten fehlt." if pz < 100.0 else "Unglaublich. Es gibt nichts mehr zu tun. Außer Bäume fällen!", [], "card_max")
	g.balken(g.spalte(k), pz, 100.0, "%d %%" % int(pz))
	var l := alles()
	l.sort_custom(func(a, b): return float(a[2]) / a[3] > float(b[2]) / b[3])
	var r: GridContainer = g.raster(ob)
	for e in l:
		var voll: bool = int(e[2]) >= int(e[3])
		var c: PanelContainer = g.kachel(r, e[0], g.GOLD, ("✓ " if voll else "") + tr(e[1]), e[4], [], "card_max" if voll else "card")
		g.balken(g.spalte(c), mini(e[2], e[3]), e[3], "%d / %d" % [mini(e[2], e[3]), e[3]])


## Zeile fürs Ladebild (menues.ladebild): "Tag 14, 326 Bäume, 3 Mützen geklaut"
func lade_zeile() -> String:
	var hut := 0
	for n in main.stats:
		hut += int(main.stats[n].get("hutklau", 0))
	var b := _baeume()
	if b <= 0:
		return ""
	return tr("Tag %d, %d Bäume" % [int(main.draussen.klima.tage()) + 1, b]) + (", " + tr("%d Mützen geklaut" % hut) if hut > 0 else "")


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or not host():
		return
	acc += delta
	zahl_t += delta
	if zahl_t >= 1.0:
		zahl_t = 0.0
		_auszahlen()
	if acc < TAKT:
		return
	acc = 0.0
	daten("da")
	fest_nr += 1
	if fest_nr % 12 == 1:  # Runde 217: zählt das ganze Spiel durch und hielt ein Handy alle fünf Sekunden an, einmal in der Minute genügt
		_festhalten()
	_host()


func selbsttest() -> Array:
	var f := []
	var hundert: Variant = main.prog.get("hundert")  # Update 198: alte 100 Prozent bleiben, auch wenn die Liste wächst
	main.prog["hundert"] = 1
	if prozent() < 100.0 or neue().any(func(e): return int(e[3]) < 5):
		f.append("rueckkehr 100 Prozent %s" % [neue()])
	main.prog["hundert"] = 0
	_festhalten()
	if int(main.prog.hundert) != 0 or prozent() >= 100.0:
		f.append("rueckkehr 100 Prozent zu früh")
	main.prog.erase("hundert")
	if hundert != null:
		main.prog["hundert"] = hundert
	var alt := [main.prog.get("heute", {}).duplicate(true), main.prog.get("da", {}).duplicate(true), main.unlocked_zone, main.stats.duplicate(true), main.money, fk.momente.liste().duplicate(true)]
	main.unlocked_zone = 6
	main.stats = {"Testhilde": {"baeume": 40}}
	main.prog["heute"] = {}
	var arten := {}
	for i in 12:  # zwölf Tage: immer drei verschiedene, nie nur dieselben
		var war_ := ziele().map(func(z): return z[0])
		main.prog["heute"] = {"ziele": neue_ziele()}
		var jetzt := ziele().map(func(z): return z[0])
		if jetzt.size() != 3 + mini(3, bunte().size() + 1) or jetzt.size() != jetzt.reduce(func(s, a): return s if a in s else s + [a], []).size() or ziele().any(func(z): return geschafft(z) and z[0] != "besuch") or ziele().any(func(z): return z[0] != "neu" and ziel_text(z) == tr("Holt zwei Erfolge oder Medaillen")):
			f.append("heute %s nach %s" % [ziele(), war_])
		for a in jetzt:
			arten[a] = true
	if arten.size() < 4 + mini(5, bunte().size() + 1):  # in der Probe gibt es "baeume" nie (Zone steht)
		f.append("heute immer dasselbe %s" % [arten.keys()])
	main.prog["heute"] = {"d": tag_nr(), "ziele": [["eck", 9999, 9998]], "fertig": false}
	_host()
	if int(ziele()[0][1]) != wert("eck") + 1:
		f.append("heute nach neuer Runde %s" % [ziele()])
	main.prog["heute"] = {"d": tag_nr(), "ziele": [["zone", 8, 6], ["baum", 140, 40], ["neu", wert("neu") + 2, wert("neu")]], "fertig": false}
	var l := ziele()
	if l.any(func(z): return geschafft(z)) or kurz() == "":
		f.append("heute %s" % [l])
	for z in l:
		if z[0] == "zone":
			main.unlocked_zone = int(z[1])
		elif z[0] == "baum":
			main.stats.Testhilde.baeume = int(z[1])
	main.prog["erf"] = main.prog.get("erf", []) + ["x1", "x2"]
	if not ziele().all(func(z): return geschafft(z)):
		f.append("heute nicht geschafft %s" % [ziele()])
	_host()
	if not bool(main.prog.heute.get("fertig", false)):
		f.append("heute ohne Feier")
	main.prog.erf = main.prog.erf.filter(func(x): return not x in ["x1", "x2"])
	f.append_array(_lohn_test())
	main.prog["da"] = {"Testhilde": {"t": int(Time.get_unix_time_from_system()) - 3 * 86400, "a": {"b": 1}, "e": {"b": 40}}}
	gruss = {}
	_willkommen(1, "Testhilde")
	if int(gruss.get("weg", 0)) < 3 * 86400 or dauer_text(int(gruss.weg)) != tr("%d Tage" % 3) or int(main.prog.da.Testhilde.a.b) != main.stats.Testhilde.baeume:
		f.append("zurueck %s" % [gruss])
	f.append_array(_nochnie_test())
	var tg: Dictionary = main.prog.get("tagesgabe", {})
	main.prog["tagesgabe"] = {"tag": main._today(), "ding": "kokos", "n": 1, "wer": [], "geld": 55.0}
	var tg1 := _tag_gruss(TAG_AB_S + 1)
	if tg1.get("geld", 0.0) != 55.0 or tg1.get("ding", "") != "kokos" or not _tag_gruss(3600).is_empty():
		f.append("rueckkehr tag %s" % tg1)
	main.prog["tagesgabe"] = tg
	if tg.is_empty():
		main.prog.erase("tagesgabe")
	var pz := prozent()
	for e in alles():
		if main.icon_tex(e[0]) == null:
			f.append("rueckkehr Bild fehlt %s" % e[0])
	if pz < 0.0 or pz > 100.0 or is_nan(pz) or alles().any(func(e): return int(e[3]) <= 0):
		f.append("prozent %.1f" % pz)
	var war := [main.prog.get("erf", []), main.prog.get("lustig", [])]
	var voll := func(name: String) -> bool:
		var e: Array = alles().filter(func(x): return x[1] == name)[0]
		return int(e[2]) == int(e[3])
	main.prog["erf"] = main.ERFOLGE.map(func(e): return e[0]).filter(func(x): return x != "team")
	main.prog["lustig"] = fk.lustig.LISTE.map(func(e): return e[0]).filter(func(x): return not x in NUR_ZU_ZWEIT)
	if not voll.call("Erfolge") or not voll.call("Quatschmedaillen"):
		f.append("100 Prozent: allein nicht zu schaffen")
	main.prog.erf.append("team")
	if not voll.call("Erfolge") or voll.call("Quatschmedaillen"):
		f.append("100 Prozent: mit Mitspieler zählen die Medaillen zu zweit nicht")
	main.prog["erf"] = war[0]
	main.prog["lustig"] = war[1]
	main.prog["heute"] = alt[0]
	main.prog["da"] = alt[1]
	main.unlocked_zone = alt[2]
	main.stats = alt[3]
	main.money = alt[4]
	main.prog["momente"] = alt[5]
	return f


## Runde 209: jedes Ziel zahlt sofort und nur einmal, auch nach Speichern und Laden, am nächsten Tag und mit der zweiten Liste von früher
func _lohn_test() -> Array:
	var f := []
	for a in BILD:
		if main.icon_tex(BILD[a]) == null:
			f.append("heute Bild %s" % a)
	var laden := func() -> void: main.prog["heute"] = JSON.parse_string(JSON.stringify(main.prog.heute))
	var obst := func() -> int: return int(main.inv.get(1, {}).get("gold", 0))
	var frucht: int = obst.call()
	main.prog["heute"] = {"d": tag_nr(), "ziele": [["holz", 100, 0], ["affen", 5, 0], ["special", 1, 0], ["zone", main.unlocked_zone + 2, main.unlocked_zone]]}
	main.prog_event("holz", 60.0)
	main.money = 0.0  # für das Holz zahlt auch die Zunft
	_auszahlen()
	if main.money != 0.0 or stand_text(ziele()[0]) != "60 / 100":
		f.append("heute zu früh bezahlt %s" % stand_text(ziele()[0]))
	main.prog.heute.n["holz"] = 100.0
	_auszahlen()
	laden.call()
	_auszahlen()
	_host()
	if not is_equal_approx(main.money, lohn()):
		f.append("heute Lohn %.2f statt %.2f" % [main.money, lohn()])
	main.prog.heute.n.merge({"affen": 5.0, "special": 1.0})
	_auszahlen()
	laden.call()
	_auszahlen()
	if not is_equal_approx(main.money, lohn() * 3.0) or obst.call() != frucht + 1 or bool(main.prog.heute.get("fertig", false)):
		f.append("heute nach drei Zielen %.2f, Früchte %d" % [main.money / lohn(), obst.call() - frucht])
	main.unlocked_zone += 2
	main.prog.heute["d"] = 1  # gestern: erst der Lohn, dann die neue Liste
	main.money = 0.0
	_host()
	if not is_equal_approx(main.money, lohn(LOHN + LOHN_ALLE)) or (main.tutor.fertig() and int(main.prog.heute.d) != tag_nr()):
		f.append("heute Tageswechsel %.2f %s" % [main.money / lohn(), main.prog.heute])
	main.unlocked_zone -= 2
	# Spielstand von früher: zwei Listen, eins fertig und nicht abgeholt
	main.money = 0.0
	main.prog["heute"] = {"d": tag_nr(), "ziele": [["zone", 24, 6]], "fertig": false}
	main.prog["qday"] = main._today()
	main.prog["quests"] = [{"type": "holz", "goal": 9.0, "have": 9.0, "claimed": false, "reward": 70.0}, {"type": "affen", "goal": 9.0, "have": 4.0, "claimed": false, "reward": 70.0}, {"type": "special", "goal": 1.0, "have": 1.0, "claimed": true, "reward": 70.0}]
	_host()
	_host()
	if main.money != 70.0 or ziele().size() != 4 or fertige() != 2 or wert("affen") != 4.0 or main.prog.has("quests"):
		f.append("heute alter Stand %.1f %s" % [main.money, main.prog.heute])
	return f


## Nach langer Pause höchstens drei Dinge, nur Erreichbares, nie schon Gemachtes. Kurze Pause: keine
func _nochnie_test() -> Array:
	var f := []
	var alt := [main.prog, main.unlocked_zone]
	main.prog = main.prog.duplicate(true)
	for z in [1, 3, 25]:
		main.unlocked_zone = z
		for k in ["bandheld", "bandlieder", "stammplatz", "lieder", "axtwurf", "klangholz"]:
			main.prog.erase(k)
		var l: Array = NOCHNIE.alle(main)
		var w: Array = NOCHNIE.wahl(main)
		if w.size() != NOCHNIE.ZAHL or l.any(func(e): return e[0] in w and (not e[4] or e[5])):
			f.append("nochnie Zone %d: %s" % [z, w])
		if z == 1 and l.any(func(e): return e[4] and e[0] in ["axtwurf", "bilder"]):
			f.append("nochnie zeigt in Zone 1 schon Zone 2")
		for e in l:
			if main.icon_tex(e[1]) == null:
				f.append("nochnie ohne Bild: %s" % e[1])
	main.prog["bandlieder"] = 1
	main.prog["lieder"] = [1]
	if NOCHNIE.alle(main).any(func(e): return e[0] in ["band", "lieder"] and not e[5]):
		f.append("nochnie zeigt Gemachtes")
	main.prog["da"] = {"Testhilde": {"t": int(Time.get_unix_time_from_system()) - 3600}}
	_willkommen(1, "Testhilde")
	if gruss.neu != []:
		f.append("nochnie nach einer Stunde")
	main.prog = alt[0]
	main.unlocked_zone = alt[1]
	return f


func posen() -> void:
	main.shot_posen.append(["ziel_nochnie", func():
		mehr = true
		gruss = {"weg": 9 * 3600, "a": {"b": 100, "z": 5, "l": 9}, "e": {"b": 312, "z": 6, "l": 11}, "jetzt": {"b": 312, "z": 6}, "neu": NOCHNIE.wahl(main)}
		main.open_overlay("fk_Rueckkehr")])
	for auf_ in 2:
		main.shot_posen.append(["ziel_tag_%d" % auf_, func():
			gruss = {"weg": 26 * 3600, "a": {"b": 100, "z": 5, "l": 9}, "e": {"b": 312, "z": 6, "l": 11}, "jetzt": {"b": 312, "z": 6}, "helfer": [["Gustav", 0], ["Ede", 2], ["Frieda", 1]], "geld": 1250.0, "ding": "melone", "n": 1, "serie": 3}
			mehr = false
			ausgepackt = auf_ == 1
			main.open_overlay("fk_Rueckkehr")])
	main.shot_posen.append(["ziel_zurueck", func():
		mehr = true
		gruss = {"weg": 20 * 86400, "a": {"b": 100, "z": 5, "l": 9}, "e": {"b": 312, "z": 6, "l": 11}, "jetzt": {"b": 312, "z": 6}}
		main.prog["heute"] = {"d": tag_nr(), "ziele": neue_ziele(), "fertig": false}
		main.open_overlay("fk_Rueckkehr")])
	for i in 5:
		main.shot_posen.append(["buch_%d" % i, func():
			main.tb_tab = i
			main.open_overlay("tagebuch")])
