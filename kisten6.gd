extends Node
## Update 115 Baumkisten groß: jede Kiste hat eine Seltenheit (Farbe am Beschlag), manche ein Schloss.
## Sie fällt mit dem Baum und bleibt am Boden liegen. [E]: Brecheisen setzt an, hebelt, der Deckel springt auf,
## der Inhalt fliegt sichtbar heraus zum Öffner. Verschlossene Kisten brauchen einen Schlüssel aus dem Team-Schlüsselbund
## (Schlüssel gibt es in Holzkisten, Laubhaufen und Erzfelsen). Seltenheit und Schloss hängen am Baum (Hash): alle sehen dasselbe.

var main: Node
var w: Node
var headless := DisplayServer.get_name() == "headless"
const NAMEN := ["Holzkiste", "Eisenkiste", "Goldkiste", "Juwelenkiste"]
const FARBEN := [Color(0.78, 0.55, 0.32), Color(0.72, 0.76, 0.82), Color(1.0, 0.8, 0.25), Color(0.75, 0.4, 1.0)]
const HTML := ["#7a4a1e", "#56606c", "#a87a00", "#7a2fb0"]
const GELD := [20.0, 45.0, 100.0, 220.0]
const LIEGT := 900.0        # so lange bleibt eine Kiste liegen
const HEBEL_SEK := 1.3

var liegend := {}           # id -> {pos, rar, schloss, yaw, node, deckel, auf}
var next_id := 1
var host_t := {}            # Host: id -> Zeit gelandet
var oeffnet := {}           # Host: id -> true


func rar(i: int) -> int:
	var h: int = abs(hash(i * 31 + 5)) % 100
	return 0 if h < 58 else (1 if h < 84 else (2 if h < 96 else 3))


func schloss(i: int) -> bool:
	return rar(i) >= 2 or abs(hash(i * 17 + 3)) % 6 == 0


func schluessel() -> int:
	return int(w.d().get("schluessel", 0))


## welt3: Kiste in der Krone hübsch machen (Seltenheit, Schloss)
func schmuecken(n: MeshInstance3D, i: int) -> void:
	var r := rar(i)
	n.mesh = main.glb_mesh(w.GLB, "Kiste%d" % r)
	n.scale = Vector3.ONE * 1.4
	var dk := MeshInstance3D.new()
	dk.mesh = main.glb_mesh(w.GLB, "Deckel%d" % r)
	dk.position = Vector3(0, 0.36, 0.24)
	n.add_child(dk)
	if schloss(i):
		var s := MeshInstance3D.new()
		s.mesh = main.glb_mesh(w.GLB, "Schloss")
		s.position = Vector3(0, 0.26, -0.27)
		n.add_child(s)


# ================================================================ Host

## aus main._after_fall statt der alten Kisten-Sache: die Kiste landet unter der Krone
func landet(i: int) -> void:
	if not multiplayer.is_server():
		return
	var p: Vector3 = main.welt3.kiste_pos(i) if main.welt3 else main.tree_pos(i)
	p.y = 0.0
	var id := next_id
	next_id += 1
	var e := {"pos": p, "rar": rar(i), "schloss": schloss(i), "yaw": float(i % 360) * 0.0174}
	liegend[id] = e
	host_t[id] = Time.get_ticks_msec() * 0.001
	kiste_neu.rpc(id, p, int(e.rar), bool(e.schloss), float(e.yaw), 0.75)
	if int(e.rar) >= 2:
		main._send_team(0, "Eine %s ist aus der Krone gefallen!" % NAMEN[int(e.rar)])


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server() and not host_t.is_empty():
		var jetzt := Time.get_ticks_msec() * 0.001
		for id in host_t.keys():
			if jetzt - float(host_t[id]) > LIEGT and not oeffnet.has(id):
				host_t.erase(id)
				weg.rpc(id)
	if headless:
		return
	for id in liegend:
		var e: Dictionary = liegend[id]
		if e.get("node") and not bool(e.get("auf", false)) and int(e.rar) >= 2:
			(e.node as Node3D).rotation.z = sin(Time.get_ticks_msec() * 0.004 + id) * 0.02  # wackelt ein bisschen: hier ist was Gutes drin


