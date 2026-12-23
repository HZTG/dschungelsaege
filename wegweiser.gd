extends Node
## Update 122 Wegweiser-Netz:
## - Holz-Wegweiser an jedem Camp-Ausgang (7 Trampelpfade) und an jedem Außenposten-Platz (ab Zone 3).
## - Wer an einem Außenposten-Wegweiser vorbeiläuft, hat ihn fürs ganze Team entdeckt. Die Arme zeigen in die echte
##   Richtung der entdeckten Ziele (Camp + bis zu 3 Außenposten). Auf einen Arm schauen, [E]: Seilbahn-Fahrt
##   (Gondel am Seil im hohen Bogen über den Wald, alle sehen sie), kein Teleport ohne Show.
## - Ausgetretene Wege: der Host merkt sich, wo Spieler draußen laufen (5-m-Felder); oft begangene Felder werden
##   als Erd-Flecken sichtbar, so treten sich echte Wege in den Boden.
## Daten: main.prog.ww {"p<zone>": 1} (entdeckt), main.prog.trampel {"x,z": n}

var main: Node
var d: Node
const ARM_H := [2.75, 2.4, 2.05, 1.7]
const RIDE_H := 3.05
const PFAD_ZELLE := 5.0
const PFAD_BIS_Z := -1650.0    # dahinter liegt die Winterinsel (Mitte z -1900): im Schnee keine braunen Trampelpfade
const PFAD_MAX := 360
const PFAD_N_MAX := 40
const PFAD_SICHTBAR := 3
const PFAD_T := 2.0

var posts: Array = []       # {id, pos, name, zone, node, arme [{ziel, dir, h}]}
var gebaut_bis := -1
var sig := ""
var tick := 0.0
var fahrt := {}             # lokale Fahrt: {b, dir}
var gondeln: Array = []     # sichtbare Fahrten aller Spieler: {node, seil, a, b, sag, dur, t}
var pfad_t := 0.0
var pfad_dirty := false
var pfad_sync := 0.0
var pfad_sig := -1
var pfad_mm: MultiMeshInstance3D


func besucht(id: String) -> bool:
	return id.begins_with("c") or main.prog.get("ww", {}).has(id)


func _camp_post(k: int) -> Vector3:
	var r: float = main.ZR[0] + 9.0  # Update 132: hinter dem Rundweg
	var a: float = main.trail_angle(k, r)
	var p: Vector3 = main.CENTER + Vector3(cos(a), 0, sin(a)) * r
	var quer := Vector3(-sin(a), 0, cos(a)) * 3.2
	return p - quer if main.in_hain(p + quer + (main.HAIN_POS - p - quer).limit_length(3.0)) else p + quer  # nicht im Hain-Zaun


func frei_halten(p: Vector3) -> bool:
	if main._eucl_c(p) > main.ZR[0] + 16.0:
		return false
	for k in main.TRAILS:
		if main._flat(p).distance_to(main._flat(_camp_post(k))) < 3.6:  # Arme sind 1,5 m lang
			return true
	return false


func bauen() -> void:
	zeigen()


## alle Wegweiser für die offenen Zonen
func zeigen() -> void:
	gebaut_bis = main.unlocked_zone
	for p in posts:
		if p.node:
			p.node.queue_free()
	posts = []
	for k in main.TRAILS:
		posts.append({"id": "c%d" % k, "pos": _camp_post(k), "name": "CAMP", "zone": 0})
	for z in range(d.posten.AB_ZONE, main.unlocked_zone + 1):
		posts.append({"id": "p%d" % z, "pos": d.posten.xf(z) * Vector3(2.6, 0, -3.8), "name": "ZONE %d\n%s" % [z, main.ZONES[z].name.to_upper()], "zone": z})
	for p in posts:
		var n := Node3D.new()
		n.name = "Wegweiser_" + p.id
		main.add_child(n)
		n.global_position = p.pos
		d.teil("WegPfosten", n)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.35, 3.2, 0.35)
		cs.shape = bx
		cs.position = Vector3(0, 1.6, 0)
		body.add_child(cs)
		n.add_child(body)
		p["node"] = n
		p["arme"] = []
	sig = ""


