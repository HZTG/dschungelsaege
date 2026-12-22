// Maske zum Umriss (interact.gd): die Form des Modells, unsichtbar, ganz vorn in der Tiefe. Danach gezeichnete Hüllen
// (umriss.gdshader) sieht man so nur noch außen um die ganze Form, nie als Linien zwischen Kopf, Bauch und Armen.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_always;  // Tiefen-Test bleibt an: ohne ihn schreibt die Karte auch keine Tiefe

void vertex() {
	vec4 c = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 vorn = PROJECTION_MATRIX * vec4(0.0, 0.0, -0.12, 1.0);
	POSITION = vec4(c.xy, vorn.z / vorn.w * c.w, c.w);
}

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
