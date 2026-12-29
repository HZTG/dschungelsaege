extends "res://verr219.gd"
## Runde 219 (Idee i48): am Verkehrten Tag (sondertag "gross") ist das Huhn mit dem Helm haushoch, und die Riesenbäume sind handgroß.
## Riesenbaum pflücken, in der Hand tragen und irgendwo hinstellen (fünf nebeneinander = kleinster Riesenwald der Welt) oder dem Huhn bringen:
## Es braucht einen Zahnstocher, einen Staubwedel und eine Hutfeder, danach legt es ein winziges Ei.
## klein (main.klein_f, Baum -> so viel kleiner) rechnet jeder für sich, was gepflückt ist, sagt der Host (g). Am nächsten Tag wächst alles nach.
## Nichts davon fällt oder kostet einen Baum. prog.verr219.ei {Name: Eier}

const HUHN := 3.5              # so viel mal größer
const KLEIN := 0.12
const WEG := 0.004             # gepflückt: davon ist nichts mehr zu sehen
const SICHT := 45.0
const HOECHSTENS := 16         # so viele stehen höchstens herum
const WALD := 5
const BITTE := ["Mir steckt ein Maiskorn zwischen den Zähnen. Bring mir einen Zahnstocher! Einen Riesenbaum!", "Hier oben ist es staubig. Ich brauche einen Staubwedel. Hol mir einen Riesenbaum!", "Meinem Helm fehlt eine Feder. Ein Riesenbaum würde passen.", "Alles bestens. Von hier oben sehe ich deine Glatze."]
const DANKE := ["Ah, viel besser. Moment. Ich habe ja gar keine Zähne.", "Wedel, wedel, HATSCHI! Weg ist das Dach. Fast.", "Wunderschön! Ich sehe aus wie eine Insel. Oh. Oh! Ich glaube, da kommt ein EI!"]
const VON_OBEN := ["GACK! Wer hat euch alle geschrumpft?", "Ich trete auf niemanden. Versprochen. Meistens.", "Endlich hört man mich richtig.", "Aus dem Weg, ihr Krümel!", "Ich kann bis zum Meer sehen. Es ist nass."]
const LEER := {"hand": {}, "steht": [], "weg": {}, "n": 0}

var g := LEER.duplicate(true)  # hand {Spieler: Baum}, steht [[x, z, Dreh, Baum]], weg {Baum: 1}, n: Bäume fürs Huhn heute
var an_ := false
var such := 0.0
var saison := -1
var gr := 1.0                  # so groß ist das Huhn gerade
var haende := {}               # Spieler -> [Modelle]
var pflanzen: Array = []
var feder: Node3D
var schrittchen := 0.0
var rede_s := 6.0
var nachwuchs: Array = []      # diese Bäume müssen noch wachsen


func bauen() -> void:
	pass


func riesig() -> bool:
	return gr > 1.6


func _process(delta: float) -> void:
	if not laeuft():
		return
	if not heute("gross"):
		if an_:
			_ende()
		gr = move_toward(gr, 1.0, delta * 2.0)
		_nachwachsen(delta)
		return
	if not an_ or saison != int(main.season):
		an_ = true
		saison = int(main.season)
		main.klein_f.clear()
		if multiplayer.is_server():
			g = LEER.duplicate(true)
			stand_fx.rpc(g)
	gr = move_toward(gr, HUHN, delta * 1.2)
	such -= delta
	if such < 0.0:
		such = 0.4
		_schrumpfen()
	if not headless:
		_huhn(delta)


# ---------------------------------------------------------------- Bäume

func riesenbaum(i: int) -> bool:
	return main.t_size[i] == 2 and main.t_zone[i] >= 1 and main.t_state[i] == 0 and i != main.stur.baum and not main.gross_f.has(i) and not main.welt3.kiste_baum(i)


## Drei auf einmal, damit man sie der Reihe nach schrumpfen sieht, die ganz nahen zuerst
func _schrumpfen() -> void:
	var n := 0
	var o: Vector3 = main._flat(main.local_player.global_position)
	for i in main._trees_near(o, 12.0) + main._trees_near(o, SICHT):
		if not main.klein_f.has(i) and riesenbaum(i):
			_gross(i, WEG if g.weg.has(i) else KLEIN)
			main.play_sfx("pop", main.tree_pos(i) + Vector3(0, 1, 0), -4.0, 1.5)
			main.chips(main.tree_pos(i) + Vector3(0, 0.8, 0), Color(0.5, 0.8, 0.3), 12)
			n += 1
			if n >= 3:
				return


