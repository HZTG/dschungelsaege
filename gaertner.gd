extends "res://wald216.gd"
## Update 216: der Gärtner im Labyrinth (verb_labyrinth.gd, Zone 10). Gustav hat es selbst gepflanzt und findet nicht mehr hinaus. Er irrt durch die
## Gänge und schimpft mit den Hecken. Sprich ihn an, dann läuft er dir nach. Führst du ihn vorne zum Tor hinaus, wirft er vor Freude den Hut in die Luft.
## Jede Woche wächst das Labyrinth neu, dann hat er sich wieder verlaufen. Er läuft genau auf deiner Spur, so geht er nie durch eine Hecke.
## Host: Ort und Spur, alle 0,2 s an alle. Stand: prog.wald216.gaertner {w: Woche + 1, n: wie oft gerettet}

const LABY := 8
const LAB := preload("res://verb_labyrinth.gd").Labyrinth
const NAH := 24.0
const IRRT := ["Links? Rechts? Geradeaus? Ich habe es doch selbst gepflanzt!", "An dieser Hecke war ich schon. Hallo, Hecke!", "Mein Mittagessen steht draußen. Seit Dienstag.", "Der Plan ist in meiner Hose. Die Hose ist zu Hause.",
	"Wer baut denn so etwas? Ach ja. Ich.", "Ich frage die Hecke. Die Hecke sagt: hm."]
const FOLGT := ["Du kennst den Weg? Ich gehe dicht hinter dir!", "Nicht so schnell! Ich gieße unterwegs.", "Hier riecht es nach draußen. Oder nach mir.", "Ich war nie verirrt. Ich habe nur kontrolliert."]
const FREI := "Der HIMMEL! Er ist noch da! Ich gehe nie wieder hinein. Bis Montag."

var lokal := Vector3.ZERO      # Ort im Labyrinth
var ziel_ := Vector3.ZERO
var her := Vector2i(-1, -1)
var hin_ := Vector2i(4, 8)
var folgt := 0                 # Spieler, dem er nachläuft
var spur: Array = []
var frei_t := -1.0
var send_t := 0.0
var rede_t := 4.0
var fig := {}
var da := false
var soll := Vector3.ZERO
var plan := {}
var plan_w := -1


func lab() -> Node:
	return main.draussen.verborgen.dinge[LABY]


func woche() -> int:
	return int(main.prog.get("verb", {}).get("x", {}).get(str(lab().z), 0)) / 16


func gerettet() -> bool:
	return int(stand("gaertner").get("w", 0)) == woche() + 1


func weltlich(p: Vector3) -> Vector3:
	return lab().xf() * p


func _neu_() -> void:
	plan_w = woche()
	plan = LAB.plane(plan_w)
	hin_ = plan.enden.back() if not plan.enden.is_empty() else Vector2i(0, 0)
	her = Vector2i(-1, -1)
	lokal = LAB.feld(hin_)
	ziel_ = lokal
	folgt = 0
	spur = []
	frei_t = -1.0


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null or not main.draussen.verborgen.offen(LABY):
		return
	uhr += delta
	if multiplayer.is_server():
		_host(delta)
	if da and not headless and main._flat(main.local_player.global_position).distance_to(main._flat(weltlich(Vector3.ZERO))) < 70.0:
		_bild(delta)
	elif not fig.is_empty():
		_ab()


func _host(delta: float) -> void:
	var m := weltlich(Vector3.ZERO)
	if not main.players_node.get_children().any(func(p): return p.global_position.distance_to(m) < NAH):
		if da and frei_t < 0.0 and folgt != 0:
			folgt = 0
		return
	if plan_w != woche():
		_neu_()
	if gerettet() and frei_t < 0.0:
		if da:
			ort_fx.rpc(Vector3.ZERO, 0, false)
		return
	if frei_t >= 0.0:
		frei_t += delta
		if frei_t > 12.0:
			frei_t = -1.0
			return
	elif folgt != 0:
		_folgen(delta)
	else:
		_irren(delta)
	send_t -= delta
	if send_t <= 0.0:
		send_t = 0.2
		ort_fx.rpc(lokal, folgt, true)
	rede_t -= delta
	if rede_t <= 0.0 and frei_t < 0.0:
		rede_t = randf_range(8.0, 12.0)
		sag_fx.rpc(1 if folgt else 0, randi() % 12)


