// Update 170 "Der Wald tanzt" (waldtanz.gd): Bäume rund um die Bühne wippen im Takt. Rinde und Laub rechnen dasselbe, damit die Krone am Stamm bleibt.
uniform float tanz = 0.0;       // 0 = steht still, 1 = tanzt voll
uniform float takt = 0.0;       // Schlag-Zähler der Band mit Nachkomma
uniform vec2 tanz_mitte = vec2(0.0, 270.0);
const float TANZ_WEIT = 125.0;

// w = Punkt in der Welt, o = Fuß des Baums. Gibt die Verschiebung in der Welt zurück
vec3 tanz_weg(vec3 w, vec2 o) {
	float a = tanz * smoothstep(TANZ_WEIT, TANZ_WEIT - 35.0, distance(o, tanz_mitte));
	float h = clamp(w.y, 0.0, 22.0);
	float p = takt * PI + dot(floor(o / 9.0), vec2(1.7, 2.6));   // Nachbarn wippen zusammen, der nächste Trupp anders herum
	float bieg = a * 0.075 * h * min(1.0, h / 7.0);
	float s = sin(p);
	vec2 d = normalize(vec2(o.y - tanz_mitte.y, tanz_mitte.x - o.x) + vec2(0.001));  // zur Seite, von der Bühne aus gesehen
	return vec3(d.x * s * bieg, -a * 0.022 * h * (1.0 - abs(s)), d.y * s * bieg);
}
