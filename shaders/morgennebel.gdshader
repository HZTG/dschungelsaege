// Update 223: eine Schwade Morgennebel zwischen den Stämmen. Steht aufrecht zur Kamera, zieht langsam und wird unten dichter. Oben fängt sie die Sonne.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform float dicht = 0.0;
uniform vec3 sonne = vec3(0.4, 0.5, 0.2);          // Richtung zur Sonne
uniform vec4 kuehl : source_color = vec4(0.78, 0.86, 0.9, 1.0);
uniform vec4 warm : source_color = vec4(1.0, 0.87, 0.64, 1.0);
varying float nah;
varying float gegen;
varying vec2 q;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rausch(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	o.xz += vec2(sin(TIME * 0.07 + o.z), cos(TIME * 0.06 + o.x)) * 1.5;
	vec3 hin = CAMERA_POSITION_WORLD - o;
	hin.y = 0.0;
	float d = length(hin);
	hin /= max(d, 0.01);
	vec3 quer = vec3(hin.z, 0.0, -hin.x);
	vec3 p = o + quer * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, (VERTEX.y + 0.5) * length(MODEL_MATRIX[1].xyz), 0.0);
	nah = smoothstep(5.0, 13.0, d) * (1.0 - smoothstep(34.0, 46.0, d)) * dicht;
	gegen = clamp(0.5 - 0.5 * dot(hin, normalize(vec3(sonne.x, 0.0, sonne.z))), 0.0, 1.0);
	q = vec2(VERTEX.x * 3.5 + o.x * 0.3 + TIME * 0.05, VERTEX.y * 1.6 + o.z * 0.3 - TIME * 0.015);
	VERTEX = nah > 0.004 ? (VIEW_MATRIX * vec4(p, 1.0)).xyz : vec3(0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float n = rausch(q) * 0.65 + rausch(q * 2.1 + 7.0) * 0.35;
	float hoch = 1.0 - UV.y;
	float a = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x) * smoothstep(0.55 + 0.45 * n, 0.05, hoch) * smoothstep(0.0, 0.1, hoch);
	ALBEDO = mix(kuehl.rgb, warm.rgb, clamp(hoch * 0.7 + gegen * 0.6, 0.0, 1.0));
	ALPHA = a * (0.35 + 0.65 * n) * nah;
}
