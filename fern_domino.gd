extends "res://fernort.gd"
## Update 214, Zone 6: das große Domino. Eine lange Reihe toter Stämme steht genau richtig. Ein Schubs, und es rumpelt durch die halbe Zone, bis
## der letzte Stamm den Gong trifft. Nur diese Reihe fällt, der Wald drumherum bleibt stehen. Über Nacht stellen die Affen alles wieder auf.
## Der Host sucht den Weg der Reihe einmal (in Häppchen) und merkt ihn sich: prog.domino214 [x, z, x, z, ...], der letzte Punkt ist der Gong.
## Stand: prog.fern.domino {t: Camp-Tag + 1, an dem sie gefallen ist}

const PLATZ := AABB(Vector3(-3.0, 0, -3.2), Vector3(6.0, 7.0, 6.0))
const ABST := 4.2
const GONG_AB := 4.9
const MAX := 26
const MIN := 14
const HOCH := [5.4, 5.0, 5.7]
const LIEGT := 1.36           # so weit kippt ein Stamm: er liegt auf dem Fuß vom nächsten
const FALL := 0.72            # Sekunden bis ganz unten
const TREFF := 0.55           # so lange braucht er, bis er den nächsten trifft
const SCHILD := Vector3(-2.0, 0, -1.7)

var punkte: Array = []        # Welt, Füße der Stämme
var gong_p := Vector3.INF
var kasten := AABB()
var such := {}                # Host: Stand der Suche
var gerodet_reihe := 0
var staemme: Array = []       # {g: Gelenk, cs: Hindernis, h}
var gong: Node3D
var los := -1.0               # uhr beim Schubs
var auf_t := -1.0             # uhr beim Aufstellen
var geklackt := 0
var gong_t := -100.0
var ende := -1.0              # Host: wann der Gong kommt


func _init() -> void:
	glb = "res://models/waldorte214.glb"
	_fern("domino", 6, 3.4, "Das große Domino", "Lumi: Da stehen ganz viele tote Stämme in einer Reihe. Als ob jemand auf etwas wartet.")


func gefallen() -> bool:
	return x("t") > 0


# ---------------------------------------------------------------- Reihe suchen (Host)

func _lies() -> void:
	var __a := Time.get_ticks_usec()
	_x__lies()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  fern_domino._lies"] = int(main.mt_log.get("  fern_domino._lies", 0)) + __k


func _x__lies() -> void:
	var a: Array = main.prog.get("domino214", [])
	if a.size() < 4 or punkte.size() == a.size() / 2 - 1 and Vector2(a[0], a[1]).distance_to(Vector2(punkte[0].x, punkte[0].z)) < 0.05:
		return
	punkte = []
	for i in a.size() / 2:
		punkte.append(Vector3(float(a[i * 2]), 0, float(a[i * 2 + 1])))
	gong_p = punkte.pop_back()
	kasten = AABB(gong_p, Vector3.ZERO)
	for p in punkte:
		kasten = kasten.expand(p)
	kasten = kasten.grow(3.0)
	fk.pflanzen_neu(node.position)
	if drin:
		_abbau()


## Steht hier die Reihe? Kein Busch hinein und kein anderer Ort darauf (funktionen.frei_halten, einfallort._platz_frei)
func frei(p: Vector3, r := 0.0) -> bool:
	if punkte.is_empty() or not kasten.grow(r).has_point(Vector3(p.x, 0, p.z)):
		return false
	if gong_p.distance_squared_to(Vector3(p.x, 0, p.z)) < (2.9 + r) * (2.9 + r):
		return true
	return punkte.any(func(q): return Vector2(q.x - p.x, q.z - p.z).length_squared() < (0.85 + r) * (0.85 + r))


func _anfang() -> void:
	var __a := Time.get_ticks_usec()
	_x__anfang()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  fern_domino._anfang"] = int(main.mt_log.get("  fern_domino._anfang", 0)) + __k


