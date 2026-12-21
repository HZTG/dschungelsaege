shader_type canvas_item;
// Update 132 Fotomodus: Looks für die Foto-Kamera (0 normal, 1 warm, 2 schwarzweiß, 3 altes Foto, 4 kräftig, 5 Traum)
uniform sampler2D bild : hint_screen_texture, filter_linear;
uniform int look = 0;

void fragment() {
	vec3 c = texture(bild, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	float rand = 1.0 - smoothstep(0.35, 0.85, distance(SCREEN_UV, vec2(0.5)));
	if (look == 1) {
		c = c * vec3(1.12, 1.02, 0.82) + vec3(0.03, 0.01, 0.0);
	} else if (look == 2) {
		c = vec3(smoothstep(0.02, 0.95, g)) * mix(0.75, 1.0, rand);
	} else if (look == 3) {
		c = mix(vec3(g), c, 0.12) * vec3(1.1, 0.95, 0.72) + vec3(0.06, 0.04, 0.02);
		c *= mix(0.55, 1.0, rand);
	} else if (look == 4) {
		c = clamp(mix(vec3(g), c, 1.5), 0.0, 1.0);
		c = mix(c, c * c * (3.0 - 2.0 * c), 0.5);
	} else if (look == 5) {
		c = mix(c, vec3(1.0, 0.86, 0.9), 0.22) + vec3(0.05);
		c = mix(vec3(1.0, 0.95, 0.96), c, mix(0.55, 1.0, rand));
	}
	COLOR = vec4(c, 1.0);
}
