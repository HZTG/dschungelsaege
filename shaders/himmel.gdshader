// v30 gemalter Himmel: Verlauf wie vorher, Sonnenscheibe, ziehende Wolken in Stufen (kein Brei), Sterne nachts.
shader_type sky;

uniform vec4 sky_top_color : source_color = vec4(0.22, 0.5, 0.95, 1.0);
uniform vec4 sky_horizon_color : source_color = vec4(0.72, 0.86, 1.0, 1.0);
uniform vec4 ground_horizon_color : source_color = vec4(0.72, 0.86, 1.0, 1.0);
uniform vec4 ground_bottom_color : source_color = vec4(0.2, 0.4, 0.2, 1.0);
uniform sampler2D sky_cover : source_color, filter_nearest;
uniform vec4 sky_cover_modulate = vec4(1.0, 1.0, 1.0, 0.0);
uniform float cloud_cover = 0.58;
uniform float cloud_speed = 1.0;
uniform float sturm = 0.0;  // Runde 212: 1 = alles zugezogen (unwetter.gd)
#ifdef HANDY  // mit TIME rechnet Godot die Umgebung aus dem Himmel in jedem Bild neu, so nur bei jedem Licht-Schritt (main._update_daylight)
uniform float zeit = 0.0;
#else
#define zeit TIME
#endif
uniform float tag = 1.0;  // 0 = Nacht, 1 = Tag (main._update_daylight)

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// w_6: dicke, runde Haufenwolken. Drei Reihen am Himmel, jede Wolke sind sieben Kugeln auf einem flachen Boden.
// Kein Rauschen, nur Abstände: billiger als die alten Flecken (18 bis 21 Kreise statt 56 Zufallswerte je Bildpunkt).
const vec3 BALL[7] = vec3[7](vec3(0.0, 0.09, 0.15), vec3(-0.16, 0.055, 0.115), vec3(0.17, 0.06, 0.12), vec3(-0.08, 0.155, 0.12), vec3(0.09, 0.17, 0.105), vec3(-0.27, 0.025, 0.075), vec3(0.28, 0.03, 0.08));

// xyz = Richtung der Oberfläche, w = Deckung
vec4 wolke(float az, float el, float reihe, float zahl, float hoch, float gr, float t) {
	float x = az / TAU * zahl + t * zahl;
	float id = mod(floor(x), zahl) + reihe * 37.0;
	float z1 = hash(vec2(id, 1.7)); float z2 = hash(vec2(id, 5.3)); float z3 = hash(vec2(id, 9.1));
	float zu = cloud_cover * 1.15 + sturm * 0.6;
	if (z1 > zu) return vec4(0.0);
	float s = gr * (0.72 + 0.28 * z2);
	vec2 q = vec2((fract(x) - 0.5 - (z3 - 0.5) * 0.24) * TAU / zahl * cos(hoch), el - hoch - (z2 - 0.5) * 0.4 * gr) / s;
	if (abs(q.x) > 0.42 || q.y < -0.03 || q.y > 0.34) return vec4(0.0);
	if (z3 > 0.5) q.x = -q.x;
	vec4 o = vec4(0.0, 0.0, 1.0, 0.0);
	float vorn = -1.0;
	for (int i = 0; i < 7; i++) {
		float r = BALL[i].z * (0.85 + 0.3 * hash(vec2(id, float(i))));
		vec2 ab = q - BALL[i].xy;
		float d = r - length(ab);
		o.w = max(o.w, smoothstep(0.0, 0.014, d));
		float z = sqrt(max(r * r - dot(ab, ab), 0.0));
		if (d > 0.0 && z > vorn) { vorn = z; o.xyz = vec3(ab, z) / r; }
	}
	if (z3 > 0.5) o.x = -o.x;
	o.w *= smoothstep(-0.012, 0.012, q.y) * (sturm > 0.0 ? smoothstep(0.0, 0.08, zu - z1) : 1.0);
	o.y = mix(o.y, -0.7, smoothstep(0.075, 0.0, q.y));  // Unterseite im Schatten
	return o;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = h > 0.0 ? mix(sky_horizon_color.rgb, sky_top_color.rgb, pow(h, 0.55)) : mix(ground_horizon_color.rgb, ground_bottom_color.rgb, clamp(pow(-h, 0.4), 0.0, 1.0));
	float day = 0.0;
	if (LIGHT0_ENABLED) {
		day = clamp(LIGHT0_ENERGY, 0.0, 1.0);
		float sd = dot(d, LIGHT0_DIRECTION);
		col += LIGHT0_COLOR * (smoothstep(0.9985, 0.9990, sd) * 4.0 * day + pow(max(sd, 0.0), 48.0) * 0.35);
	}
	float az = atan(d.x, d.z);
	float el = acos(clamp(h, -1.0, 1.0));  // vom Scheitel aus
	vec2 uv = vec2(az / TAU + 0.5, el / PI);
	vec4 st = texture(sky_cover, uv);
	col += st.rgb * st.a * sky_cover_modulate.a;
	day = min(day, tag);  // das Mondlicht ist hell, die Wolken sollen nachts trotzdem dunkel sein
	if (h > 0.0 && !AT_CUBEMAP_PASS) {
		el = PI * 0.5 - el;  // über dem Horizont
		float t = zeit * 0.00045 * cloud_speed;
		vec4 w = wolke(az, el, 0.0, 6.0, 0.58, 0.85, t);
		vec4 w2 = wolke(az, el, 1.0, 9.0, 0.34, 0.7, t * 0.8);
		vec4 w3 = wolke(az, el, 2.0, 15.0, 0.12, 0.42, t * 0.6);
		if (w.w < w2.w) w = w2;
		if (w.w < w3.w) w = w3;
		float seite = LIGHT0_ENABLED ? sin(atan(LIGHT0_DIRECTION.x, LIGHT0_DIRECTION.z) - az) : 0.0;
		float hell = dot(w.xyz, normalize(vec3(seite * 0.7, 0.9, 0.45))) * 0.62 + 0.45;
		float stufe = hell * 4.0;
		hell = clamp((floor(stufe) + smoothstep(0.35, 0.65, fract(stufe))) / 4.0, 0.0, 1.0);  // weiche Stufen
		vec3 lit = mix(sky_horizon_color.rgb * 0.55 + vec3(0.04, 0.04, 0.08), vec3(1.0, 0.99, 0.97), day);
		if (LIGHT0_ENABLED) lit = mix(lit, LIGHT0_COLOR, 0.15 * day);
		lit = mix(lit, sky_horizon_color.rgb * 1.05, sturm * 0.85);
		vec3 shade = mix(lit * 0.72, mix(sky_top_color.rgb, vec3(0.86, 0.91, 1.0), 0.72 * (1.0 - sturm)), day * 0.8);  // Schatten bläulich statt grau
		vec3 cc = mix(shade, lit, hell);
		float fade = smoothstep(0.02, 0.12, h);
		col = mix(col, cc, w.w * fade * 0.97);
	}
	COLOR = col;
}
