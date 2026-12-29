extends RefCounted
## Runde 216: was man von der Band-Show sieht (bandshow.gd rechnet): Licht im Takt, Nebel, Feuerwerk und Funkenfontänen, Boxentürme, die Affen
## mit den Trommeln, Affen, die ins Publikum springen, der Waldriese hinter der Bühne und Holzteile, die bei tiefen Tönen hüpfen.
## Alles hängt im Konzertsaal (bandsaal.gd) und wird einmal gebaut. Danach entsteht nie wieder ein Knoten: je Sache ein Zeichen-Aufruf,
## bewegt wird auf der Grafikkarte. Alles ist vom ersten Bild an dabei (nur winzig), damit am Handy kein Zeichenprogramm mitten im Lied entsteht.

const GLB := "res://models/bandshow216.glb"
const STRAHLEN := 6
const KREISE := 4
const AFFEN := [Vector3(1.9, 0, -3.3), Vector3(1.9, 0, 3.3), Vector3(3.1, 0, -4.7), Vector3(3.1, 0, 4.7)]   # vom Saal aus, +X = zur Band
const AFFE_GR := 1.15
const SPRINGER := 3
const SCHUESSE := 8              # vier fürs Feuerwerk, vier Fontänen
const FUNKEN := 64
const SPAENE := 16
const BOXEN := [Vector3(5.6, 0, -4.4), Vector3(5.6, 0, 4.4)]
const FONTAENEN := [Vector3(4.3, 0.1, -2.6), Vector3(4.3, 0.1, 2.6), Vector3(5.0, 0.1, -3.7), Vector3(5.0, 0.1, 3.7)]
const RIESE := Vector3(15.5, 0, 2.7)   # schaut neben der Gitarre über das Dach
const NOTEN := 8
const HART_FARBEN := [Color(1.0, 0.16, 0.1), Color(1.0, 0.55, 0.1), Color(0.55, 0.2, 1.0), Color(0.2, 0.55, 1.0)]

var main: Node
var s: Node                      # bandshow.gd
var wurzel: Node3D
var strahl: MultiMesh
var nebel: ShaderMaterial
var funken: ShaderMaterial
var orte := PackedFloat32Array()     # je Schuss vier Zahlen (shaders/bandfunken.gdshader)
var farben := PackedFloat32Array()
var schuss_nr := 0
var affen: MultiMesh
var springer: MultiMesh
var spaene: ShaderMaterial
var boxen: Array = []
var box_stoff: ShaderMaterial
var riese: Node3D
var riese_stoff: ShaderMaterial
var haende: Array = []
var schmuck: MeshInstance3D
var noten: MultiMesh
var noten_da: Array = []         # [Ort, seit]
var note_nr := 0
var kamera_seit := 9.0
var kamera_kraft := 0.0


static func stoff(art: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bandshow.gdshader")
	m.set_shader_parameter("art", art)
	return m


func _netz(t: String) -> Mesh:
	return main.glb_mesh(GLB, t)


func _multi(mesh: Mesh, n: int, m: Material, eigen := true) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = eigen
	mm.use_colors = true   # sonst ist im einfachen Zeichner (Compatibility) alles schwarz
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_transform(i, Transform3D())   # am Anfang stehen dort lauter Nullen
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-16, -3, -16), Vector3(36, 16, 32))
	wurzel.add_child(mi)
	return mm