func _gross(i: int, f: float) -> void:
	if f >= 1.0:
		main.klein_f.erase(i)
	else:
		main.klein_f[i] = f
	main._remove_body(i)
	main._set_tree_visual(i)


func _ende() -> void:
	an_ = false
	nachwuchs = main.klein_f.keys()
	if g.hand.has(main._my_id()):
		main.notify_local("Dein Riesenbaum will nach Hause. Weg ist er!")
	g = LEER.duplicate(true)
	_zeigen()
	if feder:
		feder.queue_free()
		feder = null


## Nach und nach wachsen alle wieder, die nahen sieht man dabei
func _nachwachsen(_delta: float) -> void:
	for k in 3:
		if nachwuchs.is_empty():
			return
		var i: int = nachwuchs.pop_back()
		if i >= main.t_state.size():
			main.klein_f.erase(i)
			continue
		_gross(i, 1.0)
		if main.t_state[i] == 0:
			fk.stumpf.wachse(i, 4.0)


@rpc("authority", "call_local", "reliable")
func stand_fx(neu_: Dictionary) -> void:
	var alt: Dictionary = g
	g = neu_.duplicate(true)
	for i in g.weg:
		if int(i) < main.t_state.size() and not alt.weg.has(i) or main.klein_f.get(int(i), 1.0) == KLEIN:
			_gross(int(i), WEG)
	for i in alt.weg:
		if not g.weg.has(i) and main.klein_f.has(int(i)):
			_gross(int(i), KLEIN)
	_zeigen()


func fuer_neue(id: int) -> void:
	if an_:
		stand_fx.rpc_id(id, g)


## Was in den Händen und auf dem Boden ist
func _zeigen() -> void:
	if headless:
		return
	for i in haende.keys():
		if not g.hand.has(i):
			for n in haende[i]:
				if is_instance_valid(n):
					n.queue_free()
			haende.erase(i)
	for i in g.hand:
		var p = main._player(int(i))
		if haende.has(i) or p == null:
			continue
		var a := neu219("VgBaum", p.arm_l, Vector3(0, -0.62, -0.06), 0.9)
		a.rotation.x = -1.3
		haende[i] = [a]
		if p == main.local_player:
			var b := neu219("VgBaum", p.cam, Vector3(-0.5, -0.62, -0.95), 0.62)
			b.rotation = Vector3(-0.15, 0.4, -0.12)
			b.visible = p.first_person
			haende[i].append(b)
	while pflanzen.size() > g.steht.size():
		fort(pflanzen.pop_back())
	for k in g.steht.size():
		var e: Array = g.steht[k]
		var o := Vector3(e[0], 0, e[1])
		if k >= pflanzen.size():
			pflanzen.append(neu219("VgBaum", main))
			pflanzen[k].set_meta("darf_rein", true)
			plopp(pflanzen[k], 1.0)
		pflanzen[k].global_position = o
		pflanzen[k].rotation.y = e[2]


# ---------------------------------------------------------------- Das Riesenhuhn (huhnchef.gd läuft, hier wird es groß)

func _huhn(delta: float) -> void:
	for i in haende:
		if haende[i].size() > 1 and is_instance_valid(haende[i][1]):
			haende[i][1].visible = main.local_player.first_person and main.overlay_kind == ""
	var h: Node = fk.huhnchef
	if h.w.is_empty() or not h.w.n.visible:
		return
	var o: Vector3 = h.w.n.global_position
	var ab_ := ich_ab(o)
	if ab_ > 40.0:
		return
	var t := floorf(h.schritt_t / PI)    # jeder Schritt bummst
	if t != schrittchen:
		schrittchen = t
		ton("bumm", o, -7.0, 0.7)
		main.chips(o + Vector3(0, 0.15, 0), Color(0.6, 0.5, 0.35), 5)
		if ab_ < 14.0:
			main.local_player.shake(0.06)
	if ab_ < 1.5 and main.local_player.push.length() < 1.0:   # niemand wird zertreten, nur weggestupst
		main.local_player.push = (main._flat(main.local_player.global_position) - main._flat(o)).normalized() * 9.0
		ton("boing", o, -4.0, 0.8)
	rede_s -= delta
	if rede_s < 0.0 and ab_ < 16.0 and not h.redet():
		rede_s = randf_range(9.0, 16.0)
		_gackt(h, tr(VON_OBEN.pick_random()))


