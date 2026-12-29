// Runde 216: Regen im Konzertsaal (Striche, die immer wieder fallen) und der Regenbogen hinter der Band.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float kraft = 0.0;
uniform bool bogen = false;

void vertex() {
	if (!bogen) {
		float t = fract(TIME * (1.1 + 0.4 * INSTANCE_CUSTOM.y) + INSTANCE_CUSTOM.x);
		VERTEX.y += 9.0 * (1.0 - t);
	}
}

void fragment() {
	if (bogen) {
		vec3 c = clamp(abs(fract(vec3(0.0, 0.667, 0.333) + (1.0 - UV.y) * 0.8) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
		ALBEDO = mix(c, vec3(1.0), 0.18);
		ALPHA = 0.6 * kraft * smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.88, UV.y) * smoothstep(0.0, UV.x + 0.001, kraft);
	} else {
		ALBEDO = vec3(0.72, 0.86, 1.0);
		ALPHA = 0.5 * kraft * (1.0 - UV.y * 0.6);
	}
}
