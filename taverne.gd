extends Node
## Update 125 Taverne & Dorf: das Gasthaus des Dorfes mit Biergarten davor.
## - Wirt Bruno hinterm Tresen. Drei Getränke stehen auf dem Tresen, [E] bestellen: lange Boni (15 bis 25 Minuten).
##   Wirts-Spezial gibt es nur abends.
## - Gäste an den Stehtischen: tagsüber wenige, abends ist es voll, Musik spielt, alle wippen im Takt, Lichter brennen.
## - Dorf-Aufträge: drei Gäste haben kleine Wünsche (bringen, fotografieren, spenden, Kapi füttern, ernten).
##   Erledigt gibt es Geld und Ruf. Je 5 Ruf halten die Getränke 10 % länger (bis +50 %).
## Update 204: 5 Ausbau-Stufen (hausstufen.gd), man baut bei Bruno aus. Jede bringt mehr Gäste, 10 % längere Getränke und etwas zum Anfassen:
## 1 Saft-Theke mit Hüpf-Brause und Stammtisch, 2 Balkon und Glocke (Runde für alle), 3 Maibaum mit Laternen und Glüh-Limo,
## 4 Turm mit Kuckucks-Uhr (zeigt die Zeit im Camp, das Seil macht Musik an), 5 Gold und ein Freigetränk am Tag vom goldenen Zapfhahn.
## Daten: main.prog.taverne {ruf, tag, auftraege: [{gast, art, was, n, fertig}]}.

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const PLATZ := AABB(Vector3(-5.2, 0.1, -9.6), Vector3(10.4, 6.2, 17.0))  # Haus + Biergarten + Platz davor
const DRINKS := [
	{"key": "punsch", "name": "Kokos-Punsch", "info": "+12 % Schaden", "preis": 4.0, "sek": 900.0, "frucht": "Kokos"},
	{"key": "limo", "name": "Bananen-Limo", "info": "+12 % schneller laufen", "preis": 4.0, "sek": 900.0, "frucht": "Banane"},
	{"key": "spezial", "name": "Wirts-Spezial", "info": "+10 % Schaden und Tempo, nur abends", "preis": 9.0, "sek": 1500.0, "frucht": "Melone"},
	{"key": "hopser", "name": "Hüpf-Brause", "info": "+20 % höher springen", "preis": 5.0, "sek": 900.0, "frucht": "Banane", "st": 1, "ort": Vector3(-4.5, 1.1, -2.75)},
	{"key": "leucht", "name": "Glüh-Limo", "info": "Du leuchtest im Dunkeln", "preis": 5.0, "sek": 900.0, "frucht": "GoldFrucht", "st": 3, "ort": Vector3(-4.5, 1.1, -3.85)},
]
const RUNDE := 4.0                          # Preis je Spieler für die Runde für alle
const FEIER := 40.0                         # so lange feiern alle nach dem Seil der Kuckucks-Uhr
const GLOCKE := Vector3(-0.3, 2.74, -0.35)
const SEIL := Vector3(-4.9, 1.25, 0.74)
const UHR := Vector3(-4.15, 5.35, 0.78)
const KUCKUCK := Vector3(-4.15, 6.42, 1.0)
const HAHN := Vector3(3.0, 1.3, -2.5)
const TRESEN := Vector3(-2.4, 0, -1.6)
const WIRT := Vector3(-2.4, 0, -0.75)
const TISCHE := [Vector3(1.6, 0, -3.0), Vector3(-1.4, 0, -5.4), Vector3(2.4, 0, -6.6)]
const BUEHNE := Vector3(-3.6, 0, -7.0)
const GLB := "spassviertel"                 # art/spassviertel.py
const RIESENKRUG := Vector3(3.0, 0, -1.05)  # steht rechts neben der Tür
const TOR := Vector3(0, 0, -8.95)
const NAMEN := ["Horst", "Hilde", "Pablo", "Greta", "Kalle", "Mia", "Udo", "Irma"]
const FIGUREN := [["kunden", "Kunde0"], ["helfer", "Helfer1"], ["kunden", "Kunde1"], ["helfer", "Helfer4"], ["kunden", "Kunde3"], ["helfer", "Helfer6"], ["kunden", "Kunde4"], ["helfer", "Helfer2"]]
## Gäste, die mit den Stufen dazukommen: [Datei, Teil, Ort, schaut nach (Grad), Stufe]
const MEHR := [["helfer", "Helfer0", Vector3(3.3, 0, -3.5), -90.0, 1], ["kunden", "Kunde2", Vector3(4.8, 0, -4.2), 90.0, 1], ["helfer", "Helfer3", Vector3(3.3, 0, -4.8), -90.0, 1],
	["kunden", "Kunde1", Vector3(-3.0, 3.0, 0.25), 15.0, 2], ["helfer", "Helfer7", Vector3(-1.2, 3.0, 0.25), 0.0, 2], ["kunden", "Kunde3", Vector3(0.5, 3.0, 0.25), -15.0, 2],
	["helfer", "Helfer6", Vector3(-1.9, 0, -7.2), 90.0, 4], ["kunden", "Kunde0", Vector3(-2.5, 0, -8.5), 150.0, 4]]
