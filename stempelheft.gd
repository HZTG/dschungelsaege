extends "res://wald216.gd"
## Update 216: das Stempelheft. In jeder Zone steht am Weg ein Pult mit Stempel. Jeder hat sein eigenes Heft: [E], der Stempel saust herunter, das Heft
## klappt auf, und das Bild der Zone klebt darin. Eine volle Reihe (fünf Zonen) bringt ein Geschenk, das volle Heft ein großes Fest.
## Der Host sucht die Plätze: prog.wald216.stempelort {x3, z3, r3: Zentimeter}, Hefte: prog.wald216.heft {Name: Bits}

const SICHT_ := 75.0
const GABEN := [["honig", 2], ["karte", 2], ["goldpilz", 2], ["gold", 1], ["gold", 2]]
const SPRUCH := ["RUMMS! Klebt.", "PATSCH! Ein bisschen schief. So muss das.", "KLATSCH! Der Tisch lebt noch.", "BONK! Jetzt ist es amtlich.", "ZACK! Riecht nach Tinte und Abenteuer."]

var such := 0.0
var pult: Node3D              # das eine Pult in der Nähe
var pult_z := 0
var hammer: Node3D
var heft: Node3D


func ort_z(z: int) -> Vector3:
	var d := stand("stempelort")
	return Vector3(int(d["x%d" % z]) / 100.0, 0, int(d["z%d" % z]) / 100.0) if d.has("x%d" % z) else Vector3.INF


func hat(name_: String, z: int) -> bool:
	return int(stand("heft").get(name_, 0)) & (1 << (z - 1)) != 0


## Host: ein schmaler Streifen direkt am Weg. Die großen Orte halten 3,4 m Abstand vom Weg, das Pult passt davor
func suche_z(z: int) -> bool:
	var form := SphereShape3D.new()
	form.radius = 0.7
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = form
	for f in [0.5, 0.4, 0.6, 0.3, 0.7, 0.45, 0.55]:
		for dk in main.TRAILS:
			var k: int = (z * 3 + dk) % main.TRAILS
			var m: Vector3 = WF.auf_pfad(main, k, lerpf(main.ZR[z - 1], main.ZR[z], f))
			var vor_: Vector3 = (WF.auf_pfad(main, k, lerpf(main.ZR[z - 1], main.ZR[z], f) + 2.0) - m).normalized()
			for s: float in [1.0, -1.0]:
				var quer: Vector3 = Vector3(-vor_.z, 0, vor_.x) * s
				var q: Vector3 = m + quer * 2.7
				if main.zone_at(q) != z or main._blocked(q, z) or _am_tor(q) or main.draussen.bahn.frei_halten(q, 1.0) or fk.frei_halten(q) or not main._trees_near(q, 1.4).is_empty() or not baeume_um(q, 1.6, 1).is_empty():
					continue
				frage.transform = Transform3D(Basis(), q + Vector3(0, 1.0, 0))
				if not main.get_world_3d().direct_space_state.intersect_shape(frage, 1).is_empty():
					continue
				merke("stempelort", "x%d" % z, int(q.x * 100.0))
				merke("stempelort", "z%d" % z, int(q.z * 100.0))
				merke("stempelort", "r%d" % z, int(atan2(quer.x, quer.z) * 100.0))
				return true
	return false


var erst_ab := {}             # Zone -> vorher nicht noch einmal suchen
const WF := preload("res://wegfrei.gd")


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	uhr += delta
	such -= delta
	if such <= 0.0:
		such = 1.0
		if multiplayer.is_server() and main.tutor.fertig():
			for p in main.players_node.get_children():
				var z: int = main.zone_at(p.global_position)
				if z >= 1 and z <= int(main.unlocked_zone) and main.cave_of(p.global_position) < 0 and ort_z(z) == Vector3.INF and uhr > float(erst_ab.get(z, 0.0)):
					if not suche_z(z):
						erst_ab[z] = uhr + 20.0   # nur diese Zone wartet, nicht alle
		_abgleich()
	if pult and hammer and ich_ab(pult.position) < 30.0 and heft == null:
		hammer.position.y = 0.95 + 0.05 * sin(uhr * 2.4)


func _abgleich() -> void:
	var z: int = main.zone_at(main.local_player.global_position)
	var o := ort_z(z) if z >= 1 else Vector3.INF
	if pult and (pult_z != z or o == Vector3.INF or ich_ab(pult.position) > SICHT_ + 15.0):
		pult.queue_free()
		pult = null
	if pult == null and o != Vector3.INF and ich_ab(o) < SICHT_:
		_bauen(z, o)


func _bauen(z: int, o: Vector3) -> void:
	pult = Node3D.new()
	pult.name = "Stempelpult"
	main.add_child(pult)
	pult.position = o
	pult.rotation.y = int(stand("stempelort").get("r%d" % z, 0)) / 100.0
	pult_z = z
	ding("StrBank", pult, Vector3.ZERO, 0.9, GO)
	hammer = ding("StrHammer", pult, Vector3(0.12, 0.95, 0.3), 0.75, GO)
	fk.kollision(pult, [[Vector3(0.9, 0.8, 0.9), Vector3(0, 0.4, 0)]])
	if headless:
		return
	fk.schild(pult, main.tr("STEMPEL %d") % z, Vector3(0, 0.42, -0.56), 40, Color(1.0, 0.93, 0.75))


func target(p: Vector3) -> Array:
	if pult == null or heft or main._flat(p).distance_to(pult.position) > 3.4 or not fk.schaut(pult.position + Vector3(0, 0.8, 0), 3.2, 0.7):
		return []
	return ["stempel"]


func prompt(_t: Array) -> String:
	return "[E] Ins Stempelheft schauen" if hat(fk.ich(), pult_z) else "[E] Das Heft abstempeln"


