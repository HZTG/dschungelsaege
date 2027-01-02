extends Node
## Update 122 Händler-Karawane: jeden dritten Spieltag ziehen zwei Esel und ein Lama über einen Trampelpfad an den
## Camp-Rand. Die Marktstände klappen auf (Gestell wächst, Markise fällt herunter), drei Stände mit seltenen Waren,
## ein Ankauf-Stand mit Waage kauft eine bestimmte Holzsorte für den doppelten Preis. Am Abend wird abgebaut und
## die Karawane zieht wieder in den Wald.
## Ablauf (day_time): 0.27 kommt · 0.31 Aufbau · 0.33 offen · 0.80 Abbau · 0.82 zieht ab · 0.86 weg.
## Daten: main.prog.karawane {tag, kauf {ware: n}}  (Vorrat pro Besuch, fürs Team)

var main: Node
var d: Node
const KOMMT := 0.27
const AUFBAU := 0.31
const OFFEN := 0.33
const ABBAU := 0.80
const GEHT := 0.82
const WEG := 0.86
const VORRAT := 2
const ANKAUF_MULT := 2.0
const WAREN := {"sporen": 40.0, "eiskristall": 50.0, "bernstein": 35.0, "kiste": 25.0, "zigarre": 30.0, "karte": 15.0, "goldfisch": 20.0}
const PLATZ := AABB(Vector3(-7.0, 0.1, -4.5), Vector3(14.0, 3.0, 11.5))
const FREI_R := 11.5
const STAENDE := [Vector3(-4.2, 0, 1.4), Vector3(0, 0, 2.7), Vector3(4.2, 0, 1.4), Vector3(4.9, 0, -2.6)]  # 3 Waren + Ankauf
const PARK := [Vector3(-3.2, 0, 6.0), Vector3(0.2, 0, 6.4), Vector3(3.4, 0, 6.0)]
const ARTEN := ["Esel", "Lama", "Esel"]

var node: Node3D
var stand_nodes: Array = []     # [Gestell-Wurzel, Dach]
var waren_nodes: Array = []
var preis_schilder: Array = []
var ankauf_schild: Label3D
var balken: Node3D
var schalen: Array = []
var tiere: Array = []
var _platz := {}
var _strecke: Array = []     # Weg der Tiere bis zum Markt
const PFAD_K := 3            # Trampelpfad im Westen
var zeit_force := -1.0          # nur Tests/Bilder: tut so, als wäre Besuchstag um diese Uhrzeit
var phase_alt := ""
## Runde 196: solange der Platz leer ist, stehen verpackte Stände und Wimpel da, und ein Schild sagt, wann es losgeht
const SCHILD := Vector3(-5.4, 0, -3.2)
var schild_n: Node3D
var schild_txt: Label3D
var warte: Node3D
var warte_form: StaticBody3D
var warte_t := 0.0
var sig := ""
var tick := 0.0
var kipp := 0.0


# ---------------------------------------------------------------- Zeitplan

func tage() -> int:
	return d.klima.tage()


func besuchstag() -> bool:
	return zeit_force >= 0.0 or tage() % 3 == 1


func _t() -> float:
	return zeit_force if zeit_force >= 0.0 else main.day_time


func phase() -> String:
	if not besuchstag() or main.baustellen.zu("Karawane"):  # Update 178: erst mit dem Karawanen-Markt, vorher ging [E] dort nicht
		return ""
	var t := _t()
	if t < KOMMT or t >= WEG:
		return ""
	if t < AUFBAU:
		return "kommt"
	if t < OFFEN:
		return "aufbau"
	if t < ABBAU:
		return "offen"
	if t < GEHT:
		return "abbau"
	return "geht"


## Update 224: kommt sie in höchstens s Sekunden oder ist sie erst eine Minute offen? Dann fängt nichts anderes an (ereignisuhr.gd)
func zieht_ein(s: float) -> bool:
	return besuchstag() and not main.baustellen.zu("Karawane") and _t() > KOMMT - s / main.DAY_SECONDS and _t() < OFFEN + 0.08


