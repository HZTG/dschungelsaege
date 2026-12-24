extends RefCounted
## Prüfung der Steam-Fassung (plattform.harmlos): nach dem Austausch (uebersetzung/harmlos.json) steht in keinem deutschen und keinem
## englischen Text mehr ein Wort über Rauchen, Drogen oder Glücksspiel. Läuft in jedem Selbsttest mit, mit --steam auch über alles, was gerade im Baum hängt.

const PLATTFORM := preload("res://plattform.gd")
const SPRACHE := preload("res://sprache.gd")
const VERBOTEN := [
	"(?i)zigar|zigge|\\bjoints?\\b|tabak|\\bkiff|bekifft|haschisch|marihuana|cannabis|\\bpapes\\b|\\b(?:ge)?raucht?\\b|\\brauche(?:n|r|st)\\b|rauchbar|rauchzeug|qualm|feuerzeug|rausch\\b|fressflash|\\bdroge|"
		+ "drehschale|deckblatt|bauchbinde|anlecken|jackpot|[ck]asino|\\bautomat(?:en)?\\b|bandit\\b|einsatz|einsätze|hütchen|glücksspiel|glücks-halle|glücksrad|glückssache|gratis-dreh|gratis-runde|"
		+ "\\bniete\\b|\\bwalzen\\b|auswürfel|\\bpasch\\b|\\bchips\\b|\\bwetten?\\b|\\bwette[^a-z]|-wette|wettest|gewettet|münze (?:rein|werfen|hinein)|würfel|tagesrad|rad (?:drehen|dreht (?:sich|jeder))|dreh das rad|zufälligen preis|kasse (?:gemacht|machen)|was setzt|poker|roulette|lotterie|\\blose ziehen|schnaps|\\bbier|punsch|schaum-?krug|zum wohl",
	"(?i)cigar|\\bjoints?\\b|tobacco|\\bweed|cannabis|marijuana|\\bstoned|rolling (?:paper|tray|table)|\\bsmok|\\blighter\\b|\\bpuff on|munchies|jackpot|gambl|casino|\\bbets?\\b|betting|slot machine|\\bstakes?\\b|bandit\\b|"
		+ "\\bdud\\b|\\breels?\\b|cash(?:ed)? out|poker chip|\\bchips\\b|lucky (?:hall|wheel)|poker|roulette|lottery|\\bliquor|\\bbeer|coconut punch|\\bdice\\b|wheel of the day|spin the|the wheel turns|random prize|bottoms up"]
## Hier ist das Wort harmlos: der Meiler, ein Kamin, die Wette "um die Wette laufen", der Banditen-Affe
const ERLAUBT := ["um die wette", "wette laufen", "raucht er %d minuten", "der meiler raucht", "raucht, noch", "schornstein raucht", "bläulicher rauch", "der rauch ist bläulich", "holz lose", "je einsatz", "bandit monkey", "reel it in",
	"now it smokes for", "kiln is still smoking", "smoking, another", "chimney is smoking", "bluish smoke", "smoke is bluish", "cloud of smoke", "smoke from the", "the smoke", "wood chips"]
## Dateien, die es auf Steam nicht zu sehen gibt (Dreh-Spiel) oder die keinen Spielertext haben
const OHNE := ["harmlos_pruef.gd", "sprache.gd", "roll.gd", "roll3d.gd", "fingertext.gd", "hackklang.gd", "simbot.gd", "campschau.gd", "werbung.gd"]

static var re := VERBOTEN.map(func(v): return RegEx.create_from_string(v))


static func wort(s: String, englisch: bool) -> String:
	var t := s.to_lower()
	for e in ERLAUBT:
		t = t.replace(e, "")
	var m: RegExMatch = re[1 if englisch else 0].search(t)
	return "" if m == null else m.get_string()


