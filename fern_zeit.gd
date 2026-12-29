extends "res://fernort.gd"
## Runde 216, Zone 14: die falsche Zeitmaschine, eine Badewanne mit Wecker. Sie bringt dich fünf Minuten zurück, aber nur an den Ort, nicht in die Zeit.
## Dort steht schon jemand: du selbst, so wie du vor fünf Minuten warst. Er steht dir im Weg, redet dumm daher und läuft danach genau den Weg,
## den du in den letzten fünf Minuten gelaufen bist. Gibst du dir selbst die Hand, gibt es ein Dankeschön von gestern.
## Jeder Rechner merkt sich nur den eigenen Weg (alle 2 s ein Punkt). Wer fährt, schickt ihn dem Host, der prüft und verteilt ihn.
## Stand: prog.fern.zeit {n: Reisen, h: Handschläge}

const PLATZ := AABB(Vector3(-2.6, 0, -2.6), Vector3(5.2, 4.6, 4.6))
const SCHRITT := 2.0
const PUNKTE := 150           # fünf Minuten
const STEHT := 22.0           # so lange steht er im Weg
const LAUF := 7.0             # m/s, wenn er danach den alten Weg läuft
const RUHE := 12.0
const SAGT := ["Moment! Ich war zuerst hier.", "Du stehst mir im Weg. Also ich. Also du.", "Ich komme aus der Zukunft! Nein, warte. Du. Oder?", "Geh nicht da lang. Ich weiß, was passiert: nichts.",
	"Du siehst gut aus. Das sage ich ganz unabhängig.", "Hast du auch so einen Hunger wie ich gleich?", "Rechts? Links? Wir denken wirklich immer dasselbe!", "Ich dachte, ich wäre größer.", "Nach dir. Nein, nach mir. Nein, nach uns."]
const HAND := ["Fester Händedruck! Habe ich immer gesagt.", "Freut mich, mich kennenzulernen.", "Kalte Finger. Zieh dir morgen was an. Also heute."]
const TSCHUESS := "So, ich muss los. Ich muss gleich in eine Badewanne steigen."
const RAUCH := ["Ping! Fünf Minuten zurück. Mehr war nicht drin.", "Bitte aussteigen. Diese Zeitmaschine endet hier.", "Pfffft. Es ist jetzt schon wieder jetzt.", "Achtung, beim Aussteigen auf sich selbst achten."]

var uhr_n: Node3D
var zeiger: Array = []
var raeder: Array = []
var schirm: Node3D
var kasten: Node3D
var fahrt_t := 9.0
var mein_weg: PackedVector2Array = []    # mein eigener Weg, ältester zuerst
var weg_t := 0.0
var doppel := {}              # Spieler -> {n: Figur, mein_weg, t, i, seite, hand, blase, satz}
var ruhe := {}                # Host: Spieler -> wann wieder (uhr)


func _init() -> void:
	_fern("zeit", 14, 4.6, "Die falsche Zeitmaschine", "Lumi: Eine Badewanne mit einem Wecker. Daran steht: Zeitmaschine. Und darunter: So ungefähr.")


func aufbau() -> void:
	zeiger = []
	raeder = []
	kasten = gelenk(Vector3.ZERO)
	bau("zm_kasten", Vector3.ZERO, kasten)
	uhr_n = gelenk(Vector3(0, 3.35, 0.9), kasten)
	bau("zm_uhr", Vector3.ZERO, uhr_n)
	for i in 2:
		zeiger.append(bau("zm_zeiger", Vector3(0, 0, -0.19 - 0.03 * i), uhr_n))
		zeiger[i].scale = Vector3(1.3, 0.72, 1.0) if i == 0 else Vector3.ONE
	for r in [[Vector3(1.75, 2.1, 0.7), 0.9], [Vector3(1.95, 1.35, 0.7), 0.6], [Vector3(-1.75, 2.35, 0.75), 0.75]]:
		raeder.append(bau("zm_rad", r[0], kasten, r[1]))
	schirm = bau("zm_schirm", Vector3(1.25, 2.7, -0.55), kasten, 0.8)
	fk.schild(kasten, "ZEITMASCHINE\nso ungefähr", Vector3(0, 0.76, -0.95), 34, Color(0.75, 0.16, 0.12), PI)
	saeule(1.75, 1.3)


func _process(delta: float) -> void:
	super(delta)
	if main == null or not main.in_game or main.local_player == null:
		return
	_merken(delta)
	for s in doppel.keys():
		_doppel_bild(s, doppel[s], delta)


