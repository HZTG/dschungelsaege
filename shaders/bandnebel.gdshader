// Runde 216: Bodennebel im Konzertsaal. Eine Fläche, das Licht färbt ihn, tiefe Bass-Töne laufen als Ring hindurch.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float dicht = 0.4;
uniform vec3 farbe : source_color = vec3(0.5, 0.6, 0.9);
uniform float welle = 9.0;   // Sekunden seit dem letzten tiefen Ton
varying vec3 p;

float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float rausch(vec2 q) {
	vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() { p = VERTEX; }

void fragment() {
	vec2 q = p.xz * 0.55 + vec2(TIME * 0.12, TIME * 0.05);
	float n = rausch(q) * 0.6 + rausch(q * 2.3 - TIME * 0.1) * 0.4;
	float r = length(p.xz - vec2(4.5, 0.0));
	float ring = exp(-pow((r - welle * 9.0) * 1.1, 2.0)) * max(0.0, 1.0 - welle * 0.9);
	float a = smoothstep(0.32, 0.85, n + ring * 0.6) * smoothstep(11.0, 6.0, length(p.xz)) * dicht;
	ALBEDO = mix(vec3(0.82, 0.86, 0.95), farbe, 0.55) * (0.75 + ring);
	ALPHA = a;
}
