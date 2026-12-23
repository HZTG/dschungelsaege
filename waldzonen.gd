extends Node
## Update 160 Der Wald lebt: jede Zone hat ihr eigenes Gesicht.
##   zonentor.gd  Eingänge und der große Moment, wenn eine Zone aufgeht
##   ausguck.gd   Aussichtspunkt mit Fernrohr je Zone, zeigt Geheimnisse (ausguck.ziel() zum Anmelden)
##   riesen.gd    berühmte Riesen alle paar Zonen
##   hier         Wetter, Wind, Lied, Lichtstrahlen, Triebe auf Stümpfen, Mega-Baum in der Ferne, Sturm um ihn herum, Zonen-Regel
## Alles Optische rechnet jeder für sich in der Nähe. Der Host zählt nur für die Zonen-Regel mit.

const GLB := "res://models/waldzonen.glb"
const RAST := [5, 10, 15, 20]        # hier steht das Lager schon (posten.gd)

## Zonen-Regel: immer nur ein kleiner Bonus. [Text, was zählt, jeder wievielte Baum gibt einen Stamm extra]
const REGEL := {
	1: ["Jeder fünfte Baum schenkt dir einen Stamm extra.", "immer", 5],
	2: ["Bleib an einer Stelle: Jeder fünfte Baum gleich nebenan gibt einen Stamm extra.", "nah", 5],
	3: ["Junge Bäume sind hier großzügig. Jeder fünfte gibt einen Stamm extra.", "jung", 5],
	4: ["Dicke Bäume lohnen sich. Jeder zweite gibt einen Stamm extra.", "dick", 2],
	5: ["Sonnenholz: Am Tag gibt jeder fünfte Baum einen Stamm extra.", "tag", 5],
	6: ["Beeil dich: Zwei Bäume kurz nacheinander, und jeder vierte gibt einen Stamm extra.", "schnell", 4],
	7: ["Im Nebel: Geh weg vom Weg. Dort gibt jeder fünfte Baum einen Stamm extra.", "abseits", 5],
	8: ["Mal dick, mal dünn: Wechsel ab. Jeder vierte Baum gibt einen Stamm extra.", "wechsel", 4],
	9: ["Such dir jedes Mal eine neue Ecke. Jeder dritte Baum gibt einen Stamm extra.", "weit", 3],
	10: ["Lass dir Zeit. Nach einer Pause gibt jeder dritte Baum einen Stamm extra.", "ruhe", 3],
	11: ["Immer die gleiche Dicke: Jeder vierte Baum gibt einen Stamm extra.", "gleich", 4],
	12: ["Ebenholz mag die Nacht. Dann gibt jeder vierte Baum einen Stamm extra.", "nacht", 4],
	13: ["Bleib am Weg: Dort gibt jeder fünfte Baum einen Stamm extra.", "weg", 5],
	14: ["Dicke Ahornbäume: Jeder zweite gibt einen Stamm extra.", "dick", 2],
	15: ["Bleib an einer Stelle: Jeder fünfte Baum gleich nebenan gibt einen Stamm extra.", "nah", 5],
	16: ["Heißes Holz: Zwei Bäume kurz nacheinander, und jeder vierte gibt einen Stamm extra.", "schnell", 4],
	17: ["Junge Bäume wachsen gern in Asche. Jeder vierte gibt einen Stamm extra.", "jung", 4],
	18: ["Mal dick, mal dünn: Wechsel ab. Jeder vierte Baum gibt einen Stamm extra.", "wechsel", 4],
	19: ["Mondholz: In der Nacht gibt jeder vierte Baum einen Stamm extra.", "nacht", 4],
	20: ["Im Nebel: Geh weg vom Weg. Dort gibt jeder fünfte Baum einen Stamm extra.", "abseits", 5],
	21: ["Im Blütenregen: Jeder vierte Baum gibt einen Stamm extra.", "immer", 4],
	22: ["Goldenes Licht: Am Tag gibt jeder vierte Baum einen Stamm extra.", "tag", 4],
	23: ["Sternenlicht: In der Nacht gibt jeder dritte Baum einen Stamm extra.", "nacht", 3],
	24: ["Kristalle mögen Ruhe. Nach einer Pause gibt jeder dritte Baum einen Stamm extra.", "ruhe", 3],
	25: ["Der Mega-Baum schaut zu: Jeder zweite dicke Baum gibt einen Stamm extra.", "dick", 2],
}
const REGEL_PAUSE := 25.0            # höchstens so oft je Spieler, damit das Tempo gleich bleibt

## Wetter je Zone: [Art, Farbe, Menge, Wind]
const WETTER := {
	1: ["samen", Color(1.0, 1.0, 0.75), 26, 0.8], 2: ["blatt", Color(0.62, 0.5, 0.26), 22, 1.2], 3: ["samen", Color(0.8, 1.0, 0.6), 40, 0.6],
	4: ["blatt", Color(0.45, 0.75, 0.3), 24, 1.1], 5: ["samen", Color(1.0, 0.9, 0.4), 46, 0.7], 6: ["blatt", Color(0.85, 0.62, 0.25), 30, 1.4],
	7: ["niesel", Color(0.82, 0.9, 0.96), 150, 0.5], 8: ["blatt", Color(1.0, 0.6, 0.82), 40, 1.0], 9: ["staub", Color(0.92, 0.62, 0.42), 46, 1.7],
	10: ["niesel", Color(0.72, 0.86, 0.8), 190, 0.7], 11: ["samen", Color(0.65, 1.0, 0.55), 44, 0.4], 12: ["staub", Color(0.85, 0.87, 0.95), 40, 1.9],
	13: ["blatt", Color(0.72, 0.85, 0.35), 34, 1.8], 14: ["blatt", Color(0.98, 0.45, 0.14), 62, 1.4], 15: ["niesel", Color(0.72, 0.92, 0.9), 200, 0.9],
	16: ["funke", Color(1.0, 0.5, 0.15), 44, 0.9], 17: ["asche", Color(0.72, 0.71, 0.69), 70, 0.35], 18: ["glitzer", Color(0.6, 0.9, 1.0), 50, 0.5],
	19: ["samen", Color(0.6, 0.7, 1.0), 56, 0.6], 20: ["niesel", Color(0.92, 0.97, 0.96), 170, 0.6], 21: ["blatt", Color(1.0, 0.72, 0.84), 90, 1.2],
	22: ["blatt", Color(1.0, 0.8, 0.25), 74, 1.0], 23: ["stern", Color(1.0, 0.94, 0.6), 34, 0.8], 24: ["glitzer", Color(0.85, 0.8, 1.0), 80, 0.7],
	25: ["blatt", Color(0.72, 0.45, 0.95), 50, 2.2],
}

