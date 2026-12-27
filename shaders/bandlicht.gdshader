// Runde 210: das Nordlicht hinter dem Konzertsaal (banddschungel.gd). Ein Band, ein Zeichen-Aufruf.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float kraft = 0.0;
uniform vec3 unten : source_color = vec3(0.2, 0.9, 0.6);
uniform vec3 oben : source_color = vec3(0.6, 0.3, 0.9);

void vertex() {
	VERTEX.y += sin(UV.x * 11.0 + TIME * 0.35) * 1.1 * (1.0 - UV.y);
}

void fragment() {
	float x = UV.x * 30.0;
	float falte = 0.5 + 0.3 * sin(x + TIME * 0.5 + 2.0 * sin(UV.x * 7.0 - TIME * 0.2)) + 0.2 * sin(x * 2.7 - TIME * 0.7);
	float a = smoothstep(0.0, 0.16, UV.y) * pow(1.0 - UV.y, 1.4) * falte * smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	ALBEDO = mix(unten, oben, UV.y) * a * kraft * 1.9;
}