func _x__anfang() -> void:
	var o := Vector3(snappedf(node.position.x, 0.01), 0, snappedf(node.position.z, 0.01))
	such = {"weg": [[o, atan2(node.global_basis.z.x, node.global_basis.z.z), null]], "best": [], "n": 0, "zu": {}}


## Ein Schritt: vom letzten Punkt aus den besten freien nächsten nehmen, sonst zurück. true = fertig
func _such_schritt() -> bool:
	var __a := Time.get_ticks_usec()
	var __r = _x__such_schritt()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  fern_domino._such_schritt"] = int(main.mt_log.get("  fern_domino._such_schritt", 0)) + __k
	return __r


func _x__such_schritt() -> bool:
	such.n += 1
	var weg: Array = such.weg
	if weg.is_empty() or such.n > 900:
		return true
	var e: Array = weg.back()
	if e[2] == null:
		e[2] = _nachbarn(e[0], e[1])
	if e[2].is_empty():
		weg.pop_back()
		return false
	var w: float = e[2].pop_front()
	var ri := Vector3(sin(w), 0, cos(w))
	var p: Vector3 = e[0] + ri * ABST
	p = Vector3(snappedf(p.x, 0.01), 0, snappedf(p.z, 0.01))
	var feld := Vector2i(roundi(p.x / 1.5), roundi(p.z / 1.5))
	if such.zu.has(feld):  # von hier ging es schon einmal nicht weiter
		return false
	such.zu[feld] = true
	weg.append([p, w, null])
	if weg.size() > such.best.size() and weg.size() >= MIN and _frei(p + ri * GONG_AB, 2.4, 9.0):
		such.best = weg.map(func(q): return q[0]) + [p + ri * GONG_AB]
	return such.best.size() > MAX


func _nachbarn(p: Vector3, w: float) -> Array:
	var l := []
	for d in [0.0, 0.1, -0.1, 0.2, -0.2, 0.32, -0.32]:
		var q: Vector3 = p + Vector3(sin(w + d), 0, cos(w + d)) * ABST
		if _frei(q, 0.7, 3.0):
			l.append([absf(d) + 0.5 * _baeume(p, q).size(), w + d])
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.map(func(e): return e[1])


func _frei(p: Vector3, r: float, rand: float) -> bool:
	var ab_: float = main._dist_c(p)
	if main.zone_at(p) != wild or ab_ < main.ZR[wild - 1] + rand or ab_ > main.ZR[wild] - rand or main._blocked(p, wild) or main._on_trail(p, r + 2.6):
		return false
	for m in fk.waldplatz._meiden[wild]:
		if m[0] != Vector3.INF and p.distance_to(main._flat(m[0])) < float(m[1]) + r + 0.5:
			return false
	for m in fk.waldplatz._nah.get(wild, []):
		if p.distance_to(m[0]) < float(m[1]) + r + 1.6:
			return false
	for m in fk.module:
		if m != self and m.get("wild") and m.node and m.node.visible and m.node.position.distance_to(p) < float(m.radius) + r + 3.0:
			return false
	for b in fk.zonenleute._bauten:
		if p.distance_to(main._flat(b[0])) < float(b[1]) + r + 1.0:
			return false
	return not main.draussen.bahn.frei_halten(p, r + 1.0) and not main.draussen.spaet.frei_halten(p, r + 1.0) and not main.draussen.frei_halten(p) and main.zonen._frei_hash(p, r)


## Bäume und Stümpfe, die zwischen zwei Stämmen im Weg sind
func _baeume(a: Vector3, b: Vector3) -> PackedInt32Array:
	var out := PackedInt32Array()
	var c := Vector2i(floori(a.x / main.CHUNK), floori(a.z / main.CHUNK))
	for x_ in range(-1, 2):
		for y in range(-1, 2):
			for i in main.chunk_trees.get(c + Vector2i(x_, y), PackedInt32Array()):
				var q := Vector3(main.t_pos[i].x, 0, main.t_pos[i].y)
				if main.t_state[i] != 2 and main.t_zone[i] != 0 and Geometry3D.get_closest_point_to_segment(q, a, b).distance_to(q) < 1.0 + main._base_r(main.t_zone[i]) * main.SIZE_R[main.t_size[i]]:
					out.append(i)
	return out


