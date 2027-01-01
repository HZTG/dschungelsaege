extends "res://nacht217.gd"
## Runde 217 (i10) Das ängstliche Gespenst: Bettina hat Angst vor euch und versteckt sich hinter Bäumen. Wer rennt, verjagt sie zum nächsten Baum, wer
## schleicht oder langsam geht, darf mit ihr reden. Dann übt sie Spuken: Bei jedem "Buh" müsst ihr euch erschrecken (hüpfen oder weglaufen).
## Zum Schluss erschreckt sie einen Bären. Seitdem schaut sie in anderen Nächten vorbei und will Noten für ihr Buh.
## st: o, ph (scheu, redet, uebt, spukt, froh), b (Ort, an dem sie steht), w (Wort im Gespräch), r (Runde), n (Buhs, die geklappt haben), fl (Fluchten)

const FLUCHT_MAX := 5
const RENNT := 7.2
const BUH_NACH := 3.4         # Anlauf bis zum Buh
const BUH_ZEIT := 2.4         # so lange darf man sich erschrecken
## [deine Antwort im Knopf, was sie dann sagt]
const GESPRAECH := [
	["[E] Sag: Wir tun dir nichts!", "Das sagen sie alle! Und dann kommt die Waschmaschine!"],
	["[E] Sag: Du bist doch ein Gespenst!", "Pssst! Nicht so laut! Gespenster sind total gruselig!"],
	["[E] Sag: DU sollst UNS erschrecken!", "Ich? Euch? Aber ihr habt doch Äxte. Und Bärte. Habt ihr mal in einen Spiegel geschaut?"],
	["[E] Sag: Ich mache mir gleich in die Hose!", "Wirklich? Das ist das Netteste, was je jemand zu mir gesagt hat. Gut. Ich übe. Aber nicht lachen!"]]
const HUCH := ["IIIH! Ein Mensch!", "Nicht rennen! Ich bekomme sonst Schluckauf!", "Hilfe! Bärte!", "Ich bin gar nicht da! Ich bin Wäsche!", "Geh weg, oder ich ... ich ... weine!"]
const LUGT := ["Ist da jemand? Bitte nicht.", "Wenn ich mich nicht bewege, bin ich ein Handtuch.", "Huhu? Nein! Kein Huhu! Zurücknehmen!", "Es ist so dunkel. Wer hat das erfunden?"]
const BUH := ["buh?", "Buh! Äh. Buh!", "BUUUUUH!!!"]
const KLAPPT := ["Ihr habt gezuckt! Ich habe es genau gesehen!", "Du bist gehüpft! WEGEN MIR! Noch mal!", "ICH BIN DER SCHRECKEN DER NACHT! Darf ich das sagen? Ich sage das jetzt immer!"]
const NIX := ["Das war nichts, oder? Beim Buh müsst ihr hüpfen oder weglaufen. Mir zuliebe!", "Niemand? Nicht mal ein kleines Huch? Ich versuche es noch einmal."]
const BAER := ["Lalala, ich bin der Bär, ich habe vor gar nichts ...", "MAMAAAA! DIE BETTDECKE HAT MICH ANGESCHRIEN!"]
const BESUCH := ["Buh! Na? Eins plus oder nur eins?", "BUH! Heute mit mehr Uuuh. Hat man das gemerkt?", "Buh! Der Bär wohnt jetzt bei seiner Mutter. Danke noch mal!", "BUUUH! Hihi. Du hast dich ja gar nicht verändert. Schade."]

var tempo_t := {}
var fuss := {}                # Host: Spieler -> Ort beim Buh
var stufe := 0                # Host: 0 Anlauf, 1 Buh ist raus
var besuch_t := 150.0         # Host: heute noch ein kurzer Besuch
var gast := {}                # der kurze Besuch, auf jedem Rechner
var lugt_t := 3.0


func _init() -> void:
	titel_n = "Da weint jemand im Wald ..."
	satz_n = "Es ist ein Gespenst, und es hat Angst vor euch. Schleicht euch an und überredet es, wieder zu spuken!"
	farbe = Color(0.75, 0.85, 1.0)
	ruf = ["sz_wal", 1.9]
	radius_n = 3.2


