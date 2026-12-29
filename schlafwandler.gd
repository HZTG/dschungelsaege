extends "res://nacht217.gd"
## Runde 217 (i7) Schlafwandler: einer eurer Helfer läuft mit Zipfelmütze und ausgestreckten Armen durch den Wald und redet im Schlaf. Nehmt ihn an
## die Hand und bringt ihn zu seinem Bett, das irgendwo im Wald steht. Knackende Äste, quakende Frösche, Rennen und Hacken wecken ihn auf.
## Zu viert: einer führt, die anderen heben Äste weg und machen "Pssst!" bei den Fröschen.
## st: o, p (wo er ist), bett, br (Drehung), ph (da, hand, bett, zu, wach), art, name, hand (Spieler), wach 0..1, ast (Orte), ab_ (Bits: weg), quak, still (Bits)

const TEMPO_MAX := 7.2        # schneller führen weckt ihn
const ABSTAND := 1.25
const AESTE := 7
const BLASE := 0.11
const IM_SCHLAF := ["Nein, Mama, der Baum hat angefangen.", "Zwei Brötchen und eine Kettensäge, bitte.", "Ich bin gar nicht müde. Ich bin ein Stuhl.", "Halt! Das ist mein Käse! Der heißt Bernd!",
	"Und eins, und zwei, und alle Bäume Popo wackeln ...", "Schatz, das Eichhörnchen hat schon wieder angerufen.", "Ich kann fliegen. Ich will nur nicht.", "Psst. Ich verstecke mich in meiner Hose.",
	"Der Chef? Der hackt wie ein Pudding. Sag ihm das nicht.", "Rückwärts einparken ... links, links ... das andere Links ..."]
const FAST := ["Hm? Wer hat das Licht angemacht?", "Mmh ... war das mein Bauch?", "Fünf Minuten noch ...", "Hallo? Ist da ein Wecker?"]
const GEWECKT := ["AAAH! Wo bin ich? Warum habe ich so kalte Füße? Und warum hältst DU meine Hand?!", "WAS? WIE? Ich habe NICHT geschlafen! Ich habe nur sehr lange geblinzelt!",
	"HILFE! Ach, du bist es. Sag das bloß keinem. Und den Bernd auch nicht."]
const ZUGEDECKT := ["Mmmh. Du riechst nach Baum, Mama.", "Gute Nacht, Bernd. Gute Nacht, Kettensäge. Gute Nacht, Chef mit den Puddingarmen.", "Zzz ... noch eine Geschichte ... die mit dem dicken Affen ..."]

var spur: Array = []          # Host: wo der Führende gelaufen ist
var send_t := 0.0
var tempo_t := {}             # Host: Spieler -> [Ort, Tempo]
var quak_t := 3.0
var rede_t := 4.0
var ziel := Vector3.ZERO
var ast_vor := -1


func _init() -> void:
	titel_n = "Schlafwandler!"
	satz_n = "Einer eurer Helfer läuft schlafend durch den Wald. Nehmt ihn an die Hand und bringt ihn leise ins Bett!"
	farbe = Color(0.55, 0.7, 1.0)
	ruf = ["gast_schnarch", 1.0]


func mitte() -> Vector3:
	return st.get("p", o_())


func zeig_ort() -> Vector3:
	return st.bett if st.get("ph", "") in ["hand", "bett"] else mitte()


