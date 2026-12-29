// Baumkronen wiegen im Wind (Böen laufen als Welle durch den Wald), jede Krone etwas anders gefärbt, manche blühen.
// Überarbeitung Zonen: gemalte Blätter je Zone (textures/laube.png, art/baum_texturen.py), weiches Licht statt harter
// Facetten, Sonne scheint durch, leuchtende Teile (Vertex-Alpha 0: Pilzlamellen, Sterne).
// INSTANCE_CUSTOM: r = Laub-Ebene / 8, g = Leuchten (-1 = Schnee auf den Zweigen), b = Blüten 0..1, a = Farbton der Blüten
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled;

uniform sampler2DArray laube : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);  // Jahreszeit
uniform float wind = 1.0;       // 0 = windstill, >1 = Sturm
uniform float tag = 1.0;
global uniform float camp_schnee;  // Runde 217: im Winter liegt auch auf den Bäumen rund ums Camp Schnee
#include "res://shaders/holzwelt.gdshaderinc"
#include "res://shaders/tanz.gdshaderinc"
#include "res://shaders/sturm.gdshaderinc"
uniform int mob_fade = 3;       // 1 = Laub direkt vor der Kamera durchsichtig, 3 = Kamera hinter der Figur: bis zur Figur durchsichtig, Handy: 2 = Ansicht von oben: über der Figur ist der Wald offen

const float KACHEL = 4.0;
const float MOB_WEIT = 15.0;

uniform bool faellt = false;  // Überarbeitung C: kippender Baum, Muster hängt an der Krone (ruhe = Lage beim Stehen)
uniform mat4 ruhe;

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 rund;
varying vec4 cust;
varying float seed;
varying float winter;
#ifdef HANDY  // Runde 202 (handytempo.gd): was je Baum oder je Ecke gleich ist, rechnet am Handy die Ecke und nicht jeder Bildpunkt
varying vec3 grund;
varying vec4 bluete;   // Farbe, a = Menge
varying vec3 rand;     // x = Leuchten der Leucht-Teile, y = Leuchten im Blatt, z = Schnee
varying vec3 flach_n;
#endif

// Jahreszeit je Laub (h = INSTANCE_CUSTOM): Bambus, Farn und Banane (Ebene 2) werden höchstens grüngelb, nie orange.
// Nadeln (Ebene 1) färben sich kaum. Leuchtende Bäume (Kristall, Mondpilz, Glut, Stern) kennen keinen Herbst, sie behalten ihre Farbe.
vec3 jahr(vec4 h) {
	vec3 j = h.g > 0.01 ? vec3(1.0) : tint.rgb;
	if (abs(h.r - 0.125) < 0.05) { j = mix(j, vec3(1.0), 0.75); }
	if (abs(h.r - 0.25) < 0.05) { j.r = min(j.r, j.g * 1.3); }
	return j;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	vec3 origin = faellt ? ruhe[3].xyz : MODEL_MATRIX[3].xyz;
	seed = hash(floor(origin.xz * 1.7));
	cust = INSTANCE_CUSTOM;
	winter = camp_schnee * step(distance(origin.xz, vec2(0.0, 270.0)), 150.0 + 60.0 * seed);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float weit = clamp(length(VERTEX) - 0.25, 0.0, 1.0);  // am Stamm fest, außen beweglich
	float gust = 0.55 + 0.45 * sin(TIME * 0.45 - origin.x * 0.018 - origin.z * 0.011);
	float sway = sin(TIME * (1.1 + seed * 0.4) + seed * TAU) * 0.22 * gust;
	float flutter = sin(TIME * 5.0 + w.x * 1.3 + w.y * 2.1 + w.z * 1.7) * 0.045;
	vec3 off = vec3(sway + flutter, flutter * 0.6, sway * 0.6 - flutter) * wind * weit;
	if (tanz > 0.001 && !faellt) {
		off += tanz_weg(w, origin.xz);
	}
	if (sturm.z > 0.001) {
		off += sturm_weg(w, TIME) + vec3(sturm.x, -0.1, sturm.y) * (0.16 + 0.1 * sin(TIME * 7.0 + seed * TAU + w.y)) * sturm.z * weit;
	}
	mat3 lage = mat3(MODEL_MATRIX);
	if (abs(determinant(lage)) > 1e-6) { // auf fast nichts geschrumpft: Teilen durch 0 zieht auf dem Handy riesige Flächen
		VERTEX += inverse(lage) * off;
	}
	wpos = faellt ? (ruhe * vec4(VERTEX, 1.0)).xyz : w;
	wnrm = normalize(((faellt ? ruhe : MODEL_MATRIX) * vec4(NORMAL, 0.0)).xyz);
	rund = normalize(vec3(VERTEX.x, VERTEX.y + 0.35, VERTEX.z));
#ifdef HANDY
	float leer = step(cust.g, -0.5);
	grund = COLOR.rgb * mix(vec3(1.0), jahr(cust), step(0.5, COLOR.a) * (1.0 - leer)) * vec3(0.92 + 0.16 * seed, 0.95 + 0.1 * fract(seed * 7.3), 0.9 + 0.12 * fract(seed * 3.1));
	bluete.rgb = cust.b > 0.0 ? 0.62 + 0.38 * cos(TAU * (cust.a + vec3(0.0, 0.33, 0.67))) : mix(vec3(1.0, 0.62, 0.78), vec3(1.0, 0.95, 0.9), step(0.95, seed));
	bluete.a = max(cust.b, step(0.9, seed) * step(cust.r, 0.01));
	rand = vec3((1.0 - step(0.5, COLOR.a)) * max(cust.g, 0.0) * mix(1.5, 0.5, tag), max(cust.g, 0.0) * 0.6 * step(0.8, cust.r), max(leer, winter));
	flach_n = (VIEW_MATRIX * vec4(wnrm, 0.0)).xyz;
	rund = (VIEW_MATRIX * vec4(rund, 0.0)).xyz;
#endif
}

