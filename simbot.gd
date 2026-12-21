extends Node
## Prüf-Spieler (--simbot=STUNDEN, Adrian: "gründlich testen"): spielt ein neues Spiel im Zeitraffer mit den echten
## Regeln des Hosts. Er hackt über main.req_chop (alle Boni, Krit, Meisterschaft, Level, Aufträge), sammelt die echten
## Stämme ein, läuft zum nächsten Verkaufspunkt (Laufzeit = Weg / Tempo), verkauft über main.req_sell, stellt Helfer
## ein, kauft Werkzeug, Rucksack, Mühle, Upgrades, Stations-Ausbau und Zonen, fällt Wächter und verteilt Werte-Punkte.
## Er druckt jede Spielstunde eine Zeile "SIMBOT" und bei jeder neuen Zone "SIMBOT ZONE".
## Nicht drin: Früchte/Buffs essen, Minispiele, Fabrik, Schubkarre, Expeditionen, Prestige (Grenzen der Messung).

var main: Node
var stunden := 10.0
var aktiv := false
var uhr := 0.0
var warte := 0.0
var zustand := "suchen"
var ziel := -1
var ziel_pos := Vector3.ZERO
var schlag_t := 0.0
var schlaege := 0
var schlaege_liste: Array = []
var listen := {}      # Zone -> Array der Baum-Indizes, nah an der Mitte zuerst
var zeiger := {}
var lager_noetig := 0
var std_naechste := 3600.0
var geld_alt := 0.0
var verkauf_std := 0.0
var sonst_std := 0.0
var zone_alt := 1
var waechter_id := -1
var letzter_ort := Vector3.ZERO
const KRIT := 0.3       # so oft trifft ein guter Spieler den leuchtenden Ring
const TIME_SCALE := 25.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--simbot="):
			stunden = float(a.substr(9))


func _process(delta: float) -> void:
	if not aktiv:
		if main.in_game and main.local_player and not main.prog.is_empty():
			aktiv = true
			Engine.time_scale = TIME_SCALE
			Engine.max_physics_steps_per_frame = 16
			geld_alt = main.money
			zone_alt = main.unlocked_zone
			letzter_ort = main._flat(main.station_pos.muehle)
			print("SIMBOT start geld=%s zone=%d" % [main.fmt(main.money), main.unlocked_zone])
		return
	uhr += delta
	_buchen()
	if main.unlocked_zone != zone_alt:
		zone_alt = main.unlocked_zone
		print("SIMBOT ZONE %d nach %.2f Std (lvl %d, werkzeug %d %s, rucksack %d)" % [zone_alt, uhr / 3600.0, int(main.prog.get("lvl", 0)), main.tool_level, main.TOOL_TIERS[main.tool_tier()].name, main.bag_cap(1)])
	if uhr >= std_naechste:
		_bericht()
		std_naechste += 3600.0
	if uhr >= stunden * 3600.0:
		print("SIMBOT ende nach %.1f Std" % (uhr / 3600.0))
		Engine.time_scale = 1.0
		get_tree().quit()
		return
	if warte > 0.0:
		warte -= delta
		return
	match zustand:
		"suchen":
			_suchen()
		"hacken":
			_hacken(delta)
		"sammeln":
			_sammeln()
		"waechter":
			_waechter(delta)


## Geld, das nicht vom Verkauf kommt (Helfer, Aufträge, Level-Geschenke ...)
func _buchen() -> void:
	var d: float = main.money - geld_alt
	if d > 0.0:
		sonst_std += d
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


func _suchen() -> void:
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
		warte = 60.0
		return
	ziel = l[k]
	ziel_pos = main.tree_pos(ziel)
	var weg: Vector3 = letzter_ort - ziel_pos
	var stand: Vector3 = ziel_pos + (weg.normalized() if weg.length() > 0.1 else Vector3.BACK) * (main.tree_r(ziel) + 1.0)
	warte = letzter_ort.distance_to(stand) / _tempo()
	_spieler().global_position = stand + Vector3(0, 1, 0)
	letzter_ort = stand
	schlaege = 0
	schlag_t = 0.0
	zustand = "hacken"


func _hacken(delta: float) -> void:
	_spieler().global_position = letzter_ort + Vector3(0, 1, 0)
	if main.t_state[ziel] != 0:
		schlaege_liste.append(schlaege)
		warte = main.fall_time(ziel) + 2.0
		zustand = "sammeln"
		return
	schlag_t -= delta
	if schlag_t > 0.0:
		return
	schlag_t = main.tool_cd()
	main.last_hit[1] = 0
	main.req_chop(ziel, randf() < KRIT)
	schlaege += 1


