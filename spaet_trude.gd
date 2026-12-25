extends "res://spaet_ding.gd"
## Update 149, Zone 11: Schildkröte Trude. Erst ist sie ein schnarchender Mooshügel. Dreimal klopfen: sie wacht auf und spaziert von da an
## den Waldweg Richtung Camp und zurück. Wer oben auf der Plattform steht, fährt mit. Bananen machen sie schnell, am Ende gräbt sie etwas aus.
## Der Host führt sie (stand), alle rechnen dazwischen gleich weiter.

const WEIT := 130.0        # so weit den Weg hinunter
const TEMPO := 2.4
const TURBO := 5.0
const PAUSE := 9.0
const BOX := AABB(Vector3(-1.5, 2.3, -1.8), Vector3(3.0, 3.2, 3.6))   # Plattform auf dem Panzer
const OBEN := 2.75

var weg := PackedVector3Array()
var lang := PackedFloat32Array()
var s := 0.0               # Meter auf dem Weg
var ri := 1.0
var pause := 4.0
var turbo := 0.0
var ry := 0.0
var schritt := 0.0
var steht := false
var fort := false          # mit der Band auf Tour
var klopf := 0
var k: Node3D              # die laufende Trude
var kopf: Node3D
var lider: Node3D
var beine: Array = []
var schwanz: Node3D
var tarnung: Node3D
var schnarch := 0.0
var sockel: CollisionShape3D


func wach() -> bool:
	return int(main.prog.get("spaet", {}).get("trude", 0)) > 0


func _wege() -> void:
	if not weg.is_empty():
		return
	var o: Dictionary = sp.ort(z)
	weg = PackedVector3Array([o.p, o.p.lerp(o.weg, 0.55)])
	var r0: float = main._eucl_c(o.weg)
	var r := r0 - 5.0
	while r > r0 - WEIT:
		var a: float = main.trail_angle(o.k, r)
		weg.append(main.CENTER + Vector3(cos(a), 0, sin(a)) * r)
		r -= 4.0
	lang = PackedFloat32Array([0.0])
	for i in range(1, weg.size()):
		lang.append(lang[i - 1] + weg[i].distance_to(weg[i - 1]))
	ry = o.ry


func bei_m(m: float) -> Vector3:
	_wege()
	for i in range(1, weg.size()):
		if m <= lang[i]:
			return weg[i - 1].lerp(weg[i], (m - lang[i - 1]) / (lang[i] - lang[i - 1]))
	return weg[weg.size() - 1]


func ende() -> float:
	_wege()
	return lang[lang.size() - 1]


func hier_x() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, ry), bei_m(s))


func wo() -> Vector3:
	return bei_m(s)


func lauf(delta: float) -> void:
	if not wach():
		return
	_wege()
	turbo = maxf(0.0, turbo - delta)
	var soll := bei_m(clampf(s + ri * 2.5, 0.0, ende())) - bei_m(clampf(s - ri * 1.5, 0.0, ende()))
	if pause > 0.0:
		pause -= delta
		steht = true
		if pause <= 0.0 and (s <= 0.0 or s >= ende()):
			ri = 1.0 if s <= 0.0 else -1.0
		if pause > 3.0:
			return
		if pause > 0.0:  # die letzten Sekunden dreht sie sich schon um
			var r2 := 1.0 if s <= 0.0 else -1.0
			soll = bei_m(clampf(s + r2 * 3.0, 0.0, ende())) - bei_m(s)
	var w := atan2(-soll.x, -soll.z)
	ry = rotate_toward(ry, w, delta * 0.9)
	if pause > 0.0:
		return
	steht = absf(wrapf(w - ry, -PI, PI)) > 0.7 or _jemand_davor()
	if steht:
		return
	var v := TURBO if turbo > 0.0 else TEMPO
	s = clampf(s + ri * v * delta, 0.0, ende())
	schritt += delta * v * 1.5
	if (s >= ende() and ri > 0.0) or (s <= 0.0 and ri < 0.0):
		pause = PAUSE
		if multiplayer.is_server():
			_graben()


## Höflich: steht jemand direkt vor der Nase, wartet sie
func _jemand_davor() -> bool:
	var x := hier_x().affine_inverse()
	for p in main.players_node.get_children():
		var l: Vector3 = x * p.global_position
		if l.y < 2.0 and l.z < -2.4 and l.z > -5.4 and absf(l.x) < 1.7:
			return true
	return false


## Host: am Ende buddelt sie für alle, die mitgeritten sind, eine Kleinigkeit aus
func _graben() -> void:
	if auf_tour():
		return
	var x := hier_x()
	sp.fx.rpc(z, "buddel", [])
	for p in main.players_node.get_children():
		var l: Vector3 = x.affine_inverse() * p.global_position
		if BOX.grow(0.6).has_point(l):
			sp.lohn(p.peer_id, z, 5.0, "bernstein" if randf() < 0.3 else "harz", 1, 3, "Trude hat für dich gebuddelt!")


