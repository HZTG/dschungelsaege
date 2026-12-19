// Pixel-Umrisse: dunkelt die Kante des vorderen Objekts ab (1 Render-Pixel breit).
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D scr : hint_screen_texture, filter_nearest;
uniform float strength = 0.5;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float lin_depth(vec2 uv, float d, mat4 ipm) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv * 2.0 - 1.0, d * 2.0 - 1.0);
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = ipm * vec4(ndc, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float c = lin_depth(SCREEN_UV, texture(depth_tex, SCREEN_UV).r, INV_PROJECTION_MATRIX);
	float m = 0.0;
	m = max(m, lin_depth(SCREEN_UV + vec2(px.x, 0.0), texture(depth_tex, SCREEN_UV + vec2(px.x, 0.0)).r, INV_PROJECTION_MATRIX) - c);
	m = max(m, lin_depth(SCREEN_UV - vec2(px.x, 0.0), texture(depth_tex, SCREEN_UV - vec2(px.x, 0.0)).r, INV_PROJECTION_MATRIX) - c);
	m = max(m, lin_depth(SCREEN_UV + vec2(0.0, px.y), texture(depth_tex, SCREEN_UV + vec2(0.0, px.y)).r, INV_PROJECTION_MATRIX) - c);
	m = max(m, lin_depth(SCREEN_UV - vec2(0.0, px.y), texture(depth_tex, SCREEN_UV - vec2(0.0, px.y)).r, INV_PROJECTION_MATRIX) - c);
	float edge = step(max(0.35, c * 0.06), m) * (1.0 - smoothstep(60.0, 120.0, c));
	ALBEDO = texture(scr, SCREEN_UV).rgb * (1.0 - strength);
	ALPHA = edge;
}
