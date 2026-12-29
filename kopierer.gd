extends "res://verr219.gd"
## Runde 219 (Idee i45): der Kopierer im Wald (Zone 3). Man legt sich auf die Scheibe, der Deckel knallt zu, und aus dem Schlitz kommt eine Kopie, flach wie Pappe.
## Die Kopie fällt einen Baum für dich (echtes Holz). Dann fragt sie sich, warum eigentlich sie arbeitet, und macht ihren eigenen Plan, sechs gibt es.
## Dreimal mit ihr reden, dann faltet sie sich zum Papierflieger und fliegt zurück ins Papierfach.
## ph (nur der Host stellt um): "" -> druck -> arbeit -> plan -> heim -> "". prog.verr219.kopie {n: Kopien, m: Bits der gesehenen Pläne}

const PLATZ := AABB(Vector3(-6.0, 0.1, -5.5), Vector3(12.0, 2.4, 8.0))
const GLASPLATTE := Vector3(-0.3, 1.18, 0.05)
const ANGEL := Vector3(-0.3, 1.14, 0.69)
const SCHLITZ := Vector3(1.75, 0.6, 0)
const PLAN_ORT := Vector3(-3.4, 0, -2.4)
const DRUCK_S := 6.4
const GEHT := 3.6
const HIEBE := 9
const PLAN_S := 80.0           # danach geht sie von allein
const DICK := 0.22             # flach wie Pappe
const AM_TAG := 5              # so viele Bäume fällen Kopien am Camp-Tag für einen
const PLAENE := ["sonne", "limo", "demo", "chef", "tanz", "kopie"]
## Plan -> [was sie dabei ruft, drei Antworten]
const REDET := {
	"sonne": [["Ein bisschen links. Nein, die Sonne, nicht ich."], ["Ich habe das Original gefragt. Es sagt, ich darf.", "Papier darf nicht nass werden. Also schwitze ich nicht. Also arbeite ich nicht.", "Es wird windig. Na gut, ich flieg dann mal."]],
	"limo": [["Limonade! Frisch gepresst aus Papier!"], ["Ein Glas kostet nichts. Zwei Gläser kosten doppelt so viel.", "Schmeckt nach Drucker? Das ist Absicht.", "Alles ausgetrunken. Von mir. Ich bin jetzt sehr weich. Tschüss!"]],
	"demo": [["MEHR PAUSE! WENIGER HACKEN!"], ["Wir sind viele! Also ich. Ich bin viele.", "Wir fordern bunte Tinte! Und Wochenende am Montag!", "Ihr habt zugehört? Dann haben wir gewonnen. Ich meine: ich."]],
	"chef": [["Herein! Haben Sie einen Termin?"], ["Ich bin jetzt der Chef. Du bist die Kopie. So steht es auf meinem Karton.", "Du bekommst mehr Geld. Vom Original. Also von dir.", "Feierabend! Der Chef geht als Erster. Und zwar durch die Luft."]],
	"tanz": [["Und eins, und zwei, und Seite, und falten!"], ["Mach mit! Es ist ganz leicht, wenn man leicht ist.", "Du tanzt wie ein Schrank. Ich tanze wie ein Blatt.", "Zugabe? Nein. Große Künstler gehen, wenn es knickt."]],
	"kopie": [["Ich habe mir Hilfe gemacht!"], ["Das ist meine Kopie. Und das ist ihre Kopie. Der Kleine weiß gar nichts mehr.", "Wer von uns arbeitet jetzt? Er. Nein, er. Nein, der da.", "Wir haben abgestimmt. Drei zu null: Wir gehen heim."]],
}
const LEIHT := ["Ich bin du! Nur in dünn.", "Wer hat hier das Original gerufen?", "Riecht frisch gedruckt. Bin ich das?"]
const WARUM := ["Moment. Warum arbeite eigentlich ICH?", "Ein Baum reicht. Ich habe jetzt eigene Pläne.", "Pause! Hat das Original auch immer."]

