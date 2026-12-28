// Runde 210: ein Tier vom Dschungel-Publikum (banddschungel.gd). Alles über dem Stumpf (1 m) tanzt im Takt, gerechnet auf der Grafikkarte.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform float takt = 0.0;     // läuft in zwei Schlägen von 0 bis 2
uniform float wild = 1.0;     // im Harz tanzen alle größer
uniform vec3 tanz = vec3(1.0, 0.0, 0.0);   // hüpfen, wiegen, drehen
uniform float ohren = 0.0;    // Runde 215: 1 = jemand spielt schief, es duckt sich. Die eigenen Arme (Alpha 0.75) sind so lange weg, bandohren215 hält die Ohren zu
varying vec3 lp;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void vertex() {
	lp = VERTEX + NORMAL * 0.01;
	float h = VERTEX.y - 1.0;
	if (ohren > 0.5 && COLOR.a > 0.6 && COLOR.a < 0.9) {
		VERTEX = vec3(0.0, 0.5, 0.0);
	} else if (h > -0.02) {
		float t = takt * PI;
		float w = tanz.z * sin(t) * 0.55 * wild * (1.0 - ohren);
		VERTEX.xz = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * VERTEX.xz;
		float hoch = tanz.x * abs(sin(t)) * 0.3 * wild * (1.0 - ohren);
		float druck = 1.0 + 0.07 * (abs(sin(t)) - 0.5) * (1.0 - ohren) - 0.12 * ohren;
		VERTEX.xz *= 2.0 - druck;
		VERTEX.y = 1.0 + max(h, 0.0) * druck + hoch;
		VERTEX.x += sin(t) * max(h, 0.0) * 0.26 * tanz.y * wild * (1.0 - ohren) + sin(TIME * 42.0) * max(h, 0.0) * 0.025 * ohren;
	}
}

void fragment() {
	float m = hash(floor(lp * 16.0)) * 0.55 + hash(floor(lp * vec3(5.0, 8.0, 5.0)) + 3.0) * 0.45;
	vec3 c = pow(COLOR.rgb, vec3(0.78)) * (0.88 + 0.2 * floor(m * 4.0) / 3.0);
	float glut = step(COLOR.a, 0.5);
	ALBEDO = c * (1.0 - glut);
	EMISSION = mix(c * 0.16, vec3(0.85, 0.52, 0.08), glut) + c * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.6 * (1.0 - glut);
}
