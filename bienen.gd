extends "res://neuort.gd"
## Update 170 Bienenwiese: Du stellst Kästen auf und säst Blumen. Je mehr Blumen blühen, desto schneller wird ein Kasten voll.
## - [E] am Pflock: Bienenkasten aufstellen (Holz und etwas Geld). [E] am leeren Beet: Blumen säen (kostet nichts, wächst drei Stufen).
## - Die Bienen fliegen vom Kasten zu den Blumen und zurück. Ist ein Glas fertig, tropft es aus dem Kasten: [E] erntet.
## - Imker Bruno passt auf. Honig (ITEMS.honig) macht flink. Es sammelt sich nur etwas, solange gespielt wird, höchstens drei Gläser je Kasten.
## Daten: main.prog.bienen {k: [Gläser als Kommazahl oder -1 = leer], b: [Säzeit oder 0]}

const BGLB := "bienenzucht"
const KASTEN := [Vector3(-3.1, 0, 2.1), Vector3(-1.5, 0, 2.1), Vector3(1.5, 0, 2.1), Vector3(3.1, 0, 2.1)]
const BEET := [Vector3(-3.3, 0, -2.0), Vector3(3.3, 0, -2.0), Vector3(-3.3, 0, -0.1), Vector3(3.3, 0, -0.1), Vector3(-1.75, 0, -0.95), Vector3(1.75, 0, -0.95)]
const HOLZ := 12
const VOLL := 3
const STUFE_S := [0.0, 150.0, 600.0]    # Keime, kleine Blumen, volle Pracht
const GLAS_S := 5400.0                  # geteilt durch die Blumen-Punkte: 18 Punkte = 5 Minuten je Glas
const SPRUCH := ["Summ, summ! Säe erst Blumen, sonst haben sie Hunger.", "Je bunter die Wiese, desto mehr Honig!", "Diese Biene da heißt Gerlinde. Die da auch.", "Nicht wedeln. Einfach freundlich summen.", "Honig auf Brot. Honig auf Banane. Honig auf Honig."]

var kasten: Array = []       # je Platz {pflock, haus, deckel, tropf}
var beete: Array = []        # je Beet das Blumen-Netz
var schwarm: Array = []      # {n, fl, kasten, beet, u, dauer}
var gebaut := ""
var acc := 0.0


func _init() -> void:
	_init_ort(1)
	titel = "Bienenwiese"
	neu_text = "Stell Kästen auf und säe Blumen, dann gibt es Honig."
	icon = "item_honig"
	PLATZ = AABB(Vector3(-4.5, 0.1, -3.2), Vector3(9.0, 2.4, 6.4))


func stand() -> Dictionary:
	var d: Dictionary = main.prog.get("bienen", {})
	return d if d.has("k") else {"k": [-1.0, -1.0, -1.0, -1.0], "b": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]}


## 0 = leer, 1 bis 3 = Größe der Blumen
func stufe(i: int) -> int:
	var seit := float(stand().b[i])
	if seit <= 0.0:
		return 0
	var s := 0
	for x in STUFE_S:
		s += int(jetzt() - seit >= x)
	return maxi(1, s)


func punkte() -> int:
	var n := 0
	for i in BEET.size():
		n += stufe(i)
	return n


func kosten() -> float:
	return fk.preis(12.0)


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	acc += delta
	if acc < 5.0:
		return
	var pk := punkte()
	var d := stand()
	var neu := false
	for i in KASTEN.size():
		var v := float(d.k[i])
		if v < 0.0 or v >= VOLL or pk == 0:
			continue
		d.k[i] = minf(VOLL, v + acc * pk / GLAS_S)
		neu = neu or int(d.k[i]) > int(v)
	acc = 0.0
	if main.prog.has("bienen") and neu:
		main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_tun(was: String, i: int) -> void:
	if multiplayer.is_server() and i >= 0 and i < (KASTEN.size() if was == "kasten" else BEET.size()) and da(main._sender(), 11.0):
		tun(main._sender(), was, i)


