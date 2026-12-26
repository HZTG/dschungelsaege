extends Node3D
## w_4: Mehr Leben im Schnee der Winterinsel: Hügel zum Drüberlaufen, kleine Hütten mit Licht und Rauch,
## bläuliche Schatten unter den Bäumen (auch am Handy ohne echte Schatten) und Spuren von Stiefeln, Pinguinen und dir.
## insel_ort.gd baut das auf und hält HUEGEL und HUETTEN von Bäumen frei.

const HUEGEL := [[Vector3(-12, 0, -13), 6.6, 1.9], [Vector3(16, 0, -30), 6.0, 1.7], [Vector3(21, 0, 25), 6.6, 2.0], [Vector3(-29, 0, -21), 5.4, 1.5]]
const HUETTEN := [[Vector3(30, 0, -20), 0.66], [Vector3(-38, 0, -5), 0.6], [Vector3(33, 0, 21), 0.62]]
const TRITTE := 90          # so viele frische Fußstapfen bleiben liegen
const SCHRITT := 0.62
const SCHNEE := """shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 ort;
#ifdef HANDY  // Runde 203: dieselben Mulden mit 4 Bildpunkten statt 10 Zufallswerten je Bildpunkt
uniform sampler2D rausch : filter_linear, repeat_enable;
float zufall(vec2 p) { return textureLod(rausch, (p + 0.5) / 256.0, 0.0).r; }
float weich(vec2 p) {
	vec2 f = fract(p);
	return textureLod(rausch, (floor(p) + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}
#else
float zufall(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float weich(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(zufall(i), zufall(i + vec2(1, 0)), f.x), mix(zufall(i + vec2(0, 1)), zufall(i + vec2(1, 1)), f.x), f.y);
}
#endif
void vertex() { ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = floor(ort.xz * 8.0) / 8.0;  // Pixel wie überall im Spiel
	float n = weich(p * vec2(0.13, 0.22)) * 0.65 + weich(p * vec2(0.5, 0.8) + 7.0) * 0.35;  // vom Wind längs gezogene Mulden
	vec3 c = mix(vec3(0.42, 0.55, 0.8), vec3(0.6, 0.72, 0.9), smoothstep(0.3, 0.36, n));
	c = mix(c, vec3(0.74, 0.83, 0.94), smoothstep(0.46, 0.52, n));
	c *= 0.96 + 0.06 * zufall(p * 8.0);
	c += step(0.9985, zufall(p * 8.0 + 3.0)) * 0.5;  // einzelne Glitzerpunkte
	ALBEDO = c;
	ROUGHNESS = 0.95;
}"""

var ort: Node               # insel_ort.gd
var main: Node
var tritte: MultiMeshInstance3D
var tritt_i := 0
var letzter := {}           # peer -> [Ort, linker Fuß]


static func frei() -> Array:
	return HUEGEL.map(func(h): return [h[0], h[1] + 0.8]) + HUETTEN.map(func(h): return [h[0], 4.4])


## Höhe vom Schnee an einer Stelle (Insel-lokal)
static func hoehe(p: Vector3) -> float:
	for h in HUEGEL:
		var d := Vector2(p.x - h[0].x, p.z - h[0].z).length()
		if d < h[1]:
			var r: float = _kugel(h)
			return sqrt(r * r - d * d) - (r - h[2])
	return 0.0


static func _kugel(h: Array) -> float:
	return (h[1] * h[1] + h[2] * h[2]) / (2.0 * h[2])


