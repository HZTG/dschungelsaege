// Runde 219: das Publikum im Konzertsaal (bandpogo.gd). Alle Bewegung rechnet die Grafikkarte, je Tierart ein Zeichen-Aufruf.
// Deckkraft der Farbe: 0 leuchtet, 0.35 leuchtet in der Hand, 0.5 Kopf, 0.75 Arm, 1 Körper. INSTANCE_CUSTOM: Zufall, Temperament, Reihe, ab wann es da ist
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform float takt = 0.0;     // Schläge seit Liedbeginn
uniform float wild = 0.0;     // 0 nickt mit, 1 springt mit den Armen oben
uniform float pogo = 0.0;     // rempelt durcheinander
uniform float mitte = 0.0;    // Haare schütteln: der Kopf geht mit
uniform float voll = 1.0;     // so viele sind schon da
uniform float schulter = 0.6; // Höhe der Schulter
uniform float hals = 0.75;    // Höhe vom Hals
uniform float kohl = 0.0;     // Vertrag vom Manager: Kohlköpfe
uniform float mond = 0.0;     // Vertrag vom Manager: alle fallen langsam
uniform float duell = 0.0;    // Band-Duell: lehnt sich zur besseren Seite
varying vec3 lp;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void vertex() {
	lp = VERTEX + NORMAL * 0.01;
	float z = INSTANCE_CUSTOM.x;
	float temp = 0.6 + 0.4 * INSTANCE_CUSTOM.y;
	float schlag = abs(sin((takt + z * 0.12) * PI));
	float a = COLOR.a;
	if (a > 0.6 && a < 0.9 || a > 0.3 && a < 0.4) {   // Arme: hoch, wenn es wild wird
		float w = mix(0.15 + 0.25 * schlag, 2.55 + 0.35 * sin(takt * PI + z * 6.28), clamp(wild * 1.35 - 0.25 * z, 0.0, 1.0)) + pogo * 0.5 * sin(takt * 7.0 + z * 40.0);
		vec2 p = vec2(VERTEX.y - schulter, VERTEX.z);
		VERTEX.y = schulter + p.x * cos(w) + p.y * sin(w);
		VERTEX.z = p.x * sin(w) + p.y * cos(w);
	}
	if (a > 0.42 && a < 0.48 && kohl < 0.5) VERTEX = vec3(0.0, hals, 0.0);
	if (a > 0.4 && a < 0.6) {   // Kopf nickt
		float w = (0.12 + 0.5 * wild + 0.5 * mitte) * (1.0 - schlag) * temp;
		vec2 p = vec2(VERTEX.y - hals, VERTEX.z);
		VERTEX.y = hals + p.x * cos(w) + p.y * sin(w);
		VERTEX.z = -p.x * sin(w) + p.y * cos(w);
	}
	float hoch = schlag * (0.05 + 0.3 * wild * temp) + pogo * 0.3 * abs(sin(takt * 4.1 + z * 31.0));
	hoch = mix(hoch, 1.3 * abs(sin((takt * 0.25 + z) * PI)), mond);
	float kipp = 0.08 * wild * sin(takt * PI * 0.5 + INSTANCE_CUSTOM.z) + pogo * 0.38 * sin(takt * 3.3 + z * 23.0);
	VERTEX.xy = mat2(vec2(cos(kipp), sin(kipp)), vec2(-sin(kipp), cos(kipp))) * VERTEX.xy;
	float dreh = pogo * 1.9 * sin(takt * 1.3 + z * 17.0);
	VERTEX.xz = mat2(vec2(cos(dreh), sin(dreh)), vec2(-sin(dreh), cos(dreh))) * VERTEX.xz;
	NORMAL.xz = mat2(vec2(cos(dreh), sin(dreh)), vec2(-sin(dreh), cos(dreh))) * NORMAL.xz;
	VERTEX.y += hoch;
	VERTEX.xz += pogo * 0.42 * vec2(sin(takt * 2.3 + z * 50.0) + 0.4 * sin(takt * 5.9 + z * 9.0), cos(takt * 1.9 + z * 37.0) + 0.4 * cos(takt * 6.7 + z * 5.0));
	VERTEX.x += duell * 0.3 * VERTEX.y;
	VERTEX *= smoothstep(INSTANCE_CUSTOM.w - 0.06, INSTANCE_CUSTOM.w, voll);
}

void fragment() {
	float m = hash(floor(lp * 16.0)) * 0.55 + hash(floor(lp * vec3(5.0, 8.0, 5.0)) + 3.0) * 0.45;
	vec3 c = pow(COLOR.rgb, vec3(0.78)) * (0.88 + 0.2 * floor(m * 4.0) / 3.0);
	float glut = step(COLOR.a, 0.4);
	ALBEDO = c * (1.0 - glut);
	EMISSION = c * mix(0.16, 0.95, glut) + c * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.6 * (1.0 - glut);
}
