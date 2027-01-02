extends "res://tier216.gd"
## Update 216 Neue Tiere im Wald: ein Gürteltier, das sich zur Kugel rollt, wenn man zu nah kommt, ein Tukan mit riesigem Schnabel, der Sprüche verdreht,
## und ein Otter, der auf einem rollenden Stamm reitet. Sie tauchen immer wieder in der Nähe von jemandem im Wald auf.
## Der Host führt sie (h), alle Rechner lassen sie nur von A nach B laufen (geh_fx). Von hier aus kommen auch alle neuen Sachen aus 216 (naechste).

const ARTEN := ["guertel", "tukan", "otter"]
const PAUSE := {"guertel": [35.0, 80.0], "tukan": [50.0, 110.0], "otter": [70.0, 140.0]}
const TEMPO := {"guertel": 0.9, "kugel": 5.5, "tukan": 7.0, "otter": 3.0}
const SCHRITTE := 9               # so oft zieht es weiter, dann verschwindet es
const GABEN_TAG := 4
const SPRUECHE := [
	"Morgenstund hat Holz im Mund!", "Wer andern eine Grube gräbt, braucht eine Banane!", "Alle guten Dinge sind Drachen!", "Der frühe Vogel fängt den Sturm!",
	"Es ist kein Meister vom Baum gefallen!", "Viele Köche verderben den Baum!", "Lügen haben kurze Schnäbel!", "Was der Affe nicht kennt, das wirft er nicht!",
]

# Host
var h := {}                       # Art -> {pos, t, rest}
var uhr := {"guertel": 25.0, "tukan": 45.0, "otter": 70.0}
var takt_h := 0.0
# Bild
var b := {}                       # Art -> {f, n, von, nach, t, d, was, stamm}


func _init() -> void:
	_init_216("wildtiere")


func _host(delta: float) -> void:
	naechste(delta)
	takt_h += delta
	if takt_h < 0.25 or not offen():
		return
	var d := takt_h
	takt_h = 0.0
	for art in ARTEN:
		if not h.has(art):
			uhr[art] = float(uhr[art]) - d
			if float(uhr[art]) <= 0.0:
				var l := im_wald()
				uhr[art] = randf_range(PAUSE[art][0], PAUSE[art][1]) if not l.is_empty() and kommen(art, l.pick_random().global_position) else 12.0
			continue
		var w: Dictionary = h[art]
		w.t = float(w.t) - d
		var nah_ = _naechster(w.pos)
		var m: float = main._flat(nah_.global_position).distance_to(w.pos) if nah_ else INF
		if m > 55.0 or int(w.rest) <= 0 and m > 14.0:
			h.erase(art)
			weg_fx.rpc(art)
		elif float(w.t) <= 0.0 or art == "guertel" and m < 2.6 and w.was != "kugel" or art == "tukan" and m < 1.6 and w.was != "flug" :
			_weiter(art, nah_, m)


func _naechster(p: Vector3) -> Node:
	var best: Node = null
	for q in main.players_node.get_children():
		if best == null or q.global_position.distance_squared_to(p) < best.global_position.distance_squared_to(p):
			best = q
	return best


func kommen(art: String, bei: Vector3) -> bool:
	var o := stelle(bei, 9.0, 16.0, 0.8, Vector3.ZERO, 15)
	if o == Vector3.INF:
		return false
	h[art] = {"pos": o, "t": 2.0, "rest": SCHRITTE, "was": ""}
	da_fx.rpc(art, o)
	return true


func _weiter(art: String, wer: Node, m: float) -> void:
	var w: Dictionary = h[art]
	w.rest = int(w.rest) - 1
	var fort := Vector3.ZERO      # weg vom Spieler
	if wer and m < 6.0:
		fort = (w.pos - main._flat(wer.global_position)).normalized()
	match art:
		"guertel":
			if m < 6.0:
				_rolle(fort)
			else:
				_zug(art, 1.5, 4.5, "", Vector3.ZERO, [2.0, 5.0])
		"tukan":
			_zug(art, 7.0, 13.0, "flug", fort, [5.0, 10.0])
		"otter":
			_zug(art, 6.0, 11.0, "surf", Vector3.ZERO, [2.5, 6.0])


func _rolle(fort: Vector3) -> void:
	_zug("guertel", 5.0, 9.0, "kugel", fort, [2.5, 5.0])


