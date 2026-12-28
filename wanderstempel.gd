extends "res://spassort.gd"
## Update 198 Wander-Stempel: ein guter Grund, zu gefundenen geheimen Orten (ecken.gd) zurückzukehren. Ab dem nächsten Camp-Tag wohnt dort
## die Maus Mila in einem Stumpf mit Buch und Dach. Mit [E] kommt sie heraus, stempelt den Ort ab und malt dafür ein neues Fragezeichen auf die
## Karte: so führt jeder alte Ort zu einem neuen. Jeder Ort hat einen Stempel je Runde. Bei 5, 15 und 30 Stempeln bekommt das Team einen
## Wanderstab, der am Rücken steckt und jedes Mal schöner wird. Kein Einkommen, nur drei kleine Geschenke.
## Host entscheidet. Daten: main.prog.wanderst {n: alle Stempel, p: [Plätze in dieser Runde], r: Runde}

const GLBS := "stempel"
const ORT := Vector3(2.1, 0.0, -7.7)      # vorn neben dem Weg zum Ort, außerhalb vom Platz selbst
const BUCH := Vector3(0, 0.98, -0.12)
const MAUS := Vector3(0, 0.74, 0.2)
const DREH := 0.35
const REICH := 5.0
const STUFEN := [5, 15, 30]
const LOHN := 10.0
const DAUER := 5.5
const SAETZE := ["Schön, dass ihr wieder da seid!", "Ein Ort, zwei Besuche. So mag ich das.", "Moment, der Stempel klebt. Jetzt!", "Dieses Blatt habe ich extra frei gelassen.",
	"Wer zweimal kommt, ist kein Besucher mehr.", "Ich habe hier heute schon gefegt.", "Psst, hinter euch knackt es. War nur ich.", "Der Käse ist alle. Der Stempel nicht."]

var pulte := {}                # Platz -> {n, maus, kopf, arm, blase, t, bild}
var takt := 0.0
var zuletzt := {}              # Host: Spieler -> ms


func offen() -> bool:
	return alle or "wanderstempel" in main.prog.get("spass169", {}).get("da", [])


func bereit() -> bool:
	return _ecken().zahl_gefunden() >= 4


func _ecken() -> Node:
	return main.draussen.ecken


func daten() -> Dictionary:
	return main.prog.get("wanderst", {})


func zahl() -> int:
	return int(daten().get("n", 0))


func stufe() -> int:
	return STUFEN.filter(func(s): return zahl() >= s).size()


func hat(i: int) -> bool:
	return int(daten().get("r", 1)) == int(main.season) and i in daten().get("p", []).map(func(x): return int(x))


## Steht an diesem Ort ein Pult? Erst ab dem Camp-Tag nach dem Fund
func steht(i: int) -> bool:
	return offen() and _ecken().stand_von(i) == 2 and int(_ecken().daten().get("w", {}).get(str(i), -1)) < main.draussen.klima.tage()


func _xf(i: int) -> Transform3D:
	return _ecken().dinge[i].xf() * Transform3D(Basis(Vector3.UP, DREH), ORT)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or headless or main.draussen == null or main.local_player == null:
		return
	takt -= delta
	if takt <= 0.0:
		takt = 0.7
		_strom()
		_staebe()
	for i in pulte:
		_bewegen(pulte[i], delta)


## Das Pult hängt am geheimen Ort und kommt und geht mit ihm
func _strom() -> void:
	for i in pulte.keys():
		if not is_instance_valid(pulte[i].n) or not steht(i):
			if is_instance_valid(pulte[i].n):
				pulte[i].n.queue_free()
			pulte.erase(i)
	for e in _ecken().dinge:
		if e.node != null and not pulte.has(e.z) and steht(e.z):
			pulte[e.z] = _bauen(e)


func _bauen(e: Node) -> Dictionary:
	var n := Node3D.new()
	n.name = "StempelPult"
	n.position = ORT
	n.rotation.y = DREH
	e.node.add_child(n)
	fk.teil(n, GLBS, "StempelPult", Vector3.ZERO).visibility_range_end = 120.0
	fk.kollision(n, [[Vector3(0.95, 0.95, 0.9), Vector3(0, 0.48, 0)]])
	var m := Node3D.new()
	m.position = MAUS + Vector3(0, -0.7, 0)
	m.scale = Vector3.ONE * 0.9
	n.add_child(m)
	fk.teil(m, GLBS, "MilaKoerper", Vector3.ZERO)
	var p := {"n": n, "m": m, "t": 99.0, "kopf": fk.teil(m, GLBS, "MilaKopf", Vector3(0, 0.42, 0)), "arm": fk.teil(m, GLBS, "MilaArmR", Vector3(0.13, 0.36, 0)),
		"blase": fk.blase(n, 2.35), "art": e.art, "klack": true}
	fk.teil(m, GLBS, "MilaArmL", Vector3(-0.13, 0.36, 0))
	m.visible = false
	if hat(e.z):
		_abdruck(p, false)
	return p


