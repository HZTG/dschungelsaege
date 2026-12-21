extends Node
## Update 77 (Adrian: "helfer huette ganz raus mach das mit dem shabti prinzip"):
## Statt Helfer-Stufen zu kaufen stehen am Helfer-Markt drei Bewerber mit Namen, Art und Eigenschaft.
## Neu wuerfeln kostet etwas, alle 5 Minuten kommen von selbst neue. Die Crew hat begrenzte Plaetze
## (3, kaufbar bis 8), jeder Helfer arbeitet sichtbar und kann einen Posten bekommen oder entlassen werden.
## Daten (Host): prog.hw = Crew [{n, xp, mood, task, tr, k, post?}], prog.crew_n Plaetze,
## prog.bew = 3 Bewerber [{k, n, tr, gold}], prog.bew_t Zeit der letzten Bewerber, prog.crew_v Migration.

var main: Node

const START_PLAETZE := 3
const PLATZ_PREIS := [0, 0, 0, 1500.0, 25000.0, 400000.0, 6000000.0, 120000000.0]  # Preis fuer Platz Nr. i+1
const NEU_ALLE := 300.0
const GOLD_CHANCE := 0.08
const GOLD_XP := 27.0  # Level 3

var nodes: Array = []
var bew_key := ""
var figs: Array = []   # [Node3D, Label3D, yaw, Wurzel, Start (lokal), Weg 0..1]
var glocke := Vector3.INF
var glocke_lb: Label3D
var alt_bew: Array = []  # Update 106: wer neu ist, kommt ins Camp gelaufen
var gebaut := false
var t := 0.0
var acc := 0.0


func _process(delta: float) -> void:
	if not main.in_game:
		return
	t += delta
	acc += delta
	if acc >= 2.0:
		acc = 0.0
		if multiplayer.is_server():
			fix()
			if Time.get_unix_time_from_system() - float(main.prog.get("bew_t", 0.0)) > NEU_ALLE:
				roll()
				main.sync_prog.rpc(main.prog)
	var stn = main.station_nodes.get("huette")
	var key := str(main.prog.get("bew", [])) + (str(stn.global_position.round()) if stn else "-")  # Update 84: auch neu aufstellen, wenn der Stand verschoben wurde
	if key != bew_key:
		bew_key = key
		_bauen()
	var ziel: Array = target(main.local_player.global_position) if main.local_player else []
	for i in figs.size():
		var f: Node3D = figs[i][0]
		var nah: bool = ziel.size() > 2 and int(ziel[2]) == i  # Update 85: der angeschaute Bewerber winkt
		var weg: float = figs[i][5]
		if weg < 1.0:  # Update 106: neuer Bewerber läuft ins Camp zu seinem Podest
			weg = minf(1.0, weg + delta / 6.0)
			figs[i][5] = weg
			var von: Vector3 = figs[i][4]
			var fh: Node3D = f.get_parent()
			fh.position = von.lerp(Vector3(0, 0.22, 0), weg)
			f.position.y = absf(sin(t * 9.0 + i)) * 0.15
			f.rotation.y = atan2(von.x, von.z)  # Blick in Laufrichtung
			(figs[i][1] as Label3D).visible = false
			continue
		(figs[i][1] as Label3D).visible = nah or main.helfer2.zeig(f.global_position + Vector3(0, 2.0, 0))  # Update 106: Schild nur beim Hinschauen
		# Update 84: wer vor einem Bewerber steht, sieht ihn winken und huepfen, dann weiss man, wen [E] einstellt
		f.position.y = absf(sin(t * (6.0 if nah else 2.2) + i)) * (0.25 if nah else 0.08)
		f.rotation.y = (sin(t * 5.0) * 0.4 if nah else sin(t * 0.7 + i * 2.0) * 0.25) + float(figs[i][2])
	if glocke_lb:
		glocke_lb.visible = main.helfer2.zeig(glocke + Vector3(0, 2.0, 0))