func _zug(art: String, von: float, bis: float, was: String, ri: Vector3, rast: Array) -> void:
	var w: Dictionary = h[art]
	var z: Vector3 = w.pos
	for v in 8:  # möglichst ohne Baum im Weg, zur Not ein kürzeres Stück
		var q := stelle(w.pos, von * (1.0 - v * 0.1), bis * (1.0 - v * 0.1), 0.8, ri if v < 6 else Vector3.ZERO, 5)  # wenige Versuche: findet es nichts, ruht das Tier eben noch einmal
		if q == Vector3.INF:
			continue
		z = q
		if was == "flug" or range(1, 7).all(func(i): return main._trees_near((w.pos as Vector3).lerp(q, i / 6.0), 0.9).is_empty()) and main.lplan.frei_bis(w.pos, q):
			break
		z = w.pos
	var d := maxf(0.4, (w.pos as Vector3).distance_to(z) / float(TEMPO.get("kugel" if was == "kugel" else art)))
	if z != w.pos:
		geh_fx.rpc(art, w.pos, z, d, was)
	w.pos = z
	w.was = was
	w.t = d + randf_range(rast[0], rast[1])


@rpc("any_peer", "call_local", "reliable")
func req_tier(art: String) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or not h.has(art) or main._flat(p.global_position).distance_to(h[art].pos) > 5.0 or Time.get_ticks_msec() < int(h[art].get("sperre", 0)):
		return
	var w: Dictionary = h[art]
	w["sperre"] = Time.get_ticks_msec() + 2500
	match art:
		"guertel":
			_rolle((w.pos - main._flat(p.global_position)).normalized())
			if fk.heute_frei(s, "guertel", GABEN_TAG):
				fk.heute_plus(s, "guertel")
				main._give(s, "banane", 1)
				main._tell(s, "Das Gürteltier rollt davon und lässt dir eine Banane da.")
		"tukan":
			w.t = 4.5
			tu_fx.rpc(art, s, randi() % SPRUECHE.size())
		"otter":
			w.t = 3.5
			tu_fx.rpc(art, s, 0)


# ---------------------------------------------------------------- Alle

func fuer_neue(id: int) -> void:
	for art in h:
		da_fx.rpc_id(id, art, h[art].pos)


@rpc("authority", "call_local", "reliable")
func da_fx(art: String, o: Vector3) -> void:
	if headless:
		return
	weg_fx(art)
	var n := Node3D.new()
	n.rotation.y = randf() * TAU
	main.add_child(n)
	n.global_position = o
	var e := {"n": n, "von": o, "nach": o, "t": 1.0, "d": 1.0, "was": ""}
	if art == "otter":
		e["stamm"] = neu("OtterStamm", Vector3(0, 0.24, 0), n)
	e["f"] = figur(art, n, Vector3(0, 0.47 if art == "otter" else 0.0, 0), 0.0, 1.0 if art == "guertel" else 1.15)
	b[art] = e
	main.laufregel.dazu(n, 1.6 if art == "otter" else 1.3, {"huepft": art == "guertel", "fest": true})
	main.chips(o + Vector3(0, 0.3, 0), Color(0.35, 0.6, 0.25), 8)
	if art == "tukan":
		sagt(e.f, 1.25, "Krah! Krah!", 2.5)
		ton("bird", o, 0.0, 0.7)


@rpc("authority", "call_local", "reliable")
func weg_fx(art: String) -> void:
	if b.has(art):
		main.chips(b[art].n.global_position + Vector3(0, 0.4, 0), Color(0.35, 0.6, 0.25), 10)
		b[art].n.queue_free()
		b.erase(art)


@rpc("authority", "call_local", "reliable")
func geh_fx(art: String, von: Vector3, nach: Vector3, d: float, was: String) -> void:
	if b.has(art):
		b[art].merge({"von": von, "nach": nach, "t": 0.0, "d": maxf(0.2, d), "was": was, "tat": ""}, true)
		if was == "kugel":
			ton("boing", von, -4.0, 1.4)
		elif was == "flug":
			ton("wusch", von, -8.0, 1.5)


@rpc("authority", "call_local", "reliable")
func tu_fx(art: String, peer: int, nr_: int) -> void:
	if art == "otter":
		pose_an(peer, 1.6, func(p: Node3D, t: float):
			p.arm_l.rotation = Vector3(1.5, 0, 0.35 + absf(sin(t * 11.0)) * 0.35)
			p.arm_r.rotation = Vector3(1.5, 0, -0.35 - absf(sin(t * 11.0)) * 0.35))
	if not b.has(art):
		return
	var e: Dictionary = b[art]
	e["tat"] = "redet" if art == "tukan" else "jubel"
	e["tat_t"] = 3.0
	if art == "tukan":
		sagt(e.f, 1.25, SPRUECHE[clampi(nr_, 0, SPRUECHE.size() - 1)], 4.0)
		ton("bird", e.n.global_position, 0.0, 0.7)
	else:
		ton("klatsch", e.n.global_position, -2.0)
		ton("quiek", e.n.global_position, -4.0, 1.6)


func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty():
		return
	if multiplayer.is_server():
		_host(delta)
	for art in b:
		_bild(art, b[art], delta)