func errichten() -> void:
	for h in HUEGEL:
		var s := SphereShape3D.new()
		s.radius = _kugel(h)
		ort.insel.form(s, h[0] + Vector3(0, h[2] - s.radius, 0), self)
	for h in HUETTEN:
		var ry := atan2(h[0].x, h[0].z)  # die Tür schaut zur Mitte
		ort.insel.kiste(Vector3(5.6, 5.0, 4.8) * h[1], h[0] + Vector3(0, 2.5 * h[1], 0), self, ry)
	if DisplayServer.get_name() == "headless":
		return
	var stoff := ShaderMaterial.new()
	stoff.shader = Shader.new()
	stoff.shader.code = SCHNEE
	if main.mobile:
		stoff.shader = main.handy_shader(stoff.shader)
		stoff.set_shader_parameter("rausch", ImageTexture.create_from_image(_rauschen()))
	for h in HUEGEL:
		var mi := MeshInstance3D.new()
		mi.mesh = _kuppe(h)
		mi.material_override = stoff
		mi.position = h[0]
		add_child(mi)
	for h in HUETTEN:
		_huette(h[0], h[1], atan2(h[0].x, h[0].z))
	_schatten()
	_alte_spuren()
	tritte = _flecken(TRITTE, _tritt_form(), Color(0.3, 0.42, 0.68, 0.75))
	for i in TRITTE:
		tritte.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -50, 0)))
	stoff_fuer_boden = stoff


var stoff_fuer_boden: ShaderMaterial


## 256 x 256 Zufallswerte, fein genug für die seltenen Glitzerpunkte (0,9985)
static func _rauschen() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var werte := PackedFloat32Array()
	werte.resize(256 * 256)
	for i in werte.size():
		werte[i] = rng.randf()
	var im := Image.create_from_data(256, 256, false, Image.FORMAT_RF, werte.to_byte_array())
	im.convert(Image.FORMAT_RH)  # RF kann nicht jeder Handy-Grafikchip weich lesen
	return im


func _kuppe(h: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGE := 5
	const TEILE := 18
	for k in RINGE:
		for i in TEILE:
			var e := []
			for v in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i + 1]]:
				var a: float = v[1] * TAU / TEILE
				var d: float = h[1] * v[0] / RINGE
				e.append(Vector3(cos(a) * d, hoehe(h[0] + Vector3(d * 0.999, 0, 0)) - (0.1 if v[0] == RINGE else 0.0), sin(a) * d))
			for q in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(e[q])
	st.generate_normals()
	return st.commit()


func _huette(p: Vector3, gr: float, ry: float) -> void:
	ort.insel.teil("Huette", self, p, ry, gr)
	ort._licht(p + Basis(Vector3.UP, ry) * Vector3(0.6, 1.3, -2.4), Color(1, 0.72, 0.38), 6.0, 1.5, self)
	var r: CPUParticles3D = main.Rauch.neu(Color(0.85, 0.88, 0.95, 0.6), 10, 5.0, 1.3, 1.1, 0.15)
	r.position = p + Basis(Vector3.UP, ry) * Vector3(1.0, 4.4, 0.5) * gr
	r.visibility_range_end = 90.0
	add_child(r)


## Flache Flecken auf dem Schnee, alle in einem Netz
func _flecken(n: int, form: Mesh, c: Color) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.mesh = form
	mi.multimesh.instance_count = n
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 60.0
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)
	return mi


## Runder Fleck, außen durchsichtig
func _rund(weich: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		for v in [Vector3.ZERO, Vector3(cos(i * TAU / 12.0), 0, sin(i * TAU / 12.0)), Vector3(cos((i + 1) * TAU / 12.0), 0, sin((i + 1) * TAU / 12.0))]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(1, 1, 1, 0.0 if weich and v != Vector3.ZERO else 1.0))
			st.add_vertex(v)
	return st.commit()


func _tritt_form() -> ArrayMesh:
	return _rund(false)


func _schatten() -> void:
	var s := _flecken(ort.baeume.size() + HUETTEN.size() + 1, _rund(true), Color(0.2, 0.32, 0.62, 0.95 if main.mobile else 0.75))
	var n := 0
	var wo: Array = ort.baeume.map(func(b): return [b.p, 6.0 if b.art == 2 else 2.9 * b.gr]) + HUETTEN.map(func(h): return [h[0], 5.6 * h[1]]) + [[ort.HUETTE, 5.4]]
	for w in wo:
		var b := Basis(Vector3.UP, -0.7) * Basis.from_scale(Vector3(w[1] * 1.45, 1, w[1]))
		s.multimesh.set_instance_transform(n, Transform3D(b, w[0] + Vector3(w[1] * 0.5, 0.05 + 0.002 * (n % 5), w[1] * 0.4)))
		n += 1


