extends Node
## Update 132 Zonen-Geschichten: in jeder der 25 Zonen steht neben einem Trampelpfad jemand mit einer kleinen Geschichte
## in 3 bis 4 Schritten (Texte: zonentexte.gd). Das Team löst sie zusammen. Zum Schluss gibt es ein Dankeschön (klein) und
## bei der Figur brennt für immer eine Laterne. Aufgestellte Sachen (Vogelhäuser, Laternen, Schilder) bleiben stehen.
## Plätze werden gesucht (natürliche Lücken zwischen den Bäumen), es wird nichts gerodet. Gebaut wird nur in der Nähe.
## Daten: main.prog.zq {"<zone>": [Schritt, Anzahl, Bits der erledigten Dinge]}

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const LEUTE: Array = preload("res://zonentexte.gd").LEUTE
const PLAUSCH: Dictionary = preload("res://zonenplausch.gd").PLAUSCH
const PLATZ := AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))
const SICHT := 95.0
const GELD := 20.0           # x Holzwert der Zone, wie 20 Stämme
const WOHER := {"banane": "von Bananenstauden im Wald", "melone": "aus dem Wald", "harz": "tropft beim Hacken aus Bäumen", "fisch": "aus dem Teich im Camp", "kohle": "aus der Köhlerei", "pilz": "wachsen im Wald", "kristall": "aus der Mine"}

var node: Node3D = null      # kein Ort im Camp
var _orte := {}              # Zone -> {p, ry, d: [Dinge], z: Fahne}
var gebaut := {}             # Zone -> {n, arm, blase, dinge: [Node3D], sig, laterne}
var laeufe := {}             # Host: peer -> [Zone, Sekunden übrig]
var fenster_z := 0
var tick := 0.0
var host_t := 0.0
var letzte_zone := 0
var gezeigt := {}
var besuche := {}            # Zone -> so oft hat mich die Figur nach ihrer Geschichte begrüßt
var lauf_ende := 0           # eigener Lauf: ms


func daten(z: int) -> Array:
	return main.prog.get("zq", {}).get(str(z), [0, 0, 0])


func fertig(z: int) -> bool:
	return int(daten(z)[0]) >= LEUTE[z].s.size()


## Geschichte fertig: das Dankeschön, danach bei jedem Besuch der nächste Satz
func danach(z: int) -> String:
	var n: int = besuche.get(z, 0) % (PLAUSCH[z].size() + 1)
	return LEUTE[z].dank if n == 0 else PLAUSCH[z][n - 1]


## aktueller Schritt [Art, Werte, Text] oder []
func schritt(z: int) -> Array:
	return [] if fertig(z) else LEUTE[z].s[int(daten(z)[0])]


func _art(z: int) -> String:
	var s := schritt(z)
	return "" if s.is_empty() else str(s[0])


# ---------------------------------------------------------------- Plätze suchen (überall gleich, ohne Netz)

var _bauten := []            # [Ort, Radius]: feste Gebäude und Lichtungen, die zonen.frei nicht kennt


func _frei(p: Vector3, r: float, z: int) -> bool:
	if _bauten.is_empty():
		_bauten = [[main.FAB_POS, main.FAB_HALF * 1.42 + 6.0], [main.GEHEIM_POS, 14.0], [main.KOENIG_POS, 14.0], [preload("res://affendorf.gd").ORT, preload("res://affendorf.gd").RADIUS + 1.0], [main.HAIN_POS, main.HAIN_HALF * 1.45 + 7.0], [main.halle.POS, 32.0]]
		for m in [main.finale, main.tiere, main.freunde, main.geschichten, main.minen2, main.feste, main.waechter, main.wz2, main.totems]:
			_bauten.append_array(m.clear_spots())
	if main._dist_c(p) < main.ZR[0] + 20.0:  # Abstand zum Camp, das noch wächst
		return false
	for b in _bauten:
		if main._flat(p).distance_to(main._flat(b[0])) < float(b[1]) + r + 1.0:
			return false
	return main.zone_at(p) == z and main.zonen.frei(p, r, false, z, Vector2i(999999, 0)) and not main.draussen.frei_halten(p)