## Lied je Zone: [Grundton Hz, Tonleiter, Schläge je Minute, Klang, Melodie (Stufen der Tonleiter, "-" = Pause)]
const DUR := [0, 2, 4, 7, 9]
const MOLL := [0, 3, 5, 7, 10]
const MYST := [0, 2, 3, 7, 8]
const HELL := [0, 2, 4, 6, 9]
const LIED := {
	1: [392.0, DUR, 104, "marimba", "0-2-4-2-3-2-0---0-2-4-5-4-2-0---"], 2: [293.7, DUR, 84, "floete", "4---3-4-5---3---2---4-3-1---0---"],
	3: [349.2, MOLL, 92, "marimba", "0-1-2---2-1-0---3-2-1-2-0-------"], 4: [329.6, DUR, 100, "zupf", "0-0-2-4-3---2-0-5-4-2-3-0-------"],
	5: [440.0, DUR, 116, "marimba", "4-4-2-4-5-4-2-0-3-3-2-3-0-0-0---"], 6: [261.6, DUR, 80, "zupf", "0---2-1-3---4---2-0-1---0-------"],
	7: [277.2, MYST, 66, "floete", "0-----2-----1---0-----3-----2---"], 8: [370.0, HELL, 88, "zupf", "4-3-4-5---4-2-0---2-3-2-0-------"],
	9: [220.0, MOLL, 76, "zupf", "0---0-2-3---2---4-3-2-1-0-------"], 10: [246.9, MOLL, 70, "marimba", "0-----1-0---2-----1-3---2---0---"],
	11: [311.1, MYST, 96, "marimba", "0-2-0-3-0-2-1---0-2-0-4-3-2-0---"], 12: [207.7, MOLL, 64, "floete", "0---3---4---3-2-1-----2---0-----"],
	13: [293.7, DUR, 72, "floete", "5---4-3-4-----2-3---2-0-2-------"], 14: [261.6, DUR, 82, "zupf", "4-3-2-3-4---5---4-3-2-0-0-------"],
	15: [196.0, MOLL, 78, "marimba", "0-0---2-0---3-2-0-0---4-3---2---"], 16: [174.6, MOLL, 90, "zupf", "0-0-3-0-4-0-3---0-0-3-0-5-4-3---"],
	17: [185.0, MYST, 58, "floete", "0-------2---1---0-------3---1---"], 18: [440.0, HELL, 74, "glocke", "0---4---2---5---3---4---2---0---"],
	19: [349.2, MYST, 68, "glocke", "0-2-4-2-5---4---3-2-1-2-0-------"], 20: [246.9, HELL, 56, "floete", "0-----3-----4---2-----5---4-----"],
	21: [523.3, DUR, 78, "zupf", "4---5-4-2---3---2-0-2-3-2-------"], 22: [329.6, DUR, 86, "glocke", "0-2-4-5---4-2---3-4-5-7-5-------"],
	23: [415.3, HELL, 60, "glocke", "0-----4---5-----7---5---4---2---"], 24: [392.0, HELL, 70, "glocke", "0-4-2-5-4---7---5-4-2-3-0-------"],
	25: [146.8, MOLL, 62, "floete", "0---0---3-4-3---5---4-3-2---0---"],
}
const LIED_WIEDER := 380.0           # Sekunden Ruhe dazwischen: der Wald soll klingen, nicht das Radio

const STRAHLEN := 9
const TRIEBE := 120
const TRIEB_R := 20.0

var main: Node
var d: Node
var headless := DisplayServer.get_name() == "headless"
var tor: Node
var ausguck: Node
var riesen: Node
var luecken: Node            # w_11: Gucklöcher zum Mega-Baum
# Wetter
var wetter: CPUParticles3D
var wetter_z := -1
var wind := 1.0                      # x auf Kronen und Gras (main._event_visuals)
# Lied
var lied_pl: AudioStreamPlayer
var lieder := {}
var lied_t := {}                     # Zone -> ms, wann zuletzt
var lied_aufgabe := -1
var lied_neu: AudioStream     # schreibt der Neben-Thread, lieder nur der Haupt-Thread
var lied_z := 0
var lied_will := 0
var zone_z := 0
var zone_t := 0.0
# Strahlen, Triebe
var strahlen: MultiMeshInstance3D
var strahl_mat: ShaderMaterial
var strahl_i := 0
var triebe: MultiMeshInstance3D
var trieb_ab := {}                   # Stumpf -> Sekunde, seit der er hier gesehen wird
# Mega-Baum
var fern: Node3D
var fern_mat: Array = []
var sturm := 0.0                     # 0..1 nah am Mega-Baum
var blitz := 0.0
var blitz_t := 6.0
var takt := 0.0
var takt_i := 0
var zeit := 0.0
var _farben := {}
# Host: Zonen-Regel
var stand := {}                      # peer -> {"n", "p", "t", "g", "gab"}


func _ready() -> void:
	for t in [["tor", "zonentor"], ["ausguck", "ausguck"], ["riesen", "riesen"], ["luecken", "luecken"]]:
		var n: Node = load("res://%s.gd" % t[1]).new()
		n.name = t[0].capitalize()
		n.main = main
		n.w = self
		set(t[0], n)
		add_child(n)


# ---------------------------------------------------------------- Haken aus draussen.gd

func kreise() -> Array:
	return tor.kreise() + ausguck.kreise()


func target(pos: Vector3) -> Array:
	return ausguck.target(pos)


func prompt(t: Array) -> String:
	return t[1].prompt(t)


func use(t: Array) -> void:
	t[1].use(t)


## Fürs Fernrohr und die Entdecker-Karte: ein Geheimnis anmelden, siehe ausguck.ziel()
func ziel(id: String, text: String, wo: Callable, gesehen := Callable()) -> void:
	ausguck.ziel(id, text, wo, gesehen)


