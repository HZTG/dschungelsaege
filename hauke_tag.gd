extends Node
## Update 180: Hauke Frosts Tagesaufgabe auf der Winterinsel (Kind von insel_ort.gd). Sind die acht Ziele geschafft, hat er an jedem
## Camp-Tag eine andere kleine Bitte, immer der Reihe nach (ARTEN). Zum Dank bauen die Pinguine ein Stück der Schneeburg, nach acht Tagen
## steht sie ganz, dann sitzt Pip auf dem Eis-Thron und es gibt jedes Mal ein kleines Fest.
## Host entscheidet (req). Daten: prog.insel.hw {tag, art, n, f (gefunden, als Bits), ok}, prog.insel.burg = so viele Tage geschafft.

const Schnee := preload("res://insel_schnee.gd")
const BURG := Vector3(18.5, 0, 11)
const BURG_RY := PI / 2.0                # das Tor schaut zum Teich
const LATERNEN := [Vector3(-3.4, 0, 42), Vector3(3.4, 0, 33.5), Vector3(-3.4, 0, 31), Vector3(-2.6, 0, 22), Vector3(-1.4, 0, 13), Vector3(12.4, 0, 14.5)]
const SCHNEEMANN := Vector3(11, 0, 33)
const LOCH := Vector3(6, 0, 1)           # mitten im Teich
const KUGEL := [[1.7, 0.0], [1.15, 1.02], [0.68, 1.765]]   # Größe und Höhe der drei Schneekugeln
const SPRUNG := 2.8                      # alle so viele Sekunden springt ein Fisch
const OBEN := 1.1                        # so lange ist er zu sehen
## Verstecke für Küken und Mütze: hinter den Riesentannen und oben auf den Hügeln
const VERSTECK := [Vector3(0.9, 0, -30.8), Vector3(-33.8, 0, 10.6), Vector3(33.8, 0, 8.8), Vector3(-12, 0, -13), Vector3(16, 0, -30), Vector3(21, 0, 25), Vector3(-29, 0, -21)]
## [Name, Text, Zahl, Bild]
const ARTEN := [
	["Such drei Pinguin-Küken", "Sie spielen Verstecken auf den Hügeln und hinter den Riesentannen. Hör auf das Piepsen!", 3, "w_pinguin"],
	["Bau einen Schneemann", "Roll beim Steg drei Kugeln und setz sie aufeinander.", 7, "w_pinguin"],
	["Fang fünf Fische für die Pinguine", "Greif ins Eisloch im Teich, genau wenn ein Fisch hochspringt.", 5, "w_truhe"],
	["Such Haukes Mütze", "Der Wind hat sie auf einen Hügel oder hinter eine Riesentanne geweht. Bring sie ihm zurück.", 2, "w_tanne"],
	["Zünd die sechs Laternen an", "Jede Laterne braucht ein Scheit. Heute Abend soll der Weg leuchten.", 6, "w_feuer"],
	["Fäll acht Bäume für die Burg", "Die Pinguine brauchen frisches Holz für ihre Schlitten.", 8, "w_tanne"],
]

var main: Node
var insel: Node
var ort: Node
var node: Node3D
var burg: Array = []
var burg_f: Array = []
var pip: Node3D
var kueken: Array = []
var muetze: Node3D
var kugeln: Array = []
var gesicht: Node3D
var loch: Node3D
var fisch: Node3D
var feuer: Array = []
var uhr := 0.0
var takt := 0.0
var last_ms := {}
var traegt := false


## Hier wachsen keine Bäume (insel_ort._baeume_setzen)
static func frei() -> Array:
	return [[BURG, 7.6], [SCHNEEMANN, 3.4]] + LATERNEN.map(func(p): return [p, 2.6])


func offen() -> bool:
	return int(insel.st("ziel")) >= ort.ZIELE.size() and insel.offen()


func hw() -> Dictionary:
	var h = insel.st("hw", {})
	return h if h is Dictionary else {}


