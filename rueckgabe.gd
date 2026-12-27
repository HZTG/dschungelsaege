extends Node
## Update 158: einen Kauf ein paar Sekunden lang zurücknehmen (Adrian: "ja"). Ein Knopf links unten, am PC auch die Rücktaste.
## Nur für einfache Stufen (Rucksack, Mühle, Magnet, Papagei, Karten im eigenen Baum). Nicht für Äxte, Waffen, Zonen, Gebäude und Helfer,
## weil dabei noch mehr passiert. Der Gastgeber prüft alles: Geld und Stufe kommen genau zurück, und nur, solange seit dem Kauf
## kein Baum gefallen ist, nichts anderes gekauft wurde und kaum Geld dazukam. So lässt sich nichts verdoppeln.

const DAUER := 8.0
const GEDULD := 0.7                 # Weg der Nachricht zum Gastgeber
const PAUSE_MS := 60000             # dieselbe Sache nicht dauernd kaufen und zurückgeben
const ZUWACHS := 0.05               # so viel vom Preis dürfen Helfer inzwischen verdient haben
const EINFACH := {"bag": "Größerer Rucksack", "mill": "Bessere Sägemühle", "magnet": "Holz-Magnet", "papagei": "Papagei Paco"}

const KARTE := "karte_"             # Karten im Baum heißen teils wie Käufe (papagei), das darf sich nie mischen

var main: Node
var kauf := {}             # Host: der letzte Kauf, der noch zurück darf
var gesperrt := {}         # Host: Sache -> ms, ab wann sie wieder zurück darf
var knopf: Button
var rest := 0.0
var name_jetzt := ""


func _stufe(k: String) -> int:
	match k:
		"bag": return main.bag_level
		"mill": return main.mill_level
		"magnet": return main.magnet_level
		"papagei": return main.papagei_lvl()
	return main.u(k.trim_prefix(KARTE))


## Host, direkt nach dem Bezahlen. karten: dieser Kauf hat schon Glückskarten verteilt
func merken(sender: int, k: String, preis: float, karten := false) -> void:
	kauf = {}
	if karten or not (EINFACH.has(k) or k.begins_with(KARTE)) or Time.get_ticks_msec() < int(gesperrt.get(k, 0)):
		return
	kauf = {"von": sender, "wer": main._pname(sender), "k": k, "preis": preis, "geld": main.money, "stufe": _stufe(k), "zone": main.unlocked_zone,
		"xp": [main.prog.get("lvl", 0), main.prog.get("xp", 0.0)], "bis": Time.get_ticks_msec() + int((DAUER + GEDULD) * 1000.0)}
	anbieten.rpc_id(sender, EINFACH.get(k, "") if EINFACH.has(k) else str(main.UPGRADES[k.trim_prefix(KARTE)][1]), DAUER)


# ---------------------------------------------------------------- Neue Zone: billiger geworden

## Update 197 (Adrian: "Kaufst du etwas kurz vor einer neuen Zone, kostet es danach nur noch ein Drittel"): was in den letzten Minuten
## gekauft wurde und mit der neuen Zone billiger wird, davon kommt der Unterschied zurück. Genau so viel hätte Warten gespart, nie mehr.
const KURZ_VOR := 900.0
const FEST := ["zone", "kapi", "gleiter", "haken"]   # deren Preis bleibt in jeder Zone gleich, Fähigkeiten auch
var frisch: Array = []     # Host: [Sache, um so viel wird es billiger, Zeitpunkt]
var uhr := 0.0


## Host: preis ist bezahlt, danach ist der Preis für dasselbe in der nächsten Zone (-1 = sinkt wie das Geld)
func kurz_vorher(k: String, preis: float, danach := -1.0) -> void:
	if k in FEST or k.begins_with("ab_") or main.unlocked_zone >= main.MAX_ZONE:
		return
	var gespart: float = preis - (danach if danach >= 0.0 else preis * main.geld_s(main.unlocked_zone + 1) / main.geld_s())
	if gespart > 0.0:
		frisch.append([k, gespart, uhr])


## Host: für den Spielstand, statt des Zeitpunkts steht dort, wie lange es her ist
func stand() -> Array:
	return frisch.map(func(e): return [e[0], e[1], uhr - float(e[2])])


func laden(st) -> void:
	frisch = (st as Array).map(func(e): return [str(e[0]), float(e[1]), uhr - float(e[2])]) if st is Array else []


## Was eine Karte im eigenen Baum eine Zone weiter kostet (manche haben einen Mindestpreis)
func karte_danach(k: String) -> float:
	main.unlocked_zone += 1
	var p: float = main.upg_price(k)
	main.unlocked_zone -= 1
	return p


