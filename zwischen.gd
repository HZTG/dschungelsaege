extends "res://waldding.gd"
## vv-spaet "Zwischenhalt": In den Zonen 11 bis 24 kam oft eine halbe Stunde lang nichts Neues. Passiert dort NEU Sekunden nichts (neue Axt,
## Fähigkeit, Ausbau, Ort, Schritt einer Geschichte ...), steht ein Stück weiter im Wald eine kleine Szene zum Mitmachen. Jede kommt einmal je Runde.
## Acht Spielarten: zeit (im richtigen Moment), folgen (es läuft weg), nuss (Hütchenspiel), rennen (tippen), klopf (freimachen),
## finden (alle Teile), merken (Töne nachspielen), still (ganz ruhig stehen). Es gibt nur vorhandene Modelle und Klänge.
## Die Szenen der Zonen 13 bis 15 und 21 bis 24 stehen in zwischen2.gd, das ist auch das Teil, das waldneu.gd lädt.
## Host sucht den Platz und entscheidet, alle anderen bauen aus akt dasselbe. Stand: prog.wn.zwischen {"f": [fertige], "t": Sekunden ohne Neues, "r": Runde}

const FIG := preload("res://figuren.gd")
const NEU := 4.0 * 60.0    # nur Zeit im Wald, mit Verkaufen und Camp sind das etwa 7 Minuten. Update 197: vorher 8, da wartete man bis zu 12 Minuten
## passen in jeden Wald: Ist in der Zone alles gespielt, kommt eine davon, die man weiter vorn verpasst hat
const UEBERALL := ["loch", "raetsel", "turm", "ei", "hut", "grill", "frosch", "nuss", "stein", "affen", "rennen", "kitz", "eule", "hase", "torte", "trommeln", "fisch", "taler", "liane", "rueck", "stapel"]
## Runde 212: Szenen aus anderen Zonen, wo es sonst dünn ist: Zone 1, während man lange für die Hecke spart, Zone 7 bis 10 mit den wenigsten
## Orten, und das Ende von Zone 24. In ihrer eigenen Zone kommen sie trotzdem (Stunden davor oder danach), sonst fehlten sie dort
const FRUEH := {1: ["loch", "grill"], 7: ["hut", "stein"], 8: ["affen", "raetsel"], 9: ["trommeln", "eule"], 10: ["nuss", "torte"], 24: ["ei", "rennen"]}
const LOHN := 6.0
const WEIT := 130.0           # ist so weit weg niemand mehr da, wird die Szene abgebaut und kommt später noch einmal
const TAKT := 3.2             # zeit: ein Durchgang, von GUT0 bis GUT1 ist der richtige Moment
const GUT0 := 1.9
const GUT1 := 3.0
const TONHOCH := [0.75, 0.94, 1.12, 1.5]
const PAAR := [[0, 1], [1, 2], [0, 2]]
const BUNT := [Color(1.0, 0.45, 0.4), Color(1.0, 0.85, 0.35), Color(0.45, 0.9, 0.55), Color(0.5, 0.65, 1.0)]
## [Zone, Spielart, wie oft, Hinweis in der Nähe, [E]-Satz, Schluss, Geräusch]
var SZ := {
	"grill": [16, "zeit", 3, "Lumi: Hier riecht es nach Banane! Da vorn kocht ein Affe auf einem heißen Stein.", "[E] Die Banane wenden", "Die Banane ist perfekt gebraten.", "zisch"],
	"frosch": [16, "folgen", 1, "Lumi: Hörst du das? Da ruft ein Frosch die ganze Zeit: heiß, heiß, heiß!", "[E] Dem Frosch Wasser über die Füße gießen", "Der Frosch hat endlich kalte Füße.", "quak"],
	"nuss": [16, "nuss", 1, "Lumi: Der Affe da vorn versteckt etwas unter Kokosnüssen. Pass gut auf seine Hände auf!", "[E] Diese Nuss hochheben", "Ihr habt das Juwel gefunden. Der Affe übt jetzt heimlich weiter.", "schnatter"],
	"asche": [17, "klopf", 6, "Lumi: Der Aschehaufen da vorn schnarcht. Aschehaufen schnarchen doch nicht!", "[E] Asche wegwischen", "Unter der Asche hat ein Kapi geschlafen.", "sz_schnarch"],
	"spur": [17, "folgen", 1, "Lumi: Frische Spuren in der Asche! Komm, wir gehen ihnen nach.", "[E] Den Hasen antippen", "Der Hase ist gefunden. Er war sehr gut versteckt, sagt er.", "raschel"],
	"blumen": [17, "finden", 5, "Lumi: Die Blumen da vorn sind ganz grau. Vielleicht ist das nur Staub?", "[E] Die Asche wegpusten", "Fünf Blumen haben ihre Farbe wieder.", "raschel"],
	"klang": [18, "merken", 4, "Lumi: Vier Kristalle, und jeder kann nur einen Ton. Hör zu und spiel es nach!", "[E] Den Kristall anschlagen", "Die Kristalle haben ihr Lied wieder.", "z_kling"],
	"licht": [18, "folgen", 1, "Lumi: Da ist gerade ein Kristall weggerollt. Und er hat gekichert!", "[E] Den Kristall festhalten", "Der Kristall ist gefangen. Er hat vor Freude gefunkelt.", "kicher"],
	"stein": [18, "klopf", 5, "Lumi: In dem dicken Stein da vorn klopft jemand. Klopf doch mal zurück!", "[E] An den Stein klopfen", "Der Stein war bewohnt. Entschuldigung!", "klopf"],
	"affen": [19, "finden", 3, "Lumi: Ich höre drei Affen kichern. Sie spielen Verstecken, und du bist dran mit Suchen.", "[E] Gefunden!", "Alle drei Affen sind gefunden.", "kicher"],
	"rennen": [19, "rennen", 1, "Lumi: Da vorn stehen zwei Schnecken am Start. Welche ist wohl schneller?", "[E] Auf diese Schnecke tippen", "Das Schneckenrennen ist vorbei. Die Schnecken sind völlig außer Atem.", "raschel"],
	"kitz": [19, "still", 10, "Lumi: Psst, da ist ein Kitz! Geh näher heran und bleib dann ganz still stehen.", "", "Das Kitz hat sich zu euch gelegt.", "raschel"],
	"wolke": [20, "folgen", 1, "Lumi: Die kleine Wolke da vorn hat sich verlaufen. Schnapp sie dir!", "[E] An der Wolke ziehen", "Die kleine Wolke hat sich ausgeweint.", "pusten"],
	"glocken": [20, "finden", 3, "Lumi: Im Nebel bimmelt es. Drei Glocken müssen das sein. Geh den Tönen nach.", "[E] Die Glocke läuten", "Alle drei Glocken klingen zusammen.", "bell"],
	"eule": [20, "zeit", 3, "Lumi: Die Eule da vorn traut sich nicht zu fliegen. Schubs sie an, wenn der Wind kommt!", "[E] Der Eule Schwung geben", "Die Eule kann fliegen.", "huhu"]}