func anfang(o: Vector3) -> Dictionary:
	var hw: Array = main.prog.get("hw", [])
	var w: Dictionary = hw.pick_random() if not hw.is_empty() else {}
	var bett := Vector3.INF
	for weit in [[38.0, 52.0], [28.0, 60.0], [18.0, 60.0]]:
		if bett == Vector3.INF:
			bett = buehne(o, weit[0], weit[1], 1.9)
	if bett == Vector3.INF:
		return {}
	var aeste := PackedVector3Array()
	var froesche := PackedVector3Array()
	var quer := (bett - o).normalized().rotated(Vector3.UP, PI / 2)
	for k in AESTE:
		var q := o.lerp(bett, (k + 1.0) / (AESTE + 1.0)) + quer * randf_range(-2.6, 2.6)
		if main._trees_near(q, 0.6).is_empty():
			aeste.append(q)
	for k in 2:
		var q := buehne(o.lerp(bett, 0.35 + 0.35 * k) + quer * (3.0 if k == 0 else -3.0), 0.0, 5.0, 0.6)
		if q != Vector3.INF:
			froesche.append(q)
	spur.clear()
	ziel = o
	return {"o": o, "p": o, "bett": bett, "br": atan2((bett - o).x, (bett - o).z), "ph": "da", "art": clampi(int(w.get("kind", 0)), 0, 6), "name": str(w.get("n", "Nachbar Norbert")), "hand": 0, "wach": 0.0,
		"ast": aeste, "ab_": 0, "quak": froesche, "still": 0}


func kahl() -> Array:
	return [[st.bett, 1.7]]


# ---------------------------------------------------------------- Host

func host_takt(delta: float) -> void:
	var p: Vector3 = st.p
	for pl in main.players_node.get_children():
		var a: Array = tempo_t.get_or_add(pl.peer_id, [pl.global_position, 0.0])
		a[1] = lerpf(a[1], main._flat(pl.global_position).distance_to(main._flat(a[0])) / maxf(delta, 0.001), minf(1.0, delta * 5.0))
		a[0] = pl.global_position
	var alt := p
	match str(st.ph):
		"da":
			if p.distance_to(ziel) < 0.5 or t_ > 9.0:
				t_ = 0.0
				ziel = o_() + Vector3(randf_range(-3.5, 3.5), 0, randf_range(-3.5, 3.5))
			p = p.move_toward(ziel, delta * 0.9)
			if not main._trees_near(p, 0.4).is_empty():
				p = alt
				ziel = o_()
		"hand":
			var gleich: bool = p.distance_to(st.bett) < 3.4        # die letzten Schritte geht er allein, er riecht sein Kissen
			p = p.move_toward(st.bett, delta * 2.0) if gleich else _gefuehrt(p, delta)
			if st.is_empty() or st.ph != "hand":
				return
			if p.distance_to(st.bett) < 1.4:
				setze({"p": st.bett, "ph": "bett", "hand": 0, "wach": 0.0})
				fx.rpc("hingelegt", [])
				return
		"wach":
			if t_ > 5.5:
				p = p.move_toward(st.bett, delta * 6.0)
				if p.distance_to(st.bett) < 0.3 or t_ > 25.0:
					setze({"p": st.bett, "ph": "zu"})
		"zu":
			if t_ > 40.0:
				schluss()
				return
	send_t -= delta
	if p != alt:
		st.p = p
		if send_t <= 0.0:
			send_t = 0.12
			_wo.rpc(p, float(st.wach))


@rpc("authority", "call_remote", "unreliable_ordered")
func _wo(p: Vector3, w: float) -> void:
	if laeuft():
		st["p"] = p
		st["wach"] = w