func tun(s: int, was: String, i: int) -> void:
	var d := stand().duplicate(true)
	if was == "beet":
		if float(d.b[i]) > 0.0:
			return
		d.b[i] = jetzt()
		tun_fx.rpc("saen", i)
	elif float(d.k[i]) < 0.0:
		var g := kosten()
		if main.money < g:
			main._tell(s, "Ein Bienenkasten kostet %d Holz und %s." % [HOLZ, main.fmt(g)])
			return
		if main.carry_list.get(s, []).size() + int(main.wood_store) < HOLZ:
			main._tell(s, "Für den Bienenkasten fehlt noch Holz. Du brauchst %d Stämme." % HOLZ)
			return
		holz_nehmen(s, HOLZ)
		main.money -= g
		d.k[i] = 0.0
		tun_fx.rpc("bauen", i)
	else:
		var n := int(float(d.k[i]))
		if n < 1:
			return
		d.k[i] = float(d.k[i]) - n
		main._give(s, "honig", n)
		main._tell(s, "Frischer Honig! Du bekommst %d Glas." % n if n == 1 else "Frischer Honig! Du bekommst %d Gläser." % n)
		fk.ereignis(s, "ernte")
		tun_fx.rpc("ernten", i)
	main.prog["bienen"] = d
	main.sync_prog.rpc(main.prog)


@rpc("authority", "call_local", "reliable")
func tun_fx(was: String, i: int) -> void:
	if headless or node == null:
		return
	match was:
		"saen":
			melde(welt(BEET[i] + Vector3(0, 0.3, 0)), Color(0.45, 0.3, 0.16), "step_erde")
			sagen("Schön! Da freuen sich die Bienen.")
		"bauen":
			melde(welt(KASTEN[i] + Vector3(0, 0.7, 0)), Color(0.8, 0.6, 0.35), "kiste")
			sagen("Einziehen, bitte! Schuhe abputzen!")
		"ernten":
			melde(welt(KASTEN[i] + Vector3(0, 1.1, 0)), Color(1.0, 0.7, 0.15), "pluck")
			sagen("Lecker! Lass den Bienen etwas übrig.")
			var de: Node3D = kasten[i].deckel
			var wabe: Node3D = fk.teil(node, BGLB, "Wabe", KASTEN[i] + Vector3(0, 0.95, 0))
			var tw := create_tween()
			tw.tween_property(de, "position", Vector3(0.25, 1.75, 0), 0.35).set_trans(Tween.TRANS_BACK)
			tw.parallel().tween_property(de, "rotation:z", -0.5, 0.35)
			tw.tween_property(wabe, "position:y", 1.45, 0.4)
			tw.tween_interval(0.9)
			tw.tween_property(wabe, "scale", Vector3.ONE * 0.05, 0.2)
			tw.tween_callback(wabe.queue_free)
			tw.tween_property(de, "position", Vector3(0, 1.18, 0), 0.3)
			tw.parallel().tween_property(de, "rotation:z", 0.0, 0.3)


# ---------------------------------------------------------------- Bauen

func _ort() -> void:
	fk.teil(node, BGLB, "BienenZaun", Vector3.ZERO)
	fk.teil(node, BGLB, "GartenTor", Vector3(0, 0, -3.1))
	fk.teil(node, BGLB, "HonigTisch", Vector3(0, 0, 2.55))
	schild("BIENENWIESE", Vector3(0, 1.86, -3.22), 60)
	for i in KASTEN.size():
		var n := Node3D.new()
		n.position = KASTEN[i]
		node.add_child(n)
		var h := Node3D.new()
		n.add_child(h)
		fk.teil(h, BGLB, "Kasten%d" % i, Vector3.ZERO)
		var tr_: Node3D = fk.teil(h, BGLB, "Honigglas", Vector3(0, 0.55, -0.42))
		kasten.append({"pflock": fk.teil(n, BGLB, "KastenPflock", Vector3.ZERO), "haus": h, "deckel": fk.teil(h, BGLB, "KastenDeckel", Vector3(0, 1.18, 0)), "glas": tr_})
		main.eigenklang.dauer("l_bienen", h, Vector3(0, 0.8, 0), -7.0)
	for i in BEET.size():
		fk.teil(node, BGLB, "BlumenBeet", BEET[i] + Vector3(0, 0.013 * i, 0), i * 1.1)
		beete.append(fk.teil(node, BGLB, "Blumen%d_1" % (i % 4), BEET[i] + Vector3(0, 0.013 * i + 0.02, 0), i * 2.0))  # Blätter knapp über der Erde, sonst flimmert es
	var b := Node3D.new()
	b.position = Vector3(0.35, 0, 1.35)
	node.add_child(b)
	figur = {"n": b, "k": fk.teil(b, "campleben", "SkBruno", Vector3.ZERO), "blase": fk.blase(b, 2.15)}
	figur["arm"] = fk.teil(b, "campleben", "SkBrunoArm", main.glb_pos("res://models/campleben.glb", "SkBrunoArm"))
	fk.kollision(node, [[Vector3(8.9, 0.8, 0.12), Vector3(0, 0.4, 3.1)], [Vector3(0.12, 0.8, 6.2), Vector3(-4.4, 0.4, 0)], [Vector3(0.12, 0.8, 6.2), Vector3(4.4, 0.4, 0)],
		[Vector3(3.2, 0.8, 0.12), Vector3(-2.8, 0.4, -3.1)], [Vector3(3.2, 0.8, 0.12), Vector3(2.8, 0.4, -3.1)], [Vector3(1.5, 0.9, 0.7), Vector3(0, 0.45, 2.55)]])
	for i in 9:
		var n := Node3D.new()
		node.add_child(n)
		fk.teil(n, BGLB, "Biene", Vector3.ZERO)
		var fl: Node3D = fk.teil(n, BGLB, "BienenFluegel", Vector3(0, 0.07, 0))
		n.visible = false
		schwarm.append({"n": n, "fl": fl, "von": KASTEN[i % 4], "zu": BEET[i % 6], "u": randf(), "s": randf() * 9.0})