## Host: die Hecke ist gerade aufgegangen
func neue_zone() -> void:
	var g := 0.0
	for e in frisch:
		if uhr - float(e[2]) <= KURZ_VOR:
			g += float(e[1])
	frisch = []
	if g < 1.0:
		return
	main.money += g
	main.tracked_money += g  # zurückgegeben, nicht verdient
	main._send_team(0, "In Zone %d ist vieles billiger. Für eure letzten Einkäufe bekommt ihr %s Geld zurück." % [main.unlocked_zone, main.fmt(g)])


func erlaubt() -> bool:
	if kauf.is_empty() or Time.get_ticks_msec() > int(kauf.bis):
		return false
	var mehr: float = main.money - kauf.geld
	if mehr < -0.001 or mehr > kauf.preis * ZUWACHS or _stufe(kauf.k) != kauf.stufe or main.unlocked_zone != kauf.zone:
		return false
	if [main.prog.get("lvl", 0), main.prog.get("xp", 0.0)] != kauf.xp:
		return false
	if kauf.k in ["bag", KARTE + "taschen"]:  # die neuen Plätze sind schon voll
		for p in main.carry:
			if int(main.carry[p]) > 0 and int(main.carry[p]) > main.bag_cap(p) - 2:
				return false
	return true


@rpc("any_peer", "call_local", "reliable")
func req_zurueck() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if kauf.is_empty() or s != int(kauf.von):
		return
	if not erlaubt():
		kauf = {}
		main._tell(s, "Das geht nicht mehr zurück, du hast es schon benutzt.")
		return
	var k: String = kauf.k
	main.money += kauf.preis
	match k:
		"bag": main.bag_level -= 1
		"mill": main.mill_level -= 1
		"magnet": main.magnet_level -= 1
		"papagei": main.prog.papagei = main.papagei_lvl() - 1
		_:
			k = k.trim_prefix(KARTE)
			main.prog.upg[k] = main.u(k) - 1
			var von: Dictionary = main.prog.get("upg_von", {}).get(kauf.wer, {})
			if int(von.get(k, 0)) > 0:
				von[k] = int(von[k]) - 1
	gesperrt[kauf.k] = Time.get_ticks_msec() + PAUSE_MS
	for i in range(frisch.size() - 1, -1, -1):
		if frisch[i][0] == kauf.k:
			frisch.remove_at(i)
			break
	kauf = {}
	main.sync_prog.rpc(main.prog)
	main._tell(s, "Zurückgegeben. Dein Geld ist wieder da.")
	weg.rpc_id(s)


# ---------------------------------------------------------------- Knopf beim Käufer

@rpc("authority", "call_local", "reliable")
func anbieten(was: String, sek: float) -> void:
	name_jetzt = was
	rest = sek
	if knopf == null and main.ui_root:
		_bauen()


@rpc("authority", "call_local", "reliable")
func weg() -> void:
	rest = 0.0
	main.overlay_jetzt = true


func _process(delta: float) -> void:
	uhr += delta
	if not kauf.is_empty() and multiplayer.has_multiplayer_peer() and multiplayer.is_server() and not erlaubt():
		var von: int = kauf.von
		kauf = {}
		if von == multiplayer.get_unique_id() or von in multiplayer.get_peers():
			weg.rpc_id(von)
	if knopf == null:
		return
	rest = maxf(0.0, rest - delta)
	knopf.visible = rest > 0.0 and main.in_game
	if knopf.visible:
		var t := tr("Kauf zurücknehmen: %s" % name_jetzt) + ("  (%d)" % ceili(rest)) + ("" if main.mobile else "  ⌫")
		if t != knopf.text:
			knopf.text = t


func _bauen() -> void:
	knopf = Button.new()
	knopf.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	knopf.focus_mode = Control.FOCUS_NONE
	knopf.add_theme_font_size_override("font_size", 19)
	knopf.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	knopf.offset_left = 14
	knopf.offset_top = -22
	knopf.offset_bottom = 22
	if main.mobile:  # links läuft der Daumen
		knopf.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		knopf.offset_left = -90
		knopf.offset_top = 262  # unter der Sprechblase der Fee
		knopf.offset_bottom = 312
	knopf.pressed.connect(func(): req_zurueck.rpc_id(1))
	main.ui_root.add_child(knopf)


func _unhandled_key_input(e: InputEvent) -> void:
	if rest > 0.0 and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_BACKSPACE:
		get_viewport().set_input_as_handled()
		req_zurueck.rpc_id(1)


# ---------------------------------------------------------------- Prüfen (--selftest)

