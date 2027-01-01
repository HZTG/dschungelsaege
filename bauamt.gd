extends "res://bauwesen.gd"
## Runde 224: Nörgelbert, der Biber vom Bauamt. Steht ein Haus noch nicht lange, kommt er vom Südtor, klappt seinen Zollstock aus, misst,
## knabbert zur Probe an der Ecke und findet immer etwas. Wer ihm mit [E] fünf Stämme zusteckt, bekommt sofort den grünen Stempel und
## eine kleine Prämie. Ohne Holz stempelt er mal, mal brummelt er nur. Passieren kann nie etwas.
## Der Gastgeber schaltet die Abschnitte weiter (phase), jeder Rechner spielt sie selbst. Gespeichert: prog.bauamt {gut: {Haus: 1}}.

const TEMPO := 2.4
const HOLZ := 5
const PRAEMIE := 0.08
const ERST := [70.0, 130.0]      # so lange nach dem letzten fertigen Haus kommt er
const PAUSE := [600.0, 1000.0]   # danach schaut er sich ab und zu eins von den alten an
const WARTET := 50.0
const DAUER := {"misst": 13.0, "nagt": 5.0, "urteil": WARTET, "frisst": 5.5, "gut": 5.0, "schlecht": 5.0}
const GLIEDER := 6
const GLIED := 0.5
const MAENGEL := ["Das Haus ist genau zwei Biber zu hoch!", "Die Tür geht von innen auf der falschen Seite auf!", "Das Dach ist oben. Sehr verdächtig!", "Hier fehlt ein Damm. Jedes Haus braucht einen Damm!",
	"Ich habe 400 Nägel gezählt. Erlaubt sind 399!", "Das Holz schmeckt nicht nach Vorschrift!", "Die Wand steht gerade. Wer hat das erlaubt?"]
const KOMMT := ["Bauamt! Keiner bewegt das Haus!", "Guten Tag, ich messe nur kurz alles.", "Bauamt! Ich rieche frisches Holz!"]

var k := ""                 # dieses Haus prüft er
var ph := ""                # kommt, misst, nagt, urteil, frisst, gut, schlecht, geht
var nr := 0
var pt := 0.0
var t := 0.0
var in_s := 90.0            # Host: bis zum nächsten Besuch
var dran: Array = []        # Host: frisch gebaute Häuser
var glieder: Array = []
var brett: Node3D
var stempel: Node3D
var stamm: MeshInstance3D
var plaketten := {}         # Haus -> Knoten
var acc := 0.0


func bauen() -> void:
	node = Node3D.new()
	node.name = "BauAmt"
	node.set_meta("baustelle", true)
	main.add_child(node)
	mensch("AmtBiber", 2.1)
	stueck("AmtBiberSchwanz")
	w.n.set_meta("baustelle", true)
	w.n.visible = false
	brett = fk.teil(w.arm_l, BAU224, "AmtBrett", Vector3(-0.1, -0.35, -0.18))
	brett.rotation.x = -0.9
	stempel = fk.teil(w.arm_r, BAU224, "AmtStempel", Vector3(0.1, -0.45, -0.1))
	var halter := Node3D.new()
	w.k.add_child(halter)
	halter.position = Vector3(0.42, 0.55, -0.35)
	halter.scale = Vector3.ONE * 1.5
	var an: Node3D = halter
	for i in GLIEDER:
		var g: MeshInstance3D = fk.teil(an, BAU224, "AmtZoll", Vector3(0.0, 0.0 if i == 0 else GLIED, 0.02 * (i % 2)))
		glieder.append(g)
		an = g
	stamm = MeshInstance3D.new()
	stamm.mesh = main.log_mesh
	stamm.material_override = main.log_mat
	stamm.scale = Vector3(0.35, 0.3, 0.35)
	stamm.rotation = Vector3(0, 0, PI / 2)
	stamm.position = Vector3(0, 0.98, -0.5)
	w.k.add_child(stamm)
	_zeug()