func _ziele(p: Dictionary) -> Array:
	var vis := []
	for q in posts:
		if q.zone > 0 and q.id != p.id and besucht(q.id):
			vis.append(q)
	vis.sort_custom(func(a, b): return a.zone > b.zone)
	var out := []
	if p.zone > 0:  # draußen: Camp (nächster Ausgang) + höchster + Nachbarn
		var camp: Dictionary = posts[0]
		for k in main.TRAILS:
			if main._flat(posts[k].pos).distance_to(main._flat(p.pos)) < main._flat(camp.pos).distance_to(main._flat(p.pos)):
				camp = posts[k]
		out.append(camp)
		var tiefer := {}
		var hoeher := {}
		for q in vis:
			if q.zone < p.zone and tiefer.is_empty():
				tiefer = q
			if q.zone > p.zone:
				hoeher = q
		for q in [vis[0] if not vis.is_empty() else {}, hoeher, tiefer]:
			if not q.is_empty() and not out.has(q):
				out.append(q)
	else:  # Camp-Ausgang: höchster, niedrigster und zwei dazwischen
		if vis.size() <= 4:
			out = vis
		else:
			for i in 4:
				out.append(vis[int(round(i * (vis.size() - 1) / 3.0))])
	return out.slice(0, 4)


func _arme() -> void:
	for p in posts:
		var n: Node3D = p.node
		for c in n.get_children():
			if c.has_meta("arm"):
				c.queue_free()
		p.arme = []
		var ziele := _ziele(p)
		for i in ziele.size():
			var q: Dictionary = ziele[i]
			var dir: Vector3 = main._flat(q.pos - p.pos).normalized()
			var arm: MeshInstance3D = d.teil("WegArm", n, Vector3(0, ARM_H[i], 0), atan2(-dir.z, dir.x))
			arm.set_meta("arm", true)
			for s in [1.0, -1.0]:
				var l: Label3D = d.schild(q.name.split("\n")[0] if q.zone == 0 else q.name, arm, Vector3(0.78, 0.0, 0.045 * s), 13, Color(0.28, 0.15, 0.05), 0.0 if s > 0 else PI)
				l.line_spacing = -4.0
			p.arme.append({"ziel": q, "dir": dir, "h": ARM_H[i]})


func _process(delta: float) -> void:
	if not main.in_game:
		return
	if main.unlocked_zone != gebaut_bis:
		zeigen()
	var s := str(main.prog.get("ww", {}))
	if s != sig:
		sig = s
		_arme()
	if multiplayer.multiplayer_peer and multiplayer.is_server():
		_pfad_host(delta)
	_gondeln(delta)
	if main.local_player == null or not is_instance_valid(main.local_player):
		return
	if not fahrt.is_empty() and main.ride_kind != "ww":
		_landen()
	tick -= delta
	if tick > 0.0:
		return
	tick = 0.3
	_pfad_zeigen()
	var lp: Vector3 = main.local_player.global_position
	for p in posts:
		if main._flat(lp).distance_to(main._flat(p.pos)) < 7.0:
			if not besucht(p.id):
				req_besucht.rpc_id(1, p.id)
			if d.schaut(p.pos + Vector3(0, 2.2, 0), 6.0, 0.6):
				_karte(p)


func _karte(p: Dictionary) -> void:
	var t := "[b]Wegweiser %s[/b]\n" % p.name.replace("\n", " · ")
	if p.arme.is_empty():
		t += "Noch keine Ziele. Lauf zu einem Außenposten."
	else:
		t += "Arm anschauen, [E]: die Seilbahn bringt dich hin."
	main.stationen.fremd = [p.pos + Vector3(0, 3.8, 0), main.icon_tex("st_portal"), t]


@rpc("any_peer", "call_local", "reliable")
func req_besucht(id: String) -> void:
	if not multiplayer.is_server():
		return
	entdecken(main._sender(), id)