func _reihe_roden() -> void:
	var __a := Time.get_ticks_usec()
	_x__reihe_roden()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  fern_domino._reihe_roden"] = int(main.mt_log.get("  fern_domino._reihe_roden", 0)) + __k


func _x__reihe_roden() -> void:
	gerodet_reihe = int(main.season)
	for i in punkte.size():
		if i >= punkte.size():
			return
		var ids := _baeume(punkte[i], punkte[i + 1] if i + 1 < punkte.size() else gong_p)
		if not ids.is_empty():
			for t in ids:
				main.t_state[t] = 2
			main.set_tree_states.rpc(ids, 2)
		await get_tree().process_frame  # jedes Bild ein Stein, am Stück waren es 30 ms


# ---------------------------------------------------------------- Ablauf

func host(_delta: float) -> void:
	if not punkte.is_empty() and punkte[0].distance_to(main._flat(node.position)) > 0.1:  # der Ort ist umgezogen
		punkte = []
		main.prog.erase("domino214")
	if punkte.is_empty() and main.prog.get("domino214", []).is_empty():
		if not fk.waldplatz.fertig(wild):  # der Host ist vielleicht im Camp und nur ein Gast hier draußen
			fk.waldplatz.weiter(wild)
			return
		if such.is_empty():
			_anfang()
		if not such.weg.is_empty() and not main.zonen.ringsum_bekannt(such.weg.back()[0], Time.get_ticks_usec() + 2000):
			return
		if _such_schritt():
			var l := []
			for p in such.best:
				l.append_array([snappedf(p.x, 0.01), snappedf(p.z, 0.01)])
			main.prog["domino214"] = l if l.size() > 4 else [0.0, 0.0]
			main.sync_prog.rpc(main.prog)
			such = {}
	_lies()
	if punkte.is_empty():
		return
	if gerodet_reihe != int(main.season):
		_reihe_roden()
	if ende >= 0.0 and uhr > ende:
		ende = -1.0
		main._send_team(0, "DONG! Das große Domino ist durch: %d Stämme, und keiner hat gewackelt." % punkte.size())
		lohn(main.players_node.get_children().filter(func(p): return main.zone_at(p.global_position) == wild), "splitter", 3, "Vom großen Rumpeln ist etwas für dich heruntergefallen.")
	if gefallen() and ende < 0.0 and x("t") != main.draussen.klima.tage() + 1:
		merke("t", 0)
		melde("auf", [])


func tat(_s: int, _i: int) -> void:
	if gefallen() or punkte.is_empty() or auf_t >= 0.0 and uhr - auf_t < 2.0:
		return
	merke("t", main.draussen.klima.tage() + 1)
	ende = uhr + dauer()
	melde("schubs", [])


func dauer() -> float:
	return TREFF * (punkte.size() - 1) + TREFF * 1.05


func aufbau() -> void:
	var __a := Time.get_ticks_usec()
	_x_aufbau()
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  fern_domino.aufbau"] = int(main.mt_log.get("  fern_domino.aufbau", 0)) + __k