# ---------------------------------------------------------------- Hilfen zum Bauen

## Teil aus der GLB, Rinde und Laub in den Farben der Zone
func teil(name: String, an: Node3D, z: int, pos := Vector3.ZERO, ry := 0.0, glb := GLB) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, name)
	mi.position = pos
	mi.rotation.y = ry
	mi.visibility_range_end = 190.0
	mi.visibility_range_end_margin = 10.0
	an.add_child(mi)
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
		if m and (m.resource_name.begins_with("BarkTor") or m.resource_name.begins_with("LeafTor") or m.resource_name.begins_with("BarkStur")):
			mi.set_surface_override_material(i, _gefaerbt(m, z))
	return mi


func _gefaerbt(m: StandardMaterial3D, z: int) -> StandardMaterial3D:
	var key := "%s%d" % [m.resource_name, z]
	if not _farben.has(key):
		var c: Color = main.ZONES[z].leaf if m.resource_name.begins_with("Leaf") else main.ZONES[z].bark
		if m.resource_name.begins_with("BarkStur") and c.get_luminance() < 0.35:
			c = c.lightened(0.22)  # Riesen mit dunkler Rinde: sonst geht ihr Gesicht im Stamm unter
		var n := m.duplicate() as StandardMaterial3D
		n.albedo_color = c.darkened(0.22) if m.resource_name.ends_with("Dunkel") else (c.lightened(0.3) if m.resource_name.ends_with("Hell") else c.lightened(0.12))
		_farben[key] = n
	return _farben[key]


## Schrift auf einem Brett. Vorne schaut nach -Z. breit: so breit darf sie höchstens werden (m)
func schrift(an: Node3D, text: String, pos: Vector3, size: int, hinten := false, breit := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0072
	l.outline_size = 14
	l.modulate = Color(1.0, 0.93, 0.74)
	l.outline_modulate = Color(0.2, 0.1, 0.04)
	l.double_sided = false
	l.line_spacing = -4.0
	if main.font_bold:
		l.font = main.font_bold
	if breit > 0.0 and l.font:
		var b: float = l.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * l.pixel_size
		l.pixel_size *= minf(1.0, breit / maxf(b, 0.01))
	l.position = pos
	l.rotation.y = 0.0 if hinten else PI
	l.visibility_range_end = 50.0
	an.add_child(l)
	return l


## Kisten [[Größe, Mitte, Neigung um X]...]
func fest(an: Node3D, kisten: Array) -> void:
	var sb := StaticBody3D.new()
	an.add_child(sb)
	for k in kisten:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = k[0]
		cs.shape = bs
		cs.position = k[1]
		cs.rotation.x = k[2]
		sb.add_child(cs)


## ungefähre Höhe der Wipfel in einer Zone
func wipfel(z: int) -> float:
	return (6.5 + 0.9 * z) * 1.45


func funkeln(p: Vector3, c: Color) -> void:
	var f: CPUParticles3D = main._spark_emitter(c, 60, 1.6, 0.14)
	f.one_shot = true
	f.explosiveness = 0.9
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 2.0
	main.add_child(f)
	f.global_position = p
	f.emitting = true
	get_tree().create_timer(3.0).timeout.connect(f.queue_free)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	ausguck.bauen()
	if headless:
		return
	_wetter_bauen()
	_strahlen_bauen()
	_triebe_bauen()
	lied_pl = AudioStreamPlayer.new()
	lied_pl.bus = preload("res://jukebox.gd").band_bus()
	add_child(lied_pl)


func _multi(mesh: Mesh, n: int, farbe: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = farbe
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
		if farbe:
			mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-4000, -60, -4000), Vector3(8000, 200, 8000))
	main.add_child(mi)
	return mi


func _wetter_bauen() -> void:
	wetter = CPUParticles3D.new()
	wetter.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wetter.local_coords = false
	wetter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER  # nichts klebt vor der Kamera
	m.distance_fade_min_distance = 1.2
	m.distance_fade_max_distance = 3.0
	wetter.material_override = m
	wetter.emitting = false
	main.add_child(wetter)


func _wetter_an(z: int) -> void:
	wetter_z = z
	if not WETTER.has(z):
		wetter.emitting = false
		return
	var e: Array = WETTER[z]
	var art: String = e[0]
	var m: StandardMaterial3D = wetter.material_override
	var q := QuadMesh.new()
	q.size = {"blatt": Vector2(0.15, 0.11), "samen": Vector2(0.05, 0.05), "niesel": Vector2(0.012, 0.3), "staub": Vector2(0.07, 0.04), "funke": Vector2(0.055, 0.055),
		"asche": Vector2(0.07, 0.07), "glitzer": Vector2(0.06, 0.06), "stern": Vector2(0.09, 0.09)}[art]
	wetter.mesh = q
	var leuchtet: bool = art in ["funke", "glitzer", "stern"] or z == 19
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if art == "niesel" else (BaseMaterial3D.BILLBOARD_DISABLED if art == "blatt" else BaseMaterial3D.BILLBOARD_ENABLED)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if art == "niesel" else BaseMaterial3D.TRANSPARENCY_DISABLED
	m.albedo_color = Color(e[1], 0.4) if art == "niesel" else e[1]
	m.emission_enabled = leuchtet
	m.emission = e[1]
	m.emission_energy_multiplier = 2.0
	wetter.amount = e[2]
	wetter.lifetime = {"niesel": 1.5, "stern": 3.2, "funke": 5.0}.get(art, 8.0)
	wetter.preprocess = 2.0
	wetter.emission_box_extents = Vector3(15, 1.0 if art in ["niesel", "stern"] else 4.0, 15)
	var hoch: bool = art in ["samen", "funke"]
	wetter.direction = Vector3.UP if hoch else Vector3(0.5, -1, 0.2)
	wetter.spread = 40.0 if art != "niesel" else 3.0
	wetter.gravity = {"blatt": Vector3(0.12, -0.18, 0.05), "samen": Vector3(0.05, 0.03, 0.02), "niesel": Vector3(0, -2, 0), "staub": Vector3(0.5, -0.02, 0.2), "funke": Vector3(0.05, 0.25, 0),
		"asche": Vector3(0.02, -0.05, 0), "glitzer": Vector3(0, -0.04, 0), "stern": Vector3(0.6, -1.4, 0.2)}[art]
	var v: Vector2 = {"niesel": Vector2(5.0, 6.5), "stern": Vector2(1.5, 3.0), "blatt": Vector2(0.5, 1.1), "asche": Vector2(0.25, 0.55), "staub": Vector2(0.8, 1.8)}.get(art, Vector2(0.15, 0.5))
	wetter.initial_velocity_min = v.x
	wetter.initial_velocity_max = v.y
	wetter.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ROTATE_Y, art == "blatt")
	wetter.angular_velocity_min = -160.0 if art == "blatt" else 0.0
	wetter.angular_velocity_max = 160.0 if art == "blatt" else 0.0
	wetter.scale_amount_min = 0.7
	wetter.scale_amount_max = 1.3
	wetter.emitting = true


