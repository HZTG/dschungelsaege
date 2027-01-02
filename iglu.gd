extends "res://winterspiel.gd"
## Runde 217 (Idee i11): Iglu bauen, Block für Block, alle am selben. Vom Stapel einen Schneeblock nehmen, hintragen, aufsetzen: 24 Stück, unten viele,
## oben wenige. Der letzte Block macht es fertig, dann zieht Pinguin James ein. Drinnen ist es viel größer als draußen: eine Halle mit Kronleuchter,
## Rutsche, Sofa und einer Kakao-Bar. Kakao gibt es einmal am Camp-Tag, die Rekorde aus dem Tal hängen an der Wand.
## Der Host zählt. Stand: prog.winter.iglu = gesetzte Blöcke

const BLOECKE := 24
const REIHEN := [[8, 2.9, 0.0, 1.0], [7, 2.75, 0.62, 1.0], [5, 2.05, 1.22, 1.0], [3, 1.2, 1.72, 1.0], [1, 0.0, 2.08, 1.5]]   # Anzahl, Abstand, Höhe, Größe
const STAPEL := Vector3(5.6, 0, 2.6)
const HALLE := Vector3(0, 0, 260)       # weit weg vom Tal, so groß wie eine Turnhalle
const HALLE_R := 15.0
const JAMES := ["Was darf es sein? Wir haben Kakao, Kakao und warmen Kakao.", "Bitte Schuhe ausziehen. Nein, doch nicht. Bitte wieder anziehen.", "Außen drei Meter, innen dreißig. Fragen Sie nicht. Es ist Eis.", "Wir hatten auch ein Schwimmbad. Es ist zugefroren. Alles ist zugefroren.", "Das Sofa ist echt. Der Gast darauf auch. Er bewegt sich nur nicht.", "Miete? Zahlen Sie in Fisch."]

var steine: Array = []
var kuppel: Node3D
var tunnel: Node3D
var halle: Node3D
var james: Node3D
var gaeste: Array = []
var leuchter: Node3D
var tafel_: Label3D
var wand: Label3D
var stein_n := -1
var traegt := {}               # Spieler -> Modell in den Händen (alle Rechner)
var satz_t := 5.0


func _init() -> void:
	super()
	ort = Vector3(-27, 0, 13)
	ort_ry = -PI * 0.5
	weit = 9.0
	titel = "Iglu"


func n() -> int:
	return clampi(int(weiss("iglu", 0)), 0, BLOECKE)


func fertig() -> bool:
	return n() >= BLOECKE


func drin_(p: Vector3) -> bool:
	return p.x < -3500.0 and absf(p.z - (fk.wintertal.MITTE.z + HALLE.z)) < 40.0 and absf(p.x - fk.wintertal.MITTE.x) < 40.0


## Wohin Block i kommt. Vorn (-Z) bleibt unten die Tür frei
static func stelle(i: int) -> Transform3D:
	for r in REIHEN.size():
		var m: int = REIHEN[r][0]
		if i < m:
			var auf := 0.5 if r < 2 else 0.0   # so viel Platz braucht die Tür
			var w := lerpf(-PI + auf, PI - auf, (i + 0.5) / m) + (0.2 * r if r > 1 else 0.0)
			if r == REIHEN.size() - 1:
				return Transform3D(Basis().scaled(Vector3(1.7, 1.1, 2.6)), Vector3(0, REIHEN[r][2], 0))
			var b := Basis(Vector3.UP, w) * Basis(Vector3.RIGHT, 0.0 if r == 0 else -0.16 * r)
			return Transform3D(b * Basis.from_scale(Vector3(2.15 if r < 2 else 2.35, 1.32, 1.05)), Vector3(sin(w) * REIHEN[r][1], REIHEN[r][2], cos(w) * REIHEN[r][1]))
		i -= m
	return Transform3D()


func aufbau() -> void:
	steine = []
	stein_n = -1
	kuppel = null
	tunnel = null
	halle = null
	modell("w_stapel", STAPEL, node, 1.0, 0.4)
	fk.kollision(node, [[Vector3(3.0, 1.4, 1.4), STAPEL + Vector3(0, 0.7, 0)], [Vector3(4.6, 3.0, 4.6), Vector3(0, 1.5, 0.4)]])
	var s := modell("w_schild", Vector3(-4.6, 0, -1.4), node, 1.0, -0.25)
	tafel_ = fk.schild(s, "", Vector3(0, 1.55, -0.13), 50, Color(0.3, 0.16, 0.06))
	_steine()