func _x_aufbau() -> void:
	staemme = []
	if not multiplayer.is_server():
		_lies()
		if drin == null:  # neue Reihe gelesen: _lies hat abgebaut, im nächsten Bild geht es frisch weiter
			return
	var s := fern("DomSchild", SCHILD)
	s.rotation.y = -0.35
	fk.schild(s, tr("Das große Domino") + "\n" + tr("Bitte nur EINMAL schubsen."), Vector3(0, 1.36, -0.14), 30, Color(0.26, 0.14, 0.06))
	if punkte.is_empty():
		return
	var inv := node.global_transform.affine_inverse()
	for i in punkte.size():
		var nach: Vector3 = (punkte[i + 1] if i + 1 < punkte.size() else gong_p) - punkte[i]
		fern("DomLoch", inv * punkte[i])
		var g := gelenk(inv * punkte[i])
		g.rotation.y = atan2(nach.x, nach.z) - node.rotation.y
		var kipp := gelenk(Vector3.ZERO, g)
		var m := fern("DomStamm%d" % (i % 3), Vector3.ZERO, kipp)
		m.rotation.y = i * 1.9
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.42
		c.height = HOCH[i % 3] - 0.3
		cs.shape = c
		cs.position.y = c.height * 0.5
		sb.add_child(cs)
		kipp.add_child(sb)
		staemme.append({"g": kipp, "cs": cs, "h": HOCH[i % 3], "w": 0.0})
	var letzte: Vector3 = gong_p - punkte.back()
	var r := gelenk(inv * gong_p)
	r.rotation.y = atan2(letzte.x, letzte.z) - node.rotation.y
	fern("DomRahmen", Vector3.ZERO, r)
	gong = gelenk(Vector3(0, 3.7, 0), r)
	fern("DomGong", Vector3(0, -1.3, 0), gong)
	for a in [-1.0, 1.0]:
		var sb := saeule(0.35, 4.5)
		sb.position = r.position
		sb.rotation.y = r.rotation.y
		sb.get_child(0).position = Vector3(a * 1.85, 2.25, 0)
	if gefallen() and (los < 0.0 or uhr - los > dauer() + 2.0):
		geklackt = punkte.size() + 1
		los = -1.0


## Winkel von Stamm i, t Sekunden nach seinem Anstoß
func _winkel(i: int, t: float) -> float:
	var ziel := LIEGT if i < staemme.size() - 1 else 1.12  # der letzte lehnt am Gong
	if t <= 0.0:
		return 0.0
	if t < FALL:
		return ziel * pow(t / FALL, 2.1)
	return ziel - 0.07 * exp(-(t - FALL) * 5.0) * absf(sin((t - FALL) * 14.0))


func bild(_delta: float) -> void:
	if staemme.is_empty():
		_lies()  # Gäste: die Reihe kam erst nach dem Bauen
		return
	var laeuft := los >= 0.0 and uhr - los < dauer() + 2.0
	if los >= 0.0 and not laeuft:
		los = -1.0
	for i in staemme.size():
		var s: Dictionary = staemme[i]
		var w := 0.0
		if laeuft:
			w = _winkel(i, uhr - los - TREFF * i)
		elif gefallen():
			w = _winkel(i, 9.0)
		elif auf_t >= 0.0 and uhr - auf_t < 4.0:  # nacheinander wieder auf, mit einem kleinen Wackeln am Ende
			var t := clampf((uhr - auf_t - 0.07 * i) / 1.2, 0.0, 1.0)
			w = _winkel(i, 9.0) * (1.0 - ease(t, 0.35)) + 0.05 * sin(t * 18.0) * t * (1.0 - t)
		if i == 0 and w == 0.0 and not laeuft:
			w = 0.02 * sin(uhr * 1.7)  # der erste wackelt schon
		if absf(w - s.w) < 0.0005:
			continue
		s.w = w
		s.g.rotation.x = w
		s.cs.disabled = w > 0.05 and w < 1.0 and (laeuft or auf_t >= 0.0)
	while laeuft and geklackt <= staemme.size() and uhr - los > TREFF * geklackt:
		_klack(geklackt)
		geklackt += 1
	var g := uhr - gong_t
	gong.rotation.x = 0.5 * exp(-g * 0.55) * sin(g * 5.0) if g < 9.0 else 0.0


