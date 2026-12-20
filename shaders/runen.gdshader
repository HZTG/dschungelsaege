// Update 91 (Adrian: "Runen auf der Waffe wie auf der Axt in God of War"): eingravierte Runen-Zeichen auf der
// Klinge, die einzeln atmen und beim Hacken der Reihe nach hell aufleuchten. Overlay (additiv) auf werkzeug.glb.
// Objektraum: Stiel entlang +Y, Klinge zeigt nach -Z, flache Seiten zeigen nach +/-X.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec4 farben[4];
uniform int anzahl = 1;
uniform float ladung = 0.0;   // 0 ruhig .. 1 voll aufgeladen (beim Hacken / Werfen)
uniform float zelle = 0.055;  // Groesse eines Zeichens in Metern (Objektraum)

varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * t);
}

// Ein Runen-Zeichen im Stil des alten Futhark: senkrechter Stamm plus zwei bis vier schraege Aeste
float rune(vec2 f, float h) {
	float d = seg(f, vec2(0.5, 0.12), vec2(0.5, 0.88));
	float bits = floor(h * 256.0);
	float n = 0.0;
	if (mod(bits, 2.0) >= 1.0) { d = min(d, seg(f, vec2(0.5, 0.88), vec2(0.8, 0.66))); n += 1.0; }
	if (mod(floor(bits / 2.0), 2.0) >= 1.0) { d = min(d, seg(f, vec2(0.5, 0.62), vec2(0.8, 0.40))); n += 1.0; }
	if (mod(floor(bits / 4.0), 2.0) >= 1.0) { d = min(d, seg(f, vec2(0.5, 0.88), vec2(0.2, 0.66))); n += 1.0; }
	if (mod(floor(bits / 8.0), 2.0) >= 1.0) { d = min(d, seg(f, vec2(0.5, 0.40), vec2(0.2, 0.18))); n += 1.0; }
	if (mod(floor(bits / 16.0), 2.0) >= 1.0) { d = min(d, seg(f, vec2(0.5, 0.62), vec2(0.8, 0.84))); n += 1.0; }
	if (n < 1.5) { d = min(d, seg(f, vec2(0.5, 0.5), vec2(0.82, 0.22))); d = min(d, seg(f, vec2(0.5, 0.5), vec2(0.18, 0.78))); }
	return d;
}

void fragment() {
	float face = abs(ln.x);
	// nur auf den flachen Seiten der Klinge (nicht am Stiel, nicht an der Schneide)
	float on = smoothstep(0.55, 0.8, face) * smoothstep(0.05, 0.09, abs(lp.z));
	vec2 uv = vec2(lp.z, lp.y) / zelle;
	vec2 c = floor(uv);
	vec2 f = fract(uv);
	float h = h21(c);
	float d = rune(f, h);
	float strich = 1.0 - smoothstep(0.06, 0.11, d);
	float halo = (1.0 - smoothstep(0.08, 0.32, d)) * 0.35;
	float da = step(0.3, h21(c + 17.0));  // manche Felder bleiben leer
	// jedes Zeichen atmet fuer sich; beim Hacken laeuft eine Welle die Klinge entlang
	float atem = 0.45 + 0.25 * sin(TIME * 1.6 + h * 6.283);
	float welle = smoothstep(0.75, 1.0, sin(TIME * 7.0 + c.x * 0.9 - c.y * 0.4)) * ladung;
	float hell = atem * (0.6 + 0.6 * ladung) + welle * 1.6;
	int k = int(h * 97.0) % max(anzahl, 1);
	vec3 col = farben[k].rgb;
	float m = (strich + halo) * da * on;
	ALBEDO = col * m * hell + vec3(1.0) * strich * da * on * welle * 0.5;
	ALPHA = 1.0;
}