func art() -> int:
	return clampi(int(hw().get("art", 0)), 0, ARTEN.size() - 1)


func n() -> int:
	return int(hw().get("n", 0))


func fertig() -> bool:
	return int(hw().get("ok", 0)) == 1


func laeuft(a: int) -> bool:
	return offen() and not hw().is_empty() and art() == a and not fertig()


func burg_n() -> int:
	return int(insel.st("burg"))


## Drei Verstecke für heute, auf jedem Rechner gleich
func verstecke() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 180 + int(hw().get("tag", 0))
	var l := range(VERSTECK.size())
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x: int = l[i]
		l[i] = l[j]
		l[j] = x
	return l.slice(0, 3)


func _wo(p: Vector3) -> Vector3:
	return p + Vector3(0, Schnee.hoehe(p), 0)


# ================================================================ Bauen

func bauen(eltern: Node3D) -> void:
	node = Node3D.new()
	eltern.add_child(node)
	var fk: Node = main.funktionen
	var b := Node3D.new()
	node.add_child(b)
	b.position = BURG
	b.rotation.y = BURG_RY
	burg = []
	burg_f = []
	var x := func(p: Vector3) -> Vector3: return b.transform * p
	var kisten := [[[Vector3(2.0, 3.0, 2.0), Vector3(-3.1, 1.5, 3.1)]], [[Vector3(4.7, 2.0, 0.6), Vector3(0, 1.0, 3.1)]], [[Vector3(2.0, 3.0, 2.0), Vector3(3.1, 1.5, 3.1)]],
		[[Vector3(0.6, 2.0, 4.7), Vector3(-3.1, 1.0, 0)], [Vector3(0.6, 2.0, 4.7), Vector3(3.1, 1.0, 0)]], [[Vector3(2.0, 3.0, 2.0), Vector3(-3.1, 1.5, -3.1)]], [[Vector3(2.0, 3.0, 2.0), Vector3(3.1, 1.5, -3.1)]],
		[[Vector3(1.4, 2.0, 0.6), Vector3(-1.7, 1.0, -3.1)], [Vector3(1.4, 2.0, 0.6), Vector3(1.7, 1.0, -3.1)]], [[Vector3(1.4, 1.0, 1.2), Vector3(0, 0.5, 1.7)]]]
	for i in 8:
		burg.append(fk.teil(b, "orte180", "Burg%d" % i, Vector3.ZERO))
		burg_f.append(kisten[i].map(func(k): return insel.kiste(k[0], x.call(k[1]), node, BURG_RY)))
	pip = ort.pinguin(b, true)
	pip.position = Vector3(0, 0.9, 1.55)
	pip.rotation.y = 0.0
	kueken = []
	for i in 3:
		var k: Node3D = ort.pinguin(node, false)
		k.scale = Vector3.ONE * 0.62
		kueken.append(k)
	muetze = insel.teil("PingMuetze", node, Vector3.ZERO, 0.6, 1.5)
	kugeln = []
	for i in 3:
		kugeln.append(fk.teil(node, "orte180", "SMKugel", SCHNEEMANN))
	gesicht = fk.teil(node, "orte180", "SMGesicht", SCHNEEMANN, PI * 0.8)
	loch = fk.teil(node, "orte180", "Eisloch", LOCH)
	fisch = insel.teil("Fisch", node, LOCH, 0.0, 2.2, false)
	feuer = []
	for p in LATERNEN:
		var l: Node3D = fk.teil(node, "orte180", "SchneeLaterne", p, PI if p.x > 0.0 else 0.0)
		var f: Node3D = fk.teil(l, "orte180", "LaterneFeuer", Vector3.ZERO)
		ort._licht(Vector3(0.36, 1.2, 0), Color(1.0, 0.78, 0.4), 7.0, 1.6, f)
		feuer.append(f)
		insel.rohr(0.12, 1.5, p, node)
	zeigen()


func weg() -> void:
	node = null
	burg = []
	burg_f = []
	kueken = []
	kugeln = []
	feuer = []