func offen() -> bool:
	return phase() == "offen"


## Drei Waren pro Besuch (fest je Spieltag, alle sehen dieselben)
func waren() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 122000 + tage()
	var pool: Array = WAREN.keys()
	if main.halle.gastgeber_ohne():
		pool.erase("kiste")
	var out := []
	while out.size() < 3:
		var w: String = pool[rng.randi() % pool.size()]
		if not out.has(w):
			out.append(w)
	return out


func preis(w: String) -> float:
	return maxf(main.kauf_preis(w, 1, 0.0), main.zone_value(main.unlocked_zone) * float(WAREN[w]))


## Welche Holzsorte die Karawane heute doppelt bezahlt (eine Zone, die ihr schon habt)
func wunsch_zone() -> int:
	var uz: int = main.unlocked_zone
	if uz < 2:
		return 1
	return 2 + (tage() * 7 + 3) % (uz - 1)


func gekauft(w: String) -> int:
	if w == "kiste" and main.halle.nur_einmal():  # Steam-Gast bei einem Freund: keine Kiste mit Zufalls-Inhalt, sie ist für ihn ausverkauft
		return VORRAT
	var k: Dictionary = main.prog.get("karawane", {})
	if int(k.get("tag", -1)) != tage():
		return 0
	return int(k.get("kauf", {}).get(w, 0))


# ---------------------------------------------------------------- Platz

func platz() -> Dictionary:
	if not _platz.is_empty():
		return _platz
	# Update 132: fester Platz im Handels-Viertel (lagerplan.gd), die Tiere kommen über Trampelpfad, Rundweg und Quergasse
	var ry: float = main.LP.dreh("Karawane")
	_platz = {"pos": main.LP.ort("Karawane") - Basis(Vector3.UP, ry) * Vector3(0.3, 0, 2.0), "ry": ry, "k": PFAD_K}
	_strecke = []
	for r in [main.ZR[0] + 75.0, main.ZR[0] + 40.0, main.ZR[0] + 12.0]:
		var a: float = main.trail_angle(PFAD_K, r)
		_strecke.append(main.CENTER + Vector3(cos(a), 0, sin(a)) * r)
	var gz: float = main.LP.GASSE_Z  # Update 147: über den Rundweg in die südliche Quergasse
	_strecke.append(main.CENTER + Vector3(-sqrt(pow(main.LP.RUND_R, 2) - gz * gz), 0, gz))
	_strecke.append(main.CENTER + Vector3(_platz.pos.x - main.CENTER.x, 0, gz))
	_platz.pfad = _strecke[-1]
	return _platz


func frei_halten(p: Vector3) -> bool:
	return main._flat(p).distance_to(main._flat(platz().pos)) < FREI_R


# ---------------------------------------------------------------- Modelle

## Esel oder Lama mit vier Beinen (B0..B3) und Packlast ("Last"); auch der Packesel am Außenposten
func tier(art: String, last := false) -> Node3D:
	var t := Node3D.new()
	t.name = art
	d.teil(art + "Koerper", t)
	var i := 0
	for x in [-0.17, 0.17]:
		for z in [-0.42, 0.42]:
			var b: MeshInstance3D = d.teil(art + "Bein", t, Vector3(x, 0.74, z))
			b.name = "B%d" % i
			i += 1
	var l: MeshInstance3D = d.teil("Last", t)
	l.name = "Last"
	l.visible = last
	return t


## laufen (w = 1) oder stehen und wedeln (w = 0); t = Zeit/Schritt
func tier_anim(t: Node3D, w: float, s: float) -> void:
	for i in 4:
		var b := t.get_node_or_null("B%d" % i)
		if b:
			b.rotation.x = sin(s * 1.0 + (PI if i == 1 or i == 2 else 0.0)) * 0.5 * w
	var k := t.get_child(0) as Node3D
	if k:
		k.position.y = absf(sin(s)) * 0.05 * w + (1.0 - w) * sin(s * 0.7) * 0.01
		k.rotation.x = (1.0 - w) * sin(s * 0.5) * 0.02


