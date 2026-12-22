extends Node
## Update 132 Holzschilder (Adrian: "man soll richtig verstehen was was ist"), Update 147 aufgeräumt ("Schilderwald"):
## jeder Ort hat genau EINEN Namen. Steht er schon groß am Gebäude, gibt es keinen Wegweiser. Sonst steht davor ein kleiner Pfahl
## mit hellem Brett und einem Streifen in der Farbe des Viertels. An den Straßen-Kreuzungen acht große Tafeln: Viertel und was dort steht.
## Plätze: lagerplan.gd (SCHILDER, VIERTEL_SCHILDER). Zieht eine Station um, zieht ihr Schild mit. Alles in drei MultiMeshes.

var main: Node
const LP := preload("res://lagerplan.gd")
const B := 1.6             # Brett eines Gebäude-Schilds
const BH := 0.4            # seine Höhe
const BY := 1.0            # seine Unterkante
const TB := 4.6            # Brett einer Viertel-Tafel
## Orte, an denen der Name schon am Ding selbst steht (Liste aus --schriftcheck)
const EIGENER_NAME := []
var headless := DisplayServer.get_name() == "headless"
var klein: MultiMeshInstance3D
var gross: MultiMeshInstance3D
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
		gross = _mm("Viertel-Tafeln", _mesh(TB, 2.7, 1.0, 0.24))
		var w := BoxMesh.new()
		w.size = Vector3(1, 1, 1)
		var wm := StandardMaterial3D.new()
		wm.vertex_color_use_as_albedo = true
		wm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		w.material = wm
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


## Zwei Pfosten, Brett mit Rahmenleisten, kleines Dach. unten = Unterkante vom Brett
func _mesh(breit: float, hoch: float, unten: float, dach: float) -> ArrayMesh:
	var dunkel := SurfaceTool.new()
	var hell := SurfaceTool.new()
	var h := unten + hoch
	for sx in [-1.0, 1.0]:
		_quader(dunkel, Vector3(0.16, h + 0.25, 0.16), Vector3(sx * (breit * 0.5 - 0.12), (h + 0.25) * 0.5, 0.1))
	for y in [unten + 0.03, h - 0.03]:
		_quader(dunkel, Vector3(breit + 0.1, 0.1, 0.12), Vector3(0, y, 0))
	_quader(dunkel, Vector3(breit + 0.3, 0.1, 0.5 + dach), Vector3(0, h + 0.28, 0.05))
	_quader(hell, Vector3(breit, hoch, 0.08), Vector3(0, unten + hoch * 0.5, 0))
	var m := ArrayMesh.new()
	dunkel.set_material(main._mat(Color(0.4, 0.25, 0.13)))
	dunkel.commit(m)
	hell.set_material(main.schrift.papier())  # Update 147: helles Feld, dunkle Schrift
	hell.commit(m)
	return m


## Update 147 (Adrian: "nicht gequetscht, übersichtlich"): ein Pfahl mit kleinem Brett statt eines Tors auf zwei Pfosten
func _pfahl() -> ArrayMesh:
	var dunkel := SurfaceTool.new()
	var hell := SurfaceTool.new()
	_quader(dunkel, Vector3(0.13, BY + BH + 0.1, 0.1), Vector3(0, (BY + BH + 0.1) * 0.5, 0))
	_quader(dunkel, Vector3(B + 0.07, BH + 0.07, 0.11), Vector3(0, BY + BH * 0.5, 0))
	_quader(hell, Vector3(B, BH, 0.13), Vector3(0, BY + BH * 0.5, 0))
	var m := ArrayMesh.new()
	dunkel.set_material(main._mat(Color(0.4, 0.25, 0.13)))
	dunkel.commit(m)
	hell.set_material(main.schrift.papier())
	hell.commit(m)
	return m


func _quader(st: SurfaceTool, groesse: Vector3, pos: Vector3) -> void:
	var b := BoxMesh.new()
	b.size = groesse
	st.append_from(b, 0, Transform3D(Basis(), pos))