func use(_t: Array) -> void:
	req_stempel.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_stempel() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if p == null:
		return
	var z: int = main.zone_at(p.global_position)
	if z < 1 or ort_z(z) == Vector3.INF or not darf(s, ort_z(z), 5.0, 900):
		return
	var name_: String = main._pname(s)
	var neu_ := not hat(name_, z)
	if neu_:
		merke("heft", name_, int(stand("heft").get(name_, 0)) | (1 << (z - 1)))
		var b := int(stand("heft")[name_])
		var reihe := (z - 1) / 5
		if (b >> (reihe * 5)) & 31 == 31:
			main._give(s, GABEN[reihe][0], GABEN[reihe][1])
			main._tell(s, main.tr("Eine Reihe im Stempelheft ist voll! Dafür gibt es: %d %s") % [GABEN[reihe][1], main.sache(GABEN[reihe][0], GABEN[reihe][1])])
		if b == (1 << 25) - 1:
			main.money += fk.preis(100.0)
			main._send_team(0, "%s hat alle 25 Stempel! Der ganze Wald applaudiert. +%s Geld" % [name_, main.fmt(fk.preis(100.0))])
	stempel_fx.rpc(z, s, neu_, int(stand("heft").get(name_, 0)), randi() % SPRUCH.size())


@rpc("authority", "call_local", "reliable")
func stempel_fx(z: int, s: int, neu_: bool, bits: int, spruch: int) -> void:
	if headless or pult == null or pult_z != z:
		return
	if heft:
		heft.queue_free()
	heft = Node3D.new()
	pult.add_child(heft)
	heft.position = Vector3(0, 1.75, 0.1)
	fk.kiste(heft, Vector3(1.52, 1.52, 0.05), Vector3(0, 0, 0.03), Color(0.62, 0.24, 0.16))
	fk.kiste(heft, Vector3(1.4, 1.4, 0.05), Vector3.ZERO, Color(0.96, 0.91, 0.78))
	var frisch: Sprite3D
	for k in 25:
		var sp := Sprite3D.new()
		sp.texture = main.icon_tex("zl_%d" % (k + 1))
		if sp.texture == null:
			continue
		sp.pixel_size = 0.24 / sp.texture.get_width()
		sp.position = Vector3(0.52 - 0.26 * (k % 5), 0.52 - 0.26 * (k / 5), -0.04)
		sp.rotation.y = PI
		if not bits & (1 << k):
			sp.modulate = Color(0.45, 0.36, 0.26, 0.22)
		heft.add_child(sp)
		if k == z - 1:
			frisch = sp
	heft.scale = Vector3(0.02, 1, 1)
	var tw := heft.create_tween()
	tw.tween_property(heft, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.play_sfx("papier", pult.position, 0.0)
	if neu_ and frisch:
		var gr := frisch.scale
		frisch.scale = gr * 0.01
		var h := hammer.create_tween()
		h.tween_property(hammer, "position", Vector3(0.12, 1.9, 0.1), 0.35)
		h.tween_property(hammer, "position", Vector3(0.12, 0.95, 0.3), 0.09)
		h.tween_callback(func():
			main.play_sfx("bumm", pult.position, 0.0, 1.5)
			main.play_sfx("klatsch", pult.position, 0.0)
			main.chips(pult.position + Vector3(0, 1.0, 0), Color(0.35, 0.3, 0.75), 14)
			main.float_text(pult.position + Vector3(0, 2.9, 0), main.tr(SPRUCH[spruch % SPRUCH.size()]), Color(1, 0.9, 0.55), 52)
			if s == main._my_id():
				main.local_player.shake(0.12)
			var fr := frisch.create_tween()
			fr.tween_property(frisch, "scale", gr * 2.2, 0.16)
			fr.tween_property(frisch, "scale", gr, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if (bits >> ((z - 1) / 5 * 5)) & 31 == 31:
				main.confetti_at(pult.position + Vector3(0, 2.6, 0))
				main.play_sfx("fanfare", pult.position, 0.0))
	var buch := heft
	in_sek(5.0, func():
		if is_instance_valid(buch):
			fort(buch)
			if buch == heft:
				heft = null)


func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("wald216", {}).duplicate(true), main.money, main.inv.duplicate(true), main.local_player.global_position, main.unlocked_zone]
	main.prog["wald216"] = {}
	main.unlocked_zone = main.MAX_ZONE
	var ohne := []
	for z in range(1, 26):
		if not suche_z(z):
			ohne.append(z)
			continue
		main.local_player.global_position = ort_z(z) + Vector3(0, 0.3, 0)
		ms.clear()
		req_stempel()
		if not hat(fk.ich(), z):
			f.append("stempelheft: Zone %d kein Stempel" % z)
	if not ohne.is_empty():
		f.append("stempelheft: kein Platz in Zone %s" % [ohne])
	_abgleich()
	main.prog["wald216"] = alt[0]
	main.money = alt[1]
	main.inv = alt[2]
	main.local_player.global_position = alt[3]
	main.unlocked_zone = alt[4]
	return f


func posen() -> void:
	main.shot_posen.append(["stempelheft", func():
		main.unlocked_zone = maxi(3, main.unlocked_zone)
		main.day_time = 0.45
		main.draussen.klima.force = "trocken"
		if ort_z(3) == Vector3.INF:
			suche_z(3)
		var o := ort_z(3)
		var ry := int(stand("stempelort").r3) / 100.0
		main._pose(o + Basis(Vector3.UP, ry) * Vector3(0.7, 0, -3.4), o, 0.0)
		await get_tree().create_timer(1.5).timeout
		_abgleich()
		stempel_fx(3, main._my_id(), true, 0b1010110111, 1)
		await get_tree().create_timer(1.1).timeout])