var ph := ""
var t0 := 0.0                  # so lange läuft ph schon
var wer := 0
var plan := ""
var baum := -1
var gesagt := 0
var deckel: Node3D
var licht: MeshInstance3D
var schild_l: Label3D
var kopie := {}
var dinge: Array = []          # was zum Plan gehört
var kleine: Array = []
var ruf := 0.0
var hieb := 0
var kam := false               # die Kopie steht am Ziel
var beutel: Array = []
var alt_t := ""
var schlag_t := 0.0            # Host


func _init() -> void:
	wild = 3
	radius = 6.5
	nr = 5
	titel = "Der Kopierer"


func bauen() -> void:
	node = Node3D.new()
	node.name = "Kopierer219"
	node.visible = false
	main.add_child(node)
	neu219("KoGeraet", node)
	fk.kollision(node, [[Vector3(2.5, 1.14, 1.5), Vector3(0, 0.57, 0)]])
	deckel = Node3D.new()
	deckel.position = ANGEL
	node.add_child(deckel)
	neu219("KoDeckel", deckel)
	deckel.rotation.x = 1.25
	licht = neu219("KoLicht", node, Vector3(-1.0, 1.15, 0.05))
	licht.visible = false
	schild_l = fk.schild(node, "", Vector3(-0.35, 0.88, -0.79), 22, Color(0.95, 0.93, 0.85))
	schild_l.width = 330.0
	schild_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func gesehen() -> int:
	return int(stand("kopie").get("m", 0))


func _zahl() -> int:
	var n := 0
	for i in PLAENE.size():
		n += (gesehen() >> i) & 1
	return n


func _process(delta: float) -> void:
	if not laeuft() or not ort_da():
		return
	t0 += delta
	if multiplayer.is_server():
		_host(delta)
	if ph == "druck" and wer == main._my_id() and t0 > 0.35 and t0 < 3.6:   # man liegt platt auf der Scheibe
		main.local_player.global_position = wo(GLASPLATTE)
		main.local_player.velocity = Vector3.ZERO
		main.local_player.squash_t = 0.3
	if headless or not hier(55.0):
		if not kopie.is_empty() and not headless:
			kopie.n.visible = false
		return
	uhr += delta
	var t := "%d" % _zahl()
	if t != alt_t:
		alt_t = t
		schild_l.text = tr("KOPIERER\nBitte hinlegen") if _zahl() == 0 else tr("KOPIERER\n%d von %d Plänen gesehen") % [_zahl(), PLAENE.size()]
	if ph == "druck":
		_druck_bild()
	elif not kopie.is_empty() and is_instance_valid(kopie.n):
		kopie.n.visible = true
		if ph == "arbeit":
			_arbeit_bild(delta)
		elif ph == "plan":
			_plan_bild(delta)


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	match ph:
		"druck":
			if t0 > DRUCK_S:
				baum = _baum_suchen()
				ph_fx.rpc("arbeit" if baum >= 0 and fk.heute_frei(wer, "kopie219", AM_TAG) else "plan", wer, plan, baum)
				schlag_t = -_wege_s(baum) if baum >= 0 else 0.0
		"arbeit":
			schlag_t += delta
			if main.t_state[baum] != 0 or main._player(wer) == null or t0 > 40.0:
				if main._player(wer) != null and main.t_state[baum] != 0:
					fk.heute_plus(wer, "kopie219")
				ph_fx.rpc("plan", wer, plan, baum)
			elif schlag_t > 0.75:
				schlag_t = 0.0
				main._damage_tree(wer, baum, main.tree_max_hp(baum) / float(HIEBE) + 0.01, wo(SCHLITZ))
		"plan":
			if t0 > PLAN_S:
				_heim(0)


func _wege_s(i: int) -> float:
	return wo(SCHLITZ).distance_to(main.tree_pos(i)) / GEHT + 0.6