const Stufen := preload("res://hausstufen.gd")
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
var stufen: Stufen
var glocke: Node3D
var zeiger: Node3D
var kuckuck: Node3D
var kuckuck_t := 0.0          # so lange schaut er noch heraus
var feier_t := 0.0            # nach dem Seil: Musik und volles Haus, auch am Tag
var uhr_frei := 0.0           # Host
var bezahlt := {}             # Host: was gerade bezahlt wurde -> bis wann (ms) zählt es nicht noch einmal
var zeit_alt := -1.0
var leuchter: Array = []      # Lichter an Spielern mit Glüh-Limo


func _ready() -> void:
	stufen = Stufen.new(self, "taverne", "Taverne", "pc_taverne", [0, 40, 100, 220, 450, 900], [3, 4, 7, 10, 14, 18], ["",
		"Eine Saft-Theke mit Hüpf-Brause und ein langer Stammtisch",
		"Ein Balkon mit Gästen und eine Glocke: Runde für alle!",
		"Ein Maibaum mit bunten Laternen, dazu Glüh-Limo",
		"Ein Turm mit Kuckucks-Uhr. Zieh am Seil!",
		"Gold am Krug und am Turm, dazu jeden Tag ein Getränk umsonst"])
	add_child(stufen)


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
	return 1.0 + 0.1 * mini(5, ruf() / RUF_JE) + 0.1 * stufen.stufe()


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
	if stufen.stufe() < int(d.get("st", 0)):
		return
	if d.key == "spezial" and not fk.abend():
		main._tell(s, "Bruno: \"Das Spezial gibt es erst abends. Komm wieder, wenn die Lichter brennen!\"")
		return
	var p: float = fk.preis(float(d.preis))
	if main.money < p:
		main._tell(s, "Bruno: \"%s kostet %s.\"" % [d.name, main.fmt(p)])
		return
	if _doppelt("%d|%s" % [s, d.key]):
		return
	main.money -= p
	var sek: float = float(d.sek) * dauer_mult()
	fk.buff(s, d.key, sek)
	main._tell(s, "Bruno: \"Zum Wohl!\"  %s: %s für %d Minuten." % [d.name, d.info, int(round(sek / 60.0))])
	trinken_fx.rpc(s, i)
	if d.key == "leucht":
		leucht_fx.rpc(s, sek)


## Host: zweimal schnell [E] kostete doppelt und brachte nichts dazu, ein Getränk hält ja nie länger als eines
func _doppelt(was: String) -> bool:
	var jetzt := Time.get_ticks_msec()
	if jetzt < int(bezahlt.get(was, 0)):
		return true
	bezahlt[was] = jetzt + 1500
	return false


## Glüh-Limo: ein kleines Licht am Spieler, alle sehen es
@rpc("authority", "call_local", "reliable")
func leucht_fx(s: int, sek: float) -> void:
	var p = main._player(s)
	if p == null:
		return
	p.set_meta("leuchtet", true)
	var alt: Node = p.get_node_or_null("Leuchten")
	if alt:
		alt.free()
	var l := OmniLight3D.new()
	l.name = "Leuchten"
	l.light_color = Color(0.75, 1.0, 0.45)
	l.light_energy = 1.6
	l.omni_range = 7.0
	l.position = Vector3(0, 1.3, 0)
	l.visible = fk.abend()
	p.add_child(l)
	leuchter.append(l)
	l.create_tween().tween_callback(l.queue_free).set_delay(sek)
	main.play_sfx("funkeln", p.global_position, -6.0)


