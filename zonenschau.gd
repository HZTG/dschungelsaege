extends RefCounted
## Update 224: Rundgang durch alle Zonen. --shot --zonenschau=weg1-5 (auf jedem Pfad stehen und geradeaus schauen) oder =ort1-5 (jeder
## feste Platz von außen, dazu die Prüfung aus campcheck.gd: steckt etwas ineinander oder in Bäumen, schwebt oder versinkt etwas?).


static func posen(m: Node, teil: String) -> void:
	m.cfg.filme = false
	m.fundplan.frei = true
	m.unlocked_zone = m.MAX_ZONE
	if m.draussen.neu:
		m.draussen.neu.daten()["t"] = 99999.0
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
