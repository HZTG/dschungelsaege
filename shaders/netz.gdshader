shader_type spatial;
// Update 153 (netze.gd): zeichnet viele verschmolzene Teile wie ihr StandardMaterial3D (Triplanar im Raum des Teils, Vertex-Farbe).
// netze.gd setzt die render_mode-Zeile je Material-Art ein.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform highp sampler2D daten : filter_nearest, repeat_disable; // je Fläche eine Zeile: 0-2 Netz -> Teil, 3 Farbe+Kachel, 4 Rauheit/Metall/Glanz/an, 5 Leuchten+Vertexfarbe, 6 Kachelgröße
uniform sampler2DArray kacheln : source_color, filter_nearest, repeat_enable;

varying vec3 stelle;
varying vec3 gewicht;
varying flat vec4 farbe;
varying flat vec4 stoff;
varying flat vec4 licht;
varying float weiss;  // Runde 215: Schnee auf Dächern und Laub im Camp
global uniform float camp_schnee;

void vertex() {
	int z = int(CUSTOM0.x + 0.5);
	stoff = texelFetch(daten, ivec2(4, z), 0);
	farbe = texelFetch(daten, ivec2(3, z), 0);
	licht = texelFetch(daten, ivec2(5, z), 0);
#ifdef HANDY  // Runde 212: Stelle und Richtung im Raum des Teils stehen schon an jeder Ecke (netze._flaeche). Vorher las jede Ecke im Camp vier Bildpunkte mehr
	stelle = CUSTOM1.xyz;
	gewicht = abs(CUSTOM2.xyz);
#else
	vec4 r0 = texelFetch(daten, ivec2(0, z), 0);
	vec4 r1 = texelFetch(daten, ivec2(1, z), 0);
	vec4 r2 = texelFetch(daten, ivec2(2, z), 0);
	vec4 p = vec4(VERTEX, 1.0);
	stelle = vec3(dot(r0, p), dot(r1, p), dot(r2, p)) * texelFetch(daten, ivec2(6, z), 0).xyz * vec3(1.0, -1.0, 1.0);
	gewicht = abs(vec3(dot(cross(r1.xyz, r2.xyz), NORMAL), dot(cross(r2.xyz, r0.xyz), NORMAL), dot(cross(r0.xyz, r1.xyz), NORMAL))); // Umkehr-Transponierte bis auf den Faktor, der gleich wegfällt
	gewicht /= dot(gewicht, vec3(1.0));
#endif
	weiss = 0.0;
	if (camp_schnee > 0.0) {
		vec3 welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		weiss = camp_schnee * smoothstep(0.25, 0.5, normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y) * step(stoff.a > 1.5 ? 1.6 : 3.1, welt.y) * step(distance(welt.xz, vec2(0.0, 270.0)), 104.0);
	}
	if (stoff.a < 0.5) {
		VERTEX = vec3(0.0); // versteckt: alle Ecken auf einem Punkt
	}
}

void fragment() {
#ifdef HANDY  // Runde 202: nur die Kachel der Seite, die am meisten zählt, statt immer drei
	vec2 ort = gewicht.y > max(gewicht.x, gewicht.z) ? stelle.xz : (gewicht.x > gewicht.z ? stelle.zy * vec2(-1.0, 1.0) : stelle.xy);
	vec3 t = textureLod(kacheln, vec3(ort, farbe.a), 0.0).rgb;
#else
	vec3 t = texture(kacheln, vec3(stelle.xy, farbe.a)).rgb * gewicht.z;
	t += texture(kacheln, vec3(stelle.xz, farbe.a)).rgb * gewicht.y;
	t += texture(kacheln, vec3(stelle.zy * vec2(-1.0, 1.0), farbe.a)).rgb * gewicht.x;
#endif
	ALBEDO = farbe.rgb * t * mix(vec3(1.0), COLOR.rgb, licht.a);
	if (weiss > 0.0 && FRONT_FACING) {
		ALBEDO = mix(ALBEDO, vec3(0.8, 0.88, 0.98) * (0.82 + 0.18 * t.g), weiss);
	}
	ROUGHNESS = stoff.r;
	METALLIC = stoff.g;
	SPECULAR = stoff.b;
	EMISSION = licht.rgb;
}
