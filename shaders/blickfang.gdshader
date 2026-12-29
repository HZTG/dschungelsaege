// Überarbeitung Zonen: Blickfang je Zone (models/blickfang.glb, art/blickfang.py), ein Material für alle.
// Farbe je Dreieck, dazu ein leichtes Pixelmuster (16 je Meter wie Rinde und Laub). COLOR.a 0 = leuchtet.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform float tag = 1.0;
uniform vec4 streif = vec4(0.0);  // w_5: Streifen quer zur Länge (Goldkäfer), a = Stärke
uniform vec4 ton = vec4(0.0);     // w_5: Gegenfarbe zur Zone, a = Stärke
uniform float ton_bis = 99.0;      // nur bis zu dieser Höhe (Zone 22: der Stumpf, die Axt bleibt golden)
uniform vec3 rand = vec3(1.0, 0.95, 0.82);  // Runde 217: im Wintertal bläulich, sonst sieht Schnee gelb aus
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
	float band = step(0.55, fract(lp.z * 0.62 + 0.1)) * smoothstep(0.12, 0.3, COLOR.r - COLOR.b) * streif.a;
	col = mix(col, streif.rgb * (0.86 + 0.24 * m), band);
	col = mix(col, ton.rgb * (0.35 + 1.5 * dot(col, vec3(0.3, 0.59, 0.11))), ton.a * step(lp.y, ton_bis));
	col *= mix(0.72, 1.0, clamp(lp.y / 0.8, 0.0, 1.0));  // Bodenschatten
	float g = 1.0 - step(0.5, COLOR.a);
	col = g > 0.5 ? col : aus_holz(col, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, ln);
	ALBEDO = mix(col, COLOR.rgb, g);
	EMISSION = col * mix(0.05, 0.14, tag) + COLOR.rgb * g * mix(1.9, 1.0, tag) * (0.85 + 0.15 * sin(TIME * 1.6 + lp.y));
	// w_5: heller Lichtrand, damit besondere Dinge sich vom Wald in ihrer eigenen Farbe abheben
	EMISSION += rand * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * mix(0.18, 0.5, tag);
}
