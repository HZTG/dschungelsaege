// Runde 196: Grotten hinter den Wasserfällen. Farbe je Dreieck wie blickfang.gdshader, COLOR.a 0 = leuchtet, 0.8 = Fels: Platten mit Rissen, Moos in weichen Flecken.
// Das Leuchten atmet in Wellen von der Mitte zur Wand; glut dreht es auf (Fest) oder fast aus (Wandbild).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float glut = 1.0;
uniform float takt = 1.0;
uniform float phase = 0.0;
uniform vec3 moos = vec3(0.076, 0.328, 0.107);  // lineare Werte wie COLOR
varying vec3 lp;
varying vec3 ln;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float rausch(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Gewachsener Fels in ganzen Bildpunkten (16 je Meter): unregelmäßige Platten, dunkle Risse, helle Kante, Moos in den Senken
vec3 felsen(vec3 c, vec3 p, float oben) {
	vec3 q = floor(p * 16.0) / 16.0;
	vec2 g = q.xz * 0.62 + 0.55 * vec2(rausch(q * 0.9), rausch(q * 0.9 + 31.0));
	vec2 z = floor(g);
	float d1 = 9.0, d2 = 9.0, nr = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec3 e = vec3(z + vec2(float(x), float(y)), 7.0);
			float d = distance(g, e.xy + 0.15 + 0.7 * vec2(hash(e), hash(e + 5.0)));
			if (d < d1) { d2 = d1; d1 = d; nr = hash(e + 11.0); } else { d2 = min(d2, d); }
		}
	}
	float kante = d2 - d1;
	vec3 platte = c * (0.86 + 0.34 * nr) * (kante < 0.045 ? 0.5 : (kante < 0.11 ? 1.14 : 1.0));
	vec3 o = mix(c * (0.8 + 0.4 * rausch(q * 1.3)), platte, oben);
	float m = rausch(q * vec3(0.42, 0.8, 0.42) + 3.0) * 0.72 + rausch(q * 2.6) * 0.28 + 0.1 * (1.0 - smoothstep(0.0, 0.12, kante)) * oben - 0.12 * max(q.y, 0.0);
	return m > 0.6 ? moos * (m > 0.68 ? 0.85 : 0.6) : o;
}

void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 p = lp + ln * 0.01;
	float m = hash(floor(p * 16.0)) * 0.5 + hash(floor(p * vec3(4.0, 7.0, 4.0)) + 3.0) * 0.5;
	vec3 grund = COLOR.a > 0.6 && COLOR.a < 0.9 ? felsen(COLOR.rgb, p, step(0.7, abs(normalize(ln).y))) : COLOR.rgb;
	vec3 col = pow(grund, vec3(0.78)) * (0.84 + 0.26 * floor(m * 4.0) / 3.0);
	float g = 1.0 - step(0.5, COLOR.a);
	float welle = 0.72 + 0.28 * sin(TIME * 1.4 * takt - length(lp.xz) * 0.7 + phase);
	ALBEDO = mix(col, COLOR.rgb * 0.5, g);
	EMISSION = mix(col * 0.6, COLOR.rgb * glut * welle, g);
}
