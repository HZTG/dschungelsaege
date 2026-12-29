// Runde 216: alle Figuren und Sachen der Band-Show (bandbuehne.gd, art/bandshow216.py). Farbe mit Alpha 0 leuchtet, Alpha 0.75 bewegt sich hier.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform int art = 0;          // 1 Trommelaffe, 2 Springaffe, 3 Riese, 4 Boxenturm, 5 Holzteil auf dem Boden, 6 Topf
uniform float kraft = 0.0;    // Riese: wie wach (0 bis 1). Boxenturm: wie stark er gerade pumpt
uniform float seit = 9.0;     // Holzteil: Sekunden seit dem letzten tiefen Ton
varying vec3 lp;
varying float zu;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void vertex() {
	lp = VERTEX + NORMAL * 0.01;
	zu = 0.0;
	bool lose = COLOR.a > 0.6 && COLOR.a < 0.9;
	if (art == 1) {
		if (lose) {   // Arm um die Schulter heben
			float w = (VERTEX.x < 0.0 ? INSTANCE_CUSTOM.x : INSTANCE_CUSTOM.y) * 1.25;
			vec2 p = vec2(VERTEX.y - 0.76, VERTEX.z + 0.02);
			VERTEX.y = 0.76 + p.x * cos(w) - p.y * sin(w);
			VERTEX.z = -0.02 + p.y * cos(w) + p.x * sin(w);
		} else if (VERTEX.y > 0.8) {   // Kopf nickt und wackelt
			VERTEX.z -= INSTANCE_CUSTOM.z * 0.22 * (VERTEX.y - 0.8);
			VERTEX.y -= INSTANCE_CUSTOM.z * 0.08;
			VERTEX.x += INSTANCE_CUSTOM.w * 0.3 * (VERTEX.y - 0.8);
		}
	} else if (art == 2 && lose) {
		VERTEX.y += sin(TIME * 17.0 + VERTEX.x * 5.0 + INSTANCE_CUSTOM.x * 6.0) * 0.12;
		VERTEX.z += cos(TIME * 13.0 + VERTEX.x * 7.0 + INSTANCE_CUSTOM.x * 6.0) * 0.08;
	} else if (art == 3 && COLOR.a < 0.5) {   // Lider: die Augen gehen von unten nach oben auf
		float auf = clamp(kraft * 3.0, 0.02, 1.0);
		VERTEX.y = 2.5 + (VERTEX.y - 2.5) * auf;
		zu = 1.0 - auf;
	} else if (art == 4 && lose) {
		VERTEX.z -= kraft * 0.09;
	} else if (art == 5) {   // hüpft hoch und fällt wieder hin
		float v = 1.3 + 1.5 * INSTANCE_CUSTOM.x;
		float h = max(0.0, v * seit - 4.9 * seit * seit) * kraft;
		float w = seit * 9.0 * step(0.001, h);
		VERTEX.xy = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * VERTEX.xy;
		VERTEX.y += h;
	} else if (art == 6 && lose) {   // Wasser im Topf: steigt und springt beim Überlaufen hoch
		VERTEX.y += INSTANCE_CUSTOM.x * 0.12 + INSTANCE_CUSTOM.y * 1.1 * max(0.0, 1.0 - length(VERTEX.xz) * 2.6);
	}
}

void fragment() {
	float m = hash(floor(lp * 16.0)) * 0.55 + hash(floor(lp * vec3(5.0, 8.0, 5.0)) + 3.0) * 0.45;
	vec3 c = pow(COLOR.rgb, vec3(0.78)) * (0.88 + 0.2 * floor(m * 4.0) / 3.0);
	float glut = step(COLOR.a, 0.3) * (1.0 - 0.75 * zu);
	ALBEDO = c * (1.0 - glut);
	EMISSION = c * mix(0.16, 0.95, glut) + c * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.6 * (1.0 - glut);
}