## Die Uhr für kleine Ereignisse (ereignisse.gd) darf ihn aufhalten, wenn gerade schon viel los ist
func darf_kommen() -> bool:
	var uhr = main.get("ereignisse")
	return uhr == null or not uhr.has_method("darf") or uhr.darf("besuch:bauamt")


## aus baustellen.fertig_fx
func fertig(was: String) -> void:
	if host() and main.baustellen.BAU.has(was):
		dran.erase(was)
		dran.append(was)
		in_s = randf_range(ERST[0], ERST[1])


func gut() -> Dictionary:
	return main.prog.get("bauamt", {}).get("gut", {})


func _kandidat() -> String:
	var b: Node = main.baustellen
	var l: Array = dran.filter(func(x): return b.steht(x) and not gut().has(x))
	if l.is_empty():
		l = b.BAU.keys().filter(func(x): return b.steht(x) and not x in b.SPASS and not gut().has(x))
	return l.pick_random() if not l.is_empty() else ""


func platz(was: String) -> Vector3:
	var g: Array = main.baustellen._grund(was)
	return main._flat(g[0] * Vector3(minf(1.6, g[1] * 0.25), 0, -g[2] * 0.5 - 1.1))


# ---------------------------------------------------------------- Host: wann er kommt und wie es weitergeht

func _host(delta: float) -> void:
	if ph != "":
		if pt > float(DAUER.get(ph, 60.0)) or ph in ["kommt", "geht"] and _da():
			_weiter()
		return
	in_s -= delta
	if in_s > 0.0:
		return
	in_s = 20.0
	if main.baustellen.alle or not main.tutor.fertig() or fk.richtfest.laeuft() or main.day_time > 0.75 or main.day_time < 0.25:
		return
	var was := _kandidat()
	if was == "" or not main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(platz(was)) < 90.0) or not darf_kommen():
		return
	dran.erase(was)
	in_s = randf_range(PAUSE[0], PAUSE[1])
	phase.rpc(was, "kommt", randi() % 100)


func _da() -> bool:
	return main._flat(w.n.position).distance_to(_ziel()) < 0.4 or pt > 75.0


func _weiter() -> void:
	match ph:
		"kommt":
			phase.rpc(k, "misst", nr)
		"misst":
			phase.rpc(k, "nagt", nr)
		"nagt":
			phase.rpc(k, "urteil", nr)
		"urteil":
			phase.rpc(k, "gut" if nr % 2 == 0 else "schlecht", nr)
		"frisst":
			phase.rpc(k, "gut", nr)
		"gut", "schlecht":
			phase.rpc(k, "geht", nr)
		"geht":
			phase.rpc(k, "", 0)


@rpc("any_peer", "call_local", "reliable")
func req_holz() -> void:
	if not multiplayer.is_server() or ph != "urteil":
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or main._flat(p.global_position).distance_to(main._flat(w.n.position)) > 12.0:
		return
	if main.carry_list.get(s, []).size() + int(main.wood_store) < HOLZ:
		main._tell(s, "Dafür brauchst du fünf Stämme, auf der Schulter oder im Lager.")
		return
	fk.badehaus.holz_nehmen(s, HOLZ)
	var m: float = fk.preis(PRAEMIE)
	main.money += m
	main._send_team(0, "")
	phase.rpc(k, "frisst", nr)
	main._tell(s, tr("Der Biber steckt dir heimlich %s zu. Pssst!") % main.fmt(m))