func _takt(_delta: float) -> void:
	if headless:
		return
	var d := stand()
	var st := range(BEET.size()).map(func(i): return stufe(i))
	var sig := str(d.k.map(func(v): return -1 if float(v) < 0.0 else mini(1, int(float(v))))) + str(st)
	if sig == gebaut:
		return
	gebaut = sig
	for i in KASTEN.size():
		kasten[i].pflock.visible = float(d.k[i]) < 0.0
		kasten[i].haus.visible = float(d.k[i]) >= 0.0
		kasten[i].glas.visible = float(d.k[i]) >= 1.0
	for i in BEET.size():
		beete[i].visible = st[i] > 0
		if st[i] > 0:
			beete[i].mesh = main.glb_mesh("res://models/%s.glb" % BGLB, "Blumen%d_%d" % [i % 4, st[i]])


func _nah(delta: float) -> void:
	var u := t()
	figur.k.rotation.z = sin(u * 1.3) * 0.02
	if figur.has("arm"):
		figur.arm.rotation.x = sin(u * 1.7) * 0.15 + (1.4 + sin(u * 9.0) * 0.2 if ruf > 2.5 else 0.0)
	var lp: Vector3 = main.local_player.global_position
	if ruf <= 0.0 and fposmod(u, 26.0) < delta and lp.distance_to(welt(Vector3.ZERO)) < 9.0:
		sagen(SPRUCH[randi() % SPRUCH.size()])
	var hier := []
	var bluete := []
	for i in KASTEN.size():
		if float(stand().k[i]) >= 0.0:
			hier.append(KASTEN[i])
	for i in BEET.size():
		if stufe(i) >= 2:
			bluete.append(BEET[i])
	var viele: int = 0 if hier.is_empty() or main.is_night() else mini(schwarm.size(), hier.size() + bluete.size())
	for i in schwarm.size():
		var b: Dictionary = schwarm[i]
		b.n.visible = i < viele
		if i >= viele:
			continue
		b.u = float(b.u) + delta * 0.16
		if b.u >= 1.0:  # neue Runde: Kasten, Blume, Kasten
			b.u = 0.0
			b.von = hier.pick_random()
			b.zu = bluete.pick_random() if not bluete.is_empty() else hier.pick_random() + Vector3(0, 0, -1.4)
		var a: Vector3 = b.von + Vector3(0, 0.6, -0.55)
		var z: Vector3 = b.zu + Vector3(sin(b.s) * 0.35, 0.62, cos(b.s) * 0.35)
		var w := smoothstep(0.0, 0.4, b.u) - smoothstep(0.6, 1.0, b.u)
		var p := a.lerp(z, w) + Vector3(sin(u * 5.0 + b.s) * 0.12, 0.45 * sin(w * PI) + sin(u * 7.0 + b.s) * 0.07, cos(u * 4.3 + b.s) * 0.12)
		var v: Vector3 = p - b.n.position
		if Vector2(v.x, v.z).length() > 0.002:
			b.n.rotation.y = lerp_angle(b.n.rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 7.0))
		b.n.position = p
		b.fl.rotation.z = sin(u * 70.0 + i) * 0.5
	if viele > 0 and fposmod(u, 5.0) < delta and lp.distance_to(welt(Vector3.ZERO)) < 12.0:
		main.play_sfx("summ", welt(Vector3(0, 0.8, 0)), -12.0, 1.0)
	for i in kasten.size():
		if kasten[i].glas.visible:
			kasten[i].glas.rotation.y = sin(u * 2.0 + i) * 0.3


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if headless or node == null or not fk.nah(node, 11.0):
		return []
	var k: int = main.interact.bester(KASTEN.map(func(p): return [welt(p + Vector3(0, 0.7, 0)), 2.8, 0.9]))
	if k >= 0:
		return ["kasten", k]
	var b: int = main.interact.bester(BEET.map(func(p): return [welt(p + Vector3(0, 0.25, 0)), 2.6, 0.9]))
	if b >= 0 and stufe(b) == 0:
		return ["beet", b]
	if fk.schaut(welt(figur.n.position + Vector3(0, 1.2, 0)), 3.4, 0.9):
		return ["bruno", 0]
	return []