## Der Stempel im Buch: das kleine Bild vom Ort
func _abdruck(p: Dictionary, neu: bool) -> void:
	var tex: Texture2D = main.icon_tex("eck_" + str(p.art))
	if tex == null:
		tex = main.icon_tex("f_stern")
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.27, 0.27)
	mi.mesh = q
	var s := StandardMaterial3D.new()
	s.albedo_texture = tex
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = s
	mi.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI / 2 + 0.28), Vector3(0.15, 0.94, -0.12))
	mi.visibility_range_end = 40.0
	p.n.add_child(mi)
	if neu:
		mi.scale = Vector3.ONE * 2.6
		create_tween().tween_property(mi, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _bewegen(p: Dictionary, delta: float) -> void:
	if p.t > DAUER or not is_instance_valid(p.n):
		return
	p.t += delta
	var t: float = p.t
	var oben := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(DAUER - 0.5, DAUER, t))
	p.m.visible = t < DAUER
	p.m.position = MAUS + Vector3(0, -0.7 * (1.0 - oben) + 0.1 * sin(PI * clampf(t / 0.45, 0.0, 1.0)), 0)
	p.kopf.rotation = Vector3(0.12 * sin(t * 5.0), 0.25 * sin(t * 2.1), 0)
	var hoch := smoothstep(0.45, 0.8, t) - smoothstep(0.95, 1.05, t)
	p.arm.rotation.x = 1.5 * hoch - 0.35 * smoothstep(0.95, 1.05, t) * (1.0 - smoothstep(1.4, 1.8, t)) + 0.12 * sin(t * 6.0) * smoothstep(1.8, 2.0, t)
	if t >= 1.03 and not p.klack:
		p.klack = true
		_abdruck(p, true)
		var wo_: Vector3 = p.n.global_transform * BUCH
		main.play_sfx("klack", wo_, 2.0, 0.7)
		main.play_sfx("funkeln", wo_, -8.0)
		main.chips(wo_, Color(0.9, 0.3, 0.2), 14)
	p.blase.visible = t > 1.3 and t < DAUER - 0.4


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	for i in pulte:
		if is_instance_valid(pulte[i].n) and not hat(i) and fk.schaut(pulte[i].n.global_transform * BUCH, 3.6, 0.8):
			return ["stempel", i]
	return []


func prompt(_t: Array) -> String:
	return "[E] Den Stempel von Mila holen"


func use(t: Array) -> void:
	req.rpc_id(1, int(t[1]))