func bauen() -> void:
	var pl := platz()
	node = Node3D.new()
	node.name = "Karawane"
	main.add_child(node)
	node.global_transform = Transform3D(Basis(Vector3.UP, float(pl.ry)), pl.pos)
	for i in STAENDE.size():
		var sp: Vector3 = STAENDE[i]
		var w := Node3D.new()
		w.position = sp
		w.rotation.y = atan2(sp.x, sp.z)  # Vorderseite (-Z) zur Platz-Mitte
		node.add_child(w)
		var g: MeshInstance3D = main.funktionen.teil(w, "handel", "StandGestell%d" % i, Vector3.ZERO)  # Update 149: jeder Stand sieht anders aus
		var dach: MeshInstance3D = main.funktionen.teil(w, "handel", "StandDach%d" % i, Vector3(0, 2.45, 0.3))
		main.funktionen.teil(w, "handel", "StandKisten%d" % i, Vector3(0, 0, 0.3))
		stand_nodes.append([g, dach, w])
		if i < 3:
			var ware := MeshInstance3D.new()
			ware.position = Vector3(0, 1.3, -0.2)
			ware.scale = Vector3.ONE * 1.6
			w.add_child(ware)
			waren_nodes.append(ware)
			preis_schilder.append(d.schild("", w, Vector3(0, 0.5, -0.74), 20, Color(1.0, 0.92, 0.75), PI))
		else:
			balken = d.teil("WaageBalken", w, Vector3(0, 1.8, -0.35))
			for x in [-0.8, 0.8]:
				schalen.append(d.teil("WaageSchale", balken, Vector3(x, 0, 0)))
			var seil := MeshInstance3D.new()
			seil.mesh = main._cyl(0.02, 0.02, 0.35, 6)
			seil.position = Vector3(0, 1.98, -0.35)
			w.add_child(seil)
			ankauf_schild = d.schild("", w, Vector3(0, 0.5, -0.74), 20, Color(1.0, 0.92, 0.75), PI)
	for i in 3:
		var t := tier(ARTEN[i], true)
		node.add_child(t)
		tiere.append(t)
	node.visible = false
	_warte_bauen()


func _teil198(eltern: Node3D, mesh: String, pos: Vector3, ry := 0.0) -> MeshInstance3D:
	var mi: MeshInstance3D = main.funktionen.teil(eltern, "schau198", mesh, pos, ry)  # art/schau198.py
	mi.material_override = main.zonen.blick_stoff
	mi.visibility_range_end = 120.0
	return mi


func _warte_bauen() -> void:
	schild_n = Node3D.new()
	schild_n.name = "KaraSchild"
	main.add_child(schild_n)
	schild_n.global_transform = node.global_transform * Transform3D(Basis(), SCHILD)
	_teil198(schild_n, "KaraSchild", Vector3.ZERO)
	schild_txt = d.schild("", schild_n, Vector3(0, 1.55, -0.115), 44, Color(0.3, 0.15, 0.07), PI)
	schild_txt.set_meta("schrift_frei", true)
	schild_txt.visibility_range_end = 40.0
	main.funktionen.kollision(schild_n, [[Vector3(2.8, 2.6, 0.3), Vector3(0, 1.3, 0)]])
	warte = Node3D.new()
	warte.name = "KaraWarten"
	main.add_child(warte)
	warte.global_transform = node.global_transform
	var kisten := []
	for i in STAENDE.size():
		var sp: Vector3 = STAENDE[i]
		_teil198(warte, "KaraBuendel%d" % i, sp, atan2(sp.x, sp.z))
		kisten.append([Vector3(1.6, 1.1, 1.6), sp + Vector3(0, 0.55, 0)])
	warte_form = main.funktionen.kollision(warte, kisten)
	var pf := [Vector3(-6.0, 0, 3.2), Vector3(-2.1, 0, 4.76), Vector3(2.1, 0, 4.76), Vector3(6.0, 0, 3.2)]  # hinter den Bündeln, je 4,2 m
	for i in pf.size():
		_teil198(warte, "KaraPfahl", pf[i])
		if i > 0:
			var v: Vector3 = pf[i] - pf[i - 1]
			_teil198(warte, "KaraWimpel", pf[i - 1], atan2(-v.z, v.x))