## Luft bis zum nächsten Stamm, auch wenn er gerade gefällt ist (über SICHT_MAX ist es egal, wie viel). Er wächst nach, und bei allen
## muss derselbe Ort herauskommen
func _stamm(p: Vector3) -> float:
	var luft := SICHT_MAX
	var weit: float = SICHT_MAX + main.zonen.BAUM_MAX_R
	var q := Vector2(p.x, p.z)
	for kx in range(floori((p.x - weit) / main.CHUNK), floori((p.x + weit) / main.CHUNK) + 1):
		for kz in range(floori((p.z - weit) / main.CHUNK), floori((p.z + weit) / main.CHUNK) + 1):
			for i in main.chunk_trees.get(Vector2i(kx, kz), PackedInt32Array()):
				var d: float = main.t_pos[i].distance_squared_to(q)
				if d < weit * weit:
					luft = minf(luft, sqrt(d) - main.tree_r(i))
	return luft


## So viel Platz ist zwischen Weg und Figur bis zum nächsten Stamm. Unter SICHT_MIN reicht es nirgends, dann ist schon Schluss
func _sicht(pt: Vector3, hin: Vector3, stellen: Array) -> float:
	var luft := SICHT_MAX
	for t in stellen:
		luft = minf(luft, _stamm(pt + hin * t))
		if luft < SICHT_MIN:
			break
	return luft


const SICHT_MAX := 1.1
const SICHT_MIN := 0.15


func ort(z: int) -> Dictionary:
	if _orte.has(z):
		return _orte[z]
	var o := {"p": main._polar(z, z * 0.7, 0.6), "ry": 0.0, "d": [], "z": Vector3.ZERO}
	var da := false
	var luft := {}  # Update 196: jeder Platz wird für bis zu sechs Sichtweiten gefragt, die Suche hielt das Bild bis zu 3 Sekunden an
	var geht := {}
	for sicht in [SICHT_MAX, 0.5, SICHT_MIN, 0.0] if z > 2 else [SICHT_MAX, 0.75, 0.5, 0.3, SICHT_MIN, 0.0]:  # vv-mitte: zuerst Plätze, an denen kein Baum zwischen Weg und Figur steht und auch keiner dicht daneben
		for f in [0.6, 0.5, 0.7, 0.4, 0.78, 0.32] + ([0.55, 0.65, 0.45, 0.35, 0.74, 0.28, 0.82, 0.24, 0.86, 0.2] if sicht > 0.0 else []):
			for dk in main.TRAILS:
				if da:
					break
				var k: int = (z * 3 + dk) % main.TRAILS
				var q: float = lerpf(main.ZR[z - 1], main.ZR[z], f)
				var a: float = main.trail_angle(k, q)
				a = main.trail_angle(k, main._eucl_c(main._at_q(a, q)))
				var pt: Vector3 = main._at_q(a, q)
				var quer := Vector3(-sin(a), 0, cos(a))
				for ab in [5.0, -5.0, 6.5, -6.5] + ([4.2, -4.2, 3.5, -3.5] if sicht > 0.0 else []):
					var p: Vector3 = pt + quer * ab
					if da:
						break
					if sicht > 0.0:
						if not luft.has(p):
							luft[p] = _sicht(pt, quer * ab, [0.8, 0.55, 0.3] if z > 2 else [0.88, 0.76, 0.64, 0.52, 0.4, 0.28])
						if luft[p] < sicht:
							continue
					var r := 2.4 if sicht > 1.0 else 0.9 if sicht < 1.0 and z <= 2 else 1.3
					if not geht.has([p, r]):
						geht[[p, r]] = _frei(p, r, z)
					if geht[[p, r]]:
						da = true
						o.p = p
						o.ry = atan2(quer.x * signf(ab), quer.z * signf(ab))  # Blick zum Pfad
	var rng := RandomNumberGenerator.new()
	rng.seed = z * 77 + 5
	for v in 400:
		if o.d.size() >= 5:
			break
		var w := rng.randf() * TAU
		var p2: Vector3 = o.p + Vector3(cos(w), 0, sin(w)) * rng.randf_range(11.0, 28.0 + v * 0.06)
		if _frei(p2, 0.6, z) and o.d.all(func(x): return p2.distance_to(x) > 7.0):
			o.d.append(p2)
	for v in 200:
		var w2 := rng.randf() * TAU
		var p3: Vector3 = o.p + Vector3(cos(w2), 0, sin(w2)) * rng.randf_range(50.0, 70.0)
		if _frei(p3, 0.6, z):
			o.z = p3
			break
	if o.z == Vector3.ZERO:
		o.z = o.d.back() if not o.d.is_empty() else o.p + Vector3(20, 0, 0)
	_orte[z] = o
	return o