func selbsttest() -> Array:
	var f := []
	var m = main
	var alt := [m.money, m.bag_level, m.prog.get("upg", {}).duplicate(true), m.prog.get("xp", 0.0), m.carry.duplicate(), m.prog.get("upg_von", {}).duplicate(true)]
	var muehle_alt: int = m.mill_level
	m.carry = {}
	gesperrt = {}
	m.bag_level = 0
	m.money = m.bag_price() + 7.0
	m.req_buy("bag")
	if m.bag_level != 1 or kauf.is_empty():
		f.append("rueckgabe: Rucksack-Kauf nicht gemerkt")
	req_zurueck()
	req_zurueck()  # zweimal drücken gibt nur einmal Geld
	if m.bag_level != 0 or absf(m.money - m.bag_price() - 7.0) > 0.01:
		f.append("rueckgabe: Geld %.2f Stufe %d stimmt nicht" % [m.money, m.bag_level])
	m.req_buy("bag")
	req_zurueck()
	if m.bag_level != 1:
		f.append("rueckgabe: gleich noch einmal darf nicht gehen")
	for fall in ["xp", "geld", "ausgegeben"]:
		gesperrt = {}
		m.bag_level = 0
		m.money = m.bag_price() + 7.0
		m.req_buy("bag")
		match fall:
			"xp": m.prog.xp = float(m.prog.get("xp", 0.0)) + 1.0
			"geld": m.money += m.bag_price()
			"ausgegeben": m.money -= 1.0
		var geld: float = m.money
		req_zurueck()
		if m.bag_level != 1 or m.money != geld:
			f.append("rueckgabe: %s macht den Kauf nicht fest" % fall)
	gesperrt = {}
	var k := ""
	for u in m.UPGRADES:
		if m.upg_lock(u) == "" and (m.u(u) + 1) % 5 != 0:
			k = u
			break
	if k != "":
		var n: int = m.u(k)
		m.money = m.upg_price(k)
		var preis: float = m.money
		m.req_upg(k)
		req_zurueck()
		if m.u(k) != n or absf(m.money - preis) > 0.01 * maxf(1.0, preis):
			f.append("rueckgabe: Karte %s Stufe %d statt %d" % [k, m.u(k), n])
	# Die Karte "Flinker Paco" heißt innen wie der Papagei selbst: zurück darf nur die Karte gehen
	gesperrt = {}
	var paco = m.prog.get("papagei", 0)
	m.prog["papagei"] = 2
	merken(1, KARTE + "papagei", 10.0)
	m.prog.upg["papagei"] = m.u("papagei") + 1
	kauf.stufe = m.u("papagei")
	req_zurueck()
	if m.papagei_lvl() != 2 or m.u("papagei") != int(alt[2].get("papagei", 0)):
		f.append("rueckgabe: Karte und Papagei verwechselt")
	m.prog["papagei"] = paco
	# Kurz vor der neuen Zone kaufen kostet genau so viel wie warten
	var zone_alt: int = m.unlocked_zone
	var frisch_alt := frisch
	for z in [1, 3, 8, 14]:
		m.unlocked_zone = z
		for was in ["bag", "mill", "schaerfe", "taschen"]:
			frisch = []
			m.bag_level = 0
			m.mill_level = 0
			m.prog.upg = {}
			m.money = 1.0e12
			var kosten := func(): return m.bag_price() if was == "bag" else (m.mill_price() if was == "mill" else m.upg_price(was))
			var teuer: float = kosten.call()
			m.unlocked_zone = z + 1
			var warten: float = kosten.call()
			m.unlocked_zone = z
			if was in ["bag", "mill"]:
				m.req_buy(was)
			else:
				m.req_upg(was)
			laden(JSON.parse_string(JSON.stringify(stand())))  # dazwischen beendet und neu gestartet
			m.unlocked_zone = z + 1
			neue_zone()
			neue_zone()  # zweimal gibt nichts extra
			if teuer > 1.0 and (1.0e12 - m.money > warten + 1.0 or 1.0e12 - m.money < warten - 1.0):
				f.append("rueckgabe: %s kurz vor Zone %d kostet %.0f, warten %.0f" % [was, z + 1, 1.0e12 - m.money, warten])
	m.unlocked_zone = zone_alt
	frisch = frisch_alt
	m.mill_level = muehle_alt
	m.money = alt[0]
	m.bag_level = alt[1]
	m.prog.upg = alt[2]
	m.prog.xp = alt[3]
	m.carry = alt[4]
	m.prog.upg_von = alt[5]
	gesperrt = {}
	kauf = {}
	rest = 0.0
	return f
