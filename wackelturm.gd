extends "res://tier216.gd"
## Update 216 Wackelturm: reihum legt jeder zwei Stämme auf den Stumpf, immer quer zur Lage darunter. Der Kran schwingt hin und her, [E] lässt los.
## Wer zu schief stapelt, wirft den Turm um und trägt einen Camp-Tag lang den Blödelhut. Alleine spielen zwei Leute aus dem Camp mit.
## Der Host zählt die Lagen (lagen = Abstand von der Mitte, abwechselnd auf x und z) und rechnet, ob der Turm steht (kipp).
## Daten: prog.wackelturm {r: [Name, Lagen], h: {Name: Tag}}: Rekord und wer den Hut trägt.

const PLATZ := AABB(Vector3(-2.3, 0, -2.3), Vector3(4.6, 3.0, 4.6))
const RINGE := [54.0]
const OBEN := 0.54
const DICK := 0.29
const HALB := 0.5                  # so weit darf der Schwerpunkt neben der Mitte einer Lage liegen
const SCHWUNG := 0.62              # so weit schwingt der Kran
const WARTE_S := 9.0
const ZUG_S := 12.0
const LEUTE := ["Opa Ewald", "Fischer Fiete"]
const SATZ_LEUTE := ["Ganz ruhig ...", "Das hält. Glaube ich.", "Nicht pusten!", "So macht man das!"]

var phase := ""                    # "", "warte", "zug", "faellt", "kippt"
var spieler: Array = []            # [Nummer oder -1/-2, Name]
var lagen := PackedFloat32Array()
var dran := 0
var uhr := 0.0
# Host
var losgelassen := false
var hut_t := 0.0
# Bild
var stapel: Array = []             # Node3D je Lage
var kran: Node3D
var nn: Array = []                 # die beiden Leute aus dem Camp
var tafel: Label3D
var kipp_r := Vector2.ZERO
var huete := {}                    # Nummer -> Hut am Kopf


func _init() -> void:
	_init_216("wackelturm")
	titel = "Wackelturm"


func bauen() -> void:
	node = Node3D.new()
	node.name = "WackelTurm"
	main.add_child(node)
	fk.verstecken(self)
	neu("WackelStumpf")
	fk.kollision(node, [[Vector3(1.9, 0.54, 1.9), Vector3(0, 0.27, 0)]])
	fk.rolle(node, 0.07, 2.0, Vector3(-2.0, 1.0, 1.9), Color(0.36, 0.2, 0.11))
	fk.rolle(node, 0.07, 2.0, Vector3(-0.6, 1.0, 1.9), Color(0.36, 0.2, 0.11))
	fk.kiste(node, Vector3(1.7, 0.95, 0.07), Vector3(-1.3, 1.6, 1.82), Color(0.2, 0.15, 0.12))
	fk.schild(node, "WACKELTURM", Vector3(-1.3, 1.88, 1.775), 46, Color(1, 0.83, 0.35))
	tafel = fk.schild(node, "", Vector3(-1.3, 1.5, 1.775), 27, Color(0.97, 0.94, 0.85))
	if headless:
		return
	kran = Node3D.new()
	node.add_child(kran)
	for s in [-0.45, 0.45]:
		neu("WackelStamm0", Vector3(0, 0, s), kran)
	for s in [-0.45, 0.45]:
		fk.rolle(kran, 0.02, 1.4, Vector3(s, 0.75, 0), Color(0.8, 0.66, 0.42), 5)
	fk.rolle(kran, 0.05, 1.2, Vector3(0, 1.45, 0), Color(0.5, 0.52, 0.56), 7, Vector3(0, 0, PI / 2))
	kran.visible = false
	schreiben()


func daten() -> Dictionary:
	return main.prog.get("wackelturm", {})


func schreiben() -> void:
	var r: Array = daten().get("r", [])
	tafel.text = tr("Rekord: %d Lagen, %s") % [int(r[1]), main.SPRACHE.verdecken(r[0])] if r.size() == 2 else tr("Noch kein Rekord")


## Ort der Lage i im Raum vom Ort
func ort(i: int, ab_: float) -> Vector3:
	var y := OBEN + DICK * (0.5 + i)
	return Vector3(ab_, y, 0) if i % 2 == 0 else Vector3(0, y, ab_)