const ASCHE := [1.0, 0.7, 0.72, 0.66, 0.7]  # Größe der Klumpen im Aschehaufen
var akt := {}                 # {id, o: [Orte], ry, n: Stand, x: Zusatz, e: fertig}
var fk: Node
var node: Node3D
var tl := {}                  # Teile der Szene
var fig := {}                 # Figur mit Sprechblase
var uhr := 0.0
var foto := false  # nur für die Bilder: die Uhr steht im richtigen Moment
var ruf_t := 0.0
var schon_gesagt := ""
var sig := 0
var warte := 0.0              # Host: bis zum nächsten Versuch
var leer_t := 0.0
var sende_t := 0.0
var ende_t := -1.0
var wo_war := {}              # Host: Spieler -> letzter Ort
var spiel_t := -1.0           # läuft gerade etwas ab (Vorspielen, Mischen, Rennen)? Sekunden seit dem Start
var gespielt := 0
var zu_ms := 0                # Host: bis dahin zählt kein neuer Griff (falsch geraten, es wird neu gemischt)
var letzter := [0, -1, 0]     # Host: [Spieler, Teil, ms], damit zwei im selben Augenblick nur einmal zählen


func art() -> String:
	return SZ[akt.id][1] if not akt.is_empty() else ""


func fertige() -> Array:
	return main.prog.get("wn", {}).get(id, {}).get("f", [])


# ---------------------------------------------------------------- Host

## Woran man merkt, dass gerade etwas Neues kam
func _sig() -> int:
	var p: Dictionary = main.prog
	return hash([main.unlocked_zone, main.tool_tier(), main.weapon_level, p.get("st_lvl", {}), main.faehig.LISTE.keys().map(func(k): return p.get(k, 0)), p.get("eck", {}).get("f", {}),
		p.get("spaet", {}).get("e", {}), p.get("zq", {}), p.get("herz", []), p.get("wuensche", {}), p.get("waechter", 0), p.get("wubau", {}).get("teil", {}), main.funktionen.wunder.anzahl()])


func takt(an: bool) -> void:
	fk = main.funktionen.waldzufall
	if not an or not multiplayer.is_server():
		return
	if not akt.is_empty():
		_host_szene()
		return
	var da := []
	for p in fk.im_wald():
		var z: int = main.zone_at(p.global_position)
		if (z >= 11 and z <= 24 or z in FRUEH) and z <= int(main.unlocked_zone):
			da.append([p, z])
	if da.is_empty():
		return
	var f := fach()
	var runde := int(main.prog.get("runde", {}).get("nr", 0))
	if int(f.get("r", 0)) != runde:
		f["r"] = runde
		f["f"] = []
	var s := _sig()
	f["t"] = float(f.get("t", 0.0)) + 0.5 if s == sig or sig == 0 else 0.0
	sig = s
	warte -= 0.5
	if float(f.t) < NEU or warte > 0.0 or main.grossmomente.laeuft() or main.film.an:
		return
	warte = 20.0
	var e: Array = da.pick_random()
	var k := szene(e[1])
	if k != "" and main.ereignisse.darf("zwischen:" + k) and not starten(k, e[0].global_position, Vector3(-sin(e[0].yaw), 0, -cos(e[0].yaw))):
		main.ereignisse.doch_nicht("zwischen:" + k)


## Die nächste Szene für Zone z, "" = alles gespielt
func szene(z: int) -> String:
	for k in SZ:
		if int(SZ[k][0]) == z and not k in fertige():
			return k
	for k in FRUEH.get(z, []):
		if not _merk(z, k) in fertige():
			return k
	for k in UEBERALL:
		if int(SZ[k][0]) < z and not k in fertige():
			return k
	return ""


## So steht die Szene in der Liste der gespielten
func _merk(z: int, k: String) -> String:
	return "frueh_" + k if k in FRUEH.get(z, []) else k


## Freie Stelle in derselben Zone. Erst in Richtung ri, sonst irgendwo
func _stelle(p: Vector3, von: float, bis: float, r: float, ri := Vector3.ZERO) -> Vector3:
	for v in 6:
		var q: Vector3 = fk.stelle(p, von, bis, r, ri if v < 3 else Vector3.ZERO)
		if q != Vector3.INF and main.zone_at(q) == main.zone_at(p):
			return q
	return Vector3.INF


func starten(k: String, p: Vector3, vor: Vector3) -> bool:
	var o := _stelle(p, 18.0, 32.0, 2.4, vor)
	if o == Vector3.INF:
		return false
	var orte := [o]
	var a: String = SZ[k][1]
	var mehr: int = 3 if a == "folgen" or k in ["affen", "glocken"] else 0
	for v in mehr * 4:
		if orte.size() > mehr:
			break
		var q := _stelle(orte[-1], 8.0, 13.0, 1.1, (o - main._flat(p)).normalized()) if a == "folgen" else _stelle(o, 5.0, 12.0, 1.0)
		if q != Vector3.INF and orte.all(func(w): return w.distance_to(q) > 4.5):
			orte.append(q)
	if orte.size() <= mehr:
		return false
	if k in ["affen", "glocken"]:
		orte.remove_at(0)
	if a == "bring":  # dorthin wird es getragen
		orte.append(_stelle(o, 13.0, 19.0, 2.0))
		if orte[1] == Vector3.INF:
			return false
	var zu: Vector3 = main._flat(p) - o
	akt = {"id": k, "o": orte, "ry": atan2(-zu.x, -zu.z), "n": 0, "x": _wuerfeln(a), "e": 0}
	leer_t = 0.0
	_senden()
	return true


## Zufall einer Runde: Nüsse [wo das Juwel liegt, drei Tausche], Töne [vier Nummern], Rennen [welche gewinnt]
func _wuerfeln(a: String) -> Array:
	match a:
		"nuss":
			return [randi() % 3, randi() % 3, randi() % 3, randi() % 3]
		"merken":
			return [randi() % 4, randi() % 4, randi() % 4, randi() % 4]
		"rennen":
			return [randi() % 2, -1]
	return []


func _host_szene() -> void:
	sende_t -= 0.5
	if sende_t <= 0.0:  # auch für alle, die gerade erst dazukommen
		sende_t = 4.0
		_senden()
	var o := punkt()
	var pl: Array = main.players_node.get_children()
	leer_t = leer_t + 0.5 if pl.all(func(p): return main._flat(p.global_position).distance_to(o) > WEIT) else 0.0
	if leer_t > 60.0:
		_weg_host()
		fach()["t"] = NEU * 0.7
		return
	if int(akt.e) == 1:
		return
	if art() == "folgen" and int(akt.n) < akt.o.size() - 1 and pl.any(func(p): return main._flat(p.global_position).distance_to(o) < 4.6):
		akt.n = int(akt.n) + 1
		_senden()
	elif art() == "still":
		var ruhig := 0
		for p in pl:
			var w: Vector3 = p.global_position
			if main._flat(w).distance_to(o) < 10.0:
				ruhig = maxi(ruhig, 1) if w.distance_to(wo_war.get(p.peer_id, w)) < 0.12 else 2
			wo_war[p.peer_id] = w
		if ruhig > 0:
			akt.n = clampi(int(akt.n) + (1 if ruhig == 1 else -3), 0, SZ[akt.id][2])
			_senden()
			if int(akt.n) >= int(SZ[akt.id][2]):
				_fertig("")


