shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Runde 218: ein Stoff für die ganze Figur (figurbau.gd). Jedes Gelenk ist ein Netz mit einer Fläche, egal was man anhat.
// COLOR = Farbe (sRGB), COLOR.a = Höhe für "oben hell, unten dunkler". CUSTOM0 = zweite Farbe, .a = Muster-Feld / 255.
// UV.x = Körnung-Feld, UV.y = wie locker der Umhang hier hängt (0 = fest).
uniform sampler2DArray kacheln : source_color, filter_nearest_mipmap, repeat_enable;
uniform float wehen = 0.0;   // 0 steht .. 1 rennt
uniform vec4 beize : source_color = vec4(0.0);   // Holztafel (mitspieler.gd): so viel Holzfarbe liegt darüber, dazu überall Maserung
uniform float lupf = 0.0;    // 1 = sitzt oder reitet: der Umhang liegt hinten auf

const vec3 OBEN = vec3(1.0, 0.97, 0.9);
const vec3 UNTEN = vec3(0.58, 0.58, 0.64);

varying vec3 ort;
varying vec3 nor;
varying flat vec4 zwei;
varying flat float feld;

vec3 lin(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	ort = VERTEX;
	nor = NORMAL;
	zwei = vec4(lin(CUSTOM0.rgb), CUSTOM0.a);
	feld = UV.x;
	COLOR.rgb = lin(COLOR.rgb);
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
	float m = floor(zwei.a * 255.0 + 0.5);
	if (m > 0.0) {
		vec3 t = texture(kacheln, vec3(p.x, -p.y, m)).rgb;
		farbe = mix(farbe, zwei.rgb, t.r);
		farbe = mix(farbe, vec3(1.0), t.g * 0.35) * (1.0 - t.b * 0.4);
	}
	farbe = mix(farbe, beize.rgb, beize.a);
	ALBEDO = farbe * texture(kacheln, vec3(p.x * 0.5, -p.y * 0.5, beize.a > 0.0 ? 7.0 : floor(feld + 0.5))).rgb * mix(UNTEN, OBEN, smoothstep(0.0, 1.0, COLOR.a));
	ROUGHNESS = 1.0;
}
