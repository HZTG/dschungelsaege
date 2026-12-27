extends Node
## NUR PROBE: Figur von der Seite in jeder Sitz-Lage
var m
var c: Camera3D
var lp
func an(p: Node3D, von := Vector3(2.9, 1.1, -0.9), auf := Vector3(0, 0.75, -0.1)) -> void:
	if c == null:
		c = Camera3D.new()
		c.fov = 50.0
	if c.get_parent():
		c.get_parent().remove_child(c)
	p.model.add_child(c)
	c.position = von
	c.look_at_from_position(p.model.global_transform * von, p.model.global_transform * auf)
	c.make_current()
func auf(nm := "") -> void:
	if not "laster" in nm:
		m.laster.besetzt(0, 0)
	if not "bahn" in nm and not m.draussen.bahn.plaetze.is_empty():
		m.draussen.bahn.besetzt({})
	lp.riding = false
	lp.idle_kind = ""
	lp.ride_t = -1.0
	m.open_overlay("")
	m.ui_root.visible = false
	m.day_time = 0.45
	if lp.first_person:
		lp.toggle_view()
func b(nm: String, f: Callable, von := Vector3(2.9, 1.1, -0.9)) -> void:
	m.shot_posen.append(["b_" + nm, func():
		await auf(nm)
		var p = await f.call()
		if not p is Node3D:
			p = lp
		await get_tree().create_timer(1.5).timeout
		an(p, von)
		await get_tree().create_timer(0.7).timeout
		m.ui_root.visible = false
		c.make_current()
		if p == lp and lp.first_person:
			lp.toggle_view()
			c.make_current()
		print("BEIN ", nm, " l ", p.leg_l.rotation.x, " arm ", p.arm_l.rotation.x, " idle ", p.idle_kind, " modell_y ", p.model.position.y, " fuss ", p.global_position, " sitz ", m.funktionen.team.sitz(-1))])
func posen(main_) -> void:
	m = main_
	lp = m.local_player
	var fk = m.funktionen
	var sp = m.draussen.spaet
	m.unlocked_zone = 25
	m._spawn_player(2)
	m._spawn_player(3)
	for a in lp.REITTIERE:
		b(a, func():
			lp.idle_next = 99.0
			m.prog.kapi = 1
			lp.position = m.CENTER + Vector3(0, 1, 16)
			lp.reittier = a
			lp.riding = true, Vector3(3.6, 1.0, -0.9))
	b("laster", func():
		m.unlocked_zone = 25
		lp.reittier = "kapi"
		m.laster.hinten = [3]
		m.laster.besetzt(m._my_id(), 2, [3])
		m.laster.hinten = [3])
	b("laster_hinten", func():
		return m._player(3), Vector3(1.5, 1.2, -2.6))
	b("laster_vorn", func(): pass, Vector3(0.9, 1.5, -2.6))
	b("laster_fahrt", func():
		m.laster.speed = 6.0
		m.laster.hinten = [3]
		lp.last_pos = lp.position - Vector3(9, 0, 0))
	for k in [0, 1, 3]:
		b("bahn%d" % k, func():
			m.laster.besetzt(0, 0)
			m.draussen.bahn.daten().merge({"teil": m.draussen.bahn.T.stuecke.size(), "holz": 0}, true)
			m.draussen.bahn._abgleich()
			m.draussen.bahn.s = 250.0
			m.draussen.bahn.besetzt({k: 1})
			m.build_all_near(m.draussen.bahn.zug.wagen_xf(0).origin)
			await get_tree().create_timer(1.5).timeout, Vector3(1.4, 1.9, -1.9))
	b("stuhl_haus", func():
		m.draussen.bahn.besetzt({})
		m.prog["haus"] = {"Lina": fk.einrichten.probe()}
		await get_tree().create_timer(1.5).timeout
		print("MOEBEL ", m.haus.grund[0].moebel.keys())
		_haus("sofa"), Vector3(0.8, 0.8, -1.9))
	for mo in ["bank", "stuhl", "schaukelstuhl", "pferd", "hocker"]:
		b("haus_" + mo, func(): _haus(mo), Vector3(0.8, 0.8, -1.9))
	b("lagerfeuer", func():
		fk.hausbesuch.aufstehen()
		fk.hausbesuch.sitzt = {}
		lp.position = m.CENTER + Vector3(0, 0.5, 5)
		lp.idle_kind = "sitzen"
		lp.idle_t = 20.0
		lp.idle_next = 99.0)
	for art in ["bank", "schaukel", "unterstand"]:
		b("br_" + art, func(): await _brett(art))
	b("wippe_team", func():
		var p = m._player(2)
		fk.team.wippe = [2, 3]
		return p, Vector3(-2.9, 1.3, -0.9))
	b("barbier", func():
		fk.team.wippe = [0, 0]
		fk.team.stuhl = 2
		m._player(2).global_position = fk.team.welt(fk.team.STUHL + Vector3(0, 0.05, 0.05))
		return m._player(2), Vector3(-2.9, 1.1, -0.9))
	for n in ["karussell", "schaukelstuhl", "elefant", "wippe", "klausi"]:
		b("spass_" + n, func(): return await _spass(fk.get(n)))
	for q in [["rutsche", "spaet_rutsche"], ["banane2", "spaet_banane"], ["wal", "spaet_wal"], ["kaefer", "spaet_kaefer"]]:
		b(q[0], func(): return await _spaet_n(q[1]), Vector3(1.6, 2.3, -2.2))
	b("schlitten", func():
		var r = fk.rodeln
		await r.insel.ort._pose(Vector3(8.5, 0.4, -20), Vector3(0, 0, -72), 0.16)
		r.leute = [1]
		r.stand("start", [1], []))
	b("floss", func():
		m.draussen.spaet.fahrt_z = 0
		fk.rodeln.stand("", [], [])
		m._ride_start("floss", m.SEA_A, m.DOCK_END + Vector3(0, -0.05, 3.5), 6.0, 0.0))
	b("lore", func(): m._ride_start("lore", lp.position, lp.position, 12.0, 0.0))
