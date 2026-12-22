// v21: Rinde pro Holzart + Jahresringe auf Stuempfen + Kerben beim Hacken + Moos/Glut.
// INSTANCE_CUSTOM: r = Rindenart / 8, g = 1 wenn Stumpf, b = Schaden 0..1 (Kerbe), a = Moos 0..1
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform sampler2D t_furche : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D t_schuppe : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D t_knorrig : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D t_kristall : source_color, filter_nearest_mipmap, repeat_enable;
uniform float scale = 0.5;
uniform bool mob_fade = false; // Handy: Baeume nah an der Kamera ausblenden, damit man die Figur sieht

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 lpos;
varying vec4 cust;
varying float tseed; // Update 57: jeder Stamm leicht anders getoent
varying float gh;    // Update 57: Hoehe ueber dem Stammfuss (dunkler am Boden)
varying float rad; // Update 51: Stammradius in Metern, damit Muster auf dicken Staemmen nicht riesig werden

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	lpos = VERTEX;
	vec3 o = MODEL_MATRIX[3].xyz;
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
	// Kerbe: helles Holz kommt beim Hacken zum Vorschein, waechst um den Stamm herum
	if (cust.b > 0.01 && cust.g < 0.5) {
		float band = step(abs(lpos.y + 0.36), 0.035 + 0.05 * cust.b);
		float around = step(abs(ang), cust.b * 3.1416 + 0.3);
		float k = band * around;
		col = mix(col, vec3(0.92, 0.76, 0.52) * (0.85 + 0.15 * step(0.5, fract(px(lpos.y * 40.0)))), k);
	}
	if (cust.g < 0.5) {
		col *= vec3(0.9 + 0.2 * tseed, 0.92 + 0.14 * fract(tseed * 5.7), 0.9 + 0.16 * fract(tseed * 9.1));
		col *= mix(0.62, 1.0, clamp(gh / 1.6, 0.0, 1.0));  // Bodenschatten am Stammfuss
	}
	ALBEDO = col;
	// Update 87 (Testlauf: Staemme im dichten Wald fast schwarz): etwas Eigenlicht, Rinde bleibt im Schatten lesbar
	EMISSION = emit + col * 0.24;
}
