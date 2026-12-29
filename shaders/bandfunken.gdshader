// Runde 216: Feuerwerk über dem Konzertsaal und Funkenfontänen an der Bühne. Alle Funken in einem Zeichen-Aufruf, gerechnet auf der Grafikkarte.
// INSTANCE_CUSTOM: x = welcher Schuss (0 bis 7), y und z = Richtung, w = Zufall
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 ort[8];      // xyz, w = Zeit seit dem Schuss (kleiner 0 oder größer 3: aus)
uniform vec4 farbe[8];    // rgb, a = 0 Feuerwerk, 1 Fontäne
varying vec4 c;

void vertex() {
	int n = int(INSTANCE_CUSTOM.x + 0.5);
	float t = ort[n].w;
	float z = INSTANCE_CUSTOM.w;
	vec3 p = ort[n].xyz;
	float gr = 0.0;
	if (farbe[n].a < 0.5) {
		float w = INSTANCE_CUSTOM.y * 6.2832;
		float h = INSTANCE_CUSTOM.z * 2.0 - 1.0;
		vec3 d = vec3(cos(w) * sqrt(1.0 - h * h), h, sin(w) * sqrt(1.0 - h * h));
		float s = t - 0.5;
		if (s < 0.0) {   // steigt auf
			p.y -= (0.25 * s * s * 16.0 + 0.5) * 2.2 * step(0.0, t);
			p += d * 0.05;
			gr = t > 0.0 && z < 0.3 ? 0.07 : 0.0;
		} else {
			p += d * (2.5 + 0.7 * z) * (1.0 - exp(-3.2 * s)) + vec3(0.0, -0.9 * s * s, 0.0);
			gr = 0.5 * max(0.0, 1.0 - s / (1.5 + 0.8 * z)) * (0.6 + 0.4 * sin(TIME * 40.0 + z * 90.0));
		}
	} else {   // Fontäne: jeder Funke fliegt immer wieder, so lange der Schuss dauert
		float s = fract(t * 1.7 + z) / 1.7;
		float an = step(0.0, t - s) * step(t - s, 1.5);
		float w = INSTANCE_CUSTOM.y * 6.2832;
		p += vec3(cos(w) * 0.8 * INSTANCE_CUSTOM.z, 5.6 + 1.6 * z, sin(w) * 0.8 * INSTANCE_CUSTOM.z) * s + vec3(0.0, -7.5 * s * s, 0.0);
		gr = 0.13 * an * (1.0 - s);
	}
	c = vec4(mix(farbe[n].rgb, vec3(1.0, 0.9, 0.7), 0.15 * step(0.8, z)), 1.0);
	vec4 v = MODELVIEW_MATRIX * vec4(p, 1.0);
	v.xy += VERTEX.xy * gr;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = c.rgb * (smoothstep(1.0, 0.0, d) + 0.6 * smoothstep(0.4, 0.0, d));
}