## alle Texte und wo sie stehen: Wörterbuch und jede Zeichenkette im Code, die nach einem Satz aussieht (einzelne Wörter sind im Code nur Namen)
static func texte() -> Dictionary:
	var code := {}
	var kette := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for datei in DirAccess.get_files_at("res://"):
		if not datei.ends_with(".gd") or datei in OHNE:
			continue
		var zeilen := FileAccess.get_file_as_string("res://" + datei).split("\n")
		for z in zeilen.size():
			if zeilen[z].strip_edges().begins_with("#"):
				continue
			for m in kette.search_all(zeilen[z]):
				var s := m.get_string(1).c_unescape()
				if not code.has(s):
					code[s] = "%s Zeile %d" % [datei, z + 1]
	var aus := {}
	for k in JSON.parse_string(FileAccess.get_file_as_string(SPRACHE.DATEI)):
		aus[k] = code.get(k, "uebersetzung/en.json")
	for s: String in code:
		if " " in s.strip_edges() and s[0] == s[0].to_upper() and not "://" in s:
			aus[s] = code[s]
	return aus


## Druckt zum Abschreiben, was fehlt und wohin es gehört, und gibt dasselbe kurz für die Fehlerliste zurück
static func meldung(wo: String, satz: String, neu: String, w: String, englisch: bool, da: bool) -> String:
	print("STEAM-TEXT \"%s\" (%s) darf auf Steam nicht vorkommen." % [w, "englisch" if englisch else "deutsch"])
	print("  Steht in:  ", wo)
	print("  Satz:      ", JSON.stringify(satz))
	if englisch or da:
		print("  Wird zu:   ", JSON.stringify(neu))
	if da:
		print("  Zu tun:    In uebersetzung/harmlos.json steht schon ein Ersatz, der hat das Wort noch. Dort ändern.")
	else:
		print("  Zu tun:    In uebersetzung/harmlos.json eintragen:")
		print("             %s: [\"neuer deutscher Satz\", \"new English sentence\"]" % JSON.stringify(satz))
	print("  Oder das Wort ist hier harmlos: die Wendung klein geschrieben in harmlos_pruef.gd bei ERLAUBT eintragen.")
	return "Steam-Text '%s' in %s, Satz '%s': in uebersetzung/harmlos.json %s" % [w, wo, satz.c_escape(), "ändern" if da else "eintragen"]


static func pruefen(main: Node) -> Array:
	var f := []
	var h: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SPRACHE.HARMLOS))
	var en: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SPRACHE.DATEI))
	var platz := RegEx.create_from_string("%[-+0-9.]*[a-z%]")
	for k in h:
		if not en.has(k):
			f.append("uebersetzung/harmlos.json: diesen Satz gibt es in en.json nicht mehr, dort neu eintragen oder hier löschen: " + JSON.stringify(k))
		if h[k].size() != 2 or h[k].any(func(t): return platz.search_all(t).size() != platz.search_all(k).size()):
			f.append("uebersetzung/harmlos.json: es fehlt ein Satz (deutsch, englisch) oder die Platzhalter wie %s passen nicht: " + JSON.stringify(k))
	for pfad in PLATTFORM.ERSATZ:
		var da: Node = load("res://models/harmlos_" + pfad.get_file()).instantiate()
		for n in PLATTFORM.ERSATZ[pfad]:
			if da.find_child(n, true, false) == null:
				f.append("harmlos: Modell fehlt: " + n)
		da.free()
	for pfad in PLATTFORM.WEG:   # sonst weiß addons/steam_paket nicht, was es weglassen soll
		var da: Node = load(pfad).instantiate()
		for n in PLATTFORM.WEG[pfad] + PLATTFORM.ERSATZ.get(pfad, []):
			if da.get_node_or_null(NodePath(n)) == null and not PLATTFORM.steam():
				f.append("plattform.gd (WEG, ERSATZ): %s hat kein Teil %s mehr" % [pfad, n])
		da.free()
	for wo: String in PLATTFORM.PFEIFE if not PLATTFORM.steam() else {}:
		var da: Node = load("res://models/" + wo.get_slice("/", 0)).instantiate()
		var me: Mesh = da.get_node(wo.get_slice("/", 1)).mesh
		var stoffe := range(me.get_surface_count()).map(func(i): return me.surface_get_material(i).resource_name)
		for n in PLATTFORM.PFEIFE[wo]:
			if not n in stoffe:
				f.append("plattform.gd (PFEIFE): %s hat keinen Stoff %s mehr" % [wo, n])
		da.free()
	var alt := [PLATTFORM.harmlos_an, SPRACHE.nur_finger]
	PLATTFORM.harmlos_an = true
	for i in main.RAUCH.keys() + ["tabak", "gras", "tabakpflanze", "graspflanze"]:
		if not "harmlos" in PLATTFORM.bild("item_" + i):
			f.append("harmlos: Bild fehlt: " + i)
	var alle := texte()
	for englisch in [false, true]:
		SPRACHE.nur_finger = not englisch
		var s := SPRACHE.new()
		for t in alle:
			var neu := s.englisch(t)
			var w := wort(neu, englisch)
			if w != "":
				f.append(meldung(alle[t], t, neu, w, englisch, h.has(t)))
	PLATTFORM.harmlos_an = alt[0]
	SPRACHE.nur_finger = alt[1]
	if PLATTFORM.harmlos():
		f.append_array(baum(main))
	return f


