extends "res://ort7.gd"
## Ruhmeshalle (ab Zone 11): Säulenhalle mit den ECHTEN Team-Rekorden. Sechs Sockel mit Figur, Tafel und Name:
## Combo, Domino, Verkauf (main.prog.rek), größter Baum, meiste Bäume, meistes Holz (main.stats, wie die Rangtafel).
## In der Mitte dreht sich die goldene Statue des besten Holzfällers. Fällt ein Rekord, springt die Figur, Konfetti,
## und der neue Rekordhalter ist 10 Minuten "Berühmt": +8 % Schaden (dazu ein kleines Preisgeld fürs Team).
## [E]: alle Rekorde groß, mit den Vorgängern. Daten: main.prog.ruhm {k: {v, von, vor: [[v, von], ...]}}

const KEYS := ["combo", "domino", "verkauf", "gross", "baeume", "holz"]
const NAMEN := {"combo": "Längste Combo", "domino": "Größter Domino", "verkauf": "Bester Verkauf", "gross": "Größter Baum", "baeume": "Meiste Bäume", "holz": "Meistes Holz"}
const SAMMEL := ["baeume", "holz"]   # wachsen immer: gefeiert wird nur, wenn ein anderer vorne liegt
const RUHE := 120.0                  # Sekunden Pause zwischen zwei Feiern desselben Rekords
const RUHM_SEK := 600.0
const BILD := {"combo": "tool6", "domino": "ent", "verkauf": "item_gold", "gross": "st_gbaum", "baeume": "tool2", "holz": "st_holzlager"}

var figuren := {}
var tafeln := {}
var statue: Node3D
var st_name: Label3D
var sig := ""
var acc := 0.0
var tick := 0.0
var sprung := {}             # k -> Restzeit
var gefeiert := {}           # Host: k -> Zeit


func _init() -> void:
	ab = 11
	titel = "Ruhmeshalle"
	neu_text = "Hier stehen eure Rekorde. Wer einen bricht, wird berühmt."
	icon = "st_trophaeen"
	PLATZ = AABB(Vector3(-4.6, 0.1, -3.2), Vector3(9.2, 6.0, 5.9))


func _ort() -> void:
	fk.teil(node, "spassviertel", "Ruhmeshalle", Vector3.ZERO)  # art/spassviertel.py
	schild("RUHMESHALLE", Vector3(0, 3.84, -2.24), 50, Color(1, 0.9, 0.62))
	for i in KEYS.size():
		var x := 3.0 - i * 1.2
		figuren[KEYS[i]] = teil("Ruhm_" + KEYS[i], Vector3(x, 1.345, 1.45))
		var l := schild("", Vector3(x, 2.62, 1.925), 24)
		l.width = 200
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tafeln[KEYS[i]] = l
		schild(NAMEN[KEYS[i]].replace(" ", "\n"), Vector3(x, 0.86, 1.10), 14)
	laterne(Vector3(0, 3.5, 0.3), 8.0)
	if not headless:
		for s in [-1, 1]:  # Runde 210: in den Schalen brennt ein echtes Feuer statt eines weißen Klumpens
			var f: CPUParticles3D = main.Rauch.flammen(5, 0.62, 0.1)
			f.position = Vector3(s * 1.8, 0.92, -2.72)
			f.visibility_range_end = 60.0
			node.add_child(f)
	statue = teil("RuhmStatue", Vector3(0, 1.05, -0.55))
	st_name = schild("", Vector3(0, 0.72, -1.365), 22, Color(1, 0.9, 0.62))
	fk.kollision(node, [[Vector3(8.4, 0.32, 5.2), Vector3(0, 0.16, 0)], [Vector3(3.0, 0.16, 0.5), Vector3(0, 0.08, -2.72)], [Vector3(7.8, 3.6, 0.36), Vector3(0, 2.0, 2.2)], [Vector3(0.36, 3.6, 1.8), Vector3(-3.8, 2.0, 1.3)], [Vector3(0.36, 3.6, 1.8), Vector3(3.8, 2.0, 1.3)],
		[Vector3(7.0, 1.4, 0.8), Vector3(0, 0.9, 1.45)], [Vector3(1.7, 3.0, 1.7), Vector3(0, 1.6, -0.55)], [Vector3(0.5, 3.4, 0.5), Vector3(-3.75, 2.0, -2.0)], [Vector3(0.5, 3.4, 0.5), Vector3(-1.9, 2.0, -2.0)], [Vector3(0.5, 3.4, 0.5), Vector3(1.9, 2.0, -2.0)], [Vector3(0.5, 3.4, 0.5), Vector3(3.75, 2.0, -2.0)]])


