extends "res://zielmodul.gd"
## Update 198: Rekorde und Medaillen für die zwölf großen Spaß-Dinge (mitfahrt.gd und waldwunsch.gd). Neben jedem Ding steht eine Holztafel mit
## dem Rekord, den Namen und drei Haken: Bronze, Silber und Gold hängen dort zum Anschauen. Jede Medaille gibt es einmal, mit einem kleinen Batzen Geld.
## Der Host misst: "zeit" und "runden" laufen, solange es gilt, "kette" zählt, was ohne lange Pause hintereinander klappt, "hoch" ist der beste Wert.
## Stand: prog.spassrek {wo: [Wert, Namen]}

const GLB := "rekord"
## wo: [Art, Text auf der Tafel, Bronze, Silber, Gold, Pause bis zum Ende der Kette in s, Titel]
const DINGE := {
	"wippe": ["hoch", "%d Meter hoch geflogen", 6, 9, 11, 0.0, "Kapi-Wippe"],
	"karussell": ["zeit", "%d Sekunden mit vollem Schwung", 15, 40, 90, 0.0, "Tier-Karussell"],
	"klausi": ["kette", "%d Kopf-Hüpfer am Stück", 1, 3, 6, 40.0, "Klausi"],
	"elefant": ["kette", "%d nasse Treffer am Stück", 3, 6, 12, 30.0, "Riesen-Elefant"],
	"krabbe": ["runden", "%d Runden ohne Pause", 2, 4, 8, 0.0, "Krabbe Ottilie"],
	"blechdrache": ["zeit", "%d Sekunden ganz oben", 15, 40, 90, 0.0, "Blechdrache Funki"],
	"schaukelstuhl": ["zeit", "%d Sekunden mit vollem Schwung", 15, 40, 90, 0.0, "Riesen-Schaukelstuhl"],
	"kettenflieger": ["zeit", "%d Sekunden mit vollem Schwung", 15, 40, 90, 0.0, "Pilz-Kettenflieger"],
	"sumo": ["kette", "%d Siege am Stück", 1, 3, 6, 90.0, "Kapi-Sumo"],
	"riesenrad": ["runden", "%d Runden in einer Fahrt", 1, 3, 6, 0.0, "Goldenes Riesenrad"],
	"sternrakete": ["kette", "%d Flüge am Stück", 1, 3, 5, 75.0, "Rakete Sternschnuppe"],
	"holzriese": ["kette", "%d Tänze am Stück", 1, 3, 6, 40.0, "Holzriese Hugo"],
	"burg": ["hoch", "%d Ritter in einer Zapfenschlacht", 10, 25, 40, 0.0, "Holzburg"],
}
const MEDAILLEN := ["Bronze", "Silber", "Gold"]
## Tafel neben den Dingen im Camp (lokal): [Ort, Drehung]. Draußen steht sie gegenüber vom Holzbrett.
const CAMP := {"wippe": [Vector3(5.2, 0, -4.4), 0.0], "karussell": [Vector3(-4.6, 0, -5.2), 0.0], "klausi": [Vector3(-1.75, 0, 0.55), 0.0], "elefant": [Vector3(-2.6, 0, -3.6), 0.0]}
const TAKT := 0.25
const NAMEN_NAH := 9.0

var takt := 0.0
var laeuft := {}               # Host: wo -> {w: Wert, pause: s, wer: Namen, alt: Winkel}
var tafeln := {}               # wo -> {n, an: Knoten vom Ding, stand}


## Alle haben jede Medaille?
func anzahl() -> int:
	var n := 0
	for wo in DINGE:
		n += stufe(wo)
	return n


func rekord(wo: String) -> int:
	return int(main.prog.get("spassrek", {}).get(wo, [0])[0])


func stufe(wo: String) -> int:
	return _stufe(wo, rekord(wo))


static func _stufe(wo: String, wert: int) -> int:
	return range(3).filter(func(i): return wert >= int(DINGE[wo][2 + i])).size()


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	takt += delta
	if takt < TAKT:
		return
	var dt := takt
	takt = 0.0
	for wo in DINGE:
		var m: Node = fk.get(wo)
		if m.node == null or not m.steht():
			if tafeln.has(wo):
				if is_instance_valid(tafeln[wo].n):
					tafeln[wo].n.queue_free()
				tafeln.erase(wo)
			laeuft.erase(wo)
			continue
		if host():
			_messen(wo, m, dt)
		_tafel(wo, m)


