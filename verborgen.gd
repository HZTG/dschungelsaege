extends Node
## Update 171 "Mehr zum Entdecken" (Adrian, 23.12.): vier große Geheimnisse, die zusammen eine Geschichte von Opa erzählen.
##   verb_karte.gd     Vier Stücke einer zerrissenen Schatzkarte (Zone 3 bis 6). Zusammen zeigen sie auf einen langweiligen Stumpf
##                     in Zone 2, an dem jeder vorbeiläuft. Darunter liegt Opas Geheimversteck.
##   verb_dorf.gd      Zone 7: versunkenes Dorf im Bergsee. In der Regenzeit schaut nur die Turmspitze heraus, in der Trockenzeit
##                     sinkt das Wasser, und man kann durch die Häuser gehen.
##   verb_wurzel.gd    Zone 9: Gang unter den größten Wurzeln, zwei Eingänge. Alles leuchtet, und oben hört man die Bäume arbeiten.
##   verb_tuer.gd      Zone 2, 4 und 6: zugewachsene Türen, die erst nach einem Camp-Ausbau aufgehen (Garten, Murmelbahn, Karussell).
##   verb_labyrinth.gd Zone 10: Hecken-Labyrinth, jede Woche (sieben Spieltage) neu gewachsen. In der Mitte sitzt Baldrian und langweilt sich.
## Plätze hängen nur von der Karte ab, dort wachsen keine Bäume (spaetzonen.frei_halten fragt mit). Zwei Orte liegen unter der Erde (CAVE_X).
## Host entscheidet (req). Stand: prog.verb {x: {Ort: Zustand}, f: {Ort: 1 gesehen, 2 entdeckt}, k: [Kartenstücke], d: [Dorf-Funde], w: Labyrinth-Woche, h: [schon gegebene Hinweise]}

## [Skript, Klasse, Zone, Radius, Name, Hinweis beim ersten Mal in der Zone]
const ORTE := [
	["karte", "Stelle", 3, 3.4, "Alter Drachen", ""],
	["karte", "Stelle", 4, 3.4, "Flasche im Brunnen", ""],
	["karte", "Stelle", 5, 3.4, "Elsternnest", ""],
	["karte", "Stelle", 6, 3.4, "Opas Brotdose", ""],
	["karte", "Stumpf", 2, 4.4, "Opas Geheimversteck", ""],
	["dorf", "Dorf", 7, 17.6, "Versunkenes Dorf", "Lumi: Hörst du die Glocke? Sie klingt, als käme sie aus dem Wasser."],
	["wurzel", "Tor", 9, 7.6, "Gang unter den Wurzeln", "Lumi: Unter den dicken Wurzeln da hinten brennt Licht. Wer wohnt denn da?"],
	["wurzel", "Tor", 9, 7.6, "Gang unter den Wurzeln", ""],
	["labyrinth", "Labyrinth", 10, 17.4, "Labyrinth aus Hecken", "Lumi: Da gähnt jemand. Ganz laut. Mitten in den Hecken!"],
	["tuer", "Garten", 2, 7.0, "Garten der Nacht", "Lumi: Ihr habt jetzt eine große Heckenschere! In Zone 2 steht eine zugewachsene Tür."],
	["tuer", "Murmel", 4, 7.0, "Murmelbahn", "Lumi: Mit der Heckenschere kommt ihr jetzt auch in Zone 4 durch die Ranken. Dahinter klackert etwas."],
	["tuer", "Karussell", 6, 7.0, "Altes Karussell", "Lumi: In Zone 6 schaut ein buntes Dach über eine Mauer. Jetzt bekommt ihr die Tür auf!"],
	["wurzel", "Gang", 9, 0.0, "Gang unter den Wurzeln", ""],
	["karte", "Versteck", 2, 0.0, "Opas Geheimversteck", ""],
]
const STUMPF := 4
const DORF := 5
const TOR_A := 6
const TOR_B := 7
const LABY := 8
const TUER := 9                 # bis 11: drei zugewachsene Türen, gehen erst nach einem Camp-Ausbau auf
const GANG := 12
const VERSTECK := 13
const AB_MIN := 42.0            # Minuten Spielzeit nach der Einführung
const SICHT := 150.0
const HINWEIS_PAUSE := 420.0   # Sekunden zwischen zwei Hinweisen: nie zwei neue Sachen auf einmal
const TIPPS := [
	"Tipp: In den Zonen 3 bis 6 liegt je ein Stück einer zerrissenen Schatzkarte neben dem Waldweg.",
	"Tipp: In Zone 7 schaut eine Turmspitze aus dem See. Komm in der Trockenzeit wieder, dann ist das Wasser weg.",
	"Tipp: Der Gang unter den Wurzeln in Zone 9 hat zwei Eingänge. So kommst du schnell auf die andere Seite.",
	"Tipp: Zugewachsene Türen in alten Zonen bekommt ihr auf, wenn ihr euer Camp ausbaut.",
	"Tipp: Das Labyrinth in Zone 10 wächst jede Woche anders. In der Mitte freut sich jemand sehr über Besuch.",
]

