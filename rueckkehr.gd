extends "res://zielmodul.gd"
## Update 162 Ziel für heute, "Was war zuletzt?" und die Übersicht in Prozent.
## - Ziel für heute: drei Aufgaben, zusammen etwa zwei Stunden. Eine große (Zone oder Bäume) und zwei bunte, möglichst andere als gestern. Neue gibt es am nächsten echten Tag. Steht klein auf der Ziel-Karte (zielkarte.gd).
## - Was war zuletzt?: wer nach mehr als einer halben Stunde wiederkommt, sieht seine letzten Taten, die letzten Bilder und das nächste Ziel.
##   Nach zwei Wochen erklärt Lumi das Wichtigste noch einmal.
## - 100 Prozent: alles, was man sammeln und schaffen kann, mit Balken. Fenster: Buch [J].
## Daten: main.prog.heute {d: Tag, ziele: [[art, soll, von]], fertig: bool, besuch: [geheime Orte von heute]}, main.prog.da {Name: {t: Zeit, a: Zahlen beim Kommen, e: Zahlen beim Gehen}}

const PAUSE_S := 1800
const LANG_S := 14 * 86400
const NEUES_S := 3 * 3600         # Runde 209: ab so viel Pause drei Dinge zum Ausprobieren (nochnie.gd)
const NOCHNIE := preload("res://nochnie.gd")
const TAKT := 5.0
const LUMI := [["tool0", "Bäume", "Halte beim Hacken den Takt. Leuchtet eine Stelle, ziel genau dorthin."],
	["st_muehle", "Holz", "Ist der Rucksack voll, bring das Holz zu einem grünen Kreis im Camp."],
	["st_schmiede", "Axt", "In der Schmiede wird deine Axt besser. Das hilft am meisten."],
	["t_zone", "Neue Zone", "Fällt Bäume, bis euer Level reicht. Fällt dann den Wächter und öffnet die Hecke."],
	["f_buch", "Verirrt?", "Die Karte oben rechts zeigt dir immer genau ein Ziel. Die Pfeile am Boden führen hin."]]

var acc := 0.0
var da := {}              # Host: peer -> true (schon begrüßt)
var gruss := {}           # was der Host über mich erzählt
var probe := false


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


func wert(art: String) -> int:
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
		if e.stand_von(i) == 2:
			bekannt += 1
		elif i / e.JE_ZONE < main.unlocked_zone:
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


## Drei Aufgaben für etwa zwei Stunden: am Anfang gehen Zonen schneller, später sind es zwei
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
		var von := 0 if a == "besuch" else wert(a)
		out.append([a, von + int(da_[a]), von])
	return out


## Host: wer an einem schon bekannten geheimen Ort steht, hat ihn heute besucht
func _besuche(h: Dictionary) -> void:
	if not ziele().any(func(z): return z[0] == "besuch" and not geschafft(z)):
		return
	var e: Node = main.draussen.ecken
	var b: Array = h.get("besuch", [])
	for p in main.players_node.get_children():
		for i in e.plaetze().size():
			if e.stand_von(i) == 2 and not i in b.map(func(x): return int(x)) and main._flat(p.global_position).distance_to(main._flat(e.ort(i).p)) < e.R + 2.0:
				b.append(i)
				h["besuch"] = b
				main.sync_prog.rpc(main.prog)


func ziele() -> Array:
	return main.prog.get("heute", {}).get("ziele", [])


func geschafft(z: Array) -> bool:
	return wert(z[0]) >= int(z[1])