## Steht der Turm? Gibt [so nah am Kippen 0..1, ab welcher Lage, Richtung] zurück. Ab 1 fällt er
static func kipp(l: PackedFloat32Array) -> Array:
	var best := [0.0, 0, Vector2.ZERO]
	for i in range(0, l.size() - 1):
		var m := Vector2.ZERO
		for j in range(i + 1, l.size()):
			m += Vector2(l[j], 0) if j % 2 == 0 else Vector2(0, l[j])
		m /= float(l.size() - i - 1)
		var d := m - (Vector2(l[i], 0) if i % 2 == 0 else Vector2(0, l[i]))
		var w := maxf(absf(d.x), absf(d.y)) / HALB + 0.012 * l.size()   # je höher, desto wackliger
		if w > float(best[0]):
			best = [w, i, d]
	return best


## Wo hängt der Kran? Er wird mit jeder Lage schneller
func schwing(t: float) -> float:
	return sin(t * (1.7 + 0.1 * lagen.size())) * SCHWUNG


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_e() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or not spieler_nah(s, 6.0):
		return
	var drin := spieler.any(func(x): return int(x[0]) == s)
	if phase == "":
		spieler = [[s, main._pname(s)]]
		stand_fx.rpc("warte", spieler, lagen, 0)
	elif phase == "warte" and not drin and spieler.size() < 6:
		spieler.append([s, main._pname(s)])
		stand_fx.rpc("warte", spieler, lagen, 0)
	elif phase == "warte" and drin and uhr > 0.6:
		_start()


@rpc("any_peer", "call_local", "reliable")
func req_los(ab_: float) -> void:
	if multiplayer.is_server() and phase == "zug" and not losgelassen and int(spieler[dran][0]) == main._sender() and is_finite(ab_):
		_leg(clampf(ab_, -SCHWUNG, SCHWUNG))


func _start() -> void:
	if spieler.size() == 1:
		spieler += [[-1, LEUTE[0]], [-2, LEUTE[1]]]
	losgelassen = false
	stand_fx.rpc("zug", spieler, PackedFloat32Array(), 0)


func _leg(ab_: float) -> void:
	losgelassen = true
	fall_fx.rpc(ab_)


func _host(delta: float) -> void:
	hut_t -= delta
	if hut_t <= 0.0:
		hut_t = 2.0
		_huete_alt()
	if phase == "":
		return
	if not spieler.any(func(x): return int(x[0]) > 0 and spieler_nah(int(x[0]), 16.0)):
		stand_fx.rpc("", [], PackedFloat32Array(), 0)
		return
	match phase:
		"warte":
			if uhr > WARTE_S:
				_start()
		"zug":
			var id := int(spieler[dran][0])
			if losgelassen:
				return
			if id > 0 and (main._player(id) == null or not spieler_nah(id, 16.0)):
				spieler.remove_at(dran)
				stand_fx.rpc("zug", spieler, lagen, dran % spieler.size())
			elif id > 0 and uhr > ZUG_S:
				_leg(schwing(uhr))
			elif id < 0 and uhr > 2.4:  # Leute aus dem Camp zielen dagegen, werden aber immer nervöser
				var soll := 0.0
				if lagen.size() >= 2:
					soll = -lagen[lagen.size() - 2] * 0.5
				_leg(clampf(soll + randfn(0.0, 0.05 + 0.022 * lagen.size()), -SCHWUNG, SCHWUNG))
		"faellt":
			if uhr < 0.7:
				return
			losgelassen = false
			if float(kipp(lagen)[0]) >= 1.0:
				_um()
			else:
				_rekord()
				stand_fx.rpc("zug", spieler, lagen, (dran + 1) % spieler.size())
		"kippt":
			if uhr > 4.0:
				stand_fx.rpc("", [], PackedFloat32Array(), 0)


func _rekord() -> void:
	var d: Dictionary = main.prog.get_or_add("wackelturm", {})
	if int(spieler[dran][0]) > 0 and lagen.size() > int(d.get("r", ["", 3])[1]):
		d["r"] = [str(spieler[dran][1]), lagen.size()]
		main.sync_prog.rpc(main.prog)


