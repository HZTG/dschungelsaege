// Runde 219: Socken und Hüte, die das Publikum vor Freude hochwirft (bandpogo.gd). Bahn und Drehung rechnet die Grafikkarte
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float zeit = 0.0;
uniform float an = 0.0;

void vertex() {
	float dauer = 1.5 + 0.5 * INSTANCE_CUSTOM.y;
	float t = fract(zeit / dauer + INSTANCE_CUSTOM.x) * dauer;
	float h = max(0.0, 9.0 * t - 9.0 * t * t / dauer);
	float w = t * (5.0 + 6.0 * INSTANCE_CUSTOM.y);
	VERTEX.xy = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * VERTEX.xy;
	VERTEX *= step(0.4, h) * an;
	VERTEX.y += h * 0.55;
	VERTEX.x += (t / dauer - 0.5) * INSTANCE_CUSTOM.z * 2.4;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * 0.25;
}