var main: Node
var d: Node                    # draussen.gd
var headless := DisplayServer.get_name() == "headless"
var dinge: Array = []
var _plaetze: Array = []
var _felder := {}
var _rechnet := false
var takt := 0.0
var hin_t := 90.0
var zone_alt := 0
var zone_t := 0.0


func _ready() -> void:
	for i in ORTE.size():
		var n: Node = load("res://verb_%s.gd" % ORTE[i][0]).get(ORTE[i][1]).new()
		n.name = "Verb%d" % i
		n.main = main
		n.sp = self
		n.z = i
		n.art = ORTE[i][0]
		add_child(n)
		dinge.append(n)


# ---------------------------------------------------------------- Plätze

func plaetze() -> Array:
	if _plaetze.is_empty() and not _rechnet:
		_rechnet = true
		var a := []
		var meiden_ := {}
		for i in ORTE.size():
			var zo: int = ORTE[i][2]
			if i >= GANG:  # unter der Erde, weit hinter den Kammern der Tiefe
				a.append({"p": Vector3(main.CAVE_X, 0, -1700.0 - 200.0 * (i - GANG)), "ry": 0.0, "frei": 9.0, "z": zo})
				continue
			if not meiden_.has(zo):
				var m: Array = d.spaet._meiden(zo)
				for s in d.spaet.DINGE:
					m.append([d.spaet.ort(s).p, float(d.spaet.DINGE[s][2]) + 4.0])
				m.append_array(d.ecken.kreise())
				m.append_array(d.wald.kreise())
				m.append_array(d.spaet.opa.kreise() + d.spaet.nest.kreise())
				if d.neu.FEST.has(zo):  # Zettelbaum und Riesenbäume (waldneu.gd)
					m.append([d.neu.FEST[zo], 9.0])
				meiden_[zo] = m
			var dazu: Array = meiden_[zo].duplicate()
			for j in a.size():  # die beiden Wurzel-Tore liegen weit auseinander: der Gang ist eine Abkürzung
				dazu.append([a[j].p, float(ORTE[j][3]) + (90.0 if i == TOR_B and j == TOR_A else 5.0)])
			var o: Dictionary = d.spaet._suche(zo, ORTE[i][3], dazu)
			o["z"] = zo
			a.append(o)
		_plaetze = a
		_rechnet = false
	return _plaetze


func ort(i: int) -> Dictionary:
	return plaetze()[i]


func _felder_bauen() -> void:
	for i in GANG:
		var o := ort(i)
		for c in [[o.p, float(ORTE[i][3]) + 1.2], [o.weg.lerp(o.p, 0.12), 2.4], [o.weg.lerp(o.p, 0.24), 2.6], [o.weg.lerp(o.p, 0.36), 2.6]]:
			var n := ceili(c[1] / 8.0)
			for dx in range(-n, n + 1):
				for dz in range(-n, n + 1):
					var key := Vector2i(floori(c[0].x / 8.0) + dx, floori(c[0].z / 8.0) + dz)
					if not _felder.has(key):
						_felder[key] = []
					_felder[key].append(c)


## spaetzonen.frei_halten fragt hier mit: Bäume, Gras, Landmarken und Figuren bleiben weg
func frei_halten(p: Vector3, r := 0.0) -> bool:
	if _rechnet:
		return false
	if _felder.is_empty():
		plaetze()
		_felder_bauen()
	var k := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
	var n := 0 if r <= 0.0 else ceili(r / 8.0)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for c in _felder.get(k + Vector2i(dx, dz), []):
				if Vector2(p.x - c[0].x, p.z - c[0].z).length() < float(c[1]) + r:
					return true
	return false


func kreise() -> Array:
	return [] if _rechnet else range(GANG).map(func(i): return [ort(i).p, float(ORTE[i][3]) + 0.5])


## Update 223: heute leer (unterholz.gd)
func leere() -> Array:
	return [] if _rechnet else range(GANG).filter(func(i): return not steht(i)).map(func(i): return ort(i).p)