## Ein ganz normaler Baum in der Nähe, keiner der besonderen
func _baum_suchen() -> int:
	for i in fk.stumpf.baeume_um(node.global_position, 24.0, 0):
		if main.t_state[i] == 0 and main.t_size[i] < 2 and i != main.stur.baum and not main.gross_f.has(i) and not main.welt3.kiste_baum(i):
			return i
	return -1


@rpc("any_peer", "call_local", "reliable")
func req_kopie() -> void:
	var s: int = main._sender()
	if not node.visible or not darf(s, node.global_position, 5.0, 600):
		return
	if ph != "":
		main._tell(s, "Es ist noch eine Kopie unterwegs. Rede erst mit ihr!")
		return
	if beutel.is_empty():          # erst die neuen Pläne, danach gemischt
		beutel = range(PLAENE.size()).filter(func(i): return (gesehen() >> i) & 1 == 0)
		if beutel.is_empty():
			beutel = range(PLAENE.size())
		beutel.shuffle()
	merke("kopie", "n", int(stand("kopie").get("n", 0)) + 1)
	ph_fx.rpc("druck", s, PLAENE[beutel.pop_back()], -1)


@rpc("any_peer", "call_local", "reliable")
func req_reden() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if ph != "plan" or p == null or not darf(s, wo(PLAN_ORT), 8.0, 700):
		return
	gesagt += 1
	sag_fx.rpc(gesagt - 1)
	if gesagt >= 3:
		_heim(s)


func _heim(s: int) -> void:
	var i := PLAENE.find(plan)
	var neu_ := (gesehen() >> i) & 1 == 0
	if s != 0 and i >= 0:
		merke("kopie", "m", gesehen() | (1 << i))
		lohn(s, "heim219", 5.0, "Die Kopie ist wieder im Papierfach.")
		if neu_ and _zahl() == PLAENE.size():
			var geld: float = fk.preis(25.0)
			main.money += geld
			main._send_team(0, "Alle %d Pläne der Kopien gesehen! +%s Geld fürs Team. Der Kopierer dreht durch." % [PLAENE.size(), main.fmt(geld)])
			in_sek(6.5, func(): stau_fx.rpc())
	in_sek(2.4 if s != 0 else 0.1, func():
		if ph == "plan":
			ph_fx.rpc("heim", wer, plan, baum)
			in_sek(4.0, func():
				if ph == "heim":
					ph_fx.rpc("", 0, "", -1)))


func fuer_neue(id: int) -> void:
	if ph in ["arbeit", "plan"]:
		ph_fx.rpc_id(id, ph, wer, plan, baum)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func ph_fx(neu_: String, wer_: int, plan_: String, baum_: int) -> void:
	ph = neu_
	t0 = 0.0
	wer = wer_
	plan = plan_
	baum = baum_
	gesagt = 0
	hieb = 0
	kam = false
	ruf = 0.0
	if headless or not node.visible:
		return
	if ph in ["druck", ""]:
		_weg()
	if ph == "druck":
		_druck_ton()
	elif ph != "":
		if kopie.is_empty():
			_kopie_neu(wo(SCHLITZ + Vector3(0.9, 0, 0)))
		if ph == "arbeit":
			sagt(kopie, 2.4, tr(LEIHT.pick_random()), 2.6)
		elif ph == "plan":
			sagt(kopie, 2.4, tr(WARUM.pick_random()), 3.0)
			ton("st_hmpf", kopie.n.global_position, 0.0, 1.2)
		elif ph == "heim":
			_falten()


func _weg() -> void:
	if not kopie.is_empty() and is_instance_valid(kopie.n):
		kopie.n.queue_free()
	kopie = {}
	for d in dinge + kleine.map(func(k): return k.n):
		if is_instance_valid(d):
			d.queue_free()
	dinge.clear()
	kleine.clear()