func stand() -> Array:
	return [s, ri, pause, turbo] if wach() else []


func setze(d: Array) -> void:
	if absf(s - float(d[0])) > 0.8:
		s = d[0]
	ri = d[1]
	pause = d[2]
	turbo = d[3]


func bauen() -> void:
	_wege()
	teil("TrudeNest")
	k = Node3D.new()
	node.add_child(k)
	teil("TrudePanzer", Vector3.ZERO, 0.0, k)
	kopf = teil("TrudeKopf", Vector3(0, 1.15, -2.2), 0.0, k)
	lider = teil("TrudeLider", Vector3.ZERO, 0.0, kopf)
	schwanz = teil("TrudeSchwanz", Vector3(0, 1.0, 2.4), 0.0, k)
	beine = []
	for x in [-1.15, 1.15]:
		for zz in [-1.45, 1.45]:
			beine.append(teil("TrudeBein", Vector3(x, 0.95, zz), 0.0, k))
	kiste(Vector3(2.7, 1.55, 3.3), Vector3(0, 1.975, 0), k)
	kiste(Vector3(3.6, 1.7, 4.8), Vector3(0, 0.95, 0), k)
	tarnung = teil("TrudeTarnung")
	var h := SphereShape3D.new()
	h.radius = 2.9
	sockel = form(h, Vector3(0, -0.1, 0))
	licht(Vector3(0, 4.2, -0.6), Color(1.0, 0.8, 0.45), 9.0, 2.2, false, k)
	k.global_transform = hier_x()


func zeigen() -> void:
	tarnung.visible = not wach()
	sockel.disabled = wach()
	k.visible = wach() and not auf_tour()


## Update 198: sie trägt gerade der Band die Sachen (trudeband.gd)
func auf_tour() -> bool:
	return main.funktionen.trudeband.dabei()


func physik(_delta: float) -> void:
	if not wach():
		return
	if auf_tour() != fort:
		fort = not fort
		zeigen()
	if fort:
		k.global_position.y = -60.0  # dort oben fährt so lange niemand mit
		return
	var alt := k.global_transform
	if alt.origin.y < -30.0:
		k.global_transform = hier_x()
		return
	var neu := hier_x()
	neu.origin.y += absf(sin(schritt)) * 0.05
	k.global_transform = neu
	mitnehmen(alt, neu, BOX)


func nah(delta: float) -> void:
	schnarch -= delta
	if not wach():
		tarnung.scale = Vector3.ONE * (1.0 + 0.02 * sin(uhr * 2.2))
		if schnarch <= 0.0:
			schnarch = 5.7
			ton("sz_schnarch", mitte() + Vector3(0, 1, 0), 0.0, 0.8)
		return
	for i in 4:
		var ph := schritt + (PI if i in [1, 2] else 0.0)
		beine[i].rotation.x = 0.0 if steht else sin(ph) * 0.42
		beine[i].position.y = 0.95 + (0.0 if steht else maxf(0.0, cos(ph)) * 0.14)
	var buddelt: bool = pause > PAUSE - 3.5 and s > 1.0
	kopf.rotation.x = lerpf(kopf.rotation.x, -0.5 + 0.25 * sin(uhr * 14.0) if buddelt else 0.06 * sin(schritt), minf(1.0, delta * 5.0))
	kopf.rotation.y = lerpf(kopf.rotation.y, 0.5 * sin(uhr * 0.7) if steht else 0.12 * sin(schritt * 0.5), minf(1.0, delta * 3.0))
	lider.visible = fmod(uhr, 4.3) < 0.16
	schwanz.rotation.y = sin(uhr * (9.0 if turbo > 0.0 else 2.6)) * 0.5
	if buddelt and fmod(uhr, 0.35) < delta:
		main.chips(kopf.global_position + k.global_basis * Vector3(0, -0.8, -1.4), Color(0.42, 0.28, 0.15), 10)
	if turbo > 0.0 and not steht and fmod(uhr, 0.3) < delta:
		main.chips(k.global_position + Vector3(0, 0.2, 0) + k.global_basis.z * 2.6, Color(0.7, 0.6, 0.42), 7)


func bitte(p: int, was: String, _i: int) -> void:
	if was == "klopf" and not wach() and bei(p, mitte(), 7.0):
		klopf += 1
		if klopf >= 3:
			daten()["trude"] = 1
			main.sync_prog.rpc(main.prog)
			main._send_team(0, "%s hat Trude geweckt. Das war gar kein Hügel!" % main._pname(p))
		sp.fx.rpc(z, "klopf", [klopf])
	elif was == "auf" and wach() and bei(p, wo(), 7.0):
		sp.fx.rpc(z, "auf", [p])
	elif was == "banane" and wach() and bei(p, wo(), 7.0):
		if main.hat(p, "banane") < 1:
			main._tell(p, "Trude schaut auf deine Taschen. Sie mag Bananen!")
			return
		main.nimm(p, "banane", 1)
		main._send_inv(p)
		turbo = 40.0
		sp.fx.rpc(z, "mampf", [])