func mitte() -> Vector3:
	return st.get("b", o_())


func anfang(o: Vector3) -> Dictionary:
	stufe = 0
	return {"o": o, "ph": "scheu", "b": _versteck(o, o + Vector3(0, 0, 10), 3.0, 14.0), "w": 0, "r": 0, "n": 0, "fl": 0}


## Hinter einen Baum, von p aus gesehen. Ohne Baum bleibt sie auf dem Platz
func _versteck(o: Vector3, p: Vector3, von: float, bis: float) -> Vector3:
	var l: Array = main._trees_near(o, bis).filter(func(i): return main.tree_pos(i).distance_to(main._flat(o)) > von and main.tree_r(i) > 0.22 and main.zone_at(main.tree_pos(i)) >= 1)
	if l.is_empty():
		return o
	l.shuffle()
	for i in l:
		var t: Vector3 = main.tree_pos(i)
		var q: Vector3 = t + (t - main._flat(p)).normalized() * (main.tree_r(i) + 0.75)
		if main._trees_near(q, 0.35).is_empty():
			return q
	return o


# ---------------------------------------------------------------- Host

func _process(delta: float) -> void:
	super(delta)
	if main == null or not main.in_game or main.local_player == null:
		return
	if not gast.is_empty():
		_gast_bild(delta)
	if multiplayer.is_server() and not laeuft() and main.is_night() and int(stand("nacht").get("gespenst", 0)) > 0:
		besuch_t -= delta
		if besuch_t <= 0.0:
			besuch_t = 20.0
			var l := im_wald()
			if not l.is_empty() and not fk.nachtregie.stoert():
				var p: Node = l.pick_random()
				var vor: Vector3 = main._flat(p.global_position) - Vector3(sin(p.yaw), 0, cos(p.yaw)) * 6.0
				var o := buehne(vor, 0.0, 3.5, 0.9)
				if o != Vector3.INF and o.distance_to(main._flat(p.global_position)) > 3.0 and main.ereignisse.darf("gespenst"):
					besuch_t = randf_range(500.0, 900.0)
					besuch_fx.rpc(p.peer_id, randi() % BESUCH.size(), o)


func host_takt(delta: float) -> void:
	for pl in main.players_node.get_children():
		var a: Array = tempo_t.get_or_add(pl.peer_id, [pl.global_position, 0.0])
		a[1] = lerpf(a[1], main._flat(pl.global_position).distance_to(main._flat(a[0])) / maxf(delta, 0.001), minf(1.0, delta * 5.0))
		a[0] = pl.global_position
	match str(st.ph):
		"scheu":
			for pl in leute(st.b, 15.0):
				var d: float = main._flat(pl.global_position).distance_to(st.b)
				if int(st.fl) < FLUCHT_MAX and t_ > 1.5 and (tempo_t[pl.peer_id][1] > RENNT or d < 7.0 and tempo_t[pl.peer_id][1] > 3.4 and int(st.fl) < 2 or pl.chopping and d < 9.0):
					setze({"b": _versteck(st.b, pl.global_position, 6.0, 17.0), "fl": int(st.fl) + 1})
					t_ = 0.0
					fx.rpc("huch", [randi() % HUCH.size()])
					return
				if d < 3.6:
					setze({"ph": "redet", "w": 0})
					fx.rpc("sagt", ["Na gut. Du bist ganz leise. Und du riechst nach Wald. Aber Hände da, wo ich sie sehen kann!"])
					return
		"redet":
			if leute(st.b, 30.0).is_empty() and t_ > 25.0:
				setze({"ph": "scheu", "fl": 0})
		"uebt":
			if stufe == 0 and t_ > BUH_NACH:
				if leute(st.b, 14.0).is_empty():
					if t_ > 40.0:
						setze({"ph": "scheu", "fl": 0})
					return
				stufe = 1
				t_ = 0.0
				fuss.clear()
				for pl in leute(st.b, 14.0):
					fuss[pl.peer_id] = pl.global_position
				fx.rpc("buh", [mini(int(st.n), 2)])
			elif stufe == 1:
				var gut := []
				for s in fuss:
					var pl = main._player(s)
					if pl:                       # wer beim Buh schon in der Luft war, hüpft beim nächsten Mal mit
						fuss[s].y = minf(fuss[s].y, pl.global_position.y)
					if pl and (pl.global_position.y > fuss[s].y + 0.45 or main._flat(pl.global_position).distance_to(main._flat(fuss[s])) > 3.0):
						gut.append(s)
				if not gut.is_empty() and t_ > 0.25:
					stufe = 0
					var n := int(st.n) + 1
					setze({"n": n, "r": int(st.r) + 1, "ph": "uebt" if n < 3 else "spukt"})
					t_ = -2.6
					fx.rpc("klappt", [n - 1])
				elif t_ > BUH_ZEIT:
					stufe = 0
					setze({"r": int(st.r) + 1})
					t_ = -2.6
					fx.rpc("nix", [int(st.r) % 2])
		"spukt":
			if stufe == 0 and t_ > 1.0:
				stufe = 1
				fx.rpc("baer", [])
			elif stufe == 1 and t_ > 12.5:
				setze({"ph": "froh"})
				fx.rpc("froh", [])
				geschafft(leute(st.b, 40.0).map(func(p): return p.peer_id), 7.0, "goldpilz", 1, "Bettina spukt wieder! Aus Dankbarkeit bekommst du etwas aus ihrer Kitteltasche.")
		"froh":
			if t_ > 13.0:
				schluss()