## Host (funktionen.an_neuen): wer dazukommt, sieht das Leuchten der anderen für den Rest der Zeit
func fuer_neue(id: int) -> void:
	for s in main.buffs:
		if main._srv_buff(s, "leucht"):
			leucht_fx.rpc_id(id, s, float(main.buffs[s].leucht) - Time.get_ticks_msec() / 1000.0)
	if feier_t > 0.0:
		feier_weiter.rpc_id(id, feier_t)


## Das Fest an der Kuckucks-Uhr läuft schon: der Neue feiert den Rest mit
@rpc("authority", "call_remote", "reliable")
func feier_weiter(sek: float) -> void:
	feier_t = clampf(sek, 0.0, FEIER)


## Host: nach dem Laden oder Wiederkommen läuft die Glüh-Limo weiter, seine Figur ist aber neu und noch dunkel
func _nachleuchten() -> void:
	for s in main.buffs:
		var p = main._player(s)
		if p and not p.has_meta("leuchtet") and main._srv_buff(s, "leucht"):
			leucht_fx.rpc(s, float(main.buffs[s].leucht) - Time.get_ticks_msec() / 1000.0)


## Host: steht der Spieler wirklich in der Taverne?
func _hier(s: int) -> bool:
	var p = main._player(s)
	return node != null and p != null and main._flat(p.global_position).distance_to(main._flat(node.global_position)) < 16.0


## Stufe 2: die Glocke. Einer zahlt, alle Spieler bekommen einen Kokos-Punsch
@rpc("any_peer", "call_local", "reliable")
func req_runde() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or stufen.stufe() < 2 or not _hier(s):
		return
	var p := runde_preis()
	if main.money < p:
		main._tell(s, main.geld_fehlt(p))
		return
	if _doppelt("runde"):
		return
	main.money -= p
	for q in main.players_node.get_children():
		fk.buff(int(str(q.name)), "punsch", float(DRINKS[0].sek) * dauer_mult())
	if fk.heute_frei(s, "runde", 1):  # der Ruf steigt nur einmal am Camp-Tag
		fk.heute_plus(s, "runde")
		tav().ruf = ruf() + 1
	main._send_team(0, "%s gibt eine Runde aus: Kokos-Punsch für alle!" % main._pname(s))
	runde_fx.rpc()


func runde_preis() -> float:
	return fk.preis(RUNDE) * main.players_node.get_child_count()


@rpc("authority", "call_local", "reliable")
func runde_fx() -> void:
	if headless or node == null:
		return
	glocke.set_meta("t", 2.5)
	main.play_sfx("glocke", glocke.global_position, -4.0)
	main.confetti_at(node.global_transform * Vector3(-0.3, 3.0, -3.5))
	for g in [wirt] + gaeste:
		if (g.n as Node3D).visible:
			_sagen(g, ["Prost!", "Hoch die Krüge!", "Auf die Holzfäller!"][randi() % 3])
	main.play_sfx("applaus", node.global_transform * Vector3(0, 1.5, -4.0), -8.0)


## Stufe 4: am Seil ziehen. Der Kuckuck kommt heraus, die Musik spielt, alle feiern
@rpc("any_peer", "call_local", "reliable")
func req_uhr() -> void:
	var jetzt := Time.get_ticks_msec() * 0.001
	if not multiplayer.is_server() or stufen.stufe() < 4 or jetzt < uhr_frei or not _hier(main._sender()):
		return
	uhr_frei = jetzt + FEIER * 0.5
	uhr_fx.rpc()


@rpc("authority", "call_local", "reliable")
func uhr_fx() -> void:
	feier_t = FEIER
	_kuckuck_raus()
	if not headless and node:
		main.float_text(node.global_transform * (KUCKUCK + Vector3(0, 0.6, -0.8)), "Kuckuck! Musik!", Color(1, 0.85, 0.4), 60)


func _kuckuck_raus() -> void:
	kuckuck_t = 3.2
	if node and fk.nah(node, 40.0):
		main.play_sfx("kuckuck", node.global_transform * KUCKUCK, -3.0)