## Stamm n trifft den nächsten (oder der letzte den Gong)
func _klack(n: int) -> void:
	if n == 0:
		return
	var inv := node.global_transform.affine_inverse()
	if n >= staemme.size():
		gong_t = uhr
		var g := inv * gong_p + Vector3(0, 2.4, 0)
		ton("glocke", g, 8.0, 0.32)
		ton("bumm", g, 4.0, 0.6)
		ton("fanfare", g, -2.0)
		spaeter(0.7, func(): ton("glocke", g, 3.0, 0.32))
		main.confetti_at(wo(g + Vector3(0, 2.0, 0)))
		main._shake_near(gong_p, 0.5, 45.0)
		return
	var p: Vector3 = inv * punkte[n]
	ton("holzblock", p + Vector3(0, 3, 0), 5.0, randf_range(0.5, 0.62))
	ton("fall", p, 1.0, randf_range(0.8, 1.0))
	main._shake_near(punkte[n], 0.22, 22.0)
	main.chips(punkte[n] + Vector3(0, 3.3, 0), Color(0.72, 0.65, 0.54), 5 if main.mobile else 10)
	main.chips(punkte[n - 1].lerp(punkte[n], 0.5) + Vector3(0, 0.3, 0), Color(0.55, 0.45, 0.3), 6 if main.mobile else 12)
	var lp = main.local_player  # wer im Weg steht, wird weggehopst, mehr nicht
	var l: Vector3 = main._flat(lp.global_position)
	var q := Geometry3D.get_closest_point_to_segment(l, punkte[n - 1], punkte[n])
	if lp.ride_t < 0.0 and lp.global_position.y < 2.0 and l.distance_to(q) < 1.1:
		var quer: Vector3 = (punkte[n] - punkte[n - 1]).normalized().cross(Vector3.UP)
		lp.velocity.y = 5.0
		lp.push = quer * (6.0 if quer.dot(l - q) >= 0.0 else -6.0)
		ton("quiek", p, 0.0, 1.1)


func fx(was: String, _d: Array) -> void:
	match was:
		"schubs":
			los = uhr
			auf_t = -1.0
			geklackt = 1
			ton("creak", Vector3(0, 2, 0), 3.0, 0.7)
			ton("raschel", Vector3(0, 1, 0))
		"auf":
			auf_t = uhr
			los = -1.0
			ton("kicher", Vector3(0, 2, 0))


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	return ["domino"] if drin and not staemme.is_empty() and not gefallen() and fk.schaut(wo(Vector3(0, 1.5, 0)), 3.6, 0.86) else []


func prompt(_t: Array) -> String:
	return "[E] Den ersten Stamm schubsen"


func use(_t: Array) -> void:
	will()


## Die Reihe steht auf keinem Weg, keinem Ort, und nichts steckt ineinander. Danach ein Schubs bis zum Gong
func probe() -> Array:
	var f := []
	fk.waldplatz.liste(wild, "ding")
	var war := main.prog.get("domino214", []) as Array
	_anfang()
	var zeit := Time.get_ticks_msec()
	var lang := 0
	while true:
		var t := Time.get_ticks_msec()
		var fertig := _such_schritt()
		lang = maxi(lang, Time.get_ticks_msec() - t)
		if fertig:
			break
	var l := []
	var n: int = such.n
	for p in such.best:
		l.append_array([p.x, p.z])
	punkte = []
	main.prog["domino214"] = l
	if l.size() >= 4:
		_lies()
	if punkte.size() < MIN:
		return ["domino: nur %d Stämme" % punkte.size()]
	var weit: float = punkte[0].distance_to(gong_p)
	var weg_ := 0
	for i in punkte.size():
		weg_ += _baeume(punkte[i], punkte[i + 1] if i + 1 < punkte.size() else gong_p).size()
		if i > 1 and main._on_trail(punkte[i], 1.5):
			f.append("domino: Stamm %d steht auf dem Weg" % i)
		for j in i - 1:
			if punkte[i].distance_to(punkte[j]) < ABST * 1.3:
				f.append("domino: Stamm %d zu nah an %d" % [i, j])
	print("DOMINO %d Stämme, %.0f m weit, %d Bäume im Weg, %d Schritte, %d ms, längster %d ms" % [punkte.size(), weit, weg_, n, Time.get_ticks_msec() - zeit, lang])
	_abbau()
	drin = Node3D.new()
	node.add_child(drin)
	aufbau()
	los = -1.0
	tat(1, 0)
	fx("schubs", [])
	if not gefallen() or ende < 0.0:
		f.append("domino: Schubs zählt nicht")
	var war_uhr := uhr
	for k in int((dauer() + 0.5) / 0.1):
		uhr += 0.1
		bild(0.1)
	var alt_ids := [gerodet_reihe]
	gerodet_reihe = int(main.season)  # in der Prüfung bleibt der Wald stehen
	host(0.1)
	if geklackt != staemme.size() + 1 or gong_t < 0.0 or ende >= 0.0 or fk.heute_n(1, "fern_domino") > 1:
		f.append("domino: %d von %d gefallen, Gong %.1f" % [geklackt - 1, staemme.size(), gong_t])
	if absf(staemme[3].g.rotation.x - LIEGT) > 0.06:
		f.append("domino: Stamm liegt nicht")
	merke("t", 1)
	if main.draussen.klima.tage() != 0:
		host(0.1)
		if gefallen():
			f.append("domino steht am nächsten Tag nicht wieder")
	fx("auf", [])
	for k in 50:
		uhr += 0.1
		bild(0.1)
	merke("t", 0)
	uhr = war_uhr
	los = -1.0
	auf_t = -1.0
	gong_t = -100.0
	such = {}
	gerodet_reihe = alt_ids[0]
	punkte = []
	staemme = []
	main.prog.erase("domino214")
	if not war.is_empty():
		main.prog["domino214"] = war
		_lies()
	return f