## Blumen und Gras lassen den Platz der Figur frei
func frei_halten(p: Vector3) -> bool:
	var z: int = main.zone_at(p)
	return z < LEUTE.size() and main._flat(p).distance_to(ort(z).p) < 1.6


## Wo geht es weiter? Der Vogel fliegt voraus
func _zeig_naechstes(z: int) -> void:
	var o := ort(z)
	var best := Vector3.INF
	if _art(z) == "orte":
		for i in int(schritt(z)[1].n):
			if int(daten(z)[2]) & (1 << i) == 0 and i < o.d.size() and (best == Vector3.INF or main._flat(main.local_player.global_position).distance_to(o.d[i]) < main._flat(main.local_player.global_position).distance_to(best)):
				best = o.d[i]
	elif _art(z) == "rennen":
		best = o.z
	if best != Vector3.INF:
		fk.wegvogel.zeig(best)


# ---------------------------------------------------------------- Host

func _nah(s: int, p: Vector3, r: float) -> bool:
	var pl: Node3D = main._player(s)
	return pl != null and main._flat(pl.global_position).distance_to(main._flat(p)) < r


func _setzen(z: int, d: Array) -> void:
	var q: Dictionary = main.prog.get("zq", {})
	q[str(z)] = d
	main.prog["zq"] = q


## ein Schritt ist geschafft
func _weiter(s: int, z: int) -> void:
	_setzen(z, [int(daten(z)[0]) + 1, 0, 0])
	fk.erfahrung.geben(s, "hilfe")
	if fertig(z):
		var m: float = main.zone_value(int(main.unlocked_zone)) * GELD * main.lohn_mult()
		main.money += m
		main._give_alle({"harz": 2})
		main._send_team(0, "%s ist glücklich, dank %s! Geschichte von Zone %d geschafft: +%s Geld und 2 Harz für jeden." % [LEUTE[z].n, main._pname(s), z, main.fmt(m)])
	main.sync_prog.rpc(main.prog)
	schritt_fx.rpc(z)


@rpc("authority", "call_local", "reliable")
func schritt_fx(z: int) -> void:
	if headless or not gebaut.has(z):
		return
	var p: Vector3 = ort(z).p + Vector3(0, 2.0, 0)
	main.chips(p, Color(1, 0.85, 0.3), 18)
	main.play_sfx("klingel", p, -2.0, 1.2)
	_sagen(z, LEUTE[z].dank if fertig(z) else schritt(z)[2])


## Mit der Figur reden: Zeit, Sachen abgeben, Blatt zeigen, Rätsel, Lauf starten
@rpc("any_peer", "call_local", "reliable")
func req_reden(z: int, antwort: int) -> void:
	if not multiplayer.is_server() or z < 1 or z > mini(main.unlocked_zone, LEUTE.size() - 1) or fertig(z):
		return
	var s: int = main._sender()
	if not _nah(s, ort(z).p, 8.0):
		return
	var w: Dictionary = schritt(z)[1]
	match _art(z):
		"reden":
			if zeit_ok(w):
				_weiter(s, z)
		"bring":
			if main.hat(s, w.item) >= int(w.n):
				main.nimm(s, w.item, int(w.n))
				main._send_inv(s)
				_weiter(s, z)
		"blatt":
			if fk.natur.blaetter.hat_zone(main._pname(s), z):
				_weiter(s, z)
		"raetsel":
			if antwort == int(w.r):
				_weiter(s, z)
			elif antwort >= 0:
				main._tell(s, "%s: \"Hihi, nein. Rate noch mal!\"" % LEUTE[z].n)
		"rennen":
			laeufe[s] = [z, float(w.sek)]
			if s == 1:
				lauf_los(z, float(w.sek))
			else:
				lauf_los.rpc_id(s, z, float(w.sek))


func zeit_ok(w: Dictionary) -> bool:
	return main.is_night() if str(w.wann) == "nacht" else (main.day_time > 0.2 and main.day_time < 0.42)


@rpc("any_peer", "call_local", "reliable")
func req_ding(z: int, i: int) -> void:
	if not multiplayer.is_server() or z < 1 or z > mini(main.unlocked_zone, LEUTE.size() - 1) or _art(z) != "orte":
		return
	var s: int = main._sender()
	var n := int(schritt(z)[1].n)
	var d := daten(z)
	if i < 0 or i >= mini(n, ort(z).d.size()) or int(d[2]) & (1 << i) or not _nah(s, ort(z).d[i], 6.0):
		return
	_setzen(z, [int(d[0]), int(d[1]) + 1, int(d[2]) | (1 << i)])
	ding_fx.rpc(ort(z).d[i])
	if int(d[1]) + 1 >= mini(n, ort(z).d.size()):
		main._tell(s, "Alle erledigt! %s freut sich." % LEUTE[z].n)
		_weiter(s, z)
	else:
		main.sync_prog.rpc(main.prog)
		main._tell(s, "%s: %d von %d." % [schritt(z)[1].tun, int(d[1]) + 1, n])


