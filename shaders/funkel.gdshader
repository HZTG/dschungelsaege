// zonen183: durchsichtige Lichtstrahlen der Funkel-Grotte (spaet_grotte.gd). Nach oben hin (bis hoehe) schwächer, am Rand weich.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 farbe : source_color = vec4(1.0);
uniform float hoehe = 0.0;     // 0 = überall gleich hell
uniform float hell = 0.5;
varying float oben;
void vertex() { oben = VERTEX.y; }
void fragment() {
	float f = hoehe > 0.0 ? clamp(1.0 - oben / hoehe, 0.0, 1.0) : 1.0;
	float rand = abs(dot(NORMAL, VIEW));
	ALBEDO = COLOR.rgb * farbe.rgb;
	ALPHA = hell * f * (0.35 + 0.65 * floor(rand * 4.0) / 3.0) * (0.92 + 0.08 * sin(TIME * 3.0));
}
