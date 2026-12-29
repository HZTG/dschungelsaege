extends Node
## Update 132 Holzschilder (Adrian: "man soll richtig verstehen was was ist"), Update 147 aufgeräumt ("Schilderwald"):
## jeder Ort hat genau EINEN Namen. Steht er schon groß am Gebäude, gibt es keinen Wegweiser. Sonst steht davor ein kleiner Pfahl
## mit hellem Brett und einem Streifen in der Farbe des Viertels. Die Viertel stehen an den Toren (campwege.gd), die Buchten der Hallen haben Bretter am Balken (hallen.gd).
## Plätze: lagerplan.gd (SCHILDER). Zieht eine Station um, zieht ihr Schild mit. Alles in zwei MultiMeshes.

const BK := preload("res://baukasten.gd")

var main: Node
const LP := preload("res://lagerplan.gd")
const B := 1.6             # Brett eines Gebäude-Schilds
const BH := 0.4            # seine Höhe
const BY := 1.0            # seine Unterkante
var headless := DisplayServer.get_name() == "headless"
var klein: MultiMeshInstance3D
var wimpel: MultiMeshInstance3D
var texte := {}            # Name -> [Label3D vorn, hinten]
var koerper: StaticBody3D


func bauen() -> void:
	koerper = StaticBody3D.new()
	main.add_child(koerper)
	for k in main.station_nodes:  # der schwebende Name über der Station stand auch schon auf dem Schild
		for l in main.station_nodes[k].get_children():
			if l is Label3D and l.is_in_group("wname") and l.font_size >= 60 and k != "truhe":
				l.set_meta("doppelt", true)
	if not headless:
		klein = _mm("Schilder", _pfahl())
		var w := _dach()
		var wm := StandardMaterial3D.new()
		wm.vertex_color_use_as_albedo = true
		wm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		w.surface_set_material(0, wm)
		wimpel = _mm("Schild-Wimpel", w, true)
	setzen()


## Die Schrift gibt es erst nach dem Aufbau der Oberfläche
func _process(_delta: float) -> void:
	if main.font_bold and klein:
		setzen()
	if main.font_bold or headless:
		set_process(false)


func _mm(nm: String, mesh: Mesh, farbig := false) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.name = nm
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.use_colors = farbig
	mi.multimesh.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not farbig:
		mi.set_meta("camp_mm_licht", true)  # --u109check prüft die Schilder einzeln
	main.add_child(mi)
	return mi


## Update 147 (Adrian: "nicht gequetscht, übersichtlich"): ein Pfahl mit kleinem Brett statt eines Tors auf zwei Pfosten.
## Runde 219: runder Pfahl mit Steinen am Fuß, ein Rahmen aus Latten und oben ein Dächlein in der Farbe des Viertels
func _pfahl() -> ArrayMesh:
	var m := ArrayMesh.new()
	var d := BK.new(5)
	var holz := BK.f("8a5a34")
	var latte := BK.f("5f3c22")
	var mitte := BY + BH * 0.5
	d.rohr([Vector3(0, 0, 0), Vector3(0.015, BY * 0.5, 0), Vector3(0, BY + BH + 0.12, 0)], [0.1, 0.075, 0.07], 6, holz)
	for i in 5:
		var w := TAU * i / 5.0
		d.kugel(Vector3(cos(w) * 0.15, 0.05, sin(w) * 0.15), 0.1 + 0.02 * (i % 2), BK.f("8f9098" if i % 2 else "a39d92"), 5, 3)
	for y in [BY - 0.02, BY + BH + 0.02]:
		d.kiste(Vector3(0, y, 0), Vector3(B + 0.2, 0.07, 0.17), latte)
	for x in [-B * 0.5 - 0.02, B * 0.5 + 0.02]:
		d.kiste(Vector3(x, mitte, 0), Vector3(0.07, BH + 0.16, 0.18), latte)
	for y in [0.84, 0.89]:
		d.rohr([Vector3(0, y, 0), Vector3(0, y + 0.045, 0)], [0.1, 0.1], 6, BK.f("c9b27c"))
	d.kiste(Vector3(0, mitte, 0), Vector3(B, BH, 0.11), holz)
	var hell := BK.new(6)
	hell.kiste(Vector3(0, mitte, 0), Vector3(B, BH, 0.13), Color.WHITE)
	for e in [[d, main.zonen.blick_stoff], [hell, main.schrift.papier()]]:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e[0].mesh().surface_get_arrays(0))
		m.surface_set_material(m.get_surface_count() - 1, e[1])
	return m


