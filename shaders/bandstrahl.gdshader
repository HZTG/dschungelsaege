// Runde 216: Scheinwerfer-Kegel und Lichtkreise auf dem Boden, alle in einem Zeichen-Aufruf (bandbuehne.gd). Farbe je Strahl, Alpha = Stärke.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

varying vec4 farbe;

void vertex() { farbe = COLOR; }

void fragment() {
	float rand = 1.0 - abs(UV.x * 2.0 - 1.0);
	float a = 1.5 * pow(rand, 1.3) * pow(1.0 - UV.y, 1.1) + 0.25 * pow(rand, 5.0) * (1.0 - UV.y);
	if (UV2.x > 0.5) {   // Lichtkreis
		a = smoothstep(1.0, 0.55, length(UV * 2.0 - 1.0)) * 0.55;
	}
	ALBEDO = farbe.rgb * a * farbe.a;
}