## Alle Schilder an ihren Platz (auch nach einem Umzug)
func setzen() -> void:
	var xk := []
	var xw := []
	var fw := []
	for k in LP.SCHILDER:
		if k in EIGENER_NAME:
			continue
		var e: Array = LP.SCHILDER[k]
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[2]))), Vector3(e[0], 0, e[1]))
		if main.station_pos.has(k):  # folgt seiner Station
			var plan := Transform3D(Basis(Vector3.UP, LP.dreh(k)), LP.station(k))
			t = Transform3D(Basis(Vector3.UP, main.station_rot[k]), main._flat(main.station_pos[k])) * plan.affine_inverse() * t
		xk.append(t)
		xw.append(t * Transform3D(Basis.from_scale(Vector3(B + 0.07, 0.09, 0.15)), Vector3(0, BY + BH + 0.045, 0)))
		fw.append(LP.VIERTEL[LP.PLAN[k][6]][1])
		if not headless:
			var zu: int = main.funktionen.noch_zu(k) if main.funktionen else 0  # Bauplatz noch leer: sagen, ab wann
			_text(k, str(LP.PLAN[k][5]) + ("\nab Zone %d" % zu if zu > 0 else ""), t, Vector3(0, BY + BH * 0.5, 0), 0.072, B - 0.16, 30.0, 0.18 if zu > 0 else 0.27)
	var xg := []
	for i in LP.VIERTEL_SCHILDER.size():
		var e: Array = LP.VIERTEL_SCHILDER[i]
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[3]))), Vector3(e[1], 0, e[2]))
		xg.append(t)
		for seite in [-0.045, 0.045]:  # farbiger Balken hinter dem Namen
			xw.append(t * Transform3D(Basis.from_scale(Vector3(TB - 0.2, 0.6, 0.02)), Vector3(0, 3.25, seite)))
			fw.append((LP.VIERTEL[e[0]][1] as Color).lightened(0.25))
		if not headless:
			_text("v%d" % i, LP.VIERTEL[e[0]][0], t, Vector3(0, 3.25, 0), 0.075, TB - 0.5, 70.0)
			var n := _namen(e[0], t.origin)
			var halb := ceili(n.size() / 2.0)
			for sp in 2:
				_text("v%d_%d" % [i, sp], "\n".join(n.slice(sp * halb, (sp + 1) * halb)), t, Vector3(1.08 - 2.16 * sp, 1.96, 0), 0.05, 2.02, 45.0, 0.27)
	_kollision(xk, xg)
	if headless:
		return
	for p in [[klein, xk], [gross, xg], [wimpel, xw]]:
		var mm: MultiMesh = p[0].multimesh
		mm.instance_count = p[1].size()
		for i in p[1].size():
			mm.set_instance_transform(i, p[1][i])
			if p[0] == wimpel:
				mm.set_instance_color(i, fw[i])
		if p[0] != wimpel:
			p[0].set_meta("xfs", p[1])


const TAFEL_N := 10         # so viele Namen passen groß genug auf eine Tafel
const TAFEL_AB := 6.0      # m²: Kleinkram hat sein eigenes Schild


## Was steht im Viertel? Die nächsten Orte an dieser Tafel, die andere Tafel des Viertels zeigt den Rest
static func _namen(v: String, von: Vector3) -> Array:
	var alle := []
	for k in LP.PLAN:
		var e: Array = LP.PLAN[k]
		if e[6] != v or float(e[3]) * float(e[4]) < TAFEL_AB or str(k).begins_with("MeinBaum") or (str(k).begins_with("Grundstueck") and k != "Grundstueck0"):
			continue
		alle.append(["Häuser" if k == "Grundstueck0" else e[5], LP.ort(k).distance_squared_to(von)])
	alle.sort_custom(func(a, b): return a[1] < b[1])
	return alle.slice(0, TAFEL_N).map(func(a): return a[0])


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
			if k.begins_with("v") and not "_" in k:  # Name vom Viertel auf dem farbigen Balken
				l.outline_size = 16
				l.outline_modulate = Color(0.17, 0.08, 0.03)
				l.modulate = Color(1.0, 0.95, 0.82)
			else:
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


func _kollision(xk: Array, xg: Array) -> void:
	for c in koerper.get_children():
		c.queue_free()
	for p in [[xk, B], [xg, TB]]:
		for t in p[0]:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(p[1], 2.5, 0.25)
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
	for w in [0, 90, 180, -90]:
		var d := Vector3(cos(deg_to_rad(w)), 0, sin(deg_to_rad(w)))
		sp.append(["str%d" % w, func(): main._pose(c + d * 10.0 + Vector3(0, 0.5, 0), c + d * 40.0 + Vector3(0, 1.5, 0), 0.0)])
		sp.append(["rein%d" % w, func(): main._pose(c + d * 74.0 + Vector3(0, 0.5, 0), c + d * 40.0 + Vector3(0, 1.5, 0), 0.0)])
	for w in [25, 60, 115, 150, -150, -115, -60, -25]:
		var a := deg_to_rad(w)
		var p := c + Vector3(cos(a), 0, sin(a)) * LP.RING_R
		sp.append(["ring%d" % w, func(): main._pose(p + Vector3(0, 0.5, 0), c + Vector3(cos(a + 0.35), 0, sin(a + 0.35)) * (LP.RING_R + 6.0) + Vector3(0, 1.5, 0), 0.0)])
	sp.append(["tafel", func(): main._pose(c + Vector3(24.0, 0.5, 3.0), c + Vector3(30.6, 2.0, 6.0), 0.0)])
	for k in ["Taverne", "schmiede", "Museum", "AffenStand", "auktion"]:
		sp.append(["haus-" + k.to_lower(), func(): main._pose(LP.ort(k) + Basis(Vector3.UP, LP.dreh(k)) * Vector3(0, 0.5, -13), LP.ort(k) + Vector3(0, 2, 0), 0.0)])
	for w in [25, 90]:  # nachts: leuchten die Laternen, sind die Schilder lesbar?
		var a := deg_to_rad(w)
		var r := LP.RING_R if w == 25 else 10.0
		sp.append(["nacht%d" % w, func():
			main.day_time = 0.95
			main._pose(c + Vector3(cos(a), 0, sin(a)) * r + Vector3(0, 0.5, 0), c + Vector3(cos(a + (0.35 if w == 25 else 0.0)), 0, sin(a + (0.35 if w == 25 else 0.0))) * 40.0 + Vector3(0, 1.5, 0), 0.0)])