func _teil(eltern: Node3D, t: String, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _netz(t)
	mi.material_override = m
	mi.custom_aabb = mi.mesh.get_aabb().grow(1.0)
	eltern.add_child(mi)
	return mi


## Flacher Kegel (zwei gekreuzte Dreiecke), Spitze oben im Ursprung, 1 lang nach unten. Mit UV2 = 1 ein Lichtkreis
static func _kegel(kreis: bool) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()
	for k in 1 if kreis else 2:
		var x := Vector3(1, 0, 0) if k == 0 else Vector3(0, 0, 1)
		var ecken: Array = [[Vector3(-1, 0, -1), Vector2(0, 0)], [Vector3(1, 0, -1), Vector2(1, 0)], [Vector3(1, 0, 1), Vector2(1, 1)], [Vector3(-1, 0, 1), Vector2(0, 1)]] if kreis \
			else [[x * -0.03, Vector2(0, 0)], [x * 0.03, Vector2(1, 0)], [x * 0.36 + Vector3.DOWN, Vector2(1, 1)], [x * -0.36 + Vector3.DOWN, Vector2(0, 1)]]
		for i in [0, 1, 2, 0, 2, 3]:
			v.append(ecken[i][0])
			uv.append(ecken[i][1])
			u2.append(Vector2(1 if kreis else 0, 0))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = u2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func bauen(saal: Node3D, ebene: int) -> void:
	wurzel = Node3D.new()
	wurzel.name = "BandShow"
	saal.add_child(wurzel)
	var licht := ShaderMaterial.new()
	licht.shader = preload("res://shaders/bandstrahl.gdshader")
	strahl = _multi(_kegel(false), STRAHLEN + 1, licht, false)   # der letzte ist der Scheinwerfer fürs Solo
	kreise = _multi(_kegel(true), KREISE + 1, licht, false)
	var pl := PlaneMesh.new()
	pl.size = Vector2(22, 22)
	var ne := MeshInstance3D.new()
	ne.mesh = pl
	ne.position.y = 0.3
	nebel = ShaderMaterial.new()
	nebel.shader = preload("res://shaders/bandnebel.gdshader")
	ne.material_override = nebel
	wurzel.add_child(ne)
	funken = ShaderMaterial.new()
	funken.shader = preload("res://shaders/bandfunken.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var fm := _multi(q, SCHUESSE * FUNKEN, funken)
	for i in SCHUESSE * FUNKEN:
		fm.set_instance_custom_data(i, Color(i / FUNKEN, randf(), randf(), randf()))
	for i in SCHUESSE:
		orte.append_array([0.0, 0.0, 0.0, 99.0])
		farben.append_array([1.0, 1.0, 1.0, 0.0 if i < 4 else 1.0])
	affen = _multi(_netz("Trommelaffe"), AFFEN.size(), stoff(1))
	springer = _multi(_netz("Springaffe"), SPRINGER, stoff(2))
	spaene = stoff(5)
	var sp := _multi(_netz("Span"), SPAENE, spaene)
	for i in SPAENE:
		var p := Vector3(randf_range(-6.0, 3.5), 0.02, randf_range(1.6, 5.5) * (1 if i % 2 == 0 else -1))
		sp.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.8, 1.6)), p))
		sp.set_instance_custom_data(i, Color(randf(), 0, 0))
	box_stoff = stoff(4)
	for i in 2:
		var b := _teil(wurzel, "Boxenturm", box_stoff)
		b.position = BOXEN[i]
		b.rotation.y = PI / 2.0 + (0.35 if i == 0 else -0.35)   # Vorderseite zu den Notenbahnen
		boxen.append(b)
	riese_stoff = stoff(3)
	riese = Node3D.new()
	wurzel.add_child(riese)
	_teil(riese, "Riese", riese_stoff)
	schmuck = _teil(riese, "Kopf0", stoff(0))
	schmuck.position = Vector3(0, 2.35, -0.25)
	schmuck.scale = Vector3(2.25, 2.2, 2.2)
	for i in 2:
		var h := _teil(riese, "RiesenHand", riese_stoff)
		h.scale.x = 1.0 if i == 0 else -1.0
		haende.append(h)
	noten = _multi(_netz("Note"), NOTEN, stoff(0), false)
	for i in NOTEN:
		noten_da.append([Vector3.ZERO, 9.0])
	for g: GeometryInstance3D in wurzel.find_children("*", "GeometryInstance3D", true, false):
		g.layers = ebene
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


var kreise: MultiMesh


# ---------------------------------------------------------------- Jedes Bild

func bild(delta: float, d: Dictionary) -> void:
	_licht(d)
	_schuesse(delta)
	_affen(d)
	_boden(delta, d)
	_riese(delta, d)
	_noten(delta)


