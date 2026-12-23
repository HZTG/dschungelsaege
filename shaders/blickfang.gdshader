// Überarbeitung Zonen: Blickfang je Zone (models/blickfang.glb, art/blickfang.py), ein Material für alle.
// Farbe je Dreieck, dazu ein leichtes Pixelmuster (16 je Meter wie Rinde und Laub). COLOR.a 0 = leuchtet.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform float tag = 1.0;
#include "res://shaders/holzwelt.gdshaderinc"
varying vec3 lp;
varying vec3 ln;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec3 p = lp + ln * 0.01;
	float m = hash(floor(p * 16.0)) * 0.55 + hash(floor(p * vec3(5.0, 8.0, 5.0)) + 3.0) * 0.45;
	vec3 col = pow(COLOR.rgb, vec3(0.78)) * (0.86 + 0.24 * floor(m * 4.0) / 3.0);
	col *= mix(0.72, 1.0, clamp(lp.y / 0.8, 0.0, 1.0));  // Bodenschatten
	float g = 1.0 - step(0.5, COLOR.a);
	col = g > 0.5 ? col : aus_holz(col, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, ln);
	ALBEDO = mix(col, COLOR.rgb, g);
	EMISSION = col * mix(0.05, 0.14, tag) + COLOR.rgb * g * mix(1.9, 1.0, tag) * (0.85 + 0.15 * sin(TIME * 1.6 + lp.y));
}