func _gefuehrt(p: Vector3, delta: float) -> Vector3:
	var f = main._player(int(st.hand))
	if f == null or main._flat(f.global_position).distance_to(p) > 9.0:
		setze({"ph": "da", "hand": 0, "o": p, "p": p})
		ziel = p
		return p
	var q: Vector3 = main._flat(f.global_position)
	if spur.is_empty() or q.distance_to(spur.back()) > 0.3:
		spur.append(q)
	while spur.size() > 1 and p.distance_to(spur[0]) < 0.35:
		spur.pop_front()
	if p.distance_to(q) > ABSTAND and not spur.is_empty():
		p = p.move_toward(spur[0], delta * clampf(p.distance_to(q) * 2.4, 1.0, 7.6))
	var w := float(st.wach) - delta * (0.1 if f.schleicht else 0.045)
	if tempo_t[f.peer_id][1] > TEMPO_MAX:
		w += delta * 0.38
	for pl in leute(p, 14.0):
		if pl.chopping:
			w += delta * 0.16
	for k in st.ast.size():
		if not int(st.ab_) >> k & 1 and p.distance_to(st.ast[k]) < 0.8:
			w += 0.27
			setze({"ab_": int(st.ab_) | 1 << k})
			fx.rpc("knack", [st.ast[k]])
	quak_t -= delta
	if quak_t <= 0.0:
		quak_t = 2.6
		for k in st.quak.size():
			if not int(st.still) >> k & 1 and p.distance_to(st.quak[k]) < 9.0:
				w += 0.12
				fx.rpc("quak", [k])
	st.wach = clampf(w, 0.0, 1.0)
	if w >= 1.0:
		setze({"p": p, "ph": "wach", "hand": 0, "wach": 1.0})
		fx.rpc("wach", [randi() % GEWECKT.size()])
		merke("nacht", "geweckt", int(stand("nacht").get("geweckt", 0)) + 1)
	return p


func wunsch(s: int, was: String, i: int) -> void:
	var pl: Vector3 = main._flat(main._player(s).global_position)
	match was:
		"hand":
			if st.ph == "da" and pl.distance_to(st.p) < 4.0:
				spur = [pl]
				setze({"ph": "hand", "hand": s})
				fx.rpc("hand", [s])
			elif st.ph == "hand" and int(st.hand) == s:
				setze({"ph": "da", "hand": 0, "o": st.p, "p": st.p})
				ziel = st.p
		"ast":
			if i >= 0 and i < st.ast.size() and not int(st.ab_) >> i & 1 and pl.distance_to(st.ast[i]) < 4.0:
				setze({"ab_": int(st.ab_) | 1 << i})
				fx.rpc("weg", [st.ast[i]])
		"psst":
			if i >= 0 and i < st.quak.size() and not int(st.still) >> i & 1 and pl.distance_to(st.quak[i]) < 5.0:
				setze({"still": int(st.still) | 1 << i})
				fx.rpc("still", [i])
		"decke":
			if st.ph == "bett" and pl.distance_to(st.bett) < 4.5:
				setze({"ph": "zu"})
				fx.rpc("zu", [randi() % ZUGEDECKT.size()])
				geschafft(leute(st.bett, 30.0).map(func(p): return p.peer_id), 6.0, "banane", 2, "Leise wie eine Feder! Unter dem Kopfkissen lag noch etwas für dich.")


# ---------------------------------------------------------------- Alle

func neuer_stand(d: Dictionary) -> void:
	if d.has("ph") and d.ph in ["zu", "wach"]:
		strahl_an = false
	elif d.has("o") and d.has("bett"):
		strahl_an = true
	if not bau.is_empty() and d.has("ab_"):
		for k in bau.aeste.size():
			if int(st.ab_) >> k & 1 and bau.aeste[k]:
				bau.aeste[k].queue_free()
				bau.aeste[k] = null