## d: puls (Schläge mit Nachkomma), stark (0 bis 1), hart, sanft, solo (Ort im Saal oder null), farben
func _licht(d: Dictionary) -> void:
	var fr := fposmod(d.puls, 1.0)
	var nr := int(floorf(d.puls))
	var blitz: float = 0.35 if d.sanft else 0.25 + 0.75 * exp(-fr * 3.5)
	var grund: float = lerpf(0.3, 1.0, d.stark) * blitz
	for i in STRAHLEN:
		var z := (i - (STRAHLEN - 1) / 2.0) * 1.25
		var c: Color = d.farben[(i + (0 if d.sanft else nr)) % d.farben.size()]
		var weg := sin(d.puls * PI * 0.25 + i * 1.1) * 0.55 + z * 0.2
		var b := Basis(Vector3.RIGHT, -weg) * Basis(Vector3.BACK, -0.72 - 0.16 * sin(d.puls * PI * 0.5 + i))
		strahl.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(6.0, 6.5, 6.0)), Vector3(5.9, 4.0, z)))
		strahl.set_instance_color(i, Color(c.r, c.g, c.b, grund * (1.0 if d.sanft or d.stark < 0.6 or (nr + i) % 2 == 0 else 0.35)))
	for i in KREISE:
		var c: Color = d.farben[(i + 1 + (0 if d.sanft else nr)) % d.farben.size()]
		var w: float = d.puls * 0.35 + i * TAU / KREISE
		kreise.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.5, 1, 1.5)), Vector3(-1.0 + 2.6 * cos(w), 0.06, (3.9 + 1.2 * sin(w * 1.7)) * (1 if i % 2 == 0 else -1))))
		kreise.set_instance_color(i, Color(c.r, c.g, c.b, grund * 1.6))
	if d.solo == null:
		strahl.set_instance_transform(STRAHLEN, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		kreise.set_instance_transform(KREISE, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
	else:
		var p: Vector3 = d.solo
		strahl.set_instance_transform(STRAHLEN, Transform3D(Basis.from_scale(Vector3(7.0, 7.0, 7.0)), p + Vector3(0, 7.0, 0)))
		strahl.set_instance_color(STRAHLEN, Color(1.0, 0.86, 0.5, 0.5))
		kreise.set_instance_transform(KREISE, Transform3D(Basis.from_scale(Vector3(1.5, 1, 1.5)), p + Vector3(0, 0.07, 0)))
		kreise.set_instance_color(KREISE, Color(1.0, 0.86, 0.5, 0.9))
	var f: Color = d.farben[0 if d.sanft else nr % d.farben.size()]
	nebel.set_shader_parameter("farbe", f)
	nebel.set_shader_parameter("dicht", lerpf(0.22, 0.42, d.stark))


## hoch: Schuss in den Himmel, sonst eine Fontäne an der Bühne
func schuss(hoch: bool, wo: Vector3, c: Color, warten := 0.0) -> void:
	schuss_nr += 1
	var i := schuss_nr % 4 + (0 if hoch else 4)
	var o := [wo.x, wo.y, wo.z, -warten]
	var f := [c.r, c.g, c.b, 0.0 if hoch else 1.0]
	for k in 4:
		orte[i * 4 + k] = o[k]
		farben[i * 4 + k] = f[k]


func _schuesse(delta: float) -> void:
	var an := false
	for i in SCHUESSE:
		if orte[i * 4 + 3] < 4.0:
			orte[i * 4 + 3] += delta
			an = true
	if an or schuss_nr == 0:
		schuss_nr = maxi(1, schuss_nr)
		funken.set_shader_parameter("ort", orte)
		funken.set_shader_parameter("farbe", farben)


func _affen(d: Dictionary) -> void:
	var vorn := Vector3(-9.0, 0, 0)
	for i in AFFEN.size():
		var a: Dictionary = s.affen[i]
		var p: Vector3 = AFFEN[i]
		p.y = -1.9 * (1.0 - a.da) * (1.0 - a.da)   # klettert aus der Luke hoch
		var hin := vorn - p
		var b := Basis(Vector3.UP, atan2(-hin.x, -hin.z)).scaled(Vector3.ONE * (AFFE_GR if a.da > 0.02 else 0.001))
		affen.set_instance_transform(i, Transform3D(b, p + Vector3(0, a.hops, 0)))
		affen.set_instance_custom_data(i, Color(a.links, a.rechts, a.nick, a.kopf))
	for i in SPRINGER:
		var f: Dictionary = s.fliegt[i]
		var t := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -3, 0))
		if f.an:
			t = Transform3D(Basis(Vector3.UP, f.dreh) * Basis(Vector3.RIGHT, f.kipp), f.p).scaled_local(Vector3.ONE * 1.1)
		springer.set_instance_transform(i, t)
		springer.set_instance_custom_data(i, Color(i * 0.3, 0, 0))