@rpc("authority", "call_local", "reliable")
func phase(was: String, neu: String, n: int) -> void:
	if was != "" and not main.baustellen.BAU.has(was):
		return
	var vorher := ph
	k = was
	ph = neu
	nr = n
	pt = 0.0
	w["pfad"] = []
	match neu:
		"kommt":
			w.n.position = LP.MITTE + Vector3(0, 0, LP.TOR_R - 3.0)
			if w.n.position.distance_to(platz(k)) > 34.0:
				w.n.position = _naeher(platz(k))
			_sagt(KOMMT[n % KOMMT.size()])
		"misst":
			_sagt("Mal sehen. Breite, Höhe, Gemütlichkeit.")
		"nagt":
			_sagt("Und jetzt die Knabberprobe!")
		"urteil":
			_sagt([tr(MAENGEL[n % MAENGEL.size()]), tr("Da hilft nur ein Formular. Oder fünf leckere Stämme.")])
		"frisst":
			_sagt("Welcher Mangel? Ich sehe keinen Mangel. Mjam!")
		"gut":
			_sagt("Genehmigt! Ein Prachthaus!" if vorher == "frisst" else "Na gut, ich habe gleich Feierabend. Genehmigt!")
			var d: Dictionary = daten("bauamt")
			d.get_or_add("gut", {})[k] = 1
		"schlecht":
			_sagt("Ich komme wieder! Und dann bringe ich Hunger mit!")
	_zeug()


## Auf seinem Weg vom Tor schon ein Stück weiter, sonst dauert es ewig
func _naeher(ziel: Vector3) -> Vector3:
	var s: Array = strecke(LP.MITTE + Vector3(0, 0, LP.TOR_R - 3.0), ziel)
	var rest := 30.0
	for i in range(s.size() - 1, 0, -1):
		var l: float = (s[i] as Vector3).distance_to(s[i - 1])
		if l >= rest:
			return (s[i] as Vector3).move_toward(s[i - 1], rest)
		rest -= l
	return s[0]


func _sagt(text) -> void:
	sag(text if text is Array else tr(text))


func _ziel() -> Vector3:
	return main._flat(_naeher(platz(k)) if ph == "geht" else platz(k))


func _zeug() -> void:
	for g in glieder:
		g.visible = ph in ["misst"]
	stempel.visible = ph in ["gut"]
	stamm.visible = ph == "frisst"
	brett.visible = ph != "misst" and ph != "frisst"


# ---------------------------------------------------------------- Ansehen

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	t += delta
	pt += delta
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		_plaketten()
	if host():
		_host(delta)
	w.n.visible = ph != "" and not (ph == "geht" and _da()) and fk.nah(w.n, 75.0)
	rede_tick(delta)
	if ph != "":
		_bild(delta)