func ziel_text(z: Array) -> String:
	match z[0]:
		"zone":
			return tr("Öffnet Zone %d" % int(z[1]))
		"baum":
			return tr("Fällt %d Bäume" % (int(z[1]) - int(z[2])))
		"eck":
			return tr("Findet einen geheimen Ort")
		"besuch":
			return tr("Besucht drei geheime Orte wieder")
		"zettel":
			return tr("Erfüllt zwei Wünsche vom Zettelbaum")
		"taverne":
			return tr("Bringt zwei Bestellungen in die Taverne")
		"lied":
			return tr("Spielt drei Lieder mit der Band")
		"tour":
			return tr("Fahrt mit dem Band-Wagen in den Wald")
		"konzert":
			return tr("Gebt ein großes Konzert")
		"museum":
			return tr("Bringt zwei neue Stücke ins Museum")
	return tr("Holt zwei Erfolge oder Medaillen")


## Zeile für die Ziel-Karte: das erste, was noch fehlt
func kurz() -> String:
	var l := ziele()
	if l.is_empty() or main.unlocked_zone < 2:  # in den ersten Minuten hilft "Öffnet Zone 4" niemandem
		return ""
	var n := l.filter(func(z): return geschafft(z)).size()
	if n == l.size():
		return tr("Heute: alles geschafft!")
	for z in l:
		if not geschafft(z):
			var stand := "" if z[0] == "zone" or int(z[1]) - int(z[2]) == 1 else "  %d / %d" % [wert(z[0]) - int(z[2]), int(z[1]) - int(z[2])]
			return tr("Heute (%d von %d)" % [n, l.size()]) + ": " + ziel_text(z) + stand
	return ""


func _host() -> void:
	var h := daten("heute")
	for z in h.get("ziele", []):  # neue Runde: manches zählt wieder von vorn
		if wert(z[0]) < int(z[2]):
			z[1] = int(z[1]) - int(z[2]) + wert(z[0])
			z[2] = wert(z[0])
	_besuche(h)
	if (main.tutor == null or main.tutor.fertig()) and int(h.get("d", 0)) != tag_nr() and (da.size() <= 1 or not h.has("ziele") or bool(h.get("fertig", false))):
		h["d"] = tag_nr()
		h["ziele"] = neue_ziele()
		h["besuch"] = []
		h["fertig"] = false
		main.sync_prog.rpc(main.prog)
	elif h.has("ziele") and not bool(h.get("fertig", false)) and ziele().all(func(z): return geschafft(z)):
		h["fertig"] = true
		var g: float = main.zone_value(main.unlocked_zone) * 50.0 * main.lohn_mult()
		main.money += g
		main._send_team(0, "ZIEL FÜR HEUTE GESCHAFFT! +%s Geld" % main.fmt(g))
		heute_fertig.rpc()
		fk.momente.merken("Ziel für heute geschafft", 1.0)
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
	return {"b": int(s.get("baeume", 0)), "h": int(s.get("holz", 0)), "z": int(main.unlocked_zone), "l": int(main.prog.get("lvl", 0)) + 1, "m": fk.momente.liste().size()}


## Host: jemand ist da. War er schon einmal hier, bekommt er seinen Rückblick.
func _willkommen(peer: int, nm: String) -> void:
	var buch := daten("da")
	var alt: Dictionary = buch.get(nm, {})
	if not alt.is_empty():
		var weg := int(Time.get_unix_time_from_system()) - int(alt.get("t", 0))
		if weg > PAUSE_S:
			zuletzt.rpc_id(peer, {"weg": weg, "a": alt.get("a", {}), "e": alt.get("e", {}), "jetzt": zahlen(nm), "neu": NOCHNIE.wahl(main) if weg >= NEUES_S else []})
	buch[nm] = {"t": int(Time.get_unix_time_from_system()), "a": zahlen(nm), "e": zahlen(nm)}