func wunsch(s: int, was: String, _i: int) -> void:
	if was == "sag" and st.ph == "redet" and main._flat(main._player(s).global_position).distance_to(st.b) < 6.0 and t_ > 0.6:
		var w := int(st.w)
		t_ = 0.0
		if w + 1 < GESPRAECH.size():
			setze({"w": w + 1})
		else:
			stufe = 0
			setze({"ph": "uebt", "b": st.o, "n": 0, "r": 0})
			t_ = -3.0
		fx.rpc("sagt", [GESPRAECH[w][1]])


# ---------------------------------------------------------------- Alle

func neuer_stand(d: Dictionary) -> void:
	strahl_an = st.get("ph", "") == "scheu" or not d.has("ph") and strahl_an


func geist(eltern: Node3D) -> Dictionary:
	var n := Node3D.new()
	eltern.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	teil("Geist", k)
	return {"n": n, "k": k, "au": teil("GeistAugen", k), "mu": teil("GeistMund", k), "buh": teil("GeistBuh", k), "al": teil("GeistArm", k, Vector3(-0.38, 1.0, -0.1)), "ar": teil("GeistArm", k, Vector3(0.38, 1.0, -0.1))}


func aufbau() -> void:
	bau.n.position = Vector3.ZERO
	var g := geist(bau.n)
	bau["g"] = g
	g.n.position = st.b
	bau["gross"] = 1.0
	bau["buh_t"] = 0.0
	var sch := Node3D.new()
	bau.n.add_child(sch)
	sch.position = st.o + Vector3(1.6, 0, 1.0)
	sch.rotation.y = 0.5
	teil("GeistSchild", sch)
	var l: Label3D = fk.schild(sch, main.tr("Bitte nicht\nerschrecken!"), Vector3(0, 0.95, -0.08), 40, Color(0.2, 0.1, 0.06))
	l.width = 220.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Eine Haltung: angst 0..1 (duckt sich, zittert, Hände vor dem Gesicht), buh 0..1 (riesig, Arme hoch, Mund auf)