func aufbau() -> void:
	var n: Node3D = bau.n
	n.position = Vector3.ZERO
	var b := Node3D.new()
	n.add_child(b)
	b.position = st.bett
	b.rotation.y = st.br
	teil("Bett", b)
	bau["decke"] = teil("Decke", b, Vector3(0, 0.2, 0))
	fk.teil(b, "camp213", "NwLaterne", Vector3(0.95, 0.25, 1.0)).material_override = main.zonen.blick_stoff
	fk.kollision(b, [[Vector3(1.25, 0.6, 2.3), Vector3(0, 0.3, 0)]])
	bau["bett"] = b
	var f: Node3D = main._make_helper(int(st.art))
	n.add_child(f)
	f.position = st.p
	bau["f_"] = f
	bau["arm"] = f.get_node_or_null("arm")
	var bb: AABB = (f.get_child(0) as MeshInstance3D).mesh.get_aabb()
	var kopf: Vector2 = [Vector2(1.42, 0.0), Vector2(1.08, -0.3), Vector2(1.32, -0.1), Vector2(2.02, -0.45), Vector2(1.66, 0.0), Vector2(1.34, -0.1), Vector2(2.3, -0.1)][int(st.art)]
	bau["hoch"] = minf(kopf.x, bb.end.y)
	teil("Zipfel", f, Vector3(0, bau.hoch, kopf.y), 0.4, 1.15 if int(st.art) in [3, 6] else 0.95)
	bau["zzz"] = fk.schild(f, "Zzz", Vector3(0.45, bau.hoch + 0.7, 0), 60, Color(0.75, 0.85, 1.0))
	bau.zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bau.zzz.outline_size = 14
	bau.zzz.outline_modulate = Color(0.1, 0.12, 0.3)
	bau["aeste"] = []
	for k in st.ast.size():
		if int(st.ab_) >> k & 1:
			bau.aeste.append(null)
			continue
		var a: MeshInstance3D = fk.teil(n, "einfall168", "AstBruch", st.ast[k] + Vector3(0, 0.05, 0), k * 1.7, 0.9)
		a.material_override = main.zonen.blick_stoff
		bau.aeste.append(a)
	bau["fr"] = []
	for k in st.quak.size():
		var q := Node3D.new()
		n.add_child(q)
		q.position = st.quak[k]
		q.rotation.y = k * 2.0
		var fr: MeshInstance3D = fk.teil(q, "wunschdinge", "TierFrosch", Vector3.ZERO, 0.0, 0.55)
		fr.material_override = main.zonen.blick_stoff
		bau.fr.append(q)
	bau["yaw"] = 0.0
	bau["weg"] = 0.0
	_versteckt(true)


## Der echte Helfer im Camp ist so lange weg
func _versteckt(an: bool) -> void:
	var hw: Array = main.prog.get("hw", [])
	for i in mini(hw.size(), main.worker_vis.size()):
		if str(hw[i].get("n", "")) == str(st.get("name", "?")):
			main.worker_vis[i].node.visible = not an


func abbau() -> void:
	if not bau.is_empty():
		_versteckt(false)
	schau_zeigen(false)
	super()


func bewegen(delta: float) -> void:
	var f: Node3D = bau.f_
	var alt := f.position
	var liegt: bool = st.ph in ["bett", "zu"]
	var beine: Array = f.get_meta("beine", [])
	var b: Node3D = bau.bett
	bau.decke.visible = st.ph == "zu"
	if liegt:
		f.global_transform = b.global_transform * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.62, 1.0 - bau.hoch * minf(1.0, 1.7 / bau.hoch))).scaled_local(Vector3.ONE * minf(1.0, 1.7 / bau.hoch))
		for x in beine:
			x.rotation.x = 0.0
		if bau.arm:
			bau.arm.rotation.x = 0.1 * sin(uhr * 1.6)
	else:
		f.scale = Vector3.ONE
		f.position = alt.lerp(st.p, minf(1.0, delta * 9.0)) if alt.distance_to(st.p) < 12.0 else st.p
		f.position.y = 0.0
		var v := (f.position - alt) / maxf(delta, 0.001)
		var geht := clampf(v.length() / 2.0, 0.0, 1.0)
		if v.length() > 0.2:
			bau.yaw = lerp_angle(bau.yaw, atan2(-v.x, -v.z), minf(1.0, delta * 6.0))
		bau.weg += v.length() * delta
		f.rotation = Vector3(0, bau.yaw, sin(uhr * 1.7) * 0.09)
		f.position.y = absf(sin(bau.weg * 3.4)) * 0.07 * geht
		main.FIGUREN.schritt(beine, bau.weg * 3.4, 0.55 * geht)
		if bau.arm:      # Arme nach vorn, wie sich das gehört
			bau.arm.rotation.x = 1.5 + sin(uhr * 1.7) * 0.08 if st.ph != "wach" else 2.6 + sin(uhr * 22.0) * 0.4
	bau.fr.map(func(q): q.scale = Vector3.ONE * (1.0 + 0.05 * sin(uhr * 3.0)))
	var w := float(st.wach)
	bau.zzz.text = "Zzz" if w < 0.35 else ("Zz?" if w < 0.7 else "z?!")
	bau.zzz.modulate = Color(0.75, 0.85, 1.0).lerp(Color(1.0, 0.45, 0.3), w)
	bau.zzz.position.y = bau.hoch + 0.65 + 0.15 * sin(uhr * 1.6)
	bau.zzz.visible = st.ph != "wach"
	schau_zeigen(st.ph == "hand" and ich_ab(st.p) < 16.0, 420.0, 74.0)
	rede_t -= delta
	if rede_t <= 0.0 and ich_ab(f.position) < 28.0:
		rede_t = randf_range(6.5, 9.5)
		if st.ph in ["da", "hand"]:
			spricht("er", f, bau.hoch + 1.0, IM_SCHLAF.pick_random() if w < 0.6 else FAST.pick_random(), 4.5)
			ton("gast_schnarch", f.position, -9.0)
		elif liegt:
			ton("gast_schnarch", f.position, -6.0, 0.9)


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var w := float(st.get("wach", 0.0))
	schrift(c, main.tr("%s schläft") % str(st.get("name", "")) if w < 0.6 else main.tr("Leise! Gleich wacht er auf!"), Vector2(14, 28), 20, Color(1, 0.93, 0.75), g.x - 28.0, HORIZONTAL_ALIGNMENT_CENTER)
	c.draw_rect(Rect2(20, 42, g.x - 40.0, 16), Color(0.05, 0.03, 0.02, 0.8))
	c.draw_rect(Rect2(20, 42, (g.x - 40.0) * w, 16), Color(0.45, 0.75, 1.0).lerp(Color(1.0, 0.35, 0.2), w))


