// Runde 212: Regen, Spritzer am Boden und fliegende Blätter (unwetter.gd). Ein einziges Netz, ein Zeichen-Aufruf, alles bewegt die Grafikkarte.
// Je Tropfen ein Viereck: VERTEX = Zufall 0..1, UV = Ecke, UV2.x = Schicht (0 nah, 1 mittel, 2 weit, 3 Spritzer, 4 Blatt), UV2.y = ab welcher Stärke er dabei ist
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;

uniform float regen = 0.0;
uniform float wind = 0.0;
uniform vec2 richtung = vec2(1.0, 0.0);
uniform float hell = 1.0;
uniform float flocken = 0.0;  // Runde 217: im Winter fällt Schnee statt Regen, mit demselben Netz
uniform float boden = 0.0;
uniform vec4 dach = vec4(0.0);  // xyz = Figur, w = Umkreis, in dem es unter einem Dach trocken bleibt
varying float deck;
varying flat float schicht;
varying flat vec3 farbe;
varying flat float phase;

vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }

void vertex() {
	vec3 z = VERTEX;
	vec3 cam = CAMERA_POSITION_WORLD;
	int s = int(UV2.x + 0.5);
	schicht = UV2.x;
	vec3 p;
	deck = 0.0;
	phase = 0.0;
	if (UV2.y > (s == 4 ? wind : regen) || (s == 3 && flocken > 0.5)) {
		VERTEX = vec3(0.0, -90.0, 0.0);
	} else if (s < 3) {
		float r = s == 0 ? 6.0 : (s == 1 ? 14.0 : 30.0);
		float hoch = s == 0 ? 9.0 : (s == 1 ? 13.0 : 20.0);
		float tempo = (s == 0 ? 15.0 : 19.0) * (0.85 + 0.3 * z.x) * (flocken > 0.5 ? 0.11 : 1.0);
		vec2 schraeg = richtung * (0.06 + 0.42 * wind);
		p.y = (fract(z.y - TIME * tempo / hoch - cam.y / hoch) - 0.42) * hoch;
		p.xz = (fract(z.xz - cam.xz / (2.0 * r)) - 0.5) * 2.0 * r - schraeg * p.y;
		p += cam;
		vec3 ab = normalize(vec3(schraeg.x, -1.0, schraeg.y));
		vec3 blick = p - cam;
		vec3 quer = normalize(cross(ab, blick) + vec3(1e-5));
		float lang = s == 0 ? 0.6 : (s == 1 ? 1.0 : 2.2);
		float breit = s == 0 ? 0.011 : (s == 1 ? 0.022 : 0.06);
		deck = (s == 0 ? 0.42 : (s == 1 ? 0.36 : 0.2)) * smoothstep(0.7, 2.2, length(blick));
		farbe = mix(vec3(0.36, 0.42, 0.55), vec3(0.74, 0.82, 0.9), hell);
		if (flocken > 0.5) {
			p.x += 0.35 * sin(TIME * (0.8 + z.x) + z.z * 20.0);
			lang = s == 0 ? 0.05 : (s == 1 ? 0.09 : 0.17);
			breit = lang;
			deck = 0.95 * smoothstep(0.9, 2.4, length(blick));
			farbe = mix(vec3(0.5, 0.56, 0.7), vec3(0.97, 0.98, 1.0), hell);
		}
		if (dach.w > 0.0 && distance(p.xz, dach.xz) < dach.w) { deck = 0.0; }
		VERTEX = p + quer * UV.x * breit - ab * UV.y * lang;
	} else if (s == 3) {
		float t = TIME * (2.4 + z.y) + z.x * 7.0;
		float f = fract(t);
		vec2 ort = hash2(z.xz * 31.0 + floor(t));
		p.xz = cam.xz + (fract(ort - cam.xz / 18.0) - 0.5) * 18.0;
		p.y = boden + 0.02;
		vec3 quer = normalize(cross(vec3(0.0, 1.0, 0.0), p - cam) + vec3(1e-5));
		deck = 0.75 * (1.0 - f * f) * smoothstep(1.0, 2.0, distance(p, cam));
		if (dach.w > 0.0 && distance(p.xz, dach.xz) < dach.w) { deck = 0.0; }
		farbe = mix(vec3(0.45, 0.52, 0.64), vec3(0.86, 0.93, 1.0), hell);
		phase = f;
		VERTEX = p + quer * UV.x * 0.36 + vec3(0.0, UV.y * 0.24, 0.0);
	} else {
		float tempo = 5.0 + 5.0 * z.x;
		vec2 lauf = richtung * TIME * tempo * 0.0417;  // 1 / 24: im Kasten von 24 m
		p.xz = cam.xz + (fract(z.xz + lauf - cam.xz / 24.0) - 0.5) * 24.0;
		p.y = boden + 0.3 + 4.5 * z.y + 0.5 * sin(TIME * (1.5 + z.x) + z.z * 20.0);
		float a = TIME * (5.0 + 4.0 * z.z) + z.x * TAU;
		vec3 e1 = vec3(cos(a), 0.3 * sin(a * 0.7), sin(a));
		vec3 e2 = normalize(cross(e1, vec3(0.3, 1.0, sin(a * 0.6))));
		deck = smoothstep(1.2, 2.4, distance(p, cam));
		farbe = mix(vec3(0.16, 0.34, 0.08), vec3(0.42, 0.5, 0.12), z.y) * mix(0.3, 0.9, hell);
		VERTEX = p + e1 * UV.x * 0.17 + e2 * (UV.y - 0.5) * 0.11;
	}
}

void fragment() {
	float x = abs(UV.x) * 2.0;
	float a = deck;
	if (schicht < 2.5) {
		a *= 1.0 - x * x;
	} else if (schicht < 3.5) {  // drei Tröpfchen springen hoch und zur Seite, unten ein flacher Ring
		float hoch = 4.0 * phase * (1.0 - phase);
		a *= max(max(step(max(abs(x - 0.12 - 0.75 * phase) * 0.18, abs(UV.y - 0.07 - hoch * 0.6) * 0.24), 0.014), step(max(x * 0.18, abs(UV.y - 0.07 - hoch * 0.85) * 0.24), 0.016)), step(UV.y, 0.05) * step(x, 0.2 + phase * 0.8));
	} else {
		a *= step(x + abs(UV.y - 0.5) * 1.6, 1.0);
	}
	ALBEDO = farbe;
	ALPHA = a;
}