func _gackt(h: Node, text: String) -> void:
	ton("huhn", h.w.n.global_position + Vector3(0, 3, 0), 2.0, 0.45)
	h.sag(text)


# ---------------------------------------------------------------- [E]

func _nahes_huhn() -> bool:
	var h: Node = fk.huhnchef
	return riesig() and not h.w.is_empty() and h.w.n.visible and fk.nah(h.w.n, 6.0) and fk.schaut(h.w.n.global_position + Vector3(0, 1.7, 0), 6.0, 0.8)


func target(pos: Vector3) -> Array:
	if not an_ or main.local_player == null:
		return []
	var traegt: bool = g.hand.has(main._my_id())
	if _nahes_huhn():
		return ["huhn", 1 if traegt else 0]
	if traegt:
		return ["setz"] if main.local_player.pitch < -0.45 else []
	for k in g.steht.size():
		var o := Vector3(g.steht[k][0], 0.5, g.steht[k][1])
		if o.distance_to(pos) < 3.2 and fk.schaut(o, 2.8, 0.8):
			return ["nimm", k]
	if main.klein_f.is_empty():
		return []
	for i in main._trees_near(main._flat(pos), 3.0):
		if main.klein_f.get(i, 1.0) == KLEIN and fk.schaut(main.tree_pos(i) + Vector3(0, 0.8, 0), 3.2, 0.78):
			return ["pfluck", i]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"huhn":
			return "[E] Dem Riesenhuhn deinen Baum geben" if t[1] == 1 else "[E] Zum Riesenhuhn hochrufen"
		"setz":
			return "[E] Den Riesenbaum hier hinstellen"
		"nimm":
			return "[E] Den Riesenbaum mitnehmen"
	return "[E] Den Riesenbaum pflücken"


func use(t: Array) -> void:
	match t[0]:
		"huhn":
			if t[1] == 1:
				req_geben.rpc_id(1)
			else:
				_gackt(fk.huhnchef, tr(BITTE[mini(int(g.n), 3)]))
		"setz":
			req_setzen.rpc_id(1)
		"nimm":
			req_nehmen.rpc_id(1, t[1])
		"pfluck":
			req_pfluecken.rpc_id(1, t[1])


func _gilt(s: int, o: Vector3, weit: float) -> bool:
	return str(fk.sondertag.st().get("art", "")) == "gross" and darf(s, o, weit)


## Host
@rpc("any_peer", "call_local", "reliable")
func req_pfluecken(i: int) -> void:
	var s: int = main._sender()
	if i < 0 or i >= main.t_state.size() or g.hand.has(s) or g.weg.has(i) or not riesenbaum(i) or not _gilt(s, main.tree_pos(i), 6.0):
		return
	g.hand[s] = i
	g.weg[i] = 1
	stand_fx.rpc(g)
	pflueck_fx.rpc(s, main.tree_pos(i))
	if fk.heute_frei(s, "pfluck219", 1):
		fk.heute_plus(s, "pfluck219")
		main._tell(s, "Du hast einen Riesenbaum in der Hand! Schau auf den Boden und stell ihn irgendwo hin, oder bring ihn dem Riesenhuhn im Camp.")


@rpc("any_peer", "call_local", "reliable")
func req_nehmen(k: int) -> void:
	var s: int = main._sender()
	if k < 0 or k >= g.steht.size() or g.hand.has(s):
		return
	var o := Vector3(g.steht[k][0], 0, g.steht[k][1])
	if not _gilt(s, o, 5.0):
		return
	g.hand[s] = g.steht[k][3]
	g.steht.remove_at(k)
	stand_fx.rpc(g)
	pflueck_fx.rpc(s, o)


@rpc("any_peer", "call_local", "reliable")
func req_setzen() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or not g.hand.has(s) or not _gilt(s, p.global_position, 5.0):
		return
	if g.steht.size() >= HOECHSTENS:
		main._tell(s, "Mehr als %d Riesenbäume passen heute nicht. Nimm einen anderen wieder mit!" % HOECHSTENS)
		return
	var o: Vector3 = p.global_position + Basis(Vector3.UP, p.yaw) * Vector3(0, 0, -1.3)
	g.steht.append([snappedf(o.x, 0.01), snappedf(o.z, 0.01), randf() * TAU, g.hand[s]])
	g.hand.erase(s)
	stand_fx.rpc(g)
	pflueck_fx.rpc(s, main._flat(o))
	var nah_: int = g.steht.filter(func(e): return Vector2(e[0] - o.x, e[1] - o.z).length() < 5.0).size()
	if nah_ >= WALD and fk.heute_frei(1, "wald219", 1):
		fk.heute_plus(1, "wald219")
		var geld: float = fk.preis(8.0)
		main.money += geld
		main._send_team(0, "Der kleinste Riesenwald der Welt! %d Riesenbäume auf einem Teppich. +%s Geld fürs Team." % [nah_, main.fmt(geld)])
		wald_fx.rpc(main._flat(o))