func _sammeln() -> void:
	for id in main.drops.keys():
		var d: Dictionary = main.drops[id]
		if d.type == "holz" and is_instance_valid(d.node) and main._flat(d.node.global_position).distance_to(ziel_pos) < 16.0:
			main._server_take(1, id)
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
	warte = bd / _tempo() + 4.0
	_spieler().global_position = best + Vector3(0, 1, 0)
	if lager_noetig > 0:  # für den Stations-Ausbau: diese Ladung ins Holzlager
		main.wood_store += int(main.carry.get(1, 0))
		lager_noetig -= int(main.carry.get(1, 0))
		main._set_carry_list(1, [])
	else:
		_buchen()
		var vor: float = main.money
		main.req_sell()
		verkauf_std += main.money - vor
		geld_alt = main.money
	letzter_ort = best
	_kaufen()


func _kaufen() -> void:
	_aexte()
	for st in ["kraft", "haendler", "tragen"]:
		while main.pstat_free(1) > 0 and main.ps(1, st) < 30:
			main.req_stat(st)
	for _n in 40:
		var opt := _optionen()
		if opt.is_empty():
			return
		opt.sort_custom(func(a, b): return a[0] < b[0])
		var o: Array = opt[0]
		if main.money < float(o[0]):
			return
		var vor: float = main.money
		(o[1] as Callable).call()
		if main.money >= vor:
			return  # ging nicht (eine Sperre, die der Prüf-Spieler nicht kennt)
		geld_alt = main.money


func _optionen() -> Array:
	var o: Array = []
	var cap: int = main.up_cap()
	if main.tool_ziel(main.tool_level) <= cap:  # Schleifen / Veredeln / neue Axt: der ganze Sprung muss passen
		if main.tool_ziel(main.tool_level) >= main.sbau.STUFE and not main.sbau.fertig():
			var s: Dictionary = main.prog.get("saege", {})
			s["an"] = true  # Kettensäge zusammenbauen (die Teile-Suche zählt hier nicht als Zeit)
			main.prog["saege"] = s
			print("SIMBOT %.1f Std: Kettensäge gebaut (ohne Teile-Suche)" % (uhr / 3600.0))
		o.append([main.tool_price(), func(): main.req_buy("tool")])
	if main.bag_level < cap:
		o.append([main.bag_price(), func(): main.req_buy("bag")])
	if main.mill_level < cap:
		o.append([main.mill_price(), func(): main.req_buy("mill")])
	var nz: int = main.unlocked_zone + 1
	if nz <= main.MAX_ZONE:
		if main.lvl_fehlt(nz) > 0:
			pass  # Update 115: erst das Level
		elif main.waechter.blockiert(nz):
			if waechter_id < 0:  # Update 117: Wächter-Zonen kosten kein Geld, gleich hin
				waechter_id = main.waechter._waechter_id()
		else:
			o.append([main.zone_kosten(nz), func(): main.req_buy("zone")])
	for k in main.UPGRADES:
		if main.upg_lock(k) == "":
			o.append([main.upg_price(k), func(): main.req_upg(k)])
	for st in main.stationen.KAT_ST:
		if main.stationen.ausbau_lock(st) == "":
			var h: int = main.stationen.ST_HOLZ[main.stationen.stufe(st) + 1]
			if main.wood_store < h:
				lager_noetig = maxi(lager_noetig, h - main.wood_store)
			else:
				o.append([main.stationen.ausbau_preis(st), func(): main.stationen.req_ausbau(st)])
	var hm = main.hmarkt
	if hm and hm.crew().size() < hm.plaetze() and not main.prog.get("bew", []).is_empty():
		o.append([hm.preis(main.prog.bew[0]), func(): hm.req_hire(0)])
	return o


func _waechter(delta: float) -> void:
	if waechter_id < 0 or not main.specials.has(waechter_id) or float(main.specials[waechter_id].hp) <= 0.0:
		if waechter_id >= 0:
			print("SIMBOT %.2f Std: Wächter vor Zone %d gefällt" % [uhr / 3600.0, main.unlocked_zone + 1])
		waechter_id = -1
		zustand = "suchen"
		return
	var ziel_id := waechter_id
	var kn: Array = main.waechter.knoten_ids()  # Update 117: erst die Wurzel-Knoten, dann der Stamm
	if not kn.is_empty():
		ziel_id = int(kn[0])
	var s: Dictionary = main.specials[ziel_id]
	var stand: Vector3 = main._flat(s.pos) + Vector3(float(s.r) + 1.5, 0, 0)
	if letzter_ort.distance_to(stand) > 3.0:
		warte = letzter_ort.distance_to(stand) / _tempo()
		letzter_ort = stand
		return
	_spieler().global_position = stand + Vector3(0, 1, 0)
	schlag_t -= delta
	if schlag_t > 0.0:
		return
	schlag_t = main.tool_cd()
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
	schlaege_liste.clear()
	verkauf_std = 0.0
	sonst_std = 0.0


## Update 115: beste Axt in die Hand, schwache zerlegen, ausgerüstete verbessern (Takt 0.7)
func _aexte() -> void:
	var b = main.beute
	var pn: String = main._pname(1)
	var liste: Array = b.aexte_von(pn)
	if liste.is_empty():
		return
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