## Stufe 5: einmal am Camp-Tag schenkt der goldene Zapfhahn jedem ein Wirts-Spezial, auch am Tag
@rpc("any_peer", "call_local", "reliable")
func req_zapfen() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or stufen.stufe() < 5 or not _hier(s):
		return
	if not fk.heute_frei(s, "zapfhahn", 1):
		main._tell(s, "Der goldene Zapfhahn gibt dir nach der nächsten Nacht wieder etwas aus.")
		return
	fk.heute_plus(s, "zapfhahn")
	var sek: float = float(DRINKS[2].sek) * dauer_mult()
	fk.buff(s, "spezial", sek)
	main._tell(s, "Frisch gezapft und geschenkt!  %s: %d Minuten." % [DRINKS[2].name, int(round(sek / 60.0))])
	main.sync_prog.rpc(main.prog)
	zapf_fx.rpc()


@rpc("authority", "call_local", "reliable")
func zapf_fx() -> void:
	if headless or node == null:
		return
	var o: Vector3 = node.global_transform * HAHN
	main.play_sfx("schluck", o, -2.0)
	main.chips(o + Vector3(0, 0.2, 0), Color(1, 0.8, 0.3), 14)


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
	node.set_meta("camp_ding", true)  # campcheck: ein Ding, auch wenn es voll ausgebaut breiter ist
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
	for i in 3:
		var d := Node3D.new()
		d.position = TRESEN + Vector3(-1.2 + i * 1.2, 1.18, -0.1)
		innen.add_child(d)
		fk.teil(d, "werkstatt", "Fass", Vector3.ZERO, 0.0, 0.42)
		fk.teil(d, "fruechte", DRINKS[i].frucht, Vector3(0, 0.42, 0), 0.4, 0.32)
		drinks_n.append(d)
		var l = fk.schild(innen, DRINKS[i].name.to_upper(), TRESEN + Vector3(-1.2 + i * 1.2, 0.7, -0.47), 24, Color(0.95, 0.88, 0.7))
		l.modulate = Color(0.95, 0.88, 0.7)
	for i in range(3, DRINKS.size()):  # stehen auf der Saft-Theke, schauen nach rechts
		var d := Node3D.new()
		d.position = DRINKS[i].ort
		d.rotation.y = -PI / 2.0
		innen.add_child(d)
		fk.teil(d, "werkstatt", "Fass", Vector3.ZERO, 0.0, 0.42)
		fk.teil(d, "fruechte", DRINKS[i].frucht, Vector3(0, 0.42, 0), 0.4, 0.32)
		fk.schild(d, DRINKS[i].name.to_upper(), Vector3(0, -0.42, -0.39), 24, Color(0.3, 0.18, 0.08))
		drinks_n.append(d)
		stufen.teile[DRINKS[i].st].append(d)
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
	for i in MEHR.size():
		var m: Array = MEHR[i]
		var g := _figur(m[0], m[1], m[2], deg_to_rad(m[3]))
		g["i"] = 8 + i
		g["ry"] = deg_to_rad(m[3])
		g["st"] = m[4]
		(g.k as MeshInstance3D).visibility_range_end = 45.0
		if int(m[4]) == 2:
			fk.teil(g.n, GLB, "TavKrug", Vector3(0.38, 0.88, -0.1))
		gaeste.append(g)
	_ausbauten()
	_platz()