func prompt(z: Array) -> String:
	match z[0]:
		"beet":
			return "[E] Blumen säen"
		"bruno":
			return "[E] Mit Imker Bruno reden"
	var v := float(stand().k[z[1]])
	if v < 0.0:
		return "[E] Bienenkasten aufstellen: %d Holz + %s" % [HOLZ, main.fmt(kosten())]
	if v >= 1.0:
		return "[E] Honig ernten (%d)" % int(v)
	if punkte() == 0:
		return "Die Bienen warten auf Blumen."
	return "Hier wird gerade Honig gemacht (%d %%)" % int(v * 100.0)


func use(z: Array) -> void:
	if z[0] == "bruno":
		sagen(SPRUCH[0] if punkte() == 0 else SPRUCH[1 + randi() % (SPRUCH.size() - 1)], 5.0)
	else:
		req_tun.rpc_id(1, z[0], z[1])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("bienen")
	var war := [main.money, main.wood_store, main.inv.get(1, {}).duplicate(), main.carry_list.get(1, []).duplicate()]
	main.prog.erase("bienen")
	print("MP bienen.gd:288 ", main.money)
	main.money = kosten() + 1.0
	main.wood_store = HOLZ
	main._set_carry_list(1, [])
	tun(1, "kasten", 0)
	tun(1, "kasten", 1)   # dafür reicht es nicht mehr
	if float(stand().k[0]) != 0.0 or float(stand().k[1]) >= 0.0 or main.wood_store != 0:
		f.append("bienen aufstellen %s" % str(stand()))
	acc = 600.0
	_host(0.0)
	if float(stand().k[0]) != 0.0:
		f.append("bienen Honig ohne Blumen")
	tun(1, "beet", 0)
	acc = 600.0
	_host(0.0)
	var wenig := float(stand().k[0])
	for i in BEET.size():
		main.prog.bienen.b[i] = jetzt() - 9999.0
	main.prog.bienen.k[0] = 0.0
	acc = 600.0
	_host(0.0)
	var viel := float(stand().k[0])
	if punkte() != 18 or viel < wenig * 10.0 or wenig <= 0.0:
		f.append("bienen mehr Blumen, mehr Honig: %.2f %.2f" % [wenig, viel])
	acc = 99999.0
	_host(0.0)
	main.inv[1] = {}
	tun(1, "kasten", 0)
	if main.hat(1, "honig") != VOLL or float(stand().k[0]) >= 1.0:
		f.append("bienen ernten %d" % main.hat(1, "honig"))
	acc = 0.0
	print("MP bienen.gd:318 ", main.money)
	main.money = war[0]
	main.wood_store = war[1]
	main.inv[1] = war[2]
	main._set_carry_list(1, war[3])
	if alt == null:
		main.prog.erase("bienen")
	else:
		main.prog["bienen"] = alt
	return f


func posen() -> void:
	var voll := func(): main.prog["bienen"] = {"k": [1.2, 0.4, 2.0, -1.0], "b": [1.0, 1.0, 1.0, jetzt() - 200.0, 1.0, 0.0]}
	foto("t170_bienen", Vector3(1.4, 0.4, -5.6), Vector3(-0.2, 0.7, 0.4), voll)
	foto("t170_bienen_nah", Vector3(-1.0, 0.2, -0.2), Vector3(-1.9, 0.75, 1.9), voll)
