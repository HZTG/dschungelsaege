// Update 222: Risse auf einer Kiste (aufhieb.gd), liegt als zweite Haut über dem Modell. Sie wachsen von den Stellen aus, an denen die Axt traf.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;

uniform vec4 treffer[4];                     // xyz im Raum der Kiste, w = so weit reichen die Risse
uniform vec3 mitte = vec3(0.0);              // Ursprung dieses Teils im Raum der Kiste
uniform vec3 dunkel : source_color = vec3(0.09, 0.05, 0.03);
uniform vec3 hell : source_color = vec3(0.93, 0.74, 0.48);
uniform float fein = 1.0;                    // kleine Päckchen: engere Risse
varying vec3 lp;

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

void vertex() {
	lp = VERTEX + mitte;
}

void fragment() {
	vec3 p = floor(lp * 56.0 + 0.5) / 56.0;  // grobe Pixel wie überall
	float an = 0.0;
	for (int i = 0; i < 4; i++) {
		an = max(an, (treffer[i].w - distance(p, treffer[i].xyz)) / 0.3);
	}
	if (an <= 0.0) {
		discard;
	}
	vec3 q = p * vec3(2.1, 2.9, 2.1) * fein + 1.7;
	vec3 z = floor(q);
	float a = 9.0;
	float b = 9.0;
	for (int x = -1; x <= 1; x++) { for (int y = -1; y <= 1; y++) { for (int w = -1; w <= 1; w++) {
		vec3 n = z + vec3(float(x), float(y), float(w));
		float d = distance(q, n + hash3(n));
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	} } }
	float breit = clamp(an, 0.0, 1.0) * 0.075 + 0.015;  // außen haarfein
	if (b - a > breit + 0.05 * step(0.45, hash3(floor(p * 9.0)).x)) {
		discard;
	}
	float tief = step(b - a, breit);
	ALBEDO = mix(hell, dunkel, tief);
	EMISSION = ALBEDO * 0.08;
}
