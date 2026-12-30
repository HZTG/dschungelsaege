extends "res://tier216.gd"
## Update 216 Drei Affenstreiche. Geklaut wird dabei nie etwas, das normale Klauen (main._monkeys) läuft unverändert weiter.
## bart: nach einer Nacht im Camp hat jemand einen angemalten Schnurrbart. Am Wasser geht er ab, sonst verblasst er von allein.
## schild: 40 Sekunden lang stehen auf den Schildern im Camp falsche Namen. Alle sehen sofort, warum, und das Schild am aktuellen Ziel bleibt richtig.
## sack: ein Affe reist im Rucksack mit. Dreimal hüpfen (oder ein Freund greift zu), dann plumpst er heraus und lässt eine Banane da.
## Der Host sucht aus, wen es trifft. Gemerkt wird nichts im Spielstand.

const PAUSE := [780.0, 1260.0]     # 13 bis 21 Minuten zwischen zwei Streichen am Tag
const BART_CHANCE := 0.4
const BART_S := 480.0
const SCHILD_S := 40.0
const SACK_S := 90.0
const GABEN_TAG := 3
const KICHER := ["Hihihi!", "Hier ist es gemütlich!", "Weiter, Kutscher!", "Hast du Kekse dabei?", "Psst! Ich bin gar nicht da."]

# Host
var uhr := 420.0
var tag := -1
var bis := {}                      # "bart" -> {Nummer: Restzeit}, "sack" -> [Nummer, Restzeit]
# Alle
var baerte := {}                   # Nummer -> MeshInstance3D (oder null ohne Bild)
var sack := 0                      # wer den Affen trägt
var affe := {}
var hopser := 0
var hops_t := 0.0
var sagt_t := 3.0
var schilder: Array = []           # [Label3D, richtig, falsch]


func offen() -> bool:
	return true


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	if main.tutor and not main.tutor.fertig() or main.unlocked_zone < 2:
		return
	var heute_: int = main.draussen.klima.tage()
	if tag >= 0 and heute_ != tag and randf() < BART_CHANCE:
		var l: Array = main.players_node.get_children().filter(func(p): return not baerte.has(p.peer_id))
		if not l.is_empty():
			bart_fx.rpc(l.pick_random().peer_id, true)
	tag = heute_
	for id in baerte.keys():
		var rest: float = bis.get_or_add("bart", {}).get(id, BART_S) - delta
		bis.bart[id] = rest
		if rest <= 0.0 or main._player(id) == null:
			bis.bart.erase(id)
			bart_fx.rpc(id, false)
	if sack != 0:
		bis["sack"] = float(bis.get("sack", SACK_S)) - delta
		if float(bis.sack) <= 0.0 or main._player(sack) == null:
			raus_fx.rpc(sack, false)
	uhr -= delta
	if uhr > 0.0:
		return
	uhr = randf_range(PAUSE[0], PAUSE[1])
	var camp: Array = main.players_node.get_children().filter(func(p): return main._dist_c(p.global_position) < 70.0)
	var wald := im_wald().filter(func(p): return not p.riding)
	if not camp.is_empty() and (wald.is_empty() or randf() < 0.5) and main.unlocked_zone >= 3:
		schild_fx.rpc()
	elif not wald.is_empty():
		bis["sack"] = SACK_S
		sack_fx.rpc(wald.pick_random().peer_id)
	else:
		uhr = 60.0


@rpc("any_peer", "call_local", "reliable")
func req_ab() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and baerte.has(s):
		bis.get_or_add("bart", {}).erase(s)
		bart_fx.rpc(s, false)


@rpc("any_peer", "call_local", "reliable")
func req_raus() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	var t = main._player(sack)
	if not multiplayer.is_server() or sack == 0 or p == null or t == null or p.global_position.distance_to(t.global_position) > 5.0:
		return
	if fk.heute_frei(sack, "sackaffe", GABEN_TAG):
		fk.heute_plus(sack, "sackaffe")
		main._give(sack, "banane", 1)
		main._tell(sack, "Der Affe hat seinen Reiseproviant vergessen. Du bekommst eine Banane.")
	raus_fx.rpc(sack, true)


func fuer_neue(id: int) -> void:
	for b in baerte:
		bart_fx.rpc_id(id, b, true)
	if sack != 0:
		sack_fx.rpc_id(id, sack)


# ---------------------------------------------------------------- Schnurrbart

@rpc("authority", "call_local", "reliable")
func bart_fx(id: int, dran: bool) -> void:
	print("VORHER ", snappedf(float(main.prog.get("spielzeit", 0.0)) / 60.0, 0.1), " streich ", 2)
	var p = main._player(id)
	if not dran:
		var alt = baerte.get(id)
		baerte.erase(id)
		if alt and is_instance_valid(alt):
			main.chips(alt.global_position, Color(0.1, 0.08, 0.08), 10)
			alt.queue_free()
			if id == ich_id():
				main.notify_local("Der Schnurrbart ist wieder ab.")
		return
	if p == null or baerte.has(id):
		return
	baerte[id] = null
	if headless:
		return
	baerte[id] = neu("SchnurrBart", Vector3(0, -0.075, -0.375), p.head, 0.0, 1.2)
	ton("kicher", p.global_position, -6.0, 1.3)
	if id == ich_id():
		main.notify_local("Guten Morgen! Affen haben dir im Schlaf einen Schnurrbart angemalt. Am Angelteich oder am Waschbach geht er ab.")
	else:
		main.notify_local("Guten Morgen! Schaut euch mal das Gesicht von %s an." % main._pname(id))