@rpc("any_peer", "call_local", "reliable")
func req_geben() -> void:
	var s: int = main._sender()
	if not g.hand.has(s) or not fk.huhnchef.da() or not _gilt(s, fk.huhnchef.lage().p, 9.0):
		return
	g.hand.erase(s)
	var n := int(g.n) % 3
	g.n = int(g.n) + 1
	stand_fx.rpc(g)
	geben_fx.rpc(n)
	if n == 2:
		in_sek(4.6, func():
			merke("ei", main._pname(s), int(stand("ei").get(main._pname(s), 0)) + 1)
			lohn(s, "ei219", 8.0, "Das größte Huhn der Welt hat das kleinste Ei der Welt gelegt!"))


@rpc("authority", "call_local", "reliable")
func pflueck_fx(s: int, o: Vector3) -> void:
	if headless or ich_ab(o) > 30.0:
		return
	ton("pop", o, 2.0, 0.8)
	main.chips(o + Vector3(0, 0.2, 0), Color(0.45, 0.33, 0.2), 14)
	if s == main._my_id():
		main.local_player.shake(0.12)


@rpc("authority", "call_local", "reliable")
func wald_fx(o: Vector3) -> void:
	if headless or ich_ab(o) > 40.0:
		return
	main.play_fanfare()
	main.confetti_at(o + Vector3(0, 1.4, 0))
	for n in pflanzen:
		huepf(n, 0.35)


## Zahnstocher, Staubwedel, Hutfeder und das Ei
@rpc("authority", "call_local", "reliable")
func geben_fx(n: int) -> void:
	var h: Node = fk.huhnchef
	if headless or h.w.is_empty() or not h.w.n.visible:
		return
	ton("huhn", h.w.n.global_position, 3.0, 0.5)
	h.rede_t = 0.0
	var b: Node3D
	match n:
		0:
			b = neu219("VgBaum", h.w.kopf, Vector3(0.05, 0.02, -0.3), 0.5)
			b.rotation = Vector3(0, 0, 1.4)
			var tw := b.create_tween()
			tw.tween_method(func(t: float): b.position.x = 0.05 + 0.09 * sin(t * 30.0), 0.0, 1.0, 2.4)
			tw.tween_callback(func(): fort(b))
		1:
			b = neu219("VgBaum", h.w.fr, Vector3(0.12, -0.2, -0.05), 0.6)
			b.rotation.x = PI
			var tw := b.create_tween()
			tw.tween_method(func(t: float): b.rotation.z = 0.9 * sin(t * 34.0), 0.0, 1.0, 2.6)
			tw.tween_callback(func(): fort(b))
			in_sek(1.6, func(): main.chips(h.w.n.global_position + Vector3(0, 3.0, 0), Color(0.85, 0.82, 0.75), 30))
		2:
			if feder and is_instance_valid(feder):
				feder.queue_free()
			feder = neu219("VgBaum", h.w.kopf, Vector3(0.08, 0.3, 0.05), 0.75)
			feder.rotation.z = -0.35
			plopp(feder, 0.75)
			in_sek(3.4, _ei)
	in_sek(0.9, func(): h.sag(tr(DANKE[n])))


func _ei() -> void:
	var h: Node = fk.huhnchef
	if h.w.is_empty() or not h.w.n.visible:
		return
	var n: Node3D = h.w.n
	var hinten: Vector3 = n.global_position + n.global_basis.z.normalized() * 1.6
	for i in 8:
		in_sek(i * 0.12, func():
			h.w.k.rotation.x = -0.12 * float(i % 2)
			main.local_player.shake(0.1 if ich_ab(hinten) < 14.0 else 0.0))
	in_sek(1.1, func():
		h.w.k.rotation.x = 0.0
		ton("bumm", hinten, 4.0, 0.6)
		ton("pling", hinten, 2.0, 1.8)
		var e := neu219("VgEi", main, Vector3.ZERO, 1.3)
		e.set_meta("darf_rein", true)
		bogen(e, hinten + Vector3(0, 1.2, 0), hinten + Vector3(0.3, 0.02, 0.6), 0.5, 0.5, func():
			main.confetti_at(hinten + Vector3(0, 1.0, 0))
			ton("applaus", hinten, -6.0)
			fort(e, 9.0))
		h.sag([tr("Das war das anstrengendste Ei meines Lebens."), tr("Ist es ... ist es da? Ich sehe es nicht.")]))


