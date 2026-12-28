extends "res://spassort.gd"
## Update 169 Zwei Teams, ein Tag: Blau gegen Rot. Wer hat am Abend den schöneren Holzstapel?
## - [E] an der Tafel zwischen den Gestellen startet den Tag (bis zum Nachmittag). Alle werden verteilt; allein ziehen die Affen für Rot los.
## - Jeder gefällte Baum legt einen Stamm auf den Stapel vom eigenen Team. Das Holz im Rucksack bleibt, wie es ist.
## - Schön heißt: viele Stämme, viele Holzarten, gerade gestapelt, geschmückt. [E] am eigenen Stapel klopft ihn gerade oder steckt Blumen an.
## - Am Abend geht Preisrichter Hubert von Stapel zu Stapel und hebt die Fahne der Sieger.
## Der Host zählt. Daten: main.prog.teamtag {an, team {Name: 0 blau, 1 rot}, z [[Zonen], [Zonen]], n [Zahl, Zahl], schief [..], deko [..], siege [blau, rot]}

const PLATZ := AABB(Vector3(-5.5, 0, -2.0), Vector3(11.0, 3.4, 4.0))
const RINGE := [58.0]
const VON := 0.22                       # Tageszeit: ab hier darf man anfangen ...
const BIS := 0.60
const ABEND := 0.72                     # ... und dann wird geschaut
const ZEIG := 38                        # so viele Stämme liegen im Gestell
const REIHE_N := 8
const X := [-3.45, 3.45]
const DEKO_MAX := 4
const DEKO_AB := 6                      # je sechs Stämme ein Schmuck
const TEAM := ["Blau", "Rot"]
const FARBE := [Color(0.42, 0.62, 1.0), Color(1.0, 0.45, 0.38)]
const SCHAU_S := 13.0

var staemme := [[], []]
var schmuck := [[], []]
var tafel: Label3D
var gezeigt := [-1, -1]
var gezeigt_s := [0.0, 0.0]
var traeger := [{}, {}]                 # wer gerade einen Stamm bringt
var bringt := [0.0, 0.0]
var richter: Dictionary = {}
var schau_t := -1.0                     # >= 0: der Preisrichter ist da
var schau_e: Array = []                 # [Punkte blau, Punkte rot, Sieger]
# Host
var vorrat := [0.0, 0.0]                # angesparte Stämme der Helfer
var ruhe := 0.0


func _init() -> void:
	_init_ort(2)


func daten() -> Dictionary:
	return main.prog.get("teamtag", {})


func laeuft() -> bool:
	return bool(daten().get("an", false))


func mein_team() -> int:
	return int(daten().get("team", {}).get(fk.ich(), -1)) if laeuft() else -1


## Schönheit: zwei je Stamm (bis 40), sechs je Holzart, fünf je Schmuck, minus krumme Stämme
static func punkte(z: Array, n: int, schief: int, deko: int) -> int:
	var arten := {}
	for a in z:
		arten[int(a)] = true
	return maxi(0, mini(n, 40) * 2 + maxi(0, n - 40) / 2 + arten.size() * 6 + deko * 5 - schief)


func punkte_team(i: int) -> int:
	var d := daten()
	return punkte(d.z[i], int(d.n[i]), int(d.schief[i]), int(d.deko[i]))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_start() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or laeuft() or schau_t >= 0.0 or not spieler_nah(s, 11.0):
		return
	if main.day_time < VON or main.day_time > BIS:
		main._tell(s, "Dafür ist es heute zu spät. Morgen früh geht es wieder.")
		return
	var team := {}
	var i := 0
	for p in main.players_node.get_children():
		team[main._pname(int(p.peer_id))] = i % 2
		i += 1
	main.prog["teamtag"] = {"an": true, "team": team, "z": [[], []], "n": [0, 0], "schief": [0, 0], "deko": [0, 0], "siege": daten().get("siege", [0, 0])}
	vorrat = [0.0, 0.0]
	main._send_team(0, "Heute gilt es: %s Jeder Baum legt einen Stamm auf euren Stapel." % ("Du bist Team Blau, die Affen sind Team Rot!" if team.size() == 1 else "Blau gegen Rot!"))