func _um() -> void:
	var nm := str(spieler[dran][1])
	var k := kipp(lagen)
	kipp_fx.rpc(int(k[1]), k[2])
	main._send_team(0, "RUMMS! %s hat den Wackelturm bei %d Lagen umgeworfen und trägt jetzt den Blödelhut." % [nm, lagen.size()])
	hut_auf(nm)


## Den Blödelhut trägt immer nur einer, bis zum nächsten Camp-Tag
func hut_auf(nm: String) -> void:
	main.prog.get_or_add("wackelturm", {})["h"] = {nm: int(main.draussen.klima.tage())}
	main.sync_prog.rpc(main.prog)


func _huete_alt() -> void:
	var h: Dictionary = daten().get("h", {})
	for nm in h.keys():
		if int(h[nm]) != int(main.draussen.klima.tage()):
			h.erase(nm)
			main.sync_prog.rpc(main.prog)


func fuer_neue(id: int) -> void:
	if phase != "":
		stand_fx.rpc_id(id, phase if phase == "warte" else "zug", spieler, lagen, dran)


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func stand_fx(ph: String, sp: Array, l: PackedFloat32Array, d: int) -> void:
	phase = ph
	spieler = sp
	lagen = l
	dran = d
	uhr = 0.0
	losgelassen = false
	if headless:
		return
	while stapel.size() > lagen.size():
		(stapel.pop_back() as Node3D).queue_free()
	while stapel.size() < lagen.size():
		_lage(stapel.size())
	for i in stapel.size():
		stapel[i].position = ort(i, lagen[i])
		stapel[i].rotation = Vector3(0, PI / 2 if i % 2 == 0 else 0.0, 0)
	var da := spieler.any(func(x): return int(x[0]) < 0)
	if da and nn.is_empty():
		nn = [FIG.bauen(main, node, "mensch", Vector3(1.9, 0, 0.6), 1.9, 3, "Hut_saeger"), FIG.bauen(main, node, "mensch", Vector3(0.7, 0, 1.95), 0.35, 5, "")]
	elif not da:
		weg(nn)
	if ph == "":
		schreiben()


func _lage(i: int) -> Node3D:
	var n := Node3D.new()
	node.add_child(n)
	for s in [-0.45, 0.45]:
		neu("WackelStamm%d" % (i % 4), Vector3(0, 0, s), n)
	stapel.append(n)
	return n


