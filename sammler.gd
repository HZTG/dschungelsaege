extends Node
## Helfer holen dein Holz (Adrian: "die helfer sollen richtig holz holen, auch mehrere sollen holz vom boden holen wenn ich holz fälle").
## Liegt in der Nähe eines Spielers Holz am Boden, kommen alle freien Helfer angelaufen: jeder nimmt sich eigene Stämme,
## lädt seine Karre voll und bringt sie zur nächsten Abgabe. Frei sind Träger, Fäller und alle ohne Arbeit.
## Der Host rechnet (aus main._workers_tick), alle sehen Laufen, Aufheben und Karre.

const LIEGT := 3.0            # so lange hast du Vorsprung, ein Stamm selbst aufzuheben
const GEWORFEN := 20.0        # [Q] geworfene Stämme sind für Freunde, erst danach sammeln Helfer sie ein
const REICH := 45.0           # so weit um einen Spieler herum
const HERAN := 26.0           # wer weit weg ist, kommt aus dieser Entfernung angelaufen
const LAUF := 8.0
const LADUNG := 5             # so viele Stämme passen in eine Karre (dazu Level / 2)
const WEG := 50.0             # sieht ihn keiner mehr, ist er mit der Karre schon da
const LOHN := 0.5             # selbst getragen bringt es mehr: Helfer bleiben eine Hilfe
const AUFHEBEN := 0.3
const FREI := ["", "traeger", "faeller"]

var main: Node
var headless := DisplayServer.get_name() == "headless"
var seit := {}                # Stamm -> liegt so lange (Sekunden)
var offen: Array = []         # Stämme, die gerade geholt werden dürfen
var acc := 0.0
var gesagt := false


func _process(delta: float) -> void:
	if main == null or not main.in_game or multiplayer.multiplayer_peer == null or not multiplayer.is_server():
		return
	acc += delta
	if acc >= 0.4:
		suchen(acc)
		acc = 0.0


func suchen(dt: float) -> void:
	for id in seit.keys():
		if not main.drops.has(id):
			seit.erase(id)
	offen.clear()
	if main.prog.get("hw", []).is_empty():
		return
	var orte: Array = main.players_node.get_children().map(func(p): return main._flat(p.global_position))
	for id in main.drops:
		var d: Dictionary = main.drops[id]
		if d.type != "holz":
			continue
		seit[id] = float(seit.get(id, 0.0)) + dt
		var ort: Vector3 = main._flat(d.node.position)
		if seit[id] >= (GEWORFEN if d.has("von") else LIEGT) and orte.any(func(o): return o.distance_to(ort) < REICH):
			offen.append(id)


func _kann(k: int, w: Dictionary, hw: Dictionary) -> bool:
	return not int(w.state) in [3, 8] and (int(w.state) != 7 or w.has("samm")) and not main.hmarkt.traeger.has(k) and not hw.has("exp") \
			and main.hw_job(hw) in FREI and not main._hw_wants_rest(hw)


## Nächster Stamm, den kein anderer Helfer schon holt
func _naechster(w: Dictionary, weit: float) -> int:
	var vergeben := {}
	for x in main.workers:
		if x.has("samm") and not is_same(x, w):
			vergeben[int(x.samm.ziel)] = true
	var best := -1
	var bd := weit
	for id in offen:
		if vergeben.has(id) or not main.drops.has(id):
			continue
		var d: float = main._flat(main.drops[id].node.position).distance_to(main._flat(w.pos))
		if d < bd:
			bd = d
			best = id
	return best


## Host, aus main._workers_tick. true = der Helfer ist hier beschäftigt
func tick(k: int, w: Dictionary, hw: Dictionary, delta: float) -> bool:
	if not w.has("samm"):
		if offen.is_empty() or not _kann(k, w, hw):
			return false
		var erster := _naechster(w, INF)
		if erster < 0:
			return false
		w.samm = {"ziel": erster, "holz": [], "t": 0.0}
		w.erase("tz")
		if not gesagt:
			gesagt = true
			main.notify.rpc("Deine Helfer kommen und sammeln das Holz vom Boden ein.")
	elif main.hmarkt.traeger.has(k) or hw.has("exp"):  # hochgehoben oder weggeschickt: Ladung kommt trotzdem an
		_abliefern(k, w, hw)
		return false
	var s: Dictionary = w.samm
	if int(s.ziel) == -2:
		_bringen(k, w, hw, delta)
		return true
	if not main.drops.has(int(s.ziel)):  # jemand war schneller
		_weiter(w, hw)
		return true
	var ort: Vector3 = main._flat(main.drops[int(s.ziel)].node.position)
	if main._flat(w.pos).distance_to(ort) > HERAN + 10.0:
		if not s.has("heim"):
			s.heim = w.pos  # sonst müsste er vom fernen Spieler minutenlang zu seinem Posten zurücklaufen
		w.pos = ort + (main._flat(main.FIRE_POS) - ort).limit_length(HERAN) + Vector3(sin(k * 2.4), 0, cos(k * 2.4)) * 3.0
	w.state = 6
	if not main._worker_walk(w, ort, delta, LAUF):
		return true
	s.t += delta
	if s.t < AUFHEBEN:
		return true
	s.t = 0.0
	var id := int(s.ziel)
	s.holz.append([int(main.drop_zone.get(id, 1)), float(main.drop_val.get(id, 10.0))])
	main.drop_val.erase(id)
	main.drop_zone.erase(id)
	main.guete.drop_q.erase(id)
	offen.erase(id)
	seit.erase(id)
	nehmen_fx.rpc(id, k)
	_weiter(w, hw)
	return true


