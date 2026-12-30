// Update 222: beim Meisterschlag glüht die Klinge (meisterschlag.gd), der Stiel bleibt aus Holz
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform float ab = 0.6;     // ab dieser Höhe am Stiel glüht es
uniform float kraft = 0.0;
varying float hoch;

void vertex() {
	hoch = VERTEX.y;
}

void fragment() {
	float rand = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	ALBEDO = mix(vec3(1.0, 0.42, 0.08), vec3(1.0, 0.85, 0.45), rand) * 1.8;
	ALPHA = kraft * smoothstep(ab - 0.06, ab + 0.1, hoch) * (0.72 + 0.2 * rand + 0.06 * sin(TIME * 23.0));
}
