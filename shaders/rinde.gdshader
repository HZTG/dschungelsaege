// v21: Rinde pro Holzart + Jahresringe auf Stuempfen + Kerben beim Hacken + Moos/Glut.
// INSTANCE_CUSTOM: r = Rindenart / 8, g = 1 wenn Stumpf, sonst 0.02..0.48 Richtung der Kerbe, b = Schaden 0..1 (Kerbe), a = Moos 0..1
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform sampler2D t_furche : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D t_schuppe : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D t_knorrig : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D t_kristall : source_color, filter_nearest_mipmap, repeat_enable;
uniform float scale = 0.5;
uniform bool mob_fade = false; // Handy: Baeume nah an der Kamera ausblenden, damit man die Figur sieht

// Überarbeitung C: kippender Baum (hackgefuehl.gd): Muster hängt am Stamm, unten bei schnitt (m) glatt abgetrennt
uniform bool faellt = false;
uniform mat4 ruhe;
uniform float schnitt = 0.0;
varying vec3 kp;   // Kerbe: Punkt in Metern, +x zeigt zum Hackenden, y = Höhe über dem Boden
varying vec3 kv;   // Kerbe: Blickrichtung im selben Raum
varying float kh;  // Höhe der Kerbe = spätere Stumpfhöhe

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 lpos;
varying vec4 cust;
varying float tseed; // Update 57: jeder Stamm leicht anders getoent
varying float gh;    // Update 57: Hoehe ueber dem Stammfuss (dunkler am Boden)
varying float rad; // Update 51: Stammradius in Metern, damit Muster auf dicken Staemmen nicht riesig werden

void vertex() {
	vec3 gr = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	kh = min(0.9, gr.y * 0.12);
	if (faellt && VERTEX.y < -0.35) {
		VERTEX.xz *= min(1.0, 0.95 / max(length(VERTEX.xz), 0.001));  // Wurzeln bleiben am Stumpf
		VERTEX.y = max(VERTEX.y, schnitt / gr.y - 0.5);
	}
	mat4 lage = faellt ? ruhe : MODEL_MATRIX;
	wpos = (lage * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((lage * vec4(NORMAL, 0.0)).xyz);
	lpos = VERTEX;
	vec3 o = lage[3].xyz;
	float ka = (INSTANCE_CUSTOM.g - 0.02) / 0.46 * TAU - PI;
	vec2 kr = vec2(cos(ka), sin(ka));
	kp = vec3(dot(VERTEX.xz * gr.xz, kr), (VERTEX.y + 0.5) * gr.y, dot(VERTEX.xz * gr.xz, vec2(-kr.y, kr.x)));
	vec3 bl = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	vec3 bm = vec3(dot(bl, MODEL_MATRIX[0].xyz) / gr.x, dot(bl, MODEL_MATRIX[1].xyz) / gr.y, dot(bl, MODEL_MATRIX[2].xyz) / gr.z);
	kv = vec3(dot(bm.xz, kr), bm.y, dot(bm.xz, vec2(-kr.y, kr.x)));
	tseed = fract(sin(dot(floor(o.xz * 1.7), vec2(127.1, 311.7))) * 43758.5453);
	gh = (VERTEX.y + 0.5) * length(MODEL_MATRIX[1].xyz);
	cust = INSTANCE_CUSTOM;
	rad = length((MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 0.0)).xyz) / max(length(VERTEX.xz), 0.001);
}

float px(float v) { return floor(v * 16.0) / 16.0; } // Pixel-Raster fuer prozedurale Muster

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec3 tri(sampler2D t, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z;
}