## Host: alte Spielstaende (Helfer-Stufen) werden zur Crew. Mehr als 8 gibt es nicht, der Rest wird erstattet.
func fix() -> void:
	if int(main.prog.get("crew_v", 0)) >= 1:
		return
	var old: Array = main._worker_kinds_alt()
	var refund := 0.0
	for i in main.HELPERS.size():
		var keep := old.count(i)
		for j in range(keep, int(main.helpers[i])):
			refund += main.HELPERS[i].price * pow(1.22, j)
	if not main.prog.has("hw"):
		main.prog.hw = []
	var hw: Array = main.prog.hw
	main._hw_ensure(old.size())
	hw.resize(old.size())
	for i in old.size():
		hw[i].k = int(old[i])
	main.prog.crew_n = maxi(START_PLAETZE, hw.size())
	main.prog.crew_v = 1
	if refund > 0.0:
		main.money += refund
		main.notify.rpc("Die Helfer-Hütte ist jetzt der Helfer-Markt! Zu viele Helfer: %s Geld zurück." % main.fmt(refund))
	sync_helpers()
	if main.prog.get("bew", []).is_empty():
		roll()
	main._send_team(0, "")


func plaetze() -> int:
	return int(main.prog.get("crew_n", START_PLAETZE))


func crew() -> Array:
	return main.prog.get("hw", [])


func sync_helpers() -> void:
	var h := [0, 0, 0, 0, 0, 0, 0, 0]
	for m in crew():
		h[clampi(int(m.get("k", 0)), 0, 7)] += 1
	main.helpers = h


func top_kind() -> int:
	return clampi(int(main.unlocked_zone) / 3, 0, main.HELPERS.size() - 1)


func roll() -> void:
	var out := []
	var top := top_kind()
	for i in 3:
		var k := randi_range(maxi(0, top - 2), top)
		if i == 0:
			k = top  # einer ist immer von der besten Art
		out.append({"k": k, "n": main.HELFER_NAMEN[randi() % main.HELFER_NAMEN.size()],
			"tr": main.HW_TRAITS.keys()[randi() % main.HW_TRAITS.size()], "gold": randf() < GOLD_CHANCE})
	main.prog.bew = out
	main.prog.bew_t = Time.get_unix_time_from_system()


func preis(c: Dictionary) -> float:
	var k := int(c.k)
	return main.HELPERS[k].price * pow(1.22, int(main.helpers[k])) * main.geld_s() * (1.6 if bool(c.get("gold", false)) else 1.0)


func gratis() -> bool:
	return str(main.prog.get("bew_gratis", "")) != main._today()


func wuerfel_preis() -> float:
	return maxf(30.0, main.zone_value(main.unlocked_zone) * 12.0)


func platz_preis() -> float:
	return PLATZ_PREIS[mini(plaetze(), PLATZ_PREIS.size() - 1)]