@rpc("any_peer", "call_local", "reliable")
func req(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= _ecken().dinge.size() or hat(i) or not steht(i):
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or main._flat(p.global_position).distance_to(main._flat(_xf(i).origin)) > REICH:
		return
	var d := {"n": zahl(), "p": daten().get("p", []) if int(daten().get("r", 1)) == int(main.season) else [], "r": int(main.season)}
	var vorher := stufe()
	d.p = d.p + [i]
	d.n += 1
	main.prog["wanderst"] = d
	var z := _neues_ziel(i)
	stempeln.rpc(i, main._pname(s), z, d.n)
	if stufe() > vorher:
		var g: float = fk.preis(LOHN)
		main.money += g
		main._send_team(0, "%d Stempel! Mila schenkt euch einen Wanderstab. +%s Geld" % [d.n, main.fmt(g)] if vorher == 0 else "%d Stempel! Euer Wanderstab wird schöner. +%s Geld" % [d.n, main.fmt(g)])
	else:
		main.sync_prog.rpc(main.prog)


## Host: der nächste Ort, den noch niemand kennt, kommt als Fragezeichen auf die Karte. Zurück kommt seine Zone, 0 = es gibt keinen mehr
func _neues_ziel(von: int) -> int:
	var e := _ecken()
	var best := -1
	var weit := INF
	for i in e.plaetze().size():
		if e.stand_von(i) == 0 and int(e.ort(i).z) <= int(main.unlocked_zone):
			var w: float = e.ort(i).p.distance_to(e.ort(von).p)
			if w < weit:
				weit = w
				best = i
	return int(e.ort(best).z) if best >= 0 and e.gesehen(best) else 0


@rpc("authority", "call_local", "reliable")
func stempeln(i: int, wer: String, z: int, n: int) -> void:
	if headless or not pulte.has(i) or not is_instance_valid(pulte[i].n):
		return
	var p: Dictionary = pulte[i]
	p.t = 0.0
	p.klack = false
	(p.blase as Label3D).text = (tr("Dafür male ich euch etwas auf die Karte: In Zone %d wartet noch ein Geheimnis!") % z) if z > 0 else SAETZE[(i + n) % SAETZE.size()]
	main.play_sfx("pop", p.n.global_position, -4.0, 1.4)
	if fk.nah(p.n, 25.0):
		main.notify_local("%s hat Stempel Nummer %d geholt." % [wer, n])


# ---------------------------------------------------------------- Wanderstab am Rücken

func _staebe() -> void:
	var st := stufe()
	for p in main.players_node.get_children():
		if p.model == null:
			continue
		var alt: Node3D = p.model.get_node_or_null("Wanderstab")
		if alt and int(alt.get_meta("st")) != st:
			p.model.remove_child(alt)
			alt.queue_free()
			alt = null
		if alt == null and st > 0:
			var s: MeshInstance3D = fk.teil(p.model, GLBS, "Wanderstab%d" % st, Vector3(-0.56, 0.42, 0.44), 0.0, 0.95)
			s.name = "Wanderstab"
			p.am_rumpf(s, s.position)
			s.rotation = Vector3(0.12, 0, 0.1)
			s.set_meta("st", st)
			s.visibility_range_end = 60.0


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var e := _ecken()
	if e.dinge.size() < 6:
		return ["wanderstempel ohne Orte"]
	var alt := [main.prog.get("wanderst"), main.prog.get("eck", {}).duplicate(true), main.prog.get("spass169", {}).duplicate(true), main.money, main.local_player.global_position, main.unlocked_zone]
	main.unlocked_zone = 6
	main.prog.erase("wanderst")
	main.prog["spass169"] = {"da": [], "t": 0.0}
	var d: Dictionary = e.daten()
	d["f"] = {"0": 2, "1": 2, "2": 2, "3": 2, "4": 2}
	d["w"] = {"4": main.draussen.klima.tage()}
	main.local_player.global_position = _xf(0).origin
	req(0)
	if zahl() != 0 and not alle or not bereit():
		f.append("wanderstempel zu früh")
	main.prog.spass169.da = ["wanderstempel"]
	req(0)
	req(0)
	req(1)
	if zahl() != 1 or not hat(0) or hat(1) or steht(4) or not steht(3):
		f.append("wanderstempel zählt falsch %s" % daten())
	if main.prog.get("stempel") is Dictionary:
		f.append("wanderstempel nimmt der Stempelkarte vom Auftragsbrett den Platz weg")
	if e.zahl_gefunden() != 5 or not d.f.values().any(func(v): return int(v) == 1):
		f.append("wanderstempel zeigt keinen neuen Ort")
	main.prog.wanderst.n = 4
	var geld: float = main.money
	main.local_player.global_position = _xf(1).origin
	req(1)
	if stufe() != 1 or main.money <= geld:
		f.append("wanderstempel Stab %d" % stufe())
	for i in e.dinge.size():
		var o: Vector3 = _xf(i).origin
		if main._flat(o).distance_to(main._flat(e.dinge[i].xf().origin)) < e.R + 0.2 or main._on_trail(o, 0.4):
			f.append("wanderstempel Pult %d steht im Weg" % i)
	for a in [["wanderst", alt[0]], ["eck", alt[1]], ["spass169", alt[2]]]:
		if a[1] == null:
			main.prog.erase(a[0])
		else:
			main.prog[a[0]] = a[1]
	main.money = alt[3]
	main.local_player.global_position = alt[4]
	main.unlocked_zone = alt[5]
	return f


func posen() -> void:
	main.shot_posen.append(["wanderstempel", func():
		main.unlocked_zone = 12
		main.day_time = 0.42
		main.prog["wanderst"] = {"n": 15, "p": [], "r": int(main.season)}
		var i := 6
		_ecken().daten().f[str(i)] = 2
		main.prog["spass169"] = {"da": ["wanderstempel"], "t": 0.0}
		var x := _xf(i)
		main._pose(x * Vector3(0.4, 0.1, -3.6), x * Vector3(0, 1.1, 0), 0.0)
		main.zonen.sofort(x.origin)
		main.build_all_near(x.origin)
		await get_tree().create_timer(2.5).timeout
		main._pose(x * Vector3(0.4, 0.1, -3.6), x * Vector3(0, 1.1, 0), 0.0)
		stempeln(i, "Mia", 8, 3)
		await get_tree().create_timer(2.4).timeout])
	main.shot_posen.append(["wanderstab", func():
		main.prog["wanderst"] = {"n": 30, "p": [], "r": int(main.season)}
		var x := _xf(6)
		main._pose(x * Vector3(0.4, 0.1, -4.6), x * Vector3(0, 1.1, 0), 0.0)
		for k in 2:
			var p: Node3D = main._spawn_player(2 + k)
			p.player_name = ["Mia", "Ben"][k]
			p.global_position = x * Vector3(-0.9 + 1.4 * k, 0, -1.9)
			p.target_pos = p.global_position
			p.model.rotation.y = x.basis.get_euler().y + PI + 0.5 * k
		takt = 0.0
		await get_tree().create_timer(1.2).timeout])