void fragment() {
	if (mob_fade && clamp((length(VERTEX) - 6.0) / 5.0, 0.0, 1.0) < hash(floor(FRAGCOORD.xy))) {
		discard;
	}
	vec3 p = wpos * scale;
	int kind = int(round(cust.r * 8.0));
	float ang = atan(lpos.z, lpos.x);           // -PI..PI um den Stamm
	float arc = ang * rad * length(lpos.xz);    // Bogenlaenge in Metern
	vec3 pat;
	vec3 emit = vec3(0.0);
	if (kind == 1) {          // Bambus: Knoten-Ringe + feine Laengsstreifen
		float ring = step(fract(px(wpos.y * 0.55)), 0.07);
		float stripe = 0.9 + 0.1 * step(0.5, fract(px(arc * 1.6)));
		pat = vec3(stripe * (1.0 - ring * 0.45) + ring * 0.15);
	} else if (kind == 2) {   // Schuppen (Kiefer, Eisenholz, Gold)
		pat = tri(t_schuppe, p * 1.3, wnrm);
	} else if (kind == 3) {   // glatt mit hellen Flecken (Gummibaum, Nebelholz)
		vec2 c = floor(vec2(arc * 2.2, wpos.y * 1.6));
		float f = hash(c);
		pat = vec3(0.82 + 0.18 * step(0.55, f) - 0.12 * step(f, 0.12));
	} else if (kind == 4 || kind == 7) {  // knorrig (Mangrove, Uraltholz) / Glutholz mit leuchtenden Rissen
		pat = tri(t_knorrig, p, wnrm);
		if (kind == 7) {
			float crack = 1.0 - smoothstep(0.42, 0.52, pat.r);
			emit = vec3(1.0, 0.35, 0.05) * crack * (0.8 + 0.4 * sin(TIME * 2.0 + wpos.y));
		}
	} else if (kind == 5) {   // Kristall
		pat = tri(t_kristall, p, wnrm);
		emit = COLOR.rgb * 0.15;
	} else if (kind == 6) {   // Birke (Wolkenholz): weiss mit schwarzen Strichen
		vec2 c = floor(vec2(arc * 5.0, wpos.y * 6.0));
		float dash = step(0.84, hash(c)) * step(0.3, hash(vec2(c.x, floor(wpos.y * 1.5))));
		pat = vec3(1.0 - dash * 0.6 - 0.06 * step(0.5, hash(c + 7.0)));
	} else {                  // Furchen (Standard)
		pat = tri(t_furche, p, wnrm);
	}
	vec3 col = COLOR.rgb * pat;
	// Moos unten am Stamm (feuchte Zonen)
	if (cust.a > 0.0) {
		float h = clamp((-0.15 - lpos.y) * 3.0, 0.0, 1.0);  // nur unten am Stamm
		float m = step(0.5, hash(floor(vec2(arc * 9.0, wpos.y * 9.0))) * h * 1.3) * cust.a;
		col = mix(col, vec3(0.28, 0.55, 0.18) * (0.8 + 0.2 * pat.r), m);
	}
	// Jahresringe auf der Schnittflaeche (Stumpf, Deckel zeigt nach oben)
	if (cust.g > 0.5 && wnrm.y > 0.6) {
		float d = length(lpos.xz) * 2.0;
		float rings = step(0.5, fract(px(d) * 5.0));
		col = mix(vec3(0.86, 0.68, 0.45), vec3(0.7, 0.5, 0.3), rings) * (1.0 - 0.25 * step(0.92, d));
		emit = vec3(0.0);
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
			vec3 q = kp + v * min(min(t1, t2), 4.0 * R);
			float ring = step(0.5, fract(px(length(q.xz) * 1.0) * 6.0));
			vec3 holz = mix(vec3(0.95, 0.78, 0.52), COLOR.rgb, kind == 5 ? 0.6 : 0.16);
			col = holz * mix(1.0, 0.86, ring) * (unten ? 1.12 : 0.66);
			col *= mix(0.5, 1.0, clamp((q.x - xe) / tief * 1.4, 0.0, 1.0));  // hinten im Keil dunkler
			col = mix(col, holz * 1.15, step(rand, 0.035));  // helle Faserkante
			emit = kind == 5 ? holz * 0.2 : (kind == 7 ? vec3(1.0, 0.3, 0.04) * (1.0 - clamp((q.x - xe) / tief * 2.5, 0.0, 1.0)) : vec3(0.0));
		}
	}
	if (faellt && kp.y < schnitt + 0.02 && wnrm.y < -0.5) {
		col = vec3(0.86, 0.68, 0.45);
	}
	if (cust.g < 0.5 && !kerbe) {
		col *= vec3(0.9 + 0.2 * tseed, 0.92 + 0.14 * fract(tseed * 5.7), 0.9 + 0.16 * fract(tseed * 9.1));
		col *= mix(0.62, 1.0, clamp(gh / 1.6, 0.0, 1.0));  // Bodenschatten am Stammfuss
	}
	ALBEDO = col;
	// Update 87 (Testlauf: Staemme im dichten Wald fast schwarz): etwas Eigenlicht, Rinde bleibt im Schatten lesbar
	EMISSION = emit + col * 0.24;
}
