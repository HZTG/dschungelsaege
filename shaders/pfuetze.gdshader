// Runde 212: Pfützen mit Ringen, und bei Regen spritzt das Wasser hoch (unwetter.gd setzt regen, klima.gd baut das Netz).
// UV2.x = 1: aufrechtes Viereck eines Spritzers (UV = Ecke), sonst Wasserfläche. COLOR.a = Deckung zum Rand hin
shader_type spatial;
render_mode cull_disabled, shadows_disabled, world_vertex_coords, depth_draw_never;

uniform float regen = 0.0;
varying float deck;
varying flat float spritz;
varying vec3 wo;
varying flat float phase;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	deck = COLOR.a;
	spritz = UV2.x;
	phase = 0.0;
	if (UV2.x > 0.5) {
		float t = TIME * 1.9 + hash(VERTEX.xz * 3.0) * 9.0;
		float f = fract(t);
		vec3 quer = normalize(cross(vec3(0.0, 1.0, 0.0), VERTEX - CAMERA_POSITION_WORLD) + vec3(1e-5));
		deck = step(UV2.y, regen) * (1.0 - f * f) * 0.85;
		VERTEX += deck <= 0.0 ? vec3(0.0) : quer * UV.x * 0.8 + vec3(0.0, UV.y * 0.55, 0.0);
		phase = f;
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
	wo = VERTEX;
}

void fragment() {
	if (spritz > 0.5) {
		float x = abs(UV.x) * 2.0;
		ALBEDO = vec3(0.8, 0.88, 0.95);
		float hoch = 4.0 * phase * (1.0 - phase);  // fünf Tropfen in einem Bogen, wie in regen.gdshader
		float t1 = max(abs(x - 0.1 - 0.85 * phase) * 0.4, abs(UV.y - 0.04 - hoch * 0.5) * 0.55);
		float t2 = max(abs(x - 0.06 - 0.45 * phase) * 0.4, abs(UV.y - 0.04 - hoch * 0.78) * 0.55);
		float t3 = max(x * 0.4, abs(UV.y - 0.04 - hoch * 0.92) * 0.55);
		ALPHA = deck * step(min(t1, min(t2, t3)), 0.026);
		ROUGHNESS = 0.5;
	} else {
		float ring = 0.0;
		if (regen > 0.01) {
			vec2 g = wo.xz * 3.2;
			vec2 z = floor(g);
			float t = TIME * 1.5 + hash(z) * 5.0;
			float f = fract(t);
			vec2 m = 0.35 + 0.3 * vec2(hash(z + floor(t)), hash(z - floor(t)));
			ring = smoothstep(0.07, 0.0, abs(length(fract(g) - m) - f * 0.34)) * (1.0 - f) * step(hash(z + 7.0), regen);
		}
		ALBEDO = mix(vec3(0.085, 0.147, 0.214), vec3(0.6, 0.7, 0.8), ring * 0.8);
		ROUGHNESS = 0.05;
		METALLIC = 0.3;
		ALPHA = deck * 0.85;
	}
}