func _haltung(g: Dictionary, angst: float, buh: float, z: float) -> void:
	var k: Node3D = g.k
	k.position = Vector3(sin(z * 31.0) * 0.025 * angst, 0.28 + 0.1 * sin(z * 2.1) - 0.2 * angst + 0.5 * buh, 0)
	k.scale = Vector3(1.0 + 0.5 * buh, 1.0 - 0.16 * angst + 0.8 * buh + 0.03 * sin(z * 3.0), 1.0 + 0.5 * buh)
	k.rotation.x = 0.08 * sin(z * 1.3) - 0.35 * buh
	g.buh.visible = buh > 0.25
	g.mu.visible = buh <= 0.25
	g.au.scale = Vector3.ONE * (1.0 + 0.15 * angst) if fmod(z, 3.7) > 0.14 else Vector3(1, 0.05, 1)
	g.au.position.y = 0.0 if g.au.scale.y > 0.5 else 1.06
	for s in [["al", -1.0], ["ar", 1.0]]:
		g[s[0]].rotation = Vector3(lerpf(0.35 + 0.2 * sin(z * 2.0 + s[1]), 2.3, angst) + 1.9 * buh, 0, -s[1] * (0.5 * angst - 0.5 * buh))


func bewegen(delta: float) -> void:
	var g: Dictionary = bau.g
	var n: Node3D = g.n
	var zu: Vector3 = main.local_player.global_position
	n.position = n.position.lerp(st.b if st.ph != "spukt" or not bau.has("baer") else _beim_baer(), minf(1.0, delta * 3.2))
	bau.buh_t = maxf(0.0, bau.buh_t - delta)
	var buh: float = smoothstep(0.0, 0.25, bau.buh_t) * [0.18, 0.5, 1.0][bau.get("wie", 0)]
	var angst: float = {"scheu": 1.0, "redet": 0.75 - 0.17 * int(st.w)}.get(st.ph, 0.0)
	if st.ph == "uebt" and bau.buh_t <= 0.0:        # holt Luft: macht sich klein, bevor es losgeht
		angst = 0.35 + 0.35 * sin(uhr * 1.2)
	_haltung(g, angst, buh, uhr)
	if st.ph == "froh":
		n.rotation.y += delta * 5.0
		n.scale = Vector3.ONE * clampf(9.0 - float(bau.get("fort", 0.0)), 0.01, 1.0)      # löst sich an ihrem Platz auf
		bau["fort"] = bau.get("fort", 0.0) + delta
	else:
		schau_zu(n, zu, delta)
	if st.ph == "scheu":
		lugt_t -= delta
		if lugt_t <= 0.0:
			lugt_t = randf_range(7.0, 11.0)
			spricht("g", n, 2.3, LUGT.pick_random(), 3.2)
	if bau.has("baer"):
		_baer_bild(delta)


func _beim_baer() -> Vector3:
	return bau.baer.n.position + Vector3(0, 0, 1.0).rotated(Vector3.UP, bau.baer.n.rotation.y) * 2.4


func _baer_bild(delta: float) -> void:
	var b: Dictionary = bau.baer
	b.t += delta
	var n: Node3D = b.n
	if b.t < 6.0:
		n.position = b.von.lerp(b.bis, b.t / 6.0) + Vector3(0, absf(sin(b.t * 5.0)) * 0.12, 0)
		n.rotation.z = sin(b.t * 5.0) * 0.08
		if b.t > 1.4 and b.s == 0:
			b.s = 1
			spricht("b", n, 2.5, BAER[0], 3.4)
	elif b.t < 8.0:
		if b.s == 1:
			b.s = 2
			bau.buh_t = 1.8
			bau["wie"] = 2
			spricht("g", bau.g.n, 3.4, "BUUUUUUH!!!", 1.8)
			ton("sz_horn", n.position, 3.0, 0.7)
			ton("bumm", n.position, 2.0)
			main._shake_near(n.position, 0.5, 30.0)
			for i in main._trees_near(n.position, 11.0).slice(0, 10):
				main.hg.federn(i)
			fk.nachtglut.welle(n.position, 1.8)
		var u: float = b.t - 6.0
		n.position.y = maxf(0.0, sin(minf(u, 1.0) * PI) * 3.6)
		n.rotation.z = sin(u * 26.0) * 0.25
		if b.t > 7.0 and b.s == 2:
			b.s = 3
			spricht("b", n, 2.5, BAER[1], 3.4)
			ton("grunz", n.position, 3.0, 1.7)
	else:
		n.rotation.y = lerp_angle(n.rotation.y, b.ry + PI, minf(1.0, delta * 9.0))
		n.position += (b.von - b.bis).normalized() * delta * 9.0
		n.position.y = absf(sin(b.t * 15.0)) * 0.4
		if randf() < delta * 7.0:
			main.chips(n.position + Vector3(0, 0.3, 0), Color(0.6, 0.45, 0.3), 5)
		if b.t > 13.0:
			n.queue_free()
			bau.erase("baer")


