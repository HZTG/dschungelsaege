extends StyleBox
## Runde 214: das Brett hinter jedem Holz-Fenster. Ein gemaltes Bild je Look (art/fenster214.py): geschnitzter Rahmen, Eckstücke, Maserung in der Mitte.
## Ecken bleiben, Rahmen und Mitte wiederholen sich. Alles aus einem Bild, die Grafikkarte malt es in einem Rutsch.

const ECKE := 64.0        # Punkte im Bild
const KACHEL := 256.0
const JE := 0.5           # Einheiten je Bildpunkt

@export var texture: Texture2D


func _draw(ci: RID, r: Rect2) -> void:
	if r.size.x < 1.0 or r.size.y < 1.0 or texture == null:
		return
	RenderingServer.canvas_item_set_default_texture_filter(ci, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	var s := minf(JE, minf(r.size.x, r.size.y) / (2.5 * ECKE))  # kleines Brett: alles kleiner
	var bild := texture.get_rid()
	var zx := teile(r.size.x, s)
	for y in teile(r.size.y, s):
		for x in zx:
			RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(r.position.x + x[0], r.position.y + y[0], x[1], y[1]), bild, Rect2(x[2], y[2], x[3], y[3]))


## Eine Seite zerlegt in [ab, breit, ab im Bild, breit im Bild]: Ecke, ganze Kacheln (leicht gestreckt), Ecke
static func teile(lang: float, s: float) -> Array:
	var e := ECKE * s
	var frei := lang - 2.0 * e
	var viertel := maxi(1, roundi(frei / (KACHEL * 0.25 * s)))  # das Muster passt jede Viertel-Kachel
	var je := frei / viertel
	var aus := [[0.0, e, 0.0, ECKE]]
	var ab := 0
	while ab < viertel:
		var n := mini(4, viertel - ab)
		aus.append([e + ab * je, n * je, ECKE, n * KACHEL * 0.25])
		ab += n
	aus.append([lang - e, e, ECKE + KACHEL, ECKE])
	return aus
