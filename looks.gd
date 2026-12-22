extends RefCounted
## Fenster-Looks (Einstellungen > Grafik): Rahmen, Plakette und Knöpfe aller Holz-Fenster. guistil.gd malt damit.
## ab = Zone, ab der man den Look wählen darf (cfg.look_zone merkt sich die weiteste).

const LOOKS := [
	{"name": "Holz", "ab": 1, "niete": Color(0.95, 0.76, 0.32), "rand": Color(1.0, 0.8, 0.35), "plakette": Color(0.26, 0.14, 0.06), "knopf": Color(0.98, 0.72, 0.24), "sockel": Color(0.32, 0.16, 0.04)},
	{"name": "Bambus", "ab": 3, "niete": Color(0.86, 0.72, 0.42), "rand": Color(0.78, 0.86, 0.42), "plakette": Color(0.13, 0.24, 0.09), "knopf": Color(0.7, 0.85, 0.34), "sockel": Color(0.16, 0.28, 0.08)},
	{"name": "Stein", "ab": 6, "niete": Color(0.7, 0.75, 0.78), "rand": Color(0.72, 0.8, 0.86), "plakette": Color(0.16, 0.19, 0.23), "knopf": Color(0.98, 0.62, 0.28), "sockel": Color(0.3, 0.15, 0.07)},
	{"name": "Dschungel-Tempel", "ab": 10, "niete": Color(0.3, 0.9, 0.75), "rand": Color(0.35, 0.88, 0.74), "plakette": Color(0.05, 0.2, 0.19), "knopf": Color(0.9, 0.76, 0.46), "sockel": Color(0.32, 0.22, 0.09)},
	{"name": "Gold", "ab": 15, "niete": Color(1.0, 0.97, 0.8), "rand": Color(1.0, 0.86, 0.38), "plakette": Color(0.33, 0.05, 0.09), "knopf": Color(1.0, 0.8, 0.28), "sockel": Color(0.45, 0.24, 0.03)},
]
const R := 10  # Rahmenbreite (Pixel vor dem Hochskalieren)
const N := 56  # R + 36 (Muster, kachelt sauber) + R
const TIEF := Color(0.06, 0.04, 0.03)


## Fenster-Blatt als Bild: Muster in der Mitte, dicker Rahmen mit heller Kante, abgeschrägte Ecken, Nieten
static func blatt(i: int) -> ImageTexture:
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var niete: Color = LOOKS[i].niete
	for y in N:
		for x in N:
			var rand := mini(mini(x, y), mini(N - 1 - x, N - 1 - y))
			var c := _mitte(i, posmod(x - R, 36), posmod(y - R, 36))
			if rand < R:
				var waag := mini(y, N - 1 - y) <= mini(x, N - 1 - x)
				c = _rahmen(i, rand, posmod((x if waag else y) - R, 36))
			var ecke := mini(x, N - 1 - x) + mini(y, N - 1 - y)  # abgeschrägte Ecken (Kanten statt rund)
			if ecke < 5:
				c = Color(0, 0, 0, 0)
			elif ecke < 7:
				c = TIEF
			img.set_pixel(x, y, c)
	for p in [Vector2i(5, 5), Vector2i(N - 6, 5), Vector2i(5, N - 6), Vector2i(N - 6, N - 6)]:
		for d in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
			img.set_pixelv(p + d, niete)
		img.set_pixelv(p + Vector2i(-1, -1), niete.lightened(0.6))
		img.set_pixelv(p + Vector2i(1, 0), niete.darkened(0.65))
		img.set_pixelv(p + Vector2i(0, 1), niete.darkened(0.65))
	img.resize(N * 2, N * 2, Image.INTERPOLATE_NEAREST)  # grobe Pixel wie die Welt-Texturen
	return ImageTexture.create_from_image(img)


