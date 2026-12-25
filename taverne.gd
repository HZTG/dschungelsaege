extends Node
## Update 125 Taverne & Dorf: das Gasthaus des Dorfes mit Biergarten davor.
## - Wirt Bruno hinterm Tresen. Drei Getränke stehen auf dem Tresen, [E] bestellen: lange Boni (15 bis 25 Minuten).
##   Wirts-Spezial gibt es nur abends.
## - Gäste an den Stehtischen: tagsüber wenige, abends ist es voll, Musik spielt, alle wippen im Takt, Lichter brennen.
## - Dorf-Aufträge: drei Gäste haben kleine Wünsche (bringen, fotografieren, spenden, Kapi füttern, ernten).
##   Erledigt gibt es Geld und Ruf. Je 5 Ruf halten die Getränke 10 % länger (bis +50 %).
## Daten: main.prog.taverne {ruf, tag, auftraege: [{gast, art, was, n, fertig}]}.

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const PLATZ := AABB(Vector3(-5.2, 0.1, -9.6), Vector3(10.4, 6.2, 17.0))  # Haus + Biergarten + Platz davor
const DRINKS := [
	{"key": "punsch", "name": "Kokos-Punsch", "info": "+12 % Schaden", "preis": 4.0, "sek": 900.0, "frucht": "Kokos"},
	{"key": "limo", "name": "Bananen-Limo", "info": "+12 % schneller laufen", "preis": 4.0, "sek": 900.0, "frucht": "Banane"},
	{"key": "spezial", "name": "Wirts-Spezial", "info": "+10 % Schaden und Tempo, nur abends", "preis": 9.0, "sek": 1500.0, "frucht": "Melone"},
]
const TRESEN := Vector3(-2.4, 0, -1.6)
const WIRT := Vector3(-2.4, 0, -0.75)
const TISCHE := [Vector3(1.6, 0, -3.0), Vector3(-1.4, 0, -5.4), Vector3(2.4, 0, -6.6)]
const BUEHNE := Vector3(-3.6, 0, -7.0)
const GLB := "spassviertel"                 # art/spassviertel.py
const RIESENKRUG := Vector3(3.0, 0, -1.05)  # steht rechts neben der Tür
const TOR := Vector3(0, 0, -8.95)
const NAMEN := ["Horst", "Hilde", "Pablo", "Greta", "Kalle", "Mia", "Udo", "Lotte"]
const FIGUREN := [["kunden", "Kunde0"], ["helfer", "Helfer1"], ["kunden", "Kunde1"], ["helfer", "Helfer4"], ["kunden", "Kunde3"], ["helfer", "Helfer6"], ["kunden", "Kunde4"], ["helfer", "Helfer2"]]
const BRING := {"banane": [2, 5], "kokos": [2, 4], "melone": [1, 3], "harz": [3, 6], "pilz": [2, 4], "fisch": [1, 3]}
const MOTIVE := {"affe": "einem Affen", "baum": "einem Baum", "freund": "einem Freund", "kapi": "einem Kapi", "tier": "einem Begleiter-Tier"}
const AUFTRAG_ARTEN := ["bring", "bring", "foto", "spende", "kapi", "ernte"]
const RUF_JE := 5
const MELODIE := [0, 0, 7, 5, 4, 0, -3, 0, 5, 5, 9, 7, 4, 2, -5, 0]

var node: Node3D
var innen: Node3D
var wirt: Dictionary = {}
var gaeste: Array = []        # [{n, k, blase, ruf, i, platz, ry}]
var musiker: Dictionary = {}
var lichter: Array = []
var drinks_n: Array = []
var platz_t := 0.0
var platziert := 0
var takt_t := 0.0
var takt_i := 0
var sig := ""


func tav() -> Dictionary:
	var t: Dictionary = main.prog.get("taverne", {})
	if not t.has("ruf"):
		t["ruf"] = 0
	if not t.has("auftraege") or multiplayer.is_server() and fk.naechte(str(t.get("tag", ""))) == 0:
		t["tag"] = fk.camp_tag()
		t["voll"] = fk.tageslohn("taverne") if multiplayer.is_server() else 1.0
		t["auftraege"] = [neuer_auftrag(0), neuer_auftrag(1), neuer_auftrag(2)]
	main.prog["taverne"] = t
	return t