## aktueller Rekord: [Wert, Name] (Wert 0 = noch keiner)
func rekord(k: String) -> Array:
	if main.RECORDS.has(k):
		var r: Array = main.prog.get("rek", {}).get(k, [0.0, ""])
		return [float(r[0]), str(r[1])]
	var best := [0.0, ""]
	for n in main.stats:
		if not str(n).begins_with("_") and float(main.stats[n].get(k, 0.0)) > float(best[0]):
			best = [float(main.stats[n].get(k, 0.0)), str(n)]
	return best


func wert(k: String, v: float) -> String:
	match k:
		"verkauf":
			return main.fmt(v) + " Geld"
		"gross":
			return ("%.1f m" % v).replace(".", ",")
		"combo":
			return "%d Schläge" % int(v)
		"holz":
			return main.fmt(v) + " Stämme"
	return main.fmt(v) + " Bäume"


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	tick -= delta
	if tick > 0.0:
		return
	tick = 2.0
	for k in KEYS:
		pruefen(k, true)


## Rekord vergleichen und merken. true = wurde gefeiert
func pruefen(k: String, fx: bool) -> bool:
	var r := rekord(k)
	if float(r[0]) <= 0.0:
		return false
	var h := daten("ruhm")
	if not h.has(k):  # beim ersten Mal still übernehmen
		h[k] = {"v": r[0], "von": r[1], "vor": []}
		if fx:
			main.sync_prog.rpc(main.prog)
		return false
	var alt: Dictionary = h[k]
	if float(r[0]) <= float(alt.v):
		return false
	if k in SAMMEL and str(alt.von) == str(r[1]):
		alt["v"] = r[0]
		return false
	if t() - float(gefeiert.get(k, -9999.0)) < RUHE:  # eine laufende Combo bricht den Rekord bei jedem Schlag: später feiern
		return false
	gefeiert[k] = t()
	var vor: Array = alt.get("vor", [])
	vor.push_front([alt.v, alt.von])
	h[k] = {"v": r[0], "von": r[1], "vor": vor.slice(0, 3)}
	if fx:
		var geld: float = fk.preis(8.0)
		main.money += geld
		for p in main.players_node.get_children():
			if str(p.player_name) == str(r[1]):
				fk.buff(int(p.peer_id), "ruhm", RUHM_SEK)
		main._send_team(0, "RUHMESHALLE: %s hält jetzt den Rekord \"%s\" mit %s! Preisgeld: +%s" % [r[1], NAMEN[k], wert(k, float(r[0])), main.fmt(geld)])
		ruhm_fx.rpc(k)
	return true


@rpc("authority", "call_local", "reliable")
func ruhm_fx(k: String) -> void:
	if headless or node == null or not figuren.has(k):
		return
	sprung[k] = 6.0
	if fk.nah(node, NAH):
		main.play_sfx("fanfare", welt(figuren[k].position), 0.0)
		main.confetti_at(welt(figuren[k].position + Vector3(0, 0.6, -0.4)))


# ---------------------------------------------------------------- Bewegung

func _nah(delta: float) -> void:
	statue.rotation.y += delta * 0.25
	for k in sprung.keys():
		sprung[k] = float(sprung[k]) - delta
		var fn: Node3D = figuren[k]
		fn.position.y = 1.345 + absf(sin(float(sprung[k]) * 5.0)) * 0.22
		fn.rotation.y += delta * 6.0
		if float(sprung[k]) <= 0.0:
			fn.position.y = 1.345
			sprung.erase(k)
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		_auffrischen()
	if _ziel():
		var s := "[b]Ruhmeshalle[/b]\n"
		for k in KEYS:
			var r := rekord(k)
			s += "%s: %s\n" % [NAMEN[k], "[b]%s[/b] (%s)" % [wert(k, float(r[0])), str(r[1])] if float(r[0]) > 0.0 else "noch keiner"]
		fk.karte(welt(Vector3(2.6, 2.6, -1.0)), icon, s + "[color=#6b4a1e]Rekord brechen: 10 Minuten berühmt, +8 % Schaden.[/color]")