# ---------------------------------------------------------------- Host: messen

func _messen(wo: String, m: Node, dt: float) -> void:
	var art: String = DINGE[wo][0]
	if art == "zeit" or art == "runden":
		var gilt := _gilt(wo, m)
		if not gilt:
			_ende(wo)
			return
		var l: Dictionary = laeuft.get_or_add(wo, {"w": 0.0, "alt": _winkel(m)})
		if art == "zeit":
			l.w += dt
		else:
			l.w += absf(angle_difference(l.alt, _winkel(m))) / TAU
			l.alt = _winkel(m)
		l["wer"] = _namen(m)
	elif laeuft.has(wo):
		laeuft[wo].pause -= dt
		if laeuft[wo].pause <= 0.0:
			_ende(wo)


static func _winkel(m: Node) -> float:
	return float(m.get("winkel")) if m.get("winkel") != null else 0.0


func _gilt(wo: String, m: Node) -> bool:
	if m.gaeste.is_empty():
		return false
	match wo:
		"karussell", "kettenflieger":
			return m.tempo > 0.8
		"krabbe":
			return m.lauf_t > 0.0 or m.tanz_t >= 0.0
		"blechdrache":
			return m.hoehe > m.HOCH * 0.8
		"schaukelstuhl":
			return sqrt(m.neig * m.neig + (m.dreh / m.TAKT) * (m.dreh / m.TAKT)) > m.WEIT * 0.75
	return true


## Host: mitfahrt.gd meldet hier alles, was auf einem Ding passiert
func ereignis(wo: String, was: String, d: Array) -> void:
	if not DINGE.has(wo):
		return
	var m: Node = fk.get(wo)
	match wo + "_" + was:
		"wippe_los":
			_zaehlen(wo, m, floorf(m.hoch()))
			laeuft[wo].pause = 6.0  # erst nach der Landung
		"klausi_huepf", "sternrakete_start":
			_zaehlen(wo, m, 1.0)
		"elefant_nass":
			_zaehlen(wo, m, 1.0)
			laeuft[wo]["traf"] = true
		"elefant_strahl":  # der Strahl davor ging daneben
			if laeuft.has(wo):
				if not laeuft[wo].get("traf", false):
					_ende(wo)
				else:
					laeuft[wo]["traf"] = false
		"holzriese_glied":
			if d[1]:
				_zaehlen(wo, m, 1.0)
		"burg_ende":
			if int(d[0]) > 0:
				_zaehlen(wo, m, float(d[0]))
		"sumo_sieg":
			if m.gaeste.values().any(func(i): return int(i) / 2 == int(d[0])):
				_zaehlen(wo, m, 1.0)
			else:
				_ende(wo)


func _zaehlen(wo: String, m: Node, plus: float) -> void:
	var l: Dictionary = laeuft.get_or_add(wo, {"w": 0.0})
	l.w = plus if DINGE[wo][0] == "hoch" else l.w + plus
	l["pause"] = float(DINGE[wo][5])
	l["wer"] = _namen(m)


## Wer mitfährt. An Klausi und beim Elefanten am Fass sitzt niemand, dann zählt, wer daneben steht.
func _namen(m: Node) -> String:
	var ids: Array = m.gaeste.keys()
	if ids.is_empty():
		for p in main.players_node.get_children():
			if main._flat(p.global_position).distance_to(main._flat(m.node.global_position)) < NAMEN_NAH:
				ids.append(p.peer_id)
	return ", ".join(ids.slice(0, 4).map(func(i): return main._pname(int(i))))


func _ende(wo: String) -> void:
	if not laeuft.has(wo):
		return
	var l: Dictionary = laeuft[wo]
	laeuft.erase(wo)
	var wert := int(l.w)
	var vorher := stufe(wo)
	if wert <= rekord(wo) or l.get("wer", "") == "":
		return
	daten("spassrek")[wo] = [wert, l.wer]
	var neu := _stufe(wo, wert)
	if neu > vorher:
		var g: float = main.zone_value(main.unlocked_zone) * 6.0 * (neu - vorher) * main.lohn_mult()
		main.money += g
		main._send_team(0, "%s: %s-Medaille für %s! +%s Geld" % [DINGE[wo][6], MEDAILLEN[neu - 1], l.wer, main.fmt(g)])
	elif vorher > 0:
		main._send_team(0, "%s: neuer Rekord von %s!" % [DINGE[wo][6], l.wer])
	else:
		main.sync_prog.rpc(main.prog)
	feiern.rpc(wo, neu)