func passiert(was: String, d: Array) -> void:
	if headless or bau.is_empty():
		return
	var n: Node3D = bau.g.n
	match was:
		"huch":
			ton("huiii", n.position, -1.0, 1.7)
			main.chips(n.position + Vector3(0, 1.0, 0), Color(0.75, 0.85, 1.0), 14)
			spricht("g", n, 2.3, HUCH[int(d[0])], 2.8)
		"sagt":
			ton("br_verschlafen", n.position, -3.0, 1.5)
			spricht("g", n, 2.3, str(d[0]), 4.6)
			if st.ph == "uebt":
				main.notify_local(main.tr("Bettina übt gleich ihr Buh. Erschreckt euch dann: hüpft oder lauft weg!"))
		"buh":
			bau["wie"] = int(d[0])
			bau.buh_t = 1.5
			spricht("g", n, 2.6 + 0.6 * int(d[0]), BUH[int(d[0])], 1.7)
			ton("sz_horn" if int(d[0]) == 2 else "sz_wal", n.position, -6.0 + 4.0 * int(d[0]), 2.0 - 0.6 * int(d[0]))
			main._shake_near(n.position, 0.12 + 0.2 * int(d[0]), 20.0)
			fk.nachtglut.welle(n.position, 0.5 + 0.6 * int(d[0]))
		"klappt":
			ton("quiek", n.position, 0.0, 1.3)
			main.confetti_at(n.position + Vector3(0, 2.0, 0))
			spricht("g", n, 2.4, KLAPPT[int(d[0])], 3.2)
		"nix":
			ton("ei_wehwah", n.position, -8.0)
			spricht("g", n, 2.4, NIX[int(d[0])], 3.2)
		"baer":
			var ri: Vector3 = (st.o - main._flat(main.local_player.global_position)).normalized().rotated(Vector3.UP, PI / 2)
			var b := Node3D.new()
			bau.n.add_child(b)
			ding("TanzBaer", b, Vector3.ZERO, 0.95)
			bau["baer"] = {"n": b, "t": 0.0, "s": 0, "von": st.o + ri * 11.0, "bis": st.o + ri * 2.0, "ry": atan2(ri.x, ri.z)}
			b.position = bau.baer.von
			b.rotation.y = bau.baer.ry
			spricht("g", n, 2.4, "Psst! Da kommt einer! Jetzt oder nie!", 2.6)
		"froh":
			ton("applaus", n.position, -4.0)
			main.confetti_at(n.position + Vector3(0, 2.4, 0))
			spricht("g", n, 2.4, "Habt ihr das gesehen?! ICH war das! Ich gehe jetzt die ganze Nacht spuken! Kommt jemand mit? Allein ist es mir zu gruselig.", 6.0)


## In anderen Nächten: Bettina lugt neben dem Weg hinter einem Baum hervor, macht Buh, will eine Note und versinkt im Boden. Sie bleibt an ihrem
## Platz, folgt keinem und schwebt nie über jemandem
@rpc("authority", "call_local", "reliable")
func besuch_fx(peer: int, i: int, ort: Vector3) -> void:
	var p = main._player(peer)
	if headless or p == null or not gast.is_empty() or ich_ab(p.global_position) > 40.0:
		return
	var n := Node3D.new()
	main.add_child(n)
	gast = geist(n)
	gast["r"] = n
	gast["t"] = 0.0
	gast["i"] = i
	gast["p"] = p
	n.position = ort