func _figur(eltern: Node3D, o: Vector3) -> Dictionary:
	var p = main._player(wer)
	var skin: int = p.skin if p else 0
	var f: Dictionary = FIG.bauen(main, eltern, "holz", o, 0.0, skin, "", main.look.aussehen(main._pname(wer), skin, p) if p else {})
	f.n.set_meta("darf_rein", true)
	f["ph"] = randf() * 5.0
	return f


func _kopie_neu(o: Vector3) -> void:
	kopie = _figur(main, main._flat(o))
	kopie.n.scale = Vector3(1, 1, DICK)
	kopie.n.rotation.y = node.rotation.y - PI / 2


func _druck_ton() -> void:
	ton("st_wusch", wo(GLASPLATTE), 0.0, 0.8)
	in_sek(0.55, func():
		ton("bumm", wo(GLASPLATTE), 2.0, 1.3)
		ton("st_patsch", wo(GLASPLATTE), 2.0)
		if ich_ab(node.global_position) < 10.0:
			main.local_player.shake(0.25)
		main.chips(wo(GLASPLATTE), Color(0.9, 0.9, 0.92), 16))
	for k in 3:
		in_sek(1.0 + k * 0.8, func(): ton("kamera", wo(GLASPLATTE), 0.0, 0.7 + 0.1 * k))
	in_sek(3.7, func():
		ton("boing", wo(GLASPLATTE), 0.0, 1.1)
		if wer == main._my_id():
			main.local_player.squash_t = 0.0
			main.local_player.push = -node.global_basis.z * 7.0
			main.local_player.velocity.y = 6.0)
	in_sek(4.1, func():
		ton("papier", wo(SCHLITZ), 4.0, 0.8)
		if ph == "druck":
			_blatt_raus())


## Das Blatt schiebt sich aus dem Schlitz, stellt sich hin, und die Kopie ploppt auf
func _blatt_raus() -> void:
	_kopie_neu(wo(SCHLITZ))
	var n: Node3D = kopie.n
	n.global_position = wo(Vector3(0.6, 0.62, 0))
	n.rotation = Vector3(PI / 2, node.rotation.y - PI / 2, 0)
	n.scale = Vector3(0.6, 0.6, 0.03)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", wo(Vector3(1.5, 0.62, 0)), 0.9)
	tw.tween_property(n, "global_position", wo(SCHLITZ + Vector3(0.9, -0.6, 0)), 0.4)
	tw.parallel().tween_property(n, "rotation:x", 0.0, 0.4)
	tw.tween_callback(func():
		ton("pop", n.global_position, 3.0, 0.8)
		main.chips(n.global_position + Vector3(0, 1, 0), Color(0.95, 0.95, 0.9), 16))
	tw.tween_property(n, "scale", Vector3(1, 1, DICK), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _druck_bild() -> void:
	var zu := smoothstep(0.35, 0.55, t0) - smoothstep(3.5, 3.7, t0)
	deckel.rotation.x = lerpf(1.25, -0.1 - 0.04 * sin(t0 * 40.0) * float(t0 < 3.4), zu)
	licht.visible = t0 > 0.9 and t0 < 3.4
	var u := fposmod((t0 - 0.9) / 0.8, 1.0)
	licht.position.x = lerpf(-1.05, 0.45, u if int((t0 - 0.9) / 0.8) % 2 == 0 else 1.0 - u)


## Zum Ziel gehen. true = angekommen
func _geh(f: Dictionary, ziel: Vector3, delta: float, halt := 0.1) -> bool:
	var n: Node3D = f.n
	var d := main._flat(ziel) - main._flat(n.global_position) as Vector3
	f.ph = float(f.ph) + delta * 9.0
	if d.length() <= halt:
		for b in ["bein_l", "bein_r", "arm_l", "arm_r"]:
			f[b].rotation.x = lerpf(f[b].rotation.x, 0.0, minf(1.0, delta * 9.0))
		return true
	n.global_position = main._flat(n.global_position).move_toward(main._flat(ziel), GEHT * delta) + Vector3(0, absf(sin(f.ph)) * 0.09, 0)
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 9.0))
	f.bein_l.rotation.x = sin(f.ph) * 0.75
	f.bein_r.rotation.x = -sin(f.ph) * 0.75
	f.arm_l.rotation.x = -sin(f.ph) * 0.6
	f.arm_r.rotation.x = sin(f.ph) * 0.6
	return false