func _auffrischen() -> void:
	var s := ""
	for k in KEYS:
		s += str(rekord(k))
	if s == sig:
		return
	sig = s
	for k in KEYS:
		var r := rekord(k)
		(figuren[k] as Node3D).visible = float(r[0]) > 0.0
		(tafeln[k] as Label3D).text = "%s\n%s" % [wert(k, float(r[0])), str(r[1]).left(14)] if float(r[0]) > 0.0 else "noch\nkeiner"
	var b := rekord("holz")
	st_name.text = str(b[1]).left(16) if str(b[1]) != "" else "Wer wird es?"


func _ziel() -> bool:
	return node != null and fk.schaut(welt(Vector3(0, 1.8, 0.4)), 8.0, 0.86)


func target(_pos: Vector3) -> Array:
	return ["ruhm"] if _ziel() else []


func prompt(_t: Array) -> String:
	return "[E] Alle Rekorde ansehen"


func use(_t: Array) -> void:
	auf()


func fuellen() -> void:
	kopf("RUHMESHALLE", "st_trophaeen", "Die besten Rekorde eures Teams.")
	var ra: GridContainer = main.guistil.raster(main.overlay_body)
	for k in KEYS:
		var r := rekord(k)
		var s := "Noch keiner. Wer ist der Erste?"
		if float(r[0]) > 0.0:
			s = "[b]%s[/b] von %s" % [wert(k, float(r[0])), str(r[1]).replace("[", "(")]
			var vor: Array = main.prog.get("ruhm", {}).get(k, {}).get("vor", [])
			if not vor.is_empty():
				s += "\n[color=#6b4a1e]davor: %s (%s)[/color]" % [wert(k, float(vor[0][0])), str(vor[0][1]).replace("[", "(")]
		main.guistil.kachel(ra, BILD[k], Color(1.0, 0.8, 0.35), NAMEN[k], s, [], "card" if float(r[0]) > 0.0 else "card_off")


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("ruhm", null)
	var rek = main.prog.get("rek", {}).duplicate(true)
	var st: Dictionary = main.stats.duplicate(true)
	main.prog["ruhm"] = {}
	gefeiert.clear()
	main.prog["rek"] = {"domino": [5, "A"]}
	main.stats = {"A": {"baeume": 10, "gross": 9.0}, "B": {"baeume": 8}, "_t": {"baeume": 999}}
	if pruefen("domino", false) or pruefen("baeume", false) or pruefen("combo", false):
		f.append("ruhm still")
	main.prog.rek.domino = [7, "B"]
	main.stats.A.baeume = 12
	if not pruefen("domino", false) or pruefen("baeume", false) or str(main.prog.ruhm.domino.vor[0][1]) != "A":
		f.append("ruhm domino %s" % str(main.prog.ruhm))
	main.prog.rek.domino = [8, "B"]
	main.stats.B.baeume = 20
	if pruefen("domino", false) or not pruefen("baeume", false):  # gleich nochmal: Ruhe. Neuer Spitzenreiter: feiern
		f.append("ruhm ruhe")
	gefeiert.clear()
	main.stats = st
	main.prog["rek"] = rek
	if alt == null:
		main.prog.erase("ruhm")
	else:
		main.prog["ruhm"] = alt
	return f


func posen() -> void:
	pose("ruhmeshalle", Vector3(0, 0.5, -9.0), Vector3(0, 2.6, 0), 0.05, func():
		main.day_time = 0.4
		main.prog["rek"] = {"combo": [37, "Timo"], "domino": [9, "Lena"], "verkauf": [12800.0, "Timo"]}
		main.stats = {"Timo": {"holz": 4210, "baeume": 812, "gross": 21.4}, "Lena": {"holz": 2100, "baeume": 933, "gross": 18.0}}
		main.prog["ruhm"] = {"domino": {"v": 9, "von": "Lena", "vor": [[7, "Timo"], [4, "Tom"]]}})
	pose("ruhm_statue", Vector3(0.7, 0.9, -4.3), Vector3(0, 2.1, -0.55), 0.0, func(): main.day_time = 0.45)
	pose("ruhm_innen", Vector3(1.4, 0.8, -2.3), Vector3(0.9, 1.8, 1.6), 0.0, func(): main.day_time = 0.95)
	main.shot_posen.append(["ruhm_fenster", func(): auf()])