func passiert(was: String, d: Array) -> void:
	if headless or bau.is_empty():
		return
	var f: Node3D = bau.f_
	match was:
		"hand":
			ton("herz", f.position, -4.0)
			var p = main._player(int(d[0]))
			if p == main.local_player:
				main.notify_local(main.tr("Er hat deine Hand! Geh langsam zum Bett. Nicht rennen und nicht auf Äste treten."))
				fk.wegvogel.zeig(st.bett)
		"knack":
			ton("knack", d[0], 2.0)
			spricht("er", f, bau.hoch + 1.0, FAST.pick_random())
		"weg":
			ton("raschel", d[0], -4.0)
		"quak":
			ton("quak", st.quak[int(d[0])], 1.0)
			spricht("fr%d" % int(d[0]), bau.fr[int(d[0])], 1.0, ["QUAK! Schöne Nacht heute!", "QUAAAK! Läuft der immer so?", "Quak! Wohin des Weges?"].pick_random(), 2.2)
		"still":
			ton("pusten", st.quak[int(d[0])], 0.0)
			spricht("fr%d" % int(d[0]), bau.fr[int(d[0])], 1.0, ["Oh. Quak. Entschuldigung.", "(quak)", "Ist ja gut. Ich flüstere."].pick_random())
		"hingelegt":
			ton("stoff", st.bett, 0.0)
			main.notify_local(main.tr("Er liegt. Jetzt noch zudecken!"))
		"zu":
			ton("spieluhr", st.bett, -4.0)
			main.confetti_at(st.bett + Vector3(0, 1.8, 0))
			spricht("er", bau.bett, 1.9, ZUGEDECKT[int(d[0])], 6.0)
		"wach":
			ton("huiii", f.position, 1.0, 1.1)
			main.chips(f.position + Vector3(0, 1.2, 0), Color(1, 0.9, 0.5), 16)
			spricht("er", f, bau.hoch + 1.0, GEWECKT[int(d[0])], 5.5)


