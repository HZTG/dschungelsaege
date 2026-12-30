// Überarbeitung Zonen: gemalte Rinde je Holzart (textures/rinden.png, art/baum_texturen.py), einmal um den Stamm gewickelt,
// überall 16 Pixel je Meter. Dazu Moos, Bodenschatten, Glut/Funkeln, Jahresringe auf Stümpfen, Kerbe beim Hacken.
// INSTANCE_CUSTOM: r = Rinden-Ebene / 16, g = 1 wenn Stumpf, sonst 0.02..0.48 Richtung der Kerbe, b = Schaden 0..1 (Kerbe), a = Moos 0..1
// Stumpf (Update 168): b und a = zwei Zeichen / 16, was der Baum erlebt hat (jahresringe.gd)
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform sampler2DArray rinden : source_color, filter_nearest_mipmap, repeat_enable;
uniform int mob_fade = 0;      // Handy: 2 = Ansicht von oben: Stämme enden über der Figur (wie laub.gdshader)
const float MOB_WEIT = 15.0;
uniform float tag = 1.0;       // 0 Nacht .. 1 Tag
global uniform float camp_schnee;  // Runde 217: Schneehaube auf den Stümpfen (Camp bis Zone 3)
uniform float ringlicht = 0.0; // Update 214: großer Vollmond, die Jahresringe leuchten (ringnacht.gd)

const float KACHEL = 4.0;      // Meter je Kachel (64 Pixel)

// Überarbeitung C: kippender Baum (hackgefuehl.gd): Muster hängt am Stamm, unten bei schnitt (m) glatt abgetrennt
uniform bool faellt = false;
uniform mat4 ruhe;
uniform float schnitt = 0.0;
uniform vec3 riss = vec3(0.0);  // Update 222, Meisterschlag: x = so hoch reicht der Riss (m), y = Glut, z = Winkel ab der Kerbe
#include "res://shaders/holzwelt.gdshaderinc"
#include "res://shaders/tanz.gdshaderinc"
#include "res://shaders/sturm.gdshaderinc"
varying vec3 kp;   // Kerbe: Punkt in Metern, +x zeigt zum Hackenden, y = Höhe über dem Boden
varying vec3 kv;   // Kerbe: Blickrichtung im selben Raum
#ifdef HANDY  // Runde 202: wie laub.gdshader
varying float stufe_h;
varying flat vec3 ton;
#define JE_BAUM flat
#else
#define JE_BAUM
#endif
varying JE_BAUM float kh;  // Höhe der Kerbe = spätere Stumpfhöhe

varying vec3 lpos;
varying vec3 lnrm;
varying JE_BAUM vec4 cust;
varying JE_BAUM float tseed; // jeder Stamm leicht anders getönt
varying float gh;    // Höhe über dem Stammfuß in Metern
varying JE_BAUM float rad;   // Stammradius in Metern