func _schau_zu(f: Dictionary, o: Vector3, delta: float) -> void:
	var d: Vector3 = main._flat(o) - main._flat(f.n.global_position)
	f.n.rotation.y = lerp_angle(f.n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 7.0))


func _arbeit_bild(delta: float) -> void:
	if baum < 0 or not _geh(kopie, main.tree_pos(baum), delta, main.tree_r(baum) + 0.9):
		return
	if not kopie.has("axt"):
		kopie["axt"] = fk.teil(kopie.arm_r, "himmel", "BlattAxt", Vector3(0, -0.62, -0.1), 0.0, 0.5)
		kopie.axt.rotation.x = -1.3
	_schau_zu(kopie, main.tree_pos(baum), delta)
	var u := fposmod(t0, 0.75) / 0.75
	kopie.arm_r.rotation.x = 2.6 - 2.2 * smoothstep(0.55, 0.75, u) + 2.2 * smoothstep(0.8, 1.0, u) * 0.0
	kopie.k.rotation.y = 0.4 - 0.8 * smoothstep(0.55, 0.75, u)
	if int(t0 / 0.75) != hieb:
		hieb = int(t0 / 0.75)
		var o: Vector3 = main.tree_pos(baum) + (kopie.n.global_position - main.tree_pos(baum)).normalized() * main.tree_r(baum) + Vector3(0, 1.1, 0)
		ton("papier", o, 0.0, 1.4)
		main.chips(o, Color(0.8, 0.62, 0.4), 8)
		main.wobble_tree(baum)


# ---------------------------------------------------------------- Eigene Pläne

