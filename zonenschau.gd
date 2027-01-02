extends RefCounted
## Update 224: Rundgang durch alle Zonen. --shot --zonenschau=weg1-5 (auf jedem Pfad stehen und geradeaus schauen) oder =ort1-5 (jeder
## feste Platz von außen, dazu die Prüfung aus campcheck.gd: steckt etwas ineinander oder in Bäumen, schwebt oder versinkt etwas?).


static func posen(m: Node, teil: String) -> void:
	m.cfg.filme = false
	m.fundplan.frei = true
	m.unlocked_zone = m.MAX_ZONE
	if m.draussen.neu:
		m.draussen.neu.daten()["t"] = 99999.0
	if teil == "meinung":
		_meinung(m)
		return
	if teil == "platz":  # findet jeder wilde Ort in einer neuen Welt noch einen Platz?
		m.shot_posen.append(["platz", func():
			await m.get_tree().create_timer(30.0).timeout
			for f in m.funktionen.module:
				if int(f.get("wild") if f.get("wild") != null else 0) > 0:
					print("PLATZ %s Zone %d %s" % [str(f.get_script().resource_path).get_file(), f.wild, "da" if f.ort_da() or not f.suche(f.wild, f.radius).is_empty() else "FEHLT"])])
		return
	if teil == "fall":  # Wasserfall und Riesen-Tafeln: die Ecken werden je Welt neu gemischt
		var e: Node = m.draussen.ecken
		for i in e.dinge.size():
			if e.dinge[i].art == "wasserfall":
				m.shot_posen.append(["fall%d" % i, _ort.bind(m, ["fall", e.plaetze()[i].p, e.R])])
		for z in m.draussen.wald.riesen.LEUTE:
			if z in [8, 12]:
				m.shot_posen.append(["tafel%d" % z, func(): await _ort(m, ["tafel", m.draussen.wald.riesen.ort(z), 5.0])])
		return
	if teil == "insel":  # mit den Augen des Spielers auf jeder Insel
		m.prog["inseln"] = true
		for k in m.INSELN.size():
			for j in 3:
				m.shot_posen.append(["insel%d_%d" % [k, j], func():
					_ruhig(m)
					var c: Vector3 = m.INSELN[k].pos
					var a := Vector3.FORWARD.rotated(Vector3.UP, TAU * j / 3.0 + 0.5)
					var p: Vector3 = m._flat(c) + a * float(m.INSELN[k].r) * 0.75
					m._pose(p + Vector3(0, 0.5, 0), m._flat(c) + a.rotated(Vector3.UP, 1.2) * 8.0, -0.12)
					await m.get_tree().create_timer(4.0).timeout])
		return
	if teil.begins_with("kampf"):
		_kampf(m, teil)
		return
	var g := teil.substr(3).split("-")
	for z in range(int(g[0]), int(g[-1]) + 1):
		if teil.begins_with("weg"):
			_wege(m, z)
		else:
			for o in _orte(m, z):
				m.shot_posen.append(["%02d_%s" % [z, o[0]], _ort.bind(m, o)])
	if teil.begins_with("ort") and int(g[-1]) == m.MAX_ZONE:
		m.shot_posen.append(["mega", _ort.bind(m, ["mega", m.mega_pos(), 45.0])])
		var e: Vector3 = m.waechter.EXP_POS
		for k in 4:
			m.shot_posen.append(["tal%d" % k, func():
				_ruhig(m)
				m.local_player.cam.make_current()
				m._pose(e + Vector3(0, 0.3, 24).rotated(Vector3.UP, k * PI / 2.0), e, -0.02)
				await m.get_tree().create_timer(6.0).timeout])