float zickzack(float y) { return (abs(fract(y * 0.62) - 0.5) - 0.25) * 0.62 + (abs(fract(y * 1.9 + 0.3) - 0.5) - 0.25) * 0.24; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Gleich gebaut wie _farbe() in jahresringe.gd: dr = Abstand zum Ring, dw = Winkel zum Zeichen
vec4 ring_zeichen(int z, float dr, float dw, float r, float w) {
	vec2 p = vec2(dw * r, dr);
	if (z == 1) return vec4(0.2, 0.07, 0.02, abs(dr) < 0.075 && fract(dr * 26.0) < 0.5 ? 0.9 : 0.0);
	if (z == 2) return vec4(0.01, 0.005, 0.004, r > 0.18 && abs(dw * r - 0.24 * (abs(fract(r * 3.2) - 0.5) - 0.25)) < 0.032 ? 1.0 : 0.0);
	if (z == 3) {
		bool hand = length(p / vec2(1.0, 0.9)) < 0.1 || length(p - vec2(0.15, 0.0)) < 0.045;
		for (int f = 0; f < 4; f++) hand = hand || length(p - vec2(-0.12 + float(f) * 0.08, 0.14 - abs(float(f) - 1.5) * 0.02)) < 0.04;
		return vec4(0.05, 0.015, 0.006, hand ? 0.95 : 0.0);
	}
	if (z == 4) return vec4(0.025, 0.014, 0.018, abs(dr) < 0.03 ? 0.95 : 0.0);
	if (z == 5) return vec4(0.07, 0.28, 0.58, abs(dr + 0.012 * sin(w * 16.0)) < 0.04 ? 0.85 : 0.0);
	if (z == 6) return vec4(0.014, 0.006, 0.003, abs(dr) < 0.035 && abs(dw) < 1.1 && fract(dw * 4.0) < 0.45 ? 1.0 : 0.0);
	if (z == 7) {
		vec2 hz = vec2(abs(p.x), p.y + 0.02) / 0.13;
		return vec4(0.58, 0.022, 0.018, length(hz - vec2(0.45, 0.4)) < 0.55 || (hz.y < 0.45 && hz.y > -1.0 && hz.x < (hz.y + 1.0) * 0.72) ? 1.0 : 0.0);
	}
	if (z == 8) return vec4(1.0, 0.72, 0.22, abs(dr) < 0.07 ? 1.0 : 0.0);
	if (z == 9) return vec4(0.02, 0.008, 0.004, dr > -0.12 && abs(dw * r) < (dr + 0.12) * 0.28 ? 1.0 : 0.0);
	return vec4(0.0);
}

void vertex() {
	vec3 gr = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	kh = min(0.9, gr.y * 0.12);
	if (faellt && VERTEX.y < -0.35) {
		VERTEX.xz *= min(1.0, 0.95 / max(length(VERTEX.xz), 0.001));  // Wurzeln bleiben am Stumpf
		VERTEX.y = max(VERTEX.y, schnitt / gr.y - 0.5);
	}
	mat4 lage = faellt ? ruhe : MODEL_MATRIX;
	lpos = VERTEX;
	lnrm = NORMAL;
	tseed = hash(floor(lage[3].xz * 1.7));
	gh = (VERTEX.y + 0.5) * length(lage[1].xyz);
	rad = length(lage[0].xyz);
	cust = INSTANCE_CUSTOM;
#ifdef HANDY
	stufe_h = max(0.0, log2(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) * 32.0 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1])));
	ton = vec3(0.9 + 0.2 * tseed, 0.92 + 0.14 * fract(tseed * 5.7), 0.9 + 0.16 * fract(tseed * 9.1));
#endif
	float ka = (cust.g - 0.02) / 0.46 * TAU - PI;
	vec2 kr = vec2(cos(ka), sin(ka));
	kp = vec3(dot(VERTEX.xz * gr.xz, kr), (VERTEX.y + 0.5) * gr.y, dot(VERTEX.xz * gr.xz, vec2(-kr.y, kr.x)));
	vec3 bl = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	vec3 bm = vec3(dot(bl, MODEL_MATRIX[0].xyz) / gr.x, dot(bl, MODEL_MATRIX[1].xyz) / gr.y, dot(bl, MODEL_MATRIX[2].xyz) / gr.z);
	kv = vec3(dot(bm.xz, kr), bm.y, dot(bm.xz, vec2(-kr.y, kr.x)));
	if ((tanz > 0.001 && !faellt) || sturm.z > 0.001) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 weg = sturm_weg(wp, TIME);
		if (tanz > 0.001 && !faellt) { weg += tanz_weg(wp, MODEL_MATRIX[3].xz); }
		VERTEX += (abs(determinant(mat3(MODEL_MATRIX))) > 1e-6 ? inverse(mat3(MODEL_MATRIX)) : mat3(0.0)) * weg;
	}
}

void fragment() {
#ifndef FERN  // wie laub.gdshader
	if (mob_fade == 2) {
		vec3 wo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 fig = INV_VIEW_MATRIX[3].xyz - INV_VIEW_MATRIX[2].xyz * MOB_WEIT;
		float frei = 1.0 - clamp((distance(wo.xz, fig.xz) - 11.0) / 4.0, 0.0, 1.0);
		if (clamp((wo.y - fig.y - 1.6) / 2.0, 0.0, 1.0) * frei > hash(floor(FRAGCOORD.xy))) {
			discard;
		}
	}
#endif
	int art = int(round(cust.r * 16.0));
	float q = length(lpos.xz);
	float ang = atan(lpos.z, lpos.x);
	float n = max(1.0, round(TAU * rad / KACHEL));   // ganze Kacheln rund um den Stamm: keine Naht
	float u = ang / TAU * n;
	if (abs(dot(normalize(lnrm.xz + 1e-4), lpos.xz / max(q, 1e-3))) < 0.6) {
		u = q * rad / KACHEL;                        // Seitenflächen der Wurzeln
	}
	vec2 uv = vec2(u + tseed * 3.0, -gh / KACHEL + tseed * 7.0);
#ifdef HANDY
	float stufe = stufe_h;
#else
	float stufe = max(0.0, log2(length(VERTEX) * 32.0 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1])));