func _gast_bild(delta: float) -> void:
	gast.t += delta
	var n: Node3D = gast.r
	if not is_instance_valid(gast.p) or gast.t > 8.5:
		main.chips(n.position + Vector3(0, 1.2, 0), Color(0.75, 0.85, 1.0), 14)
		n.queue_free()
		gast = {}
		return
	schau_zu(n, gast.p.global_position, delta, 12.0)
	_haltung(gast, 0.0, smoothstep(0.5, 0.7, gast.t) * (1.0 - smoothstep(1.7, 2.1, gast.t)), gast.t)
	if gast.t > 0.5 and not gast.has("b"):
		gast["b"] = true
		main.play_sfx("sz_horn", n.position, 0.0, 1.0)
		sagt({"n": n}, 2.9, main.tr(BESUCH[int(gast.i)]), 5.5)
	if gast.t > 7.4:       # versinkt im Boden
		n.position.y -= delta * 2.4


func target(_p: Vector3) -> Array:
	return ["sag", int(st.w)] if not bau.is_empty() and st.get("ph", "") == "redet" and fk.schaut(st.b + Vector3(0, 1.0, 0), 4.6, 0.5) else []


func prompt(t: Array) -> String:
	return main.tr(GESPRAECH[clampi(int(t[1]), 0, GESPRAECH.size() - 1)][0])


func use(_t: Array) -> void:
	req.rpc_id(1, "sag", 0)


# ---------------------------------------------------------------- Prüfen

func spielprobe() -> Array:
	var f := []
	var lp = main.local_player
	tempo_t.clear()
	t_ = 9.0
	lp.global_position = st.b + Vector3(12, 0.2, 0)
	for i in 14:
		lp.global_position = lp.global_position.move_toward(st.b, 0.6)
		host_takt(0.05)
	if int(st.fl) < 1:
		f.append("gespenst: flieht nicht vor Rennern")
	tempo_t.clear()
	lp.global_position = st.b + Vector3(3, 0.2, 0)
	host_takt(0.05)
	if st.ph != "redet":
		return f + ["gespenst: redet nicht"]
	for k in GESPRAECH.size():
		t_ = 1.0
		wunsch(1, "sag", 0)
	if st.ph != "uebt":
		return f + ["gespenst: übt nicht"]
	for k in 4:
		lp.global_position = st.b + Vector3(3, 0.2, 0)
		t_ = 99.0
		host_takt(0.01)
		if k > 0:                       # beim ersten Mal erschrickt niemand
			lp.global_position.y += 1.0
			t_ = 0.5
		else:
			t_ = 9.0
		host_takt(0.01)
	if st.ph != "spukt" or int(st.n) != 3:
		return f + ["gespenst: Üben %s" % [st]]
	t_ = 2.0
	host_takt(0.01)
	t_ = 99.0
	host_takt(0.01)
	if st.ph != "froh" or int(stand("nacht").gespenst) != 2:
		f.append("gespenst: wird nicht froh %s" % [st])
	return f


func posen() -> void:
	bild_vor("geist_1", func():
		var ri: Vector3 = (st.o - st.b).normalized() if st.o.distance_to(st.b) > 0.5 else Vector3(0, 0, 1)
		blick(st.b, 4.2, -0.02, ri)
		lugt_t = 0.2
		await get_tree().create_timer(1.2).timeout)
	bild_vor("geist_2", func():
		setze({"ph": "uebt", "b": st.o, "n": 2})
		stufe = 0
		t_ = -30.0
		blick(st.o, 4.4, 0.06)
		await get_tree().create_timer(2.0).timeout
		passiert("buh", [2])
		await get_tree().create_timer(0.5).timeout)
	bild_vor("geist_3", func():
		setze({"ph": "spukt"})
		stufe = 1
		t_ = -30.0
		passiert("baer", [])
		blick(st.o, 6.5, 0.05)
		await get_tree().create_timer(6.6).timeout)