@rpc("authority", "call_local", "reliable")
func kiste_neu(id: int, p: Vector3, r: int, sl: bool, yaw: float, verz: float) -> void:
	next_id = maxi(next_id, id + 1)
	var e := {"pos": p, "rar": r, "schloss": sl, "yaw": yaw, "auf": false}
	liegend[id] = e
	if headless:
		return
	var n := MeshInstance3D.new()
	n.mesh = main.glb_mesh(w.GLB, "Kiste%d" % r)
	n.position = p
	n.rotation.y = yaw
	n.scale = Vector3.ONE * 1.4
	n.visible = verz <= 0.0
	main.add_child(n)
	var dk := MeshInstance3D.new()
	dk.mesh = main.glb_mesh(w.GLB, "Deckel%d" % r)
	dk.position = Vector3(0, 0.36, 0.24)
	n.add_child(dk)
	e.node = n
	e.deckel = dk
	if sl:
		var s := MeshInstance3D.new()
		s.mesh = main.glb_mesh(w.GLB, "Schloss")
		s.position = Vector3(0, 0.26, -0.27)
		n.add_child(s)
		e.schloss_n = s
	if r >= 1:  # Schimmer in der Farbe der Seltenheit
		var li := OmniLight3D.new()
		li.light_color = FARBEN[r]
		li.light_energy = 0.5 + 0.4 * r
		li.omni_range = 2.5
		li.position = Vector3(0, 0.8, 0)
		n.add_child(li)
	if verz > 0.0:
		get_tree().create_timer(verz).timeout.connect(func():
			if is_instance_valid(n):
				n.visible = true
				var tw := n.create_tween()
				n.scale = Vector3(1.8, 0.6, 1.8)
				tw.tween_property(n, "scale", Vector3.ONE * 1.4, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))


@rpc("authority", "call_local", "reliable")
func weg(id: int) -> void:
	var e: Dictionary = liegend.get(id, {})
	liegend.erase(id)
	if e.get("node") and is_instance_valid(e.node):
		var n: Node3D = e.node
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3(0.1, 0.1, 0.1), 0.4)
		tw.tween_callback(n.queue_free)


@rpc("any_peer", "call_local", "reliable")
func req_oeffnen(id: int) -> void:
	if not multiplayer.is_server() or not liegend.has(id) or oeffnet.has(id):
		return
	var s: int = main._sender()
	var e: Dictionary = liegend[id]
	var pl = main._player(s)
	if pl == null or main._flat(pl.global_position).distance_to(e.pos) > 3.5:
		return
	if bool(e.schloss):
		if schluessel() <= 0:
			main._tell(s, "Verschlossen! Ihr habt keinen Schlüssel. Schlüssel stecken in Holzkisten, Laubhaufen und Erzfelsen.")
			return
		w.d()["schluessel"] = schluessel() - 1
		w.senden()
	oeffnet[id] = true
	hebel_fx.rpc(id, s)
	await get_tree().create_timer(HEBEL_SEK).timeout
	if not main.in_game:
		return
	var beute := beute_fuer(int(e.rar))
	for b in beute:
		var k: String = b[0]
		if k == "geld":
			main.money += float(b[1])
		elif k == "schluessel":
			w.d()["schluessel"] = schluessel() + int(b[1])
		else:
			main._give(s, k, int(b[1]))
	var st: Array = w.d().get("kisten", [0, 0, 0, 0])
	st[int(e.rar)] = int(st[int(e.rar)]) + 1
	w.d()["kisten"] = st
	w.senden()
	auf_fx.rpc(id, s, beute)
	main._send_team(0, "%s hat eine %s geöffnet: %s" % [main._pname(s), NAMEN[int(e.rar)], beute_text(beute)])
	host_t[id] = Time.get_ticks_msec() * 0.001 - LIEGT + 8.0  # offen: verschwindet bald
	oeffnet.erase(id)


func beute_fuer(r: int) -> Array:
	var out := []
	out.append(["geld", main.zone_value(main.unlocked_zone) * GELD[r] * main.mill_mult() * randf_range(0.8, 1.25)])
	match r:
		0:
			out.append([["kokos", "melone", "banane"][randi() % 3], 1 + randi() % 2])
			if randf() < 0.25:
				out.append(["schluessel", 1])
		1:
			out.append(["kokos", 1])
			out.append(["melone", 1])
			out.append(["pilz", 2])
			if randf() < 0.35:
				out.append(["schluessel", 1])
		2:
			out.append(["goldpilz", 1])
			out.append(["harz", 3])
			if randf() < 0.2:
				out.append(["juwel", 1])
		3:
			out.append(["juwel", 1])
			out.append(["bernstein", 1])
			out.append(["gold", 1])
	return out