@rpc("authority", "call_local", "reliable")
func ding_fx(p: Vector3) -> void:
	if not headless:
		main.chips(p + Vector3(0, 0.6, 0), Color(1, 0.9, 0.5), 12)
		main.play_sfx("stoff", p, 2.0, 1.2)


@rpc("authority", "reliable")
func lauf_los(z: int, sek: float) -> void:
	lauf_ende = Time.get_ticks_msec() + int(sek * 1000.0)
	fk.wegvogel.zeig(ort(z).z)
	main.notify_local("Los, zur roten Fahne! Folge dem bunten Vogel. Du hast %d Sekunden." % int(sek))


## Host: Baum gefällt (dicker Baum für jemanden?)
func on_fell(s: int, idx: int) -> void:
	var z: int = main.t_zone[idx]
	if z >= 1 and z < LEUTE.size() and _art(z) == "dick" and main.t_size[idx] == 2:
		_weiter(s, z)


## Host: Foto-Ereignisse aus fotos.gd ("foto_affe", "foto_selfie", ...)
func ereignis(s: int, art: String) -> void:
	var p: Node3D = main._player(s)
	if p == null or not art.begins_with("foto_"):
		return
	var z: int = main.zone_at(p.global_position)
	if z < LEUTE.size() and z <= main.unlocked_zone and _art(z) == "foto" and art.trim_prefix("foto_") in schritt(z)[1].motiv:
		_weiter(s, z)


func _host_tick(delta: float) -> void:
	for s in laeufe.keys():
		var z: int = laeufe[s][0]
		laeufe[s][1] = float(laeufe[s][1]) - delta
		if _art(z) != "rennen":
			laeufe.erase(s)
		elif _nah(s, ort(z).z, 3.0):
			laeufe.erase(s)
			main._tell(s, "Geschafft! %s jubelt." % LEUTE[z].n)
			_weiter(s, z)
		elif float(laeufe[s][1]) <= 0.0:
			laeufe.erase(s)
			main._tell(s, "Zeit um! Frag %s nach einem neuen Versuch." % LEUTE[z].n)
	for p in main.players_node.get_children():  # wer tanzt gerade bei der Figur?
		if float(p.emote_t) > 0.0:
			var z2: int = main.zone_at(p.global_position)
			if z2 < LEUTE.size() and z2 <= main.unlocked_zone and _art(z2) == "tanz" and str(p.emote_kind) == str(schritt(z2)[1].e) and _nah(int(p.peer_id), ort(z2).p, 10.0):
				_weiter(int(p.peer_id), z2)


# ---------------------------------------------------------------- Bauen und bewegen

func bauen() -> void:
	pass


func _process(delta: float) -> void:
	if not main.in_game or main.zonen == null or fk.natur == null or fk.natur.node == null:
		return
	if multiplayer.is_server():
		host_t += delta
		if host_t >= 0.4:
			_host_tick(host_t)
			host_t = 0.0
	if headless or main.local_player == null:
		return
	tick -= delta
	if tick <= 0.0:
		tick = 0.5
		_nahe_zonen()
	for z in gebaut:
		_bewegen(z, delta)
	var t := target(Vector3.ZERO)
	if not t.is_empty() and t[0] == "reden":
		fk.karte(ort(t[1]).p + Vector3(0, 2.7, 0), "pc_beet", "[b]%s[/b]\n%s" % [LEUTE[t[1]].n, "Geschichte geschafft" if fertig(t[1]) else "Schritt %d von %d" % [int(daten(t[1])[0]) + 1, LEUTE[t[1]].s.size()]])