## Muster in der Mitte (0-35, muss kacheln). Bleibt dunkel, darauf steht helle Schrift
static func _mitte(i: int, x: int, y: int) -> Color:
	var korn := (x * 7 + y * 13) % 17
	match i:
		1:  # Bambus-Rohre nebeneinander, mit Knoten
			var rohr := x / 6
			var px := x % 6
			var c: Color = [Color(0.19, 0.27, 0.11), Color(0.17, 0.25, 0.1), Color(0.21, 0.29, 0.12)][rohr % 3]
			if px == 0:
				return Color(0.07, 0.11, 0.04)
			if px == 2:
				c = c.lightened(0.12)
			elif px == 5:
				c = c.darkened(0.25)
			var knoten := posmod(y - rohr * 7, 18)
			return c.darkened(0.45) if knoten == 0 else (c.lightened(0.18) if knoten == 1 else c)
		2:  # Steinquader im Verband, etwas Moos in den Fugen
			var reihe := y / 12
			var qx := posmod(x + reihe * 6, 18)
			var c: Color = [Color(0.24, 0.27, 0.31), Color(0.21, 0.24, 0.28), Color(0.26, 0.28, 0.31)][(posmod(x + reihe * 6, 36) / 18 + reihe) % 3]
			if y % 12 == 0 or qx == 0:
				return Color(0.17, 0.27, 0.14) if korn < 5 else Color(0.11, 0.12, 0.15)
			if y % 12 == 1 or qx == 1:
				c = c.lightened(0.1)
			return c.darkened(0.12) if korn < 2 else c
		3:  # Tempelplatten mit eingemeißeltem Eckmäander
			var px := x % 18
			var py := y % 18
			var c := Color(0.08, 0.21, 0.2) if (x / 18 + y / 18) % 2 == 0 else Color(0.07, 0.185, 0.18)
			if px == 0 or py == 0:
				return Color(0.03, 0.09, 0.09)
			var r := maxi(absi(px - 9), absi(py - 9))
			if (r == 6 and not (py > 9 and px > 11)) or (r == 3 and not (py < 9 and px < 7)):
				return c.lightened(0.09)
			return c.darkened(0.12) if korn < 2 else c
		4:  # roter Samt mit Steppnaht und Goldknöpfen
			var a := (x + y) % 18
			var b := posmod(x - y, 18)
			var c := Color(0.36, 0.06, 0.1)
			if a == 0 and b == 0:
				return Color(0.95, 0.74, 0.3)
			if a == 0 or b == 0:
				return Color(0.23, 0.03, 0.06)
			return c.lightened(0.05) if a < 6 and b > 9 else (c.darkened(0.1) if a > 13 else c)
	var brett := y / 12  # Holz
	var h: Color = [Color(0.34, 0.21, 0.11), Color(0.3, 0.18, 0.09), Color(0.36, 0.23, 0.12)][brett]
	if y % 12 == 0:
		return Color(0.16, 0.09, 0.04)
	var m := (x * 7 + y * 13 + brett * 5) % 17
	return h.darkened(0.12) if m < 2 else (h.lightened(0.05) if m == 9 else h)


## Rahmen: t = Abstand vom Außenrand (0-9), l = Laufmeter am Rand entlang (0-35)
static func _rahmen(i: int, t: int, l: int) -> Color:
	if t < 2:
		return TIEF
	if t == R - 1:
		return Color(0.05, 0.03, 0.02)  # Schatten zur Mitte hin
	match i:
		1:  # ein dickes helles Rohr rundherum
			var c: Color = [Color(0.62, 0.68, 0.3), Color(0.78, 0.84, 0.44), Color(0.7, 0.76, 0.36), Color(0.6, 0.66, 0.29), Color(0.52, 0.58, 0.24), Color(0.43, 0.49, 0.19), Color(0.34, 0.4, 0.15)][t - 2]
			return c.darkened(0.45) if l % 18 == 0 else (c.lightened(0.2) if l % 18 == 1 else c)
		2:
			var c := Color(0.45, 0.49, 0.53)
			if t == 2:
				return Color(0.68, 0.73, 0.77)
			if l % 12 == 0:
				return Color(0.24, 0.27, 0.3)
			if (l * 5 + t * 3) % 23 < 3:
				return Color(0.32, 0.45, 0.24)  # Moos
			return c.darkened(0.1 * float(t > 6))
		3:  # Sandstein mit Stufen-Fries und Jade
			var stufe := absi(l % 12 - 6)
			if t == 2:
				return Color(0.88, 0.78, 0.55)
			if t >= 4 and t <= 7 and stufe >= t - 3 and stufe <= t - 2:
				return Color(0.2, 0.68, 0.56)
			return Color(0.6, 0.5, 0.32) if (l * 7 + t * 3) % 13 > 1 else Color(0.52, 0.43, 0.27)
		4:
			var c: Color = [Color(1.0, 0.95, 0.65), Color(0.98, 0.82, 0.38), Color(0.9, 0.68, 0.24), Color(0.74, 0.5, 0.14), Color(0.86, 0.64, 0.22), Color(0.98, 0.82, 0.4), Color(0.7, 0.46, 0.12)][t - 2]
			return c.lightened(0.45) if (l + t) % 36 < 3 else c
	if t == 2:
		return Color(0.55, 0.36, 0.18)  # Holz: helle Kante außen
	return Color(0.27, 0.15, 0.07) if (l + t) % 9 != 0 else Color(0.23, 0.13, 0.06)
