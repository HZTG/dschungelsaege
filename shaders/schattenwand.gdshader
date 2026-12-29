shader_type spatial;
// Update 213: Leinwand im Schattentheater. Bild: rot = Hände 1, grün = Hände 2, blau = Kulisse, dunkel heißt Schatten.
// Je näher die Hände an der Lampe sind, desto weicher wird ihr Rand. Die Kulisse ist nur halb dunkel, damit die Figuren davor klar bleiben.
render_mode cull_disabled, specular_disabled, shadows_disabled;
uniform sampler2D bild : filter_linear, repeat_disable;
uniform float an = 0.0;
uniform vec3 weich = vec3(0.004, 0.004, 0.003);
uniform float flacker = 1.0;
const vec2 STELLE[8] = { vec2(1.0, 0.0), vec2(-0.7, 0.7), vec2(0.0, -1.0), vec2(0.7, 0.7), vec2(-0.5, 0.0), vec2(0.35, -0.35), vec2(0.0, 0.5), vec2(-0.7, -0.7) };

void fragment() {
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		vec2 o = STELLE[i] * vec2(0.5625, 1.0);
		s.r += texture(bild, UV + o * weich.r).r;
		s.g += texture(bild, UV + o * weich.g).g;
	}
	s = vec3(s.rg / 8.0, (texture(bild, UV + vec2(weich.b, 0.0)).b + texture(bild, UV - vec2(weich.b, 0.0)).b + texture(bild, UV + vec2(0.0, weich.b)).b) / 3.0);
	float r = length((UV - vec2(0.5, 0.48)) * vec2(1.6, 1.0));
	vec3 licht = mix(vec3(1.0, 0.80, 0.46), vec3(0.93, 0.58, 0.27), smoothstep(0.08, 0.95, r)) * flacker;
	licht *= 1.0 - 0.05 * smoothstep(0.996, 1.0, abs(sin(UV.y * 9.5)));   // Nähte im Stoff
	vec3 farbe = mix(licht * vec3(0.62, 0.42, 0.30), licht, s.b);
	farbe = mix(vec3(0.43, 0.25, 0.20) * min(flacker, 1.0), farbe, min(s.r, s.g));
	ALBEDO = mix(vec3(0.86, 0.80, 0.66), vec3(0.0), an);
	ROUGHNESS = 1.0;
	EMISSION = farbe * farbe * an * 1.15;
}
