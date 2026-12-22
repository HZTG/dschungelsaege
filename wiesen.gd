extends Node
## Update 132 Blumenwiesen: bunte Wiesen dort, wo eine Zone in die nächste übergeht (Margeriten, Tulpen, Lavendel).
## Billig gezeichnet: je Block und Blumenart ein MultiMesh mit einem gemeinsamen Material, kein Schatten, nur bis 75 m.
## Der Wind steckt im Shader (shaders/wiese.gdshader). Gebaut wird in kleinen Häppchen (höchstens 2 ms je Bild).
## Die Hecke an der gesperrten Grenze bleibt frei. Öffnet sich eine Zone, blüht es auch dort.

var main: Node
var fk: Node
var natur: Node
var headless := DisplayServer.get_name() == "headless"

const ZELLE := 5.0
const JE_ZELLE := 10           # Versuche je 5 x 5 m
const BAND := 24.0             # so weit links und rechts der Grenze
const SICHT := 75.0
const BLOECKE := 3
const BUDGET_US := 2000        # höchstens so lange je Bild bauen
## Farben je Blumenart, die Zone mischt sie durch
const FARBEN := [[Color(1, 1, 0.97), Color(1.0, 0.86, 0.3), Color(0.97, 0.42, 0.34)], [Color(0.95, 0.3, 0.32), Color(1.0, 0.62, 0.72), Color(1.0, 0.75, 0.25)], [Color(0.66, 0.5, 0.95), Color(0.45, 0.55, 0.98), Color(0.9, 0.5, 0.85)]]

var meshes: Array = []
var stoff: ShaderMaterial
var bloecke := {}              # Block -> [MultiMeshInstance3D]
var tick := 0.0
var arbeit := {}               # Block in Arbeit (_anfang)
var stand := -1
var flecken: FastNoiseLite


func _rausch(p: Vector3) -> float:
	if flecken == null:
		flecken = FastNoiseLite.new()
		flecken.seed = 132
		flecken.frequency = 0.02
	return flecken.get_noise_2d(p.x, p.z)


## Wie nah an einer Zonen-Grenze? (Meter bis zur nächsten)
func grenze(d: float) -> float:
	var g := 1e6
	for z in range(1, main.MAX_ZONE):
		g = minf(g, absf(d - main.ZR[z]))
	return g


## Blüht es hier? (ohne Bäume und Orte)
func wiese(p: Vector3) -> bool:
	var bunt := _rausch(p)
	if bunt < -0.12:
		return false
	var d: float = main._dist_c(p)
	if d < main.ZR[0] + 20.0 or d > main.ZR[main.MAX_ZONE] - 5.0:
		return false
	if absf(d - main.ZR[main.unlocked_zone]) < 3.5 and main.unlocked_zone < main.MAX_ZONE:
		return false  # da steht die Hecke
	var g := grenze(d)
	return g < BAND and bunt > lerpf(-0.12, 0.35, g / BAND)


func _process(delta: float) -> void:
	if headless or natur.node == null or not main.in_game or main.plants_root == null:
		return
	if not arbeit.is_empty():  # ein Block entsteht über mehrere Bilder verteilt
		var bis := Time.get_ticks_usec() + clampi(int(delta * 80000.0), BUDGET_US, 60000)  # langsame Bilder dürfen mehr schaffen
		while arbeit.i < arbeit.zellen.size() and Time.get_ticks_usec() < bis:
			_zelle(arbeit)
		if arbeit.i >= arbeit.zellen.size():
			bloecke[arbeit.key] = _fertig(arbeit.aus)
			arbeit = {}
		return
	tick -= delta
	if tick > 0.0:
		return
	tick = 0.1
	if stand != main.unlocked_zone:
		stand = main.unlocked_zone
		for k in bloecke:
			_weg(k)
		bloecke.clear()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var ch: float = main.CHUNK
	var c := Vector2(cam.global_position.x, cam.global_position.z) / ch
	var best := 1e9
	var wahl := Vector2i.ZERO
	for dx in range(-BLOECKE, BLOECKE + 1):
		for dz in range(-BLOECKE, BLOECKE + 1):
			var k := Vector2i(floori(c.x) + dx, floori(c.y) + dz)
			var d := (Vector2(k) + Vector2(0.5, 0.5)).distance_to(c)
			if not bloecke.has(k) and d < best:
				best = d
				wahl = k
	if best * ch < SICHT + ch:
		arbeit = _anfang(wahl)
	for k in bloecke.keys():
		if (Vector2(k) + Vector2(0.5, 0.5)).distance_to(c) > BLOECKE + 2.5:
			_weg(k)
			bloecke.erase(k)