## Das Dächlein: zwei Reihen Bretter, die Farbe kommt je Schild dazu
func _dach() -> ArrayMesh:
	var b := BK.new(7)
	for s in [-1.0, 1.0]:
		for i in 6:
			b.kiste(Vector3((i - 2.5) * 0.315, 0.05 - 0.012 * (i % 2), s * 0.115), Vector3(0.3, 0.045, 0.3), Color.WHITE, Vector3(s * 0.55, 0, 0))
	b.kiste(Vector3(0, 0.135, 0), Vector3(B + 0.4, 0.05, 0.08), Color(0.8, 0.8, 0.8))
	return b.mesh()


## Alle Schilder an ihren Platz (auch nach einem Umzug)
func setzen() -> void:
	var xk := []
	var xw := []
	var fw := []
	for k in LP.SCHILDER:
		if main.baustellen and main.baustellen.zu(k):  # Update 149: noch nicht gebaut, dort steht die Bautafel
			for l in texte.get(k, []):
				l.queue_free()
			texte.erase(k)
			continue
		var e: Array = LP.SCHILDER[k]
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[2]))), Vector3(e[0], 0, e[1]))
		if main.station_pos.has(k):  # folgt seiner Station
			var plan := Transform3D(Basis(Vector3.UP, LP.dreh(k)), LP.station(k))
			t = Transform3D(Basis(Vector3.UP, main.station_rot[k]), main._flat(main.station_pos[k])) * plan.affine_inverse() * t
		xk.append(t)
		xw.append(t * Transform3D(Basis(), Vector3(0, BY + BH + 0.1, 0)))
		fw.append(LP.VIERTEL[LP.PLAN[k][6]][1])
		if not headless:
			var zu: int = main.funktionen.noch_zu(k) if main.funktionen else 0  # Bauplatz noch leer: sagen, ab wann
			_text(k, str(LP.PLAN[k][5]) + ("\nab Zone %d" % zu if zu > int(main.unlocked_zone) else "\nkommt bald" if zu > 0 else ""), t, Vector3(0, BY + BH * 0.5, 0), 0.072, B - 0.16, 30.0, 0.18 if zu > 0 else 0.27)
	_kollision(xk)
	if headless:
		return
	for p in [[klein, xk], [wimpel, xw]]:
		var mm: MultiMesh = p[0].multimesh
		mm.instance_count = p[1].size()
		for i in p[1].size():
			mm.set_instance_transform(i, p[1][i])
			if p[0] == wimpel:
				mm.set_instance_color(i, fw[i])
		if p[0] != wimpel:
			p[0].set_meta("xfs", p[1])


