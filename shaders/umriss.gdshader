// Umriss um das Ding, das [E] nehmen würde (interact.gd): Hülle etwas größer als das Modell, golden pulsierend
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform vec3 farbe : source_color = vec3(1.0, 0.74, 0.16);

void fragment() {
	ALBEDO = farbe * (0.92 + 0.22 * sin(TIME * 4.5));
	ALPHA = 1.0;  // durchsichtige Runde: erst die Maske (umriss_maske.gdshader), dann die Hülle
}