func _irren(delta: float) -> void:
	lokal = lokal.move_toward(ziel_, 1.3 * delta)
	if lokal.distance_to(ziel_) > 0.05:
		return
	var wahl := []
	for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = hin_ + v
		if LAB._drin(n) and plan.offen.has(LAB._wand(hin_, n)) and not (absi(n.x - 4) <= 1 and absi(n.y - 4) <= 1):
			wahl.append(n)
	if wahl.is_empty():
		return
	if wahl.size() > 1:
		wahl.erase(her)
	her = hin_
	hin_ = wahl.pick_random()
	ziel_ = LAB.feld(hin_)


func _folgen(delta: float) -> void:
	var p = main._player(folgt)
	if p == null or p.global_position.distance_to(weltlich(lokal)) > 30.0:
		folgt = 0                  # allein gelassen: er irrt vom nächsten Feld aus weiter
		hin_ = Vector2i(clampi(roundi(lokal.x / LAB.FELD) + 4, 0, 8), clampi(roundi(lokal.z / LAB.FELD) + 4, 0, 8))
		ziel_ = LAB.feld(hin_)
		return
	var l: Vector3 = lab().xf().affine_inverse() * main._flat(p.global_position)
	l.y = 0.0
	if spur.is_empty() or l.distance_to(spur.back()) > 0.5:
		spur.append(l)
	if lokal.distance_to(l) > 1.5 and not spur.is_empty():
		lokal = lokal.move_toward(spur[0], (3.0 + 0.4 * spur.size()) * delta)
		if lokal.distance_to(spur[0]) < 0.1:
			spur.pop_front()
	if lokal.z < -LAB.HALB - 1.6 or absf(lokal.x) > LAB.HALB + 1.0 or lokal.z > LAB.HALB + 1.0:
		_retten(folgt)


func _retten(s: int) -> void:
	frei_t = 0.0
	folgt = 0
	merke("gaertner", "w", woche() + 1)
	merke("gaertner", "n", int(stand("gaertner").get("n", 0)) + 1)
	lohn(s, "gaertner", 1, 12.0, "honig", 2, "Gustav schenkt dir sein Pausenbrot. Es ist Honig. Nur Honig.")
	main._send_team(0, "%s hat Gustav aus seinem eigenen Labyrinth gerettet!" % main._pname(s))
	frei_fx.rpc()


@rpc("any_peer", "call_local", "reliable")
func req_folgen() -> void:
	var s: int = main._sender()
	if not da or gerettet() or frei_t >= 0.0 or not darf(s, weltlich(lokal), 5.0, 400):
		return
	if folgt == s:
		folgt = 0
		hin_ = Vector2i(clampi(roundi(lokal.x / LAB.FELD) + 4, 0, 8), clampi(roundi(lokal.z / LAB.FELD) + 4, 0, 8))
		ziel_ = LAB.feld(hin_)
		return
	folgt = s
	spur = []
	rede_t = 9.0
	sag_fx.rpc(1, 0)


@rpc("authority", "call_local", "unreliable_ordered")
func ort_fx(o: Vector3, f: int, an: bool) -> void:
	soll = o
	da = an
	if not multiplayer.is_server():
		folgt = f


@rpc("authority", "call_local", "reliable")
func sag_fx(art: int, i: int) -> void:
	if fig.is_empty():
		return
	sagt(fig, 2.5, (FOLGT if art else IRRT)[i % (4 if art else IRRT.size())], 4.0)
	main.play_sfx("grunz", fig.n.global_position + Vector3(0, 1.5, 0), -4.0, 1.2)


@rpc("authority", "call_local", "reliable")
func frei_fx() -> void:
	if fig.is_empty():
		return
	var o: Vector3 = fig.n.global_position
	fig["frei"] = uhr
	sagt(fig, 2.7, FREI, 6.0)
	main.play_sfx("fanfare", o, 0.0)
	main.play_sfx("applaus", o, -2.0)
	main.confetti_at(o + Vector3(0, 2.4, 0))


func _ab() -> void:
	if fig.has("n") and is_instance_valid(fig.n):
		fig.n.queue_free()
	fig = {}