## Echte Minuten bis zum nächsten Besuch
func minuten() -> int:
	var tage_hin := posmod(1 - tage(), 3)
	if tage_hin == 0 and _t() >= KOMMT:
		tage_hin = 3
	return maxi(1, ceili((tage_hin + KOMMT - _t()) * main.DAY_SECONDS / 60.0))


func schild_text(ph: String) -> String:
	match ph:
		"":
			var n := minuten()
			return tr("Die Karawane kommt\nin %d Minuten.") % n if n > 1 else tr("Die Karawane kommt\nin einer Minute.")
		"kommt", "aufbau":
			return tr("Die Karawane\nist gleich da!")
		"offen":
			return tr("Die Karawane ist da.\nSie bleibt bis zum Abend.")
	return tr("Die Karawane zieht weiter.\nBis bald!")


func _warten(ph: String) -> void:
	var zu: bool = main.baustellen.zu("Karawane")
	schild_n.visible = not zu
	var leer: bool = not zu and ph in ["", "kommt"]
	if warte.visible != leer or warte_form.get_child(0).disabled == leer:
		warte.visible = leer
		for c in warte_form.get_children():
			c.set_deferred("disabled", not leer)
	schild_txt.text = schild_text(ph)


func _ware_zeigen(mi: MeshInstance3D, w: String) -> void:
	main.item_modell(mi, w, 0.8)


# ---------------------------------------------------------------- Ablauf (jeder Client für sich, aus Spieltag + Uhrzeit)

func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	var ph := phase()
	if ph != phase_alt:
		if ph == "kommt" and phase_alt == "" and zeit_force < 0.0:
			main.notify_local("Die Händlerkarawane kommt ans Camp! Seltene Waren und heute: %s doppelt bezahlt." % main.ZONES[wunsch_zone()].wood)
		elif ph == "offen" and zeit_force < 0.0:
			main.play_sfx("fanfare", node.global_position, -6.0, 1.2)
		phase_alt = ph
	node.visible = ph != ""
	warte_t -= delta
	if warte_t <= 0.0:
		warte_t = 1.0
		_warten(ph)
	if ph == "":
		return
	var t := _t()
	# Marktstände: Gestell wächst aus dem Boden, Markise klappt herunter (und umgekehrt beim Abbau)
	var auf := 0.0
	if ph == "aufbau":
		auf = (t - AUFBAU) / (OFFEN - AUFBAU)
	elif ph == "offen":
		auf = 1.0
	elif ph == "abbau":
		auf = 1.0 - (t - ABBAU) / (GEHT - ABBAU)
	for i in stand_nodes.size():
		var a := clampf(auf * 1.4 - i * 0.12, 0.0, 1.0)
		var s := stand_nodes[i] as Array
		(s[2] as Node3D).visible = a > 0.01
		(s[0] as Node3D).scale = Vector3(1, maxf(0.02, a), 1)
		(s[1] as Node3D).rotation.x = (1.0 - clampf(a * 2.0 - 1.0, 0.0, 1.0)) * -1.4
		(s[1] as Node3D).position.y = 2.45 * maxf(0.02, a)
	# Tiere: über den Pfad herein, parken hinter den Ständen
	var pl := platz()
	for i in tiere.size():
		var tn: Node3D = tiere[i]
		var f := 1.0
		if ph == "kommt":
			f = clampf((t - KOMMT) / (AUFBAU - KOMMT) * 1.3 - i * 0.15, 0.0, 1.0)
		elif ph == "geht":
			f = 1.0 - clampf((t - GEHT) / (WEG - GEHT) * 1.3 - (2 - i) * 0.15, 0.0, 1.0)
		var lauf := ph == "kommt" or ph == "geht"
		var pos := _weg(i, f)
		var pos2 := _weg(i, minf(1.0, f + 0.02))
		tn.global_position = pos
		if lauf and pos2.distance_to(pos) > 0.01:
			var dr := pos2 - pos if ph == "kommt" else pos - pos2
			tn.global_rotation.y = atan2(-dr.x, -dr.z)
		elif not lauf:
			tn.rotation.y = PI / 2
		tn.get_node("Last").visible = ph != "offen"
		tier_anim(tn, 1.0 if lauf and f > 0.0 and f < 1.0 else 0.0, Time.get_ticks_msec() * 0.008 + i)
	if d.headless():
		return
	var s2 := "%d|%s|%d" % [tage(), str(main.prog.get("karawane", {})), main.unlocked_zone]
	if s2 != sig:
		sig = s2
		_schilder()
	for i in waren_nodes.size():
		(waren_nodes[i] as Node3D).rotation.y += delta * 0.8
	kipp = move_toward(kipp, 0.0, delta * 0.3)
	if balken:
		balken.rotation.z = sin(Time.get_ticks_msec() * 0.006) * kipp * 0.4
	tick -= delta
	if tick <= 0.0:
		tick = 0.2
		if offen() and d.schaut(node.global_transform * Vector3(0, 1.4, 1.0), 14.0, 0.55):
			_karte()


