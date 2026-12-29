extends Node
## Was kann oder soll ich als Nächstes verbessern? (Adrian: "immer irgendwie erinnern oder zeigen was man upgraden kann oder soll")
## Rechnet nach und nach (alle 0,6 s) aus, was alles zu kaufen ist, und merkt sich eine Empfehlung (top).
## Angezeigt wird sie auf der Ziel-Karte (zielkarte.gd), mit Pfeilen am Boden im Camp (kreise._pfeile)
## und als Liste auf der Holztafel (holztafel._besser).

const CAMP_WEG := 75.0        # zum Holzlager zeigen die Pfeile nur so nah
const WICHTIG := {"tool": 3.0, "bau": 2.5, "mill": 2.0, "weapon": 1.5, "bag": 1.5, "ausbau": 1.5, "wand": 1.5, "helfer": 1.5}
const FAST_SO_GUT := 1.0      # Karten im Baum: Schaden und Holzpreis
const REST := 0.5
const TEILE := 6
const TAKT := 0.1             # Sekunden zwischen zwei Teilen: alles auf einmal war am Handy zweimal je Sekunde ein kleiner Ruck

var main: Node
var liste: Array = []         # [{id, icon, name, text, preis, ort, pos, geht, wert, holz, fehlt}], das Beste zuerst; fehlt = so viel Holz muss noch ins Lager
var top := {}                 # liste[0] oder leer
var acc := 0.0
var neu: Array = []           # die nächste Liste, wächst Teil für Teil
var teil := 0


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null:
		return
	acc += delta
	if acc < TAKT:
		return
	acc = 0.0
	if teil == 0:
		neu = []
	_teil(teil)
	teil = (teil + 1) % TEILE
	if teil == 0:
		_fertig()


func moeglich() -> int:
	return liste.filter(func(e): return e.geht).size()


func lernt_noch() -> bool:
	return main.tutor and not main.tutor.fertig()


func rechnen() -> void:
	neu = []
	for i in TEILE:
		_teil(i)
	_fertig()


func _teil(i: int) -> void:
	match i:
		0: _werkzeug()
		1: _stationen()
		2: _plaetze()
		3: _camp()
		4: _baum()
		5: _spass()


func _fertig() -> void:
	teil = 0
	liste = neu
	neu = []
	# Was geht, zuerst das Wichtigste. Sonst das, was am schnellsten etwas bringt.
	liste.sort_custom(func(a, b):
		if a.geht != b.geht:
			return a.geht
		if a.geht and a.wert != b.wert:
			return a.wert > b.wert
		return a.preis / a.wert < b.preis / b.wert)
	top = liste[0] if not liste.is_empty() else {}


func _dazu(id: String, icon: String, name: String, text: String, preis: float, ort: String, pos: Vector3, wert := REST, holz := 0) -> void:
	var fehlt := maxi(0, holz - main.wood_store)
	neu.append({"id": id, "icon": icon, "name": name, "text": text, "preis": preis, "ort": ort, "pos": pos, "geht": main.money >= preis and fehlt == 0, "wert": wert,
		"holz": holz, "fehlt": fehlt if holz <= main.wood_cap() and _station("truhe") != Vector3.INF else 0})


func _station(st: String) -> Vector3:
	return Vector3.INF if main.baustellen.zu(st) else main.station_pos.get(st, Vector3.INF)


## Update 207: das Geld reicht, nur Holz im Lager fehlt noch
static func nur_holz(e: Dictionary, geld: float) -> bool:
	return int(e.get("fehlt", 0)) > 0 and float(e.preis) <= geld


func holz_satz(e: Dictionary) -> String:
	var was := str(e.name).trim_suffix(" ausbauen")
	var satz := "Bring noch %d Holz ins Lager, dann kannst du die %s ausbauen."
	if was in ["Rucksack-Laden", "Helfer-Markt", "Holzlaster"]:
		satz = "Bring noch %d Holz ins Lager, dann kannst du den %s ausbauen."
	elif was in ["Trophäen-Regal", "Badehaus"]:
		satz = "Bring noch %d Holz ins Lager, dann kannst du das %s ausbauen."
	return tr(satz) % [e.fehlt, tr(was)]


## Kreis vor dem Holzlager, wenn das Sparziel nur noch Holz braucht und man welches trägt, sonst INF
func holz_weg() -> Vector3:
	var spar: Dictionary = main.hud2.quests.spar if main.hud2 and main.hud2.quests else {}
	return main.kreise.lager() if nur_holz(spar, main.money) and int(main.carry.get(main._my_id(), 0)) > 0 else Vector3.INF