func _bild(delta: float) -> void:
	var g: Array = main.baustellen._grund(k)
	var ry: float = g[0].basis.get_euler().y + PI
	var kopf_: Node3D = w.kopf
	kopf_.rotation = Vector3.ZERO
	w.k.rotation = Vector3.ZERO
	w.k.position = Vector3.ZERO
	w.arm_l.rotation = Vector3(0.9, 0, 0)
	w.arm_r.rotation = Vector3.ZERO
	if ph in ["kommt", "geht"]:
		if not gehen(w, _ziel(), TEMPO, delta):
			FIGUREN.schritt(w.beine, w.get("schritt", 0.0) * 1.5, 0.7)
			w.k.rotation.z = sin(float(w.get("schritt", 0.0)) * 1.5) * 0.12   # watschelt
			w.arm_r.rotation.x = sin(float(w.get("schritt", 0.0)) * 1.5) * 0.6
			return
	elif w.n.position.distance_to(platz(k)) > 0.3:
		gehen(w, platz(k), TEMPO * 1.5, delta)
	FIGUREN.schritt(w.beine, 0.0, 0.0)
	var vor := pt - delta
	match ph:
		"misst":
			w.n.rotation.y = lerp_angle(w.n.rotation.y, ry, minf(1.0, delta * 6.0))
			w.arm_r.rotation.x = 0.9
			kopf_.rotation.x = 0.35 * clampf(pt / 4.0, 0.0, 1.0)
			for i in GLIEDER:
				var auf := clampf(pt / 0.7 - i, 0.0, 1.0)
				var wackel := sin(t * 3.0 + i) * 0.05 * minf(pt * 0.3, 1.0)
				if pt > 10.0:   # er klappt ihm auf den Kopf
					auf = 1.0 - clampf((pt - 10.0) * 3.5, 0.0, 1.0)
				glieder[i].rotation.x = (1.0 - auf) * (PI * 0.97 if i > 0 else 0.0) * (1.0 if i % 2 == 0 else -1.0) + wackel
			if int(vor / 0.7) != int(pt / 0.7) and pt < 5.0:
				main.play_sfx("klack", w.n.position, -8.0, 0.9 + pt * 0.08)
			if vor < 10.3 and pt >= 10.3:
				main.play_sfx("scheppern", w.n.position, -8.0, 1.5)
				main.play_sfx("quiek", w.n.position, -8.0, 1.2)
				_sagt("Au! Das notiere ich auch!")
			if pt > 10.2:
				kopf_.rotation = Vector3(-0.5 + minf(pt - 10.2, 1.0) * 0.5, sin(pt * 14.0) * 0.25 * maxf(0.0, 12.0 - pt), 0)
		"nagt":
			w.n.rotation.y = lerp_angle(w.n.rotation.y, ry, minf(1.0, delta * 6.0))
			w.k.rotation.x = -0.35
			kopf_.rotation.x = -0.1 + sin(pt * 22.0) * 0.12
			w.arm_l.rotation.x = 1.5
			w.arm_r.rotation.x = 1.5
			_knabbern(vor)
		"urteil":
			_zu_mir(delta)
			w.arm_r.rotation.x = 1.35 + sin(t * 2.0) * 0.08      # hält die Pfote auf
			w.beine[0].rotation.x = 0.35 * maxf(0.0, sin(t * 9.0))  # tippt mit dem Fuß
			kopf_.rotation.z = sin(t * 1.3) * 0.12
		"frisst":
			_zu_mir(delta)
			w.arm_l.rotation.x = 1.9
			w.arm_r.rotation.x = 1.9
			stamm.scale = Vector3(0.35, 0.3, 0.35) * maxf(0.05, 1.0 - pt / 5.0)
			kopf_.rotation.x = sin(pt * 24.0) * 0.12
			_knabbern(vor)
		"gut":
			_zu_mir(delta)
			w.arm_r.rotation.x = 2.4 if pt < 0.8 else (0.7 if pt < 1.4 else 2.5 + sin(t * 8.0) * 0.3)
			if vor < 0.8 and pt >= 0.8:
				main.play_sfx("bumm", w.n.position, -4.0, 1.4)
				acc = 0.0
				main.confetti_at(tafel(k) + Vector3(0, 1.6, 0))
		"schlecht":
			_zu_mir(delta)
			kopf_.rotation.y = sin(t * 7.0) * 0.5
			w.arm_r.rotation.x = 1.4
			w.arm_r.rotation.z = sin(t * 7.0) * 0.2
			if vor < 0.1:
				main.play_sfx("biber", w.n.position, -4.0, 0.8)


func _zu_mir(delta: float) -> void:
	var d: Vector3 = main.local_player.global_position - w.n.position
	w.n.rotation.y = lerp_angle(w.n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 4.0))


func _knabbern(vor: float) -> void:
	if int(vor * 3.0) == int(pt * 3.0) or not fk.nah(w.n, 30.0):
		return
	main.play_sfx("ratter", w.n.position, -14.0, randf_range(1.5, 1.9))
	main.chips(w.n.global_transform * Vector3(0, 0.95, -0.6), Color(0.95, 0.8, 0.5), 4)


# ---------------------------------------------------------------- Grüne Plakette am Haus (Pfosten, wo vorher die Bautafel stand)

func tafel(was: String) -> Vector3:
	return main._flat(main.baustellen.tafel_ort(was))


