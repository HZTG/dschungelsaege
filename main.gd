extends Node3D
## Dschungelsaege: Hauptszene. Welt, Menues, Netzwerk, Wirtschaft und Spielstand.
## Der Host (Spieler 1) entscheidet ueber alles Wichtige; die anderen bekommen Kopien.

const VERSION := 135  # bei jedem Update erhoehen (fuer eine neue .exe auch BUILD_VERSION in boot.gd)
const UPDATE_API := "https://raw.githubusercontent.com/HZTG/dschungelsaege/main/update/version.json"
const PORT_STD := 7777
var PORT := PORT_STD  # Testläufe nebeneinander: --port=N
const LAN_PORT := 7778
const SAVE_PATH := "user://spielstand.json"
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
render_mode diffuse_toon, specular_disabled;
uniform vec2 camp;
uniform vec2 fab;
uniform vec2 hain;
uniform float camp_r = 67.0;
uniform sampler2D lager : filter_linear, repeat_disable;  // Update 132: Straßen (R) und Vorplätze (G) aus lagerplan.gd
uniform float lager_m = 168.0;
uniform float zr[26];
uniform vec3 ztint[27];  // Grasfarbe je Zone (linear)
uniform vec4 zpatch[27];  // Grafik: Flecken je Zone (Nadeln, Laub, Asche, Bluetenblaetter ...), a = Anteil
uniform vec3 grass_a : source_color = vec3(0.24, 0.52, 0.17);
uniform vec3 grass_b : source_color = vec3(0.42, 0.68, 0.24);
uniform vec3 dirt_a : source_color = vec3(0.4, 0.29, 0.17);
uniform vec3 dirt_b : source_color = vec3(0.52, 0.4, 0.25);
varying vec2 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
// Update 50: gleiche Formel wie _warp/_dist_c in main.gd (krumme Zonenraender)
float zone_q(vec2 rel) {
	float d = length(rel);
	float a = atan(rel.y, rel.x);
	float nd = abs(mod(a + 1.5707963 + 3.14159265, 6.2831853) - 3.14159265);
	float amp = smoothstep(zr[0] + 10.0, zr[3], d) * smoothstep(0.1, 0.45, nd);
	return d * (1.0 + amp * (0.14 * sin(3.0 * a + 1.3) + 0.09 * sin(5.0 * a + 0.7 + d / 600.0) + 0.06 * sin(9.0 * a + 2.1 - d / 450.0)));
}
void fragment() {
	vec2 wq = wp;
	vec2 pp = (floor(wp * 8.0) + 0.5) / 8.0;  // Update 51: 8 Texel pro Meter (vorher 6), scharf
	// Halme "fliessen" im Wind: Rauschen in eine Richtung gestreckt
	vec2 fl = vec2(pp.x * 0.8 + pp.y * 0.6, (pp.y * 0.8 - pp.x * 0.6) * 3.5);
	float n = noise(pp * 0.04) * 0.45 + noise(pp * 0.17) * 0.25 + noise(fl * 0.5) * 0.2 + noise(pp * 0.8) * 0.1;
	n = floor(n * 5.0 + hash(floor(pp * 3.0)) * 0.55) / 5.0;  // Pixelart: harte Farbstufen + Krisseln
	vec3 col = mix(grass_a, grass_b, n);
	// verschiedene Farbtoene: trockene, gelbliche Flecken und satte, blaeuliche Senken
	float hue = noise(pp * 0.025 + 13.7);
	col = mix(col, col * vec3(1.18, 1.08, 0.72), smoothstep(0.62, 0.8, hue) * 0.7);
	col = mix(col, col * vec3(0.82, 0.98, 1.12), smoothstep(0.38, 0.2, hue) * 0.6);
	// einzelne helle Halmspitzen und kleine Bluetenpunkte
	float sp = hash(floor(pp * 8.0) + 1.3);
	col *= 1.0 + step(0.93, sp) * 0.16 - step(sp, 0.05) * 0.12;
	col = mix(col, vec3(1.0, 0.92, 0.5), step(0.9965, hash(floor(pp * 8.0) + 5.1)) * 0.8);
	float d = length(pp - camp);
	vec2 lm = texture(lager, (pp - camp) / lager_m + 0.5 + (noise(pp * 0.9) - 0.5) * 0.006).rg * step(d, lager_m * 0.5);
	float hof = lm.g * (0.35 + 0.65 * noise(pp * 0.3));
	float dirt = lm.r;
	float path = smoothstep(2.8, 1.4, abs(pp.y - camp.y) + noise(pp * 0.6) * 0.8) * step(abs(pp.x - camp.x), 81.0) * step(camp_r, d);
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
		float lum = dot(col, vec3(0.3, 0.59, 0.11)) / dot((grass_a + grass_b) * 0.5, vec3(0.3, 0.59, 0.11));
		col = mix(col, mix(ztint[zi], ztint[zi + 1], zt) * lum, zf * 0.85);  // Zonenfarbe, Helligkeits-Muster bleibt
		vec4 pa = mix(zpatch[zi], zpatch[zi + 1], zt);
		float pn = noise(pp * 0.13 + 31.0) * 0.65 + noise(pp * 0.7 + 7.0) * 0.35;
		col = mix(col, pa.rgb * (0.85 + 0.3 * n), step(1.0 - pa.a, pn) * zf);
	}
	dirt = clamp(max(max(dirt, max(path, trail) * 0.9), max(max(fa * 0.85, ha), hof * 0.8)), 0.0, 1.0);
	dirt = step(0.45 + (hash(floor(pp * 3.0) + 3.1) - 0.5) * 0.18, dirt);  // harte, leicht gepixelte Kante
	col = mix(col, mix(dirt_a, dirt_b, floor(noise(pp * 0.45) * 3.0 + hash(floor(pp * 2.0) + 7.7) * 0.5) / 3.0), dirt);
	col *= 0.93 + hash(floor(wq * 6.0)) * 0.12;
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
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
	[Color(0.26, 0.38, 0.22), Color(0.22, 0.25, 0.2), 0.38],    # Mangrovensumpf: Schlamm
	[Color(0.17, 0.43, 0.16), Color(0.12, 0.3, 0.12), 0.36],    # Lianen-Dickicht: dunkel
	[Color(0.3, 0.37, 0.27), Color(0.42, 0.42, 0.4), 0.34],     # Ebenholz-Hoehen: Fels
	[Color(0.38, 0.58, 0.26), Color(0.6, 0.58, 0.5), 0.26],     # Bambus-Schlucht: heller Stein
	[Color(0.58, 0.44, 0.18), Color(0.82, 0.38, 0.14), 0.4],    # Herbst-Ahornwald: Laub
	[Color(0.6, 0.57, 0.36), Color(0.3, 0.48, 0.25), 0.3],      # Mangroven-Ufer: Sand mit Gras
	[Color(0.26, 0.2, 0.16), Color(0.58, 0.22, 0.1), 0.14],     # Vulkanhang: Kohle, Glutrisse
	[Color(0.42, 0.42, 0.4), Color(0.3, 0.3, 0.3), 0.32],       # Aschewald: Asche
	[Color(0.38, 0.48, 0.56), Color(0.62, 0.8, 0.92), 0.16],    # Kristallgrotte: Kristallsplitter
	[Color(0.2, 0.3, 0.38), Color(0.36, 0.42, 0.78), 0.2],      # Leuchtpilz-Wald: Indigo-Moos
	[Color(0.52, 0.66, 0.56), Color(0.8, 0.85, 0.82), 0.26],    # Wolkenwald: Nebel-Moos
	[Color(0.42, 0.6, 0.3), Color(0.94, 0.68, 0.78), 0.34],     # Kirschbluetengarten: Blueten
	[Color(0.66, 0.58, 0.24), Color(0.88, 0.74, 0.3), 0.32],    # Goldener Hain
	[Color(0.18, 0.22, 0.35), Color(0.3, 0.32, 0.6), 0.22],     # Sternenwald
	[Color(0.58, 0.72, 0.7), Color(0.74, 0.7, 0.92), 0.24],     # Kristall-Hain: Prismen
	[Color(0.4, 0.3, 0.44), Color(0.55, 0.36, 0.68), 0.26],     # Uralt-Grenze
]
## Licht und Farbstil machen Farben kraeftiger: Bodenfarben vorher etwas entsaettigen (nicht zu bunt)
func _ground_mild(c: Color) -> Color:
	var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	return c.lerp(Color(l, l, l), 0.35)


const HAIN_POS := Vector3(-92, 0, 270)   # Ewiger Hain: waechst immer wieder nach
const HAIN_HALF := 13.0
const HAIN_PRICE := 25000.0
const SIZE_R := [0.75, 1.0, 1.4]     # klein, mittel, dick
const SIZE_HP := [0.6, 1.0, 2.2]
const SIZE_WOOD := [1, 2, 3]
# Zonen: Gebiet, Holzart, Rinde, Blaetter, Kronenform
const ZONES := [
	{},
	{"name": "Bambus-Lichtung", "wood": "Bambus", "bark": Color(0.62, 0.8, 0.32), "leaf": Color(0.45, 0.85, 0.3), "crown": "tuft"},
	{"name": "Kiefernhain", "wood": "Kiefer", "bark": Color(0.5, 0.33, 0.2), "leaf": Color(0.18, 0.52, 0.3), "crown": "cone"},
	{"name": "Farn-Senke", "wood": "Baumfarn", "bark": Color(0.42, 0.36, 0.22), "leaf": Color(0.3, 0.7, 0.25), "crown": "tuft"},
	{"name": "Gummiwald", "wood": "Gummibaum", "bark": Color(0.58, 0.52, 0.44), "leaf": Color(0.3, 0.72, 0.25), "crown": "ball"},
	{"name": "Bananen-Hain", "wood": "Bananenholz", "bark": Color(0.55, 0.5, 0.3), "leaf": Color(0.55, 0.85, 0.2), "crown": "tuft"},
	{"name": "Teak-Tal", "wood": "Teak", "bark": Color(0.62, 0.42, 0.22), "leaf": Color(0.45, 0.72, 0.2), "crown": "ball"},
	{"name": "Nebelwald", "wood": "Nebelholz", "bark": Color(0.5, 0.5, 0.56), "leaf": Color(0.45, 0.68, 0.62), "crown": "ball"},
	{"name": "Orchideen-Hang", "wood": "Orchideenholz", "bark": Color(0.45, 0.35, 0.3), "leaf": Color(0.9, 0.45, 0.75), "crown": "ball"},
	{"name": "Mahagoni-Schlucht", "wood": "Mahagoni", "bark": Color(0.58, 0.22, 0.15), "leaf": Color(0.28, 0.62, 0.2), "crown": "flat"},
	{"name": "Mangrovensumpf", "wood": "Mangrove", "bark": Color(0.38, 0.32, 0.2), "leaf": Color(0.25, 0.52, 0.28), "crown": "flat"},
	{"name": "Lianen-Dickicht", "wood": "Lianenholz", "bark": Color(0.35, 0.4, 0.22), "leaf": Color(0.18, 0.6, 0.22), "crown": "flat"},
	{"name": "Ebenholz-Hoehen", "wood": "Ebenholz", "bark": Color(0.16, 0.13, 0.13), "leaf": Color(0.2, 0.48, 0.28), "crown": "cone"},
	{"name": "Bambus-Schlucht", "wood": "Schluchtbambus", "bark": Color(0.55, 0.68, 0.3), "leaf": Color(0.4, 0.75, 0.3), "crown": "tuft"},  # Update 127 (war Wasserfall-Klippen)
	{"name": "Herbst-Ahornwald", "wood": "Ahorn", "bark": Color(0.5, 0.38, 0.28), "leaf": Color(0.95, 0.42, 0.12), "crown": "ball"},
	{"name": "Mangroven-Ufer", "wood": "Ufermangrove", "bark": Color(0.42, 0.36, 0.24), "leaf": Color(0.22, 0.5, 0.3), "crown": "flat"},  # Update 127 (war Eisenholz-Wald)
	{"name": "Vulkanhang", "wood": "Glutholz", "bark": Color(0.26, 0.12, 0.1), "leaf": Color(0.98, 0.45, 0.15), "crown": "ball"},
	{"name": "Aschewald", "wood": "Aschholz", "bark": Color(0.3, 0.28, 0.28), "leaf": Color(0.55, 0.55, 0.5), "crown": "cone"},
	{"name": "Kristallgrotte", "wood": "Kristallholz", "bark": Color(0.5, 0.72, 0.92), "leaf": Color(0.55, 0.88, 1.0), "crown": "cone"},
	{"name": "Leuchtpilz-Wald", "wood": "Mondholz", "bark": Color(0.35, 0.38, 0.6), "leaf": Color(0.45, 0.55, 0.95), "crown": "ball"},
	{"name": "Wolkenwald", "wood": "Wolkenholz", "bark": Color(0.5, 0.55, 0.46), "leaf": Color(0.78, 0.88, 0.82), "crown": "ball"},  # Update 127: moosiger Nebelwald
	{"name": "Kirschbluetengarten", "wood": "Kirschholz", "bark": Color(0.45, 0.25, 0.22), "leaf": Color(1.0, 0.7, 0.82), "crown": "flat"},
	{"name": "Goldener Hain", "wood": "Goldholz", "bark": Color(0.82, 0.62, 0.2), "leaf": Color(1.0, 0.82, 0.25), "crown": "flat"},
	{"name": "Sternenwald", "wood": "Sternholz", "bark": Color(0.18, 0.2, 0.32), "leaf": Color(0.3, 0.35, 0.85), "crown": "cone"},
	{"name": "Kristall-Hain", "wood": "Prismenholz", "bark": Color(0.72, 0.8, 0.95), "leaf": Color(0.6, 0.95, 0.7), "crown": "cone"},  # Update 127 (war Regenbogen-Wald)
	{"name": "Uralt-Grenze", "wood": "Uraltholz", "bark": Color(0.42, 0.26, 0.42), "leaf": Color(0.62, 0.36, 0.88), "crown": "ball"},
	# Update 43: Insel-Baeume hinter dem Mega-Baum (t_zone MAX_ZONE+1..+3, Wert waechst mit eurer besten Zone mit)
	{"name": "Riesenpilz-Wald", "wood": "Riesenpilz", "bark": Color(0.95, 0.8, 0.6), "leaf": Color(0.85, 0.2, 0.16), "crown": "flat"},
	{"name": "Versteinerter Wald", "wood": "Steinholz", "bark": Color(0.7, 0.62, 0.5), "leaf": Color(0.72, 0.68, 0.58), "crown": "ball"},
	{"name": "Schnee-Berg", "wood": "Schneetanne", "bark": Color(0.32, 0.22, 0.16), "leaf": Color(0.86, 0.93, 0.96), "crown": "cone"},
]
# Bossbaeume: kein Kampf, nur riesig viel Leben. Heilen sich, wenn keiner haut.
const BOSSES := [
	{"name": "Opa Eiche", "bark": Color(0.45, 0.3, 0.18), "leaf": Color(0.3, 0.6, 0.22), "item": "melone"},
	{"name": "Bananen-Riese", "bark": Color(0.6, 0.48, 0.25), "leaf": Color(0.85, 0.88, 0.25), "item": "banane"},
	{"name": "Kokos-Kanone", "bark": Color(0.55, 0.4, 0.25), "leaf": Color(0.35, 0.75, 0.3), "item": "kokos"},
	{"name": "Kristall-Koloss", "bark": Color(0.45, 0.65, 0.95), "leaf": Color(0.6, 0.9, 1.0), "item": "juwel"},
	{"name": "Goldener Ur-Baum", "bark": Color(0.85, 0.65, 0.2), "leaf": Color(1.0, 0.85, 0.3), "item": "gold"},
]
const TEMPLES := [Vector3(77, 0, 179), Vector3(-221, 0, 49), Vector3(316, 0, 519), Vector3(-354, 0, 783), Vector3(762, 0, 518)]  # Update 49: mit der Karte nach aussen gewandert

# Gebaeude im Camp (Plätze: lagerplan.gd)
const BUILDINGS := {
	"schmiede": {"name": "Schmiede"},
	"rucksack": {"name": "Rucksack-Laden"},
	"muehle": {"name": "Sägemühle"},
	"garage": {"name": "Werkstatt"},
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
	{"name": "Mond-Sichelaxt", "cd": 0.18, "m": 12}, {"name": "Kettensaege", "cd": 0.14, "saw": true, "m": 3}, {"name": "Turbo-Saege", "cd": 0.12, "saw": true, "m": 4},
	{"name": "Laser-Saege", "cd": 0.1, "saw": true, "m": 6}, {"name": "Quanten-Saege", "cd": 0.09, "saw": true, "m": 8}, {"name": "Plasma-Saege", "cd": 0.08, "saw": true, "m": 10},
	{"name": "Donner-Saege", "cd": 0.07, "saw": true, "m": 11}, {"name": "Sternen-Saege", "cd": 0.06, "saw": true, "m": 13}, {"name": "Ur-Klinge", "cd": 0.05, "blade": true, "m": 14},
]
const WEAPONS := [  # Update 85 (Adrian: "die Waffen sind kacke ... das ist ein Holzfäller-Spiel"): alles Holzfaeller-Werkzeug, Modelle in art/waffen2.py
	{"name": "Wurfbeil", "price": 25000, "range": 30.0, "dmg": 1, "cd": 0.6, "zone": 4, "model": "Wurfbeil", "proj": "ProjBeil", "dreh": true},
	{"name": "Flößerhaken", "price": 250000, "range": 26.0, "dmg": 2, "cd": 0.8, "zone": 6, "model": "Floesserhaken", "proj": "ProjHaken"},
	{"name": "Keil-Armbrust", "price": 2000000, "range": 34.0, "dmg": 3, "cd": 0.9, "zone": 7, "model": "KeilArmbrust", "proj": "ProjKeil"},
	{"name": "Harz-Spritze", "price": 20000000, "range": 28.0, "dmg": 3, "cd": 0.35, "zone": 9, "model": "HarzSpritze", "proj": "ProjHarz", "kleb": true},
	{"name": "Stamm-Kanone", "price": 1500000000, "range": 45.0, "dmg": 7, "cd": 1.3, "zone": 12, "model": "StammKanone", "proj": "ProjStamm", "dreh": true},
	{"name": "Sägen-Werfer", "price": 120000000000, "range": 50.0, "dmg": 12, "cd": 0.45, "zone": 15, "model": "SaegenWerfer", "proj": "ProjSaege", "zurueck": true},
]
const ITEMS := {
	"kokos": {"name": "Kokosnuss", "color": Color(0.55, 0.36, 0.2), "sell": 12, "use": "Schneller laufen (60 s)"},
	"melone": {"name": "Melone", "color": Color(0.35, 0.8, 0.3), "sell": 20, "use": "Doppelt so stark hacken (60 s)"},
	"banane": {"name": "Banane", "color": Color(1, 0.88, 0.2), "sell": 8, "use": "Affen lassen dich in Ruhe (90 s)"},
	"gold": {"name": "Goldene Frucht", "color": Color(1, 0.75, 0.05), "sell": 600, "use": "Doppeltes Geld fürs Team (30 s)"},
	"juwel": {"name": "Tempel-Juwel", "color": Color(0.3, 0.9, 1.0), "sell": 6000, "use": ""},
	"fisch": {"name": "Dschungel-Barsch", "color": Color(0.35, 0.6, 0.4), "sell": 60, "use": ""},
	"kugelfisch": {"name": "Kugelfisch", "color": Color(0.95, 0.7, 0.25), "sell": 400, "use": ""},
	"goldfisch": {"name": "Goldfisch", "color": Color(1, 0.75, 0.15), "sell": 2500, "use": ""},
	"stiefel": {"name": "Alter Stiefel", "color": Color(0.4, 0.26, 0.15), "sell": 1, "use": ""},
	"grillfisch": {"name": "Grillfisch", "color": Color(0.75, 0.48, 0.22), "sell": 150, "use": "Holz bringt 30% mehr Geld (90 s)"},
	# v19 Schreinerei: Wert = Staemme x 6 x Bonus (lohnt sich mehr als rohes Holz, am meisten ueber Auftraege)
	"stuhl": {"name": "Stuhl", "color": Color(0.78, 0.56, 0.33), "sell": 50, "use": ""},
	"kohle": {"name": "Holzkohle", "color": Color(0.15, 0.15, 0.15), "sell": 36, "use": ""},
	"tisch": {"name": "Tisch", "color": Color(0.78, 0.56, 0.33), "sell": 108, "use": ""},
	"karte": {"name": "Schatzkarte", "color": Color(0.93, 0.86, 0.68), "sell": 150, "use": "Zeigt den Weg zum nächsten Schatz"},
	"schrank": {"name": "Schrank", "color": Color(0.6, 0.4, 0.22), "sell": 240, "use": ""},
	"pferd": {"name": "Schaukelpferd", "color": Color(0.78, 0.56, 0.33), "sell": 357, "use": ""},
	"boot": {"name": "Holzboot", "color": Color(0.6, 0.4, 0.22), "sell": 648, "use": ""},
	"thron": {"name": "Holz-Thron", "color": Color(1, 0.75, 0.2), "sell": 1800, "use": ""},
	# Update 59: neue Schreinerei-Rezepte
	"holzkiste": {"name": "Holzkiste", "color": Color(0.76, 0.54, 0.32), "sell": 64, "use": ""},
	"leiter": {"name": "Leiter", "color": Color(0.6, 0.4, 0.22), "sell": 72, "use": ""},
	"fass": {"name": "Fass", "color": Color(0.6, 0.4, 0.22), "sell": 80, "use": ""},
	"glaterne": {"name": "Gluehwuermchen-Laterne", "color": Color(0.8, 1.0, 0.4), "sell": 140, "use": ""},
	"haengematte": {"name": "Haengematte", "color": Color(0.85, 0.2, 0.2), "sell": 290, "use": ""},
	"tabak": {"name": "Tabakblaetter", "color": Color(0.62, 0.42, 0.18), "sell": 40, "use": ""},
	"gras": {"name": "Gras-Knospen", "color": Color(0.45, 0.7, 0.3), "sell": 120, "use": ""},
	"zigarette": {"name": "Zigarette", "color": Color(0.97, 0.96, 0.92), "sell": 90, "use": "+30 % Hack-Schaden (5 min)"},
	"joint": {"name": "Joint", "color": Color(0.9, 0.85, 0.7), "sell": 350, "use": "Riesige Schwachstellen + Fressflash (6 min)"},
	"zigarre": {"name": "Zigarre", "color": Color(0.42, 0.26, 0.13), "sell": 300, "use": "Holz verkaufen +50 % (7 min)"},
	"sporen": {"name": "Leuchtsporen", "color": Color(0.6, 0.35, 0.8), "sell": 1200, "use": "+1 Stamm pro gefälltem Baum (4 min)"},
	"fossil": {"name": "Ammonit-Fossil", "color": Color(0.75, 0.62, 0.45), "sell": 5000, "use": ""},
	"eiskristall": {"name": "Eiskristall", "color": Color(0.65, 0.88, 1.0), "sell": 1800, "use": "Doppelt so stark hacken (3 min)"},
	# Update 44 Minen: Erze fuer die Zwergen-Schmiede
	"splitter": {"name": "Axt-Splitter", "color": Color(0.75, 0.78, 0.85), "sell": 20, "use": ""},  # Update 115: aus zerlegten Äxten
	"kupfer": {"name": "Kupfererz", "color": Color(0.9, 0.5, 0.25), "sell": 150, "use": ""},
	"eisen": {"name": "Eisenerz", "color": Color(0.62, 0.4, 0.32), "sell": 300, "use": ""},
	"gluterz": {"name": "Gluterz", "color": Color(1.0, 0.45, 0.1), "sell": 600, "use": ""},
	"kristall": {"name": "Höhlen-Kristall", "color": Color(0.45, 0.9, 1.0), "sell": 1500, "use": ""},
	"bernstein": {"name": "Bernstein", "color": Color(1.0, 0.65, 0.15), "sell": 1200, "use": ""},
	"relikt": {"name": "Zwergen-Relikt", "color": Color(1.0, 0.78, 0.25), "sell": 4000, "use": ""},
	"pilz": {"name": "Dschungel-Pilz", "color": Color(0.85, 0.15, 0.12), "sell": 25, "use": "+1 Stamm pro gefälltem Baum (2 min)"},
	"keil": {"name": "Spaltkeil", "color": Color(0.74, 0.52, 0.31), "sell": 6, "use": "Doppelt so stark hacken (90 s)"},  # Update 103: Werkbank
	"sandale": {"name": "Rinden-Sandalen", "color": Color(0.6, 0.4, 0.23), "sell": 6, "use": "Schneller laufen (90 s)"},
	"scheuche": {"name": "Affen-Scheuche", "color": Color(0.85, 0.3, 0.25), "sell": 9, "use": "Affen lassen dich in Ruhe (150 s)"},
	"messer": {"name": "Schnitzmesser", "color": Color(0.7, 0.72, 0.76), "sell": 8, "use": "+25 % Hack-Schaden, scharf (4 min)"},  # C-Liste Handwerk 2
	"klompen": {"name": "Holzschuhe", "color": Color(0.74, 0.52, 0.31), "sell": 10, "use": "Schneller laufen (4 min)"},
	"kiepe": {"name": "Kiepe", "color": Color(0.86, 0.7, 0.36), "sell": 14, "use": "+1 Stamm pro gefälltem Baum (3 min)"},
	"hocker": {"name": "Hocker", "color": Color(0.6, 0.4, 0.23), "sell": 12, "use": "Hinsetzen, ausgeruht: +15 % Hack-Schaden (6 min)"},
	"kiste": {"name": "Holzkiste", "color": Color(0.55, 0.34, 0.17), "sell": 200, "use": "Aufmachen! Was ist wohl drin?"},
	"samen": {"name": "Dschungel-Samen", "color": Color(0.55, 0.62, 0.25), "sell": 30, "use": ""},  # Update 120: Erkundung
	"edelholz": {"name": "Edelholz", "color": Color(0.62, 0.2, 0.14), "sell": 250, "use": ""},
	"morgenholz": {"name": "Morgenrot-Holz", "color": Color(1.0, 0.45, 0.36), "sell": 400, "use": ""},  # Update 132: von glühenden Bäumen
	"schnipsel": {"name": "Karten-Schnipsel", "color": Color(0.93, 0.86, 0.68), "sell": 20, "use": ""},
	"seite": {"name": "Tagebuch-Seite", "color": Color(0.93, 0.85, 0.65), "sell": 1, "use": ""},
	"goldpilz": {"name": "Goldpilz", "color": Color(1.0, 0.75, 0.15), "sell": 900, "use": "30 s DOPPELTES GELD fürs Team"},
	# v34 Hexenkessel: Traenke halten lange, Feuerwerk ist reine Show (und manchmal ein Knaller in der Hand)
	"trank_kraft": {"name": "Kraft-Trank", "color": Color(0.95, 0.15, 0.12), "sell": 260, "use": "Doppelt so stark hacken (8 min)"},
	"trank_flink": {"name": "Flink-Trank", "color": Color(0.2, 0.85, 1.0), "sell": 220, "use": "Schneller laufen (8 min)"},
	"trank_glueck": {"name": "Gold-Trank", "color": Color(1.0, 0.8, 0.1), "sell": 420, "use": "Holz bringt 30% mehr Geld (10 min)"},
	"obsidian": {"name": "Obsidian", "color": Color(0.25, 0.15, 0.35), "sell": 900, "use": ""},  # Update 37: vom Vulkan
	"ente": {"name": "Gummi-Ente", "color": Color(1, 0.85, 0.15), "sell": 250, "use": ""},  # Update 42: Quietsch! (beim Angeln)
	"harz": {"name": "Baumharz", "color": Color(0.85, 0.45, 0.06), "sell": 45, "use": ""},  # v33: tropft beim Hacken manchmal raus
	"feuerwerk": {"name": "Riesen-Rakete", "color": Color(0.9, 0.15, 0.12), "sell": 150, "use": "Riesiges Feuerwerk für alle! (selten knallt es in der Hand)"},
}
const HOTBAR := ["kokos", "melone", "banane", "grillfisch", "gold"]  # Tasten 1-5: sofort essen
const SKINS := [
	{"name": "Rotes Karohemd", "a": Color(0.85, 0.15, 0.15), "b": Color(0.2, 0.05, 0.05), "hat": Color(0.25, 0.25, 0.3)},
	{"name": "Blaues Karohemd", "a": Color(0.2, 0.4, 0.85), "b": Color(0.05, 0.05, 0.2), "hat": Color(0.9, 0.2, 0.15)},
	{"name": "Grünes Karohemd", "a": Color(0.2, 0.65, 0.25), "b": Color(0.05, 0.2, 0.05), "hat": Color(1, 0.65, 0.1)},
	{"name": "Gelb-Schwarz", "a": Color(1, 0.85, 0.15), "b": Color(0.1, 0.1, 0.1), "hat": Color(0.1, 0.1, 0.1)},
	{"name": "Rosa Bonbon", "a": Color(1, 0.55, 0.75), "b": Color(0.6, 0.2, 0.4), "hat": Color(1, 1, 1)},
	{"name": "Holzfaeller-Profi", "a": Color(0.6, 0.38, 0.15), "b": Color(0.9, 0.7, 0.25), "hat": Color(1, 0.8, 0.1)},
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
var plant_defs := []                 # Update 49: [Mesh, Dichte, Farben, Groesse, Hoehe, Sichtweite, Wiesen-Faktor]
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
var gh: Node  # Update 81: gaensehaut.gd (Upgrade-Banner, Probeschlag, Zonen-Zeremonie, Glueckskarten)
var foerder: Node  # Update 93: foerder.gd (Fließbänder, Einwurf-Trichter, Lagerhalle, Helfer-Schubkarren)
var hschule: Node  # helferschule.gd: nur noch die Ausrüstung je Helfer-Level (Halstuch)
var tbaum: Node  # Update 100: talentbaum.gd (echter Talent-Baum neben dem Ur-Altar)
var rucksack3d: Node  # Update 104: rucksack3d.gd (Blick in den offenen Rucksack, Sachen am Gürtel)
var regal: Node  # Update 104: regal.gd (Rohstoff-Regal neben dem Holzlager, Team-Vorrat)
var ausbau: Node  # ausbau.gd: neue Teile fallen an die Station, kurzer Kamera-Blick
var upgf: Node  # Update 105: upgfenster.gd (Upgrade-Fenster neben dem Ding, Pyramiden-Prinzip)
var draussen: Node  # Update 122: draussen.gd (Außenposten, Wegweiser, Regen-/Trockenzeit, Karawane)
var holzhof: Node  # Update 105: holzhof.gd (zentraler Holzhof, alle Verkaufswege laufen hier durch)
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
var haende: Node  # Update 106: haende.gd (Ego-Hände: Essen, Kaufen, Bauen, Tragen)
var schmiede2: Node  # Update 106: amboss.gd (Schmieden mit den Händen: Esse, Amboss im Takt, Wasser, Schleifstein)
var industrie: Node  # C-Liste: industrie.gd (Fabrik-Kette und Sägemühle sichtbar in der Welt)
var stoerer: Node  # C7: stoerer.gd (Ferkel, Tukane, Affen-Bande)
var totems: Node  # C7: totems.gd (Totem-Plätze mit Wirkung im Umkreis)
var spiel: Node  # C7: spiel.gd (Glücksrad, Auktion mit Tieren, Holzfäller-Würfel)
var berufe: Node  # Update 120: berufe.gd + erkundung.gd (Helfer-Berufe, Expeditions-Tor)
var funktionen: Node  # Update 125: funktionen.gd (Museum, Taverne & Dorf, Gärtnerei & Baumhaus, Kapi-Stall, Foto-Kamera)
var bauwerk: Node  # C-Liste: bauwerk.gd (Aussichtsturm), darin .wett (wettbewerb.gd) und .park (skulpturen.gd)
var viertel: Node  # Update 109: viertel.gd (Holzfäller-Viertel, Laternen an den Wegen, Glühwürmchen)
var lplan = LP.new(self)  # Update 132: lagerplan.gd (Plätze, Straßen, Wände umgehen)
var schilder: Node  # Update 132: schilder.gd (Holzschilder an Gebäuden und Vierteln)
var umzug: Node  # Update 109: umzug.gd (Station ansehen, [U] halten: umziehen)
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
var waechter: Node  # Update 72: waechter.gd (Waechter-Baeume, Expedition ins Nebeltal)
var handy: Node  # Update 71: handy.gd (kurze Runden am Handy)
var komfort: Node  # Update 70: komfort.gd (Farbfilter, Vorlesen, Zoom, Tastenhilfe, Controller)
var look: Node  # Update 69: look.gd (Huete, Handschuhe, Tattoos, Gangarten, Bart, Essen)
var feste: Node  # Update 68: feste.gd (Haendler, Feiertage, Axtwerfen, Schnitzen, Boerse)
var minen2: Node  # Update 67: minen2.gd (Lore, Bruni, Fiete, Grotte, Felsspalten, Bambus)
var welt2: Node  # Update 66: welt2.gd (Schoenere Welt)
var menues: Node  # Update 65: menues.gd (Menues mit Gefuehl)
var finale: Node3D  # Update 61: finale.gd (Mega-Baum wehrt sich, Endflug, Denkmal, Laternen)
var aexte: Node  # Update 60: aexte.gd (Axt-Sammlung, Schmieden im Takt, Axt-Wand)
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
var helper_nodes: Array = []
var helper_root: Node3D           # sichtbare Helfer im Camp
var helper_shown := []
var double_until := 0.0     # Restsekunden "doppeltes Geld"
var stats := {}             # Name -> {holz, baeume, boss}
# Pro Spieler
var carry := {}             # peer -> Anzahl Staemme
var carry_z := {}           # peer -> PackedByteArray Zonen der ersten 5 Staemme (Update 85)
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
var t_slot := PackedInt32Array()     # Platz im MultiMesh seines Blocks
var chunk_trees := {}                # Vector2i -> PackedInt32Array
var chunk_vis := {}                  # Vector2i -> [trunk_mm, ball_mm, cone_mm]
var tree_bodies := {}                # Index -> StaticBody3D (nur in Spielernaehe)
var body_acc := 0.0
var chunk_acc := 0.0
var bark_mat: StandardMaterial3D
var vc_mat: StandardMaterial3D
var leaf_mat: StandardMaterial3D
var wind_now := 1.0
var leaf_cone: ShaderMaterial  # wie leaf_shader, ohne Blueten (Nadelbaeume)
var leaf_shader: ShaderMaterial  # Update 57: Kronen im Wind (shaders/laub.gdshader); leaf_mat bleibt fuer fallende Kronen
var trunk_mesh: Mesh
var ball_mesh: Mesh
var cone_mesh: Mesh
var tree_shapes := {}                # "r,h" -> CylinderShape3D
var specials := {}                   # id -> Gold-, Boss- oder Mega-Baum
var next_special := 1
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
var item_mesh: SphereMesh
var item_mats := {}
var players_node: Node3D
var sun: DirectionalLight3D
var env_res: Environment
var fire_flames: Array = []
var sawdust_pile: MeshInstance3D
var foot_pool: Array = []  # v30 Fussspuren (Decals, reihum wiederverwendet)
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
var load_btn: Button
var slot_pick: OptionButton
var font_med: Font
var font_bold: Font
var menu_cam: Camera3D
var menu_dummy: Node3D
var skin_pick: OptionButton
var lan_box: VBoxContainer
var stats_panel: Control
var money_label: Label
var bag_lbl: Label
var bag_bar: ProgressBar
var hud: Label
var info_label: Label
var msg_label: Label
var toast_box: VBoxContainer
var aim_label: Label
var msg_panel: PanelContainer
var shown_money := 0.0
var win_label: Label
var last_click_ms := 0
var maus_ms := 0
var overlay_jetzt := false  # nach einem Kauf sofort neu füllen (neuer Preis), nicht erst wenn die Maus weg ist  # letzte Mausbewegung (Fenster nicht umbauen, während man zielt)
var ende_who := ""
var combo_label: Label
var crosshair: Label
var goal_panel: PanelContainer
var goal_label: Label
var goal_bar: ProgressBar
var goal_tip: Label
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
var aim_text := ""
var aim_info := {}  # Update 84: Ziel unterm Fadenkreuz fuer den Lebensring (hud2.gd)
var hud2: Node
var wz2: Node
var messages: Array = []

# Netzwerk & Sonstiges
var my_name := "Holzfaeller"
var my_skin := 0
var local_player: Node3D
var in_game := false
var next_drop_id := 1
var last_hit := {}
var last_warn := {}
var last_shot := {}
var monkey_acc := 0.0
var monkey_send_acc := 0.0
var autosave_acc := 0.0
var stats_acc := 0.0
var fruit_acc := 0.0
var pickup_acc := 0.0
var sell_acc := 0.0
var lan_out: PacketPeerUDP
var lan_in: PacketPeerUDP
var lan_acc := 0.0
var lan_games := {}
var upnp_status := ""
var upnp_thread: Thread
var upnp_obj: UPNP
var join_token := 0


func _ready() -> void:
	print("Dschungelsäge Version ", VERSION)
	mobile = OS.has_feature("mobile") or "--mobile" in OS.get_cmdline_user_args()
	_setup_input()
	get_tree().node_added.connect(_on_node_added)
	for k in BUILDINGS:
		station_pos[k] = LP.station(k)
		station_rot[k] = LP.dreh(k)
	_init_market()
	var t0 := Time.get_ticks_msec()
	_build_world()
	print("Welt gebaut in ", Time.get_ticks_msec() - t0, " ms")
	_build_ui()
	seele = preload("res://ui_seele.gd").new()  # Update 56: Fenster mit Seele
	seele.name = "UiSeele"
	seele.main = self
	add_child(seele)
	seele.setup()
	_load_settings()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): _show_menu("Verbindung fehlgeschlagen. Stimmt der Code? Ist der Host online?"))
	multiplayer.server_disconnected.connect(func(): _show_menu(Engine.get_meta("kick_msg", "Der Host hat das Spiel beendet.")))
	get_tree().auto_accept_quit = false

	var args: PackedStringArray = PackedStringArray() if Engine.has_meta("args_done") else OS.get_cmdline_user_args()
	Engine.set_meta("args_done", true)  # nach Rueckkehr ins Menue nicht nochmal automatisch beitreten
	for arg in args:
		if arg.begins_with("--port="):
			PORT = int(arg.trim_prefix("--port="))
	for arg in args:
		if arg == "--host":
			_host(false)
		elif arg.begins_with("--join="):
			ip_edit.text = arg.trim_prefix("--join=")
			_join()
		elif arg == "--selftest":
			cfg.tut = 99
			_selftest.call_deferred()
		elif arg == "--lanlist":
			get_tree().create_timer(4.0).timeout.connect(func():
				print("LANLIST ", lan_games.size(), " ", lan_games.keys())
				get_tree().quit())
		elif arg == "--shot":
			if not "--tut" in args:
				cfg.tut = 99  # Screenshots ohne Tutorial-Kasten (nicht gespeichert)
			_shot.call_deferred()



func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if in_game and multiplayer.is_server():
			save_game()
		get_tree().quit()


func _exit_tree() -> void:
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
	_add_keys("tut_skip", [KEY_F1])
	_add_keys("mount", [KEY_H])
	_add_keys("haken", [KEY_G])
	_add_keys("ab_wirbel", [KEY_Q])
	_add_keys("ab_abprall", [KEY_R])
	_add_keys("ab_sog", [KEY_F])
	_add_keys("werfen", [KEY_X])
	_add_keys("tagebuch", [KEY_J])
	_add_keys("weltkarte", [KEY_M])
	_add_keys("lupe", [KEY_C])  # Update 88: Zoom halten
	_add_keys("team", [KEY_T])
	_add_keys("juwelen", [KEY_K])  # Update 101
	_add_keys("werte", [KEY_O])  # Update 112: eigene Werte direkt (Adrian: neue Tasten für Werte usw.)
	_add_keys("aufgaben", [KEY_L])  # Update 112: Aufgaben direkt (L war vorher nur ein Hinweis auf die Rangtafel)
	_add_keys("namen", [KEY_ALT])  # Update 106: Namen der Helfer zeigen (halten); N ist Affen-Werkzeug-Wechsel
	for i in HOTBAR.size():
		_add_keys("item%d" % (i + 1), [KEY_1 + i])
	for pair in [["chop", MOUSE_BUTTON_LEFT], ["shoot", MOUSE_BUTTON_RIGHT], ["ping", MOUSE_BUTTON_MIDDLE]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			var mb := InputEventMouseButton.new()
			mb.button_index = pair[1]
			InputMap.action_add_event(pair[0], mb)
	_add_pad_events()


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
		if rucksack3d and not mobile:  # Update 104: Blick in den Rucksack statt Liste
			rucksack3d.umschalten()
		else:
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
	elif _hotbar_input(event):
		pass
	elif _ability_input(event):
		pass
	elif event.is_action_pressed("tagebuch"):
		open_overlay("" if overlay_kind == "tagebuch" else "tagebuch")
	elif event.is_action_pressed("weltkarte"):
		open_overlay("" if overlay_kind == "weltkarte" else "weltkarte")
	elif event.is_action_pressed("team"):
		open_overlay("" if overlay_kind == "team" else "team")
	elif event.is_action_pressed("juwelen") and juwelen:
		juwelen.umschalten()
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
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			open_overlay("einstellungen")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("copy_ip") and multiplayer.is_server():
		var codes := "   ".join(host_codes())
		DisplayServer.clipboard_set(codes)
		notify_local("Code kopiert: " + codes)
	elif event.is_action_pressed("save"):
		if multiplayer.is_server():
			save_game()
			notify_local("Gespeichert!")
		else:
			notify_local("Nur der Host kann speichern (der Spielstand liegt bei ihm).")


# ---------------------------------------------------------------- Zahlen & Formeln (exponentiell)

func fmt(n: float) -> String:
	var a: float = absf(n)
	var units := ["", "K", "Mio", "Mrd", "Bio", "Brd", "Trio"]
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


func tool_tier() -> int:
	return mini(tool_level / 5, TOOL_TIERS.size() - 1)


func tool_name() -> String:
	return "%s%s  \"%s\" Lv %d" % [TOOL_TIERS[tool_tier()].name, tool_stand(), str(prog.get("axe_name", "Berta")), int(prog.get("axe_lvl", 0)) + 1]


## " geschliffen" / " veredelt" / "" (frisch geschmiedet)
func tool_stand() -> String:
	return ["", " geschliffen", " veredelt"][(tool_level % 5 + 1) / 2]


func tool_dmg() -> float:
	return tool_dmg_fuer(_my_id())


## Update 115: Grundschaden kommt von der eigenen Axt (beute.gd), dazu die gedeckelten Dauer-Boni.
func tool_dmg_fuer(peer: int) -> float:
	return beute.dmg(peer) * dauer_mult(peer) * tool_faktor(tool_level)


## Werkzeug-Kauf (Adrian: "jedes Mal eine Animation ist kacke ... wenige, dafür teurer und besonderer"):
## pro Axt nur noch drei Käufe: Schleifen (+1 Stufe), Veredeln (+2), dann die neue Axt (+2 = nächste Art).
## So wird jeder Schritt teurer als der davor, die neue Axt ist der grosse (und teuerste) Moment.
## Der Schaden davon zählt NICHT in den +60 %-Deckel, damit man jeden Sprung spürt.
const TOOL_SCHRITT := 1.12   # Schleifen und Veredeln: je +12 % Schaden
const TOOL_NEU := 1.505      # neue Axt: +20 % gegenüber der veredelten (1.12 x 1.12 x 1.2), dazu schneller
const TOOL_AUFSCHLAG := 1.15 # ein Sprung kostet die übersprungenen Stufen zusammen, etwas teurer


## nächste Stufe nach l: 0 -> 1 (Schleifen) -> 3 (Veredeln) -> 5 (neue Axt). Andere Stufen (alte Spielstände) gehen mit.
func tool_ziel(l: int) -> int:
	var r := l % 5
	return l + 1 if r == 0 else l - r + (3 if r < 3 else 5)


## Was der nächste Kauf ab Stufe l ist: "Schleifen", "Veredeln" oder "Neue Axt"
func tool_schritt(l: int) -> String:
	var r := l % 5
	return "Schleifen" if r == 0 else ("Veredeln" if r < 3 else "Neue Axt")


func tool_faktor(l: int) -> float:
	return pow(TOOL_NEU, l / 5) * pow(TOOL_SCHRITT, (l % 5 + 1) / 2)


## So stark ist das Werkzeug, mit dem man in Zone z kommt (3 Stufen pro Zone = 0,6 Äxte). Die Bäume dort sind um so viel zäher,
## damit es bei 8-12 Schlägen (beute.gd) bleibt. Steckt in zone_hp und nicht im Schaden: dein Schaden sinkt nie, wenn eine Zone aufgeht.
## +0,2: Prüf-Spieler (--simbot) war sonst ab Zone 3 gut 20 % schneller als vorher.
func tool_norm(z: int) -> float:
	return pow(TOOL_NEU, 0.6 * (clampi(z, 1, MAX_ZONE) - 1) + 0.2)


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


## Update 115: alle festen Boni (Werkzeug-Stufe, Talente, Kraft, Tiere, Feste ...) zusammen
## geben höchstens +60 %. So bleibt ein Baum der eigenen Zone bei etwa 8-12 Schlägen;
## schneller wird man über bessere Beute-Äxte und kurze Buffs, nicht über endlose Faktoren.
const DAUER_MAX := 0.6


func dauer_roh(peer: int) -> float:
	return perm_bonus() * (1.0 + 0.05 * ps(peer, "kraft") + 0.01 * role_lvl(peer, "faeller")) * aexte.dmg_mult(peer) * tiere.dmg_mult(peer) * geschichten.dmg_mult(peer) * welt2.dmg_mult(peer) * feste.dmg_mult(peer) * dorf.dmg_mult(peer)


func dauer_mult(peer: int) -> float:
	return 1.0 + DAUER_MAX * (1.0 - 1.0 / maxf(1.0, dauer_roh(peer)))


func perm_dmg_mult() -> float:
	return dauer_mult(_my_id())


func perm_bonus() -> float:
	return (1.0 + 0.2 * tal("axt")) * (1.0 + 0.08 * u("schaerfe")) * (1.0 + 0.01 * int(prog.get("lvl", 0))) * (1.0 + 0.03 * int(prog.get("axe_lvl", 0))) * (1.0 + 0.08 * zw_lvl("wetz")) * (1.15 if prog.get("excal", false) else 1.0) * (werkbank2.dmg_mult() if werkbank2 else 1.0) * (koehlerei.dmg_mult() if koehlerei else 1.0)


func tool_cd() -> float:
	return tool_cd_fuer(_my_id())


func tool_cd_fuer(peer: int) -> float:
	return TOOL_TIERS[tool_tier()].cd * beute.cd_mult(peer) * (1.0 - 0.025 * u("tempo")) * (1.0 - 0.05 * rune_lvl("wind")) * (waechter.lauf_cd(peer) if waechter else 1.0)


func tool_price() -> float:
	var p := 0.0
	for l in range(tool_level, tool_ziel(tool_level)):
		p += 90.0 * pow(1.62, l)  # Update 39 Bremse  # v17: Start langsamer, spaeter guenstiger
	return p * TOOL_AUFSCHLAG * geld_s()


func bag_cap_at(lvl: int) -> int:
	return 3 + lvl * 2  # Update 38: feste Schritte statt exponentiell


func bag_cap(peer := 0) -> int:
	return bag_cap_at(bag_level) + 5 * tal("rucksack") + 2 * u("taschen") + ps(peer if peer != 0 else _my_id(), "tragen") + KAPI_BAG[kapi_lvl()] + (draussen.klima.extra_platz() if draussen else 0)


func bag_price() -> float:
	return 70.0 * pow(1.55, bag_level) * geld_s()


func mill_mult() -> float:
	return mill_mult_at(mill_level)


## Update 38 (Adrian: endloses Hochstufen ist Quatsch): kleine feste Schritte, +20 % pro Stufe
func mill_mult_at(lvl: int) -> float:
	return (1.0 + 0.2 * lvl) * (1.0 + 0.06 * u("preis"))


## Update 38: 5 Stufen pro Zone fuer Werkzeug, Rucksack, Muehle und Magnet
const UP_PER_ZONE := 3  # Update 49: 25 Zonen x 3 = gleich viele Stufen wie frueher 15 x 5


func up_cap() -> int:
	return UP_PER_ZONE * unlocked_zone


func mill_price() -> float:
	return 140.0 * pow(1.6, mill_level) * geld_s()


func money_mult() -> float:
	return ((1.5 + 0.1 * u("nachtschicht")) if is_night() else 1.0) * (2.0 if double_until > 0.0 else 1.0) * (1.0 + base_bonus()) * (1.0 + 0.1 * blades) * book_mult() * (2.0 if world_event == "rausch" else 1.0) * (1.3 if world_event == "nebel" else 1.0) * welt2.vollmond_mult() * feste.money_mult() * (1.0 + 0.01 * int(prog.get("lvl", 0))) * (1.1 if juke and juke.playing and not juke.auto else 1.0) * (1.0 + 0.02 * prog.get("licht", []).size()) * (1.0 + 0.01 * prog.get("buch", []).size())  # v24 Lichtungen, v26 Tagebuch, v17 Level, v18 Musik-Bonus: wird mit dem Level immer schneller


func magnet_r() -> float:
	return 2.3 + magnet_level * 1.6 + 0.6 * u("magnetplus")


func magnet_price() -> float:
	return 250.0 * pow(2.6, magnet_level) * geld_s()


func item_value(key: String) -> float:
	return ITEMS[key].sell * zone_value(unlocked_zone) / 6.0 * mill_mult()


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
	sb.bg_color = Color(0.05, 0.06, 0.05, 0.5)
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
	item_mesh = _sphere(0.35)
	for k in ITEMS:
		var m := _mat(ITEMS[k].color)
		if k in ["gold", "juwel"]:
			m.emission_enabled = true
			m.emission = ITEMS[k].color
			m.emission_energy_multiplier = 1.5
		item_mats[k] = m

	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	sky_res = SkyProxy.new()
	sky_res.mat = ShaderMaterial.new()
	sky_res.mat.shader = load("res://shaders/himmel.gdshader")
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
	e.fog_aerial_perspective = 0.35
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
	schilder = preload("res://schilder.gd").new()  # Update 132
	schilder.main = self
	add_child(schilder)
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
	umzug = preload("res://umzug.gd").new()
	umzug.name = "Umzug"
	umzug.main = self
	add_child(umzug)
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
	var ground := StaticBody3D.new()
	ground.position = CENTER + Vector3(0, -1, 0)
	var gcs := CollisionShape3D.new()
	var gbs := BoxShape3D.new()
	gbs.size = Vector3(size, 2, size)
	gcs.shape = gbs
	ground.add_child(gcs)
	var gmi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	gmi.mesh = pm
	gmi.position.y = 1
	var gsh := Shader.new()
	gsh.code = GROUND_SHADER
	var gmat := ShaderMaterial.new()
	gmat.shader = gsh
	gmat.set_shader_parameter("camp", Vector2(CENTER.x, CENTER.z))
	gmat.set_shader_parameter("fab", Vector2(FAB_POS.x, FAB_POS.z))
	gmat.set_shader_parameter("hain", Vector2(HAIN_POS.x, HAIN_POS.z))
	gmat.set_shader_parameter("camp_r", ZR[0] - 3.0)
	if DisplayServer.get_name() != "headless":
		gmat.set_shader_parameter("lager", LP.maske())
		gmat.set_shader_parameter("lager_m", LP.MASKE_M)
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

	_build_sfx()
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
	stoerer.bauen()  # C7
	totems.bauen()
	spiel.bauen()
	berufe.bauen()
	funktionen.bauen()  # Update 125
	draussen.bauen()  # Update 122
	bauwerk.bauen()  # C-Liste
	viertel.bauen()
	schilder.bauen()  # Update 132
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
	pt.wait_time = 60.0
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
	"Badehaus": "handel", "Harzkueche": "holz", "Papiermuehle": "holz", "Zeitung": "handel", "Ruhmeshalle": "markt", "Wetterstation": "natur", "Leuchtturm": "handel",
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
const GELD_S := 0.33


func geld_s() -> float:
	return 1.0 if unlocked_zone <= 2 else pow(GELD_S, unlocked_zone - 2)


func zq(z: int) -> float:
	return 1.0 + (maxi(z, 1) - 1) * 14.0 / 24.0


func zone_value(z: int) -> float:
	return 6.0 * pow(3.5, zq(z) - 1.0) * geld_s()


func zone_price(z: int) -> float:
	return 8000.0 * pow(10.0, zq(z) - 2.0) * pow(0.9, tal("zone")) * geld_s()  # v29 + Update 35 (Adrian: "zu leicht in neue Zonen"): jede Zone ~2,5x mehr Staemme als die davor


## Update 117: Zonen mit Wächter kosten kein Geld mehr. Der gefallene Wächter (und das Level) öffnet die Hecke.
## zone_price bleibt als Maß für andere Preise (Stationen, Runen, Transport ...).
func zone_kosten(z: int) -> float:
	return 0.0 if waechter and z >= waechter.AB_ZONE else zone_price(z)


func zone_hp(z: int) -> float:
	return zone_hp_roh(z) * tool_norm(z)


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
		pts.append(p)
	_truck_cache[z] = pts
	return pts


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
	var thr := 0.42 - 0.16 * clampf((d - ZR[2]) / (ZR[MAX_ZONE] - ZR[2]), 0.0, 1.0)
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
	if z == MAX_ZONE and p.distance_to(mega_pos()) < 17.0:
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
		var vm := MultiMesh.new()
		vm.transform_format = MultiMesh.TRANSFORM_3D
		vm.mesh = hm
		vars.append(vm)
	if vars.is_empty():
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _mat(color)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)
		return
	var lists := [[], [], []]
	for i in n:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var dir := (p1 - p0).normalized()
		var seg := p0.distance_to(p1) + 0.6
		var mid := (p0 + p1) * 0.5
		mid.y = -0.25
		lists[i % vars.size()].append(Transform3D(Basis(Vector3.UP, atan2(-dir.z, dir.x)) * Basis.from_scale(Vector3(seg / 6.0, 1.0 + 0.08 * sin(i * 1.7), 1)), mid))
	for v in vars.size():
		vars[v].instance_count = lists[v].size()
		for k in lists[v].size():
			vars[v].set_instance_transform(k, lists[v][k])
		var vi := MultiMeshInstance3D.new()
		vi.multimesh = vars[v]
		vi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(vi)


func _build_hain() -> void:
	hain_fence = Node3D.new()
	add_child(hain_fence)
	var h := HAIN_HALF + 1.0
	for side in [[Vector3(0, 0, -h), Vector3(h * 2 - 0.4, 1.4, 0.4)], [Vector3(0, 0, h), Vector3(h * 2 - 0.4, 1.4, 0.4)],  # Update 109: Ecken nicht doppelt
			[Vector3(-h, 0, 0), Vector3(0.4, 1.4, h * 2)], [Vector3(h, 0, 0), Vector3(0.4, 1.4, h * 2)]]:
		_box(side[1], HAIN_POS + side[0] + Vector3(0, 0.7, 0), Color(0.55, 0.35, 0.2), hain_fence)
	_label("EWIGER HAIN\nwächst immer wieder nach   [E]", HAIN_POS + Vector3(h + 1, 4, 0), hain_fence, 80)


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
## Das Mesh bleibt dasselbe Objekt (nur neu befüllt), damit alle, die es schon halten, den Mix auch zeigen.
const MIX_OBEN := Color(1.0, 0.97, 0.9)
const MIX_UNTEN := Color(0.58, 0.58, 0.64)


func mix_mesh(me: Mesh) -> void:
	var am := me as ArrayMesh
	if am == null or am.has_meta("mix") or am.get_blend_shape_count() > 0:
		return
	am.set_meta("mix", true)
	var ab := am.get_aabb()
	var lo: float = ab.position.y
	var h: float = maxf(ab.size.y, 0.05)
	var flaechen := []
	for si in am.get_surface_count():
		flaechen.append([am.surface_get_primitive_type(si), am.surface_get_arrays(si), am.surface_get_material(si), am.surface_get_name(si)])
	am.clear_surfaces()
	for f in flaechen:
		var arr: Array = f[1]
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var alt = arr[Mesh.ARRAY_COLOR]
		var cs := PackedColorArray()
		cs.resize(vs.size())
		for i in vs.size():
			var c := MIX_UNTEN.lerp(MIX_OBEN, smoothstep(0.0, 1.0, (vs[i].y - lo) / h))
			cs[i] = c * alt[i] if alt != null and alt.size() == vs.size() else c
		arr[Mesh.ARRAY_COLOR] = cs
		am.add_surface_from_arrays(f[0], arr)
		var si := am.get_surface_count() - 1
		am.surface_set_name(si, f[3])
		var sm = f[2]
		if sm is StandardMaterial3D and not sm.emission_enabled and sm.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
			sm.vertex_color_use_as_albedo = true
		am.surface_set_material(si, sm)


## Holt ein einzelnes Mesh (nach Objektname) aus einer Blender-GLB-Datei
func glb_pos(path: String, node_name: String) -> Vector3:
	glb_mesh(path, node_name)
	return _glb_cache[path].get(node_name + "@pos", Vector3.ZERO)


func glb_mesh(path: String, node_name: String) -> Mesh:
	if not _glb_cache.has(path):
		var root: Node = (load(path) as PackedScene).instantiate()
		var d := {}
		for c in root.get_children():
			if c is MeshInstance3D:
				d[String(c.name)] = c.mesh
				d[String(c.name) + "@pos"] = c.position
				for si in c.mesh.get_surface_count():
					var sm := c.mesh.surface_get_material(si) as StandardMaterial3D
					if sm and sm.resource_name.begins_with("Water"):  # Update 52: echtes Wasser statt Farbe
						c.mesh.surface_set_material(si, water_mat(0.0, sm.resource_name == "WaterDeep"))
					elif sm and sm.resource_name != "White":
						sm.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP  # Update 130: weiche gemalte Schattenseite statt harter Comic-Stufe
						sm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED if sm.metallic < 0.5 else BaseMaterial3D.SPECULAR_SCHLICK_GGX
						if not sm.emission_enabled:
							pixelize_mat(sm, 0.5)
							_detail_tex(sm, path.contains("werkzeug") or path.contains("waffen") or path.contains("aexte") or path.contains("beute"))
				if not path.contains("baeume"):  # Bäume haben ihre eigene Schattierung
					mix_mesh(c.mesh)
		root.free()
		_glb_cache[path] = d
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


func _build_trees() -> void:
	var t_start := Time.get_ticks_msec()
	trunk_mesh = glb_mesh("res://models/baeume.glb", "Trunk")  # Blender: art/baeume.py
	ball_mesh = glb_mesh("res://models/baeume.glb", "Ball")
	cone_mesh = glb_mesh("res://models/baeume.glb", "Cone")
	bark_mat = _mat(Color(0.55, 0.36, 0.22))
	vc_mat = _tree_mat("res://textures/rinde.png", 0.5)  # art/texturen.py
	leaf_mat = _tree_mat("res://textures/laub.png", 0.35)
	if mobile:  # Handy von oben: Kronen/Staemme direkt vor der Kamera durchsichtig
		for m in [vc_mat, leaf_mat]:
			m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
			m.distance_fade_min_distance = 6.0
			m.distance_fade_max_distance = 11.0
	leaf_shader = ShaderMaterial.new()
	leaf_shader.shader = load("res://shaders/laub.gdshader")
	leaf_shader.set_shader_parameter("tex", load("res://textures/laub.png"))
	leaf_shader.set_shader_parameter("scale", 0.35)
	leaf_shader.set_shader_parameter("mob_fade", mobile)
	leaf_cone = leaf_shader.duplicate()
	leaf_cone.set_shader_parameter("bluete", false)
	bark_shader = ShaderMaterial.new()  # v21: Rinde je Holzart, Jahresringe, Kerben (shaders/rinde.gdshader)
	bark_shader.shader = load("res://shaders/rinde.gdshader")
	bark_shader.set_shader_parameter("mob_fade", mobile)
	for k in [["t_furche", "rinde"], ["t_schuppe", "rinde_gold"], ["t_knorrig", "rinde_boss"], ["t_kristall", "kristall"]]:
		bark_shader.set_shader_parameter(k[0], load("res://textures/%s.png" % k[1]))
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
	_insel_trees(rng)
	print("Bäume: ", t_pos.size(), "  ms: ", Time.get_ticks_msec() - t_start)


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
	t_slot.append(chunk_trees[key].size())
	chunk_trees[key].append(i)
	t_hp.append(tree_max_hp(i))


func _base_r(z: int) -> float:
	return 0.34 + 0.055 * maxi(z, 1)


func tree_r(i: int) -> float:
	return _base_r(_vis_z(i)) * SIZE_R[t_size[i]]


func _vis_z(i: int) -> int:  # Update 43: Insel-Baeume: Pilze klein, Steinholz mittel, Tannen unter dem Berggipfel
	return [7, 12, 9][t_zone[i] - MAX_ZONE - 1] if t_zone[i] > MAX_ZONE else t_zone[i]


func tree_h(i: int) -> float:
	var z := maxi(_vis_z(i), 1)
	var h := (6.5 + 0.9 * z) * (0.8 + 0.25 * t_size[i])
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
	return zone_hp(tree_zone(i)) * SIZE_HP[t_size[i]]


func tree_value(i: int) -> float:
	return zone_value(tree_zone(i)) * (0.6 if t_zone[i] == 0 else (INSEL_MULT if t_zone[i] > MAX_ZONE else 1.0)) * mastery_mult(t_zone[i])


func tree_pos(i: int) -> Vector3:
	return Vector3(t_pos[i].x, 0, t_pos[i].y)


func tree_name(i: int) -> String:
	if t_zone[i] == 0:
		return "Hain-Bambus"
	return ("Junger " if t_size[i] == 0 else ("Dicker " if t_size[i] == 2 else "")) + ZONES[t_zone[i]].wood


## Fuer den Spieler: was steht da vor mir?
func tree_info(i: int) -> Dictionary:
	if i < 0 or i >= t_pos.size():
		return {}
	var locked := _tz_locked(i)
	return {"name": tree_name(i), "pos": tree_pos(i), "r": tree_r(i), "h": tree_h(i), "hp": t_hp[i],
		"max": tree_max_hp(i), "alive": t_state[i] == 0, "locked": locked,
		"msg": ("Erst den Ewigen Hain freischalten." if t_zone[i] == 0 else ("Erst den Mega-Baum fällen." if t_zone[i] > MAX_ZONE else "Diese Zone ist noch gesperrt.")) if locked else "",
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


## Setzt die drei Teile (Stamm, Kugel-Krone, Kegel-Krone) eines Baums im MultiMesh
## v21: Rindenart je Zone (0 Furchen, 1 Bambus, 2 Schuppen, 3 Flecken, 4 knorrig, 5 Kristall, 6 Birke, 7 Glut)
const BARK_KIND := [0, 1, 2, 3, 3, 3, 0, 3, 0, 0, 4, 4, 2, 1, 0, 4, 7, 4, 5, 6, 6, 6, 2, 5, 5, 4, 3, 4, 2]  # Update 127: 13 Bambus, 15 knorrig, 24 Kristall
const WET_ZONES := [3, 7, 10, 11, 13, 15, 20]  # Moos und Naesse auf der Rinde
var bark_shader: ShaderMaterial


func _tree_xf(i: int, mms: Array, j: int) -> void:
	var r := tree_r(i)
	var h := tree_h(i)
	var p := tree_pos(i)
	var rot := Basis(Vector3.UP, t_rot[i])
	var zero := Transform3D(Basis().scaled(Vector3.ONE * 0.001), p)
	var cols := _tree_colors(i)
	var shape: String = ["", "ball", "cone"][_edge_kind(i)] if _edge_kind(i) > 0 else ZONES[maxi(t_zone[i], 1)].crown
	var xt := zero
	var xb := zero
	var xc := zero
	if t_state[i] == 0:
		xt = Transform3D(rot.scaled(Vector3(r, h, r)), p + Vector3(0, h / 2.0, 0))
		var cr := r * 3.2 + 1.2
		match shape:
			"tuft":
				xb = Transform3D(rot.scaled(Vector3(cr * 0.55, cr * 0.75, cr * 0.55)), p + Vector3(0, h, 0))
			"flat":
				xb = Transform3D(rot.scaled(Vector3(cr * 1.3, cr * 0.45, cr * 1.3)), p + Vector3(0, h, 0))
			"cone":
				xc = Transform3D(rot.scaled(Vector3(cr * 0.85, h * 0.75, cr * 0.85)), p + Vector3(0, h * 0.72, 0))
			_:
				xb = Transform3D(rot.scaled(Vector3(cr, cr * 0.85, cr)), p + Vector3(0, h, 0))
	elif t_state[i] == 1:
		var sh := minf(0.9, h * 0.12)
		xt = Transform3D(rot.scaled(Vector3(r, sh, r)), p + Vector3(0, sh / 2.0, 0))
	mms[0].set_instance_transform(j, xt)
	mms[0].set_instance_color(j, cols[0])
	var z := maxi(t_zone[i], 0)
	var dmg := 0.0 if t_state[i] != 0 else clampf(1.0 - t_hp[i] / maxf(1.0, tree_max_hp(i)), 0.0, 1.0)
	mms[0].set_instance_custom_data(j, Color([BARK_KIND[z], 0, 2][_edge_kind(i)] / 8.0, 1.0 if t_state[i] == 1 else 0.0, dmg, 1.0 if z in WET_ZONES else 0.0))
	mms[1].set_instance_transform(j, xb)
	mms[1].set_instance_color(j, cols[1])
	mms[2].set_instance_transform(j, xc)
	mms[2].set_instance_color(j, cols[1])


func _build_chunk(key: Vector2i) -> void:
	var ids: PackedInt32Array = chunk_trees[key]
	var mms := []
	for m in [trunk_mesh, ball_mesh, cone_mesh]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = m == trunk_mesh
		mm.mesh = m
		mm.instance_count = ids.size()
		mms.append(mm)
	for j in ids.size():
		_tree_xf(ids[j], mms, j)
	var mmis := []
	for mm in mms:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = bark_shader if mm == mms[0] else (leaf_cone if mm == mms[2] else leaf_shader)
		mmi.visibility_range_end = vis_r
		mmi.visibility_range_end_margin = 15.0
		add_child(mmi)
		mmis.append(mmi)
	chunk_vis[key] = mms + [mmis]  # [trunk_mm, ball_mm, cone_mm, [Instanzen]]


func _set_tree_visual(i: int) -> void:
	var key := _chunk_of(i)
	if chunk_vis.has(key):
		_tree_xf(i, chunk_vis[key], t_slot[i])


## Baum wackelt kurz, wenn man draufhaut
func wobble_tree(i: int) -> void:
	var key := _chunk_of(i)
	if not chunk_vis.has(key) or t_state[i] != 0:
		return
	var mms: Array = chunk_vis[key]
	var j := t_slot[i]
	var base := [mms[0].get_instance_transform(j), mms[1].get_instance_transform(j), mms[2].get_instance_transform(j)]
	var p := tree_pos(i)
	var tw := create_tween()
	tw.tween_method(func(v: float):
		if t_state[i] != 0:
			return
		var b := Basis(Vector3(1, 0, 0.3).normalized(), sin(v * PI * 3.0) * 0.05 * (1.0 - v))
		for k in 3:
			var x: Transform3D = base[k]
			mms[k].set_instance_transform(j, Transform3D(b * x.basis, p + b * (x.origin - p))), 0.0, 1.0, 0.35)


## Baut die Bloecke in Sichtweite nach und nach (damit der Start schnell geht)
func _stream_chunks(delta: float) -> void:
	chunk_acc -= delta
	if chunk_acc > 0.0:
		return
	chunk_acc = 0.15
	var cam := get_viewport().get_camera_3d()
	var cp: Vector3 = cam.global_position if cam else (local_player.global_position if local_player else SPAWN)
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
	for n in mini(todo.size(), 4):
		_build_chunk(todo[n][1])
	# Update 49: Pflanzen in der Naehe bauen, weit entfernte Bloecke wieder wegwerfen (riesige Karte)
	if plant_defs.is_empty():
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
	for n in mini(ptodo.size(), 3):
		_plant_chunk(ptodo[n][1])
	_drop_far_chunks(cp)


const PLANT_R := 130.0


func _drop_far_chunks(cp: Vector3) -> void:
	var far := []
	for k in chunk_vis:
		if Vector2((k.x + 0.5) * CHUNK - cp.x, (k.y + 0.5) * CHUNK - cp.z).length() > vis_r + CHUNK * 3.0:
			far.append(k)
	for k in far:
		for mmi in chunk_vis[k][3]:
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
	return Vector2(5.0, 55.0)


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
		name = "WAECHTER DER ZONE %d  (wehrt sich!)" % (zone_at(pos) + 1)
	elif type == "nebel":
		bark = Color(0.55, 0.6, 0.95)
		leaf = Color(0.5, 0.8, 1.0)
		name = "NEBELHOLZ"
	elif type == "knoten":  # Update 117: Wurzel-Knoten halten den Schild des Wächters
		bark = Color(0.35, 0.55, 0.3)
		leaf = Color(0.5, 1.0, 0.6)
		name = "WURZEL-KNOTEN"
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
	else:
		# v17: echte Modelle aus art/spezial.py mit eigener Rinden-Textur je Art
		var key: String = {"gold": "Gold", "boss": "Boss", "juwel": "Juwel", "waechter": "Boss", "nebel": "Juwel", "nebelriese": "Boss", "knoten": "Juwel"}.get(type, "Mega")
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
		if type != "boss":
			var gl := OmniLight3D.new()
			gl.light_color = {"gold": Color(1, 0.8, 0.3), "juwel": Color(0.4, 0.85, 1.0), "nebel": Color(0.5, 0.7, 1.0), "nebelriese": Color(0.45, 0.65, 1.0), "knoten": Color(0.45, 1.0, 0.55), "waechter": Color(0.4, 1.0, 0.8)}.get(type, Color(0.7, 0.4, 1.0))
			gl.light_energy = 2.0
			gl.omni_range = h * 0.6
			gl.position = Vector3(0, h * 0.9, 0)
			pivot.add_child(gl)
	var face := Node3D.new()
	face.position = Vector3(0, minf(h * 0.4, 9.0), -r * 0.92)
	pivot.add_child(face)
	if type != "gold" and type != "ent":
		for sd in [-1, 1]:
			_mesh(_sphere(r * 0.3), Vector3(r * 0.32 * sd, 0, 0), Color.WHITE, face)
			_mesh(_sphere(r * 0.14), Vector3(r * 0.32 * sd, -r * 0.03, -r * 0.24), Color.BLACK, face)
			var brow := _mesh(BoxMesh.new(), Vector3(r * 0.32 * sd, r * 0.36, -r * 0.1), bark.darkened(0.5), face)
			brow.scale = Vector3(r * 0.4, r * 0.08, r * 0.08)
			brow.rotation.z = 0.3 * sd
		var mouth := _mesh(_sphere(r * 0.22, 0.5), Vector3(0, -r * 0.45, -r * 0.05), Color(0.35, 0.1, 0.08), face)
		mouth.scale = Vector3(1.4, 0.6, 1)
		mouth.name = "mouth"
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
	lbl.position = Vector3(0, h + r * 3.0 + 6.0, 0)
	lbl.visibility_range_end = 80.0
	lbl.modulate.a = 0.85
	n.add_child(lbl)
	if true:  # Lichtstrahl, damit man ihn von weitem findet (Update 39: auch der Mega-Baum)
		var beam := MeshInstance3D.new()
		beam.mesh = _cyl(0.6, 0.6, 260.0, 10)
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color(1, 0.85, 0.3, 0.35) if type == "gold" else (Color(0.3, 0.85, 1.0, 0.35) if type == "juwel" else (Color(0.75, 0.4, 1.0, 0.4) if type == "mega" else (Color(0.45, 1.0, 0.4, 0.35) if type == "ent" else Color(1, 0.4, 0.3, 0.35))))
		bm.albedo_color.a *= 0.4  # Update 73: nur ein feiner Strahl, nah am Baum unsichtbar
		bm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		bm.distance_fade_min_distance = 25.0
		bm.distance_fade_max_distance = 90.0
		if type == "mega":
			beam.scale = Vector3(4, 2, 4)
			beam.position.y = 260.0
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
	return {"name": s.name, "pos": s.pos, "r": s.r, "h": s.h, "hp": s.hp, "max": s.max, "alive": s.hp > 0.0,
		"locked": locked, "msg": "Erst bis Zone %d vorkämpfen!" % MAX_ZONE if locked else "", "color": s.color}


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
	s.hp = hp
	_special_label(id)
	if id == 0 and hit:
		finale.on_mega_hp(hp)  # Update 61: Leiste nur wenn man dran ist
	if hit and is_instance_valid(s.face):  # Aua-Gesicht
		var tw := create_tween()
		tw.tween_property(s.face, "scale", Vector3(1.25, 0.7, 1), 0.06)
		tw.tween_property(s.face, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC)
		var tw2 := create_tween()
		var b: Basis = s.pivot.basis
		tw2.tween_property(s.pivot, "rotation:z", 0.02, 0.05)
		tw2.tween_property(s.pivot, "rotation:z", 0.0, 0.2)


@rpc("authority", "call_local", "reliable")
func fell_special(id: int, dir: Vector3) -> void:
	if not specials.has(id):
		return
	var s: Dictionary = specials[id]
	specials.erase(id)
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
	play_sfx("fall", s.pos, 6.0, 0.6)
	_shake_near(s.pos, 1.2, 60.0)
	var huge: bool = s.type in ["boss", "mega", "ent", "waechter", "nebelriese"]
	if huge and local_player and local_player.global_position.distance_to(s.pos) < 60.0:
		_slowmo_cam(2.4)
	var tw := create_tween()
	tw.tween_method(func(v: float): s.pivot.basis = Basis(axis, v * PI / 2.0), 0.0, 1.0, 3.2 if huge else 2.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_EXPO if huge else Tween.TRANS_QUAD)
	tw.tween_callback(func(): _shake_near(s.pos, 1.5, 80.0))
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
	if _flat(p.global_position).distance_to(_flat(s.pos)) > s.r + 5.0:
		return
	var now := Time.get_ticks_msec()
	if now - int(last_hit.get(sender, 0)) < tool_cd_fuer(sender) * 700.0:
		return
	last_hit[sender] = now
	s.last = now
	var dmg: float = tool_dmg_fuer(sender) * (1.25 if _srv_buff(sender, "scharf") else 1.0) * _team_combo(-id - 1, sender, now) * (2.0 if _srv_buff(sender, "power") else 1.0) * (1.3 if _srv_buff(sender, "zig") else 1.0) * werkstatt.rest_mult(sender) * ((crit_mult() + aexte.krit_add(sender) + beute.krit_add(sender)) if crit else 1.0) * _combo_hit(sender, now) * waechter.lauf_mult(sender, crit) * waechter.schild_mult(s.type)
	if handwerk:
		dmg *= handwerk.riese_mult(id, str(s.type), sender, now)  # Update 113: Riesenbäume allein langsam, zu zweit 3x
	s.hp = maxf(0.0, s.hp - dmg)
	if s.type == "mega":
		finale.on_mega_hit(sender)  # Update 61
	if s.type == "mega" and s.hp > 0.0 and _mega_phase(s.hp) > _mega_phase(s.hp + dmg):  # Update 43: Mega-Baum in Phasen
		var mph := _mega_phase(s.hp)
		money += MEGA_PHASE_BONUS * zone_value(MAX_ZONE) * mill_mult()
		for k in 3:
			_server_spawn_drop(_around(s.pos, s.r + 3.0), "juwel", 0)
		_server_spawn_drop(_around(s.pos, s.r + 3.0), "gold", 0)
		mega_phase.rpc(mph)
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
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	var z: int = maxi(s.zone, 1)
	var who: String = p.player_name
	fell_special.rpc(id, dir)
	aexte.on_special(s.type, sender)  # Update 60: Sammler-Aexte
	beute.on_special(s.type, sender, s.pos)  # Update 115: sichere Axt-Beute
	_stat(sender, "spezial", 1)  # Update 63
	match s.type:
		"mega":
			money += 5000000.0 * zone_value(MAX_ZONE)
			won = true
			_send_team(0, "GEWONNEN! %s hat den MEGA-BAUM zu Fall gebracht!" % who)
			if not prog.get("inseln", false):  # Update 43: hinter dem Mega-Baum geht es weiter
				prog.inseln = true
				sync_prog.rpc(prog)
				notify.rpc("NEU: Das Floss hinter dem Mega-Baum bringt euch zu den INSELN!  (Kompass: Inseln)")
			finale.on_win(who)  # Update 61: Denkmal + Sterne
			save_game()
			show_ende.rpc(who)
		"gold":
			for k in 8:
				_server_spawn_drop(_around(s.pos, s.r + 2.0), "holz", zone_value(z) * 15.0, z)
			_server_spawn_drop(_around(s.pos, s.r + 2.0), "gold", 0)
			_send_team(0, "%s hat den GOLDBAUM gefällt! Goldholz liegt herum!" % who)
			book_add("goldbaum")
			prog_event("special", 1.0)
		"boss":
			var bonus := zone_value(z) * 80.0 * mill_mult()
			money += bonus
			for k in 25:
				_server_spawn_drop(_around(s.pos, s.r + 3.0), "holz", zone_value(z) * 3.0, z)
			for k in 3:
				_server_spawn_drop(_around(s.pos, s.r + 2.0), BOSSES[s.boss].item, 0)
			_send_team(0, "%s ist gefallen! Letzter Schlag: %s. Team-Bonus +%s Geld und ganz viel Holz!" % [BOSSES[s.boss].name, who, fmt(bonus)])
			book_add("boss_%d" % s.boss)
			prog_event("special", 1.0)
		"ent":
			var eb := zone_value(z) * 50.0 * mill_mult()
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
			waechter.on_knoten(s, who, sender)  # Update 117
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


## Host: Gold- und Bossbaeume erscheinen, Bosse heilen sich, wenn keiner haut
func _specials_tick(delta: float) -> void:
	gold_acc -= delta * (1.0 + 0.3 * tal("gold"))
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
			if s.hp > 0.0 and s.hp < s.max and now - int(s.last) > 30000:
				s.hp = minf(s.max, s.hp + s.max * 0.02)
				set_special_hp.rpc(id, s.hp)


func _spawn_random_special(type: String, near := Vector3.INF) -> int:
	var z := randi_range(maxi(ENT_ZONE if type == "ent" else 1, unlocked_zone - 2), unlocked_zone)
	var pos := _polar(z, randf() * TAU, randf_range(0.25, 0.75))
	if near != Vector3.INF:
		pos = near
		z = zone_at(pos)
	var r := _special_size(type).x
	if zonen:
		pos = zonen.weg_vom_ort(pos, r + (7.0 if type == "boss" else 3.0))  # Update 127: nicht in Schlucht, Tümpel, Pilze ...
	var boss := 0
	if type == "boss":
		var roll := randf()
		boss = 4 if roll < 0.08 else (3 if is_night() and roll < 0.45 else randi() % 3)
	var n := players_node.get_child_count()
	var mx := zone_hp(z) * SIZE_HP[2] * (5.0 if type == "gold" else (14.0 if type == "juwel" else (60.0 if type == "ent" else 150.0))) * (1.0 + (0.5 if type == "boss" else 0.3) * (n - 1)) * 0.15  # Update 115/117: ein Schlag ist jetzt ~1/24 Baum (vorher ~1/3), sonst dauern Bosse ewig
	var cleared := PackedInt32Array()  # Baeume am Platz verschwinden
	var c := Vector2i(floori(pos.x / CHUNK), floori(pos.z / CHUNK))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for i in chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if t_pos[i].distance_to(Vector2(pos.x, pos.z)) < r + tree_r(i) + (7.0 if type == "boss" else 3.0):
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
		notify.rpc("Ein uralter WAECHTER-BAUM bewacht den Weg in Zone %d! Erst wenn er fällt, geht es weiter (Kompass: Wächter)." % (z + 1))
	elif type == "juwel":
		notify.rpc("Ein JUWELENBAUM ist in Zone %d aufgetaucht! Er rennt weg, also schnell hinterher (blauer Lichtstrahl)!" % z)
	else:
		notify.rpc("BOSS-ALARM! %s ist in Zone %d erwacht! Alle hin, sonst heilt er sich!" % [BOSSES[boss].name, z])
	return id


# ---------------------------------------------------------------- Sound (selbst erzeugt, keine Dateien)

func _build_sfx() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var rate := 22050
	sfx["chop"] = _wav(_synth_hit(rate, 180.0, 0.14, 0.0), rate)
	sfx["crit"] = _wav(_synth_hit(rate, 230.0, 0.35, 1.0), rate)
	sfx["fall"] = _wav(_synth_fall(rate), rate)
	sfx["coin"] = _wav(_synth_tones(rate, [1320.0, 1760.0], 0.09, 0.25), rate)
	sfx["buy"] = _wav(_synth_tones(rate, [660.0, 880.0, 1100.0, 1320.0], 0.07, 0.2), rate)
	sfx["pop"] = _wav(_synth_tones(rate, [700.0, 1000.0], 0.03, 0.05), rate)
	sfx["ping"] = _wav(_synth_tones(rate, [988.0, 1480.0], 0.08, 0.25), rate)
	sfx["alarm"] = _wav(_synth_alarm(rate), rate)
	sfx["bird"] = _wav(_synth_bird(rate), rate)
	var cr := PackedFloat32Array()  # v18: Holz knarzt, bevor der Baum faellt
	cr.resize(int(rate * 0.7))
	var ph := 0.0
	for i in cr.size():
		var t := float(i) / rate
		ph += TAU * (70.0 + 50.0 * sin(t * 9.0)) / rate
		var saw := fmod(ph, TAU) / TAU * 2.0 - 1.0
		var tick := 1.0 if fmod(t, 0.045) < 0.004 else 0.25  # ruckelndes Knarzen
		cr[i] = saw * tick * minf(1.0, t * 8.0) * exp(-t * 2.2) * 0.45
	sfx["creak"] = _wav(cr, rate)
	_build_sfx_v33(rate)
	if sbau:
		sbau.klaenge(rate)
	if welt3:
		welt3.klaenge(rate)
	if welt6:
		welt6.klaenge(rate)
	if holz2:
		holz2.klaenge(rate)
	var ki := PackedFloat32Array()  # Update 40: Affen-Kichern "hihihi"
	ki.resize(int(rate * 0.75))
	for i in ki.size():
		var t := float(i) / rate
		var syl := fmod(t, 0.125) / 0.125
		var f := 1500.0 - t * 700.0 + sin(t * 70.0) * 60.0
		ki[i] = sin(TAU * f * t) * sin(syl * PI) * (1.0 - t / 0.75) * 0.35
	sfx["kicher"] = _wav(ki, rate)
	var bg := PackedFloat32Array()  # Update 41: Bongo-Trommel
	bg.resize(int(rate * 0.22))
	var bph := 0.0
	for i in bg.size():
		var t := float(i) / rate
		bph += TAU * (150.0 + 120.0 * exp(-t * 30.0)) / rate
		bg[i] = (sin(bph) + randf_range(-0.15, 0.15) * exp(-t * 60.0)) * exp(-t * 16.0) * 0.6
	sfx["bongo"] = _wav(bg, rate)
	_build_sfx_percussion(rate)
	_build_sfx_band(rate)
	preload("res://klang.gd").build(self, rate)  # Update 58: warme Gluecks-Klaenge
	var pl := PackedFloat32Array()  # Gitarren-Zupfer fuer das Faultier
	pl.resize(int(rate * 0.9))
	for i in pl.size():
		var t := float(i) / rate
		pl[i] = (sin(TAU * 220.0 * t) + 0.5 * sin(TAU * 440.0 * t) + 0.25 * sin(TAU * 660.0 * t)) * exp(-t * 5.0) * 0.3
	sfx["pluck"] = _wav(pl, rate)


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


func _synth_hit(rate: int, f: float, len: float, ding: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * len))
	for i in s.size():
		var t := float(i) / rate
		var v := randf_range(-1.0, 1.0) * exp(-t * 45.0) * 0.55 + sin(TAU * f * t) * exp(-t * 22.0) * 0.75
		v += ding * sin(TAU * 1250.0 * t) * exp(-t * 9.0) * 0.35
		s[i] = v
	return s


func _synth_fall(rate: int) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * 1.3))
	for i in s.size():
		var t := float(i) / rate
		var v := randf_range(-1.0, 1.0) * exp(-t * 12.0) * 0.5 * (0.6 + 0.4 * sin(t * 90.0))  # Knacken
		if t > 0.95:
			var u := t - 0.95
			v += sin(TAU * 55.0 * u) * exp(-u * 7.0) * 0.9 + randf_range(-1.0, 1.0) * exp(-u * 18.0) * 0.4  # Rumms
		s[i] = v
	return s


func _synth_tones(rate: int, freqs: Array, step: float, tail: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	var total := step * freqs.size() + tail
	s.resize(int(rate * total))
	for i in s.size():
		var t := float(i) / rate
		var k := mini(int(t / step), freqs.size() - 1)
		var u := t - k * step
		s[i] = sin(TAU * freqs[k] * t) * exp(-u * 10.0) * 0.45
	return s


func _synth_alarm(rate: int) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * 1.4))
	for i in s.size():
		var t := float(i) / rate
		var f := 440.0 if int(t / 0.35) % 2 == 0 else 587.0
		var v := sin(TAU * f * t) + 0.4 * sin(TAU * f * 2.0 * t) + 0.2 * sin(TAU * f * 3.0 * t)
		s[i] = v * 0.3 * minf(1.0, (1.4 - t) * 4.0)
	return s


func _synth_bird(rate: int) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * 0.45))
	var ph := 0.0
	for i in s.size():
		var t := float(i) / rate
		var f := 2800.0 + 900.0 * sin(t * 60.0) + 400.0 * sin(t * 7.0)
		ph += TAU * f / rate
		var env := sin(clampf(fmod(t, 0.15) / 0.15, 0.0, 1.0) * PI)
		s[i] = sin(ph) * env * 0.18
	return s


## musik = true: Band-Ton, genau gestimmt (keine Zufalls-Verstimmung), auf dem Band-Bus mit Begrenzer
func play_sfx(name: String, pos = null, vol := 0.0, pitch := 1.0, musik := false) -> void:
	if name == "buy" and menues:
		menues.konfetti()  # Update 65
	if not sfx.has(name) or float(cfg.sfx) <= 0.0:
		return
	vol += linear_to_db(float(cfg.sfx) / 100.0)
	var pl: Node
	if pos == null:
		var p2 := AudioStreamPlayer.new()
		p2.stream = sfx[name]
		p2.volume_db = vol - 4.0
		p2.pitch_scale = pitch * randf_range(0.94, 1.06)
		pl = p2
		add_child(p2)
		p2.play()
		p2.finished.connect(p2.queue_free)
	else:
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = sfx[name]
		p3.volume_db = vol
		p3.unit_size = 10.0
		p3.max_distance = 120.0
		p3.pitch_scale = pitch if musik else pitch * randf_range(0.94, 1.06)
		if musik:
			p3.bus = juke.band_bus()
			p3.max_db = 0.0
		add_child(p3)
		p3.global_position = pos
		p3.play()
		p3.finished.connect(p3.queue_free)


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


## Zahl fliegt hoch und verblasst
func float_text(pos: Vector3, text: String, c: Color, size := 64) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var l := Label3D.new()
	l.text = text
	l.modulate = c
	l.font_size = size
	l.outline_size = 12
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	add_child(l)
	l.global_position = pos
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position", pos + Vector3(randf_range(-0.4, 0.4), 1.6, 0), 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func _shake_near(pos: Vector3, amount: float, radius: float) -> void:
	if cfg.shake and local_player and is_instance_valid(local_player) and local_player.global_position.distance_to(pos) < radius:
		local_player.shake(amount * (1.0 - local_player.global_position.distance_to(pos) / radius))


## Lokale Rueckmeldung beim Hacken (sofort, ohne auf den Host zu warten)
func hit_fx(pos: Vector3, crit: bool, dmg: float, c: Color, perfect_n := 0) -> void:
	chips(pos, c, 16 if crit else 9)
	play_sfx("crit" if crit else "chop", pos, 2.0 if crit else 0.0, randf_range(0.92, 1.08))
	if zonen:
		zonen.hieb(pos)  # Update 127: Kristall-Hain klingt
	if randf() < 0.3:
		_resin_drip(pos)
	if perfect_n > 0:  # v33: perfekter Schlag im Takt, die Toene steigen mit der Serie
		play_sfx("perfekt", pos, -2.0, COIN_SCALE[(perfect_n - 1) % COIN_SCALE.size()])
		float_text(pos + Vector3(0, 0.9, 0), "PERFEKT!" if perfect_n < 2 else "PERFEKT x%d!" % perfect_n, Color(0.45, 1, 0.45), 66 + mini(perfect_n, 8) * 4)
	if crit:
		float_text(pos + Vector3(0, 0.4, 0), "KRITISCH! " + fmt(dmg), Color(1, 0.85, 0.1), 80)
		if local_player:
			local_player.shake(0.25)
	elif gh and gh.probeschlag(pos, dmg):  # Update 81
		pass
	else:
		float_text(pos + Vector3(0, 0.3, 0), fmt(dmg), Color(1, 1, 1), 54)


@rpc("authority", "call_local", "reliable")
func sold_fx(amount: float) -> void:
	tut_flags["sold"] = true
	if amount < 0.5:  # Update 105: alles eingelagert, nichts verdient
		return
	play_sfx("coin", null, 2.0)
	if local_player:
		local_player.cheer()  # v31: Mini-Jubel
	if local_player:
		float_text(local_player.global_position + Vector3(0, 2.6, 0), "+" + fmt(amount), Color(1, 0.85, 0.2), 110)
	_coins_fly(clampi(3 + int(log(maxf(amount, 1.0)) / log(10.0)), 3, 14))


const COIN_SCALE := [1.0, 1.122, 1.26, 1.335, 1.498, 1.682, 1.888, 2.0]  # Dur-Tonleiter fuer die Muenzen


## v29: Muenzen fliegen vom Spieler ins Geldfeld, jede klingt einen Ton hoeher; das Geldfeld hopst.
func _coins_fly(n: int) -> void:
	if DisplayServer.get_name() == "headless" or hud_coin == null or local_player == null or not is_instance_valid(hud_coin):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var from := cam.unproject_position(local_player.global_position + Vector3(0, 1.8, 0)) / get_window().content_scale_factor
	var to := hud_coin.global_position + hud_coin.size * 0.5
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
			play_sfx("coin", null, -6.0, COIN_SCALE[k % COIN_SCALE.size()] * 0.9)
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

@rpc("any_peer", "call_local", "unreliable")
func req_ping(pos: Vector3, text: String) -> void:
	var who := _pname(_sender())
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
	dot.mesh = _sphere(0.35)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 0.85, 0.1)
	m.no_depth_test = true
	dot.material_override = m
	l.add_child(dot)
	dot.position.y = -0.8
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
	_box(Vector3(3, 2.2, 6), p + Vector3(0, 1.7, 0.5), Color(0.95, 0.45, 0.15), parent)
	_box(Vector3(3, 2.4, 2.2), p + Vector3(0, 1.8, -3.6), Color(1, 0.85, 0.25), parent)
	_box(Vector3(2.6, 0.9, 0.1), p + Vector3(0, 2.3, -4.75), Color(0.6, 0.85, 1.0), parent, false)
	for x in [-1.5, 1.5]:
		for z in [-3.4, 2.2]:
			var w := _mesh(_cyl(0.6, 0.6, 0.4), p + Vector3(x, 0.6, z), Color(0.15, 0.15, 0.18), parent)
			w.rotation.z = PI / 2
	for i in 3:
		var l := MeshInstance3D.new()
		l.mesh = log_mesh
		l.material_override = log_mat
		l.rotation.x = PI / 2
		l.position = p + Vector3(-0.6 + i * 0.6, 3.1, 0.5)
		l.scale = Vector3(1, 3, 1)
		parent.add_child(l)


## Ein Gebaeude im Camp: eigener Knoten, damit man es im Bau-Modus verschieben kann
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
	sawdust_pile = _mesh(_cyl(0.0, 1.5, 0.9, 7), o + Vector3(1.6, 0.45, -2.2), Color(0.93, 0.8, 0.55), st)  # v30 Saegemehl-Berg waechst mit
	sawdust_pile.scale = Vector3.ONE * 0.6
	_build_price_board(st)
	_label("SÄGEWERK\nHolz abgeben, [E] Upgrades", o + Vector3(0, 8.6, 0), st)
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
	ember.scale = Vector3(1.4, 0.5, 1.0)
	_glow(ember, Color(1, 0.4, 0.05), 4.0)
	_box(Vector3(1.0, 1.0, 0.8), o + Vector3(2.45, 0.5, 2.85), Color(0.25, 0.25, 0.3), st)  # Amboss (Update 106: frei hinter der Esse)
	_dress(st, "Schmiede", [ember], "res://models/stationen2.glb")  # Update 89: art/stationen2.py
	_label("SCHMIEDE\n[E] Werkzeug & Waffen", o + Vector3(0, 7, 0), st, 80)
	# Rucksack-Laden (Zelt)
	st = _station("rucksack", camp)
	_mesh(_cyl(0.0, 4.0, 4.5, 6), o + Vector3(0, 2.25, 0), Color(0.95, 0.75, 0.3), st)
	_mesh(_cyl(0.0, 4.05, 1.2, 6), o + Vector3(0, 3.9, 0), Color(0.9, 0.35, 0.25), st)
	_mesh(_sphere(0.9), o + Vector3(2.5, 0.8, -2), Color(0.5, 0.35, 0.2), st)
	_dress(st, "Rucksack", [], "res://models/stationen2.glb")  # Update 90: Ausrüster-Zelt (art/stationen2.py)
	_label("RUCKSACK-LADEN\n[E] größere Rucksäcke", o + Vector3(0, 6.5, 0), st, 80)
	# Werkstatt (Holz-Magnet)
	st = _station("garage", camp)
	_box(Vector3(8, 4, 8), o + Vector3(0, 2, 3), Color(0.45, 0.55, 0.7), st)
	_box(Vector3(5, 3, 0.1), o + Vector3(0, 1.5, -1.02), Color(0.3, 0.35, 0.45), st, false)
	var mag := _mesh(_cyl(0.45, 0.45, 0.4, 14), o + Vector3(0, 5.6, -0.6), Color(0.9, 0.2, 0.2), st)  # haengt am Kran
	mag.rotation.x = PI / 2
	_dress(st, "Werkstatt", [mag], "res://models/stationen2.glb")  # Update 90: Halle mit Rolltor
	_label("WERKSTATT\n[E] Holz-Magnet", o + Vector3(0, 7, 3), st, 80)
	# Auktion
	st = _station("auktion", camp)
	_box(Vector3(4, 1.2, 2), o + Vector3(0, 0.6, 0), Color(0.7, 0.45, 0.25), st)
	_box(Vector3(0.2, 3, 0.2), o + Vector3(-1.8, 1.5, 0), Color(0.5, 0.3, 0.15), st, false)
	_box(Vector3(0.2, 3, 0.2), o + Vector3(1.8, 1.5, 0), Color(0.5, 0.3, 0.15), st, false)
	_box(Vector3(4.4, 0.2, 2.4), o + Vector3(0, 3, 0), Color(0.95, 0.3, 0.3), st, false)
	_dress(st, "Auktion")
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
	_dress(st, "Marktstand", [], "res://models/dorf.glb")
	st.get_child(st.get_child_count() - 1).scale = Vector3(1.8, 1.8, 1.8)  # Update 84: groesser, man soll ihn finden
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
	for i in 10:
		var a := TAU * i / 10.0
		var stone := _box(Vector3(0.9, 0.9, 0.7), Vector3(cos(a) * 2.0, 2.2 + sin(a) * 2.0, 0), Color(0.55, 0.58, 0.6), st, false)
		stone.rotation.z = a
	var disc := _mesh(_cyl(1.6, 1.6, 0.08, 24), Vector3(0, 2.2, 0), Color(0.3, 0.9, 1.0), st)
	disc.rotation.x = PI / 2
	_glow(disc, Color(0.2, 0.8, 1.0), 2.5)
	_box(Vector3(5, 0.3, 2), Vector3(0, 0.15, 0), Color(0.5, 0.52, 0.55), st)
	_dress(st, "Portal", [disc])
	_label("TELEPORTER\n[E] Reisen", o + Vector3(0, 5.6, 0), st, 80)
	# Trophaeen-Regal
	st = _station("trophaeen", camp)
	_box(Vector3(6, 0.8, 2.2), Vector3(0, 0.4, 0), Color(0.45, 0.3, 0.2), st)
	_box(Vector3(6, 0.25, 2.4), Vector3(0, 0.9, 0), Color(1, 0.8, 0.25), st, false)
	_dress(st, "Trophaeen")
	trophy_root = Node3D.new()
	st.add_child(trophy_root)
	var trl := _label("TROPHÄEN", o + Vector3(0, 4.2, 0), st, 80)
	trl.name = "lbl"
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
	var elb := _label("ERFINDER-WERKSTATT\n[E] Upgrades", Vector3(0, 7.4, 0), est, 80)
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
	for pn in ["FritzKoerper", "FritzKopf", "FritzArm"]:
		var mm := MeshInstance3D.new()
		mm.mesh = glb_mesh("res://models/faultier.glb", pn)
		mm.position = glb_pos("res://models/faultier.glb", pn)
		mm.name = {"FritzKoerper": "body", "FritzKopf": "head", "FritzArm": "arm"}[pn]
		fz.add_child(mm)
	_label("Faultier Fritz", Vector3(0, 2.7, 0), sloth, 32)


func _animate_sloth(delta: float) -> void:
	if sloth == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	sloth.get_node("Fz/head").rotation.z = sin(t * 1.6) * 0.18
	sloth.get_node("Fz/arm").rotation.x = 0.1 + sin(t * 9.0) * 0.1  # Update 114: nur nach vorn schwingen, sonst steckten die Krallen in der Gitarre
	if juke and juke.playing:
		sloth.get_node("Fz/arm").rotation.x = 0.14 + sin(t * 14.0) * 0.14
		sloth.get_node("Fz/head").rotation.z = sin(t * 4.0) * 0.25  # wippt im Takt
		return
	# v33: statt zufaelliger Toene spielt Fritz von sich aus ganze Lieder mit echten Akkorden
	if in_game and local_player and local_player.global_position.distance_to(sloth.global_position) < 30.0 and juke.radio_file == "" and not band_pause():  # Update 41: nicht gegen das Radio anspielen
		pluck_acc -= delta
		if pluck_acc <= 0.0:
			pluck_acc = 6.0  # kurze Pause zwischen zwei Liedern
			var sd: Dictionary = juke.SONGS[randi() % juke.SONGS.size()]
			juke.play(sd.t, juke.text_notes(sd.n, sd.bpm), true)


## Foto-Modus: [P] versteckt alles und speichert ein Bild
func take_photo() -> void:
	ui_root.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://fotos"))
	var path := "user://fotos/foto_%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	get_viewport().get_texture().get_image().save_png(path)
	ui_root.visible = true
	play_sfx("ping", null, 0.0, 1.6)
	notify_local("Foto gespeichert: " + ProjectSettings.globalize_path(path))


func top_name() -> String:
	var best := ""
	var bv := 0.0
	for n in stats:
		if float(stats[n].get("holz", 0)) > bv:
			bv = float(stats[n].get("holz", 0))
			best = n
	return best


func _build_temple(i: int, p: Vector3) -> void:
	var t := Node3D.new()
	add_child(t)
	for s in 4:
		var w := 10.0 - s * 2.2
		_box(Vector3(w, 1.4, w), p + Vector3(0, 0.7 + s * 1.4, 0), Color(0.62, 0.62, 0.52).darkened(s * 0.06), t)
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2, 0.8, 0.8)
	var chest := _mesh(bm, p + Vector3(0, 6.0, 0), Color(1, 0.8, 0.2), t)
	_glow(chest, Color(1, 0.7, 0.1), 1.5)
	temple_chests.append(chest)
	temple_ready.append(true)
	_hide_meshes(t, [chest])
	var tm := MeshInstance3D.new()
	tm.mesh = glb_mesh("res://models/extra.glb", "Tempel")  # art/extra.py
	tm.position = p
	t.add_child(tm)
	_label("TEMPEL\n[E] Schatz", p + Vector3(0, 8.5, 0), t, 70)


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
	var flame := MeshInstance3D.new()
	flame.mesh = _cyl(0.0, 0.5, 1.2, 8)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1, 0.5, 0.1)
	fm.emission_enabled = true
	fm.emission = Color(1, 0.45, 0.05)
	fm.emission_energy_multiplier = 3.0
	flame.material_override = fm
	flame.position.y = 0.8
	f.add_child(flame)
	flame.scale = Vector3(0.8, 0.7, 0.8)
	fire_flames.append(flame)
	if DisplayServer.get_name() != "headless":  # v30: echte Flammen, Funken und Rauch
		f.add_child(_fire_emitter(Color(1, 0.55, 0.1), 28, 0.75, 0.28, 2.6, 25.0))
		f.add_child(_fire_emitter(Color(1, 0.85, 0.3), 14, 1.6, 0.05, 4.5, 35.0))
		var smoke := _fire_emitter(Color(0.78, 0.76, 0.74), 8, 3.0, 0.4, 1.2, 12.0)
		smoke.position.y = 1.6
		var sm: StandardMaterial3D = smoke.material_override
		sm.emission_enabled = false
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_color.a = 0.22
		smoke.scale_amount_curve.set_point_value(0, 0.5)
		smoke.scale_amount_curve.set_point_value(1, 1.6)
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
			var d := Decal.new()
			d.texture_albedo = tex
			d.size = Vector3(0.32, 0.6, 0.6)
			d.visible = false
			d.cull_mask = 1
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
		var d: Decal = foot_pool[foot_i % foot_pool.size()]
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


## Bueschel, Farne, Blumen, Pilze und Steine (alles MultiMesh, in Bloecken)
func _build_plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 555
	# Update 39: echte Modelle aus art/pflanzen.py; "Tint"-Teile werden pro Exemplar eingefaerbt
	var pf := "res://models/pflanzen.glb"
	# Update 49: Pflanzen werden pro Block erst gebaut, wenn man in die Naehe kommt (riesige Karte)
	# Dichte = so viele pro Quadratmeter wie frueher auf der kleinen Karte
	plant_defs = [
		[glb_mesh(pf, "Busch"), 0.0212, [Color(0.3, 0.62, 0.25), Color(0.4, 0.7, 0.28), Color(0.25, 0.5, 0.22)], Vector2(0.8, 1.7), 0.0, 85.0, 1.0],
		[glb_mesh(pf, "Farn"), 0.0212, [Color(0.4, 0.75, 0.25), Color(0.55, 0.82, 0.3)], Vector2(0.9, 1.6), 0.0, 85.0, 1.0],
		[glb_mesh(pf, "Blume"), 0.0135, [Color(1, 0.45, 0.65), Color(1, 0.9, 0.35), Color(0.72, 0.55, 1), Color(1, 1, 1), Color(1, 0.55, 0.3)], Vector2(0.9, 1.5), 0.0, 85.0, 4.0],
		[glb_mesh(pf, "Pilz"), 0.0048, [Color(0.95, 0.22, 0.2), Color(0.92, 0.6, 0.3), Color(0.75, 0.45, 0.85)], Vector2(0.8, 1.8), 0.0, 85.0, 1.0],
		[glb_mesh(pf, "Stein"), 0.0029, [Color.WHITE], Vector2(0.6, 2.0), -0.1, 85.0, 1.0],
		[glb_mesh(pf, "Gras"), 0.0674, [Color(0.45, 0.75, 0.3), Color(0.55, 0.82, 0.32), Color(0.38, 0.66, 0.26)], Vector2(0.8, 1.6), 0.0, 55.0, 2.0],
		# Grafik: dichter Buschsaum am Camp-Rand (d[7] = nur bis zu diesem Zonen-Abstand, nicht in Baeume)
		[glb_mesh(pf, "Busch"), 0.03, [Color(0.3, 0.6, 0.24), Color(0.36, 0.66, 0.26), Color(0.26, 0.5, 0.2)], Vector2(1.3, 2.4), 0.0, 85.0, 1.0, ZR[0] + EDGE_BAND],
	]
	for m in [glb_mesh(pf, "Busch"), glb_mesh(pf, "Farn"), glb_mesh(pf, "Blume"), glb_mesh(pf, "Pilz"), glb_mesh(pf, "Gras")]:
		for si in m.get_surface_count():
			var sm := m.surface_get_material(si) as StandardMaterial3D
			if sm and sm.resource_name.begins_with("Tint"):
				sm.vertex_color_use_as_albedo = true
	plants_root = Node3D.new()
	add_child(plants_root)


## Update 49: Pflanzen eines Blocks (immer gleich, weil der Zufall vom Block abhaengt). Auf Wiesen mehr Blumen und Gras.
func _plant_chunk(key: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + 555
	var mmis := []
	var r_in: float = ZR[0] + 1.0
	var r_out: float = ZR[MAX_ZONE] - 2.0
	for d in plant_defs:
		var want: float = CHUNK * CHUNK * float(d[1])
		var xs := []
		var cs := []
		var tries := int(want * float(d[6])) + 1
		for k in tries:
			var pos := Vector3((key.x + rng.randf()) * CHUNK, 0, (key.y + rng.randf()) * CHUNK)
			var sc := rng.randf_range(d[3].x, d[3].y)
			var rot := rng.randf() * TAU
			var hy := rng.randf_range(0.8, 1.2)
			var c: Color = d[2][rng.randi() % d[2].size()].darkened(rng.randf() * 0.15)
			var keep := rng.randf()
			var dc := _dist_c(pos)
			if (dc < r_in and (d[5] > 60.0 or not lplan.gruen(pos))) or dc > r_out or (d.size() > 7 and (dc > float(d[7]) or _tree_near(pos, sc * 0.9))):
				continue
			# Wiese: mehr Blumen und Gras (Faktor d[6]), im Wald normal viele
			if keep * float(d[6]) > (float(d[6]) if _meadow(pos) else 1.0):
				continue
			if pos.distance_to(FAB_POS) < FAB_HALF + 1.5 or (absf(pos.z - CENTER.z) < 2.4 and absf(pos.x) < 82.0) or pos.distance_to(GEHEIM_POS) < 5.5 or _near_lichtung(pos, 6.0) or _on_trail(pos, 1.6) or pos.distance_to(feste.FEST) < 15.0 or lplan.flaeche(pos, "", 1.0) != "" or (draussen and draussen.frei_halten(pos)) or (funktionen and funktionen.frei_halten(pos)):
				continue
			xs.append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(sc, sc * hy, sc)), pos + Vector3(0, float(d[4]) * sc, 0)))
			cs.append(c)
		if xs.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = d[0]
		mm.instance_count = xs.size()
		for i in xs.size():
			mm.set_instance_transform(i, xs[i])
			mm.set_instance_color(i, cs[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = d[5]
		mmi.visibility_range_end_margin = 10.0
		plants_root.add_child(mmi)
		mmis.append(mmi)
	plant_vis[key] = mmis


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
func icon_tex(name: String) -> Texture2D:
	var path := "res://icons/%s.png" % name
	return load(path) if ResourceLoader.exists(path) else null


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
	menu_dummy.name_label.text = menu_dummy.player_name
	var v: Vector3 = menu_cam.global_position - menu_dummy.global_position
	menu_dummy.model.rotation.y = atan2(-v.x, -v.z)
	menu_dummy.arm_r.rotation = Vector3(0, 0, 2.5 + sin(t * 7.0) * 0.45)
	menu_dummy.model.position.y = absf(sin(t * 2.0)) * 0.05
	menu_cam.h_offset = sin(t * 0.25) * 0.15
	menu_cam.v_offset = sin(t * 0.33) * 0.06


func _recent_hosts() -> Array:
	var cf := ConfigFile.new()
	if not FileAccess.file_exists("user://zuletzt.cfg") or cf.load("user://zuletzt.cfg") != OK:
		return []
	var a = cf.get_value("join", "codes", [])
	return a.slice(0, 3) if typeof(a) == TYPE_ARRAY else []


func _remember_host(code: String) -> void:
	code = code.strip_edges().to_upper()
	if code == "" or code == "127.0.0.1":
		return
	var a := _recent_hosts()
	a.erase(code)
	a.push_front(code)
	var cf := ConfigFile.new()
	cf.set_value("join", "codes", a.slice(0, 3))
	cf.save("user://zuletzt.cfg")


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
	# v16: Meldungen als kleine Holz-Kaertchen links, Ziel-Info direkt unter dem Fadenkreuz
	toast_box = VBoxContainer.new()
	# Update 87 (Testlauf: Meldungen stapeln sich): eine Meldung nach der anderen, oben mittig unter dem Kompass
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast_box.offset_left = -280
	toast_box.offset_right = 280
	toast_box.offset_top = 46
	toast_box.offset_bottom = 120
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	toast_box.add_theme_constant_override("separation", 6)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(toast_box)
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

	win_label = _lbl(ui_root, 46, Color(1, 0.85, 0.2))
	win_label.text = "IHR HABT DEN MEGA-BAUM GEFAELLT!"
	win_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	win_label.offset_top = 90
	win_label.offset_left = -480
	win_label.offset_right = 480
	win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_label.visible = false
	_build_hotbar()
	_build_ability_bar()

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
	goal_tip = _lbl(gv, 14, Color(0.9, 0.97, 0.85))
	goal_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_tip.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	goal_tip.add_theme_constant_override("outline_size", 5)
	_build_compass()

	crosshair = _lbl(ui_root, 30)
	crosshair.text = "+"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	if mobile:
		_build_mobile_ui.call_deferred()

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
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)
	var orow := HBoxContainer.new()
	orow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	orow.offset_right = -18
	orow.offset_top = 14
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
	foot.text = "Schliessen:  Esc  oder  E"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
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
	gg.set_color(0, Color(0.03, 0.1, 0.05, 0.92))
	gg.set_color(1, Color(0.03, 0.1, 0.05, 0.0))
	gg.add_point(0.45, Color(0.03, 0.1, 0.05, 0.75))
	gt.gradient = gg
	gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_bg.add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	margin.offset_right = 560
	for side in ["margin_left", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 36)
	menu_bg.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	margin.add_child(outer)
	var title := _lbl(outer, 64, Color(1, 0.8, 0.22))
	title.text = "DSCHUNGELSÄGE"
	title.add_theme_font_override("font", font_bold)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color(0.25, 0.12, 0.02))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	title.add_theme_constant_override("shadow_offset_y", 5)
	var sub := _lbl(outer, 18, Color(0.85, 1, 0.8))
	sub.text = "Fällt den ganzen Dschungel. Bis zum Mega-Baum.      Version %d" % VERSION
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(tabs)
	var box := VBoxContainer.new()
	box.name = "  Spielen  "
	box.add_theme_constant_override("separation", 8)
	tabs.add_child(box)
	_lbl(box, 16, Color(1, 0.85, 0.3)).text = "DEIN HOLZFÄLLER"
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 8)
	box.add_child(who)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Dein Name"
	var saved_name: String = cfg.get("name", "")  # Name bleibt ueber Neustarts erhalten (einstellungen.cfg)
	name_edit.text = Engine.get_meta("last_name", saved_name if saved_name != "" else "Holzfaeller%d" % (randi() % 100))
	name_edit.max_length = 20
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(name_edit)
	skin_pick = OptionButton.new()
	for sk in SKINS:
		skin_pick.add_item(sk.name)
	skin_pick.selected = Engine.get_meta("last_skin", int(cfg.get("skin", 0)))
	skin_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(skin_pick)
	_lbl(box, 16, Color(1, 0.85, 0.3)).text = "SELBST HOSTEN (DEIN PC IST DER SERVER)"
	slot_pick = OptionButton.new()
	for i in 3:
		slot_pick.add_item(_slot_text(i))
	slot_pick.selected = int(Engine.get_meta("slot", 0))
	_pick_slot(slot_pick.selected)
	slot_pick.item_selected.connect(_pick_slot)
	box.add_child(slot_pick)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	box.add_child(hrow)
	load_btn = Button.new()
	load_btn.text = "Weiterspielen"
	load_btn.pressed.connect(func(): _host(true))
	load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(load_btn)
	var host_btn := Button.new()
	host_btn.text = "Neue Welt"
	host_btn.pressed.connect(func(): _host(false))
	host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(host_btn)
	_lbl(box, 16, Color(1, 0.85, 0.3)).text = "BEI FREUNDEN MITSPIELEN"
	var jrow := HBoxContainer.new()
	jrow.add_theme_constant_override("separation", 8)
	box.add_child(jrow)
	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "Code vom Host (z. B. KQ3-7XBA) oder IP"
	ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip_edit.text_submitted.connect(func(_t): _join())
	jrow.add_child(ip_edit)
	var join_btn := Button.new()
	join_btn.text = "Beitreten"
	join_btn.pressed.connect(_join)
	jrow.add_child(join_btn)
	var recent: Array = _recent_hosts()
	if not recent.is_empty():
		var rrow := HBoxContainer.new()
		box.add_child(rrow)
		_lbl(rrow, 14, Color(0.8, 0.85, 0.75)).text = "Zuletzt: "
		for code in recent:
			var rb := Button.new()
			rb.text = code
			rb.theme_type_variation = "SmallButton"
			rb.pressed.connect(func():
				ip_edit.text = code
				_join())
			rrow.add_child(rb)
	_lbl(box, 16, Color(1, 0.85, 0.3)).text = "SPIELE IN DEINEM WLAN"
	lan_box = VBoxContainer.new()
	box.add_child(lan_box)
	_lbl(lan_box, 15, Color(0.8, 0.85, 0.75)).text = "Suche..."
	lan_in = PacketPeerUDP.new()
	if lan_in.bind(LAN_PORT, "0.0.0.0") != OK:
		lan_in = null  # Port belegt (z. B. zweites Spiel auf demselben PC): dann ohne Liste
	menu_status = _lbl(box, 16, Color(1, 0.6, 0.4))
	menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_status.custom_minimum_size = Vector2(460, 0)
	menu_status.text = Engine.get_meta("menu_msg", "")
	var help := VBoxContainer.new()
	help.name = "  Steuerung  "
	tabs.add_child(help)
	var ht := _lbl(help, 17)
	ht.text = "WASD  laufen\nShift  rennen\nLeertaste  springen\nLinksklick  hacken (auf den leuchtenden Ring = kritisch!)\nRechtsklick  Waffe gegen Affen\nN  Affen-Sachen wechseln (Topf, Spritze, Köder)\nE  Gebäude benutzen, Upgrades kaufen\nTab  Inventar und Rangliste\nB  Bau-Modus (Mausrad, R drehen, G Gebäude verschieben)\nV  Ego-Sicht\nP  Foto-Modus\nMausrad-Klick  Pingen\nF5  speichern     F2  Beitritts-Code kopieren\nEsc  Menü und Einstellungen"
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	outer.add_child(brow)
	var set_btn := Button.new()
	set_btn.text = "Einstellungen"
	set_btn.theme_type_variation = "GhostButton"
	set_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_btn.pressed.connect(func(): open_overlay("einstellungen"))
	brow.add_child(set_btn)
	var quit_btn := Button.new()
	quit_btn.text = "Beenden"
	quit_btn.theme_type_variation = "GhostButton"
	quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_btn.pressed.connect(func(): get_tree().quit())
	brow.add_child(quit_btn)
	load_btn.disabled = not FileAccess.file_exists(save_path)
	_build_menu_scene()
	skin_pick.item_selected.connect(func(i: int):
		cfg.skin = i
		_save_settings()
		if is_instance_valid(menu_dummy):
			menu_dummy._apply_skin(i))
	name_edit.text_changed.connect(func(t: String):
		cfg.name = t.strip_edges()
		_save_settings()
		if is_instance_valid(menu_dummy):
			menu_dummy.player_name = t)
	if not Engine.has_meta("update_checked") and OS.get_cmdline_user_args().is_empty():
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


func _slot_text(i: int) -> String:
	var path := _slot_path(i)
	if not FileAccess.file_exists(path):
		return "Welt %d  (leer)" % (i + 1)
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY:
		return "Welt %d" % (i + 1)
	return "Welt %d  (Zone %d, %s Geld)" % [i + 1, int(d.get("zone", 1)), fmt(float(d.get("money", 0)))]


func _pick_slot(i: int) -> void:
	save_path = _slot_path(i)
	Engine.set_meta("slot", i)
	if load_btn:
		load_btn.disabled = not FileAccess.file_exists(save_path)


func _set_game_ui(on: bool) -> void:
	for c in stats_panel.get_meta("game_ui"):
		c.visible = on


func notify_local(text: String) -> void:
	if not messages.is_empty() and messages.back()[0] == text and Time.get_ticks_msec() - int(messages.back()[1]) < 4000:
		return  # Update 65: ruhigere Anzeige, gleiche Meldung nicht doppelt
	if komfort:
		komfort.vorlesen(text)  # Update 70
	messages.append([text, Time.get_ticks_msec()])
	if messages.size() > 5:
		messages.pop_front()
	toast_queue.append(text)
	if toast_queue.size() > 4:
		toast_queue.pop_front()


var toast_queue: Array = []


func _toast_show(text: String) -> void:
	if toast_box == null:
		return
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.05, 0.85)
	sb.border_color = Color(1, 0.78, 0.25)
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_END
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := _lbl(card, 18, Color(1, 0.95, 0.85))
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = minf(520.0, 40.0 + text.length() * 9.0)
	card.set_meta("t", Time.get_ticks_msec())
	toast_box.add_child(card)


func _toasts_tick() -> void:
	if toast_box == null:
		return
	toast_box.visible = in_game
	var now := Time.get_ticks_msec()
	var lebt := 0
	for c in toast_box.get_children():
		if c.is_queued_for_deletion():
			continue
		var age := now - int(c.get_meta("t"))
		var dauer := 2600 if not toast_queue.is_empty() else 4200  # wartet schon die naechste, geht diese schneller
		if age > dauer + 400:
			c.queue_free()
		else:
			lebt += 1
			if age > dauer:
				c.modulate.a = 1.0 - (age - dauer) / 400.0
	if lebt == 0 and not toast_queue.is_empty() and Time.get_ticks_msec() >= banner_bis:
		_toast_show(toast_queue.pop_front())


func _show_menu(msg: String) -> void:
	print("Menü: ", msg)
	if in_game and multiplayer.multiplayer_peer and multiplayer.is_server():
		save_game()
	in_game = false
	multiplayer.multiplayer_peer = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Engine.set_meta("menu_msg", msg)
	Engine.set_meta("last_name", name_edit.text)
	Engine.set_meta("last_skin", skin_pick.selected)
	get_tree().reload_current_scene.call_deferred()  # frisch aufbauen, damit kein alter Zustand bleibt


## Inventar- oder Gebaeudefenster oeffnen ("" schliesst)
func open_overlay(kind: String) -> void:
	var was := overlay_kind
	overlay_kind = kind
	overlay.visible = kind != ""
	overlay_layer.visible = kind != ""
	if guistil:  # Update 107: Holz-Stil fürs alte Fenster-Blatt
		guistil.fenster(kind)
	if karte:  # Update 88: grosse Weltkarte statt Seitenblatt
		var gross: bool = kind == "weltkarte" and not mobile
		karte.zeigen(gross)
		if gross:
			overlay.visible = false
			overlay_layer.visible = false
	if kind == "juwel" or kind == "rucksack3d" or kind == "tippbuch":  # Update 101/104/108: nur die Axt / der Rucksack vor den Augen, kein Blatt
		overlay.visible = false
		overlay_layer.visible = false
	if upgf:  # Update 105: Upgrade-Orte bekommen das Fenster neben dem Ding statt des Blatts
		if kind == "":
			upgf.mehr = false
		if upgf.hat(kind):
			overlay.visible = false
			overlay_layer.visible = false
			upgf.oeffnen(kind, upgf.anker_fuer(kind))
	if kind != "" and was == "" and kind != "juwel" and kind != "rucksack3d" and kind != "tippbuch" and not (upgf and upgf.hat(kind)):  # Fenster schwingt wie ein Schild herein
		play_sfx("pop", null, -6.0, 0.8)
		overlay.pivot_offset = Vector2(overlay.size.x, overlay.size.y * 0.5)  # Update 86: schiebt sich von rechts herein
		overlay.scale = Vector2.ONE * 0.94 * menu_s()
		overlay.rotation = 0.0
		overlay.modulate.a = 0.0
		var tw := create_tween().set_parallel()
		tw.tween_property(overlay, "scale", Vector2.ONE * menu_s(), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(overlay, "modulate:a", 1.0, 0.15)
	overlay_layer.move_to_front()
	if kind != "" and was == "" and station_pos.has(kind) and local_player and not (schrank and schrank.aktiv):
		# Update 87 (Testlauf): die Kamera dreht sich zur Station, sie steht dann links neben dem Fenster-Blatt
		var sp: Vector3 = station_pos[kind]
		if _flat(sp).distance_to(_flat(local_player.global_position)) < 25.0:
			var ziel := _yaw_to(local_player.global_position, sp) - 0.42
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
	if n is Button and not (n is CheckBox or n is CheckButton or n is OptionButton or n is MenuButton or n is ColorPickerButton):
		n.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		if seele:
			seele.juice(n)


func _btn(parent: Node, text: String, enabled: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(130, 0)
	b.pressed.connect(cb)
	b.pressed.connect(func(): play_sfx("pop", null, -8.0, 1.3))
	parent.add_child(b)
	return b


func _swatch(parent: Node, c: Color) -> void:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(18)
	sb.border_color = Color(1, 1, 1, 0.7)
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(36, 36)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(p)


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
	var scroll_y := overlay_scroll.scroll_vertical if overlay_scroll else 0
	_fill_overlay_inner()
	if overlay_scroll and scroll_y > 0:
		(func(): overlay_scroll.scroll_vertical = scroll_y).call_deferred()  # beim Auffrischen nicht nach oben springen
	if overlay_kind == "" or overlay_kind == "juwel" or overlay_kind == "rucksack3d" or overlay_kind == "tippbuch" or (upgf and upgf.hat(overlay_kind)):
		return
	var parts := overlay_title.text.split("      ", false)  # "TITEL      Team-Geld: X" -> Banner + Muenz-Anzeige
	overlay_title.text = parts[0].strip_edges()
	overlay_money.visible = overlay_kind not in ["einstellungen", "inventar"]
	overlay_money_lbl.text = fmt(money)
	var ic: String = OVERLAY_ICONS.get(overlay_kind, "st_" + overlay_kind)
	overlay_icon.texture = icon_tex(ic)
	overlay_icon.visible = overlay_icon.texture != null
	overlay_help.text = OVERLAY_HELP.get(overlay_kind, "")
	overlay_help.visible = overlay_help.text != ""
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
	var ms := overlay_body.get_combined_minimum_size()
	overlay_scroll.custom_minimum_size = Vector2(ms.x + 12.0, minf(ms.y, get_viewport().get_visible_rect().size.y / menu_s() - 200.0))
	overlay.pivot_offset = Vector2(overlay.size.x, overlay.size.y * 0.5)


## Einstellung "Fenster-Größe": nur die Menü-Fenster, unabhängig von der Schrift im HUD
func menu_s() -> float:
	return clampf(float(cfg.get("menu", 1.0)), 0.7, 1.5)


## Update 39: das Ende. Nach dem Mega-Baum gibt es eine richtige Abschluss-Seite und dann die neue Runde.
@rpc("authority", "call_local", "reliable")
func show_ende(who: String) -> void:
	ende_who = who
	play_fanfare()
	finale.start_flight()  # Update 61: Endflug mit Abspann, danach die Ende-Seite


func _fill_ende() -> void:
	overlay_title.text = "DAS ENDE"
	var t := _lbl(overlay_body, 30, Color(1, 0.85, 0.3))
	t.text = "Der Mega-Baum ist gefallen!"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := _lbl(overlay_body, 18)
	b.text = "Letzter Schlag: %s\nSaison %d  ·  %s Geld in dieser Saison verdient\n%d Bosse besiegt  ·  %d Einträge im Sammelbuch" % [ende_who if ende_who != "" else "ihr alle", season + 1, fmt(season_earned), trophies.size(), prog.get("book", {}).size()]
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var c := _lbl(overlay_body, 17, Color(0.8, 0.95, 0.7))
	c.text = "Jetzt beginnt eine neue Runde: Am Ur-Altar startet ihr neu\nund bekommt %d Ur-Klingen (+10 %% Geld je Klinge, für immer)." % blades_now()
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fe: Dictionary = finale.last_entry()  # Update 61: Sterne dieser Saison
	if not fe.is_empty():
		var sl := _lbl(overlay_body, 34, Color(1, 0.85, 0.3))
		sl.text = finale.star_text(int(fe.get("st", 1)))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sk := _lbl(overlay_body, 15, Color(0.85, 0.85, 0.85))
		sk.text = "Sterne: gefällt · alle haben mitgehauen · unter 5 Stunden.  Euer Name steht jetzt auf dem Denkmal im Camp."
		sk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var r := _row(overlay_body)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn(r, "Neue Runde starten", true, func():
		req_prestige.rpc_id(1)
		open_overlay(""))
	_btn(r, "Noch ein bisschen bleiben", true, func(): open_overlay(""))


func _fill_overlay_inner() -> void:
	for c in overlay_body.get_children():
		overlay_body.remove_child(c)  # sofort raus, sonst zaehlt die alte Groesse beim Anpassen mit
		c.queue_free()
	if overlay_kind == "" or overlay_kind == "juwel" or overlay_kind == "rucksack3d" or overlay_kind == "tippbuch":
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
	if overlay_kind == "einstellungen":
		_fill_settings()
		return
	if overlay_kind == "fabrik":
		_fill_fab()
		return
	if overlay_kind == "altar":
		_fill_altar()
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
	if overlay_kind == "halle":
		halle.fill()
		return
	if overlay_kind == "karten":
		gh.fill()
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
		var tr := _row(overlay_body)
		_btn(tr, "» Legende «" if tb_tab == 0 else "Legende", true, func():
			tb_tab = 0
			open_overlay("tagebuch"))
		_btn(tr, "» Erfolge «" if tb_tab == 1 else "Erfolge", true, func():
			tb_tab = 1
			open_overlay("tagebuch"))
		if tb_tab == 1:
			_fill_erfolge()
		else:
			_fill_tagebuch()
		return
	if overlay_kind == "weltkarte":
		_fill_weltkarte()
		return
	if overlay_kind == "team":
		_fill_team()
		return
	var b: Dictionary = BUILDINGS.get(overlay_kind, {"name": "Weg"})
	overlay_title.text = b.name.to_upper() + "      Team-Geld: " + fmt(money)
	match overlay_kind:
		"truhe":
			overlay_title.text = "TEAM-TRUHE      %s Holz" % fmt(wood_store)
			var n: int = carry.get(_my_id(), 0)
			var r := _row(overlay_body)
			var l := _lbl(r, 17)
			l.text = "Rucksack einlagern: %d Holz
Holz in der Truhe braucht ihr zum Bauen ([B]) und an der Werkbank." % n
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_btn(r, "Einlagern", n > 0, func(): req_store.rpc_id(1))
			_lbl(overlay_body, 15, Color(0.8, 0.85, 0.75)).text = "1 Stamm = 1 Holz, egal aus welcher Zone. Verkaufen bringt Geld, Einlagern bringt Bau-Holz."
		"werkbank":
			overlay_title.text = "WERKBANK      Truhe: %s Holz   Geld: %s" % [fmt(wood_store), fmt(money)]
			_lbl(overlay_body, 20, Color(1, 0.85, 0.3)).text = "Basis-Stufe: %s  (+%d%% Geld, Bauplatz %d m)" % [BASE_LEVELS[base_level - 1].name, int(base_bonus() * 100.0 + 0.5), int(BASE_LEVELS[base_level - 1].radius)]
			if base_level < BASE_LEVELS.size():
				var nb: Dictionary = BASE_LEVELS[base_level]
				var r := _row(overlay_body)
				var l := _lbl(r, 17)
				l.text = "Ausbauen zur %s
%d Holz + %s Geld: +%d%% Geld, %d m Bauplatz, neue Bauteile" % [nb.name, nb.wood, fmt(nb.money * geld_s()), int(nb.bonus * 100), int(nb.radius)]
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				_btn(r, "Ausbauen", wood_store >= nb.wood and money >= nb.money * geld_s(), func(): req_buy.rpc_id(1, "basis"))
			_lbl(overlay_body, 20, Color(1, 0.85, 0.3)).text = "Basteln  (Holz im Lager: %d)" % wood_store
			for item in CRAFTS:
				var r := _row(_card(overlay_body))
				var ic := TextureRect.new()
				ic.texture = icon_tex("item_" + item)
				ic.custom_minimum_size = Vector2(44, 44)
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				r.add_child(ic)
				var l := _lbl(r, 17, Color(0.3, 0.18, 0.08))
				l.text = "%s\n%s" % [ITEMS[item].name, ITEMS[item].use]
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				_btn(r, "Basteln\n%d Holz" % CRAFTS[item], wood_store >= CRAFTS[item], func(): req_craft.rpc_id(1, item))
		"portal":
			overlay_title.text = "TELEPORTER"
			var r := _row(overlay_body)
			_btn(r, "Camp", true, func(): teleport_to(st_ort("portal", Vector3(0, 0, -3))))
			if hain_open:
				_btn(r, "Ewiger Hain", true, func(): teleport_to(HAIN_POS + Vector3(HAIN_HALF + 3.0, 0, 0)))
			if fab_open:
				_btn(r, "Fabrik", true, func(): teleport_to(FAB_POS + Vector3(-15, 0, 0)))
			if inseln_open():
				_btn(r, "Inseln", true, func(): teleport_to(DOCK_END + Vector3(0, 0, -2)))
			if unlocked_zone >= int(ETAGEN[0].zone):
				_btn(r, "Mine", true, func(): teleport_to(mine_door() + mine_dir() * 2.0))
			var grid := GridContainer.new()
			grid.columns = 5
			overlay_body.add_child(grid)
			for z in range(2, unlocked_zone + 1):
				var sp: Vector3 = _truck_spots(z)[0]
				_btn(grid, "Zone %d\n%s" % [z, ZONES[z].name], true, func(): teleport_to(sp + Vector3(4.5, 0, 0)))
			if unlocked_zone < 2:
				_lbl(overlay_body, 16, Color(0.8, 0.85, 0.75)).text = "Ab Zone 2 steht in jeder Zone ein Holzlaster. Von dort kannst du hin und her reisen."
		"schmiede":
			if tool_ziel(tool_level) >= sbau.STUFE and not sbau.fertig():  # Update 88
				var kc := _card(overlay_body, "card_max")
				kc.custom_minimum_size = Vector2(560, 0)
				var kl := _lbl(kc, 18, INK)
				kl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				kl.text = "Die nächste Stufe ist die KETTENSÄGE.\nDie kauft man nicht: Bau sie an der Säge-Werkbank im Viertel Handwerk & Wohnen aus Motor, Schwert, Kette und Harz-Sprit zusammen und wirf sie an!"
			elif not _cap_note("Werkzeug: " + tool_name(), tool_ziel(tool_level) - 1):  # der ganze Sprung muss in die Zone passen
				_shop_row("Werkzeug: " + tool_name(), "Nächster Schritt: %s.  Schaden %s -> %s" % [tool_kauf_name(), fmt(tool_dmg()), fmt(tool_dmg_naechst())], tool_price(), "tool")
				menues.schmiede_vorschau()  # Update 65: drehende Vorschau vorher/nachher
			var sr := _row(_card(overlay_body))
			var sl := _lbl(sr, 17, Color(0.3, 0.18, 0.08))
			sl.text = "Schleifstein\n+25 %% Schaden für 5 Minuten%s" % ("  (noch scharf!)" if has_buff("scharf") else "")
			sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_btn(sr, "Schärfen\n%s" % fmt(sharpen_cost()), money >= sharpen_cost(), func(): req_sharpen.rpc_id(1))
			var ar := _row(_card(overlay_body))  # Update 60
			var al := _lbl(ar, 17, Color(0.3, 0.18, 0.08))
			al.text = "Axt-Sammlung: %d von %d Äxten\nSelbst schmieden im Takt, in die Hand nehmen, gravieren" % [aexte.owned().size(), aexte.SAMMEL.size()]
			al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_btn(ar, "Öffnen", true, func(): open_overlay("aexte"))
			_fill_runen()
			for i in WEAPONS.size():
				var w: Dictionary = WEAPONS[i]
				if weapon_level > i:
					_lbl(overlay_body, 17, Color(0.7, 1, 0.7)).text = "%s: gekauft (Rechtsklick auf Affen)" % w.name
				elif weapon_level == i and unlocked_zone < int(w.zone):
					_lbl(overlay_body, 17, Color(0.8, 0.8, 0.8)).text = "%s: ab Zone %d" % [w.name, int(w.zone)]
				elif weapon_level == i:
					_shop_row(w.name, "Gegen Affen, Reichweite %d m, Rechtsklick." % int(w.range), w.price * geld_s(), "weapon")
			_fill_abilities()
		"rucksack":
			if not _cap_note("Rucksack", bag_level):
				_shop_row("Rucksack Stufe %d / %d" % [bag_level + 1, up_cap()], "Platz %d -> %d Holz" % [bag_cap(), bag_cap() + 2], bag_price(), "bag")
		"muehle":
			if not _cap_note("Muehle", mill_level):
				_shop_row("Mühle Stufe %d / %d" % [mill_level + 1, up_cap()], "Holzpreis x%.2f -> x%.2f" % [mill_mult(), mill_mult_at(mill_level + 1)], mill_price(), "mill")
			if unlocked_zone >= 2:
				_fill_market(overlay_body)
		"hafen":
			if ship.is_empty():
				_lbl(overlay_body, 17).text = "Gerade ist kein Luftschiff da. Es kommt alle 10 Minuten und kauft eine Holzart zum dreifachen Preis."
			else:
				_lbl(overlay_body, 18, Color(1, 0.85, 0.3)).text = "Auftrag: %d x %s (Zone %d)
Geliefert: %d   Restzeit: %d s
Bring Holz dieser Art einfach hierher, es wird automatisch geliefert.
Auftrag geschafft = Extra-Bonus + goldene Frucht!" % [int(ship.want), ZONES[int(ship.zone)].wood, int(ship.zone), int(ship.got), int(ship.left)]
		"garage":
			if magnet_level < 10 and magnet_level >= up_cap():
				_cap_note("Holz-Magnet", magnet_level)
			elif magnet_level >= 10:
				_lbl(overlay_body, 17).text = "Holz-Magnet ist voll ausgebaut!"
			else:
				_shop_row("Holz-Magnet Stufe %d" % (magnet_level + 1), "Holz fliegt zu dir: Reichweite %d m -> %d m" % [int(magnet_r()), int(magnet_r() + 1.6)], magnet_price(), "magnet")
			if papagei_lvl() >= PARROT_MAX:
				_lbl(overlay_body, 17).text = "Papagei Paco ist voll ausgebildet!"
			else:
				_shop_row("Papagei Paco Stufe %d" % (papagei_lvl() + 1), "Fliegt los und holt Holz bis 25 m weit: alle %.1f s -> %.1f s" % [parrot_interval(papagei_lvl()), parrot_interval(papagei_lvl() + 1)] if papagei_lvl() > 0 else "Ein Papagei für jeden im Team! Holt alle %.1f s Holz bis 25 m weit" % parrot_interval(1), papagei_price(), "papagei")
			_fill_transport()
			_lbl(overlay_body, 15, Color(0.8, 0.85, 0.75)).text = "Holzlaster stehen in jeder freigeschalteten Zone von selbst bereit."
		"huette":
			hmarkt.fill_kopf(overlay_body)
			_fill_helfer_team()
		"weg":
			if unlocked_zone < MAX_ZONE:
				var nz := unlocked_zone + 1
				_shop_row("Zone %d: %s" % [nz, ZONES[nz].name], "Neue Holzart %s, %s Geld pro Stamm (jetzt %s). Dickere Bäume!" % [ZONES[nz].wood, fmt(zone_value(nz)), fmt(zone_value(unlocked_zone))], zone_kosten(nz), "zone")
		"hain":
			if unlocked_zone < 4:
				_lbl(overlay_body, 17).text = "Den Ewigen Hain kann man ab Zone 4 freischalten."
			else:
				_shop_row("Ewigen Hain freischalten", "Bambus, der nach 40 Sekunden nachwächst. Holz ist 60%% so viel wert wie in deiner besten Zone.", HAIN_PRICE * geld_s(), "hain")


func _shop_icon(kind: String) -> String:
	if kind == "tool":
		return "tool%d" % tool_m(tool_tier() + (1 if tool_schritt(tool_level) == "Neue Axt" else 0))
	if kind == "weapon":
		return str(WEAPONS[mini(weapon_level, WEAPONS.size() - 1)].model).to_lower()
	if kind.begins_with("helfer"):
		return kind
	if kind.begins_with("ab_"):
		return kind
	return {"kapi": "st_kapi", "gleiter": "st_gleiter", "haken": "st_haken", "papagei": "papagei", "bag": "st_rucksack", "mill": "st_muehle", "magnet": "st_werkstatt", "zone": "tool0", "hain": "st_huette", "fabrik": "fab_m0"}.get(kind, "")


func _shop_row(what: String, desc: String, price: float, kind: String) -> void:
	var can := money >= price
	var card := _card(overlay_body, "card" if can else "card_off")
	var r := _row(card)
	if icon_tex(_shop_icon(kind)):
		r.add_child(guistil.medaillon(_shop_icon(kind), Color(1.0, 0.8, 0.35), 78))  # Update 107: Achteck-Medaillon
	# Update 39 (Adrian: Menues ueberarbeiten): Name gross, Wirkung klein, neuer Wert gruen (Vorher -> Nachher)
	var tx := RichTextLabel.new()
	tx.bbcode_enabled = true
	tx.fit_content = true
	tx.scroll_active = false
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.custom_minimum_size = Vector2(330, 0)
	tx.add_theme_color_override("default_color", INK)
	tx.add_theme_font_size_override("normal_font_size", 15)
	tx.add_theme_font_size_override("bold_font_size", 20)
	var d := desc.replace("[", "(").replace("]", ")")
	var arrow := d.find("->")
	if arrow >= 0:
		var tail := d.substr(arrow + 2)
		var cut := tail.find(".")
		var newv := tail if cut < 0 else tail.substr(0, cut)
		d = d.substr(0, arrow) + "[color=#2f7a1f][b] -> " + newv.strip_edges() + "[/b][/color]" + ("" if cut < 0 else tail.substr(cut))
	tx.text = "[b]%s[/b]\n%s" % [what.replace("[", "(").replace("]", ")"), d]
	if not can:
		tx.text += "\n[color=#9a3b1e]Es fehlen noch %s[/color]" % fmt(price - money)
	r.add_child(tx)
	var kauf := func():
		ausbau.bestellen(kind)
		req_buy.rpc_id(1, kind)
	var teuer := can and price >= money * 0.5 and price > 1000.0  # Update 65: Teures gedrueckt halten
	var b := _btn(r, ("Halten\n%s" if teuer else "Kaufen\n%s") % fmt(price), can, (func(): pass) if teuer else kauf)
	if teuer and menues:
		menues.hold(b, kauf)
	b.custom_minimum_size = Vector2(150, 58)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _process(delta: float) -> void:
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
	_update_daylight()
	_parrot_visuals(delta)
	_fish_tick(delta)
	_geheim_tick(delta)
	_camp2_tick(delta)
	_rollen_tick(delta)
	_posten_tick(delta)
	_squirrels_tick(delta)
	_erf_tick(delta)
	if mobile:
		_mob_tick()
	if compass and in_game:
		compass.queue_redraw()
	_tut_tick(delta)
	_heat_tick(delta)
	_lan_tick(delta)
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
	_band_anim(delta)
	_radio_out_tick()
	_jz_tick(delta)
	_insel_tick(delta)
	_mine_tick(delta)
	var mp := multiplayer.multiplayer_peer
	if not in_game or mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if multiplayer.is_server():
		_server_tick(delta)
	_local_auto(delta)
	_update_hud()
	overlay_acc += delta
	_build_tick()
	# Update 39 (Adrian: Klicks kamen nicht oder zu spaet an): nicht mitten im Klick neu bauen und seltener
	# Adrian 18:15 (wieder): Klicks gingen verloren. Jetzt wird nie umgebaut, solange die Maus auf einem Knopf ist oder sich gerade bewegt
	if overlay_jetzt and overlay_kind != "" and overlay_kind != "einstellungen" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Time.get_ticks_msec() - last_click_ms > 120:
		overlay_jetzt = false
		overlay_acc = 0.0
		_fill_overlay()
	elif overlay_kind != "" and overlay_kind != "einstellungen" and overlay_acc > 1.0 and _overlay_ruhig():
		overlay_acc = 0.0
		_fill_overlay()


func _my_id() -> int:
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return 0
	return multiplayer.get_unique_id()


func _update_hud() -> void:
	var me := _my_id()
	_update_hotbar()
	shown_money = lerpf(shown_money, money, minf(1.0, get_process_delta_time() * 9.0))  # Zaehler rollt hoch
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
			bonus.append({"speed": "Kokos-Tempo", "power": "Melonen-Kraft", "monkey": "Bananen-Schutz", "sell": "Grillfisch-Bonus", "pilz": "Pilz-Kraft", "zig": "Zigaretten-Kraft", "joint": "Joint-Glueck", "zigarre": "Zigarren-Boss", "ausgeruht": "Ausgeruht", "nickerchen": "Nickerchen", "pfau": "Pfauen-Glueck", "geschichte": "Opas Geschichte", "pilzring": "Pilzring-Feenkraft", "torte": "Geburtstagstorte", "brot": "Berthas Brot", "tee": "Nachtmarkt-Tee", "laune": "Lagerfeuer-Laune", "duett": "Mit der Band gespielt", "karte": "Glücks-Schwung"}.get(b, b))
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
	info_label.text = info
	win_label.visible = won
	aim_label.text = (aim_text.replace("[E]", "[Benutzen]") if mobile else aim_text) if not build_mode else ""
	aim_label.visible = in_game and aim_label.text != "" and overlay_kind == ""
	_toasts_tick()
	var fgr := 19 if build_mode else 26
	if prompt_label.get_theme_font_size("font_size") != fgr:  # Update 129: nur bei Änderung (löst sonst jedes Bild eine Neuberechnung aus)
		prompt_label.add_theme_font_size_override("font_size", fgr)
	_build_bar_tick()
	ziel_takt -= get_process_delta_time()
	if build_mode:
		prompt_label.text = build_hint()
	elif ziel_takt <= 0.0:  # Update 129: das Ziel 12x pro Sekunde suchen statt jedes Bild (war fast die Hälfte der Skript-Zeit)
		ziel_takt = ZIEL_TAKT
		var neu: String = _interact_prompt() if overlay_kind == "" else ""
		if umzug and overlay_kind == "":
			neu = umzug.prompt(neu)
		if neu != prompt_label.text:
			prompt_label.text = neu


func _update_goal() -> void:
	if unlocked_zone < MAX_ZONE:
		var nz := unlocked_zone + 1
		var price := zone_kosten(nz)
		if price <= 0.0:  # Update 117: Wächter-Zonen
			goal_label.text = ("ZIEL: Den WÄCHTER vor Zone %d fällen (Kompass: Wächter)" % nz) if waechter.blockiert(nz) else ("ZIEL: Zone %d ab Holzfäller-Level %d" % [nz, lvl_fuer_zone(nz)] if lvl_fehlt(nz) > 0 else "ZIEL: Die Hecke zu Zone %d ist frei, hin und [E]!" % nz)
			goal_bar.value = 100.0 if not waechter.blockiert(nz) else 0.0
		else:
			goal_label.text = "ZIEL: Zone %d freischlagen (%s)   %s / %s" % [nz, ZONES[nz].name, fmt(money), fmt(price)]
			goal_bar.value = clampf(money / price, 0.0, 1.0) * 100.0
	else:
		var m: Dictionary = specials.get(0, {})
		var md := 0 if local_player == null else int(_flat(local_player.global_position).distance_to(_flat(mega_pos())))
		goal_label.text = ("GEWONNEN!  Neue Runde am Ur-Altar (+25 Klingen)" if won else "ZIEL: Den MEGA-BAUM fällen!  Ganz im Norden, noch %d m (Kompass: Mega)" % md)
		goal_bar.value = (1.0 - m.hp / m.max) * 100.0 if not m.is_empty() else 100.0
	var tip := ""
	var hsum := 0
	for h in helpers:
		hsum += int(h)
	if carry.get(_my_id(), 0) >= bag_cap():
		tip = "Rucksack voll! Bring das Holz zur Sägemühle oder zu einem Laster."
	elif money >= tool_price() and tool_level < 3:
		tip = "Tipp: Am Amboss in der Schmiede kannst du deine Axt schleifen!"
	elif hsum == 0 and hmarkt and not prog.get("bew", []).is_empty() and money >= hmarkt.preis(prog.bew[0]):
		tip = "Tipp: Am Lagerfeuer sitzen Bewerber auf der Bank. Geh hin und stell einen mit [E] ein."
	elif money >= bag_price() and bag_level < 2:
		tip = "Tipp: Grösserer Rucksack im Rucksack-Laden!"
	elif not ship.is_empty():
		tip = "Das Luftschiff kauft %s zum dreifachen Preis! Bring es zum Landeplatz." % ZONES[int(ship.zone)].wood
	elif unlocked_zone < MAX_ZONE and money >= zone_kosten(unlocked_zone + 1) and lvl_fehlt(unlocked_zone + 1) == 0 and not waechter.blockiert(unlocked_zone + 1):
		tip = "Der Weg ist frei! Geh zur Hecke und schlag sie auf ([E])."
	elif unlocked_zone >= FAB_ZONE and not fab_open and money >= FAB_PRICE * geld_s():
		tip = "Tipp: Kauf das Fabrik-Gelände! Der Weg nach Osten führt hin."
	elif wood_store == 0 and pieces.is_empty() and unlocked_zone >= 2:
		tip = "Tipp: Leg Holz in die Holzlager und bau mit [B] eure Basis!"
	elif won and blades_now() >= 3:
		tip = "Tipp: Am Ur-Altar gibt's %d goldene Sägeblätter für eine neue Saison." % blades_now()
	else:  # Update 51: wechselnde Tipps, auch zu den neuen Sachen
		var tips := ["Tipp: Auf den leuchtenden Punkt am Stamm hauen = KRITISCH x3!", "Tipp: Auf den Wiesen stehen bunte Sprungpilze. Drauflaufen = hoch fliegen!",
			"Psst... im Dschungel sind 10 Gummi-Enten versteckt (%d gefunden). Hör aufs Quaken!" % (leben.enten_found().size() if leben else 0),
			"Tipp: Kichert es im Gebüsch? Das ist Gnom Gustav. Renn ihm hinterher (Sprinten)!", "Tipp: In der Baumeister-Hütte steht für jede Station ein Modelltisch. Schau eine Plakette an und drück [E].",
			"Tipp: Trag einen Helfer in den Wald und setz ihn ab: dort fällt er Bäume und bringt die Stämme weg.",
			"Tipp: Auf der Bank am Lagerfeuer sitzen bis zu 3 Bewerber. Alle 2 Minuten kommt ein neuer, wenn Platz ist.",
			"Tipp: Halte [Alt], dann siehst du die Namen aller Helfer. Wie es ihnen geht, siehst du an ihrem Gesicht.",
			"Tipp: Jeder Arbeitsort hat Holzpflöcke als Sitze. Ein Fähnchen heißt: besetzt. Gute Laune macht Helfer schneller!",
			"Tipp: Die Crew ist voll? Bau den Helfer-Markt in der Baumeister-Hütte aus. Entlassen: Helfer zur Bank am Feuer tragen und [E].",
			"Tipp: Jede Axt hat drei Schritte: Schleifen, Veredeln, dann die neue Axt. Der Schaden springt jedes Mal deutlich hoch.",
			"Tipp: Bau eine Station aus und bleib kurz stehen: die Teile fliegen vor deinen Augen an ihren Platz.",
			"Tipp: Das Camp hat Viertel: Handwerk, Handel, Wohnen, Spaß, Helfer-Hof und Abenteuer. Die großen Tafeln an der Ringgasse sagen, was wo steht.",
			"Tipp: Jedes 5. Upgrade-Level und jede neue Zone schenken dir eine Glückskarte. Was wäre in den anderen gewesen?",
			"Tipp: Nach einer neuen Axt-Stufe zeigt der erste Schlag, wie viel stärker du geworden bist (Probeschlag).",
			"Tipp: Südlich vom Camp steht die Glücks-Halle: Holz-Bandit mit Team-Jackpot, Affen-Hütchen, Hoch oder Tief.",
			"Tipp: Spricht dich jemand mit [E] in der Sprechblase an? Mach mit! High Five gibt Geld, Geschenke gibt es auch.",
			"Tipp: Am Ur-Altar siehst du, wie viel noch bis zum nächsten goldenen Sägeblatt fehlt. Jedes Blatt kreist dort für immer um den Altar.",
			"Tipp: Neben dem Ur-Altar steht der Talent-Baum. Jedes goldene Sägeblatt ist ein Punkt: schau eine Knospe an und lern mit [E]. Gelernte Talente werden goldene Früchte, und der Baum wächst mit.",
			"Tipp: Halte [C] zum Ranzoomen. Mausrad dabei zoomt stärker oder schwächer.",
			"Tipp: Schau einen Musiker am Lagerfeuer an und drück [E], dann macht er Pause oder spielt wieder mit.",
			"Tipp: An deinem Upgrade-Baum siehst du alles auf einen Blick: Leuchtfrucht = gekauft, offene Blüte = kaufbar, grüne Knospe = noch zu.",
			"Tipp: Nach dem Laden der Welt ruckelt es kaum noch: die Gebäude finden ihre Plätze jetzt viel schneller.",
			"Tipp: Neuer Look! Alles hat jetzt gleich große, gemalte Pixel, oben warmes Licht und unten weiche Schatten. Ruckelt es, stell in den Einstellungen die Grafik eine Stufe runter.",
			"Tipp: [M] öffnet die große Weltkarte. Mausrad zoomt: erst Zonen und Orte, dann jeder Baum, ganz nah jedes Gebäude im Camp mit Namen. Kompass und Maßstab zeigen dir Richtung und Entfernung.",
			"Tipp: Die erste Kettensäge kauft man nicht. Du baust sie an der Säge-Werkbank im Viertel Handwerk & Wohnen und wirfst sie selbst an!",
			"Tipp: Alte Baumstümpfe kannst du mit [E] sprengen. Das gibt Wurzelholz, und ein neuer Baum wächst nach!",
			"Tipp: Hängt eine Kiste in einer Baumkrone? Fäll den Baum, dann fällt sie runter!",
			"Tipp: In Laubhaufen liegt manchmal etwas. Einfach durchlaufen!",
			"Tipp: Die Stammkunden warten vor der Schreinerei. Bau ihr Möbel und gib es ihnen mit [E]. Treue Kunden zahlen mehr!",
			"Tipp: Kommt ein Update, musst du das Spiel nicht schließen. Esc drücken und \"Jetzt updaten\" wählen!",
			"Tipp: Mit [C] gedrückt halten zoomst du wie mit einem Fernglas. Mausrad ändert die Stärke.",
			"Tipp: Im Wohnviertel an der Weststraße steht ein Kleiderschrank. Dort änderst du Hut, Handschuhe, Tattoo, Gangart und Bart und siehst dich dabei von vorn.",
			"Tipp: An der Werkzeug-Wand bei der Schmiede gibt es ab Zone 3 die Spitzhacke (Steinbäume, Erz +50 %) und ab Zone 5 die Zwei-Mann-Säge für dicke Bäume.",
			"Tipp: Steinbäume im Versteinerten Wald knackst du nur mit der Spitzhacke. Sie geben Erz und manchmal ein Juwel.",
			"Tipp: Wer das Schwert aus dem Stein zieht, haut damit Affen dreimal so fest. Die Stämme auf deinem Rücken haben die Farbe ihres Baums.",
			"Tipp: In der Schmiede gibt es Holzfäller-Waffen gegen Affen: Wurfbeil, Flößerhaken, Keil-Armbrust und mehr (Rechtsklick).",
			"Tipp: Runen vom Runen-Amboss sitzen als leuchtende Steine in deiner Axt. Beim Hacken strahlen sie hell auf!",
			"Tipp: [Tab] öffnet deinen Rucksack: Sache anklicken = benutzen, Rechtsklick = verkaufen. Was du essen kannst, hängt am Gürtel.",
			"Tipp: [O] zeigt deine Werte, [L] deine Aufgaben. Noch mal drücken macht das Fenster wieder zu.",
			"Tipp: Jeder gefällte Baum gibt Erfahrung fürs Holzfäller-Level (bis 50). Jede neue Zone braucht ein Level, Zone 2 ab Level 2, Zone 10 ab Level 18.",
			"Tipp: Äxte gibt es in fünf Seltenheiten: Gewöhnlich, Gut, Selten, Episch und Legendär. Jede hat eigene Eigenschaften wie Funken, Wucht oder Glück.",
			"Tipp: Bosse, Wächter, die Nebel-Truhe und jedes fünfte Level geben sicher eine neue Axt. Manchmal steigt auch aus einem ganz normalen Baum eine heraus!",
			"Tipp: Am Axt-Ständer neben der Schmiede nimmst du eine Axt in die Hand, verbesserst sie im Takt, schmiedest sie um oder zerlegst sie zu Axt-Splittern.",
			"Tipp: Beile sind schnell, Spalter langsam und wuchtig. Eine Axt aus einer höheren Zone macht deine Bäume viel weicher.",
			"Tipp: Vom Lagerfeuer gehen vier Straßen ab, die Ringgasse verbindet sie. Südosten: Handwerk, Südwesten: Handel, Nordwesten: Wohnen, Nordosten: Spaß. Vor jedem Gebäude steht ein Holzschild.",
			"Tipp: Am Camp-Rand hat jeder sein eigenes Grundstück. Lade Stämme am Holzstapel ab und bau am Schild dein Haus aus: Zelt, Hütte, Blockhaus.",
			"Tipp: Möbel im eigenen Haus (Bett, Ofen, Axt-Wand, Trophäen) baust du aus deinem Holz. Jeder Komfort-Punkt gibt +1 % Geld beim Verkaufen.",
			"Tipp: Holz hat Güte: rissig, normal, schön, prächtig. Scharfe Axt, Schläge im Takt und alte Bäume geben schöneres Holz, das mehr bringt.",
			"Tipp: In deinem Forst neben dem Haus pflanzt du Setzlinge. Sie wachsen nur, wenn die Erde nass ist: Kanne am Wasserfass füllen und gießen!",
			"Tipp: Ein Prachtbaum aus dem eigenen Forst gibt das beste Holz. Ein Zaun lässt die Bäume 50 % schneller wachsen.",
			"Tipp: Stationen kannst du selbst umstellen: Station ansehen und [U] gedrückt halten. Grün = passt, Linksklick stellt ab, [R] dreht.",
			"Tipp: Willst du eine Station umziehen? Vor dem Südtor liegt das Holzfäller-Viertel mit viel Platz. Nachts leuchten dort die Laternen.",
			"Tipp: Im Holzhof neben der Sägemühle kommt alles Holz an. Liefert ihr über viele Wege (Rucksack, Karre, Band, Turm ...), gibt es bis +30 % Vielfalt-Bonus.",
			"Tipp: Ab Zone 13 hat jede Zone ihr eigenes Gesicht: Bambus-Schlucht mit Hängebrücken, Mangroven-Ufer, Leuchtpilz-Wald, Wolkenwald und Kristall-Hain.",
			"Psst... im Leuchtpilz-Wald federn die blauen Sprungpilze dich hoch, bis auf die Riesenpilze. Im Wolkenwald zeigen Glühwürmchen den Weg.",
			"Tipp: Der Hebel am Holzhof-Tor stellt um: VERKAUFEN gibt Geld, EINLAGERN füllt das Holzlager zum Bauen. Ist das Lager voll, wird wieder verkauft.",
			"Tipp: Am Affen-Stand neben der Schmiede gibt es Lärm-Topf, Bambus-Spritze und Bananen-Köder. Taste N nimmt sie in die Hand, Rechtsklick benutzt sie.",
			"Tipp: Ein Bananen-Köder lockt die Affen weg vom Holz. Wer gerade Holz geklaut hat, lässt es für die Bananen fallen!",
			"Tipp: In der Fabrik zeigt jede Maschine eine Ampel: grün läuft, gelb wartet, rot = Stau. Schau die Maschine an und bau sie mit [E] direkt dort aus.",
			"Tipp: Staut sich Ware auf einem Fabrik-Band, ist das Lager dahinter voll. Bau die nächste Maschine aus, dann läuft es wieder.",
			"Tipp: Die Sägemühle wächst mit ihrer Stufe: größeres Sägeblatt, große Schutzhaube und ein zweites Wasserrad.",
			"Tipp: An der Werkbank gibt es jetzt Schnitzmesser, Holzschuhe, Kiepe und Hocker. Hinschauen, [E], und du bastelst selbst.",
			"Tipp: Rollt ein Ferkel deinen Stamm davon oder pickt ein Tukan Späne vom Rucksack? Lärm-Topf, Spritze oder Bananen-Köder vom Affen-Stand helfen!",
			"Tipp: Ist der Affen-König beleidigt, schickt er seine Bande. Sie tanzt um dich herum und jongliert dein Holz. Tribut bringen oder mit dem Lärm-Topf verscheuchen!",
			"Tipp: Im Wald stehen Totem-Plätze. Schau den Stamm an und schnitz mit [E] ein Totem: Wachstum, Glück oder Affen-Abwehr wirkt im leuchtenden Ring.",
			"Tipp: Totems brauchen Opfergaben! Schau die Schale an und leg mit [E] Bananen, Kokos, Melonen oder Goldfrüchte hinein.",
			"Tipp: Das Glücksrad dreht jeder Spieler einmal am Tag gratis. Und in der Glücks-Halle würfelt Willi mit dir, die erste Runde am Tag kostet nichts!",
			"Tipp: Bei der Holz-Auktion bieten Affe, Papagei, Faultier und Tukan. Je mehr Schilder hochgehen, desto mehr Geld!",
			"Tipp: Im Museum stellt der Kurator eure Fundstücke aus (Fossilien, Bernstein, Gummi-Ente ...). Jede volle Sammlung gibt +5 % Geld fürs Team.",
			"Tipp: In der Taverne gibt es Getränke, die lange halten: Kokos-Punsch (Schaden), Bananen-Limo (Tempo). Abends ist es voll und es gibt das Wirts-Spezial.",
			"Tipp: Die Gäste in der Taverne haben kleine Dorf-Aufträge. Erledigt gibt es Geld und Ruf, und mit Ruf halten die Getränke länger.",
			"Tipp: In jeder Zone steht ein Musikant neben einem Trampelpfad. Hör kurz zu, dann steht sein Lied im Liederbuch. Findest du alle 25?",
			"Tipp: Liegt nach dem Fällen ein Stamm mit roten Bändern da? [E] am Ende hakt das Maßband ein, am anderen Ende liest du ab. Die Rekorde hängen im Camp.",
			"Tipp: An der Wetter-Tafel (ab Zone 3) wettest du eine Frucht aufs Wetter von morgen. Barometer und Frosch auf der Leiter verraten etwas.",
			"Tipp: Am Duell-Platz (ab Zone 4) sägst du gegen Hannes oder einen Freund. Immer genau auf den Trommelschlag [E] drücken!",
			"Tipp: Der Affen-Flohmarkt (ab Zone 6) hat jeden Tag andere Sachen. Leg eine Banane drauf, dann kostet es die Hälfte.",
			"Tipp: Am Wunschbrunnen (ab Zone 8) ist der erste Wurf am Tag frei. Drei gleiche Walzen bringen einen kleinen Schatz.",
			"Tipp: In der Gärtnerei [E] pflanzen, gießen und ernten. Gegossen wächst es schneller und gibt eine Frucht mehr.",
			"Tipp: Im Baumhaus neben der Gärtnerei gibt es ein Fernrohr und eine Hängematte: ausruhen gibt +10 % Schaden für 12 Minuten.",
			"Tipp: Im Kapi-Stall kaufst du dein Reittier Kapi. Mit einer Banane am Trog wird es satt und läuft schneller. Den Stall kann man 4 Stufen ausbauen.",
			"Tipp: [P] nimmt die Foto-Kamera hoch, nochmal [P] macht das Foto. Es hängt dann an der Foto-Wand neben der Taverne.",
			"Tipp: Ab Zone 2 steht ein Badehaus im Camp. Bäume fällen macht schmutzig, duschen macht flink: +10 % Lauf-Tempo.",
			"Tipp: Die Wetterstation (ab Zone 3) zeigt den nächsten Regen und das nächste Ereignis. Kurz vorher läutet die Glocke.",
			"Tipp: Die Papiermühle (ab Zone 5) macht aus Stämmen Papier. Kartograf Kuno zeichnet damit verborgene Orte auf deine Weltkarte [M].",
			"Tipp: In der Dschungel-Zeitung (ab Zone 6) steht, was ihr wirklich erlebt habt. Lesen gibt 8 Minuten +5 % Schaden.",
			"Tipp: In der Harz-Küche (ab Zone 7) kochst du Fackeln, Seife, Leim und Bonbons. Umrühren macht den Kessel schneller.",
			"Tipp: Der Leuchtturm (ab Zone 9) brennt mit Harz. Bist du nachts draußen, zeigt sein Strahl auf dich: ihm entlang geht es heim.",
			"Tipp: In der Ruhmeshalle (ab Zone 11) stehen eure Rekorde. Wer einen bricht, ist 10 Minuten berühmt: +8 % Schaden.",
			"Tipp: Am Camp-Rand baut das ganze Team den Aussichtsturm. [E] an der Bautafel liefert Stämme und Holzkohle. Jeder fertige Abschnitt gibt für immer +1 % Holzwert.",
			"Tipp: Ist die Plattform des Aussichtsturms fertig, kletterst du mit [E] hoch. Oben steht ein Fernrohr mit weitem Ausblick.",
			"Tipp: Am Wettbewerbs-Brett steht die Aufgabe der Woche. Montags ist Siegerehrung am Podest, Pokale kommen ins Regal. Allein spielst du gegen deine Bestmarke.",
			"Tipp: Im Skulpturen-Park schnitzt du aus Stämmen Figuren. Linksklick Kettensäge geht schnell, Rechtsklick Messer macht die Figur schöner.",
			"Tipp: Die Holz-Kurs-Tafel vor dem Holzhof zeigt, welche Holzsorte gerade viel bringt. Das Tagesangebot gibt jeden Morgen +25 % auf eine Sorte.",
			"Tipp: Auf dem Köhlerplatz bei der Schmiede: Holz im Meiler aufschichten, mit Erde abdecken, warten. Bläulicher Rauch heißt: Holzkohle fertig!",
			"Tipp: Der Lehmofen brennt Kohle schneller. Lehm stechen gibt Ziegel, und Ziegel bauen den Ofen aus.",
			"Tipp: 3 Holzkohle in die Glut-Esse: 10 Minuten gehärtete Klingen, +15 % Schaden fürs ganze Team.",
			"Tipp: Riesenbäume (Boss, Mega-Baum) fällt man nicht allein. Zu zweit hackt ihr dreimal so schnell!",
			"Tipp: [X] wirft die Axt, sie bleibt im Stamm stecken. Nochmal [X]: sie fliegt zurück und trifft unterwegs noch mehr Bäume!",
			"Tipp: Die Zwei-Mann-Säge zieht man abwechselnd: einer zieht, dann der andere. Zu zweit viel schneller als allein.",
			"Tipp: Die Kettensäge wird stumpf und durstig. Wenn sie langsamer wird: [E] Kette schärfen, Öl rein, Sprit aus Harz oder Holzkohle.",
			"Tipp: Rollen sind eine Karriere: Lehrling, Geselle, Meister, Altmeister, Legende. An der Zunft-Tafel stehen deine Tagesaufgaben.",
			"Tipp: Die kleine Karte unten rechts zeigt Wege, Stationen und deine Freunde. [M] macht sie groß, in den Einstellungen kannst du sie abschalten.",
			"Tipp: Am Holzhof parkt ein Holzlaster. Hinten Holz aufladen, vorne einsteigen und mit WASD fahren. Im Holzhof anhalten, dann lädt er ab.",
			"Tipp: Im Camp hängt die Ranglisten-Tafel. Daneben im Pokal-Regal steht für jeden Erfolg ein Pokal.",
			"Tipp: Eigene MP3s ins Spielfenster ziehen und am Radio abspielen: alle Freunde hören mit.",
			"Tipp: Am Amboss machst du die Axt besser: erst Schleifen, dann Veredeln, dann schmiedest du eine ganz neue Axt. Dabei im Takt hämmern gibt Geld zurück!",
			"Tipp: Schau in der Schmiede auf die Esse: dort schmiedest du die nächste Waffe gegen Affen selbst.",
			"Tipp: Baumkisten fallen mit dem Baum und bleiben liegen. Die Farbe am Beschlag zeigt, wie selten sie ist. Verschlossene brauchen einen Schlüssel aus Laub, Erz oder Holzkisten.",
			"Tipp: Ritz deinen Namen zu dem eines Freundes dazu: Herz-Ritzung, bis x3,5 Holzgeld und Herz-Kraft beim Fällen. Die Ritz-Tafel am Feuer sammelt alle Erinnerungsbäume.",
			"Tipp: Bei einer Böe fallen Bäume 30 % schneller und das Windrad an der Sägemühle gibt +25 % beim Verkaufen. Die Wetterfahne zeigt es an.",
			"Tipp: Spring von oben in einen Laubhaufen! Mit Anlauf in ein Schlammloch: Schlammrutschen. Den Matsch wäschst du am Waschbach ab, frisch gewaschen läufst du schneller.",
			"Tipp: Mit der Spitzhacke Erzfelsen im Wald knacken: das gibt Hacken-Stufen und Erz. An der Erz-Bank neben der Schmiede wird die Spitzhacke besser.",
			"Tipp: Bank, Zaun, Ausguck, Brücke, Treppe ([B]) werden zuerst eine Baustelle. Bring Stämme im Rucksack hin und bau sie mit [E] ein.",
			"Tipp: Am Feuer stehen Lesepult (Tagebuch), Kartentisch (wo ist wer) und Team-Brett. Einfach hinschauen.",
			"Tipp: Neben dem Holzlager steht das Rohstoff-Regal. Räum Harz, Erze und Juwelen ein: Amboss und Zwergen-Schmiede nehmen von dort, was dir fehlt.",
			"Tipp: Schau an der Werkbank auf die Sachen auf der Bank: mit [E] baust du Spaltkeil, Rinden-Sandalen oder Affen-Scheuche aus Holz aus dem Lager.",
			"Tipp: An der Werkbank wartet ein großes Projekt: Werkzeugwand, dann Schnitzbank, dann Holz-Kran. Jedes fertige Projekt gibt dem ganzen Team einen Bonus.",
			"Tipp: Neben dem Talent-Baum hat jeder Spieler seinen eigenen Baum. Jedes Upgrade, das du kaufst, lässt dort einen Kristall wachsen (Kompass: Mein Baum).",
			"Tipp: Eine neue Saison mit goldenen Sägeblättern gibt es erst, wenn ihr den Mega-Baum gefällt habt.",
			"Tipp: Drück [K]: du hebst die Axt vor die Augen und kannst die Runen-Steine in andere Fassungen ziehen.",
			"Tipp: Ein Upgrade hängt erst, wenn seine Station genug Sterne hat. Sterne gibt es am Namensschild in der Baumeister-Hütte.",
			"Tipp: Wo du einen Helfer absetzt, arbeitet er: Wald = Fäller, Regal = Träger, Sägebock = Säger, Baumschule = Pflanzer, Meiler = Köhler, Ausguck = Späher.",
			"Tipp: Am Expeditions-Tor am Camp-Rand schickst du einen getragenen Helfer mit [E] in den Dschungel. Er kommt mit Samen, Edelholz und Karten-Schnipseln zurück.",
			"Tipp: Pflanzer machen aus Samen Edel-Setzlinge, Träger bringen das Edelholz zum Holzhof. 4 Karten-Schnipsel ergeben am Logbuch eine Schatzkarte.",
			"Tipp: Helfer steigen durch Arbeit bis Level 10. Die Farbe vom Halstuch zeigt es: weiß, grün, blau, gold.",
			"Tipp: Schau mal in die Baumkronen: manche Bäume blühen rosa oder tragen orange Früchte. Bei Gewitter schüttelt der Sturm den ganzen Wald!",
			"Tipp: Mit [B] bauen: zeig auf eine Plattform oder Wand, dann baust du oben drauf weiter. Treppen und Leitern führen hoch.",
			"Tipp: Bau dir ein Zelt und drück [E]: dann ist es DEIN Zelt. Hängematte und Nickerchen geben mehr Schaden.",
			"Psst... an jeder geheimen Lichtung steht eine Puzzle-Truhe mit Runen-Rädern. Drin: Geld, ein Juwel und Harz!",
			"Tipp: In der Schmiede gibt es die Axt-Sammlung: 20 Äxte zum Schmieden und Finden. Jede Axt an der Wand gibt dem Team +1 % Schaden!",
			"Tipp: Schmieden im Takt: Triff das grüne Feld genau, dann wird die Axt Meisterhaft. Boss-Bäume lassen manchmal seltene Äxte fallen.",
			"Tipp: Die Laternen am Weg nach Norden zeigen, wie weit ihr seid. Jede freie Zone zündet eine an. Am Ende wartet der Mega-Baum.",
			"Tipp: Der Mega-Baum wehrt sich! Über die lila Wurzelwelle springen und aus den Nuss-Schatten laufen.",
			"Tipp: Wer den Mega-Baum fällt, kommt aufs Denkmal im Camp. 3 Sterne: alle hauen mit und ihr schafft es in unter 5 Stunden.",
			"Tipp: Am Tierhaus im Camp suchst du dir einen Begleiter aus: Katze (mehr Geld), Kapi (schneller) oder Eule (nachts stärker).",
			"Tipp: Dein Begleiter läuft links neben dir. Zum Streicheln schau zu ihm runter und drück [E].",
			"Tipp: Am Karren-Stand beim Holzlager steht deine Schubkarre. Schieb sie durch den Wald, Stämme hüpfen von selbst rein. Aber nicht zu schnell um die Kurven!",
			"Tipp: Der Wackel-Turm neben der Mühle: jeder Stamm drauf gibt +5 % beim Verkauf. Ab 10 Stämmen kann er umkippen. Wie hoch traust du dich?",
			"Tipp: Dicke Bäume lassen manchmal einen Riesenstamm fallen. Allein schleppst du ihn langsam, zu zweit geht es schnell und gibt 25 % mehr.",
			"Tipp: Schau einen Baum an und drück [E]: du ritzt deinen Namen in die Rinde. Wer den Baum fällt, kriegt doppeltes Holzgeld.",
			"Tipp: Rucksack voll? Lauf gegen Stämme am Boden und kick sie weg!",
			"Tipp: Nimm einen Helfer mit [E] auf die Schulter und trag ihn in den Wald. Wo du ihn absetzt, ist sein Arbeitsposten. Im Camp abgesetzt arbeitet er wieder im Camp.",
			"Tipp: Schau in der Baumeister-Hütte aufs Namensschild am Modelltisch: mit Holz aus dem Lager und Geld baust du die Station aus. Jeder Stern erlaubt höhere Upgrades.",
			"Tipp: Jede Station wächst mit ihren Sternen: Laterne, Wimpel, ein Holzschuppen und am Ende ein Pfosten mit goldenem Schild. Das Modell auf dem Tisch in der Baumeister-Hütte wächst mit.",
			"Tipp: Im Bau-Modus [B] gibt es Fließbänder: Klick für Klick ziehst du ein Band vom Waldweg bis zur Mühle. Die Stämme fahren von selbst hin.",
			"Tipp: Stell einen Einwurf-Trichter an den Anfang eines Bandes. Rucksack oder Schubkarre reinkippen und das Band erledigt den Rest.",
			"Tipp: Helfer schieben ihr Holz mit grünen Schubkarren zum nächsten Trichter, wenn der näher ist als die Mühle.",
			"Tipp: Endet ein Band an der Lagerhalle oder einem Regal, landen die Stämme im Holzlager. Eine Lagerhalle fasst 120 Stämme mehr.",
			"Tipp: Füttere und streichle deinen Begleiter, sonst wird er hungrig. Lieblingsessen zählt doppelt für die Freundschaft!",
			"Psst... nachts leuchten Glühwürmchen-Schwärme ums Camp. Fang sie ins Glas: jedes Glas am Lagerfeuer gibt nachts +1 % Geld.",
			"Tipp: Begrüß alle Tiere im Camp (Katze, Pfau, Frosch, Eule, Ameisen, deinen Begleiter) und werde Tierfreund: +3 % Geld für immer.",
			"Tipp: Geschenke ([T] Team) landen verpackt unterm Geschenke-Baum. Dort gibt es auch jeden Tag ein Tages-Geschenk für dich!",
			"Tipp: Freund platt oder festgesteckt? Stell dich hin und drück [E]: rausziehen! Sonst kannst du ihn sanft schubsen.",
			"Tipp: Im Team-Fenster [T] kannst du handeln, Freunden zuschauen und die Statistik vergleichen.",
			"Tipp: Opa Ewald sitzt am Lagerfeuer. Er erzählt die Dschungel-Sage, gibt Aufträge und nachts Lagerfeuer-Geschichten.",
			"Psst... auf jeder geheimen Lichtung ist eine Höhlenmalerei. Sie verrät, wo ein Schatz vergraben ist (X im Boden)!",
			"Tipp: Nachts in der Sternwarte Sternbilder nachzeichnen. Bei Opa siehst du alle deine Abzeichen.",
			"Tipp: Stammkunden wie Mara, Bruno und Lotte warten am Holzhof-Tor auf eine bestimmte Holzsorte. Bring sie hin und drück [E]: doppelter Preis und ein neues Kapitel ihrer Geschichte.",
			"Tipp: Abends am Lagerfeuer hinsetzen ([E] zwischen den Sitzstämmen). Stockbrot rösten, Feierabend machen: am nächsten Tag gibt es mehr Geld fürs Team.",
			"Psst... nachts flattern Nachtfalter um die Lichter und im Wald wachsen Leuchtpilze. Alles kommt in den Schaukasten am Camp.",
			"Tipp: Dein Begleiter zeigt seine Laune: froh wedelt er und hüpft (+2 % Geld), traurig trottet er mit hängendem Kopf hinterher. Streicheln und Füttern hilft.",
			"Psst... auf den Wiesen wachsen Pilzringe. Stell dich in die Mitte: Feenkraft, +5 % Schaden für 3 Minuten!",
			"Tipp: Jede dritte Nacht ist Vollmond: +10 % Geld bis zum Morgen. Bei Nebel zahlt der Händler sogar 30 % mehr.",
			"Tipp: Bei einer Sonnenfinsternis wird es kurz Nacht, und der Nachtschicht-Bonus gilt für alle!",
			"Tipp: In jeder Mine-Etage fährt eine Lore-Achterbahn. Sammel alle 8 leuchtenden Steine für einen Bonus!",
			"Tipp: Zwerg Bruni (Etage 2) tauscht Erz teurer ein, Fischer Fiete im Insel-Dorf zahlt doppelt für Fische.",
			"Psst... hinter den Wasserfällen in der Mine liegt eine Grotte mit Schatztruhe. Und auf manchen Lichtungen gibt es enge Felsspalten...",
			"Tipp: Auf dem Festplatz (südöstlich vom Camp, am Rundweg) gibt es Axtwerfen, eine Schnitzbank und die Holz-Börse.",
			"Tipp: Manchmal kommt Händler Mo vorbei (lila im Kompass). Er hat seltene Sachen, aber nur 4 Minuten!",
			"Tipp: An Feiertagen (Advent, Weihnachten, Silvester, Halloween, Spiel-Geburtstag) gibt es Deko, Geschenke und mehr Geld.",
			"Tipp: Im Pausenmenü (Esc) unter \"Mein Look\" wählst du Hut, Handschuhe, Tattoo, Gürtelfarbe und Gangart.",
			"Psst... dein Bart wächst, während du spielst. Nach 6 Stunden ist er richtig lang!",
			"Tipp: F1 zeigt alle Tasten. Mit dem Mausrad zoomst du die Kamera. Farbfilter und Vorlesen gibt es in den Einstellungen unter Komfort.",
			"Tipp: Ab Zone 3 bewacht ein WAECHTER-BAUM den Weg in die nächste Zone. Er wehrt sich mit Wurzelwellen: drüberspringen!",
			"Tipp: Nach 5 Wächtern leuchtet das Nebel-Tor im Camp. Ein Lauf ins Nebeltal hat 5 Stufen und dauert 15 Minuten.",
			"Tipp: Ab Zone 3 kostet eine neue Zone kein Geld mehr. Fällt ihren Wächter, dann geht die Hecke mit [E] auf.",
			"Tipp: In jeder neuen Zone werden alle Preise und Holzwerte kleiner. Euer gespartes Geld ist dort also mehr wert.",
			"Tipp: Der Wächter zieht ab und zu einen Wurzel-Schild hoch. Zerschlagt die leuchtenden Knoten, dann trifft der Stamm wieder voll.",
			"Tipp: Teilt euch beim Wächter auf. Wurzelhacker gehen an die Knoten, Fäller bleiben am Stamm.",
			"Tipp: Unten auf dem Brett vom Wochen-Wettbewerb stehen 3 Team-Ziele. Jedes geschaffte Ziel gibt allen eine Axt-Truhe.",
			"Tipp: Im Nebeltal stehen nach jeder Stufe 3 leuchtende Karten in der Mitte. Eine nehmen, sie hilft bis zum Ende des Laufs.",
			"Tipp: Auf Stufe 5 im Nebeltal wartet der Nebel-Riese. Fällt ihn zusammen, dann öffnet sich die Truhe mit seltenen Äxten.",
			"Tipp: Bäckerin Berta im Camp verkauft frisches Brot: +6 % Schaden. Einfach zum Stand gehen und [E] drücken.",
			"Tipp: Der gelbe Briefkasten im Camp hat jeden Tag einen Brief für dich. Manchmal ist ein Juwel drin!",
			"Tipp: Spielt die Band, leuchtet vorne an der Bühne ein Platz. Stell dich drauf, [E] und spiel mit [Linksklick] mit!",
			"Psst... jede zweite Nacht ist Laternen-Nachtmarkt auf dem Festplatz. Ronnys Cousins verkaufen Tee, Sternstaub und Wunder-Kisten."]
		if draussen:
			tips.append_array(draussen.TIPPS)  # Update 122
		if mobile:  # Update 71: Handy-Tipps
			tips = ["Tipp: Oben läuft deine Runde: Schaffst du das Baum-Ziel in 5 Minuten, gibt es Geld. Jede Runde in Folge gibt mehr!",
				"Tipp: Einfach zum Baum laufen, das Hacken geht von allein. Mit [Benutzen] redest du mit Leuten und öffnest Sachen.",
				"Tipp: Am Handy arbeiten deine Helfer auch weiter, wenn das Spiel zu ist (halbe Rate).",
				"Tipp: 5 Runden in Folge geschafft? Dann gibt es ein Juwel obendrauf!"] + tips.filter(func(x): return not ("[" in x or "F1" in x or "Maus" in x or "Esc" in x))
		# Update 84 (Adrian: unuebersichtlich): wechselnde Tipps nur kurz einmal pro Minute statt dauernd
		tip = tips[int(Time.get_ticks_msec() / 60000) % tips.size()] if int(Time.get_ticks_msec() / 1000) % 60 < 8 else ""
	goal_tip.text = tip
	goal_tip.visible = tip != ""


func _clock() -> String:
	var mins := int(day_time * 24.0 * 60.0)
	return "%02d:%02d Uhr" % [mins / 60, mins % 60] + (draussen.klima.uhr_text() if draussen else "")  # Update 122


func has_buff(b: String) -> bool:
	return Time.get_ticks_msec() < int(my_buffs.get(b, 0))


func _update_daylight() -> void:
	var sun_h := -cos(day_time * TAU)
	var day := clampf(sun_h * 2.0 + 0.5, 0.0, 1.0)
	sun.rotation = Vector3(-lerpf(0.25, 1.2, absf(sun_h)), 0.6 + day_time * TAU, 0)
	sun.light_energy = lerpf(0.55, 1.1, day)  # Update 136: Mondlicht, nachts sieht man Wege und Häuser
	sun.light_color = Color(0.6, 0.7, 1.0).lerp(Color(1, 0.9, 0.74), day)  # Update 130 Grafik-Mix: warme Sonne
	var dusk := clampf(1.0 - absf(sun_h) * 4.0, 0.0, 1.0)  # Sonnenauf- und -untergang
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
	_event_visuals()
	var flicker := 1.0 + sin(Time.get_ticks_msec() * 0.013) * 0.08 + sin(Time.get_ticks_msec() * 0.031) * 0.05
	for l in fire_lights:
		if is_instance_valid(l):
			l.light_energy = lerpf(4.0, 1.0, day) * flicker
	for fl in fire_flames:
		if is_instance_valid(fl):
			fl.scale = Vector3(0.8, 0.7 * flicker * flicker, 0.8)
	if is_night() != was_night:
		was_night = is_night()
		for l in get_tree().get_nodes_in_group("night_lights"):
			l.visible = was_night


# ---------------------------------------------------------------- Interaktion (E)

func _interact_target() -> Array:
	if local_player == null or not is_instance_valid(local_player):
		return []
	var pp := _flat(local_player.global_position)
	if dorf and dorf.modus != "":
		return ["dorf", "takt"]
	if tutor and tutor.will_e():  # Update 108: Lumi wartet auf [E] (Pause / Info-Satz)
		return ["lumi"]
	var blick: Array = _blick_target()  # Update 112: was im Fadenkreuz liegt, gewinnt (Adrian: "immer was anderes im Weg")
	if not blick.is_empty():
		return blick
	var tb108: Array = tutor.target(local_player.global_position) if tutor else []  # Update 108: Tipps-Buch am Pult
	if not tb108.is_empty():
		return tb108
	var ht: Array = laster.target(local_player.global_position) if laster else []  # Update 106: Holzlaster fahren
	if not ht.is_empty():
		return ht
	var bf120: Array = berufe.target(local_player.global_position) if berufe else []  # Update 120: Expeditions-Tor, Logbuch
	if not bf120.is_empty():
		return bf120
	ht = hmarkt.trage_target(local_player.global_position) if hmarkt else []  # Update 96: Helfer tragen
	if not ht.is_empty():
		return ht
	var h2: Array = holz2.target(local_player.global_position) if holz2 else []  # Update 92: Schubkarre, Turm, Riesenstamm
	if not h2.is_empty():
		return h2
	h2 = stationen.target(local_player.global_position) if stationen else []  # Update 95: Upgrade-Bretter (nur wenn man hinschaut)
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
	var dt: Array = dorf.target(local_player.global_position) if dorf else []  # Update 73
	if not dt.is_empty():
		return dt
	var mt: Array = hmarkt.target(local_player.global_position) if hmarkt else []  # Update 77
	if not mt.is_empty():
		return mt
	mt = schrank.target(local_player.global_position) if schrank else []
	if not mt.is_empty():
		return mt
	mt = sbau.target(local_player.global_position) if sbau else []
	if not mt.is_empty():
		return mt
	mt = kunden.target(local_player.global_position) if kunden else []
	if not mt.is_empty():
		return mt
	mt = welt3.target(local_player.global_position) if welt3 else []
	if not mt.is_empty():
		return mt
	mt = wz2.target(local_player.global_position) if wz2 else []
	if not mt.is_empty():
		return mt
	var bt: Array = begegnung.target(local_player.global_position) if begegnung else []
	if not bt.is_empty():
		return bt
	if sloth and pp.distance_to(_flat(sloth.global_position)) < 4.5:
		return ["fritz"]
	var it := _insel_target(pp)  # Update 43
	if not it.is_empty():
		return it
	it = waechter.target(local_player.global_position)  # Update 72
	if not it.is_empty():
		return it
	it = feste.target(local_player.global_position)  # Update 68
	if not it.is_empty():
		return it
	it = minen2.target(local_player.global_position)  # Update 67
	if not it.is_empty():
		return it
	it = _mine_target(pp)  # Update 44
	if not it.is_empty():
		return it
	for k in station_pos:
		if k != "erfinder" and pp.distance_to(_flat(station_pos[k])) < 7.5:  # Update 95: Erfinder-Werkstatt ist weg, Upgrades hängen an den Stationen
			return [k]
	for id in pieces:
		var pt := int(pieces[id].type)
		var pd := pp.distance_to(_flat(pieces[id].pos))
		if (pt == RACK_T and pd < 4.5) or (pt == BIG_RACK_T and pd < 6.5):
			return ["truhe"]
		if pt == BEET_T and pd < 3.2:
			return ["beet", id]
		if pt == AUSGUCK_T and pd < 3.5 and local_player.global_position.y < 3.0:
			return ["ausguck", id]
		if pt == GLOCKE_T and pd < 2.8:
			return ["glocke", id]
		if pt == BRIEF_T and pd < 2.2:
			return ["brief", id]
	var wt: Array = werkstatt.target(local_player.global_position) if werkstatt else []
	if not wt.is_empty():
		return wt
	var gt: Array = geschichten.target(local_player.global_position) if geschichten else []
	if not gt.is_empty():
		return gt
	var tt: Array = tiere.target(local_player.global_position) if tiere else []
	if not tt.is_empty():
		return tt
	var ft: Array = finale.target(local_player.global_position) if finale else []
	if not ft.is_empty():
		return ft
	for c in cats:
		if is_instance_valid(c.node) and pp.distance_to(_flat(c.node.global_position)) < 2.2 and local_player.pitch < -0.45 \
				and Vector2(-sin(local_player.yaw), -cos(local_player.yaw)).dot(Vector2(c.node.global_position.x - pp.x, c.node.global_position.z - pp.z).normalized()) > 0.8:
			return ["katze", c]  # nur wenn du runter zur Katze schaust, sonst blockiert sie [E]
	for z in range(2, unlocked_zone + 1):
		for sp in _truck_spots(z):
			if pp.distance_to(_flat(sp)) < 7.0:
				return ["portal"]
	if pp.distance_to(_flat(KOENIG_POS)) < 8.0:
		return ["koenig"]
	if pp.distance_to(_flat(RADIO_POS)) < 2.6:
		return ["radio"]
	if pp.distance_to(_flat(drum_p)) < 2.6:
		return ["bandpause"]
	if pp.distance_to(_flat(AUF_POS)) < 3.0:
		return ["auftraege"]
	if pp.distance_to(_flat(FLAG_POS)) < 2.6:
		return ["wappen"]
	for i in TEMPLES.size():
		if pp.distance_to(_flat(TEMPLES[i])) < 8.0:
			return ["tempel", i]
	if unlocked_zone < MAX_ZONE and absf(_dist_c(pp) - ZR[unlocked_zone]) < 6.0:
		return ["weg"]
	if pp.distance_to(FAB_POS) < FAB_HALF + 3.0:
		return ["fabrik"]
	if not hain_open and absf(pp.x - HAIN_POS.x) < HAIN_HALF + 4.0 and absf(pp.z - HAIN_POS.z) < HAIN_HALF + 4.0:
		return ["hain"]
	if pp.distance_to(_flat(GEHEIM_POS)) < 6.5:
		return ["geheim"]
	for z in range(2, unlocked_zone + 1):
		if pp.distance_to(_flat(lichtung_pos(z))) < 5.5:
			return ["lichtung", z]
	it = halle.target(pp) if halle else []
	if not it.is_empty():
		return it
	it = leben.target(pp) if leben else []
	if not it.is_empty():
		return it
	it = handwerk.target(pp) if handwerk else []  # Update 113: Kettensäge pflegen (nur wenn nötig)
	if not it.is_empty():
		return it
	it = holz2.ritz_target(local_player.global_position) if holz2 else []  # Update 92: Namen ritzen (ganz zuletzt)
	if not it.is_empty():
		return it
	it = freunde.target(pp) if freunde else []  # Update 63: Geschenke-Baum, Freunde rausziehen/schubsen
	if it.is_empty() and lumi_near():  # Update 75: sonst ist nichts da -> mit Lumi reden
		return ["lumi"]
	return it


const ZIEL_TAKT := 0.08
var affen_bild := 0
var ziel_takt := 0.0
var ziel_jetzt: Array = []     # was die Anzeige gerade zeigt; [E] nimmt genau das
var ziel_zeit := -1.0
var ziel_ort := Vector3.ZERO

func _interact_prompt() -> String:
	var t := _interact_target()
	ziel_jetzt = t
	ziel_zeit = Time.get_ticks_msec() / 1000.0
	ziel_ort = local_player.global_position if local_player else Vector3.ZERO
	if t.is_empty():
		return ""
	match t[0]:
		"teich":
			return {"": "[E] Angel auswerfen", "cast": "...", "wait": "Warte auf das rote !   (zu früh ziehen = weg)", "bite": "JETZT KLICKEN!"}.get(fish_state, "")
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
			if lvl_fehlt(wz) > 0:  # Update 115
				return "Zone %d braucht Holzfäller-Level %d (ihr seid Level %d). Fällt weiter Bäume!" % [wz, lvl_fuer_zone(wz), int(prog.get("lvl", 0)) + 1]
			if waechter.blockiert(wz):
				return "Erst den WÄCHTER-BAUM fällen (Kompass: Wächter), dann geht die Hecke auf"
			if zone_kosten(wz) <= 0.0:
				return "[E] Hecke aufschlagen: Zone %d (der Wächter ist gefallen)" % wz
			if money < zone_kosten(wz):
				return "Hecke zu Zone %d: es fehlen noch %s   [E] Infos" % [wz, fmt(zone_kosten(wz) - money)]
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
			return "[E] Stämme einlagern   (Holzlager %d / %d)" % [wood_store, wood_cap()]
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
			return "[E] Mit dem Floss zu den Inseln" if inseln_open() else "Floß zu den Inseln: erst den Mega-Baum fällen"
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
	var t := _interact_target()
	if not ziel_jetzt.is_empty() and Time.get_ticks_msec() / 1000.0 - ziel_zeit < 0.2 and ziel_jetzt != t and local_player and local_player.global_position.distance_to(ziel_ort) < 0.4:
		t = ziel_jetzt  # Update 129: [E] nimmt, was angezeigt wurde, nicht was im selben Moment knapp anders gewinnt
	if t.is_empty():
		return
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
				req_spin.rpc_id(1)
		"weg":  # Update 89 (Adrian: Knopf an der Hecke geht nicht): direkt an der Hecke freischlagen, kein Fenster
			if unlocked_zone < MAX_ZONE and lvl_fehlt(unlocked_zone + 1) == 0 and not waechter.blockiert(unlocked_zone + 1) and money >= zone_kosten(unlocked_zone + 1):
				req_buy.rpc_id(1, "zone")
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
		"truhe":  # wie in The Forest: Staemme direkt reinlegen, kein Menue
			if carry.get(_my_id(), 0) > 0:
				req_store.rpc_id(1)
				play_sfx("chop", null, -6.0, 0.8)
			else:
				notify_local("Holzlager: %d / %d Stämme. Hack Bäume und leg die Stämme mit [E] hier rein." % [wood_store, wood_cap()])
		_:
			open_overlay(t[0])


func spin_cost() -> float:
	return maxf(50.0, floorf(money * 0.1))


## Holz einsammeln und verkaufen passiert automatisch, wenn man in der Naehe ist.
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
			if dd < magnet_r():
				if d.type == "holz" and (carry.get(me, 0) >= bag_cap() or (holz2 and holz2.schiebe_ich())):  # Update 92: Holz kommt in die Schubkarre
					continue
				if dd > 2.0:  # Magnet: Holz fliegt erst zu dir
					d.node.global_position = d.node.global_position.lerp(pp + Vector3(0, 0.8, 0), 0.35)
					continue
				pickup_acc = 0.05
				req_pickup.rpc_id(1, id)
				play_sfx("pop", null, -6.0, 1.0 + carry.get(me, 0) * 0.03)
				break
	sell_acc -= delta
	if sell_acc <= 0.0 and carry.get(me, 0) > 0 and fab_open and fab_lvl[0] > 0 and _flat(pp).distance_to(FAB_POS + Vector3(-11, 0, 0)) < 5.0:
		sell_acc = 0.8
		req_fab_deposit.rpc_id(1)
	if sell_acc <= 0.0 and carry.get(me, 0) > 0 and not ship.is_empty() and _flat(pp).distance_to(_flat(station_pos.hafen)) < 8.0:
		sell_acc = 0.8
		req_ship_deliver.rpc_id(1)
	if sell_acc <= 0.0 and carry.get(me, 0) > 0:
		for p in sell_points():
			if _flat(pp).distance_to(_flat(p)) < 9.0:
				sell_acc = 0.6
				req_sell.rpc_id(1)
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


func host_codes() -> PackedStringArray:
	var out := PackedStringArray()
	if upnp_status.begins_with("Internet-IP"):
		out.append("Internet: " + ip_to_code(upnp_status.get_slice(": ", 1).get_slice(" ", 0)))
	for ip in _local_ips():
		out.append(("Radmin: " if ip.begins_with("26.") else "WLAN: ") + ip_to_code(ip))
	return out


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
		lan_out.put_packet(JSON.stringify({"g": "dschungelsaege", "n": my_name, "p": players_node.get_child_count(), "v": VERSION}).to_utf8_buffer())
	if lan_in == null or in_game or not menu.visible:
		return
	while lan_in.get_available_packet_count() > 0:
		var pkt := lan_in.get_packet()
		var ip := lan_in.get_packet_ip()
		var d = JSON.parse_string(pkt.get_string_from_utf8())
		if typeof(d) == TYPE_DICTIONARY and d.get("g", "") == "dschungelsaege":
			lan_games[ip] = [str(d.get("n", "?")).left(20), int(d.get("p", 1)), Time.get_ticks_msec()]
	for ip in lan_games.keys():
		if Time.get_ticks_msec() - int(lan_games[ip][2]) > 4000:
			lan_games.erase(ip)
	for c in lan_box.get_children():
		c.queue_free()
	if lan_games.is_empty():
		_lbl(lan_box, 15, Color(0.8, 0.85, 0.75)).text = "Keine gefunden. Code vom Host oben eingeben."
	for ip in lan_games:
		var b := Button.new()
		b.text = "Beitreten: Spiel von %s  (%d Spieler)" % [lan_games[ip][0], lan_games[ip][1]]
		b.pressed.connect(func():
			ip_edit.text = ip
			_join())
		lan_box.add_child(b)


func _host(load_save: bool) -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, 24)
	if err != OK:
		menu_status.text = "Konnte nicht hosten (läuft das Spiel schon? Port %d belegt?)" % PORT
		return
	multiplayer.multiplayer_peer = peer
	prog = _prog_default()
	if load_save:
		load_game()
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
	upnp_status = "Router: versuche Port %d zu öffnen..." % PORT
	upnp_thread = Thread.new()
	upnp_thread.start(_upnp_work)


func _upnp_work() -> void:
	var u := UPNP.new()
	var msg := ""
	var ok := false
	if u.discover(2000, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
		if u.add_port_mapping(PORT, PORT, "Dschungelsaege", "UDP") == UPNP.UPNP_RESULT_SUCCESS:
			msg = "Internet-IP für Freunde: %s  (Router-Port automatisch geöffnet)" % u.query_external_address()
			ok = true
		else:
			msg = "Router hat die Port-Freigabe abgelehnt. Freunde von woanders: alle Radmin VPN nutzen."
	else:
		msg = "Router-Port nicht automatisch geöffnet. Freunde von woanders: alle Radmin VPN nutzen."
	_upnp_done.call_deferred(msg, u if ok else null)


func _upnp_done(msg: String, u: UPNP) -> void:
	if upnp_thread:
		upnp_thread.wait_to_finish()
		upnp_thread = null
	upnp_status = msg
	upnp_obj = u
	if in_game:
		notify_local(msg)


func _join() -> void:
	var addr := ip_edit.text.strip_edges()
	if not addr.contains("."):
		addr = code_to_ip(addr)
		if addr == "":
			menu_status.text = "Den Code gibt es nicht. Er sieht so aus: ABC-DEFG"
			return
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(addr, PORT)
	if err != OK:
		menu_status.text = "Ungültige Adresse."
		return
	multiplayer.multiplayer_peer = peer
	menu_status.text = "Verbinde mit %s ..." % addr
	join_token += 1
	get_tree().create_timer(10.0).timeout.connect(_join_timeout.bind(join_token))


func _join_timeout(token: int) -> void:
	if token != join_token or in_game:
		return
	_show_menu("Keine Verbindung zum Host. Prüfe: 1) Stimmt der Code (steht beim Host links unten)? 2) Hat der Host bei der Windows-Firewall auf Zulassen geklickt? 3) Seid ihr nicht im selben WLAN, nutzt alle Radmin VPN.")


func _on_connected() -> void:
	req_hello.rpc_id(1, VERSION, name_edit.text.strip_edges())
	_remember_host(ip_edit.text)
	_start_game()
	_spawn_player(1)


func _start_game() -> void:
	my_name = name_edit.text.strip_edges()
	if my_name == "":
		my_name = "Holzfaeller"
	in_game = true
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
	if laster:
		laster.an_neuen(id)  # Update 106
	_send_team(id, "")
	_send_forest(id)
	var broken := PackedInt32Array()
	for oi in ore_state.size():
		if ore_state[oi] != 0:
			broken.append(oi)
	sync_ores.rpc_id(id, broken)
	sync_stations.rpc_id(id, _stations_data())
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
	sync_time.rpc_id(id, day_time)
	sync_stats.rpc_id(id, stats)
	var tr := PackedByteArray()
	for r in temple_ready:
		tr.append(1 if r else 0)
	sync_temples.rpc_id(id, tr)


func _on_peer_disconnected(id: int) -> void:
	var p := _player(id)
	if multiplayer.is_server() and p:
		for l in carry_list.get(id, []):  # Holz faellt auf den Boden, nichts geht verloren
			_server_spawn_drop(p.global_position + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), "holz", float(l[1]), int(l[0]), int(l[2]) if l.size() > 2 else 1)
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
	p.position = SPAWN + Vector3(randf_range(-4, 4), 0, randf_range(-2, 2))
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
	if v != VERSION:
		kicked.rpc_id(id, "Du hast Version %d, der Host Version %d. Startet beide das Spiel neu, dann updatet es sich." % [v, VERSION])
		get_tree().create_timer(0.5).timeout.connect(func():
			if multiplayer.multiplayer_peer:
				multiplayer.multiplayer_peer.disconnect_peer(id))
		return
	_restore_inv(id, pname.left(20))


@rpc("authority", "reliable")
func kicked(msg: String) -> void:
	Engine.set_meta("kick_msg", msg)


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
	if msg != "":
		overlay_jetzt = true  # etwas wurde gekauft oder ist passiert: Fenster gleich zeigen, auch wenn die Maus auf dem Knopf liegt
	money = float(data[0])
	tool_level = clampi(int(data[1]), 0, 300)
	bag_level = clampi(int(data[2]), 0, 300)
	mill_level = clampi(int(data[3]), 0, 300)
	var zone: int = clampi(int(data[4]), 1, MAX_ZONE)
	var zone_changed := zone != built_zone
	unlocked_zone = zone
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
		season = maxi(1, int(data[16]))
		season_earned = float(data[17])
	if msg != "":
		notify_local(msg)


@rpc("authority", "call_local", "reliable")
func notify(msg: String) -> void:
	notify_local(msg)


@rpc("authority", "unreliable")
func sync_time(t: float) -> void:
	day_time = t


@rpc("authority", "call_local", "reliable")
func sync_stats(s: Dictionary) -> void:
	stats = s


func _stat(id: int, key: String, add: float) -> void:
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
	var dmg: float = tool_dmg_fuer(sender) * (1.25 if _srv_buff(sender, "scharf") else 1.0) * _team_combo(idx, sender, now) * hard_mult(tree_zone(idx)) * beute.schlag_mult(sender, t_size[idx] == 2) * (2.0 if _srv_buff(sender, "power") else 1.0) * (1.3 if _srv_buff(sender, "zig") else 1.0) * werkstatt.rest_mult(sender) * ((crit_mult() + aexte.krit_add(sender) + beute.krit_add(sender)) if crit else 1.0) * _combo_hit(sender, now) * (PERFECT_MULT if perfect else 1.0)
	if handwerk:
		dmg *= handwerk.saege_mult(sender)  # Update 113: stumpfe Kette, kein Öl, kein Sprit = langsamer
	dmg *= welt6.wind_dmg() if welt6 else 1.0  # Update 115: Böen lassen Bäume schneller fallen
	_damage_tree(sender, idx, dmg, p.global_position)
	_rune_blitz(sender, idx, dmg)
	if t_state[idx] == 0 and t_zone[idx] > 0 and randf() < HARZ_CHANCE * (1.0 + beute.trait_von(_pname(sender), "harz")):  # v33: Harz tropft raus
		var out := (_flat(p.global_position) - tree_pos(idx)).normalized()
		_server_spawn_drop(tree_pos(idx) + out * (tree_r(idx) + 0.7), "harz", 0)


## Schaden an einem Baum (Host). Faellt er, kippt er weg von origin.
func _damage_tree(sender: int, idx: int, dmg: float, origin: Vector3) -> void:
	t_hp[idx] = maxf(0.0, t_hp[idx] - dmg)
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
	geschichten.on_fell(t_zone[idx])  # Update 64: Opas Auftrag
	handy.on_fell(sender)  # Update 71
	funktionen.on_fell(sender, idx)  # Update 132: Blätter-Album, Morgenrot-Holz, Zonen-Geschichten
	prog_event("baeume", 1.0)
	beute.on_fell(sender, idx)  # Update 115: Äxte als Beute
	_role_xp(sender, "faeller", 1.0)
	if t_zone[idx] > 0:
		book_add("holz_%d" % t_zone[idx])
	fell_tree.rpc(idx, dir)
	_after_fall(idx, dir, sender)


## Domino: der fallende Baum reisst schwaechere Baeume auf seiner Fall-Linie mit um
func _domino(idx: int, dir: Vector3, chopper: int, depth: int) -> void:
	# Update 74 (Adrian: "Domino zu stark"): Domino ist jetzt eine Faehigkeit zum Aufleveln.
	# Ohne Upgrade keine Kette; jede Stufe reisst dickere Baeume und eine Stufe laengere Kette mit.
	var dl := u("domino") + int(beute.trait_von(_pname(chopper), "domino"))  # Update 115: Domino-Axt
	if dl <= 0 or depth >= mini(dl, 6) or not in_game:
		return
	var tp := tree_pos(idx)
	var a: Vector3 = tp + dir * (tree_r(idx) + 0.5)
	var b: Vector3 = tp + dir * tree_h(idx)
	var limit := tool_dmg() * (1.5 + 0.75 * dl)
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
		t_state[j] = 1
		_stat(chopper, "baeume", 1)
		geschichten.on_fell(t_zone[j])
		prog_event("baeume", 1.0)
		fell_tree.rpc(j, dir)
		_after_fall(j, dir, chopper, depth + 1)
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
	if funktionen and depth == 0:
		funktionen.messen.nach_fall(idx, dir, chopper)  # ein Stamm zum Messen bleibt liegen
	var n: int = SIZE_WOOD[t_size[idx]]
	if randf() < 0.04 * u("doppelt"):
		n += 1
	if randf() < 0.03 * ps(chopper, "glueck"):
		n += 1
	if _srv_buff(chopper, "pilz"):  # v24 Pilz-Kraft
		n += 1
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
	if t_zone[idx] > 0 and randf() < 0.005 * u("goldnase"):  # Update 51: Muenzregen
		var gn := val * 20.0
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
			if old > mx * 0.3 and hp <= mx * 0.3 and hp > 0.0:
				play_sfx("creak", tree_pos(idx) + Vector3(0, tree_h(idx) * 0.5, 0), -9.0, randf_range(1.1, 1.4))  # gleich ist er fällig
		t_hp[idx] = hp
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
	t_state[idx] = 1
	t_hp[idx] = 0.0
	_remove_body(idx)
	if welt3:
		welt3.baum_faellt(idx)
	if holz2:
		holz2.baum_faellt(idx)
	_set_tree_visual(idx)
	if local_player and local_player.global_position.distance_to(tree_pos(idx)) < 10.0:
		tut_flags["felled"] = true
	var r := tree_r(idx)
	var h := tree_h(idx)
	var tp := tree_pos(idx)
	if local_player == null or local_player.global_position.distance_to(tp) > vis_r:
		return
	if local_player.global_position.distance_to(tp) < 30.0:  # v18: TIMBER!-Ruf + Knarzen
		float_text(tp + Vector3(0, h * 0.7, 0), ["TIMBER!", "BAUM FAELLT!", "ACHTUNG!", "TIMBEEER!"][randi() % 4], Color(1, 0.75, 0.25), 72)
		play_sfx("creak", tp + Vector3(0, h * 0.5, 0), -4.0, randf_range(0.85, 1.15))
	var cols := _tree_colors(idx)
	var faller := Node3D.new()  # fallende Kopie, der echte Baum ist jetzt ein Stumpf
	faller.position = tp
	add_child(faller)
	var tr := MeshInstance3D.new()
	tr.mesh = trunk_mesh
	tr.material_override = vc_mat.duplicate()
	tr.material_override.albedo_color = cols[0]
	tr.scale = Vector3(r, h, r)
	tr.position.y = h / 2.0
	faller.add_child(tr)
	var cr := MeshInstance3D.new()
	cr.mesh = ball_mesh
	cr.material_override = leaf_mat.duplicate()
	cr.material_override.albedo_color = cols[1]
	var c := r * 3.2 + 1.2
	cr.scale = Vector3(c, c * 0.8, c)
	cr.position.y = h
	faller.add_child(cr)
	var axis := Vector3.UP.cross(dir).normalized()
	if axis.length() < 0.5:
		axis = Vector3.RIGHT
	play_sfx("fall", tp, 0.0, 1.3 - 0.1 * t_size[idx])
	var giant := is_giant(idx)
	if giant and local_player.global_position.distance_to(tp) < 35.0:
		_slowmo_cam()
	var tw := create_tween()
	tw.tween_method(func(v: float): faller.basis = Basis(axis, v * PI / 2.0), 0.0, 1.0, fall_time(idx)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_EXPO if giant else Tween.TRANS_QUAD)
	tw.tween_callback(func():
		_shake_near(tp + dir * h * 0.6, 0.35 + 0.15 * t_size[idx], 25.0)
		chips(tp + dir * h * 0.6, cols[1], 14))
	tw.tween_interval(0.35)
	tw.tween_callback(faller.queue_free)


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
	for i in t_pos.size():
		if t_state[i] != 0:
			ids.append(i)
			st.append(t_state[i])
		elif t_hp[i] < tree_max_hp(i) - 0.01:
			dids.append(i)
			dhp.append(t_hp[i])
	sync_forest.rpc_id(to, ids, st, dids, dhp)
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
		mi.mesh = item_mesh
		mi.material_override = item_mats[type]
		pos.y = 0.4
		if type in ["pilz", "goldpilz"]:  # v24: echte Pilze (art/welt.py)
			mi.mesh = glb_mesh("res://models/welt.glb", "Pilz" if type == "pilz" else "Goldpilz")
			mi.material_override = null
			mi.scale = Vector3.ONE * 1.6
			pos.y = 0.0
		if type == "melone":
			mi.scale = Vector3(1.4, 1.1, 1.1)
		if type in MINE_ITEM_MESH:  # Update 44
			mi.mesh = glb_mesh("res://models/minen.glb", MINE_ITEM_MESH[type])
			mi.material_override = null
			mi.scale = Vector3.ONE * 2.0
			pos.y = 0.05
		if type in INSEL_ITEM_MESH:  # Update 43
			mi.mesh = glb_mesh("res://models/inseln.glb", INSEL_ITEM_MESH[type])
			mi.material_override = null
			mi.scale = Vector3.ONE * 2.0
			pos.y = 0.05
		if type == "obsidian":  # Update 37
			mi.mesh = glb_mesh("res://models/vulkan.glb", "Obsidian")
			mi.material_override = null
			mi.scale = Vector3.ONE * 1.8
			pos.y = 0.05
	mi.position = pos
	add_child(mi)
	drops[id] = {"node": mi, "type": type}
	if type == "holz" and not drops_quiet and DisplayServer.get_name() != "headless":  # v33: Stamm plumpst hin und klappert
		var land := pos
		mi.position = pos + Vector3(0, 1.4, 0)
		var tw := mi.create_tween()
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
		_give(sender, type, 1)
		_tell(sender, "%s eingesammelt! [Tab] Inventar" % ITEMS[type].name)
		book_add("item_" + type)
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
	return int(inv.get(peer, {}).get(item, 0)) + int(prog.get("regal", {}).get(item, 0))


func nimm(peer: int, item: String, n: int) -> void:
	if not inv.has(peer):
		inv[peer] = {}
	var aus_rucksack := mini(n, int(inv[peer].get(item, 0)))
	inv[peer][item] = int(inv[peer].get(item, 0)) - aus_rucksack
	if n > aus_rucksack and prog.has("regal"):
		prog.regal[item] = maxi(0, int(prog.regal.get(item, 0)) - (n - aus_rucksack))
		sync_prog.rpc(prog)


func _give(peer: int, item: String, n: int) -> void:
	if not inv.has(peer):
		inv[peer] = {}
	inv[peer][item] = mini(int(inv[peer].get(item, 0)) + n, 999)
	_send_inv(peer)


func _send_inv(peer: int) -> void:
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
	if menues:
		menues.inv_changed(items)  # Update 65: Neues huepft
	my_inv = items.duplicate()
	for b in buff_left:
		my_buffs[b] = Time.get_ticks_msec() + int(float(buff_left[b]) * 1000.0)


func _srv_buff(peer: int, b: String) -> bool:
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
		_tell(sender, "Lecker! Grillfisch fertig. Essen mit Taste 4.")
		_send_inv(sender)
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
			"melone":
				buffs[sender]["power"] = now + 60.0 * fz
			"banane":
				buffs[sender]["monkey"] = now + 90.0 * fz
			"grillfisch":
				buffs[sender]["sell"] = now + 90.0 * fz
			"keil":  # Update 103: Werkbank-Sachen (Schnitzbank-Projekt: doppelt so lange)
				buffs[sender]["power"] = maxf(float(buffs[sender].get("power", 0.0)), now + 90.0 * fz * werkbank2.dauer_mult())
			"sandale":
				buffs[sender]["speed"] = maxf(float(buffs[sender].get("speed", 0.0)), now + 90.0 * fz * werkbank2.dauer_mult())
			"scheuche":
				buffs[sender]["monkey"] = maxf(float(buffs[sender].get("monkey", 0.0)), now + 150.0 * fz * werkbank2.dauer_mult())
			"messer", "klompen", "kiepe", "hocker":  # C-Liste Handwerk 2: [Buff, Sekunden]
				var wb: Array = werkbank2.WIRKUNG[item]
				buffs[sender][wb[0]] = maxf(float(buffs[sender].get(wb[0], 0.0)), now + float(wb[1]) * fz * werkbank2.dauer_mult())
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
	_send_team(0, "%s hat %d Holz verkauft: +%s Geld" % [p.player_name, n, fmt(earned)])
	saw_fx.rpc(mini(n, 8))


## Alle Verkaufs-Boni eines Spielers (Muehle, Talente, Buffs, Axt, Begleiter). Auch fuer Schubkarre/Turm/Riesenstamm (Update 92).
func sell_mult(sender: int) -> float:
	# Update 114: hier standen nach dem Zusammenführen drei return-Zeilen, nur die erste galt (Klima, Turm und Skulpturen fehlten)
	return mill_mult() * money_mult() * jz_sell() * (1.3 if _srv_buff(sender, "sell") else 1.0) * (1.5 if _srv_buff(sender, "zigarre") else 1.0) * (1.0 + 0.03 * ps(sender, "haendler")) * aexte.geld_mult(sender) * beute.geld_mult(sender) * tiere.geld_mult(sender) * werkbank2.preis_mult() \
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
				_tell(sender, "Die Kettensäge kauft man nicht: bau sie an der Säge-Werkbank im Viertel Handwerk & Wohnen zusammen!")
				return
			price = tool_price()
			what = tool_kauf_name() if tool_schritt(tool_level) == "Neue Axt" else "%s für die Axt" % tool_schritt(tool_level)
		"bag":
			if bag_level >= up_cap():
				_tell(sender, "Der Rucksack ist für diese Zone voll. Die nächste Zone gibt 5 neue Stufen!")
				return
			price = bag_price()
			what = "einen grösseren Rucksack"
		"mill":
			if mill_level >= up_cap():
				_tell(sender, "Die Mühle ist für diese Zone voll. Die nächste Zone gibt 5 neue Stufen!")
				return
			price = mill_price()
			what = "eine schnellere Mühle"
		"zone":
			if unlocked_zone >= MAX_ZONE:
				return
			if lvl_fehlt(unlocked_zone + 1) > 0:  # Update 115
				_tell(sender, "Zone %d braucht Holzfäller-Level %d. Fällt weiter Bäume!" % [unlocked_zone + 1, lvl_fuer_zone(unlocked_zone + 1)])
				return
			if waechter.blockiert(unlocked_zone + 1):  # Update 72
				_tell(sender, "Erst den WAECHTER-BAUM am Weg nach Norden fällen! (Kompass: Wächter)")
				return
			price = zone_kosten(unlocked_zone + 1)
			what = "den Weg in Zone %d (%s)" % [unlocked_zone + 1, ZONES[unlocked_zone + 1].name]
		"magnet":
			if magnet_level >= mini(10, up_cap()):
				return
			price = magnet_price()
			what = "einen stärkeren Holz-Magnet"
		"ab_wirbel", "ab_abprall", "ab_sog":
			if has_gear(kind) or unlocked_zone < int(ABILITIES[kind].zone):
				return
			price = ability_price(kind)
			what = "die Fähigkeit " + ABILITIES[kind].name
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
			price = HAIN_PRICE * geld_s()
			what = "den Ewigen Hain"
		"weapon":
			if weapon_level >= WEAPONS.size() or unlocked_zone < int(WEAPONS[weapon_level].zone):
				return
			price = WEAPONS[weapon_level].price * geld_s()
			what = WEAPONS[weapon_level].name
		"dorf":
			if dorf_lvl() >= DORF.size():
				return
			price = dorf_price()
			what = "%s für die Helfer" % DORF[dorf_lvl()].name
		"basis":
			if base_level >= BASE_LEVELS.size():
				return
			price = BASE_LEVELS[base_level].money * geld_s()
			what = "den Basis-Ausbau zur " + BASE_LEVELS[base_level].name
			if wood_store < int(BASE_LEVELS[base_level].wood):
				_tell(sender, "Zu wenig Holz in der Truhe! Ihr braucht %d." % BASE_LEVELS[base_level].wood)
				return
		_:
			var fb := fab_buy(kind)
			if not fb.is_empty():
				price = fb[0]
				what = fb[1]
			else:
				return  # Update 77: Helfer gibt es nur noch am Helfer-Markt (hmarkt.req_hire)
	if money < price:
		_tell(sender, "Nicht genug Geld! Ihr braucht %s." % fmt(price))
		return
	money -= price
	var alt_dmg := tool_dmg()
	var kurz := kind == "tool" and tool_schritt(tool_level) != "Neue Axt"  # Schleifen / Veredeln: kleine Szene am Schleifstein
	var alt_s := tool_dmg_fuer(sender)
	match kind:
		"tool": tool_level = tool_ziel(tool_level)
		"bag": bag_level += 1
		"mill": mill_level += 1
		"zone": unlocked_zone += 1
		"magnet": magnet_level += 1
		"papagei":
			prog.papagei = papagei_lvl() + 1
			sync_prog.rpc(prog)
		"kapi", "gleiter", "haken", "ab_wirbel", "ab_abprall", "ab_sog":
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
		var tips := {2: "NEU: Holz-Auktion, Glücksrad, Holzmarkt und das Export-Luftschiff!", 3: "NEU: Ewiger Hain, die FABRIK (Weg nach Osten) und die erste Waffe in der Schmiede!", 5: "NEU: Am Ur-Altar könnt ihr eine neue Saison starten (Prestige)!",
			4: "NEU: Die MINE südlich vom Camp ist offen (Kompass: Mine)! Erze abbauen und in der Zwergen-Schmiede verarbeiten.",
			7: "NEU: Mine Etage 2, die Zwergen-Hallen mit der alten Zwergen-Schmiede!", 10: "NEU: Mine Etage 3, die Lava- und Kristallhöhle mit der Gruft der Zwerge!"}
		if tips.has(unlocked_zone):
			notify.rpc(tips[unlocked_zone])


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
	if DisplayServer.get_name() == "headless" or mobile or not cfg.get("hand_anim", true):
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
	var val: float = float(carry_val.get(sender, 0.0)) * mill_mult()
	_set_carry_list(sender, [])
	notify.rpc("Auktion: %s bietet %d Holz an... wer bietet mehr?" % [pname, n])
	var mults := [0.2, 0.5, 0.8, 1.0, 1.3, 1.7, 2.5, 4.0]  # v29: im Schnitt nur noch knapp ueber Saegewerk
	var weights := [10, 15, 20, 20, 15, 10, 7, 3]
	var r := randi() % 100
	var mult := 1.0
	for i in mults.size():
		r -= weights[i]
		if r < 0:
			mult = mults[i]
			break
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
	if money < cost and not gratis:
		_tell(sender, "Nicht genug Geld zum Drehen.")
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
		msg = "Niete! Das Rad hat %s gefressen." % fmt(cost) if not gratis else "Niete beim Gratis-Dreh. Morgen gibt es den nächsten!"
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
		play_sfx("coin", wheel.global_position, 2.0, 1.0))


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
		var g := zone_value(zone) * 30.0 * mill_mult()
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


@rpc("authority", "call_local", "reliable")
func sync_temples(r: PackedByteArray) -> void:
	for i in mini(r.size(), temple_ready.size()):
		set_temple(i, r[i] == 1)


# ---------------------------------------------------------------- Host-Takt: Affen, Fruechte, Speichern

func _server_tick(delta: float) -> void:
	autosave_acc += delta
	if autosave_acc >= AUTOSAVE_SECONDS:
		autosave_acc = 0.0
		save_game()
		notify_local("Automatisch gespeichert.")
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
		for i in monkeys.size():
			_monkey_step(i, 0.05)
	monkey_send_acc += delta
	if monkey_send_acc >= 0.1:
		monkey_send_acc = 0.0
		var pos := PackedVector3Array()
		var st := PackedByteArray()
		for m in monkeys:
			pos.append(m.pos)
			st.append((1 if m.hold else 0) + (2 if m.state == "ko" else 0) + (4 if m.state == "sleep" else 0) + (8 if m.hat else 0))
		sync_monkeys.rpc(pos, st)
		if Engine.get_process_frames() % 30 == 0:
			sync_time.rpc(day_time)


func _monkey_step(i: int, dt: float) -> void:
	if shot_freeze and (i < 3 or i == 7):  # Screenshot: Affen bleiben stehen, animieren aber weiter
		return
	var m: Dictionary = monkeys[i]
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
			if m.cd <= 0.0 and not m.hold:
				var best := 0
				var best_d := 16.0
				for pl in players_node.get_children():
					if int(carry.get(pl.peer_id, 0)) <= 0 or _srv_buff(pl.peer_id, "monkey") or (totems and totems.abwehr(pl.global_position)):  # C7: Abwehr-Totem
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
			if v == null or int(carry.get(m.victim, 0)) <= 0 or _flat(v.global_position).distance_to(m.pos) > 24.0:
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
					m.hat = m.hat or randf() < 0.4  # Update 40: ...und setzt sich manchmal deine Muetze auf
					notify.rpc(("Ein Affe hat %s ein Holz UND die Mütze geklaut! Hau oder schiess ihn!" if m.hat else "Ein Affe hat %s ein Holz geklaut! Hau oder schiess ihn!") % v.player_name)
					monkey_fx.rpc(i, "kicher")
					m.hold = true
					m.state = "flee"
					m.timer = 8.0
					m.flee_from = m.target
		"flee":
			speed = 7.5
			var away: Vector3 = m.pos - m.flee_from
			away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
			m.target = m.pos + away * 5.0
			if m.timer <= 0.0:
				if m.hold:
					m.hold = false
					_server_spawn_drop(m.pos, "holz", m.stolen, m.get("stolen_zone", 0))
				m.state = "wander"
				m.cd = 8.0 if kg_gunst() > 0 else 5.0  # ohne Tribut klauen sie oefter
	var to: Vector3 = m.target - m.pos
	if to.length() > 0.05:
		var alt: Vector3 = m.pos
		m.pos = lplan.affe(m, speed * dt, dt)
		to = m.pos - alt  # schaut dahin, wo er wirklich läuft
	var bb := _zone_band(m.zone)
	var mq := _dist_c(m.pos)
	if mq < bb.x or mq > bb.y:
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
	if p == null or m.state == "ko":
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
		m.hat = false
		_server_spawn_drop(m.pos + Vector3(1, 0, 0), "gold" if randf() < (0.1 if kg_gunst() >= 3 else 0.05) else "banane", 0)
		if m.gold:  # Update 40: Goldaffe laesst Muenzen regnen
			var gb := zone_value(m.zone) * 8.0 * mill_mult()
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
	if from.distance_to(to) > 60.0 or weapon < 0 or weapon >= WEAPONS.size():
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


func save_game() -> void:
	if multiplayer.multiplayer_peer == null or not multiplayer.is_server():
		return
	var named_inv: Dictionary = Engine.get_meta("saved_inv", {}).duplicate()
	for peer in inv:
		named_inv[_pname(peer)] = inv[peer]
	var felled := PackedInt32Array()  # gefaellte Baeume bleiben weg (ausser im Hain)
	for i in t_pos.size():
		if t_state[i] == 1 and t_zone[i] != 0 and t_zone[i] <= MAX_ZONE:
			felled.append(i)
	var data := {"version": 4, "map": 2, "money": money, "tool": tool_level, "bag": bag_level, "mill": mill_level,
		"zone": unlocked_zone, "magnet": magnet_level, "hain": hain_open, "won": won, "weapon": weapon_level, "stats": stats, "inv": named_inv,
		"helpers": helpers, "time": Time.get_unix_time_from_system(), "trees": t_pos.size(),
		"felled": Marshalls.raw_to_base64(felled.to_byte_array()) if not felled.is_empty() else "",
		"wood": wood_store, "base": base_level, "trophies": trophies, "stations": _stations_data(), "pieces": _pieces_data(),
		"fab_open": fab_open, "fab_lvl": fab_lvl, "fab_helper": fab_helper, "fab_power": fab_power, "fab_lager": fab_lager, "market": market,
		"blades": blades, "talents": talents, "season": season, "season_earned": season_earned, "prog": prog}
	var tmp := save_path + ".tmp"  # erst Zwischendatei, dann umbenennen: Spielstand geht nie kaputt
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		notify_local("Speichern fehlgeschlagen!")
		return
	f.store_string(JSON.stringify(data))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(save_path))
	if komfort and in_game:
		komfort.gespeichert.rpc()  # Update 70: kleine Speicher-Anzeige


func load_game() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(data) != TYPE_DICTIONARY:
		notify_local("Spielstand war beschädigt, starte neu.")
		return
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
		for k in data.prog:  # v19-Fix: auch Level, Upgrades, Lieblingsaxt usw. laden (vorher gingen sie verloren)
			if not prog.has(k) or typeof(data.prog[k]) == typeof(prog[k]):
				prog[k] = data.prog[k]
	if old_map:
		_migrate_zones_49()
	if typeof(data.get("stations")) == TYPE_DICTIONARY:
		var sd: Dictionary = data.stations
		# Update 87: die Schreinerei zieht in die Handwerker-Gasse, wenn sie noch am alten Standard-Platz stand
		if sd.has("schreinerei") and typeof(sd.schreinerei) == TYPE_ARRAY and sd.schreinerei.size() >= 2 and int(sd.schreinerei[0]) == 29 and int(sd.schreinerei[1]) == 263:
			sd.erase("schreinerei")
		sync_stations(sd)
	if typeof(data.get("pieces")) == TYPE_ARRAY:
		sync_pieces(data.pieces)
	if umgebaut:
		lplan.nach_umbau()
	if typeof(data.get("fab_lvl")) == TYPE_ARRAY:
		sync_fab({"open": bool(data.get("fab_open", false)), "lvl": data.fab_lvl, "helper": data.get("fab_helper", fab_helper), "power": data.get("fab_power", 0), "lager": data.get("fab_lager", 0)})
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
	if typeof(data.get("inv")) == TYPE_DICTIONARY:
		Engine.set_meta("saved_inv", data.inv)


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
	var saved: Dictionary = Engine.get_meta("saved_inv", {})
	if saved.has(pname) and typeof(saved[pname]) == TYPE_DICTIONARY and not inv.has(peer):
		inv[peer] = {}
		for k in saved[pname]:
			if ITEMS.has(k):
				inv[peer][k] = int(saved[pname][k])
		saved.erase(pname)
		_send_inv(peer)


# ---------------------------------------------------------------- Auto-Update

var update_neu := 0      # Update 88: bekannte neueste Version (0 = keine bekannt)
var update_url := ""
var update_laeuft := false


## Update 88 (Adrian: "nen Update knopf im Spiel das ich das Spiel nicht immer erst schließen muss"):
## im Menue wird wie bisher sofort geladen; im Spiel wird alle 5 Minuten nachgeschaut und im Esc-Menue
## steht dann "Jetzt updaten". Der Knopf speichert, laedt und startet das Spiel neu.
func _check_update(sofort := true) -> void:
	if mobile:
		return  # Handy-APK hat eigene Texturen, das PC-Update passt nicht
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 8.0
	var api := OS.get_environment("DS_UPDATE_API") if OS.has_environment("DS_UPDATE_API") else UPDATE_API  # nur zum Testen
	if http.request(api + "?t=%d" % Time.get_unix_time_from_system()) != OK:
		http.queue_free()
		return
	var res: Array = await http.request_completed
	http.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		return  # offline oder kein Update-Server: einfach weiterspielen
	var data = JSON.parse_string(res[3].get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY:
		return
	var latest := int(data.get("version", 0))
	var url := str(data.get("pck", ""))
	if latest <= VERSION or not (url.begins_with("https://raw.githubusercontent.com/") or OS.has_environment("DS_UPDATE_API")):
		return
	var neu := latest > update_neu
	update_neu = latest
	update_url = url
	if sofort:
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
	update_laeuft = true
	var latest := update_neu
	if in_game and multiplayer.is_server():
		save_game()
	_upd_status("Lade Update %d..." % latest)
	var dl := HTTPRequest.new()
	add_child(dl)
	dl.download_file = "user://update.tmp"
	dl.timeout = 120.0
	if dl.request(update_url) != OK:
		dl.queue_free()
		update_laeuft = false
		return
	var res: Array = await dl.request_completed
	dl.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		_upd_status("Update konnte nicht geladen werden. Du spielst Version %d." % VERSION)
		update_laeuft = false
		return
	Engine.set_meta("menu_msg", "Update %d ist drin!" % latest)
	var dir := ProjectSettings.globalize_path("user://")
	DirAccess.remove_absolute(dir + "update.pck")
	if DirAccess.rename_absolute(dir + "update.tmp", dir + "update.pck") == OK:
		_store_text("user://update_version.txt", str(latest))
		_upd_status("Update auf Version %d geladen! Spiel startet neu..." % latest)
		await get_tree().create_timer(1.5).timeout
		OS.create_process(OS.get_executable_path(), [])
		get_tree().quit()
		return
	# Windows sperrt die gerade geladene update.pck: erst nach dem Beenden ersetzen.
	# Neue .exe (boot.gd) macht das beim Start, alte .exe bekommt dafuer ein kleines cmd-Skript.
	_store_text("user://update_pending.txt", str(latest))
	if OS.get_name() != "Windows":
		_upd_status("Update auf Version %d geladen. Bitte das Spiel neu starten." % latest)
		return
	var w := dir.replace("/", "\\")
	var cmd := 'ping -n 3 127.0.0.1 >nul & move /y "%supdate.tmp" "%supdate.pck" >nul && (echo %d)>"%supdate_version.txt" & del "%supdate_pending.txt" & start "" "%s"' % [
		w, w, latest, w, w, OS.get_executable_path().replace("/", "\\")]
	_upd_status("Update auf Version %d geladen! Spiel startet neu..." % latest)
	await get_tree().create_timer(1.5).timeout
	OS.create_process("cmd.exe", ["/c", cmd])
	get_tree().quit()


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
	{"name": "Blumenkuebel", "cost": 3, "lvl": 1, "r": 0.6},
	{"name": "Steinwand", "cost": 15, "lvl": 2, "r": 2.0},
	{"name": "Wachturm", "cost": 40, "lvl": 2, "r": 2.0},
	{"name": "Fahne", "cost": 12, "lvl": 2, "r": 0.5},
	{"name": "Brunnen", "cost": 60, "lvl": 3, "r": 1.8},
	{"name": "Baumhaus", "cost": 120, "lvl": 3, "r": 2.6},
	{"name": "Gold-Statue", "cost": 250, "lvl": 3, "r": 1.0},
	{"name": "Holzlager", "cost": 8, "lvl": 1, "r": 2.0},
	# v20: Blender-Modelle (art/basis.py, art/schreinerei.py)
	{"name": "Laterne", "cost": 4, "lvl": 1, "r": 0.5, "m": "Laterne"},
	{"name": "Gemuesebeet", "cost": 12, "lvl": 1, "r": 1.6, "m": "Beet", "info": "[E] ernten: alle 4 Minuten Obst"},
	{"name": "Ausguck", "cost": 50, "lvl": 2, "r": 2.0, "m": "Ausguck", "info": "[E] hochklettern"},
	{"name": "Aquarium", "cost": 30, "lvl": 2, "r": 1.3, "m": "Aquarium"},
	{"name": "Bruecke", "cost": 15, "lvl": 2, "r": 3.0, "m": "Bruecke"},
	{"name": "Stuhl", "cost": 3, "lvl": 1, "r": 0.6, "m": "Stuhl", "f": "moebel"},
	{"name": "Schrank", "cost": 6, "lvl": 1, "r": 0.8, "m": "Schrank", "f": "moebel"},
	{"name": "Schaukelpferd", "cost": 8, "lvl": 2, "r": 0.9, "m": "Pferd", "f": "moebel"},
	{"name": "Holz-Thron", "cost": 60, "lvl": 3, "r": 1.0, "m": "Thron", "f": "moebel"},
	{"name": "Riesenbaum-Lager", "cost": 150, "lvl": 4, "r": 3.8, "m": "Riesenlager", "info": "Lager für 250 Stämme"},
	{"name": "Taverne", "cost": 300, "lvl": 4, "r": 4.6, "m": "Taverne", "info": "+5 % Geld fürs Team"},
	# Update 34 "Groesseres Camp" (art/camp2.py)
	{"name": "Tor", "cost": 6, "lvl": 1, "r": 2.0, "m": "Tor", "f": "camp2", "info": "Geht von allein auf, wenn jemand kommt"},
	{"name": "Waescheleine", "cost": 3, "lvl": 1, "r": 1.6, "m": "Leine", "f": "camp2"},
	{"name": "Lichterkette", "cost": 4, "lvl": 1, "r": 1.6, "m": "Kette", "f": "camp2", "info": "Leuchtet nachts bunt"},
	{"name": "Werkzeugwand", "cost": 5, "lvl": 1, "r": 1.4, "m": "Werkzeugwand", "f": "camp2"},
	{"name": "Essensglocke", "cost": 8, "lvl": 1, "r": 1.0, "m": "Glockengestell", "f": "camp2", "info": "[E] läuten: ruft alle ins Camp"},
	{"name": "Briefkasten", "cost": 4, "lvl": 1, "r": 0.6, "m": "Briefkasten", "f": "camp2", "info": "[E] Post lesen"},
	{"name": "Baumhaus-Etage", "cost": 30, "lvl": 2, "r": 2.4, "m": "Etage", "f": "camp2", "info": "Plattform mit Treppe, man kann hoch"},
	{"name": "Zaehler-Schild", "cost": 5, "lvl": 1, "r": 1.3, "m": "Zaehler", "f": "camp2", "info": "Zeigt, was euer Team geschafft hat"},
	{"name": "Kerbenpfosten", "cost": 2, "lvl": 1, "r": 0.5, "m": "Pfosten", "f": "camp2", "info": "Eine Kerbe pro 100 Bäume"},
	{"name": "Katzenkorb", "cost": 6, "lvl": 1, "r": 0.8, "m": "Korb", "f": "camp2", "info": "Mit Camp-Katze. [E] streicheln"},
	# Update 59 "Werkstatt & freies Bauen" (art/werkstatt.py, Logik in werkstatt.gd). "geld" = Deko-Shop, kostet Geld statt Holz
	{"name": "Treppe", "cost": 10, "lvl": 1, "r": 2.0, "m": "Treppe", "f": "werkstatt", "info": "Hoch auf Wände und Plattformen"},
	{"name": "Steg", "cost": 8, "lvl": 1, "r": 2.0, "m": "Steg", "f": "werkstatt", "info": "Holzsteg auf Pfählen, auch übers Wasser"},
	{"name": "Plattform", "cost": 20, "lvl": 1, "r": 2.0, "m": "Plattform", "f": "werkstatt", "info": "Zweiter Stock! Leiter vorne, oben weiterbauen"},
	{"name": "Gluehwuermchen-Laterne", "cost": 6, "lvl": 1, "r": 0.6, "m": "GLaterne", "f": "werkstatt", "info": "Nachts schwirren Glühwürmchen drum herum"},
	{"name": "Haengematte", "cost": 12, "lvl": 1, "r": 1.8, "m": "Haengematte", "f": "werkstatt", "info": "[E] ausruhen: +10 % Schaden (3 min)"},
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
const MAIN_RACK_CAP := 40 # das Holzlager im Lager
const BASE_LEVELS := [
	{"name": "Huette", "radius": 70.0, "bonus": 0.0, "wood": 0, "money": 0.0},
	{"name": "Festung", "radius": 90.0, "bonus": 0.10, "wood": 150, "money": 20000.0},
	{"name": "Baumhaus-Stadt", "radius": 115.0, "bonus": 0.25, "wood": 600, "money": 2000000.0},
	{"name": "Dschungel-Dorf", "radius": 145.0, "bonus": 0.40, "wood": 2000, "money": 2.0e8},
	{"name": "Holzfaeller-Metropole", "radius": 180.0, "bonus": 0.60, "wood": 6000, "money": 2.0e10},
]
const CRAFTS := {"keil": 4, "sandale": 4, "scheuche": 6, "messer": 5, "klompen": 8, "kiepe": 12, "hocker": 10}  # Update 103 + C-Liste Handwerk 2 (werkbank2.gd)
const MAX_PIECES := 1000

var station_pos := {}
var station_rot := {}
var station_nodes := {}
var pieces := {}            # id -> {type, pos, rot, node}
var next_piece := 1
var piece_root: Node3D
var wood_store := 0         # Holz in der Holzlager (1 Stamm = 1 Holz)
var base_level := 1
var trophies: Array = []    # Boss-Nummern der gefaellten Bossbaeume
var trophy_root: Node3D
var build_mode := false
var build_sel := 0
var build_rot := 0.0
var build_ghost: Node3D
var build_ghost_key := ""
var build_pos := Vector3.ZERO
var build_ok := false
var moving_station := ""
var ghost_mats := []


func base_bonus() -> float:
	return BASE_LEVELS[base_level - 1].bonus + trophies.size() * 0.05 + (0.05 if _has_piece(TAVERNE_T) else 0.0) + (funktionen.bonus() if funktionen else 0.0)  # Update 125: Museum


func _piece_body(n: Node3D, size: Vector3, pos: Vector3, c: Color, collide: bool) -> Node3D:
	return _box(size, pos, c, n, collide)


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
		8:  # Blumenkuebel
			_mesh(_cyl(0.5, 0.38, 0.6, 12), Vector3(0, 0.3, 0), Color(0.75, 0.4, 0.25), n)
			var fc := [Color(1, 0.3, 0.5), Color(1, 0.85, 0.2), Color(0.6, 0.4, 1), Color(1, 1, 1)]
			for i in 5:
				var a := TAU * i / 5.0
				_mesh(_sphere(0.14), Vector3(cos(a) * 0.25, 0.75 + (i % 2) * 0.1, sin(a) * 0.25), fc[i % fc.size()], n)
			_mesh(_sphere(0.3, 0.5), Vector3(0, 0.62, 0), Color(0.25, 0.6, 0.25), n)
			if collide:
				_box(Vector3(0.9, 0.7, 0.9), Vector3(0, 0.35, 0), Color(0, 0, 0, 0), n, true).get_child(1).visible = false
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
			for p in parts:
				if p is MeshInstance3D:
					_glow(p, Color(1, 0.7, 0.1), 0.8)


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


func can_place(type: int, p: Vector3) -> String:
	if type < 0 or type >= PIECES.size():
		return "?"
	if PIECES[type].lvl > base_level:
		return "Braucht Basis-Stufe %s" % BASE_LEVELS[PIECES[type].lvl - 1].name
	if _dist_c(p) > BASE_LEVELS[base_level - 1].radius and not (foerder and foerder.draussen_ok(type, p)):  # Update 93: Trichter an Waldwegen
		return "Zu weit weg vom Camp (Basis ausbauen = mehr Platz)"
	for k in station_pos:
		if p.y < 2.5 and _flat(p).distance_to(_flat(station_pos[k])) < 4.0 + PIECES[type].r:
			return "Zu nah an einem Gebäude"
	if p.y < 2.5 and LP.auf_strasse(p, PIECES[type].r * 0.3):  # Update 132
		return "Da ist die Straße"
	var fl := lplan.flaeche(p, "", 0.0) if p.y < 2.5 else ""
	if fl != "":
		return "Der Platz gehört zu: " + str(LP.PLAN[fl][5])
	if p.y < 6.0 and _tree_near(p, PIECES[type].r * 0.8):
		return "Da steht ein Baum"
	if pieces.size() >= MAX_PIECES:
		return "Maximal %d Bauteile" % MAX_PIECES
	return ""


func can_move_station(k: String, p: Vector3) -> String:
	if not station_pos.has(k):
		return "?"
	if _dist_c(p) > BASE_LEVELS[base_level - 1].radius and not (viertel and viertel.drin(p)):  # Update 109: oder im Holzfäller-Viertel
		return "Gebäude müssen im Camp bleiben"
	for o in station_pos:
		if o != k and _flat(p).distance_to(_flat(station_pos[o])) < 8.0:
			return "Zu nah an " + BUILDINGS[o].name
	if _tree_near(p, 4.0):
		return "Da steht ein Baum"
	return ""


@rpc("any_peer", "call_local", "reliable")
func req_place(type: int, pos: Vector3, rot: float) -> void:
	if not multiplayer.is_server():
		return
	var sender := _sender()
	var why := can_place(type, pos)
	if why != "":
		_tell(sender, why)
		return
	if welt6 and welt6.bau.baustelle(sender, type, pos, rot):  # Update 115: Holzbau wird erst eine Baustelle
		return
	var cost: int = PIECES[type].cost
	if wood_store < cost:
		_tell(sender, "Zu wenig Holz in der Holzlager! %s kostet %d Holz (ihr habt %d)." % [PIECES[type].name, cost, wood_store])
		return
	var geld: float = PIECES[type].get("geld", 0.0) * geld_s()  # Update 59: Deko-Shop
	if money < geld:
		_tell(sender, "%s kostet %s Geld." % [PIECES[type].name, fmt(geld)])
		return
	money -= geld
	wood_store -= cost
	add_piece.rpc(next_piece, type, Vector3(roundf(pos.x * 2.0) / 2.0, clampf(snappedf(pos.y, 0.05), 0.0, 40.0), roundf(pos.z * 2.0) / 2.0), snappedf(rot, PI / 4.0))
	next_piece += 1
	_send_team(0, "")


@rpc("authority", "call_local", "reliable")
func add_piece(id: int, type: int, pos: Vector3, rot: float) -> void:
	if pieces.has(id) or type < 0 or type >= PIECES.size():
		return
	var n := _new_piece_node(type, pos, rot, true)
	for c in n.get_children():
		if c is StaticBody3D:
			c.set_meta("piece_id", id)
	piece_root.add_child(n)
	pieces[id] = {"type": type, "pos": n.position, "rot": rot, "node": n}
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
			add_piece(int(d[0]), int(d[1]), Vector3(float(d[2]), float(d[5]) if d.size() > 5 else 0.0, float(d[3])), float(d[4]))


func _pieces_data() -> Array:
	var out := []
	for id in pieces:
		var p: Dictionary = pieces[id]
		out.append([id, p.type, p.pos.x, p.pos.z, p.rot, snappedf(p.pos.y, 0.01)])
	return out


@rpc("any_peer", "call_local", "reliable")
func req_move_station(k: String, pos: Vector3, rot: float) -> void:
	if not multiplayer.is_server():
		return
	var why := can_move_station(k, pos)
	if why != "":
		_tell(_sender(), why)
		return
	set_station.rpc(k, Vector3(roundf(pos.x), 0, roundf(pos.z)), snappedf(rot, PI / 4.0))


@rpc("authority", "call_local", "reliable")
func set_station(k: String, pos: Vector3, rot: float) -> void:
	if not station_pos.has(k):
		return
	station_pos[k] = pos
	station_rot[k] = rot
	var n: Node3D = station_nodes.get(k)
	if n:
		var tw := create_tween()  # kleiner Hops beim Umstellen
		n.position = pos + Vector3(0, 2, 0)
		n.rotation.y = rot
		tw.tween_property(n, "position", pos, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		chips(pos + Vector3(0, 0.5, 0), Color(0.6, 0.5, 0.35), 18)
		play_sfx("fall", pos, -10.0, 1.8)
	if umzug:
		umzug.nachziehen(k)  # Update 109: Wege, Deko, Holzhof, Regal ... ziehen mit


@rpc("authority", "call_local", "reliable")
func sync_stations(d: Dictionary) -> void:
	for k in d:
		if station_pos.has(k) and typeof(d[k]) == TYPE_ARRAY and d[k].size() >= 3:
			station_pos[k] = Vector3(float(d[k][0]), 0, float(d[k][1]))
			station_rot[k] = float(d[k][2])
			if station_nodes.has(k):
				station_nodes[k].position = station_pos[k]
				station_nodes[k].rotation.y = station_rot[k]
	if stationen:
		stationen.neu_platzieren.call_deferred()  # Update 95: Brett sucht nach dem Umstellen wieder eine freie Seite
	if umzug and in_game:
		umzug.nachziehen("")  # Update 109: Holzhof, Regal, eigene Bäume, Wege folgen den geladenen Plätzen


func _stations_data() -> Dictionary:
	var d := {}
	for k in station_pos:
		d[k] = [station_pos[k].x, station_pos[k].z, station_rot.get(k, 0.0)]
	return d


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
		_tell(sender, "Alle Holzlager sind voll (%d / %d). Bau mit [B] ein neues Holzlager!" % [wood_store, wood_cap()])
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
		_tell(sender, "Zu wenig Holz in der Truhe.")
		return
	wood_store -= CRAFTS[item]
	_give(sender, item, 1)
	_send_team(0, "")


func _update_trophies() -> void:
	if trophy_root == null:
		return
	for c in trophy_root.get_children():
		c.queue_free()
	for i in mini(trophies.size(), 10):
		var b: int = clampi(int(trophies[i]), 0, BOSSES.size() - 1)
		var t := Node3D.new()
		t.position = Vector3(-2.4 + (i % 5) * 1.2, 1.05, -0.45 + (i / 5) * 0.9)
		trophy_root.add_child(t)
		# Update 88 (Adrian: "trophäen von den bössen schöner ... ne kleine Version von den bäumen, sind grade nur bälle"):
		# Mini-Bossbaum in seinen echten Farben, mit Gesicht, auf einem Holzsockel mit Goldrand
		_box(Vector3(0.62, 0.16, 0.62), Vector3(0, 0.08, 0), Color(0.42, 0.26, 0.13), t, false)
		_box(Vector3(0.66, 0.04, 0.66), Vector3(0, 0.17, 0), Color(1, 0.78, 0.2), t, false)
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
		st.get_node("lbl").text = "TROPHÄEN\n%d Boss-Bäume: +%d%% Geld" % [trophies.size(), trophies.size() * 5]


func _update_base_visuals() -> void:
	var st: Node3D = station_nodes.get("werkbank")
	if st and st.has_node("lbl"):
		st.get_node("lbl").text = "WERKBANK  (Basis: %s)\nSchau auf die Bank" % BASE_LEVELS[base_level - 1].name
	_fill_racks()


# ---------------------------------------------------------------- Bau-Modus (lokal)

func toggle_build() -> void:
	build_mode = not build_mode
	moving_station = ""
	if foerder and not build_mode:
		foerder.bau_ende()
	if build_mode:
		open_overlay("")
		notify_local("BAU-MODUS: Holz kommt aus der Holzlager. [B] beendet.")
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
	if key.begins_with("st:") and umzug:
		build_ghost = umzug.geist(key.substr(3))  # Update 109: echte Form der Station
	elif key.begins_with("st:"):
		build_ghost = Node3D.new()
		_box(Vector3(7, 0.3, 7), Vector3(0, 0.15, 0), Color.WHITE, build_ghost, false)
		_box(Vector3(0.6, 2.5, 0.6), Vector3(0, 1.25, 0), Color.WHITE, build_ghost, false)
		_box(Vector3(0.5, 0.5, 2.0), Vector3(0, 0.6, -2.5), Color.WHITE, build_ghost, false)  # Pfeil nach vorne
	else:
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
	if not build_mode or local_player == null or not is_instance_valid(local_player):
		_set_ghost("")
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c := get_viewport().get_visible_rect().size / 2.0
	var o := cam.project_ray_origin(c)
	var d := cam.project_ray_normal(c)
	var pp := _flat(local_player.global_position)
	var p := pp + _flat(d).normalized() * 8.0
	if d.y < -0.05:
		p = _flat(o + d * (-o.y / d.y))
	if p.distance_to(pp) > 16.0:
		p = pp + (p - pp).normalized() * 16.0
	p = Vector3(roundf(p.x * 2.0) / 2.0, 0, roundf(p.z * 2.0) / 2.0)
	p = werkstatt.stack(o, d, p) if werkstatt else p  # Update 59: auf Boeden, Waenden, Plattformen weiterbauen
	build_pos = p
	var why := ""
	if moving_station != "":
		_set_ghost("st:" + moving_station)
		why = can_move_station(moving_station, p)
		if why == "" and umzug:
			why = umzug.frei(moving_station, p, build_rot)
	else:
		var avail := _avail_pieces()
		build_sel = clampi(build_sel, 0, avail.size() - 1)
		_set_ghost(str(avail[build_sel]))
		if foerder and foerder.ist_band(avail[build_sel]):  # Update 93: Fließband ziehen
			why = foerder.bau_tick(p)
		else:
			if foerder:
				foerder.bau_ende()
			why = can_place(avail[build_sel], p)
		if why == "" and wood_store < int(PIECES[avail[build_sel]].cost):
			why = "Zu wenig Holz in der Truhe"
		if why == "" and money < float(PIECES[avail[build_sel]].get("geld", 0.0)) * geld_s():
			why = "Zu wenig Geld (Deko-Shop)"
	build_ok = why == ""
	build_ghost.position = p
	build_ghost.rotation.y = build_rot
	_paint_ghost(build_ghost, _ghost_mat(build_ok))
	aim_text = "" if build_ok else why


func _avail_pieces() -> Array:
	var out := []
	for i in PIECES.size():
		if PIECES[i].lvl <= base_level:
			out.append(i)
	return out


func _build_input(event: InputEvent) -> bool:
	if not build_mode or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return false
	if event is InputEventMouseButton and event.pressed:
		var avail := _avail_pieces()
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				build_sel = (build_sel + avail.size() - 1) % avail.size()
				return true
			MOUSE_BUTTON_WHEEL_DOWN:
				build_sel = (build_sel + 1) % avail.size()
				return true
			MOUSE_BUTTON_LEFT:
				if not build_ok:
					play_sfx("pop", null, -4.0, 0.5)
				elif moving_station != "":
					req_move_station.rpc_id(1, moving_station, build_pos, build_rot)
					moving_station = ""
					build_rot = 0.0
					if umzug:
						umzug.fertig()
				elif foerder and foerder.ist_band(avail[build_sel]):
					foerder.bau_klick(build_pos)
				else:
					req_place.rpc_id(1, avail[build_sel], build_pos, build_rot)
					local_player.hammer_t = 0.35  # Update 59: Hammerschlag
					play_sfx("klack", build_pos, -2.0, randf_range(0.9, 1.1))
				return true
			MOUSE_BUTTON_RIGHT:
				if moving_station != "":
					moving_station = ""
					if umzug:
						umzug.fertig()
					return true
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
		if event.physical_keycode == KEY_G:
			if moving_station != "":
				moving_station = ""
			else:
				var best := ""
				var bd := 7.0
				for k in station_pos:
					var dd := build_pos.distance_to(_flat(station_pos[k]))
					if dd < bd:
						bd = dd
						best = k
				if best == "":
					notify_local("Zeig mit dem Bau-Cursor auf ein Gebäude und drücke [G].")
				else:
					moving_station = best
					build_rot = station_rot.get(best, 0.0)
					notify_local("%s verschieben: Linksklick = hier abstellen, [R] drehen, Rechtsklick = abbrechen" % BUILDINGS[best].name)
			return true
	return false


func build_hint() -> String:
	if moving_station != "":
		return "%s verschieben   [Linksklick] abstellen   [R] drehen   [Rechtsklick] abbrechen" % BUILDINGS[moving_station].name
	var avail := _avail_pieces()
	var t: int = avail[clampi(build_sel, 0, avail.size() - 1)]
	return "BAUEN  ·  Holz im Lager: %s\n[Mausrad] Teil wählen   [R] drehen   [Linksklick] bauen   [Rechtsklick] abreissen   [G] Gebäude verschieben   [B] fertig" % fmt(wood_store) if t >= 0 else ""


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
	{"key": "saege", "name": "Bandsaege", "desc": "1 Stamm -> 2 Bretter + Sägespäne", "rate": 1.0, "price": 4000.0},
	{"key": "recycler", "name": "Recycler", "desc": "3 Sägespäne -> 1 Pellet (Ofen-Brennstoff)", "rate": 1.2, "price": 3000.0},
	{"key": "ofen", "name": "Trocken-Ofen", "desc": "Brett -> Trockenbrett (x1.35 Wert). Ohne Pellets nur 25 % Tempo", "rate": 1.6, "price": 7000.0},
	{"key": "schreiner", "name": "Schreinerei", "desc": "3 Trockenbretter -> 1 Möbelstück (x1.8 Wert)", "rate": 0.45, "price": 15000.0},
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
	return 8000.0 * pow(3.0, fab_lager) * geld_s()


func machine_price(i: int) -> float:
	return MACHINES[i].price * pow(2.3, fab_lvl[i]) * geld_s()


func machine_speed(i: int) -> float:
	if fab_lvl[i] <= 0:
		return 0.0
	return MACHINES[i].rate * pow(1.35, fab_lvl[i] - 1) * POWER[fab_power].mult * (1.0 + base_bonus() * 0.5)


func fab_helper_price(i: int) -> float:
	return MACHINES[i].price * 4.0 * geld_s()


func market_f(z: int) -> float:
	return (market[z] if z > 0 and z < market.size() else 1.0) * (kurs.tages_f(z) if kurs else 1.0)  # Update 110: Tagesangebot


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
	if market[best] > 1.25:
		notify.rpc("Holzmarkt: %s ist gerade heiss begehrt (x%.2f)!" % [ZONES[best].wood, market[best]])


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
	for l in lst.slice(0, 5):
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
	if not mobile:  # Grafik: Dach mit Oberlichtern (am Handy von oben weg, sonst sieht man die Maschinen nicht)
		_part(fab_root, glb_mesh("res://models/fabrik.glb", "HalleDach"), null, Vector3.ZERO)
	fab_fence = Node3D.new()
	fab_root.add_child(fab_fence)
	var h := FAB_HALF + 1.0
	for side in [[Vector3(-0.1, 0, -h), Vector3(h * 2 - 0.2, 1.4, 0.4)], [Vector3(-0.1, 0, h), Vector3(h * 2 - 0.2, 1.4, 0.4)], [Vector3(h, 0, 0), Vector3(0.4, 1.4, h * 2)]]:  # Update 109
		_box(side[1], side[0] + Vector3(0, 0.7, 0), Color(0.45, 0.45, 0.5), fab_fence)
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
		var belt := _box(Vector3(1.0, 0.25, a.distance_to(b)), (a + b) / 2.0 + Vector3(0, 0.55, 0), Color(0.15, 0.15, 0.18), fab_root, false)
		belt.rotation.y = atan2(b.x - a.x, b.z - a.z)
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
		_box(Vector3(3, 0.15, 3), Vector3(0, 0.1, 0), Color(0.75, 0.7, 0.4), n, false)
		_label("BAUPLATZ\n%s" % MACHINES[i].name, Vector3(0, 2.2, 0), n, 56)
		return
	var lv: int = fab_lvl[i]
	match i:
		0:  # Bandsaege
			_box(Vector3(3, 1.4, 2.2), Vector3(0, 0.7, 0), Color(0.85, 0.55, 0.2), n)
			var blade := _mesh(_cyl(1.0, 1.0, 0.08, 20), Vector3(0, 1.9, 0), Color(0.85, 0.85, 0.9), n)
			blade.rotation.x = PI / 2
			blade.set_meta("spin", Vector3(0, 0, 14))
			_dress(n, "M0", [blade], "res://models/fabrik.glb")
		1:  # Recycler
			_box(Vector3(2.4, 1.6, 2.4), Vector3(0, 0.8, 0), Color(0.3, 0.65, 0.35), n)
			var drum := _mesh(_cyl(0.7, 0.7, 2.6, 14), Vector3(0, 2.0, 0), Color(0.6, 0.6, 0.65), n)
			drum.rotation.z = PI / 2
			drum.set_meta("spin", Vector3(5, 0, 0))
			_dress(n, "M1", [drum], "res://models/fabrik.glb")
		2:  # Ofen
			_box(Vector3(3, 2.4, 2.6), Vector3(0, 1.2, 0), Color(0.65, 0.3, 0.22), n)
			var fire := _mesh(_sphere(0.55), Vector3(0, 1.0, 1.25), Color(1, 0.5, 0.1), n)
			_glow(fire, Color(1, 0.4, 0.05), 4.0)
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
			var coin := _mesh(_cyl(0.5, 0.5, 0.15, 16), Vector3(0, 1.75, 0), Color(1, 0.85, 0.2), n)
			_glow(coin, Color(1, 0.8, 0.1), 1.5)
			_dress(n, "M4", [coin], "res://models/fabrik.glb")
	for s in mini(lv, 5):  # Sterne zeigen die Stufe
		_glow(_mesh(_sphere(0.14), Vector3(-0.5 + s * 0.25, 3.2 if i != 2 else 5.4, 0), Color(1, 0.85, 0.2), n), Color(1, 0.8, 0.1), 2.0)
	if fab_helper[i]:
		var hp := _make_helper([0, 1, 4, 2, 6][i])
		hp.position = Vector3(-1.8, 0, 1.4)
		hp.scale = Vector3(0.8, 0.8, 0.8)
		n.add_child(hp)
	_label(MACHINES[i].name + " St. %d" % lv, Vector3(0, 4.2 if i != 2 else 6.4, 0), n, 52)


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
	if fab_root.has_node("power"):
		fab_root.get_node("power").queue_free()
	if fab_power > 0:
		var p := Node3D.new()
		p.name = "power"
		p.position = Vector3(-8, 0, -8)
		fab_root.add_child(p)
		if fab_power == 1:
			var wh := _mesh(_cyl(2.0, 2.0, 0.6, 16), Vector3(0, 2.2, 0), Color(0.55, 0.38, 0.2), p)
			wh.rotation.z = PI / 2
			wh.set_meta("spin", Vector3(2, 0, 0))
			_mesh(_cyl(1.5, 1.5, 0.2, 20), Vector3(0, 0.1, 0), Color(0.3, 0.6, 1.0), p)
			_label("WASSERRAD", Vector3(0, 5, 0), p, 56)
		else:
			_mesh(_cyl(1.2, 1.2, 3.5, 16), Vector3(0, 1.4, 0), Color(0.25, 0.25, 0.3), p).rotation.z = PI / 2
			_box(Vector3(0.6, 3.5, 0.6), Vector3(1.2, 3.2, 0), Color(0.3, 0.25, 0.25), p)
			var fly := _mesh(_cyl(1.0, 1.0, 0.3, 16), Vector3(-1.8, 1.4, 0), Color(0.7, 0.2, 0.2), p)
			fly.rotation.z = PI / 2
			fly.set_meta("spin", Vector3(6, 0, 0))
			_label("DAMPFMASCHINE", Vector3(0, 5.5, 0), p, 56)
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
		return [FAB_PRICE * geld_s(), "das Fabrik-Gelände"] if not fab_open and unlocked_zone >= FAB_ZONE else []
	if not fab_open:
		return []
	if kind == "lager":
		return [lager_price(), "ein grösseres Lagerhaus"]
	if kind == "strom":
		return [POWER[fab_power + 1].price * geld_s(), POWER[fab_power + 1].name] if fab_power + 1 < POWER.size() else []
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
	_lbl(parent, 20, Color(1, 0.85, 0.3)).text = "Holzmarkt (Preise ändern sich jede Minute)"
	for z in range(1, unlocked_zone + 1):
		var r := _row(parent)
		var l := _lbl(r, 15)
		l.custom_minimum_size = Vector2(170, 0)
		l.text = ZONES[z].wood
		var chart := HBoxContainer.new()
		chart.add_theme_constant_override("separation", 2)
		chart.custom_minimum_size = Vector2(16 * 13, 30)
		r.add_child(chart)
		var hist: Array = market_hist[z] if z < market_hist.size() else [1.0]
		for v in hist:
			var bar := ColorRect.new()
			bar.color = Color(0.4, 0.9, 0.4) if v >= 1.0 else Color(1, 0.5, 0.4)
			bar.custom_minimum_size = Vector2(11, 30.0 * clampf((v - 0.5) / 1.1, 0.08, 1.0))
			bar.size_flags_vertical = Control.SIZE_SHRINK_END
			chart.add_child(bar)
		var f := market_f(z)
		var trend := "" if hist.size() < 2 else ("  steigt" if hist[-1] > hist[-2] else "  fällt")
		var lv := _lbl(r, 16, Color(0.5, 1, 0.5) if f >= 1.0 else Color(1, 0.6, 0.5))
		lv.text = "x%.2f%s" % [f, trend]


# --- Export-Luftschiff

func _ship_tick(delta: float) -> void:
	if unlocked_zone < 2:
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
				var jackpot: float = float(ship.paid) * 0.5 + zone_value(unlocked_zone) * 20.0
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
	_dress(st, "Pad", [], "res://models/extra.glb")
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
	"axt": {"name": "Scharfe Klinge", "desc": "+20 % Schaden", "max": 20},
	"helfer": {"name": "Fleißige Helfer", "desc": "Helfer arbeiten 5 % schneller", "max": 5},  # Helfer-Plan: Nebenbonus
	"start": {"name": "Startkapital", "desc": "Mehr Startgeld in jeder Saison", "max": 10},
	"rucksack": {"name": "Riesen-Rucksack", "desc": "+5 Plätze im Rucksack", "max": 10},
	"krit": {"name": "Adlerauge", "desc": "Kritische Treffer +0.5x stärker", "max": 6},
	"gold": {"name": "Goldglueck", "desc": "Goldbäume kommen 30 % öfter", "max": 8},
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
	return 3.0 + 0.5 * tal("krit") + 0.25 * u("kritkraft")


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
		_tell(_sender(), "Neue Saison gibt es erst, wenn ihr den Mega-Baum gefällt habt.")
		return
	var got := blades_now()
	if got <= 0:
		return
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
	new_season.rpc(season)
	_clear_vulkan()  # Update 55: Lichtungen bleiben auch nach der neuen Saison frei
	_clear_koenig()
	_clear_floss()
	_clear_mine()
	aexte.on_season()  # Update 60: legendaere Ur-Axt
	finale.on_season()  # Update 61: Sterne-Zaehler neu
	for id in specials.keys():
		if id != 0:
			remove_special.rpc(id)
	if specials.has(0):
		set_special_hp.rpc(0, MEGA_HP)
	sync_fab.rpc(_fab_data())
	_send_team(0, "NEUE SAISON %d! Das Team hat %d goldene Sägeblätter bekommen (jetzt %d = +%d %% Geld)." % [season, got, blades, blades * 10])
	save_game()


@rpc("authority", "call_local", "reliable")
func new_season(s: int) -> void:
	season = s
	for i in t_pos.size():
		if t_state[i] != 0 or t_hp[i] < tree_max_hp(i):
			t_state[i] = 0
			t_hp[i] = tree_max_hp(i)
			_set_tree_visual(i)
	if local_player:
		local_player.global_position = SPAWN + Vector3(randf_range(-3, 3), 0, 0)
		float_text(local_player.global_position + Vector3(0, 3, 0), "SAISON %d" % s, Color(1, 0.85, 0.2), 140)
		chips(local_player.global_position + Vector3(0, 2, 0), Color(1, 0.8, 0.2), 40)
	play_sfx("buy", null, 4.0, 0.7)


@rpc("authority", "call_local", "reliable")
func remove_special(id: int) -> void:
	if specials.has(id):
		specials[id].node.queue_free()
		specials.erase(id)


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
	var l := _label("UR-ALTAR\n[E] Neue Saison & Talente", Vector3(0, 6.2, 0), st, 80)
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
	altar_fx.lbl.text = "UR-ALTAR\n%s" % ("[E] Neue Saison bereit! +%d Blätter" % blades_now() if ready else "[E] Neue Saison & Talente")
	altar_fx.lbl.modulate = Color(1, 0.85, 0.3) if ready and int(t * 2.0) % 2 == 0 else Color.WHITE


var altar_tab := 0


## Update 56: Altar-Fenster mit zwei Reitern (vorher alles auf einer Seite, der Baum war abgeschnitten)
func _fill_altar() -> void:
	overlay_title.text = "UR-ALTAR  ·  Saison %d" % season
	_lbl(overlay_body, 18, Color(0.35, 0.22, 0.08)).text = "Talente lernst du jetzt draußen am Talent-Baum neben dem Altar (%d Punkte frei)." % talent_points()  # Update 100
	var hero := _card(overlay_body, "card_max")
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 22)
	hero.add_child(hr)
	var spin := TextureRect.new()  # das goldene Blatt dreht sich im Fenster
	spin.texture = icon_tex("ur_blatt")
	spin.custom_minimum_size = Vector2(110, 110)
	spin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spin.pivot_offset = Vector2(55, 55)
	hr.add_child(spin)
	spin.create_tween().set_loops().tween_property(spin, "rotation", TAU, 6.0).from(0.0)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(hv)
	_lbl(hv, 32, Color(0.45, 0.28, 0.05)).text = "%d goldene Sägeblätter" % blades
	_lbl(hv, 19, Color(0.3, 0.2, 0.1)).text = "+%d %% Geld für immer   ·   %d Talentpunkte frei" % [blades * 10, talent_points()]
	var now := blades_now()
	var base := int(floor(sqrt(season_earned / 50000.0)))
	var next_at := pow(float(base + 1), 2.0) * 50000.0
	var prev_at := pow(float(base), 2.0) * 50000.0
	var pc := _card(overlay_body)
	var pv := VBoxContainer.new()
	pc.add_child(pv)
	_lbl(pv, 20, Color(0.3, 0.2, 0.1)).text = "Diese Saison verdient: %s   →   jetzt %d neue Blätter" % [fmt(season_earned), now]
	var bar := ProgressBar.new()
	bar.min_value = prev_at
	bar.max_value = next_at
	bar.value = season_earned
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 22)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1, 0.75, 0.2)
	fill.set_corner_radius_all(8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.25, 0.15, 0.05, 0.5)
	bg.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	pv.add_child(bar)
	_lbl(pv, 16, Color(0.4, 0.3, 0.2)).text = "Nächstes Blatt bei %s verdient. Mega-Baum gefällt = +25 Blätter." % fmt(next_at)
	var two := _row(overlay_body)
	for side in 2:
		var c := _card(two, "card" if side == 0 else "card_off")
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		c.add_child(v)
		_lbl(v, 20, Color(0.15, 0.45, 0.15) if side == 0 else Color(0.6, 0.15, 0.1)).text = "Bleibt für immer" if side == 0 else "Fängt neu an"
		_lbl(v, 16, Color(0.3, 0.2, 0.1)).text = "Basis, Truhe, Trophäen,\nTalente und alle Sägeblätter" if side == 0 else "Geld, Werkzeuge, Zonen,\nHelfer und Maschinen"
	var can := won and now > 0
	var r := _row(overlay_body)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	var confirm := prestige_confirm > Time.get_ticks_msec()
	var b := _btn(r, "Wirklich? Nochmal klicken!" if confirm else "NEUE SAISON STARTEN  (+%d Blätter)" % now, can, func():
		if prestige_confirm > Time.get_ticks_msec():
			prestige_confirm = 0
			req_prestige.rpc_id(1)
			open_overlay("")
		else:
			prestige_confirm = Time.get_ticks_msec() + 4000
			_fill_overlay())
	b.custom_minimum_size = Vector2(380, 54)
	if can:
		b.pivot_offset = Vector2(190, 27)
		var tw := b.create_tween().set_loops()
		tw.tween_property(b, "scale", Vector2(1.04, 1.04), 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
	else:
		_lbl(overlay_body, 16, Color(1, 0.85, 0.6)).text = "Neue Saison gibt es erst, wenn ihr den Mega-Baum gefällt habt." if not won else "Verdien erst etwas Geld in dieser Saison."


## Talentbaum als echter Baum: Stamm unten, drei Aeste, runde Knoten mit Icons und Fortschrittsring
const TALENT_POS := {
	"axt": Vector2(300, 330), "krit": Vector2(185, 215), "gold": Vector2(95, 95),
	"start": Vector2(430, 300), "helfer": Vector2(430, 185), "offline": Vector2(430, 70),
	"rucksack": Vector2(560, 330), "magnet": Vector2(675, 215), "zone": Vector2(765, 95),
}
const TALENT_REQ := {"krit": "axt", "gold": "krit", "helfer": "start", "offline": "helfer", "magnet": "rucksack", "zone": "magnet"}
const TALENT_ICON := {"axt": "tool3", "krit": "t_krit", "gold": "t_gold", "start": "t_start", "helfer": "helfer0",
	"offline": "t_offline", "rucksack": "st_rucksack", "magnet": "t_magnet", "zone": "t_zone"}
const TREE_ROOT := Vector2(430, 395)


func talent_open(k: String) -> bool:
	return not TALENT_REQ.has(k) or tal(TALENT_REQ[k]) > 0


func _talent_tree(parent: Node) -> void:
	var tree := Control.new()
	tree.custom_minimum_size = Vector2(860, 450)
	parent.add_child(tree)
	tree.draw.connect(_draw_talent_tree.bind(tree))
	var info := _lbl(tree, 16, Color(1, 0.9, 0.6))
	info.text = "Maus auf einen Knoten zeigt, was das Talent macht. Äußere Äste brauchen zuerst den inneren."
	info.position = Vector2(0, 0)
	info.size = Vector2(860, 24)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for k in TALENT_POS:
		var t: Dictionary = TALENTS[k]
		var maxed := tal(k) >= int(t.max)
		var can := not maxed and talent_open(k) and talent_points() >= talent_cost(k)
		var b := Button.new()
		b.icon = icon_tex(TALENT_ICON[k])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 58)
		b.size = Vector2(76, 76)
		b.position = TALENT_POS[k] - Vector2(38, 38)
		b.disabled = not can
		b.tooltip_text = "%s\n%s\n%s" % [t.name, t.desc, "MAX" if maxed else ("Kosten: %d Punkte" % talent_cost(k) if talent_open(k) else "Erst %s lernen" % TALENTS[TALENT_REQ[k]].name)]
		var bg := Color(0.95, 0.7, 0.2) if can else (Color(0.35, 0.65, 0.3) if maxed else (Color(0.42, 0.3, 0.2) if talent_open(k) else Color(0.2, 0.17, 0.15)))
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = bg.lightened(0.15) if st == "hover" else bg
			sb.set_corner_radius_all(38)
			sb.set_border_width_all(4)
			sb.border_color = Color(0.25, 0.15, 0.08)
			if st == "focus":
				sb.draw_center = false
				sb.border_color = Color(0, 0, 0, 0)
			b.add_theme_stylebox_override(st, sb)
		if not talent_open(k):
			b.modulate = Color(0.55, 0.55, 0.55)
		b.pressed.connect(func(): req_talent.rpc_id(1, k))
		b.pressed.connect(func(): play_sfx("pop", null, -8.0, 1.3))
		b.mouse_entered.connect(func(): info.text = b.tooltip_text.replace("\n", "   ·   "))
		tree.add_child(b)
		if can:  # leuchtet, wenn man es sich leisten kann
			var tw := b.create_tween().set_loops()
			tw.tween_property(b, "self_modulate", Color(1.35, 1.25, 1.0), 0.6)
			tw.tween_property(b, "self_modulate", Color.WHITE, 0.6)
		var l := _lbl(tree, 13, Color(1, 0.9, 0.6) if talent_open(k) else Color(0.6, 0.55, 0.5))
		l.text = "%s\n%d/%d  ·  %s" % [t.name, tal(k), t.max, "MAX" if maxed else "%d Pkt" % talent_cost(k)]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(230, 40)
		l.position = TALENT_POS[k] + Vector2(-115, 40)
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color(0.15, 0.09, 0.04))


func _draw_talent_tree(c: Control) -> void:
	var bark := Color(0.3, 0.19, 0.1)
	for k in TALENT_POS:  # Update 56: Blaetterkrone hinter den Knoten, Wiese unten
		var p: Vector2 = TALENT_POS[k]
		c.draw_circle(p + Vector2(-20, 10), 66.0, Color(0.2, 0.42, 0.16, 0.3))
		c.draw_circle(p + Vector2(22, -8), 56.0, Color(0.3, 0.55, 0.2, 0.25))
		if tal(k) > 0:
			c.draw_circle(p, 58.0, Color(1, 0.8, 0.3, 0.12))
	c.draw_rect(Rect2(TREE_ROOT.x - 420, TREE_ROOT.y + 52, 840, 8), Color(0.28, 0.48, 0.18, 0.8))
	for gx in range(-410, 420, 14):
		c.draw_line(Vector2(TREE_ROOT.x + gx, TREE_ROOT.y + 53), Vector2(TREE_ROOT.x + gx + 4, TREE_ROOT.y + 44 + (gx * 7) % 5), Color(0.35, 0.6, 0.22), 2.0)
	c.draw_colored_polygon(PackedVector2Array([TREE_ROOT + Vector2(-40, 55), TREE_ROOT + Vector2(40, 55), TREE_ROOT + Vector2(16, -10), TREE_ROOT + Vector2(-16, -10)]), bark)
	for x in [-60, -30, 30, 60]:  # Wurzeln
		c.draw_line(TREE_ROOT + Vector2(x * 0.4, 45), TREE_ROOT + Vector2(x, 55), bark, 8)
	for k in TALENT_POS:
		var from: Vector2 = TREE_ROOT if not TALENT_REQ.has(k) else TALENT_POS[TALENT_REQ[k]]
		var to: Vector2 = TALENT_POS[k]
		var lit := tal(k) > 0
		var w := 20.0 if not TALENT_REQ.has(k) else 14.0
		c.draw_line(from, to, bark, w + 6)
		c.draw_line(from, to, Color(1, 0.78, 0.25) if lit else Color(0.55, 0.36, 0.2), w)
		var mid := from.lerp(to, 0.5)
		var side := (to - from).orthogonal().normalized() * 14.0
		for sgn in [-1.0, 1.0]:  # Blaetter am Ast
			var lc: Vector2 = mid + side * sgn
			var leaf := Color(0.4, 0.75, 0.3) if lit else Color(0.28, 0.45, 0.22)
			c.draw_colored_polygon(PackedVector2Array([lc + Vector2(0, -9), lc + Vector2(7, 0), lc + Vector2(0, 9), lc + Vector2(-7, 0)]), leaf)
	for k in TALENT_POS:
		var frac: float = float(tal(k)) / float(TALENTS[k].max)
		c.draw_arc(TALENT_POS[k], 45.0, 0.0, TAU, 40, Color(0.15, 0.09, 0.04), 8.0)
		if frac > 0.0:
			c.draw_arc(TALENT_POS[k], 45.0, -PI / 2, -PI / 2 + TAU * frac, 40, Color(1, 0.82, 0.25), 6.0)


# ---------------------------------------------------------------- Einstellungen (Esc)

const SETTINGS_PATH := "user://einstellungen.cfg"
const QUALITY_NAMES := ["Niedrig (schnell)", "Mittel", "Hoch", "Ultra"]
const FPS_CHOICES := [30, 60, 120, 144, 240, 0]
var cfg := {"sprache": 0, "vol": 80.0, "sfx": 100.0, "quality": 2, "view": 150.0, "fps": 120, "vsync": false, "full": false, "sens": 1.0, "fov": 75.0, "shake": true, "hud": 1.0, "menu": 1.0, "kompass": 1.3, "pixel": 0, "show_fps": true, "keys": {}, "name": "", "skin": 0, "tut": 0, "farb": 0, "tts": false, "hilfe": false, "zoom": 5.0, "rune_ord": []}
const SPRACHE := preload("res://sprache.gd")
const PIXEL_NAMES := ["Aus (glatt)", "Fein", "Normal", "Grob"]
const PIXEL_ROWS := [0, 360, 270, 200]  # Ziel-Hoehe in Pixeln
var pixel_rect: ColorRect
var outline_mi: MeshInstance3D


func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in cfg:
			var v = cf.get_value("einstellungen", k, cfg[k])
			if typeof(v) == typeof(cfg[k]) or (typeof(v) in [TYPE_INT, TYPE_FLOAT] and typeof(cfg[k]) in [TYPE_INT, TYPE_FLOAT]):
				cfg[k] = v
	elif OS.get_locale_language() != "de":  # erstes Mal hier: Sprache vom Rechner; wer schon spielt, behält Deutsch
		cfg.sprache = 1
	if "--englisch" in OS.get_cmdline_user_args():  # Kontrollbilder
		cfg.sprache = 1
	SPRACHE.setzen(int(cfg.sprache))
	_apply_settings()
	_apply_bindings()


func _save_settings() -> void:
	var cf := ConfigFile.new()
	for k in cfg:
		cf.set_value("einstellungen", k, cfg[k])
	cf.save(SETTINGS_PATH)


func _apply_settings() -> void:
	var v: float = clampf(float(cfg.vol), 0.0, 100.0) / 100.0
	AudioServer.set_bus_mute(0, v <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))
	Engine.max_fps = int(cfg.fps)
	var headless := DisplayServer.get_name() == "headless"
	if not headless:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if cfg.vsync else DisplayServer.VSYNC_DISABLED)
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.full else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and not (want == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(want)
	vis_r = clampf(float(cfg.view), 60.0, 300.0)
	for key in chunk_vis:
		for mmi in chunk_vis[key][3]:
			mmi.visibility_range_end = vis_r
	var q: int = clampi(int(cfg.quality), 0, 3)
	if sun:
		sun.shadow_enabled = q > 0
		sun.directional_shadow_max_distance = [0.0, 40.0, 45.0, 90.0][q]
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q == 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if env_res:
		env_res.glow_enabled = q > 0
		env_res.ssao_enabled = q >= 2
		env_res.volumetric_fog_enabled = q >= 2 and not mobile
		env_res.sdfgi_enabled = false
	var vp := get_viewport()
	var ps := _pixel_size()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = (1.0 / ps) if ps > 1 else (0.75 if q == 0 else 1.0)
	vp.msaa_3d = Viewport.MSAA_4X if q == 3 and ps == 1 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 2 and ps == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	if pixel_rect:
		pixel_rect.visible = ps > 1
		(pixel_rect.material as ShaderMaterial).set_shader_parameter("pixel_size", float(ps))
	if outline_mi:
		outline_mi.visible = ps > 1
	if plants_root:
		plants_root.visible = q > 0
	get_window().content_scale_factor = clampf(float(cfg.hud), 0.7, 1.6)
	if overlay:
		overlay.scale = Vector2.ONE * menu_s()
	if compass:  # Adrian 18:21: Kompass-Leiste größer und einstellbar
		var ks := clampf(float(cfg.get("kompass", 1.3)), 0.8, 2.0)
		compass.offset_left = -310.0 * ks
		compass.offset_right = 310.0 * ks
		compass.offset_bottom = 10.0 + 30.0 * ks
	if local_player and is_instance_valid(local_player) and local_player.cam:
		local_player.cam.fov = float(cfg.fov)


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
	var r := _row(parent)
	var l := _lbl(r, 18)
	l.custom_minimum_size = Vector2(250, 0)
	l.text = text
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(cfg[k])
	s.custom_minimum_size = Vector2(330, 28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(s)
	var val := _lbl(r, 18, Color(1, 0.85, 0.3))
	val.custom_minimum_size = Vector2(90, 0)
	var show := func(x: float): val.text = ("%d" % int(x) if step >= 1.0 else "%.2f" % x) + suffix
	show.call(s.value)
	s.value_changed.connect(func(x: float):
		show.call(x)
		_set_cfg(k, x))


func _settings_option(parent: Node, text: String, items: Array, current: int, cb: Callable) -> void:
	var r := _row(parent)
	var l := _lbl(r, 18)
	l.custom_minimum_size = Vector2(250, 0)
	l.text = text
	var o := OptionButton.new()
	for it in items:
		o.add_item(str(it))
	o.selected = current
	o.custom_minimum_size = Vector2(330, 0)
	o.item_selected.connect(cb)
	r.add_child(o)


func _settings_check(parent: Node, text: String, k: String) -> void:
	var r := _row(parent)
	var l := _lbl(r, 18)
	l.custom_minimum_size = Vector2(250, 0)
	l.text = text
	var c := CheckButton.new()
	c.button_pressed = bool(cfg[k])
	c.toggled.connect(func(on: bool): _set_cfg(k, on))
	r.add_child(c)


## "Freunde einladen" mit Beitritts-Code (statt dauernd unten links im Bild)
func _invite_row(parent: Node) -> void:
	if not (in_game and multiplayer.multiplayer_peer and multiplayer.is_server()):
		return
	var r := _row(parent)
	var l := _lbl(r, 18, Color(1, 0.85, 0.3))
	l.text = "Freunde einladen:  %s" % "   ".join(host_codes())
	_btn(r, "Code kopieren", true, func():
		var hc := host_codes()
		if not hc.is_empty():
			DisplayServer.clipboard_set(hc[0].get_slice(": ", 1))
			notify_local("Code kopiert: " + hc[0].get_slice(": ", 1)))
	if upnp_status != "":
		_lbl(parent, 13, Color(0.8, 0.85, 0.75)).text = upnp_status


const BIND_NAMES := [["move_forward", "Vorwaerts"], ["move_back", "Rueckwaerts"], ["move_left", "Links"], ["move_right", "Rechts"],
	["jump", "Springen"], ["sprint", "Rennen"], ["chop", "Hacken"], ["shoot", "Waffe"], ["interact", "Benutzen"],
	["inventory", "Inventar"], ["build", "Bauen"], ["view", "Ego-Sicht"], ["ping", "Pingen"], ["photo", "Foto"],
	["save", "Speichern"], ["copy_ip", "Code kopieren"], ["mount", "Reittier"], ["haken", "Enterhaken"], ["ab_wirbel", "Wirbelwind"], ["ab_abprall", "Abprall-Axt"], ["ab_sog", "Holz-Sog"], ["werfen", "Axt werfen"], ["tagebuch", "Tagebuch"], ["weltkarte", "Weltkarte"], ["lupe", "Zoom (halten)"], ["team", "Team / Emotes"], ["juwelen", "Juwelen umstecken"]]
var rebinding := ""


func _event_name(ev: InputEvent) -> String:
	if ev is InputEventKey:
		return OS.get_keycode_string(ev.physical_keycode)
	if ev is InputEventMouseButton:
		return {MOUSE_BUTTON_LEFT: "Linksklick", MOUSE_BUTTON_RIGHT: "Rechtsklick", MOUSE_BUTTON_MIDDLE: "Mausrad-Klick"}.get(ev.button_index, "Maus %d" % ev.button_index)
	return "?"


func _bind_text(action: String) -> String:
	var names := []
	for ev in InputMap.action_get_events(action):
		names.append(_event_name(ev))
	return " / ".join(names) if not names.is_empty() else "-"


## Gespeicherte Tastenbelegung anwenden ("k:<code>" Taste, "m:<knopf>" Maus)
func _apply_bindings() -> void:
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
		else:
			continue
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, ev)
	_add_pad_events()  # Controller-Knoepfe nicht durch die Tastatur-Belegung verlieren


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		maus_ms = Time.get_ticks_msec()
	if event is InputEventMouseButton and event.pressed:
		last_click_ms = Time.get_ticks_msec()
		if event.button_index == MOUSE_BUTTON_LEFT and overlay_kind == "" and (dorf == null or dorf.modus == "") and _lumi_im_blick():  # Update 75: auf Lumi klicken
			lumi_talk()
			get_viewport().set_input_as_handled()
			return
	if mobile and _mob_input(event):
		get_viewport().set_input_as_handled()
		return
	if rebinding == "":
		return
	var code := ""
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode != KEY_ESCAPE:
			code = "k:%d" % event.physical_keycode
	elif event is InputEventMouseButton and event.pressed and event.button_index <= MOUSE_BUTTON_MIDDLE:
		code = "m:%d" % event.button_index
	else:
		return
	get_viewport().set_input_as_handled()
	var action := rebinding
	rebinding = ""
	if code != "":
		cfg.keys[action] = code
		_apply_bindings()
		_save_settings()
	open_overlay("einstellungen")


func _fill_settings() -> void:
	overlay_title.text = "EINSTELLUNGEN"
	if in_game and menues:
		pass  # Update 87: kein grosses Figurenbild mehr oben in den Einstellungen (Platz fuer das Wesentliche)
		_lbl(overlay_body, 17, Color(1, 0.85, 0.4)).text = "Dein Look (Hüte, Handschuhe, Tattoos, Gangart, Bart): am Kleiderschrank im Viertel Markt & Feierabend (Osten vom Lagerfeuer)."  # Update 86
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(760, 380)
	overlay_body.add_child(tabs)
	var g := VBoxContainer.new()
	g.name = "Grafik"
	g.add_theme_constant_override("separation", 10)
	tabs.add_child(g)
	_settings_option(g, "Sprache / Language", ["Deutsch", "English"], int(cfg.sprache), func(i: int):
		_set_cfg("sprache", i)
		SPRACHE.setzen(i))
	_settings_option(g, "Grafik-Qualitaet", QUALITY_NAMES, int(cfg.quality), func(i: int): _set_cfg("quality", i))
	_settings_option(g, "Pixel-Look", PIXEL_NAMES, int(cfg.pixel), func(i: int): _set_cfg("pixel", i))
	_settings_slider(g, "Sichtweite (Bäume)", "view", 60, 300, 10, " m")
	_settings_slider(g, "Sichtfeld (FOV)", "fov", 60, 100, 1, " Grad")
	var fps_names := []
	for f in FPS_CHOICES:
		fps_names.append("Unbegrenzt" if f == 0 else "%d FPS" % f)
	_settings_option(g, "FPS-Grenze", fps_names, maxi(0, FPS_CHOICES.find(int(cfg.fps))), func(i: int): _set_cfg("fps", FPS_CHOICES[i]))
	_settings_check(g, "VSync (kein Bildreissen)", "vsync")
	_settings_check(g, "Vollbild", "full")
	_lbl(g, 14, Color(0.8, 0.85, 0.75)).text = "Tipp: Ruckelt es, stell Qualität auf Mittel und die Sichtweite auf 100 m."
	var a := VBoxContainer.new()
	a.name = "Ton"
	a.add_theme_constant_override("separation", 10)
	tabs.add_child(a)
	_settings_slider(a, "Gesamt-Lautstaerke", "vol", 0, 100, 1, " %")
	_settings_slider(a, "Effekte (Hacken, Münzen...)", "sfx", 0, 100, 1, " %")
	var s := VBoxContainer.new()
	s.name = "Steuerung"
	s.add_theme_constant_override("separation", 10)
	tabs.add_child(s)
	_settings_slider(s, "Maus-Empfindlichkeit", "sens", 0.2, 3.0, 0.05, "x")
	_settings_check(s, "Kamera-Wackeln", "shake")
	_settings_slider(s, "Alles (HUD + Schrift)", "hud", 0.7, 1.6, 0.05, "x")
	_settings_slider(s, "Fenster-Größe (Menüs)", "menu", 0.7, 1.5, 0.05, "x")
	_settings_slider(s, "Kompass-Größe", "kompass", 0.8, 2.0, 0.05, "x")
	if minikarte:
		minikarte.einstellungen(s)  # Update 107
	_settings_check(s, "FPS oben rechts anzeigen", "show_fps")
	if komfort:
		komfort.settings_tab(tabs)  # Update 70
	var kt := ScrollContainer.new()
	kt.name = "Tasten"
	tabs.add_child(kt)
	var kg := GridContainer.new()
	kg.columns = 2
	kg.add_theme_constant_override("h_separation", 24)
	kg.add_theme_constant_override("v_separation", 6)
	kt.add_child(kg)
	for pair in BIND_NAMES:
		var l := _lbl(kg, 17)
		l.text = pair[1]
		l.custom_minimum_size = Vector2(220, 0)
		var act: String = pair[0]
		var b := _btn(kg, "Taste drücken..." if rebinding == act else _bind_text(act), true, func():
			rebinding = act
			open_overlay("einstellungen"))
		b.custom_minimum_size = Vector2(300, 0)
	_lbl(kg, 13, Color(0.8, 0.85, 0.75)).text = "Klick auf eine Taste, dann neue Taste drücken (Esc = abbrechen)."
	_invite_row(overlay_body)
	var r := _row(overlay_body)
	if in_game:
		_btn(r, "Weiterspielen", true, func(): open_overlay(""))
		if multiplayer.is_server():
			_btn(r, "Speichern", true, func():
				save_game()
				notify_local("Gespeichert!"))
		_btn(r, "Zum Hauptmenü", true, func(): _show_menu("Zurück im Hauptmenü."))
		if not mobile:  # Update 88: Update-Knopf im Spiel
			if update_neu > VERSION:
				_btn(r, "Jetzt updaten (Version %d)" % update_neu, not update_laeuft, func(): _do_update())
			else:
				_btn(r, "Nach Update suchen", true, func():
					notify_local("Suche nach Updates... (du hast Version %d)" % VERSION)
					_check_update(false))
	else:
		_btn(r, "Fertig", true, func(): open_overlay(""))
	_btn(r, "Spiel beenden", true, func(): _notification(NOTIFICATION_WM_CLOSE_REQUEST))


func _selftest() -> void:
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
		if tool_ziel(0) != 1 or tool_ziel(1) != 3 or tool_ziel(2) != 3 or tool_ziel(3) != 5 or tool_ziel(4) != 5 or tool_ziel(33) != 35 \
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
		money = zone_price(unlocked_zone + 1) + 10.0
		prog["lvl"] = maxi(int(prog.get("lvl", 0)), lvl_fuer_zone(unlocked_zone + 1) - 1)  # Update 115: Zone braucht Level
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
		req_spin()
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
		req_buy("kapi")
		if kapi_lvl() != 1 or bag_cap(1) != cap0 + KAPI_BAG[1]:
			fails.append("kapi")
		prog.kapi = 0
		unlocked_zone = 8  # v25: Wirbelwind faellt Baeume um dich herum
		prog.ab_wirbel = 1
		var wp := tree_pos(_trees_near(_polar(1, 0.9, 0.5), 20.0)[0])
		me.position = wp + Vector3(1.2, 0.5, 0)
		await get_tree().create_timer(0.1).timeout
		var hp0: float = t_hp[_trees_near(wp, 0.5)[0]]
		var ti: int = _trees_near(wp, 0.5)[0]
		req_ability("ab_wirbel")
		if t_state[ti] == 0 and t_hp[ti] >= hp0:
			fails.append("wirbel")
		prog.erase("ab_wirbel")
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
		# Version 7: Truhe, Bauen, Werkbank, Gebaeude verschieben, Basis-Stufe
		var l30 := []
		for k in 30:
			l30.append([2, 1.0])
		_set_carry_list(1, l30)
		me.position = st_ort("truhe", Vector3(0, 0.5, -3))
		await get_tree().create_timer(0.2).timeout
		req_store()
		if wood_store != 30:
			fails.append("truhe")
		var bp := Vector3(-55, 0, 306)  # Update 132: freie Wiese im Handels-Viertel
		req_place(1, bp, 0.0)
		if pieces.size() != 1 or wood_store != 24:
			fails.append("bauen:" + can_place(1, bp))
		req_craft("keil")  # Update 103: Werkbank baut Holzsachen
		if wood_store != 20 or int(inv.get(1, {}).get("keil", 0)) < 1:
			fails.append("basteln")
		req_remove_piece(pieces.keys()[0] if not pieces.is_empty() else -1)
		if not pieces.is_empty() or wood_store != 26:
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
		if zonen:  # Update 127: spaete Zonen (Orte frei, Stimmung, Tore)
			fails.append_array(zonen.selbsttest())
		if affen and kurs:  # Update 110: Affen-Sachen (Kauf, Topf, Spritze, Köder, Treffer) und Holz-Kurs (Tagesangebot, ruhige Preise)
			fails.append_array(affen.selbsttest())
			fails.append_array(kurs.selbsttest())
		if handwerk:  # Update 113: Köhlerei, Riesenbäume, Kettensäge, Axt zurückrufen, Zunft, Zwei-Mann-Säge
			await handwerk.selftest(fails)
		campleben.selbsttest(fails)  # Update 114: Stammkunden, Feierabend, Nachtleben, Abschied
		if tutor:  # Update 108: Tutorial ohne Textwand
			for f108 in tutor.selbsttest():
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
			fails.append_array(industrie.selbsttest())
			fails.append_array(werkbank2.selbsttest())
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
		# Update 109: Holzfäller-Viertel (gerodet, Platz für Stationen) + Umzug mit Platz-Prüfung
		viertel._roden()
		var f109: Array = viertel.pruef()
		var vz: Vector3 = viertel.node.global_transform * Vector3(-3.5, 0, -4.0)
		umzug._sammeln("rad")
		if umzug.frei("rad", vz, 0.0) != "" or can_move_station("rad", vz) != "":
			f109.append("frei " + umzug.frei("rad", vz, 0.0) + can_move_station("rad", vz))
		if umzug.frei("rad", station_pos.schmiede, 0.0) == "" or umzug.frei("rad", FIRE_POS, 0.0) == "":
			f109.append("blockt nicht")
		var g109: Node3D = umzug.geist("schmiede")
		if g109.get_child_count() < 2:
			f109.append("geist")
		g109.free()
		var rad109: Vector3 = station_pos.rad
		req_move_station("rad", vz, 0.0)
		if station_pos.rad != Vector3(roundf(vz.x), 0, roundf(vz.z)):
			f109.append("umzug " + str(station_pos.rad))
		req_move_station("rad", rad109, 0.0)
		if station_pos.rad.distance_to(rad109) > 0.8 or lplan.am_platz("rad") == false:
			f109.append("zurück")
		if campwege.mehr.get(viertel.NAME, Vector3.INF) == Vector3.INF or not umzug.kann("schmiede") or umzug.kann("teich"):
			f109.append("ziele")
		if not f109.is_empty():
			fails.append("u109 " + str(f109))
		fails.append_array(ausbau.selbsttest())
		var sp: String = SPRACHE.new().selbsttest()
		if sp != "":
			fails.append("sprache " + sp)
		var f132: Array = await lplan.selbsttest()  # Update 132: Lagerplan, Affen um Wände
		if not f132.is_empty():
			fails.append("lagerplan " + str(f132))
		if ui_root and local_player:  # Update 105: jedes Upgrade-Fenster baut sich ohne Fehler auf
			fails.append_array(upgf.selbsttest())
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
			if minikarte.karte == null or not minikarte.karte.visible or minikarte.gemalt <= gm107:
				fails.append("minikarte %s %d" % [str(minikarte.an()), minikarte.gemalt])
			open_overlay("schreinerei")
			await get_tree().process_frame
			if minikarte.karte.visible:
				fails.append("minikarte im fenster")
			open_overlay("")
			print("U107 fenster+fabrik+minikarte geprueft, gemalt=%d" % minikarte.gemalt)
		money = 30000
		req_buy("basis")
		if base_level != 2:
			fails.append("basis")
		req_place(10, bp, PI / 2.0)
		var new_rad := Vector3(17, 0, 207)
		req_move_station("rad", new_rad, PI)
		if station_pos.rad != new_rad:
			fails.append("verschieben:" + can_move_station("rad", new_rad))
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
		save_game()
		var saved_money := money
		money = 0
		t_state[idx] = 0
		load_game()
		if absf(money - saved_money) > 0.5 or tool_level != 1 or t_state[idx] != 1:
			fails.append("speichern")
		if pieces.size() != 1 or station_pos.rad != Vector3(17, 0, 207) or base_level != 2:
			fails.append("speichern-basis")
		if fab_lvl[0] != 1 or not fab_open:
			fails.append("speichern-fabrik")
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
		won = true
		req_prestige()
		var standing := 0
		for st in t_state:
			standing += 1 if st != 1 else 0  # 2 = Lichtung (Vulkan, Koenig, Halle...) zaehlt als nicht gefaellt
		if blades != 35 or unlocked_zone != 1 or tool_level != 0 or pieces.size() != 1 or wood_store != wood_before or standing != t_pos.size() or fab_lvl[0] != 0:
			fails.append("prestige b=%d z=%d" % [blades, unlocked_zone])
		var pb115 := perm_bonus()
		req_talent("axt")
		if tal("axt") != 1 or talent_points() != 34 or absf(perm_bonus() / pb115 - 1.2) > 0.001:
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
		# Version 10: Sammelbuch, Tagesaufgaben, Combo
		var bsize: int = prog.book.size()
		book_add("affe")
		book_add("affe")
		if prog.book.size() != bsize + 1 and not (bsize > 0 and prog.book.has("affe")):
			fails.append("sammelbuch")
		prog.quests = _new_quests()
		var q0: Dictionary = prog.quests[0]
		prog_event(q0.type, q0.goal + 5.0)
		var m_before := money
		req_claim_quest(0)
		if not q0.claimed or money <= m_before:
			fails.append("aufgabe")
		var t0 := Time.get_ticks_msec()
		combo.erase(1)
		var c1 := _combo_hit(1, t0)
		var c2 := _combo_hit(1, t0 + 500)
		if absf(c1 - 1.005) > 0.001 or absf(c2 - 1.01) > 0.001 or absf(_combo_hit(1, t0 + 9000) - 1.005) > 0.001:
			fails.append("combo")
		# Version 11: Welt-Ereignis + Domino
		var m_ev := money_mult()
		set_event("rausch", 60.0)
		if absf(money_mult() - m_ev * 2.0) > 0.001:
			fails.append("ereignis")
		set_event("", 0.0)
		var di := -1
		var dj := -1
		var dom_alt := u("domino")
		prog["upg"] = prog.get("upg", {})
		prog.upg["domino"] = 8
		var lim := tool_dmg() * (1.5 + 0.75 * 8)
		for j in range(1, t_pos.size()):
			if t_state[j] == 0 and t_zone[j] == 1 and t_hp[j] <= lim:
				var tp := tree_pos(j)
				for kk in chunk_trees.get(Vector2i(floori(tp.x / CHUNK), floori(tp.z / CHUNK)), PackedInt32Array()):
					var d := tree_pos(kk).distance_to(tp)
					if kk != j and t_state[kk] == 0 and t_zone[kk] == 1 and t_hp[kk] <= lim and d > tree_r(j) + 1.0 and d < tree_h(j) - 1.0:
						di = j
						dj = kk
						break
			if di >= 0:
				break
		if di < 0:
			fails.append("domino-suche")
		else:
			t_state[di] = 1
			var ddir := _flat(tree_pos(dj) - tree_pos(di)).normalized()
			fell_tree.rpc(di, ddir)
			_after_fall(di, ddir, 1)
			await get_tree().create_timer(2.5).timeout
			if t_state[dj] == 0:
				fails.append("domino")
		prog.upg["domino"] = dom_alt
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
		req_upg("tempo")
		if u("tempo") != 0:
			fails.append("upgrade-sperre")
		var lv0 := int(prog.get("lvl", 0))
		_add_xp(xp_need(lv0) + 0.5)
		if int(prog.lvl) != lv0 + 1:
			fails.append("level")
		var ms0 := int(prog.get("ms", 0))
		_milestone_check(float(MILESTONES[ms0]))
		if int(prog.ms) <= ms0:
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
		# Band-Stimmung: Akkord-Zeitleiste trifft jeden Anschlag, Trommel-Toene gleichstufig (ganze Halbtoene), Buehne ohne Ueberlappung
		var ode: Dictionary = juke.SONGS[2]
		var hn: PackedInt32Array = juke.harmonize(juke.text_notes(ode.n, ode.bpm))
		var ct: PackedInt32Array = juke.chord_track(hn, juke._bar_ms(juke.text_notes(ode.n, ode.bpm)))
		juke.chords = ct
		var st_bad := 0
		for i in hn.size() / 3:
			if hn[i * 3] >= juke.ACC and hn[i * 3] < juke.ACC2 and (hn[i * 3] - juke.ACC) % 12 != juke.chord_at(hn[i * 3 + 1]) and (hn[i * 3] - juke.ACC) % 12 != (juke.chord_at(hn[i * 3 + 1]) + 7) % 12 \
					and (hn[i * 3] - juke.ACC) % 12 != (juke.chord_at(hn[i * 3 + 1]) + 3) % 12 and (hn[i * 3] - juke.ACC) % 12 != (juke.chord_at(hn[i * 3 + 1]) + 4) % 12:
				st_bad += 1  # Saite gehoert nicht zum Akkord, den chord_at fuer diesen Moment meldet
		for r in 12:
			band_t.root = r
			for semi in [0, 7, 12, 19]:
				var hb: float = 12.0 * log(_drum_pitch(semi, 150.0) * 150.0 / 130.81) / log(2.0) - (r + semi)
				if absf(hb - roundf(hb / 12.0) * 12.0) > 0.01:
					st_bad += 100
		var bue_pl: Dictionary = dorf.plaetze() if dorf else {}
		for k1 in bue_pl:
			for k2 in bue_pl:
				if k1 < k2 and _flat(bue_pl[k1]).distance_to(_flat(bue_pl[k2])) < float(dorf.FUSS[k1][1]) + float(dorf.FUSS[k2][1]):
					st_bad += 1000
		if ct.size() < 10 or st_bad > 0:
			fails.append("band-stimmung %d %d" % [ct.size(), st_bad])
		juke.chords = PackedInt32Array()
		# Update 54: Arbeitsposten setzen, Abgabepunkt gefunden, Baum am Posten (Helfer-Plan: kein Lohn mehr)
		_hw_ensure(1)
		var ppos := _polar(1, 1.0, 0.6)
		req_hw_post(0, ppos)
		if _hw_post(prog.hw[0]) == Vector3.INF or hw_job(prog.hw[0]) != "faeller" or _hw_delivery(ppos) == Vector3.INF or _worker_find_tree_r(ppos, POST_R) < 0 or HW_TRAITS.get(str(prog.hw[0].get("tr", "")), {}).is_empty():
			fails.append("posten %s %s" % [prog.hw[0].get("post"), prog.hw[0].get("tr")])
		prog.hw[0].task = "faellen"
		prog.hw[0].mood = 100.0
		var hg54 := helfer_geld
		await get_tree().create_timer(40.0).timeout
		if float(prog.get("post_earned", 0.0)) <= 0.0 or helfer_geld <= hg54:
			fails.append("posten-geld %s %s" % [str(workers[0].get("state")) if workers.size() > 0 else "-", prog.hw[0]])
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
					f96.append("%s -> %s" % [ziel[0], hw_job(prog.hw[0])])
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
		var hb: float = halle.bet(0)
		halle.req_hl_start(0)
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
		halle.req_slot(0, 0)
		if money >= mb2 or halle.jackpot() <= jb or not halle.busy.get(0, false):
			hf.append("slot %s %s" % [fmt(money), fmt(halle.jackpot())])
		await get_tree().create_timer(2.0).timeout
		if halle.busy.get(0, false):
			hf.append("slot-busy")
		mb2 = money
		begegnung.req_begegnung("highfive", "Test")
		if money <= mb2:
			hf.append("highfive")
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
		if absf(money - (mb3 - 4000.0 * geld_s())) > 0.01:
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
		# Update 61: Grosses Finale
		var ff := []
		if finale.stars_for(["a", "b"], ["a"], 100.0) != 2 or finale.stars_for(["a"], ["a"], 10.0) != 3 or finale.stars_for(["a"], ["a"], 1.0e9) != 2:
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
		prog["quest"] = {"z": 1, "n": geschichten.quest_need(1) - 1}
		var qd0 := int(prog.get("quests_done", 0))
		geschichten.on_fell(1)
		if int(prog.get("quests_done", 0)) != qd0 + 1:
			gf.append("auftrag")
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
		var mm1 := money_mult()
		world_event = "nebel"
		if money_mult() < mm1 * 1.29:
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
		# Update 73: Dorf (Bass-Ton, Brot, Brief, Nachtmarkt, Lohn)
		if dorf.bass_note(4) != 28 or dorf.bass_note(3) != 39:
			w6f.append("bass")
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
		gh.karten_start()
		var kopts: Array = gh.pending.get(1, [])
		gh.req_karte(1)
		if kopts.size() != 3 or gh.pending.has(1) or gh.gezogen != 1:
			w6f.append("karten %s" % [kopts])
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
	if not rangtafel.pokale.baum1.visible or not rangtafel.pokale.zone3.visible or rangtafel.pokale.mrd.visible:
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
	var zarg := 8
	for ar in args:
		if ar.begins_with("--zone="):
			zarg = int(ar.substr(7))
	if ("--zone" in args or zarg != 8) and local_player:  # tiefer Wald (Zone 8 oder --zone=N)
		sync_team([0.0, 0, 0, 0, zarg, 0, false, 0, 0.0, [0, 0, 0, 0, 0], false], "")
		local_player.position = _polar(zarg, -PI / 2, 0.0) + Vector3(0, 1, 6)
		local_player.pitch = 0.12
		local_player.yaw = 0.0
	if "--buehne" in args and local_player and dorf:  # Kontrollbild: Band-Halbkreis, Ronny macht Pause (lehnt sich zurueck)
		unlocked_zone = maxi(unlocked_zone, dorf.FINE_ZONE)
		prog["band_aus"] = [] if "--alle_spielen" in args else ["ronny"]  # Figuren-Baukasten: Ronny auch beim Spielen prüfen
		var bx: Transform3D = dorf.anker_xf()
		shot_posen.append(["buehne", func(): _pose(bx * Vector3(-1.5, 2.2, 0), bx * Vector3(5.7, 1.0, 0), -0.12)])
		shot_posen.append(["buehne_seite", func(): _pose(bx * Vector3(1.0, 3.0, 6.5), bx * Vector3(5.5, 0.8, -1.0), -0.3)])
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
			prog.regal = {"harz": 40, "juwel": 3, "kupfer": 12, "eisen": 6, "kristall": 2, "bernstein": 1, "fossil": 1, "tabak": 9}
			await get_tree().create_timer(0.5).timeout
			var rn: Node3D = regal.node
			_pose(rn.global_transform * Vector3(0.6, 0.5, -3.6), rn.global_transform * Vector3(0, 1.2, 0), -0.05)])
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
		shot_posen.append(["umzug", func():
			day_time = 0.4
			var rp: Vector3 = _flat(station_pos.rad)
			_pose(rp + Vector3(3.0, 0.5, 9.0), rp + Vector3(1.0, 0, 3.0), -0.45)
			await get_tree().create_timer(0.3).timeout
			umzug.starten("rad")
			await get_tree().create_timer(0.6).timeout])
		shot_posen.append(["umzug_rot", func():
			var sp: Vector3 = _flat(station_pos.schmiede)
			_pose(sp + Vector3(9.0, 0.5, 5.0), sp + Vector3(0, 0, 0), -0.4)
			await get_tree().create_timer(0.6).timeout
			print("U109POSE umzug_rot ", build_ok, " ", aim_text)])
		shot_posen.append(["umzug_viertel", func():
			_pose(vn.global_transform * Vector3(0, 0.5, -4.0), vn.global_transform * Vector3(0, 0, 2.0), -0.45)
			await get_tree().create_timer(0.6).timeout
			print("U109POSE umzug_viertel ", build_ok, " ", aim_text, " lokal ", vn.global_transform.affine_inverse() * build_pos)
			umzug.fertig()])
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
	if "--upgbild" in args and local_player:  # Kontrollbilder Upgrade-Fenster
		upgf.posen()
	if "--ausbaubild" in args and local_player:  # Kontrollbilder Ausbau-Show
		ausbau.posen()
	if "--u110" in args and local_player and affen and kurs:  # Update 110: Kontrollbilder Affen-Stand, Lärm-Topf, Spritze, Köder, Treffer, Kurs-Tafel
		affen.posen()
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
	if "--u125check" in args and funktionen:
		await funktionen.check()
	if "--u122" in args and local_player and draussen:  # Update 122: Kontrollbilder draußen
		draussen.posen()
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
		shot_posen.append(["bewerber_bank", func():  # Helfer-Plan: Bewerber sitzen auf der Bank am Lagerfeuer
			prog.bew = [{"k": 3, "n": "Ole", "tr": "stark", "gold": false}, {"k": 4, "n": "Ronja", "tr": "flink", "gold": false}, {"k": 2, "n": "Kiki", "tr": "fleissig", "gold": true}]
			await get_tree().create_timer(8.0).timeout  # neue Bewerber laufen erst ins Camp
			var bk: Node3D = hmarkt.bank
			_pose(bk.global_transform * Vector3(0, 0.5, -5.5), bk.global_transform * Vector3(0, 0.9, 0), -0.05)])
	if "--u120" in args and local_player and berufe and berufe.bschule:  # Update 120: Kontrollbilder Berufe + Erkundung
		berufe.posen(shot_posen)
	if "--u120check" in args and berufe:
		await berufe.check()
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
			prog.erf = ["baum1", "baum100", "baum1k", "boss1", "zone3", "zone6", "mio", "blatt", "buch10", "team", "kapi", "basis3"]
			rangtafel.auffrischen()
			_pose(rt.global_transform * (rangtafel.TAFEL + Vector3(0, 0.5, -6.5)), rt.global_transform * (rangtafel.TAFEL + Vector3(0, 2.0, 0)), 0.0)])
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
		shot_posen.append(["zone_tor", func():
			unlocked_zone = maxi(unlocked_zone, 20)
			var t127: Array = zonen.tor_ort(20, 0)
			if not t127.is_empty():
				var bt := Basis(Vector3.UP, float(t127[1]))
				_pose(t127[0] + bt * Vector3(0, 0.5, -9.0), t127[0] + Vector3(0, 3.2, 0), 0.1)
			await get_tree().create_timer(2.5).timeout])
	if "--u127check" in args and zonen:
		await get_tree().create_timer(10.0).timeout
		var n127: Dictionary = zonen.zaehl_orte(true)
		var t127: Array = zonen.pruef_tore(true)
		print("U127CHECK orte ", n127, " tore gut/schlecht ", t127)
	if "--u105check" in args and holzhof:
		await get_tree().create_timer(10.0).timeout
		for z in holzhof.pruef():
			print("U105CHECK ", z.get_path(), " ", z.global_position)
		print("U105CHECK platz ", holzhof.node.global_position, " muehle ", station_pos.muehle)
	if "--u111" in args and local_player and schmiede2 and schmiede2.st:  # Update 106: Kontrollbilder Schmiede mit den Händen + Ego-Hände
		var s106: Node3D = schmiede2.st
		shot_posen.append(["schmiede_karte", func():
			money = 5.0e6
			_pose(s106.global_transform * Vector3(2.5, 0.5, 4.9), s106.global_transform * schmiede2.P_AMBOSS, -0.5)])
		shot_posen.append(["schmiede_esse_karte", func(): _pose(s106.global_transform * Vector3(5.2, 0.5, -0.3), s106.global_transform * schmiede2.P_GLUT, -0.3)])
		shot_posen.append(["amboss_esse", func():
			local_player.position = s106.global_transform * Vector3(3.5, 0.5, 4.0)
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
	if "--lagerbild" in args and local_player and schilder:  # Update 132: Kontrollbilder neues Camp
		schilder.posen(shot_posen)
	if "--u111check" in args and schmiede2:
		await get_tree().create_timer(10.0).timeout
		for z in schmiede2.pruef():
			print("U111CHECK ", z)
		print("U111CHECK fertig schmiede ", station_pos.schmiede)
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
		for k109 in ["rad", "auktion"]:  # Umzug ins Holzfäller-Viertel: passt alles noch (Wege, Deko, Holzhof ...)?
			umzug._sammeln(k109)
			var ziel109 := Vector3.INF
			for lz in [-6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0]:  # erster freier Platz im Viertel (wie ein Spieler ihn sucht)
				for lx in ([-3.0, -1.0] if k109 == "rad" else [7.0, 5.0, 3.0, 1.0, -1.0, -3.0]):
					var q109: Vector3 = viertel.node.global_transform * Vector3(lx, 0, lz)
					if ziel109 == Vector3.INF and umzug.frei(k109, q109, viertel.node.rotation.y + PI) == "" and can_move_station(k109, q109) == "":
						ziel109 = q109
			print("U109CHECK umzug ", k109, " nach ", ziel109, " frei=", ziel109 != Vector3.INF)
			if ziel109 == Vector3.INF:
				continue
			req_move_station(k109, ziel109, viertel.node.rotation.y + PI)
			if k109 == "rad":
				await get_tree().create_timer(1.5).timeout
		await get_tree().create_timer(1.5).timeout
		campwege._bauen()
		viertel.laternen_neu()
		viertel._roden()
		var u109: Array = await preload("res://campcheck.gd").pruef(self)
		for z in u109:
			print("U109CHECK nach-umzug ", z)
		print("U109CHECK umzug-ende ", u109.size() - 1, " Treffer, ohne Weg: ", campwege.ohne_weg, ", rad ", station_pos.rad, " auktion ", station_pos.auktion)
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
	for ar in args:  # Update 55: Kontrollbild Gluecks-Halle-Fenster (--u55halle=Reiter)
		if ar.begins_with("--u55halle=") and local_player:
			money = 25000.0
			halle.tab = int(ar.substr(11))
			halle.hl_local = {"active": true, "card": 12, "bet": 250.0, "mult": 2.6, "streak": 2}
			halle.hl_msg = "D! Richtig, 2 in Folge."
			halle.slot_msg = "3x Melone! x12  +3.000"
			halle.slot_res = [2, 2, 2]
			open_overlay("halle")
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
		req_ping(bp + Vector3(0, 6, 0), "BOSS!")
	if "--gold" in args and local_player:
		local_player.position = SPAWN + Vector3(-6, 0.5, -22)
		local_player.yaw = 0.35
		local_player.pitch = 0.28
		_spawn_random_special("gold", SPAWN + Vector3(-12, -0.5, -36))
		_spawn_random_special("juwel", SPAWN + Vector3(2, -0.5, -40))
	if "--mega" in args and local_player:
		sync_team([5e4, 12, 8, 6, 15, 3, false, 2, 0.0, [3, 2, 1, 0, 0], true, 180, 1, [0]], "")
		local_player.position = mega_pos() + Vector3(0, 1, 48)
		local_player.yaw = 0.0
		local_player.pitch = 0.42
		for i in t_pos.size():  # Sicht freiraeumen
			if tree_pos(i).distance_to(mega_pos()) < 60.0:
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
		tb_tab = 1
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
	if "--joy" in args and mobile:
		joy_idx = 99
		joy_center = Vector2(190, 530)
		_joy_move(Vector2(250, 490))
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
	if "--faehig" in args and local_player:
		sync_team([9.0e5, 40, 8, 6, 8, 3, false, 2, 0.0, [3, 2, 1, 0, 0, 0, 0, 0], true, 120, 2, [0]], "")
		for k in ABILITIES:
			prog[k] = 1
		var fp := SPAWN + Vector3(6, 0.5, -34)
		local_player.position = fp
		local_player.yaw = 0.3
		local_player.pitch = -0.3
		ab_cd["ab_sog"] = Time.get_ticks_msec() + 23000
		var abk := "ab_abprall" if "--abprall" in args else "ab_wirbel"
		get_tree().create_timer(2.3 if abk == "ab_abprall" else 2.45).timeout.connect(func():
			req_ability(abk)
			ab_cd[abk] = Time.get_ticks_msec() + 18000)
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
		req_song("Ode an die Freude", juke.text_notes(juke.SONGS[2].n, 140))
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
				local_player.position = mega_pos() + Vector3(10, 0.5, 18)
				build_all_near(local_player.position)
				local_player.yaw = atan2(-(-10.0), -(-18.0)) * 1.0
				local_player.pitch = 0.4
				mega_phase(3)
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
				prog.pfad.p = 95.0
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
			band_t.sing = 9.0
			band_t.flute = 9.0
			band_t.shake = 9.0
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
				drum_hit[0] = 99.0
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
			local_player.global_position = _flat(s0.pos) + Vector3(0, 1, s0.r + 9.0)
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
					finale.on_mega_hp(MEGA_HP * 0.43)
				"--u61flug":
					ende_who = local_player.player_name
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
	if "--u78lane" in args:  # Update 78: Notenbahn kurz vor dem Bild starten
		play_song("Ode an die Freude", juke.text_notes(juke.SONGS[2].n, 140), "Test")
		dorf.starte()
		dorf.shot_now = int(dorf.m_noten[3][0]) - 600  # Bild-Rechner ist langsam: Zeit fuer die Bahn einfrieren
		dorf.m_noten[0][2] = 1
		dorf.m_noten[1][2] = 1
		dorf.m_noten[2][2] = 2
		dorf.m_combo = 2
		dorf._fb("PERFEKT!")
		lumi_talk_t = 0.0
		await get_tree().process_frame
		await get_tree().process_frame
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
	if handwerk:
		await handwerk.shot(args)  # Update 113: --u113 Kontrollbilder, --u113check
	for po in shot_posen:  # Update 99b: mehrere Kontrollbilder in einem Lauf (die Welt lädt nur einmal)
		await (po[1] as Callable).call()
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


func _animate_helpers() -> void:
	var d := get_process_delta_time()
	for h in helper_nodes:
		h.t += d * 7.0
		if h.arm:
			h.arm.rotation.x = absf(sin(h.t)) * 1.4 - 0.2
		h.node.position.y = absf(sin(h.t * 0.5)) * 0.05


# ---------------------------------------------------------------- Sammelbuch, Tagesaufgaben, Login-Bonus, Combo
# Alles host-seitig im Team-Spielstand ("prog"). Das Sammelbuch bleibt auch nach dem Prestige.

const QUEST_TYPES := {
	"baeume": {"text": "Fälle %d Bäume", "base": 60.0},
	"holz": {"text": "Liefere %d Holz ab", "base": 120.0},
	"affen": {"text": "Hau %d Affen K.O.", "base": 4.0},
	"geld": {"text": "Verdiene %s Geld", "base": 0.0},
	"special": {"text": "Fälle %d Gold- oder Bossbaum", "base": 1.0},
}
const STREAK_GIFTS := ["", "kokos", "melone", "kokos", "banane", "melone", "juwel", "gold"]
var prog := {}
var combo := {}  # peer -> [anzahl, letzter_treffer_ms]
var domino_count := {}
var my_combo := 0
var my_combo_t := 0.0


func _prog_default() -> Dictionary:
	return {"book": {}, "quests": [], "qday": "", "streak": 0, "lday": "", "lager_v": LP.VERSION}


func _today() -> String:
	return Time.get_date_string_from_system()


## Alle Eintraege des Sammelbuchs: [Schluessel, Name, Icon]
func book_entries() -> Array:
	var out := []
	for z in range(1, ZONES.size()):
		out.append(["holz_%d" % z, ZONES[z].wood, "riesenpilz" if z > MAX_ZONE else "tool0"])
	out.append(["inseln", "Mit dem Floss zu den Inseln", "floss"])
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
	out.append(["gross", "Grossauftrag geschafft", "auftrag"])
	for k in ITEMS:
		out.append(["item_" + k, ITEMS[k].name, "item_" + k if ResourceLoader.exists("res://icons/item_%s.png" % k) else ""])
	for i in WEAPONS.size():
		out.append(["waffe_%d" % i, WEAPONS[i].name, str(WEAPONS[i].model).to_lower()])
	for i in HELPERS.size():
		out.append(["helfer%d" % i, HELPERS[i].name, "helfer%d" % i])
	return out


func book_mult() -> float:
	return 1.0 + 0.02 * prog.get("book", {}).size()  # jeder Eintrag +2 % Geld, fuer immer


func book_add(key: String) -> void:
	if not multiplayer.is_server() or prog.get("book", {}).has(key):
		return
	prog.book[key] = 1
	var nm := key
	for e in book_entries():
		if e[0] == key:
			nm = e[1]
	notify.rpc("NEU IM SAMMELBUCH: %s!  (+2%% Geld für immer, jetzt +%d%%)" % [nm, prog.book.size() * 2])
	sync_prog.rpc(prog)
	play_fanfare.rpc()


@rpc("authority", "call_local", "reliable")
func play_fanfare() -> void:
	play_sfx("coin", null, 0.0, 1.5)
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
		overlay_auffrischen()  # Sync kommt oft: nicht sofort unter der Maus umbauen
	_geheim_visual()
	_wappen_visual()


## Host: einmal pro Kalendertag neue Aufgaben + Login-Bonus mit Serie
func _prog_day_check() -> void:
	if not in_game or not multiplayer.is_server():
		return
	var today := _today()
	if prog.qday != today:
		prog.qday = today
		prog.quests = _new_quests()
	_ensure_orders()
	if prog.lday != today:
		var yesterday := Time.get_date_string_from_unix_time(Time.get_unix_time_from_system() - 86400)
		prog.streak = (int(prog.streak) + 1) if prog.lday == yesterday else 1
		prog.lday = today
		var day := (int(prog.streak) - 1) % 7 + 1
		var gift := zone_value(unlocked_zone) * 4.0 * day * mill_mult()
		money += gift
		var item: String = STREAK_GIFTS[day]
		for peer in _all_peers():
			_give(peer, item, 1 if day < 7 else 2)
		_send_team(0, "TAGES-BONUS Tag %d (Serie: %d Tage)! +%s Geld und %s für alle. Morgen gibt's mehr!" % [day, int(prog.streak), fmt(gift), ITEMS[item].name])
		play_fanfare.rpc()
	sync_prog.rpc(prog)


func _all_peers() -> Array:
	var out := []
	for pl in players_node.get_children():
		out.append(pl.peer_id)
	return out


func _new_quests() -> Array:
	var keys := QUEST_TYPES.keys()
	keys.shuffle()
	var out := []
	for k in keys.slice(0, 3):
		var goal: float = QUEST_TYPES[k].base * (1.0 + 0.15 * unlocked_zone)
		if k == "geld":
			goal = zone_value(unlocked_zone) * 400.0 * mill_mult()
		elif k == "special":
			goal = 1.0
		goal = ceilf(goal)
		out.append({"type": k, "goal": goal, "have": 0.0, "claimed": false,
			"reward": zone_value(unlocked_zone) * 10.0 * mill_mult()})
	return out


func quest_text(q: Dictionary) -> String:
	var t: String = QUEST_TYPES[q.type].text
	return t % (fmt(q.goal) if q.type == "geld" else int(q.goal))


func prog_event(kind: String, amount: float) -> void:
	if not multiplayer.is_server() or prog.is_empty():
		return
	var changed := false
	_auf_event(kind, amount)  # Update 42: Grossauftrag und Jahreszeiten-Pfad
	if kind == "baeume":
		changed = _add_xp(amount * (1.0 + 0.1 * u("xp")))  # Update 115: 1 XP je Baum, nicht mehr mal Zone
	elif kind == "geld":
		changed = _milestone_check(amount)
	for q in prog.get("quests", []):
		if q.type == kind and q.have < q.goal:
			q.have = minf(q.goal, q.have + amount)
			changed = true
			if q.have >= q.goal:
				notify.rpc("AUFGABE GESCHAFFT: %s! Belohnung im Inventar [Tab] abholen." % quest_text(q))
				play_fanfare.rpc()
	if changed and (kind != "geld" or Engine.get_process_frames() % 60 == 0):
		sync_prog.rpc(prog)


@rpc("any_peer", "call_local", "reliable")
func req_claim_quest(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= prog.get("quests", []).size():
		return
	var q: Dictionary = prog.quests[i]
	if q.claimed or q.have < q.goal:
		return
	q.claimed = true
	money += float(q.reward)
	var all_done := true
	for o in prog.quests:
		all_done = all_done and o.claimed
	if all_done:  # alle drei: Bonus-Truhe
		for peer in _all_peers():
			_give(peer, "gold", 1)
		_send_team(0, "Alle Tagesaufgaben geschafft! +%s Geld und eine Goldene Frucht für jeden!" % fmt(float(q.reward)))
	else:
		_send_team(0, "Aufgabe abgeholt: +%s Geld!" % fmt(float(q.reward)))
	sync_prog.rpc(prog)


## Combo: wer schnell hintereinander trifft, haut staerker (bis +50 %)
const COMBO_STEP := 0.005


func _combo_hit(peer: int, now: int) -> float:
	var c: Array = combo.get(peer, [0, 0])
	c[0] = (int(c[0]) + 1) if now - int(c[1]) < 2500 else 1
	c[1] = now
	combo[peer] = c
	_record("combo", float(c[0]), peer)
	if int(c[0]) >= 5:
		if peer == 1:
			show_combo(int(c[0]))
		else:
			show_combo.rpc_id(peer, int(c[0]))
	return 1.0 + minf(int(c[0]), 50 + 10 * u("combo")) * COMBO_STEP  # v33: halb so stark, max +25 %


@rpc("authority", "unreliable")
func show_combo(n: int) -> void:
	my_combo = n
	my_combo_t = 2.5
	if combo_label:
		combo_label.text = "COMBO x%d\n+%d%% Schaden" % [n, int(minf(n, 50 + 10 * u("combo")) * COMBO_STEP * 100.0)]
		combo_label.visible = true
		combo_label.pivot_offset = combo_label.size / 2.0
		combo_label.scale = Vector2.ONE * 1.35
		create_tween().tween_property(combo_label, "scale", Vector2.ONE, 0.15)
		if n % 10 == 0:
			play_sfx("coin", null, -4.0, 1.0 + n / 50.0)


func _combo_tick(delta: float) -> void:
	if my_combo_t > 0.0:
		my_combo_t -= delta
		if my_combo_t <= 0.0 and combo_label:
			combo_label.visible = false


## Inventar-Teil: Tagesaufgaben + Sammelbuch
func _fill_prog(parent: Node, part := "") -> void:
	if part != "buch":
		_fill_quests(parent)
	if part != "aufgaben":
		_fill_book(parent)


func _fill_quests(parent: Node) -> void:
	_lbl(parent, 20, Color(1, 0.85, 0.3)).text = "Tagesaufgaben   (Serie: %d Tage)" % int(prog.get("streak", 0))
	var qs: Array = prog.get("quests", [])
	for i in qs.size():
		var q: Dictionary = qs[i]
		var r := _row(parent)
		var l := _lbl(r, 16)
		l.text = "%s   %s / %s" % [quest_text(q), fmt(q.have) if q.type == "geld" else str(int(q.have)), fmt(q.goal) if q.type == "geld" else str(int(q.goal))]
		l.custom_minimum_size = Vector2(330, 0)
		var bar := ProgressBar.new()
		bar.max_value = q.goal
		bar.value = q.have
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(120, 16)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(bar)
		if q.claimed:
			_lbl(r, 15, Color(0.6, 1, 0.6)).text = "abgeholt"
		else:
			var idx := i
			var b := _btn(r, "Abholen %s" % fmt(float(q.reward)), q.have >= q.goal, func(): req_claim_quest.rpc_id(1, idx))
			b.theme_type_variation = "SmallButton"


func _fill_book(parent: Node) -> void:
	var entries := book_entries()
	_lbl(parent, 20, Color(1, 0.85, 0.3)).text = "Sammelbuch  %d / %d   (+%d%% Geld für immer)" % [prog.get("book", {}).size(), entries.size(), prog.get("book", {}).size() * 2]
	var grid := GridContainer.new()
	grid.columns = 12
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	parent.add_child(grid)
	for e in entries:
		var found: bool = prog.get("book", {}).has(e[0])
		var cell := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(1, 0.85, 0.35, 0.35) if found else Color(0, 0, 0, 0.35)
		st.set_corner_radius_all(6)
		cell.add_theme_stylebox_override("panel", st)
		cell.custom_minimum_size = Vector2(40, 40)
		cell.tooltip_text = e[1] if found else "???"
		grid.add_child(cell)
		var tex := icon_tex(e[2]) if e[2] != "" else null
		if found and tex:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(36, 36)
			cell.add_child(tr)
		else:
			var l := _lbl(cell, 18, Color(1, 0.95, 0.8) if found else Color(0.6, 0.6, 0.6))
			l.text = e[1].left(2) if found else "?"
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


# ---------------------------------------------------------------- Welt-Ereignisse (alle 6-10 Minuten)

const EVENTS := {
	"rausch": {"name": "HOLZRAUSCH", "text": "60 Sekunden lang ist alles Holz DOPPELT so viel wert!", "secs": 60.0},
	"goldregen": {"name": "GOLDREGEN", "text": "Goldene Blätter fallen vom Himmel. Sammelt das Goldholz ein!", "secs": 45.0},
	"gewitter": {"name": "GEWITTER", "text": "Blitze fällen Bäume! Steht nicht drunter... oder doch, für Domino!", "secs": 70.0},
	"meteor": {"name": "METEORIT", "text": "Ein Stern ist im Wald eingeschlagen! Folgt dem Punkt: dort wächst ein Goldbaum.", "secs": 60.0},
	"erdbeben": {"name": "ERDBEBEN", "text": "Die Erde bebt! Bäume rund um euch werden locker und brauchen nur noch halb so viele Schläge.", "secs": 40.0},
	"ausbruch": {"name": "VULKANAUSBRUCH", "text": "Der Vulkan spuckt glühende Steine! Sie kühlen zu wertvollem Obsidian ab. Lauft hin und sammelt!", "secs": 75.0},
	"nebel": {"name": "NEBELTAG", "text": "Dichter Nebel! Der Händler zahlt 30 % mehr für alles Holz. Bleibt zusammen.", "secs": 120.0},
	"finsternis": {"name": "SONNENFINSTERNIS", "text": "Der Mond schiebt sich vor die Sonne! Kurz ist Nacht: Nachtschicht-Bonus für alle.", "secs": 70.0},
	"affenparty": {"name": "AFFEN-PARTY", "text": "Die Affen feiern auf dem Festplatz! Alle verdienen 20 % mehr.", "secs": 60.0},
	"regen": {"name": "DSCHUNGELREGEN", "text": "Überall spriessen Pilze aus dem Boden. Sammeln! Ganz selten: Goldpilze.", "secs": 90.0},
}
var world_event := ""
var event_left := 0.0
var event_acc := 420.0
var event_fx_acc := 0.0
var rain: CPUParticles3D
var event_flash := 0.0
var rain_mode := ""


func _event_tick(delta: float) -> void:
	if world_event == "":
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
			meteor_fx.rpc(mp, 2.2)
			_spawn_random_special("gold", mp)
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
	notify_local("%s!  %s" % [EVENTS[k].name, EVENTS[k].text])
	show_banner(EVENTS[k].name, EVENTS[k].text)
	play_sfx("fanfare", null, -4.0)


@rpc("authority", "call_local", "unreliable")
func lightning(pos: Vector3) -> void:
	event_flash = 1.0
	play_sfx("fall", pos, 4.0, 0.45)
	play_sfx("crit", pos, 0.0, 0.5)
	var bolt := MeshInstance3D.new()
	bolt.mesh = _cyl(0.15, 0.4, 40.0, 5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 0.9, 1.0)
	m.emission_enabled = true
	m.emission = Color(0.7, 0.8, 1.0)
	m.emission_energy_multiplier = 6.0
	bolt.material_override = m
	bolt.position = pos + Vector3(0, 20, 0)
	add_child(bolt)
	get_tree().create_timer(0.18).timeout.connect(bolt.queue_free)


## Regen/Goldblaetter um den Spieler, dunkler Himmel und Blitz-Licht
func _event_visuals() -> void:
	if rain == null:
		rain = CPUParticles3D.new()
		rain.amount = 500
		rain.lifetime = 1.2
		rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		rain.emission_box_extents = Vector3(18, 1, 18)
		rain.direction = Vector3.DOWN
		rain.spread = 4.0
		rain.initial_velocity_min = 18.0
		rain.initial_velocity_max = 22.0
		rain.gravity = Vector3(0, -10, 0)
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.5, 0.03)
		rain.mesh = bm
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.albedo_color = Color(0.7, 0.8, 1.0, 0.55)
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rain.material_override = rm
		rain.emitting = false
		add_child(rain)
	var on: bool = in_game and (world_event in ["gewitter", "regen"] or (draussen != null and draussen.klima.regnet()))  # Update 122: Regenzeit
	rain.emitting = on
	if on and local_player and is_instance_valid(local_player):
		rain.global_position = local_player.global_position + Vector3(0, 16, 0)
	if on and rain_mode != world_event:
		rain_mode = world_event  # nur beim Wechsel umstellen: amount/lifetime setzen startet die Partikel neu
		(rain.material_override as StandardMaterial3D).albedo_color = Color(0.75, 0.82, 1.0, 0.7)
	_goldregen_visuals(in_game and world_event == "goldregen")
	if leaf_shader:  # Update 57: Sturm schuettelt die Kronen, langsam ueberblenden
		var wt: float = {"gewitter": 2.6, "regen": 1.6}.get(world_event, 1.0) + (welt3.boe_wind() if welt3 else 0.0)  # Update 91: Boeen
		wind_now = move_toward(wind_now, wt, get_process_delta_time() * 0.6)
		leaf_shader.set_shader_parameter("wind", wind_now)
		leaf_cone.set_shader_parameter("wind", wind_now)
	if world_event == "regen" or (world_event == "" and draussen and draussen.klima.regnet()):
		sun.light_energy *= 0.6
	if world_event == "gewitter":
		sun.light_energy *= 0.3
		env_res.ambient_light_energy *= 0.55
		sky_res.sky_top_color = sky_res.sky_top_color.lerp(Color(0.12, 0.13, 0.17), 0.85)
		sky_res.sky_horizon_color = sky_res.sky_horizon_color.lerp(Color(0.28, 0.3, 0.34), 0.85)
		sky_res.ground_horizon_color = sky_res.sky_horizon_color
		env_res.fog_light_color = env_res.fog_light_color.lerp(Color(0.25, 0.27, 0.32), 0.85)
	if event_flash > 0.0:
		event_flash = maxf(0.0, event_flash - get_process_delta_time() * 4.0)
		env_res.ambient_light_energy += event_flash * 3.0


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
	gold_light = move_toward(gold_light, 1.0 if on else 0.0, get_process_delta_time() * 0.5)
	if gold_light > 0.0:  # warmes goldenes Licht, langsam ein- und ausgeblendet
		sun.light_color = sun.light_color.lerp(Color(1.0, 0.8, 0.45), 0.6 * gold_light)
		env_res.ambient_light_color = env_res.ambient_light_color.lerp(Color(1.0, 0.85, 0.5), 0.35 * gold_light)
		sky_res.sky_horizon_color = sky_res.sky_horizon_color.lerp(Color(1.0, 0.78, 0.4), 0.5 * gold_light)
		sky_res.ground_horizon_color = sky_res.sky_horizon_color
		env_res.fog_light_color = env_res.fog_light_color.lerp(Color(1.0, 0.82, 0.5), 0.45 * gold_light)


## Grosses Banner oben in der Mitte (Ereignisse)
var banner_bis := 0


func show_banner(title: String, sub: String) -> void:
	if ui_root == null:
		return
	if overlay_layer and overlay_layer.visible:  # v17: kein Banner quer ueber ein offenes Menue
		notify_local(title + "  " + sub)
		return
	var warte := maxi(0, banner_bis - Time.get_ticks_msec())
	banner_bis = Time.get_ticks_msec() + warte + 5200  # Update 87: Banner nacheinander, Meldungen warten solange
	if warte > 0:
		await get_tree().create_timer(warte / 1000.0).timeout
	var pc := PanelContainer.new()
	var bsb := hud_sb(16)  # Update 87: im Stil der neuen Anzeige statt Holzschild
	bsb.bg_color = Color(0.05, 0.07, 0.05, 0.88)
	bsb.border_color = Color(1, 0.78, 0.25)
	bsb.border_width_bottom = 4
	bsb.set_corner_radius_all(14)
	bsb.content_margin_left = 34
	bsb.content_margin_right = 34
	pc.add_theme_stylebox_override("panel", bsb)
	var v := VBoxContainer.new()
	pc.add_child(v)
	var t := _lbl(v, 40, Color(1, 0.8, 0.2))
	t.text = title
	t.add_theme_font_override("font", font_bold)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var l := _lbl(v, 18)
	l.text = sub
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_root.add_child(pc)
	pc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	pc.position.y = -160
	var tw := create_tween()
	tw.tween_property(pc, "position:y", 130.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(4.0)
	tw.tween_property(pc, "modulate:a", 0.0, 0.6)
	tw.tween_callback(pc.queue_free)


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
const PARROT_TALK := ["Kraaa! Holz! Holz!", "Paco will Kekse!", "Fleissig, fleissig!", "Kraaa! Reich werden!", "Achtung, Affe!", "Noch ein Baum! Noch einer!",
	"Paco ist der Beste!", "Domino! Domino!", "Krraa... Säge laut!", "Gold glänzt! Kraa!"]
var parrots := {}      # peer -> {node, wl, wr, label, fly_to, t, talk}
var parrot_acc := 3.0


func papagei_lvl() -> int:
	return int(prog.get("papagei", 0))


func papagei_price() -> float:
	return 1500.0 * pow(12.0, papagei_lvl()) * geld_s()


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
			if drops[id].type != "holz":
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
				_parrot_say(pa, PARROT_TALK[randi() % PARROT_TALK.size()])
	for peer in parrots.keys():
		if _player(peer) == null:
			parrots[peer].node.queue_free()
			parrots.erase(peer)


# ---------------------------------------------------------------- Version 12: Angelteich

const FISH_TABLE := [["stiefel", 0.15, 0.0], ["fisch", 0.6, 1.0], ["kugelfisch", 0.2, 3.0], ["goldfisch", 0.05, 12.0]]  # v29: Angeln war besser als Holzhacken  # Art, Chance, Geld x Zonenwert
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
	_lbl(overlay_body, 17).text = "Wirf die Angel aus und warte. Wenn es beisst: SCHNELL ziehen!\nBarsch, Kugelfisch, ganz selten ein Goldfisch... oder ein alter Stiefel. Nachts beissen Goldfische doppelt so oft."
	if fish_msg != "":
		_lbl(overlay_body, 20, Color(1, 0.85, 0.3)).text = fish_msg
	var b: Button
	match fish_state:
		"":
			b = _btn(overlay_body, "Angel auswerfen", true, func():
				fish_state = "wait"
				fish_t = randf_range(1.5, 4.5)
				fish_msg = ""
				_fill_overlay())
		"wait":
			_lbl(overlay_body, 22, Color(0.7, 0.85, 1.0)).text = "~ ~ ~  Warte auf einen Biss...  ~ ~ ~"
			b = _btn(overlay_body, "Ziehen", true, func():
				fish_state = ""
				fish_msg = "Zu früh gezogen! Der Fisch ist weg."
				_fill_overlay())
		"bite":
			_lbl(overlay_body, 30, Color(1, 0.4, 0.3)).text = "!!! ES BEISST !!!"
			b = _btn(overlay_body, "JETZT ZIEHEN!", true, func():
				fish_state = ""
				fish_msg = ""
				req_fish.rpc_id(1)
				_fill_overlay())
	b.custom_minimum_size = Vector2(320, 70)
	b.icon = icon_tex("item_fisch")
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 48)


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
	play_sfx("pop", fish_spot, -4.0, 0.6)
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
			play_sfx("pop", fish_bob.global_position, 0.0, 1.4)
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
				fish_t = randf_range(2.5, 7.0)
		"wait":
			if fish_t <= 0.0:
				fish_state = "bite"
				fish_t = 0.9 + 0.1 * u("angel") if UPGRADES.has("angel") else 0.9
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
	if night and r < 0.05:  # nachts doppelt so viele Goldfische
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
	var bonus := zone_value(unlocked_zone) * mult * mill_mult() * (1.0 + 0.03 * role_lvl(sender, "angler"))
	money += bonus
	_give(sender, f, 1)
	book_add("item_" + f)
	_role_xp(sender, "angler", 3.0)
	_pfad_add(2.0)
	if f == "stiefel":
		_tell(sender, "Ein alter Stiefel... naja. Immerhin fürs Sammelbuch!")
	elif f == "ente":
		_send_team(0, "QUIETSCH! %s hat eine Gummi-Ente geangelt!" % _pname(sender))
	elif f == "goldfisch":
		_send_team(0, "%s hat einen GOLDFISCH geangelt! +%s Geld!" % [_pname(sender), fmt(bonus)])
		play_fanfare.rpc()
	else:
		_tell(sender, "%s gefangen! +%s Geld" % [ITEMS[f].name, fmt(bonus)])


# ---------------------------------------------------------------- Version 13: Erfinder-Werkstatt (viele Stufen-Upgrades), Holzfaeller-Level, Meilensteine

const UPG_CATS := ["Werkzeug", "Sammeln", "Mühle", "Bewegung", "Boost", "Automatik", "Allgemein"]
## key: [Kategorie, Name, Effekt pro Stufe, Icon, Max, Grundpreis, Preisfaktor, ab Zone, Voraussetzung [key, Stufe] oder []]
const UPGRADES := {
	"schaerfe": [0, "Scharfe Schneide", "+8 % Schaden", "tool3", 25, 80.0, 1.55, 1, []],
	"tempo": [0, "Schneller Schwung", "2.5 % schneller hacken", "tool2", 10, 400.0, 2.2, 1, ["schaerfe", 2]],
	"kritkraft": [0, "Wucht-Treffer", "Kritische Treffer +0.25x", "t_krit", 12, 1500.0, 2.0, 1, ["schaerfe", 4]],
	"combo": [0, "Combo-Meister", "Combo geht 5 % höher", "tool5", 10, 5000.0, 2.1, 2, ["tempo", 2]],
	"domino": [0, "Domino-Kraft", "Fallende Bäume reissen andere mit: jede Stufe dickere Bäume und ein Glied mehr", "tool6", 8, 2500.0, 2.6, 1, ["schaerfe", 3]],
	"taschen": [1, "Extra-Taschen", "+2 Plätze im Rucksack", "st_rucksack", 20, 120.0, 1.6, 1, []],
	"doppelt": [1, "Doppel-Stamm", "+4 % Chance auf einen Extra-Stamm", "tool0", 15, 900.0, 1.9, 1, ["taschen", 2]],
	"glueck": [1, "Gluecks-Buendel", "+1 % Chance: Stamm ist 10x wert", "t_gold", 15, 3000.0, 2.0, 1, ["doppelt", 2]],
	"goldnase": [1, "Goldnase", "+0.5 % Chance: Baum spuckt Münzregen (20x Holzwert)", "t_gold", 10, 15000.0, 2.1, 3, ["glueck", 2]],
	"magnetplus": [1, "Super-Magnet", "+0.6 m Magnet-Reichweite", "t_magnet", 10, 2500.0, 2.0, 2, []],
	"preis": [2, "Feiner Schliff", "+6 % Holzpreis", "st_muehle", 30, 150.0, 1.5, 1, []],
	"nachtschicht": [2, "Nachtzuschlag", "+10 % Nacht-Bonus", "t_offline", 10, 2000.0, 1.9, 1, ["preis", 3]],
	"zinsen": [2, "Holz-Bank", "Jede Minute 0.2 % Zinsen", "st_truhe", 10, 50000.0, 2.5, 3, ["preis", 8]],
	"laufen": [3, "Flinke Stiefel", "+4 % Laufgeschwindigkeit", "item_stiefel", 12, 300.0, 1.9, 1, []],
	"sprung": [3, "Sprungfedern", "+6 % Sprunghöhe", "t_zone", 8, 800.0, 2.0, 1, ["laufen", 2]],
	"doppelsprung": [3, "Doppelsprung", "In der Luft nochmal springen", "t_zone", 1, 6000.0, 1.0, 2, ["sprung", 3]],
	"pilzflug": [3, "Pilz-Trampolin", "Sprungpilze schleudern 15 % höher", "t_zone", 5, 2500.0, 2.0, 2, []],
	"fruchtzeit": [4, "Lange Wirkung", "Früchte wirken 15 % länger", "st_werkbank", 10, 1200.0, 1.9, 1, []],
	"goldfrucht": [4, "Goldene Ernte", "+20 % mehr Früchte aus Kronen", "t_gold", 10, 8000.0, 2.0, 2, ["fruchtzeit", 2]],
	"ereignis": [4, "Wetter-Magie", "Welt-Ereignisse dauern 15 % länger", "st_portal", 8, 30000.0, 2.2, 2, []],
	"affenfreund": [5, "Affenfreund", "Affen klauen 6 % seltener", "affe", 10, 4000.0, 2.0, 2, []],
	"laune": [5, "Gute Laune", "Helfer werden 4 % langsamer müde", "helfer0", 5, 2000.0, 2.0, 1, []],  # Update 106: statt "Antreiber"
	"papagei": [5, "Flinker Paco", "Papagei fliegt 0.3 s öfter", "papagei", 8, 20000.0, 2.3, 2, []],
	"xp": [6, "Lernfaehig", "+10 % Holzfäller-XP", "st_trophaeen", 15, 600.0, 1.8, 1, []],
	"rabatt": [6, "Feilscher", "Upgrades hier 2 % billiger", "st_auktion", 10, 5000.0, 2.3, 1, ["xp", 2]],
}
const MILESTONES := [1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11, 1e12, 1e13, 1e14, 1e15, 1e16, 1e18, 1e20]
var upg_tab := 0
var xp_bar: ProgressBar
var xp_label: Label
var interest_acc := 60.0


func u(k: String) -> int:
	return int(prog.get("upg", {}).get(k, 0))


func upg_price(k: String) -> float:
	var d: Array = UPGRADES[k]
	return float(d[5]) * pow(float(d[6]), u(k)) * (1.0 - 0.02 * u("rabatt")) * geld_s()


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
	if not stationen and unlocked_zone < int(d[7]):
		return "Ab Zone %d" % int(d[7])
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
		_tell(_sender(), "Nicht genug Geld! Ihr braucht %s." % fmt(price))
		return
	money -= price
	if not prog.has("upg"):
		prog.upg = {}
	prog.upg[k] = u(k) + 1
	if meinbaum:
		meinbaum.gekauft(_pname(_sender()), k)  # Update 102: dein Baum bekommt einen Kristall
		sync_prog.rpc(prog)
	buy_fx.rpc("upg")
	haende.kauf.rpc_id(_sender(), "upg")  # Update 106
	_send_team(0, "%s: %s Stufe %d" % [_pname(_sender()), UPGRADES[k][1], u(k)])
	gh.upg_moment.rpc(k, u(k))  # Update 81: grosser Moment mit Vorher -> Nachher
	if u(k) % 5 == 0:
		gh.karten_start()


func _fill_upgrades() -> void:
	overlay_title.text = "ERFINDER-WERKSTATT      Team-Geld: " + fmt(money)
	var tabs := _row(overlay_body)
	for i in UPG_CATS.size():
		var n := 0
		var can := 0
		for k in UPGRADES:
			if int(UPGRADES[k][0]) == i:
				n += u(k)
				can += 1 if upg_lock(k) == "" and money >= upg_price(k) else 0
		var tb := _btn(tabs, UPG_CATS[i] + ("  (%d)" % can if can > 0 else ""), true, func():
			upg_tab = i
			_fill_overlay())
		tb.custom_minimum_size = Vector2(0, 46)
		tb.theme_type_variation = "TabButton"
		if i == upg_tab:
			tb.add_theme_stylebox_override("normal", ui_sb("tab_on", Vector4(18, 9, 18, 15), Vector4(18, 6, 18, 14)))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	overlay_body.add_child(grid)
	for k in UPGRADES:
		var d: Array = UPGRADES[k]
		if int(d[0]) != upg_tab:
			continue
		var lock := upg_lock(k)
		var card := _card(grid, "card_max" if lock == "MAX" else ("card" if lock == "" else "card_off"))
		card.custom_minimum_size = Vector2(290, 0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if lock == "" and money >= upg_price(k):  # kaufbare Karten glimmen golden
			var tw := card.create_tween().set_loops()
			tw.tween_property(card, "self_modulate", Color(1.12, 1.08, 0.9), 0.7)
			tw.tween_property(card, "self_modulate", Color.WHITE, 0.7)
		var v := VBoxContainer.new()
		card.add_child(v)
		var top := _row(v)
		var ic := TextureRect.new()
		ic.texture = icon_tex(d[3])
		ic.custom_minimum_size = Vector2(52, 52)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top.add_child(ic)
		var tl := _lbl(top, 17, INK)
		tl.add_theme_font_override("font", font_bold)
		tl.add_theme_constant_override("outline_size", 0)
		tl.text = "%s\nStufe %d / %d" % [d[1], u(k), int(d[4])]
		var dl := _lbl(v, 14, INK.lightened(0.15))
		dl.add_theme_constant_override("outline_size", 0)
		dl.text = str(d[2]) + " pro Stufe"
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Feinschliff: lange Texte machen die Karte nicht breiter als den Bildschirm
		dl.custom_minimum_size.x = 260
		var pips := ProgressBar.new()  # Fortschritt bis Max
		pips.custom_minimum_size = Vector2(0, 10)
		pips.show_percentage = false
		pips.max_value = int(d[4])
		pips.value = u(k)
		var pf := StyleBoxFlat.new()
		pf.bg_color = Color(1, 0.75, 0.25)
		pf.set_corner_radius_all(4)
		var pb := StyleBoxFlat.new()
		pb.bg_color = Color(0, 0, 0, 0.45)
		pb.set_corner_radius_all(4)
		pips.add_theme_stylebox_override("fill", pf)
		pips.add_theme_stylebox_override("background", pb)
		v.add_child(pips)
		if lock == "":
			var b := _btn(v, "Kaufen  %s" % fmt(upg_price(k)), money >= upg_price(k), func(): req_upg.rpc_id(1, k))
			b.custom_minimum_size = Vector2(0, 36)
		else:
			var ll := _lbl(v, 15, Color(0.2, 0.45, 0.1) if lock == "MAX" else Color(0.6, 0.22, 0.1))
			ll.text = ("Gesperrt: " if lock != "MAX" else "") + lock
			ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ll.custom_minimum_size = Vector2(260, 36)
			ll.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var total := 0
	for k in UPGRADES:
		total += u(k)
	_lbl(overlay_body, 14, Color(0.8, 0.85, 0.75)).text = "Upgrades gekauft: %d.  Sie gelten fürs ganze Team und starten bei einer Neuen Saison wieder bei 0." % total


## Update 115: Holzfäller-Level 1 bis 50 (Team, intern prog.lvl 0..49). XP = gefällte Bäume. Jede Zone braucht ein Level.
const MAX_LVL := 50


func xp_need(lv: int) -> float:
	return roundf(120.0 * pow(1.12, lv))  # Update 115: 1 XP je gefälltem Baum (auch Domino); Level 18 ~6700 Bäume


## Angezeigtes Level, das Zone z braucht (Zone 2 ab Level 2, Zone 25 ab Level 48)
func lvl_fuer_zone(z: int) -> int:
	return 1 if z <= 1 else 2 * (z - 1)


func lvl_fehlt(z: int) -> int:
	return maxi(0, lvl_fuer_zone(z) - (int(prog.get("lvl", 0)) + 1))


## Host: Holzfaeller-Level (Team). Jedes Level +1 Werte-Punkt für jeden, alle 5 Level eine Axt für jeden.
func _add_xp(amount: float) -> bool:
	prog.xp = float(prog.get("xp", 0.0)) + amount
	var lv := int(prog.get("lvl", 0))
	var up := false
	while float(prog.xp) >= xp_need(lv) and lv < MAX_LVL - 1:
		prog.xp = float(prog.xp) - xp_need(lv)
		lv += 1
		up = true
		var gift := zone_value(unlocked_zone) * 20.0 * mill_mult()  # Update 115: kleines Geschenk, Geld ist nicht mehr der Antrieb
		money += gift
		var extra := ""
		if (lv + 1) % 5 == 0:
			for pl in players_node.get_children():
				_give(pl.peer_id, "gold", 1)
			beute.level_kiste(lv + 1)
			extra = " + eine neue Axt für jeden"
		var nz := unlocked_zone + 1
		var zt := ("  ·  Zone %d ist jetzt erlaubt!" % nz) if nz <= MAX_ZONE and lvl_fuer_zone(nz) == lv + 1 else ""
		level_fx.rpc(lv + 1, "+%s Geld%s,  +1 Werte-Punkt für jeden ([O] Werte)%s" % [fmt(gift), extra, zt])
	prog.lvl = lv
	return up or Engine.get_process_frames() % 30 == 0


## Host: Geld-Meilensteine (insgesamt verdient, bleibt ueber Saisons)
func _milestone_check(amount: float) -> bool:
	prog.earned = float(prog.get("earned", 0.0)) + amount
	var i := int(prog.get("ms", 0))
	var hit := false
	while i < MILESTONES.size() and float(prog.earned) >= float(MILESTONES[i]):
		var bonus: float = float(MILESTONES[i]) * 0.05  # v29: vorher 10 %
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
	show_banner("LEVEL %d!" % lv if lv > 0 else "MEILENSTEIN!", text)
	play_fanfare()


@rpc("authority", "call_local", "unreliable")
func lucky_fx(pos: Vector3) -> void:
	float_text(pos + Vector3(0, 2, 0), "GLUECKS-BUENDEL x10!", Color(1, 0.85, 0.2), 90)
	play_sfx("crit", pos, 0.0, 1.4)


## Host: Holz-Bank zahlt jede Minute Zinsen (gedeckelt, damit es nicht explodiert)
func _interest_tick(delta: float) -> void:
	if u("zinsen") <= 0:
		return
	interest_acc -= delta
	if interest_acc > 0.0:
		return
	interest_acc = 60.0
	var z := minf(money * 0.002 * u("zinsen"), zone_value(unlocked_zone) * 2000.0 * u("zinsen"))
	if z > 0.0:
		money += z
		_send_team(0, "Holz-Bank: +%s Zinsen" % fmt(z))


# ---------------------------------------------------------------- Version 14: Pixel-Art-UI-Set (art/ui.py -> res://ui/)

const INK := Color(0.28, 0.16, 0.06)   # dunkle Tinte auf Pergament
const OVERLAY_HELP := {
	"schmiede": "Hier machst du deine Axt besser. Bessere Axt = mehr Schaden pro Schlag.",
	"rucksack": "Hier kaufst du einen grösseren Rucksack. Dann trägst du mehr Holz auf einmal.",
	"muehle": "Bring Holz her und verkaufe es. Upgrades machen jedes Holz mehr wert.",
	"garage": "Werkzeuge fürs Sammeln: Magnet zieht Holz zu dir, Fahrzeuge bringen dich schneller herum.",
	"auktion": "Biete Holz an. Wer am meisten bietet, kauft es. Manchmal gibt es viel mehr Geld als normal.",
	"rad": "Dreh das Rad für einen zufälligen Preis. Kostet etwas Geld.",
	"huette": "Deine Crew und das Helfer-Dorf. Bewerber sitzen auf der Bank am Lagerfeuer.",
	"truhe": "Lege Holz ab, damit du weiter hacken kannst. Du kannst es später verkaufen.",
	"werkbank": "Tipp: Schau einfach auf die Sachen an der Werkbank, dann kannst du sie mit [E] bauen.",
	"portal": "Spring zu einer Zone, die ihr schon freigeschaltet habt.",
	"trophaeen": "Deine Trophäen von besonderen Bäumen.",
	"hafen": "Das Luftschiff kauft Holz aus allen Zonen zu besonderen Preisen.",
	"altar": "Neue Saison = Neustart mit goldenen Sägeblättern. Jedes Blatt: +10 % Geld und 1 Punkt für den Talent-Baum neben dem Altar.",
	"teich": "Angeln: warte bis der Fisch beisst, dann klicken.",
	"erfinder": "Dauerhafte Upgrades fürs ganze Team. Oben Kategorien wählen, dann auf Kaufen.",
	"fabrik": "Die Fabrik macht aus Holz wertvollere Sachen. Holz in den Trichter, Ware kommt hinten raus.",
	"schreinerei": "Bau Möbel aus dem Holz im Holzlager. Verkaufen bringt mehr als rohes Holz, Aufträge von Kunden noch viel mehr.",
	"weltkarte": "Hier siehst du alle Zonen, das Camp, Tempel und wo deine Freunde gerade sind.",
	"team": "Winke deinen Freunden zu oder schenke ihnen etwas aus deinem Rucksack.",
	"tagebuch": "Legende: seltene Seiten beim Bäumefällen, jede +1 % Geld für immer. Erfolge: jeder bringt einmal Geld.",
	"geheim": "Pssst. Pflanzen in Töpfe setzen, giessen, ernten. Dann am Drehtisch selbst drehen und rauchen für lange Boosts.",
	"fritz": "Wünsch dir ein Lied! Fritz spielt es für alle. Solange Musik läuft: +10 % Geld fürs ganze Team.",
	"inventar": "",
	"einstellungen": "",
}
const OVERLAY_ICONS := {"bonsai": "pc_beet", "zonenquest": "helfer0", "tagebuch": "item_seite", "weltkarte": "item_karte", "team": "helfer0", "geheim": "st_geheim", "fritz": "faultier", "schreinerei": "st_schreinerei", "garage": "st_werkstatt", "muehle": "st_muehle", "altar": "x_altar", "hafen": "x_schiff", "tempel": "x_tempel",
	"fabrik": "fab_m0", "hain": "st_huette", "weg": "tool0", "inventar": "st_truhe", "einstellungen": "st_werkbank", "erfinder": "st_erfinder",
	"fk_WetterWette": "wetter_sonne", "fk_Wunschbrunnen": "item_gold", "fk_Duell": "tool0", "fk_Flohmarkt": "kram_teekanne", "fk_Musikanten": "radio", "fk_Messen": "st_holzlager"}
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


func _bar_fill(bar: ProgressBar, name: String) -> void:
	var f: StyleBoxTexture = ui_sb(name, Vector4(6, 6, 6, 6), Vector4(0, 0, 0, 0))
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		f.set_expand_margin(side, -6.0)  # Fuellung sitzt im Holzrahmen
	bar.add_theme_stylebox_override("fill", f)


## Banditen-Affe: Lauf-Zyklus (Arme/Beine gegengleich), Schwanz wedelt, Holz ueber dem Kopf, K.O. mit Sternen
func _animate_monkey(m: Dictionary, delta: float) -> void:
	var pa: Dictionary = m.parts
	var vis: Node3D = m.vis
	m.stars.visible = m.state == "ko"
	if m.has("hat_node"):
		m.hat_node.visible = m.hat
		m.zzz.visible = m.state == "sleep"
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


# ---------------------------------------------------------------- v15: Schnellleiste (Tasten 1-5 essen statt Menue)

var hotbar_slots := []   # [{panel, icon, count, timer, key}]


func _build_hotbar() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_top = -70
	bar.offset_bottom = -10
	bar.offset_left = -170
	bar.offset_right = 170
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(bar)
	hotbar_slots.clear()
	for i in HOTBAR.size():
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", hud_sb(6))
		pc.custom_minimum_size = Vector2(56, 56)
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.tooltip_text = ITEMS[HOTBAR[i]].name
		bar.add_child(pc)
		if mobile:  # Handy: Feld antippen = essen
			pc.mouse_filter = Control.MOUSE_FILTER_STOP
			var act := "item%d" % (i + 1)
			pc.gui_input.connect(func(e: InputEvent):
				if e is InputEventMouseButton and e.pressed:
					var a := InputEventAction.new()
					a.action = act
					a.pressed = true
					_hotbar_input(a))
		var ic := TextureRect.new()
		ic.texture = icon_tex("item_" + HOTBAR[i])
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(ic)
		var timer := ProgressBar.new()  # Buff-Restzeit als Balken unten
		timer.show_percentage = false
		timer.max_value = 1.0
		timer.custom_minimum_size = Vector2(0, 8)
		timer.size_flags_vertical = Control.SIZE_SHRINK_END
		timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar_fill(timer, "fill_green")
		pc.add_child(timer)
		var key := _lbl(pc, 15, Color(1, 0.9, 0.5))
		key.text = str(i + 1)
		key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var cnt := _lbl(pc, 18)
		cnt.size_flags_horizontal = Control.SIZE_SHRINK_END
		cnt.size_flags_vertical = Control.SIZE_SHRINK_END
		cnt.add_theme_constant_override("outline_size", 6)
		cnt.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.03))
		hotbar_slots.append({"panel": pc, "icon": ic, "count": cnt, "timer": timer})


func _update_hotbar() -> void:
	_update_ability_bar()
	var buff_of := {"kokos": "speed", "melone": "power", "banane": "monkey", "grillfisch": "sell"}
	var full := {"kokos": 60.0, "melone": 60.0, "banane": 90.0, "grillfisch": 90.0}
	for i in hotbar_slots.size():
		var it: String = HOTBAR[i]
		var sl: Dictionary = hotbar_slots[i]
		var n: int = my_inv.get(it, 0)
		sl.count.text = "x%d" % n if n > 0 else ""
		sl.icon.modulate = Color.WHITE
		sl.panel.visible = n > 0 or sl.timer.visible  # Update 84: leere Felder verschwinden
		var left := 0.0
		if buff_of.has(it):
			left = maxf(0.0, (float(my_buffs.get(buff_of[it], 0)) - Time.get_ticks_msec()) / 1000.0) / (full[it] * (1.0 + 0.15 * u("fruchtzeit")))
		elif it == "gold":
			left = double_until / 60.0
		sl.timer.value = clampf(left, 0.0, 1.0)
		sl.timer.visible = left > 0.0
		sl.panel.visible = n > 0 or left > 0.0


func _hotbar_input(event: InputEvent) -> bool:
	for i in HOTBAR.size():
		if event.is_action_pressed("item%d" % (i + 1)):
			var it: String = HOTBAR[i]
			if int(my_inv.get(it, 0)) <= 0:
				notify_local("Keine %s dabei." % ITEMS[it].name)
				return true
			req_item.rpc_id(1, it, "use")
			play_sfx("pop", null, -2.0, 0.7)
			if look and it != "gold":
				look.essen(it)  # Update 69: mit den Haenden essen
			if local_player:
				float_text(local_player.global_position + Vector3(0, 2.4, 0), "Mampf! " + ITEMS[it].name, ITEMS[it].color)
			var pc: Control = hotbar_slots[i].panel
			pc.pivot_offset = pc.size / 2.0
			var tw := pc.create_tween()
			tw.tween_property(pc, "scale", Vector2(1.25, 1.25), 0.07)
			tw.tween_property(pc, "scale", Vector2.ONE, 0.15)
			return true
	return false


# ---------------------------------------------------------------- v15: Inventar mit Reitern (Rucksack / Aufgaben / Sammelbuch / Rangliste)

const INV_TABS := ["Rucksack", "Werte", "Aufgaben", "Sammelbuch"]  # Update 106: Rangliste ist jetzt die Tafel im Camp


func _fill_inventar() -> void:
	overlay_title.text = INV_TABS[inv_tab].to_upper()
	var tabs := _row(overlay_body)
	for i in INV_TABS.size():
		var tb := _btn(tabs, INV_TABS[i], true, func():
			inv_tab = i
			_fill_overlay())
		tb.custom_minimum_size = Vector2(150, 46)
		tb.theme_type_variation = "TabButton"
		if i == inv_tab:
			tb.add_theme_stylebox_override("normal", ui_sb("tab_on", Vector4(18, 9, 18, 15), Vector4(18, 6, 18, 14)))
	match inv_tab:
		0:
			uiw.fill_rucksack()
		1:
			uiw.fill_werte()
		2:
			_fill_prog(overlay_body, "aufgaben")
		3:
			_fill_prog(overlay_body, "buch")
		4:
			_fill_rangliste()
	_lbl(overlay_body, 14, Color(0.85, 0.8, 0.65)).text = "[Tab] Inventar   [1-5] Essen"


func _fill_rucksack() -> void:
	var me := _my_id()
	var head := _card(overlay_body)
	var hr := _row(head)
	var bi := TextureRect.new()
	bi.texture = load("res://ui/bag.png")
	bi.custom_minimum_size = Vector2(40, 40)
	bi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hr.add_child(bi)
	_lbl(hr, 18, INK).text = "Holz im Rucksack: %d / %d   (Wert jetzt: %s)" % [carry.get(me, 0), bag_cap(), fmt(float(carry_val.get(me, 0.0)) * mill_mult() * money_mult())]
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	overlay_body.add_child(grid)
	var any := false
	var near_fire := local_player != null and local_player.global_position.distance_to(FIRE_POS) < 8.0
	for key in ITEMS:
		var n: int = my_inv.get(key, 0)
		if n <= 0:
			continue
		any = true
		var card := _card(grid)
		card.custom_minimum_size = Vector2(270, 0)
		var v := VBoxContainer.new()
		card.add_child(v)
		var top := _row(v)
		var ic := TextureRect.new()
		ic.texture = icon_tex("item_" + key)
		ic.custom_minimum_size = Vector2(56, 56)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top.add_child(ic)
		var tl := _lbl(top, 18, INK)
		tl.text = "%s  x%d" % [ITEMS[key].name, n]
		var hk := HOTBAR.find(key)
		var d := _lbl(v, 14, INK)
		d.text = (ITEMS[key].use + ("   [Taste %d]" % (hk + 1) if hk >= 0 else "")) if ITEMS[key].use != "" else ("Am Lagerfeuer grillen -> Grillfisch" if key == "fisch" else "Wertvoll zum Verkaufen")
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(240, 0)
		var br := _row(v)
		if ITEMS[key].use != "":
			_btn(br, "Essen", true, func(): req_item.rpc_id(1, key, "use")).theme_type_variation = "SmallButton"
		if key == "fisch":
			var gb := _btn(br, "Grillen" if near_fire else "Grillen (am Feuer)", near_fire, func(): req_item.rpc_id(1, key, "cook"))
			gb.theme_type_variation = "SmallButton"
		_btn(br, "Verkaufen %s" % fmt(item_value(key)), true, func(): req_item.rpc_id(1, key, "sell")).theme_type_variation = "SmallButton"
	if not any:
		_lbl(overlay_body, 16, Color(0.9, 0.85, 0.7)).text = "Noch leer. Früchte fallen aus Baumkronen, Affen und Tempeln. Fische gibt es am Angelteich."


func _fill_rangliste() -> void:
	var rk: Dictionary = prog.get("rek", {})
	if not rk.is_empty():
		var rc := _card(overlay_body, "card_max")
		rc.custom_minimum_size = Vector2(620, 0)
		var rv := VBoxContainer.new()
		rc.add_child(rv)
		_lbl(rv, 20, INK).text = "Rekorde"
		for k in RECORDS:
			if rk.has(k):
				var v: Array = rk[k]
				_lbl(rv, 16, INK).text = "%s:  %s   (%s)" % [RECORDS[k], fmt(float(v[0])) if k == "verkauf" else str(int(v[0])), v[1]]
	var names := stats.keys()
	names.sort_custom(func(a, b): return stats[a].get("holz", 0) > stats[b].get("holz", 0))
	if names.is_empty():
		_lbl(overlay_body, 16).text = "Noch niemand. Verkauft Holz an der Sägemühle!"
	var medal := [Color(1, 0.8, 0.2), Color(0.8, 0.82, 0.88), Color(0.8, 0.5, 0.25)]
	for i in mini(names.size(), 10):
		var st: Dictionary = stats[names[i]]
		var card := _card(overlay_body, "card" if i < 3 else "card_off")
		card.custom_minimum_size = Vector2(620, 0)
		var r := _row(card)
		var pl := _lbl(r, 30, medal[i] if i < 3 else INK)
		pl.text = "#%d" % (i + 1)
		pl.custom_minimum_size = Vector2(70, 0)
		pl.add_theme_constant_override("outline_size", 8 if i < 3 else 0)
		pl.add_theme_color_override("font_outline_color", Color(0.3, 0.18, 0.08))
		var nl := _lbl(r, 22, INK)
		nl.text = names[i] + ("  (du)" if names[i] == my_name else "")
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lbl(r, 16, INK).text = "%s Holz\n%d Bäume   %d Boss-Treffer\n« %s »" % [fmt(st.get("holz", 0)), int(st.get("baeume", 0)), int(st.get("boss", 0)), title_of(names[i])]


# ---------------------------------------------------------------- v17: eigene Werte (jeder levelt seinen eigenen Weg)

## [Schluessel, Name, Wirkung pro Punkt, Maximum]
const PSTATS := [
	["kraft", "Kraft", "+5 % Schaden", 30],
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


func _fill_werte() -> void:
	_fill_rollen()  # Update 35
	var me := _my_id()
	var free := pstat_free(me)
	var head := _card(overlay_body, "card" if free > 0 else "card_off")
	head.custom_minimum_size = Vector2(620, 0)
	var hl := _lbl(head, 20, INK)
	hl.text = ("Du hast %d freie Punkte!  Jedes Team-Level gibt 1 Punkt." % free) if free > 0 else "Keine freien Punkte.  Das nächste Team-Level gibt dir einen neuen."
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for d in PSTATS:
		var k: String = d[0]
		var lv := ps(me, k)
		var card := _card(overlay_body, "card_max" if lv >= int(d[3]) else "card")
		card.custom_minimum_size = Vector2(620, 0)
		var r := _row(card)
		var nl := _lbl(r, 22, INK)
		nl.text = d[1]
		nl.custom_minimum_size = Vector2(130, 0)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(info)
		_lbl(info, 15, INK).text = "%s   (jetzt: Stufe %d / %d)" % [d[2], lv, int(d[3])]
		var bar := ProgressBar.new()
		bar.max_value = float(d[3])
		bar.value = float(lv)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 16)
		_bar_fill(bar, "fill_green")
		info.add_child(bar)
		var b := _btn(r, "+1", free > 0 and lv < int(d[3]), func(): req_stat.rpc_id(1, k))
		b.custom_minimum_size = Vector2(70, 46)
	# Lieblingsaxt des Teams
	var ac := _card(overlay_body)
	ac.custom_minimum_size = Vector2(620, 0)
	var ar := _row(ac)
	var ai := TextureRect.new()
	ai.texture = icon_tex("tool%d" % tool_m(tool_tier()))
	ai.custom_minimum_size = Vector2(56, 56)
	ai.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ai.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ar.add_child(ai)
	var av := VBoxContainer.new()
	av.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ar.add_child(av)
	var alv := int(prog.get("axe_lvl", 0))
	_lbl(av, 20, INK).text = "Eure Lieblingsaxt \"%s\"   Level %d" % [str(prog.get("axe_name", "Berta")), alv + 1]
	_lbl(av, 15, INK).text = "Lernt mit jedem Treffer dazu.  Jetzt +%d %% Schaden." % (alv * 3)
	var ab := ProgressBar.new()
	ab.max_value = axe_need(alv)
	ab.value = float(prog.get("axe_xp", 0.0))
	ab.show_percentage = false
	ab.custom_minimum_size = Vector2(0, 16)
	_bar_fill(ab, "fill_gold")
	av.add_child(ab)
	# Meisterschaft pro Holzart
	var mc := _card(overlay_body)
	mc.custom_minimum_size = Vector2(620, 0)
	var mv := VBoxContainer.new()
	mc.add_child(mv)
	_lbl(mv, 20, INK).text = "Meisterschaft  (jeder Stern = +5 % Wert für diese Holzart)"
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	mv.add_child(grid)
	for z in range(1, unlocked_zone + 1):
		var n := int(prog.get("mast", {}).get(str(z), 0))
		var st := mastery_stars(z)
		var nxt: int = MASTERY_STEPS[st] if st < MASTERY_STEPS.size() else n
		_lbl(grid, 15, INK).text = "%s  %s%s  %d/%d" % [ZONES[z].name, "★".repeat(st), "☆".repeat(5 - st), n, nxt]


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
		_send_team(0, "Eure Axt \"%s\" ist jetzt Level %d!  +3 %% Schaden für immer." % [str(prog.get("axe_name", "Berta")), lv + 2])
		play_fanfare.rpc()


func sharpen_cost() -> float:
	return maxf(25.0, floorf(90.0 * pow(1.62, tool_level) * geld_s() * 0.04))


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
	if float(old[0]) > 0.0 and (k != "combo" or int(v) % 5 == 0):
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
	if not TOOL_TIERS[tier].get("saw", false):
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
		var show := z <= unlocked_zone
		for k in row:
			row[k].visible = show
		if not show:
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
	return MAIN_RACK_CAP + RACK_CAP * n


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
	lb.position = Vector3(0, 3.3, 0)
	n.add_child(lb)


## Staemme sichtbar in die Lager stapeln (Hauptlager zuerst, dann die gebauten)
func _fill_racks() -> void:
	var racks := []
	var tr: Node3D = station_nodes.get("truhe")
	if tr:
		racks.append([tr, MAIN_RACK_CAP])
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
		var want := int(ceil(25.0 * have / float(cap)))  # max. 25 sichtbare Staemme (5 Lagen)
		if lg.get_child_count() == want:
			continue
		for c in lg.get_children():
			c.queue_free()
		for i in want:
			var layer := i / 5
			var k := i % 5
			var l := MeshInstance3D.new()
			l.mesh = log_mesh
			l.material_override = log_mat
			l.rotation.z = PI / 2
			l.rotation.x = randf_range(-0.03, 0.03)
			l.scale = Vector3(1, 2.0, 1)
			l.position = Vector3(randf_range(-0.08, 0.08), 0.55 + layer * 0.36, -0.72 + k * 0.36 + (0.18 if layer % 2 else 0.0))
			lg.add_child(l)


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
const WORKER_REGROW := 240.0  # Helfer pflanzen nach: der Baum waechst nach 4 Minuten nach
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
		if int(w.state) == 8:  # wird getragen
			if not hmarkt.traeger.has(k):
				w.state = 0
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
					w.tz = foerder.helfer_ziel(w.pos, w.goal) if foerder else -1
				var tz7 := int(w.tz)
				if tz7 >= 0 and pieces.has(tz7):  # Update 93: aufs Band statt selbst verkaufen
					if _worker_walk(w, foerder.trichter_pos(tz7), delta, POST_SPEED):
						foerder.einfuellen(tz7, [[int(w.get("lz", 1)), float(w.val)]])
						w.erase("tz")
						w.state = 0
					continue
				w.erase("tz")
				if _worker_walk(w, w.goal, delta, POST_SPEED):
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
		if t_state[i] == 1 and t_zone[i] >= 1 and t_zone[i] <= unlocked_zone:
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
		n.global_position = n.global_position.lerp(v.pos, k)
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


# ---------------------------------------------------------------- v16: Tutorial mit Fee "Lumi" (lokal, Fortschritt in einstellungen.cfg)

## [Text (Tasten in [ ] werden als Tastenkappe gezeigt), Ziel ("baum", Station oder ""), Bedingung]
const TUT := [
	["Hallo, ich bin Lumi!  Komm mit, ich zeig dir den Wald.  Hau den Baum, über dem ich fliege, mit [Linksklick] um.  Der leuchtende Ring am Stamm macht dreifachen Schaden!", "baum", "felled"],
	["Klasse!  Lauf über die Stämme, dann landen sie in deinem Rucksack.", "", "carry"],
	["Folge meinen Lichtern zum Sägewerk.  Lauf hinein oder in den Holzhof daneben, dann wird das Holz verkauft.", "muehle", "sold"],
	["Geld!  In der Schmiede schmiedest du deine Axt schneller und stärker.  Geh hin und drück [E].  Neue Äxte findest du auch beim Fällen, sie hängen dann am Axt-Ständer neben der Schmiede.", "schmiede", "tool"],
	["Stämme kannst du im Holzlager aufheben.  Drück dort [E].  Mit Holz baust du später deine Basis mit [B].", "truhe", "store"],
	["Früchte isst du mit [1] bis [5].  Schau jetzt in deinen Rucksack mit [Tab]: alles steckt in Fächern, Maus drüber zeigt, was es ist.", "", "inv"],
	["Am Lagerfeuer sitzen Bewerber auf einer Bank.  Jeder hat eine Eigenschaft: flink, stark, fleißig oder Träumer.  Schau einen an und stell ihn mit [E] ein: dann sitzt er auf deiner Schulter.  Wo du ihn absetzt, arbeitet er: im Wald fällt er Bäume, am Sägebock sägt er, an der Baumschule pflanzt er.  Jeder Arbeitsort hat Holzpflöcke als Sitze.  Wie es einem Helfer geht, siehst du an seinem Gesicht, [Alt] halten zeigt alle Namen.  Helfer sind ein kleiner Bonus: das meiste Holz machst du selbst.", "", "wait"],
	["Rechts oben stehen immer deine nächsten Aufgaben, der grüne Pfeil im Kompass zeigt dir den Weg.  Der Dschungel ist riesig: 25 Zonen!  Die braunen Trampelpfade führen vom Camp bis ganz nach außen.  Mit [M] siehst du die Karte.", "", "wait"],
	["Auf den Wiesen stehen bunte Sprungpilze: drauflaufen und hoch fliegen!  Und psst... irgendwo sind 10 Gummi-Enten versteckt.  Hör aufs Quaken!", "", "wait"],
	["Die Leute hier sind gesprächig: Helfer, Affen, Fritz und die Katzen sprechen dich manchmal an.  Steht [E] in der Sprechblase, mach mit: High Five, Geschenke, Schnick-Schnack-Schnuck!  Und im Nordosten vom Camp, im Spaß-Viertel, wartet die Glücks-Halle mit Automaten!", "", "wait"],
	["Das Camp ist ein kleines Dorf:  Bäckerin Berta verkauft Brot (mehr Schaden), im gelben Briefkasten liegt jeden Tag Post, und Waschbär Ronny spielt Kontrabass in Fritz' Band.  Wenn die Band spielt, leuchtet vorne an der Bühne ein Platz: draufstellen, [E] und mit [Linksklick] mitspielen!", "", "wait"],
	["Das Camp hat vier Viertel: Handwerk, Handel, Wohnen und Spaß.  Große Holztafeln an der Ringgasse zeigen, was wo steht.  Im Wohnviertel an der Weststraße steht dein Kleiderschrank.  Drück dort [E]: Hut, Handschuhe, Tattoo, Gangart und Bart, du siehst dich dabei von vorn.  Später hängen an der Werkzeug-Wand bei der Schmiede die Spitzhacke und die Zwei-Mann-Säge.", "", "wait"],
	["Beim Holzlager steht am Karren-Stand deine Schubkarre: [E] und schieben, Stämme hüpfen von selbst rein, an der Mühle auskippen.  Neben der Mühle wackelt der Turm: jeder Stamm drauf gibt mehr Geld, aber er kann umkippen!  Und mit [E] an einem Baum ritzt du deinen Namen in die Rinde.", "", "wait"],
	["Alle Upgrades gibt es in der Baumeister-Hütte (Kompass: Baumeister).  Für jede Station steht dort ein Modelltisch mit einer kleinen Nachbildung.  Schau eine Plakette vorne am Tisch an: daneben erscheint, was sie kann und was sie kostet.  [E] kauft.  Am Namensschild baust du die Station aus: mehr Sterne, höhere Upgrades, und draußen wächst die echte Station mit.  Jedes Upgrade lässt an deinem eigenen Baum (Kompass: Mein Baum) einen Kristall wachsen.", "", "wait"],
	["Später baust du mit [B] Fließbänder: vom Waldweg zur Mühle oder zur Lagerhalle.  Vorne kommt ein Einwurf-Trichter dran.  Rucksack oder Schubkarre reinkippen, dann fahren die Stämme von allein.  Deine Helfer nutzen die Trichter auch!", "", "wait"],
	["Bauen mit [B]: Du hast den Hammer in der Hand.  Zeig auf eine Plattform oder Wand, dann baust du oben weiter.  Bau dir ein eigenes Zelt und drück dort [E]!", "", "wait"],
	["Du bist bereit!  Ganz im Norden, hinter Zone 25, ganz weit weg, steht der Mega-Baum (Kompass: Mega). Das ist euer Ziel.  Danach bringt euch ein Floß zu neuen Inseln.  Viel Spaß und pass auf die Affen auf!", "", "wait"],
]
var tut_flags := {}
var tut_ui: Control
var tut_text: RichTextLabel
var tut_dots: Label
var tut_fee: Node3D
var tut_wings: Array = []
var tut_crumbs: Array = []
var tut_wait := 0.0
var tut_shown := -1
var tut_next: Label
var tut_skip_lbl: Label
var lumi_talk_t := 0.0  # nach dem Tutorial: so lange zeigt Lumi ihre Sprechblase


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


func _tut_pop() -> void:
	tut_ui.scale = Vector2(0.85, 0.85)
	tut_ui.modulate = Color(1.4, 1.4, 1.2)
	var tw := tut_ui.create_tween().set_parallel(true)
	tw.tween_property(tut_ui, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(tut_ui, "modulate", Color.WHITE, 0.4)


func lumi_talk() -> void:
	if tutor and tutor.reden():  # Update 108
		return
	var step := int(cfg.get("tut", 0))
	if step < TUT.size():
		if TUT[step][2] == "wait" and tut_text.visible_ratio >= 1.0:
			tut_flags["weiter"] = true
		else:
			tut_text.visible_ratio = 1.0
			_tut_pop()
		return
	var lines := [goal_label.text.replace("ZIEL: ", "Dein Ziel: ") if goal_label else "", finale.progress_text(),
		"Tipp: Bäckerin Berta und Mitspielen mit der Band geben dir mehr Schaden. Alles stapelt sich!",
		"Tipp: Im Rucksack [Tab] unten bei \"Liste & Verkauf\" kannst du Wertsachen in Mengen verkaufen.",
		"Tipp: Domino-Kraft hängt in der Baumeister-Hütte am Tisch der Schmiede. Jede Stufe reißt mehr Bäume mit.",
		"Du machst das super! Ich fliege hier am Lagerfeuer rum, wenn du mich brauchst."]
	lumi_say(str(lines[randi() % lines.size()]))


## Update 78: Lumi sagt etwas (nur nach dem Tutorial, sonst laeuft das Tutorial weiter)
func lumi_say(txt: String) -> void:
	if tutor:  # Update 108: Sprechblase an Lumi statt Kasten
		tutor.sagen(txt)
		return
	if tut_text == null or int(cfg.get("tut", 0)) < TUT.size():
		return
	tut_text.text = _tut_bbcode(txt)
	tut_skip_lbl.visible = false  # nach dem Tutorial gibt es nichts zu ueberspringen
	tut_text.visible_characters = 0
	tut_dots.text = ""
	tut_next.text = ""
	lumi_talk_t = 10.0
	tut_ui.visible = true
	_tut_pop()
	play_sfx("coin", null, -10.0, 2.2)


func _tut_build() -> void:
	tut_ui = HBoxContainer.new()  # Update 75 (Adrian: "Tutorial bekommt man kaum mit"): gross, unten mittig, springt auf
	tut_ui.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tut_ui.offset_left = -520
	tut_ui.offset_top = -340
	tut_ui.offset_right = 520
	tut_ui.offset_bottom = -120
	tut_ui.pivot_offset = Vector2(520, 220)
	tut_ui.add_theme_constant_override("separation", 0)
	tut_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(tut_ui)
	# rundes Portrait
	var face := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.2, 0.45, 0.3)
	fsb.border_color = Color(1, 0.85, 0.35)
	fsb.set_border_width_all(5)
	fsb.set_corner_radius_all(60)
	face.add_theme_stylebox_override("panel", fsb)
	face.custom_minimum_size = Vector2(150, 150)
	face.size_flags_vertical = Control.SIZE_SHRINK_END
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr := TextureRect.new()
	tr.texture = load("res://icons/fee.png")
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.add_child(tr)
	tut_ui.add_child(face)
	# Sprechblase mit Spitze zum Portrait
	var tail := Label.new()
	tail.text = "◀"
	tail.add_theme_font_size_override("font_size", 34)
	tail.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	tail.add_theme_color_override("font_outline_color", Color(0.35, 0.2, 0.08))
	tail.add_theme_constant_override("outline_size", 8)
	tail.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tail.position.x = 6
	tut_ui.add_child(tail)
	var bub := PanelContainer.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(1, 0.97, 0.88)
	bsb.border_color = Color(0.35, 0.2, 0.08)
	bsb.set_border_width_all(4)
	bsb.set_corner_radius_all(18)
	bsb.shadow_color = Color(0, 0, 0, 0.35)
	bsb.shadow_size = 6
	bsb.shadow_offset = Vector2(0, 4)
	bsb.set_content_margin_all(16)
	bub.add_theme_stylebox_override("panel", bsb)
	bub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tut_ui.add_child(bub)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	bub.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var nm := _lbl(head, 18, Color(0.2, 0.55, 0.25))
	nm.text = "Lumi"
	nm.add_theme_font_override("font", font_bold)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tut_dots = _lbl(head, 18, Color(0.75, 0.55, 0.15))
	tut_text = RichTextLabel.new()
	tut_text.bbcode_enabled = true
	tut_text.fit_content = true
	tut_text.scroll_active = false
	tut_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tut_text.add_theme_font_size_override("normal_font_size", 24)
	tut_text.add_theme_font_size_override("bold_font_size", 24)
	tut_text.add_theme_color_override("default_color", INK)
	if font_bold:
		tut_text.add_theme_font_override("bold_font", font_bold)
	tut_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(tut_text)
	var foot := HBoxContainer.new()
	vb.add_child(foot)
	tut_next = _lbl(foot, 18, Color(0.2, 0.5, 0.2))
	tut_next.add_theme_font_override("font", font_bold)
	tut_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var skip := _lbl(foot, 14, Color(0.45, 0.35, 0.25))
	tut_skip_lbl = skip
	skip.text = "[F1] Tutorial überspringen"
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# die Fee in der Welt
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
	# Leuchtpunkte auf dem Boden: der Weg zum Ziel
	var cm := _cyl(0.32, 0.32, 0.05, 8)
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
	return re.sub(t, "[bgcolor=#f2b821][b] $1 [/b][/bgcolor]", true)


func _tut_hide() -> void:
	if tut_ui:
		tut_ui.visible = false
		tut_fee.visible = false
		for c in tut_crumbs:
			c.visible = false


func _ground_y(p: Vector3, fallback: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 6, 0), p + Vector3(0, -8, 0))
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else fallback


func _tut_tick(delta: float) -> void:
	if tutor:  # Update 108: tutorial.gd macht alles selbst
		return
	var step := int(cfg.get("tut", 0))
	if not in_game or local_player == null:
		_tut_hide()
		return
	if tut_ui == null:
		_tut_build()
	if step >= TUT.size():
		_lumi_idle(delta)
		return
	var d: Array = TUT[step]
	tut_ui.visible = overlay_kind == ""
	tut_fee.visible = true
	if tut_shown != step:
		tut_shown = step
		tut_text.text = _tut_bbcode(d[0])
		tut_text.visible_ratio = 0.0
		var dots := ""
		for i in TUT.size():
			dots += "●" if i <= step else "○"
		tut_dots.text = dots
		tut_next.text = "[E] bei Lumi: Weiter" if d[2] == "wait" else "Lumi zeigt dir den Weg"
		tut_flags.erase("weiter")
		_tut_pop()
		play_sfx("coin", null, -10.0, 2.2)
	if tut_text.visible_ratio < 1.0:
		tut_text.visible_characters = tut_text.visible_characters + maxi(1, int(delta * 45.0)) if tut_text.visible_characters >= 0 else 1
		if tut_text.visible_characters >= tut_text.get_total_character_count():
			tut_text.visible_ratio = 1.0
	# Ziel suchen
	var target := Vector3.INF
	var hover_h := 3.0
	if d[1] == "baum":
		var near := _worker_find_tree(local_player.global_position)
		if near >= 0:
			target = tree_pos(near)
			hover_h = clampf(tree_h(near) * 0.45, 2.0, 5.0)
	elif d[1] != "" and station_pos.has(d[1]):
		target = station_pos[d[1]]
		hover_h = 4.5
	var p := local_player.global_position
	var fwd := -local_player.global_basis.z
	var want: Vector3
	var t := Time.get_ticks_msec() * 0.001
	if target == Vector3.INF:
		want = p + fwd * 2.2 + local_player.global_basis.x * -1.0 + Vector3(0, 2.0, 0)
	else:
		var flat := Vector3(target.x - p.x, 0, target.z - p.z)
		var dist := flat.length()
		if dist > 8.0:
			# fliegt voraus, bleibt aber immer im Bild (nie zwischen Kamera und Spieler)
			var dir := flat.normalized()
			var cam := get_viewport().get_camera_3d()
			var cf := Vector3(-cam.global_basis.z.x, 0, -cam.global_basis.z.z).normalized() if cam else dir
			var cr := Vector3(cf.z, 0, -cf.x) * -1.0
			if dir.dot(cf) > 0.5:
				want = p + dir * 6.0 + Vector3(0, 2.4, 0)
			else:
				want = p + cf * 4.5 + cr * signf(dir.dot(cr) + 0.001) * 3.0 + Vector3(0, 2.6, 0)
		else:
			want = target + Vector3(cos(t * 1.5) * 1.6, hover_h, sin(t * 1.5) * 1.6)
		# Leuchtpunkte zum Ziel
		for i in tut_crumbs.size():
			var c: MeshInstance3D = tut_crumbs[i]
			var k := 2.0 + i * 2.5
			c.visible = dist > 4.0 and k < dist - 2.0
			if c.visible:
				var cp := p + flat.normalized() * k
				cp.y = _ground_y(cp, p.y - 1.0) + 0.06
				c.position = cp
				var pulse := 0.75 + 0.35 * sin(t * 6.0 - i * 0.7)
				c.scale = Vector3(pulse, 1, pulse)
	if target == Vector3.INF:
		for c in tut_crumbs:
			c.visible = false
	want.y += sin(t * 3.0) * 0.18
	var old := tut_fee.global_position
	if old.distance_to(want) > 40.0:
		tut_fee.global_position = want
	else:
		tut_fee.global_position = old.lerp(want, 1.0 - exp(-3.0 * delta))
	var look := target if target != Vector3.INF and old.distance_to(want) < 1.0 else p + Vector3(0, 1.5, 0)
	var lf := Vector3(look.x, tut_fee.global_position.y, look.z)
	if lf.distance_to(tut_fee.global_position) > 0.2:
		tut_fee.look_at(lf, Vector3.UP)
	var flap := sin(t * 28.0) * 0.6
	tut_wings[0].rotation.y = -0.3 - flap
	tut_wings[1].rotation.y = 0.3 + flap
	var me := _my_id()
	var done := false
	match d[2]:
		"felled":
			done = tut_flags.get("felled", false)
		"carry":
			done = int(carry.get(me, 0)) > 0 or tut_flags.get("sold", false)
		"sold":
			done = tut_flags.get("sold", false)
		"tool":
			done = tool_level >= 1
		"store":
			done = wood_store > 0
		"inv":
			done = overlay_kind == "inventar" or overlay_kind == "rucksack3d"  # Update 104
		"wait":  # Update 75: wartet auf [E] bei Lumi (nach 60 s geht es von allein weiter)
			tut_wait += delta
			done = tut_flags.get("weiter", false) or tut_wait > 60.0
	if done:
		cfg.tut = step + 1
		_save_settings()
		play_sfx("coin", null, -4.0, 1.5)


## Nach dem Tutorial schwebt Lumi am Lagerfeuer. [E] bei ihr: Ziel oder Tipp.
func _lumi_idle(delta: float) -> void:
	for c in tut_crumbs:
		c.visible = false
	tut_fee.visible = true
	var t := Time.get_ticks_msec() * 0.001
	var want := FIRE_POS + Vector3(-3.5 + cos(t * 0.6) * 1.0, 2.6 + sin(t * 2.5) * 0.2, 8.0 + sin(t * 0.6) * 1.0)
	tut_fee.global_position = tut_fee.global_position.lerp(want, 1.0 - exp(-2.0 * delta)) if tut_fee.global_position.distance_to(want) < 40.0 else want
	var lf := Vector3(local_player.global_position.x, tut_fee.global_position.y, local_player.global_position.z)
	if lf.distance_to(tut_fee.global_position) > 0.2:
		tut_fee.look_at(lf, Vector3.UP)
	var flap := sin(t * 28.0) * 0.6
	tut_wings[0].rotation.y = -0.3 - flap
	tut_wings[1].rotation.y = 0.3 + flap
	lumi_talk_t -= delta
	tut_ui.visible = lumi_talk_t > 0.0 and overlay_kind == ""
	if tut_text.visible_ratio < 1.0 and tut_ui.visible:
		tut_text.visible_characters += maxi(1, int(delta * 45.0))
		if tut_text.visible_characters >= tut_text.get_total_character_count():
			tut_text.visible_ratio = 1.0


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
	juke.step.connect(_band_step)
	juke.lib_changed.connect(func():
		if overlay_kind == "fritz":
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
	if data.size() < 3:
		notify_local("Das Lied konnte Fritz nicht lesen.")
		return
	req_song.rpc_id(1, t, data)
	play_sfx("pop", null, -6.0, 1.2)


@rpc("any_peer", "call_local", "reliable")
func req_song(t: String, data: PackedInt32Array) -> void:
	if not multiplayer.is_server():
		return
	if data.size() % 3 != 0 or data.size() > juke.MAX_NOTES * 3 or t.length() > 60:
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
	if song_queue.is_empty() or band_pause():
		return
	var s: Dictionary = song_queue.pop_front()
	play_song.rpc(s.t, s.n, s.by)
	_sync_song_queue()


func _sync_song_queue() -> void:
	var v := []
	for s in song_queue:
		v.append([s.t, s.by])
	sync_song_queue.rpc(v)


@rpc("authority", "call_local", "reliable")
func sync_song_queue(v: Array) -> void:
	queue_view = v
	if overlay_kind == "fritz":
		_fill_overlay()


@rpc("authority", "call_local", "reliable")
func play_song(t: String, data: PackedInt32Array, by: String) -> void:
	juke.play(t, data)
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
	return bool(prog.get("bandpause", false))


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
	if multiplayer.is_server():
		_start_next_song()
	if overlay_kind == "fritz":
		_fill_overlay()


func _fill_fritz() -> void:
	overlay_title.text = "FAULTIER FRITZ"
	var now := _card(overlay_body)
	var nr := _row(now)
	var nl := _lbl(nr, 19, Color(0.3, 0.18, 0.08))
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if band_pause():
		nl.text = "Die Band macht Pause. Ruhe im Camp.\nWünsche bleiben in der Liste, bis sie wieder spielt."
	elif juke.playing and juke.auto:
		nl.text = "Fritz spielt für sich:  %s\nWünsch dir unten ein Lied, dann gibt es +10 %% Geld!" % juke.title
	elif juke.playing:
		nl.text = "Jetzt läuft:  %s\nWunsch von %s  ·  %d Sekunden" % [juke.title, song_by, juke.length_s()]
		_btn(nr, "Ueberspringen", true, func(): req_skip_song.rpc_id(1))
	else:
		nl.text = "Fritz zupft gerade nur vor sich hin.\nWünsch dir unten ein Lied!"
	_btn(nr, "Band spielen lassen" if band_pause() else "Band stoppen", true, func(): req_band_pause.rpc_id(1))
	_btn(nr, "Mitspielen!", juke.playing and not band_pause(), func():  # Update 78: Notenbahn, Linksklick im Takt
		open_overlay("")
		dorf.starte())
	if not queue_view.is_empty():
		var q := _lbl(overlay_body, 17, Color(1, 0.9, 0.62))
		var parts := []
		for i in queue_view.size():
			parts.append("%d. %s (%s)" % [i + 1, queue_view[i][0], queue_view[i][1]])
		q.text = "Als Nächstes:  " + "   ".join(parts)
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q.custom_minimum_size = Vector2(700, 0)
	var tabs := _row(overlay_body)
	for i in 4:
		var tb := _btn(tabs, ["Fritz' Lieder", "Deine Lieder", "Bibliothek", "Bühne"][i], true, func():
			fritz_tab = i
			if i == 2 and juke.lib_state in ["", "fehler"]:
				juke.fetch_library()
			_fill_overlay())
		tb.theme_type_variation = "TabButton"
		tb.toggle_mode = true
		tb.button_pressed = fritz_tab == i
		tb.custom_minimum_size = Vector2(170, 44)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	match fritz_tab:
		3:
			dorf.fill_buehne(overlay_body)  # Update 75: wer spielt, wer wo steht
		0:
			overlay_body.add_child(grid)
			for sd in juke.SONGS:
				var d: Dictionary = sd
				_song_card(grid, d.t, "Fritz kann es auswendig", "Wuenschen", func(): wish_song(d.t, juke.text_notes(d.n, d.bpm)))
		1:
			var own: Array = juke.own_songs()
			var hint := _card(overlay_body)
			var hr := _row(hint)
			var hl := _lbl(hr, 17, Color(0.3, 0.18, 0.08))
			hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hl.text = "Zieh Musik einfach ins Spielfenster:\n.mid = Fritz spielt es   ·   .mp3/.ogg = Radio"
			_btn(hr, "Ordner öffnen", true, func(): OS.shell_open(ProjectSettings.globalize_path(juke.DIR)))
			if own.is_empty():
				_lbl(overlay_body, 17, Color(0.85, 0.85, 0.78)).text = "Noch keine eigenen Lieder. Tipp: In der Bibliothek gibt es welche mit 1 Klick."
			overlay_body.add_child(grid)
			for o in own:
				var path: String = o[1]
				var t: String = o[0]
				_song_card(grid, t, "Deine Datei", "Wuenschen", func(): wish_song(t, juke.load_file(path)))
			var radio: Array = juke.radio_files()
			if not radio.is_empty():
				var rh := _row(overlay_body)
				var rl := _lbl(rh, 20, Color(1, 0.85, 0.3))
				rl.text = "Radio  (%s)" % ("läuft: " + juke.radio_file if juke.radio_file != "" else "aus")
				rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if juke.radio_file != "":
					_btn(rh, "Radio aus", true, func(): req_radio.rpc_id(1, ""))
				var rg := GridContainer.new()
				rg.columns = 2
				rg.add_theme_constant_override("h_separation", 10)
				rg.add_theme_constant_override("v_separation", 8)
				overlay_body.add_child(rg)
				for f in radio:
					var fn: String = f
					_song_card(rg, fn.get_basename().replace("_", " "), "Radio für alle (wird an Freunde geschickt)", "Abspielen", func(): radio_send(fn))
		2:
			if juke.lib_state == "laedt" or juke.lib_state == "":
				_lbl(overlay_body, 18, Color(1, 0.9, 0.62)).text = "Bibliothek wird geladen ..."
				if juke.lib_state == "":
					juke.fetch_library()
			elif juke.lib_state == "fehler":
				var er := _row(overlay_body)
				_lbl(er, 18, Color(1, 0.6, 0.5)).text = "Bibliothek nicht erreichbar (kein Internet?)."
				_btn(er, "Nochmal", true, func(): juke.fetch_library())
			else:
				_lbl(overlay_body, 16, Color(0.85, 0.85, 0.78)).text = "Alles frei verwendbare Lieder (gemeinfrei). Einmal laden, dann für immer in \"Deine Lieder\"."
				overlay_body.add_child(grid)
				for e in juke.lib:
					var ent: Dictionary = e
					var have: bool = juke.has_file(str(ent.get("f", "")))
					var sub: String = str(ent.get("k", ""))
					if have:
						var fp: String = juke.DIR + str(ent.f).get_file()
						_song_card(grid, str(ent.t), sub, "Wuenschen", func(): wish_song(str(ent.t), juke.load_file(fp)))
					else:
						_song_card(grid, str(ent.t), sub, "Laden", func():
							juke.download(ent)
							notify_local("Lade: " + str(ent.t)))


func _song_card(parent: Node, title: String, sub: String, btn: String, cb: Callable) -> void:
	var c := _card(parent)
	c.custom_minimum_size = Vector2(380, 0)
	var r := _row(c)
	var l := _lbl(r, 17, Color(0.3, 0.18, 0.08))
	l.text = "♪ %s\n%s" % [title, sub]
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn(r, btn, true, cb).custom_minimum_size = Vector2(120, 0)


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
		notify_local("Das Lied ist zu gross (höchstens 20 MB).")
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
	{"n": "Kapitän Krumm", "like": ["boot", "kohle", "karte", "fass"], "c": Color(0.3, 0.5, 0.9)},
	{"n": "Baron von Ast", "like": ["thron", "schrank", "tisch"], "c": Color(0.8, 0.65, 0.2)},
	{"n": "Lehrerin Lotte", "like": ["stuhl", "tisch", "karte"], "c": Color(0.5, 0.8, 0.4)},
	{"n": "Zirkus Zappo", "like": ["pferd", "boot", "kohle", "glaterne", "leiter"], "c": Color(0.95, 0.35, 0.25)},
	{"n": "Schmied Bruno", "like": ["kohle", "schrank", "stuhl", "holzkiste"], "c": Color(0.55, 0.55, 0.6)},
]
var schrein_tab := 0


func _build_schreinerei(camp: Node3D) -> void:
	var st := _station("schreinerei", camp)
	_dress(st, "Schreinerei", [], "res://models/schreinerei.glb")  # art/schreinerei.py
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
	return 4000.0 * pow(9.0, schrein_lvl() - 1) * geld_s()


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
		play_fanfare.rpc()
	sync_prog.rpc(prog)


@rpc("any_peer", "call_local", "reliable")
func req_schrein_up() -> void:
	if not multiplayer.is_server() or schrein_lvl() >= SCHREIN_MAX:
		return
	var price := schrein_price()
	if money < price:
		_tell(_sender(), "Zu wenig Geld.")
		return
	money -= price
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
	req_ping.rpc_id(peer, best, "SCHATZ: " + what)
	_tell(peer, "Die Karte zeigt: %s, %d m entfernt. Folge dem gelben Punkt!" % [what, int(pp.distance_to(best))])


func _fill_schreinerei() -> void:
	overlay_title.text = "SCHREINEREI  Stufe %d" % schrein_lvl()
	var top := _row(overlay_body)
	var wl := _lbl(top, 20, Color(1, 0.85, 0.3))
	wl.text = "Holz im Lager: %d" % wood_store
	wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in 2:
		var tb := _btn(top, ["Möbel bauen", "Auftraege"][i], true, func():
			schrein_tab = i
			_fill_overlay())
		tb.theme_type_variation = "TabButton"
		tb.toggle_mode = true
		tb.button_pressed = schrein_tab == i
		tb.custom_minimum_size = Vector2(190, 44)
	if schrein_tab == 0:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 8)
		overlay_body.add_child(grid)
		for it in MOEBEL:
			var item: String = it
			var locked: bool = MOEBEL[item][1] > schrein_lvl()
			var c := _card(grid, "card_off" if locked else "card")
			c.custom_minimum_size = Vector2(390, 0)
			var r := _row(c)
			_item_icon(r, item, 52)
			var l := _lbl(r, 16, Color(0.3, 0.18, 0.08))
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if locked:
				l.text = "%s\nab Schreinerei Stufe %d" % [ITEMS[item].name, MOEBEL[item][1]]
			else:
				l.text = "%s   %d Holz\nWert %s%s" % [ITEMS[item].name, MOEBEL[item][0], fmt(item_value(item)), ("\n" + ITEMS[item].use) if ITEMS[item].use != "" else ""]
				_btn(r, "Bauen", wood_store >= MOEBEL[item][0], func(): req_moebel.rpc_id(1, item)).custom_minimum_size = Vector2(100, 0)
		if schrein_lvl() < SCHREIN_MAX:
			var up := _card(overlay_body)
			var ur := _row(up)
			var ul := _lbl(ur, 17, Color(0.3, 0.18, 0.08))
			ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ul.text = "Werkstatt ausbauen auf Stufe %d\nNeue Möbel und grössere Aufträge" % (schrein_lvl() + 1)
			_btn(ur, "Ausbauen\n%s" % fmt(schrein_price()), money >= schrein_price(), func(): req_schrein_up.rpc_id(1))
		var hint := _lbl(overlay_body, 15, Color(0.85, 0.85, 0.78))
		hint.text = "Möbel landen im Rucksack. Verkaufen kannst du sie im Rucksack-Menü (Tab), mehr Geld gibt es für Aufträge."
		return
	var orders: Array = prog.get("orders", [])
	if orders.is_empty():
		_lbl(overlay_body, 18, Color(1, 0.9, 0.62)).text = "Gleich kommen neue Aufträge ..."
		if multiplayer.is_server():
			_ensure_orders()
			sync_prog.rpc(prog)
		return
	for oi in orders.size():
		var o: Dictionary = orders[oi]
		var k: int = int(o.k)
		var c := _card(overlay_body, "card")
		var r := _row(c)
		_item_icon(r, o.i, 60)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(v)
		var head := _lbl(v, 19, Color(0.3, 0.18, 0.08))
		head.text = ("GROSSAUFTRAG  " if o.get("big", false) else "") + "%s  (Stammkunde Stufe %d)" % [KUNDEN[k].n, kunde_lvl(k)]
		if font_bold:
			head.add_theme_font_override("font", font_bold)
		var have := int(my_inv.get(o.i, 0))
		_lbl(v, 16, Color(0.35, 0.22, 0.1)).text = "Will: %d x %s   (geliefert %d, du hast %d)" % [int(o.n), ITEMS[o.i].name, int(o.got), have]
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 16)
		bar.max_value = float(o.n)
		bar.value = float(o.got)
		v.add_child(bar)
		_btn(r, "Liefern\n+%s" % fmt(order_reward(o)), have > 0, func(): req_deliver.rpc_id(1, oi)).custom_minimum_size = Vector2(150, 0)
	_lbl(overlay_body, 15, Color(0.85, 0.85, 0.78)).text = "Alle können bei einem Auftrag mitliefern. Jeder erfüllte Auftrag macht den Kunden treuer (+10 % pro Stammkunden-Stufe)."


func _item_icon(parent: Node, item: String, sz := 44) -> void:
	var ic := TextureRect.new()
	ic.texture = icon_tex("item_" + item)
	ic.custom_minimum_size = Vector2(sz, sz)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parent.add_child(ic)


# ---------------------------------------------------------------- v20: Lager & Basis
const HELFER_NAMEN := ["Gustav", "Hilde", "Knut", "Frieda", "Bodo", "Lotte", "Ede", "Wilma", "Horst", "Trudi", "Kalle", "Rosi"]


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
	var now := Time.get_unix_time_from_system()
	var last: float = float(beet_t.get(id, 0.0))
	if now - last < BEET_TIME:
		_tell(sender, "Noch nicht reif. Noch %d Sekunden." % int(BEET_TIME - (now - last)))
		return
	beet_t[id] = now
	var fruit: String = ["kokos", "melone", "banane", "melone", "kokos"][randi() % 5]
	var n := 1 + randi() % 2
	_give(sender, fruit, n)
	_tell(sender, "Geerntet: %d x %s!" % [n, ITEMS[fruit].name])


func helfer_name(k: int) -> String:
	return HELFER_NAMEN[k % HELFER_NAMEN.size()]


## v20: Bau-Leiste unten (statt nur Text): zeigt die Bauteile um die Auswahl herum
var build_bar: HBoxContainer
var build_bar_key := ""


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
	var show := build_mode and moving_station == "" and overlay_kind == ""
	build_bar.visible = show
	if not show:
		return
	var avail := _avail_pieces()
	var key := "%d/%d/%d" % [build_sel, avail.size(), wood_store]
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
		var c := _card(build_bar, "card" if wood_store >= int(PIECES[t].cost) and money >= float(PIECES[t].get("geld", 0.0)) * geld_s() else "card_off")
		c.custom_minimum_size = Vector2(150 if off == 0 else 120, 0)
		c.size_flags_vertical = Control.SIZE_SHRINK_END
		c.modulate = Color.WHITE if off == 0 else Color(1, 1, 1, 0.75)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		c.add_child(v)
		var ic := icon_tex("pc_" + str(PIECES[t].get("m", "")).to_lower()) if PIECES[t].has("m") and PIECES[t].get("f", "") == "" else null
		if PIECES[t].get("f", "") == "moebel":
			ic = icon_tex("item_" + {"Stuhl": "stuhl", "Schrank": "schrank", "Pferd": "pferd", "Thron": "thron"}.get(PIECES[t].m, ""))
		if PIECES[t].get("f", "") in ["werkstatt", "aexte"]:
			ic = icon_tex("wk_" + str(PIECES[t].m).to_lower())
		if ic:
			var tr := TextureRect.new()
			tr.texture = ic
			tr.custom_minimum_size = Vector2(44, 44)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			v.add_child(tr)
		var l := _lbl(v, 17 if off == 0 else 14, Color(0.3, 0.18, 0.08))
		l.text = ("%s\n%s Geld" % [PIECES[t].name, fmt(PIECES[t].geld * geld_s())]) if PIECES[t].has("geld") else ("%s\n%d Holz" % [PIECES[t].name, int(PIECES[t].cost)])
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
	return clampf((Time.get_unix_time_from_system() - float(p.t)) / grow, 0.0, 1.0)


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
	lamp.light_color = Color(0.8, 0.35, 1.0)
	lamp.light_energy = 2.2
	lamp.omni_range = 5.5
	lamp.position = Vector3(0.4, 1.75, 1.2)
	geheim_root.add_child(lamp)
	var glow := OmniLight3D.new()  # Schein aus den Ritzen, nachts von weitem zu sehen
	glow.light_color = Color(0.75, 0.3, 1.0)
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
	_send_team(0, "Psst... im Teak-Tal steht eine verdächtige Hütte mit lila Licht. Niemand weiss, was da drin wächst.")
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
				_tell(sender, "Zu wenig Geld für Samen.")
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
			_tell(sender, "Ernte: %d x %s. Ab an den Drehtisch!" % [n, ITEMS[p.s].name])
			ps[i] = {"s": "", "t": 0.0, "w": false}
	prog.pots = ps
	sync_prog.rpc(prog)


## Host: fertig gedrehte Ware. Qualitaet aus dem Minispiel gibt Extra-Stueck (wie die Sterne im Spiel).
@rpc("any_peer", "call_local", "reliable")
func req_roll(recipe: String, q: float) -> void:
	if not multiplayer.is_server() or not RAUCH.has(recipe):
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
	_tell(sender, "%d x %s gedreht!" % [stars, ITEMS[recipe].name])


func _geheim_roll(recipe: String) -> void:
	if roll_ui:
		return
	roll_ui = load("res://roll.gd").new()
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
	overlay_title.text = "GEHEIME HUETTE      Team-Geld: " + fmt(money)
	var top := _row(overlay_body)
	var wl := _lbl(top, 19, Color(0.85, 0.65, 1.0))
	wl.text = "Dabei: %d Tabak, %d Gras" % [int(my_inv.get("tabak", 0)), int(my_inv.get("gras", 0))]
	wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in 3:
		var tb := _btn(top, ["Pflanzen", "Drehtisch", "Hexenkessel"][i], true, func():
			geheim_tab = i
			_fill_overlay())
		tb.theme_type_variation = "TabButton"
		tb.toggle_mode = true
		tb.button_pressed = geheim_tab == i
		tb.custom_minimum_size = Vector2(170, 44)
	if geheim_tab == 0:
		_fill_pots()
	elif geheim_tab == 1:
		_fill_drehtisch()
	else:
		_fill_kessel()


func _fill_pots() -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	overlay_body.add_child(grid)
	var ps := pots()
	for i in ps.size():
		var pi: int = i
		var p: Dictionary = ps[i]
		var c := _card(grid, "card")
		c.custom_minimum_size = Vector2(262, 0)
		var v := VBoxContainer.new()
		c.add_child(v)
		var r := _row(v)
		var ic := TextureRect.new()
		ic.texture = icon_tex("item_%spflanze" % p.s if p.s != "" else "st_geheim")
		ic.custom_minimum_size = Vector2(54, 54)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = Color.WHITE if p.s != "" else Color(1, 1, 1, 0.4)
		r.add_child(ic)
		var l := _lbl(r, 16, Color(0.3, 0.18, 0.08))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if p.s == "":
			l.text = "Topf %d\nleer" % (i + 1)
			for k in PLANT:
				var kk: String = k
				_btn(v, "%s pflanzen  %s" % [PLANT[k].name, fmt(seed_price(k))], money >= seed_price(k), func(): req_pot.rpc_id(1, pi, "plant", kk))
			continue
		var k := pot_prog(p)
		var left := int(ceil((1.0 - k) * PLANT[p.s].grow * (0.6 if p.w else 1.0)))
		l.text = "%s\n%s" % [PLANT[p.s].name, "ERNTEREIF!" if k >= 1.0 else "noch %d:%02d%s" % [left / 60, left % 60, "  (gegossen)" if p.w else ""]]
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		bar.max_value = 1.0
		bar.value = k
		v.add_child(bar)
		if k >= 1.0:
			_btn(v, "Ernten (%d x)" % PLANT[p.s].yield, true, func(): req_pot.rpc_id(1, pi, "harvest", ""))
		else:
			_btn(v, "Giessen (40 % schneller)" if not p.w else "Wächst unter Lila-Licht...", not p.w, func(): req_pot.rpc_id(1, pi, "water", ""))
	if ps.size() < POT_MAX:
		var up := _card(overlay_body)
		var ur := _row(up)
		var ul := _lbl(ur, 17, Color(0.3, 0.18, 0.08))
		ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ul.text = "Noch ein Topf unter die Lampen (%d / %d)" % [ps.size(), POT_MAX]
		_btn(ur, "Kaufen\n%s" % fmt(pot_price()), money >= pot_price(), func(): req_pot.rpc_id(1, -1, "buy", ""))
	_lbl(overlay_body, 15, Color(0.85, 0.85, 0.78)).text = "Pflanzen wachsen auch, wenn keiner da ist. Ernte landet im Rucksack, dann am Drehtisch selbst drehen."


func _fill_drehtisch() -> void:
	var info := {
		"zigarette": ["1 Tabak", "+30 % Hack-Schaden für 5 Minuten"],
		"joint": ["1 Gras + 1 Tabak", "Schwachstellen riesig (viel mehr KRITISCH), Fressflash: Essen wirkt doppelt. 6 Minuten"],
		"zigarre": ["3 Tabak", "Holz verkaufen bringt +50 % für 7 Minuten. Sehr vornehm."],
	}
	for it in RAUCH:
		var item: String = it
		var can := true
		for k in RAUCH[item].need:
			can = can and int(my_inv.get(k, 0)) >= int(RAUCH[item].need[k])
		var c := _card(overlay_body, "card" if can else "card_off")
		var r := _row(c)
		_item_icon(r, item, 60)
		var l := _lbl(r, 16, Color(0.3, 0.18, 0.08))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 380
		l.text = "%s   (braucht %s)\n%s" % [ITEMS[item].name, info[item][0], info[item][1]]
		_btn(r, "Drehen", can, func(): _geheim_roll(item)).custom_minimum_size = Vector2(110, 0)
		var have := int(my_inv.get(item, 0))
		_btn(r, "Rauchen\n(%d da)" % have, have > 0, func():
			req_item.rpc_id(1, item, "use")
			open_overlay("")).custom_minimum_size = Vector2(110, 0)
	_lbl(overlay_body, 15, Color(0.85, 0.85, 0.78)).text = "Gut gedreht = mehr Stück: 2 Sterne +1, 3 Sterne +2. Rauchen geht auch im Rucksack (Tab)."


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
		var need: Dictionary = MIX[item].need
		var can := true
		var parts := []
		for k in need:
			can = can and int(my_inv.get(k, 0)) >= int(need[k])
			parts.append("%d %s" % [int(need[k]), ITEMS[k].name])
		var c := _card(overlay_body, "card" if can else "card_off")
		var r := _row(c)
		_item_icon(r, item, 60)
		var l := _lbl(r, 16, Color(0.3, 0.18, 0.08))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 380
		l.text = "%s   (braucht %s)\n%s" % [ITEMS[item].name, ", ".join(parts), ITEMS[item].use]
		_btn(r, "Mischen", can, func():
			req_mix.rpc_id(1, item)
			play_sfx("pluck", null, -4.0, 0.5)).custom_minimum_size = Vector2(110, 0)
		var have := int(my_inv.get(item, 0))
		_btn(r, ("Zuenden" if item == "feuerwerk" else "Trinken") + "\n(%d da)" % have, have > 0, func():
			req_item.rpc_id(1, item, "use")
			open_overlay("")).custom_minimum_size = Vector2(110, 0)
	_lbl(overlay_body, 15, Color(0.85, 0.85, 0.78)).text = "Tränke wirken viel länger als Obst. Raketen am besten draussen zünden, nachts sieht es am besten aus."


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
	var tail := _spark_emitter(Color(1, 0.75, 0.3), 90, 0.8, 0.7)
	tail.local_coords = false
	tail.gravity = Vector3(0, -4, 0)
	tail.direction = Vector3(0, -1, 0)
	tail.spread = 25.0
	rk.add_child(tail)
	tail.emitting = true
	play_sfx("zisch", start, -6.0, 0.8)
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


func _spark_emitter(c: Color, amount: int, life: float, sz: float) -> CPUParticles3D:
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
	m.emission_energy_multiplier = 5.0
	m.set("disable_fog", true)
	e.material_override = m
	e.scale_amount_curve = Curve.new()
	e.scale_amount_curve.add_point(Vector2(0, 1))
	e.scale_amount_curve.add_point(Vector2(1, 0))
	return e


## Eine Explosionsstufe; Stufe 0 und 1 werfen weitere kleinere Kugeln, die nachknallen.
func _firework_burst(pos: Vector3, size: float, stage: int) -> void:
	var c: Color = FW_COLORS[randi() % FW_COLORS.size()]
	var e := _spark_emitter(c, int(320 * size), 2.6 * size, 1.7 * size)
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
	var ring := _spark_emitter(c.lightened(0.6), int(140 * size), 1.6 * size, 1.2 * size)  # weisser Glitzerring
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
	li.light_energy = 12.0 * size
	li.omni_range = 90.0 * size
	add_child(li)
	li.global_position = pos
	var tw := create_tween()
	tw.tween_property(li, "light_energy", 0.0, 1.2)
	tw.tween_callback(li.queue_free)
	play_sfx("fall", pos, 8.0 * size, 0.35 + 0.15 * stage)
	play_sfx("crit", pos, 4.0, 0.5)
	if stage == 0:
		event_flash = maxf(event_flash, 0.35)
		_shake_near(pos, 0.25, 120.0)
	if stage < 2:
		for i in (6 if stage == 0 else 3):
			var to := pos + Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)).normalized() * (18.0 * size)
			get_tree().create_timer(0.9 + randf() * 0.7 + 0.3 * stage).timeout.connect(func(): _firework_burst(to, size * 0.55, stage + 1))
	else:  # Knister-Knister zum Schluss
		for i in 3:
			get_tree().create_timer(0.3 + i * 0.15).timeout.connect(func(): play_sfx("pop", pos, -2.0, randf_range(1.5, 2.5)))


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
	if DisplayServer.get_name() == "headless":
		return
	var p := _player(peer)
	if p == null:
		return
	var ego: bool = p.first_person and p.view_pivot != null
	var prop := Node3D.new()
	if ego:
		p.view_pivot.add_child(prop)
		prop.position = Vector3(-0.05, 0.06, -0.12)
		prop.scale = Vector3.ONE * 0.6
	else:
		p.model.add_child(prop)
		prop.position = Vector3(0.08, 1.66, -0.3)
	var len: float = {"zigarette": 0.16, "joint": 0.2, "zigarre": 0.24}[item]
	var thick: float = {"zigarette": 0.014, "joint": 0.02, "zigarre": 0.03}[item]
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = thick * (1.4 if item == "joint" else 1.0)
	cm.bottom_radius = thick
	cm.height = len
	cm.radial_segments = 8
	body.mesh = cm
	body.material_override = _mat(Color(0.97, 0.96, 0.92) if item != "zigarre" else Color(0.42, 0.26, 0.13))
	body.rotation.x = PI / 2
	body.position.z = -len * 0.5
	prop.add_child(body)
	var tipm := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = thick * 1.3
	sm.height = thick * 2.6
	tipm.mesh = sm
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(1, 0.4, 0.1)
	em.emission_enabled = true
	em.emission = Color(1, 0.35, 0.05)
	em.emission_energy_multiplier = 3.0
	tipm.material_override = em
	tipm.position.z = -len
	prop.add_child(tipm)
	if item == "zigarette":  # Filter
		var fm := MeshInstance3D.new()
		var fc := CylinderMesh.new()
		fc.top_radius = thick * 1.02
		fc.bottom_radius = thick * 1.02
		fc.height = len * 0.3
		fm.mesh = fc
		fm.material_override = _mat(Color(0.95, 0.62, 0.28))
		fm.rotation.x = PI / 2
		fm.position.z = -len * 0.15
		prop.add_child(fm)
	var smoke := CPUParticles3D.new()
	smoke.amount = 26 if item != "zigarre" else 40
	smoke.lifetime = 2.6
	smoke.local_coords = false
	smoke.direction = Vector3.UP
	smoke.spread = 25.0
	smoke.gravity = Vector3(0.15, 0.5, 0)
	smoke.initial_velocity_min = 0.05
	smoke.initial_velocity_max = 0.25
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.2))
	curve.add_point(Vector2(1, 1.0))
	smoke.scale_amount_curve = curve
	var grad := Gradient.new()
	var base := Color(0.85, 0.75, 1.0) if item == "joint" else Color(0.85, 0.85, 0.85)
	grad.set_color(0, Color(base, 0.55))
	grad.set_color(1, Color(base, 0.0))
	smoke.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2(0.18, 0.18)
	var qm := StandardMaterial3D.new()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.albedo_texture = _puff_tex()
	q.material = qm
	smoke.mesh = q
	smoke.position.z = -len
	prop.add_child(smoke)
	play_sfx("pop", p.global_position, -8.0, 0.6)
	var tw := create_tween()
	for k in 5:  # alle paar Sekunden ein dicker Zug: Glut leuchtet auf
		tw.tween_interval(3.2)
		tw.tween_property(em, "emission_energy_multiplier", 9.0, 0.25)
		tw.tween_property(em, "emission_energy_multiplier", 3.0, 0.6)
	tw.tween_interval(1.0)
	tw.tween_callback(func():
		smoke.emitting = false
		body.visible = false
		tipm.visible = false)
	tw.tween_interval(3.0)
	tw.tween_callback(prop.queue_free)


var _puff_cache: Texture2D
func _puff_tex() -> Texture2D:
	if _puff_cache == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 32
		gt.height = 32
		_puff_cache = gt
	return _puff_cache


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
	if rausch_rect == null:
		rausch_rect = ColorRect.new()
		rausch_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rausch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/rausch.gdshader")
		rausch_rect.material = sm
		ui_root.add_child(rausch_rect)
		ui_root.move_child(rausch_rect, 0)  # unter der ganzen UI, ueber der 3D-Welt
	rausch_rect.visible = in_game
	var m: ShaderMaterial = rausch_rect.material
	m.set_shader_parameter("wobble", lv.joint)
	m.set_shader_parameter("hue", lv.joint)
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
const KAPI_SPEED := [1.0, 1.55, 1.85, 2.2]
const KAPI_BAG := [0, 3, 6, 10]
const TRANSPORT_ZONE := {"kapi": 2, "gleiter": 4, "haken": 6}
const TRANSPORT_NAME := {"kapi": "Reittier Kapi", "gleiter": "Blaetter-Gleiter", "haken": "Enterhaken"}


func kapi_lvl() -> int:
	return clampi(int(prog.get("kapi", 0)), 0, KAPI_MAX)


func has_gear(k: String) -> bool:
	return int(prog.get(k, 0)) > 0


func transport_price(k: String) -> float:
	if k == "kapi":
		return zone_price(2) * 2.0 * pow(12.0, kapi_lvl())
	return zone_price(TRANSPORT_ZONE[k]) * 1.5


func _transport_can(k: String) -> bool:
	if unlocked_zone < int(TRANSPORT_ZONE[k]):
		return false
	return kapi_lvl() < KAPI_MAX if k == "kapi" else not has_gear(k)


func _fill_transport() -> void:
	var desc := {
		"kapi": "Ein Riesen-Wasserschwein für jeden im Team. [H] aufsteigen: %d %% schneller, Satteltaschen +%d Holz" % [int((KAPI_SPEED[mini(kapi_lvl() + 1, KAPI_MAX)] - 1.0) * 100.0), KAPI_BAG[mini(kapi_lvl() + 1, KAPI_MAX)]],
		"gleiter": "Im Fallen [Leertaste] halten und durch die Luft segeln. Am besten vom Ausguck oder nach dem Enterhaken!",
		"haken": "[G] Haken auf einen Baum oder Felsen werfen und dich hinziehen lassen (40 m)",
	}
	for k in ["kapi", "gleiter", "haken"]:
		if unlocked_zone < int(TRANSPORT_ZONE[k]):
			_lbl(overlay_body, 16, Color(0.8, 0.75, 0.7)).text = "%s: ab Zone %d" % [TRANSPORT_NAME[k], TRANSPORT_ZONE[k]]
		elif _transport_can(k):
			var nm: String = TRANSPORT_NAME[k] + (" Stufe %d" % (kapi_lvl() + 1) if k == "kapi" else "")
			_shop_row(nm, desc[k], transport_price(k), k)
		else:
			_lbl(overlay_body, 16, Color(0.7, 1.0, 0.6)).text = "%s: hast du schon!  (%s)" % [TRANSPORT_NAME[k], {"kapi": "[H]", "gleiter": "Leertaste im Fallen", "haken": "[G]"}[k]]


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
		mi.mesh = glb_mesh("res://models/welt.glb", "Steinkreis")  # art/welt.py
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


# ---------------------------------------------------------------- v25: Faehigkeiten (spaeter im Spiel, ab Zone 6)
const ABILITIES := {
	"ab_wirbel": {"name": "Wirbelwind", "zone": 9, "cd": 25.0, "key": "Q", "desc": "Alle Bäume bis 5 m um dich herum bekommen 3x Schaden"},
	"ab_abprall": {"name": "Abprall-Axt", "zone": 10, "cd": 18.0, "key": "R", "desc": "Die Axt springt von Baum zu Baum: bis zu 6 Bäume, je 2x Schaden"},
	"ab_sog": {"name": "Holz-Sog", "zone": 12, "cd": 40.0, "key": "F", "desc": "Saugt alles Holz und alle Sachen bis 30 m in deinen Rucksack"},
}
var ab_cd := {}        # lokal: Faehigkeit -> Ende der Abklingzeit (msec)
var ab_srv_cd := {}    # Host: "peer:faehigkeit" -> Ende (msec)
var ab_slots := {}


func ability_price(k: String) -> float:
	return zone_price(int(ABILITIES[k].zone)) * 2.0


func _fill_abilities() -> void:
	var head := _lbl(overlay_body, 20, Color(1, 0.85, 0.3))
	head.text = "FAEHIGKEITEN (fürs ganze Team, Taste drücken zum Benutzen)"
	for k in ABILITIES:
		var a: Dictionary = ABILITIES[k]
		if has_gear(k):
			_lbl(overlay_body, 17, Color(0.7, 1, 0.7)).text = "%s: gelernt! Taste [%s]  (Abklingzeit %d s)" % [a.name, a.key, int(a.cd)]
		elif unlocked_zone < int(a.zone):
			_lbl(overlay_body, 17, Color(0.8, 0.8, 0.8)).text = "%s: ab Zone %d" % [a.name, int(a.zone)]
		else:
			_shop_row(a.name + "  [%s]" % a.key, a.desc, ability_price(k), k)


func _ability_input(event: InputEvent) -> bool:
	if event.is_action_pressed("werfen"):  # Update 36
		if overlay_kind == "" and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or mobile):
			_throw_input()
		return true
	for k in ABILITIES:
		if not event.is_action_pressed(k):
			continue
		if overlay_kind != "" or (Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not mobile):
			return true
		if not has_gear(k):
			notify_local("%s kannst du in der Schmiede lernen (ab Zone %d)." % [ABILITIES[k].name, int(ABILITIES[k].zone)])
			return true
		var left := (float(ab_cd.get(k, 0)) - Time.get_ticks_msec()) / 1000.0
		if left > 0.0:
			notify_local("%s lädt noch %d s." % [ABILITIES[k].name, ceili(left)])
			return true
		ab_cd[k] = Time.get_ticks_msec() + int(float(ABILITIES[k].cd) * 1000.0)
		req_ability.rpc_id(1, k)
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


@rpc("any_peer", "call_local", "reliable")
func req_ability(k: String) -> void:
	if not multiplayer.is_server() or not ABILITIES.has(k) or not has_gear(k):
		return
	var sender := _sender()
	var p := _player(sender)
	if p == null:
		return
	var key := "%d:%s" % [sender, k]
	var now := Time.get_ticks_msec()
	if now < int(ab_srv_cd.get(key, 0)) - 500:
		return
	ab_srv_cd[key] = now + int(float(ABILITIES[k].cd) * 1000.0)
	var pp: Vector3 = p.global_position
	var pts := PackedVector3Array()
	var boost := (2.0 if _srv_buff(sender, "power") else 1.0) * (1.3 if _srv_buff(sender, "zig") else 1.0)
	match k:
		"ab_wirbel":
			for i in _trees_near(pp, 5.0):
				_damage_tree(sender, i, tool_dmg_fuer(sender) * hard_mult(tree_zone(i)) * 3.0 * boost, pp)
		"ab_abprall":
			var near := _trees_near(pp, 14.0)
			near.sort_custom(func(a, b): return _flat(pp).distance_to(tree_pos(a)) < _flat(pp).distance_to(tree_pos(b)))
			for i in near.slice(0, 6):
				pts.append(tree_pos(i) + Vector3(0, 1.2, 0))
				_damage_tree(sender, i, tool_dmg_fuer(sender) * hard_mult(tree_zone(i)) * 2.0 * boost, pp)
		"ab_sog":
			for id in drops.keys():
				if drops.has(id) and _flat(drops[id].node.global_position).distance_to(_flat(pp)) < 30.0:
					pts.append(drops[id].node.global_position)
					_server_take(sender, id)
	ability_fx.rpc(sender, k, pts)


@rpc("authority", "call_local", "reliable")
func ability_fx(peer: int, k: String, pts: PackedVector3Array) -> void:
	var p := _player(peer)
	if p == null or DisplayServer.get_name() == "headless":
		return
	var pp: Vector3 = p.global_position
	match k:
		"ab_wirbel":
			play_sfx("crit", pp, 2.0, 0.7)
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.8
			tm.outer_radius = 1.0
			ring.mesh = tm
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.75, 0.95, 1.0, 0.8)
			ring.material_override = m
			ring.position = pp + Vector3(0, 1.0, 0)
			add_child(ring)
			var tw := create_tween().set_parallel()
			tw.tween_property(ring, "scale", Vector3(5.5, 1.5, 5.5), 0.45).set_ease(Tween.EASE_OUT)
			tw.tween_property(ring, "rotation:y", TAU * 2.0, 0.45)
			tw.tween_property(m, "albedo_color:a", 0.0, 0.45)
			tw.chain().tween_callback(ring.queue_free)
			chips(pp + Vector3(0, 1, 0), Color(0.8, 1, 1), 24)
			if p == local_player:
				local_player.shake(0.3)
		"ab_abprall":
			var ax := MeshInstance3D.new()
			ax.mesh = glb_mesh("res://models/werkzeug.glb", "Tool0")
			ax.scale = Vector3.ONE * 1.6
			ax.position = pp + Vector3(0, 1.4, 0)
			add_child(ax)
			var tw := create_tween()
			for q in pts:
				tw.tween_property(ax, "position", q, 0.16)
				tw.parallel().tween_property(ax, "rotation:z", ax.rotation.z - TAU, 0.16)
				tw.tween_callback(func():
					chips(q, Color(1, 0.85, 0.4), 12)
					play_sfx("chop", q, 2.0, 1.2))
			tw.tween_property(ax, "position", pp + Vector3(0, 1.4, 0), 0.25)
			tw.tween_callback(ax.queue_free)
		"ab_sog":
			play_sfx("coin", pp, 0.0, 0.7)
			for q in pts:
				chips(q, Color(0.4, 1.0, 0.7), 4)
			float_text(pp + Vector3(0, 2.6, 0), "SOG! %d Sachen" % pts.size(), Color(0.5, 1.0, 0.8), 90)


func _build_ability_bar() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_top = -70
	bar.offset_bottom = -10
	bar.offset_left = 180
	bar.offset_right = 420
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(bar)
	for k in ABILITIES:
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", hud_sb(6))
		pc.custom_minimum_size = Vector2(56, 56)
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(pc)
		var ic := TextureRect.new()
		ic.texture = icon_tex(k)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(ic)
		var key := _lbl(pc, 15, Color(0.6, 1.0, 1.0))
		key.text = ABILITIES[k].key
		key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var cd := _lbl(pc, 24)
		cd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cd.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cd.add_theme_constant_override("outline_size", 8)
		cd.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
		ab_slots[k] = {"panel": pc, "icon": ic, "cd": cd}


func _update_ability_bar() -> void:
	for k in ab_slots:
		var sl: Dictionary = ab_slots[k]
		sl.panel.visible = has_gear(k)
		var left := (float(ab_cd.get(k, 0)) - Time.get_ticks_msec()) / 1000.0
		sl.cd.text = str(ceili(left)) if left > 0.0 else ""
		sl.icon.modulate = Color(0.35, 0.35, 0.4) if left > 0.0 else Color.WHITE


# ---------------------------------------------------------------- v26: Story & Ereignisse (Tagebuch, Holzkisten, Meteorit)
const TAGEBUCH := [
	"Tag 1. Ich bin Bartholomaeus. Mein Bart ist länger als mein Arm. Heute habe ich im Dschungel einen Baum gesehen, der bis in die Wolken wächst. Den will ich fällen.",
	"Tag 9. Der Riesenbaum ist weit weg. Dazwischen: Bambus, Kiefern und Affen. Die Affen klauen mein Holz. Ich habe ihnen Bananen gegeben. Sie klauen trotzdem.",
	"Tag 23. Ich habe ein Faultier getroffen. Es heisst Fritz und spielt Musik. Er sagt, der Riesenbaum war einmal ein ganz normaler Samen. Ein sehr ehrgeiziger Samen.",
	"Tag 40. Meine Axt war stumpf. Ich habe sie an einem Stein geschliffen. Der Stein war ein Tempel. Die Leute im Tempel waren nicht begeistert.",
	"Tag 58. Die Bäume hier haben Rinde wie Schuppen. Und sie sind zäh. Ich glaube, sie halten mich für einen Witz.",
	"Tag 77. Nach dem Regen wachsen Pilze. Einer war aus Gold. Ich habe ihn gegessen. Danach habe ich drei Tage lang Geld gezählt, das ich gar nicht hatte.",
	"Tag 95. In einer Lichtung steht ein Steinkreis. Die Steine summen. Wer dort steht, wird ein bisschen reicher. Ich habe dort geschlafen. Hat nicht geholfen.",
	"Tag 120. Ich habe ein Wasserschwein gezähmt. Es heisst Kapi. Es ist schneller als ich und kluger. Es ist jetzt der Chef.",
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
	_send_team(0, "%s hat eine Tagebuch-Seite gefunden! (%d / %d)  [J] lesen. +1 %% Geld für immer." % [_pname(sender), b.size(), TAGEBUCH.size()])
	page_fx.rpc(b.size())


@rpc("authority", "call_local", "reliable")
func page_fx(n: int) -> void:
	show_banner("TAGEBUCH-SEITE %d" % n, "Drücke [J] zum Lesen" if n < TAGEBUCH.size() else "Alle Seiten! Die Legende ist komplett.")
	play_fanfare()


func _fill_tagebuch() -> void:
	var b: Array = prog.get("buch", [])
	overlay_title.text = "TAGEBUCH  %d / %d      Team-Geld: %s" % [b.size(), TAGEBUCH.size(), fmt(money)]
	var intro := _lbl(overlay_body, 18, Color(1, 0.9, 0.62))
	intro.text = "Die Legende vom Ur-Holzfäller Bartholomaeus"
	for i in TAGEBUCH.size():
		var c := _card(overlay_body, "card" if i < b.size() else "card_off")
		var l := _lbl(c, 17, Color(0.3, 0.18, 0.08))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 760
		l.text = TAGEBUCH[i] if i < b.size() else "Seite %d: ???   (noch nicht gefunden)" % (i + 1)


## Host: Holzkiste aufmachen. Kleine Ueberraschung, manchmal eine grosse.
func _open_kiste(sender: int) -> void:
	var r := randf()
	var msg := ""
	if r < 0.45:
		var v := zone_value(unlocked_zone) * 30.0 * mill_mult()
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
	_send_team(0, "%s macht eine Holzkiste auf: %s!" % [_pname(sender), msg])


@rpc("authority", "call_local", "reliable")
func meteor_fx(pos: Vector3, dur := 2.2) -> void:
	req_ping(pos + Vector3(0, 6, 0), "METEORIT!")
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
		play_sfx("fall", pos, 6.0, 0.4)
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
	["boss1", "Riesentoeter", "Einen Bossbaum gefällt."],
	["zone3", "Weiter rein", "Zone 4 freigeschaltet."],
	["zone6", "Tief im Dschungel", "Zone 9 freigeschaltet."],
	["zone10", "Wo noch keiner war", "Zone 15 freigeschaltet."],
	["mio", "Millionaer", "1 Mio Geld verdient."],
	["mrd", "Milliardaer", "1 Mrd Geld verdient."],
	["blatt", "Neuanfang", "Erstes goldenes Sägeblatt (Prestige)."],
	["buch10", "Sammler", "10 Einträge im Sammelbuch."],
	["licht5", "Entdecker", "5 geheime Lichtungen gefunden."],
	["seiten", "Die ganze Legende", "Alle 12 Tagebuch-Seiten gefunden."],
	["helfer20", "Chef vom Ganzen", "20 Helfer eingestellt."],
	["basis3", "Baumeister", "Basis auf Stufe 3 gebracht."],
	["team", "Zusammen stark", "Mit mindestens 2 Leuten gespielt."],
	["kapi", "Reiter", "Das Reittier Kapi gekauft."],
]
var erf_acc := 0.0
var compass: Control
var tb_tab := 0


## Host: alle 3 s schauen, ob ein neuer Erfolg geschafft ist. Jeder bringt einmal Geld.
func _erf_tick(delta: float) -> void:
	if not in_game or not multiplayer.is_server():
		return
	erf_acc += delta
	if erf_acc < 3.0:
		return
	erf_acc = 0.0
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
		"zone3": unlocked_zone >= 4, "zone6": unlocked_zone >= 9, "zone10": unlocked_zone >= 15, "mio": earned >= 1e6, "mrd": earned >= 1e9,
		"blatt": blades >= 1, "buch10": prog.get("book", {}).size() >= 10, "licht5": prog.get("licht", []).size() >= 5,
		"seiten": prog.get("buch", []).size() >= TAGEBUCH.size(), "helfer20": hs >= 20, "basis3": base_level >= 3,
		"team": players_node.get_child_count() >= 2, "kapi": kapi_lvl() >= 1}
	var done: Array = prog.get("erf", [])
	for e in ERFOLGE:
		if e[0] in done or not ok.get(e[0], false):
			continue
		done.append(e[0])
		prog.erf = done
		var v := zone_value(unlocked_zone) * 15.0 * mill_mult()  # v29: vorher 150, zu viel am Anfang
		money += v
		_send_team(0, "ERFOLG: %s!  +%s" % [e[1], fmt(v)])
		return  # einer nach dem anderen, sonst kommen 10 Meldungen auf einmal


# ---- Kompass oben unter dem Ziel

func _build_compass() -> void:
	compass = Control.new()
	compass.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	var ks := clampf(float(cfg.get("kompass", 1.3)), 0.8, 2.0)
	compass.offset_left = -310.0 * ks
	compass.offset_right = 310.0 * ks
	compass.offset_top = 10
	compass.offset_bottom = 10.0 + 30.0 * ks
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass.draw.connect(_draw_compass)
	ui_root.add_child(compass)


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
	var marks := [[CENTER, "Camp", Color(1, 0.75, 0.3)], [mega_pos(), "Mega", Color(1, 0.4, 0.3)], [VULKAN_POS, "Vulkan", Color(1, 0.55, 0.2)]]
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
	if unlocked_zone >= int(ETAGEN[0].zone) and me.x < CAVE_X - 200.0:
		marks.append([mine_door(), "Mine", Color(0.85, 0.7, 0.5)])
	if inseln_open() and me.x < CAVE_X - 200.0:
		marks.append([FLOSS_POS if me.z > -330.0 + INSEL_DZ else INSELN[0].pos, "Inseln", Color(0.4, 0.85, 1.0)])
	if feste and feste.haendler_pos() != Vector3.INF and me.x < CAVE_X - 200.0:
		marks.append([feste.haendler_pos(), "Mo", Color(0.75, 0.4, 1.0)])  # Update 68
	if waechter and me.x < CAVE_X - 200.0 and me.x > waechter.EXP_POS.x + 500.0:
		var wid: int = waechter._waechter_id()
		if wid >= 0:
			marks.append([specials[wid].pos, "Waechter", Color(0.4, 1.0, 0.8)])  # Update 72
	for p in players_node.get_children():
		if p != local_player:
			marks.append([p.global_position, p.player_name, Color(0.5, 0.8, 1)])
	if hud2 and hud2.ziel != Vector3.INF:  # Update 84: Ziel der obersten Aufgabe, immer mit Namen
		marks.append([hud2.ziel, "▼ " + hud2.ziel_name, Color(0.5, 1.0, 0.4), true])
	for m in marks:
		var d: Vector3 = m[0] - me
		if Vector2(d.x, d.z).length() < 6.0:
			continue
		var x := _compass_x(atan2(-d.x, -d.z), yaw, w)
		if x >= 0.0:
			var mc: Color = m[2]
			compass.draw_circle(Vector2(x, 4 * k), 3.0 * k, Color(mc, 0.75))  # Update 73: dezenter, Name nur wenn man fast hinschaut
			if m.size() > 3:
				compass.draw_circle(Vector2(x, h * 0.5), 6.0 * k, Color(mc, 0.9))
				_compass_text(x, h + 15.0 * k, m[1], mc, int(14 * k))
			elif absf(x - w * 0.5) < w * 0.18:
				_compass_text(x, h + 15.0 * k, m[1], Color(mc, 0.85), int(12 * k))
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
	mv.draw_circle(to_map.call(mega_pos()), 9.0, Color(1, 0.35, 0.25))
	for p in players_node.get_children():
		var q: Vector2 = to_map.call(p.global_position)
		if p == local_player:
			var f := Vector2(-sin(p.yaw), -cos(p.yaw))
			var r := Vector2(f.y, -f.x)
			mv.draw_colored_polygon(PackedVector2Array([q + f * 12, q - f * 6 + r * 7, q - f * 6 - r * 7]), Color.WHITE)
		else:
			mv.draw_circle(q, 6.0, Color(0.5, 0.8, 1))
			mv.draw_string(font_bold, q + Vector2(8, 5), p.player_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.9, 1))


# ---- Team-Fenster (Taste T): Emotes + Geschenke

func _fill_team() -> void:
	overlay_title.text = "TEAM      Emotes und Geschenke"
	if freunde.fill_tabs():  # Update 63: Reiter Handeln, Zuschauen, Statistik
		return
	_lbl(overlay_body, 20, Color(1, 0.85, 0.3)).text = "Emotes  (alle sehen eine Sprechblase über dir)"
	var r := _row(overlay_body)
	for i in EMOTES.size():
		if i == 6:
			r = _row(overlay_body)  # zweite Reihe: Tanzen
		_btn(r, EMOTES[i][0], true, func():
			req_emote.rpc_id(1, i)
			open_overlay(""))
	_lbl(overlay_body, 20, Color(1, 0.85, 0.3)).text = "Geschenke  (wird verpackt und liegt dann unterm Geschenke-Baum im Camp)"
	var any := false
	for p in players_node.get_children():
		if p == local_player:
			continue
		any = true
		var c := _card(overlay_body)
		var row := _row(c)
		var nl := _lbl(row, 19, Color(0.3, 0.18, 0.08))
		nl.text = p.player_name
		nl.custom_minimum_size.x = 150
		var n := 0
		var pid := int(str(p.name))
		for k in my_inv:
			if int(my_inv[k]) > 0 and ITEMS.has(k) and n < 5:
				n += 1
				var item: String = k
				_btn(row, "%s (%d)" % [ITEMS[k].name, int(my_inv[k])], true, func(): req_gift.rpc_id(1, pid, item))
		if n == 0:
			_lbl(row, 16, Color(0.4, 0.3, 0.2)).text = "Du hast nichts zum Verschenken."
	if not any:
		_lbl(overlay_body, 16, Color(0.85, 0.8, 0.65)).text = "Noch keiner da. Lade Freunde ein: Code steht im Esc-Menü."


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
	overlay_title.text = "ERFOLGE  %d / %d      Team-Geld: %s" % [done.size(), ERFOLGE.size(), fmt(money)]
	_lbl(overlay_body, 16, Color(0.85, 0.8, 0.65)).text = "Jeder Erfolg gibt einmal einen Batzen Geld."
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	overlay_body.add_child(grid)
	for e in ERFOLGE:
		var got: bool = e[0] in done
		var c := _card(grid, "card" if got else "card_off")
		c.custom_minimum_size = Vector2(250, 0)
		var v := VBoxContainer.new()
		c.add_child(v)
		_lbl(v, 18, Color(0.45, 0.25, 0.05) if got else Color(0.4, 0.35, 0.3)).text = ("✓ " if got else "") + e[1]
		var d := _lbl(v, 14, Color(0.3, 0.2, 0.1))
		d.text = e[2]
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


# ---- Controller (Xbox-Belegung, geht auch mit PlayStation)

func _add_pad_events() -> void:
	var buttons := {"jump": JOY_BUTTON_A, "interact": JOY_BUTTON_X, "inventory": JOY_BUTTON_Y, "view": JOY_BUTTON_RIGHT_STICK,
		"sprint": JOY_BUTTON_LEFT_STICK, "mount": JOY_BUTTON_DPAD_DOWN, "haken": JOY_BUTTON_DPAD_UP, "weltkarte": JOY_BUTTON_DPAD_LEFT,
		"team": JOY_BUTTON_DPAD_RIGHT, "ab_wirbel": JOY_BUTTON_LEFT_SHOULDER, "ab_abprall": JOY_BUTTON_RIGHT_SHOULDER, "ab_sog": JOY_BUTTON_B, "build": JOY_BUTTON_BACK}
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


# ---------------------------------------------------------------- Handy-Version: Joystick + grosse Knoepfe

var mobile := false
var joy_vec := Vector2.ZERO
var joy_idx := -1            # welcher Finger den Joystick haelt (-1 = keiner)
var joy_center := Vector2.ZERO
var joy_pos := Vector2.ZERO
var mob_ui: Control
var mob_ride_btn: Button
const JOY_R := 90.0


func _build_mobile_ui() -> void:
	crosshair.visible = false
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)  # rechts sind die Knoepfe
	toast_box.offset_left = 18
	toast_box.offset_right = 420
	toast_box.offset_top = 285
	toast_box.offset_bottom = 400
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	if compass:
		compass.visible = false
	mob_ui = Control.new()
	mob_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mob_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mob_ui.draw.connect(_draw_joy)
	ui_root.add_child(mob_ui)
	ui_root.move_child(mob_ui, overlay_layer.get_index())  # Fenster liegen ueber den Knoepfen
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	col.offset_left = -190
	col.offset_top = -470
	col.offset_right = -24
	col.offset_bottom = -110
	col.add_theme_constant_override("separation", 12)
	col.alignment = BoxContainer.ALIGNMENT_END
	mob_ui.add_child(col)
	mob_ride_btn = _mob_btn(col, "Reiten", func():
		if local_player:
			local_player.toggle_ride())
	_mob_btn(col, "Tasche", func(): open_overlay("" if overlay_kind == "inventar" else "inventar"))
	_mob_btn(col, "Karte", func(): open_overlay("" if overlay_kind == "weltkarte" else "weltkarte"))
	_mob_btn(col, "Benutzen", func():
		if overlay_kind != "":
			open_overlay("")
		else:
			_interact())
	var jump := _mob_btn(col, "Springen", Callable())
	jump.button_down.connect(func(): Input.action_press("jump"))
	jump.button_up.connect(func(): Input.action_release("jump"))
	var menu := Button.new()
	menu.text = "Menue"
	menu.custom_minimum_size = Vector2(120, 64)
	menu.add_theme_font_size_override("font_size", 24)
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu.offset_left = -150
	menu.offset_top = 46
	menu.offset_right = -24
	menu.offset_bottom = 110
	menu.pressed.connect(func(): open_overlay("" if overlay_kind == "einstellungen" else "einstellungen"))
	mob_ui.add_child(menu)


func _mob_btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(166, 66)
	b.add_theme_font_size_override("font_size", 26)
	b.focus_mode = Control.FOCUS_NONE
	if cb.is_valid():
		b.pressed.connect(cb)
	parent.add_child(b)
	return b


## Linke Bildschirmhaelfte: wo der Daumen hinkommt, entsteht der Joystick.
func _mob_input(e: InputEvent) -> bool:
	if not in_game:
		return false
	var real_touch := OS.has_feature("mobile")
	var idx := -1
	var pos := Vector2.ZERO
	var pressed := false
	if e is InputEventScreenTouch:
		idx = e.index
		pos = e.position
		pressed = e.pressed
	elif e is InputEventScreenDrag:
		if e.index == joy_idx:
			_joy_move(e.position)
			return true
		return false
	elif not real_touch and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		idx = 0
		pos = e.position
		pressed = e.pressed
	elif not real_touch and e is InputEventMouseMotion and joy_idx == 0:
		_joy_move(e.position)
		return true
	else:
		return false
	if not pressed and idx == joy_idx:
		joy_idx = -1
		joy_vec = Vector2.ZERO
		mob_ui.queue_redraw()
		return true
	var vp := get_viewport().get_visible_rect().size
	if pressed and joy_idx < 0 and overlay_kind == "" and pos.x < vp.x * 0.33 and pos.y > vp.y * 0.3:
		joy_idx = idx
		joy_center = pos
		_joy_move(pos)
		return true
	return false


func _joy_move(p: Vector2) -> void:
	var d := (p - joy_center).limit_length(JOY_R)
	joy_pos = joy_center + d
	joy_vec = d / JOY_R
	mob_ui.queue_redraw()


func _draw_joy() -> void:
	if overlay_kind != "":
		return
	var vp := mob_ui.size
	var c := joy_center if joy_idx >= 0 else Vector2(190, vp.y - 190)
	var k := joy_pos if joy_idx >= 0 else c
	mob_ui.draw_circle(c, JOY_R + 14, Color(0.1, 0.07, 0.03, 0.45))
	mob_ui.draw_arc(c, JOY_R + 14, 0, TAU, 48, Color(0.75, 0.55, 0.3, 0.8), 4.0)
	mob_ui.draw_circle(k, 44, Color(1, 0.82, 0.35, 0.85))
	mob_ui.draw_arc(k, 44, 0, TAU, 32, Color(0.35, 0.22, 0.08), 3.0)


func _mob_tick() -> void:
	if mob_ride_btn:
		mob_ride_btn.visible = has_gear("kapi")
	if mob_ui:
		mob_ui.visible = in_game


# ---------------------------------------------------------------- v33 Faellen mit Gefuehl

var drops_quiet := false     # beim Nachladen fuer Neue kein Geklapper
var clack_budget := 0.0
var squirrels: Array = []    # [{node, tree, state, t, y}]
var squirrel_acc := 0.0
const SQUIRREL_MAX := 5


## Adrian: Zeitlupe nur bei richtig grossen Baeumen -> normale Baeume nie, nur Boss- und Mega-Baeume (fell_special)
func is_giant(_idx: int) -> bool:
	return false


## Riesen fallen langsam an (Zeitlupe) und schlagen dann umso haerter auf
func fall_time(idx: int) -> float:
	return 1.7 if is_giant(idx) else 1.0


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
	play_sfx("crit", pos, -2.0, 0.55)
	float_text(pos + Vector3(0, 0.6, 0), "Steckt fest!", Color(1, 0.55, 0.3), 60)
	if local_player:
		local_player.shake(0.12)


func _bird_meshes() -> Array:
	return [glb_mesh("res://models/fuehlen.glb", "Vogel"), glb_mesh("res://models/fuehlen.glb", "Fluegel")]


## 2-4 Voegel flattern aus der Krone davon
func _birds_fly(idx: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var ms := _bird_meshes()
	var top := tree_pos(idx) + Vector3(0, tree_h(idx) + 0.5, 0)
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


## Schritte klingen je nach Boden: Gras, Erde (Camp und Weg) oder Holz (auf Bauteilen)
func footstep(pos: Vector3, speed: float) -> void:
	var kind := "gras"
	var f := _flat(pos)
	if pos.y > 0.25:
		kind = "holz"
	elif LP.auf_strasse(f) or (absf(f.z - CENTER.z) < 2.8 and absf(f.x - CENTER.x) < 82.0):
		kind = "erde"
	play_sfx("step_" + kind, null, -16.0 + minf(speed, 10.0) * 0.4, randf_range(0.85, 1.15))


func _build_sfx_v33(rate: int) -> void:
	sfx["klack"] = _wav(_synth_knock(rate, [520.0, 780.0, 1150.0], 0.22, 0.25), rate)
	sfx["perfekt"] = _wav(_synth_tones(rate, [1046.0, 1568.0], 0.05, 0.25), rate)
	sfx["step_holz"] = _wav(_synth_knock(rate, [140.0, 260.0], 0.12, 0.5), rate)
	sfx["step_gras"] = _wav(_synth_step(rate, 0.11, 0.35, 0.92), rate)
	sfx["step_erde"] = _wav(_synth_step(rate, 0.09, 0.6, 0.6), rate)
	sfx["bell"] = _wav(_synth_bell(rate), rate)
	sfx["schnurr"] = _wav(_synth_purr(rate), rate)


## Holz-Klopfen: ein paar schnell abklingende Resonanzen plus ein kurzer Anschlag
func _synth_knock(rate: int, freqs: Array, len: float, noise: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * len))
	for i in s.size():
		var t := float(i) / rate
		var v := randf_range(-1.0, 1.0) * exp(-t * 90.0) * noise
		for k in freqs.size():
			v += sin(TAU * freqs[k] * t) * exp(-t * (28.0 + 14.0 * k)) * (0.5 / (k + 1))
		s[i] = v * 0.8
	return s


## Schritt: gefiltertes Rauschen (Gras weich, Erde knirschig)
func _synth_step(rate: int, len: float, crunch: float, smooth: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * len))
	var lp := 0.0
	for i in s.size():
		var t := float(i) / rate
		var n := randf_range(-1.0, 1.0)
		if randf() < 0.02 * crunch:
			n *= 4.0  # Kruemel
		lp = lp * smooth + n * (1.0 - smooth)
		s[i] = lp * minf(1.0, t * 300.0) * exp(-t * 30.0) * 1.6
	return s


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
		notify.rpc("Die Basis wächst: %d Bäume rund ums Camp sind weg. Mehr Platz zum Bauen!" % ids.size())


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
	camp_kettle_smoke = _fire_emitter(Color(1, 1, 1, 0.25), 10, 2.2, 0.16, 0.6, 12.0)
	camp_kettle_smoke.position = Vector3(9.9, 0.95, -3.0)
	mill.add_child(camp_kettle_smoke)
	_camp_signs.call_deferred()
	_build_amboss.call_deferred()


func _camp_signs() -> void:  # Update 132: die Namensschilder stehen jetzt an der Straße (schilder.gd), hier bleibt nur der Rauch
	var st: Node3D = station_nodes.get("schmiede")
	if st:  # Rauch aus dem Schornstein
		var smoke := _fire_emitter(Color(0.85, 0.85, 0.85, 0.22), 14, 4.0, 0.45, 0.9, 14.0)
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
	["Lumi", "Hallo du!\nIch flieg jeden Tag über euer Camp. Es wird immer grösser!\n%s Bäume, ich hab mitgezählt. Hau den leuchtenden Ring, dann geht es schneller.\nLumi"],
	["Die Affen", "AN DIE HOLZ-LEUTE.\nWIR HABEN EUCH BEOBACHTET. %s BAEUME?! RESPEKT.\nWIR KLAUEN TROTZDEM WEITER.\nGez. Bruno und die Bande"],
	["Das Sägewerk", "Rechnung Nr. 4711\nGesägte Bäume bisher: %s\nZu zahlen: nichts. Weitermachen.\nMit freundlichen Sägespänen"],
	["Paco", "SQUAAAK! Paco hier.\n%s Bäume! Paco will Kekse.\nPaco hat das Wort KEKS gelernt. KEKS. KEKS.\nPaco"],
	["Oma Holzfäller", "Mein lieber Schatz,\nzieh dich warm an im Dschungel. Und iss genug Melonen!\n%s Bäume sagt man mir. Ich bin so stolz.\nDeine Oma"],
]


func _fill_brief() -> void:
	var day := int(Time.get_unix_time_from_system() / 86400.0)
	var l: Array = LETTERS[day % LETTERS.size()]
	overlay_title.text = "POST VON: " + String(l[0]).to_upper()
	var c := _card(overlay_body)
	var lb := _lbl(c, 21, Color(0.3, 0.18, 0.08))
	lb.text = String(l[1]) % fmt(_team_trees())
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.custom_minimum_size = Vector2(520, 0)
	_lbl(overlay_body, 16, Color(0.85, 0.8, 0.65)).text = "Morgen kommt ein neuer Brief."


# ---- Camp-Katze: schlaeft im Korb, streunt herum, laesst sich streicheln

const CAT_NAMES := ["Mieze", "Kruemel", "Tiger", "Spaene", "Brummi", "Muffin"]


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


## Messingglocke: Grundton + unharmonische Obertoene, lang ausklingend
func _synth_bell(rate: int) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * 2.2))
	var parts := [[523.0, 1.0, 1.6], [1046.0, 0.5, 2.2], [1307.0, 0.35, 3.0], [1650.0, 0.25, 4.0], [2600.0, 0.15, 6.0]]
	for i in s.size():
		var t := float(i) / rate
		var v := 0.0
		for p in parts:
			v += sin(TAU * p[0] * t) * p[1] * exp(-t * p[2])
		s[i] = v * 0.32 * minf(1.0, t * 400.0)
	return s


## Schnurren: tiefes Brummen, 25 mal pro Sekunde an und ab
func _synth_purr(rate: int) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(rate * 1.6))
	var lp := 0.0
	for i in s.size():
		var t := float(i) / rate
		lp = lp * 0.93 + randf_range(-1.0, 1.0) * 0.07
		var am := 0.5 + 0.5 * sin(TAU * 25.0 * t)
		s[i] = (lp * 3.0 + sin(TAU * 50.0 * t) * 0.25) * am * minf(1.0, t * 6.0) * minf(1.0, (1.6 - t) * 3.0) * 0.8
	return s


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
	return DORF[mini(dorf_lvl(), DORF.size() - 1)].price * geld_s()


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
	return (1.0 + 0.05 * (hw_lvl(hw) - 1)) * (0.5 + 0.5 * float(hw.get("mood", 100.0)) / 100.0) * float(tr.get(str(hw.get("tr", "")), 1.0)) * (1.0 + 0.05 * mini(5, tal("helfer")))


## Was macht der Helfer? "pause" (am Feuer), ein Beruf (Sitz an einem Arbeitsort), "faeller" (Posten im Wald) oder "" (noch keine Arbeit)
func hw_job(hw: Dictionary) -> String:
	if str(hw.get("task", "")) == "pause":
		return "pause"
	var b: String = berufe.beruf(hw) if berufe else ""
	if b != "" and b != "faeller":
		return b
	return "faeller" if _hw_post(hw) != Vector3.INF else ""


func _hw_wants_rest(hw: Dictionary) -> bool:
	if str(hw.task) == "pause" or is_night():  # Helfer-Plan: nachts schlafen alle am Feuer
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
	return "%s\nLevel %d · %s\n%s" % [hw[i].n, hw_lvl(hw[i]), HW_TRAITS.get(str(hw[i].get("tr", "")), {"name": "?"}).name, hw_job_text(hw[i])]  # Laune steht im Gesicht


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
		if is_night() and not workers.is_empty():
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
		_shop_row("Helfer-Dorf: %s" % d.name, "%s. Gute Laune = schnellere Helfer." % d.desc, dorf_price(), "dorf")
	else:
		_lbl(overlay_body, 17).text = "Das Helfer-Dorf ist fertig. Alle wohnen in Häuschen!"
	var hw: Array = prog.get("hw", [])
	if hw.is_empty():
		_lbl(overlay_body, 17).text = "Noch keine Helfer. Am Lagerfeuer sitzen Bewerber auf der Bank: hingehen und [E] drücken."
		return
	_lbl(overlay_body, 15, Color(0.8, 0.85, 0.75)).text = "So gibst du Arbeit: [E] am Helfer nimmt ihn auf die Schulter. Setz ihn an einem Arbeitsort ab (Sägebock, Baumschule, Meiler, Ausguck, Regal) oder im Wald. Nachts schlafen alle am Feuer. Entlassen: zur Bank am Feuer tragen und [E]."
	for k in mini(hw.size(), WORKER_MAX):
		var h: Dictionary = hw[k]
		var card := _card(overlay_body)
		card.custom_minimum_size = Vector2(620, 0)
		var r := _row(card)
		var ic := TextureRect.new()
		ic.texture = icon_tex("helfer%d" % clampi(int(h.get("k", 0)), 0, HELPERS.size() - 1))
		ic.custom_minimum_size = Vector2(52, 52)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.add_child(ic)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(info)
		_lbl(info, 19, INK).text = "%s  ·  Level %d / %d" % [h.n, hw_lvl(h), HW_LVL_MAX]
		var trd: Dictionary = HW_TRAITS.get(str(h.get("tr", "")), {"name": "?", "desc": ""})
		_lbl(info, 15, INK).text = "%s: %s" % [trd.name, trd.desc]
		var job := hw_job_text(h)
		_lbl(info, 15, Color(0.55, 0.3, 0.1) if job == "Noch keine Arbeit" else INK).text = "Arbeit: " + job
		var bar := ProgressBar.new()
		bar.max_value = 100.0
		bar.value = float(h.mood)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		_bar_fill(bar, "fill_green" if float(h.mood) >= 40.0 else "fill_gold")
		info.add_child(bar)


## Werte-Tab: Rollen-Karten (leveln von selbst)
func _fill_rollen() -> void:
	var me := _my_id()
	var head := _lbl(overlay_body, 19, Color(1, 0.85, 0.3))
	head.text = "Deine Rollen leveln von selbst, wenn du das tust:" + ("   Titel: %s" % main_role(me) if main_role(me) != "" else "")
	for d in ROLES:
		var lv := role_lvl(me, d[0])
		var nx := role_next(me, d[0])
		var card := _card(overlay_body, "card_max" if lv >= ROLE_MAX else "card")
		card.custom_minimum_size = Vector2(620, 0)
		var r := _row(card)
		var ic := TextureRect.new()
		ic.texture = icon_tex(d[4])
		ic.custom_minimum_size = Vector2(52, 52)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.add_child(ic)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(info)
		_lbl(info, 20, INK).text = "%s  Stufe %d / %d" % [d[1], lv, ROLE_MAX] + ("   %s" % zunft.stufe_name(lv) if zunft and lv > 0 else "")  # Update 113
		_lbl(info, 15, INK).text = "XP %s.  Jetzt: %s" % [d[2], str(d[3]).replace("+1 %", "+%d %%" % lv).replace("+3 %", "+%d %%" % (3 * lv))]
		var bar := ProgressBar.new()
		bar.max_value = maxf(1.0, float(nx[1]))
		bar.value = float(nx[0]) if lv < ROLE_MAX else bar.max_value
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		_bar_fill(bar, "fill_green")
		info.add_child(bar)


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
func rune_reihe() -> Array:
	var r: Array = cfg.get("rune_ord", [])
	var keys := RUNES.keys()
	if r.size() != keys.size():
		return keys
	for k in keys:
		if not r.has(k):
			return keys
	return r.duplicate()


## Steine an ein Werkzeug setzen. mats: Material-Ablage des Besitzers (damit seine Steine beim Hacken allein aufleuchten).
func rune_sockel(t: MeshInstance3D, ks: String, mats: Dictionary) -> void:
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
	var keys := rune_reihe()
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


## Update 91: eingravierte Runen-Zeichen wie bei der God-of-War-Axt (shaders/runen.gdshader), je Rune ihre Farbe.
## Jeder Spieler bekommt eine eigene Kopie, damit seine Runen beim Hacken allein aufleuchten.
func rune_overlay(k: String) -> Material:
	if k == "":
		return null
	if not rune_mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/runen.gdshader")
		var cols: Array[Vector4] = []
		for r in k.split(","):
			var c: Color = RUNES[r].color
			cols.append(Vector4(c.r, c.g, c.b, 1.0))
		var n := cols.size()
		while cols.size() < 4:
			cols.append(cols[0])
		m.set_shader_parameter("farben", cols)
		m.set_shader_parameter("anzahl", n)
		rune_mats[k] = m
	return rune_mats[k]


@rpc("any_peer", "call_local", "reliable")
func req_rune(k: String) -> void:
	if not multiplayer.is_server() or not RUNES.has(k) or unlocked_zone < RUNE_ZONE or rune_lvl(k) >= RUNE_MAX:
		return
	var sender := _sender()
	var l := rune_lvl(k)
	var price := rune_price(k)
	if money < price:
		_tell(sender, "Nicht genug Geld! Ihr braucht %s." % fmt(price))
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
	play_sfx("crit", p, 0.0, 0.6)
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
	play_sfx("crit", b, -2.0, 1.6)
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
	var head := _lbl(overlay_body, 20, Color(1, 0.85, 0.3))
	if unlocked_zone < RUNE_ZONE:
		head.text = "RUNEN-AMBOSS: Verzauberungen fürs Werkzeug ab Zone %d" % RUNE_ZONE
		return
	head.text = "RUNEN-AMBOSS (fürs ganze Team, braucht Harz und Juwelen)"
	var my: Dictionary = my_inv
	for k in RUNES:
		var r: Dictionary = RUNES[k]
		var l := rune_lvl(k)
		var card := _card(overlay_body, "card_max" if l >= RUNE_MAX else ("card" if money >= rune_price(k) else "card_off"))
		card.custom_minimum_size = Vector2(620, 0)
		var row := _row(card)
		var ic := TextureRect.new()
		ic.texture = icon_tex("rune_" + k)
		ic.custom_minimum_size = Vector2(52, 52)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		_lbl(info, 20, INK).text = "%s  Stufe %d / %d" % [r.name, l, RUNE_MAX]
		var d := _lbl(info, 15, INK)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if l >= RUNE_MAX:
			d.text = rune_text(k, l) + ".  Voll geschmiedet!"
			continue
		d.text = "Jetzt: %s\nNächste Stufe: %s\nKostet %s + %d Harz%s  (du hast %d Harz, %d Juwelen)" % [rune_text(k, l) if l > 0 else "nichts", rune_text(k, l + 1), fmt(rune_price(k)), RUNE_HARZ[l], (" + %d Juwelen" % RUNE_JUWEL[l]) if RUNE_JUWEL[l] > 0 else "", int(my.get("harz", 0)), int(my.get("juwel", 0))]
		var ok: bool = money >= rune_price(k) and int(my.get("harz", 0)) >= RUNE_HARZ[l] and int(my.get("juwel", 0)) >= RUNE_JUWEL[l]
		var kk: String = k
		var b := _btn(row, "Schmieden", ok, func(): req_rune.rpc_id(1, kk))
		b.custom_minimum_size = Vector2(120, 50)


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
	var dmg: float = tool_dmg_fuer(sender) * THROW_MULT * hard_mult(tree_zone(idx)) * beute.schlag_mult(sender, t_size[idx] == 2) * (2.0 if _srv_buff(sender, "power") else 1.0)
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
	vulkan.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mi.mesh.create_trimesh_shape() if mi.mesh else null
	body.add_child(cs)
	vulkan.add_child(body)
	if DisplayServer.get_name() == "headless":
		return
	vulkan_smoke = _fire_emitter(Color(0.35, 0.33, 0.32, 0.5), 40, 9.0, 4.5, 3.5, 16.0)
	vulkan_smoke.position = Vector3(0, 39.0, 0)
	vulkan_smoke.emission_sphere_radius = 4.0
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
	play_sfx("fall", local_player.global_position + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)), -6.0, 0.35)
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
	var trail := _fire_emitter(Color(0.3, 0.28, 0.27, 0.6), 24, 1.6, 0.9, 0.4, 10.0)
	b.add_child(trail)
	var peak := 25.0 + randf() * 20.0
	var tw := b.create_tween()
	tw.tween_method(func(v: float):
		b.global_position = start.lerp(target, v) + Vector3(0, sin(v * PI) * peak - v * 0.0, 0)
		b.rotation = Vector3(v * 9.0, v * 5.0, 0), 0.0, 1.0, BOMB_FLIGHT)
	tw.tween_callback(func():
		chips(target + Vector3(0, 0.4, 0), Color(1.0, 0.5, 0.15), 26)
		chips(target + Vector3(0, 0.4, 0), Color(0.3, 0.28, 0.28), 18)
		play_sfx("fall", target, 2.0, 0.6)
		_shake_near(target, 0.6, 40.0)
		b.queue_free())


# ---------------------------------------------------------------- Update 38: Upgrades mit Deckel
## Karte "voll fuer diese Zone". Gibt true zurueck, wenn die Stufe am Deckel ist.
func _cap_note(what: String, lvl: int) -> bool:
	if lvl < up_cap():
		return false
	var card := _card(overlay_body, "card_max")
	card.custom_minimum_size = Vector2(620, 0)
	var l := _lbl(card, 18, INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = "%s: alle %d Stufen dieser Zone geschafft!\nIn der nächsten Zone gibt es 5 neue Stufen." % [what, up_cap()] if unlocked_zone < MAX_ZONE else "%s ist voll ausgebaut!" % what
	return true


## Host: alte Spielstaende mit zu hohen Stufen kuerzen. Teilweise Erstattung, aber nie mehr als die halbe naechste Zone.
## Update 115: alte Spielstände umrechnen. Das Level kommt auf die neue Kurve, passend zur schon offenen Zone
## (sie bleibt offen). Wer mehr Werte-Punkte verteilt hat, als das neue Level erlaubt, bekommt sie zurück zum Neu-Verteilen.
## Start-Äxte für alle verteilt beute.gd von selbst.
func _migrate_115() -> void:
	if not multiplayer.is_server() or bool(prog.get("v115", false)):
		return
	prog["v115"] = true
	# Trampelpfade lagen bis 114 im selben Eintrag wie der Jahreszeiten-Pfad und haben ihn kaputt gemacht
	var pf: Dictionary = prog.get("pfad", {})
	var tr := {}
	for k in pf.keys():
		if str(k).contains(","):
			tr[k] = pf[k]
	if not tr.is_empty():
		prog["trampel"] = tr
	if not pf.has("got") or not pf.has("jid"):
		prog["pfad"] = {"jid": int(Time.get_unix_time_from_system() / JZ_SECS), "p": float(pf.get("p", 0.0)), "got": 0}
	else:
		for k in tr:
			pf.erase(k)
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
		cut.append("Werkzeug %d -> %d" % [tool_level + 1, cap + 1])
		tool_level = cap
	if bag_level > cap:
		for l in range(cap, bag_level):
			refund += 70.0 * pow(1.55, l)
		cut.append("Rucksack %d -> %d" % [bag_level, cap])
		bag_level = cap
	if mill_level > cap:
		for l in range(cap, mill_level):
			refund += 140.0 * pow(1.6, l)
		cut.append("Mühle %d -> %d" % [mill_level, cap])
		mill_level = cap
	if magnet_level > mini(10, cap):
		cut.append("Magnet %d -> %d" % [magnet_level, mini(10, cap)])
		magnet_level = mini(10, cap)
	for i in HELPERS.size():  # Update 39: begrenzte Begleiter
		if int(helpers[i]) > HELPER_MAX:
			for k in range(HELPER_MAX, int(helpers[i])):
				refund += HELPERS[i].price * pow(1.22, k)
			cut.append("%s %d -> %d" % [HELPERS[i].name, int(helpers[i]), HELPER_MAX])
			helpers[i] = HELPER_MAX
	var wl := 0  # Update 39: Waffen erst spaeter
	while wl < WEAPONS.size() and int(WEAPONS[wl].zone) <= unlocked_zone:
		wl += 1
	if weapon_level > wl:
		for k in range(wl, weapon_level):
			refund += float(WEAPONS[k].price)
		cut.append("Waffen %d -> %d" % [weapon_level, wl])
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
	{"give": "banane", "n": 4, "get": "harz", "m": 1, "gunst": 1},
	{"give": "harz", "n": 3, "get": "obsidian", "m": 1, "gunst": 2},
	{"give": "kokos", "n": 5, "get": "juwel", "m": 1, "gunst": 3},
	{"give": "fisch", "n": 3, "get": "gold", "m": 1, "gunst": 4},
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
		_tell(sender, "Dafür brauchst du %d x %s." % [tr.n, ITEMS[tr.give].name])
		return
	_give(sender, tr.give, -int(tr.n))
	_give(sender, tr.get, int(tr.m))
	_tell(sender, "Getauscht! +%d %s" % [tr.m, ITEMS[tr.get].name])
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
	var top := _card(overlay_body)
	var tr := _row(top)
	var ic := TextureRect.new()
	ic.texture = icon_tex("affenkoenig")
	ic.custom_minimum_size = Vector2(96, 96)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.add_child(ic)
	var tx := RichTextLabel.new()
	tx.bbcode_enabled = true
	tx.fit_content = true
	tx.scroll_active = false
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tx.custom_minimum_size = Vector2(560, 0)
	tx.add_theme_color_override("default_color", INK)
	tx.add_theme_font_size_override("normal_font_size", 16)
	tx.add_theme_font_size_override("bold_font_size", 24)
	var mood: String = ["Er ist beleidigt. Seine Affen klauen öfter!", "Er brummt.", "Er nickt.", "Er lächelt.", "Er lacht laut.", "Er liebt euch! Affen bringen Geschenke."][g]
	tx.text = "[b]Gunst  [color=#c98a00]%s[/color][color=#9a8a70]%s[/color][/b]\n%s\nAffen lassen euch zu %d %% in Ruhe.%s" % ["★".repeat(g), "☆".repeat(KG_MAX - g), mood, g * 15, "\nOhne Tribut sinkt die Gunst alle 30 Minuten um 1." if g > 0 else ""]
	tr.add_child(tx)
	_lbl(overlay_body, 20, Color(1, 0.85, 0.4)).text = "TRIBUT  (Gunst +1)"
	var tb := _card(overlay_body, "card" if g < KG_MAX else "card_off")
	var r := _row(tb)
	var nb := int(my_inv.get("banane", 0))
	_btn(r, "%d Bananen geben\n(du hast %d)" % [KG_BANANEN, nb], g < KG_MAX and nb >= KG_BANANEN, func(): req_tribut.rpc_id(1, "banane")).custom_minimum_size = Vector2(250, 64)
	_btn(r, "Gold-Tribut\n%s" % fmt(kg_gold_price()), g < KG_MAX and money >= kg_gold_price(), func(): req_tribut.rpc_id(1, "geld")).custom_minimum_size = Vector2(250, 64)
	_lbl(overlay_body, 20, Color(1, 0.85, 0.4)).text = "HANDEL"
	for i in KG_TRADES.size():
		var t: Dictionary = KG_TRADES[i]
		var have := int(my_inv.get(t.give, 0))
		var open := g >= int(t.gunst)
		var card := _card(overlay_body, "card" if open and have >= int(t.n) else "card_off")
		var row := _row(card)
		for k in [t.give, t.get]:
			var ti := TextureRect.new()
			ti.texture = icon_tex("item_" + k)
			ti.custom_minimum_size = Vector2(56, 56)
			ti.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ti.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ti)
			if k == t.give:
				_lbl(row, 26, INK).text = "→"
		var l := _lbl(row, 17, INK)
		l.text = "%d %s  gegen  %d %s\n%s" % [t.n, ITEMS[t.give].name, t.m, ITEMS[t.get].name, ("du hast %d" % have) if open else ("ab Gunst %d" % int(t.gunst))]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size = Vector2(330, 0)
		var b := _btn(row, "Tauschen", open and have >= int(t.n), func(): req_trade.rpc_id(1, i))
		b.custom_minimum_size = Vector2(150, 56)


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
		play_sfx("fall", s.pos, 4.0, 0.5)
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
	hat.position = Vector3(0, 0.44, 0.02)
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
var drum_last := 0
var drum_hand := 0
var drum_hit := [0.0, 0.0]


func _build_band() -> void:
	var r := Node3D.new()
	r.position = RADIO_POS
	r.basis = Basis.looking_at(FIRE_POS - RADIO_POS, Vector3.UP)
	add_child(r)
	for pn in ["Stumpf", "Radio", "RadioBoxL", "RadioBoxR"]:  # art/band.py
		var mi := MeshInstance3D.new()
		mi.mesh = glb_mesh("res://models/band.glb", pn)
		mi.position = glb_pos("res://models/band.glb", pn)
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
	ape.position = Vector3(0, 0.42, 0.2)  # sitzt auf dem Hocker
	d.add_child(ape)
	for pn in ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:
		var mm := MeshInstance3D.new()
		mm.mesh = glb_mesh("res://models/affe.glb", pn)
		mm.position = glb_pos("res://models/affe.glb", pn)
		ape.add_child(mm)
		band[pn] = mm
	band.AffeBeinL.rotation.x = -1.3
	band.AffeBeinR.rotation.x = -1.3
	_label("Bongo", Vector3(0, 2.2, 0), d, 30).visibility_range_end = 25.0
	if juke:
		juke.note_on.connect(_on_juke_note)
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


## Update 45: Bongo spielt jetzt im Takt (_band_groove), hier spielen Floete und Gesang die Melodie mit
## Der Akkord-Grundton kommt jetzt aus juke.chord_at (gemeinsame Uhr in _band_step), nicht mehr von hier
func _on_juke_note(n: int) -> void:
	if n >= juke.ACC or not _band_near() or band_pause():
		return
	var now := Time.get_ticks_msec()
	if now - int(band_t.mel) < 90:
		return  # mehrstimmige Lieder: nur eine Stimme mitspielen
	band_t.mel = now
	# abwechselnd je 2 Takte Floete oder Gesang, nie beide zugleich (zwei Klangfarben auf demselben Ton klangen schief)
	var phrase: int = int((now - juke.start_ms) / maxi(1, juke.bar_ms * 2)) % 2
	if phrase == 0 or not dorf or not dorf.spielt("rosi"):
		if _band_play("tukan", "floete", pow(2.0, (n - 60) / 12.0), -15.0):
			band_t.flute = 0.3
			return
	if _band_play("rosi", "gesang", pow(2.0, (n - 67) / 12.0), -14.0):
		band_t.sing = 0.3


func _bongo(hand: int, vol: float) -> void:
	if dorf and not dorf.spielt("bongo"):
		return
	drum_hand = hand
	drum_hit[hand] = 0.14
	play_sfx("bongo", drum_p + Vector3(0, 0.8, 0), vol - 4.0, 1.0 if hand == 0 else 1.5, true)  # tief und eine Quinte hoeher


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
	for k in 2:
		drum_hit[k] = maxf(0.0, drum_hit[k] - delta)
	var playing: bool = juke != null and juke.playing
	band.AffeArmL.rotation = Vector3(-1.0 - (0.0 if drum_hit[0] > 0.0 else 0.5), 0, -0.2)  # Hand hoch, dann auf das Fell
	band.AffeArmR.rotation = Vector3(-1.0 - (0.0 if drum_hit[1] > 0.0 else 0.5), 0, 0.2)
	band.AffeKopf.rotation = Vector3(sin(t * 6.0) * 0.12 if playing and (dorf == null or dorf.spielt("bongo")) else 0.0, sin(t * 0.5) * 0.3, 0)
	band.AffeSchwanz.rotation.y = sin(t * 3.0) * 0.5
	_band_groove()
	_band2_anim(delta, t, playing or on)


# ---------------------------------------------------------------- Update 45: Fritz' Band
# Bongo trommelt im Takt zu jedem Lied (Fritz, Wunschlieder, Radio), dazu Tukan Tiki (Floete),
# Frosch Quaki (Rasseln) und Papageien-Dame Rosi (Gesang mit Kokos-Mikro). Alles nur lokal, kein Netz.

const BAND2 := {"tukan": Vector3(5.6, 0, 2.4), "frosch": Vector3(7.6, 0, 0.9), "rosi": Vector3(4.2, 0, 4.4)}  # zum Lagerfeuer
const BAND_HEAR := 60.0
var band_t := {"step": -1, "mel": 0, "flute": 0.0, "sing": 0.0, "shake": 0.0, "beat_last": 0, "avg": 0.0, "hand": 0, "heard": 0.0, "tip": false, "root": 0, "chord_ms": 0}
var band_pl := {}  # Mitglied -> [AudioStreamPlayer3D, ...]


func _build_sfx_band(rate: int) -> void:
	var fl := PackedFloat32Array()  # Bambusfloete, C5, mit Hauch und Vibrato
	fl.resize(int(rate * 0.5))
	var ph := 0.0
	for i in fl.size():
		var t := float(i) / rate
		var env := minf(1.0, t / 0.04) * (1.0 if t < 0.32 else maxf(0.0, 1.0 - (t - 0.32) / 0.18))
		ph += TAU * 523.25 * (1.0 + sin(TAU * 5.5 * t) * 0.006 * minf(1.0, t / 0.2)) / rate
		fl[i] = (sin(ph) + 0.25 * sin(2.0 * ph) + 0.08 * sin(3.0 * ph) + randf_range(-0.08, 0.08)) * env * 0.32
	sfx["floete"] = _wav(fl, rate)
	var ge := PackedFloat32Array()  # Gesang "la", G4: Obertoene um die Formanten von "a"
	ge.resize(int(rate * 0.42))
	ph = 0.0
	for i in ge.size():
		var t := float(i) / rate
		var env := (0.35 + 0.65 * minf(1.0, t / 0.06)) * minf(1.0, t / 0.01) * (1.0 if t < 0.3 else maxf(0.0, 1.0 - (t - 0.3) / 0.12))
		var f0 := 392.0 * (1.0 + sin(TAU * 6.0 * t) * 0.012 * minf(1.0, t / 0.15))
		ph += TAU * f0 / rate
		var s := 0.0
		for k in range(1, 11):
			var fk := 392.0 * k
			s += (exp(-pow((fk - 800.0) / 300.0, 2.0)) + 0.6 * exp(-pow((fk - 1150.0) / 350.0, 2.0)) + 0.3 / k) * sin(ph * k)
		ge[i] = s * env * 0.22
	sfx["gesang"] = _wav(ge, rate)
	var ra := PackedFloat32Array()  # Rassel: zwei kurze, helle Rausch-Koerner
	ra.resize(int(rate * 0.12))
	var prev := 0.0
	for i in ra.size():
		var t := float(i) / rate
		var nz := randf_range(-1.0, 1.0)
		var hp := nz - prev
		prev = nz
		ra[i] = hp * (exp(-t * 45.0) + 0.5 * exp(-maxf(0.0, t - 0.035) * 60.0) * (1.0 if t > 0.035 else 0.0)) * 0.3
	sfx["rassel"] = _wav(ra, rate)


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
	band.Floete = _band_part(tk, g, "Floete", Vector3(0.18, 0.74, -0.32))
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
	for pn in ["Papagei", "PWingL", "PWingR"]:
		band["R" + pn] = _band_part(ro, pg, pn, glb_pos(pg, pn))
	_label("Rosi", Vector3(0, 2.7, 0), band.rosi, 30).visibility_range_end = 25.0


func _band_part(parent: Node3D, g: String, pn: String, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh(g, pn)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _band_near() -> bool:
	return local_player != null and is_instance_valid(local_player) and local_player.global_position.distance_to(drum_p) < BAND_HEAR


## true, wenn der Ton gespielt wurde (Musiker spielt und Klang an)
func _band_play(k: String, snd: String, pitch: float, vol: float) -> bool:
	if dorf and not dorf.spielt({"tukan": "tiki", "frosch": "quaki"}.get(k, k)):
		return false
	if not band_pl.has(k) or not sfx.has(snd) or float(cfg.sfx) <= 0.0:
		return false
	var pls: Array = band_pl[k]
	var p: AudioStreamPlayer3D = pls[0]
	for q in pls:
		if not q.playing:
			p = q
			break
	p.stream = sfx[snd]
	while pitch > 4.0:  # ausserhalb des Bereichs: Oktave verschieben statt klemmen (Klemmen = falscher Ton)
		pitch *= 0.5
	while pitch < 0.25:
		pitch *= 2.0
	p.pitch_scale = pitch
	p.volume_db = vol + linear_to_db(float(cfg.sfx) / 100.0)
	p.play()
	return true


## Schlagzeug im Takt: bei Fritz' Liedern aus der Schlaglaenge, beim Radio aus den Bass-Schlaegen
func _band_groove() -> void:
	if juke == null or not _band_near() or band_pause():
		band_t.step = -1
		return
	if juke.playing:
		_band_listen()  # die Schlaege selbst kommen aus juke.step (_band_step)
	elif juke.radio_file != "":
		var e: float = juke.radio_bass()
		band_t.avg = lerpf(float(band_t.avg), e, 0.05)
		var nowm := Time.get_ticks_msec()
		if e > float(band_t.avg) * 1.35 and e > 0.001 and nowm - int(band_t.beat_last) > 230:
			band_t.beat_last = nowm
			band_t.hand = 1 - int(band_t.hand)
			# Tonart des Radios ist unbekannt: nur feste Trommeln, keine geratenen Tonhoehen
			_bongo(int(band_t.hand), -8.0)
			if randf() < 0.25:
				_perc("slap", 0, -15.0)
			_band_play("frosch", "rassel", 1.1, -14.0)
			band_t.shake = 0.12
		_band_listen()


## Gemeinsame Uhr (juke.step, jedes Achtel): Akkord fuer dieses Achtel aus der Zeitleiste, dann Trommeln, Bass, Rassel
func _band_step(step: int) -> void:
	if not juke.playing or not _band_near() or band_pause():
		band_t.step = -1
		return
	band_t.step = step
	band_t.root = juke.chord_at(juke.step_ms(step))
	_bongo_step(step)
	var s := step % 8
	if _band_play("frosch", "rassel", 1.0 if s % 2 == 0 else 1.2, -19.0 if s % 2 == 0 else -15.0):
		band_t.shake = 0.12


## Erstes Mal bei der Band: kurzer Hinweis, nach 20 s Zuhoeren ein Sammelbuch-Eintrag (der Host traegt ein)
func _band_listen() -> void:
	if not bool(band_t.tip):
		band_t.tip = true
		notify_local("Fritz' Band spielt!  Bongo trommelt, Tiki flötet, Quaki rasselt und Rosi singt.  Auch zum Radio.")
	band_t.heard = float(band_t.heard) + get_process_delta_time()
	if float(band_t.heard) > 20.0 and multiplayer.is_server():
		book_add("band")


func _band2_anim(delta: float, t: float, music: bool) -> void:
	if not band.has("tk"):
		return
	for k in ["flute", "sing", "shake"]:
		band_t[k] = maxf(0.0, float(band_t[k]) - delta)
	var sway := sin(t * TAU * 1000.0 / float(juke.beat_ms if juke and juke.playing else 520) * 0.5) if music else 0.0
	var an := func(k: String) -> bool: return music and (dorf == null or dorf.spielt(k))  # Pause: kein Wippen
	band.tk.rotation.z = sway * 0.08 if an.call("tiki") else 0.0
	band.tk.position.y = 0.5 + (0.03 if float(band_t.flute) > 0.0 else 0.0)
	band.BTukanFluegelL.rotation.x = -0.9 + (0.1 if float(band_t.flute) > 0.0 else 0.0)
	band.BTukanFluegelR.rotation.x = -0.9 - (0.1 if float(band_t.flute) > 0.0 else 0.0)
	band.Floete.visible = true
	band.fr.rotation.y = sway * 0.12 if an.call("quaki") else 0.0
	var sh := 0.35 if float(band_t.shake) > 0.06 else 0.0
	band.FroschArmL.rotation.x = -0.2 - sh
	band.FroschArmR.rotation.x = -0.2 - (0.35 - sh if an.call("quaki") else 0.0)
	band.ro.rotation.z = sway * 0.1 if an.call("rosi") else 0.0
	var sing := float(band_t.sing) > 0.0
	band.RPWingL.rotation.z = (0.5 + sin(t * 18.0) * 0.2) if sing else 0.0
	band.RPWingR.rotation.z = -((0.5 + sin(t * 18.0) * 0.2) if sing else 0.0)
	band.RPapagei.rotation.x = -0.15 if sing else 0.0


func _fill_wappen() -> void:
	overlay_title.text = "TEAM-WAPPEN"
	var w: Array = prog.get("wappen", [0, 0])
	_lbl(overlay_body, 18).text = "Sucht euch Farbe und Zeichen aus. Die Fahne im Camp zeigt es allen."
	_lbl(overlay_body, 20, Color(1, 0.85, 0.4)).text = "FARBE"
	var cr := _row(overlay_body)
	for i in WAPPEN_FARBEN.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(64, 64)
		var sb := StyleBoxFlat.new()
		sb.bg_color = WAPPEN_FARBEN[i]
		sb.set_corner_radius_all(8)
		sb.set_border_width_all(5 if int(w[0]) == i else 2)
		sb.border_color = Color(1, 0.9, 0.4) if int(w[0]) == i else Color(0.2, 0.12, 0.05)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func(): req_wappen.rpc_id(1, i, int(w[1])))
		cr.add_child(b)
	_lbl(overlay_body, 20, Color(1, 0.85, 0.4)).text = "ZEICHEN"
	var zr := _row(overlay_body)
	for i in WAPPEN_ZEICHEN.size():
		var c := _card(zr, "card" if int(w[1]) == i else "card_off")
		var tb := TextureButton.new()
		tb.texture_normal = icon_tex(WAPPEN_ZEICHEN[i])
		tb.ignore_texture_size = true
		tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		tb.custom_minimum_size = Vector2(64, 64)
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
const PFAD_STEP := 20.0
const PFAD := [["kokos", 2], ["harz", 3], ["geld", 20], ["melone", 2], ["kiste", 1], ["juwel", 1], ["geld", 60], ["obsidian", 1], ["gold", 1], ["kiste", 3]]
var jz_shown := -1
var star_acc := 20.0
var rainbow: Node3D
var rainbow_t := 0.0
var last_event_seen := ""
var auf_board: Node3D


var jz_force := -1  # nur Screenshots


func jahreszeit() -> int:
	return jz_force if jz_force >= 0 else int(Time.get_unix_time_from_system() / JZ_SECS) % 4


func jz_sell() -> float:
	return 1.1 if jahreszeit() == 2 else 1.0


func _build_auftraege() -> void:
	auf_board = Node3D.new()
	auf_board.position = AUF_POS
	auf_board.basis = Basis.looking_at(FIRE_POS - AUF_POS, Vector3.UP)
	add_child(auf_board)
	var mi := MeshInstance3D.new()
	mi.mesh = glb_mesh("res://models/auftraege.glb", "Brett")  # art/auftraege.py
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


## Host: immer 3 offene Auftraege, Grossauftrag pro Tag, Pfad pro Jahreszeit
func _ensure_auftraege() -> void:
	if not multiplayer.is_server() or prog.is_empty():
		return
	var auf: Array = prog.get("auf", [])
	while auf.size() < 3:
		auf.append(_new_auftrag())
	prog.auf = auf
	var today := _today()
	if str(prog.get("gross", {}).get("day", "")) != today:
		prog.gross = {"day": today, "n": 40 + 10 * mini(unlocked_zone, 8), "have": 0, "done": false}
	var jid := int(Time.get_unix_time_from_system() / JZ_SECS)
	if int(prog.get("pfad", {}).get("jid", -1)) != jid or not prog.pfad.has("got"):
		prog.pfad = {"jid": jid, "p": 0.0, "got": 0}
	sync_prog.rpc(prog)


func _new_auftrag() -> Dictionary:
	if randf() < 0.6:
		var z := randi_range(maxi(1, unlocked_zone - 2), unlocked_zone)
		return {"k": "holz", "z": z, "n": randi_range(4, 9), "have": 0}
	return {"k": "item", "i": AUF_ITEMS[randi() % AUF_ITEMS.size()], "n": randi_range(2, 5), "have": 0}


func auftrag_text(a: Dictionary) -> String:
	if a.k == "holz":
		return "%d Stämme aus Zone %d (%s)" % [a.n, a.z, ZONES[int(a.z)].wood]
	return "%d x %s" % [a.n, ITEMS[a.i].name]


func auftrag_lohn(a: Dictionary) -> float:
	if a.k == "holz":
		return zone_value(int(a.z)) * int(a.n) * 3.0 * mill_mult()
	return zone_value(unlocked_zone) * int(a.n) * 6.0 * mill_mult()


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
		var karte := zone_value(unlocked_zone) * 120.0 * mill_mult()
		money += karte
		_give(sender, "kiste", 1)
		_give(sender, "juwel", 1)
		msg = "STEMPELKARTE VOLL! +%s Geld, eine Holzkiste und ein Juwel!" % fmt(karte)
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
			var b := zone_value(unlocked_zone) * 250.0 * mill_mult()
			money += b
			for pl in players_node.get_children():
				_give(pl.peer_id, "kiste", 1)
			_send_team(0, "GROSSAUFTRAG GESCHAFFT! %d Stämme verkauft. +%s Geld und eine Holzkiste für jeden!" % [int(prog.gross.n), fmt(b)])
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
	while int(pf.got) < PFAD.size() and float(pf.p) >= PFAD_STEP * (int(pf.got) + 1):
		var r: Array = PFAD[int(pf.got)]
		pf.got = int(pf.got) + 1
		changed = true
		var what := ""
		if r[0] == "geld":
			var g := zone_value(unlocked_zone) * float(r[1]) * mill_mult()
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
	overlay_title.text = "AUFTRAGSBRETT"
	var head := _card(overlay_body)
	var hl := _lbl(head, 17, INK)
	var left := JZ_SECS - int(Time.get_unix_time_from_system()) % JZ_SECS
	hl.text = "Jetzt ist %s  (noch %d h %02d min)\nBonus: %s" % [JZ_NAMES[jz], left / 3600, (left % 3600) / 60, JZ_BONUS[jz]]
	# Jahreszeiten-Pfad
	var pf: Dictionary = prog.get("pfad", {"p": 0.0, "got": 0})
	_lbl(overlay_body, 20, Color(1, 0.85, 0.4)).text = "%s-PFAD  (%d Punkte)" % [JZ_NAMES[jz].to_upper(), int(pf.p)]
	var pr := _row(overlay_body)
	for k in PFAD.size():
		var c := _card(pr, "card" if k < int(pf.got) else "card_off")
		var tr := TextureRect.new()
		tr.texture = icon_tex("item_" + PFAD[k][0]) if PFAD[k][0] != "geld" else icon_tex("st_truhe")
		tr.custom_minimum_size = Vector2(40, 40)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.modulate = Color.WHITE if k < int(pf.got) else Color(0.6, 0.6, 0.6, 0.8)
		c.add_child(tr)
	_lbl(overlay_body, 14, Color(0.85, 0.82, 0.7)).text = "Punkte: Baum 1, Auftrag 10, Fisch 2, Affe 3, Spezialbaum 15. Alle %d Punkte eine Belohnung." % int(PFAD_STEP)
	# Stempelkarte + Grossauftrag
	var sr := _row(overlay_body)
	var sc := _card(sr)
	var st := int(prog.get("stempel", 0))
	_lbl(sc, 17, INK).text = "Stempelkarte  " + "●".repeat(st) + "○".repeat(STEMPEL_MAX - st) + "\nVoll = Geld, Kiste und Juwel"
	var gc := _card(sr)
	var g: Dictionary = prog.get("gross", {"n": 1, "have": 0, "done": false})
	_lbl(gc, 17, INK).text = ("Grossauftrag: geschafft! Morgen kommt ein neuer." if bool(g.done) else "Grossauftrag (ganzes Team): %d / %d Stämme verkaufen" % [mini(int(g.have), int(g.n)), int(g.n)])
	# Auftraege
	_lbl(overlay_body, 20, Color(1, 0.85, 0.4)).text = "LIEFERUNGEN"
	var auf: Array = prog.get("auf", [])
	for i in auf.size():
		var a: Dictionary = auf[i]
		var card := _card(overlay_body)
		var r := _row(card)
		var ic := TextureRect.new()
		ic.texture = icon_tex("tool0" if a.k == "holz" else "item_" + str(a.i))
		ic.custom_minimum_size = Vector2(56, 56)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.add_child(ic)
		var l := _lbl(r, 17, INK)
		l.custom_minimum_size = Vector2(420, 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var has_txt := ("im Rucksack: %d Stämme (Zone prüfen)" % int(carry.get(_my_id(), 0))) if a.k == "holz" else ("du hast %d" % int(my_inv.get(a.i, 0)))
		l.text = "%s\nSchon da: %d / %d   ·   Lohn: %s + 1 Stempel\n%s" % [auftrag_text(a), int(a.have), int(a.n), fmt(auftrag_lohn(a)), has_txt]
		var b := _btn(r, "Abgeben", true, func(): req_auftrag.rpc_id(1, i))
		b.custom_minimum_size = Vector2(150, 56)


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
	if jz != jz_shown and leaf_mat:
		if jz_shown >= 0 and in_game:
			notify_local("Die Jahreszeit wechselt: jetzt ist %s! Bonus: %s" % [JZ_NAMES[jz], JZ_BONUS[jz]])
			if multiplayer.multiplayer_peer and multiplayer.is_server():
				_ensure_auftraege()
		jz_shown = jz
		var tint: Color = JZ_TINT[jz] * (draussen.klima.blatt() if draussen else Color.WHITE)  # Update 122: Trockenzeit gelber
		leaf_mat.albedo_color = tint
		leaf_shader.set_shader_parameter("tint", tint)
		leaf_cone.set_shader_parameter("tint", tint)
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
const INSEL_ITEM_MESH := {"sporen": "Sporen", "fossil": "FossilItem", "eiskristall": "Eiskristall"}
const FLOSS_POS := Vector3(16, 0, -1208)        # Floss-Rampe im Camp-Gebiet, gleich beim Mega-Baum
const SEA_A := Vector3(10, -0.05, -1262)        # hier legt das Floss hinter der Mauer ab
const DOCK_END := Vector3(10, 0, -1287)         # Ende vom Steg am Dorf
const TURM_POS := Vector3(-12, 0, -1310)
const BERG_SCALE := 1.6
const BERG_TOP := 13.4 * BERG_SCALE
const SEIL_TAL := Vector3(10, 0, -1314)         # Seilbahn-Station im Dorf
const MEGA_PHASE_BONUS := 300000.0
var trees_base := 0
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


func _mega_phase(hp: float) -> int:
	return clampi(4 - int(hp / MEGA_HP * 4.0), 1, 4)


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


func _insel_mat(isl: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = isl.col
	if isl.tex != "":
		m.albedo_texture = load("res://textures/%s.png" % isl.tex)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.25
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	return m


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
	pm.size = Vector2(560, 340)
	pm.subdivide_width = 70
	pm.subdivide_depth = 42
	insel_water.mesh = pm
	insel_water.position = Vector3(0, -0.45, -470 + INSEL_DZ)
	insel_water.material_override = water_mat(0.12)
	insel_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(insel_water)
	_solid_box(Vector3(560, 2, 340), Transform3D(Basis(), Vector3(0, -9, -470 + INSEL_DZ)))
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
	for h in [[Vector3(-15, 0, -2), 0.6], [Vector3(8, 0, -12), -2.4], [Vector3(-6, 0, -15), 2.8], [Vector3(16, 0, -2), -1.0]]:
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
	_insel_part("Berg", bz, 0.4, BERG_SCALE, true)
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
			rope.transform = Transform3D(seg, mid + seg.x * sgn * 0.88 + Vector3(0, 1.05 - 0.25 * sin(PI * fmod(ta * 4.0, 1.0)), 0))
			add_child(rope)
		if i % 4 == 0 or i == steps - 1:
			for sgn in [-1.0, 1.0]:
				_insel_part("Pfosten", (da if i % 4 == 0 else db) + bas.x * sgn * 0.95 - Vector3(0, 0.2, 0), 0.0)


## Host: Platz fuer die Floss-Rampe
func _clear_floss() -> void:
	if not multiplayer.is_server():
		return
	var ids := _clear_ids(FLOSS_POS, 7.0)
	for i in ids:
		t_state[i] = 2
	if not ids.is_empty():
		set_tree_states.rpc(ids, 2)


func _insel_target(pp: Vector3) -> Array:
	if pp.distance_to(_flat(FLOSS_POS)) < 4.5:
		return ["floss", 0]
	if pp.z > -340.0:
		return []
	if pp.distance_to(_flat(DOCK_END)) < 3.5:
		return ["floss", 1]
	var y := local_player.global_position.y
	if pp.distance_to(_flat(TURM_POS)) < 3.8 and y < 4.0:
		return ["turm"]
	if pp.distance_to(_flat(seil_top())) < 4.5 and y > BERG_TOP - 3.0:
		return ["seilbahn"]
	return []


func _insel_use(t: Array) -> void:
	match t[0]:
		"floss":
			if t[1] == 1:
				_fade(func(): teleport_to(FLOSS_POS + Vector3(0, 0, 4.0)))
			elif not inseln_open():
				notify_local("Das Floss legt erst ab, wenn ihr den Mega-Baum gefällt habt.")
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
		fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
		play_sfx("klack", a, -2.0, 0.5)
		notify_local("Ihr paddelt los...")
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
	elif ride_kind == "seil":
		play_sfx("pop", null, -4.0, 0.9)
		if is_instance_valid(rolle):
			rolle.global_position = seil_top() + Vector3(0, 4.3, 0)
	ride_kind = ""


@rpc("any_peer", "call_local", "reliable")
func req_insel(what: String) -> void:
	if not multiplayer.is_server() or not inseln_open() or not what in ["inseln", "aussicht", "seilbahn"]:
		return
	if not prog.get("book", {}).has(what):
		book_add(what)
		if what == "aussicht":
			money += 40.0 * zone_value(unlocked_zone) * mill_mult()
			_tell(_sender(), "Aussicht entdeckt: +%s Geld" % fmt(40.0 * zone_value(unlocked_zone) * mill_mult()))


@rpc("authority", "call_local", "reliable")
func mega_phase(ph: int) -> void:
	var txt: String = ["", "", "Phase 2: Die Rinde platzt ab!", "Phase 3: Der Mega-Baum wankt!", "LETZTE PHASE: Gleich fällt er!"][clampi(ph, 0, 4)]
	notify_local("MEGA-BAUM %s  Juwelen und Gold fallen runter!" % txt)
	var mp := mega_pos()
	play_sfx("creak", mp + Vector3(0, 20, 0), 4.0, 0.5)
	_shake_near(mp, 0.8 + 0.3 * ph, 90.0)
	for k in 4:
		chips(mp + Vector3(randf_range(-5, 5), randf_range(6, 30), randf_range(-5, 5)), Color(0.45, 0.28, 0.4), 40)


func _insel_tick(delta: float) -> void:
	if not in_game or local_player == null or not is_instance_valid(local_player):
		return
	if ride_kind == "floss" and is_instance_valid(ride_vis):
		ride_vis.global_position = local_player.global_position + ride_off
		ride_vis.rotation.z = sin(Time.get_ticks_msec() * 0.003) * 0.04
	elif ride_kind == "seil" and is_instance_valid(rolle):
		rolle.global_position = local_player.global_position + Vector3(0, 3.0, 0)
	var gp := local_player.global_position
	if gp.z < -330.0 and gp.y < -1.2 and ride_kind == "":  # ins Meer gefallen: ein Fischer zieht dich raus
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
const MINE_ITEM_MESH := {"kupfer": "ItemKupfer", "eisen": "ItemEisen", "gluterz": "ItemGlut", "kristall": "ItemKristall", "bernstein": "ItemBernstein", "relikt": "ItemRelikt"}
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
		l.light_energy = 3.2
		l.omni_range = 18.0
		l.position = lp + Vector3(0, 4.0, 0)
		add_child(l)
	var mid := OmniLight3D.new()
	mid.light_color = e.light
	mid.light_energy = 1.2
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
	return {"name": ITEMS[ore_kind[id]].name + "-Ader", "pos": ore_pos[id], "r": 1.25, "h": 2.0, "hp": ore_hp[id], "max": ore_max(id),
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
	var dmg: float = tool_dmg_fuer(sender) * (2.0 if _srv_buff(sender, "power") else 1.0) * (crit_mult() if crit else 1.0) * (1.5 if wz2 and wz2.hat("spitz") else 1.0)  # Update 86: Spitzhacke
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
	pool.material_override = water_mat(0.02)
	pool.position = p + face * 2.4 + Vector3(0, 0.05, 0)
	add_child(pool)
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
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.15
	mist.mesh = bm
	mist.material_override = _mat(Color(0.85, 0.95, 1.0))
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
	for j in 8:
		var a := TAU * j / 8.0
		_mine_part("Stalagmit", p + Vector3(cos(a), 0, sin(a)) * (r + 0.5), a, 0.35)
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
	var fwd: Vector3 = -local_player.cam.global_basis.z if local_player.cam else Vector3.FORWARD
	fwd = Vector3(fwd.x, 0, fwd.z).normalized()
	var start: Vector3 = local_player.global_position + fwd * 14.0 + Vector3(0, 3.0, 0)
	var end: Vector3 = local_player.global_position - fwd * 10.0 + Vector3(0, 2.2, 0)
	play_sfx("kicher", null, -2.0, 2.6)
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


func _mine_target(pp: Vector3) -> Array:
	if pp.distance_to(_flat(mine_door())) < 4.0:
		return ["mine"]
	var k := cave_of(local_player.global_position)
	if k < 0:
		return []
	if pp.distance_to(_flat(korb_pos(k))) < 3.5:
		return ["mine"]
	if k == 1 and pp.distance_to(_flat(amboss_pos())) < 3.2:
		return ["zwerge"]
	return []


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
	if multiplayer.is_server() and k >= 0 and k < ETAGEN.size() and unlocked_zone >= int(ETAGEN[k].zone):
		book_add("etage_%d" % (k + 1))


func _fill_mine() -> void:
	overlay_title.text = "MINE"
	var here := cave_of(local_player.global_position) if local_player else -1
	_lbl(overlay_body, 16, Color(0.9, 0.85, 0.7)).text = "Mit dem Förderkorb nach unten. Erzadern mit der Axt abbauen, die Erze bringst du zur Zwergen-Schmiede (Etage 2)."
	for k in ETAGEN.size():
		var e: Dictionary = ETAGEN[k]
		var open := unlocked_zone >= int(e.zone)
		var card := _card(overlay_body, "card" if open else "card_off")
		var row := _row(card)
		for it in [e.ores[0], e.ores2[0] if int(e.ores2[1]) > 0 else e.rare]:
			var ti := TextureRect.new()
			ti.texture = icon_tex("item_" + str(it))
			ti.custom_minimum_size = Vector2(52, 52)
			ti.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ti.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ti)
		var l := _lbl(row, 17, INK)
		l.text = "Etage %d: %s\n%s" % [k + 1, e.name, ("Erze: %s, selten %s" % [ITEMS[e.ores[0]].name, ITEMS[e.rare].name]) if open else "ab Zone %d" % int(e.zone)]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size = Vector2(380, 0)
		var b := _btn(row, "Hier bist du" if here == k else "Runterfahren", open and here != k, func(): mine_go(k))
		b.custom_minimum_size = Vector2(170, 56)
	if here >= 0:
		_btn(_row(overlay_body), "Nach oben zum Wald", true, func(): mine_go(-1)).custom_minimum_size = Vector2(260, 56)


func _fill_zwerge() -> void:
	overlay_title.text = "ZWERGEN-SCHMIEDE"
	_lbl(overlay_body, 16, Color(0.9, 0.85, 0.7)).text = "Die Esse ist kalt, aber der alte Amboss tut noch. Erze aus der Mine machen dich dauerhaft stärker."
	for key in ZW:
		var z: Dictionary = ZW[key]
		var lvl := zw_lvl(key)
		var mx: int = z.cost.size()
		var done := lvl >= mx
		var cost: Dictionary = {} if done else z.cost[lvl]
		var can := not done
		for it in cost:
			if int(my_inv.get(it, 0)) < int(cost[it]):
				can = false
		var card := _card(overlay_body, "card" if can or done else "card_off")
		var row := _row(card)
		var ic := TextureRect.new()
		ic.texture = icon_tex(z.icon)
		ic.custom_minimum_size = Vector2(60, 60)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		var l := _lbl(row, 17, INK)
		var ct := ""
		for it in cost:
			ct += "%s%d %s (hast %d)" % ["" if ct == "" else ",  ", int(cost[it]), ITEMS[it].name, int(my_inv.get(it, 0))]
		l.text = "%s  %s\n%s\n%s" % [z.name, ("Stufe %d / %d" % [lvl, mx]) if mx > 1 else ("fertig" if done else ""), str(z.txt).replace("%%", "%"), "Alles geschmiedet!" if done else "Kostet: " + ct]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size = Vector2(420, 0)
		var b := _btn(row, "Fertig" if done else "Schmieden", can, func(): req_zwerge.rpc_id(1, key))
		b.custom_minimum_size = Vector2(150, 56)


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
	play_sfx("kicher", null, 0.0, 0.55)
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
		env_res.ambient_light_energy = 0.22 + (0.15 if zw_lvl("helm") > 0 else 0.0)
		env_res.fog_light_color = Color(0.04, 0.035, 0.03)
		for lp in lava_pools:  # gluehender Fels: zu heiss zum Draufstellen, schiebt dich sanft raus
			var d: Vector3 = _flat(local_player.global_position) - _flat(lp[0])
			if d.length() < float(lp[1]):
				local_player.global_position = lp[0] + d.normalized() * (float(lp[1]) + 0.3) + Vector3(0, local_player.global_position.y, 0)
				if Engine.get_process_frames() % 40 == 0:
					notify_local("Autsch, heiß!  Da lieber nicht drauf.")
	if k != cave_was:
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
render_mode cull_disabled;
void fragment() {
	vec2 q = floor(vec2(UV.x * 10.0, UV.y * 30.0 - TIME * 14.0));
	float n = fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453);
	ALBEDO = mix(vec3(0.35, 0.65, 0.85), vec3(0.9, 0.97, 1.0), step(0.7, n));
	ALPHA = 0.85;
	EMISSION = ALBEDO * 0.25;
}
"""
const LAVA_SHADER := """
shader_type spatial;
render_mode unshaded;
void fragment() {
	vec2 q = floor(UV * 18.0);
	float n = sin(q.x * 0.9 + TIME * 1.3) * sin(q.y * 0.8 - TIME * 0.9);
	ALBEDO = mix(vec3(0.9, 0.25, 0.03), vec3(1.0, 0.8, 0.2), 0.5 + 0.5 * n);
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
	var velvet := _mat(Color(0.45, 0.16, 0.55))
	var velvet2 := _mat(Color(0.36, 0.12, 0.45))
	for b in [[Vector3(0.75, 0.42, 2.3), Vector3(2.95, 0.21, -1.1), velvet], [Vector3(0.25, 0.75, 2.3), Vector3(3.25, 0.6, -1.1), velvet2],
			[Vector3(0.75, 0.6, 0.22), Vector3(2.95, 0.3, -2.3), velvet2], [Vector3(0.75, 0.6, 0.22), Vector3(2.95, 0.3, 0.1), velvet2]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[0]
		mi.mesh = bm
		mi.position = b[1]
		mi.material_override = b[2]
		r.add_child(mi)
	for k in 2:  # Kissen
		var c := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(0.18, 0.42, 0.5)
		c.mesh = cb
		c.position = Vector3(3.05, 0.66, -1.75 + k * 1.3)
		c.rotation.z = 0.25
		c.material_override = _mat([Color(1.0, 0.75, 0.2), Color(0.3, 0.85, 0.75)][k])
		r.add_child(c)
	var rug := MeshInstance3D.new()  # runder Teppich
	var rm := CylinderMesh.new()
	rm.top_radius = 1.4
	rm.bottom_radius = 1.4
	rm.height = 0.03
	rm.radial_segments = 16
	rug.mesh = rm
	rug.position = Vector3(0.6, 0.02, -1.0)
	rug.material_override = _mat(Color(0.9, 0.45, 0.2))
	r.add_child(rug)
	var rug2 := MeshInstance3D.new()
	var rm2 := CylinderMesh.new()
	rm2.top_radius = 0.85
	rm2.bottom_radius = 0.85
	rm2.height = 0.04
	rm2.radial_segments = 16
	rug2.mesh = rm2
	rug2.position = Vector3(0.6, 0.03, -1.0)
	rug2.material_override = _mat(Color(0.25, 0.65, 0.6))
	r.add_child(rug2)
	# Lavalampe auf einem Hocker
	var stool := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.22
	sm.bottom_radius = 0.22
	sm.height = 0.55
	stool.mesh = sm
	stool.position = Vector3(3.0, 0.27, 0.6)
	stool.material_override = _mat(Color(0.4, 0.26, 0.15))
	r.add_child(stool)
	var glass := MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = 0.07
	gm.bottom_radius = 0.13
	gm.height = 0.55
	glass.mesh = gm
	glass.position = Vector3(3.0, 0.83, 0.6)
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
	ll.position = Vector3(2.9, 1.1, 0.4)
	r.add_child(ll)
	# Discokugel unter der Decke
	var ball := MeshInstance3D.new()
	var bsph := SphereMesh.new()
	bsph.radius = 0.24
	bsph.height = 0.48
	bsph.radial_segments = 10
	bsph.rings = 6
	ball.mesh = bsph
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.85, 0.88, 0.95)
	dmat.metallic = 1.0
	dmat.roughness = 0.08
	dmat.emission_enabled = true
	dmat.emission = Color(0.3, 0.3, 0.4)
	ball.material_override = dmat
	ball.position = Vector3(0.6, 2.55, -1.0)
	r.add_child(ball)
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
		bl[k].position = Vector3(3.0 + sin(t * 0.7 + k) * 0.03, 0.68 + 0.3 * (0.5 + 0.5 * sin(t * (0.35 + 0.13 * k) + k * 2.0)), 0.6)
	geheim_deko.ball.rotation.y = t * 0.8
	geheim_deko.disco.light_color = Color.from_hsv(fmod(t * 0.15, 1.0), 0.8, 1.0)
	geheim_deko.disco.position = Vector3(0.6 + cos(t * 1.7) * 0.6, 2.2, -1.0 + sin(t * 1.7) * 0.6)
	var bu: Array = geheim_deko.bulbs
	for k in bu.size():
		bu[k].emission_energy_multiplier = 1.0 + 1.5 * (0.5 + 0.5 * sin(t * 3.0 + k * 0.9))
	geheim_deko.neon.modulate.a = 0.75 + 0.25 * (1.0 if fmod(t, 7.0) > 0.25 else 0.2)


# ---------------------------------------------------------------- Update 53 (Adrian: "der affe soll vieleicht auch mehr toene spielen")
# Bongo hat jetzt ein ganzes Set: tiefe Conga, zwei Bongos, Slap, Holzblock und Becken. Die Trommeln sind auf den
# Grundton des Akkords gestimmt, den Fritz gerade spielt (Quinte, Oktave), und alle 4 Takte gibt es ein Fill.

func _build_sfx_percussion(rate: int) -> void:
	var cg := PackedFloat32Array()  # tiefe Conga
	cg.resize(int(rate * 0.4))
	var ph := 0.0
	for i in cg.size():
		var t := float(i) / rate
		ph += TAU * (96.0 + 70.0 * exp(-t * 25.0)) / rate
		cg[i] = (sin(ph) + 0.3 * sin(ph * 2.02) * exp(-t * 20.0) + randf_range(-0.2, 0.2) * exp(-t * 70.0)) * exp(-t * 8.0) * 0.6
	sfx["conga"] = _wav(cg, rate)
	var sl := PackedFloat32Array()  # Slap: knallig, viel Rauschen
	sl.resize(int(rate * 0.12))
	var last := 0.0
	for i in sl.size():
		var t := float(i) / rate
		var nz := randf_range(-1.0, 1.0)
		var hp := nz - last
		last = nz
		sl[i] = (hp * 0.5 * exp(-t * 55.0) + sin(TAU * 420.0 * t) * exp(-t * 40.0) * 0.6) * 0.7
	sfx["slap"] = _wav(sl, rate)
	sfx["holzblock"] = _wav(_synth_knock(rate, [880.0, 2310.0], 0.15, 0.15), rate)
	var bk := PackedFloat32Array()  # Becken: helles Rauschen, langes Ausklingen
	bk.resize(int(rate * 1.8))
	last = 0.0
	for i in bk.size():
		var t := float(i) / rate
		var nz := randf_range(-1.0, 1.0)
		var hp := nz - last
		last = nz
		bk[i] = (hp * 0.6 + sin(TAU * 3150.0 * t) * 0.08 + sin(TAU * 4720.0 * t) * 0.05) * exp(-t * 2.6) * (1.0 - exp(-t * 400.0)) * 0.35
	sfx["becken"] = _wav(bk, rate)


## Ton relativ zum Akkord-Grundton -> pitch_scale fuer ein Sample mit Grundfrequenz base (gleichstufig, exakt)
func _drum_pitch(semi: int, base: float) -> float:
	var f := 130.81 * pow(2.0, (int(band_t.root) + semi) / 12.0)  # Grundton in der Oktave ab C3
	var p := f / base
	while p > 3.2:  # zu hoch/tief: um eine Oktave verschieben statt klemmen (Klemmen gaebe einen falschen Ton)
		p *= 0.5
	while p < 0.5:
		p *= 2.0
	return p


func _bongo_tone(hand: int, semi: int, vol: float) -> void:
	if dorf and not dorf.spielt("bongo"):
		return
	drum_hand = hand
	drum_hit[hand] = 0.14
	play_sfx("bongo", drum_p + Vector3(0, 0.8, 0), vol - 5.0 + randf_range(-1.5, 1.5), _drum_pitch(semi, 150.0), true)  # Lebendigkeit ueber die Lautstaerke, nicht ueber die Tonhoehe


func _perc(k: String, semi: int, vol: float) -> void:
	if dorf and not dorf.spielt("bongo"):
		return
	var base := {"conga": 96.0, "holzblock": 880.0 / 4.0}
	play_sfx(k, drum_p + Vector3(0, 0.8, 0), vol - 5.0 + randf_range(-1.5, 1.5), _drum_pitch(semi, base[k]) if base.has(k) else 1.0, true)


func _bongo_step(step: int) -> void:
	if dorf:
		dorf.bass_step(step)  # Update 73: Waschbaer Ronny (Kontrabass) + Cousine Fine (Marimba)
	var s := step % 8
	var bar := step / 8
	if bar % 4 == 3 and s >= 4:  # Fill: Oktave, Quinte, Terz, Grundton
		_bongo_tone(s % 2, [12, 7, 4, 0][s - 4], -8.0 + (s - 4) * 0.5)
		if s == 7:
			_perc("slap", 0, -11.0)
		return
	match s:
		0:
			_perc("conga", -12, -6.0)
			drum_hit[0] = 0.14
			if bar % 4 == 0:
				_perc("becken", 0, -16.0)
		1:
			if randf() < 0.3:
				_bongo_tone(1, 12, -15.0)
		2:
			_perc("holzblock", 12 if bar % 2 == 0 else 19, -15.0)
		3:
			_bongo_tone(1, 7, -9.0)
		4:
			_bongo_tone(0, 0, -7.5)
		5:
			if bar % 2 == 1:
				_perc("slap", 0, -12.0)
				drum_hit[1] = 0.14
			elif randf() < 0.4:
				_bongo_tone(1, 7, -14.0)
		6:
			_bongo_tone(1, 12, -9.0)
		7:
			_bongo_tone(1, [7, 10, 12, 5][bar % 4], -12.0)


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
	var best: Vector3 = _flat(station_pos.muehle)
	var bd := _flat(from).distance_to(best)
	for z in range(2, mini(unlocked_zone, MAX_ZONE) + 1):
		for sp in _truck_spots(z):
			var d := _flat(from).distance_to(_flat(sp))
			if d < bd:
				bd = d
				best = _flat(sp)
	return best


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
	if cave_of(pos) >= 0 or zone_at(pos) > unlocked_zone or zone_at(pos) < 1:
		_tell(s, "Hier geht kein Posten hin. Stell dich in eine offene Zone in den Wald.")
		return
	hw[k].post = [snappedf(pos.x, 0.1), snappedf(pos.z, 0.1)]
	hw[k].beruf = "faeller"
	hw[k].task = "faellen"
	_send_team(0, "%s fällt jetzt Bäume in Zone %d." % [hw[k].n, zone_at(pos)])


@rpc("authority", "call_local", "unreliable")
func post_fx(pos: Vector3, amount: float) -> void:
	if DisplayServer.get_name() == "headless" or local_player == null or local_player.global_position.distance_to(pos) > 60.0:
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
		var pole := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.07
		cm.height = 2.6
		pole.mesh = cm
		pole.position.y = 1.3
		pole.material_override = _mat(Color(0.45, 0.3, 0.16))
		n.add_child(pole)
		var flag := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.9, 0.55, 0.03)
		flag.mesh = bm
		flag.position = Vector3(0.47, 2.25, 0)
		flag.material_override = _mat(HELPERS[clampi(_worker_kinds()[k] if k < _worker_kinds().size() else 0, 0, HELPERS.size() - 1)].color)
		n.add_child(flag)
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
	"halle", "huette", "inventar", "karten", "look", "muehle", "opa", "rucksack", "schmiede", "schreinerei", "sterne", "tagebuch",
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
const PERF_SICHT := 150.0   # kleine Modelle verschwinden ab hier (Nebel deckt das)
const PERF_SICHT_MITTEL := 70.0
const PERF_SICHT_WINZIG := 35.0
var perf_mats := {}         # Update 129: gleiche Materialien und Kisten-Formen nur einmal (vorher ~740 Materialien)


func perf_tune() -> void:
	if not in_game and players_node == null:
		return
	for c in get_children():
		if c == players_node or c is Camera3D:
			continue
		var st: Array = [c]
		while not st.is_empty():
			var x: Node = st.pop_back()
			if x.has_meta("perf"):
				continue
			if x is MeshInstance3D:
				var mi := x as MeshInstance3D
				mi.set_meta("perf", true)
				if mi.mesh and mi.visibility_range_end <= 0.0:
					var a := mi.get_aabb()
					var sk: Vector3 = mi.global_transform.basis.get_scale().abs()
					var gr := maxf(a.size.x * sk.x, maxf(a.size.y * sk.y, a.size.z * sk.z))
					if gr < PERF_KLEIN:
						mi.visibility_range_end = PERF_SICHT_WINZIG if gr < PERF_WINZIG else (PERF_SICHT_MITTEL if gr < PERF_MITTEL else PERF_SICHT)
						mi.visibility_range_end_margin = 8.0
						if gr < PERF_MITTEL:
							mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_perf_teilen(mi)
			elif x is OmniLight3D or x is SpotLight3D:
				var li := x as Light3D
				li.set_meta("perf", true)
				if not li.distance_fade_enabled:  # Deko-Lichter weit weg ausblenden (156 Lichter gleichzeitig)
					li.distance_fade_enabled = true
					li.distance_fade_begin = 30.0
					li.distance_fade_length = 10.0
					li.distance_fade_shadow = 20.0
			st.append_array(x.get_children())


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


## Update 112: Fadenkreuz zuerst. Der Strahl aus der Kamera trifft ein Ding; das Modul, dem das Ding gehört
## (es hält den Knoten oder einen Elternknoten in einer Variable), darf als Erstes sein Ziel nennen.
var blick_cache := {}  # Collider-ID -> Modul (oder null)

func _blick_module() -> Array:
	return [beute, tutor, laster, berufe, hmarkt, holz2, stationen, regal, holzhof, affen, koehlerei, campleben, schmiede2,
		welt6, industrie, totems, spiel, haus, forst, funktionen, draussen, bauwerk, meinbaum, werkbank2, tbaum, dorf,
		schrank, sbau, kunden, welt3, wz2, begegnung, waechter, feste, minen2, werkstatt, geschichten, tiere, finale]


func _blick_target() -> Array:
	if local_player.cam == null or local_player.get("mob"):
		return []
	var hit: Dictionary = local_player._aim(5.0)
	if hit.is_empty() or not is_instance_valid(hit.collider) or hit.collider.has_meta("tree_index"):
		return []
	var c: Node = hit.collider
	var id := c.get_instance_id()
	if not blick_cache.has(id):
		blick_cache[id] = _blick_besitzer(c)
	var m = blick_cache[id]
	if m == null or not is_instance_valid(m) or not m.has_method("target"):
		return []
	var t: Array = m.target(local_player.global_position)
	if t.is_empty() and m == haus and forst:
		t = forst.target(local_player.global_position)
	return t


func _blick_besitzer(c: Node) -> Object:
	# Das Modul mit dem engsten Knoten gewinnt (ein Modul, das nur einen großen Eltern-Knoten hält, zählt weniger)
	var best: Object = null
	var best_d := 6
	for m in _blick_module():
		if m == null:
			continue
		for pr in m.get_property_list():
			if not (pr.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
				continue
			var d := _blick_abstand(m.get(pr.name), c)
			if d < best_d:
				best_d = d
				best = m
	return best


func _blick_node(v) -> bool:
	return typeof(v) == TYPE_OBJECT and is_instance_valid(v) and v is Node


## Wie viele Eltern-Schritte von c bis zum gehaltenen Knoten (0 = c selbst), 99 = hält ihn nicht
func _blick_abstand(v, c: Node) -> int:
	var kand: Array = []
	if _blick_node(v):
		kand.append(v)
	elif v is Array:
		for e in (v as Array).slice(0, 64):
			if _blick_node(e):
				kand.append(e)
			elif e is Dictionary:
				for w in (e as Dictionary).values():
					if _blick_node(w):
						kand.append(w)
	var best := 99
	for n in kand:
		if n == self or not is_instance_valid(n):
			continue
		var x: Node = c
		var d := 0
		while x != null and x != self and d < best:
			if x == n:
				best = d
				break
			x = x.get_parent()
			d += 1
	return best