func _am_wasser() -> bool:
	var p: Vector3 = main._flat(main.local_player.global_position)
	return ["teich", "Waschbach"].any(func(n):
		var e: Array = LP.PLAN[n]
		return p.distance_to(Vector3(e[0], 0, e[1])) < maxf(e[3], e[4]) * 0.5 + 1.5)


# ---------------------------------------------------------------- Schilder

## Namens-Schilder im Camp: eine Zeile, nur große Buchstaben, keine Zahlen. Nur einmal je Streich gesucht
func _suche_schilder() -> Array:
	var ziel: Vector3 = main.hud2.quests.naechstes().get("pos", Vector3.INF) if main.hud2 and main.hud2.get("quests") else Vector3.INF
	var l := []
	for m in fk.module:
		var n = m.get("node")
		if n == null or not n is Node3D or not n.is_inside_tree() or not n.is_visible_in_tree() or main._dist_c(n.global_position) > 74.0:
			continue
		for s: Label3D in n.find_children("*", "Label3D", true, false):
			var t := s.text
			if t.length() < 5 or t.length() > 22 or "\n" in t or t != t.to_upper() or t.to_int() != 0 or s.billboard != BaseMaterial3D.BILLBOARD_DISABLED or not s.is_visible_in_tree():
				continue
			if ziel != Vector3.INF and main._flat(s.global_position).distance_to(main._flat(ziel)) < 9.0:
				continue
			l.append(s)
	return l


## Nachbarn nach Länge tauschen: so passt jeder falsche Name auf sein neues Schild
static func tausch(texte: Array) -> Array:
	var i := range(texte.size())
	i.sort_custom(func(a, b): return str(texte[a]).length() < str(texte[b]).length() or str(texte[a]).length() == str(texte[b]).length() and str(texte[a]) < str(texte[b]))
	var out := texte.duplicate()
	for k in range(0, i.size() - 1, 2):
		out[i[k]] = texte[i[k + 1]]
		out[i[k + 1]] = texte[i[k]]
	return out


@rpc("authority", "call_local", "reliable")
func schild_fx() -> void:
	print("VORHER ", snappedf(float(main.prog.get("spielzeit", 0.0)) / 60.0, 0.1), " streich ", 0)
	if headless or main.local_player == null:
		return
	_schild_weg()
	var l := _suche_schilder()
	if l.size() < 4:
		return
	var neu_ := tausch(l.map(func(s): return s.text))
	for i in l.size():
		schilder.append([l[i], l[i].text, neu_[i]])
		l[i].text = neu_[i]
	if main._dist_c(main.local_player.global_position) < 74.0:
		main.notify_local("Kicher! Die Affen haben alle Schilder im Camp vertauscht. Gleich hängen sie wieder richtig.")
		ton("kicher", main.local_player.global_position + Vector3(4, 2, 0), 0.0, 1.2)
	get_tree().create_timer(SCHILD_S).timeout.connect(_schild_weg)


func _schild_weg() -> void:
	for s in schilder:
		if is_instance_valid(s[0]) and s[0].text == s[2]:
			s[0].text = s[1]
	if not schilder.is_empty() and main.local_player and main._dist_c(main.local_player.global_position) < 74.0:
		main.notify_local("Alle Schilder hängen wieder richtig.")
	schilder.clear()


# ---------------------------------------------------------------- Affe im Rucksack

@rpc("authority", "call_local", "reliable")
func sack_fx(id: int) -> void:
	print("VORHER ", snappedf(float(main.prog.get("spielzeit", 0.0)) / 60.0, 0.1), " streich ", 1)
	var p = main._player(id)
	if p == null:
		return
	sack = id
	hopser = 0
	if headless:
		return
	if not affe.is_empty():
		affe.n.queue_free()
	affe = FIG.bauen(main, p.model, "affe", Vector3(0, 0.62, 0.36), 0.0)
	affe.n.scale = Vector3.ONE * 0.62
	ton("kicher", p.global_position, 0.0, 1.3)
	if id == ich_id():
		main.notify_local("Dein Rucksack kichert! Da sitzt ein Affe drin. Hüpf dreimal, dann fällt er heraus.")


