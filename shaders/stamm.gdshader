// Update 85 (Adrian: "Stämme auf dem Rücken verschiedene Farben passend zum Baum"):
// Rinde in der Farbe der Baumzone, an den Schnittflaechen helles Holz mit Jahresringen. Pixelig wie der Rest.
shader_type spatial;
uniform vec3 bark : source_color = vec3(0.6, 0.38, 0.2);
uniform vec3 holz : source_color = vec3(0.86, 0.68, 0.44);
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
	ALBEDO = c;
	ROUGHNESS = 0.9;
}