## Wächter, Bosse und besondere Bäume, so wie man sie beim Hacken sieht (mit Anzeigen, ohne --nohud): kampf1 Wächter, kampf2 Bosse, kampf3 der Rest
static func _kampf(m: Node, teil: String) -> void:
	var tr_: Node = m.waechter.trick
	var nah := func(s: Dictionary, weit: float, seit := 0.0):
		var innen: Vector3 = (m._flat(m.CENTER) - m._flat(s.pos)).normalized()
		m._pose(s.pos + innen.rotated(Vector3.UP, seit) * (float(s.r) + weit) + Vector3(0, 0.2, 0), s.pos, 0.1)
	var warte := func(sek: float): await m.get_tree().create_timer(sek).timeout
	if teil == "kampf1":
		for a in tr_.ARTEN:
			m.shot_posen.append(["w_%s_weit" % a, func():
				_ruhig(m)
				tr_._pose_art(a, 16.0)
				await warte.call(4.0)])
			m.shot_posen.append(["w_%s_nah" % a, func():
				nah.call(m.specials[m.waechter._waechter_id()], 2.6)
				await warte.call(0.5)])
			m.shot_posen.append(["w_%s_neck" % a, func():  # was er zwischen den Tricks macht
				var id: int = m.waechter._waechter_id()
				tr_.aus(false)
				nah.call(m.specials[id], 5.0)
				var art: String = tr_.ARTEN[a].neck[-1]
				var s: Dictionary = m.specials[id]
				await warte.call(1.0)
				m.waechter.angriff(id, art, [s.pos + Vector3(4, 0, 9), s.pos + Vector3(-4, 0, 10), s.pos + Vector3(0, 0, 8)])
				await warte.call(0.0 if art == "welle" else 0.4)])
		m.shot_posen.append(["w_verdutzt", func():
			nah.call(m.specials[m.waechter._waechter_id()], 9.0)
			tr_.aus(true)
			tr_.verdutzt = 60.0])
	var boss := func(typ: String, b: int, z: int) -> int:
		for k in m.specials.keys():
			m.specials[k].node.queue_free()
			m.specials.erase(k)
		m.unlocked_zone = z
		var id: int = m._spawn_random_special(typ, m._polar(z, -PI / 2, 0.55) + Vector3(8, 0, 0))
		if typ == "boss":
			var p: Vector3 = m.specials[id].pos
			m.specials[id].node.queue_free()
			m.specials.erase(id)
			m.spawn_special(id, typ, b, p, 1000.0, 1000.0)
		return id
	if teil == "kampf2":
		for b in m.BOSSES.size():
			for w in [["weit", 15.0], ["nah", 2.5]]:
				m.shot_posen.append(["b%d_%s" % [b, w[0]], func():
					_ruhig(m)
					var id: int = boss.call("boss", b, 4 + 4 * b) if w[0] == "weit" else m.specials.keys()[0]
					nah.call(m.specials[id], w[1])
					await warte.call(4.0 if w[0] == "weit" else 0.5)
					m.set_special_hp(id, 600.0)])
			if b in [0, 3]:
				m.shot_posen.append(["b%d_faellt" % b, func():
					var s: Dictionary = m.specials[m.specials.keys()[0]]
					nah.call(s, 7.0)
					m._damage_special(1, m.specials.keys()[0], 1e12)
					await warte.call(1.4)])
				m.shot_posen.append(["b%d_liegt" % b, warte.bind(2.5)])
	if teil == "kampf3":
		for e in [["gold", 3], ["juwel", 6], ["ent", 8]]:
			for w in [["weit", 14.0], ["nah", 1.8]]:
				m.shot_posen.append(["%s_%s" % [e[0], w[0]], func():
					_ruhig(m)
					var id: int = boss.call(e[0], 0, e[1]) if w[0] == "weit" else m.specials.keys()[0]
					nah.call(m.specials[id], w[1])
					await warte.call(4.0 if w[0] == "weit" else 0.1)])
		m.shot_posen.append(["ent_stampft", func():
			var id: int = m.specials.keys()[0]
			nah.call(m.specials[id], 5.0)
			m.ent_stomp(id)])
		for w in [["weit", 18.0], ["nah", 2.4], ["welle", 6.0]]:
			m.shot_posen.append(["riese_" + w[0], func():
				_ruhig(m)
				m.waechter.exp_ende = m.waechter._now() + 900.0
				var id: int = boss.call("gold", 0, 25) if w[0] == "weit" else 0
				if w[0] == "weit":
					m.specials[id].node.queue_free()
					m.specials.erase(id)
					m.waechter.stufe = 5
					m.waechter._stufe_spawn()
				var rid: int = m.waechter._riese_id()
				var s: Dictionary = m.specials[rid]
				m._pose(s.pos + Vector3(0.5, 0.3, float(s.r) + w[1]), s.pos, 0.1)
				if w[0] == "weit":
					await warte.call(5.0)
				elif w[0] == "welle":
					m.waechter.angriff(rid, "welle", [])])
		for z in [5, 12]:
			for k in ["flext", "weicht", "faengt", "gaehnt", "faellt", "liegt"]:
				m.shot_posen.append(["stur%d_%s" % [z, k], func():
					_ruhig(m)
					var st: Node = m.stur
					if k == "flext":
						m.unlocked_zone = 25
						var ziel: Vector3 = m._polar(z, -PI / 2, 0.55)
						var best := -1
						for i in m.t_pos.size():
							if m.t_zone[i] == z and m.t_size[i] == 2 and m.t_state[i] == 0 and (best < 0 or m.tree_pos(i).distance_to(ziel) < m.tree_pos(best).distance_to(ziel)):
								best = i
						var tp: Vector3 = m.draussen.wald.riesen.ort(z) if z == 12 else m.tree_pos(best)
						if z == 12:
							best = m.draussen.wald.riesen.baum[z]
						var d: Vector3 = (m._flat(m.zonen._weg_punkt(0, m._eucl_c(tp))) - tp).normalized() if z != 12 else m.draussen.wald.riesen._zum_weg(tp)
						m._pose(tp + d * (m.tree_r(best) + 2.2) + Vector3(0, 0.3, 0), tp, 0.15)
						await warte.call(5.0)
						st.wecken(best, 1)
						await warte.call(0.3)
					elif k == "faellt":
						m.fell_tree(st.baum, m.local_player.global_basis.z * -1.0)
						await warte.call(1.5)
					elif k == "liegt":
						await warte.call(3.0)
					else:
						st.stur_streich(k, 1)
						await warte.call(0.0)])


