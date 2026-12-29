extends "res://zielmodul.gd"
## Runde 216, für das Ende: Habt ihr den Mega-Baum geschafft, bekommt jeder, der dabei war, ein eigenes Sternbild. In der ersten Nacht danach geht es
## für alle zugleich am Himmel auf, Stern für Stern, mit Namen. Von da an steht es in jeder klaren Nacht über der Insel, für immer.
## Wer dabei war, steht schon im Denkmal (finale.gd). Neu ist nur prog.sterne = für so viele Einträge im Denkmal war das Aufgehen schon.
## Ein Netz für alle Sterne und Linien, dazu je Name ein Schild. Tags ist nichts davon da.

const WEIT := 300.0
const HOECHSTENS := 8
const JE := 3.2               # Sekunden je Sternbild
const BILDER := [
	["die Axt", [[0, 0], [0.15, 0.35], [0.3, 0.7], [0.45, 1.05], [0.1, 1.1], [0.2, 0.75], [0.45, 1.05]]],
	["das Kapi", [[-0.7, 0.1], [-0.65, 0.55], [-0.2, 0.7], [0.35, 0.7], [0.5, 0.95], [0.85, 0.85], [0.8, 0.55], [0.5, 0.5], [0.45, 0.1]]],
	["die Banane", [[-0.6, 0.75], [-0.5, 0.35], [-0.1, 0.1], [0.4, 0.2], [0.7, 0.55], [0.3, 0.4], [-0.1, 0.4], [-0.6, 0.75]]],
	["die Krone", [[-0.6, 0.1], [-0.7, 0.8], [-0.3, 0.45], [0, 1.0], [0.3, 0.45], [0.7, 0.8], [0.6, 0.1], [-0.6, 0.1]]],
	["der Fisch", [[-0.8, 0.7], [-0.45, 0.45], [0, 0.75], [0.5, 0.7], [0.8, 0.45], [0.5, 0.2], [0, 0.15], [-0.45, 0.45], [-0.8, 0.2]]],
	["das Herz", [[0, 0], [-0.55, 0.5], [-0.5, 0.9], [-0.2, 0.95], [0, 0.7], [0.2, 0.95], [0.5, 0.9], [0.55, 0.5], [0, 0]]],
	["die Gitarre", [[-0.6, 0.0], [-0.7, 0.4], [-0.35, 0.5], [0.0, 0.7], [0.6, 1.1], [0.05, 0.55], [0.0, 0.2], [-0.25, -0.05], [-0.6, 0.0]]],
	["der Hut", [[-0.8, 0.2], [-0.35, 0.25], [-0.3, 0.8], [0.3, 0.8], [0.35, 0.25], [0.8, 0.2], [-0.8, 0.2]]]]

var stoff: StandardMaterial3D
var schrift: StandardMaterial3D
var bilder_n: Array = []      # je Name {n: Knoten, s: Schild}
var stand_ := ""
var auf_t := -1.0             # das Aufgehen läuft
var takt := 0.0
var getan := -1


func namen() -> Array:
	var a := []
	for e in main.prog.get("denkmal", []):
		for n in str(e.get("n", "")).split(", ", false):
			if not n in a:
				a.append(n)
	return a.slice(-HOECHSTENS)


## Welches Bild bekommt der i-te? Verschiedene, solange es reicht, und bei allen dasselbe
func bild_nr(i: int) -> int:
	return (i + str(namen()[0]).hash()) % BILDER.size() if not namen().is_empty() else 0


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null or main.draussen == null:
		return
	takt -= delta
	if takt <= 0.0:
		takt = 1.0
		if multiplayer.is_server() and main.is_night() and auf_t < 0.0 and main.prog.get("denkmal", []).size() > int(main.prog.get("sterne", 0)) and main.finale.flug_t < 0.0:
			main.prog["sterne"] = main.prog.denkmal.size()
			aufgehen.rpc(int(main.prog.sterne))
	if auf_t >= 0.0:
		auf_t += delta
		if auf_t > JE * namen().size() + 6.0:
			auf_t = -1.0
	if headless:
		return
	var da: bool = main.is_night() and (int(main.prog.get("sterne", 0)) > 0) and main.cave_of(main.local_player.global_position) < 0
	if not da:
		if node:
			node.queue_free()
			node = null
			bilder_n = []
		return
	var s := str(namen())
	if node == null or s != stand_:
		stand_ = s
		_bauen_himmel()
	node.global_position = main.local_player.global_position
	if auf_t < 0.0 and getan == -2:
		return
	for i in bilder_n.size():
		var u := 1.0 if auf_t < 0.0 else smoothstep(JE * i + 1.5, JE * i + 1.5 + JE * 0.8, auf_t)
		bilder_n[i].n.visible = u > 0.0
		bilder_n[i].n.scale = Vector3.ONE * lerpf(1.35, 1.0, u)
		(bilder_n[i].n as MeshInstance3D).transparency = 1.0 - u
		bilder_n[i].s.visible = u > 0.5
		if auf_t >= 0.0 and u > 0.0 and getan < i:
			getan = i
			main.play_sfx("funkeln", null, -2.0, 0.8 + 0.06 * i)
			main.play_sfx("ei_mond", null, -8.0, 1.0 + 0.08 * i)
			main.notify_local(tr("%s steht jetzt am Himmel: %s.") % [namen()[i], tr(BILDER[bild_nr(i)][0])])
	if auf_t < 0.0:
		getan = -2