## Noch Platz in der Karre und Holz in der Nähe? Sonst ab zur Abgabe
func _weiter(w: Dictionary, hw: Dictionary) -> void:
	var s: Dictionary = w.samm
	s.ziel = _naechster(w, 25.0) if s.holz.size() < LADUNG + main.hw_lvl(hw) / 2 else -1
	if int(s.ziel) >= 0:
		return
	if s.holz.is_empty():
		_fertig(w)
		return
	s.ziel = -2
	s.hin = main._hw_delivery(w.pos)


func _bringen(k: int, w: Dictionary, hw: Dictionary, delta: float) -> void:
	w.state = 7
	var allein: bool = not main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(main._flat(w.pos)) < WEG)
	if main._worker_walk(w, w.samm.hin, delta, LAUF) or allein:
		var heim: Vector3 = w.samm.get("heim", w.pos) if allein else w.pos
		_abliefern(k, w, hw)
		w.pos = heim


func _abliefern(k: int, w: Dictionary, hw: Dictionary) -> void:
	var s: Dictionary = w.samm
	if not s.holz.is_empty():
		var wert := 0.0
		for h in s.holz:
			wert += float(h[1])
		var ort: Vector3 = s.get("hin", main._hw_delivery(w.pos))
		var geld: float = main.holzhof.ankunft(1, s.holz.size(), wert * LOHN * main.mill_mult() * main.money_mult(), "helfer", ort)
		print("MP sammler.gd:153 ", main.money)
		main.money += geld
		main.post_fx.rpc(ort, geld)
		main._hw_work(k, hw)
	_fertig(w)


func _fertig(w: Dictionary) -> void:
	w.erase("samm")
	w.state = 0
	w.t = 0.0


## Der Stamm hüpft in die Karre vom Helfer (nicht in den Rucksack vom Spieler daneben)
@rpc("authority", "call_local", "reliable")
func nehmen_fx(id: int, k: int) -> void:
	if not main.drops.has(id):
		return
	var n: Node3D = main.drops[id].node
	main.drops.erase(id)
	if headless or k >= main.worker_vis.size():
		n.queue_free()
		return
	for tw in n.get_meta("tw", []):
		if tw is Tween and tw.is_valid():
			tw.kill()
	var von := n.global_position
	var helfer: Node3D = main.worker_vis[k].node
	var t := n.create_tween()
	t.tween_method(func(u: float):
		if is_instance_valid(helfer):
			n.global_position = von.lerp(helfer.global_position + Vector3(0, 0.8, 0), u) + Vector3(0, sin(u * PI) * 0.8, 0), 0.0, 1.0, 0.28)
	t.parallel().tween_property(n, "scale", n.scale * 0.5, 0.28)
	t.tween_callback(n.queue_free)
	main.play_sfx("holzblock", von, -8.0, 1.1)


# ---------------------------------------------------------------- Prüfen (--selftest)

func selbsttest() -> Array:
	var f := []
	var lp: Node3D = main.local_player
	var war := [lp.global_position, main.prog.get("hw", []).duplicate(true), main.workers.duplicate(true), main.money, main.day_time]
	var ort: Vector3 = main._flat(main._at_q(0.9, (main.ZR[0] + main.ZR[1]) * 0.5 + 12.0))
	lp.global_position = ort + Vector3(0, 0.3, 0)
	main.day_time = 0.4
	main.prog.hw = []
	main.workers = []
	for k in 3:
		main.prog.hw.append({"n": "Sammler%d" % k, "k": 0, "xp": 0.0, "mood": 100.0, "task": "", "tr": "flink"})
		main.workers.append({"kind": 0, "pos": main._flat(main.FIRE_POS), "yaw": 0.0, "state": 4, "tree": -1, "t": 0.0, "sector": 0.0, "drop": -1})
	var ids := []
	for i in 12:
		ids.append(main.next_drop_id)
		main._server_spawn_drop(ort + Vector3(cos(i * 0.52), 0, sin(i * 0.52)) * 9.0, "holz", 10.0, 1)
	suchen(0.1)
	if ids.any(func(x): return x in offen):
		f.append("sammler: Stamm wird sofort weggeschnappt")
	suchen(LIEGT)
	var dabei := {}
	for i in 900:
		for k in 3:
			tick(k, main.workers[k], main.prog.hw[k], 0.1)
			if main.workers[k].has("samm") and not main.workers[k].samm.holz.is_empty():
				dabei[k] = true
	if dabei.size() < 3:
		f.append("sammler: nur %d von 3 Helfern sammeln" % dabei.size())
	if ids.any(func(x): return main.drops.has(x)):
		f.append("sammler: Holz bleibt liegen")
	if main.money <= war[3] and not bool(main.holzhof.hof().lager):
		f.append("sammler: kein Geld für das Holz")
	if main.workers.any(func(w): return w.has("samm")):
		f.append("sammler: Helfer wird nicht fertig")
	if main.workers.any(func(w): return main._flat(w.pos).distance_to(ort) >= WEG and main._flat(w.pos).distance_to(main._flat(main.FIRE_POS)) > 1.0):
		f.append("sammler: Helfer steht nach dem Bringen allein in der Ferne")
	lp.global_position = war[0]
	main.prog.hw = war[1]
	main.workers = war[2]
	print("MP sammler.gd:230 ", main.money)
	main.money = war[3]
	main.day_time = war[4]
	offen.clear()
	return f