func _nahe_zonen() -> void:
	var pp: Vector3 = main._flat(main.local_player.global_position)
	var hier: int = main.zone_at(pp)
	for z in range(maxi(1, hier - 1), mini(hier + 1, mini(main.unlocked_zone, LEUTE.size() - 1)) + 1):
		if not _orte.has(z):
			ort(z)
			return  # höchstens eine Suche je Tick
		if not gebaut.has(z) and pp.distance_to(ort(z).p) < SICHT:
			_figur(z)
	for z in gebaut.keys():
		if pp.distance_to(ort(z).p) > SICHT + 25.0 or z > main.unlocked_zone:
			gebaut[z].n.queue_free()
			gebaut.erase(z)
		else:
			_dinge(z)
	if hier != letzte_zone and main._dist_c(pp) < main.ZR[main.MAX_ZONE]:  # Mine und Inseln liegen weit draußen, zone_at sagt dort 25
		letzte_zone = hier
		if hier >= 1 and hier <= main.unlocked_zone and hier < LEUTE.size() and not fertig(hier) and not gezeigt.has(hier) and main._dist_c(pp) > main.ZR[0] and main.tutor and main.tutor.fertig():
			gezeigt[hier] = true
			fk.wegvogel.zeig(ort(hier).p)
			main.notify_local("%s wartet hier auf dich. Folge dem bunten Vogel!" % LEUTE[hier].n)


func _figur(z: int) -> void:
	var o := ort(z)
	var n := Node3D.new()
	n.name = "ZonenLeute%d" % z
	main.add_child(n)
	n.global_position = o.p
	var k := Node3D.new()
	k.rotation.y = o.ry
	n.add_child(k)
	fk.teil(k, "natur", "Zone%d" % z, Vector3.ZERO)
	var arm: MeshInstance3D = fk.teil(k, "natur", "Zone%dArm" % z, main.glb_pos("res://models/natur.glb", "Zone%dArm" % z))
	var lat := Node3D.new()
	lat.position = Vector3(1.1, 0, 0).rotated(Vector3.UP, o.ry)
	n.add_child(lat)
	fk.teil(lat, "natur", "Laternchen", Vector3.ZERO)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.75, 0.4)
	li.omni_range = 7.0
	li.position.y = 1.3
	lat.add_child(li)
	fk.kollision(n, [[Vector3(0.6, 1.6, 0.6), Vector3(0, 0.8, 0)]])
	gebaut[z] = {"n": n, "k": k, "arm": arm, "blase": fk.blase(n, 2.05), "ruf": 0.0, "gegruesst": false, "dinge": [], "sig": "", "laterne": lat, "licht": li}
	_dinge(z)


func _sagen(z: int, text: String) -> void:
	(gebaut[z].blase as Label3D).text = text
	gebaut[z].ruf = 6.0


## Sachen des Schritts hinstellen (nur bei Änderung)
func _dinge(z: int) -> void:
	var g: Dictionary = gebaut[z]
	(g.licht as OmniLight3D).light_energy = 1.6 if main.is_night() else 0.5
	var sig := str(daten(z))
	if sig == g.sig:
		return
	g.sig = sig
	(g.laterne as Node3D).visible = fertig(z)
	for d in g.dinge:
		d.queue_free()
	g.dinge = []
	var o := ort(z)
	for s in LEUTE[z].s.size():
		var st: Array = LEUTE[z].s[s]
		var jetzt: bool = int(daten(z)[0]) == s
		if st[0] == "orte":
			var gesetzt: bool = st[1].get("setzen", false)
			for i in mini(int(st[1].n), o.d.size()):
				var weg: bool = int(daten(z)[0]) > s or (jetzt and int(daten(z)[2]) & (1 << i) != 0)
				if (weg and gesetzt) or (jetzt and not weg):
					_ding(g, st[1].m if weg or not gesetzt else "Erdhaufen", o.d[i], i, not gesetzt)
		elif st[0] == "rennen" and jetzt:
			_ding(g, "Rennfahne", o.z, 0, false)


func _ding(g: Dictionary, mesh: String, p: Vector3, i: int, lebt: bool) -> void:
	var mi: MeshInstance3D = fk.teil(g.n, "natur", mesh, p - (g.n as Node3D).global_position, i * 1.3)
	mi.visibility_range_end = 80.0
	mi.set_meta("lebt", lebt)
	g.dinge.append(mi)


