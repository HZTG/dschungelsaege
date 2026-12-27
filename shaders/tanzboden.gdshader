// Update 206: der bunte Tanzboden vor der Bühne (tanzboden.gd). Jedes Feld wechselt im Takt die Farbe, wo jemand steht, wird es hell.
// Die Glitzerkugel wirft wandernde Lichtflecken. Alles in einer Fläche, das kostet auf dem Handy fast nichts.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled;

uniform float schlag = 0.0;      // laufender Schlag des Liedes
uniform float laut = 0.0;        // 0 = aus, 1 = Musik
uniform float kugel = 0.0;       // 1 = Glitzerkugel hängt
uniform vec2 fuss[5];            // Spieler auf dem Boden, weit weg = keiner
varying vec2 ort;

float zufall(vec2 p) {
	return fract(sin(dot(p, vec2(12.71, 31.17))) * 437.58);
}

void vertex() {
	ort = VERTEX.xz;
}

void fragment() {
	vec2 q = ort / 0.72 + 0.5;
	vec2 feld = floor(q);
	vec2 rand = abs(fract(q) - 0.5);
	float innen = step(max(rand.x, rand.y), 0.44);
	float n = floor(schlag);
	float f = floor(zufall(feld + mod(n, 32.0) * 0.37) * 4.0);
	vec3 bunt = f < 1.0 ? vec3(0.95, 0.25, 0.2) : f < 2.0 ? vec3(1.0, 0.7, 0.12) : f < 3.0 ? vec3(0.2, 0.6, 0.95) : vec3(0.35, 0.8, 0.3);
	float hell = laut * (0.35 + 0.4 * exp(-fract(schlag) * 3.0));
	for (int i = 0; i < 5; i++) {
		if (floor(fuss[i] / 0.72 + 0.5) == feld) {
			bunt = mix(bunt, vec3(1.0, 0.97, 0.85), 0.7);
			hell += 0.35;
		}
	}
	vec3 licht = vec3(0.0);
	if (kugel > 0.5) {
		float w = TIME * 0.25;
		vec2 p = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * ort * 1.6;
		vec2 z = floor(p);
		float fleck = step(length(fract(p) - 0.5), 0.17) * step(0.45, zufall(z));
		licht = vec3(1.0, 0.95, 0.75) * fleck * (0.25 + 0.45 * laut);
	}
	vec3 holz = vec3(0.3, 0.17, 0.08);
	ALBEDO = mix(holz, bunt * 0.75, innen);
	EMISSION = bunt * hell * innen + licht;
	ROUGHNESS = 1.0;
}