@rpc("authority", "call_local", "reliable")
func zuletzt(d: Dictionary) -> void:
	gruss = d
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
	kopf("WAS WAR ZULETZT?", "Das ist passiert, und so geht es weiter.")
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
	if int(j.get("b", 0)) == int(e.get("b", 0)) and int(j.get("z", 0)) > int(e.get("z", 0)):
		t.append(tr("Deine Freunde sind inzwischen in Zone %d." % int(j.z)))
	if t.is_empty():
		t.append(tr("Letztes Mal hast du dich nur ein bisschen umgeschaut."))
	g.kachel(ob, "x_lichtung", g.GOLD, tr("Du warst %s weg.") % dauer_text(weg), "\n".join(t), [], "card_max")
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
	g.leiste(ob, "So geht es weiter")
	var z: Dictionary = main.hud2.quests.naechstes()
	g.kachel(ob, z.icon, g.GOLD, tr(z.titel), tr(z.text), [["Los geht's!", true, func(): main.open_overlay("")]], "card", -1, true)
	heute_kachel(ob)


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


func heute_kachel(ob: Control) -> void:
	var g: Node = main.guistil
	if ziele().is_empty():
		return
	var k: PanelContainer = g.kachel(ob, "f_pokal", g.GOLD, "Ziel für heute", "Etwa zwei Stunden, wenn ihr gemütlich spielt.", [])
	var v: VBoxContainer = g.spalte(k)
	for z in ziele():
		var von := int(z[2])
		var soll := int(z[1]) - von
		var ist := clampi(wert(z[0]) - von, 0, soll)
		g.balken(v, ist, soll, ("✓ " if ist >= soll else "") + ziel_text(z) + "   %d / %d" % [ist, soll])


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
		["f_stern", "Quatsch-Medaillen", p.get("lustig", []).size(), fk.lustig.LISTE.filter(func(e): return mit or not e[0] in NUR_ZU_ZWEIT or fk.lustig.hat(e[0])).size(), "Macht lauter unvernünftige Sachen."],
		["pc_buecher" if main.icon_tex("pc_buecher") else "f_buch", "Sammelbuch", p.get("book", {}).size(), m.book_entries().size(), "Alles, was ihr zum ersten Mal findet, kommt hinein."],
		["tool8", "Äxte", m.aexte.owned().size(), m.aexte.SAMMEL.size(), "Sammelt sie und hängt sie an die Wand."],
		["x_lichtung", "Geheime Lichtungen", p.get("licht", []).size(), m.MAX_ZONE - 1, "In jeder Zone liegt eine versteckt."],
		["item_seite", "Tagebuch-Seiten", p.get("buch", []).size(), m.TAGEBUCH.size(), "Sie fallen manchmal aus einem Baum."],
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
	return [["x_lichtung", "Geheime Orte", mini(ecken_n, maxi(main.draussen.ecken.zahl_gefunden(), int(p.get("eck", {}).get("best", 0)))), ecken_n, "Im Wald leuchtet ein Fragezeichen, wenn einer in der Nähe ist."],
		["f_sprechen", "Geschichten der Zonen-Leute", range(1, main.MAX_ZONE + 1).filter(func(z): return fk.zonenleute.fertig(z)).size(), main.MAX_ZONE, "In jeder Zone braucht jemand Hilfe."],
		["mu_banjo", "Lieder aus dem Wald", p.get("lieder", []).size(), main.MAX_ZONE, "In jeder Zone macht jemand Musik."],
		["mu_trommel", "Band", fk.bandbuch.geschafft()[0], fk.bandbuch.geschafft()[1], "Spielt jedes Lied mit mindestens drei Sternen. Im Band-Buch neben der Bühne steht, was fehlt."],
		["wu_25", "Wunder-Bäume", fk.wunder.anzahl(), fk.wunder.WUNDER.size(), "Sie erwachen im Wunder-Garten."],
		["katze", "Tierbuch", p.get("tierbuch", {}).size(), fk.tierbuch.ARTEN.size(), "Macht von jedem Tier ein Foto."],
		["ur_blatt", "Blätter-Album", bl, fk.natur.blaetter.alle(), "Beim Fällen segelt manchmal ein Blatt herunter."],
		["sf_opa", "Fische vom Bibersee", p.get("seefische", {}).get("r", {}).size(), fk.seefische.ARTEN.size(), "Jeder Fisch kommt zu einer anderen Zeit."],
		["ht_foto", "Opas Fotos", p.get("wn", {}).get("fotos", {}).get("f", {}).size(), main.draussen.neu.teile.fotos.FOTOS.size(), "Findet die Stelle auf dem alten Bild."],
		["ww_sumo", "Bronze an den Spaß-Dingen", fk.spassrekorde.DINGE.keys().filter(func(wo): return wo != "burg" and fk.spassrekorde.stufe(wo) > 0).size(), fk.spassrekorde.DINGE.size() - 1, "Neben jedem großen Ding hängt eine Rekord-Tafel."]]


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
	if acc < TAKT:
		return
	acc = 0.0
	daten("da")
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
		main.prog.heute["ziele"] = neue_ziele()
		var jetzt := ziele().map(func(z): return z[0])
		if jetzt.size() != mini(3, bunte().size() + 1) or jetzt.size() != jetzt.reduce(func(s, a): return s if a in s else s + [a], []).size() or ziele().any(func(z): return geschafft(z) and z[0] != "besuch") or ziele().any(func(z): return z[0] != "neu" and ziel_text(z) == tr("Holt zwei Erfolge oder Medaillen")):
			f.append("heute %s nach %s" % [ziele(), war_])
		for a in jetzt:
			arten[a] = true
	if arten.size() < mini(5, bunte().size() + 1):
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
	main.prog["da"] = {"Testhilde": {"t": int(Time.get_unix_time_from_system()) - 3 * 86400, "a": {"b": 1}, "e": {"b": 40}}}
	gruss = {}
	_willkommen(1, "Testhilde")
	if int(gruss.get("weg", 0)) < 3 * 86400 or dauer_text(int(gruss.weg)) != tr("%d Tage" % 3) or int(main.prog.da.Testhilde.a.b) != main.stats.Testhilde.baeume:
		f.append("zurueck %s" % [gruss])
	f.append_array(_nochnie_test())
	var pz := prozent()
	if pz < 0.0 or pz > 100.0 or is_nan(pz) or alles().any(func(e): return int(e[3]) <= 0):
		f.append("prozent %.1f" % pz)
	var war := [main.prog.get("erf", []), main.prog.get("lustig", [])]
	var voll := func(name: String) -> bool:
		var e: Array = alles().filter(func(x): return x[1] == name)[0]
		return int(e[2]) == int(e[3])
	main.prog["erf"] = main.ERFOLGE.map(func(e): return e[0]).filter(func(x): return x != "team")
	main.prog["lustig"] = fk.lustig.LISTE.map(func(e): return e[0]).filter(func(x): return not x in NUR_ZU_ZWEIT)
	if not voll.call("Erfolge") or not voll.call("Quatsch-Medaillen"):
		f.append("100 Prozent: allein nicht zu schaffen")
	main.prog.erf.append("team")
	if not voll.call("Erfolge") or voll.call("Quatsch-Medaillen"):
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
		gruss = {"weg": 9 * 3600, "a": {"b": 100, "z": 5, "l": 9}, "e": {"b": 312, "z": 6, "l": 11}, "jetzt": {"b": 312, "z": 6}, "neu": NOCHNIE.wahl(main)}
		main.open_overlay("fk_Rueckkehr")])
	main.shot_posen.append(["ziel_zurueck", func():
		gruss = {"weg": 20 * 86400, "a": {"b": 100, "z": 5, "l": 9}, "e": {"b": 312, "z": 6, "l": 11}, "jetzt": {"b": 312, "z": 6}}
		main.prog["heute"] = {"d": tag_nr(), "ziele": neue_ziele(), "fertig": false}
		main.open_overlay("fk_Rueckkehr")])
	for i in 5:
		main.shot_posen.append(["buch_%d" % i, func():
			main.tb_tab = i
			main.open_overlay("tagebuch")])