func _weg(k: Vector2i) -> void:
	for m in bloecke[k]:
		m.queue_free()


## Vorarbeit für einen Block: Zufall, Zellen und alles, was im Weg steht (Bäume, Lichtungen, Laster, Tempel, Landmarken)
func _anfang(key: Vector2i) -> Dictionary:
	var ch: float = main.CHUNK
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + 132
	var job := {"key": key, "rng": rng, "i": 0, "zellen": [], "weg": [], "aus": [[[], []], [[], []], [[], []]]}
	var ecke := Vector3(key.x * ch, 0, key.y * ch)
	for cx in int(ch / ZELLE):
		for cz in int(ch / ZELLE):
			var e := ecke + Vector3(cx * ZELLE, 0, cz * ZELLE)
			var m := e + Vector3(ZELLE, 0, ZELLE) * 0.5
			if _rausch(m) > -0.35 and grenze(main._dist_c(m)) < BAND + ZELLE:
				job.zellen.append(e)
	if job.zellen.is_empty():
		return job
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i in main.chunk_trees.get(key + Vector2i(dx, dz), PackedInt32Array()):
				job.weg.append([main.t_pos[i], main.tree_r(i) + 0.35])
			var so: Array = main.zonen.site(key + Vector2i(dx, dz))
			if not so.is_empty():
				for o in so[3]:
					job.weg.append([Vector2(o[0].x, o[0].z), float(o[1]) + 0.4])
	var mitte := ecke + Vector3(ch, 0, ch) * 0.5
	var kw: Node = main.draussen.karawane
	var orte := [[kw.platz().pos, kw.FREI_R], [main.FAB_POS, main.FAB_HALF * 1.42 + 2.0], [main.GEHEIM_POS, 6.0], [main.HAIN_POS, main.HAIN_HALF * 1.45 + 2.0]]
	for t in main.TEMPLES:
		orte.append([t, 14.0])
	var zm: int = clampi(main.zone_at(mitte), 1, main.MAX_ZONE)
	for z in range(maxi(1, zm - 1), mini(main.MAX_ZONE, zm + 1) + 1):
		if z >= 2:
			orte.append([main.lichtung_pos(z), 7.0])
		for t in main._truck_spots(z):
			orte.append([t, 7.0])
		orte.append([fk.zonenleute.ort(z).p, 1.6])
		if z >= main.draussen.posten.AB_ZONE:
			orte.append([main.draussen.posten.spot(z).pos, main.draussen.posten.FREI_R])
	for k in fk.musikanten.orte():
		orte.append([fk.musikanten.pos(int(k)), 3.6])
	for o in orte:
		if mitte.distance_to(o[0]) < float(o[1]) + ch:
			job.weg.append([Vector2(o[0].x, o[0].z), o[1]])
	return job


## eine 5 x 5 m Zelle bepflanzen
func _zelle(job: Dictionary) -> void:
	var e: Vector3 = job.zellen[job.i]
	job.i += 1
	var rng: RandomNumberGenerator = job.rng
	var m2 := Vector2(e.x + ZELLE * 0.5, e.z + ZELLE * 0.5)
	var hier := []
	for b in job.weg:
		if m2.distance_to(b[0]) < ZELLE * 0.75 + float(b[1]):
			hier.append(b)
	var pfad: bool = main._on_trail(Vector3(m2.x, 0, m2.y), 2.1 + ZELLE * 0.75)
	for v in JE_ZELLE:
		var p := e + Vector3(rng.randf() * ZELLE, 0, rng.randf() * ZELLE)
		if _belegt(p, hier) or not wiese(p) or (pfad and main._on_trail(p, 2.1)):
			continue
		var art := posmod(int(_rausch(p + Vector3(900, 0, 0)) * 9.0) + rng.randi() % 2, 3)  # gleiche Arten stehen zusammen
		var sc := rng.randf_range(0.85, 1.35)
		var hoch := sc * rng.randf_range(0.85, 1.15)
		var rot := rng.randf() * TAU
		var fa: Color = FARBEN[art][posmod(int(e.x / 40.0) + int(e.z / 40.0) + (1 if rng.randf() < 0.25 else 0), 3)].lightened(rng.randf() * 0.12)
		job.aus[art][0].append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(sc, hoch, sc)), p))
		job.aus[art][1].append(fa)


