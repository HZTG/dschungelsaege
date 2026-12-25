// Update 195: bemalt ein großes Spaß-Ding ab Runde 2 von unten nach oben (wuensche.gd). Liegt als zweite Schicht über dem Ding, Farben und
// Muster darunter bleiben zu sehen. cull_disabled: manche Modelle (Elefant, Karussell-Tiere) haben umgedrehte Flächen.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_lambert_wrap, specular_disabled, shadows_disabled;

uniform vec4 neu : source_color = vec4(1.0);
uniform vec4 alt : source_color = vec4(0.0);
uniform float grenze = 0.0;       // Welt-Höhe, bis zu der schon bemalt ist
varying vec3 welt;

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 f = welt.y < grenze ? neu : alt;
	if (f.a < 0.01) {
		discard;
	}
	float rand = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float streif = smoothstep(0.93, 1.0, sin(welt.y * 0.9 + welt.x * 0.5 - TIME * 1.3));
	ALBEDO = f.rgb;
	EMISSION = f.rgb * (0.12 + rand * 0.5) + vec3(1.0, 0.95, 0.85) * streif * 0.35;
	ALPHA = 0.62;
}
