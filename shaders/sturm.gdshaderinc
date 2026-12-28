// Runde 212: Sturm biegt Stämme, Kronen und Gras (unwetter.gd). Rinde und Laub rechnen dasselbe, damit die Krone am Stamm bleibt.
uniform vec4 sturm = vec4(0.0);  // xy = Windrichtung (bleibt je Sturm gleich, sonst springen die Wellen), z = Stärke 0..1

// w = Punkt in der Welt, t = TIME. Böen laufen als Welle durch den Wald
vec3 sturm_weg(vec3 w, float t) {
	float h = clamp(w.y, 0.0, 24.0);
	float bieg = 0.075 * sturm.z * h * min(1.0, h / 9.0) * (0.55 + 0.3 * sin(t * 1.3 - dot(w.xz, sturm.xy) * 0.09) + 0.15 * sin(t * 2.9 - dot(w.xz, sturm.xy) * 0.23));
	return vec3(sturm.x * bieg, -bieg * bieg * 0.05, sturm.y * bieg);
}