@rpc("authority", "call_local", "reliable")
func raus_fx(id: int, gehuepft: bool) -> void:
	sack = 0
	if affe.is_empty():
		return
	var o: Vector3 = affe.n.global_position
	var f := affe
	affe = {}
	f.n.reparent(main)
	f.n.scale = Vector3.ONE * 0.62
	var p = main._player(id)
	var ri: Vector3 = p.model.global_basis.z if p else Vector3.BACK
	ton("boing", o, 0.0, 1.2)
	ton("schnatter", o, -4.0, 1.3)
	if gehuepft:
		sagt(f, 1.6, "Frechheit! Das war erste Klasse!", 2.4)
	var land := main._flat(o + ri * 1.6) as Vector3
	bogen(f.n, o, land, 0.9, 0.5, func():
		var tw: Tween = f.n.create_tween()  # und weg ins Gebüsch
		f.n.rotation = Vector3(0, atan2(-ri.x, -ri.z), 0)
		tw.tween_interval(1.0)
		tw.tween_property(f.n, "global_position", land + ri * 7.0, 1.3)
		tw.parallel().tween_property(f.k, "position:y", 0.25, 0.16).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func():
			main.chips(f.n.global_position + Vector3(0, 0.4, 0), Color(0.35, 0.6, 0.25), 12)
			f.n.queue_free()))


func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty():
		return
	if multiplayer.is_server():
		_host(delta)
	if headless or affe.is_empty():
		return
	var t := Time.get_ticks_msec() * 0.001
	var raus := smoothstep(-0.2, 0.5, sin(t * 0.9))  # duckt sich und lugt wieder hervor
	affe.k.position.y = -0.42 + 0.42 * raus
	affe.kopf.rotation = Vector3(sin(t * 3.0) * 0.12, sin(t * 1.4) * 0.8, 0)
	affe.arm_l.rotation.x = 1.3
	affe.arm_r.rotation.x = 2.6 + sin(t * 8.0) * 0.3 if raus > 0.9 and fmod(t, 9.0) < 2.5 else 1.3
	sagt_t -= delta
	if sagt_t <= 0.0:
		sagt_t = randf_range(9.0, 16.0)
		sagt(affe, 1.7, KICHER.pick_random(), 2.6)
		ton("kicher", affe.n.global_position, -8.0, 1.4)
	hops_t -= delta
	if sack == ich_id() and hops_t <= 0.0 and Input.is_action_just_pressed("jump") and main.local_player._playing():
		hops_t = 0.45
		hopser += 1
		ton("boing", affe.n.global_position, -6.0, 1.0 + hopser * 0.15)
		if hopser >= 3:
			hopser = 0
			req_raus.rpc_id(1)


func target(_p: Vector3) -> Array:
	if headless or main.local_player == null:
		return []
	if baerte.has(ich_id()) and _am_wasser() and fk.schaut(main.local_player.global_position + main._flat(-main.local_player.blick().basis.z).normalized() * 1.5, 4.0, 0.4):
		return ["waschen"]
	if not affe.is_empty() and sack != ich_id() and fk.schaut(affe.n.global_position + Vector3(0, 0.4, 0), 3.0, 0.85):
		return ["raus"]
	return []


func prompt(t: Array) -> String:
	return "[E] Schnurrbart abwaschen" if t[0] == "waschen" else "[E] Den Affen aus dem Rucksack ziehen"


func use(t: Array) -> void:
	if t[0] == "waschen":
		ton("platsch", main.local_player.global_position, -4.0)
		req_ab.rpc_id(1)
	else:
		req_raus.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	var a := ["TAVERNE", "BADEHAUS", "MUSEUM", "TUKAN-POST", "ZEITUNG"]
	var b := tausch(a)
	var s1 := a.duplicate()
	var s2 := b.duplicate()
	s1.sort()
	s2.sort()
	if s1 != s2 or range(a.size()).filter(func(i): return a[i] == b[i]).size() > 1:
		f.append("affenstreich: Schilder falsch getauscht %s" % [b])
	var ich_: int = ich_id()
	bart_fx(ich_, true)
	if not baerte.has(ich_):
		f.append("affenstreich: kein Schnurrbart")
	req_ab()
	sack_fx(ich_)
	req_raus()
	if not baerte.is_empty() or sack != 0:
		f.append("affenstreich: Schnurrbart oder Affe geht nicht weg")
	return f


func posen() -> void:
	main.shot_posen.append(["streich_bart", func():
		main.day_time = 0.4
		main._pose(Vector3(0, 0.3, 296), Vector3(0, 0.3, 290), 0.0)
		bart_fx(ich_id(), true)
		bildkamera(Vector3(0.5, 1.9, 293.9), Vector3(0, 1.55, 296))
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["streich_sack", func():
		bart_fx(ich_id(), false)
		main._pose(Vector3(0, 0.3, 296), Vector3(0, 0.3, 290), 0.0)
		sack_fx(ich_id())
		sagt_t = 0.2
		bildkamera(Vector3(1.6, 2.2, 298.4), Vector3(0, 1.4, 296))
		await get_tree().create_timer(1.9).timeout])
	main.shot_posen.append(["streich_schilder", func():
		bildkamera(Vector3.ZERO, Vector3.ZERO, true)
		raus_fx(ich_id(), false)
		main._pose(Vector3(0, 0.3, 300), Vector3(0, 0.3, 290), 0.0)
		schild_fx()
		await get_tree().create_timer(0.8).timeout])
