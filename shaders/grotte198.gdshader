// Runde 196: Grotten hinter den Wasserfällen. Farbe je Dreieck wie blickfang.gdshader, COLOR.a 0 = leuchtet.
// Das Leuchten atmet in Wellen von der Mitte zur Wand; glut dreht es auf (Fest) oder fast aus (Wandbild).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float glut = 1.0;
uniform float takt = 1.0;
uniform float phase = 0.0;
varying vec3 lp;
varying vec3 ln;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 p = lp + ln * 0.01;
	float m = hash(floor(p * 16.0)) * 0.5 + hash(floor(p * vec3(4.0, 7.0, 4.0)) + 3.0) * 0.5;
	vec3 col = pow(COLOR.rgb, vec3(0.78)) * (0.84 + 0.26 * floor(m * 4.0) / 3.0);
	float g = 1.0 - step(0.5, COLOR.a);
	float welle = 0.72 + 0.28 * sin(TIME * 1.4 * takt - length(lp.xz) * 0.7 + phase);
	ALBEDO = mix(col, COLOR.rgb * 0.5, g);
	EMISSION = mix(col * 0.05, COLOR.rgb * glut * welle, g);
}