## Weg eines Tieres: Pfad weit draußen -> Pfad am Platz -> Parkplatz hinter den Ständen
func _weg(i: int, f: float) -> Vector3:
	platz()
	var pts: Array = _strecke + [node.global_transform * Vector3(9.0, 0, 6.2), node.global_transform * PARK[i]]  # um den Markt herum, hinten hinein
	var ges := 0.0
	for j in pts.size() - 1:
		ges += (pts[j] as Vector3).distance_to(pts[j + 1])
	var s := f * ges
	for j in pts.size() - 1:
		var l: float = (pts[j] as Vector3).distance_to(pts[j + 1])
		if s <= l:
			return (pts[j] as Vector3).lerp(pts[j + 1], s / maxf(l, 0.01))
		s -= l
	return pts[-1]


func _schilder() -> void:
	var w := waren()
	for i in 3:
		_ware_zeigen(waren_nodes[i], w[i])
		var rest := VORRAT - gekauft(w[i])
		waren_nodes[i].visible = rest > 0
		preis_schilder[i].text = "%s\n%s" % [main.ITEMS[w[i]].name.to_upper(), main.fmt(preis(w[i])) if rest > 0 else "AUSVERKAUFT"]
	ankauf_schild.text = "KAUFE %s\nDOPPELTER PREIS" % main.ZONES[wunsch_zone()].wood.to_upper()


func _karte() -> void:
	var w := waren()
	var s := "[b]Händlerkarawane[/b]  ·  bis zum Abend da\n"
	for x in w:
		s += "%s: %s  (noch %d)\n" % [main.ITEMS[x].name, main.fmt(preis(x)), maxi(0, VORRAT - gekauft(x))]
	s += "Ankauf: [b]%s[/b] für den doppelten Preis (Waage, [E])" % main.ZONES[wunsch_zone()].wood
	main.stationen.fremd = [node.global_transform * Vector3(0, 3.6, 1.0), main.icon_tex("haendler"), s]


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	if node == null or not offen() or main._flat(pos).distance_to(main._flat(node.global_position)) > 10.0:
		return []
	var i: int = main.interact.bester(waren_nodes.map(func(n): return [n.global_position, 3.4 if n.visible else -1.0, 0.85]))
	if i >= 0:
		return ["c3", self, "kauf", i]
	if balken and d.schaut(balken.global_position, 3.6, 0.8):
		return ["c3", self, "ankauf"]
	return []


func prompt(t: Array) -> String:
	if t[2] == "kauf":
		var w: String = waren()[t[3]]
		return "[E] %s kaufen: %s  (%s)" % [main.ITEMS[w].name, main.fmt(preis(w)), main.ITEMS[w].use if main.ITEMS[w].use != "" else "selten"]
	return "[E] %s verkaufen: doppelter Preis" % main.ZONES[wunsch_zone()].wood


