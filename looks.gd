extends RefCounted
## Fenster-Looks (Einstellungen > Grafik): Rahmen, Plakette und Knöpfe aller Holz-Fenster. guistil.gd malt damit.
## ab = Zone, ab der man den Look wählen darf (cfg.look_zone merkt sich die weiteste). brett = mittlere Farbe vom Fenster-Blatt.

const LOOKS := [
	{"name": "Holz", "ab": 1, "niete": Color(0.95, 0.76, 0.32), "rand": Color(1.0, 0.8, 0.35), "brett": Color(0.31, 0.18, 0.1), "plakette": Color(0.26, 0.14, 0.06), "knopf": Color(0.98, 0.72, 0.24), "ruhig": Color(0.7, 0.45, 0.26)},
	{"name": "Bambus", "ab": 3, "niete": Color(0.86, 0.72, 0.42), "rand": Color(0.78, 0.86, 0.42), "brett": Color(0.19, 0.27, 0.11), "plakette": Color(0.13, 0.24, 0.09), "knopf": Color(0.96, 0.84, 0.36), "ruhig": Color(0.6, 0.5, 0.26)},
	{"name": "Stein", "ab": 6, "niete": Color(0.7, 0.75, 0.78), "rand": Color(0.72, 0.8, 0.86), "brett": Color(0.22, 0.26, 0.27), "plakette": Color(0.16, 0.19, 0.23), "knopf": Color(0.98, 0.62, 0.28), "ruhig": Color(0.52, 0.56, 0.62)},
	{"name": "Dschungel-Tempel", "ab": 10, "niete": Color(0.3, 0.9, 0.75), "rand": Color(0.35, 0.88, 0.74), "brett": Color(0.07, 0.2, 0.18), "plakette": Color(0.05, 0.2, 0.19), "knopf": Color(0.95, 0.78, 0.42), "ruhig": Color(0.3, 0.55, 0.52)},
	{"name": "Gold", "ab": 15, "niete": Color(1.0, 0.97, 0.8), "rand": Color(1.0, 0.86, 0.38), "brett": Color(0.37, 0.08, 0.1), "plakette": Color(0.33, 0.05, 0.09), "knopf": Color(1.0, 0.8, 0.28), "ruhig": Color(0.68, 0.24, 0.27)},
]
const ZIER := preload("res://ui/fenster_zier.png")
const ZIER_TEIL := Vector2(224, 88)   # Punkte je Zierstück, zwei nebeneinander
## Welches geschnitzte Zeichen oben auf dem Fenster sitzt. Alles andere hat das Blatt
const ZEICHEN := {
	"axt": ["schmiede", "aexte", "beute", "schnitzen", "hacke", "upgbaum", "zwerge", "mine", "bruni"],
	"note": ["fritz", "fk_Musikanten", "fk_Gitarre", "fk_BandHeld", "fk_CampMusik", "fk_Karaoke", "fk_Konzert", "fk_BandSuche", "fk_Bandwagen", "fk_BandWahl", "fk_StrassenMusik", "fk_VogelBand", "fk_InselKonzert", "fk_Klangwerkstatt", "fk_GoldPlatten", "fk_Duell"],
	"muenze": ["muehle", "hafen", "haendler", "truhe", "fk_Flohmarkt", "fk_Wunschbrunnen", "schreinerei", "auftraege", "fiete"],
	"buch": ["tagebuch", "brief", "eckbrief", "vb_buch", "vb_karte", "wn_zettel", "zonenquest", "opa", "frage", "bild", "fk_TukanPost", "fk_ZeitkapselLogik"],
	"pfote": ["tierhaus", "koenig"],
	"stern": ["altar", "sterne", "ende", "denkmal", "wappen", "karten", "look"],
	"rad": ["einstellungen", "erfinder", "fabrik", "werkbank", "garage", "kreativ"],
}
const FOLGE := ["blatt", "axt", "note", "muenze", "buch", "pfote", "stern", "rad"]


## Fenster-Blatt als Bild (art/fenster214.py), fensterblatt.gd zieht es auf jede Größe
static func blatt(i: int) -> Texture2D:
	return load("res://ui/fenster_%d.png" % i)


static func zeichen(kind: String) -> int:
	for z in ZEICHEN:
		if kind in ZEICHEN[z]:
			return FOLGE.find(z)
	return 0


## Das Zierstück mitten auf die Oberkante, gemalt auf das Fenster selbst (kein Knoten, liegt unter Titel und Knöpfen)
static func zier(c: CanvasItem, breit: float, kind: String, look: int) -> void:
	var z := zeichen(kind)
	c.draw_texture_rect_region(ZIER, Rect2(breit * 0.5 - 56.0, -17.0, 112.0, 44.0), Rect2(Vector2(z % 2, z / 2) * ZIER_TEIL, ZIER_TEIL), Color(LOOKS[look].niete * 1.08, 1.0))
