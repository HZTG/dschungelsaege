extends Node
## Update 170 Zirkus Banani auf der Festwiese (festwiese.gd): Direktor Zampano an der Kasse lässt jeden auftreten.
## Drei Nummern: Jonglieren, Seiltanz, Zaubern. Zehn Mal zur richtigen Zeit drücken (Zeiger in der Mitte), es wird immer schneller.
## Alle sehen die Bälle, das Seil und was aus dem Hut kommt. Ein ausgebrütetes Tier tritt mit auf. Applaus gibt es immer.

const FIG := preload("res://figuren.gd")
const TF := preload("res://tierfigur.gd")
const G := "festwiese"
const Z0 := Vector3(0, 0, 1.4)          # Mitte der Manege
const KASSE := Vector3(-4.3, 0, -6.0)
const NUMMERN := [["Jonglieren", "Immer mehr Bälle. Fällt einer, fällt er dir auf den Kopf.", "zk_ball"], ["Seiltanz", "Schritt für Schritt über das Seil. Nicht nach unten schauen!", "zk_seil"],
	["Zaubern", "Es kommt immer etwas aus dem Hut. Nur nicht immer das Richtige.", "zk_hut"]]
const SCHLAEGE := 10
const GRUEN := 0.24
const WARTE_S := 6.0
const PREIS_MAX := 2
const HAUT := [["affe", 0, "Hut_faeller"], ["holz", 3, ""], ["affe", 0, ""], ["holz", 5, "Hut_pflanzer"], ["affe", 0, "Hut_saeger"], ["holz", 1, ""]]
const RUFE_GUT := ["Oooh!", "Bravo!", "Wie macht der das?", "Zugabe!", "Hihi!"]
const RUFE_NAJA := ["Upsi!", "Nochmal!", "Autsch!", "Das war Absicht!"]
const DIREKTOR := ["Hereinspaziert! Wir suchen noch Künstler. Kannst du etwas? Egal!", "Mein Löwe hat heute frei. Er ist eine Katze.", "Applaus ist umsonst. Bananen kosten extra.", "Bei uns ist noch nie jemand vom Seil gefallen. Heute."]

var main: Node
var fk: Node
var f: Node
var node: Node3D
var kuer := {}                # {p: Nummer, n: Name, a: Nummer, i: Schläge, s: Summe, u: Sekunden seit dem letzten Schlag}
var geist := {}               # was vom letzten Schlag noch zu sehen ist {q, t}
var leute: Array = []
var direktor: Dictionary = {}
var baelle: Array = []
var stange: Node3D
var tier: Node3D
var koll: StaticBody3D
var letzt_x := 0.0
var klatscht := {}            # Spieler-Nummer -> seit wann (ms)


func ich_dran() -> bool:
	return not kuer.is_empty() and int(kuer.p) == main._my_id()


func zeiger() -> float:
	return sin(float(kuer.u) * (2.3 + 0.2 * int(kuer.i)))


static func guete(x: float) -> float:
	return 1.0 if absf(x) < GRUEN * 0.5 else (0.75 if absf(x) < GRUEN else clampf(0.45 - absf(x) * 0.45, 0.0, 0.35))


static func sterne(schnitt: float) -> int:
	return clampi(1 + int(schnitt * 4.4), 1, 5)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_auftritt(a: int) -> void:
	if multiplayer.is_server() and a >= 0 and a < 3 and f.heute() == "zirkus" and f.da(main._sender(), 14.0):
		if not kuer.is_empty():
			main._tell(main._sender(), "Gerade tritt %s auf. Klatsch so lange mit!" % str(kuer.n))
			return
		los_fx.rpc(main._sender(), main._pname(main._sender()), a)


## Zuschauer klatschen für den Künstler
@rpc("any_peer", "call_local", "reliable")
func req_klatschen() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and not kuer.is_empty() and int(kuer.p) != s and f.da(s, 14.0) and Time.get_ticks_msec() - int(klatscht.get(s, -9999)) > 600:
		klatsch_fx.rpc(s)