static func _ruhig(m: Node) -> void:
	m.day_time = 0.45
	m.world_event = ""
	m.draussen.klima.force = "trocken"


static func _wege(m: Node, z: int) -> void:
	for k in m.TRAILS:
		var r: float = m.ZR[0]
		var q := lerpf(m.ZR[z - 1], m.ZR[z], 0.35 if k % 2 == 0 else 0.75)
		while r < m.ZR[25] * 1.3 and m._dist_c(m.zonen._weg_punkt(k, r)) < q:
			r += 1.0
		var a: Vector3 = m.zonen._weg_punkt(k, r)
		m.shot_posen.append(["%02d_w%d" % [z, k], func():
			_ruhig(m)
			m._pose(a + Vector3(0, 0.2, 0), m.zonen._weg_punkt(k, r + 15.0), -0.05)
			m.zonen.sofort(a)
			await m.get_tree().create_timer(4.0).timeout])


static func _orte(m: Node, z: int) -> Array:
	var d: Node = m.draussen
	var l := [["leute", m.funktionen.zonenleute.ort(z).p, 3.0], ["lichtung", m.lichtung_pos(z), 11.0]]
	if z >= d.posten.AB_ZONE:
		l.append(["posten", d.posten.spot(z).pos, d.posten.FREI_R])
	if z >= 2:
		l.append(["tor", d.wald.tor.ort(z, z % m.TRAILS).origin, 6.0])
	var b: Array = m.zonen.ort_von(m.zonen.GESICHT.get(z, "blick"), z)
	if not b.is_empty():
		l.append(["gesicht", b[0], 6.0])
	for i in d.spaet.DINGE:
		if d.spaet.zn(i) == z:
			l.append([d.spaet.DINGE[i][0] + str(i), d.spaet.ort(i).p, float(d.spaet.DINGE[i][2])])
	var w: Dictionary = d.spaet.wald_orte()
	for k in w:
		if int(d.spaet.WALDWUNSCH[k][0]) == z:
			l.append([k, w[k].p, float(d.spaet.WALDWUNSCH[k][1])])
	for i in range((z - 1) * d.ecken.JE_ZONE, z * d.ecken.JE_ZONE):
		l.append(["ecke%d" % i, d.ecken.plaetze()[i].p, d.ecken.R])
	for i in d.verborgen.GANG:
		if int(d.verborgen.ORTE[i][2]) == z:
			l.append(["verb_%s%d" % [d.verborgen.ORTE[i][0], i], d.verborgen.ort(i).p, float(d.verborgen.ORTE[i][3])])
	for f in m.funktionen.module:
		if int(f.get("wild") if f.get("wild") != null else 0) == z and f.get("node") is Node3D:
			l.append([str(f.get_script().resource_path).get_file().get_basename(), f, float(f.radius)])
	for t in m.TEMPLES:
		if m.zone_at(t) == z:
			l.append(["tempel", t, 8.0])
	return l