func _haus(mo: String) -> void:
	var h = m.funktionen.hausbesuch
	h.mein = []
	h.use(["setzen", 0, mo])
	var o = h.sitz_ort([0, mo, 0])
	if o != null:
		lp.global_position = o.origin
		lp.yaw = o.basis.get_euler().y
	else:
		print("BEIN kein Platz ", mo)
func _brett(art: String) -> void:
	var b_ = m.funktionen.bretter
	print("BRETT ", b_)
	if b_ == null:
		return
	b_._daten().p["BauGasse"] = [art, b_.brauch(art), "x"]
	b_._auffrischen()
	await get_tree().create_timer(0.5).timeout
	lp.global_position = b_._sitz("BauGasse")
	lp.yaw = b_.plaetze["BauGasse"].n.global_rotation.y
	b_.sitzt[1] = "BauGasse"
func _spass(n) -> Node3D:
	var ding = n
	if ding.node == null:
		ding.errichten(false)
	m.unlocked_zone = 25
	m._pose(ding.welt(Vector3(0, 0.5, -8)), ding.welt(Vector3(0, 1, 0)), 0.0)
	ding.gaeste = {2: 0, 3: 1}
	return m._player(2)
func _spaet_n(datei: String) -> Node3D:
	var sp = m.draussen.spaet
	for z in sp.dinge:
		if sp.dinge[z].get_script().resource_path.contains(datei):
			return await _spaet(z)
	print("BEIN fehlt ", datei)
	return null
func _spaet(z: int) -> Node3D:
	var sp = m.draussen.spaet
	var n = sp.dinge.get(z)
	if n == null:
		return null
	await sp._bild(z, ["", 0.45, Vector3(0, 0.5, 9), Vector3(0, 2, 0), 0.0])
	m.ui_root.visible = false
	var p = m._player(2)
	if n.get("boote") != null:
		n.boote[2] = {"n": null, "t": 0.15}
	elif n.get("gaeste") != null:
		n.gaeste[2] = 0
	elif n.get("sitze") != null:
		if datei_wal(n):
			n._stell("wartet", 3.0)
		else:
			n._stell(3)
			n.halt = true
			n.zust = "rennt"
			n.duck = 1.0
			n.m_ = 100.0
		n.sitze[2] = 1
	return p
func datei_wal(n) -> bool:
	return n.get_script().resource_path.contains("wal")