## Schilder und Fenster, wie sie gerade im Spiel stehen (samt Austausch)
static func baum(main: Node) -> Array:
	var f := []
	for n in main.get_tree().root.find_children("*", "", true, false):
		if not (n is Label or n is Label3D or n is Button or n is RichTextLabel):
			continue
		var t := str(TranslationServer.translate(n.text))
		var w := wort(t, SPRACHE.englisch_an)
		if w != "":
			f.append(meldung("Schild oder Fenster %s" % n.get_path(), n.text, t, w, SPRACHE.englisch_an, false))
	return f


## Ohne Einsatz: nichts kostet etwas, Preise gibt es nur ein paarmal am Tag, und alles bringt am Ende ungefähr so viel wie vorher mit Einsatz im Schnitt übrig blieb
static func spiele(main: Node) -> Array:
	var f := []
	var h = main.halle
	var harm: bool = h.harm
	var alt := {}
	for k in ["gratis", "tag_limit", "brunnen", "ohne_einsatz"]:
		alt[k] = main.prog.get(k)
		main.prog.erase(k)
	var geld: float = main.money
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	var p1: Node3D = main._player(1)
	var ort := p1.global_position
	h.harm = true
	main.money = 0.0   # wer nichts hat, spielt genauso mit
	# Kokos-Klopfer: Preise nur PREISE-mal, oben gibt es mehr als unten
	var kl = h.klopfer
	var oben: float = kl.host(1, 100)[0]
	if oben <= float(kl.host(1, 10)[0]) or oben <= 0.0:
		f.append("harmlos klopfer lohn")
	for i in kl.PREISE:
		kl.host(1, 100)
	if float(kl.host(1, 100)[0]) != 0.0:
		f.append("harmlos klopfer grenze")
	# Affen-Nuss
	p1.global_position = h.wpos(h.HUT_POS - Vector3(0, 0, 1.4)) + Vector3(0, 0.3, 0)
	h.hut.clear()
	h.hut_sperre = 0
	h.req_hut_start(-1)
	if main.money != 0.0 or not h.hut.has(1):
		f.append("harmlos nuss kostet")
	else:
		h.hut_sperre = 0
		h.req_hut_pick(int(h.hut[1].ball))
		if main.money <= 0.0:
			f.append("harmlos nuss ohne preis")
	# Papageien-Zahlen: falsch geraten nimmt nichts weg
	p1.global_position = h.wpos(h.HL_POS - Vector3(0, 0, 1.2)) + Vector3(0, 0.3, 0)
	main.money = 0.0
	h.hl.clear()
	h.req_hl_start(-1)
	if main.money != 0.0 or not h.hl.has(1):
		f.append("harmlos zahlen kostet")
	else:
		h.hl[1].streak = 3
		h.hl_cash_for(1)
		if main.money <= 0.0 or h.hl.has(1):
			f.append("harmlos zahlen ohne preis")
	h.hl_local = {}
	# Dosen und Balken-Turm stehen da, Rad und Würfel nicht. Die alten Regeln braucht nur noch ein Freund, der hier zu Gast ist
	if PLATTFORM.steam() and (not main.spiel.stand.da or main.spiel.scheibe != null or not main.spiel.wuerfel.is_empty()):
		f.append("harmlos rad oder würfel stehen noch da")
	# Rad, Würfel, Brunnen: einmal am Tag etwas, danach kostet es nie Geld
	main.money = 0.0
	main.spiel.gratis_weg(1, "rad")
	main.req_spin()
	main.spiel.gratis_weg(1, "wuerfel")
	var r: Array = main.spiel.runde(1, false, [1, 1, 2, 6, 6, 5])
	if main.money != 0.0 or r.is_empty():
		f.append("harmlos rad oder würfel kostet")
	if main.funktionen.brunnen:
		var a: Array = main.funktionen.brunnen.wurf(1, [0, 0, 0])
		if a.is_empty() or not main.funktionen.brunnen.wurf(1).is_empty() or main.money != 0.0:
			f.append("harmlos brunnen")
	if main.dorf.kiste_heute() == "" or "kiste" in main.draussen.karawane.waren():
		f.append("harmlos kisten mit zufälligem Inhalt")
	h.harm = harm
	for k in alt:
		if alt[k] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = alt[k]
	main.money = geld
	main.inv[1] = inv
	p1.global_position = ort
	return f