@rpc("any_peer", "call_local", "reliable")
func req_ab() -> void:
	if multiplayer.is_server() and not kuer.is_empty() and int(kuer.p) == main._sender():
		ende_fx.rpc(-1.0)


@rpc("any_peer", "call_local", "reliable")
func req_schlag(q: float) -> void:
	if multiplayer.is_server() and is_finite(q) and not kuer.is_empty() and int(kuer.p) == main._sender():
		schlag(clampf(q, 0.0, 1.0))


func schlag(q: float) -> void:
	if float(kuer.u) < 0.25:
		return
	schlag_fx.rpc(q)
	if int(kuer.i) < SCHLAEGE:
		return
	var s: int = kuer.p
	var schnitt := float(kuer.s) / SCHLAEGE
	var st := sterne(schnitt)
	var d: Dictionary = f.fest().duplicate(true)
	var zb: Dictionary = d.get_or_add("zb", {})
	if schnitt > float(zb.get(str(kuer.a), [0.0, ""])[0]):
		zb[str(kuer.a)] = [schnitt, kuer.n]
	main.prog["fest170"] = d
	if fk.heute_frei(s, "zirkus", PREIS_MAX):
		fk.heute_plus(s, "zirkus")
		var g: float = fk.preis(1.0 + 0.6 * st)
		main.money += g
		main._give(s, "banane", st)
		main._tell(s, "Das Publikum wirft Bananen und %s in den Hut!" % main.fmt(g))
	main.sync_prog.rpc(main.prog)
	ende_fx.rpc(schnitt)


func host(delta: float) -> void:
	if kuer.is_empty():
		return
	if main._player(int(kuer.p)) == null or f.heute() != "zirkus":
		ende_fx.rpc(-1.0)
	elif float(kuer.u) > WARTE_S:
		schlag(0.0)


# ---------------------------------------------------------------- Zu sehen bei allen

@rpc("authority", "call_local", "reliable")
func los_fx(p: int, n: String, a: int) -> void:
	kuer = {"p": p, "n": n, "a": a, "i": 0, "s": 0.0, "u": -1.6}
	geist = {}
	if f.headless or node == null:
		return
	if p == main._my_id():
		main.open_overlay("")
		main.local_player.yaw = node.global_rotation.y + PI   # zum Publikum
		main.local_player.riding = false
	main.show_banner(n.to_upper(), tr("zeigt jetzt: %s") % tr(NUMMERN[a][0]))
	main.play_sfx("fanfare", f.welt(Z0), -4.0)
	stange.visible = a == 1