func _plan_bild(delta: float) -> void:
	kopie.k.rotation.y = 0.0
	if kopie.has("axt"):
		kopie.axt.queue_free()     # die lässt sie einfach fallen
		kopie.erase("axt")
		ton("klack", kopie.n.global_position)
	var o := wo(PLAN_ORT)
	if not kam:
		if _geh(kopie, o, delta, 0.15):
			kam = true
			_aufbau()
		return
	var lp: Vector3 = main.local_player.global_position
	var arme := Vector2(0.0, 0.0)
	match plan:
		"sonne":
			kopie.n.global_position = o + Vector3(0, 0.38, 0)
			kopie.n.rotation = Vector3(0.95, node.rotation.y, 0)
			kopie.bein_l.rotation.x = 0.55
			kopie.bein_r.rotation.x = 0.35 + 0.15 * sin(uhr * 2.0)
			arme = Vector2(2.9, 2.9)
		"limo":
			_schau_zu(kopie, wo(PLAN_ORT + Vector3(0, 0, -3)), delta)
			arme = Vector2(1.2, 1.3 + 0.8 * absf(sin(uhr * 3.0)))
		"demo":
			var w := uhr * 1.1
			_geh(kopie, wo(PLAN_ORT + Vector3(cos(w) * 1.3, 0, sin(w) * 1.3)), delta, 0.05)
			arme = Vector2(2.5 + 0.4 * sin(uhr * 9.0), 2.6 + 0.3 * sin(uhr * 7.0))
		"chef":
			_schau_zu(kopie, wo(PLAN_ORT + Vector3(0, 0, -3)), delta)
			arme = Vector2(1.2 + 0.25 * sin(uhr * 17.0), 1.2 - 0.25 * sin(uhr * 17.0))
		"tanz":
			var s := sin(uhr * 7.0)
			kopie.n.global_position = o + node.global_basis.x * s * 0.5 + Vector3(0, absf(sin(uhr * 7.0)) * 0.2, 0)
			kopie.n.rotation.y = node.rotation.y + (TAU * fmod(uhr, 1.0) if fmod(uhr, 5.0) < 1.0 else 0.4 * s)
			kopie.bein_l.rotation.x = 0.7 * s
			kopie.bein_r.rotation.x = -0.7 * s
			arme = Vector2(1.6 + 1.3 * s, 1.6 - 1.3 * s)
		"kopie":
			_schau_zu(kopie, lp, delta)
			arme = Vector2(0.2, 1.9 + 0.4 * sin(uhr * 6.0))
			for i in kleine.size():
				kleine[i].arm_l.rotation.x = 1.9 + 0.5 * sin(uhr * 8.0 + i)
				kleine[i].k.position.y = 0.12 * absf(sin(uhr * 5.0 + i * 1.3))
	kopie.arm_l.rotation.x = lerpf(kopie.arm_l.rotation.x, arme.x, minf(1.0, delta * 9.0))
	kopie.arm_r.rotation.x = lerpf(kopie.arm_r.rotation.x, arme.y, minf(1.0, delta * 9.0))
	ruf -= delta
	if ruf < 0.0:
		ruf = randf_range(7.0, 11.0)
		if gesagt == 0:
			sagt(kopie, 2.4, tr(REDET[plan][0][0]), 3.6)
		if plan == "tanz" and ich_ab(o) < 5.0:   # wer danebensteht, muss mit
			pose_an(main._my_id(), 3.0, func(p, t: float):
				p.arm_l.rotation.x = 1.6 + 1.3 * sin(t * 7.0)
				p.arm_r.rotation.x = 1.6 - 1.3 * sin(t * 7.0))
	if plan == "tanz" and int(uhr * 2.2) != int((uhr - delta) * 2.2):
		ton("marimba", o, -6.0, pow(2.0, [0, 4, 7, 4, 5, 9, 7, 2][int(uhr * 2.2) % 8] / 12.0))