func _bild(art: String, e: Dictionary, delta: float) -> void:
	if main.local_player == null or main.local_player.global_position.distance_squared_to(e.n.global_position) > 3600.0:
		return
	e.t = float(e.t) + delta
	e["tat_t"] = float(e.get("tat_t", 0.0)) - delta
	var u := clampf(float(e.t) / float(e.d), 0.0, 1.0)
	var alt: Vector3 = e.n.global_position
	var p: Vector3 = (e.von as Vector3).lerp(e.nach, u if art != "tukan" else smoothstep(0.0, 1.0, u))
	if e.was == "flug":
		p.y = sin(u * PI) * 3.2
		p = main.laufregel.gesicht(p)
	e.n.global_position = p
	var tempo: float = main._flat(p - alt).length() / maxf(delta, 0.001)
	var lauft := u < 1.0
	if lauft and main._flat(e.nach - e.von).length() > 0.1:
		var ri: Vector3 = e.nach - e.von
		e.n.rotation.y = lerp_angle(e.n.rotation.y, atan2(-ri.x, -ri.z), minf(1.0, delta * 9.0))
	var was := str(e.was) if lauft else ""
	if art == "guertel" and not lauft and e.was == "kugel" and float(e.t) < float(e.d) + 1.2:
		was = "kugel"  # erst vorsichtig warten, dann wieder aufrollen
	if art == "otter":
		e.stamm.rotation.x -= tempo * delta / 0.24
		was = "surf"
		if e.f.get("dreh", 0.0) != 1.0:
			e.f["dreh"] = 1.0
			e.f.n.rotation.y = PI / 2  # steht quer zum Rollen auf dem Stamm
	if float(e.tat_t) > 0.0 and not lauft:
		was = e.tat
	bewegen(e.f, delta, tempo if lauft else 0.0, was)


func target(_p: Vector3) -> Array:
	for art in b:
		if fk.schaut(b[art].n.global_position + Vector3(0, 0.4, 0), 4.0, 0.8):
			return [art]
	return []


func prompt(t: Array) -> String:
	return {"guertel": "[E] Das Gürteltier anstupsen", "tukan": "[E] Dem Tukan zuhören", "otter": "[E] Für den Otter klatschen"}[t[0]]


func use(t: Array) -> void:
	req_tier.rpc_id(1, t[0])


func _lauf_probe(art: String) -> String:
	if not range(16).any(func(i):  # an einer dichten Stelle geht es nicht, im Spiel probiert er es später neu
			var q: float = lerpf(main.ZR[1], main.ZR[2], 0.3 + 0.04 * i)
			return kommen(art, main._at_q(main.trail_angle(i % main.TRAILS, q), q))):
		return "wildtiere: kein Platz für %s" % art
	var weg_ := 0.0
	for k in 60:  # an einer engen Stelle bleibt es auch einmal stehen
		if weg_ >= 2.0:
			break
		var a: Vector3 = h[art].pos
		_weiter(art, null, INF)
		weg_ += a.distance_to(h[art].pos)
	return "wildtiere: %s bewegt sich nicht" % art if weg_ < 2.0 else ""


func selbsttest() -> Array:
	var f := []
	probe = true
	var r := REIHE216.filter(func(x): return fk.get(x[0]) == null).map(func(x): return x[0])
	if not r.is_empty():
		f.append("Update 216 ohne Modul: %s" % [r])
	var alt := h
	h = {}
	var uz: int = main.unlocked_zone
	main.unlocked_zone = maxi(uz, 3)
	for art in ARTEN:
		var fehlt := ""
		for versuch in 3:  # die Stelle ist gewürfelt: eine enge ist kein Fehler, drei hintereinander schon
			fehlt = _lauf_probe(art)
			if fehlt == "":
				break
			weg_fx.rpc(art)
		if fehlt != "":
			f.append(fehlt)
		weg_fx.rpc(art)
	main.unlocked_zone = uz
	h = alt
	probe = false
	return f


func posen() -> void:
	for x in [["guertel", ""], ["guertel", "kugel"], ["tukan", "redet"], ["tukan", "flug"], ["otter", "surf"]]:
		main.shot_posen.append(["wildtiere_%s_%s" % x, func():
			main.day_time = 0.45
			var q: float = (main.ZR[0] + main.ZR[1]) * 0.5
			var o: Vector3 = main._at_q(main.trail_angle(1, q), q)
			var raus := main._flat(o - main._at_q(main.trail_angle(1, q - 10.0), q - 10.0)).normalized() as Vector3
			var quer := raus.cross(Vector3.UP)
			main._pose(o, o + raus * 3.0, -0.12)
			h.clear()
			for art in b.keys():
				weg_fx(art)
			da_fx(x[0], o + raus * 2.6 - quer * 1.4)
			b[x[0]].n.rotation.y = atan2(raus.x, raus.z) + 0.6
			await get_tree().create_timer(0.5).timeout
			if x[1] == "redet":
				tu_fx("tukan", 0, 0)
			elif x[1] != "":
				geh_fx(x[0], o + raus * 2.8 - quer * 1.6, o + raus * 3.4 + quer * 2.4, 1.6, x[1])
			await get_tree().create_timer(0.7).timeout])
