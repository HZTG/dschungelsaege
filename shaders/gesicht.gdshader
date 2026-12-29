shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Update 214: Augen und Mund aller Figuren und Tiere aus den Modell-Dateien (gesicht.gd). Sie blinzeln von allein, und wer redet, macht
// den Mund auf und zu. Kein Teil und kein Zeichen-Aufruf mehr als vorher, der Rechner merkt davon nichts.
uniform vec4 farbe : source_color = vec4(1.0);
uniform float mitte = 0.0;    // Höhe der Augen oder des Mundes im Modell
uniform float halb = 0.1;     // halbe Höhe des Augenweiß
uniform float phase = 0.0;    // damit nicht alle zugleich blinzeln
uniform bool mund = false;
uniform float redet = 0.0;    // 0 zu, 1 weit offen. Keine instance uniform: davon verträgt der einfache Renderer nur 256 Figuren-Teile

void vertex() {
	if (mund) {
		VERTEX.y += redet * (VERTEX.y > mitte ? 0.006 : -0.036);
	} else if (abs(VERTEX.y - mitte) < halb + 0.02) {
		float t = fract((TIME + phase) / 4.3) * 4.3;
		float zu = min(max(1.0 - abs(t - 0.1) / 0.1, 0.0) * 1.4, 1.0);
		VERTEX.y = mix(VERTEX.y, mitte - halb * 0.2 + (VERTEX.y - mitte) * 0.12, zu);
		COLOR.rgb *= 1.0 - 0.9 * step(0.95, zu);
	}
}

void fragment() {
	ALBEDO = farbe.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
}