func use(t: Array) -> void:
	if t[2] == "kauf":
		req_kauf.rpc_id(1, int(t[3]))
	else:
		req_ankauf.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_kauf(i: int) -> void:
	if multiplayer.is_server():
		kauf(main._sender(), i)


func kauf(s: int, i: int) -> bool:
	if not offen() or i < 0 or i > 2:
		return false
	var w: String = waren()[i]
	var p := preis(w)
	if gekauft(w) >= VORRAT:
		main._tell(s, "%s ist ausverkauft." % main.ITEMS[w].name)
		return false
	if main.money < p:
		main._tell(s, main.geld_fehlt(p))
		return false
	main.money -= p
	var k: Dictionary = main.prog.get("karawane", {})
	if int(k.get("tag", -1)) != tage():
		k = {"tag": tage(), "kauf": {}}
	k.kauf[w] = int(k.kauf.get(w, 0)) + 1
	main.prog["karawane"] = k
	main._give(s, w, 1)
	main.sync_prog.rpc(main.prog)
	kauf_fx.rpc(i)
	main._send_team(0, "%s hat bei der Karawane %s gekauft." % [main._pname(s), main.ITEMS[w].name])
	return true


@rpc("authority", "call_local", "unreliable")
func kauf_fx(i: int) -> void:
	if d.headless() or i >= waren_nodes.size():
		return
	var mi: Node3D = waren_nodes[i]
	main.play_sfx("coin", mi.global_position, -2.0, 1.1)
	main.chips(mi.global_position, Color(1.0, 0.85, 0.3), 14)
	var tw := mi.create_tween()
	tw.tween_property(mi, "position:y", 1.8, 0.15).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "position:y", 1.3, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)


@rpc("any_peer", "call_local", "reliable")
func req_ankauf() -> void:
	if multiplayer.is_server():
		ankauf(main._sender())


## Server: nimmt alle Stämme der Wunsch-Sorte aus dem Rucksack, zahlt doppelt
func ankauf(s: int) -> float:
	var p = main._player(s)
	if not offen() or p == null or main._flat(p.global_position).distance_to(main._flat(node.global_position)) > 12.0:
		return 0.0
	var wz := wunsch_zone()
	var rest := []
	var raus := 0
	var raw := 0.0
	for l in main.carry_list.get(s, []):
		if int(l[0]) == wz:
			raus += 1
			raw += float(l[1]) * main.market_f(wz)
		else:
			rest.append(l)
	if raus == 0:
		main._tell(s, "Die Karawane kauft heute nur %s (Zone %d)." % [main.ZONES[wz].wood, wz])
		return 0.0
	var geld: float = raw * main.sell_mult(s) * ANKAUF_MULT
	main.money += geld
	main._stat(s, "geld", geld)
	main._stat(s, "holz", raus)
	main._record("verkauf", geld, s)
	main.prog_event("holz", float(raus))
	main._set_carry_list(s, rest)
	ankauf_fx.rpc(p.global_position, mini(raus, 6), geld)
	main._send_team(0, "%s hat der Karawane %d %s verkauft: +%s" % [main._pname(s), raus, main.ZONES[wz].wood, main.fmt(geld)])
	return geld