## Update 204: was mit den Stufen dazukommt
func _ausbauten() -> void:
	for i in range(1, 6):
		stufen.teil(i, "TavStufe%d" % i)
	glocke = stufen.teil(2, "TavGlocke", GLOCKE)
	zeiger = stufen.teil(4, "TavZeiger", UHR)
	kuckuck = stufen.teil(4, "TavKuckuck", KUCKUCK)
	var licht := OmniLight3D.new()  # die bunten Laternen
	licht.position = Vector3(0.45, 4.2, -4.5)
	licht.light_color = Color(1.0, 0.72, 0.5)
	licht.omni_range = 9.0
	licht.light_energy = 1.6
	licht.visible = false
	node.add_child(licht)
	licht.set_meta("st", 3)
	lichter.append(licht)
	stufen.kollision(1, [[Vector3(0.72, 1.1, 2.3), Vector3(-4.5, 0.55, -3.3)], [Vector3(0.74, 1.2, 2.66), Vector3(4.05, 0.6, -4.15)], [Vector3(0.3, 4.8, 0.3), Vector3(4.15, 2.4, -5.75)]])
	stufen.kollision(2, [[Vector3(0.26, 2.9, 0.26), Vector3(-3.55, 1.45, -0.24)], [Vector3(0.26, 2.9, 0.26), Vector3(1.05, 1.45, -0.24)], [Vector3(4.8, 0.2, 1.4), Vector3(-1.25, 2.95, 0.35)]])
	stufen.kollision(3, [[Vector3(0.4, 5.0, 0.4), Vector3(0.45, 2.5, -4.5)], [Vector3(0.2, 3.0, 0.2), Vector3(4.8, 1.5, -2.75)]])
	stufen.kollision(4, [[Vector3(1.9, 7.0, 1.9), Vector3(-4.15, 3.5, 1.9)]])
	stufen.kollision(5, [[Vector3(0.7, 0.85, 0.7), Vector3(3.0, 0.42, -2.67)]])
	stufen.auffrischen()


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


## Volles Haus: abends und wenn jemand am Seil der Kuckucks-Uhr gezogen hat
func voll() -> bool:
	return fk.abend() or feier_t > 0.0


func gast_da(g: Dictionary) -> bool:
	var st := int(g.get("st", 0))
	if st > stufen.stufe():
		return false
	return voll() or (int(g.i) % 2 == 0 if st > 0 else int(g.i) < 3 + mini(2, ruf() / RUF_JE))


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
	if multiplayer.is_server():
		_nachleuchten()
	feier_t = maxf(0.0, feier_t - delta)
	if headless:
		return
	if fk.ort_auf == self and main.overlay_kind == "ort7" and not fk.nah(node, 13.0):
		main.open_overlay("")  # weggegangen
	leuchter = leuchter.filter(func(l): return is_instance_valid(l))
	for l in leuchter:
		l.visible = fk.abend()
	if not fk.nah(node, 50.0):
		return
	var abends := voll()
	for g in gaeste:
		(g.n as Node3D).visible = gast_da(g)
	for l in lichter:
		(l as OmniLight3D).visible = fk.abend() and stufen.stufe() >= int(l.get_meta("st", 0))
	_uhr_takt(delta)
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


## Glocke schwingt, die Uhr zeigt die Zeit im Camp (oben Mittag, unten Mitternacht). Mittags und um Mitternacht kommt der Kuckuck von allein
func _uhr_takt(delta: float) -> void:
	var gt := maxf(0.0, float(glocke.get_meta("t", 0.0)) - delta)
	glocke.set_meta("t", gt)
	if not glocke.has_meta("show_tw"):
		glocke.rotation.z = sin(gt * 14.0) * 0.12 * gt
	if stufen.stufe() < 4 or zeiger.has_meta("show_tw"):
		return
	var z := float(main.day_time)
	zeiger.rotation.z = (z - 0.5) * TAU
	if zeit_alt > 0.48 and zeit_alt < 0.5 and z >= 0.5 and z < 0.52 or zeit_alt > 0.98 and z < 0.02:
		_kuckuck_raus()
	zeit_alt = z
	kuckuck_t = maxf(0.0, kuckuck_t - delta)
	var raus := 0.75 if kuckuck_t > 0.0 else 0.0
	kuckuck.position.z = move_toward(kuckuck.position.z, KUCKUCK.z - raus, delta * 3.0)
	kuckuck.rotation.x = sin(kuckuck_t * 9.0) * 0.25 if kuckuck_t > 0.0 else 0.0


## Was schaut der eigene Spieler an? ["drink", i] / ["gast", i] / ["wirt"] / ["glocke"] / ["seil"] / ["hahn"] / []
func _ziel() -> Array:
	if node == null:
		return []
	var dr: int = main.interact.bester(drinks_n.map(func(n): return [n.global_position + Vector3(0, 0.2, 0), 3.2 if n.visible else 0.0, 0.96]))
	if dr >= 0:
		return ["drink", dr]
	var extra := [["glocke", GLOCKE - Vector3(0, 0.7, 0), 4.0, 2], ["seil", SEIL, 5.5, 4], ["hahn", HAHN, 3.4, 5]].filter(func(e): return stufen.stufe() >= int(e[3]))
	var ex: int = main.interact.bester(extra.map(func(e): return [node.global_transform * (e[1] as Vector3), e[2], 0.95]))
	if ex >= 0:
		return [extra[ex][0]]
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
	return _ziel()