@rpc("authority", "call_local", "reliable")
func aufgehen(n: int) -> void:
	main.prog["sterne"] = n
	auf_t = 0.0
	getan = -1
	if headless:
		return
	main.show_banner("SCHAUT IN DEN HIMMEL", "Heute Nacht bekommt jeder von euch ein eigenes Sternbild.")
	main.play_sfx("thema_gross", null, -4.0)


func _bauen_himmel() -> void:
	if node:
		node.queue_free()
	bilder_n = []
	node = Node3D.new()
	node.name = "Sternbilder"
	main.add_child(node)
	if stoff == null:
		stoff = StandardMaterial3D.new()
		stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stoff.vertex_color_use_as_albedo = true
		stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
		stoff.disable_fog = true
		stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		schrift = stoff.duplicate()
		schrift.vertex_color_use_as_albedo = false
		schrift.albedo_color = Color(1.0, 0.9, 0.55)
	var weit: float = minf(WEIT, main.local_player.cam.far * 0.8)
	var l := namen()
	for i in l.size():
		var w := TAU * i / maxi(l.size(), 4) + 0.35
		var hoch := deg_to_rad(27.0 + 9.0 * (i % 2))
		var r := Vector3(sin(w) * cos(hoch), sin(hoch), -cos(w) * cos(hoch))
		var mi := MeshInstance3D.new()
		mi.mesh = _netz(bild_nr(i), weit)
		mi.material_override = stoff
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = r * weit
		node.add_child(mi)
		mi.basis = Basis.looking_at(r, Vector3.UP)
		var s := MeshInstance3D.new()
		s.mesh = _namensschild(l[i], weit)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.position = mi.position + Vector3(0, -weit * 0.13, 0)
		node.add_child(s)
		s.basis = Basis.looking_at(r, Vector3.UP)
		bilder_n.append({"n": mi, "s": s})
	getan = -1


## Der Name als Bild. Ein Label3D verschluckt nachts der Nebel, und ein TextMesh lässt bei dieser Schrift Buchstaben weg (a, d, m, n ...)
func _namensschild(text: String, weit: float) -> QuadMesh:
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 80)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var z := Label.new()
	z.text = text
	z.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	z.size = vp.size
	z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	z.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	z.clip_text = true
	z.add_theme_font_override("font", main.font_bold)
	z.add_theme_font_size_override("font_size", 52)
	z.add_theme_color_override("font_color", Color.WHITE)
	vp.add_child(z)
	node.add_child(vp)
	var q := QuadMesh.new()
	q.size = Vector2(vp.size) * weit * 0.00085
	q.material = schrift.duplicate()
	(q.material as StandardMaterial3D).albedo_texture = vp.get_texture()
	return q


## Linien und Sterne eines Bilds als flache Vierecke
func _netz(nr: int, weit: float) -> ArrayMesh:
	var gr := weit * 0.2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p: Array = BILDER[nr][1].map(func(q): return Vector3((q[0]) * gr, (q[1] - 0.45) * gr, 0))
	var eck := func(a: Vector3, b: Vector3, c: Vector3, col: Color):
		for v in [a, b, c]:
			st.set_color(col)
			st.add_vertex(v)
	for i in p.size() - 1:
		var q: Vector3 = (p[i + 1] - p[i]).normalized().cross(Vector3.BACK) * gr * 0.012
		eck.call(p[i] - q, p[i] + q, p[i + 1] + q, Color(0.7, 0.82, 1.0, 0.8))
		eck.call(p[i] - q, p[i + 1] + q, p[i + 1] - q, Color(0.7, 0.82, 1.0, 0.8))
	for i in p.size():
		var r := gr * (0.13 if i % 3 == 0 else 0.09)
		for k in 4:   # vier Zacken
			var a := PI / 2 * k
			var d := Vector3(cos(a), sin(a), 0)
			var e := Vector3(-d.y, d.x, 0) * r * 0.22
			eck.call(p[i] + d * r, p[i] + e, p[i] - e, Color(1.0, 0.96, 0.8, 1.0))
	return st.commit()


func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("denkmal"), main.prog.get("sterne")]
	main.prog["denkmal"] = [{"s": 1, "w": "A", "n": "Mia, Ben, Lena, Tom", "st": 3, "h": 20.0, "e": 0}, {"s": 2, "w": "A", "n": "Mia, Ole", "st": 3, "h": 9.0, "e": 0}]
	if namen() != ["Mia", "Ben", "Lena", "Tom", "Ole"]:
		f.append("sternbilder: %s" % [namen()])
	var nr := {}
	for i in namen().size():
		nr[bild_nr(i)] = true
		if _netz(bild_nr(i), 300.0).get_faces().is_empty():
			f.append("sternbilder: leer")
	if nr.size() != namen().size():
		f.append("sternbilder: zwei haben dasselbe Bild")
	for k in [["denkmal", alt[0]], ["sterne", alt[1]]]:
		main.prog.erase(k[0])
		if k[1] != null:
			main.prog[k[0]] = k[1]
	return f


func posen() -> void:
	main.shot_posen.append(["sternbilder", func():
		main.prog["denkmal"] = [{"s": 1, "w": "Mia", "n": "Mia, Ben, Lena, Tom", "st": 3, "h": 20.0, "e": 0}]
		main.prog["sterne"] = 1
		main.day_time = 0.0
		main.world_event = ""
		main.draussen.klima.force = "trocken"
		main._pose(Vector3(main.CENTER.x, 0.2, main.CENTER.z + 14.0), Vector3(main.CENTER.x + 20.0, 0.2, main.CENTER.z - 60.0), 0.42)
		await get_tree().create_timer(3.0).timeout])