func target(p: Vector3) -> Array:
	if bau.is_empty() or st.is_empty():
		return []
	if st.ph == "bett" and fk.schaut(st.bett + Vector3(0, 0.7, 0), 4.0, 0.6):
		return ["decke", 0]
	if st.ph == "da" and fk.schaut(st.p + Vector3(0, 1.0, 0), 3.4, 0.62):
		return ["hand", 0]
	for k in st.quak.size():
		if not int(st.still) >> k & 1 and fk.schaut(st.quak[k] + Vector3(0, 0.3, 0), 4.0, 0.72):
			return ["psst", k]
	for k in st.ast.size():
		if not int(st.ab_) >> k & 1 and fk.schaut(st.ast[k], 3.0, 0.8):
			return ["ast", k]
	return ["hand", 1] if st.ph == "hand" and int(st.hand) == ich_id() and p.distance_to(st.bett) > 6.0 and fk.schaut(st.p + Vector3(0, 1.0, 0), 2.6, 0.8) else []


func prompt(t: Array) -> String:
	return main.tr({"decke": "[E] Zudecken", "psst": "[E] Pssst! machen", "ast": "[E] Ast wegräumen"}.get(t[0], "[E] An die Hand nehmen" if int(t[1]) == 0 else "[E] Hand loslassen"))


func use(t: Array) -> void:
	req.rpc_id(1, str(t[0]), int(t[1]))


# ---------------------------------------------------------------- Prüfen

func spielprobe() -> Array:
	var f := []
	var lp = main.local_player
	lp.global_position = st.p + Vector3(1, 0.2, 0)
	wunsch(1, "hand", 0)
	if st.ph != "hand":
		return ["schlafwandler: nimmt die Hand nicht"]
	var start: Vector3 = st.p
	for k in st.quak.size():
		lp.global_position = st.quak[k]
		wunsch(1, "psst", k)
	if int(st.still) != (1 << st.quak.size()) - 1:
		f.append("schlafwandler: Frösche quaken weiter")
	st.ast = PackedVector3Array()
	lp.global_position = start + Vector3(1, 0.2, 0)
	spur.clear()
	tempo_t.clear()
	for i in 900:
		if st.ph != "hand":
			break
		lp.global_position = lp.global_position.move_toward(st.bett, 0.3)
		host_takt(0.05)
	if st.ph != "bett":
		return f + ["schlafwandler: kommt nicht am Bett an, sondern %s wach %.2f" % [st.ph, st.wach]]
	lp.global_position = st.bett + Vector3(2, 0.2, 0)
	wunsch(1, "decke", 0)
	if st.ph != "zu" or int(stand("nacht").schlafwandler) != 2:
		f.append("schlafwandler: nicht zugedeckt %s" % [stand("nacht")])
	setze({"ph": "da", "p": start})                     # weit weg vom Bett, dort ginge er allein weiter
	lp.global_position = start + Vector3(1, 0.2, 0)
	wunsch(1, "hand", 0)
	setze({"ph": "hand", "hand": 1, "wach": 0.99})
	for i in 40:
		if st.ph != "hand":
			break
		lp.global_position += Vector3(0.6, 0, 0)
		host_takt(0.05)
	if st.ph != "wach":
		f.append("schlafwandler: Rennen weckt ihn nicht")
	return f


func posen() -> void:
	bild_vor("schlaf_1", func():
		var q: Vector3 = st.p
		blick(q, 4.2, -0.02, (st.bett - st.p).normalized())
		rede_t = 0.3
		await get_tree().create_timer(1.6).timeout)
	bild_vor("schlaf_2", func():
		st.p = st.o
		wunsch(1, "hand", 0)
		setze({"ph": "hand", "hand": 1, "wach": 0.65})
		blick(st.p, 3.4, -0.02)
		await get_tree().create_timer(0.7).timeout)
	bild_vor("schlaf_3", func():
		setze({"p": st.bett, "ph": "zu", "hand": 0})
		blick(st.bett, 3.0, -0.4, Basis(Vector3.UP, st.br) * Vector3(0.95, 0, 0.1))
		await get_tree().create_timer(1.0).timeout
		passiert("zu", [1])
		await get_tree().create_timer(0.6).timeout)