## an alle, mit der Uhr der Szene: wer dazukommt, sieht denselben Augenblick wie der Host
func _senden() -> void:
	akt.t = uhr
	alle("akt", [akt])


## Host: tut f nach sek Sekunden, wenn dieselbe Szene dann noch da und so weit ist wie jetzt
func _spaeter(sek: float, f: Callable) -> void:
	var dies := [akt.id, akt.o[0], akt.e]
	get_tree().create_timer(sek).timeout.connect(func():
		if not akt.is_empty() and dies == [akt.id, akt.o[0], akt.e]:
			f.call())


func _weg_host() -> void:
	akt = {}
	alle("akt", [{}])


## Wo spielt es gerade?
func punkt(i := -1) -> Vector3:
	if art() == "folgen":
		return akt.o[int(akt.n)]
	if i >= 0 and i < akt.o.size() and akt.o.size() > 1:
		return akt.o[i]
	return akt.o[0]


## Host: jemand drückt [E]
func bitte(s: int, _was: String, i: int) -> void:
	if akt.is_empty() or int(akt.e) == 1 or i < 0 or i > 4 or (s == 1 and not bei(s, punkt(i), 7.0)):
		return
	var dies := [akt.id, akt.o[0]]
	var wann := uhr
	if not await main.netzwelt.war_bei(s, punkt(i), 7.0):
		return
	if akt.is_empty() or dies != [akt.id, akt.o[0]] or int(akt.e) == 1 or Time.get_ticks_msec() < zu_ms:
		return
	if art() in ["merken", "reihe"] and i < 4:  # zwei tippen zugleich auf dasselbe: einmal zählt
		if letzter[0] != s and letzter[1] == i and Time.get_ticks_msec() - int(letzter[2]) < 500:
			return
		letzter = [s, i, Time.get_ticks_msec()]
	_zug(s, i, wann)


func _zug(s: int, i: int, wann: float) -> void:
	var gut := true
	match art():
		"klopf":
			akt.n = int(akt.n) + 1
		"zeit":
			gut = fposmod(wann - (0.0 if s == 1 else 0.15) - GUT0 + 0.3, TAKT) < GUT1 - GUT0 + 0.55  # beim Gast ist der Weg hin und zurück dabei
			if gut:
				akt.n = int(akt.n) + 1
		"folgen":
			if int(akt.n) < akt.o.size() - 1:
				return
		"finden":
			if i >= int(SZ[akt.id][2]) or int(akt.n) & (1 << i):
				return
			akt.n = int(akt.n) | (1 << i)
		"nuss":
			if i > 2:
				return
			gut = i == nuss_platz(akt.x, 3)
			if not gut:
				akt.x = _wuerfeln("nuss")
				zu_ms = Time.get_ticks_msec() + 3000
		"rennen":
			if i > 1 or int(akt.x[1]) >= 0:
				return
			akt.x[1] = i
		"merken":
			if i > 3:  # noch einmal vorspielen
				alle("tat", [4, true])
				return
			gut = int(akt.x[int(akt.n)]) == i
			akt.n = int(akt.n) + 1 if gut else 0
		_:
			return
	alle("tat", [i, gut])
	_senden()
	var fertig := gut
	match art():
		"klopf", "zeit", "merken":
			fertig = int(akt.n) >= int(SZ[akt.id][2])
		"finden":
			fertig = int(akt.n) == (1 << int(SZ[akt.id][2])) - 1
		"rennen":  # erst ins Ziel kriechen lassen
			fertig = false
			_spaeter(11.0, _fertig.bind(main._pname(s)))
	if fertig:
		_fertig(main._pname(s))


func _fertig(_wer: String) -> void:
	var f := fach()
	if not f.has("f"):
		f["f"] = []
	f.f.append(_merk(main.zone_at(akt.o[0]), akt.id))
	if akt.id == "frosch":
		f["zog"] = 1  # ab jetzt wohnt er in Zone 15, froschbad.gd
	f["t"] = 0.0
	akt.e = 1
	var g: float = n.lohn(LOHN)
	main._send_team(0, "Im Wald: %s +%s Geld" % [SZ[akt.id][5], main.fmt(g)])
	alle("ende", [akt.id])
	n.melden()
	_spaeter(14.0, _weg_host)


## Prüf-Spieler: macht die Szene fertig, gibt die Sekunden zurück, die ein Mensch dafür braucht
func bot() -> float:
	if akt.is_empty() or int(akt.e) == 1:
		return 0.0
	_fertig("Bot")
	_weg_host()
	return 50.0


## Unter welchem Platz liegt das Juwel nach so vielen Tauschen?
static func nuss_platz(x: Array, bis: int) -> int:
	var p := int(x[0])
	for k in bis:
		var t: Array = PAAR[int(x[k + 1])]
		if p in t:
			p = t[1] if p == t[0] else t[0]
	return p


# ---------------------------------------------------------------- Alle

func fx(was: String, dat: Array) -> void:
	match was:
		"akt":
			var neu: Dictionary = dat[0]
			var alt := akt
			if neu.is_empty():
				akt = {}
				_abbauen()
				return
			akt = neu.duplicate(true)
			var gleich: bool = node != null and not alt.is_empty() and alt.id == akt.id and alt.o[0] == akt.o[0]
			if not gleich:
				_abbauen()
				_bauen()
			elif alt.x != akt.x and art() == "nuss":
				spiel_t = -1.6  # kurz zeigen, dass die Nuss leer war
			if absf(uhr - float(akt.get("t", uhr))) > 0.15:
				uhr = akt.t
		"tat":
			if node:
				_tat(int(dat[0]), bool(dat[1]))
		"ende":
			if node:
				ende_t = 0.0
				_ende()


func _abbauen() -> void:
	if node:
		if not headless:
			main.chips(node.global_position + Vector3(0, 0.6, 0), Color(0.55, 0.65, 0.4), 16)
		node.queue_free()
	node = null
	tl = {}
	fig = {}
	ende_t = -1.0
	spiel_t = -1.0