## Wie kräftig das Zonen-Wetter gerade ist (0..1): kommt und geht mehrmals am Tag, bei allen gleich
func wetter_kraft(z: int) -> float:
	return 0.5 + 0.5 * sin(main.day_time * TAU * 3.0 + z * 1.7)


func _strahlen_bauen() -> void:
	strahl_mat = ShaderMaterial.new()
	strahl_mat.shader = preload("res://shaders/lichtstrahl.gdshader")
	strahlen = _multi(QuadMesh.new(), STRAHLEN, false)
	strahlen.material_override = strahl_mat


func _triebe_bauen() -> void:
	triebe = _multi(main.glb_mesh(GLB, "Trieb"), TRIEBE, true)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	triebe.material_override = m


# ---------------------------------------------------------------- Ablauf (nur für den eigenen Spieler)

func _process(delta: float) -> void:
	if headless or not main.in_game or main.local_player == null or not is_instance_valid(main.local_player) or wetter == null:
		return
	zeit += delta
	var pp: Vector3 = main.local_player.global_position
	_fern_bewegen(delta, pp)
	if wetter.emitting or wetter_z >= 0:
		wetter.global_position = pp + Vector3(0, {"niesel": 7.0, "blatt": 6.5, "stern": 9.0, "asche": 5.0, "staub": 2.0, "glitzer": 4.0}.get(WETTER[wetter_z][0] if WETTER.has(wetter_z) else "", 1.5), 0)
	takt -= delta
	if takt > 0.0:
		return
	takt = 0.2
	takt_i += 1
	var draussen_: bool = main.cave_of(pp) < 0 and pp.y < 60.0
	var z: int = main.zone_at(pp) if draussen_ and main._dist_c(pp) > main.ZR[0] and main._dist_c(pp) < main.ZR[main.MAX_ZONE] else 0
	match takt_i % 4:
		0:
			_strahl_legen(pp, z)
		1:
			_wetter_takt(z)
		2:
			if takt_i % 8 == 2:
				_triebe_setzen(pp, z)
		3:
			_lied_takt(z)


func _wetter_takt(z: int) -> void:
	var k := wetter_kraft(z)
	var an: bool = WETTER.has(z) and k > 0.18
	if WETTER.has(z) and WETTER[z][0] == "stern":
		an = an and main.is_night()
	if not an and wetter.emitting:
		wetter.emitting = false
	elif an and (z != wetter_z or not wetter.emitting):
		_wetter_an(z)
	var zw: float = (float(WETTER[z][3]) * (0.65 + 0.7 * k) if WETTER.has(z) else 1.0) + 1.3 * sturm
	wind = move_toward(wind, zw, 0.12)
	if main.unterholz.stoff:
		main.unterholz.stoff.set_shader_parameter("wind", main.wind_now)


## Ein Strahl je Takt: an einer Lücke im Dach, schräg wie die Sonne
func _strahl_legen(pp: Vector3, z: int) -> void:
	var li: Array = main.zonen.LICHT.get(z, [])
	var hell: float = clampf(main.licht_hell * 1.2 - 0.2, 0.0, 1.0) * (0.0 if li.is_empty() or main.draussen.klima.regnet() or main.world_event == "gewitter" else 1.0) * (1.0 - sturm)
	strahl_mat.set_shader_parameter("hell", hell * (0.2 if z in [7, 20, 21, 22] else 0.13))
	strahlen.visible = hell > 0.01
	if hell <= 0.01:
		return
	var a: Vector3 = main.sun.global_basis.z.normalized()
	a.y = maxf(a.y, 0.65)
	strahl_mat.set_shader_parameter("achse", a.normalized())
	strahl_mat.set_shader_parameter("farbe", li[4])
	strahl_i = (strahl_i + 1) % STRAHLEN
	var alt: Transform3D = strahlen.multimesh.get_instance_transform(strahl_i)
	if alt.origin.distance_to(main._flat(pp)) < 30.0:
		return
	for versuch in 4:
		var w := randf() * TAU
		var p: Vector3 = main._flat(pp) + Vector3(cos(w), 0, sin(w)) * randf_range(10.0, 26.0)
		if main.zone_at(p) == z and not main._tree_near(p, 1.0):
			strahlen.multimesh.set_instance_transform(strahl_i, Transform3D(Basis.from_scale(Vector3(randf_range(0.9, 2.4), randf_range(13.0, 18.0), 1)), p))
			return


## main._trees_near kennt nur stehende Bäume
func _stuempfe(pp: Vector3) -> Array:
	var out := []
	var c := Vector2i(floori(pp.x / main.CHUNK), floori(pp.z / main.CHUNK))
	var n := ceili(TRIEB_R / main.CHUNK)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for i in main.chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if (main.t_state[i] == 1 or trieb_ab.has(i)) and main._flat(pp).distance_to(main.tree_pos(i)) < TRIEB_R:
					out.append(i)
	return out


