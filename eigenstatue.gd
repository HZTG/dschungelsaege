extends "res://zielmodul.gd"
## Update 224: Vor jedem bewohnten Haus steht der Besitzer als Statue, und darauf sitzt immer dieselbe Taube. Je länger keiner putzt, desto mehr
## Kleckse. Nach gut einer Woche ist sie richtig schön vollgekackt. [E] putzt sie: Die Taube fliegt beleidigt eine Runde, setzt sich und fängt von vorn an.
## Daten: main.prog.statuen {Name: Camp-Zeit des letzten Putzens (Tage mit Bruchteil)}. Wie viele Kleckse, folgt daraus, alle sehen dasselbe

const FIGUREN := preload("res://figuren.gd")
const ORT := Vector3(2.5, 0, -4.1)      # auf dem Grundstück, zwischen Bauschild vom Zaun und Gießkanne
const SOCKEL := 0.5
const JE_TAG := 3.0
const MAX := 26
const VOLL := 15
const PUTZ_S := 2.6
const FLUG_S := 5.0
const GURR := ["Gurr. Noch ein bisschen mehr links.", "Gurr! Das ist Kunst.", "Ich sitze hier nur so.", "Gurr. Von hier oben trifft man alles."]
const STOLZ := ["Gurr! Mein schönstes Werk.", "Fast fertig. Da ist noch eine Lücke.", "Gurr. Bitte nicht anfassen, das trocknet noch."]
const SAUBER := ["Meine ganze Arbeit!", "Gurr! Dann eben noch mal.", "Unerhört! Gurr!"]

var bilder := {}             # Haus -> {n, key, kleckse: [], zeigt, taube, fl, hand, blase, sag_t}
var acc := 0.0
var ms := {}                 # Host: Haus -> ms
var gurr_t := 8.0


func offen() -> bool:
	return main.haus != null and main.haus.stufe(fk.ich()) >= 1


func zeit() -> float:
	return float(main.draussen.klima.tage()) + float(main.day_time)


## So viele Kleckse sind auf der Statue von nm
func menge(nm: String) -> int:
	var seit := float(main.prog.get("statuen", {}).get(nm, zeit() - 1.0))
	return clampi(int(maxf(0.0, zeit() - seit) * JE_TAG + 0.96), 0, MAX)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.haus == null or main.haus.grund.is_empty() or main.local_player == null or main.draussen == null or main.prog.is_empty():
		return
	acc += delta
	if acc > 0.8:
		acc = 0.0
		if host():
			_host()
		if not headless and main.haus.platziert > 0:
			for i in main.haus.grund.size():
				_abgleich(i)
	if headless:
		return
	gurr_t -= delta
	for i in bilder:
		var b: Dictionary = bilder[i]
		if is_instance_valid(b.n) and fk.nah(b.n, 30.0):
			if b.kleckse.size() < MAX:   # einer je Bild, sonst ruckelt es
				b.kleckse.append(_klecks(b.n, b.netz, b.kleckse.size(), b.hand))
			_taube(b, delta)
			if gurr_t < 0.0 and b.fl < 0.0 and fk.nah(b.n, 6.0):
				gurr_t = randf_range(22.0, 40.0)
				_sag(b, (STOLZ if b.zeigt >= VOLL else GURR).pick_random())


## Wer neu ein Haus hat, fängt mit einer sauberen Statue an
func _host() -> void:
	for g in main.haus.grund:
		if g.name != "" and int(g.st) >= 1 and not main.prog.get("statuen", {}).has(g.name):
			daten("statuen")[g.name] = snappedf(zeit(), 0.001)
			main.sync_prog.rpc(main.prog)