func bilder() -> Array:
	var bis := func():
		for i in 600:
			if not punkte.is_empty():
				break
			await get_tree().process_frame
		await get_tree().create_timer(1.0).timeout
	return [["domino", Vector3(-1.0, 0.0, -6.5), Vector3(0, 0, 3), 0.45, bis, 0.12],
		["domino_faellt", Vector3(-3.5, 0.0, -4.5), Vector3(0, 0, 6), 0.45, func():
			await bis.call()
			merke("t", main.draussen.klima.tage() + 1)
			melde("schubs", [])
			await get_tree().create_timer(2.6).timeout, 0.12]]


func posen() -> void:
	super()
	for b in [["domino_reihe", 3, 0.0], ["domino_rumpelt", 6, 9.0]]:  # neben der Reihe entlang geschaut
		main.shot_posen.append([b[0], func():
			main.zonen.sofort(node.position)
			await get_tree().create_timer(1.0).timeout
			var a: Vector3 = punkte[b[1]]
			var hin: Vector3 = (punkte[int(b[1]) + 6] - a).normalized()
			main._pose(a + hin.cross(Vector3.UP) * 2.6, a + hin * 16.0, 0.14)
			for i in main._trees_near(a + hin * 5.0, 9.0):  # freie Sicht fürs Bild
				main.fell_tree(i, hin)
			main.zonen.sofort(a)
			await get_tree().create_timer(2.5).timeout
			if b[2] > 0.0:
				merke("t", main.draussen.klima.tage() + 1)
				melde("schubs", [])
			else:
				merke("t", 0)
				los = -1.0
			await get_tree().create_timer(TREFF * float(b[2]) + 0.4).timeout])
	main.shot_posen.append(["domino_gong", func():
		main.zonen.sofort(node.position)
		await get_tree().create_timer(1.0).timeout
		merke("t", main.draussen.klima.tage() + 1)
		melde("schubs", [])
		main._pose(gong_p + (punkte.back() - gong_p).normalized().rotated(Vector3.UP, 0.45) * 6.0, gong_p, 0.2)
		for i in main._trees_near(gong_p + (punkte.back() - gong_p).normalized().rotated(Vector3.UP, 0.45) * 3.0, 6.0):
			main.fell_tree(i, Vector3(1, 0, 0))  # freie Sicht fürs Bild
		main.zonen.sofort(gong_p)
		await get_tree().create_timer(dauer() - 0.6).timeout])  # nach der Pose wartet main noch 1,2 s bis zum Bild