func _steine() -> void:
	if node == null or n() == stein_n:
		return
	var alt := stein_n
	stein_n = n()
	tafel_.text = tr("IGLU ZU BAUEN\n%d von %d Blöcken") % [stein_n, BLOECKE] if not fertig() else tr("HAUS JAMES\nInnen größer.\nWirklich.")
	if not headless:
		while steine.size() > stein_n:
			steine.pop_back().queue_free()
		while steine.size() < stein_n:
			var i := steine.size()
			var m := modell("w_block")
			m.transform = stelle(i)
			m.visibility_range_end = 120.0
			steine.append(m)
			if alt >= 0:
				var ziel := m.transform
				m.position += Vector3(0, 1.4, 0)
				m.create_tween().tween_property(m, "position", ziel.origin, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if fertig() and tunnel == null:
		tunnel = modell("w_tunnel", Vector3(0, 0, -2.9))
		if not headless:   # innen eine Kuppel, damit man nicht durch die Ritzen sieht
			var b = fk.wintertal.MODELLE.B.new(3)
			b.kugel(Vector3.ZERO, 2.75, b.f("cfe2f2"), 16, 8, Vector3(1, 0.88, 1))
			kuppel = Node3D.new()
			node.add_child(kuppel)
			var mi := MeshInstance3D.new()
			mi.mesh = b.mesh("kuppel")
			mi.material_override = fk.wintertal.stoff()
			kuppel.add_child(mi)
			if alt >= 0:
				kuppel.scale = Vector3.ONE * 0.05
				kuppel.create_tween().tween_property(kuppel, "scale", Vector3.ONE, 0.6)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_nimm() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and not fertig() and not traegt.has(s) and da(s):
		trag_fx.rpc(s, true)


@rpc("any_peer", "call_local", "reliable")
func req_setz() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not traegt.has(s) or not da(s):
		return
	trag_fx.rpc(s, false)
	if fertig():
		return
	var neu_ := plus("iglu")
	setz_fx.rpc(s, neu_)
	lohn(s, "iglustein", 0.4, "Sitzt, wackelt und hat Luft. Den Block bezahlt James.", 8)
	if neu_ >= BLOECKE:
		main._send_team(0, "Das Iglu im Wintertal steht! Geht rein, es ist innen viel größer.")
		for p in leute_im_tal():
			lohn(p.peer_id, "iglu", 8.0, "Fürs fertige Iglu gibt es Richtfestgeld.", 1)


@rpc("any_peer", "call_local", "reliable")
func req_kakao() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or not fertig() or p == null or not drin_(p.global_position):
		return
	if fk.heute_frei(s, "kakao", 1):
		fk.buff(s, "speed", 240.0)
		lohn(s, "kakao", 3.0, "Heißer Kakao! Du läufst vier Minuten schneller. In der Tasse lag Trinkgeld. Für dich.", 1)
		kakao_fx.rpc(s, true)
	else:
		kakao_fx.rpc(s, false)


@rpc("authority", "call_local", "reliable")
func trag_fx(s: int, an: bool) -> void:
	if traegt.has(s):
		if is_instance_valid(traegt[s]):
			traegt[s].queue_free()
		traegt.erase(s)
	var p = main._player(s)
	if not an or p == null:
		return
	var m := modell("w_block", Vector3(0, 0.95, -0.62), p.model if not headless else p, 0.85)
	traegt[s] = m
	if node:
		ton("schnee", STAPEL, 0.0, 0.9)


## Wer dazukommt, sieht auch die Blöcke, die gerade getragen werden
func fuer_neue(id: int) -> void:
	for s in traegt:
		trag_fx.rpc_id(id, s, true)


@rpc("authority", "call_local", "reliable")
func setz_fx(s: int, stand_: int) -> void:
	if headless or node == null:
		return
	_steine.call_deferred()
	var o := stelle(stand_ - 1).origin
	ton("plumps", o, 0.0, 0.8 + 0.03 * stand_)
	main.chips(welt(o) + Vector3(0, 0.4, 0), Color(0.95, 0.98, 1.0), 16)
	main.float_text(welt(o) + Vector3(0, 1.3, 0), "%d/%d" % [stand_, BLOECKE], Color(0.85, 0.96, 1.0), 64)
	if stand_ == BLOECKE:
		main.confetti_at(welt(Vector3(0, 3.5, 0)))
		main.play_fanfare()
		main.show_banner("DAS IGLU STEHT", "Außen klein. Geh mal hinein.")
	elif s == ich_id() and stand_ % 6 == 0:
		main.notify_local(["Schief, aber mit Gefühl.", "Halbzeit! Ein Pinguin hat schon den Schlüssel bestellt.", "Fast oben. Bitte nicht niesen."][stand_ / 6 - 1])


@rpc("authority", "call_local", "reliable")
func kakao_fx(s: int, frisch: bool) -> void:
	if headless or halle == null:
		return
	rede(james, 1.5, "Bitte sehr. Mit Marshmallow. Er heißt Gerd." if frisch else "Nur eine Tasse am Tag. Beim letzten Gast mit zweien tanzten die Wände.", 4.5)
	if not frisch:
		return
	var p = main._player(s)
	if p == null:
		return
	var m := modell("w_tasse", Vector3(0, -0.52, -0.16), p.arm_r, 1.2)
	p.set_meta("eat_t", 0.9)
	main.play_sfx("schluck", p.global_position, -4.0)
	get_tree().create_timer(9.0).timeout.connect(func():
		if is_instance_valid(m):
			m.queue_free())


# ---------------------------------------------------------------- Die Halle

func _halle() -> void:
	halle = Node3D.new()
	halle.name = "IgluHalle"
	talort().tal.add_child(halle)
	halle.position = HALLE
	fk.kollision(halle, [[Vector3(40, 2, 40), Vector3(0, -1, 0)], [Vector3(3.4, 1.4, 1.2), Vector3(-7.5, 0.7, 7.0)], [Vector3(3.6, 1.4, 1.4), Vector3(6.5, 0.7, 3.5)], [Vector3(3.6, 3.4, 1.2), Vector3(0, 1.7, 13.4)], [Vector3(1.5, 3.2, 1.0), Vector3(9.4, 1.6, -4.6)]])
	if headless:
		return
	var b = fk.wintertal.MODELLE.B.new(17)
	for r in 9:   # Wände aus Blöcken, sie leuchten schwach von innen, dafür braucht es keine Lampe
		var a0 := r * PI * 0.5 / 9.0
		var a1 := (r + 1) * PI * 0.5 / 9.0
		for i in 26:
			var pkt := []
			for q in [[i, a0], [i + 1, a0], [i + 1, a1], [i, a1]]:
				var w: float = (q[0] + 0.5 * (r % 2)) * TAU / 26.0
				pkt.append(Vector3(cos(w) * cos(q[1]) * (HALLE_R + 1.5), sin(q[1]) * 11.5, sin(w) * cos(q[1]) * (HALLE_R + 1.5)))
			var c: Color = b.f(["4f7fa8", "5b8db5", "6798bf", "4a769d"][(i * 5 + r * 3) % 4], true)
			b.viereck(pkt[0], pkt[1], pkt[2], pkt[3], c, (pkt[0] + pkt[2]) * 1.5)
	b.loft([b.ring(Vector3(0, -0.02, 0), HALLE_R + 1.6, 26), b.ring(Vector3(0, 0.0, 0), HALLE_R + 1.6, 26)], b.f("cfe2f2"))
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh("halle")
	mi.material_override = fk.wintertal.stoff()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halle.add_child(mi)
	modell("w_teppich", Vector3.ZERO, halle)
	leuchter = modell("w_leuchter", Vector3(0, 9.6, 0), halle, 1.7)
	modell("w_tresen", Vector3(-7.5, 0, 7.0), halle, 1.0, -0.8 + PI)
	modell("w_sofa", Vector3(6.5, 0, 3.5), halle, 1.0, PI * 0.5 + 0.4)
	modell("w_kamin", Vector3(0, 0, 13.4), halle)
	modell("w_rutsche", Vector3(9.4, 0, -4.6), halle, 1.0, 0.9)
	modell("w_tunnel", Vector3(0, 0, -14.6), halle, 1.5, PI)
	fk.schild(halle, tr("HINAUS"), Vector3(0, 3.1, -13.6), 90, Color(0.9, 0.97, 1.0), 0.0)
	fk.schild(halle, tr("KAKAOBAR"), Vector3(-9.2, 3.4, 8.6), 190, Color(0.08, 0.2, 0.42), PI - 0.8)
	wand = fk.schild(halle, "", Vector3(0, 5.6, 13.0), 170, Color(0.08, 0.2, 0.42))
	for k in 4:
		modell("w_tasse", Vector3(-8.2 + 0.4 * k, 1.21, 6.6 + 0.35 * k), halle)
	james = pingu(halle, Vector3(-8.4, 0, 8.0), 1.35, -0.8 + PI)
	for x in [-1.0, 1.0]:   # Fliege
		fk.kiste(james, Vector3(0.13, 0.1, 0.05), Vector3(0.08 * x, 0.6, -0.27), Color(0.85, 0.15, 0.15), Vector3(0, 0, 0.5 * x))
	gaeste = [[pingu(halle, Vector3(6.0, 0.75, 3.2), 1.0, PI * 0.5 + 0.4), "schlaf"], [pingu(halle, Vector3(2.4, 0.05, 1.8), 0.9, 0.6), "kunst"], [pingu(halle, Vector3(-2.6, 0.05, 2.2), 1.1, 1.0), "freude"], [pingu(halle, Vector3(0.6, 0.05, -2.6), 0.8, 2.0), "kunst"]]


func _wand() -> void:
	var z := PackedStringArray([tr("HALLE DER HELDEN")])
	var bob: Array = weiss("bob", [])
	if bob.size() == 2:
		z.append(tr("Bob: %s s von %s") % ["%.1f" % float(bob[0]), str(bob[1])])
	var dk: Array = weiss("dackel", [])
	if dk.size() == 2:
		z.append(tr("Turbo: %s s mit %s") % ["%.1f" % float(dk[0]), str(dk[1])])
	var h: Dictionary = weiss("hockey", {})
	if int(h.get("n", 0)) > 0:
		z.append(tr("Eishockey: %d Siege") % int(h.n))
	if z.size() == 1:
		z.append(tr("Noch leer. Wie peinlich."))
	wand.text = "\n".join(z)


func rein() -> void:
	main.play_sfx("schnee", null, 0.0)
	main._fade(func():
		if halle == null or not is_instance_valid(halle):
			_halle()
		main.teleport_to(fk.wintertal.MITTE + HALLE + Vector3(0, 0, -11.5))
		main.local_player.yaw = PI
		_wand()
		main.show_banner("WILLKOMMEN IM IGLU", "Außen drei Meter. Innen dreißig."))


func hinaus() -> void:
	main._fade(func():
		main.teleport_to(welt(Vector3(0, 0, -6.4)))
		main.play_sfx("schnee", null, 0.0))


func bild(delta: float) -> void:
	_steine()
	for s in traegt.keys():
		var p = main._player(s)
		if p == null or not is_instance_valid(traegt[s]):
			traegt.erase(s)
		else:
			p.arm_l.rotation = Vector3(1.25, 0, 0)
			p.arm_r.rotation = Vector3(1.25, 0, 0)
	if halle and not is_instance_valid(halle):
		halle = null
	var lp = main.local_player
	var hier := drin_(lp.global_position)
	if hier and halle == null and fertig():   # hier gespeichert
		_halle()
		_wand()
	if halle:
		halle.visible = hier
	if not hier or halle == null:
		return
	var o: Vector3 = lp.global_position - halle.global_position
	var fl := Vector2(o.x, o.z)
	if fl.length() > HALLE_R - 0.8:
		fl = fl.limit_length(HALLE_R - 0.8)
		lp.global_position = halle.global_position + Vector3(fl.x, o.y, fl.y)
	var t := Time.get_ticks_msec() * 0.001
	leuchter.rotation.y = t * 0.15
	var gast := halle.to_local(lp.global_position)
	james.bewegen(delta, 0.0, "")
	for g in gaeste:
		g[0].bewegen(delta, 0.0, g[1])
	# die Rutsche: oben anfassen genügt, unten kommt man auf dem Teppich an
	satz_t -= delta
	if satz_t < 0.0:
		satz_t = randf_range(9.0, 15.0)
		if gast.distance_to(james.position) < 11.0:
			rede(james, 1.5, JAMES.pick_random(), 5.0)
		elif randf() < 0.5:
			rede(gaeste[1][0], 1.3, ["Hallo-allo-allo! Hörst du das-as-as?", "Wir üben Walzer. Seit Montag. Wir hassen Walzer.", "Ich dachte, hier wäre Platz für einen. Jetzt sind wir vier und ein Sofa."].pick_random(), 4.5)


func _rutschen() -> void:
	var lp = main.local_player
	var b := Basis(Vector3.UP, 0.9)
	lp.global_position = halle.global_position + Vector3(9.4, 0, -4.6) + b * Vector3(0, 3.6, 0.3)
	lp.velocity = Vector3(0, -1, 0)
	lp.push = b * Vector3(0, 0, -11.0)
	main.play_sfx("huiii", null, -2.0, 1.1)


func target(_p: Vector3) -> Array:
	if node == null:
		return []
	if drin_(main.local_player.global_position):
		if halle == null:
			return []
		var o := halle.global_position
		if fk.schaut(o + Vector3(-7.5, 1.3, 7.0), 4.2, 0.7):
			return ["kakao"]
		if fk.schaut(o + Vector3(9.4, 1.8, -4.2), 4.0, 0.7):
			return ["rutsche"]
		return ["raus"] if fk.schaut(o + Vector3(0, 1.5, -14.4), 5.0, 0.7) else []
	var ich := ich_id()
	if fertig():
		return ["rein"] if fk.schaut(welt(Vector3(0, 0.9, -3.6)), 4.6, 0.7) else []
	if traegt.has(ich):
		return ["setz"] if fk.schaut(welt(Vector3(0, 1.0, 0)), 6.0, 0.5) else []
	return ["nimm"] if fk.schaut(welt(STAPEL + Vector3(0, 0.8, 0)), 3.8, 0.6) else (["leer"] if fk.schaut(welt(Vector3(0, 1.0, 0)), 5.0, 0.7) else [])


func prompt(t: Array) -> String:
	return {"kakao": "[E] Kakao bestellen", "rutsche": "[E] Rutschen", "raus": "[E] Nach draußen kriechen", "rein": "[E] Ins Iglu kriechen", "setz": "[E] Block aufsetzen", "nimm": "[E] Schneeblock nehmen", "leer": "Hier fehlen Blöcke. Sie liegen gleich daneben."}[t[0]]


func use(t: Array) -> void:
	match t[0]:
		"kakao":
			req_kakao.rpc_id(1)
		"rutsche":
			_rutschen()
		"raus":
			hinaus()
		"rein":
			rein()
		"setz":
			req_setz.rpc_id(1)
		"nimm":
			req_nimm.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	var summe := 0
	for r in REIHEN:
		summe += r[0]
	if summe != BLOECKE:
		f.append("iglu: %d Plätze für %d Blöcke" % [summe, BLOECKE])
	for i in 15:   # die Tür bleibt frei
		var p := stelle(i).origin
		if p.z < 0.0 and absf(p.x) < 0.7:
			f.append("iglu: Block %d steht in der Tür" % i)
	if not drin_(fk.wintertal.MITTE + HALLE) or drin_(fk.wintertal.MITTE) or not fk.wintertal.innen(fk.wintertal.MITTE + HALLE):
		f.append("iglu: Halle liegt falsch")
	# einmal ganz durchbauen, mit den echten Host-Funktionen
	var alt := [main.prog.get("winter"), main.prog.get("tag_limit"), main.money, main.local_player.global_position]
	main.prog["winter"] = {"iglu": BLOECKE - 2}
	main.local_player.global_position = welt(Vector3(0, 0, -4))
	for i in 3:
		req_nimm()
		req_setz()
	req_setz()
	if n() != BLOECKE or not traegt.is_empty():
		f.append("iglu: nach dem letzten Block %d, trägt %s" % [n(), traegt])
	main.prog.erase("winter")
	main.prog.erase("tag_limit")
	if alt[0] != null:
		main.prog["winter"] = alt[0]
	if alt[1] != null:
		main.prog["tag_limit"] = alt[1]
	main.money = alt[2]
	main.local_player.global_position = alt[3]
	return f


func posen() -> void:
	bild_pose("iglu_bau", Vector3(3.6, 0, -7.0), Vector3(0.5, 0, 0), 0.03, func():
		main.prog["winter"] = {"iglu": 13}
		trag_fx(1, true))
	bild_pose("iglu_fertig", Vector3(2.0, 0, -8.0), Vector3(0, 0, 0), 0.03, func():
		trag_fx(1, false)
		main.prog["winter"] = {"iglu": 24})
	bild_pose("iglu_halle", Vector3(2.0, 0, -8.0), Vector3(0, 0, 0), 0.03, func():
		main.prog["winter"] = {"iglu": 24, "bob": [31.4, "Lumi"], "hockey": {"n": 2}}
		if halle == null:
			_halle()
		_wand()
		var o: Vector3 = fk.wintertal.MITTE + HALLE
		main._pose(o + Vector3(1.5, 0.2, -11.5), o + Vector3(-1.0, 0, 4), 0.12), 2.0)