func entdecken(s: int, id: String) -> bool:
	var p = main._player(s)
	var post := {}
	for q in posts:
		if q.id == id:
			post = q
	if post.is_empty() or besucht(id) or p == null or main._flat(p.global_position).distance_to(main._flat(post.pos)) > 9.0:
		return false
	var w: Dictionary = main.prog.get("ww", {})
	w[id] = 1
	main.prog["ww"] = w
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat einen Wegweiser entdeckt: %s. Die Seilbahn fährt jetzt dorthin." % [main._pname(s), post.name.replace("\n", " · ")])
	return true


# ---------------------------------------------------------------- [E] und Seilbahn

func target(pos: Vector3) -> Array:
	if not fahrt.is_empty():
		return []
	for i in posts.size():
		var p: Dictionary = posts[i]
		if main._flat(pos).distance_to(main._flat(p.pos)) > 3.6:
			continue
		var best := -1
		var best_dot := 0.9
		var lp = main.local_player
		if lp == null or lp.cam == null or main.overlay_kind != "":
			return []
		for a in p.arme.size():
			var arm: Dictionary = p.arme[a]
			var pt: Vector3 = p.pos + Vector3(0, arm.h, 0) + arm.dir * 0.8
			var dt: float = main.interact.blick(pt, self)
			if dt > best_dot:
				best_dot = dt
				best = a
		if best >= 0:
			return ["c3", self, "fahrt", i, best]
		if d.schaut(p.pos + Vector3(0, 2.0, 0), 3.6, 0.8):
			return ["c3", self, "leer", i]
	return []


func prompt(t: Array) -> String:
	if t[2] == "leer":
		return "Wegweiser: noch keine Ziele entdeckt" if posts[t[3]].arme.is_empty() else "Schau auf einen Arm des Wegweisers"
	var q: Dictionary = posts[t[3]].arme[t[4]].ziel
	return "[E] Seilbahn nach %s" % q.name.replace("\n", " · ")


func use(t: Array) -> void:
	if t[2] == "fahrt":
		losfahren(posts[t[3]], posts[t[3]].arme[t[4]].ziel)


func losfahren(von: Dictionary, nach: Dictionary) -> void:
	var a: Vector3 = von.pos + Vector3(0, RIDE_H - 3.05 + 0.05, 0) + main._flat(nach.pos - von.pos).normalized() * 0.6
	var b: Vector3 = nach.pos + main._flat(von.pos - nach.pos).normalized() * 0.6
	var dist := a.distance_to(b)
	var dur := clampf(dist / 90.0, 3.0, 7.0)
	var sag := -clampf(dist * 0.12, 12.0, 70.0)  # negativ: Bogen nach oben, über die Baumkronen
	fahrt = {"b": b, "dir": main._flat(b - a).normalized()}
	main._ride_start("ww", a, b, dur, sag)
	main.play_sfx("creak", null, -4.0, 1.3)
	fahrt_fx.rpc(main._my_id(), a, b, dur, sag)


func _landen() -> void:
	var lp = main.local_player
	lp.global_position = fahrt.b + fahrt.dir * 1.2 + Vector3(0, 0.1, 0)
	lp.velocity = Vector3.ZERO
	main.chips(lp.global_position + Vector3(0, 0.5, 0), Color(0.85, 0.7, 0.45), 14)
	main.play_sfx("klack", null, -4.0, 0.8)
	fahrt = {}


## alle sehen die Gondel am Seil (rein optisch, jeder Spieler rechnet selbst)
@rpc("any_peer", "call_local", "unreliable")
func fahrt_fx(_peer: int, a: Vector3, b: Vector3, dur: float, sag: float) -> void:
	if d.headless():
		return
	var n := Node3D.new()
	main.add_child(n)
	var g: MeshInstance3D = d.teil("Gondel", n)
	g.visibility_range_end = 0.0
	var r: MeshInstance3D = d.teil("GondelRolle", n, Vector3(0, 3.05, 0))
	r.visibility_range_end = 0.0
	var seil := Node3D.new()
	main.add_child(seil)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 1.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.25, 0.2)
	var seg := 24
	for i in seg:
		var p0 := _bogen(a, b, sag, float(i) / seg) + Vector3(0, RIDE_H, 0)
		var p1 := _bogen(a, b, sag, float(i + 1) / seg) + Vector3(0, RIDE_H, 0)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = mat
		seil.add_child(mi)
		mi.global_transform = Transform3D(Basis.looking_at(p1 - p0, Vector3.UP).scaled(Vector3(1, 1, p0.distance_to(p1))), (p0 + p1) * 0.5)
	gondeln.append({"node": n, "seil": seil, "a": a, "b": b, "sag": sag, "dur": dur, "t": 0.0})


