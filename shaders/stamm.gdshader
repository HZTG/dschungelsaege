// Update 85 (Adrian: "Stämme auf dem Rücken verschiedene Farben passend zum Baum"):
// Rinde in der Farbe der Baumzone, an den Schnittflaechen helles Holz mit Jahresringen. Pixelig wie der Rest.
shader_type spatial;
uniform vec3 bark : source_color = vec3(0.6, 0.38, 0.2);
uniform vec3 holz : source_color = vec3(0.86, 0.68, 0.44);
// Update 121 Holz-Qualitaet: 0 rissig (grau, Risse), 1 normal, 2 schoen (warm, feine Maserung), 3 praechtig (goldene Maserung, Glanz)
uniform int guete = 1;
varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec3 c;
	if (abs(ln.y) > 0.7) {
		float r = floor(length(lp.xz) * 40.0) / 40.0;  // Pixel-Ringe
		float ring = step(0.5, fract(r * 9.0));
		c = mix(holz, holz * 0.78, ring);
		c = mix(c, bark * 0.8, step(0.21, length(lp.xz)));  // Rindenrand
	} else {
		float a = atan(lp.z, lp.x);
		vec2 q = floor(vec2(a * 4.0, lp.y * 10.0));
		float n = h(q);
		c = bark * (0.82 + 0.3 * n);
		c *= 0.85 + 0.15 * step(0.5, fract(a * 2.0 + h(vec2(q.x, 0.0))));
	}
	float rough = 0.9;
	if (guete == 0) {
		c = mix(c, vec3(dot(c, vec3(0.33))) * 0.9, 0.45);
		float a2 = atan(lp.z, lp.x);
		float riss = step(0.86, h(floor(vec2(a2 * 6.0, lp.y * 3.0)))) * step(abs(ln.y), 0.7);
		c *= 1.0 - 0.55 * riss;
		c *= 1.0 - 0.4 * step(abs(ln.y), 0.7) * step(0.93, fract(a2 * 1.5 + lp.y * 0.6));
	} else if (guete == 2) {
		c = mix(c, c * vec3(1.18, 1.0, 0.78), 0.6);
		c *= 0.92 + 0.12 * step(0.5, fract(lp.y * 14.0 + sin(atan(lp.z, lp.x) * 3.0) * 0.6));
		rough = 0.6;
	} else if (guete == 3) {
		float g = step(0.5, fract(lp.y * 10.0 + sin(atan(lp.z, lp.x) * 4.0) * 0.8 + length(lp.xz) * 30.0 * step(0.7, abs(ln.y))));
		c = mix(c, vec3(1.0, 0.78, 0.3), 0.3 + 0.2 * g);
		float glint = step(0.92, fract(lp.y * 1.2 + atan(lp.z, lp.x) * 0.3 - TIME * 0.35));
		EMISSION = vec3(1.0, 0.75, 0.25) * (0.12 + 0.35 * glint);
		METALLIC = 0.35;
		rough = 0.35;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
}