func _werkzeug() -> void:
	var pos := _station("schmiede")
	if pos == Vector3.INF:
		return
	if main.schmiede2.sperre("tool") == "":
		var axt: String = main.tool_kauf_name()
		_dazu("tool%d" % main.tool_level, main._shop_icon("tool"), axt if ":" in axt else "Axt: %s" % axt, "Schaden %s auf %s" % [main.fmt(main.tool_dmg()), main.fmt(main.tool_dmg_naechst())], main.tool_price(), "Schmiede", pos, WICHTIG.tool)
	if main.schmiede2.sperre("weapon") == "":
		_dazu("weapon%d" % main.weapon_level, main._shop_icon("weapon"), main.schmiede2.name_von("weapon"), "Gegen freche Affen", main.preis_heute(main.WEAPONS[main.weapon_level].price), "Schmiede", pos, WICHTIG.weapon)


func _stationen() -> void:
	var grenze: int = main.up_cap()
	var pos := _station("rucksack")
	if pos != Vector3.INF and main.bag_level < grenze:
		_dazu("bag%d" % main.bag_level, "st_rucksack", "Größerer Rucksack", "2 Plätze mehr", main.bag_price(), "Rucksack-Laden", pos, WICHTIG.bag)
	pos = _station("muehle")
	if pos != Vector3.INF and main.mill_level < grenze:
		_dazu("mill%d" % main.mill_level, "st_muehle", "Bessere Sägemühle", "Dein Holz wird mehr wert", main.mill_price(), "Sägemühle", pos, WICHTIG.mill)
	pos = _station("garage")
	if pos != Vector3.INF and main.magnet_level < mini(10, grenze):
		_dazu("magnet%d" % main.magnet_level, "au_magnet", "Holz-Magnet", "Zieht Holz von weiter weg an", main.magnet_price(), "Garage", pos)
	if pos != Vector3.INF and main.papagei_lvl() < main.PARROT_MAX:
		_dazu("papagei%d" % main.papagei_lvl(), "papagei", "Papagei Paco", "Holt öfter Holz für dich", main.papagei_price(), "Garage", pos)
	var lh = main.funktionen.lagerhaus
	pos = _station("truhe")
	if pos != Vector3.INF and lh.sperre() == "" and main.wood_store >= lh.HOLZ[lh.stufe() + 1] and lh.voll() > 0.7:  # Update 203
		_dazu("lager%d" % lh.stufe(), "st_holzlager", "Holzlager ausbauen", "Platz für mehr Stämme", lh.preis(), "Holzlager", pos)
	var fp = main.funktionen.fuhrpark
	if pos != Vector3.INF and fp.empfehlen("karre"):
		_dazu("karre%d" % fp.stufe("karre"), "st_karre", "Schubkarre ausbauen", "Platz für mehr Stämme", fp.preis("karre"), "Holzlager", pos, REST, fp.holz("karre"))
	if fp.empfehlen("laster"):
		_dazu("laster%d" % fp.stufe("laster"), "st_laster", "Holzlaster ausbauen", "Platz für mehr Stämme", fp.preis("laster"), "Hinten am Holzlaster", main._flat(main.laster.node.global_transform * main.laster.HINTEN), REST, fp.holz("laster"))
	for m in [main.funktionen.badehaus, main.funktionen.taverne]:  # Update 204
		var h: Node = m.stufen
		if m.node and h.sperre() == "":
			_dazu("haus_%s%d" % [h.key, h.stufe()], h.icon, "%s ausbauen" % h.titel, h.NEU[h.stufe() + 1], h.preis(), h.titel, m.node.global_position, FAST_SO_GUT, h.HOLZ[h.stufe() + 1])
	pos = _station("erfinder")
	if pos == Vector3.INF:
		return
	for st in main.stationen.KAT_ST:
		if main.stationen.ausbau_lock(st) != "":
			continue
		var n: int = main.stationen.stufe(st) + 1
		var holz: int = main.stationen.ST_HOLZ[n]
		_dazu("ausbau_%s%d" % [st, n], "st_werkstatt" if st == "garage" else "st_" + st, "%s ausbauen" % main.BUILDINGS[st].name, "Braucht %d Holz im Lager" % holz, main.stationen.ausbau_preis(st), "Baumeister-Hütte", pos, WICHTIG.ausbau, holz)


func _plaetze() -> void:
	var i := 0
	for k in main.baustellen.dran():
		var d: Array = main.baustellen.BAU[k]
		_dazu("bau_" + k, "st_huette", "%s bauen" % d[0], d[4], main.baustellen.preis(k), "Bauplatz", main.baustellen.tafel_ort(k), FAST_SO_GUT if k in main.baustellen.SPASS else WICHTIG.bau - 0.1 * i)  # Update 178: das Nützliche zuerst
		i += 1


## Werkzeug-Wand und der erste Helfer
func _camp() -> void:
	if main.wz2 and _station("schmiede") != Vector3.INF:
		for k in ["spitz", "zms"]:
			if not main.wz2.hat(k) and main.unlocked_zone >= main.wz2.ab_zone(k):
				_dazu("wand_" + k, "wz_spitzhacke" if k == "spitz" else "wz_zms", "Spitzhacke" if k == "spitz" else "Zwei-Mann-Säge", "Ein neues Werkzeug", main.wz2.preis(k), "Werkzeug-Wand an der Schmiede", main.wz2.wand_pos(), WICHTIG.wand)
	var bew: Array = main.prog.get("bew", [])
	if main.hmarkt and not bew.is_empty() and (main.prog.get("hw", []) as Array).is_empty() and main.unlocked_zone >= 2:
		_dazu("helfer", "helfer0", "Stell einen Helfer ein", "Er arbeitet für dich mit", main.hmarkt.preis(bew[0]), "Bank am Lagerfeuer", main.hmarkt.bank_pos(), WICHTIG.helfer)


