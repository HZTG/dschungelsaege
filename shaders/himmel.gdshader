// v30 gemalter Himmel: Verlauf wie vorher, Sonnenscheibe, ziehende Wolken in Stufen (kein Brei), Sterne nachts.
shader_type sky;

uniform vec4 sky_top_color : source_color = vec4(0.22, 0.5, 0.95, 1.0);
uniform vec4 sky_horizon_color : source_color = vec4(0.72, 0.86, 1.0, 1.0);
uniform vec4 ground_horizon_color : source_color = vec4(0.72, 0.86, 1.0, 1.0);
uniform vec4 ground_bottom_color : source_color = vec4(0.2, 0.4, 0.2, 1.0);
uniform sampler2D sky_cover : source_color, filter_nearest;
uniform vec4 sky_cover_modulate = vec4(1.0, 1.0, 1.0, 0.0);
uniform float cloud_cover = 0.58;
uniform float cloud_speed = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.55;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.07; a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = h > 0.0 ? mix(sky_horizon_color.rgb, sky_top_color.rgb, pow(h, 0.55)) : mix(ground_horizon_color.rgb, ground_bottom_color.rgb, clamp(pow(-h, 0.4), 0.0, 1.0));
	float day = 0.0;
	if (LIGHT0_ENABLED) {
		day = clamp(LIGHT0_ENERGY, 0.0, 1.0);
		float sd = dot(d, LIGHT0_DIRECTION);
		col += LIGHT0_COLOR * (smoothstep(0.9985, 0.9990, sd) * 4.0 * day + pow(max(sd, 0.0), 48.0) * 0.35);
	}
	vec2 uv = vec2(atan(d.x, d.z) / TAU + 0.5, acos(clamp(d.y, -1.0, 1.0)) / PI);
	vec4 st = texture(sky_cover, uv);
	col += st.rgb * st.a * sky_cover_modulate.a;
	if (h > 0.0 && !AT_CUBEMAP_PASS) {
		vec2 p = d.xz / (h + 0.12) * 0.55 + vec2(TIME * 0.006, TIME * 0.0025) * cloud_speed;
		float n = fbm(p * 1.6);
		float c = smoothstep(0.62 - cloud_cover * 0.25, 0.66 - cloud_cover * 0.25, n);
		float core = smoothstep(0.70 - cloud_cover * 0.25, 0.74 - cloud_cover * 0.25, n);
		float under = fbm(p * 1.6 + vec2(0.04, 0.05));  // Unterseite etwas dunkler -> Volumen
		vec3 lit = mix(sky_horizon_color.rgb * 0.55 + vec3(0.04, 0.04, 0.08), vec3(1.0, 0.98, 0.95), day);
		if (LIGHT0_ENABLED) lit = mix(lit, LIGHT0_COLOR * 1.05, 0.25 * day);
		vec3 shade = lit * mix(0.62, 0.78, step(under, n));
		vec3 cc = mix(shade, lit, core);
		float fade = smoothstep(0.02, 0.22, h);
		col = mix(col, cc, c * fade * 0.95);
	}
	COLOR = col;
}