## Kontrollbilder (--naschbild, mit und ohne --steam): Hütte von außen und innen, die Schritte am Tisch, der Schlag am Klopfer
static func posen(m: Node) -> void:
	m.spiel.stand.posen(m)
	var gb := Basis(Vector3.UP, m.GEHEIM_ROT)
	m.shot_posen.append(["n_huette", func():
		m.day_time = 0.85
		m._pose(m.GEHEIM_POS + gb * Vector3(-3.0, 0.5, -7.5), m.GEHEIM_POS + Vector3(0, 1.8, 0), 0.0)])
	m.shot_posen.append(["n_innen", func(): m._pose(m.GEHEIM_POS + gb * Vector3(0.4, 0.5, -1.3), m.GEHEIM_POS + gb * Vector3(0.0, 0.9, 1.5), -0.1)])
	for z in [["zigarette", 0], ["joint", 1], ["zigarre", 2]]:
		m.shot_posen.append(["n_dreh_" + z[0], func():
			m._close_roll()
			for it in ["tabak", "gras"]:
				m._give(1, it, 9)
			m.open_overlay("geheim")
			m._geheim_roll(z[0])
			m.roll_ui.jump(z[1], 0.5)])
	m.shot_posen.append(["n_schlag", func():
		m._close_roll()
		m.open_overlay("")
		var h = m.halle
		m.day_time = 0.5
		m._pose(h.wpos(Vector3(h.SLOT_X[1] + 0.5, 0.1, h.SLOT_Z - 3.4)), h.wpos(Vector3(h.SLOT_X[1], 1.4, h.SLOT_Z)), 0.0)
		h.req_slot(1, -101 if h.harm else 0)
		await m.get_tree().create_timer(0.7).timeout])
	m.shot_posen.append(["n_pfeifen", func():   # Opa am Feuer, Opa im Anfang, Kapitän Krumm, Opa Eiche: auf Steam ohne Pfeife
		var ort: Vector3 = m._flat(m.CENTER) + Vector3(0, 60, 0)
		for e in [["geschichten", "Opa", -3.0, 1.0], ["anfang", "OpaKopf", -1.0, 1.0], ["kunden", "Kunde1", 1.0, 1.0], ["welt149", "Boss0", 3.4, 0.2]]:
			var mi := MeshInstance3D.new()
			mi.mesh = m.glb_mesh("res://models/%s.glb" % e[0], e[1])
			mi.scale = Vector3.ONE * e[3]
			m.add_child(mi)
			mi.global_position = ort + Vector3(-e[2], -0.8 if e[3] < 1.0 else 0.0, 0)
		var cam := Camera3D.new()
		m.add_child(cam)
		cam.look_at_from_position(ort + Vector3(-1.0, 1.6, -5.0), ort + Vector3(0, 1.0, 0))
		cam.current = true])