func _bewegen(z: int, delta: float) -> void:
	var g: Dictionary = gebaut[z]
	var pp: Vector3 = main._flat(main.local_player.global_position)
	var d: Vector3 = pp - ort(z).p
	var k: Node3D = g.k
	k.visible = not fk.campbesuch.bilder.has(z)  # ist gerade im Camp zu Besuch
	if d.length() > 45.0:
		return
	var t := Time.get_ticks_msec() * 0.001
	var nah := d.length() < 11.0
	k.rotation.y = lerp_angle(k.rotation.y, atan2(-d.x, -d.z) if nah else float(ort(z).ry), minf(1.0, delta * 4.0))
	k.scale.y = 1.0 + sin(t * 2.0 + z) * 0.012
	var winkt: bool = nah and (float(g.ruf) > 3.0 or not fertig(z)) and d.length() > 3.0
	(g.arm as Node3D).rotation.z = lerpf((g.arm as Node3D).rotation.z, 2.5 + sin(t * 8.0) * 0.35 if winkt else 0.06 + sin(t * 1.5) * 0.05, minf(1.0, delta * 8.0))
	if nah and not g.gegruesst:
		g.gegruesst = true
		if fertig(z):
			besuche[z] = int(besuche.get(z, absi(main.funktionen.camp_tag().hash()))) + 1  # neuer Tag, anderer Anfang
		_sagen(z, danach(z) if fertig(z) else LEUTE[z].g)
	elif d.length() > 30.0:
		g.gegruesst = false
	g.ruf = maxf(0.0, float(g.ruf) - delta)
	(g.blase as Label3D).visible = float(g.ruf) > 0.0 and main.overlay_kind == ""
	for mi in g.dinge:
		if mi.get_meta("lebt"):  # Sachen zum Finden wackeln leise, damit man sie sieht
			mi.rotation.z = sin(t * 3.0 + mi.position.x) * 0.06
	if lauf_ende > 0 and Time.get_ticks_msec() > lauf_ende:
		lauf_ende = 0


# ---------------------------------------------------------------- Ziel und Fenster

func target(_pos: Vector3) -> Array:
	for z in gebaut:
		var o := ort(z)
		if fk.schaut(o.p + Vector3(0, 1.0, 0), 4.0, 0.8):
			return ["reden", z]
		if _art(z) == "orte":
			for i in mini(int(schritt(z)[1].n), o.d.size()):
				if int(daten(z)[2]) & (1 << i) == 0 and fk.schaut(o.d[i] + Vector3(0, 0.3, 0), 3.4, 0.72):
					return ["ding", z, i]
	return []


func prompt(t: Array) -> String:
	return "[E] Mit %s reden" % LEUTE[t[1]].n if t[0] == "reden" else "[E] " + str(schritt(t[1])[1].tun)


func use(t: Array) -> void:
	if t[0] == "ding":
		req_ding.rpc_id(1, t[1], t[2])
		return
	fenster_z = t[1]
	fk.natur.blick(ort(fenster_z).p)
	main.open_overlay("zonenquest")


func _aufgabe(z: int, i: int) -> String:
	var w: Dictionary = LEUTE[z].s[i][1]
	match str(LEUTE[z].s[i][0]):
		"reden":
			return "Bei Nacht wiederkommen" if w.wann == "nacht" else "Bei Sonnenaufgang wiederkommen"
		"orte":
			return "%s (%d)" % [w.tun, int(w.n)]
		"foto":
			return "Ein Foto in dieser Zone machen: " + ", ".join(w.motiv.map(func(m): return str(fk.fotos.MOTIV_NAME.get(m, m))))
		"bring":
			return "%d × %s bringen" % [int(w.n), main.sache(w.item, int(w.n))]
		"blatt":
			return "Ein %s-Blatt im Album haben" % main.ZONES[z].wood
		"dick":
			return "Einen dicken %s fällen" % main.ZONES[z].wood
		"rennen":
			return "In %d Sekunden zur Fahne laufen" % int(w.sek)
		"raetsel":
			return "Eine Frage beantworten"
	return "Eine Geste vormachen"


func fenster(o: Control) -> void:
	var g: Node = main.guistil
	var z := fenster_z
	if z < 1 or z >= LEUTE.size():
		return
	main.overlay_title.text = str(LEUTE[z].n).to_upper()
	var c: VBoxContainer = g.blatt(o, "card_max")
	g.absatz(c, "\"%s\"" % (danach(z) if fertig(z) else schritt(z)[2]), 20)
	if not fertig(z):
		_tun(c, z)
	g.leiste(o, "Aufgaben in Zone %d" % z)
	c = g.blatt(o)
	for i in LEUTE[z].s.size():
		var nr := int(daten(z)[0])
		var zl: Label = g._label(c, ("✓ " if i < nr else "%d. " % (i + 1)) + (_aufgabe(z, i) if i <= nr else "???"), 19, main.guistil.INK if i == nr else (main.guistil.GRUEN if i < nr else Color(0.5, 0.42, 0.32)), i == nr)
		zl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		zl.custom_minimum_size.x = 520
	g.kachel(o, "item_glaterne" if fertig(z) else "item_harz", main.guistil.GOLD, "Geschafft!" if fertig(z) else "Belohnung am Ende", "Die Laterne hier brennt jetzt für immer." if fertig(z) else "Geld und 2 Harz", [])


