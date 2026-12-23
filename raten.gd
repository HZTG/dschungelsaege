extends Node
## Was kann oder soll ich als Nächstes verbessern? (Adrian: "immer irgendwie erinnern oder zeigen was man upgraden kann oder soll")
## Rechnet zweimal je Sekunde aus, was alles zu kaufen ist, und merkt sich eine Empfehlung (top).
## Angezeigt wird sie an vier Stellen: Karte rechts (hud2._quests), Pfeile am Boden im Camp (kreise._pfeile),
## Liste auf der Holztafel (holztafel._besser) und eine kurze Erinnerung, sobald das Geld reicht (_erinnern).

const RUHE_S := 90.0          # so lange Ruhe zwischen zwei Erinnerungen
const NOCHMAL_S := 240.0      # dieselbe Sache frühestens nach so langer Zeit wieder
const CAMP_WEG := 75.0        # Pfeile am Boden nur so nah am Ziel
const WICHTIG := {"tool": 3.0, "bau": 2.5, "mill": 2.0, "weapon": 1.5, "bag": 1.5, "ausbau": 1.5}
const FAST_SO_GUT := 1.0      # Karten im Baum: Schaden und Holzpreis
const REST := 0.5

var main: Node
var liste: Array = []         # [{id, icon, name, text, preis, ort, pos, geht, wert}], das Beste zuerst
var top := {}                 # liste[0] oder leer
var acc := 0.0
var ruhe := 30.0              # nach dem Laden erst einmal nichts sagen
var gesagt := {}              # id -> Sekunden bis zur nächsten Erinnerung


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null:
		return
	ruhe -= delta
	acc += delta
	if acc < 0.5:
		return
	for k in gesagt.keys():
		gesagt[k] -= acc
	acc = 0.0
	rechnen()
	_erinnern()


func moeglich() -> int:
	return liste.filter(func(e): return e.geht).size()


func lernt_noch() -> bool:
	return main.tutor and not main.tutor.fertig()


func rechnen() -> void:
	liste.clear()
	_werkzeug()
	_stationen()
	_plaetze()
	_baum()
	# Was geht, zuerst das Wichtigste. Sonst das, was am schnellsten etwas bringt.
	liste.sort_custom(func(a, b):
		if a.geht != b.geht:
			return a.geht
		if a.geht and a.wert != b.wert:
			return a.wert > b.wert
		return a.preis / a.wert < b.preis / b.wert)
	top = liste[0] if not liste.is_empty() else {}


func _dazu(id: String, icon: String, name: String, text: String, preis: float, ort: String, pos: Vector3, wert := REST, holz_da := true) -> void:
	liste.append({"id": id, "icon": icon, "name": name, "text": text, "preis": preis, "ort": ort, "pos": pos, "geht": main.money >= preis and holz_da, "wert": wert})


func _station(st: String) -> Vector3:
	return Vector3.INF if main.baustellen.zu(st) else main.station_pos.get(st, Vector3.INF)


func _werkzeug() -> void:
	var pos := _station("schmiede")
	if pos == Vector3.INF:
		return
	if main.schmiede2.sperre("tool") == "":
		var axt: String = main.tool_kauf_name()
		_dazu("tool%d" % main.tool_level, main._shop_icon("tool"), axt if ":" in axt else "Axt: %s" % axt, "Schaden %s auf %s" % [main.fmt(main.tool_dmg()), main.fmt(main.tool_dmg_naechst())], main.tool_price(), "Schmiede", pos, WICHTIG.tool)
	if main.schmiede2.sperre("weapon") == "":
		_dazu("weapon%d" % main.weapon_level, main._shop_icon("weapon"), main.schmiede2.name_von("weapon"), "Neue Waffe", float(main.WEAPONS[main.weapon_level].price) * main.geld_s(), "Schmiede", pos, WICHTIG.weapon)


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
	pos = _station("erfinder")
	if pos == Vector3.INF:
		return
	for st in main.stationen.KAT_ST:
		if main.stationen.ausbau_lock(st) != "":
			continue
		var n: int = main.stationen.stufe(st) + 1
		var holz: int = main.stationen.ST_HOLZ[n]
		_dazu("ausbau_%s%d" % [st, n], "st_werkstatt" if st == "garage" else "st_" + st, "%s ausbauen" % main.BUILDINGS[st].name, "Braucht %d Holz im Lager" % holz, main.stationen.ausbau_preis(st), "Baumeister-Hütte", pos, WICHTIG.ausbau, main.wood_store >= holz)


func _plaetze() -> void:
	for k in main.baustellen.BAU:
		var d: Array = main.baustellen.BAU[k]
		if int(d[1]) > main.unlocked_zone or main.baustellen.steht(k) or main.baustellen.offen().has(k):
			continue
		_dazu("bau_" + k, "st_huette", "%s bauen" % d[0], d[4], main.baustellen.preis(k), "Bauplatz", main.baustellen.tafel_ort(k), WICHTIG.bau)


## Karten im eigenen Baum im Camp
func _baum() -> void:
	var pos = main.meinbaum.mein_pos() if main.meinbaum else null
	if pos == null:
		return
	for k in main.UPGRADES:
		if main.upg_lock(k) == "":
			var d: Array = main.UPGRADES[k]
			_dazu("upg_%s%d" % [k, main.u(k)], str(d[3]), str(d[1]), str(d[2]), main.upg_price(k), "Dein Baum im Camp", pos, FAST_SO_GUT if k in ["schaerfe", "preis"] else REST)


func _erinnern() -> void:
	if top.is_empty() or not top.geht or ruhe > 0.0 or main.overlay_kind != "" or lernt_noch() or float(gesagt.get(top.id, 0.0)) > 0.0:
		return
	ruhe = RUHE_S
	gesagt[top.id] = NOCHMAL_S
	main.play_sfx("pling", null, -8.0, 1.1)
	main.notify_local("Dafür reicht dein Geld: %s. Hier geht das: %s." % [tr(top.name), tr(top.ort)])


## Ziel für die Pfeile am Boden: nur im Camp und nur, wenn man es bezahlen kann
func weg_ziel(p: Vector3) -> Vector3:
	if top.is_empty() or not top.geht or lernt_noch():
		return Vector3.INF
	var z: Vector3 = main._flat(top.pos)
	return z if z.distance_to(p) < CAMP_WEG else Vector3.INF


## Karte für die Aufgaben-Liste rechts (Format siehe hud2._quests), leer = alles gekauft
func karte() -> Array:
	if top.is_empty() or lernt_noch():
		return []
	var mehr := moeglich() - 1
	if top.geht:
		return [top.icon, "Jetzt verbessern!", "%s · %s" % [tr(top.name), tr(top.ort)] + ("" if mehr < 1 else " · " + tr("%d weitere") % mehr), 1.0, top.pos, top.ort, true]
	return [top.icon, "Spar auf: %s" % tr(top.name), "%s von %s Geld · %s" % [main.fmt(main.money), main.fmt(top.preis), tr(top.ort)], clampf(main.money / maxf(1.0, top.preis), 0.0, 1.0), Vector3.INF, "", false]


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
	if moeglich() < 1 or not top.geht or (not lernt_noch() and karte().size() != 7):
		f.append("raten: mit viel Geld geht nichts")
	main.money = geld
	rechnen()
	return f