func zeigen() -> void:
	if node == null:
		return
	for i in burg.size():
		var da := burg_n() > i
		burg[i].visible = da
		for k in burg_f[i]:
			k.collision_layer = 1 if da else 0
	pip.visible = burg_n() >= 8
	var v := verstecke()
	for i in 3:
		kueken[i].visible = laeuft(0) and int(hw().get("f", 0)) & (1 << i) == 0
		kueken[i].position = _wo(VERSTECK[v[i]])
	muetze.visible = laeuft(3) and n() == 0
	muetze.position = _wo(VERSTECK[v[0]]) + Vector3(0, 0.42, 0)
	var sn := n() if offen() and art() == 1 else 0
	for i in 3:
		var g := clampf((sn - i * 2) / 2.0, 0.0, 1.0)
		kugeln[i].visible = g > 0.0
		kugeln[i].scale = Vector3.ONE * KUGEL[i][0] * lerpf(0.4, 1.0, g)
		kugeln[i].position = SCHNEEMANN + (Vector3(0, KUGEL[i][1], 0) if g >= 1.0 or i == 0 else Vector3(-1.5, 0, 0.6))
	gesicht.visible = sn >= 7
	loch.visible = laeuft(2)
	var ln := int(hw().get("f", 0)) if offen() and art() == 4 else 0
	for i in feuer.size():
		feuer[i].visible = ln & (1 << i) != 0


# ================================================================ Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or insel == null:
		return
	uhr += delta
	takt -= delta
	if takt <= 0.0:
		takt = 1.0
		if multiplayer.is_server():
			_neuer_tag()
		zeigen()
	if node == null or ort.headless:
		return
	var h := _sprung()
	fisch.visible = laeuft(2) and h >= 0.0
	if fisch.visible:
		fisch.position = LOCH + Vector3(0.25 * sin(uhr), 0.1 + 1.25 * sin(h * PI), 0)
		fisch.rotation.x = lerpf(1.2, -1.2, h)
	for i in kueken.size():
		if kueken[i].visible:
			kueken[i].rotation.y = sin(uhr * 0.8 + i * 2.0) * 1.2
			kueken[i].position.y = _wo(VERSTECK[verstecke()[i]]).y + 0.12 * absf(sin(uhr * 5.0 + i))
			if fmod(uhr + i * 1.9, 5.5) < delta:
				main.play_sfx("kueken", kueken[i].global_position, 4.0, 1.0)
	if pip.visible:
		ort.pip_bild(pip, uhr)


## 0..1, solange der Fisch in der Luft ist, sonst -1
func _sprung() -> float:
	var t := fmod(uhr, SPRUNG)
	return t / OBEN if t < OBEN else -1.0


func _neuer_tag() -> void:
	if not offen():
		return
	var tag: int = insel.d.klima.tage()
	var h := hw()
	if not h.is_empty() and int(h.get("tag", -1)) == tag:
		return
	insel.daten()["hw"] = {"tag": tag, "art": (art() + 1) % ARTEN.size() if not h.is_empty() else 0, "n": 0, "f": 0, "ok": 0}
	insel.sync()


## Host: ein Baum auf der Insel ist gefallen (insel_ort.req_hack)
func baum() -> void:
	if laeuft(5):
		_weiter(-1)