@rpc("authority", "call_local", "reliable")
func fall_fx(ab_: float) -> void:
	phase = "faellt"
	uhr = 0.0
	lagen.append(ab_)
	if headless:
		return
	var i := lagen.size() - 1
	var n := _lage(i)
	n.rotation.y = PI / 2 if i % 2 == 0 else 0.0
	n.position = ort(i, ab_) + Vector3(0, 0.55, 0)
	n.create_tween().tween_property(n, "position:y", ort(i, 0).y, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	get_tree().create_timer(0.22).timeout.connect(func():
		ton("klack", wo(ort(i, ab_)), 0.0, 0.75 + 0.03 * i)
		if hier(20.0):
			main.chips(wo(ort(i, ab_)), Color(0.6, 0.42, 0.25), 6))


@rpc("authority", "call_local", "reliable")
func kipp_fx(ab_lage: int, d: Vector2) -> void:
	phase = "kippt"
	uhr = 0.0
	if headless:
		return
	ton("hk_krach_0" if main.sfx.has("hk_krach_0") else "rumpel", wo(ort(ab_lage, 0)), 0.0)
	ton("rumpel", node.global_position, 0.0, 1.1)
	var r := Vector3(d.x, 0, d.y).normalized()
	for i in range(ab_lage + 1, stapel.size()):
		var n: Node3D = stapel[i]
		var h := i - ab_lage
		var ziel: Vector3 = r * (1.55 + 0.16 * h) + r.cross(Vector3.UP) * randf_range(-0.5, 0.5) + Vector3(0, DICK * 0.5, 0)
		var a := n.position
		var tw := n.create_tween()
		tw.tween_method(func(u: float):
			n.position = Vector3(lerpf(a.x, ziel.x, u), lerpf(a.y, ziel.y, u * u), lerpf(a.z, ziel.z, u)), 0.0, 1.0, 0.45 + 0.05 * h)
		tw.parallel().tween_property(n, "rotation", n.rotation + Vector3(randf_range(-2, 2), randf_range(-1, 1), randf_range(-2, 2)), 0.45 + 0.05 * h)
	main.chips(wo(Vector3(0, 1.0, 0)), Color(0.6, 0.42, 0.25), 30)
	if int(spieler[dran][0]) == ich_id():
		main.notify_local("Der Blödelhut gehört jetzt dir. Bis morgen früh!")


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if not ort_da():
		return
	uhr += delta
	if multiplayer.is_server():
		_host(delta)
	if headless:
		return
	_huete()
	schau_zeigen(phase in ["warte", "zug"] and spieler.any(func(x): return int(x[0]) == ich_id()), 700.0, 132.0)
	kran.visible = phase == "zug"
	if not hier(35.0):
		return
	if phase == "zug":
		var i := lagen.size()
		var p := ort(i, schwing(uhr))
		kran.position = p + Vector3(0, 0.55, 0)
		kran.rotation.y = PI / 2 if i % 2 == 0 else 0.0
	if phase in ["zug", "faellt"]:  # je schiefer, desto mehr wackelt er
		var w := float(kipp(lagen)[0])
		for i in stapel.size():
			stapel[i].rotation.z = sin(uhr * 7.0 + i * 0.3) * 0.02 * w * w
	for k in nn.size():
		var f: Dictionary = nn[k]
		var ich: bool = phase == "zug" and int(spieler[dran][0]) == -1 - k
		var t := Time.get_ticks_msec() * 0.001 + k * 2.0
		f.arm_l.rotation = Vector3(1.9 if ich else 0.1 + sin(t * 1.5) * 0.06, 0, 0.1)
		f.arm_r.rotation = Vector3(1.9 + sin(t * 9.0) * 0.1 if ich else 0.1 - sin(t * 1.5) * 0.06, 0, -0.1)
		f.kopf.rotation.x = 0.1 + 0.03 * lagen.size()
		f.k.position.y = absf(sin(t * 8.0)) * 0.12 if phase == "kippt" and int(spieler[dran][0]) != -1 - k else 0.0
		if ich and uhr < delta * 1.5 and randf() < 0.5:
			sagt(f, 2.1, SATZ_LEUTE.pick_random(), 2.0)


## Blödelhut auf den Kopf von dem, der ihn gerade trägt (auch bei den Leuten aus dem Camp, solange sie da stehen)
func _huete() -> void:
	var h: Dictionary = daten().get("h", {})
	for p in main.players_node.get_children():
		var soll: bool = h.has(str(p.player_name)) and p.head != null
		var da: bool = huete.has(p.peer_id) and is_instance_valid(huete[p.peer_id])
		if soll and not da:
			huete[p.peer_id] = neu("BloedelHut", Vector3(0, 0.36, 0), p.head, 0.0, 1.25)
		elif da and not soll:
			huete[p.peer_id].queue_free()
			huete.erase(p.peer_id)
	for k in nn.size():
		var hat: bool = h.has(LEUTE[k])
		var hut: Node3D = nn[k].get("hut")
		if hat and hut == null:
			nn[k]["hut"] = neu("BloedelHut", Vector3(0, 0.33, 0), nn[k].kopf, 0.0, 1.2)
		elif hut and not hat:
			hut.queue_free()
			nn[k].erase("hut")


func taste() -> String:
	return "Los!" if phase == "zug" and not spieler.is_empty() and int(spieler[dran][0]) == ich_id() else ""


func druck(an: bool) -> void:
	if an and uhr > 0.3 and not losgelassen:
		losgelassen = not multiplayer.is_server()  # der Host setzt es in _leg, sonst zählt sein eigener Stamm nicht
		req_los.rpc_id(1, schwing(uhr))


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var m := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	if phase == "warte":
		schrift(c, tr("Gleich geht es los! Wer macht noch mit?"), Vector2(0, 46), 24, gold, g.x, m)
		schrift(c, ", ".join(spieler.map(func(x): return tr(str(x[1])) if int(x[0]) < 0 else main.SPRACHE.verdecken(str(x[1])))), Vector2(0, 82), 20, creme, g.x, m)
		schrift(c, tr("Noch einmal tippen startet sofort.") if main.mobile else tr("Noch einmal [E] startet sofort."), Vector2(0, 114), 17, creme, g.x, m)
		return
	var ich := taste() != ""
	schrift(c, tr("Du bist dran! Lass los, wenn die Stämme richtig hängen.") if ich else tr("%s ist dran") % tr(str(spieler[dran][1])), Vector2(0, 40), 22, gold, g.x, m)
	var w := clampf(float(kipp(lagen)[0]), 0.0, 1.0)
	var r := Rect2(110, 62, g.x - 220, 22)
	c.draw_rect(r, Color(0.25, 0.17, 0.1))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * w, r.size.y)), Color(0.45, 0.8, 0.38).lerp(Color(0.92, 0.3, 0.2), w))
	schrift(c, tr("%d Lagen. Der Balken zeigt, wie sehr es wackelt.") % lagen.size(), Vector2(0, 112), 18, creme, g.x, m)