## Ein tiefer Ton: die Holzteile hüpfen, durch den Nebel läuft ein Ring, die Kamera zittert ein wenig (nur wenn das eingeschaltet ist)
func beben(kraft: float) -> void:
	if kamera_seit < 0.09 and kraft <= kamera_kraft:
		return
	kamera_seit = 0.0
	kamera_kraft = kraft


func _boden(delta: float, d: Dictionary) -> void:
	kamera_seit += delta
	spaene.set_shader_parameter("seit", kamera_seit)
	spaene.set_shader_parameter("kraft", kamera_kraft * (0.4 if d.sanft else 1.0))
	nebel.set_shader_parameter("welle", kamera_seit)
	var weg := kamera_kraft * exp(-kamera_seit * 6.0)
	box_stoff.set_shader_parameter("kraft", minf(1.0, weg + 0.35 * exp(-fposmod(d.puls, 1.0) * 5.0)))
	for i in 2:
		(boxen[i] as Node3D).position.y = 0.05 * weg * absf(sin(kamera_seit * 38.0)) if not d.sanft else 0.0
	var cam: Camera3D = s.fk.bandheld.cam
	if cam:
		var wackeln: bool = main.cfg.shake and not d.sanft and weg > 0.02
		cam.v_offset = 0.035 * weg * sin(kamera_seit * 46.0) if wackeln else 0.0
		cam.h_offset = 0.018 * weg * sin(kamera_seit * 37.0) if wackeln else 0.0


func _riese(delta: float, d: Dictionary) -> void:
	var w: float = d.wach
	var auf := smoothstep(0.35, 1.0, w)
	var nick: float = absf(sin(d.puls * PI)) if w > 0.8 else 0.0
	var ziel := RIESE + Vector3(0, lerpf(-0.4, 2.7, auf) + 0.12 * sin(Time.get_ticks_msec() * 0.0009), 0)
	riese.position = riese.position.lerp(ziel, 1.0 - exp(-2.5 * delta)) if riese.position.x > 1.0 else ziel
	riese.rotation = Vector3(0.0, PI / 2.0, 0.0)
	riese.rotate_object_local(Vector3.RIGHT, -0.16 * nick * auf)
	riese_stoff.set_shader_parameter("kraft", w * 1.2)
	for i in 2:
		var se := -1.0 if i == 0 else 1.0
		(haende[i] as Node3D).position = Vector3(se * 5.6, lerpf(-3.5, 2.4 + 0.7 * (1.0 - nick), smoothstep(0.75, 1.0, w)), -1.0)
		(haende[i] as Node3D).rotation.z = -se * 0.2 + 0.12 * sin(d.puls * PI * 0.5) * se
	var k: int = s.riese_schmuck()
	schmuck.visible = k >= 0
	if k >= 0:
		schmuck.mesh = _netz("Kopf%d" % k)


## Eine Note steigt auf: hier singt jemand
func note(wo: Vector3) -> void:
	note_nr = (note_nr + 1) % NOTEN
	noten_da[note_nr] = [wo, 0.0]


func _noten(delta: float) -> void:
	for i in NOTEN:
		var n: Array = noten_da[i]
		n[1] += delta
		var t: float = n[1]
		var gr := 0.001 if t > 1.6 else 1.5 * minf(1.0, t * 6.0) * minf(1.0, (1.6 - t) * 3.0)
		noten.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.5 * sin(t * 5.0 + i)).scaled(Vector3.ONE * maxf(gr, 0.001)), n[0] + Vector3(-0.3 * t, t * 1.1, 0.35 * sin(t * 4.0 + i))))