func spass(id: String) -> bool:
	return id.begins_with("spass_") or id.trim_prefix("bau_") in main.baustellen.SPASS


## vv-mitte: Wünsche nur zum Spaß. Sie stehen klein unter dem Ziel und auf der Holztafel, die Ziel-Karte zeigt weiter das Hauptziel (zielkarte.naechstes)
func _spass() -> void:
	var w: Node = main.funktionen.wuensche if main.funktionen else null
	if w == null or main.draussen == null:
		return
	var bg: Node = main.funktionen.bandgross   # Runde 219: die größere Bühne
	if bg.offen() and bg.darf() and bg.stufe() < bg.STUFEN.size():
		_dazu("spass_buehne", "band", "Eine größere Bühne", "Ein Balken für Fritz' Bauplan", bg.preis(), "Vor der Bühne", main._flat(bg.node.global_position), REST)
	for id in w.offen():
		var e: Array = w.eintrag(id)
		_dazu("spass_" + id, e[5], e[0], e[4], w.preis(id), w.ortsname(e[3]), w.ort(e[3]).origin, FAST_SO_GUT)


## Karten im eigenen Baum im Camp
func _baum() -> void:
	var pos = main.meinbaum.mein_pos() if main.meinbaum else null
	if pos == null:
		return
	for k in main.UPGRADES:
		if main.upg_lock(k) == "":
			var d: Array = main.UPGRADES[k]
			_dazu("upg_%s%d" % [k, main.u(k)], str(d[3]), str(d[1]), str(d[2]), main.upg_price(k), "Dein Baum im Camp", pos, FAST_SO_GUT if k in ["schaerfe", "preis"] else REST)


## Pfeile am Boden (kreise.gd), überall dieselben: selbst Gesuchtes, Lumis Schritt oder das große Ziel. INF = gerade nichts
func weg_ziel(p: Vector3) -> Vector3:
	if main.funktionen and main.funktionen.im_tal(p):   # Runde 219: aus den Tälern führt kein Weg zu Fuß
		return Vector3.INF
	if main.funktionen and main.funktionen.campmitte:  # Update 159: selbst gesucht geht vor
		var such: Vector3 = main.funktionen.campmitte.ziel(p)
		if such != Vector3.INF:
			return such
	if lernt_noch() and main.tutor.ziel != Vector3.INF:  # Runde 217: Lumi hat keine eigene Spur mehr
		return main._flat(main.tutor.ziel) if not main.tutor.weit_weg() else Vector3.INF
	if main.funktionen and main.funktionen.wegvogel.ziel != Vector3.INF:
		return main._flat(main.funktionen.wegvogel.ziel)
	var g: Dictionary = main.hud2.quests.ziel if main.hud2 and main.hud2.quests else {}
	if g.is_empty() or not g.wichtig or g.pos == Vector3.INF:
		var lager := holz_weg() if not lernt_noch() else Vector3.INF
		return lager if lager.distance_to(p) < CAMP_WEG else Vector3.INF
	return main._flat(g.pos)


# ---------------------------------------------------------------- Prüfen (--selftest)

func selbsttest() -> Array:
	var f := []
	var geld: float = main.money
	main.money = 0.0
	rechnen()
	if liste.is_empty():
		f.append("raten: nichts zu verbessern gefunden")
	if moeglich() != 0:
		f.append("raten: ohne Geld geht etwas")
	for e in liste:
		if not (e.pos as Vector3).is_finite() or e.preis <= 0.0 or main.icon_tex(e.icon) == null:
			f.append("raten: %s Ort %s Preis %.1f Bild %s" % [e.id, e.pos, e.preis, e.icon])
	main.money = 1e30
	rechnen()
	if moeglich() < 1 or not top.geht:
		f.append("raten: mit viel Geld geht nichts")
	var lager: int = main.wood_store
	main.wood_store = 0
	rechnen()
	for m in [main.funktionen.badehaus, main.funktionen.taverne]:  # Update 207: ohne Holz im Lager waren sie weg
		if m.node and m.stufen.sperre() == "" and not liste.any(func(e): return e.id.begins_with("haus_" + m.stufen.key)):
			f.append("raten: %s fehlt ohne Holz" % m.stufen.titel)
	for e in liste:
		if e.holz > 0 and (e.geht or e.holz <= main.wood_cap() and (e.fehlt != e.holz or "%" in holz_satz(e))):
			f.append("raten: Holz für %s" % e.id)
	main.wood_store = lager
	main.money = geld
	rechnen()
	return f