func target(_p: Vector3) -> Array:
	return ["turm"] if node and node.visible and phase in ["", "warte"] and fk.schaut(wo(Vector3(0, 0.6, 0)), 4.6, 0.7) else []


func prompt(t: Array) -> String:
	if t[0] == "takt":
		return ""
	if phase == "":
		return "[E] Wackelturm spielen"
	return "[E] Sofort anfangen" if spieler.any(func(x): return int(x[0]) == ich_id()) else "[E] Beim Wackelturm mitspielen"


func use(_t: Array) -> void:
	req_e.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	probe = true
	if float(kipp(PackedFloat32Array([0, 0, 0, 0]))[0]) > 0.2 or float(kipp(PackedFloat32Array([0, 0, 0.6]))[0]) < 1.0 or float(kipp(PackedFloat32Array([0, 0.3, -0.2, -0.3]))[0]) >= 1.0:
		f.append("wackelturm kippt falsch")
	var alt = main.prog.get("wackelturm")
	var ort_alt := [node.visible, main.local_player.global_position]
	node.visible = true
	main.local_player.global_position = node.global_position + Vector3(0, 0.2, 2.6)
	spieler = [[ich_id(), "Test"]]
	_start()
	for k in 400:  # die Leute aus dem Camp spielen, der Mensch legt immer ganz daneben
		uhr += 1.0
		if phase == "zug" and int(spieler[dran][0]) > 0 and not losgelassen:
			if lagen.size() == 0:  # einmal über die echte Taste
				druck(true)
				if phase != "faellt":
					f.append("wackelturm: Loslassen zählt beim Host nicht")
					break
			else:
				_leg(0.55 if lagen.size() % 4 < 2 else 0.6)
		_host(0.1)
		if phase == "kippt":
			break
	if phase != "kippt" or daten().get("h", {}).size() != 1:
		f.append("wackelturm fällt nie um (%s, %d Lagen)" % [phase, lagen.size()])
	stand_fx("", [], PackedFloat32Array(), 0)
	node.visible = ort_alt[0]
	main.local_player.global_position = ort_alt[1]
	main.prog.erase("wackelturm")
	if alt != null:
		main.prog["wackelturm"] = alt
	probe = false
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	main.shot_posen.append(["wackelturm", func():
		main.day_time = 0.45
		main._pose(wo(Vector3(-0.4, 0.3, -4.2)), wo(Vector3(0, 0.3, 0)), 0.04)
		stand_fx("zug", [[ich_id(), "Mia"], [-1, LEUTE[0]], [-2, LEUTE[1]]], PackedFloat32Array([0.05, -0.1, 0.12, 0.08, -0.1, 0.05]), 0)
		uhr = 2.0
		await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["wackelturm_kippt", func():
		kipp_fx(1, Vector2(1, 0.3))
		await get_tree().create_timer(0.42).timeout])
	main.shot_posen.append(["wackelturm_hut", func():
		stand_fx("warte", [[ich_id(), "Mia"], [-1, LEUTE[0]], [-2, LEUTE[1]]], PackedFloat32Array(), 0)
		main.prog["wackelturm"] = {"h": {LEUTE[0]: int(main.draussen.klima.tage())}, "r": ["Mia", 12]}
		main._pose(wo(Vector3(0.6, 0.3, -2.6)), wo(Vector3(1.9, 0.3, 0.6)), -0.05)
		await get_tree().create_timer(1.5).timeout])