@rpc("authority", "call_local", "reliable")
func feiern(wo: String, neu: int) -> void:
	if headless or not tafeln.has(wo) or not is_instance_valid(tafeln[wo].n):
		return
	var p: Vector3 = tafeln[wo].n.global_position + Vector3(0, 2.4, 0)
	main.play_sfx("fanfare", p, -4.0, 1.1)
	if neu > 0:
		main.confetti_at(p)


# ---------------------------------------------------------------- Tafel

func _tafel(wo: String, m: Node) -> void:
	var stand := str(main.prog.get("spassrek", {}).get(wo, []))
	if tafeln.has(wo) and is_instance_valid(tafeln[wo].n):
		if tafeln[wo].stand == stand:
			return
		tafeln[wo].n.queue_free()
	var n := Node3D.new()
	n.name = "RekordTafel"
	if CAMP.has(wo):
		n.transform = Transform3D(Basis(Vector3.UP, CAMP[wo][1]), CAMP[wo][0])
	else:
		var r: float = m.radius()
		n.position = Vector3(r * 0.42, 0, 0.6 - r)
	if wo == "klausi":
		n.scale = Vector3.ONE * 0.75
	m.node.add_child(n)
	tafeln[wo] = {"n": n, "stand": stand}
	fk.kollision(n, [[Vector3(1.5, 2.2, 0.25), Vector3(0, 1.1, 0)]])
	if headless:
		return
	fk.teil(n, GLB, "RekordTafel", Vector3.ZERO).visibility_range_end = 90.0
	var hell := Color(1.0, 0.95, 0.8)
	var w := rekord(wo)
	main.baustellen._schrift(n, "REKORD", Vector3(0, 1.7, -0.045), 1.2, 0.15, Color(1.0, 0.8, 0.3))
	if w > 0:
		main.baustellen._schrift(n, fk.wuensche._zwei_zeilen(tr(DINGE[wo][1]) % w), Vector3(0, 1.45, -0.045), 1.2, 0.3, hell)
		main.baustellen._schrift(n, str(main.prog.spassrek[wo][1]), Vector3(0, 1.18, -0.045), 1.2, 0.15, Color(0.75, 0.92, 0.55))
	else:
		main.baustellen._schrift(n, "Wer schafft\nden ersten?", Vector3(0, 1.4, -0.045), 1.2, 0.36, hell)
	for i in 3:
		var x := 0.4 - 0.4 * i
		if stufe(wo) > i:
			fk.teil(n, GLB, "Rekord" + MEDAILLEN[i], Vector3(x, 0.74, -0.09)).visibility_range_end = 60.0
		else:
			main.baustellen._schrift(n, str(DINGE[wo][2 + i]), Vector3(x, 0.74, -0.075), 0.2, 0.15, Color(0.8, 0.65, 0.45))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt: Variant = main.prog.get("spassrek")
	var geld: float = main.money
	main.prog["spassrek"] = {}
	laeuft = {"sumo": {"w": 3.0, "pause": 0.1, "wer": "Mia"}, "karussell": {"w": 44.6, "wer": "Ben"}}
	_ende("sumo")
	_ende("karussell")
	if rekord("sumo") != 3 or stufe("sumo") != 2 or rekord("karussell") != 44 or anzahl() != 4 or main.money <= geld:
		f.append("spassrekorde %s" % [main.prog.spassrek])
	geld = main.money
	laeuft = {"sumo": {"w": 2.0, "wer": "Ben"}}
	_ende("sumo")
	if rekord("sumo") != 3 or main.money != geld:
		f.append("spassrekorde schlechter zählt")
	for wo in DINGE:
		if fk.get(wo) == null or not (DINGE[wo][2] < DINGE[wo][3] and DINGE[wo][3] < DINGE[wo][4]):
			f.append("spassrekorde " + wo)
	laeuft = {}
	main.prog.erase("spassrek")
	if alt != null:
		main.prog["spassrek"] = alt
	return f


func posen() -> void:
	main.shot_posen.append(["rekordtafel", func():
		main.prog["spassrek"] = {"karussell": [44, "Mia, Ben"], "wippe": [6, "Lena"], "elefant": [12, "Tom"]}
		main.unlocked_zone = 12
		var k: Node3D = fk.karussell.node
		if k:
			main._pose(k.global_transform * Vector3(-5.6, 0.2, -10.0), k.global_transform * Vector3(-3.6, 1.6, 0), 0.0)])