@rpc("any_peer", "call_local", "reliable")
func req(was: String, i: int) -> void:
	if not multiplayer.is_server() or not offen() or hw().is_empty() or fertig():
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	var jetzt := Time.get_ticks_msec()
	if p == null or jetzt - int(last_ms.get(s, -9999)) < 250:
		return
	var l: Vector3 = p.global_position - ort.M
	var nah := func(q: Vector3) -> bool: return l.distance_to(q) < 7.0
	last_ms[s] = jetzt
	match was:
		"kueken":
			if art() == 0 and i >= 0 and i < 3 and int(hw().f) & (1 << i) == 0 and nah.call(_wo(VERSTECK[verstecke()[i]])):
				_weiter(i)
		"schnee":
			if art() == 1 and nah.call(SCHNEEMANN):
				_weiter(-1)
		"fisch":
			if art() == 2 and nah.call(LOCH):
				_weiter(-1)
		"muetze":
			if art() == 3 and n() == 0 and nah.call(_wo(VERSTECK[verstecke()[0]])):
				_weiter(-1)
		"zurueck":
			if art() == 3 and n() == 1 and nah.call(ort.FIETE):
				_weiter(-1)
		"laterne":
			if art() != 4 or i < 0 or i >= LATERNEN.size() or int(hw().f) & (1 << i) != 0 or not nah.call(LATERNEN[i]):
				return
			if int(insel.st("scheit")) < 1:
				main._tell(s, "Dafür braucht ihr ein Scheit. Fäll einen Baum hier auf der Insel.")
				return
			insel.daten().scheit = int(insel.st("scheit")) - 1
			_weiter(i)


## Host: ein Schritt geschafft. i = Bit für Küken und Laternen
func _weiter(i: int) -> void:
	var h := hw().duplicate()
	h.n = int(h.n) + 1
	if i >= 0:
		h.f = int(h.f) | (1 << i)
	var ganz: bool = h.n >= int(ARTEN[art()][2])
	if ganz:
		h.ok = 1
		insel.daten()["burg"] = mini(burg_n() + 1, 999)
		for p in main.players_node.get_children():
			if ort.hier(p.global_position):
				insel.d.spaet.lohn(p.peer_id, 1025, 8.0, "eiskristall", 1, 1, "Hauke Frost bedankt sich bei dir.")  # 1025: eigener Zähler, Wert der Zone 25
	insel.daten()["hw"] = h
	insel.sync()
	fx.rpc(art(), h.n, i, ganz)


@rpc("authority", "call_local", "reliable")
func fx(a: int, k: int, i: int, ganz: bool) -> void:
	if ort.headless or node == null:
		return
	var wo: Vector3 = ort.M + [_wo(VERSTECK[verstecke()[maxi(i, 0)]]), SCHNEEMANN, LOCH, _wo(VERSTECK[verstecke()[0]]) if k < 2 else ort.FIETE, LATERNEN[clampi(i, 0, LATERNEN.size() - 1)], ort.TEICH][a]
	main.play_sfx(["quiek", "raschel", "plumps", "pop", "spritz", "pop"][a], wo, 2.0, 1.0 + 0.05 * k)
	main.chips(wo + Vector3(0, 0.8, 0), Color(1.0, 0.75, 0.4) if a == 4 else Color(0.95, 0.98, 1.0), 18)
	zeigen()
	if ganz:
		_fest()


func _fest() -> void:
	main.play_fanfare()
	var b: Vector3 = ort.M + BURG
	main.confetti_at(b + Vector3(0, 3.5, 0))
	if main.local_player and not ort.hier(main.local_player.global_position):
		return
	var teil_ := clampi(burg_n(), 1, 8) - 1
	if burg_n() <= 8:
		ort.huepf_auf(burg[teil_])
		main.show_banner("HAUKE SAGT DANKE!", "Die Pinguine haben ein Stück der Schneeburg gebaut: %d von 8." % burg_n() if burg_n() < 8 else "Die Schneeburg ist fertig! Pip sitzt auf dem Eis-Thron.")
	else:
		main.show_banner("HAUKE SAGT DANKE!", "In der Schneeburg wird gefeiert.")


# ================================================================ [E]

