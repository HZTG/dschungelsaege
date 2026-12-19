// v22 Geheime Huette: Bildschirm-Effekte beim Rauchen (main.gd _geheim_fx_tick).
// joint = Wabern + Farbenrausch, zigarre = Sepia + Monokel, zigarette = leichter Dunst.
shader_type canvas_item;

uniform sampler2D screen: hint_screen_texture, filter_linear_mipmap;
uniform float wobble = 0.0;
uniform float hue = 0.0;
uniform float sepia = 0.0;
uniform float haze = 0.0;
uniform float monocle = 0.0;

vec3 hue_shift(vec3 c, float a) {
	const vec3 k = vec3(0.57735);
	float ca = cos(a);
	return c * ca + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - ca);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	uv += wobble * 0.012 * vec2(sin(uv.y * 9.0 + TIME * 1.7), cos(uv.x * 7.0 + TIME * 1.3));
	// Monokel rechts: Lupe mit Goldrand
	vec2 mc = vec2(0.66, 0.42);
	vec2 d = (uv - mc) * vec2(asp, 1.0);
	float r = length(d);
	float lens = monocle * (1.0 - smoothstep(0.155, 0.16, r));
	uv = mix(uv, mc + (uv - mc) / 1.25, lens);
	vec3 c = textureLod(screen, uv, 0.0).rgb;
	if (wobble > 0.0) {  // zweites Bild leicht versetzt (Doppelt-Sehen)
		vec3 c2 = textureLod(screen, uv + vec2(0.006 * sin(TIME), 0.004) * wobble, 0.0).rgb;
		c = mix(c, c2, 0.35 * wobble);
	}
	c = mix(c, hue_shift(c, TIME * 0.6 + uv.x * 2.0), hue * 0.55);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, mix(vec3(l), c, 1.6), hue * 0.5);  // knallige Farben
	vec3 sep = vec3(l * 1.08, l * 0.88, l * 0.66);
	c = mix(c, sep, sepia * 0.6);
	c = mix(c, vec3(l) * vec3(0.95, 0.97, 1.0) + 0.06, haze * 0.3);
	float vig = smoothstep(0.35, 0.95, length((SCREEN_UV - 0.5) * vec2(asp, 1.0)));
	c = mix(c, vec3(0.45, 0.15, 0.6), vig * hue * 0.6);
	c = mix(c, vec3(0.25, 0.15, 0.05), vig * sepia * 0.7);
	c = mix(c, vec3(0.75), vig * haze * 0.35);
	float ring = monocle * smoothstep(0.15, 0.158, r) * (1.0 - smoothstep(0.172, 0.18, r));
	c = mix(c, vec3(1.0, 0.8, 0.3) * (0.8 + 0.4 * d.y / 0.17), ring);
	c += monocle * lens * vec3(0.06, 0.06, 0.08) * (1.0 - r / 0.16);  // Glanz im Glas
	// Kettchen vom Monokel nach unten
	float cx = mc.x + 0.02 + 0.06 * pow(max(0.0, SCREEN_UV.y - 0.58) * 2.0, 2.0);
	float chain = monocle * step(0.585, SCREEN_UV.y) * (1.0 - smoothstep(0.0015, 0.003, abs(SCREEN_UV.x - cx))) * step(0.5, fract(SCREEN_UV.y * 90.0));
	c = mix(c, vec3(1.0, 0.82, 0.35), chain);
	COLOR = vec4(c, 1.0);
}
