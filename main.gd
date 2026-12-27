extends Node3D
## Dschungelsaege: Hauptszene. Welt, Menues, Netzwerk, Wirtschaft und Spielstand.
## Der Host (Spieler 1) entscheidet ueber alles Wichtige; die anderen bekommen Kopien.

const Rauch := preload("res://rauch.gd")
const VERSION := 209  # bei jedem Update erhoehen (fuer eine neue .exe auch BUILD_VERSION in boot.gd)
const PORT_STD := 7777
var PORT := PORT_STD  # Testläufe nebeneinander: --port=N
const LAN_PORT := 7778
const SAVE_PATH := "user://spielstand.json"
const SACHEN := preload("res://sachen.gd")  # Update 194: alte Kennungen umrechnen, Museums-Funde
const SPEICHER := preload("res://speicher.gd")  # Update 158
const UPDATEPRUEF := preload("res://updatepruef.gd")
const ABLAGE := preload("res://ablage.gd")
const PROBE := preload("res://probe.gd")  # Update 167
const AUTOSAVE_SECONDS := 30.0  # Update 70: hoechstens 30 s Fortschritt verlieren
const DAY_SECONDS := 720.0

const LP := preload("res://lagerplan.gd")  # Update 132: eine Tabelle für alle Plätze im Camp
const SPAWN := Vector3(0, 1, 279)
const FIRE_POS := Vector3(0, 0, 270)  # Lagerfeuer im Lager (Fisch grillen)
const CENTER := Vector3(0, 0, 270)   # Mitte des Camps, die Zonen liegen als Ringe darum
# Aussenradius der Zonen: Zone z geht von ZR[z-1] bis ZR[z]
# Update 49: riesige Karte mit 25 Zonen, nach aussen werden die Zonen breiter
# Update 132: das Camp ist doppelt so breit (vorher 34)
const ZR := [70.0, 104.0, 134.0, 164.0, 198.0, 234.0, 272.0, 318.0, 366.0, 416.0, 468.0, 522.0, 578.0, 636.0, 696.0, 758.0, 822.0, 888.0, 956.0, 1026.0, 1098.0, 1172.0, 1248.0, 1326.0, 1406.0, 1488.0]
const MAX_ZONE := 25
## Update 49: alte Zone (1..15, Spielstaende bis Update 48) -> neue Zone
const OLD_ZONE := [0, 1, 2, 4, 6, 7, 9, 10, 12, 13, 15, 16, 18, 20, 22, 25]
const CHUNK := 40.0
const BODY_R := 22.0        # so nah bekommen Baeume eine Kollision
const MAX_DROPS := 500
const GROUND_SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform vec2 camp;
uniform vec2 fab;
uniform vec2 hain;
uniform float camp_r = 67.0;
uniform sampler2D lager : filter_linear, repeat_disable;  // aus lagerplan.gd: Straße (R), Hausboden (G), Belag (B), Trittgras (A)
uniform float lager_m = 168.0;
uniform vec2 abgabe[5];  // Mitten der Abgabe-Kreise: dort liest man Schrift, kein bunter Randstein
#include "res://shaders/holzwelt.gdshaderinc"
uniform sampler2D licht : filter_linear, repeat_disable, hint_default_black;  // Lichtflecken der Laternen (campschmuck.gd)
uniform float nacht = 0.0;
uniform vec4 rand_farbe = vec4(0.0);  // Update 159 Camp-Farben: Wegsteine (a = 0: Farbe vom Viertel)
uniform float zr[26];
uniform vec3 ztint[27];  // Grasfarbe je Zone (linear)
uniform vec4 zpatch[27];  // Grafik: Flecken je Zone (Nadeln, Laub, Asche, Bluetenblaetter ...), a = Anteil
uniform vec3 grass_a : source_color = vec3(0.24, 0.52, 0.17);
uniform vec3 grass_b : source_color = vec3(0.42, 0.68, 0.24);
uniform vec3 dirt_a : source_color = vec3(0.4, 0.29, 0.17);
uniform vec3 dirt_b : source_color = vec3(0.52, 0.4, 0.25);
uniform vec3 weg_a : source_color = vec3(0.53, 0.41, 0.26);  // Camp-Wege: heller Sand statt roter Erde
uniform vec3 weg_b : source_color = vec3(0.68, 0.55, 0.37);
uniform vec3 stein_c : source_color = vec3(0.62, 0.59, 0.53);
uniform vec3 kies : source_color = vec3(0.62, 0.6, 0.55);
uniform vec3 spaene : source_color = vec3(0.85, 0.68, 0.4);
varying vec2 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
#ifdef BILD  // Handy: bodenbild.gd malt den Boden damit einmal in ein Bild, UV = Ort in der Welt
uniform float mass = 0.125;  // Meter je Bildpunkt
uniform vec3 insel[3];  // Runde 203: Wald-Inseln (x, z, Umkreis) mit eigener Gras- und Fleckenfarbe, sonst wie _insel_mat
uniform vec3 insel_gras[3];
uniform vec3 insel_fleck[3];
void vertex() { wp = UV; }
#else
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
#endif
// Update 50: gleiche Formel wie _warp/_dist_c in main.gd (krumme Zonenraender)
float zone_q(vec2 rel) {
	float d = length(rel);
	float a = atan(rel.y, rel.x);
	float nd = abs(mod(a + 1.5707963 + 3.14159265, 6.2831853) - 3.14159265);
	float amp = smoothstep(zr[0] + 10.0, zr[3], d) * smoothstep(0.1, 0.45, nd);
	return d * (1.0 + amp * (0.14 * sin(3.0 * a + 1.3) + 0.09 * sin(5.0 * a + 0.7 + d / 600.0) + 0.06 * sin(9.0 * a + 2.1 - d / 450.0)));
}
vec4 boden_farbe(vec2 ort, float nah) {  // a = so viel heller ist die Stelle weit weg (ohne Fugen)
	float weit_hell = 1.0;
	vec2 wq = ort;
	vec2 pp = (floor(ort * 8.0) + 0.5) / 8.0;  // Update 51: 8 Texel pro Meter (vorher 6), scharf
	// Halme "fliessen" im Wind: Rauschen in eine Richtung gestreckt
	vec2 fl = vec2(pp.x * 0.8 + pp.y * 0.6, (pp.y * 0.8 - pp.x * 0.6) * 3.5);
	float n = noise(pp * 0.04) * 0.45 + noise(pp * 0.17) * 0.25 + noise(fl * 0.5) * 0.2 + noise(pp * 0.8) * 0.1;
	n = floor(n * 5.0 + hash(floor(pp * 3.0)) * 0.55) / 5.0;  // Pixelart: harte Farbstufen + Krisseln
	vec3 ga = grass_a;
	vec3 gb = grass_b;
#ifdef BILD  // die Insel-Stoffe (_insel_mat) sind Kopien, und in einer Kopie rechnet Godot die Vorgabe-Farben nicht um: helleres Gras mit weniger Kontrast
	int hier = -1;
	for (int i = 0; i < 3; i++) { if (distance(pp, insel[i].xy) < insel[i].z) { hier = i; ga = pow(ga, vec3(0.4545)); gb = pow(gb, vec3(0.4545)); } }
#endif
	vec3 col = mix(ga, gb, n);
	// verschiedene Farbtoene: trockene, gelbliche Flecken und satte, blaeuliche Senken
	float hue = noise(pp * 0.025 + 13.7);
	col = mix(col, col * vec3(1.18, 1.08, 0.72), smoothstep(0.62, 0.8, hue) * 0.7);
	col = mix(col, col * vec3(0.82, 0.98, 1.12), smoothstep(0.38, 0.2, hue) * 0.6);
	// einzelne helle Halmspitzen und kleine Bluetenpunkte
	float sp = hash(floor(pp * 8.0) + 1.3);
	col *= 1.0 + step(0.93, sp) * 0.16 - step(sp, 0.05) * 0.12;
	col = mix(col, vec3(1.0, 0.92, 0.5), step(0.9965, hash(floor(pp * 8.0) + 5.1)) * 0.8);
	float d = length(pp - camp);
	// Camp: weiche Felder aus der Maske, Kante leicht gewellt statt zerrissen
	vec4 lm = texture(lager, (pp - camp) / lager_m + 0.5) * step(d, lager_m * 0.5);
	float welle = (noise(pp * 0.55) - 0.5) * 0.34 + (noise(pp * 1.7 + 4.0) - 0.5) * 0.16;
	float path = smoothstep(2.8, 1.4, abs(pp.y - camp.y) + noise(pp * 0.6) * 0.8) * step(abs(pp.x - camp.x), 81.0) * step(lager_m * 0.5, d);
	float fa = smoothstep(16.0, 12.0, length(pp - fab));
	float ha = smoothstep(15.0, 11.0, max(abs(pp.x - hain.x), abs(pp.y - hain.y))) * 0.35;
	// Update 49: Trampelpfade bis zum Rand (gleiche Formel wie trail_angle in main.gd) und Farbe je Zone
	float r = d;
	float ang = atan(pp.y - camp.y, pp.x - camp.x);
	float trail = 0.0;
	if (r > camp_r + 6.0 && zone_q(pp - camp) < zr[25]) {
		for (int k = 0; k < 7; k++) {
			float ta = float(k) * 6.2831853 / 7.0 + 0.3 + 0.22 * sin(r / 150.0 + float(k) * 1.7) * min(1.0, r / 250.0);
			float da = abs(mod(ang - ta + 3.14159265, 6.2831853) - 3.14159265) * r;
			trail = max(trail, smoothstep(2.3, 1.1, da + noise(pp * 0.6) * 0.7));
		}
	}
	float q = zone_q(pp - camp);
	int zi = 25;
	for (int i = 1; i < 26; i++) { if (q < zr[i]) { zi = i; break; } }
	if (q > zr[0]) {
		float zt = smoothstep(zr[zi] - 8.0, zr[zi], q);
		float zf = smoothstep(zr[0], zr[0] + 10.0, q);  // weich aus dem Camp heraus
		vec3 zc = mix(ztint[zi], ztint[zi + 1], zt);
		vec4 pa = mix(zpatch[zi], zpatch[zi + 1], zt);
#ifdef BILD
		if (hier >= 0) { zc = insel_gras[hier]; pa = vec4(insel_fleck[hier], 0.3); }
#endif
		float lum = dot(col, vec3(0.3, 0.59, 0.11)) / dot((ga + gb) * 0.5, vec3(0.3, 0.59, 0.11));
		col = mix(col, zc * lum, zf * 0.85);  // Zonenfarbe, Helligkeits-Muster bleibt
		float pn = noise(pp * 0.13 + 31.0) * 0.65 + noise(pp * 0.7 + 7.0) * 0.35;
		col = mix(col, pa.rgb * (0.85 + 0.3 * n), step(1.0 - pa.a, pn) * zf);
	}
	float dirt = clamp(max(max(path, trail) * 0.9, max(fa * 0.85, ha)), 0.0, 1.0);
	dirt = step(0.45 + (hash(floor(pp * 3.0) + 3.1) - 0.5) * 0.18, dirt);  // harte, leicht gepixelte Kante
	col = mix(col, mix(dirt_a, dirt_b, floor(noise(pp * 0.45) * 3.0 + hash(floor(pp * 2.0) + 7.7) * 0.5) / 3.0), dirt);
	if (lm.r + lm.g + lm.a > 0.02) {
		float korn = hash(floor(pp * 8.0) + 9.2);
		float str = lm.r + welle;
		float hof = lm.g + welle * 0.7;
		// festgetretenes, helleres Gras um Häuser und an Wegrändern
		float tritt = max(lm.a * 0.55, smoothstep(0.12, 0.5, max(str, hof)));
		col = mix(col, dot(col, vec3(0.3, 0.6, 0.1)) * vec3(1.32, 1.12, 0.5), tritt * 0.6);
		// Belag: Erde, Kies, Sägespäne
		vec3 erde = mix(weg_a, weg_b, floor((noise(pp * 0.5) * 0.7 + noise(pp * 2.1) * 0.3) * 4.0 + korn * 0.5) / 4.0);
		float bl = texelFetch(lager, ivec2(((pp - camp) / lager_m + 0.5) * vec2(textureSize(lager, 0))), 0).b;
		vec3 boden = erde * 0.86;
		if (bl > 0.7) { boden = mix(erde, spaene, 0.35 + 0.4 * step(0.45, noise(pp * 1.4)) * step(0.3, korn)); }
		else if (bl > 0.3) { boden = mix(erde, kies * (0.82 + 0.3 * hash(floor(pp * 4.0))), step(0.35, hash(floor(pp * 4.0) + 2.2))); }
		// Steinplatten: Hauptstraßen in versetzten Reihen (zum Rand hin lückig), der Platz in Ringen ums Feuer
		vec2 rel = pp - camp;
		bool platz = d < 13.6;
		vec2 sq = abs(rel.x) > abs(rel.y) ? rel.yx : rel;  // x = quer zur Straße, y = entlang
		vec2 stein = vec2(1.05, 0.8);
		if (platz) {
			float ring = floor(d / 0.9);
			float n_st = max(8.0, floor(ring * 5.0));
			sq = vec2((ang / 6.2831853 + 0.5) * n_st, d);
			stein = vec2(1.0, 0.9);
		}
		float reihe = floor(sq.y / stein.y);
		vec2 zq = vec2(sq.x / stein.x + (platz ? 0.0 : hash(vec2(reihe, 3.0)) * 0.7), sq.y / stein.y);
		vec2 zi2 = floor(zq);
		vec2 zf2 = fract(zq);
		float fuge = mix(0.8, step(0.09, zf2.x) * step(zf2.x, 0.95) * step(0.12, zf2.y), nah);
		float pflaster = platz ? step(3.4, d) * step(hash(zi2 + 11.0), 0.965)
			: step(d, 80.0) * step(abs(sq.x) + hash(zi2 + 0.5) * 1.3, 2.75) * step(hash(zi2 + 11.0), 0.9);
		vec3 platte = stein_c * (0.84 + 0.28 * hash(zi2 + 4.0)) * (0.95 + 0.1 * korn);
		platte *= mix(1.0, zf2.y > 0.86 ? 0.84 : (zf2.y < 0.26 ? 1.1 : 1.0), nah);
		if (platz && (reihe == 4.0 || reihe == 9.0 || reihe == 17.0)) { platte *= vec3(0.98, 0.76, 0.62); }  // rötliche Zierringe
		if (platz) { erde *= mix(0.55, 1.0, smoothstep(1.6, 4.5, d + noise(pp * 1.5))); }  // Ruß am Feuer
		vec3 weg = mix(erde, mix(erde * 0.68, platte, fuge), pflaster);
		weg *= 1.0 - 0.12 * smoothstep(0.75, 0.5, str);  // zum Rand etwas dunkler
		// Kante: Grasbüschel laufen über einen halben Meter in den Weg aus
		float franse = (korn - 0.5) * 0.2 + (hash(floor(vec2(pp.x * 8.0, pp.y * 3.0))) - 0.5) * 0.1;
		col = mix(col, boden, step(0.5, hof + franse));
		col = mix(col, weg, step(0.5, str + franse));
#ifdef BILD
		if (str + franse >= 0.5 && max(abs(rel.x), abs(rel.y)) < 81.0) {
			vec3 fern = mix(erde, mix(erde * 0.68, stein_c * (0.84 + 0.28 * hash(zi2 + 4.0)), 0.8), pflaster) * (1.0 - 0.12 * smoothstep(0.75, 0.5, str));
			weit_hell = clamp(dot(fern, vec3(1.0)) / max(dot(weg, vec3(1.0)), 0.01), 0.1, 1.9);
		}
#endif
		// Update 159: bunte Randsteine, jede Straßenseite in der Farbe ihres Viertels
		if (d > 14.2 && d < 69.0 && lm.r > 0.5 && lm.r < 0.62) {
			float lauf = (rel.x + rel.y) / 0.62;
			vec3 vf = rel.y > 0.0 ? (rel.x > 0.0 ? vec3(0.9, 0.32, 0.05) : vec3(0.1, 0.32, 0.88)) : (rel.x > 0.0 ? vec3(0.44, 0.19, 0.84) : vec3(0.83, 0.15, 0.1));
			if (abs(rel.x) < 6.0 && abs(rel.y) > 33.0) { vf = rel.y > 0.0 ? vec3(0.17, 0.68, 0.14) : vec3(0.07, 0.6, 0.45); }
			if (rand_farbe.a > 0.5) { vf = rand_farbe.rgb; }
			float st = hash(vec2(floor(lauf), 7.0));
			vec3 rs = mix(vf, stein_c, step(0.72, st)) * (0.8 + 0.3 * st) * (0.92 + 0.14 * korn);
			float frei = 1.0;
			for (int i = 0; i < 5; i++) { frei *= step(2.1, length(pp - abgabe[i])); }
			col = mix(col, rs, step(0.14, fract(lauf)) * frei);
		}
	}
	col *= 0.93 + hash(floor(wq * 6.0)) * 0.12;
	return vec4(col, weit_hell);
}
#ifdef BILD
void fragment() {
	vec4 f = boden_farbe(wp, 1.0);
	if (mass > 0.2) {  // das grobe Bild für die Ferne: Mittel aus sechzehn Stellen
		f = vec4(0.0);
		for (int i = 0; i < 16; i++) { f += boden_farbe(wp + (vec2(float(i % 4), float(i / 4)) - 1.5) * mass * 0.25, 0.0) / 16.0; }
	}
	COLOR = vec4(sqrt(f.rgb), f.a * 0.5);  // Wurzel: dunkle Farben behalten ihre Stufen
}
#else
void fragment() {
	float d = length((floor(wp * 8.0) + 0.5) / 8.0 - camp);
	vec3 col = boden_farbe(wp, 1.0 - smoothstep(0.06, 0.3, length(fwidth(wp)))).rgb;  // weit weg keine Fugen: flimmert nicht
	col = aus_holz(col, vec3(wp.x, 0.0, wp.y), vec3(0.0, 1.0, 0.0));
	ALBEDO = col;
	EMISSION = col * 0.05;  // Boden bleibt unter den Kronen lesbar
	if (nacht > 0.01 && d < lager_m * 0.5) { EMISSION += col * vec3(1.0, 0.6, 0.27) * texture(licht, (wp - camp) / lager_m + 0.5).r * nacht; }
	ROUGHNESS = 1.0;
}
#endif
"""
## Grafik: Boden je Zone [Grasfarbe, Fleckenfarbe, Fleckenanteil 0..1], Index = Zone (0 = Camp)
const ZONE_GROUND := [
	[Color(0.33, 0.6, 0.2), Color(0.4, 0.3, 0.18), 0.0],
	[Color(0.42, 0.64, 0.22), Color(0.62, 0.66, 0.3), 0.18],    # Bambus-Lichtung: hell, trockene Halme
	[Color(0.24, 0.47, 0.24), Color(0.48, 0.32, 0.18), 0.34],   # Kiefernhain: Nadelstreu
	[Color(0.2, 0.52, 0.22), Color(0.14, 0.38, 0.16), 0.3],     # Farn-Senke: sattes Moos
	[Color(0.36, 0.52, 0.2), Color(0.46, 0.38, 0.2), 0.22],     # Gummiwald: Laub
	[Color(0.48, 0.64, 0.18), Color(0.72, 0.64, 0.28), 0.26],   # Bananen-Hain: gelbe Blaetter
	[Color(0.54, 0.54, 0.24), Color(0.56, 0.38, 0.22), 0.3],    # Teak-Tal: trockenes Gras, rote Erde
	[Color(0.34, 0.5, 0.42), Color(0.58, 0.62, 0.6), 0.24],     # Nebelwald: graues Moos
	[Color(0.3, 0.55, 0.26), Color(0.8, 0.46, 0.68), 0.12],     # Orchideen-Hang: rosa Blueten
	[Color(0.44, 0.42, 0.2), Color(0.52, 0.26, 0.17), 0.34],    # Mahagoni-Schlucht: rote Erde
	[Color(0.44, 0.4, 0.24), Color(0.26, 0.25, 0.2), 0.42],    # Mangrovensumpf: Schlamm
	[Color(0.12, 0.42, 0.24), Color(0.08, 0.28, 0.18), 0.36],    # Lianen-Dickicht: dunkel
	[Color(0.4, 0.48, 0.35), Color(0.54, 0.54, 0.51), 0.3],     # Ebenholz-Hoehen: Fels
	[Color(0.38, 0.58, 0.26), Color(0.6, 0.58, 0.5), 0.26],     # Bambus-Schlucht: heller Stein
	[Color(0.58, 0.44, 0.18), Color(0.82, 0.38, 0.14), 0.4],    # Herbst-Ahornwald: Laub
	[Color(0.6, 0.57, 0.36), Color(0.3, 0.48, 0.25), 0.3],      # Mangroven-Ufer: Sand mit Gras
	[Color(0.42, 0.32, 0.28), Color(0.66, 0.26, 0.13), 0.16],     # Vulkanhang: Kohle, Glutrisse
	[Color(0.42, 0.42, 0.4), Color(0.3, 0.3, 0.3), 0.32],       # Aschewald: Asche
	[Color(0.38, 0.48, 0.56), Color(0.62, 0.8, 0.92), 0.16],    # Kristallgrotte: Kristallsplitter
	[Color(0.2, 0.3, 0.38), Color(0.36, 0.42, 0.78), 0.2],      # Leuchtpilz-Wald: Indigo-Moos
	[Color(0.52, 0.66, 0.56), Color(0.8, 0.85, 0.82), 0.26],    # Wolkenwald: Nebel-Moos
	[Color(0.42, 0.6, 0.3), Color(0.94, 0.68, 0.78), 0.34],     # Kirschbluetengarten: Blueten
	[Color(0.66, 0.58, 0.24), Color(0.88, 0.74, 0.3), 0.32],    # Goldener Hain
	[Color(0.26, 0.32, 0.5), Color(0.38, 0.4, 0.72), 0.22],     # Sternenwald
	[Color(0.58, 0.72, 0.7), Color(0.74, 0.7, 0.92), 0.24],     # Kristall-Hain: Prismen
	[Color(0.4, 0.3, 0.44), Color(0.55, 0.36, 0.68), 0.26],     # Uralt-Grenze
]
## Licht und Farbstil machen Farben kraeftiger: Bodenfarben vorher etwas entsaettigen (nicht zu bunt)
func _ground_mild(c: Color) -> Color:
	var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	return c.lerp(Color(l, l, l), 0.35)


const HAIN_POS := Vector3(-92, 0, 270)   # Ewiger Hain: waechst immer wieder nach
const WELT149 := "res://models/welt149.glb"  # art/welt149.py: Bauteile, Zäune, Fabrik-Kleinteile, Boss-Schmuck
const HAIN_HALF := 13.0
const HAIN_PRICE := 25000.0
const SIZE_R := [0.75, 1.0, 1.4]     # klein, mittel, dick
const SIZE_HP := [0.6, 1.0, 2.2]
const SIZE_WOOD := [1, 2, 3]
# Zonen: Gebiet, Holzart, Rinde, Blaetter, Kronenform
const ZONES := [
	{},
	{"name": "Bambus-Lichtung", "wood": "Bambus", "bark": Color(0.62, 0.8, 0.32), "leaf": Color(0.45, 0.85, 0.3)},
	{"name": "Kiefernhain", "wood": "Kiefer", "bark": Color(0.5, 0.33, 0.2), "leaf": Color(0.18, 0.52, 0.3)},
	{"name": "Farn-Senke", "wood": "Baumfarn", "bark": Color(0.42, 0.36, 0.22), "leaf": Color(0.3, 0.7, 0.25)},
	{"name": "Gummiwald", "wood": "Gummibaum", "bark": Color(0.58, 0.52, 0.44), "leaf": Color(0.3, 0.72, 0.25)},
	{"name": "Bananen-Hain", "wood": "Bananenholz", "bark": Color(0.55, 0.5, 0.3), "leaf": Color(0.55, 0.85, 0.2)},
	{"name": "Teak-Tal", "wood": "Teak", "bark": Color(0.62, 0.42, 0.22), "leaf": Color(0.45, 0.72, 0.2)},
	{"name": "Nebelwald", "wood": "Nebelholz", "bark": Color(0.5, 0.5, 0.56), "leaf": Color(0.45, 0.68, 0.62)},
	{"name": "Orchideen-Hang", "wood": "Orchideenholz", "bark": Color(0.45, 0.35, 0.3), "leaf": Color(0.9, 0.45, 0.75)},
	{"name": "Mahagoni-Schlucht", "wood": "Mahagoni", "bark": Color(0.58, 0.22, 0.15), "leaf": Color(0.28, 0.62, 0.2)},
	{"name": "Mangrovensumpf", "wood": "Mangrove", "bark": Color(0.52, 0.46, 0.34), "leaf": Color(0.5, 0.58, 0.24)},
	{"name": "Lianen-Dickicht", "wood": "Lianenholz", "bark": Color(0.28, 0.38, 0.22), "leaf": Color(0.1, 0.56, 0.34)},
	{"name": "Ebenholz-Höhen", "wood": "Ebenholz", "bark": Color(0.2, 0.15, 0.17), "leaf": Color(0.16, 0.42, 0.26)},
	{"name": "Bambus-Schlucht", "wood": "Schluchtbambus", "bark": Color(0.55, 0.68, 0.3), "leaf": Color(0.4, 0.75, 0.3)},  # Update 127 (war Wasserfall-Klippen)
	{"name": "Herbst-Ahornwald", "wood": "Ahorn", "bark": Color(0.5, 0.38, 0.28), "leaf": Color(0.95, 0.42, 0.12)},
	{"name": "Mangroven-Ufer", "wood": "Ufermangrove", "bark": Color(0.42, 0.36, 0.24), "leaf": Color(0.22, 0.5, 0.3)},  # Update 127 (war Eisenholz-Wald)
	{"name": "Vulkanhang", "wood": "Glutholz", "bark": Color(0.26, 0.12, 0.1), "leaf": Color(0.98, 0.45, 0.15)},
	{"name": "Aschewald", "wood": "Aschholz", "bark": Color(0.3, 0.28, 0.28), "leaf": Color(0.55, 0.55, 0.5)},
	{"name": "Kristallgrotte", "wood": "Kristallholz", "bark": Color(0.5, 0.72, 0.92), "leaf": Color(0.55, 0.88, 1.0)},
	{"name": "Leuchtpilz-Wald", "wood": "Mondholz", "bark": Color(0.35, 0.38, 0.6), "leaf": Color(0.45, 0.55, 0.95)},
	{"name": "Wolkenwald", "wood": "Wolkenholz", "bark": Color(0.5, 0.55, 0.46), "leaf": Color(0.78, 0.88, 0.82)},  # Update 127: moosiger Nebelwald
	{"name": "Kirschblütengarten", "wood": "Kirschholz", "bark": Color(0.45, 0.25, 0.22), "leaf": Color(1.0, 0.7, 0.82)},
	{"name": "Goldener Hain", "wood": "Goldholz", "bark": Color(0.82, 0.62, 0.2), "leaf": Color(1.0, 0.82, 0.25)},
	{"name": "Sternenwald", "wood": "Sternholz", "bark": Color(0.18, 0.2, 0.32), "leaf": Color(0.3, 0.35, 0.85)},
	{"name": "Kristall-Hain", "wood": "Prismenholz", "bark": Color(0.72, 0.8, 0.95), "leaf": Color(0.6, 0.95, 0.7)},  # Update 127 (war Regenbogen-Wald)
	{"name": "Uralt-Grenze", "wood": "Uraltholz", "bark": Color(0.42, 0.26, 0.42), "leaf": Color(0.62, 0.36, 0.88)},
	# Update 43: Insel-Baeume hinter dem Mega-Baum (t_zone MAX_ZONE+1..+3, Wert waechst mit eurer besten Zone mit)
	{"name": "Riesenpilz-Wald", "wood": "Riesenpilz", "bark": Color(0.95, 0.8, 0.6), "leaf": Color(0.85, 0.2, 0.16)},
	{"name": "Versteinerter Wald", "wood": "Steinholz", "bark": Color(0.7, 0.62, 0.5), "leaf": Color(0.72, 0.68, 0.58)},
	{"name": "Schnee-Berg", "wood": "Schneetanne", "bark": Color(0.32, 0.22, 0.16), "leaf": Color(0.3, 0.52, 0.46)},
]
# Bossbaeume: kein Kampf, nur riesig viel Leben. Heilen sich, wenn keiner haut.
const BOSSES := [
	{"name": "Opa Eiche", "bark": Color(0.45, 0.3, 0.18), "leaf": Color(0.3, 0.6, 0.22), "item": "melone"},
	{"name": "Bananen-Riese", "bark": Color(0.6, 0.48, 0.25), "leaf": Color(0.85, 0.88, 0.25), "item": "banane"},
	{"name": "Kokos-Kanone", "bark": Color(0.55, 0.4, 0.25), "leaf": Color(0.35, 0.75, 0.3), "item": "kokos"},
	{"name": "Kristall-Koloss", "bark": Color(0.45, 0.65, 0.95), "leaf": Color(0.6, 0.9, 1.0), "item": "juwel"},
	{"name": "Goldener Ur-Baum", "bark": Color(0.85, 0.65, 0.2), "leaf": Color(1.0, 0.85, 0.3), "item": "gold"},
]
const Tempel := preload("res://tempel.gd")  # Update 149
const TEMPLES := [Vector3(77, 0, 179), Vector3(-221, 0, 49), Vector3(316, 0, 519), Vector3(-354, 0, 783), Vector3(762, 0, 518)]  # Update 49: mit der Karte nach aussen gewandert

# Gebaeude im Camp (Plätze: lagerplan.gd)
const BUILDINGS := {
	"schmiede": {"name": "Schmiede"},
	"rucksack": {"name": "Rucksack-Laden"},
	"muehle": {"name": "Sägemühle"},
	"garage": {"name": "Garage"},
	"auktion": {"name": "Holz-Auktion"},
	"rad": {"name": "Glücksrad"},
	"huette": {"name": "Helfer-Markt"},
	"truhe": {"name": "Holzlager"},
	"werkbank": {"name": "Werkbank"},
	"portal": {"name": "Teleporter"},
	"trophaeen": {"name": "Trophäen-Regal"},
	"hafen": {"name": "Luftschiff-Landeplatz"},
	"altar": {"name": "Ur-Altar"},
	"teich": {"name": "Angelteich"},
	"erfinder": {"name": "Baumeister-Hütte"},
	"schreinerei": {"name": "Schreinerei"},  # Update 87: in die Handwerker-Gasse (vorher 29, 263)
}
# Helfer-Arten: nur noch das Aussehen (Helfer-Plan: alle gleich stark, die Eigenschaft macht den Unterschied).
# "price" braucht nur noch die Erstattung alter Spielstände. Den Drohnen-Schwarm gibt es nicht mehr als Bewerber.
const HELPERS := [
	{"name": "Holzfäller-Lehrling", "price": 150.0, "color": Color(0.9, 0.3, 0.3)},
	{"name": "Biber", "price": 2000.0, "color": Color(0.55, 0.35, 0.18)},
	{"name": "Affe", "price": 25000.0, "color": Color(0.45, 0.28, 0.15)},
	{"name": "Ochse", "price": 400000.0, "color": Color(0.55, 0.34, 0.18)},
	{"name": "Waschbär", "price": 8000000.0, "color": Color(0.52, 0.52, 0.55)},
	{"name": "Specht", "price": 150000000.0, "color": Color(0.85, 0.15, 0.12)},
	{"name": "Holz-Golem", "price": 3000000000.0, "color": Color(0.45, 0.3, 0.18)},
	{"name": "Drohnen-Schwarm", "price": 60000000000.0, "color": Color(0.2, 1.0, 1.0)},
]
const HELPER_MAX := 3  # Update 39 (Adrian: "Begrenzte Begleiter"): pro Helfer-Art hoechstens 3  # v34 (Adrian): Helfer immer noch "zu doll", Idle soll nur noch ein kleiner Bonus sein
var inv_tab := 0
var overlay_layer: Control
var overlay_help: Label

const TOOL_TIERS := [  # Update 84 (Adrian: "warum hab ich schon wieder so schnell ne Kettensäge ... das ist ein Holzfäller-Spiel"):
	# erst sieben Aexte, die erste Kettensaege kommt um Zone 12 als grosser Moment. "m" = Modell Tool<m> in art/werkzeuge.py
	{"name": "Holzaxt", "cd": 0.45, "m": 0}, {"name": "Stahlaxt", "cd": 0.4, "m": 1}, {"name": "Bartaxt", "cd": 0.36, "m": 2},
	{"name": "Kristallaxt", "cd": 0.3, "m": 5}, {"name": "Lava-Axt", "cd": 0.25, "m": 7}, {"name": "Wikinger-Donneraxt", "cd": 0.21, "m": 9},
	{"name": "Mond-Sichelaxt", "cd": 0.18, "m": 12}, {"name": "Kettensäge", "cd": 0.14, "saw": true, "m": 3}, {"name": "Turbo-Säge", "cd": 0.12, "saw": true, "m": 4},
	{"name": "Laser-Säge", "cd": 0.1, "saw": true, "m": 6}, {"name": "Quanten-Säge", "cd": 0.09, "saw": true, "m": 8}, {"name": "Plasma-Säge", "cd": 0.08, "saw": true, "m": 10},
	{"name": "Donner-Säge", "cd": 0.07, "saw": true, "m": 11}, {"name": "Sternen-Säge", "cd": 0.06, "saw": true, "m": 13}, {"name": "Ur-Klinge", "cd": 0.05, "blade": true, "m": 14},
]
const WEAPONS := [  # Update 85 (Adrian: "die Waffen sind kacke ... das ist ein Holzfäller-Spiel"): alles Holzfaeller-Werkzeug, Modelle in art/waffen2.py
	{"name": "Wurfbeil", "price": 25000, "range": 30.0, "dmg": 1, "cd": 0.6, "zone": 4, "model": "Wurfbeil", "proj": "ProjBeil", "dreh": true},
	{"name": "Flößerhaken", "price": 250000, "range": 26.0, "dmg": 2, "cd": 0.8, "zone": 6, "model": "Floesserhaken", "proj": "ProjHaken"},
	{"name": "Keil-Armbrust", "price": 2000000, "range": 34.0, "dmg": 3, "cd": 0.9, "zone": 8, "model": "KeilArmbrust", "proj": "ProjKeil"},
	{"name": "Harz-Spritze", "price": 20000000, "range": 28.0, "dmg": 3, "cd": 0.35, "zone": 9, "model": "HarzSpritze", "proj": "ProjHarz", "kleb": true},
	{"name": "Stamm-Kanone", "price": 1500000000, "range": 45.0, "dmg": 7, "cd": 1.3, "zone": 13, "model": "StammKanone", "proj": "ProjStamm", "dreh": true},
	{"name": "Sägen-Werfer", "price": 120000000000, "range": 50.0, "dmg": 12, "cd": 0.45, "zone": 19, "model": "SaegenWerfer", "proj": "ProjSaege", "zurueck": true},
]
const ITEMS := {
	"kokos": {"name": "Kokosnuss", "color": Color(0.55, 0.36, 0.2), "sell": 12, "use": "Schneller laufen (60 s)"},
	"melone": {"name": "Melone", "color": Color(0.35, 0.8, 0.3), "sell": 20, "use": "Doppelt so stark hacken (60 s)"},
	"banane": {"name": "Banane", "color": Color(1, 0.88, 0.2), "sell": 8, "use": "Affen lassen dich in Ruhe (90 s)"},
	"honig": {"name": "Glas Honig", "color": Color(1.0, 0.66, 0.12), "sell": 90, "use": "Schneller laufen (2 Min.)"},  # Update 170: bienen.gd
	"gold": {"name": "Goldene Frucht", "color": Color(1, 0.75, 0.05), "sell": 600, "use": "Doppeltes Geld fürs Team (30 s)"},
	"juwel": {"name": "Tempel-Juwel", "color": Color(0.3, 0.9, 1.0), "sell": 1200, "use": ""},
	"fisch": {"name": "Dschungel-Barsch", "color": Color(0.35, 0.6, 0.4), "sell": 3, "use": ""},
	"goldfisch": {"name": "Seltener Fisch", "color": Color(1, 0.75, 0.15), "sell": 19, "use": ""},
	"stiefel": {"name": "Alter Stiefel", "color": Color(0.4, 0.26, 0.15), "sell": 1, "use": ""},
	"grillfisch": {"name": "Grillfisch", "color": Color(0.75, 0.48, 0.22), "sell": 3, "use": "Holz bringt 30 % mehr Geld (90 s)"},
	# v19 Schreinerei: Wert = Staemme x 6 x Bonus (lohnt sich mehr als rohes Holz, am meisten ueber Auftraege)
	"glueck": {"name": "Glückskarte", "color": Color(0.85, 0.25, 0.2), "sell": 1, "use": "Drei Karten liegen auf dem Tisch, eine darfst du ziehen"},
	"stuhl": {"name": "Stuhl", "color": Color(0.78, 0.56, 0.33), "sell": 50, "use": ""},
	"kohle": {"name": "Holzkohle", "color": Color(0.15, 0.15, 0.15), "sell": 36, "use": ""},
	"tisch": {"name": "Tisch", "color": Color(0.78, 0.56, 0.33), "sell": 108, "use": ""},
	"karte": {"name": "Schatzkarte", "color": Color(0.93, 0.86, 0.68), "sell": 150, "use": "Zeigt den Weg zum nächsten Schatz"},
	"schrank": {"name": "Schrank", "color": Color(0.6, 0.4, 0.22), "sell": 240, "use": ""},
	"pferd": {"name": "Schaukelpferd", "color": Color(0.78, 0.56, 0.33), "sell": 357, "use": ""},
	"boot": {"name": "Holzboot", "color": Color(0.6, 0.4, 0.22), "sell": 648, "use": ""},
	"thron": {"name": "Holz-Thron", "color": Color(1, 0.75, 0.2), "sell": 1800, "use": ""},
	# Update 59: neue Schreinerei-Rezepte
	"holzkiste": {"name": "Versandkiste", "color": Color(0.76, 0.54, 0.32), "sell": 64, "use": ""},
	"leiter": {"name": "Leiter", "color": Color(0.6, 0.4, 0.22), "sell": 72, "use": ""},
	"fass": {"name": "Fass", "color": Color(0.6, 0.4, 0.22), "sell": 80, "use": ""},
	"glaterne": {"name": "Glühwürmchen-Laterne", "color": Color(0.8, 1.0, 0.4), "sell": 140, "use": ""},
	"haengematte": {"name": "Hängematte", "color": Color(0.85, 0.2, 0.2), "sell": 290, "use": ""},
	"tabak": {"name": "Tabakblatt", "color": Color(0.62, 0.42, 0.18), "sell": 40, "use": ""},
	"gras": {"name": "Gras-Knospe", "color": Color(0.45, 0.7, 0.3), "sell": 120, "use": ""},
	"zigarette": {"name": "Zigarette", "color": Color(0.97, 0.96, 0.92), "sell": 40, "use": "+30 % Hack-Schaden (5 min)"},
	"joint": {"name": "Joint", "color": Color(0.9, 0.85, 0.7), "sell": 160, "use": "Riesige Schwachstellen + Fressflash (6 min)"},
	"zigarre": {"name": "Zigarre", "color": Color(0.42, 0.26, 0.13), "sell": 120, "use": "Holz verkaufen +50 % (7 min)"},
	"sporen": {"name": "Leuchtsporen", "color": Color(0.6, 0.35, 0.8), "sell": 1200, "use": "+1 Stamm pro gefälltem Baum (4 min)"},
	"fossil": {"name": "Ammonit-Fossil", "color": Color(0.75, 0.62, 0.45), "sell": 5000, "use": ""},
	"relikt": {"name": "Zwergen-Relikt", "color": Color(1.0, 0.78, 0.25), "sell": 4000, "use": ""},
	"obsidian": {"name": "Obsidian", "color": Color(0.25, 0.15, 0.35), "sell": 900, "use": ""},  # Update 37: vom Vulkan
	"eiskristall": {"name": "Eiskristall", "color": Color(0.65, 0.88, 1.0), "sell": 1800, "use": "Doppelt so stark hacken (3 min)"},
	# Update 44 Minen: Erze fuer die Zwergen-Schmiede
	"splitter": {"name": "Axt-Splitter", "color": Color(0.75, 0.78, 0.85), "sell": 20, "use": ""},  # Update 115: aus zerlegten Äxten
	"kupfer": {"name": "Kupfererz", "color": Color(0.9, 0.5, 0.25), "sell": 150, "use": ""},
	"eisen": {"name": "Eisenerz", "color": Color(0.62, 0.4, 0.32), "sell": 300, "use": ""},
	"gluterz": {"name": "Gluterz", "color": Color(1.0, 0.45, 0.1), "sell": 600, "use": ""},
	"kristall": {"name": "Höhlen-Kristall", "color": Color(0.45, 0.9, 1.0), "sell": 1500, "use": ""},
	"bernstein": {"name": "Bernstein", "color": Color(1.0, 0.65, 0.15), "sell": 1200, "use": ""},
	"pilz": {"name": "Dschungel-Pilz", "color": Color(0.85, 0.15, 0.12), "sell": 25, "use": "+1 Stamm pro gefälltem Baum (2 min)"},
	"keil": {"name": "Spaltkeil", "color": Color(0.74, 0.52, 0.31), "sell": 6, "use": "Doppelt so stark hacken (2 min)"},  # Update 103: Werkbank
	"sandale": {"name": "Rinden-Sandalen", "color": Color(0.6, 0.4, 0.23), "sell": 6, "use": "Schneller laufen (150 s)"},
	"scheuche": {"name": "Affen-Scheuche", "color": Color(0.85, 0.3, 0.25), "sell": 9, "use": "Affen lassen dich in Ruhe (150 s)"},
	"gitarre": {"name": "Gitarre", "color": Color(0.93, 0.66, 0.33), "sell": 0, "use": "Lied aussuchen und beim Laufen spielen"},
	"kiste": {"name": "Fundkiste", "color": Color(0.55, 0.34, 0.17), "sell": 200, "use": "Aufmachen! Was ist wohl drin?"},
	"samen": {"name": "Dschungel-Samen", "color": Color(0.55, 0.62, 0.25), "sell": 30, "use": ""},  # Update 120: Erkundung
	"edelholz": {"name": "Edelholz", "color": Color(0.62, 0.2, 0.14), "sell": 250, "use": ""},
	"schnipsel": {"name": "Karten-Schnipsel", "color": Color(0.93, 0.86, 0.68), "sell": 20, "use": ""},
	"seite": {"name": "Tagebuch-Seite", "color": Color(0.93, 0.85, 0.65), "sell": 1, "use": ""},
	"goldpilz": {"name": "Goldpilz", "color": Color(1.0, 0.75, 0.15), "sell": 900, "use": "30 s DOPPELTES GELD fürs Team"},
	# v34 Hexenkessel: Traenke halten lange, Feuerwerk ist reine Show (und manchmal ein Knaller in der Hand)
	"trank_kraft": {"name": "Kraft-Trank", "color": Color(0.95, 0.15, 0.12), "sell": 150, "use": "Doppelt so stark hacken (8 min)"},
	"trank_flink": {"name": "Flink-Trank", "color": Color(0.2, 0.85, 1.0), "sell": 60, "use": "Schneller laufen (8 min)"},
	"trank_glueck": {"name": "Gold-Trank", "color": Color(1.0, 0.8, 0.1), "sell": 50, "use": "Holz bringt 30 % mehr Geld (10 min)"},
	"ente": {"name": "Gummi-Ente", "color": Color(1, 0.85, 0.15), "sell": 12, "use": ""},  # Update 42: Quietsch! (beim Angeln)
	"harz": {"name": "Harz", "color": Color(0.85, 0.45, 0.06), "sell": 45, "use": ""},  # v33: tropft beim Hacken manchmal raus
	"feuerwerk": {"name": "Riesen-Rakete", "color": Color(0.9, 0.15, 0.12), "sell": 110, "use": "Riesiges Feuerwerk für alle! (selten knallt es in der Hand)"},
}
## Mehrzahl, wo sie anders heißt ("3 Bananen")
const ITEMS_VIELE := {
	"kokos": "Kokosnüsse", "melone": "Melonen", "banane": "Bananen", "honig": "Gläser Honig", "gold": "Goldene Früchte", "juwel": "Tempel-Juwele", "fisch": "Dschungel-Barsche",
	"goldfisch": "Seltene Fische", "grillfisch": "Grillfische", "stiefel": "Alte Stiefel", "glueck": "Glückskarten", "karte": "Schatzkarten",
	"stuhl": "Stühle", "tisch": "Tische", "schrank": "Schränke", "pferd": "Schaukelpferde", "boot": "Holzboote", "thron": "Holz-Throne",
	"holzkiste": "Versandkisten", "leiter": "Leitern", "fass": "Fässer", "glaterne": "Glühwürmchen-Laternen", "haengematte": "Hängematten", "zigarette": "Zigaretten",
	"joint": "Joints", "zigarre": "Zigarren", "fossil": "Ammonit-Fossilien", "eiskristall": "Eiskristalle", "kristall": "Höhlen-Kristalle",
	"relikt": "Zwergen-Relikte", "pilz": "Dschungel-Pilze", "goldpilz": "Goldpilze", "keil": "Spaltkeile", "scheuche": "Affen-Scheuchen",
	"sandale": "Rinden-Sandalen", "kiste": "Fundkisten", "seite": "Tagebuch-Seiten", "trank_kraft": "Kraft-Tränke", "trank_flink": "Flink-Tränke", "trank_glueck": "Gold-Tränke",
	"ente": "Gummi-Enten", "tabak": "Tabakblätter", "gras": "Gras-Knospen", "feuerwerk": "Riesen-Raketen",
}


## Name einer Sache, passend zur Anzahl
static func sache(k: String, n: int) -> String:
	return ITEMS_VIELE[k] if n != 1 and ITEMS_VIELE.has(k) else str(ITEMS[k].name)

const SKINS := [
	{"name": "Rotes Karohemd", "a": Color(0.85, 0.15, 0.15), "b": Color(0.2, 0.05, 0.05), "hat": Color(0.25, 0.25, 0.3)},
	{"name": "Blaues Karohemd", "a": Color(0.2, 0.4, 0.85), "b": Color(0.05, 0.05, 0.2), "hat": Color(0.9, 0.2, 0.15)},
	{"name": "Grünes Karohemd", "a": Color(0.2, 0.65, 0.25), "b": Color(0.05, 0.2, 0.05), "hat": Color(1, 0.65, 0.1)},
	{"name": "Gelb-Schwarz", "a": Color(1, 0.85, 0.15), "b": Color(0.1, 0.1, 0.1), "hat": Color(0.1, 0.1, 0.1)},
	{"name": "Rosa Bonbon", "a": Color(1, 0.55, 0.75), "b": Color(0.6, 0.2, 0.4), "hat": Color(1, 1, 1)},
	{"name": "Holzfäller-Profi", "a": Color(0.6, 0.38, 0.15), "b": Color(0.9, 0.7, 0.25), "hat": Color(1, 0.8, 0.1)},
	# v31: neue Looks mit eigener Bartfarbe
	{"name": "Rotbart", "a": Color(0.15, 0.35, 0.2), "b": Color(0.05, 0.12, 0.06), "hat": Color(0.2, 0.2, 0.22), "beard": Color(0.75, 0.25, 0.08)},
	{"name": "Waldschrat", "a": Color(0.45, 0.4, 0.35), "b": Color(0.2, 0.17, 0.14), "hat": Color(0.35, 0.25, 0.15), "beard": Color(0.78, 0.78, 0.76)},
	{"name": "Schwarzbart", "a": Color(0.12, 0.12, 0.14), "b": Color(0.7, 0.1, 0.1), "hat": Color(0.08, 0.08, 0.08), "beard": Color(0.08, 0.06, 0.05)},
	{"name": "Wikinger", "a": Color(0.25, 0.4, 0.75), "b": Color(0.9, 0.9, 0.95), "hat": Color(0.7, 0.55, 0.3), "beard": Color(0.95, 0.78, 0.35)},
]
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var Player = preload("res://player.gd")
var vis_r := 150.0          # so weit werden Baeume gezeichnet (Einstellungen)
var save_path := SAVE_PATH
var plants_root: Node3D
var unterholz: RefCounted            # unterholz.gd: Pflanzen je Zone
var plant_vis := {}                  # Vector2i -> [MultiMeshInstance3D]
var was_night := false
var fireflies: CPUParticles3D
var leben: Node3D  # Update 51: leben.gd (Schmetterlinge, Sprungpilze, Easter Eggs)
var halle: Node3D  # Update 55: halle.gd (Gluecks-Halle)
var begegnung: Node3D  # Update 55: begegnung.gd (NPCs sprechen dich an)
var tiere: Node3D  # Update 62: tiere.gd (Begleiter, Tierhaus, Pfau, Froesche, Gluehwuermchen)
var freunde: Node3D  # Update 63: freunde.gd (Geschenke-Baum, Handeln, Rausziehen, Zuschauen, Statistik)
var geschichten: Node3D  # Update 64: geschichten.gd (Opa Ewald, Hoehlenmalereien, Schaetze, Sternwarte, Abzeichen)
var uiw: Node  # Update 75: ui_werte.gd (Rucksack mit Mengen-Verkauf, neues Werte-Fenster)
var campwege: Node  # Update 83: campwege.gd (Pflaster-Platz, Wege zu allen Stationen, Laternen)
var schau: Node  # Update 82: schaufenster.gd (naechstes Angebot schwebt ueber jedem Laden)
var frage: Node  # Update 197: frage.gd (neue Runde, Nebeltal, neues Gerät)
var gh: Node  # Update 81: gaensehaut.gd (Upgrade-Banner, Probeschlag, Zonen-Zeremonie, Glueckskarten)
var foerder: Node  # Update 93: foerder.gd (Fließbänder, Einwurf-Trichter, Lagerhalle, Helfer-Schubkarren)
var hschule: Node  # helferschule.gd: nur noch die Ausrüstung je Helfer-Level (Halstuch)
var tbaum: Node  # Update 100: talentbaum.gd (echter Talent-Baum neben dem Ur-Altar)
var holztafel: Node  # holztafel.gd (Taste Z: das "Handy" aus Holz mit Helfern, Preisen, Kurier, Heimweg ...)
var rucksack3d: Node  # Update 104: rucksack3d.gd (Blick in den offenen Rucksack, Sachen am Gürtel)
var regal: Node  # Update 104: regal.gd (Rohstoff-Regal neben dem Holzlager, Team-Vorrat)
var ausbau: Node  # ausbau.gd: neue Teile fallen an die Station, kurzer Kamera-Blick
var tipps: Node  # Update 178: tipps.gd (alle Tipps, beim Laden und selten im Spiel)
var upgf: Node  # Update 105: upgfenster.gd (Upgrade-Fenster neben dem Ding, Pyramiden-Prinzip)
var draussen: Node  # Update 122: draussen.gd (Außenposten, Wegweiser, Regen-/Trockenzeit, Karawane)
var holzhof: Node  # Update 105: holzhof.gd (zentraler Holzhof, alle Verkaufswege laufen hier durch)
var hs: Node  # Update 158: hackspass.gd (weiche Stelle, Funde im Stamm, Meisterschlag, Stufen der Riesen)
var stur: Node  # Update 158: sturbaum.gd (der sture Baum)
var hg: Node  # Überarbeitung C: hackgefuehl.gd (Treffer, Baumfall, Sammeln, Klang-Schichten, Umgebung)
var zonen: Node  # Update 127: zonen.gd (spaete Zonen mit eigenem Gesicht: Landschaften, Stimmung, Tore)
var kurs: Node  # Update 110: kurs.gd (Holz-Kurs-Tafel, Tagesangebot, Ausrufer)
var affen: Node  # Update 110: affen.gd (Affen-Stand: Lärm-Topf, Spritze, Köder; witzige Treffer)
var koehlerei: Node  # Update 113: koehlerei.gd (Meiler, Lehmofen, Glut-Esse)
var zunft: Node  # Update 113: zunft.gd (Rollen-Karriere, Abzeichen, Zunft-Tafel)
var handwerk: Node  # Update 113: handwerk.gd (Axt zurückrufen, Riesenbäume, Kettensägen-Pflege, Handgriffe)
var campleben: Node  # Update 114: campleben.gd (Stammkunden, Feierabend am Feuer, Nachtleben, Abschied beim Neustart)
var helfer2: Node  # Update 106: helfer2.gd (Werkplatz am Sägebock, Namen beim Hinschauen, Gesichter)
var tutor: Node  # Update 108: tutorial.gd (Lumi-Tutorial ohne Textwand, Lehrling, Tipps-Buch)
var guistil: Node  # Update 107: guistil.gd (Holz-Stil für die alten Fenster, Fabrik-Fenster)
var minikarte: Node  # Update 107: minikarte.gd (kleine Karte unten rechts)
var laster: Node  # Update 106: laster.gd (Holzlaster zum Selberfahren)
var rangtafel: Node  # Update 106: rangtafel.gd (Ranglisten-Tafel + Pokal-Regal im Camp)
var wurf: Node  # wurf.gd (Stämme werfen mit [Q])
var rauchen: Node  # rauchen.gd (Zug für Zug rauchen)
var schleichen: Node  # schleichen.gd ([Strg] schleichen, Affen beklauen, am Schwanz ziehen, werfen)
var kreativ: Node  # kreativ.gd (versteckter Test-Modus: Strg+Umschalt+K)
var hotbar: Node  # hotbar.gd (Leiste unten: Axt, Waffe, Sachen)
var haende: Node  # Update 106: haende.gd (Ego-Hände: Essen, Kaufen, Bauen, Tragen)
var schmiede2: Node  # Update 106: amboss.gd (Schmieden mit den Händen: Esse, Amboss im Takt, Wasser, Schleifstein)
var industrie: Node  # C-Liste: industrie.gd (Fabrik-Kette und Sägemühle sichtbar in der Welt)
var stoerer: Node  # C7: stoerer.gd (Ferkel, Tukane, Affen-Bande)
var totems: Node  # C7: totems.gd (Totem-Plätze mit Wirkung im Umkreis)
var spiel: Node  # C7: spiel.gd (Glücksrad, Auktion mit Tieren, Holzfäller-Würfel)
var berufe: Node  # Update 120: berufe.gd + erkundung.gd (Helfer-Berufe, Erkundungs-Tor)
var funktionen: Node  # Update 125: funktionen.gd (Museum, Taverne & Dorf, Gärtnerei & Baumhaus, Kapi-Stall, Foto-Kamera)
var bauwerk: Node  # C-Liste: bauwerk.gd (Aussichtsturm), darin .wett (wettbewerb.gd) und .park (skulpturen.gd)
var viertel: Node  # Update 109: viertel.gd (Holzfäller-Viertel, Laternen an den Wegen, Glühwürmchen)
var lplan = LP.new(self)  # Update 132: lagerplan.gd (Plätze, Straßen, Wände umgehen)
var netze: Node        # netze.gd (feste Camp-Teile zusammen zeichnen: viel weniger Zeichen-Aufrufe)
var campschmuck: Node  # campschmuck.gd (Dinge vor den Türen, Wegrand, Hühner, Fahnen, Lichterketten, Lichtflecken nachts)
var boden_mat: ShaderMaterial
const BODENBILD := preload("res://bodenbild.gd")
var boden_bild: Node  # nur am Handy
var boden_breite := 0.0
var schrift: Node  # Update 147: schrift.gd (lesbare Schilder)
var hallen: Node  # Update 147: hallen.gd (große Hallen für mehrere Stationen)
var rueckgabe: Node = preload("res://rueckgabe.gd").new()  # Update 158: Kauf kurz zurücknehmen
var raten: Node   # Update 155: raten.gd (was soll ich als Nächstes verbessern?)
var kreise: Node  # Update 147: kreise.gd (reinlaufen = verkaufen oder abgeben)
var schilder: Node  # Update 132: schilder.gd (Holzschilder an Gebäuden und Vierteln)
var film: Node            # film.gd
var grossmomente: Node         # Update 165: grossmomente.gd (seltene große Momente), hängt an draussen.gd
var anfang: Node          # Update 158: anfang.gd (Holzfäller gestalten, Szene am Anfang, Opas Axt, erste Kettensäge)
var sammler: Node         # sammler.gd (Helfer holen das Holz vom Boden)
var trupp: Node           # trupp.gd
var faehig: Node          # Update 149: faehig.gd (Fähigkeiten mit Stufen, Wirkung der neuen Upgrades)
var baustellen: Node      # baustellen.gd
var werkbank2: Node  # Update 103: werkbank2.gd (Werkbank neu: Bastel-Stücke, Projekte, Basis-Schild in der Welt)
var guete: Node  # Update 121: guete.gd (Holz-Qualität rissig/normal/schön/prächtig)
var haus: Node  # Update 121: haus.gd (eigenes Holzfäller-Haus pro Spieler am Camp-Rand)
var forst: Node  # Update 121: forst.gd (eigener Forst neben dem Haus: pflanzen, gießen, fällen)
var meinbaum: Node  # Update 102: meinbaum.gd (eigener Upgrade-Baum je Spieler mit Kristallen)
var juwelen: Node  # Update 101: juwelen.gd (Runen-Steine an der Axt selbst umstecken, [K])
var stationen: Node  # Update 95: stationen.gd (Stationen einzeln ausbauen, Upgrade-Bretter mit Plaketten)
var holz2: Node  # Update 92: holz2.gd (Staemme kicken, Wackel-Turm, Riesenstaemme, Namen ritzen, Schubkarre)
var welt3: Node  # Update 91: welt3.gd (Wetterfahne, Boeen, Laub, Schlamm, Baumkisten, Wurzelstoecke)
var welt6: Node  # Update 115: welt6.gd (Kisten, Ritzen, Wind/Laub/Schlamm, Spitzhacke, Baustellen, Orte für alte Fenster)
var kunden: Node  # Update 90: kunden.gd (Stammkunden laufen als Figuren ins Camp)
var sbau: Node  # Update 88: saegebau.gd (Kettensaege selbst zusammenbauen und anwerfen)
var karte: Node  # Update 88: karte.gd (grosse Weltkarte mit Zoom)
var schrank: Node  # Update 86: kleiderschrank.gd (Look im Camp statt Knopf in den Einstellungen)
var hmarkt: Node  # Update 77: helfermarkt.gd (Bewerber-Bank am Feuer, Crew, Tragen + Absetzen = Arbeit)
var sitze: Node  # Helfer-Plan: helfersitze.gd (sichtbare Sitze an den Arbeitsorten)
var dorf: Node  # Update 73: dorf.gd (Waschbaer-Bass, Baeckerin, Post, Laternen-Opa, Mitspielen (78), Buehne, Nachtmarkt)
var probe: Node  # Update 167: probe.gd (Probe-Version bis Zone 5)
var waechter: Node  # Update 72: waechter.gd (Waechter-Baeume, Expedition ins Nebeltal)
var handy: Node  # Update 71: handy.gd (kurze Runden am Handy)
var komfort: Node  # Update 70: komfort.gd (Farbfilter, Vorlesen, Zoom, Tastenhilfe, Controller)
var look: Node  # Update 69: look.gd (Huete, Handschuhe, Tattoos, Gangarten, Bart, Essen)
var feste: Node  # Update 68: feste.gd (Haendler, Feiertage, Axtwerfen, Schnitzen, Boerse)
var schneeberg: Node  # Runde 196: schneeberg.gd
var minen2: Node  # Update 67: minen2.gd (Lore, Bruni, Fiete, Grotte, Felsspalten, Bambus)
var welt2: Node  # Update 66: welt2.gd (Schoenere Welt)
var menues: Node  # Update 65: menues.gd (Menues mit Gefuehl)
var finale: Node3D  # Update 61: finale.gd (Mega-Baum wehrt sich, Endflug, Denkmal, Laternen)
var aexte: Node  # Update 60: aexte.gd (Axt-Sammlung, Schmieden im Takt, Axt-Wand)
var interact: Node  # interact.gd: Zielen, Umriss, Hinweis und Grund für [E]
var beute: Node  # Update 115: beute.gd (eigene Äxte als Beute, Axt-Ständer)
var werkstatt: Node3D  # Update 59: werkstatt.gd (freies Bauen, Haengematte, Zelt, Puzzle-Truhen)
var seele: Node  # Update 56: ui_seele.gd (Ranken, Gluehwuermchen, wackelnde Knoepfe)
var sloth: Node3D
var pluck_acc := 0.0

# Team (Host bestimmt)
var money := 0.0
var helfer_geld := 0.0  # Host: alles Geld, das Helfer verdient haben (für den Prüf-Spieler)
var tool_level := 0
var bag_level := 0
var mill_level := 0
var unlocked_zone := 1
var magnet_level := 0
var hain_open := false
var weapon_level := 0       # 0 nichts, 1 Schleuder, 2 Speer
var won := false
var helpers: Array = [0, 0, 0, 0, 0, 0, 0, 0]   # Anzahl je Helfer-Art
var helper_root: Node3D           # sichtbare Helfer im Camp
var double_until := 0.0     # Restsekunden "doppeltes Geld"
var stats := {}             # Name -> {holz, baeume, boss}
# Pro Spieler
var carry := {}             # peer -> Anzahl Staemme
var carry_z := {}           # peer -> PackedByteArray Zonen der Staemme (Update 85)
var carry_val := {}         # peer -> Wert im Rucksack
var inv := {}               # peer -> {item: Anzahl} (nur Host)
var my_inv := {}
var buffs := {}             # peer -> {art: Endzeit in s} (nur Host)
var my_buffs := {}          # art -> Endzeit (lokal, msec)

# Welt
# Baeume als kompakte Listen (zehntausende): Index = Baum
var t_pos := PackedVector2Array()
var t_zone := PackedByteArray()      # 0 = Ewiger Hain
var t_size := PackedByteArray()
var t_rot := PackedFloat32Array()
var t_hp := PackedFloat32Array()
var t_state := PackedByteArray()     # 0 steht, 1 Stumpf, 2 weg (Platz fuer Bossbaum)
var chunk_trees := {}                # Vector2i -> PackedInt32Array
var chunk_vis := {}                  # Vector2i -> {mm: {Form: MultiMesh}, platz: {Baum: [Stamm-Platz, Kronen-Platz]}, inst: [Instanzen]}
var tree_bodies := {}                # Index -> StaticBody3D (nur in Spielernaehe)
var body_acc := 0.0
var chunk_acc := 0.0
var wind_now := 1.0
var gross_f := {}           # Update 160: berühmte Riesen (riesen.gd), Baum -> so viel größer
var leaf_shader: ShaderMaterial  # Update 57: Kronen im Wind (shaders/laub.gdshader)
var baum_mesh := {}                  # Form-Name -> Mesh (art/baeume.py)
var tree_shapes := {}                # "r,h" -> CylinderShape3D
var specials := {}                   # id -> Gold-, Boss- oder Mega-Baum
var next_special := 1
const ANFANGS_RUHE := 600.0
var gold_acc := 60.0
var boss_acc := 240.0
var juwel_acc := 300.0
var ent_acc := 600.0
var flee_acc := 0.0
var heal_acc := 0.0
var pings: Array = []
var sfx := {}
var drops := {}             # id -> {node, type}
var drop_val := {}          # id -> Wert (nur Host)
var monkeys: Array = []
var temple_ready: Array = []
var temple_chests: Array = []
var wall_holder: Node3D
var truck_holder: Node3D
var hain_fence: Node3D
var built_zone := -1
var fire_lights: Array = []
var saw_blade: Node3D
var water_wheel: Node3D
var saw_busy := 0.0
var wheel: Node3D
var log_mesh: CylinderMesh
var log_mat: StandardMaterial3D
var players_node: Node3D
var sun: DirectionalLight3D
var env_res: Environment
var sawdust_pile: MeshInstance3D
var foot_pool: Array = []  # v30 Fussspuren (Decals, am Handy Sprite3D, reihum wiederverwendet)
var foot_i := 0
var foot_last := {}
var sky_res: SkyProxy  # v30: eigener Himmels-Shader, Felder wie beim alten ProceduralSkyMaterial


## Leitet sky_res.<feld> = wert an die Shader-Parameter weiter, damit der Tag/Nacht-Code gleich bleiben kann.
class SkyProxy:
	var mat: ShaderMaterial
	var vals := {}

	func _set(prop: StringName, value: Variant) -> bool:
		vals[prop] = value
		mat.set_shader_parameter(prop, value)
		return true

	func _get(prop: StringName) -> Variant:
		return vals.get(prop)
var day_time := 0.3

# UI
var ui_root: Control
var menu: Control
var menu_status: Label
var name_edit: LineEdit
var ip_edit: LineEdit
var startmenu: Node  # startmenu.gd
var einladen: Node   # einladen.gd
var netzwelt: Node   # netzwelt.gd: wieder hinein, gleiche Version, Kopie der Welt
var font_med: Font
var font_bold: Font
var menu_cam: Camera3D
var menu_dummy: Node3D
var skin_pick: OptionButton
var stats_panel: Control
var money_label: Label
var bag_lbl: Label
var bag_bar: ProgressBar
var hud: Label
var info_label: Label
var msg_label: Label
var aim_label: Label
var msg_panel: PanelContainer
var shown_money := 0.0
var last_click_ms := 0
var maus_ms := 0
var overlay_jetzt := false  # nach einem Kauf sofort neu füllen (neuer Preis), nicht erst wenn die Maus weg ist  # letzte Mausbewegung (Fenster nicht umbauen, während man zielt)
var ende_who := ""
var combo_label: Label
var crosshair: Label
var goal_panel: PanelContainer
var goal_label: Label
var goal_bar: ProgressBar
var prompt_label: Label
var overlay: PanelContainer
var overlay_title: Label
var overlay_icon: TextureRect
var overlay_scroll: ScrollContainer
var overlay_money: HBoxContainer
var overlay_money_lbl: Label
var overlay_body: VBoxContainer
var overlay_kind := ""
var overlay_acc := 0.0
var fen_takt = preload("res://fenstertakt.gd").new()  # Runde 196: baut offene Fenster nur neu, wenn sich etwas ändert
var aim_text := ""
var aim_info := {}  # Update 84: Ziel unterm Fadenkreuz fuer den Lebensring (hud2.gd)
var hud2: Node
var wz2: Node
var messages: Array = []

# Netzwerk & Sonstiges
var my_name := "Holzfaeller"
const WIRT := preload("res://wirt.gd")
var my_skin := 0
var local_player: Node3D
var in_game := false
var next_drop_id := 1
var last_hit := {}
var last_shot := {}
var monkey_acc := 0.0
var monkey_send_acc := 0.0
var autosave_acc := 0.0
var welten: Node           # Update 158: Name und Bild der Welt
var pause: Node            # Update 158: allein hält Esc die Welt an
var absturz: Node          # Update 158: Fehlerbericht nach einem Absturz
var stats_acc := 0.0
var fruit_acc := 0.0
var pickup_acc := 0.0

var lan_out: PacketPeerUDP
var lan_in: PacketPeerUDP
var lan_acc := 0.0
var lan_games := {}
var upnp_status := ""
var internet_ip := ""     # vom Router, leer wenn Freunde von außen nicht herein können
var upnp_thread: Thread
var upnp_obj: UPNP
var join_token := 0


func _ready() -> void:
	fen_takt.main = self
	tempo.main = self
	print("Dschungelsäge Version ", VERSION)
	get_window().title = "Tree's a Crowd"  # config/name bleibt: daran hängen die Spielstände
	mobile = OS.has_feature("mobile") or "--mobile" in OS.get_cmdline_user_args()
	SPRACHE.finger = mobile
	if mobile:
		Engine.physics_ticks_per_second = 60
		Engine.max_physics_steps_per_frame = 3  # sonst rechnet ein langsames Bild bis zu acht Schritte nach und wird noch langsamer
		if not OS.has_feature("mobile"):
			Input.emulate_touch_from_mouse = true  # Handy-Ansicht am PC ausprobieren
	_setup_input()
	get_tree().node_added.connect(_on_node_added)
	for k in BUILDINGS:
		station_pos[k] = LP.station(k)
		station_rot[k] = LP.dreh(k)
	_init_market()
	if multiplayer.multiplayer_peer == null:  # zurück aus einem Spiel: wie beim ersten Start, sonst meldet Godot im Menü jedes Bild einen Fehler
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	var t0 := Time.get_ticks_msec()
	_build_world()
	print("Welt gebaut in ", Time.get_ticks_msec() - t0, " ms")
	if not Engine.has_meta("start_ms"):
		Engine.set_meta("start_ms", Time.get_ticks_msec())  # Programm-Start bis Menü, für die Ruckel-Messung (ruckel.gd)
	_einstellungen_lesen()  # vor dem Menü: es zeigt Name, Aussehen und letzte Welt
	komfort.zeichnen()
	_build_ui()
	seele = preload("res://ui_seele.gd").new()  # Update 56: Fenster mit Seele
	seele.name = "UiSeele"
	seele.main = self
	add_child(seele)
	seele.setup()
	for m158 in [["welten", "res://welten.gd"], ["pause", "res://pause.gd"], ["absturz", "res://absturz.gd"]]:
		var n158: Node = load(m158[1]).new()
		n158.name = m158[0].capitalize()
		n158.main = self
		set(m158[0], n158)
		add_child(n158)
	startmenu.bericht()
	_load_settings()
	startmenu.neues()
	startmenu.gemuetlich()
	get_window().size_changed.connect(_ui_groesse)
	if not mobile:
		get_window().min_size = BILDSCHIRM.KLEINSTES
		get_window().focus_exited.connect(_minimiert)
		get_window().focus_entered.connect(_wieder_da)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): if not netzwelt.fehlgeschlagen(): _show_menu("Das hat nicht geklappt. Stimmt der Code? Spielt dein Freund gerade?"))
	multiplayer.server_disconnected.connect(netzwelt.getrennt)
	get_tree().auto_accept_quit = false
	if FileAccess.file_exists("user://update_start.txt"):  # das Menü steht: das Update ist in Ordnung (boot.gd zählt)
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://update_start.txt"))

	var args: PackedStringArray = PackedStringArray() if Engine.has_meta("args_done") else OS.get_cmdline_user_args()
	Engine.set_meta("args_done", true)  # nach Rueckkehr ins Menue nicht nochmal automatisch beitreten
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			PORT = int(arg.trim_prefix("--port="))
	for arg in args:
		if arg == "--host":
			_host(false)
		elif arg.begins_with("--join="):
			einladen.beitreten(arg.trim_prefix("--join="))
		elif arg == "--selftest":
			cfg.tut = 99
			_selftest.call_deferred()
		elif arg == "--tutlauf":  # Update 151: Tutorial am Handy durchspielen
			var tl: Node = load("res://tutlauf.gd").new()
			tl.main = self
			add_child(tl)
		elif arg == "--rundezwei":  # die Orte aus runde_erinnern.gd zu zweit
			var rz: Node = load("res://runde_zweit.gd").new()
			rz.main = self
			add_child(rz)
		elif arg == "--moebelzwei":  # Möbel zu zweit aufstellen
			var mz: Node = load("res://moebel_zweit.gd").new()
			mz.main = self
			add_child(mz)
		elif arg == "--allezwei":  # Update 197: neue Runde, Nebeltal, Abstimmung, Namen und Geräte zu zweit
			var az: Node = load("res://alle_zweit.gd").new()
			az.main = self
			add_child(az)
		elif arg == "--dorfzwei":  # Runde 196: Dorf, Kullers Turm, Rätsel aus dem Radio, Besuch und Wand mit zwei Gästen
			var dz: Node = load("res://dorf_zweit.gd").new()
			dz.main = self
			add_child(dz)
		elif arg == "--waechterzwei":  # Update 200: ein Gast löst jeden Trick der Wächter, dazu die sieben späten Gebäude
			var vz: Node = load("res://waechter_zweit.gd").new()
			vz.main = self
			add_child(vz)
		elif arg == "--spaetzwei":  # wer später dazukommt, sieht, was schon läuft
			var pz: Node = load("res://spaet_zweit.gd").new()
			pz.main = self
			add_child(pz)
		elif arg == "--burgzwei":  # Runde 204: Helfer-Laster und Holzburg zu zweit
			var pz: Node = load("res://burg_zweit.gd").new()
			pz.main = self
			add_child(pz)
		elif arg == "--bandzwei":  # Update 198: Band, Trude, geheime Orte, Rekorde, Grotte und Schnee-Berg zu zweit
			var bz: Node = load("res://band_zweit.gd").new()
			bz.main = self
			add_child(bz)
		elif arg == "--sonderzwei":  # Runde 201: Abstürze, Wiederkommen, alle drücken zugleich, Gastgeber hört auf
			var sz: Node = load("res://sonder_zweit.gd").new()
			sz.main = self
			add_child(sz)
		elif arg == "--netzzwei":  # Runde 203: Uhr, langsames Laden, kurze Haker und Abstürze zu zweit
			var nz: Node = load("res://netz_zweit.gd").new()
			nz.main = self
			add_child(nz)
		elif arg == "--wunschzwei":  # Wünsche zu zweit bezahlen
			var wz: Node = load("res://wunsch_zweit.gd").new()
			wz.main = self
			add_child(wz)
		elif arg == "--fernzwei":  # Runde 210: die neuen Orte im Wald zu zweit
			var fz: Node = load("res://fern_zweit.gd").new()
			fz.main = self
			add_child(fz)
		elif arg == "--baumliste":  # Update 152: release.sh legt die fertige Baumliste ins Spiel
			_baumliste_schreiben()
			get_tree().quit()
		elif arg == "--baumcheck":  # fertige Liste gegen frisch gerechnete
			var alt := [t_pos, t_zone, t_size, t_rot, chunk_trees, trees_base, t_hp, t_state, _orte_werte()]
			baumdatei = _baumdatei()
			_orte_setzen(baumdatei[7] if baumdatei.size() == 8 else [])
			_baumliste_lesen()
			print("BAUMCHECK ", "OK" if alt == [t_pos, t_zone, t_size, t_rot, chunk_trees, trees_base, t_hp, t_state, _orte_werte()] else "FAIL")
			get_tree().quit()
		elif arg == "--wegcheck":  # Runde 209: kleinste freie Breite der Trampelpfade je Zone
			var wf := preload("res://wegfrei.gd").messen(self)
			for wz in range(1, MAX_ZONE + 1):
				print("WEGCHECK Zone %d  Stämme %.1f m  Wurzeln %.1f m" % [wz, wf[wz][0], wf[wz][1]])
			draussen.blick.selbsttest()
			get_tree().quit()
		elif arg == "--liedcheck":  # Update 149: alle Lieder der Bibliothek durch den Satz, Noten je Musiker
			preload("res://bandspiel.gd").liedcheck()
			get_tree().quit()
		elif arg == "--lanlist":
			get_tree().create_timer(4.0).timeout.connect(func():
				print("LANLIST ", lan_games.size(), " ", lan_games.keys(), " ICH ", name_edit.text, " WELT ", Engine.get_meta("slot", 0))
				get_tree().quit())
		elif arg == "--shot":
			if not "--tut" in args and not "--startbild" in args:
				cfg.tut = 99  # Screenshots ohne Tutorial-Kasten (nicht gespeichert)
			_shot.call_deferred()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT] and not mobile:
		hintergrund = what == NOTIFICATION_APPLICATION_FOCUS_OUT
		maus_war = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if not hintergrund and maus_holen and in_game and overlay_kind == "":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		maus_holen = false
		AudioServer.set_bus_mute(0, float(cfg.vol) <= 0.1 or hintergrund and bool(cfg.stumm_hg))
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not in_game:  # im Hauptmenü: erst die offene Tafel zu, dann das Spiel
		if startmenu and startmenu.seite != "":
			startmenu.zeig("")
		else:
			get_tree().quit()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:  # Zurück-Geste am Handy = Esc
		for an in [true, false]:
			var t := InputEventKey.new()
			t.physical_keycode = KEY_ESCAPE
			t.keycode = KEY_ESCAPE
			t.pressed = an
			Input.parse_input_event(t)
	if what == NOTIFICATION_APPLICATION_PAUSED and in_game and multiplayer.is_server():
		save_game()  # Handy: App weggewischt oder Anruf, danach kommt vielleicht nichts mehr
	if what == NOTIFICATION_WM_CLOSE_REQUEST and netzwelt.geht_gerade:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not await netzwelt.geht() and in_game and multiplayer.is_server():
			save_game()
		get_tree().quit()


func _exit_tree() -> void:
	if speicher_auftrag >= 0:
		WorkerThreadPool.wait_for_task_completion(speicher_auftrag)
	SPRACHE.weg()
	if upnp_thread and upnp_thread.is_started():
		upnp_thread.wait_to_finish()
	if upnp_obj:
		upnp_obj.delete_port_mapping(PORT, "UDP")


# ---------------------------------------------------------------- Eingabe

func _setup_input() -> void:
	_add_keys("move_forward", [KEY_W, KEY_UP])
	_add_keys("move_back", [KEY_S, KEY_DOWN])
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("jump", [KEY_SPACE])
	_add_keys("sprint", [KEY_SHIFT])
	_add_keys("save", [KEY_F5])
	_add_keys("view", [KEY_V])
	_add_keys("copy_ip", [KEY_F2])
	_add_keys("interact", [KEY_E])
	_add_keys("inventory", [KEY_TAB, KEY_I])
	_add_keys("build", [KEY_B])
	_add_keys("photo", [KEY_P])
	_add_keys("tut_skip", [KEY_F4])
	_add_keys("vollbild", [KEY_F11])  # Alt+Enter geht auch, beides in pause.gd
	_add_keys("hud_weg", [KEY_F1])  # wie in Minecraft: alle Anzeigen aus und an (komfort.gd)
	_add_keys("mount", [KEY_H])
	_add_keys("haken", [KEY_G])
	_add_keys("stamm", [KEY_Q])  # Stamm werfen (wurf.gd)
	_add_keys("schleichen", [KEY_CTRL])  # halten (schleichen.gd); kreativ.gd nutzt Strg nur beim Fliegen
	_add_keys("ab_wirbel", [KEY_Z])  # liegt auf deutschen Tastaturen auf [Y]
	_add_keys("ab_abprall", [KEY_R])
	_add_keys("ab_sog", [KEY_F])
	_add_keys("ab_stampf", [KEY_QUOTELEFT])  # die Taste links neben der 1 (deutsch: ^)
	_add_keys("ab_wut", [KEY_0])
	_add_keys("ab_riese", [KEY_MINUS])  # rechts neben der 0 (deutsch: ß)
	_add_keys("werfen", [KEY_X])
	_add_keys("tagebuch", [KEY_J])
	_add_keys("weltkarte", [KEY_M])
	_add_keys("lupe", [KEY_C])  # Update 88: Zoom halten
	_add_keys("team", [KEY_T])
	_add_keys("pfeifen", [KEY_U])  # Update 161: tippen = Pfiff, halten = Helfer rufen (quatsch.gd)
	_add_keys("juwelen", [KEY_K])  # Update 101
	_add_keys("holztafel", [KEY_Y])  # Ort der Taste: auf deutschen Tastaturen steht dort Z
	_add_keys("werte", [KEY_O])  # Update 112: eigene Werte direkt (Adrian: neue Tasten für Werte usw.)
	_add_keys("aufgaben", [KEY_L])  # Update 112: Aufgaben direkt (L war vorher nur ein Hinweis auf die Rangtafel)
	_add_keys("namen", [KEY_ALT])  # Update 106: Namen der Helfer zeigen (halten)
	_add_keys("affensache", [KEY_N])  # affen.gd: Waffe, Topf, Spritze, Köder
	for i in 9:  # hotbar.gd
		_add_keys("item%d" % (i + 1), [KEY_1 + i])
	for pair in [["chop", MOUSE_BUTTON_LEFT], ["shoot", MOUSE_BUTTON_RIGHT], ["ping", MOUSE_BUTTON_MIDDLE]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			var mb := InputEventMouseButton.new()
			mb.button_index = pair[1]
			InputMap.action_add_event(pair[0], mb)
	_add_pad_events()
	if mobile:
		for a in ["chop", "shoot", "ping"]:
			InputMap.action_erase_events(a)  # Tippen macht eine Maus nach: sonst hackt jeder Wisch (touch.gd hat eigene Knöpfe)


func _add_keys(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _unhandled_input(event: InputEvent) -> void:
	if not in_game:
		return
	if _build_input(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build"):
		toggle_build()
	elif event.is_action_pressed("photo"):
		if funktionen:  # Update 125: Foto-Kamera ([P] hoch, [P] auslösen)
			funktionen.fotos.taste()
		else:
			take_photo()
	elif fish_state != "" and event.is_action_pressed("chop"):
		fish_pull()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory"):
		if overlay_kind != "inventar":  # Update 162: das große Fenster aus gepaeck.gd, immer mit dem Rucksack vorne
			inv_tab = 0
			if funktionen:
				funktionen.gepaeck.suche = ""
		open_overlay("" if overlay_kind == "inventar" else "inventar")
	elif event.is_action_pressed("tut_skip") and tutor and not tutor.fertig():  # Update 108
		tutor.ueberspringen()
	elif event.is_action_pressed("werte") or event.is_action_pressed("aufgaben"):  # Update 112: [O] Werte, [L] Aufgaben
		var tab_neu := 1 if event.is_action_pressed("werte") else 2
		if overlay_kind == "inventar" and inv_tab == tab_neu:
			open_overlay("")
		else:
			inv_tab = tab_neu
			open_overlay("inventar")
	elif hotbar.taste(event):
		pass
	elif event.is_action_pressed("stamm"):
		wurf.taste()
	elif _ability_input(event):
		pass
	elif event.is_action_pressed("tagebuch") and funktionen and funktionen.notizbuch.umschalten():  # Update 172: Opas Notizbuch
		pass
	elif event.is_action_pressed("tagebuch"):
		open_overlay("" if overlay_kind == "tagebuch" else "tagebuch")
	elif event.is_action_pressed("weltkarte"):
		open_overlay("" if overlay_kind == "weltkarte" else "weltkarte")
	elif event.is_action_pressed("team"):
		open_overlay("" if overlay_kind == "team" else "team")
	elif event.is_action_pressed("juwelen") and juwelen:
		juwelen.umschalten()
	elif event.is_action_pressed("holztafel") and holztafel:
		holztafel.umschalten()
	elif event.is_action_pressed("interact"):
		if overlay_kind != "":
			open_overlay("")
		else:
			_interact()
	elif (event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START):
		if overlay_kind != "":
			open_overlay("")
		elif build_mode:
			toggle_build()
			if not mobile:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			einst_tab = -1  # Update 158: Esc zeigt zuerst die Pause
			open_overlay("einstellungen")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("copy_ip") and multiplayer.is_server():
		code_kopieren()
	elif event.is_action_pressed("save"):
		if multiplayer.is_server():
			save_game()
			notify_local("Gespeichert!" if not kreativ.an else "Im Kreativ-Modus wird nicht gespeichert.")
		else:
			notify_local("Nur der Host kann speichern (der Spielstand liegt bei ihm).")


# ---------------------------------------------------------------- Zahlen & Formeln (exponentiell)

func fmt(n: float) -> String:
	var a: float = absf(n)
	var units := ["", "K", "Mio", "Mrd", "Bio", "Brd", "Trio", "Trd", "Quad", "Qrd", "Quin"]
	var i := 0
	while a >= 1000.0 and i < units.size() - 1:
		a /= 1000.0
		i += 1
	var s := ""
	if i == 0 and a > 0.0 and a < 0.095:  # alte Holzarten in hohen Zonen: nicht "0" zeigen
		s = ("%.2f" % a) if a >= 0.01 else "<0.01"
	elif i == 0:
		s = ("%.1f" % a) if a < 10.0 and a > 0.0 and absf(a - roundf(a)) > 0.05 else str(int(roundf(a)))  # Update 118: kleine Holzwerte
	elif a < 10:
		s = "%.2f %s" % [a, units[i]]
	elif a < 100:
		s = "%.1f %s" % [a, units[i]]
	else:
		s = "%d %s" % [int(a), units[i]]
	return ("-" if n < 0 else "") + s


## Update 84: Modell-Nummer einer Werkzeug-Stufe (Reihenfolge der Stufen != Reihenfolge der Modelle)
var _schwert_mesh: ArrayMesh
## Update 85: das Schwert aus dem Stein in der Hand (gegen Affen), gleiche Haltung wie die Sammler-Aexte
func schwert_mesh() -> ArrayMesh:
	if _schwert_mesh:
		return _schwert_mesh
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.85, 0.9, 1.0)
	steel.metallic = 1.0
	metall_handy(steel)
	steel.roughness = 0.2
	steel.emission_enabled = true
	steel.emission = Color(0.25, 0.35, 0.6)
	var gold := _mat(Color(1, 0.8, 0.25))
	var leder := _mat(Color(0.35, 0.2, 0.1))
	_schwert_mesh = ArrayMesh.new()
	for d in [[Vector3(0, 0.64, 0), Vector3(0.03, 0.84, 0.11), Vector3.ZERO, steel],
			[Vector3(0, 1.06, 0), Vector3(0.03, 0.08, 0.08), Vector3(PI / 4, 0, 0), steel],
			[Vector3(0, 0.2, 0), Vector3(0.07, 0.05, 0.36), Vector3.ZERO, gold],
			[Vector3(0, 0.03, 0), Vector3(0.05, 0.3, 0.05), Vector3.ZERO, leder],
			[Vector3(0, -0.14, 0), Vector3(0.08, 0.08, 0.08), Vector3(0, PI / 4, 0), gold]]:
		var bm := BoxMesh.new()
		bm.size = d[1]
		var st := SurfaceTool.new()
		st.append_from(bm, 0, Transform3D(Basis.from_euler(d[2]), d[0]))
		st.commit(_schwert_mesh)
		_schwert_mesh.surface_set_material(_schwert_mesh.get_surface_count() - 1, d[3])
	return _schwert_mesh


func tool_m(t: int) -> int:
	return int(TOOL_TIERS[clampi(t, 0, TOOL_TIERS.size() - 1)].get("m", t))


## Update 163: Sägt dieser Spieler, oder schwingt er trotz Säge Opas Axt?
func saege_hand(pname: String) -> bool:
	return bool(TOOL_TIERS[tool_tier()].get("saw", false)) and not beute.opa_hand(pname)


func tool_tier() -> int:
	return mini(tool_level / 5, TOOL_TIERS.size() - 1)


func tool_name() -> String:
	return "%s%s  \"%s\"  Level %d" % [TOOL_TIERS[tool_tier()].name, tool_stand(), str(prog.get("axe_name", "Hedwig")), int(prog.get("axe_lvl", 0)) + 1]


## " geschliffen" / " veredelt" / "" (frisch geschmiedet)
## Update 145: ist das Wunder der Zone z wach? (wunder.gd)
func wunder_wach(z: int) -> bool:
	return funktionen != null and funktionen.wunder != null and funktionen.wunder.wach(z)


func sprung_wunder() -> float:
	return (1.15 if wunder_wach(19) else 1.0) * (grossmomente.sprung() if grossmomente else 1.0) * (1.2 if has_buff("hopser") else 1.0)  # Update 204: Hüpf-Brause


func tool_stand() -> String:
	return ["", " geschliffen", " veredelt"][(tool_level % 5 + 1) / 2]


func tool_dmg() -> float:
	return tool_dmg_fuer(_my_id())


## Update 115: Grundschaden kommt von der eigenen Axt (beute.gd), dazu die Dauer-Boni.
func tool_dmg_fuer(peer: int) -> float:
	return beute.dmg(peer) * dauer_mult(peer) * tool_faktor(tool_level)


## Werkzeug-Kauf (Adrian: "jedes Mal eine Animation ist kacke ... wenige, dafür teurer und besonderer"):
## pro Axt nur noch zwei Käufe: Veredeln (+3 Stufen), dann die neue Axt (+2 = nächste Art). Nur die allererste hat drei (Schleifen +1, Veredeln +2, neu +2).
## So wird jeder Schritt teurer als der davor, die neue Axt ist der grosse (und teuerste) Moment.
const TOOL_SCHRITT := 1.12   # Schleifen und Veredeln: je +12 % Schaden
const TOOL_NEU := 1.505      # neue Axt: +20 % gegenüber der veredelten (1.12 x 1.12 x 1.2), dazu schneller
const TOOL_AUFSCHLAG := 1.15 # ein Sprung kostet die übersprungenen Stufen zusammen, etwas teurer


## nächste Stufe nach l: 0 -> 1 (Schleifen) -> 3 (Veredeln) -> 5 (neue Axt). Andere Stufen (alte Spielstände) gehen mit.
func tool_ziel(l: int) -> int:
	var r := l % 5
	if r == 0:
		return l + (1 if l < 5 else 3)  # Update 163: ab der zweiten Axt ein großer Sprung statt zwei kleiner
	return l - r + (3 if r < 3 else 5)


## Was der nächste Kauf ab Stufe l ist: "Schleifen", "Veredeln" oder "Neue Axt"
func tool_schritt(l: int) -> String:
	var r := l % 5
	return "Schleifen" if l == 0 else ("Veredeln" if r < 3 else "Neue Axt")


func tool_faktor(l: int) -> float:
	return pow(TOOL_NEU, l / 5) * pow(TOOL_SCHRITT, (l % 5 + 1) / 2)


## So stark ist das Werkzeug, mit dem man in Zone z kommt (3 Stufen pro Zone = 0,6 Äxte). Die Bäume dort sind um so viel zäher,
## damit es bei 8-12 Schlägen (beute.gd) bleibt. Steckt in zone_hp und nicht im Schaden: dein Schaden sinkt nie, wenn eine Zone aufgeht.
## +0,2: Prüf-Spieler (--simbot) war sonst ab Zone 3 gut 20 % schneller als vorher.
func tool_norm(z: int) -> float:
	return pow(TOOL_NEU, 0.6 * (clampi(z, 1, MAX_ZONE) - 1) + 0.2)


## Update 197: die Bäume werden so viel zäher, wie die Dauer-Boni auf dem Weg wachsen (gemessen mit dem Prüf-Spieler). Ab Runde 2 bringt man
## die meisten schon mit (boni0), dort kommt je Zone weniger dazu. Ein Teil bleibt als Vorsprung: BONI_BLEIBT war es auch mit dem alten Deckel.
const BONI_Z := [1, 2, 3, 5, 8, 10, 13, 17, 20, 25]
const BONI_1 := [1.0, 1.6, 2.2, 3.2, 4.5, 6.2, 9.0, 13.0, 14.5, 16.5]
const BONI_2 := [1.2, 1.8, 2.4, 3.0, 3.4, 3.5, 3.6, 3.6, 3.7, 3.8]
const BONI_BLEIBT := 1.5


static func zwischen(zonen: Array, werte: Array, z: int) -> float:
	for k in range(1, zonen.size()):
		if z <= zonen[k]:
			return lerpf(werte[k - 1], werte[k], inverse_lerp(zonen[k - 1], zonen[k], maxi(z, zonen[k - 1])))
	return werte[-1]


## Selbsttest: was auf einer Verbesserung steht, kommt genau so beim Schaden an, auch wenn man schon viel hat
func _schaden_pruef() -> Array:
	var f := []
	var alt := prog.duplicate(true)
	var tal_alt := talents.duplicate()
	var wer := _pname(1)
	prog["lvl"] = 30
	prog["upg"] = {"schaerfe": 6}
	prog["pst"] = {wer: {"kraft": 12}}
	prog["axe_lvl"] = 9
	for fall in [["schaerfe", UPGRADES.schaerfe[2], func(): prog.upg.schaerfe += 1], ["kraft", PSTATS[0][2], func(): prog.pst[wer].kraft += 1],
			["axt-level", "+3 % Schaden", func(): prog.axe_lvl += 1], ["talent", TALENTS.axt.desc, func(): talents["axt"] = tal("axt") + 1]]:
		var vor := tool_dmg()
		fall[2].call()
		var soll: float = gh.zahl(fall[1])[0]
		var ist := (tool_dmg() / vor - 1.0) * 100.0
		if absf(ist - soll) > 0.05:
			f.append("schaden %s: steht %.1f, ist %.2f" % [fall[0], soll, ist])
	if gh.gesamt([8.0, "%"], 3, "+8 % Schaden") != "+26 %" or stufen_prozent(8.0, 3) != 26:
		f.append("schaden gesamt")
	prog = alt
	talents = tal_alt
	return f


## Selbsttest: kein Preis ist geschenkt, der Lohn wächst in Runde 2 mit den Preisen, und nichts behält das Leben aus der alten Runde
func _runden_zahlen_pruef() -> Array:
	var f := []
	var alt := [unlocked_zone, season, mill_level, prog.get("boni0")]
	season = 1
	for z in [1, 5, 10, 15, 20, 25]:
		unlocked_zone = z
		mill_level = up_cap()
		for p in [250.0, HAIN_PRICE, FAB_PRICE, WEAPONS[0].price, PIECES[WERK_T + 10].geld]:
			if preis_heute(p) < 1.0 or fmt(preis_heute(p)) == "0":
				f.append("preis %s in zone %d" % [p, z])
		if draussen.posten.preis(3) < 1.0 or wz2.preis("spitz") < 1.0 or absf(lohn_mult() - mill_mult()) > 0.001:
			f.append("preis alt zone %d" % z)
	season = 1
	boni_frisch()
	forst.hp[0] = 1.0e18
	season = 3
	prog["boni0"] = 30.0
	boni_frisch()
	if absf(lohn_mult() / mill_mult() - RUNDE.preis(3)) > 0.001 or not forst.hp.is_empty() or absf(ore_hp[1] / ore_max(1) - 1.0) > 0.001 or absf(wz2.s_hp[1] / wz2.s_max(1) - 1.0) > 0.001:
		f.append("runde 3: lohn %.1f forst %s erz %.2f stein %.2f" % [lohn_mult() / mill_mult(), forst.hp, ore_hp[1] / ore_max(1), wz2.s_hp[1] / wz2.s_max(1)])
	unlocked_zone = alt[0]
	season = alt[1]
	mill_level = alt[2]
	if alt[3] == null:
		prog.erase("boni0")
	else:
		prog["boni0"] = alt[3]
	boni_frisch()
	return f


func boni_norm(z: int) -> float:
	return zwischen(BONI_Z, BONI_1 if season < 2 else BONI_2, clampi(z, 1, MAX_ZONE)) * maxf(1.0, float(prog.get("boni0", 1.0)) / BONI_BLEIBT)


## Der Teil von dauer_mult, der in die nächste Runde mitgeht (ohne Tiere, Feste und Tränke)
func boni_fest() -> float:
	return perm_bonus() * stufen_mult(KRAFT, ps(1, "kraft")) * stufen_mult(1.0, role_lvl(1, "faeller")) * aexte.dmg_mult(1)


## Nur die Bäume, nicht Wächter und Steine: ab Stunde 3 fielen sie nach 3 bis 4 Schlägen, zuletzt mit Opas fertiger Axt nach 1 bis 2
const ZAEH_Z := [1, 2, 5, 8, 11, 16, 20, 22, 23, 25]
const ZAEH := [1.0, 1.0, 1.4, 1.6, 2.0, 2.0, 1.75, 3.6, 7.0, 11.0]

func zaeh(z: int) -> float:
	return zwischen(ZAEH_Z, ZAEH, z)


var hp_alt := PackedFloat32Array()
var boni_alt := 1.0

## Der Spielstand ist da oder eine neue Runde: frische Bäume auf die neue Härte bringen, angehackte bleiben
func boni_frisch() -> void:
	var hp := _hp_tabelle()
	if hp == hp_alt or hp_alt.is_empty():
		hp_alt = hp
		return
	for i in t_pos.size():
		var k := t_zone[i] * 3 + t_size[i]
		if t_state[i] == 0 and t_hp[i] >= hp_alt[k] * 0.999:
			t_hp[i] = hp[k]
	if boni_norm(1) != boni_alt:  # nicht bei jeder neuen Zone, Angehacktes bleibt
		boni_alt = boni_norm(1)
		for i in ore_hp.size():  # Erz und Steinbäume auch, sonst hatten sie in Runde 2 nur noch ein Fünftel oder das Doppelte
			if ore_state[i] == 0:
				ore_hp[i] = ore_max(i)
		if wz2:
			wz2.frisch()
	if forst:
		forst.hp.clear()  # leer heißt voll: ein Forst-Baum aus Zone 25 wäre in der neuen Runde nicht mehr zu fällen
	hp_alt = hp


## Schaden nach dem nächsten Kauf (Anzeige)
func tool_dmg_naechst() -> float:
	return tool_dmg() * tool_faktor(tool_ziel(tool_level)) / tool_faktor(tool_level)


## kurzer Text für den nächsten Kauf, z.B. "Schleifen" oder "Neue Axt: Stahlaxt"
func tool_kauf_name() -> String:
	var z := tool_ziel(tool_level)
	if tool_schritt(tool_level) != "Neue Axt":
		return tool_schritt(tool_level)
	var td: Dictionary = TOOL_TIERS[mini(z / 5, TOOL_TIERS.size() - 1)]
	return ("Neue Säge: " if td.get("saw", false) else "Neue Axt: ") + str(td.name)


## Update 197 (Adrian: "Viele Verbesserungen versprechen +8 % Schaden, du spürst aber fast nichts"): kein Deckel mehr. Jede Stufe macht
## genau so viel, wie auf ihr steht, und zwar auf das, was man schon hat. Die Bäume werden im selben Maß zäher (boni_norm).
static func stufen_mult(prozent: float, n: int) -> float:
	return pow(1.0 + prozent * 0.01, n)


## Dasselbe zum Anzeigen: 8 % und 3 Stufen sind zusammen 26 %
static func stufen_prozent(prozent: float, n: int) -> int:
	return roundi((stufen_mult(prozent, n) - 1.0) * 100.0)


const KRAFT := 3.0       # % je Punkt
const TALENT_AXT := 10.0
const AXT_LEVEL := 3.0


## Alles, was dauerhaft oder für ein paar Minuten auf den Schaden der Axt kommt
func dauer_mult(peer: int) -> float:
	return perm_bonus() * stufen_mult(KRAFT, ps(peer, "kraft")) * stufen_mult(1.0, role_lvl(peer, "faeller")) * aexte.dmg_mult(peer) * tiere.dmg_mult(peer) * geschichten.dmg_mult(peer) * welt2.dmg_mult(peer) * feste.dmg_mult(peer) * dorf.dmg_mult(peer)


func perm_dmg_mult() -> float:
	return dauer_mult(_my_id())


func perm_bonus() -> float:
	return stufen_mult(TALENT_AXT, tal("axt")) * stufen_mult(8.0, u("schaerfe")) * stufen_mult(1.0, int(prog.get("lvl", 0))) * stufen_mult(AXT_LEVEL, int(prog.get("axe_lvl", 0))) * stufen_mult(8.0, zw_lvl("wetz")) * (1.15 if prog.get("excal", false) else 1.0) * (werkbank2.dmg_mult() if werkbank2 else 1.0) * (koehlerei.dmg_mult() if koehlerei else 1.0)


func tool_cd() -> float:
	return tool_cd_fuer(_my_id())


func tool_cd_fuer(peer: int) -> float:
	return TOOL_TIERS[tool_tier()].cd * beute.cd_mult(peer) * (1.0 - 0.025 * u("tempo")) * (1.0 - 0.05 * rune_lvl("wind")) * (waechter.lauf_cd(peer) if waechter else 1.0) * (faehig.schnell(peer) if faehig else 1.0)


## Update 145: ab Stufe 36 (Zone 12) steigt der Preis langsamer, sonst läuft er dem Einkommen davon
func stufe_teuer(f: float, l: int) -> float:
	return pow(f, mini(l, 36)) * pow(1.36, maxi(0, l - 36))


const RUNDE := preload("res://runde_tempo.gd")


func tool_price() -> float:
	var p := 0.0
	for l in range(tool_level, tool_ziel(tool_level)):
		p += 90.0 * stufe_teuer(1.62, l)  # Update 39 Bremse  # v17: Start langsamer, spaeter guenstiger
	return p * TOOL_AUFSCHLAG * geld_s() * RUNDE.preis(season)


func bag_cap_at(lvl: int) -> int:
	return 3 + lvl * 2  # Update 38: feste Schritte statt exponentiell


func bag_cap(peer := 0) -> int:
	return bag_cap_at(bag_level) + 5 * tal("rucksack") + 2 * u("taschen") + ps(peer if peer != 0 else _my_id(), "tragen") + KAPI_BAG[kapi_lvl()] + (4 if wunder_wach(15) else 0) + (funktionen.waschbaer.extra_platz(peer if peer != 0 else _my_id()) if funktionen else 0) + (draussen.klima.extra_platz() if draussen else 0)


func bag_price() -> float:
	return 70.0 * stufe_teuer(1.55, bag_level) * geld_s() * RUNDE.preis(season)


func mill_mult() -> float:
	return mill_mult_at(mill_level)


## Für jeden Lohn (Wächter, Aufträge, Funde ...). Ab Runde 2 wächst er wie die Preise, sonst ist er weniger wert als ein einziger Stamm
func lohn_mult() -> float:
	return mill_mult() * RUNDE.preis(season)


## Update 38 (Adrian: endloses Hochstufen ist Quatsch): kleine feste Schritte, +20 % pro Stufe
func mill_mult_at(lvl: int) -> float:
	return (1.0 + 0.2 * lvl) * (1.0 + 0.06 * u("preis"))


## Update 38: 5 Stufen pro Zone fuer Werkzeug, Rucksack, Muehle und Magnet
const UP_PER_ZONE := 3  # Update 49: 25 Zonen x 3 = gleich viele Stufen wie frueher 15 x 5


func up_cap() -> int:
	return UP_PER_ZONE * unlocked_zone


func mill_price() -> float:
	return 140.0 * stufe_teuer(1.6, mill_level) * geld_s() * RUNDE.preis(season)


func money_mult() -> float:
	return bleib_mult() * glueck()


## Update 178: was kommt und geht (Nacht, Ereignisse, Goldfrucht, Grillfisch, Zigarre), wird zusammengezählt und hat eine Grenze.
## Vorher wurde es malgenommen: derselbe Rucksack brachte mal 2.500 und mal 20.600, danach war alles auf einmal bezahlbar.
const GLUECK_MAX := 3.0
func glueck(peer := 0) -> float:
	var s := 1.0
	if is_night():
		s += 0.5 + 0.1 * u("nachtschicht") + welt2.vollmond_mult() - 1.0
	if double_until > 0.0:
		s += 1.0
	s += float({"rausch": 1.0, "nebel": 0.3}.get(world_event, 0.0))
	if peer > 0:
		s += (0.3 if _srv_buff(peer, "sell") else 0.0) + (0.5 if _srv_buff(peer, "zigarre") else 0.0)
	return minf(s, GLUECK_MAX)


## Was bleibt: Camp, Blätter, Sammelbuch, Level ...
func bleib_mult() -> float:
	return (1.0 + base_bonus()) * (1.0 + 0.1 * blades) * book_mult() * feste.money_mult() * (1.0 + 0.01 * int(prog.get("lvl", 0))) * (1.1 if juke and juke.playing and not juke.auto else 1.0) * (1.0 + 0.02 * prog.get("licht", []).size()) * (1.0 + 0.01 * prog.get("buch", []).size()) * (draussen.insel.runde.tempo() if draussen else 1.0)  # v24 Lichtungen, v26 Tagebuch, v17 Level, v18 Musik-Bonus: wird mit dem Level immer schneller


func magnet_r() -> float:
	return 2.3 + magnet_level * 1.6 + 0.6 * u("magnetplus")


func magnet_price() -> float:
	return preis_heute(250.0 * pow(2.6, magnet_level))


func item_value(key: String) -> float:
	return ITEMS[key].sell * zone_value(unlocked_zone) / 6.0 * mill_mult()


## Schlafen die Helfer jetzt? Mit der Regel "Nur Nacht" haben sie Nachtschicht, sonst täten sie die ganze Runde nichts
func helfer_nacht() -> bool:
	return is_night() and not (draussen and draussen.insel.runde.an("nacht"))


## Der höchste Preis, den irgendwer für das Ding zahlt: Fischer Fiete und Zwerg Bruni zahlen mehr als der Laden
func verkauf_max(key: String) -> float:
	for npc in ["bruni", "fiete"]:
		if key in minen2._tausch_items(npc):
			return minen2.preis(key, npc)
	return item_value(key)


## Kaufpreis bei Händlern: nie unter dem, was der Verkauf bringt (sonst kauft und verkauft man sich reich)
func kauf_preis(key: String, n: int, faktor: float) -> float:
	return maxf(faktor * zone_value(unlocked_zone) * mill_mult(), verkauf_max(key) * n * 1.2)


## Für den Selbsttest: alles, was man kaufen, tauschen oder mischen kann, als [Name, Kosten, höchster Erlös]
func _geld_wege() -> Array:
	var l := [["Nachtmarkt Juwel", dorf.waren_preis(1), verkauf_max("juwel")]]
	for i in feste.ANGEBOTE.size():
		var o: Array = feste.ANGEBOTE[i]
		if ITEMS.has(o[0]):
			l.append(["Mo " + o[0], feste.preis(i), verkauf_max(o[0]) * int(o[1])])
	for w in draussen.karawane.WAREN:
		l.append(["Karawane " + w, draussen.karawane.preis(w), verkauf_max(w)])
	for k in funktionen.flohmarkt.NUTZ:
		l.append(["Floh " + k, funktionen.flohmarkt.preis(["item", k, false, true]), verkauf_max(k)])
	for t in KG_TRADES:
		l.append(["König " + t.get, item_value(t.give) * int(t.n), verkauf_max(t.get) * int(t.m)])
	for rezepte in [MIX, RAUCH]:
		for k in rezepte:
			var kosten := 0.0
			for z in rezepte[k].need:
				kosten += item_value(z) * int(rezepte[k].need[z])
			l.append(["Mischen " + k, kosten, verkauf_max(k)])
	l.append(["Grillfisch", item_value("fisch"), verkauf_max("grillfisch")])
	return l


## Nummer des echten Kalendertags (wechselt um Mitternacht nach der Uhr des Hosts)
func echter_tag() -> int:
	return int((Time.get_unix_time_from_system() + int(Time.get_time_zone_from_system().get("bias", 0)) * 60) / 86400.0)


func is_night() -> bool:
	return day_time < 0.25 or day_time > 0.8 or (world_event == "finsternis" and welt2.finster_k() > 0.5)  # Update 66


# ---------------------------------------------------------------- Welt-Bausteine

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true  # Update 130: Mix-Verlauf aus der Vertex-Farbe (ohne Farbe im Mesh: weiß, ändert nichts)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP  # Update 130 Grafik-Mix: weich gemalt statt Comic-Stufe
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	pixelize_mat(m, 0.5)  # Megabonk-Look: grobe Pixel-Textur auch auf allen Code-Objekten
	return m


## Update 130 Grafik-Mix: Kisten aus dem Code auch oben hell, unten dunkler; gleiche Größe = dasselbe Mesh
var _mix_kisten := {}

func _mix_kiste(size: Vector3) -> ArrayMesh:
	var key := "%.3f/%.3f/%.3f" % [size.x, size.y, size.z]
	if not _mix_kisten.has(key):
		var bm := BoxMesh.new()
		bm.size = size
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bm.get_mesh_arrays())
		mix_mesh(am)
		_mix_kisten[key] = am
	return _mix_kisten[key]


func _box(size: Vector3, pos: Vector3, color: Color, parent: Node, collide := true) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _mix_kiste(size)
	mi.material_override = _mat(color)
	if not collide:
		mi.position = pos
		parent.add_child(mi)
		return mi
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.add_child(mi)
	parent.add_child(body)
	return body


func _mesh(mesh: Mesh, pos: Vector3, color: Color, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(color)
	parent.add_child(mi)
	return mi


func _cyl(top: float, bottom: float, h: float, segs := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = segs
	return c


func _sphere(r: float, squash := 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 * squash
	return s


func _label(text: String, pos: Vector3, parent: Node, size := 96) -> Label3D:
	var l := Label3D.new()
	# Update 84 (Adrian: "schwebende Symbole scheiße"): Aktionen stehen nur unten am Bildschirm, wenn man davor steht
	l.text = "\n".join(Array(text.split("\n")).filter(func(x): return not "[E]" in x))
	l.font_size = mini(size, 60)  # Update 84: keine riesigen Schilder mehr
	l.outline_size = 12
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(1, 0.95, 0.75)
	l.visibility_range_end = 32.0 if size > 40 else 13.0  # Update 84: Schilder nur in der Naehe, kleine Namen erst ganz nah
	l.visibility_range_end_margin = 8.0
	l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	l.modulate.a = 0.0
	l.outline_modulate.a = 0.0
	l.add_to_group("wname")  # Update 87: hud2._blick_namen zeigt es nur, wenn man hinschaut
	parent.add_child(l)
	return l


## Update 84: schlichter dunkler HUD-Hintergrund statt Holzrahmen
func hud_sb(pad := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.05, 0.72)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = pad + 2
	sb.content_margin_right = pad + 2
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _glow(mi: MeshInstance3D, c: Color, e: float) -> void:
	var m: StandardMaterial3D = mi.material_override
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e


# ---------------------------------------------------------------- Welt

func _build_world() -> void:
	log_mesh = _cyl(0.25, 0.25, 1.6, 10)
	log_mat = _mat(Color(0.6, 0.38, 0.2))

	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	sky_res = SkyProxy.new()
	sky_res.mat = ShaderMaterial.new()
	sky_res.mat.shader = handy_shader(load("res://shaders/himmel.gdshader")) if mobile else load("res://shaders/himmel.gdshader")
	sky.sky_material = sky_res.mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	var stars := Image.create(1024, 512, false, Image.FORMAT_RGBA8)
	stars.fill(Color(1, 1, 1, 0))
	var srng := RandomNumberGenerator.new()
	srng.seed = 7
	for i in 1400:  # Sternenhimmel (nur nachts sichtbar)
		var sx := srng.randi() % 1024
		var sy := srng.randi() % 230
		var b := srng.randf_range(0.35, 1.0)
		stars.set_pixel(sx, sy, Color(1, 1, 0.95, b))
		if b > 0.9 and sx < 1023:
			stars.set_pixel(sx + 1, sy, Color(1, 1, 0.95, b * 0.5))
	sky_res.sky_cover = ImageTexture.create_from_image(stars)
	sky_res.sky_cover_modulate = Color(1, 1, 1, 0)
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX  # Update 130 Grafik-Mix wie im Probebild
	e.tonemap_exposure = 1.25
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.2
	e.fog_enabled = true
	e.fog_density = 0.0042
	e.fog_sky_affect = 0.25
	e.fog_aerial_perspective = DUNST_HIMMEL
	if mobile:  # Runde 202: beides las in jedem Bildpunkt das Himmelsbild. Die Spiegelung sieht man auf den matten Stoffen kaum, die Dunst-Farbe mischt _update_daylight
		e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		e.fog_aerial_perspective = 0.0
	e.volumetric_fog_density = 0.0022  # v30: Sonnenstrahlen durch die Baeume (nur Mittel/Hoch)
	e.volumetric_fog_albedo = Color(0.95, 0.92, 0.85)
	e.volumetric_fog_anisotropy = 0.7
	e.volumetric_fog_length = 90.0
	e.volumetric_fog_sky_affect = 0.0
	e.volumetric_fog_ambient_inject = 0.0
	e.ssao_radius = 1.6
	e.ssao_intensity = 1.6
	e.ssao_light_affect = 0.15
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.12
	e.adjustment_saturation = 1.16  # kraeftige Farben (AgX nimmt sonst Sättigung weg)
	env.environment = e
	env_res = e
	add_child(env)
	_setup_pixel_look()

	fireflies = CPUParticles3D.new()  # Gluehwuermchen in der Nacht
	fireflies.amount = 70
	fireflies.lifetime = 7.0
	fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fireflies.emission_box_extents = Vector3(22, 2.5, 22)
	fireflies.gravity = Vector3.ZERO
	fireflies.direction = Vector3(0, 1, 0)
	fireflies.spread = 180.0
	fireflies.initial_velocity_min = 0.1
	fireflies.initial_velocity_max = 0.5
	fireflies.local_coords = false
	var fm := SphereMesh.new()
	fm.radius = 0.05
	fm.height = 0.1
	fm.radial_segments = 6
	fm.rings = 3
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(0.8, 1, 0.35)
	fmat.emission_enabled = true
	fmat.emission = Color(0.7, 1, 0.3)
	fmat.emission_energy_multiplier = 4.0
	fm.material = fmat
	fireflies.mesh = fm
	var fc := Curve.new()
	fc.add_point(Vector2(0, 0))
	fc.add_point(Vector2(0.2, 1))
	fc.add_point(Vector2(0.8, 1))
	fc.add_point(Vector2(1, 0))
	fireflies.scale_amount_curve = fc
	fireflies.position = SPAWN + Vector3(0, 1.5, 0)
	fireflies.emitting = false
	add_child(fireflies)
	interact = preload("res://interact.gd").new()  # vor den Modulen: sie fragen interact.blick()
	interact.name = "Interact"
	interact.main = self
	add_child(interact)
	leben = preload("res://leben.gd").new()
	leben.name = "Leben"
	leben.main = self
	add_child(leben)
	halle = preload("res://halle.gd").new()
	halle.name = "Halle"
	halle.main = self
	add_child(halle)
	aexte = preload("res://aexte.gd").new()
	aexte.name = "Aexte"
	aexte.main = self
	add_child(aexte)
	beute = preload("res://beute.gd").new()
	beute.name = "Beute"
	beute.main = self
	add_child(beute)
	beute.bauen()
	werkstatt = preload("res://werkstatt.gd").new()
	werkstatt.name = "Werkstatt"
	werkstatt.main = self
	add_child(werkstatt)
	begegnung = preload("res://begegnung.gd").new()
	begegnung.name = "Begegnung"
	begegnung.main = self
	add_child(begegnung)
	finale = preload("res://finale.gd").new()
	finale.name = "Finale"
	finale.main = self
	add_child(finale)
	tiere = preload("res://tiere.gd").new()
	tiere.name = "Tiere"
	tiere.main = self
	add_child(tiere)
	freunde = preload("res://freunde.gd").new()
	freunde.name = "Freunde"
	freunde.main = self
	add_child(freunde)
	geschichten = preload("res://geschichten.gd").new()
	geschichten.name = "Geschichten"
	geschichten.main = self
	add_child(geschichten)
	komfort = preload("res://komfort.gd").new()
	komfort.name = "Komfort"
	komfort.main = self
	add_child(komfort)
	look = preload("res://look.gd").new()
	look.name = "Look"
	look.main = self
	add_child(look)
	feste = preload("res://feste.gd").new()
	feste.name = "Feste"
	feste.main = self
	add_child(feste)
	minen2 = preload("res://minen2.gd").new()
	minen2.name = "Minen2"
	minen2.main = self
	add_child(minen2)
	welt2 = preload("res://welt2.gd").new()
	welt2.name = "Welt2"
	welt2.main = self
	add_child(welt2)
	waechter = preload("res://waechter.gd").new()
	waechter.name = "Waechter"
	waechter.main = self
	add_child(waechter)
	uiw = preload("res://ui_werte.gd").new()
	uiw.name = "UiWerte"
	uiw.main = self
	add_child(uiw)
	dorf = preload("res://dorf.gd").new()
	dorf.name = "Dorf"
	dorf.main = self
	add_child(dorf)
	campwege = preload("res://campwege.gd").new()
	campwege.name = "CampWege"
	campwege.main = self
	add_child(campwege)
	gh = preload("res://gaensehaut.gd").new()
	gh.name = "Gaensehaut"
	gh.main = self
	add_child(gh)
	frage = preload("res://frage.gd").new()
	frage.name = "Frage"
	frage.main = self
	add_child(frage)
	hud2 = preload("res://hud2.gd").new()  # Update 84: neue Anzeige
	hud2.name = "Hud2"
	hud2.main = self
	add_child(hud2)
	wz2 = preload("res://werkzeuge2.gd").new()  # Update 86: Werkzeuge 2 (Spitzhacke, Steinbaeume, Zwei-Mann-Saege)
	wz2.name = "Wz2"
	wz2.main = self
	add_child(wz2)
	foerder = preload("res://foerder.gd").new()
	foerder.name = "Foerder"
	foerder.main = self
	add_child(foerder)
	stationen = preload("res://stationen.gd").new()
	stationen.name = "Stationen"
	stationen.main = self
	add_child(stationen)
	hschule = preload("res://helferschule.gd").new()
	hschule.name = "HelferSchule"
	hschule.main = self
	add_child(hschule)
	tbaum = preload("res://talentbaum.gd").new()
	tbaum.name = "TalentBaum"
	tbaum.main = self
	add_child(tbaum)
	rauchen = preload("res://rauchen.gd").new()
	rauchen.name = "Rauchen"
	rauchen.main = self
	add_child(rauchen)
	schleichen = preload("res://schleichen.gd").new()
	schleichen.name = "Schleichen"
	schleichen.main = self
	add_child(schleichen)
	probe = PROBE.new()  # Update 167
	probe.name = "Probe"
	probe.main = self
	add_child(probe)
	kreativ = preload("res://kreativ.gd").new()
	kreativ.name = "Kreativ"
	kreativ.main = self
	add_child(kreativ)
	trupp = preload("res://trupp.gd").new()  # Update 149: Helfer kommen zu markierten Bäumen
	trupp.name = "Trupp"
	trupp.main = self
	add_child(trupp)
	sammler = preload("res://sammler.gd").new()  # Update 156
	sammler.name = "Sammler"
	sammler.main = self
	add_child(sammler)
	faehig = preload("res://faehig.gd").new()
	faehig.name = "Faehig"
	faehig.main = self
	add_child(faehig)
	holztafel = preload("res://holztafel.gd").new()
	holztafel.name = "Holztafel"
	holztafel.main = self
	add_child(holztafel)
	rucksack3d = preload("res://rucksack3d.gd").new()
	rucksack3d.name = "Rucksack3D"
	rucksack3d.main = self
	add_child(rucksack3d)
	regal = preload("res://regal.gd").new()
	regal.name = "Regal"
	regal.main = self
	add_child(regal)
	ausbau = preload("res://ausbau.gd").new()  # Ausbau-Show an den Stationen
	ausbau.name = "AusbauShow"
	ausbau.main = self
	add_child(ausbau)
	upgf = preload("res://upgfenster.gd").new()
	upgf.name = "UpgFenster"
	upgf.main = self
	add_child(upgf)
	draussen = preload("res://draussen.gd").new()  # Update 122
	draussen.name = "Draussen"
	draussen.main = self
	add_child(draussen)
	holzhof = preload("res://holzhof.gd").new()
	holzhof.name = "HolzhofLogik"
	holzhof.main = self
	add_child(holzhof)
	schrift = preload("res://schrift.gd").new()  # Update 147: Schrift in der Welt lesbar
	schrift.main = self
	add_child(schrift)
	hallen = preload("res://hallen.gd").new()  # Update 147: Werkstatt, Holzlager, Markthalle
	hallen.main = self
	add_child(hallen)
	tipps = preload("res://tipps.gd").new()
	tipps.main = self
	add_child(tipps)
	raten = preload("res://raten.gd").new()
	raten.main = self
	add_child(raten)
	rueckgabe.name = "Rueckgabe"
	rueckgabe.main = self
	add_child(rueckgabe)
	kreise = preload("res://kreise.gd").new()  # Update 147: Abgabe-Kreise am Boden
	kreise.main = self
	add_child(kreise)
	schilder = preload("res://schilder.gd").new()  # Update 132
	schilder.main = self
	add_child(schilder)
	hg = preload("res://hackgefuehl.gd").new()  # Überarbeitung C: Hacken-Gefühl und Klang
	hg.main = self
	hg.name = "HackGefuehl"
	add_child(hg)
	hs = preload("res://hackspass.gd").new()  # Update 158
	hs.main = self
	hs.name = "HackSpass"
	add_child(hs)
	stur = preload("res://sturbaum.gd").new()
	stur.main = self
	stur.name = "SturBaum"
	add_child(stur)
	zonen = preload("res://zonen.gd").new()  # Update 127
	zonen.name = "ZonenLogik"
	zonen.main = self
	add_child(zonen)
	kurs = preload("res://kurs.gd").new()  # Update 110
	kurs.name = "KursLogik"
	kurs.main = self
	add_child(kurs)
	bauwerk = preload("res://bauwerk.gd").new()  # C-Liste: Aussichtsturm, Wochen-Wettbewerb, Skulpturen-Park
	bauwerk.name = "BauwerkLogik"
	bauwerk.main = self
	add_child(bauwerk)
	affen = preload("res://affen.gd").new()
	affen.name = "AffenLogik"
	affen.main = self
	add_child(affen)
	for d113 in [["koehlerei", "res://koehlerei.gd"], ["zunft", "res://zunft.gd"], ["handwerk", "res://handwerk.gd"]]:  # Update 113
		var n113: Node = load(d113[1]).new()
		n113.name = str(d113[0]).capitalize()
		n113.main = self
		add_child(n113)
		set(d113[0], n113)
	campleben = preload("res://campleben.gd").new()
	campleben.name = "CampLeben"
	campleben.main = self
	add_child(campleben)
	helfer2 = preload("res://helfer2.gd").new()
	helfer2.name = "Helfer2"
	helfer2.main = self
	add_child(helfer2)
	tutor = preload("res://tutorial.gd").new()
	tutor.name = "Tutorial"
	tutor.main = self
	add_child(tutor)
	guistil = preload("res://guistil.gd").new()
	guistil.name = "GuiStil"
	guistil.main = self
	add_child(guistil)
	minikarte = preload("res://minikarte.gd").new()
	minikarte.name = "Minikarte"
	minikarte.main = self
	add_child(minikarte)
	for k in ["laster", "rangtafel"]:  # Update 106
		var n106: Node = load("res://%s.gd" % k).new()
		n106.name = k.capitalize() + "Logik"
		n106.main = self
		add_child(n106)
		set(k, n106)
	haende = preload("res://haende.gd").new()  # Update 106
	haende.name = "Haende"
	haende.main = self
	add_child(haende)
	wurf = preload("res://wurf.gd").new()
	wurf.name = "Wurf"
	wurf.main = self
	add_child(wurf)
	schmiede2 = preload("res://amboss.gd").new()
	schmiede2.name = "Schmiede2"
	schmiede2.main = self
	add_child(schmiede2)
	industrie = preload("res://industrie.gd").new()
	industrie.name = "IndustrieLogik"
	industrie.main = self
	add_child(industrie)
	for c7 in [["stoerer", "res://stoerer.gd"], ["totems", "res://totems.gd"], ["spiel", "res://spiel.gd"]]:  # C7
		var c7n: Node = load(c7[1]).new()
		c7n.name = c7[0].capitalize() + "Logik"
		c7n.main = self
		set(c7[0], c7n)
		add_child(c7n)
	berufe = preload("res://berufe.gd").new()
	berufe.name = "Berufe"
	berufe.main = self
	add_child(berufe)
	sitze = preload("res://helfersitze.gd").new()  # Helfer-Plan: Sitze an den Arbeitsorten
	sitze.name = "HelferSitze"
	sitze.main = self
	add_child(sitze)
	funktionen = preload("res://funktionen.gd").new()  # Update 125
	funktionen.name = "FunktionenLogik"
	funktionen.main = self
	add_child(funktionen)
	viertel = preload("res://viertel.gd").new()
	viertel.name = "Viertel"
	viertel.main = self
	add_child(viertel)
	netze = preload("res://netze.gd").new()
	netze.name = "Netze"
	netze.main = self
	add_child(netze)
	campschmuck = preload("res://campschmuck.gd").new()
	campschmuck.name = "Campschmuck"
	campschmuck.main = self
	add_child(campschmuck)
	if OS.has_feature("template"):  # beim Entwickeln immer frisch rechnen
		baumdatei = _baumdatei()
		_orte_setzen(baumdatei[7] if baumdatei.size() == 8 else [])
	film = preload("res://film.gd").new()  # Update 149: kurze Szene, wenn etwas fertig gebaut ist
	film.name = "Film"
	film.main = self
	add_child(film)
	anfang = preload("res://anfang.gd").new()
	anfang.name = "Anfang"
	anfang.main = self
	add_child(anfang)
	baustellen = preload("res://baustellen.gd").new()  # Update 149: das Camp wächst
	baustellen.name = "Baustellen"
	baustellen.main = self
	add_child(baustellen)
	for a114 in OS.get_cmdline_user_args():
		if a114.begins_with("--simbot="):  # Update 114: Prüf-Spieler im Zeitraffer (simbot.gd)
			var sb: Node = preload("res://simbot.gd").new()
			sb.name = "SimBot"
			sb.main = self
			add_child(sb)
	werkbank2 = preload("res://werkbank2.gd").new()
	werkbank2.name = "Werkbank2"
	werkbank2.main = self
	add_child(werkbank2)
	for nm in ["guete", "haus", "forst"]:  # Update 121
		var mo: Node = load("res://%s.gd" % nm).new()
		mo.name = nm.capitalize() + "Logik"
		mo.main = self
		add_child(mo)
		set(nm, mo)
	meinbaum = preload("res://meinbaum.gd").new()
	meinbaum.name = "MeinBaum"
	meinbaum.main = self
	add_child(meinbaum)
	juwelen = preload("res://juwelen.gd").new()
	juwelen.name = "Juwelen"
	juwelen.main = self
	add_child(juwelen)
	holz2 = preload("res://holz2.gd").new()
	holz2.name = "Holz2"
	holz2.main = self
	add_child(holz2)
	welt3 = preload("res://welt3.gd").new()
	welt3.name = "Welt3"
	welt3.main = self
	add_child(welt3)
	welt6 = preload("res://welt6.gd").new()  # Update 115
	welt6.name = "Welt6"
	welt6.main = self
	add_child(welt6)
	kunden = preload("res://kunden.gd").new()
	kunden.name = "Kunden"
	kunden.main = self
	add_child(kunden)
	sbau = preload("res://saegebau.gd").new()
	sbau.name = "SaegeBau"
	sbau.main = self
	add_child(sbau)
	karte = preload("res://karte.gd").new()
	karte.name = "Karte"
	karte.main = self
	add_child(karte)
	schrank = preload("res://kleiderschrank.gd").new()
	schrank.name = "Schrank"
	schrank.main = self
	add_child(schrank)
	hmarkt = preload("res://helfermarkt.gd").new()
	hmarkt.name = "HelferMarkt"
	hmarkt.main = self
	add_child(hmarkt)
	handy = preload("res://handy.gd").new()
	handy.name = "Handy"
	handy.main = self
	add_child(handy)
	menues = preload("res://menues.gd").new()
	menues.name = "Menues"
	menues.main = self
	add_child(menues)

	sun = DirectionalLight3D.new()
	sun.light_volumetric_fog_energy = 3.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	sun.shadow_blur = 1.6  # Update 66: weiche Schatten
	add_child(sun)

	var ext := 0.0  # Update 50: krummer Rand, Boden muss bis zur weitesten Beule reichen
	for i in 360:
		ext = maxf(ext, _eucl_c(_at_q(TAU * i / 360.0, ZR[MAX_ZONE])))
	var size: float = ext * 2.0 + 80.0
	boden_breite = size
	var ground := StaticBody3D.new()
	ground.position = CENTER + Vector3(0, -1, 0)
	var gmi := MeshInstance3D.new()
	gmi.mesh = _boden_mesh(size)
	# Kollision: drei Klötze, das Meer hinter der Mauer bleibt frei (reinfallen = der Fischer hilft)
	var meer_z := MEER_Z - CENTER.z
	for kl in [[Vector3(size, 2, size / 2.0 - meer_z), Vector3(0, 0, (size / 2.0 + meer_z) / 2.0)],
			[Vector3(size / 2.0 - MEER_X, 2, size / 2.0 + meer_z), Vector3((size / 2.0 + MEER_X) / 2.0, 0, (meer_z - size / 2.0) / 2.0)],
			[Vector3(size / 2.0 - MEER_X, 2, size / 2.0 + meer_z), Vector3(-(size / 2.0 + MEER_X) / 2.0, 0, (meer_z - size / 2.0) / 2.0)]]:
		var gcs := CollisionShape3D.new()
		var gbs := BoxShape3D.new()
		gbs.size = kl[0]
		gcs.shape = gbs
		gcs.position = kl[1]
		ground.add_child(gcs)
	gmi.position.y = 1
	var gsh := Shader.new()
	gsh.code = GROUND_SHADER
	var gmat := ShaderMaterial.new()
	gmat.shader = gsh
	boden_mat = gmat
	gmat.set_shader_parameter("camp", Vector2(CENTER.x, CENTER.z))
	gmat.set_shader_parameter("fab", Vector2(FAB_POS.x, FAB_POS.z))
	gmat.set_shader_parameter("hain", Vector2(HAIN_POS.x, HAIN_POS.z))
	gmat.set_shader_parameter("camp_r", ZR[0] - 3.0)
	if DisplayServer.get_name() != "headless":
		gmat.set_shader_parameter("lager", LP.maske())
		gmat.set_shader_parameter("lager_m", LP.MASKE_M)
		gmat.set_shader_parameter("abgabe", LP.kreis_mitten())
	gmat.set_shader_parameter("zr", PackedFloat32Array(ZR))
	var tints := PackedVector3Array()
	var patches := PackedColorArray()
	for z in MAX_ZONE + 2:  # Grafik: vorher Blattfarbe halb gemischt und nur zu 45 % -> ueberall fast gleiches Gruen
		var gb: Array = ZONE_GROUND[clampi(z, 1, MAX_ZONE)]
		var g: Color = gb[0]
		var lg := _ground_mild(g).srgb_to_linear()  # Shader rechnet linear (grass_a/b sind source_color)
		tints.append(Vector3(lg.r, lg.g, lg.b))
		var lp: Color = _ground_mild(gb[1]).srgb_to_linear()
		patches.append(Color(lp.r, lp.g, lp.b, gb[2]))
	gmat.set_shader_parameter("ztint", tints)
	gmat.set_shader_parameter("zpatch", patches)
	gmi.material_override = gmat
	ground.add_child(gmi)
	add_child(ground)
	if mobile and DisplayServer.get_name() != "headless":  # Runde 202: am Handy liegt der Boden als fertiges Bild da
		var bb: Node = BODENBILD.new()
		boden_bild = bb
		bb.main = self
		bb.boden = gmi
		gmi.layers = BODEN_EBENE
		add_child(bb)

	EIGENKLANG.laden(self)  # Update 187: gebackene Klänge, Erkennungsmelodie, Dauer-Klänge an Orten
	eigenklang = EIGENKLANG.new()
	eigenklang.name = "Eigenklang"
	eigenklang.main = self
	add_child(eigenklang)
	eigenklang.dauer("l_feuer", null, FIRE_POS + Vector3(0, 0.6, 0), -5.0)
	var outer := Node3D.new()
	add_child(outer)
	_build_wall(ZR[MAX_ZONE] + 1.0, Color(0.1, 0.35, 0.12), outer)
	_build_camp()
	schrank.bauen()
	sbau.bauen()
	welt3.bauen()
	holz2.bauen()
	werkbank2.bauen()
	stationen.bauen()
	tbaum.bauen()
	meinbaum.bauen()
	regal.bauen()
	holzhof.bauen()
	haus.bauen()  # Update 121 (Forst baut sich ins Grundstück mit)
	zonen.bauen()  # Update 127
	hg.bauen()
	kurs.bauen()  # Update 110
	affen.bauen()
	koehlerei.bauen()  # Update 113
	zunft.bauen()
	campleben.bauen()  # Update 114
	helfer2.bauen()
	tutor.bauen()
	rangtafel.bauen()  # Update 106
	laster.bauen()
	schmiede2.bauen()  # Update 106
	welt6.bauen()  # Update 115
	totems.bauen()
	spiel.bauen()
	berufe.bauen()
	funktionen.bauen()  # Update 125
	draussen.bauen()  # Update 122
	bauwerk.bauen()  # C-Liste
	viertel.bauen()
	hallen.bauen()
	schilder.bauen()  # Update 132
	campschmuck.bauen()
	for i in TEMPLES.size():
		_build_temple(i, TEMPLES[i])
	_build_hain()
	_build_fab()
	industrie.bauen()
	_build_trees()
	_build_plants()
	_build_monkeys()
	_make_special(0, "mega", 0, mega_pos(), MEGA_HP, MEGA_HP)

	var pt := Timer.new()  # Update 110: Leistung, kleine Dinge weit weg nicht zeichnen, Kleinkram ohne Schatten
	pt.wait_time = 10.0  # Update 201: 60 s ließen eine neue Zone beim Durchlaufen ganz ohne Sichtweiten und große Netze
	pt.autostart = true
	pt.timeout.connect(perf_tune)
	add_child(pt)
	get_tree().create_timer(12.0).timeout.connect(perf_tune)

	piece_root = Node3D.new()
	add_child(piece_root)
	players_node = Node3D.new()
	players_node.name = "Players"
	add_child(players_node)
	_rebuild_zone_stuff(1)


# ---------------------------------------------------------------- Zonen

const MEGA_HP := 2.0e12  # Update 39: richtiges Finale


const MEER_X := 480.0   # halbe Breite vom Meer um die Inseln
const MEER_Z := -1232.0  # südlich davon trägt der Boden


## Hier liegt Wasser statt Waldboden (hinter der Mauer im Norden)
func im_meer(p: Vector3) -> bool:
	return p.z < -1000.0 and absf(p.x) < MEER_X and _dist_c(p) > ZR[MAX_ZONE] + 2.0


## Bodenfläche mit einer Bucht im Norden: hinter der Mauer liegt das Meer mit den Inseln
func _boden_mesh(size: float) -> ArrayMesh:
	var h := size / 2.0
	var rand := PackedVector2Array([Vector2(-h, -h), Vector2(-MEER_X, -h)])
	for k in 61:
		var p := _at_q(-PI / 2.0 + lerpf(-0.42, 0.42, k / 60.0), ZR[MAX_ZONE] + 2.0) - CENTER
		if absf(p.x) < MEER_X:
			if rand.size() == 2:
				rand.append(Vector2(-MEER_X, p.z))
			rand.append(Vector2(p.x, p.z))
	rand.append(Vector2(MEER_X, rand[rand.size() - 1].y))
	rand.append_array([Vector2(MEER_X, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_tangent(Plane(1, 0, 0, 1))
	var idx := Geometry2D.triangulate_polygon(rand)
	for t in range(0, idx.size(), 3):
		var a := rand[idx[t]]
		var b := rand[idx[t + 1]]
		var c := rand[idx[t + 2]]
		if (b - a).cross(c - a) < 0.0:  # Oberseite nach oben
			var tausch := b
			b = c
			c = tausch
		for q in [a, b, c]:
			st.add_vertex(Vector3(q.x, 0, q.y))
	return st.commit()


func mega_pos() -> Vector3:
	return _at_q(-PI / 2.0, (ZR[MAX_ZONE - 1] + ZR[MAX_ZONE]) / 2.0)


## Update 50 (Adrian: "nicht nur wie nen Kreis"): Zonen-Raender sind krumm. _dist_c ist der "Zonen-Abstand":
## echter Abstand x Beule je Richtung. Gleiche Formel im GROUND_SHADER (zone_q). Im Camp und im Norden (Mega-Baum, Inseln) rund.
func _warp(a: float, d: float) -> float:
	var amp := smoothstep(ZR[0] + 10.0, ZR[3], d) * smoothstep(0.1, 0.45, absf(wrapf(a + PI / 2.0, -PI, PI)))
	return 1.0 + amp * (0.14 * sin(3.0 * a + 1.3) + 0.09 * sin(5.0 * a + 0.7 + d / 600.0) + 0.06 * sin(9.0 * a + 2.1 - d / 450.0))


## Weltpunkt in Richtung a mit Zonen-Abstand q
func _at_q(a: float, q: float) -> Vector3:
	var d := q
	for k in 3:
		d = q / _warp(a, d)
	return CENTER + Vector3(cos(a) * d, 0, sin(a) * d)


func _eucl_c(p: Vector3) -> float:
	return Vector2(p.x - CENTER.x, p.z - CENTER.z).length()


## Update 113 Lager-Ordnung (Adrian: "das Lager sortieren, ist ja alles durcheinander"): vier Viertel, jedes in einer
## Richtung vom Lagerfeuer (Winkel atan2(z, x), Grad). Wer im Plan steht, sucht seinen Platz in seinem Viertel.
const LAGER_VIERTEL := {
	"holz": {"winkel": 45.0, "name": "Handwerk"},
	"handel": {"winkel": 135.0, "name": "Handel"},
	"wohnen": {"winkel": -135.0, "name": "Wohnen"},
	"natur": {"winkel": -90.0, "name": "Abenteuer"},
	"markt": {"winkel": -45.0, "name": "Spaß & Feierabend"},
}
const LAGER_PLAN := {
	"Koehlerplatz": "holz", "Kohlenmeiler": "holz", "Laster": "handel",
	"Gaertnerei": "wohnen", "KapiStall": "wohnen",
	"WochenWettbewerb": "markt", "SkulpturenPark": "markt", "AussichtsTurm": "natur",
	"Museum": "markt", "Taverne": "markt", "AxtStaender": "holz",
	"Flohmarkt": "markt", "Wunschbrunnen": "natur", "WetterWette": "natur", "DuellPlatz": "holz", "MessTafel": "holz",
	"Badehaus": "handel", "Harzkueche": "holz", "Papiermuehle": "holz", "Zeitung": "handel", "Ruhmeshalle": "markt", "WunderGarten": "handel", "Wetterstation": "natur", "Leuchtturm": "handel",
	"KapiWippe": "markt", "Karussell": "natur", "Klausi": "markt", "RiesenElefant": "holz",
}


## Strafpunkte für einen Platz außerhalb des eigenen Viertels (bis 20° Abweichung frei)
func lager_strafe(n: Node3D) -> float:
	var v: String = LAGER_PLAN.get(str(n.name), "")
	if v == "":
		return 0.0
	var p := n.global_position
	var a := atan2(p.z - CENTER.z, p.x - CENTER.x)
	var ab := absf(wrapf(a - deg_to_rad(float(LAGER_VIERTEL[v].winkel)), -PI, PI))
	return maxf(0.0, ab - 0.35) * 900.0


## Fester Platz aus lagerplan.gd (true = steht). neu_ok: ein neues Gebäude bekommt einen freien Bauplatz.
func lager_platz(n: Node3D, platz: AABB, neu_ok := false) -> bool:
	return lplan.hin(n, platz, neu_ok)


## Punkt vor/neben einer Station, mit ihrer Drehung (lokal -Z = vorn)
func st_ort(k: String, lokal := Vector3.ZERO) -> Vector3:
	return station_pos[k] + Basis(Vector3.UP, station_rot.get(k, 0.0)) * lokal


## Freien Platz im eigenen Viertel suchen: Ringe um anker, nichts darf ineinander stecken, wenig Bäume
func lager_suche(n: Node3D, platz: AABB, anker: Vector3, ringe: Array, frei := []) -> void:
	if lager_platz(n, platz, true):
		return
	var alle: Array = find_children("*", "MeshInstance3D", true, false)
	var best := 1e12
	var wahl := n.position
	var dw := n.rotation.y
	for r in ringe:
		for w in 24:
			var ang := w * TAU / 24.0
			var q: Vector3 = anker + Vector3(cos(ang), 0, sin(ang)) * float(r)
			q.y = 0.0
			n.position = q
			var zu: Vector3 = _flat(CENTER) - q  # Vorderseite zur Camp-Mitte
			n.rotation.y = atan2(-zu.x, -zu.z)
			var s: float = lager_strafe(n) + lplan.strafe(n, platz) + float(r) * 0.5 + funktionen.baeume_auf(n, platz).size() * 8.0
			var wb: AABB = n.global_transform * platz
			for f in frei:
				if (f as AABB).intersects(wb):
					s += 1000.0
			if s >= best:
				continue
			s += stationen._treffer(n, alle, platz).size() * 1000.0
			if s < best:
				best = s
				wahl = q
				dw = n.rotation.y
	n.position = wahl
	n.rotation.y = dw
	if multiplayer.is_server():
		funktionen._roden(n, platz)


func _dist_c(p: Vector3) -> float:
	var d := Vector2(p.x - CENTER.x, p.z - CENTER.z).length()
	return d * _warp(atan2(p.z - CENTER.z, p.x - CENTER.x), d)


func zone_at(p: Vector3) -> int:
	var d := _dist_c(p)
	for z in range(1, MAX_ZONE + 1):
		if d < ZR[z]:
			return z
	return MAX_ZONE


## Update 49: 25 statt 15 Zonen, gleicher Weg bis zum Ende: Zone 25 ist so viel wert wie frueher Zone 15
## Update 118 (Adrian: "Preise klein, langsam wachsend bis ca. 1 Mio"): ab Zone 3 wird ALLES Geld
## (Holzwerte, Preise, Belohnungen) mit demselben Faktor kleiner, pro Zone x0.33. Das Verhältnis Preis zu Einkommen
## bleibt in jeder Zone genau wie vorher, nur die Zahlen bleiben klein (Werkzeug in Zone 25 ~3 Mio statt ~10^17).
## Geld in der Tasche wird beim Zonenwechsel nicht kleiner: das ist der kleine Schub einer neuen Zone.
## Update 147: ab Zone 9 nur noch x0.49. Mit 0.33 war ein Stamm in Zone 25 fast nichts mehr wert (Prüf-Spieler: Zone 10
## 10 K pro Minute, Zone 25 nur 90). Jetzt bleibt Holz gleich viel wert und das Einkommen wächst langsam weiter.
const GELD_S := 0.33
const GELD_SPAET := 0.49
const SPAET_AB := 9


func geld_s(z := 0) -> float:  # 0 = beste offene Zone
	if z <= 0:
		z = unlocked_zone
	return pow(GELD_S, clampi(z - 2, 0, SPAET_AB - 2)) * pow(GELD_SPAET, maxi(0, z - SPAET_AB))


## Fester Preis im Geld von heute. Was man liegen lässt, wird mit jeder Zone billiger, aber nie geschenkt (früher stand da "<0.01 Geld")
const PREIS_BODEN := 5.0  # Stämme

func preis_heute(p: float) -> float:
	return maxf(p * geld_s(), PREIS_BODEN * zone_value(unlocked_zone) * mill_mult())


func zq(z: int) -> float:
	return 1.0 + (maxi(z, 1) - 1) * 14.0 / 24.0


func zone_value(z: int) -> float:
	return 6.0 * pow(3.5, zq(z) - 1.0) * geld_s()


## Was ein Stamm aus Zone z beim Verkaufen wirklich bringt, wenn "offen" die beste offene Zone ist (jede neue Zone macht alles Geld kleiner)
func stamm_geld(z: int, offen: int) -> float:
	return zone_value(z) / geld_s() * geld_s(offen) * mastery_mult(z) * market_f(z) * sell_mult(_my_id()) * holzhof.vielfalt_mult()


## Update 197: Geld je Stamm sinkt mit der Zone, alle Preise sinken noch mehr. Den Gewinn versteht man in Stämmen: was jetzt 100 Stämme
## der besten Zone kostet, kostet nach der nächsten Zone nur noch so viele. Ohne Marktpreis, der wechselt ja ständig.
func staemme_danach(z: int) -> int:
	return ceili(100.0 * zone_value(z) * mastery_mult(z) / (zone_value(z + 1) * mastery_mult(z + 1)))


static func staemme_text(n: int) -> String:
	return "1 Stamm" if n == 1 else "%d Stämme" % n


func zone_price(z: int) -> float:
	return 8000.0 * pow(10.0, zq(mini(z, SPAET_AB)) - 2.0) * pow(2.7, maxi(0, z - SPAET_AB)) * pow(0.9, tal("zone")) * geld_s()  # v29 + Update 35 (Adrian: "zu leicht in neue Zonen"): jede Zone ~2,5x mehr Staemme als die davor


## Update 151: was zone_price(z) kostet, wenn Zone z gerade aufgeht. Damit bleibt der Preis stehen: sonst wurde alles, was man
## liegen ließ, mit jeder neuen Zone billiger und war am Ende geschenkt ("<0.01").
func zone_preis_fest(z: int) -> float:
	return zone_price(z) / geld_s() * geld_s(z)


## Update 117: Zonen mit Wächter kosten kein Geld mehr. Der gefallene Wächter (und das Level) öffnet die Hecke.
## zone_price bleibt als Maß für andere Preise (Stationen, Runen, Transport ...).
const WAECHTER_ANFANG := {2: 0.67, 3: 0.8, 4: 0.85}  # Update 206: die ersten drei dauerten am längsten (260, 205 und 200 s, alle danach 95 bis 158)
const ERSTE_HECKE := 1.5  # Update 178: Zone 1 soll 30 bis 40 Minuten dauern (Prüf-Spieler, der auf die Hecke spart)


func zone_kosten(z: int) -> float:
	return 0.0 if waechter and z >= waechter.AB_ZONE else zone_price(z) * (ERSTE_HECKE / HECKE_TEILE if z == 2 else 1.0)


## Update 195: die erste Hecke zahlt man in Stücken, sonst spart man 10 bis 16 Minuten am Stück. zone_kosten(2) ist der Preis für ein Stück.
const HECKE_TEILE := 3

func hecke_teil() -> int:
	return int(prog.get("hecke", 0)) if unlocked_zone == 1 else 0


func zone_hp(z: int) -> float:
	return zone_hp_roh(z) * tool_norm(z) * boni_norm(z)


func baum_hp(z: int) -> float:
	return zone_hp(z) * zaeh(z)


## ohne das Werkzeug: Maß für den Grundschaden der Äxte (beute.axt_dmg)
func zone_hp_roh(z: int) -> float:
	return 120.0 if z <= 1 else 90.0 * pow(3.0, zq(z) - 1.0)  # v15 dreimal zaeher, v17 Zone 1 noch etwas zaeher


## Hartholz: ab Zone 3 braucht man eine bestimmte Werkzeug-Klasse, sonst nur 20 % Schaden
func zone_req_tier(z: int) -> int:
	return clampi(roundi(zq(z)) - 2, 0, TOOL_TIERS.size() - 1)  # Update 39: 15 Stufen


func hard_mult(_z: int) -> float:
	return 1.0  # Update 115: Zonen sperrt jetzt das Holzfäller-Level, die Axt-Zone macht Bäume weich oder zäh


func _zone_band(z: int) -> Vector2:
	return Vector2(ZR[z - 1] + 3.0, ZR[z] - 3.0)


func _polar(z: int, a: float, f: float) -> Vector3:
	return _at_q(a, lerpf(ZR[z - 1], ZR[z], f))


var _truck_cache := {}


func _truck_spots(z: int) -> Array:
	if _truck_cache.has(z):
		return _truck_cache[z]
	var pts := []
	var n := maxi(4, int(TAU * float(ZR[z - 1]) / 420.0))  # Update 49: grosse Ringe bekommen mehr Laster
	for k in n:
		var p := _polar(z, z * 0.37 + k * TAU / n, 0.3)
		for t in TRAILS:  # nicht mitten auf einen Pfad
			var ta := trail_angle(t, _eucl_c(p))
			if absf(wrapf(z * 0.37 + k * TAU / n - ta, -PI, PI)) * _eucl_c(p) < 12.0:
				p = _polar(z, z * 0.37 + k * TAU / n + 18.0 / _eucl_c(p), 0.3)
		var a: float = atan2(p.z - CENTER.z, p.x - CENTER.x)
		for schritt in 30:  # Update 148: nicht in einen Tempel oder ein anderes festes Bauwerk
			if _laster_frei(p, z):
				break
			a += 6.0 / _eucl_c(p)
			p = _polar(z, a, 0.3)
		pts.append(p)
	_truck_cache[z] = pts
	return pts


func _laster_frei(p: Vector3, z: int) -> bool:
	for t in TEMPLES:
		if _flat(p).distance_to(t) < 16.0:
			return false
	for t in TRAILS:
		if absf(wrapf(atan2(p.z - CENTER.z, p.x - CENTER.x) - trail_angle(t, _eucl_c(p)), -PI, PI)) * _eucl_c(p) < 9.0:
			return false
	return not in_hain(p) and _flat(p).distance_to(lichtung_pos(z)) > 14.0 and _flat(p).distance_to(FAB_POS) > FAB_HALF + 8.0 and _flat(p).distance_to(GEHEIM_POS) > 16.0


## Update 49: Open-World-Gefuehl: grosse Wiesen ohne Baeume (nach aussen mehr) und Trampelpfade vom Camp bis zum Rand
const TRAILS := 7
var meadow_noise: FastNoiseLite


func _meadow(p: Vector3) -> bool:
	if meadow_noise == null:
		meadow_noise = FastNoiseLite.new()
		meadow_noise.seed = 49
		meadow_noise.frequency = 0.0065
	var d := _dist_c(p)
	if d < ZR[2]:
		return false
	var thr := 0.42 - 0.16 * clampf((d - ZR[2]) / (ZR[MAX_ZONE] - ZR[2]), 0.0, 1.0) - 0.07 * smoothstep(ZR[12], ZR[18], d)  # Update 160: späte Zonen mehr Lichtungen und Ausblicke
	return meadow_noise.get_noise_2d(p.x, p.z) > thr


func trail_angle(k: int, r: float) -> float:
	return k * TAU / TRAILS + 0.3 + 0.22 * sin(r / 150.0 + k * 1.7) * minf(1.0, r / 250.0)


func _on_trail(p: Vector3, w: float) -> bool:
	var r := _eucl_c(p)
	if r < ZR[0]:
		return false
	if r < LP.AUSSEN_R + 1.0 and LP.auf_strasse(p, w - 1.6):  # Update 132: Rundweg und Straßen vor den Toren
		return true
	var a := atan2(p.z - CENTER.z, p.x - CENTER.x)
	for k in TRAILS:
		if absf(wrapf(a - trail_angle(k, r), -PI, PI)) * r < w:
			return true
	return false


func in_hain(p: Vector3) -> bool:
	return absf(p.x - HAIN_POS.x) < HAIN_HALF and absf(p.z - HAIN_POS.z) < HAIN_HALF


func _blocked(p: Vector3, z: int) -> bool:
	var d := _dist_c(p)
	if d < ZR[z - 1] + 1.8 or d > ZR[z] - 1.8:
		return true
	if absf(p.x - HAIN_POS.x) < HAIN_HALF + 2.5 and absf(p.z - HAIN_POS.z) < HAIN_HALF + 2.5:
		return true
	if p.distance_to(GEHEIM_POS) < 11.0:  # v22: Lichtung fuer die geheime Huette
		return true
	if z >= 2 and p.distance_to(lichtung_pos(z)) < 9.0:  # v24: geheime Lichtung
		return true
	if p.distance_to(FAB_POS) < FAB_HALF + 3.0:
		return true
	if absf(p.z - CENTER.z) < 2.6 and absf(p.x) < 82.0:  # Pfade vom Camp zum Hain und zur Fabrik
		return true
	if z == 1 and (lplan.flaeche(p, "", 1.5) != "" or LP.schild_nah(p, 2.6)):  # Update 132: kein Baum auf Bauplätzen oder in Schildern
		return true
	for t in TEMPLES:
		if p.distance_to(t) < 12.0:
			return true
	if z >= 2:
		for tp in _truck_spots(z):
			if p.distance_to(tp) < 9.0:
				return true
	if z == MAX_ZONE and p.distance_to(mega_pos()) < 34.0:
		return true
	return false


## Mauer am Rand der freien Zonen und Laster in jeder freien Zone
func _rebuild_zone_stuff(uz: int) -> void:
	if uz == built_zone:
		return
	built_zone = uz
	if wall_holder:
		wall_holder.queue_free()
	if truck_holder:
		truck_holder.queue_free()
	wall_holder = Node3D.new()
	add_child(wall_holder)
	if uz < MAX_ZONE:
		_build_wall(ZR[uz], Color(0.2, 0.5, 0.15).lerp(ZONES[uz + 1].leaf, 0.4), wall_holder)
		var nl := maxi(8, int(TAU * float(ZR[uz]) / 140.0))  # Update 49: grosse Ringe brauchen mehr Schilder
		for k in nl:
			var a := k * TAU / nl + 0.2
			var r: float = ZR[uz] - 1.6
			var lp := _at_q(a, r)
			_label("ZONE %d: %s\nGESPERRT   [E] Weg freischlagen" % [uz + 1, ZONES[uz + 1].name.to_upper()],
				lp + Vector3(0, 7, 0), wall_holder, 90)
	truck_holder = Node3D.new()
	add_child(truck_holder)
	for z in range(2, uz + 1):
		for p in _truck_spots(z):
			_truck(p, truck_holder)
			_label("HOLZLASTER\nHolz hier abgeben", p + Vector3(0, 6, 0), truck_holder, 70)


const HECKE_BLOCK := 12  # Stücke zu 6 m


func _build_wall(r: float, color: Color, parent: Node) -> void:
	# Update 50: die Mauer folgt dem krummen Zonenrand (r = Zonen-Abstand)
	var n := int(TAU * r / 6.0)
	var pts := []
	for i in n + 1:
		pts.append(_at_q(TAU * i / n, r))
	var bm := BoxMesh.new()
	bm.size = Vector3(1, 7, 1.6)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm
	mm.instance_count = n
	var body := StaticBody3D.new()
	for i in n:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var seg := p0.distance_to(p1) + 0.5
		var dir := (p1 - p0).normalized()
		var xf := Transform3D(Basis(Vector3.UP, atan2(-dir.z, dir.x)), (p0 + p1) * 0.5 + Vector3(0, 3.5, 0))
		mm.set_instance_transform(i, Transform3D(xf.basis * Basis.from_scale(Vector3(seg, 1, 1)), xf.origin))
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(seg, 7, 1.6)
		cs.shape = shape
		cs.transform = xf
		body.add_child(cs)
	parent.add_child(body)
	# Update 88 (Adrian: "Die Hecke muss schöner sein"): sichtbar ist eine echte Dschungel-Hecke (art/hecke.py),
	# drei Varianten, Laub in der Farbe der naechsten Zone. Die Kollision bleibt die 7 m hohe Box.
	var vars: Array = []
	for v in 3:
		var hm: Mesh = glb_mesh("res://models/hecke.glb", "Hecke%d" % v)
		if hm == null:
			break
		hm = hm.duplicate()
		for si in hm.get_surface_count():
			var sm = hm.surface_get_material(si)
			if sm is StandardMaterial3D and str(sm.resource_name).begins_with("Hecke"):
				sm = sm.duplicate()
				var o: Color = sm.albedo_color
				sm.albedo_color = o.lerp(Color(color.r, color.g, color.b) * (o.v / maxf(color.v, 0.05)), 0.55)
				hm.surface_set_material(si, sm)
		vars.append(hm)
	if vars.is_empty():
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _mat(color)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)
		return
	var stuecke := {}  # [Block, Variante] -> Lagen: in Blöcken, sonst zeichnet die Karte immer den ganzen Ring (6 Millionen Dreiecke, auch hinter dem Rücken)
	for i in n:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var dir := (p1 - p0).normalized()
		var seg := p0.distance_to(p1) + 0.6
		var mid := (p0 + p1) * 0.5
		mid.y = -0.25
		stuecke.get_or_add([i / HECKE_BLOCK, i % vars.size()], []).append(Transform3D(Basis(Vector3.UP, atan2(-dir.z, dir.x)) * Basis.from_scale(Vector3(seg / 6.0, 1.0 + 0.08 * sin(i * 1.7), 1)), mid))
	if draussen:  # Update 160: wo ein Waldweg durchgeht, steht ein Tor in der Lücke (zonentor.gd)
		_hecke_luecken(stuecke, draussen.wald.tor.luecken(r))
	for b in stuecke:
		var vm := MultiMesh.new()
		vm.transform_format = MultiMesh.TRANSFORM_3D
		vm.mesh = vars[b[1]]
		vm.instance_count = stuecke[b].size()
		for k in stuecke[b].size():
			vm.set_instance_transform(k, stuecke[b][k])
		var vi := MultiMeshInstance3D.new()
		vi.multimesh = vm
		vi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mobile:
			vi.visibility_range_end = vis_r + 40.0  # am Handy so weit wie der Wald
		parent.add_child(vi)


## Hecke an den Toren öffnen: Stücke im Weg fallen weg, je Seite füllt ein passend langes den Rest bis zum Tor
const TOR_HALB := 4.6
func _hecke_luecken(stuecke: Dictionary, tore: Array) -> void:
	for p in tore:
		var links := -TOR_HALB
		var rechts := TOR_HALB
		var quer := Vector3.ZERO
		var wo: Array = []
		for b in stuecke:
			stuecke[b] = stuecke[b].filter(func(x: Transform3D):
				if _flat(x.origin).distance_to(p) > TOR_HALB + 3.2:
					return true
				wo.append([b, x])
				return false)
		for e in wo:
			var lx: Vector3 = (e[1] as Transform3D).basis.x
			if quer == Vector3.ZERO:
				quer = lx.normalized()
			var s: float = _flat(e[1].origin - p).dot(quer)
			links = minf(links, s - lx.length() * 3.0)
			rechts = maxf(rechts, s + lx.length() * 3.0)
		for sl in [[links, -TOR_HALB], [TOR_HALB, rechts]]:
			var lang: float = sl[1] - sl[0]
			if lang > 0.4 and not wo.is_empty():
				var q: Vector3 = p + quer * (sl[0] + sl[1]) * 0.5
				stuecke[wo[0][0]].append(Transform3D(Basis(Vector3.UP, atan2(-quer.z, quer.x)) * Basis.from_scale(Vector3(lang / 6.0, 1, 1)), Vector3(q.x, -0.25, q.z)))


func _build_hain() -> void:
	hain_fence = Node3D.new()
	add_child(hain_fence)
	var h := HAIN_HALF + 1.0
	for side in [[Vector3(0, 0, -h), Vector3(h * 2 - 0.4, 1.4, 0.4)], [Vector3(0, 0, h), Vector3(h * 2 - 0.4, 1.4, 0.4)],  # Update 109: Ecken nicht doppelt
			[Vector3(-h, 0, 0), Vector3(0.4, 1.4, h * 2)], [Vector3(h, 0, 0), Vector3(0.4, 1.4, h * 2)]]:
		_box(side[1], HAIN_POS + side[0] + Vector3(0, 0.7, 0), Color(0.55, 0.35, 0.2), hain_fence)
	_hide_meshes(hain_fence, [])  # nur noch Kollision
	_zaun_reihe("ZaunHain", HAIN_POS, h, hain_fence)
	_label("Wächst immer wieder nach", HAIN_POS + Vector3(h + 1, 4, 0), hain_fence, 80)


## Zaun rund um ein Quadrat (halbe Kante h) aus 2-m-Stücken in einem MultiMesh; ohne = Seite, die offen bleibt (0 vorn, 1 rechts, 2 hinten, 3 links)
func _zaun_reihe(stueck: String, mitte: Vector3, h: float, parent: Node, ohne := -1) -> void:
	var n := roundi(h)
	var xf: Array[Transform3D] = []
	for s in 4:
		if s == ohne:
			continue
		var b := Basis(Vector3.UP, -PI / 2.0 * s)
		for k in n:
			xf.append(Transform3D(b * Basis.from_scale(Vector3(h / n, 1, 1)), mitte + b * Vector3(-h + (k + 0.5) * 2.0 * h / n, 0, -h)))
	_multi(glb_mesh(WELT149, stueck), xf, parent)


func _multi(mesh: Mesh, xf: Array[Transform3D], parent: Node) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	parent.add_child(mi)


# ---------------------------------------------------------------- Wald (zehntausende Baeume, in Bloecken)

var _glb_cache := {}
var _pix_tex: Texture2D


## Update 130 Grafik-Mix (Adrian 20:50): eine gemalte Pixel-Kachel (art/mix_texturen.py), 32 Pixel = 2 m, überall gleich dicht
func pixel_tex() -> Texture2D:
	if _pix_tex == null:
		_pix_tex = load("res://textures/mix_grund.png")
	return _pix_tex


func pixelize_mat(m: BaseMaterial3D, scale: float, world := false) -> void:
	m.albedo_texture = pixel_tex()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = world
	m.uv1_scale = Vector3.ONE * scale


## Update 130: Kacheln nach Material-Namen, genaue Tabelle (erste passende Zeile gewinnt). Alle 16 Pixel pro Meter.
## Vorher bekamen Stiele Bretter mit Nägeln, Haut Stein-Körnung, das Feenkleid Laub und Rinde gar nichts.
const MIX_KEIN := ["Eye", "Pupil", "Auge", "Mouth", "Lips", "Tooth", "Shine", "Glow", "Licht", "Light", "Glas", "Glass", "Bulb", "Neon", "Laser", "Juwel", "Kristall", "Crystal", "Rune", "Flamme", "Glut", "Lava", "Ink", "Tinte", "Dot", "Punkt", "Stern", "Star"]
const DETAIL_TEX := [
	[["Haut", "Skin", "Nase", "Face", "Teig"], "haut"],
	[["Bart", "Beard", "Haar", "Hair"], "haar"],
	[["Stick", "Stiel", "Griff", "Handle", "Stirnholz", "Bowl", "Throne", "Zollstock", "Kork", "Bambus", "Bamboo"], "holz_glatt"],
	[["Rinde", "Bark", "Trunk", "Tanne"], "rinde"],
	[["Roof", "Shingle", "Schindel", "Dach"], "dach"],
	[["Thatch", "Straw", "Reed", "Stroh", "Korb"], "stroh"],
	[["Wood", "Plank", "Rack", "Crate", "Door", "Board", "Sign", "Holz", "Bench", "Tafel"], "planken"],
	[["Stone", "Stein", "Slate", "Rock", "Cobble", "Fels", "Brick", "Ziegel", "Concrete", "Klippe", "Obsidian"], "stein"],
	[["Leaf", "Laub", "Moss", "Moos", "Grass", "Gras", "Fern", "Blatt", "Bush", "Tabak"], "blatt"],
	[["Fur", "Fell", "Wool", "Wolle", "Lama", "Esel", "Ermine", "Feder", "Feather"], "fell"],
	[["Leder", "Leather", "Stiefel", "Boot", "Sole", "Glove", "Gummi", "Rubber", "Huf"], "leder"],
	[["Metal", "Metall", "Iron", "Eisen", "Steel", "Stahl", "Messing", "Brass", "Bronze", "Kupfer", "Copper", "Silber", "Silver", "Blech", "Tin", "Chain", "Gold", "Saege"], "metall"],
	[["Shirt", "Hemd", "Hose", "Jeans", "Cloth", "Tuch", "Stoff", "Weste", "Vest", "Frack", "Cape", "Schuerze", "Sack", "Canvas", "Plane", "Tarp", "Decke", "Filz", "Felt", "Strick", "Zelt", "Markise", "Schlafsack", "Band", "Plaid", "Karo", "Hat", "Hut", "Cap", "Schal"], "stoff"],
	[["Erde", "Soil", "Sand", "Lehm", "Matsch", "Schlamm", "Ash", "Asche"], "erde"],
	[["Papier", "Paper", "Card", "Buch", "Kreide"], "papier"],
]
var _mix_tex := {}


func _detail_tex(sm: StandardMaterial3D, glatt := false) -> void:
	var n := sm.resource_name
	for k in MIX_KEIN:
		if n.contains(k):
			sm.albedo_texture = null  # Augen, Leuchtendes, Glas: klar und ohne Muster
			return
	for d in DETAIL_TEX:
		for key in d[0]:
			if n.contains(key):
				var art: String = "holz_glatt" if glatt and d[1] == "planken" else d[1]  # Werkzeug-Stiele sind keine Bretter
				if not _mix_tex.has(art):
					_mix_tex[art] = load("res://textures/mix_%s.png" % art)
				sm.albedo_texture = _mix_tex[art]
				sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				sm.uv1_triplanar = true  # überall gleich große Pixel (16 je Meter), egal wie die Modell-UVs liegen
				sm.uv1_scale = Vector3.ONE * 0.5
				return


## Update 130: "gemalt": jedes Teil oben hell und warm, unten dunkler (wie im Probebild), als Vertex-Farbe.
## Seit Update 173 macht das schon modell_import.gd, hier landen nur noch Modelle ohne diesen Import.
## Das Mesh bleibt dasselbe Objekt (nur neu befüllt), damit alle, die es schon halten, den Mix auch zeigen.
const Mix := preload("res://mixfarben.gd")


func mix_mesh(me: Mesh) -> void:
	var am := me as ArrayMesh
	if am == null or am.has_meta("mix") or am.get_blend_shape_count() > 0:
		return
	am.set_meta("mix", true)
	var ab := am.get_aabb()
	var flaechen := []
	for si in am.get_surface_count():
		flaechen.append([am.surface_get_primitive_type(si), am.surface_get_arrays(si), am.surface_get_material(si), am.surface_get_name(si)])
	am.clear_surfaces()
	am.shadow_mesh = null  # das importierte Schatten-Netz ist gepackt und passt nicht mehr: gab große schwarze Löcher (nur Forward+)
	for f in flaechen:
		var arr: Array = f[1]
		arr[Mesh.ARRAY_COLOR] = Mix.farben(arr, ab)
		am.add_surface_from_arrays(f[0], arr)
		var si := am.get_surface_count() - 1
		am.surface_set_name(si, f[3])
		var sm = f[2]
		if sm is StandardMaterial3D and not sm.emission_enabled and sm.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
			sm.vertex_color_use_as_albedo = true
		am.surface_set_material(si, sm)


## Handy: Metall lebt von der Himmels-Spiegelung, die es dort nicht gibt, und wäre schwarz. Also fast matt
func metall_handy(m: Material) -> void:
	if mobile and m is StandardMaterial3D and m.metallic > METALL_HANDY + 0.01:  # der Stoff merkt sich 0.15 ungenau: ohne Abstand würde er bei jedem Durchgang dunkler
		m.metallic = METALL_HANDY
		var c: Color = m.albedo_color
		m.albedo_color = Color(c.lerp(Color(0.35, 0.5, 0.68), 0.35), c.a) if c.b > c.r else Color(c * 0.85, c.a)  # Stahl nimmt die Himmelsfarbe an, Gold bleibt warm


const METALL_HANDY := 0.15

## Holt ein einzelnes Mesh (nach Objektname) aus einer Blender-GLB-Datei
func glb_pos(path: String, node_name: String) -> Vector3:
	glb_mesh(path, node_name)
	return _glb_cache[path].get(node_name + "@pos", Vector3.ZERO)


func glb_mesh(path: String, node_name: String) -> Mesh:
	path = PLATTFORM.modell(path, node_name)
	if not _glb_cache.has(path):
		var root: Node = (load(path) as PackedScene).instantiate()
		var d := {}
		for c in root.get_children():
			if c is MeshInstance3D:
				d[String(c.name)] = c.mesh
				d[String(c.name) + "@pos"] = c.position
				for si in c.mesh.get_surface_count():
					PLATTFORM.stoff(c.mesh, si, path.get_file() + "/" + c.name)
					var sm := c.mesh.surface_get_material(si) as StandardMaterial3D
					if sm and sm.resource_name.begins_with("Water"):  # Update 52: echtes Wasser statt Farbe
						c.mesh.surface_set_material(si, water_mat(0.0, sm.resource_name == "WaterDeep"))
					elif sm and sm.resource_name != "White":
						sm.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP  # Update 130: weiche gemalte Schattenseite statt harter Comic-Stufe
						sm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED if sm.metallic < 0.5 else BaseMaterial3D.SPECULAR_SCHLICK_GGX
						metall_handy(sm)
						if not sm.emission_enabled:
							pixelize_mat(sm, 0.5)
							_detail_tex(sm, path.contains("werkzeug") or path.contains("waffen") or path.contains("aexte") or path.contains("beute"))
				if not path.contains("baeume"):  # Bäume haben ihre eigene Schattierung
					mix_mesh(c.mesh)
		root.free()
		_glb_cache[path] = d
	if node_name == "":  # nur vorab laden (menues._welt_aufraeumen)
		return null
	if path == "res://models/werkzeug.glb" and not _glb_cache[path].has(node_name):
		return glb_mesh("res://models/waffen2.glb", node_name)  # Update 85: Holzfaeller-Waffen liegen in art/waffen2.py
	return _glb_cache[path][node_name]


## Baum-Material: Pixel-Textur (Welt-Triplanar) x Vertex-Schattierung x Instanz-/Zonenfarbe
func _tree_mat(tex: String, scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP  # Schattenseite nicht pechschwarz
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.albedo_texture = load(tex)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m


## Handy: dieselbe Datei mit "#define HANDY"
static func handy_shader(s: Shader) -> Shader:
	var neu := Shader.new()
	neu.code = s.code.insert(s.code.find(";", s.code.find("shader_type")) + 1, "\n#define HANDY")
	return neu


## Kachel-Streifen (art/baum_texturen.py) in Ebenen schneiden: ein Material für alle Rinden, eins für alles Laub
func _ebenen(pfad: String) -> Texture2DArray:
	var im: Image = (load(pfad) as Texture2D).get_image()
	if im == null:  # ohne Bildschirm gibt es keine Bilddaten
		return null
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	var s := im.get_height()
	var lagen: Array[Image] = []
	for k in im.get_width() / s:
		var t := im.get_region(Rect2i(k * s, 0, s, s))
		t.generate_mipmaps()
		lagen.append(t)
	var arr := Texture2DArray.new()
	arr.create_from_images(lagen)
	return arr


func _build_trees() -> void:
	var t_start := Time.get_ticks_msec()
	for z in BAUM.size():
		for k in [0, 2]:
			baum_mesh[BAUM[z][k]] = glb_mesh("res://models/baeume.glb", BAUM[z][k])  # Blender: art/baeume.py
	leaf_shader = ShaderMaterial.new()
	leaf_shader.shader = load("res://shaders/laub.gdshader")
	leaf_shader.set_shader_parameter("laube", _ebenen("res://textures/laube.png"))
	bark_shader = ShaderMaterial.new()  # Rinde je Holzart, Jahresringe, Kerben (shaders/rinde.gdshader)
	bark_shader.shader = load("res://shaders/rinde.gdshader")
	bark_shader.set_shader_parameter("rinden", _ebenen("res://textures/rinden.png"))
	if mobile:  # Runde 202: gleiche Bilder mit weniger Rechnen je Bildpunkt
		for m: ShaderMaterial in [leaf_shader, bark_shader]:
			m.shader = handy_shader(m.shader)
	if not OS.has_feature("template") or not _baumliste_lesen():  # beim Entwickeln immer frisch rechnen
		_baeume_rechnen()
		hp_alt = _hp_tabelle()
	print("Bäume: ", t_pos.size(), "  ms: ", Time.get_ticks_msec() - t_start)


## Die 235 000 Baumplätze sind bei jedem gleich. Das Ausrechnen dauert Sekunden (am Handy noch viel länger),
## deshalb liegt die fertige Liste im Spiel: werkzeug release.sh schreibt sie bei jedem Update neu (--baumliste).
const BAUMLISTE := "res://baeume.bin"

func _baumliste_schreiben() -> void:
	var f := FileAccess.open_compressed(BAUMLISTE, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var([VERSION, t_pos, t_zone, t_size, t_rot, chunk_trees, trees_base, _orte_werte()])
	print("BAUMLISTE geschrieben ", t_pos.size())


## Der Inhalt der Datei, leer = keine oder von einer anderen Version (7 Teile: noch ohne die Plätze)
func _baumdatei() -> Array:
	var f := FileAccess.open_compressed(BAUMLISTE, FileAccess.READ, FileAccess.COMPRESSION_ZSTD) if FileAccess.file_exists(BAUMLISTE) else null
	var d: Variant = f.get_var() if f else null
	return d if d is Array and d.size() in [7, 8] and d[0] == VERSION else []


## Runde 203: auch die Plätze im Wald (Entdeckungen, Ausgucke, Opas Spuren, Ecken) sind bei jedem gleich, das Suchen war ein Achtel vom Start.
## Wer sie braucht, rechnet sie aus, solange seine Liste leer ist. Also reicht es, die Listen vorher zu füllen.
func _orte_listen() -> Array:
	var s: Node = draussen.spaet
	return [[s, "_orte"], [s, "_wald"], [s, "_felder"], [s.opa, "orte"], [s.nest, "orte"], [s.dinge[6], "_orte"], [draussen.wald.ausguck, "_orte"], [draussen.ecken, "_plaetze"],
		[draussen.ecken, "_felder"], [draussen.verborgen, "_plaetze"], [draussen.verborgen, "_felder"], [funktionen.affendorf, "_krumm"], [campschmuck, "stellen"], [draussen.blick, "_orte"]]


func _orte_werte() -> Array:
	return _orte_listen().map(func(l): return l[0].get(l[1]))


func _orte_setzen(werte: Array) -> void:
	var listen := _orte_listen()
	if werte.size() == listen.size():
		for i in listen.size():
			listen[i][0].set(listen[i][1], werte[i])


func _baumliste_lesen() -> bool:
	var d := baumdatei if not baumdatei.is_empty() else _baumdatei()
	baumdatei = []
	if d.is_empty():
		return false
	t_pos = d[1]
	t_zone = d[2]
	t_size = d[3]
	t_rot = d[4]
	chunk_trees = d[5]
	trees_base = d[6]
	t_state.resize(t_pos.size())
	t_hp.resize(t_pos.size())
	var hp := _hp_tabelle()
	hp_alt = hp
	for i in t_pos.size():
		t_hp[i] = hp[t_zone[i] * 3 + t_size[i]]
	return true


## Wie tree_max_hp, einmal je Zone und Größe
func _hp_tabelle() -> PackedFloat32Array:
	var hp := PackedFloat32Array()
	for z in MAX_ZONE + INSELN.size():
		for s in 3:
			hp.append(baum_hp(unlocked_zone if z == 0 or z > MAX_ZONE else z) * SIZE_HP[s])
	return hp


func _baeume_rechnen() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7777
	var gaps := FastNoiseLite.new()
	gaps.seed = 4
	gaps.frequency = 0.035
	for z in range(1, MAX_ZONE + 1):
		var r_big := _base_r(z) * SIZE_R[2]
		var g := maxf(2.3, r_big * 2.0 + 1.2)  # Abstand: richtig dicht
		var jit := maxf(0.0, (g - r_big * 2.0 - 0.5) * 0.5)
		var rr: float = ZR[z - 1] + g * 0.5
		while rr < ZR[z]:
			var n := int(TAU * rr / g)
			var a0 := rng.randf() * TAU
			for k in n:
				var a := a0 + TAU * k / n
				var p := _at_q(a, rr)  # Update 50: krumme Zonen
				p += Vector3(rng.randf_range(-jit, jit), 0, rng.randf_range(-jit, jit))
				var roll := rng.randf()
				if roll < 0.06 or gaps.get_noise_2d(p.x, p.z) > 0.5 or _meadow(p) or _on_trail(p, 2.4) or _blocked(p, z):
					continue
				var s := 0 if roll < 0.58 else (1 if roll < 0.88 else 2)
				var rot := rng.randf() * TAU
				if draussen and draussen.frei_halten(p):  # Update 122: Außenposten, Wegweiser, Karawanen-Platz (nach dem Zufall: übrige Bäume bleiben gleich)
					continue
				_add_tree(p, z, s, rot)
			rr += g
	var hp := HAIN_POS - Vector3(HAIN_HALF - 1.5, 0, HAIN_HALF - 1.5)
	var x := 0.0
	while x <= (HAIN_HALF - 1.5) * 2.0:
		var zz := 0.0
		while zz <= (HAIN_HALF - 1.5) * 2.0:
			_add_tree(hp + Vector3(x + rng.randf_range(-0.4, 0.4), 0, zz + rng.randf_range(-0.4, 0.4)), 0, rng.randi() % 2, rng.randf() * TAU)
			zz += 2.6
		x += 2.6
	trees_base = t_pos.size()
	preload("res://wegfrei.gd").raeumen(self)
	_insel_trees(rng)


func _add_tree(p: Vector3, z: int, s: int, rot: float) -> void:
	var i := t_pos.size()
	t_pos.append(Vector2(p.x, p.z))
	t_zone.append(z)
	t_size.append(s)
	t_rot.append(rot)
	t_state.append(0)
	var key := Vector2i(floori(p.x / CHUNK), floori(p.z / CHUNK))
	if not chunk_trees.has(key):
		chunk_trees[key] = PackedInt32Array()
	chunk_trees[key].append(i)
	t_hp.append(tree_max_hp(i))


func _base_r(z: int) -> float:
	return 0.34 + 0.055 * maxi(z, 1)


func tree_r(i: int) -> float:
	return _base_r(_vis_z(i)) * SIZE_R[t_size[i]] * float(gross_f.get(i, 1.0))


func _vis_z(i: int) -> int:  # Update 43: Insel-Baeume: Pilze klein, Steinholz mittel, Tannen unter dem Berggipfel
	return [7, 12, 9][t_zone[i] - MAX_ZONE - 1] if t_zone[i] > MAX_ZONE else t_zone[i]


func tree_h(i: int) -> float:
	var z := maxi(_vis_z(i), 1)
	var h := (6.5 + 0.9 * z) * (0.8 + 0.25 * t_size[i]) * float(gross_f.get(i, 1.0))
	var ek := _edge_kind(i)
	if ek > 0:
		return h * (0.8 if ek == 1 else 0.95)
	if t_zone[i] == 1 and _dist_c(tree_pos(i)) < ZR[0] + EDGE_BAND:  # Bambus am Rand verschieden hoch
		h *= 0.7 + 0.3 * float((i * 7919) % 1000) / 1000.0
	return h * (1.35 if z == 1 or t_zone[i] == 0 else 1.0)  # Bambus ist lang und duenn


## Grafik: am Camp-Rand ist die Bambus-Lichtung gemischt (kein Bambus-Zaun): 0 Bambus, 1 Laubbaum, 2 Nadelbaum. Nur Optik.
const EDGE_BAND := 16.0
func _edge_kind(i: int) -> int:
	if t_zone[i] != 1:
		return 0
	var hs := (i * 104729 + 7) % 100
	if hs >= 45 or _dist_c(tree_pos(i)) > ZR[0] + EDGE_BAND:
		return 0
	return 1 if hs < 30 else 2


func tree_zone(i: int) -> int:
	return unlocked_zone if t_zone[i] == 0 or t_zone[i] > MAX_ZONE else t_zone[i]


func tree_max_hp(i: int) -> float:
	return baum_hp(tree_zone(i)) * SIZE_HP[t_size[i]]


func tree_value(i: int) -> float:
	return zone_value(tree_zone(i)) * (0.6 if t_zone[i] == 0 else (INSEL_MULT if t_zone[i] > MAX_ZONE else 1.0)) * mastery_mult(t_zone[i])


func tree_pos(i: int) -> Vector3:
	return Vector3(t_pos[i].x, 0, t_pos[i].y)


const HOLZ_DIE := ["Kiefer", "Mangrove", "Ufermangrove", "Schneetanne"]
func tree_name(i: int) -> String:
	if t_zone[i] == 0:
		return "Hain-Bambus"
	var holz: String = ZONES[t_zone[i]].wood
	if t_size[i] == 1:
		return holz
	var e := "e " if holz in HOLZ_DIE else ("es " if holz.ends_with("holz") or holz in ["Teak", "Mahagoni"] else "er ")  # die Kiefer, das Teak, der Bambus
	return ("Jung" if t_size[i] == 0 else "Dick") + e + holz


## Fuer den Spieler: was steht da vor mir?
func tree_info(i: int) -> Dictionary:
	if i < 0 or i >= t_pos.size():
		return {}
	var locked := _tz_locked(i)
	return {"name": tree_name(i), "pos": tree_pos(i), "r": tree_r(i), "h": tree_h(i), "hp": t_hp[i],
		"max": tree_max_hp(i), "alive": t_state[i] == 0, "locked": locked,
		"msg": ("Erst den Ewigen Hain freischalten." if t_zone[i] == 0 else ("Erst müsst ihr am Mega-Baum fertig sein." if t_zone[i] > MAX_ZONE else "Diese Zone ist noch gesperrt.")) if locked else "",
		"hard": "" if hard_mult(tree_zone(i)) >= 1.0 else "Hartholz! Du brauchst mindestens: " + TOOL_TIERS[zone_req_tier(tree_zone(i))].name,
		"color": ZONES[maxi(t_zone[i], 1)].bark}


func _chunk_of(i: int) -> Vector2i:
	return Vector2i(floori(t_pos[i].x / CHUNK), floori(t_pos[i].y / CHUNK))


func _tree_colors(i: int) -> Array:
	var zd: Dictionary = ZONES[maxi(t_zone[i], 1)]
	var hsh := float((i * 7919) % 1000) / 1000.0
	var leaf: Color = Color(1.0, 0.82, 0.3) if t_zone[i] == 0 else zd.leaf
	leaf = leaf.lightened(hsh * 0.16).darkened((1.0 - hsh) * 0.12)
	leaf.h = fmod(leaf.h + (hsh - 0.5) * 0.06 + 1.0, 1.0)
	if t_zone[i] == 24:  # Kristall-Hain (Update 127, war Regenbogen-Wald): jede Krone eine andere Farbe
		leaf = Color.from_hsv(hsh, 0.55, 0.95)
	var bark: Color = zd.bark.darkened(hsh * 0.2)
	var ek := _edge_kind(i)
	if ek > 0:
		bark = (Color(0.47, 0.33, 0.2) if ek == 1 else Color(0.4, 0.26, 0.16)).darkened(hsh * 0.2)
		leaf = (Color(0.32, 0.62, 0.22) if ek == 1 else Color(0.2, 0.47, 0.27)).lightened(hsh * 0.12)
	return [bark, leaf]


## Überarbeitung Zonen: jede Zone hat ihre eigene Baum-Form. Je Zone: [Stamm, Rinden-Ebene, Krone, Laub-Ebene, Moos, Leuchten, Blüten, Blüten-Farbton]
## Ebenen = Reihenfolge RINDEN / LAUBE in art/baum_texturen.py
const BAUM := [
	["StammBambus", 1, "KroneBambus", 2, 0.0, 0.0, 0.0, 0.0],     # 0 Ewiger Hain
	["StammBambus", 1, "KroneBambus", 2, 0.0, 0.0, 0.0, 0.0],     # 1 Bambus
	["StammWurzel", 2, "KroneTanne", 1, 0.0, 0.0, 0.0, 0.0],      # 2 Kiefer
	["StammPalme", 3, "KroneFarn", 2, 0.55, 0.0, 0.0, 0.0],       # 3 Baumfarn
	["StammBrett", 4, "KroneRund", 0, 0.0, 0.0, 0.0, 0.0],        # 4 Gummibaum: Brettwurzeln, fleckige Haut
	["StammPalme", 3, "KroneBanane", 2, 0.0, 0.0, 0.0, 0.0],      # 5 Banane
	["StammWurzel", 0, "KroneRund", 0, 0.0, 0.0, 0.0, 0.0],       # 6 Teak
	["StammBrett", 5, "KroneMoos", 4, 0.9, 0.0, 0.0, 0.0],        # 7 Nebelholz: hängendes Moos
	["StammKnorrig", 0, "KroneRund", 3, 0.3, 0.0, 1.0, 0.93],     # 8 Orchideenholz
	["StammBrett", 0, "KroneBreit", 0, 0.0, 0.0, 0.0, 0.0],       # 9 Mahagoni: Schirmkrone
	["StammStelz", 5, "KroneLiane", 0, 0.7, 0.0, 0.0, 0.0],       # 10 Mangrove: Stelzwurzeln
	["StammKnorrig", 5, "KroneLiane", 0, 0.9, 0.0, 0.0, 0.0],     # 11 Lianen
	["StammKahl", 0, "KroneSaeule", 0, 0.0, 0.0, 0.0, 0.0],       # 12 Ebenholz: schlanke Säulen
	["StammBambus", 1, "KroneBambus", 2, 0.35, 0.0, 0.0, 0.0],    # 13 Schluchtbambus
	["StammWurzel", 8, "KroneRund", 0, 0.0, 0.0, 0.0, 0.0],       # 14 Ahorn
	["StammStelz", 4, "KroneBreit", 0, 0.4, 0.0, 0.0, 0.0],       # 15 Ufermangrove
	["StammKahl", 6, "KroneKahl", 0, 0.0, 0.5, 0.0, 0.0],         # 16 Glutholz
	["StammKahl", 9, "KroneKahl", 5, 0.0, 0.0, 0.0, 0.0],         # 17 Aschholz
	["StammKristall", 7, "KroneKristall", 6, 0.0, 0.5, 0.0, 0.0], # 18 Kristallholz
	["StammPilz", 12, "KronePilz", 5, 0.0, 1.0, 0.0, 0.0],        # 19 Mondholz: Riesenpilze
	["StammWurzel", 8, "KroneWolke", 5, 0.85, 0.0, 0.0, 0.0],     # 20 Wolkenholz
	["StammKnorrig", 0, "KroneBreit", 3, 0.0, 0.0, 1.0, 0.97],    # 21 Kirsche
	["StammWurzel", 10, "KroneBreit", 0, 0.0, 0.0, 0.0, 0.0],     # 22 Goldholz
	["StammWurzel", 11, "KroneStern", 7, 0.0, 1.0, 0.0, 0.0],     # 23 Sternholz
	["StammKristall", 7, "KroneKristall", 6, 0.0, 0.35, 0.0, 0.0], # 24 Prismenholz
	["StammKnorrig", 5, "KroneMoos", 0, 0.35, 0.0, 0.0, 0.0],     # 25 Uraltholz
	["StammPilz", 12, "KronePilz", 5, 0.0, 0.25, 0.0, 0.0],       # 26 Insel: Riesenpilz
	["StammWurzel", 4, "KroneRund", 5, 0.0, 0.0, 0.0, 0.0],       # 27 Insel: Steinholz
	["StammWurzel", 2, "KroneTanne", 1, 0.0, -1.0, 0.0, 0.0],     # 28 Insel: Schneetanne, Leuchten -1 = Schnee auf den Zweigen
]
const RAND_BAUM := [[], ["StammWurzel", 0, "KroneRund", 0, 0.0, 0.0, 0.0, 0.0], ["StammWurzel", 2, "KroneTanne", 1, 0.0, 0.0, 0.0, 0.0]]
## Kronen-Maß: [Breite mal cr, Höhe (> 0 mal cr, < 0 mal Baumhöhe), Lage als Anteil der Baumhöhe]
const KRONE := {"KroneBambus": [0.95, 1.0, 0.97], "KroneFarn": [1.25, 1.1, 1.0], "KroneBanane": [1.2, 1.15, 0.99], "KroneRund": [1.05, 0.9, 1.0],
	"KroneBreit": [1.3, 1.0, 1.0], "KroneMoos": [1.1, 0.95, 1.0], "KroneLiane": [1.25, 0.95, 1.0], "KroneWolke": [1.12, 0.9, 1.0],
	"KroneSaeule": [0.85, -0.3, 0.84], "KroneTanne": [0.95, -0.78, 0.7], "KroneStern": [0.95, -0.78, 0.7], "KroneKahl": [1.05, 1.0, 1.0],
	"KroneKristall": [1.0, 1.15, 0.99], "KronePilz": [1.25, 1.2, 0.98]}
var bark_shader: ShaderMaterial


func _baum(i: int) -> Array:
	var ek := _edge_kind(i)
	return RAND_BAUM[ek] if ek > 0 else BAUM[t_zone[i]]


## Die sichtbaren Teile eines Baums: [[Form, Lage, Farbe, Zusatz-Werte für den Shader] Stamm, (gleich) Krone]. Stumpf und Lücke haben keine Krone.
func tree_teile(i: int) -> Array:
	var b := _baum(i)
	var r := tree_r(i)
	var h := tree_h(i)
	var p := tree_pos(i)
	var rot := Basis(Vector3.UP, t_rot[i])
	var cols := _tree_colors(i)
	if t_state[i] > 1:
		return []
	if t_state[i] == 1:
		var sh := minf(0.9, h * 0.12)
		var rz: Array = draussen.neu.teile.ringe.zeichen(i) if draussen else []  # Update 168: was der Baum erlebt hat
		if rz.is_empty():
			rz = [0.0, 0.0]
		return [[b[0], Transform3D(rot * Basis.from_scale(Vector3(r, sh, r)), p + Vector3(0, sh / 2.0, 0)), cols[0], Color(b[1] / 16.0, 1.0, rz[0] / 16.0, rz[1] / 16.0)]]
	var cr := r * 3.2 + 1.2
	var k: Array = KRONE[b[2]]
	var hoch: float = cr * k[1] if k[1] > 0.0 else -h * k[1]
	var dmg := clampf(1.0 - t_hp[i] / maxf(1.0, tree_max_hp(i)), 0.0, 1.0)
	return [[b[0], Transform3D(rot * Basis.from_scale(Vector3(r, h, r)), p + Vector3(0, h / 2.0, 0)), cols[0], Color(b[1] / 16.0, hg.kerbe(i), dmg, b[4])],
		[b[2], Transform3D(rot * Basis.from_scale(Vector3(cr * k[0], hoch, cr * k[0])), p + Vector3(0, h * k[2], 0)), cols[1], Color(b[3] / 8.0, b[5], b[6], b[7])]]


func _tree_xf(i: int, ck: Dictionary) -> void:
	var teile := tree_teile(i)
	var b := _baum(i)
	for k in 2:
		var mm: MultiMesh = ck.mm[b[k * 2]]
		var j: int = ck.platz[i][k]
		if k >= teile.size():
			mm.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), tree_pos(i)))
			continue
		mm.set_instance_transform(j, teile[k][1])
		mm.set_instance_color(j, teile[k][2])
		mm.set_instance_custom_data(j, teile[k][3])

func _build_chunk(key: Vector2i, ganz := true) -> void:
	var ids: PackedInt32Array = chunk_trees[key]
	var n := {}  # Form -> Anzahl: nur die Formen, die hier wirklich stehen
	var platz := {}
	for i in ids:
		var b := _baum(i)
		platz[i] = [n.get(b[0], 0), n.get(b[2], 0)]
		n[b[0]] = platz[i][0] + 1
		n[b[2]] = platz[i][1] + 1
	var ck := {"mm": {}, "platz": platz, "inst": []}
	for form in n:
		var mmi := _baum_mmi(form, n[form])
		mmi.visibility_range_end = vis_r
		mmi.visibility_range_end_margin = 15.0
		add_child(mmi)
		ck.mm[form] = mmi.multimesh
		ck.inst.append(mmi)
	chunk_vis[key] = ck
	if mobile and not ganz:  # Runde 201: ein Block auf einmal hielt ein Handy 15 ms an, _block_bauen stellt die Bäume nach und nach hinein
		wald_rest = [key, ck, ids, 0]
		return
	for i in ids:
		_tree_xf(i, ck)


func _baum_mmi(form: String, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = baum_mesh[form]
	mm.instance_count = n
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = bark_shader if form.begins_with("Stamm") else leaf_shader
	return mmi

func _set_tree_visual(i: int) -> void:
	var key := _chunk_of(i)
	if chunk_vis.has(key):
		_tree_xf(i, chunk_vis[key])

## Baum federt, wenn man draufhaut (hackgefuehl.gd)
func wobble_tree(i: int) -> void:
	hg.federn(i)


## Baut die Bloecke in Sichtweite nach und nach (damit der Start schnell geht)
func _stream_chunks(delta: float) -> void:
	chunk_acc -= delta
	if chunk_acc > 0.0:
		_block_bauen()
		if mobile:
			tempo.baeume(Vector3.ZERO, false)
		return
	chunk_acc = 0.15
	var cam := get_viewport().get_camera_3d()
	var cp: Vector3 = cam.global_position if cam else (local_player.global_position if local_player else SPAWN)
	if mobile:
		tempo.baeume(cp, true)
	var c := Vector2i(floori(cp.x / CHUNK), floori(cp.z / CHUNK))
	var rad := int(ceil((vis_r + 20.0) / CHUNK))
	var todo := []
	for dx in range(-rad, rad + 1):
		for dz in range(-rad, rad + 1):
			var k := c + Vector2i(dx, dz)
			if chunk_trees.has(k) and not chunk_vis.has(k):
				var d := Vector2((k.x + 0.5) * CHUNK - cp.x, (k.y + 0.5) * CHUNK - cp.z).length()
				if d < vis_r + CHUNK:
					todo.append([d, k])
	todo.sort_custom(func(a, b): return a[0] < b[0])
	block_todo = todo
	pflanz_todo = []
	_drop_far_chunks(cp)
	# Update 49: Pflanzen in der Naehe bauen, weit entfernte Bloecke wieder wegwerfen (riesige Karte)
	if unterholz == null or not plants_root.visible:  # Runde 201: auf der einfachsten Stufe unsichtbar, vorher wurden sie trotzdem gebaut
		return
	var prad := int(ceil(PLANT_R / CHUNK))
	var ptodo := []
	for dx in range(-prad, prad + 1):
		for dz in range(-prad, prad + 1):
			var k := c + Vector2i(dx, dz)
			if plant_vis.has(k):
				continue
			var d := Vector2((k.x + 0.5) * CHUNK - cp.x, (k.y + 0.5) * CHUNK - cp.z).length()
			if d < PLANT_R and _dist_c(Vector3((k.x + 0.5) * CHUNK, 0, (k.y + 0.5) * CHUNK)) < ZR[MAX_ZONE] + CHUNK:
				ptodo.append([d, k])
	ptodo.sort_custom(func(a, b): return a[0] < b[0])
	pflanz_todo = ptodo


var block_todo := []
var wald_rest := []  # Handy: [Block, chunk_vis-Eintrag, Bäume, so viele stehen schon]
var pflanz_todo := []

## Pro Bild nur etwa 3 Millisekunden Wald bauen: vorher kamen bis zu 7 auf einmal, das ruckelte beim Laufen
func _block_bauen() -> void:
	var ende := Time.get_ticks_usec() + 3000
	while Time.get_ticks_usec() < ende and not pflanz_baut:
		if not wald_rest.is_empty():
			if chunk_vis.get(wald_rest[0]) != wald_rest[1] or wald_rest[3] >= wald_rest[2].size():  # inzwischen weggeräumt, oder fertig
				wald_rest = []
				continue
			_tree_xf(wald_rest[2][wald_rest[3]], wald_rest[1])
			wald_rest[3] += 1
		elif not block_todo.is_empty():
			var k: Vector2i = block_todo.pop_front()[1]
			if not chunk_vis.has(k):
				_build_chunk(k, false)
		elif not pflanz_todo.is_empty():
			if not unterholz.bereit(pflanz_todo[0][1]):  # erst die Landmarken ringsum suchen, im nächsten Bild weiter
				return
			var k: Vector2i = pflanz_todo.pop_front()[1]
			if not plant_vis.has(k):
				_plant_langsam(k)
				return
		else:
			return


const PLANT_R := 130.0
const HANDYFORMEN := preload("res://handyformen.gd")
var formen_handy := HANDYFORMEN.new()


func _drop_far_chunks(cp: Vector3) -> void:
	var far := []
	for k in chunk_vis:
		if Vector2((k.x + 0.5) * CHUNK - cp.x, (k.y + 0.5) * CHUNK - cp.z).length() > vis_r + CHUNK * 3.0:
			far.append(k)
	for k in far:
		for mmi in chunk_vis[k].inst:
			mmi.queue_free()
		chunk_vis.erase(k)
	far.clear()
	for k in plant_vis:
		if Vector2((k.x + 0.5) * CHUNK - cp.x, (k.y + 0.5) * CHUNK - cp.z).length() > PLANT_R + CHUNK * 2.0:
			far.append(k)
	for k in far:
		for mmi in plant_vis[k]:
			mmi.queue_free()
		plant_vis.erase(k)


func build_all_near(p: Vector3) -> void:
	var c := Vector2i(floori(p.x / CHUNK), floori(p.z / CHUNK))
	var rad := int(ceil((vis_r + 20.0) / CHUNK))
	for dx in range(-rad, rad + 1):
		for dz in range(-rad, rad + 1):
			var k := c + Vector2i(dx, dz)
			if chunk_trees.has(k) and not chunk_vis.has(k):
				_build_chunk(k)


## Nur Baeume in der Naehe des eigenen Spielers bekommen eine Kollision
func _update_bodies(delta: float) -> void:
	body_acc -= delta
	if body_acc > 0.0 or local_player == null or not is_instance_valid(local_player):
		return
	body_acc = 0.2
	var pp := local_player.global_position
	var p2 := Vector2(pp.x, pp.z)
	var c := Vector2i(floori(pp.x / CHUNK), floori(pp.z / CHUNK))
	var want := {}
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for i in chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if t_state[i] == 0 and t_pos[i].distance_to(p2) < BODY_R:
					want[i] = true
	for i in tree_bodies.keys():
		if not want.has(i):
			tree_bodies[i].queue_free()
			tree_bodies.erase(i)
	for i in want:
		if not tree_bodies.has(i):
			tree_bodies[i] = _tree_body(i)


func _tree_body(i: int) -> StaticBody3D:
	var r := tree_r(i)
	var h := tree_h(i)
	var key := "%.2f,%.1f" % [r, h]
	if not tree_shapes.has(key):
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = h
		tree_shapes[key] = sh
	var body := StaticBody3D.new()
	body.position = tree_pos(i)
	body.set_meta("tree_index", i)
	var cs := CollisionShape3D.new()
	cs.shape = tree_shapes[key]
	cs.position.y = h / 2.0
	body.add_child(cs)
	add_child(body)
	return body


func _remove_body(i: int) -> void:
	if tree_bodies.has(i):
		tree_bodies[i].queue_free()
		tree_bodies.erase(i)


# ---------------------------------------------------------------- Gold-, Boss- und Mega-Baum

func _special_size(type: String) -> Vector2:
	match type:
		"gold":
			return Vector2(1.0, 13.0)
		"boss":
			return Vector2(3.2, 22.0)
		"juwel":
			return Vector2(1.1, 11.0)
		"ent":
			return Vector2(2.4, 17.0)
		"waechter":
			return Vector2(3.6, 26.0)
		"nebel":
			return Vector2(1.4, 14.0)
		"nebelriese":
			return Vector2(3.4, 28.0)
		"knoten":
			return Vector2(0.7, 3.2)
	return Vector2(16.0, 170.0)  # Update 185: der Mega-Baum (mega_masse.gd)


func _make_special(id: int, type: String, boss: int, pos: Vector3, mx: float, hp: float) -> void:
	var sz := _special_size(type)
	var r := sz.x
	var h := sz.y
	var bark := Color(0.5, 0.3, 0.5)
	var leaf := Color(0.65, 0.35, 0.95)
	var name := "MEGA-BAUM"
	if type == "gold":
		bark = Color(0.95, 0.72, 0.2)
		leaf = Color(1.0, 0.85, 0.3)
		name = "GOLDBAUM"
	elif type == "boss":
		bark = BOSSES[boss].bark
		leaf = BOSSES[boss].leaf
		name = BOSSES[boss].name.to_upper()
	elif type == "juwel":
		bark = Color(0.25, 0.7, 0.95)
		leaf = Color(0.6, 0.95, 1.0)
		name = "JUWELENBAUM  (rennt weg!)"
	elif type == "ent":
		bark = Color(0.4, 0.28, 0.17)
		leaf = Color(0.35, 0.6, 0.22)
		name = "WALD-ENT  (stampft!)"
	elif type == "waechter":  # Update 72
		bark = Color(0.42, 0.45, 0.5)
		leaf = Color(0.3, 0.55, 0.45)
		name = waechter.trick.titel(zone_at(pos))  # Update 199: zehn Arten
	elif type == "nebel":
		bark = Color(0.55, 0.6, 0.95)
		leaf = Color(0.5, 0.8, 1.0)
		name = "NEBELHOLZ"
	elif type == "knoten":  # Update 117: Wurzel-Knoten halten den Schild des Wächters
		bark = Color(0.35, 0.55, 0.3)
		leaf = Color(0.5, 1.0, 0.6)
		name = "WURZEL-KNOTEN" if boss == 0 else "KNOSPE"  # Update 199: Knospen vom Blütenschelm
	elif type == "nebelriese":  # Update 116
		bark = Color(0.38, 0.42, 0.78)
		leaf = Color(0.45, 0.72, 1.0)
		name = "NEBEL-RIESE  (wehrt sich!)"
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var face_dir := Vector3(CENTER.x, 0, CENTER.z)
	if face_dir.distance_to(pos) > 1.0:
		n.look_at(face_dir, Vector3.UP)  # Gesicht schaut Richtung Camp
	var pivot := Node3D.new()
	n.add_child(pivot)
	var ent_parts := {}
	if type == "ent":  # Update 40: Wald-Ent aus art/ent.py, Teile mit Gelenk zum Laufen
		ent_parts = _ent_parts(pivot)
	elif type == "waechter":
		waechter.trick.kleid(pivot, zone_at(pos))
	elif type == "knoten":
		_part(pivot, glb_mesh(waechter.trick.GLB, "T_Knospe" if boss == 1 else "T_Knoten"), zonen.blick_stoff, Vector3.ZERO)
	else:
		# v17: echte Modelle aus art/spezial.py mit eigener Rinden-Textur je Art
		var key: String = {"gold": "Gold", "boss": "Boss", "juwel": "Juwel", "nebel": "Juwel", "nebelriese": "Boss"}.get(type, "Mega")
		var tex: String = {"gold": "res://textures/rinde_gold.png", "juwel": "res://textures/kristall.png", "nebel": "res://textures/kristall.png", "nebelriese": "res://textures/kristall.png"}.get(type, "res://textures/rinde_boss.png")
		var tm := _tree_mat(tex, 0.45)
		tm.albedo_color = bark
		if type == "gold" or type == "juwel":
			tm.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
			tm.metallic = 0.55 if type == "gold" else 0.2
			tm.roughness = 0.35 if type == "gold" else 0.15
			tm.emission_enabled = true
			tm.emission = bark * 0.25
		var trunk := MeshInstance3D.new()
		trunk.mesh = glb_mesh("res://models/spezial.glb", key + "Stamm")
		trunk.material_override = tm
		pivot.add_child(trunk)
		var lm := _tree_mat("res://textures/laub.png", 0.3)
		lm.albedo_color = leaf
		if type != "boss":
			lm.emission_enabled = true
			lm.emission = leaf * 0.18
		var crown := MeshInstance3D.new()
		crown.mesh = glb_mesh("res://models/spezial.glb", key + "Krone")
		crown.material_override = lm
		pivot.add_child(crown)
		var gm := StandardMaterial3D.new()  # Glanz-Teile leuchten in ihrer eigenen Farbe
		gm.vertex_color_use_as_albedo = true
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var glanz := MeshInstance3D.new()
		glanz.mesh = glb_mesh("res://models/spezial.glb", key + "Glanz")
		glanz.material_override = gm
		glanz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(glanz)
		var schmuck: String = {"boss": "Boss%d" % clampi(boss, 0, 4), "nebelriese": "Nebelriese"}.get(type, "")
		if schmuck != "":  # jeder Boss hat sein eigenes Gesicht
			_part(pivot, glb_mesh(WELT149, schmuck), null, Vector3.ZERO)
		if type != "boss":
			var gl := OmniLight3D.new()
			gl.light_color = {"gold": Color(1, 0.8, 0.3), "juwel": Color(0.4, 0.85, 1.0), "nebel": Color(0.5, 0.7, 1.0), "nebelriese": Color(0.45, 0.65, 1.0), "waechter": Color(0.4, 1.0, 0.8)}.get(type, Color(0.7, 0.4, 1.0))
			gl.light_energy = 2.0
			gl.omni_range = minf(h * 0.6, 60.0)
			gl.position = Vector3(0, h * 0.9, 0)
			pivot.add_child(gl)
	var face := Node3D.new()
	face.position = Vector3(0, minf(h * 0.4, 9.0), -r * 0.92)
	pivot.add_child(face)
	var body_r := r
	if type == "mega":  # Update 185: das Gesicht sitzt über dem Tor
		face.position = Vector3(0, 19.0, -12.4)
		r = 7.0
	if type != "gold" and type != "ent" and type != "knoten":
		for sd in [-1, 1]:
			_mesh(_sphere(r * 0.3), Vector3(r * 0.32 * sd, 0, 0), Color.WHITE, face)
			_mesh(_sphere(r * 0.14), Vector3(r * 0.32 * sd, -r * 0.03, -r * 0.24), Color.BLACK, face)
			var brow := _mesh(BoxMesh.new(), Vector3(r * 0.32 * sd, r * 0.36, -r * 0.1), bark.darkened(0.5), face)
			brow.scale = Vector3(r * 0.4, r * 0.08, r * 0.08)
			brow.rotation.z = 0.3 * sd
		var mouth := _mesh(_sphere(r * 0.22, 0.5), Vector3(0, -r * 0.45, -r * 0.05), Color(0.35, 0.1, 0.08), face)
		mouth.scale = Vector3(1.4, 0.6, 1)
		mouth.name = "mouth"
		if type == "mega":  # w_7: er blinzelt und schaut einem nach
			var leben_g: Node = preload("res://megagesicht.gd").new()
			leben_g.main = self
			leben_g.r = r
			face.add_child(leben_g)
	r = body_r
	var body := StaticBody3D.new()
	body.set_meta("special_id", id)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	cs.position.y = h / 2.0
	body.add_child(cs)
	n.add_child(body)
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = false  # Update 73: Markierungen dezenter (Adrian: "weniger penetrant")
	lbl.font_size = 48 if type == "gold" else 64
	lbl.outline_size = 14
	lbl.modulate = Color(1, 0.9, 0.3) if type != "boss" else Color(1, 0.55, 0.4)
	lbl.position = Vector3(0, h + (1.4 if type == "knoten" else r * 3.0 + 6.0), 0)
	lbl.visibility_range_end = 80.0
	lbl.modulate.a = 0.85
	n.add_child(lbl)
	if type == "mega":  # Update 185: 170 m hoch, den findet man auch ohne Lichtstrahl
		preload("res://mega_bau.gd").kleid(self, pivot)
		lbl.position = Vector3(0, 30.0, -18.0)
	else:  # Lichtstrahl, damit man ihn von weitem findet
		var beam := MeshInstance3D.new()
		beam.mesh = _cyl(0.6, 0.6, 260.0, 10)
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color(1, 0.85, 0.3, 0.35) if type == "gold" else (Color(0.3, 0.85, 1.0, 0.35) if type == "juwel" else (Color(0.45, 1.0, 0.4, 0.35) if type == "ent" else Color(1, 0.4, 0.3, 0.35)))
		bm.albedo_color.a *= 0.4  # Update 73: nur ein feiner Strahl, nah am Baum unsichtbar
		bm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		bm.distance_fade_min_distance = 25.0
		bm.distance_fade_max_distance = 90.0
		beam.material_override = bm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position.y = 130.0 + (h + 2.0 if type == "ent" else 0.0)  # Update 40: nicht mitten durch den Ent
		n.add_child(beam)
	if type == "gold" and DisplayServer.get_name() != "headless":  # v30: Goldbaum funkelt
		var sp := _spark_emitter(Color(1, 0.85, 0.35), 40, 2.2, 0.12)
		sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sp.emission_sphere_radius = r * 3.0
		sp.position.y = h * 0.8
		sp.gravity = Vector3(0, 0.6, 0)
		sp.initial_velocity_max = 0.4
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.emitting = true
		n.add_child(sp)
	specials[id] = {"type": type, "boss": boss, "pos": pos, "max": mx, "hp": hp, "node": n, "pivot": pivot,
		"face": face, "label": lbl, "name": name, "last": 0, "zone": zone_at(pos), "r": r, "h": h, "color": bark,
		"parts": ent_parts, "walk": 0.0, "stomp_t": 0.0, "home": pos}
	_special_label(id)


func _special_label(id: int) -> void:
	var s: Dictionary = specials[id]
	var f: float = clampf(s.hp / s.max, 0.0, 1.0)
	var bars := int(round(f * 20.0))
	s.label.text = "%s\n[%s%s]  %s" % [s.name, "|".repeat(bars), ".".repeat(20 - bars), fmt(s.hp)]


func special_info(id: int) -> Dictionary:
	if not specials.has(id):
		return {}
	var s: Dictionary = specials[id]
	var locked: bool = s.type == "mega" and unlocked_zone < MAX_ZONE
	var inf := {"name": s.name, "pos": s.pos, "r": s.r, "h": s.h, "hp": s.hp, "max": s.max, "alive": s.hp > 0.0,
		"locked": locked, "msg": "Erst bis Zone %d vorkämpfen!" % MAX_ZONE if locked else "", "color": s.color}
	return draussen.spaet.dinge[25].info(inf) if s.type == "mega" and not locked and draussen else inf  # Update 165


@rpc("authority", "call_local", "reliable")
func spawn_special(id: int, type: String, boss: int, pos: Vector3, mx: float, hp: float) -> void:
	if specials.has(id):
		specials[id].hp = hp
		_special_label(id)
		return
	_make_special(id, type, boss, pos, mx, hp)
	play_sfx("funkeln", null, -6.0)


@rpc("authority", "call_local", "reliable")
func set_special_hp(id: int, hp: float) -> void:
	if not specials.has(id):
		return
	var s: Dictionary = specials[id]
	var hit: bool = hp < s.hp
	if hit:
		hs.riese(id, s.hp, hp)  # Update 158: unterwegs passiert etwas
	s.hp = hp
	_special_label(id)
	if hit and is_instance_valid(s.face):  # Aua-Gesicht
		var tw := create_tween()
		tw.tween_property(s.face, "scale", Vector3(1.25, 0.7, 1), 0.06)
		tw.tween_property(s.face, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC)
		if s.type == "mega":  # Update 185: der wackelt nicht, da sind Leute drin
			return
		var tw2 := create_tween()
		tw2.tween_property(s.pivot, "rotation:z", 0.02, 0.05)
		tw2.tween_property(s.pivot, "rotation:z", 0.0, 0.2)


@rpc("authority", "call_local", "reliable")
func fell_special(id: int, dir: Vector3) -> void:
	if not specials.has(id):
		return
	var s: Dictionary = specials[id]
	specials.erase(id)
	if s.type == "mega":
		draussen.spaet.dinge[25].fall.los(s)  # Update 185
		return
	if s.type == "boss" and multiplayer.is_server():
		trophies.append(s.boss)
		_update_trophies()
		_send_team(0, "Neue Trophäe im Camp: %s! (+5%% Geld für immer)" % BOSSES[s.boss].name)
	var n: Node3D = s.node
	for c in n.get_children():
		if c is StaticBody3D or c is Label3D or (c is MeshInstance3D and c != s.pivot):
			c.queue_free()
	var local_dir: Vector3 = n.global_basis.inverse() * dir
	var axis := Vector3.UP.cross(local_dir).normalized()
	if axis.length() < 0.5:
		axis = Vector3.RIGHT
	play_sfx("hk_krach_0", s.pos + Vector3(0, 2, 0), 4.0, 0.7, false, "Hacken")
	play_sfx("hk_aechz_1", s.pos + Vector3(0, 4, 0), 4.0, 0.6, false, "Hacken")
	_shake_near(s.pos, 0.5, 60.0)
	var huge: bool = s.type in ["boss", "mega", "ent", "waechter", "nebelriese"]
	if huge and funktionen:
		funktionen.team.quatsch.freude(s.pos)  # Update 161: alle in der Nähe tanzen
	if huge and local_player and local_player.global_position.distance_to(s.pos) < 60.0:
		_slowmo_cam(2.4)
	var tw := create_tween()
	tw.tween_method(func(v: float): s.pivot.basis = Basis(axis, v * PI / 2.0), 0.0, 1.0, 3.2 if huge else 2.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_EXPO if huge else Tween.TRANS_QUAD)
	tw.tween_callback(func():
		hg.aufprall(s.pos, dir, float(s.h) * 0.85, float(s.r), 2, Color(0.4, 0.62, 0.28))
		_shake_near(s.pos, 1.2, 80.0))
	tw.tween_interval(1.0)
	tw.tween_callback(n.queue_free)


@rpc("any_peer", "call_local", "reliable")
func req_chop_special(id: int, crit: bool) -> void:
	if not multiplayer.is_server() or not specials.has(id):
		return
	var s: Dictionary = specials[id]
	var sender := _sender()
	var p := _player(sender)
	if p == null or s.hp <= 0.0 or (s.type == "mega" and unlocked_zone < MAX_ZONE):
		return
	if _flat(p.global_position).distance_to(_flat(s.pos)) > s.r + (5.0 if s.type != "mega" else 42.0):  # Update 185: auch auf dem Riesenast
		return
	var now := Time.get_ticks_msec()
	if now - int(last_hit.get(sender, 0)) < tool_cd_fuer(sender) * 700.0:
		return
	last_hit[sender] = now
	s.last = now
	var dmg: float = tool_dmg_fuer(sender) * (1.25 if _srv_buff(sender, "scharf") else 1.0) * _team_combo(-id - 1, sender, now) * (2.0 if _srv_buff(sender, "power") else 1.0) * (1.3 if _srv_buff(sender, "zig") else 1.0) * werkstatt.rest_mult(sender) * ((crit_mult() + aexte.krit_add(sender) + beute.krit_add(sender)) if crit else 1.0) * _combo_hit(sender, now) * waechter.lauf_mult(sender, crit) * waechter.schild_mult(s.type, sender)
	if handwerk and s.type != "mega":  # Update 165: am Mega-Baum zählt die Zeit, nicht die Wucht (spaet_mega.gd)
		dmg *= handwerk.riese_mult(id, str(s.type), sender, now)  # Update 113: Riesenbäume allein langsam, zu zweit 3x
	if s.type == "waechter":
		waechter.trick.hieb(sender)
	_damage_special(sender, id, dmg)


## Host: die Geschichte am Mega-Baum ist zu Ende (gefällt oder stehen gelassen, spaet_mega.gd)
func mega_geschafft(who: String) -> void:
	money += 5000000.0 * zone_value(MAX_ZONE)
	won = true
	draussen.spaet.dinge[25].fertig_machen(who)
	_send_team(0, "GEWONNEN! %s hat den MEGA-BAUM zu Fall gebracht!" % who if not draussen.spaet.dinge[25].friedlich() else "GEWONNEN! Der MEGA-BAUM bleibt stehen und ist jetzt ein Zuhause!")
	if not prog.get("inseln", false):  # Update 43: hinter dem Mega-Baum geht es weiter
		prog.inseln = true
		sync_prog.rpc(prog)
		notify.rpc("NEU: Das Floß hinter dem Mega-Baum bringt euch zu den INSELN!  (Kompass: Inseln)")
	finale.on_win(who)  # Update 61: Denkmal + Sterne
	save_game()
	show_ende.rpc(who)


## Host: Schaden an Wächter, Boss, Goldbaum ... (Axt, Fähigkeiten, Helfer aus trupp.gd). Fällt er, gibt es hier die Belohnung.
func _damage_special(sender: int, id: int, dmg: float) -> void:
	var p := _player(sender)
	if p == null or not specials.has(id) or specials[id].hp <= 0.0:
		return
	var s: Dictionary = specials[id]
	var now := Time.get_ticks_msec()
	s.last = now
	if s.type == "mega":  # Update 165: Stufen statt Leben
		var mg: Node = draussen.spaet.dinge[25]
		if not mg.hieb(sender, dmg):
			if s.hp > 0.0 and specials.has(id) and mg.s() < 8:
				var rest: float = MEGA_HP * mg._rest()
				if rest < float(s.hp) or now - int(s.get("synct", 0)) > 900:
					s.synct = now
					set_special_hp.rpc(id, rest)
			return
		dmg = s.hp
	else:
		dmg /= funktionen.team.quatsch.zaeh(str(s.type), funktionen.team.quatsch.hier(s.pos))  # Update 197: nur wer in der Nähe ist, macht ihn zäher
	s.hp = maxf(0.0, s.hp - dmg)
	if s.type == "ent" and s.hp > 0.0 and now - int(s.get("stomp", 0)) > ENT_STOMP_MS:  # Update 40: Ent stampft (tut nicht weh)
		s.stomp = now
		ent_stomp.rpc(id)
		for k in 2:
			_server_spawn_drop(_around(s.pos, s.r + 3.0), ["kokos", "banane", "melone"][randi() % 3], 0)
	if s.type == "boss":
		_stat(sender, "boss", 1)
		if randf() < 0.04 and BOSSES[s.boss].item in ["banane", "kokos"]:
			_server_spawn_drop(_around(s.pos, s.r + 2.0), BOSSES[s.boss].item, 0)
	if s.hp > 0.0:
		set_special_hp.rpc(id, s.hp)
		return
	var dir: Vector3 = _flat(s.pos) - _flat(p.global_position)
	dir = dir.normalized() if dir.length() > 0.05 and s.type != "mega" else Vector3.FORWARD  # der Mega-Baum fällt vom Lager weg
	var z: int = maxi(s.zone, 1)
	var who: String = p.player_name
	fell_special.rpc(id, dir)
	aexte.on_special(s.type, sender)  # Update 60: Sammler-Aexte
	beute.on_special(s.type, sender, s.pos)  # Update 115: sichere Axt-Beute
	_stat(sender, "spezial", 1)  # Update 63
	match s.type:
		"mega":
			mega_geschafft(who)
		"gold":
			for k in 8:
				_server_spawn_drop(_around(s.pos, s.r + 2.0), "holz", zone_value(z) * 15.0, z)
			_server_spawn_drop(_around(s.pos, s.r + 2.0), "gold", 0)
			_send_team(0, "%s hat den GOLDBAUM gefällt! Goldholz liegt herum!" % who)
			book_add("goldbaum")
			prog_event("special", 1.0)
		"boss":
			var bonus := zone_value(z) * 80.0 * lohn_mult()
			money += bonus
			for k in 25:
				_server_spawn_drop(_around(s.pos, s.r + 3.0), "holz", zone_value(z) * 3.0, z)
			for k in 3:
				_server_spawn_drop(_around(s.pos, s.r + 2.0), BOSSES[s.boss].item, 0)
			_send_team(0, "%s ist gefallen! Letzter Schlag: %s. Team-Bonus +%s Geld und ganz viel Holz!" % [BOSSES[s.boss].name, who, fmt(bonus)])
			book_add("boss_%d" % s.boss)
			prog_event("special", 1.0)
		"ent":
			var eb := zone_value(z) * 50.0 * lohn_mult()
			money += eb
			for k in 18:
				_server_spawn_drop(_around(s.pos, s.r + 3.0), "holz", zone_value(z) * 3.0, z)
			for k in 3:
				_server_spawn_drop(_around(s.pos, s.r + 2.0), "harz", 0)
			_server_spawn_drop(_around(s.pos, s.r + 2.0), "juwel", 0)
			_send_team(0, "Der WALD-ENT ist umgefallen! Letzter Schlag: %s. Team-Bonus +%s Geld, Holz und Harz!" % [who, fmt(eb)])
			book_add("ent")
			prog_event("special", 1.0)
		"waechter":
			waechter.on_fell(s, who)  # Update 72
		"nebel":
			waechter.on_nebel(s, who)
		"nebelriese":
			waechter.on_riese(s, who)  # Update 116
		"knoten":
			waechter.on_knoten(s, who, sender, id)  # Update 117
		"juwel":
			for k in 10:
				_server_spawn_drop(_around(s.pos, s.r + 2.0), "holz", zone_value(z) * 10.0, z)
			for k in 3:
				_server_spawn_drop(_around(s.pos, s.r + 2.0), "juwel", 0)
			_send_team(0, "%s hat den JUWELENBAUM erwischt! Juwelen und Holz für alle!" % who)
			book_add("juwelbaum")
			prog_event("special", 1.0)


func _around(p: Vector3, r: float) -> Vector3:
	var a := randf() * TAU
	var d := r + randf() * 4.0
	return p + Vector3(cos(a) * d, 0, sin(a) * d)


## Runde 201: die ersten zehn Minuten einer neuen Welt kommen weder Goldbaum noch Dieb, auch wenn man Lumi überspringt
func anfangs_ruhe() -> bool:
	return unlocked_zone < 2 and float(prog.get("spielzeit", 0.0)) < ANFANGS_RUHE


## Host: Gold- und Bossbaeume erscheinen, Bosse heilen sich, wenn keiner haut
func _specials_tick(delta: float) -> void:
	_vorrat_tick(delta)
	if not anfangs_ruhe():
		gold_acc -= delta * (1.0 + 0.3 * tal("gold"))
	if unlocked_zone >= 2:  # Update 178: am Anfang kann man mit Bossen und Juwelenbäumen noch nichts anfangen
		boss_acc -= delta
	heal_acc -= delta
	var golds := 0
	var bosses := 0
	for s in specials.values():
		golds += 1 if s.type == "gold" else 0
		bosses += 1 if s.type == "boss" else 0
	if gold_acc <= 0.0:
		gold_acc = randf_range(300.0, 480.0)
		if golds < 2:
			_spawn_random_special("gold")
	if boss_acc <= 0.0:
		boss_acc = randf_range(900.0, 1200.0)
		if bosses < 1:
			_spawn_random_special("boss")
	if unlocked_zone >= 3:
		juwel_acc -= delta
	if juwel_acc <= 0.0:
		juwel_acc = randf_range(500.0, 800.0)
		var has_juwel := false
		for s in specials.values():
			has_juwel = has_juwel or s.type == "juwel"
		if not has_juwel:
			_spawn_random_special("juwel")
	_juwel_flee(delta)
	ent_acc -= delta
	if ent_acc <= 0.0:
		ent_acc = randf_range(900.0, 1300.0)
		var has_ent := false
		for s in specials.values():
			has_ent = has_ent or s.type == "ent"
		if not has_ent and unlocked_zone >= ENT_ZONE:
			_spawn_random_special("ent")
	_ent_walk(delta)
	if heal_acc <= 0.0:
		heal_acc = 1.0
		var now := Time.get_ticks_msec()
		for id in specials:
			var s: Dictionary = specials[id]
			if s.hp > 0.0 and s.hp < s.max and now - int(s.last) > 30000 and not s.has("wartet"):
				s.hp = minf(s.max, s.hp + s.max * 0.02)
				set_special_hp.rpc(id, s.hp)


## Zufälliger Ort für einen besonderen Baum in den Zonen ab bis zur letzten offenen. Runde 201: Vorher stand etwa jeder zwölfte in einem
## Holzlaster, einem Außenposten oder hinter der Hecke der nächsten Zone, weil ihn weg_vom_ort nur einmal zur Seite schob
func _besonderer_platz(ab: int, luft: float, versuche := 60) -> Vector3:
	var pos := Vector3.ZERO
	for versuch in versuche:
		var z := randi_range(ab, unlocked_zone)
		pos = _polar(z, randf() * TAU, randf_range(0.25, 0.75))
		if zonen:
			pos = zonen.weg_vom_ort(pos, luft)
		if _besonderer_frei(pos, luft, z):
			break
	return pos


## Runde 201: 60 Versuche auf einmal hielten das Bild an (hier bis 260 ms, am Handy mehr). Darum sucht das Spiel vorher einen Platz auf
## Vorrat, einen Versuch alle halbe Sekunde, groß genug für jeden Baum
func _vorrat_tick(delta: float) -> void:
	vorrat_t += delta
	if vorrat_t < 0.5 or vorrat != Vector3.INF:
		return
	vorrat_t = 0.0
	var pos := _besonderer_platz(maxi(1, unlocked_zone - 2), VORRAT_LUFT, 1)
	if _besonderer_frei(pos, VORRAT_LUFT, zone_at(pos)):
		vorrat = pos


func _vorrat_nehmen(ab: int, luft: float) -> Vector3:
	var pos := vorrat
	vorrat = Vector3.INF
	if pos != Vector3.INF and luft <= VORRAT_LUFT and zone_at(pos) >= ab and zone_at(pos) <= unlocked_zone and _besonderer_frei(pos, luft, zone_at(pos)):
		return pos
	return _besonderer_platz(ab, luft)


const VORRAT_LUFT := 12.0
var vorrat := Vector3.INF
var vorrat_t := 0.0


func _besonderer_frei(pos: Vector3, luft: float, z: int) -> bool:
	if zone_at(pos) != z or im_meer(pos) or draussen == null or draussen.frei_halten(pos):
		return false
	var leute: Vector3 = funktionen.zonenleute.ort(z).p if funktionen else Vector3.INF
	return draussen.spaet._meiden(z).all(func(m): return _flat(pos).distance_to(_flat(m[0])) > float(m[1]) * 0.8 + luft) and _flat(pos).distance_to(leute) > luft + 1.5


func _spawn_random_special(type: String, near := Vector3.INF) -> int:
	var r := _special_size(type).x
	var luft := r + (7.0 if type == "boss" else 3.0)
	var pos := near
	if near == Vector3.INF:
		pos = _vorrat_nehmen(maxi(ENT_ZONE if type == "ent" else 1, unlocked_zone - 2), luft)
	elif zonen:
		pos = zonen.weg_vom_ort(pos, luft)  # Update 127: nicht in Schlucht, Tümpel, Pilze ...
	var z := zone_at(pos)
	var boss := 0
	if type == "boss":
		var roll := randf()
		boss = 4 if roll < 0.08 else (3 if is_night() and roll < 0.45 else randi() % 3)
	var mx := zone_hp(z) * SIZE_HP[2] * (5.0 if type == "gold" else (14.0 if type == "juwel" else (60.0 if type == "ent" else 150.0 * float(WAECHTER_ANFANG.get(z, 1.0) if type == "waechter" else 1.0)))) * 0.15  # Update 197: mit Freunden zäher wird er erst beim Schlag (quatsch.zaeh). Update 115/117: ein Schlag ist jetzt ~1/24 Baum (vorher ~1/3), sonst dauern Bosse ewig
	var cleared := PackedInt32Array()  # Baeume am Platz verschwinden
	var c := Vector2i(floori(pos.x / CHUNK), floori(pos.z / CHUNK))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for i in chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if t_pos[i].distance_to(Vector2(pos.x, pos.z)) < r + tree_r(i) + (7.0 if type == "boss" else (12.0 if type == "waechter" else 3.0)):  # Update 199: Wächter brauchen Platz für ihre Tricks
					cleared.append(i)
	set_tree_states.rpc(cleared, 2)
	var id := next_special
	next_special += 1
	spawn_special.rpc(id, type, boss, pos, mx, mx)
	if type == "gold":
		notify.rpc("Ein GOLDBAUM ist in Zone %d erschienen! Folgt dem goldenen Lichtstrahl!" % z)
	elif type == "ent":
		notify.rpc("Ein WALD-ENT stapft durch Zone %d! Er stampft, wenn man ihn haut, aber tut keinem weh (grüner Lichtstrahl)." % z)
	elif type == "waechter":
		notify.rpc("Ein uralter WÄCHTER-BAUM bewacht den Weg in Zone %d! Erst wenn er fällt, geht es weiter (Kompass: Wächter)." % (z + 1))
	elif type == "juwel":
		notify.rpc("Ein JUWELENBAUM ist in Zone %d aufgetaucht! Er rennt weg, also schnell hinterher (blauer Lichtstrahl)!" % z)
	else:
		notify.rpc("BOSS-ALARM! %s ist in Zone %d erwacht! Alle hin, sonst heilt er sich!" % [BOSSES[boss].name, z])
	return id


# ---------------------------------------------------------------- Sound (selbst erzeugt, keine Dateien)

func _wav(s: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	var b := PackedByteArray()
	b.resize(s.size() * 2)
	for i in s.size():
		b.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 30000.0))
	w.data = b
	return w


## musik = true: Band-Ton, genau gestimmt (keine Zufalls-Verstimmung), auf dem Band-Bus mit Begrenzer
## Überarbeitung C: Stimmen kommen aus einem festen Vorrat (vorher bei jedem Ton ein neuer Knoten)
const STIMMEN := 40
var stimmen_2d: Array = []
var stimmen_3d: Array = []
var stimmen_i := 0


## freie Stimme, sonst neue, sonst die älteste
func _stimme(v: Array, art) -> Node:
	for p in v:
		if not p.playing:
			return p
	if v.size() < STIMMEN:
		var n: Node = art.new()
		add_child(n)
		v.append(n)
		return n
	stimmen_i = (stimmen_i + 1) % STIMMEN
	return v[stimmen_i]


const MELDE_LEISE := {"fanfare": -9.0, "klingel": -8.0, "pling": -8.0, "funkeln": -5.0}  # Update 158 (Adrian: Meldungen nerven)


const KLANGLISTE := preload("res://klangliste.gd")


## Klänge aus Wald, Wetter und Wasser haben einen eigenen Regler (dazu alle Dauer-Klänge "l_..." und "bett_...", nur der Laster nicht)
const UMGEBUNG := ["z_wind", "z_laub", "z_tropf", "z_summ", "z_grollen", "z_grille", "bird", "quak", "huhu", "donner", "specht", "kuckuck", "fledermaus"]


## Regler für diesen Klang, 0 bis 1
func klang_regler(name: String) -> float:
	var um: bool = name in UMGEBUNG or name.begins_with("bett_") or (name.begins_with("l_") and name != "l_motor")
	return float(cfg.umgebung if um else cfg.sfx) / 100.0


func play_sfx(name: String, pos = null, vol := 0.0, pitch := 1.0, musik := false, bus := "Master") -> void:
	if name == "buy" and menues:
		menues.konfetti()  # Update 65
	var regler := klang_regler(name)
	if not sfx.has(name) or (regler <= 0.0 and not musik):
		return
	var urteil: float = KLANGLISTE.db(self, name)  # Update 168: gut, zu laut oder weg (klangliste.gd)
	if urteil <= KLANGLISTE.STUMM:
		return
	vol += (0.0 if musik else linear_to_db(regler)) + urteil
	if pos == null:
		vol += float(MELDE_LEISE.get(name, 0.0))
		var p2: AudioStreamPlayer = _stimme(stimmen_2d, AudioStreamPlayer)
		p2.stream = sfx[name]
		p2.volume_db = vol - 4.0
		p2.pitch_scale = pitch * randf_range(0.94, 1.06)
		p2.play()
	else:
		var p3: AudioStreamPlayer3D = _stimme(stimmen_3d, AudioStreamPlayer3D)
		p3.stream = sfx[name]
		p3.volume_db = vol
		p3.unit_size = 10.0
		p3.max_distance = 120.0
		p3.pitch_scale = pitch if musik else pitch * randf_range(0.94, 1.06)
		p3.bus = juke.band_bus() if musik else bus
		p3.max_db = 0.0 if musik or bus != "Master" else 3.0
		p3.global_position = pos
		p3.play()


# ---------------------------------------------------------------- Effekte

## Holzsplitter fliegen
## Update 129 (Lag): Splitter-Emitter kommen aus einem kleinen Vorrat und werden wiederverwendet,
## Mesh und Material pro Farbe gibt es nur einmal (vorher bei jedem Schlag alles neu, die Fabrik ruft das dauernd)
var chips_pool: Array = []
var chips_i := 0
var chips_mats := {}
var chips_mesh: BoxMesh
const CHIPS_N := 14

func chips(pos: Vector3, c: Color, amount := 10) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if chips_mesh == null:
		chips_mesh = BoxMesh.new()
		chips_mesh.size = Vector3(0.12, 0.06, 0.18)
	var key := c.to_html()
	if not chips_mats.has(key):
		chips_mats[key] = _mat(c.lightened(0.15))
	var p: CPUParticles3D
	if chips_pool.size() < CHIPS_N:
		p = CPUParticles3D.new()
		p.one_shot = true
		p.lifetime = 0.7
		p.explosiveness = 0.92
		p.mesh = chips_mesh
		p.direction = Vector3(0, 1, 0)
		p.spread = 70.0
		p.initial_velocity_min = 3.0
		p.initial_velocity_max = 6.0
		p.gravity = Vector3(0, -14, 0)
		p.angular_velocity_min = -400.0
		p.angular_velocity_max = 400.0
		p.set_meta("perf", true)
		add_child(p)
		chips_pool.append(p)
	else:
		p = chips_pool[chips_i % CHIPS_N]
		chips_i += 1
		if not is_instance_valid(p):
			chips_pool.erase(p)
			return
	p.amount = clampi(amount, 1, 40)
	p.material_override = chips_mats[key]
	p.global_position = pos
	p.restart()


## Zahl fliegt hoch und verblasst (Vorrat in hackgefuehl.gd)
func float_text(pos: Vector3, text: String, c: Color, size := 64) -> void:
	hg.zahl(pos, text, c, size)


func _shake_near(pos: Vector3, amount: float, radius: float) -> void:
	if cfg.shake and local_player and is_instance_valid(local_player) and local_player.global_position.distance_to(pos) < radius:
		local_player.shake(amount * (1.0 - local_player.global_position.distance_to(pos) / radius))


## Lokale Rueckmeldung beim Hacken (sofort, ohne auf den Host zu warten)
func hit_fx(pos: Vector3, crit: bool, dmg: float, c: Color, perfect_n := 0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if zonen:
		zonen.hieb(pos)  # Update 127: Kristall-Hain klingt
	hg.treffer(pos, crit, dmg, c, perfect_n)


@rpc("authority", "call_local", "reliable")
func sold_fx(amount: float) -> void:
	tut_flags["sold"] = true
	if amount < 0.5:  # Update 105: alles eingelagert, nichts verdient
		return
	var gross := clampf(amount / maxf(1.0, money), 0.0, 1.0)  # viel im Verhältnis zur Kasse = großer Moment
	play_sfx("kasse", null, -2.0 + 3.0 * gross)
	if local_player:
		if gross > 0.12:
			local_player.cheer()  # v31: Mini-Jubel
		float_text(local_player.global_position + Vector3(0, 2.6, 0), "+" + fmt(amount), Color(1, 0.85, 0.2), 92 + int(50.0 * gross))
	_coins_fly(clampi(4 + int(10.0 * sqrt(gross)), 4, 14))


const COIN_SCALE := [1.0, 1.122, 1.26, 1.335, 1.498, 1.682, 1.888, 2.0]  # Dur-Tonleiter fuer die Muenzen


## v29: Muenzen fliegen vom Spieler ins Geldfeld, jede klingt einen Ton hoeher; das Geldfeld hopst.
func _coins_fly(n: int) -> void:
	if DisplayServer.get_name() == "headless" or hud_coin == null or local_player == null or not is_instance_valid(hud_coin):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var from := cam.unproject_position(local_player.global_position + Vector3(0, 1.8, 0)) - ui_root.global_position
	var to := hud_coin.global_position - ui_root.global_position + hud_coin.size * 0.5
	for i in n:
		var c := TextureRect.new()
		c.texture = hud_coin.texture
		c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c.size = Vector2(30, 30)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.position = from + Vector2(randf_range(-40, 40), randf_range(-30, 30)) - c.size * 0.5
		ui_root.add_child(c)
		var mid := c.position.lerp(to, 0.4) + Vector2(randf_range(-120, 120), randf_range(-160, -40))
		var tw := c.create_tween()
		tw.tween_interval(i * 0.06)
		tw.tween_method(func(t: float): c.position = _bezier(from - c.size * 0.5, mid, to - c.size * 0.5, t), 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN)
		var k: int = i
		tw.tween_callback(func():
			play_sfx("coin", null, -9.0, COIN_SCALE[k % COIN_SCALE.size()] * 0.75)
			_hud_punch()
			c.queue_free())


func _bezier(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)


func _hud_punch() -> void:
	if money_label == null:
		return
	money_label.pivot_offset = money_label.size * 0.5
	hud_coin.pivot_offset = hud_coin.size * 0.5
	for n: Control in [money_label, hud_coin]:
		n.scale = Vector2(1.18, 1.18)
		n.create_tween().tween_property(n, "scale", Vector2.ONE, 0.18)


# ---------------------------------------------------------------- Pingen (Mausrad-Klick)

## Update 161: der Host prüft (Tempo, Abstand), dann sehen alle den Pfeil und wie die Figur hinzeigt
@rpc("any_peer", "call_local", "reliable")
func req_ping(pos: Vector3, text: String) -> void:
	if multiplayer.is_server() and funktionen.team.quatsch.ping_ok(_sender(), pos):
		ping_fx.rpc(_sender(), pos, text.left(30))


@rpc("authority", "call_local", "reliable")
func ping_fx(peer: int, pos: Vector3, text: String) -> void:
	if funktionen and peer != 0:
		funktionen.team.quatsch.zeige(peer, pos)
	marke(pos, text, _pname(peer) if peer != 0 else "")
	if funktionen and peer == 0 and text.begins_with("SCHATZ"):
		funktionen.wegvogel.zeig(pos)


## Schild mit Holzpfeil über einem Ort, 10 Sekunden lang (nur dieser Rechner)
func marke(pos: Vector3, text: String, who: String) -> void:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.003
	l.font_size = 40
	l.outline_size = 10
	l.modulate = Color(1, 0.9, 0.2)
	add_child(l)
	l.global_position = pos + Vector3(0, 2.0, 0)
	var dot := MeshInstance3D.new()
	dot.mesh = glb_mesh("res://models/team.glb", "Pfeil")
	l.add_child(dot)
	dot.position.y = -1.75
	var tw := dot.create_tween().set_loops()
	tw.tween_property(dot, "position:y", -1.35, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(dot, "position:y", -1.75, 0.45).set_trans(Tween.TRANS_SINE)
	dot.create_tween().set_loops().tween_property(dot, "rotation:y", TAU, 3.0).from(0.0)
	pings.append({"node": l, "text": text.left(30), "who": who, "until": Time.get_ticks_msec() + 10000})
	if pings.size() > 12:
		pings.pop_front().node.queue_free()
	play_sfx("ping")


func _update_pings() -> void:
	var now := Time.get_ticks_msec()
	var cam := get_viewport().get_camera_3d()
	for p in pings.duplicate():
		if now > int(p.until) or not is_instance_valid(p.node):
			if is_instance_valid(p.node):
				p.node.queue_free()
			pings.erase(p)
			continue
		var d := 0.0
		if cam:
			d = cam.global_position.distance_to(p.node.global_position)
		p.node.text = "%s\n%s  (%d m)" % [p.text, p.who, int(d)]


func _truck(p: Vector3, parent: Node) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh("res://models/blickfang.glb", "Holzlaster")  # art/blickfang.py, ein Material mit den Blickfängen der Zonen
	mi.material_override = zonen.blick_stoff
	mi.position = p
	mi.visibility_range_end = 170.0
	parent.add_child(mi)
	var body := StaticBody3D.new()
	for k in [[Vector3(3, 2.2, 6), Vector3(0, 1.7, 0.5)], [Vector3(3, 2.4, 2.2), Vector3(0, 1.8, -3.6)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = k[0]
		cs.shape = bs
		cs.position = k[1]
		body.add_child(cs)
	body.position = p
	parent.add_child(body)


## Ein Gebaeude im Camp: eigener Knoten
func _station(k: String, parent: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "station_" + k
	n.position = station_pos[k]
	n.rotation.y = station_rot.get(k, 0.0)
	parent.add_child(n)
	station_nodes[k] = n
	return n


## Ersetzt die Platzhalter-Kloetze einer Station durch das Blender-Modell (Kollision bleibt)
func _dress(st: Node3D, model: String, keep: Array = [], file := "res://models/camp.glb") -> void:
	_hide_meshes(st, keep)
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh(file, model)  # art/camp.py, art/fabrik.py
	st.add_child(mi)


func _hide_meshes(n: Node, keep: Array) -> void:
	for c in n.get_children():
		if c in keep:
			continue
		if c is MeshInstance3D:
			c.visible = false
		_hide_meshes(c, keep)


func _build_camp() -> void:
	var camp := Node3D.new()
	add_child(camp)
	var o := Vector3.ZERO
	# Saegemuehle
	var st := _station("muehle", camp)
	_box(Vector3(10, 5, 6), o + Vector3(0, 2.5, 4), Color(0.75, 0.5, 0.3), st)
	for i in 5:  # Bretter-Muster
		_box(Vector3(0.12, 4.6, 0.1), Vector3(-4 + i * 2, 2.5, 0.96), Color(0.55, 0.34, 0.18), st, false)
	var roof := _mesh(_cyl(0.0, 7.5, 3.0, 4), o + Vector3(0, 6.5, 4), Color(0.85, 0.25, 0.2), st)
	roof.rotation.y = PI / 4
	_dress(st, "Saegewerk", [], "res://models/saegewerk.glb")  # art/saegewerk.py
	saw_blade = MeshInstance3D.new()
	saw_blade.mesh = glb_mesh("res://models/saegewerk.glb", "Saegeblatt")
	saw_blade.position = glb_pos("res://models/saegewerk.glb", "Saegeblatt")
	st.add_child(saw_blade)
	water_wheel = MeshInstance3D.new()
	water_wheel.mesh = glb_mesh("res://models/saegewerk.glb", "Wasserrad")
	water_wheel.position = glb_pos("res://models/saegewerk.glb", "Wasserrad")
	st.add_child(water_wheel)
	eigenklang.dauer("l_rad", water_wheel, Vector3.ZERO, -4.0)
	eigenklang.dauer("l_werk", water_wheel, Vector3.ZERO, -5.0, func(): return saw_busy > 0.0)
	sawdust_pile = _mesh(_cyl(0.0, 1.5, 0.9, 7), o + Vector3(1.6, 0.45, -2.2), Color(0.93, 0.8, 0.55), st)  # v30 Saegemehl-Berg waechst mit
	sawdust_pile.scale = Vector3.ONE * 0.6
	_build_price_board(st)
	_label("SÄGEMÜHLE\nHolz abgeben, [E] Upgrades", o + Vector3(0, 8.6, 0), st)
	_campfire(Vector3(9, 0, -4), st)
	_camp_extras(st)
	# Schmiede mit Ofen
	st = _station("schmiede", camp)
	_box(Vector3(6, 3.5, 5), o + Vector3(-1, 1.75, 0), Color(0.55, 0.55, 0.6), st)
	_mesh(_cyl(0.0, 4.8, 2.0, 4), o + Vector3(-1, 4.5, 0), Color(0.35, 0.35, 0.45), st)
	_box(Vector3(1, 5, 1), o + Vector3(-3, 4, -1.5), Color(0.4, 0.3, 0.3), st)
	var oven := _mesh(_sphere(1.0, 0.8), o + Vector3(2.8, 1.0, 0), Color(0.6, 0.3, 0.2), st)
	oven.scale = Vector3(1.3, 1, 1.3)
	var ember := _mesh(_sphere(0.3), o + Vector3(2.8, 1.3, -0.3), Color(1, 0.5, 0.1), st)  # Update 89: Glut in der neuen Esse
	ember.scale = Vector3(1.4, 0.2, 1.0)  # flach, sonst steckt die Axt darin (Kohlen: amboss.gd)
	_glow(ember, Color(1, 0.4, 0.05), 4.0)
	_box(Vector3(1.0, 1.0, 0.8), o + Vector3(2.45, 0.5, 2.85), Color(0.25, 0.25, 0.3), st)  # Amboss (Update 106: frei hinter der Esse)
	_dress(st, "Schmiede", [ember], "res://models/stationen2.glb")  # Update 89: art/stationen2.py
	_label("SCHMIEDE\n[E] Werkzeug & Waffen", o + Vector3(0, 7, 0), st, 80)
	# Rucksack-Laden (Zelt)
	st = _station("rucksack", camp)
	_mesh(_cyl(0.0, 4.0, 4.5, 6), o + Vector3(0, 2.25, 0), Color(0.95, 0.75, 0.3), st)
	_mesh(_cyl(0.0, 4.05, 1.2, 6), o + Vector3(0, 3.9, 0), Color(0.9, 0.35, 0.25), st)
	_mesh(_sphere(0.9), o + Vector3(2.5, 0.8, -2), Color(0.5, 0.35, 0.2), st)
	_dress(st, "RucksackLaden", [], "res://models/handel.glb")  # Update 149: Riesen-Rucksack (art/handel.py)
	_label("RUCKSACK-LADEN\n[E] größere Rucksäcke", o + Vector3(0, 6.5, 0), st, 80)
	# Werkstatt (Holz-Magnet)
	st = _station("garage", camp)
	_box(Vector3(8, 4, 8), o + Vector3(0, 2, 3), Color(0.45, 0.55, 0.7), st)
	_box(Vector3(5, 3, 0.1), o + Vector3(0, 1.5, -1.02), Color(0.3, 0.35, 0.45), st, false)
	var mag := _mesh(_cyl(0.45, 0.45, 0.4, 14), o + Vector3(0, 5.6, -0.6), Color(0.9, 0.2, 0.2), st)  # haengt am Kran
	mag.rotation.x = PI / 2
	_dress(st, "Garage", [mag], "res://models/werkviertel.glb")  # Update 149: Tonnendach (art/werkviertel.py)
	_label("GARAGE\n[E] Holz-Magnet", o + Vector3(0, 7, 3), st, 80)
	# Auktion
	st = _station("auktion", camp)
	_box(Vector3(4, 1.2, 2), o + Vector3(0, 0.6, 0), Color(0.7, 0.45, 0.25), st)
	_box(Vector3(0.2, 3, 0.2), o + Vector3(-1.8, 1.5, 0), Color(0.5, 0.3, 0.15), st, false)
	_box(Vector3(0.2, 3, 0.2), o + Vector3(1.8, 1.5, 0), Color(0.5, 0.3, 0.15), st, false)
	_box(Vector3(4.4, 0.2, 2.4), o + Vector3(0, 3, 0), Color(0.95, 0.3, 0.3), st, false)
	_dress(st, "Auktion", [], "res://models/handel.glb")
	_label("HOLZ-AUKTION\n[E] Holz versteigern", o + Vector3(0, 5, 0), st, 80)
	# Gluecksrad
	st = _station("rad", camp)
	_box(Vector3(0.4, 3.5, 0.4), o + Vector3(0, 1.75, 0), Color(0.5, 0.3, 0.15), st)
	_dress(st, "Rad")
	wheel = Node3D.new()
	wheel.position = o + Vector3(0, 3.5, -0.4)
	st.add_child(wheel)
	var cols := [Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.3, 0.8, 0.4), Color(0.3, 0.6, 1), Color(0.9, 0.4, 0.9), Color(1, 0.6, 0.2)]
	for i in 12:
		var a := TAU * i / 12.0
		var seg := _box(Vector3(0.5, 1.6, 0.1), Vector3(-sin(a) * 0.8, cos(a) * 0.8, 0), cols[i % cols.size()], wheel, false)
		seg.rotation.z = a
	_label("GLÜCKSRAD\n[E] drehen", o + Vector3(0, 6.2, 0), st, 80)
	# Helfer-Markt (frueher Helfer-Huette)
	st = _station("huette", camp)  # Update 77: die Huette ist jetzt der Helfer-Markt (Stand + Bewerber, hmarkt)
	_box(Vector3(1.8, 1.0, 1.0), o + Vector3(0, 0.5, 0), Color(0.5, 0.33, 0.18), st)
	_dress(st, "HelferMarkt", [], "res://models/helferhof.glb")  # Update 149: Stand unter der Riesen-Mütze (art/helferhof.py)
	_label("HELFER-MARKT", o + Vector3(0, 4.6, 0), st, 60)
	helper_root = Node3D.new()
	st.add_child(helper_root)
	# Holzlager (frueher Team-Truhe; der Schluessel "truhe" bleibt fuer alte Spielstaende)
	st = _station("truhe", camp)
	_make_rack(st, true)
	# Werkbank
	st = _station("werkbank", camp)
	_box(Vector3(3.6, 0.25, 1.8), o + Vector3(0, 1.0, 0), Color(0.7, 0.48, 0.28), st)
	for x in [-1.6, 1.6]:
		for z in [-0.7, 0.7]:
			_box(Vector3(0.22, 1.0, 0.22), Vector3(x, 0.5, z), Color(0.45, 0.3, 0.16), st, false)
	_box(Vector3(0.9, 0.3, 0.5), Vector3(-0.8, 1.27, 0), Color(0.5, 0.5, 0.55), st, false)  # Schraubstock
	var hammer := _box(Vector3(0.12, 0.12, 0.8), Vector3(0.7, 1.2, 0.2), Color(0.55, 0.35, 0.2), st, false)
	hammer.rotation.y = 0.6
	_box(Vector3(3.8, 2.2, 0.15), Vector3(0, 2.2, 0.95), Color(0.5, 0.33, 0.18), st)  # Werkzeugwand
	_dress(st, "Werkbank")
	var wl := _label("WERKBANK\nSchau auf die Bank", o + Vector3(0, 4.6, 0), st, 80)
	wl.name = "lbl"
	# Teleporter
	st = _station("portal", camp)
	_box(Vector3(5, 0.3, 2), Vector3(0, 0.15, 0), Color(0.5, 0.52, 0.55), st)
	_dress(st, "Portal", [], "res://models/abenteuer.glb")  # Update 149: art/abenteuer.py
	var disc := MeshInstance3D.new()
	disc.mesh = glb_mesh("res://models/abenteuer.glb", "PortalScheibe")
	disc.position = Vector3(0, 2.2, 0)
	disc.material_override = wirbel_mat(Color(0.2, 0.08, 0.42), Color(0.16, 0.62, 0.78), Color(0.75, 1.0, 0.95), Vector2.ZERO, 1.7)
	st.add_child(disc)
	var pl := OmniLight3D.new()
	pl.light_color = Color(0.45, 0.8, 1.0)
	pl.omni_range = 5.0
	pl.position = Vector3(0, 2.2, -1.4)
	st.add_child(pl)
	_label("TELEPORTER\n[E] Reisen", o + Vector3(0, 5.6, 0), st, 80)
	# Trophaeen-Regal
	st = _station("trophaeen", camp)
	_box(Vector3(6, 0.8, 2.2), Vector3(0, 0.4, 0), Color(0.45, 0.3, 0.2), st)
	_box(Vector3(6, 0.25, 2.4), Vector3(0, 0.9, 0), Color(1, 0.8, 0.25), st, false)
	_dress(st, "Trophaeen", [], "res://models/spassviertel.glb")
	trophy_root = Node3D.new()
	st.add_child(trophy_root)
	var trl := _label("TROPHÄEN", o + Vector3(0, 4.2, 0), st, 80)
	trl.name = "lbl"
	trophy_schild = funktionen.schild(st, "", Vector3(0, 0.51, -1.08), 40, Color(1.0, 0.9, 0.62))  # vorn an der Bühne, sonst weiß niemand, wofür sie leer dasteht
	_build_ship_pad(camp)
	_build_sloth(camp)
	_juke_setup()
	_build_band()
	_build_auftraege()
	_build_altar(camp)
	_build_teich(camp)
	_build_schreinerei(camp)
	_build_geheim()
	_build_vulkan()
	_build_koenig()
	_build_inseln()
	_build_minen()
	_build_lichtungen()
	var est := _station("erfinder", camp)
	_dress(est, "Erfinder", [], "res://models/erfinder.glb")  # art/erfinder.py
	var col := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4.6, 3.4, 3.6)
	cs.shape = bs
	cs.position = Vector3(0, 1.7, 0)
	col.add_child(cs)
	est.add_child(col)
	var elb := _label("BAUMEISTER-HÜTTE\n[E] Upgrades", Vector3(0, 7.4, 0), est, 80)
	elb.name = "lbl"
	est.visible = false  # Update 95 (Adrian: Erfinder-Werkstatt gefiel ihm nicht); Update 99: stationen.gd baut hier die Baumeister-Hütte
	col.queue_free()
	# Lagerfeuer mit Sitzstaemmen am Startplatz
	_campfire(FIRE_POS, camp)
	for a in 4:
		var l := MeshInstance3D.new()
		l.mesh = log_mesh
		l.material_override = log_mat
		l.position = FIRE_POS + Vector3(cos(a * PI / 2) * 2.5, 0.25, sin(a * PI / 2) * 2.5)
		l.rotation = Vector3(0, a * PI / 2, PI / 2)
		l.scale = Vector3(1.2, 1.4, 1.2)
		camp.add_child(l)
	_update_trophies()
	_update_base_visuals()


## Faultier spielt Gitarre am Lagerfeuer
func _build_sloth(parent: Node3D) -> void:
	sloth = Node3D.new()
	sloth.position = FIRE_POS + Vector3(3.4, 0, -2.2)
	sloth.rotation.y = -2.4
	parent.add_child(sloth)
	var fz := Node3D.new()  # art/faultier.py, sitzend
	fz.name = "Fz"
	fz.scale = Vector3.ONE * 1.2
	sloth.add_child(fz)
	for pn in ["FritzRumpf", "FritzGreif", "FritzKopf", "FritzArm"]:
		var mm := MeshInstance3D.new()
		mm.mesh = glb_mesh("res://models/faultier.glb", pn)
		mm.position = glb_pos("res://models/faultier.glb", pn)
		mm.name = {"FritzRumpf": "body", "FritzGreif": "greif", "FritzKopf": "head", "FritzArm": "arm"}[pn]
		fz.add_child(mm)
	_label("Faultier Fritz", Vector3(0, 2.7, 0), sloth, 32)


func _animate_sloth(delta: float) -> void:
	if sloth == null:
		return
	if juke and juke.playing:
		return  # beim Spielen bewegt ihn bandspiel.gd, genau zu seinen Tönen
	var t := Time.get_ticks_msec() / 1000.0
	sloth.get_node("Fz/head").rotation = Vector3(0, 0, sin(t * 1.6) * 0.18)
	sloth.get_node("Fz/arm").rotation.x = 0.04 + sin(t * 1.3) * 0.03  # Update 114: nur nach vorn schwingen, sonst steckten die Krallen in der Gitarre
	# v33: statt zufaelliger Toene spielt Fritz von sich aus ganze Lieder mit echten Akkorden
	if in_game and local_player and local_player.global_position.distance_to(sloth.global_position) < 30.0 and juke.radio_file == "" and not band_pause() and not funktionen.konzert.still() and not funktionen.gitarre.spielt_nah(drum_p, 45.0) and funktionen.bandheld.wer.is_empty():  # Update 41: nicht gegen das Radio anspielen
		pluck_acc -= delta
		if pluck_acc <= 0.0:
			pluck_acc = 6.0  # kurze Pause zwischen zwei Liedern
			funktionen.bandheld.req_zupf.rpc_id(1)


## Foto-Modus: [P] versteckt alles und speichert ein Bild
func take_photo() -> void:
	ui_root.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://fotos"))
	var path := "user://fotos/foto_%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	get_viewport().get_texture().get_image().save_png(path)
	ui_root.visible = true
	play_sfx("kamera", null, 3.0, 1.0)
	notify_local("Foto gespeichert: " + ProjectSettings.globalize_path(path))


func top_name() -> String:
	var best := ""
	var bv := 0.0
	for n in stats:
		if float(stats[n].get("holz", 0)) > bv:
			bv = float(stats[n].get("holz", 0))
			best = n
	return best


func _build_temple(_i: int, p: Vector3) -> void:  # Update 149: tempel.gd, art/tempel.py
	temple_chests.append(Tempel.bauen(self, p))
	temple_ready.append(true)


func _campfire(pos: Vector3, parent: Node) -> void:
	var f := Node3D.new()
	f.position = pos
	parent.add_child(f)
	for i in 4:
		var l := MeshInstance3D.new()
		l.mesh = log_mesh
		l.material_override = log_mat
		l.rotation = Vector3(PI / 2, i * PI / 4, 0)
		l.position.y = 0.2
		f.add_child(l)
	if DisplayServer.get_name() != "headless":  # v30: echte Flammen, Funken und Rauch
		var zungen := Rauch.flammen(14, 1.15, 0.26)
		zungen.position.y = 0.3
		f.add_child(zungen)
		f.add_child(_fire_emitter(Color(1, 0.7, 0.25), 10, 1.6, 0.022, 2.2, 35.0))
		var smoke := Rauch.neu(Color(0.72, 0.7, 0.68, 0.4), 12, 3.4, 1.0, 1.1, 0.15)
		smoke.position.y = 1.5
		f.add_child(smoke)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.6, 0.25)
	light.omni_range = 16.0
	light.position.y = 1.8
	f.add_child(light)
	fire_lights.append(light)


func _foot_tex() -> ImageTexture:
	var img := Image.create(32, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 32:
			var heel := Vector2((x - 16) / 11.0, (y - 50) / 11.0).length() < 1.0
			var sole := Vector2((x - 16) / 13.0, (y - 22) / 19.0).length() < 1.0
			var a := 0.0
			if heel or sole:
				a = 0.85 if (y / 4) % 2 == 0 else 0.6  # Profil-Rillen
			img.set_pixel(x, y, Color(0.18, 0.11, 0.06, a))
	return ImageTexture.create_from_image(img)


func _footprints_tick() -> void:
	if DisplayServer.get_name() == "headless" or not in_game or local_player == null:
		return
	if foot_pool.is_empty():
		var tex := _foot_tex()
		for i in 48:
			var d: Node3D
			if mobile:  # Runde 202: Decals rechnen am Handy in jedem Bildpunkt des ganzen Bodens mit, ein flaches Bildchen nur dort, wo es liegt
				d = Sprite3D.new()
				d.texture = tex
				d.axis = Vector3.AXIS_Y
				d.pixel_size = 0.01
				d.visibility_range_end = 25.0
				d.set_meta("perf", true)
				d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				d = Decal.new()
				d.texture_albedo = tex
				d.size = Vector3(0.32, 0.6, 0.6)
				d.cull_mask = 1
			d.visible = false
			add_child(d)
			foot_pool.append(d)
	for p in players_node.get_children():
		if not (p is CharacterBody3D) or not p.is_on_floor() or p.global_position.distance_to(local_player.global_position) > 60.0:
			continue
		var id: int = p.get_instance_id()
		var last: Vector3 = foot_last.get(id, p.global_position)
		if last.distance_to(p.global_position) < 1.3:
			foot_last[id] = last
			continue
		foot_last[id] = p.global_position
		var dir: Vector3 = (p.global_position - last).normalized()
		var side := Vector3(-dir.z, 0, dir.x) * (0.17 if foot_i % 2 == 0 else -0.17)
		var d: Node3D = foot_pool[foot_i % foot_pool.size()]
		foot_i += 1
		d.visible = true
		d.global_position = p.global_position + side + Vector3(0, 0.05, 0)
		d.rotation = Vector3(0, atan2(dir.x, dir.z), 0)
		d.modulate = Color(1, 1, 1, 0.7)
		var tw := d.create_tween()
		tw.tween_interval(6.0)
		tw.tween_property(d, "modulate:a", 0.0, 8.0)


func _fire_emitter(c: Color, amount: int, life: float, sz: float, up: float, spread: float) -> CPUParticles3D:
	var e := _spark_emitter(c, amount, life, sz)
	e.position.y = 0.45
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = 0.35
	e.direction = Vector3.UP
	e.spread = spread
	e.gravity = Vector3(0, up, 0)
	e.initial_velocity_min = 0.3
	e.initial_velocity_max = 1.2
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.emitting = true
	return e


## Unterholz je Zone (unterholz.gd): alles MultiMesh, in Blöcken, gebaut erst wenn man in die Nähe kommt
func _build_plants() -> void:
	unterholz = preload("res://unterholz.gd").new(self)
	plants_root = Node3D.new()
	add_child(plants_root)


func _plant_chunk(key: Vector2i) -> void:
	plant_vis[key] = await unterholz.block(key)


var pflanz_baut := false
var pflanz_stand := 0      # zählt funktionen.pflanzen_neu: was gerade wächst, ist dann veraltet


## Ein Pflanzen-Block über mehrere Bilder verteilt (am Stück bis 40 ms)
func _plant_langsam(key: Vector2i) -> void:
	pflanz_baut = true
	var stand := pflanz_stand
	var neu: Array = await unterholz.block(key, 3000)
	pflanz_baut = false
	if stand != pflanz_stand or plant_vis.has(key):
		for mi in neu:
			mi.queue_free()
		return
	plant_vis[key] = neu


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_monkeys() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	var zones := []
	for z in range(1, MAX_ZONE + 1):
		zones.append_array([z, z, z])
	for z in zones:
		var pos := _polar(z, rng.randf() * TAU, rng.randf_range(0.1, 0.9))
		var body := StaticBody3D.new()
		body.collision_layer = 2  # Spieler laufen durch, Klicks und Schuesse treffen
		body.collision_mask = 0
		body.set_meta("monkey_index", monkeys.size())
		body.position = pos
		var vis := Node3D.new()  # wird beim Huepfen bewegt
		body.add_child(vis)
		var parts := {}
		for pn in ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:  # art/affe.py
			var mm := MeshInstance3D.new()
			mm.mesh = glb_mesh("res://models/affe.glb", pn)
			mm.position = glb_pos("res://models/affe.glb", pn)
			vis.add_child(mm)
			parts[pn] = mm
		var held := _part(vis, log_mesh, log_mat, Vector3(0, 2.05, 0))
		held.rotation.z = PI / 2
		held.visible = false
		var stars := Label3D.new()
		stars.text = "* * *"
		stars.font_size = 60
		stars.modulate = Color(1, 0.9, 0.2)
		stars.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		stars.position.y = 1.9
		stars.visible = false
		vis.add_child(stars)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position.y = 0.8
		body.add_child(cs)
		add_child(body)
		var gold := monkeys.size() % 10 == 7  # Update 40: seltener Goldaffe
		if gold:
			for pn in parts:
				parts[pn].material_overlay = _goldaffe_mat()
		var hat := _monkey_hat(parts.AffeKopf)
		var zzz := Label3D.new()
		zzz.text = "z Z z"
		zzz.font_size = 52
		zzz.outline_size = 10
		zzz.modulate = Color(0.75, 0.85, 1.0)
		zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		zzz.position = Vector3(0.4, 1.3, 0)
		zzz.visible = false
		body.add_child(zzz)
		monkeys.append({"node": body, "vis": vis, "held": held, "stars": stars, "pos": pos, "target": pos,
			"state": "wander", "timer": 0.0, "hold": false, "zone": z, "cd": 5.0, "victim": 0,
			"flee_from": Vector3.ZERO, "hp": 3, "hop": rng.randf() * TAU, "stolen": 10.0, "parts": parts,
			"gold": gold, "hat": false, "hat_node": hat, "zzz": zzz, "giggle": rng.randf_range(4.0, 12.0)})


# ---------------------------------------------------------------- UI

func _panel_style(alpha := 0.85) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.2, 0.12, alpha)
	sb.border_color = Color(1, 0.8, 0.3)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(14)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	return sb


## Holzbrett-Rahmen im Pixel-Stil (prozedural): dunkler Rahmen, Bretter mit Maserung, Naegel in den Ecken
func _wood_style(alpha := 0.94) -> StyleBoxTexture:
	var W := 48
	var img := Image.create(W, W, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var dark := Color(0.24, 0.13, 0.06)
	for y in W:
		var plank := y / 12
		var base := Color(0.5, 0.31, 0.16).lerp(Color(0.43, 0.26, 0.13), float(plank % 2))
		for x in W:
			var c := base * (0.92 + r.randf() * 0.1)
			if (x + plank * 7) % 23 < 2 and r.randf() < 0.6:
				c = c.darkened(0.12)  # Maserung
			if y % 12 == 0:
				c = base.darkened(0.35)  # Fuge zwischen Brettern
			c.a = alpha
			img.set_pixel(x, y, c)
	for i in W:  # Rahmen: 3 px dunkel + 1 px hell
		for k in 3:
			for p in [Vector2i(i, k), Vector2i(i, W - 1 - k), Vector2i(k, i), Vector2i(W - 1 - k, i)]:
				img.set_pixelv(p, dark)
		for p in [Vector2i(i, 3), Vector2i(3, i)]:
			img.set_pixelv(p, Color(0.72, 0.5, 0.28, 1))
	for corner in [Vector2i(6, 6), Vector2i(W - 8, 6), Vector2i(6, W - 8), Vector2i(W - 8, W - 8)]:  # Naegel
		img.set_pixelv(corner, Color(0.75, 0.75, 0.8))
		img.set_pixelv(corner + Vector2i(1, 0), Color(0.55, 0.55, 0.6))
		img.set_pixelv(corner + Vector2i(0, 1), Color(0.55, 0.55, 0.6))
		img.set_pixelv(corner + Vector2i(1, 1), Color(0.35, 0.35, 0.4))
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.set_texture_margin_all(10)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.set_content_margin_all(16)
	return sb


## Kleines gerendertes Icon (res://icons, aus Blender) oder null
## Das echte Modell einer Sache (art/items.py): größte Kante gr Meter, steht auf seinem Nullpunkt
func item_modell(mi: MeshInstance3D, item: String, gr: float) -> void:
	mi.mesh = glb_mesh("res://models/items.glb", item) if item != "gitarre" else glb_mesh("res://models/gitarre.glb", "Gitarre")
	mi.material_override = null
	mi.scale = Vector3.ONE * gr


var _icon_cache := {}
func icon_tex(name: String) -> Texture2D:
	if not _icon_cache.has(name):  # merken: draw_texture_rect hält das Bild nicht fest, sonst malt es ein weißes Feld
		var path := PLATTFORM.bild(name)
		_icon_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return _icon_cache[name]


func _make_theme() -> Theme:
	var th := Theme.new()
	font_med = load("res://fonts/Fredoka-Medium.ttf")
	font_bold = load("res://fonts/Fredoka-Bold.ttf")
	th.default_font = font_med
	th.default_font_size = 19
	th.set_stylebox("panel", "PanelContainer", _wood_style())
	var btn := StyleBoxFlat.new()
	btn.bg_color = Color(1, 0.72, 0.2)
	btn.set_corner_radius_all(14)
	btn.set_content_margin_all(9)
	btn.content_margin_left = 14
	btn.content_margin_right = 14
	btn.border_color = Color(0.62, 0.34, 0.04)
	btn.border_width_bottom = 5
	btn.shadow_color = Color(0, 0, 0, 0.25)
	btn.shadow_size = 3
	btn.shadow_offset = Vector2(0, 2)
	var btn_h: StyleBoxFlat = btn.duplicate()
	btn_h.bg_color = Color(1, 0.84, 0.38)
	btn_h.border_color = Color(0.72, 0.42, 0.08)
	var btn_p: StyleBoxFlat = btn.duplicate()
	btn_p.bg_color = Color(0.95, 0.62, 0.15)
	btn_p.border_width_bottom = 1
	btn_p.border_width_top = 4
	btn_p.border_color = Color(0.55, 0.3, 0.03)
	var btn_d: StyleBoxFlat = btn.duplicate()
	btn_d.bg_color = Color(0.36, 0.38, 0.34)
	btn_d.border_color = Color(0.22, 0.24, 0.2)
	btn_d.shadow_size = 0
	th.set_stylebox("normal", "Button", btn)
	th.set_stylebox("hover", "Button", btn_h)
	th.set_stylebox("pressed", "Button", btn_p)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_stylebox("disabled", "Button", btn_d)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		th.set_color(c, "Button", Color(0.22, 0.1, 0.0))
	th.set_color("font_disabled_color", "Button", Color(0.7, 0.72, 0.68))
	th.set_font("font", "Button", font_bold)
	th.set_font_size("font_size", "Button", 19)
	# Zweitrangige Knoepfe: dunkel mit Rand
	th.set_type_variation("GhostButton", "Button")
	var gb := StyleBoxFlat.new()
	gb.bg_color = Color(0, 0, 0, 0.35)
	gb.set_corner_radius_all(14)
	gb.set_content_margin_all(9)
	gb.border_color = Color(1, 0.8, 0.3, 0.7)
	gb.set_border_width_all(2)
	var gbh: StyleBoxFlat = gb.duplicate()
	gbh.bg_color = Color(1, 0.8, 0.3, 0.2)
	th.set_stylebox("normal", "GhostButton", gb)
	th.set_stylebox("hover", "GhostButton", gbh)
	th.set_stylebox("pressed", "GhostButton", gbh)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		th.set_color(c, "GhostButton", Color(1, 0.9, 0.6))
	th.set_type_variation("SmallButton", "Button")
	th.set_font_size("font_size", "SmallButton", 14)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		th.set_color(c, "OptionButton", Color(0.95, 0.95, 0.9))
	var le := StyleBoxFlat.new()
	le.bg_color = Color(0, 0, 0, 0.42)
	le.set_corner_radius_all(12)
	le.set_content_margin_all(9)
	le.border_color = Color(1, 1, 1, 0.08)
	le.set_border_width_all(1)
	var le_f: StyleBoxFlat = le.duplicate()
	le_f.border_color = Color(1, 0.8, 0.3, 0.8)
	le_f.set_border_width_all(2)
	th.set_stylebox("normal", "LineEdit", le)
	th.set_stylebox("focus", "LineEdit", le_f)
	var le_h: StyleBoxFlat = le.duplicate()
	le_h.bg_color = Color(0.1, 0.1, 0.05, 0.55)
	th.set_stylebox("normal", "OptionButton", le)
	th.set_stylebox("hover", "OptionButton", le_h)
	th.set_stylebox("pressed", "OptionButton", le_h)
	th.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	th.set_font("font", "OptionButton", font_med)
	# Reiter
	var tab_sel := StyleBoxFlat.new()
	tab_sel.bg_color = Color(0.1, 0.25, 0.12, 0.95)
	tab_sel.corner_radius_top_left = 12
	tab_sel.corner_radius_top_right = 12
	tab_sel.set_content_margin_all(8)
	tab_sel.border_color = Color(1, 0.75, 0.25)
	tab_sel.border_width_top = 3
	var tab_un: StyleBoxFlat = tab_sel.duplicate()
	tab_un.bg_color = Color(0, 0, 0, 0.3)
	tab_un.border_width_top = 0
	var tab_panel := StyleBoxFlat.new()
	tab_panel.bg_color = Color(0.1, 0.25, 0.12, 0.95)
	tab_panel.set_corner_radius_all(12)
	tab_panel.corner_radius_top_left = 0
	tab_panel.set_content_margin_all(14)
	th.set_stylebox("tab_selected", "TabContainer", tab_sel)
	th.set_stylebox("tab_unselected", "TabContainer", tab_un)
	th.set_stylebox("tab_hovered", "TabContainer", tab_un)
	th.set_stylebox("panel", "TabContainer", tab_panel)
	th.set_font("font", "TabContainer", font_bold)
	th.set_color("font_selected_color", "TabContainer", Color(1, 0.85, 0.35))
	th.set_color("font_unselected_color", "TabContainer", Color(0.8, 0.85, 0.75))
	th.set_color("font_hovered_color", "TabContainer", Color(1, 1, 0.9))
	# Schieberegler
	var sl := StyleBoxFlat.new()
	sl.bg_color = Color(0, 0, 0, 0.45)
	sl.set_corner_radius_all(6)
	sl.content_margin_top = 4
	sl.content_margin_bottom = 4
	var slf: StyleBoxFlat = sl.duplicate()
	slf.bg_color = Color(1, 0.72, 0.2)
	th.set_stylebox("slider", "HSlider", sl)
	th.set_stylebox("grabber_area", "HSlider", slf)
	th.set_stylebox("grabber_area_highlight", "HSlider", slf)
	var knob := GradientTexture2D.new()
	var kg := Gradient.new()
	kg.set_color(0, Color(1, 0.95, 0.8))
	kg.set_color(1, Color(1, 0.95, 0.8, 0))
	kg.add_point(0.7, Color(1, 0.9, 0.6))
	knob.gradient = kg
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.5, 0.5)
	knob.fill_to = Vector2(1.0, 0.5)
	knob.width = 26
	knob.height = 26
	th.set_icon("grabber", "HSlider", knob)
	th.set_icon("grabber_highlight", "HSlider", knob)
	# Rollbalken
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.75, 0.25, 0.7)
	sb.set_corner_radius_all(6)
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(0, 0, 0, 0.25)
	sbg.set_corner_radius_all(6)
	th.set_stylebox("grabber", "VScrollBar", sb)
	th.set_stylebox("grabber_highlight", "VScrollBar", sb)
	th.set_stylebox("grabber_pressed", "VScrollBar", sb)
	th.set_stylebox("scroll", "VScrollBar", sbg)
	var tip := _panel_style(0.95)
	tip.set_content_margin_all(8)
	th.set_stylebox("panel", "TooltipPanel", tip)
	th.set_color("font_outline_color", "Label", Color(0.04, 0.09, 0.04))
	th.set_constant("outline_size", "Label", 6)
	_ui_kit_theme(th)
	return th


## Menue: Kamera vor dem Lagerfeuer, deine Figur winkt
func _build_menu_scene() -> void:
	var d := FIRE_POS + Vector3(2.0, 0, 5.0)
	menu_cam = Camera3D.new()
	add_child(menu_cam)
	menu_cam.position = d + Vector3(-2.4, 1.55, 4.4)
	menu_cam.look_at(d + Vector3(-1.5, 1.05, 0), Vector3.UP)
	menu_cam.fov = 55.0
	menu_cam.current = true
	menu_dummy = Player.new()
	menu_dummy.main = self
	menu_dummy.peer_id = -7
	menu_dummy.position = d
	add_child(menu_dummy)
	menu_dummy._apply_skin(skin_pick.selected)
	menu_dummy.player_name = name_edit.text
	menu_dummy.model.rotation.y = atan2(-(menu_cam.position.x - d.x), -(menu_cam.position.z - d.z))
	day_time = 0.68  # warmes Abendlicht im Menue


func _animate_menu(delta: float) -> void:
	if in_game or not is_instance_valid(menu_dummy):
		return
	var t := Time.get_ticks_msec() / 1000.0
	menu_dummy.name_label.text = ("Player 1" if SPRACHE.englisch_an else "Spieler 1") if cfg.streamer else menu_dummy.player_name  # beim Tippen kennt SPRACHE den Namen noch nicht
	var v: Vector3 = menu_cam.global_position - menu_dummy.global_position
	menu_dummy.model.rotation.y = atan2(-v.x, -v.z)
	menu_dummy.arm_r.rotation = Vector3(0, 0, 2.5 + sin(t * 7.0) * 0.45)
	menu_dummy.model.position.y = absf(sin(t * 2.0)) * 0.05
	menu_cam.h_offset = sin(t * 0.25) * 0.15
	menu_cam.v_offset = sin(t * 0.33) * 0.06


func _lbl(parent: Node, size := 19, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if size >= 22 and font_bold:
		l.add_theme_font_override("font", font_bold)
	parent.add_child(l)
	return l


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = _make_theme()
	ui_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # Pixel-Art-UI bleibt knackig
	layer.add_child(ui_root)

	stats_panel = PanelContainer.new()
	stats_panel.position = Vector2(14, 14)
	stats_panel.custom_minimum_size = Vector2(0, 0)
	stats_panel.add_theme_stylebox_override("panel", hud_sb())  # Update 84 (Adrian: "GUI überhaupt nicht übersichtlich"): schlicht statt Holzrahmen
	ui_root.add_child(stats_panel)
	var sv := VBoxContainer.new()
	stats_panel.add_child(sv)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 10)
	sv.add_child(mrow)
	var coin := TextureRect.new()
	coin.texture = load("res://ui/coin.png")
	coin.custom_minimum_size = Vector2(30, 30)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mrow.add_child(coin)
	hud_coin = coin
	money_label = _lbl(mrow, 28, Color(1, 0.85, 0.3))
	var bag_row := HBoxContainer.new()
	sv.add_child(bag_row)
	var bag_ic := TextureRect.new()
	bag_ic.texture = load("res://ui/bag.png")
	bag_ic.custom_minimum_size = Vector2(24, 24)
	bag_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bag_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bag_row.add_child(bag_ic)
	bag_bar = ProgressBar.new()
	bag_bar.custom_minimum_size = Vector2(190, 22)
	bag_bar.show_percentage = false
	bag_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.75, 0.48, 0.2)
	fill.set_corner_radius_all(8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(8)
	fill.set_corner_radius_all(4)
	bg.set_corner_radius_all(4)
	bag_bar.add_theme_stylebox_override("fill", fill)
	bag_bar.add_theme_stylebox_override("background", bg)
	bag_bar.custom_minimum_size = Vector2(150, 10)
	bag_row.add_theme_constant_override("separation", 8)
	bag_row.add_child(bag_bar)
	bag_lbl = _lbl(bag_row, 15, Color(0.95, 0.85, 0.7))
	var xp_row := HBoxContainer.new()
	sv.add_child(xp_row)
	var shield := TextureRect.new()
	shield.texture = load("res://ui/shield.png")
	shield.custom_minimum_size = Vector2(24, 27)
	shield.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	xp_row.add_child(shield)
	xp_label = _lbl(shield, 12, Color.WHITE)
	xp_label.add_theme_font_override("font", font_bold)
	xp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	xp_label.offset_bottom = -4
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(190, 14)
	xp_bar.show_percentage = false
	xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var xfill := StyleBoxFlat.new()
	xfill.bg_color = Color(0.35, 0.8, 1.0)
	xfill.set_corner_radius_all(6)
	xfill.set_corner_radius_all(4)
	var xbg := StyleBoxFlat.new()
	xbg.bg_color = Color(0, 0, 0, 0.5)
	xbg.set_corner_radius_all(4)
	xp_bar.add_theme_stylebox_override("fill", xfill)
	xp_bar.add_theme_stylebox_override("background", xbg)
	xp_bar.custom_minimum_size = Vector2(150, 8)
	xp_row.add_theme_constant_override("separation", 8)
	xp_row.add_child(xp_bar)
	hud = _lbl(sv, 14, Color(0.85, 0.95, 0.8))
	hud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.custom_minimum_size.x = 210

	info_label = _lbl(ui_root, 14, Color(0.92, 0.97, 0.88))  # kleine Ecke oben rechts: Spieler + FPS
	info_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	info_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	info_label.offset_right = -16
	info_label.offset_top = 12
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info_label.modulate.a = 0.8

	combo_label = _lbl(ui_root, 30, Color(1, 0.75, 0.2))  # COMBO-Zaehler rechts neben dem Fadenkreuz
	combo_label.add_theme_font_override("font", font_bold)
	combo_label.add_theme_color_override("font_outline_color", Color(0.25, 0.1, 0.0))
	combo_label.add_theme_constant_override("outline_size", 8)
	combo_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	combo_label.position += Vector2(90, -40)
	combo_label.visible = false

	msg_panel = PanelContainer.new()
	msg_panel.add_theme_stylebox_override("panel", _panel_style(0.55))
	msg_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	msg_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	msg_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	msg_panel.offset_bottom = -110
	msg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(msg_panel)
	msg_label = _lbl(msg_panel, 20)
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_panel.visible = false
	meld.name = "Meldungen"
	meld.main = self
	add_child(meld)
	aim_label = _lbl(ui_root, 19, Color(1, 0.96, 0.85))
	aim_label.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.02))
	aim_label.add_theme_constant_override("outline_size", 7)
	aim_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	aim_label.offset_left = -360
	aim_label.offset_right = 360
	aim_label.offset_top = 26
	aim_label.offset_bottom = 90
	aim_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	prompt_label = _lbl(ui_root, 26, Color(1, 0.9, 0.4))
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	prompt_label.offset_top = 12  # Feinschliff 79: nicht hinter Lumis Dialog
	prompt_label.offset_left = -400
	prompt_label.offset_right = 400
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	hotbar = preload("res://hotbar.gd").new()
	hotbar.name = "Hotbar"
	hotbar.main = self
	add_child(hotbar)
	hotbar.bauen()

	# Ziel-Anzeige oben in der Mitte: immer nur EIN naechstes Ziel
	goal_panel = PanelContainer.new()
	goal_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	goal_panel.offset_top = 40
	goal_panel.offset_left = -220
	goal_panel.offset_right = 220
	goal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())  # Update 84: kein Kasten, nur Text + duenner Balken
	ui_root.add_child(goal_panel)
	goal_panel.visible = false  # Update 84: das Ziel steht jetzt rechts bei den Aufgaben (hud2.gd)
	var gv := VBoxContainer.new()
	goal_panel.add_child(gv)
	goal_label = _lbl(gv, 16, Color(1, 0.9, 0.55))
	goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	goal_label.add_theme_constant_override("outline_size", 6)
	goal_bar = ProgressBar.new()
	goal_bar.custom_minimum_size = Vector2(480, 16)
	goal_bar.show_percentage = false
	var gfill := StyleBoxFlat.new()
	gfill.bg_color = Color(0.45, 0.85, 0.3)
	gfill.set_corner_radius_all(3)
	var gbg := StyleBoxFlat.new()
	gbg.bg_color = Color(0, 0, 0, 0.45)
	gbg.set_corner_radius_all(3)
	goal_bar.add_theme_stylebox_override("fill", gfill)
	goal_bar.add_theme_stylebox_override("background", gbg)
	goal_bar.custom_minimum_size = Vector2(360, 6)
	goal_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gv.add_child(goal_bar)
	_build_compass()

	crosshair = _lbl(ui_root, 30)
	crosshair.text = "+"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	if mobile:
		_touch_bauen.call_deferred()

	# Fenster fuer Inventar und Gebaeude
	overlay_layer = Control.new()  # v17: eigene Ebene mit Abdunklung, damit das HUD dahinter nicht ablenkt
	overlay_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_layer.visible = false
	ui_root.add_child(overlay_layer)
	# Update 86 (Adrian: alle Fenster neu): das Fenster ist ein Blatt am rechten Rand im Stil der neuen Anzeige.
	# Links bleibt die Welt sichtbar (die Station, an der man steht), nur nach rechts hin abgedunkelt.
	var dim := TextureRect.new()
	var dg := GradientTexture2D.new()
	var dgr := Gradient.new()
	dgr.set_color(0, Color(0.02, 0.04, 0.02, 0.15))
	dgr.set_color(1, Color(0.02, 0.04, 0.02, 0.8))
	dgr.add_point(0.45, Color(0.02, 0.04, 0.02, 0.3))
	dg.gradient = dgr
	dg.fill_to = Vector2(1, 0)
	dim.texture = dg
	dim.stretch_mode = TextureRect.STRETCH_SCALE
	randlos(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)
	var orow := HBoxContainer.new()
	orow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	orow.offset_right = -18
	orow.offset_top = meld.STREIFEN  # dort stehen Meldungen
	orow.offset_bottom = -14
	orow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_layer.add_child(orow)
	var osp := Control.new()
	osp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	osp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orow.add_child(osp)
	var oc := CenterContainer.new()
	oc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orow.add_child(oc)
	overlay = PanelContainer.new()
	overlay.custom_minimum_size = Vector2(640, 0)
	oc.add_child(overlay)
	oc.sort_children.connect(func():  # Update 147: jeder neue Aufbau setzte das Fenster kurz auf klein zurück, es sprang zwischen klein und groß
		if guistil:
			overlay.scale = Vector2.ONE * guistil.groesse())
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 8)
	overlay.add_child(ov)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	ov.add_child(head)
	overlay_icon = TextureRect.new()
	overlay_icon.custom_minimum_size = Vector2(72, 72)
	overlay_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(overlay_icon)
	var ban := PanelContainer.new()
	ban.add_theme_stylebox_override("panel", ui_sb("banner", Vector4(36, 6, 36, 12), Vector4(44, 4, 44, 14)))
	ban.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(ban)
	overlay_title = _lbl(ban, 30, Color(1, 0.97, 0.9))
	overlay_title.add_theme_font_override("font", font_bold)
	overlay_title.add_theme_color_override("font_outline_color", Color(0.3, 0.05, 0.02))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	overlay_money = HBoxContainer.new()
	overlay_money.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(overlay_money)
	var mc := TextureRect.new()
	mc.texture = load("res://ui/coin.png")
	mc.custom_minimum_size = Vector2(36, 36)
	mc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay_money.add_child(mc)
	overlay_money_lbl = _lbl(overlay_money, 24, Color(1, 0.85, 0.3))
	overlay_money_lbl.add_theme_font_override("font", font_bold)
	var xb := Button.new()  # Update 86: schlichtes X passend zum Fenster-Blatt
	xb.text = "✕"
	xb.theme_type_variation = "GhostButton"
	xb.custom_minimum_size = Vector2(46, 46)
	xb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xb.pressed.connect(func(): open_overlay(""))
	xb.mouse_entered.connect(func(): xb.modulate = Color(1.3, 1.2, 1.2))
	xb.mouse_exited.connect(func(): xb.modulate = Color.WHITE)
	head.add_child(xb)
	overlay_help = _lbl(ov, 18, Color(1, 0.9, 0.62))  # v17: ein Satz "Was mache ich hier?"
	overlay_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay_help.custom_minimum_size = Vector2(580, 0)
	overlay_scroll = ScrollContainer.new()  # lange Fenster (Inventar) scrollen statt aus dem Bild zu ragen
	overlay_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ov.add_child(overlay_scroll)
	overlay_body = VBoxContainer.new()
	overlay_body.add_theme_constant_override("separation", 8)
	overlay_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay_scroll.add_child(overlay_body)
	var foot := _lbl(ov, 16, Color(0.85, 0.85, 0.78))
	foot.text = "Schließen:  Zurück" if mobile else "Schließen:  Esc  oder  [E]"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot.visible = not mobile  # der Zurück-Knopf steht daneben
	overlay.visible = false

	for c in [stats_panel, info_label, crosshair, prompt_label, goal_panel]:
		c.visible = false
	stats_panel.set_meta("game_ui", [stats_panel, info_label, crosshair, prompt_label])

	# Hauptmenue: links das Menue, rechts winkt deine Figur vor dem Camp
	var menu_bg := Control.new()
	menu_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(menu_bg)
	menu = menu_bg
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gg := Gradient.new()
	gg.set_color(0, Color(0.05, 0.05, 0.03, 0.78))
	gg.set_color(1, Color(0.05, 0.05, 0.03, 0.0))
	gg.add_point(0.3, Color(0.05, 0.05, 0.03, 0.5))
	gt.gradient = gg
	gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	randlos(shade)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_bg.add_child(shade)
	einladen = preload("res://einladen.gd").new()
	einladen.name = "Einladen"
	einladen.main = self
	add_child(einladen)
	netzwelt = preload("res://netzwelt.gd").new()  # Update 158
	netzwelt.name = "Netzwelt"
	netzwelt.main = self
	add_child(netzwelt)
	startmenu = preload("res://startmenu.gd").new()  # Update 139
	startmenu.name = "StartMenu"
	startmenu.main = self
	add_child(startmenu)
	startmenu.bauen(menu_bg)
	lan_in = PacketPeerUDP.new()
	if lan_in.bind(LAN_PORT, "0.0.0.0") != OK:
		lan_in = null  # Port belegt (z. B. zweites Spiel auf demselben PC): dann ohne Liste
	_build_menu_scene()
	if OS.get_cmdline_user_args().is_empty():
		if not Engine.has_meta("update_checked"):
			Engine.set_meta("update_checked", true)
			_check_update.call_deferred()
		var ut := Timer.new()  # Update 88: im Spiel alle 5 Minuten nach neuen Versionen schauen
		ut.wait_time = 300.0
		ut.autostart = true
		ut.timeout.connect(func():
			if in_game and not update_laeuft:
				_check_update(false))
		add_child(ut)


func _slot_path(i: int) -> String:
	return SAVE_PATH if i == 0 else "user://spielstand%d.json" % (i + 1)


func _pick_slot(i: int) -> void:
	save_path = _slot_path(i)
	Engine.set_meta("slot", i)


func _set_game_ui(on: bool) -> void:
	for c in stats_panel.get_meta("game_ui"):
		c.visible = on


func notify_local(text: String) -> void:
	if not messages.is_empty() and messages.back()[0] == text and Time.get_ticks_msec() - int(messages.back()[1]) < 4000:
		return  # Update 65: ruhigere Anzeige, gleiche Meldung nicht doppelt
	if meld.aufheben(text, [text]) or meld.genug(text):
		return
	if komfort:
		komfort.vorlesen(text)  # Update 70
	messages.append([text, Time.get_ticks_msec()])
	if messages.size() > 5:
		messages.pop_front()
	meld.klein(text)


var meld: Node = preload("res://meldungen.gd").new()  # Update 158: eine Bühne für alle Meldungen


## gewollt: selbst aufs Hauptmenü getippt; sonst zeigt die Freunde-Tafel den Grund groß
func _show_menu(msg: String, gewollt := false) -> void:
	if netzwelt.geht_gerade:
		return  # die Welt geht noch an die Gäste
	print("Menü: ", msg)
	Engine.set_meta("menu_freunde", not gewollt and not (in_game and multiplayer.multiplayer_peer and multiplayer.is_server()))
	if not await netzwelt.geht() and in_game and multiplayer.multiplayer_peer and multiplayer.is_server():
		save_game()
	in_game = false
	multiplayer.multiplayer_peer = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Engine.set_meta("menu_msg", msg)
	Engine.set_meta("last_skin", skin_pick.selected)
	get_tree().reload_current_scene.call_deferred()  # frisch aufbauen, damit kein alter Zustand bleibt


## Inventar- oder Gebaeudefenster oeffnen ("" schliesst)
## Diese Arten zeigen kein Fenster-Blatt, ihr Modul malt selbst (Axt, Rucksack, Buch vor den Augen, Holztafel)
const OHNE_BLATT := ["juwel", "rucksack3d", "tippbuch", "holztafel"]


func open_overlay(kind: String) -> void:
	var was := overlay_kind
	overlay_kind = kind
	overlay.visible = kind != ""
	overlay_layer.visible = kind != ""
	if guistil:  # Update 107: Holz-Stil fürs alte Fenster-Blatt
		guistil.fenster(kind)
	if karte:  # Update 88: grosse Weltkarte statt Seitenblatt
		var gross: bool = kind == "weltkarte"
		karte.zeigen(gross)
		if gross:
			overlay.visible = false
			overlay_layer.visible = false
	if kind in OHNE_BLATT:  # Update 101/104/108: nur die Axt / der Rucksack vor den Augen, kein Blatt
		overlay.visible = false
		overlay_layer.visible = false
	if upgf:  # Update 105: Upgrade-Orte bekommen das Fenster neben dem Ding statt des Blatts
		if kind == "":
			upgf.mehr = false
		if upgf.hat(kind):
			overlay.visible = false
			overlay_layer.visible = false
			upgf.oeffnen(kind, upgf.anker_fuer(kind))
	if kind != "" and was == "" and not kind in OHNE_BLATT and not (upgf and upgf.hat(kind)):  # Fenster schwingt wie ein Schild herein
		play_sfx("pop", null, -6.0, 0.8)
		overlay.pivot_offset = Vector2(overlay.size.x, overlay.size.y * 0.5)  # Update 86: schiebt sich von rechts herein
		var gr: float = guistil.groesse() if guistil else menu_s()
		overlay.scale = Vector2.ONE * 0.94 * gr
		overlay.rotation = 0.0
		overlay.modulate.a = 0.0
		var tw := overlay.create_tween().set_parallel().set_ignore_time_scale()  # läuft auch in der Pause
		tw.tween_property(overlay, "scale", Vector2.ONE * gr, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(overlay, "modulate:a", 1.0, 0.15)
	overlay_layer.move_to_front()
	if kind != "" and was == "" and station_pos.has(kind) and local_player and not (schrank and schrank.aktiv):
		# Update 87 (Testlauf): die Kamera dreht sich zur Station, sie steht dann links neben dem Fenster-Blatt
		var sp: Vector3 = station_pos[kind]
		if _flat(sp).distance_to(_flat(local_player.global_position)) < 25.0:
			var ziel := _yaw_to(local_player.global_position, sp) - (0.75 if breitbild() else 0.42)
			var y0: float = local_player.yaw
			var tw2 := create_tween()
			tw2.tween_method(func(x: float): local_player.yaw = x, y0, y0 + wrapf(ziel - y0, -PI, PI), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if kind != "" and build_mode:
		build_mode = false
		_set_ghost("")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if kind != "" or not in_game or mobile else Input.MOUSE_MODE_CAPTURED
	_fill_overlay()
	if seele and kind != "" and kind != was:
		seele.appear(kind)
		if menues:
			menues.stil(kind)  # Update 65: jede Station ihr Ton


func _row(parent: Node) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	parent.add_child(h)
	return h


## Update 39: Knoepfe loesen schon beim Druecken aus (nicht erst beim Loslassen), damit kein Klick verloren geht
func _on_node_added(n: Node) -> void:
	if mobile and n is Node3D:
		perf_neu.append(n)
		if n is OmniLight3D:
			formen_handy.lampen.append(n)
	elif mobile and n is SubViewport:
		HANDYFORMEN.ansicht.call_deferred(n)
	if n is Button and not (n is CheckBox or n is CheckButton or n is OptionButton or n is MenuButton or n is ColorPickerButton):
		n.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		if seele:
			seele.juice(n)
	elif n is Label3D and schrift:
		schrift.neu(n)
	elif (n is Label or n is RichTextLabel or n is LineEdit) and n.texture_filter == CanvasItem.TEXTURE_FILTER_PARENT_NODE:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # sonst weiße Striche neben den Buchstaben, wenn das Bild krumm vergrößert ist
	elif n is MultiMeshInstance3D:
		_vielfach_leeren.call_deferred(n)
	if mobile and (n is BaseButton or n is LineEdit or n is Slider):
		_fingergross.call_deferred(n)
	if mobile and (n is BaseButton or n is LineEdit or n is PanelContainer or n is Panel):
		_wischbar.call_deferred(n)


## Ein neues MultiMesh, in das noch niemand etwas geschrieben hat, zeigt auf manchen Grafikkarten (Handy) alten Müll aus dem
## Speicher: riesige Flächen quer durchs Bild. Godot lädt in Blöcken zu 512 hoch, darum jeden Block einmal anfassen.
func _vielfach_leeren(n) -> void:
	var mm: MultiMesh = n.multimesh if is_instance_valid(n) else null
	if mm == null or mm.transform_format != MultiMesh.TRANSFORM_3D:
		return
	for i in range(0, mm.instance_count, 512):
		mm.set_instance_transform(i, mm.get_instance_transform(i))


const FINGER := 96.0         # 9 mm: das Bild ist am Handy 690 hoch und etwa 65 mm (ui_faktor_handy)
const FINGER_ENG := 80.0     # 7,5 mm: Reiter und Leisten, wo sonst nicht alles aufs Bild passt (steht als Meta "finger" am Knopf)

## Handy: jeder Knopf in einem Fenster ist groß genug für einen Finger. Kommt nach dem Aufbau, sonst überschreibt der ihn
func _fingergross(n) -> void:
	if is_instance_valid(n) and n.is_inside_tree():
		var g: float = n.get_meta("finger", FINGER)
		n.custom_minimum_size = n.custom_minimum_size.max(Vector2(g if n is BaseButton else 0.0, g))


## Handy: große Knöpfe und Karten füllen das Fenster. Wer darüber wischt, rollt die Liste und drückt nichts.
## Dafür reicht jede Fläche den Wisch bis zur Liste durch, und der Knopf drückt erst beim Loslassen
func _wischbar(n) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	var weg: Array = []
	var p: Node = n
	while p is Control and not (p is ScrollContainer and p.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED):
		weg.append(p)
		p = p.get_parent()
	if not p is ScrollContainer:
		return
	p.scroll_deadzone = 20
	if n is BaseButton:
		n.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	for c in weg:
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			c.mouse_filter = Control.MOUSE_FILTER_PASS


func _btn(parent: Node, text: String, enabled: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(130, 0)
	b.pressed.connect(cb)
	b.pressed.connect(func():
		last_click_ms = Time.get_ticks_msec()  # auch mit Tastatur oder Controller gedrückt
		play_sfx("pop", null, -8.0, 1.3))
	parent.add_child(b)
	return b


## Fenster bei der nächsten ruhigen Gelegenheit neu füllen (nicht mitten im Zielen auf einen Knopf)
func overlay_auffrischen() -> void:
	overlay_acc = 99.0


func _overlay_ruhig() -> bool:
	var jetzt := Time.get_ticks_msec()
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or jetzt - last_click_ms < 700 or jetzt - maus_ms < 450:
		return false
	var h := get_viewport().gui_get_hovered_control()
	var im_fenster: bool = h != null and (overlay.is_ancestor_of(h) or (upgf != null and upgf.panel != null and upgf.panel.is_ancestor_of(h)))  # Update 105
	return not (im_fenster and (h is BaseButton or h is Range or h is LineEdit))


func _fill_overlay() -> void:
	fen_takt.beginnt()
	var scroll_y := overlay_scroll.scroll_vertical if overlay_scroll else 0
	overlay_help.text = ""
	_fill_overlay_inner()
	if overlay_scroll and scroll_y > 0:
		(func(): overlay_scroll.scroll_vertical = scroll_y).call_deferred()  # beim Auffrischen nicht nach oben springen
	if overlay_kind == "" or overlay_kind in OHNE_BLATT or (upgf and upgf.hat(overlay_kind)):
		return
	var parts := overlay_title.text.split("      ", false)  # "TITEL      Team-Geld: X" -> Banner + Muenz-Anzeige
	overlay_title.text = parts[0].strip_edges()
	overlay_money.visible = overlay_kind not in ["einstellungen", "inventar", "ruckel", "handytest"]
	if overlay_money.get_parent() is PanelContainer:  # sein Schild mit (guistil.gd)
		overlay_money.get_parent().visible = overlay_money.visible
	overlay_money_lbl.text = fmt(money)
	if overlay_kind != "ort7":  # die Orte setzen Bild und Satz selbst (ort7.gd kopf)
		var ic: String = OVERLAY_ICONS.get(overlay_kind, "st_" + overlay_kind)
		if overlay_kind == "inventar":  # jede Seite zeigt ihr eigenes Bild
			ic = ["f_rucksack", "f_stern", "auftrag", "f_buch"][inv_tab]
		overlay_icon.texture = icon_tex(ic)
		overlay_icon.visible = overlay_icon.texture != null
		if OVERLAY_HELP.has(overlay_kind):  # sonst bleibt der Satz stehen, den das Fenster selbst gesetzt hat (zielmodul.kopf)
			overlay_help.text = OVERLAY_HELP[overlay_kind]
	overlay_help.visible = overlay_help.text != ""
	if guistil:
		guistil.glaetten(overlay_body)
	_parch_text(overlay_body, false)
	_fit_overlay.call_deferred()


## v17: Schrift auf Pergament-Karten ohne dunklen Rand (der machte dunkle Schrift unlesbar)
func _parch_text(n: Node, on_card: bool) -> void:
	for c in n.get_children():
		var card: bool = on_card or c.has_meta("parch")
		if card and c is Label and c.get_theme_constant("outline_size") <= 6:
			c.add_theme_constant_override("outline_size", 0)
		_parch_text(c, card)


func _fit_overlay() -> void:
	if guistil:
		guistil.spalten_einpassen()
	var ms := overlay_body.get_combined_minimum_size()
	var g: float = guistil.anpassen() if guistil else menu_s()
	var rest: float = overlay.get_combined_minimum_size().y - overlay_scroll.get_combined_minimum_size().y  # Kopf, Hilfe-Satz, Rahmen
	overlay_scroll.custom_minimum_size = Vector2(ms.x + 24.0, minf(ms.y, (ui_root.size.y - meld.STREIFEN - 18.0) / g - rest))
	if absf(overlay.scale.x - g) > 0.01 and overlay.modulate.a > 0.99:  # Bildschirm-Größe hat sich geändert
		overlay.scale = Vector2.ONE * g
	overlay.pivot_offset = Vector2(overlay.size.x, overlay.size.y * 0.5)
	# Breitbild: ganz rechts außen müsste man den Kopf drehen, dort steht das Fenster in der Mitte
	(overlay.get_parent().get_parent() as Control).offset_right = -(ui_root.size.x - overlay.get_combined_minimum_size().x * g) * 0.5 if breitbild() else -18.0


func breitbild() -> bool:
	return ui_root.size.x > ui_root.size.y * 1.95


## Einstellung "Fenster-Größe": nur die Menü-Fenster, unabhängig von der Schrift im HUD
func menu_s() -> float:
	return clampf(float(cfg.get("menu", 1.0)), 0.7, 1.5)


## Update 39: das Ende. Nach dem Mega-Baum gibt es eine richtige Abschluss-Seite und dann die neue Runde.
@rpc("authority", "call_local", "reliable")
func show_ende(who: String) -> void:
	ende_who = who
	if draussen.spaet.dinge[25].friedlich():  # sonst kommt die große Melodie, wenn er aufschlägt (mega_fall.gd)
		play_fanfare()
	finale.start_flight()  # Update 61: Endflug mit Abspann, danach die Ende-Seite


## Neue Runde nur mit zwei Klicks, danach werden die Freunde gefragt (frage.gd)
func _neu_starten() -> void:
	if prestige_confirm > Time.get_ticks_msec():
		prestige_confirm = 0
		req_prestige.rpc_id(1)
		open_overlay("")
	else:
		prestige_confirm = Time.get_ticks_msec() + 4000
		_fill_overlay()


func _runde_hinweis() -> void:
	if players_node.get_child_count() > 1:
		guistil.hinweis(overlay_body, "Die neue Runde beginnt erst, wenn alle Freunde Ja gesagt haben.")


func _fill_ende() -> void:
	overlay_title.text = "GESCHAFFT!"
	guistil.kachel(overlay_body, "f_pokal", guistil.GOLD, "Der Mega-Baum ist gefallen!" if not draussen.spaet.dinge[25].friedlich() else "Der Mega-Baum bleibt stehen!", "Letzter Schlag: [b]%s[/b]" % (guistil.roh(ende_who) if ende_who != "" else "ihr alle"), [], "card_max")
	var ra: GridContainer = guistil.raster(overlay_body)
	guistil.kachel(ra, "item_gold", guistil.GOLD, "Runde %d" % season, "%s Geld verdient" % fmt(season_earned), [])
	guistil.kachel(ra, "st_trophaeen", guistil.GOLD, "%d Bosse besiegt" % trophies.size(), "%d Einträge im Sammelbuch" % prog.get("book", {}).size(), [])
	var fe: Dictionary = finale.last_entry()  # Update 61: Sterne dieser Saison
	if not fe.is_empty():
		guistil.kachel(overlay_body, "f_stern", guistil.GOLD, "Eure Sterne: " + finale.star_text(int(fe.get("st", 1))), "Je ein Stern: geschafft · alle haben mitgehauen · unter %d Stunden.\nEuer Name steht jetzt auf dem Denkmal im Camp." % finale.stern_stunden(season), [])
	draussen.insel.runde.wahl(overlay_body)  # Update 166
	guistil.hinweis(overlay_body, "Axt, Rucksack, Sägemühle und Upgrades kosten dann %d Mal so viel wie in Runde 1." % RUNDE.preis(season + 1))
	var sicher := prestige_confirm > Time.get_ticks_msec()
	guistil.kachel(overlay_body, "ur_blatt", guistil.GOLD, "Neue Runde: +%d goldene Sägeblätter" % blades_now(), "Jedes Blatt bringt +10 % Geld, für immer.", [["Wirklich? Nochmal klicken!" if sicher else "Neu starten", true, _neu_starten], ["Noch bleiben", true, func(): open_overlay("")]], "card_max", -1, true)
	_runde_hinweis()


func _fill_overlay_inner() -> void:
	if funktionen:
		funktionen.sammelbuch.weg()
	for c in overlay_body.get_children():
		overlay_body.remove_child(c)  # sofort raus, sonst zaehlt die alte Groesse beim Anpassen mit
		c.queue_free()
	if overlay_kind == "" or overlay_kind in OHNE_BLATT:
		return
	if upgf and upgf.hat(overlay_kind):  # Update 105
		upgf.fuellen()
		return
	if overlay_kind in funktionen.FENSTER:  # Update 132: Bonsai, Zonen-Geschichten
		funktionen.fenster(overlay_kind, overlay_body)
		return
	if overlay_kind.begins_with("fk_"):  # Spaß-Ecke: Wetter-Wette, Wunschbrunnen, Duell, Flohmarkt, Liederbuch, Stamm-Rekorde
		funktionen.fill(overlay_kind)
		return
	if overlay_kind == "inventar":
		_fill_inventar()
		return
	if overlay_kind in ["ruckel", "handytest"]:
		var rk := VBoxContainer.new()
		rk.add_theme_constant_override("separation", 6)
		_card(overlay_body).add_child(rk)
		komfort.get(overlay_kind).karte(rk)
		return
	if overlay_kind == "einstellungen":
		_fill_settings()
		return
	if overlay_kind == "kreativ":
		kreativ.fuellen(overlay_body)
		return
	if overlay_kind == "fabrik":
		_fill_fab()
		return
	if overlay_kind.begins_with("ins_"):  # Update 166: Schiff, Winterinsel
		draussen.insel.fenster(overlay_kind, overlay_body)
		return
	if overlay_kind == "altar":
		_fill_altar()
		draussen.insel.runde.wahl(overlay_body)
		return
	if overlay_kind == "teich":
		_fill_teich()
		return
	if overlay_kind == "erfinder":
		_fill_upgrades()
		return
	if overlay_kind == "fritz":
		_fill_fritz()
		return
	if overlay_kind == "schreinerei":
		_fill_schreinerei()
		return
	if overlay_kind == "geheim":
		_fill_geheim()
		return
	if overlay_kind == "brief":
		_fill_brief()
		return
	if overlay_kind.begins_with("vb_"):  # Update 171: Schatzkarte, Opas Heft
		draussen.verborgen.fenster(overlay_kind, overlay_body)
		return
	if overlay_kind == "eckbrief":  # Update 160: Karls Brief im alten Lager
		draussen.ecken.fenster(overlay_body)
		return
	if overlay_kind.begins_with("wn_"):  # Update 168
		draussen.neu.fenster(overlay_body)
		return
	if overlay_kind == "ende":
		_fill_ende()
		return
	if overlay_kind == "koenig":
		_fill_koenig()
		return
	if overlay_kind == "wappen":
		_fill_wappen()
		return
	if overlay_kind == "auftraege":
		_fill_auftraege()
		return
	if overlay_kind == "mine":
		_fill_mine()
		return
	if overlay_kind == "zwerge":
		_fill_zwerge()
		return
	if overlay_kind == "ort7":  # neue Camp-Orte (ort7.gd): Fenster füllt der Ort selbst
		funktionen.ort_auf.fuellen()
		return
	if overlay_kind == "karten":
		gh.fill()
		return
	if overlay_kind == "frage":
		frage.fill()
		return
	if overlay_kind == "puzzle":
		werkstatt.fill()
		return
	if overlay_kind == "aexte":
		aexte.fill()
		return
	if overlay_kind == "beute":
		beute.fill()
		return
	if overlay_kind == "denkmal":
		finale.fill()
		return
	if overlay_kind == "tierhaus":
		tiere.fill()
		return
	if overlay_kind == "opa":
		geschichten.fill_opa()
		return
	if overlay_kind == "bild":
		geschichten.fill_bild()
		return
	if overlay_kind == "sterne":
		geschichten.fill_sterne()
		return
	if overlay_kind == "look":
		look.fill()
		return
	if overlay_kind == "haendler":
		feste.fill_haendler()
		return
	if overlay_kind == "schnitzen":
		feste.fill_schnitzen()
		return
	if overlay_kind in ["bruni", "fiete"]:
		minen2.fill(overlay_kind)
		return
	if overlay_kind == "tagebuch":
		guistil.reiter(overlay_body, TB_TABS, tb_tab, func(i: int):
			tb_tab = i
			_fill_overlay())
		overlay_title.text = str(TB_TABS[tb_tab]).to_upper()
		match tb_tab:  # Update 162: das Buch zeigt jetzt alles, was ihr geschafft habt
			0:
				funktionen.rueckkehr.heute_kachel(overlay_body)
			1:
				funktionen.kapitel.inhalt(overlay_body)
			2:
				_fill_erfolge()
				funktionen.lustig.inhalt(overlay_body)
			3:
				funktionen.rueckkehr.inhalt(overlay_body)
			4:
				funktionen.momente.inhalt(overlay_body)
			_:
				_fill_tagebuch()
		return
	if overlay_kind == "weltkarte":
		_fill_weltkarte()
		return
	if overlay_kind == "team":
		_fill_team()
		return
	var b: Dictionary = BUILDINGS.get(overlay_kind, {"name": "Weg"})
	overlay_title.text = b.name.to_upper()
	match overlay_kind:
		"truhe":
			_fill_truhe()
		"werkbank":
			_fill_werkbank()
		"portal":
			_fill_portal()
		"schmiede":
			_fill_schmiede()
		"rucksack":
			if not _cap_note("Rucksack", bag_level):
				_shop_row("Rucksack Stufe %d / %d" % [bag_level + 1, up_cap()], "Platz %d → %d Holz" % [bag_cap(), bag_cap() + 2], bag_price(), "bag")
		"muehle":
			if not _cap_note("Sägemühle", mill_level):
				_shop_row("Sägemühle Stufe %d / %d" % [mill_level + 1, up_cap()], "Holzpreis x%.2f → x%.2f" % [mill_mult(), mill_mult_at(mill_level + 1)], mill_price(), "mill")
			if unlocked_zone >= 2:
				_fill_market(overlay_body)
		"hafen":
			_fill_hafen()
		"garage":
			_fill_garage()
		"huette":
			hmarkt.fill_kopf(overlay_body)
			_fill_helfer_team()
		"weg":
			if unlocked_zone < MAX_ZONE:
				var nz := unlocked_zone + 1
				_shop_row("Zone %d: %s" % [nz, ZONES[nz].name], "Neue Holzart %s. Was jetzt 100 Stämme kostet, kostet dann nur noch %d." % [ZONES[nz].wood, staemme_danach(unlocked_zone)], zone_kosten(nz), "zone")
		"hain":
			if unlocked_zone < 4:
				guistil.kachel(overlay_body, "st_huette", guistil.GOLD, "Ewiger Hain", "Ab Zone 4", [], "card_off")
			else:
				_shop_row("Ewigen Hain freischalten", "Bambus wächst hier nach 40 Sekunden nach.", preis_heute(HAIN_PRICE), "hain")


func _fill_truhe() -> void:
	overlay_title.text = "HOLZLAGER"
	funktionen.lagerhaus.fenster(overlay_body)


func _fill_werkbank() -> void:
	overlay_title.text = "WERKBANK"
	var b: Dictionary = BASE_LEVELS[base_level - 1]
	if base_level < BASE_LEVELS.size():
		var nb: Dictionary = BASE_LEVELS[base_level]
		var holz: bool = wood_store >= int(nb.wood)
		guistil.kachel(overlay_body, "au_werkbank%d" % clampi(base_level + 1, 2, 5), guistil.GOLD, "Camp: %s" % nb.name,
			"Geld-Bonus %d %% → [color=#2f7a1f][b]%d %%[/b][/color]\nBauplatz %d m → [color=#2f7a1f][b]%d m[/b][/color]\nDazu [color=%s][b]%d Holz[/b][/color] aus dem Holzlager" % [int(base_bonus() * 100.0 + 0.5), int(nb.bonus * 100), int(b.radius), int(nb.radius), "#2f7a1f" if holz else "#9a3b1e", nb.wood] + helfer2.rabatt_satz(),
			[["Ausbauen", holz, func(): req_buy.rpc_id(1, "basis"), basis_preis()]], "card", base_level, true)
	else:
		guistil.kachel(overlay_body, "au_werkbank5", guistil.GOLD, "Camp: %s" % b.name, "Fertig ausgebaut: +%d %% Geld" % int(base_bonus() * 100.0 + 0.5), [], "card_max", base_level)
	guistil.leiste(overlay_body, "Basteln  ·  %d Holz im Holzlager" % wood_store)
	var ra: GridContainer = guistil.raster(overlay_body)
	for it in CRAFTS:
		var item: String = it
		var geht: bool = wood_store >= int(CRAFTS[item])
		guistil.kachel(ra, "item_" + item, guistil.GOLD, ITEMS[item].name, ITEMS[item].use, [["Basteln  %d Holz" % CRAFTS[item], geht, func(): req_craft.rpc_id(1, item)]], "card" if geht else "card_off")


func _fill_portal() -> void:
	overlay_title.text = "TELEPORTER"
	guistil.leiste(overlay_body, "Orte")
	var r: GridContainer = guistil.raster(overlay_body, 5)
	_btn(r, "Camp", true, func(): teleport_to(st_ort("portal", Vector3(0, 0, -3))))
	if hain_open:
		_btn(r, "Ewiger Hain", true, func(): teleport_to(HAIN_POS + Vector3(HAIN_HALF + 3.0, 0, 0)))
	if fab_open:
		_btn(r, "Fabrik", true, func(): teleport_to(FAB_POS + Vector3(-15, 0, 0)))
	if inseln_open():
		_btn(r, "Inseln", true, func(): teleport_to(DOCK_END + Vector3(0, 0, -2)))
	if unlocked_zone >= int(ETAGEN[0].zone):
		_btn(r, "Mine", true, func(): teleport_to(mine_door() + mine_dir() * 2.0))
	guistil.leiste(overlay_body, "Zonen")
	if unlocked_zone < 2:
		guistil.kachel(overlay_body, "tool0", guistil.GOLD, "Noch keine andere Zone offen", "Ab Zone 2 kannst du hin und her springen.", [], "card_off")
	var grid: GridContainer = guistil.raster(overlay_body, 5)
	for z in range(unlocked_zone, 1, -1):  # die neueste zuerst
		var sp: Vector3 = _truck_spots(z)[0]
		_btn(grid, "Zone %d\n%s" % [z, ZONES[z].name], true, func(): teleport_to(sp + Vector3(4.5, 0, 0)))


func _fill_schmiede() -> void:
	overlay_title.text = "SCHMIEDE"
	if tool_ziel(tool_level) >= sbau.STUFE and not sbau.fertig():  # Update 88
		guistil.kachel(overlay_body, "wz_zms", guistil.GOLD, "Als Nächstes: die KETTENSÄGE", "Die kauft man nicht, die baut man! Alle Teile kommen an die Kettensägen-Bank im Viertel Handwerk.", [], "card_max")
	elif not _cap_note("Werkzeug: " + tool_name(), tool_ziel(tool_level) - 1):  # der ganze Sprung muss in die Zone passen
		_shop_row(tool_kauf_name(), "Schaden %s → %s" % [fmt(tool_dmg()), fmt(tool_dmg_naechst())], tool_price(), "tool")
		menues.schmiede_vorschau()  # Update 65: drehende Vorschau vorher/nachher
	guistil.kachel(overlay_body, "zwerge", guistil.GOLD, "Schleifstein", "+25 % Schaden für 5 Minuten" + ("\n[color=#2f7a1f][b]Noch scharf![/b][/color]" if has_buff("scharf") else ""), [["Schärfen", true, func(): req_sharpen.rpc_id(1), sharpen_cost()]], "card", -1, true)
	guistil.kachel(overlay_body, "tool8", guistil.GOLD, "Axt-Sammlung  %d / %d" % [aexte.owned().size(), aexte.SAMMEL.size()], "Äxte selbst schmieden und in die Hand nehmen.", [["Ansehen", true, func(): open_overlay("aexte")]], "card", -1, true)
	_fill_runen()
	guistil.leiste(overlay_body, "Waffen gegen Affen (Rechtsklick)")
	for i in WEAPONS.size():
		var w: Dictionary = WEAPONS[i]
		if weapon_level == i and schmiede2.sperre("weapon") == "":
			_shop_row(w.name, "Schaden %d, trifft bis %d m weit" % [int(w.dmg), int(w.range)], preis_heute(w.price), "weapon")
		elif weapon_level == i:
			guistil.kachel(overlay_body, str(w.model).to_lower(), guistil.GOLD, w.name, schmiede2.sperre("weapon"), [], "card_off")
		elif weapon_level == i + 1:
			guistil.kachel(overlay_body, str(w.model).to_lower(), guistil.GOLD, w.name, "Gehört dir. Rechtsklick auf einen Affen!", [], "card_max")


func _fill_garage() -> void:
	overlay_title.text = "GARAGE"
	if magnet_level >= 10:
		guistil.kachel(overlay_body, "st_werkstatt", guistil.GOLD, "Holz-Magnet", "Voll ausgebaut!", [], "card_max")
	elif not _cap_note("Holz-Magnet", magnet_level):
		_shop_row("Holz-Magnet Stufe %d" % (magnet_level + 1), "Zieht Holz zu dir: %d m → %d m" % [int(magnet_r()), int(magnet_r() + 1.6)], magnet_price(), "magnet")
	if papagei_lvl() >= PARROT_MAX:
		guistil.kachel(overlay_body, "papagei", guistil.GOLD, "Papagei Paco", "Voll ausgebildet!", [], "card_max")
	elif papagei_lvl() > 0:
		_shop_row("Papagei Paco Stufe %d" % (papagei_lvl() + 1), "Holt Holz, alle %.1f s → %.1f s" % [parrot_interval(papagei_lvl()), parrot_interval(papagei_lvl() + 1)], papagei_price(), "papagei")
	else:
		_shop_row("Papagei Paco", "Holt alle %.1f s Holz für dich, bis 25 m weit." % parrot_interval(1), papagei_price(), "papagei")
	_fill_transport()


func _fill_hafen() -> void:
	overlay_title.text = "LUFTSCHIFF-LANDEPLATZ"
	if ship.is_empty():
		guistil.kachel(overlay_body, "x_schiff", Color(0.5, 0.75, 1.0), "Gerade ist kein Luftschiff da", "Es kommt alle 10 Minuten und zahlt den [b]dreifachen Preis[/b] für eine Holzart.", [], "card_off")
		return
	var rest := int(ship.left)
	var k: PanelContainer = guistil.kachel(overlay_body, "x_schiff", Color(0.5, 0.75, 1.0), "%d x %s" % [int(ship.want), ZONES[int(ship.zone)].wood], "Aus Zone %d. Komm mit dem Holz her, es wird von selbst geladen." % int(ship.zone), [], "card_max")
	guistil.balken(guistil.spalte(k), float(ship.got), float(ship.want), "%d / %d" % [int(ship.got), int(ship.want)])
	var ra: GridContainer = guistil.raster(overlay_body)
	guistil.kachel(ra, "item_gold", guistil.GOLD, "Dreifacher Preis", "Alles geliefert: Extra-Geld und eine goldene Frucht!", [])
	guistil.kachel(ra, "f_messen", guistil.GOLD, "Noch %d:%02d Minuten" % [rest / 60, rest % 60], "Dann fliegt es wieder ab.", [])


func _shop_icon(kind: String) -> String:
	if kind == "tool":
		return "tool%d" % tool_m(tool_tier() + (1 if tool_schritt(tool_level) == "Neue Axt" else 0))
	if kind == "weapon":
		return str(WEAPONS[mini(weapon_level, WEAPONS.size() - 1)].model).to_lower()
	if kind.begins_with("helfer"):
		return kind
	if kind.begins_with("ab_"):
		return kind
	return {"kapi": "st_kapi", "gleiter": "st_gleiter", "haken": "st_haken", "papagei": "papagei", "bag": "st_rucksack", "mill": "st_muehle", "magnet": "st_werkstatt", "zone": "tool0", "dorf": "st_huette", "hain": "st_huette", "fabrik": "fab_m0"}.get(kind, "")


func _shop_row(what: String, desc: String, price: float, kind: String) -> void:
	var can := money >= price
	var t: String = guistil.roh(desc).replace("->", "→")
	var pfeil := t.find("→")  # Update 39: der neue Wert grün und fett
	if pfeil >= 0:
		var ende := t.find(".", pfeil)
		while ende >= 0 and ende + 1 < t.length() and t[ende + 1] != " ":  # der Punkt in "x4.26" ist kein Satzende
			ende = t.find(".", ende + 1)
		if ende < 0:
			ende = t.length()
		t = t.left(pfeil) + "→ [color=#2f7a1f][b]" + t.substr(pfeil + 1, ende - pfeil - 1).strip_edges() + "[/b][/color]" + t.substr(ende)
	if not can:
		t += "\n[color=#9a3b1e]Es fehlen noch %s Geld[/color]" % fmt(price - money)
	var kauf := func():
		ausbau.bestellen(kind)
		req_buy.rpc_id(1, kind)
	var teuer := can and price >= money * 0.5 and price > 1000.0  # Update 65: Teures gedrueckt halten
	var k: PanelContainer = guistil.kachel(overlay_body, _shop_icon(kind), guistil.GOLD, what, t, [["Halten" if teuer else "Kaufen", can, (func(): pass) if teuer else kauf, price]], "card" if can else "card_off", -1, true)
	if teuer and menues:
		menues.hold(k.find_children("*", "Button", true, false)[0], kauf)


func _process(delta: float) -> void:
	if in_game and DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty():  # nicht bei Tests und Kontrollbildern
		if mobile:
			tempo.tick(delta, get_window().has_focus() and not is_instance_valid(menues.lade_ebene))  # auch, wenn die Welt noch aufgeräumt wird: ein langsames Handy braucht dafür Minuten
		else:
			_auto_quali(delta, get_window().has_focus())
	_maus_in_ruhe()
	_band_anim(delta)
	var ruhe: RefCounted = funktionen.bandheld.ruhe if funktionen else null
	if ruhe:  # Runde 208: solange ich in der Band spiele, kommt der Rest nur ab und zu dran
		delta = ruhe.main_dran(delta)
		if delta < 0.0:
			return
	var band_ruhe: bool = ruhe != null and ruhe.an
	price_acc += delta
	if price_acc > 1.0:
		price_acc = 0.0
		_update_price_board()
	_altar_tick(delta)
	if saw_blade:
		saw_blade.rotate_z(-delta * (30.0 if saw_busy > 0.0 else 9.0))
		saw_busy = maxf(0.0, saw_busy - delta)
	if water_wheel:
		water_wheel.rotate_x(-delta * 1.2)
	day_time = fmod(day_time + delta / DAY_SECONDS, 1.0)
	if in_game:
		_workers_visual(get_process_delta_time())
	licht_dt += delta
	if licht_dt >= (ruhe.HIMMEL_S if band_ruhe else (0.25 if int(cfg.quality) > 0 else 1.0) if mobile else 0.1) or event_flash > 0.0 or absf(day_time - licht_tag) > (0.02 if band_ruhe else 0.001):  # jede Änderung lässt den Himmel neu rechnen: nicht in jedem Bild
		_update_daylight()
		licht_dt = 0.0
	_feuer_flackern()
	if mobile and in_game and DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty():
		tempo.takten(delta)
	_parrot_visuals(delta)
	_fish_tick(delta)
	_geheim_tick(delta)
	_camp2_tick(delta)
	_rollen_tick(delta)
	_posten_tick(delta)
	_squirrels_tick(delta)
	_erf_tick(delta)
	if compass and in_game and not band_ruhe and (not mobile or Engine.get_process_frames() % 2 == 0):
		compass.queue_redraw()
	_heat_tick(delta)
	_lan_tick(delta)
	if not band_ruhe:
		_stream_chunks(delta)
		_update_bodies(delta)
	_footprints_tick()
	_update_pings()
	_animate_menu(delta)
	_animate_sloth(delta)
	_combo_tick(delta)
	_animate_fab(delta)
	_animate_ship(delta)
	if in_game and not is_night() and local_player and randf() < delta / 9.0:  # Voegel zwitschern
		play_sfx("bird", local_player.global_position + Vector3(randf_range(-25, 25), 8, randf_range(-25, 25)), -6.0, randf_range(0.8, 1.3))
	var acam := get_viewport().get_camera_3d()
	if mobile and acam:
		formen_handy.lampen_takt(acam.global_position)
	affen_bild += 1
	for m in monkeys:  # Update 129: weit weg nicht animieren, mittel nur jedes 3. Bild (75 Affen kosteten jedes Bild fast 1 ms)
		var ad: float = acam.global_position.distance_to(m.vis.global_position) if acam and is_instance_valid(m.vis) and m.vis.is_inside_tree() else 0.0
		if ad > 45.0:
			continue
		if ad > 25.0:
			m["adt"] = float(m.get("adt", 0.0)) + delta
			if (affen_bild + m.vis.get_instance_id()) % 3 != 0:
				continue
			_animate_monkey(m, m.adt)
			m.adt = 0.0
		else:
			_animate_monkey(m, delta)
	_ents_anim(delta)
	_koenig_anim(delta)
	_radio_out_tick()
	_jz_tick(delta)
	_insel_tick(delta)
	_mine_tick(delta)
	var mp := multiplayer.multiplayer_peer
	if not in_game or mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if multiplayer.is_server():
		_server_tick(delta)
	elif world_event != "":  # auch bei Gästen läuft die Zeit: davon hängt die Finsternis ab
		event_left = maxf(0.0, event_left - delta)
	_local_auto(delta)
	hud_acc += delta
	if not band_ruhe and (not mobile or hud_acc >= 0.05):  # Handy: 20-mal pro Sekunde genügt, das war ein Viertel der Skript-Zeit
		_update_hud(hud_acc)
		hud_acc = 0.0
	overlay_acc += delta
	_build_tick()
	# Update 39 (Adrian: Klicks kamen nicht oder zu spaet an): nicht mitten im Klick neu bauen und seltener
	# Adrian 18:15 (wieder): Klicks gingen verloren. Jetzt wird nie umgebaut, solange die Maus auf einem Knopf ist oder sich gerade bewegt
	if overlay_jetzt and overlay_kind != "" and overlay_kind != "einstellungen" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Time.get_ticks_msec() - last_click_ms > 120:
		overlay_jetzt = false
		overlay_acc = 0.0
		_fill_overlay()
	elif overlay_kind != "" and overlay_kind != "einstellungen" and overlay_acc > 1.0 and _overlay_ruhig():
		var sofort := overlay_acc > 50.0  # overlay_auffrischen
		overlay_acc = 0.0
		fen_takt.tick(sofort)


func _my_id() -> int:
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return 0
	return multiplayer.get_unique_id()


var hud_acc := 0.0


func _update_hud(delta: float) -> void:
	var me := _my_id()
	shown_money = lerpf(shown_money, money, minf(1.0, delta * 9.0))  # Zaehler rollt hoch
	if absf(shown_money - money) < 0.5 or absf(shown_money - money) > absf(money) * 3.0 + 1e6:
		shown_money = money
	money_label.text = fmt(shown_money)
	if hud_coin and money > hud_money_shown * 1.002 + 1.0:  # Muenze huepft bei Einnahmen
		hud_coin.pivot_offset = hud_coin.size * 0.5
		var tw := hud_coin.create_tween()
		tw.tween_property(hud_coin, "scale", Vector2(1.35, 1.35), 0.08)
		tw.tween_property(hud_coin, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	hud_money_shown = money
	bag_bar.max_value = bag_cap()
	bag_bar.value = carry.get(me, 0)
	if xp_bar:
		var lv := int(prog.get("lvl", 0))
		xp_label.text = str(lv + 1)
		xp_bar.max_value = xp_need(lv)
		xp_bar.value = float(prog.get("xp", 0.0))
	# Update 84: links oben nur noch Geld, Rucksack, Level und aktive Boni. Zone + Uhr stehen klein oben rechts.
	bag_lbl.text = "%d/%d" % [carry.get(me, 0), bag_cap()] + ("  ·  %s" % fmt(float(carry_val.get(me, 0.0)) * mill_mult() * money_mult()) if int(carry.get(me, 0)) > 0 else "")
	var t := ""
	var bonus := []
	if is_night():
		bonus.append("Nachtschicht +50%")
	if double_until > 0.0:
		bonus.append("DOPPELTES GELD!")
	for b in my_buffs:
		if has_buff(b):
			bonus.append({"speed": "Kokos-Tempo", "power": "Melonen-Kraft", "monkey": "Bananen-Schutz", "sell": "Grillfisch-Bonus", "pilz": "Pilz-Kraft", "zig": "Zigaretten-Kraft", "joint": "Joint-Glück", "zigarre": "Zigarren-Boss", "ausgeruht": "Ausgeruht", "nickerchen": "Nickerchen", "pfau": "Pfauen-Glück", "geschichte": "Opas Geschichte", "pilzring": "Pilzring-Feenkraft", "torte": "Geburtstagstorte", "brot": "Bertas Brot", "tee": "Nachtmarkt-Tee", "laune": "Lagerfeuer-Laune", "duett": "Mit der Band gespielt", "karte": "Glücks-Schwung"}.get(b, b))
	if not bonus.is_empty():
		t = ", ".join(bonus)
	hud.text = t
	hud.visible = false  # Update 84: Boni zeigt hud2.gd als Symbole
	_update_goal()
	var info := "Zone %d · %s · %s" % [unlocked_zone, ZONES[unlocked_zone].name, _clock()]
	if players_node.get_child_count() > 1:
		info += "   ·   %d Spieler" % players_node.get_child_count()
	if cfg.show_fps:
		info += "   ·   %d FPS" % Engine.get_frames_per_second()
	if mobile:  # Runde 201: auf dem kleinen Bild nur das Nötigste, dafür größer. Name der Zone und Wetter stehen auf der Karte
		info = "Zone %d · %s" % [unlocked_zone, _clock().left(5)] + ("   ·   %d FPS" % Engine.get_frames_per_second() if cfg.show_fps else "")
	if compass and compass.visible:  # neben dem Kompass zu eng: nur die Uhr
		if not mobile:
			_kompass_groesse()
		var platz := info_label.get_global_rect().end.x - compass.get_global_rect().end.x - 24.0  # ein W ganz am Rand ragt hinaus
		if info_label.get_theme_font("font").get_string_size(tr(info), HORIZONTAL_ALIGNMENT_LEFT, -1, info_label.get_theme_font_size("font_size")).x > platz:
			info = _clock()
	info_label.text = info
	aim_label.text = aim_text if not build_mode else ""
	aim_label.visible = in_game and aim_label.text != "" and overlay_kind == ""
	var fgr := 19 if build_mode else 26
	if prompt_label.get_theme_font_size("font_size") != fgr:  # Update 129: nur bei Änderung (löst sonst jedes Bild eine Neuberechnung aus)
		prompt_label.add_theme_font_size_override("font_size", fgr)
	_build_bar_tick()
	ziel_takt -= delta
	if build_mode:
		prompt_label.text = build_hint()
	elif ziel_takt <= 0.0:  # Update 129: das Ziel 12x pro Sekunde suchen statt jedes Bild (war fast die Hälfte der Skript-Zeit)
		ziel_takt = ZIEL_TAKT
		var ruhe: bool = overlay_kind != "" or (schmiede2 and schmiede2.aktiv())  # beim Schmieden stört kein Hinweis
		var neu: String = "" if ruhe else interact.hinweis()
		if neu != prompt_label.text:
			prompt_label.text = neu


func _update_goal() -> void:
	if probe.zu() and probe.gesehen():
		goal_label.text = "Du hast die Probe geschafft. Spiel weiter, so lange du magst."
		goal_bar.value = 100.0
	elif unlocked_zone < MAX_ZONE:
		var nz := unlocked_zone + 1
		var price := zone_kosten(nz)
		if price <= 0.0:  # Update 117: Wächter-Zonen
			goal_label.text = ("ZIEL: Den WÄCHTER vor Zone %d fällen (Kompass: Wächter)" % nz) if waechter.blockiert(nz) else (("ZIEL: Zone %d ab Holzfäller-Level %d" % [nz, lvl_fuer_zone(nz)] if season < 2 else "ZIEL: Zone %d ab Runden-Level %d (ihr seid bei %d)" % [nz, lvl_fuer_zone(nz), weg_level()]) if lvl_fehlt(nz) > 0 else "ZIEL: Die Hecke zu Zone %d ist frei, hin und [E]!" % nz)
			goal_bar.value = 100.0 if not waechter.blockiert(nz) else 0.0
		else:
			goal_label.text = "ZIEL: Zone %d freischlagen (%s)   %s / %s" % [nz, ZONES[nz].name, fmt(money), fmt(price)]
			goal_bar.value = clampf(money / price, 0.0, 1.0) * 100.0
	else:
		var m: Dictionary = specials.get(0, {})
		goal_label.text = ("GEWONNEN!  Neue Runde am Ur-Altar (+25 goldene Sägeblätter)" if won else "ZIEL: Den MEGA-BAUM fällen!  Er ragt über den ganzen Wald.")
		goal_bar.value = (1.0 - m.hp / m.max) * 100.0 if not m.is_empty() else 100.0


func _clock() -> String:
	var mins := int(day_time * 24.0 * 60.0)
	return "%02d:%02d Uhr" % [mins / 60, mins % 60] + (draussen.klima.uhr_text() if draussen else "")  # Update 122


func has_buff(b: String) -> bool:
	return Time.get_ticks_msec() < int(my_buffs.get(b, 0))


var licht_dt := 0.0        # Zeit seit dem letzten Licht-Schritt (auch welt2.licht und zonen.licht)
var licht_tag := -1.0      # Tageszeit dabei
var licht_hell := 0.0


func _feuer_flackern() -> void:
	var flicker := 1.0 + sin(Time.get_ticks_msec() * 0.013) * 0.08 + sin(Time.get_ticks_msec() * 0.031) * 0.05
	for l in fire_lights:
		if is_instance_valid(l):
			l.light_energy = lerpf(4.0, 1.0, licht_hell) * flicker


const DUNST_HIMMEL := 0.35  # so viel Himmelsfarbe steckt im Dunst

func _update_daylight() -> void:
	licht_tag = day_time
	var sun_h := -cos(day_time * TAU)
	var day := clampf(sun_h * 2.0 + 0.5, 0.0, 1.0)
	licht_hell = day
	sun.rotation = Vector3(-lerpf(0.25, 1.2, absf(sun_h)), 0.6 + day_time * TAU, 0)
	sun.light_energy = lerpf(0.55, 1.1, day)  # Update 136: Mondlicht, nachts sieht man Wege und Häuser
	sun.light_color = Color(0.6, 0.7, 1.0).lerp(Color(1, 0.9, 0.74), day)  # Update 130 Grafik-Mix: warme Sonne
	var dusk := clampf(1.0 - absf(sun_h) * 4.0, 0.0, 1.0)  # Sonnenauf- und -untergang
	sky_res.tag = day
	if mobile:
		sky_res.zeit = Time.get_ticks_msec() * 0.001
	sky_res.sky_top_color = Color(0.05, 0.08, 0.24).lerp(Color(0.22, 0.5, 0.95), day)
	sky_res.sky_horizon_color = Color(0.18, 0.2, 0.44).lerp(Color(0.72, 0.86, 1.0), day).lerp(Color(1.0, 0.55, 0.3), dusk * 0.8)
	sun.light_color = sun.light_color.lerp(Color(1, 0.6, 0.35), dusk * 0.7)
	sky_res.ground_horizon_color = sky_res.sky_horizon_color
	sky_res.ground_bottom_color = Color(0.16, 0.22, 0.12)  # Update 130: von unten kommt wenig Licht, Unterseiten dunkler
	env_res.ambient_light_energy = lerpf(1.1, 0.6, day)
	sky_res.sky_cover_modulate = Color(1, 1, 1, clampf(1.0 - day * 1.6, 0.0, 1.0))
	if fireflies:
		fireflies.emitting = day < 0.35 and in_game
		if local_player and is_instance_valid(local_player):
			fireflies.global_position = local_player.global_position
	env_res.fog_light_color = Color(0.1, 0.13, 0.28).lerp(Color(0.8, 0.8, 0.74), day).lerp(Color(0.95, 0.6, 0.4), dusk * 0.5)  # Update 130: warmer leichter Dunst
	welt2.licht(day)  # Update 66: tiefe Zonen heller, Nebel, Finsternis, Vollmond
	zonen.licht(day)  # Update 127: Stimmung der spaeten Zonen
	draussen.wald.licht(day)  # Update 160: Sturm am Mega-Baum
	for m in [bark_shader, leaf_shader, unterholz.stoff] + zonen.blick_stoffe:
		m.set_shader_parameter("tag", day)
	Rauch.licht(day)
	campschmuck.licht(day)
	_event_visuals()
	if mobile:
		env_res.fog_light_color = env_res.fog_light_color.lerp(sky_res.sky_horizon_color, DUNST_HIMMEL)
	if is_night() != was_night:
		was_night = is_night()
		for l in get_tree().get_nodes_in_group("night_lights"):
			l.visible = was_night


# ---------------------------------------------------------------- Interaktion (E)

func _interact_target() -> Array:
	if local_player == null or not is_instance_valid(local_player):
		return []
	if interact and not interact.kette:
		return interact.suche()  # Orte, Vorrang und Blickrichtung: interact.gd
	# Rückfall für Module mit eigenem target(), die noch nicht in _blick_module() stehen
	var h2: Array = stationen.target(local_player.global_position) if stationen else []  # Update 95: Upgrade-Bretter (nur wenn man hinschaut)
	if not h2.is_empty():
		return h2
	h2 = regal.target(local_player.global_position) if regal else []  # Update 104: Rohstoff-Regal
	if not h2.is_empty():
		return h2
	h2 = holzhof.target(local_player.global_position) if holzhof else []  # Update 105: Hebel im Holzhof
	if not h2.is_empty():
		return h2
	h2 = affen.target(local_player.global_position) if affen else []  # Update 110: Affen-Stand
	if not h2.is_empty():
		return h2
	h2 = koehlerei.target(local_player.global_position) if koehlerei else []  # Update 113: Köhlerei
	if not h2.is_empty():
		return h2
	h2 = campleben.target(local_player.global_position) if campleben else []  # Update 114: Stammkunden, Lagerfeuer, Nacht
	if not h2.is_empty():
		return h2
	h2 = schmiede2.target(local_player.global_position) if schmiede2 else []  # Update 106: Amboss / Esse
	if not h2.is_empty():
		return h2
	h2 = welt6.target(local_player.global_position) if welt6 else []  # Update 115: Kisten, Erz-Bank, Baustellen, Pult/Karte/Brett
	if not h2.is_empty():
		return h2
	h2 = industrie.target(local_player.global_position) if industrie else []  # C-Liste: Fabrik-Maschinen ausbauen
	if not h2.is_empty():
		return h2
	h2 = totems.target(local_player.global_position) if totems else []  # C7: Totem schnitzen / opfern
	if not h2.is_empty():
		return h2
	h2 = spiel.target(local_player.global_position) if spiel else []  # C7: Holzfäller-Würfel
	if not h2.is_empty():
		return h2
	h2 = haus.target(local_player.global_position) if haus else []  # Update 121: eigenes Haus (Stapel, Bauschild, Möbel)
	if h2.is_empty() and forst:
		h2 = forst.target(local_player.global_position)  # Update 121: eigener Forst (pflanzen, gießen, Zaun)
	if not h2.is_empty():
		return h2
	h2 = funktionen.target(local_player.global_position) if funktionen else []  # Update 125: Museum, Taverne, Garten, Kapi-Stall, Foto-Wand
	if not h2.is_empty():
		return h2
	h2 = draussen.target(local_player.global_position) if draussen else []  # Update 122
	if not h2.is_empty():
		return h2
	h2 = bauwerk.target(local_player.global_position) if bauwerk else []  # C-Liste: Turm, Wettbewerb, Skulpturen-Park
	if not h2.is_empty():
		return h2
	h2 = meinbaum.target(local_player.global_position) if meinbaum else []  # Update 105: Upgrade-Fenster am eigenen Baum
	if not h2.is_empty():
		return h2
	h2 = werkbank2.target(local_player.global_position) if werkbank2 else []  # Update 103: Werkbank
	if not h2.is_empty():
		return h2
	h2 = tbaum.target(local_player.global_position) if tbaum else []  # Update 100: Talent-Baum
	if not h2.is_empty():
		return h2
	return []


const ZIEL_TAKT := 0.08
var affen_bild := 0
var ziel_takt := 0.0

func _interact_prompt() -> String:
	var t := _interact_target()
	if t.is_empty():
		return ""
	match t[0]:
		"teich":
			return {"": "[E] Angel auswerfen", "cast": "...", "wait": "Warte auf das rote !   (zu früh ziehen = weg)", "bite": "JETZT ZIEHEN!" if mobile else "JETZT KLICKEN!"}.get(fish_state, "")
		"tempel":
			return "[E] Tempel-Schatz öffnen" if temple_ready[t[1]] else "Tempel ist leer. Kommt später wieder."
		"auktion":
			if unlocked_zone < 2:
				return "Holz-Auktion: ab Zone 2"
			return "[E] Rucksack-Holz versteigern (Glückssache: x0.3 bis x5)"
		"rad":
			if unlocked_zone < 2:
				return "Glücksrad: ab Zone 2"
			return spiel.rad_prompt() if spiel else "[E] Glücksrad drehen (kostet %s)" % fmt(spin_cost())  # C7: Gratis-Dreh
		"weg":
			var wz := unlocked_zone + 1
			if lvl_fehlt(wz) > 0 and season >= 2:
				return runden_satz(wz)
			if lvl_fehlt(wz) > 0:  # Update 115
				return "Zone %d braucht Holzfäller-Level %d (ihr seid Level %d). Fällt weiter Bäume!" % [wz, lvl_fuer_zone(wz), int(prog.get("lvl", 0)) + 1]
			if waechter.blockiert(wz):
				return "Erst den WÄCHTER-BAUM fällen (Kompass: Wächter), dann geht die Hecke auf"
			if probe.zu():
				return "[E] Das Tor zu Zone %d ansehen" % wz
			if zone_kosten(wz) <= 0.0:
				return "[E] Hecke aufschlagen: Zone %d (der Wächter ist gefallen)" % wz
			if money < zone_kosten(wz):
				return "Hecke zu Zone %d: es fehlen noch %s   [E] Infos" % [wz, fmt(zone_kosten(wz) - money)]
			if wz == 2:
				return "[E] Hecke aufschlagen, Stück %d von %d: %s Geld" % [hecke_teil() + 1, HECKE_TEILE, fmt(zone_kosten(wz))]
			return "[E] Hecke aufschlagen: Zone %d für %s" % [wz, fmt(zone_kosten(wz))]
		"hain":
			return "[E] Ewiger Hain"
		"beet":
			return "[E] Gemüsebeet ernten"
		"ausguck":
			return "[E] Auf den Ausguck klettern"
		"glocke":
			return "[E] Essensglocke läuten"
		"brief":
			return "[E] Post lesen" + ("  (neuer Brief!)" if not letter_read else "")
		"katze":
			return "[E] %s streicheln" % t[1].name
		"fritz":
			return "[E] Fritz: Lied wünschen" + ("   (spielt: %s)" % juke.title if juke and juke.playing else "")
		"truhe":
			return ("[E] Stämme einlagern   (Holzlager %d / %d)" if carry.get(_my_id(), 0) > 0 else "[E] Holzlager ausbauen   (%d / %d)") % [wood_store, wood_cap()]
		"portal":
			return "[E] Teleporter"
		"fabrik":
			return "[E] Fabrik" if fab_open else ("[E] Fabrik-Gelände kaufen" if unlocked_zone >= FAB_ZONE else "Fabrik-Gelände: ab Zone %d" % FAB_ZONE)
		"geheim":
			return "[E] Geheime Hütte: Pflanzen und Drehtisch"
		"koenig":
			return "[E] Affen-König: Tribut und Handel"
		"floss":
			if t[1] == 1:
				return "[E] Mit dem Floß zurück zum Mega-Baum"
			return "[E] Mit dem Floß zu den Inseln" if inseln_open() else "Floß zu den Inseln: erst zum Mega-Baum"
		"turm":
			return "[E] Auf den Aussichtsturm klettern"
		"mine":
			return "[E] Förderkorb: Etage wählen" if unlocked_zone >= int(ETAGEN[0].zone) else "Mine: ab Zone %d" % int(ETAGEN[0].zone)
		"zwerge":
			return "[E] Zwergen-Schmiede: Erze verarbeiten"
		"seilbahn":
			return "[E] Seilbahn runter ins Dschungel-Dorf"
		"radio":
			return "[E] Radio: eigene Musik für alle" + ("   (läuft: %s)" % juke.radio_file.get_basename() if juke and juke.radio_file != "" else "")
		"schwert":
			return leben.prompt(t)
		"halle":
			return halle.prompt(t)
		"werk":
			return werkstatt.prompt(t)
		"denkmal":
			return "[E] Denkmal der Mega-Baum-Fäller"
		"tier":
			return tiere.prompt(t)
		"gesch":
			return geschichten.prompt(t)
		"minen2":
			return minen2.prompt(t)
		"fest":
			return feste.prompt(t)
		"waechter":
			return waechter.prompt(t)
		"dorf":
			return dorf.prompt(t)
		"hmarkt":
			return hmarkt.prompt(t)
		"schrank":
			return schrank.prompt(t)
		"sbau":
			return sbau.prompt(t)
		"kunde":
			return kunden.prompt(t)
		"stumpf":
			return welt3.prompt(t)
		"h2":
			return holz2.prompt(t)
		"w6":
			return welt6.prompt(t)
		"st":
			return stationen.prompt(t)
		"tb":
			return tbaum.prompt(t)
		"wb":
			return werkbank2.prompt(t)
		"regal":
			return regal.prompt(t)
		"hof_hebel":
			return holzhof.prompt(t)
		"affen":
			return affen.prompt(t)
		"affe_e":
			return schleichen.prompt(t)
		"koehl":
			return koehlerei.prompt(t)
		"hw4":
			return handwerk.prompt(t)
		"cl":
			return campleben.prompt(t)
		"laster":
			return laster.prompt(t)
		"beute":
			return beute.prompt(t)
		"amboss":
			return schmiede2.prompt(t)
		"ind":
			return industrie.prompt(t)
		"totem":
			return totems.prompt(t)
		"spiel":
			return spiel.prompt(t)
		"haus":
			return haus.prompt(t)
		"forst":
			return forst.prompt(t)
		"fk":
			return funktionen.prompt(t)
		"c3":
			return draussen.prompt(t)
		"bw":
			return bauwerk.prompt(t)
		"bst":
			return baustellen.prompt(t)
		"meinbaum":
			return meinbaum.prompt(t)
		"hwt":
			return hmarkt.trage_prompt(t)
		"beruf":
			return berufe.prompt(t)
		"wz2":
			return wz2.prompt(t)
		"lumi":
			return tutor.lumi_prompt() if tutor else "[E] Mit Lumi reden"  # Update 108
		"tippbuch":
			return tutor.prompt(t)
		"freund":
			return freunde.prompt(t)
		"begegnung":
			return begegnung.prompt(t)
		"bandpause":
			return "[E] Band spielen lassen" if band_pause() else "[E] Band stoppen (Ruhe bitte!)"
		"wappen":
			return "[E] Team-Wappen und Fahne ändern"
		"auftraege":
			return "[E] Auftragsbrett: Lieferungen, Stempel, Jahreszeiten-Pfad"
		"lichtung":
			return "Geheime Lichtung (schon entdeckt: +2 %% Geld)" if lichtung_found(t[1]) else "[E] Geheime Lichtung entdecken!"
		"hafen":
			return "[E] Luftschiff-Auftrag" if not ship.is_empty() else "Luftschiff-Landeplatz (das Schiff kommt alle 10 Minuten)"
		_:
			return "[E] " + BUILDINGS[t[0]].name


func _interact() -> void:
	if interact.gesperrt():  # kein Ziel (Druck wird kurz gemerkt) oder der Grund steht jetzt als Meldung da
		return
	var t: Array = interact.ziel  # genau das, was angezeigt wird
	netzwelt.ich_bin_hier(true)
	match t[0]:
		"teich":
			if fish_state == "":
				fish_start()
			else:
				fish_pull()
		"tempel":
			req_temple.rpc_id(1, t[1])
		"auktion":
			if unlocked_zone >= 2:
				req_auction.rpc_id(1)
		"rad":
			if unlocked_zone >= 2:
				if spiel.stand.da:
					spiel.stand.druecken(0)
				elif spiel.rad_prompt().begins_with("[E]"):
					req_spin.rpc_id(1)
		"weg":  # Update 89 (Adrian: Knopf an der Hecke geht nicht): direkt an der Hecke freischlagen, kein Fenster
			if unlocked_zone < MAX_ZONE and lvl_fehlt(unlocked_zone + 1) == 0 and not waechter.blockiert(unlocked_zone + 1) and money >= zone_kosten(unlocked_zone + 1):
				req_buy.rpc_id(1, "zone")
				if probe.zu():
					return
				for i in 4:
					chips(local_player.global_position + Vector3(0, 1.5, 0), ZONES[unlocked_zone + 1].leaf, 10)
				play_sfx("chop", null, 0.0, 0.8)
			else:
				open_overlay("weg")
		"beet":
			req_harvest.rpc_id(1, int(t[1]))
		"lichtung":
			if not lichtung_found(t[1]):
				req_lichtung.rpc_id(1, int(t[1]))
		"glocke":
			req_bell.rpc_id(1, int(t[1]))
		"brief":
			letter_read = true
			open_overlay("brief")
		"katze":
			_pet_cat(t[1])
			tiere.on_cat_pet()  # Update 62: Tierfreund
		"ausguck":
			var ap: Dictionary = pieces.get(t[1], {})
			if not ap.is_empty():
				local_player.global_position = Vector3(ap.pos.x, 8.4, ap.pos.z)
				local_player.velocity = Vector3.ZERO
				play_sfx("pop", null, -4.0, 0.7)
				notify_local("Was für eine Aussicht! Runter: einfach runterspringen.")
		"radio":
			fritz_tab = 1
			open_overlay("fritz")
		"bandpause":
			req_band_pause.rpc_id(1)
		"schwert":
			leben.use(t)
		"halle":
			halle.use(t)
		"werk":
			werkstatt.use(t)
		"denkmal":
			open_overlay("denkmal")
		"tier":
			tiere.use(t)
		"gesch":
			geschichten.use(t)
		"minen2":
			minen2.use(t)
		"fest":
			feste.use(t)
		"waechter":
			waechter.use(t)
		"dorf":
			dorf.use(t)
		"hmarkt":
			hmarkt.use(t)
		"schrank":
			schrank.use(t)
		"sbau":
			sbau.use(t)
		"kunde":
			kunden.use(t)
		"stumpf":
			welt3.use(t)
		"h2":
			holz2.use(t)
		"w6":
			welt6.use(t)
		"st":
			stationen.use(t)
		"tb":
			tbaum.use(t)
		"wb":
			werkbank2.use(t)
		"regal":
			regal.use(t)
		"hof_hebel":
			holzhof.use(t)
		"affen":
			affen.use(t)
		"affe_e":
			schleichen.use(t)
		"koehl":
			koehlerei.use(t)
		"hw4":
			handwerk.use(t)
		"cl":
			campleben.use(t)
		"laster":
			laster.use(t)
		"beute":
			beute.use(t)
		"amboss":
			schmiede2.use(t)
		"ind":
			industrie.use(t)
		"totem":
			totems.use(t)
		"spiel":
			spiel.use(t)
		"haus":
			haus.use(t)
		"forst":
			forst.use(t)
		"fk":
			funktionen.use(t)
		"c3":
			draussen.use(t)
		"bw":
			bauwerk.use(t)
		"bst":
			baustellen.use(t)
		"meinbaum":
			meinbaum.use(t)
		"hwt":
			hmarkt.trage_use(t)
		"beruf":
			berufe.use(t)
		"wz2":
			wz2.use(t)
		"lumi":
			lumi_talk()
		"tippbuch":
			tutor.use(t)
		"freund":
			freunde.use(t)
		"begegnung":
			begegnung.use(t)
		"floss", "turm", "seilbahn":
			_insel_use(t)
		"truhe":  # mit Stämmen: direkt reinlegen, sonst das Fenster (Update 203)
			if carry.get(_my_id(), 0) > 0:
				req_store.rpc_id(1)
				play_sfx("chop", null, -6.0, 0.8)
			else:
				open_overlay("truhe")
		_:
			open_overlay(t[0])


func spin_cost() -> float:
	return maxf(50.0, floorf(money * 0.1))


## Holz einsammeln passiert automatisch, wenn man in der Nähe ist. Verkaufen und Abgeben: kreise.gd.
func _local_auto(delta: float) -> void:
	if local_player == null or not is_instance_valid(local_player):
		return
	var me := _my_id()
	var pp := local_player.global_position
	pickup_acc -= delta
	if pickup_acc <= 0.0:
		for id in drops:
			var d: Dictionary = drops[id]
			var dd: float = d.node.global_position.distance_to(pp)
			if d.has("von") and wurf.meiner(d, dd):  # selbst geworfen: liegen lassen
				continue
			if dd < magnet_r():
				if d.type == "holz" and (carry.get(me, 0) >= bag_cap() or (holz2 and holz2.schiebe_ich())):  # Update 92: Holz kommt in die Schubkarre
					continue
				if dd > 2.0:  # Magnet: Holz fliegt erst zu dir
					d.node.global_position = d.node.global_position.lerp(pp + Vector3(0, 0.8, 0), 0.35)
					continue
				pickup_acc = 0.05
				req_pickup.rpc_id(1, id)
				break


func sell_points() -> Array:
	var pts := [station_pos.muehle]
	if holzhof and holzhof.node:  # Update 105: in den Holzhof laufen = verkaufen
		pts.append(holzhof.node.global_position)
	for z in range(2, unlocked_zone + 1):
		pts.append_array(_truck_spots(z))
	return pts


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


# ---------------------------------------------------------------- Verbindung, Codes, Netzwerk-Suche

func ip_to_code(ip: String) -> String:
	var parts := ip.split(".")
	if parts.size() != 4:
		return ""
	var n := 0
	for p in parts:
		n = n * 256 + clampi(p.to_int(), 0, 255)
	var out := ""
	for i in 7:
		out = CODE_CHARS[n % 32] + out
		n /= 32
	return out.left(3) + "-" + out.right(4)


func code_to_ip(code: String) -> String:
	var c := code.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if c.length() != 7:
		return ""
	var n := 0
	for ch in c:
		var v := CODE_CHARS.find(ch)
		if v < 0:
			return ""
		n = n * 32 + v
	return "%d.%d.%d.%d" % [(n >> 24) & 255, (n >> 16) & 255, (n >> 8) & 255, n & 255]


func code_kopieren() -> void:
	var code: String = einladen.mein_code()
	if code == "":
		notify_local("Code wird geholt ...")
		return
	DisplayServer.clipboard_set(code)
	notify_local("Code kopiert: " + code)


func _local_ips() -> PackedStringArray:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


func _lan_tick(delta: float) -> void:
	lan_acc += delta
	if lan_acc < 1.0:
		return
	lan_acc = 0.0
	var mp := multiplayer.multiplayer_peer
	if in_game and mp and multiplayer.is_server():
		if lan_out == null:
			lan_out = PacketPeerUDP.new()
			lan_out.set_broadcast_enabled(true)
			lan_out.set_dest_address("255.255.255.255", LAN_PORT)
		lan_out.put_packet(JSON.stringify({"g": "dschungelsaege", "n": my_name, "p": players_node.get_child_count(), "v": VERSION, "c": einladen.mein_code()}).to_utf8_buffer())
	if lan_in == null or in_game or not menu.visible:
		return
	while lan_in.get_available_packet_count() > 0:
		var pkt := lan_in.get_packet()
		var ip := lan_in.get_packet_ip()
		var d = JSON.parse_string(pkt.get_string_from_utf8())
		if typeof(d) == TYPE_DICTIONARY and d.get("g", "") == "dschungelsaege":
			lan_games[ip] = [SPEICHER.spieler_name(str(d.get("n", "?"))), int(d.get("p", 1)), str(d.get("c", "")).left(8), int(d.get("v", 0)), Time.get_ticks_msec()]
	for ip in lan_games.keys():
		if Time.get_ticks_msec() - int(lan_games[ip][4]) > 4000:
			lan_games.erase(ip)
	einladen.pruefen()


var oeffnet := false


func _host(load_save: bool) -> void:
	var zu167: String = probe.sperre(save_path) if load_save else ""
	if zu167 != "":
		_show_menu(zu167)
		return
	probe.welt = probe.hier
	if einladen.netz:  # dauert bis zu 3 Sekunden, ein zweiter Klick darf keine zweite Welt öffnen
		if oeffnet:
			return
		oeffnet = true
		menu_status.text = "Ich öffne deine Welt für deine Freunde ..."
		await einladen.netz.vorbereiten(PORT)
		oeffnet = false
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, 24)
	if err != OK:
		menu_status.text = "Konnte nicht hosten (läuft das Spiel schon? Port %d belegt?)" % PORT
		return
	multiplayer.multiplayer_peer = peer
	einladen.anbieten(peer)
	prog = _prog_default()
	Engine.remove_meta("saved_inv")  # Rucksäcke aus der vorher gespielten Welt
	if load_save:
		load_game()
	else:
		welten.neue_welt()
	netzwelt.welt_beginnt()
	_start_game()
	_clear_camp(false)  # Update 34: groessere Basis = gerodeter Platz rund ums Camp
	_cap_levels.call_deferred()
	_migrate_115.call_deferred()
	_ensure_auftraege.call_deferred()
	_clear_vulkan()
	_clear_koenig()
	_clear_floss()
	_clear_mine()
	holz2.start_host.call_deferred()
	stationen.migrieren.call_deferred()
	foerder.start_host.call_deferred()
	get_tree().create_timer(4.0).timeout.connect(_prog_day_check)
	upnp_status = "sucht"
	internet_ip = ""
	upnp_thread = Thread.new()
	upnp_thread.start(_upnp_work)


func _upnp_work() -> void:
	var u := UPNP.new()
	var ip := ""
	if u.discover(2000, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
		if u.add_port_mapping(PORT, PORT, "Dschungelsaege", "UDP") == UPNP.UPNP_RESULT_SUCCESS:
			ip = u.query_external_address()
	_upnp_done.call_deferred(ip, u if ip != "" else null)


func _upnp_done(ip: String, u: UPNP) -> void:
	if upnp_thread and upnp_thread.is_started():
		upnp_thread.wait_to_finish()
		upnp_thread = null
	upnp_obj = u
	internet_ip = ip if einladen.oeffentlich(ip) else ""
	upnp_status = "internet" if internet_ip != "" else "wlan"
	if in_game and einladen.mein_code() != "":
		if internet_ip != "" or einladen.netz:
			notify_local("Freunde können zu dir kommen. Dein Code: " + einladen.mein_code())
		else:
			notify_local("Freunde im selben WLAN oder in deinem Radmin-Netz können zu dir kommen. Dein Code: " + einladen.mein_code())


func _join(addr: String, port := PORT, eigen := 0) -> bool:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(addr, port, 0, 0, 0, eigen) != OK:
		return false
	multiplayer.multiplayer_peer = peer
	join_token += 1
	get_tree().create_timer(10.0).timeout.connect(_join_timeout.bind(join_token))
	return true


func _join_timeout(token: int) -> void:
	if token != join_token or in_game or netzwelt.fehlgeschlagen():
		return
	_show_menu("Ich konnte deinen Freund nicht erreichen. Prüft das: Läuft seine Welt gerade? Stimmt der Code? Hat er bei der Frage der Windows-Firewall auf Zulassen geklickt?")


func _on_connected() -> void:
	req_hello.rpc_id(1, VERSION, name_edit.text.strip_edges())
	if PLATTFORM.harmlos():
		halle.req_steam_gast.rpc_id(1)
	_start_game()
	_spawn_player(1)


func _start_game() -> void:
	my_name = SPEICHER.spieler_name(name_edit.text)
	in_game = true
	_ui_groesse()
	day_time = 0.3  # jede Runde beginnt morgens (das Menü steht auf Abend)
	my_skin = skin_pick.selected
	if lan_in:
		lan_in.close()
		lan_in = null
	menu.visible = false
	if is_instance_valid(menu_dummy):
		menu_dummy.queue_free()
	if is_instance_valid(menu_cam):
		menu_cam.queue_free()
	_set_game_ui(true)
	if menues:
		menues.ladebild()  # Update 65: Ladebild mit Tipp
	if multiplayer.is_server():
		var gemerkt: Dictionary = Engine.get_meta("saved_inv", {})
		netzwelt.geraete = WIRT.geraete_pruefen(prog.get("geraete"))
		prog.erase("geraete")  # sonst ginge es an alle Gäste
		var hiess := str(prog.get("wirt", ""))
		my_name = WIRT.gastgeber(netzwelt.geraete, prog, stats, gemerkt, WIRT.abdruck(WIRT.kennung()), my_name)
		if hiess != "" and hiess != my_name:
			for i in pieces:
				if pieces[i].get("wer", "") == hiess and not stats.has(hiess):
					pieces[i].wer = my_name
		Engine.set_meta("saved_inv", gemerkt)
	local_player = _spawn_player(multiplayer.get_unique_id())
	if multiplayer.is_server():
		_restore_inv(1, my_name)
	notify_local("Fällt Bäume, bringt Holz zur Sägemühle. An Gebäuden mit [E] Upgrades kaufen!")


func _on_peer_connected(id: int) -> void:
	_spawn_player(id)
	if not multiplayer.is_server():
		return
	if "--radiotest" in OS.get_cmdline_user_args():  # Selbsttest Update 41: Lied geht an den Freund, der es nicht hat
		get_tree().create_timer(5.0).timeout.connect(func(): _radio_start("rt.ogg", "Host"))
	if juke and juke.radio_file != "":  # Update 106: Neuer hört das laufende Radio-Lied mit
		_radio_start(juke.radio_file, radio_by, id)
	if juke and juke.playing and not juke.auto:  # Update 149: die Band spielt schon, der Neue steigt an derselben Stelle ein
		play_song_z.rpc_id(id, juke.title, juke.SATZ.packen(juke.daten), song_by, juke.jetzt())
	if funktionen:
		funktionen.gitarre.an_neuen(id)
		funktionen.team.an_neuen(id)  # Update 161
		funktionen.kapitel.an_neuen(id)
		funktionen.campfest.an_neuen(id)
	if laster:
		laster.an_neuen(id)  # Update 106
	if trupp:
		trupp.an_neuen(id)
	if grossmomente:
		grossmomente.an_neuen(id)  # Update 165
	_send_team(id, "")
	_send_forest(id)
	if funktionen:  # erst nach Stand und Wald: Bühne und Plätze hängen davon ab
		funktionen.an_neuen(id)
		funktionen.waldtanz.an_neuen(id)  # Update 170
		funktionen.konzert.an_neuen(id)
		funktionen.bandtour.an_neuen(id)
	if world_event != "":
		set_event.rpc_id(id, world_event, event_left)
	if draussen:
		draussen.himmel.an_neuen(id)
		draussen.bahn.an_neuen(id)  # Update 172
		draussen.ecken.an_neuen(id)  # nach dem Wald: Harz sitzt auf gefällten Bäumen
	var broken := PackedInt32Array()
	for oi in ore_state.size():
		if ore_state[oi] != 0:
			broken.append(oi)
	sync_ores.rpc_id(id, broken)
	sync_fab.rpc_id(id, _fab_data())
	sync_market.rpc_id(id, market, market_hist)
	sync_ship.rpc_id(id, ship)
	sync_pieces.rpc_id(id, _pieces_data())
	var ids := PackedInt32Array()
	var pos := PackedVector3Array()
	var types := PackedStringArray()
	var zs := PackedByteArray()
	var qs := PackedByteArray()
	for did in drops:
		ids.append(did)
		pos.append(drops[did].node.position)
		types.append(drops[did].type)
		zs.append(clampi(int(drop_zone.get(did, 0)), 0, 255))
		qs.append(int(guete.drop_q.get(did, 1)))
	sync_drops.rpc_id(id, ids, pos, types, zs, qs)
	sync_carry.rpc_id(id, carry, carry_val)
	for pr in guete.carry_q:  # Update 121: Güte der Stämme auf dem Rücken
		guete.set_carry_q.rpc_id(id, pr, guete.carry_q[pr])
	if foerder:
		foerder.sync_neu(id)
	if holz2:
		holz2.sync_neu(id)
		hmarkt.sync_traeger(id)
	if welt6:
		welt6.sync_neu(id)
	if wz2:
		wz2.fuer_neue(id)
	if waechter:
		waechter.fuer_neue(id)
	if campleben:
		campleben.teil("Feierabend").fuer_neue(id)
	_sync_song_queue(id)
	sync_time.rpc_id(id, day_time, zeit())
	sync_stats.rpc_id(id, stats)
	var tr := PackedByteArray()
	for r in temple_ready:
		tr.append(1 if r else 0)
	sync_temples.rpc_id(id, tr)


func _on_peer_disconnected(id: int) -> void:
	var p := _player(id)
	if multiplayer.is_server() and p:
		netzwelt.gast_weg(id, p)
		carry_list.erase(id)
		carry.erase(id)
		carry_val.erase(id)
		sync_carry.rpc(carry, carry_val)
		if inv.has(id):  # Inventar fuer spaeter merken
			var saved: Dictionary = Engine.get_meta("saved_inv", {})
			saved[p.player_name] = inv[id]
			Engine.set_meta("saved_inv", saved)
			inv.erase(id)
	if p:
		p.queue_free()


func _spawn_player(id: int) -> Node3D:
	if players_node.has_node(str(id)):
		return players_node.get_node(str(id))
	var p: CharacterBody3D = Player.new()
	p.name = str(id)
	p.peer_id = id
	p.main = self
	p.position = SPAWN + Vector3(randf_range(-1.8, 1.8), 0, randf_range(-2, 2))
	players_node.add_child(p)
	return p


func _player(id: int) -> Node3D:
	return players_node.get_node_or_null(str(id))


func _sender() -> int:
	var s := multiplayer.get_remote_sender_id()
	return 1 if s == 0 else s


func _pname(id: int) -> String:
	var p := _player(id)
	return p.player_name if p else "Jemand"


@rpc("any_peer", "reliable")
func req_hello(v: int, pname: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	var p := _player(id)
	if p == null or p.has_meta("hallo"):  # jeder stellt sich genau einmal vor
		return
	p.set_meta("hallo", true)
	if v != VERSION:
		var wer: String = SPEICHER.spieler_name(pname)
		if v < VERSION:
			kicked.rpc_id(id, "Du hast noch Version %d, dein Freund hat schon Version %d. Mach das Spiel ganz zu und starte es neu, dann lädt es das Update." % [v, VERSION])
			notify_local("%s kann nicht rein: noch Version %d, du hast Version %d. Das Spiel dort neu starten!" % [wer, v, VERSION])
		else:
			kicked.rpc_id(id, "Dein Freund hat noch Version %d, du hast schon Version %d. Das Spiel dort muss neu gestartet werden, dann passt es." % [VERSION, v])
			notify_local(("%s kann nicht rein: schon Version %d, du hast noch Version %d. Beende das Spiel, dann lädt Steam das Update." if PLATTFORM.steam()
					else "%s kann nicht rein: schon Version %d, du hast noch Version %d. Drück Esc und dann auf Jetzt updaten.") % [wer, v, VERSION])
		# Der Gast geht nach der Nachricht selbst. Wer früher getrennt wird, lädt noch die Welt und liest sie nie.
		get_tree().create_timer(15.0).timeout.connect(func():
			if multiplayer.multiplayer_peer and id in multiplayer.get_peers():
				netzwelt.leitung_kappen(multiplayer.multiplayer_peer, id))
		return
	pname = SPEICHER.spieler_name(pname)
	pname = netzwelt.gast_da(id, pname)  # Update 197: so heißt er hier
	p.set_meta("drin", true)
	probe.stand.rpc_id(id, probe.hier)  # Update 167
	_restore_inv(id, pname)
	if waechter.exp_ende <= 0.0:   # Runde 205: er kommt dorthin zurück, wo er war. Ist der Lauf im Nebeltal vorbei, stünde er dort allein
		waechter.exp_stand.rpc_id(id, 0.0, false)


@rpc("authority", "reliable")
func kicked(msg: String) -> void:
	_show_menu.call_deferred(msg)


func _send_team(to: int, msg: String) -> void:
	var data := [money, tool_level, bag_level, mill_level, unlocked_zone, magnet_level, won, weapon_level, double_until, helpers, hain_open, wood_store, base_level, trophies, blades, talents, season, season_earned]
	if to == 0:
		if funktionen and msg != "":
			funktionen.zeitung.ereignis(msg)  # Dschungel-Zeitung: echte Nachrichten
		sync_team.rpc(data, msg)
		sync_prog.rpc(prog)
	else:
		sync_team.rpc_id(to, data, msg)
		sync_prog.rpc_id(to, prog)


@rpc("authority", "call_local", "reliable")
func sync_team(data: Array, msg: String) -> void:
	if data.size() < 9:
		return
	if msg != "" and Time.get_ticks_msec() - last_click_ms < 2500:
		overlay_jetzt = true  # Antwort auf meinen Klick: Fenster gleich zeigen, auch wenn die Maus auf dem Knopf liegt (Käufe von anderen: buy_fx)
	elif msg != "":
		fen_takt.pause = minf(fen_takt.pause, fen_takt.kosten)
	money = float(data[0])
	tool_level = clampi(int(data[1]), 0, 300)
	bag_level = clampi(int(data[2]), 0, 300)
	mill_level = clampi(int(data[3]), 0, 300)
	var zone: int = clampi(int(data[4]), 1, MAX_ZONE)
	var zone_changed := zone != built_zone
	unlocked_zone = zone
	if zone > int(cfg.look_zone):
		for l in guistil.LOOKS.LOOKS:
			if l.ab > int(cfg.look_zone) and l.ab <= zone:
				meld.klein("Neuer Fenster-Look: %s! Einstellungen, Reiter Anzeige." % l.name)
		cfg.look_zone = zone
		_save_settings()
	if zone_changed:  # Hain-Baeume wachsen mit der besten Zone mit
		for i in t_pos.size():
			if (t_zone[i] == 0 or t_zone[i] > MAX_ZONE) and t_state[i] == 0:
				t_hp[i] = tree_max_hp(i)
	_rebuild_zone_stuff(zone)
	magnet_level = clampi(int(data[5]), 0, 10)
	won = bool(data[6])
	weapon_level = clampi(int(data[7]), 0, WEAPONS.size())
	double_until = float(data[8])
	if data.size() > 9 and typeof(data[9]) == TYPE_ARRAY:
		for i in mini(HELPERS.size(), data[9].size()):
			helpers[i] = clampi(int(data[9][i]), 0, 100000)
	if data.size() > 10:
		hain_open = bool(data[10])
		if hain_open and is_instance_valid(hain_fence):
			hain_fence.queue_free()
		elif not hain_open and not is_instance_valid(hain_fence):
			_build_hain()
	if data.size() > 13:
		wood_store = maxi(0, int(data[11]))
		base_level = clampi(int(data[12]), 1, BASE_LEVELS.size())
		if typeof(data[13]) == TYPE_ARRAY and data[13] != trophies:
			trophies = data[13].duplicate()
			_update_trophies()
		_update_base_visuals()
	if data.size() > 17:
		blades = maxi(0, int(data[14]))
		if typeof(data[15]) == TYPE_DICTIONARY:
			talents = {}
			for k in data[15]:
				if TALENTS.has(k):
					talents[k] = clampi(int(data[15][k]), 0, int(TALENTS[k].max))
		var runde_neu := season != maxi(1, int(data[16]))
		season = maxi(1, int(data[16]))
		if runde_neu:
			boni_frisch()
		season_earned = float(data[17])
	if msg != "" and not _leise(msg) and not meld.aufheben(msg, [msg], true):
		notify_local(msg)


## Update 162 Ruhiger Modus: nur was mich betrifft oder die Antwort auf meinen Klick
func _leise(msg: String) -> bool:
	return hud2 != null and hud2.ruhe() and not my_name in msg and Time.get_ticks_msec() - last_click_ms > 2500 and not Input.is_action_pressed("interact")


@rpc("authority", "call_local", "reliable")
func notify(msg: String) -> void:
	if not _leise(msg):
		notify_local(msg)


@rpc("authority", "unreliable")
func sync_time(t: float, uhr: float) -> void:
	day_time = t
	# Runde 203: Unterwegs oder hinter dem Ladebild wird eine Meldung nur älter. Die frischeste der letzten acht stimmt also am besten
	uhr_proben = (uhr_proben + [uhr - Time.get_unix_time_from_system()]).slice(-8)
	uhr_ab = uhr_proben.max()


var uhr_ab := 0.0   # so weit geht die Uhr des Gastgebers anders als meine
var uhr_proben := []
var uhr_takt := 0


## Echte Uhrzeit des Gastgebers. Was im Spielstand steht (Beete, Expeditionen), misst seine Uhr.
func zeit() -> float:
	return Time.get_unix_time_from_system() + uhr_ab


@rpc("authority", "call_local", "reliable")
func sync_stats(s: Dictionary) -> void:
	stats = s
	s.keys().map(SPRACHE.person)


func _stat(id: int, key: String, add: float) -> void:
	var p := _player(id)
	if p and not p.bekannt():  # ein neuer Gast heißt die erste Sekunde noch "Holzfaeller"
		return
	var n := _pname(id)
	if not stats.has(n):
		stats[n] = {"holz": 0, "baeume": 0, "boss": 0}
	stats[n][key] = stats[n].get(key, 0) + add
	if bauwerk:
		bauwerk.wett.stat(id, key, add)  # C-Liste: Wochen-Wettbewerb zählt mit


# ---------------------------------------------------------------- Baeume

const PERFECT_MULT := 1.5   # v33: Schlag genau im Takt
const HARZ_CHANCE := 0.04


@rpc("any_peer", "call_local", "reliable")
func req_chop(idx: int, crit: bool, perfect := false) -> void:
	if not multiplayer.is_server() or idx < 0 or idx >= t_pos.size():
		return
	var sender := _sender()
	var p := _player(sender)
	if p == null or t_state[idx] != 0:
		return
	if _tz_locked(idx):
		return
	if _flat(p.global_position).distance_to(tree_pos(idx)) > tree_r(idx) + 4.5:
		return
	var now := Time.get_ticks_msec()
	if now - int(last_hit.get(sender, 0)) < tool_cd_fuer(sender) * 700.0:
		return
	last_hit[sender] = now
	guete.schlag("t%d" % idx, perfect)  # Update 121: Takt zählt für die Holz-Güte
	if crit:
		geschichten.auftrag("weich", 1)
	var dmg: float = tool_dmg_fuer(sender) * (1.25 if _srv_buff(sender, "scharf") else 1.0) * _team_combo(idx, sender, now) * hard_mult(tree_zone(idx)) * beute.schlag_mult(sender, t_size[idx] == 2) * (2.0 if _srv_buff(sender, "power") else 1.0) * (1.3 if _srv_buff(sender, "zig") else 1.0) * werkstatt.rest_mult(sender) * ((crit_mult() + aexte.krit_add(sender) + beute.krit_add(sender)) if crit else 1.0) * _combo_hit(sender, now) * (PERFECT_MULT + (0.25 if wunder_wach(18) else 0.0) if perfect else 1.0)
	if handwerk:
		dmg *= handwerk.saege_mult(sender)  # Update 113/158: gepflegt = schneller
	dmg *= welt6.wind_dmg() if welt6 else 1.0  # Update 115: Böen lassen Bäume schneller fallen
	dmg = hs.schlag(sender, idx, dmg, crit, perfect, int(combo[sender][0]))  # Update 158: weiche Stelle, Meisterschlag
	dmg = draussen.himmel.schlag(sender, idx, dmg)  # Update 171: Sternenschliff
	draussen.spaet.fund.echo(sender, idx, perfect)  # Update 165: Echo-Axt
	_damage_tree(sender, idx, dmg, p.global_position)
	_rune_blitz(sender, idx, dmg)
	funktionen.opaaxt.schlag(sender, idx, dmg)  # Update 163: Donner-Axt
	if t_state[idx] == 0 and t_zone[idx] > 0 and randf() < HARZ_CHANCE * (1.0 + beute.trait_von(_pname(sender), "harz") + (1.0 if wunder_wach(16) else 0.0)):  # v33: Harz tropft raus
		var out := (_flat(p.global_position) - tree_pos(idx)).normalized()
		_server_spawn_drop(tree_pos(idx) + out * (tree_r(idx) + 0.7), "harz", 0)


## Schaden an einem Baum (Host). Faellt er, kippt er weg von origin.
func _damage_tree(sender: int, idx: int, dmg: float, origin: Vector3) -> void:
	if stur.stoppt(sender, idx, dmg):  # Update 158: der sture Baum weigert sich
		return
	t_hp[idx] = 0.0 if kreativ.ein_schlag else maxf(0.0, t_hp[idx] - dmg)
	_axe_xp(1.0)
	if t_hp[idx] > 0.0:
		set_tree_hp.rpc(idx, t_hp[idx])
		return
	_mastery_add(t_zone[idx])
	t_state[idx] = 1
	var dir: Vector3 = tree_pos(idx) - _flat(origin)
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	_stat(sender, "baeume", 1)
	rangtafel.baum(sender, tree_h(idx))  # Update 106: größter Baum auf der Ranglisten-Tafel
	if bauwerk:
		bauwerk.wett.baum(sender, idx)  # C-Liste: dickster / höchster Baum der Woche
	geschichten.on_fell(t_zone[idx], t_size[idx] == 2)  # Update 64: Opas Auftrag
	handy.on_fell(sender)  # Update 71
	funktionen.on_fell(sender, idx)  # Update 132: Blätter-Album, Morgenrot-Bäume, Zonen-Geschichten
	prog_event("baeume", 1.0)
	beute.on_fell(sender, idx)  # Update 115: Äxte als Beute
	_role_xp(sender, "faeller", 1.0)
	if t_zone[idx] > 0:
		book_add("holz_%d" % t_zone[idx])
	fell_tree.rpc(idx, dir)
	_after_fall(idx, dir, sender)


func _umgerissen(j: int, dir: Vector3, chopper: int, depth: int) -> void:
	t_state[j] = 1
	_stat(chopper, "baeume", 1)
	geschichten.on_fell(t_zone[j], t_size[j] == 2, true)
	prog_event("baeume", 1.0)
	funktionen.wunder.baum(int(t_zone[j]))
	fell_tree.rpc(j, dir)
	_after_fall(j, dir, chopper, depth)


## Domino: der fallende Baum reisst schwaechere Baeume auf seiner Fall-Linie mit um
## Opas Axt schlägt seltener, dafür wuchtiger (beute.langsam, spät bis sechsmal). Die Wucht zählte beim Umreißen voll mit: fast jeder Baum
## riss andere um, und das Spiel dauerte 19 statt 25 Stunden. 0 = zählt voll, 1 = wie jede andere Axt (27 Stunden). --domino= im Prüf-Spieler.
var opa_domino := 0.75


func _domino(idx: int, dir: Vector3, chopper: int, depth: int) -> void:
	# Update 74 (Adrian: "Domino zu stark"): Domino ist jetzt eine Faehigkeit zum Aufleveln.
	# Ohne Upgrade keine Kette; jede Stufe reisst dickere Baeume und eine Stufe laengere Kette mit.
	var dl := u("domino") + (1 if wunder_wach(21) else 0) + int(beute.trait_von(_pname(chopper), "domino"))  # Update 115: Domino-Axt
	if dl <= 0 and depth == 0 and in_game:  # Update 158: ein dicker nimmt auch so zwei junge mit, die nichts mehr umwerfen
		for j in hs.mitreissen(idx, dir):
			_umgerissen(j, dir, chopper, 99)
	if dl <= 0 or depth >= mini(dl, 6) or not in_game:
		return
	var tp := tree_pos(idx)
	var a: Vector3 = tp + dir * (tree_r(idx) + 0.5)
	var b: Vector3 = tp + dir * tree_h(idx)
	var limit: float = tool_dmg() / pow(beute.langsam(_my_id()), opa_domino) * (1.5 + 0.75 * dl) * zaeh(unlocked_zone)
	var hit := []
	var k0 := Vector2i(floori(tp.x / CHUNK), floori(tp.z / CHUNK))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for j in chunk_trees.get(k0 + Vector2i(dx, dz), PackedInt32Array()):
				if j == idx or t_state[j] != 0 or t_zone[j] == 0 or t_zone[j] > unlocked_zone or t_hp[j] > limit:
					continue
				var q := tree_pos(j)
				if q.distance_to(Geometry3D.get_closest_point_to_segment(q, a, b)) < tree_r(j) + 0.35:
					hit.append(j)
	for j in hit:
		_umgerissen(j, dir, chopper, depth + 1)
	if hit.size() > 0:
		domino_count[chopper] = int(domino_count.get(chopper, 0)) + hit.size()
		if depth == 0:
			await get_tree().create_timer(7.0).timeout  # bis die ganze Kette (je 1 s pro Glied) gefallen ist
			var n := int(domino_count.get(chopper, 0))
			domino_count.erase(chopper)
			_record("domino", float(n + 1), chopper)
			if n > 0:  # v33: kein Geld-Bonus mehr, nur das Holz der umgerissenen Baeume
				_send_team(0, "DOMINO x%d!  %s hat %d Bäume auf einmal umgehauen!" % [n + 1, _pname(chopper), n + 1])
				play_fanfare.rpc()


func _after_fall(idx: int, dir: Vector3, chopper: int, depth := 0) -> void:
	await get_tree().create_timer(fall_time(idx)).timeout
	if not in_game:
		return
	var r := tree_r(idx)
	var h := tree_h(idx)
	var tp := tree_pos(idx)
	var a: Vector3 = tp + dir * (r + 1.0)
	var b: Vector3 = tp + dir * h
	for pl in players_node.get_children():
		var pp := _flat(pl.global_position)
		if pl.peer_id == chopper or pp.distance_to(tp) < r + 5.0:
			continue
		if pp.distance_to(Geometry3D.get_closest_point_to_segment(pp, a, b)) < r + 1.3:
			squash_player.rpc(pl.peer_id)
			notify.rpc("%s wurde vom Baum plattgemacht!" % pl.player_name)
	_domino(idx, dir, chopper, depth)
	var val: float = tree_value(idx) * (holz2.ritz_mult(idx) if holz2 else 1.0)  # Update 92: Namensbaum = doppelt
	if holz2:
		holz2.ritz_gefaellt(idx, chopper)
		holz2.nach_fall(idx, dir, tree_value(idx))
	if draussen and depth == 0:
		draussen.ecken.baum_faellt(idx)  # Update 160: Harz am Stumpf
	if funktionen and depth == 0 and idx != stur.baum:
		funktionen.messen.nach_fall(idx, dir, chopper)  # ein Stamm zum Messen bleibt liegen
	var n: int = SIZE_WOOD[t_size[idx]]
	if randf() < 0.04 * u("doppelt"):
		n += 1
	if randf() < 0.03 * ps(chopper, "glueck"):
		n += 1
	if wunder_wach(17) and randf() < 1.0 / 12.0:
		n += 1
	if _srv_buff(chopper, "pilz"):  # v24 Pilz-Kraft
		n += 1
	if funktionen:
		n += funktionen.team.quatsch.stamm_mehr(chopper)  # Update 161: Zusammenbleiben lohnt sich
	if randf() < 0.05 * rune_lvl("gier"):  # Update 36: Gier-Rune
		n += 1
	if t_zone[idx] > 0 and randf() < 0.012 * rune_lvl("schatz"):
		_server_spawn_drop(tp + dir * 1.5 + Vector3(0, 0, 0.8), "juwel" if randf() < 0.35 else "harz", 0)
	var gq: Array = guete.wuerfe(chopper, "t%d" % idx, float(t_size[idx]) * 0.25, n, tp + dir * h * 0.5)  # Update 121
	for i in n:
		var f: float = (i + 1.0) / (n + 1.0)
		var v := val
		if randf() < 0.01 * u("glueck") + (totems.glueck(tp) if totems else 0.0):  # Gluecks-Buendel: dieser Stamm ist 10x wert (C7: + Glücks-Totem)
			v *= 10.0
			lucky_fx.rpc(tp + dir * (h * f))
		_server_spawn_drop(tp + dir * (h * f) + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), "holz", v * guete.MULT[gq[i]], tree_zone(idx) if t_zone[idx] > MAX_ZONE else t_zone[idx], gq[i])
	faehig.nach_fall(idx, chopper, val * n, tp + dir * 1.5 + Vector3(0, 0.6, 0))  # Update 149: Rinden-Presse, Setzling
	if t_zone[idx] > 0 and randf() < 0.005 * u("goldnase"):  # Update 51: Muenzregen
		var gn := val * 20.0 * lohn_mult()
		money += gn
		leben.coin_rain.rpc(tp + dir * h * 0.5 + Vector3(0, 1, 0), gn)
	if t_zone[idx] > MAX_ZONE and randf() < INSEL_ITEM_CHANCE:  # Update 43: Insel-Fund
		_server_spawn_drop(tp + dir * 1.8, INSELN[t_zone[idx] - MAX_ZONE].item, 0)
	var roll := randf() / (1.0 + 0.2 * u("goldfrucht"))  # Fruechte aus der Krone
	if t_zone[idx] > 0 and randf() < 0.004 and prog.get("buch", []).size() < TAGEBUCH.size():  # v26: Tagebuch-Seite
		_server_spawn_drop(tp + dir * h * 0.6, "seite", 0)
	elif welt3 and welt3.kiste_baum(idx):  # v26 Holzkiste im Baum; Update 91: man sieht sie vorher in der Krone haengen
		if welt6:
			welt6.kisten.landet(idx)  # Update 115: Kiste bleibt liegen, Seltenheit, Schloss, aufhebeln
		else:
			_server_spawn_drop(tp + dir * h * 0.5, "kiste", 0)
	if roll < 0.015:
		_server_spawn_drop(tp + dir * h * 0.9, "gold", 0)
	elif roll < 0.12:
		_server_spawn_drop(tp + dir * h * 0.9, "kokos", 0)
	elif roll < 0.2:
		_server_spawn_drop(tp + dir * h * 0.9, "melone", 0)
	if totems and t_zone[idx] > 0 and t_zone[idx] <= MAX_ZONE:
		totems.baum_gefaellt(idx, tp)  # C7: im Umkreis eines Wachstums-Totems wächst der Baum nach
	if t_zone[idx] == 0 or t_zone[idx] > MAX_ZONE:  # nur der Ewige Hain und die Inseln wachsen nach
		await get_tree().create_timer((40.0 if t_zone[idx] == 0 else INSEL_REGROW) * (draussen.klima.wachs_mult() if draussen else 1.0)).timeout  # Update 122: Regenzeit
		if in_game and t_state[idx] == 1:
			t_state[idx] = 0
			t_hp[idx] = tree_max_hp(idx)
			regrow.rpc(idx)


@rpc("authority", "call_local", "reliable")
func set_tree_hp(idx: int, hp: float) -> void:
	if idx >= 0 and idx < t_pos.size():
		var mx := tree_max_hp(idx)
		var old := t_hp[idx]
		if local_player and local_player.global_position.distance_to(tree_pos(idx)) < 40.0:
			if old >= mx - 0.01 and t_size[idx] >= 1 and t_zone[idx] > 0 and randf() < 0.45:
				_birds_fly(idx)  # v33: erster Schlag schreckt die Voegel aus der Krone
		t_hp[idx] = hp
		if hp < old:
			hg.kerbe_setzen(idx)
			hg.baum_treffer(idx, old, hp)
		if welt6:
			welt6.spiel.treffer(idx)  # Update 115: bei Böen fliegen die Späne mit dem Wind
		_set_tree_visual(idx)  # v21: Kerbe waechst
		wobble_tree(idx)


@rpc("authority", "call_local", "reliable")
func set_tree_states(ids: PackedInt32Array, st: int) -> void:
	for i in ids:
		if i >= 0 and i < t_pos.size():
			t_state[i] = st
			_set_tree_visual(i)
			_remove_body(i)


@rpc("authority", "call_local", "reliable")
func fell_tree(idx: int, dir: Vector3) -> void:
	if idx < 0 or idx >= t_pos.size():
		return
	t_state[idx] = 0
	hg.faellen(idx, dir)  # übernimmt den stehenden Baum, bevor der Stumpf kommt
	t_state[idx] = 1
	t_hp[idx] = 0.0
	_remove_body(idx)
	if welt3:
		welt3.baum_faellt(idx)
	if holz2:
		holz2.baum_faellt(idx)
	hs.baum_faellt(idx, dir)
	stur.faellt(idx, dir)
	draussen.wald.baum_faellt(idx)  # Update 160
	_set_tree_visual(idx)
	if local_player and local_player.global_position.distance_to(tree_pos(idx)) < 10.0:
		tut_flags["felled"] = true
		if touch:
			touch.spueren("baum")
		if t_size[idx] == 2:
			tut_flags["dick"] = true
	var tp := tree_pos(idx)
	if t_size[idx] == 2 and local_player and local_player.global_position.distance_to(tp) < 30.0:  # Ruf nur bei den dicken
		float_text(tp + Vector3(0, minf(tree_h(idx) * 0.7, 5.0), 0), ["TIMBER!", "BAUM FÄLLT!", "ACHTUNG!", "TIMBEEER!"][randi() % 4], Color(1, 0.75, 0.25), 72)
	if is_giant(idx) and local_player and local_player.global_position.distance_to(tp) < 35.0:
		_slowmo_cam()


@rpc("authority", "call_local", "reliable")
func regrow(idx: int) -> void:
	if idx < 0 or idx >= t_pos.size():
		return
	t_state[idx] = 0
	t_hp[idx] = tree_max_hp(idx)
	_set_tree_visual(idx)


## Fuer Neue: welche Baeume schon weg oder angehauen sind
@rpc("authority", "call_local", "reliable")
func sync_forest(ids: PackedInt32Array, st: PackedByteArray, dids: PackedInt32Array, dhp: PackedFloat32Array) -> void:
	for k in mini(ids.size(), st.size()):
		var i := ids[k]
		if i >= 0 and i < t_pos.size():
			t_state[i] = st[k]
			t_hp[i] = 0.0
			_set_tree_visual(i)
			_remove_body(i)
	for k in mini(dids.size(), dhp.size()):
		if dids[k] >= 0 and dids[k] < t_pos.size():
			t_hp[dids[k]] = dhp[k]


func _send_forest(to: int) -> void:
	var ids := PackedInt32Array()
	var st := PackedByteArray()
	var dids := PackedInt32Array()
	var dhp := PackedFloat32Array()
	# tree_max_hp für jeden der 222000 Bäume hielt das Spiel des Gastgebers bei jedem neuen Freund 0,3 s an
	var ganz := _hp_tabelle()
	for i in t_pos.size():
		if t_state[i] != 0:
			ids.append(i)
			st.append(t_state[i])
		elif t_hp[i] < ganz[t_zone[i] * 3 + t_size[i]] - 0.01:
			dids.append(i)
			dhp.append(t_hp[i])
	sync_forest.rpc_id(to, ids, st, dids, dhp)
	stur.sync_neu(to)
	draussen.insel.ort.sync_neu(to)  # Update 166
	for id in specials:
		var s: Dictionary = specials[id]
		spawn_special.rpc_id(to, id, s.type, s.boss, s.pos, s.max, s.hp)


@rpc("authority", "call_local", "reliable")
func squash_player(peer: int) -> void:
	var p := _player(peer)
	if p:
		p.squash()


# ---------------------------------------------------------------- Holz und Gegenstaende am Boden

func _server_spawn_drop(pos: Vector3, type: String, val: float, zone := 0, q := 1) -> void:
	pos.y = 0.3
	var id := next_drop_id
	next_drop_id += 1
	if drops.size() >= MAX_DROPS:  # aeltestes verschwindet, damit es fluessig bleibt
		var old: int = drops.keys().min()
		drop_val.erase(old)
		drop_zone.erase(old)
		guete.drop_q.erase(old)
		remove_drop.rpc(old)
	drop_val[id] = val
	drop_zone[id] = zone
	if q != 1:
		guete.drop_q[id] = q  # Update 121
	spawn_drop.rpc(id, pos, type, zone, q)


@rpc("authority", "call_local", "reliable")
func spawn_drop(id: int, pos: Vector3, type: String, z := 0, q := 1) -> void:
	if drops.has(id) or not (type == "holz" or ITEMS.has(type)):
		return
	var mi := MeshInstance3D.new()
	if type == "holz":
		mi.mesh = log_mesh
		mi.material_override = guete.mat(z if z > 0 else unlocked_zone, q)  # Update 121: Güte sieht man am Stamm
		mi.rotation = Vector3(PI / 2, randf() * TAU, 0)
		if world_event == "goldregen":  # Update 51: Goldregen-Staemme glaenzen golden
			mi.material_override = _goldlog_mat()
	else:
		item_modell(mi, type, 0.7)
		mi.rotation.y = randf() * TAU
		pos.y = 0.05
	mi.position = pos
	add_child(mi)
	drops[id] = {"node": mi, "type": type}
	if type == "holz" and not drops_quiet and DisplayServer.get_name() != "headless":  # v33: Stamm plumpst hin und klappert
		var land := pos
		mi.position = pos + Vector3(0, 1.4, 0)
		var tw := mi.create_tween()
		mi.set_meta("tw", [tw])
		tw.tween_interval(randf_range(0.0, 0.35))
		tw.tween_property(mi, "position", land, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func(): _clack(land))
		tw.tween_property(mi, "position", land + Vector3(0, 0.25, 0), 0.1).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "position", land, 0.1).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): _clack(land, 0.6))
		if world_event == "goldregen":
			tw.tween_callback(func(): play_sfx("coin", land, -8.0, randf_range(1.2, 1.6)))


@rpc("authority", "call_local", "reliable")
func remove_drop(id: int) -> void:
	if drops.has(id):
		if not hg.einsammeln(drops[id].node):  # fliegt sonst erst in den Rucksack
			drops[id].node.queue_free()
		drops.erase(id)


@rpc("authority", "call_local", "reliable")
func sync_drops(ids: PackedInt32Array, pos: PackedVector3Array, types: PackedStringArray, zs := PackedByteArray(), qs := PackedByteArray()) -> void:
	drops_quiet = true
	for i in mini(ids.size(), mini(pos.size(), types.size())):
		spawn_drop(ids[i], pos[i], types[i], zs[i] if i < zs.size() else 0, qs[i] if i < qs.size() else 1)
	drops_quiet = false


@rpc("authority", "call_local", "reliable")
func sync_carry(c: Dictionary, v: Dictionary) -> void:
	carry = c
	carry_val = v


@rpc("authority", "call_local", "reliable")
func set_carry(peer: int, n: int, v: float, zs := PackedByteArray()) -> void:
	carry[peer] = n
	carry_val[peer] = v
	carry_z[peer] = zs  # Update 85: Zone jedes Stamms auf dem Ruecken (Farbe)


@rpc("any_peer", "call_local", "reliable")
func req_pickup(id: int) -> void:
	if not multiplayer.is_server() or not drops.has(id):
		return
	var sender := _sender()
	var p := _player(sender)
	if p == null or _flat(drops[id].node.global_position).distance_to(_flat(p.global_position)) > magnet_r() + 4.0:
		return
	_server_take(sender, id)


func _server_take(sender: int, id: int) -> void:
	var type: String = drops[id].type
	if type == "holz":
		var n: int = carry.get(sender, 0)
		if n >= bag_cap(sender):
			return
		var lst: Array = carry_list.get(sender, [])
		lst.append([int(drop_zone.get(id, 0)), float(drop_val.get(id, 10.0)), int(guete.drop_q.get(id, 1))])  # Update 121: Güte
		_set_carry_list(sender, lst)
	elif type == "seite":
		_found_page(sender)
	else:
		book_add("item_" + type)
		_give(sender, type, 1)
		_tell(sender, "%s eingesammelt! [Tab] Rucksack" % ITEMS[type].name)
	drop_val.erase(id)
	drop_zone.erase(id)
	guete.drop_q.erase(id)
	remove_drop.rpc(id)


func _tell(peer: int, msg: String) -> void:
	if peer == 1:
		notify_local(msg)
	else:
		notify.rpc_id(peer, msg)


## Update 104: was jemand hat = Rucksack + Rohstoff-Regal (Team). nimm() nimmt erst aus dem Rucksack, dann aus dem Regal.
func hat(peer: int, item: String) -> int:
	var sack: Dictionary = my_inv if peer == _my_id() and not multiplayer.is_server() else inv.get(peer, {})  # inv kennt nur der Host, ein Gast sah in Laden, Flohmarkt und Wetter-Wette immer 0
	return int(sack.get(item, 0)) + int(prog.get("regal", {}).get(item, 0))


func nimm(peer: int, item: String, n: int) -> void:
	if not inv.has(peer):
		inv[peer] = {}
	var aus_rucksack := mini(n, int(inv[peer].get(item, 0)))
	inv[peer][item] = int(inv[peer].get(item, 0)) - aus_rucksack
	if n > aus_rucksack and prog.has("regal"):
		prog.regal[item] = maxi(0, int(prog.regal.get(item, 0)) - (n - aus_rucksack))
		sync_prog.rpc(prog)


func _give(peer: int, item: String, n: int) -> void:
	if item == "gitarre":  # gehört dem Spieler selbst, nicht in den Rucksack
		funktionen.gitarre.geben(peer)
		return
	if not inv.has(peer):
		inv[peer] = {}
	inv[peer][item] = mini(int(inv[peer].get(item, 0)) + n, 999)
	_send_inv(peer)


## Host: ein Fund, den es nur einmal gibt. Alle im Spiel bekommen dasselbe, egal wer gedrückt hat
func _give_alle(dinge: Dictionary) -> void:
	for p in players_node.get_children():
		if p.bekannt():
			for item in dinge:
				_give(p.peer_id, item, dinge[item])


## Alles, was jemand je in der Tasche hatte, steht im Sammelbuch: auch Gebautes, Getauschtes und Geschenktes
func _book_tasche(peer: int) -> void:
	if not prog.has("book"):
		return
	var neu := []
	for k in inv.get(peer, {}):
		if int(inv[peer][k]) > 0 and ITEMS.has(k) and not prog.book.has("item_" + k):
			prog.book["item_" + k] = 0
			neu.append(tr(ITEMS[k].name))
	if neu.is_empty():
		return
	_send_team(0, "Neu im Sammelbuch: %s" % ", ".join(neu.slice(0, 3)))
	sync_prog.rpc(prog)


func _send_inv(peer: int) -> void:
	_book_tasche(peer)
	var rem := {}
	var now := Time.get_ticks_msec() / 1000.0
	for b in buffs.get(peer, {}):
		rem[b] = maxf(0.0, float(buffs[peer][b]) - now)
	if peer == 1:
		set_inv(inv.get(peer, {}), rem)
	else:
		set_inv.rpc_id(peer, inv.get(peer, {}), rem)


@rpc("authority", "reliable")
func set_inv(items: Dictionary, buff_left: Dictionary) -> void:
	if hotbar:
		hotbar.inventar(items, my_inv)
	my_inv = items.duplicate()
	for b in buff_left:
		my_buffs[b] = Time.get_ticks_msec() + int(float(buff_left[b]) * 1000.0)


func _srv_buff(peer: int, b: String) -> bool:
	if peer == _my_id() and not multiplayer.is_server():
		return has_buff(b)  # buffs kennt nur der Host, beim Gast fehlten Essen und Laune im angezeigten Schaden
	return Time.get_ticks_msec() / 1000.0 < float(buffs.get(peer, {}).get(b, 0.0))


@rpc("any_peer", "call_local", "reliable")
func req_item(item: String, action: String) -> void:
	if not multiplayer.is_server() or not ITEMS.has(item):
		return
	var sender := _sender()
	var have: int = inv.get(sender, {}).get(item, 0)
	if have <= 0:
		return
	if action == "use" and ITEMS[item].use == "":
		return
	if action == "cook":  # Fisch am Lagerfeuer grillen
		var p := _player(sender)
		if item != "fisch" or p == null or p.global_position.distance_to(FIRE_POS) > 8.0:
			return
		inv[sender][item] = have - 1
		inv[sender]["grillfisch"] = int(inv[sender].get("grillfisch", 0)) + 1
		_tell(sender, "Lecker! Der Grillfisch ist fertig und liegt unten in deiner Leiste.")
		_send_inv(sender)
		return
	if item == "glueck" and action == "use":  # Update 148: verbraucht wird sie erst beim Ziehen (gaensehaut.gd)
		gh.karten_auslegen(sender)
		return
	inv[sender][item] = have - 1
	if action == "sell":
		var v := item_value(item)
		money += v
		_send_team(0, "%s hat %s verkauft: +%s" % [_pname(sender), ITEMS[item].name, fmt(v)])
	else:
		var now := Time.get_ticks_msec() / 1000.0
		if not buffs.has(sender):
			buffs[sender] = {}
		if item == "karte":
			_use_map(sender)
			_send_inv(sender)
			return
		var fz := (1.0 + 0.15 * u("fruchtzeit")) * (2.0 if _srv_buff(sender, "joint") else 1.0) * (1.5 if _has_piece(WERK_T + 6) else 1.0)  # v22 Fressflash, Update 59 Vorratskeller
		match item:
			"kokos":
				buffs[sender]["speed"] = now + 60.0 * fz
			"honig":
				buffs[sender]["speed"] = maxf(float(buffs[sender].get("speed", 0.0)), now + 120.0 * fz)
			"melone":
				buffs[sender]["power"] = now + 60.0 * fz
			"banane":
				buffs[sender]["monkey"] = now + 90.0 * fz
			"grillfisch":
				buffs[sender]["sell"] = now + 90.0 * fz
			"keil":  # Update 103: Werkbank-Sachen (Schnitzbank-Projekt: doppelt so lange)
				buffs[sender]["power"] = maxf(float(buffs[sender].get("power", 0.0)), now + 120.0 * fz * werkbank2.dauer_mult())
			"sandale":
				buffs[sender]["speed"] = maxf(float(buffs[sender].get("speed", 0.0)), now + 150.0 * fz * werkbank2.dauer_mult())
			"scheuche":
				buffs[sender]["monkey"] = maxf(float(buffs[sender].get("monkey", 0.0)), now + 150.0 * fz * werkbank2.dauer_mult())
			"pilz":
				buffs[sender]["pilz"] = now + 120.0 * fz
			"sporen":  # Update 43
				buffs[sender]["pilz"] = maxf(float(buffs[sender].get("pilz", 0.0)), now + 240.0 * fz)
			"eiskristall":
				buffs[sender]["power"] = maxf(float(buffs[sender].get("power", 0.0)), now + 180.0 * fz)
			"kiste":
				_open_kiste(sender)
			"goldpilz":
				double_until = 30.0
				_send_team(0, "%s hat einen Goldpilz gegessen: 30 s DOPPELTES GELD für alle!" % _pname(sender))
			"zigarette", "joint", "zigarre":
				buffs[sender][RAUCH[item].buff] = now + float(RAUCH[item].dur)
				smoke_fx.rpc(sender, item)
			"trank_kraft", "trank_flink", "trank_glueck":
				var bb: String = MIX[item].buff
				buffs[sender][bb] = maxf(float(buffs[sender].get(bb, 0.0)), now + float(MIX[item].dur))
				potion_fx.rpc(sender, item)
			"feuerwerk":
				firework_fx.rpc(sender, randf() < 0.03)
			"gold":
				double_until = maxf(double_until, 30.0)  # Update 74: Fruechte brachten zu viel Geld (60 s -> 30 s)
				_send_team(0, "%s hat eine Goldene Frucht gegessen: 30 s DOPPELTES GELD für alle!" % _pname(sender))
		_tell(sender, "%s: %s" % [ITEMS[item].name, ITEMS[item].use])
	_send_inv(sender)


# ---------------------------------------------------------------- Verkaufen, Kaufen, Auktion, Gluecksrad, Tempel

@rpc("any_peer", "call_local", "reliable")
func req_sell() -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var p := _player(sender)
	var n: int = carry.get(sender, 0)
	if p == null or n <= 0:
		return
	var near := false
	var quelle := "laster"
	var pts := sell_points()
	for i in pts.size():
		if _flat(p.global_position).distance_to(_flat(pts[i])) < 11.0:
			near = true
			if i == 0 or (holzhof.node and pts[i] == holzhof.node.global_position):
				quelle = "rucksack"
	if draussen and draussen.posten.an_kiste(p.global_position):  # Update 122: Verkaufskiste am Außenposten
		near = true
		quelle = "posten"
	if not near:
		return
	var raw := 0.0
	for l in carry_list.get(sender, []):
		raw += float(l[1]) * market_f(int(l[0]))
	var earned: float = holzhof.ankunft(sender, n, raw * sell_mult(sender) * (draussen.preis_mult(quelle, p.global_position) if draussen else 1.0), quelle, p.global_position)  # Update 105, 122: nasses Holz
	verkauf_buchen(sender, earned, "%s hat %d Holz verkauft: +%s Geld")
	saw_fx.rpc(mini(n, 8))


## Host: das ganze Holz im Rucksack ist für earned verkauft (Holzhof, Laster, Außenposten, Affen-Kurier). satz: Name, Stämme, Geld
func verkauf_buchen(sender: int, earned: float, satz: String) -> void:
	var n: int = carry_list.get(sender, []).size()
	earned = draussen.insel.runde.verkauf(sender, n, earned) if draussen else earned  # Update 166: Tauschen statt Geld
	earned *= faehig.treue(sender, earned)  # Update 149: "Treue Kunden"
	_stat(sender, "geld", earned)  # Update 63: Statistik
	money += earned
	_record("verkauf", earned, sender)
	for l in carry_list.get(sender, []):  # Marktsaettigung wie im Plort-Markt: viel von einer Sorte drueckt den Preis
		var zz := int(l[0])
		if zz > 0 and zz < market.size():
			market[zz] = maxf(0.6, market[zz] - 0.006)
	sync_market.rpc(market, market_hist)
	_stat(sender, "holz", n)
	prog_event("holz", float(n))
	_role_xp(sender, "traeger", float(n))
	guete.verkauft(sender, carry_list.get(sender, []))  # Update 121
	_set_carry_list(sender, [])
	if sender == 1:
		sold_fx(earned)
	else:
		sold_fx.rpc_id(sender, earned)
	_send_team(0, satz % [_pname(sender), n, fmt(earned)])


## Alle Verkaufs-Boni eines Spielers (Muehle, Talente, Buffs, Axt, Begleiter). Auch fuer Schubkarre/Turm/Riesenstamm (Update 92).
func sell_mult(sender: int) -> float:
	# Update 114: hier standen nach dem Zusammenführen drei return-Zeilen, nur die erste galt (Klima, Turm und Skulpturen fehlten)
	return mill_mult() * bleib_mult() * glueck(sender) * jz_sell() * (1.0 + 0.03 * ps(sender, "haendler")) * aexte.geld_mult(sender) * beute.geld_mult(sender) * tiere.geld_mult(sender) * werkbank2.preis_mult() \
			* (haus.komfort_mult(sender) if haus else 1.0) * (draussen.klima.trocken_mult() if draussen else 1.0) * (bauwerk.geld_mult() if bauwerk else 1.0)


@rpc("any_peer", "call_local", "reliable")
func req_buy(kind: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var who := _pname(sender)
	var price := 0.0
	var what := ""
	match kind:
		"tool":
			if tool_ziel(tool_level) > up_cap():  # der ganze Sprung muss in die Zone passen (keine halben Stufen)
				_tell(sender, "Die Axt ist für diese Zone fertig. In der nächsten Zone geht es weiter!")
				return
			if tool_ziel(tool_level) >= sbau.STUFE and not sbau.fertig():  # Update 88: die erste Kettensaege baut man selbst
				_tell(sender, "Die Kettensäge kauft man nicht: bau sie an der Kettensägen-Bank im Viertel Handwerk zusammen!")
				return
			price = tool_price()
			what = tool_kauf_name() if tool_schritt(tool_level) == "Neue Axt" else "%s für die Axt" % tool_schritt(tool_level)
		"bag":
			if bag_level >= up_cap():
				_tell(sender, "Der Rucksack ist für diese Zone voll. Die nächste Zone gibt %d neue Stufen!" % UP_PER_ZONE)
				return
			price = bag_price()
			what = "einen größeren Rucksack"
		"mill":
			if mill_level >= up_cap():
				_tell(sender, "Die Sägemühle ist für diese Zone voll. Die nächste Zone gibt %d neue Stufen!" % UP_PER_ZONE)
				return
			price = mill_price()
			what = "eine schnellere Sägemühle"
		"zone":
			if unlocked_zone >= MAX_ZONE:
				return
			if lvl_fehlt(unlocked_zone + 1) > 0:  # Update 115
				_tell(sender, "Zone %d braucht Holzfäller-Level %d. Fällt weiter Bäume!" % [unlocked_zone + 1, lvl_fuer_zone(unlocked_zone + 1)] if season < 2 else runden_satz(unlocked_zone + 1))
				return
			if waechter.blockiert(unlocked_zone + 1):  # Update 72
				_tell(sender, "Erst den WÄCHTER-BAUM am Waldweg fällen! (Kompass: Wächter)")
				return
			if probe.zu():  # Update 167
				probe.ende(sender)
				return
			price = zone_kosten(unlocked_zone + 1)
			what = "den Weg in Zone %d (%s)" % [unlocked_zone + 1, ZONES[unlocked_zone + 1].name]
			if unlocked_zone == 1 and hecke_teil() < HECKE_TEILE - 1 and money >= price:
				money -= price
				prog["hecke"] = hecke_teil() + 1
				sync_prog.rpc(prog)
				_send_team(0, "%s hat ein Stück der Hecke weggeschlagen: %d von %d. Das Tor geht schon einen Spalt auf!" % [who, hecke_teil(), HECKE_TEILE])
				hecke_fx.rpc()
				return
		"magnet":
			if magnet_level >= mini(10, up_cap()):
				return
			price = magnet_price()
			what = "einen stärkeren Holz-Magnet"
		var ab when ABILITIES.has(ab):  # Update 149: Fähigkeiten lernen und verbessern (faehig.gd)
			if faehig.stufe(ab) >= faehig.grenze(ab):
				return
			price = faehig.preis(ab)
			what = "die Fähigkeit %s Stufe %d" % [ABILITIES[ab].name, faehig.stufe(ab) + 1]
		"kapi", "gleiter", "haken":
			if not _transport_can(kind):
				return
			price = transport_price(kind)
			what = TRANSPORT_NAME[kind]
		"papagei":
			if papagei_lvl() >= PARROT_MAX:
				return
			price = papagei_price()
			what = "Papagei Paco Stufe %d" % (papagei_lvl() + 1)
		"hain":
			if hain_open or unlocked_zone < 4:
				return
			price = preis_heute(HAIN_PRICE)
			what = "den Ewigen Hain"
		"weapon":
			if schmiede2.sperre("weapon") != "":
				return
			price = preis_heute(WEAPONS[weapon_level].price)
			what = WEAPONS[weapon_level].name
		"dorf":
			if dorf_lvl() >= DORF.size():
				return
			price = dorf_price()
			what = "%s für die Helfer" % DORF[dorf_lvl()].name
		"basis":
			if base_level >= BASE_LEVELS.size():
				return
			price = basis_preis()
			what = "den Camp-Ausbau: " + BASE_LEVELS[base_level].name
			if wood_store < int(BASE_LEVELS[base_level].wood):
				_tell(sender, "Zu wenig Holz im Holzlager! Ihr braucht %d." % BASE_LEVELS[base_level].wood)
				return
		_:
			var fb := fab_buy(kind)
			if not fb.is_empty():
				price = fb[0]
				what = fb[1]
			else:
				return  # Update 77: Helfer gibt es nur noch am Helfer-Markt (hmarkt.req_hire)
	if money < price:
		_tell(sender, geld_fehlt(price))
		return
	money -= price
	var alt_dmg := tool_dmg()
	var kurz := kind == "tool" and tool_schritt(tool_level) != "Neue Axt"  # Schleifen / Veredeln: kleine Szene am Schleifstein
	var alt_s := tool_dmg_fuer(sender)
	match kind:
		"tool": tool_level = tool_ziel(tool_level)
		"bag": bag_level += 1
		"mill": mill_level += 1
		"zone":
			geschichten.auftrag("zone", 1)  # Update 178: Opas letzter Auftrag in Zone 1
			unlocked_zone += 1
			prog.erase("hecke")
			_ensure_auftraege()  # Runde 209: zu alte Lieferungen gegen passende tauschen
		"magnet": magnet_level += 1
		"papagei":
			prog.papagei = papagei_lvl() + 1
			sync_prog.rpc(prog)
		"kapi", "gleiter", "haken", "ab_wirbel", "ab_abprall", "ab_sog", "ab_stampf", "ab_wut", "ab_riese":
			prog[kind] = int(prog.get(kind, 0)) + 1
			sync_prog.rpc(prog)
		"hain": hain_open = true
		"weapon":
			weapon_level += 1
			book_add("waffe_%d" % (weapon_level - 1))
		"dorf":
			prog.dorf = dorf_lvl() + 1
			sync_prog.rpc(prog)
		"basis":
			wood_store -= int(BASE_LEVELS[base_level].wood)
			base_level += 1
			_clear_camp.call_deferred(true)
		_:
			fab_apply(kind)
	rueckgabe.merken(sender, kind, price)
	rueckgabe.neue_zone() if kind == "zone" else rueckgabe.kurz_vorher(kind, price)
	_send_team(0, "%s hat %s gekauft!" % [who, what])
	buy_fx.rpc(kind)
	if not schmiede2.still:
		haende.kauf.rpc_id(sender, kind)  # Update 106: Münzen aus der Hand geben, Ware nehmen
	if kurz:  # nur Funken am Schleifstein, die grosse Schmiede-Szene gibt es für die neue Axt
		schmiede2.kurz.rpc(sender, "Geschliffen!" if tool_level % 5 == 1 else "Veredelt!", alt_s, tool_dmg_fuer(sender))
	elif kind == "tool":  # Update 81: Probeschlag mit alt gegen neu
		gh.probe.rpc_id(sender, alt_dmg, str(TOOL_TIERS[tool_tier()].name), tool_level + 1)
	elif kind == "zone":
		gh.zone_moment.rpc(unlocked_zone)
		gh.karten_start()
	if schmiede2.still or kurz:
		pass  # Update 106: am Amboss mit den Händen geschmiedet, keine zweite Szene
	elif kind == "tool":  # Update 39: Hand-Animation am Amboss fuer den Kaeufer
		craft_anim.rpc_id(sender, "Tool%d" % tool_m(tool_tier()), "NEU: %s" % TOOL_TIERS[tool_tier()].name, "schmieden")
	elif kind == "weapon":
		craft_anim.rpc_id(sender, str(WEAPONS[weapon_level - 1].model), "NEU: " + str(WEAPONS[weapon_level - 1].name), "schmieden")
	if kind == "zone":
		var neu: String = baustellen.neu_satz(unlocked_zone)  # Update 178: aus der echten Liste, nicht fest getippt
		if neu != "":
			notify.rpc(neu)
		var tips := {FAB_ZONE: "NEU: Die Mine und die Fabrik!",
			7: "NEU: Mine Etage 2, die Zwergen-Hallen mit der alten Zwergen-Schmiede!", 10: "NEU: Mine Etage 3, die Lava- und Kristallhöhle mit der Gruft der Zwerge!"}
		if tips.has(unlocked_zone):
			notify.rpc(tips[unlocked_zone])


@rpc("authority", "call_local", "reliable")
func hecke_fx() -> void:
	overlay_jetzt = true
	_hud_punch()
	if local_player and zone_at(local_player.global_position) <= 2:
		play_sfx("chop", null, -2.0, 0.8)
		play_sfx("buy", null, -4.0, 1.0)


@rpc("authority", "call_local", "reliable")
func buy_fx(kind: String) -> void:
	overlay_jetzt = true
	play_sfx("buy", null, 0.0, 1.0)
	if schau:
		schau.kauf(kind)  # Update 82
	if local_player:  # v29: Konfetti bei jedem Kauf
		confetti_at(local_player.global_position + Vector3(0, 2.2, 0))
	_hud_punch()
	if local_player and kind == "zone":
		float_text(local_player.global_position + Vector3(0, 3, 0), "ZONE %d OFFEN!" % unlocked_zone, Color(0.5, 1, 0.5), 120)


## Update 39: kurze Ego-Szene mit Haenden (craft3d.gd) beim Schmieden, Waffen-Kauf, Runen und Schaerfen
@rpc("authority", "call_local", "reliable")
func craft_anim(model: String, text: String, style: String) -> void:
	if DisplayServer.get_name() == "headless" or von_oben() or not cfg.get("hand_anim", true):
		return
	var c = load("res://craft3d.gd").new()
	c.setup(self, model, text, style)
	ui_root.add_child(c)  # ueber allem, auch wenn das Laden-Fenster zugeht
	c.move_to_front()


@rpc("any_peer", "call_local", "reliable")
func req_auction() -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var p := _player(sender)
	var n: int = carry.get(sender, 0)
	if p == null:
		return
	if n <= 0 or _flat(p.global_position).distance_to(_flat(station_pos.auktion)) > 9.0:
		_tell(sender, "Bring erst Holz im Rucksack mit!")
		return
	var pname: String = p.player_name
	var val: float = float(carry_val.get(sender, 0.0)) * sell_mult(sender)  # wie an der Säge
	_set_carry_list(sender, [])
	notify.rpc("Auktion: %s bietet %d Holz an... wer bietet mehr?" % [pname, n])
	var mults := [0.2, 0.5, 0.8, 1.0, 1.3, 1.7, 2.5, 4.0]  # v29: im Schnitt nur noch knapp ueber Saegewerk
	var weights := [12, 16, 20, 20, 14, 9, 6, 3]
	var r := randi() % 100
	var mult := 1.0
	for i in mults.size():
		r -= weights[i]
		if r < 0:
			mult = mults[i]
			break
	if halle.gratis() or halle.steam_gast.has(sender):  # ohne Glückssache: je voller der Rucksack, desto höher bieten die Tiere
		mult = 0.95 + 0.2 * clampf(n / float(maxi(1, bag_cap(sender))), 0.0, 1.0)
	if spiel:
		spiel.auktion_start(n, val, mult)  # C7: Tiere bieten, Tafel zählt hoch, Hammer
	await get_tree().create_timer(6.0).timeout
	if not in_game:
		return
	money += val * mult
	if stats.has(pname):
		stats[pname]["holz"] = stats[pname].get("holz", 0) + n
	_send_team(0, "Auktion: %d Holz von %s für %s verkauft (x%.1f)%s" % [n, pname, fmt(val * mult), mult, "  JACKPOT!" if mult >= 3.0 else ""])


@rpc("any_peer", "call_local", "reliable")
func req_spin() -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var p := _player(sender)
	var cost := spin_cost()
	if p == null or _flat(p.global_position).distance_to(_flat(station_pos.rad)) > 9.0 or wheel.has_meta("spinning"):
		return
	var gratis: bool = spiel != null and spiel.gratis(sender, "rad")  # C7: einmal am Tag gratis
	if halle.gratis() and not gratis:
		_tell(sender, "Morgen dreht sich das Rad wieder für dich")
		return
	if money < cost and not gratis:
		_tell(sender, geld_fehlt(cost))
		return
	var pname: String = p.player_name
	if gratis:
		spiel.gratis_weg(sender, "rad")
	else:
		money -= cost
	_send_team(0, "")
	wheel.set_meta("spinning", true)
	var r := randf()  # Update 89: Ergebnis vorher auslosen, damit Klang und Konfetti dazu passen
	if spiel:
		spiel.rad_dreh.rpc(spiel.rad_feld(r))  # C7: echtes Rad bleibt auf dem Gewinn-Feld stehen
	else:
		spin_wheel.rpc(r >= 0.5)
	await get_tree().create_timer(3.2).timeout
	if not in_game:
		return
	wheel.remove_meta("spinning")
	var msg := ""
	if r < 0.5:  # v29: im Schnitt verliert man jetzt (vorher +55 % pro Dreh = unendlich Geld)
		msg = "Niete! Das Rad hat %s gefressen." % fmt(cost) if not gratis else "Niete beim Gratis-Dreh. Um Mitternacht (echte Uhr) gibt es den nächsten!"
		funktionen.pech.reinfall(sender)
	elif r < 0.7:
		money += cost * 2.0
		msg = "Doppelt! +%s" % fmt(cost * 2.0)
	elif r < 0.78:
		money += cost * 3.0
		msg = "Dreifach! +%s" % fmt(cost * 3.0)
	elif r < 0.9:
		_give(sender, "kokos", 2)
		_give(sender, "melone", 2)
		msg = "Fruchtkorb: 2 Kokosnüsse und 2 Melonen!"
	elif r < 0.99:
		_give(sender, "gold", 1)
		msg = "Eine Goldene Frucht!"
	else:
		money += cost * 20.0
		msg = "JACKPOT x20!!! +%s" % fmt(cost * 20.0)
	_send_team(0, "Glücksrad (%s): %s" % [pname, msg])


@rpc("authority", "call_local", "reliable")
func spin_wheel(gut: bool = true) -> void:
	var tw := create_tween()
	tw.tween_property(wheel, "rotation:z", wheel.rotation.z + TAU * 6.0 + randf() * TAU, 3.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(func():
		if not gut:  # Niete: kein Glücksklang, nur ein trauriges Plopp
			play_sfx("pop", wheel.global_position, -2.0, 0.6)
			return
		for c in [Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.3, 0.8, 0.4), Color(0.3, 0.6, 1), Color(0.9, 0.4, 0.9)]:
			chips(wheel.global_position, c, 8)
		play_sfx("geldregen", wheel.global_position, 6.0, 1.0))


@rpc("any_peer", "call_local", "reliable")
func req_temple(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= TEMPLES.size():
		return
	var sender := _sender()
	var p := _player(sender)
	if p == null or not temple_ready[i] or _flat(p.global_position).distance_to(_flat(TEMPLES[i])) > 10.0:
		return
	var zone := zone_at(TEMPLES[i])
	if zone > unlocked_zone:
		_tell(sender, "Dieser Tempel liegt in einer gesperrten Zone.")
		return
	temple_ready[i] = false
	set_temple.rpc(i, false)
	var r := randf()
	var msg := ""
	if r < 0.4:
		_give(sender, "juwel", 1)
		msg = "ein Tempel-Juwel"
	elif r < 0.7:
		_give(sender, "gold", 1)
		msg = "eine Goldene Frucht"
	else:
		var g := zone_value(unlocked_zone) * 30.0 * lohn_mult()
		money += g
		msg = "%s Gold-Münzen" % fmt(g)
	_send_team(0, "%s hat im Tempel %s gefunden!" % [p.player_name, msg])
	await get_tree().create_timer(300.0).timeout
	if in_game:
		temple_ready[i] = true
		set_temple.rpc(i, true)


@rpc("authority", "call_local", "reliable")
func set_temple(i: int, ready: bool) -> void:
	if i < 0 or i >= temple_ready.size():
		return
	temple_ready[i] = ready
	var m: StandardMaterial3D = temple_chests[i].material_override
	m.emission_enabled = ready
	m.albedo_color = Color(1, 0.8, 0.2) if ready else Color(0.4, 0.35, 0.3)
	temple_chests[i].visible = ready  # Update 149: Schatz geholt = Truhe leer


@rpc("authority", "call_local", "reliable")
func sync_temples(r: PackedByteArray) -> void:
	for i in mini(r.size(), temple_ready.size()):
		set_temple(i, r[i] == 1)


# ---------------------------------------------------------------- Host-Takt: Affen, Fruechte, Speichern

func _server_tick(delta: float) -> void:
	autosave_acc += delta
	if autosave_acc >= netzwelt.speicher_takt(multiplayer.get_peers().size()) and not funktionen.bandheld.ruhe.wartet(autosave_acc):
		autosave_acc = 0.0
		save_game(true)
	if speicher_auftrag >= 0 and WorkerThreadPool.is_task_completed(speicher_auftrag):
		_speichern_fertig()
	if double_until > 0.0:
		double_until = maxf(0.0, double_until - delta)
		if double_until == 0.0:
			_send_team(0, "Doppeltes Geld ist vorbei.")
	stats_acc += delta
	if stats_acc > 3.0:
		stats_acc = 0.0
		sync_stats.rpc(stats)
		_send_team(0, "")
	fruit_acc += delta
	if fruit_acc > 6.0:  # ab und zu liegt Obst unter Baeumen
		fruit_acc = 0.0
		var fruits := 0
		for d in drops.values():
			if d.type != "holz":
				fruits += 1
		if fruits < 80:
			for tries in 10:
				var i := randi() % t_pos.size()
				if t_state[i] == 0 and t_zone[i] >= 1 and t_zone[i] <= unlocked_zone:
					var r := randf()
					_server_spawn_drop(tree_pos(i) + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), "gold" if r < 0.03 else ("melone" if r < 0.4 else "kokos"), 0)
					break
	_specials_tick(delta)
	_koenig_tick(delta)
	_event_tick(delta)
	_parrot_tick(delta)
	_interest_tick(delta)
	_track_money()
	_fab_tick(delta)
	_market_tick(delta)
	_workers_tick(delta)
	_ship_tick(delta)
	monkey_acc += delta
	while monkey_acc >= 0.05:
		monkey_acc -= 0.05
		_affen_schritt()
	monkey_send_acc += delta
	if monkey_send_acc >= 0.1:
		monkey_send_acc = 0.0
		var pos := PackedVector3Array()
		var st := PackedByteArray()
		for m in monkeys:
			pos.append(m.pos)
			st.append((1 if m.hold else 0) + (2 if m.state == "ko" else 0) + (4 if m.state == "sleep" else 0) + (8 if m.hat else 0) + funktionen.affenbande.bits(m))
		sync_monkeys.rpc(pos, st)
		uhr_takt += 1
		if uhr_takt % 10 == 0:   # nicht nach Bildern zählen: zusammen mit dem Affen-Takt konnte das je nach Bildrate ausfallen
			sync_time.rpc(day_time, zeit())


## Update 158: Affen, die weit weg von allen Spielern sind, denken nur jeden 5. Schritt (dafür 5-mal so lang).
const AFFE_FERN := 60.0
var affen_takt := 0


func _affen_schritt() -> void:
	affen_takt += 1
	for i in monkeys.size():
		var m: Dictionary = monkeys[i]
		var dran := (affen_takt + i) % 5 == 0
		if m.get("fern", false) and not dran:
			continue
		_monkey_step(i, 0.25 if m.get("fern", false) else 0.05)
		if dran:
			var fern := true
			for pl in players_node.get_children():
				fern = fern and _flat(pl.global_position).distance_squared_to(m.pos) > AFFE_FERN * AFFE_FERN
			m["fern"] = fern


func _monkey_step(i: int, dt: float) -> void:
	if shot_freeze and (i < 3 or i == 7):  # Screenshot: Affen bleiben stehen, animieren aber weiter
		return
	var m: Dictionary = monkeys[i]
	if m.state == "griff":  # jemand hat ihn am Schwanz (schleichen.gd)
		return
	if funktionen.affenbande.steht(m):  # Update 163: hackt nach oder winkt
		m.cd = maxf(0.0, m.cd - dt)
		return
	m.cd = maxf(0.0, m.cd - dt)
	m.timer -= dt
	var speed := 3.0
	match m.state:
		"ko":
			if m.timer <= 0.0:
				m.state = "wander"
				m.hp = 3
				m.cd = 6.0
			return
		"sleep":  # Update 40: nachts schlafen die Affen
			if not is_night():
				m.state = "wander"
				m.cd = 3.0
			return
		"wander":
			if is_night() and not m.hold:
				m.state = "sleep"
				return
			if m.timer <= 0.0 or m.pos.distance_to(m.target) < 1.0:
				var a := randf() * TAU
				m.target = m.pos + Vector3(cos(a), 0, sin(a)) * randf_range(6.0, 20.0)
				m.timer = randf_range(4.0, 10.0)
			if m.cd <= 0.0 and not m.hold and not anfangs_ruhe():
				var best := 0
				var best_d := 16.0
				for pl in players_node.get_children():
					if int(carry.get(pl.peer_id, 0)) <= 0 or _srv_buff(pl.peer_id, "monkey") or funktionen.affenbande.mag_ruhe(pl.peer_id) or not schleichen.sieht(m, pl) or (totems and totems.abwehr(pl.global_position)):  # C7: Abwehr-Totem
						continue
					var d: float = _flat(pl.global_position).distance_to(m.pos)
					if d < best_d and zone_at(pl.global_position) == m.zone:
						best = pl.peer_id
						best_d = d
				if best != 0 and randf() < 0.15 * kg_gunst() + 0.06 * u("affenfreund"):  # Update 40: der Affen-Koenig ist euch wohlgesonnen
					m.cd = 6.0
				elif best != 0:
					m.state = "chase"
					m.victim = best
		"chase":
			speed = 6.0
			var v := _player(m.victim)
			if v == null or int(carry.get(m.victim, 0)) <= 0 or funktionen.affenbande.mag_ruhe(m.victim) or _flat(v.global_position).distance_to(m.pos) > 24.0:
				m.state = "wander"
				m.cd = 4.0
			else:
				m.target = _flat(v.global_position)
				if m.pos.distance_to(m.target) < 1.6:
					var lst: Array = carry_list.get(m.victim, [[0, 10.0]])
					var log: Array = lst.pop_back() if not lst.is_empty() else [0, 10.0]
					m.stolen = float(log[1])
					m.stolen_zone = int(log[0])
					_set_carry_list(m.victim, lst)
					if not m.hat and randf() < 0.4:
						m.hat = true
						_stat(m.victim, "hutklau", 1)  # Update 162: Lade-Bild und Rückblick
						funktionen.affenbande.hut_geklaut(i, m.victim)  # Update 163: Langfinger Lothar behält den Hut
					# Update 40: ...und setzt sich manchmal deine Muetze auf
					notify.rpc(("Ein Affe hat %s ein Holz UND die Mütze geklaut! Hau oder schieß ihn!" if m.hat else "Ein Affe hat %s ein Holz geklaut! Hau oder schieß ihn!") % v.player_name)
					monkey_fx.rpc(i, "kicher")
					m.hold = true
					m.state = "flee"
					m.timer = 8.0
					m.flee_from = m.target
					draussen.spaet.nest.dieb(m)
		"flee":
			speed = 7.5
			if draussen.spaet.nest.heim(i, m, dt):
				speed = m.nest_v
			else:
				var away: Vector3 = m.pos - m.flee_from
				away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
				m.target = m.pos + away * 5.0
			if m.timer <= 0.0:
				if m.hold:
					m.hold = false
					_server_spawn_drop(m.pos, "holz", m.stolen, m.get("stolen_zone", 0))
				m.state = "wander"
				m.cd = 8.0 if kg_gunst() > 0 else 5.0  # ohne Tribut klauen sie oefter
	var bb := _zone_band(m.zone)
	var mq := _dist_c(m.pos)
	m.heim = maxf(0.0, m.get("heim", 0.0) - dt)
	var heimweg: bool = m.heim > 0.0 and (mq < bb.x or mq > bb.y)  # weit geworfen (schleichen.gd): läuft zurück
	if heimweg:
		speed = 11.0
		m.target = _at_q(atan2(m.pos.z - CENTER.z, m.pos.x - CENTER.x), clampf(mq, bb.x + 2.0, bb.y - 2.0)) + Vector3(0, m.pos.y, 0)
	var to: Vector3 = m.target - m.pos
	if to.length() > 0.05:
		var alt: Vector3 = m.pos
		m.pos = lplan.affe(m, speed * dt, dt)
		to = m.pos - alt  # schaut dahin, wo er wirklich läuft
	mq = _dist_c(m.pos)
	if not heimweg and (mq < bb.x or mq > bb.y):
		m.pos = _at_q(atan2(m.pos.z - CENTER.z, m.pos.x - CENTER.x), clampf(mq, bb.x, bb.y)) + Vector3(0, m.pos.y, 0)
	m.node.position = m.pos
	m.held.visible = m.hold
	if to.length() > 0.02:
		m.node.rotation.y = atan2(-to.x, -to.z)


@rpc("authority", "unreliable_ordered")
func sync_monkeys(pos: PackedVector3Array, st: PackedByteArray) -> void:
	for i in mini(monkeys.size(), mini(pos.size(), st.size())):
		var m: Dictionary = monkeys[i]
		var to: Vector3 = pos[i] - m.pos
		if to.length() > 0.05:
			m.node.rotation.y = atan2(-to.x, -to.z)
		m.pos = pos[i]
		m.hold = (st[i] & 1) == 1
		m.hat = (st[i] & 8) == 8
		if st[i] >= 16:  # Update 163: hackt nach (1) oder winkt (2)
			m["spass"] = st[i] >> 4
			m["spass_bis"] = Time.get_ticks_msec() + 300
		if (st[i] & 2) == 2:
			m.state = "ko"
		elif (st[i] & 4) == 4:
			m.state = "sleep"
		elif m.state == "ko" or m.state == "sleep":
			m.state = "wander"
		m.held.visible = m.hold


func _physics_process(delta: float) -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.is_server():
		return
	for m in monkeys:
		m.node.position = m.node.position.lerp(m.pos, minf(1.0, delta * 10.0))


## Affe getroffen (Axt: weapon -1, sonst Waffen-Index)
@rpc("any_peer", "call_local", "reliable")
func req_hit_monkey(i: int, weapon: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= monkeys.size() or weapon >= weapon_level:
		return
	if weapon == -2 and not prog.get("excal", false):  # Update 85: Schwert nur, wenn es aus dem Stein gezogen ist
		weapon = -1
	var sender := _sender()
	var p := _player(sender)
	var m: Dictionary = monkeys[i]
	if p == null or m.state in ["ko", "griff"]:
		return
	var reach: float = 6.0 if weapon < 0 else WEAPONS[weapon].range + 3.0
	var cd: float = 0.3 if weapon < 0 else WEAPONS[weapon].cd * 0.7
	var now := Time.get_ticks_msec()
	if _flat(p.global_position).distance_to(m.pos) > reach or now - int(last_shot.get(sender, 0)) < cd * 1000.0:
		return
	last_shot[sender] = now
	m.hp -= (3 if weapon == -2 else 1) if weapon < 0 else int(WEAPONS[weapon].dmg) + zw_lvl("klinge")
	if affen:
		affen.treffer(i, weapon)  # Update 110: witzige Reaktion je Waffe
	if m.hold:
		m.hold = false
		_server_spawn_drop(m.pos + Vector3(0, 0, 1), "holz", m.stolen, m.get("stolen_zone", 0))
		notify.rpc("%s hat dem Affen das Holz wieder abgenommen!" % p.player_name)
	if m.hp <= 0:
		m.state = "ko"
		m.timer = 25.0
		m.hat = funktionen.affenbande.traegt_hut(i)
		_server_spawn_drop(m.pos + Vector3(1, 0, 0), "gold" if randf() < (0.1 if kg_gunst() >= 3 else 0.05) else "banane", 0)
		if m.gold:  # Update 40: Goldaffe laesst Muenzen regnen
			var gb := zone_value(unlocked_zone) * 8.0 * lohn_mult()
			money += gb
			_server_spawn_drop(m.pos + Vector3(-1, 0, 0), "gold", 0)
			notify.rpc("%s hat den GOLDAFFEN erwischt! +%s Geld!" % [p.player_name, fmt(gb)])
			book_add("goldaffe")
		else:
			notify.rpc("%s hat einen Affen K.O. gehauen! Er hat etwas fallen lassen." % p.player_name)
		prog_event("affen", 1.0)
		book_add("affe")
	else:
		m.state = "flee"
		m.flee_from = _flat(p.global_position)
		m.timer = 4.0
		m.cd = 10.0


@rpc("any_peer", "call_local", "unreliable")
func show_shot(from: Vector3, to: Vector3, weapon: int) -> void:
	if not from.is_finite() or not to.is_finite() or from.distance_to(to) > 60.0 or weapon < 0 or weapon >= WEAPONS.size():
		return
	if affen:
		affen.wurf_fx(weapon)  # Update 110: Wurf mit Schwung (Arm, Ego-Sicht)
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh("res://models/werkzeug.glb", WEAPONS[weapon].proj)
	add_child(mi)
	mi.position = from
	if from.distance_to(to) > 0.1 and absf((to - from).normalized().y) < 0.99:
		mi.look_at_from_position(from, to, Vector3.UP)
		if WEAPONS[weapon].proj == "ProjHaken":
			mi.rotate_object_local(Vector3.RIGHT, -PI / 2)  # Haken-Spitze zeigt nach vorne
	var t := clampf(from.distance_to(to) / 40.0, 0.05, 0.6)
	var tw := create_tween()
	tw.tween_property(mi, "position", to, t)
	if WEAPONS[weapon].get("zurueck", false):  # Saegeblatt dreht sich und fliegt zurueck
		create_tween().tween_property(mi, "rotation:y", mi.rotation.y + TAU * 4.0, t * 2.0)
		tw.tween_property(mi, "position", from, t)
	elif WEAPONS[weapon].get("dreh", false):  # Beil und Stamm ueberschlagen sich im Flug
		create_tween().tween_property(mi, "rotation:x", mi.rotation.x - TAU * 3.0, t)
	tw.tween_callback(mi.queue_free)


# ---------------------------------------------------------------- Speichern

## Ab Spielstand-Version 4 gibt es mehr Waffen: alter Speer (2) ist jetzt Index 3
func _old_weapon(data: Dictionary) -> int:
	var w := int(data.get("weapon", 0))
	return 3 if int(data.get("version", 0)) < 4 and w >= 2 else w


var speicher_auftrag := -1       # Neben-Thread: das Speichern zwischendurch schreibt gerade
var speicher_text := ""
var speicher_ok := true


## Das Schreiben, das nebenbei läuft, zu Ende bringen
func _speichern_fertig() -> void:
	if speicher_auftrag < 0:
		return
	WorkerThreadPool.wait_for_task_completion(speicher_auftrag)
	speicher_auftrag = -1
	_gespeichert(speicher_ok, speicher_text)
	speicher_text = ""


## true = der Stand liegt sicher auf der Platte. nebenbei: das Schreiben und Nachlesen hält das Bild nicht an, das Ergebnis kommt mit
## _speichern_fertig(). Jedes andere Speichern wartet darauf, es schreiben also nie zwei zugleich.
func save_game(nebenbei := false) -> bool:
	if multiplayer.multiplayer_peer == null or not multiplayer.is_server() or kreativ.an:
		return false
	_speichern_fertig()
	var t0 := Time.get_ticks_usec()
	netzwelt.vor_speichern()
	var text := SPEICHER.als_text(spielstand())
	if nebenbei:
		speicher_text = text
		var pfad := save_path
		speicher_auftrag = WorkerThreadPool.add_task(func(): speicher_ok = SPEICHER.schreiben(pfad, text), false, "Speichern")
		netzwelt.speicher_ms = (Time.get_ticks_usec() - t0) / 1000.0
		return true
	var ok := SPEICHER.schreiben(save_path, text)
	netzwelt.speicher_ms = (Time.get_ticks_usec() - t0) / 1000.0
	return _gespeichert(ok, text)


func _gespeichert(ok: bool, text: String) -> bool:
	if not ok:
		notify_local("Speichern hat nicht geklappt. Schau nach, ob auf deinem Gerät noch Platz frei ist.")
		return false
	netzwelt.speicher_n += 1
	netzwelt.gespeichert(text)
	if komfort and in_game:
		komfort.gespeichert.rpc()  # Update 70: kleine Speicher-Anzeige
	return true


## Host: alles, was in den Spielstand gehört
func spielstand() -> Dictionary:
	var named_inv: Dictionary = Engine.get_meta("saved_inv", {}).duplicate()
	for peer in inv:
		named_inv[_pname(peer)] = inv[peer]
	var felled := PackedInt32Array()  # gefaellte Baeume bleiben weg (ausser im Hain)
	var fi := t_state.find(1)  # Update 158: springt von Lücke zu Lücke statt durch alle Bäume (jedes Speichern ruckelte)
	while fi >= 0:
		if t_zone[fi] != 0 and t_zone[fi] <= MAX_ZONE:
			felled.append(fi)
		fi = t_state.find(1, fi + 1)
	return {"version": 4, "map": 2, "money": money, "tool": tool_level, "bag": bag_level, "mill": mill_level,
		"zone": unlocked_zone, "magnet": magnet_level, "hain": hain_open, "won": won, "weapon": weapon_level, "stats": stats, "inv": named_inv,
		"helpers": helpers, "time": Time.get_unix_time_from_system(), "trees": t_pos.size(),
		"felled": Marshalls.raw_to_base64(felled.to_byte_array()) if not felled.is_empty() else "",
		"wood": wood_store, "base": base_level, "trophies": trophies, "pieces": _pieces_data(),
		"fab_open": fab_open, "fab_lvl": fab_lvl, "fab_helper": fab_helper, "fab_power": fab_power, "fab_lager": fab_lager, "fab_ware": fab, "market": market,
		"blades": blades, "talents": talents, "season": season, "season_earned": season_earned, "prog": prog.merged({"mitnahme": netzwelt.mitnahme(), "auftrag_geheim": funktionen.auftrag.geheim if funktionen else {}, "geraete": netzwelt.geraete, "frisch": rueckgabe.stand(),
			"waechter_kampf": waechter.sichern() if waechter else {}, "nebel_lauf": waechter.lauf_sichern() if waechter else {}, "konzert_lauf": funktionen.konzert.sichern() if funktionen else {}}, true)}


func load_game() -> void:
	var gelesen: Dictionary = SPEICHER.lesen(save_path)
	SPEICHER.aufraeumen(save_path)
	var data: Dictionary = gelesen.daten
	if data.is_empty():
		if gelesen.ersatz:
			notify_local("Dieser Spielstand ist leider kaputt und es gibt keinen früheren. Du fängst neu an.")
		return
	SACHEN.spielstand(data)  # vor allem anderen: danach gibt es die alten Kennungen nicht mehr
	if gelesen.ersatz:
		notify_local("Dein letzter Spielstand war kaputt, deshalb spielst du jetzt mit dem Stand davor weiter.")
	var hl = data.get("helpers", [])
	var old_map := int(data.get("map", 1)) < 2  # Update 49: Spielstand von der kleinen Karte mit 15 Zonen
	var umgebaut: bool = lplan.umbau(data)  # Update 132: Camp von früher
	var zone_in := int(data.get("zone", 1))
	if old_map:
		zone_in = OLD_ZONE[clampi(zone_in, 1, OLD_ZONE.size() - 1)]
	sync_team([float(data.get("money", 0)), int(data.get("tool", 0)), int(data.get("bag", 0)), int(data.get("mill", 0)),
		zone_in, int(data.get("magnet", 0)), bool(data.get("won", false)), _old_weapon(data), 0.0,
		hl if typeof(hl) == TYPE_ARRAY else [], bool(data.get("hain", false)), int(data.get("wood", 0)), int(data.get("base", 1)),
		data.get("trophies", []) if typeof(data.get("trophies")) == TYPE_ARRAY else [], int(data.get("blades", 0)),
		data.get("talents", {}) if typeof(data.get("talents")) == TYPE_DICTIONARY else {}, int(data.get("season", 1)), float(data.get("season_earned", 0.0))], "Spielstand geladen.")
	tracked_money = money
	prog = _prog_default()
	if typeof(data.get("prog")) == TYPE_DICTIONARY:
		if data.prog.get("turm") is Dictionary:   # früher teilten sich Leuchtturm und Wackel-Turm einen Platz
			data.prog["leuchtturm"] = data.prog.turm
			data.prog.erase("turm")
		if data.prog.get("stempel") is Dictionary:  # Update 198 und 199: Milas Stempel lagen auf dem Platz der Stempelkarte vom Auftragsbrett
			data.prog["wanderst"] = data.prog.stempel
			data.prog.erase("stempel")
		if not data.prog.has("boni"):  # Update 197: 25 kleine Stufen sind jetzt 12, die man spürt
			for d in [data.prog.get("upg", {})] + data.prog.get("upg_von", {}).values():
				if d.has("schaerfe"):
					d["schaerfe"] = ceili(int(d.schaerfe) * 12 / 25.0)
		for k in data.prog:  # v19-Fix: auch Level, Upgrades, Lieblingsaxt usw. laden (vorher gingen sie verloren)
			if not prog.has(k) or typeof(data.prog[k]) == typeof(prog[k]):
				prog[k] = data.prog[k]
		prog.streak = int(data.prog.get("streak", 0))  # aus der Datei kommt eine Kommazahl, die Serie fing darum jeden Tag wieder bei 1 an
	for k in ["licht", "bilder", "schaetze", "sternbilder", "puzzle", "enten", "spalten", "lieder"]:
		if prog.get(k) is Array:
			prog[k] = _nummern(prog[k])
	for wer in prog.get("kapitel", {}):
		prog.kapitel[wer] = _nummern(prog.kapitel[wer])
	if prog.get("nacht") is Dictionary:
		for k in ["arten", "gepflueckt"]:
			prog.nacht[k] = _nummern(prog.nacht.get(k, []))
	rueckgabe.laden(prog.get("frisch"))
	if int(prog.get("waechter", 0)) > unlocked_zone + 1 and not kreativ.an:  # neue Runde von früher: da blieben alle Wächter weg
		prog["waechter"] = unlocked_zone
	if season >= 2 and not prog.has("rxp"):  # mitten in einer Runde von früher: es fehlt nur, was die nächste Zone braucht
		prog["rxp"] = runden_xp(lvl_fuer_zone(unlocked_zone))
	if season >= 2 and not prog.has("boni0"):
		prog["boni0"] = boni_fest() / zwischen(BONI_Z, BONI_2, unlocked_zone)
	boni_frisch()
	if old_map:
		_migrate_zones_49()
	if typeof(data.get("pieces")) == TYPE_ARRAY:
		sync_pieces(data.pieces)
	if umgebaut:
		lplan.nach_umbau()
	if typeof(data.get("fab_lvl")) == TYPE_ARRAY:
		sync_fab({"open": bool(data.get("fab_open", false)), "lvl": data.fab_lvl, "helper": data.get("fab_helper", fab_helper), "power": data.get("fab_power", 0), "lager": data.get("fab_lager", 0)})
	if data.get("fab_ware") is Dictionary:  # was gerade in den Maschinen steckt
		for k in fab:
			var w = data.fab_ware.get(k)
			if fab[k] is Array:
				if w is Array and w.size() == 2:
					fab[k] = [int(w[0]), float(w[1])]
			elif w is float or w is int:
				fab[k] = int(w)
	if typeof(data.get("market")) == TYPE_ARRAY and data.market.size() == MAX_ZONE + 1:
		market = data.market.duplicate()
	if int(data.get("trees", -1)) in [t_pos.size(), trees_base] and typeof(data.get("felled")) == TYPE_STRING:  # Update 43: Insel-Baeume haengen hinten dran
		var felled := Marshalls.base64_to_raw(data.felled).to_int32_array()
		for i in felled:
			if i >= 0 and i < t_pos.size():
				t_state[i] = 1
				t_hp[i] = 0.0
				_set_tree_visual(i)
	# Helfer-Plan: offline verdienen die Helfer nichts mehr (sie schlafen am Feuer)
	if typeof(data.get("stats")) == TYPE_DICTIONARY:
		stats = data.stats
		stats.keys().map(SPRACHE.person)
	if typeof(data.get("inv")) == TYPE_DICTIONARY:
		Engine.set_meta("saved_inv", data.inv)


## Aus der Datei kommen Kommazahlen, und [2.0] enthält für Godot keine 2: alles Gefundene galt nach dem Laden als neu.
## Was dadurch doppelt drin steht, fällt hier weg
func _nummern(l: Array) -> Array:
	var neu := []
	for x in l:
		if not int(x) in neu:
			neu.append(int(x))
	return neu


## Update 49: alte Zonen-Nummern (1..15, Inseln 16..18) im Sammelbuch, in der Meisterschaft und bei Auftraegen umrechnen
func _new_zone(z: int) -> int:
	if z >= 1 and z < OLD_ZONE.size():
		return OLD_ZONE[z]
	return MAX_ZONE + (z - 15) if z > 15 else z


func _migrate_zones_49() -> void:
	var book: Dictionary = prog.get("book", {})
	var nb := {}
	for k in book:
		var ks := str(k)
		nb["holz_%d" % _new_zone(int(ks.substr(5))) if ks.begins_with("holz_") else ks] = book[k]
	prog.book = nb
	var mast: Dictionary = prog.get("mast", {})
	var nm := {}
	for k in mast:
		nm[str(_new_zone(int(str(k))))] = mast[k]
	prog.mast = nm
	for a in prog.get("auf", []):
		if typeof(a) == TYPE_DICTIONARY and a.has("z"):
			a.z = _new_zone(int(a.z))
	notify_local("Die Karte ist jetzt riesig: 25 Zonen! Dein Fortschritt wurde umgerechnet, die Bäume sind nachgewachsen.")


## Gespeichertes Inventar geht an den Spieler mit demselben Namen zurueck
func _restore_inv(peer: int, pname: String) -> void:
	netzwelt.mitnahme_geben(peer, pname)
	var saved: Dictionary = Engine.get_meta("saved_inv", {})
	if saved.has(pname) and typeof(saved[pname]) == TYPE_DICTIONARY:
		var sack: Dictionary = inv.get_or_add(peer, {})
		for k in saved[pname]:
			if ITEMS.has(k):
				sack[k] = mini(int(sack.get(k, 0)) + int(saved[pname][k]), 999)  # dazu: gab es zwischen Verbinden und Namen schon ein Geschenk, ging sonst der ganze alte Rucksack verloren
		saved.erase(pname)
		_send_inv(peer)


# ---------------------------------------------------------------- Auto-Update

var update_neu := 0      # Update 88: bekannte neueste Version (0 = keine bekannt)
var update_url := ""
var update_laeuft := false
var update_liegt := 0    # fertig geladen und geprüft, wartet auf den Neustart


## Update 88 (Adrian: "nen Update knopf im Spiel das ich das Spiel nicht immer erst schließen muss"):
## im Menue wird wie bisher sofort geladen; im Spiel wird alle 5 Minuten nachgeschaut und im Esc-Menue
## steht dann "Jetzt updaten". Der Knopf speichert, laedt und startet das Spiel neu.
func _check_update(sofort := true) -> void:
	if PROBE.ist() or PLATTFORM.steam():  # Update 167: sonst würde aus der Probe das ganze Spiel. Bei Steam macht das Steam
		return
	var da: Dictionary = await ABLAGE.suchen(self)
	var latest: int = da.get("version", 0)
	if latest <= VERSION:  # auch 0: offline oder kein Update-Server, einfach weiterspielen
		return
	var neu := latest > update_neu
	sofort = sofort and not in_game and not oeffnet  # die Antwort kam erst, als er schon in seiner Welt war
	update_neu = latest
	update_url = da.pck
	if sofort and FileAccess.file_exists("user://update.pck") and FileAccess.get_file_as_string("user://update_version.txt").to_int() == latest \
			and Time.get_unix_time_from_system() - FileAccess.get_modified_time("user://update.pck") < 600.0:
		return  # gerade eingesetzt und trotzdem noch alt: der Server hinkt nach, sonst startet das Spiel immer wieder neu
	if FileAccess.file_exists("user://update_kaputt.txt") and FileAccess.get_file_as_string("user://update_kaputt.txt").to_int() == latest:
		if sofort:  # Update 196: startete hier nicht (boot.gd). Erst das nächste lädt wieder von selbst, dieses nur noch auf Knopfdruck
			_upd_status("Update %d wollte bei dir nicht starten. Du spielst mit Version %d weiter, bis das nächste Update da ist." % [latest, VERSION])
		return
	if sofort:
		if mobile and int(cfg.upd_handy) != 1:
			startmenu.update_frage()  # Update 158: ohne WLAN kostet das Datenvolumen
		else:
			_do_update()
	elif neu and in_game:
		notify_local("Update %d ist da!  Esc drücken: \"Jetzt updaten\" speichert und startet neu." % latest)
		if overlay_kind == "einstellungen":
			_fill_overlay()


func _upd_status(t: String) -> void:
	if is_instance_valid(menu_status) and menu_status.is_visible_in_tree():
		menu_status.text = t
	else:
		notify_local(t)


func _do_update() -> void:
	if update_laeuft or update_neu <= VERSION or update_url == "":
		return
	var gewollt := in_game  # Knopf im Esc-Menü; im Hauptmenü lädt es von selbst
	update_laeuft = true
	var latest := update_neu
	if in_game and multiplayer.is_server():
		save_game()
	if update_liegt != latest and not await _update_holen(latest):
		update_laeuft = false
		return
	Engine.set_meta("menu_msg", "Update %d ist drin!" % latest)
	for i in 2:
		if (in_game or oeffnet) and (mobile or not gewollt):  # er spielt inzwischen: nicht rauswerfen, boot.gd setzt es beim nächsten Start ein
			_upd_status("Update %d ist geladen. Beim nächsten Start ist es drin." % latest)
			update_laeuft = false
			return
		if i == 0 and not OS.has_feature("mobile"):
			_upd_status("Update auf Version %d geladen! Spiel startet neu..." % latest)
			await get_tree().create_timer(1.5).timeout
	if OS.has_feature("mobile"):  # kann sich nicht selbst neu starten
		_upd_status("Update %d ist geladen. Das Spiel geht jetzt zu, öffne es einfach noch einmal." % latest)
		await get_tree().create_timer(4.0).timeout
		if not in_game:
			get_tree().quit()
		return
	if not await netzwelt.geht() and in_game and multiplayer.is_server():
		save_game()  # was während des Ladens gespielt wurde
	var dir := ProjectSettings.globalize_path("user://")
	DirAccess.remove_absolute(dir + "update.pck")
	if DirAccess.rename_absolute(dir + "update.tmp", dir + "update.pck") == OK:
		_store_text("user://update_version.txt", str(latest))
		DirAccess.remove_absolute(dir + "update_pending.txt")
		OS.create_process(OS.get_executable_path(), [])
	elif OS.get_name() == "Windows":
		# Windows sperrt die gerade geladene update.pck: erst nach dem Beenden ersetzen.
		# Neue .exe (boot.gd) macht das beim Start, alte .exe bekommt dafuer ein kleines cmd-Skript.
		var w := dir.replace("/", "\\")
		var cmd := 'ping -n 3 127.0.0.1 >nul & move /y "%supdate.tmp" "%supdate.pck" >nul && (echo %d)>"%supdate_version.txt" & del "%supdate_pending.txt" & start "" "%s"' % [
			w, w, latest, w, w, OS.get_executable_path().replace("/", "\\")]
		OS.create_process("cmd.exe", ["/c", cmd])
	get_tree().quit()


## Lädt nach user://update.tmp und prüft jede Datei darin. true = liegt fertig da, der Zettel für boot.gd auch
func _update_holen(latest: int) -> bool:
	if FileAccess.file_exists("user://update_pending.txt"):  # sonst setzt boot.gd nach einem Abbruch die halbe Datei ein
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://update_pending.txt"))
	_upd_status("Lade Update %d..." % latest)
	var dl := HTTPRequest.new()
	add_child(dl)
	dl.download_file = "user://update.tmp"
	dl.use_threads = true  # sonst kommen je Bild nur 64 KB an, bei einem langsamen Rechner dauert es ewig
	dl.timeout = 1800.0  # auch langsames Internet kommt an; hängt es, bricht die Schleife ab
	var fertig := []
	dl.request_completed.connect(func(erg: int, code: int, _k, _b): fertig.append_array([erg, code]))
	if dl.request(update_url + "?v=%d" % latest) != OK:  # die Nummer verhindert, dass ein Zwischenspeicher die alte Datei schickt
		fertig = [HTTPRequest.RESULT_CANT_CONNECT, 0]
	var bytes := 0
	var still := 0.0
	while fertig.is_empty() and still < 30.0:
		await get_tree().create_timer(0.5).timeout
		var n := dl.get_downloaded_bytes()
		still = 0.0 if n > bytes else still + 0.5
		bytes = n
		if dl.get_body_size() > 0 and is_instance_valid(menu_status) and menu_status.is_visible_in_tree():
			menu_status.text = "Lade Update %d... %d %%" % [latest, bytes * 100 / dl.get_body_size()]
	dl.queue_free()
	if fertig.is_empty() or fertig[0] != HTTPRequest.RESULT_SUCCESS or fertig[1] != 200 or not UPDATEPRUEF.pck_ok("user://update.tmp"):
		if fertig.size() == 2 and fertig[0] == HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
			_upd_status("Das Update passt nicht mehr auf dein Gerät. Mach etwas Platz frei und starte das Spiel noch einmal.")
		else:
			_upd_status("Das Update kam nicht ganz an. Du spielst erst einmal mit Version %d weiter." % VERSION)
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://update.tmp"))
		return false
	_store_text("user://update_pending.txt", str(latest))
	update_liegt = latest
	return true


func _store_text(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()


# ---------------------------------------------------------------- Tests

# ---------------------------------------------------------------- Team-Basis: bauen, Truhe, Werkbank, Trophaeen

const PIECES := [
	{"name": "Holzboden", "cost": 4, "lvl": 1, "r": 2.0},
	{"name": "Holzwand", "cost": 6, "lvl": 1, "r": 2.0},
	{"name": "Fenster-Wand", "cost": 7, "lvl": 1, "r": 2.0},
	{"name": "Dach", "cost": 6, "lvl": 1, "r": 2.2},
	{"name": "Zaun", "cost": 3, "lvl": 1, "r": 2.0},
	{"name": "Bank", "cost": 4, "lvl": 1, "r": 1.2},
	{"name": "Tisch", "cost": 5, "lvl": 1, "r": 1.0},
	{"name": "Fackel", "cost": 5, "lvl": 1, "r": 0.4},
	{"name": "Blumenkübel", "m": "Blumenkuebel", "f": "blumenkuebel", "cost": 3, "lvl": 1, "r": 0.6},
	{"name": "Steinwand", "cost": 15, "lvl": 2, "r": 2.0},
	{"name": "Wachturm", "cost": 40, "lvl": 2, "r": 2.0},
	{"name": "Fahne", "cost": 12, "lvl": 2, "r": 0.5},
	{"name": "Brunnen", "cost": 60, "lvl": 3, "r": 1.8},
	{"name": "Baumhaus", "cost": 120, "lvl": 3, "r": 2.6},
	{"name": "Gold-Statue", "cost": 250, "lvl": 3, "r": 1.0},
	{"name": "Holzlager", "cost": 8, "lvl": 1, "r": 2.0},
	# v20: Blender-Modelle (art/basis.py, art/schreinerei.py)
	{"name": "Laterne", "cost": 4, "lvl": 1, "r": 0.5, "m": "Laterne"},
	{"name": "Gemüsebeet", "cost": 12, "lvl": 1, "r": 1.6, "m": "Beet", "info": "[E] ernten: alle 4 Minuten Obst"},
	{"name": "Ausguck", "cost": 50, "lvl": 2, "r": 2.0, "m": "Ausguck", "info": "[E] hochklettern"},
	{"name": "Aquarium", "cost": 30, "lvl": 2, "r": 1.3, "m": "Aquarium"},
	{"name": "Brücke", "cost": 15, "lvl": 2, "r": 3.0, "m": "Bruecke"},
	{"name": "Stuhl", "cost": 3, "lvl": 1, "r": 0.6, "m": "Stuhl", "f": "moebel"},
	{"name": "Schrank", "cost": 6, "lvl": 1, "r": 0.8, "m": "Schrank", "f": "moebel"},
	{"name": "Schaukelpferd", "cost": 8, "lvl": 2, "r": 0.9, "m": "Pferd", "f": "moebel"},
	{"name": "Holz-Thron", "cost": 60, "lvl": 3, "r": 1.0, "m": "Thron", "f": "moebel"},
	{"name": "Riesenbaum-Lager", "cost": 150, "lvl": 4, "r": 3.8, "m": "Riesenlager", "info": "Lager für 250 Stämme"},
	{"name": "Taverne", "cost": 300, "lvl": 4, "r": 4.6, "m": "Taverne", "info": "+5 % Geld fürs Team"},
	# Update 34 "Groesseres Camp" (art/camp2.py)
	{"name": "Tor", "cost": 6, "lvl": 1, "r": 2.0, "m": "Tor", "f": "camp2", "info": "Geht von allein auf, wenn jemand kommt"},
	{"name": "Wäscheleine", "cost": 3, "lvl": 1, "r": 1.6, "m": "Leine", "f": "camp2"},
	{"name": "Lichterkette", "cost": 4, "lvl": 1, "r": 1.6, "m": "Kette", "f": "camp2", "info": "Leuchtet nachts bunt"},
	{"name": "Werkzeugwand", "cost": 5, "lvl": 1, "r": 1.4, "m": "Werkzeugwand", "f": "camp2"},
	{"name": "Essensglocke", "cost": 8, "lvl": 1, "r": 1.0, "m": "Glockengestell", "f": "camp2", "info": "[E] läuten: ruft alle ins Camp"},
	{"name": "Briefkasten", "cost": 4, "lvl": 1, "r": 0.6, "m": "Briefkasten", "f": "camp2", "info": "[E] Post lesen"},
	{"name": "Baumhaus-Etage", "cost": 30, "lvl": 2, "r": 2.4, "m": "Etage", "f": "camp2", "info": "Plattform mit Treppe, man kann hoch"},
	{"name": "Zähler-Schild", "cost": 5, "lvl": 1, "r": 1.3, "m": "Zaehler", "f": "camp2", "info": "Zeigt, was euer Team geschafft hat"},
	{"name": "Kerbenpfosten", "cost": 2, "lvl": 1, "r": 0.5, "m": "Pfosten", "f": "camp2", "info": "Eine Kerbe pro 100 Bäume"},
	{"name": "Katzenkorb", "cost": 6, "lvl": 1, "r": 0.8, "m": "Korb", "f": "camp2", "info": "Mit Camp-Katze. [E] streicheln"},
	# Update 59 "Werkstatt & freies Bauen" (art/werkstatt.py, Logik in werkstatt.gd). "geld" = Deko-Shop, kostet Geld statt Holz
	{"name": "Treppe", "cost": 10, "lvl": 1, "r": 2.0, "m": "Treppe", "f": "werkstatt", "info": "Hoch auf Wände und Plattformen"},
	{"name": "Steg", "cost": 8, "lvl": 1, "r": 2.0, "m": "Steg", "f": "werkstatt", "info": "Holzsteg auf Pfählen, auch übers Wasser"},
	{"name": "Plattform", "cost": 20, "lvl": 1, "r": 2.0, "m": "Plattform", "f": "werkstatt", "info": "Zweiter Stock! Leiter vorne, oben weiterbauen"},
	{"name": "Glühwürmchen-Laterne", "cost": 6, "lvl": 1, "r": 0.6, "m": "GLaterne", "f": "werkstatt", "info": "Nachts schwirren Glühwürmchen drum herum"},
	{"name": "Hängematte", "cost": 12, "lvl": 1, "r": 1.8, "m": "Haengematte", "f": "werkstatt", "info": "[E] ausruhen: +10 % Schaden (3 min)"},
	{"name": "Zelt", "cost": 15, "lvl": 1, "r": 1.6, "m": "Zelt", "f": "werkstatt", "info": "[E] wird DEIN Zelt. Nickerchen: +15 % Schaden (6 min)"},
	{"name": "Vorratskeller", "cost": 40, "lvl": 2, "r": 1.6, "m": "Keller", "f": "werkstatt", "info": "Obst-Boni halten 50 % länger"},
	{"name": "Fass", "cost": 4, "lvl": 1, "r": 0.5, "m": "Fass", "f": "werkstatt"},
	{"name": "Kiste", "cost": 3, "lvl": 1, "r": 0.5, "m": "Kiste", "f": "werkstatt"},
	{"name": "Leiter", "cost": 3, "lvl": 1, "r": 0.4, "m": "Leiter", "f": "werkstatt", "info": "[Leertaste] an der Leiter: hochklettern"},
	{"name": "Gartenzwerg", "cost": 0, "geld": 4000.0, "lvl": 1, "r": 0.4, "m": "Gartenzwerg", "f": "werkstatt", "info": "Deko-Shop"},
	{"name": "Flamingo", "cost": 0, "geld": 6000.0, "lvl": 1, "r": 0.5, "m": "Flamingo", "f": "werkstatt", "info": "Deko-Shop"},
	{"name": "Teppich", "cost": 0, "geld": 5000.0, "lvl": 1, "r": 1.2, "m": "Teppich", "f": "werkstatt", "info": "Deko-Shop"},
	{"name": "Blumenampel", "cost": 0, "geld": 3000.0, "lvl": 1, "r": 0.6, "m": "Blumenampel", "f": "werkstatt", "info": "Deko-Shop"},
	{"name": "Windspiel", "cost": 0, "geld": 7000.0, "lvl": 1, "r": 0.6, "m": "Windspiel", "f": "werkstatt", "info": "Deko-Shop: klingt im Wind"},
	{"name": "Staffelei", "cost": 0, "geld": 15000.0, "lvl": 2, "r": 0.8, "m": "Staffelei", "f": "werkstatt", "info": "Deko-Shop"},
	{"name": "Totem", "cost": 0, "geld": 40000.0, "lvl": 2, "r": 0.6, "m": "Totem", "f": "werkstatt", "info": "Deko-Shop"},
	{"name": "Axt-Wand", "cost": 12, "lvl": 1, "r": 2.4, "m": "AxtWand", "f": "aexte", "info": "Zeigt eure Axt-Sammlung. [E] öffnen"},
	# Update 93 "Fließbänder & Lager" (art/foerder.py, Logik in foerder.gd). Fließband: Anfang + Ende klicken, 1 Holz je 2 m
	{"name": "Fließband", "cost": 1, "lvl": 1, "r": 0.6, "m": "BandStueck", "f": "foerder", "info": "Anfang klicken, Ende klicken. Geht auch an den Waldwegen"},
	{"name": "Einwurf-Trichter", "cost": 6, "lvl": 1, "r": 1.2, "m": "Trichter", "f": "foerder", "info": "An einen Bandanfang stellen. Rucksack und Schubkarren hier leeren"},
	{"name": "Lagerhalle", "cost": 40, "lvl": 1, "r": 3.6, "m": "Lagerhalle", "f": "foerder", "info": "+120 Platz im Holzlager. Bänder können hier enden"},
]
const WERK_T := 37  # erstes Bauteil aus werkstatt.glb
const CAMP2_T := 27  # erstes Bauteil aus camp2.glb
const TOR_T := 27
const GLOCKE_T := 31
const BRIEF_T := 32
const ETAGE_T := 33
const ZAEHLER_T := 34
const KERBEN_T := 35
const KORB_T := 36
const BEET_T := 17
const AUSGUCK_T := 18
const BIG_RACK_T := 25
const BIG_RACK_CAP := 250
const TAVERNE_T := 26
const BEET_TIME := 240.0
var beet_t := {}  # Host: Bauteil-ID -> Zeit der letzten Ernte
const RACK_T := 15        # Bauteil-Index des Holzlagers
const RACK_CAP := 30      # Staemme pro gebautem Holzlager
const BASE_LEVELS := [
	{"name": "Hütte", "radius": 70.0, "bonus": 0.0, "wood": 0, "money": 0.0},
	{"name": "Festung", "radius": 90.0, "bonus": 0.10, "wood": 150, "money": 20000.0},
	{"name": "Baumhaus-Stadt", "radius": 115.0, "bonus": 0.25, "wood": 600, "money": 2000000.0},
	{"name": "Dschungel-Dorf", "radius": 145.0, "bonus": 0.40, "wood": 2000, "money": 2.0e8},
	{"name": "Holzfäller-Metropole", "radius": 180.0, "bonus": 0.60, "wood": 6000, "money": 2.0e10},
]
const CRAFTS := {"keil": 5, "sandale": 5, "scheuche": 6}  # Update 103 (werkbank2.gd)
const MAX_PIECES := 1000

var station_pos := {}
var station_rot := {}
var station_nodes := {}
var pieces := {}            # id -> {type, pos, rot, node}
var next_piece := 1
var piece_root: Node3D
var wood_store := 0         # Holz im Holzlager (1 Stamm = 1 Holz)
var base_level := 1
var trophies: Array = []    # Boss-Nummern der gefaellten Bossbaeume
var trophy_root: Node3D
var trophy_schild: Label3D
var build_mode := false
var build_sel := 0
var build_ding := ""        # Update 194: dieses Möbelstück aus dem Rucksack wird aufgestellt (aufstellen.gd)
var build_rot := 0.0
var build_ghost: Node3D
var build_ghost_key := ""
var build_pos := Vector3.ZERO
var build_ok := false
var ghost_mats := []


## Deko kostet Geld, alles andere nur Holz
func piece_geld(t: int) -> float:
	return preis_heute(PIECES[t].geld) if PIECES[t].has("geld") else 0.0


func basis_preis() -> float:
	return preis_heute(BASE_LEVELS[base_level].money) * helfer2.rabatt()


func base_bonus() -> float:
	return BASE_LEVELS[base_level - 1].bonus + trophies.size() * 0.05 + (0.05 if _has_piece(TAVERNE_T) else 0.0) + (funktionen.bonus() if funktionen else 0.0)  # Update 125: Museum


## Baut ein Bauteil aus einfachen Formen (fuer echte Teile und die Vorschau)
func _build_piece(type: int, n: Node3D, collide: bool) -> void:
	var wood := Color(0.72, 0.5, 0.3)
	var dark := Color(0.5, 0.33, 0.18)
	if type == RACK_T:
		_make_rack(n, collide)
		return
	if PIECES[type].get("f", "") == "foerder":  # Update 93
		foerder.piece(type, n, collide)
		return
	if PIECES[type].has("m"):
		_model_piece(type, n, collide)
		return
	match type:
		0:  # Holzboden
			for i in 4:
				_box(Vector3(0.98, 0.25, 4), Vector3(-1.5 + i, 0.125, 0), wood if i % 2 == 0 else wood.darkened(0.12), n, collide)
		1:  # Holzwand aus liegenden Staemmen
			for i in 5:
				_box(Vector3(4, 0.58, 0.4), Vector3(0, 0.3 + i * 0.6, 0), wood.darkened(0.06 * (i % 2)), n, collide)
			for x in [-2.0, 2.0]:
				_box(Vector3(0.3, 3.2, 0.5), Vector3(x, 1.6, 0), dark, n, collide)
		2:  # Fenster-Wand
			_box(Vector3(4, 1.2, 0.4), Vector3(0, 0.6, 0), wood, n, collide)
			_box(Vector3(4, 0.8, 0.4), Vector3(0, 2.6, 0), wood, n, collide)
			for x in [-1.5, 1.5]:
				_box(Vector3(1, 1.0, 0.4), Vector3(x, 1.7, 0), wood.darkened(0.08), n, collide)
			_box(Vector3(2, 0.1, 0.1), Vector3(0, 1.7, 0), dark, n, false)
			_box(Vector3(0.1, 1.0, 0.1), Vector3(0, 1.7, 0), dark, n, false)
			for x in [-2.0, 2.0]:
				_box(Vector3(0.3, 3.2, 0.5), Vector3(x, 1.6, 0), dark, n, collide)
		3:  # Dach auf vier Pfosten
			for x in [-1.9, 1.9]:
				for z in [-1.9, 1.9]:
					_box(Vector3(0.25, 3.2, 0.25), Vector3(x, 1.6, z), dark, n, collide)
			var r := _box(Vector3(4.6, 0.2, 4.6), Vector3(0, 3.5, 0), Color(0.85, 0.3, 0.22), n, collide)
			r.rotation.x = 0.25
		4:  # Zaun
			for x in [-1.9, 0.0, 1.9]:
				_box(Vector3(0.2, 1.3, 0.2), Vector3(x, 0.65, 0), dark, n, collide)
			for y in [0.45, 1.0]:
				_box(Vector3(4, 0.14, 0.1), Vector3(0, y, 0), wood, n, collide)
		5:  # Bank
			_box(Vector3(2.2, 0.15, 0.6), Vector3(0, 0.5, 0), wood, n, collide)
			_box(Vector3(2.2, 0.5, 0.1), Vector3(0, 0.85, 0.28), wood, n, false)
			for x in [-0.9, 0.9]:
				_box(Vector3(0.15, 0.5, 0.5), Vector3(x, 0.25, 0), dark, n, false)
		6:  # Tisch
			_box(Vector3(1.8, 0.15, 1.2), Vector3(0, 0.9, 0), wood, n, collide)
			for x in [-0.75, 0.75]:
				for z in [-0.45, 0.45]:
					_box(Vector3(0.12, 0.9, 0.12), Vector3(x, 0.45, z), dark, n, false)
			_mesh(_sphere(0.15), Vector3(0.3, 1.1, 0), Color(1, 0.88, 0.2), n)
		7:  # Fackel
			_box(Vector3(0.15, 1.8, 0.15), Vector3(0, 0.9, 0), dark, n, collide)
			var f := _mesh(_cyl(0.0, 0.18, 0.45, 8), Vector3(0, 2.0, 0), Color(1, 0.55, 0.1), n)
			_glow(f, Color(1, 0.45, 0.05), 4.0)
			if collide:  # Licht nur beim echten Teil
				var l := OmniLight3D.new()
				l.light_color = Color(1, 0.65, 0.3)
				l.omni_range = 9.0
				l.position.y = 2.2
				l.visible = is_night()
				l.add_to_group("night_lights")
				n.add_child(l)
		9:  # Steinwand
			for row in 4:
				for i in 4:
					var off := 0.5 if row % 2 == 1 else 0.0
					var x := -1.5 + i + off
					if x > 1.9:
						continue
					_box(Vector3(0.95, 0.72, 0.6), Vector3(x, 0.37 + row * 0.75, 0), Color(0.58, 0.58, 0.6).darkened(0.07 * ((i + row) % 3)), n, collide)
		10:  # Wachturm
			for x in [-1.6, 1.6]:
				for z in [-1.6, 1.6]:
					_box(Vector3(0.3, 6.5, 0.3), Vector3(x, 3.25, z), dark, n, collide)
			_box(Vector3(3.8, 0.25, 3.8), Vector3(0, 4.5, 0), wood, n, collide)
			for s in [Vector3(0, 5.1, -1.85), Vector3(0, 5.1, 1.85)]:
				_box(Vector3(3.8, 0.12, 0.1), s, wood, n, false)
			for s in [Vector3(-1.85, 5.1, 0), Vector3(1.85, 5.1, 0)]:
				_box(Vector3(0.1, 0.12, 3.8), s, wood, n, false)
			var tr := _mesh(_cyl(0.0, 3.2, 1.8, 4), Vector3(0, 7.4, 0), Color(0.85, 0.3, 0.22), n)
			tr.rotation.y = PI / 4
			for i in 6:  # Leiter
				_box(Vector3(0.8, 0.08, 0.08), Vector3(0, 0.6 + i * 0.7, 1.8), dark, n, false)
		11:  # Fahne
			_box(Vector3(0.12, 5, 0.12), Vector3(0, 2.5, 0), Color(0.85, 0.85, 0.9), n, collide)
			_box(Vector3(1.6, 1.0, 0.05), Vector3(0.85, 4.3, 0), Color(0.2, 0.75, 0.3), n, false)
			_mesh(_sphere(0.25), Vector3(0.85, 4.3, 0.04), Color(1, 0.85, 0.2), n)
		12:  # Brunnen
			_mesh(_cyl(1.4, 1.5, 0.9, 16), Vector3(0, 0.45, 0), Color(0.6, 0.6, 0.62), n)
			var w := _mesh(_cyl(1.2, 1.2, 0.05, 16), Vector3(0, 0.88, 0), Color(0.3, 0.65, 1.0), n)
			_glow(w, Color(0.2, 0.5, 1.0), 0.6)
			for x in [-1.3, 1.3]:
				_box(Vector3(0.2, 2.6, 0.2), Vector3(x, 1.3, 0), dark, n, false)
			var br := _mesh(_cyl(0.0, 2.0, 1.0, 4), Vector3(0, 3.0, 0), Color(0.85, 0.3, 0.22), n)
			br.rotation.y = PI / 4
			if collide:
				_box(Vector3(2.8, 0.9, 2.8), Vector3(0, 0.45, 0), Color(0, 0, 0, 0), n, true).get_child(1).visible = false
		13:  # Baumhaus
			var t := _mesh(_cyl(0.7, 0.9, 5.0, 12), Vector3(0, 2.5, 0), Color(0.45, 0.3, 0.17), n)
			if collide:
				_box(Vector3(1.4, 5, 1.4), Vector3(0, 2.5, 0), Color(0, 0, 0, 0), n, true).get_child(1).visible = false
			_box(Vector3(5, 0.3, 5), Vector3(0, 5.0, 0), wood, n, collide)
			_box(Vector3(3.2, 2.4, 3.2), Vector3(0, 6.35, 0), Color(0.78, 0.55, 0.32), n, collide)
			_box(Vector3(0.9, 1.5, 0.05), Vector3(0, 5.9, 1.62), dark, n, false)
			var hr := _mesh(_cyl(0.0, 3.0, 1.8, 4), Vector3(0, 8.4, 0), Color(0.3, 0.65, 0.3), n)
			hr.rotation.y = PI / 4
			for i in 7:
				_box(Vector3(0.8, 0.08, 0.08), Vector3(0, 0.6 + i * 0.65, 2.6), dark, n, false)
			_mesh(_sphere(2.2, 0.6), Vector3(0, 10.0, 0), Color(0.3, 0.7, 0.3), n)
		14:  # Gold-Statue (ein Holzfaeller aus Gold)
			_box(Vector3(1.6, 1.0, 1.6), Vector3(0, 0.5, 0), Color(0.5, 0.5, 0.55), n, collide)
			var gold := Color(1, 0.78, 0.15)
			var parts := [_mesh(_sphere(0.6), Vector3(0, 1.8, 0), gold, n), _mesh(_sphere(0.55), Vector3(0, 2.75, 0), gold, n),
				_mesh(_cyl(0.3, 0.6, 0.4, 12), Vector3(0, 3.3, 0), gold, n)]
			var axe := _box(Vector3(0.1, 1.2, 0.1), Vector3(0.7, 2.2, 0), gold, n, false)
			axe.rotation.z = -0.5
			parts.append(axe)
			parts.append(_box(Vector3(0.5, 0.35, 0.08), Vector3(0.95, 2.7, 0), gold, n, false))
	if type != 8:  # die Klötze oben sind nur noch die Kollision
		_hide_meshes(n, [])
		_part(n, glb_mesh(WELT149, "P%d" % type), null, Vector3.ZERO)


func _new_piece_node(type: int, pos: Vector3, rot: float, collide: bool) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(pos.x, maxf(pos.y, 0.0), pos.z)  # Update 59: Bauteile koennen auf anderen stehen
	n.rotation.y = rot
	_build_piece(type, n, collide)
	return n


func _tree_near(p: Vector3, r: float) -> bool:
	var key := Vector2i(floori(p.x / CHUNK), floori(p.z / CHUNK))
	var q := Vector2(p.x, p.z)
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var ids: PackedInt32Array = chunk_trees.get(key + Vector2i(dx, dz), PackedInt32Array())
			for i in ids:
				if t_state[i] == 0 and q.distance_to(t_pos[i]) < r + tree_r(i):
					return true
	return false


func can_place(type: int, p: Vector3, rot := 0.0) -> String:
	if type < 0 or type >= PIECES.size() or not p.is_finite():
		return "?"
	if PIECES[type].lvl > base_level:
		return "Braucht Camp-Stufe %s" % BASE_LEVELS[PIECES[type].lvl - 1].name
	if _dist_c(p) > BASE_LEVELS[base_level - 1].radius and not (foerder and foerder.draussen_ok(type, p)):  # Update 93: Trichter an Waldwegen
		return "Zu weit weg vom Camp (Camp ausbauen = mehr Platz)"
	for k in station_pos:
		if p.y < 2.5 and _flat(p).distance_to(_flat(station_pos[k])) < 4.0 + PIECES[type].r:
			return "Zu nah an einem Gebäude"
	if p.y < 2.5 and LP.auf_strasse(p, PIECES[type].r * 0.3):  # Update 132
		return "Da ist die Straße"
	var fl := lplan.flaeche(p, "", 0.0) if p.y < 2.5 else ""
	if fl != "":
		return "Der Platz gehört zu: " + str(LP.PLAN.get(fl, LP.HALLEN.get(fl, [0, 0, 0, 0, 0, "Bauplatz für Bretter"]))[5])
	if p.y < 6.0 and _tree_near(p, PIECES[type].r * 0.8):
		return "Da steht ein Baum"
	if pieces.size() >= MAX_PIECES:
		return "Maximal %d Bauteile" % MAX_PIECES
	return funktionen.aufstellen.frei(type, p, rot) if funktionen else ""  # Update 194: Möbel stecken nie in etwas


@rpc("any_peer", "call_local", "reliable")
func req_place(type: int, pos: Vector3, rot: float) -> void:
	if not multiplayer.is_server() or not is_finite(rot):
		return
	var sender := _sender()
	var why := can_place(type, pos, rot)
	if why != "":
		_tell(sender, why)
		return
	if welt6 and welt6.bau.baustelle(sender, type, pos, rot):  # Update 115: Holzbau wird erst eine Baustelle
		return
	var cost: int = PIECES[type].cost
	if wood_store < cost:
		_tell(sender, "Zu wenig Holz im Holzlager! %s kostet %d Holz (ihr habt %d)." % [PIECES[type].name, cost, wood_store])
		return
	var geld: float = piece_geld(type)  # Update 59: Deko-Shop
	if money < geld:
		_tell(sender, "%s kostet %s Geld." % [PIECES[type].name, fmt(geld)])
		return
	money -= geld
	rueckgabe.kurz_vorher("deko", geld)
	wood_store -= cost
	add_piece.rpc(next_piece, type, Vector3(roundf(pos.x * 2.0) / 2.0, clampf(snappedf(pos.y, 0.05), 0.0, 40.0), roundf(pos.z * 2.0) / 2.0), snappedf(rot, PI / 4.0))
	next_piece += 1
	_send_team(0, "")


@rpc("authority", "call_local", "reliable")
func add_piece(id: int, type: int, pos: Vector3, rot: float, ding := "", wer := "") -> void:
	if pieces.has(id) or type < 0 or type >= PIECES.size():
		return
	var n := _new_piece_node(type, pos, rot, true)
	for c in n.get_children():
		if c is StaticBody3D:
			c.set_meta("piece_id", id)
	piece_root.add_child(n)
	pieces[id] = {"type": type, "pos": n.position, "rot": rot, "node": n}
	if ding != "":  # Update 194: ein Möbelstück aus dem Rucksack (aufstellen.gd)
		pieces[id]["ding"] = ding
		pieces[id]["wer"] = wer
	next_piece = maxi(next_piece, id + 1)
	if type == RACK_T or (foerder and type == foerder.lager_t()):
		_fill_racks.call_deferred()
	if in_game and local_player and local_player.global_position.distance_to(n.position) < 40.0:
		play_sfx("buy", n.position, -4.0, 1.4)
		chips(n.position + Vector3(0, 1, 0), Color(0.75, 0.55, 0.3), 12)


@rpc("any_peer", "call_local", "reliable")
func req_remove_piece(id: int) -> void:
	if not multiplayer.is_server() or not pieces.has(id):
		return
	if pieces[id].has("ding"):  # Update 194: zurück in den Rucksack
		var wem := str(pieces[id].wer)  # Update 195: nur der Besitzer und der Gastgeber. Bei älteren Möbeln steht kein Name, die darf jeder einpacken
		if _sender() != 1 and wem != "" and wem != _pname(_sender()):
			_tell(_sender(), "Das gehört %s. Nur der Besitzer oder der Gastgeber kann es einpacken." % wem)
			return
		_give(_sender(), pieces[id].ding, 1)
	else:
		wood_store += int(PIECES[pieces[id].type].cost)  # volles Holz zurueck, Umbauen soll Spass machen
	remove_piece.rpc(id)
	_send_team(0, "")


@rpc("authority", "call_local", "reliable")
func remove_piece(id: int) -> void:
	if not pieces.has(id):
		return
	var p: Dictionary = pieces[id]
	chips(p.pos + Vector3(0, 1, 0), Color(0.75, 0.55, 0.3), 14)
	play_sfx("pop", p.pos, 0.0, 0.7)
	p.node.queue_free()
	pieces.erase(id)
	_fill_racks.call_deferred()


@rpc("authority", "call_local", "reliable")
func sync_pieces(data: Array) -> void:
	for id in pieces.keys():
		pieces[id].node.queue_free()
	pieces.clear()
	for d in data:
		if typeof(d) == TYPE_ARRAY and d.size() >= 5:
			add_piece(int(d[0]), int(d[1]), Vector3(float(d[2]), float(d[5]) if d.size() > 5 else 0.0, float(d[3])), float(d[4]), str(d[6]) if d.size() > 6 and funktionen.aufstellen.MOEBEL.has(str(d[6])) else "", str(d[7]) if d.size() > 7 else "")


func _pieces_data() -> Array:
	var out := []
	for id in pieces:
		var p: Dictionary = pieces[id]
		out.append([id, p.type, p.pos.x, p.pos.z, p.rot, snappedf(p.pos.y, 0.01)] + ([p.ding, p.wer] if p.has("ding") else []))
	return out


@rpc("any_peer", "call_local", "reliable")
func req_store() -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var p := _player(sender)
	var n: int = carry.get(sender, 0)
	if p == null or n <= 0 or not _near_rack(p.global_position, 9.0):
		return
	var put := mini(n, wood_cap() - wood_store)
	if put <= 0:
		_tell(sender, "Das Holzlager ist voll (%d / %d). Bau es mit [E] aus!" % [wood_store, wood_cap()])
		return
	wood_store += put
	var lst: Array = carry_list.get(sender, []).duplicate()
	_set_carry_list(sender, lst.slice(put))
	_send_team(0, "%s hat %d Holz ins Holzlager gelegt (%d / %d)." % [p.player_name, put, wood_store, wood_cap()])


@rpc("any_peer", "call_local", "reliable")
func req_craft(item: String) -> void:
	if not multiplayer.is_server() or not CRAFTS.has(item):
		return
	var sender := _sender()
	if wood_store < CRAFTS[item]:
		_tell(sender, "Zu wenig Holz im Holzlager.")
		return
	wood_store -= CRAFTS[item]
	_give(sender, item, 1)
	_send_team(0, "")


func _update_trophies() -> void:
	if trophy_root == null:
		return
	trophy_schild.text = "TROPHÄEN" if not trophies.is_empty() else "TROPHÄEN\nFür jeden Bossbaum kommt ein kleiner Baum hierher."
	for c in trophy_root.get_children():
		c.queue_free()
	for i in mini(trophies.size(), 10):
		var b: int = clampi(int(trophies[i]), 0, BOSSES.size() - 1)
		var t := Node3D.new()
		t.position = Vector3(-2.4 + (i % 5) * 1.2, 1.05, -0.45 + (i / 5) * 0.9)
		trophy_root.add_child(t)
		# Update 88 (Adrian: "trophäen von den bössen schöner ... ne kleine Version von den bäumen, sind grade nur bälle"):
		# Mini-Bossbaum in seinen echten Farben, mit Gesicht, auf einem Holzsockel mit Goldrand
		_mesh(_cyl(0.27, 0.34, 0.16, 14), Vector3(0, 0.08, 0), Color(0.42, 0.26, 0.13), t)
		_mesh(_cyl(0.33, 0.33, 0.04, 14), Vector3(0, 0.17, 0), Color(1, 0.78, 0.2), t)
		var mini_b := Node3D.new()
		mini_b.position = Vector3(0, 0.19, 0)
		t.add_child(mini_b)
		var bm := _tree_mat("res://textures/rinde_boss.png", 0.45)
		bm.albedo_color = BOSSES[b].bark
		var lm := _tree_mat("res://textures/laub.png", 0.3)
		lm.albedo_color = BOSSES[b].leaf
		var hoch := 1.0
		for part in [["BossStamm", bm], ["BossKrone", lm]]:
			var mi := MeshInstance3D.new()
			mi.mesh = glb_mesh("res://models/spezial.glb", part[0])
			mi.material_override = part[1]
			mini_b.add_child(mi)
			hoch = maxf(hoch, mi.mesh.get_aabb().end.y)
		mini_b.scale = Vector3.ONE * (0.95 / hoch)
		for sd in [-1.0, 1.0]:  # Kulleraugen wie beim grossen Boss
			_mesh(_sphere(0.055), Vector3(0.06 * sd, 0.5, -0.13), Color.WHITE, t)
			_mesh(_sphere(0.028), Vector3(0.06 * sd, 0.49, -0.175), Color.BLACK, t)
		if b >= 3:  # Kristall und Gold leuchten
			lm.emission_enabled = true
			lm.emission = BOSSES[b].leaf * 0.3
	var st: Node3D = station_nodes.get("trophaeen")
	if st and st.has_node("lbl"):
		st.get_node("lbl").text = "TROPHÄEN\n%d Bossbäume: +%d%% Geld" % [trophies.size(), trophies.size() * 5]


func _update_base_visuals() -> void:
	var st: Node3D = station_nodes.get("werkbank")
	if st and st.has_node("lbl"):
		st.get_node("lbl").text = "WERKBANK  (Camp: %s)\nSchau auf die Bank" % BASE_LEVELS[base_level - 1].name
	_fill_racks()


# ---------------------------------------------------------------- Bau-Modus (lokal)

func toggle_build(ding := "") -> void:
	build_mode = not build_mode
	build_ding = ding if build_mode else ""
	if foerder and not build_mode:
		foerder.bau_ende()
	if build_mode:
		open_overlay("")
		notify_local("BAU-MODUS: Das Holz kommt aus dem Holzlager. [B] beendet." if ding == "" else "Such dir einen freien Platz im Camp. Grün heißt: Hier passt es hin.")
	_set_ghost("")


func _ghost_mat(ok: bool) -> StandardMaterial3D:
	if ghost_mats.is_empty():
		for c in [Color(0.3, 1, 0.4, 0.45), Color(1, 0.25, 0.2, 0.45)]:
			var m := StandardMaterial3D.new()
			m.albedo_color = c
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.no_depth_test = false
			ghost_mats.append(m)
	return ghost_mats[0 if ok else 1]


func _set_ghost(key: String) -> void:
	if key == build_ghost_key and is_instance_valid(build_ghost):
		return
	if is_instance_valid(build_ghost):
		build_ghost.queue_free()
	build_ghost = null
	build_ghost_key = key
	if key == "":
		return
	build_ghost = _new_piece_node(int(key), Vector3.ZERO, 0.0, false)
	for l in build_ghost.find_children("*", "Light3D", true, false):
		l.queue_free()
	add_child(build_ghost)


func _paint_ghost(n: Node, m: Material) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			c.material_override = m
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_paint_ghost(c, m)


func _build_tick() -> void:
	if build_mode and build_ding != "" and int(my_inv.get(build_ding, 0)) < 1:  # alles aufgestellt
		toggle_build()
	if not build_mode or local_player == null or not is_instance_valid(local_player):
		_set_ghost("")
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c := get_viewport().get_visible_rect().size / 2.0
	var o: Vector3 = cam.project_ray_origin(c)
	var d: Vector3 = cam.project_ray_normal(c)
	var pp := _flat(local_player.global_position)
	var p := pp + _flat(d).normalized() * 8.0
	if d.y < -0.05:
		p = _flat(o + d * (-o.y / d.y))
	if local_player.mob:  # die Kamera schaut auf die Figur: gebaut wird vor ihr
		o = interact.auge()
		d = interact.richtung()
		p = pp + d * 5.0
	if p.distance_to(pp) > 16.0:
		p = pp + (p - pp).normalized() * 16.0
	p = Vector3(roundf(p.x * 2.0) / 2.0, 0, roundf(p.z * 2.0) / 2.0)
	p = werkstatt.stack(o, d, p) if werkstatt else p  # Update 59: auf Boeden, Waenden, Plattformen weiterbauen
	build_pos = p
	var why := ""
	var avail := _avail_pieces()
	build_sel = clampi(build_sel, 0, avail.size() - 1)
	_set_ghost(str(avail[build_sel]))
	if foerder and foerder.ist_band(avail[build_sel]):  # Update 93: Fließband ziehen
		why = foerder.bau_tick(p)
	else:
		if foerder:
			foerder.bau_ende()
		why = can_place(avail[build_sel], p, build_rot)
	if why == "" and build_ding == "" and wood_store < int(PIECES[avail[build_sel]].cost):
		why = "Zu wenig Holz im Holzlager"
	if why == "" and money < piece_geld(avail[build_sel]):
		why = geld_fehlt(piece_geld(avail[build_sel]))
	build_ok = why == ""
	build_ghost.position = p
	build_ghost.rotation.y = build_rot
	_paint_ghost(build_ghost, _ghost_mat(build_ok))
	aim_text = "" if build_ok else why


func _avail_pieces() -> Array:
	if build_ding != "":
		return [funktionen.aufstellen.typ(build_ding)]
	var out := []
	for i in PIECES.size():
		if PIECES[i].lvl <= base_level:
			out.append(i)
	return out


func _build_input(event: InputEvent) -> bool:
	if not build_mode or not steuert() or (mobile and event is InputEventMouse and event.device != touch.GERAET):  # am Handy bauen nur die Knöpfe, nicht jedes Tippen
		return false
	var knopf: int = event.button_index if event is InputEventMouseButton and event.pressed else 0
	if not mobile and knopf != MOUSE_BUTTON_WHEEL_UP and knopf != MOUSE_BUTTON_WHEEL_DOWN:  # wer Hacken und Waffe umlegt, baut damit auch
		knopf = MOUSE_BUTTON_LEFT if event.is_action_pressed("chop") else MOUSE_BUTTON_RIGHT if event.is_action_pressed("shoot") else 0
	if knopf != 0:
		var avail := _avail_pieces()
		match knopf:
			MOUSE_BUTTON_WHEEL_UP:
				build_sel = (build_sel + avail.size() - 1) % avail.size()
				return true
			MOUSE_BUTTON_WHEEL_DOWN:
				build_sel = (build_sel + 1) % avail.size()
				return true
			MOUSE_BUTTON_LEFT:
				if not build_ok:
					play_sfx("pop", null, -4.0, 0.5)
				elif foerder and foerder.ist_band(avail[build_sel]):
					foerder.bau_klick(build_pos)
				else:
					if build_ding != "":
						funktionen.aufstellen.req_aufstellen.rpc_id(1, build_ding, build_pos, build_rot)
					else:
						req_place.rpc_id(1, avail[build_sel], build_pos, build_rot)
					local_player.hammer_t = 0.35  # Update 59: Hammerschlag
					play_sfx("klack", build_pos, -2.0, randf_range(0.9, 1.1))
				return true
			MOUSE_BUTTON_RIGHT:
				if foerder and foerder.bau_abbruch():
					return true
				var hit: Dictionary = local_player._aim(14.0)
				if not hit.is_empty() and is_instance_valid(hit.collider) and hit.collider.has_meta("piece_id"):
					req_remove_piece.rpc_id(1, hit.collider.get_meta("piece_id"))
				elif not hit.is_empty() and is_instance_valid(hit.collider) and hit.collider.has_meta("band_id"):
					foerder.req_band_weg.rpc_id(1, hit.collider.get_meta("band_id"))
				elif not hit.is_empty() and welt6:
					welt6.bau.abbauen_bei(hit.position)  # Update 115: Baustelle abbauen
				return true
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			build_rot = fmod(build_rot + PI / 4.0, TAU)
			return true
	return false


func build_hint() -> String:
	if build_ding != "":
		var hat := tr("Im Rucksack: %d") % int(my_inv.get(build_ding, 0))
		return hat if mobile else tr("AUFSTELLEN") + "  ·  " + hat + "\n" + tr("[R] drehen   [Linksklick] aufstellen   [Rechtsklick] einpacken   [B] fertig")
	if mobile:  # was die Knöpfe tun, steht auf den Knöpfen
		return "Holz im Lager: %s" % fmt(wood_store)
	var avail := _avail_pieces()
	var t: int = avail[clampi(build_sel, 0, avail.size() - 1)]
	return "BAUEN  ·  Holz im Lager: %s\n[Mausrad] Teil wählen   [R] drehen   [Linksklick] bauen   [Rechtsklick] abreißen   [B] fertig" % fmt(wood_store) if t >= 0 else ""


func teleport_to(p: Vector3) -> void:
	if local_player == null:
		return
	build_all_near(p)
	open_overlay("")
	chips(local_player.global_position + Vector3(0, 1, 0), Color(0.3, 0.9, 1), 20)
	local_player.global_position = p + Vector3(0, 1.2, 0)
	local_player.velocity = Vector3.ZERO
	play_sfx("ping", null, 0.0, 0.6)
	chips(p + Vector3(0, 1, 0), Color(0.3, 0.9, 1), 20)


# ---------------------------------------------------------------- Version 8: Fabrik, Holzmarkt, Export-Luftschiff

const FAB_POS := Vector3(92, 0, 270)
const FAB_HALF := 13.0
const FAB_PRICE := 15000.0
const FAB_ZONE := 4
const MACHINES := [
	{"key": "saege", "name": "Bandsäge", "desc": "1 Stamm → 2 Bretter + Sägespäne", "rate": 1.0, "price": 4000.0},
	{"key": "recycler", "name": "Recycler", "desc": "3 Sägespäne → 1 Pellet (Ofen-Brennstoff)", "rate": 1.2, "price": 3000.0},
	{"key": "ofen", "name": "Trocken-Ofen", "desc": "Brett → Trockenbrett (x1.35 Wert). Ohne Pellets nur 25 % Tempo", "rate": 1.6, "price": 7000.0},
	{"key": "schreiner", "name": "Schreinerei", "desc": "3 Trockenbretter → 1 Möbelstück (x1.8 Wert)", "rate": 0.45, "price": 15000.0},
	{"key": "kiste", "name": "Verkaufskiste", "desc": "Verkauft fertige Ware automatisch", "rate": 2.5, "price": 2000.0},
]
const POWER := [
	{"name": "Kein Strom", "mult": 1.0, "price": 0.0},
	{"name": "Wasserrad", "mult": 1.5, "price": 25000.0},
	{"name": "Dampfmaschine", "mult": 2.2, "price": 600000.0},
]
const SHIP_EVERY := 600.0
const SHIP_STAY := 180.0

var fab_open := false
var fab_lvl := [0, 0, 0, 0, 0]       # 0 = noch nicht gebaut
var fab_helper := [false, false, false, false, false]
var fab_power := 0
var fab_lager := 0
var fab := {"in": [0, 0.0], "brett": [0, 0.0], "spaene": 0, "pellet": 0, "fuel": 0, "trocken": [0, 0.0], "moebel": [0, 0.0]}
var fab_acc := [0.0, 0.0, 0.0, 0.0, 0.0]
var fab_count := {}
var fab_rate := {}
var fab_rate_acc := 0.0
var fab_sync_acc := 0.0
var fab_active := false
var fab_view := {}                   # was die Clients sehen
var fab_root: Node3D
var fab_fence: Node3D
var fab_dach: Node3D
var fab_kraft: Node3D  # Wasserrad oder Dampfmaschine
var fab_machines := []               # Knoten je Maschine
var fab_belts := []                  # [Startpunkt, Endpunkt, Stueck-Knoten[]]
var fab_spin := []                   # drehende Teile
var carry_list := {}                 # peer -> [[zone, wert], ...] (nur Host)
var drop_zone := {}
var market := []                     # Preisfaktor je Zone
var market_hist := []
var market_acc := 0.0
var ship := {}                       # aktueller Auftrag des Luftschiffs
var ship_acc := 120.0
var ship_node: Node3D
var ship_y := 60.0


func lager_cap() -> int:
	return int(60 * pow(2.0, fab_lager))


func lager_price() -> float:
	return preis_heute(8000.0 * pow(3.0, fab_lager))


func machine_price(i: int) -> float:
	return preis_heute(MACHINES[i].price * pow(2.3, fab_lvl[i]))


func machine_speed(i: int) -> float:
	if fab_lvl[i] <= 0:
		return 0.0
	return MACHINES[i].rate * pow(1.35, fab_lvl[i] - 1) * POWER[fab_power].mult * (1.0 + base_bonus() * 0.5)


func fab_helper_price(i: int) -> float:
	return preis_heute(MACHINES[i].price * 4.0)


func market_f(z: int) -> float:
	return minf((market[z] if z > 0 and z < market.size() else 1.0) + (kurs.tages_f(z) - 1.0 if kurs else 0.0), MARKT_MAX)  # Update 110: Tagesangebot, Update 178: dazu statt mal


const MARKT_MAX := 1.6


func _init_market() -> void:
	market.clear()
	market_hist.clear()
	for z in MAX_ZONE + 1:
		market.append(1.0)
		market_hist.append([1.0])


func _market_tick(delta: float) -> void:
	market_acc += delta
	if market_acc < 45.0:
		return
	market_acc = 0.0
	for z in range(1, MAX_ZONE + 1):
		var f: float = market[z] * exp(randfn(0.0, 0.05))  # Update 110: ruhige Grundpreise, sanftes Steigen/Fallen
		market[z] = clampf(lerpf(f, 1.0, 0.15), 0.75, 1.35)
		market_hist[z].append(market[z])
		if market_hist[z].size() > 16:
			market_hist[z].pop_front()
	sync_market.rpc(market, market_hist)
	var best := 1
	for z in range(1, unlocked_zone + 1):
		if market[z] > market[best]:
			best = z
	if market[best] > 1.25 and unlocked_zone >= 3:  # Update 178: mit einer Holzsorte kann man nichts aussuchen
		notify.rpc("Holzmarkt: %s ist gerade heiß begehrt (x%.2f)!" % [ZONES[best].wood, market[best]])


@rpc("authority", "call_local", "reliable")
func sync_market(m: Array, h: Array) -> void:
	if m.size() == MAX_ZONE + 1:
		market = m.duplicate()
		market_hist = h.duplicate(true)


func _set_carry_list(peer: int, lst: Array) -> void:
	carry_list[peer] = lst
	var v := 0.0
	for l in lst:
		v += float(l[1])
	var zs := PackedByteArray()
	for l in lst:  # alle, sonst weiß ein Gast nicht, ob die Karawane eins davon kauft (kreise.gd)
		zs.append(clampi(int(l[0]), 0, 255))
	set_carry.rpc(peer, lst.size(), v, zs)
	guete.carry_neu(peer, lst)  # Update 121


# --- Fabrik bauen (Optik)

func _build_fab() -> void:
	fab_root = Node3D.new()
	fab_root.position = FAB_POS
	add_child(fab_root)
	_box(Vector3(25, 0.12, 13), Vector3(0.5, 0.06, 2.5), Color(0.36, 0.32, 0.28), fab_root, false)
	for x in [-11.5, -3.5, 4.5, 12.5]:  # Stahl-Halle (offen, damit man alles sieht)
		for z in [-3.5, 8.5]:
			_box(Vector3(0.5, 7, 0.5), Vector3(x, 3.5, z), Color(0.75, 0.3, 0.2), fab_root)
		_box(Vector3(0.4, 0.5, 12.5), Vector3(x, 7.0, 2.5), Color(0.75, 0.3, 0.2), fab_root, false)
	for z in [-3.5, 8.5]:
		_box(Vector3(24.5, 0.5, 0.4), Vector3(0.5, 7.0, z), Color(0.75, 0.3, 0.2), fab_root, false)
	for w in [[Vector3(24.6, 7.2, 0.2), Vector3(0.5, 3.6, 8.81)], [Vector3(0.2, 7.2, 12.6), Vector3(12.81, 3.6, 2.5)]]:  # Grafik: Wellblech-Rueck- und Ostwand
		_box(w[0], w[1], Color(0.6, 0.64, 0.68), fab_root)
	_dress(fab_root, "Halle", [], "res://models/fabrik.glb")
	fab_dach = _part(fab_root, glb_mesh("res://models/fabrik.glb", "HalleDach"), null, Vector3.ZERO)
	fab_fence = Node3D.new()
	fab_root.add_child(fab_fence)
	var h := FAB_HALF + 1.0
	for side in [[Vector3(-0.1, 0, -h), Vector3(h * 2 - 0.2, 1.4, 0.4)], [Vector3(-0.1, 0, h), Vector3(h * 2 - 0.2, 1.4, 0.4)], [Vector3(h, 0, 0), Vector3(0.4, 1.4, h * 2)]]:  # Update 109
		_box(side[1], side[0] + Vector3(0, 0.7, 0), Color(0.45, 0.45, 0.5), fab_fence)
	_hide_meshes(fab_fence, [])
	_zaun_reihe("ZaunFabrik", Vector3(-0.1, 0, 0), h, fab_fence, 3)
	_label("FABRIK-GELÄNDE\n[E] kaufen (ab Zone %d)" % FAB_ZONE, Vector3(-h - 1, 4, 0), fab_fence, 80)
	_label("FABRIK", Vector3(0.5, 8.6, -3.5), fab_root, 140)
	# Maschinen in einer Reihe, links rein, rechts raus
	var xs := [-6.0, -6.0, 0.0, 6.0, 11.0]
	var zs := [0.0, 7.0, 0.0, 0.0, 0.0]
	for i in MACHINES.size():
		var m := Node3D.new()
		m.position = Vector3(xs[i], 0, zs[i])
		fab_root.add_child(m)
		fab_machines.append(m)
	# Trichter
	var hop := Node3D.new()
	hop.position = Vector3(-11, 0, 0)
	fab_root.add_child(hop)
	_mesh(_cyl(1.6, 0.5, 1.6, 12), Vector3(0, 2.4, 0), Color(0.85, 0.65, 0.2), hop)
	for x in [-0.8, 0.8]:
		_box(Vector3(0.2, 1.8, 0.2), Vector3(x, 0.9, 0), Color(0.3, 0.3, 0.35), hop)
	_dress(hop, "Trichter", [], "res://models/fabrik.glb")
	_label("TRICHTER\nHolz hier abwerfen", Vector3(0, 4.6, 0), hop, 64)
	# Baender (Optik)
	for pair in [[Vector3(-10, 0, 0), Vector3(-7.5, 0, 0)], [Vector3(-4.5, 0, 0), Vector3(-1.5, 0, 0)], [Vector3(-6, 0, 1.5), Vector3(-6, 0, 5.5)],
			[Vector3(1.5, 0, 0), Vector3(4.5, 0, 0)], [Vector3(7.5, 0, 0), Vector3(9.8, 0, 0)], [Vector3(-4.8, 0, 6.2), Vector3(-1.0, 0, 1.4)]]:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var stk := roundi(a.distance_to(b))
		var bb := Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)) * Basis.from_scale(Vector3(1, 1, a.distance_to(b) / stk))
		var xf: Array[Transform3D] = []
		for k in stk:
			xf.append(Transform3D(bb, a.lerp(b, (k + 0.5) / stk)))
		_multi(glb_mesh(WELT149, "Band"), xf, fab_root)
		var items := []
		for k in 4:
			var it := _box(Vector3(0.5, 0.25, 0.6), Vector3.ZERO, Color(0.75, 0.52, 0.3), fab_root, false)
			it.visible = false
			items.append(it)
		fab_belts.append([a + Vector3(0, 0.8, 0), b + Vector3(0, 0.8, 0), items])
	fab_root.visible = true
	_update_fab_visuals()


func _machine_visual(i: int, n: Node3D) -> void:
	for c in n.get_children():
		c.queue_free()
	if fab_lvl[i] <= 0:
		_part(n, glb_mesh(WELT149, "Bauplatz"), null, Vector3.ZERO)
		_label("BAUPLATZ\n%s" % MACHINES[i].name, Vector3(0, 2.2, 0), n, 56)
		return
	var lv: int = fab_lvl[i]
	match i:
		0:  # Bandsaege
			_box(Vector3(3, 1.4, 2.2), Vector3(0, 0.7, 0), Color(0.85, 0.55, 0.2), n)
			var blade := _part(n, glb_mesh("res://models/fabrik.glb", "M0Blatt"), null, Vector3(0, 1.9, 0))
			blade.rotation.x = PI / 2
			blade.set_meta("spin", Vector3(0, 0, 14))
			_dress(n, "M0", [blade], "res://models/fabrik.glb")
		1:  # Recycler
			_box(Vector3(2.4, 1.6, 2.4), Vector3(0, 0.8, 0), Color(0.3, 0.65, 0.35), n)
			var drum := _part(n, glb_mesh("res://models/fabrik.glb", "M1Trommel"), null, Vector3(0, 2.0, 0))
			drum.rotation.z = PI / 2
			drum.set_meta("spin", Vector3(5, 0, 0))
			_dress(n, "M1", [drum], "res://models/fabrik.glb")
		2:  # Ofen
			_box(Vector3(3, 2.4, 2.6), Vector3(0, 1.2, 0), Color(0.65, 0.3, 0.22), n)
			var fire := _part(n, glb_mesh("res://models/fabrik.glb", "M2Feuer"), null, Vector3(0, 0.75, 1.42))
			_box(Vector3(0.7, 3, 0.7), Vector3(0.9, 3.6, -0.6), Color(0.35, 0.3, 0.3), n)
			_dress(n, "M2", [fire], "res://models/fabrik.glb")
		3:  # Schreinerei
			_box(Vector3(3.4, 2.2, 3), Vector3(0, 1.1, 0), Color(0.75, 0.55, 0.32), n)
			var r := _mesh(_cyl(0.0, 2.8, 1.4, 4), Vector3(0, 2.9, 0), Color(0.3, 0.55, 0.85), n)
			r.rotation.y = PI / 4
			_box(Vector3(0.6, 0.1, 0.6), Vector3(0, 3.9, 0), Color(0.6, 0.38, 0.2), n, false)  # Stuhl auf dem Dach
			_box(Vector3(0.6, 0.6, 0.1), Vector3(0, 4.2, -0.25), Color(0.6, 0.38, 0.2), n, false)
			_dress(n, "M3", [], "res://models/fabrik.glb")
		4:  # Verkaufskiste
			_box(Vector3(2.4, 1.6, 2.4), Vector3(0, 0.8, 0), Color(0.6, 0.42, 0.22), n)
			var coin := _part(n, glb_mesh("res://models/fabrik.glb", "M4Muenze"), null, Vector3(0, 2.08, 0))
			coin.rotation.x = PI / 2
			_dress(n, "M4", [coin], "res://models/fabrik.glb")
	_part(n, glb_mesh(WELT149, "Sterne%d" % clampi(lv, 1, 5)), null, Vector3([1.0, 1.0, 1.0, 1.7, 0.0][i], 0, -1.75))  # Tafel zeigt die Stufe
	if fab_helper[i]:
		var hp := _make_helper([0, 1, 4, 2, 6][i])
		hp.position = Vector3(-1.8, 0, 1.4)
		hp.scale = Vector3(0.8, 0.8, 0.8)
		n.add_child(hp)
	_label(MACHINES[i].name + " Stufe %d" % lv, Vector3(0, 4.2 if i != 2 else 6.4, 0), n, 52)


func _update_fab_visuals() -> void:
	if fab_root == null:
		return
	if fab_open and is_instance_valid(fab_fence):
		fab_fence.queue_free()
		fab_fence = null
	fab_spin.clear()
	for i in MACHINES.size():
		var key := "%d,%s" % [fab_lvl[i], fab_helper[i]]
		if fab_machines[i].get_meta("key", "") != key:
			fab_machines[i].set_meta("key", key)
			_machine_visual(i, fab_machines[i])
	for m in fab_machines:
		for c in m.get_children():
			if c.has_meta("spin"):
				fab_spin.append(c)
	if fab_kraft and is_instance_valid(fab_kraft):  # über die Variable: ein neuer "power"-Knoten hieß sonst anders und der alte blieb stehen
		fab_kraft.queue_free()
	fab_kraft = null
	if fab_power > 0:
		var p := Node3D.new()
		fab_kraft = p
		p.position = Vector3(-8, 0, -8)
		fab_root.add_child(p)
		var rad: bool = fab_power == 1
		_part(p, glb_mesh(WELT149, "KraftRad" if rad else "KraftDampf"), null, Vector3.ZERO)
		var dreh := _part(p, glb_mesh(WELT149, "KraftRadDreh" if rad else "KraftDampfDreh"), null, Vector3(0, 2.2, 0) if rad else Vector3(-1.75, 1.5, 0))
		dreh.rotation.z = PI / 2
		dreh.set_meta("spin", Vector3(2 if rad else 6, 0, 0))
		_label("WASSERRAD" if rad else "DAMPFMASCHINE", Vector3(0, 5.5, 0), p, 56)
		for c in p.get_children():
			if c.has_meta("spin"):
				fab_spin.append(c)


func _animate_fab(delta: float) -> void:
	if fab_root == null or not fab_open or local_player == null or local_player.global_position.distance_to(FAB_POS) > 90.0:
		return
	var on: bool = fab_view.get("active", false)
	for s in fab_spin:
		if is_instance_valid(s) and on:
			var v: Vector3 = s.get_meta("spin")
			s.rotate_object_local(Vector3.UP, v.length() * delta)
	if industrie and industrie.fab:
		industrie.fab_anim(delta)  # C-Liste: echte Ware, Stau, Gestelle, Möbel
		return
	var t := Time.get_ticks_msec() / 1000.0
	var buf: Dictionary = fab_view.get("buf", {})
	var need := [buf.get("in", 0) > 0 and fab_lvl[0] > 0, buf.get("brett", 0) > 0 and fab_lvl[2] > 0, buf.get("spaene", 0) > 2 and fab_lvl[1] > 0,
		buf.get("trocken", 0) > 0 and fab_lvl[3] > 0, buf.get("moebel", 0) > 0 and fab_lvl[4] > 0, buf.get("pellet", 0) > 0 and fab_lvl[2] > 0]
	var cols := [Color(0.6, 0.38, 0.2), Color(0.85, 0.65, 0.4), Color(0.9, 0.85, 0.6), Color(0.75, 0.5, 0.25), Color(0.55, 0.3, 0.6), Color(0.4, 0.4, 0.4)]
	for bi in fab_belts.size():
		var b: Array = fab_belts[bi]
		for k in b[2].size():
			var it: Node3D = b[2][k]
			it.visible = on and need[bi]
			if it.visible:
				var f := fmod(t * 0.5 + k / float(b[2].size()), 1.0)
				it.position = b[0].lerp(b[1], f)
				it.rotation.y = atan2(b[1].x - b[0].x, b[1].z - b[0].z)
				if it is MeshInstance3D and not it.has_meta("farbe"):  # Update 129: Material nur einmal, nicht jedes Bild neu
					it.set_meta("farbe", true)
					it.material_override = _mat(cols[bi])


# --- Fabrik-Logik (nur Host)

func _fab_tick(delta: float) -> void:
	if not fab_open:
		return
	fab_active = false
	for pl in players_node.get_children():
		if _flat(pl.global_position).distance_to(FAB_POS) < FAB_HALF + 6.0:
			fab_active = true
	var cap := lager_cap()
	for i in MACHINES.size():
		if fab_lvl[i] <= 0 or not (fab_helper[i] or fab_active):
			continue
		var sp := machine_speed(i)
		if i == 2 and fab.fuel <= 0 and fab.pellet <= 0:
			sp *= 0.25
		fab_acc[i] = minf(fab_acc[i] + sp * delta, 20.0)
		while fab_acc[i] >= 1.0:
			if not _fab_step(i, cap):
				fab_acc[i] = 0.0
				break
			fab_acc[i] -= 1.0
	fab_rate_acc += delta
	if fab_rate_acc >= 60.0:
		fab_rate_acc = 0.0
		fab_rate = fab_count.duplicate()
		fab_count.clear()
	fab_sync_acc += delta
	if fab_sync_acc >= 1.0:
		fab_sync_acc = 0.0
		sync_fab.rpc(_fab_data())


func _running(i: int) -> bool:
	return fab_lvl[i] > 0 and (fab_helper[i] or fab_active)


func _move(src: Array, n: int) -> float:
	var each: float = src[1] / maxf(src[0], 1.0)
	src[0] -= n
	src[1] = maxf(0.0, src[1] - each * n) if src[0] > 0 else 0.0
	return each * n


func _fab_step(i: int, cap: int) -> bool:
	match i:
		0:
			if fab.in[0] <= 0 or fab.brett[0] + 2 > cap:
				return false
			var v := _move(fab.in, 1)
			fab.brett[0] += 2
			fab.brett[1] += v * 0.9 * 2.0
			fab.spaene = mini(fab.spaene + 1, cap)
			fab_count["Bretter"] = fab_count.get("Bretter", 0) + 2
		1:
			if fab.spaene < 3 or fab.pellet >= cap:
				return false
			fab.spaene -= 3
			fab.pellet += 1
			fab_count["Pellets"] = fab_count.get("Pellets", 0) + 1
		2:
			if fab.brett[0] <= 0 or fab.trocken[0] >= cap:
				return false
			if fab.fuel <= 0 and fab.pellet > 0:
				fab.pellet -= 1
				fab.fuel = 5
			fab.fuel = maxi(0, fab.fuel - 1)
			var v := _move(fab.brett, 1)
			fab.trocken[0] += 1
			fab.trocken[1] += v * 1.35
			fab_count["Trockenbretter"] = fab_count.get("Trockenbretter", 0) + 1
		3:
			if fab.trocken[0] < 3 or fab.moebel[0] >= cap:
				return false
			var v := _move(fab.trocken, 3)
			fab.moebel[0] += 1
			fab.moebel[1] += v * 1.8
			fab_count["Moebel"] = fab_count.get("Moebel", 0) + 1
		4:
			# Kiste verkauft das Endprodukt; fehlt eine Maschine, nimmt sie die Ware davor
			var src: Array = fab.moebel
			if src[0] <= 0 and (not _running(3) or fab.trocken[0] >= cap):
				src = fab.trocken
			if src[0] <= 0 and (not _running(2) or fab.brett[0] >= cap):
				src = fab.brett
			if src[0] <= 0:
				return false
			var earned := _move(src, 1) * mill_mult() * money_mult()
			money += earned
			fab_count["Geld"] = fab_count.get("Geld", 0.0) + earned
	return true


func _fab_data() -> Dictionary:
	return {"open": fab_open, "lvl": fab_lvl, "helper": fab_helper, "power": fab_power, "lager": fab_lager, "active": fab_active or fab_helper.has(true),
		"buf": {"in": fab.in[0], "brett": fab.brett[0], "spaene": fab.spaene, "pellet": fab.pellet, "trocken": fab.trocken[0], "moebel": fab.moebel[0]},
		"rate": fab_rate, "inval": fab.in[1]}


@rpc("authority", "call_local", "reliable")
func sync_fab(d: Dictionary) -> void:
	fab_view = d
	fab_open = bool(d.get("open", false))
	if typeof(d.get("lvl")) == TYPE_ARRAY and d.lvl.size() == MACHINES.size():
		for i in MACHINES.size():
			fab_lvl[i] = clampi(int(d.lvl[i]), 0, 200)
			fab_helper[i] = bool(d.helper[i])
	fab_power = clampi(int(d.get("power", 0)), 0, POWER.size() - 1)
	fab_lager = clampi(int(d.get("lager", 0)), 0, 30)
	_update_fab_visuals()


@rpc("any_peer", "call_local", "reliable")
func req_fab_deposit() -> void:
	if not multiplayer.is_server() or not fab_open or fab_lvl[0] <= 0:
		return
	var sender := _sender()
	var p := _player(sender)
	var lst: Array = carry_list.get(sender, [])
	if p == null or lst.is_empty() or _flat(p.global_position).distance_to(FAB_POS + Vector3(-11, 0, 0)) > 6.0:
		return
	var room := lager_cap() * 2 - int(fab.in[0])
	if room <= 0:
		_tell(sender, "Der Trichter ist voll! Lagerhaus ausbauen oder Maschinen verbessern.")
		return
	var k := mini(room, lst.size())
	for j in k:
		var l: Array = lst.pop_back()
		fab.in[0] += 1
		fab.in[1] += float(l[1]) * market_f(int(l[0]))
	_set_carry_list(sender, lst)
	_tell(sender, "%d Holz in die Fabrik geworfen." % k)
	sync_fab.rpc(_fab_data())


func fab_buy(kind: String) -> Array:
	## Preis und Text fuer req_buy
	if kind == "fabrik":
		return [preis_heute(FAB_PRICE), "das Fabrik-Gelände"] if not fab_open and unlocked_zone >= FAB_ZONE else []
	if not fab_open:
		return []
	if kind == "lager":
		return [lager_price(), "ein größeres Lagerhaus"]
	if kind == "strom":
		return [preis_heute(POWER[fab_power + 1].price), POWER[fab_power + 1].name] if fab_power + 1 < POWER.size() else []
	if kind.begins_with("masch"):
		var i := int(kind.trim_prefix("masch"))
		if i >= 0 and i < MACHINES.size():
			return [machine_price(i), "%s Stufe %d" % [MACHINES[i].name, fab_lvl[i] + 1]]
	if kind.begins_with("fhelf"):
		var i := int(kind.trim_prefix("fhelf"))
		if i >= 0 and i < MACHINES.size() and fab_lvl[i] > 0 and not fab_helper[i]:
			return [fab_helper_price(i), "einen Helfer für die " + MACHINES[i].name]
	return []


func fab_apply(kind: String) -> void:
	match kind:
		"fabrik": fab_open = true
		"lager": fab_lager += 1
		"strom": fab_power += 1
		_:
			var i := int(kind.substr(5))
			if kind.begins_with("masch"):
				fab_lvl[i] += 1
			else:
				fab_helper[i] = true
	sync_fab.rpc(_fab_data())


func _fill_fab() -> void:
	guistil.fabrik()  # Update 107: neues Fabrik-Fenster (Kette + Maschinen-Kacheln)


func _fill_market(parent: Node) -> void:
	guistil.leiste(parent, "Holzmarkt")
	guistil.hinweis(parent, "Die Preise ändern sich jede Minute. Grün: jetzt verkaufen!")
	var gitter: GridContainer = guistil.raster(parent)
	for z in range(unlocked_zone, 0, -1):
		var karte_ := _card(gitter)
		karte_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var r := _row(karte_)
		var l := _lbl(r, 17, INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text = ZONES[z].wood
		var chart := HBoxContainer.new()
		chart.add_theme_constant_override("separation", 2)
		chart.custom_minimum_size = Vector2(0, 30)
		r.add_child(chart)
		var hist: Array = market_hist[z] if z < market_hist.size() else [1.0]
		for v in hist.slice(-8):
			var bar := ColorRect.new()
			bar.color = guistil.GRUEN if v >= 1.0 else guistil.ROT
			bar.custom_minimum_size = Vector2(8, 30.0 * clampf((v - 0.5) / 1.1, 0.08, 1.0))
			bar.size_flags_vertical = Control.SIZE_SHRINK_END
			chart.add_child(bar)
		var f := market_f(z)
		var trend := "" if hist.size() < 2 else (" ▲" if hist[-1] > hist[-2] else " ▼")
		var lv := _lbl(r, 22, guistil.GRUEN if f >= 1.0 else guistil.ROT)
		lv.custom_minimum_size.x = 86
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lv.text = "x%.2f%s" % [f, trend]


# --- Export-Luftschiff

func _ship_tick(delta: float) -> void:
	if not baustellen.steht("hafen"):  # Update 178: vorher landete es auf leerer Wiese
		return
	if ship.is_empty():
		ship_acc -= delta
		if ship_acc <= 0.0:
			ship_acc = SHIP_EVERY
			var z := randi_range(maxi(1, unlocked_zone - 2), unlocked_zone)
			var want := 15 + 5 * players_node.get_child_count() + z * 2
			ship = {"zone": z, "want": want, "got": 0, "bonus": 3.0, "left": SHIP_STAY, "paid": 0.0}
			sync_ship.rpc(ship)
			notify.rpc("Das Export-Luftschiff ist gelandet! Es kauft %d x %s zum DREIFACHEN Preis (3 Minuten)." % [want, ZONES[z].wood])
	else:
		ship.left -= delta
		if ship.left <= 0.0 or ship.got >= ship.want:
			var done: bool = ship.got >= ship.want
			if done:
				var jackpot: float = float(ship.paid) * 0.5 + zone_value(unlocked_zone) * 20.0 * lohn_mult()
				money += jackpot
				notify.rpc("Auftrag erfüllt! Das Luftschiff zahlt %s Bonus." % fmt(jackpot))
				_server_spawn_drop(st_ort("hafen", Vector3(0, 0, -5)), "gold", 0)
			else:
				notify.rpc("Das Luftschiff fliegt weiter (%d von %d geliefert)." % [ship.got, ship.want])
			ship = {}
			sync_ship.rpc(ship)
			_send_team(0, "")


@rpc("authority", "call_local", "reliable")
func sync_ship(d: Dictionary) -> void:
	ship = d


@rpc("any_peer", "call_local", "reliable")
func req_ship_deliver() -> void:
	if not multiplayer.is_server() or ship.is_empty():
		return
	var sender := _sender()
	var p := _player(sender)
	var lst: Array = carry_list.get(sender, [])
	if p == null or _flat(p.global_position).distance_to(_flat(station_pos.hafen)) > 10.0:
		return
	var keep := []
	var n := 0
	var val := 0.0
	for l in lst:
		if int(l[0]) == int(ship.zone) and ship.got + n < ship.want:
			n += 1
			val += float(l[1])
		else:
			keep.append(l)
	if n == 0:
		return
	var earned: float = val * float(ship.bonus) * mill_mult() * money_mult()
	money += earned
	ship.got += n
	ship.paid += earned
	_set_carry_list(sender, keep)
	_stat(sender, "holz", n)
	sync_ship.rpc(ship)
	_send_team(0, "%s liefert %d %s ans Luftschiff: +%s" % [p.player_name, n, ZONES[ship.zone].wood, fmt(earned)])
	if sender == 1:
		sold_fx(earned)
	else:
		sold_fx.rpc_id(sender, earned)


func _build_ship_pad(camp: Node3D) -> void:
	var st := _station("hafen", camp)
	_mesh(_cyl(3.2, 3.4, 0.3, 20), Vector3(0, 0.15, 0), Color(0.5, 0.5, 0.55), st)
	_mesh(_cyl(2.6, 2.6, 0.32, 20), Vector3(0, 0.16, 0), Color(0.95, 0.85, 0.3), st)
	for i in 4:
		var a := TAU * i / 4.0
		_glow(_mesh(_sphere(0.2), Vector3(cos(a) * 3.0, 0.4, sin(a) * 3.0), Color(1, 0.3, 0.3), st), Color(1, 0.2, 0.2), 2.0)
	_dress(st, "HafenPad", [], "res://models/handel.glb")
	var l := _label("LUFTSCHIFF-LANDEPLATZ", Vector3(0, 3, 0), st, 70)
	l.name = "lbl"
	ship_node = Node3D.new()
	add_child(ship_node)
	var body := _mesh(_sphere(4.0, 0.45), Vector3(0, 3.5, 0), Color(0.95, 0.35, 0.3), ship_node)
	body.scale = Vector3(1, 1, 2.0)
	for s in [-1, 1]:
		_box(Vector3(0.15, 1.6, 1.4), Vector3(s * 1.0, 3.6, -7.2), Color(1, 0.85, 0.2), ship_node, false).rotation.z = s * 0.5
	_box(Vector3(1.8, 1.0, 3.2), Vector3(0, 1.0, 0), Color(0.55, 0.36, 0.2), ship_node, false)
	for x in [-0.7, 0.7]:
		_box(Vector3(0.05, 1.6, 0.05), Vector3(x, 1.9, 0), Color(0.3, 0.3, 0.3), ship_node, false)
	var prop := _box(Vector3(0.1, 1.6, 0.25), Vector3(0, 3.6, -8.2), Color(0.3, 0.3, 0.3), ship_node, false)
	prop.set_meta("prop", true)
	_dress(ship_node, "Schiff", [prop], "res://models/extra.glb")
	var sl := _label("", Vector3(0, 7, 0), ship_node, 90)
	sl.name = "lbl"
	ship_node.position = station_pos.hafen + Vector3(0, 60, 0)
	ship_node.visible = false


func _animate_ship(delta: float) -> void:
	if ship_node == null:
		return
	var target := 60.0 if ship.is_empty() else 7.0
	ship_y = move_toward(ship_y, target, delta * 10.0)
	ship_node.visible = ship_y < 59.0
	if not ship_node.visible:
		return
	var t := Time.get_ticks_msec() / 1000.0
	ship_node.position = station_pos.hafen + Vector3(0, ship_y + sin(t) * 0.3, 0)
	ship_node.rotation.y = sin(t * 0.3) * 0.1
	for c in ship_node.get_children():
		if c.has_meta("prop"):
			c.rotate_z(delta * 20.0)
	if not ship.is_empty():
		ship_node.get_node("lbl").text = "KAUFE %s\n%d / %d   (x3 Preis)   noch %d s" % [ZONES[int(ship.zone)].wood.to_upper(), int(ship.got), int(ship.want), int(ship.left)]


# ---------------------------------------------------------------- Version 9: Prestige (Neue Saison) + Talentbaum

const PRESTIGE_ZONE := 7
const TALENTS := {
	"axt": {"name": "Scharfe Klinge", "desc": "+10 % Schaden", "max": 20},
	"helfer": {"name": "Fleißige Helfer", "desc": "Helfer arbeiten 5 % schneller", "max": 5},  # Helfer-Plan: Nebenbonus
	"start": {"name": "Startkapital", "desc": "Mehr Startgeld in jeder Runde", "max": 10},
	"rucksack": {"name": "Riesen-Rucksack", "desc": "+5 Plätze im Rucksack", "max": 10},
	"krit": {"name": "Adlerauge", "desc": "Kritische Treffer +0.5x stärker", "max": 6},
	"gold": {"name": "Goldglück", "desc": "Goldbäume kommen 30 % öfter", "max": 8},
	"magnet": {"name": "Start-Magnet", "desc": "Holz-Magnet startet eine Stufe höher", "max": 5},
	"zone": {"name": "Wegkenner", "desc": "Zonen-Wege 10 % billiger", "max": 5},
	"offline": {"name": "Zähe Helfer", "desc": "Helfer werden 10 % langsamer müde", "max": 5},  # Helfer-Plan: kein Offline-Geld mehr
}

var blades := 0              # goldene Saegeblaetter (jedes +10 % Geld fuer immer)
var talents := {}            # Talent -> Stufe
var season := 1
var season_earned := 0.0
var tracked_money := 0.0
var prestige_confirm := 0


func tal(k: String) -> int:
	return int(talents.get(k, 0))


func talent_cost(k: String) -> int:
	return tal(k) + 1


func talent_points() -> int:
	var spent := 0
	for k in talents:
		for l in int(talents[k]):
			spent += l + 1
	return blades - spent


func blades_now() -> int:
	return int(floor(sqrt(season_earned / 50000.0))) + (25 if won else 0)


func crit_mult() -> float:
	return (3.0 + 0.5 * tal("krit") + 0.25 * u("kritkraft") + (0.4 if wunder_wach(24) else 0.0)) * (1.0 + 0.05 * u("ziel"))


func start_money() -> float:
	return 0.0 if tal("start") == 0 else 500.0 * pow(5.0, tal("start") - 1)


func _track_money() -> void:
	if money > tracked_money:
		season_earned += money - tracked_money
		prog_event("geld", money - tracked_money)
	tracked_money = money


@rpc("any_peer", "call_local", "reliable")
func req_talent(k: String) -> void:
	if not multiplayer.is_server() or not TALENTS.has(k):
		return
	if not talent_open(k):
		_tell(_sender(), "Erst %s lernen." % TALENTS[TALENT_REQ[k]].name)
		return
	if tal(k) >= int(TALENTS[k].max) or talent_points() < talent_cost(k):
		_tell(_sender(), "Nicht genug goldene Sägeblätter.")
		return
	talents[k] = tal(k) + 1
	_send_team(0, "%s gelernt: %s Stufe %d" % [_pname(_sender()), TALENTS[k].name, tal(k)])
	if tbaum:
		tbaum.gelernt_fx.rpc(k, tal(k))  # Update 100: am Baum platzt die Frucht auf
	buy_fx.rpc("talent")


@rpc("any_peer", "call_local", "reliable")
func req_prestige() -> void:
	if not multiplayer.is_server():
		return
	if not won:  # Update 102 (Adrian: "prestige erst wenn man das ende erreicht"): erst nach dem Mega-Baum
		_tell(_sender(), "Eine neue Runde gibt es erst, wenn ihr am Mega-Baum fertig seid.")
		return
	if blades_now() > 0:
		frage.neue_runde(_sender())  # Update 197: erst müssen alle Ja sagen


## Host, aus frage.gd: alle sind dafür
func neue_runde_los() -> void:
	var got := blades_now()
	if not won or got <= 0:
		return
	if waechter.exp_ende > 0.0:  # die Bäume verschwinden unten, sonst liefe im Nebeltal ein leerer Lauf weiter
		waechter._exp_schluss(false)
	prog.erase("nebel_lauf")  # ein wartender Lauf gehört zur alten Runde, seine Bäume wären jetzt geschenkt
	blades += got
	season += 1
	# Basis, Truhe, Trophaeen, Fabrik-Gelaende und Talente bleiben. Alles andere startet neu.
	money = start_money()
	tracked_money = money
	season_earned = 0.0
	prog.upg = {}
	prog.upg_von = {}  # Update 102: die Kristalle wachsen in der neuen Saison neu
	tool_level = 0
	bag_level = 0
	mill_level = 0
	unlocked_zone = 1
	magnet_level = mini(tal("magnet"), 10)
	weapon_level = 0
	won = false
	prog["rxp"] = 0.0
	prog["boni0"] = boni_fest()
	rueckgabe.frisch = []
	prog.erase("waechter")  # sonst wären alle Hecken bis Zone 25 sofort offen
	double_until = 0.0
	hain_open = false
	helpers = [0, 0, 0, 0, 0, 0, 0, 0]
	prog.hw = []  # Update 77: neue Saison, neue Crew (die Plaetze bleiben)
	prog.erase("bew_t")
	fab_lvl = [0, 0, 0, 0, 0]
	fab_helper = [false, false, false, false, false]
	fab_power = 0
	fab_lager = 0
	fab = {"in": [0, 0.0], "brett": [0, 0.0], "spaene": 0, "pellet": 0, "fuel": 0, "trocken": [0, 0.0], "moebel": [0, 0.0]}
	for id in drops.keys():
		remove_drop.rpc(id)
	drop_val.clear()
	drop_zone.clear()
	for peer in carry_list.keys():
		_set_carry_list(peer, [])
	ship = {}
	sync_ship.rpc(ship)
	grossmomente.beenden()  # sonst stehen die Bäume mitten im Moment wieder da
	new_season.rpc(season)
	_clear_vulkan()  # Update 55: Lichtungen bleiben auch nach der neuen Saison frei
	_clear_koenig()
	_clear_floss()
	_clear_mine()
	beute.neue_runde()
	aexte.on_season()  # Update 60: legendaere Ur-Axt
	finale.on_season()  # Update 61: Sterne-Zaehler neu
	draussen.megawelt.neue_runde()
	funktionen.kapitel.neue_runde()
	draussen.spaet.wenden()
	funktionen.zonenleute.neue_runde()
	draussen.spaet.dinge[25].neue_runde()  # Update 165
	draussen.insel.runde.neu()  # Update 166: Sonderregeln
	_ensure_auftraege()
	for id in specials.keys():
		if id != 0:
			remove_special.rpc(id)
	if specials.has(0):
		set_special_hp.rpc(0, MEGA_HP)
	sync_fab.rpc(_fab_data())
	_send_team(0, "NEUE RUNDE %d! Das Team hat %d goldene Sägeblätter bekommen (jetzt %d = +%d %% Geld)." % [season, got, blades, blades * 10])
	_send_team(0, "Axt, Rucksack, Sägemühle und Upgrades kosten in dieser Runde %d Mal so viel. Die Hecken öffnet euer Runden-Level, es fängt wieder bei 1 an." % RUNDE.preis(season))
	_send_team(0, "Eure gefundenen Äxte behaltet ihr. Sie werden mit jeder neuen Zone wieder so stark wie vorher.")
	save_game()


@rpc("authority", "call_local", "reliable")
func new_season(s: int) -> void:
	season = s
	boni_frisch()
	if overlay_kind == "ende":  # ein Freund hat schon auf "Neu starten" gedrückt
		open_overlay("")
	for i in t_pos.size():
		if t_state[i] != 0 or absf(t_hp[i] / tree_max_hp(i) - 1.0) > 0.001:  # auch zu viel: ein angehackter Hain-Baum aus Zone 25
			t_state[i] = 0
			t_hp[i] = tree_max_hp(i)
			_set_tree_visual(i)
	draussen.insel.abbruch()
	draussen.spaet.neue_runde()
	if local_player:
		local_player.global_position = SPAWN + Vector3(randf_range(-1.8, 1.8), 0, 0)
		float_text(local_player.global_position + Vector3(0, 3, 0), "RUNDE %d" % s, Color(1, 0.85, 0.2), 140)
		chips(local_player.global_position + Vector3(0, 2, 0), Color(1, 0.8, 0.2), 40)
	play_sfx("buy", null, 4.0, 0.7)


@rpc("authority", "call_local", "reliable")
func remove_special(id: int) -> void:
	if specials.has(id):
		specials[id].node.queue_free()
		specials.erase(id)


## Update 149: Wirbel im Teleporter-Ring und im Nebel-Tor (Fläche in der XY-Ebene)
func wirbel_mat(dunkel: Color, mittel: Color, hell: Color, mitte: Vector2, weite: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/wirbel.gdshader")
	for e in [["dunkel", dunkel], ["mittel", mittel], ["hell", hell], ["mitte", mitte], ["weite", weite]]:
		m.set_shader_parameter(e[0], e[1])
	return m


## Update 56: Ur-Altar neu (art/altar.py): Ruinen-Kreis, schwebendes Goldblatt, Runensteine, je Saegeblatt ein Mini-Blatt im Orbit
var altar_fx := {}


func _build_altar(camp: Node3D) -> void:
	var st := _station("altar", camp)
	_box(Vector3(2.2, 2.6, 2.2), Vector3(0, 1.3, 0), Color(0.6, 0.58, 0.5), st)
	for k in 6:
		var an := k * TAU / 6.0 + TAU / 12.0 - PI / 2.0
		_box(Vector3(0.6, 2.0, 0.6), Vector3(cos(an) * 3.0, 1.0, -sin(an) * 3.0), Color(0.6, 0.58, 0.5), st)
	_hide_meshes(st, [])
	var piv := Node3D.new()  # Treppe und Feuerschalen zeigen zum Camp
	piv.rotation.y = PI
	st.add_child(piv)
	var am := MeshInstance3D.new()
	am.mesh = glb_mesh("res://models/altar.glb", "UrAltar")
	piv.add_child(am)
	var glb := "res://models/altar.glb"
	var blade := MeshInstance3D.new()
	blade.mesh = glb_mesh(glb, "UrBlatt")
	blade.position = Vector3(0, 3.7, 0)
	piv.add_child(blade)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.75, 0.35)
	light.light_energy = 1.4
	light.omni_range = 9.0
	light.position = Vector3(0, 3.2, 0)
	piv.add_child(light)
	var runes := []
	for k in 5:
		var r := MeshInstance3D.new()
		r.mesh = glb_mesh(glb, "UrRune")
		piv.add_child(r)
		runes.append(r)
	var minis := []
	for k in 12:
		var m := MeshInstance3D.new()
		m.mesh = blade.mesh
		m.scale = Vector3.ONE * 0.16
		m.visible = false
		piv.add_child(m)
		minis.append(m)
	var sparks := CPUParticles3D.new()  # goldene Funken steigen vom Sockel auf
	sparks.amount = 24
	sparks.lifetime = 2.6
	sparks.position = Vector3(0, 2.6, 0)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.8
	sparks.direction = Vector3.UP
	sparks.spread = 20.0
	sparks.gravity = Vector3(0, 0.6, 0)
	sparks.initial_velocity_min = 0.2
	sparks.initial_velocity_max = 0.6
	var sm := SphereMesh.new()
	sm.radius = 0.035
	sm.height = 0.07
	sm.radial_segments = 4
	sm.rings = 2
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(1, 0.8, 0.3)
	sm.material = smat
	sparks.mesh = sm
	piv.add_child(sparks)
	var fires := []
	for sx in [-1.0, 1.0]:  # Feuerschalen (Blender y 2.6 = Godot z -2.6)
		var f := CPUParticles3D.new()
		f.amount = 14
		f.lifetime = 0.7
		f.position = Vector3(sx * 2.0, 1.65, -2.6)
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		f.emission_sphere_radius = 0.22
		f.direction = Vector3.UP
		f.spread = 12.0
		f.gravity = Vector3(0, 2.5, 0)
		f.initial_velocity_min = 0.3
		f.initial_velocity_max = 0.8
		var fm := BoxMesh.new()
		fm.size = Vector3.ONE * 0.12
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.vertex_color_use_as_albedo = true
		fm.material = fmat
		f.mesh = fm
		var g := Gradient.new()
		g.set_color(0, Color(1, 0.85, 0.3))
		g.set_color(1, Color(0.9, 0.2, 0.05))
		f.color_ramp = g
		f.scale_amount_min = 0.6
		f.scale_amount_max = 1.2
		piv.add_child(f)
		var fl := OmniLight3D.new()
		fl.light_color = Color(1, 0.55, 0.2)
		fl.light_energy = 0.8
		fl.omni_range = 4.0
		fl.position = f.position + Vector3(0, 0.4, 0)
		piv.add_child(fl)
		fires.append(fl)
	var l := _label("UR-ALTAR\n[E] Neue Runde & Talente", Vector3(0, 6.2, 0), st, 80)
	l.name = "lbl"
	altar_fx = {"st": piv, "blade": blade, "light": light, "runes": runes, "minis": minis, "fires": fires, "lbl": l}


func _altar_tick(delta: float) -> void:
	if altar_fx.is_empty() or local_player == null or not is_instance_valid(local_player):
		return
	var st: Node3D = altar_fx.st
	if not is_instance_valid(st) or local_player.global_position.distance_to(st.global_position) > 60.0:
		return
	var t := Time.get_ticks_msec() * 0.001
	var ready := blades_now() > 0 and won
	var blade: Node3D = altar_fx.blade
	blade.rotate_z(-delta * (2.4 if ready else 0.6))
	blade.position.y = 3.7 + sin(t * 1.3) * 0.15
	blade.rotation.y = sin(t * 0.4) * 0.5
	altar_fx.light.light_energy = (2.6 if ready else 1.2) + sin(t * (6.0 if ready else 2.0)) * 0.3
	for k in altar_fx.runes.size():
		var r: Node3D = altar_fx.runes[k]
		var an: float = t * 0.35 + k * TAU / altar_fx.runes.size()
		r.position = Vector3(cos(an) * 2.2, 2.3 + sin(t * 1.1 + k) * 0.35, sin(an) * 2.2)
		r.rotation.y = -an + PI / 2.0
	var n := mini(blades, altar_fx.minis.size())
	for k in altar_fx.minis.size():
		var m: Node3D = altar_fx.minis[k]
		m.visible = k < n
		if k < n:
			var an: float = -t * 0.6 + k * TAU / maxf(1.0, float(n))
			m.position = Vector3(cos(an) * 1.5, 3.7 + sin(t * 2.0 + k) * 0.1, sin(an) * 1.5)
			m.rotation = Vector3(0, -an, t * 3.0)
	for fl in altar_fx.fires:
		fl.light_energy = 0.7 + randf() * 0.25
	altar_fx.lbl.text = "UR-ALTAR\n%s" % ("[E] Neue Runde bereit! +%d Blätter" % blades_now() if ready else "[E] Neue Runde & Talente")
	altar_fx.lbl.modulate = Color(1, 0.85, 0.3) if ready and int(t * 2.0) % 2 == 0 else Color.WHITE


var altar_tab := 0


## Update 56: Altar-Fenster mit zwei Reitern (vorher alles auf einer Seite, der Baum war abgeschnitten)
func _fill_altar() -> void:
	overlay_title.text = "RUNDE %d" % season
	var now := blades_now()
	var ra: GridContainer = guistil.raster(overlay_body)
	guistil.kachel(ra, "ur_blatt", guistil.GOLD, "%d goldene Sägeblätter" % blades, "Ihr habt [b]+%d %%[/b] Geld für immer." % (blades * 10), [], "card_max")
	guistil.kachel(ra, "tool3", guistil.GOLD, "%d Talentpunkte frei" % talent_points(), "Lernen: am Talent-Baum neben dem Altar.", [])
	var base := int(floor(sqrt(season_earned / 50000.0)))
	var next_at := pow(float(base + 1), 2.0) * 50000.0
	var prev_at := pow(float(base), 2.0) * 50000.0
	guistil.leiste(overlay_body, "Neue Runde")
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	_card(overlay_body).add_child(pv)
	_lbl(pv, 22, INK).text = "Ihr bekommt jetzt %d neue Blätter" % now
	guistil.balken(pv, season_earned - prev_at, next_at - prev_at, "", Color(1, 0.75, 0.2))
	guistil.absatz(pv, "Nächstes Blatt bei [b]%s[/b] verdientem Geld (jetzt %s). Mega-Baum geschafft: +25 Blätter." % [fmt(next_at), fmt(season_earned)])
	guistil.hinweis(overlay_body, "Axt, Rucksack, Sägemühle und Upgrades kosten dann %d Mal so viel wie in Runde 1." % RUNDE.preis(season + 1))
	var two: GridContainer = guistil.raster(overlay_body)
	guistil.kachel(two, "st_truhe", Color(0.55, 0.8, 0.4), "Das bleibt", "Camp, Truhe, Trophäen, Talente, Blätter", [])
	guistil.kachel(two, "tool0", Color(0.9, 0.5, 0.35), "Das fängt neu an", "Geld, Werkzeug, Zonen, Helfer, Maschinen", [], "card_off")
	var can := won and now > 0
	var confirm := prestige_confirm > Time.get_ticks_msec()
	var b: Button = guistil.knopf(overlay_body, "Wirklich? Nochmal klicken!" if confirm else "NEUE RUNDE STARTEN  (+%d Blätter)" % now, can, _neu_starten)
	b.custom_minimum_size = Vector2(420, 58)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if can:
		_runde_hinweis()
	else:
		guistil.hinweis(overlay_body, "Geht erst, wenn ihr am Mega-Baum fertig seid." if not won else "Verdient erst etwas Geld in dieser Runde.").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Talentbaum als echter Baum: Stamm unten, drei Aeste, runde Knoten mit Icons und Fortschrittsring
const TALENT_REQ := {"krit": "axt", "gold": "krit", "helfer": "start", "offline": "helfer", "magnet": "rucksack", "zone": "magnet"}
const TALENT_ICON := {"axt": "tool3", "krit": "t_krit", "gold": "t_gold", "start": "t_start", "helfer": "helfer0",
	"offline": "t_offline", "rucksack": "st_rucksack", "magnet": "t_magnet", "zone": "t_zone"}


func talent_open(k: String) -> bool:
	return not TALENT_REQ.has(k) or tal(TALENT_REQ[k]) > 0


# ---------------------------------------------------------------- Einstellungen (Esc)

const SETTINGS_PATH := "user://einstellungen.cfg"
const QUALITY_NAMES := ["Niedrig (schnell)", "Mittel", "Hoch", "Ultra"]
const QUALITY_TEXT := ["Ohne Schatten und ohne Gras, die Welt ist etwas gröber gezeichnet. Für schwache Rechner.",
	"Schatten in der Nähe, Gras und Leuchten. Für Laptops ohne eigene Grafikkarte.",
	"Dazu Dunst zwischen den Bäumen, weichere Schatten in den Ecken und glatte Kanten.",
	"Dazu feinere Schatten, doppelt so weit, und die glattesten Kanten. Für starke Grafikkarten."]
const FPS_CHOICES := [30, 60, 75, 90, 120, 144, 165, 240, 0]
var cfg := {"welt": 0, "hud_rel": true, "look": 0, "look_zone": 1, "sprache": 0, "vol": 80.0, "stumm_hg": false, "sfx": 100.0, "umgebung": 100.0, "musik": 100.0, "quality": 2, "view": 150.0, "fps": 120, "vsync": false, "vollbild": false, "vb174": true, "sens": 1.0, "maus_um": false, "maus_fest": true, "fov": 75.0, "shake": true, "sanft": false, "schaerfe": 100.0, "filme": true, "hud": 1.0, "menu": 1.0, "kompass": 1.3, "pixel": 0, "show_fps": false, "keys": {}, "name": "", "skin": 0, "tut": 0, "tutg": [], "farb": 0, "tts": false, "streamer": false, "neu_gesehen": 0, "gemuet": false, "hilfe": false, "tafel_auf": false, "leiste": ["", "", "", "", "", "", ""], "zoom": 5.0, "rune_ord": [], "oben": false, "ich": false, "knopf": 100.0, "vibr": true, "runden": false, "auto_q": true, "auto_q_hoch": 0, "spar": 0, "upd_handy": 0, "ruhe": false, "einfach": false, "sperre": {}, "gesehen": [], "merk": {}, "toene": {}, "tipp_nr": 0, "band_versatz": 0.0, "band_stufe": 0, "band_geuebt": false}
var hintergrund := false     # ein anderes Fenster ist vorne
var maus_war := false        # da war die Maus schon gefangen (darum kümmert sich Godot)
var maus_holen := false      # sie sollte im Hintergrund gefangen werden: erst, wenn das Spiel wieder vorne ist


## Welt fertig geladen, während man im Browser ist: das Spiel zieht einem dort nicht die Maus weg
func _maus_in_ruhe() -> void:
	if hintergrund and not maus_war and not mobile and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		maus_holen = true
var tempo: RefCounted = preload("res://handytempo.gd").new()  # Runde 201: Automatik am Handy
const SPRACHE := preload("res://sprache.gd")
const BILDSCHIRM := preload("res://bildschirm.gd")
const UEBER := preload("res://ueberspiel.gd")
const HARMLOS_PRUEF := preload("res://harmlos_pruef.gd")
const PLATTFORM := preload("res://plattform.gd")
const PIXEL_NAMES := ["Aus (glatt)", "Fein", "Normal", "Grob"]
const PIXEL_ROWS := [0, 360, 270, 200]  # Ziel-Hoehe in Pixeln
var pixel_rect: ColorRect
var outline_mi: MeshInstance3D


func _einstellungen_lesen() -> void:
	var cf := ConfigFile.new()
	if mobile:  # Start-Werte fürs Handy, danach gilt, was man selbst einstellt
		cfg.merge(tempo.start_werte(), true)
		cfg.kompass = 0.9
	if SPEICHER.cfg_lesen(cf, SETTINGS_PATH):
		for k in cfg:
			var v = cf.get_value("einstellungen", k, cfg[k])
			if typeof(v) == typeof(cfg[k]) or (typeof(v) in [TYPE_INT, TYPE_FLOAT] and typeof(cfg[k]) in [TYPE_INT, TYPE_FLOAT]):
				cfg[k] = v
		SACHEN.einstellungen(cfg)
		cfg.vollbild = BILDSCHIRM.vollbild_gewollt(cf)
		if not cf.has_section_key("einstellungen", "umgebung"):  # hing früher am Effekte-Regler: klingt nach dem Update wie vorher
			cfg.umgebung = cfg.sfx
		if mobile and not cf.has_section_key("einstellungen", "oben"):  # alte Handy-Version: ihre Größen passen nicht mehr
			cfg.merge({"kompass": 0.9, "hud": 1.0, "menu": 1.0}, true)
		elif not cf.has_section_key("einstellungen", "hud_rel") and not is_equal_approx(float(cfg.hud), 1.0):
			cfg.hud = clampf(float(cfg.hud) / ui_faktor(Vector2(get_window().size)), 0.7, 1.6)  # vor Update 139 selbst größer gestellt: bleibt gleich groß
		if not mobile and not cf.has_section_key("einstellungen", "maus_fest"):  # bis 209 hing das Maus-Tempo an der Bildschirm-Größe: fühlt sich nach dem Update gleich an
			var schirm := Vector2(DisplayServer.screen_get_size()) * (1.0 if cfg.vollbild else 0.8)
			cfg.sens = snappedf(clampf(float(cfg.sens) / (ui_faktor(schirm) * clampf(float(cfg.hud), 0.7, 1.6)), 0.2, 3.0), 0.05)
		if mobile and not cf.has_section_key("einstellungen", "spar"):  # Runde 201: einmal neu, die alten Werte waren am Handy zu schwer
			cfg.merge(tempo.start_werte(), true)
	else:
		if not mobile and RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
			cfg.quality = 1  # keine eigene Grafikkarte: gleich passend anfangen, die Automatik geht höher, wenn es flüssig läuft
		if OS.get_locale_language() != "de" and not "--schriftcheck" in OS.get_cmdline_user_args():  # erstes Mal hier: Sprache vom Rechner; wer schon spielt, behält Deutsch
			cfg.sprache = 1
	if "--streamer" in OS.get_cmdline_user_args():  # Kontrollbilder
		cfg.streamer = true
	if "--englisch" in OS.get_cmdline_user_args():
		cfg.sprache = 1
	elif "--deutsch" in OS.get_cmdline_user_args():
		cfg.sprache = 0


func _load_settings() -> void:
	SPRACHE.person(str(cfg.name))
	SPRACHE.setzen(int(cfg.sprache))
	guistil.setze_look(int(cfg.look))
	_apply_settings()
	_apply_bindings()


var aq_t := -30.0          # nach dem Einsteigen erst einmal fertig laden lassen
var aq_n := 0
var aq_gut := 0             # so oft lief es schon 10 s lang flüssig, seit die Grafik einfacher ist
const AQ_GUT := 30          # fünf Minuten


## Läuft das Spiel 10 s lang zu langsam, geht die Grafik eine Stufe runter. Wer selbst eine Stufe wählt, behält sie (cfg.auto_q).
## Update 196: läuft es danach fünf Minuten lang flüssig, geht sie eine Stufe zurück, höchstens bis zum Start-Wert. Wird es damit wieder
## zu langsam, bleibt sie für immer unten (cfg.auto_q_hoch: 0 = noch nie erhöht, 1 = erhöht, 2 = ging nicht gut), sonst springt sie hin und her.
func _auto_quali(delta: float, aktiv: bool) -> void:
	if not cfg.auto_q or (netze and not netze.fertig):  # solange die Welt noch aufgeräumt wird, sagt das Tempo nichts
		return
	var hoch: bool = int(cfg.quality) < 2 and int(cfg.auto_q_hoch) < 2
	if int(cfg.quality) <= 0 and not hoch:
		return
	aq_t += delta
	if aq_t < 0.0:
		return
	if not aktiv:  # im Hintergrund bremst das System selbst
		aq_t = 0.0
		aq_n = 0
		return
	aq_n += 1
	if aq_t < 10.0:
		return
	var fps := aq_n / aq_t
	var soll := 45.0
	if int(cfg.fps) > 0:
		soll = minf(soll, int(cfg.fps) * 0.8)
	aq_t = 0.0
	aq_n = 0
	if fps >= soll:
		if hoch and fps >= minf(soll * 1.3, (int(cfg.fps) if int(cfg.fps) > 0 else 60) * 0.95):
			aq_gut += 1
		if aq_gut < AQ_GUT:
			return
		aq_gut = 0
		cfg.auto_q_hoch = 1
		_set_cfg("quality", int(cfg.quality) + 1)
		notify_local("Das Spiel läuft jetzt flüssig. Die Grafik ist wieder schöner.")
		return
	aq_gut = 0
	if int(cfg.quality) <= 0:
		return
	aq_t = -5.0
	if int(cfg.auto_q_hoch) == 1:
		cfg.auto_q_hoch = 2
	_set_cfg("quality", int(cfg.quality) - 1)
	notify_local("Das Spiel lief zu langsam. Die Grafik ist jetzt einfacher. Ändern kannst du das in den Einstellungen.")


func schatten_weit() -> float:
	return ([0.0, 25.0, 30.0, 50.0] if mobile else [0.0, 40.0, 45.0, 90.0])[int(cfg.quality)]


func _save_settings() -> void:
	var cf := ConfigFile.new()
	for k in cfg:
		cf.set_value("einstellungen", k, cfg[k])
	SPEICHER.cfg_schreiben(cf, SETTINGS_PATH)


func _apply_settings() -> void:
	if SPRACHE.streamer != bool(cfg.streamer):
		SPRACHE.streamer = bool(cfg.streamer)
		SPRACHE.setzen(int(cfg.sprache))
	for e in [name_edit, ip_edit]:
		if is_instance_valid(e):
			e.secret = SPRACHE.streamer
	var v: float = clampf(float(cfg.vol), 0.0, 100.0) / 100.0
	AudioServer.set_bus_mute(0, v <= 0.001 or hintergrund and bool(cfg.stumm_hg))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))
	var mu: float = clampf(float(cfg.musik), 0.0, 100.0) / 100.0  # eigener Regler: alles, was spielt und singt, läuft über diese zwei Busse
	const JUKE := preload("res://jukebox.gd")
	for b in [JUKE.band_bus(), JUKE.radio_bus()]:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(b), mu <= 0.001)
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), linear_to_db(maxf(mu, 0.001)))
	Engine.max_fps = _fps_grenze(DisplayServer.screen_get_refresh_rate())
	var headless := DisplayServer.get_name() == "headless"
	if not headless:
		var takt := DisplayServer.VSYNC_ENABLED if cfg.vsync or OS.has_feature("mobile") else DisplayServer.VSYNC_DISABLED  # Handy: Bilder im Takt der Anzeige, sonst zittert es
		if DisplayServer.window_get_vsync_mode() != takt:
			DisplayServer.window_set_vsync_mode(takt)
		if not OS.has_feature("mobile") and OS.get_cmdline_user_args().is_empty():  # Testläufe behalten ihre feste Fenstergröße
			BILDSCHIRM.setzen(bool(cfg.vollbild))
	if mobile:
		tempo.sicht()
	else:
		vis_r = clampf(float(cfg.view), 60.0, 300.0)
		for key in chunk_vis:
			for mmi in chunk_vis[key].inst:
				mmi.visibility_range_end = vis_r
	var q: int = clampi(int(cfg.quality), 0, 3)
	if sun:
		sun.shadow_enabled = q > 0
		sun.directional_shadow_max_distance = schatten_weit()  # Handy: im Wald war die Schatten-Karte so teuer wie das halbe Bild
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q == 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if not mobile:  # Ultra: doppelt so feine Schatten mit weicherem Rand, sonst wären sie auf 90 m gröber als auf Hoch
		RenderingServer.directional_shadow_atlas_set_size(8192 if q == 3 else 4096, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if q == 3 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	if env_res:
		env_res.glow_enabled = q > (1 if mobile else 0)
		env_res.ssao_enabled = q >= 2 and not mobile
		env_res.volumetric_fog_enabled = q >= 2 and not mobile
		env_res.sdfgi_enabled = false
	var vp := get_viewport()
	var ps := _pixel_size()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	var scharf := clampf(float(cfg.schaerfe), 50.0, 100.0) / 100.0  # selbst gewählte Auflösung der 3D-Welt, Schrift bleibt scharf
	vp.scaling_3d_scale = (1.0 / ps) if ps > 1 else (0.75 if q == 0 else 1.0) * scharf
	if mobile and ps == 1:  # Handys haben mehr Bildpunkte, als man sieht: weniger rechnen, die Anzeige bleibt scharf
		vp.scaling_3d_scale = tempo.aufloesung()
	vp.msaa_3d = Viewport.MSAA_4X if q == 3 and ps == 1 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 2 and ps == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	if pixel_rect:
		pixel_rect.visible = ps > 1
		(pixel_rect.material as ShaderMaterial).set_shader_parameter("pixel_size", float(ps))
	if outline_mi:
		outline_mi.visible = ps > 1
	if plants_root:
		plants_root.visible = q > 0
	if mobile:
		_perf_stufe(q)
	_ui_groesse()
	if overlay and guistil:
		overlay.scale = Vector2.ONE * guistil.groesse()
		if overlay_kind != "":
			_fit_overlay.call_deferred()  # sonst ragt ein größeres Fenster aus dem Bild
	_kompass_groesse()
	if local_player and is_instance_valid(local_player) and local_player.cam:
		local_player.cam.fov = local_player.sichtfeld()


## Anzeige wächst mit dem Fenster: gebaut für 1920x1080, auf 4K doppelt so groß, im kleinen Fenster kleiner statt übereinander
## In der Taskleiste rechnet das Spiel weiter (Freunde spielen vielleicht), aber nicht mit 120 Bildern, die keiner sieht
func _minimiert() -> void:
	await get_tree().create_timer(0.5, true, false, true).timeout
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
		Engine.max_fps = 30


func _wieder_da() -> void:
	Engine.max_fps = _fps_grenze(DisplayServer.screen_get_refresh_rate())


## VSync zeichnet im Takt des Bildschirms. Eine Grenze knapp darunter (120 auf 144 Hz) würde jedes sechste Bild doppelt zeigen
func _fps_grenze(hz: float) -> int:
	var n := int(cfg.fps)
	return maxi(n, ceili(hz)) if cfg.vsync and n >= 120 and not mobile else n


const MENUE_HOECHSTENS := 1.15  # im Hauptmenü stehen Titel, Tafel und Figur nebeneinander, größer passt das nicht ins Bild

const BREIT_HOECHSTENS := 2.4      # 21 zu 9 (3440x1440) füllt die Anzeige noch ganz

func _ui_groesse() -> void:
	var w := Vector2(get_window().size)
	get_window().content_scale_factor = clampf(float(cfg.hud), 0.7, 1.6 if in_game else MENUE_HOECHSTENS) * (ui_faktor_handy(w) if mobile else ui_faktor(w))
	if not mobile and ui_root:  # doppelt breite Bildschirme (32 zu 9): Anzeigen und Fenster bleiben im mittleren Teil, sonst muss man den Kopf drehen
		var rand := Vector2(maxf(0.0, (w.x - w.y * BREIT_HOECHSTENS) * 0.5), 0.0)
		rand_setzen(rand, rand)
	if local_player and is_instance_valid(local_player) and local_player.cam:  # Klapp-Handy auf- oder zugemacht, Fenster am PC breiter gezogen
		local_player.cam.fov = local_player.sichtfeld()


## So weit ging die Maus wirklich. event.relative ist durch die Größe der Anzeigen geteilt: auf 4K drehte man sich nur halb so schnell.
func maus_weg(e: InputEventMouseMotion) -> Vector2:
	if mobile:
		return e.relative
	return e.screen_relative * Vector2(1.0, -1.0 if cfg.maus_um else 1.0)


static func ui_faktor(w: Vector2) -> float:
	return clampf(minf(w.x / 1920.0, w.y / 1080.0), 0.6, 3.0)


## Handy: kleiner Bildschirm nah am Auge, alles muss für Finger groß genug sein
static func ui_faktor_handy(w: Vector2) -> float:
	return maxf(0.4, minf(w.x / 1150.0, w.y / 690.0))


func _setup_pixel_look() -> void:
	outline_mi = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	outline_mi.mesh = qm
	outline_mi.custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))
	outline_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var om := ShaderMaterial.new()
	om.shader = load("res://shaders/outline.gdshader")
	outline_mi.material_override = om
	add_child(outline_mi)
	var layer := CanvasLayer.new()
	layer.layer = 0  # ueber der 3D-Welt, unter dem HUD (Ebene 1)
	add_child(layer)
	pixel_rect = ColorRect.new()
	pixel_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pixel_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/pixel.gdshader")
	pixel_rect.material = pm
	layer.add_child(pixel_rect)


## Pixelgroesse aus Fensterhoehe; 3D wird gleich in der kleinen Aufloesung gerendert (schnell + scharf)
func _pixel_size() -> int:
	var rows: int = PIXEL_ROWS[clampi(int(cfg.pixel), 0, 3)]
	if rows == 0:
		return 1
	return maxi(1, roundi(get_viewport().get_visible_rect().size.y / rows))


func _set_cfg(k: String, v) -> void:
	cfg[k] = v
	_apply_settings()
	_save_settings()


func _settings_slider(parent: Node, text: String, k: String, lo: float, hi: float, step: float, suffix := "") -> void:
	var r := _settings_zeile(parent, text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(cfg[k])
	s.custom_minimum_size = Vector2(290, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(s)
	var val := _lbl(r, 18, INK)
	val.custom_minimum_size = Vector2(84, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var show := func(x: float): val.text = ("%d" % int(x) if step >= 1.0 else "%.2f" % x) + suffix
	show.call(s.value)
	if k in ["menu", "hud"]:  # Update 147: das Fenster wächst selbst mit, darum gilt der Wert erst beim Loslassen
		var zieht := [false]
		s.drag_started.connect(func(): zieht[0] = true)
		s.drag_ended.connect(func(_neu: bool):
			zieht[0] = false
			_set_cfg(k, s.value))
		s.value_changed.connect(func(x: float):
			show.call(x)
			if not zieht[0]:  # Mausrad oder Pfeiltasten
				_set_cfg(k, x))
		return
	s.value_changed.connect(func(x: float):
		show.call(x)
		_set_cfg(k, x))


## Eine Zeile Einstellungen: links worum es geht, rechts kommt der Regler dazu
func _settings_zeile(parent: Node, text: String) -> HBoxContainer:
	var r := _row(parent)
	r.custom_minimum_size.y = 46
	var l := _lbl(r, 18, INK)
	l.text = text
	l.custom_minimum_size.x = 280
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


## Die fünf Fenster-Looks als Bilder zum Anklicken
func _look_wahl(parent: Node) -> void:
	var weit: int = maxi(int(cfg.look_zone), unlocked_zone if in_game else 1)  # im Hauptmenü zählt die weiteste je erreichte Zone
	var r := _row(parent)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in guistil.LOOKS.LOOKS.size():
		var l: Dictionary = guistil.LOOKS.LOOKS[i]
		var offen: bool = weit >= int(l.ab)
		var v := VBoxContainer.new()
		r.add_child(v)
		var b := TextureButton.new()
		b.texture_normal = guistil.LOOKS.blatt(i)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.custom_minimum_size = Vector2(118, 74)
		b.disabled = not offen
		b.modulate = Color.WHITE if offen else Color(0.45, 0.42, 0.4)
		b.pressed.connect(func():
			cfg.look_zone = weit
			_set_cfg("look", i)
			guistil.setze_look(i)
			_fill_overlay())
		v.add_child(b)
		var t := _lbl(v, 16, INK if offen else Color(0.45, 0.35, 0.25))
		t.text = (l.name if offen else "ab Zone %d" % int(l.ab)) if int(cfg.look) != i else "✓ " + tr(l.name)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _tasten_liste(parent: Node) -> void:
	guistil.absatz(parent, "Klick auf eine Taste und drück dann die neue. [b]Esc[/b] bricht ab. Ist die Taste schon vergeben, tauschen die beiden.")
	var kg := GridContainer.new()
	kg.columns = 4
	kg.add_theme_constant_override("h_separation", 14)
	kg.add_theme_constant_override("v_separation", 6)
	parent.add_child(kg)
	for pair in BIND_NAMES:
		var l := _lbl(kg, 17, INK)
		l.text = pair[1]
		l.custom_minimum_size = Vector2(150, 0)
		var act: String = pair[0]
		var b := _btn(kg, "Drück jetzt ..." if rebinding == act else _bind_text(act), true, func():
			rebinding = act
			_fill_overlay())
		b.theme_type_variation = "SmallButton"
		b.custom_minimum_size = Vector2(170, 40)
	_btn(parent, "Alle Tasten wie am Anfang", not cfg.keys.is_empty(), func():
		_tasten_zurueck()
		_save_settings()
		_fill_overlay())


func _settings_option(parent: Node, text: String, items: Array, current: int, cb: Callable) -> void:
	var r := _settings_zeile(parent, text)
	var o := OptionButton.new()
	for it in items:
		o.add_item(str(it))
	o.selected = current
	o.custom_minimum_size = Vector2(384, 0)
	o.add_theme_font_size_override("font_size", 18)
	o.item_selected.connect(cb)
	r.add_child(o)


func _settings_check(parent: Node, text: String, k: String) -> void:
	var r := _settings_zeile(parent, text)
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(110, 0)
	var zeig := func(on: bool):
		b.text = "An" if on else "Aus"
		b.theme_type_variation = "AnKnopf" if on else "AusKnopf"
	b.button_pressed = bool(cfg[k])
	zeig.call(b.button_pressed)
	b.toggled.connect(func(on: bool):
		zeig.call(on)
		play_sfx("pop", null, -8.0, 1.3)
		_set_cfg(k, on))
	r.add_child(b)


## "Freunde einladen" mit Beitritts-Code (statt dauernd unten links im Bild)
func _invite_row(parent: Node) -> void:
	if not (in_game and multiplayer.multiplayer_peer and multiplayer.is_server()):
		return
	var code: String = einladen.mein_code()
	guistil.kachel(parent, "helfer0", Color(0.6, 0.85, 0.5), "Freunde einladen", "Dein Code: %s\nSchick ihn deinen Freunden." % code if code != "" else "Code wird geholt ...", [["Code kopieren", code != "", code_kopieren]], "card", -1, true)


const BIND_NAMES := [["move_forward", "Vorwärts"], ["move_back", "Rückwärts"], ["move_left", "Links"], ["move_right", "Rechts"],
	["jump", "Springen"], ["sprint", "Rennen"], ["schleichen", "Schleichen (halten)"], ["chop", "Hacken"], ["shoot", "Waffe"], ["interact", "Benutzen"],
	["inventory", "Rucksack"], ["build", "Bauen"], ["view", "Ansicht wechseln"], ["hud_weg", "Anzeigen aus / an"], ["vollbild", "Vollbild an / aus"], ["ping", "Markieren / Helfer rufen"], ["photo", "Foto"],
	["save", "Speichern"], ["copy_ip", "Code kopieren"], ["mount", "Reittier"], ["haken", "Enterhaken"], ["stamm", "Stamm werfen"], ["ab_wirbel", "Wirbelwind"], ["ab_abprall", "Abprall-Axt"], ["ab_sog", "Holz-Sog"], ["ab_stampf", "Erdstampfer"], ["ab_wut", "Holzfäller-Wut"], ["ab_riese", "Riesen-Axt"], ["werfen", "Axt werfen"], ["tagebuch", "Opas Notizbuch"], ["weltkarte", "Weltkarte"], ["lupe", "Zoom (halten)"], ["team", "Team / Emotes"], ["pfeifen", "Pfeifen (halten: Helfer rufen)"], ["juwelen", "Runen umstecken"], ["holztafel", "Holztafel"],
	["werte", "Deine Werte"], ["aufgaben", "Aufgaben"], ["namen", "Namen und Erklärungen (halten)"], ["affensache", "Affen-Sache wechseln"], ["tut_skip", "Einführung überspringen"],
	["item1", "Leiste 1"], ["item2", "Leiste 2"], ["item3", "Leiste 3"], ["item4", "Leiste 4"], ["item5", "Leiste 5"], ["item6", "Leiste 6"], ["item7", "Leiste 7"], ["item8", "Leiste 8"], ["item9", "Leiste 9"]]
var rebinding := ""
var einst_tab := 0        # offener Reiter in den Einstellungen, -1 = Pause (nur im Spiel)


func _event_name(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var n := OS.get_keycode_string(ev.physical_keycode if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_keycode_from_physical(ev.physical_keycode))  # wie es auf der Taste steht (Y und Z)
		var de := {"Up": "Pfeil hoch", "Down": "Pfeil runter", "Left": "Pfeil links", "Right": "Pfeil rechts"} if cfg.sprache == 0 else {}
		return {"Ctrl": "Strg", "AsciiCircum": "^", "Ssharp": "ß", "Minus": "-", "Space": "Leertaste", "QuoteLeft": "`" if cfg.sprache == 1 else "^"}.get(n, de.get(n, n))
	if ev is InputEventMouseButton:
		return {MOUSE_BUTTON_LEFT: "Linksklick", MOUSE_BUTTON_RIGHT: "Rechtsklick", MOUSE_BUTTON_MIDDLE: "Mausrad-Klick"}.get(ev.button_index, "Maus %d" % ev.button_index)
	return "?"


func _bind_text(action: String) -> String:
	var names := []
	for ev in InputMap.action_get_events(action):
		if _event_name(ev) != "?":  # Controller-Knöpfe haben hier keinen Namen
			names.append(_event_name(ev))
	return " / ".join(names) if not names.is_empty() else "-"


## Gespeicherte Tastenbelegung anwenden ("k:<code>" Taste, "m:<knopf>" Maus)
func _apply_bindings() -> void:
	if cfg.keys.get("ab_wirbel", "") == "k:%d" % KEY_Q:  # früher Standard, [Q] wirft jetzt Stämme
		cfg.keys.erase("ab_wirbel")
	for neu in [["stamm", KEY_Q], ["ab_wirbel", KEY_Z], ["holztafel", KEY_Y], ["ab_stampf", KEY_QUOTELEFT], ["ab_wut", KEY_0], ["ab_riese", KEY_MINUS], ["schleichen", KEY_CTRL]]:  # die Taste hat der Spieler schon anders belegt: seine Wahl gilt
		if not cfg.keys.has(neu[0]) and "k:%d" % neu[1] in cfg.keys.values():
			InputMap.action_erase_events(neu[0])
	for action in cfg.keys:
		if not InputMap.has_action(action):
			continue
		var code := str(cfg.keys[action])
		var ev: InputEvent
		if code.begins_with("k:"):
			ev = InputEventKey.new()
			ev.physical_keycode = int(code.substr(2))
		elif code.begins_with("m:"):
			ev = InputEventMouseButton.new()
			ev.button_index = int(code.substr(2))
		elif code == KEINE_TASTE:
			InputMap.action_erase_events(action)
			continue
		else:
			continue
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, ev)
	_add_pad_events()  # Controller-Knoepfe nicht durch die Tastatur-Belegung verlieren
	if faehig:
		faehig.tasten()
	if not mobile:
		SPRACHE.tasten_setzen(_andere_tasten(), int(cfg.sprache))


## So heißen die Tasten in den Texten ("Drück [T]")
const TASTEN_TEXT := {"E": "interact", "Q": "stamm", "Tab": "inventory", "M": "weltkarte", "T": "team", "B": "build", "P": "photo", "X": "werfen", "J": "tagebuch", "Z": "holztafel", "Y": "holztafel",
	"K": "juwelen", "H": "mount", "G": "haken", "V": "view", "O": "werte", "L": "aufgaben", "U": "pfeifen", "C": "lupe", "N": "affensache", "F1": "hud_weg", "F2": "copy_ip", "F4": "tut_skip", "Alt": "namen",
	"Strg": "schleichen", "Leertaste": "jump", "^": "ab_stampf", "0": "ab_wut", "ß": "ab_riese", "W": "move_forward", "S": "move_back", "Linksklick": "chop", "Rechtsklick": "shoot", "Mausrad-Klick": "ping"}


## Welche davon hier anders heißen: selbst umbelegt oder eine andere Tastatur (auf der englischen liegt die Holztafel auf Y)
func _andere_tasten() -> Dictionary:
	var aus := {}
	for t in TASTEN_TEXT:
		var a: String = TASTEN_TEXT[t]
		var n: String = _bind_text(a).split(" / ")[0]
		if n != t and (cfg.keys.has(a) or DisplayServer.get_name() != "headless"):
			aus[t] = n
	var lauf := ["move_forward", "move_left", "move_back", "move_right"].map(func(a): return _bind_text(a).split(" / ")[0])
	var alle := "".join(lauf) if lauf.all(func(n): return n.length() == 1) else " ".join(lauf)
	if alle != "WASD":
		aus["WASD"] = alle
	return aus


func _tasten_test() -> Array:
	if mobile:  # am Handy gibt es keine Tasten zum Umbelegen
		return []
	var f := []
	var alt: Dictionary = cfg.keys
	cfg.keys = {"interact": "k:%d" % KEY_T, "team": "k:%d" % KEY_E}  # vertauscht
	_apply_bindings()
	if (SPRACHE.tasten_text("[E] Holz und [T]") != "[T] Holz und [E]" or SPRACHE.tasten_text("[T] Holz und [E]") != "[T] Holz und [E]"):
		f.append("t-text" + SPRACHE.tasten_text("[E] Holz und [T]"))
	cfg.keys = {"move_forward": "k:%d" % KEY_I, "ab_wut": "k:%d" % KEY_F9}
	_apply_bindings()
	var lauf: String = SPRACHE.tasten_text("[%s] [%s] [%s]" % ["0", "WASD", "W"])
	if lauf != "[%s] [%s] [%s]" % ["F9", "IASD", "I"]:
		f.append("t-lauf " + lauf)
	cfg.keys = {"shoot": "k:%d" % KEY_F10}
	_apply_bindings()
	if SPRACHE.tasten_text("Rechtsklick: benutzen. Right-click") != "F10: benutzen. F10" or SPRACHE.tasten_text("Linksklick hackt") != "Linksklick hackt":
		f.append("t-klick " + SPRACHE.tasten_text("Rechtsklick: benutzen. Right-click"))
	_tasten_zurueck()
	_taste_setzen("werte", "k:%d" % KEY_I)
	if _tasten_code("inventory") != ["k:%d" % KEY_TAB]:
		f.append("t-zweite Taste weg %s" % [_tasten_code("inventory")])
	InputMap.action_erase_events("mount")  # ohne eigene Taste: die andere Sache geht leer aus, nie liegen zwei auf einer
	_taste_setzen("mount", "k:%d" % KEY_T)
	if _tasten_code("mount") != ["k:%d" % KEY_T] or not _tasten_code("team").is_empty():
		f.append("t-doppelt %s" % [_tasten_code("team")])
	_tasten_zurueck()
	if _bind_text("interact") != "E" or not _bind_text("inventory").begins_with("Tab"):
		f.append("t-zurck" + _bind_text("inventory"))
	cfg.keys = alt
	_apply_bindings()
	return f


const KEINE_TASTE := "-"

func _tasten_code(action: String) -> Array:
	return InputMap.action_get_events(action).filter(func(e): return e is InputEventKey or e is InputEventMouseButton) \
			.map(func(e): return "k:%d" % e.physical_keycode if e is InputEventKey else "m:%d" % e.button_index)


## Neue Taste für eine Sache. Lag dort schon etwas anderes, tauschen die beiden ihren Platz
func _taste_setzen(action: String, code: String) -> void:
	var alt := _tasten_code(action)
	for p in BIND_NAMES:
		var bleibt := _tasten_code(p[0])
		if p[0] == action or not code in bleibt:
			continue
		bleibt.erase(code)  # Rucksack liegt auf Tab und I: wer das I nimmt, lässt ihm Tab
		cfg.keys[p[0]] = (bleibt + alt + [KEINE_TASTE])[0]
	cfg.keys[action] = code
	_apply_bindings()


func _tasten_zurueck() -> void:
	cfg.keys = {}
	for p in BIND_NAMES:
		InputMap.erase_action(p[0])
	_setup_input()
	_apply_bindings()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		maus_ms = Time.get_ticks_msec()
	if event is InputEventMouseButton and event.pressed:
		last_click_ms = Time.get_ticks_msec()
		if event.button_index == MOUSE_BUTTON_LEFT and overlay_kind == "" and (not mobile or event.device == touch.GERAET) and (dorf == null or dorf.modus == "") and _lumi_im_blick():  # Update 75: auf Lumi klicken
			lumi_talk()
			get_viewport().set_input_as_handled()
			return
	if rebinding == "":
		return
	var code := ""
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode != KEY_ESCAPE:
			code = "k:%d" % event.physical_keycode
	elif event is InputEventMouseButton and event.pressed and (event.button_index <= MOUSE_BUTTON_MIDDLE or event.button_index >= MOUSE_BUTTON_XBUTTON1):  # auch die Daumen-Tasten der Maus
		code = "m:%d" % event.button_index
	else:
		return
	get_viewport().set_input_as_handled()
	var action := rebinding
	rebinding = ""
	if code != "":
		_taste_setzen(action, code)
		_save_settings()
	open_overlay("einstellungen")


func _fill_settings() -> void:
	overlay_title.text = "EINSTELLUNGEN"
	var namen := ["Grafik", "Klang", "Steuerung" if mobile else "Maus", "Anzeige", "Komfort", "Hilfe" if mobile else "Tasten", "Über"]
	var vorn := int(in_game and pause != null)
	einst_tab = maxi(einst_tab, -vorn)
	if vorn:
		namen.push_front("Menü")
	guistil.reiter(overlay_body, namen, einst_tab + vorn, func(i: int):
		einst_tab = i - vorn
		rebinding = ""
		_fill_overlay())
	if einst_tab < 0:
		overlay_title.text = "PAUSE" if pause.allein() else "MENÜ"
		pause.fenster(overlay_body)
		_invite_row(overlay_body)
		_menue_knoepfe()
		return
	var g := VBoxContainer.new()
	g.add_theme_constant_override("separation", 10)
	_card(overlay_body).add_child(g)
	match einst_tab:
		0:
			if mobile:  # Runde 201: das Wichtigste zuerst, am Handy sieht man nur drei Zeilen
				_settings_option(g, "Grafik", tempo.NAMEN, tempo.auto_name(), func(i: int): tempo.waehlen(i))
				if in_game:
					_btn(g, "Ruckel-Messung beenden" if komfort.ruckel.an else "Ruckelt es? Eine Minute messen", true, func():
						open_overlay("")
						komfort.ruckel.schalten(not komfort.ruckel.an))
					_btn(g, "Handy-Test: 40 Sekunden, sucht selbst, was bremst", true, func(): komfort.handytest.starten())
			_settings_option(g, "Sprache / Language", ["Deutsch", "English"], int(cfg.sprache), func(i: int):
				_set_cfg("sprache", i)
				SPRACHE.setzen(i))
			if not mobile:
				var q := clampi(int(cfg.quality), 0, 3)
				_settings_option(g, "Grafik-Qualität", [tr("Automatisch") + ("  (%s)" % tr(QUALITY_NAMES[q]) if cfg.auto_q else "")] + QUALITY_NAMES, 0 if cfg.auto_q else q + 1, func(i: int):
					cfg.auto_q = i == 0  # wer selbst wählt, behält seine Wahl
					cfg.auto_q_hoch = 0
					_set_cfg("quality", mini(q, 2) if i == 0 else i - 1)
					_fill_overlay())
				guistil.absatz(g, tr(QUALITY_TEXT[q]) + (" " + tr("Läuft es zu langsam, geht das Spiel von selbst eine Stufe herunter.") if cfg.auto_q else ""))
			_settings_slider(g, "Auflösung der Welt", "schaerfe", 50, 100, 5, " %")
			_settings_slider(g, "Sichtweite (Bäume)", "view", 60, 300, 10, " m")
			_settings_slider(g, "Sichtfeld", "fov", 60, 100, 1, " Grad")
			_settings_option(g, "Pixel-Look", PIXEL_NAMES, int(cfg.pixel), func(i: int): _set_cfg("pixel", i))
			if mobile and str(ProjectSettings.get_setting("application/config/project_settings_override", "")) != "":
				_settings_option(g, "Große Flächen im Bild? Anders zeichnen", ["Aus", "An"], int(cfg.einfach), func(i: int):
					_set_cfg("einfach", i == 1)
					komfort.zeichnen())
				guistil.absatz(g, "Das gilt, sobald du das Spiel neu startest.")
			var fps_names := []
			var fps_wahl: Array = [30, 60, 120] if mobile else FPS_CHOICES
			for f in fps_wahl:
				fps_names.append("Ohne Grenze" if f == 0 else ("30 FPS, spart Akku" if f == 30 and mobile else "%d FPS" % f))
			_settings_option(g, "Bilder pro Sekunde", fps_names, maxi(0, fps_wahl.find(int(cfg.fps))), func(i: int): _set_cfg("fps", fps_wahl[i]))
			if not mobile:
				_settings_check(g, "Ruhiges Bild, reißt nicht auseinander (VSync)", "vsync")
				_settings_check(g, "Vollbild", "vollbild")
			if mobile:
				guistil.hinweis(overlay_body, "Ruckelt es? Stell die Grafik auf Automatisch oder Flüssig. Hilft das nicht, miss eine Minute und schick uns ein Foto vom Ergebnis.")
			else:
				guistil.hinweis(overlay_body, "Ruckelt es? Stell die Qualität auf Mittel und die Sichtweite auf 100 m. Reißt das Bild beim Umschauen? Schalte Ruhiges Bild ein.")
		1:
			_settings_slider(g, "Alles zusammen", "vol", 0, 100, 1, " %")
			_settings_slider(g, "Effekte (Hacken, Münzen)", "sfx", 0, 100, 1, " %")
			_settings_slider(g, "Umgebung (Wald, Wetter, Wasser)", "umgebung", 0, 100, 1, " %")
			_settings_slider(g, "Musik (Band, Plattenspieler, Radio)", "musik", 0, 100, 1, " %")
			if not mobile:
				_settings_check(g, "Stumm, wenn ein anderes Fenster vorne ist", "stumm_hg")
			preload("res://bandtakt.gd").fuellen(self, overlay_body, g)
			KLANGLISTE.fuellen(self, overlay_body)
		2:
			_settings_slider(g, "Wisch-Tempo" if mobile else "Maus-Tempo", "sens", 0.2, 3.0, 0.05, "x")
			if not mobile:
				_settings_check(g, "Hoch und runter umdrehen", "maus_um")
			if mobile:
				_settings_slider(g, "Knopf-Größe", "knopf", 80, 130, 5, " %")
				_settings_check(g, "Vibrieren bei Treffern, Bäumen und Käufen", "vibr")
			_settings_check(g, "Kurze Filme beim Bauen", "filme")
			if mobile:
				_settings_check(g, "Kurze Runden mit Baum-Ziel", "runden")
			if komfort:
				_settings_slider(g, "Kamera-Abstand" if mobile else "Kamera-Abstand (Mausrad)", "zoom", komfort.ZOOM_MIN, komfort.ZOOM_MAX, 0.5, " m")
		3:
			_look_wahl(g)
			_settings_slider(g, "Größe: Fenster", "menu", 0.7, 1.5, 0.05, "x")
			_settings_slider(g, "Größe: Anzeigen und Schrift", "hud", 0.7, 1.6, 0.05, "x")
			_settings_slider(g, "Größe: Kompass", "kompass", 0.8, 2.0, 0.05, "x")
			if minikarte and not mobile:  # am Handy sind dort die Knöpfe
				minikarte.einstellungen(g)  # Update 107
			_settings_check(g, "FPS oben rechts anzeigen", "show_fps")
			_settings_check(g, "Ruhiger Modus: wenig Meldungen, und kein Affe klaut dir etwas", "ruhe")
			if mobile:
				_settings_option(g, "Updates von selbst laden", ["Nein, frag mich", "Ja, immer"], int(int(cfg.upd_handy) == 1), func(i: int): _set_cfg("upd_handy", 1 if i == 1 else 2))
		4:
			if komfort:
				komfort.settings_tab(g)  # Update 70
		5:
			if mobile:
				guistil.absatz(g, "\n".join(touch.HILFE.map(func(h): return "[b]%s[/b]: %s" % [tr(h[0]), tr(h[1])])))
			else:
				_tasten_liste(g)
		6:
			g.get_parent().queue_free()  # die Seite legt ihre Blätter selbst an
			UEBER.fuellen(self, overlay_body)
	if not vorn:
		_menue_knoepfe()


func _menue_knoepfe() -> void:
	var r := GridContainer.new()
	r.columns = 3
	r.add_theme_constant_override("h_separation", 10)
	r.add_theme_constant_override("v_separation", 10)
	overlay_body.add_child(r)
	if in_game:
		_btn(r, "Weiterspielen", true, func(): open_overlay(""))
		if multiplayer.is_server():
			var sb := _btn(r, "Speichern", not kreativ.an, func(): pass)
			sb.pressed.connect(func(): sb.text = "Gespeichert!" if save_game() else "Hat nicht geklappt")  # in der Pause stehen auch die Meldungen still
		if update_neu > VERSION:  # Update 88: Update-Knopf im Spiel
			_btn(r, "Jetzt updaten (%d)" % update_neu, not update_laeuft, func(): _do_update())
		elif not PROBE.ist() and not PLATTFORM.steam():
			_btn(r, "Update suchen", true, func():
				notify_local("Suche nach Updates... (du hast Version %d)" % VERSION)
				_check_update(false))
		_btn(r, "Zum Hauptmenü", true, func(): funktionen.team.rueck.vorher(func(): _show_menu("Zurück im Hauptmenü.", true)))
	else:
		_btn(r, "Fertig", true, func(): open_overlay(""))
	_btn(r, "Spiel beenden", true, func(): _spiel_aus())
	for b in r.get_children():
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if (b as Button).text in ["Zum Hauptmenü", "Spiel beenden"]:
			(b as Button).theme_type_variation = "GhostButton"


func _klang_test() -> Array:
	var alt := [cfg.sfx, cfg.umgebung]
	cfg.merge({"sfx": 40.0, "umgebung": 10.0}, true)
	var ok: bool = klang_regler("l_regen") == 0.1 and klang_regler("bird") == 0.1 and klang_regler("chop") == 0.4 and klang_regler("l_motor") == 0.4
	cfg.sfx = alt[0]
	cfg.umgebung = alt[1]
	return [] if ok else ["klang-regler"]


func _spiel_aus() -> void:
	var weg := func(): _notification(NOTIFICATION_WM_CLOSE_REQUEST)
	if in_game and funktionen:
		funktionen.team.rueck.vorher(weg)  # Update 161: erst der Rückblick auf den Tag
	else:
		weg.call()


func _selftest() -> void:
	get_tree().create_timer(600.0).timeout.connect(func():  # ein Skript-Fehler bricht den Test ab: nicht ewig hängen
		print("SELFTEST FAIL abgebrochen, siehe SCRIPT ERROR oben")
		get_tree().quit(1))
	await get_tree().create_timer(2.0).timeout
	var fails := []
	if welt6:
		welt6.bau.sofort = true  # Update 115: die alten Tests bauen sofort (Baustellen testet welt6 selbst)
	if multiplayer.is_server():
		money = 0
		var me := _player(1)
		var idx := -1
		for i in t_pos.size():
			if t_zone[i] == 1 and t_size[i] == 0 and t_state[i] == 0 and tree_pos(i).distance_to(_flat(SPAWN)) < 90:
				idx = i
				break
		me.position = tree_pos(idx) + Vector3(tree_r(idx) + 1.0, 0.5, 0)
		await get_tree().create_timer(0.3).timeout
		for n in 30:  # Update 115: ein kleiner Baum braucht jetzt etwa 10-14 Schläge
			if t_state[idx] != 0:
				break
			req_chop(idx, n == 0, n == 1)
			await get_tree().create_timer(0.5).timeout
		if t_state[idx] == 0:
			fails.append("faellen")
		await get_tree().create_timer(1.5).timeout
		for id in drops.keys():
			if drops.has(id) and drops[id].type == "holz":
				me.position = drops[id].node.position + Vector3(0, 0.5, 0)
				await get_tree().create_timer(0.3).timeout
		if int(carry.get(1, 0)) < 1:
			fails.append("aufheben")
		me.position = st_ort("muehle", Vector3(0, 0.5, -4))
		await get_tree().create_timer(1.2).timeout
		if money < 6:
			fails.append("verkaufen")
		print("money after sell=", money)
		_set_carry_list(1, [[1, 10.0], [1, 10.0]])
		prog["spielzeit"] = maxf(float(prog.get("spielzeit", 0.0)), ANFANGS_RUHE)
		monkeys[0].cd = 0.0
		monkeys[0].state = "wander"
		var mzb := _zone_band(monkeys[0].zone)
		var mrel: Vector3 = _flat(monkeys[0].pos) - _flat(CENTER)
		me.position = _at_q(atan2(mrel.z, mrel.x), (mzb.x + mzb.y) * 0.5) + Vector3(0, 0.5, 0)
		monkeys[0].pos = me.position - mrel.normalized() * 3.0 - Vector3(0, 0.5, 0)
		await get_tree().create_timer(2.5).timeout
		if int(carry.get(1, 0)) >= 2:
			fails.append("affe")
		# Bossbaum: spawnen, hauen, heilen
		var bid := _spawn_random_special("boss", SPAWN + Vector3(0, -1, -40))
		await get_tree().create_timer(0.3).timeout
		me.position = specials[bid].pos + Vector3(specials[bid].r + 1.0, 0.5, 0)
		await get_tree().create_timer(0.3).timeout
		last_hit[1] = 0
		req_chop_special(bid, true)
		var hp_after: float = specials[bid].hp
		if hp_after >= specials[bid].max:
			fails.append("boss")
		specials[bid].last = Time.get_ticks_msec() - 40000
		heal_acc = 0.0
		_specials_tick(0.01)
		if specials[bid].hp <= hp_after:
			fails.append("boss-heilen")
		specials[bid].hp = 1.0
		last_hit[1] = 0
		req_chop_special(bid, false)
		await get_tree().create_timer(0.5).timeout
		if specials.has(bid):
			fails.append("boss-faellen")
		money = 1000
		req_buy("tool")
		if tool_level != 1:  # Schleifen: 0 -> 1
			fails.append("kaufen")
		# Werkzeug in drei Schritten pro Axt: Schleifen, Veredeln, neue Axt; ungerade alte Stufen gehen mit
		if tool_ziel(0) != 1 or tool_ziel(1) != 3 or tool_ziel(2) != 3 or tool_ziel(3) != 5 or tool_ziel(4) != 5 or tool_ziel(33) != 35 or tool_ziel(5) != 8 or tool_schritt(5) != "Veredeln" \
				or tool_schritt(3) != "Neue Axt" or tool_stand() != " geschliffen" or not (tool_faktor(5) > tool_faktor(3) and tool_faktor(3) > tool_faktor(1) and tool_faktor(1) > tool_faktor(0)):
			fails.append("werkzeug-schritte")
		# Helfer-Plan: Bewerber-Bank: einstellen (sitzt gleich auf der Schulter), volle Crew, Preis nach Crew-Größe, entlassen
		hmarkt.fix()
		var hw77: Array = prog.hw.duplicate(true)
		var f77 := []
		prog.hw = []
		prog.bew = [{"k": 0, "n": "Testa", "tr": "flink", "gold": true}, {"k": 1, "n": "Testb", "tr": "stark", "gold": false}, {"k": 2, "n": "Testc", "tr": "fleissig", "gold": false}]
		money = 1e6
		var pr77: float = hmarkt.preis(prog.bew[0])
		hmarkt.req_hire(0)
		if prog.hw.size() != 1 or str(prog.hw[0].n) != "Testa" or hw_lvl(prog.hw[0]) != 3 or prog.bew.size() != 2 or int(hmarkt.traeger.get(0, -1)) != 1 or absf(money - (1e6 - pr77)) > 0.01:
			f77.append("einstellen %s" % str(prog.hw))
		hmarkt.traeger.clear()
		var pl77: int = hmarkt.plaetze()
		if pl77 < hmarkt.START_PLAETZE or pl77 > hmarkt.MAX_PLAETZE:
			f77.append("plaetze %d" % pl77)
		while prog.hw.size() < pl77:
			prog.hw.append({"n": "F%d" % prog.hw.size(), "xp": 0.0, "mood": 100.0, "task": "faellen", "tr": "flink", "k": 0})
		var m77 := money
		hmarkt.req_hire(0)  # Crew voll: darf nicht klappen
		if prog.hw.size() != pl77 or money != m77 or hmarkt.preis(prog.bew[0]) <= pr77:
			f77.append("voll")
		while prog.hw.size() < 3:
			prog.hw.append({"n": "G%d" % prog.hw.size(), "xp": 0.0, "mood": 100.0, "task": "faellen", "tr": "flink", "k": 0})
		var n77: String = str(prog.hw[2].n)
		hmarkt.traeger[2] = 1  # Fehler 1: ich trage Nummer 2, Nummer 0 wird entlassen
		hmarkt.req_entlassen(0)
		if int(hmarkt.traeger.get(1, -1)) != 1 or hmarkt.traeger.has(2) or str(prog.hw[1].n) != n77:
			f77.append("entlassen %s" % str(hmarkt.traeger))
		hmarkt.traeger.clear()
		var namen77 := {}
		for h in prog.hw:
			namen77[str(h.n)] = true
		for _i in 6:  # Fehler 8: keine doppelten Namen
			var nn: String = hmarkt._neuer().n
			if namen77.has(nn) or str(prog.bew).contains("\"%s\"" % nn):
				f77.append("name %s" % nn)
		prog.hw = hw77
		if not f77.is_empty():
			fails.append("helfermarkt %s" % str(f77))
		if wz2 and unlocked_zone < 3:  # Update 86: Spitzhacke gibt es erst ab Zone 3
			money = 1e12
			wz2.req_kauf("spitz")
			if wz2.hat("spitz"):
				fails.append("wz2-zone")
		if schwert_mesh().get_surface_count() != 5:
			fails.append("schwert-mesh")
		var tl88 := tool_level  # Update 88: die Kettensaege kann man nicht kaufen, nur bauen
		var sp88: Vector3 = _player(1).position
		tool_level = sbau.STUFE - 1
		money = 1e15
		req_buy("tool")
		if tool_level != sbau.STUFE - 1:
			fails.append("saege-kauf")
		inv[1] = {"eisen": 30, "kupfer": 30, "bernstein": 3, "harz": 40}
		_player(1).position = sbau.POS + Vector3(1.5, 0.5, 0)
		for k in 4:
			sbau.req_teil()
		if not sbau.naechstes().is_empty() or int(inv[1].get("eisen", 0)) != 12:
			fails.append("saege-teile %s" % str(prog.get("saege")))
		if up_cap() > sbau.STUFE - 1:
			for k in 3:
				sbau.req_zug()
			if tool_level != sbau.STUFE:
				fails.append("saege-an")
		tool_level = tl88
		prog.erase("saege")
		_player(1).position = sp88
		# Update 92: Wackel-Turm, Schubkarre, Riesenstamm, Namen ritzen (Host-Logik)
		var m92 := money
		_player(1).position = holz2.turm_pos() + Vector3(1.5, 0.5, 0)
		_set_carry_list(1, [[1, 10.0], [1, 10.0], [1, 10.0]])
		holz2.req_turm_auf()
		holz2.req_turm_auf()
		if prog.get("turm", []).size() != 2 or carry_list.get(1, []).size() != 1:
			fails.append("turm-auf %d" % prog.get("turm", []).size())
		holz2.req_turm_verkauf()
		if not prog.get("turm", [0]).is_empty() or money <= m92:
			fails.append("turm-verkauf")
		_set_carry_list(1, [])
		holz2._host_karren()
		if not holz2.karren.has(1):
			fails.append("karre-da")
		else:
			_player(1).position = holz2.karren[1].pos + Vector3(0, 0.5, 1.0)
			holz2.req_karre(true)
			_server_spawn_drop(_player(1).position + holz2._fwd(_player(1)) * 1.45, "holz", 10.0, 1)
			var did: int = next_drop_id - 1
			holz2.req_karre_lade(did)
			if holz2.karre_liste.get(1, []).size() != 1 or drops.has(did):
				fails.append("karre-lade")
			holz2.riese_neu(777, _player(1).position + holz2._fwd(_player(1)) * 2.5, 0.0, 1, 50.0)
			holz2.req_karre_riese(777)
			if int(holz2.karren[1].riese) != 777:
				fails.append("karre-riese")
			_player(1).position = st_ort("muehle", Vector3(3, 0.5, -6))
			var m92b := money
			holz2.req_karre_verkauf()
			if money <= m92b or not holz2.karre_liste.get(1, [1]).is_empty() or holz2.riesen.has(777):
				fails.append("karre-verkauf")
			holz2.req_karre(false)
		# Runde 201: Freund 987 ist abgestürzt, sein Riesenstamm muss wieder frei sein
		holz2.riese_neu(778, SPAWN + Vector3(30, 0, 30), 0.0, 1, 50.0)
		holz2.riese_tr(778, [987], SPAWN + Vector3(30, 0, 30), 0.0, 0)
		holz2._host_riesen(0.0)
		if not holz2.riesen[778].tr.is_empty():
			fails.append("holz2: Riesenstamm bleibt beim abgestürzten Träger")
		holz2.karre_sync(987, SPAWN + Vector3(30, 0, 30), 0.0, true, PackedByteArray(), 778)
		holz2.riesen[778].karre = 987
		holz2._host_karren()
		if holz2.karren.has(987) or int(holz2.riesen[778].karre) != 0:
			fails.append("holz2: Riesenstamm bleibt auf der Schubkarre des abgestürzten Freundes")
		holz2.riese_weg(778, false)
		holz2.karren[1]["name"] = "Holzfaeller"
		holz2._karren_zeigen(0.0)
		if holz2.karren[1].name != _pname(1):
			fails.append("holz2: Schubkarre zeigt den falschen Namen")
		var gemerkt201: Dictionary = Engine.get_meta("saved_inv", {})
		gemerkt201["Testfreund"] = {"stuhl": 3}
		Engine.set_meta("saved_inv", gemerkt201)
		inv[987] = {"banane": 1}   # ein Geschenk, bevor sein Name da ist
		_restore_inv(987, "Testfreund")
		if inv[987] != {"banane": 1, "stuhl": 3}:
			fails.append("Rucksack beim Wiederkommen verloren: %s" % inv[987])
		inv.erase(987)
		var ri := -1
		for k in t_pos.size():
			if t_zone[k] == 1 and t_state[k] == 0:
				ri = k
				break
		_player(1).position = tree_pos(ri) + Vector3(tree_r(ri) + 1.0, 0.5, 0)
		holz2.req_ritzen(ri, 0.0)
		if not prog.get("ritz", {}).has(str(ri)) or holz2.ritz_mult(ri) != 2.0:
			fails.append("ritzen")
		# Update 93: Fließband vom Trichter zur Mühle (Host-Logik)
		var fa: Vector3 = _flat(st_ort("muehle", Vector3(-13, 0, -4)))
		var fb: Vector3 = _flat(st_ort("muehle", Vector3(-5, 0, -4)))
		wood_store = maxi(wood_store, 50)
		var why93: String = foerder.band_pruefen(fa, fb)
		var nb0: int = foerder.baender.size()
		foerder.req_band(fa, fb)
		if foerder.baender.size() != nb0 + 1:
			fails.append("band-bauen: " + why93)
		else:
			var bid93: int = foerder.baender.keys().back()
			var tid93 := next_piece
			add_piece(tid93, foerder.trichter_t(), fa, 0.0)
			if foerder.einfuellen(tid93, [[1, 10.0], [1, 10.0], [2, 10.0]]) != 3:
				fails.append("trichter-einfuellen")
			var m93 := money
			for k93 in 120:
				foerder._host_tick(0.1)
			if money <= m93 or not foerder.baender[bid93].items.is_empty() or not foerder.trichter_q.get(tid93, [1]).is_empty():
				fails.append("band-muehle %.0f %d" % [money - m93, foerder.baender[bid93].items.size()])
			var w93 := wood_store
			foerder.req_band_weg(bid93)
			if foerder.baender.has(bid93) or wood_store <= w93:
				fails.append("band-weg")
			remove_piece(tid93)
		_player(1).position = sp88
		money = 1000
		money = zone_kosten(unlocked_zone + 1) + 10.0
		prog["lvl"] = maxi(int(prog.get("lvl", 0)), lvl_fuer_zone(unlocked_zone + 1) - 1)  # Update 115: Zone braucht Level
		prog.erase("hecke")
		for teil in HECKE_TEILE:  # Update 195: die erste Hecke in Stücken
			if unlocked_zone != 1 or hecke_teil() != teil:
				fails.append("hecke Teil %d" % teil)
			money = zone_kosten(2) - 1.0
			req_buy("zone")
			if hecke_teil() != teil:
				fails.append("hecke Teil %d ohne Geld" % teil)
			money = zone_kosten(2) + 10.0
			req_buy("zone")
		if unlocked_zone != 2 or built_zone != 2:
			fails.append("zone")
		# Update 95: Station ausbauen + Upgrade-Grenze
		stationen.migrieren()
		var lv95: int = stationen.stufe("schmiede")
		var cap95: int = stationen.cap("schaerfe")
		wood_store = maxi(wood_store, 100)
		money = 1e9
		var w95 := wood_store
		stationen.req_ausbau("schmiede")
		if lv95 == 1 and (stationen.stufe("schmiede") != 2 or wood_store != w95 - stationen.ST_HOLZ[2] or stationen.cap("schaerfe") <= cap95):
			fails.append("station-ausbau %d" % stationen.stufe("schmiede"))
		if stationen.tische.size() < 7 or stationen.hut == null:
			fails.append("modelltische %d" % stationen.tische.size())
		_give(1, "melone", 1)
		var mel0: int = my_inv.get("melone", 0)
		req_item("melone", "use")
		if not _srv_buff(1, "power") or my_inv.get("melone", 0) != mel0 - 1:
			fails.append("melone")
		weapon_level = 1
		monkeys[3].state = "wander"
		me.position = monkeys[3].pos + Vector3(5, 0.5, 0)
		await get_tree().create_timer(0.2).timeout
		for n in 3:
			last_shot[1] = 0
			req_hit_monkey(3, 0)
		if monkeys[3].state != "ko":
			fails.append("schleuder")
		me.position = st_ort("rad", Vector3(0, 0.5, -2.5))
		await get_tree().create_timer(0.2).timeout
		money = maxf(money, spin_cost() * 3.0)
		if spiel:
			spiel.gratis_weg(1, "rad")  # C7: der Gratis-Dreh des Tages ist schon weg
		var before := money
		var harm: bool = halle.harm
		halle.harm = false   # die Regeln mit Einsatz gelten für alle Fassungen, geprüft wird ohne Einsatz in harmlos_pruef.gd
		req_spin()
		halle.harm = harm
		if money >= before:
			fails.append("gluecksrad")
		wood_store = 40  # v19: Schreinerei + Auftrag
		req_moebel("stuhl")
		if wood_store != 34 or int(inv.get(1, {}).get("stuhl", 0)) < 1:
			fails.append("moebel")
		_ensure_orders()
		prog.orders[0] = {"k": 0, "i": "stuhl", "n": 1, "got": 0, "big": false}
		var mo := money
		req_deliver(0)
		if money <= mo or int(prog.get("kunden", {}).get("0", 0)) != 1 or prog.orders.size() != 4:
			fails.append("auftrag")
		wood_store = 0
		req_song("Test", juke.text_notes("C4 D4 E4", 120))  # v18: Wunschlied startet sofort
		if not juke.playing or juke.title != "Test":
			fails.append("fritz-lied")
		var uz0 := unlocked_zone  # v22: geheime Huette: ernten, drehen, rauchen
		unlocked_zone = GEHEIM_ZONE
		prog.pots = [{"s": "tabak", "t": Time.get_unix_time_from_system() - 9999.0, "w": false}, {"s": "", "t": 0.0, "w": false}]
		req_pot(0, "harvest", "")
		req_roll("zigarette", 0.95)
		req_item("zigarette", "use")
		if int(inv[1].get("tabak", 0)) != 2 or int(inv[1].get("zigarette", 0)) != 2 or not _srv_buff(1, "zig") or pots()[0].s != "":
			fails.append("geheim")
		inv[1].erase("tabak")
		inv[1].erase("zigarette")
		buffs[1].erase("zig")
		var cap0 := bag_cap(1)  # v23: Reittier kaufen gibt Satteltaschen
		money = transport_price("kapi") + 1.0
		var uz178 := unlocked_zone
		var tp178 := transport_price("kapi")
		unlocked_zone = 20
		if transport_price("kapi") < tp178 * 0.99:
			fails.append("Kapi wird in späten Zonen billiger")
		unlocked_zone = uz178
		req_buy("kapi")
		if kapi_lvl() != 1 or bag_cap(1) != cap0 + KAPI_BAG[1]:
			fails.append("kapi")
		prog.kapi = 0
		unlocked_zone = 8
		prog.buch = []  # frueher im Test gefundene Seiten (Laub, Kisten) zaehlen nicht mit
		_found_page(1)  # v26: Tagebuch + Holzkiste
		_give(1, "kiste", 1)
		var mk := money
		req_item("kiste", "use")
		if prog.get("buch", []).size() != 1 or int(inv[1].get("kiste", 0)) != 0:
			fails.append("tagebuch/kiste %d %d" % [prog.get("buch", []).size(), int(inv[1].get("kiste", 0))])
		prog.buch = []
		money = mk
		req_emote(1)  # v27: Emote + Erfolge
		if me.emote_t <= 0.0:
			fails.append("emote")
		erf_acc = 5.0
		prog.erf = []
		stats["_t"] = {"baeume": 1}
		_erf_tick(0.0)
		if not "baum1" in prog.get("erf", []):
			fails.append("erfolg")
		stats.erase("_t")
		prog.erf = []
		money = mk
		unlocked_zone = GEHEIM_ZONE
		me.position = lichtung_pos(2) + Vector3(1, 0.5, 1)  # v24: Lichtung entdecken
		req_lichtung(2)
		if not lichtung_found(2):
			fails.append("lichtung")
		prog.licht = []
		unlocked_zone = uz0
		req_skip_song()
		await get_tree().create_timer(3.5).timeout
		# Version 7: Truhe, Bauen, Werkbank, Basis-Stufe
		var l30 := []
		for k in 30:
			l30.append([2, 1.0])
		_set_carry_list(1, l30)
		me.position = st_ort("truhe", Vector3(0, 0.5, -3))
		await get_tree().create_timer(0.2).timeout
		req_store()
		if wood_store != 30:
			fails.append("truhe")
		var bp := Vector3(-43, 0, 311)  # freie Wiese im Handels-Viertel
		req_place(1, bp, 0.0)
		if pieces.size() != 1 or wood_store != 24:
			fails.append("bauen:" + can_place(1, bp))
		req_craft("keil")  # Update 103: Werkbank baut Holzsachen
		if wood_store != 19 or int(inv.get(1, {}).get("keil", 0)) < 1:
			fails.append("basteln")
		req_remove_piece(pieces.keys()[0] if not pieces.is_empty() else -1)
		if not pieces.is_empty() or wood_store != 25:
			fails.append("abreissen")
		req_place(10, bp, PI / 2.0)
		req_place(13, bp + Vector3(8, 0, 0), 0.0)
		if pieces.size() != 0:
			fails.append("stufe-sperre")
		wood_store = 400
		werkbank2.req_schritt()  # Update 103: Werkbank-Projekt, ein Bauschritt
		if werkbank2.schritte(0) != 1 or wood_store != 375 or werkbank2.aktuell() != 0:
			fails.append("werkbank-projekt %d %d" % [werkbank2.schritte(0), wood_store])
		prog.wb_proj = [4, 0, 0]
		if absf(werkbank2.dmg_mult() - 1.05) > 0.001 or werkbank2.aktuell() != 1:
			fails.append("werkbank-bonus")
		prog.erase("wb_proj")
		wood_store = 400
		# Update 104: Rohstoff-Regal: einräumen, dann nimmt nimm() erst aus dem Rucksack, dann aus dem Regal
		var harz_alt := int(inv.get(1, {}).get("harz", 0))
		_give(1, "harz", 5)
		regal.req_einraeumen()
		_give(1, "harz", 2)
		var h104 := hat(1, "harz")
		nimm(1, "harz", 4)
		if h104 != harz_alt + 7 or int(inv[1].get("harz", 0)) != 0 or regal.menge("harz") != harz_alt + 3:
			fails.append("regal %d %d %d" % [h104, int(inv[1].get("harz", 0)), regal.menge("harz")])
		prog.erase("regal")
		inv[1]["harz"] = harz_alt
		# Update 105: Holzhof: Verkaufen, Vielfalt-Bonus, Einlagern bis das Holzlager voll ist
		prog.erase("hof")
		var ws105 := wood_store
		var g1: float = holzhof.ankunft(1, 4, 100.0, "rucksack", CENTER)
		var g2: float = holzhof.ankunft(1, 2, 100.0, "karre", CENTER)
		holzhof.hof().lager = true
		wood_store = wood_cap() - 1
		var g3: float = holzhof.ankunft(1, 3, 90.0, "band", CENTER)
		if absf(g1 - 100.0) > 0.01 or absf(g2 - 105.0) > 0.01 or absf(g3 - 66.0) > 0.01 or wood_store != wood_cap() or int(prog.hof.wege.rucksack[0]) != 4:
			fails.append("holzhof %.1f %.1f %.1f %d" % [g1, g2, g3, wood_store])
		prog.erase("hof")
		wood_store = ws105
		if draussen:  # Update 122: Außenposten, Wegweiser, Regen-/Trockenzeit, Karawane
			fails.append_array(draussen.selbsttest())
			fails.append_array(await grossmomente.selbsttest())  # Update 165
		if zonen:  # Update 127: spaete Zonen (Orte frei, Stimmung, Tore)
			fails.append_array(zonen.selbsttest())
		fails.append_array(hg.selbsttest())
		fails.append_array(hs.selbsttest())
		fails.append_array(await stur.selbsttest())
		if affen and kurs:  # Update 110: Affen-Sachen (Kauf, Topf, Spritze, Köder, Treffer) und Holz-Kurs (Tagesangebot, ruhige Preise)
			fails.append_array(affen.selbsttest())
			fails.append_array(kurs.selbsttest())
		if handwerk:  # Update 113: Köhlerei, Riesenbäume, Kettensäge, Axt zurückrufen, Zunft, Zwei-Mann-Säge
			interact.selftest(fails)
			await handwerk.selftest(fails)
		fails.append_array(WIRT.selbsttest())
		fails.append_array(frage.selbsttest())
		fails.append_array(welten.selbsttest())  # Update 158: Sicherheits-Kopien, Weltnamen, Fehlerbericht, Pause
		fails.append_array(await absturz.selbsttest())
		fails.append_array(UPDATEPRUEF.selbsttest())
		fails.append_array(await ABLAGE.selbsttest(self))
		juke.fetch_library()
		if juke.lib.size() < 20 or juke.lib.any(func(e): return not FileAccess.file_exists(juke.LIB + e.f)):
			fails.append("lieder: die Bibliothek fehlt im Spiel")
		fails.append_array(_selftest_robust())
		fails.append_array(await pause.selbsttest())
		fails.append_array(komfort.haenger.selbsttest())  # Update 168
		fails.append_array(komfort.hund.selbsttest())  # Update 195
		fails.append_array(await netzwelt.selbsttest())
		if hmarkt and hmarkt._im_startweg(hmarkt.bank.global_position):
			fails.append("Bewerber-Bank steht im Weg vom Start zum Feuer")
		campleben.selbsttest(fails)  # Update 114: Stammkunden, Feierabend, Nachtleben, Abschied
		if tutor:  # Update 108: Tutorial ohne Textwand
			for f108 in await tutor.selbsttest():
				fails.append("tutorial " + str(f108))
		_selftest112(fails)  # Update 106: Laster, Ranglisten-Tafel, Pokal-Regal, Radio
		# Update 115: Äxte als Beute (würfeln, geben, ausrüsten, verbessern, umschmieden, zerlegen, Schläge-Zielwert)
		var f115: String = beute.selbsttest(1)
		print("BEUTE selbsttest [", f115, "] aexte ", beute.aexte_von(_pname(1)).size(), " lvl-zone2 ", lvl_fuer_zone(2), " xp0 ", xp_need(0))
		if f115 != "" or lvl_fuer_zone(25) != 48 or lvl_fehlt(25) <= 0:
			fails.append("beute %s" % f115)
		# Update 106: Schmiede mit den Händen (Esse, Amboss im Takt, Wasser, Schleifstein), Takt gibt 10 % zurück; Ego-Hände tragen
		var tl111 := tool_level
		var m111 := money
		tool_level = 0
		money = 1.0e9
		var p111 := tool_price()
		var mp111: Vector3 = me.position
		me.position = st_ort("schmiede", Vector3(1, 0.5, -5))
		var f111: String = schmiede2.selbsttest()
		print("SCHMIEDE2 selbsttest [", f111, "] stufe ", tool_level, " geld ", money - 1.0e9, " preis ", p111)
		if f111 != "" or tool_level != 1 or absf(money - (1.0e9 - p111 * 0.9)) > 1.0:
			fails.append("schmiede2 %s %d %.0f" % [f111, tool_level, money - 1.0e9])
		tool_level = tl111
		money = m111
		me.position = mp111
		var c111: int = carry.get(1, 0)
		carry[1] = 3
		if haende._trage_zustand() != "rucksack":
			fails.append("haende tragen")
		carry[1] = c111
		if welt6:  # Update 115: Kisten, Ritzen, Wind/Waschen, Spitzhacke, Baustellen
			welt6.selbsttest(fails)
		if industrie:  # C-Liste: Fabrik-Zustände, Band-Stau, Gestelle, Mühle; Werkbank-Rezepte
			fails.append_array(wurf.selbsttest())
			fails.append_array(industrie.selbsttest())
			fails.append_array(werkbank2.selbsttest())
			fails.append_array(SACHEN.selbsttest(self))
		if stoerer and totems and spiel:  # C7: Störenfriede, Totems, Glücksrad/Würfel/Auktion
			fails.append_array(stoerer.selbsttest())
			fails.append_array(totems.selbsttest())
			fails.append_array(spiel.selbsttest())
		if guete and haus and forst:  # Update 121: Holz-Güte, eigenes Haus, eigener Forst
			fails.append_array(guete.selbsttest())
			fails.append_array(haus.selbsttest())
			fails.append_array(forst.selbsttest())
		if funktionen:  # Update 125: Museum, Taverne & Dorf-Aufträge, Gärtnerei, Kapi-Stall, Foto-Wand
			fails.append_array(funktionen.selbsttest())
		if bauwerk:  # C-Liste: Turm (liefern, Säge, Abschnitte, Bonus), Wochen-Wettbewerb (Siegerehrung, solo), Skulpturen (schnitzen, ersetzen)
			fails.append_array(bauwerk.selbsttest())
		# Update 109: Holzfäller-Viertel (gerodet)
		viertel._roden()
		var f109: Array = viertel.pruef() + campschmuck.pruef()
		if campwege.mehr.get(viertel.NAME, Vector3.INF) == Vector3.INF:
			f109.append("ziele")
		if not f109.is_empty():
			fails.append("u109 " + str(f109))
		fails.append_array(ausbau.selbsttest())
		var bl := Rect2(100, 100, 200, 100)
		if hud2._neben_tafel(Vector2(200, 150), Vector2(80, 20), bl) != Vector2(200, 218) or hud2._neben_tafel(Vector2(500, 150), Vector2(80, 20), bl) != Vector2(500, 150):
			fails.append("hinweis auf lumis tafel")
		if namen_frei([[100.0, 40.0], [120.0, 40.0], [160.0, 40.0]]) != [0, 2] or not is_equal_approx(ui_faktor(Vector2(3840, 2160)), 2.0):
			fails.append("anzeige")
		var gl: String = guistil.selbsttest()
		if gl != "":
			fails.append(gl)
		var alt_cfg := cfg.duplicate()  # zu langsam: eine Stufe runter; schnell genug oder selbst gewählt: bleibt
		cfg.merge({"quality": 2, "auto_q": true, "fps": 60}, true)
		var stufen := []
		for schritt in [1.0 / 60.0, 0.05, 0.05]:
			cfg.auto_q = stufen.size() < 2
			aq_t = 0.0
			aq_n = 0
			for bild in int(10.5 / schritt):
				_auto_quali(schritt, true)
				if int(cfg.quality) < (stufen.back() if stufen else 2):
					break
			stufen.append(int(cfg.quality))
		# Update 196: runter, nach fünf flüssigen Minuten einmal hoch, nach dem zweiten Rückfall nie mehr
		cfg.merge({"quality": 2, "auto_q": true, "auto_q_hoch": 0, "fps": 60}, true)
		aq_gut = 0
		var verlauf := []
		for x in [[0.05, 11.0], [1.0 / 60.0, 280.0], [1.0 / 60.0, 40.0], [0.05, 12.0], [1.0 / 60.0, 900.0]]:
			aq_t = minf(aq_t, 0.0)
			aq_n = 0
			for bild in int(x[1] / x[0]):
				_auto_quali(x[0], true)
			verlauf.append(int(cfg.quality))
		if verlauf != [1, 1, 2, 1, 1]:
			fails.append("auto-grafik hoch " + str(verlauf))
		cfg.merge(alt_cfg, true)
		aq_gut = 0
		aq_t = -30.0
		_apply_settings()
		_save_settings()
		if stufen != [2, 1, 1]:
			fails.append("auto-grafik " + str(stufen))
		if mobile:
			fails.append_array(tempo.selbsttest())
			fails.append_array(BODENBILD.pruef(self, GROUND_SHADER))
			fails.append_array(schrift.selbsttest())
			fails.append_array(await HANDYFORMEN.selbsttest(self))
		for zeile in load("res://fingertext.gd").reste():  # Update 151: am Handy nennt kein Text eine Taste
			fails.append("fingertext " + zeile)
		var sp: String = SPRACHE.new().selbsttest()
		if sp != "":
			fails.append("sprache " + sp)
		var englisch: Translation = SPRACHE.new()
		if not SPRACHE.nur_finger:  # Namen, die in Sätze eingesetzt werden, brauchen einen eigenen Eintrag
			var namen: Array = ZONES.slice(1).map(func(e): return e.wood) + funktionen.campmusik.TITEL
			for liste in [ZONES.slice(1), PIECES, BOSSES, ITEMS.values(), BUILDINGS.values()]:
				namen += liste.map(func(e): return e.name)
			for e in funktionen.musikanten.LEUTE.values():
				namen += [e[4], e[5]]
			for n in namen:
				if not englisch.voll.has(n):
					fails.append("Name ohne Englisch: " + n)
		for i in PIECES.size():  # der Blumenkübel war bezahlt und unsichtbar
			var teil := Node3D.new()
			add_child(teil)
			_build_piece(i, teil, true)
			if teil.find_children("*", "MeshInstance3D", true, false).filter(func(e): return e.mesh != null).is_empty():
				fails.append("Bauteil unsichtbar: " + str(PIECES[i].name))
			if _teil_bild(i) == null:
				fails.append("Bauteil ohne Bild: " + str(PIECES[i].name))
			teil.free()
		if hmarkt._an_der_band(hmarkt.bank_pos()):
			fails.append("Bewerber-Bank steht an der Band")
		var f132: Array = await lplan.selbsttest()  # Update 132: Lagerplan, Affen um Wände
		if not f132.is_empty():
			fails.append("lagerplan " + str(f132))
		fails.append_array(hallen.selbsttest())
		var f153: Array = await netze.selbsttest()
		if not f153.is_empty():
			fails.append("netze " + str(f153))
		fails.append_array(kreise.selbsttest())
		fails.append_array(raten.selbsttest())
		fails.append_array(tipps.selbsttest())
		fails.append_array(meld.selbsttest())
		fails.append_array(rueckgabe.selbsttest())
		fails.append_array(hud2.quests.selbsttest())
		fails.append_array(baustellen.selbsttest())
		fails.append_array(komfort.ruckel.selbsttest())
		fails.append_array(komfort.handytest.selbsttest())
		fails.append_array(einladen.selbsttest())
		fails.append_array(UEBER.selbsttest())
		fails.append_array(HARMLOS_PRUEF.pruefen(self))
		fails.append_array(_klang_test())
		fails.append_array(SPRACHE.streamer_test())
		fails.append_array(load("res://startmenu.gd").neu_test())
		fails.append_array(load("res://startmenu.gd").gemuet_test(cfg))
		fails.append_array(PLATTFORM.selbsttest(self))
		fails.append_array(_tasten_test())
		fails.append_array(trupp.selbsttest())
		fails.append_array(sammler.selbsttest())
		if mobile:
			fails.append_array(await touch.selbsttest())
		fails.append_array(await faehig.selbsttest())  # Update 149: Fähigkeiten mit Stufen, neue Upgrades
		if ui_root and local_player:  # Update 105: jedes Upgrade-Fenster baut sich ohne Fehler auf
			fails.append_array(upgf.selbsttest())
			fen_takt.selbsttest(fails)
			for ort in upgf.ORTE:
				open_overlay(ort)
				if upgf.art != ort or upgf.inhalt == null or upgf.inhalt.get_child_count() < 2:
					fails.append("upgf " + ort)
				open_overlay("")
			for g in UPG_CATS.size():
				upgf.tab = g
				upgf.art = "upgbaum"
				upgf.fuellen()
			upgf.schliessen()
		if ui_root and local_player and guistil and minikarte:  # Update 107: alte Fenster im Holz-Stil, Fabrik-Fenster, Minikarte
			for k107 in ["truhe", "portal", "huette", "schreinerei", "tagebuch", "team", "einstellungen", "inventar", "hafen"]:
				open_overlay(k107)
				if not overlay.has_meta("guistil") or overlay_body.get_child_count() == 0 or guistil.kopf_med == null:
					fails.append("guistil " + k107)
				open_overlay("")
			var fo107 := fab_open
			fab_open = true
			fab_view = _fab_data()
			open_overlay("fabrik")
			var kacheln107 := overlay_body.find_children("*", "PanelContainer", true, false).size()
			if kacheln107 < 8:
				fails.append("guistil fabrik %d" % kacheln107)
			open_overlay("")
			fab_open = fo107
			fab_view = _fab_data()
			var gm107: int = minikarte.gemalt
			for f107 in 20:
				await get_tree().process_frame
			if mobile:  # am Handy gibt es keine Minikarte
				if minikarte.karte != null:
					fails.append("minikarte am Handy")
			elif minikarte.karte == null or not minikarte.karte.visible or minikarte.gemalt <= gm107:
				fails.append("minikarte %s %d" % [str(minikarte.an()), minikarte.gemalt])
			open_overlay("schreinerei")
			await get_tree().process_frame
			if minikarte.karte and minikarte.karte.visible:
				fails.append("minikarte im fenster")
			open_overlay("")
			print("U107 fenster+fabrik+minikarte geprueft, gemalt=%d" % minikarte.gemalt)
		money = 30000
		req_buy("basis")
		if base_level != 2:
			fails.append("basis")
		req_place(10, bp, PI / 2.0)
		# Version 8: Fabrik, Markt, Luftschiff
		money = 1e6
		fab_apply("fabrik")
		for k in ["masch0", "masch4", "fhelf0", "fhelf4", "masch1", "masch2", "masch3"]:
			req_buy(k)
		if fab_lvl != [1, 1, 1, 1, 1] or not fab_helper[0]:
			fails.append("fabrik-kaufen %s" % str(fab_lvl))
		fab.in = [12, 120.0]
		var mb := money
		for k in 40:
			_fab_tick(0.25)
		if fab.in[0] >= 12 or fab_count.get("Bretter", 0) < 2 or money <= mb:
			fails.append("fabrik-saege")
		print("fabrik: ", fab, " geld +", money - mb, " ", fab_count)
		me.position = FAB_POS + Vector3(-11, 0.5, 2)
		await get_tree().create_timer(0.2).timeout
		_set_carry_list(1, [[2, 5.0], [2, 5.0], [1, 3.0]])
		var fin: int = fab.in[0]
		req_fab_deposit()
		if fab.in[0] != fin + 3 or carry.get(1, 0) != 0:
			fails.append("trichter")
		market_acc = 50.0
		_market_tick(0.0)
		if market_hist[2].size() < 2:
			fails.append("markt")
		ship_acc = 0.0
		_ship_tick(0.01)
		if ship.is_empty():
			fails.append("schiff")
		else:
			me.position = st_ort("hafen", Vector3(0, 0.5, -4))
			await get_tree().create_timer(0.2).timeout
			_set_carry_list(1, [[int(ship.zone), 10.0], [int(ship.zone), 10.0], [9, 1.0]])
			var sm := money
			req_ship_deliver()
			if int(ship.got) != 2 or money <= sm or carry.get(1, 0) != 1:
				fails.append("schiff-liefern")
		prog.streak = 3
		fab.brett = [7, 21.5]
		var gefunden: Array = [prog.get("licht", []), prog.get("puzzle", []), prog.get("kapitel", {})]
		prog.licht = [2, 5, 2]
		prog.puzzle = [3]
		prog.kapitel = {_pname(1): [0, 1]}
		prog.nacht = {"arten": [4, 4], "pilze": 0, "gepflueckt": []}
		save_game()
		var saved_money := money
		fab.brett = [0, 0.0]
		money = 0
		t_state[idx] = 0
		load_game()
		if absf(money - saved_money) > 0.5 or tool_level != 1 or t_state[idx] != 1:
			fails.append("speichern")
		if pieces.size() != 1 or base_level != 2:
			fails.append("speichern-basis")
		if fab_lvl[0] != 1 or not fab_open:
			fails.append("speichern-fabrik")
		if int(prog.streak) != 3 or fab.brett != [7, 21.5]:
			fails.append("speichern: Serie %s, Bretter %s" % [prog.streak, fab.brett])
		if not lichtung_found(5) or prog.licht.size() != 2 or not 3 in prog.puzzle or not 1 in prog.kapitel[_pname(1)] or prog.nacht.arten.size() != 1 or not 4 in prog.nacht.arten:
			fails.append("speichern: Gefundenes gilt wieder als neu")
		prog.licht = gefunden[0]
		prog.puzzle = gefunden[1]
		prog.kapitel = gefunden[2]
		prog.erase("nacht")
		fab.brett = [0, 0.0]
		await get_tree().create_timer(25.0).timeout  # Client-Test laufen lassen
		# Version 9: Prestige
		var wood_before := wood_store
		season_earned = 5e6
		unlocked_zone = PRESTIGE_ZONE
		won = false  # Update 102: ohne Mega-Baum keine neue Saison
		var saison_vor := season
		req_prestige()
		if season != saison_vor:
			fails.append("prestige-ohne-megabaum")
		meinbaum.gekauft("Testbaum", "schaerfe")
		meinbaum.gekauft("Testbaum", "schaerfe")
		meinbaum.gekauft("Testbaum", "taschen")
		var sm: Array = meinbaum.summe("Testbaum")
		if sm[0] != 2 or sm[1] != 1:
			fails.append("meinbaum %s" % str(sm))
		var opa_k := {"id": 9001, "m": beute.OPA_M, "s": 4, "z": MAX_ZONE, "st": 5, "w": 1.0, "t": {}, "k": 1e9}
		beute.aexte_von(_pname(1)).append(opa_k)
		won = true
		overlay_kind = "ende"
		prog.auf = [{"k": "holz", "z": MAX_ZONE, "n": 4, "have": 0}]
		waechter.exp_ende = zeit() + 500.0  # einer ist noch im Nebeltal
		req_prestige()
		if waechter.exp_ende > 0.0:
			fails.append("neue runde: das leere Nebeltal läuft weiter")
		if prog.auf.size() != 3 or prog.auf.any(func(a): return int(a.get("z", 0)) > 1) or beute._axt_geld(MAX_ZONE) > 100.0 or prog.has("waechter"):
			fails.append("neue runde: %s, Axt %s" % [prog.auf, beute._axt_geld(MAX_ZONE)])
		if season >= 2 and beute.axt_dmg(opa_k) > zone_hp(2):  # die Axt aus Zone 25 fällte in Runde 2 alles beim ersten Schlag
			fails.append("neue runde: Opas Axt %.0f" % beute.axt_dmg(opa_k))
		beute.aexte_von(_pname(1)).erase(opa_k)
		if overlay_kind == "ende":
			fails.append("prestige: Ende-Fenster bleibt offen")
		var standing := 0
		for st in t_state:
			standing += 1 if st != 1 else 0  # 2 = Lichtung (Vulkan, Koenig, Halle...) zaehlt als nicht gefaellt
		if blades != 35 or unlocked_zone != 1 or tool_level != 0 or pieces.size() != 1 or wood_store != wood_before or standing != t_pos.size() or fab_lvl[0] != 0:
			fails.append("prestige b=%d z=%d" % [blades, unlocked_zone])
		var pb115 := perm_bonus()
		req_talent("axt")
		if tal("axt") != 1 or talent_points() != 34 or absf(perm_bonus() / pb115 - 1.1) > 0.001:
			fails.append("talent")
		tbaum.auffrischen()
		if tbaum.knoten.size() != 9 or str(tbaum.knoten.axt.frucht.get_meta("art", "")) != "frucht" or str(tbaum.knoten.krit.frucht.get_meta("art", "")) != "knospe":
			fails.append("talent-baum")
		# Update 101: Juwelen umstecken + Upgrade-Kette (Zone -> Station-Stern -> Upgrade)
		var ord_alt = cfg.rune_ord
		cfg.rune_ord = []
		var r0 := rune_reihe()
		juwelen.tauschen(0, 3)
		var r1 := rune_reihe()
		cfg.rune_ord = ["blitz", "blitz", "wind", "gier"]
		if r0 != RUNES.keys() or r1[0] != r0[3] or r1[3] != r0[0] or rune_reihe() != RUNES.keys():
			fails.append("juwelen %s" % str(r1))
		cfg.rune_ord = ord_alt
		_save_settings()
		if stationen:
			var k101 := ""
			for k in UPGRADES:
				if int(UPGRADES[k][7]) >= 3 and stationen.station_von(k) != "":
					k101 = k
					break
			if k101 == "":
				k101 = "goldnase"
			var st101: String = stationen.station_von(k101)
			var lv_alt: int = stationen.stufe(st101)
			prog.st_lvl[st101] = 1
			var gesperrt: bool = stationen.cap(k101) == 0 and upg_lock(k101).begins_with("Ab ")
			prog.st_lvl[st101] = stationen.noetig(k101)
			if k101 == "" or not gesperrt or stationen.cap(k101) <= 0 or stationen.noetig(k101) < 2:
				fails.append("kette %s" % k101)
			prog.st_lvl[st101] = lv_alt
		# Version 10: Sammelbuch, Combo
		var bsize: int = prog.book.size()
		book_add("affe")
		book_add("affe")
		if prog.book.size() != bsize + 1 and not (bsize > 0 and prog.book.has("affe")):
			fails.append("sammelbuch")
		var t0 := Time.get_ticks_msec()
		combo.erase(1)
		var c1 := _combo_hit(1, t0)
		var c2 := _combo_hit(1, t0 + 500)
		if absf(c1 - 1.005) > 0.001 or absf(c2 - 1.01) > 0.001 or absf(_combo_hit(1, t0 + 9000) - 1.005) > 0.001:
			fails.append("combo")
		# Version 11: Welt-Ereignis + Domino
		var m_ev := glueck()
		set_event("rausch", 60.0)
		if absf(glueck() - minf(m_ev + 1.0, GLUECK_MAX)) > 0.001:
			fails.append("ereignis")
		double_until = 9.0  # Update 178: alles auf einmal bleibt unter der Grenze
		if not is_equal_approx(glueck(), minf(m_ev + 2.0, GLUECK_MAX)) or money_mult() > bleib_mult() * GLUECK_MAX + 0.001 or market_f(1) > MARKT_MAX:
			fails.append("glueck %.2f" % glueck())
		double_until = 0.0
		set_event("", 0.0)
		var di := -1
		var dj := -1
		var dom_alt := u("domino")
		prog["upg"] = prog.get("upg", {})
		prog.upg["domino"] = 8
		var lim: float = tool_dmg() / pow(beute.langsam(_my_id()), opa_domino) * (1.5 + 0.75 * 8) * zaeh(unlocked_zone)
		for j in range(1, t_pos.size()):
			if t_state[j] == 0 and t_zone[j] == 1:
				var tp := tree_pos(j)
				for kk in chunk_trees.get(Vector2i(floori(tp.x / CHUNK), floori(tp.z / CHUNK)), PackedInt32Array()):
					var d := tree_pos(kk).distance_to(tp)
					if kk != j and t_state[kk] == 0 and t_zone[kk] == 1 and d > tree_r(j) + 1.0 and d < tree_h(j) - 1.0:
						di = j
						dj = kk
						break
			if di >= 0:
				break
		if di < 0:
			fails.append("domino-suche")
		else:
			t_hp[dj] = minf(t_hp[dj], lim * 0.9)
			t_state[di] = 1
			var ddir := _flat(tree_pos(dj) - tree_pos(di)).normalized()
			fell_tree.rpc(di, ddir)
			_after_fall(di, ddir, 1)
			await get_tree().create_timer(2.5).timeout
			if t_state[dj] == 0:
				fails.append("domino")
		prog.upg["domino"] = dom_alt
		for fp: Vector3 in [_truck_spots(1)[0], draussen.posten.spot(1).pos, funktionen.zonenleute.ort(1).p]:  # Runde 201: Goldbaum im Laster
			if _besonderer_frei(fp, 4.0, 1):
				fails.append("besonderer Baum darf in %s stehen" % fp)
		var fplatz := range(40).map(func(_i): return _besonderer_platz(1, 4.0))
		if fplatz.filter(func(p): return _besonderer_frei(p, 4.0, zone_at(p))).size() < 39:
			fails.append("besonderer Baum findet keinen freien Platz")
		vorrat = Vector3.INF
		for i in 60:
			_vorrat_tick(0.6)
		var vp := vorrat
		if vp == Vector3.INF or _vorrat_nehmen(1, 6.0) != vp or vorrat != Vector3.INF or _vorrat_nehmen(1, 6.0) == vp:
			fails.append("besonderer Baum: Platz auf Vorrat")
		var jid := _spawn_random_special("juwel", me.global_position + Vector3(6, -0.5, 0))
		var jp0: Vector3 = specials[jid].pos
		await get_tree().create_timer(1.5).timeout
		if not specials.has(jid) or _flat(specials[jid].pos).distance_to(_flat(me.global_position)) <= _flat(jp0).distance_to(_flat(me.global_position)) + 1.0:
			fails.append("juwel")
		prog.papagei = 1
		_set_carry_list(1, [])
		_server_spawn_drop(me.global_position + Vector3(8, 0, 0), "holz", 10.0, 1)
		parrot_acc = 0.0
		_parrot_tick(0.1)
		if int(carry.get(1, 0)) < 1:
			fails.append("papagei")
		prog.papagei = 0
		# Version 13: Upgrades, Level, Meilensteine
		money = 1e6
		var d0 := tool_dmg()
		req_upg("schaerfe")
		if u("schaerfe") != 1 or not (tool_dmg() > d0 and tool_dmg() <= d0 * 1.08 + 0.001):
			fails.append("upgrade")
		req_upg("kritkraft")  # braucht Schneide Stufe 2
		if u("kritkraft") != 0:
			fails.append("upgrade-sperre")
		var lv0 := int(prog.get("lvl", 0))
		_add_xp(xp_need(lv0) + 0.5)
		if int(prog.lvl) != lv0 + 1:
			fails.append("level")
		prog.earned = 0.0  # die Tests davor haben oft schon alle Meilensteine geholt
		prog.ms = 0
		_milestone_check(float(MILESTONES[0]))
		if int(prog.ms) != 1:
			fails.append("meilenstein")
		prog.upg = {}
		me.position = st_ort("teich", Vector3(0, 0.5, -6))
		await get_tree().create_timer(0.3).timeout
		var inv_before := 0
		for f in FISH_TABLE:
			inv_before += int(inv.get(1, {}).get(f[0], 0))
		fish_last.erase(1)
		req_fish()
		var inv_after := 0
		for f in FISH_TABLE:
			inv_after += int(inv.get(1, {}).get(f[0], 0))
		if inv_after != inv_before + 1 and int(inv.get(1, {}).get("ente", 0)) == 0:  # Gummi-Ente steht nicht in FISH_TABLE
			fails.append("angeln %d %d" % [inv_before, inv_after])
		fails.append_array(_auftraege_selbsttest())
		_ensure_auftraege()  # Update 42: Lieferung abgeben gibt Stempel und verbraucht die Sachen
		prog.auf[0] = {"k": "item", "i": "harz", "n": 2, "have": 0}
		prog.stempel = 0
		inv[1]["harz"] = 2
		me.position = AUF_POS + Vector3(0, 0.5, 2.0)
		await get_tree().create_timer(0.3).timeout
		req_auftrag(0)  # Harz nicht nachzaehlen: Magnet und Jahreszeiten-Pfad koennen gleichzeitig Harz geben
		if int(prog.stempel) != 1 or prog.auf.size() != 3:
			fails.append("auftrag %d %d" % [int(prog.stempel), int(inv[1].get("harz", 0))])
		prog.inseln = true  # Update 43: Insel-Baum hacken
		var ix43 := trees_base
		if ix43 >= t_pos.size() or t_zone[ix43] <= MAX_ZONE:
			fails.append("inselbaeume %d %d" % [trees_base, t_pos.size()])
		else:
			t_state[ix43] = 0
			t_hp[ix43] = tree_max_hp(ix43)
			var ihp0 := t_hp[ix43]
			me.position = tree_pos(ix43) + Vector3(tree_r(ix43) + 1.0, 0.5, 0)
			await get_tree().create_timer(1.2).timeout
			req_chop(ix43, false)
			if t_hp[ix43] >= ihp0 or tree_value(ix43) <= 0.0 or _tz_locked(ix43):
				fails.append("inselhacken %s %s" % [fmt(ihp0), fmt(t_hp[ix43])])
		unlocked_zone = maxi(unlocked_zone, int(ETAGEN[0].zone))  # Update 44: Erzader abbauen gibt Erz
		var drops_before := drops.size()
		me.position = ore_pos[0] + Vector3(2.0, 0.5, 0)
		ore_hp[0] = 1.0
		await get_tree().create_timer(1.2).timeout
		req_mine(0, false)
		var drops_after := drops.size()  # sofort zaehlen: der Magnet sammelt die Erze sonst schon ein
		if ore_state[0] != 1 or drops_after < drops_before + 2:
			fails.append("mine %d %d %d" % [ore_state[0], drops_before, drops_after])
		prog.zw = {}
		inv[1]["kupfer"] = 8
		me.position = amboss_pos() + Vector3(0, 0.5, 2.0)
		await get_tree().create_timer(0.3).timeout
		req_zwerge("wetz")
		if zw_lvl("wetz") != 1 or int(inv[1].get("kupfer", 0)) != 0:
			fails.append("zwerge %d" % zw_lvl("wetz"))
		prog.zw = {}
		# Update 48: Band stoppen haelt Wunschlieder an, Weiterspielen startet sie
		req_band_pause()
		req_song("T", juke.text_notes(juke.SONGS[0].n, juke.SONGS[0].bpm))
		var paused_ok: bool = band_pause() and not (juke.playing and not juke.auto) and song_queue.size() == 1
		req_band_pause()
		if not paused_ok or band_pause() or not juke.playing:
			fails.append("bandpause %s %s %d" % [paused_ok, band_pause(), song_queue.size()])
		stop_song()
		song_queue.clear()
		# Band (Update 149): Rollen, Bass, kaputte Dateien, Akkorde. Trommel-Töne gleichstufig (ganze Halbtöne), Bühne ohne Überlappung
		fails.append_array(bandspiel.selbsttest())
		var st_bad := 0
		for r in 12:
			var hb: float = 12.0 * log(bandspiel.oktave(juke.hz(48 + r) / 150.0) * 150.0 / 130.8128) / log(2.0) - r
			if absf(hb - roundf(hb / 12.0) * 12.0) > 0.01:
				st_bad += 100
		var bue_pl: Dictionary = dorf.plaetze() if dorf else {}
		for k1 in bue_pl:
			for k2 in bue_pl:
				if k1 < k2 and _flat(bue_pl[k1]).distance_to(_flat(bue_pl[k2])) < float(dorf.FUSS[k1][1]) + float(dorf.FUSS[k2][1]):
					st_bad += 1000
		if st_bad > 0:
			fails.append("band-stimmung %d" % st_bad)
		# Update 54: Arbeitsposten setzen, Abgabepunkt gefunden, Baum am Posten (Helfer-Plan: kein Lohn mehr)
		_hw_ensure(1)
		var ppos := _polar(1, 1.0, 0.6)
		req_hw_post(0, ppos)
		if _hw_post(prog.hw[0]) == Vector3.INF or hw_job(prog.hw[0]) != "faeller" or _hw_delivery(ppos) == Vector3.INF or _worker_find_tree_r(ppos, POST_R) < 0 or HW_TRAITS.get(str(prog.hw[0].get("tr", "")), {}).is_empty():
			fails.append("posten %s %s" % [prog.hw[0].get("post"), prog.hw[0].get("tr")])
		prog.hw[0].task = "faellen"
		prog.hw[0].mood = 100.0
		var hg54 := helfer_geld
		for w54 in 240:  # ein Träumer braucht länger als ein flinker Helfer
			await get_tree().create_timer(1.0).timeout
			if float(prog.get("post_earned", 0.0)) > 0.0 and helfer_geld > hg54:
				break
		if float(prog.get("post_earned", 0.0)) <= 0.0 or helfer_geld <= hg54:
			fails.append("posten-geld %s %s %s Spieler %s" % [str(workers[0].get("state")) if workers.size() > 0 else "-", workers[0].get("pos") if workers.size() > 0 else "-", prog.hw[0], local_player.global_position])
		req_hw_post(0, Vector3.INF)
		# Update 96 + Helfer-Plan: auf die Schulter nehmen; im Wald absetzen = Fäller, am Sägebock = Säger, am Feuer = Pause
		if workers.size() > 0:
			var sp96: Vector3 = _player(1).position
			var f96 := []
			for ziel in [["faeller", ppos], ["saeger", sitze.mitte("saeger")], ["pause", _flat(FIRE_POS) + Vector3(2.0, 0, 0)]]:
				_player(1).position = workers[0].pos + Vector3(0.8, 0.5, 0)
				hmarkt.req_heben(0)
				if not hmarkt.traeger.has(0) or int(workers[0].state) != 8:
					f96.append("heben")
				_player(1).position = (ziel[1] as Vector3) + Vector3(0, 0.5, 0)
				hmarkt.trage_tick()
				hmarkt.req_absetzen()
				if hmarkt.traeger.has(0) or hw_job(prog.hw[0]) != ziel[0]:
					f96.append("%s → %s" % [ziel[0], hw_job(prog.hw[0])])
			_player(1).position = sp96
			hmarkt.traeger.clear()
			prog.hw[0].task = "faellen"
			if not f96.is_empty():
				fails.append("helfer-absetzen %s" % str(f96))
		else:
			fails.append("helfer-keiner")
		# Update 106 + Helfer-Plan: Migrationen, eine Stufe (Level 1-10), nachts schlafen alle, Werkplatz, Gesichter, Sitze
		var h6 := []
		if UPGRADES.has("fleiss") or UPGRADES.has("offline") or not UPGRADES.has("laune"):
			h6.append("daten")
		var m106 := money
		prog.h2_v = 0
		prog.upg["fleiss"] = 2
		prog.upg["offline"] = 1
		helfer2.migrieren()
		if prog.upg.has("fleiss") or prog.upg.has("offline") or absf(money - m106 - (1000.0 + 1700.0 + 10000.0)) > 0.01 or int(prog.h2_v) != 1:
			h6.append("migration %s" % fmt(money - m106))
		helfer2.migrieren()
		if absf(money - m106 - 12700.0) > 0.01:
			h6.append("migration-doppelt")
		var hw106: Array = prog.hw.duplicate(true)
		var bew106: Array = prog.get("bew", []).duplicate(true)
		prog.hw = [{"n": "Alt", "xp": 0.0, "mood": 100.0, "task": "sammeln", "tr": "flink", "k": 7, "rang": 2, "nacht": true, "tr_end": 5.0}]
		prog.crew_v = 1
		prog.crew_n = 5
		prog.streik = true
		money = 0.0
		hmarkt.fix()
		var ah: Dictionary = prog.hw[0]
		if hw_lvl(ah) < 4 or ah.has("rang") or ah.has("nacht") or ah.has("tr_end") or int(ah.k) >= hmarkt.ARTEN or hw_job(ah) != "traeger" or prog.has("streik") or prog.has("crew_n") or absf(money - 26500.0) > 0.01 or int(prog.crew_v) != 2:
			h6.append("migration-v2 %s %s" % [str(ah), fmt(money)])
		money = m106
		if hw_lvl({"xp": 0.0}) != 1 or hw_lvl({"xp": hmarkt.GOLD_XP}) != 3 or hw_lvl({"xp": 1e9}) != HW_LVL_MAX or hw_speed({"xp": hw_xp_fuer(10), "mood": 100.0}) <= hw_speed({"xp": 0.0, "mood": 100.0}):
			h6.append("level")
		prog.hw = [{"n": "N", "xp": 0.0, "mood": 100.0, "task": "faellen", "tr": "flink", "k": 0, "beruf": "saeger"}]
		var dt106 := day_time
		day_time = 0.9
		if not _hw_wants_rest(prog.hw[0]):
			h6.append("nacht-ruhe")
		day_time = dt106
		if helfer2.laune({"mood": 10.0}) != "grummel" or helfer2.laune({"mood": 90.0}) != "froh":
			h6.append("laune")
		for k in 7:
			for l in helfer2.LAUNEN:
				if not _glb_cache["res://models/helfer.glb"].has("Gesicht%d_%s" % [k, l]):
					h6.append("gesicht%d_%s" % [k, l])
		if helfer2.node == null:
			h6.append("werkplatz")
		else:  # ein Säger sägt, trägt und stapelt einmal
			var w6 := {"pos": helfer2._wp(Vector3(0.25, 0, 3.0)), "yaw": 0.0, "state": 0, "t": 0.0}
			var hh6: Dictionary = prog.hw[0]
			var war := []
			day_time = 0.5  # am Tag (nachts schlafen alle)
			for _i in 400:
				helfer2.tick(0, w6, hh6, 0.1)
				if war.is_empty() or war[-1] != int(w6.state):
					war.append(int(w6.state))
				if int(w6.state) == 0 and war.size() > 1:
					break
			day_time = dt106
			if war != [10, 11, 12, 13, 0] or float(hh6.xp) != 1.0:
				h6.append("werk %s" % str(war))
		# Sitze: Säger-Sitze voll -> nicht frei; jeder Ort hat seine Pflöcke, keiner steckt in etwas
		prog.hw.append({"n": "M", "xp": 0.0, "mood": 100.0, "task": "faellen", "tr": "flink", "k": 0, "beruf": "saeger"})
		if sitze.frei("saeger", -1) or not sitze.frei("saeger", 0) or sitze.ort_bei(sitze.mitte("saeger")) != "saeger" or sitze.ort_bei(_flat(SPAWN) + Vector3(0, 0, 40)) != "":
			h6.append("sitze-regel")
		for z in sitze.pruef():
			h6.append(z)
		prog.hw = hw106
		prog.bew = bew106
		if not h6.is_empty():
			fails.append("helfer106 %s" % str(h6))
		fails.append_array(hotbar.selbsttest())
		fails.append_array(rauchen.selbsttest())
		fails.append_array(schleichen.selbsttest())
		fails.append_array(kreativ.selbsttest())
		fails.append_array(probe.selbsttest())  # Update 167
		var htafel: Array = await holztafel.selbsttest()
		if not htafel.is_empty():
			fails.append("holztafel %s" % str(htafel))
		var h120: Array = berufe.selbsttest()  # Update 120: Berufe, Baumschule, Meiler, Träger, Späher, Erkundung, Logbuch
		if not h120.is_empty():
			fails.append("berufe120 %s" % str(h120))
		# Update 55: Gluecks-Halle (Platz frei, Gewinne, Hoch oder Tief, Automat) und Begegnungen
		var hf := []
		if not _clear_ids(halle.POS, 9.0).is_empty() or zone_at(halle.POS) != 1:
			hf.append("platz %d z%d" % [_clear_ids(halle.POS, 9.0).size(), zone_at(halle.POS)])
		if halle.slot_eval([1, 1, 1], 100.0)[0] != 800.0 or not halle.slot_eval([5, 5, 5], 100.0)[2] or halle.slot_eval([0, 2, 0], 100.0)[0] != 60.0 or halle.slot_eval([0, 1, 2], 100.0)[0] != 0.0:
			hf.append("eval")
		var ht: Array = halle.target(halle.wpos(Vector3(halle.SLOT_X[1], 0, halle.SLOT_Z - 1.1)))
		if ht != ["halle", 0, 1]:
			hf.append("target %s" % str(ht))
		money = 100000.0
		me.position = halle.wpos(halle.HL_POS - Vector3(0, 0, 1.2)) + Vector3(0, 0.5, 0)
		await get_tree().create_timer(0.3).timeout
		var hm0 := money
		halle.harm = false
		var hb: float = halle.bet(0)
		halle.req_hl_start(0)
		halle.harm = harm
		if not halle.hl.has(1) or absf(hm0 - money - hb) > 0.01:
			hf.append("hl-start %s d=%.1f hl=%s pos=%s" % [fmt(hm0 - money), _flat(me.global_position).distance_to(_flat(halle.wpos(halle.HL_POS - Vector3(0, 0, 1.2)))), str(halle.hl.keys()), str(me.global_position)])
		else:
			halle.req_hl_guess(int(halle.hl[1].card) <= 8)
			halle.hl_cash_for(1)
			if halle.hl.has(1):
				hf.append("hl-ende")
		var mb2 := money
		me.position = halle.wpos(Vector3(halle.SLOT_X[0], 0, halle.SLOT_Z - 1.1)) + Vector3(0, 0.5, 0)
		await get_tree().create_timer(0.3).timeout
		var jb: float = halle.jackpot()
		halle.req_slot(0, -101 if harm else 0)
		if (not harm and (money >= mb2 or halle.jackpot() <= jb)) or not halle.busy.get(0, false):
			hf.append("slot %s %s" % [fmt(money), fmt(halle.jackpot())])
		await get_tree().create_timer(2.0).timeout
		if halle.busy.get(0, false) or (harm and money <= mb2):
			hf.append("slot-busy %s" % fmt(money))
		mb2 = money
		begegnung.req_begegnung("highfive", "Test")
		if money <= mb2:
			hf.append("highfive")
		hf.append_array(halle.selbsttest())
		hf.append_array(HARMLOS_PRUEF.spiele(self))
		if not hf.is_empty():
			fails.append("halle %s" % str(hf))
		# Update 59: Werkstatt (stapeln, Deko-Shop, Haengematte, Zelt, Puzzle-Truhe)
		var wf := []
		var wkp := Vector3(33.5, 0, 308.5)
		wood_store = 500
		money = 1e6
		for tr2 in 40:
			if can_place(WERK_T + 2, wkp) == "":
				break
			wkp = CENTER + Vector3(randf_range(-60, 60), 0, randf_range(-60, 60))
		var np0 := pieces.size()
		req_place(WERK_T + 2, wkp, 0.0)  # Plattform
		req_place(WERK_T + 5, wkp + Vector3(0, 3.0, 0), 0.0)  # Zelt oben auf der Plattform
		var zid := -1
		for id in pieces:
			if int(pieces[id].type) == WERK_T + 5:
				zid = id
		if pieces.size() != np0 + 2 or zid < 0 or absf(float(pieces[zid].pos.y) - 3.0) > 0.01:
			wf.append("stapeln %s %s" % [can_place(WERK_T + 5, wkp), str(_pieces_data().back())])
		var mb3 := money
		req_place(WERK_T + 10, wkp + Vector3(0, 3.0, 1.5), 0.0)  # Gartenzwerg aus dem Deko-Shop, auch oben
		if absf(money - (mb3 - preis_heute(4000.0))) > 0.01:
			wf.append("deko %s" % fmt(money))
		werkstatt.req_rest("ausgeruht")
		if werkstatt.rest_mult(1) != 1.10:
			wf.append("haengematte")
		if zid >= 0:
			werkstatt.req_zelt(zid)
			if prog.get("zelte", {}).get(str(zid), "") != _pname(1):
				wf.append("zelt %s" % str(prog.get("zelte")))
		if werkstatt._solved(werkstatt._puz_start(3)):
			wf.append("puzzle-start")
		var mb4 := money
		werkstatt.req_puzzle(3, [2, 2, 2])
		if not 3 in prog.get("puzzle", []) or money <= mb4:
			wf.append("puzzle")
		if not wf.is_empty():
			fails.append("werkstatt %s" % str(wf))
		# Update 60: Axt-Sammlung
		var af := []
		_give(1, "harz", 6)
		var na: int = aexte.owned().size()
		aexte.req_schmied(0, 0.9)
		if aexte.quality(0) != 1.4 or aexte.owned().size() < na:
			af.append("schmied %s" % str(aexte.owned()))
		aexte.req_equip(0)
		if aexte.eq_of(_pname(1)) != 0 or (beute.modell(_pname(1)) < 0 and aexte.dmg_mult(1) < 1.07):  # Update 115: mit Beute-Axt zählt nur die Wand
			af.append("equip %.3f" % aexte.dmg_mult(1))
		aexte.on_special("ent", 1)
		if not aexte.has(aexte._find("ent")):
			af.append("ent")
		aexte.req_schmied(4, 1.0)  # ohne Obsidian: darf nicht klappen
		if aexte.has(4):
			af.append("ohne-material")
		if not af.is_empty():
			fails.append("aexte %s" % str(af))
		for wt in [preload("res://sternwarte.gd").selbsttest(), Tempel.selbsttest()]:  # Update 149
			if wt != "":
				fails.append(wt)
		# Update 61: Grosses Finale
		var ff := []
		if finale.stars_for(["a", "b"], ["a"], 100.0, 1) != 2 or finale.stars_for(["a"], ["a"], 26.0 * 3600.0, 1) != 3 or finale.stars_for(["a"], ["a"], 26.0 * 3600.0, 2) != 2 or finale.stars_for(["a"], ["a"], 1.0e9, 9) != 2:
			ff.append("sterne")
		var nd: int = prog.get("denkmal", []).size()
		finale.on_win("Testi")
		if prog.get("denkmal", []).size() != mini(nd + 1, 20) or finale.last_entry().get("w", "") != "Testi":
			ff.append("denkmal")
		if finale.target(finale.DENKMAL_POS + Vector3(2, 0, 0)).is_empty():
			ff.append("target")
		for fid in _clear_ids(finale.lantern_pos(4), 1.6):
			if t_state[fid] != 2:
				ff.append("laterne-baum")
				break
		if finale.progress_text() == "":
			ff.append("text")
		if not ff.is_empty():
			fails.append("finale %s" % str(ff))
		# Update 62: Begleiter & Tiere
		var tf2 := []
		tiere.req_begl("katze", "Mimi")
		if str(tiere.entry(_pname(1)).get("a", "")) != "katze":
			tf2.append("waehlen")
		_give(1, "melone", 2)
		tiere.req_futter("melone")
		if int(tiere.entry(_pname(1)).get("f", 0)) != 2 or tiere.geld_mult(1) < 1.019:
			tf2.append("futter %s" % str(tiere.entry(_pname(1))))
		for tk in tiere.TIERFREUND:
			tiere.req_tier(tk)
		if not tiere._is_tierfreund(_pname(1)) or tiere.dmg_mult(1) < 1.04:
			tf2.append("tierfreund")
		var dt0 := day_time
		var gl0 := int(prog.get("glaeser", 0))
		day_time = 0.95
		tiere.req_glas(0)
		day_time = dt0
		if int(prog.get("glaeser", 0)) != mini(gl0 + 1, tiere.GLAS_MAX):
			tf2.append("glas")
		if not tf2.is_empty():
			fails.append("tiere %s" % str(tf2))
		# Update 63: Mit Freunden 2
		var fr2 := []
		prog["geschenke"] = [{"to": _pname(1), "from": "Tester", "item": "harz"}]
		var hz0 := int(inv.get(1, {}).get("harz", 0))
		freunde.req_open()
		if int(inv.get(1, {}).get("harz", 0)) != hz0 + 1 or not prog.get("geschenke", []).is_empty():
			fr2.append("auspacken")
		var gt: Dictionary = prog.get("gbaum_tag", {})
		gt.erase(_pname(1))
		freunde.req_open()
		if not prog.get("gbaum_tag", {}).has(_pname(1)):
			fr2.append("tagesgeschenk")
		if freunde.target(freunde.BAUM_POS + Vector3(1, 0, 0)).is_empty():
			fr2.append("baum-target")
		if not fr2.is_empty():
			fails.append("freunde %s" % str(fr2))
		# Update 64: Geschichten & Geheimnisse
		var gf := []
		prog["quest"] = {"z": unlocked_zone, "n": 14 + 2 * unlocked_zone, "k": 0}  # alter Spielstand: 15 + 2 je Zone
		var qd0 := int(prog.get("quests_done", 0))
		geschichten.on_fell(unlocked_zone)
		if int(prog.get("quests_done", 0)) != qd0 + 1:
			gf.append("auftrag")
		gf.append_array(geschichten.selbsttest_auftrag())
		geschichten.req_schatz(0)  # ohne Bild: darf nicht gehen
		if 0 in prog.get("schaetze", []):
			gf.append("schatz-ohne-bild")
		geschichten.req_bild(0)
		geschichten.req_schatz(0)
		if not 0 in prog.get("schaetze", []) or not geschichten.badge_has("anfang", _pname(1)) == (unlocked_zone >= 2):
			gf.append("schatz")
		var dt1 := day_time
		day_time = 0.95
		geschichten.req_stern(2)
		day_time = dt1
		if not 2 in prog.get("sternbilder", []):
			gf.append("stern")
		geschichten.req_kapitel(0)
		if not 0 in prog.get("kapitel", {}).get(_pname(1), []):
			gf.append("kapitel")
		if not gf.is_empty():
			fails.append("geschichten %s" % str(gf))
		# Update 66: Pilzring-Buff, Nebel-Bonus, Finsternis = Nacht
		var w6f: Array = []
		welt2.req_ring()
		if welt2.dmg_mult(1) < 1.04:
			w6f.append("ring")
		var mm0 := money_mult()
		var we0 := world_event
		var el0 := event_left
		var dt0w := day_time
		day_time = 0.5
		world_event = ""
		var mm1 := glueck()
		world_event = "nebel"
		if glueck() < minf(mm1 + 0.29, GLUECK_MAX):
			w6f.append("nebel")
		world_event = "finsternis"
		event_left = float(EVENTS.finsternis.secs) * 0.5
		if not is_night():
			w6f.append("finsternis")
		world_event = we0
		event_left = el0
		day_time = dt0w
		if absf(money_mult() - mm0) > 0.001:
			w6f.append("reset")
		if welt2.ring_at(Vector2i(0, 0)) != Vector3.INF and not _meadow(welt2.ring_at(Vector2i(0, 0))):
			w6f.append("wiese")
		# Update 67: Lore-Runde geschlossen, Lore-Belohnung, Tausch, Felsspalte
		if minen2.lore_pos(0.0, 0).distance_to(minen2.lore_pos(1.0, 0)) > 0.01:
			w6f.append("lore-rund")
		var ku67 := int(inv.get(1, {}).get("kupfer", 0))
		minen2.srv_cd.erase(1)
		minen2.req_lore(0, 8)
		if int(inv.get(1, {}).get("kupfer", 0)) != ku67 + 8:
			w6f.append("lore")
		var m67 := money
		minen2.req_tausch("bruni", "kupfer", false)
		if int(inv.get(1, {}).get("kupfer", 0)) != ku67 + 7 or money <= m67:
			w6f.append("tausch")
		var sp67: int = prog.get("spalten", []).size()
		minen2.req_spalt(0)
		if unlocked_zone >= 3 and prog.get("spalten", []).size() != sp67 + 1 and not 0 in prog.get("spalten", []):
			w6f.append("spalt")
		w6f.append_array(minen2.grotten.selbsttest())  # Runde 196
		w6f.append_array(schneeberg.selbsttest())
		w6f.append_array(auf_zettel.selbsttest())
		# Update 69: Look setzen, ungueltigen Hut ablehnen
		look.req_look("gang", 2)
		look.req_look("hut", 999)
		if int(look.data(_pname(1)).get("gang", 0)) != 2 or look.data(_pname(1)).has("hut"):
			w6f.append("look")
		# Update 68: Axtwurf-Belohnung, Figur, Haendler-Kauf
		var m68 := money
		feste.req_wurf(100)
		if money <= m68 or int(prog.get("axtwurf", {}).get(_pname(1), 0)) < 100:
			w6f.append("axtwurf")
		money = maxf(money, feste.sch_preis() * 2.0 + feste.preis(0) * 2.0)
		var f68: int = prog.get("figuren", []).size()
		feste.req_figur(1, 3)
		if prog.get("figuren", []).size() != mini(f68 + 1, feste.FIG_MAX):
			w6f.append("figur")
		feste._haendler_kommt()
		var hi: int = int(prog.haendler.o[0])
		var hm := money
		feste.req_kauf(hi)
		if money >= hm:
			w6f.append("haendler")
		prog["haendler"] = {}
		handy.runden.erase(1)  # Update 71: Handy-Runde
		handy.req_start()
		var hr: Dictionary = handy.runden.get(1, {})
		if hr.is_empty():
			w6f.append("runde")
		else:
			hr.n = int(hr.z) - 1
			var hm71 := money
			handy.on_fell(1)
			if money <= hm71 or int(hr.s) != 1 or float(hr.p) <= 0.0:
				w6f.append("runde-ende")
			handy.runden.erase(1)
		var wz72: int = unlocked_zone  # Update 72: Waechter + Expedition
		prog.erase("waechter")
		waechter.spawn_acc = 0.0
		await get_tree().create_timer(0.5).timeout
		var wid72: int = waechter._waechter_id()
		if wid72 < 0 or not waechter.blockiert(wz72 + 1):
			w6f.append("waechter-da")
		else:
			var sch117: String = waechter.selbsttest_schild()  # Update 117: Wurzel-Schild, Zone ohne Geld
			if sch117 != "":
				w6f.append("schild " + sch117)
			wid72 = waechter._waechter_id()   # nach dem Laden steht dort ein neuer
			waechter.on_fell(specials[wid72], "Test")
			fell_special.rpc(wid72, Vector3.FORWARD)
			if waechter.blockiert(wz72 + 1):
				w6f.append("waechter-weg")
		prog["waechter"] = 7
		prog.erase("exp_tag")
		waechter.req_start()
		if waechter._nebel_rest() != waechter.EXP_N or waechter.exp_ende <= 0.0:
			w6f.append("expedition")
		var em72 := money
		waechter._exp_schluss(true)
		if money <= em72 or waechter._nebel_rest() != 0:
			w6f.append("exp-truhe")
		var lauf116: String = waechter.selbsttest_lauf()  # Update 116: Nebeltal-Lauf mit Stufen und Karten
		if lauf116 != "":
			w6f.append("nebeltal-lauf " + lauf116)
		prog["waechter"] = wz72
		# Update 73: Dorf (Brot, Brief, Nachtmarkt, Lohn)
		money = maxf(money, dorf.preis(60.0))
		var bm73 := money
		dorf.req_brot()
		if money >= bm73 or not _srv_buff(1, "brot") or dorf.dmg_mult(1) < 1.05:
			w6f.append("brot")
		prog.erase("brief")
		var pm73 := money
		var jw73 := int(inv.get(1, {}).get("juwel", 0))
		dorf.req_brief()
		if money <= pm73 and int(inv.get(1, {}).get("juwel", 0)) <= jw73:
			w6f.append("brief")
		pm73 = money
		dorf.req_brief()
		if money != pm73:
			w6f.append("brief2")
		# Update 75: Mengen-Verkauf
		_give(1, "kohle", 12)
		var vk75 := money
		var kn75 := int(inv[1].get("kohle", 0))
		uiw.req_verkauf("kohle", 10)
		if int(inv[1].get("kohle", 0)) != kn75 - 10 or money <= vk75:
			w6f.append("mengen-verkauf")
		uiw.req_alles()
		if int(inv[1].get("kohle", 0)) != 0:
			w6f.append("alles-verkauf")
		dorf.req_lohn(30, 32, 20)  # Update 78: Mitspielen fast fehlerfrei gibt Duett + Laune, zu wenig gar nichts
		if not _srv_buff(1, "laune") or not _srv_buff(1, "duett"):
			w6f.append("mitspielen")
		buffs[1].erase("laune")
		dorf.req_lohn(3, 32, 3)
		if _srv_buff(1, "laune"):
			w6f.append("mitspielen-betrug")
		# Update 81: Upgrade-Zahlen, Glueckskarten
		if gh.zahl("+8 % Schaden") != [8.0, "%"] or gh.gesamt([8.0, "%"], 3) != "+24 %" or gh.gesamt([0.25, "x"], 2) != "+0.5x":
			w6f.append("gh-zahl %s %s" % [gh.zahl("+8 % Schaden"), gh.gesamt([0.25, "x"], 2)])
		w6f.append_array(_schaden_pruef())
		w6f.append_array(_runden_zahlen_pruef())
		for lz in range(2, MAX_ZONE + 1):  # Update 148: Holzlaster nie in einem Tempel
			for lp148 in _truck_spots(lz):
				if not _laster_frei(lp148, lz):
					w6f.append("laster z%d %s" % [lz, lp148])
		var kn: int = int(inv.get(1, {}).get("glueck", 0))
		gh.karten_start()
		gh.karten_start()  # zwei auf einmal: keine geht verloren
		var kopts: Array = gh.pending.get(1, [])
		gh.weglegen()
		if int(inv[1].get("glueck", 0)) != kn + 2 or gh.offen():
			w6f.append("karten aufheben %s" % [inv[1].get("glueck", 0)])
		req_item("glueck", "use")
		if gh.pending.get(1, []) != kopts:  # wegdrücken mischt nicht neu
			w6f.append("karten neu gemischt")
		gh.req_karte(1)
		if kopts.size() != 3 or gh.pending.has(1) or gh.gezogen != 1 or int(inv[1].get("glueck", 0)) != kn + 1:
			w6f.append("karten %s" % [kopts])
		inv[1]["glueck"] = kn
		gh.karten = []
		if overlay_kind == "karten":
			open_overlay("")
		if not w6f.is_empty():
			fails.append("welt2 %s" % str(w6f))
	else:
		await get_tree().create_timer(20.0).timeout
		if "--radiotest" in OS.get_cmdline_user_args():
			for k in 20:
				if juke.radio_file == "rt.ogg":
					break
				await get_tree().create_timer(0.5).timeout
			if juke.radio_file != "rt.ogg" or not juke.has_file("rt.ogg"):
				fails.append("radio %s %s" % [juke.radio_file, juke.has_file("rt.ogg")])
		var gone := 0
		for st in t_state:
			gone += 1 if st != 0 else 0
		if gone < 1:
			fails.append("client-wald")
		if unlocked_zone != 2:
			fails.append("client-zone")
		if pieces.size() != 1 or base_level != 2 or station_pos.rad != Vector3(17, 0, 207):
			fails.append("client-basis %d %d" % [pieces.size(), base_level])
	var alive := 0
	for st in t_state:
		alive += 1 if st == 0 else 0
	print("SELFTEST %s %s id=%d players=%d money=%s tool=%d trees=%d alive=%d drops=%d specials=%d" % ["OK" if fails.is_empty() else "FAIL", str(fails),
		multiplayer.get_unique_id() if multiplayer.multiplayer_peer else 0, players_node.get_child_count(), fmt(money), tool_level, t_pos.size(), alive, drops.size(), specials.size()])
	get_tree().quit()


var shot_posen: Array = []  # [name, Callable]: --snap-Posen, werden nach --wait der Reihe nach fotografiert


## Kontrollbild-Pose: Spieler in Ego-Sicht an p, Blick auf z
## Update 106: Selbsttest Holzlaster (aufladen, einsteigen, abladen im Holzhof), Ranglisten-Tafel, Pokal-Regal, Radio
## Unsinn von außen und Fenster-Grenzen dürfen nichts kaputt machen
func _selftest_robust() -> Array:
	var f := []
	var krumm := Vector3(NAN, 0, 0)
	if can_place(0, krumm) == "" or foerder.band_pruefen(krumm, SPAWN) == "":
		f.append("robust: Bauen ohne Ort")
	var vorher := JSON.stringify(spielstand())
	var ganz := _hp_tabelle()
	var sorten := {}
	for i in t_pos.size():
		var k := t_zone[i] * 3 + t_size[i]
		if not sorten.has(k):
			sorten[k] = true
			if not is_equal_approx(ganz[k], tree_max_hp(i)):
				f.append("robust: Holz von Sorte %d falsch" % k)
	var hw0 := str(prog.get("hw", []))
	req_place(0, SPAWN, NAN)
	foerder.req_band(krumm, SPAWN)
	holz2.req_kick(0, krumm)
	leben.req_gnom(krumm)
	req_hw_post(0, krumm)
	show_shot(krumm, krumm, 0)
	funktionen.festwiese.wett.zug_fx(99, true)
	if hw0 != str(prog.get("hw", [])) or JSON.parse_string(JSON.stringify(spielstand())) == null or JSON.parse_string(vorher) == null:
		f.append("robust: krumme Zahl im Spielstand")
	if not mobile and get_window().min_size != BILDSCHIRM.KLEINSTES:
		f.append("robust: Fenster beliebig klein")
	Engine.max_fps = 7
	_wieder_da()
	if Engine.max_fps != _fps_grenze(DisplayServer.screen_get_refresh_rate()):
		f.append("robust: Bildrate nach dem Minimieren")
	if not mobile:
		var alt := [cfg.vsync, cfg.fps, cfg.maus_um]
		cfg.merge({"vsync": true, "fps": 120, "maus_um": false}, true)
		var maus := InputEventMouseMotion.new()
		maus.relative = Vector2(10, 10)
		maus.screen_relative = Vector2(10, 10)
		maus = maus.xformed_by(Transform2D().scaled(Vector2(0.5, 0.5)))  # so kommt es auf 4K an
		if maus_weg(maus) != Vector2(10, 10):
			f.append("robust: Maus-Tempo hängt am Bildschirm %s" % maus_weg(maus))
		cfg.maus_um = true
		if maus_weg(maus) != Vector2(10, -10) or _fps_grenze(144.0) != 144 or _fps_grenze(60.0) != 120:
			f.append("robust: Maus umdrehen oder Bild-Grenze %d" % _fps_grenze(144.0))
		cfg.fps = 60
		if _fps_grenze(144.0) != 60:
			f.append("robust: selbst gewählte Bild-Grenze gilt nicht")
		cfg.merge({"vsync": alt[0], "fps": alt[1], "maus_um": alt[2]}, true)
	if multiplayer.is_server() and not kreativ.an:
		var n0: int = netzwelt.speicher_n
		if not save_game(true) or speicher_auftrag < 0:
			f.append("robust: Speichern läuft nicht nebenbei")
		var neben_ms: float = netzwelt.speicher_ms
		save_game()  # wartet auf das erste
		print("SPEICHERN hält das Bild %.1f ms an, nebenbei %.1f ms" % [netzwelt.speicher_ms, neben_ms])
		if speicher_auftrag >= 0 or netzwelt.speicher_n != n0 + 2 or SPEICHER.lesen(save_path).daten.is_empty():
			f.append("robust: zweimal Speichern %d" % (netzwelt.speicher_n - n0))
	return f


func _selftest112(fails: Array) -> void:
	var f := []
	var lp: Node3D = _player(1)
	var alt_pos: Vector3 = laster.node.position
	var alt_ry: float = laster.node.rotation.y
	var m0 := money
	prog.erase("laster")
	prog.erase("hof")
	laster.menge = 0
	_set_carry_list(1, [[1, 10.0], [1, 10.0], [2, 20.0]])
	lp.global_position = laster.node.global_transform * laster.HINTEN
	laster.req_aufladen()
	if laster.ladung().size() != 3 or int(carry.get(1, 0)) != 0 or laster.menge != 3:
		f.append("laden %d %d %d" % [laster.ladung().size(), int(carry.get(1, 0)), laster.menge])
	laster.req_einsteigen()
	if laster.fahrer != 1 or laster.target(lp.global_position) != ["laster", "aus"]:
		f.append("einsteigen %d" % laster.fahrer)
	laster.node.global_position = holzhof.node.global_position - laster.node.global_basis * laster.HINTEN
	laster.req_abladen()
	if not laster.ladung().is_empty() or money <= m0 or int(prog.get("hof", {}).get("wege", {}).get("laster", [0])[0]) != 3 or laster.menge != 0:
		f.append("abladen %d %s" % [laster.ladung().size(), str(prog.get("hof", {}))])
	laster.req_aussteigen()
	if laster.fahrer != 0:
		f.append("aussteigen")
	laster.node.position = alt_pos
	laster.node.rotation.y = alt_ry
	laster.ziel_pos = alt_pos
	laster.ziel_ry = alt_ry
	laster.bewegt = false
	money = m0
	prog.erase("hof")
	var st_alt: Dictionary = stats.duplicate(true)
	var erf_alt: Array = prog.get("erf", []).duplicate()
	rangtafel.baum(1, 31.4)
	prog.erf = ["baum1", "zone3"]
	rangtafel.auffrischen()
	if float(stats.get(_pname(1), {}).get("gross", 0.0)) < 31.0 or str(rangtafel.zeilen[0][0].text).find(_pname(1)) < 0 or rangtafel.pokale.size() != ERFOLGE.size():
		f.append("tafel %s" % str(stats.get(_pname(1), {})))
	if rangtafel.pokale.baum1.material_override or rangtafel.pokale.zone3.material_override or not rangtafel.pokale.mrd.material_override:  # nicht geschafft = grauer Umriss
		f.append("pokale")
	stats = st_alt
	prog.erf = erf_alt
	rangtafel.auffrischen()
	if juke and juke.radio_file == "" and radio_pos() != 0.0:
		f.append("radio_pos")
	if not f.is_empty():
		fails.append("u112 %s" % str(f))


## Figuren-Baukasten: Prüfreihe der Figuren (wie art/figuren_lineup.py, aber mit den Kacheln und dem Mix aus dem Spiel).
## [glb, Teile, Skala, Zusatzteile {Name: [Ort, Drehung]}]. Der Spieler steht als Kopie da (eigene Kamera, Spiel-Kacheln).
const FIG_REIHE := [
	["holzfaeller", ["LegL", "LegR", "Torso", "ArmL", "ArmR", "Head"], 1.0, {}],
	["tutorial", ["LehrBeinL", "LehrBeinR", "LehrRumpf", "LehrArmL", "LehrArmR", "LehrKopf"], 1.0, {}],
	["kunden", ["Kunde0"], 1.0, {}], ["kunden", ["Kunde1"], 1.0, {}], ["kunden", ["Kunde2"], 1.0, {}],
	["kunden", ["Kunde3"], 1.0, {}], ["kunden", ["Kunde4"], 1.0, {}], ["kunden", ["Kunde5"], 1.0, {}],
	["dorf", ["Baeckerin"], 1.0, {}], ["dorf", ["Lampenopa"], 1.0, {}],
	["campleben", ["SkMara", "SkMaraArm"], 1.0, {}], ["campleben", ["SkBruno", "SkBrunoArm"], 1.0, {}],
	["campleben", ["SkLotte", "SkLotteArm"], 1.0, {}],
	["dorf", ["Waschbaer", "WArm"], 1.0, {"Kontrabass": [Vector3(0.3, 0, -0.44), Vector3(0.1, 0, 0.32)]}],
	["fee", ["Fee", "FeeFluegelL", "FeeFluegelR"], 1.0, {}],
	["papagei", ["Papagei", "PWingL", "PWingR"], 0.6, {}],
	["helfer", ["Helfer0", "Arm0", "Gesicht0_froh"], 1.0, {}], ["helfer", ["Helfer2", "Arm2", "Gesicht2_froh"], 1.0, {}],
	["faultier", ["FineKoerper", "FineKopf", "FineArmL", "FineArmR"], 1.0, {}], ["natur", ["Zone3", "Zone3Arm"], 1.0, {}],
	["affe", ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"], 1.0, {}],
]
var fig_reihe: Node3D


func _figuren_reihe(abst: float, pitch: float, fokus := -1.0) -> void:
	day_time = 0.42
	var start := Vector3(-11.0, 150.0, 300.0)  # hoch über dem Camp: freie Bühne, nichts verdeckt die Reihe
	if fig_reihe == null:
		fig_reihe = Node3D.new()
		add_child(fig_reihe)
		var boden := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(40, 0.2, 14)
		boden.mesh = bm
		boden.material_override = _mat(Color(0.55, 0.62, 0.4))
		boden.position = start + Vector3(10, -0.1, 0)
		fig_reihe.add_child(boden)
		for i in FIG_REIHE.size():
			var e: Array = FIG_REIHE[i]
			var g := "res://models/%s.glb" % e[0]
			var n := Node3D.new()
			fig_reihe.add_child(n)
			n.position = start + Vector3(i * 1.3, 0, 0)
			n.rotation.y = PI  # Gesicht (-Z) zur Kamera (+Z)
			n.scale = Vector3.ONE * float(e[2])
			for pn in e[1]:
				var mi := MeshInstance3D.new()
				mi.mesh = glb_mesh(g, pn)
				mi.position = glb_pos(g, pn)
				n.add_child(mi)
			for pn in e[3]:
				var mi := MeshInstance3D.new()
				mi.mesh = glb_mesh(g, pn)
				mi.position = e[3][pn][0]
				mi.rotation = e[3][pn][1]
				n.add_child(mi)
	var mitte := start + Vector3((FIG_REIHE.size() - 1) * 1.3 * 0.5 if fokus < 0.0 else fokus * 1.3, 0, 0)
	var cam := fig_reihe.get_node_or_null("Kamera") as Camera3D
	if cam == null:  # eigene Kamera: der Spieler bleibt unten im Camp
		cam = Camera3D.new()
		cam.name = "Kamera"
		cam.fov = 50.0
		fig_reihe.add_child(cam)
	cam.position = mitte + Vector3(0, 1.3 + abst * 0.12, abst)
	cam.rotation = Vector3(pitch, 0, 0)
	cam.make_current()


func _pose(p: Vector3, z: Vector3, pitch: float) -> void:
	local_player.position = p
	var d := z - p
	local_player.yaw = atan2(-d.x, -d.z)
	local_player.pitch = pitch
	if not local_player.first_person:
		local_player.toggle_view()


func _shot() -> void:
	var args := OS.get_cmdline_user_args()
	await get_tree().create_timer(0.5).timeout
	for a in args:
		if a.begins_with("--fenster="):  # Kontrollbilder in echter Größe: --fenster=1920x1080
			get_window().size = Vector2i(int(a.get_slice("=", 1).get_slice("x", 0)), int(a.get_slice("x", 1)))
	if "--menuebild" in args and not in_game:
		startmenu.posen()
	if "--lowq" in args and sun:  # Prüfbilder: ohne Schatten geht das Rendern viel schneller
		sun.shadow_enabled = false
	if "--nohud" in args:  # Kinder ausblenden: spaeter erzeugte Effekte (Rausch) bleiben sichtbar
		for c in ui_root.get_children():
			if c is CanvasItem:
				c.visible = false
		ui_root.child_entered_tree.connect(func(c: Node):
			if c is CanvasItem and c != rausch_rect:
				c.visible = false)
	for a in args:
		if a.begins_with("--reel=") and local_player:
			local_player.set_meta("reel", true)  # Video: Figur darf ohne Maus laufen und hacken
	if "--autochop" in args and local_player:
		local_player.set_meta("autochop", true)
	if "--run" in args:
		Input.action_press("move_forward")
	if "--back" in args and local_player:
		local_player.yaw = PI
	if "--night" in args:
		day_time = 0.95
	if "--fp" in args and local_player:
		local_player.toggle_view()
	if "--inv" in args and in_game:
		my_inv = {"kokos": 3, "melone": 1, "gold": 1, "juwel": 2, "fisch": 2, "banane": 4, "grillfisch": 1}
		stats = {"Adrian": {"holz": 1234, "baeume": 56, "boss": 70}, "Freund": {"holz": 800, "baeume": 30, "boss": 20}, "Lena": {"holz": 420, "baeume": 15, "boss": 2}, "Tom": {"holz": 90, "baeume": 4, "boss": 0}}
		prog.lvl = 6
		prog.axe_lvl = 4
		prog.axe_xp = 70.0
		prog.mast = {"1": 130, "2": 30}
		prog.rek = {"combo": [37, "Adrian"], "domino": [5, "Freund"], "verkauf": [12800.0, "Lena"]}
		prog.pst = {my_name: {"kraft": 3, "tragen": 2}}
		unlocked_zone = 3
		for ar in args:
			if ar.begins_with("--invtab="):
				inv_tab = mini(int(ar.substr(9)), INV_TABS.size() - 1)
		open_overlay("inventar")
	if "--shop" in args and in_game:
		money = 5000
		open_overlay("huette" if "--huette" in args else "schmiede")
	if "--helfer" in args and local_player:
		sync_team([1000.0, 25, 0, 0, 1, 0, false, 4, 0.0, [4, 3, 2, 1, 1, 2, 1, 2]], "")
		local_player.position = Vector3(6, 1, 268)
		local_player.yaw = 0.9
		local_player.pitch = -0.35
	if "--monkey" in args and local_player:
		var m: Dictionary = monkeys[0]
		local_player.position = m.pos + Vector3(0, 0.5, 5)
		local_player.yaw = 0.0
		for i in 3:
			monkeys[i].pos = SPAWN + Vector3(i * 1.7 - 1.7, -1, -12)
			monkeys[i].target = monkeys[i].pos
		monkeys[1].hold = true
		monkeys[2].state = "flee"
		for i in 3:
			monkeys[i].node.position = monkeys[i].pos
			monkeys[i].node.rotation.y = 0.0 if i != 2 else PI * 0.5
		shot_freeze = true
		local_player.position = SPAWN + Vector3(0.5, -0.5, -7.5)
		local_player.pitch = -0.05
	for ar in args:  # v21: --rinde=Z  Nahaufnahme Rinde, Kerbe und Stumpf in Zone Z
		if ar.begins_with("--rinde=") and local_player:
			var rz := int(ar.substr(8))
			sync_team([0.0, 0, 0, 0, rz, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
			var target := _polar(rz, -PI / 2, 0.55)
			var best := -1
			for i in t_pos.size():
				if t_zone[i] == rz and t_size[i] == 2 and (best < 0 or Vector2(target.x, target.z).distance_to(t_pos[i]) < Vector2(target.x, target.z).distance_to(t_pos[best])):
					best = i
			var tp := tree_pos(best)
			var cnt := 0
			for i in chunk_trees.get(_chunk_of(best), PackedInt32Array()):
				if i != best and tree_pos(i).distance_to(tp) < 7.0 and cnt < 3:
					t_state[i] = 1 if cnt == 0 else 2
					_set_tree_visual(i)
					cnt += 1
			t_hp[best] = tree_max_hp(best) * 0.35
			_set_tree_visual(best)
			local_player.position = tp + Vector3(1.0, 1, 2.6 + tree_r(best))
			local_player.yaw = 0.25
			local_player.pitch = -0.2
	if "--forest" in args and local_player:  # mitten im Wald von Zone 1
		local_player.position = CENTER + Vector3(0, 1, -50)
		local_player.yaw = 0.4
	for ar in args:  # Überarbeitung C: --hacken=Z  Bildfolgen vom Schlag, von der Kerbe und vom Fall
		if ar.begins_with("--hacken=") and local_player:
			hg.set_meta("bilder", preload("res://hackbilder.gd").new())
			hg.get_meta("bilder").main = self
			hg.get_meta("bilder").bauen(args)
	for ar in args:  # Update 158: --sturbaum=ZONE  der sture Baum als Bilderfolgen, dazu Funde, weiche Stelle, Meisterschlag
		if ar.begins_with("--sturbaum=") and local_player:
			stur.set_meta("bilder", preload("res://hackbilder.gd").new())
			stur.get_meta("bilder").main = self
			stur.get_meta("bilder").stur_bauen(int(ar.substr(11)), args)
	var zarg := 8
	for ar in args:
		if ar.begins_with("--zone="):
			zarg = int(ar.substr(7))
	if ("--zone" in args or zarg != 8) and local_player:  # tiefer Wald (Zone 8 oder --zone=N)
		sync_team([0.0, 0, 0, 0, zarg, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
		local_player.position = _polar(zarg, -PI / 2, 0.0) + Vector3(0, 1, 6)
		local_player.pitch = 0.12
		local_player.yaw = 0.0
	if "--wurf" in args and local_player:  # Kontrollbilder: Enten-Sockel und geworfene Stämme
		var sk: Node3D = leben.sockel
		prog["enten"] = range(10) if "--alle" in args else [0, 4, 7]
		_set_carry_list(1, [[1, 10.0], [2, 10.0, 2], [3, 10.0], [1, 10.0, 3], [2, 10.0], [3, 10.0], [1, 10.0], [2, 10.0]])
		shot_posen.append(["ente", func(): _pose(sk.global_transform * Vector3(0, 0.1, -2.6), sk.global_position, -0.3)])
		shot_posen.append(["ente_weit", func(): _pose(sk.global_transform * Vector3(1.5, 0.1, -7.0), sk.global_position, -0.15)])
		shot_posen.append(["wurf", func():
			_pose(Vector3(-43, 0.1, 313), Vector3(-43, 0, 290), -0.2)
			for i in 8:  # das Bild kommt nach 1,2 s: Stämme liegen und fliegen
				get_tree().create_timer(0.27 * i).timeout.connect(wurf._werfen)])
	if "--buehne" in args and local_player and dorf:  # Kontrollbild: Band-Halbkreis, Ronny macht Pause (lehnt sich zurueck)
		unlocked_zone = maxi(unlocked_zone, dorf.FINE_ZONE)
		prog["band_aus"] = [] if "--alle_spielen" in args else ["ronny"]  # Figuren-Baukasten: Ronny auch beim Spielen prüfen
		var bx: Transform3D = dorf.anker_xf()
		shot_posen.append(["buehne", func(): _pose(bx * Vector3(-1.5, 2.2, 0), bx * Vector3(5.7, 1.0, 0), -0.12)])
		shot_posen.append(["buehne_seite", func(): _pose(bx * Vector3(1.0, 3.0, 6.5), bx * Vector3(5.5, 0.8, -1.0), -0.3)])
	if local_player:
		zonen.posen()
	if "--rundgang" in args and local_player:  # Prüf-Rundgang: Camp von oben, die vier Viertel, Zonen
		var c0 := _flat(CENTER)
		shot_posen.append(["camp_oben", func(): _pose(c0 + Vector3(0, 55, 75), c0, -0.62)])
		shot_posen.append(["camp_oben2", func(): _pose(c0 + Vector3(-70, 50, -20), c0, -0.6)])
		for v in LAGER_VIERTEL:
			var w := deg_to_rad(float(LAGER_VIERTEL[v].winkel))
			var dv := Vector3(cos(w), 0, sin(w))
			shot_posen.append(["v_" + v, func(): _pose(c0 + dv * 6.0 + Vector3(0, 1, 0), c0 + dv * 40.0, -0.05)])
			shot_posen.append(["vo_" + v, func(): _pose(c0 + dv * 62.0 + Vector3(0, 22, 0), c0 + dv * 25.0, -0.45)])
		for z in [2, 4, 7, 10, 13, 16, 19, 22, 25]:
			shot_posen.append(["zone%d" % z, func(): _pose(_polar(z, -PI / 2 + 0.3, 0.5) + Vector3(0, 1, 0), _polar(z, -PI / 2 + 0.5, 0.6), 0.05)])
	if "--waechterarten" in args and local_player:  # Update 199
		waechter.trick.posen()
	if "--neu118" in args and local_player:  # Bilder der neuen Sachen (115-118)
		var wa: Node = waechter
		shot_posen.append(["axtstaender", func():
			var sp: Vector3 = beute.staender.global_position
			var dz: Vector3 = beute.staender.global_transform.basis.z
			_pose(sp - dz * 3.2 + Vector3(0, 0.4, 0), sp + Vector3(0, 1.0, 0), -0.1)])
		shot_posen.append(["fabrik", func(): _pose(FAB_POS + Vector3(-13, 5, 15), FAB_POS + Vector3(0, 3, 0), -0.12)])
		shot_posen.append(["brett", func():
			var bp: Vector3 = bauwerk.wett.tafel.global_position
			var bz: Vector3 = bauwerk.wett.tafel.global_transform.basis.z
			_pose(bp + bz * 2.6 + Vector3(0, -1.2, 0), bp, 0.05)])
		shot_posen.append(["waechter_schild", func():
			var wp: Vector3 = _polar(1, 0.9, 0.55)  # offene Stelle in Zone 1, damit man ihn im Bild sieht
			var wid := _spawn_random_special("waechter", wp)
			wa.schild_hoch(wid)
			var s: Dictionary = specials[wid]
			var nach_innen: Vector3 = (_flat(CENTER) - _flat(s.pos)).normalized()
			_pose(_flat(s.pos) + nach_innen * 9.0 + Vector3(0, 9, 0), _flat(s.pos) + Vector3(0, 2, 0), -0.6)])
		shot_posen.append(["nebeltal_karten", func():
			wa.exp_ende = wa._now() + 900.0
			wa.lauf_stand(2, ["klinge", "glueck", "regen"], ["flink"])
			var e: Vector3 = wa.EXP_POS
			_pose(e + Vector3(0, 0.4, 17), e + Vector3(0, 1.4, 7.5), 0.0)])
		shot_posen.append(["nebelriese", func():
			var e: Vector3 = wa.EXP_POS
			var rid := next_special
			next_special += 1
			spawn_special(rid, "nebelriese", 0, e + Vector3(0, 0, -26), 1000.0, 1000.0)
			_pose(e + Vector3(4, 1.0, -6), e + Vector3(0, 6, -26), 0.25)])
	for ar in args:  # Update 49: Kontrollbild an beliebiger Stelle: --u49at=x,z,yaw,pitch,hoehe
		if ar.begins_with("--u49at=") and local_player:
			var v := ar.substr(8).split_floats(",")
			sync_team([0.0, 0, 0, 0, int(v[5]) if v.size() > 5 else MAX_ZONE, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
			local_player.position = Vector3(v[0], v[4], v[1])
			local_player.yaw = v[2]
			local_player.pitch = v[3]
			build_all_near(local_player.position)
	if "--u96" in args and local_player and hmarkt:  # Update 96: Kontrollbild Helfer auf der Schulter
		await get_tree().create_timer(1.0).timeout
		for _i in 20:
			_hw_ensure(1)
			await get_tree().create_timer(0.3).timeout
			if workers.size() > 0:
				break
		if workers.size() > 0:
			local_player.position = workers[0].pos + Vector3(0.8, 0.5, 0)
			hmarkt.req_heben(0)
			local_player.yaw = 2.4
			local_player.pitch = -0.45
			if not local_player.first_person:
				local_player.toggle_view()
	for ar in args:  # Update 95: Kontrollbild Upgrade-Brett: --u95=station,stufe
		if ar.begins_with("--u95=") and local_player and stationen:
			var v95 := ar.substr(6).split(",")
			await get_tree().create_timer(3.5).timeout
			stationen.migrieren()
			prog.st_lvl[v95[0]] = int(v95[1]) if v95.size() > 1 else 1
			stationen.sig = ""
			var bn: Node3D = stationen.tische[v95[0]].node
			local_player.position = bn.global_transform * Vector3(0.3, 0.5, -1.6)
			var zu95: Vector3 = bn.global_transform * Vector3(0, 0.95, 0) - local_player.position
			local_player.yaw = atan2(-zu95.x, -zu95.z)
			local_player.pitch = -0.3
			if not local_player.first_person:
				local_player.toggle_view()
	if "--u100" in args and local_player and tbaum and tbaum.node:  # Update 100: Kontrollbilder Talent-Baum (leer, dann gewachsen)
		var tb: Node3D = tbaum.node
		shot_posen.append(["baum0", func(): _pose(tb.global_transform * Vector3(1.2, 0.5, -9.0), tb.global_transform * Vector3(0, 3.0, 0), 0.12)])
		shot_posen.append(["baum1", func():
			blades = 60
			talents = {"axt": 8, "krit": 3, "gold": 1, "start": 4, "helfer": 2, "rucksack": 5, "magnet": 2}
			tbaum.auffrischen()
			_pose(tb.global_transform * Vector3(1.2, 0.5, -9.0), tb.global_transform * Vector3(0, 3.0, 0), 0.12)])
		shot_posen.append(["nah", func(): _pose(tb.global_transform * Vector3(-0.8, 0.5, -3.4), tb.global_transform * tbaum.KNOTEN.axt, 0.25)])
	if "--u104" in args and local_player and regal and rucksack3d:  # Update 104: Kontrollbilder Inventar
		shot_posen.append(["regal", func():
			prog.regal = {"harz": 40, "juwel": 3, "kupfer": 12, "eisen": 6, "kristall": 2, "bernstein": 1, "fossil": 1, "relikt": 1, "obsidian": 3, "tabak": 9, "gras": 2}
			await get_tree().create_timer(0.5).timeout
			var rn: Node3D = regal.node
			_pose(rn.global_transform * Vector3(0, 0.5, -2.6), rn.global_transform * Vector3(0, 1.2, 0), -0.3)])
		shot_posen.append(["rucksack", func():
			my_inv = {"kokos": 3, "melone": 1, "banane": 4, "keil": 2, "juwel": 2, "harz": 7, "fisch": 2, "stuhl": 1, "kupfer": 5, "gold": 1}
			_pose(local_player.position, local_player.position + Vector3(0, 1.5, -5), 0.0)
			await get_tree().create_timer(0.3).timeout
			rucksack3d.umschalten()
			await get_tree().create_timer(0.6).timeout
			rucksack3d.hover = 2])
		shot_posen.append(["koerper", func():
			open_overlay("")
			await get_tree().create_timer(0.3).timeout
			local_player.position = SPAWN + Vector3(6, 0, 6)
			if local_player.first_person:
				local_player.toggle_view()
			local_player.spring.spring_length = 2.2
			local_player.yaw += PI * 0.75
			local_player.pitch = -0.35])
	if "--u109" in args and local_player and viertel and viertel.node:  # Update 109: Holzfäller-Viertel, Laternen nachts, Umzug
		var vn: Node3D = viertel.node
		shot_posen.append(["viertel", func():
			day_time = 0.4
			_pose(vn.global_transform * Vector3(3.0, 0.5, -viertel.HZ - 9.0), vn.global_transform * Vector3(0, 1.5, 3.0), -0.12)])
		shot_posen.append(["viertel_innen", func():
			_pose(vn.global_transform * Vector3(-11.0, 0.5, -8.5), vn.global_transform * Vector3(4.0, 1.2, 6.0), -0.1)])
		shot_posen.append(["viertel_huette", func():
			_pose(vn.global_transform * Vector3(-5.5, 0.5, 0.5), vn.global_transform * Vector3(-9.8, 1.5, 6.8), -0.05)])
		shot_posen.append(["viertel_nacht", func():
			day_time = 0.95
			await get_tree().create_timer(1.2).timeout
			_pose(vn.global_transform * Vector3(3.0, 0.5, -viertel.HZ - 9.0), vn.global_transform * Vector3(0, 1.5, 3.0), -0.12)
			await get_tree().create_timer(0.8).timeout])
		shot_posen.append(["laternen_nacht", func():
			day_time = 0.95
			_pose(_flat(FIRE_POS) + Vector3(-4.0, 0.5, 6.0), _flat(FIRE_POS) + Vector3(-20.0, 1.0, 16.0), -0.08)
			await get_tree().create_timer(1.0).timeout])
		shot_posen.append(["wegweiser", func():
			day_time = 0.4
			var wp: Vector3 = campwege._weiser_pos(_flat(FIRE_POS), Vector3(-1, 0, 0))
			_pose(wp + Vector3(2.5, 0.5, -2.5), wp + Vector3(0, 1.6, 0), 0.0)])
	if "--u105" in args and local_player and holzhof and holzhof.node:  # Update 105: Kontrollbilder Holzhof
		var hn: Node3D = holzhof.node
		shot_posen.append(["hof", func():
			holzhof.stapel = 8
			prog.hof = {"tag": Time.get_date_string_from_system(), "wege": {"rucksack": [40, 5200.0], "band": [120, 14000.0], "karre": [24, 3100.0]}, "zuletzt": {}, "lager": false}
			holzhof.zeiger_ziel = 0.7
			_pose(hn.global_transform * Vector3(1.0, 0.5, -6.0), hn.global_transform * Vector3(0, 1.2, 1.0), -0.2)])
		shot_posen.append(["hof_innen", func(): _pose(hn.global_transform * Vector3(-0.5, 0.5, -1.0), hn.global_transform * Vector3(-2.7, 1.6, -1.3) + Vector3(0, 0, 0), 0.0)])
		shot_posen.append(["hof_hinten", func(): _pose(hn.global_transform * Vector3(0.5, 0.5, -0.5), hn.global_transform * Vector3(0, 1.0, 2.5), -0.1)])
	if "--u105" in args and local_player and meinbaum and upgf:  # Update 105: Upgrade-Fenster + großer Baum
		var vor := func(sp: Vector3) -> Vector3:
			return lplan.vor(sp, 7.5)
		shot_posen.append(["baum", func():
			money = 5.0e6
			prog.upg = {"schaerfe": 6, "tempo": 2, "kritkraft": 1, "taschen": 4, "preis": 7, "laufen": 3}
			prog.upg_von = {str(local_player.player_name): prog.upg.duplicate()}
			await get_tree().create_timer(1.2).timeout
			var mp = meinbaum.mein_pos()
			var mn: Node3D = meinbaum.baeume[0].node
			for b in meinbaum.baeume:
				if b.name == str(local_player.player_name):
					mn = b.node
			var ziel_p: Vector3 = mn.global_position + Vector3(0, 3.0, 0)
			var zu105: Vector3 = _flat(CENTER - mn.global_position).normalized()
			var bester: Vector3 = mn.global_position + zu105 * 9.0 + Vector3(0, 0.5, 0)
			print("U105POSE baum ", mn.global_position, " cam ", bester)
			_pose(bester, ziel_p, 0.12)])
		shot_posen.append(["fenster_baum", func():
			open_overlay("upgbaum")
			upgf.panel.visible = true  # --nohud versteckt neu erzeugte Fenster
			upgf.linie.visible = true
			upgf.panel.reset_size()
			await get_tree().create_timer(0.8).timeout
			print("U105POSE fenster ", upgf.art, " vis=", upgf.panel.visible if upgf.panel else null, " pos=", upgf.panel.position if upgf.panel else null, " size=", upgf.panel.size if upgf.panel else null, " sk=", upgf.panel.scale if upgf.panel else null, " frei=", upgf.frei)])
		shot_posen.append(["fenster_schmiede", func():
			open_overlay("")
			_pose(vor.call(station_pos.schmiede), station_pos.schmiede + Vector3(0, 1.5, 0), -0.05)
			await get_tree().create_timer(0.4).timeout
			open_overlay("schmiede")
			await get_tree().create_timer(0.8).timeout])
		shot_posen.append(["fenster_altar", func():
			open_overlay("")
			blades = 20
			_pose(vor.call(station_pos.altar), station_pos.altar + Vector3(0, 1.5, 0), -0.05)
			await get_tree().create_timer(0.4).timeout
			open_overlay("altar")
			await get_tree().create_timer(0.8).timeout])
	if "--pcbild" in args and local_player:
		load("res://pc_bild.gd").posen(self, args)
	if Array(args).any(func(x): return x.begins_with("--fensterbild")) and local_player:  # Kontrollbilder: jedes Fenster einmal
		load("res://fensterbild.gd").posen(self, args)
	if "--naschbild" in args and local_player:
		HARMLOS_PRUEF.posen(self)
	if "--axtmine" in args and local_player:  # Update 163: Kontrollbilder Kammern in der Tiefe, Opas Axt, Übungsstamm
		funktionen.tiefe.posen()
		funktionen.opaaxt.posen()
	if "--upgbild" in args and local_player:  # Kontrollbilder Upgrade-Fenster
		upgf.posen()
	if "--ausbaubild" in args and local_player:  # Kontrollbilder Ausbau-Show
		ausbau.posen()
	if "--u110" in args and local_player and affen and kurs:  # Update 110: Kontrollbilder Affen-Stand, Lärm-Topf, Spritze, Köder, Treffer, Kurs-Tafel
		affen.posen()
	if "--u149rauch" in args and local_player:  # Kontrollbilder Rauchen
		rauchen.posen()
	if "--u149affe" in args and local_player:  # Kontrollbilder Schleichen und Affen ärgern
		schleichen.posen()
	if "--sprechblasen" in args and local_player and funktionen:
		funktionen.sprechblasen.posen()
	if "--u121" in args and local_player and haus and forst:  # Update 121: Kontrollbilder Haus, Möbel, Forst, Holz-Güte
		haus.posen()
		forst.posen()
	if "--u121check" in args and haus:
		await haus.check()
	if ("--u125" in args or "--orte7" in args) and local_player and funktionen:  # Update 125: Kontrollbilder Museum, Taverne, Garten, Baumhaus, Kapi-Stall, Fotos
		funktionen.posen()
	for a132 in args:  # Update 132: Kontrollbilder Natur-Ecke, Wiesen, Fotomodus, Zonen-Leute (--natur=wiese,leute nur diese)
		if not a132.begins_with("--natur") or not local_player or not funktionen:
			continue
		for m132 in [funktionen.natur, funktionen.zonenleute, funktionen.fotos]:
			m132.posen()
		if "=" in a132:
			var nur := a132.get_slice("=", 1).split(",")
			shot_posen = shot_posen.filter(func(po): return Array(nur).any(func(x): return str(po[0]).begins_with(x)))
	for a_spass in args:  # Kontrollbilder: --spass=wetterwette,brunnen,duell,flohmarkt,musikanten,messen
		if a_spass.begins_with("--spass=") and local_player and funktionen:
			funktionen.posen_spass(a_spass.trim_prefix("--spass=").split(","))
	for a_af in args:  # Update 163: --u163 oder --u163=theater
		if a_af.begins_with("--u163") and local_player and funktionen:
			funktionen.posen_affen(a_af.trim_prefix("--u163").trim_prefix("="))
	if "--u125check" in args and funktionen:
		await funktionen.check()
	if "--winter" in args and local_player and draussen:  # Update 166
		draussen.insel.posen()
	for ar in args:  # Update 160: --wald=tore|film|ausguck|mega|riesen|rast|wetter
		if ar.begins_with("--wald=") and local_player:
			draussen.wald.posen(ar.substr(7))
	for a_rd in args:  # Update 181: --runden oder --runden=rad,camp
		if a_rd.begins_with("--runden") and local_player and draussen:
			draussen.insel.runde.chor.posen(a_rd.trim_prefix("--runden").trim_prefix("=").split(",", false))
	for a_eck in args:  # Update 160: --ecken oder --ecken=tuer,echo
		if a_eck.begins_with("--ecken") and local_player and draussen:
			draussen.ecken.posen(a_eck.trim_prefix("--ecken").trim_prefix("=").split(",", false))
	for a_neu in args:  # Update 168: --waldneu oder --waldneu=ringe,spur
		if a_neu.begins_with("--waldneu") and local_player and draussen:
			draussen.neu.posen(a_neu.trim_prefix("--waldneu").trim_prefix("=").split(",", false))
	for a_wb in args:  # Runde 209: --wegblick oder --wegblick=21,25 oder --wegblick=weg,12
		if a_wb.begins_with("--wegblick") and local_player and draussen:
			draussen.blick.posen(a_wb.trim_prefix("--wegblick").trim_prefix("=").split(",", false))
	if "--himmel" in args and local_player and draussen:
		draussen.himmel.posen()
	for a_mom in args:  # Update 165: --grossmomente oder --grossmomente=affe,winzig
		if a_mom.begins_with("--grossmomente") and local_player and grossmomente:
			grossmomente.posen(a_mom.trim_prefix("--grossmomente").trim_prefix("=").split(",", false))
	for a_vb in args:  # Update 171: --verb oder --verb=dorf,wurzel
		if a_vb.begins_with("--verb") and local_player and draussen:
			draussen.verborgen.posen(a_vb.trim_prefix("--verb").trim_prefix("=").split(",", false))
	if ("--spaet" in args or " --letzte" in " " + " ".join(args)) and local_player and draussen:  # Update 149
		draussen.spaet.posen()
	if "--nestbild" in args and local_player and draussen:
		draussen.spaet.nest.posen()
		draussen.spaet.schleife.posen()
	if "--megawelt" in " ".join(args) and local_player and draussen:  # megawelt186
		draussen.megawelt.posen()
	if "--u122" in args and local_player and draussen:  # Update 122: Kontrollbilder draußen
		draussen.posen()
	if "--schildinsel" in args and local_player and draussen:  # Update 172
		draussen.schildinsel.posen()
	if "--bahn" in args and local_player and draussen:  # Update 172
		draussen.bahn.posen()
	if "--bahncheck" in args and draussen:
		await draussen.bahn.check()
	if "--u122check" in args and draussen:
		await draussen.check()
	if "--u110check" in args and affen:
		await affen.check()
	if "--u114" in args and local_player and campleben:  # Update 114: Kontrollbilder Camp-Leben
		campleben.posen(shot_posen)
	if "--figuren" in args and local_player:  # Figuren-Baukasten: alle Baukasten-Figuren nebeneinander, Spielgröße und Spiel-Kacheln
		shot_posen.append(["figuren", func(): _figuren_reihe(13.0, -0.12)])
		shot_posen.append(["figuren_nah", func(): _figuren_reihe(4.5, -0.15, 1.5)])
		shot_posen.append(["figuren_ronny", func(): _figuren_reihe(4.0, -0.15, 13.5)])
	if "--u114check" in args and campleben:
		await get_tree().create_timer(12.0).timeout
		for z in campleben.pruef():
			print("U114CHECK ", z[0], " ", z[1], " steckt in ", z[2].get_path(), " ", z[2].global_position)
		print("U114CHECK fertig")
	if "--u106" in args and local_player and helfer2 and helfer2.node:  # Update 106: Kontrollbilder Helfer aufräumen
		var wn: Node3D = helfer2.node
		shot_posen.append(["werkplatz", func():
			day_time = 0.5
			_hw_ensure(4)
			await get_tree().create_timer(1.0).timeout
			for k in mini(2, workers.size()):  # zwei Helfer sägen
				workers[k].slot = k
				workers[k].state = 11
				workers[k].pos = helfer2._wp(helfer2.SAEGE_SLOT[k])
				workers[k].t = -999.0
			helfer2.stapel = 9
			helfer2._stapel_zeigen()
			await get_tree().create_timer(0.6).timeout
			_pose(wn.global_transform * Vector3(1.2, 0.5, 5.5), wn.global_transform * Vector3(1.0, 0.8, 0), -0.12)])
		shot_posen.append(["tragen", func():
			if workers.size() > 2:
				workers[2].slot = 0
				workers[2].state = 12
				workers[2].pos = helfer2._wp(Vector3(1.4, 0, 1.6))
			await get_tree().create_timer(0.4).timeout
			_pose(wn.global_transform * Vector3(4.5, 0.5, 3.5), wn.global_transform * Vector3(1.5, 0.8, 0.5), -0.1)])
		shot_posen.append(["gesichter", func():  # alle Helfer-Arten mit den vier Launen (froh, ok, müde, grummelig)
			var zu106: Vector3 = wn.global_transform.basis * Vector3(0, 0, 1)
			for k in 7:
				var f106 := _make_helper(k)
				add_child(f106)
				f106.global_position = wn.global_transform * Vector3(-2.5 + k * 1.3, 0, 4.0)
				f106.rotation.y = atan2(zu106.x, zu106.z)
				helfer2.gesicht(f106, k, helfer2.LAUNEN[k % 4])
			_pose(wn.global_transform * Vector3(1.4, 0.6, 8.5), wn.global_transform * Vector3(1.4, 1.0, 4.0), -0.05)])
		shot_posen.append(["bewerber_bank", func():  # Helfer-Plan: Bewerber warten an der Bank am Lagerfeuer
			prog.bew = [{"k": 3, "n": "Ole", "tr": "stark", "gold": false}, {"k": 4, "n": "Ronja", "tr": "flink", "gold": false}, {"k": 2, "n": "Kiki", "tr": "fleissig", "gold": true}]
			await get_tree().create_timer(8.0).timeout  # neue Bewerber laufen erst ins Camp
			var bk: Node3D = hmarkt.bank
			_pose(bk.global_transform * Vector3(0, 0.5, -5.5), bk.global_transform * Vector3(0, 0.9, 0), -0.05)])
	if "--u120" in args and local_player and berufe and berufe.bschule:  # Update 120: Kontrollbilder Berufe + Erkundung
		berufe.posen(shot_posen)
	if "--u120check" in args and berufe:
		await berufe.check()
	if "--fahrerbild" in args and local_player and berufe:
		berufe.fahrer.posen()
	if "--fahrercheck" in args and berufe:  # Runde 204: steht etwas auf dem Weg vom Laster?
		await berufe.fahrer.check()
	if "--u106check" in args and helfer2:
		await get_tree().create_timer(10.0).timeout
		for z in helfer2.pruef():
			print("U106CHECK ", z.get_path(), " ", z.global_position)
		for z in sitze.pruef():  # Helfer-Plan: Sitze an den Arbeitsorten
			print("U106CHECK ", z)
		for z in stationen._treffer(hmarkt.bank, find_children("*", "MeshInstance3D", true, false), hmarkt.BANK_PLATZ):  # Bewerber-Bank am Feuer
			print("U106CHECK bank in ", z.get_path())
		for i in helfer2.SAEGE_SLOT.size() + helfer2.STAPEL_SLOT.size():
			var sp: Vector3 = helfer2._wp((helfer2.SAEGE_SLOT + helfer2.STAPEL_SLOT)[i]) + Vector3(0, 0.9, 0)
			for z in find_children("*", "MeshInstance3D", true, false):
				var mi: MeshInstance3D = z
				var drin := false
				for v in worker_vis:
					drin = drin or v.node.is_ancestor_of(mi)
				if mi.mesh and not drin and not helfer2.node.is_ancestor_of(mi) and (mi.global_transform * mi.get_aabb()).has_point(sp) and mi.get_aabb().size.length() < 60.0:
					print("U106CHECK slot %d in %s" % [i, mi.get_path()])
		print("U106CHECK platz ", helfer2.node.global_position, " markt ", station_nodes.huette.global_position, " bank ", hmarkt.bank.global_position)
		print("U106CHECK done")
	frage.posen()
	if "--startbild" in args and local_player and tutor:
		tutor.start_posen()
	if "--u108tut" in args and local_player and tutor:  # Update 108: Kontrollbilder Tutorial
		for p108 in tutor.posen():
			shot_posen.append(p108)
	if "--u108check" in args and tutor:
		await get_tree().create_timer(10.0).timeout
		for z in tutor.pruef():
			print("U108CHECK ", z.get_path(), " ", z.global_position)
		print("U108CHECK platz ", tutor.pult.global_position, " feuer ", FIRE_POS)
	if "--u107gui" in args and local_player and guistil and minikarte:  # Update 107: Kontrollbilder Holz-Stil-Fenster + Minikarte
		var vor107 := func(sp: Vector3) -> Vector3:
			return lplan.vor(sp, 7.5)
		var fenster107 := func(k: String) -> void:
			open_overlay("")
			if station_pos.has(k):
				_pose(vor107.call(station_pos[k]), station_pos[k] + Vector3(0, 1.5, 0), -0.05)
			await get_tree().create_timer(0.4).timeout
			open_overlay(k)
			await get_tree().create_timer(0.8).timeout
		shot_posen.append(["gui_fabrik", func():
			money = 5.0e5
			fab_open = true
			fab_lvl = [4, 2, 1, 0, 1]
			fab_helper = [true, false, false, false, false]
			fab_power = 1
			fab.in[0] = 14
			fab.brett[0] = 9
			fab.trocken[0] = 3
			fab_view = _fab_data()
			fab_view.rate = {"Geld": 1840.0, "Bretter": 22.0}
			open_overlay("")
			_pose(FAB_POS + Vector3(-18, 1.5, 4), FAB_POS + Vector3(0, 2, 0), -0.05)
			await get_tree().create_timer(0.4).timeout
			open_overlay("fabrik")
			await get_tree().create_timer(0.8).timeout])
		for k107 in ["truhe", "portal", "huette", "schreinerei", "hafen", "tagebuch", "einstellungen"]:
			shot_posen.append(["gui_" + k107, func(): await fenster107.call(k107)])
		shot_posen.append(["gui_minikarte", func():
			open_overlay("")
			cfg.minikarte = true
			cfg.minikarte_gr = 1.0
			_pose(_flat(FIRE_POS) + Vector3(6, 1.5, 10), _flat(FIRE_POS) + Vector3(0, 1, -10), -0.1)
			await get_tree().create_timer(0.6).timeout])
		shot_posen.append(["gui_minikarte_gross", func():
			cfg.minikarte_gr = 1.5
			var wald: Vector3 = _at_q(0.6, (ZR[1] + ZR[2]) * 0.5)
			_pose(wald + Vector3(0, 1.5, 0), wald + Vector3(10, 1, 0), -0.1)
			await get_tree().create_timer(0.8).timeout])
		shot_posen.append(["gui_weltkarte", func():
			cfg.minikarte_gr = 1.0
			open_overlay("weltkarte")
			await get_tree().create_timer(0.6).timeout])
	if "--u128" in args and local_player and karte:  # Update 128: Kontrollbilder der neuen Weltkarte
		for zz in [1.0, 3.0, 8.0, 22.0]:
			shot_posen.append(["karte_z%d" % int(zz), func():
				open_overlay("weltkarte")
				karte.zoom = zz
				karte.fokus = Vector2(CENTER.x, CENTER.z) if zz > 2.0 else karte.fokus
				karte.blatt.queue_redraw()
				await get_tree().create_timer(1.0).timeout])
	if "--u112" in args and local_player and laster and rangtafel and rangtafel.node:  # Update 106: Kontrollbilder
		var rt: Node3D = rangtafel.node
		var ln: Node3D = laster.node
		shot_posen.append(["radio", func():
			juke.radio_file = "Holzfaeller-Hits.mp3"
			var lk: Vector3 = _flat(RADIO_POS - CENTER).normalized()
			_pose(RADIO_POS + lk * 4.5 + Vector3(0, 0.5, 0), RADIO_POS + Vector3(0, 1.0, 0), -0.15)])
		shot_posen.append(["rangliste", func():
			juke.radio_file = ""
			stats = {str(local_player.player_name): {"holz": 3800, "geld": 2.4e6, "baeume": 412, "gross": 38.0}, "Lena": {"holz": 4100, "geld": 1.9e6, "baeume": 380, "gross": 52.5},
				"Tom": {"holz": 900, "geld": 2.1e5, "baeume": 90, "gross": 14.0}, "Freund": {"holz": 120, "geld": 9800.0, "baeume": 12, "gross": 7.0}}
			prog.rek = {"combo": [37, "Lena"], "domino": [5, "Tom"], "verkauf": [12800.0, "Lena"]}
			prog.erf = ["baum1", "baum100", "baum1k", "boss1", "zone3", "zone6", "mio", "blatt", "buch10", "team", "kapi", "basis3", "mega"]
			rangtafel.auffrischen()
			_pose(rt.global_transform * (rangtafel.REGAL + Vector3(0, 0.9, -4.5)), rt.global_transform * (rangtafel.REGAL + Vector3(-0.6, 2.2, 0)), 0.0)])
		shot_posen.append(["pokale", func(): _pose(rt.global_transform * (rangtafel.REGAL + Vector3(0, 0.6, -2.6)), rt.global_transform * (rangtafel.REGAL + Vector3(0, 1.1, 0)), -0.1)])
		shot_posen.append(["tafel_regal", func(): _pose(rt.global_transform * Vector3(-0.5, 0.5, -11.0), rt.global_transform * Vector3(-0.5, 1.8, 0), 0.0)])
		shot_posen.append(["laster", func():
			laster.ladung_fx(30, 0)
			_pose(ln.global_transform * Vector3(-6.5, 0.5, -6.5), ln.global_transform * Vector3(0, 1.5, 0), -0.1)])
		shot_posen.append(["laster_hinten", func(): _pose(ln.global_transform * Vector3(2.5, 1.5, 9.0), ln.global_transform * Vector3(0, 1.8, 1.5), -0.2)])
		shot_posen.append(["laster_fahren", func():
			if local_player.first_person:
				local_player.toggle_view()
			laster.ladung_fx(40, 0)
			laster.besetzt(multiplayer.get_unique_id(), 0)
			local_player.yaw = ln.rotation.y
			await get_tree().create_timer(0.6).timeout])
	if "--u112check" in args and laster and rangtafel:
		await get_tree().create_timer(12.0).timeout
		for z in rangtafel.pruef():
			print("U112CHECK tafel ", z.get_path(), " ", z.global_position)
		for z in laster.pruef():
			print("U112CHECK laster ", z.get_path(), " ", z.global_position)
		print("U112CHECK platz tafel ", rangtafel.node.global_position, " laster ", laster.node.global_position, " hof ", holzhof.node.global_position)
	if "--u115" in args and local_player and welt6 and welt6.spiel.windrad:  # Update 115: Kontrollbilder Welt-Sachen groß
		var w6 = welt6
		var vor6 := func(n: Node3D, ab: float, h: float) -> Vector3:
			return n.global_transform * Vector3(0.6, 0.5, -ab) + Vector3(0, h, 0)
		shot_posen.append(["kisten", func():
			var p0: Vector3 = _flat(SPAWN) + Vector3(-60, 0, -95)
			for r in 4:
				w6.kisten.kiste_neu(900 + r, p0 + Vector3(r * 1.6 - 2.4, 0, 0), r, r >= 2, 0.0, 0.0)
			_pose(p0 + Vector3(0, 0.5, -4.5), p0 + Vector3(0, 0.3, 0), -0.25)])
		shot_posen.append(["kiste_auf", func():
			w6.kisten.hebel_fx(903, 1)
			await get_tree().create_timer(1.3).timeout
			w6.kisten.auf_fx(903, 1, w6.kisten.beute_fuer(3))
			await get_tree().create_timer(0.55).timeout])
		shot_posen.append(["ritz_baum", func():
			var tp: Vector3 = _flat(SPAWN) + Vector3(-60, 0, -95)
			var ids := _trees_near(tp, 30.0)
			if not ids.is_empty():
				var i: int = ids[0]
				var zu: Vector3 = _flat(SPAWN) - tree_pos(i)
				var yaw := atan2(zu.x, zu.z)
				holz2.ritz_neu(i, [str(local_player.player_name), yaw, "Lena"])
				var d := Vector3(sin(yaw), 0, cos(yaw))
				_pose(tree_pos(i) + d * (tree_r(i) + 2.2) + Vector3(0, 0.5, 0), tree_pos(i) + Vector3(0, 1.4, 0), 0.0)])
		shot_posen.append(["ritz_tafel", func():
			w6.d()["sammlung"] = [[["Adrian"], 2, "2026-12-01"], [["Adrian", "Lena"], 3, "2026-12-03"], [["Max", "Tom", "Lena"], 4, "2026-12-05"], [["Tom"], 1, "2026-12-07"], [["Lena", "Max"], 5, "2026-12-09"]]
			w6.d()["ritz_n"] = 5
			var tf: Node3D = w6.ritz.tafel
			await get_tree().create_timer(0.9).timeout
			_pose(vor6.call(tf, 5.5, 0.0), tf.global_position + Vector3(0, 1.8, 0), 0.0)])
		shot_posen.append(["windrad", func():
			welt3.boe_start(welt3.wind_dir)
			var wr: Node3D = w6.spiel.windrad
			_pose(wr.global_position + Vector3(9, 0.5, 9), wr.global_position + Vector3(0, 4.5, 0), 0.25)
			await get_tree().create_timer(0.8).timeout])
		shot_posen.append(["waschbach", func():
			w6.spiel.set_dreck(local_player.peer_id, 1.0)
			var bh: Node3D = w6.spiel.bach
			if local_player.first_person:
				local_player.toggle_view()
			_pose(bh.global_transform * Vector3(0.0, 0.5, -1.0), bh.global_position + Vector3(0, 0.2, 2.0), -0.2)])
		shot_posen.append(["laub_matsch", func():
			var lpp: Vector3 = _flat(SPAWN) + Vector3(-60, 0, -95)
			w6.spiel.dreck = 1.0
			w6.spiel.spur_rest = 26
			w6.spiel.blaetter(lpp + Vector3(0, 0.3, -3), Vector3(0, 7.5, 0), 60, 2.6)
			_pose(lpp + Vector3(0, 0.5, 2.0), lpp + Vector3(0, 0.5, -3), -0.1)
			await get_tree().create_timer(0.3).timeout])
		shot_posen.append(["erzfels", func():
			var fp := Vector3.INF
			for x in range(-20, 20):
				for z in range(-20, 20):
					var q: Vector3 = w6.hacke.fels_pos(Vector2i(x, z))
					if q != Vector3.INF and (fp == Vector3.INF or _flat(q).distance_to(CENTER) < _flat(fp).distance_to(CENTER)):
						fp = q
			if fp != Vector3.INF:
				_pose(fp + Vector3(3.5, 0.5, 3.5), fp + Vector3(0, 0.6, 0), -0.2)
				await get_tree().create_timer(1.8).timeout])
		shot_posen.append(["erzbank", func():
			var bk: Node3D = w6.hacke.bank
			if not local_player.first_person:
				local_player.toggle_view()
			_pose(vor6.call(bk, 4.5, 0.0), bk.global_position + Vector3(0, 1.0, 0), -0.15)
			await get_tree().create_timer(0.4).timeout
			open_overlay("hacke")
			await get_tree().create_timer(0.8).timeout])
		shot_posen.append(["baustelle", func():
			open_overlay("")
			var typ := -1
			for i in PIECES.size():
				if PIECES[i].name == "Ausguck":
					typ = i
			var bp: Vector3 = CENTER + Vector3(-12, 0, -22)
			w6.d()["bau"] = {"99": [typ, bp.x, 0.0, bp.z, 0.0, 22]}
			await get_tree().create_timer(0.6).timeout
			_pose(bp + Vector3(6, 0.5, 6), bp + Vector3(0, 1.8, 0), 0.0)])
		shot_posen.append(["feuer_orte", func():
			var kt: Node3D = w6.orte.dinge.karte
			_pose(kt.global_position + (kt.global_position - FIRE_POS).normalized() * 5.0 + Vector3(0, 0.5, 0), kt.global_position + Vector3(0, 1.0, 0), -0.3)])
		shot_posen.append(["pult", func():
			var pu: Node3D = w6.orte.dinge.pult
			_pose(vor6.call(pu, 3.0, 0.0), pu.global_position + Vector3(0, 1.2, 0), -0.2)])
		shot_posen.append(["brett", func():
			var br: Node3D = w6.orte.dinge.brett
			_pose(vor6.call(br, 4.5, 0.0), br.global_position + Vector3(0, 1.6, 0), 0.0)])
	if "--u115check" in args and welt6:
		await get_tree().create_timer(14.0).timeout
		for z in welt6.pruef():
			print("U115CHECK ", z[0], " steckt in ", z[1].get_path(), " ", z[1].global_position)
		for n in [welt6.spiel.windrad, welt6.spiel.bach, welt6.ritz.tafel, welt6.hacke.bank] + welt6.orte.dinge.values():
			if n:
				print("U115CHECK platz ", n.name, " ", n.global_position)
		print("U115CHECK fertig")
	if "--u124" in args and local_player and industrie:  # C-Liste: Kontrollbilder Fabrik-Kette, Mühle, Werkbank
		industrie.posen()
	if "--u124check" in args and industrie:
		await industrie.check()
	if "--u126" in args and local_player and stoerer:  # C7: Kontrollbilder Störenfriede, Totems, Glücksrad, Auktion, Würfeltisch
		stoerer.posen()
		totems.posen()
		spiel.posen()
	if "--u126check" in args and totems:
		await get_tree().create_timer(11.0).timeout
		for z in totems.pruef() + spiel.pruef():
			print("U126CHECK ", z[0], " ", z[1].get_path(), " ", z[1].global_position)
		for i in totems.pos.size():
			print("U126CHECK totem ", i, " ", totems.pos[i], " zone ", zone_at(totems.pos[i]), " pfad ", _on_trail(totems.pos[i], 3.0))
		print("U126CHECK fertig")
	if "--u123" in args and local_player and bauwerk:  # C-Liste: Kontrollbilder Turm, Wettbewerb, Skulpturen-Park
		bauwerk.posen()
	if "--u123check" in args and bauwerk:
		await bauwerk.check()
	if "--u127" in args and local_player and zonen:  # Update 127: Kontrollbilder spaete Zonen
		var blick127 := {"schlucht": [Vector3(-8, 4.6, 0), Vector3(8, 3, 0)], "mangrove": [Vector3(0, 0.6, 9.5), Vector3(0, 0.5, 0)],
			"pilze": [Vector3(-1.5, 0.6, -2.5), Vector3(7, 3, 3)], "nebel": [Vector3(0, 0.6, 3.5), Vector3(0, 2.5, 8)], "kristall": [Vector3(0, 0.6, 5.5), Vector3(0, 1.5, 0)]}
		for art in blick127:
			var s127: Array = zonen.ort_von(art)
			if s127.is_empty():
				print("U127 kein Ort fuer ", art)
				continue
			var b127 := Basis(Vector3.UP, float(s127[2]))
			var von: Vector3 = s127[0] + b127 * blick127[art][0]
			var nach: Vector3 = s127[0] + b127 * blick127[art][1]
			shot_posen.append(["zone_" + art, func():
				_pose(von, nach, -0.1)
				await get_tree().create_timer(2.5).timeout])
	if "--u127check" in args and zonen:
		await get_tree().create_timer(10.0).timeout
		var n127: Dictionary = zonen.zaehl_orte(true)
		print("U127CHECK orte ", n127, " tore ", draussen.wald.pruef_tore())
	if "--u105check" in args and holzhof:
		await get_tree().create_timer(10.0).timeout
		for z in holzhof.pruef():
			print("U105CHECK ", z.get_path(), " ", z.global_position)
		print("U105CHECK platz ", holzhof.node.global_position, " muehle ", station_pos.muehle)
	if "--u161" in args and local_player:  # Update 161: Freundes-Platz, Streiche, Rückblick
		funktionen.team.posen()
	if "--u158hud" in args and local_player:  # Update 158: Ziel-Karte und Meldungen in jeder Lage
		hud2.quests.posen(shot_posen)
	if "--u148" in args and local_player:  # Update 148: Umriss, Bewerber, Laternen, alte Kamera
		shot_posen.append(["u148_stamm", func():
			_pose(CENTER + Vector3(6, 0.5, 6), CENTER + Vector3(0, 1.0, 0), 0.0)
			carry_z[_my_id()] = PackedByteArray([1])
			carry[_my_id()] = 3])
		shot_posen.append(["u148_glueck", func():
			gh.karten_start()])
		shot_posen.append(["u148_glueck_rucksack", func():
			open_overlay("")
			await get_tree().create_timer(1.0).timeout
			hotbar.waehlen(maxi(2, hotbar.platz_von("glueck")))])
		shot_posen.append(["u148_leiste", func():
			_pose(FIRE_POS + Vector3(0, 0.3, 11), FIRE_POS + Vector3(0, 1.5, 0), -0.05)
			weapon_level = 1
			for k in ["kokos", "zigarre", "pilz", "trank_kraft", "banane", "joint"]:
				_give(1, k, 3)
			for b in ["speed", "zig", "joint", "scharf", "tee"]:
				my_buffs[b] = Time.get_ticks_msec() + 200000
			hotbar.waehlen(2)
			await get_tree().create_timer(2.0).timeout
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			var bf: Control = hud2.buffs
			get_viewport().warp_mouse(bf.get_global_transform_with_canvas() * Vector2(93, 18))
			hotbar.name_bis = Time.get_ticks_msec() + 60000
			await get_tree().create_timer(1.5).timeout])
		shot_posen.append(["u148_leiste_waffe", func():
			hotbar.wahl = 1
			hotbar.name_bis = Time.get_ticks_msec() + 60000
			await get_tree().create_timer(1.5).timeout])
		shot_posen.append(["u148_sachen", func():
			hotbar.wahl = 0
			var i148 := 0
			for k in ITEMS:
				spawn_drop(900000 + i148, FIRE_POS + Vector3(-4.5 + (i148 % 10), 0, 14.0 + (i148 / 10) * 0.9), k)
				i148 += 1
			_pose(FIRE_POS + Vector3(0, 0.3, 21.5), FIRE_POS + Vector3(0, 0.0, 16.0), -0.35)])
		shot_posen.append(["u148_kreativ", func():
			kreativ.an = true
			open_overlay("kreativ")
			await get_tree().create_timer(1.0).timeout])
		shot_posen.append(["u148_rucksack", func():
			open_overlay("")
			rucksack3d.umschalten()
			await get_tree().create_timer(1.5).timeout])
		shot_posen.append(["u148_bewerber", func():
			var b148: Node3D = hmarkt.bank
			_pose(b148.global_transform * Vector3(0, 0.3, -3.6), b148.global_transform * Vector3(0, 1.0, -0.7), -0.1)])
		shot_posen.append(["u148_bewerber_rechts", func():
			var b148: Node3D = hmarkt.bank
			_pose(b148.global_transform * Vector3(0.6, 0.3, -3.4), b148.global_transform * Vector3(-1.05, 1.0, -0.7), -0.1)])
		shot_posen.append(["u148_schmiede_rand", func():
			var s148: Node3D = station_nodes.schmiede
			_pose(s148.global_transform * Vector3(0, 0.3, -9.0), s148.global_transform * Vector3(0, 1.5, 0), -0.05)])
		shot_posen.append(["u148_foto_ich", func():
			_pose(FIRE_POS + Vector3(0, 0.3, 11), FIRE_POS + Vector3(0, 1.5, 0), 0.0)
			funktionen.fotos._hoch(true)
			await get_tree().create_timer(3.0).timeout])
		shot_posen.append(["u148_foto_figur", func():
			funktionen.fotos._modus_setzen(1)
			funktionen.fotos._pose_melden(98)
			funktionen.fotos.f_abst = 2.4
			await get_tree().create_timer(2.0).timeout])
	if "--u111" in args and local_player and schmiede2 and schmiede2.st:  # Update 106: Kontrollbilder Schmiede mit den Händen + Ego-Hände
		var s106: Node3D = schmiede2.st
		shot_posen.append(["schmiede_karte", func():
			money = 5.0e6
			_pose(s106.global_transform * Vector3(2.5, 0.5, 4.9), s106.global_transform * schmiede2.P_AMBOSS, -0.5)])
		shot_posen.append(["schmiede_esse_karte", func(): _pose(s106.global_transform * Vector3(5.2, 0.5, -0.3), s106.global_transform * schmiede2.P_GLUT, -0.3)])
		shot_posen.append(["amboss_esse", func():
			local_player.position = s106.global_transform * Vector3(3.5, 0.5, 4.0)
			unlocked_zone = 6  # die große Szene gibt es nur für eine neue Axt
			tool_level = 3
			schmiede2.pose("esse", 0.3)])
		shot_posen.append(["amboss_schlag", func(): schmiede2.pose("amboss", schmiede2.ERSTER + schmiede2.TAKT + 0.03)])
		shot_posen.append(["amboss_ausholen", func(): schmiede2.pose("amboss", schmiede2.ERSTER + schmiede2.TAKT * 1.75)])
		shot_posen.append(["amboss_abschrecken", func(): schmiede2.pose("eimer", 0.9)])
		shot_posen.append(["amboss_schleifen", func(): schmiede2.pose("stein", 0.7)])
		shot_posen.append(["amboss_zeigen", func(): schmiede2.pose("zeigen", 1.2)])
		shot_posen.append(["essen", func():
			schmiede2.frei = false
			schmiede2._ende()
			_pose(CENTER + Vector3(6, 0.5, 6), CENTER + Vector3(0, 1.0, 0), 0.0)
			await get_tree().create_timer(0.3).timeout
			haende.essen("melone")
			haende.frei_t = 0.5])
		shot_posen.append(["kaufen", func():
			haende.kauf("tool")
			haende.frei_t = 0.55])
		shot_posen.append(["kaufen_ware", func(): haende.frei_t = 1.1])
		shot_posen.append(["tragen", func():
			haende.frei_t = -1.0
			haende.anim = ""
			carry[_my_id()] = 6])
	if "--looks" in args and local_player:  # Kontrollbilder Fenster-Looks
		for i in guistil.LOOKS.LOOKS.size():
			shot_posen.append(["look%d_ein" % i, func():
				cfg.look = i
				guistil.setze_look(i)
				open_overlay("einstellungen")])
			shot_posen.append(["look%d_fab" % i, func(): open_overlay("fabrik")])
	for ar in args:  # Überarbeitung Camp: Kontrollbilder je Viertel (campschau.gd)
		if ar.begins_with("--campschau=") and local_player:
			preload("res://campschau.gd").posen(self, ar.get_slice("=", 1))
		if ar.begins_with("--weltschau=") and local_player:
			preload("res://weltschau.gd").posen(self, ar.get_slice("=", 1))
		elif ar == "--camp0" and "--anfangbild" in args:
			anfang.posen(shot_posen)
		elif ar == "--camp0":
			baustellen.posen(shot_posen)
	if "--tafelbild" in args and local_player:
		holztafel.posen()
	if "--campzahl" in args:
		shot_posen.append(["campzahl", func(): preload("res://campschau.gd").zahl(self)])
	if "--pausebild" in args and local_player:  # Update 158: Pause, Name am Tor, Weltbild
		pause.posen()
	if "--lagerbild" in args and local_player and schilder:  # Update 132: Kontrollbilder neues Camp
		schilder.posen(shot_posen)
	if "--u111check" in args and schmiede2:
		await get_tree().create_timer(10.0).timeout
		for z in schmiede2.pruef():
			print("U111CHECK ", z)
		print("U111CHECK fertig schmiede ", station_pos.schmiede)
	if "--hochbild" in args and local_player:  # Kontrollbilder Zielen (interact.gd)
		preload("res://interact.gd").posen(self)
	if "--zielbild" in args and local_player:
		preload("res://interact.gd").posen_ziel(self)
	if "--zielsonde" in args:  # Zielen und [E]: gewinnt, was man anschaut? (campcheck.gd)
		await get_tree().create_timer(17.0).timeout
		await preload("res://campcheck.gd").ziele(self)
		get_tree().quit()
	if "--bauteilbilder" in args:
		await preload("res://bauteilbild.gd").new().los(self)
		get_tree().quit()
	if "--schriftcheck" in args and schrift:  # Update 147: alle Schilder als Bilderbogen
		get_viewport().disable_3d = true  # sonst dauern die 17 s Spielzeit ohne Grafikkarte über 10 Minuten
		await get_tree().create_timer(17.0).timeout
		await schrift.bogen()
		get_tree().quit()
	if "--u109check" in args:  # Update 109: alle Camp-Dinge paarweise (campcheck.gd)
		if "--ausbauvoll" in args:
			ausbau.voll()
		await get_tree().create_timer(17.0).timeout  # Update 113: nach allen Platz-Suchen (letzte bei 15.5 s)
		if campwege.nodes.is_empty():
			campwege._bauen()  # headless baut die Wege sonst nicht
		viertel.laternen_neu()
		viertel._roden()
		var z109: Array = await preload("res://campcheck.gd").pruef(self)
		for z in z109:
			print("U109CHECK ", z)
		print("U109CHECK ende ", z109.size() - 1, " Treffer, ohne Weg: ", campwege.ohne_weg)
		print("U109CHECK laternen an Wegen ", viertel.laternen_weg.size(), " am Platz ", campwege.platz_laternen().size())
		get_tree().quit()
	if "--u104check" in args and regal:
		await get_tree().create_timer(8.0).timeout
		for z in regal.pruef():
			print("U104CHECK ", z.get_path(), " ", z.global_position)
		print("U104CHECK platz ", regal.node.global_position)
	if "--u103" in args and local_player and werkbank2 and werkbank2.st:  # Update 103: Kontrollbilder Werkbank
		var wb: Node3D = werkbank2.st
		shot_posen.append(["wb_vorne", func(): _pose(wb.global_transform * Vector3(0.8, 0.5, -4.2), wb.global_transform * Vector3(0, 1.4, 0), -0.15)])
		shot_posen.append(["wb_fertig", func():
			prog.wb_proj = [4, 4, 4]
			await get_tree().create_timer(0.7).timeout
			_pose(wb.global_transform * Vector3(-0.5, 0.5, -5.5), wb.global_transform * Vector3(0, 1.8, 0), -0.05)])
	if "--u103check" in args and werkbank2:
		await get_tree().create_timer(5.0).timeout
		for z in werkbank2.pruef():
			print("U103CHECK ", z.get_path(), " ", z.global_position)
		print("U103CHECK ende")
	if "--vorherbild" in args and local_player:
		funktionen.campmitte.vorherbild()
	if "--campmitte" in args and local_player:  # Update 159
		funktionen.campmitte.posen()
	if "--u132" in args and local_player and meinbaum:  # Update 132: Kontrollbilder Zauberbaum (Frucht / Blüte / Knospe)
		var mb132 := func() -> Node3D:
			for b in meinbaum.baeume:
				if b.name == str(local_player.player_name):
					return b.node
			return meinbaum.baeume[0].node
		shot_posen.append(["baum", func():
			prog.upg = {"schaerfe": 12, "tempo": 4, "kritkraft": 2, "taschen": 9, "doppelt": 3, "preis": 20, "laufen": 2, "fruchtzeit": 1, "xp": 4}
			prog.upg_von = {str(local_player.player_name): prog.upg.duplicate(), "Freund": {"schaerfe": 3, "preis": 2}}
			await get_tree().create_timer(1.2).timeout
			var n: Node3D = mb132.call()
			print("U132POSE baum ", n.global_position, " waldbaum nah: ", _tree_near(n.global_position, 3.8))
			_pose(n.global_transform * Vector3(2.5, 0.5, -7.5), n.global_transform * Vector3(0, 3.4, 0), 0.16)])
		shot_posen.append(["nah", func():
			var n: Node3D = mb132.call()
			_pose(n.global_transform * Vector3(-1.2, 0.5, -3.6), n.global_transform * Vector3(-1.3, 2.4, 0), 0.08)])
		shot_posen.append(["oben", func():
			var n: Node3D = mb132.call()
			_pose(n.global_transform * Vector3(0.8, 2.6, -4.2), n.global_transform * Vector3(0.6, 4.3, 0), 0.0)])
		shot_posen.append(["seite", func():
			var n: Node3D = mb132.call()
			_pose(n.global_transform * Vector3(-7.0, 0.5, -5.5), n.global_transform * Vector3(0, 3.4, 0), 0.14)])
		shot_posen.append(["kauf", func():
			var m132: Dictionary = prog.upg_von[str(local_player.player_name)]
			m132["taschen"] = 10
			m132["zinsen"] = 1
			prog.upg_von = prog.upg_von.duplicate(true)
			var n: Node3D = mb132.call()
			_pose(n.global_transform * Vector3(0.6, 0.5, -8.5), n.global_transform * Vector3(0, 3.4, 0), 0.16)])
		shot_posen.append(["talent", func():
			var tb: Node3D = tbaum.node
			tb.visible = true  # nur fürs Bild: der Talent-Baum steht seit Update 105 nicht mehr in der Welt
			blades = 60
			talents = {"axt": 8, "krit": 3, "gold": 1, "start": 4, "rucksack": 5}
			tbaum.auffrischen()
			_pose(tb.global_transform * Vector3(0.8, 0.5, -8.0), tb.global_transform * Vector3(0, 3.2, 0), 0.14)])
	if "--u102" in args and local_player and meinbaum:  # Update 102: Kontrollbild eigene Upgrade-Bäume
		shot_posen.append(["hain", func():
			var nm: String = str(local_player.player_name)
			prog.upg_von = {nm: {"schaerfe": 12, "tempo": 4, "taschen": 9, "preis": 20, "magnetplus": 3}, "Freund": {"schaerfe": 3, "preis": 2}}
			await get_tree().create_timer(0.8).timeout
			var b0: Node3D = meinbaum.baeume[0].node
			_pose(b0.global_transform * Vector3(1.5, 0.5, -6.0), b0.global_transform * Vector3(0, 2.5, 0), 0.12)])
		shot_posen.append(["ast", func():
			var a0: Node3D = meinbaum.baeume[0].aeste[2]
			_pose(a0.global_position + (a0.global_position - meinbaum.baeume[0].node.global_position).normalized() * 2.0 - Vector3(0, 1.6, 0), a0.global_position, -0.1)])
		shot_posen.append(["hain2", func():
			var b0: Node3D = meinbaum.baeume[0].node
			_pose(b0.global_transform * Vector3(0.5, 0.5, -4.2), b0.global_transform * Vector3(0, 2.6, 0), 0.3)])
	if "--u102check" in args and meinbaum:
		await get_tree().create_timer(7.8).timeout
		for z in meinbaum.pruef():
			print("U102CHECK ", z.get_path(), " ", z.global_position)
		for t in meinbaum.baeume:
			print("U102CHECK platz ", t.node.global_position, " ", t.name, " | ", t.schild.text.replace("\n", " "), " sig=", meinbaum.sig.length())
	if "--u101" in args and local_player and juwelen:  # Update 101: Kontrollbilder Juwelen umstecken
		shot_posen.append(["juwel", func():
			prog.rune = {"blitz": 2, "gier": 1, "wind": 3, "schatz": 1}
			local_player.shown_rune = "-"
			await get_tree().create_timer(0.3).timeout
			juwelen.umschalten()
			await get_tree().create_timer(0.6).timeout])
		shot_posen.append(["tausch", func():
			juwelen.tauschen(0, 2)
			juwelen._bauen_neu()])
	if "--u100check" in args and tbaum and tbaum.node and tbaum.node.visible:
		await get_tree().create_timer(3.8).timeout
		for z in tbaum.pruef():
			print("U100CHECK ", z.get_path(), " ", z.global_position)
		print("U100CHECK platz ", tbaum.node.global_position, " altar ", station_pos.altar)
	if "--u99" in args and local_player and stationen and stationen.hut:  # Update 99: Kontrollbilder Baumeister-Hütte (mit --snap-Lauf)
		var h99: Node3D = stationen.hut
		shot_posen.append(["innen", func(): _pose(h99.global_transform * Vector3(0, 0.5, -2.2), h99.global_transform * Vector3(0, 1.0, 1.5), -0.25)])
		shot_posen.append(["aussen", func(): _pose(h99.global_transform * Vector3(2.5, 0.5, -11.0), h99.global_transform * Vector3(0, 1.0, 1.5), -0.05)])
		shot_posen.append(["deko", func():
			stationen.migrieren()
			prog.st_lvl["schmiede"] = 5
			stationen.sig = ""
			await get_tree().create_timer(0.6).timeout
			var d99: Node3D = stationen.tische["schmiede"].deko
			_pose(d99.global_transform * Vector3(-0.5, 0.5, -7.5), d99.global_transform * Vector3(-0.5, 1.5, 0), -0.05)])
	if "--u95check" in args and stationen:
		await get_tree().create_timer(4.0).timeout
		for z in stationen.pruef():
			print("U95CHECK ", z)
		print("U95CHECK ende")
	for ar in args:  # Update 93: Kontrollbild Fließband: --u93=band|lager
		if ar.begins_with("--u93=") and local_player and foerder:
			var was93 := ar.substr(6)
			await get_tree().create_timer(0.6).timeout
			var m93: Vector3 = _flat(station_pos.muehle)
			var t93: Vector3 = m93 + Vector3(-20, 0, -6)
			var tid93 := next_piece
			add_piece(tid93, foerder.trichter_t(), t93, PI * 0.5)
			foerder.band_neu(900, t93 + Vector3(-0.0, 0, 0), m93 + Vector3(-6, 0, -6))
			var l93: Vector3 = m93 + Vector3(-20, 0, 10)
			add_piece(next_piece, foerder.lager_t(), l93, 0.0)
			if was93 == "lager":
				foerder.band_neu(901, t93 + Vector3(0, 0, 2.0), l93 + Vector3(0, 0, -3.5))
			var lst93 := []
			for i in 30:
				lst93.append([1 + i % 4, 10.0])
			foerder.einfuellen(tid93, lst93)
	for ar in args:  # Update 92: Kontrollbild Holz-Kleinkram: --u92=turm|karre|riese|ritz
		if ar.begins_with("--u92=") and local_player and holz2:
			var was := ar.substr(6)
			await get_tree().create_timer(0.6).timeout
			var tp: Vector3 = holz2.turm_pos()
			if was == "turm":
				var t := []
				for i in 15:
					t.append([1 + i % 4, 10.0])
				prog.turm = t
				prog.turm_rek = 23
				prog.turm_rek_von = "Adrian"
				holz2._turm_senden()
				local_player.position = tp + Vector3(-2.0, 1.0, -8.0)
				local_player.yaw = atan2(2.0, 8.0) + PI
				local_player.pitch = 0.15
				if not local_player.first_person:
					local_player.toggle_view()
			elif was == "karre":
				local_player.position = holz2.stand_pos() + Vector3(0, 1.0, 3.0)
				local_player.yaw = 0.0
				await get_tree().create_timer(0.5).timeout
				holz2.karre_liste[1] = [[1, 10.0], [2, 10.0], [3, 10.0], [1, 10.0], [4, 10.0], [2, 10.0]]
				holz2.karren[1].push = true
				holz2._karre_senden(1)
				local_player.yaw = PI * 0.75
				local_player.pitch = -0.35
			elif was == "karre2":
				local_player.position = holz2.stand_pos() + Vector3(-3.5, 1.0, 3.5)
				await get_tree().create_timer(0.5).timeout
				holz2.karre_liste[1] = [[1, 10.0], [2, 10.0], [3, 10.0], [1, 10.0], [4, 10.0], [2, 10.0]]
				holz2._karre_senden(1)
				var kp: Vector3 = holz2.karren[1].pos
				var zu: Vector3 = kp - _flat(local_player.position)
				local_player.yaw = atan2(-zu.x, -zu.z)
				local_player.pitch = -0.3
				if not local_player.first_person:
					local_player.toggle_view()
			elif was == "riese" or was == "zwei":
				var rp: Vector3 = local_player.global_position + Vector3(0, 0, -4)
				holz2.riese_neu.rpc(1, rp, PI * 0.5, 3, 500.0)
				if was == "riese":
					holz2.req_anpacken(1)
				local_player.yaw = 0.5
				local_player.pitch = -0.3
			elif was == "ritz":
				var ids: Array = []
				for k in t_pos.size():
					if t_zone[k] == 1 and t_state[k] == 0 and tree_pos(k).distance_to(_flat(FIRE_POS)) > 45.0:
						ids.append(k)
						break
				if not ids.is_empty():
					var i: int = ids[0]
					var d: Vector3 = (Vector3(0, 0, 1)).normalized()
					local_player.position = tree_pos(i) + d * (tree_r(i) + 1.6) + Vector3(0.5, 1.0, 0)
					holz2.req_ritzen(i, 0.0)
					local_player.yaw = 0.25
					local_player.pitch = -0.1
					if not local_player.first_person:
						local_player.toggle_view()
					holz2._messer_fx(i, 0.0)
					get_tree().create_timer(1.5).timeout.connect(func(): print("U92 ritz lbl=", holz2.ritz_lbl.size(), " tree=", tree_pos(i), " r=", tree_r(i), " pl=", local_player.global_position, " lbl=", holz2.ritz_lbl[i].global_position if holz2.ritz_lbl.has(i) else Vector3.ZERO))
			print("U92 ", was)
	for ar in args:  # Update 91: Kontrollbild Runen-Axt: --u91rune=werkzeugmodell,ladung
		if ar.begins_with("--u91rune=") and local_player:
			var v := ar.substr(10).split_floats(",")
			prog.rune = {"blitz": 2, "wind": 1, "gier": 3}
			if not local_player.first_person:
				local_player.toggle_view()
			local_player.pitch = 0.0
			await get_tree().create_timer(0.5).timeout
			var cam := get_viewport().get_camera_3d()
			var ax := MeshInstance3D.new()
			ax.mesh = glb_mesh("res://models/werkzeug.glb", "Tool%d" % int(v[0]))
			add_child(ax)
			var rm := {}
			rune_sockel(ax, rune_glow(), rm)
			rune_leuchten(rm, v[1])
			ax.global_transform = cam.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.05, -0.45, -0.75))
	for ar in args:  # Update 91: Kontrollbild Welt-Kleinkram: --u91=kiste|stumpf|laub|schlamm
		if ar.begins_with("--u91=") and local_player and welt3:
			var was := ar.substr(6)
			sync_team([0.0, 0, 0, 0, 6, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
			var ziel := Vector3.INF
			var ab := 7.0
			if was == "fahne":
				ziel = welt3.fahne.global_position + Vector3(0, 4.0, 0)
				ab = 10.0
			elif was == "kiste" or was == "stumpf":
				for i in t_pos.size():
					if t_zone[i] == 1 and t_state[i] == 0 and (welt3.kiste_baum(i) if was == "kiste" else i % 97 == 5):
						ziel = tree_pos(i)
						if was == "stumpf":
							set_tree_states(PackedInt32Array([i]), 1)
							get_tree().create_timer(1.0).timeout.connect(func(): welt3.spreng_fx(i))
						else:
							ziel.y = tree_h(i) * 0.62
							ab = 9.0
						break
			else:
				for k in 40000:
					var key := Vector2i(k % 200 - 100, k / 200 - 100)
					var q: Vector3 = welt3._laub_at(key) if was == "laub" else welt3._matsch_at(key)
					if q != Vector3.INF and zone_at(q) <= 3:
						ziel = q
						ab = 4.0 if was == "laub" else 7.0
						break
			if ziel != Vector3.INF:
				var von := Vector3(ziel.x, 0, ziel.z + ab)
				local_player.position = von + Vector3(0, 1.0, 0)
				local_player.yaw = 0.0
				local_player.pitch = atan2(ziel.y - 1.65, ab)
				if not local_player.first_person:
					local_player.toggle_view()
				build_all_near(local_player.position)
				print("U91 ", was, " bei ", ziel)
				get_tree().create_timer(1.8).timeout.connect(func(): print("U91 stream laub=", welt3.laub.size(), " matsch=", welt3.matsch.size(), " kisten=", welt3.kisten.size(), " in_game=", in_game, " pp=", local_player.global_position))
	if "--u51wiese" in args and local_player:  # Kontrollbild: Wiese mit Sprungpilz, Schmetterlingen
		for k in 4000:
			var q := _polar(4 + k % 6, k * 0.37, 0.5)
			var pk := Vector2i(floori(q.x / 34.0), floori(q.z / 34.0))
			var pz: Vector3 = leben._pilz_at(pk)
			if pz != Vector3.INF:
				sync_team([0.0, 0, 0, 0, 10, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
				local_player.position = pz + Vector3(0, 1, 7)
				local_player.yaw = 0.0
				local_player.pitch = 0.15
				build_all_near(local_player.position)
				break
	if "--u60" in args and local_player:  # Update 60: Kontrollbild Axt-Sammlung
		prog["aexte"] = {"0": 1.4, "2": 1.2, "3": 1.0, "4": 1.0, "7": 1.2, "9": 1.0, "12": 1.0, "17": 1.0, "19": 1.0}
		prog["axt_eq"] = {local_player.player_name: 19}
		prog["axt_grav"] = {"19": "Für Oma"}
		var wc := lichtung_pos(2)
		add_piece(600, PIECES.size() - 1, wc, 0.0)
		aexte.refresh_walls()
	for ar in args:  # Update 56: Kontrollbild beliebiges Fenster (--open=name)
		if ar == "--u87sweep" and local_player:  # Update 87: alle Fenster, Knoepfe und Stationen einmal ausloesen
			_sweep.call_deferred()
		if ar == "--u86schrank" and local_player:  # Kontrollbild: Kleiderschrank offen, Spiegel-Kamera
			var zs: Vector3 = Basis(Vector3.UP, LP.dreh("Kleiderschrank")) * Vector3.FORWARD
			local_player.position = schrank.POS + zs * 1.8 + Vector3(0, 1, 0)
			await get_tree().create_timer(0.5).timeout
			schrank.use(["schrank"])
		if ar.begins_with("--u88bank=") and local_player:  # Kontrollbild: Saege-Werkbank mit n eingebauten Teilen
			var nb := int(ar.split("=")[1])
			tool_level = 34
			prog["saege"] = {"teile": ["motor", "schwert", "kette", "sprit"].slice(0, nb), "zug": 0}
			sbau.zeigen()
			var zb: Vector3 = Basis(Vector3.UP, LP.dreh("SaegeBank")) * Vector3.FORWARD
			local_player.position = sbau.POS + zb * 3.2 + Vector3(0, 1, 0)
			local_player.yaw = atan2(zb.x, zb.z)
			local_player.pitch = -0.25
			if nb >= 4 and "--an" in args:
				await get_tree().create_timer(0.5).timeout
				sbau.zug_fx(3, true)
				await get_tree().create_timer(0.6).timeout
		if ar == "--u89weg" and local_player:  # Test: an der Hecke stehen, [E], Weg kaufen
			money = zone_price(unlocked_zone + 1) * 2.0
			var wp: Vector3 = _at_q(1.0, ZR[unlocked_zone] - 1.6)
			local_player.position = wp + Vector3(0, 1, 0)
			await get_tree().create_timer(1.0).timeout
			print("U89WEG pos ", local_player.global_position, " dist ", _dist_c(_flat(local_player.global_position)), " ZR ", ZR[unlocked_zone], " target ", _interact_target(), " prompt ", prompt_label.text)
			_interact()
			await get_tree().create_timer(0.5).timeout
			print("U89WEG overlay ", overlay_kind, " waechter ", waechter.blockiert(unlocked_zone + 1))
			await get_tree().create_timer(1.0).timeout
			print("U89WEG zone ", unlocked_zone, " built ", built_zone)
			for uz in [1, 3, 6, 9, 12]:
				unlocked_zone = uz
				_rebuild_zone_stuff(uz)
				var bad := 0
				for ai in 72:
					var qp: Vector3 = _at_q(ai * TAU / 72.0, ZR[uz] - 1.6)
					local_player.global_position = qp + Vector3(0, 1, 0)
					var it: Array = _interact_target()
					if it.is_empty() or it[0] != "weg":
						bad += 1
						if bad < 4:
							print("U89WEG  ", uz, " a=", ai, " ", it)
				print("U89WEG uz ", uz, " bad ", bad)
		if ar == "--u88troph" and local_player:
			trophies = [0, 1, 2, 3, 4, 0, 2]
			_update_trophies()
			var tp: Vector3 = station_pos.trophaeen
			var zt: Vector3 = _flat(SPAWN - tp).normalized()
			local_player.position = tp + zt * 3.0 + Vector3(0, 1, 0)
			local_player.yaw = atan2(zt.x, zt.z)
			local_player.pitch = -0.2
		if ar.begins_with("--u88karte=") and local_player:
			open_overlay("weltkarte")
			await get_tree().create_timer(0.3).timeout
			karte.zoom = float(ar.split("=")[1])
			karte.blatt.queue_redraw()
		if ar.begins_with("--open=") and local_player:
			money = maxf(money, 25000.0)
			if "--tab2" in args:
				altar_tab = 1
				inv_tab = 1
			if "--tab3" in args:
				freunde.tab = 3
				stats = {local_player.player_name: {"baeume": 412, "holz": 3800, "geld": 2.4e6, "boss": 77, "spezial": 9, "laufen": 15400, "geschenke": 4, "rettungen": 2, "schubser": 11}, "Lena": {"baeume": 380, "holz": 4100, "geld": 1.9e6, "boss": 40, "spezial": 12, "laufen": 17900, "geschenke": 7, "rettungen": 5, "schubser": 3}}
			if "--u75" in args:  # Update 75: Kontrollbild Rucksack/Werte mit Inhalt
				for it in [["juwel", 3], ["fisch", 14], ["melone", 4], ["goldfisch", 1], ["kohle", 25]]:
					_give(1, it[0], it[1])
				prog["lvl"] = 6
				prog["pst"] = {local_player.player_name: {"kraft": 3, "tempo": 2}}
				await get_tree().create_timer(0.5).timeout
			open_overlay(ar.substr(7))
	if "--u59bau" in args and local_player:  # Update 59: Kontrollbild Werkstatt-Bauteile
		var bc := lichtung_pos(2)
		var lay := [[2, 0, 0, 0.0], [5, 0, 0, 0.0, 3.0], [0, 0, 4, 0.0], [3, 4.5, 0, 0.0], [4, -4, 3, 0.0], [6, -6, 0, PI / 2.0], [9, 3.5, 4, 0.0],
			[10, 2, 5, 0.0], [11, 1, 6, 0.0], [12, -2, 6, 0.0], [13, 6, 3, 0.0], [14, 6, -3, 0.0], [15, -3, -4, 0.0], [16, 0, -5, 0.0], [1, 4, -4, 0.0], [7, -5, -3, 0.0], [8, -6, -1.5, 0.0]]
		for k in lay.size():
			var e: Array = lay[k]
			add_piece(500 + k, WERK_T + int(e[0]), bc + Vector3(e[1], e[4] if e.size() > 4 else 0.0, e[2]), e[3])
		prog["zelte"] = {str(501): "Adrian"}
		werkstatt.zelt_visuals()
		if not str(args).contains("--u49at"):
			local_player.position = bc + Vector3(1, 1, 7.5)
			local_player.yaw = 0.0
			local_player.pitch = -0.4
		build_mode = "--hammer" in args
	if "--u55npc" in args and begegnung:
		begegnung.next_t = 0.1
	if "--goldregen" in args and local_player:
		_shot_goldregen()
	for a2 in args:  # Update 66: --ev=nebel|finsternis (Ereignis erzwingen), --mond=N (Naechte)
		if a2.begins_with("--ev="):
			var ek: String = a2.substr(5)
			set_event(ek, float(EVENTS[ek].secs))
			event_left = float(EVENTS[ek].secs) * 0.5
		if a2 in ["--u67spalt", "--u67bambus"] and local_player:
			sync_team([0.0, 0, 0, 0, 10, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
			var sp: Vector3 = minen2.spalt_pos(0)
			if a2 == "--u67bambus":
				for k in 4000:
					var q := _polar(3 + k % 4, k * 0.37, 0.5)
					var bq: Vector3 = minen2.bambus_at(Vector2i(floori(q.x / minen2.BAMBUS_CELL), floori(q.z / minen2.BAMBUS_CELL)))
					if bq != Vector3.INF:
						sp = bq
						break
			local_player.position = sp + Vector3(0, 1, 6)
			local_player.yaw = 0.0
			local_player.pitch = -0.1
			build_all_near(local_player.position)
		if a2.begins_with("--farb="):  # Update 70
			cfg["farb"] = int(a2.substr(7))
		if a2 == "--hilfe":
			cfg["hilfe"] = true
		if a2 == "--u69look":
			prog["look"] = {_pname(1): {"hut": 1, "hand": 0, "tat": "Anker", "gurt": 2, "gang": 0}}
			prog["bart"] = {_pname(1): 400}
		if a2.begins_with("--fest="):  # Update 68: Feiertag erzwingen
			set_meta("fest_test", a2.substr(7))
		if a2 == "--u68haendler":
			feste._haendler_kommt()
			prog.haendler.p = [feste.FEST.x - 4.0, feste.FEST.z + 6.0]
		if a2 == "--u68wurf" and local_player:
			feste.gebaut or feste._bau()
			local_player.position = feste.wurf_pos() + Vector3(0, 1, 0)
			local_player.yaw = 0.0
			feste._wurf_start()
		if a2 == "--u67lore" and local_player:  # Update 67: mitten in der Lore-Fahrt
			minen2.gebaut or minen2._bau()
			minen2.lore_start(0)
			local_player.ride_t = 0.3
		if a2.begins_with("--mond="):
			prog["naechte"] = int(a2.substr(7))
	if "--boss" in args and local_player:
		var bp := CENTER + Vector3(0, 0, -55)
		var id := _spawn_random_special("boss", bp)
		specials[id].hp = specials[id].max * 0.6
		_special_label(id)
		var gid := _spawn_random_special("gold", CENTER + Vector3(14, 0, -47))
		local_player.position = bp + Vector3(0, 1, 9)
		local_player.yaw = 0.0
		local_player.pitch = 0.35
		marke(bp + Vector3(0, 6, 0), "BOSS!", "")
	if "--gold" in args and local_player:
		local_player.position = SPAWN + Vector3(-6, 0.5, -22)
		local_player.yaw = 0.35
		local_player.pitch = 0.28
		_spawn_random_special("gold", SPAWN + Vector3(-12, -0.5, -36))
		_spawn_random_special("juwel", SPAWN + Vector3(2, -0.5, -40))
	if "--mega" in args and local_player:
		sync_team([5e4, 12, 8, 6, 15, 3, false, 2, 0.0, [3, 2, 1, 0, 0], true, 180, 1, [0]], "")
		local_player.position = mega_pos() + Vector3(0, 1, 75)
		local_player.yaw = 0.0
		local_player.pitch = 0.42
		for i in t_pos.size():  # Sicht freiraeumen
			if tree_pos(i).distance_to(mega_pos()) < 85.0:
				t_state[i] = 2
	if "--schrein" in args and local_player:
		sync_team([2.5e5, 12, 8, 6, 3, 3, false, 2, 0.0, [3, 2, 1, 0, 0, 0, 0, 0], true, 120, 2, [0]], "")
		prog.schrein = 3
		prog.kunden = {"0": 4, "2": 1}
		_ensure_orders()
		for it in ["stuhl", "tisch", "schrank", "pferd"]:
			_give(1, it, 2)
		var sp: Vector3 = station_pos.schreinerei
		local_player.position = sp + Vector3(1.5, 0.5, -10)
		local_player.yaw = PI
		local_player.pitch = -0.12
		if "--menu2" in args:
			for a in args:
				if a.begins_with("--tab="):
					schrein_tab = int(a.split("=")[1])
			open_overlay("schreinerei")
	if "--weltkarte" in args and local_player:
		sync_team([2.0e5, 20, 8, 6, 6, 3, false, 2, 0.0, [3, 2, 1, 0, 0, 0, 0, 0], true, 120, 2, [0]], "")
		prog.licht = [2, 3, 5]
		local_player.position = SPAWN + Vector3(30, 0.5, -60)
		open_overlay("weltkarte")
	if "--erfolge" in args and local_player:
		prog.erf = ["baum1", "baum100", "boss1", "zone3", "mio", "buch10", "team"]
		tb_tab = 2
		open_overlay("tagebuch")
	if "--mobchop" in args and local_player:
		var tp0 := SPAWN + Vector3(0, 0, -45)
		var near := _trees_near(tp0, 12.0)
		if near.size() > 0:
			var tp: Vector3 = tree_pos(near[0])
			local_player.position = Vector3(tp.x, 0.6, tp.z) + Vector3(0, 0, 1.0 + tree_r(near[0]))
			local_player.yaw = 0.0
	if "--stark" in args:  # Reel: starke Axt, damit Baeume schnell fallen
		sync_team([9.0e4, 4, 8, 6, 1, 3, false, 2, 0.0, [0, 0, 0, 0, 0, 0, 0, 0], true, 120, 2, [0]], "")
	for ar in args:  # Reel: Kamera weiter weg, ohne Kollision
		if ar.begins_with("--reelcam=") and local_player and local_player.spring:
			local_player.spring.spring_length = float(ar.substr(10))
			local_player.spring.collision_mask = 0
			local_player.pitch = -0.25
	if "--hinweisbild" in args and local_player:
		hud2.hinweis_posen()
	if "--handybild" in args and mobile:
		touch.posen()
		tempo.posen()
	if "--handymess" in args:
		var hm: Node = load("res://handymess.gd").new()
		hm.main = self
		add_child(hm)
		shot_posen.append(["mess", hm.messen])
	if "--bildmess" in args:
		var bm: Node = load("res://bildmess.gd").new()
		bm.main = self
		add_child(bm)
		shot_posen.push_front(["bildmess", bm.messen])
	if "--team" in args and local_player:
		my_inv = {"kokos": 3, "melone": 1, "joint": 2, "goldpilz": 1}
		open_overlay("team")
	if "--emote" in args and local_player:
		local_player.position = SPAWN + Vector3(4, 0.5, -14)
		local_player.yaw = PI
		local_player.pitch = -0.15
		if local_player.has_method("toggle_view") and local_player.get("first_person"):
			local_player.toggle_view()
		get_tree().create_timer(1.6).timeout.connect(func(): emote_fx(1, 0))
	if "--tagebuch" in args and local_player:
		prog.buch = [0, 1, 2, 3, 4]
		open_overlay("tagebuch")
	if "--meteor" in args and local_player:
		sync_team([2.0e4, 12, 8, 6, 4, 3, false, 2, 0.0, [3, 2, 1, 0, 0, 0, 0, 0], true, 120, 2, [0]], "")
		local_player.position = SPAWN + Vector3(0, 0.5, -20)
		local_player.yaw = 0.0
		local_player.pitch = 0.62
		set_event("meteor", 60.0)
		var reel := local_player.has_meta("reel")
		if reel:  # Video: seitlich stehen, Einschlag im Bild, Fall startet erst wenn die Aufnahme laeuft
			local_player.position = SPAWN + Vector3(-12, 0.5, -30)
			local_player.yaw = 0.95
			local_player.pitch = 0.3
		get_tree().create_timer(3.2 if reel else 0.3).timeout.connect(func(): meteor_fx(SPAWN + Vector3(-40, 0, -70), 2.5 if reel else 40.0))
	if "--koennen" in args and local_player:
		faehig.posen()  # Update 149
	if "--faehig" in args and local_player:
		sync_team([9.0e5, 40, 8, 6, 8, 3, false, 2, 0.0, [3, 2, 1, 0, 0, 0, 0, 0], true, 120, 2, [0]], "")
		for k in ABILITIES:
			prog[k] = 1
		var fp := SPAWN + Vector3(6, 0.5, -34)
		local_player.position = fp
		local_player.yaw = 0.3
		local_player.pitch = -0.3
		faehig.bereit_ms["ab_sog"] = Time.get_ticks_msec() + 23000
		var abk := "ab_abprall" if "--abprall" in args else "ab_wirbel"
		get_tree().create_timer(2.3 if abk == "ab_abprall" else 2.45).timeout.connect(func():
			faehig.req(abk, Vector3.FORWARD, "")
			faehig.bereit_ms[abk] = Time.get_ticks_msec() + 18000)
		if "--menu2" in args:
			open_overlay("schmiede")
	if "--welt" in args and local_player:
		sync_team([9.0e4, 12, 8, 6, 4, 3, false, 2, 0.0, [3, 2, 1, 0, 0, 0, 0, 0], true, 120, 2, [0]], "")
		var lp := lichtung_pos(3)
		local_player.position = lp + Vector3(0, 0.5, 6.0)
		local_player.yaw = 0.0
		local_player.pitch = -0.45
		if "--regen" in args:
			set_event("regen", 90.0)
			for i in 14:
				_server_spawn_drop(local_player.position + Vector3(randf_range(-6, 6), 0, randf_range(-12, -2)), "goldpilz" if i == 3 else "pilz", 0)
	if "--transport" in args and local_player:
		sync_team([9.0e4, 12, 8, 6, 4, 3, false, 2, 0.0, [3, 2, 1, 0, 0, 0, 0, 0], true, 120, 2, [0]], "")
		prog.kapi = 2
		prog.gleiter = 1
		prog.haken = 1
		local_player.position = SPAWN + Vector3(3, 0.5, -14)
		local_player.yaw = PI * 0.85
		local_player.pitch = -0.2
		if "--reiten" in args:
			local_player.toggle_ride()
		if "--gleiten" in args:
			local_player.position = SPAWN + Vector3(3, 14, -14)
			local_player.set_meta("shot_glide", true)
		if "--menu2" in args:
			open_overlay("garage")
	if "--geheim" in args and local_player:
		sync_team([9.0e4, 12, 8, 6, 4, 3, false, 2, 0.0, [3, 2, 1, 0, 0, 0, 0, 0], true, 120, 2, [0]], "")
		var now := Time.get_unix_time_from_system()
		prog.pots = [{"s": "tabak", "t": now - 999.0, "w": false}, {"s": "gras", "t": now - 999.0, "w": true}, {"s": "tabak", "t": now - 100.0, "w": false},
			{"s": "gras", "t": now - 60.0, "w": true}, {"s": "", "t": 0.0, "w": false}]
		_geheim_visual()
		for it in ["tabak", "gras", "zigarette", "joint"]:
			_give(1, it, 4)
		var gb := Basis(Vector3.UP, GEHEIM_ROT)
		local_player.position = GEHEIM_POS + gb * Vector3(-3.0, 0.5, -7.5)
		var to_hut := GEHEIM_POS - local_player.position
		local_player.yaw = atan2(-to_hut.x, -to_hut.z) + 0.25
		local_player.pitch = 0.05
		for a in args:
			if a == "--innen":
				local_player.position = GEHEIM_POS + gb * Vector3(0.4, 0.5, -1.3)
				local_player.yaw = GEHEIM_ROT + PI
				local_player.pitch = -0.35
			if a.begins_with("--tab="):
				geheim_tab = int(a.split("=")[1])
				for it in ["melone", "kokos", "pilz", "kohle", "grillfisch"]:
					_give(1, it, 3)
				_give(1, "trank_kraft", 1)
				open_overlay("geheim")
			if a.begins_with("--dreh="):
				open_overlay("geheim")
				_geheim_roll(a.split("=")[1])
				for a2 in args:
					if a2.begins_with("--drehsi="):
						var parts: PackedStringArray = a2.split("=")[1].split(",")
						roll_ui.jump(int(parts[0]), float(parts[1]) if parts.size() > 1 else 0.0)
			if a.begins_with("--rauch="):
				var b: String = a.split("=")[1]
				my_buffs[RAUCH[b].buff] = Time.get_ticks_msec() + 200000
				smoke_fx(1, b)
	if "--fritz" in args and local_player:
		var ff := sloth.global_basis * Vector3(0, 0, -1)
		local_player.position = sloth.global_position + ff * 3.6 + Vector3(0, 0.5, 0)
		local_player.yaw = atan2(ff.x, ff.z)
		local_player.pitch = -0.28
		var sd: Dictionary = juke.SONGS[3]
		req_song(juke.SONGS[2].t, juke.text_notes(juke.SONGS[2].n, juke.SONGS[2].bpm))
		req_song(sd.t, juke.text_notes(sd.n, sd.bpm))
		if "--u78" in args:  # Update 78: auf dem Mitspiel-Platz, Notenbahn laeuft
			local_player.position = dorf.spot_pos() + Vector3(-3.0, 0.5, 0)
			local_player.yaw = -PI / 2
			local_player.pitch = -0.15
		if "--menu2" in args:
			for a in args:
				if a.begins_with("--fritztab="):
					fritz_tab = int(a.split("=")[1])
			open_overlay("fritz")
	if "--saege" in args and local_player:
		var mp: Vector3 = station_pos.muehle
		local_player.position = mp + Vector3(1.5, 1, -8)
		local_player.yaw = PI + 0.2
		local_player.pitch = -0.12
		get_tree().create_timer(1.6).timeout.connect(func(): saw_fx(6))
	if "--trupp" in args and local_player:  # Helfer im Wald
		sync_team([1000.0, 25, 0, 0, 2, 0, false, 4, 0.0, [4, 3, 2, 1, 0, 0, 0, 0]], "")
		for i in 150:
			_workers_tick(0.1)
		var w: Dictionary = workers[0]
		for ww in workers:
			if int(ww.state) == 2:
				w = ww
		for i in 30:
			_workers_visual(0.5)
		var away: Vector3 = (CENTER - _flat(w.pos)).normalized()
		local_player.position = w.pos + away * 5.0 + Vector3(0, 1, 0)
		local_player.yaw = atan2(away.x, away.z)
		local_player.pitch = -0.15
	if "--lager" in args and local_player:  # Holzlager: Hauptlager + zwei gebaute
		var tp: Vector3 = station_pos.truhe
		add_piece(901, RACK_T, tp + Vector3(5, 0, 4), 0.3)
		add_piece(902, RACK_T, tp + Vector3(-5, 0, 4), -0.3)
		wood_store = 62
		_fill_racks()
		local_player.position = tp + Vector3(0, 1, 13)
		local_player.yaw = 0.0
		local_player.pitch = -0.25
	if "--basis20" in args and local_player:  # v20: neue Bauteile auf einer Lichtung
		var c := CENTER + Vector3(0, 0, -50)
		for i in t_pos.size():
			if Vector2(t_pos[i].x, t_pos[i].y).distance_to(Vector2(c.x, c.z)) < 24.0 and t_state[i] == 0:
				t_state[i] = 2
				_set_tree_visual(i)
		sync_team([5e6, 12, 8, 6, 4, 3, false, 2, 0.0, [3, 2, 1, 0, 0], true, 840, 5, [0, 1]], "")
		var lay := [[26, -9, 2, 0.4], [25, 9, 0, -0.5], [18, 0, -7, 0.0], [19, -3, 7, 0.0], [17, 4, 8, 0.3], [16, -6, 9, 0.0], [16, 7, 4, 0.0],
			[21, 1, 9, 0.2], [22, -1, 4, 0.0], [23, 3, 4, 0.8], [24, 0, 2, PI], [20, -12, 10, 0.4]]
		for k in lay.size():
			add_piece(k + 1, lay[k][0], c + Vector3(lay[k][1], 0, lay[k][2]), lay[k][3])
		local_player.position = c + Vector3(1, 1, 14)
		local_player.yaw = 0.1
		local_player.pitch = -0.12
		if "--build" in args:
			build_mode = true
			build_sel = 17
		day_time = 0.62 if not "--night" in args else 0.95
	if "--base" in args and local_player:  # gebaute Team-Basis auf einer Lichtung
		var c := CENTER + Vector3(0, 0, -46)
		for i in t_pos.size():
			if Vector2(t_pos[i].x, t_pos[i].y).distance_to(Vector2(c.x, c.z)) < 17.0 and t_state[i] == 0:
				t_state[i] = 1
				_set_tree_visual(i)
		sync_team([5e6, 12, 8, 6, 4, 3, false, 2, 0.0, [3, 2, 1, 0, 0], true, 840, 3, [0, 1, 2, 3]], "")
		var lay := [[0, -4, 0, 0.0], [0, 0, 0, 0.0], [0, -4, 4, 0.0], [0, 0, 4, 0.0], [1, -2, -2, 0.0], [2, 2, 2, PI / 2], [1, -6, 2, PI / 2],
			[3, -2, 2, 0.0], [10, 8, -2, 0.0], [7, 4, -4, 0.0], [7, -7, -3, 0.0], [11, 6, 5, 0.0], [12, 10, 6, 0.0], [13, -11, 8, 0.0],
			[14, 0, 9, 0.0], [5, 3, 8, 0.0], [6, 5, 10, 0.3], [8, -3, 10, 0.0], [8, 3, 12, 0.0], [4, -8, 12, 0.0], [4, -4, 13, 0.0], [9, 12, 0, PI / 2]]
		for k in lay.size():
			add_piece(k + 1, lay[k][0], c + Vector3(lay[k][1], 0, lay[k][2]), lay[k][3])
		local_player.position = c + Vector3(3, 1, 17)
		local_player.yaw = 0.15
		local_player.pitch = -0.3
		if "--build" in args:
			build_mode = true
			build_sel = 10
		day_time = 0.62 if not "--night" in args else 0.95
	if "--fab" in args and local_player:
		sync_team([5e6, 12, 8, 6, 4, 3, false, 2, 0.0, [3, 2, 1, 0, 0], true, 120, 2, [0]], "")
		sync_fab({"open": true, "lvl": [3, 2, 2, 2, 3], "helper": [true, false, true, false, true], "power": 1, "lager": 1})
		fab_view = _fab_data()
		fab_view.active = true
		fab_view.buf = {"in": 9, "brett": 12, "spaene": 6, "pellet": 4, "trocken": 8, "moebel": 3}
		fab_view.rate = {"Bretter": 120, "Trockenbretter": 70, "Moebel": 22, "Geld": 48000.0}
		local_player.position = FAB_POS + Vector3(-1, 1, 11)
		local_player.yaw = 0.0
		local_player.pitch = -0.38
		if "--menu2" in args:
			open_overlay("fabrik")
	if "--ship" in args and local_player:
		sync_team([5e6, 12, 8, 6, 4, 3, false, 2, 0.0, [3, 2, 1, 0, 0], true, 120, 2, [0]], "")
		ship = {"zone": 3, "want": 30, "got": 12, "bonus": 3.0, "left": 140.0, "paid": 0.0}
		ship_y = 4.0
		local_player.position = station_pos.hafen + Vector3(-13, 1, 1)
		local_player.yaw = -PI / 2
		local_player.pitch = 0.0
	if "--erfinder" in args and local_player:
		prog.earned = 1e9
		prog.ms = 7
		sync_team([2.5e5, 12, 8, 6, 3, 3, false, 2, 0.0, [3, 2, 1, 0, 0, 0, 0, 0], true, 120, 2, [0]], "")
		prog.upg = {"schaerfe": 6, "tempo": 3, "kritkraft": 1, "taschen": 4, "preis": 9}
		prog.lvl = 7
		prog.xp = 22.0
		prog.earned = 1e9
		prog.ms = 7
		local_player.position = station_pos.erfinder + Vector3(7, 0.5, 7)
		local_player.yaw = 0.78
		local_player.pitch = -0.1
		if "--menu2" in args:
			open_overlay("erfinder")
	if "--teich" in args and local_player:
		local_player.position = station_pos.teich + Vector3(-3, 0.5, 9)
		local_player.yaw = -0.3
		local_player.pitch = -0.25
		if "--menu2" in args:
			fish_start()
			fish_state = "bite"
			fish_t = 99.0
	if "--papagei" in args and local_player:
		prog.papagei = 3
		local_player.position = SPAWN + Vector3(0, 0.5, -20)
		local_player.yaw = PI * 0.75
		local_player.pitch = -0.1
		await get_tree().create_timer(0.5).timeout
		parrots[1].fly_to = local_player.global_position + Vector3(-4, 0, 3)
		_parrot_say(parrots[1], "Kraaa! Holz! Holz!")
	if "--juwel" in args and local_player:
		local_player.position = SPAWN + Vector3(3, 0.5, -24)
		local_player.yaw = 0.15
		local_player.pitch = 0.2
		_spawn_random_special("juwel", SPAWN + Vector3(0, -0.5, -40))
	if "--tempel" in args and local_player:
		sync_team([5e6, 12, 8, 6, 8, 3, false, 2, 0.0, [3, 2, 1, 0, 0], true, 120, 2, [0]], "")
		local_player.position = TEMPLES[0] + Vector3(0, 1, -11)
		local_player.yaw = PI
		local_player.pitch = -0.12
	if "--altarsicht" in args and local_player:
		local_player.position = station_pos.altar + Vector3(0, 1, -4.5)
		local_player.yaw = PI
		local_player.pitch = -0.15
	for a in args:
		if a.begins_with("--ereignis="):
			set_event(a.substr(11), 60.0)
			if a.ends_with("gewitter"):
				lightning(local_player.global_position + Vector3(6, 0, -14))
	if "--settings" in args and in_game:
		open_overlay("einstellungen")
	if "--altar" in args and in_game:
		sync_team([5e6, 12, 8, 6, 5, 3, false, 2, 0.0, [3, 2, 1, 0, 0], true, 120, 2, [0], 14, {"axt": 2, "helfer": 1}, 2, 8e6], "")
		open_overlay("altar")
	if "--werkbank" in args and in_game:
		sync_team([5e4, 12, 8, 6, 4, 3, false, 2, 0.0, [3, 2, 1, 0, 0], true, 180, 1, [0]], "")
		open_overlay("werkbank")
	for ar in args:
		if ar.begins_with("--tutstep="):
			cfg.tut = int(ar.substr(10))
	if "--tafel" in args and local_player:
		sync_team([5e4, 12, 8, 6, 5, 3, false, 2, 0.0, [3, 2, 1, 0, 0], true, 180, 1, [0]], "")
		for k in 12:
			market_acc = 50.0
			_market_tick(0.0)
		_update_price_board()
		var tz: Vector3 = price_title.global_transform.basis.z
		local_player.position = price_title.global_position + tz * 6.0 + Vector3(0, -3.6, 0)
		local_player.yaw = atan2(tz.x, tz.z)
		local_player.pitch = 0.12
	if "--markt" in args and in_game:
		sync_team([5e4, 12, 8, 6, 5, 3, false, 2, 0.0, [3, 2, 1, 0, 0], true, 180, 1, [0]], "")
		for k in 12:
			market_acc = 50.0
			_market_tick(0.0)
		open_overlay("muehle")
	for ar in args:  # Reel: Blickrichtung ueberschreiben
		if ar.begins_with("--yaw=") and local_player:
			local_player.yaw = float(ar.substr(6))
		if ar == "--front" and local_player:
			local_player.set_meta("front", true)
			local_player.spring.spring_length = 3.2
			local_player.pitch = -0.12
		if ar.begins_with("--idle=") and local_player:  # v31
			local_player.idle_kind = ar.substr(7)
			local_player.idle_next = 999.0
			local_player.idle_t = 1.0
		if ar.begins_with("--look=") and local_player:
			local_player._apply_skin(int(ar.substr(7)))
			local_player.skin = int(ar.substr(7))
		if ar.begins_with("--pitch=") and local_player:
			local_player.pitch = float(ar.substr(8))
		if ar.begins_with("--zeit="):
			day_time = float(ar.substr(7))
		if ar.begins_with("--carry=") and local_player:  # v33: Staemme auf Schulter/Ruecken zeigen
			carry[local_player.peer_id] = int(ar.substr(8))
	if local_player:
		build_all_near(local_player.global_position)
	await get_tree().create_timer(2.5).timeout
	for a in args:
		if a.begins_with("--feuer=") and local_player:  # v34: Rakete zuenden, Bild T Sekunden danach
			local_player.pitch = 0.3
			var fwp: PackedStringArray = a.split("=")[1].split(",")
			var fwt := float(fwp[0])
			var cf := -get_viewport().get_camera_3d().global_basis.z
			_firework_launch(local_player.global_position + Vector3(cf.x, 0, cf.z).normalized().rotated(Vector3.UP, 0.3) * (float(fwp[1]) if fwp.size() > 1 else 120.0))
			await get_tree().create_timer(maxf(0.0, fwt - 0.2)).timeout
		if a == "--muenzen" and local_player:  # v29
			sold_fx(48250.0)
			buy_fx("x")
			await get_tree().create_timer(0.45).timeout
		if a == "--v33" and local_player:  # v33: Baum vor der Kamera anhauen: Voegel, Eichhoernchen, Harz, PERFEKT
			var cam3 := get_viewport().get_camera_3d()
			var cf3 := -cam3.global_basis.z
			cf3 = Vector3(cf3.x, 0, cf3.z).normalized()
			var best := -1
			for i in t_pos.size():
				if t_state[i] == 0 and t_zone[i] == 1 and t_size[i] == 2 and tree_pos(i).distance_to(_flat(local_player.global_position)) > 45.0 and tree_pos(i).distance_to(_flat(local_player.global_position)) < 90.0:
					best = i
					break
			if best >= 0:
				var tp := tree_pos(best)
				local_player.position = tp + cf3 * -(tree_r(best) + 7.0) + Vector3(0, 0.5, 0)
				local_player.yaw = atan2(-cf3.x, -cf3.z) + 0.38
				local_player.pitch = 0.25
				build_all_near(tp)
				await get_tree().create_timer(0.8).timeout
				var side := (_flat(local_player.global_position) - tp).normalized()
				_spawn_squirrel_at(best, side.rotated(Vector3.UP, 0.5))
				_birds_fly(best)
				var hp := tp + side * tree_r(best) * 1.02 + Vector3(0, 1.6, 0)
				for k in 3:
					_resin_drip(hp + Vector3(0, -0.3 * k, 0.1 * k))
				await get_tree().create_timer(0.45).timeout
				hit_fx(hp, false, tool_dmg() * PERFECT_MULT, Color(0.5, 0.35, 0.2), 3)
				await get_tree().create_timer(0.25).timeout
		if a.begins_with("--camp34") and local_player:  # Update 34: neue Camp-Bauteile vor die Kamera stellen
			stats["Test"] = {"holz": 0, "baeume": 2345, "boss": 0}
			prog.earned = 4.8e6
			prog.ms = 99
			var cf4 := -get_viewport().get_camera_3d().global_basis.z
			cf4 = Vector3(cf4.x, 0, cf4.z).normalized()
			var rt := cf4.cross(Vector3.UP)
			var base := _flat(local_player.global_position)
			var yaw4 := atan2(cf4.x, cf4.z)
			var lay := [[TOR_T, 0.0, 9.0], [TOR_T + 1, -7.0, 12.0], [TOR_T + 2, 7.0, 12.0], [ETAGE_T, -9.0, 20.0], [ZAEHLER_T, 4.0, 7.0], [KERBEN_T, -3.5, 6.0], [KORB_T, 2.0, 4.5], [GLOCKE_T, 9.0, 18.0], [BRIEF_T, -2.5, 4.0], [TOR_T + 3, 0.0, 19.0]]
			if a == "--camp34c":
				lay = [[ZAEHLER_T, 0.9, 5.0], [KERBEN_T, -1.6, 3.6]]
			if a == "--camp34d":
				lay = [[ZAEHLER_T, -3.5, 7.0], [TOR_T + 3, 0.0, 7.0], [BRIEF_T, 3.5, 7.0], [TOR_T + 1, 0, 12.0]]
			if a == "--camp34b":
				lay = [[ETAGE_T, 0.0, 9.0], [KORB_T, -1.8, 4.0], [ZAEHLER_T, 3.5, 6.5], [KERBEN_T, -4.0, 6.5]]
			for old4 in pieces.keys():  # alte Test-Bauteile aus frueheren Bildern weg
				if int(old4) >= 9000:
					remove_piece(old4)
			var k4 := 9000
			for e in lay:
				add_piece(k4, int(e[0]), base + rt * float(e[1]) + cf4 * float(e[2]), yaw4)
				k4 += 1
			await get_tree().create_timer(2.2).timeout
			for c in cats:
				c.state = "sitzen"
				c.node.global_position = local_player.global_position + cf4 * 3.4 + rt * 1.9 - Vector3(0, local_player.global_position.y, 0)
				c.node.rotation.y = yaw4 + 2.4
				c.t = 99.0
		if a.begins_with("--u35") and local_player:  # Update 35: Helfer-Trupp, Dorf, Rollen
			sync_team([1000.0, 25, 0, 0, 3, 0, false, 4, 0.0, [3, 2, 1, 1, 0, 0, 0, 0]], "")
			prog.dorf = 3 if a != "--u35zelt" else 1
			prog.earned = 4.8e6
			prog.ms = 99
			_hw_ensure(_worker_kinds().size())
			var moods := [95.0, 70.0, 35.0, 12.0, 88.0, 60.0, 100.0]
			for k in prog.hw.size():
				prog.hw[k].xp = 3.0 * (k + 2) * (k + 2)
				prog.hw[k].mood = moods[k % moods.size()]
			prog.hw[1].task = "sammeln"
			prog.rol = {my_name: {"faeller": 420.0, "traeger": 1300.0, "angler": 75.0}}
			if a == "--u35feuer":
				day_time = 0.83
			for i in 400:
				_workers_tick(0.1)
			_workers_tick(0.1)
			var wp := PackedVector3Array()
			for w in workers:
				wp.append(w.pos)
			await get_tree().create_timer(0.6).timeout
			hw_label_acc = 0.0
			dorf_key = ""
			if a == "--u35feuer":
				local_player.position = _flat(FIRE_POS) + Vector3(1.0, 0.5, 6.0)
				local_player.yaw = 0.15
				local_player.pitch = -0.08
			elif a == "--u35dorf" or a == "--u35zelt":
				_dorf_visual()
				var hp: Vector3 = _flat(station_pos.huette)
				var cen := Vector3.ZERO
				for d in dorf_nodes:
					cen += d.global_position / dorf_nodes.size()
				var look := (_flat(cen) - hp).normalized()
				var side := look.cross(Vector3.UP)
				local_player.position = _flat(cen) + side * 15.0 + look * 3.0 + Vector3(0, 0.5, 0)
				local_player.yaw = atan2(side.x, side.z)
				local_player.pitch = -0.18
			elif a == "--u35menu":
				open_overlay("huette")
			elif a == "--u35rollen":
				inv_tab = 1
				open_overlay("inventar")
			build_all_near(local_player.global_position)
			await get_tree().create_timer(1.8).timeout
		if a.begins_with("--u36") and local_player:  # Update 36: Runen, Axt werfen, Blitz
			unlocked_zone = maxi(unlocked_zone, 4)
			prog.rune = {"blitz": 2, "wind": 1, "gier": 3}
			prog.earned = 4.8e6
			prog.ms = 99
			my_inv = {"harz": 6, "juwel": 1}
			money = 2.0e6
			if a == "--u36menu":
				open_overlay("schmiede")
			elif a == "--u36amboss":
				var sp: Vector3 = _flat(station_pos.schmiede)
				_build_amboss()
				await get_tree().create_timer(0.3).timeout
				var ap: Vector3 = _flat(amboss.global_position)
				var dirc := (ap - sp).normalized().rotated(Vector3.UP, 0.9)
				local_player.position = ap + dirc * 3.6 + Vector3(0, 0.5, 0)
				local_player.yaw = atan2(dirc.x, dirc.z) - 0.5
				local_player.pitch = -0.25
				await get_tree().create_timer(1.0).timeout
				rune_fx("blitz")
				await get_tree().create_timer(0.3).timeout
			else:
				var cf6 := -get_viewport().get_camera_3d().global_basis.z
				cf6 = Vector3(cf6.x, 0, cf6.z).normalized()
				var best6 := -1
				for i in t_pos.size():
					var dd := tree_pos(i).distance_to(_flat(local_player.global_position))
					if t_state[i] == 0 and t_zone[i] == 1 and t_size[i] >= 1 and dd > 40.0 and dd < 160.0 and tree_pos(i).distance_to(_flat(FAB_POS)) > 45.0 and tree_pos(i).distance_to(_flat(SPAWN)) > 40.0 and _shot_clear(i, cf6):
						best6 = i
						break
				if best6 >= 0:
					var tp6 := tree_pos(best6)
					local_player.position = tp6 - cf6 * 11.0 + Vector3(0, 0.5, 0)
					local_player.yaw = atan2(cf6.x, cf6.z) + PI - 0.42
					local_player.pitch = 0.05
					build_all_near(tp6)
					await get_tree().create_timer(1.2).timeout
					if a == "--u36blitz":
						var nb := -1
						for j in _trees_near(tp6, 9.0):
							if j != best6:
								nb = j
								break
						if nb >= 0:
							blitz_fx(tp6 + Vector3(0, 2.2, 0), tree_pos(nb) + Vector3(0, 1.6, 0))
							await get_tree().create_timer(0.05).timeout
					else:
						Engine.time_scale = 0.08
						throw_fx(local_player.peer_id, tp6 + Vector3(0, 1.4, 0), (_flat(local_player.global_position) - tp6).normalized() * tree_r(best6))
						await get_tree().create_timer(0.016).timeout
		if a.begins_with("--u37") and local_player:  # Update 37: Vulkan
			unlocked_zone = maxi(unlocked_zone, 6)
			prog.earned = 4.8e6
			prog.ms = 99
			var vd := (_flat(VULKAN_POS) - _flat(CENTER)).normalized()
			if a == "--u37fern":
				local_player.position = _flat(CENTER) + vd * 20.0 + Vector3(0, 0.5, 0)
				local_player.yaw = atan2(-vd.x, -vd.z) + 0.15
				local_player.pitch = 0.12
			else:
				var side := vd.cross(Vector3.UP)
				var pp7 := VULKAN_POS + vd.rotated(Vector3.UP, 0.8) * (VULKAN_R + 24.0)
				local_player.position = pp7 + Vector3(0, 0.5, 0)
				var lk := (_flat(VULKAN_POS) - pp7).normalized()
				local_player.yaw = atan2(-lk.x, -lk.z) + 0.12
				local_player.pitch = 0.3
				prog.earned = 4.8e6
				prog.ms = 99
				_clear_vulkan()
				build_all_near(pp7)
				await get_tree().create_timer(1.0).timeout
				for k in 6:
					var ang := randf() * TAU
					_server_spawn_drop(pp7 + lk * (6.0 + k * 2.5) + Vector3(cos(ang), 0, sin(ang)) * 3.0, "obsidian", 0)
				set_event("ausbruch", 75.0)
				await get_tree().create_timer(4.5).timeout
				for k in 7:
					var ang2 := -1.2 + k * 0.4
					lava_bomb(VULKAN_POS - lk.rotated(Vector3.UP, ang2) * randf_range(VULKAN_R + 5.0, VULKAN_R + 25.0))
					await get_tree().create_timer(0.2).timeout
				await get_tree().create_timer(0.3).timeout
		if a.begins_with("--u38") and local_player:  # Update 38: Upgrades mit Deckel
			unlocked_zone = 2
			mill_level = 120
			tool_level = 7
			bag_level = 4
			prog.earned = 4.8e6
			prog.ms = 99
			_cap_levels()
			await get_tree().create_timer(0.4).timeout
			money = 5.0e4
			open_overlay("muehle" if a == "--u38" else "rucksack")
			await get_tree().create_timer(0.8).timeout
		if a.begins_with("--u40koenig") and local_player:  # Update 40: Affen-Koenig, --u40koenigmenu = Tribut-Fenster
			prog.earned = 4.8e6
			prog.ms = 99
			unlocked_zone = maxi(unlocked_zone, 3)
			prog.kg = 3
			prog.kg_t = Time.get_unix_time_from_system()
			inv[1] = {"banane": 7, "kokos": 5, "harz": 2, "fisch": 1}
			_send_inv(1)
			_clear_koenig()
			var kd := (_flat(CENTER) - _flat(KOENIG_POS)).normalized()
			local_player.position = KOENIG_POS + kd.rotated(Vector3.UP, 0.35) * 9.5 + Vector3(0, 0.5, 0)
			var lk := (_flat(KOENIG_POS) - _flat(local_player.position)).normalized()
			local_player.yaw = atan2(-lk.x, -lk.z) + 0.25
			local_player.pitch = 0.18
			build_all_near(KOENIG_POS)
			await get_tree().create_timer(1.0).timeout
			if a == "--u40koenigmenu":
				open_overlay("koenig")
			else:
				koenig_fx("lach")
			await get_tree().create_timer(0.8).timeout
		if a.begins_with("--u40ent") and local_player:  # Update 40: Wald-Ent, --u40entstampf = mitten im Stampfen
			prog.earned = 4.8e6
			prog.ms = 99
			unlocked_zone = maxi(unlocked_zone, 5)
			var fw := Vector3(0, 0, -1).rotated(Vector3.UP, local_player.yaw)
			var ep := _flat(local_player.global_position) + fw * 15.0 + fw.cross(Vector3.UP) * 5.5
			var eid := _spawn_random_special("ent", ep)
			ent_pose = 0.5 if a == "--u40entstampf" else -2.0
			specials[eid].last = Time.get_ticks_msec() + 600000  # bleibt fuers Bild stehen
			local_player.pitch = 0.32
			specials[eid].node.look_at(_flat(local_player.global_position) + Vector3(0, specials[eid].node.position.y, 0), Vector3.UP)
			await get_tree().create_timer(1.5).timeout
		if a == "--u40affen" and local_player:  # schlafender Affe, Affe mit Muetze, Goldaffe
			prog.earned = 4.8e6
			prog.ms = 99
			shot_freeze = true
			var fw2 := Vector3(0, 0, -1).rotated(Vector3.UP, local_player.yaw)
			var sd2 := fw2.cross(Vector3.UP)
			var base2 := local_player.global_position + fw2 * 3.5 + sd2 * 2.6 - Vector3(0, 0.5, 0)
			var ids2 := [0, 1, 7]
			for k in 3:
				var mk: Dictionary = monkeys[ids2[k]]
				mk.pos = base2 + sd2 * (k - 1) * 1.5
				mk.target = mk.pos
				mk.node.position = mk.pos
				mk.node.rotation.y = local_player.yaw + PI + (0.5 if k == 0 else -0.25)
			monkeys[0].state = "sleep"
			monkeys[1].hat = true
			monkeys[1].hold = true
			monkeys[7].state = "wander"
			local_player.pitch = -0.12
			await get_tree().create_timer(1.0).timeout
		if a.begins_with("--u44") and local_player:  # Update 44: Minen & Zwergen-Hoehlen
			prog.earned = 4.8e6
			prog.ms = 99
			unlocked_zone = maxi(unlocked_zone, 10)
			inv[1] = {"kupfer": 14, "eisen": 9, "gluterz": 3, "bernstein": 1}
			_send_inv(1)
			var mv := {"--u44eingang": [mine_door() + mine_dir() * 12.0 + mine_dir().cross(Vector3.UP) * 5.0, MINE_POS, 0.12],
				"--u44e1": [korb_pos(0) + Vector3(2, 0.5, -3), cave_center(0) + Vector3(-12, 3, 0), 0.05],
				"--u44e2": [amboss_pos() + Vector3(3, 0.5, 9), amboss_pos(), 0.1],
				"--u44e3": [cave_center(2) + Vector3(4, 0.5, 8), cave_center(2) + Vector3(-2, 1, -CAVE_R), 0.12],
				"--u44fall": [cave_center(0) + Vector3(-12, 0.5, 4), cave_center(0) + Vector3(-CAVE_R, 4, 0), 0.15]}
			if mv.has(a):
				var v: Array = mv[a]
				build_all_near(v[0])
				local_player.position = v[0]
				var lk := (_flat(v[1]) - _flat(v[0])).normalized()
				local_player.yaw = atan2(-lk.x, -lk.z)
				local_player.pitch = v[2]
				if not local_player.first_person:
					local_player.toggle_view()
				if a == "--u44e3":
					gruft_t = 0.0
					await get_tree().create_timer(4.0).timeout
				if a == "--u44e1":
					await get_tree().create_timer(0.5).timeout
					_bat_swarm()
					await get_tree().create_timer(0.75).timeout
			elif a == "--u44menu":
				local_player.position = korb_pos(1) + Vector3(0, 0.5, -2)
				open_overlay("mine")
			elif a == "--u44zwerge":
				prog.zw = {"wetz": 1}
				local_player.position = amboss_pos() + Vector3(0, 0.5, 2.5)
				open_overlay("zwerge")
			await get_tree().create_timer(1.5).timeout
		if a.begins_with("--u43") and local_player:  # Update 43: Neue Inseln
			prog.earned = 4.8e6
			prog.ms = 99
			prog.inseln = true
			var views := {"--u43dorf": [INSELN[0].pos + Vector3(14, 0.5, 14), INSELN[0].pos + Vector3(-6, 3, -6), 0.1],
				"--u43pilz": [INSELN[1].pos + Vector3(16, 0.5, 10), INSELN[1].pos + Vector3(0, 6, 0), 0.25],
				"--u43stein": [INSELN[2].pos + Vector3(-12, 0.5, 13), INSELN[2].pos, -0.05],
				"--u43schnee": [INSELN[0].pos + Vector3(22, 0.5, 2), INSELN[3].pos + Vector3(0, 8, 0), 0.15],
				"--u43turm": [TURM_POS + Vector3(0.8, 10.4, -0.8), INSELN[2].pos, -0.12],
				"--u43floss": [SEA_A, DOCK_END, 0.0],
				"--u43rampe": [FLOSS_POS + Vector3(5, 0.5, 7), FLOSS_POS, -0.1],
				"--u43berg": [INSELN[3].pos + Vector3(-25, 0.5, 36), INSELN[3].pos + Vector3(0, 10, 0), 0.2]}
			if views.has(a):
				var v: Array = views[a]
				build_all_near(v[0])
				local_player.position = v[0]
				var lk := (_flat(v[1]) - _flat(v[0])).normalized()
				local_player.yaw = atan2(-lk.x, -lk.z)
				local_player.pitch = v[2]
				if not local_player.first_person:
					local_player.toggle_view()
				if a == "--u43floss":
					local_player.toggle_view()
					_ride_start("floss", SEA_A, DOCK_END + Vector3(0, -0.05, 3.5), 5.0, 0.0)
					local_player.pitch = -0.25
					await get_tree().create_timer(2.6).timeout
					local_player.yaw = atan2(-lk.x, -lk.z) + 0.5
			elif a == "--u43seil":
				local_player.toggle_view()
				_ride_start("seil", seil_top() + Vector3(0, 1.3, 0), SEIL_TAL + Vector3(0, 1.3, 0), 8.0, 2.2)
				await get_tree().create_timer(3.0).timeout
				local_player.yaw = PI * 0.6
				local_player.pitch = -0.2
			elif a == "--u43mega":
				local_player.position = mega_pos() + Vector3(20, 0.5, 40)
				build_all_near(local_player.position)
				local_player.yaw = atan2(-(-10.0), -(-18.0)) * 1.0
				local_player.pitch = 0.4
			await get_tree().create_timer(2.0).timeout
		if a.begins_with("--u42") and local_player:  # Update 42: Auftraege, Jahreszeiten & Tiere
			prog.earned = 4.8e6
			prog.ms = 99
			unlocked_zone = maxi(unlocked_zone, 3)
			if a == "--u42brett" or a == "--u42tukan":
				local_player.position = AUF_POS + Vector3(2.2, 0.5, -5.5)
				var lb := (_flat(AUF_POS) - _flat(local_player.position)).normalized()
				local_player.yaw = atan2(-lb.x, -lb.z) - 0.3
				local_player.pitch = 0.05
				if a == "--u42tukan":
					local_player.yaw += 0.3
					await get_tree().create_timer(0.3).timeout
					tukan_fx(1, "Auftrag erledigt!")
					await get_tree().create_timer(2.6).timeout
			elif a == "--u42menu":
				_ensure_auftraege()
				prog.stempel = 7
				prog.pfad.p = 4.6 * int(prog.pfad.s)
				prog.pfad.got = 4
				prog.gross.have = 37
				inv[1] = {"fisch": 2, "harz": 4, "kokos": 3}
				_send_inv(1)
				open_overlay("auftraege")
			elif a.begins_with("--u42jz="):
				jz_force = int(a.split("=")[1])
				local_player.pitch = 0.12
			elif a == "--u42regen":
				local_player.pitch = 0.2
				_spawn_rainbow()
				rainbow_t = 45.0
			await get_tree().create_timer(1.2).timeout
		if a == "--u45band" and local_player:  # Update 45: Fritz' Band von vorne
			local_player.position = FIRE_POS + Vector3(1.6, 0.5, 0.8)
			var lk5 := (_flat(FIRE_POS + Vector3(5, 0, 0.5)) - _flat(local_player.position)).normalized()
			local_player.yaw = atan2(-lk5.x, -lk5.z)
			local_player.pitch = -0.05
			if not local_player.first_person:
				local_player.toggle_view()
		if a.begins_with("--u41") and local_player:  # Update 41: Musik & Freunde
			prog.earned = 4.8e6
			prog.ms = 99
			if a == "--u41radio":
				var mid := (RADIO_POS + drum_p) * 0.5
				local_player.position = mid + Vector3(3.6, 0.5, -0.6)
				var lk := (_flat(mid) - _flat(local_player.position)).normalized()
				local_player.yaw = atan2(-lk.x, -lk.z)
				local_player.pitch = -0.1
				if not local_player.first_person:
					local_player.toggle_view()
				juke.radio_file = "Holzfaeller-Hits.mp3"
			elif a == "--u41fahne":
				prog.wappen = [1, 2]
				_wappen_visual()
				local_player.position = FLAG_POS + Vector3(-3.0, 0.5, 5.0)
				var lf := (_flat(FLAG_POS + Vector3(1.3, 0, 0)) - _flat(local_player.position)).normalized()
				local_player.yaw = atan2(-lf.x, -lf.z)
				local_player.pitch = 0.45
				if not local_player.first_person:
					local_player.toggle_view()
			elif a == "--u41wappen":
				prog.wappen = [1, 2]
				_wappen_visual()
				open_overlay("wappen")
			elif a == "--u41team":
				open_overlay("team")
			elif a.begins_with("--u41tanz"):
				emote_fx(local_player.peer_id, 8 if a == "--u41tanzpolka" else (7 if a == "--u41tanzgitarre" else 6))
			await get_tree().create_timer(1.2).timeout
		if a.begins_with("--u39hand") and local_player:  # Update 39: Hand-Animation, --u39hand=T[,schleifen]
			prog.earned = 4.8e6
			prog.ms = 99
			var hp := a.substr(10).split(",") if a.length() > 10 else PackedStringArray(["1.2"])
			var c = load("res://craft3d.gd").new()
			var st := "schleifen" if hp.size() > 1 else "schmieden"
			c.setup(self, "Tool7", "Lava-Axt Stufe 36" if st == "schmieden" else "Frisch geschärft!", st)
			ui_root.add_child(c)
			c.freeze = float(hp[0])
			await get_tree().create_timer(0.8).timeout
		if a == "--u39mega" and local_player:  # Mega-Baum mit Lichtstrahl aus der Ferne
			prog.earned = 4.8e6
			prog.ms = 99
			unlocked_zone = MAX_ZONE
			var mp := mega_pos()
			local_player.position = mp + Vector3(25, 1, 150)
			local_player.yaw = atan2(-(mp.x - local_player.position.x), -(mp.z - local_player.position.z)) + 0.25
			local_player.pitch = 0.32
			await get_tree().create_timer(1.5).timeout
		if a == "--u39shop" and local_player:
			prog.earned = 4.8e6
			prog.ms = 99
			unlocked_zone = 3
			tool_level = 9
			money = 2.0e4
			open_overlay("schmiede")
			await get_tree().create_timer(0.8).timeout
		if a == "--u39ende" and local_player:
			prog.earned = 4.8e6
			prog.ms = 99
			ende_who = local_player.player_name
			open_overlay("ende")
			await get_tree().create_timer(0.8).timeout
		if a.begins_with("--u39waffen") and local_player:  # alle Werkzeuge und Waffen in einer Reihe vor der Kamera
			prog.earned = 4.8e6
			prog.ms = 99
			var row := Node3D.new()
			add_child(row)
			var base := local_player.global_position + Vector3(0, 0.6, -4.5)
			var names := []
			for i in TOOL_TIERS.size():
				names.append("Tool%d" % i)
			for w in WEAPONS:
				names.append(str(w.model))
			for i in names.size():
				var mi := MeshInstance3D.new()
				mi.mesh = glb_mesh("res://models/werkzeug.glb", names[i])
				mi.position = base + Vector3((i % 11 - 5) * 0.62, 1.7 - (i / 11) * 1.6, 0)
				mi.rotation = Vector3(0, PI / 2, 0)
				mi.scale = Vector3.ONE * 0.9
				row.add_child(mi)
			local_player.yaw = 0.0
			local_player.pitch = -0.05
			await get_tree().create_timer(0.8).timeout
		if a == "--brief":
			open_overlay("brief")
		if a.begins_with("--u62") and local_player:  # Update 62: Kontrollbilder Tiere
			prog["begl"] = {local_player.player_name: {"a": a.trim_prefix("--u62="), "g": 90.0, "f": 9, "n": "Mimi"}}
			prog["glaeser"] = 9
			tiere.pfau_fx()
			await get_tree().create_timer(1.5).timeout
		if a.begins_with("--u61") and local_player and specials.has(0):  # Update 61: Kontrollbilder Finale
			var s0: Dictionary = specials[0]
			local_player.global_position = _flat(s0.pos) + Vector3(0, 1, s0.r + 18.0)
			local_player.pitch = 0.1
			await get_tree().create_timer(0.6).timeout
			match a:
				"--u61nuss":
					var lp0: Vector3 = local_player.global_position
					finale.mega_attack("nuss", [lp0 + Vector3(2.5, 0, -3), lp0 + Vector3(-3, 0, -5), lp0 + Vector3(0.5, 0, -8), lp0 + Vector3(5, 0, -6)])
					await get_tree().create_timer(1.5).timeout
				"--u61welle":
					finale.mega_attack("welle", [])
					await get_tree().create_timer(0.5).timeout
				"--u61bar":
					finale.leiste(0.43, "Wurzelstrang", 0.6)
				"--u61flug":
					ende_who = local_player.player_name
					won = true
					finale.on_win(ende_who)
					finale.start_flight()
					await get_tree().create_timer(9.0).timeout
		if a == "--knall" and local_player:
			firework_fx(1, true)
			await get_tree().create_timer(0.35).timeout
	if "--toasts" in args:
		notify_local("Freund hat 12 Stämme verkauft: +340 Geld")
		notify_local("Ein Affe klaut Holz am Lager!")
		notify_local("Neues Werkzeug: Eisenaxt")
	if "--u85logs" in args and local_player:  # Update 85: Staemme in Zonenfarben
		var zl := [1, 3, 5, 7, 12, 18, 24]
		for k in zl.size():
			spawn_drop(900000 + k, local_player.global_position + Vector3(-3.0 + k, 0.3, -3.0), "holz", zl[k])
		set_carry(local_player.peer_id, 5, 100.0, PackedByteArray([3, 7, 12, 18, 24]))
	if "--u81" in args:  # Update 81: Upgrade-Banner + Glueckskarten
		gh.upg_moment("schaerfe", 5)
		if "--u81karten" in args:
			gh.karten = ["?", "?", "?"]
			gh.gezogen = -1
			open_overlay("karten")
			if "--u81auf" in args:
				gh.karte_auf(1, ["juwel", "schwung", "melonen"])
		await get_tree().create_timer(1.2).timeout
	await get_tree().create_timer(0.15).timeout
	for a in args:
		if a.begins_with("--reel="):  # Video-Aufnahme (Godot --write-movie): laenger laufen, kein Bild speichern
			await get_tree().create_timer(float(a.split("=")[1])).timeout
			get_tree().quit()
			return
	while "--u87sweep" in args and not sweep_fertig:
		await get_tree().create_timer(0.5).timeout
	for a in args:
		if a.begins_with("--wait="):  # Update 90: Kontrollbild erst nach S Sekunden
			await get_tree().create_timer(float(a.split("=")[1])).timeout
	for a in args:
		if a.begins_with("--werbung="):  # Update 167: Szenen für den Steam-Film
			var wb: Node = load("res://werbung.gd").new()
			wb.main = self
			add_child(wb)
			await wb.lauf(a.get_slice("=", 1))
			return
	if handwerk:
		await handwerk.shot(args)  # Update 113: --u113 Kontrollbilder, --u113check
	for ap in args:  # --posen=wunder,ruhm: nur diese Bilder
		if ap.begins_with("--posen="):
			var nur_p := Array(ap.get_slice("=", 1).split(","))
			shot_posen = shot_posen.filter(func(po): return nur_p.any(func(x): return str(po[0]).begins_with(x)))
	var formen: RefCounted = load("res://formen.gd").new(self) if Array(args).any(func(x): return x.begins_with("--formen")) else null
	if formen and "--formhud" in args and local_player:
		formen.hud_posen()
	if formen:
		formen.teilen()
	for a in args:
		if a.begins_with("--posen="):  # Runde 204: nur diese Bilder
			shot_posen = shot_posen.filter(func(q): return q[0] in a.trim_prefix("--posen=").split(","))
	for po in shot_posen:  # Update 99b: mehrere Kontrollbilder in einem Lauf (die Welt lädt nur einmal)
		await (po[1] as Callable).call()
		if formen:  # statt eines Bildes: Schrift auf allen Bildschirm-Formen nachmessen
			await formen.pruefe(po[0])
			continue
		await get_tree().create_timer(1.2).timeout
		var im := get_viewport().get_texture().get_image()
		if im:
			im.save_png("user://snap_%s.png" % po[0])
			print("SNAP ", po[0])
	var img := get_viewport().get_texture().get_image()
	if img:  # ohne Bildschirm (Pruef-Durchlauf headless) gibt es kein Bild
		img.save_png("user://shot.png")
	get_tree().quit()


# ---------------------------------------------------------------- Sichtbare Helfer im Camp

func _make_helper(kind: int) -> Node3D:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = glb_mesh("res://models/helfer.glb", "Helfer%d" % kind)  # art/helfer.py
	n.add_child(body)
	var arm := MeshInstance3D.new()
	arm.name = "arm"
	arm.mesh = glb_mesh("res://models/helfer.glb", "Arm%d" % kind)
	arm.position = _glb_cache["res://models/helfer.glb"]["Arm%d@pos" % kind]
	n.add_child(arm)
	if helfer2:
		helfer2.gesicht_dran(n, kind)  # Update 106: Laune im Gesicht
	return n


# ---------------------------------------------------------------- Sammelbuch, Login-Bonus, Combo
# Alles host-seitig im Team-Spielstand ("prog"). Das Sammelbuch bleibt auch nach dem Prestige.

const STREAK_GIFTS := ["", "kokos", "melone", "kokos", "banane", "melone", "juwel", "gold"]
var prog := {}
var combo := {}  # peer -> [anzahl, letzter_treffer_ms]
var domino_count := {}
var my_combo := 0
var my_combo_t := 0.0


func _prog_default() -> Dictionary:
	return {"book": {}, "streak": 0, "lday": "", "lager_v": LP.VERSION, "boni": 1}


func _today() -> String:
	return Time.get_date_string_from_system()


## Alle Eintraege des Sammelbuchs: [Schluessel, Name, Icon]
func book_entries() -> Array:
	var out := []
	for z in range(1, ZONES.size()):
		out.append(["holz_%d" % z, ZONES[z].wood, "riesenpilz" if z == MAX_ZONE + 1 else "ha_%d" % z])
	out.append(["inseln", "Mit dem Floß zu den Inseln", "floss"])
	out.append(["aussicht", "Aussichtsturm im Dschungel-Dorf", "insel"])
	out.append(["seilbahn", "Seilbahn vom Schnee-Berg", "insel"])
	for k in ETAGEN.size():
		out.append(["etage_%d" % (k + 1), "Mine Etage %d: %s" % [k + 1, ETAGEN[k].name], "mine"])
	out.append(["grotte", "Geheime Grotte hinter dem Wasserfall", "mine"])
	out.append(["zwerge", "In der Zwergen-Schmiede geschmiedet", "zwerge"])
	out.append(["band", "Fritz' Band zugehört", "band"])
	out.append(["skelett", "Untoten Zwerg zerbröselt", "skelettzwerg"])
	for i in BOSSES.size():
		out.append(["boss_%d" % i, BOSSES[i].name, "st_trophaeen"])
	out.append(["goldbaum", "Goldbaum", "st_truhe"])
	out.append(["juwelbaum", "Juwelenbaum", "x_tempel"])
	out.append(["affe", "Banditen-Affe K.O.", "affe"])
	out.append(["goldaffe", "Goldaffe erwischt", "affe"])
	out.append(["koenig", "Tribut beim Affen-König", "affenkoenig"])
	out.append(["ent", "Wald-Ent gefällt", "ent"])
	out.append(["waechter", "Wächter-Baum gefällt", "x_waechter"])  # Update 72
	out.append(["expedition", "Expedition ins Nebeltal geschafft", "x_waechter"])
	out.append(["nebelriese", "Nebel-Riese gefällt", "x_waechter"])  # Update 116
	out.append(["gross", "Großauftrag geschafft", "auftrag"])
	for k in ITEMS:
		out.append(["item_" + k, ITEMS[k].name, "item_" + k if ResourceLoader.exists(PLATTFORM.bild("item_" + k)) else ""])
	for i in WEAPONS.size():
		out.append(["waffe_%d" % i, WEAPONS[i].name, str(WEAPONS[i].model).to_lower()])
	for i in hmarkt.ARTEN:  # der Drohnen-Schwarm bewirbt sich nie
		out.append(["helfer%d" % i, HELPERS[i].name, "helfer%d" % i])
	return out


func book_mult() -> float:
	return 1.0 + 0.02 * book_bonus()  # Entdeckungen +2 % Geld, für immer


## Einträge mit Geld-Bonus (1). Selbst gebaute und geschenkte Sachen stehen nur im Buch (0), sonst wäre das Tempo weg.
func book_bonus() -> int:
	return prog.get("book", {}).values().filter(func(v): return int(v) > 0).size()


func book_add(key: String) -> void:
	if not multiplayer.is_server() or int(prog.get("book", {}).get(key, 0)) > 0:
		return
	prog.book[key] = 1
	var nm := key
	for e in book_entries():
		if e[0] == key:
			nm = e[1]
	notify.rpc("NEU IM SAMMELBUCH: %s!  (+2%% Geld für immer, jetzt +%d%%)" % [nm, book_bonus() * 2])
	sync_prog.rpc(prog)
	play_fanfare.rpc()


@rpc("authority", "call_local", "reliable")
func play_fanfare() -> void:
	eigenklang.gross()  # Update 187: die eigene Melodie
	if local_player and is_instance_valid(local_player):
		confetti_at(local_player.global_position + Vector3(0, 2.5, 0))


func confetti_at(pos: Vector3) -> void:
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.amount = 40
	c.lifetime = 1.6
	c.explosiveness = 0.95
	c.direction = Vector3.UP
	c.spread = 70.0
	c.initial_velocity_min = 4.0
	c.initial_velocity_max = 7.0
	c.gravity = Vector3(0, -9, 0)
	var m := BoxMesh.new()
	m.size = Vector3(0.12, 0.12, 0.02)
	c.mesh = m
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	c.material_override = mat
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.3, 0.8, 1)])
	c.color_initial_ramp = g
	c.position = pos
	add_child(c)
	c.emitting = true
	get_tree().create_timer(2.5).timeout.connect(c.queue_free)


@rpc("authority", "call_local", "reliable")
func sync_prog(d: Dictionary) -> void:
	prog = d
	boni_frisch()
	if Time.get_ticks_msec() - last_click_ms < 2500:
		overlay_jetzt = true  # Antwort auf meinen Klick (z. B. Upgrade gekauft): neuen Preis gleich zeigen
	if werkstatt:
		werkstatt.zelt_visuals()
		werkstatt._puz_visual()
	if aexte:
		aexte.refresh_walls()
	if finale:
		finale.refresh()
	if geschichten:
		geschichten.refresh()
	if overlay_kind in ["opa", "tierhaus", "inventar", "fritz"] or (overlay_kind == "aexte" and aexte.forge_id < 0):
		fen_takt.pause = minf(fen_takt.pause, fen_takt.kosten)  # Sync kommt oft: teure Fenster nicht jedes Mal umbauen
	_geheim_visual()
	_wappen_visual()


## Host: einmal pro Kalendertag Login-Bonus mit Serie
func _prog_day_check() -> void:
	if not in_game or not multiplayer.is_server():
		return
	var today := _today()
	_ensure_orders()
	if prog.lday != today:
		var yesterday := Time.get_date_string_from_unix_time(Time.get_unix_time_from_system() - 86400)
		prog.streak = (int(prog.streak) + 1) if prog.lday == yesterday else 1
		prog.lday = today
		var day := (int(prog.streak) - 1) % 7 + 1
		var gift := zone_value(unlocked_zone) * 4.0 * day * lohn_mult()
		money += gift
		var item: String = STREAK_GIFTS[day]
		for peer in _all_peers():
			_give(peer, item, 1 if day < 7 else 2)
		_send_team(0, "TAGES-BONUS Tag %d (Serie: %d Tage)! +%s Geld und %s für alle. Kommt am nächsten echten Tag wieder, dann gibt es mehr!" % [day, int(prog.streak), fmt(gift), ITEMS[item].name])
		play_fanfare.rpc()
	sync_prog.rpc(prog)


func _all_peers() -> Array:
	var out := []
	for pl in players_node.get_children():
		out.append(pl.peer_id)
	return out


func prog_event(kind: String, amount: float) -> void:
	if not multiplayer.is_server() or prog.is_empty():
		return
	var changed := false
	_auf_event(kind, amount)  # Update 42: Grossauftrag und Jahreszeiten-Pfad
	if funktionen and kind != "baeume":
		funktionen.affentheater.tat(kind, _pname(int(last_hit.keys().back()) if not last_hit.is_empty() else 1), amount)  # Update 163
	if kind == "holz":
		geschichten.auftrag("holz", int(amount))
	if kind == "baeume":
		changed = _add_xp(amount * (1.0 + 0.1 * u("xp")))  # Update 115: 1 XP je Baum, nicht mehr mal Zone
	elif kind == "geld":
		changed = _milestone_check(amount)
	if funktionen and funktionen.rueckkehr.zaehlen(kind, amount):  # Ziel für heute
		changed = true
	if changed and (kind != "geld" or Engine.get_process_frames() % 60 == 0):
		sync_prog.rpc(prog)


## Combo: wer schnell hintereinander trifft, haut staerker (bis +50 %)
const COMBO_STEP := 0.005


## bis hierhin wächst der Combo-Schaden
func combo_max() -> int:
	return 50 + 10 * u("combo") + (20 if wunder_wach(20) else 0)


## Wie lange die Combo ohne Treffer hält (Upgrade "Langer Atem")
func combo_ms() -> int:
	return 2500 + 400 * u("atem")


func _combo_hit(peer: int, now: int) -> float:
	var c: Array = combo.get(peer, [0, 0])
	c[0] = (int(c[0]) + 1) if now - int(c[1]) < combo_ms() else 1
	c[1] = now
	combo[peer] = c
	_record("combo", float(c[0]), peer)
	if int(c[0]) >= 5:
		geschichten.auftrag("combo", 1)
		if peer == 1:
			show_combo(int(c[0]))
		else:
			show_combo.rpc_id(peer, int(c[0]))
	return 1.0 + minf(int(c[0]), combo_max()) * COMBO_STEP  # v33: halb so stark, max +25 %


@rpc("authority", "unreliable")
func show_combo(n: int) -> void:
	if n > my_combo and my_combo_t > 0.0 and my_combo_t < 0.4 * u("atem"):
		faehig.atem_fx()
	my_combo = n
	my_combo_t = combo_ms() / 1000.0
	if combo_label:
		combo_label.text = "COMBO x%d\n+%d%% Schaden" % [n, int(minf(n, combo_max()) * COMBO_STEP * 100.0)]
		combo_label.visible = true
		combo_label.pivot_offset = Vector2(0.0, combo_label.size.y * 0.5)
		combo_label.modulate = hg.KOMBO_FARBE[clampi(n / 15, 0, 3)]
		combo_gross = 0.8 + 0.4 * minf(1.0, n / 50.0)  # wächst mit der Serie
		combo_puls = maxf(combo_puls, 0.45 if n % 10 == 0 else 0.12)
		if n % 10 == 0:
			play_sfx("ping", null, -8.0, COIN_SCALE[clampi(n / 10 - 1, 0, 7)] * 0.75)


var combo_gross := 1.0
var combo_puls := 0.0


func _combo_tick(delta: float) -> void:
	if my_combo_t > 0.0:
		my_combo_t -= delta
		if combo_label:
			combo_puls = move_toward(combo_puls, 0.0, delta * 2.0)
			combo_label.scale = Vector2.ONE * (combo_gross + combo_puls)
			combo_label.rotation = -0.04 - combo_puls * 0.12
			combo_label.modulate.a = clampf(my_combo_t / 0.5, 0.0, 1.0)  # läuft sichtbar aus
		if my_combo_t <= 0.0 and combo_label:
			combo_label.visible = false


# ---------------------------------------------------------------- Welt-Ereignisse (alle 6-10 Minuten)

const EVENTS := {
	"rausch": {"name": "HOLZRAUSCH", "text": "60 Sekunden lang ist alles Holz DOPPELT so viel wert!", "secs": 60.0},
	"goldregen": {"name": "GOLDREGEN", "text": "Goldene Blätter fallen vom Himmel. Sammelt das Goldholz ein!", "secs": 45.0},
	"gewitter": {"name": "GEWITTER", "text": "Blitze fällen Bäume! Steht nicht drunter... oder doch, für Domino!", "secs": 70.0},
	"meteor": {"name": "METEORIT", "text": "Ein Stern ist im Wald eingeschlagen! Folgt dem Punkt: dort wächst ein Goldbaum.", "secs": 60.0},
	"erdbeben": {"name": "ERDBEBEN", "text": "Die Erde bebt! Bäume rund um euch werden locker und brauchen nur noch halb so viele Schläge.", "secs": 40.0},
	"ausbruch": {"name": "VULKANAUSBRUCH", "text": "Der Vulkan spuckt glühende Steine! Sie kühlen zu wertvollem Obsidian ab. Lauft hin und sammelt!", "secs": 75.0},
	"nebel": {"name": "NEBELTAG", "text": "Dichter Nebel! Der Händler zahlt 30 % mehr für alles Holz. Bleibt zusammen.", "secs": 120.0},
	"finsternis": {"name": "SONNENFINSTERNIS", "text": "Der Mond schiebt sich vor die Sonne! Im Wald gehen Blumen auf, die man sonst nie sieht. Und alle bekommen den Nachtschicht-Bonus.", "secs": 110.0},
	"affenparty": {"name": "AFFEN-PARTY", "text": "Die Affen feiern auf dem Festplatz! Alle verdienen 20 % mehr.", "secs": 60.0},
	"regen": {"name": "DSCHUNGELREGEN", "text": "Überall sprießen Pilze aus dem Boden. Sammeln! Ganz selten: Goldpilze.", "secs": 90.0},
}
var world_event := ""
var event_left := 0.0
var event_acc := 420.0
var event_fx_acc := 0.0
var rain: CPUParticles3D
var event_flash := 0.0


func _event_tick(delta: float) -> void:
	if world_event == "":
		if grossmomente and grossmomente.belegt():  # Update 165: nie zwei Sachen auf einmal
			return
		if unlocked_zone >= 2:  # Update 178: erst ankommen, dann Ereignisse
			event_acc -= delta
		if event_acc <= 0.0 and players_node.get_child_count() > 0:
			event_acc = randf_range(360.0, 600.0)
			var k: String = funktionen.wetterhaus.ziehen() if funktionen else EVENTS.keys()[randi() % EVENTS.size()]  # Wetterstation kennt es schon vorher
			if k == "ausbruch" and unlocked_zone < VULKAN_ZONE:  # Update 37: Vulkan erst ab seiner Zone
				k = "erdbeben"
			if k == "finsternis" and is_night():  # Update 66: nur am Tag
				k = "nebel"
			set_event.rpc(k, float(EVENTS[k].secs) * (1.0 + 0.15 * u("ereignis")))
		return
	event_left -= delta
	if event_left <= 0.0:
		set_event.rpc("", 0.0)
		return
	event_fx_acc -= delta
	if event_fx_acc > 0.0:
		return
	var pls := players_node.get_children()
	if pls.is_empty():
		return
	var pl: Node3D = pls[randi() % pls.size()]
	match world_event:
		"erdbeben", "ausbruch":
			_vulkan_event_step(pls)
		"meteor":
			event_fx_acc = 999.0  # nur ein Einschlag pro Ereignis
			var mz := clampi(zone_at(pl.global_position), 1, unlocked_zone)
			var mp := _polar(mz, randf() * TAU, randf_range(0.3, 0.7))
			mp = draussen.himmel.einschlag(mp)  # Update 171: manchmal bleibt ein Sternstein im Krater liegen
			meteor_fx.rpc(mp, 2.2)
			if not anfangs_ruhe():
				_spawn_random_special("gold", draussen.himmel.goldbaum(mp))
		"regen":
			event_fx_acc = 2.0
			var ppos := _flat(pl.global_position) + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14))
			_server_spawn_drop(ppos, "goldpilz" if randf() < 0.04 else "pilz", 0)
		"goldregen":
			event_fx_acc = 1.2
			var pos := _flat(pl.global_position) + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
			_server_spawn_drop(pos, "holz", zone_value(unlocked_zone) * 6.0, unlocked_zone)
		"gewitter":
			event_fx_acc = randf_range(4.0, 7.0)
			var best := -1
			var bd := 1e9
			var pp := _flat(pl.global_position)
			var k0 := Vector2i(floori(pp.x / CHUNK), floori(pp.z / CHUNK))
			for j in chunk_trees.get(k0, PackedInt32Array()):
				if t_state[j] != 0 or t_zone[j] == 0 or t_zone[j] > unlocked_zone:
					continue
				var d := tree_pos(j).distance_to(pp)
				if d > 8.0 and d < 30.0 and d + randf() * 10.0 < bd:
					bd = d + randf() * 10.0
					best = j
			if best >= 0:
				var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
				lightning.rpc(tree_pos(best))
				t_state[best] = 1
				fell_tree.rpc(best, dir)
				_after_fall(best, dir, pl.peer_id)


@rpc("authority", "call_local", "reliable")
func set_event(k: String, secs: float) -> void:
	world_event = k
	event_left = secs
	event_fx_acc = 0.0
	if k == "":
		notify_local("Das Ereignis ist vorbei.")
		return
	show_banner(EVENTS[k].name, EVENTS[k].text)
	play_sfx("fanfare", null, -4.0)


@rpc("authority", "call_local", "unreliable")
func lightning(pos: Vector3) -> void:
	event_flash = 1.0
	play_sfx("donner", pos, -2.0, 1.0)
	play_sfx("knack", pos, -5.0, 0.6)
	var bolt := MeshInstance3D.new()
	bolt.mesh = _cyl(0.15, 0.4, 40.0, 5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 0.9, 1.0)
	m.emission_enabled = true
	m.emission = Color(0.7, 0.8, 1.0)
	m.emission_energy_multiplier = 1.0 if cfg.sanft else 6.0
	bolt.material_override = m
	bolt.position = pos + Vector3(0, 20, 0)
	add_child(bolt)
	get_tree().create_timer(0.18).timeout.connect(bolt.queue_free)


## Regen/Goldblaetter um den Spieler, dunkler Himmel und Blitz-Licht
func _event_visuals() -> void:
	if rain == null:
		rain = CPUParticles3D.new()
		rain.amount = 300 if mobile else 700  # jeder Tropfen wird auf dem Prozessor gerechnet
		rain.lifetime = 0.95
		rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		rain.emission_box_extents = Vector3(16, 3, 16)
		rain.direction = Vector3(0.06, -1, 0.03)
		rain.spread = 1.0
		rain.initial_velocity_min = 17.0
		rain.initial_velocity_max = 21.0
		rain.gravity = Vector3(0, -4, 0)
		var qm := QuadMesh.new()  # dünne Fäden, zur Kamera gedreht, nah an der Kamera ausgeblendet
		qm.size = Vector2(0.014, 0.75)
		rain.mesh = qm
		rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		rm.albedo_color = Color(0.72, 0.82, 0.94, 0.34)
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		rm.distance_fade_min_distance = 0.8
		rm.distance_fade_max_distance = 3.0
		rain.material_override = rm
		rain.emitting = false
		add_child(rain)
	var draus: bool = local_player != null and is_instance_valid(local_player) and cave_of(local_player.global_position) < 0 and not (draussen and draussen.spaet.dinge[25].drinnen())  # unter Tage und im Mega-Baum regnet es nicht
	var on: bool = in_game and draus and (world_event in ["gewitter", "regen"] or (draussen != null and draussen.klima.regnet() and not grossmomente.still()) or (draussen != null and draussen.wald.sturm > 0.9) or (grossmomente != null and grossmomente.regnet()))  # Update 122: Regenzeit, Update 165: Sturm am Mega-Baum
	rain.emitting = on and not (draussen and draussen.insel.winterlich())  # Update 166: auf der Winterinsel schneit es
	if on and local_player and is_instance_valid(local_player):
		rain.global_position = local_player.global_position + Vector3(0, 16, 0)
	_goldregen_visuals(in_game and draus and world_event == "goldregen")
	if leaf_shader:  # Update 57: Sturm schuettelt die Kronen, langsam ueberblenden
		var wt: float = {"gewitter": 2.6, "regen": 1.6}.get(world_event, 1.0) + (welt3.boe_wind() if welt3 else 0.0) + draussen.wald.wind - 1.0  # Update 91: Boeen, Update 160: Wind der Zone
		wind_now = move_toward(wind_now, wt, licht_dt * 0.6)
		leaf_shader.set_shader_parameter("wind", wind_now)
	if world_event == "regen" or (world_event == "" and draussen and (draussen.klima.regnet() or grossmomente.regnet())):
		sun.light_energy *= 0.6
	if grossmomente:
		grossmomente.licht()  # Update 165: grauer Himmel beim großen Regen
	if world_event == "gewitter":
		sun.light_energy *= 0.3
		env_res.ambient_light_energy *= 0.55
		sky_res.sky_top_color = sky_res.sky_top_color.lerp(Color(0.12, 0.13, 0.17), 0.85)
		sky_res.sky_horizon_color = sky_res.sky_horizon_color.lerp(Color(0.28, 0.3, 0.34), 0.85)
		sky_res.ground_horizon_color = sky_res.sky_horizon_color
		env_res.fog_light_color = env_res.fog_light_color.lerp(Color(0.25, 0.27, 0.32), 0.85)
	if event_flash > 0.0:
		event_flash = maxf(0.0, event_flash - licht_dt * 4.0)
		env_res.ambient_light_energy += event_flash * (0.4 if cfg.sanft else 3.0)


var _glm: StandardMaterial3D


## Update 85: Stamm-Material in der Rindenfarbe seiner Zone (Schnittflaechen mit Jahresringen)
var _log_mats := {}
func log_mat_z(z: int) -> Material:
	z = clampi(z, 0, ZONES.size() - 1)
	if not _log_mats.has(z):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/stamm.gdshader")
		var b: Color = ZONES[maxi(z, 1)].bark
		m.set_shader_parameter("bark", b)
		m.set_shader_parameter("holz", Color(0.88, 0.7, 0.46).lerp(b.lightened(0.45), 0.2))
		_log_mats[z] = m
	return _log_mats[z]


func _goldlog_mat() -> StandardMaterial3D:
	if _glm == null:
		_glm = StandardMaterial3D.new()
		_glm.albedo_color = Color(1.0, 0.78, 0.25)
		_glm.metallic = 0.85
		_glm.roughness = 0.3
		_glm.emission_enabled = true
		_glm.emission = Color(1.0, 0.65, 0.1)
		_glm.emission_energy_multiplier = 0.35
		pixelize_mat(_glm, 0.8)
	return _glm


## Update 51 (Adrian: "goldregen schoener"): goldene Blaetter, die sich drehend herabsegeln, Glitzer-Funken,
## warmes goldenes Licht und Staemme, die golden glaenzen und beim Landen klimpern.
var gold_fx: Node3D
var gold_light := 0.0


func _gold_leaf_tex() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var u := (x - 7.5) / 7.5
			var v := (y - 7.5) / 7.5
			var inside := u * u + pow(v * 1.6, 2.0) * (1.0 + 0.3 * u) < 1.0
			if not inside:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var l := 0.85 + 0.15 * (1.0 - (u + v) * 0.5)
			if absf(v) < 0.08:
				l *= 0.8  # Mittelrippe
			img.set_pixel(x, y, Color(1.0 * l, 0.82 * l, 0.3 * l, 1.0))
	return ImageTexture.create_from_image(img)


func _goldregen_visuals(on: bool) -> void:
	if gold_fx == null:
		if not on:
			return
		gold_fx = Node3D.new()
		add_child(gold_fx)
		var leaves := CPUParticles3D.new()
		leaves.name = "Blaetter"
		var qm := QuadMesh.new()
		qm.size = Vector2(0.42, 0.42)
		leaves.mesh = qm
		var lm := StandardMaterial3D.new()
		lm.albedo_texture = _gold_leaf_tex()
		lm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		lm.cull_mode = BaseMaterial3D.CULL_DISABLED
		lm.vertex_color_use_as_albedo = true
		lm.emission_enabled = true
		lm.emission = Color(1.0, 0.7, 0.15)
		lm.emission_energy_multiplier = 0.55
		lm.metallic = 0.6
		lm.roughness = 0.25
		leaves.material_override = lm
		leaves.amount = 320
		leaves.lifetime = 7.0
		leaves.preprocess = 3.0
		leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		leaves.emission_box_extents = Vector3(18, 2, 18)
		leaves.direction = Vector3(0.3, -1, 0.1)
		leaves.spread = 35.0
		leaves.gravity = Vector3(0.25, -0.9, 0.0)
		leaves.initial_velocity_min = 0.4
		leaves.initial_velocity_max = 1.4
		leaves.tangential_accel_min = -0.6
		leaves.tangential_accel_max = 0.6
		leaves.particle_flag_rotate_y = true
		leaves.angular_velocity_min = -160.0
		leaves.angular_velocity_max = 160.0
		leaves.angle_max = 360.0
		leaves.scale_amount_min = 0.6
		leaves.scale_amount_max = 1.5
		leaves.hue_variation_min = -0.04
		leaves.hue_variation_max = 0.04
		var lg := Gradient.new()
		lg.set_color(0, Color(1.0, 0.95, 0.6, 1.0))
		lg.set_color(1, Color(1.0, 0.62, 0.12, 1.0))
		leaves.color_ramp = lg
		gold_fx.add_child(leaves)
		var spark := CPUParticles3D.new()
		spark.name = "Funken"
		var sq := QuadMesh.new()
		sq.size = Vector2(0.09, 0.09)
		spark.mesh = sq
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.vertex_color_use_as_albedo = true
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		spark.material_override = sm
		spark.amount = 160
		spark.lifetime = 1.6
		spark.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		spark.emission_box_extents = Vector3(14, 6, 14)
		spark.gravity = Vector3(0, -0.4, 0)
		spark.initial_velocity_max = 0.3
		var sc := Curve.new()  # Funkeln: an, aus
		sc.add_point(Vector2(0, 0))
		sc.add_point(Vector2(0.3, 1))
		sc.add_point(Vector2(0.6, 0.2))
		sc.add_point(Vector2(0.8, 1))
		sc.add_point(Vector2(1, 0))
		spark.scale_amount_curve = sc
		spark.scale_amount_min = 0.6
		spark.scale_amount_max = 1.8
		var sg := Gradient.new()
		sg.set_color(0, Color(1, 1, 0.85, 1))
		sg.set_color(1, Color(1, 0.75, 0.2, 0))
		spark.color_ramp = sg
		gold_fx.add_child(spark)
	for c in gold_fx.get_children():
		(c as CPUParticles3D).emitting = on
	if on and local_player and is_instance_valid(local_player):
		gold_fx.global_position = local_player.global_position + Vector3(0, 10, 0)
		gold_fx.get_node("Funken").position = Vector3(0, -7, 0)
	gold_light = move_toward(gold_light, 1.0 if on else 0.0, licht_dt * 0.5)
	if gold_light > 0.0:  # warmes goldenes Licht, langsam ein- und ausgeblendet
		sun.light_color = sun.light_color.lerp(Color(1.0, 0.8, 0.45), 0.6 * gold_light)
		env_res.ambient_light_color = env_res.ambient_light_color.lerp(Color(1.0, 0.85, 0.5), 0.35 * gold_light)
		sky_res.sky_horizon_color = sky_res.sky_horizon_color.lerp(Color(1.0, 0.78, 0.4), 0.5 * gold_light)
		sky_res.ground_horizon_color = sky_res.sky_horizon_color
		env_res.fog_light_color = env_res.fog_light_color.lerp(Color(1.0, 0.82, 0.5), 0.45 * gold_light)


## Große Tafel oben in der Mitte (Ereignisse), meldungen.gd zeigt eine nach der anderen
func show_banner(title: String, sub: String) -> void:
	meld.gross(title, sub)


## Juwelenbaum: rennt vor dem naechsten Spieler weg (Host bewegt, alle sehen ihn huepfen)
func _juwel_flee(delta: float) -> void:
	flee_acc -= delta
	if flee_acc > 0.0:
		return
	flee_acc = 0.25
	for id in specials:
		var s: Dictionary = specials[id]
		if s.type != "juwel" or s.hp <= 0.0:
			continue
		var near: Node3D = null
		var nd := 18.0
		for pl in players_node.get_children():
			var d := _flat(pl.global_position).distance_to(_flat(s.pos))
			if d < nd:
				nd = d
				near = pl
		if near == null:
			continue
		var away := _flat(s.pos) - _flat(near.global_position)
		away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
		for turn in [0.0, 0.8, -0.8, 1.6, -1.6, PI]:  # nicht in gesperrte Zonen oder ins Camp rennen
			var np: Vector3 = s.pos + away.rotated(Vector3.UP, turn) * 1.0
			var z := zone_at(np)
			if z >= 1 and z <= unlocked_zone:
				s.pos = np
				break
		move_special.rpc(id, s.pos)


@rpc("authority", "call_local", "unreliable")
func move_special(id: int, pos: Vector3) -> void:
	if not specials.has(id):
		return
	var s: Dictionary = specials[id]
	s.pos = pos
	var n: Node3D = s.node
	if not is_instance_valid(n):
		return
	if s.type == "ent":  # Update 40: Ent stapft, huepft nicht
		var dir: Vector3 = _flat(pos) - _flat(n.position)
		if dir.length() > 0.05:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-dir.x, -dir.z), 0.5)
		s.walk = 0.7
		create_tween().tween_property(n, "position", pos, ENT_STEP_T)
		return
	var tw := create_tween()
	tw.tween_property(n, "position", pos, 0.25)
	var hop := create_tween()  # kleiner Huepfer bei jedem Schritt
	hop.tween_property(s.pivot, "position:y", 0.6, 0.1).set_ease(Tween.EASE_OUT)
	hop.tween_property(s.pivot, "position:y", 0.0, 0.15).set_ease(Tween.EASE_IN)


# ---------------------------------------------------------------- Version 11: Begleiter-Papagei "Paco"

const PARROT_MAX := 6
const PARROT_TALK := ["Kraaa! Holz! Holz!", "Paco will Kekse!", "Fleißig, fleißig!", "Kraaa! Reich werden!", "Achtung, Affe!", "Noch ein Baum! Noch einer!",
	"Paco ist der Beste!", "Domino! Domino!", "Krraa... Säge laut!", "Gold glänzt! Kraa!"]
var parrots := {}      # peer -> {node, wl, wr, label, fly_to, t, talk}
var parrot_acc := 3.0


func papagei_lvl() -> int:
	return int(prog.get("papagei", 0))


func papagei_price() -> float:
	return preis_heute(1500.0 * pow(12.0, papagei_lvl()))


func parrot_interval(lvl: int) -> float:
	return maxf(1.0, 9.0 - lvl * 1.3 - 0.3 * u("papagei"))


## Host: jeder Papagei holt das naechste Holz (3-25 m), wenn der Rucksack Platz hat
func _parrot_tick(delta: float) -> void:
	if papagei_lvl() <= 0:
		return
	parrot_acc -= delta
	if parrot_acc > 0.0:
		return
	parrot_acc = parrot_interval(papagei_lvl())
	for pl in players_node.get_children():
		var peer: int = pl.peer_id
		if int(carry.get(peer, 0)) >= bag_cap(peer):
			continue
		var best := -1
		var bd := 25.0
		var pp := _flat(pl.global_position)
		for id in drops:
			if drops[id].type != "holz" or int(drops[id].get("von", 0)) == peer:
				continue
			var d := _flat(drops[id].node.global_position).distance_to(pp)
			if d > 3.0 and d < bd:
				bd = d
				best = id
		if best >= 0:
			parrot_fetch.rpc(peer, drops[best].node.global_position)
			_server_take(peer, best)


@rpc("authority", "call_local", "unreliable")
func parrot_fetch(peer: int, pos: Vector3) -> void:
	if parrots.has(peer):
		parrots[peer].fly_to = pos
		parrots[peer].t = 0.0
		if randf() < 0.3:
			_parrot_say(parrots[peer], "Holz! Holz!")


func _parrot_say(pa: Dictionary, text: String) -> void:
	pa.label.text = text
	pa.label.visible = true
	pa.talk = 2.5


## Alle: Papageien sitzen auf der Schulter, fliegen zum Holz und zurueck, flattern und plappern
func _parrot_visuals(delta: float) -> void:
	if papagei_lvl() <= 0 or not in_game:
		for peer in parrots:
			parrots[peer].node.queue_free()
		parrots.clear()
		return
	for pl in players_node.get_children():
		var peer: int = pl.peer_id
		if not parrots.has(peer):
			var n := Node3D.new()
			add_child(n)
			n.scale = Vector3.ONE * 0.6  # Figuren-Baukasten: Schulter-Papagei ca. 0.35 m Körper statt 0.8 m, sitzt auf der Schulter (1.24)
			var body := MeshInstance3D.new()
			body.mesh = glb_mesh("res://models/papagei.glb", "Papagei")  # art/papagei.py
			n.add_child(body)
			var wl := MeshInstance3D.new()
			wl.mesh = glb_mesh("res://models/papagei.glb", "PWingL")
			wl.position = Vector3(-0.1, 0.28, 0)
			n.add_child(wl)
			var wr := MeshInstance3D.new()
			wr.mesh = glb_mesh("res://models/papagei.glb", "PWingR")
			wr.position = Vector3(0.1, 0.28, 0)
			n.add_child(wr)
			var lb := Label3D.new()
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.font_size = 40
			lb.outline_size = 10
			lb.position = Vector3(0, 0.9, 0)
			lb.visible = false
			lb.no_depth_test = true
			n.add_child(lb)
			parrots[peer] = {"node": n, "wl": wl, "wr": wr, "label": lb, "fly_to": Vector3.INF, "t": 0.0, "talk": randf_range(10.0, 30.0)}
		var pa: Dictionary = parrots[peer]
		var n: Node3D = pa.node
		var yaw: float = pl.yaw
		var shoulder: Vector3 = pl.global_position + Vector3(0, 1.24, 0) + Vector3(cos(yaw), 0, -sin(yaw)) * 0.32 + Vector3(sin(yaw), 0, cos(yaw)) * 0.06
		var target := shoulder
		var flying := false
		if pa.fly_to != Vector3.INF:
			pa.t += delta
			flying = true
			if pa.t < 0.7:  # hin
				target = pa.fly_to + Vector3(0, 0.6 + sin(pa.t * 4.5) * 1.5, 0)
			elif pa.t < 1.6:  # zurueck
				target = shoulder + Vector3(0, sin((pa.t - 0.7) * 3.5) * 1.5, 0)
			else:
				pa.fly_to = Vector3.INF
		var k := clampf(delta * (9.0 if flying else 20.0), 0.0, 1.0)
		var prev := n.global_position
		n.global_position = n.global_position.lerp(target, k)
		if not flying and n.global_position.distance_to(shoulder) < 1.5:
			n.global_position = shoulder  # sitzt fest auf der Schulter, kein Hinterherschweben beim Rennen/Springen
		# in der Ego-Sicht den eigenen Papagei nur beim Fliegen zeigen (sonst klebt er im Bild)
		n.visible = flying or not (pl == local_player and pl.first_person)
		var mv := n.global_position - prev
		if flying and Vector2(mv.x, mv.z).length() > 0.01:
			n.rotation.y = atan2(-mv.x, -mv.z)
		elif not flying:
			n.rotation.y = yaw
		var flap := sin(Time.get_ticks_msec() * (0.045 if flying else 0.004)) * (1.1 if flying else 0.12)
		pa.wl.rotation.y = 0.0
		pa.wl.rotation.z = -flap
		pa.wr.rotation.z = flap
		pa.talk -= delta
		if pa.talk <= 0.0:
			if pa.label.visible:
				pa.label.visible = false
				pa.talk = randf_range(20.0, 45.0)
			else:
				_parrot_say(pa, funktionen.tierlehre.paco_satz())
	for peer in parrots.keys():
		if _player(peer) == null:
			parrots[peer].node.queue_free()
			parrots.erase(peer)


# ---------------------------------------------------------------- Version 12: Angelteich

const FISH_TABLE := [["stiefel", 0.15, 0.0], ["fisch", 0.6, 0.3], ["goldfisch", 0.25, 1.6]]  # v29: Angeln war besser als Holzhacken  # Art, Chance, Geld x Zonenwert
var fish_state := ""   # "", "wait", "bite"
var fish_t := 0.0
var fish_msg := ""
var fish_last := {}    # Host: peer -> ms


func _build_teich(camp: Node3D) -> void:
	var st := _station("teich", camp)
	_dress(st, "Teich", [], "res://models/teich.glb")  # art/teich.py
	var l := _label("ANGELTEICH\n[E] Angel auswerfen", Vector3(0, 3.2, 0), st, 80)
	l.name = "lbl"


func _fill_teich() -> void:
	overlay_title.text = "ANGELTEICH"
	match fish_state:
		"":
			guistil.kachel(overlay_body, "item_fisch", Color(0.5, 0.75, 1.0), fish_msg if fish_msg != "" else "Wirf die Angel aus", "Warte, bis es beißt. Dann schnell ziehen!", [["Auswerfen", true, func():
				fish_state = "wait"
				fish_t = randf_range(1.5, 4.5)
				fish_msg = ""
				_fill_overlay()]], "card", -1, true)
		"wait":
			guistil.kachel(overlay_body, "item_fisch", Color(0.5, 0.75, 1.0), "Pssst ... noch warten", "Zieh erst, wenn es beißt.", [["Ziehen", true, func():
				fish_state = ""
				fish_msg = "Zu früh! Der Fisch ist weg."
				_fill_overlay()]], "card", -1, true)
		"bite":
			guistil.kachel(overlay_body, "item_fisch", Color(1.0, 0.5, 0.35), "ES BEISST!", "Schnell!", [["JETZT ZIEHEN!", true, func():
				fish_state = ""
				fish_msg = ""
				req_fish.rpc_id(1)
				_fill_overlay()]], "card_max", -1, true)
	guistil.leiste(overlay_body, "Was beißt hier?")
	var ra: GridContainer = guistil.raster(overlay_body)
	for f in [["fisch", "Am Lagerfeuer grillen"], ["goldfisch", "Selten. Nachts beißt er öfter"], ["stiefel", "Tja, Pech"]]:
		guistil.kachel(ra, "item_" + f[0], Color(0.5, 0.75, 1.0), ITEMS[f[0]].name, "%s\nBringt [b]%s[/b]" % [f[1], fmt(item_value(f[0]))], [])


## v15: Angeln direkt in der Welt - Rute in der Hand, Pose auf dem Wasser, bei "!" klicken
var fish_rod: Node3D
var fish_line: MeshInstance3D
var fish_bob: MeshInstance3D
var fish_spot := Vector3.ZERO
var fish_mark: Label3D


func fish_start() -> void:
	if local_player == null or fish_state != "":
		return
	var tp: Vector3 = station_pos.teich
	fish_spot = tp + Vector3(randf_range(-2.2, 2.2), 0.14, randf_range(-2.5, 0.8))
	if fish_rod == null:
		fish_rod = Node3D.new()
		add_child(fish_rod)
		var pole := _mesh(_cyl(0.025, 0.05, 2.4, 6), Vector3(0, 1.2, 0), Color(0.35, 0.22, 0.1), fish_rod)
		pole.name = "pole"
		_mesh(_cyl(0.09, 0.09, 0.08, 10), Vector3(0.06, 0.35, 0), Color(0.6, 0.6, 0.65), fish_rod).rotation.z = PI / 2
		fish_line = MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.015, 0.015, 1.0)
		fish_line.mesh = lm
		fish_line.material_override = _mat(Color(0.95, 0.95, 0.9))
		add_child(fish_line)
		fish_bob = _mesh(_sphere(0.13), Vector3.ZERO, Color(0.95, 0.2, 0.15), self)
		_mesh(_sphere(0.09), Vector3(0, 0.1, 0), Color.WHITE, fish_bob)
		fish_mark = Label3D.new()
		fish_mark.text = "!"
		fish_mark.font = font_bold
		fish_mark.font_size = 160
		fish_mark.outline_size = 24
		fish_mark.modulate = Color(1, 0.3, 0.2)
		fish_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		fish_mark.no_depth_test = true
		add_child(fish_mark)
	fish_rod.visible = true
	fish_line.visible = true
	fish_bob.visible = true
	fish_mark.visible = false
	fish_state = "cast"
	fish_t = 0.6
	play_sfx("angel", fish_spot, 0.0, 1.0)
	fish_msg = ""


func fish_stop(msg: String) -> void:
	fish_state = ""
	if fish_rod:
		fish_rod.visible = false
		fish_line.visible = false
		fish_bob.visible = false
		fish_mark.visible = false
	if msg != "":
		notify_local(msg)


## Linksklick oder [E] waehrend des Angelns
func fish_pull() -> void:
	match fish_state:
		"cast", "wait":
			fish_stop("Zu früh gezogen! Der Fisch ist weg. Warte auf das rote !")
		"bite":
			req_fish.rpc_id(1)
			chips(fish_bob.global_position, Color(0.6, 0.85, 1.0), 18)
			play_sfx("spritz", fish_bob.global_position, 4.0, 1.0)
			_fish_jump(fish_bob.global_position)
			fish_stop("")


func _fish_jump(from: Vector3) -> void:
	var f := _mesh(_sphere(0.22, 0.6), from, Color(0.95, 0.7, 0.25), self)
	var to := local_player.global_position + Vector3(0, 1.3, 0)
	var tw := f.create_tween()
	tw.tween_method(func(v: float):
		f.global_position = from.lerp(to, v) + Vector3(0, sin(v * PI) * 3.0, 0)
		f.rotation.z = v * TAU * 2.0, 0.0, 1.0, 0.7)
	tw.tween_callback(f.queue_free)


func _fish_tick(delta: float) -> void:
	if fish_state == "" or local_player == null:
		return
	if local_player.global_position.distance_to(fish_spot) > 12.0:
		fish_stop("Angel eingeholt.")
		return
	# Rute rechts vor dem Spieler, Schnur von der Spitze zur Pose
	var yaw: float = local_player.yaw
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	fish_rod.global_position = local_player.global_position + right * 0.45 + fwd * 0.3 + Vector3(0, 0.9, 0)
	fish_rod.rotation = Vector3(-0.9, yaw, 0)
	var tip: Vector3 = fish_rod.to_global(Vector3(0, 2.4, 0))
	var t := Time.get_ticks_msec() / 1000.0
	var bob := fish_spot + Vector3(0, sin(t * 2.0) * 0.03, 0)
	fish_t -= delta
	match fish_state:
		"cast":  # Pose fliegt im Bogen ins Wasser
			var k := 1.0 - clampf(fish_t / 0.6, 0.0, 1.0)
			bob = tip.lerp(fish_spot, k) + Vector3(0, sin(k * PI) * 1.5, 0)
			if fish_t <= 0.0:
				chips(fish_spot, Color(0.6, 0.85, 1.0), 6)
				fish_state = "wait"
				fish_t = randf_range(2.5, 7.0) * (1.0 - 0.08 * u("angel"))
		"wait":
			if fish_t <= 0.0:
				fish_state = "bite"
				fish_t = 0.9 + 0.2 * u("angel")
				if u("angel") > 0 and not DisplayServer.get_name() == "headless":
					faehig.kreis(fish_spot + Vector3(0, 0.05, 0), Color(0.85, 0.97, 1.0), 1.4 + 0.2 * u("angel"), fish_t)  # so lange hast du Zeit
				play_sfx("biss", fish_spot, 0.0)
				chips(fish_spot, Color(0.6, 0.85, 1.0), 10)
		"bite":  # Pose wird unter Wasser gezogen
			bob = fish_spot + Vector3(0, -0.12 + sin(t * 30.0) * 0.06, 0)
			if fish_t <= 0.0:
				fish_stop("Zu langsam! Er hat den Köder geklaut.")
				return
	fish_bob.global_position = bob
	fish_mark.visible = fish_state == "bite"
	fish_mark.global_position = local_player.global_position + Vector3(0, 3.0, 0)
	var mid := (tip + bob) / 2.0
	fish_line.global_position = mid
	if tip.distance_to(bob) > 0.05:
		fish_line.look_at(bob, Vector3.UP if absf((bob - tip).normalized().y) < 0.99 else Vector3.RIGHT)
	fish_line.scale = Vector3(1, 1, tip.distance_to(bob))


func fish_roll(night: bool) -> String:
	var r := randf()
	if night and r < 0.05:  # nachts mehr seltene Fische
		return "goldfisch"
	for f in FISH_TABLE:
		r -= f[1]
		if r < 0.0:
			return f[0]
	return "fisch"


@rpc("any_peer", "call_local", "reliable")
func req_fish() -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var p := _player(sender)
	var now := Time.get_ticks_msec()
	if p == null or _flat(p.global_position).distance_to(_flat(station_pos.teich)) > 9.0 or now - int(fish_last.get(sender, 0)) < 1500:
		return
	fish_last[sender] = now
	var f := fish_roll(is_night())
	if randf() < (0.09 if jahreszeit() == 1 else 0.03):  # Update 42: Gummi-Ente, im Sommer oefter
		f = "ente"
	var mult := 0.0
	for e in FISH_TABLE:
		if e[0] == f:
			mult = e[2]
	var bonus := zone_value(unlocked_zone) * mult * lohn_mult() * (1.0 + 0.03 * role_lvl(sender, "angler"))
	money += bonus
	book_add("item_" + f)
	_give(sender, f, 1)
	_role_xp(sender, "angler", 3.0)
	if f != "stiefel":
		funktionen.erfahrung.geben(sender, "fisch")
	_pfad_add(2.0)
	if f == "stiefel":
		_tell(sender, "Ein alter Stiefel... naja. Immerhin fürs Sammelbuch!")
	elif f == "ente":
		_send_team(0, "QUIETSCH! %s hat eine Gummi-Ente geangelt!" % _pname(sender))
	else:
		_tell(sender, "%s gefangen! +%s Geld" % [ITEMS[f].name, fmt(bonus)])


# ---------------------------------------------------------------- Version 13: Erfinder-Werkstatt (viele Stufen-Upgrades), Holzfaeller-Level, Meilensteine

const UPG_CATS := ["Werkzeug", "Sammeln", "Mühle", "Bewegung", "Boost", "Automatik", "Allgemein"]
## key: [Kategorie, Name, Effekt pro Stufe, Icon, Max, Grundpreis, Preisfaktor, ab Zone, Voraussetzung [key, Stufe] oder []]
const UPGRADES := {
	"schaerfe": [0, "Scharfe Schneide", "+8 % Schaden", "tool3", 12, 150.0, 2.45, 1, []],
	"tempo": [0, "Schneller Schwung", "2.5 % schneller hacken", "tool2", 10, 400.0, 2.2, 1, ["schaerfe", 1]],
	"kritkraft": [0, "Wucht-Treffer", "Kritische Treffer +0.25x", "t_krit", 12, 1500.0, 2.0, 1, ["schaerfe", 2]],
	"combo": [0, "Combo-Meister", "Combo geht 5 % höher", "tool5", 10, 5000.0, 2.1, 2, ["tempo", 2]],
	"domino": [0, "Domino-Kraft", "Fallende Bäume reißen andere mit: jede Stufe dickere Bäume und ein Glied mehr", "tool6", 8, 2500.0, 2.6, 1, ["schaerfe", 2]],
	"taschen": [1, "Extra-Taschen", "+2 Plätze im Rucksack", "st_rucksack", 20, 120.0, 1.6, 1, []],
	"doppelt": [1, "Doppel-Stamm", "+4 % Chance auf einen Extra-Stamm", "tool0", 15, 900.0, 1.9, 1, ["taschen", 2]],
	"glueck": [1, "Glücks-Bündel", "+1 % Chance: Stamm ist 10x wert", "t_gold", 15, 3000.0, 2.0, 1, ["doppelt", 2]],
	"goldnase": [1, "Goldnase", "+0.5 % Chance: Baum spuckt Münzregen (20x Holzwert)", "t_gold", 10, 15000.0, 2.1, 3, ["glueck", 2]],
	"magnetplus": [1, "Super-Magnet", "+0.6 m Magnet-Reichweite", "t_magnet", 10, 2500.0, 2.0, 2, []],
	"preis": [2, "Feiner Schliff", "+6 % Holzpreis", "st_muehle", 30, 150.0, 1.5, 1, []],
	"nachtschicht": [2, "Nachtzuschlag", "+10 % Nacht-Bonus", "t_offline", 10, 2000.0, 1.9, 1, ["preis", 3]],
	"zinsen": [2, "Holz-Bank", "Jede Minute 0.2 % Zinsen, mit Obergrenze", "st_truhe", 10, 50000.0, 2.5, 3, ["preis", 8]],
	"treue": [2, "Treue Kunden", "+4 % Chance: ein Verkauf zählt doppelt", "u_treue", 5, 8000.0, 2.4, 2, ["preis", 4]],
	"rinde": [2, "Rinden-Presse", "+2 % vom Holzwert sofort, wenn ein Baum fällt", "u_rinde", 8, 20000.0, 2.2, 3, ["preis", 5]],
	"laufen": [3, "Flinke Stiefel", "+4 % Laufgeschwindigkeit", "item_stiefel", 12, 300.0, 1.9, 1, []],
	"sprung": [3, "Sprungfedern", "+6 % Sprunghöhe", "t_zone", 8, 800.0, 2.0, 1, ["laufen", 2]],
	"doppelsprung": [3, "Doppelsprung", "In der Luft nochmal springen", "t_zone", 1, 6000.0, 1.0, 2, ["sprung", 3]],
	"pilzflug": [3, "Pilz-Trampolin", "Sprungpilze schleudern 15 % höher", "t_zone", 5, 2500.0, 2.0, 2, []],
	"wind": [3, "Rückenwind", "+5 % Tempo auf Straßen und Trampelpfaden", "u_wind", 6, 1500.0, 2.0, 1, ["laufen", 1]],
	"fruchtzeit": [4, "Lange Wirkung", "Früchte wirken 15 % länger", "st_werkbank", 10, 1200.0, 1.9, 1, []],
	"goldfrucht": [4, "Goldene Ernte", "+20 % mehr Früchte aus Kronen", "t_gold", 10, 8000.0, 2.0, 2, ["fruchtzeit", 2]],
	"ereignis": [4, "Wetter-Magie", "Welt-Ereignisse dauern 15 % länger", "st_portal", 8, 30000.0, 2.2, 2, []],
	"atem": [4, "Langer Atem", "Combo hält 0.4 s länger", "u_atem", 5, 6000.0, 2.2, 2, []],
	"ziel": [4, "Zielauge", "+5 % Schaden auf die weiche Stelle", "u_ziel", 6, 12000.0, 2.2, 2, []],
	"affenfreund": [5, "Affenfreund", "Affen klauen 6 % seltener", "affe", 10, 4000.0, 2.0, 2, []],
	"laune": [5, "Gute Laune", "Helfer werden 4 % langsamer müde", "helfer0", 5, 2000.0, 2.0, 1, []],  # Update 106: statt "Antreiber"
	"papagei": [5, "Flinker Paco", "Papagei fliegt 0.3 s öfter", "papagei", 8, 20000.0, 2.3, 2, []],
	"trupp": [5, "Trupp-Kraft", "Helfer schlagen an markierten Bäumen 20 % stärker", "u_trupp", 5, 5000.0, 2.2, 2, []],  # beide: trupp.gd
	"trupp_zeit": [5, "Trupp-Geduld", "Helfer bleiben 10 s länger bei einem markierten Baum", "u_zeit", 5, 3500.0, 2.0, 2, []],
	"xp": [6, "Lernfähig", "+10 % Holzfäller-XP", "st_trophaeen", 15, 600.0, 1.8, 1, []],
	"rabatt": [6, "Feilscher", "Upgrades hier 2 % billiger", "st_auktion", 10, 5000.0, 2.3, 1, ["xp", 2]],
	"angel": [6, "Angel-Ruhe", "Fische beißen eher, und du hast 0.2 s mehr Zeit", "u_angel", 5, 900.0, 1.9, 1, []],
	"setzling": [6, "Setzling", "+3 % Chance: ein gefällter Baum wächst gleich nach", "u_setzling", 8, 4000.0, 2.1, 2, []],
	"kopf": [6, "Schneller Kopf", "Fähigkeiten laden 4 % schneller", "u_kopf", 8, 4.0e6, 1.9, 12, []],
}
const ERFOLG_REICH := 5e6  # Prüf-Spieler: 7,3 Mio verdient, wenn der Mega-Baum fällt
const MILESTONES := [1e3, 1e4, 1e5, 1e6, 2e6, 3e6, 5e6, 7.5e6, 1e7]
var upg_tab := 0
var xp_bar: ProgressBar
var xp_label: Label
var interest_acc := 60.0


func u(k: String) -> int:
	return int(prog.get("upg", {}).get(k, 0))


const UPG_BODEN := 0.1


func upg_price(k: String) -> float:
	var d: Array = UPGRADES[k]
	var boden := 0.0
	if stationen:  # Update 151: nie billiger als ein Zehntel vom Zonen-Preis der Stations-Stufe, die dafür nötig ist
		var st := clampi(maxi(floori(u(k) * float(stationen.MAX_STUFE) / int(d[4])) + 1, stationen.noetig(k)), 1, stationen.MAX_STUFE)
		boden = zone_preis_fest(stationen.ST_ZONE[st]) * UPG_BODEN
	return maxf(float(d[5]) * pow(float(d[6]), u(k)) * geld_s() * RUNDE.preis(season), boden) * (1.0 - 0.02 * u("rabatt"))


## "" = kaufbar (wenn Geld reicht), sonst der Grund warum gesperrt
func upg_lock(k: String) -> String:
	var d: Array = UPGRADES[k]
	if u(k) >= int(d[4]):
		return "MAX"
	if stationen and u(k) >= stationen.cap(k):  # Update 95/101: nur die Station-Stufe begrenzt (sie selbst hängt an der Zone)
		var st: String = stationen.station_von(k)
		if stationen.stufe(st) < stationen.noetig(k):
			return "Ab %s %s" % [BUILDINGS[st].name, "★".repeat(stationen.noetig(k))]
		return "%s ausbauen" % BUILDINGS[st].name
	if (not stationen or k == "kopf") and unlocked_zone < int(d[7]):  # Schneller Kopf: erst, wenn es Fähigkeiten gibt
		return "Ab Zone %d" % int(d[7])
	if k == "angel" and baustellen.zu("teich"):  # Update 178
		return "Erst den Angelteich bauen"
	if k == "laune" and baustellen.zu("huette"):  # Update 196: ohne Helfer bringt sie nichts
		return "Erst den Helfer-Markt bauen"
	var req: Array = d[8]
	if not req.is_empty() and u(req[0]) < int(req[1]):
		return "Braucht %s Stufe %d" % [UPGRADES[req[0]][1], int(req[1])]
	return ""


@rpc("any_peer", "call_local", "reliable")
func req_upg(k: String) -> void:
	if not multiplayer.is_server() or not UPGRADES.has(k) or upg_lock(k) != "":
		return
	var price := upg_price(k)
	if money < price:
		_tell(_sender(), geld_fehlt(price))
		return
	money -= price
	rueckgabe.kurz_vorher(rueckgabe.KARTE + k, price, rueckgabe.karte_danach(k))
	if not prog.has("upg"):
		prog.upg = {}
	prog.upg[k] = u(k) + 1
	if meinbaum:
		meinbaum.gekauft(_pname(_sender()), k)  # Update 102: dein Baum bekommt einen Kristall
		sync_prog.rpc(prog)
	rueckgabe.merken(_sender(), rueckgabe.KARTE + k, price, u(k) % 5 == 0)
	buy_fx.rpc("upg")
	haende.kauf.rpc_id(_sender(), "upg")  # Update 106
	_send_team(0, "%s: %s Stufe %d" % [_pname(_sender()), UPGRADES[k][1], u(k)])
	gh.upg_moment.rpc(k, u(k))  # Update 81: grosser Moment mit Vorher -> Nachher
	if u(k) % 5 == 0:
		gh.karten_start()


func _fill_upgrades() -> void:
	overlay_title.text = "BAUMEISTER-HÜTTE"
	var namen := []
	for i in UPG_CATS.size():
		var can := 0
		for k in UPGRADES:
			can += 1 if int(UPGRADES[k][0]) == i and upg_lock(k) == "" and money >= upg_price(k) else 0
		namen.append(str(UPG_CATS[i]) + ("  %d" % can if can > 0 else ""))
	guistil.reiter(overlay_body, namen, upg_tab, func(i: int):
		upg_tab = i
		_fill_overlay())
	var grid: GridContainer = guistil.raster(overlay_body)
	for k in UPGRADES:
		var d: Array = UPGRADES[k]
		if int(d[0]) != upg_tab:
			continue
		var lock := upg_lock(k)
		var jd: Array = upgf._jetzt_danach(d[2], u(k))
		var txt := "%s\n" % d[2]
		if lock == "":
			txt += "%s → [color=#2f7a1f][b]%s[/b][/color]" % [jd[0], jd[1]]
		elif lock == "MAX":
			txt += "[color=#2f7a1f][b]Fertig ausgebaut: %s[/b][/color]" % jd[0]
		else:
			txt += "[color=#9a3b1e]%s[/color]" % lock
		guistil.kachel(grid, d[3], guistil.GOLD, d[1], txt, [["Kaufen", true, func(): req_upg.rpc_id(1, k), upg_price(k)]] if lock == "" else [], "card_max" if lock == "MAX" else ("card" if lock == "" else "card_off"), u(k))


## Update 115: Holzfäller-Level 1 bis 50 (Team, intern prog.lvl 0..49). XP = gefällte Bäume. Jede Zone braucht ein Level.
const MAX_LVL := 50


const XP_KNICK := 19      # Update 178: 19 statt 18, weil alle Wunder aufwachen und Äxte bringen. Update 158: ab hier nur noch +1,2 % je Level (vorher ab 20 je +2,5 %), Ziel: Mega-Baum nach etwa 25 Stunden
const XP_SPAET := 1.012
const XP_FRUEH := 290.0   # Update 158: Mindestmenge ab dem dritten Level, Zone 5 soll etwa 3 Stunden dauern

const XP_GLATT := {3: 0.76, 4: 0.76, 39: 1.1, 40: 1.1, 41: 0.7, 42: 0.7, 43: 1.12, 44: 1.12, 45: 1.12, 46: 1.12}  # Update 200: Zone 22 dauerte doppelt so lange wie die daneben. Update 206: Zone 3 dauerte 61 Minuten, so lange wie keine andere am Anfang


func xp_need(lv: int) -> float:
	return roundf(XP_GLATT.get(lv, 1.0) * maxf(XP_FRUEH if lv >= 2 else 0.0, 120.0 * pow(1.12, mini(lv, XP_KNICK)) * pow(XP_SPAET, maxi(0, lv - XP_KNICK))))  # 1 XP je gefälltem Baum (auch Domino)


## Angezeigtes Level, das Zone z braucht (Zone 2 ab Level 2, Zone 25 ab Level 48)
func lvl_fuer_zone(z: int) -> int:
	return 1 if z <= 1 else 2 * (z - 1)


func lvl_fehlt(z: int) -> int:
	return maxi(0, lvl_fuer_zone(z) - weg_level())


## Der eine Satz, wenn das Geld für etwas nicht reicht
func geld_fehlt(preis: float) -> String:
	return "Es fehlen noch %s Geld." % fmt(maxf(0.0, preis - money))


## Runde 1: so viele Bäume fehlen noch bis zum Level für Zone z
func baeume_fehlen(z: int) -> int:
	var fehlt := -float(prog.get("xp", 0.0))
	for lv in range(int(prog.get("lvl", 0)), lvl_fuer_zone(z) - 1):
		fehlt += xp_need(lv)
	return maxi(1, ceili(fehlt / (1.0 + 0.1 * u("xp"))))


## Das Level, das die Hecken öffnet: in Runde 1 das Holzfäller-Level, danach das Runden-Level aus prog.rxp (runde_tempo.gd)
func weg_level() -> int:
	if season < 2:
		return int(prog.get("lvl", 0)) + 1
	var l := 1
	while l < MAX_LVL and float(prog.get("rxp", 0.0)) >= runden_xp(l + 1):
		l += 1
	return l


var _runden_xp := []  # Level -> Erfahrung bis dahin, einmal ausgerechnet
func runden_xp(l: int) -> float:
	if _runden_xp.is_empty():
		_runden_xp = [0.0, 0.0]
		for i in MAX_LVL:
			_runden_xp.append(_runden_xp[-1] + xp_need(i))
	return _runden_xp[l] * RUNDE.erfahrung(season)


## Was der Hecke zu Zone z in einer späteren Runde noch fehlt
func runden_satz(z: int) -> String:
	return "Zone %d braucht Runden-Level %d, ihr seid bei %d. Fällt Bäume, es fehlen noch %d Erfahrung." % [z, lvl_fuer_zone(z), weg_level(), runden_fehlt(z)]


func runden_fehlt(z: int) -> int:
	return maxi(1, ceili(runden_xp(lvl_fuer_zone(z)) - float(prog.get("rxp", 0.0))))


## Host: Holzfaeller-Level (Team). Jedes Level +1 Werte-Punkt für jeden, alle 5 Level eine Axt für jeden.
func _add_xp(amount: float) -> bool:
	prog.xp = float(prog.get("xp", 0.0)) + amount
	if season >= 2:
		var zu := lvl_fehlt(unlocked_zone + 1) > 0
		prog["rxp"] = float(prog.get("rxp", 0.0)) + amount
		if zu and lvl_fehlt(unlocked_zone + 1) == 0 and unlocked_zone < probe.grenze():
			_send_team(0, "Runden-Level %d! Für die Hecke zu Zone %d reicht das jetzt." % [weg_level(), unlocked_zone + 1])
	var lv := int(prog.get("lvl", 0))
	var up := false
	while float(prog.xp) >= xp_need(lv) and lv < MAX_LVL - 1:
		prog.xp = float(prog.xp) - xp_need(lv)
		lv += 1
		up = true
		var gift := zone_value(unlocked_zone) * 20.0 * lohn_mult()  # Update 115: kleines Geschenk, Geld ist nicht mehr der Antrieb
		money += gift
		var extra := ""
		if (lv + 1) % 5 == 0:
			for pl in players_node.get_children():
				_give(pl.peer_id, "gold", 1)
			beute.level_kiste(lv + 1)
			extra = " + eine neue Axt für jeden"
		var nz := unlocked_zone + 1
		var zt := ("  ·  Zone %d ist jetzt erlaubt!" % nz) if season < 2 and nz <= probe.grenze() and lvl_fuer_zone(nz) == lv + 1 else ""
		level_fx.rpc(lv + 1, "+%s Geld%s,  +1 Werte-Punkt ([O])%s" % [fmt(gift), extra, zt])
	prog.lvl = lv
	return up or Engine.get_process_frames() % 30 == 0


## Host: Geld-Meilensteine (insgesamt verdient, bleibt ueber Saisons)
func _milestone_check(amount: float) -> bool:
	prog.earned = float(prog.get("earned", 0.0)) + amount
	var i := int(prog.get("ms", 0))
	var hit := false
	while i < MILESTONES.size() and float(prog.earned) >= float(MILESTONES[i]):
		var bonus: float = (float(MILESTONES[i]) - (float(MILESTONES[i - 1]) if i > 0 else 0.0)) * 0.05  # 5 % von dem, was seit dem letzten dazukam
		money += bonus
		for pl in players_node.get_children():
			_give(pl.peer_id, "gold" if i % 2 else "melone", 1)
		level_fx.rpc(-1, "%s Geld verdient!  Bonus +%s" % [fmt(MILESTONES[i]), fmt(bonus)])
		i += 1
		hit = true
	prog.ms = i
	return hit


@rpc("authority", "call_local", "reliable")
func level_fx(lv: int, text: String) -> void:
	if lv > 0 and (lv % 5 == 0 or range(2, MAX_ZONE + 1).any(func(z): return lvl_fuer_zone(z) == lv)):
		show_banner("LEVEL %d!" % lv, text)
		play_fanfare()
	else:  # Update 158: normale Stufen und Geld-Meilensteine nur als kurze Zeile
		notify_local(("LEVEL %d!" % lv + "  " + text) if lv > 0 else text)


@rpc("authority", "call_local", "unreliable")
func lucky_fx(pos: Vector3) -> void:
	float_text(pos + Vector3(0, 2, 0), "GLÜCKS-BÜNDEL x10!", Color(1, 0.85, 0.2), 90)
	play_sfx("funkeln", pos, 0.0, 1.0)


## Host: Holz-Bank zahlt jede Minute Zinsen. Deckel: höchstens so viel wie 150 Stämme je Stufe, sonst bringt die Bank mehr als das Fällen (Prüf-Spieler: 15 K gegen 5 K pro Minute)
func _interest_tick(delta: float) -> void:
	if u("zinsen") <= 0:
		return
	interest_acc -= delta
	if interest_acc > 0.0:
		return
	interest_acc = 60.0
	var z := minf(money * 0.002 * u("zinsen"), zone_value(unlocked_zone) * 150.0 * u("zinsen"))
	if z > 0.0:
		money += z
		_send_team(0, "Holz-Bank: +%s Zinsen" % fmt(z))


# ---------------------------------------------------------------- Version 14: Pixel-Art-UI-Set (art/ui.py -> res://ui/)

const INK := Color(0.28, 0.16, 0.06)   # dunkle Tinte auf Pergament
const OVERLAY_HELP := {  # ein kurzer Satz: Was mache ich hier?
	"schmiede": "Bessere Axt = mehr Schaden bei jedem Schlag.",
	"rucksack": "Größerer Rucksack = mehr Holz auf einmal.",
	"muehle": "Hier wird dein Holz zu Geld.",
	"garage": "Helfer beim Sammeln und schnelle Wege.",
	"weg": "Schalte die nächste Zone frei.",
	"hain": "Ein kleiner Wald, der schnell nachwächst.",
	"huette": "Deine Helfer arbeiten für dich mit.",
	"truhe": "Holz lagern. Das braucht ihr zum Bauen.",
	"werkbank": "Mach das Camp größer und bastle Sachen.",
	"portal": "Klick auf einen Ort. Du bist sofort da.",
	"hafen": "Das Luftschiff zahlt mehr als die Sägemühle.",
	"altar": "Fangt neu an und werdet für immer reicher.",
	"teich": "Auswerfen, warten, schnell ziehen!",
	"erfinder": "Diese Upgrades gelten fürs ganze Team.",
	"fabrik": "Holz rein, wertvolle Ware raus.",
	"schreinerei": "Aus Holz werden Möbel. Die bringen mehr Geld.",
	"weltkarte": "Hier siehst du alle Zonen und deine Freunde.",
	"team": "Winken, schenken, tauschen und zuschauen.",
	"tagebuch": "Alles, was ihr geschafft habt und was noch fehlt.",
	"geheim": "Psst! Pflanzen, ernten, mischen: Das macht dich lange stark.",
	"fritz": "Fritz spielt dein Lied für alle. Dabei gibt es +10 % Geld.",
	"brief": "Jeden Tag kommt ein neuer Brief.",
	"eckbrief": "Karl war vor dir hier.",
	"vb_karte": "Vier Stücke, ein rotes Kreuz.",
	"vb_buch": "Von Ewald, 8 Jahre alt.",
	"wn_ringe": "Das Holz merkt sich alles.", "wn_zettel": "Reisende haben ihre Wünsche hier aufgehängt.", "wn_fotos": "Finde die Stelle und mach dasselbe Bild noch einmal.",
	"ende": "Ihr habt es geschafft!",
	"koenig": "Mach ihm Geschenke, dann klauen seine Affen weniger.",
	"wappen": "Die Fahne im Camp zeigt es allen.",
	"auftraege": "Bring die Sachen her und kassiere.",
	"mine": "Unten gibt es Erze für die Zwergen-Schmiede.",
	"zwerge": "Erze aus der Mine machen dich für immer stärker.",
	"karten": "Zieh eine Karte. Eine Belohnung ist dir sicher!",
	"frage": "Antworte ganz in Ruhe.",
	"puzzle": "Alle drei Räder müssen das gleiche Zeichen zeigen.",
	"aexte": "Jede Axt an der Wand: +1 % Schaden fürs Team.",
	"beute": "Nimm deine beste Axt in die Hand.",
	"denkmal": "Hier steht jedes Team, das den Mega-Baum geschafft hat.",
	"tierhaus": "Ein Tier begleitet dich und hilft dir.",
	"opa": "Opa erzählt, und er hat Arbeit für euch.",
	"bild": "Ein altes Bild. Es verrät, wo ein Schatz liegt.",
	"sterne": "Klick die Sterne der Reihe nach an: 1, 2, 3 ...",
	"look": "Zieh dich an, wie du magst.",
	"haendler": "Nur kurz da! Danach zieht er weiter.",
	"schnitzen": "Jeder Stern bringt dem Team +0,4 % Geld.",
	"bruni": "Sie kauft Erze zum besseren Preis.",
	"fiete": "Er zahlt den doppelten Preis für Fische.",
	"bonsai": "Hat er Durst, dann gieß ihn. So wächst er.",
	"zonenquest": "Hilf den Leuten im Wald, dann gibt es ein Dankeschön.",
	"fk_WetterWette": "Rate das Wetter von morgen.",
	"fk_Wunschbrunnen": "Drei gleiche Bilder = großer Gewinn.",
	"fk_Duell": "Drück [E] genau auf die Trommel. Wer zuerst durch ist, gewinnt!",
	"fk_Flohmarkt": "Morgen liegt hier etwas anderes.",
	"fk_Musikanten": "Hör den Musikern im Wald zu, dann stehen ihre Lieder hier.",
	"fk_Messen": "Miss gefällte Bäume und halte den Rekord.",
	"fk_Gitarre": "Such dir ein Lied aus. Beim Spielen kannst du laufen.",
	"fk_BandHeld": "Je mehr Scheiben du am Stück triffst, desto heller wird deine Bahn.",
	"fk_Team": "Zusammen macht alles mehr Spaß.",
	"fk_CampMusik": "Eure Band wartet schon auf euch.",
	"fk_SpaetFenster": "Hier gibt es jeden Tag etwas Neues zu tun.",
	"ins_schiff": "Sucht euch Farbe und Figur aus. Alle sehen es sofort.",
	"ins_fiete": "Hauke Frost zeigt dir, was es auf der Insel zu tun gibt.",
	"ins_runden": "Jede geschaffte Runde bekommt einen Kopf im Chor.",
	"kreativ": "Bauen und ausprobieren, ohne dass etwas verloren geht.",
	"fk_ZeitkapselLogik": "Vergrab eine Sache mit einem Zettel an dich selbst.",
	"fk_Packen": "Pack etwas ein und stell es einem Freund vor die Hütte.",
}
const OVERLAY_ICONS := {"fk_ZonenLeute": "f_sprechen", "fk_BandBuch": "band", "fk_BandWahl": "item_gitarre", "fk_EntdeckerWand": "eck_kenner", "fk_Fuhrpark": "st_laster", "ruckel": "f_zahnrad", "handytest": "f_zahnrad", "ins_runden": "eck_chor", "fk_Einrichten": "ein_truhe", "fk_SpaetFenster": "sz_24", "fk_ZeitkapselLogik": "f_brief", "fk_Packen": "auftrag", "kreativ": "f_zahnrad", "fk_Gepaeck": "f_rucksack", "ins_schiff": "w_schiff", "ins_fiete": "w_pinguin", "fk_Kapitel": "f_buch", "fk_CampMusik": "mu_banjo", "fk_CampLeute": "f_brief", "fk_CampMitte": "item_karte", "fk_Rueckkehr": "fee", "bonsai": "pc_beet", "zonenquest": "f_sprechen", "tagebuch": "f_buch", "weltkarte": "item_karte", "team": "helfer0", "geheim": "st_geheim", "fritz": "faultier", "schreinerei": "st_schreinerei", "garage": "st_werkstatt", "muehle": "st_muehle", "altar": "x_altar", "hafen": "x_schiff", "tempel": "x_tempel",
	"fabrik": "fab_m0", "hain": "st_huette", "weg": "tool0", "inventar": "f_rucksack", "einstellungen": "f_zahnrad", "erfinder": "st_erfinder",
	"brief": "f_brief", "eckbrief": "f_brief", "vb_karte": "vb_karte", "vb_buch": "f_buch", "wn_ringe": "f_buch", "wn_zettel": "f_brief", "wn_fotos": "f_brief", "ende": "f_pokal", "koenig": "affenkoenig", "wappen": "f_wappen", "auftraege": "auftrag", "mine": "mine", "zwerge": "zwerge", "karten": "f_karten", "frage": "helfer0", "puzzle": "wk_puzzletruhe",
	"aexte": "tool8", "beute": "tool3", "opa": "opa", "bild": "f_hoehle", "sterne": "st_sternwarte", "look": "st_schrank", "haendler": "haendler", "schnitzen": "f_schnitzen", "bruni": "bruni", "fiete": "fiete",
	"fk_WetterWette": "wetter_sonne", "fk_Wunschbrunnen": "item_gold", "fk_Duell": "tool0", "fk_Flohmarkt": "kram_teekanne", "fk_Musikanten": "radio", "fk_Messen": "f_messen", "fk_Gitarre": "item_gitarre", "fk_Team": "helfer0",
	"fk_BandSuche": "mu_geige", "fk_Bandwagen": "mu_trommel", "fk_DrachenBock": "wetter_wind", "fk_Flagge": "f_wappen", "fk_FlaschenBach": "kram_flaschenpost", "fk_Fotowett": "ht_foto", "fk_Karaoke": "mu_frosch", "fk_Klangwerkstatt": "mu_floete", "fk_Konzert": "band", "fk_BandHeld": "item_gitarre", "fk_RuheBank": "item_stuhl", "fk_TeamTag": "f_pokal", "fk_GeheimKasten": "f_karten"}
var shot_freeze := false
var hud_coin: TextureRect
var hud_money_shown := 0.0


## 9-Slice aus der UI-Grafik: margin = Rand der Textur (px), content = Innenabstand (links, oben, rechts, unten)
func ui_sb(name: String, margin: Vector4, content: Vector4) -> StyleBox:
	if UI_FLAT.has(name):  # Update 86: Fenster im Stil der neuen Anzeige (flach, dunkel, helle Karten)
		return _ui_flat(name, content)
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://ui/%s.png" % name)
	sb.texture_margin_left = margin.x
	sb.texture_margin_top = margin.y
	sb.texture_margin_right = margin.z
	sb.texture_margin_bottom = margin.w
	sb.content_margin_left = content.x
	sb.content_margin_top = content.y
	sb.content_margin_right = content.z
	sb.content_margin_bottom = content.w
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return sb


## Update 86: [Hintergrund, Rand unten, Rundung, Innenabstand-Faktor]
const UI_FLAT := {
	"panel": [Color(0.06, 0.08, 0.06, 0.95), Color(1, 1, 1, 0.07), 18, 0.55],
	"hud": [Color(0.05, 0.07, 0.05, 0.88), Color(1, 1, 1, 0.06), 12, 1.0],
	"card": [Color(0.96, 0.93, 0.85), Color(0.8, 0.73, 0.6), 12, 1.0],
	"card_off": [Color(0.8, 0.78, 0.74), Color(0.64, 0.61, 0.56), 12, 1.0],
	"card_max": [Color(1.0, 0.9, 0.58), Color(0.85, 0.62, 0.15), 12, 1.0],
	"btn": [Color(1, 0.72, 0.2), Color(0.62, 0.34, 0.04), 12, 1.0],
	"btn_hover": [Color(1, 0.84, 0.38), Color(0.72, 0.42, 0.08), 12, 1.0],
	"btn_press": [Color(0.95, 0.62, 0.15), Color(0.55, 0.3, 0.03), 12, 1.0],
	"btn_off": [Color(0.36, 0.38, 0.34), Color(0.22, 0.24, 0.2), 12, 1.0],
	"btn_green": [Color(0.5, 0.82, 0.32), Color(0.25, 0.5, 0.12), 12, 1.0],
	"tab": [Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.0), 10, 1.0],
	"tab_on": [Color(0.2, 0.27, 0.15), Color(1, 0.75, 0.25), 10, 1.0],
	"banner": [Color(0, 0, 0, 0), Color(0.95, 0.35, 0.25), 0, 0.3],
	"banner_gold": [Color(0, 0, 0, 0), Color(1, 0.78, 0.25), 0, 0.3],
	"banner_green": [Color(0, 0, 0, 0), Color(0.5, 0.85, 0.35), 0, 0.3],
	"bar": [Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 6, 1.0],
}


func _ui_flat(name: String, content: Vector4) -> StyleBoxFlat:
	var d: Array = UI_FLAT[name]
	var sb := StyleBoxFlat.new()
	sb.bg_color = d[0]
	sb.border_color = d[1]
	sb.border_width_bottom = 4 if name.begins_with("btn") or name.begins_with("tab_on") or name.begins_with("banner") else (3 if name.begins_with("card") else 0)
	if name == "panel" or name == "hud":
		sb.set_border_width_all(1)
	sb.set_corner_radius_all(int(d[2]))
	var f: float = d[3]
	sb.content_margin_left = content.x * f
	sb.content_margin_top = content.y * f
	sb.content_margin_right = content.z * f
	sb.content_margin_bottom = content.w * f
	if name == "panel":
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 12
	return sb


func _ui_kit_theme(th: Theme) -> void:
	th.set_stylebox("panel", "PanelContainer", ui_sb("panel", Vector4(48, 48, 48, 48), Vector4(40, 34, 40, 34)))
	var bm := Vector4(18, 9, 18, 15)
	var bc := Vector4(22, 8, 22, 16)
	th.set_stylebox("normal", "Button", ui_sb("btn", bm, bc))
	th.set_stylebox("hover", "Button", ui_sb("btn_hover", bm, bc))
	th.set_stylebox("pressed", "Button", ui_sb("btn_press", bm, Vector4(22, 12, 22, 12)))
	th.set_stylebox("disabled", "Button", ui_sb("btn_off", bm, bc))
	th.set_color("font_disabled_color", "Button", Color(0.82, 0.8, 0.76))
	th.set_type_variation("TabButton", "Button")
	th.set_stylebox("normal", "TabButton", ui_sb("tab", Vector4(18, 9, 18, 15), Vector4(18, 6, 18, 14)))
	th.set_stylebox("hover", "TabButton", ui_sb("tab_on", Vector4(18, 9, 18, 15), Vector4(18, 6, 18, 14)))
	th.set_stylebox("pressed", "TabButton", ui_sb("tab_on", Vector4(18, 9, 18, 15), Vector4(18, 6, 18, 14)))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		th.set_color(c, "TabButton", Color(1, 0.93, 0.8))
	th.set_stylebox("background", "ProgressBar", ui_sb("bar", Vector4(12, 12, 12, 12), Vector4(6, 6, 6, 6)))
	var fill: StyleBoxTexture = ui_sb("fill_gold", Vector4(6, 6, 6, 6), Vector4(0, 0, 0, 0))
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		fill.set_expand_margin(side, -6.0)
	th.set_stylebox("fill", "ProgressBar", fill)
	th.set_stylebox("panel", "TooltipPanel", ui_sb("hud", Vector4(24, 24, 24, 24), Vector4(16, 12, 16, 12)))
	th.set_stylebox("tab_selected", "TabContainer", ui_sb("tab_on", Vector4(18, 9, 18, 15), Vector4(18, 6, 18, 14)))
	th.set_stylebox("tab_unselected", "TabContainer", ui_sb("tab", Vector4(18, 9, 18, 15), Vector4(18, 6, 18, 14)))
	th.set_stylebox("tab_hovered", "TabContainer", ui_sb("tab_on", Vector4(18, 9, 18, 15), Vector4(18, 6, 18, 14)))
	th.set_stylebox("panel", "TabContainer", ui_sb("hud", Vector4(24, 24, 24, 24), Vector4(22, 18, 22, 18)))
	th.set_color("font_unselected_color", "TabContainer", Color(1, 0.9, 0.75))
	th.set_stylebox("normal", "GhostButton", ui_sb("btn_off", Vector4(18, 9, 18, 15), Vector4(22, 8, 22, 16)))
	th.set_stylebox("hover", "GhostButton", ui_sb("btn", Vector4(18, 9, 18, 15), Vector4(22, 8, 22, 16)))
	th.set_stylebox("pressed", "GhostButton", ui_sb("btn_press", Vector4(18, 9, 18, 15), Vector4(22, 12, 22, 12)))
	th.set_color("font_hover_color", "GhostButton", Color(0.22, 0.1, 0.0))


## Pergament-Karte (mit Nagel oben); kippt beim Drueberfahren leicht wie ein angepinnter Zettel
func _card(parent: Node, style := "card") -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", guistil.kachel_sb(style) if guistil else ui_sb(style, Vector4(30, 30, 30, 30), Vector4(18, 18, 18, 12)))  # Update 107
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.set_meta("parch", true)
	parent.add_child(card)
	# Update 39: Karte bewegt sich beim Drueberfahren nicht mehr (schob den Knopf unter der Maus weg), sie leuchtet nur auf
	card.mouse_entered.connect(func(): card.create_tween().tween_property(card, "modulate", Color(1.08, 1.06, 1.0), 0.12))
	card.mouse_exited.connect(func(): card.create_tween().tween_property(card, "modulate", Color.WHITE, 0.15))
	return card


## Banditen-Affe: Lauf-Zyklus (Arme/Beine gegengleich), Schwanz wedelt, Holz ueber dem Kopf, K.O. mit Sternen
func _animate_monkey(m: Dictionary, delta: float) -> void:
	var pa: Dictionary = m.parts
	var vis: Node3D = m.vis
	m.stars.visible = m.state == "ko"
	if m.has("hat_node"):
		m.hat_node.visible = m.hat
		m.zzz.visible = m.state == "sleep"
	if schleichen.anim(m, delta):
		return
	if affen and affen.anim(m, delta):  # Update 110: Ohren zu, nass schütteln, Bananen mampfen, Treffer-Reaktionen
		return
	if m.state == "sleep":  # Update 40: zusammengerollt schlafen, Zzz steigt auf
		vis.position.y = 0.2
		vis.rotation.z = lerpf(vis.rotation.z, PI / 2, minf(1.0, delta * 3.0))
		pa.AffeArmL.rotation = Vector3(-1.4, 0, -0.3)
		pa.AffeArmR.rotation = Vector3(-1.4, 0, 0.3)
		pa.AffeBeinL.rotation.x = -0.9
		pa.AffeBeinR.rotation.x = -0.9
		var tt := Time.get_ticks_msec() * 0.001 + float(m.hop)
		pa.AffeKoerper.scale = Vector3.ONE * (1.0 + sin(tt * 1.8) * 0.03)  # atmen
		m.zzz.position.y = 1.2 + fmod(tt * 0.4, 0.8)
		m.zzz.modulate.a = 1.0 - fmod(tt * 0.4, 0.8) / 0.8
		return
	pa.AffeKoerper.scale = Vector3.ONE
	if m.state == "ko":
		vis.position.y = 0.15
		vis.rotation.z = lerpf(vis.rotation.z, PI / 2, minf(1.0, delta * 8.0))
		pa.AffeArmL.rotation = Vector3(0, 0, -1.2)
		pa.AffeArmR.rotation = Vector3(0, 0, 1.2)
		pa.AffeKopf.rotation.y = sin(Time.get_ticks_msec() * 0.006) * 0.5  # benommen
		return
	var fast: bool = m.state != "wander"
	m.hop += delta * (13.0 if fast else 7.0)
	var t: float = m.hop
	var sw := sin(t) * (0.9 if fast else 0.55)
	vis.rotation.z = lerpf(vis.rotation.z, 0.0, minf(1.0, delta * 8.0))
	vis.position.y = absf(sin(t)) * (0.18 if fast else 0.08)
	vis.rotation.x = -0.25 if fast else 0.0  # beim Rennen nach vorne gebeugt
	pa.AffeBeinL.rotation.x = sw
	pa.AffeBeinR.rotation.x = -sw
	if m.hold:  # Beute mit beiden Armen ueber dem Kopf
		pa.AffeArmL.rotation = Vector3(-2.9, 0, -0.25)
		pa.AffeArmR.rotation = Vector3(-2.9, 0, 0.25)
	else:
		pa.AffeArmL.rotation = Vector3(-sw * 1.1, 0, -0.15)
		pa.AffeArmR.rotation = Vector3(sw * 1.1, 0, 0.15)
	pa.AffeSchwanz.rotation.y = sin(t * 0.7) * 0.6
	pa.AffeKopf.rotation = Vector3(sin(t * 2.0) * 0.06, sin(t * 0.37) * 0.35, 0)
	if m.has("giggle") and local_player and m.node.global_position.distance_to(local_player.global_position) < 18.0:
		m.giggle -= delta  # Update 40: Affen kichern in der Naehe
		if m.giggle <= 0.0:
			m.giggle = randf_range(7.0, 16.0)
			play_sfx("kicher", m.node.global_position + Vector3(0, 1, 0), -8.0, randf_range(0.9, 1.25))
			pa.AffeKopf.rotation.x = 0.3


# ---------------------------------------------------------------- v15: Inventar mit Reitern (Rucksack / Aufgaben / Sammelbuch / Rangliste)

const INV_TABS := ["Rucksack", "Werte", "Aufgaben", "Sammelbuch"]  # Update 106: Rangliste ist jetzt die Tafel im Camp


func _fill_inventar() -> void:
	overlay_title.text = INV_TABS[inv_tab].to_upper()
	guistil.reiter(overlay_body, INV_TABS, inv_tab, func(i: int):
		inv_tab = i
		_fill_overlay())
	match inv_tab:
		0:
			funktionen.gepaeck.fill()
		1:
			uiw.fill_werte()
		2:
			funktionen.aufgaben.fuellen(overlay_body)
		3:
			funktionen.sammelbuch.fuellen(overlay_body)


# ---------------------------------------------------------------- v17: eigene Werte (jeder levelt seinen eigenen Weg)

## [Schluessel, Name, Wirkung pro Punkt, Maximum]
const PSTATS := [
	["kraft", "Kraft", "+3 % Schaden", 30],
	["tragen", "Tragen", "+1 Platz im Rucksack", 30],
	["tempo", "Tempo", "+3 % schneller laufen", 20],
	["haendler", "Händler", "+3 % Geld beim Verkaufen", 30],
	["glueck", "Glück", "+3 % Chance auf einen Extra-Stamm", 20],
]


## Punkte eines Spielers (nach Name gespeichert, bleiben auch nach dem Prestige)
func ps(peer: int, k: String) -> int:
	return int(prog.get("pst", {}).get(_pname(peer), {}).get(k, 0))


func pstat_free(peer: int) -> int:
	var used := 0
	for v in prog.get("pst", {}).get(_pname(peer), {}).values():
		used += int(v)
	return int(prog.get("lvl", 0)) + 1 - used  # 1 Punkt zum Start + 1 pro Team-Level


@rpc("any_peer", "call_local", "reliable")
func req_stat(k: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var def: Array = []
	for d in PSTATS:
		if d[0] == k:
			def = d
	if def.is_empty() or pstat_free(sender) <= 0 or ps(sender, k) >= int(def[3]):
		return
	var all: Dictionary = prog.get("pst", {})
	var mine: Dictionary = all.get(_pname(sender), {})
	mine[k] = int(mine.get(k, 0)) + 1
	all[_pname(sender)] = mine
	prog.pst = all
	sync_prog.rpc(prog)


# ---------------------------------------------------------------- v17: Lieblingsaxt, Schaerfe, Hitze, Meisterschaft, Rekorde, Titel, Team-Combo

const MASTERY_STEPS := [25, 100, 400, 1500, 5000]
const TITLES := [[0, "Grünschnabel"], [30, "Holzhacker"], [150, "Baumfäller"], [600, "Waldmeister"], [2500, "Baumflüsterer"], [10000, "Holzlegende"]]
const RECORDS := {"combo": "Längste Combo", "domino": "Größte Domino-Kette", "verkauf": "Meistes Geld auf einmal"}
var tree_hitter := {}   # Baum -> [peer, ms] fuer Team-Combos
var saw_heat := 0.0
var saw_over := 0.0
var heat_bar: ProgressBar


func axe_need(lv: int) -> float:
	return 60.0 * pow(1.22, lv)


## Host: die Team-Axt sammelt mit jedem Treffer Erfahrung
func _axe_xp(n: float) -> void:
	var lv := int(prog.get("axe_lvl", 0))
	if lv >= 50:
		return
	prog.axe_xp = float(prog.get("axe_xp", 0.0)) + n
	if float(prog.axe_xp) >= axe_need(lv):
		prog.axe_xp = 0.0
		prog.axe_lvl = lv + 1
		_send_team(0, "Eure Axt \"%s\" ist jetzt Level %d!  +3 %% Schaden für immer." % [str(prog.get("axe_name", "Hedwig")), lv + 2])
		play_fanfare.rpc()


func sharpen_cost() -> float:
	return maxf(25.0, floorf(90.0 * stufe_teuer(1.62, tool_level) * geld_s() * 0.04))


@rpc("any_peer", "call_local", "reliable")
func req_sharpen() -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	if money < sharpen_cost():
		return
	money -= sharpen_cost()
	if not buffs.has(sender):
		buffs[sender] = {}
	buffs[sender]["scharf"] = Time.get_ticks_msec() / 1000.0 + 300.0
	_send_inv(sender)
	craft_anim.rpc_id(sender, "Tool%d" % tool_m(tool_tier()), "Frisch geschärft!", "schleifen")
	_send_team(0, "%s hat die Axt geschärft: +25 %% Schaden für 5 Minuten!" % _pname(sender))


## Zwei verschiedene Spieler am selben Baum innerhalb von 3 s: +20 % Schaden
func _team_combo(key: int, peer: int, now: int) -> float:
	var last: Array = tree_hitter.get(key, [0, 0])
	tree_hitter[key] = [peer, now]
	if tree_hitter.size() > 200:
		tree_hitter.clear()
	if int(last[0]) != 0 and int(last[0]) != peer and now - int(last[1]) < 3000:
		if randf() < 0.15:
			notify.rpc("TEAM-COMBO!  %s + %s: +20 %% Schaden" % [_pname(peer), _pname(int(last[0]))])
		return 1.2
	return 1.0


func mastery_stars(z: int) -> int:
	var n := int(prog.get("mast", {}).get(str(z), 0))
	var st := 0
	for t in MASTERY_STEPS:
		if n >= t:
			st += 1
	return st


func mastery_mult(z: int) -> float:
	return 1.0 + 0.05 * mastery_stars(z)


func _mastery_add(z: int) -> void:
	if z <= 0:
		return
	var m: Dictionary = prog.get("mast", {})
	var before := mastery_stars(z)
	m[str(z)] = int(m.get(str(z), 0)) + 1
	prog.mast = m
	if mastery_stars(z) > before:
		_send_team(0, "MEISTERSCHAFT: %s-Holz %s  (+5 %% Holzwert)" % [ZONES[z].name, "★".repeat(mastery_stars(z))])
		play_fanfare.rpc()


func _record(k: String, v: float, peer: int) -> void:
	var r: Dictionary = prog.get("rek", {})
	var old: Array = r.get(k, [0.0, ""])
	if v <= float(old[0]):
		return
	r[k] = [v, _pname(peer)]
	prog.rek = r
	if float(old[0]) > 0.0 and (k != "combo" or int(v) % 25 == 0) and (k != "verkauf" or v >= float(old[0]) * 2.0):  # sonst alle paar Sekunden
		_send_team(0, "NEUER REKORD!  %s: %s von %s" % [RECORDS[k], fmt(v) if k == "verkauf" else str(int(v)), _pname(peer)])


func title_of(pname: String) -> String:
	var n := int(stats.get(pname, {}).get("baeume", 0))
	var t := ""
	for tt in TITLES:
		if n >= int(tt[0]):
			t = tt[1]
	return t


## Kettensaegen werden bei Dauerbetrieb heiss (nur lokal)
func _heat_tick(delta: float) -> void:
	saw_over = maxf(0.0, saw_over - delta)
	saw_heat = maxf(0.0, saw_heat - delta * (30.0 if saw_over > 0.0 else 12.0))
	if heat_bar == null:
		heat_bar = ProgressBar.new()
		heat_bar.show_percentage = false
		heat_bar.max_value = 100.0
		heat_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		heat_bar.offset_left = -60
		heat_bar.offset_right = 60
		heat_bar.offset_top = 16
		heat_bar.offset_bottom = 26
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0, 0, 0, 0.5)
		bg.set_corner_radius_all(4)
		heat_bar.add_theme_stylebox_override("background", bg)
		ui_root.add_child(heat_bar)
	heat_bar.visible = in_game and saw_heat > 4.0
	heat_bar.value = saw_heat
	var fill := StyleBoxFlat.new()
	fill.set_corner_radius_all(4)
	fill.bg_color = Color(1, 0.25, 0.1) if saw_over > 0.0 else Color(1, 0.6 - saw_heat * 0.004, 0.1)
	heat_bar.add_theme_stylebox_override("fill", fill)


func saw_hot_hit() -> bool:
	var tier := tool_tier()
	if not saege_hand(_pname(_my_id())):
		return false
	if saw_over > 0.0:
		return true
	saw_heat += 4.5 * (1.0 - 0.04 * u("kuehlung"))
	if saw_heat >= 100.0:
		saw_over = 3.0
		notify_local("Die Säge ist überhitzt!  3 Sekunden abkühlen lassen...")
		play_sfx("warnung", null, -4.0)
	return false


# ---------------------------------------------------------------- v15: Holzpreis-Tafel an der Saegemuehle (wie der Plort-Markt)

var price_rows := []     # [{log, name, price, trend}]
var price_title: Label3D
var price_acc := 0.0


func _build_price_board(st: Node3D) -> void:
	var bd := Node3D.new()
	bd.position = Vector3(-10.0, 0, -1.5)
	bd.rotation.y = -0.35  # Schrift schaut zum Lager (-Z)
	st.add_child(bd)
	var wood := Color(0.4, 0.25, 0.13)
	for x in [-3.5, 3.5]:
		_box(Vector3(0.35, 5.6, 0.35), Vector3(x, 2.8, 0), wood, bd)
	_box(Vector3(7.2, 4.3, 0.18), Vector3(0, 3.25, 0), Color(0.16, 0.12, 0.09), bd, false)   # Tafel
	_box(Vector3(7.5, 0.3, 0.3), Vector3(0, 5.5, 0), wood, bd, false)
	_box(Vector3(7.5, 0.3, 0.3), Vector3(0, 1.05, 0), wood, bd, false)
	_box(Vector3(7.5, 0.12, 0.45), Vector3(0, 5.72, 0), Color(0.85, 0.25, 0.2), bd, false)  # Daechlein
	_dress(bd, "PreisTafel", [], "res://models/saegewerk.glb")  # Update 149: Rundholz-Rahmen statt Klötze
	price_title = Label3D.new()
	price_title.font = font_bold
	price_title.font_size = 64
	price_title.pixel_size = 0.008
	price_title.outline_size = 12
	price_title.modulate = Color(1, 0.82, 0.3)
	price_title.text = "HOLZPREISE"
	price_title.position = Vector3(0, 4.95, -0.12)
	price_title.rotation.y = PI
	bd.add_child(price_title)
	price_rows.clear()
	for i in 8:
		var y := 4.45 - i * 0.44
		var lg := MeshInstance3D.new()
		lg.mesh = log_mesh
		lg.rotation.z = PI / 2
		lg.scale = Vector3(0.55, 0.5, 0.55)
		lg.position = Vector3(3.05, y, -0.2)
		bd.add_child(lg)
		var row := {"log": lg}
		for f in [["name", 2.65, HORIZONTAL_ALIGNMENT_LEFT], ["price", -1.5, HORIZONTAL_ALIGNMENT_RIGHT], ["trend", -3.2, HORIZONTAL_ALIGNMENT_RIGHT]]:
			var l := Label3D.new()
			l.font = font_bold
			l.font_size = 40
			l.pixel_size = 0.009
			l.outline_size = 8
			l.horizontal_alignment = f[2]
			l.position = Vector3(f[1], y, -0.12)
			l.rotation.y = PI
			bd.add_child(l)
			row[f[0]] = l
		price_rows.append(row)
	_update_price_board()


func _update_price_board() -> void:
	if price_rows.is_empty():
		return
	var z0 := maxi(1, unlocked_zone - 7)
	for i in price_rows.size():
		var row: Dictionary = price_rows[i]
		var z := z0 + i
		var frei := z <= unlocked_zone
		row.log.visible = z <= MAX_ZONE
		row.price.visible = frei
		row.trend.visible = frei
		row.name.modulate = Color.WHITE if frei else Color(0.62, 0.55, 0.48)
		if not frei:  # noch zu: Umriss vom Stamm und Fragezeichen, damit die Tafel neugierig macht
			row.log.material_override = funktionen.umriss() if funktionen else _mat(Color(0.3, 0.24, 0.19))
			row.log.set_meta("z", -1)
			row.name.text = "???" if z <= MAX_ZONE else ""
			continue
		if int(row.log.get_meta("z", -1)) != z:
			row.log.set_meta("z", z)
			row.log.material_override = _mat(ZONES[z].bark)
		var per := zone_value(z) * market_f(z) * mill_mult() * money_mult()
		row.name.text = ZONES[z].wood
		row.price.text = fmt(per)
		var h: Array = market_hist[z] if z < market_hist.size() else [1.0]
		var prev: float = float(h[h.size() - 2]) if h.size() >= 2 else 1.0
		var ch := (market_f(z) / maxf(prev, 0.01) - 1.0) * 100.0
		row.trend.text = ("+%d%%" % roundi(ch)) if ch >= 0.5 else (("%d%%" % roundi(ch)) if ch <= -0.5 else "=")
		row.trend.modulate = Color(0.45, 1, 0.4) if ch >= 0.5 else (Color(1, 0.4, 0.35) if ch <= -0.5 else Color(0.85, 0.85, 0.8))
		row.price.modulate = Color(1, 0.95, 0.75) if market_f(z) < 1.3 else Color(1, 0.75, 0.25)


# ---------------------------------------------------------------- v15: Holzlager wie in The Forest (bau- und verschiebbar)

func wood_cap() -> int:
	var n := 0
	for id in pieces:
		if int(pieces[id].type) == RACK_T:
			n += 1
		elif int(pieces[id].type) == BIG_RACK_T:
			n += BIG_RACK_CAP / RACK_CAP
		elif foerder and int(pieces[id].type) == foerder.lager_t():
			n += foerder.LAGER_PLUS
	return funktionen.lagerhaus.platz() + RACK_CAP * n


func _near_rack(p: Vector3, d: float) -> bool:
	if _flat(p).distance_to(_flat(station_pos.truhe)) < d:
		return true
	for id in pieces:
		if int(pieces[id].type) in [RACK_T, BIG_RACK_T] and _flat(p).distance_to(_flat(pieces[id].pos)) < d * (1.2 if int(pieces[id].type) == BIG_RACK_T else 0.6):
			return true
	return false


func _make_rack(n: Node3D, collide: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh("res://models/holzlager.glb", "Holzlager")  # art/holzlager.py
	n.add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(3.8, 2.2, 2.1)
		cs.shape = bx
		cs.position.y = 1.1
		sb.add_child(cs)
		n.add_child(sb)
	var logs := Node3D.new()
	logs.name = "rack_logs"
	n.add_child(logs)
	var lb := Label3D.new()
	lb.name = "rack_lbl"
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font = font_bold
	lb.font_size = 44
	lb.outline_size = 10
	lb.position = Vector3(0, 2.45, 0)  # unter dem Brett der Lagerhalle, sonst verdeckt es den Stand
	lb.add_to_group("wname")  # nur beim Hinschauen und nicht riesig vor der Nase
	n.add_child(lb)


## Staemme sichtbar in die Lager stapeln (Hauptlager zuerst, dann die gebauten)
func _fill_racks() -> void:
	var racks := []
	var tr: Node3D = station_nodes.get("truhe")
	if tr:
		racks.append([tr, funktionen.lagerhaus.platz()])
	for id in pieces:
		if int(pieces[id].type) == RACK_T and is_instance_valid(pieces[id].get("node")):
			racks.append([pieces[id].node, RACK_CAP])
		elif foerder and int(pieces[id].type) == foerder.lager_t() and is_instance_valid(pieces[id].get("node")):
			racks.append([pieces[id].node, RACK_CAP * foerder.LAGER_PLUS])
	var left := wood_store
	for r in racks:
		var node: Node3D = r[0]
		var cap: int = r[1]
		var have := mini(left, cap)
		left -= have
		var lb := node.get_node_or_null("rack_lbl") as Label3D
		if lb:
			lb.text = "HOLZLAGER  %d / %d" % [have, cap]
			lb.modulate = Color(1, 0.55, 0.4) if have >= cap else Color(1, 0.92, 0.7)
		var lg := node.get_node_or_null("rack_logs") as Node3D
		if lg == null:
			continue
		var lagen: Array[Transform3D] = funktionen.lagerhaus.stapel(have / float(cap), node == tr)
		var mm := lg.get_child(0) as MultiMeshInstance3D if lg.get_child_count() > 0 else null
		if mm == null:  # Update 203: alle Stämme in einem Rutsch gezeichnet
			mm = MultiMeshInstance3D.new()
			mm.multimesh = MultiMesh.new()
			mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			mm.multimesh.mesh = log_mesh
			mm.material_override = log_mat
			lg.add_child(mm)
		if mm.multimesh.instance_count != lagen.size():
			mm.multimesh.instance_count = lagen.size()
			for i in lagen.size():
				mm.multimesh.set_instance_transform(i, lagen[i])


# ---------------------------------------------------------------- v15: Saegewerk-Animation beim Verkaufen

## Alle: Staemme rollen ueber das Band durch die Kreissaege und kommen als Bretter raus
@rpc("authority", "call_local", "reliable")
func saw_fx(n: int) -> void:
	var st: Node3D = station_nodes.get("muehle")
	if st == null or local_player == null or local_player.global_position.distance_to(st.global_position) > 60.0:
		return
	saw_busy = 1.2 + n * 0.45
	if sawdust_pile:
		sawdust_pile.scale = Vector3.ONE * minf(2.4, sawdust_pile.scale.x + 0.015 * n)
	if industrie and industrie.muehle_fx(n):
		return  # C-Liste: Einzug-Kette, Schnitt, Bretterstapel
	var plank := BoxMesh.new()
	plank.size = Vector3(1.3, 0.1, 0.45)
	var plank_mat := _mat(Color(0.88, 0.68, 0.42))
	for i in n:
		var l := MeshInstance3D.new()
		l.mesh = log_mesh
		l.material_override = log_mat
		l.rotation = Vector3(0, 0, PI / 2)
		l.scale = Vector3(1, 0.8, 1)
		st.add_child(l)
		l.position = Vector3(-6.0, 1.42, -0.6)
		var tw := l.create_tween()
		tw.tween_interval(i * 0.45)
		tw.tween_property(l, "position:x", -0.5, 0.9)
		tw.tween_callback(func():
			play_sfx("chop", st.to_global(Vector3(0, 1.5, -0.6)), -4.0, 1.6)
			chips(st.to_global(Vector3(0, 1.4, -0.6)), Color(0.95, 0.8, 0.55), 10)
			l.mesh = plank
			l.rotation = Vector3.ZERO
			l.scale = Vector3.ONE
			l.material_override = plank_mat)
		tw.tween_property(l, "position:x", 5.6, 1.0)
		tw.tween_property(l, "position:y", 0.9, 0.2)
		tw.tween_callback(l.queue_free)


# ---------------------------------------------------------------- v15: Holzfaeller-Trupp - Helfer faellen echte Baeume und tragen das Holz

const WORKER_MAX := 8
const WORKER_SPEED := 4.5
const WORKER_CHOP := 10.0     # Sekunden pro Baum (Helfer-Plan: langsam, Helfer sind Nebenbonus)
var workers := []             # Host: [{kind, pos, yaw, state, tree, t, sector}]
var worker_vis := []          # Alle: [{node, arm, log, pos, yaw, state, kind, t}]
var worker_sync_acc := 0.0


func _worker_kinds() -> Array:
	if int(prog.get("crew_v", 0)) >= 1:  # Update 77: die Crew steht in prog.hw, jeder kennt seine Art
		var out := []
		for h in prog.get("hw", []):
			if out.size() < WORKER_MAX:
				out.append(int(h.get("k", 0)))
		return out
	return _worker_kinds_alt()


## Alte Spielstaende: Helfer-Stufen pro Art, die besten zuerst
func _worker_kinds_alt() -> Array:
	var kinds := []
	for i in range(HELPERS.size() - 1, -1, -1):  # die besten Helfer zuerst
		for j in mini(int(helpers[i]), WORKER_MAX - kinds.size()):
			kinds.append(i)
	return kinds


## Naechster lebender Baum aus den offenen Zonen in der Naehe eines Punkts
func _worker_find_tree(near: Vector3) -> int:
	var c := Vector2i(floori(near.x / CHUNK), floori(near.z / CHUNK))
	var best := -1
	var bd := 1e9
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for i in chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if t_state[i] != 0 or t_zone[i] < 1 or t_zone[i] > unlocked_zone:
					continue
				var d := Vector2(t_pos[i].x - near.x, t_pos[i].y - near.z).length()
				if d < bd:
					bd = d
					best = i
	return best


## Host: einfache Zustandsmaschine pro Helfer, Ergebnis geht per RPC an alle
## Zustaende: 0 suchen, 1 zum Baum, 2 hacken, 3 zum Saegewerk tragen, 4 sitzt am Feuer, 5 zum Feuer, 6 zu einem Stamm am Boden
func _workers_tick(delta: float) -> void:
	if not multiplayer.is_server() or not in_game:
		return
	var kinds := _worker_kinds()
	while workers.size() > kinds.size():
		workers.pop_back()
	_hw_ensure(kinds.size())
	var mill: Vector3 = _flat(st_ort("muehle", Vector3(0, 0, -5.5)))
	hmarkt.trage_tick()  # Update 96: getragene Helfer gehen mit ihrem Träger
	for k in kinds.size():
		if k >= workers.size():
			workers.append({"kind": kinds[k], "pos": mill + Vector3(randf_range(-3, 3), 0, randf_range(-3, 0)), "yaw": 0.0, "state": 8 if hmarkt.traeger.has(k) else 0, "tree": -1, "t": 0.0, "sector": k * TAU / WORKER_MAX + 0.4, "drop": -1})
		var w: Dictionary = workers[k]
		var hw: Dictionary = prog.hw[k]
		w.kind = kinds[k]
		if berufe.fahrer.unterwegs(k) and berufe.tick(k, w, hw, delta):  # Runde 204: erst heimfahren, dann hört er wieder auf andere
			continue
		if trupp.tick(k, w, hw, delta):  # Update 149: hackt an einem markierten Baum mit
			continue
		if holztafel.helfer_tick(k, w, hw, delta):  # von der Holztafel gerufen
			continue
		if funktionen.team.helfer.tick(k, w, hw, delta):  # Update 161: Komm mit, Warte
			continue
		if int(w.state) == 8:  # wird getragen
			if not hmarkt.traeger.has(k):
				w.state = 0
			continue
		if sammler.tick(k, w, hw, delta):  # Update 156: holt Holz, das bei einem Spieler am Boden liegt
			continue
		if berufe.tick(k, w, hw, delta):  # Update 120: Beruf-Arbeitsort oder Erkundung
			continue
		if helfer2.tick(k, w, hw, delta):  # Update 106: Werkplatz im Camp (sägen, tragen, stapeln)
			continue
		var rest := _hw_wants_rest(hw)
		if rest and int(w.state) < 4 and int(w.state) != 3:
			w.state = 5
		match int(w.state):
			0:  # Arbeit suchen
				var post := _hw_post(hw)
				if post != Vector3.INF:  # Update 54: am eigenen Arbeitsposten im Wald fällen
					w.tree = _worker_find_tree_r(post, POST_R)
					w.state = 1 if w.tree >= 0 else 0
					if w.tree < 0:
						w.t += delta
						if w.t > 3.0:
							w.t = 0.0
							w.state = 5
					continue
				w.state = 5  # Helfer-Plan: ohne Sitz keine Arbeit, er wartet am Feuer
			1:  # hinlaufen
				if t_state[w.tree] != 0:
					w.state = 0
					continue
				var goal: Vector3 = tree_pos(w.tree) + (_flat(w.pos) - tree_pos(w.tree)).normalized() * (tree_r(w.tree) + 0.9)
				if _worker_walk(w, goal, delta, POST_SPEED if _hw_post(hw) != Vector3.INF else WORKER_SPEED):
					w.state = 2
					w.t = 0.0
			2:  # hacken (Level und Laune machen schneller)
				var tp := tree_pos(w.tree)
				w.yaw = atan2(-(tp.x - w.pos.x), -(tp.z - w.pos.z))
				if t_state[w.tree] != 0:
					w.state = 0
					continue
				w.t += delta * hw_speed(hw)
				if w.t >= WORKER_CHOP:
					var idx: int = w.tree
					var dir: Vector3 = (tp - _flat(w.pos)).normalized()
					if stur.helfer(idx, w.pos):  # Update 158: der Baum weigert sich, der Helfer versucht es weiter
						w.t = 0.0
						continue
					w.lz = clampi(int(t_zone[idx]), 1, MAX_ZONE)
					t_state[idx] = 1
					fell_tree.rpc(idx, dir)
					_hw_work(k, hw)
					# Update 54: echter Stamm, wird zum naechsten Laster/Saegewerk getragen (Helfer-Plan: nur das bringt Geld)
					w.val = tree_value(idx) * SIZE_WOOD[t_size[idx]] * POST_EFF * (1.5 if str(hw.get("tr", "")) == "stark" else 1.0)
					w.goal = _hw_delivery(w.pos)
					_stat(1, "baeume", 1)
					w.state = 7
			3:  # Stamm zum Saegewerk tragen (Update 93: mit Schubkarre, in den naechsten Einwurf-Trichter, wenn einer naeher ist)
				if not w.has("tz"):
					w.tz = foerder.helfer_ziel(w.pos, mill) if foerder else -1
				var tz := int(w.tz)
				if tz >= 0 and not pieces.has(tz):
					tz = -1
				if _worker_walk(w, foerder.trichter_pos(tz) if tz >= 0 else mill + Vector3(randf_range(-2, 2), 0, 0), delta):
					if tz >= 0:
						foerder.einfuellen(tz, [[int(w.get("lz", 1)), 0.0]])
					w.erase("tz")
					w.state = 0
			4:  # Feierabend am Feuer: Laune tankt auf
				hw.mood = minf(100.0, float(hw.mood) + delta * (0.35 + 0.35 * dorf_lvl()) * (2.0 if str(hw.get("tr", "")) == "traeumer" else 1.0))
				var seat := _hw_seat(k)
				w.pos = seat
				w.yaw = atan2(-(FIRE_POS.x - seat.x), -(FIRE_POS.z - seat.z))
				if not rest and hw_job(hw) != "":  # ohne Arbeit bleibt er am Feuer sitzen
					w.state = 0
			5:  # zum Feuer gehen
				if _worker_walk(w, _hw_seat(k), delta):
					w.state = 4
			7:  # Update 54: Stamm vom Posten abliefern
				if not w.has("tz"):
					w.tz = foerder.helfer_ziel(w.pos, w.goal) if foerder and not funktionen.lagerhaus.will() else -1
				var tz7 := int(w.tz)
				if tz7 >= 0 and pieces.has(tz7):  # Update 93: aufs Band statt selbst verkaufen
					if _worker_walk(w, foerder.trichter_pos(tz7), delta, POST_SPEED):
						foerder.einfuellen(tz7, [[int(w.get("lz", 1)), float(w.val)]])
						w.erase("tz")
						w.state = 0
					continue
				w.erase("tz")
				if _worker_walk(w, w.goal, delta, POST_SPEED):
					if berufe.fahrer.annehmen(w):  # Runde 204: das Geld kommt, wenn der Laster damit am Holzhof ist
						w.state = 0
						continue
					var got: float = holzhof.ankunft(1, 1, float(w.val) * mill_mult() * money_mult(), "helfer", w.goal)  # Update 105
					money += got
					prog["post_earned"] = float(prog.get("post_earned", 0.0)) + got
					post_fx.rpc(w.goal, got)
					w.state = 0
			6:  # Stamm vom Boden aufsammeln
				if not drops.has(int(w.drop)):
					w.state = 0
					continue
				if _worker_walk(w, drops[int(w.drop)].node.position, delta):
					w.lz = clampi(int(drop_zone.get(int(w.drop), 1)), 1, MAX_ZONE)
					money += float(drop_val.get(int(w.drop), 10.0)) * mill_mult() * money_mult() * HW_COLLECT
					helfer_geld += float(drop_val.get(int(w.drop), 10.0)) * mill_mult() * money_mult() * HW_COLLECT
					drop_val.erase(int(w.drop))
					drop_zone.erase(int(w.drop))
					remove_drop.rpc(int(w.drop))
					_hw_work(k, hw)
					w.state = 3
	worker_sync_acc -= delta
	if worker_sync_acc <= 0.0:
		worker_sync_acc = 0.15
		var ps := PackedVector3Array()
		var ys := PackedFloat32Array()
		var st := PackedByteArray()
		var ks := PackedByteArray()
		for w in workers:
			ps.append(w.pos)
			ys.append(w.yaw)
			st.append(int(w.state))
			ks.append(int(w.kind))
		sync_workers.rpc(ps, ys, st, ks)


func _worker_walk(w: Dictionary, goal: Vector3, delta: float, speed := WORKER_SPEED) -> bool:
	var to: Vector3 = _flat(goal) - _flat(w.pos)
	if to.length() < 0.4:
		return true
	w.yaw = atan2(-to.x, -to.z)
	w.pos = _flat(w.pos) + to.normalized() * minf(to.length(), speed * delta)
	return false


## Host (Pflanzer, Helfer-Plan): ein reifer Setzling kommt in den Wald. Der nächste gefällte Baum bei p wächst sofort nach.
func baum_nachpflanzen(p: Vector3) -> bool:
	var best := -1
	var bd := 1e9
	for i in _trees_near(p, 60.0):
		if t_state[i] == 1 and t_zone[i] >= 1 and t_zone[i] <= unlocked_zone and i != draussen.spaet.nest.stumpf():
			var d := tree_pos(i).distance_to(_flat(p))
			if d < bd:
				bd = d
				best = i
	if best < 0:
		return false
	t_state[best] = 0
	t_hp[best] = tree_max_hp(best)
	regrow.rpc(best)
	return true


@rpc("authority", "call_local", "unreliable")
func sync_workers(ps: PackedVector3Array, ys: PackedFloat32Array, st: PackedByteArray, ks: PackedByteArray) -> void:
	while worker_vis.size() > ps.size():
		var v: Dictionary = worker_vis.pop_back()
		v.node.queue_free()
	for i in ps.size():
		if i >= worker_vis.size() or int(worker_vis[i].kind) != ks[i]:
			if i < worker_vis.size():
				worker_vis[i].node.queue_free()
			var n := _make_helper(ks[i])
			add_child(n)
			n.global_position = ps[i]
			var lg := MeshInstance3D.new()
			lg.mesh = log_mesh
			lg.material_override = log_mat
			lg.rotation = Vector3(0, 0, PI / 2)
			lg.scale = Vector3(0.9, 0.8, 0.9)
			lg.position = Vector3(0, 1.55, 0.1)
			n.add_child(lg)
			var hk := MeshInstance3D.new()  # Update 93: Helfer schieben ihr Holz in einer gruenen Schubkarre
			hk.mesh = glb_mesh("res://models/foerder.glb", "HelferKarre")
			hk.name = "karre"
			hk.position = Vector3(0, 0, -1.15)
			hk.visible = false
			n.add_child(hk)
			var lb := Label3D.new()
			lb.text = _hw_label(i, ks[i])  # v20: jeder Helfer hat einen Namen, Update 35: Level + Laune
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.font_size = 30
			lb.outline_size = 8
			lb.position = Vector3(0, 2.4, 0)
			lb.visibility_range_end = 30.0
			n.add_child(lb)
			var v := {"node": n, "arm": n.get_node_or_null("arm"), "log": lg, "karre": hk, "pos": ps[i], "yaw": ys[i], "state": st[i], "kind": ks[i], "t": randf() * TAU, "lb": lb}
			if i < worker_vis.size():
				worker_vis[i] = v
			else:
				worker_vis.append(v)
		worker_vis[i].pos = ps[i]
		worker_vis[i].yaw = ys[i]
		worker_vis[i].state = st[i]


func _workers_visual(delta: float) -> void:
	for vi in worker_vis.size():
		var v: Dictionary = worker_vis[vi]
		var n: Node3D = v.node
		if hmarkt and hmarkt.trage_visual(vi, n):  # Update 96: liegt auf der Schulter
			v.log.visible = false
			v.karre.visible = false
			v.lb.visible = false
			continue
		if hschule and vi < prog.get("hw", []).size():
			hschule.ausruesten(v, hw_lvl(prog.hw[vi]))  # Helfer-Plan: Halstuch-Farbe zeigt das Level
		if n.rotation.x != 0.0:
			n.rotation.x = 0.0
		var k := clampf(delta * 8.0, 0.0, 1.0)
		n.global_position = n.global_position.lerp(v.pos, k if n.global_position.distance_to(v.pos) < 15.0 else 1.0)
		var blick_yaw: float = v.yaw
		if hmarkt and hmarkt.blick_i == vi and local_player and int(v.state) in [0, 1, 3, 5, 6, 7, 10, 12]:  # angeschaut: dreht sich zum Spieler
			var zu_sp: Vector3 = _flat(local_player.global_position) - _flat(n.global_position)
			blick_yaw = atan2(-zu_sp.x, -zu_sp.z)
		n.rotation.y = lerp_angle(n.rotation.y, blick_yaw, k)
		v.t += delta * (9.0 if int(v.state) in [2, 9] else 7.0)
		var walking: bool = int(v.state) in [1, 3, 5, 6, 7]
		n.position.y = absf(sin(v.t)) * (0.12 if walking else 0.03) - (0.32 if int(v.state) == 4 else 0.0)
		if v.arm:
			if int(v.state) == 4:  # Feierabend: Becher heben, Arm wippt gemuetlich
				v.arm.rotation.x = -0.9 + sin(v.t * 0.25) * 0.25
			else:
				v.arm.rotation.x = (absf(sin(v.t)) * 1.5 - 0.2) if int(v.state) in [2, 9] else (-1.2 if int(v.state) == 3 else sin(v.t) * 0.4)
		v.log.visible = false
		v.karre.visible = int(v.state) == 3 or int(v.state) == 7
		if int(v.state) in [2, 9] and fmod(v.t, PI) < delta * 9.0 and local_player and local_player.global_position.distance_to(n.global_position) < 25.0:
			play_sfx("chop", n.global_position + Vector3(0, 1, 0), -10.0, randf_range(0.9, 1.2))
		if helfer2:
			helfer2.visual(vi, v, n, delta)  # Update 106: Name nur beim Hinschauen, Gesicht, Werkplatz
		if berufe:
			berufe.visual(vi, v, n, delta)  # Update 120: Hut + Werkzeug, Arbeitsorte, Erkundung
		if funktionen:
			funktionen.team.helfer.visual(vi, v, n)  # Update 161: geschenkter Hut, eigenes Bett


# ---------------------------------------------------------------- v16: Tutorial mit Fee "Lumi" (lokal, Fortschritt in einstellungen.cfg)

var tut_flags := {}
var tut_fee: Node3D
var tut_wings: Array = []
var tut_crumbs: Array = []


## Update 75: Lumi in der Welt ansprechen ([E] in ihrer Naehe)
func lumi_near() -> bool:
	return tut_fee != null and tut_fee.visible and local_player != null and _flat(tut_fee.global_position).distance_to(_flat(local_player.global_position)) < 4.5


func _lumi_im_blick() -> bool:
	if tut_fee == null or not tut_fee.visible or local_player == null:
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var to := tut_fee.global_position + Vector3(0, 0.4, 0) - cam.global_position
	return to.length() < 14.0 and (-cam.global_basis.z).dot(to.normalized()) > 0.985


func lumi_talk() -> void:
	if tutor and tutor.reden():  # Update 108
		return
	var lines := [goal_label.text.replace("ZIEL: ", "Dein Ziel: ") if goal_label else "", finale.progress_text(),
		"Tipp: Bäckerin Berta und Mitspielen mit der Band geben dir mehr Schaden. Alles stapelt sich!",
		"Tipp: Im Rucksack [Tab] kannst du alles auf einmal verkaufen. Was ein Schloss hat, bleibt da.",
		"Tipp: Auf der Rangliste im Camp ist deine Zeile gold.",
		"Tipp: Domino-Kraft wächst an deinem eigenen Baum. Jede Stufe reißt mehr Bäume mit.",
		"Na, verlaufen? Ich fliege am Lagerfeuer rum. Komm vorbei, dann lache ich dich persönlich aus."]
	lumi_say(str(lines[randi() % lines.size()]))


## Update 78: Lumi sagt etwas (nur nach dem Tutorial, sonst laeuft das Tutorial weiter)
func lumi_say(txt: String) -> void:
	if tutor:  # Update 108: Sprechblase an Lumi statt Kasten
		tutor.sagen(txt)


## Lumi und ihre Leuchtpunkte (tutorial.gd steuert sie)
func _tut_build() -> void:
	tut_fee = Node3D.new()
	add_child(tut_fee)
	# Figuren-Baukasten: Lumi ist echt klein (0.6 m, art/fee.py), Skala 1 wie alle Figuren
	var body := MeshInstance3D.new()
	body.mesh = glb_mesh("res://models/fee.glb", "Fee")  # art/fee.py
	tut_fee.add_child(body)
	tut_wings.clear()
	for nmw in ["FeeFluegelL", "FeeFluegelR"]:
		var w := MeshInstance3D.new()
		w.mesh = glb_mesh("res://models/fee.glb", nmw)
		w.position = glb_pos("res://models/fee.glb", nmw)
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.5, 1.0, 0.9, 0.7)
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wm.cull_mode = BaseMaterial3D.CULL_DISABLED
		wm.emission_enabled = true
		wm.emission = Color(0.1, 0.35, 0.3)
		w.material_override = wm
		tut_fee.add_child(w)
		tut_wings.append(w)
	var light := OmniLight3D.new()
	light.light_color = Color(0.85, 1.0, 0.6)
	light.light_energy = 0.9
	light.omni_range = 5.0
	light.position = Vector3(0, 0.3, 0)
	tut_fee.add_child(light)
	var sp := CPUParticles3D.new()
	sp.amount = 28
	sp.lifetime = 1.3
	sp.local_coords = false
	var spm := SphereMesh.new()
	spm.radius = 0.03
	spm.height = 0.06
	spm.radial_segments = 4
	spm.rings = 2
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(1, 0.95, 0.55)
	spm.material = smat
	sp.mesh = spm
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sp.emission_sphere_radius = 0.15
	sp.direction = Vector3.DOWN
	sp.spread = 40.0
	sp.initial_velocity_min = 0.1
	sp.initial_velocity_max = 0.4
	sp.gravity = Vector3(0, -0.6, 0)
	sp.scale_amount_min = 0.5
	sp.scale_amount_max = 1.2
	sp.position = Vector3(0, 0.2, 0)
	tut_fee.add_child(sp)
	# Kleine goldene Pfeile auf dem Boden: der Weg zum Ziel (bis Update 157 blasse Scheiben, eine lag immer vor den Füßen)
	var cm := _cyl(0.24, 0.24, 0.04, 3)
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color(1, 0.95, 0.4, 0.95)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.material = cmat
	tut_crumbs.clear()
	for i in 12:
		var c := MeshInstance3D.new()
		c.mesh = cm
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		tut_crumbs.append(c)


## "[E]" usw. als gelbe Tastenkappe
func _tut_bbcode(t: String) -> String:
	var re := RegEx.new()
	re.compile("\\[([^\\]]+)\\]")
	return re.sub(tr(t), "[bgcolor=#f2b821][b] $1 [/b][/bgcolor]", true)


func _ground_y(p: Vector3, fallback: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 6, 0), p + Vector3(0, -8, 0))
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else fallback


# ---------------------------------------------------------------- v18: Fritz & Musik
## Fritz spielt Wunschlieder fuer alle. Host fuehrt die Warteschlange; die Noten reisen mit,
## damit auch eigene MIDI-Dateien bei allen Mitspielern gleich klingen.
const SONG_QUEUE_MAX := 10
var juke: Node
var song_queue: Array = []      # Host: [{t, n, by}]
var queue_view: Array = []      # alle: [[Titel, Wer], ...]
var song_by := ""
var fritz_tab := 0               # 0 Fritz' Lieder, 1 Deine Lieder, 2 Bibliothek


func _juke_setup() -> void:
	juke = preload("res://jukebox.gd").new()
	add_child(juke)
	juke.setup(self, sloth)
	juke.song_finished.connect(_song_done)
	juke.lib_changed.connect(func():
		if overlay_kind in ["fritz", "fk_Gitarre"]:
			_fill_overlay())
	get_window().files_dropped.connect(_on_files_dropped)


func _on_files_dropped(files: PackedStringArray) -> void:
	var added: Array = juke.import_files(files)
	if added.is_empty():
		notify_local("Nur Musik-Dateien gehen: .mid (Fritz spielt) oder .mp3/.ogg (Radio).")
		return
	notify_local("Neue Lieder für Fritz: " + ", ".join(added))
	fritz_tab = 1
	if overlay_kind == "fritz":
		_fill_overlay()


func wish_song(t: String, data: PackedInt32Array) -> void:
	if data.size() < 9:
		notify_local("Das Lied konnte Fritz nicht lesen.")
		return
	req_song_z.rpc_id(1, t, juke.SATZ.packen(data))
	play_sfx("pop", null, -6.0, 1.2)


## Übers Netz reisen die Noten gepackt (bandsatz.gd), die großen MIDIs sonst über 100 KB
@rpc("any_peer", "call_local", "reliable")
func req_song_z(t: String, z: PackedByteArray) -> void:
	if multiplayer.is_server():
		req_song(t, juke.SATZ.auspacken(z))


func req_song(t: String, data: PackedInt32Array) -> void:
	if data.size() < 9 or data.size() % 3 != 0 or t.length() > 60:
		return
	var p := _player(_sender())
	var by: String = p.player_name if p else "?"
	if song_queue.size() >= SONG_QUEUE_MAX:
		_tell(_sender(), "Fritz' Wunschliste ist voll. Warte kurz.")
		return
	song_queue.append({"t": t, "n": data, "by": by})
	if band_pause():
		_tell(_sender(), "Die Band macht Pause. Dein Wunsch kommt dran, wenn sie wieder spielt.")
	elif not juke.playing or juke.auto:
		_start_next_song()
	else:
		_tell(_sender(), "Gewünscht! Platz %d in der Warteschlange." % song_queue.size())
	_sync_song_queue()


func _start_next_song() -> void:
	if song_queue.is_empty() or band_pause() or funktionen.konzert.still():
		return
	var s: Dictionary = song_queue.pop_front()
	play_song_z.rpc(s.t, juke.SATZ.packen(funktionen.bandheld.fuer_lied(s.n)), s.by, 0)
	_sync_song_queue()


## id: nur an diesen Spieler (gerade dazugekommen), 0 = alle
func _sync_song_queue(id := 0) -> void:
	var v := []
	for s in song_queue:
		v.append([s.t, s.by])
	if id == 0:
		sync_song_queue.rpc(v)
	else:
		sync_song_queue.rpc_id(id, v)


@rpc("authority", "call_local", "reliable")
func sync_song_queue(v: Array) -> void:
	queue_view = v
	if overlay_kind == "fritz":
		_fill_overlay()


## ab: so viele ms läuft das Lied schon (für Spieler, die mittendrin dazukommen)
@rpc("authority", "call_local", "reliable")
func play_song_z(t: String, z: PackedByteArray, by: String, ab: int) -> void:
	play_song(t, juke.SATZ.auspacken(z), by, ab)


func play_song(t: String, data: PackedInt32Array, by: String, ab := 0) -> void:
	juke.play(t, data, false, ab)
	song_by = by
	notify_local("Fritz spielt: %s  (Wunsch von %s)   +10 %% Geld solange Musik läuft" % [t, by])
	if overlay_kind == "fritz":
		_fill_overlay()


@rpc("any_peer", "call_local", "reliable")
func req_skip_song() -> void:
	if not multiplayer.is_server():
		return
	stop_song.rpc()
	_start_next_song()


@rpc("authority", "call_local", "reliable")
func stop_song() -> void:
	juke.stop()
	song_by = ""
	if overlay_kind == "fritz":
		_fill_overlay()


## Update 48: die Band (Fritz, Bongo, Tiki, Quaki, Rosi) kann fuer alle gestoppt werden
func band_pause() -> bool:
	return bool(prog.get("bandpause", false)) or funktionen != null and funktionen.bandtour.faehrt()


@rpc("any_peer", "call_local", "reliable")
func req_band_pause() -> void:
	if not multiplayer.is_server():
		return
	var p := _player(_sender())
	var by: String = p.player_name if p else "?"
	prog["bandpause"] = not band_pause()
	sync_prog.rpc(prog)
	if band_pause():
		stop_song.rpc()
		notify.rpc("%s hat die Band gestoppt. Wieder anmachen: bei Fritz oder an Bongos Trommel [E]." % by)
	else:
		notify.rpc("%s lässt die Band wieder spielen!" % by)
		_start_next_song()


func _song_done() -> void:
	song_by = ""
	if multiplayer.is_server() and funktionen.bandheld.wer.is_empty():  # spielt jemand mit, gibt es erst das Ergebnis zu sehen
		_start_next_song()
	if overlay_kind == "fritz":
		_fill_overlay()


func _fill_fritz() -> void:
	overlay_title.text = "FAULTIER FRITZ"
	var pause := band_pause()
	var titel := "Fritz zupft vor sich hin"
	var txt := "Wünsch dir unten ein Lied!"
	if pause:
		titel = "Die Band macht Pause"
		txt = "Deine Wünsche warten in der Liste."
	elif juke.playing:
		titel = "Jetzt läuft: %s" % juke.title
		txt = "Wünsch dir ein Lied, dann gibt es +10 % Geld." if juke.auto else "Wunsch von %s. [b]+10 %% Geld[/b] fürs ganze Team!" % guistil.roh(song_by)
	var kn := [["Band an" if pause else "Band aus", true, func(): req_band_pause.rpc_id(1)]]
	if not pause:
		kn.push_front(["Mitspielen!", true, funktionen.bandheld.oeffnen])
	if juke.playing and not pause:
		if not juke.auto:
			kn.append(["Nächstes Lied", true, func(): req_skip_song.rpc_id(1)])
	guistil.kachel(overlay_body, "faultier", Color(0.6, 0.85, 0.5), titel, txt, kn, "card_max" if juke.playing and not pause else "card", -1, true)
	if not queue_view.is_empty():
		var parts := []
		for i in queue_view.size():
			parts.append("%d. %s (%s)" % [i + 1, queue_view[i][0], queue_view[i][1]])
		guistil.hinweis(overlay_body, "Als Nächstes:  " + "   ".join(parts))
	lieder_liste("Wünschen", wish_song, ["Bühne"])
	if fritz_tab == 3:
		dorf.fill_buehne(overlay_body)  # Update 75: wer spielt, wer wo steht


## Alle Lieder zum Aussuchen: für Fritz (Wünschen) und für die eigene Gitarre (Spielen). cb bekommt Titel und Noten
func lieder_liste(knopf: String, cb: Callable, mehr := []) -> void:
	fritz_tab = mini(fritz_tab, 2 + mehr.size())
	guistil.reiter(overlay_body, ["Fritz' Lieder", "Deine Lieder", "Bibliothek"] + mehr, fritz_tab, func(i: int):
		fritz_tab = i
		_fill_overlay())
	match fritz_tab:
		0:
			var grid: GridContainer = guistil.raster(overlay_body)
			for sd in juke.SONGS:
				var d: Dictionary = sd
				_song_card(grid, d.t, d.wie, knopf, func(): cb.call(d.t, juke.text_notes(d.n, d.bpm)))
		1:
			guistil.kachel(overlay_body, "f_buch", guistil.GOLD, "Eigene Musik", "Zieh eine Datei ins Spielfenster.\n[b].mid[/b] spielt Fritz, [b].mp3[/b] und [b].ogg[/b] spielt das Radio.",
				[["Ordner öffnen", true, func(): OS.shell_open(ProjectSettings.globalize_path(juke.DIR))]], "card", -1, true)
			var own: Array = juke.own_songs()
			if own.is_empty():
				guistil.hinweis(overlay_body, "Noch keine eigenen Lieder. In der Bibliothek gibt es welche mit einem Klick.")
			var grid: GridContainer = guistil.raster(overlay_body)
			for o in own:
				var path: String = o[1]
				var t: String = o[0]
				_song_card(grid, t, "Deine Datei", knopf, func(): cb.call(t, juke.load_file(path)))
			var radio: Array = juke.radio_files() if knopf == "Wünschen" else []
			if not radio.is_empty():
				guistil.leiste(overlay_body, "Radio für alle")
				if juke.radio_file != "":
					guistil.kachel(overlay_body, "radio", guistil.GOLD, "Es läuft: " + juke.radio_file.get_basename(), "", [["Radio aus", true, func(): req_radio.rpc_id(1, "")]], "card_max", -1, true)
				var rg: GridContainer = guistil.raster(overlay_body)
				for f in radio:
					var fn: String = f
					_song_card(rg, fn.get_basename().replace("_", " "), "Alle hören mit", "Abspielen", func(): radio_send(fn))
		2:
			if juke.lib.is_empty():
				juke.fetch_library()
			guistil.hinweis(overlay_body, "Einmal laden, dann steht das Lied für immer bei \"Deine Lieder\".")
			var grid: GridContainer = guistil.raster(overlay_body)
			for e in juke.lib:
				var ent: Dictionary = e
				var sub: String = funktionen.waldlieder.bibliothek(str(ent.t), str(ent.get("k", "")))
				if juke.has_file(str(ent.get("f", ""))):
					var fp: String = juke.DIR + str(ent.f).get_file()
					_song_card(grid, str(ent.t), sub, knopf, func(): cb.call(str(ent.t), juke.load_file(fp)))
				else:
					_song_card(grid, str(ent.t), sub, "Laden", func():
						juke.download(ent)
						notify_local("Lade: " + str(ent.t)))


func _song_card(parent: Node, title: String, sub: String, btn: String, cb: Callable) -> void:
	guistil.kachel(parent, "radio" if btn == "Abspielen" else funktionen.bandheld.lied_bild(title), guistil.GOLD, title, guistil.roh(sub), [[btn, true, cb]])


## Update 41: Radio fuer alle. Wer ein Lied startet, schickt die Datei an den Host, der Host an alle,
## die sie noch nicht haben. Dann spielen alle ab derselben Stelle (spaet Dazugekommene mittendrin).
const RADIO_CHUNK := 32000
const RADIO_MAX_BYTES := 20000000
var radio_out: Array = []        # [peer, datei, teil, teile, bytes] wartet aufs Senden (ein paar pro Frame)
var radio_in := {}               # datei -> {"parts": {}, "total": n}
var radio_pending := {}          # auf Datei warten: {"f", "start", "by"}
var radio_by := ""               # Update 106: wer das laufende Lied gestartet hat


func _radio_ok_name(f: String) -> bool:
	var lf := f.to_lower()
	return f == f.get_file() and f.length() <= 120 and (lf.ends_with(".mp3") or lf.ends_with(".ogg"))


func radio_send(f: String) -> void:
	if multiplayer.is_server():
		req_radio(f)
	else:
		req_radio.rpc_id(1, f)


@rpc("any_peer", "call_local", "reliable")
func req_radio(f: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var p := _player(sender)
	f = f.get_file()
	if f == "":
		play_radio.rpc("", p.player_name if p else "?", 0.0, 0)
		return
	if not _radio_ok_name(f):
		return
	if not juke.has_file(f):
		if sender != 1:
			radio_upload.rpc_id(sender, f)  # Host hat das Lied nicht: erst hochladen
		return
	_radio_start(f, p.player_name if p else "?")


func _radio_start(f: String, by: String, peer := 0) -> void:
	var size := FileAccess.get_file_as_bytes(juke.DIR + f).size()
	var pos := radio_pos()
	if peer > 0:  # Update 106: spät Dazugekommener steigt an der laufenden Stelle ein
		play_radio.rpc_id(peer, f, by, pos, size)
	else:
		play_radio.rpc(f, by, 0.0, size)


## Update 106: Stelle im laufenden Lied in Sekunden (statt Uhrzeit: die Uhren der PCs gehen verschieden)
func radio_pos() -> float:
	return juke.radio.get_playback_position() + AudioServer.get_time_since_last_mix() if juke and juke.radio and juke.radio.playing else 0.0


## Host bittet einen Spieler, sein Lied hochzuladen
@rpc("authority", "call_remote", "reliable")
func radio_upload(f: String) -> void:
	if _radio_ok_name(f) and juke.has_file(f):
		notify_local("Schicke \"%s\" an die anderen ..." % f.get_basename())
		_radio_queue(1, f)


func _radio_queue(peer: int, f: String) -> void:
	var b := FileAccess.get_file_as_bytes(juke.DIR + f)
	if b.is_empty() or b.size() > RADIO_MAX_BYTES:
		notify_local("Das Lied ist zu groß (höchstens 20 MB).")
		return
	var total := ceili(float(b.size()) / RADIO_CHUNK)
	for i in total:
		radio_out.append([peer, f, i, total, b.slice(i * RADIO_CHUNK, mini(b.size(), (i + 1) * RADIO_CHUNK))])


func _radio_out_tick() -> void:
	for k in 3:
		if radio_out.is_empty():
			return
		var c: Array = radio_out.pop_front()
		if c[0] == 1 and multiplayer.is_server():
			continue
		radio_chunk.rpc_id(c[0], c[1], c[2], c[3], c[4])


## Teil einer Musikdatei (Kanal 3, damit das Spiel nicht ruckelt)
@rpc("any_peer", "call_remote", "reliable", 3)
func radio_chunk(f: String, i: int, total: int, data: PackedByteArray) -> void:
	var sender := _sender()
	if not _radio_ok_name(f) or total <= 0 or total > RADIO_MAX_BYTES / RADIO_CHUNK + 1 or i < 0 or i >= total:
		return
	if not multiplayer.is_server() and sender != 1:
		return
	var e: Dictionary = radio_in.get(f, {"parts": {}, "total": total})
	e.parts[i] = data
	radio_in[f] = e
	if e.parts.size() < total:
		return
	radio_in.erase(f)
	var all := PackedByteArray()
	for k in total:
		all.append_array(e.parts[k])
	var fa := FileAccess.open(juke.DIR + f, FileAccess.WRITE)
	if fa == null:
		return
	fa.store_buffer(all)
	fa.close()
	if multiplayer.is_server():  # Upload fertig: jetzt fuer alle starten
		var p := _player(sender)
		_radio_start(f, p.player_name if p else "?")
	elif radio_pending.get("f", "") == f:
		_radio_begin(f, float(radio_pending.start), str(radio_pending.by))
		radio_pending = {}


## Host schickt einem Spieler ein Lied, das er noch nicht hat
@rpc("any_peer", "call_remote", "reliable")
func req_radio_file(f: String) -> void:
	if multiplayer.is_server() and _radio_ok_name(f) and juke.has_file(f):
		_radio_queue(_sender(), f)


@rpc("authority", "call_local", "reliable")
func play_radio(f: String, by: String, pos: float, size: int) -> void:
	radio_pending = {}
	var start := Time.get_unix_time_from_system() - pos  # lokale Uhr: Lied-Anfang
	if f == "":
		juke.radio_stop()
		notify_local("Radio aus (%s)" % by)
	elif juke.has_file(f) and FileAccess.get_file_as_bytes(juke.DIR + f).size() == size:
		_radio_begin(f, start, by)
	elif not multiplayer.is_server():
		radio_pending = {"f": f, "start": start, "by": by}
		req_radio_file.rpc_id(1, f)
		notify_local("%s startet das Radio. Lied wird geladen ..." % by)
	if overlay_kind == "fritz":
		_fill_overlay()


func _radio_begin(f: String, start: float, by: String) -> void:
	radio_by = by
	if juke.playing and juke.auto:
		juke.stop()
	if juke.radio_play(f, Time.get_unix_time_from_system() - start):
		notify_local("Radio: %s  (von %s)" % [f.get_basename().replace("_", " "), by])
	if overlay_kind == "fritz":
		_fill_overlay()


# ---------------------------------------------------------------- v19: Schreinerei, Auftraege, Stammkunden
const MOEBEL := {  # Gegenstand: [Staemme aus dem Holzlager, ab Werkstatt-Stufe]
	"stuhl": [6, 1], "kohle": [5, 1], "tisch": [12, 1], "karte": [20, 2],
	"schrank": [25, 2], "pferd": [35, 3], "boot": [60, 4], "thron": [150, 5],
	"holzkiste": [8, 1], "leiter": [9, 1], "fass": [10, 1], "glaterne": [16, 2], "haengematte": [30, 3],
}
const SCHREIN_MAX := 5
const KUNDEN := [
	{"n": "Oma Erna", "like": ["stuhl", "tisch", "pferd", "haengematte"], "c": Color(0.9, 0.6, 0.7)},
	{"n": "Kapitän Krumm", "like": ["boot", "kohle", "leiter", "fass"], "c": Color(0.3, 0.5, 0.9)},
	{"n": "Baron von Ast", "like": ["thron", "schrank", "tisch"], "c": Color(0.8, 0.65, 0.2)},
	{"n": "Lehrerin Agathe", "like": ["stuhl", "tisch", "holzkiste"], "c": Color(0.5, 0.8, 0.4)},
	{"n": "Zirkus Zappo", "like": ["pferd", "boot", "kohle", "glaterne", "leiter"], "c": Color(0.95, 0.35, 0.25)},
	{"n": "Schmied Konrad", "like": ["kohle", "schrank", "stuhl", "holzkiste"], "c": Color(0.55, 0.55, 0.6)},
]
var schrein_tab := 0


func _build_schreinerei(camp: Node3D) -> void:
	var st := _station("schreinerei", camp)
	_dress(st, "Schreinerei", [], "res://models/werkviertel.glb")  # art/werkviertel.py
	var col := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(6.2, 3.6, 0.6)  # nur die Rueckwand: vorne kann man reinlaufen
	cs.shape = bs
	cs.position = Vector3(0, 1.8, 2.0)
	col.add_child(cs)
	st.add_child(col)


func schrein_lvl() -> int:
	return clampi(int(prog.get("schrein", 1)), 1, SCHREIN_MAX)


func schrein_price() -> float:
	return preis_heute(4000.0 * pow(9.0, schrein_lvl() - 1))


func kunde_lvl(k: int) -> int:
	return int(sqrt(float(prog.get("kunden", {}).get(str(k), 0))))


func order_reward(o: Dictionary) -> float:
	var m := (3.5 if o.get("big", false) else 2.2) * (1.0 + 0.1 * kunde_lvl(int(o.k)))
	return float(o.n) * item_value(o.i) * m


## Host: immer 3 normale Auftraege + 1 Grossauftrag offen halten
func _ensure_orders() -> void:
	if not multiplayer.is_server():
		return
	if typeof(prog.get("orders")) != TYPE_ARRAY:
		prog.orders = []
	var big := false
	for o in prog.orders:
		big = big or o.get("big", false)
	while prog.orders.size() < 4 or not big:
		var o := _new_order(not big)
		prog.orders.append(o)
		big = big or o.big


func _new_order(big: bool) -> Dictionary:
	var free := []  # moeglichst verschiedene Kunden am Brett
	for i in KUNDEN.size():
		if not prog.get("orders", []).any(func(o): return int(o.k) == i):
			free.append(i)
	var k: int = free[randi() % free.size()] if not free.is_empty() else randi() % KUNDEN.size()
	var opts := []
	for it in KUNDEN[k].like:
		if MOEBEL[it][1] <= schrein_lvl():
			opts.append(it)
	if opts.is_empty():
		opts = ["stuhl"]
	var it: String = opts[randi() % opts.size()]
	var n := randi_range(1, 3) + schrein_lvl() / 2
	if big:
		n *= 4
	return {"k": k, "i": it, "n": n, "got": 0, "big": big}


@rpc("any_peer", "call_local", "reliable")
func req_moebel(item: String) -> void:
	if not multiplayer.is_server() or not MOEBEL.has(item):
		return
	var sender := _sender()
	if MOEBEL[item][1] > schrein_lvl():
		return
	var cost: int = MOEBEL[item][0]
	if wood_store < cost:
		_tell(sender, "Zu wenig Holz im Holzlager (%d / %d). Stämme mit [E] ins Lager legen." % [wood_store, cost])
		return
	wood_store -= cost
	_give(sender, item, 1)
	_send_team(0, "")


@rpc("any_peer", "call_local", "reliable")
func req_deliver(oi: int) -> void:
	if not multiplayer.is_server():
		return
	_ensure_orders()
	if oi < 0 or oi >= prog.orders.size():
		return
	var sender := _sender()
	var o: Dictionary = prog.orders[oi]
	var have := int(inv.get(sender, {}).get(o.i, 0))
	var give := mini(have, int(o.n) - int(o.got))
	if give <= 0:
		_tell(sender, "Du hast kein %s dabei." % ITEMS[o.i].name)
		return
	inv[sender][o.i] = have - give
	_send_inv(sender)
	o.got = int(o.got) + give
	if int(o.got) >= int(o.n):
		var r := order_reward(o)
		money += r
		var ks := str(o.k)
		if typeof(prog.get("kunden")) != TYPE_DICTIONARY:
			prog.kunden = {}
		var before := kunde_lvl(int(o.k))
		prog.kunden[ks] = int(prog.kunden.get(ks, 0)) + 1
		var msg := "%s hat %s Auftrag erfüllt: +%s!" % [_pname(sender), KUNDEN[o.k].n, fmt(r)]
		if kunde_lvl(int(o.k)) > before:
			msg += "  %s ist jetzt Stammkunde Stufe %d (+10 %% Belohnung)." % [KUNDEN[o.k].n, kunde_lvl(int(o.k))]
		prog.orders.remove_at(oi)
		_ensure_orders()
		_send_team(0, msg)
		funktionen.erfahrung.geben(sender, "hilfe")
		play_fanfare.rpc()
	sync_prog.rpc(prog)


@rpc("any_peer", "call_local", "reliable")
func req_schrein_up() -> void:
	if not multiplayer.is_server() or schrein_lvl() >= SCHREIN_MAX:
		return
	var price := schrein_price()
	if money < price:
		_tell(_sender(), geld_fehlt(price))
		return
	money -= price
	rueckgabe.kurz_vorher("schrein", price)
	prog.schrein = schrein_lvl() + 1
	_ensure_orders()
	_send_team(0, "Schreinerei ist jetzt Stufe %d! Neue Möbel freigeschaltet." % schrein_lvl())
	sync_prog.rpc(prog)


## Schatzkarte: zeigt dem Spieler den naechsten vollen Tempel oder Spezialbaum
func _use_map(peer: int) -> void:
	var p := _player(peer)
	if p == null:
		return
	var pp: Vector3 = p.global_position
	var best := Vector3.INF
	var what := ""
	for i in TEMPLES.size():
		if temple_ready[i] and pp.distance_to(TEMPLES[i]) < pp.distance_to(best):
			best = TEMPLES[i]
			what = "Tempel-Schatz"
	for id in specials:
		var sp: Vector3 = specials[id].node.global_position
		if pp.distance_to(sp) < pp.distance_to(best):
			best = sp
			what = "besonderer Baum"
	for z in range(2, unlocked_zone + 1):  # v24: noch nicht entdeckte Lichtungen
		if not lichtung_found(z) and pp.distance_to(lichtung_pos(z)) < pp.distance_to(best):
			best = lichtung_pos(z)
			what = "geheime Lichtung"
	if what == "":
		_tell(peer, "Die Karte ist leer... gerade gibt es keinen Schatz. Probier es später!")
		_give(peer, "karte", 1)
		return
	ping_fx.rpc_id(peer, 0, best, "SCHATZ: " + what)
	_tell(peer, "Die Karte zeigt: %s. Folge dem bunten Vogel!" % what)


func _fill_schreinerei() -> void:
	overlay_title.text = "SCHREINEREI"
	guistil.reiter(overlay_body, ["Möbel bauen", "Aufträge"], schrein_tab, func(i: int):
		schrein_tab = i
		_fill_overlay())
	if schrein_tab == 0:
		guistil.leiste(overlay_body, "Holz im Lager: %d" % wood_store)
		var grid: GridContainer = guistil.raster(overlay_body)
		for it in MOEBEL:
			var item: String = it
			var n: int = MOEBEL[item][0]
			if MOEBEL[item][1] > schrein_lvl():
				guistil.kachel(grid, "item_" + item, guistil.GOLD, ITEMS[item].name, "Ab Schreinerei Stufe %d" % MOEBEL[item][1], [], "card_off")
				continue
			guistil.kachel(grid, "item_" + item, guistil.GOLD, ITEMS[item].name, (str(ITEMS[item].use) + "\n" if ITEMS[item].use != "" else "") + "Verkauf: [b]%s Geld[/b]" % fmt(item_value(item)),
				[["Bauen  %d Holz" % n, wood_store >= n, func(): req_moebel.rpc_id(1, item)]])
		if schrein_lvl() < SCHREIN_MAX:
			guistil.kachel(overlay_body, "st_schreinerei", guistil.GOLD, "Schreinerei auf Stufe %d" % (schrein_lvl() + 1), "Neue Möbel und größere Aufträge.", [["Ausbauen", true, func(): req_schrein_up.rpc_id(1), schrein_price()]], "card", schrein_lvl(), true)
		guistil.hinweis(overlay_body, "Fertige Möbel landen im Rucksack. Aufträge zahlen mehr als der Verkauf.")
		return
	var orders: Array = prog.get("orders", [])
	if orders.is_empty():
		guistil.kachel(overlay_body, "auftrag", guistil.GOLD, "Gleich kommen neue Aufträge ...", "", [])
		if multiplayer.is_server():
			_ensure_orders()
			sync_prog.rpc(prog)
		return
	for oi in orders.size():
		var o: Dictionary = orders[oi]
		var k: int = int(o.k)
		var have := int(my_inv.get(o.i, 0))
		var card: PanelContainer = guistil.kachel(overlay_body, "item_" + str(o.i), guistil.GOLD, "%d x %s" % [int(o.n), sache(o.i, int(o.n))],
			("[b]Großauftrag[/b] von " if o.get("big", false) else "Für ") + "%s. Du hast %d.\nLohn: [b]%s Geld[/b]" % [KUNDEN[k].n, have, fmt(order_reward(o))],
			[["Liefern", have > 0, func(): req_deliver.rpc_id(1, oi)]], "card_max" if o.get("big", false) else "card", -1, true)
		guistil.balken(guistil.spalte(card), float(o.got), float(o.n), "%d / %d" % [int(o.got), int(o.n)])
	guistil.hinweis(overlay_body, "Alle dürfen mitliefern. Treue Kunden zahlen jedes Mal 10 % mehr.")


# ---------------------------------------------------------------- v20: Lager & Basis
const HELFER_NAMEN := ["Gustav", "Hilde", "Knut", "Frieda", "Bodo", "Edda", "Ede", "Wilma", "Horst", "Trudi", "Kalle", "Rosi"]


func _model_piece(type: int, n: Node3D, collide: bool) -> void:
	var pc: Dictionary = PIECES[type]
	var file := "res://models/%s.glb" % pc.get("f", "basis")
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh(file, pc.m)
	n.add_child(mi)
	if type >= WERK_T:
		werkstatt.piece(type, n, mi, collide)
		return
	if type >= CAMP2_T:
		_camp2_piece(type, n, collide)
		return
	if collide and type != 20:  # ueber die Bruecke laeuft man drueber (Kollision unten)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var r: float = pc.r
		if type == AUSGUCK_T:  # Turm: Plattform oben zum Stehen + Beine unten
			var plat := BoxShape3D.new()
			plat.size = Vector3(3.4, 0.3, 3.4)
			cs.shape = plat
			cs.position = Vector3(0, 8.0, 0)
			var legs := CollisionShape3D.new()
			var lb := BoxShape3D.new()
			lb.size = Vector3(2.8, 7.6, 2.8)
			legs.shape = lb
			legs.position = Vector3(0, 3.8, 0)
			body.add_child(legs)
		else:
			var bs := BoxShape3D.new()
			bs.size = Vector3(r * 1.5, minf(r * 1.6, 5.0), r * 1.5)
			cs.shape = bs
			cs.position = Vector3(0, bs.size.y * 0.5, 0)
		body.add_child(cs)
		n.add_child(body)
	elif collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(6.0, 0.5, 2.0)
		cs.shape = bs
		cs.position = Vector3(0, 0.6, 0)
		body.add_child(cs)
		n.add_child(body)
	if type == 16 and collide:  # Laterne leuchtet nachts
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.75, 0.4)
		l.omni_range = 11.0
		l.position = Vector3(0, 1.85, -0.55)
		l.visible = is_night()
		l.add_to_group("night_lights")
		n.add_child(l)


func _has_piece(t: int) -> bool:
	for id in pieces:
		if int(pieces[id].type) == t:
			return true
	return false


@rpc("any_peer", "call_local", "reliable")
func req_harvest(id: int) -> void:
	if not multiplayer.is_server() or not pieces.has(id) or int(pieces[id].type) != BEET_T:
		return
	var sender := _sender()
	if not await netzwelt.war_bei(sender, pieces[id].pos, 4.0) or not pieces.has(id):
		return
	var now := Time.get_unix_time_from_system()
	var last: float = float(beet_t.get(id, 0.0))
	if now - last < BEET_TIME:
		_tell(sender, "Noch nicht reif. Noch %d Sekunden." % int(BEET_TIME - (now - last)))
		return
	beet_t[id] = now
	var fruit: String = ["kokos", "melone", "banane", "melone", "kokos"][randi() % 5]
	var n := 1 + randi() % 2
	_give(sender, fruit, n)
	_tell(sender, "Geerntet: %d x %s!" % [n, sache(fruit, n)])


func helfer_name(k: int) -> String:
	return HELFER_NAMEN[k % HELFER_NAMEN.size()]


## v20: Bau-Leiste unten (statt nur Text): zeigt die Bauteile um die Auswahl herum
var build_bar: HBoxContainer
var build_bar_key := ""


## Bild eines Bauteils. Teile ohne gerendertes Bild aus art/ hat bauteilbild.gd fotografiert (icons/pc_teil<Nummer>.png)
func _teil_bild(t: int) -> Texture2D:
	var ic: Texture2D = null
	if PIECES[t].has("m"):
		match PIECES[t].get("f", ""):
			"":
				ic = icon_tex("pc_" + str(PIECES[t].m).to_lower())
			"moebel":
				ic = icon_tex("item_" + {"Stuhl": "stuhl", "Schrank": "schrank", "Pferd": "pferd", "Thron": "thron"}.get(PIECES[t].m, ""))
			"werkstatt", "aexte":
				ic = icon_tex("wk_" + str(PIECES[t].m).to_lower())
	return ic if ic else icon_tex("pc_teil%d" % t)


func _build_bar_tick() -> void:
	if build_bar == null:
		build_bar = HBoxContainer.new()
		build_bar.add_theme_constant_override("separation", 6)
		build_bar.alignment = BoxContainer.ALIGNMENT_CENTER
		build_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		build_bar.offset_top = -260
		build_bar.offset_bottom = -110
		build_bar.offset_left = -560
		build_bar.offset_right = 560
		build_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui_root.add_child(build_bar)
	var show := build_mode and overlay_kind == ""
	build_bar.visible = show
	if not show:
		return
	var avail := _avail_pieces()
	var key := "%d/%d/%d/%s%d" % [build_sel, avail.size(), wood_store, build_ding, int(my_inv.get(build_ding, 0))]
	if key == build_bar_key:
		return
	build_bar_key = key
	for c in build_bar.get_children():
		c.queue_free()
	for off in range(-3, 4):
		var idx := build_sel + off
		if idx < 0 or idx >= avail.size():
			continue
		var t: int = avail[idx]
		var c := _card(build_bar, "card" if build_ding != "" or wood_store >= int(PIECES[t].cost) and money >= piece_geld(t) else "card_off")
		c.custom_minimum_size = Vector2(150 if off == 0 else 120, 0)
		c.size_flags_vertical = Control.SIZE_SHRINK_END
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		c.add_child(v)
		var ic := _teil_bild(t) if build_ding == "" else icon_tex("item_" + build_ding)
		if ic:
			var tr := TextureRect.new()
			tr.texture = ic
			tr.custom_minimum_size = Vector2(44, 44)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			v.add_child(tr)
		var l := _lbl(v, 17 if off == 0 else 14, Color(0.3, 0.18, 0.08))
		l.text = ("%s\n%s Geld" % [PIECES[t].name, fmt(piece_geld(t))]) if PIECES[t].has("geld") else ("%s\n%d Holz" % [PIECES[t].name, int(PIECES[t].cost)])
		if build_ding != "":
			l.text = tr(PIECES[t].name) + "\n" + tr("Noch %d") % int(my_inv.get(build_ding, 0))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 0)
		if off == 0 and PIECES[t].has("info"):
			var il := _lbl(v, 13, Color(0.45, 0.25, 0.1))
			il.text = PIECES[t].info
			il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			il.add_theme_constant_override("outline_size", 0)


# ---------------------------------------------------------------- v22: Die geheime Huette
# Versteckt im Teak-Tal (Zone 6). Tabak + Gras unter lila Lampen anbauen, am Drehtisch selbst drehen (roll.gd),
# rauchen gibt lange Boosts und lustige Bildschirm-Effekte (shaders/rausch.gdshader).
const GEHEIM_POS := Vector3(-192, 0, 430)
const GEHEIM_ROT := -0.876  # Tuer zeigt Richtung Camp
const GEHEIM_ZONE := 6
const POT_MAX := 6
const POT_SPOTS := [Vector3(-1.4, 1.01, 1.25), Vector3(0.4, 1.01, 1.25), Vector3(2.2, 1.01, 1.25), Vector3(-1.4, 1.01, 1.95), Vector3(0.4, 1.01, 1.95), Vector3(2.2, 1.01, 1.95)]
const PLANT := {"tabak": {"name": "Tabak", "grow": 240.0, "yield": 3, "seed": 0.35}, "gras": {"name": "Gras", "grow": 420.0, "yield": 2, "seed": 0.5}}
const RAUCH := {
	"zigarette": {"buff": "zig", "dur": 300.0, "need": {"tabak": 1}},
	"joint": {"buff": "joint", "dur": 360.0, "need": {"gras": 1, "tabak": 1}},
	"zigarre": {"buff": "zigarre", "dur": 420.0, "need": {"tabak": 3}},
}
const RAUCH_SPRUECHE := {
	"zig": ["*hust*", "*pfff*", "Cool bleiben.", "Noch ein Baum. Dann Pause."],
	"joint": ["hihi", "hehe...", "Krass... Bäume haben ja auch Gefühle", "Was wenn die Affen uns beobachten?", "FRESSFLASH! Essen wirkt doppelt so lange", "hahaha", "Die Säge... singt?", "Ich bin ein Baum.", "Alles ist so... lila"],
	"zigarre": ["*paff*", "Sehr wohl.", "Geld riecht nicht.", "Ein Holzbaron gönnt sich.", "Ha. Ha. Ha."],
}
var geheim_tab := 0
var geheim_root: Node3D
var pot_meshes: Array = []   # [Topf, Pflanze] je Platz
var geheim_acc := 0.0
var roll_ui: Control
var rausch_rect: ColorRect
var rausch_said := 0.0


func pots() -> Array:
	var p = prog.get("pots")
	return p if typeof(p) == TYPE_ARRAY else [{"s": "", "t": 0.0, "w": false}, {"s": "", "t": 0.0, "w": false}]


func pot_price() -> float:
	return item_value("joint") * 3.0 * pow(2.5, pots().size() - 2)


func seed_price(k: String) -> float:
	return item_value(k) * PLANT[k].yield * PLANT[k].seed


func pot_prog(p: Dictionary) -> float:
	if p.get("s", "") == "":
		return 0.0
	var grow: float = PLANT[p.s].grow * (0.6 if p.get("w", false) else 1.0)
	return clampf((zeit() - float(p.t)) / grow, 0.0, 1.0)


func _build_geheim() -> void:
	geheim_root = Node3D.new()
	geheim_root.position = GEHEIM_POS
	geheim_root.rotation.y = GEHEIM_ROT
	add_child(geheim_root)
	var f := "res://models/geheim.glb"  # art/geheim.py
	var hut := MeshInstance3D.new()
	hut.mesh = glb_mesh(f, "Huette")
	geheim_root.add_child(hut)
	var body := StaticBody3D.new()
	geheim_root.add_child(body)
	for b in [[Vector3(7.2, 3.2, 0.3), Vector3(0, 1.6, 2.65)], [Vector3(0.3, 3.2, 5.6), Vector3(-3.5, 1.6, 0)], [Vector3(0.3, 3.2, 5.6), Vector3(3.5, 1.6, 0)],
			[Vector3(1.1, 3.2, 0.3), Vector3(-2.95, 1.6, -2.65)], [Vector3(4.5, 3.2, 0.3), Vector3(1.25, 1.6, -2.65)], [Vector3(5.6, 1.0, 1.4), Vector3(0.4, 0.5, 1.6)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b[0]
		cs.shape = bs
		cs.position = b[1]
		body.add_child(cs)
	for i in POT_MAX:
		var pot := MeshInstance3D.new()
		pot.mesh = glb_mesh(f, "Topf")
		pot.position = POT_SPOTS[i]
		pot.scale = Vector3.ONE * 0.55
		geheim_root.add_child(pot)
		var pl := MeshInstance3D.new()
		pl.scale = Vector3.ONE * 0.6 / 0.55
		pot.add_child(pl)
		pot_meshes.append([pot, pl])
	var lamp := OmniLight3D.new()  # lila Pflanzenlicht
	lamp.light_color = Color(1.0, 0.86, 0.6) if PLATTFORM.harmlos() else Color(0.8, 0.35, 1.0)
	lamp.light_energy = 2.2
	lamp.omni_range = 5.5
	lamp.position = Vector3(0.4, 1.75, 1.2)
	geheim_root.add_child(lamp)
	var glow := OmniLight3D.new()  # Schein aus den Ritzen, nachts von weitem zu sehen
	glow.light_color = Color(1.0, 0.8, 0.5) if PLATTFORM.harmlos() else Color(0.75, 0.3, 1.0)
	glow.light_energy = 1.4
	glow.omni_range = 7.0
	glow.position = Vector3(1.6, 1.9, -3.4)
	geheim_root.add_child(glow)
	var lbl := _label("???\n[E]", Vector3(-1.7, 3.9, -2.8), geheim_root, 64)
	lbl.modulate = Color(0.9, 0.6, 1.0)
	lbl.visibility_range_end = 16.0
	_geheim_deko()
	_geheim_visual()


func _geheim_visual() -> void:
	if pot_meshes.is_empty():
		return
	var ps := pots()
	for i in POT_MAX:
		var pot: MeshInstance3D = pot_meshes[i][0]
		var pl: MeshInstance3D = pot_meshes[i][1]
		pot.visible = i < ps.size()
		if not pot.visible or ps[i].get("s", "") == "":
			pl.mesh = null
			continue
		var k := pot_prog(ps[i])
		var stage := 1 if k < 0.4 else (2 if k < 1.0 else 3)
		pl.mesh = glb_mesh("res://models/geheim.glb", ("Tabak%d" if ps[i].s == "tabak" else "Gras%d") % stage)


func _geheim_tick(delta: float) -> void:
	geheim_acc += delta
	if geheim_acc > 2.0:
		geheim_acc = 0.0
		_geheim_visual()
		if overlay_kind == "geheim" and geheim_tab == 0 and roll_ui == null and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_fill_overlay()  # Countdown weiterzaehlen (nicht mitten im Klick)
		if in_game and multiplayer.is_server() and unlocked_zone >= GEHEIM_ZONE and not prog.get("geheim_hint", false):
			prog.geheim_hint = true
			_geheim_hint()
			sync_prog.rpc(prog)
	_geheim_deko_tick()
	_rausch_tick(delta)


## Host: Psst-Hinweis, sobald GEHEIM_ZONE offen ist
func _geheim_hint() -> void:
	_send_team(0, "Psst... im Teak-Tal steht eine verdächtige Hütte mit lila Licht. Niemand weiß, was da drin wächst.")
	pass  # Update 87: kein Ping mit Spielernamen mehr fuer den Huetten-Hinweis (wirkte wie ein Fremder)


@rpc("any_peer", "call_local", "reliable")
func req_pot(i: int, action: String, what: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	if unlocked_zone < GEHEIM_ZONE:
		return
	var ps := pots()
	if action == "buy":
		if ps.size() >= POT_MAX or money < pot_price():
			return
		money -= pot_price()
		ps.append({"s": "", "t": 0.0, "w": false})
		prog.pots = ps
		_send_team(0, "%s hat einen neuen Topf in die geheime Hütte gestellt (%d / %d)." % [_pname(sender), ps.size(), POT_MAX])
		sync_prog.rpc(prog)
		return
	if i < 0 or i >= ps.size():
		return
	var p: Dictionary = ps[i]
	match action:
		"plant":
			if p.s != "" or not PLANT.has(what):
				return
			if money < seed_price(what):
				_tell(sender, geld_fehlt(seed_price(what)))
				return
			money -= seed_price(what)
			ps[i] = {"s": what, "t": Time.get_unix_time_from_system(), "w": false}
		"water":
			if p.s == "" or p.w or pot_prog(p) >= 1.0:
				return
			p.w = true
		"harvest":
			if p.s == "" or pot_prog(p) < 1.0:
				return
			var n: int = PLANT[p.s].yield
			_give(sender, p.s, n)
			_tell(sender, "Ernte: %d x %s. Ab an den Drehtisch!" % [n, sache(p.s, n)])
			ps[i] = {"s": "", "t": 0.0, "w": false}
	prog.pots = ps
	sync_prog.rpc(prog)


## Host: fertig gedrehte Ware. Qualitaet aus dem Minispiel gibt Extra-Stueck (wie die Sterne im Spiel).
@rpc("any_peer", "call_local", "reliable")
func req_roll(recipe: String, q: float) -> void:
	if not multiplayer.is_server() or not is_finite(q) or not RAUCH.has(recipe):
		return
	var sender := _sender()
	var need: Dictionary = RAUCH[recipe].need
	for k in need:
		if hat(sender, k) < int(need[k]):
			_tell(sender, "Dir fehlen Zutaten.")
			return
	for k in need:
		nimm(sender, k, int(need[k]))
	var stars := 1 + int(q >= 0.7) + int(q >= 0.88)
	_give(sender, recipe, stars)
	_tell(sender, "%d x %s gedreht!" % [stars, sache(recipe, stars)])


func _geheim_roll(recipe: String) -> void:
	if roll_ui:
		return
	roll_ui = load("res://kneten.gd" if PLATTFORM.harmlos() else "res://roll.gd").new()
	roll_ui.sanft = cfg.sanft
	ui_root.add_child(roll_ui)
	roll_ui.start(recipe, font_bold, func(n): play_sfx(n, null, -6.0, randf_range(0.9, 1.2)))
	roll_ui.add_3d(self)  # v34: Ego-Ansicht mit echten Haenden
	roll_ui.done.connect(func(r, q):
		req_roll.rpc_id(1, r, q)
		_close_roll())
	roll_ui.cancelled.connect(_close_roll)


func _close_roll() -> void:
	if roll_ui:
		roll_ui.queue_free()
		roll_ui = null
	_fill_overlay()


func _fill_geheim() -> void:
	overlay_title.text = "GEHEIME HÜTTE"
	guistil.reiter(overlay_body, ["Pflanzen", "Drehtisch", "Hexenkessel"], geheim_tab, func(i: int):
		geheim_tab = i
		_fill_overlay())
	if geheim_tab == 0:
		_fill_pots()
	elif geheim_tab == 1:
		_fill_drehtisch()
	else:
		_fill_kessel()


func _fill_pots() -> void:
	var grid: GridContainer = guistil.raster(overlay_body)
	var ps := pots()
	for i in ps.size():
		var pi: int = i
		var p: Dictionary = ps[i]
		if p.s == "":
			var kn := []
			for k in PLANT:
				var kk: String = k
				kn.append([PLANT[k].name, true, func(): req_pot.rpc_id(1, pi, "plant", kk), seed_price(k)])
			guistil.kachel(grid, "st_geheim", Color(0.75, 0.6, 0.9), "Topf %d ist leer" % (i + 1), "Was willst du pflanzen?", kn)
			continue
		var k := pot_prog(p)
		var left := int(ceil((1.0 - k) * PLANT[p.s].grow * (0.6 if p.w else 1.0)))
		var reif := k >= 1.0
		var c: PanelContainer = guistil.kachel(grid, "item_%spflanze" % p.s, Color(0.75, 0.6, 0.9), PLANT[p.s].name, "[b]Reif![/b]" if reif else "Noch %d:%02d Minuten%s" % [left / 60, left % 60, ", gegossen" if p.w else ""], [], "card_max" if reif else "card")
		guistil.balken(guistil.spalte(c), k, 1.0)
		if reif:
			guistil.knopf(guistil.spalte(c), "Ernten  (%d x)" % PLANT[p.s].yield, true, func(): req_pot.rpc_id(1, pi, "harvest", ""))
		elif not p.w:
			guistil.knopf(guistil.spalte(c), "Gießen: 40 % schneller", true, func(): req_pot.rpc_id(1, pi, "water", ""))
	if ps.size() < POT_MAX:
		guistil.kachel(overlay_body, "st_geheim", Color(0.75, 0.6, 0.9), "Noch ein Topf  (%d / %d)" % [ps.size(), POT_MAX], "Mehr Töpfe, mehr Ernte.", [["Kaufen", true, func(): req_pot.rpc_id(1, -1, "buy", ""), pot_price()]], "card", -1, true)


func _fill_drehtisch() -> void:
	var info := {"zigarette": "+30 % Schaden, 5 Minuten", "joint": "Schwachstellen riesig, Essen wirkt doppelt, 6 Minuten", "zigarre": "Holz bringt +50 % Geld, 7 Minuten"}
	for it in RAUCH:
		var item: String = it
		var have := int(my_inv.get(item, 0))
		var can: bool = guistil.reicht(RAUCH[item].need)
		guistil.kachel(overlay_body, "item_" + item, Color(0.75, 0.6, 0.9), ITEMS[item].name, "%s\n%s" % [info[item], guistil.kosten(RAUCH[item].need)],
			[["Drehen", can, func(): _geheim_roll(item)], ["Rauchen  (%d)" % have, have > 0, func():
				req_item.rpc_id(1, item, "use")
				open_overlay("")]], "card" if can or have > 0 else "card_off", -1, true)
	guistil.hinweis(overlay_body, "Gut gedreht gibt mehr: 2 Sterne +1 Stück, 3 Sterne +2.")


# ---------------------------------------------------------------- v34 Hexenkessel: Traenke mit langer Wirkung + Riesen-Rakete

const MIX := {
	"trank_kraft": {"need": {"melone": 2, "gras": 1}, "buff": "power", "dur": 480.0},
	"trank_flink": {"need": {"kokos": 2, "tabak": 1}, "buff": "speed", "dur": 480.0},
	"trank_glueck": {"need": {"grillfisch": 1, "pilz": 2}, "buff": "sell", "dur": 600.0},
	"feuerwerk": {"need": {"kohle": 2, "tabak": 1}},
}


@rpc("any_peer", "call_local", "reliable")
func req_mix(item: String) -> void:
	if not multiplayer.is_server() or not MIX.has(item):
		return
	var sender := _sender()
	var need: Dictionary = MIX[item].need
	for k in need:
		if hat(sender, k) < int(need[k]):
			return
	for k in need:
		nimm(sender, k, int(need[k]))
	_give(sender, item, 1)
	_tell(sender, "Blubb blubb... %s fertig!" % ITEMS[item].name)


func _fill_kessel() -> void:
	for it in MIX:
		var item: String = it
		var can: bool = guistil.reicht(MIX[item].need)
		var have := int(my_inv.get(item, 0))
		guistil.kachel(overlay_body, "item_" + item, Color(0.75, 0.6, 0.9), ITEMS[item].name, "%s\n%s" % [ITEMS[item].use, guistil.kosten(MIX[item].need)],
			[["Mischen", can, func():
				req_mix.rpc_id(1, item)
				play_sfx("pluck", null, -4.0, 0.5)], [("Zünden  (%d)" if item == "feuerwerk" else "Trinken  (%d)") % have, have > 0, func():
				req_item.rpc_id(1, item, "use")
				open_overlay("")]], "card" if can or have > 0 else "card_off", -1, true)


@rpc("authority", "call_local", "reliable")
func potion_fx(peer: int, item: String) -> void:
	var p := _player(peer)
	if p == null:
		return
	play_sfx("pluck", p.global_position, 0.0, 0.6)
	play_sfx("buy", p.global_position, -4.0, 1.3)
	chips(p.global_position + Vector3(0, 1.6, 0), ITEMS[item].color, 24)
	float_text(p.global_position + Vector3(0, 2.6, 0), "*gluck gluck*", ITEMS[item].color, 56)


## Riesen-Rakete: steigt mit Funkenschweif auf und zerplatzt in drei Stufen. Selten (3 %) knallt sie schon in der Hand.
@rpc("authority", "call_local", "reliable")
func firework_fx(peer: int, dud: bool) -> void:
	var p := _player(peer)
	if p == null:
		return
	var start: Vector3 = p.global_position + Vector3(0, 1.2, 0)
	if dud:
		_firework_dud(p, start)
		return
	_firework_launch(start)


func _firework_launch(start: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var rk := MeshInstance3D.new()
	rk.mesh = glb_mesh("res://models/feuerwerk.glb", "Rakete")
	rk.scale = Vector3.ONE * 2.5
	add_child(rk)
	rk.global_position = start
	var tail := _spark_emitter(Color(1, 0.75, 0.3), 90, 0.8, 0.22, FW_LEUCHT)
	tail.local_coords = false
	tail.gravity = Vector3(0, -4, 0)
	tail.direction = Vector3(0, -1, 0)
	tail.spread = 25.0
	rk.add_child(tail)
	tail.emitting = true
	play_sfx("rakete", start, -2.0, 1.0)
	var top := start + Vector3(randf_range(-6, 6), 34.0, randf_range(-6, 6))
	var tw := create_tween()
	tw.tween_property(rk, "global_position", top, 2.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		tail.emitting = false
		rk.visible = false
		_firework_burst(top, 1.0, 0))
	tw.tween_interval(3.0)
	tw.tween_callback(rk.queue_free)


const FW_COLORS := [Color(1, 0.25, 0.3), Color(0.3, 0.9, 1.0), Color(1, 0.85, 0.2), Color(0.7, 0.35, 1.0), Color(0.35, 1.0, 0.45), Color(1, 0.5, 0.9)]
const FW_LEUCHT := 0.8  # Update 200: mit 5 waren die Kugeln riesig und nur noch weiß


func _spark_emitter(c: Color, amount: int, life: float, sz: float, leucht := 5.0) -> CPUParticles3D:
	var e := CPUParticles3D.new()
	e.amount = amount
	e.lifetime = life
	var sm := SphereMesh.new()
	sm.radius = sz
	sm.height = sz * 2.0
	sm.radial_segments = 6
	sm.rings = 3
	e.mesh = sm
	var m := StandardMaterial3D.new()  # leuchtet ueber die Glow-Schwelle -> echtes Funkeln
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = leucht
	m.set("disable_fog", true)
	e.material_override = m
	e.scale_amount_curve = Curve.new()
	e.scale_amount_curve.add_point(Vector2(0, 1))
	e.scale_amount_curve.add_point(Vector2(1, 0))
	return e


## Eine Explosionsstufe; Stufe 0 und 1 werfen weitere kleinere Kugeln, die nachknallen.
func _firework_burst(pos: Vector3, size: float, stage: int) -> void:
	var c: Color = FW_COLORS[randi() % FW_COLORS.size()]
	var e := _spark_emitter(c, int(320 * size), 2.6 * size, 0.7 * size, FW_LEUCHT)
	e.one_shot = true
	e.explosiveness = 0.92
	e.direction = Vector3.UP
	e.spread = 180.0
	e.initial_velocity_min = 30.0 * size
	e.initial_velocity_max = 38.0 * size
	e.damping_min = 9.0
	e.damping_max = 12.0
	e.gravity = Vector3(0, -3.5, 0)
	add_child(e)
	e.global_position = pos
	e.emitting = true
	get_tree().create_timer(e.lifetime + 0.5).timeout.connect(e.queue_free)
	var ring := _spark_emitter(c.lightened(0.2), int(140 * size), 1.6 * size, 0.45 * size, FW_LEUCHT)  # heller Glitzerring
	ring.one_shot = true
	ring.explosiveness = 0.92
	ring.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	ring.emission_ring_axis = Vector3(randf_range(-0.4, 0.4), 1, randf_range(-0.4, 0.4)).normalized()
	ring.emission_ring_radius = 0.5
	ring.emission_ring_height = 0.1
	ring.emission_ring_inner_radius = 0.4
	ring.direction = Vector3.UP
	ring.spread = 180.0
	ring.initial_velocity_min = 44.0 * size
	ring.initial_velocity_max = 46.0 * size
	ring.damping_min = 18.0
	ring.damping_max = 20.0
	ring.gravity = Vector3(0, -2, 0)
	add_child(ring)
	ring.global_position = pos
	ring.emitting = true
	get_tree().create_timer(ring.lifetime + 0.5).timeout.connect(ring.queue_free)
	var li := OmniLight3D.new()
	li.light_color = c
	li.light_energy = (2.0 if cfg.sanft else 12.0) * size
	li.omni_range = 90.0 * size
	add_child(li)
	li.global_position = pos
	var tw := create_tween()
	tw.tween_property(li, "light_energy", 0.0, 1.2)
	tw.tween_callback(li.queue_free)
	play_sfx("feuerwerk", pos, 8.0 * size - 6.0, 0.9)
	if stage == 0:
		event_flash = maxf(event_flash, 0.35)
		_shake_near(pos, 0.25, 120.0)
	if stage < 2:
		for i in (6 if stage == 0 else 3):
			var to := pos + Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)).normalized() * (18.0 * size)
			get_tree().create_timer(0.9 + randf() * 0.7 + 0.3 * stage).timeout.connect(func(): _firework_burst(to, size * 0.55, stage + 1))
	else:  # Knister-Knister zum Schluss
		for i in 3:
			get_tree().create_timer(0.3 + i * 0.15).timeout.connect(func(): play_sfx("knack", pos, 0.0, randf_range(1.5, 2.5)))


func _firework_dud(p: Node3D, pos: Vector3) -> void:
	if p == local_player:
		p.velocity += -p.global_basis.z * -9.0 + Vector3(0, 7, 0)
		p.shake(0.9)
		notify_local("*KAWUMM*  ...  *hust hust*  Die Rakete ist in der Hand explodiert!")
	if DisplayServer.get_name() == "headless":
		return
	_firework_burst(pos + Vector3(0, 0.6, 0), 0.28, 2)
	chips(pos, Color(0.1, 0.1, 0.1), 40)
	float_text(pos + Vector3(0, 2.2, 0), "*hust*", Color(0.6, 0.6, 0.6), 80)
	var soot := StandardMaterial3D.new()  # kurz rußgeschwaerzt
	soot.albedo_color = Color(0.12, 0.11, 0.1)
	soot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if p.get("model") is Node3D:
		var meshes: Array = p.model.find_children("*", "MeshInstance3D", true, false)
		for mi in meshes:
			(mi as MeshInstance3D).material_overlay = soot
		get_tree().create_timer(6.0).timeout.connect(func():
			for mi in meshes:
				if is_instance_valid(mi):
					(mi as MeshInstance3D).material_overlay = null)


# ---------------------------------------------------------------- Rauchen: Glimmstengel, Qualm, Bildschirm

@rpc("authority", "call_local", "reliable")
func smoke_fx(peer: int, item: String) -> void:
	rauchen.anzuenden(peer, item)


## Lokal: Bildschirm-Effekte und Sprueche, solange ein Rauch-Boost laeuft
func _rausch_tick(delta: float) -> void:
	var lv := {}
	for b in ["zig", "joint", "zigarre"]:
		var left := (float(my_buffs.get(b, 0)) - Time.get_ticks_msec()) / 1000.0
		var full: float = {"zig": 300.0, "joint": 360.0, "zigarre": 420.0}[b]
		lv[b] = clampf(minf(left / 8.0, (full - left) / 3.0), 0.0, 1.0) if left > 0.0 else 0.0  # sanft rein und raus
	var any: bool = lv.zig + lv.joint + lv.zigarre > 0.0
	if not any:
		if rausch_rect:
			rausch_rect.visible = false
		return
	if rausch_rect == null and not PLATTFORM.harmlos():  # Kaugummi macht nichts mit dem Bild
		rausch_rect = ColorRect.new()
		randlos(rausch_rect)
		rausch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/rausch.gdshader")
		rausch_rect.material = sm
		ui_root.add_child(rausch_rect)
		ui_root.move_child(rausch_rect, 0)  # unter der ganzen UI, ueber der 3D-Welt
	if rausch_rect:
		rausch_rect.visible = in_game
		var m: ShaderMaterial = rausch_rect.material
		m.set_shader_parameter("wobble", lv.joint * (0.2 if cfg.sanft else 1.0))
		m.set_shader_parameter("hue", lv.joint * (0.2 if cfg.sanft else 1.0))
		m.set_shader_parameter("sepia", lv.zigarre)
		m.set_shader_parameter("monocle", lv.zigarre)
		m.set_shader_parameter("haze", lv.zig)
	rausch_said -= delta
	if rausch_said <= 0.0 and local_player and is_instance_valid(local_player):
		rausch_said = randf_range(7.0, 13.0)
		var b: String = "joint" if lv.joint > 0.0 else ("zigarre" if lv.zigarre > 0.0 else "zig")
		var lines: Array = RAUCH_SPRUECHE[b]
		var cam := get_viewport().get_camera_3d()
		var fwd := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized() * 2.5 if cam else Vector3.ZERO
		var col := Color(0.85, 0.6, 1.0) if b == "joint" else (Color(1, 0.85, 0.45) if b == "zigarre" else Color(0.9, 0.9, 0.9))
		float_text(local_player.global_position + Vector3(0, 2.2, 0) + fwd, lines[randi() % lines.size()], col, 72)


# ---------------------------------------------------------------- v23: Transport (Reittier Kapi, Gleiter, Enterhaken)
const KAPI_MAX := 3
const KAPI_PREIS := [1.0, 12.0, 22.0, 22.0]   # vv-mitte: Stufe 3 kostete das 144-fache (882 K), beim Messen lagen in Zone 7 bis 12 nie mehr als 180 K da. Jetzt ist sie um Zone 10 dran
const KAPI_SPEED := [1.0, 1.55, 1.85, 2.2]
const KAPI_BAG := [0, 3, 6, 10]
const TRANSPORT_ZONE := {"kapi": 2, "gleiter": 4, "haken": 6}
const TRANSPORT_NAME := {"kapi": "Reittier Kapi", "gleiter": "Blätter-Gleiter", "haken": "Enterhaken"}


func kapi_lvl() -> int:
	return clampi(int(prog.get("kapi", 0)), 0, KAPI_MAX)


func has_gear(k: String) -> bool:
	return int(prog.get(k, 0)) > 0


func transport_price(k: String) -> float:
	if k == "kapi":
		return zone_preis_fest(2) * 2.0 * KAPI_PREIS[kapi_lvl()]
	return zone_preis_fest(TRANSPORT_ZONE[k]) * 1.5


func _transport_can(k: String) -> bool:
	if unlocked_zone < int(TRANSPORT_ZONE[k]):
		return false
	return kapi_lvl() < KAPI_MAX if k == "kapi" else not has_gear(k)


func _fill_transport() -> void:
	var desc := {
		"kapi": "Dein Riesen-Wasserschwein. [H]: aufsteigen. %d %% schneller, +%d Holz" % [int((KAPI_SPEED[mini(kapi_lvl() + 1, KAPI_MAX)] - 1.0) * 100.0), KAPI_BAG[mini(kapi_lvl() + 1, KAPI_MAX)]],
		"gleiter": "Im Fallen [Leertaste] halten und segeln.",
		"haken": "[G]: an Bäume und Felsen ziehen, bis 40 m weit.",
	}
	for k in ["kapi", "gleiter", "haken"]:
		if unlocked_zone < int(TRANSPORT_ZONE[k]):
			guistil.kachel(overlay_body, _shop_icon(k), guistil.GOLD, TRANSPORT_NAME[k], "Ab Zone %d" % TRANSPORT_ZONE[k], [], "card_off")
		elif _transport_can(k):
			_shop_row(TRANSPORT_NAME[k] + (" Stufe %d" % (kapi_lvl() + 1) if k == "kapi" else ""), desc[k], transport_price(k), k)
		else:
			guistil.kachel(overlay_body, _shop_icon(k), guistil.GOLD, TRANSPORT_NAME[k], "Gehört dir. Taste: [b]%s[/b]" % {"kapi": "[H]", "gleiter": "Leertaste im Fallen", "haken": "[G]"}[k], [], "card_max")


# ---------------------------------------------------------------- v24: Welt (geheime Lichtungen, Regen, Pilze)
var _licht_cache := {}
var licht_nodes := {}


## Eine versteckte Lichtung pro Zone (ab Zone 2), weit weg von Tempeln, Huette, Fabrik und Laster
func lichtung_pos(z: int) -> Vector3:
	if _licht_cache.has(z):
		return _licht_cache[z]
	var a := z * 0.37 + PI / 4.0
	var p := _polar(z, a, 0.62)
	for tries in 24:
		var ok := p.distance_to(GEHEIM_POS) > 25.0 and p.distance_to(FAB_POS) > FAB_HALF + 20.0 and p.distance_to(HAIN_POS) > 30.0
		for t in TEMPLES:
			ok = ok and p.distance_to(t) > 25.0
		if ok:
			break
		a += 0.3
		p = _polar(z, a, 0.62)
	_licht_cache[z] = p
	return p


func lichtung_found(z: int) -> bool:
	return int(z) in prog.get("licht", [])


func _build_lichtungen() -> void:
	for z in range(2, MAX_ZONE + 1):
		var n := Node3D.new()
		n.position = lichtung_pos(z)
		n.rotation.y = z * 1.3
		add_child(n)
		var mi := MeshInstance3D.new()
		mi.mesh = glb_mesh(WELT149, "Steinkreis")
		mi.visibility_range_end = 90.0
		n.add_child(mi)
		var l := OmniLight3D.new()
		l.light_color = Color(0.4, 1.0, 0.85)
		l.light_energy = 1.5
		l.omni_range = 6.0
		l.position.y = 1.6
		l.distance_fade_enabled = true
		l.distance_fade_begin = 50.0
		l.distance_fade_length = 10.0
		n.add_child(l)
		licht_nodes[z] = l


@rpc("any_peer", "call_local", "reliable")
func req_lichtung(z: int) -> void:
	if not multiplayer.is_server() or z < 2 or z > unlocked_zone or lichtung_found(z):
		return
	var p := _player(_sender())
	if p == null or _flat(p.global_position).distance_to(_flat(lichtung_pos(z))) > 8.0:
		return
	var l: Array = prog.get("licht", [])
	l.append(z)
	prog.licht = l
	sync_prog.rpc(prog)
	lichtung_fx.rpc(z)
	_send_team(0, "%s hat eine geheime Lichtung entdeckt! (%d / %d)  Fürs Team: +2 %% Geld für immer." % [_pname(_sender()), l.size(), MAX_ZONE - 1])


@rpc("authority", "call_local", "reliable")
func lichtung_fx(z: int) -> void:
	var pos := lichtung_pos(z) + Vector3(0, 1.4, 0)
	show_banner("GEHEIME LICHTUNG", "%d von %d gefunden. +2 %% Geld für immer!" % [prog.get("licht", []).size(), MAX_ZONE - 1])
	play_fanfare()
	float_text(pos + Vector3(0, 1.5, 0), "+2 % Geld", Color(0.5, 1.0, 0.85), 110)
	chips(pos, Color(0.4, 1.0, 0.85), 30)


func _near_lichtung(p: Vector3, r: float) -> bool:
	var z := clampi(zone_at(p), 2, MAX_ZONE)
	return p.distance_to(lichtung_pos(z)) < r


# ---------------------------------------------------------------- v25: Fähigkeiten (Update 149: alles Weitere in faehig.gd)
const ABILITIES := preload("res://faehig.gd").LISTE


func _ability_input(event: InputEvent) -> bool:
	if event.is_action_pressed("werfen"):  # Update 36
		if overlay_kind == "" and steuert():
			_throw_input()
		return true
	for k in ABILITIES:
		if event.is_action_pressed(k) and not kreativ.flug:
			faehig.druecken(k)
			return true
	return false


func _trees_near(pos: Vector3, r: float) -> Array:
	var out := []
	var c := Vector2i(floori(pos.x / CHUNK), floori(pos.z / CHUNK))
	var n := ceili(r / CHUNK)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for i in chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if t_state[i] != 0 or _tz_locked(i):
					continue
				if _flat(pos).distance_to(tree_pos(i)) < r + tree_r(i):
					out.append(i)
	return out


# ---------------------------------------------------------------- v26: Story & Ereignisse (Tagebuch, Holzkisten, Meteorit)
const TAGEBUCH := [
	"Tag 1. Ich bin Bartholomäus. Mein Bart ist länger als mein Arm. Heute habe ich im Dschungel einen Baum gesehen, der bis in die Wolken wächst. Den will ich fällen.",
	"Tag 9. Der Riesenbaum ist weit weg. Dazwischen: Bambus, Kiefern und Affen. Die Affen klauen mein Holz. Ich habe ihnen Bananen gegeben. Sie klauen trotzdem.",
	"Tag 23. Ich habe ein Faultier getroffen. Es heißt Fritz und spielt Musik. Er sagt, der Riesenbaum war einmal ein ganz normaler Samen. Ein sehr ehrgeiziger Samen.",
	"Tag 40. Meine Axt war stumpf. Ich habe sie an einem Stein geschliffen. Der Stein war ein Tempel. Die Leute im Tempel waren nicht begeistert.",
	"Tag 58. Die Bäume hier haben Rinde wie Schuppen. Und sie sind zäh. Ich glaube, sie halten mich für einen Witz.",
	"Tag 77. Nach dem Regen wachsen Pilze. Einer war aus Gold. Ich habe ihn gegessen. Danach habe ich drei Tage lang Geld gezählt, das ich gar nicht hatte.",
	"Tag 95. In einer Lichtung steht ein Steinkreis. Die Steine summen. Wer dort steht, wird ein bisschen reicher. Ich habe dort geschlafen. Hat nicht geholfen.",
	"Tag 120. Ich habe ein Wasserschwein gezähmt. Es heißt Kapi. Es ist schneller als ich und kluger. Es ist jetzt der Chef.",
	"Tag 150. Am Vulkanhang glüht das Holz. Ich habe mir den Bart angesengt. Kapi hat gelacht. Wasserschweine können lachen. Wusste ich auch nicht.",
	"Tag 199. Die Kristallbäume klingen wie Glocken, wenn man sie haut. Ich habe ein Lied gespielt. Fritz war eifersüchtig.",
	"Tag 250. Ich sehe den Riesenbaum jetzt jeden Tag. Er sieht mich auch. Ich schwöre, er hat mir zugezwinkert.",
	"Letzte Seite. Ich bin alt. Mein Bart ist länger als der Weg hierher. Den Riesenbaum schaffe ich nicht allein. Wenn du das liest: Hol deine Freunde. Fällt ihn zusammen. Und gebt Kapi eine Banane von mir.",
]


func _found_page(sender: int) -> void:
	var b: Array = prog.get("buch", [])
	if b.size() >= TAGEBUCH.size():
		return
	b.append(b.size())
	prog.buch = b
	sync_prog.rpc(prog)
	if not prog.book.has("item_seite"):
		prog.book["item_seite"] = 0
	_send_team(0, "%s hat eine Tagebuch-Seite gefunden! (%d / %d)  [J] lesen. +1 %% Geld für immer." % [_pname(sender), b.size(), TAGEBUCH.size()])
	page_fx.rpc(b.size())


@rpc("authority", "call_local", "reliable")
func page_fx(n: int) -> void:
	tb_tab = TB_TABS.size() - 1  # [J] schlägt gleich die Legende auf, vor Zone 3 im Tagebuch, danach in Opas Notizbuch
	funktionen.notizbuch.letzte = 4
	show_banner("TAGEBUCH-SEITE %d" % n, "Drücke [J] zum Lesen" if n < TAGEBUCH.size() else "Alle Seiten! Die Legende ist komplett.")
	play_fanfare()


func _fill_tagebuch() -> void:
	var b: Array = prog.get("buch", [])
	overlay_title.text = "LEGENDE  %d / %d" % [b.size(), TAGEBUCH.size()]
	for i in b.size():
		guistil.kachel(overlay_body, "item_seite", guistil.GOLD, "", TAGEBUCH[i], [])
	if b.size() < TAGEBUCH.size():
		guistil.kachel(overlay_body, "item_seite", guistil.GOLD, "%d Seiten fehlen noch" % (TAGEBUCH.size() - b.size()), "Beim Bäumefällen fällt manchmal eine herunter.", [], "card_off")


## Host: Holzkiste aufmachen. Kleine Ueberraschung, manchmal eine grosse.
func _open_kiste(sender: int) -> void:
	var r := randf()
	var msg := ""
	if r < 0.45:
		var v := zone_value(unlocked_zone) * 30.0 * lohn_mult()
		money += v
		msg = "%s Geld" % fmt(v)
	elif r < 0.75:
		for f in ["kokos", "melone", "banane"]:
			_give(sender, f, 1)
		msg = "einen Obstkorb"
	elif r < 0.9:
		_give(sender, "pilz", 3)
		msg = "3 Dschungel-Pilze"
	elif r < 0.97:
		_give(sender, "goldpilz", 1)
		msg = "einen GOLDPILZ"
	else:
		_give(sender, "juwel", 1)
		msg = "ein TEMPEL-JUWEL!"
	_send_team(0, "%s macht eine Fundkiste auf: %s!" % [_pname(sender), msg])


@rpc("authority", "call_local", "reliable")
func meteor_fx(pos: Vector3, dur := 2.2) -> void:
	marke(pos + Vector3(0, 6, 0), "METEORIT!", "")
	if DisplayServer.get_name() == "headless":
		return
	var rock := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 3.0
	sm.height = 6.0
	rock.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.55, 0.2)
	m.emission_enabled = true
	m.emission = Color(1, 0.35, 0.05)
	m.emission_energy_multiplier = 1.3
	rock.material_override = m
	rock.position = pos + Vector3(40, 70, -30)
	add_child(rock)
	var tail := CPUParticles3D.new()
	tail.amount = 60
	tail.lifetime = 0.8
	tail.local_coords = false
	var tm := SphereMesh.new()
	tm.radius = 1.6
	tm.height = 3.2
	tail.mesh = tm
	tail.material_override = m
	tail.gravity = Vector3.ZERO
	tail.spread = 20.0
	tail.initial_velocity_min = 1.0
	tail.initial_velocity_max = 3.0
	tail.scale_amount_curve = Curve.new()
	tail.scale_amount_curve.add_point(Vector2(0, 1))
	tail.scale_amount_curve.add_point(Vector2(1, 0))
	rock.add_child(tail)
	var tw := create_tween()
	tw.tween_property(rock, "position", pos + Vector3(0, 1, 0), dur).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		event_flash = 1.0
		play_sfx("donner", pos, 0.0, 1.1)
		chips(pos + Vector3(0, 1, 0), Color(1, 0.6, 0.2), 40)
		_shake_near(pos, 0.8, 60.0))
	tw.tween_property(m, "emission_energy_multiplier", 0.0, 4.0)
	tw.tween_callback(rock.queue_free)


# ---------------------------------------------------------------- v27 Zusammen spielen

const EMOTES := [["Hallo!", "wink"], ["Juhu!", "jump"], ["Haha!", "lach"], ["Hierher!", "zeig"], ["Danke!", "wink"], ["GG!", "jump"],
	["Tanzen!", "tanz"], ["Luftgitarre!", "gitarre"], ["Polka!", "polka"], ["Jubel-Pose!", "jubel"]]  # Update 69  # Update 41: Tanz-Emotes
const DANCES := ["tanz", "gitarre", "polka"]
const ERFOLGE := [
	["baum1", "Erster Baum", "Fällt euren ersten Baum."],
	["baum100", "Hundert Stämme", "100 Bäume gefällt."],
	["baum1k", "Kahlschlag", "1.000 Bäume gefällt."],
	["baum10k", "Waldfresser", "10.000 Bäume gefällt."],
	["boss1", "Riesentöter", "Einen Bossbaum gefällt."],
	["zone3", "Weiter rein", "Zone 4 freigeschaltet."],
	["zone6", "Tief im Dschungel", "Zone 9 freigeschaltet."],
	["zone10", "Wo noch keiner war", "Zone 15 freigeschaltet."],
	["mio", "Millionär", "1 Mio Geld verdient."],
	["mrd", "Holz-Baron", "5 Mio Geld verdient."],
	["blatt", "Neuanfang", "Das erste goldene Sägeblatt bekommen."],
	["buch10", "Sammler", "10 Einträge im Sammelbuch."],
	["licht5", "Entdecker", "5 geheime Lichtungen gefunden."],
	["seiten", "Die ganze Legende", "Alle 12 Tagebuch-Seiten gefunden."],
	["helfer20", "Chef vom Ganzen", "6 Helfer arbeiten im Camp."],
	["basis3", "Baumeister", "Camp auf Stufe 3 gebracht."],
	["team", "Zusammen stark", "Mit mindestens 2 Leuten gespielt."],
	["kapi", "Reiter", "Das Reittier Kapi gekauft."],
	["mega", "Der Allergrößte", "Den Mega-Baum geschafft."],
]
var erf_acc := 0.0
var compass: Control
const TB_TABS := ["Ziele", "Kapitel", "Erfolge", "100 Prozent", "Momente", "Legende"]
var tb_tab := 0


## Host: alle 3 s schauen, ob ein neuer Erfolg geschafft ist. Jeder bringt einmal Geld.
func _erf_tick(delta: float) -> void:
	if not in_game:
		return
	erf_acc += delta
	if erf_acc < 3.0:
		return
	erf_acc = 0.0
	PLATTFORM.abgleichen(prog.get("erf", []) + prog.get("lustig", []))
	if not multiplayer.is_server():
		return
	var tb := 0
	var bo := 0
	for n in stats:
		tb += int(stats[n].get("baeume", 0))
		bo += int(stats[n].get("boss", 0))
	var hs := 0
	for h in helpers:
		hs += int(h)
	var earned := float(prog.get("earned", 0.0))
	var ok := {"baum1": tb >= 1, "baum100": tb >= 100, "baum1k": tb >= 1000, "baum10k": tb >= 10000, "boss1": bo >= 1,
		"zone3": unlocked_zone >= 4, "zone6": unlocked_zone >= 9, "zone10": unlocked_zone >= 15, "mio": earned >= 1e6, "mrd": earned >= ERFOLG_REICH,
		"blatt": blades >= 1, "buch10": prog.get("book", {}).size() >= 10, "licht5": prog.get("licht", []).size() >= 5,
		"seiten": prog.get("buch", []).size() >= TAGEBUCH.size(), "helfer20": hs >= hmarkt.MAX_PLAETZE, "basis3": base_level >= 3,
		"team": players_node.get_child_count() >= 2, "kapi": kapi_lvl() >= 1, "mega": won}
	var done: Array = prog.get("erf", [])
	for e in ERFOLGE:
		if e[0] in done or not ok.get(e[0], false):
			continue
		done.append(e[0])
		prog.erf = done
		var v := zone_value(unlocked_zone) * 15.0 * lohn_mult()  # v29: vorher 150, zu viel am Anfang
		money += v
		_send_team(0, "ERFOLG: %s!  +%s" % [e[1], fmt(v)])
		funktionen.momente.merken(e[1], 0.5)
		return  # einer nach dem anderen, sonst kommen 10 Meldungen auf einmal


# ---- Kompass oben unter dem Ziel

func _build_compass() -> void:
	compass = Control.new()
	compass.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	compass.offset_top = 10
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass.draw.connect(_draw_compass)
	ui_root.add_child(compass)
	ui_root.resized.connect(_kompass_groesse)
	_kompass_groesse()


## Adrian 18:21: größer und einstellbar. Links bleibt Platz fürs Geld, rechts für die Uhr
func _kompass_groesse() -> void:
	if compass == null:
		return
	var ks := clampf(float(cfg.get("kompass", 1.3)), 0.8, 2.0)
	var geld: float = maxf(340.0, stats_panel.get_rect().position.x + stats_panel.size.x * stats_panel.scale.x + 18.0) if stats_panel else 340.0
	var halb := 310.0 * ks if mobile else minf(310.0 * ks, maxf(150.0, ui_root.size.x * 0.5 - geld))
	compass.offset_left = -halb
	compass.offset_right = halb
	compass.offset_bottom = 10.0 + 30.0 * ks


func _compass_x(ang: float, yaw: float, w: float) -> float:
	var rel := wrapf(ang - yaw, -PI, PI)
	if absf(rel) > PI * 0.5:
		return -1.0
	return w * 0.5 - rel / (PI * 0.5) * w * 0.5


func _compass_text(x: float, y: float, t: String, col: Color, sz: int) -> void:
	t = tr(t)
	var tw := font_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	compass.draw_string_outline(font_bold, Vector2(x - tw * 0.5, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color(0, 0, 0, 0.8))
	compass.draw_string(font_bold, Vector2(x - tw * 0.5, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


## Welche Namen passen nebeneinander? liste = [[Mitte, Breite], ...], das Wichtigste zuerst; gibt die Nummern zurück
static func namen_frei(liste: Array) -> Array:
	var da := []
	for i in liste.size():
		if da.all(func(j): return absf(liste[i][0] - liste[j][0]) > (liste[i][1] + liste[j][1]) * 0.5 + 10.0):
			da.append(i)
	return da


func _draw_compass() -> void:
	if local_player == null:
		return
	var w := compass.size.x
	var h := compass.size.y
	var k := h / 24.0  # alles wächst mit der Leiste
	compass.draw_style_box(hud_sb(), Rect2(0, 0, w, h))  # Update 84: schlicht
	var yaw: float = local_player.yaw
	for i in 16:
		var x := _compass_x(-i * PI / 8.0, yaw, w)
		if x >= 0.0:
			compass.draw_line(Vector2(x, h - 6 * k), Vector2(x, h - 1), Color(0.8, 0.7, 0.5), maxf(1.0, k))
	for d in [["N", 0.0], ["NO", -PI / 4], ["O", -PI / 2], ["SO", -PI * 0.75], ["S", PI], ["SW", PI * 0.75], ["W", PI / 2], ["NW", PI / 4]]:
		var x := _compass_x(d[1], yaw, w)
		if x >= 0.0:
			_compass_text(x, 19.0 * k, d[0], Color(1, 0.86, 0.4) if d[0].length() == 1 else Color(0.8, 0.7, 0.55), int((17 if d[0].length() == 1 else 13) * k))
	var me: Vector3 = local_player.global_position
	var marks := [[CENTER, "Camp", Color(1, 0.75, 0.3)]]
	if unlocked_zone >= 20:  # Runde 209: vorher kommt da niemand hin
		marks.append([mega_pos(), "Mega", Color(1, 0.4, 0.3)])
	if unlocked_zone >= VULKAN_ZONE:
		marks.append([VULKAN_POS, "Vulkan", Color(1, 0.55, 0.2)])
	if me.x > CAVE_X - 200.0:  # Update 44: unter Tage zeigt der Kompass nur die Freunde
		marks.clear()
	var mb = meinbaum.mein_pos() if meinbaum else null
	if me.x < CAVE_X - 200.0 and mb != null and _flat(me).distance_to(_flat(mb)) < 140.0:
		marks.append([mb, "Mein Baum", Color(0.6, 0.95, 1.0)])  # Update 102
	var mh = haus.mein_pos() if haus else null
	if me.x < CAVE_X - 200.0 and mh != null and _flat(me).distance_to(_flat(mh)) < 140.0:
		marks.append([mh, "Mein Haus", Color(0.95, 0.8, 0.55)])  # Update 121
	if me.x < CAVE_X - 200.0 and tbaum and tbaum.node and tbaum.node.visible and _flat(me).distance_to(_flat(tbaum.node.global_position)) < 140.0:
		marks.append([tbaum.node.global_position, "Talent-Baum", Color(1.0, 0.75, 0.2)])  # Update 101 (Adrian: "wo ist der baum")
	if me.x < CAVE_X - 200.0 and holzhof and holzhof.node and _flat(me).distance_to(_flat(holzhof.node.global_position)) < 140.0:
		marks.append([holzhof.node.global_position, "Holzhof", Color(0.95, 0.7, 0.4)])  # Update 105
	if me.x < CAVE_X - 200.0 and rangtafel and rangtafel.node and _flat(me).distance_to(_flat(rangtafel.node.global_position)) < 140.0:
		marks.append([rangtafel.node.global_position, "Rangliste", Color(1.0, 0.85, 0.4)])  # Update 106
	if me.x < CAVE_X - 200.0 and laster and laster.node and laster.fahrer != multiplayer.get_unique_id() and _flat(me).distance_to(_flat(laster.node.global_position)) > 12.0:
		marks.append([laster.node.global_position, "Laster", Color(0.95, 0.55, 0.2)])  # Update 106: wo steht der Laster?
	if draussen and draussen.bahn.stelle and me.x < CAVE_X - 200.0 and _flat(me).distance_to(draussen.bahn.stelle.global_position) < 170.0:
		marks.append([draussen.bahn.stelle.global_position, "Schienen", Color(0.9, 0.35, 0.25)])  # Update 172
	if unlocked_zone >= int(ETAGEN[0].zone) and me.x < CAVE_X - 200.0:
		marks.append([mine_door(), "Mine", Color(0.85, 0.7, 0.5)])
	if inseln_open() and me.x < CAVE_X - 200.0:
		marks.append([FLOSS_POS if me.z > -330.0 + INSEL_DZ else INSELN[0].pos, "Inseln", Color(0.4, 0.85, 1.0)])
	if feste and feste.haendler_pos() != Vector3.INF and me.x < CAVE_X - 200.0:
		marks.append([feste.haendler_pos(), "Mo", Color(0.75, 0.4, 1.0)])  # Update 68
	if waechter and me.x < CAVE_X - 200.0 and me.x > waechter.EXP_POS.x + 500.0:
		var wid: int = waechter._waechter_id()
		if wid >= 0:
			marks.append([specials[wid].pos, "Wächter", Color(0.4, 1.0, 0.8)])  # Update 72
	for p in players_node.get_children():
		if p != local_player:
			marks.append([p.global_position, p.player_name, Color(0.5, 0.8, 1)])
	if hud2 and hud2.ziel != Vector3.INF:  # Update 84: Ziel der obersten Aufgabe, immer mit Namen
		marks.append([hud2.ziel, "▼ " + hud2.ziel_name, Color(0.5, 1.0, 0.4), true])
	var namen := []  # [Wichtigkeit, x, Text, Farbe, Größe]
	for m in marks:
		var d: Vector3 = m[0] - me
		if Vector2(d.x, d.z).length() < 6.0:
			continue
		var x := _compass_x(atan2(-d.x, -d.z), yaw, w)
		if x >= 0.0:
			var mc: Color = m[2]
			compass.draw_circle(Vector2(x, 4 * k), 3.0 * k, Color(mc, 0.75))  # Update 73: dezenter, Name nur wenn man fast hinschaut
			var mitte := absf(x - w * 0.5)
			if m.size() > 3:
				compass.draw_circle(Vector2(x, h * 0.5), 6.0 * k, Color(mc, 0.9))
				namen.append([-1.0, x, m[1], mc, int(14 * k)])
			elif mitte < w * 0.18:
				namen.append([mitte, x, m[1], Color(mc, 0.85), int(12 * k)])
	namen.sort_custom(func(p, q): return p[0] < q[0])
	var links := 0.0  # zwischen Geld und Ziel-Karte bleiben, sonst steckt ein Name am Rand halb dahinter
	var rechts := w
	if hud2 and hud2.quests and hud2.quests.is_visible_in_tree() and stats_panel.is_visible_in_tree():
		var geld := stats_panel.get_global_rect().end.x - compass.global_position.x + 8.0
		var karte: float = hud2.quests.kasten.global_position.x - compass.global_position.x - 8.0
		links = geld if geld > 0.0 and geld < w * 0.3 else 0.0
		rechts = karte if karte < w and karte > w * 0.7 else w
	for n in namen:
		n.append(font_bold.get_string_size(tr(n[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, n[4]).x)
		var rand: float = minf(n[5], rechts - links) * 0.5
		n[1] = clampf(n[1], links + rand, rechts - rand)
	for i in namen_frei(namen.map(func(n): return [n[1], n[5]])):
		_compass_text(namen[i][1], h + 15.0 * k, namen[i][2], namen[i][3], namen[i][4])
	compass.draw_line(Vector2(w * 0.5, 0), Vector2(w * 0.5, 5 * k), Color.WHITE, 2.0 * k)


# ---- Weltkarte (Taste M)

func _fill_weltkarte() -> void:
	overlay_title.text = "WELTKARTE      Zone %d / %d frei" % [unlocked_zone, MAX_ZONE]
	var mv := Control.new()
	mv.custom_minimum_size = Vector2(780, 470)
	mv.draw.connect(func(): _draw_map(mv))
	overlay_body.add_child(mv)
	var fz := _lbl(overlay_body, 20, Color(1, 0.85, 0.4))  # Update 61: wie weit bis zum Ende
	fz.text = finale.progress_text()
	fz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var l := _lbl(overlay_body, 15, Color(0.85, 0.8, 0.65))
	l.text = "Gelb = Camp   Rot = Mega-Baum   Lila = Tempel   Orange = Vulkan   Gold = Affen-König   Grau = Mine   Braun = Pfade   Grün = Lichtung   Blau = Mitspieler   Pfeil = du"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(780, 0)


func _draw_map(mv: Control) -> void:
	var c := mv.size * 0.5
	var ext := 0.0
	for k in 96:
		ext = maxf(ext, _eucl_c(_at_q(TAU * k / 96.0, ZR[MAX_ZONE])))
	var s := (minf(mv.size.x, mv.size.y) * 0.5 - 8.0) / ext
	var paper := PackedVector2Array()  # Update 69: Karte als altes Papier mit Knicken und Kaffeeflecken
	for k in 48:
		var a := TAU * k / 48.0
		var rr := Vector2(cos(a), sin(a))
		var q := Vector2(signf(rr.x) * minf(1.0, absf(rr.x) * 1.6), signf(rr.y) * minf(1.0, absf(rr.y) * 1.6))
		paper.append(c + q * (mv.size * 0.5 - Vector2(2, 2)) * (0.985 + 0.015 * sin(k * 7.3)))
	mv.draw_colored_polygon(paper, Color(0.88, 0.8, 0.62))
	mv.draw_line(Vector2(c.x, 4), Vector2(c.x, mv.size.y - 4), Color(0.7, 0.6, 0.42, 0.5), 2.0)
	mv.draw_line(Vector2(4, c.y), Vector2(mv.size.x - 4, c.y), Color(0.7, 0.6, 0.42, 0.5), 2.0)
	mv.draw_arc(Vector2(mv.size.x * 0.85, mv.size.y * 0.2), 34.0, 0.0, TAU, 32, Color(0.55, 0.38, 0.2, 0.25), 5.0)
	mv.draw_circle(Vector2(mv.size.x * 0.12, mv.size.y * 0.8), 20.0, Color(0.55, 0.38, 0.2, 0.12))
	for i in range(MAX_ZONE, 0, -1):  # Update 50: krumme Zonen als Flaechen
		var col: Color = ZONES[i].leaf.darkened(0.25).lerp(Color(0.78, 0.68, 0.48), 0.3)
		if i > unlocked_zone:
			col = ZONES[i].leaf.lerp(Color(0.62, 0.53, 0.38), 0.8).darkened(0.05 * (i % 2))
		var poly := PackedVector2Array()
		for k in 128:
			var wp := _at_q(TAU * k / 128.0, float(ZR[i]))
			poly.append(c + Vector2(wp.x - CENTER.x, wp.z - CENTER.z) * s)
		mv.draw_colored_polygon(poly, col)
		poly.append(poly[0])
		mv.draw_polyline(poly, Color(0, 0, 0, 0.35), 1.5)
	mv.draw_circle(c, float(ZR[0]) * s, Color(0.55, 0.42, 0.25))
	for i in range(1, MAX_ZONE + 1):
		if (float(ZR[i]) - float(ZR[i - 1])) * s < 9.0 and i % 2 == 0 and i != unlocked_zone:
			continue  # Update 49: innen sind die Ringe schmal, nicht jede Zahl passt hin
		var y := c.y - (CENTER.z - _at_q(-PI / 2.0, (float(ZR[i - 1]) + float(ZR[i])) * 0.5).z) * s
		var t := str(i)
		var tw := font_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		mv.draw_string(font_bold, Vector2(c.x - tw * 0.5, y + 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.85 if i <= unlocked_zone else 0.4))
	var to_map := func(p: Vector3) -> Vector2: return c + Vector2(p.x - CENTER.x, p.z - CENTER.z) * s
	for k in TRAILS:  # Update 49: Trampelpfade
		var line := PackedVector2Array()
		var r := float(ZR[0])
		while r <= ext:
			var a := trail_angle(k, r)
			if _dist_c(CENTER + Vector3(cos(a) * r, 0, sin(a) * r)) > float(ZR[MAX_ZONE]):
				break
			line.append(c + Vector2(cos(a), sin(a)) * r * s)
			r += 25.0
		mv.draw_polyline(line, Color(0.75, 0.6, 0.38, 0.8), 2.0)
	for lm in [[VULKAN_POS, Color(1, 0.45, 0.15), VULKAN_ZONE], [KOENIG_POS, Color(1, 0.85, 0.2), 1], [MINE_POS, Color(0.6, 0.6, 0.65), ETAGEN[0].zone], [halle.POS, Color(1, 0.4, 0.9), 1], [feste.FEST, Color(0.95, 0.85, 0.3), 1]]:
		if unlocked_zone >= int(lm[2]) - 1:
			mv.draw_rect(Rect2(to_map.call(lm[0]) - Vector2(5, 5), Vector2(10, 10)), lm[1])
	for t in TEMPLES:
		var q: Vector2 = to_map.call(t)
		mv.draw_rect(Rect2(q - Vector2(5, 5), Vector2(10, 10)), Color(0.7, 0.4, 0.95))
	for z in range(2, MAX_ZONE + 1):
		if lichtung_found(z):
			mv.draw_circle(to_map.call(lichtung_pos(z)), 5.0, Color(0.5, 1, 0.4))
	mv.draw_circle(to_map.call(CENTER), 7.0, Color(1, 0.8, 0.3))
	mv.draw_texture_rect(icon_tex("mw_baum"), Rect2(to_map.call(mega_pos()) - Vector2(20, 32), Vector2(40, 40)), false, Color(1, 1, 1, 0.35) if draussen.megawelt.baum_ist() == "faellen" else Color.WHITE)
	for p in players_node.get_children():
		var q: Vector2 = to_map.call(p.global_position)
		if p == local_player:
			var f := Vector2(-sin(p.yaw), -cos(p.yaw))
			var r := Vector2(f.y, -f.x)
			mv.draw_colored_polygon(PackedVector2Array([q + f * 12, q - f * 6 + r * 7, q - f * 6 - r * 7]), Color.WHITE)
		else:
			mv.draw_circle(q, 6.0, Color(0.5, 0.8, 1))
			mv.draw_string(font_bold, q + Vector2(8, 5), SPRACHE.verdecken(p.player_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.9, 1))


# ---- Team-Fenster (Taste T): Emotes + Geschenke

func _fill_team() -> void:
	overlay_title.text = "TEAM"
	if freunde.fill_tabs():  # Update 63: Reiter Handeln, Zuschauen, Statistik
		return
	guistil.leiste(overlay_body, "Allen etwas zeigen")
	var r: GridContainer = guistil.raster(overlay_body, 5)
	for i in EMOTES.size():
		_btn(r, EMOTES[i][0], true, func():
			req_emote.rpc_id(1, i)
			open_overlay("")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guistil.leiste(overlay_body, "Etwas schenken")
	var any := false
	for p in players_node.get_children():
		if p == local_player:
			continue
		any = true
		var kn := []
		var pid := int(str(p.name))
		for k in my_inv:
			if int(my_inv[k]) > 0 and ITEMS.has(k) and kn.size() < 5:
				var item: String = k
				kn.append(["%s (%d)" % [ITEMS[k].name, int(my_inv[k])], true, func(): req_gift.rpc_id(1, pid, item)])
		var c: PanelContainer = guistil.kachel(overlay_body, "helfer0", Color(0.6, 0.85, 0.5), guistil.roh(p.player_name), "Liegt dann verpackt unter dem Geschenke-Baum im Camp." if not kn.is_empty() else "Dein Rucksack ist leer. Du hast nichts zum Schenken.", [])
		var kr: GridContainer = guistil.raster(guistil.spalte(c), 3)
		for q in kn:
			guistil.knopf(kr, q[0], q[1], q[2])
	if not any:
		guistil.kachel(overlay_body, "helfer0", Color(0.6, 0.85, 0.5), "Noch keiner da", "Lade Freunde ein! Der Code steht im Esc-Menü.", [], "card_off")
	funktionen.team.quatsch.fuellen_schalter(overlay_body)
	guistil.kachel(overlay_body, "f_buch", guistil.GOLD, "Für heute Schluss?", "Schaut euch an, was ihr heute geschafft habt.", [["Rückblick", true, func(): funktionen.team.rueck.req_rueckblick.rpc_id(1, false)]], "card", -1, true)


@rpc("any_peer", "call_local", "reliable")
func req_emote(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= EMOTES.size():
		return
	emote_fx.rpc(_sender(), i)


@rpc("authority", "call_local", "reliable")
func emote_fx(peer: int, i: int) -> void:
	var p := _player(peer)
	if p == null or i < 0 or i >= EMOTES.size():
		return
	p.emote_kind = EMOTES[i][1]
	p.emote_t = 6.0 if p.emote_kind in DANCES else 2.2
	if DisplayServer.get_name() == "headless":
		return
	var old := p.get_node_or_null("Emote")
	if old:
		old.queue_free()
	var l := Label3D.new()
	l.name = "Emote"
	l.text = EMOTES[i][0]
	l.font = font_bold
	l.font_size = 72
	l.outline_size = 18
	l.modulate = Color(1, 0.92, 0.5)
	l.outline_modulate = Color(0.25, 0.12, 0.05)
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 2.4, 0)
	l.scale = Vector3.ONE * 0.2
	p.add_child(l)
	play_sfx("pop", p.global_position, -4.0, 1.1)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


@rpc("any_peer", "call_local", "reliable")
func req_gift(to: int, item: String) -> void:
	if not multiplayer.is_server() or not ITEMS.has(item):
		return
	var sender := _sender()
	var have: int = inv.get(sender, {}).get(item, 0)
	if have <= 0 or to == sender or _player(to) == null:
		return
	inv[sender][item] = have - 1
	_send_inv(sender)
	freunde.wrap(sender, to, item)  # Update 63: liegt verpackt unterm Geschenke-Baum
	_send_team(0, "%s hat ein Geschenk für %s unter den Geschenke-Baum gelegt!" % [_pname(sender), _pname(to)])
	emote_fx.rpc(sender, 4)


# ---- Erfolge im Tagebuch

func _fill_erfolge() -> void:
	var done: Array = prog.get("erf", [])
	overlay_title.text = "ERFOLGE  %d / %d" % [done.size(), ERFOLGE.size()]
	var grid: GridContainer = guistil.raster(overlay_body, 3)
	for nur in [true, false]:  # geschaffte zuerst
		for e in ERFOLGE:
			var got: bool = e[0] in done
			if got == nur:
				var c: PanelContainer = guistil.kachel(grid, "", guistil.GOLD, ("✓ " if got else "") + e[1], e[2], [], "card_max" if got else "card_off")
				c.custom_minimum_size.x = 270


# ---- Controller (Xbox-Belegung, geht auch mit PlayStation)

func _add_pad_events() -> void:
	var buttons := {"jump": JOY_BUTTON_A, "interact": JOY_BUTTON_X, "inventory": JOY_BUTTON_Y, "view": JOY_BUTTON_RIGHT_STICK,
		"sprint": JOY_BUTTON_LEFT_STICK, "mount": JOY_BUTTON_DPAD_DOWN, "haken": JOY_BUTTON_DPAD_UP, "weltkarte": JOY_BUTTON_DPAD_LEFT,
		"team": JOY_BUTTON_DPAD_RIGHT, "ab_wirbel": JOY_BUTTON_LEFT_SHOULDER, "ab_abprall": JOY_BUTTON_RIGHT_SHOULDER, "ab_sog": JOY_BUTTON_B, "build": JOY_BUTTON_BACK, "holztafel": JOY_BUTTON_TOUCHPAD}
	for a in buttons:
		var ev := InputEventJoypadButton.new()
		ev.button_index = buttons[a]
		if InputMap.has_action(a) and not InputMap.action_has_event(a, ev):
			InputMap.action_add_event(a, ev)
	var axes := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0], "move_forward": [JOY_AXIS_LEFT_Y, -1.0],
		"move_back": [JOY_AXIS_LEFT_Y, 1.0], "chop": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "shoot": [JOY_AXIS_TRIGGER_LEFT, 1.0]}
	for a in axes:
		var ev := InputEventJoypadMotion.new()
		ev.axis = axes[a][0]
		ev.axis_value = axes[a][1]
		if InputMap.has_action(a) and not InputMap.action_has_event(a, ev):
			InputMap.action_add_event(a, ev)


# ---------------------------------------------------------------- Handy (Update 151: Knöpfe, Joystick und Wischen in touch.gd)

var mobile := false
var touch: Control


func _touch_bauen() -> void:
	var ebene := CanvasLayer.new()
	ebene.name = "TouchEbene"
	ebene.layer = 90
	touch = preload("res://touch.gd").new()
	touch.main = self
	touch.theme = ui_root.theme
	ebene.add_child(touch)
	get_tree().root.add_child(ebene)  # nach dem Spiel im Baum: bekommt jeden Finger zuerst
	tree_exiting.connect(ebene.queue_free)
	var uhr := Timer.new()  # dreht man das Handy um, wechselt die Kamera-Aussparung die Seite, ohne dass sich die Größe ändert
	uhr.wait_time = 1.0
	uhr.autostart = true
	uhr.timeout.connect(_sicherer_rand)
	touch.add_child(uhr)
	_sicherer_rand()


## Knöpfe und Anzeigen bleiben von Kamera-Loch und runden Ecken weg
func _sicherer_rand() -> void:
	if not OS.has_feature("mobile"):
		return
	var frei := DisplayServer.get_display_safe_area()
	var ganz := Vector2(get_window().size)
	if not frei.has_area():
		return
	rand_setzen(Vector2(frei.position).max(Vector2.ZERO), (ganz - Vector2(frei.end)).max(Vector2.ZERO))


func rand_setzen(lo: Vector2, ru: Vector2) -> void:
	var f: float = get_window().content_scale_factor
	for c: Control in ([ui_root, touch] if touch else [ui_root]) + get_tree().get_nodes_in_group("rand"):
		c.offset_left = lo.x / f
		c.offset_top = lo.y / f
		c.offset_right = -ru.x / f
		c.offset_bottom = -ru.y / f
	for c: Control in get_tree().get_nodes_in_group("randlos"):
		_bis_zum_rand(c)


## Abdunklungen und Blenden in ui_root (oder in einer Fläche, die ihn ganz füllt): decken auch den Streifen neben dem Kamera-Loch zu
func randlos(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_to_group("randlos")
	_bis_zum_rand(c)


func _bis_zum_rand(c: Control) -> void:
	for s in ["left", "top", "right", "bottom"]:
		c.set("offset_" + s, -ui_root.get("offset_" + s))


## Fläche auf einer eigenen Ebene, die wie die Anzeige vom Kamera-Loch wegrückt (rand_setzen). Alles mit Knöpfen oder Schrift gehört dort hinein
func im_rand(ebene: CanvasLayer) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "top", "right", "bottom"]:
		c.set("offset_" + s, ui_root.get("offset_" + s))
	c.add_to_group("rand")
	ebene.add_child(c)
	return c


## Steuert man gerade die Figur? Am PC ist dann der Mauszeiger gefangen, am Handy ist kein Fenster offen
func steuert() -> bool:
	return (in_game and overlay_kind == "") if mobile else Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func von_oben() -> bool:
	return mobile and bool(cfg.oben)


## Handy: zwischen der normalen Ansicht und der von oben wechseln
func sicht_oben(oben: bool) -> void:
	_set_cfg("oben", oben)
	if fab_dach:
		fab_dach.visible = not oben  # sonst sieht man die Maschinen nicht
	if local_player:
		local_player.sicht_oben(oben)


# ---------------------------------------------------------------- v33 Faellen mit Gefuehl

var drops_quiet := false     # beim Nachladen fuer Neue kein Geklapper
var clack_budget := 0.0
var squirrels: Array = []    # [{node, tree, state, t, y}]
var squirrel_acc := 0.0
const SQUIRREL_MAX := 5


## Adrian: Zeitlupe nur bei richtig grossen Baeumen -> normale Baeume nie, nur Boss- und Mega-Baeume (fell_special)
func is_giant(_idx: int) -> bool:
	return false


## Dicke Bäume: erst ein Moment Stille, dann kracht es (hackgefuehl.STILLE steckt in der Zeit mit drin)
const FALL_ZEIT := [1.0, 1.05, 1.4]


## Riesen fallen langsam an (Zeitlupe) und schlagen dann umso haerter auf
func fall_time(idx: int) -> float:
	if idx == stur.baum:
		return stur.FALL
	return 1.7 if is_giant(idx) else FALL_ZEIT[t_size[idx]]


func _slowmo_cam(hold := 1.0) -> void:
	if local_player == null or local_player.cam == null:
		return
	var c: Camera3D = local_player.cam
	var base := c.fov
	var tw := c.create_tween()
	tw.tween_property(c, "fov", base - 14.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(hold)
	tw.tween_property(c, "fov", base, 0.35).set_ease(Tween.EASE_IN)
	_shake_near(local_player.global_position, 0.12, 5.0)


## Ein Harztropfen quillt aus der Kerbe und laeuft langsam den Stamm runter
func _resin_drip(pos: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var d := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.13
	sm.radial_segments = 6
	sm.rings = 3
	d.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.45, 0.06)
	m.emission_enabled = true
	m.emission = Color(0.5, 0.22, 0.02)
	m.roughness = 0.15
	m.metallic_specular = 0.9
	d.material_override = m
	d.position = pos
	d.scale = Vector3.ONE * 0.2
	add_child(d)
	var tw := d.create_tween()
	tw.tween_property(d, "scale", Vector3.ONE, 0.4)
	tw.tween_property(d, "position", Vector3(pos.x, maxf(0.05, pos.y - randf_range(0.5, 1.2)), pos.z), 2.6).set_ease(Tween.EASE_IN)
	tw.tween_property(d, "scale", Vector3(1.2, 0.4, 1.2), 0.3)
	tw.tween_interval(1.5)
	tw.tween_property(d, "scale", Vector3.ZERO, 0.5)
	tw.tween_callback(d.queue_free)


func axe_stuck_fx(pos: Vector3) -> void:
	play_sfx("klopf", pos, -5.0, 0.6)
	float_text(pos + Vector3(0, 0.6, 0), "Steckt fest!", Color(1, 0.55, 0.3), 60)
	if local_player:
		local_player.shake(0.12)


func _bird_meshes() -> Array:
	return [glb_mesh("res://models/fuehlen.glb", "Vogel"), glb_mesh("res://models/fuehlen.glb", "Fluegel")]


## 2-4 Voegel flattern aus der Krone davon
func _birds_fly(idx: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	vogel_weg(tree_pos(idx) + Vector3(0, tree_h(idx) + 0.5, 0))


func vogel_weg(top: Vector3) -> void:
	var ms := _bird_meshes()
	play_sfx("bird", top, -2.0, randf_range(0.9, 1.2))
	for k in randi_range(2, 4):
		var b := Node3D.new()
		b.position = top + Vector3(randf_range(-1.5, 1.5), randf_range(-0.5, 0.5), randf_range(-1.5, 1.5))
		var body := MeshInstance3D.new()
		body.mesh = ms[0]
		b.add_child(body)
		var wl := MeshInstance3D.new()
		wl.mesh = ms[1]
		b.add_child(wl)
		var wr := MeshInstance3D.new()
		wr.mesh = ms[1]
		wr.scale.x = -1.0
		b.add_child(wr)
		b.scale = Vector3.ONE * 1.6
		add_child(b)
		var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		b.look_at(b.position + dir, Vector3.UP)
		var from := b.position
		var to := from + dir * randf_range(30.0, 45.0) + Vector3(0, randf_range(10.0, 18.0), 0)
		var ph := randf() * TAU
		var tw := b.create_tween()
		tw.tween_method(func(t: float):
			b.position = from.lerp(to, t) + Vector3(0, sin(t * 9.0) * 0.6, 0)
			var f := sin(t * 70.0 + ph) * 0.9
			wl.rotation.z = f
			wr.rotation.z = -f, 0.0, 1.0, randf_range(3.0, 4.0))
		tw.tween_callback(b.queue_free)


## Holz klappert beim Aufschlagen (begrenzt, damit 10 Staemme nicht zu laut werden)
func _clack(pos: Vector3, vol := 1.0) -> void:
	if clack_budget > 6.0 or local_player == null or local_player.global_position.distance_to(pos) > 30.0:
		return
	clack_budget += 1.0
	play_sfx("klack", pos, linear_to_db(vol) - 3.0, randf_range(0.85, 1.2))


## Schritte klingen je nach Boden: Gras, Erde (Camp und Weg), Holz (auf Bauteilen), Update 187: Stein, Sand und Schnee
const BODEN_ART := {14: "sand", 15: "stein", 16: "stein", 17: "stein"}


func footstep(pos: Vector3, speed: float) -> void:
	var kind := "gras"
	var f := _flat(pos)
	var zn := zone_at(f)
	if cave_of(pos) >= 0:
		kind = "stein"
	elif f.z < -1500.0 and draussen and draussen.insel.winterlich():  # Winterinsel: nur der Steg ist aus Holz
		kind = "holz" if f.z > -1857.0 else "schnee"
	elif f.distance_to(INSELN[3].pos) < INSELN[3].r:
		kind = "schnee"
	elif pos.y > 0.25:
		kind = "holz"
	elif f.distance_to(INSELN[2].pos) < INSELN[2].r:
		kind = "stein"
	elif LP.auf_strasse(f) or (absf(f.z - CENTER.z) < 2.8 and absf(f.x - CENTER.x) < 82.0):
		kind = "erde"
	elif zn in BODEN_ART:
		kind = BODEN_ART[zn]
	play_sfx("step_" + kind, null, -16.0 + minf(speed, 10.0) * 0.4, randf_range(0.85, 1.15))


# ---- Eichhoernchen: sitzen am Stamm, klettern hoch, fluechten vor dir und vor fallenden Baeumen

func _squirrels_tick(delta: float) -> void:
	clack_budget = maxf(0.0, clack_budget - delta * 12.0)
	if not in_game or local_player == null or DisplayServer.get_name() == "headless":
		return
	squirrel_acc -= delta
	if squirrel_acc <= 0.0 and squirrels.size() < SQUIRREL_MAX:
		squirrel_acc = 1.5
		_spawn_squirrel()
	var me := local_player.global_position
	for sq in squirrels.duplicate():
		var n: Node3D = sq.node
		var i: int = sq.tree
		var tp := tree_pos(i)
		var r := tree_r(i)
		sq.t += delta
		if n.global_position.distance_to(me) > 60.0:
			_free_squirrel(sq)
			continue
		if t_state[i] != 0 and sq.state != "weg":  # Baum faellt: runterspringen und abhauen
			sq.state = "weg"
			sq.dir = (_flat(n.global_position) - tp).normalized().rotated(Vector3.UP, randf_range(-0.8, 0.8))
			sq.y = n.position.y
			float_text(n.global_position + Vector3(0, 0.8, 0), "!", Color(1, 0.9, 0.3), 50)
		match sq.state:
			"sitzen":
				n.rotation = Vector3(0, sq.yaw + sin(sq.t * 1.3) * 0.5, 0)  # schaut sich um
				n.position.y = 0.0 + absf(sin(sq.t * 7.0)) * 0.02 * float(int(sq.t * 0.5) % 3 == 0)
				if _flat(me).distance_to(tp) < r + 5.0 or sq.t > sq.wait:
					sq.state = "klettern"
					sq.t = 0.0
					sq.fast = _flat(me).distance_to(tp) < r + 5.0
					if sq.fast:
						play_sfx("bird", n.global_position, -10.0, 1.9)  # empoertes Keckern
			"klettern":  # am Stamm hoch, Bauch zum Baum, Kopf nach oben
				var sp := 4.0 if sq.fast else 1.6
				n.position.y += delta * sp
				n.rotation = Vector3(0, sq.yaw + PI, 0)
				var out: Vector3 = sq.out
				n.position.x = tp.x + out.x * (r + 0.12)
				n.position.z = tp.z + out.z * (r + 0.12)
				if n.position.y > tree_h(i) - 0.5:
					_free_squirrel(sq)  # verschwindet in der Krone
			"weg":
				sq.y = maxf(0.0, sq.y - delta * 9.0)
				n.position += sq.dir * delta * 7.0
				n.position.y = sq.y + absf(sin(sq.t * 18.0)) * 0.15
				n.rotation = Vector3(-0.9, atan2(-sq.dir.x, -sq.dir.z), 0)
				if sq.t > 3.0:
					_free_squirrel(sq)


func _spawn_squirrel() -> void:
	var me := _flat(local_player.global_position)
	var k0 := Vector2i(floori(me.x / CHUNK), floori(me.z / CHUNK))
	for attempt in 6:
		var key := k0 + Vector2i(randi_range(-2, 2), randi_range(-2, 2))
		var ids: PackedInt32Array = chunk_trees.get(key, PackedInt32Array())
		if ids.is_empty():
			continue
		var i := ids[randi() % ids.size()]
		var d := tree_pos(i).distance_to(me)
		if t_state[i] != 0 or t_zone[i] == 0 or d < 12.0 or d > 40.0:
			continue
		_spawn_squirrel_at(i, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized())
		return


func _spawn_squirrel_at(i: int, out: Vector3) -> void:
	var n := MeshInstance3D.new()
	n.mesh = glb_mesh("res://models/fuehlen.glb", "Eichhoernchen")
	n.scale = Vector3.ONE * 1.5
	add_child(n)
	n.position = tree_pos(i) + out * (tree_r(i) + 0.35)
	var yaw := atan2(out.x, out.z) + PI  # schaut vom Stamm weg (Modell schaut nach -Z)
	squirrels.append({"node": n, "tree": i, "state": "sitzen", "t": 0.0, "wait": randf_range(4.0, 14.0), "yaw": yaw, "out": out, "fast": false, "y": 0.0, "dir": Vector3.ZERO})


func _free_squirrel(sq: Dictionary) -> void:
	if is_instance_valid(sq.node):
		sq.node.queue_free()
	squirrels.erase(sq)


# ---------------------------------------------------------------- Update 34: Groesseres Camp

const CLEAR_R := [0.0, 82.0, 98.0, 120.0, 148.0]  # pro Basis-Stufe: so weit wird um das Camp gerodet
var cats: Array = []          # [{node, home, state, t, target, name}]
var letter_read := false
var camp2_acc := 0.0
var counter_cache := ""
var growth_cache := {}
var camp_kettle_smoke: CPUParticles3D


## Host: Baeume in der Basis verschwinden (kein Stumpf, Status 2). Nur in schon offenen Zonen.
func _clear_camp(announce: bool) -> void:
	if not multiplayer.is_server():
		return
	var r: float = CLEAR_R[clampi(base_level - 1, 0, CLEAR_R.size() - 1)]
	if r <= 0.0:
		return
	var ids := PackedInt32Array()
	for i in t_pos.size():
		if t_state[i] == 0 and t_zone[i] > 0 and t_zone[i] <= unlocked_zone and _dist_c(tree_pos(i)) < r:
			ids.append(i)
	if ids.is_empty():
		return
	for i in ids:
		t_state[i] = 2
	set_tree_states.rpc(ids, 2)
	if announce:
		notify.rpc("Das Camp wächst: %d Bäume am Rand sind weg. Mehr Platz zum Bauen!" % ids.size())


func _camp2_piece(type: int, n: Node3D, collide: bool) -> void:
	var file := "res://models/camp2.glb"
	match type:
		TOR_T:
			for nm in ["TorL", "TorR"]:
				var d := MeshInstance3D.new()
				d.mesh = glb_mesh(file, nm)
				d.position = Vector3(-1.85 if nm == "TorL" else 1.85, 0, 0)
				n.add_child(d)
			n.set_meta("gate", true)
			n.add_to_group("camp_gates")
			_post_bodies(n, collide, [-2.0, 2.0], 3.4)
		TOR_T + 1:
			var w := MeshInstance3D.new()
			w.mesh = glb_mesh(file, "Waesche")
			n.add_child(w)
			w.add_to_group("camp_sway")
			_post_bodies(n, collide, [-2.2, 2.2], 2.3)
		TOR_T + 2:
			var b := MeshInstance3D.new()
			b.mesh = glb_mesh(file, "Birnen")
			n.add_child(b)
			_post_bodies(n, collide, [-2.5, 2.5], 3.0)
			if collide:
				var l := OmniLight3D.new()
				l.light_color = Color(1, 0.7, 0.6)
				l.omni_range = 9.0
				l.light_energy = 0.8
				l.position = Vector3(0, 2.3, 0)
				l.visible = is_night()
				l.add_to_group("night_lights")
				n.add_child(l)
		GLOCKE_T:
			var g := MeshInstance3D.new()
			g.mesh = glb_mesh(file, "Glocke")
			g.position = Vector3(0, 2.72, 0)
			n.add_child(g)
			n.set_meta("bell", g)
			_post_bodies(n, collide, [-0.9, 0.9], 2.8)
		ETAGE_T:
			if collide:
				var body := StaticBody3D.new()
				for x in [-1.9, 1.9]:
					for z in [-1.9, 1.9]:
						_add_box_shape(body, Vector3(0.32, 3.1, 0.32), Vector3(x, 1.55, z))
				_add_box_shape(body, Vector3(4.3, 0.3, 4.3), Vector3(0, 3.25, 0))
				for k in 3:  # Gelaender hinten und an den Seiten
					var hz: Vector3 = [Vector3(0, 3.9, 2.1), Vector3(2.1, 3.9, 0), Vector3(-2.1, 3.9, 0)][k]
					_add_box_shape(body, Vector3(4.3, 1.0, 0.15) if k == 0 else Vector3(0.15, 1.0, 4.3), hz)
				var ramp := CollisionShape3D.new()
				var rb := BoxShape3D.new()
				rb.size = Vector3(1.4, 0.2, 4.9)
				ramp.shape = rb
				ramp.position = Vector3(0, 1.5, -4.15)
				ramp.rotation.x = 0.74
				body.add_child(ramp)
				body.set_meta("piece_id", -1)
				n.add_child(body)
		ZAEHLER_T:
			var l := Label3D.new()
			l.font = font_bold
			l.font_size = 40
			l.pixel_size = 0.008
			l.modulate = Color(0.95, 0.9, 0.75)
			l.outline_size = 0
			l.position = Vector3(0, 1.85, -0.16)
			l.rotation.y = PI
			l.text = "..."
			n.add_child(l)
			n.set_meta("counter", l)
			n.add_to_group("camp_counters")
			_post_bodies(n, collide, [-1.2, 1.2], 2.6)
		KERBEN_T:
			n.set_meta("kerben", 0)
			n.add_to_group("camp_kerben")
			_post_bodies(n, collide, [0.0], 2.6, 0.5)
		KORB_T:
			if collide:
				_spawn_cat(n)
		_:
			if collide:
				var body := StaticBody3D.new()
				var r: float = PIECES[type].r
				_add_box_shape(body, Vector3(r * 1.5, minf(r * 1.6, 2.5), r * 0.6 if type == TOR_T + 3 else r * 1.5), Vector3(0, minf(r * 1.6, 2.5) * 0.5, 0))
				n.add_child(body)


func _add_box_shape(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	body.add_child(cs)


## Nur die Pfosten sind fest: zwischen ihnen kann man durchlaufen
func _post_bodies(n: Node3D, collide: bool, xs: Array, h: float, w := 0.35) -> void:
	if not collide:
		return
	var body := StaticBody3D.new()
	for x in xs:
		_add_box_shape(body, Vector3(w, h, w), Vector3(x, h * 0.5, 0))
	n.add_child(body)


## Kaffeekanne am Lagerfeuer, Rauch aus der Schmiede, handgemalte Schilder vor den Gebaeuden
func _camp_extras(mill: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var k := MeshInstance3D.new()
	k.mesh = glb_mesh("res://models/camp2.glb", "Kanne")
	k.position = Vector3(9.9, 0, -3.3)
	k.scale = Vector3.ONE * 1.4
	mill.add_child(k)
	camp_kettle_smoke = Rauch.neu(Color(0.95, 0.95, 0.95, 0.4), 8, 2.0, 0.4, 0.5, 0.04)
	camp_kettle_smoke.position = Vector3(9.9, 0.95, -3.0)
	mill.add_child(camp_kettle_smoke)
	_camp_signs.call_deferred()
	_build_amboss.call_deferred()


func _camp_signs() -> void:  # Update 132: die Namensschilder stehen jetzt an der Straße (schilder.gd), hier bleibt nur der Rauch
	var st: Node3D = station_nodes.get("schmiede")
	if st:  # Rauch aus dem Schornstein
		var smoke := Rauch.neu(Color(0.7, 0.69, 0.68, 0.6), 14, 4.5, 1.5, 0.9, 0.12)
		smoke.position = Vector3(-3, 6.6, -1.5)
		st.add_child(smoke)


func _camp2_tick(delta: float) -> void:
	if not in_game or DisplayServer.get_name() == "headless":
		return
	var t := Time.get_ticks_msec() / 1000.0
	for g in get_tree().get_nodes_in_group("camp_gates"):  # Tore gehen auf, wenn jemand davor steht
		var open := false
		for p in players_node.get_children():
			if _flat(p.global_position).distance_to(_flat(g.global_position)) < 4.0:
				open = true
				break
		var a: float = g.get_meta("open", 0.0)
		a = move_toward(a, 1.45 if open else 0.0, delta * 2.5)
		g.set_meta("open", a)
		g.get_child(1).rotation.y = a
		g.get_child(2).rotation.y = -a
	for w in get_tree().get_nodes_in_group("camp_sway"):
		w.rotation.x = sin(t * 2.1 + w.get_instance_id() % 7) * 0.12
	for b in bell_swing.keys():
		bell_swing[b] -= delta
		if not is_instance_valid(b) or bell_swing[b] <= 0.0:
			bell_swing.erase(b)
			continue
		b.rotation.x = sin(bell_swing[b] * 14.0) * 0.5 * bell_swing[b] / 2.5
	_cats_tick(delta)
	camp2_acc -= delta
	if camp2_acc > 0.0:
		return
	camp2_acc = 2.0
	_update_counters()
	_update_growth()


func _team_trees() -> int:
	var n := 0
	for k in stats:
		n += int(stats[k].get("baeume", 0))
	return n


func _update_counters() -> void:
	var trees := _team_trees()
	var rek: Array = prog.get("rek", {}).get("combo", [0, ""])
	var txt := "UNSER TEAM\n%s Bäume gefällt\n%s Geld verdient\nBeste Combo: %d" % [fmt(trees), fmt(float(prog.get("earned", 0.0))), int(rek[0])]
	if txt != counter_cache:
		counter_cache = txt
		for c in get_tree().get_nodes_in_group("camp_counters"):
			c.get_meta("counter").text = txt
	var notches := mini(trees / 100, 60)
	for k in get_tree().get_nodes_in_group("camp_kerben"):
		if int(k.get_meta("kerben")) != notches:
			_carve(k, notches)


## Kerben: Fuenfer-Buendel (4 Striche + 1 quer) rund um den Pfosten
func _carve(post: Node3D, n: int) -> void:
	post.set_meta("kerben", n)
	for c in post.get_children():
		if c.has_meta("kerbe"):
			c.queue_free()
	var dark := Color(0.28, 0.16, 0.07)
	for i in n:
		var bundle := i / 5
		var j := i % 5
		var ang := float(bundle % 6) * TAU / 6.0
		var h := 0.5 + float(bundle / 6) * 0.2
		var out := Vector3(sin(ang), 0, cos(ang))
		var side := Vector3(cos(ang), 0, -sin(ang))
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.025, 0.16, 0.02)
		m.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = dark
		m.material_override = mat
		m.set_meta("kerbe", true)
		m.position = out * 0.285 + Vector3(0, h, 0) + side * (-0.06 + 0.03 * mini(j, 3))
		m.rotation.y = ang
		if j == 4:
			m.position = out * 0.29 + Vector3(0, h, 0) + side * -0.015
			m.rotation = Vector3(0, ang, 1.1)
			m.scale = Vector3(1, 1.25, 1)
		post.add_child(m)


## Gebaeude wachsen sichtbar mit: Stammstapel am Saegewerk, Saecke am Laden, Barren an der Schmiede
func _update_growth() -> void:
	var want := {"muehle": mini(mill_level / 3, 8), "rucksack": mini(bag_level / 3, 6), "schmiede": mini(tool_level / 3, 6)}
	for key in want:
		if int(growth_cache.get(key, -1)) == int(want[key]):
			continue
		growth_cache[key] = want[key]
		var st: Node3D = station_nodes.get(key)
		if st == null:
			continue
		var old := st.get_node_or_null("Wachstum")
		if old:
			old.queue_free()
		var g := Node3D.new()
		g.name = "Wachstum"
		st.add_child(g)
		for i in int(want[key]):
			var m := MeshInstance3D.new()
			match key:
				"muehle":  # Stammstapel hinter dem Saegewerk, Pyramide
					m.mesh = log_mesh
					m.material_override = log_mat
					var row := i / 3
					m.rotation = Vector3(0, 0, PI / 2)
					m.position = Vector3(-7.5 + row * 0.25, 0.26 + row * 0.45, 2.0 + (i % 3) * 0.52 + row * 0.26)
					m.scale = Vector3(1, 1.5, 1)
				"rucksack":
					m.mesh = _sphere(0.45, 0.6)
					m.material_override = _plain_mat(Color(0.6, 0.45, 0.25).darkened(0.1 * (i % 3)))
					m.position = Vector3(-3.0 + i * 0.7, 0.35, 2.6)
				"schmiede":
					var bm := BoxMesh.new()
					bm.size = Vector3(0.5, 0.18, 0.22)
					m.mesh = bm
					m.material_override = _plain_mat([Color(0.6, 0.6, 0.65), Color(0.85, 0.6, 0.3), Color(1, 0.8, 0.2)][mini(i / 2, 2)])
					m.position = Vector3(1.0 + (i % 3) * 0.55, 0.85 + (i / 3) * 0.19, 2.5)
			g.add_child(m)


func _plain_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


# ---- Essensglocke

var bell_swing := {}


@rpc("any_peer", "call_local", "reliable")
func req_bell(id: int) -> void:
	if not multiplayer.is_server() or not pieces.has(id) or int(pieces[id].type) != GLOCKE_T:
		return
	var now := Time.get_ticks_msec()
	if now - int(pieces[id].get("rung", 0)) < 8000:
		return
	pieces[id]["rung"] = now
	bell_fx.rpc(id, _pname(_sender()))


@rpc("authority", "call_local", "reliable")
func bell_fx(id: int, who: String) -> void:
	if not pieces.has(id):
		return
	var n: Node3D = pieces[id].node
	var b: Node3D = n.get_meta("bell") if n.has_meta("bell") else null
	if b:
		bell_swing[b] = 2.5
	for k in 4:
		get_tree().create_timer(k * 0.45).timeout.connect(func(): play_sfx("bell", n.global_position + Vector3(0, 2.5, 0), 4.0, 1.0 if k % 2 == 0 else 0.84))
	notify_local("%s läutet die Essensglocke: alle ins Camp!" % who)
	var l := Label3D.new()
	l.text = "DING DONG!"
	l.font = font_bold
	l.font_size = 90
	l.modulate = Color(1, 0.85, 0.3)
	l.outline_size = 14
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = n.global_position + Vector3(0, 5.0, 0)
	add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(6.0)
	tw.tween_callback(l.queue_free)


# ---- Briefkasten: jeden Tag ein neuer Brief (Fritz, Lumi, die Affen ...) mit euren Zahlen

const LETTERS := [
	["Fritz", "Lieber Holzfäller,\nich habe ein neues Lied gelernt. Naja, fast. Komm vorbei und wünsch dir was!\nIhr habt schon %s Bäume gefällt. Das hört man bis zu meinem Ast.\nDein Fritz"],
	["Lumi", "Hallo du!\nIch flieg jeden Tag über euer Camp. Es wird immer größer!\n%s Bäume, ich hab mitgezählt. Hau auf die weiche Stelle in der Rinde, dann geht es schneller.\nLumi"],
	["Die Affen", "AN DIE HOLZ-LEUTE.\nWIR HABEN EUCH BEOBACHTET. %s BÄUME?! RESPEKT.\nWIR KLAUEN TROTZDEM WEITER.\nGez. Zacke und die Bande"],
	["Das Sägewerk", "Rechnung Nr. 4711\nGesägte Bäume bisher: %s\nZu zahlen: nichts. Weitermachen.\nMit freundlichen Sägespänen"],
	["Paco", "SQUAAAK! Paco hier.\n%s Bäume! Paco will Kekse.\nPaco hat das Wort KEKS gelernt. KEKS. KEKS.\nPaco"],
	["Oma Holzfäller", "Mein lieber Schatz,\nzieh dich warm an im Dschungel. Und iss genug Melonen!\n%s Bäume sagt man mir. Ich bin so stolz.\nDeine Oma"],
]


func _fill_brief() -> void:
	var day := echter_tag()
	var l: Array = LETTERS[day % LETTERS.size()]
	overlay_title.text = "POST"
	guistil.kachel(overlay_body, "f_brief", guistil.GOLD, "Von: " + String(l[0]), "[font_size=21]%s[/font_size]" % (String(l[1]) % fmt(_team_trees())), [])
	guistil.hinweis(overlay_body, "Um Mitternacht (echte Uhr) bringt der Tukan einen neuen Brief.")


# ---- Camp-Katze: schlaeft im Korb, streunt herum, laesst sich streicheln

const CAT_NAMES := ["Mieze", "Krümel", "Tiger", "Späne", "Brummi", "Muffin"]


func _spawn_cat(korb: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var c := MeshInstance3D.new()
	c.mesh = glb_mesh("res://models/camp2.glb", "Katze")
	add_child.call_deferred(c)
	var home := korb
	cats.append({"node": c, "home": home, "state": "schlafen", "t": randf_range(5, 20), "target": Vector3.ZERO, "name": CAT_NAMES[cats.size() % CAT_NAMES.size()], "pet": 0.0})


func _cats_tick(delta: float) -> void:
	for c in cats.duplicate():
		var n: Node3D = c.node
		if not is_instance_valid(c.home) or not c.home.is_inside_tree():
			if is_instance_valid(n):
				n.queue_free()
			cats.erase(c)
			continue
		if not n.is_inside_tree():
			continue
		var home: Vector3 = c.home.global_position
		c.t -= delta
		c.pet = maxf(0.0, c.pet - delta)
		match c.state:
			"schlafen":  # eingerollt im Korb, atmet
				n.global_position = home + Vector3(0, 0.22, 0)
				n.scale = Vector3(1.15, 0.62 + sin(Time.get_ticks_msec() * 0.003) * 0.03, 1.0)
				if c.t <= 0.0 and not is_night():
					c.state = "laufen"
					c.target = home + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))
					c.t = 12.0
			"laufen":
				n.scale = Vector3.ONE
				var to: Vector3 = c.target - n.global_position
				to.y = 0
				if to.length() < 0.3 or c.t <= 0.0:
					c.state = "sitzen" if randf() < 0.6 else "laufen"
					c.target = (home if randf() < 0.3 else home + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)))
					c.t = randf_range(4, 9)
					if c.state == "laufen" and randf() < 0.35:
						c.state = "heim"
				else:
					n.global_position += to.normalized() * delta * 1.6
					n.global_position.y = absf(sin(Time.get_ticks_msec() * 0.012)) * 0.04
					n.rotation.y = atan2(-to.x, -to.z)  # Katze schaut nach +Y in Blender = -Z in Godot
			"heim":
				var to2: Vector3 = home - n.global_position
				to2.y = 0
				if to2.length() < 0.3:
					c.state = "schlafen"
					c.t = randf_range(20, 50)
				else:
					n.global_position += to2.normalized() * delta * 1.6
					n.rotation.y = atan2(-to2.x, -to2.z)
			"sitzen":
				n.scale = Vector3(1, 0.95, 1)
				n.rotation.y += sin(Time.get_ticks_msec() * 0.001) * delta * 0.3
				if c.t <= 0.0:
					c.state = "laufen" if not is_night() else "heim"
					c.t = 12.0
		if c.pet > 0.0:
			n.scale = n.scale * (1.0 + sin(c.pet * 20.0) * 0.03)


func _pet_cat(c: Dictionary) -> void:
	if not is_instance_valid(c.node):
		return
	c.pet = 2.0
	if c.state == "laufen":
		c.state = "sitzen"
		c.t = 6.0
	play_sfx("schnurr", c.node.global_position, 2.0, randf_range(0.9, 1.1))
	float_text(c.node.global_position + Vector3(0, 1.0, 0), ["<3", "Schnurr...", "Miau!", "<3 <3"][randi() % 4], Color(1, 0.5, 0.65), 56)


# ---------------------------------------------------------------- Update 35: Rollen & Helfer
# Rollen leveln von selbst durchs Tun (jeder seinen Weg). Helfer haben Namen, Level, Laune und Aufgaben,
# wohnen im Helfer-Dorf und machen nachts Feierabend am Feuer. Helfer bleiben ein kleiner Nebenbonus.

## [Schluessel, Name, wofuer es XP gibt, Bonus pro Stufe, Icon]
const ROLES := [
	["faeller", "Fäller", "für jeden gefällten Baum", "+1 % Schaden", "tool2"],
	["traeger", "Träger", "für jeden verkauften Stamm", "+1 % schneller laufen", "st_rucksack"],
	["angler", "Angler", "für jeden Fang", "+3 % Geld beim Angeln", "item_fisch"],
	["koehler", "Köhler", "für jede Holzkohle", "+1 Kohle je 5 Stufen", "item_kohle"],  # Update 113
]
const ROLE_MAX := 25
const HW_LVL_MAX := 10  # Helfer-Plan: eine Stufe, Level 1 bis 10, jedes Level 5 % schneller
const HW_COLLECT := 0.25       # Helfer bringen liegengebliebene Staemme fuer halben Preis weg
const DORF := [
	{"name": "Zelte", "model": "Zelt", "price": 2500.0, "desc": "Laune kommt am Feuer doppelt so schnell zurück"},
	{"name": "Holzhütten", "model": "Huette", "price": 60000.0, "desc": "Laune kommt dreimal so schnell zurück"},
	{"name": "Häuschen", "model": "Haeuschen", "price": 900000.0, "desc": "Laune kommt viermal so schnell zurück"},
]
var role_sync_acc := 0.0
var dorf_key := ""
var dorf_nodes: Array = []
var hw_label_acc := 0.0
var feierabend_said := false


func role_lvl(peer: int, k: String) -> int:
	return mini(ROLE_MAX, int(sqrt(_role_xp_of(peer, k) / 4.0)))


func _role_xp_of(peer: int, k: String) -> float:
	return float(prog.get("rol", {}).get(_pname(peer), {}).get(k, 0.0))


## XP, die zur naechsten Stufe noch fehlt
func role_next(peer: int, k: String) -> Array:
	var l := role_lvl(peer, k)
	var lo := 4.0 * l * l
	var hi := 4.0 * (l + 1) * (l + 1)
	return [_role_xp_of(peer, k) - lo, hi - lo]


## Host: Rolle sammelt XP. Bei neuer Stufe gibt es eine Meldung fuer den Spieler.
func _role_xp(peer: int, k: String, amount: float) -> void:
	if not multiplayer.is_server() or peer <= 0 or prog.is_empty() or _player(peer) == null:
		return
	var before := role_lvl(peer, k)
	var all: Dictionary = prog.get("rol", {})
	var mine: Dictionary = all.get(_pname(peer), {})
	mine[k] = float(mine.get(k, 0.0)) + amount
	all[_pname(peer)] = mine
	prog.rol = all
	var after := role_lvl(peer, k)
	if after > before:
		for d in ROLES:
			if d[0] == k:
				_tell(peer, "ROLLE %s: Stufe %d!  %s" % [str(d[1]).to_upper(), after, d[3]])
		sync_prog.rpc(prog)
	else:
		role_sync_acc = maxf(role_sync_acc, 0.01)  # spaeter gesammelt abgleichen
	if zunft:
		zunft.rolle_tat(peer, k, amount)  # Update 113: Karriere-Stufen und Tagesaufgaben


## Hauptrolle = hoechste Stufe, wird als Titel gezeigt
func main_role(peer: int) -> String:
	var best := ""
	var bl := 0
	for d in ROLES:
		var l := role_lvl(peer, d[0])
		if l > bl:
			bl = l
			best = "%s %d" % [d[1], l]
	return best


func dorf_lvl() -> int:
	return int(prog.get("dorf", 0))


func dorf_price() -> float:
	return preis_heute(DORF[mini(dorf_lvl(), DORF.size() - 1)].price)


## Host: Helfer-Daten (Name, XP, Laune, Aufgabe) pro sichtbarem Helfer
func _hw_ensure(n: int) -> void:
	if not prog.has("hw"):
		prog.hw = []
	var hw: Array = prog.hw
	while hw.size() < n:
		hw.append({"n": HELFER_NAMEN[(hw.size() * 5 + randi() % 5) % HELFER_NAMEN.size()], "xp": 0.0, "mood": 100.0, "task": "faellen", "k": 0})
		role_sync_acc = 0.01
	for h in hw:  # Update 54: jeder Helfer hat eine Eigenschaft (alte Spielstaende bekommen eine)
		if not h.has("tr"):
			h.tr = HW_TRAITS.keys()[randi() % HW_TRAITS.size()]


func hw_lvl(hw: Dictionary) -> int:
	return clampi(1 + int(sqrt(float(hw.get("xp", 0.0)) / 4.0)), 1, HW_LVL_MAX)


## Erfahrung, die für Level l nötig ist (Umkehrung von hw_lvl)
func hw_xp_fuer(l: int) -> float:
	return 4.0 * float((l - 1) * (l - 1))


func hw_speed(hw: Dictionary) -> float:
	var tr := {"flink": 1.3, "traeumer": 0.85}
	return (1.0 + 0.05 * (hw_lvl(hw) - 1)) * (0.5 + 0.5 * float(hw.get("mood", 100.0)) / 100.0) * float(tr.get(str(hw.get("tr", "")), 1.0)) * (1.0 + 0.05 * mini(5, tal("helfer"))) * (funktionen.team.helfer.fleiss(hw) if funktionen else 1.0)


## Was macht der Helfer? "pause" (am Feuer), ein Beruf (Sitz an einem Arbeitsort), "faeller" (Posten im Wald) oder "" (noch keine Arbeit)
func hw_job(hw: Dictionary) -> String:
	if str(hw.get("task", "")) == "pause":
		return "pause"
	var b: String = berufe.beruf(hw) if berufe else ""
	if b != "" and b != "faeller":
		return b
	return "faeller" if _hw_post(hw) != Vector3.INF else ""


func _hw_wants_rest(hw: Dictionary) -> bool:
	if str(hw.task) == "pause" or helfer_nacht():  # Helfer-Plan: nachts schlafen alle am Feuer
		return true
	var m := float(hw.mood)
	if m < 15.0:
		hw.tired = true
	elif m >= 80.0:
		hw.erase("tired")
	return hw.get("tired", false)


func _hw_work(k: int, hw: Dictionary) -> void:
	var before := hw_lvl(hw)
	hw.xp = float(hw.xp) + 1.0
	hw.mood = maxf(0.0, float(hw.mood) - (1.5 if str(hw.get("tr", "")) == "fleissig" else 3.0) * (1.0 - 0.1 * mini(5, tal("offline"))) * (1.0 - 0.04 * u("laune")))
	if hw_lvl(hw) > before:
		notify.rpc("%s ist jetzt Level %d und arbeitet etwas schneller." % [hw.n, hw_lvl(hw)])
	role_sync_acc = maxf(role_sync_acc, 0.01)


## Platz am Lagerfeuer (Kreis um das Feuer)
func _hw_seat(k: int) -> Vector3:
	var a := 0.6 + k * TAU / WORKER_MAX
	return _flat(FIRE_POS) + Vector3(cos(a), 0, sin(a)) * 3.3


## Naechster Holz-Stamm am Boden in Lager-Naehe
func _worker_find_drop(near: Vector3) -> int:
	var best := -1
	var bd := 45.0
	var taken := {}
	for w in workers:
		taken[int(w.get("drop", -1))] = true
	for id in drops.keys():
		if drops[id].type != "holz" or taken.has(int(id)):
			continue
		var d: float = _flat(drops[id].node.position).distance_to(_flat(near))
		if d < bd and _flat(drops[id].node.position).distance_to(_flat(SPAWN)) < ZR[0] + 36.0:
			bd = d
			best = int(id)
	return best


func _hw_mood_word(m: float) -> String:
	if m >= 75.0:
		return "fröhlich"
	if m >= 40.0:
		return "zufrieden"
	if m >= 15.0:
		return "müde"
	return "grummelig"


func _hw_label(i: int, kind: int) -> String:
	var hw: Array = prog.get("hw", [])
	if i >= hw.size():
		return "%s\n%s" % [helfer_name(i * 5 + kind), HELPERS[kind].name]
	var tut: String = {6: "Sammelt dein Holz ein", 7: "Bringt Holz weg", 9: "Hackt am markierten Baum"}.get(int(worker_vis[i].get("state", 0)) if i < worker_vis.size() else 0, "")
	return "%s\nLevel %d · %s\n%s" % [hw[i].n, hw_lvl(hw[i]), HW_TRAITS.get(str(hw[i].get("tr", "")), {"name": "?"}).name, tut if tut != "" else hw_job_text(hw[i])]  # Laune steht im Gesicht


## Kurzer Text für die Arbeit eines Helfers (Schild, Crew-Fenster)
func hw_job_text(hw: Dictionary) -> String:
	if hw.has("exp"):
		return "auf Erkundung"
	var j := hw_job(hw)
	match j:
		"pause":
			return "Pause am Feuer"
		"faeller":
			var pp := _hw_post(hw)
			if _worker_find_tree_r(pp, POST_R) < 0:
				return "Fäller: hier stehen keine Bäume mehr, trag ihn weiter"
			return "Fäller im Wald (Zone %d)" % zone_at(pp)
		"":
			return "Noch keine Arbeit"
	return "%s (%s)" % [berufe.name_von(j), berufe.INFO[j].ort]


func _rollen_tick(delta: float) -> void:
	if not in_game:
		return
	if multiplayer.is_server():
		if role_sync_acc > 0.0:
			role_sync_acc += delta
			if role_sync_acc > 6.0:
				role_sync_acc = 0.0
				sync_prog.rpc(prog)
		if helfer_nacht() and not workers.is_empty():
			if not feierabend_said:
				feierabend_said = true
				notify.rpc("Feierabend! Die Helfer sitzen jetzt am Lagerfeuer.")
		else:
			feierabend_said = false
	hw_label_acc -= delta
	if hw_label_acc > 0.0:
		return
	hw_label_acc = 1.0
	for i in worker_vis.size():
		if worker_vis[i].has("lb"):
			worker_vis[i].lb.text = _hw_label(i, int(worker_vis[i].kind))
	_dorf_visual()


## Helfer-Dorf: hinter der Helfer-Huette eine Unterkunft pro Helfer (Zelt -> Huette -> Haeuschen)
func _dorf_visual() -> void:
	var n := mini(prog.get("hw", []).size(), WORKER_MAX)
	var lvl := dorf_lvl()
	var key := "%d_%d" % [n, lvl]
	if key == dorf_key:
		return
	dorf_key = key
	for d in dorf_nodes:
		d.queue_free()
	dorf_nodes.clear()
	if lvl <= 0 or n <= 0:
		return
	var hp: Vector3 = _flat(station_pos.get("huette", CENTER))
	var away := (hp - _flat(SPAWN)).normalized()
	var mesh := glb_mesh("res://models/helferdorf.glb", DORF[mini(lvl, DORF.size()) - 1].model)
	var spots := _dorf_spots(hp, away, n + 1)
	var bank_at: Vector3 = spots.pop_back() if spots.size() > n else hp + away * 6.5
	for sp in spots:
		var dir: Vector3 = (sp - hp).normalized()
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		add_child(mi)
		mi.global_position = sp
		mi.rotation.y = atan2(-dir.x, -dir.z)  # Tuer schaut zur Huette
		dorf_nodes.append(mi)
	var bank := MeshInstance3D.new()
	bank.mesh = glb_mesh("res://models/helferdorf.glb", "Bank")
	add_child(bank)
	bank.global_position = bank_at
	bank.rotation.y = atan2(away.x, away.z) + PI / 2
	dorf_nodes.append(bank)


## Freie Plaetze rund um die Huette: kein Baum, keine Station, nicht mitten im Lager
func _dorf_spots(hp: Vector3, away: Vector3, n: int) -> Array:
	var out := []
	for r in [9.0, 12.5, 16.0, 19.5, 23.0, 26.5, 30.0, 34.0, 38.0]:  # Update 132: das Camp hat Straßen, also weiter suchen
		for j in 64:
			var a := (j / 2) * 0.1 * (1 if j % 2 == 0 else -1)
			var sp: Vector3 = hp + away.rotated(Vector3.UP, a) * float(r)
			if out.size() >= n:
				return out
			if _dorf_free(sp, out):
				out.append(sp)
	return out


func _dorf_free(sp: Vector3, taken: Array) -> bool:
	if LP.auf_strasse(sp, 2.6) or lplan.flaeche(sp, "", 2.8) != "" or LP.schild_nah(sp, 3.5):  # Update 132
		return false
	if helfer2 and helfer2.node and sp.distance_to(_flat(helfer2.node.global_transform * Vector3(1.2, 0, 0))) < 5.5:  # Update 106: Werkplatz
		return false
	for o in taken:
		if sp.distance_to(o) < 4.2:
			return false
	for k in station_pos:
		if sp.distance_to(_flat(station_pos[k])) < 6.0:
			return false
	var c := Vector2i(floori(sp.x / CHUNK), floori(sp.z / CHUNK))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for i in chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if t_state[i] == 0 and Vector2(t_pos[i].x - sp.x, t_pos[i].y - sp.z).length() < tree_r(i) + 2.6:
					return false
	return true


## Overlay Helfer-Markt: Helfer-Dorf und die Crew (nur anschauen; Arbeit gibt man durch Hintragen)
func _fill_helfer_team() -> void:
	if dorf_lvl() < DORF.size():
		var d: Dictionary = DORF[dorf_lvl()]
		_shop_row("Helfer-Dorf: %s" % d.name, "%s. Gute Laune macht Helfer schneller." % d.desc, dorf_price(), "dorf")
	else:
		guistil.kachel(overlay_body, "st_huette", guistil.GOLD, "Das Helfer-Dorf ist fertig", "Alle wohnen in Häuschen!", [], "card_max")
	var hw: Array = prog.get("hw", [])
	if hw.is_empty():
		guistil.kachel(overlay_body, "f_sprechen", guistil.GOLD, "Noch keine Helfer", "Am Lagerfeuer warten Bewerber an der Bank. Geh hin und drück [E].", [], "card_off")
		return
	guistil.leiste(overlay_body, "Deine Helfer")
	var ra: GridContainer = guistil.raster(overlay_body)
	for k in mini(hw.size(), WORKER_MAX):
		var h: Dictionary = hw[k]
		var trd: Dictionary = HW_TRAITS.get(str(h.get("tr", "")), {"name": "?", "desc": ""})
		var job := hw_job_text(h)
		var c: PanelContainer = guistil.kachel(ra, "helfer%d" % clampi(int(h.get("k", 0)), 0, HELPERS.size() - 1), Color(0.6, 0.85, 0.5), "%s  ·  Level %d / %d" % [h.n, hw_lvl(h), HW_LVL_MAX],
			"Arbeit: %s\n%s: %s" % [("[color=#9a3b1e][b]%s[/b][/color]" if job == "Noch keine Arbeit" else "[b]%s[/b]") % job, trd.name, trd.desc], [])
		guistil.balken(guistil.spalte(c), float(h.mood), 100.0, "Laune", Color(0.45, 0.72, 0.25) if float(h.mood) >= 40.0 else Color(0.95, 0.68, 0.22))
	guistil.hinweis(overlay_body, "Arbeit geben: Helfer mit [E] hochheben, zum Arbeitsort tragen, mit [E] absetzen.")
	guistil.hinweis(overlay_body, "Entlassen: zur Bank am Lagerfeuer tragen und [E] drücken.")


# ---------------------------------------------------------------- Update 36: Werkzeuge & Waffen
# Runen-Amboss an der Schmiede (Verzauberungen fuers ganze Team, ab Zone 3) und Axt werfen [X] ab Zone 2.

const RUNES := {
	"blitz": {"name": "Blitz-Rune", "desc": "%d %% Chance: ein Blitz springt auf den nächsten Baum", "per": 6, "color": Color(1.0, 0.85, 0.2)},
	"gier": {"name": "Gier-Rune", "desc": "%d %% Chance auf einen Extra-Stamm", "per": 5, "color": Color(0.35, 1.0, 0.35)},
	"wind": {"name": "Wind-Rune", "desc": "%d %% schneller hacken", "per": 5, "color": Color(0.4, 0.9, 1.0)},
	"schatz": {"name": "Schatz-Rune", "desc": "%d.%d %% Chance: Juwel oder Harz im Baum", "per": 12, "color": Color(0.85, 0.45, 1.0)},
}
const RUNE_MAX := 3
const RUNE_ZONE := 4
const RUNE_HARZ := [2, 5, 10]
const RUNE_JUWEL := [0, 1, 3]
const THROW_ZONE := 6
const THROW_CD := 6.0
const THROW_RANGE := 24.0
const THROW_MULT := 2.0
var throw_ready_ms := 0
var throw_srv := {}
var rune_mats := {}
var amboss: Node3D


func rune_lvl(k: String) -> int:
	return int(prog.get("rune", {}).get(k, 0))


func rune_price(k: String) -> float:
	return zone_price(maxi(unlocked_zone, RUNE_ZONE)) * [0.25, 0.8, 2.0][mini(rune_lvl(k), RUNE_MAX - 1)]


func rune_text(k: String, lvl: int) -> String:
	var r: Dictionary = RUNES[k]
	var v: int = int(r.per) * lvl
	return r.desc % [v / 10, v % 10] if k == "schatz" else r.desc % v


## Hoechste Rune bestimmt die Leuchtfarbe des Werkzeugs
func rune_glow() -> String:
	var ks := []
	for k in RUNES:
		if rune_lvl(k) > 0:
			ks.append(k)
	return ",".join(ks)


## Update 98 (Adrian: "die runen so wie juwelen auf der waffe, die zeichen zeigen und leuchten"):
## Runen sitzen als Steine in Messing-Fassungen auf beiden Seiten des Axtkopfs. Pro Rune ein Platz (Reihenfolge RUNES),
## fehlende Runen = leere Fassung. Das Zeichen auf dem Stein leuchtet in der Farbe der Rune. Modelle: art/runenjuwel.py.
var _rune_spot_cache := {}


## Plätze am Kopf eines Werkzeugs: [Punkt auf der flachen Seite (+X), Stein-Radius]. Klinge zeigt nach -Z.
func rune_spots(m: Mesh) -> Array:
	if m == null:
		return []
	if _rune_spot_cache.has(m):
		return _rune_spot_cache[m]
	var pts := PackedVector3Array()
	for si in m.get_surface_count():
		for p in m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
			if p.z < -0.07:
				pts.append(p)
	var out := []
	if not pts.is_empty():
		var ymin := INF
		var ymax := -INF
		var zmin := INF
		for p in pts:
			ymin = minf(ymin, p.y)
			ymax = maxf(ymax, p.y)
			zmin = minf(zmin, p.z)
		var zc := -0.07 - minf(0.09, (-0.07 - zmin) * 0.3)
		var sp := clampf((ymax - ymin) / 5.5, 0.05, 0.08)
		for i in RUNES.size():
			var y := (ymin + ymax) * 0.5 + (1.5 - i) * sp
			var sx := 0.0
			for p in pts:
				if absf(p.y - y) < sp * 0.6 and absf(p.z - zc) < 0.05:
					sx = maxf(sx, absf(p.x))
			out.append([Vector3(sx if sx > 0.0 else 0.03, y, zc), sp * 0.36])
	_rune_spot_cache[m] = out
	return out


## Update 101: Reihenfolge der Steine, selbst umgesteckt (cfg "rune_ord"), sonst RUNES-Reihenfolge
## peer: Reihenfolge dieses Mitspielers, 0 = meine
func rune_reihe(peer := 0) -> Array:
	var r: Array = cfg.get("rune_ord", []) if peer in [0, _my_id()] else juwelen.reihen.get(peer, [])
	var keys := RUNES.keys()
	if r.size() != keys.size():
		return keys
	for k in keys:
		if not r.has(k):
			return keys
	return r.duplicate()


## Steine an ein Werkzeug setzen. mats: Material-Ablage des Besitzers (damit seine Steine beim Hacken allein aufleuchten).
func rune_sockel(t: MeshInstance3D, ks: String, mats: Dictionary, peer := 0) -> void:
	var alt := t.get_node_or_null("Runen")
	if alt:
		alt.free()
	if ks == "" or DisplayServer.get_name() == "headless":
		return
	var hat := ks.split(",")
	var g := Node3D.new()
	g.name = "Runen"
	t.add_child(g)
	var spots := rune_spots(t.mesh)
	var keys := rune_reihe(peer)
	for i in mini(keys.size(), spots.size()):
		for seite in [1.0, -1.0]:
			var n := Node3D.new()
			n.position = Vector3(spots[i][0].x * seite, spots[i][0].y, spots[i][0].z)
			n.scale = Vector3.ONE * float(spots[i][1])
			if seite < 0.0:
				n.rotation.y = PI
			g.add_child(n)
			var f := MeshInstance3D.new()
			f.mesh = glb_mesh("res://models/runenjuwel.glb", "Fassung")
			n.add_child(f)
			var k: String = keys[i]
			if not hat.has(k):
				continue
			if not mats.has(k):
				var c: Color = RUNES[k].color
				var gm := StandardMaterial3D.new()
				gm.albedo_color = c.darkened(0.5)
				gm.metallic = 0.2
				gm.roughness = 0.15
				gm.emission_enabled = true
				gm.emission = c
				gm.emission_energy_multiplier = 0.5
				var zm := StandardMaterial3D.new()
				zm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				zm.albedo_color = c.lerp(Color.WHITE, 0.55)
				mats[k] = [gm, zm]
			var j := MeshInstance3D.new()
			j.mesh = glb_mesh("res://models/runenjuwel.glb", "Juwel")
			j.material_override = mats[k][0]
			n.add_child(j)
			var z := MeshInstance3D.new()
			z.mesh = glb_mesh("res://models/runenjuwel.glb", "Glyph_" + k)
			z.material_override = mats[k][1]
			n.add_child(z)


## Leuchten: ruhig atmen, beim Hacken (ladung 1) hell. Höhere Runen-Stufe = heller.
func rune_leuchten(mats: Dictionary, ladung: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for k in mats:
		var i := RUNES.keys().find(k)
		var atem := 0.5 + 0.5 * sin(t * 2.2 + i * 1.3)
		mats[k][0].emission_energy_multiplier = 0.25 + 0.15 * rune_lvl(k) + atem * 0.25 + ladung * 1.8
		mats[k][1].albedo_color = (RUNES[k].color as Color).lerp(Color.WHITE, 0.15 + 0.25 * atem + 0.45 * ladung) * (1.4 + 0.6 * ladung)


@rpc("any_peer", "call_local", "reliable")
func req_rune(k: String) -> void:
	if not multiplayer.is_server() or not RUNES.has(k) or unlocked_zone < RUNE_ZONE or rune_lvl(k) >= RUNE_MAX:
		return
	var sender := _sender()
	var l := rune_lvl(k)
	var price := rune_price(k)
	if money < price:
		_tell(sender, geld_fehlt(price))
		return
	if hat(sender, "harz") < RUNE_HARZ[l] or hat(sender, "juwel") < RUNE_JUWEL[l]:
		_tell(sender, "Dir fehlen Zutaten: %d Harz%s." % [RUNE_HARZ[l], (" und %d Juwelen" % RUNE_JUWEL[l]) if RUNE_JUWEL[l] > 0 else ""])
		return
	money -= price
	nimm(sender, "harz", RUNE_HARZ[l])  # Update 104: fehlt was, kommt es aus dem Rohstoff-Regal
	if RUNE_JUWEL[l] > 0:
		nimm(sender, "juwel", RUNE_JUWEL[l])
	_send_inv(sender)
	var all: Dictionary = prog.get("rune", {})
	all[k] = l + 1
	prog.rune = all
	sync_prog.rpc(prog)
	_send_team(0, "%s hat die %s auf Stufe %d geschmiedet! %s" % [_pname(sender), RUNES[k].name, l + 1, rune_text(k, l + 1)])
	buy_fx.rpc("rune")
	rune_fx.rpc(k)
	craft_anim.rpc_id(sender, "Tool%d" % tool_m(tool_tier()), "%s Stufe %d" % [RUNES[k].name, l + 1], "schmieden")


@rpc("authority", "call_local", "reliable")
func rune_fx(k: String) -> void:
	if not is_instance_valid(amboss) or DisplayServer.get_name() == "headless":
		return
	var p := amboss.global_position + Vector3(0, 1.4, 0)
	chips(p, RUNES[k].color, 30)
	float_text(p + Vector3(0, 0.8, 0), RUNES[k].name.to_upper() + "!", RUNES[k].color, 80)
	play_sfx("z_kling", p, 0.0, 0.8)
	notify_local("Neuer Stein in deiner Axt! Mit [K] kannst du die Steine umstecken.")  # Update 101


## Host: Blitz springt vom getroffenen Baum auf den naechsten
func _rune_blitz(sender: int, idx: int, dmg: float) -> void:
	if rune_lvl("blitz") <= 0 or randf() >= 0.01 * int(RUNES.blitz.per) * rune_lvl("blitz"):
		return
	var from := tree_pos(idx)
	var best := -1
	var bd := 1e9
	for j in _trees_near(from, 9.0):
		var d := from.distance_to(tree_pos(j))
		if j != idx and d < bd:
			bd = d
			best = j
	if best < 0:
		return
	_damage_tree(sender, best, dmg, from)
	blitz_fx.rpc(from + Vector3(0, 2.2, 0), tree_pos(best) + Vector3(0, 1.6, 0))


@rpc("authority", "call_local", "unreliable")
func blitz_fx(a: Vector3, b: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or local_player == null or local_player.global_position.distance_to(a) > 60.0:
		return
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := a
	var steps := 7
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var pt := a.lerp(b, t) + (Vector3(randf_range(-0.6, 0.6), randf_range(-0.5, 0.5), randf_range(-0.6, 0.6)) if i < steps else Vector3.ZERO)
		var side := (pt - prev).cross(Vector3.UP).normalized() * 0.09
		for v in [prev - side, prev + side, pt + side, prev - side, pt + side, pt - side]:
			im.surface_add_vertex(v)
		prev = pt
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.95, 0.5)
	mi.material_override = m
	add_child(mi)
	chips(b, Color(1, 0.9, 0.3), 14)
	play_sfx("donner", b, -8.0, 1.3)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color", Color(1, 1, 1, 0), 0.35)
	tw.tween_callback(mi.queue_free)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


## Bild: freie Sicht vom Spieler (11 m davor) auf den Baum, damit Wurf/Blitz zu sehen sind
func _shot_clear(i: int, cf: Vector3) -> bool:
	var tp := tree_pos(i)
	for k in 5:
		var pt := tp - cf * (2.5 + k * 2.6)
		for j in _trees_near(pt, 1.6):
			if j != i:
				return false
	var near := 0
	for j in _trees_near(tp, 8.0):
		near += 1
	return near >= 2


## Overlay Schmiede: Runen-Amboss
func _fill_runen() -> void:
	guistil.leiste(overlay_body, "Runen fürs Werkzeug")
	if unlocked_zone < RUNE_ZONE:
		guistil.kachel(overlay_body, "rune_blitz", guistil.GOLD, "Runen-Amboss", "Ab Zone %d" % RUNE_ZONE, [], "card_off")
		return
	var ra: GridContainer = guistil.raster(overlay_body)
	for k in RUNES:
		var kk: String = k
		var l := rune_lvl(k)
		if l >= RUNE_MAX:
			guistil.kachel(ra, "rune_" + k, guistil.GOLD, RUNES[k].name, "[b]%s[/b]\nVoll geschmiedet!" % rune_text(k, l), [], "card_max", l)
			continue
		var need := {"harz": RUNE_HARZ[l]}
		if RUNE_JUWEL[l] > 0:
			need["juwel"] = RUNE_JUWEL[l]
		var t := "[color=#2f7a1f][b]%s[/b][/color]\n%s" % [rune_text(k, l + 1), guistil.kosten(need)]
		if l > 0:
			t = "Jetzt: %s\n" % rune_text(k, l) + t
		guistil.kachel(ra, "rune_" + k, guistil.GOLD, RUNES[k].name, t, [["Schmieden", guistil.reicht(need), func(): req_rune.rpc_id(1, kk), rune_price(k)]], "card", l)


## Runen-Amboss als Deko neben der Schmiede (Teil der Station, wandert beim Verschieben mit)
func _build_amboss() -> void:
	var st: Node3D = station_nodes.get("schmiede")
	if st == null or is_instance_valid(amboss):
		return
	amboss = MeshInstance3D.new()
	amboss.mesh = glb_mesh("res://models/runen.glb", "Amboss")
	amboss.position = Vector3(5.6, 0, -1.0)  # Update 109: vorher im Pfosten des Westtors
	amboss.scale = Vector3.ONE * 1.2
	st.add_child(amboss)


# --- Axt werfen [X]: Werkzeug fliegt drehend zum Baum und kommt zurueck
func _throw_input() -> void:
	if handwerk:  # Update 113: Axt bleibt stecken, nochmal [X] ruft sie zurück
		handwerk.wurf_taste()
		return
	if unlocked_zone < THROW_ZONE:
		notify_local("Axt werfen geht ab Zone %d." % THROW_ZONE)
		return
	var now := Time.get_ticks_msec()
	if now < throw_ready_ms:
		notify_local("Die Axt fliegt noch... (%d s)" % ceili((throw_ready_ms - now) / 1000.0))
		return
	var hit: Dictionary = local_player._aim(THROW_RANGE)
	if hit.is_empty() or not is_instance_valid(hit.collider) or not hit.collider.has_meta("tree_index"):
		notify_local("Zielen auf einen Baum, dann [X] zum Werfen!")
		return
	throw_ready_ms = now + int(THROW_CD * 1000.0)
	req_throw.rpc_id(1, int(hit.collider.get_meta("tree_index")))


@rpc("any_peer", "call_local", "reliable")
func req_throw(idx: int) -> void:
	if not multiplayer.is_server() or idx < 0 or idx >= t_pos.size() or unlocked_zone < THROW_ZONE:
		return
	var sender := _sender()
	var p := _player(sender)
	if p == null or t_state[idx] != 0 or _tz_locked(idx):
		return
	if _flat(p.global_position).distance_to(tree_pos(idx)) > THROW_RANGE + tree_r(idx) + 4.0:
		return
	var now := Time.get_ticks_msec()
	if now < int(throw_srv.get(sender, 0)) - 400:
		return
	throw_srv[sender] = now + int(THROW_CD * 1000.0)
	var dmg: float = tool_dmg_fuer(sender) * THROW_MULT / beute.langsam(sender) * hard_mult(tree_zone(idx)) * beute.schlag_mult(sender, t_size[idx] == 2) * (2.0 if _srv_buff(sender, "power") else 1.0)
	var tp := tree_pos(idx) + Vector3(0, 1.4, 0)
	throw_fx.rpc(sender, tp, (_flat(p.global_position) - tree_pos(idx)).normalized() * tree_r(idx))
	await get_tree().create_timer(0.35).timeout
	if in_game and t_state[idx] == 0:
		_damage_tree(sender, idx, dmg, p.global_position if is_instance_valid(p) else tp)
		_rune_blitz(sender, idx, dmg)


@rpc("authority", "call_local", "reliable")
func throw_fx(peer: int, target: Vector3, out: Vector3) -> void:
	var p := _player(peer)
	if p == null or DisplayServer.get_name() == "headless":
		return
	var axe := MeshInstance3D.new()
	axe.mesh = glb_mesh("res://models/werkzeug.glb", "Tool%d" % tool_m(tool_tier()))
	var wm := {}
	rune_sockel(axe, rune_glow(), wm)  # Update 98: Runen-Steine fliegen mit
	rune_leuchten(wm, 1.0)  # geworfene Axt: Runen voll aufgeladen
	axe.scale = Vector3.ONE * 1.6
	add_child(axe)
	var hit := target + out
	var start: Vector3 = p.global_position + Vector3(0, 1.5, 0)
	axe.global_position = start
	play_sfx("pop", start, -4.0, 0.7)
	var tw := axe.create_tween()
	tw.tween_method(func(v: float):
		axe.global_position = start.lerp(hit, v) + Vector3(0, sin(v * PI) * 1.2, 0)
		axe.rotation = Vector3(-v * TAU * 3.0, atan2(-(hit - start).x, -(hit - start).z), 0), 0.0, 1.0, 0.35)
	tw.tween_callback(func():
		chips(hit, Color(0.6, 0.42, 0.25), 16)
		play_sfx("chop", hit, 2.0, 0.8)
		float_text(hit + Vector3(0, 0.6, 0), "WUSCH!", Color(1, 0.9, 0.5), 60))
	tw.tween_interval(0.12)
	tw.tween_method(func(v: float):
		var back: Vector3 = (p.global_position + Vector3(0, 1.5, 0)) if is_instance_valid(p) else start
		axe.global_position = hit.lerp(back, v) + Vector3(0, sin(v * PI) * 1.5, 0)
		axe.rotation.x = -v * TAU * 3.0, 0.0, 1.0, 0.4)
	tw.tween_callback(axe.queue_free)


# ---------------------------------------------------------------- Update 37: Vulkan-Gebiet (ohne Feuer)
# Riesiger Vulkan in Zone 6 als Landmarke (von ueberall zu sehen, Rauchfahne). Ausbruch = gluehende Steine,
# die zu Obsidian abkuehlen (nichts brennt, niemand wird verletzt). Erdbeben: Baeume in der Naehe werden locker.

const VULKAN_POS := Vector3(-232, 0, -49)
const VULKAN_ZONE := 9
const VULKAN_SCALE := 1.6
const VULKAN_R := 31.0 * VULKAN_SCALE
const VULKAN_TOP := 41.0 * VULKAN_SCALE
const BOMB_FLIGHT := 2.4
var vulkan: Node3D
var vulkan_smoke: CPUParticles3D


func _build_vulkan() -> void:
	vulkan = Node3D.new()
	vulkan.position = VULKAN_POS
	vulkan.scale = Vector3.ONE * VULKAN_SCALE
	add_child(vulkan)
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh("res://models/vulkan.glb", "Vulkan")  # art/vulkan.py
	for i in mi.mesh.get_surface_count() if mi.mesh else 0:
		var glut := mi.mesh.surface_get_material(i) as StandardMaterial3D
		if glut and glut.emission_enabled:  # sonst überstrahlen die Lava-Rinnen zu Weiß
			glut.albedo_color = Color(0.55, 0.14, 0.03)
			glut.emission = Color(1.0, 0.3, 0.04)
			glut.emission_energy_multiplier = 1.8
	vulkan.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mi.mesh.create_trimesh_shape() if mi.mesh else null
	body.add_child(cs)
	vulkan.add_child(body)
	if DisplayServer.get_name() == "headless":
		return
	vulkan_smoke = Rauch.neu(Color(0.38, 0.34, 0.33, 0.8), 34, 9.0, 13.0, 3.6, 3.0)
	vulkan_smoke.position = Vector3(0, 39.0, 0)
	vulkan.add_child(vulkan_smoke)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.5, 0.2)
	glow.light_energy = 3.0
	glow.omni_range = 26.0
	glow.position = Vector3(0, 44.0, 0)
	vulkan.add_child(glow)


## Host: Baeume unter dem Berg verschwinden (wie beim Camp-Roden)
func _clear_vulkan() -> void:
	if not multiplayer.is_server():
		return
	var ids := PackedInt32Array()
	var c := Vector2i(floori(VULKAN_POS.x / CHUNK), floori(VULKAN_POS.z / CHUNK))
	var n := ceili((VULKAN_R + 30.0) / CHUNK) + 1
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for i in chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if t_state[i] == 0 and tree_pos(i).distance_to(VULKAN_POS) < VULKAN_R + 28.0 + tree_r(i):  # Aschefeld rund um den Fuss
					ids.append(i)
	for i in ids:
		t_state[i] = 2
	if not ids.is_empty():
		set_tree_states.rpc(ids, 2)


## Host: ein Schritt von Erdbeben oder Ausbruch
func _vulkan_event_step(pls: Array) -> void:
	if world_event == "erdbeben":
		event_fx_acc = 4.0
		quake_fx.rpc(0.7)
		for pl in pls:
			var near := _trees_near(pl.global_position, 20.0)
			near.shuffle()
			for i in near.slice(0, 3):
				t_hp[i] = maxf(1.0, t_hp[i] * 0.5)
				set_tree_hp.rpc(i, t_hp[i])
				locker_fx.rpc(tree_pos(i))
				if randf() < 0.35:
					_server_spawn_drop(tree_pos(i) + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), ["kokos", "banane", "melone"][randi() % 3], 0)
		return
	var secs: float = float(EVENTS.ausbruch.secs) * (1.0 + 0.15 * u("ereignis"))
	if event_left > secs - 12.0:  # erst grummelt es nur
		event_fx_acc = 3.0
		quake_fx.rpc(0.35)
		return
	event_fx_acc = randf_range(0.5, 1.1)
	var a := randf() * TAU
	var target := VULKAN_POS + Vector3(cos(a), 0, sin(a)) * randf_range(VULKAN_R + 3.0, VULKAN_R + 45.0)
	lava_bomb.rpc(target)
	get_tree().create_timer(BOMB_FLIGHT).timeout.connect(func():
		if in_game:
			_server_spawn_drop(target, "obsidian", 0))


@rpc("authority", "call_local", "unreliable")
func quake_fx(amount: float) -> void:
	if local_player == null or DisplayServer.get_name() == "headless":
		return
	if amount < 0.5 and _flat(local_player.global_position).distance_to(_flat(VULKAN_POS)) > 160.0:
		return  # Update 88: das Grummeln vor dem Ausbruch spuert man nur am Vulkan
	if cfg.shake:
		local_player.shake(amount)
	play_sfx("z_grollen", local_player.global_position + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)), -6.0, 0.7)
	# Update 88 (Adrian: "warum explodiert geröll einfach in der nähe"): kein Steinchen-Platzen mehr neben dir,
	# der Staub steigt dort auf, wo das Beben wirklich Bäume lockert (locker_fx)


@rpc("authority", "call_local", "unreliable")
func locker_fx(pos: Vector3) -> void:
	if local_player == null or DisplayServer.get_name() == "headless" or local_player.global_position.distance_to(pos) > 60.0:
		return
	chips(pos + Vector3(0, 0.15, 0), Color(0.5, 0.42, 0.32), 6)
	play_sfx("creak", pos + Vector3(0, 3, 0), -8.0, 0.8)


@rpc("authority", "call_local", "reliable")
func lava_bomb(target: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or local_player == null or local_player.global_position.distance_to(target) > 260.0:
		return
	var b := MeshInstance3D.new()
	b.mesh = glb_mesh("res://models/vulkan.glb", "Bombe")
	b.scale = Vector3.ONE * 2.2
	add_child(b)
	var start := VULKAN_POS + Vector3(0, VULKAN_TOP + 1.0, 0)
	b.global_position = start
	var trail := Rauch.neu(Color(0.34, 0.31, 0.3, 0.8), 24, 1.6, 2.2, 0.5, 0.3)
	b.add_child(trail)
	var peak := 25.0 + randf() * 20.0
	var tw := b.create_tween()
	tw.tween_method(func(v: float):
		b.global_position = start.lerp(target, v) + Vector3(0, sin(v * PI) * peak - v * 0.0, 0)
		b.rotation = Vector3(v * 9.0, v * 5.0, 0), 0.0, 1.0, BOMB_FLIGHT)
	tw.tween_callback(func():
		chips(target + Vector3(0, 0.4, 0), Color(1.0, 0.5, 0.15), 26)
		chips(target + Vector3(0, 0.4, 0), Color(0.3, 0.28, 0.28), 18)
		play_sfx("bumm", target, -5.0, 0.7)
		_shake_near(target, 0.6, 40.0)
		b.queue_free())


# ---------------------------------------------------------------- Update 38: Upgrades mit Deckel
## Karte "voll fuer diese Zone". Gibt true zurueck, wenn die Stufe am Deckel ist.
func _cap_note(what: String, lvl: int) -> bool:
	if lvl < up_cap():
		return false
	guistil.kachel(overlay_body, "", guistil.GOLD, what, "Voll für diese Zone. In der nächsten Zone gibt es %d neue Stufen." % UP_PER_ZONE if unlocked_zone < MAX_ZONE else "Voll ausgebaut!", [], "card_max")
	return true


## Host: alte Spielstaende mit zu hohen Stufen kuerzen. Teilweise Erstattung, aber nie mehr als die halbe naechste Zone.
## Update 115: alte Spielstände umrechnen. Das Level kommt auf die neue Kurve, passend zur schon offenen Zone
## (sie bleibt offen). Wer mehr Werte-Punkte verteilt hat, als das neue Level erlaubt, bekommt sie zurück zum Neu-Verteilen.
## Start-Äxte für alle verteilt beute.gd von selbst.
func _migrate_115() -> void:
	if not multiplayer.is_server() or bool(prog.get("v115", false)):
		return
	prog["v115"] = true
	var pf: Dictionary = prog.get("pfad", {})
	if not pf.is_empty() and (not pf.has("got") or not pf.has("jid")):  # ohne Pfad legt _ensure_auftraege einen neuen an
		prog["pfad"] = {"jid": int(Time.get_unix_time_from_system() / JZ_SECS), "p": float(pf.get("p", 0.0)), "got": 0}
	var alt := int(prog.get("lvl", 0))
	var neu := clampi(lvl_fuer_zone(unlocked_zone) - 1, 0, MAX_LVL - 1)
	if alt == neu:
		return
	prog["lvl"] = neu
	prog["xp"] = 0.0
	var pst: Dictionary = prog.get("pst", {})
	for n in pst.keys():
		var used := 0
		for v in pst[n].values():
			used += int(v)
		if used > neu + 1:
			pst[n] = {}
	_send_team(0, "Neu: Holzfäller-Level bis 50 und eigene Äxte! Euer Level ist jetzt %d (passend zu Zone %d). Werte-Punkte bitte neu verteilen ([O])." % [neu + 1, unlocked_zone])


func _cap_levels() -> void:
	if not multiplayer.is_server():
		return
	var cap := up_cap()
	var refund := 0.0
	var cut := []
	if tool_level > cap:
		for l in range(cap, tool_level):
			refund += 90.0 * pow(1.62, l)
		cut.append("Werkzeug %d → %d" % [tool_level + 1, cap + 1])
		tool_level = cap
	if bag_level > cap:
		for l in range(cap, bag_level):
			refund += 70.0 * pow(1.55, l)
		cut.append("Rucksack %d → %d" % [bag_level, cap])
		bag_level = cap
	if mill_level > cap:
		for l in range(cap, mill_level):
			refund += 140.0 * pow(1.6, l)
		cut.append("Sägemühle %d → %d" % [mill_level, cap])
		mill_level = cap
	if magnet_level > mini(10, cap):
		cut.append("Magnet %d → %d" % [magnet_level, mini(10, cap)])
		magnet_level = mini(10, cap)
	for i in HELPERS.size():  # Update 39: begrenzte Begleiter
		if int(helpers[i]) > HELPER_MAX:
			for k in range(HELPER_MAX, int(helpers[i])):
				refund += HELPERS[i].price * pow(1.22, k)
			cut.append("%s %d → %d" % [HELPERS[i].name, int(helpers[i]), HELPER_MAX])
			helpers[i] = HELPER_MAX
	var wl := 0  # Update 39: Waffen erst spaeter
	while wl < WEAPONS.size() and int(WEAPONS[wl].zone) <= unlocked_zone:
		wl += 1
	if weapon_level > wl:
		for k in range(wl, weapon_level):
			refund += float(WEAPONS[k].price)
		cut.append("Waffen %d → %d" % [weapon_level, wl])
		weapon_level = wl
	if cut.is_empty():
		return
	refund = minf(refund * 0.25, zone_price(mini(unlocked_zone + 1, MAX_ZONE)) * 0.5)
	money += refund
	_send_team(0, "")
	notify.rpc("NEU: Das Spiel geht jetzt langsamer voran. Gekürzt: %s. Dafür gibt es %s Geld zurück." % [", ".join(cut), fmt(refund)])


# ---------------------------------------------------------------- Update 40: Affen-Koenig & Wald-Ent
# Affen-Koenig auf seinem Thron in Zone 3: Tribut macht ihn gnaedig (Affen klauen weniger, Geschenke),
# ohne Tribut klauen sie oefter. Dazu Tauschhandel. Wald-Ent: wandernder Riesenbaum-Boss, stampft, tut nie weh.

const KOENIG_POS := Vector3(145, 0, 349)
const KOENIG_S := 2.0
const KG_MAX := 5
const KG_DECAY := 1800.0          # alle 30 Minuten ohne Tribut wird er eine Stufe muerrischer
const KG_GIFT := 240.0            # bei voller Gunst bringen Affen alle 4 Minuten ein Geschenk
const KG_BANANEN := 5
const KG_TRADES := [
	{"give": "banane", "n": 6, "get": "kokos", "m": 3, "gunst": 0},
	{"give": "banane", "n": 6, "get": "harz", "m": 1, "gunst": 1},
	{"give": "kupfer", "n": 6, "get": "obsidian", "m": 1, "gunst": 2},
	{"give": "obsidian", "n": 2, "get": "juwel", "m": 1, "gunst": 3},
	{"give": "gluterz", "n": 1, "get": "gold", "m": 1, "gunst": 4},
]
const ENT_ZONE := 6
const ENT_S := 1.7
const ENT_STOMP_MS := 8000
const ENT_STEP_T := 0.5
var koenig: Node3D
var koenig_parts := {}
var koenig_berg: Node3D
var koenig_lbl: Label3D
var kg_acc := 10.0
var kg_gift_acc := KG_GIFT
var kg_laugh := 0.0
var ent_walk_acc := 0.0
var ent_pose := -1.0   # nur Screenshots: >= 0 haelt die Stampf-Pose, -2 = Dauerlaufen


func kg_gunst() -> int:
	return clampi(int(prog.get("kg", 0)), 0, KG_MAX)


func _build_koenig() -> void:
	koenig = Node3D.new()
	koenig.position = KOENIG_POS
	koenig.basis = Basis.looking_at(Vector3(CENTER.x, 0, CENTER.z) - KOENIG_POS, Vector3.UP).scaled(Vector3.ONE * KOENIG_S)  # schaut Richtung Camp
	add_child(koenig)
	for pn in ["Thron", "Koenig", "Krone", "Bananenberg"]:  # art/ent.py
		var mi := MeshInstance3D.new()
		mi.mesh = glb_mesh("res://models/koenig.glb", pn)
		mi.position = glb_pos("res://models/koenig.glb", pn)
		koenig.add_child(mi)
		koenig_parts[pn] = mi
	koenig_parts.Krone.mesh = glb_mesh("res://models/affendorf.glb", "LoeffelKrone")  # Update 163: aus geklauten Löffeln
	koenig_parts.Koenig.position += Vector3(0, 1.2, 0)  # sitzt auf dem Thron
	koenig_parts.Krone.position = Vector3(0, 2.94, -0.02)
	koenig_berg = koenig_parts.Bananenberg
	koenig_berg.position = Vector3(1.9, 0, -0.6)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.2, 4.0, 2.6)
	cs.shape = sh
	cs.position.y = 2.0
	body.add_child(cs)
	koenig.add_child(body)
	koenig_lbl = _label("AFFEN-KÖNIG", Vector3(0, 5.2, 0), koenig, 56)
	koenig_lbl.modulate = Color(1, 0.85, 0.35)
	koenig_lbl.visibility_range_end = 60.0
	if DisplayServer.get_name() == "headless":
		return
	var torch := OmniLight3D.new()  # warmes Licht, damit man den Thron nachts findet
	torch.light_color = Color(1, 0.75, 0.4)
	torch.light_energy = 1.6
	torch.omni_range = 9.0
	torch.position = Vector3(0, 4.0, 1.5)
	koenig.add_child(torch)


## Host: Baeume rund um den Thron verschwinden (Lichtung)
func _clear_koenig() -> void:
	if not multiplayer.is_server():
		return
	var ids := _clear_ids(KOENIG_POS, 12.0)  # Update 43: auch gesperrte Zonen (vorher blieben die Baeume stehen)
	ids.append_array(_clear_ids(halle.POS, 13.0))  # Update 55: Platz fuer die Gluecks-Halle
	for z in werkstatt.PUZ_ZONES:  # Update 59: Puzzle-Truhen frei halten
		ids.append_array(_clear_ids(werkstatt.puz_pos(z), 2.5))
	if funktionen and funktionen.affendorf:  # Update 163: Affen-Dorf und die Stelle, an der Krümel sitzt
		ids.append_array(_clear_ids(funktionen.affendorf.ORT, funktionen.affendorf.RADIUS + 1.0))
		ids.append_array(_clear_ids(funktionen.affendorf.verlaufen(), 2.5))
	for sp in totems.clear_spots():  # C7: Totem-Plätze
		ids.append_array(_clear_ids(sp[0], sp[1]))
	for sp in finale.clear_spots() + tiere.clear_spots() + freunde.clear_spots() + geschichten.clear_spots() + minen2.clear_spots() + feste.clear_spots() + waechter.clear_spots() + wz2.clear_spots():  # Update 61: Denkmal + Laternen-Pfad
		ids.append_array(_clear_ids(sp[0], sp[1]))
	for i in ids:
		t_state[i] = 2
	if not ids.is_empty():
		set_tree_states.rpc(ids, 2)


func _koenig_anim(delta: float) -> void:
	if koenig == null or koenig_parts.is_empty():
		return
	var t := Time.get_ticks_msec() * 0.001
	kg_laugh = maxf(0.0, kg_laugh - delta)
	var g := kg_gunst()
	var kp: MeshInstance3D = koenig_parts.Koenig
	var lach := sin(t * 22.0) * 0.06 * minf(1.0, kg_laugh)
	kp.rotation = Vector3(lach - (0.08 if g == 0 else 0.0), sin(t * 0.4) * 0.15, 0)  # muerrisch = vorgebeugt
	koenig_parts.Krone.position.y = 2.94 + absf(lach) * 2.0
	koenig_parts.Krone.rotation.z = sin(t * 0.7) * 0.05 + lach
	koenig_berg.scale = Vector3.ONE * (0.5 + 0.25 * g)
	koenig_lbl.text = "AFFEN-KÖNIG\n%s" % ("★".repeat(g) + "☆".repeat(KG_MAX - g))


## Host: Gunst sinkt langsam, bei voller Gunst bringen Affen Geschenke
func _koenig_tick(delta: float) -> void:
	if prog.is_empty():
		return
	kg_acc -= delta
	if kg_acc <= 0.0:
		kg_acc = 30.0
		var now := Time.get_unix_time_from_system()
		if kg_gunst() > 0 and now - float(prog.get("kg_t", now)) > KG_DECAY:
			prog.kg = kg_gunst() - 1
			prog.kg_t = now
			sync_prog.rpc(prog)
			notify.rpc("Der Affen-König ist ein bisschen beleidigt (Gunst %d/%d). Bringt ihm Tribut!" % [kg_gunst(), KG_MAX])
	if kg_gunst() < KG_MAX:
		kg_gift_acc = KG_GIFT
		return
	kg_gift_acc -= delta
	if kg_gift_acc > 0.0:
		return
	kg_gift_acc = KG_GIFT
	for pl in players_node.get_children():
		var it: String = ["banane", "kokos", "melone", "harz"][randi() % 4]
		_server_spawn_drop(pl.global_position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), it, 0)
	notify.rpc("Ein Affe bringt euch ein Geschenk vom König!")


@rpc("any_peer", "call_local", "reliable")
func req_tribut(kind: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var p := _player(sender)
	if p == null or _flat(p.global_position).distance_to(_flat(KOENIG_POS)) > 12.0:
		return
	if kg_gunst() >= KG_MAX:
		_tell(sender, "Der König ist schon rundum zufrieden.")
		return
	if kind == "banane":
		if int(inv.get(sender, {}).get("banane", 0)) < KG_BANANEN:
			_tell(sender, "Du brauchst %d Bananen." % KG_BANANEN)
			return
		_give(sender, "banane", -KG_BANANEN)
	else:
		var price := kg_gold_price()
		if money < price:
			return
		money -= price
	prog.kg = kg_gunst() + 1
	prog.kg_t = Time.get_unix_time_from_system()
	sync_prog.rpc(prog)
	_send_team(0, "%s hat dem Affen-König Tribut gebracht! Gunst %d/%d." % [p.player_name, kg_gunst(), KG_MAX])
	koenig_fx.rpc("lach")
	book_add("koenig")


func kg_gold_price() -> float:
	return zone_value(maxi(unlocked_zone, 4)) * 60.0 * (1.0 + kg_gunst())


@rpc("any_peer", "call_local", "reliable")
func req_trade(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= KG_TRADES.size():
		return
	var sender := _sender()
	var p := _player(sender)
	var tr: Dictionary = KG_TRADES[i]
	if p == null or _flat(p.global_position).distance_to(_flat(KOENIG_POS)) > 12.0 or kg_gunst() < int(tr.gunst):
		return
	if int(inv.get(sender, {}).get(tr.give, 0)) < int(tr.n):
		_tell(sender, "Dafür brauchst du %d x %s." % [tr.n, sache(tr.give, int(tr.n))])
		return
	_give(sender, tr.give, -int(tr.n))
	_give(sender, tr.get, int(tr.m))
	_tell(sender, "Getauscht! +%d %s" % [tr.m, sache(tr.get, int(tr.m))])
	koenig_fx.rpc("lach")


@rpc("authority", "call_local", "reliable")
func koenig_fx(kind: String) -> void:
	if kind == "lach":
		kg_laugh = 1.6
		if DisplayServer.get_name() != "headless":
			play_sfx("kicher", KOENIG_POS + Vector3(0, 3, 0), 2.0, 0.6)
			confetti_at(KOENIG_POS + Vector3(0, 6, 0))
	if overlay_kind == "koenig":
		_fill_overlay.call_deferred()


@rpc("authority", "call_local", "unreliable")
func monkey_fx(i: int, kind: String) -> void:
	if i < 0 or i >= monkeys.size() or DisplayServer.get_name() == "headless":
		return
	if kind == "kicher":
		play_sfx("kicher", monkeys[i].node.global_position + Vector3(0, 1, 0), 0.0, randf_range(1.0, 1.3))


func _fill_koenig() -> void:
	overlay_title.text = "AFFEN-KÖNIG"
	var g := kg_gunst()
	var mood: String = ["Er ist beleidigt. Seine Affen klauen öfter!", "Er brummt.", "Er nickt.", "Er lächelt.", "Er lacht laut.", "Er liebt euch! Affen bringen Geschenke."][g]
	guistil.kachel(overlay_body, "affenkoenig", guistil.GOLD, "Gunst  %s%s" % ["★".repeat(g), "☆".repeat(KG_MAX - g)], "%s\nAffen lassen euch zu [b]%d %%[/b] in Ruhe.%s" % [mood, g * 15, "\nOhne Tribut geht alle 30 Minuten 1 Stern weg." if g > 0 else ""], [], "card_max" if g > 0 else "card")
	guistil.leiste(overlay_body, "Tribut: 1 Stern mehr")
	var ra: GridContainer = guistil.raster(overlay_body)
	var stil := "card" if g < KG_MAX else "card_off"
	guistil.kachel(ra, "item_banane", guistil.GOLD, "Bananen", guistil.kosten({"banane": KG_BANANEN}), [["Geben", g < KG_MAX and guistil.reicht({"banane": KG_BANANEN}), func(): req_tribut.rpc_id(1, "banane")]], stil)
	guistil.kachel(ra, "item_gold", guistil.GOLD, "Gold", "Er mag alles, was glänzt.", [["Geben", g < KG_MAX, func(): req_tribut.rpc_id(1, "geld"), kg_gold_price()]], stil)
	guistil.leiste(overlay_body, "Tauschen")
	var rt: GridContainer = guistil.raster(overlay_body)
	for i in KG_TRADES.size():
		var t: Dictionary = KG_TRADES[i]
		var name_ := "%d %s" % [t.m, sache(t.get, int(t.m))]
		if g < int(t.gunst):
			guistil.kachel(rt, "item_" + t.get, guistil.GOLD, name_, "Ab %d Sternen Gunst" % int(t.gunst) if int(t.gunst) > 1 else "Ab 1 Stern Gunst", [], "card_off")
			continue
		var preis := {t.give: int(t.n)}
		guistil.kachel(rt, "item_" + t.get, guistil.GOLD, name_, guistil.kosten(preis), [["Tauschen", guistil.reicht(preis), func(): req_trade.rpc_id(1, i)]])


# ---- Wald-Ent

func _ent_parts(pivot: Node3D) -> Dictionary:
	var parts := {}
	var holder := Node3D.new()
	holder.scale = Vector3.ONE * ENT_S
	pivot.add_child(holder)
	for pn in ["EntKoerper", "EntArmL", "EntArmR", "EntBeinL", "EntBeinR"]:  # art/ent.py
		var mi := MeshInstance3D.new()
		mi.mesh = glb_mesh("res://models/ent.glb", pn)
		mi.position = glb_pos("res://models/ent.glb", pn)
		holder.add_child(mi)
		parts[pn] = mi
	parts["_holder"] = holder
	if DisplayServer.get_name() != "headless":
		var glow := OmniLight3D.new()  # Augen glimmen
		glow.light_color = Color(1.0, 0.85, 0.4)
		glow.light_energy = 1.2
		glow.omni_range = 5.0
		glow.position = Vector3(0, 6.2, -1.6)
		holder.add_child(glow)
	return parts


## Host: der Ent stapft langsam umher; wer ihn haut, haelt ihn auf
func _ent_walk(delta: float) -> void:
	ent_walk_acc -= delta
	if ent_walk_acc > 0.0:
		return
	ent_walk_acc = ENT_STEP_T
	var now := Time.get_ticks_msec()
	for id in specials:
		var s: Dictionary = specials[id]
		if s.type != "ent" or s.hp <= 0.0 or now - int(s.last) < 2500:
			continue
		if not s.has("goal") or _flat(s.pos).distance_to(_flat(s.goal)) < 1.5:
			var a := randf() * TAU
			s.goal = s.home + Vector3(cos(a), 0, sin(a)) * randf_range(6.0, 28.0)
			if zone_at(s.goal) < 1 or zone_at(s.goal) > unlocked_zone:
				s.goal = s.home
		var dir: Vector3 = _flat(s.goal) - _flat(s.pos)
		s.pos = s.pos + dir.normalized() * minf(0.6, dir.length())
		move_special.rpc(id, s.pos)


@rpc("authority", "call_local", "reliable")
func ent_stomp(id: int) -> void:
	if not specials.has(id):
		return
	var s: Dictionary = specials[id]
	s.stomp_t = 1.0
	if DisplayServer.get_name() == "headless":
		return
	get_tree().create_timer(0.55).timeout.connect(func():
		if not specials.has(id):
			return
		play_sfx("bumm", s.pos, -3.0, 0.6)
		_shake_near(s.pos, 1.0, 35.0)
		chips(s.pos + Vector3(0, 0.3, 0), Color(0.45, 0.32, 0.2), 30)
		chips(s.pos + Vector3(0, 0.3, 0), Color(0.4, 0.65, 0.25), 20)
		if local_player and is_instance_valid(local_player):  # lustiger Schubser, kein Schaden
			var away: Vector3 = _flat(local_player.global_position) - _flat(s.pos)
			if away.length() < s.r + 7.0:
				local_player.velocity += away.normalized() * 9.0 + Vector3(0, 6.0, 0)
				notify_local("BUMM! Der Ent hat gestampft. Weiterhauen!"))


## Alle: Lauf-, Leerlauf- und Stampf-Animation des Ents
func _ents_anim(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for id in specials:
		var s: Dictionary = specials[id]
		if s.type != "ent" or s.parts.is_empty() or s.hp <= 0.0:
			continue
		var pa: Dictionary = s.parts
		s.walk = maxf(0.0, float(s.walk) - delta)
		s.stomp_t = maxf(0.0, float(s.stomp_t) - delta)
		if ent_pose >= 0.0:
			s.stomp_t = ent_pose
		elif ent_pose < -1.5:
			s.walk = 1.0
		var w := minf(1.0, float(s.walk) * 2.0)
		var ph := t * 3.2
		var sw := sin(ph) * 0.38 * w
		pa.EntBeinL.rotation.x = sw
		pa.EntBeinR.rotation.x = -sw
		pa.EntArmL.rotation = Vector3(-sw * 0.8, 0, -0.08 + sin(t * 0.9) * 0.05)
		pa.EntArmR.rotation = Vector3(sw * 0.8, 0, 0.08 - sin(t * 0.9 + 1.0) * 0.05)
		pa.EntKoerper.rotation = Vector3(0, sin(ph * 0.5) * 0.06 * w, sin(t * 0.6) * 0.03)
		pa._holder.position.y = absf(sin(ph)) * 0.12 * w
		if s.stomp_t > 0.0:  # Bein hoch, dann BUMM
			var k: float = 1.0 - s.stomp_t
			var lift := sin(minf(k / 0.55, 1.0) * PI * 0.5) if k < 0.55 else maxf(0.0, 1.0 - (k - 0.55) / 0.1)
			pa.EntBeinR.rotation.x = 1.0 * lift  # Fuss nach vorne hoch
			pa.EntArmL.rotation = Vector3(2.4 * lift, 0, -0.3 * lift)  # Arme ueber den Kopf
			pa.EntArmR.rotation = Vector3(2.4 * lift, 0, 0.3 * lift)
			pa.EntKoerper.rotation.x = -0.12 * lift


# ---- Affen-Extras: Goldaffe und geklaute Muetze

var _gold_overlay: StandardMaterial3D


func _goldaffe_mat() -> StandardMaterial3D:
	if _gold_overlay == null:
		_gold_overlay = StandardMaterial3D.new()
		_gold_overlay.albedo_color = Color(1.0, 0.78, 0.2, 0.6)
		_gold_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_gold_overlay.metallic = 0.9
		_gold_overlay.roughness = 0.25
		_gold_overlay.emission_enabled = true
		_gold_overlay.emission = Color(0.5, 0.35, 0.05)
	return _gold_overlay


## Rote Holzfaeller-Muetze mit Bommel, sitzt auf dem Affenkopf (unsichtbar, bis er eine klaut)
func _monkey_hat(head: Node3D) -> Node3D:
	var hat := Node3D.new()
	hat.position = Vector3(0, 0.52, 0.02)
	hat.scale = Vector3.ONE * 1.18  # Affenkopf ist seit Update 147 größer
	hat.rotation.z = 0.2
	head.add_child(hat)
	var red := Color(0.78, 0.12, 0.1)
	_mesh(_cyl(0.2, 0.3, 0.3, 8), Vector3(0, 0.1, 0), red, hat)
	_mesh(_cyl(0.31, 0.31, 0.1, 8), Vector3(0, -0.04, 0), red.darkened(0.3), hat)
	_mesh(_sphere(0.1), Vector3(0, 0.3, 0), Color(0.95, 0.93, 0.88), hat)
	hat.visible = false
	return hat


# ---------------------------------------------------------------- Update 41: Musik & Freunde
# Radio auf dem Baumstumpf (Musik geht an alle), Affe "Bongo" trommelt zu Fritz' Liedern,
# Tanz-Emotes (Taste T), Team-Wappen auf einer wehenden Fahne.

const RADIO_POS := Vector3(LP.PLAN.Radio[0], 0, LP.PLAN.Radio[1])
const DRUM_POS := FIRE_POS + Vector3(5.9, 0, -0.8)
var drum_p := DRUM_POS  # Update 75: Bongo kann auf der Buehne den Platz wechseln (dorf.gd)
const FLAG_POS := FIRE_POS + Vector3(5.0, 0, 16.5)  # am Südrand vom Platz
const WAPPEN_FARBEN := [Color(0.75, 0.15, 0.12), Color(0.15, 0.4, 0.75), Color(0.2, 0.55, 0.2), Color(0.85, 0.65, 0.1),
	Color(0.45, 0.2, 0.6), Color(0.1, 0.1, 0.12), Color(0.95, 0.5, 0.15), Color(0.9, 0.88, 0.8)]
const WAPPEN_ZEICHEN := ["tool0", "tool3", "ent", "affenkoenig", "affe", "faultier", "papagei", "fee"]
const FLAG_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 farbe : source_color = vec4(0.75, 0.15, 0.12, 1.0);
uniform sampler2D zeichen : source_color, filter_nearest;
void vertex() {
	float w = UV.x;
	VERTEX.z += sin(TIME * 3.0 - UV.x * 6.0) * 0.2 * w;
	VERTEX.y += sin(TIME * 2.0 - UV.x * 4.0) * 0.05 * w;
}
void fragment() {
	vec2 c = (UV - vec2(0.5)) * vec2(1.6, 1.08) + vec2(0.5);
	float inside = step(0.0, c.x) * step(c.x, 1.0) * step(0.0, c.y) * step(c.y, 1.0);
	vec4 s = texture(zeichen, clamp(c, 0.0, 1.0));
	float rand = step(0.07, UV.y) * step(UV.y, 0.93) * step(0.04, UV.x) * step(UV.x, 0.96);
	vec3 col = mix(farbe.rgb * 0.5, farbe.rgb, rand);
	col = mix(col, s.rgb, s.a * inside);
	ALBEDO = col;
	ROUGHNESS = 0.9;
}
"""
var band := {}           # Teile von Radio, Trommler und Fahne


func _build_band() -> void:
	var r := Node3D.new()
	r.position = RADIO_POS
	r.basis = Basis.looking_at(FIRE_POS - RADIO_POS, Vector3.UP)
	add_child(r)
	for pn in ["Stumpf", "Radio", "RadioBoxL", "RadioBoxR"]:  # art/platz.py
		var mi := MeshInstance3D.new()
		mi.mesh = glb_mesh("res://models/platz.glb", pn)
		mi.position = glb_pos("res://models/platz.glb", pn)
		r.add_child(mi)
		band[pn] = mi
	var note := _label("♪", Vector3(0, 2.0, 0), r, 64)
	note.modulate = Color(1, 0.85, 0.35)
	note.visible = false
	band.note = note
	_label("Radio", Vector3(0, 2.6, 0), r, 30).visibility_range_end = 25.0
	# Affe Bongo am Trommel-Hocker, schaut zum Feuer
	var d := Node3D.new()
	d.position = drum_p
	d.basis = Basis.looking_at(FIRE_POS - drum_p, Vector3.UP)
	add_child(d)
	band.drum = d
	var bo := MeshInstance3D.new()
	bo.mesh = glb_mesh("res://models/band.glb", "Bongos")
	bo.position = Vector3(0, 0, -0.55)
	d.add_child(bo)
	var ape := Node3D.new()
	ape.position = Vector3(0, -0.085, 0.2)  # sitzt auf dem Hocker (Hocker oben 0.465)
	d.add_child(ape)
	for pn in ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:
		var mm := MeshInstance3D.new()
		mm.mesh = glb_mesh("res://models/affe.glb", pn)
		mm.position = glb_pos("res://models/affe.glb", pn)
		ape.add_child(mm)
		band[pn] = mm
	band.AffeBeinL.rotation.x = 1.3
	band.AffeBeinR.rotation.x = 1.3
	_label("Bongo", Vector3(0, 2.2, 0), d, 30).visibility_range_end = 25.0
	# Fahnenmast mit Team-Wappen
	var f := Node3D.new()
	f.position = FLAG_POS
	add_child(f)
	var mast := MeshInstance3D.new()
	mast.mesh = glb_mesh("res://models/band.glb", "Mast")
	f.add_child(mast)
	var q := QuadMesh.new()
	q.size = Vector2(2.4, 1.6)
	q.subdivide_width = 14
	q.subdivide_depth = 6
	var flag := MeshInstance3D.new()
	flag.mesh = q
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FLAG_SHADER
	sm.shader = sh
	flag.material_override = sm
	flag.position = Vector3(1.32, 5.3, 0)
	f.add_child(flag)
	band.flag = flag
	_label("Team-Wappen", Vector3(0, 7.0, 0), f, 30).visibility_range_end = 30.0
	_wappen_visual()
	_build_band2()


func _wappen_visual() -> void:
	if not band.has("flag"):
		return
	var w: Array = prog.get("wappen", [0, 0])
	var sm: ShaderMaterial = band.flag.material_override
	sm.set_shader_parameter("farbe", WAPPEN_FARBEN[clampi(int(w[0]), 0, WAPPEN_FARBEN.size() - 1)])
	sm.set_shader_parameter("zeichen", icon_tex(WAPPEN_ZEICHEN[clampi(int(w[1]), 0, WAPPEN_ZEICHEN.size() - 1)]))


func _band_anim(delta: float) -> void:
	if band.is_empty():
		return
	var t := Time.get_ticks_msec() * 0.001
	var on: bool = juke != null and juke.radio_file != ""
	var pump := 1.0 + (absf(sin(t * PI * 2.0)) * 0.18 if on else 0.0)
	band.RadioBoxL.scale = Vector3(pump, pump, 1.0)
	band.RadioBoxR.scale = Vector3(pump, pump, 1.0)
	band.Radio.rotation.z = sin(t * TAU) * 0.03 if on else 0.0
	band.note.visible = on
	if on:
		band.note.position.y = 1.9 + fmod(t * 0.6, 1.0)
		band.note.modulate.a = 1.0 - fmod(t * 0.6, 1.0)
	if bandspiel:
		bandspiel.bild(delta)


# ---------------------------------------------------------------- Update 45: Fritz' Band
# Bongo trommelt, dazu Tukan Tiki (Floete), Frosch Quaki (Rasseln) und Papageien-Dame Rosi (Gesang mit Kokos-Mikro).
# Wer wann welchen Ton spielt: bandsatz.gd, Klang und Bewegung: bandspiel.gd. Alles nur lokal, kein Netz.

const BAND2 := {"tukan": Vector3(5.6, 0, 2.4), "frosch": Vector3(6.9, 0, 0.9), "rosi": Vector3(4.2, 0, 4.4)}  # zum Lagerfeuer
const BAND_HEAR := 60.0
var bandspiel: Node
const EIGENKLANG := preload("res://eigenklang.gd")
var eigenklang: Node
var band_pl := {}  # Mitglied -> [AudioStreamPlayer3D, ...]


func _build_band2() -> void:
	var g := "res://models/band2.glb"
	for k in BAND2:
		var n := Node3D.new()
		n.position = FIRE_POS + BAND2[k]
		n.position.y = drum_p.y
		n.basis = Basis.looking_at(FIRE_POS - n.position, Vector3.UP)
		add_child(n)
		band[k] = n
		var pls := []
		for i in 3:
			var p := AudioStreamPlayer3D.new()
			p.unit_size = 10.0
			p.max_distance = 120.0
			p.max_db = 0.0
			p.bus = juke.band_bus()
			p.position = Vector3(0, 1.5, 0)
			n.add_child(p)
			pls.append(p)
		band_pl[k] = pls
	# Tukan Tiki auf einer Kiste, Floete quer vor dem Schnabel
	_band_part(band.tukan, g, "Kiste", Vector3.ZERO)
	var tk := Node3D.new()
	tk.position = Vector3(0, 0.5, 0)
	band.tukan.add_child(tk)
	band.tk = tk
	for pn in ["BTukan", "BTukanFluegelL", "BTukanFluegelR"]:
		band[pn] = _band_part(tk, g, pn, glb_pos(g, pn))
	band.Floete = _band_part(tk, g, "Floete", Vector3(0.16, 0.7, -0.33))
	_label("Tiki", Vector3(0, 2.1, 0), band.tukan, 30).visibility_range_end = 25.0
	# Frosch Quaki auf dem Pilz, Rasseln in beiden Haenden
	_band_part(band.frosch, g, "Pilzhocker", Vector3.ZERO)
	var fr := Node3D.new()
	fr.position = Vector3(0, 0.56, 0)
	band.frosch.add_child(fr)
	band.fr = fr
	for pn in ["Frosch", "FroschArmL", "FroschArmR"]:
		band[pn] = _band_part(fr, g, pn, glb_pos(g, pn))
	_label("Quaki", Vector3(0, 2.1, 0), band.frosch, 30).visibility_range_end = 25.0
	# Papageien-Dame Rosi auf der Stange, Kokos-Mikro davor
	_band_part(band.rosi, g, "Stange", Vector3.ZERO)
	_band_part(band.rosi, g, "Mikro", Vector3(0, 0.45, -0.5))
	var ro := Node3D.new()
	ro.position = Vector3(0.12, 1.44, 0)
	ro.scale = Vector3.ONE * 1.6
	band.rosi.add_child(ro)
	band.ro = ro
	var pg := "res://models/papagei.glb"
	for pn in ["RosiKoerper", "RosiSchnabel", "PWingL", "PWingR"]:  # Unterschnabel klappt beim Singen
		band["R" + pn] = _band_part(ro, pg, pn, glb_pos(pg, pn))
	_label("Rosi", Vector3(0, 2.7, 0), band.rosi, 30).visibility_range_end = 25.0
	bandspiel = preload("res://bandspiel.gd").new()
	bandspiel.name = "Bandspiel"
	bandspiel.main = self
	bandspiel.juke = juke
	bandspiel.greif = sloth.get_node("Fz/greif")
	bandspiel.schnabel = band.RRosiSchnabel
	add_child(bandspiel)


func _band_part(parent: Node3D, g: String, pn: String, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh(g, pn)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _band_near() -> bool:
	return local_player != null and is_instance_valid(local_player) and local_player.global_position.distance_to(drum_p) < BAND_HEAR


func _fill_wappen() -> void:
	overlay_title.text = "TEAM-WAPPEN"
	if funktionen.flagge.offen():  # Update 168
		guistil.kachel(overlay_body, "f_wappen", guistil.GOLD, "Eigene Flagge", "Malt sie selbst. Sie weht auf den Toren, auf dem Turm und am Schiff.", [["Eigene Flagge malen", true, func(): funktionen.oeffnen(funktionen.flagge, FLAG_POS)]], "card_max", -1, true)
	var w: Array = prog.get("wappen", [0, 0])
	guistil.leiste(overlay_body, "Farbe")
	var cr := _row(_card(overlay_body))
	for i in WAPPEN_FARBEN.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(70, 70)
		var sb := StyleBoxFlat.new()
		sb.bg_color = WAPPEN_FARBEN[i]
		sb.set_corner_radius_all(12)
		sb.corner_detail = 1
		sb.set_border_width_all(7 if int(w[0]) == i else 3)
		sb.border_color = Color(1, 0.75, 0.15) if int(w[0]) == i else Color(0.2, 0.12, 0.05)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func(): req_wappen.rpc_id(1, i, int(w[1])))
		cr.add_child(b)
	guistil.leiste(overlay_body, "Zeichen")
	var zr: GridContainer = guistil.raster(overlay_body, 8)
	for i in WAPPEN_ZEICHEN.size():
		var c := _card(zr, "card_max" if int(w[1]) == i else "card")
		var tb := TextureButton.new()
		tb.texture_normal = icon_tex(WAPPEN_ZEICHEN[i])
		tb.ignore_texture_size = true
		tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		tb.custom_minimum_size = Vector2(52, 58)
		tb.pressed.connect(func(): req_wappen.rpc_id(1, int(w[0]), i))
		c.add_child(tb)


@rpc("any_peer", "call_local", "reliable")
func req_wappen(c: int, z: int) -> void:
	if not multiplayer.is_server() or c < 0 or c >= WAPPEN_FARBEN.size() or z < 0 or z >= WAPPEN_ZEICHEN.size():
		return
	prog.wappen = [c, z]
	sync_prog.rpc(prog)
	if overlay_kind == "wappen":
		_fill_overlay()
	wappen_refresh.rpc()


@rpc("authority", "call_local", "reliable")
func wappen_refresh() -> void:
	if overlay_kind == "wappen":
		_fill_overlay.call_deferred()


# ---------------------------------------------------------------- Update 42: Auftraege, Jahreszeiten & Tiere
# Auftragsbrett: 3 Lieferungen (Staemme einer Zone oder Sachen), jede gibt einen Stempel (10 = volle Karte).
# Grossauftrag fuers ganze Team (Staemme verkaufen). Jahreszeit wechselt alle 6 Stunden (Laub faerbt sich),
# jede hat einen eigenen Pfad mit 10 Belohnungen. Tukan bringt die Post, Sternschnuppen, Regenbogen.

const AUF_POS := Vector3(LP.PLAN.Aufgaben[0], 0, LP.PLAN.Aufgaben[1])
const AUF_ITEMS := ["fisch", "harz", "kokos", "banane", "melone"]
const STEMPEL_MAX := 10
const JZ_SECS := 6 * 3600
const JZ_NAMES := ["Frühling", "Sommer", "Herbst", "Winter"]
const JZ_BONUS := ["Pfad-Punkte x1,5", "Gummi-Enten beim Angeln dreimal so oft", "Holz bringt 10 % mehr Geld", "Mehr Sternschnuppen am Himmel"]
const JZ_TINT := [Color(0.95, 1.15, 0.8), Color(1, 1, 1), Color(2.2, 0.85, 0.3), Color(2.0, 1.55, 2.3)]
const PFAD_STEP := 20.0    # Pfade aus Spielständen vor Runde 209, neue: siehe _ensure_auftraege
const AUF_ALT := 2         # so viele Zonen darf das Holz einer Lieferung hinter der besten offenen Zone liegen
const PFAD := [["kokos", 2], ["harz", 3], ["geld", 20], ["melone", 2], ["kiste", 1], ["juwel", 1], ["geld", 60], ["obsidian", 1], ["gold", 1], ["kiste", 3]]
var jz_shown := -1
var star_acc := 20.0
var rainbow: Node3D
var rainbow_t := 0.0
var last_event_seen := ""
var auf_board: Node3D
var auf_zettel: Node


var jz_force := -1  # nur Screenshots


func jahreszeit() -> int:
	return jz_force if jz_force >= 0 else int(Time.get_unix_time_from_system() / JZ_SECS) % 4


func jz_sell() -> float:
	return 1.1 if jahreszeit() == 2 else 1.0


func _build_auftraege() -> void:
	auf_board = Node3D.new()
	auf_board.name = "Aufgaben"
	auf_board.position = AUF_POS
	auf_board.basis = Basis.looking_at(FIRE_POS - AUF_POS, Vector3.UP)
	add_child(auf_board)
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh("res://models/platz.glb", "Brett")  # art/platz.py
	auf_board.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.6, 3.0, 0.4)
	cs.shape = sh
	cs.position.y = 1.5
	body.add_child(cs)
	auf_board.add_child(body)
	_label("AUFTRAGSBRETT", Vector3(0, 3.6, 0), auf_board, 40).visibility_range_end = 40.0
	var zettel := preload("res://aufgabenzettel.gd").new()
	zettel.main = self
	auf_board.add_child(zettel)
	auf_zettel = zettel


## Host: immer 3 offene Auftraege. Runde 209: Grossauftrag und Pfad wachsen mit der besten offenen Zone und tragen viele Stunden. Sie bleiben,
## bis sie geschafft sind, erst danach bringt der naechste Tag oder die naechste Jahreszeit einen neuen. Laufende behalten ihre Groesse.
func _ensure_auftraege() -> void:
	if not multiplayer.is_server() or prog.is_empty():
		return
	var auf: Array = prog.get("auf", []).filter(func(a): return int(a.get("z", 0)) <= unlocked_zone)  # neue Runde: Holz aus Zone 25 bekäme niemand mehr
	for i in auf.size():
		if auf[i].k == "holz" and int(auf[i].z) < unlocked_zone - AUF_ALT and int(auf[i].have) == 0:  # so weit geht niemand mehr zurück
			auf[i] = _new_auftrag()
	while auf.size() < 3:
		auf.append(_new_auftrag())
	prog.auf = auf
	var today := _today()
	var g: Dictionary = prog.get("gross", {})
	if g.is_empty() or bool(g.done) and str(g.day) != today:
		prog.gross = {"day": today, "n": gross_menge(unlocked_zone), "have": 0, "done": false}
	var jid := int(Time.get_unix_time_from_system() / JZ_SECS)
	var pf: Dictionary = prog.get("pfad", {})
	if not pf.has("got") or int(pf.got) >= PFAD.size() and int(pf.get("jid", -1)) != jid:
		prog.pfad = {"jid": jid, "p": 0.0, "got": 0, "s": pfad_stufe(unlocked_zone)}
	sync_prog.rpc(prog)


## So viele Staemme will der Grossauftrag. Der Pruef-Spieler verkauft allein in Zone 3 etwa 450 je Stunde, in Zone 10 etwa 700, in Zone 20 etwa 350
static func gross_menge(z: int) -> int:
	return 800 + 160 * z


## So viele Punkte braucht eine der zehn Stufen vom Jahreszeiten-Pfad
static func pfad_stufe(z: int) -> int:
	return 100 + 40 * z


## --selftest (Runde 209): zu altes Holz fliegt vom Brett, Angefangenes bleibt, laufende Aufträge alter Spielstände behalten ihre Größe
func _auftraege_selbsttest() -> Array:
	var f := []
	var alt := [prog, unlocked_zone]
	prog = prog.duplicate(true)
	unlocked_zone = 10
	prog.auf = [{"k": "holz", "z": 7, "n": 4, "have": 0}, {"k": "holz", "z": 3, "n": 9, "have": 1}, {"k": "holz", "z": 8, "n": 9, "have": 0}]
	prog.gross = {"day": "2020-01-01", "n": 120, "have": 60, "done": false}
	prog.pfad = {"jid": 5, "p": 30.0, "got": 1}
	_ensure_auftraege()
	if prog.auf.size() != 3 or int(prog.auf[0].get("z", 10)) < 8 or int(prog.auf[1].z) != 3 or int(prog.auf[2].n) != 9:
		f.append("lieferungen %s" % [prog.auf])
	if int(prog.gross.n) != 120 or int(prog.gross.have) != 60 or prog.pfad.has("s") or int(prog.pfad.got) != 1:
		f.append("laufender Grossauftrag oder Pfad verloren %s %s" % [prog.gross, prog.pfad])
	_pfad_add(10.0)
	if int(prog.pfad.got) != 2:
		f.append("alter Pfad braucht jetzt mehr Punkte %s" % prog.pfad)
	prog.gross.done = true
	prog.pfad.got = PFAD.size()
	_ensure_auftraege()
	if int(prog.gross.n) != gross_menge(10) or int(prog.pfad.get("s", 0)) != pfad_stufe(10):
		f.append("neuer Grossauftrag oder Pfad %s %s" % [prog.gross, prog.pfad])
	prog = alt[0]
	unlocked_zone = alt[1]
	sync_prog.rpc(prog)
	return f


func _new_auftrag() -> Dictionary:
	if randf() < 0.6:
		var z := randi_range(maxi(1, unlocked_zone - 2), unlocked_zone)
		return {"k": "holz", "z": z, "n": randi_range(4, 9), "have": 0}
	return {"k": "item", "i": AUF_ITEMS[randi() % AUF_ITEMS.size()], "n": randi_range(2, 5), "have": 0}


func auftrag_text(a: Dictionary) -> String:
	if a.k == "holz":
		return "%d Stämme aus Zone %d (%s)" % [a.n, a.z, ZONES[int(a.z)].wood]
	return "%d x %s" % [a.n, sache(a.i, int(a.n))]


func auftrag_lohn(a: Dictionary) -> float:
	var ruhm: float = funktionen.kapitel.ruhm_lohn() if funktionen else 1.0  # Update 162: Berühmte bekommen bessere Aufträge
	if a.k == "holz":
		return zone_value(unlocked_zone) * int(a.n) * 3.0 * lohn_mult() * ruhm  # nicht der Wert von a.z: ein liegen gebliebener Zettel aus Zone 1 brachte in Zone 25 nichts
	return zone_value(unlocked_zone) * int(a.n) * 6.0 * lohn_mult() * ruhm


@rpc("any_peer", "call_local", "reliable")
func req_auftrag(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= prog.get("auf", []).size():
		return
	var sender := _sender()
	var p := _player(sender)
	if p == null or _flat(p.global_position).distance_to(_flat(AUF_POS)) > 5.0:
		return
	var a: Dictionary = prog.auf[i]
	var need: int = int(a.n) - int(a.have)
	var gave := 0
	if a.k == "holz":
		var keep := []
		for l in carry_list.get(sender, []):
			if gave < need and int(l[0]) == int(a.z):
				gave += 1
			else:
				keep.append(l)
		if gave > 0:
			_set_carry_list(sender, keep)
	else:
		gave = mini(need, int(inv.get(sender, {}).get(a.i, 0)))
		if gave > 0:
			_give(sender, a.i, -gave)
	if gave == 0:
		_tell(sender, "Dafür hast du nichts dabei: %s" % auftrag_text(a))
		return
	a.have = int(a.have) + gave
	if int(a.have) < int(a.n):
		_tell(sender, "Abgegeben: %d. Noch %d für diesen Auftrag." % [gave, int(a.n) - int(a.have)])
		sync_prog.rpc(prog)
		return
	var lohn := auftrag_lohn(a)
	money += lohn
	prog.auf[i] = _new_auftrag()
	prog.stempel = int(prog.get("stempel", 0)) + 1
	var msg := "Auftrag erledigt: %s! +%s Geld und ein Stempel (%d/%d)." % [auftrag_text(a), fmt(lohn), int(prog.stempel), STEMPEL_MAX]
	if int(prog.stempel) >= STEMPEL_MAX:
		prog.stempel = 0
		var karte := zone_value(unlocked_zone) * 120.0 * lohn_mult()
		money += karte
		_give(sender, "kiste", 1)
		_give(sender, "juwel", 1)
		msg = "STEMPELKARTE VOLL! +%s Geld, eine Fundkiste und ein Juwel!" % fmt(karte)
		play_fanfare.rpc()
	_pfad_add(10.0)
	_send_team(0, "")
	sync_prog.rpc(prog)
	tukan_fx.rpc(sender, msg)


## Host: Grossauftrag zaehlt verkaufte Staemme, der Pfad sammelt Punkte aus allem
func _auf_event(kind: String, amount: float) -> void:
	if kind == "holz" and prog.has("gross") and not bool(prog.gross.done):
		prog.gross.have = int(prog.gross.have) + int(amount)
		if int(prog.gross.have) >= int(prog.gross.n):
			prog.gross.done = true
			var b := zone_value(unlocked_zone) * maxf(250.0, int(prog.gross.n) * 0.1) * lohn_mult()
			money += b
			for pl in players_node.get_children():
				_give(pl.peer_id, "kiste", 1)
			_send_team(0, "GROSSAUFTRAG GESCHAFFT! %d Stämme verkauft. +%s Geld und eine Fundkiste für jeden!" % [int(prog.gross.n), fmt(b)])
			book_add("gross")
			play_fanfare.rpc()
		sync_prog.rpc(prog)
	match kind:
		"baeume":
			_pfad_add(amount)
		"special":
			_pfad_add(15.0 * amount)
		"affen":
			_pfad_add(3.0 * amount)


func _pfad_add(pts: float) -> void:
	if not multiplayer.is_server() or not prog.has("pfad"):
		return
	var pf: Dictionary = prog.pfad
	pf.p = float(pf.p) + pts * (1.5 if jahreszeit() == 0 else 1.0)
	var changed := false
	var stufe := float(pf.get("s", PFAD_STEP))
	while int(pf.got) < PFAD.size() and float(pf.p) >= stufe * (int(pf.got) + 1):
		var r: Array = PFAD[int(pf.got)]
		pf.got = int(pf.got) + 1
		changed = true
		var what := ""
		if r[0] == "geld":
			var g := zone_value(unlocked_zone) * float(r[1]) * maxf(1.0, stufe / PFAD_STEP * 0.25) * lohn_mult()
			money += g
			what = "%s Geld" % fmt(g)
		else:
			for pl in players_node.get_children():
				_give(pl.peer_id, r[0], int(r[1]))
			what = "%d x %s für jeden" % [int(r[1]), ITEMS[r[0]].name]
		_send_team(0, "%s-PFAD Stufe %d/%d: %s!" % [JZ_NAMES[jahreszeit()].to_upper(), int(pf.got), PFAD.size(), what])
	if changed:
		sync_prog.rpc(prog)


func _fill_auftraege() -> void:
	var jz := jahreszeit()
	overlay_title.text = "AUFTRÄGE"
	guistil.leiste(overlay_body, "Lieferungen")
	var auf: Array = prog.get("auf", [])
	for i in auf.size():
		var a: Dictionary = auf[i]
		var da := int(carry.get(_my_id(), 0)) if a.k == "holz" else int(my_inv.get(a.i, 0))
		var c: PanelContainer = guistil.kachel(overlay_body, "st_holzlager" if a.k == "holz" else "item_" + str(a.i), guistil.GOLD, auftrag_text(a), "Lohn: [b]%s Geld[/b] + 1 Stempel\n%s" % [fmt(auftrag_lohn(a)), ("Im Rucksack: %d Holz" if a.k == "holz" else "Du hast %d") % da],
			[["Abgeben", da > 0, func(): req_auftrag.rpc_id(1, i)]], "card", -1, true)
		guistil.balken(guistil.spalte(c), float(a.have), float(a.n), "%d / %d" % [int(a.have), int(a.n)])
	var ra: GridContainer = guistil.raster(overlay_body)
	var st := int(prog.get("stempel", 0))
	guistil.kachel(ra, "auftrag", guistil.GOLD, "Stempelkarte", "[b]%s%s[/b]\nVoll gibt es Geld, Kiste und Juwel." % ["●".repeat(st), "○".repeat(STEMPEL_MAX - st)], [])
	var g: Dictionary = prog.get("gross", {"n": 1, "have": 0, "done": false})
	var gk: PanelContainer = guistil.kachel(ra, "helfer0", guistil.GOLD, "Großauftrag fürs Team", "Geschafft! Um Mitternacht (echte Uhr) kommt ein neuer." if bool(g.done) else "Verkauft zusammen so viele Stämme. Lasst euch Zeit, er bleibt hängen, bis ihr fertig seid.", [], "card_max" if bool(g.done) else "card")
	if not bool(g.done):
		guistil.balken(guistil.spalte(gk), float(g.have), float(g.n), "%d / %d" % [mini(int(g.have), int(g.n)), int(g.n)])
	# Jahreszeiten-Pfad
	var left := JZ_SECS - int(Time.get_unix_time_from_system()) % JZ_SECS
	var pf: Dictionary = prog.get("pfad", {"p": 0.0, "got": 0})
	var got := int(pf.got)
	guistil.leiste(overlay_body, "%s  ·  noch %d h %02d min" % [JZ_NAMES[jz], left / 3600, (left % 3600) / 60])
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_card(overlay_body).add_child(v)
	guistil.absatz(v, "Jetzt gilt: [b]%s[/b]" % JZ_BONUS[jz])
	var pr := _row(v)
	for k in PFAD.size():
		var tr: Control = guistil.medaillon("item_" + PFAD[k][0] if PFAD[k][0] != "geld" else "st_truhe", guistil.GOLD, 60)
		tr.modulate = Color.WHITE if k < got else Color(0.75, 0.72, 0.68, 0.6)
		pr.add_child(tr)
	if got < PFAD.size():
		var stufe := float(pf.get("s", PFAD_STEP))
		guistil.balken(v, float(pf.p) - got * stufe, stufe, "%d / %d Punkte" % [int(pf.p) - got * int(stufe), int(stufe)], Color(0.95, 0.68, 0.22))
		guistil.absatz(v, "Der Pfad bleibt, bis ihr alle zehn Stufen geschafft habt.", 16)
	else:
		guistil.absatz(v, "Alles geschafft! Mit der nächsten Jahreszeit beginnt ein neuer Pfad.", 16)
	guistil.absatz(v, "Baum 1  ·  Fisch 2  ·  Affe 3  ·  Auftrag 10  ·  Spezialbaum 15 Punkte", 16)


# ---- Tukan-Bote: fliegt mit dem Brief zum Spieler

@rpc("authority", "call_local", "reliable")
func tukan_fx(peer: int, msg: String) -> void:
	if peer == _my_id():
		notify_local(msg)
	var p := _player(peer)
	if p == null or DisplayServer.get_name() == "headless" or local_player == null or p.global_position.distance_to(local_player.global_position) > 80.0:
		return
	var t := Node3D.new()
	add_child(t)
	var parts := {}
	for pn in ["TukanKoerper", "TukanFluegelL", "TukanFluegelR"]:
		var mi := MeshInstance3D.new()
		mi.mesh = glb_mesh("res://models/auftraege.glb", pn)
		mi.position = glb_pos("res://models/auftraege.glb", pn)
		t.add_child(mi)
		parts[pn] = mi
	t.scale = Vector3.ONE * 1.3
	var start: Vector3 = p.global_position + Vector3(-18, 16, -10)
	t.global_position = start
	var tw := t.create_tween()
	tw.tween_method(func(v: float):
		var target: Vector3 = p.global_position + Vector3(0.8, 2.6, 0) if is_instance_valid(p) else start
		var pos := start.lerp(target, v) + Vector3(0, sin(v * PI) * 3.0, 0)
		var dir := target - start
		t.global_position = pos
		t.rotation.y = atan2(-dir.x, -dir.z)
		var flap := sin(Time.get_ticks_msec() * 0.03) * 0.9
		parts.TukanFluegelL.rotation.z = flap
		parts.TukanFluegelR.rotation.z = -flap, 0.0, 1.0, 2.0)
	tw.tween_callback(func(): play_sfx("bird", t.global_position, 0.0, 0.7))
	tw.tween_method(func(v: float):  # flattert ueber dem Kopf
		if is_instance_valid(p):
			t.global_position = p.global_position + Vector3(0.8, 2.6 + sin(v * 12.0) * 0.15, 0)
		var flap := sin(Time.get_ticks_msec() * 0.04) * 0.9
		parts.TukanFluegelL.rotation.z = flap
		parts.TukanFluegelR.rotation.z = -flap, 0.0, 1.0, 2.5)
	tw.tween_method(func(v: float):
		t.global_position += Vector3(0.15, 0.12, -0.1) * v * 2.0
		var flap := sin(Time.get_ticks_msec() * 0.03) * 0.9
		parts.TukanFluegelL.rotation.z = flap
		parts.TukanFluegelR.rotation.z = -flap, 0.0, 1.0, 2.0)
	tw.tween_callback(t.queue_free)


# ---- Jahreszeiten-Optik, Sternschnuppen, Regenbogen (nur Bild, jeder fuer sich)

func _jz_tick(delta: float) -> void:
	var jz := jahreszeit()
	if jz != jz_shown and leaf_shader:
		if jz_shown >= 0 and in_game:
			notify_local("Die Jahreszeit wechselt: jetzt ist %s! Bonus: %s" % [JZ_NAMES[jz], JZ_BONUS[jz]])
			if multiplayer.multiplayer_peer and multiplayer.is_server():
				_ensure_auftraege()
		jz_shown = jz
		var tint: Color = JZ_TINT[jz] * (draussen.klima.blatt() if draussen else Color.WHITE)  # Update 122: Trockenzeit gelber
		leaf_shader.set_shader_parameter("tint", tint)
	if not in_game or local_player == null or DisplayServer.get_name() == "headless":
		return
	if world_event != last_event_seen:  # nach dem Gewitter kommt der Regenbogen
		if last_event_seen == "gewitter":
			_spawn_rainbow()
		last_event_seen = world_event
	if rainbow:
		rainbow_t -= delta
		var a := clampf(minf(rainbow_t / 8.0, (90.0 - rainbow_t) / 6.0), 0.0, 1.0)
		for c in rainbow.get_children():
			c.material_override.albedo_color.a = 0.32 * a
		if rainbow_t <= 0.0:
			rainbow.queue_free()
			rainbow = null
	if is_night():
		star_acc -= delta * (2.5 if jz == 3 else 1.0)
		if star_acc <= 0.0:
			star_acc = randf_range(25.0, 50.0)
			_shooting_star()


func _shooting_star() -> void:
	var me := local_player.global_position
	var a := randf() * TAU
	var start := me + Vector3(cos(a) * 120.0, 110.0 + randf() * 30.0, sin(a) * 120.0)
	var dir := Vector3(-cos(a), -0.25, -sin(a)).rotated(Vector3.UP, randf_range(-0.6, 0.6)).normalized()
	var s := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.6, 0.6, 9.0)
	s.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 0.95, 0.75)
	s.material_override = m
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	s.global_position = start
	s.look_at(start + dir, Vector3.UP)
	var tw := s.create_tween()
	tw.tween_property(s, "global_position", start + dir * 160.0, 1.4)
	tw.parallel().tween_property(s, "scale", Vector3(0.2, 0.2, 0.4), 1.4)
	tw.tween_callback(s.queue_free)
	if local_player.pitch > 0.15:
		notify_local("Eine Sternschnuppe! Wünsch dir was...")


func _spawn_rainbow() -> void:
	if rainbow:
		rainbow.queue_free()
	rainbow = Node3D.new()
	add_child(rainbow)
	var me := local_player.global_position
	var fw := Vector3(0, 0, -1).rotated(Vector3.UP, local_player.yaw)
	rainbow.global_position = Vector3(me.x, 0, me.z) + fw * 170.0
	rainbow.basis = Basis.looking_at(-fw, Vector3.UP)
	var cols := [Color(0.9, 0.2, 0.2), Color(1, 0.55, 0.15), Color(1, 0.9, 0.25), Color(0.3, 0.85, 0.3), Color(0.3, 0.6, 1.0), Color(0.45, 0.3, 0.9), Color(0.7, 0.35, 0.85)]
	for k in cols.size():
		var tm := TorusMesh.new()
		tm.inner_radius = 92.0 - k * 3.0
		tm.outer_radius = 95.0 - k * 3.0
		tm.rings = 96
		tm.ring_segments = 6
		var mi := MeshInstance3D.new()
		mi.set_meta("eigen", true)  # Update 129: blendet ein/aus, Material nicht teilen
		mi.mesh = tm
		mi.rotation.x = PI / 2  # Ring steht aufrecht, die untere Haelfte steckt im Boden
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(cols[k].r, cols[k].g, cols[k].b, 0.0)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rainbow.add_child(mi)
	rainbow_t = 90.0
	notify_local("Ein Regenbogen nach dem Gewitter!")


# ---------------------------------------------------------------- Update 43: Neue Inseln hinter dem Mega-Baum
# Nach dem ersten Sieg (oder ab Saison 2) bringt ein Floss das Team zu vier Inseln im Meer nordlich der Mauer:
# Dschungel-Dorf (Hafen, Pfahlhaeuser, Aussichtsturm) und per Haengebruecke Riesenpilz-Wald, Versteinerter Wald
# und Schnee-Berg (Seilbahn vom Gipfel zurueck ins Dorf). Insel-Baeume wachsen nach und sind doppelt so viel wert
# wie eure beste Zone. Der Mega-Baum faellt jetzt in vier Phasen.

const INSEL_MULT := 2.0
const INSEL_REGROW := 90.0
const INSEL_DZ := -912  # Update 49: Inseln liegen mit der groesseren Karte weiter im Norden
const INSEL_ITEM_CHANCE := 0.08
const INSELN := [  # Index 0 = Dorf; Index k = t_zone MAX_ZONE + k
	{"name": "Dschungel-Dorf", "pos": Vector3(0, 0, -1322), "r": 26.0, "item": "", "col": Color(0.42, 0.66, 0.28), "tex": "halme"},
	{"name": "Riesenpilz-Wald", "pos": Vector3(-84, 0, -1368), "r": 32.0, "item": "sporen", "col": Color(0.45, 0.6, 0.34), "tex": "halme"},
	{"name": "Versteinerter Wald", "pos": Vector3(0, 0, -1412), "r": 32.0, "item": "fossil", "col": Color(0.6, 0.6, 0.5), "tex": "halme"},
	{"name": "Schnee-Berg", "pos": Vector3(98, 0, -1378), "r": 46.0, "item": "eiskristall", "col": Color(0.93, 0.96, 1.0), "tex": ""},
]
const FLOSS_POS := Vector3(16, 0, -1208)        # Floss-Rampe im Camp-Gebiet, gleich beim Mega-Baum
const SEA_A := Vector3(10, -0.05, -1262)        # hier legt das Floss hinter der Mauer ab
const DOCK_END := Vector3(10, 0, -1287)         # Ende vom Steg am Dorf
const TURM_POS := Vector3(-12, 0, -1310)
const BERG_SCALE := 1.6
const BERG_TOP := 13.4 * BERG_SCALE
const SEIL_TAL := Vector3(10, 0, -1314)         # Seilbahn-Station im Dorf
var trees_base := 0
var baumdatei: Array = []  # BAUMLISTE, solange die Welt gebaut wird
var insel_water: MeshInstance3D
var fade_rect: ColorRect
var ride_vis: Node3D
var ride_off := Vector3.ZERO
var ride_kind := ""
var rolle: Node3D


func inseln_open() -> bool:
	return bool(prog.get("inseln", false)) or season >= 2


func seil_top() -> Vector3:
	return INSELN[3].pos + Vector3(0, BERG_TOP, 0)


func _tz_locked(i: int) -> bool:
	var z: int = t_zone[i]
	if z == 0:
		return not hain_open
	if z > MAX_ZONE:
		return not inseln_open()
	return z > unlocked_zone


## Baeume auf den drei Wald-Inseln (deterministisch, haengen hinter allen alten Baeumen)
func _insel_trees(rng: RandomNumberGenerator) -> void:
	var g := 7.5  # luftig, damit Sonne auf den Boden kommt
	for k in range(1, INSELN.size()):
		var isl: Dictionary = INSELN[k]
		var c: Vector3 = isl.pos
		var to_dorf: Vector3 = (_flat(INSELN[0].pos) - _flat(c)).normalized()
		var rr: float = 39.5 if k == 3 else 9.0
		while rr < isl.r - 2.5:
			var n := int(TAU * rr / g)
			var a0 := rng.randf() * TAU
			for j in n:
				var a := a0 + TAU * j / n
				var p := c + Vector3(cos(a) * rr, 0, sin(a) * rr) + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
				var roll := rng.randf()
				var along := (p - c).dot(to_dorf)
				var side := ((p - c) - to_dorf * along).length()
				if roll < 0.08 or (along > 0.0 and side < 3.8):  # Weg von der Bruecke frei
					continue
				_add_tree(p, MAX_ZONE + k, 0 if roll < 0.5 else (1 if roll < 0.85 else 2), rng.randf() * TAU)
			rr += g


## Gras und Flecken, linear wie im Shader
static func insel_farben(isl: Dictionary) -> Array[Color]:
	return [(isl.col as Color).srgb_to_linear(), (isl.col as Color).lerp(Color(0.8, 0.7, 0.42), 0.45).srgb_to_linear()]


func _insel_mat(isl: Dictionary) -> Material:
	if isl.tex == "":  # Schnee
		var m := _mat(isl.col)
		m.uv1_world_triplanar = true
		return m
	if boden_bild:  # Runde 203: am Handy liegt auch der Insel-Boden als fertiges Bild da
		return boden_bild.stoff
	var bm: ShaderMaterial = boden_mat.duplicate()  # gleicher Boden wie im Wald, eigene Farbe
	var farben := insel_farben(isl)
	var hell := farben[0]
	var fleck := farben[1]
	var t := PackedVector3Array()
	var f := PackedColorArray()
	for z in MAX_ZONE + 2:
		t.append(Vector3(hell.r, hell.g, hell.b))
		f.append(Color(fleck.r, fleck.g, fleck.b, 0.3))
	bm.set_shader_parameter("ztint", t)
	bm.set_shader_parameter("zpatch", f)
	return bm


func _insel_part(mesh_name: String, pos: Vector3, rot := 0.0, sc := 1.0, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh("res://models/inseln.glb", mesh_name)  # art/inseln.py
	mi.transform = Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * sc), pos)
	add_child(mi)
	if solid and mi.mesh:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		body.add_child(cs)
		mi.add_child(body)
	return mi


func _solid_box(size: Vector3, xf: Transform3D) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.transform = xf
	body.add_child(cs)
	add_child(body)


func _build_inseln() -> void:
	# Meer mit Wellen + Meeresboden (wer reinfaellt, wird rausgefischt)
	insel_water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(MEER_X * 2.0, 1100)
	pm.subdivide_width = 80
	pm.subdivide_depth = 90
	insel_water.mesh = pm
	insel_water.position = Vector3(0, -0.45, -1540)
	insel_water.material_override = water_mat(0.12)
	insel_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(insel_water)
	_solid_box(Vector3(MEER_X * 2.0, 2, 1100), Transform3D(Basis(), Vector3(0, -9, -1540)))
	# Floss-Rampe am Mega-Baum
	var fr := _insel_part("Floss", FLOSS_POS + Vector3(0, 0.25, 0), 0.0)
	for k in 3:
		var roll := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.16
		cm.bottom_radius = 0.16
		cm.height = 3.2
		roll.mesh = cm
		roll.material_override = _mat(Color(0.45, 0.3, 0.17))
		roll.transform = Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(0, -0.12, -1.3 + k * 1.3))
		fr.add_child(roll)
	_label("ZU DEN INSELN", FLOSS_POS + Vector3(0, 3.6, 2.4), self, 70)
	# Inseln
	for k in INSELN.size():
		var isl: Dictionary = INSELN[k]
		var mi := _insel_part("Insel", isl.pos, 0.0)
		mi.scale = Vector3(isl.r, 1.0, isl.r)
		if mi.mesh:
			for si in mi.mesh.get_surface_count():
				var smat := mi.mesh.surface_get_material(si)
				if smat and smat.resource_name == "InselTop":
					mi.set_surface_override_material(si, _insel_mat(isl))
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = isl.r
		cyl.height = 4.0
		cs.shape = cyl
		body.position = isl.pos + Vector3(0, -2.0, 0)
		body.add_child(cs)
		add_child(body)
		_label(str(isl.name).to_upper(), isl.pos + (_flat(INSELN[0].pos) - _flat(isl.pos)).normalized() * (isl.r - 3.0) + Vector3(0, 4.2, 0) if k > 0 else DOCK_END + Vector3(0, 3.4, -1.0), self, 80)
		if k > 0:
			_build_bruecke(k)
	# Dorf: Steg, Floss, Pfahlhaeuser, Aussichtsturm, Seilbahn-Station
	var dorf: Vector3 = INSELN[0].pos
	_insel_part("Steg", DOCK_END + Vector3(0, 0.12, 1.0), 0.0)
	_solid_box(Vector3(2.6, 0.3, 12.0), Transform3D(Basis(), DOCK_END + Vector3(0, -0.05, -5.0)))
	_insel_part("Floss", DOCK_END + Vector3(2.6, -0.25, 0.5), 0.15)
	for h in [[Vector3(16, 0, -2), -1.0]]:  # die anderen drei Häuser sind begehbar, siehe inseldorf.gd
		var hp: Vector3 = dorf + h[0]
		_insel_part("Pfahlhaus", hp, h[1])
		_solid_box(Vector3(4.4, 6.0, 4.4), Transform3D(Basis(Vector3.UP, h[1]), hp + Vector3(0, 3.0, 0)))
	_insel_part("Turm", TURM_POS, 0.0)
	_solid_box(Vector3(4.6, 0.3, 4.6), Transform3D(Basis(), TURM_POS + Vector3(0, 10.0, 0)))
	for c in [Vector3(1.6, 6, 1.6), Vector3(-1.6, 6, 1.6), Vector3(1.6, 6, -1.6), Vector3(-1.6, 6, -1.6)]:
		_solid_box(Vector3(0.3, 12, 0.3), Transform3D(Basis(), TURM_POS + c))
	# Riesenpilz-Wald: riesige Deko-Pilze in der Mitte (leuchten nachts)
	var pz: Vector3 = INSELN[1].pos
	for d in [[Vector3(0, 0, 0), 1.6, 0], [Vector3(4.5, 0, 2.5), 1.0, 1], [Vector3(-3.5, 0, 3.5), 0.8, 0], [Vector3(-2.5, 0, -4.5), 1.2, 1], [Vector3(3.0, 0, -3.5), 0.6, 0]]:
		var pm2 := _insel_part("Riesenpilz" if d[2] == 0 else "Riesenpilz2", pz + d[0], randf() * TAU, d[1])
		_solid_box(Vector3(1.6, 8.0, 1.6) * d[1], Transform3D(Basis(), pz + d[0] + Vector3(0, 4.0 * d[1], 0)))
	# Versteinerter Wald: Fossil in der Mitte, Steinstuempfe drumherum
	var sz: Vector3 = INSELN[2].pos
	_insel_part("Fossil", sz + Vector3(0, -0.3, 0), 0.7, 1.0, true)
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		_insel_part("Steinstumpf" if k % 2 else "Steinstumpf2", sz + Vector3(cos(a), 0, sin(a)) * 6.6, a, 0.9, true)
	# Schnee-Berg mit Seilbahn
	var bz: Vector3 = INSELN[3].pos
	schneeberg = preload("res://schneeberg.gd").new()  # Runde 196: Weg zum Gipfel, Mammut im Eis, Gipfelglocke
	schneeberg.name = "Schneeberg"
	schneeberg.main = self
	add_child(schneeberg)
	schneeberg.bauen()
	var top := seil_top()
	var tal := SEIL_TAL
	var dirv := _flat(tal) - _flat(top)
	var yaw := atan2(dirv.x, dirv.z)
	_insel_part("Seilstation", top, yaw)
	_insel_part("Seilstation", tal, yaw)
	var a3 := top + Vector3(0, 4.3, 0)
	var b3 := tal + Vector3(0, 4.3, 0)
	var segs := 24
	for k in segs:
		var p0: Vector3 = _seil_at(a3, b3, float(k) / segs)
		var p1: Vector3 = _seil_at(a3, b3, float(k + 1) / segs)
		var rope := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 0.07, p0.distance_to(p1) + 0.05)
		rope.mesh = bm
		rope.material_override = _mat(Color(0.25, 0.22, 0.2))
		rope.transform = Transform3D(Basis.looking_at(p1 - p0, Vector3.UP), (p0 + p1) * 0.5)
		add_child(rope)
	rolle = _insel_part("Rolle", a3, yaw)
	if DisplayServer.get_name() == "headless":
		return
	var snow := CPUParticles3D.new()  # leiser Schneefall ueber dem Berg
	snow.amount = 220
	snow.lifetime = 7.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(INSELN[3].r, 1, INSELN[3].r)
	snow.direction = Vector3.DOWN
	snow.gravity = Vector3(0, -1.2, 0)
	snow.initial_velocity_min = 0.5
	snow.initial_velocity_max = 1.2
	var sm := BoxMesh.new()
	sm.size = Vector3.ONE * 0.12
	snow.mesh = sm
	snow.material_override = _mat(Color(1, 1, 1))
	snow.position = bz + Vector3(0, 22, 0)
	add_child(snow)


func _seil_at(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(b, t) - Vector3(0, 2.2 * sin(PI * t), 0)


func _strecke(a: Vector3, b: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5)


## Haengebruecke vom Dorf zur Insel k: Bretter im flachen Bogen, Pfosten, Seil-Gelaender, unsichtbare Seitenwaende
func _build_bruecke(k: int) -> void:
	var a: Vector3 = INSELN[0].pos
	var b: Vector3 = INSELN[k].pos
	var dir := (_flat(b) - _flat(a)).normalized()
	var p0: Vector3 = a + dir * (float(INSELN[0].r) - 2.0)
	var p1: Vector3 = b - dir * (float(INSELN[k].r) - 2.0)
	var blen := p0.distance_to(p1)
	var n := int(blen / 0.42)
	var bas := Basis.looking_at(dir, Vector3.UP)
	var deck := func(t: float) -> Vector3: return p0.lerp(p1, t) + Vector3(0, 0.12 + 1.1 * sin(PI * t), 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = glb_mesh("res://models/inseln.glb", "Planke")
	mm.instance_count = n
	for i in n:
		var t := (i + 0.5) / n
		var tilt := atan(1.1 * PI / blen * cos(PI * t))
		mm.set_instance_transform(i, Transform3D(bas * Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, randf_range(-0.04, 0.04)), deck.call(t)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	var steps := int(blen / 1.5)
	var seil := func(i: int, sgn: float) -> Vector3:  # hängt zwischen den Pfosten (alle vier Schritte) durch
		return deck.call(float(i) / steps) + bas.x * sgn * 0.95 + Vector3(0, 1.22 - 0.42 * sin(PI * (i % 4) / float(clampi(steps - i / 4 * 4, 1, 4))), 0)
	for i in steps:
		var ta := float(i) / steps
		var tb := float(i + 1) / steps
		var da: Vector3 = deck.call(ta)
		var db: Vector3 = deck.call(tb)
		var seg := Basis.looking_at(db - da, Vector3.UP)
		var mid := (da + db) * 0.5
		_solid_box(Vector3(1.8, 0.3, da.distance_to(db) + 0.15), Transform3D(seg, mid - seg.y * 0.12))
		for sgn in [-1.0, 1.0]:
			_solid_box(Vector3(0.2, 2.0, da.distance_to(db) + 0.1), Transform3D(seg, mid + seg.x * sgn * 0.95 + Vector3(0, 1.0, 0)))
			var rope := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.06, 0.06, da.distance_to(db) + 0.04)
			rope.mesh = bm
			rope.material_override = _mat(Color(0.78, 0.66, 0.42))
			rope.transform = _strecke(seil.call(i, sgn), seil.call(i + 1, sgn))
			add_child(rope)
		if i % 4 == 0 or i == steps - 1:
			for sgn in [-1.0, 1.0]:
				_insel_part("Pfosten", (da if i % 4 == 0 else db) + bas.x * sgn * 0.95 - Vector3(0, 0.2, 0), 0.0)


## Host: Platz fuer die Floss-Rampe
func _clear_floss() -> void:
	if not multiplayer.is_server():
		return
	if draussen:
		draussen.insel.roden()  # Update 166: Werft
		draussen.spaet.dinge[25].fall.roden()  # Update 185: hier liegt der Mega-Baum
	var ids := _clear_ids(FLOSS_POS, 7.0)
	for i in ids:
		t_state[i] = 2
	if not ids.is_empty():
		set_tree_states.rpc(ids, 2)


func _insel_use(t: Array) -> void:
	match t[0]:
		"floss":
			if t[1] == 1:
				_fade(func(): teleport_to(FLOSS_POS + Vector3(0, 0, 4.0)))
			elif not inseln_open():
				notify_local("Das Floß legt erst ab, wenn ihr am Mega-Baum fertig seid.")
			else:
				_fade(func(): _ride_start("floss", SEA_A, DOCK_END + Vector3(0, -0.05, 3.5), 5.0, 0.0))
		"turm":
			local_player.global_position = TURM_POS + Vector3(0.8, 10.4, 0.8)
			local_player.velocity = Vector3.ZERO
			play_sfx("pop", null, -4.0, 0.7)
			notify_local("Was für eine Aussicht!  Links Riesenpilze, geradeaus Steinwald, rechts der Schnee-Berg.")
			req_insel.rpc_id(1, "aussicht")
		"seilbahn":
			var a3 := seil_top() + Vector3(0, 4.3, 0)
			var b3 := SEIL_TAL + Vector3(0, 4.3, 0)
			_ride_start("seil", a3 - Vector3(0, 3.0, 0), b3 - Vector3(0, 3.0, 0), 8.0, 2.2)
			req_insel.rpc_id(1, "seilbahn")


## Schwarzblende, in der Mitte passiert der Ortswechsel
func _fade(mid: Callable) -> void:
	if fade_rect == null:
		fade_rect = ColorRect.new()
		fade_rect.color = Color(0, 0, 0, 0)
		fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		randlos(fade_rect)
		ui_root.add_child(fade_rect)
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.35)
	tw.tween_callback(mid)
	tw.tween_interval(0.25)
	tw.tween_property(fade_rect, "color:a", 0.0, 0.5)


func _ride_start(kind: String, a: Vector3, b: Vector3, dur: float, sag: float) -> void:
	if local_player == null:
		return
	open_overlay("")
	build_all_near(b)
	ride_kind = kind
	local_player.ride_a = a
	local_player.ride_b = b
	local_player.ride_dur = dur
	local_player.ride_sag = sag
	local_player.ride_t = 0.0
	local_player.global_position = a
	if kind == "floss":
		if ride_vis == null:
			ride_vis = _insel_part("Floss", a, 0.0)
		ride_off = Vector3(0.3, -0.22, 0.4)
		ride_vis.visible = true
		play_sfx("kette", a, -2.0, 0.8)
		funktionen.team.floss_los()  # Update 161: im Takt paddeln
	else:
		ride_vis = null
		play_sfx("pop", null, -4.0, 0.6)


## player.gd meldet: Fahrt zu Ende
func ride_done() -> void:
	if ride_kind == "floss":
		local_player.global_position = DOCK_END + Vector3(0, 0.6, 0.5)
		if is_instance_valid(ride_vis):
			ride_vis.visible = false
		notify_local("Willkommen im Dschungel-Dorf!  Hängebrücken führen zu den drei Wald-Inseln.")
		req_insel.rpc_id(1, "inseln")
	elif ride_kind == "lore":
		minen2.lore_done()  # Update 67
	elif ride_kind == "spaet":
		draussen.spaet.fahrt_ende()  # Update 149
	elif ride_kind == "pilz":
		draussen.neu.teile.pilze.fahrt_ende()  # Update 168
	elif ride_kind == "seil":
		play_sfx("pop", null, -4.0, 0.9)
		if is_instance_valid(rolle):
			rolle.global_position = seil_top() + Vector3(0, 4.3, 0)
	ride_kind = ""


@rpc("any_peer", "call_local", "reliable")
func req_insel(what: String) -> void:
	if not multiplayer.is_server() or not inseln_open() or not what in ["inseln", "aussicht", "seilbahn"]:
		return
	var s := _sender()
	if not await netzwelt.war_bei(s, {"inseln": DOCK_END, "aussicht": TURM_POS, "seilbahn": seil_top()}[what], 6.0):
		return
	if not prog.get("book", {}).has(what):
		book_add(what)
		if what == "aussicht":
			money += 40.0 * zone_value(unlocked_zone) * lohn_mult()
			_tell(s, "Aussicht entdeckt: +%s Geld" % fmt(40.0 * zone_value(unlocked_zone) * lohn_mult()))


func _insel_tick(delta: float) -> void:
	if not in_game or local_player == null or not is_instance_valid(local_player):
		return
	if ride_kind == "floss" and is_instance_valid(ride_vis):
		ride_vis.global_position = local_player.global_position + (Vector3(0.0, -0.22, 1.7) if local_player.first_person else ride_off)  # Ich-Sicht: vorne am Bug, sonst hängt das Segel vor den Augen
		ride_vis.rotation.z = sin(Time.get_ticks_msec() * 0.003) * 0.04
	elif ride_kind == "seil" and is_instance_valid(rolle):
		rolle.global_position = local_player.global_position + Vector3(0, 3.0, 0)
	var gp := local_player.global_position
	if gp.z < -330.0 and gp.y < -1.2 and ride_kind == "" and not draussen.insel.eigenes_wasser(gp):  # ins Meer gefallen: ein Fischer zieht dich raus
		teleport_to(DOCK_END + Vector3(0, 0, -2))
		notify_local("Platsch!  Ein netter Fischer hat dich rausgezogen.")
	if insel_water and Engine.get_process_frames() % 30 == 0:
		insel_water.visible = gp.z < -150.0


const WATER_SHADER := """
shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
// Update 52 (Adrian: "wasser besser"): Pixel-Wellen in 5 Stufen, Himmel spiegelt am Rand, Glitzern, leicht durchsichtig
uniform vec3 deep = vec3(0.04, 0.2, 0.34);
uniform vec3 shallow = vec3(0.12, 0.45, 0.52);
uniform vec3 sky = vec3(0.55, 0.78, 0.92);
uniform float amp = 0.12;
uniform float alpha = 0.9;
uniform float pegel = 0.0;
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(wp.x * 0.15 + TIME * 1.2) * 0.12 + cos(wp.z * 0.11 + TIME * 0.9) * 0.1) * amp / 0.12 + pegel;
}
void fragment() {
	vec2 cell = floor(wp.xz * 8.0);
	vec2 q = cell / 8.0;
	float n1 = sin(q.x * 0.9 + q.y * 0.4 + TIME * 1.3) * sin(q.y * 0.8 - q.x * 0.3 - TIME * 1.0);
	float n2 = sin(q.x * 2.3 - TIME * 2.1 + sin(q.y * 1.7)) * 0.5;
	float n = n1 * 0.7 + n2 * 0.3;
	float st = floor((0.5 + 0.5 * n) * 5.0) / 4.0;
	vec3 col = mix(deep, shallow, st);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col = mix(col, sky, fres * 0.35);
	if (n > 0.72 && h21(cell + floor(TIME * 2.5)) > 0.8) {
		col = vec3(0.92, 0.98, 1.0);
	}
	ALBEDO = col;
	ROUGHNESS = 0.22;
	SPECULAR = 0.45;
	ALPHA = mix(alpha, 1.0, fres);
}
"""
var _water_mats := {}


## Update 52: gemeinsames Wasser-Material (Teiche aus den Modellen klein gewellt, Meer gross)
func water_mat(amp: float, dark := false) -> ShaderMaterial:
	var k := "%.2f%s" % [amp, dark]
	if not _water_mats.has(k):
		var sh := Shader.new()
		sh.code = WATER_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("amp", amp)
		if amp < 0.05:  # Teiche: nicht durchsichtig, sonst scheint der helle Boden durch
			m.set_shader_parameter("alpha", 1.0)
		if dark:
			m.set_shader_parameter("deep", Vector3(0.02, 0.13, 0.24))
			m.set_shader_parameter("shallow", Vector3(0.07, 0.32, 0.4))
		_water_mats[k] = m
	return _water_mats[k]


## Alle stehenden Baeume im Umkreis, auch in noch gesperrten Zonen (zum Roden von Plaetzen)
func _clear_ids(pos: Vector3, r: float) -> PackedInt32Array:
	var ids := PackedInt32Array()
	var c := Vector2i(floori(pos.x / CHUNK), floori(pos.z / CHUNK))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for i in chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if t_state[i] == 0 and _flat(pos).distance_to(tree_pos(i)) < r + tree_r(i):
					ids.append(i)
	return ids


# ---------------------------------------------------------------- Update 44: Minen & Zwergen-Hoehlen
# Mineneingang in Zone 4 (Foerderkorb). Drei Etagen tief unten (weit weg auf der Karte, unter einer Felskuppel):
# 1 Kupfer-Stollen (Zone 6), 2 Zwergen-Hallen mit alter Zwergen-Schmiede (Zone 10), 3 Lava- und Kristallhoehle (Zone 15).
# Erzadern mit der Axt abbauen (wachsen nach). Erze -> Zwergen-Schmiede: Wetzstein (+Axt-Schaden), Erz-Klinge
# (+Waffen-Schaden), Zwergen-Ruestung (Baeume quetschen kaum), Grubenhelm (Licht + mehr Erz). Fledermaeuse sind nur Deko
# und erschrecken einen. Ab und zu oeffnet sich in Etage 3 die Gruft: untote Zwerge schubsen (tun nicht weh).

const MINE_POS := Vector3(-38, 0, 517)
const CAVE_R := 26.0
const ETAGEN := [
	{"name": "Kupfer-Stollen", "zone": 6, "ores": ["kupfer", 12], "ores2": ["kupfer", 0], "rare": "bernstein", "light": Color(1.0, 0.72, 0.42)},
	{"name": "Zwergen-Hallen", "zone": 10, "ores": ["eisen", 9], "ores2": ["kupfer", 4], "rare": "bernstein", "light": Color(0.75, 0.85, 1.0)},
	{"name": "Lava- und Kristallhöhle", "zone": 15, "ores": ["gluterz", 8], "ores2": ["kristall", 5], "rare": "relikt", "light": Color(1.0, 0.5, 0.25)},
]
const ORE_MESH := {"kupfer": "ErzKupfer", "eisen": "ErzEisen", "gluterz": "ErzGlut", "kristall": "Kristallader"}
const ORE_RESPAWN := 150.0
const ORE_RARE := 0.12
const ZW := {  # Zwergen-Schmiede: Kosten je Stufe
	"wetz": {"name": "Wetzstein der Zwerge", "txt": "+8 %% Axt-Schaden je Stufe", "icon": "zwerge", "cost": [{"kupfer": 8}, {"kupfer": 10, "eisen": 8}, {"eisen": 12, "gluterz": 8}]},
	"klinge": {"name": "Erz-Klinge", "txt": "+1 Schaden für alle Waffen je Stufe", "icon": "item_eisen", "cost": [{"eisen": 8}, {"eisen": 10, "gluterz": 6}, {"gluterz": 10, "kristall": 3}]},
	"ruestung": {"name": "Zwergen-Rüstung", "txt": "Fallende Bäume quetschen dich kaum noch", "icon": "item_relikt", "cost": [{"eisen": 15, "relikt": 1}]},
	"helm": {"name": "Grubenhelm", "txt": "Licht in der Mine und +1 Erz pro Ader", "icon": "helm", "cost": [{"kupfer": 6, "bernstein": 1}]},
}
const GRUFT_EVERY := 600.0
const SKEL_LIFE := 180.0
var ore_pos := PackedVector3Array()
var ore_kind := PackedStringArray()
var ore_cave := PackedInt32Array()
var ore_hp := PackedFloat32Array()
var ore_state := PackedInt32Array()
var ore_nodes: Array = []
var bats: Array = []
var lava_pools: Array = []  # [Mitte, Radius]
var skels: Array = []        # Host: {pos, hp, t, boo}; Client: Knoten in skel_nodes
var skel_nodes: Array = []
var gruft_t := 300.0
var skel_sync_t := 0.0
var cave_was := -1


const CAVE_X := 4000.0  # Update 50: Hoehlen weit hinter dem (jetzt krummen) Kartenrand


func cave_center(k: int) -> Vector3:
	return Vector3(CAVE_X + 300.0 * k, 0, 0)


func cave_of(p: Vector3) -> int:
	if p.x < CAVE_X - 200.0:
		return -1
	return clampi(int(roundf((p.x - CAVE_X) / 300.0)), 0, ETAGEN.size() - 1)


func korb_pos(k: int) -> Vector3:
	return cave_center(k) + Vector3(0, 0, CAVE_R - 5.0)


func mine_dir() -> Vector3:
	return (_flat(CENTER) - _flat(MINE_POS)).normalized()


func mine_door() -> Vector3:
	return MINE_POS + mine_dir() * 12.0


func amboss_pos() -> Vector3:
	return cave_center(1) + Vector3(0, 0, -4)


func zw_lvl(k: String) -> int:
	return int(prog.get("zw", {}).get(k, 0))


func _mine_part(mesh_name: String, pos: Vector3, rot := 0.0, sc := 1.0, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh("res://models/minen.glb", mesh_name)  # art/minen.py
	mi.transform = Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * sc), pos)
	add_child(mi)
	if solid and mi.mesh:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		body.add_child(cs)
		mi.add_child(body)
	return mi


func _yaw_to(from: Vector3, to: Vector3) -> float:
	var d := _flat(to) - _flat(from)
	return atan2(-d.x, -d.z)


func _build_minen() -> void:
	# Eingang oben im Wald
	var d := mine_dir()
	var yaw := atan2(-d.x, -d.z)
	_mine_part("Mineneingang", MINE_POS, yaw, 1.0, true)
	var right := d.cross(Vector3.UP)
	_mine_part("Foerderturm", MINE_POS + right * 9.0 + d * 5.0, yaw, 1.0)
	_solid_box(Vector3(3.6, 9, 2.4), Transform3D(Basis(Vector3.UP, yaw), MINE_POS + right * 9.0 + d * 5.0 + Vector3(0, 4.5, 0)))
	_mine_part("Lore", MINE_POS + d * 14.0 + right * 0.0, yaw + 0.1, 1.0)
	for k in 3:
		_mine_part("Schiene", MINE_POS + d * (17.0 + k * 2.0), yaw)
	_label("MINE", MINE_POS + d * 10.4 + Vector3(0, 5.6, 0), self, 110)
	# Etagen
	var rng := RandomNumberGenerator.new()
	rng.seed = 4444
	for k in ETAGEN.size():
		_build_cave(k, rng)


func _build_cave(k: int, rng: RandomNumberGenerator) -> void:
	var c := cave_center(k)
	var e: Dictionary = ETAGEN[k]
	_mine_part("Hoehle", c, 0.0, 1.0, true)
	_mine_part("Hoehlenboden", c, 0.0)
	var cfloor := StaticBody3D.new()
	var fcs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = CAVE_R + 1.0
	cyl.height = 2.0
	fcs.shape = cyl
	cfloor.position = c + Vector3(0, -1.0, 0)
	cfloor.add_child(fcs)
	add_child(cfloor)
	# Foerderkorb unten
	var kp := korb_pos(k)
	_mine_part("Stuetze", kp + Vector3(0, 0, 1.5), 0.0)
	_mine_part("Lore", kp + Vector3(3.0, 0, 0.5), 0.3)
	for j in 3:
		_mine_part("Schiene", kp + Vector3(3.0, 0, 2.5 - j * 2.0), 0.0)
	_label("FÖRDERKORB  [E]", kp + Vector3(0, 5.6, 1.5), self, 70)
	_label("ETAGE %d: %s" % [k + 1, str(e.name).to_upper()], c + Vector3(0, 9.5, CAVE_R - 9.0), self, 90)
	# Licht
	for j in 5:
		var a := TAU * j / 5.0 + 0.3
		var lp := c + Vector3(cos(a), 0, sin(a)) * (CAVE_R - 6.0)
		_mine_part("Stuetze", lp, -a + PI / 2)
		var l := OmniLight3D.new()
		l.light_color = e.light
		l.light_energy = 5.0
		l.omni_range = 18.0
		l.position = lp + Vector3(0, 4.0, 0)
		add_child(l)
	var mid := OmniLight3D.new()
	mid.light_color = e.light
	mid.light_energy = 2.4
	mid.omni_range = 26.0
	mid.position = c + Vector3(0, 9.0, 0)
	add_child(mid)
	# Tropfsteine und Stalagmiten
	for j in 18:
		var a := rng.randf() * TAU
		var r := rng.randf_range(6.0, CAVE_R - 4.0)
		var pp := c + Vector3(cos(a) * r, 0, sin(a) * r)
		var top := 14.5 - 9.5 * pow(r / 27.0, 2.0)
		_mine_part("Tropfstein", pp + Vector3(0, top, 0), a, rng.randf_range(0.7, 1.4))
	for j in 10:
		var a := rng.randf() * TAU
		var pp := c + Vector3(cos(a), 0, sin(a)) * rng.randf_range(CAVE_R - 4.0, CAVE_R - 1.5)
		_mine_part("Stalagmit", pp, a, rng.randf_range(0.8, 1.6), true)
	# Erzadern
	var list := []
	for j in int(e.ores[1]):
		list.append(e.ores[0])
	for j in int(e.ores2[1]):
		list.append(e.ores2[0])
	for kind in list:
		var pp := Vector3.INF
		for tries in 30:
			var a := rng.randf() * TAU
			var q := c + Vector3(cos(a), 0, sin(a)) * rng.randf_range(7.0, CAVE_R - 5.0)
			var ok := q.distance_to(kp) > 7.0 and (k != 1 or q.distance_to(amboss_pos()) > 8.0)
			for o in ore_pos:
				if o.distance_to(q) < 4.0:
					ok = false
			if ok:
				pp = q
				break
		if pp == Vector3.INF:
			continue
		_add_ore(pp, kind, k, rng.randf() * TAU)
	# Besonderes je Etage
	if k < 2:
		_build_wasserfall(c + Vector3(-CAVE_R + 2.2, 0, 0))
	if k == 1:  # alte Zwergen-Schmiede
		var ap := amboss_pos()
		_mine_part("Zwergenamboss", ap, 0.0, 1.0, true)
		_mine_part("Esse", ap + Vector3(-4.5, 0, -2.0), 0.4, 1.0, true)
		var glut := OmniLight3D.new()
		glut.light_color = Color(1.0, 0.55, 0.2)
		glut.light_energy = 3.0
		glut.omni_range = 11.0
		glut.position = ap + Vector3(-4.0, 2.1, -1.0)
		add_child(glut)
		_mine_part("Zwergenstatue", ap + Vector3(4.5, 0, -2.5), -0.4, 1.6, true)
		for j in 4:
			var a := PI + TAU * j / 4.0 + 0.4
			_mine_part("Saeule", ap + Vector3(cos(a), 0, sin(a)) * 8.0, a, 1.0, true)
		_label("ZWERGEN-SCHMIEDE  [E]", ap + Vector3(0, 3.4, 0), self, 64)
	if k == 2:  # Lava (nur gluehender Fels, harmlos) + Gruft
		for lp in [[Vector3(-8, 0, -6), 3.2], [Vector3(9, 0, -10), 2.4], [Vector3(-4, 0, 9), 2.0]]:
			_build_lava(c + lp[0], lp[1])
		_mine_part("Gruft", c + Vector3(0, 0, -CAVE_R + 2.6), 0.0, 1.2, true)
		_label("GRUFT DER ZWERGE", c + Vector3(0, 7.4, -CAVE_R + 3.4), self, 64)
	if DisplayServer.get_name() == "headless":
		return
	for j in 7:
		bats.append(_make_bat(c + Vector3(0, 9.0, 0), rng.randf() * TAU, rng.randf_range(6.0, 16.0), rng.randf_range(0.5, 1.1)))


func _add_ore(p: Vector3, kind: String, cave: int, rot: float) -> void:
	var id := ore_pos.size()
	ore_pos.append(p)
	ore_kind.append(kind)
	ore_cave.append(cave)
	ore_hp.append(ore_max(id))
	ore_state.append(0)
	var mi := _mine_part(ORE_MESH[kind], p, rot, 1.25)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.set_meta("ore_id", id)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 1.2
	sh.height = 2.2
	cs.shape = sh
	cs.position = Vector3(0, 1.1, 0)
	body.add_child(cs)
	body.position = p
	add_child(body)
	ore_nodes.append([mi, body])


func ore_max(id: int) -> float:
	return zone_hp(int(ETAGEN[ore_cave[id]].zone)) * (4.0 if ore_kind[id] == "kristall" else 2.5) * 0.15  # Update 115/117: wie Bosse


func ore_info(id: int) -> Dictionary:
	if id < 0 or id >= ore_pos.size():
		return {}
	var e: Dictionary = ETAGEN[ore_cave[id]]
	var locked := unlocked_zone < int(e.zone)
	return {"name": tr(ITEMS[ore_kind[id]].name) + tr("-Ader"), "pos": ore_pos[id], "r": 1.25, "h": 2.0, "hp": ore_hp[id], "max": ore_max(id),
		"alive": ore_state[id] == 0, "locked": locked, "msg": "Diese Etage braucht Zone %d." % int(e.zone) if locked else "", "hard": "",
		"color": ITEMS[ore_kind[id]].color}


@rpc("any_peer", "call_local", "reliable")
func req_mine(id: int, crit: bool) -> void:
	if not multiplayer.is_server() or id < 0 or id >= ore_pos.size() or ore_state[id] != 0:
		return
	var sender := _sender()
	var p := _player(sender)
	if p == null or unlocked_zone < int(ETAGEN[ore_cave[id]].zone) or _flat(p.global_position).distance_to(_flat(ore_pos[id])) > 6.0:
		return
	var now := Time.get_ticks_msec()
	if now - int(last_hit.get(sender, 0)) < tool_cd_fuer(sender) * 700.0:
		return
	last_hit[sender] = now
	var dmg: float = tool_dmg_fuer(sender) * (2.0 if _srv_buff(sender, "power") else 1.0) * (crit_mult() if crit else 1.0) * (1.5 if wz2 and wz2.hat("spitz") else 1.0) * (2.0 if funktionen.opaaxt.hilft(_pname(sender), "erz") else 1.0)  # Update 86: Spitzhacke
	ore_hp[id] = maxf(0.0, ore_hp[id] - dmg)
	if ore_hp[id] > 0.0:
		ore_fx.rpc(id, ore_hp[id], false)
		return
	ore_state[id] = 1
	ore_fx.rpc(id, 0.0, true)
	var n := 2 + (1 if zw_lvl("helm") > 0 else 0) + (1 if _srv_buff(sender, "pilz") else 0)
	for i in n:
		_server_spawn_drop(_around(ore_pos[id], 1.0), ore_kind[id], 0)
	if randf() < ORE_RARE:
		_server_spawn_drop(_around(ore_pos[id], 1.0), str(ETAGEN[ore_cave[id]].rare), 0)
	prog_event("erz", 1.0)
	await get_tree().create_timer(ORE_RESPAWN).timeout
	if in_game and id < ore_state.size():
		ore_state[id] = 0
		ore_hp[id] = ore_max(id)
		ore_fx.rpc(id, ore_hp[id], false)


@rpc("authority", "call_local", "reliable")
func ore_fx(id: int, hp: float, broke: bool) -> void:
	if id < 0 or id >= ore_pos.size():
		return
	var was := ore_hp[id]
	ore_hp[id] = hp
	if broke:
		ore_state[id] = 1
	elif hp >= ore_max(id) - 0.01:
		ore_state[id] = 0
	var mi: MeshInstance3D = ore_nodes[id][0]
	var body: StaticBody3D = ore_nodes[id][1]
	mi.visible = ore_state[id] == 0
	body.collision_layer = 1 if ore_state[id] == 0 else 0
	if local_player and local_player.global_position.distance_to(ore_pos[id]) < 30.0 and (hp < was or broke):
		chips(ore_pos[id] + Vector3(0, 1.0, 0), ITEMS[ore_kind[id]].color, 30 if broke else 8)
		play_sfx("klack", ore_pos[id], -2.0 if broke else -8.0, randf_range(1.3, 1.7) if not broke else 0.7)
		if broke:
			_shake_near(ore_pos[id], 0.25, 8.0)


@rpc("authority", "call_local", "reliable")
func sync_ores(broken: PackedInt32Array) -> void:
	for id in broken:
		ore_fx(id, 0.0, true)


func _build_wasserfall(p: Vector3) -> void:
	eigenklang.dauer("l_fall", null, p + Vector3(0, 1.0, 0), -6.0)
	var c := _flat(p)
	var face := (_flat(cave_center(cave_of(p))) - c).normalized()
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.4, 11.0)
	pm.orientation = PlaneMesh.FACE_Z
	mi.mesh = pm
	mi.transform = Transform3D(Basis.looking_at(-face, Vector3.UP), p + Vector3(0, 5.5, 0) + face * 0.4)
	var sh := Shader.new()
	sh.code = FALL_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	add_child(mi)
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.2
	cm.bottom_radius = 3.2
	cm.height = 0.1
	pool.mesh = cm
	pool.material_override = water_mat(0.0)
	pool.position = p + face * 2.4 + Vector3(0, 0.05, 0)
	add_child(pool)
	var fels := _part(self, glb_mesh(WELT149, "FallFels"), null, p)
	fels.basis = Basis.looking_at(face, Vector3.UP)
	if DisplayServer.get_name() == "headless":
		return
	var mist := CPUParticles3D.new()
	mist.amount = 40
	mist.lifetime = 1.6
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(1.6, 0.2, 1.0)
	mist.direction = Vector3.UP
	mist.spread = 50.0
	mist.initial_velocity_min = 0.8
	mist.initial_velocity_max = 1.8
	mist.gravity = Vector3(0, -0.6, 0)
	Rauch.rauchen(mist, Color(0.9, 0.97, 1.0, 0.55), 0.9)
	mist.position = p + face * 1.4 + Vector3(0, 0.3, 0)
	add_child(mist)


func _build_lava(p: Vector3, r: float) -> void:
	lava_pools.append([p, r])
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.12
	cm.radial_segments = 10
	mi.mesh = cm
	var sh := Shader.new()
	sh.code = LAVA_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	mi.position = p + Vector3(0, 0.04, 0)
	add_child(mi)
	var rand := _part(self, glb_mesh(WELT149, "LavaRand"), null, p)
	rand.scale = Vector3(r, r * 0.7, r)
	rand.rotation.y = p.x
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.45, 0.15)
	l.light_energy = 3.0
	l.omni_range = r * 4.0
	l.position = p + Vector3(0, 1.5, 0)
	add_child(l)


func _make_bat(c: Vector3, a: float, r: float, sp: float) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var body := MeshInstance3D.new()
	body.mesh = glb_mesh("res://models/minen.glb", "Fledermaus")
	n.add_child(body)
	var wl := MeshInstance3D.new()
	wl.mesh = glb_mesh("res://models/minen.glb", "FlugL")
	n.add_child(wl)
	var wr := MeshInstance3D.new()
	wr.mesh = glb_mesh("res://models/minen.glb", "FlugR")
	n.add_child(wr)
	n.scale = Vector3.ONE * 1.6
	return {"node": n, "wl": wl, "wr": wr, "c": c, "a": a, "r": r, "sp": sp, "y": randf_range(-2.0, 2.0), "swarm": 0.0}


## Fledermaeuse fliegen dir einmal kreischend um die Ohren (nur Schreck, sonst nichts)
func _bat_swarm() -> void:
	if local_player == null:
		return
	var fwd: Vector3 = -local_player.blick().basis.z if local_player.cam else Vector3.FORWARD
	fwd = Vector3(fwd.x, 0, fwd.z).normalized()
	var start: Vector3 = local_player.global_position + fwd * 14.0 + Vector3(0, 3.0, 0)
	var end: Vector3 = local_player.global_position - fwd * 10.0 + Vector3(0, 2.2, 0)
	play_sfx("fledermaus", null, 2.0, 1.0)
	for j in 12:
		var b := _make_bat(Vector3.ZERO, 0.0, 0.0, 0.0)
		b.swarm = 1.0
		var off := Vector3(randf_range(-2.5, 2.5), randf_range(-1.0, 1.5), randf_range(-2.5, 2.5))
		b.node.position = start + off
		bats.append(b)
		var tw := create_tween()
		tw.tween_interval(randf_range(0.0, 0.4))
		tw.tween_property(b.node, "position", end + off * 1.5, 1.3).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func():
			bats.erase(b)
			b.node.queue_free())
	notify_local("Iiieeek!  Nur Fledermäuse...")


func mine_go(k: int) -> void:
	if k < 0:
		_fade(func(): teleport_to(mine_door() + mine_dir() * 2.0))
		return
	if unlocked_zone < int(ETAGEN[k].zone):
		notify_local("Etage %d gibt es ab Zone %d." % [k + 1, int(ETAGEN[k].zone)])
		return
	open_overlay("")
	_fade(func():
		teleport_to(korb_pos(k) + Vector3(0, 0, -2.5))
		local_player.yaw = 0.0
		req_mine_book.rpc_id(1, k)
		get_tree().create_timer(1.4).timeout.connect(_bat_swarm))


@rpc("any_peer", "call_local", "reliable")
func req_mine_book(k: int) -> void:
	if multiplayer.is_server() and k >= 0 and k < ETAGEN.size() and unlocked_zone >= int(ETAGEN[k].zone) and await netzwelt.war_bei(_sender(), korb_pos(k), 4.0):
		book_add("etage_%d" % (k + 1))


func _fill_mine() -> void:
	overlay_title.text = "MINE"
	funktionen.tiefe.kachel(overlay_body)  # Update 163: die Kammern unter der Mine
	var here := cave_of(local_player.global_position) if local_player else -1
	for k in ETAGEN.size():
		var e: Dictionary = ETAGEN[k]
		var open := unlocked_zone >= int(e.zone)
		var erze: String = ITEMS[e.ores[0]].name + (", " + str(ITEMS[e.ores2[0]].name) if int(e.ores2[1]) > 0 else "")
		guistil.kachel(overlay_body, "item_" + str(e.ores[0]), Color(0.7, 0.75, 0.85), "Etage %d: %s" % [k + 1, e.name], "Hier gibt es: [b]%s[/b]\nSelten: [b]%s[/b]" % [erze, ITEMS[e.rare].name] if open else "Ab Zone %d" % int(e.zone),
			[["Hier bist du" if here == k else "Runterfahren", here != k, func(): mine_go(k)]] if open else [], "card_max" if here == k else ("card" if open else "card_off"), -1, true)
	if here >= 0:
		guistil.knopf(overlay_body, "Nach oben in den Wald", true, func(): mine_go(-1))


func _fill_zwerge() -> void:
	overlay_title.text = "ZWERGEN-SCHMIEDE"
	for key in ZW:
		var z: Dictionary = ZW[key]
		var lvl := zw_lvl(key)
		var mx: int = z.cost.size()
		var txt := str(z.txt).replace("%%", "%")
		if lvl >= mx:
			guistil.kachel(overlay_body, z.icon, Color(0.7, 0.75, 0.85), z.name, txt + "\n[color=#2f7a1f][b]Fertig geschmiedet![/b][/color]", [], "card_max", lvl if mx > 1 else -1)
			continue
		var can: bool = guistil.reicht(z.cost[lvl])
		guistil.kachel(overlay_body, z.icon, Color(0.7, 0.75, 0.85), "%s  %s" % [z.name, "Stufe %d / %d" % [lvl + 1, mx]] if mx > 1 else z.name, txt + "\n" + guistil.kosten(z.cost[lvl]), [["Schmieden", can, func(): req_zwerge.rpc_id(1, key)]], "card" if can else "card_off", lvl if mx > 1 else -1, true)


@rpc("any_peer", "call_local", "reliable")
func req_zwerge(key: String) -> void:
	if not multiplayer.is_server() or not ZW.has(key):
		return
	var sender := _sender()
	var p := _player(sender)
	if p == null or p.global_position.distance_to(amboss_pos()) > 6.0:
		return
	var lvl := zw_lvl(key)
	if lvl >= ZW[key].cost.size():
		return
	var cost: Dictionary = ZW[key].cost[lvl]
	for it in cost:
		if hat(sender, it) < int(cost[it]):
			_tell(sender, "Dir fehlen noch Erze.")
			return
	for it in cost:
		nimm(sender, it, int(cost[it]))
	var zw: Dictionary = prog.get("zw", {})
	zw[key] = lvl + 1
	prog.zw = zw
	sync_prog.rpc(prog)
	_send_inv(sender)
	book_add("zwerge")
	buy_fx.rpc("talent")
	_send_team(0, "%s hat geschmiedet: %s Stufe %d!" % [_pname(sender), ZW[key].name, lvl + 1])


# ---- untote Zwerge aus der Gruft (Etage 3): schubsen nur, tun nicht weh

func _gruft_tick(delta: float) -> void:
	if not multiplayer.is_server() or not in_game:
		return
	var in3 := []
	for pl in players_node.get_children():
		if cave_of(pl.global_position) == 2:
			in3.append(pl)
	if skels.is_empty():
		if in3.is_empty():
			return
		gruft_t -= delta
		if gruft_t <= 0.0:
			gruft_t = GRUFT_EVERY
			var g := cave_center(2) + Vector3(0, 0, -CAVE_R + 6.0)
			for j in 3:
				skels.append({"pos": g + Vector3(-2.5 + j * 2.5, 0, 0), "hp": 3, "t": SKEL_LIFE, "boo": 0.0})
			notify.rpc("Die GRUFT DER ZWERGE geht auf!  Untote Zwerge kommen raus. Haut sie um, sie lassen Relikte fallen!")
		return
	for s in skels:
		s.t -= delta
		s.boo = maxf(0.0, s.boo - delta)
		var best = null
		var bd := 1e9
		for pl in in3:
			var dd: float = _flat(pl.global_position).distance_to(_flat(s.pos))
			if dd < bd:
				bd = dd
				best = pl
		if best:
			var to: Vector3 = _flat(best.global_position) - _flat(s.pos)
			if bd > 1.3:
				s.pos += to.normalized() * minf(bd - 1.2, 1.7 * delta)
			elif s.boo <= 0.0:
				s.boo = 3.0
				skel_boo.rpc_id(best.peer_id, to.normalized())
	skels = skels.filter(func(s): return s.t > 0.0 and int(s.hp) > 0)
	skel_sync_t -= delta
	if skel_sync_t <= 0.0:
		skel_sync_t = 0.25
		var sk_ps := PackedVector3Array()
		for s in skels:
			sk_ps.append(s.pos)
		skel_sync.rpc(sk_ps)


@rpc("authority", "call_local", "unreliable_ordered")
func skel_sync(sk_ps: PackedVector3Array) -> void:
	while skel_nodes.size() > sk_ps.size():
		var n: Node3D = skel_nodes.pop_back()
		if is_instance_valid(n):
			chips(n.global_position + Vector3(0, 0.8, 0), Color(0.9, 0.86, 0.72), 18)
			n.queue_free()
	while skel_nodes.size() < sk_ps.size():
		var body := StaticBody3D.new()
		body.collision_layer = 2
		body.collision_mask = 0
		body.set_meta("skel_id", skel_nodes.size())
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.9, 1.8, 0.9)
		cs.shape = bs
		cs.position = Vector3(0, 0.9, 0)
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		mi.mesh = glb_mesh("res://models/minen.glb", "Skelettzwerg")
		mi.scale = Vector3.ONE * 1.3
		body.add_child(mi)
		add_child(body)
		body.position = sk_ps[skel_nodes.size()] if sk_ps.size() > skel_nodes.size() else Vector3.ZERO
		skel_nodes.append(body)
	var t := Time.get_ticks_msec() * 0.001
	for i in sk_ps.size():
		var n: Node3D = skel_nodes[i]
		var old := n.position
		n.position = sk_ps[i]
		if (sk_ps[i] - old).length() > 0.01:
			n.rotation.y = atan2(-(sk_ps[i] - old).x, -(sk_ps[i] - old).z) + PI
		n.get_child(1).rotation.z = sin(t * 9.0 + i) * 0.12


@rpc("authority", "call_local", "reliable")
func skel_boo(dir: Vector3) -> void:
	if local_player == null:
		return
	local_player.velocity = dir * 7.0 + Vector3(0, 4.0, 0)
	local_player.shake(0.5)
	play_sfx("huiii", null, 4.0, 0.6)
	notify_local("BUUUH!  Der untote Zwerg hat dich geschubst.")


@rpc("any_peer", "call_local", "reliable")
func req_hit_skel(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= skels.size():
		return
	var sender := _sender()
	var p := _player(sender)
	var now := Time.get_ticks_msec()
	if p == null or _flat(p.global_position).distance_to(_flat(skels[i].pos)) > 6.0 or now - int(last_shot.get(sender, 0)) < 300:
		return
	last_shot[sender] = now
	skels[i].hp = int(skels[i].hp) - 1 - zw_lvl("klinge")
	skels[i].pos += (_flat(skels[i].pos) - _flat(p.global_position)).normalized() * 1.2
	if int(skels[i].hp) <= 0:
		_server_spawn_drop(skels[i].pos, "relikt" if randf() < 0.5 else "eisen", 0)
		notify.rpc("%s hat einen untoten Zwerg zerbröselt!" % p.player_name)
		book_add("skelett")


func _mine_tick(delta: float) -> void:
	_gruft_tick(delta)
	if not in_game or local_player == null or not is_instance_valid(local_player):
		return
	var k := cave_of(local_player.global_position)
	if k >= 0:  # unter Tage: kein Himmelslicht
		sun.light_energy = 0.0
		env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR  # Farbe der Etage statt Nachthimmel, sonst ist alles schwarz
		env_res.ambient_light_color = Color(0.72, 0.68, 0.7).lerp(ETAGEN[k].light, 0.25)
		env_res.ambient_light_energy = 1.5 + (0.3 if zw_lvl("helm") > 0 else 0.0)
		env_res.fog_light_color = Color(0.04, 0.035, 0.03)
		if local_player.global_position.z > minen2.GROTTE_Z - 50.0:  # Grotte: dunkler und kühl, damit das Leuchten wirkt
			env_res.ambient_light_color = Color(0.5, 0.58, 0.8)
			env_res.ambient_light_energy = 0.75
		for lp in lava_pools:  # gluehender Fels: zu heiss zum Draufstellen, schiebt dich sanft raus
			var d: Vector3 = _flat(local_player.global_position) - _flat(lp[0])
			if d.length() < float(lp[1]):
				local_player.global_position = lp[0] + d.normalized() * (float(lp[1]) + 0.3) + Vector3(0, local_player.global_position.y, 0)
				if Engine.get_process_frames() % 40 == 0:
					notify_local("Autsch, heiß!  Da lieber nicht drauf.")
	if k != cave_was:
		if k < 0:
			env_res.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		cave_was = k
	var t := Time.get_ticks_msec() * 0.001
	for b in bats:
		if not is_instance_valid(b.node):
			continue
		var flap := sin(t * 22.0 + b.a * 3.0) * 0.9
		b.wl.rotation.z = flap
		b.wr.rotation.z = -flap
		if b.swarm > 0.0:
			continue
		b.a += b.sp * delta
		var p: Vector3 = b.c + Vector3(cos(b.a) * b.r, b.y + sin(t * 1.3 + b.r) * 0.8, sin(b.a) * b.r)
		b.node.look_at_from_position(p, p + Vector3(-sin(b.a), 0, cos(b.a)), Vector3.UP)


const FALL_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	// Pixel 1/8 m: Strähnen, die verschieden schnell fallen, ausgefranster Rand, Gischt unten
	vec2 q = floor(vec2(UV.x * 27.0, UV.y * 88.0));
	float str = h(vec2(q.x, 3.0));
	float fall = floor(UV.y * 22.0 - TIME * (5.0 + 3.0 * str) + str * 9.0);
	float n = h(vec2(q.x, fall));
	vec3 col = mix(vec3(0.16, 0.42, 0.62), vec3(0.36, 0.68, 0.84), str);
	col = mix(col, vec3(0.9, 0.97, 1.0), step(0.74, n));
	col = mix(col, vec3(0.95, 0.99, 1.0), smoothstep(0.86, 1.0, UV.y + (n - 0.5) * 0.12));
	float rand = min(UV.x, 1.0 - UV.x) * 27.0;
	if (rand < 1.0 + 2.5 * h(vec2(floor(UV.y * 14.0 - TIME * 4.0), step(0.5, UV.x)))) discard;
	ALBEDO = col;
	ROUGHNESS = 0.4;
	EMISSION = col * 0.12;
}
"""
const LAVA_SHADER := """
shader_type spatial;
render_mode unshaded;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// dunkle Kruste mit glühenden Rissen, langsam fließend, 8 Pixel pro Meter
	vec2 q = floor(wp.xz * 8.0) / 8.0;
	vec2 w = vec2(n2(q * 0.9 + TIME * 0.05), n2(q * 0.9 + 7.0 - TIME * 0.04));
	float riss = abs(n2(q * 1.5 + w * 2.2 + TIME * 0.06) - 0.5) * 2.0;
	float st = floor(riss * 6.0 + h(q) * 0.5) / 6.0;
	vec3 col = mix(vec3(1.0, 0.78, 0.22), vec3(0.95, 0.33, 0.05), smoothstep(0.0, 0.35, st));
	col = mix(col, vec3(0.3, 0.07, 0.04), smoothstep(0.35, 0.75, st));
	ALBEDO = col * (0.92 + 0.08 * sin(TIME * 1.7 + q.x));
}
"""


## Host: Platz um den Mineneingang
func _clear_mine() -> void:
	if not multiplayer.is_server():
		return
	var ids := _clear_ids(MINE_POS, 20.0)
	ids.append_array(_clear_ids(MINE_POS + mine_dir() * 22.0, 8.0))
	for i in ids:
		t_state[i] = 2
	if not ids.is_empty():
		set_tree_states.rpc(ids, 2)


func _shot_goldregen() -> void:  # Kontrollbild: Goldregen auf der Lichtung vor dem Camp
	local_player.position = SPAWN + Vector3(-4, 0.5, -16)
	local_player.yaw = 0.2
	local_player.pitch = 0.1
	set_event("goldregen", 45.0)
	for i in 6:
		_server_spawn_drop(SPAWN + Vector3(randf_range(-6, 4), 0, randf_range(-24, -18)), "holz", 50.0, 1)


## Update 51 (Adrian: "die secret huette vieleicht bischen pimpen"): Sofa, Lavalampe, Discokugel, Lichterkette, Poster, Teppich, Neon-Schild
var geheim_deko := {}


func _geheim_deko() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var r := geheim_root
	_part(r, glb_mesh(WELT149, "Sofa"), null, Vector3(2.92, 0.3, -1.1))
	_part(r, glb_mesh(WELT149, "Teppich"), null, Vector3(0.6, 0.3, -0.6))
	_part(r, glb_mesh(WELT149, "Hocker"), null, Vector3(3.0, 0.3, 0.75))
	var glass := MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = 0.07
	gm.bottom_radius = 0.13
	gm.height = 0.55
	glass.mesh = gm
	glass.position = Vector3(3.0, 1.14, 0.75)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(1.0, 0.35, 0.6, 0.45)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.emission_enabled = true
	gmat.emission = Color(0.6, 0.1, 0.35)
	glass.material_override = gmat
	r.add_child(glass)
	var blobs := []
	for k in 3:
		var bl := MeshInstance3D.new()
		var bsm := SphereMesh.new()
		bsm.radius = 0.05 + 0.015 * k
		bsm.height = bsm.radius * 2.4
		bl.mesh = bsm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(1.0, 0.75, 0.2)
		bmat.emission_enabled = true
		bmat.emission = Color(1.0, 0.55, 0.1)
		bmat.emission_energy_multiplier = 1.6
		bl.material_override = bmat
		r.add_child(bl)
		blobs.append(bl)
	var ll := OmniLight3D.new()
	ll.light_color = Color(1.0, 0.45, 0.4)
	ll.light_energy = 1.2
	ll.omni_range = 3.0
	ll.position = Vector3(2.7, 1.4, 0.6)
	r.add_child(ll)
	# Discokugel unter der Decke
	var ball := _part(r, glb_mesh(WELT149, "Discokugel"), null, Vector3(0.6, 2.5, -1.0))
	var dl := OmniLight3D.new()
	dl.light_energy = 1.6
	dl.omni_range = 4.5
	dl.position = Vector3(0.6, 2.2, -1.0)
	r.add_child(dl)
	# Lichterkette rund unter der Decke
	var bulbs := []
	var path := [Vector3(-3.3, 2.85, -2.45), Vector3(3.3, 2.85, -2.45), Vector3(3.3, 2.85, 2.45), Vector3(-3.3, 2.85, 2.45), Vector3(-3.3, 2.85, -2.45)]
	for seg in 4:
		var a: Vector3 = path[seg]
		var b: Vector3 = path[seg + 1]
		var n := int(a.distance_to(b) / 0.55)
		for k in n:
			var bulb := MeshInstance3D.new()
			var bm2 := SphereMesh.new()
			bm2.radius = 0.05
			bm2.height = 0.1
			bm2.radial_segments = 6
			bm2.rings = 3
			bulb.mesh = bm2
			var f := (k + 0.5) / n
			bulb.position = a.lerp(b, f) - Vector3(0, absf(sin(f * PI * 3.0)) * 0.12, 0)
			var bmt := StandardMaterial3D.new()
			bmt.albedo_color = Color.from_hsv(fmod(bulbs.size() * 0.17, 1.0), 0.7, 1.0)
			bmt.emission_enabled = true
			bmt.emission = bmt.albedo_color
			bmt.emission_energy_multiplier = 2.0
			bulb.material_override = bmt
			r.add_child(bulb)
			bulbs.append(bmt)
	# Poster an der linken Wand
	for k in 2:
		var po := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.9, 1.1)
		po.mesh = q
		po.position = Vector3(-3.32, 1.7, -1.2 + k * 1.5)
		po.rotation.y = PI / 2
		var pm := StandardMaterial3D.new()
		pm.albedo_texture = icon_tex(["faultier", "affe"][k])
		pm.albedo_color = [Color(0.85, 1.0, 0.85), Color(1.0, 0.85, 1.0)][k]
		pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		po.material_override = pm
		r.add_child(po)
		var fr := MeshInstance3D.new()
		var fq := BoxMesh.new()
		fq.size = Vector3(0.03, 1.22, 1.02)
		fr.mesh = fq
		fr.position = po.position + Vector3(-0.02, 0, 0)
		fr.material_override = _mat(Color(0.15, 0.1, 0.12))
		r.add_child(fr)
	var neon := Label3D.new()  # Neon-Schild innen an der Rueckwand
	neon.text = "CHILL"
	neon.font_size = 90
	neon.outline_size = 18
	neon.modulate = Color(1.0, 0.4, 0.9)
	neon.outline_modulate = Color(0.5, 0.0, 0.5)
	neon.position = Vector3(1.6, 2.2, -2.45)
	neon.rotation.y = PI
	neon.pixel_size = 0.005
	neon.shaded = false
	r.add_child(neon)
	geheim_deko = {"blobs": blobs, "ball": ball, "disco": dl, "bulbs": bulbs, "neon": neon}


func _geheim_deko_tick() -> void:
	if geheim_deko.is_empty() or local_player == null or not is_instance_valid(local_player) or local_player.global_position.distance_to(GEHEIM_POS) > 35.0:
		return
	var t := Time.get_ticks_msec() * 0.001
	var bl: Array = geheim_deko.blobs
	for k in bl.size():
		bl[k].position = Vector3(3.0 + sin(t * 0.7 + k) * 0.03, 0.99 + 0.3 * (0.5 + 0.5 * sin(t * (0.35 + 0.13 * k) + k * 2.0)), 0.75)
	geheim_deko.ball.rotation.y = t * 0.8
	geheim_deko.disco.light_color = Color.from_hsv(fmod(t * 0.15, 1.0), 0.8, 1.0)
	geheim_deko.disco.position = Vector3(0.6 + cos(t * 1.7) * 0.6, 2.2, -1.0 + sin(t * 1.7) * 0.6)
	var bu: Array = geheim_deko.bulbs
	for k in bu.size():
		bu[k].emission_energy_multiplier = 1.0 + 1.5 * (0.5 + 0.5 * sin(t * 3.0 + k * 0.9))
	geheim_deko.neon.modulate.a = 0.75 + 0.25 * (1.0 if fmod(t, 7.0) > 0.25 else 0.2)


# ---------------------------------------------------------------- Update 53 (Adrian: "der affe soll vieleicht auch mehr toene spielen")
# Bongo hat jetzt ein ganzes Set: tiefe Conga, zwei Bongos, Slap, Holzblock und Becken. Die Trommeln sind auf den
# Grundton des Akkords gestimmt, der gerade klingt (bandspiel.gd _trommel).

# ---------------------------------------------------------------- Update 54: Arbeitsposten (Adrian: Helfer wie die Shabtis in "How They Built the Pyramids")
# Jeder Helfer kann einen Arbeitsposten bekommen ("Posten hier" im Helfer-Menue setzt ihn dahin, wo du stehst).
# Faellen am Posten: echte Baeume im Umkreis, der Stamm wird zum naechsten Laster oder Saegewerk getragen = echtes Geld.
# Dafuer kostet jeder Helfer mit Posten Lohn pro Minute aus der Team-Kasse. Ist die Kasse leer: Streik am Feuer.
# Jeder Helfer hat eine Eigenschaft (flink, stark, fleissig, Traeumer).

const POST_R := 16.0        # so weit um den Posten suchen sie Baeume
const POST_EFF := 0.18      # Helfer holen viel weniger aus einem Baum raus als ein Spieler (Helfer-Plan: Anteil ~5-12 %)
const POST_SPEED := 6.0     # am Posten laufen sie zuegiger
const HW_TRAITS := {
	"flink": {"name": "Flink", "desc": "läuft und hackt 30 % schneller"},
	"stark": {"name": "Stark", "desc": "trägt 2 Stämme auf einmal (doppeltes Geld pro Weg)"},
	"fleissig": {"name": "Fleißig", "desc": "wird nur halb so schnell müde"},
	"traeumer": {"name": "Träumer", "desc": "etwas langsamer, erholt sich aber doppelt so schnell am Feuer"},
}
var post_nodes := {}
var post_acc := 0.0


func _hw_post(hw: Dictionary) -> Vector3:
	var p = hw.get("post")
	if typeof(p) == TYPE_ARRAY and p.size() == 2:
		return Vector3(float(p[0]), 0.0, float(p[1]))
	return Vector3.INF


## Naechster stehender Baum in offenen Zonen im Umkreis r
func _worker_find_tree_r(near: Vector3, r: float) -> int:
	var best := -1
	var bd := r
	var taken := {}
	for w in workers:
		taken[int(w.get("tree", -1))] = true
	for i in _trees_near(near, r):
		if t_state[i] != 0 or t_zone[i] < 1 or _tz_locked(i) or taken.has(i):
			continue
		var d := tree_pos(i).distance_to(_flat(near))
		if d < bd:
			bd = d
			best = i
	return best


## Naechster Abgabe-Punkt: Saegewerk oder ein Laster in einer offenen Zone
func _hw_delivery(from: Vector3) -> Vector3:
	var best: Vector3 = funktionen.lagerhaus.ablage() if funktionen.lagerhaus.will() else _flat(station_pos.muehle)
	var bd := _flat(from).distance_to(best)
	for z in range(2, mini(unlocked_zone, MAX_ZONE) + 1):
		for sp in _truck_spots(z):
			var d := _flat(from).distance_to(_flat(sp))
			if d < bd:
				bd = d
				best = _flat(sp)
	return berufe.fahrer.naeher(from, best)


@rpc("any_peer", "call_local", "reliable")
func req_hw_post(k: int, pos: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var hw: Array = prog.get("hw", [])
	if k < 0 or k >= hw.size():
		return
	var s := _sender()
	if pos == Vector3.INF:
		hw[k].erase("post")
		hw[k].erase("beruf")
		_send_team(0, "%s hat keine Arbeit mehr." % hw[k].n)
		return
	if not pos.is_finite() or cave_of(pos) >= 0 or zone_at(pos) > unlocked_zone or zone_at(pos) < 1:
		_tell(s, "Hier geht kein Posten hin. Stell dich in eine offene Zone in den Wald.")
		return
	hw[k].post = [snappedf(pos.x, 0.1), snappedf(pos.z, 0.1)]
	hw[k].beruf = "faeller"
	hw[k].task = "faellen"
	_send_team(0, "%s fällt jetzt Bäume in Zone %d." % [hw[k].n, zone_at(pos)])


@rpc("authority", "call_local", "unreliable")
func post_fx(pos: Vector3, amount: float) -> void:
	if DisplayServer.get_name() == "headless" or amount <= 0.0 or local_player == null or local_player.global_position.distance_to(pos) > 60.0:
		return
	play_sfx("coin", pos + Vector3(0, 1, 0), -8.0, 1.3)
	float_text(pos + Vector3(0, 2.5, 0), "+" + fmt(amount), Color(1, 0.85, 0.3), 48)


## Alle: Posten-Fahnen der Fäller im Wald zeigen (Helfer-Plan: kein Lohn, kein Streik mehr)
func _posten_tick(delta: float) -> void:
	if not in_game:
		return
	post_acc -= delta
	if post_acc > 0.0 or DisplayServer.get_name() == "headless":
		return
	post_acc = 0.5
	var want := {}
	var hw: Array = prog.get("hw", [])
	for k in hw.size():
		var p := _hw_post(hw[k])
		if p != Vector3.INF:
			want[k] = p
	for k in post_nodes.keys():
		if not want.has(k) or post_nodes[k].position.distance_to(want[k]) > 0.05:
			post_nodes[k].queue_free()
			post_nodes.erase(k)
	for k in want:
		if post_nodes.has(k):
			var pl: Label3D = post_nodes[k].get_node("L")
			pl.text = "Fäller: %s" % hw[k].n
			pl.visible = helfer2 == null or helfer2.zeig(post_nodes[k].position + Vector3(0, 2.5, 0))  # Schild nur beim Hinschauen
			continue
		var n := Node3D.new()
		n.position = want[k]
		_part(n, glb_mesh(WELT149, "PostenMast"), null, Vector3.ZERO)
		_part(n, glb_mesh(WELT149, "PostenTuch"), _mat(HELPERS[clampi(_worker_kinds()[k] if k < _worker_kinds().size() else 0, 0, HELPERS.size() - 1)].color), Vector3.ZERO)
		var lb := Label3D.new()
		lb.name = "L"
		lb.text = "Fäller: %s" % hw[k].n
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 34
		lb.outline_size = 8
		lb.position.y = 3.1
		lb.visibility_range_end = 45.0
		n.add_child(lb)
		add_child(n)
		post_nodes[k] = n


## Update 87 (Adrian: "schau nochmal gruendlich alle funktionen durch"): Pruef-Durchlauf.
## Jede Station wird angesteuert ([E]-Ziel, Text, Benutzen), jedes Fenster geoeffnet und jeder Knopf darin einmal gedrueckt.
## Fehler landen als SCRIPT ERROR im Log, dazu schreibt der Durchlauf SWEEP-Zeilen.
const SWEEP_FENSTER := ["aexte", "beute", "altar", "auftraege", "denkmal", "einstellungen", "erfinder", "fabrik", "fritz", "garage", "geheim",
	"huette", "inventar", "karten", "look", "muehle", "opa", "rucksack", "schmiede", "schreinerei", "sterne", "tagebuch",
	"team", "tierhaus", "wappen", "weltkarte", "werkbank", "zwerge", "auktion", "rad", "truhe", "portal", "trophaeen", "hafen", "teich", "brief"]


var sweep_fertig := false


func _sweep() -> void:
	await get_tree().create_timer(2.0).timeout
	money = 1e15
	sync_team([money, 0, 0, 0, MAX_ZONE, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
	money = 1e15
	var tl := get_tree()
	for k in station_pos:
		local_player.global_position = _flat(station_pos[k]) + Vector3(0, 1, 3.5)
		await tl.physics_frame
		await tl.process_frame
		var t := _interact_target()
		print("SWEEP station %s -> %s | %s" % [k, str(t), _interact_prompt()])
		if not t.is_empty() and str(t[0]) not in ["portal", "altar"]:
			_interact()
			await tl.process_frame
			open_overlay("")
	for k in SWEEP_FENSTER:
		open_overlay(k)
		await tl.process_frame
		var n := _sweep_knoepfe(overlay_body).size()
		print("SWEEP fenster %s knoepfe=%d" % [k, n])
		for i in mini(n, 30):
			if overlay_kind != k:
				open_overlay(k)
				await tl.process_frame
			var bs := _sweep_knoepfe(overlay_body)
			if i >= bs.size():
				break
			var b: BaseButton = bs[i]
			var bt := str(b.get("text")).to_lower()
			if b.disabled or not b.is_visible_in_tree() or bt.contains("saison") or bt.contains("neustart") or bt.contains("hauptmen") or bt.contains("verlassen"):
				continue
			b.pressed.emit()
			b.button_down.emit()
			b.button_up.emit()
			await tl.process_frame
			money = 1e15
		open_overlay("")
		await tl.process_frame
	print("SWEEP ENDE money=%s zone=%d" % [fmt(money), unlocked_zone])
	sweep_fertig = true


func _sweep_knoepfe(n: Node) -> Array:
	var a := []
	for c in n.get_children():
		if c is BaseButton:
			a.append(c)
		a.append_array(_sweep_knoepfe(c))
	return a


## Update 110 (Adrian: "das Spiel laggt extrem"): jedes kleine Modell bekommt eine Sichtweite (weit weg = nicht zeichnen),
## winziger Kleinkram wirft keinen Schatten mehr. Läuft alle 20 s über neue Teile, schon bearbeitete werden übersprungen.
const PERF_KLEIN := 6.0     # bis zu dieser Größe (m) gilt ein Modell als klein
const PERF_MITTEL := 3.0    # Update 129: darunter kein Schatten (vorher 1,2 m: 34 % aller Zeichen-Aufrufe waren Schatten)
const PERF_WINZIG := 1.2
const PERF_GROSS := 20.0    # Handy: auch Dächer und Wände hören irgendwann auf, nur Wahrzeichen nicht
const PERF_SICHT_GROSS := 110.0
const PERF_STUFE := [0.65, 1.0, 1.4, 1.8]  # Handy: Sichtweite je Grafik-Stufe
const PERF_SICHT := 150.0   # kleine Modelle verschwinden ab hier (Nebel deckt das)
const PERF_SICHT_MITTEL := 70.0
const PERF_SICHT_WINZIG := 35.0
var perf_mats := {}         # Update 129: gleiche Materialien und Kisten-Formen nur einmal (vorher ~740 Materialien)


func perf_tune() -> void:
	if perf_laeuft or (not in_game and players_node == null):
		return
	perf_laeuft = true
	var ende := Time.get_ticks_usec() + perf_us
	if mobile and perf_ganz:
		await _perf_neue()
		perf_laeuft = false
		return
	perf_neu.clear()  # der erste Durchgang geht durch alles
	var weit := 0.65 if mobile else 1.0  # kleiner Bildschirm: Kleinkram verschwindet früher
	for c in get_children():
		if not is_instance_valid(c) or c == players_node or c is Camera3D:
			continue
		var st: Array = [c]
		while not st.is_empty():
			if Time.get_ticks_usec() > ende:  # 9000 Knoten: über viele Bilder verteilt
				await get_tree().process_frame
				if not is_inside_tree():  # inzwischen zurück ins Menü
					return
				ende = Time.get_ticks_usec() + perf_us
			var alt = st.pop_back()
			if not is_instance_valid(alt) or alt.has_meta("perf"):
				continue
			var x: Node = alt
			_perf_knoten(x, weit)
			st.append_array(x.get_children())
	perf_laeuft = false
	perf_ganz = true


## Ein Knoten aus perf_tune: Sichtweite, Schatten, gleiche Stoffe teilen
func _perf_knoten(x: Node, weit: float) -> void:
	if x is MeshInstance3D:
		var mi := x as MeshInstance3D
		mi.set_meta("perf", true)
		if mobile and mi.mesh and mi.visibility_range_end > PERF_SICHT * weit and mi.get_aabb().size.length() * mi.global_basis.get_scale().length() < PERF_KLEIN:
			mi.visibility_range_end = PERF_SICHT * weit  # Module mit eigener, weiter PC-Sichtweite
		if mi.mesh and mi.visibility_range_end <= 0.0:
			var a := mi.get_aabb()
			var sk: Vector3 = mi.global_transform.basis.get_scale().abs()
			var gr := maxf(a.size.x * sk.x, maxf(a.size.y * sk.y, a.size.z * sk.z))
			if gr < PERF_KLEIN:
				mi.visibility_range_end = weit * (PERF_SICHT_WINZIG if gr < PERF_WINZIG else (PERF_SICHT_MITTEL if gr < PERF_MITTEL else PERF_SICHT))
				mi.visibility_range_end_margin = 8.0
				if gr < PERF_MITTEL:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif mobile and gr < PERF_GROSS:
				mi.visibility_range_end = PERF_SICHT_GROSS  # Dächer, Wände, Zäune: dahinter steht am Handy schon der Wald im Dunst
				mi.visibility_range_end_margin = 8.0
		if mobile:
			_perf_sicht(mi)
			for s in mi.get_surface_override_material_count():
				metall_handy(mi.get_active_material(s))
		_perf_teilen(mi)
	elif x is OmniLight3D or x is SpotLight3D:
		var li := x as Light3D
		li.set_meta("perf", true)
		if not li.distance_fade_enabled:  # Deko-Lichter weit weg ausblenden (156 Lichter gleichzeitig)
			li.distance_fade_enabled = true
			li.distance_fade_begin = (18.0 if int(cfg.quality) > 0 else 11.0) if mobile else 30.0
			li.distance_fade_length = (6.0 if int(cfg.quality) > 0 else 4.0) if mobile else 10.0
			li.distance_fade_shadow = 20.0
		if mobile:
			li.light_cull_mask &= ~BODEN_EBENE
	elif x is Label3D or x is Sprite3D:
		var s3 := x as GeometryInstance3D
		s3.set_meta("perf", true)
		s3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if x is Label3D and s3.visibility_range_end <= 0.0 and not x.fixed_size:  # Schrift unter 4 Bildpunkten liest keiner
			s3.visibility_range_end = maxf(12.0, x.font_size * x.pixel_size * x.global_basis.get_scale().y * (130.0 if mobile else 200.0) * weit)  # Handy: mit weniger Bildpunkten schon früher
		elif x is Sprite3D and s3.visibility_range_end <= 0.0 and not x.fixed_size and x.texture:  # Bildchen unter 7 Bildpunkten sind nur ein Fleck
			s3.visibility_range_end = maxf(14.0, x.get_item_rect().size.y * x.pixel_size * x.global_basis.get_scale().y * 110.0 * weit)
	elif x is CPUParticles3D:
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mobile and x.visibility_range_end <= 0.0 and not x.has_meta("perf"):
			x.set_meta("perf", true)
			x.visibility_range_end = clampf(20.0 + 12.0 * x.lifetime * x.initial_velocity_max, 30.0, 110.0)  # Rauch weiter als Funken


## Runde 201: Am Handy nicht alle 10 Sekunden durch 16 000 Knoten gehen, sondern nur durch die, die seitdem dazukamen
func _perf_neue() -> void:
	var neu := perf_neu
	perf_neu = []
	var ende := Time.get_ticks_usec() + 300
	while not neu.is_empty():  # von hinten: Kinder vor ihren Eltern, denn unter einem fertigen Knoten bleibt alles, wie es ist
		if Time.get_ticks_usec() > ende:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			ende = Time.get_ticks_usec() + 300
		var n = neu.pop_back()
		if is_instance_valid(n) and n.is_inside_tree() and not _perf_fremd(n):
			_perf_knoten(n, 0.65)


func _perf_fremd(n: Node) -> bool:
	while n and n != self:
		if n.has_meta("perf") or n == players_node or n is Camera3D:
			return true
		n = n.get_parent()
	return n == null


var perf_neu: Array = []     # Handy: was seit dem letzten perf_tune dazukam
var perf_ganz := false       # einmal ganz durch
var perf_laeuft := false
var perf_us := 1500          # so lange darf perf_tune je Bild rechnen, hinter dem Ladebild mehr (menues.ladebild)
var perf_sichten := {}       # Handy: Knoten-Nummer -> Sichtweite auf Stufe Mittel
var perf_q := -1


## Handy: Der Boden ist ein einziges Netz und nimmt höchstens acht Lampen an, irgendwelche aus der ganzen Welt, und rechnet sie in jedem Bildpunkt.
## Er liegt darum auf einer eigenen Ebene, die Lampen auslassen. Den Schein am Boden malt ohnehin das Licht-Bild (campschmuck.licht_neu)
const BODEN_EBENE := 1 << 18

## Handy: Sichtweite passend zur Grafik-Stufe
func _perf_sicht(mi: GeometryInstance3D) -> void:
	if mi.visibility_range_end > 0.0:
		perf_sichten[mi.get_instance_id()] = mi.visibility_range_end
		mi.visibility_range_end *= PERF_STUFE[clampi(int(cfg.quality), 0, 3)]


func _perf_stufe(q: int) -> void:
	if q == perf_q:
		return
	var mal: float = PERF_STUFE[q] / PERF_STUFE[perf_q] if perf_q >= 0 else 1.0
	perf_q = q
	for id in perf_sichten.keys():
		var mi := instance_from_id(id) as GeometryInstance3D
		if mi == null:
			perf_sichten.erase(id)
		elif mi.visibility_range_end > 0.0:  # manche Module schalten sie zwischendurch ab
			mi.visibility_range_end = perf_sichten[id] * PERF_STUFE[q]
	if netze and mal != 1.0:
		netze.sicht_mal(mal)


## Material und Kisten-Form mit Zwillingen teilen. Nur wenn sonst niemand darauf zeigt (kein Skript hält es fest,
## um es später zu ändern): dann ist ein geteiltes genauso gut und Godot kann gleiche Dinge zusammen zeichnen.
func _perf_teilen(mi: MeshInstance3D) -> void:
	if mi.has_meta("eigen"):
		return
	var mo := mi.material_override
	if mo is StandardMaterial3D and mo.get_reference_count() <= 2 and mo.resource_path == "":
		var key := _perf_schluessel(mo)
		if perf_mats.has(key):
			mi.material_override = perf_mats[key]
		else:
			perf_mats[key] = mo


func _perf_schluessel(m: StandardMaterial3D) -> String:
	var t := PackedStringArray()
	for pr in m.get_property_list():
		if pr.usage & PROPERTY_USAGE_STORAGE and pr.name != "resource_name":
			var v = m.get(pr.name)
			t.append(str(v.get_instance_id()) if v is Object else str(v))
	return "|".join(t)


## Update 112: Module mit target()/prompt()/use(), interact.gd fragt sie der Reihe nach
func _blick_module() -> Array:
	return [beute, tutor, laster, berufe, hmarkt, holz2, stationen, regal, holzhof, affen, koehlerei, campleben, schmiede2,
		welt6, industrie, totems, spiel, haus, forst, funktionen, draussen, bauwerk, meinbaum, werkbank2, tbaum, dorf,
		schrank, sbau, kunden, welt3, wz2, schleichen, begegnung, waechter, feste, minen2, werkstatt, geschichten, tiere, finale]