void fragment() {
#ifndef FERN  // ferne Bäume am Handy (handytempo.gd): ohne discard spart sich der Grafikchip alles Verdeckte
	if (mob_fade % 2 == 1 && clamp((length(VERTEX) - (mob_fade == 3 ? 3.6 : 1.5)) / 2.0, 0.0, 1.0) < hash(floor(FRAGCOORD.xy))) {
		discard;
	}
	if (mob_fade == 2) {
		vec3 fig = INV_VIEW_MATRIX[3].xyz - INV_VIEW_MATRIX[2].xyz * MOB_WEIT;  // die Kamera schaut immer auf die Figur (player.MOB_DIST)
		if (clamp((distance(wpos.xz, fig.xz) - 11.0) / 4.0, 0.0, 1.0) < hash(floor(FRAGCOORD.xy)) && wpos.y > fig.y - 0.6) {
			discard;
		}
	}
#endif
#ifdef HANDY
	float seite = FRONT_FACING ? 1.0 : -1.0;
	vec3 a = abs(wnrm);
	vec2 uv = a.y > max(a.x, a.z) ? wpos.xz : (a.x > a.z ? vec2(wpos.z, -wpos.y) : vec2(wpos.x, -wpos.y));
	vec4 t = texture(laube, vec3(uv / KACHEL + seed, round(cust.r * 8.0)));
	vec3 base = grund;
	vec3 col = base * t.rgb * (0.97 + 0.15 * wnrm.y * seite);
	col = t.a * bluete.a >= 0.5 ? bluete.rgb * (0.55 + 0.45 * t.r) : col;
	if (rand.z > 0.5 && wnrm.y * seite + (hash(floor(uv * 3.0)) - 0.5) * 0.5 > 0.42) { col = vec3(0.93, 0.96, 1.0) * (0.86 + 0.14 * t.r); }
	if (holzwelt.w > 0.0) {
		col = aus_holz(col, wpos, wnrm);
		base = aus_holz(base, wpos, wnrm);
	}
	ALBEDO = col;
	NORMAL = normalize(mix(flach_n * seite, rund, 0.55));
	BACKLIGHT = base * 0.45;
	EMISSION = col * mix(0.04, 0.16, tag) + base * (rand.x + t.a * rand.y);
#else
	vec3 n = normalize(wnrm) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 a = abs(n);
	vec2 uv = a.y > max(a.x, a.z) ? wpos.xz : (a.x > a.z ? vec2(wpos.z, -wpos.y) : vec2(wpos.x, -wpos.y));
	vec4 t = texture(laube, vec3(uv / KACHEL + seed, round(cust.r * 8.0)));
	float schnee = step(cust.g, -0.5);
	vec3 base = COLOR.rgb * mix(vec3(1.0), jahr(cust), step(0.5, COLOR.a) * (1.0 - schnee));
	base *= vec3(0.92 + 0.16 * seed, 0.95 + 0.1 * fract(seed * 7.3), 0.9 + 0.12 * fract(seed * 3.1));
	vec3 col = base * t.rgb * mix(0.82, 1.12, clamp(n.y * 0.5 + 0.5, 0.0, 1.0));
	// Blüten sitzen auf der Maske der Kachel: Blüten-Zonen immer, sonst nur einzelne Bäume
	float bl = max(cust.b, step(0.9, seed) * step(cust.r, 0.01));
	vec3 bf = cust.b > 0.0 ? 0.62 + 0.38 * cos(TAU * (cust.a + vec3(0.0, 0.33, 0.67))) : mix(vec3(1.0, 0.62, 0.78), vec3(1.0, 0.95, 0.9), step(0.95, seed));
	col = mix(col, bf * (0.55 + 0.45 * t.r), step(0.5, t.a * bl));
	col = mix(col, vec3(0.93, 0.96, 1.0) * (0.86 + 0.14 * t.r), max(schnee, winter) * step(0.42, n.y + (hash(floor(uv * 3.0)) - 0.5) * 0.5));
	col = aus_holz(col, wpos, n);
	ALBEDO = col;
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(n, rund, 0.55), 0.0)).xyz);
	base = aus_holz(base, wpos, n);
	BACKLIGHT = base * 0.45;  // Licht scheint durch die Blätter
	float leucht = 1.0 - step(0.5, COLOR.a);
	EMISSION = col * mix(0.04, 0.16, tag) + base * (leucht * max(cust.g, 0.0) * mix(1.5, 0.5, tag)) + base * t.a * max(cust.g, 0.0) * 0.6 * step(0.8, cust.r);
#endif
}
