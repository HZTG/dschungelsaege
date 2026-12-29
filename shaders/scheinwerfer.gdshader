// Runde 219: Licht von vorn oben und ein heller Rand, liegt über dem Springer (bandsprung.gd). Kostet am Handy kein Licht.
shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled;

void fragment() {
	float vorn = max(dot(NORMAL, normalize(vec3(-0.35, 0.65, 0.65))), 0.0);
	float rand = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = vec3(1.0, 0.86, 0.62) * (0.16 * vorn + 0.4 * rand);
}