## Auf Stümpfen in der Nähe wachsen kleine Triebe, langsam größer
func _triebe_setzen(pp: Vector3, z: int) -> void:
	var n := 0
	if z > 0:
		for i in _stuempfe(pp):
			if main.t_state[i] != 1:
				trieb_ab.erase(i)
				continue
			if not trieb_ab.has(i):
				trieb_ab[i] = zeit
			var g := smoothstep(4.0, 45.0, zeit - float(trieb_ab[i]))
			if g <= 0.0:
				continue
			var r: float = main.tree_r(i)
			for k in 1 + main.t_size[i] % 2:
				if n >= TRIEBE:
					break
				var a: float = main.t_rot[i] + k * 2.6
				var p: Vector3 = main.tree_pos(i) + Vector3(cos(a), 0, sin(a)) * r * 0.5 + Vector3(0, minf(0.9, main.tree_h(i) * 0.12) - 0.02, 0)
				triebe.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * g * (0.5 + 0.2 * (i % 3))), p))
				triebe.multimesh.set_instance_color(n, (main.ZONES[maxi(1, main.tree_zone(i))].leaf as Color).lightened(0.15))
				n += 1
	triebe.multimesh.visible_instance_count = n
	if trieb_ab.size() > 400:
		trieb_ab.clear()


# ---------------------------------------------------------------- Der Mega-Baum in der Ferne, Sturm um ihn herum