func _abgleich(i: int) -> void:
	var g: Dictionary = main.haus.grund[i]
	var da: bool = g.name != "" and int(g.st) >= 1
	var sk := 0
	for p in main.players_node.get_children():
		if str(p.player_name) == g.name:
			sk = int(p.skin)
	var key := "%s %d %s" % [g.name, sk, main.look.data(g.name)] if da else ""
	var b: Dictionary = bilder.get(i, {})
	if b.get("key", "") != key:
		if b.has("n"):
			b.n.queue_free()
		bilder.erase(i)
		if da:
			_bauen(i, g, sk, key)
	if not da:
		return
	b = bilder[i]
	var soll := menge(g.name) if b.putz <= 0.0 else 0
	if b.fl >= 0.0 or b.putz > 0.0:
		return
	if soll < b.zeigt:
		_kleckse(b, 0)
	while b.zeigt < mini(soll, b.kleckse.size()):
		var neu: bool = b.bereit and soll - b.zeigt == 1
		_kleckse(b, b.zeigt + 1)
		if neu and fk.nah(b.n, 20.0):  # gerade eben: plopp
			var k: Node3D = b.kleckse[b.zeigt - 1]
			var gr: Vector3 = k.scale
			k.scale = gr * 0.05
			k.create_tween().tween_property(k, "scale", gr, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			main.play_sfx("plumps", k.global_position, -12.0, 2.2)
	b.bereit = b.kleckse.size() >= soll


func _kleckse(b: Dictionary, n: int) -> void:
	b.zeigt = n
	for k in b.kleckse.size():
		b.kleckse[k].visible = k < n


func _bauen(i: int, g: Dictionary, sk: int, key: String) -> void:
	var n := Node3D.new()
	n.name = "EigenStatue"
	g.node.add_child(n)
	n.position = ORT
	fk.teil(n, "camp213", "StatueSockel", Vector3.ZERO).visibility_range_end = 70.0
	var l: Label3D = fk.schild(n, g.name, Vector3(0, 0.29, -0.505), 26, Color(0.3, 0.2, 0.1))
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.visibility_range_end = 18.0
	var f: Dictionary = FIGUREN.bauen(main, n, "holz", Vector3(0, SOCKEL, 0), 0.0, sk, "", main.look.aussehen(g.name, sk))
	f.arm_r.rotation.x = 2.5
	f.arm_l.rotation.z = -0.5
	var netz := PackedVector3Array()
	for mi in f.n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = fk.statue._stein()
		mi.visibility_range_end = 70.0
		if mi.mesh and mi.is_visible_in_tree():
			netz.append_array((n.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_faces())
	netz.append_array(main.glb_mesh("res://models/camp213.glb", "StatueSockel").get_faces())
	fk.kollision(n, [[Vector3(1.25, 0.5, 1.1), Vector3(0, 0.25, 0)], [Vector3(0.7, 1.9, 0.5), Vector3(0, 1.4, 0)]])
	var hand: Vector3 = n.global_transform.affine_inverse() * (f.arm_r.global_transform * Vector3(0, -0.66, 0))
	var b := {"n": n, "key": key, "kleckse": [], "netz": netz, "zeigt": 0, "bereit": false, "putz": 0.0, "fl": -1.0, "hand": hand, "sag_t": 0.0}
	b["taube"] = fk.teil(n, "camp213", "StatueTaube", hand)
	b.taube.visibility_range_end = 70.0
	b["blase"] = fk.blase(n, hand.y + 0.75)
	bilder[i] = b


## Klecks Nummer k: von oben oder von der Seite auf die Figur geworfen, er klebt genau auf der Oberfläche
func _klecks(n: Node3D, netz: PackedVector3Array, k: int, hand: Vector3) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2240 + k
	var mi: MeshInstance3D
	for versuch in 12:
		var oben := k % 3 != 1
		var von: Vector3
		var ri := Vector3.DOWN
		if oben:
			von = Vector3(rng.randf_range(-0.34, 0.34), 3.4, rng.randf_range(-0.3, 0.3)) if k % 2 == 0 else Vector3(rng.randf_range(-0.6, 0.6), 3.4, rng.randf_range(-0.5, 0.45))
		else:
			var w := rng.randf_range(-1.2, 1.2)
			var ziel := Vector3(0, rng.randf_range(1.0, 2.25), 0)
			von = ziel + Vector3(sin(w), 0.25, -cos(w)) * 1.6
			ri = (ziel - von).normalized()
		var best := INF
		var wo := Vector3.ZERO
		var nor := Vector3.UP
		for j in range(0, netz.size(), 3):
			var p = Geometry3D.ray_intersects_triangle(von, ri, netz[j], netz[j + 1], netz[j + 2])
			if p != null and von.distance_to(p) < best:
				best = von.distance_to(p)
				wo = p
				nor = (netz[j + 1] - netz[j]).cross(netz[j + 2] - netz[j]).normalized()
		if best == INF or wo.distance_to(hand) < 0.16:
			continue
		if nor.dot(ri) > 0.0:
			nor = -nor
		var gr := rng.randf_range(0.55, 1.05)
		if nor.y > 0.45:
			mi = fk.teil(n, "leben224", "Klecks0", wo - nor * 0.005, 0.0, gr)
			mi.basis = Basis(Quaternion(Vector3.UP, nor)) * Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * gr)
		else:
			mi = fk.teil(n, "leben224", "Klecks1", wo, atan2(-nor.x, -nor.z), gr * 0.8)
		break
	if mi == null:
		mi = fk.teil(n, "leben224", "Klecks0", Vector3(rng.randf_range(-0.5, 0.5), SOCKEL, rng.randf_range(-0.45, -0.3)), rng.randf() * TAU, 0.7)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	mi.visible = false
	return mi


func _sag(b: Dictionary, text: String) -> void:
	b.blase.text = tr(text)
	b.blase.visible = true
	b.sag_t = 3.6
	main.play_sfx("bird", b.taube.global_position, -12.0, 0.55)


func _taube(b: Dictionary, delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if b.sag_t > 0.0:
		b.sag_t -= delta
		b.blase.visible = b.sag_t > 0.0
	if b.putz > 0.0:
		b.putz -= delta
		_kleckse(b, mini(b.zeigt, int(b.voll * clampf(b.putz / (PUTZ_S - 0.4), 0.0, 1.0))))
	var ta: Node3D = b.taube
	if b.fl < 0.0:  # sie sitzt, ruckt mit dem Kopf und trippelt
		ta.position = b.hand
		ta.rotation = Vector3(0.1 * sin(t * 5.0) * float(sin(t * 0.7) > 0.2), 0.9 * sin(t * 0.35), 0)
		return
	b.fl += delta
	var k: float = b.fl / FLUG_S
	var w := k * TAU * 1.5
	var weit := sin(minf(k, 1.0) * PI) * 1.9
	var neu: Vector3 = b.hand + Vector3(sin(w) * weit, sin(minf(k, 1.0) * PI) * 1.1 + 0.05 * sin(t * 22.0), (1.0 - cos(w)) * 0.5 * weit)
	var d: Vector3 = neu - ta.position
	if Vector2(d.x, d.z).length() > 0.001:
		ta.rotation.y = lerp_angle(ta.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 9.0))
	ta.rotation.z = 0.35 * sin(t * 24.0)   # sie flattert
	ta.position = neu
	if k >= 1.0:
		b.fl = -1.0
		ta.rotation.z = 0.0
		_sag(b, SAUBER.pick_random())


# ---------------------------------------------------------------- Putzen: jeder darf

@rpc("any_peer", "call_local", "reliable")
func req_putzen(i: int) -> void:
	if not host() or i < 0 or i >= main.haus.grund.size():
		return
	var nm: String = main.haus.grund[i].name
	var s: int = main._sender()
	var p = main._player(s)
	if nm == "" or p == null or menge(nm) < 1 or Time.get_ticks_msec() < int(ms.get(i, 0)) or main._flat(p.global_position).distance_to(main._flat(main.haus._welt(i, ORT))) > 4.5:
		return
	ms[i] = Time.get_ticks_msec() + int((PUTZ_S + FLUG_S) * 1000.0)
	putzen_fx.rpc(i, s)
	daten("statuen")[nm] = snappedf(zeit() + PUTZ_S / main.DAY_SECONDS, 0.0001)
	main.sync_prog.rpc(main.prog)


@rpc("authority", "call_local", "reliable")
func putzen_fx(i: int, peer: int) -> void:
	var p = main._player(peer)
	if headless or not bilder.has(i) or p == null:
		return
	var b: Dictionary = bilder[i]
	b.putz = PUTZ_S
	b["voll"] = b.zeigt
	b.fl = 0.0
	main.play_sfx("bird", b.taube.global_position, -6.0, 0.7)
	var bu: Node3D = fk.teil(p.arm_r, "leben224", "Buerste", Vector3(0, -0.66, -0.06))
	bu.rotation.x = -PI / 2
	p.tool_pivot.visible = false
	fk.team.quatsch.tun[peer] = {"art": "fn", "t": 0.0, "dauer": PUTZ_S, "f": _schrubbt}
	for k in 6:
		get_tree().create_timer(0.1 + k * 0.4).timeout.connect(func():
			if is_instance_valid(b.n):
				main.chips(b.n.to_global(Vector3(randf_range(-0.3, 0.3), randf_range(1.0, 2.1), -0.3)), Color(0.94, 0.95, 0.98), 9)
				main.play_sfx("spritz", b.n.global_position, -12.0, randf_range(1.2, 1.6)))
	get_tree().create_timer(PUTZ_S).timeout.connect(func():
		if is_instance_valid(bu):
			bu.queue_free()
		if is_instance_valid(p):
			p.tool_pivot.visible = true
			fk.team.quatsch.sagen(peer, tr("So. Blitzblank!"), 2.2))


func _schrubbt(p: Node3D, t: float) -> void:
	p.arm_r.rotation = Vector3(2.0 + 0.45 * sin(t * 13.0), 0, 0.3 * cos(t * 13.0))
	p.arm_l.rotation = Vector3(0.9, 0, 0)
	p.head.rotation = Vector3(0.2, 0.12 * sin(t * 6.0), 0)


func target(_p: Vector3) -> Array:
	if headless:
		return []
	for i in bilder:
		var b: Dictionary = bilder[i]
		if b.zeigt > 0 and b.fl < 0.0 and b.putz <= 0.0 and fk.schaut(b.n.to_global(Vector3(0, 1.4, 0)), 3.4, 0.84):
			return ["putzen", i]
	return []


func prompt(t: Array) -> String:
	return "[E] Richtig schön vollgekackt! Statue putzen" if bilder.has(t[1]) and bilder[t[1]].zeigt >= VOLL else "[E] Statue putzen"


func use(t: Array) -> void:
	req_putzen.rpc_id(1, int(t[1]))


func selbsttest() -> Array:
	var f := []
	var nm: String = main._pname(1)
	var alt := [main.prog.get("haus"), main.prog.get("statuen"), main.local_player.global_position]
	main.prog["haus"] = {nm: {"st": 1, "holz": 0.0, "m": {}}}
	main.prog["statuen"] = {nm: zeit() - 20.0}
	main.haus.auffrischen()
	var i: int = main.haus.index_von(nm)
	if menge(nm) != MAX:
		f.append("eigenstatue wird nicht voll %d" % menge(nm))
	main.local_player.global_position = main.haus._welt(i, ORT + Vector3(0, 0, -1.6))
	ms.clear()
	req_putzen(i)
	if menge(nm) > 1:
		f.append("eigenstatue nicht sauber %d" % menge(nm))
	main.prog.statuen[nm] = zeit() - 2.0
	if menge(nm) != 6:
		f.append("eigenstatue zwei Tage %d" % menge(nm))
	main.local_player.global_position = alt[2]
	for k in 2:
		if alt[k] == null:
			main.prog.erase(["haus", "statuen"][k])
		else:
			main.prog[["haus", "statuen"][k]] = alt[k]
	main.haus.auffrischen()
	return f


func posen() -> void:
	var nm: String = fk.ich()
	var h: Node = main.haus
	var bild := func(tage: float):
		main.day_time = 0.45
		main.prog["haus"] = {nm: {"st": 3, "holz": 50.0, "m": {}}}
		main.prog["statuen"] = {nm: zeit() - tage}
		var t: Transform3D = h.grund[h.index_von(nm)].node.global_transform
		main._pose(t * (ORT + Vector3(-0.5, 0.1, -2.7)), t * (ORT + Vector3(0, 1.5, 0)), 0.05)
		await get_tree().create_timer(2.4).timeout
	main.shot_posen.append(["statue224_sauber", bild.bind(0.5)])
	main.shot_posen.append(["statue224_halb", bild.bind(3.0)])
	main.shot_posen.append(["statue224_voll", bild.bind(20.0)])
	main.shot_posen.append(["statue224_putzen", func():
		ms.clear()
		req_putzen(h.index_von(nm))
		main.local_player.toggle_view()
		await get_tree().create_timer(1.3).timeout])
	main.shot_posen.append(["statue224_flug", func():
		await get_tree().create_timer(0.9).timeout
		main.local_player.toggle_view()])