func ziel() -> Array:
	if node == null or not offen() or hw().is_empty() or fertig():
		return []
	var d: Node = insel.d
	var m: Vector3 = ort.M
	match art():
		0:
			for i in 3:
				if kueken[i].visible and d.schaut(kueken[i].global_position + Vector3(0, 0.4, 0), 3.4, 0.7):
					return ["c3", insel, "hw", "kueken", i]
		1:
			if d.schaut(m + SCHNEEMANN + Vector3(0, 1.0, 0), 4.2, 0.7):
				return ["c3", insel, "hw", "schnee", 0]
		2:
			if d.schaut(m + LOCH + Vector3(0, 0.4, 0), 3.8, 0.6):
				return ["c3", insel, "hw", "fisch", 0]
		3:
			if n() == 0 and d.schaut(muetze.global_position, 3.4, 0.7):
				return ["c3", insel, "hw", "muetze", 0]
			if n() == 1 and d.schaut(m + ort.FIETE + Vector3(0, 1.3, 0), 3.6, 0.8):
				return ["c3", insel, "hw", "zurueck", 0]
		4:
			for i in LATERNEN.size():
				if int(hw().f) & (1 << i) == 0 and d.schaut(m + LATERNEN[i] + Vector3(0, 1.1, 0), 3.4, 0.75):
					return ["c3", insel, "hw", "laterne", i]
	return []


func satz(t: Array) -> String:
	match str(t[3]):
		"kueken":
			return "[E] Gefunden! Ab nach Hause, kleines Küken"
		"schnee":
			return "[E] Nase, Hut und Arme anstecken" if n() >= 6 else "[E] Schneekugel rollen (%d von 6)" % n()
		"fisch":
			return "[E] Zugreifen, wenn der Fisch springt (%d von 5)" % n()
		"muetze":
			return "[E] Haukes Mütze aufheben"
		"zurueck":
			return "[E] Hauke seine Mütze geben"
	return "[E] Laterne anzünden (1 Scheit)"


func nutzen(t: Array) -> void:
	if str(t[3]) == "fisch":
		if _sprung() < 0.0:
			main.play_sfx("plumps", ort.M + LOCH, -4.0, 0.7)
			main.notify_local("Nur kaltes Wasser! Greif zu, wenn der Fisch in der Luft ist.")
			return
		uhr += SPRUNG - fmod(uhr, SPRUNG) - 1.2  # der hier ist gefangen, gleich kommt der nächste
	req.rpc_id(1, str(t[3]), int(t[4]))


## Haukes Fenster, wenn die acht Ziele geschafft sind
func fenster(body: Node) -> void:
	var g: Node = main.guistil
	if not hw().is_empty():
		var a: Array = ARTEN[art()]
		g.leiste(body, "Heute")
		g.kachel(body, "f_stern" if fertig() else str(a[3]), g.GOLD, a[0], "Geschafft! Nach der nächsten Nacht im Camp habe ich wieder etwas für euch." if fertig() else tr(a[1]) + _stand(), [], "card" if fertig() else "card_max", -1, true)
	g.kachel(body, "w_pinguin", Color(0.6, 0.85, 1.0), "Schneeburg", "Für jede Aufgabe bauen die Pinguine ein Stück: %d von 8." % burg_n() if burg_n() < 8 else "Sie ist fertig. Pip sitzt auf dem Eis-Thron und winkt euch zu.", [], "card", -1, true)


func _stand() -> String:
	return "  (%d / %d)" % [n(), int(ARTEN[art()][2])]