@rpc("any_peer", "call_local", "reliable")
func req_team(i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not laeuft() or not i in [0, 1] or not spieler_nah(s, 11.0):
		return
	var d := daten().duplicate(true)
	d.team[main._pname(s)] = i
	main.prog["teamtag"] = d
	main._send_team(0, "%s ist jetzt im Team %s." % [main._pname(s), TEAM[i]])


## Ein Baum ist gefallen (funktionen.on_fell)
func baum(s: int, z: int) -> void:
	if not laeuft():
		return
	var t := int(daten().team.get(main._pname(s), -1))
	if t < 0:  # später dazugekommen: ins kleinere Team
		var blau: int = daten().team.values().count(0)
		t = 0 if blau * 2 <= daten().team.size() else 1
		daten().team[main._pname(s)] = t
	_dazu(t, z)
	if not daten().team.values().has(1 - t):  # kein Mensch im anderen Team: die Affen lassen sich nicht lumpen
		vorrat[1 - t] = minf(6.0, float(vorrat[1 - t]) + 0.78)


func _dazu(t: int, z: int) -> void:
	var d := daten()
	d.n[t] = int(d.n[t]) + 1
	d.schief[t] = mini(20, int(d.schief[t]) + 1)
	var l: Array = d.z[t]
	if l.size() < ZEIG:
		l.append(z)
	elif not z in l:  # eine neue Holzart kommt immer noch drauf
		l[int(d.n[t]) % ZEIG] = z
	main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_pflegen() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and laeuft() and spieler_nah(s, 11.0):
		_pflegen(int(daten().team.get(main._pname(s), -1)))


func _pflegen(t: int) -> bool:
	if t < 0:
		return false
	var d := daten()
	if int(d.schief[t]) > 0:
		d.schief[t] = 0
		main.sync_prog.rpc(main.prog)
		klopf_fx.rpc(t)
		return true
	if int(d.deko[t]) < DEKO_MAX and int(d.n[t]) >= (int(d.deko[t]) + 1) * DEKO_AB:
		d.deko[t] = int(d.deko[t]) + 1
		main.sync_prog.rpc(main.prog)
		return true
	return false


func _host(delta: float) -> void:
	ruhe -= delta
	if not laeuft() or ruhe > 0.0:
		return
	ruhe = 2.0
	var d := daten()
	for t in 2:
		if not d.team.values().has(t):  # Team ohne Menschen: gemütlich weiterstapeln, ab und zu aufräumen
			vorrat[t] = float(vorrat[t]) + 0.045
			if float(vorrat[t]) >= 1.0:
				vorrat[t] = float(vorrat[t]) - 1.0
				_dazu(t, clampi(main.unlocked_zone - [0, 1, 0, 2, 3][randi() % 5], 1, main.MAX_ZONE))
			elif randf() < 0.05:
				_pflegen(t)
	if main.day_time >= ABEND or main.day_time < VON - 0.02:
		_abend()


func _abend() -> void:
	var d := daten().duplicate(true)
	var p := [punkte_team(0), punkte_team(1)]
	var w := 2 if p[0] == p[1] else (0 if p[0] > p[1] else 1)
	d["an"] = false
	if w < 2:
		var si: Array = d.get("siege", [0, 0])
		si[w] = int(si[w]) + 1
		d["siege"] = si
	main.prog["teamtag"] = d
	var txt := "Beide Holzstapel sind gleich schön! %d Punkte." % p[0] if w == 2 else "Team %s hat den schöneren Holzstapel: %d zu %d Punkte." % [TEAM[w], maxi(p[0], p[1]), mini(p[0], p[1])]
	for pl in main.players_node.get_children():
		var id := int(pl.peer_id)
		var t := int(d.team.get(main._pname(id), -1))
		if t < 0 or int(d.n[t]) < 3:
			continue
		var g: float = fk.preis(6.0 if t == w or w == 2 else 3.0)
		main.money += g
		main._give(id, "melone", 2 if t == w else 1)
		main._tell(id, "Hubert drückt dir %s in die Hand." % main.fmt(g))
	main._send_team(0, "Preisrichter Hubert hat geschaut. " + txt)
	richter_fx.rpc(p[0], p[1], w)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func richter_fx(a: int, b: int, w: int) -> void:
	schau_t = 0.0
	schau_e = [a, b, w]
	if not headless and node:
		main.play_sfx("glocke", node.global_position + Vector3(0, 2, 0), 0.0)


@rpc("authority", "call_local", "reliable")
func klopf_fx(t: int) -> void:
	if headless or node == null or not node.visible:
		return
	var m := wo(Vector3(X[t], 1.0, 0))
	for k in 3:
		get_tree().create_timer(k * 0.16).timeout.connect(func(): main.play_sfx("holzblock", m, 0.0, 0.7 + k * 0.12))
	main.chips(m, Color(0.85, 0.68, 0.42), 10)


# ---------------------------------------------------------------- Bauen und Bild

func bauen() -> void:
	node = Node3D.new()
	node.name = "TeamTag"
	main.add_child(node)
	fk.teil(node, GLB, "StapelBlau", Vector3(X[0], 0, 0))
	fk.teil(node, GLB, "StapelRot", Vector3(X[1], 0, 0))
	var t: Node3D = fk.teil(node, GLB, "SpassTafel", Vector3(0, 0, 0.9))
	tafel = fk.schild(t, "", Vector3(0, 1.65, -0.06), 40, Color(1, 0.95, 0.82))
	tafel.line_spacing = -2.0
	fk.kollision(node, [[Vector3(3.0, 1.6, 1.1), Vector3(X[0], 0.8, 0)], [Vector3(3.0, 1.6, 1.1), Vector3(X[1], 0.8, 0)], [Vector3(2.6, 2.4, 0.25), Vector3(0, 1.2, 0.9)]])
	fk.verstecken(self)


## Platz eines Stamms im Gestell: Reihen auf Lücke. quer = wie krumm er liegt
static func stamm_ort(i: int, quer: float) -> Transform3D:
	var r := 0
	var k := i
	while k >= REIHE_N - r % 2:
		k -= REIHE_N - r % 2
		r += 1
	var w := sin(i * 12.9898) * quer
	return Transform3D(Basis(Vector3.UP, w * 0.35) * Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3.ONE * 0.62), Vector3((k - (REIHE_N - 1 - r % 2) * 0.5) * 0.325, 0.28 + r * 0.275, w * 0.16))