## Mein Weg der letzten fünf Minuten, nur draußen im Wald oder im Camp
func _merken(delta: float) -> void:
	weg_t -= delta
	if weg_t > 0.0 or not offen():
		return
	weg_t = SCHRITT
	var p: Vector3 = main.local_player.global_position
	if not _gut(p) or main.local_player.ride_t >= 0.0:
		return
	mein_weg.append(Vector2(snappedf(p.x, 0.1), snappedf(p.z, 0.1)))
	if mein_weg.size() > PUNKTE:
		mein_weg = mein_weg.slice(-PUNKTE)


## Dort darf man hin: im Wald auf dem Boden, in einer offenen Zone
func _gut(p: Vector3) -> bool:
	return absf(p.x) < 3000.0 and main.cave_of(p) < 0 and p.y > -1.0 and p.y < 3.0 and main.zone_at(p) <= int(main.unlocked_zone) and main._dist_c(p) < main.ZR[main.MAX_ZONE] and main._dist_c(p) > main.ZR[0] + 4.0


## Eigener Rechner: losfahren
func use(t: Array) -> void:
	if t[0] == "hand":
		req_hand.rpc_id(1, int(t[1]))
		return
	req_reise.rpc_id(1, mein_weg if mein_weg.size() > 3 else PackedVector2Array([Vector2(wo(Vector3(0, 0, -4.0)).x, wo(Vector3(0, 0, -4.0)).z)]))


@rpc("any_peer", "call_local", "reliable")
func req_reise(w: PackedVector2Array) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or node == null or not node.visible or not offen() or not spieler_nah(s, radius + 5.0) or uhr < float(ruhe.get(s, 0.0)):
		return
	if w.is_empty() or w.size() > PUNKTE:
		return
	for q in w:
		if not q.is_finite() or not _gut(Vector3(q.x, 0, q.y)):
			return
	ruhe[s] = uhr + RUHE
	merke("n", x("n") + 1)
	reise_fx.rpc(s, w, randi() % 1000)
	if x("n") == 1:
		main._send_team(0, "%s ist fünf Minuten zurückgereist und hat sich dort selbst getroffen." % main._pname(s))


@rpc("authority", "call_local", "reliable")
func reise_fx(s: int, w: PackedVector2Array, z: int) -> void:
	fahrt_t = 0.0
	if s == main._my_id():
		mein_weg = PackedVector2Array()
	if headless:
		if s == main._my_id():
			main.local_player.global_position = Vector3(w[0].x, 0.3, w[0].y)
		_doppel_neu(s, w, z)
		return
	if drin:
		ton("ticktack", Vector3(0, 3, 0), 4.0, 2.0)
		ton("ratter", Vector3(0, 1, 0), 2.0, 1.2)
		pop(kasten, 0.12, 1.2)
	get_tree().create_timer(1.6).timeout.connect(func():
		if drin:
			ton("ei_mond", Vector3.ZERO, 2.0, 1.4)
			ton("bell", Vector3(0, 3, 0), 0.0, 1.8)
			main.chips(wo(Vector3(0, 1.4, 0)), Color(0.6, 0.85, 1.0), 26)
			sagen(RAUCH[z % RAUCH.size()], Vector3(0, 5.0, 0), 4.0)
		if s != main._my_id():
			_doppel_neu(s, w, z)
			return
		main._fade(func():
			main.teleport_to(Vector3(w[0].x, 0.0, w[0].y))
			main.show_banner("FÜNF MINUTEN FRÜHER", "Oh. Hier steht schon jemand.")
			_doppel_neu(s, w, z)))


func _doppel_neu(s: int, w: PackedVector2Array, z: int) -> void:
	_doppel_weg(s)
	var d := {"n": null, "weg": w, "t": 0.0, "i": 0, "seite": 0.0, "z": z, "satz": -1, "hand": -1.0, "p": Vector3(w[0].x, 0, w[0].y), "ph": 0.0}
	doppel[s] = d
	var pl = main._player(s)
	if headless or pl == null:
		return
	var vorn := Vector3(-sin(pl.yaw), 0, -cos(pl.yaw)) * 2.4
	d.p += vorn
	var skin: int = pl.skin if "skin" in pl else 0
	var fig: Dictionary = preload("res://figuren.gd").bauen(main, main, "holz", d.p, 0.0, skin, "", main.look.aussehen(main._pname(s), skin, pl))
	d["fig"] = fig
	d.n = fig.n
	(fig.n as Node3D).set_meta("darf_rein", true)
	d["blase"] = fk.blase(fig.n, 2.5)
	d.blase.visible = false
	main.chips(d.p + Vector3(0, 1, 0), Color(0.6, 0.85, 1.0), 20)
	main.play_sfx("pop", d.p, 0.0, 0.8)