func beute_text(b: Array) -> String:
	var t := []
	for x in b:
		if x[0] == "geld":
			t.append(main.fmt(float(x[1])))
		elif x[0] == "schluessel":
			t.append("ein Schlüssel")
		else:
			t.append("%d %s" % [int(x[1]), main.ITEMS[x[0]].name if main.ITEMS.has(x[0]) else str(x[0])])
	return ", ".join(t)


## Host: Schlüssel in den Team-Schlüsselbund (Laub, Erz ...)
func schluessel_geben(s: int, n: int, wo: Vector3) -> void:
	w.d()["schluessel"] = schluessel() + n
	w.senden()
	main._tell(s, "Ein Schlüssel! Er hängt jetzt am Team-Schlüsselbund (%d). Passt in jede verschlossene Kiste." % schluessel())
	schluessel_fx.rpc(wo)


@rpc("authority", "call_local", "reliable")
func schluessel_fx(wo: Vector3) -> void:
	if headless:
		return
	var k := MeshInstance3D.new()
	k.mesh = main.glb_mesh(w.GLB, "Schluessel")
	k.scale = Vector3.ONE * 2.5
	main.add_child(k)
	k.global_position = wo + Vector3(0, 0.8, 0)
	var tw := k.create_tween().set_parallel()
	tw.tween_property(k, "global_position", wo + Vector3(0, 2.6, 0), 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(k, "rotation:y", TAU * 2.0, 1.2)
	tw.chain().tween_property(k, "scale", Vector3.ZERO, 0.3)
	tw.chain().tween_callback(k.queue_free)
	main.play_sfx("pling", wo, -2.0, 1.3)


# ================================================================ Animationen (alle)

@rpc("authority", "call_local", "reliable")
func hebel_fx(id: int, peer: int) -> void:
	var e: Dictionary = liegend.get(id, {})
	if headless or e.is_empty() or not e.get("node"):
		return
	var n: Node3D = e.node
	var be := MeshInstance3D.new()  # Brecheisen setzt vorne am Deckel an und hebelt dreimal
	be.mesh = main.glb_mesh(w.GLB, "Brecheisen")
	n.add_child(be)
	be.position = Vector3(0.15, 0.3, -0.45)
	be.rotation = Vector3(-0.9, 0, 0.25)
	var tw := be.create_tween()
	for k in 3:
		tw.tween_property(be, "rotation:x", -0.4, 0.16).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func():
			main.play_sfx("knack", n.global_position, -6.0, 0.8 + k * 0.15)
			main.chips(n.global_position + Vector3(0, 0.6, 0), Color(0.7, 0.5, 0.3), 5))
		tw.tween_property(be, "rotation:x", -0.9, 0.22)
	tw.tween_callback(be.queue_free)
	if e.get("schloss_n") and is_instance_valid(e.schloss_n):  # Schlüssel dreht, Schloss springt ab
		var sn: Node3D = e.schloss_n
		var st := sn.create_tween()
		st.tween_property(sn, "rotation:z", PI / 2, 0.3)
		st.tween_property(sn, "position", sn.position + Vector3(0.3, -0.25, -0.3), 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		st.tween_callback(func(): main.play_sfx("pling", n.global_position, -4.0, 0.9))
	if peer == main._my_id():
		main.notify_local("Brecheisen ansetzen ... hebeln ...")


@rpc("authority", "call_local", "reliable")
func auf_fx(id: int, peer: int, beute: Array) -> void:
	var e: Dictionary = liegend.get(id, {})
	if e.is_empty():
		return
	e.auf = true
	if headless or not e.get("node"):
		return
	var n: Node3D = e.node
	var r := int(e.rar)
	var dk: Node3D = e.deckel
	var tw := dk.create_tween()
	tw.tween_property(dk, "rotation:x", 1.9, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.play_sfx("knack", n.global_position, 0.0, 1.2)
	main.play_sfx("fanfare" if r >= 2 else "buy", n.global_position, -4.0 if r >= 2 else -2.0, 1.0)
	var glanz := CPUParticles3D.new()  # Glitzer in der Farbe der Seltenheit
	glanz.amount = 18 + r * 12
	glanz.one_shot = true
	glanz.explosiveness = 0.8
	glanz.lifetime = 1.2
	glanz.direction = Vector3.UP
	glanz.spread = 25.0
	glanz.initial_velocity_min = 2.0
	glanz.initial_velocity_max = 4.0 + r
	glanz.gravity = Vector3(0, -2, 0)
	var sm := BoxMesh.new()
	sm.size = Vector3(0.07, 0.07, 0.07)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = FARBEN[r]
	gm.emission_enabled = true
	gm.emission = FARBEN[r]
	gm.emission_energy_multiplier = 2.0
	sm.material = gm
	glanz.mesh = sm
	glanz.position = Vector3(0, 0.45, 0)
	n.add_child(glanz)
	glanz.emitting = true
	var pl = main._player(peer)
	var ziel: Vector3 = pl.global_position + Vector3(0, 1.0, 0) if pl else n.global_position + Vector3(0, 2, 2)
	var start: Vector3 = n.global_position + Vector3(0, 0.6, 0)
	var k := 0
	for b in beute:
		var anz := 1
		var mesh: Mesh
		var mat: Material = null
		if b[0] == "geld":
			anz = 6 + r * 3
			mesh = main.glb_mesh(w.GLB, "Muenze")
		elif b[0] == "schluessel":
			mesh = main.glb_mesh(w.GLB, "Schluessel")
		else:
			anz = mini(int(b[1]), 3)
			var bm := BoxMesh.new()
			bm.size = Vector3(0.22, 0.22, 0.22)
			mesh = bm
			mat = main._mat(main.ITEMS[b[0]].color if main.ITEMS.has(b[0]) else Color.WHITE)
		for j in anz:
			_flug(mesh, mat, start, ziel, k * 0.07 + 0.3, 2.0 if b[0] == "schluessel" else 1.6)
			k += 1
		var txt: String = main.fmt(float(b[1])) if b[0] == "geld" else ("Schlüssel!" if b[0] == "schluessel" else "+%d %s" % [int(b[1]), main.ITEMS[b[0]].name if main.ITEMS.has(b[0]) else b[0]])
		var col: Color = Color(1, 0.85, 0.3) if b[0] == "geld" else FARBEN[r].lightened(0.3)
		var dl := 0.3 + k * 0.07
		get_tree().create_timer(dl).timeout.connect(func(): main.float_text(start + Vector3(randf_range(-0.5, 0.5), 0.8, 0), txt, col, 56))


## Ein Stück Beute fliegt im Bogen aus der Kiste zum Öffner
func _flug(mesh: Mesh, mat: Material, a: Vector3, b: Vector3, verz: float, sk: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	if mat:
		m.material_override = mat
	m.scale = Vector3.ONE * sk
	m.visible = false
	main.add_child(m)
	m.global_position = a
	var seite := Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	var mitte: Vector3 = (a + b) * 0.5 + Vector3(0, 2.5 + randf() * 1.2, 0) + seite
	var tw := m.create_tween()
	tw.tween_interval(verz)
	tw.tween_callback(func(): m.visible = true)
	tw.tween_method(func(t: float):
		m.global_position = a.lerp(mitte, t).lerp(mitte.lerp(b, t), t)
		m.rotation += Vector3(0.2, 0.3, 0.1), 0.0, 1.0, 0.75)
	tw.tween_callback(func():
		main.play_sfx("pling", b, -14.0, randf_range(1.0, 1.5))
		m.queue_free())


# ================================================================ [E] und Karte

func _naechste(pos: Vector3, r: float) -> int:
	var best := -1
	var bd := r
	for id in liegend:
		var e: Dictionary = liegend[id]
		if bool(e.get("auf", false)):
			continue
		var dd: float = main._flat(pos).distance_to(main._flat(e.pos))
		if dd < bd:
			bd = dd
			best = id
	return best


func target(pos: Vector3) -> Array:
	var id := _naechste(pos, 2.4)
	return [] if id < 0 or not w.schaut(liegend[id].pos + Vector3(0, 0.5, 0), 2.4, 0.8) else ["w6", "kisten", id]


func prompt(t: Array) -> String:
	var e: Dictionary = liegend.get(int(t[2]), {})
	if e.is_empty():
		return ""
	var nm: String = NAMEN[int(e.rar)]
	if bool(e.schloss):
		if schluessel() <= 0:
			return "%s ist verschlossen. Kein Schlüssel im Team-Schlüsselbund!" % nm
		return "[E] %s aufschließen (Schlüsselbund: %d)" % [nm, schluessel()]
	return "[E] %s mit dem Brecheisen aufhebeln" % nm


func use(t: Array) -> void:
	var e: Dictionary = liegend.get(int(t[2]), {})
	if e.is_empty():
		return
	if bool(e.schloss) and schluessel() <= 0:
		main.notify_local("Verschlossen! Schlüssel stecken in Holzkisten, Laubhaufen und Erzfelsen.")
		main.play_sfx("klack")
		return
	req_oeffnen.rpc_id(1, int(t[2]))


func blick() -> Array:
	var lp = main.local_player
	if lp == null or liegend.is_empty():
		return []
	var id := _naechste(lp.global_position, 6.0)
	if id < 0:
		return []
	var e: Dictionary = liegend[id]
	var wp: Vector3 = e.pos + Vector3(0, 0.7, 0)
	if not w.schaut(wp, 6.0, 0.9):
		return []
	var r := int(e.rar)
	var s := "[b][color=%s]%s[/color][/b]  ·  %s" % [HTML[r], NAMEN[r], ["gewöhnlich", "selten", "sehr selten", "legendär"][r]]
	s += "\nDrin: " + ["Geld und Obst, oft ein Schlüssel", "mehr Geld, Obst, Pilze, manchmal ein Schlüssel", "viel Geld, Goldpilz, Harz, manchmal ein Juwel", "ein Vermögen, Juwel, Bernstein, Goldene Frucht"][r]
	if bool(e.schloss):
		s += "\n[b]Verschlossen[/b]  ·  Team-Schlüsselbund: [b][color=%s]%d[/color][/b]" % ["#2f7a1f" if schluessel() > 0 else "#9a3b1e", schluessel()]
	var st: Array = w.d().get("kisten", [0, 0, 0, 0])
	s += "\n[color=#6b4a1e]Schon geöffnet: %d Holz · %d Eisen · %d Gold · %d Juwel[/color]" % [int(st[0]), int(st[1]), int(st[2]), int(st[3])]
	return [wp + Vector3(0.6, 0.3, 0), main.icon_tex("item_kiste"), s]


func sync_neu(id: int) -> void:
	for k in liegend:
		var e: Dictionary = liegend[k]
		kiste_neu.rpc_id(id, k, e.pos, int(e.rar), bool(e.schloss), float(e.yaw), 0.0)


func selbsttest(fails: Array) -> void:
	var n := [0, 0, 0, 0]
	for i in 2000:
		n[rar(i)] += 1
	if n[0] < 900 or n[3] < 20 or n[3] > 200:
		fails.append("kisten-rar %s" % str(n))
	var vor_k := schluessel()
	var vor_g: float = main.money
	var ln := liegend.size()
	var baum := -1
	for i in range(11, main.t_pos.size(), main.welt3.KISTE_MOD if main.welt3 else 211):
		if main.welt3 and main.welt3.kiste_baum(i):
			baum = i
			break
	if baum < 0:
		fails.append("kisten-baum")
		return
	landet(baum)
	if liegend.size() != ln + 1:
		fails.append("kisten-landet")
		return
	var id: int = next_id - 1
	main._player(1).global_position = liegend[id].pos + Vector3(0, 0.5, 1.0)
	w.d()["schluessel"] = 1
	liegend[id].schloss = true
	req_oeffnen(id)
	if schluessel() != 0 or not oeffnet.has(id):
		fails.append("kisten-schloss %d" % schluessel())
	var b := beute_fuer(3)
	if b.size() < 3 or str(b[0][0]) != "geld":
		fails.append("kisten-beute")
	w.d()["schluessel"] = vor_k
	main.money = vor_g