func _process(delta: float) -> void:
	if not ort_da():
		return
	if multiplayer.is_server():
		_host(delta)
	if schau_t >= 0.0:
		schau_t += delta
		if schau_t > SCHAU_S:
			schau_t = -1.0
			if not richter.is_empty():
				weg([richter])
				richter = {}
	if headless or not fk.nah(node, 45.0):
		return
	var d := daten()
	for t in 2:
		_stapel(t, d, delta)
	_tafel_text(d)
	if schau_t >= 0.0 and not schau_e.is_empty():
		_richter(delta)


func _stapel(t: int, d: Dictionary, delta: float) -> void:
	var z: Array = d.get("z", [[], []])[t]
	var schief: float = clampf(int(d.get("schief", [0, 0])[t]) / 10.0, 0.0, 1.0)
	if z.size() < staemme[t].size():
		for m in staemme[t]:
			m.queue_free()
		staemme[t].clear()
		gezeigt[t] = -1
	while staemme[t].size() < z.size():
		var i: int = staemme[t].size()
		var m := MeshInstance3D.new()
		m.mesh = main.log_mesh
		m.material_override = main.log_mat_z(int(z[i]))
		m.set_meta("eigen", true)
		m.visibility_range_end = 60.0
		node.add_child(m)
		var x := stamm_ort(i, 1.0)
		m.transform = x.translated(Vector3(X[t], 0, 0))
		staemme[t].append(m)
		if gezeigt[t] >= 0:  # während man zuschaut: jemand bringt ihn
			_bringt(t, m)
		gezeigt_s[t] = -1.0
	if gezeigt[t] != z.hash():
		gezeigt[t] = z.hash()
		for i in staemme[t].size():
			staemme[t][i].material_override = main.log_mat_z(int(z[i]))
	if absf(float(gezeigt_s[t]) - schief) > 0.001:  # krumm oder frisch gerade geklopft
		gezeigt_s[t] = schief
		for i in staemme[t].size():
			var x := stamm_ort(i, schief).translated(Vector3(X[t], 0, 0))
			if not staemme[t][i].has_meta("fliegt"):
				staemme[t][i].create_tween().tween_property(staemme[t][i], "transform", x, 0.25).set_delay(i * 0.012).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var nd: int = int(d.get("deko", [0, 0])[t])
	if schmuck[t].size() > nd:
		for m in schmuck[t]:
			m.queue_free()
		schmuck[t].clear()
	while schmuck[t].size() < nd:
		schmuck[t].append(_schmuck(t, schmuck[t].size()))
	var f: Dictionary = traeger[t]
	if not f.is_empty():
		bringt[t] = float(bringt[t]) + delta
		var u := float(bringt[t]) / 1.6
		var hier := Vector3(X[t] + 0.2, 0, -1.35)
		var fern := Vector3(X[t] + signf(X[t]) * 1.9, 0, -1.7)
		(f.n as Node3D).position = fern.lerp(hier, clampf(u, 0.0, 1.0)) if u < 1.6 else hier.lerp(fern, clampf(u - 1.6, 0.0, 1.0))
		var raus := -PI / 2 if t == 1 else PI / 2  # schaut dahin, wo er läuft
		f.n.rotation.y = -raus if u < 0.9 else (PI if u < 1.6 else raus)
		if f.has("bein_l"):
			f.bein_l.rotation.x = sin(u * 14.0) * 0.7 if u < 1.0 or u > 1.6 else 0.0
			f.bein_r.rotation.x = -f.bein_l.rotation.x
		f.k.position.y = absf(sin(u * 14.0)) * 0.09
		f.arm_l.rotation.x = 2.7 if u < 1.0 else 0.5
		f.arm_r.rotation.x = f.arm_l.rotation.x
		if u > 2.6:
			f.n.queue_free()
			traeger[t] = {}