func m(glb: String, name_: String, pos := Vector3.ZERO, gr := 1.0, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi: MeshInstance3D = main.funktionen.teil(eltern if eltern else node, glb, name_, pos, ry, gr)
	if glb in ["ecken", "runden", "grossmomente", "verborgen", "letzte"]:  # nur Farben an den Ecken
		mi.material_override = main.zonen.blick_stoff
	mi.visibility_range_end = 95.0
	return mi


## Farbe über ein Modell legen (0 = weg)
func _farbe(mi: MeshInstance3D, c: Color, stark: float) -> void:
	var o := mi.material_overlay as StandardMaterial3D
	if o == null:
		o = StandardMaterial3D.new()
		o.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_overlay = o
	o.albedo_color = Color(c, stark)


func lokal(i: int) -> Vector3:
	return node.to_local(akt.o[i])


func _bauen() -> void:
	node = Node3D.new()
	node.name = "Zwischenhalt"
	main.add_child(node)
	node.global_transform = Transform3D(Basis(Vector3.UP, float(akt.ry)), akt.o[0])
	uhr = 0.0
	ruf_t = 2.0
	ende_t = -1.0
	spiel_t = -1.0
	gespielt = -1
	match akt.id:
		"grill":
			tl.stein = m("einfall168", "FlachStein", Vector3(0, 0, -0.2), 8.0)
			tl.banane = m("fruechte", "Banane", Vector3(0, 0.95, -0.2), 1.1, 0.0)
			tl.banane.rotation.z = PI / 2
			fig = FIG.bauen(main, node, "affe", Vector3(0, 0, 1.1), 0.0, 0, "Hut_koehler")
			licht(node, Vector3(0, 1.4, -0.2), Color(1.0, 0.5, 0.2), 6.0, 1.4)
		"frosch":
			tl.wer = Node3D.new()
			node.add_child(tl.wer)
			m("tiere", "Frosch", Vector3.ZERO, 3.2, 0.0, tl.wer)
			fig = {"n": tl.wer}
		"nuss":
			fig = FIG.bauen(main, node, "affe", Vector3(0, 0, 1.2), 0.0)
			tl.juwel = m("fruechte", "Juwel", Vector3(0, 0.1, -0.4), 0.6)
			for i in 3:
				tl["n%d" % i] = m("fruechte", "Kokos", Vector3(i - 1, 0, -0.4), 1.0)
		"asche":
			tl.kapi = m("transport", "Kapi", Vector3(0, -0.1, 0), 1.0, 0.3)
			for i in 5:  # ein Haufen aus Klumpen, jeder Wisch nimmt etwas weg
				tl["h%d" % i] = m("winter", "SchneeStein", [Vector3(0, 0.3, 0), Vector3(0.7, 0.1, 0.3), Vector3(-0.7, 0.1, -0.2), Vector3(0.1, 0.1, 0.9), Vector3(-0.1, 0.1, -0.9)][i], ASCHE[i], i * 1.3)
				_farbe(tl["h%d" % i], Color(0.5, 0.48, 0.47), 0.85)
			fig = {"n": tl.kapi}
		"spur":
			tl.wer = m("runden", "Hase", lokal(akt.o.size() - 1), 1.0, 0.4)
			for i in akt.o.size() - 1:
				var a := lokal(i)
				var b := lokal(i + 1)
				var k := int(a.distance_to(b) / 0.9)
				for j in k:
					var q := a.lerp(b, float(j) / k) + (b - a).cross(Vector3.UP).normalized() * (0.18 if j % 2 else -0.18)
					var ab := m("ecken", "Abdruck", q + Vector3(0, 0.03, 0), 0.42, atan2(-(b - a).x, -(b - a).z))
					_farbe(ab, Color(0.12, 0.11, 0.12), 0.75)
					ab.set_meta("teil", i)
					tl["a%d_%d" % [i, j]] = ab
			fig = {"n": tl.wer}
		"blumen":
			for i in 5:
				tl["b%d" % i] = m("grossmomente", "FarbBlume", _platz(i), 0.85 + 0.12 * (i % 3), i * 1.1)
				_farbe(tl["b%d" % i], Color(0.42, 0.41, 0.41), 0.93)
		"klang":
			for i in 4:
				tl["k%d" % i] = m("zonen", "KristallGruppe", _platz(i) + Vector3(0, -0.15, 0), 0.42 + 0.07 * i, i * 1.7)
				_farbe(tl["k%d" % i], BUNT[i], 0.35)
			tl.mitte = m("ecken", "Rufstein", Vector3.ZERO, 0.55)
		"licht":
			tl.wer = Node3D.new()
			node.add_child(tl.wer)
			var kr := m("inseln", "Eiskristall", Vector3(0, -0.25, 0), 1.5, 0.0, tl.wer)
			_farbe(kr, Color(0.7, 1.0, 1.0), 0.3)
			licht(tl.wer, Vector3(0, 0.6, 0), Color(0.55, 0.9, 1.0), 7.0, 2.2)
			fig = {"n": tl.wer}
		"stein":
			tl.stein = m("werkzeuge2", "SteinBrocken", Vector3.ZERO, 3.4)
			tl.igel = m("ecken", "Igel", Vector3(0, 0.0, 0), 1.0)
			tl.igel.visible = false
			fig = {"n": tl.igel}
		"affen":
			for i in 3:
				var q := lokal(i)
				m("zonen", "PilzGruppe", q, 1.5, i * 2.0)
				var nach := q.normalized() * 0.75 if q.length() > 0.5 else Vector3(0, 0, 0.75)
				tl["a%d" % i] = FIG.bauen(main, node, "affe", q + nach, atan2(q.x, q.z))
		"rennen":
			for i in 2:
				tl["s%d" % i] = m("einfall168", "Schnecke", _platz(i), 2.2, -PI / 2)
				main.funktionen.schild(tl["s%d" % i], str(i + 1), Vector3(0, 0.72, 0), 60, Color(0.9, 0.2, 0.15) if i == 0 else Color(0.15, 0.35, 0.85)).billboard = BaseMaterial3D.BILLBOARD_ENABLED
				tl["f%d" % i] = {"n": tl["s%d" % i]}
			for x in [-1.9, 1.9]:
				main.funktionen.kiste(node, Vector3(0.09, 0.03, 2.4), Vector3(x, 0.015, 0), Color(0.95, 0.92, 0.85))
		"kitz":
			tl.wer = m("ecken", "Kitz", Vector3(0, 0, 4.0), 1.0)
			tl.liegt = m("ecken", "KitzLiegt", Vector3.ZERO, 1.0)
			tl.liegt.visible = false
			fig = {"n": tl.wer}
		"wolke":
			tl.wer = Node3D.new()
			node.add_child(tl.wer)
			m("koennen", "DampfWolke", Vector3(0, 1.5, 0), 1.25, 0.0, tl.wer)
			fig = {"n": tl.wer}
		"glocken":
			for i in 3:
				m("inseln", "Pfosten", lokal(i) + Vector3(0, 0.3, 0), 1.0)
				tl["g%d" % i] = m("ecken", "Glocke", lokal(i) + Vector3(0.42, 1.76, 0), 1.1)
				main.funktionen.kiste(node, Vector3(0.62, 0.1, 0.1), lokal(i) + Vector3(0.25, 1.8, 0), Color(0.42, 0.28, 0.16))
		"eule":
			tl.stumpf = m("winter", "Stumpf", Vector3.ZERO, 2.5)
			tl.wer = m("tiere", "Eule", Vector3(0, 1.1, 0), 1.7)
			fig = {"n": tl.wer}
	if art() == "folgen":
		tl.wo = node.to_global(Vector3.ZERO)
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh and mi.mesh.get_aabb().size.length() * mi.scale.x < 1.6:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Feste Plätze der Teile (Nüsse, Blumen, Kristalle, Schnecken)
func _platz(i: int) -> Vector3:
	match akt.id:
		"nuss":
			return Vector3(1 - i, 0, -0.4)
		"rennen":
			return Vector3(1.6, 0, -0.55 + 1.1 * i)
		"klang":
			return [Vector3(1.9, 0, 0.2), Vector3(0.75, 0, 1.6), Vector3(-0.75, 0, 1.6), Vector3(-1.9, 0, 0.2)][i]
		"blumen":
			return [Vector3(0, 0, -0.3), Vector3(1.5, 0, 0.6), Vector3(-1.4, 0, 0.9), Vector3(0.9, 0, -1.6), Vector3(-1.2, 0, -1.3)][i]
	return Vector3.ZERO


func sagt(text: String, sek := 2.8, hoch := 1.7, wer := {}) -> void:
	fk.sagt(wer if not wer.is_empty() else fig, hoch, text, sek)


## Jemand hat etwas getan
func _tat(i: int, gut: bool) -> void:
	var o := punkt(i)
	match akt.id:
		"grill":
			ton("schwung", o, 0.0, 1.0)
			main.chips(o + Vector3(0, 1.0, 0), Color(1.0, 0.8, 0.3) if gut else Color(0.3, 0.2, 0.15), 14)
			tl.banane.create_tween().tween_property(tl.banane, "rotation:x", tl.banane.rotation.x + PI, 0.35)
			sagt(["Genau so!", "Oh, das duftet!", "Du hast das schon einmal gemacht!"][randi() % 3] if gut else ["Zu früh! Warte, bis sie golden ist.", "Halt! Erst wenn sie golden glänzt."][randi() % 2])
		"eule":
			ton("wusch", o, 0.0, 1.2)
			if gut:
				var tw: Tween = tl.wer.create_tween()
				tw.tween_property(tl.wer, "position:y", 2.0 + 0.7 * int(akt.n), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(tl.wer, "position:y", 1.1, 0.9)
			sagt(["Huhu! Fast!", "Ich habe geflattert!", "Noch einmal, bitte!"][randi() % 3] if gut else ["Ohne Wind? Niemals.", "Ich warte lieber auf den Wind."][randi() % 2], 2.6, 1.3)
		"nuss":
			if gut:
				return
			ton("schwung", o, 0.0, 0.8)
			tl["n%d" % i].set_meta("hoch", 1.0)
			sagt(["Leer! Haha! Noch einmal!", "Daneben! Ich mische neu."][randi() % 2])
		"asche":
			ton("raschel", o, 0.0, 0.8)
			for k in 3:
				main.chips(o + Vector3(randf_range(-0.8, 0.8), 0.9, randf_range(-0.8, 0.8)), Color(0.55, 0.53, 0.52), 16)
		"stein":
			ton("stein", o, 0.0, 0.9 + 0.08 * int(akt.n))
			main.chips(o + Vector3(0, 1.2, 0), Color(0.6, 0.6, 0.66), 14)
			tl.stein.scale = Vector3.ONE * 3.2
			if int(akt.n) in [1, 3]:
				main.float_text(o + Vector3(0, 2.7, 0), "Klopf klopf!" if int(akt.n) == 1 else "Ja doch, ich komme!", Color(1.0, 0.95, 0.8), 44)
		"blumen":
			ton("marimba", o, 0.0, [0.75, 0.84, 0.94, 1.12, 1.26][clampi(i, 0, 4)])
			main.chips(node.to_global(_platz(i)) + Vector3(0, 1.2, 0), Color(0.55, 0.53, 0.52), 18)
		"affen":
			ton("schnatter", o, 2.0, 1.0 + 0.12 * i)
			sagt(["Mist! Gefunden!", "Wie hast du mich gesehen?", "Ich habe doch gar nicht gekichert!"][i % 3], 3.0, 1.7, tl["a%d" % i])
			tl["a%d" % i].n.create_tween().tween_property(tl["a%d" % i].n, "position:y", 0.9, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		"glocken":
			ton("bell", o, 0.0, TONHOCH[i])
			tl["g%d" % i].set_meta("los", 1.0)
		"rennen":
			spiel_t = 0.0
			ton("trillerpfeife", o, -4.0)
			sagt("Endlich! Ich bin so schnell, mir wird schwindelig!", 3.4, 1.15, tl["f%d" % i])
		"klang":
			if i == 4:
				_vorspielen()
				return
			_kling(i)
			if not gut:
				main.float_text(o + Vector3(0, 2.2, 0), "Falscher Ton! Hör noch einmal zu.", Color(1.0, 0.8, 0.5), 44)
				get_tree().create_timer(1.3).timeout.connect(func():
					if node and not akt.is_empty() and akt.id == "klang":
						_vorspielen())


func _kling(i: int) -> void:
	ton("marimba", node.to_global(_platz(i)), 2.0, TONHOCH[i])
	tl["k%d" % i].set_meta("an", 1.0)
	main.chips(node.to_global(_platz(i)) + Vector3(0, 1.4, 0), BUNT[i], 10)


func _vorspielen() -> void:
	spiel_t = 0.0
	gespielt = 0


## Der Schluss, danach verschwindet die Szene
func _ende() -> void:
	var o: Vector3 = main._flat(punkt(0)) if akt.id != "frosch" else punkt()
	ton("perfekt", o, 0.0, 1.0)
	match akt.id:
		"grill":
			sagt("Außen knusprig, innen Banane. Du darfst mein Koch werden!", 5.0)
		"frosch":
			ton("zisch", o, 0.0, 1.0)
			tl.dampf = m("koennen", "DampfWolke", node.to_local(o) + Vector3(0, 0.3, 0), 0.6)
			sagt("Aaaaah. Danke. Ich ziehe in den Sumpf.", 5.0, 1.2)
		"nuss":
			sagt("Du hast geschummelt! Du hast hingeschaut!", 5.0)
			ton("schnatter", o, 2.0, 1.2)
		"asche":
			ton("quiek", o, 2.0, 0.7)
			for k in 6:
				main.chips(o + Vector3(0, 1.0, 0), Color(0.55, 0.53, 0.52), 24)
			sagt("Hatschi! Ist schon wieder Montag?", 5.0, 1.8)
		"spur":
			sagt("Na gut. Jetzt zähle ich, und du versteckst dich.", 5.0, 2.2)
		"blumen", "klang", "glocken":
			main.confetti_at(o + Vector3(0, 1.5, 0))
			if akt.id == "glocken":
				for i in 3:
					ton("bell", punkt(i), 0.0, TONHOCH[i])
					tl["g%d" % i].set_meta("los", 1.0)
		"licht":
			ton("funkeln", o, 2.0, 1.2)
			sagt("Hihihi! Das kitzelt!", 4.0, 1.4)
			for c in BUNT:
				main.chips(o + Vector3(0, 0.8, 0), c, 24)
		"stein":
			ton("fall", o, -6.0, 1.5)
			tl.stein.visible = false
			tl.igel.visible = true
			for i in 6:
				m("werkzeuge2", "SteinBrocken", Vector3(cos(i * TAU / 6.0), -0.1, sin(i * TAU / 6.0)) * 1.25, 0.9, i)
				m("inseln", "Eiskristall", Vector3(cos(i * TAU / 6.0 + 0.5), 0, sin(i * TAU / 6.0 + 0.5)) * 1.0, 1.1, i)
			main.chips(o + Vector3(0, 1.0, 0), Color(0.6, 0.6, 0.66), 40)
			sagt("Besetzt! Kann man hier nicht einmal in Ruhe wohnen?", 5.5, 1.8)
		"affen":
			sagt("Morgen suchst du wieder. Wir üben bis dahin.", 5.0, 1.7, tl.a0)
		"rennen":
			var g: int = akt.x[0]
			sagt("Gewonnen! Danke für deinen Tipp. Jetzt brauche ich eine Woche Urlaub." if int(akt.x[1]) == g else "Gewonnen! Auf mich hat ja keiner getippt.", 5.0, 1.15, tl["f%d" % g])
		"kitz":
			tl.liegt.position = tl.wer.position
			tl.liegt.rotation = tl.wer.rotation
			tl.liegt.visible = true
			tl.wer.visible = false
			ton("herz", o)
			main.chips(o + Vector3(0, 1.2, 0), Color(1.0, 0.55, 0.65), 24)
		"wolke":
			ton("l_regen", o, 0.0, 1.2)
			tl.bogen = m("ecken", "Regenbogen", node.to_local(o) + Vector3(0, -0.4, 1.2), 0.13, PI)
			sagt("Das hat gutgetan. Jetzt bin ich wieder leicht.", 5.0, 3.3)
		"eule":
			ton("huhu", o, 2.0, 1.2)
			sagt("Ich fliege! Huhuuu! Schaut mal, ohne Hände!", 5.0, 1.2)


func bild(delta: float) -> void:
	uhr += 0.0 if foto else delta
	if node == null or akt.is_empty() or main.local_player == null:
		return
	var o := punkt()
	var weit: float = main._flat(ich()).distance_to(o)
	if weit > 100.0:
		return
	if schon_gesagt != akt.id and weit < 48.0 and not headless:
		schon_gesagt = akt.id
		main.notify_local(tr(SZ[akt.id][3]))
	ruf_t -= delta
	if ruf_t <= 0.0 and ende_t < 0.0:
		ruf_t = randf_range(4.0, 6.0)
		_ruf(o)
	if ende_t >= 0.0:
		ende_t += delta
	if spiel_t < 0.0 and gespielt < 0 and art() in ["nuss", "merken"] and weit < 7.5:  # geht los, sobald jemand zuschaut
		_vorspielen()
	elif gespielt >= 0:
		spiel_t += delta
	_bewegen(delta)


func _ruf(o: Vector3) -> void:
	var g: String = SZ[akt.id][6]
	match akt.id:
		"frosch":
			sagt(["Heiß!", "Heiß, heiß, heiß!", "Aua, meine Füße!"][randi() % 3], 1.8, 1.2)
		"asche":
			main.float_text(o + Vector3(0, 2.4, 0), "Chrrr ...", Color(0.95, 0.95, 0.9), 44)
		"licht":
			sagt("Hihi!", 1.4, 1.4)
		"glocken":  # nur die Glocken, die noch niemand gefunden hat
			for i in 3:
				if not int(akt.n) & (1 << i):
					get_tree().create_timer(i * 0.7).timeout.connect(ton.bind("bell", punkt(i), -4.0, TONHOCH[i]))
			return
		"wolke":
			sagt(["Wo ist denn der Himmel?", "Mama?"][randi() % 2], 2.4, 3.3)
	ton(g, o, 0.0, randf_range(0.95, 1.15))


func _bewegen(delta: float) -> void:
	var t := fposmod(uhr, TAKT)
	match akt.id:
		"grill":
			var gold := smoothstep(GUT0 - 0.5, GUT0, t) * (1.0 - smoothstep(GUT1, TAKT, t))
			_farbe(tl.banane, Color(1.0, 0.62, 0.12), 0.75 * gold if ende_t < 0.0 else 0.75)
			tl.banane.scale = Vector3.ONE * (1.1 + 0.18 * gold)
			fig.arm_r.rotation.x = 1.0 + 0.5 * sin(uhr * 4.0)
			fig.kopf.rotation.x = -0.25
		"eule":
			if ende_t >= 0.0:
				var w := ende_t * 1.5
				tl.wer.position = Vector3(sin(w) * minf(6.0, w), 1.1 + ende_t * 1.1, cos(w) * minf(6.0, w))
				tl.wer.rotation.y = w - PI / 2
				return
			if t > GUT0 and t - delta <= GUT0 and not headless:
				ton("z_wind", punkt(), 0.0, 1.5)
				for k in 5:
					main.chips(punkt() + Vector3(randf_range(-3, 3), randf_range(1, 3), randf_range(-2, 2)), Color(0.8, 0.95, 0.85), 6)
			tl.wer.rotation.z = (0.22 if t > GUT0 and t < GUT1 else 0.05) * sin(uhr * 9.0)
		"nuss":
			var s := spiel_t
			for i in 3:  # i = Nuss, sie wandert von Platz zu Platz
				var p := float(i)
				var bogen := 0.0
				var j := i
				for k in 3:
					var u := clampf((s - 2.0 - 0.8 * k) / 0.65, 0.0, 1.0) if gespielt >= 0 else 0.0
					var paar: Array = PAAR[int(akt.x[k + 1])]
					if j in paar:
						var nach: int = paar[1] if j == paar[0] else paar[0]
						if u < 1.0:
							p = lerpf(j, nach, smoothstep(0.0, 1.0, u))
							bogen = sin(u * PI) * (0.5 if j < nach else -0.5)
							break
						j = nach
					p = j
					if u < 1.0:
						break
				var nn: MeshInstance3D = tl["n%d" % i]
				nn.position = Vector3(1.0 - p, 0, -0.4 + bogen)
				var auf := smoothstep(0.0, 0.5, s) * (1.0 - smoothstep(1.2, 1.7, s)) if gespielt >= 0 and i == int(akt.x[0]) else 0.0
				if ende_t >= 0.0 and i == int(akt.x[0]):
					auf = 1.0
				var h := maxf(auf, float(nn.get_meta("hoch", 0.0)))
				nn.set_meta("hoch", maxf(0.0, float(nn.get_meta("hoch", 0.0)) - delta * 0.7))
				nn.position.y = h * 0.8
				if i == int(akt.x[0]):
					tl.juwel.position = Vector3(nn.position.x, 0.1, nn.position.z)
					tl.juwel.visible = auf > 0.05
			fig.arm_l.rotation.x = 1.2 + 0.4 * sin(uhr * 9.0) if s > 2.0 and s < 4.4 else 0.4
			fig.arm_r.rotation.x = 1.2 - 0.4 * sin(uhr * 9.0) if s > 2.0 and s < 4.4 else 0.4
		"asche":
			var weg_ := float(akt.n) / 6.0 if ende_t < 0.0 else 1.0
			for i in 5:
				var h: MeshInstance3D = tl["h%d" % i]
				var gr: float = ASCHE[i] * (1.0 - weg_)
				h.scale = h.scale.lerp(Vector3.ONE * maxf(0.01, gr) * (1.0 + 0.02 * sin(uhr * 2.0)), minf(1.0, delta * 6.0))
				h.visible = weg_ < 1.0
			tl.kapi.rotation.z = 0.25 * sin(uhr * 30.0) * maxf(0.0, 1.0 - ende_t) if ende_t >= 0.0 else 0.0
		"spur":
			for k in tl:
				if str(k).begins_with("a"):
					tl[k].visible = int(tl[k].get_meta("teil")) <= int(akt.n)
			tl.wer.visible = int(akt.n) >= akt.o.size() - 1
			tl.wer.position.y = absf(sin(uhr * 7.0)) * 0.35 if ende_t >= 0.0 else 0.0
		"blumen":
			for i in 5:
				var an := bool(int(akt.n) & (1 << i))
				var b: MeshInstance3D = tl["b%d" % i]
				var c: Color = (b.material_overlay as StandardMaterial3D).albedo_color
				_farbe(b, c, move_toward(c.a, 0.0 if an else 0.93, delta * 1.8))
				b.rotation.z = 0.06 * sin(uhr * (3.0 if an else 0.8) + i)
		"klang":
			if gespielt >= 0 and gespielt < 4 and spiel_t > 0.6 + 0.62 * gespielt:
				_kling(int(akt.x[gespielt]))
				gespielt += 1
			for i in 4:
				var k: MeshInstance3D = tl["k%d" % i]
				var an := maxf(0.0, float(k.get_meta("an", 0.0)) - delta * 2.0)
				if ende_t >= 0.0:
					an = 0.5 + 0.5 * sin(ende_t * 6.0 + i * 1.6)
				k.set_meta("an", an)
				_farbe(k, BUNT[i].lerp(Color.WHITE, an * 0.4), 0.3 + 0.6 * an)
				k.scale = Vector3.ONE * (0.42 + 0.07 * i) * (1.0 + 0.12 * an)
		"stein":
			tl.stein.scale = tl.stein.scale.lerp(Vector3.ONE * 3.4, minf(1.0, delta * 8.0))
			tl.stein.rotation.z = 0.05 * sin(uhr * 24.0) if fposmod(uhr, 4.0) < 0.5 else 0.0
		"affen":
			for i in 3:
				var a: Dictionary = tl["a%d" % i]
				var da_ := bool(int(akt.n) & (1 << i))
				if da_ and a.n.position.y > 0.0:
					a.n.position.y = maxf(0.0, a.n.position.y - delta * 1.6)
				a.k.position.y = (0.0 if da_ else -0.35 + 0.25 * maxf(0.0, sin(uhr * 0.9 + i * 2.0)))
				a.arm_l.rotation.x = 2.8 + 0.3 * sin(uhr * 9.0) if da_ else 0.2
				a.arm_r.rotation.x = 2.8 - 0.3 * sin(uhr * 9.0) if da_ else 0.2
		"rennen":
			if int(akt.x[1]) >= 0 and spiel_t < 0.0:
				spiel_t = 0.0  # später dazugekommen
			if spiel_t >= 0.0:
				if gespielt < 0:
					spiel_t += delta
				var u := clampf(spiel_t / 10.0, 0.0, 1.0)
				for i in 2:
					var gew := i == int(akt.x[0])
					var weg_ := u if gew else (u * 1.25 if u < 0.6 else 0.75 + (u - 0.6) * 0.42)  # erst vorn, dann ein Schläfchen
					tl["s%d" % i].position.x = 1.6 - 3.5 * minf(1.0, weg_)
					tl["s%d" % i].scale = Vector3(2.2, 2.2, 2.2 * (1.0 + 0.08 * sin(uhr * 7.0 + i)))
		"kitz":
			if ende_t < 0.0:
				var w: Vector3 = Vector3(0, 0, 6.0).lerp(Vector3(0, 0, 0.0), float(akt.n) / 10.0)
				var alt: Vector3 = tl.wer.position
				tl.wer.position = alt.move_toward(w, delta * (1.2 if w.z < alt.z else 7.0))
				tl.wer.rotation.y = 0.0 if w.z <= alt.z else PI
				tl.wer.position.y = absf(sin(uhr * 9.0)) * 0.12 if alt.distance_to(w) > 0.1 else 0.0
		"glocken":
			for i in 3:
				var g: MeshInstance3D = tl["g%d" % i]
				var los_ := maxf(0.0, float(g.get_meta("los", 0.0)) - delta * 0.4)
				g.set_meta("los", los_)
				g.rotation.z = sin(uhr * 9.0) * 0.6 * los_
	if tl.has("wo") and akt.id != "spur":  # folgen: in Sprüngen zum nächsten Ort
		var hin: Vector3 = punkt()
		var alt: Vector3 = tl.wo
		tl.wo = alt.move_toward(hin, delta * 7.0)
		var rest := (tl.wo as Vector3).distance_to(hin)
		tl.wer.global_position = tl.wo + Vector3(0, {"frosch": absf(sin(uhr * 8.0)) * (0.9 if rest > 0.1 else 0.22), "licht": 0.4 + absf(sin(uhr * 5.0)) * (0.5 if rest > 0.1 else 0.1), "wolke": 0.25 * sin(uhr * 1.4), "hut": absf(sin(uhr * 7.0)) * (0.8 if rest > 0.1 else 0.3)}.get(akt.id, 0.0), 0)
		if akt.id == "licht":
			tl.wer.rotation.x += delta * (9.0 if rest > 0.1 else 1.0)
		elif rest > 0.1:
			tl.wer.rotation.y = atan2(-(hin - alt).x, -(hin - alt).z) - node.rotation.y
		if akt.id == "wolke" and ende_t >= 0.0:
			if fmod(ende_t, 0.2) < delta and ende_t < 5.0:
				main.chips(tl.wo + Vector3(randf_range(-0.6, 0.6), 1.4, randf_range(-0.6, 0.6)), Color(0.5, 0.75, 1.0), 6)
			tl.wer.position.y += maxf(0.0, ende_t - 5.0) * 1.5
		if akt.id == "frosch" and tl.has("dampf"):
			tl.dampf.position.y += delta * 0.8
			tl.dampf.scale = Vector3.ONE * maxf(0.01, 0.9 - 0.15 * ende_t)


# ---------------------------------------------------------------- [E]

func target() -> Array:
	if node == null or akt.is_empty() or int(akt.e) == 1:
		return []
	var d: Node = n.d
	match art():
		"klopf", "zeit":
			if d.schaut(punkt() + Vector3(0, 1.0, 0), 4.2, 0.7):
				return [0]
		"folgen":
			if int(akt.n) == akt.o.size() - 1 and d.schaut(punkt() + Vector3(0, 0.9, 0), 4.6, 0.6):
				return [0]
		"finden":
			for i in int(SZ[akt.id][2]):
				if not int(akt.n) & (1 << i) and d.schaut((akt.o[i] if akt.o.size() > 1 else node.to_global(_platz(i))) + Vector3(0, 0.9, 0), 3.4, 0.86):
					return [i]
		"nuss", "rennen", "merken":
			if art() == "nuss" and (gespielt < 0 or spiel_t < 4.5) or art() == "rennen" and int(akt.x[1]) >= 0 or art() == "merken" and gespielt < 4:
				return []
			for i in {"nuss": 3, "rennen": 2, "merken": 4}[art()]:
				if d.schaut(node.to_global(_platz(i)) + Vector3(0, 0.5, 0), 4.2, 0.93):
					return [i]
			if art() == "merken" and d.schaut(node.to_global(Vector3(0, 0.6, 0)), 3.6, 0.9):
				return [4]
	return []


func prompt(t: Array) -> String:
	return "[E] Das Lied noch einmal hören" if int(t[0]) == 4 and art() == "merken" else SZ[akt.id][4]


func use(t: Array) -> void:
	will("tun", int(t[0]))


func spuerbar() -> Array:
	return [punkt()] if not akt.is_empty() and int(akt.e) == 0 else []


# ---------------------------------------------------------------- Prüfen

## Für zwischen2.gd: welches Teil tippt der Prüf-Spieler, und braucht die Spielart einen eigenen Schritt?
func _probe_zug(i: int) -> int:
	return i


func _probe_schritt(_i: int) -> bool:
	return false


## Spielt jede Szene einmal durch, auch die falschen Antworten
func selbsttest() -> Array:
	var f := []
	fk = main.funktionen.waldzufall
	if nuss_platz([0, 0, 1, 2], 3) != 0 or nuss_platz([2, 0, 0, 1], 3) != 1:
		f.append("zwischen nuss")
	var alt: Vector3 = ich()
	var f_alt: Array = fach().get("f", [])  # Update 197: ist in Zone 22 alles gespielt, kommt eine von weiter vorn, nie eine von weiter hinten
	fach()["f"] = SZ.keys().filter(func(k): return int(SZ[k][0]) == 22)
	var dazu := szene(22)
	fach()["f"] = SZ.keys()
	if not dazu in UEBERALL or int(SZ[dazu][0]) >= 22 or szene(22) != "":
		f.append("zwischen Nachschub " + dazu)
	fach()["f"] = f_alt
	var je := {}
	for k in SZ:
		je[SZ[k][0]] = int(je.get(SZ[k][0], 0)) + 1
		var z: int = SZ[k][0]
		var ok := false
		for v in 12:
			var q := lerpf(main.ZR[z - 1], main.ZR[z], 0.3 + 0.035 * v)
			if starten(k, main._at_q(main.trail_angle(v % main.TRAILS, q), q), Vector3.FORWARD):
				ok = true
				break
		if not ok:
			f.append("zwischen %s kein Platz" % k)
			continue
		var g0: float = main.money
		if art() == "folgen":
			bitte(1, "tun", 0)
			if int(akt.e) == 1:
				f.append("zwischen %s zu früh" % k)
			for i in akt.o.size():
				main.local_player.global_position = punkt()
				_host_szene()
		main.local_player.global_position = punkt() + Vector3(0, 0, 40)
		bitte(1, "tun", 0)
		if int(akt.e) == 1 or art() != "folgen" and int(akt.n) != 0:
			f.append("zwischen %s aus der Ferne" % k)
		for i in 24:
			if int(akt.e) == 1:
				break
			if _probe_schritt(i):
				bild(0.05)
				continue
			var w := _probe_zug(i)
			match art():
				"klopf", "folgen", "rennen":
					w = 0
				"zeit":
					w = 0
					uhr = 0.2 if i == 1 else GUT0 + 0.5
				"nuss":
					w = nuss_platz(akt.x, 3) if i > 0 else (nuss_platz(akt.x, 3) + 1) % 3
				"merken":
					w = int(akt.x[int(akt.n)]) if i != 2 else (int(akt.x[int(akt.n)]) + 1) % 4
			main.local_player.global_position = punkt(w)
			if art() == "still":
				_host_szene()
			else:
				zu_ms = 0
				bitte(1, "tun", w)
			bild(0.05)
			if art() == "rennen":
				_fertig("Test")
		if int(akt.e) != 1 or main.money <= g0 or not k in fertige():
			f.append("zwischen %s nicht fertig %s" % [k, akt])
		bild(0.1)
		_weg_host()
		if node != null:
			f.append("zwischen %s bleibt stehen" % k)
	var bl := Vector2i(floori(main.local_player.global_position.x / main.zonen.CELL), floori(main.local_player.global_position.z / main.zonen.CELL))
	for i in 81:  # Runde 212: der Affe mit den Nüssen saß in Zone 10 mitten im Kahn
		var s: Array = main.zonen.site(bl + Vector2i(i % 9 - 4, i / 9 - 4))
		if not s.is_empty():
			if not fk._besetzt(s[0], 1.0):
				f.append("zwischen: eine Szene darf im Blickfang stehen")
			break
	fach()["f"] = ["prisma", "spross", "wicht"]
	for z in FRUEH:  # genau zwei je Zone, und jede passt in jeden Wald
		for i in 2:
			if szene(z) != FRUEH[z][i] or not FRUEH[z][i] in UEBERALL:
				f.append("zwischen früh Zone %d: %s" % [z, szene(z)])
			fach().f.append(_merk(z, szene(z)))
		if z < 11 and szene(z) != "":
			f.append("zwischen früh Zone %d hört nicht auf" % z)
	if szene(16) != "grill" or szene(14) != "laub" or fach().f.size() != 15 or fach().f.slice(3).any(func(k): return k in SZ):
		f.append("zwischen früh: fehlt später %s" % [fach().f])
	if je.size() != 13 or je.values().any(func(x): return x != 3):
		f.append("zwischen je Zone %s" % je)
	fach()["f"] = []
	main.local_player.global_position = alt
	return f


func bilder() -> Array:
	var b := []
	for k in SZ:
		b.append([k, _bild.bind(k, false)])
		b.append([k + "_ende", _bild.bind(k, true)])
	for z in FRUEH:
		for k in FRUEH[z]:
			b.append(["frueh%d_%s" % [z, k], _bild.bind(k, false, z)])
	return b


func _bild(k: String, ende: bool, z := int(SZ[k][0])) -> void:
	fk = main.funktionen.waldzufall
	foto = false
	if akt.is_empty() or akt.id != k or main.zone_at(akt.o[0]) != z:
		_weg_host()
		for v in 20:
			var q := lerpf(main.ZR[z - 1], main.ZR[z], 0.3 + 0.02 * v)
			var a: float = main.trail_angle(v % main.TRAILS, q)
			var p: Vector3 = main._at_q(a, q)
			main.local_player.global_position = p
			if starten(k, p, Vector3.FORWARD):
				break
	schon_gesagt = akt.id
	main.zonen.sofort(akt.o[0])
	if ende:
		if art() == "folgen":
			akt.n = akt.o.size() - 1
		elif art() == "finden":
			akt.n = 31
		elif art() == "klopf":
			akt.n = 6
		elif art() == "still":
			akt.n = 9
		_senden()
		if tl.has("wo"):
			tl.wo = punkt()
		await get_tree().create_timer(3.0).timeout
	var o := punkt()
	if k == "affen":
		o = akt.o[0]
	elif art() == "bring" and ende:
		o = akt.o[1]
	var von := o + Vector3(0, 0, 4.6)
	for w in 16:  # von dort, wo kein Baum im Bild steht, am liebsten von vorn
		var ri := Vector3(-sin(float(akt.ry) + w * 0.39 * (1 if w % 2 else -1)), 0, -cos(float(akt.ry) + w * 0.39 * (1 if w % 2 else -1))) * 4.8
		if [0.4, 0.7, 1.0].all(func(u): return main._trees_near(o + ri * u, 1.4).is_empty()):
			von = o + ri
			break
	main._pose(von, o, -0.08)
	await get_tree().create_timer(2.2).timeout
	uhr = GUT0 + 0.5  # zeit: im Bild ist gerade der richtige Moment
	foto = art() == "zeit"
	if ende:
		_fertig("Bild")
		main._pose(von, o, -0.05)
		await get_tree().create_timer(1.0).timeout
