// Update 57 (Adrian: "mehr lebhafte baeume"): Baumkronen wiegen im Wind (Boeen laufen als Welle durch den Wald,
// Blaetter flattern), Licht von oben, jede Krone etwas anders gefaerbt, manche bluehen oder tragen Fruechte,
// Sonnenflecken wandern ueber das Laub. Laub-Textur triplanar in Weltkoordinaten (wie vorher StandardMaterial).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float scale = 0.35;
uniform vec4 tint : source_color = vec4(1.0);
uniform float wind = 1.0;       // 0 = windstill, >1 = Sturm
uniform bool mob_fade = false;
uniform bool bluete = true;   // Nadelbaeume (Kegel-Kronen) bluehen nicht

uniform bool faellt = false;  // Überarbeitung C: kippender Baum, Muster hängt an der Krone (ruhe = Lage beim Stehen)
uniform mat4 ruhe;

varying vec3 wpos;
varying vec3 wnrm;
varying float seed;
varying float hgt;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	vec3 origin = faellt ? ruhe[3].xyz : MODEL_MATRIX[3].xyz;
	seed = hash(floor(origin.xz * 1.7));
	hgt = clamp((VERTEX.y + 0.6) / 1.5, 0.0, 1.0);  // 0 unten an der Krone (sitzt am Stamm), 1 oben
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = 0.55 + 0.45 * sin(TIME * 0.45 - origin.x * 0.018 - origin.z * 0.011);  // Boee wandert durch den Wald
	float sway = sin(TIME * (1.1 + seed * 0.4) + seed * 6.28) * 0.22 * gust;
	float flutter = sin(TIME * 7.0 + w.x * 2.3 + w.y * 3.1 + w.z * 1.7) * 0.05;
	vec3 off = vec3(sway + flutter, flutter * 0.6, sway * 0.6 - flutter) * wind * hgt * hgt;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * off);
	wpos = faellt ? (ruhe * vec4(VERTEX, 1.0)).xyz : w + off;
	wnrm = normalize(((faellt ? ruhe : MODEL_MATRIX) * vec4(NORMAL, 0.0)).xyz);
}

vec3 tri(vec3 p, vec3 n) {
	vec3 b = pow(abs(n), vec3(4.0));
	b /= (b.x + b.y + b.z);
	return texture(tex, p.zy).rgb * b.x + texture(tex, p.xz).rgb * b.y + texture(tex, p.xy).rgb * b.z;
}

void fragment() {
	if (mob_fade && clamp((length(VERTEX) - 6.0) / 5.0, 0.0, 1.0) < hash(floor(FRAGCOORD.xy))) {
		discard;
	}
	vec3 pat = tri(wpos * scale, wnrm);
	vec3 base = COLOR.rgb * tint.rgb;
	base *= vec3(0.92 + 0.16 * seed, 0.95 + 0.1 * fract(seed * 7.3), 0.9 + 0.12 * fract(seed * 3.1));  // jede Krone anders
	float top = clamp(wnrm.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = base * pat * mix(0.72, 1.12, top) * mix(0.85, 1.0, hgt);
	// Sonnenflecken, die langsam wandern
	vec2 sc = floor(wpos.xz * 1.5 + vec2(TIME * 0.12, TIME * 0.07));
	float sun = step(0.86, hash(sc)) * step(0.2, wnrm.y);
	col *= 1.0 + sun * 0.16;
	// Bluetenbaeume (pink/weiss) und Fruchtbaeume (orange), nur ein Teil der Kronen
	vec3 cell = floor(wpos * 5.0);
	float h = hash(cell.xz + cell.y * 17.0);
	if (bluete && seed > 0.9 && h > 0.9 && wnrm.y > -0.2) {
		col = mix(vec3(1.0, 0.62, 0.78), vec3(1.0, 0.95, 0.95), step(0.96, h));
	} else if (seed < 0.06 && h > 0.95 && wnrm.y > -0.4) {
		col = vec3(1.0, 0.55, 0.15);
	}
	ALBEDO = col;
	BACKLIGHT = base * 0.35;  // Licht scheint durch die Blaetter
}