## Der Plan braucht Zubehör
func _aufbau() -> void:
	var g := Node3D.new()
	main.add_child(g)
	g.global_position = wo(PLAN_ORT)
	g.rotation.y = node.rotation.y
	g.set_meta("darf_rein", true)
	dinge.append(g)
	ton("pop", g.global_position, 0.0, 0.9)
	match plan:
		"sonne":
			neu219("KoLiege", g)
		"limo":
			neu219("KoStand", g, Vector3(0, 0, -0.35))
		"chef":
			neu219("KoKarton", g, Vector3(0, 0, -0.75))
		"demo":
			var s := neu219("KoDemo", kopie.arm_r, Vector3(0, -0.6, 0))
			s.rotation.x = -2.6
			var l: Label3D = fk.schild(s, "MEHR PAUSE!", Vector3(0, 1.25, -0.06), 30, Color(0.75, 0.12, 0.08))
			l.double_sided = true
		"kopie":
			for i in 3:
				var f := _figur(main, wo(PLAN_ORT + Vector3(1.0 + i * 0.85, 0, 0.1)))
				f.n.rotation.y = node.rotation.y
				var gr := 0.72 * pow(0.68, i)
				f.n.scale = Vector3.ONE * 0.01
				var tw := (f.n as Node3D).create_tween()
				tw.tween_interval(0.5 * i)
				tw.tween_callback(func(): ton("kamera", f.n.global_position, 0.0, 1.0 + 0.25 * i))
				tw.tween_property(f.n, "scale", Vector3(gr, gr, gr * DICK), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				kleine.append(f)
	plopp(g, 1.0, 0.4)


@rpc("authority", "call_local", "reliable")
func sag_fx(i: int) -> void:
	gesagt = i + 1
	if headless or kopie.is_empty() or i > 2 or not REDET.has(plan):
		return
	sagt(kopie, 2.4, tr(REDET[plan][1][i]), 4.2)
	ton(["st_ohh", "st_kicher", "st_hmpf"][i], kopie.n.global_position, 0.0, 1.2)
	huepf(kopie.k, 0.15)


## Sie faltet sich zum Papierflieger und fliegt eine Runde ins Fach
func _falten() -> void:
	var o: Vector3 = main._flat(kopie.n.global_position)
	var n: Node3D = kopie.n
	ton("papier", o, 4.0, 1.2)
	for k in 3:
		in_sek(0.25 * k, func(): ton("ritsch", o, -4.0, 1.2 + 0.2 * k))
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(0.5, 1.0, 0.05), 0.25)
	tw.tween_property(n, "scale", Vector3(0.5, 0.2, 0.05), 0.25)
	tw.tween_callback(func():
		n.visible = false
		for d in dinge + kleine.map(func(k): return k.n):
			if is_instance_valid(d):
				fort(d)
		var b := neu219("KoFlieger", main, Vector3.ZERO, 1.4)
		dinge.append(b)
		b.set_meta("darf_rein", true)
		ton("wusch", o, 2.0, 1.3)
		var ziel := wo(SCHLITZ)
		var mitte := wo(Vector3(0, 0, 0))
		var war := [o + Vector3(0, 1.0, 0)]
		b.global_position = war[0]
		b.create_tween().tween_method(func(t: float):
			var a := lerpf(atan2(o.z - mitte.z, o.x - mitte.x), atan2(ziel.z - mitte.z, ziel.x - mitte.x) + TAU, t)
			var r := lerpf(Vector2(o.x - mitte.x, o.z - mitte.z).length(), 1.75, t)
			var p := Vector3(mitte.x + cos(a) * r, lerpf(1.0, 0.6, t) + sin(t * PI) * 2.0, mitte.z + sin(a) * r)
			if p.distance_to(war[0]) > 0.02:
				b.look_at_from_position(p, p + (p - war[0]))
			war[0] = p, 0.0, 1.0, 2.6)
		in_sek(2.7, func():
			ton("klack", ziel, 2.0)
			main.chips(ziel, Color(0.95, 0.95, 0.9), 8)
			if is_instance_valid(b):
				b.queue_free()))


## Alle sechs Pläne gesehen: Papierstau
@rpc("authority", "call_local", "reliable")
func stau_fx() -> void:
	if headless or not node.visible or ich_ab(node.global_position) > 50.0:
		return
	main.play_fanfare()
	for k in 14:
		in_sek(k * 0.16, func():
			ton("papier", wo(SCHLITZ), 0.0, randf_range(0.8, 1.4))
			deckel.rotation.x = 1.25 if k % 2 == 1 else 0.5
			var b := neu219("KoBlatt", main, Vector3.ZERO, 0.8)
			b.set_meta("darf_rein", true)
			b.rotation = Vector3(randf(), randf() * TAU, randf())
			bogen(b, wo(GLASPLATTE), main._flat(wo(Vector3(randf_range(-4, 4), 0, randf_range(-4.5, -1.5)))) + Vector3(0, 0.05, 0), 2.6, 1.1, func():
				b.rotation = Vector3(-PI / 2, randf() * TAU, 0)
				fort(b, 6.0)))
	in_sek(2.5, func():
		main.confetti_at(wo(Vector3(0, 2.2, 0)))
		rede(deckel, 1.2, "PAPIERSTAU! Und ich war gerade so schön in Schwung.", 4.5))


# ---------------------------------------------------------------- [E]

func target(p: Vector3) -> Array:
	if not node.visible or main._flat(p).distance_to(main._flat(node.global_position)) > 8.5:
		return []
	if ph == "plan" and gesagt < 3 and not kopie.is_empty() and fk.nah(kopie.n, 3.8) and fk.schaut(kopie.n.global_position + Vector3(0, 1.0, 0), 3.8, 0.75):
		return ["red"]
	if ph == "" and fk.schaut(wo(Vector3(0, 0.9, 0)), 3.6, 0.72):
		return ["kopie"]
	return []