static func _ort(m: Node, o: Array) -> void:
	_ruhig(m)
	if o[1] is Node:
		m._pose(m._flat(m.zonen._weg_punkt(0, lerpf(m.ZR[int(o[1].wild) - 1], m.ZR[int(o[1].wild)], 0.5))), Vector3.ZERO, 0.0)
		for k in 120:  # der Host sucht den Platz erst noch
			if o[1].node.visible:
				break
			await m.get_tree().create_timer(0.2).timeout
		if not o[1].node.visible:
			print("SCHAU %s ohne Platz" % o[0])
	var p: Vector3 = m._flat(o[1].node.position if o[1] is Node else o[1])
	var hin: Vector3 = (m._flat(m.CENTER) - p).normalized()
	m._pose(p + hin * (float(o[2]) + 2.0) + Vector3(0, 0.3, 0), p, -0.1)
	m.zonen.sofort(p)
	await m.get_tree().create_timer(6.0).timeout
	for t in await load("res://campcheck.gd").pruef(m, p, float(o[2]) + 6.0):
		if not t.begins_with("STAT"):
			print("SCHAU %s %s" % [o[0], t])
	_hoehe(m, str(o[0]), p, float(o[2]) + 6.0)
	m.funktionen.hutwind.aussen(p + hin * (float(o[2]) + 5.0) + Vector3(0, 3.2, 0), p + Vector3(0, 1.2, 0))
	await m.get_tree().create_timer(1.5).timeout


## Dinge, unter denen Luft ist oder die fast ganz im Boden stecken (Draufsicht-Boxen, der Boden liegt überall bei 0)
static func _hoehe(m: Node, wer: String, p: Vector3, r: float) -> void:
	var l := []
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree() and mi.mesh and not m.players_node.is_ancestor_of(mi):
			var w: AABB = mi.global_transform * mi.get_aabb()
			if w.size.length() < 40.0 and m._flat(w.get_center()).distance_to(p) < r and w.position.y < 30.0:
				l.append([mi, w])
	for a in l:
		var w: AABB = a[1]
		var was := ""
		if w.end.y < 0.03 and w.size.y > 0.3:
			was = "VERSUNKEN"
		elif w.position.y > 0.12 and not l.any(func(b): return b[0] != a[0] and (b[1] as AABB).grow(0.06).intersects(w) and (b[1] as AABB).position.y < w.position.y - 0.03):
			was = "SCHWEBT"
		if was != "":
			print("SCHAU %s %s %s y=%.2f bis %.2f" % [wer, was, m.get_path_to(a[0]), w.position.y, w.end.y])


static func _meinung(m: Node) -> void:
	var c: Vector3 = m._flat(m.CENTER)
	var hin := func(p: Vector3, z: Vector3, ego: bool, zeit: float, wetter: String, warte: float):
		m.world_event = ""
		m.day_time = zeit
		m.draussen.klima.force = wetter
		m._pose(p + Vector3(0, 0.3, 0), z, -0.12)
		if not ego:
			m.local_player.toggle_view()
		m.zonen.sofort(p)
		await m.get_tree().create_timer(warte).timeout
		var kp: Vector3 = m.local_player.cam.global_position
		for id in RenderingServer.instances_cull_aabb(AABB(kp - Vector3.ONE * 1.5, Vector3.ONE * 3.0), m.get_world_3d().scenario):
			var h := instance_from_id(id) as MeshInstance3D
			if h and h.mesh:
				print("NAH %s %s %s" % [m.get_path_to(h), h.mesh.resource_name, h.global_transform * h.get_aabb()])
	for w in [["tag", 0.45, "trocken"], ["nacht", 0.95, "trocken"], ["regen", 0.45, "regen"]]:
		for k in 4:
			var d := Vector3.FORWARD.rotated(Vector3.UP, k * PI / 2.0 + 0.2)
			m.shot_posen.append(["%s_dorf%d" % [w[0], k], hin.bind(c + d * 9.0, c + d * 40.0, k % 2 == 1, w[1], w[2], 4.0)])
		for z in [1, 3, 5, 18]:
			var q: float = lerpf(m.ZR[z - 1], m.ZR[z], 0.5)
			var r: float = m.ZR[0]
			while r < m.ZR[25] * 1.3 and m._dist_c(m.zonen._weg_punkt(0, r)) < q:
				r += 1.0
			for ego in [true, false]:
				m.shot_posen.append(["%s_z%02d_%s" % [w[0], z, "ego" if ego else "hinten"], hin.bind(m.zonen._weg_punkt(0, r), m.zonen._weg_punkt(0, r + 15.0), ego, w[1], w[2], 4.0)])
	for l in m.find_children("*", "MeshInstance3D", true, false):
		if str(l.name) in ["Opa", "_Opa", "_Baeckerin", "_Ausrufer"]:
			m.shot_posen.append(["leute_%s" % str(l.name).to_lower().lstrip("_"), func():
				var p: Vector3 = l.global_position
				var v: Vector3 = -l.global_basis.z.normalized()
				await hin.call(m._flat(p) + v * 1.2, p, false, 0.45, "trocken", 3.0)])
