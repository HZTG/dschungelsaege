// Überarbeitung Zonen: ein Material für das ganze Unterholz (models/unterholz.glb, art/unterholz.py) und die Blumenwiesen.
// COLOR.a: 1 = eigene Farbe, 0.5 = Farbe des Exemplars (INSTANCE_CUSTOM.rgb), 0 = leuchtet in dieser Farbe (Stärke INSTANCE_CUSTOM.a)
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform float tag = 1.0;
uniform float wind = 1.0;
varying vec3 farbe;
varying vec3 glanz;
varying vec3 ln;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	vec3 ex = pow(INSTANCE_CUSTOM.rgb, vec3(1.6));
	farbe = COLOR.a > 0.75 ? COLOR.rgb : COLOR.rgb * ex;
	glanz = COLOR.a < 0.25 ? farbe * INSTANCE_CUSTOM.a : vec3(0.0);
	vec3 o = MODEL_MATRIX[3].xyz;
	farbe *= 0.9 + 0.2 * hash(floor(o.xz * 3.0));
	float h = clamp(VERTEX.y, 0.0, 1.6);
	h *= h * step(COLOR.a, 0.75);                     // Stein und Holz stehen still
	VERTEX.x += sin(TIME * 1.5 + o.x * 0.3 + o.z * 0.22) * 0.12 * h * wind;
	VERTEX.z += cos(TIME * 1.1 + o.x * 0.21) * 0.07 * h * wind;
	ln = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (clamp((length(VERTEX) - 0.7) / 1.1, 0.0, 1.0) < hash(floor(FRAGCOORD.xy))) {
		discard;  // keine Kollision: direkt vor der Kamera sieht man durch
	}
	vec3 n = ln * (FRONT_FACING ? 1.0 : -1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(n, vec3(0.0, 1.0, 0.0), 0.6), 0.0)).xyz);  // weiches Licht von oben
	ALBEDO = farbe;
	BACKLIGHT = farbe * 0.3;
	EMISSION = glanz * mix(2.2, 0.9, tag) + farbe * mix(0.03, 0.12, tag);
}