@rpc("authority", "call_local", "reliable")
func schlag_fx(q: float) -> void:
	if kuer.is_empty():
		return
	kuer.i = int(kuer.i) + 1
	kuer.s = float(kuer.s) + q
	kuer.u = 0.0
	geist = {"q": q, "t": 0.0}
	if f.headless or node == null or not fk.nah(f.node, 40.0):
		return
	var o: Vector3 = f.welt(steht() + Vector3(0, 1.4, 0))
	var gut := q > 0.5
	main.play_sfx("pling" if gut else "plumps", o, 0.0, 0.9 + 0.05 * int(kuer.i))
	if randf() < 0.6 and not leute.is_empty():
		var l: Dictionary = leute.pick_random()
		l.blase.text = (RUFE_GUT if gut else RUFE_NAJA).pick_random()
		l.blase.visible = true
		l["still"] = 1.4
	match int(kuer.a):
		0:
			if not gut:
				var b: Node3D = fk.teil(node, G, "JonglierBall", steht() + Vector3(0, 3.2, 0))
				var tw := b.create_tween()
				tw.tween_property(b, "position", steht() + Vector3(0, 1.95, 0), 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				tw.tween_property(b, "position", steht() + Vector3(1.2, 0.15, 0.6), 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				tw.tween_interval(0.6)
				tw.tween_callback(b.queue_free)
		2:
			_aus_dem_hut(gut)


@rpc("authority", "call_local", "reliable")
func klatsch_fx(s: int) -> void:
	klatscht[s] = Time.get_ticks_msec()
	var p = main._player(s)
	if f.headless or p == null or not fk.nah(f.node, 40.0):
		return
	main.play_sfx("klatsch", p.global_position, 0.0, randf_range(0.95, 1.1))
	main.float_text(p.global_position + Vector3(0, 2.3, 0), ["Bravo!", "Zugabe!", "Juhu!"].pick_random(), Color(1, 0.9, 0.5), 52)
	main.chips(f.welt(steht() + Vector3(0, 2.4, 0)), Color(1, 0.6, 0.75), 10)   # Blüten für den Künstler
	for l in leute:   # das Publikum klatscht mit
		l["freut"] = maxf(float(l.get("freut", 0.0)), 1.0)


func _aus_dem_hut(gut: bool) -> void:
	var o := Z0 + Vector3(0.75, 1.25, 0.2)
	main.chips(f.welt(o), Color(1, 0.85, 0.35) if gut else Color(0.6, 0.6, 0.65), 14)
	var b: MeshInstance3D
	if gut:
		b = fk.teil(node, G, ["Taube", "ZauberBlume", "Taube", "JonglierKeule"][int(kuer.i) % 4], o, PI, 1.4)
	else:
		b = MeshInstance3D.new()
		node.add_child(b)
		b.position = o
		main.item_modell(b, "stiefel", 0.6)
	var tw := b.create_tween()
	if gut and int(kuer.i) % 2 == 0:   # die Taube fliegt eine Runde und verschwindet unter dem Dach
		for k in 5:
			var w := k * 1.3
			tw.tween_property(b, "position", o + Vector3(cos(w) * 1.6, 0.6 + k * 0.45, sin(w) * 1.6), 0.4)
			tw.parallel().tween_property(b, "rotation:y", -w, 0.4)
	else:
		tw.tween_property(b, "position", o + Vector3(0, 1.1, 0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(b, "rotation:y", 6.0, 0.9)
		tw.tween_property(b, "position", o + Vector3(0.9, -1.15, 0.7), 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.5)
	tw.tween_property(b, "scale", Vector3.ONE * 0.05, 0.25)
	tw.tween_callback(b.queue_free)


@rpc("authority", "call_local", "reliable")
func ende_fx(schnitt: float) -> void:
	var k := kuer
	kuer = {}
	if f.headless or node == null or k.is_empty():
		return
	stange.visible = false
	if int(k.p) == main._my_id():
		main.local_player.global_position = f.welt(Z0 + Vector3(0, 0.1, -3.6))
	if schnitt < 0.0:
		return
	var st := sterne(schnitt)
	main.play_sfx("applaus", f.welt(Z0), 2.0)
	for l in leute:
		l["freut"] = 4.0
	if fk.nah(f.node, 40.0):
		main.confetti_at(f.welt(Z0 + Vector3(0, 3, 0)))
		main.show_banner(tr("%d VON 5 STERNEN") % st, ["Das Publikum klatscht. Einer sogar wach.", "Nett! Die Affen wippen mit.", "Schön! Zampano zwirbelt den Bart.", "Großartig! Alle stehen auf den Bänken!", "Sensationell! Das Zelt wackelt vor Applaus!"][st - 1])


# ---------------------------------------------------------------- Bauen und Bild

func bauen(n: Node3D) -> void:
	node = Node3D.new()
	n.add_child(node)
	for t in ["ZirkusDach", "ZirkusMast", "Manege", "ZirkusBank"]:
		fk.teil(node, G, t, Z0)
	fk.teil(node, G, "ZirkusSeil", Z0 + Vector3(0, 0, 1.5))
	fk.teil(node, G, "ZauberHut", Z0 + Vector3(0.75, 0.05, 0.2))
	fk.teil(node, G, "ZirkusSchild", Z0 + Vector3(0, 3.55, -6.05))
	var l: Label3D = fk.schild(node, "ZIRKUS BANANI", Z0 + Vector3(0, 3.55, -6.125), 110, Color(1, 0.93, 0.7))
	l.visibility_range_end = 80.0
	fk.teil(node, G, "ZirkusKasse", KASSE)
	fk.schild(node, "KASSE", KASSE + Vector3(0, 2.3, 0.13 - 0.26), 44, Color(1, 0.93, 0.7)).visibility_range_end = 40.0
	stange = fk.teil(node, G, "ZirkusStange", Z0)
	stange.visible = false
	var dn := Node3D.new()
	dn.position = KASSE + Vector3(0, 0, 0.85)
	node.add_child(dn)
	direktor = {"n": dn, "k": fk.teil(dn, "kunden", "Kunde4", Vector3.ZERO), "blase": fk.blase(dn, 2.7), "t": 3.0}
	for i in HAUT.size():
		var a := PI * (0.16 + 0.68 * i / (HAUT.size() - 1.0))
		var r := 3.45 if i % 2 == 0 else 4.35
		var p := Z0 + Vector3(cos(a) * r, 0.4 if i % 2 == 0 else 0.78, sin(a) * r)
		var fi: Dictionary = FIG.bauen(main, node, HAUT[i][0], p, atan2(p.x, p.z - Z0.z), HAUT[i][1], HAUT[i][2])
		fi["blase"] = fk.blase(fi.n, 2.1 if HAUT[i][0] == "holz" else 1.6)
		leute.append(fi)
	for i in 6:
		var b: Node3D = fk.teil(node, G, "JonglierBall" if i % 2 == 0 else "JonglierKeule", Z0)
		b.visible = false
		baelle.append(b)
	var w := []   # Zeltwand, Bänke und Kasse
	for i in 20:
		var a := PI * (-0.2 + 1.4 * i / 19.0)
		w.append([a, 5.75])
	koll = StaticBody3D.new()
	node.add_child(koll)
	for x in w:
		_kiste(Vector3(1.35, 3.0, 0.2), Z0 + Vector3(cos(x[0]) * x[1], 1.5, sin(x[0]) * x[1]), PI / 2 - x[0])
	_kiste(Vector3(1.4, 1.1, 0.8), KASSE + Vector3(0, 0.55, 0), 0.0)
	for i in 7:
		var a := PI * (0.12 + 0.76 * i / 6.0)
		_kiste(Vector3(1.9, 0.6, 1.3), Z0 + Vector3(cos(a) * 3.9, 0.3, sin(a) * 3.9), PI / 2 - a)


func _kiste(g: Vector3, p: Vector3, ry: float) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = g
	cs.shape = b
	cs.position = p
	cs.rotation.y = ry
	koll.add_child(cs)


func zeigen(an: bool) -> void:
	node.visible = an
	node.process_mode = Node.PROCESS_MODE_INHERIT if an else Node.PROCESS_MODE_DISABLED
	for c in koll.get_children():
		c.set_deferred("disabled", not an)


## Platz des Künstlers im Raum der Festwiese
func steht() -> Vector3:
	if kuer.is_empty():
		return Z0
	match int(kuer.a):
		1:
			var x: float = lerpf(-1.75, 1.75, (int(kuer.i) + minf(1.0, maxf(0.0, float(kuer.u)) * 1.5) - 1.0) / SCHLAEGE) if int(kuer.i) > 0 else -1.75
			return Z0 + Vector3(clampf(x, -1.75, 1.75), 1.68, 1.5)
		2:
			return Z0 + Vector3(-0.15, 0.08, 0.2)
	return Z0 + Vector3(0, 0.08, 0)


func _process(delta: float) -> void:
	if not kuer.is_empty():
		kuer.u = float(kuer.u) + delta
	if not geist.is_empty():
		geist.t = float(geist.t) + delta


func nah(delta: float) -> void:
	var t: float = f.t()
	for i in leute.size():
		var l: Dictionary = leute[i]
		l["freut"] = maxf(0.0, float(l.get("freut", 0.0)) - delta)
		l["still"] = float(l.get("still", 0.0)) - delta
		l.blase.visible = l.blase.visible and l.still > 0.0
		var auf: bool = l.freut > 0.0 or (not geist.is_empty() and geist.q > 0.5 and geist.t < 0.7)
		l.k.position.y = absf(sin(t * 8.0 + i)) * 0.16 if auf else 0.0
		l.arm_l.rotation.x = 2.4 + sin(t * 14.0 + i) * 0.4 if auf else sin(t * 1.3 + i) * 0.1
		l.arm_r.rotation.x = 2.4 - sin(t * 14.0 + i) * 0.4 if auf else -sin(t * 1.3 + i) * 0.1
		l.kopf.rotation.y = sin(t * 0.8 + i * 2.0) * 0.25
	direktor.k.rotation.z = sin(t * 1.6) * 0.03
	direktor.t = float(direktor.t) - delta
	if direktor.t < 0.0 and kuer.is_empty():
		direktor.t = 11.0
		if fk.schaut(direktor.n.global_position + Vector3(0, 1.4, 0), 7.0, 0.6):
			direktor.blase.text = DIREKTOR.pick_random()
	direktor.blase.visible = direktor.t > 6.0 and direktor.blase.text != "" and main.overlay_kind == "" and kuer.is_empty()
	_kunst(t, delta)


func _kunst(t: float, delta: float) -> void:
	var an := not kuer.is_empty()
	var zahl := mini(baelle.size(), 2 + int(kuer.i) / 2) if an and int(kuer.a) == 0 else 0
	for i in baelle.size():
		var b: Node3D = baelle[i]
		b.visible = i < zahl
		if b.visible:
			var u := fposmod(t * 0.85 + float(i) / zahl, 1.0)
			var s := 1.0 if i % 2 == 0 else -1.0
			b.position = steht() + Vector3(lerpf(-0.42, 0.42, u) * s, 1.15 + (1.1 + 0.12 * zahl) * 4.0 * u * (1.0 - u), 0.42)
			b.rotation = Vector3(0, 0, t * 9.0 + i)
	if an and int(kuer.a) == 1:
		stange.position = steht() + Vector3(0, 1.05, 0.42)
		stange.rotation = Vector3(0, 0, _wackel(t))
	var da_: Array = [] if not an else Array(fk.tierhof.eier().get("da", {}).keys())
	if an and tier == null and not da_.is_empty():
		tier = TF.neu(main, da_[0] if da_.size() == 1 else da_[int(kuer.a) % da_.size()], node)
		tier.position = Z0 + Vector3(-1.45, 0.05, -0.6)
		tier.rotation.y = PI
	elif not an and tier:
		main.chips(tier.global_position + Vector3(0, 0.5, 0), Color(1, 0.85, 0.4), 12)
		tier.queue_free()
		tier = null
	if tier:
		tier.bewegen(delta, 0.0, "freude" if not geist.is_empty() and geist.t < 0.9 and geist.q > 0.5 else "")


## Schwanken auf dem Seil: nach einem Fehler stark
func _wackel(t: float) -> float:
	var stark: float = 0.5 * exp(-2.0 * float(geist.t)) * (1.0 - float(geist.q)) if not geist.is_empty() else 0.0
	return sin(t * 2.2) * 0.06 + sin(t * 9.0) * stark


func pose(p: Node3D) -> void:
	var seit := (Time.get_ticks_msec() - int(klatscht.get(p.peer_id, -9999))) * 0.001
	if seit < 1.2:
		var zu := absf(sin(seit * 16.0)) * 0.55
		p.arm_l.rotation = Vector3(1.5, 0, zu)
		p.arm_r.rotation = Vector3(1.5, 0, -zu)
	if kuer.is_empty() or int(kuer.p) != p.peer_id:
		return
	var t: float = f.t()
	match int(kuer.a):
		0:
			p.arm_l.rotation = Vector3(1.15 + sin(t * 10.0) * 0.35, 0, 0)
			p.arm_r.rotation = Vector3(1.15 - sin(t * 10.0) * 0.35, 0, 0)
		1:
			p.arm_l.rotation = Vector3(0.95, 0, -0.35)
			p.arm_r.rotation = Vector3(0.95, 0, 0.35)
			p.model.rotation.z = _wackel(t)
		2:
			var hoch: float = 1.0 - smoothstep(0.0, 0.8, float(geist.t)) if not geist.is_empty() else 0.0
			p.arm_r.rotation = Vector3(1.0 + 1.6 * hoch, 0, 0.2)
			p.arm_l.rotation = Vector3(0.9 + sin(t * 3.0) * 0.15, 0, -0.5)


func taste() -> String:
	return "Jetzt!"


func druck(an: bool) -> void:
	if an and float(kuer.u) > 0.3:
		req_schlag.rpc_id(1, guete(zeiger()))


func malen(c: Control, g: Vector2, k: Node) -> void:
	k.brett(c, Rect2(Vector2.ZERO, g))
	k.schrift(c, tr(NUMMERN[int(kuer.a)][0]), Vector2(0, 34), 26, Color(1, 0.9, 0.6), g.x, HORIZONTAL_ALIGNMENT_CENTER)
	var r := Rect2(40, 62, g.x - 80, 30)
	c.draw_rect(r, Color(0.3, 0.19, 0.1))
	c.draw_rect(Rect2(r.position.x + r.size.x * (0.5 - GRUEN * 0.5), r.position.y, r.size.x * GRUEN, r.size.y), Color(0.45, 0.75, 0.35))
	c.draw_rect(Rect2(r.position.x + r.size.x * (0.5 - GRUEN * 0.25), r.position.y, r.size.x * GRUEN * 0.5, r.size.y), Color(1.0, 0.83, 0.3))
	if float(kuer.u) >= 0.0:
		var x: float = r.position.x + r.size.x * (0.5 + 0.5 * zeiger())
		c.draw_rect(Rect2(x - 5, r.position.y - 9, 10, r.size.y + 18), Color(1, 0.97, 0.9))
		c.draw_rect(Rect2(x - 5, r.position.y - 9, 10, r.size.y + 18), Color(0.2, 0.1, 0.04), false, 2.0)
	for i in SCHLAEGE:
		c.draw_circle(Vector2(g.x * 0.5 + (i - (SCHLAEGE - 1) * 0.5) * 34, 122), 10, Color(1.0, 0.83, 0.3) if i < int(kuer.i) else Color(0.4, 0.27, 0.15))


# ---------------------------------------------------------------- Ziel und Fenster

func target(_p: Vector3) -> Array:
	if not kuer.is_empty():
		return ["klatschen", 0] if fk.schaut(f.welt(steht() + Vector3(0, 1.3, 0)), 13.0, 0.8) else []
	if fk.schaut(f.welt(KASSE + Vector3(0, 1.4, 0.4)), 4.2, 0.82) or fk.schaut(f.welt(Z0 + Vector3(0.75, 0.9, 0.2)), 3.0, 0.88):
		return ["auftritt", 0]
	return []


func prompt(_z: Array) -> String:
	return "[E] Im Zirkus auftreten" if kuer.is_empty() else "[E] Klatschen für %s" % str(kuer.n)


func use(_z: Array) -> void:
	if kuer.is_empty():
		f.auf()
	else:
		req_klatschen.rpc_id(1)


func beste() -> String:
	var zb: Dictionary = f.fest().get("zb", {})
	var l := []
	for i in 3:
		if zb.has(str(i)):
			l.append("%s: %s" % [tr(NUMMERN[i][0]), str(zb[str(i)][1])])
	return "" if l.is_empty() else tr("Die Stars der Manege") + "\n" + "\n".join(l)


func fuellen() -> void:
	f.kopf("ZIRKUS BANANI", "zk_hut", "Such dir eine Nummer aus. Drück immer dann, wenn der Zeiger in der Mitte ist.")
	var zb: Dictionary = f.fest().get("zb", {})
	for i in 3:
		var b: Array = zb.get(str(i), [])
		main.guistil.kachel(main.overlay_body, NUMMERN[i][2], main.guistil.GOLD, NUMMERN[i][0],
			tr(NUMMERN[i][1]) + ("" if b.is_empty() else "\n" + tr("Star der Manege: %s, %d von 5 Sternen") % [b[1], sterne(float(b[0]))]),
			[["Auftreten", kuer.is_empty(), func(): req_auftritt.rpc_id(1, i)]])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var e := []
	var war: Dictionary = main.inv.get(1, {}).duplicate()
	main.prog.erase("tag_limit")
	if guete(0.0) != 1.0 or guete(1.0) > 0.01 or sterne(1.0) != 5 or sterne(0.0) != 1:
		e.append("zirkus Güte")
	los_fx(1, "Test", 1)
	schlag(1.0)          # der Vorlauf zählt noch nicht
	if int(kuer.i) != 0:
		e.append("zirkus Vorlauf")
	main.money = 0.0
	for i in SCHLAEGE:
		kuer.u = 1.0
		schlag(1.0 if i % 2 == 0 else 0.75)
	if not kuer.is_empty() or main.money <= 0.0 or absf(float(f.fest().get("zb", {}).get("1", [0.0])[0]) - 0.875) > 0.01:
		e.append("zirkus Auftritt %s %.1f" % [str(f.fest()), main.money])
	main.inv[1] = war
	return e


func posen() -> void:
	var her := func():
		f.zwang = "zirkus"
		kuer = {}
	f.foto("t170_zirkus", Vector3(3.4, 0.6, -13.0), Vector3(-0.4, 2.6, 0), her, 0.06)
	f.foto("t170_zirkus_seil", Vector3(0.4, 1.0, -4.0), Z0 + Vector3(0, 1.6, 1.5), func():
		her.call()
		main.prog["eier"] = {"nest": [], "tr": {}, "da": {"pingu": 1.0}, "von": {}}
		los_fx(77, "Tim", 1)
		kuer.i = 5
		kuer.u = 0.5
		_puppe.call_deferred(), -0.05)
	f.foto("t170_zirkus_jongleur", Vector3(0.0, 0.5, 6.0), Z0 + Vector3(0, 1.6, 0), func():
		her.call()
		los_fx(77, "Tim", 0)
		kuer.i = 8
		kuer.u = 0.2
		_puppe.call_deferred(), 0.0)
	f.foto("zw_klatschen", Vector3(0.6, 0.4, -5.4), Z0 + Vector3(0.2, 1.1, 0), func():   # ein Freund klatscht, mit Sachen am Gürtel und Runen auf der Axt
		her.call()
		main.prog["rune"] = {"blitz": 2, "gier": 1, "wind": 3, "schatz": 1}
		los_fx(77, "Tim", 0)
		kuer.i = 6
		var p: Node3D = main._spawn_player(201)
		p.player_name = "Lumi"
		main.rucksack3d.am_guertel[201] = ["melone", "banane", "kokos"]
		main.juwelen.reihen[201] = ["schatz", "wind", "gier", "blitz"]
		p.global_position = f.welt(Z0 + Vector3(0.9, 0.1, -2.2))
		p.target_pos = p.global_position
		p.yaw = f.node.global_rotation.y + 1.2
		p.target_yaw = p.yaw
		for i in 40:
			get_tree().create_timer(i * 0.5).timeout.connect(func():
				if not kuer.is_empty():
					kuer.u = 0.3
					klatsch_fx(201))
		_puppe.call_deferred(), 0.0)
	f.foto("t170_zirkus_fenster", Vector3(-2.4, 0.4, -9.4), KASSE + Vector3(0, 1.4, 0.4), func():
		her.call()
		f.auf(), 0.0)


## Nur für Kontrollbilder: ein Holzfäller an der Stelle des Künstlers
func _puppe() -> void:
	var p: Dictionary = FIG.bauen(main, node, "holz", steht(), PI, 2, "Hut_faeller")
	p.arm_l.rotation.x = 1.1
	p.arm_r.rotation.x = 1.1
	get_tree().create_timer(3.0).timeout.connect(p.n.queue_free)