## Wer hier schon alles gelaufen ist: Stiefel von Hütte zu Hütte, Pinguine rund um den Teich
func _alte_spuren() -> void:
	var l: Array = []
	for weg in [[Vector3(0.8, 0, 34), ort.HUETTE + Vector3(3.5, 0, 5)], [Vector3(-2, 0, 14), HUETTEN[1][0]], [Vector3(9, 0, 14), HUETTEN[2][0]], [Vector3(14, 0, -5), HUETTEN[0][0]], [HUETTEN[0][0], HUEGEL[1][0]], [HUETTEN[2][0], HUEGEL[2][0]]]:
		var v: Vector3 = weg[1] - weg[0]
		var quer := v.normalized().cross(Vector3.UP)
		var n := int(v.length() / 0.75)
		for k in range(0, n - 3):
			var p: Vector3 = weg[0] + v * k / n + quer * (sin(k * 0.23) * 1.3 + (0.17 if k % 2 else -0.17))
			l.append(_tritt(p, v, 1.0))
	for q in 5:
		for k in 26:
			var a := q * 1.3 + k * 0.055
			var p: Vector3 = ort.TEICH + Vector3(cos(a), 0, sin(a)) * (7.4 + q * 0.9 + 0.1 * (k % 2))
			l.append(_tritt(p, Vector3(-sin(a), 0, cos(a)), 0.55))
	l = l.filter(func(t): return ort.baeume.all(func(b): return b.p.distance_to(t.origin) > b.r + 0.3))
	var mm := _flecken(l.size(), _tritt_form(), Color(0.32, 0.45, 0.72, 0.7)).multimesh
	for i in l.size():
		mm.set_instance_transform(i, l[i])


func _tritt(p: Vector3, richtung: Vector3, gr: float) -> Transform3D:
	var b := Basis(Vector3.UP, atan2(richtung.x, richtung.z)) * Basis.from_scale(Vector3(0.1, 1, 0.2) * gr)
	return Transform3D(b, Vector3(p.x, hoehe(p) + 0.045, p.z))


## Frische Fußstapfen hinter jedem, der hier läuft
func _process(_delta: float) -> void:
	if tritte == null or main.players_node == null:
		return
	for pl in main.players_node.get_children():
		var p: Vector3 = pl.global_position - ort.M
		var alt: Array = letzter.get(pl.peer_id, [p, false])
		var v: Vector3 = main._flat(p - alt[0])
		if v.length() < SCHRITT and letzter.has(pl.peer_id):
			continue
		letzter[pl.peer_id] = [p, not alt[1]]
		if v.length() > 3.0 or Vector2(p.x, p.z).length() > ort.R - 2.0 or absf(p.y - hoehe(p)) > 0.4 or ort.TEICH.distance_to(main._flat(p)) < 6.8:
			continue  # Sprung, Steg, Luft oder Eis
		tritte.multimesh.set_instance_transform(tritt_i, _tritt(p + v.normalized().cross(Vector3.UP) * (0.16 if alt[1] else -0.16), v, 1.0))
		tritt_i = (tritt_i + 1) % TRITTE


func selbsttest() -> Array:
	var f := []
	for h in HUEGEL:
		if absf(hoehe(h[0]) - h[2]) > 0.01 or hoehe(h[0] + Vector3(h[1] + 0.1, 0, 0)) != 0.0:
			f.append("inselschnee: Hügel hat die falsche Höhe")
	for b in ort.baeume:
		for e in frei():
			if b.p.distance_to(e[0]) < e[1]:
				f.append("inselschnee: Baum steht auf %s" % e[0])
	return f