func _doppel_weg(s: int) -> void:
	if doppel.has(s):
		if is_instance_valid(doppel[s].n):
			if not headless:
				main.chips(doppel[s].n.global_position + Vector3(0, 1, 0), Color(0.6, 0.85, 1.0), 20)
				main.play_sfx("pop", doppel[s].n.global_position, -2.0, 1.4)
			doppel[s].n.queue_free()
		doppel.erase(s)


func _sagt(d: Dictionary, text: String) -> void:
	if not d.has("blase"):
		return
	d.blase.text = text
	d.blase.visible = true
	main.play_sfx("br_mann", d.n.global_position + Vector3(0, 1.5, 0), -3.0, 1.1)


## Er stellt sich immer genau davor: will man rechts vorbei, will er auch rechts vorbei
func _doppel_bild(s: int, d: Dictionary, delta: float) -> void:
	var pl = main._player(s)
	d.t += delta
	if pl == null or d.t > STEHT + 80.0:
		_doppel_weg(s)
		return
	var ziel: Vector3 = d.p
	var tempo := 0.0
	var schau: Vector3 = main._flat(pl.global_position)
	if d.t < STEHT:
		var von: Vector3 = main._flat(pl.global_position)
		var vorn := Vector3(-sin(pl.yaw), 0, -cos(pl.yaw))
		if von.distance_to(d.p) < 14.0:   # wer weggeht, wird ihn los
			ziel = von + vorn * 1.9
			tempo = 3.6
		var k := int(d.t / 4.4)
		if k != d.satz and k < 5 and d.hand < 0.0:
			d.satz = k
			_sagt(d, SAGT[(int(d.z) + k * 4) % SAGT.size()] if k < 4 else TSCHUESS)
	else:   # jetzt läuft er los und macht alles noch einmal
		while d.i < d["weg"].size() and Vector3(d["weg"][d.i].x, 0, d["weg"][d.i].y).distance_to(d.p) < 1.2:
			d.i += 1
		if d.i >= d["weg"].size():
			_doppel_weg(s)
			return
		ziel = Vector3(d["weg"][d.i].x, 0, d["weg"][d.i].y)
		schau = ziel
		tempo = LAUF
	var alt: Vector3 = d.p
	d.p = (d.p as Vector3).move_toward(ziel, tempo * delta)
	if d.n == null or not is_instance_valid(d.n):
		return
	if d.t > STEHT and d.blase.visible:
		d.blase.visible = false
	var n: Node3D = d.n
	n.global_position = d.p
	var ri := schau - (d.p as Vector3)
	if ri.length() > 0.1:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-ri.x, -ri.z), minf(1.0, delta * 10.0))
	var v: float = alt.distance_to(d.p) / maxf(delta, 0.001)
	d.ph += v * delta * 2.6
	var f: Dictionary = d.fig
	var w := minf(0.8, v * 0.2)
	f.bein_l.rotation.x = sin(d.ph) * w
	f.bein_r.rotation.x = -sin(d.ph) * w
	f.arm_l.rotation.x = -sin(d.ph) * w
	f.arm_r.rotation.x = sin(d.ph) * w
	if d.hand >= 0.0:
		d.hand += delta
		f.arm_r.rotation.x = 1.35 + 0.18 * sin(d.hand * 16.0)
		if d.hand > 2.6:
			d.hand = -1.0
	# niemand läuft durch ihn hindurch
	var lp = main.local_player
	var ab_: Vector3 = main._flat(lp.global_position) - (d.p as Vector3)
	if d.t < STEHT and ab_.length() < 1.0 and lp.global_position.y < 2.5:
		lp.push = (ab_.normalized() if ab_.length() > 0.05 else Vector3.RIGHT) * 3.0


# ---------------------------------------------------------------- Handschlag

@rpc("any_peer", "call_local", "reliable")
func req_hand(wen: int) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or not doppel.has(wen) or doppel[wen].t > STEHT or main._flat(p.global_position).distance_to(doppel[wen].p) > 6.0:
		return
	merke("h", x("h") + 1)
	hand_fx.rpc(wen, x("h"))
	if s == wen:
		lohn([p], "banane", 2, "Du hast dir selbst die Hand gegeben. In deiner Tasche von vorhin war noch etwas.")