func _belegt(p: Vector3, weg: Array) -> bool:
	var q := Vector2(p.x, p.z)
	for b in weg:
		if q.distance_to(b[0]) < float(b[1]):
			return true
	return false


func _fertig(st: Array) -> Array:
	if meshes.is_empty():
		_meshes_bauen()
	var out := []
	for a in 3:
		var n: int = st[a][0].size()
		if n == 0:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true  # ohne eigene Farben liefert der einfache Renderer 0 statt der Vertex-Farbe
		mm.use_custom_data = true
		mm.mesh = meshes[a]
		mm.instance_count = n
		for i in n:
			mm.set_instance_transform(i, st[a][0][i])
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, st[a][1][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = stoff
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = SICHT
		mi.visibility_range_end_margin = 10.0
		main.plants_root.add_child(mi)
		out.append(mi)
	return out


## Halme, Blüten und Mitte in eine Fläche legen: Vertex-Farbe, Blüten mit Alpha 0 (der Shader setzt die Büschel-Farbe ein)
func _meshes_bauen() -> void:
	stoff = ShaderMaterial.new()
	stoff.shader = preload("res://shaders/wiese.gdshader")
	for a in 3:
		var m: Mesh = main.glb_mesh("res://models/natur.glb", "Wiese%d" % a)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for si in m.get_surface_count():
			var nm: String = m.surface_get_material(si).resource_name
			var c := Color(0, 0, 0, 0) if nm == "Bluete" else (Color(1.0, 0.8, 0.2) if nm.begins_with("BlueteMitte") else Color(0.36, 0.58, 0.22))
			var arr := m.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix = arr[Mesh.ARRAY_INDEX]
			for i in (ix if ix != null and ix.size() > 0 else range(vs.size())):
				st.set_color(c)
				st.set_normal(Vector3.UP)
				st.add_vertex(vs[i])
		meshes.append(st.commit())


func selbsttest() -> Array:
	var f := []
	var alt: int = main.unlocked_zone
	main.unlocked_zone = 4
	var n := 0
	var us := 0
	var k := 0
	var vor := 0
	for w in 24:  # rund um die Grenze von Zone 2 zu 3
		var p: Vector3 = main._at_q(w * TAU / 24.0, main.ZR[2])
		var a0 := Time.get_ticks_usec()
		var job := _anfang(Vector2i(floori(p.x / main.CHUNK), floori(p.z / main.CHUNK)))
		vor = maxi(vor, Time.get_ticks_usec() - a0)
		while job.i < job.zellen.size():
			_zelle(job)
		us += Time.get_ticks_usec() - a0
		var st: Array = job.aus
		k += 1
		for a in 3:
			n += st[a][0].size()
			for x in st[a][0]:
				if main._tree_near(x.origin, 0.2) or main._on_trail(x.origin, 2.0) or main.draussen.frei_halten(x.origin) or fk.zonenleute.frei_halten(x.origin) or fk.musikanten.frei_halten(x.origin):
					f.append("wiese im weg")
	print("WIESEN %d Büschel in %d Blöcken, %.1f ms je Block, Vorarbeit höchstens %.1f ms" % [n, k, us / 1000.0 / k, vor / 1000.0])
	if n < 300:
		f.append("wiesen zu leer %d" % n)
	if wiese(main._at_q(0.3, main.ZR[4])):
		f.append("wiese in der hecke")
	main.unlocked_zone = alt
	return f


func posen() -> void:
	var ma = main
	for z in [1, 3, 6]:
		ma.shot_posen.append(["wiese%d" % z, func():
			ma.unlocked_zone = 25
			ma.day_time = 0.45
			var best := Vector3.ZERO
			var viel := -1
			var bw := Vector3.ZERO
			for w in 40:  # die bunteste Stelle an dieser Grenze
				var p: Vector3 = ma._at_q(w * TAU / 40.0, ma.ZR[z])
				var n := 0
				for x in 9:
					var q := p + Vector3((x % 3 - 1) * 8.0, 0, (x / 3 - 1) * 8.0)
					n += int(wiese(q) and not ma._tree_near(q, 1.0))
				if n > viel:
					viel = n
					best = p
			for t in 24:
				bw = best + Vector3(cos(t * 0.26), 0, sin(t * 0.26)) * 13.0
				if not ma._tree_near(bw, 1.5) and not ma._tree_near(bw.lerp(best, 0.35), 0.8):
					break
			ma._pose(bw + Vector3(0, 0.4, 0), best, -0.14)
			ma.build_all_near(bw)
			await get_tree().create_timer(9.0).timeout])