@rpc("authority", "call_local", "unreliable")
func ankauf_fx(von: Vector3, n: int, geld: float) -> void:
	if d.headless() or balken == null:
		return
	kipp = 1.0
	var ziel: Vector3 = (schalen[0] as Node3D).global_position + Vector3(0, -0.45, 0)
	for i in n:
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat_z(wunsch_zone())
		l.scale = Vector3.ONE * 0.6
		main.add_child(l)
		var a := von + Vector3(0, 1.2, 0)
		l.global_position = a
		var mitte: Vector3 = (a + ziel) * 0.5 + Vector3(0, 2.0, 0)
		var tw := l.create_tween()
		tw.tween_interval(i * 0.12)
		tw.tween_method(func(t: float): l.global_position = a.lerp(mitte, t).lerp(mitte.lerp(ziel, t), t), 0.0, 1.0, 0.7)
		tw.tween_callback(func():
			l.queue_free()
			main.play_sfx("kiste", ziel, -10.0, 1.2))
	main.float_text(ziel + Vector3(0, 1.6, 0), "+" + main.fmt(geld), Color(1.0, 0.85, 0.3), 70)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("karawane")
	var geld: float = main.money
	var uz: int = main.unlocked_zone
	main.unlocked_zone = maxi(uz, 5)
	main.prog.erase("karawane")
	zeit_force = 0.1
	if phase() != "":
		f.append("karawane frueh " + phase())
	if minuten() < 1 or minuten() > 37 or not "%d" % minuten() in schild_text(""):  # drei Spieltage sind 36 Minuten
		f.append("karawane schild %d %s" % [minuten(), schild_text("")])
	zeit_force = 0.5
	if not offen():
		f.append("karawane offen")
	var w := waren()
	if w.size() != 3 or w[0] == w[1] or w[1] == w[2] or w[0] == w[2]:
		f.append("karawane waren %s" % [w])
	main.money = 0.0
	if kauf(1, 0):
		f.append("karawane ohne geld")
	main.money = preis(w[0]) * 3.0
	if not kauf(1, 0) or not kauf(1, 0) or kauf(1, 0) or gekauft(w[0]) != 2:
		f.append("karawane vorrat %d" % gekauft(w[0]))
	var wz := wunsch_zone()
	if wz < 2 or wz > main.unlocked_zone:
		f.append("karawane wunsch %d" % wz)
	var p = main._player(1)
	if p:
		var pos0: Vector3 = p.global_position
		p.global_position = node.global_position
		var cl: Array = main.carry_list.get(1, [])
		var andere := 3 if wz != 3 else 4
		main._set_carry_list(1, [[wz, 100.0], [andere, 100.0], [wz, 100.0]])
		var m0: float = main.money
		var g := ankauf(1)
		var soll: float = 200.0 * main.market_f(wz) * main.sell_mult(1) * ANKAUF_MULT
		if absf(g - soll) > 0.01 or main.carry_list[1].size() != 1 or absf(main.money - m0 - g) > 0.01:
			f.append("karawane ankauf %.1f %.1f" % [g, soll])
		main._set_carry_list(1, cl)
		p.global_position = pos0
	if frei_halten(main.CENTER) or not frei_halten(platz().pos):
		f.append("karawane platz")
	zeit_force = -1.0
	if alt == null:
		main.prog.erase("karawane")
	else:
		main.prog["karawane"] = alt
	main.money = geld
	main.unlocked_zone = uz
	return f


func posen() -> void:
	var ma = main
	var t: Transform3D = node.global_transform
	ma.shot_posen.append(["karawane_kommt", func():
		zeit_force = KOMMT + (AUFBAU - KOMMT) * 0.6
		ma.build_all_near(t.origin)
		ma._pose(t * Vector3(-6.0, 0.5, -10.0), platz().pfad + Vector3(0, 1.0, 0), -0.12)])
	ma.shot_posen.append(["karawane_aufbau", func():
		zeit_force = AUFBAU + (OFFEN - AUFBAU) * 0.5
		ma._pose(t * Vector3(0, 0.5, -8.0), t * Vector3(0, 1.4, 2.0), -0.1)])
	ma.shot_posen.append(["karawane_markt", func():
		zeit_force = 0.5
		ma._pose(t * Vector3(0.5, 0.5, -6.5), t * Vector3(0, 1.3, 2.0), -0.12)])
	ma.shot_posen.append(["karawane_waage", func():
		ma._pose(t * Vector3(1.8, 0.5, -3.6), balken.global_position, -0.05)
		ankauf_fx(ma.local_player.global_position, 4, 12345.0)
		await get_tree().create_timer(0.5).timeout])
	ma.shot_posen.append(["karawane_geht", func():
		zeit_force = GEHT + (WEG - GEHT) * 0.4
		ma._pose(t * Vector3(-6.0, 0.5, -10.0), platz().pfad + Vector3(0, 1.0, 0), -0.12)])