func prompt(t: Array) -> String:
	return "[E] Mit der Kopie reden" if t[0] == "red" else "[E] Dich auf den Kopierer legen"


func use(t: Array) -> void:
	if t[0] == "red":
		req_reden.rpc_id(1)
	else:
		req_kopie.rpc_id(1)


# ---------------------------------------------------------------- Prüfung

func selbsttest() -> Array:
	var f := []
	for p in PLAENE:
		if not REDET.has(p) or REDET[p][1].size() != 3:
			f.append("kopierer: Plan %s" % p)
	var merk := [main.prog.get("verr219"), main.prog.get("tag_limit"), main.money, main.local_player.global_position, node.visible]
	node.visible = true
	main.prog["verr219"] = {}
	main.prog["tag_limit"] = {}
	var i := _baum_suchen()
	if i >= 0 and (main.t_size[i] == 2 or main.t_state[i] != 0):
		f.append("kopierer: falscher Baum")
	for k in PLAENE.size():
		main.local_player.global_position = wo(Vector3(0, 0, -2.2))
		ms.clear()
		req_kopie()
		if ph != "druck":
			f.append("kopierer: druckt nicht")
			break
		ms.clear()
		req_kopie()                    # eine nach der anderen
		var pl := plan
		t0 = DRUCK_S + 1.0
		_host(0.0)
		if ph == "arbeit":
			ph_fx("plan", 1, pl, baum)
		main.local_player.global_position = wo(PLAN_ORT + Vector3(0, 0, -2))
		for r in 3:
			ms.clear()
			req_reden()
		if (gesehen() >> PLAENE.find(pl)) & 1 == 0:
			f.append("kopierer: Plan %s zählt nicht" % pl)
		ph_fx("", 0, "", -1)
	if _zahl() != PLAENE.size():
		f.append("kopierer: %d Pläne in sechs Kopien" % _zahl())
	for k in 2:
		var nm: String = ["verr219", "tag_limit"][k]
		if merk[k] == null:
			main.prog.erase(nm)
		else:
			main.prog[nm] = merk[k]
	main.money = merk[2]
	main.local_player.global_position = merk[3]
	main.local_player.squash_t = 0.0
	node.visible = merk[4]
	beutel.clear()
	return f


func posen() -> void:
	var stelle := func(o: Vector3, nach: Vector3):
		main.unlocked_zone = maxi(int(main.unlocked_zone), 3)
		main.day_time = 0.45
		for i in 60:
			if node.visible:
				break
			await get_tree().create_timer(0.25).timeout
		main._pose(wo(o), wo(nach), 0.0)
	main.shot_posen.append(["kopierer_leer", func():
		await stelle.call(Vector3(1.2, 0.1, -4.6), Vector3(0.2, 1.0, 0))
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["kopierer_druck", func():
		ph_fx("druck", 99, "sonne", -1)
		wer = 99
		await get_tree().create_timer(0.9).timeout])
	main.shot_posen.append(["kopierer_blatt", func(): await get_tree().create_timer(1.0).timeout])
	for p in PLAENE:
		main.shot_posen.append(["kopierer_" + p, func():
			ph_fx("", 0, "", -1)
			main._pose(wo(PLAN_ORT + Vector3(0.6, 0.1, -4.4)), wo(PLAN_ORT + Vector3(0.4, 1.0, 0)), 0.0)
			ph_fx("plan", 1, p, -1)
			kopie.n.global_position = wo(PLAN_ORT)
			await get_tree().create_timer(3.2).timeout])
	main.shot_posen.append(["kopierer_heim", func():
		ph_fx("heim", 1, "kopie", -1)
		await get_tree().create_timer(1.9).timeout
		in_sek(4.0, func(): ph_fx("", 0, "", -1))])