func prompt(t: Array) -> String:
	if t[0] == "drink":
		var d: Dictionary = DRINKS[int(t[1])]
		return "[E] %s trinken (%s)" % [d.name, main.fmt(fk.preis(float(d.preis)))]
	match str(t[0]):
		"wirt":
			return "[E] Mit Bruno reden" if stufen.hoechste() else "[E] Taverne ausbauen"
		"glocke":
			return "[E] Runde für alle (%s)" % main.fmt(runde_preis())
		"seil":
			return "[E] Am Seil ziehen"
		"hahn":
			return "[E] Gratis zapfen"
	var a := auftrag_von(int(t[1]))
	if a.is_empty() or bool(a.fertig):
		return "[E] Mit %s reden" % NAMEN[int(t[1])]
	return "[E] %s: Auftrag %s" % [NAMEN[int(t[1])], "abgeben" if str(a.art) == "bring" else "anhören"]


func use(t: Array) -> void:
	if t[0] == "drink":
		req_trinken.rpc_id(1, int(t[1]))
		return
	match str(t[0]):
		"wirt":
			fk.ort_auf = self
			main.open_overlay("ort7")
			return
		"glocke":
			req_runde.rpc_id(1)
			return
		"seil":
			req_uhr.rpc_id(1)
			return
		"hahn":
			req_zapfen.rpc_id(1)
			return
	var gi := int(t[1])
	var a := auftrag_von(gi)
	if a.is_empty() or bool(a.fertig):
		_sagen(gaeste[gi], ["Schöner Abend heute!", "Morgen hab ich wieder was für dich.", "Prost, Holzfäller!"][randi() % 3])
		return
	_sagen(gaeste[gi], auftrag_text(a))
	req_auftrag.rpc_id(1, gi)


## Fenster bei Bruno (main: Overlay "ort7")
func fuellen() -> void:
	stufen.fenster(tr("Jede Stufe bringt mehr Gäste. Getränke halten jetzt +%d %% länger.") % roundi((dauer_mult() - 1.0) * 100.0))


func _karte(z: Array) -> void:
	var s := ""
	var wp: Vector3
	if z[0] == "drink":
		var d: Dictionary = DRINKS[int(z[1])]
		s = "[b]%s[/b]  ·  %s\n%d Minuten, %s" % [d.name, d.info, int(round(float(d.sek) * dauer_mult() / 60.0)), main.fmt(fk.preis(float(d.preis)))]
		if d.key == "spezial" and not fk.abend():
			s += "\n[color=#b23c17]Erst abends![/color]"
		wp = (drinks_n[int(z[1])] as Node3D).global_position + Vector3(0, 1.0, 0)
	elif z[0] in ["glocke", "seil", "hahn"]:
		return  # der Satz am Fadenkreuz reicht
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
			s += tr("Erledigt!") + " " + fk.naechte_text(str(main.prog.get("taverne", {}).get("tag", "")))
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
	if absf(dauer_mult() - 1.5 - 0.1 * stufen.stufe()) > 0.001:
		f.append("taverne ruf %.2f" % dauer_mult())
	t.ruf = 0
	var tl = main.prog.get("tag_limit")
	main.prog.erase("tag_limit")
	req_trinken(3)
	if main._srv_buff(1, "hopser") and stufen.stufe() < 1:
		f.append("taverne brause ohne theke")
	var platz_alt: Vector3 = main._player(1).global_position
	main._player(1).global_position = node.global_position
	f.append_array(stufen.selbsttest(_stufe_test))
	main._player(1).global_position = platz_alt
	if tl == null:
		main.prog.erase("tag_limit")
	else:
		main.prog["tag_limit"] = tl
	feier_t = 0.0
	main.buffs[1] = bz_alt
	main.inv[1] = inv_alt
	main.money = geld
	if alt == null:
		main.prog.erase("taverne")
	else:
		main.prog["taverne"] = alt
	return f


