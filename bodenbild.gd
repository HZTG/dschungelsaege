extends Node
## Runde 202: Der Boden-Shader (main.GROUND_SHADER) rechnet je Bildpunkt über 60 Zufallswerte und füllt am Handy das halbe Bild. Hier malt derselbe
## Shader den Boden einmal in zwei Bilder: NAH = 256 m rund um die Kamera mit 8 Punkten je Meter (genau das Muster von vorher), wandert Kachel für
## Kachel mit, und FERN = die ganze Welt grob. Der Boden selbst liest dann nur noch einen Bildpunkt.

const N := 2048
const NAH_M := 256.0
const KACHEL := 32.0        # Meter
const FERN_N := 1024
const JE_BILD := 4          # nahe Kacheln je Bild, von den groben eine
const UEBERNEHMEN := ["holzwelt", "nacht", "licht"]
const NEU_BEI := ["lager", "rand_farbe", "abgabe", "ztint", "zpatch", "schnee"]
const SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D nah : filter_nearest, repeat_enable;
uniform sampler2D fern : filter_linear, repeat_disable;
uniform sampler2D licht : filter_linear, repeat_disable, hint_default_black;
uniform vec4 fenster = vec4(0.0);  // so weit ist das nahe Bild fertig: x von, z von, x bis, z bis
uniform vec3 welt;                 // Mitte und Breite des groben Bilds
uniform vec2 camp;
uniform float lager_m = 168.0;
uniform float nacht = 0.0;
#include "res://shaders/holzwelt.gdshaderinc"
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec4 t;
	if (all(greaterThan(wp, fenster.xy)) && all(lessThan(wp, fenster.zw))) {
		t = textureLod(nah, wp / 256.0, 0.0);
		t.rgb *= t.rgb * mix(1.0, t.a * 2.0, smoothstep(0.06, 0.3, length(fwidth(wp))));
	} else {
		t = textureLod(fern, (wp - welt.xy) / welt.z + 0.5, 0.0);
		t.rgb *= t.rgb;
	}
	if (holzwelt.w > 0.0) { t.rgb = aus_holz(t.rgb, vec3(wp.x, 0.0, wp.y), vec3(0.0, 1.0, 0.0)); }
	ALBEDO = t.rgb;
	EMISSION = t.rgb * 0.05;
	if (nacht > 0.01) { EMISSION += t.rgb * vec3(1.0, 0.6, 0.27) * (texture(licht, (wp - camp) / lager_m + 0.5).r * nacht * step(length(wp - camp), lager_m * 0.5)); }
}
"""

## Malt Rechtecke der Welt an ihren Platz im Bild
class Maler extends Node2D:
	var teile: Array = []   # [Rect2 im Bild, Rect2 in der Welt]
	func _draw() -> void:
		for t in teile:
			var b: Rect2 = t[0]
			var w: Rect2 = t[1]
			draw_primitive(PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]), PackedColorArray([Color.WHITE]),
				PackedVector2Array([w.position, Vector2(w.end.x, w.position.y), w.end, Vector2(w.position.x, w.end.y)]))

var main: Node
var boden: MeshInstance3D
var stoff := ShaderMaterial.new()
var bilder: Array = []        # [SubViewport, Maler] nah und fern
var welt_m := 0.0
var offen_nah: Array = []     # Kacheln (Vector2i), die noch zu malen sind
var offen_fern: Array = []
var ab := Vector2i(1 << 20, 0)  # linke obere Kachel des Fensters
var stand: Array = []


func _ready() -> void:
	var quelle: ShaderMaterial = main.boden_mat
	welt_m = boden.mesh.get_aabb().size.x
	for f in 2:
		var sv := SubViewport.new()
		sv.size = Vector2i.ONE * (FERN_N if f else N)
		sv.disable_3d = true
		sv.transparent_bg = true
		sv.gui_disable_input = true
		sv.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
		sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(sv)
		var ma := Maler.new()
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = bild_shader(main.GROUND_SHADER)
		m.set_shader_parameter("mass", welt_m / FERN_N if f else NAH_M / N)
		var inseln := inseln_werte(main)
		for w in inseln:
			m.set_shader_parameter(w, inseln[w])
		ma.material = m
		sv.add_child(ma)
		bilder.append([sv, ma])
		stoff.set_shader_parameter("fern" if f else "nah", sv.get_texture())
	stoff.shader = Shader.new()
	stoff.shader.code = SHADER
	stoff.set_shader_parameter("camp", quelle.get_shader_parameter("camp"))
	stoff.set_shader_parameter("welt", Vector3(main.CENTER.x, main.CENTER.z, welt_m))
	boden.material_override = stoff


## Runde 203: die Wald-Inseln liegen im selben Bild. 6 m Rand, damit das grobe Bild am Ufer nicht den Boden daneben einmischt
static func inseln_werte(main_: Node) -> Dictionary:
	var w := {"insel": PackedVector3Array(), "insel_gras": PackedVector3Array(), "insel_fleck": PackedVector3Array()}
	for isl in main_.INSELN:
		if isl.tex != "":  # der Schnee-Berg hat seinen eigenen Stoff
			var c: Array[Color] = main_.insel_farben(isl)
			w.insel.append(Vector3(isl.pos.x, isl.pos.z, isl.r + 6.0))
			w.insel_gras.append(Vector3(c[0].r, c[0].g, c[0].b))
			w.insel_fleck.append(Vector3(c[1].r, c[1].g, c[1].b))
	return w


static func bild_shader(code: String) -> String:
	return code.replace("shader_type spatial;", "shader_type canvas_item;\n#define BILD").replace("render_mode diffuse_lambert_wrap, specular_disabled;", "render_mode unshaded, blend_disabled;")


func _process(_delta: float) -> void:
	var quelle: ShaderMaterial = main.boden_mat
	for w in UEBERNEHMEN:
		var v = quelle.get_shader_parameter(w)
		if v != null and v != stoff.get_shader_parameter(w):
			stoff.set_shader_parameter(w, v)
	var jetzt := NEU_BEI.map(func(w): return quelle.get_shader_parameter(w))
	if jetzt != stand:  # Straße, Bauplatz oder Farbe hat sich geändert: alles nach und nach neu, das alte Bild bleibt so lange stehen
		stand = jetzt
		for b in bilder:
			for u in quelle.shader.get_shader_uniform_list():
				var v = quelle.get_shader_parameter(u.name)
				if v == null and u.type == TYPE_COLOR:
					v = RenderingServer.shader_get_parameter_default(quelle.shader.get_rid(), u.name)
				if u.type == TYPE_COLOR and v is Color:
					v = v.srgb_to_linear()  # 2D rechnet Farben nicht um, 3D schon
				if v != null:
					b[1].material.set_shader_parameter(u.name, v)
		offen_fern = range(64).map(func(i): return Vector2i(i % 8, i / 8))
		offen_nah = _kacheln(ab) if ab.x != 1 << 20 else []
	var cam := get_viewport().get_camera_3d()
	if cam:
		_wandern(ecke(cam.global_position))
	_malen(bilder[0], offen_nah, JE_BILD, func(k: Vector2i): return [Rect2(Vector2(posmod(k.x, 8), posmod(k.y, 8)) * 256.0, Vector2.ONE * 256.0), Rect2(Vector2(k) * KACHEL, Vector2.ONE * KACHEL)])
	if offen_nah.is_empty() and ab.x != 1 << 20:
		stoff.set_shader_parameter("fenster", _rand(ab))
	var gr := welt_m / 8.0
	_malen(bilder[1], offen_fern, 1, func(k: Vector2i): return [Rect2(Vector2(k) * 128.0, Vector2.ONE * 128.0), Rect2(Vector2(main.CENTER.x, main.CENTER.z) + (Vector2(k) - Vector2.ONE * 4.0) * gr, Vector2.ONE * gr)])


## Linke obere Kachel des Fensters, das um p herum liegt (zur nächsten Kachel-Grenze gerundet)
static func ecke(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / KACHEL) - 4, roundi(p.z / KACHEL) - 4)


static func _kacheln(e: Vector2i) -> Array:
	return range(64).map(func(i): return e + Vector2i(i % 8, i / 8))


static func _rand(e: Vector2i) -> Vector4:
	return Vector4(e.x, e.y, e.x + 8, e.y + 8) * KACHEL


func _wandern(neu: Vector2i) -> void:
	if neu == ab:
		return
	var alt := Rect2i(ab, Vector2i(8, 8))
	var jetzt := Rect2i(neu, Vector2i(8, 8))
	var beide := alt.intersection(jetzt)
	offen_nah = offen_nah.filter(func(k): return jetzt.has_point(k))
	for k in _kacheln(neu):
		if not alt.has_point(k):
			offen_nah.append(k)
	ab = neu
	# bis die neuen Kacheln da sind, gilt nur, was beide Fenster haben. War das alte noch nicht fertig, bleibt es beim kleineren
	var f: Vector4 = stoff.get_shader_parameter("fenster") if stoff.get_shader_parameter("fenster") != null else Vector4.ZERO
	var g := Rect2(Vector2(beide.position) * KACHEL, Vector2(beide.size) * KACHEL).intersection(Rect2(f.x, f.y, f.z - f.x, f.w - f.y))
	stoff.set_shader_parameter("fenster", Vector4(g.position.x, g.position.y, g.end.x, g.end.y))


func _malen(b: Array, offen: Array, je: int, wo: Callable) -> void:
	if offen.is_empty():
		return
	b[1].teile = offen.slice(0, je).map(wo)
	for i in mini(je, offen.size()):
		offen.pop_front()
	b[1].queue_redraw()
	b[0].render_target_update_mode = SubViewport.UPDATE_ONCE


## Selbsttest: Handy-Fassungen da, Umbau des Shaders greift, das Fenster liegt immer um die Kamera
static func pruef(main_: Node, code: String) -> Array:
	var f := []
	for n in ["laub", "rinde", "netz", "unterholz", "himmel"]:  # die billigen Handy-Fassungen
		var h: String = main_.handy_shader(load("res://shaders/%s.gdshader" % n)).code
		if not h.contains(";\n#define HANDY") or not (h.contains("#ifdef HANDY") or h.contains("#ifndef HANDY")):
			f.append("Handy-Fassung fehlt: " + n)
	var gold := StandardMaterial3D.new()
	gold.metallic = 0.8
	main_.metall_handy(gold)
	var einmal := gold.albedo_color
	main_.metall_handy(gold)
	if gold.metallic > 0.2 or gold.albedo_color != einmal or einmal.v < 0.5:
		f.append("Metall am Handy schwarz")
	var s := bild_shader(code)
	if not s.contains("canvas_item") or not s.contains("blend_disabled") or not code.contains("#ifdef BILD"):
		f.append("bodenbild: Shader nicht umgebaut")
	var iw := inseln_werte(main_)
	var halb: float = main_.INSELN.reduce(func(a, i): return maxf(a, maxf(absf(i.pos.x - main_.CENTER.x), absf(i.pos.z - main_.CENTER.z)) + i.r), 0.0)
	if iw.insel.size() != 3 or not s.contains("insel_gras") or iw.insel_gras[0] == iw.insel_gras[1] or halb > main_.boden_breite / 2.0:
		f.append("bodenbild: Inseln nicht im Bild (%d, %.0f m von %.0f m)" % [iw.insel.size(), halb, main_.boden_breite / 2.0])
	for p in [Vector3.ZERO, Vector3(-17, 0, 300.5), Vector3(1400, 5, -900)]:
		var r := _rand(ecke(p))
		if p.x - r.x < 112.0 or r.z - p.x < 112.0 or p.z - r.y < 112.0 or r.w - p.z < 112.0 or _kacheln(ecke(p)).size() != 64:
			f.append("bodenbild: Fenster daneben bei " + str(p))
	return f