# ---------------------------------------------------------------- Stand

func daten() -> Dictionary:
	if typeof(main.prog.get("verb")) != TYPE_DICTIONARY:
		main.prog["verb"] = {}
	var e: Dictionary = main.prog.verb
	for k in [["x", {}], ["f", {}], ["k", []], ["d", []], ["h", []]]:
		if not e.has(k[0]):
			e[k[0]] = k[1]
	return e


func liste(k: String) -> Array:
	return main.prog.get("verb", {}).get(k, [])


func stand_von(i: int) -> int:
	return int(main.prog.get("verb", {}).get("f", {}).get(str(i), 0))


func entdeckt(i: int) -> bool:
	return stand_von(i) == 2


## Zahlen aus dem Spielstand sind nach dem Laden Kommazahlen
func hat(k: String, i: int) -> bool:
	return liste(k).any(func(v): return int(v) == i)


## Zone frei und genug gespielt (waldneu.gd zählt die Spielzeit nach der Einführung)
func offen(i: int) -> bool:
	return int(ORTE[i][2]) <= int(main.unlocked_zone) and float(main.prog.get("wn", {}).get("t", 0.0)) >= AB_MIN * 60.0


## Steht der Ort heute im Wald? (fundplan.gd) Was Lumi schon verraten hat, bleibt bis zum Fund, nach dem ersten Kartenstück auch die anderen drei, der Gang hält auch sein Tor offen
func steht(i: int) -> bool:
	return offen(i) and (i == STUMPF or i >= GANG or stand_von(i) == 1 or stand_von(i) == 0 and (hat("h", i) or i < STUMPF and not daten().k.is_empty())
		or main.fundplan.da("verb" + ORTE[i][4], int(ORTE[i][2]), ort(i).p) or i in [TOR_A, TOR_B] and main.players_node.get_children().any(func(p): return p.global_position.distance_to(ort(GANG).p) < 110.0))


func tuer(i: int) -> bool:
	return i >= TUER and i < GANG


## Was das Glühwürmchen spürt (waldneu.gd)
func geheimnisse() -> Array:
	var a: Array = range(GANG).filter(func(i): return i != STUMPF and steht(i) and stand_von(i) < 2 and not (i < STUMPF and hat("k", i)) and not (tuer(i) and not dinge[i].bereit())).map(func(i): return ort(i).p)
	if d.himmel.krater_ort() != Vector3.INF:
		a.append(d.himmel.krater_ort())
	return a


## Host: Geld für alle, so viel wie n Stämme von heute
func geld(n: float) -> float:
	var m: float = n * main.zone_value(int(main.unlocked_zone)) * main.lohn_mult()
	main.money += m
	return m


## Host: ein Ort ist richtig entdeckt (einmal)
func fertig(i: int, s: int, nach := 1.2) -> void:
	if stand_von(i) == 2:
		return
	for j in ORTE.size():  # beide Wurzel-Tore und der Gang gehören zusammen, ebenso Stumpf und Versteck
		if ORTE[j][4] == ORTE[i][4]:
			daten().f[str(j)] = 2
	var m := geld(15.0)
	main.funktionen.erfahrung.geben(s, "fund")
	main._send_team(0, "")
	entdeckt_fx.rpc(i, main._pname(s), main.fmt(m), nach)


@rpc("authority", "call_local", "reliable")
func entdeckt_fx(i: int, wer: String, g: String, nach: float) -> void:
	if headless or i < 0 or i >= ORTE.size():
		return
	await get_tree().create_timer(nach).timeout
	if main.in_game:
		main.meld.gross("ENTDECKT: " + tr(ORTE[i][4]).to_upper(), "%s hat den Ort gefunden. +%s Geld" % [wer, g], "Auf der Weltkarte [M] ist er jetzt eingezeichnet.", main.meld.GOLD, bild(i), "")
		main.play_fanfare()


func bild(i: int) -> String:
	if tuer(i):
		return ["vb_garten", "vb_murmel", "vb_karussell"][i - TUER] if entdeckt(i) else "vb_tuer"
	return "vb_%s" % ("stumpf" if i in [STUMPF, VERSTECK] else ORTE[i][0])


## Für die Weltkarte: [Ort, Name, Bild, entdeckt]. Kartenstücke verschwinden, wenn man sie hat.
func karte() -> Array:
	var a := []
	for i in GANG:
		if stand_von(i) > 0 and steht(i) and not (i < STUMPF and hat("k", i)):
			a.append([ort(i).p, ORTE[i][4], bild(i), entdeckt(i)])
	return a