## Schrift auf beiden Seiten vom Brett, passt sich der Breite an. hoch = feste Zeilenhöhe in Metern (0 = eine Zeile, so groß wie es passt)
func _text(k: String, s: String, t: Transform3D, pos: Vector3, vor: float, breit: float, weit: float, hoch := 0.0) -> void:
	if main.font_bold == null:
		return
	if texte.has(k) and texte[k][0].text != s:
		for l in texte[k]:
			l.queue_free()
		texte.erase(k)
	if not texte.has(k):
		texte[k] = []
		for seite in 2:
			var l := Label3D.new()
			l.font = main.font_bold
			l.set_meta("schrift_frei", true)
			l.font_size = 64
			l.outline_size = 0
			l.modulate = Color(0.2, 0.1, 0.03)
			l.text = s
			l.line_spacing = -8.0
			var w := 1.0
			for zeile in tr(s).split("\n"):
				w = maxf(w, main.font_bold.get_string_size(zeile, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
			l.pixel_size = minf(breit / w, (hoch if hoch > 0.0 else 0.42) / 64.0)
			l.visibility_range_end = weit
			main.add_child(l)
			texte[k].append(l)
	for seite in 2:  # 0 = vorn (-Z), 1 = Rückseite
		var x := pos
		x.z = -vor if seite == 0 else vor
		(texte[k][seite] as Label3D).global_transform = t * Transform3D(Basis(Vector3.UP, PI if seite == 0 else 0.0), x)


func _kollision(xk: Array) -> void:
	for c in koerper.get_children():
		c.queue_free()
	for t in xk:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(B, 2.5, 0.25)
		cs.shape = bs
		cs.transform = (t as Transform3D) * Transform3D(Basis(), Vector3(0, 1.25, 0))
		koerper.add_child(cs)


## Kontrollbilder (--u132): Camp von oben, jede Straße, jedes Viertel, Tafeln
func posen(sp: Array) -> void:
	var c: Vector3 = main.CENTER
	var flug := Camera3D.new()  # von oben: eigene Kamera, die Figur fiele herunter
	flug.fov = 60.0
	flug.far = 400.0
	main.add_child(flug)
	var luft := func(p: Vector3, z: Vector3) -> void:
		main.local_player.position = Vector3(z.x, 0.5, z.z)
		flug.look_at_from_position(p, z)
		flug.current = true
	sp.append(["oben_mitte", func(): luft.call(c + Vector3(0, 34, 30), c)])
	for w in [45, 135, -135, -45]:
		var d := Vector3(cos(deg_to_rad(w)), 0, sin(deg_to_rad(w)))
		sp.append(["v%d" % w, func(): luft.call(c + d * 20.0 + Vector3(0, 26, 0), c + d * 46.0)])
	sp.append(["boden", func():
		main.local_player.cam.current = true
		main._pose(c + Vector3(0, 0.5, 9), c, 0.0)])
	var geh := func(p: Vector3, z: Vector3) -> void:  # wieder mit den Augen vom Spieler
		main.local_player.cam.current = true
		main._pose(p, z, 0.0)
	for w in [0, 90, 180, -90]:
		var d := Vector3(cos(deg_to_rad(w)), 0, sin(deg_to_rad(w)))
		sp.append(["str%d" % w, func(): geh.call(c + d * 10.0 + Vector3(0, 0.5, 0), c + d * 40.0 + Vector3(0, 1.5, 0))])
		sp.append(["rein%d" % w, func(): geh.call(c + d * 74.0 + Vector3(0, 0.5, 0), c + d * 40.0 + Vector3(0, 1.5, 0))])
	for x in [-45.0, -12.0, 12.0, 45.0]:
		for z in [-LP.GASSE_Z, LP.GASSE_Z]:
			sp.append(["gasse%d_%d" % [x, z], func(): geh.call(c + Vector3(x - 12.0, 0.5, z), c + Vector3(x + 8.0, 1.5, z))])
	for h in LP.HALLEN:
		var e: Array = LP.HALLEN[h]
		var vorn := Basis(Vector3.UP, deg_to_rad(float(e[2])))
		var m := Vector3(e[0], 0, e[1])
		sp.append(["halle-" + h.to_lower(), func(): geh.call(m + vorn * Vector3(0, 0.5, -15), m + Vector3(0, 2.4, 0))])
		sp.append(["bucht-" + h.to_lower(), func(): geh.call(m + vorn * Vector3(4, 0.5, -7), m + vorn * Vector3(3, 2.2, 0))])
	for k in ["Taverne", "schmiede", "Museum", "AffenStand", "auktion"]:
		sp.append(["haus-" + k.to_lower(), func(): geh.call(LP.ort(k) + Basis(Vector3.UP, LP.dreh(k)) * Vector3(0, 0.5, -13), LP.ort(k) + Vector3(0, 2, 0))])
	for w in [0, 90]:  # nachts: leuchten die Laternen, sind die Schilder lesbar?
		var d := Vector3(cos(deg_to_rad(w)), 0, sin(deg_to_rad(w)))
		sp.append(["nacht%d" % w, func():
			main.day_time = 0.95
			geh.call(c + d * 10.0 + Vector3(0, 0.5, 0), c + d * 40.0 + Vector3(0, 1.5, 0))])
