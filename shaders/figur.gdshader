shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Runde 218: ein Stoff für die ganze Figur (figurbau.gd). Jedes Gelenk ist ein Netz mit einer Fläche, egal was man anhat.
// COLOR = Farbe (sRGB), COLOR.a = Höhe für "oben hell, unten dunkler". CUSTOM0 = zweite Farbe, .a = Muster-Feld.
// Update 214: UV.x = Körnung-Feld + 10 * Rolle (figurbau.ROLLE): so beugen sich Ellbogen und Knie, Augen blinzeln und der Bart
// schwingt, ohne ein Teil oder einen Zeichen-Aufruf mehr. Die Werte dafür (haltung) setzt bewegung.gd. UV.y = wie locker der Umhang hier hängt (0 = fest).
uniform sampler2DArray kacheln : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2DArray tattoos : filter_linear_mipmap, repeat_disable;   // Runde 222: je Motiv ein Bild, r Farbe, g dunkle Linie, b heller Glanz
uniform float wehen = 0.0;   // 0 steht .. 1 rennt
uniform vec4 beize : source_color = vec4(0.0);   // Holztafel (mitspieler.gd): so viel Holzfarbe liegt darüber, dazu überall Maserung
uniform float lupf = 0.0;    // 1 = sitzt oder reitet: der Umhang liegt hinten auf

// Arm, Bein: Beugung, Höhe des Gelenks. Kopf: Zeit bis zum Blinzeln (unter 0 = Augen zu), Mund offen, Bart nach vorn, Bart zur Seite
instance uniform vec4 haltung = vec4(0.0);

const float AUGE_Y = 0.112;   // Augen und Mund im Kopf-Raum (art/figur218.py: EZ, MZ)
const float MUND_Y = -0.105;
const vec3 OBEN = vec3(1.0, 0.97, 0.9);
const vec3 UNTEN = vec3(0.58, 0.58, 0.64);

varying vec3 ort;
varying vec3 nor;
varying flat vec4 zwei;
varying flat float feld;

// Runde 222: Tattoo auf der Haut. w = figurbau.tattoo(). Um den Arm gewickelt, auf Brust und Rücken von vorn und hinten
vec3 tattoo(vec3 haut, vec3 farbe, float w, vec3 p, vec3 n) {
	int c = int(w + 0.5) - 100;
	int platz = (c / 8) % 8;
	float gr = float(c / 64) / 100.0;
	vec2 q;
	if (platz < 4) {
		float se = platz % 2 == 0 ? 1.0 : -1.0;
		bool unten = platz < 2;
		q = vec2(-se * atan(p.z + (unten ? 0.02 : 0.0), se * p.x - 0.012) * 0.095, p.y + (unten ? 0.335 : 0.16)) / mix(unten ? 0.075 : 0.085, unten ? 0.12 : 0.15, gr);
	} else {
		float se = platz == 4 ? -1.0 : 1.0;
		if (n.z * se < 0.05) {
			return haut;
		}
		q = vec2(p.x * se, p.y - (platz == 4 ? 1.0 : 1.02)) / mix(0.12, 0.27, gr);
	}
	if (max(abs(q.x), abs(q.y)) > 1.0) {
		return haut;
	}
	vec3 t = texture(tattoos, vec3(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5, float(c % 8))).rgb;
	haut = mix(haut, farbe, t.r);
	haut = mix(haut, vec3(1.0, 0.9, 0.72), t.b);
	return mix(haut, vec3(0.012, 0.01, 0.025), t.g);
}

vec3 lin(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	ort = VERTEX;
	nor = NORMAL;
	zwei = vec4(lin(CUSTOM0.rgb), CUSTOM0.a);
	float rolle = floor(UV.x * 0.1 + 0.001);
	feld = UV.x - rolle * 10.0;
	COLOR.rgb = lin(COLOR.rgb);
	if (rolle == 1.0) {
		float a = haltung.x * smoothstep(haltung.y + 0.05, haltung.y - 0.05, VERTEX.y);
		mat2 d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		VERTEX.yz = d * (VERTEX.yz - vec2(haltung.y, 0.0)) + vec2(haltung.y, 0.0);
		NORMAL.yz = d * NORMAL.yz;
	} else if (rolle == 2.0 && beize.a == 0.0) {
		float t = fract((TIME + haltung.x) / 3.9) * 3.9;
		float zu = haltung.x < 0.0 ? 1.0 : max(1.0 - abs(t - 0.1) / 0.1, 0.0) + max(1.0 - abs(t - 2.5) / 0.09, 0.0) * step(0.5, fract((TIME + haltung.x) / 11.7));
		VERTEX.y = mix(VERTEX.y, AUGE_Y - 0.02 + (VERTEX.y - AUGE_Y) * 0.12, min(zu * 1.4, 1.0));
		COLOR.rgb = mix(COLOR.rgb, vec3(0.03, 0.02, 0.02), step(0.95, zu * 1.4));  // zu: ein dunkler Strich
	} else if (rolle == 3.0) {
		VERTEX.y += haltung.y * (VERTEX.y > MUND_Y ? 0.008 : -0.045);
	} else if (rolle == 4.0) {
		float tief = clamp((-0.12 - VERTEX.y) * 2.2, 0.0, 1.2);
		VERTEX.z += (VERTEX.z < 0.0 ? -haltung.z : haltung.z) * tief;
		VERTEX.x += haltung.w * tief;
		VERTEX.y += haltung.y * 0.018 * step(VERTEX.y, MUND_Y);
	} else if (rolle == 5.0) {
		VERTEX.y += haltung.y * 0.014;
	}
	float w = UV.y;
	if (w > 0.0) {
		VERTEX.z += w * w * (wehen * 0.5 + lupf * 0.45) + w * sin(TIME * (2.0 + wehen * 7.0) + VERTEX.x * 5.0 + w * 3.0) * (0.012 + 0.035 * wehen);
		VERTEX.y += w * (wehen * 0.12 + lupf * 0.5);
	}
}

void fragment() {
	vec3 a = abs(nor);
	vec2 p = a.y > a.x && a.y > a.z ? ort.xz : (a.x > a.z ? ort.zy : ort.xy);
	vec3 farbe = COLOR.rgb;
	float m = floor(zwei.a + 0.5);
	if (m >= 100.0) {
		farbe = tattoo(farbe, zwei.rgb, zwei.a, ort, nor);
	} else if (m > 0.0) {
		vec3 t = texture(kacheln, vec3(p.x, -p.y, m)).rgb;
		farbe = mix(farbe, zwei.rgb, t.r);
		farbe = mix(farbe, vec3(1.0), t.g * 0.35) * (1.0 - t.b * 0.4);
	}
	farbe = mix(farbe, beize.rgb, beize.a);
	ALBEDO = farbe * texture(kacheln, vec3(p.x * 0.5, -p.y * 0.5, beize.a > 0.0 ? 7.0 : floor(feld + 0.5))).rgb * mix(UNTEN, OBEN, smoothstep(0.0, 1.0, COLOR.a));
	ROUGHNESS = 1.0;
}
