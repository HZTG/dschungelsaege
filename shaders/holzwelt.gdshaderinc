// Update 165 "Alles aus Holz": im Umkreis (xz = Mitte, z = Radius, w = Stärke) sieht alles aus wie geschnitzt (momente_zauber.gd)
uniform vec4 holzwelt = vec4(0.0);
float hw_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec3 aus_holz(vec3 c, vec3 w, vec3 n) {
	float in_ = holzwelt.w * smoothstep(holzwelt.z, holzwelt.z - 5.0, distance(w.xz, holzwelt.xy));
	if (in_ <= 0.0) { return c; }
	vec2 p = abs(n.y) > 0.6 ? w.xz : vec2(w.x + w.z, w.y);
	float brett = floor(p.x * 1.6);
	float korn = hw_hash(vec2(floor(p.x * 13.0), floor(p.y * 1.3 + hw_hash(vec2(brett, 3.0)) * 4.0)));
	float ast = smoothstep(0.42, 0.2, length(fract(p * vec2(0.8, 0.45) + hw_hash(vec2(brett, 9.0))) - 0.5) * 2.4);
	float l = clamp(dot(c, vec3(0.3, 0.59, 0.11)) * 2.1 + 0.12, 0.0, 1.0);
	vec3 h = mix(vec3(0.2, 0.09, 0.035), vec3(0.8, 0.5, 0.22), l) * (0.86 + 0.22 * korn) * (1.0 - 0.3 * ast);
	h *= 1.0 - 0.45 * step(fract(p.x * 1.6), 0.05);
	return mix(c, h, in_);
}