## Nach jeder Stufe: bringt sie wirklich, was im Fenster steht?
func _stufe_test(i: int) -> Array:
	var f := []
	if absf(dauer_mult() - 1.0 - 0.1 * i - 0.1 * mini(5, ruf() / RUF_JE)) > 0.001:
		f.append("taverne stufe %d dauer %.2f" % [i, dauer_mult()])
	main.buffs[1] = {}
	main.money = 1e12
	match i:
		1:
			var vor: float = main.sprung_wunder()
			req_trinken(3)
			main.my_buffs = {"hopser": Time.get_ticks_msec() + 9000}
			if not main._srv_buff(1, "hopser") or main.sprung_wunder() < vor * 1.19:
				f.append("taverne hüpf-brause")
			main.my_buffs = {}
			req_runde()
			if main._srv_buff(1, "punsch"):
				f.append("taverne runde ohne glocke")
		2:
			var r := ruf()
			req_runde()
			var rest: float = main.money
			req_runde()
			if main.money != rest:
				f.append("taverne runde doppelt bezahlt")
			bezahlt = {}
			req_runde()
			if not main._srv_buff(1, "punsch") or ruf() != r + 1:
				f.append("taverne runde: ruf %d nach %d" % [ruf(), r])
		3:
			req_trinken(4)
			var figur = main._player(1)
			figur.remove_meta("leuchtet")  # wie nach dem Laden: die Wirkung läuft, die Figur ist neu
			_nachleuchten()
			if not main._srv_buff(1, "leucht") or not figur.has_meta("leuchtet"):
				f.append("taverne glüh-limo")
			req_uhr()
			if feier_t > 0.0:
				f.append("taverne feier ohne turm")
		4:
			uhr_frei = 0.0
			req_uhr()
			if feier_t <= 0.0 or not gaeste.all(func(g): return gast_da(g)):
				f.append("taverne feier")
		5:
			req_zapfen()
			var voll_: bool = main._srv_buff(1, "spezial")
			main.buffs[1] = {}
			req_zapfen()
			if not voll_ or main._srv_buff(1, "spezial"):
				f.append("taverne zapfhahn")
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
	for i in 6:
		for nacht in [false, true]:
			ma.shot_posen.append(["tav_%d%s" % [i, "_nacht" if nacht else ""], func():
				ma.open_overlay("")
				ma.day_time = 0.8 if nacht else 0.42
				ma.prog["hausst"] = {"taverne": i, "badehaus": mini(i, 4)}
				stufen.auffrischen()
				ma._pose(n.global_transform * Vector3(-1.2, 3.6, -13.0), n.global_transform * Vector3(0, 3.2, -1.0), 0.0)])
	for e in [["tav_theke", Vector3(-1.2, 0.3, -4.0), Vector3(-4.5, 1.3, -3.2)], ["tav_balkon", Vector3(0.6, 0.3, -7.6), Vector3(-1.6, 2.8, 0)], ["tav_uhr", Vector3(-3.0, 0.3, -3.6), Vector3(-4.1, 4.6, 1.0)], ["tav_hahn", Vector3(1.0, 0.3, -5.4), Vector3(3.1, 2.2, -1.5)], ["tav_tisch", Vector3(0.6, 0.6, -8.0), Vector3(4.0, 1.4, -4.4)], ["tav_oben", Vector3(-0.5, 6.0, -11.0), Vector3(0, 2.0, -2.0)], ["tav_seite", Vector3(-7.0, 5.0, -10.0), Vector3(-3.0, 3.5, 0.5)]]:
		ma.shot_posen.append([e[0], func():
			ma.day_time = 0.45
			ma.prog["hausst"] = {"taverne": 5}
			stufen.auffrischen()
			kuckuck_t = 60.0
			ma._pose(n.global_transform * (e[1] as Vector3), n.global_transform * (e[2] as Vector3), 0.0)])
	ma.shot_posen.append(["tav_fenster", func():
		ma.prog["hausst"] = {"taverne": 2}
		ma.prog["lager"] = {"st": 3}
		stufen.auffrischen()
		ma.money = 1e9
		ma.wood_store = 300
		ma.unlocked_zone = 12
		fk.ort_auf = self
		ma._pose(n.global_transform * Vector3(-2.4, 0.5, -4.2), n.global_transform * (TRESEN + Vector3(0, 1.3, 0)), -0.1)
		ma.open_overlay("ort7")])