## Host: Bewerber einstellen
@rpc("any_peer", "call_local", "reliable")
func req_hire(i: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var bew: Array = main.prog.get("bew", [])
	if i < 0 or i >= bew.size():
		return
	if crew().size() >= plaetze():
		main._tell(s, "Die Crew ist voll (%d Plätze). Entlass jemanden oder kauf einen Platz an der Tafel." % plaetze())
		return
	var c: Dictionary = bew[i]
	var p := preis(c)
	if main.money < p:
		main._tell(s, "Nicht genug Geld! %s braucht %s." % [c.n, main.fmt(p)])
		return
	main.money -= p
	if not main.prog.has("hw"):
		main.prog.hw = []
	main.prog.hw.append({"n": c.n, "xp": GOLD_XP if bool(c.get("gold", false)) else 0.0, "mood": 100.0, "task": "faellen", "tr": c.tr, "k": int(c.k)})
	sync_helpers()
	main.book_add("helfer%d" % int(c.k))
	# Shabti-Prinzip: der Platz wird sofort neu besetzt
	var top := top_kind()
	bew[i] = {"k": randi_range(maxi(0, top - 2), top), "n": main.HELFER_NAMEN[randi() % main.HELFER_NAMEN.size()],
		"tr": main.HW_TRAITS.keys()[randi() % main.HW_TRAITS.size()], "gold": randf() < GOLD_CHANCE}
	main._send_team(0, "%s gehört jetzt zur Crew!%s" % [c.n, " Ein Gold-Bewerber, schon Level 3!" if bool(c.get("gold", false)) else ""])
	main.buy_fx.rpc("helfer%d" % int(c.k))


@rpc("any_peer", "call_local", "reliable")
func req_wuerfeln() -> void:
	if not multiplayer.is_server():
		return
	var p := 0.0 if gratis() else wuerfel_preis()
	if main.money < p:
		main._tell(main._sender(), "Neu würfeln kostet %s." % main.fmt(p))
		return
	main.money -= p
	main.prog.bew_gratis = main._today()  # Update 106: einmal am Tag gratis
	roll()
	main._send_team(0, "")
	glocke_fx.rpc()


@rpc("any_peer", "call_local", "reliable")
func req_platz() -> void:
	if not multiplayer.is_server() or plaetze() >= main.WORKER_MAX:
		return
	var p := platz_preis()
	if main.money < p:
		main._tell(main._sender(), "Ein neuer Platz kostet %s." % main.fmt(p))
		return
	main.money -= p
	main.prog.crew_n = plaetze() + 1
	main._send_team(0, "Die Crew hat jetzt %d Plätze!" % plaetze())
	main.buy_fx.rpc("dorf")


@rpc("any_peer", "call_local", "reliable")
func req_entlassen(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= crew().size():
		return
	var n: String = str(crew()[k].n)
	crew().remove_at(k)
	sync_helpers()
	main._send_team(0, "%s verabschiedet sich und winkt. Tschüss!" % n)


@rpc("authority", "call_local", "reliable")
func glocke_fx() -> void:
	main.play_sfx("klingel")


# ---------- Welt: Stand, drei Bewerber auf Podesten, Glocke ----------

func _bauen() -> void:
	for n in nodes:
		n.queue_free()
	nodes.clear()
	figs.clear()
	glocke = Vector3.INF
	var st: Node3D = main.station_nodes.get("huette")
	if st == null:
		return
	var o: Vector3 = st.global_position
	var vor: Vector3 = main._flat(-st.global_basis.z).normalized()  # Bewerber stehen vor dem Stand
	var seite := vor.cross(Vector3.UP)
	var bew: Array = main.prog.get("bew", [])
	for i in bew.size():
		var c: Dictionary = bew[i]
		# Update 84 (Adrian: "steht nicht ordentlich"): Bewerber in einer Reihe NEBEN dem Stand statt davor
		# Update 85 (Adrian: "der helfermarkt steht im weg"): weiter weg vom Stand und mehr Abstand untereinander; Update 132: neben der Straße, nicht darauf
		var p: Vector3 = o + vor * 3.5 + seite * (float(i) - 1.0) * 3.0
		var root := Node3D.new()
		main.add_child(root)
		root.global_position = p
		nodes.append(root)
		var gold := bool(c.get("gold", false))
		main._mesh(main._cyl(0.75, 0.85, 0.22, 12), Vector3(0, 0.11, 0), Color(1.0, 0.8, 0.25) if gold else Color(0.55, 0.38, 0.22), root)
		var f: Node3D = main._make_helper(int(c.k))
		var fh := Node3D.new()
		fh.position = Vector3(0, 0.22, 0)
		root.add_child(fh)
		fh.add_child(f)
		var yaw := atan2(-vor.x, -vor.z)
		var tr: Dictionary = main.HW_TRAITS.get(str(c.tr), {"name": "?", "desc": ""})
		var lb: Label3D = main._label("%s%s\n%s" % ["★ " if gold else "", c.n, main.fmt(preis(c))], Vector3(0, 2.4, 0), root, 44)
		lb.modulate = Color(1, 0.85, 0.3) if gold else Color(1, 1, 1)
		lb.visibility_range_end = 16.0
		var neu: bool = gebaut and (i >= alt_bew.size() or str(alt_bew[i]) != str(c))
		var von: Vector3 = seite * (14.0 if i >= 1 else -14.0) + vor * 3.0
		if neu:
			fh.position = von
		figs.append([f, lb, yaw, root, von, 0.0 if neu else 1.0])
		if gold:
			var l := OmniLight3D.new()
			l.light_color = Color(1, 0.8, 0.3)
			l.omni_range = 3.0
			l.light_energy = 1.2
			l.position = Vector3(0, 1.5, 0)
			root.add_child(l)
	# Glocke: neue Bewerber
	var gp: Vector3 = o + vor * 0.6 + seite * 3.4
	var g := Node3D.new()
	main.add_child(g)
	g.global_position = gp
	nodes.append(g)
	main._mesh(main._cyl(0.05, 0.05, 1.6, 6), Vector3(0, 0.8, 0), Color(0.4, 0.26, 0.14), g)
	main._mesh(main._cyl(0.12, 0.28, 0.32, 10), Vector3(0, 1.7, 0), Color(1.0, 0.78, 0.25), g)
	glocke_lb = main._label("Glocke\nneue Bewerber", Vector3(0, 2.4, 0), g, 26)
	glocke_lb.visibility_range_end = 18.0
	glocke = gp
	alt_bew = bew.duplicate(true)
	gebaut = true


## Update 85: der Bewerber, den man ANSCHAUT, zaehlt (bis 4.5 m), nicht nur wer am naechsten steht
func target(pos: Vector3) -> Array:
	var zt: Array = main.helfer2.zettel_target() if main.helfer2 else []  # Update 106: Morgenpost an der Tafel
	if not zt.is_empty():
		return zt
	var best := []
	var bs := INF
	var lp = main.local_player
	var fw := Vector2(-sin(lp.yaw), -cos(lp.yaw)) if lp else Vector2.ZERO
	for i in figs.size():
		var fp: Vector3 = figs[i][0].global_position
		var dv := Vector2(fp.x - pos.x, fp.z - pos.z)
		var d := dv.length()
		if d > 4.5 or float(figs[i][5]) < 1.0:
			continue
		var w := absf(fw.angle_to(dv)) if d > 1.2 and fw != Vector2.ZERO else 0.0
		if w > 0.6:
			continue
		var sc := w * 3.0 + d
		if sc < bs:
			bs = sc
			best = ["hmarkt", "bew", i]
	if glocke != Vector3.INF and Vector2(glocke.x - pos.x, glocke.z - pos.z).length() < 1.8 and best.is_empty():
		best = ["hmarkt", "glocke"]
	return best


func prompt(tg: Array) -> String:
	if tg[1] == "zettel":
		return "[E] Morgenpost abnehmen"
	if tg[1] == "glocke":
		return "[E] Glocke läuten: neue Bewerber (%s)" % ("heute gratis" if gratis() else main.fmt(wuerfel_preis()))
	var bew: Array = main.prog.get("bew", [])
	var i := int(tg[2])
	if i >= bew.size():
		return ""
	var c: Dictionary = bew[i]
	if crew().size() >= plaetze():
		return "%s möchte mitmachen, aber die Crew ist voll (%d/%d)" % [c.n, crew().size(), plaetze()]
	var tr: Dictionary = main.HW_TRAITS.get(str(c.tr), {"name": "?", "desc": ""})
	return "[E] %s einstellen (%s): %s, %s" % [c.n, main.fmt(preis(c)), tr.name, tr.desc]


func use(tg: Array) -> void:
	if tg[1] == "zettel":
		main.helfer2.req_zettel.rpc_id(1)
		return
	if tg[1] == "glocke":
		req_wuerfeln.rpc_id(1)
	else:
		req_hire.rpc_id(1, int(tg[2]))
	var n: Node3D = figs[int(tg[2])][0] if tg[1] == "bew" and int(tg[2]) < figs.size() else null
	if n:
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3(1.15, 0.85, 1.15), 0.08)
		tw.tween_property(n, "scale", Vector3.ONE, 0.18)


## Overlay an der Tafel: Plaetze und Crew
func fill_kopf(body: Control) -> void:
	# Update 87 (Testlauf: zu viel Text): eine Zeile statt drei
	var k: Label = main._lbl(body, 18, Color(1, 0.85, 0.3))
	k.text = "Crew %d / %d  ·  %s Geld pro Sekunde" % [crew().size(), plaetze(), main.fmt(main.helper_income())]
	if plaetze() < main.WORKER_MAX:
		main._shop_row("Platz Nr. %d in der Crew" % (plaetze() + 1), "Ein Helfer mehr kann mitarbeiten", platz_preis(), "crew_platz")


# ================================================================ Update 96: Helfer tragen (Adrian: "man soll die helfer tragen können")
## [E] beim Helfer: auf die Schulter nehmen. Hintragen, [E]: absetzen. Im Wald wird das sein Arbeitsposten,
## im Camp arbeitet er wieder im Camp. Kein Menü, kein Inventar.
var traeger := {}  # Helfer-Index -> Peer, der ihn trägt (alle kennen das)


func trage_ich() -> bool:
	return traeger.values().has(main._my_id())


func _mein_helfer() -> int:
	for i in traeger:
		if int(traeger[i]) == main._my_id():
			return int(i)
	return -1


func trage_target(pos: Vector3) -> Array:
	var mi := _mein_helfer()
	if mi >= 0:
		return ["hwt", "ab", mi]
	var lp = main.local_player
	if lp == null:
		return []
	var fw := Vector3(-sin(lp.yaw), 0, -cos(lp.yaw))
	var best := []
	var bd := 2.3
	var hw: Array = main.prog.get("hw", [])
	for i in main.worker_vis.size():
		if traeger.has(i) or (i < hw.size() and main.hschule.trainiert(hw[i])):  # Update 97: beim Training nicht stören
			continue
		var wp: Vector3 = main.worker_vis[i].node.global_position
		var zu: Vector3 = main._flat(wp) - main._flat(pos)
		var d := zu.length()
		if d < bd and (d < 0.8 or fw.dot(zu.normalized()) > 0.75):
			bd = d
			best = ["hwt", "heben", i]
	return best


func trage_prompt(tg: Array) -> String:
	var i := int(tg[2])
	var hw: Array = main.prog.get("hw", [])
	var name: String = str(hw[i].n) if i < hw.size() else "Helfer"
	if tg[1] == "ab":
		var p: Vector3 = main.local_player.global_position
		if main.hschule.im_platz(p) and i < hw.size():  # Update 97: Übungsplatz
			var why: String = main.hschule.lock(hw[i])
			if why != "":
				return why
			return "[E] %s absetzen: Rang-Prüfung zum %s (%s, %d s)" % [name, main.hschule.RANG_NAME[main.hschule.rang(hw[i]) + 1], main.fmt(main.hschule.preis(hw[i])), main.hschule.RANG_ZEIT[main.hschule.rang(hw[i]) + 1]]
		if main.zone_at(p) < 1 or main._dist_c(p) < main.ZR[0]:
			return "[E] %s absetzen: arbeitet im Camp" % name
		return "[E] %s hier absetzen: Arbeitsposten in Zone %d" % [name, main.zone_at(p)]
	return "[E] %s auf die Schulter nehmen" % name


func trage_use(tg: Array) -> void:
	if tg[1] == "ab":
		req_absetzen.rpc_id(1)
	else:
		req_heben.rpc_id(1, int(tg[2]))


@rpc("any_peer", "call_local", "reliable")
func req_heben(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= main.workers.size() or traeger.has(i):
		return
	var s: int = main._sender()
	var p = main._player(s)
	if i < main.prog.get("hw", []).size() and main.hschule.trainiert(main.prog.hw[i]):
		return
	if p == null or traeger.values().has(s) or main._flat(p.global_position).distance_to(main._flat(main.workers[i].pos)) > 3.5:
		return
	var w: Dictionary = main.workers[i]
	if int(w.state) == 3 or int(w.state) == 7:  # trägt gerade Holz: das fällt runter, nichts geht verloren
		main._server_spawn_drop(w.pos + Vector3(0, 0.5, 0), "holz", float(w.get("val", 10.0)), int(w.get("lz", 1)))
	w.state = 8
	traeger_sync.rpc(i, s)
	main._send_team(0, "")


@rpc("any_peer", "call_local", "reliable")
func req_absetzen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	for i in traeger.keys():
		if int(traeger[i]) == s:
			_absetzen(int(i), s)
			return


func _absetzen(i: int, s: int) -> void:
	var p = main._player(s)
	var pos: Vector3 = main._flat(p.global_position) + Vector3(-sin(p.yaw), 0, -cos(p.yaw)) * 1.2 if p else main.workers[i].pos
	traeger_sync.rpc(i, 0)
	if i >= main.workers.size():
		return
	main.workers[i].pos = pos
	main.workers[i].state = 0
	main.workers[i].t = 0.0
	var hw: Array = main.prog.get("hw", [])
	if i >= hw.size():
		return
	if main.hschule.im_platz(pos) and main.hschule.start(i, s):  # Update 97: im Übungsring = Training
		return
	if main.zone_at(pos) < 1 or main._dist_c(pos) < main.ZR[0] or main.cave_of(pos) >= 0 or main.zone_at(pos) > main.unlocked_zone:
		if hw[i].has("post"):
			hw[i].erase("post")
		main._send_team(0, "%s arbeitet wieder im Camp." % hw[i].n)
		return
	hw[i].post = [snappedf(pos.x, 0.1), snappedf(pos.z, 0.1)]
	if str(hw[i].task) == "pause":
		hw[i].task = "faellen"
	main._send_team(0, "%s hat jetzt einen Arbeitsposten in Zone %d. Lohn: %s pro Minute." % [hw[i].n, main.zone_at(pos), main.fmt(main.hw_wage(hw[i]))])


@rpc("authority", "call_local", "reliable")
func traeger_sync(i: int, peer: int) -> void:
	if peer == 0:
		traeger.erase(i)
		if main.local_player:
			main.play_sfx("pop", main.local_player.global_position, -6.0, 0.8)
		return
	traeger[i] = peer
	var p = main._player(peer)
	if p:
		main.play_sfx("pop", p.global_position, -4.0, 1.3)


## Host: Träger weg (Verbindung getrennt)? Dann steht der Helfer da, wo er war
func trage_tick() -> void:
	if not multiplayer.is_server():
		return
	for i in traeger.keys():
		var p = main._player(int(traeger[i]))
		if p == null or i >= main.workers.size():
			traeger_sync.rpc(int(i), 0)
			if i < main.workers.size():
				main.workers[i].state = 0
			continue
		main.workers[i].pos = main._flat(p.global_position)
		main.workers[i].yaw = p.yaw


## Alle: getragener Helfer liegt wie ein Sack auf der linken Schulter, Kopf nach vorn
func trage_visual(i: int, n: Node3D) -> bool:
	if not traeger.has(i):
		return false
	var p = main._player(int(traeger[i]))
	if p == null:
		return false
	var b := Basis(Vector3.UP, p.yaw)
	var ego: bool = p == main.local_player and p.first_person  # in der Ich-Sicht weiter weg vom Auge, sonst sieht man nur noch Helfer
	n.global_position = p.global_position + b * (Vector3(-0.8, 0.95, 0.6) if ego else Vector3(-0.55, 1.25, 0.1))
	n.rotation = Vector3(-PI / 2, p.yaw, 0)  # liegt nach vorn gekippt
	return true


func sync_traeger(id: int) -> void:
	for i in traeger:
		traeger_sync.rpc_id(id, int(i), int(traeger[i]))