# ---------------------------------------------------------------- Prüfung

func selbsttest() -> Array:
	var f := []
	var merk := [main.prog.get("verr219"), main.prog.get("sondertag"), main.prog.get("tag_limit"), main.money, main.local_player.global_position, main.day_time, g]
	var i := -1
	for k in main.t_size.size():
		if riesenbaum(k):
			i = k
			break
	if i < 0:
		return ["verkehrt: kein Riesenbaum"]
	main.prog["sondertag"] = {"tag": tag(), "art": "gross", "vor": 0}
	main.prog["tag_limit"] = {}
	g = LEER.duplicate(true)
	var r: float = main.tree_r(i)
	_gross(i, KLEIN)
	if absf(main.tree_r(i) - r * KLEIN) > 0.01 or main.tree_h(i) > 3.2:
		f.append("verkehrt: der Riese ist nicht klein (%f, %f hoch)" % [main.tree_r(i), main.tree_h(i)])
	main.local_player.global_position = main.tree_pos(i) + Vector3(1.5, 0, 0)
	ms.clear()
	req_pfluecken(i)
	ms.clear()
	req_pfluecken(i)
	if not g.hand.has(1) or main.klein_f.get(i, 1.0) != WEG or main.t_state[i] != 0:
		f.append("verkehrt: pflücken %s" % g)
	req_setzen()
	ms.clear()
	if g.steht.size() != 1 or g.hand.has(1):
		f.append("verkehrt: hinstellen %s" % g)
	req_nehmen(0)
	ms.clear()
	main.day_time = 0.4
	main.unlocked_zone = maxi(int(main.unlocked_zone), 2)
	main.local_player.global_position = fk.huhnchef.lage().p + Vector3(2, 0, 0)
	req_geben()
	if int(g.n) != 1 or g.hand.has(1) or not g.steht.is_empty():
		f.append("verkehrt: das Huhn nimmt keinen Baum %s" % g)
	_ende()
	for k in 200:
		_nachwachsen(0.1)
	if main.klein_f.has(i) or absf(main.tree_r(i) - r) > 0.01:
		f.append("verkehrt: der Riese wächst nicht nach")
	for k in 3:
		var nm: String = ["verr219", "sondertag", "tag_limit"][k]
		if merk[k] == null:
			main.prog.erase(nm)
		else:
			main.prog[nm] = merk[k]
	main.money = merk[3]
	main.local_player.global_position = merk[4]
	main.day_time = merk[5]
	g = merk[6]
	return f


func _bild_tag() -> void:
	main.prog["sondertag"] = {"tag": tag(), "art": "gross", "vor": 0}
	main.unlocked_zone = maxi(int(main.unlocked_zone), 2)
	fk.sondertag.acc = 0.0


func posen() -> void:
	main.shot_posen.append(["verkehrt_baum", func():
		_bild_tag()
		main.day_time = 0.45
		var i := -1
		for k in main.t_size.size():
			if riesenbaum(k) and main.t_zone[k] == 2:
				i = k
				break
		main._pose(main.tree_pos(i) + Vector3(0, 0.1, 2.3), main.tree_pos(i) + Vector3(0, 0.7, 0), 0.0)
		await get_tree().create_timer(5.0).timeout])
	main.shot_posen.append(["verkehrt_hand", func():
		var t := target(main.local_player.global_position)
		print("VERKEHRT Ziel %s" % [t])
		if not t.is_empty():
			use(t)
		await get_tree().create_timer(1.0).timeout])
	for n in [-1, 0, 2]:
		main.shot_posen.append(["verkehrt_huhn%d" % n, func():
			_bild_tag()
			var h: Node = fk.huhnchef
			var t := 0.0
			while h.auf_weg(h.weg, h.TEMPO, t).halt != 5:
				t += 0.5
			main.day_time = h.VON + (t + 2.0) / h.TAG_S
			var o: Vector3 = h.weg[5][0]
			main._pose(o + Vector3(5.2, 0.1, -5.0), o + Vector3(0, 2.0, 0), 0.05)
			await get_tree().create_timer(3.0).timeout
			if n >= 0:
				geben_fx(n)
				await get_tree().create_timer(2.0).timeout])