func ruf() -> int:
	return int(main.prog.get("taverne", {}).get("ruf", 0))


func dauer_mult() -> float:
	return 1.0 + 0.1 * mini(5, ruf() / RUF_JE)


func neuer_auftrag(gast: int) -> Dictionary:
	var art: String = AUFTRAG_ARTEN[randi() % AUFTRAG_ARTEN.size()]
	var a := {"gast": gast, "art": art, "was": "", "n": 1, "fertig": false}
	match art:
		"bring":
			var k: String = BRING.keys()[randi() % BRING.size()]
			a.was = k
			a.n = randi_range(BRING[k][0], BRING[k][1])
		"foto":
			a.was = MOTIVE.keys()[randi() % MOTIVE.size()]
	return a


func auftrag_text(a: Dictionary) -> String:
	match str(a.art):
		"bring":
			return "Bring mir %d × %s!" % [int(a.n), str(main.ITEMS.get(a.was, {}).get("name", a.was))]
		"foto":
			return "Mach ein Foto von %s! [P] Kamera" % str(MOTIVE.get(a.was, a.was))
		"spende":
			return "Spende etwas im Museum!"
		"kapi":
			return "Füttere ein Kapi im Kapi-Stall!"
		"ernte":
			return "Ernte etwas in der Gärtnerei!"
	return ""