#endif
	vec4 t = textureLod(rinden, vec3(uv, float(art)), stufe);
	vec3 col = COLOR.rgb * t.rgb;
	vec3 emit = vec3(0.0);
	if (art == 6) {          // Glut atmet in den Fugen
		emit = vec3(1.0, 0.3, 0.04) * t.a * t.a * (0.8 + 0.35 * sin(TIME * 1.3 + gh * 0.8 + tseed * 6.0));
	} else if (art == 7) {   // Kristall: Kanten schimmern
		emit = COLOR.rgb * (0.08 + t.a * 0.35 * (0.6 + 0.4 * sin(TIME * 1.7 + gh * 2.0 + ang * 3.0)));
	} else if (art == 10) {  // Goldadern
		emit = vec3(1.0, 0.72, 0.2) * t.a * 0.35;
	} else if (art == 11) {  // Sternpunkte blinken
		emit = vec3(0.65, 0.8, 1.0) * t.a * (0.9 + 0.7 * sin(TIME * 1.1 + floor(gh * 2.0) * 2.4 + floor(u * 8.0)));
	}
	vec2 px = floor(uv * 64.0);
	if (cust.a > 0.0 && cust.g < 0.5) {      // Moos: weiche Flecken mit Pixelkante, unten dicht, auf der Schattenseite höher
		float hoch = 1.0 - gh / (1.6 + 2.2 * tseed + 1.2 * cos(ang - 2.2));
		if (hoch >= 0.0) {  // weiter oben wächst nie Moos: das teure Rauschen sparen
#ifdef HANDY
			float fl = noise(px / 7.0) * 0.7 + hash(floor(px / 3.0)) * 0.3;
			float hell = hash(floor(px / 2.0) + 5.0) * 0.7 + 0.15;
#else
			float fl = noise(px / 9.0) * 0.62 + noise(px / 3.5) * 0.38;
			float hell = noise(px / 2.2);
#endif
			float m = step(0.72 - 0.62 * clamp(hoch, 0.0, 1.0) * cust.a, fl);
			vec3 moos = mix(vec3(0.13, 0.24, 0.07), vec3(0.34, 0.5, 0.14), floor(hell * 4.0) / 3.0);
			col = mix(col, moos, m);
			emit *= 1.0 - m;
		}
	}
	if (cust.g > 0.5 && lnrm.y > 0.6) {   // Schnittfläche: Jahresringe
		float d = q * (1.0 + 0.05 * sin(ang * 3.0 + tseed * 6.0));
		float r = floor(d * rad * 24.0);
		vec3 h = mix(vec3(0.74, 0.5, 0.27), vec3(0.9, 0.7, 0.43), step(0.4, fract(r * 0.34)));
		for (int nr = 0; nr < 2; nr++) {   // Jahresringe lesen
			int z = int(round((nr == 0 ? cust.b : cust.a) * 16.0));
			if (z > 0) {
				float rr = q / 0.72;
				float dw = mod(ang - (nr == 0 ? 0.9 : -2.0) + PI, TAU) - PI;
				vec4 zf = ring_zeichen(z, rr - (nr == 0 ? 0.5 : 0.74), dw, rr, ang);
				h = mix(h, zf.rgb, zf.a);
			}
		}
		col = mix(h, COLOR.rgb * 0.7, step(0.7, d));
		emit = vec3(0.0);
		if (ringlicht > 0.0 && d < 0.7) {  // jeder zweite Ring leuchtet, dazu läuft eine Welle von innen nach außen
			col *= 1.0 - 0.6 * ringlicht;  // das Holz tritt zurück, dann leuchten die Ringe auch neben einer Fackel
			float welle = fract(d * 1.4 - TIME * 0.3 + tseed);
			emit = mix(vec3(1.0, 0.55, 0.12), vec3(1.0, 0.92, 0.6), welle) * (step(0.4, fract(r * 0.34)) * (0.5 + 1.6 * welle * welle * welle) + 0.12) * ringlicht;
		}
		if (camp_schnee > 0.0 && cust.b + cust.a < 0.02) {  // was der Baum erlebt hat, bleibt lesbar
			vec3 wo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
			float haube = length(lpos.xz + vec2(0.12, 0.1)) + 0.09 * sin(ang * 5.0 + tseed * 9.0);
			col = mix(col, vec3(0.86, 0.92, 1.0) * (0.92 + 0.08 * step(0.5, fract(r * 0.27))), camp_schnee * step(haube, 0.62) * step(distance(wo.xz, vec2(0.0, 270.0)), 200.0));
		}
	}
	// Kerbe: echter Keil im Stamm, zeigt zum Hackenden und wird mit jedem Schlag tiefer. Der Blickstrahl läuft
	// bis zur oberen oder unteren Schnittfläche, dadurch hat sie Tiefe ohne zusätzliche Dreiecke.
	bool kerbe = false;
	if (cust.b > 0.004 && cust.g < 0.5) {
		float R = rad * 0.93;
		float tief = R * (0.2 + 1.15 * cust.b);
		float auf = min(0.62 * tief, min(0.16 + 0.34 * R, kh - 0.12));
		float xe = R - tief;
		float tn = auf / tief;
		float dy = kp.y - kh;
		float lim = (kp.x - xe) * tn;
		float rauh = (hash(floor(vec2(kp.z, kp.y) * 14.0)) - 0.5) * 0.05;  // ausgefranster Rand
		float rand = lim - abs(dy) + rauh;
		if (rand > 0.0) {
			kerbe = true;
			vec3 v = normalize(kv);
			float t1 = (lim - dy) / (v.y - v.x * tn);
			float t2 = (-lim - dy) / (v.y + v.x * tn);
			if (t1 < 0.0) t1 = 1e4;
			if (t2 < 0.0) t2 = 1e4;
			bool unten = t2 < t1;
			vec3 tr = kp + v * min(min(t1, t2), 4.0 * R);
			float ring = step(0.5, fract(floor(length(tr.xz) * 16.0) / 16.0 * 6.0));
			vec3 holz = art == 7 ? mix(vec3(0.82, 0.95, 1.0), COLOR.rgb, 0.3) : mix(vec3(0.95, 0.78, 0.52), COLOR.rgb, 0.16);
			col = holz * mix(1.0, 0.86, ring) * (unten ? 1.12 : 0.66);
			col *= mix(0.5, 1.0, clamp((tr.x - xe) / tief * 1.4, 0.0, 1.0));  // hinten im Keil dunkler
			col = mix(col, holz * 1.15, step(rand, 0.035));  // helle Faserkante
			emit = art == 7 ? holz * 0.2 : (art == 6 ? vec3(1.0, 0.3, 0.04) * (1.0 - clamp((tr.x - xe) / tief * 2.5, 0.0, 1.0)) : vec3(0.0));
		}
	}
	if (faellt && riss.x > 0.0 && !kerbe) {  // Hauptriss und alle 0,8 m ein Ast, abwechselnd links und rechts
		float w = atan(kp.z, kp.x) - riss.z;
		float quer = floor((w - TAU * round(w / TAU)) * rad * 24.0) / 24.0;
		float y = floor(kp.y * 24.0) / 24.0;
		float oben = clamp((riss.x - y) / 2.5, 0.0, 1.0);
		float weit = abs(quer - zickzack(y)) / (0.03 + 0.09 * oben * min(rad, 1.2));
		float nr = floor(y / 0.8);
		float ya = y - nr * 0.8;
		float ast = abs(quer - zickzack(nr * 0.8) - (mod(nr, 2.0) * 2.0 - 1.0) * ya * 0.9) / (0.055 * (1.0 - ya / 0.65) * oben + 0.001);
		weit = min(weit, ya < 0.65 ? ast : 9.0);
		if (weit < 1.0 && y < riss.x) {
			col = vec3(0.05, 0.02, 0.01);
			emit = vec3(1.0, 0.45, 0.08) * 2.2 * riss.y * step(weit, 0.55);
		}
	}
	if (faellt && kp.y < schnitt + 0.02 && lnrm.y < -0.5) {
		col = vec3(0.86, 0.68, 0.45);
	}
	if (cust.g < 0.5 && !kerbe) {
#ifdef HANDY
		col *= ton;
#else
		col *= vec3(0.9 + 0.2 * tseed, 0.92 + 0.14 * fract(tseed * 5.7), 0.9 + 0.16 * fract(tseed * 9.1));
#endif
		col *= mix(0.7, 1.0, clamp(gh / 1.4, 0.0, 1.0));  // Bodenschatten am Stammfuß
	}
	if (holzwelt.w > 0.0) { col = aus_holz(col, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0)); }
	ALBEDO = col;
	EMISSION = emit + col * mix(0.07, 0.2, tag);  // etwas Eigenlicht: Rinde bleibt im Schatten lesbar
}