## Was kann man jetzt drücken?
func _tun(c: Control, z: int) -> void:
	var w: Dictionary = schritt(z)[1]
	var hin := func(t: String):
		var l: Label = main._lbl(c, 19, Color(0.45, 0.25, 0.1))
		l.text = t
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 520
	match _art(z):
		"reden":
			var ok := zeit_ok(w)
			main._btn(c, "Da bin ich!" if ok else ("Es ist noch hell" if w.wann == "nacht" else "Erst bei Sonnenaufgang"), ok, func(): req_reden.rpc_id(1, z, -1))
		"orte":
			_zeig_naechstes(z)
			hin.call("Erledigt: %d von %d.  Draußen zeigt dir ein bunter Vogel das nächste." % [int(daten(z)[1]), int(w.n)])
		"rennen":
			hin.call("Ein bunter Vogel fliegt voraus bis zur roten Fahne.")
			main._btn(c, "Auf die Plätze, los!", true, func():
				req_reden.rpc_id(1, z, -1)
				main.open_overlay(""))
		"bring":
			var da: int = int(main.my_inv.get(w.item, 0)) + int(main.prog.get("regal", {}).get(w.item, 0))
			hin.call("Du hast %d von %d %s (%s)." % [mini(da, int(w.n)), int(w.n), main.sache(w.item, int(w.n)), WOHER.get(w.item, "aus dem Wald")])
			main._btn(c, "Abgeben", da >= int(w.n), func(): req_reden.rpc_id(1, z, -1))
		"blatt":
			var hat: bool = fk.natur.blaetter.hat_zone(main.local_player.player_name, z)
			hin.call("Das Blatt klebt schon in deinem Album." if hat else "Fäll hier Bäume, bis ein Blatt herunter segelt.")
			main._btn(c, "Blatt zeigen", hat, func(): req_reden.rpc_id(1, z, -1))
		"raetsel":
			hin.call(str(w.f))
			for i in w.a.size():
				main._btn(c, str(w.a[i]), true, func(): req_reden.rpc_id(1, z, i))
		"foto":
			hin.call(_aufgabe(z, int(daten(z)[0])))
		"dick":
			hin.call("Dicke Bäume heißen auch so, wenn du sie anschaust.")
		"tanz":
			hin.call("Bleib dabei hier in der Nähe stehen.")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for z in range(1, LEUTE.size()):  # Update 198: nach der Geschichte fünf verschiedene Sätze
		var gehoert := {}
		for i in 5:
			besuche[z] = i
			gehoert[danach(z)] = true
		besuche.erase(z)
		if gehoert.size() != 5:
			f.append("zonenleute %d sagt nur %d Sätze" % [z, gehoert.size()])
	var alt = main.prog.get("zq", null)
	var geld: float = main.money
	var uz: int = main.unlocked_zone
	var inv_alt: Dictionary = main.inv.get(1, {}).duplicate()
	var bl = main.prog.get("blatt", null)
	var tag: float = main.day_time
	var pl: Node3D = main._player(1)
	var pos0: Vector3 = pl.global_position
	main.unlocked_zone = main.MAX_ZONE
	main.prog["zq"] = {}
	main.prog["blatt"] = {main._pname(1): {}}
	main.inv[1] = {}
	var ms := Time.get_ticks_msec()
	for z in range(1, LEUTE.size()):
		var o := ort(z)
		if o.d.size() < 5 or main.zone_at(o.p) != z or main._tree_near(o.p, 0.4) or main._on_trail(o.p, 1.5):
			f.append("zq%d platz %s dinge %d" % [z, str(o.p), o.d.size()])
	print("ZONENLEUTE Platzsuche %.0f ms je Zone" % (float(Time.get_ticks_msec() - ms) / (LEUTE.size() - 1)))
	for z in range(1, LEUTE.size()):  # jede Geschichte einmal ganz durchspielen
		if LEUTE[z].s.size() < 3 or LEUTE[z].s.size() > 4:
			f.append("zq%d schritte" % z)
		for i in LEUTE[z].s.size():
			var st := schritt(z)
			var w: Dictionary = st[1]
			pl.global_position = ort(z).p
			match str(st[0]):
				"reden":
					main.day_time = 0.6
					req_reden(z, -1)
					if int(daten(z)[0]) != i:
						f.append("zq%d zu früh" % z)
					main.day_time = 0.95 if w.wann == "nacht" else 0.3
					req_reden(z, -1)
				"orte":
					for k in int(w.n):
						pl.global_position = ort(z).d[k]
						req_ding(z, k)
						req_ding(z, k)
				"foto":
					ereignis(1, "foto_" + str(w.motiv[0]))
				"bring":
					main.inv[1] = {}
					req_reden(z, -1)
					if int(daten(z)[0]) != i or not main.ITEMS.has(w.item):
						f.append("zq%d geschenkt" % z)
					main.inv[1] = {w.item: int(w.n)}
					req_reden(z, -1)
				"blatt":
					main.prog["blatt"][main._pname(1)] = {str(z): 1}
					req_reden(z, -1)
				"dick":
					for t in main.t_pos.size():
						if main.t_zone[t] == z and main.t_size[t] == 2:
							on_fell(1, t)
							break
				"raetsel":
					req_reden(z, (int(w.r) + 1) % 3)
					if int(daten(z)[0]) != i:
						f.append("zq%d falsch geraten" % z)
					req_reden(z, int(w.r))
				"rennen":
					req_reden(z, -1)
					pl.global_position = ort(z).z
					_host_tick(0.1)
				"tanz":
					var gibt := false
					for e in main.EMOTES:
						gibt = gibt or e[1] == w.e
					if not gibt:
						f.append("zq%d geste %s" % [z, w.e])
					pl.emote_kind = w.e
					pl.emote_t = 1.0
					_host_tick(0.1)
					pl.emote_t = 0.0
			if int(daten(z)[0]) != i + 1:
				f.append("zq%d hängt bei %d %s" % [z, i, st[0]])
				break
	pl.global_position = pos0
	main.day_time = tag
	main.unlocked_zone = uz
	main.money = geld
	main.inv[1] = inv_alt
	laeufe.clear()
	for e in [["zq", alt], ["blatt", bl]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var ma = main
	for z in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 19, 22]:
		ma.shot_posen.append(["leute%d" % z, func():
			ma.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0}}  # sonst läuft ein Kapitel-Film ins Bild
			ma.open_overlay("")
			ma.unlocked_zone = 25
			ma.day_time = 0.45
			var o := ort(z)
			var v := Vector3(-sin(o.ry), 0, -cos(o.ry))
			ma._pose(o.p + v * 4.2 + Vector3(0, 0.2, 0), o.p, -0.12)
			ma.build_all_near(o.p)
			await get_tree().create_timer(3.0).timeout])
	ma.shot_posen.append(["leute_ding", func():
		var o := ort(5)
		ma.prog["zq"] = {"5": [1, 0, 0]}
		var p: Vector3 = o.d[0]
		ma._pose(p + (o.p - p).normalized() * 3.5 + Vector3(0, 0.3, 0), p, -0.3)
		ma.build_all_near(p)
		await get_tree().create_timer(3.0).timeout])
	ma.shot_posen.append(["leute_fenster", func():
		var o := ort(5)
		var v := Vector3(-sin(o.ry), 0, -cos(o.ry))
		ma._pose(o.p + v * 4.0 + Vector3(0, 0.2, 0), o.p, -0.12)
		await get_tree().create_timer(2.0).timeout
		use(["reden", 5])
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["leute_zu", func(): ma.open_overlay("")])
	ma.shot_posen.append(["leute_reihe", func():  # alle 25 nebeneinander (nur Kontrollbild)
		var r := Node3D.new()
		ma.add_child(r)
		r.global_position = ma._flat(ma.local_player.global_position) + Vector3(0, 40, 0)
		for z in range(1, LEUTE.size()):
			var p := Vector3(((z - 1) % 13 - 6) * 1.0, -1.9 * ((z - 1) / 13), 0)
			fk.teil(r, "natur", "Zone%d" % z, p)
			fk.teil(r, "natur", "Zone%dArm" % z, p + ma.glb_pos("res://models/natur.glb", "Zone%dArm" % z))
		ma._pose(r.global_position + Vector3(0, -1.7, -9.5), r.global_position, 0.0)
		ma.local_player.set_physics_process(false)])
