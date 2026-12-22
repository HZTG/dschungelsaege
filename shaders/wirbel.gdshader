shader_type spatial;
// Update 149: Wirbel im Teleporter und Nebel im Wächter-Tor (Fläche in der XY-Ebene, Pixel-Look wie der Rest)
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 dunkel : source_color = vec3(0.16, 0.08, 0.36);
uniform vec3 mittel : source_color = vec3(0.16, 0.62, 0.76);
uniform vec3 hell : source_color = vec3(0.72, 1.0, 0.95);
uniform vec2 mitte = vec2(0.0);
uniform float weite = 1.7;
uniform float dreh = 5.0;
varying vec2 ort;

void vertex() {
	ort = VERTEX.xy;
}

void fragment() {
	vec2 p = (floor((ort - mitte) * 14.0) + 0.5) / 14.0 / weite;
	float r = length(p);
	float a = atan(p.y, p.x);
	float arm = sin(a * 3.0 + log(r + 0.12) * dreh + TIME * 1.6) * 0.5 + 0.5;
	arm += 0.35 * sin(a * 5.0 - r * 9.0 - TIME * 0.9);
	float w = arm * (1.0 - smoothstep(0.55, 1.05, r)) + (1.0 - smoothstep(0.0, 0.34, r)) * 0.9;
	w += step(0.985, fract(sin(dot(floor(p * 24.0), vec2(12.99, 78.23)) + floor(TIME * 3.0)) * 43758.5)) * 0.5;
	vec3 c = mix(dunkel, mittel, step(0.32, w));
	c = mix(c, mix(mittel, hell, 0.5), step(0.62, w));
	ALBEDO = mix(c, hell, step(0.95, w));
}