func fx(was: String, d: Array) -> void:
	match was:
		"klopf":
			var p := mitte() + Vector3(0, 1.5, 0)
			ton("klopf", p, 3.0, 0.7)
			if d[0] >= 3:
				ton("rumpel", p, 4.0, 0.8)
				ton("tapir", p, -4.0, 0.6)
				if not headless:
					for i in 6:
						main.chips(p + Vector3(randf_range(-2, 2), randf_range(-1, 1), randf_range(-2, 2)), Color(0.35, 0.6, 0.2), 30)
					main._shake_near(p, 0.5, 25.0)
			elif not headless:
				main.chips(p, Color(0.4, 0.65, 0.25), 14)
				if main.local_player.global_position.distance_to(p) < 20.0:
					main.notify_local(["Der Hügel brummt: \"Hmmm? Noch fünf Minuten ...\"", "Der Hügel wackelt! Klopf noch einmal."][clampi(int(d[0]) - 1, 0, 1)])
		"auf":
			if d[0] == main._my_id() and node:
				main.local_player.global_position = hier_x() * Vector3(0, OBEN + 0.15, 0.4)
				main.local_player.velocity = Vector3.ZERO
				ton("klack", wo(), 0.0, 0.8)
		"mampf":
			turbo = 40.0
			ton("schnurr", wo(), 4.0, 0.8)
			ton("knack", wo(), 0.0)
		"buddel":
			ton("raschel", wo(), 4.0, 0.7)


func oben() -> bool:
	return BOX.has_point(hier_x().affine_inverse() * main.local_player.global_position)


func target() -> Array:
	if not wach():
		return ["klopf"] if schaut(mitte() + Vector3(0, 1.4, 0), 5.2, 0.7) else []
	if fort:
		return []
	var x := hier_x()
	if schaut(x * Vector3(0, 1.6, -3.4), 4.4, 0.8):
		return ["banane"]
	if not oben() and schaut(x * Vector3(0, 1.8, 0.4), 4.8, 0.7):
		return ["auf"]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"klopf":
			return "[E] An den Hügel klopfen"
		"auf":
			return "[E] Auf Trudes Rücken klettern"
	return "[E] Trude eine Banane geben (sie wird flott)" if turbo <= 0.0 else "Trude kaut. Festhalten!"


func use(t: Array) -> void:
	sp.req.rpc_id(1, z, t[0], 0)


func selbsttest() -> Array:
	var f := []
	if ende() < WEIT * 0.9:
		f.append("spaet trude weg %.0f" % ende())
	var eng := 99.0
	var was := ""
	var meiden: Array = sp._meiden(z) + sp._meiden(z - 1) + sp._meiden(z - 2)
	for w in main.draussen.ww.posts:
		meiden.append([w.pos, 0.8])
	for m in range(8, int(ende())):
		var p := bei_m(m)
		for b in meiden:
			var ab: float = p.distance_to(main._flat(b[0])) - minf(float(b[1]), 7.0)
			if ab < eng:
				eng = ab
				was = str(b)
		for i in main.t_pos.size():
			if main.t_pos[i].distance_to(Vector2(p.x, p.z)) - main.tree_r(i) < 2.0:
				f.append("spaet trude baum bei %d m" % m)
				break
	print("SPAET Trude: %.0f m Weg, engste Stelle %.1f m (%s)" % [ende(), eng, was])
	if eng < 2.2:
		f.append("spaet trude eng %.1f %s" % [eng, was])
	bitte(1, "klopf", 0)  # zu weit weg: zählt nicht
	if klopf != 0 or wach():
		f.append("spaet trude klopfen")
	daten()["trude"] = 1
	pause = 0.0
	s = 0.0
	ri = 1.0
	for i in 600:
		lauf(0.1)
	if s < 20.0 or not is_finite(ry):
		f.append("spaet trude läuft nicht %.1f" % s)
	main.prog.spaet.erase("trude")
	s = 0.0
	ri = 1.0
	pause = 4.0
	return f


func bilder() -> Array:
	return [
		["", 0.45, Vector3(1.5, 0.2, -8.5), Vector3(0, 1.4, 0), -0.02],
		["_wach", 0.45, Vector3(3.2, 0.2, -8.0), Vector3(0, 1.4, 0), 0.0, _auf],
		["_weg", 0.42, Vector3.ZERO, Vector3.ZERO, -0.05, _am_weg, 1],
		["_n", 0.0, Vector3(3.2, 0.2, -8.0), Vector3(0, 1.4, 0), 0.0, _auf],
	]


func _auf() -> void:
	daten()["trude"] = 1
	s = 0.0
	pause = 60.0
	zeigen()


func _am_weg() -> void:
	s = 45.0
	pause = 0.0
	await get_tree().create_timer(3.0).timeout
	pause = 99.0
	var x := hier_x()
	main._pose(x * Vector3(4.0, 0.2, -6.5), x * Vector3(0, 1.4, 0), 0.0)