func _bogen(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3:
	return a.lerp(b, t) - Vector3(0, sag * sin(PI * t), 0)


func _gondeln(delta: float) -> void:
	for g in gondeln.duplicate():
		g.t += delta / g.dur
		var k: float = clampf(g.t, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)  # wie player.gd
		var n: Node3D = g.node
		n.global_position = _bogen(g.a, g.b, g.sag, k) - Vector3(0, 0.05, 0)
		n.rotation.y = atan2(-(g.b - g.a).x, -(g.b - g.a).z)
		n.rotation.z = sin(g.t * 20.0) * 0.04
		if g.t >= 1.4:
			n.queue_free()
			g.seil.queue_free()
			gondeln.erase(g)


# ---------------------------------------------------------------- Ausgetretene Wege

func _pfad_host(delta: float) -> void:
	pfad_t -= delta
	if pfad_t <= 0.0:
		pfad_t = PFAD_T
		for pl in main.players_node.get_children() if main.players_node else []:
			pfad_schritt(pl.global_position)
	pfad_sync -= delta
	if pfad_dirty and pfad_sync <= 0.0:
		pfad_sync = 30.0
		pfad_dirty = false
		main.sync_prog.rpc(main.prog)


## Host: ein Spieler stand hier (alle 2 s). Nur draußen, nicht in der Luft.
func pfad_schritt(p: Vector3) -> void:
	if p.z < PFAD_BIS_Z or main._eucl_c(p) < main.ZR[0] + 2.0 or p.y > 1.5 or p.y < -1.0 or main.zone_at(p) <= 0:
		return
	var pf: Dictionary = main.prog.get("trampel", {})
	var k := "%d,%d" % [floori(p.x / PFAD_ZELLE), floori(p.z / PFAD_ZELLE)]
	pf[k] = mini(PFAD_N_MAX, int(pf.get(k, 0)) + 1)
	if pf.size() > PFAD_MAX:  # zu viele Felder: das schwächste wächst wieder zu
		var weg := ""
		var wn := 1 << 30
		for q in pf:
			if int(pf[q]) < wn and q != k:
				wn = int(pf[q])
				weg = q
		pf.erase(weg)
	main.prog["trampel"] = pf
	pfad_dirty = true


func _pfad_zeigen() -> void:
	if d.headless():
		return
	var pf: Dictionary = main.prog.get("trampel", {})
	var h := hash(pf)
	if h == pfad_sig:
		return
	pfad_sig = h
	if pfad_mm == null:
		pfad_mm = MultiMeshInstance3D.new()
		pfad_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var cm := CylinderMesh.new()
		cm.radial_segments = 6
		cm.rings = 0
		cm.height = 0.01
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		mm.mesh = cm
		pfad_mm.multimesh = mm
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(1, 1, 1)
		m.roughness = 1.0
		main.pixelize_mat(m, 0.5, true)
		pfad_mm.material_override = m
		main.add_child(pfad_mm)
	var mm2: MultiMesh = pfad_mm.multimesh
	var liste := []
	for k in pf:
		var zk: PackedStringArray = str(k).replace("(", "").replace(")", "").split(",")
		if int(pf[k]) >= PFAD_SICHTBAR and zk.size() >= 2 and int(zk[1]) * PFAD_ZELLE > PFAD_BIS_Z:
			liste.append(k)
	mm2.instance_count = liste.size()
	for i in liste.size():
		var xz: PackedStringArray = str(liste[i]).replace("(", "").replace(")", "").split(",")
		var n := int(pf[liste[i]])
		var hh := absi(hash(liste[i]))
		var c := Vector3((int(xz[0]) + 0.5) * PFAD_ZELLE, 0.014 + (hh % 5) * 0.001, (int(xz[1]) + 0.5) * PFAD_ZELLE)
		var gr := lerpf(1.6, 3.2, clampf(float(n) / PFAD_N_MAX, 0.0, 1.0))
		mm2.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(hh % 628) / 100.0).scaled(Vector3(gr * 1.2, 1, gr)), c))
		mm2.set_instance_color(i, Color(0.46, 0.34, 0.2).lerp(Color(0.36, 0.26, 0.15), clampf(float(n) / PFAD_N_MAX, 0.0, 1.0)))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("ww")
	var alt_pf = main.prog.get("trampel")
	var uz: int = main.unlocked_zone
	main.unlocked_zone = maxi(uz, 5)
	zeigen()
	main.prog.erase("ww")
	if posts.size() != main.TRAILS + main.unlocked_zone - d.posten.AB_ZONE + 1:
		f.append("ww anzahl %d" % posts.size())
	var p = main._player(1)
	if p:
		var pos0: Vector3 = p.global_position
		var q: Dictionary = posts[main.TRAILS]
		p.global_position = q.pos
		if not entdecken(1, q.id) or not besucht(q.id) or entdecken(1, q.id):
			f.append("ww entdecken")
		p.global_position = main.CENTER
		if entdecken(1, posts[main.TRAILS + 1].id):
			f.append("ww zu weit weg")
		p.global_position = pos0
		_arme()
		if posts[0].arme.size() != 1 or posts[main.TRAILS].arme.size() != 1 or posts[main.TRAILS].arme[0].ziel.zone != 0:
			f.append("ww arme %d %d" % [posts[0].arme.size(), posts[main.TRAILS].arme.size()])
	main.prog.erase("trampel")
	var w: Vector3 = d.posten.spot(4).pos
	for i in 5:
		pfad_schritt(w)
	pfad_schritt(main.CENTER)
	if int(main.prog.trampel.values()[0]) != 5 or main.prog.trampel.size() != 1:
		f.append("ww pfad %s" % [main.prog.trampel])
	for i in PFAD_MAX + 5:
		pfad_schritt(Vector3(i * 6.0 + 300.0, 0, 900.0))
	if main.prog.trampel.size() > PFAD_MAX:
		f.append("ww pfad max %d" % main.prog.trampel.size())
	for x in [["ww", alt], ["trampel", alt_pf]]:
		if x[1] == null:
			main.prog.erase(x[0])
		else:
			main.prog[x[0]] = x[1]
	main.unlocked_zone = uz
	zeigen()
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["wegweiser", func():
		ma.unlocked_zone = maxi(ma.unlocked_zone, 6)
		zeigen()
		ma.prog["ww"] = {"p4": 1, "p5": 1, "p6": 1}
		var q: Dictionary = posts[main.TRAILS + 2]
		ma.build_all_near(q.pos)
		ma._pose(q.pos + Vector3(3.0, 0.5, 3.0), q.pos + Vector3(0, 2.2, 0), 0.0)])
	ma.shot_posen.append(["wegweiser_camp", func():
		var q: Dictionary = posts[0]
		ma._pose(q.pos + main._flat(q.pos - main.CENTER).normalized() * 4.0 + Vector3(0, 0.5, 0), q.pos + Vector3(0, 2.2, 0), 0.0)])
	ma.shot_posen.append(["seilbahn", func():
		var q: Dictionary = posts[main.TRAILS + 1]
		ma._pose(q.pos + Vector3(2.0, 0.5, 2.0), q.pos + Vector3(0, 2.2, 0), 0.0)
		losfahren(q, posts[main.TRAILS + 3])
		await get_tree().create_timer(1.6).timeout])
	ma.shot_posen.append(["pfade", func():
		var pf := {}
		var w: Vector3 = d.posten.spot(4).pos
		for i in 40:
			var p: Vector3 = w.lerp(main.CENTER, i / 40.0)
			pf["%d,%d" % [floori(p.x / PFAD_ZELLE), floori(p.z / PFAD_ZELLE)]] = 10 + i % 20
		ma.prog["trampel"] = pf
		var mid: Vector3 = w.lerp(main.CENTER, 0.6)
		ma._pose(mid + Vector3(0, 9.0, 0) + main._flat(w - main.CENTER).normalized() * -10.0, mid, -0.6)])
