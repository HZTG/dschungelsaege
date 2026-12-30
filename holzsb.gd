extends StyleBox
## Update 213: Knopf, Reiter, Karte und Baumscheibe aller Holz-Fenster. Ein einziges fast weißes Bild (art/gui213.py) für alles, eingefärbt beim Zeichnen:
## so teilen sich alle Fenster eine Textur. Die Ecken bleiben, wie sie sind, die Mitte streckt sich. guistil.gd holz() baut sie.

const BILD := preload("res://ui/gui_holz.png")
const RAND := 24.0        # Punkte Schatten ringsum im Bild
const JE := 1.0 / 3.0     # Einheiten je Bildpunkt
const TEILE := {          # wo es im Bild liegt, und so viel ist links, oben, rechts, unten Ecke
	"knopf": [Rect2(0, 0, 444, 194), Vector4(66, 60, 66, 76)],
	"tief": [Rect2(0, 202, 444, 194), Vector4(66, 74, 66, 62)],   # eingedrückt: ohne Sockel, sitzt tiefer
	"papier": [Rect2(0, 404, 468, 348), Vector4(68, 66, 68, 78)],
	"scheibe": [Rect2(0, 760, 204, 204), Vector4(102, 102, 102, 102)],
}

const TON := {"knopf": 0.84, "tief": 0.84, "papier": 0.96, "scheibe": 0.8}  # mittlere Helligkeit, für die Frage: helle oder dunkle Schrift?

@export var teil := "knopf"
@export var farbe := Color.WHITE
@export var rahmen := Color(0, 0, 0, 0)   # farbige Linie innen am Rand (gewählt, seltene Axt)
@export var rahmen_breit := 4.0


func _get_draw_rect(r: Rect2) -> Rect2:
	return r.grow(RAND * JE)


func _draw(ci: RID, r: Rect2) -> void:
	if r.size.x < 1.0 or r.size.y < 1.0:
		return
	RenderingServer.canvas_item_set_default_texture_filter(ci, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)  # die Fenster stehen sonst auf groben Punkten
	var q: Rect2 = TEILE[teil][0]
	var e: Vector4 = TEILE[teil][1]
	var s := minf(JE, minf(r.size.x / (e.x + e.z - 2.0 * RAND), r.size.y / (e.y + e.w - 2.0 * RAND)))  # schmaler als seine Ecken: alles kleiner
	if teil == "scheibe":  # bleibt rund
		s = minf(r.size.x, r.size.y) / (q.size.x - 2.0 * RAND)
		r = Rect2(r.get_center() - Vector2.ONE * minf(r.size.x, r.size.y) * 0.5, Vector2.ONE * minf(r.size.x, r.size.y))
	var g := r.grow(RAND * s)
	var zx := [g.position.x, g.position.x + e.x * s, g.end.x - e.z * s, g.end.x]
	var zy := [g.position.y, g.position.y + e.y * s, g.end.y - e.w * s, g.end.y]
	var qx := [q.position.x, q.position.x + e.x, q.end.x - e.z, q.end.x]
	var qy := [q.position.y, q.position.y + e.y, q.end.y - e.w, q.end.y]
	var bild := BILD.get_rid()
	for y in 3:
		for x in 3:
			var z := Rect2(zx[x], zy[y], zx[x + 1] - zx[x], zy[y + 1] - zy[y])
			if z.size.x > 0.01 and z.size.y > 0.01:
				RenderingServer.canvas_item_add_texture_rect_region(ci, z, bild, Rect2(qx[x], qy[y], qx[x + 1] - qx[x], qy[y + 1] - qy[y]), farbe)
	if rahmen.a > 0.0:
		var i := r.grow_individual(-3.0, -3.0, -3.0, -6.0).grow(-rahmen_breit * 0.5)
		var k := 8.0
		var p := PackedVector2Array([i.position + Vector2(k, 0), Vector2(i.end.x - k, i.position.y), Vector2(i.end.x, i.position.y + k), i.end - Vector2(0, k), i.end - Vector2(k, 0), Vector2(i.position.x + k, i.end.y), Vector2(i.position.x, i.end.y - k), i.position + Vector2(0, k), i.position + Vector2(k, 0)])
		RenderingServer.canvas_item_add_polyline(ci, p, PackedColorArray([rahmen]), rahmen_breit)