func lohn(a: Dictionary) -> float:
	return fk.preis(6.0 + (2.0 * int(a.n) if str(a.art) == "bring" else 6.0)) * float(main.prog.get("taverne", {}).get("voll", 1.0))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_trinken(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= DRINKS.size():
		return
	var s: int = main._sender()
	var d: Dictionary = DRINKS[i]
	if d.key == "spezial" and not fk.abend():
		main._tell(s, "Bruno: \"Das Spezial gibt es erst abends. Komm wieder, wenn die Lichter brennen!\"")
		return
	var p: float = fk.preis(float(d.preis))
	if main.money < p:
		main._tell(s, "Bruno: \"%s kostet %s.\"" % [d.name, main.fmt(p)])
		return
	main.money -= p
	var sek: float = float(d.sek) * dauer_mult()
	fk.buff(s, d.key, sek)
	main._tell(s, "Bruno: \"Zum Wohl!\"  %s: %s für %d Minuten." % [d.name, d.info, int(round(sek / 60.0))])
	trinken_fx.rpc(s, i)


@rpc("authority", "call_local", "reliable")
func trinken_fx(s: int, i: int) -> void:
	if headless or node == null:
		return
	var p = main._player(s)
	var von: Vector3 = (drinks_n[i] as Node3D).global_position
	if p:
		var krug = fk.teil(main, GLB, "TavKrug", von, 0.0, 1.4)
		var ziel: Vector3 = p.global_position + Vector3(0, 1.6, 0)
		var tw: Tween = krug.create_tween()
		tw.tween_method(func(t: float): krug.global_position = von.lerp(ziel, t) + Vector3(0, sin(t * PI) * 0.8, 0), 0.0, 1.0, 0.5)
		tw.tween_callback(func():
			krug.queue_free()
			main.play_sfx("schluck", ziel, -2.0)
			main.float_text(ziel + Vector3(0, 0.6, 0), "Prost!", Color(1, 0.85, 0.4), 60))
	main.play_sfx("prost", von, -6.0, 1.0)
	_sagen(wirt, ["Zum Wohl!", "Lass es dir schmecken!", "Geht aufs Haus! ...Nein, Spaß."][randi() % 3])


@rpc("any_peer", "call_local", "reliable")
func req_auftrag(gast: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var t := tav()
	for a in t.auftraege:
		if int(a.gast) != gast or bool(a.fertig):
			continue
		if str(a.art) != "bring":
			main._tell(s, "%s: \"%s\"" % [NAMEN[gast], auftrag_text(a)])
			return
		if main.hat(s, str(a.was)) < int(a.n):
			main._tell(s, "%s: \"%s Du hast %d.\"" % [NAMEN[gast], auftrag_text(a), main.hat(s, str(a.was))])
			return
		main.nimm(s, str(a.was), int(a.n))
		main._send_inv(s)
		_fertig(s, a)
		return


## Host: etwas ist passiert, passt es zu einem offenen Auftrag?
func ereignis(s: int, art: String) -> void:
	if not multiplayer.is_server():
		return
	var t := tav()
	for a in t.auftraege:
		if bool(a.fertig):
			continue
		var passt: bool = (art == "spende" and a.art == "spende") or (art == "kapi_futter" and a.art == "kapi") or (art == "ernte" and a.art == "ernte") \
			or (art.begins_with("foto_") and a.art == "foto" and art == "foto_" + str(a.was))
		if passt:
			_fertig(s, a)
			return


func _fertig(s: int, a: Dictionary) -> void:
	var t := tav()
	var g: float = lohn(a)
	a.fertig = true
	t.ruf = int(t.ruf) + 1
	main.money += g
	main._send_team(0, "Dorf-Auftrag erledigt: %s hat %s geholfen. +%s, Ruf der Taverne %d." % [main._pname(s), NAMEN[int(a.gast)], main.fmt(g), int(t.ruf)])
	if int(t.ruf) % RUF_JE == 0 and int(t.ruf) / RUF_JE <= 5:
		main._send_team(0, "Bruno: \"Ihr seid Stammgäste! Getränke halten jetzt %d %% länger.\"" % int(round((dauer_mult() - 1.0) * 100.0)))
	main.sync_prog.rpc(main.prog)
	auftrag_fx.rpc(int(a.gast))


@rpc("authority", "call_local", "reliable")
func auftrag_fx(gast: int) -> void:
	if headless or node == null or gast >= gaeste.size():
		return
	var g: Dictionary = gaeste[gast]
	_sagen(g, "Danke! Du bist der Beste!")
	main.play_sfx("fanfare", (g.n as Node3D).global_position, -6.0)
	main.chips((g.n as Node3D).global_position + Vector3(0, 1.6, 0), Color(1, 0.85, 0.3), 8)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "Taverne"
	main.add_child(node)
	var haus := Node3D.new()  # art/spassviertel.py: krummes Haus mit Riesen-Bierkrug davor
	node.add_child(haus)
	fk.teil(haus, GLB, "Taverne", Vector3(0, 0, 4.0))
	fk.teil(haus, GLB, "TavRiesenkrug", RIESENKRUG)
	if main.PLATTFORM.harmlos():  # Himbeer-Limo mit Strohhalm
		var halm := MeshInstance3D.new()
		var rohr := CylinderMesh.new()
		rohr.top_radius = 0.13
		rohr.bottom_radius = 0.13
		rohr.height = 2.6
		rohr.radial_segments = 8
		rohr.material = StandardMaterial3D.new()
		rohr.material.albedo_color = Color(1.0, 0.95, 0.85)
		halm.mesh = rohr
		halm.position = RIESENKRUG + Vector3(0.35, 5.1, 0.2)
		halm.rotation.z = -0.28
		haus.add_child(halm)
	fk.teil(node, GLB, "TavBoden", Vector3(0, 0, -4.65))  # Dielen vom Biergarten
	innen = Node3D.new()  # alles, was auf den Dielen steht
	innen.position.y = 0.06
	node.add_child(innen)
	fk.teil(innen, GLB, "TavTheke", TRESEN)
	for i in DRINKS.size():
		var d := Node3D.new()
		d.position = TRESEN + Vector3(-1.2 + i * 1.2, 1.18, -0.1)
		innen.add_child(d)
		fk.teil(d, "werkstatt", "Fass", Vector3.ZERO, 0.0, 0.42)
		fk.teil(d, "fruechte", DRINKS[i].frucht, Vector3(0, 0.42, 0), 0.4, 0.32)
		drinks_n.append(d)
		var l = fk.schild(innen, DRINKS[i].name.to_upper(), TRESEN + Vector3(-1.2 + i * 1.2, 0.7, -0.47), 24, Color(0.95, 0.88, 0.7))
		l.modulate = Color(0.95, 0.88, 0.7)
	fk.teil(innen, GLB, "TavTor", TOR)  # Bogen über dem Eingang
	fk.schild(innen, "TAVERNE ZUM DICKEN STAMM", TOR + Vector3(0, 2.74, -0.1), 40, Color(0.3, 0.18, 0.08))
	for tp in TISCHE:  # Fass-Tische mit Krügen
		fk.teil(innen, GLB, "TavTisch", tp, tp.x)
	fk.teil(innen, GLB, "TavBuehne", BUEHNE)
	fk.teil(innen, "band", "Bongos", BUEHNE + Vector3(0.1, 0.24, 0.4), 0.0, 0.8)
	musiker = _figur("helfer", "Helfer5", BUEHNE + Vector3(0, 0.24, -0.35), PI)
	for lp in [Vector3(-4.6, 0, -8.6), Vector3(4.6, 0, -8.6), Vector3(4.6, 0, -1.0)]:  # Lampen-Pfosten
		fk.teil(innen, GLB, "TavLampe", lp)
		var licht := OmniLight3D.new()
		licht.position = lp + Vector3(0, 2.6, 0)
		licht.light_color = Color(1.0, 0.75, 0.4)
		licht.omni_range = 7.0
		licht.light_energy = 1.4
		licht.visible = false
		innen.add_child(licht)
		lichter.append(licht)
	fk.kollision(node, [[Vector3(8.0, 7.6, 6.8), Vector3(0, 3.8, 3.9)], [Vector3(2.5, 5.0, 2.5), RIESENKRUG + Vector3(0, 2.5, 0)],
		[Vector3(0.7, 1.0, 0.7), TOR + Vector3(-2.45, 0.5, 0)], [Vector3(0.7, 1.0, 0.7), TOR + Vector3(2.45, 0.5, 0)], [Vector3(3.6, 1.2, 0.8), TRESEN + Vector3(0, 0.6, 0)],
		[Vector3(2.0, 0.24, 1.6), BUEHNE + Vector3(0, 0.12, 0)], [Vector3(0.3, 1.1, 0.3), TISCHE[0] + Vector3(0, 0.55, 0)],
		[Vector3(0.3, 1.1, 0.3), TISCHE[1] + Vector3(0, 0.55, 0)], [Vector3(0.3, 1.1, 0.3), TISCHE[2] + Vector3(0, 0.55, 0)]])
	wirt = _figur("kunden", "Kunde5", WIRT, 0.0)
	fk.teil(wirt.n, GLB, "TavKrug", Vector3(0.38, 0.88, -0.1))  # Krug in der Hand
	for i in 8:  # je Tisch 2 bis 3 Gäste im Kreis
		var tp: Vector3 = TISCHE[i % 3]
		var w: float = float(i / 3) * 2.1 + float(i % 3) * 0.7 + 0.4
		var pos: Vector3 = tp + Vector3(cos(w), 0, sin(w)) * 0.95
		var zu: Vector3 = tp - pos
		var ry := atan2(-zu.x, -zu.z)
		var g := _figur(FIGUREN[i][0], FIGUREN[i][1], pos, ry)
		g["i"] = i
		g["ry"] = ry
		gaeste.append(g)
	_platz()


func _figur(glb: String, mesh: String, pos: Vector3, ry: float) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	innen.add_child(n)
	var k = fk.teil(n, glb, mesh, Vector3.ZERO)
	return {"n": n, "k": k, "blase": fk.blase(n, 2.2), "ruf": 0.0}


func _sagen(f: Dictionary, text: String) -> void:
	if f.is_empty() or headless:
		return
	(f.blase as Label3D).text = text
	f.ruf = 4.5


func _platz() -> void:
	fk.platz(node, PLATZ, [26.0, 30.0, 34.0, 38.0, 43.0, 48.0, 54.0], platziert >= 2)


## Wie viele Gäste sind gerade da? Abends voll
func gaeste_da() -> int:
	if fk.abend():
		return gaeste.size()
	return 3 + mini(2, ruf() / RUF_JE)


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 10.5) or (platziert == 1 and platz_t > 13.0):
		platziert += 1
		_platz()
	if multiplayer.is_server() and fk.naechte(str(main.prog.get("taverne", {}).get("tag", ""))) == 0 and platziert > 0:
		tav()
		main.sync_prog.rpc(main.prog)
	if headless or not fk.nah(node, 50.0):
		return
	var abends = fk.abend()
	var da := gaeste_da()
	for g in gaeste:
		(g.n as Node3D).visible = int(g.i) < da
	for l in lichter:
		(l as OmniLight3D).visible = abends
	musiker.n.visible = abends
	# Musik: abends, wenn man in der Nähe ist
	if abends and fk.nah(node, 26.0):
		takt_t -= delta
		if takt_t <= 0.0:
			takt_t = 0.36
			takt_i = (takt_i + 1) % MELODIE.size()
			var bp: Vector3 = node.global_transform * BUEHNE
			if takt_i % 2 == 0:
				main.play_sfx("bongo", bp, -10.0, 1.0 if takt_i % 4 == 0 else 1.3)
			main.play_sfx("pluck", bp, -9.0, pow(2.0, float(MELODIE[takt_i]) / 12.0))
	var t := Time.get_ticks_msec() * 0.001
	var wipp: float = absf(sin(t * PI / 0.72)) if abends else 0.0
	for g in gaeste:
		if (g.n as Node3D).visible:
			(g.k as Node3D).position.y = wipp * 0.06
			(g.k as Node3D).rotation.z = sin(t * 2.2 + float(g.i)) * (0.06 if abends else 0.015)
	(musiker.k as Node3D).position.y = wipp * 0.1
	(wirt.k as Node3D).rotation.y = sin(t * 0.6) * 0.3
	for f in [wirt] + gaeste:
		f.ruf = maxf(0.0, float(f.ruf) - delta)
		(f.blase as Label3D).visible = float(f.ruf) > 0.0
	var ziel := _ziel()
	if not ziel.is_empty():
		_karte(ziel)


## Was schaut der eigene Spieler an? ["drink", i] / ["gast", i] / ["wirt"] / []
func _ziel() -> Array:
	if node == null:
		return []
	var dr: int = main.interact.bester(drinks_n.map(func(n): return [n.global_position + Vector3(0, 0.2, 0), 3.2, 0.96]))
	if dr >= 0:
		return ["drink", dr]
	if fk.schaut(node.global_transform * (WIRT + Vector3(0, 1.3, 0)), 3.6, 0.9):
		return ["wirt"]
	var da := gaeste.filter(func(g): return int(g.i) < 3 and (g.n as Node3D).visible)
	var ga: int = main.interact.bester(da.map(func(g): return [g.n.global_position + Vector3(0, 1.1, 0), 3.0, 0.93]))
	return ["gast", int(da[ga].i)] if ga >= 0 else []


func auftrag_von(gast: int) -> Dictionary:
	for a in main.prog.get("taverne", {}).get("auftraege", []):
		if int(a.gast) == gast:
			return a
	return {}


func target(_pos: Vector3) -> Array:
	var z := _ziel()
	if z.is_empty() or z[0] == "wirt":
		return []
	return z


func prompt(t: Array) -> String:
	if t[0] == "drink":
		var d: Dictionary = DRINKS[int(t[1])]
		return "[E] %s trinken (%s)" % [d.name, main.fmt(fk.preis(float(d.preis)))]
	var a := auftrag_von(int(t[1]))
	if a.is_empty() or bool(a.fertig):
		return "[E] Mit %s reden" % NAMEN[int(t[1])]
	return "[E] %s: Auftrag %s" % [NAMEN[int(t[1])], "abgeben" if str(a.art) == "bring" else "anhören"]


func use(t: Array) -> void:
	if t[0] == "drink":
		req_trinken.rpc_id(1, int(t[1]))
		return
	var gi := int(t[1])
	var a := auftrag_von(gi)
	if a.is_empty() or bool(a.fertig):
		_sagen(gaeste[gi], ["Schöner Abend heute!", "Morgen hab ich wieder was für dich.", "Prost, Holzfäller!"][randi() % 3])
		return
	_sagen(gaeste[gi], auftrag_text(a))
	req_auftrag.rpc_id(1, gi)


func _karte(z: Array) -> void:
	var s := ""
	var wp: Vector3
	if z[0] == "drink":
		var d: Dictionary = DRINKS[int(z[1])]
		s = "[b]%s[/b]  ·  %s\n%d Minuten, %s" % [d.name, d.info, int(round(float(d.sek) * dauer_mult() / 60.0)), main.fmt(fk.preis(float(d.preis)))]
		if d.key == "spezial" and not fk.abend():
			s += "\n[color=#b23c17]Erst abends![/color]"
		wp = (drinks_n[int(z[1])] as Node3D).global_position + Vector3(0, 1.0, 0)
	elif z[0] == "wirt":
		s = "[b]Wirt Bruno[/b]  ·  Taverne zum Dicken Stamm\nRuf: [b]%d[/b]  ·  Getränke halten +%d %% länger\nAbends ist es voll, mit Musik und Wirts-Spezial." % [ruf(), int(round((dauer_mult() - 1.0) * 100.0))]
		s += "\n[color=#6b4a1e]Dorf-Aufträge haben die Gäste an den Tischen.[/color]"
		wp = node.global_transform * (WIRT + Vector3(1.0, 2.0, 0))
	else:
		var a := auftrag_von(int(z[1]))
		s = "[b]%s[/b]  ·  Dorf-Auftrag\n" % NAMEN[int(z[1])]
		if a.is_empty():
			s += "Hat gerade keinen Wunsch."
		elif bool(a.fertig):
			s += "Erledigt! " + fk.naechte_text(str(main.prog.get("taverne", {}).get("tag", "")))
		else:
			s += "%s\nLohn: [b]%s[/b] und +1 Ruf" % [auftrag_text(a), main.fmt(lohn(a))]
		wp = (gaeste[int(z[1])].n as Node3D).global_position + Vector3(0, 2.4, 0)
	fk.karte(wp, "pc_taverne", s)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("taverne", null)
	var geld: float = main.money
	main.prog.erase("taverne")
	var t := tav()
	if t.auftraege.size() != 3 or int(t.ruf) != 0:
		f.append("taverne auftraege")
	t.auftraege[0] = {"gast": 0, "art": "bring", "was": "banane", "n": 2, "fertig": false}
	t.auftraege[1] = {"gast": 1, "art": "foto", "was": "affe", "n": 1, "fertig": false}
	t.auftraege[2] = {"gast": 2, "art": "spende", "was": "", "n": 1, "fertig": false}  # fest, sonst passt der Zufall evtl. zum Test-Foto
	var inv_alt: Dictionary = main.inv.get(1, {}).duplicate()
	main.inv[1] = {"banane": 3}
	req_auftrag(0)
	ereignis(1, "foto_baum")  # falsches Motiv
	if bool(t.auftraege[1].fertig):
		f.append("taverne falsches motiv")
	ereignis(1, "foto_affe")
	if not bool(t.auftraege[0].fertig) or not bool(t.auftraege[1].fertig) or int(t.ruf) != 2 or main.hat(1, "banane") != 1 or main.money <= geld:
		f.append("taverne auftrag %s %d" % [str(t.auftraege), main.hat(1, "banane")])
	main.money = fk.preis(100.0)
	var bz_alt: Dictionary = main.buffs.get(1, {}).duplicate()
	req_trinken(0)
	if not main._srv_buff(1, "punsch") or fk.dmg_mult(1) < 1.11:
		f.append("taverne punsch")
	var rest: float = float(main.buffs[1].punsch) - Time.get_ticks_msec() / 1000.0
	if rest < 14.0 * 60.0:
		f.append("taverne punsch zu kurz %.0f" % rest)
	t.ruf = 25
	if absf(dauer_mult() - 1.5) > 0.001:
		f.append("taverne ruf %.2f" % dauer_mult())
	main.buffs[1] = bz_alt
	main.inv[1] = inv_alt
	main.money = geld
	if alt == null:
		main.prog.erase("taverne")
	else:
		main.prog["taverne"] = alt
	return f


func innen_check() -> Array:
	return fk.innen(node)


func posen() -> void:
	var ma = main
	var n: Node3D = node
	ma.shot_posen.append(["taverne", func():
		ma.day_time = 0.5
		ma._pose(n.global_transform * Vector3(2.0, 0.5, -14.0), n.global_transform * Vector3(0, 1.5, -2.0), 0.0)])
	ma.shot_posen.append(["taverne_abend", func():
		ma.day_time = 0.82
		_sagen(gaeste[0], "Mach ein Foto von einem Affen!")
		ma._pose(n.global_transform * Vector3(3.5, 0.5, -9.0), n.global_transform * Vector3(-1.0, 1.0, -3.0), -0.1)])
	ma.shot_posen.append(["tresen", func():
		ma.day_time = 0.82
		_sagen(wirt, "Zum Wohl!")
		ma._pose(n.global_transform * Vector3(-2.4, 0.5, -4.2), n.global_transform * (TRESEN + Vector3(0, 1.3, 0)), -0.1)])