func zielkarte() -> Dictionary:
	if hw().is_empty() or fertig():
		return {"icon": "w_pinguin", "titel": "Hauke ist zufrieden", "text": "Nach der nächsten Nacht im Camp hat er eine neue Aufgabe.", "pos": ort.LANDUNG, "ort": "Schiff"}
	var a: Array = ARTEN[art()]
	var wo := Vector3.INF
	var name_ := ""
	match art():
		1:
			wo = ort.M + SCHNEEMANN
			name_ = "Schneemann"
		2:
			wo = ort.M + LOCH
			name_ = "Eisloch"
		3:
			if n() == 1:
				wo = ort.M + ort.FIETE
				name_ = "Hauke"
		4:
			for i in LATERNEN.size():
				if int(hw().f) & (1 << i) == 0:
					wo = ort.M + LATERNEN[i]
			name_ = "Laterne"
	return {"icon": a[3], "titel": a[0], "text": tr(a[1]) + _stand(), "pos": wo, "ort": name_}


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	var da: Dictionary = insel.daten()
	var lp: Node3D = main.local_player
	var alt := {"ziel": da.ziel, "scheit": da.scheit}
	da.ziel = ort.ZIELE.size()
	da.erase("hw")
	da["burg"] = 0
	for b in ort.baeume:
		for q in frei():
			if b.p.distance_to(q[0]) < q[1]:
				f.append("hauke Baum im Weg %s" % q[0])
	var hin := func(p: Vector3): lp.global_position = ort.M + p + Vector3(1.0, 0.3, 0)
	for a in ARTEN.size():
		_neuer_tag()
		if art() != a or fertig() or not zielkarte().has("titel"):
			f.append("hauke tag %d %s" % [a, hw()])
		var v := verstecke()
		da.scheit = 6
		for k in int(ARTEN[a][2]):
			last_ms.clear()
			match a:
				0:
					hin.call(_wo(VERSTECK[v[k]]))
					req("kueken", k)
					last_ms.clear()
					req("kueken", k)
				1:
					hin.call(SCHNEEMANN)
					req("schnee", 0)
				2:
					hin.call(LOCH)
					req("fisch", 0)
				3:
					hin.call(ort.FIETE if k == 1 else _wo(VERSTECK[v[0]]))
					req("zurueck" if k == 1 else "muetze", 0)
				4:
					hin.call(LATERNEN[k])
					req("laterne", k)
				5:
					baum()
			zeigen()
			if fertig() != (k == int(ARTEN[a][2]) - 1):
				f.append("hauke aufgabe %d schritt %d %s" % [a, k, hw()])
		if burg_n() != a + 1:
			f.append("hauke burg %d" % burg_n())
		last_ms.clear()
		req("schnee", 0)
		da.hw.tag = -1  # nächster Tag
	if int(da.scheit) != 6:
		f.append("hauke scheite %d" % int(da.scheit))
	da.erase("hw")
	da["burg"] = 0
	da.ziel = alt.ziel
	da.scheit = alt.scheit
	return f


func _stell(a: int, k: int, b: int) -> void:
	set_process(true)
	var da: Dictionary = insel.daten()
	da.ziel = ort.ZIELE.size()
	da["burg"] = b
	da["hw"] = {"tag": insel.d.klima.tage(), "art": a, "n": k, "f": (1 << k) - 1 if a == 4 else 0, "ok": 0}


func posen(l: Array) -> void:
	l.append(["hauke_burg", func():
		_stell(4, 6, 8)
		await ort._pose(BURG + Vector3(-10.5, 0.3, 3.0), BURG + Vector3(0, 1.2, 0), 0.05)])
	l.append(["hauke_laternen", func():
		_stell(4, 6, 4)
		await ort._pose(Vector3(0.6, 0.3, 46), Vector3(-0.5, 0, 25), 0.03, 0.92)])
	l.append(["hauke_schneemann", func():
		_stell(1, 7, 3)
		await ort._pose(SCHNEEMANN + Vector3(-3.2, 0.3, 4.2), SCHNEEMANN, 0.05)])
	l.append(["hauke_fisch", func():
		_stell(2, 2, 3)
		await ort._pose(LOCH + Vector3(-1.2, 0.2, 4.4), LOCH, -0.12)
		uhr = OBEN * 0.5 - 0.05
		await get_tree().process_frame
		await get_tree().process_frame
		set_process(false)])
	l.append(["hauke_kueken", func():
		_stell(0, 0, 3)
		var p := _wo(VERSTECK[verstecke().max()])  # auf einem Hügel, nicht hinter der Riesentanne
		await ort._pose(p + Vector3(-1.6, 0.0, 3.4), p, -0.1)])
	l.append(["hauke_fenster", func():
		_stell(0, 1, 5)
		await ort._pose(Vector3(-8.0, 0.3, 30), ort.FIETE, 0.0)
		main.open_overlay("ins_fiete")
		await get_tree().create_timer(0.6).timeout])