## Ziel-Karte: nur wenn die Schatzkarte fertig ist und noch keiner nachgesehen hat
func ziel() -> Dictionary:
	if liste("k").size() < STUMPF or entdeckt(STUMPF):
		return {}
	return {"titel": "Folge der Schatzkarte", "text": "Das rote Kreuz zeigt auf eine Stelle in Zone 2.", "pos": ort(STUMPF).p}


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	var host: bool = multiplayer.is_server()
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		if host:
			dinge[LABY].woche_pruefen()
		_strom()
	for n in dinge:
		if n.node:
			n.bild(delta)
	if host:
		_hinweis(delta)


## Host: ein leiser Satz, höchstens einmal je Ort und nie zwei kurz hintereinander
func _hinweis(delta: float) -> void:
	hin_t -= delta
	if hin_t > 0.0:
		return
	hin_t = 5.0
	if float(main.prog.get("spass169", {}).get("t", 9999.0)) < 240.0:  # im Camp ist gerade erst etwas Neues aufgetaucht (spassort.gd)
		return
	for i in range(TUER, GANG):  # das Camp ist gewachsen: alle erfahren, dass eine alte Tür jetzt aufgeht
		if steht(i) and dinge[i].bereit() and stand_von(i) < 2 and not hat("h", i):
			_sag_hinweis(i, 0)
			return
	for p in main.players_node.get_children():
		if main.cave_of(p.global_position) >= 0:
			continue
		var z: int = main.zone_at(p.global_position)
		for i in GANG:
			if int(ORTE[i][2]) == z and ORTE[i][5] != "" and not tuer(i) and steht(i) and stand_von(i) < 2 and not hat("h", i):
				_sag_hinweis(i, p.peer_id)
				return


## Host: wem 0 = alle
func _sag_hinweis(i: int, wem: int) -> void:
	daten().h.append(i)
	main.sync_prog.rpc(main.prog)
	hin_t = HINWEIS_PAUSE
	hinweis_fx.rpc(i, wem)


@rpc("authority", "call_local", "reliable")
func hinweis_fx(i: int, wem: int) -> void:
	if headless or i < 0 or i >= GANG or main.local_player == null or (wem != 0 and wem != main._my_id()):
		return
	main.notify_local(tr(ORTE[i][5]))
	main.play_sfx("funkeln", null, -6.0)


func _physics_process(delta: float) -> void:
	for i in range(TUER, GANG):  # nur hier gibt es bewegte Böden
		dinge[i].physik(delta)


func _strom() -> void:
	if headless or main.local_player == null:
		return
	var pp: Vector3 = main._flat(main.local_player.global_position)
	var gebaut := false
	for n in dinge:
		var weit: float = pp.distance_to(ort(n.z).p)
		if n.node == null and not gebaut and weit < SICHT and steht(n.z):
			errichten(n.z)
			gebaut = true
		elif n.node and (weit > SICHT + 30.0 or not steht(n.z)):
			abreissen(n.z)
		elif n.node:
			n.zeigen()
			for l in n.lichter:
				l.visible = main.is_night()


func errichten(i: int) -> void:
	var n: Node = dinge[i]
	if n.node:
		return
	n.node = Node3D.new()
	n.node.name = "Verborgen%d" % i
	main.add_child(n.node)
	n.node.global_transform = n.xf()
	n.lichter = []
	n.bauen()
	n.zeigen()
	if i < GANG:
		main.unterholz.platz_da(ort(i).p, float(ORTE[i][3]))


func abreissen(i: int) -> void:
	var n: Node = dinge[i]
	n.node.queue_free()
	n.node = null
	n.lichter = []
	n.zeigen_fern()


## Der eigene Spieler steigt hinunter oder herauf. p, schau = Welt
func reisen(i: int, p: Vector3, schau: Vector3) -> void:
	main.open_overlay("")
	main._fade(func():
		if not headless:
			errichten(i)
		main.teleport_to(p)
		var v := schau - p
		main.local_player.yaw = atan2(-v.x, -v.z))


# ---------------------------------------------------------------- Netz