func _bild(delta: float) -> void:
	if fig.is_empty():
		fig = FIG.bauen(main, main, "holz", Vector3.ZERO, 0.0, 5, "Hut_pflanzer")
		fig.n.name = "GaertnerGustav"
		main.laufregel.dazu(fig.n, 1.3)
		fig.n.global_position = weltlich(soll)
		fig["s"] = 0.0
		var sch := ding("HeckenSchere", fig.arm_r, Vector3(0, -0.6, -0.1), 0.8)
		sch.rotation.x = -0.4
	var n: Node3D = fig.n
	var hin := weltlich(soll)
	var v := hin - n.global_position
	n.global_position = n.global_position.lerp(hin, minf(1.0, delta * 7.0)) if v.length() < 6.0 else hin
	var geht := clampf(v.length() * 5.0, 0.0, 1.0)
	fig.s += delta * 9.0 * geht
	if geht > 0.15:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 8.0))
	if fig.get("bein_l"):
		fig.bein_l.rotation.x = 0.55 * sin(fig.s) * geht
		fig.bein_r.rotation.x = -0.55 * sin(fig.s) * geht
	fig.kopf.rotation.y = (0.9 * sin(uhr * 2.2)) if folgt == 0 else 0.0
	var jubel: bool = fig.has("frei") and uhr - fig.frei < 8.0
	fig.arm_l.rotation.x = 2.7 + 0.3 * sin(uhr * 9.0) if jubel else -0.4 * sin(fig.s) * geht
	fig.k.position.y = 0.35 * absf(sin(uhr * 6.0)) if jubel else 0.0
	if fig.get("hut") and jubel:
		fig.hut.position.y = 0.6 + 1.6 * absf(sin(uhr * 2.0))


func target(_p: Vector3) -> Array:
	if fig.is_empty() or fig.has("frei") or not fk.schaut(fig.n.global_position + Vector3(0, 1.4, 0), 3.4, 0.75):
		return []
	return ["gustav"]


func prompt(_t: Array) -> String:
	return "[E] Hier warten lassen" if folgt == main._my_id() else "[E] Gustav hinausführen"


func use(_t: Array) -> void:
	req_folgen.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("wald216", {}).duplicate(true), main.money, main.inv.duplicate(true), main.local_player.global_position, main.unlocked_zone, main.prog.get("tag_limit")]
	main.unlocked_zone = main.MAX_ZONE
	main.prog["wald216"] = {}
	_neu_()
	main.local_player.global_position = weltlich(lokal) + Vector3(0, 0.2, 0)
	for i in 100:
		_host(0.1)
		if absf(lokal.x) > LAB.HALB or absf(lokal.z) > LAB.HALB:
			f.append("gaertner läuft aus den Gängen")
			break
	da = true
	ms.clear()
	main.local_player.global_position = weltlich(lokal) + Vector3(0, 0.2, 0)
	req_folgen()
	if folgt == 0:
		f.append("gaertner folgt nicht")
	var ziele := [lokal, Vector3(0, 0, -LAB.HALB - 4.0)]
	for i in 200:
		main.local_player.global_position = weltlich(ziele[0].lerp(ziele[1], minf(1.0, i / 120.0))) + Vector3(0, 0.2, 0)
		_host(0.1)
	if not gerettet():
		f.append("gaertner kommt nicht hinaus %s" % lokal)
	frei_t = -1.0
	da = false
	folgt = 0
	plan_w = -1
	main.prog["wald216"] = alt[0]
	main.money = alt[1]
	main.inv = alt[2]
	main.local_player.global_position = alt[3]
	main.unlocked_zone = alt[4]
	main.prog.erase("tag_limit")
	if alt[5] != null:
		main.prog["tag_limit"] = alt[5]
	return f


func posen() -> void:
	main.shot_posen.append(["gaertner", func():
		main.unlocked_zone = maxi(10, main.unlocked_zone)
		main.day_time = 0.45
		main.draussen.klima.force = "trocken"
		main._pose(weltlich(Vector3(0, 0, -LAB.HALB - 5.5)), weltlich(Vector3(0, 0, -LAB.HALB)), 0.0)
		set_process(false)
		await get_tree().create_timer(1.5).timeout
		da = true
		soll = Vector3(0.3, 0, -LAB.HALB - 1.6)
		_bild(0.1)
		sag_fx(0, 4)
		fig.n.rotation.y = lab().xf().basis.get_euler().y
		await get_tree().create_timer(0.6).timeout])