@rpc("authority", "call_local", "reliable")
func hand_fx(wen: int, n: int) -> void:
	if not doppel.has(wen) or headless or not is_instance_valid(doppel[wen].n):
		return
	var d: Dictionary = doppel[wen]
	d.hand = 0.0
	_sagt(d, HAND[n % HAND.size()])
	main.play_sfx("klatsch", d.p + Vector3(0, 1.2, 0), 0.0)
	main.play_sfx("funkeln", d.p, -4.0)
	main.chips(d.p + Vector3(0, 1.3, 0), Color(1.0, 0.85, 0.3), 12)


func bild(delta: float) -> void:
	fahrt_t += delta
	var los := smoothstep(0.0, 0.5, fahrt_t) * (1.0 - smoothstep(1.7, 3.2, fahrt_t))
	zeiger[0].rotation.z = zeiger[0].rotation.z + delta * (0.05 + 14.0 * los)
	zeiger[1].rotation.z = zeiger[1].rotation.z + delta * (0.6 + 40.0 * los)
	for i in raeder.size():
		raeder[i].rotation.z += delta * (0.4 + 12.0 * los) * (1.0 if i % 2 == 0 else -1.5)
	uhr_n.rotation.z = 0.05 * sin(uhr * 2.0) + 0.16 * los * sin(uhr * 38.0)
	schirm.rotation.y += delta * (0.2 + 9.0 * los)
	kasten.position.y = 0.28 * los * absf(sin(uhr * 13.0))
	kasten.rotation.z = 0.05 * los * sin(uhr * 21.0)


func target(p: Vector3) -> Array:
	for s in doppel:
		var d: Dictionary = doppel[s]
		if d.t < STEHT and d.hand < 0.0 and main._flat(p).distance_to(d.p) < 3.4 and fk.schaut(d.p + Vector3(0, 1.2, 0), 3.4, 0.8):
			return ["hand", s]
	if drin and fahrt_t > 4.0 and not doppel.has(main._my_id()) and main._flat(p).distance_to(node.position) < 5.5 and fk.schaut(wo(Vector3(0, 1.4, 0)), 5.0, 0.8):
		return ["zeit", 0]
	return []


func prompt(t: Array) -> String:
	if t[0] == "zeit":
		return "[E] In die Wanne steigen und fünf Minuten zurückreisen"
	return "[E] Dir selbst die Hand geben" if int(t[1]) == main._my_id() else tr("[E] Dem %s von vorhin die Hand geben") % main._pname(int(t[1]))


func probe() -> Array:
	var f := []
	var p := wo(Vector3(0, 0, -6.0))
	var w := PackedVector2Array()
	for i in 20:
		w.append(Vector2(p.x + i * 0.5, p.z))
	ruhe = {}
	req_reise(PackedVector2Array([Vector2(NAN, 0)]))
	req_reise(PackedVector2Array([Vector2(9000, 0)]))
	if x("n") != 0:
		f.append("zeit: falscher Weg zählt")
	main.local_player.global_position = wo(Vector3(0, 0.2, -4))
	req_reise(w)
	if not doppel.has(1):
		if headless:
			f.append("zeit: kein Doppelgänger")
		else:
			_doppel_neu(1, w, 0)
	if doppel.has(1):
		main.local_player.global_position = Vector3(p.x, 0.2, p.z)
		req_hand(1)
		if x("h") != 1:
			f.append("zeit: Hand zählt nicht")
		doppel[1].t = STEHT
		for i in 200:
			if doppel.has(1):
				_doppel_bild(1, doppel[1], 0.1)
		if doppel.has(1):
			f.append("zeit: er läuft nicht zu Ende")
	if x("n") != 1:
		f.append("zeit: %d Reisen" % x("n"))
	return f


func bilder() -> Array:
	return [["zeit", Vector3(-1.2, 0, -5.4), Vector3(0, 0.8, 0), 0.45, Callable(), 0.08],
		["zeit_ich", Vector3(0.6, 0, -6.2), Vector3(-0.4, 0.6, 0), 0.45, func():
			var p := wo(Vector3(-0.4, 0, -3.4))
			_doppel_neu(1, PackedVector2Array([Vector2(p.x, p.z)]), 1)
			doppel[1].p = p
			await get_tree().create_timer(0.8).timeout, 0.05]]
