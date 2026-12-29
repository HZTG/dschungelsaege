// Überarbeitung Zonen: ein Material für das ganze Unterholz (models/unterholz.glb, art/unterholz.py) und die Blumenwiesen.
// COLOR.a: 1 = eigene Farbe, 0.5 = Farbe des Exemplars (INSTANCE_CUSTOM.rgb), 0 = leuchtet in dieser Farbe (Stärke INSTANCE_CUSTOM.a)
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform float tag = 1.0;
global uniform float camp_schnee;  // Runde 217: weiße Spitzen im Winter
#include "res://shaders/holzwelt.gdshaderinc"
uniform vec4 frei = vec4(0.0);  // Update 165: hier steht gerade ein großer Moment (xy = Mitte, z = Radius), das Gras macht Platz
uniform float wind = 1.0;
uniform vec4 sturm = vec4(0.0);  // Runde 212: xy = Windrichtung, z = Stärke (unwetter.gd)
varying vec3 farbe;
varying vec3 glanz;
varying vec3 ln;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	vec3 ex = pow(INSTANCE_CUSTOM.rgb, vec3(1.6));
	farbe = COLOR.a > 0.75 ? COLOR.rgb : COLOR.rgb * ex;
	glanz = COLOR.a < 0.25 ? farbe * INSTANCE_CUSTOM.a : vec3(0.0);
	vec3 o = MODEL_MATRIX[3].xyz;
	farbe *= 0.9 + 0.2 * hash(floor(o.xz * 3.0));
	farbe = mix(farbe, vec3(0.8, 0.88, 0.98), camp_schnee * smoothstep(0.12, 0.6, VERTEX.y) * 0.8 * step(distance(o.xz, vec2(0.0, 270.0)), 150.0 + 50.0 * hash(floor(o.xz * 0.25))));
	float h = clamp(VERTEX.y, 0.0, 1.6);
	h *= h * step(COLOR.a, 0.75);                     // Stein und Holz stehen still
	VERTEX.x += sin(TIME * 1.5 + o.x * 0.3 + o.z * 0.22) * 0.12 * h * wind;
	VERTEX.z += cos(TIME * 1.1 + o.x * 0.21) * 0.07 * h * wind;
	if (sturm.z > 0.001) {  // im Sturm legt sich alles in den Wind, Böen laufen als Welle durch
		float leg = clamp(VERTEX.y, 0.0, 1.6) * step(COLOR.a, 0.75) * sturm.z * (0.42 + 0.26 * sin(TIME * 2.6 - dot(o.xz, sturm.xy) * 0.35) + 0.07 * sin(TIME * 9.0 + o.x * 3.0));
		vec3 zug = vec3(sturm.x, 0.0, sturm.y) * leg * length(MODEL_MATRIX[1].xyz);
		VERTEX += (vec4(zug, 0.0) * MODEL_MATRIX).xyz / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
		VERTEX.y -= leg * 0.3;
	}
	if (distance(o.xz, frei.xy) < frei.z) {
		VERTEX = vec3(0.0, -3.0, 0.0);
	}
#ifdef HANDY
	if (distance(o + vec3(0.0, 0.3, 0.0), CAMERA_POSITION_WORLD) < 1.4) {
		VERTEX = vec3(0.0, -3.0, 0.0);
	}
#endif
	ln = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
#ifndef HANDY  // ohne discard spart sich der Grafikchip alles Verdeckte, am Handy ist das Gras vor der Kamera schon weggelassen (vertex)
	if (clamp((length(VERTEX) - 0.7) / 1.1, 0.0, 1.0) < hash(floor(FRAGCOORD.xy))) {
		discard;  // keine Kollision: direkt vor der Kamera sieht man durch
	}
#endif
	vec3 n = ln * (FRONT_FACING ? 1.0 : -1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(n, vec3(0.0, 1.0, 0.0), 0.6), 0.0)).xyz);  // weiches Licht von oben
	vec3 f = farbe;
	if (holzwelt.w > 0.0) { f = aus_holz(farbe, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, n); }
	ALBEDO = f;
	BACKLIGHT = f * 0.3;
	EMISSION = glanz * mix(2.2, 0.9, tag) + f * mix(0.03, 0.12, tag);
}