func _plaketten() -> void:
	for was in gut():
		if plaketten.has(was) or not main.baustellen.BAU.has(was) or not main.baustellen.steht(was) or was == k and ph == "gut" and pt < 0.8:
			continue
		var n := Node3D.new()
		n.name = "Plakette_" + was
		n.set_meta("darf_rein", true)
		node.add_child(n)
		n.position = tafel(was)
		n.rotation.y = main.baustellen._grund(was)[0].basis.get_euler().y
		fk.kiste(n, Vector3(0.12, 1.15, 0.12), Vector3(0, 0.57, 0), Color(0.5, 0.33, 0.18))
		fk.teil(n, BAU224, "AmtPlakette", Vector3(0, 1.2, -0.09))
		plaketten[was] = n
		if was == k and not headless:
			n.scale = Vector3(1, 0.05, 1)
			n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if ph != "urteil" or not w.n.visible or not fk.nah(w.n, 4.0):
		return []
	return ["ba"] if fk.schaut(w.n.global_position + Vector3(0, 0.9, 0), 3.8, 0.85) else []


func prompt(_tg: Array) -> String:
	return "[E] Dem Biber fünf Stämme zustecken"


func use(_tg: Array) -> void:
	req_holz.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var war := [main.local_player.global_position, main.wood_store, main.money, main.prog.get("bauamt"), main.carry_list.get(1, []).duplicate()]
	main.prog["bauamt"] = {"gut": {}}
	phase("taverne", "kommt", 1)
	if w.n.position.distance_to(platz("taverne")) > 45.0:
		f.append("bauamt Start")
	for soll in ["misst", "nagt", "urteil"]:
		_weiter()
		if ph != soll:
			f.append("bauamt %s statt %s" % [ph, soll])
	main.local_player.global_position = platz("taverne")
	w.n.position = platz("taverne")
	main._set_carry_list(1, [])
	main.wood_store = HOLZ - 1
	req_holz()
	if ph != "urteil" or main.wood_store != HOLZ - 1:
		f.append("bauamt ohne Holz")
	main.wood_store = 50
	req_holz()
	if ph != "frisst" or main.wood_store != 50 - HOLZ:
		f.append("bauamt Holz %s %d" % [ph, main.wood_store])
	_weiter()
	if ph != "gut" or not gut().has("taverne"):
		f.append("bauamt Stempel")
	pt = 2.0
	_plaketten()
	if not plaketten.has("taverne"):
		f.append("bauamt Plakette")
	else:
		plaketten.taverne.queue_free()
		plaketten.erase("taverne")
	_weiter()
	_weiter()
	if ph != "":
		f.append("bauamt geht nicht")
	main.local_player.global_position = war[0]
	main.wood_store = war[1]
	main.money = war[2]
	main._set_carry_list(1, war[4])
	if war[3] == null:
		main.prog.erase("bauamt")
	else:
		main.prog["bauamt"] = war[3]
	return f


func posen() -> void:
	for e in [["ba_kommt", "kommt", 1.5], ["ba_misst", "misst", 7.5], ["ba_klapp", "misst", 10.6], ["ba_nagt", "nagt", 1.5], ["ba_urteil", "urteil", 1.5], ["ba_frisst", "frisst", 1.5], ["ba_gut", "gut", 2.2], ["ba_schlecht", "schlecht", 1.5]]:
		main.shot_posen.append([e[0], func():
			main.day_time = 0.4
			phase("taverne", e[1], 1)
			if e[1] != "kommt":
				w.n.position = platz("taverne")
			pt = maxf(0.0, float(e[2]) - 2.0) if e[1] != "gut" else 0.0
			var xf: Transform3D = main.baustellen._grund("taverne")[0]
			var von: Vector3 = platz("taverne") + xf.basis * (Vector3(3.2, 0.1, -3.6) if e[1] == "misst" else Vector3(1.6, 0.1, -3.0))
			if e[1] == "kommt":
				await get_tree().create_timer(1.5).timeout
				von = w.n.global_transform * Vector3(1.6, 0.1, -4.5)
				main._pose(von, w.n.position + Vector3(0, 0.9, 0), 0.0)
				return
			main._pose(von, platz("taverne") + Vector3(0, 1.5 if e[1] == "misst" else 0.9, 0), 0.0)
			while pt < float(e[2]):
				await get_tree().process_frame])