@rpc("any_peer", "call_local", "reliable")
func req(i: int, was: String, n: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= dinge.size() or not offen(i) or main._player(main._sender()) == null:
		return
	dinge[i].bitte(main._sender(), was, n)


@rpc("authority", "call_local", "reliable")
func fx(i: int, was: String, dat: Array) -> void:
	if i >= 0 and i < dinge.size() and dinge[i].node != null:
		dinge[i].fx(was, dat)


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	for n in dinge:
		if n.node:
			var t: Array = n.target()
			if not t.is_empty():
				return ["c3", self, n.z] + t
	return []


func prompt(t: Array) -> String:
	return dinge[t[2]].prompt(t.slice(3))


func use(t: Array) -> void:
	dinge[t[2]].use(t.slice(3))


## main._fill_overlay: Fenster, die mit "vb_" beginnen
func fenster(kind: String, body: Node) -> void:
	dinge[STUMPF].fenster(kind, body)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var zone: int = main.unlocked_zone
	var geld_: float = main.money
	var inv: Dictionary = main.inv.duplicate(true)
	main.unlocked_zone = main.MAX_ZONE
	main.prog["verb"] = {}
	main.prog["wn"] = {"t": 0.0}
	if offen(0) or not geheimnisse().is_empty():
		f.append("verb zu früh")
	main.prog.wn = {"t": 99999.0}
	var zeile := []
	for i in GANG:
		var o := ort(i)
		var r: float = ORTE[i][3]
		if o.is_empty() or float(o.frei) < 0.0:
			f.append("verb platz %d %s" % [i, str(o)])
			continue
		zeile.append("%d: z%d frei %.1f" % [i, o.z, o.frei])
		if main.zone_at(o.p) != int(o.z) or main._on_trail(o.p, r + 2.0):
			f.append("verb lage %d" % i)
		for t in main.t_pos.size():
			if main.t_pos[t].distance_to(Vector2(o.p.x, o.p.z)) < r + 0.6:
				f.append("verb baum in %d" % i)
				break
		if o.p.distance_to(main._flat(main.funktionen.zonenleute.ort(int(o.z)).p)) < r + 1.0:
			f.append("verb figur in %d" % i)
		if not frei_halten(o.p) or not d.frei_halten(o.p):
			f.append("verb frei %d" % i)
	for i in ORTE.size():
		if main.icon_tex(bild(i)) == null:
			f.append("verb bild " + bild(i))
		errichten(i)
		if dinge[i].node.get_child_count() < 2:
			f.append("verb bau %d" % i)
		dinge[i].bild(0.1)
		f.append_array(dinge[i].selbsttest())
		abreissen(i)
	var g0: float = main.money
	fertig(DORF, 1)
	var g1: float = main.money
	fertig(DORF, 1)
	if g1 <= g0 or main.money != g1 or not entdeckt(DORF) or karte().is_empty():
		f.append("verb lohn")
	main.prog["verb"] = {}
	main.unlocked_zone = zone
	main.money = geld_
	main.inv = inv
	print("VERBORGEN ", ", ".join(zeile), " Fehler: ", f)
	return f


## --verb oder --verb=dorf,wurzel: Kontrollbilder. Jeder Ort nennt sie in bilder():
## [Name, Tageszeit, Kamera (lokal), Ziel (lokal), Neigung, vorher tun]
func posen(nur: PackedStringArray) -> void:
	for n in dinge:
		if nur.is_empty() or n.art in nur:
			for b in n.bilder():
				main.shot_posen.append(["verb_%s" % b[0], _bild.bind(n, b)])


func _bild(n: Node, b: Array) -> void:
	main.unlocked_zone = 25
	d.neu.daten()["t"] = 99999.0
	main.day_time = b[1]
	main.world_event = ""
	main.cfg.filme = false  # sonst kommt der Kapitel-Film dazwischen
	d.klima.force = "trocken"
	main.open_overlay("")
	daten()
	main._pose(n.welt(b[2]), n.welt(b[3]), b[4])
	if n.z < GANG:
		main.zonen.sofort(n.mitte())
	errichten(n.z)
	if b.size() > 5:
		await b[5].call()
	n.zeigen()
	for l in n.lichter:
		l.visible = main.is_night()
	await get_tree().create_timer(2.6).timeout
	if b.size() <= 6:
		main._pose(n.welt(b[2]), n.welt(b[3]), b[4])
	if n.z < GANG:
		var r := float(ORTE[n.z][3]) * 0.75
		for t in main.stationen._treffer(n.node, main.find_children("*", "MeshInstance3D", true, false), AABB(Vector3(-r, 0.4, -r), Vector3(r * 2.0, 3.0, r * 2.0))):
			print("VERBCHECK %s %s %s" % [b[0], t.get_path(), n.hier(t.global_position)])
	print("VERBBILD %s zeichnen=%d" % [b[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
