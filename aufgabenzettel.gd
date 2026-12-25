extends Node3D
## Runde 196 (172): Auf dem Auftragsbrett hängen die echten Aufträge: drei Lieferungen, der Großauftrag und der Jahreszeiten-Pfad.
## Die leeren Zettel sind Teil vom Modell "Brett" (art/platz.py), hier kommen Bild, Text und Stand dazu.

const PLATZ := [[0.8, 2.08, 0.06], [0.0, 2.14, -0.05], [-0.8, 2.1, 0.08], [0.45, 1.44, 0.07], [-0.42, 1.45, -0.04]]  # x, Höhe, Drehung wie im Modell, von vorn links oben an
const TINTE := Color(0.24, 0.13, 0.06)
var main: Node
var zettel: Array = []       # [{bild: Sprite3D, l: Label3D}]
var sig := ""
var acc := 0.0


func _ready() -> void:
	for p in PLATZ:
		var n := Node3D.new()
		n.position = Vector3(p[0], p[1], -0.124)
		n.basis = Basis(Vector3.BACK, -p[2]) * Basis(Vector3.UP, PI)
		add_child(n)
		var b := Sprite3D.new()
		b.pixel_size = 0.0018
		b.position = Vector3(0, 0.1, 0)
		b.visibility_range_end = 25.0
		n.add_child(b)
		var l := Label3D.new()
		l.font = main.font_bold
		l.font_size = 32
		l.pixel_size = 0.0024
		l.outline_size = 0
		l.line_spacing = -6.0
		l.modulate = TINTE
		l.width = 240.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector3(0, -0.15, 0.002)
		l.double_sided = false
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # schon übersetzt
		l.visibility_range_end = 25.0
		l.set_meta("schrift_frei", true)
		n.add_child(l)
		zettel.append({"bild": b, "l": l})


func _process(delta: float) -> void:
	acc -= delta
	if acc > 0.0 or main.prog.is_empty():
		return
	acc = 1.0
	var s := "%s%s%s%s" % [main.prog.get("auf"), main.prog.get("gross"), main.prog.get("pfad"), TranslationServer.get_locale()]
	if s != sig:
		sig = s
		schreiben()


## Text je Zettel: [Bild, Zeilen]
func inhalt() -> Array:
	var aus := []
	for a in main.prog.get("auf", []).slice(0, 3):
		var holz: bool = a.k == "holz"
		aus.append(["st_holzlager" if holz else "item_" + str(a.i),
			"%s\n%d / %d" % [tr(main.ZONES[int(a.z)].wood) if holz else tr(main.sache(a.i, int(a.n))), int(a.have), int(a.n)]])
	while aus.size() < 3:
		aus.append(["", ""])
	var g: Dictionary = main.prog.get("gross", {})
	aus.append(["helfer0", tr("Großauftrag") + "\n" + (tr("Geschafft!") if bool(g.get("done", false)) else "%d / %d" % [int(g.get("have", 0)), int(g.get("n", 1))])])
	aus.append(["auftrag", "%s\n%d / %d" % [tr(main.JZ_NAMES[main.jahreszeit()]), int(main.prog.get("pfad", {}).get("got", 0)), main.PFAD.size()]])
	return aus


func schreiben() -> void:
	var t := inhalt()
	for i in zettel.size():
		var tex: Texture2D = main.icon_tex(t[i][0]) if t[i][0] != "" else null
		zettel[i].bild.texture = tex
		if tex:
			zettel[i].bild.pixel_size = 0.27 / tex.get_width()
		zettel[i].l.text = t[i][1]


## Selbsttest: auf der Wand steht genau das, was gerade zu tun ist
func selbsttest() -> Array:
	var alt = main.prog.get("auf")
	main.prog["auf"] = [{"k": "holz", "z": 0, "n": 30, "have": 7}]
	schreiben()
	main.prog["auf"] = alt
	var steht: String = zettel[0].l.text
	schreiben()
	return [] if steht.ends_with("7 / 30") and steht.length() > 8 else ["aufgabenzettel: '%s'" % steht]