## Helfer trägt den Stamm heran und wirft ihn auf den Stapel (Affen für Rot, Holzfäller für Blau)
func _bringt(t: int, m: MeshInstance3D) -> void:
	var ziel := m.position
	m.set_meta("fliegt", true)
	if traeger[t].is_empty():
		traeger[t] = FIG.bauen(main, node, "affe" if t == 1 else "holz", Vector3(X[t] * 1.5, 0, -1.7), PI, 4, "Hut_saeger" if t == 1 else "")
		traeger[t].n.set_meta("darf_rein", true)
		bringt[t] = 0.0
	m.position = Vector3(X[t] + 0.2, 2.1, -1.35)
	var tw := m.create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(m, "position", Vector3(ziel.x, ziel.y + 0.9, ziel.z), 0.25)
	tw.tween_property(m, "position", ziel, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		m.remove_meta("fliegt")
		gezeigt_s[t] = -1.0
		main.play_sfx("holzblock", m.global_position, -4.0, 0.6)
		main.chips(m.global_position, Color(0.8, 0.62, 0.38), 5))


func _schmuck(t: int, k: int) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(X[t] + [-1.05, 1.05, -0.35, 0.4][k], [0.62, 0.72, 1.0, 0.45][k], -0.56)
	node.add_child(n)
	n.set_meta("darf_rein", true)
	var f: Color = [Color(1.0, 0.8, 0.25), Color(1.0, 0.6, 0.75), Color(0.98, 0.98, 0.92), Color(0.75, 0.55, 0.95)][k]
	for b in 6:  # große Blume mit Blättern
		var a := b * TAU / 6.0
		fk.kiste(n, Vector3(0.15, 0.1, 0.03), Vector3(cos(a), sin(a), 0) * 0.13, f, Vector3(0, 0, a))
	fk.rolle(n, 0.075, 0.07, Vector3(0, 0, -0.01), Color(0.55, 0.32, 0.14), 8, Vector3(PI / 2, 0, 0))
	for s in [-1.0, 1.0]:
		fk.kiste(n, Vector3(0.2, 0.08, 0.02), Vector3(s * 0.17, -0.18, 0.02), Color(0.36, 0.6, 0.26), Vector3(0, 0, s * -0.5))
	n.scale = Vector3.ONE * 0.05
	n.create_tween().tween_property(n, "scale", Vector3.ONE * 1.15, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.play_sfx("pop", n.global_position, -2.0, 1.3)
	return n


func _tafel_text(d: Dictionary) -> void:
	var t := ""
	if laeuft():
		t = tr("BLAU GEGEN ROT") + "\n%s %d : %d %s\n" % [tr("Blau"), punkte_team(0), punkte_team(1), tr("Rot")] + tr("Am Abend wird geschaut.")
	else:
		var s: Array = d.get("siege", [0, 0])
		t = tr("BLAU GEGEN ROT") + "\n" + tr("Wer stapelt schöner?") + ("\n" + tr("Siege: Blau %d, Rot %d" % [int(s[0]), int(s[1])]) if int(s[0]) + int(s[1]) > 0 else "")
	if tafel.text != t:
		tafel.text = t


## Hubert: erst zu Blau, dann zu Rot, dann in die Mitte. Die Fahne der Sieger geht hoch
func _richter(delta: float) -> void:
	if richter.is_empty():
		richter = FIG.bauen(main, node, "holz", Vector3(0, 0, -2.6), PI, 9, "Hut_spaeher")
		richter.n.set_meta("darf_rein", true)
	var s := schau_t
	var ziel := Vector3(X[0], 0, -1.6) if s < 3.4 else (Vector3(X[1], 0, -1.6) if s < 7.4 else Vector3(0, 0, -0.9))
	var n: Node3D = richter.n
	var w: Vector3 = ziel - n.position
	if w.length() > 0.08:
		n.position += w.normalized() * minf(w.length(), delta * 3.4)
		n.rotation.y = atan2(-w.x, -w.z)
		richter.k.position.y = absf(sin(s * 11.0)) * 0.07
	else:
		n.rotation.y = lerp_angle(n.rotation.y, 0.0 if s > 7.4 else PI, minf(1.0, delta * 8.0))
		richter.k.position.y = 0.0
	richter.kopf.rotation.x = -0.25 + sin(s * 3.0) * 0.12 if s < 7.4 else 0.0
	richter.arm_r.rotation.x = 1.9 + sin(s * 5.0) * 0.1 if s < 7.4 and w.length() < 0.1 else 0.1
	if s > 9.0:
		var sieger: int = schau_e[2]
		if not richter.has("fahne"):
			richter["fahne"] = true
			for t in ([0, 1] if sieger == 2 else [sieger]):
				var st := Node3D.new()
				fk.rolle(st, 0.03, 1.1, Vector3(0, -0.4, 0), Color(0.6, 0.42, 0.25), 6)
				fk.kiste(st, Vector3(0.62, 0.42, 0.03), Vector3(0.33, -0.72, 0), FARBE[t])
				FIG.in_hand(richter, "arm_r" if t == 1 or sieger != 2 else "arm_l", st)
				main.confetti_at(wo(Vector3(X[t], 2.4, 0)))
			main.play_sfx("fanfare", n.global_position, 0.0)
			sagt(richter, 2.4, tr("Beide sind wunderschön!") if sieger == 2 else tr("Team %s gewinnt! %d zu %d." % [tr(TEAM[sieger]), maxi(schau_e[0], schau_e[1]), mini(schau_e[0], schau_e[1])]), 4.0)
		richter.arm_r.rotation.x = 2.9 + sin(s * 6.0) * 0.12
		if sieger == 2:
			richter.arm_l.rotation.x = richter.arm_r.rotation.x


# ---------------------------------------------------------------- Ziel, Fenster

func target(_p: Vector3) -> Array:
	if node == null or not node.visible:
		return []
	if fk.schaut(wo(Vector3(0, 1.5, 0.8)), 4.8, 0.88):
		return ["tafel"]
	for t in 2:
		if fk.schaut(wo(Vector3(X[t], 0.8, -0.3)), 4.6, 0.86):
			return ["stapel", t]
	return []


func prompt(t: Array) -> String:
	if t[0] == "tafel" or not laeuft():
		return "[E] Blau gegen Rot"
	var d := daten()
	if int(t[1]) != mein_team():
		return "Das ist der Stapel vom anderen Team."
	if int(d.schief[t[1]]) > 0:
		return "[E] Stapel gerade klopfen"
	if int(d.deko[t[1]]) < DEKO_MAX and int(d.n[t[1]]) >= (int(d.deko[t[1]]) + 1) * DEKO_AB:
		return "[E] Stapel mit Blumen schmücken"
	return "Der Stapel sieht schön aus. Fällt mehr Bäume!"


func use(t: Array) -> void:
	if t[0] == "tafel" or not laeuft():
		fk.oeffnen(self)
	elif int(t[1]) == mein_team():
		req_pflegen.rpc_id(1)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "BLAU GEGEN ROT"
	g.hinweis(body, "Jeder Baum, den ihr fällt, legt einen Stamm auf den Stapel eures Teams. Euer eigenes Holz behaltet ihr. Schön ist ein Stapel mit vielen Stämmen, vielen Holzarten, gerade geklopft und mit Blumen.")
	if not laeuft():
		var geht: bool = main.day_time >= VON and main.day_time <= BIS and schau_t < 0.0
		g.kachel(body, "f_wappen", g.GOLD, "Heute gilt es!", "Bis zum Abend wird gestapelt. Bist du allein, spielen die Affen für Rot." if geht else "Dafür ist es heute zu spät. Morgen früh geht es wieder.", [["Los geht es", geht, func():
			req_start.rpc_id(1)
			main.open_overlay("")]], "card", -1, true)
		return
	var d := daten()
	var ra: GridContainer = g.raster(body)
	for i in 2:
		var t: int = i
		var wer := []
		for n in d.team:
			if int(d.team[n]) == i:
				wer.append(g.roh(str(n)))
		var arten := {}
		for a in d.z[i]:
			arten[int(a)] = true
		g.kachel(ra, "f_wappen", FARBE[i], ["Team Blau", "Team Rot"][i], tr("%s\n%d Stämme, %d Holzarten, %d Blumen\n[b]%d Punkte[/b]" % [", ".join(wer) if not wer.is_empty() else tr("Die Affen"), int(d.n[i]), arten.size(), int(d.deko[i]), punkte_team(i)]),
			[["Dein Team" if mein_team() == i else "Hierher wechseln", mein_team() != i, func(): req_team.rpc_id(1, t)]])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if punkte([1, 1, 1], 3, 0, 0) >= punkte([1, 2, 3], 3, 0, 0) or punkte([1], 5, 5, 0) >= punkte([1], 5, 0, 0) or punkte([1], 5, 0, 1) <= punkte([1], 5, 0, 0):
		f.append("teamtag punkte")
	var alt = main.prog.get("teamtag")
	var geld: float = main.money
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	var dt: float = main.day_time
	var name_: String = main._pname(1)
	main.prog["teamtag"] = {"an": true, "team": {name_: 0}, "z": [[], []], "n": [0, 0], "schief": [0, 0], "deko": [0, 0], "siege": [0, 0]}
	vorrat = [0.0, 0.0]
	main.day_time = 0.4
	for k in 12:
		baum(1, 1 + k % 3)
		for q in 4:
			ruhe = 0.0
			_host(0.0)
	var d := daten()
	if int(d.n[0]) != 12 or int(d.n[1]) < 5 or int(d.schief[0]) != 12:
		f.append("teamtag Stapel %s" % str(d.n))
	if not _pflegen(0) or int(d.schief[0]) != 0 or not _pflegen(0) or int(d.deko[0]) != 1 or not _pflegen(0) or _pflegen(0):
		f.append("teamtag pflegen %s %s" % [str(d.schief), str(d.deko)])
	main.day_time = ABEND + 0.01
	ruhe = 0.0
	_host(0.0)
	if laeuft() or int(daten().siege[0]) + int(daten().siege[1]) > 1 or main.money <= geld or schau_t < 0.0:
		f.append("teamtag Abend")
	schau_t = -1.0
	main.day_time = dt
	main.money = geld
	main.inv[1] = inv
	if alt == null:
		main.prog.erase("teamtag")
	else:
		main.prog["teamtag"] = alt
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["tt_leer", func():
		ma.day_time = 0.4
		ma._pose(wo(Vector3(1.2, 0.8, -8.2)), wo(Vector3(0, 1.0, 0)), -0.08)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["tt_stapel", func():
		ma.prog["teamtag"] = {"an": true, "team": {fk.ich(): 0}, "z": [[], []], "n": [31, 24], "schief": [0, 9], "deko": [4, 1], "siege": [2, 1]}
		for k in 31:
			ma.prog.teamtag.z[0].append(1 + k % 6)
		for k in 24:
			ma.prog.teamtag.z[1].append(2 + k % 3)
		var c := Camera3D.new()
		ma.add_child(c)
		c.global_position = wo(Vector3(-1.4, 2.5, -7.0))
		c.look_at(wo(Vector3(0, 0.9, 0)))
		c.make_current()
		await get_tree().create_timer(4.5).timeout])
	ma.shot_posen.append(["tt_richter", func():
		ma.day_time = 0.7
		richter_fx(96, 71, 0)
		schau_t = 6.4
		await get_tree().create_timer(3.6).timeout])