func _fern_bauen() -> void:
	fern = Node3D.new()
	main.add_child(fern)
	fern_mat = []
	for t in [["res://models/spezial.glb", "MegaStamm", Color(0.42, 0.25, 0.42)], ["res://models/spezial.glb", "MegaKrone", Color(0.52, 0.3, 0.74)], [GLB, "MegaWolken", Color(0.5, 0.5, 0.6)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(t[0], t[1])
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/megafern.gdshader")
		m.set_shader_parameter("farbe", t[2])
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 100.0
		fern.add_child(mi)
		fern_mat.append(m)


const FERN_AB := 150.0       # näher dran sieht man den echten
const FERN_WEIT := 330.0
const FERN_H := 68.0         # echte Höhe


## So hoch steht er im Bild (Höhe durch Abstand): am Camp deutlich über den Bäumen, wächst mit jedem Schritt
func fern_hoehe(ab: float) -> float:
	return 0.6 * pow(FERN_AB / maxf(ab, FERN_AB), 0.32)  # etwas größer als echt, sonst verschwindet er hinter den Kronen


func _fern_bewegen(delta: float, pp: Vector3) -> void:
	var s: Dictionary = main.specials.get(0, {})
	var mp: Vector3 = main.mega_pos()
	var ab: float = main._flat(pp).distance_to(main._flat(mp))
	var da: bool = not s.is_empty() and float(s.hp) > 0.0 and is_instance_valid(s.node) and main.cave_of(pp) < 0
	sturm = move_toward(sturm, (1.0 - smoothstep(170.0, 430.0, ab)) * main.draussen.spaet.dinge[25].sturm_k() if da else 0.0, delta * 0.3)  # Update 165
	blitz = maxf(0.0, blitz - delta * 2.4)
	if not da:
		if fern:
			fern.visible = false
		return
	if fern == null:
		_fern_bauen()
		for mi in s.pivot.find_children("*", "MeshInstance3D", true, false):  # der echte übernimmt erst nah dran
			mi.visibility_range_end = FERN_AB + 8.0
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var weg: Vector3 = main._flat(mp - cam.global_position)
	var d_: float = weg.length()
	fern.visible = d_ > FERN_AB
	if sturm > 0.05:
		_gewitter(delta, mp)
	if not fern.visible:
		return
	var stell := minf(d_, FERN_WEIT)
	fern.global_position = main._flat(cam.global_position) + weg.normalized() * stell
	fern.scale = Vector3.ONE * (fern_hoehe(d_) * stell / FERN_H)
	if takt_i % 3 == 0:
		var luft: Color = main.env_res.fog_light_color
		for m in fern_mat:
			m.set_shader_parameter("luft", luft)
			m.set_shader_parameter("tag", main.licht_hell)
			m.set_shader_parameter("dunst", lerpf(0.12, 0.5, smoothstep(300.0, 1450.0, d_)))
	fern_mat[1].set_shader_parameter("blitz", blitz * 0.5)
	fern_mat[2].set_shader_parameter("blitz", blitz)
	fern.get_child(2).rotation.y = zeit * 0.01


## Wetterleuchten oben in den Wolken. Nichts schlägt ein.
func _gewitter(delta: float, mp: Vector3) -> void:
	blitz_t -= delta
	if blitz_t > 0.0:
		return
	blitz_t = randf_range(9.0, 20.0) if main.draussen.spaet.dinge[25].s() in [0, 5, 6] else randf_range(4.0, 9.0)
	blitz = 1.0
	main.draussen.spaet.dinge[25].blitz()  # Update 165: man sieht ihn oben einschlagen
	main.event_flash = maxf(main.event_flash, 0.16 * sturm)
	var wo: Vector3 = main.local_player.global_position + (mp - main.local_player.global_position).normalized() * 25.0
	get_tree().create_timer(1.4).timeout.connect(func(): main.play_sfx("z_grollen", wo + Vector3(0, 20, 0), 2.0 + 6.0 * sturm, 0.7))


## main._update_daylight, nach zonen.licht: am Mega-Baum wird es dunkler
func licht(_day: float) -> void:
	if sturm <= 0.01 or headless:
		return
	var wut := smoothstep(0.6, 1.0, sturm)  # Update 165: beim Finale richtig dunkel, dann regnet es auch
	main.sun.light_energy *= (1.0 - 0.45 * sturm) * (1.0 - 0.5 * wut)
	main.env_res.ambient_light_energy *= 1.0 - 0.3 * wut
	main.env_res.fog_light_color = main.env_res.fog_light_color.lerp(Color(0.3, 0.27, 0.38) * lerpf(0.35, 1.0, main.licht_hell), 0.6 * sturm)
	main.sky_res.sky_top_color = main.sky_res.sky_top_color.lerp(Color(0.16, 0.15, 0.24), (0.75 + 0.2 * wut) * sturm)
	main.sky_res.sky_horizon_color = main.sky_res.sky_horizon_color.lerp(Color(0.36, 0.32, 0.44), 0.7 * sturm)


# ---------------------------------------------------------------- Lied der Zone: kurz beim Ankommen, dann wieder nur der Wald

func _lied_takt(z: int) -> void:
	zone_t = zone_t + 0.8 if z == zone_z else 0.0
	zone_z = z
	if lied_aufgabe >= 0 and WorkerThreadPool.is_task_completed(lied_aufgabe):
		WorkerThreadPool.wait_for_task_completion(lied_aufgabe)
		lied_aufgabe = -1
		lieder[lied_z] = lied_neu
		if lied_will > 0:
			lied_spielen(lied_will)
	if lied_pl.playing and (z == 0 or main.hg.ton._musik_nah()):  # Camp oder Band: leise ausblenden
		lied_pl.volume_db -= 6.0
		if lied_pl.volume_db < -50.0:
			lied_pl.stop()
		return
	if LIED.has(z) and zone_t > 5.0 and not main.film.an and Time.get_ticks_msec() / 1000.0 - float(lied_t.get(z, -9999.0)) > LIED_WIEDER and not main.hg.ton._musik_nah() and main.world_event == "":
		lied_spielen(z)


func _exit_tree() -> void:
	if lied_aufgabe >= 0:
		WorkerThreadPool.wait_for_task_completion(lied_aufgabe)
		lied_aufgabe = -1


func lied_spielen(z: int) -> void:
	if headless or not LIED.has(z) or float(main.cfg.musik) <= 0.0:
		return
	if not lieder.has(z):
		lied_will = z
		if lied_aufgabe < 0:
			lied_z = z
			lied_aufgabe = WorkerThreadPool.add_task(func(): lied_neu = main._wav(lied_rechnen(lied_z), 22050))
		return
	lied_will = 0
	lied_t[z] = Time.get_ticks_msec() / 1000.0
	lied_pl.stream = lieder[z]
	lied_pl.volume_db = -13.0
	lied_pl.play()


## Melodie mit tiefen Begleittönen, einmal durch, am Ende klingt sie aus
func lied_rechnen(z: int) -> PackedFloat32Array:
	const RATE := 22050
	var l: Array = LIED[z]
	var schritt := 30.0 / float(l[2])  # Achtel
	var mel: String = l[4]
	var s := PackedFloat32Array()
	s.resize(int((mel.length() * schritt + 2.6) * RATE))
	for i in mel.length():
		if mel[i] == "-":
			continue
		var st := int(mel[i])
		var lang := 1
		while i + lang < mel.length() and mel[i + lang] == "-":
			lang += 1
		_note(s, RATE, i * schritt, float(l[0]) * pow(2.0, (float(l[1][st % 5]) + 12.0 * (st / 5)) / 12.0), lang * schritt, str(l[3]), 0.3)
	for i in range(0, mel.length() - 4, 8):  # Begleitung: Grundton und Quinte, zwei Oktaven tiefer
		_note(s, RATE, i * schritt, float(l[0]) * 0.25 * (1.0 if (i / 8) % 2 == 0 else 1.5), 8 * schritt, "zupf", 0.24)
	return s


func _note(s: PackedFloat32Array, rate: int, ab: float, f: float, lang: float, klang: String, vol: float) -> void:
	var n0 := int(ab * rate)
	var dauer: float = {"floete": lang + 0.25, "glocke": 2.4, "zupf": 1.3}.get(klang, 0.8)
	var n := mini(int(dauer * rate), s.size() - n0)
	for i in n:
		var t := float(i) / rate
		var p := TAU * f * t
		var v := 0.0
		match klang:
			"floete":
				v = (sin(p + 0.12 * sin(TAU * 5.0 * t) * minf(1.0, t * 2.0)) + 0.18 * sin(p * 2.0)) * minf(1.0, t * 14.0) * minf(1.0, (dauer - t) * 5.0) * 0.62
			"glocke":
				v = (sin(p) + 0.45 * sin(p * 2.76) * exp(-t * 4.0) + 0.25 * sin(p * 5.4) * exp(-t * 9.0)) * exp(-t * 1.9) * 0.7
			"zupf":
				v = (sin(p) + 0.5 * sin(p * 2.0) * exp(-t * 4.0) + 0.3 * sin(p * 3.0) * exp(-t * 7.0)) * exp(-t * 3.4)
			_:
				v = (sin(p) + 0.4 * sin(p * 4.0) * exp(-t * 16.0)) * exp(-t * 6.0)
		s[n0 + i] += v * vol * minf(1.0, t * 300.0)


# ---------------------------------------------------------------- Zonen-Regel (Host)

func regel_text(z: int) -> String:
	return tr(REGEL[z][0]) if REGEL.has(z) else ""


## Passt dieser Baum zur Regel? e = was der Spieler zuletzt gefällt hat {p, t, g}
func passt(art: String, z: int, groesse: int, p: Vector3, jetzt: float, e: Dictionary) -> bool:
	var erst := not e.has("p")
	match art:
		"immer":
			return true
		"nah":
			return not erst and p.distance_to(e.p) < 9.0
		"weit":
			return erst or p.distance_to(e.p) > 14.0
		"jung":
			return groesse == 0
		"dick":
			return groesse == 2
		"tag":
			return not main.is_night()
		"nacht":
			return main.is_night()
		"schnell":
			return not erst and jetzt - float(e.t) < 18.0
		"ruhe":
			return erst or jetzt - float(e.t) > 12.0
		"wechsel":
			return not erst and groesse != int(e.g)
		"gleich":
			return not erst and groesse == int(e.g)
		"weg":
			return main._on_trail(p, 10.0)
		"abseits":
			return not main._on_trail(p, 22.0)
	return false


## Host, aus funktionen.on_fell: ein Spieler hat Baum idx gefällt
func on_fell(s: int, idx: int) -> void:
	var z: int = main.t_zone[idx]
	if not REGEL.has(z):
		return
	if regel_zaehlen(s, z, main.t_size[idx], main.tree_pos(idx), Time.get_ticks_msec() / 1000.0):
		main._server_spawn_drop(main.tree_pos(idx) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * (main.tree_r(idx) + 1.2), "holz", main.zone_value(z), z)
		bonus_fx.rpc(s, main.tree_pos(idx))


func regel_zaehlen(s: int, z: int, groesse: int, p: Vector3, jetzt: float) -> bool:
	var e: Dictionary = stand.get_or_add(s, {"n": 0, "z": z, "gab": -999.0})
	if int(e.z) != z:
		e.z = z
		e.n = 0
	var ja := passt(REGEL[z][1], z, groesse, p, jetzt, e)
	e.p = p
	e.t = jetzt
	e.g = groesse
	if not ja:
		return false
	e.n += 1
	if int(e.n) < int(REGEL[z][2]) or jetzt - float(e.gab) < REGEL_PAUSE:
		return false
	e.n = 0
	e.gab = jetzt
	return true


@rpc("authority", "call_local", "unreliable")
func bonus_fx(peer: int, p: Vector3) -> void:
	if headless:
		return
	if peer == main._my_id():
		main.float_text(p + Vector3(0, 2.4, 0), "EIN STAMM EXTRA!", Color(1.0, 0.85, 0.35), 64)
		main.play_sfx("funkeln", p, -6.0)
	funkeln(p + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.4))


## Alle, aus main.fell_tree: in den letzten Zonen antwortet der Wald auf jeden Baum
func baum_faellt(idx: int) -> void:
	var z: int = main.t_zone[idx]
	if headless or z < 21 or z > 25 or main.local_player == null or main.local_player.global_position.distance_to(main.tree_pos(idx)) > 40.0:
		return
	var p: Vector3 = main.tree_pos(idx)
	var oben: Vector3 = p + Vector3(0, main.tree_h(idx) * 0.6, 0)
	match z:
		21, 22:
			for k in 3:
				main.hg.laub(oben + Vector3(randf_range(-4, 4), k, randf_range(-4, 4)), WETTER[z][1], 4.0)
		23:
			funkeln(oben, Color(1.0, 0.94, 0.6))
			main.play_sfx("sz_stern", oben, -8.0)
		24:
			for k in 4:
				get_tree().create_timer(0.16 * k).timeout.connect(func(): main.play_sfx("z_kling", p, -6.0, [1.0, 1.26, 1.5, 2.0][k]))
			funkeln(p + Vector3(0, 1.5, 0), Color(0.7, 0.95, 1.0))
		25:
			main.play_sfx("z_grollen", p, -2.0, 0.8)
			main._shake_near(p, 0.12, 25.0)
			blitz = maxf(blitz, 0.6)


# ---------------------------------------------------------------- Prüfen

## Kein Baum ragt in einen Eingang
func pruef_tore() -> Array:
	var f := []
	for z in tor.ART:
		for k in main.TRAILS:
			for c in tor.BAU[tor.ART[z]].p:
				var p: Vector3 = tor.ort(z, k) * Vector3(c[0], 0, c[1])
				for i in main._trees_near(p, float(c[2]) + 4.0):
					if main.tree_pos(i).distance_to(p) < float(c[2]) + main.tree_r(i) - 0.7:
						f.append("wald baum %d im tor %d,%d" % [i, z, k])
	return f


func selbsttest() -> Array:
	var f := []
	for z in range(1, main.MAX_ZONE + 1):
		if not REGEL.has(z) or not WETTER.has(z) or not LIED.has(z):
			f.append("wald zone %d unvollständig" % z)
		if ausguck.ort(z).is_empty() or main.zone_at(ausguck.ort(z).p) != z:
			f.append("wald ausguck %d" % z)
		elif main._trees_near(ausguck.ort(z).p, ausguck.R).any(func(i): return main.tree_pos(i).distance_to(ausguck.ort(z).p) < ausguck.R):
			f.append("wald baum im ausguck %d" % z)
	for z in tor.ART:
		for k in main.TRAILS:
			var x: Transform3D = tor.ort(z, k)
			if absf(main._dist_c(x.origin) - main.ZR[z - 1]) > 2.0:
				f.append("wald tor %d,%d liegt falsch" % [z, k])
			if x.origin.distance_to(main.finale.lantern_pos(z)) < 4.5:
				f.append("wald laterne im tor %d,%d" % [z, k])
	f.append_array(pruef_tore())
	if not main.prog.get("wald", {}).has("b"):
		main.prog["wald"] = {"b": riesen.suchen()}
	riesen.setzen()
	for z in riesen.LEUTE:
		if not riesen.baum.has(z):
			f.append("wald riese %d fehlt" % z)
	# Regel: jeder fünfte in Zone 1, danach Pause
	stand.clear()
	var gab := 0
	for i in 10:
		gab += int(regel_zaehlen(1, 1, 0, Vector3(i, 0, 0), 100.0 + i))
	if gab != 1 or not regel_zaehlen(1, 1, 0, Vector3.ZERO, 200.0):
		f.append("wald regel %d" % gab)
	if passt("nah", 2, 0, Vector3.ZERO, 5.0, {}) or not passt("schnell", 6, 0, Vector3.ZERO, 5.0, {"p": Vector3.ZERO, "t": 1.0, "g": 0}):
		f.append("wald regel passt")
	stand.clear()
	# Ausguck: Host merkt sich gesehene Geheimnisse, meldet sie genau einmal
	var alt: Dictionary = main.prog.get("wald", {}).duplicate(true)
	var uz: int = main.unlocked_zone
	var geld: float = main.money
	var n := [0]
	main.unlocked_zone = main.MAX_ZONE
	ziel("test", "Test", func(): return ausguck.ort(3).p + Vector3(14, 0, 0), func(_p): n[0] += 1)
	ausguck.merken(1, 3)
	ausguck.merken(1, 3)
	if n[0] != 1 or not ausguck.war_gesehen("test"):
		f.append("wald fernrohr %d" % n[0])
	ausguck.ziele.erase("test")
	# Riese: wacht beim ersten Hieb auf, fällt genau einmal
	if riesen.baum.has(4):
		var i4: int = riesen.baum[4]
		main.prog["wald"] = {"b": alt.get("b", {})}
		main.gross_f[i4] = riesen.GROSS
		var pl: Array = riesen.plan(i4)
		if pl.is_empty() or not riesen.ist(i4):
			f.append("wald riese schläft nicht")
		main.stur.stoppt(1, i4, 1.0)
		if main.stur.baum != i4:
			f.append("wald riese wacht nicht auf")
		main.stur.stur_schlaeft()
		riesen.gefallen(i4)
		if riesen.ist(i4) or not riesen.plan(i4).is_empty():
			f.append("wald riese fällt zweimal")
	main.prog["wald"] = alt
	main.unlocked_zone = uz
	main.money = geld
	riesen.setzen()
	if fern_hoehe(1400.0) < 0.25 or fern_hoehe(400.0) <= fern_hoehe(900.0):
		f.append("wald mega fern")
	if lied_rechnen(1).size() < 22050 * 6:
		f.append("wald lied")
	for z in RAST:
		if main.draussen.posten.stufe(z) < 1:
			f.append("wald rastlager %d" % z)
	f.append_array(luecken.selbsttest())
	print("WALDZONEN Fehler: ", f, " Riesen: ", riesen.baum)
	return f


## --wald=TEIL: Kontrollbilder (tore, ausguck, mega, riesen, wetter, rast)
func posen(was: String) -> void:
	main.unlocked_zone = 25
	d.klima.force = "trocken"
	if not main.prog.get("wald", {}).has("b"):
		main.prog["wald"] = {"b": riesen.suchen()}
	riesen.setzen()
	riesen.schneise()
	var bild := func(name: String, p: Vector3, z: Vector3, neig: float, tun := Callable()) -> void:
		main.shot_posen.append([name, func():
			main.day_time = 0.42
			main.world_event = ""
			main._pose(p, z, neig)
			main.build_all_near(p)
			main.zonen.sofort(p)
			if tun.is_valid():
				await tun.call()
			main._pose(p, z, neig)
			await get_tree().create_timer(2.5).timeout
			main._pose(p, z, neig)])
	match was:
		"tore":
			for z in [2, 3, 5, 6, 10, 21, 22, 23, 25]:
				var x: Transform3D = tor.ort(z, 1)
				bild.call("tor_%d" % z, main.zonen._weg_punkt(1, main._eucl_c(x.origin) - (14.0 if z in [3, 5, 6] else 11.0)) + Vector3(0, 0.3, 0), x * Vector3(0, 0, 0), 0.12, func(): main.build_all_near(x.origin))
			var x6: Transform3D = tor.ort(2, 0)
			bild.call("tor_zu", main.zonen._weg_punkt(0, main._eucl_c(x6.origin) - 11.0), x6 * Vector3(0, 0, 0), 0.1, func():
				main.unlocked_zone = 1
				main.built_zone = -1
				main._rebuild_zone_stuff(1)
				await get_tree().create_timer(1.0).timeout)
		"film":
			for t in [1.0, 4.0, 6.2, 8.0, 9.6]:
				main.shot_posen.append(["film_%d" % int(t * 10), func():
					main.day_time = 0.42
					main.unlocked_zone = 5
					main._pose(tor.ort(5, 2) * Vector3(0, 0.3, -8), tor.ort(5, 2).origin, 0.0)
					await get_tree().create_timer(1.0).timeout
					if not main.film.an:
						tor.moment(5)
					main.film.set_process(false)
					main.film.t = t
					main.film._process(0.001)
					await get_tree().create_timer(1.5).timeout
					main.film.set_process(t == 9.6)])
		"ausguck":
			for z in [2, 14]:
				var x: Transform3D = ausguck.xf(z)
				bild.call("ausguck_%d" % z, x * Vector3(4.5, 0.3, -11.0), x * Vector3(0, 0, 0), 0.05)
			for t in [1.6, 4.0, 7.4]:
				main.shot_posen.append(["rohr_%d" % int(t * 10), func():
					var x: Transform3D = ausguck.xf(4)
					main.day_time = 0.42
					main._pose(x * Vector3(0, 3, 0), x * Vector3(0, 3, 5), 0.0)
					await get_tree().create_timer(3.0).timeout
					if not main.film.an:
						ausguck.schauen()
					main.film.set_process(false)
					main.film.t = t
					main.film._process(0.001)
					await get_tree().create_timer(1.5).timeout
					main.film.set_process(true)])
		"mega":
			bild.call("mega_camp", main.CENTER + Vector3(0, 0.2, 0) - (main.mega_pos() - main.CENTER).normalized() * 25.0, main.mega_pos(), 0.12)
			for z in [6, 14, 22]:
				var p: Vector3 = main._at_q(-PI / 2.0, main.ZR[z] - 2.0)
				bild.call("mega_z%d" % z, p + Vector3(0, w_hoch(z), 0), main.mega_pos() + Vector3(0, w_hoch(z), 0), -0.02)
			bild.call("mega_nah", main.mega_pos() + Vector3(20, 25.0, 230), main.mega_pos(), 0.12)
			bild.call("mega_echt", main.mega_pos() + Vector3(10, 0.3, 110), main.mega_pos(), 0.2)
		"riesen":
			for z in riesen.baum:
				var p: Vector3 = riesen.ort(z)
				var v: Vector3 = riesen._zum_weg(p)
				bild.call("riese_%d" % z, p + v * 9.0 + v.cross(Vector3.UP) * 1.5, p, 0.18)
			bild.call("riese_wach", riesen.ort(12) + riesen._zum_weg(riesen.ort(12)) * 9.0, riesen.ort(12), 0.18, func(): main.stur.wecken(riesen.baum[12], 1))
		"rast":
			for z in [5]:
				var x: Transform3D = d.posten.xf(z)
				bild.call("rast_%d" % z, x * Vector3(1.0, 0.4, -10.0), x.origin, 0.0)
			var pst: Vector3 = main.zonen._weg_punkt(2, main.ZR[2] + 12.0)
			bild.call("triebe", pst, pst + Vector3(6, 0, 3), -0.25, func():
				for i in main._trees_near(pst, 14.0):
					main.fell_tree(i, Vector3.RIGHT)
				await get_tree().create_timer(6.0).timeout
				zeit += 100.0)
		"wetter":
			for z in [1, 7, 9, 14, 16, 17, 21, 22, 24, 25]:
				var p: Vector3 = main.zonen._weg_punkt(3, (main.ZR[z - 1] + main.ZR[z]) * 0.5)
				bild.call("wetter_%d" % z, p, main.zonen._weg_punkt(3, (main.ZR[z - 1] + main.ZR[z]) * 0.5 + 15.0), 0.08, func(): await get_tree().create_timer(4.0).timeout)


func w_hoch(z: int) -> float:
	return wipfel(z) + 9.0
