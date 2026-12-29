extends "res://zielmodul.gd"
## Update 213 Schattentheater (Idee des Besitzers: "Abends an der Zeltwand. Mit deinen Händen machst du selbst Figuren."):
## Ein Zelt am nördlichen Ring. Hinter der Leinwand brennt eine Lampe. Wer mit [E] die Hände ins Licht hält, macht Schatten: zehn Figuren,
## frei über die Wand bewegt, mit Maul, Flügeln oder Ohren und dem passenden Laut. Näher an die Lampe = größer und weicher.
## Abends kommen sechs Zuschauer. Sie raten, lachen, klatschen und wünschen sich Figuren. Dazu acht Stücke mit je sechs Bildern und eigene aus dem Baukasten (Runde 215).
## Zwei Spieler können zusammen spielen. Allein hilft Direktor Pino mit der zweiten Hand. Spielt abends keiner, zeigt er selbst etwas.
## Der Host führt das Buch (stand), die Hände schickt jeder Spieler selbst (haende). Spielstand: main.prog.schatten {w: erfüllte Wünsche, st: {Name: [Stücke]}, tag, wer}
## Die Umrisse stehen in schattenfiguren.gd (gemalt von art/schatten.py), das Zelt macht art/schattenzelt.py.

const FIG := preload("res://schattenfiguren.gd")
const FIGUREN := preload("res://figuren.gd")
const GLB := "schattenzelt"
const TAG_S := 720.0
const ABEND := [0.7, 0.985]
const WAND := Vector2(5.6, 3.15)
const WAND_ORT := Vector3(0, 2.525, 1.4)
const FELD := Vector2(320, 180)          # so rechnet art/schatten.py
const SICHT := 48.0
const REIHE := ["hase", "vogel", "hund", "krokodil", "affe", "elefant", "hirsch", "schnecke", "krabbe", "opa"]
## Figur: [wen?, richtig geraten, falsch geraten, Knopf für die Bewegung, Laut, Tonhöhe, Schläge je Sekunde]
const FIGUR := {
	"hase": ["einen Hasen", "Ein Hase!", "Ist das eine Gabel mit Augen?", "Mümmeln", "biss", 1.7, 2.6],
	"vogel": ["einen Vogel", "Ein Vogel!", "Zwei Hände, die sich streiten!", "Flattern", "bird", 1.0, 2.0],
	"hund": ["einen Hund", "Ein Hund!", "Meine Tante! Von der Seite!", "Bellen", "wuff", 1.0, 2.2],
	"krokodil": ["ein Krokodil", "Ein Krokodil!", "Eine Säge! Eine sehr lange Säge!", "Zuschnappen", "klack", 0.55, 1.5],
	"affe": ["einen Affen", "Ein Affe!", "Das ist doch mein Bruder!", "Kratzen", "schnatter", 1.0, 1.8],
	"elefant": ["einen Elefanten", "Ein Elefant!", "Ein Staubsauger mit Ohren!", "Trompeten", "ei_trompete", 0.6, 0.8],
	"hirsch": ["einen Hirsch", "Ein Hirsch!", "Ein Pferd mit einem Baum auf dem Kopf!", "Röhren", "sz_horn", 1.5, 0.8],
	"schnecke": ["eine Schnecke", "Eine Schnecke!", "Ein Brötchen auf Reisen!", "Kriechen", "blubber", 0.8, 0.7],
	"krabbe": ["eine Krabbe", "Eine Krabbe!", "Ein Pudding mit Scheren!", "Zwicken", "klack", 1.7, 2.8],
	"opa": ["Opa", "Das ist ja Opa Ewald!", "Ein Zwerg mit einer Pfanne auf dem Kopf!", "Schimpfen", "st_hmpf", 0.75, 2.4],
}
## Stücke, Sätze und Baukasten für eigene Stücke: stuecke215.gd. Laufendes Stück: stueck(), bei st.s = -1 ein eigenes (st.eigen, nur Nummern)
const SK := preload("res://stuecke215.gd")
const STUECKE := SK.STUECKE
const HEFT := preload("res://schattenheft.gd")
const PINO_ORT := Vector3(-3.75, 0, -0.35)
const ENDE_S := 13.0                    # so lange dauert der Schlussapplaus
const WURF_MAX := 14
const SITZ := [Vector3(-2.7, 0, -2.0), Vector3(-1.2, 0, -2.0), Vector3(1.25, 0, -2.0), Vector3(2.65, 0, -2.0), Vector3(-1.9, 0, -4.0), Vector3(2.0, 0, -4.0)]
const GAST := [["affe", 0, "Hut_spaeher"], ["holz", 2, "Hut_pflanzer"], ["holz", 4, "Hut_saeger"], ["holz", 7, "Hut_koehler"], ["holz", 1, "Hut_fahrer"], ["affe", 0, ""]]
const GEH := 1.9
const BANK_H := 0.53
const LACHEN := ["Hihihi!", "Hahaha! Noch einmal!", "Ich kann nicht mehr!", "Hast du das gesehen?"]
const ZUGABE := ["Zugabe! Zugabe!", "Ich weine vor Glück! Und vor Lachen!", "Ich habe meine Socke geworfen!", "Das erzähle ich meinen Enkeln!", "Wer hat mir auf den Hut geklatscht?"]
const KAMERA := Vector3(0, 3.8, -5.9)   # so hoch, dass die Köpfe der ersten Reihe unter der Leinwand bleiben
const BLICK := Vector3(0, 2.3, 1.4)
const STEHT := [Vector3(-0.85, 0.05, 3.1), Vector3(0.85, 0.05, 3.1)]
const VOR := Vector3(0, 1.4, 1.2)
const HINTEN := Vector3(0, 1.4, 4.4)
const WUNSCH_AB := 7.0                  # so lange spielt man, bis der erste Wunsch kommt
const WUNSCH_N := 3                     # so oft bewegen, dann ist er erfüllt

var st := {"p": [0, 0], "m": "frei", "s": 0, "z": 0, "n": [0, 0], "w": -1, "wv": 0, "e": 0}
var hand := [_leer(), _leer()]          # je Platz: was gerade zu sehen ist
var spiele := false
var zelt: Node3D
var wand: MeshInstance3D
var stoff: ShaderMaterial
var licht: OmniLight3D
var lampe: Node3D
var vorhang: Array = []
var vorhang_ist := 1.0                  # 1 = zu
var leute: Array = []
var pino := {}
var pino_blase: Label3D
var pino_t := 0.0
var redner := -1
var rede_t := 0.0
var bild: SubViewport
var figuren: Array = [null, null]       # {name, flach, loch: [Node2D je Teil]}
var kulisse: Node2D
var kulisse_art := ""
var cam: Camera3D
var ebene: CanvasLayer
var tafel: Control
var hell := 0.0
var war_ego := false
var war_oben := false
var drueckt := false
var ziel := Vector2.ZERO
var netz_t := 0.0
var rat_t := -1.0
var host_t := 0.0
var wunsch_t := WUNSCH_AB
var pause_t := 0.0                      # Host: Vorhang zwischen den Szenen
var zu_bis := 0                         # ms: bis dahin ist der Vorhang zu
var aus_t := 0.0
var takt := 0.0
var heft := HEFT.new()                  # Fenster: Programm und Baukasten
var eff := ""                           # Überraschung, die gerade läuft
var eff_t := 0.0
var wuerfe: Array = []                  # Blumen auf der Bühne: [Node3D, von, nach, Zeit]
var bogen := 0.0                        # Host: Pause zwischen zwei Verbeugungen
var _mein := []                         # letztes eigenes Stück, fertig gebaut
var _mein_h := 0


static func _leer() -> Dictionary:
	return {"f": 0, "x": 0.0, "y": 0.0, "g": 1.0, "r": 1.0, "a": 0.0, "zx": 0.0, "zy": 0.0, "zg": 1.0, "ph": 0.0, "an": false, "dreh": 1.0}


func _init() -> void:
	PLATZ = AABB(Vector3(-4.25, 0, -6.2), Vector3(8.5, 6.4, 12.4))


func offen() -> bool:
	return node != null


func tag() -> int:
	return int(main.draussen.klima.tage())


func abend() -> bool:
	return main.day_time > ABEND[0] and main.day_time < ABEND[1]


## Platz des Spielers (0 oder 1), -1 = spielt nicht
func platz(peer: int) -> int:
	return (st.p as Array).find(peer) if peer != 0 else -1


## Das Stück, das gerade läuft: [Name, letzter Satz, Bilder]
func stueck() -> Array:
	if int(st.s) >= 0:
		return STUECKE[int(st.s) % STUECKE.size()]
	var h: int = st.get("eigen", {}).hash()
	if _mein.is_empty() or h != _mein_h:
		_mein = SK.bauen(st.eigen, REIHE)
		_mein_h = h
	return _mein


## Namen und Sätze mit Figuren darin ("Ein Hase traf ein Krokodil")
func wer(nm: String) -> String:
	return "Opa" if nm == "opa" else tr(FIGUR[nm][1]).trim_suffix("!")


func satz(text: String, eins: String, zwei: String) -> String:
	var t := tr(text)
	match t.count("%s"):
		1:
			return t % wer(eins)
		2:
			var z := wer(zwei)
			return t % [wer(eins), z if zwei == "opa" else z[0].to_lower() + z.substr(1)]
	return t


func titel(s: Array) -> String:
	return satz(s[0], s[2][0][2], s[2][0][3])


## Passen beide Figuren nebeneinander auf die Wand?
static func passt(a: String, b: String) -> bool:
	return a != b and grenze(a, 1.1, b) >= -100.0


func jemand() -> bool:
	return int(st.p[0]) != 0 or int(st.p[1]) != 0


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "Schattentheater"
	main.add_child(node)
	main.lager_platz(node, PLATZ)
	fk.teil(node, GLB, "ThZelt", Vector3.ZERO)
	fk.schild(node, "SCHATTENTHEATER", Vector3(0, 4.78, 1.13), 74, Color(0.25, 0.14, 0.05))
	for x in [-1.75, 1.75]:
		for z in [-2.0, -4.0]:
			fk.teil(node, GLB, "ThBank", Vector3(x, 0, z))
	fk.kollision(node, [[Vector3(6.7, 4.2, 0.25), Vector3(0, 2.1, 1.4)], [Vector3(0.25, 4.3, 4.0), Vector3(3.3, 2.15, 3.4)], [Vector3(0.25, 4.3, 4.0), Vector3(-3.3, 2.15, 3.4)],
		[Vector3(1.35, 4.3, 0.25), Vector3(2.65, 2.15, 5.4)], [Vector3(1.35, 4.3, 0.25), Vector3(-2.65, 2.15, 5.4)], [Vector3(0.5, 2.2, 0.5), Vector3(0, 1.1, 5.0)],
		[Vector3(3.1, 0.53, 0.45), Vector3(1.75, 0.26, -2.0)], [Vector3(3.1, 0.53, 0.45), Vector3(-1.75, 0.26, -2.0)], [Vector3(3.1, 0.53, 0.45), Vector3(1.75, 0.26, -4.0)], [Vector3(3.1, 0.53, 0.45), Vector3(-1.75, 0.26, -4.0)]])
	wand = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = WAND
	wand.mesh = q
	wand.position = WAND_ORT
	wand.rotation.y = PI
	wand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(wand)
	stoff = ShaderMaterial.new()
	stoff.shader = load("res://shaders/schattenwand.gdshader")
	wand.material_override = stoff
	for s in 2:
		var v: MeshInstance3D = fk.teil(node, GLB, "ThVorhang", Vector3(-2.82 if s == 0 else 2.82, 4.12, 1.2))
		vorhang.append(v)
	lampe = fk.teil(node, GLB, "ThLampe", Vector3(0, 0, 5.0))
	for i in 5:
		fk.teil(node, GLB, "ThLicht", Vector3(-2.4 + i * 1.2, 0, 0.85))
	if headless:
		return
	main.sfx["wuff"] = main._wav(_wuff(), 22050)
	licht = OmniLight3D.new()
	licht.light_color = Color(1.0, 0.75, 0.42)
	licht.omni_range = 9.0
	licht.position = Vector3(0, 2.3, -0.4)
	licht.light_energy = 0.0
	licht.visible = false
	node.add_child(licht)
	pino = FIGUREN.bauen(main, node, "tukan", PINO_ORT, -0.35, 0, "Hut_traeger")
	pino_blase = fk.blase(pino.n, 1.75)
	pino.n.add_to_group("camp_leute")


## Ein Bellen: kurzer rauer Ton, der nach unten kippt, zweimal
func _wuff() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var ph := 0.0
	var tief := 0.0
	for w in 2:
		for i in 2900:
			var t := i / 2900.0
			ph = fposmod(ph + lerpf(330.0, 150.0, t * t) * (1.0 + 0.25 * sin(t * PI)) / 22050.0, 1.0)
			var roh := (ph * 2.0 - 1.0) * 0.7 + randf_range(-0.55, 0.55)
			tief += (roh - tief) * 0.33
			out.append(clampf(tief * 1.5 * minf(1.0, t * 14.0) * pow(1.0 - t, 1.3), -1.0, 1.0))
		for i in 1500:
			out.append(0.0)
	return out


## Das Bild auf der Leinwand entsteht in einem kleinen Viewport, erst wenn jemand in der Nähe ist
func _bild_bauen() -> void:
	bild = SubViewport.new()
	bild.disable_3d = true
	bild.size = Vector2i(480, 270) if main.mobile else Vector2i(800, 450)
	bild.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(bild)
	var hg := ColorRect.new()
	hg.color = Color.WHITE
	hg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bild.add_child(hg)
	var welt := Node2D.new()
	welt.scale = Vector2.ONE * (bild.size.x / FELD.x)
	welt.position = Vector2(bild.size) * 0.5
	bild.add_child(welt)
	kulisse = Node2D.new()
	kulisse.material = _misch(CanvasItemMaterial.BLEND_MODE_MUL)
	kulisse.draw.connect(_kulisse_malen)
	welt.add_child(kulisse)
	for i in 2:
		var n := Node2D.new()
		welt.add_child(n)
		figuren[i] = {"n": n, "name": "", "flach": [], "loch": []}
	stoff.set_shader_parameter("bild", bild.get_texture())


static func _misch(m: int) -> CanvasItemMaterial:
	var c := CanvasItemMaterial.new()
	c.blend_mode = m as CanvasItemMaterial.BlendMode
	return c


## Flächen dunkel in den eigenen Farbkanal, danach die Löcher (Augen, Fell-Linien) wieder hell
func _figur_bauen(i: int, name_: String) -> void:
	var f: Dictionary = figuren[i]
	for k in (f.n as Node2D).get_children():
		k.queue_free()
	f.name = name_
	f.flach = []
	f.loch = []
	var dunkel := _misch(CanvasItemMaterial.BLEND_MODE_MUL)
	var heller := _misch(CanvasItemMaterial.BLEND_MODE_ADD)
	for schicht in 2:
		for t in FIG.TEILE[name_]:
			var n := Node2D.new()
			f.n.add_child(n)
			for p in t[schicht]:
				var pg := Polygon2D.new()
				pg.polygon = p
				pg.material = dunkel if schicht == 0 else heller
				pg.color = [Color(0, 1, 1), Color(1, 0, 1)][i] if schicht == 0 else [Color(1, 0, 0), Color(0, 1, 0)][i]
				n.add_child(pg)
			f["flach" if schicht == 0 else "loch"].append(n)


## Lage jedes Teils bei der Bewegung a (0..1) zur Zeit t, genau wie lage() in art/schatten.py
static func lage(name_: String, a: float, t: float) -> Array:
	var out := []
	for q in FIG.TEILE[name_]:
		var w: float = q[4] * a + q[5].x * sin(t * q[5].y + q[5].z)
		var d: Vector2 = q[2]
		var m := Transform2D(w, d - d.rotated(w) + q[6] * a)
		out.append(m if int(q[3]) < 0 else out[int(q[3])] * m)
	return out


func _figur_zeigen(i: int, t: float) -> void:
	var f: Dictionary = figuren[i]
	var h: Dictionary = hand[i]
	f.n.visible = h.an
	if not h.an:
		return
	var nm: String = REIHE[int(h.f)]
	if f.name != nm:
		_figur_bauen(i, nm)
	var l := lage(nm, h.a, t + i * 3.0)
	for k in l.size():
		f.flach[k].transform = l[k]
		f.loch[k].transform = l[k]
	(f.n as Node2D).position = Vector2(h.x, h.y)
	(f.n as Node2D).scale = Vector2(h.g * h.dreh, h.g) * 0.82


# ---------------------------------------------------------------- Kulissen

const KULISSEN := ["", "wald", "fluss", "haus", "berg", "nacht", "schiff", "burg", "buehne"]

func _kulisse_malen() -> void:
	var c := Color(1, 1, 0)
	var t := takt
	var baum := func(x: float, h: float, b: float) -> void:
		var w := sin(t * 0.8 + x) * 2.0
		kulisse.draw_colored_polygon(PackedVector2Array([Vector2(x - b * 0.16, 95), Vector2(x - b * 0.1, 90 - h * 0.6), Vector2(x + b * 0.1, 90 - h * 0.6), Vector2(x + b * 0.16, 95)]), c)
		for k in 3:
			var y := 84.0 - h * (0.34 + 0.23 * k)
			var bb := b * (1.0 - 0.24 * k)
			kulisse.draw_colored_polygon(PackedVector2Array([Vector2(x - bb + w * k * 0.4, y), Vector2(x + w * (k + 1) * 0.5, y - h * 0.36), Vector2(x + bb + w * k * 0.4, y)]), c)
	match kulisse_art:
		"wald":
			kulisse.draw_rect(Rect2(-165, 82, 330, 12), c)
			for b in [[-146.0, 150.0, 34.0], [-104.0, 104.0, 24.0], [112.0, 116.0, 26.0], [150.0, 160.0, 36.0]]:
				baum.call(b[0], b[1], b[2])
		"fluss":
			for r in 2:
				var p := PackedVector2Array()
				for i in 34:
					var x := -165.0 + i * 10.0
					p.append(Vector2(x, 66.0 + r * 9.0 + sin(x * 0.09 + t * (1.2 + r * 0.5) + r * 2.0) * 3.5))
				p.append_array([Vector2(165, 92), Vector2(-165, 92)])
				if r == 1:
					kulisse.draw_colored_polygon(p, c)
				else:
					kulisse.draw_polyline(p.slice(0, 34), c, 2.5)
			for x in [-150.0, -140.0, -128.0, 128.0, 139.0, 152.0]:
				var s := sin(t + x) * 3.0
				kulisse.draw_line(Vector2(x, 90), Vector2(x + s, 20 + fmod(absf(x) * 7.0, 24.0)), c, 2.4)
				kulisse.draw_line(Vector2(x + s, 20 + fmod(absf(x) * 7.0, 24.0)), Vector2(x + s * 1.2, 2 + fmod(absf(x) * 7.0, 24.0)), c, 7.0)
		"haus":
			kulisse.draw_rect(Rect2(-165, 82, 330, 12), c)
			for r in [Rect2(-150, 10, 17, 74), Rect2(-94, 10, 14, 74), Rect2(-134, 10, 42, 16), Rect2(-134, 54, 42, 30), Rect2(-115, 20, 3, 40), Rect2(-134, 38, 42, 3)]:  # das Fenster bleibt hell
				kulisse.draw_rect(r, c)
			kulisse.draw_colored_polygon(PackedVector2Array([Vector2(-164, 13), Vector2(-115, -32), Vector2(-66, 13)]), c)
			kulisse.draw_rect(Rect2(-94, -36, 11, 26), c)
			for i in 3:  # Rauch
				var u := fposmod(t * 0.22 + i / 3.0, 1.0)
				kulisse.draw_circle(Vector2(-88 + sin(u * 5.0 + i) * 6.0, -42 - u * 36.0), 4.0 + u * 5.0, c)
			for i in 6:
				kulisse.draw_rect(Rect2(98 + i * 12, 56, 6, 28), c)
			kulisse.draw_rect(Rect2(94, 64, 74, 4), c)
		"berg":
			kulisse.draw_colored_polygon(PackedVector2Array([Vector2(-165, 92), Vector2(-165, 34), Vector2(-122, -28), Vector2(-96, 14), Vector2(-74, -8), Vector2(-24, 66), Vector2(20, 76), Vector2(66, 60), Vector2(106, 12), Vector2(128, 32), Vector2(150, -2), Vector2(165, 20), Vector2(165, 92)]), c)
			for i in 10:  # Sonne mit Strahlen
				var w := i * TAU / 10.0 + t * 0.15
				kulisse.draw_line(Vector2(104, -52) + Vector2.from_angle(w) * 19.0, Vector2(104, -52) + Vector2.from_angle(w) * 27.0, c, 3.0)
			kulisse.draw_circle(Vector2(104, -52), 14.0, c)
		"nacht":   # Mond mit Zipfel, Sterne, Zelte
			kulisse.draw_rect(Rect2(-165, 82, 330, 12), c)
			var mond := PackedVector2Array()
			for i in 13:
				mond.append(Vector2(-112, -46) + Vector2.from_angle(-1.9 + i * 3.8 / 12.0 + PI) * 25.0)
			for i in 13:
				mond.append(Vector2(-100, -46) + Vector2.from_angle(1.75 - i * 3.5 / 12.0 + PI) * 20.0)
			kulisse.draw_colored_polygon(mond, c)
			for q in [[-60.0, -62.0], [-20.0, -74.0], [40.0, -66.0], [84.0, -48.0], [128.0, -70.0], [146.0, -30.0], [-146.0, -8.0]]:
				var gr := 3.4 + 1.4 * sin(t * 2.0 + q[0])
				for w in 2:
					kulisse.draw_line(Vector2(q[0], q[1]) - Vector2.from_angle(w * PI * 0.5) * gr, Vector2(q[0], q[1]) + Vector2.from_angle(w * PI * 0.5) * gr, c, 2.0)
			for x in [-134.0, 134.0]:
				kulisse.draw_colored_polygon(PackedVector2Array([Vector2(x - 34, 84), Vector2(x, 26), Vector2(x + 34, 84), Vector2(x + 8, 84), Vector2(x, 52), Vector2(x - 8, 84)]), c)
		"schiff":   # Deck, Mast mit Segel, Steuerrad; alles schaukelt
			var wg := sin(t * 1.1) * 3.0
			kulisse.draw_colored_polygon(PackedVector2Array([Vector2(-165, 66 + wg), Vector2(165, 66 - wg), Vector2(165, 92), Vector2(-165, 92)]), c)
			kulisse.draw_line(Vector2(-118, 70), Vector2(-118 + wg, -84), c, 7.0)
			kulisse.draw_colored_polygon(PackedVector2Array([Vector2(-112 + wg, -72), Vector2(-62 + wg * 2.0, -30), Vector2(-112, 26)]), c)
			kulisse.draw_colored_polygon(PackedVector2Array([Vector2(-124 + wg, -60), Vector2(-160 + wg, -16), Vector2(-124, 14)]), c)
			kulisse.draw_colored_polygon(PackedVector2Array([Vector2(-118 + wg, -84), Vector2(-92 + wg + sin(t * 5.0) * 3.0, -78), Vector2(-118 + wg, -70)]), c)
			for i in 8:
				kulisse.draw_line(Vector2(134, 30), Vector2(134, 30) + Vector2.from_angle(i * TAU / 8.0 + sin(t * 0.7) * 0.6) * 27.0, c, 3.0)
			kulisse.draw_arc(Vector2(134, 30), 19.0, 0.0, TAU, 24, c, 4.0)
			kulisse.draw_line(Vector2(134, 30), Vector2(134, 72), c, 6.0)
		"burg":
			kulisse.draw_rect(Rect2(-165, 78, 330, 16), c)
			for q in [[-150.0, 38.0, -34.0], [118.0, 40.0, -18.0]]:
				kulisse.draw_rect(Rect2(q[0], q[2] + 34, q[1], 12), c)
				kulisse.draw_rect(Rect2(q[0], q[2] + 62, q[1], 50 - q[2]), c)
				kulisse.draw_rect(Rect2(q[0], q[2] + 44, q[1] * 0.36, 20), c)
				kulisse.draw_rect(Rect2(q[0] + q[1] * 0.64, q[2] + 44, q[1] * 0.36, 20), c)
				for i in 3:
					kulisse.draw_rect(Rect2(q[0] - 3 + i * (q[1] + 6) / 2.6, q[2] + 22, 10, 14), c)
			kulisse.draw_rect(Rect2(-112, 52, 26, 30), c)
			kulisse.draw_rect(Rect2(92, 56, 26, 26), c)
			for i in 3:   # Fledermäuse
				var m := Vector2(fposmod(t * 16.0 + i * 110.0, 340.0) - 170.0, -58.0 + i * 13.0 + sin(t * 2.0 + i) * 6.0)
				var fl := sin(t * 12.0 + i) * 6.0
				kulisse.draw_colored_polygon(PackedVector2Array([m + Vector2(-13, -fl), m + Vector2(0, -3), m + Vector2(13, -fl), m + Vector2(0, 5)]), c)
		"buehne":   # Rockbühne: Boxentürme, die mitwummern, und Scheinwerfer
			kulisse.draw_rect(Rect2(-165, 80, 330, 14), c)
			for x in [-138.0, 138.0]:
				kulisse.draw_rect(Rect2(x - 22, 32, 44, 50), c)
				kulisse.draw_rect(Rect2(x - 20, -14, 40, 43), c)
				for y in [8.0, 57.0]:
					kulisse.draw_arc(Vector2(x, y), 13.0 + absf(sin(t * 6.0)) * 3.0, 0.0, TAU, 20, Color(0, 0, 0), 2.5)
				kulisse.draw_line(Vector2(x * 1.16, 82), Vector2(x * 1.16, -80), c, 4.0)
			kulisse.draw_line(Vector2(-160, -76), Vector2(160, -76), c, 5.0)
			for i in 5:
				var o := Vector2(-104 + i * 52, -72)
				var w := sin(t * 1.4 + i) * 0.5
				kulisse.draw_line(o, o + Vector2(sin(w), cos(w)) * 13.0, c, 9.0)
	if eff == "regen":
		for i in 34:
			var o := Vector2(fposmod(i * 61.0 - t * 40.0, 340.0) - 170.0, fposmod(i * 37.0 + t * 260.0, 200.0) - 100.0)
			kulisse.draw_line(o, o + Vector2(-2.5, 11.0), c, 1.8)


## Überraschungen: das halbe Bild ist gespielt, da passiert etwas
func _ueberraschung(delta: float) -> void:
	if eff == "":
		return
	eff_t += delta
	var dauer: float = {"donner": 1.3, "umfall": 3.0, "dunkel": 2.4, "riese": 3.2, "regen": 5.0}.get(eff, 1.0)
	var u := clampf(eff_t / dauer, 0.0, 1.0)
	kulisse.transform = Transform2D.IDENTITY
	match eff:
		"donner":
			stoff.set_shader_parameter("flacker", 1.7 if fmod(eff_t, 0.21) < 0.08 else 0.35)
			kulisse.position = Vector2(randf_range(-4, 4), randf_range(-3, 3)) * (1.0 - u)
		"umfall":   # kippt langsam, liegt kurz und klappt wieder hoch
			var w := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.62, 0.92, u))
			kulisse.transform = Transform2D(w * w * 1.35, Vector2(165, 90)) * Transform2D(0.0, Vector2(-165, -90))
		"dunkel":
			stoff.set_shader_parameter("an", hell * (1.0 if u < 0.12 and fmod(eff_t, 0.1) < 0.05 or u > 0.88 else 0.0))
		"riese":
			var g := 1.0 + 0.62 * smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.8, 1.0, u)) * (1.0 + 0.04 * sin(eff_t * 22.0))
			kulisse.transform = Transform2D(0.0, Vector2(g, g), 0.0, Vector2(0, 90.0 * (1.0 - g)))
	if u >= 1.0:
		eff = ""
		kulisse.transform = Transform2D.IDENTITY


func _ueberraschen(art: String, ruf: String) -> void:
	eff = art
	eff_t = 0.0
	var laut: Array = {"donner": ["donner", -4.0, 1.0], "umfall": ["creak", 0.0, 0.7], "dunkel": ["klack", 0.0, 0.7], "riese": ["boing", -2.0, 0.6], "regen": ["platsch", -6.0, 1.2]}.get(art, [])
	if not laut.is_empty():
		main.play_sfx(laut[0], node.global_position, laut[1], laut[2])
	for l in leute:
		l.hopst = 1.0
	get_tree().create_timer(0.5).timeout.connect(func(): _sagt(1 + randi() % 2, tr(ruf), 3.2))
	if art in ["umfall", "dunkel"]:
		get_tree().create_timer(2.0).timeout.connect(func(): pino_sagt(tr("Das war so geplant!" if art == "umfall" else "Keine Angst! Das gehört dazu. Glaube ich."), 3.5))


## Alle werfen Blumen auf die Bühne. Und ab und zu eine Socke
func _werfen(n: int) -> void:
	for i in n:
		if wuerfe.size() >= WURF_MAX:
			(wuerfe.pop_front()[0] as Node3D).queue_free()
		var von: Vector3 = (SITZ[randi() % SITZ.size()] as Vector3) + Vector3(0, 1.3, 0)
		var blume := randf() < 0.75
		var m: MeshInstance3D = fk.teil(node, "fest215" if blume else "haus215", "HzStrauss" if blume else "Socke", von, randf() * TAU, 0.9 if blume else 0.7)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wuerfe.append([m, von, Vector3(randf_range(-2.4, 2.4), 0.1, randf_range(-0.7, 0.4)), -randf() * 0.7])


func _wuerfe(delta: float) -> void:
	for w in wuerfe:
		if w[3] >= 1.0:
			continue
		w[3] = minf(1.0, w[3] + delta * 1.15)
		var u: float = maxf(0.0, w[3])
		var m: Node3D = w[0]
		m.position = (w[1] as Vector3).lerp(w[2], u) + Vector3(0, sin(u * PI) * 1.4, 0)
		m.rotation.x = u * 7.5 if u < 1.0 else PI * 0.5
		if w[3] >= 1.0:
			main.play_sfx("stoff", m.global_position, -14.0, 1.6)


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null:
		return
	aus_t = maxf(0.0, aus_t - delta)
	if host():
		_host(delta)
	if spiele:
		_ich(delta)
	if headless or main.local_player == null:
		return
	var nah: bool = spiele or fk.nah(node, SICHT)
	if bild:
		bild.render_target_update_mode = SubViewport.UPDATE_ALWAYS if nah and hell > 0.02 else SubViewport.UPDATE_DISABLED
	if not nah:
		_leute_weg()
		for w in wuerfe:
			w[0].queue_free()
		wuerfe = []
		licht.visible = false
		return
	if bild == null:
		_bild_bauen()
	takt += delta
	_licht(delta)
	_ueberraschung(delta)
	_wuerfe(delta)
	_haende(delta)
	_leute(delta)
	_pino(delta)
	if redner >= 0:
		rede_t -= delta
		if rede_t <= 0.0 or redner >= leute.size():
			for l in leute:
				l.blase.visible = false
			redner = -1


## Lampe, Vorhang und Kulisse
func _licht(delta: float) -> void:
	var an: bool = jemand() or abend()
	hell = move_toward(hell, float(an), delta * 1.5)
	var fl := 0.97 + 0.02 * sin(takt * 7.0) + 0.012 * sin(takt * 17.3)
	stoff.set_shader_parameter("an", hell)
	stoff.set_shader_parameter("flacker", fl)
	stoff.set_shader_parameter("weich", Vector3(_weich(hand[0].g), _weich(hand[1].g), 0.004))
	licht.visible = hell > 0.02
	licht.light_energy = 1.1 * hell * fl * (0.35 if main.day_time > 0.25 and main.day_time < 0.7 else 1.0)
	var art := "wald" if not jemand() else ""
	if st.m != "frei":
		art = stueck()[2][int(st.z)][0]
	if art != kulisse_art and (vorhang_ist > 0.9 or st.m == "frei"):
		kulisse_art = art
	var zu := 0.0 if an and Time.get_ticks_msec() > zu_bis and art == kulisse_art else 1.0   # erst auf, wenn das neue Bild hängt
	vorhang_ist = move_toward(vorhang_ist, zu, delta * 1.7)
	var b := lerpf(0.09, 0.985, smoothstep(0.0, 1.0, vorhang_ist))
	for s in 2:
		vorhang[s].scale.x = b * (1.0 if s == 0 else -1.0)
	kulisse.queue_redraw()


## Dicht an der Lampe wird der Schatten groß und weich
static func _weich(g: float) -> float:
	return 0.0035 + maxf(0.0, g - 0.85) * 0.017


func _haende(delta: float) -> void:
	for i in 2:
		var h: Dictionary = hand[i]
		var wer := int(st.p[i])
		if wer != 0:
			h.an = true
			if wer != main._my_id():
				h.x = lerpf(h.x, h.zx, minf(1.0, delta * 12.0))
				h.y = lerpf(h.y, h.zy, minf(1.0, delta * 12.0))
				h.g = lerpf(h.g, h.zg, minf(1.0, delta * 8.0))
				_schlagen(h, delta, i, false)
		else:
			_pinos_hand(i, h, delta)
		h.dreh = move_toward(h.dreh, h.r, delta * 9.0)
		if absf(h.dreh) < 0.12:
			h.dreh = 0.12 * signf(h.r)
		_figur_zeigen(i, takt)


## Direktor Pino spielt mit: abends, wenn keiner da ist, und in Stücken die zweite Rolle für den, der allein spielt
func _pinos_hand(i: int, h: Dictionary, delta: float) -> void:
	var frei: bool = not jemand() and abend() and i == 0
	var rolle: bool = st.m == "stueck" and jemand()
	h.an = (frei or rolle) and vorhang_ist < 0.98
	if not h.an:
		return
	var t: float = main.day_time * TAG_S
	if frei:
		h.f = int(t / 9.0) % REIHE.size()
		h.x = sin(t * 0.35) * 62.0
		h.y = 8.0 + sin(t * 0.7) * 10.0
		h.g = 1.0 + 0.18 * sin(t * 0.23)
		h.r = signf(cos(t * 0.35))
		h.druck = fmod(t, 4.5) > 2.3
	else:
		var nm: String = stueck()[2][int(st.z)][3]
		var ich: Dictionary = hand[1 - i]
		var o := neben(REIHE[int(ich.f)], ich.x * ich.r, ich.g, nm)
		var k := minf(1.0, delta * 6.0)
		h.f = REIHE.find(nm)
		h.x = lerpf(h.x, (o.x + sin(t * 0.5) * 3.0) * ich.r, k)
		h.y = 26.0 + sin(t * 0.9) * 6.0
		h.g = lerpf(h.g, o.y, k)
		h.r = -ich.r
		h.druck = fmod(t, 5.0) > 3.4
	_schlagen(h, delta, i, false)


## Wie weit reicht eine Figur nach hinten und nach vorn (Größe 1, Blick nach rechts)? Arme, die aus dem Bild ragen, sind lang
static var _weite := {}

static func weite(nm: String) -> Vector2:
	if not _weite.has(nm):
		var w := Vector2.ZERO
		for a in [0.0, 0.5, 1.0]:
			var l := lage(nm, a, 0.0)
			for k in l.size():
				for p in FIG.TEILE[nm][k][0]:
					for q in p:
						var x: float = (l[k] * q).x * 0.82
						w = Vector2(minf(w.x, x), maxf(w.y, x))
		_weite[nm] = w
	return _weite[nm]


const RAND := 144.0      # hier beginnt der Vorhang
const LUFT := 9.0
const KLEIN := 0.5       # kleiner spielt Pino nicht

## Pinos Platz im Stück: vor der Nase des Spielers, so groß, wie dort Platz ist. Alles gerechnet, als schaue der Spieler nach rechts. Gibt (x, Größe)
static func neben(ich: String, x: float, g: float, pinos: String) -> Vector2:
	var von := x + weite(ich).y * g + LUFT
	var w := weite(pinos)
	var b := w.y - maxf(w.x, -95.0)      # ein langer Schwanz darf hinter den Vorhang
	var gr := clampf((RAND - von) / b, KLEIN, 0.72)
	return Vector2(von + w.y * gr + maxf(0.0, RAND - von - b * gr) * 0.5, gr)


## So weit darf der Spieler nach vorn, damit Pino noch hinpasst
static func grenze(ich: String, g: float, pinos: String) -> float:
	var w := weite(pinos)
	return RAND - LUFT - weite(ich).y * g - (w.y - maxf(w.x, -95.0)) * KLEIN


func mit_pino() -> bool:
	return st.m == "stueck" and (int(st.p[0]) == 0) != (int(st.p[1]) == 0)


## Gedrückt = Maul, Flügel oder Ohren schlagen im Takt. Losgelassen läuft der Schlag noch zu Ende
func _schlagen(h: Dictionary, delta: float, i: int, ich: bool) -> void:
	var e: Array = FIGUR[REIHE[int(h.f)]]
	if bool(h.get("druck", false)) or h.ph > 0.0:
		if h.ph <= 0.0:
			_laut(i, int(h.f))
			if ich:
				tat.rpc_id(1, int(h.f))
		h.ph += delta * float(e[6])
		if h.ph >= 1.0:
			h.ph = 0.0 if not h.get("druck", false) else 0.0001
			if h.ph > 0.0:
				_laut(i, int(h.f))
				if ich:
					tat.rpc_id(1, int(h.f))
	h.a = sin(clampf(h.ph, 0.0, 1.0) * PI)


func _laut(i: int, f: int) -> void:
	if headless or wand == null or not (spiele or fk.nah(node, 26.0)):
		return
	var e: Array = FIGUR[REIHE[f]]
	main.play_sfx(e[4], wand.global_position, -5.0 if jemand() else -15.0, e[5] * randf_range(0.94, 1.06))
	if not leute.is_empty() and randf() < 0.22 and i == 0:  # jemand lacht
		var l: Dictionary = leute.pick_random()
		if l.sitzt:
			l.hopst = 1.0


# ---------------------------------------------------------------- Meine Hände

func _ich(delta: float) -> void:
	var i := platz(main._my_id())
	var lp = main.local_player
	if i < 0 or lp == null:
		return
	var h: Dictionary = hand[i]
	if main.overlay_kind == "":
		var w := Input.get_vector("left", "right", "forward", "back") if InputMap.has_action("forward") else Vector2.ZERO
		ziel += w * delta * 130.0
	ziel = ziel.clamp(Vector2(-125, -52), Vector2(125, 62))
	if mit_pino():   # jeder hat seine Seite, mit Umdrehen tauschen beide
		h.zg = minf(h.zg, 1.1)
		ziel.x = h.r * clampf(h.r * ziel.x, -125.0, grenze(REIHE[int(h.f)], h.zg, stueck()[2][int(st.z)][3]))
	elif absf(ziel.x - h.x) > 7.0 and absf(ziel.x - float(h.get("merk", h.x))) > 16.0:  # schaut dahin, wohin es geht
		h.r = signf(ziel.x - h.x)
		h["merk"] = ziel.x
	h.x = lerpf(h.x, ziel.x, minf(1.0, delta * 10.0))
	h.y = lerpf(h.y, ziel.y, minf(1.0, delta * 10.0))
	h.g = lerpf(h.g, h.zg, minf(1.0, delta * 7.0))
	h.druck = drueckt and main.overlay_kind == ""
	_schlagen(h, delta, i, true)
	netz_t -= delta
	if netz_t <= 0.0:
		netz_t = 0.08
		haende.rpc(Vector3(h.x, h.y, h.g), int(h.f), h.r > 0.0, h.druck)
	if rat_t > 0.0:
		rat_t -= delta
		if rat_t <= 0.0 and st.m == "frei":
			raten.rpc(int(h.f), randi() % SITZ.size(), randf() < 0.4)
	if tafel:
		tafel.queue_redraw()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func haende(o: Vector3, f: int, rechts: bool, druck_: bool) -> void:
	var i := platz(multiplayer.get_remote_sender_id())
	if i < 0 or not o.is_finite() or f < 0 or f >= REIHE.size():
		return
	var h: Dictionary = hand[i]
	h.zx = clampf(o.x, -130.0, 130.0)
	h.zy = clampf(o.y, -60.0, 70.0)
	h.zg = clampf(o.z, 0.5, 1.7)
	h.f = f
	h.r = 1.0 if rechts else -1.0
	h["druck"] = druck_


func figur_waehlen(n: int) -> void:
	var i := platz(main._my_id())
	if i < 0:
		return
	hand[i].f = posmod(n, REIHE.size())
	hand[i].ph = 0.0
	rat_t = 1.1
	main.play_sfx("wusch", null, -16.0, 1.5)


func weiter(s: int) -> void:
	var i := platz(main._my_id())
	if i >= 0:
		figur_waehlen(int(hand[i].f) + s)


func naeher(s: float) -> void:
	var i := platz(main._my_id())
	if i >= 0:
		hand[i].zg = clampf(hand[i].zg + s * 0.15, 0.7, 1.5)


func umdrehen() -> void:
	var i := platz(main._my_id())
	if i >= 0:
		hand[i].r = -float(hand[i].r)
		if mit_pino():
			ziel.x = -ziel.x
		hand[i]["merk"] = ziel.x


func stueck_los() -> void:
	req_stueck.rpc_id(1)


func aufhoeren() -> void:
	req_weg.rpc_id(1)


func _input(e: InputEvent) -> void:
	if not spiele or headless or main.overlay_kind != "":
		return
	if e is InputEventKey:
		var c: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if c >= KEY_F1 and c <= KEY_F12:
			return
		if e.echo:
			pass
		elif c == KEY_SPACE:
			drueckt = e.pressed
		elif not e.pressed:
			pass
		elif c >= KEY_0 and c <= KEY_9:
			figur_waehlen(9 if c == KEY_0 else c - KEY_1)
		elif c == KEY_Q:
			weiter(-1)
		elif c == KEY_R:
			weiter(1)
		elif c == KEY_F:
			umdrehen()
		elif c == KEY_T:
			stueck_los()
		elif c in [KEY_E, KEY_ESCAPE]:
			aufhoeren()
	elif e is InputEventMouseMotion and not main.mobile:
		ziel += e.relative * 0.32
	elif e is InputEventMouseButton and not main.mobile:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				drueckt = e.pressed
			MOUSE_BUTTON_RIGHT:
				if e.pressed:
					umdrehen()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if e.pressed:
					naeher(1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0)
	elif e is InputEventScreenDrag:
		if main.touch.finger.has(e.index):  # dieser Finger liegt auf einem Knopf
			return
		ziel += e.relative * FELD.x / maxf(1.0, main.ui_root.size.x) * 1.5
	elif e is InputEventJoypadButton:
		match e.button_index:
			JOY_BUTTON_A:
				drueckt = e.pressed
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				if e.pressed:
					weiter(-1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
			JOY_BUTTON_X:
				if e.pressed:
					umdrehen()
			JOY_BUTTON_Y:
				if e.pressed:
					stueck_los()
			JOY_BUTTON_B, JOY_BUTTON_START:
				if e.pressed:
					aufhoeren()
	else:
		return
	get_viewport().set_input_as_handled()


func _anfangen(i: int) -> void:
	var lp = main.local_player
	if lp == null:
		return
	spiele = true
	drueckt = false
	hand[i] = _leer()
	hand[i].f = i
	ziel = Vector2(-45 if i == 0 else 45, 8)
	hand[i].x = ziel.x
	hand[i].r = 1.0 if i == 0 else -1.0
	hand[i]["merk"] = ziel.x
	rat_t = 1.6
	if headless:
		return
	main.open_overlay("")
	war_oben = lp.mob
	if war_oben:
		lp.sicht_oben(false)
	war_ego = lp.first_person
	if war_ego:
		lp.toggle_view()
	lp.global_position = node.global_transform * STEHT[i]
	lp.velocity = Vector3.ZERO
	lp.yaw = node.rotation.y
	lp.pitch = 0.0
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 38.0
		add_child(cam)
		ebene = CanvasLayer.new()
		ebene.layer = 3
		add_child(ebene)
		tafel = Control.new()
		tafel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tafel.draw.connect(_tafel_malen)
		main.im_rand(ebene).add_child(tafel)
		tafel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cam.attributes = lp.cam.attributes
	cam.global_position = node.global_transform * KAMERA
	cam.look_at(node.global_transform * BLICK)
	cam.make_current()
	ebene.visible = true
	main.ui_root.visible = false
	main.play_sfx("ping")


func _aufhoeren() -> void:
	spiele = false
	drueckt = false
	aus_t = 0.4
	if headless:
		return
	main.ui_root.visible = true
	if ebene:
		ebene.visible = false
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	lp.cam.make_current()
	if war_ego and not lp.first_person:
		lp.toggle_view()
	if war_oben:
		lp.sicht_oben(true)


## player.gd: beide Arme vor der Lampe
func arme(p: Node) -> void:
	var i := platz(p.peer_id)
	if i < 0:
		return
	for t in p.tools:
		t.visible = false
	p.sammel.visible = false
	var h: Dictionary = hand[i]
	p.arm_l.rotation = Vector3(2.05 + h.a * 0.3 - h.y * 0.004, 0, 0.35 - h.a * 0.35)
	p.arm_r.rotation = Vector3(2.05 + h.a * 0.3 - h.y * 0.004, 0, -0.35 + h.a * 0.35)


# ---------------------------------------------------------------- Was ich dabei sehe: oben die Aufgabe, unten die zehn Figuren

func _tafel_malen() -> void:
	var c := tafel
	var g := c.size
	var gu: Node = main.guistil
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	var f: Font = main.font_bold
	var brett: StyleBoxFlat = gu.schild(Color(0.15, 0.09, 0.05, 0.86), Color(0.52, 0.34, 0.17), 14, 4)
	var schrift := func(t: String, p: Vector2, gr: int, farbe: Color, breit: float, wie := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		c.draw_string_outline(f, p, t, wie, breit, gr, 6, Color(0.1, 0.05, 0.02))
		c.draw_string(f, p, t, wie, breit, gr, farbe)
	var i := platz(main._my_id())
	if i < 0:
		return
	var a := aufgabe()
	var b := minf(g.x - (330.0 if main.mobile else 80.0), 900.0)
	var r := Rect2((g.x - b) * 0.5, 14, b, 92)
	c.draw_style_box(brett, r)
	var links := 18.0
	if a[1] >= 0:
		c.draw_texture_rect(main.icon_tex("sh_" + REIHE[a[1]]), Rect2(r.position + Vector2(12, 10), Vector2(72, 72)), false)
		links = 98.0
	schrift.call(a[0], r.position + Vector2(links, 26 if a[4] else 32), 17, gold, b - links - 16)
	c.draw_multiline_string_outline(f, r.position + Vector2(links, 50 if a[4] else 58), a[2], HORIZONTAL_ALIGNMENT_LEFT, b - links - 16, 19, 2, 6, Color(0.1, 0.05, 0.02))
	c.draw_multiline_string(f, r.position + Vector2(links, 50 if a[4] else 58), a[2], HORIZONTAL_ALIGNMENT_LEFT, b - links - 16, 19, 2, creme)
	for k in int(a[3].y):   # Punkte: so oft noch
		var m := Vector2(r.end.x - 20 - (int(a[3].y) - 1 - k) * 24, r.position.y + 20)
		c.draw_circle(m, 9.0, Color(0.1, 0.05, 0.02))
		c.draw_circle(m, 7.0, gold if k < int(a[3].x) else Color(0.4, 0.28, 0.16))
	if main.mobile:   # am Handy liegen hier die Knöpfe von touch.gd
		return
	var kn := 74.0
	var x0 := (g.x - kn * REIHE.size()) * 0.5
	c.draw_style_box(brett, Rect2(x0 - 14, g.y - 128, kn * REIHE.size() + 28, 118))
	for k in REIHE.size():
		var o := Vector2(x0 + k * kn + 4, g.y - 120)
		var da: bool = int(hand[i].f) == k
		if da:
			c.draw_circle(o + Vector2(33, 33), 36.0, gold)
		c.draw_texture_rect(main.icon_tex("sh_" + REIHE[k]), Rect2(o, Vector2(66, 66)), false, Color.WHITE if da else Color(0.8, 0.76, 0.7))
		schrift.call(str((k + 1) % 10), o + Vector2(2, 18), 16, gold if da else creme, -1.0)
	schrift.call(tr("Maus: bewegen · Linksklick: %s · Rechtsklick: umdrehen · Mausrad: größer · [T] Stück spielen · [E] aufhören") % tr(FIGUR[REIHE[int(hand[i].f)]][3]), Vector2(x0 - 6, g.y - 24), 15, creme, kn * REIHE.size() + 12, HORIZONTAL_ALIGNMENT_CENTER)


## [Überschrift, Figur oder -1, Text, (geschafft, nötig), zwei Zeilen?]
func aufgabe() -> Array:
	if st.m != "frei":
		var s: Array = stueck()
		var z: Array = s[2][int(st.z)]
		if st.m == "ende":
			return [titel(s), -1, tr(s[1]) + "\n" + tr("Verbeug dich! Beweg deine Figur, dann klatschen sie noch lauter."), Vector2(clampi(int(st.n[0]), 0, 5), 5), true]
		var rolle := 0
		var mein := platz(main._my_id())
		if int(st.p[0]) != 0 and int(st.p[1]) != 0 and mein == 1:
			rolle = 1
		return ["%s · %s" % [titel(s), tr("Bild %d von %d") % [int(st.z) + 1, s[2].size()]], REIHE.find(z[2 + rolle]), satz(z[1], z[2], z[3]) + (" " + tr("Beweg deine Figur!") if int(st.s) < 0 else "") if rolle == 0 else tr("Du spielst die zweite Rolle: Zeig %s und bewege sie mit!") % tr(FIGUR[z[3]][0]), Vector2(int(st.n[rolle]), int(z[4])), true]
	if int(st.w) >= 0:
		return [tr("Ein Wunsch aus dem Publikum"), int(st.w), tr("Zeig %s! Und bewegen nicht vergessen.") % tr(FIGUR[REIHE[int(st.w)]][0]), Vector2(int(st.n[0]), WUNSCH_N), false]
	return [tr("Deine Hände, dein Theater"), -1, tr("Such dir eine Figur aus und lass sie lebendig werden.") if abend() else tr("Tagsüber wird geprobt. Abends kommt das Publikum."), Vector2.ZERO, false]


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	host_t -= delta
	bogen -= delta
	if pause_t > 0.0:
		pause_t -= delta
		if pause_t <= 0.0:
			_szene_weiter()
	if host_t > 0.0:
		return
	host_t = 0.5
	for i in 2:
		if int(st.p[i]) != 0 and main._player(int(st.p[i])) == null:
			_raus(int(st.p[i]))
	if not jemand() or st.m != "frei":
		wunsch_t = WUNSCH_AB
		return
	if int(st.w) < 0 and abend():
		wunsch_t -= 0.5
		if wunsch_t <= 0.0:
			var da := [int(hand[0].f), int(hand[1].f)]
			var l := range(REIHE.size()).filter(func(k): return not k in da)
			_setzen({"w": l.pick_random(), "wv": randi() % SITZ.size(), "n": [0, 0]})


func _setzen(neu: Dictionary) -> void:
	stand.rpc(st.merged(neu, true))


@rpc("any_peer", "call_local", "reliable")
func req_platz() -> void:
	if host():
		req_platz_fuer(main._sender())


func req_platz_fuer(id: int) -> void:
	if platz(id) >= 0 or not fk.steht_bei(id, node, 10.0):
		return
	var i := (st.p as Array).find(0)
	if i < 0:
		main._tell(id, "Vor der Lampe ist gerade kein Platz mehr. Setz dich und schau zu!")
		return
	var p: Array = st.p.duplicate()
	p[i] = id
	_setzen({"p": p})


@rpc("any_peer", "call_local", "reliable")
func req_weg() -> void:
	if host():
		_raus(main._sender())


func _raus(id: int) -> void:
	var i := platz(id)
	if i < 0:
		return
	var p: Array = st.p.duplicate()
	p[i] = 0
	var neu := {"p": p}
	if p == [0, 0]:
		pause_t = 0.0
		neu.merge({"m": "frei", "w": -1, "n": [0, 0], "e": 0})
	elif st.m == "stueck":   # wer übrig bleibt, fängt das Bild neu an, sonst käme es nie zu Ende
		pause_t = 0.0
		neu["n"] = [0, 0]
	_setzen(neu)


## Wer dazukommt, bekommt den Stand (funktionen.gd ruft das für jedes Modul)
func fuer_neue(id: int) -> void:
	stand.rpc_id(id, st)


## Ein Spieler bewegt seine Figur einmal
@rpc("any_peer", "call_local", "reliable")
func tat(f: int) -> void:
	if not host():
		return
	var i := platz(main._sender())
	if i < 0 or f < 0 or f >= REIHE.size() or pause_t > 0.0 and st.m != "ende":
		return
	var n: Array = st.n.duplicate()
	if st.m == "ende":   # Verbeugung: noch mehr Applaus, höchstens fünfmal
		if int(n[0]) < 5 and bogen <= 0.0:
			bogen = 1.0
			n[0] = int(n[0]) + 1
			_setzen({"n": n})
			jubel.rpc(-3)
		return
	if st.m == "stueck":
		var z: Array = stueck()[2][int(st.z)]
		var zwei: bool = int(st.p[0]) != 0 and int(st.p[1]) != 0
		var r := 0 if REIHE[f] == z[2] else (1 if zwei and REIHE[f] == z[3] else -1)
		if r < 0 or int(n[r]) >= int(z[4]):
			return
		n[r] = int(n[r]) + 1
		_setzen({"n": n})
		if int(n[0]) >= int(z[4]) and (not zwei or int(n[1]) >= int(z[4])):
			pause_t = 1.6
			jubel.rpc(-1)
	elif st.m == "frei" and int(st.w) == f:
		n[0] = int(n[0]) + 1
		if int(n[0]) < WUNSCH_N:
			_setzen({"n": n})
			return
		var d := daten("schatten")
		d["w"] = int(d.get("w", 0)) + 1
		wunsch_t = 6.0
		_setzen({"w": -1, "n": [0, 0], "e": int(st.e) + 1})
		jubel.rpc(f)
		if int(st.e) == 3:
			_lohn("Drei Wünsche erfüllt! Das Publikum wirft Münzen auf die Bühne: %s Geld.")


@rpc("any_peer", "call_local", "reliable")
func req_stueck() -> void:
	if not host() or st.m != "frei" or platz(main._sender()) < 0:
		return
	var nm: String = main._pname(main._sender())
	var da: Array = daten("schatten").get("st", {}).get(nm, [])
	var s := 0
	for k in STUECKE.size():   # erst die, die er noch nicht kennt
		if not k in da.map(func(x): return int(x)):
			s = k
			break
		s = (int(da[-1]) + 1) % STUECKE.size()
	_setzen({"m": "stueck", "s": s, "z": 0, "n": [0, 0], "w": -1})


## Aus dem Programmheft: k >= 0 ein fertiges Stück, sonst das eigene Nummer i von Spieler nm. Wer noch nicht vor der Lampe steht, geht hin
@rpc("any_peer", "call_local", "reliable")
func req_programm(k: int, nm: String, i: int) -> void:
	if not host() or st.m != "frei" or k >= STUECKE.size():
		return
	var id: int = main._sender()
	var neu := {"m": "stueck", "s": maxi(k, -1), "z": 0, "n": [0, 0], "w": -1}
	if k < 0:
		var l: Array = daten("schatten").get("eigen", {}).get(nm, [])
		if i < 0 or i >= l.size():
			return
		neu["eigen"] = l[i]
	req_platz_fuer(id)
	if platz(id) >= 0:
		_setzen(neu)


## Ein eigenes Stück ins Heft schreiben (i = Platz 0 bis 2). Leer = herausreißen
@rpc("any_peer", "call_local", "reliable")
func req_eigen(i: int, d: Dictionary) -> void:
	var id: int = main._sender()
	if not host() or main._player(id) == null or i < 0 or i >= SK.EIGENE_MAX:
		return
	var alle: Dictionary = daten("schatten").get_or_add("eigen", {})
	var l: Array = alle.get(main._pname(id), []).duplicate()
	var neu := SK.sauber(d, REIHE, passt)
	if neu.is_empty():
		if d.is_empty() and i < l.size():
			l.remove_at(i)
	elif i < l.size():
		l[i] = neu
	else:
		l.append(neu)
	alle[main._pname(id)] = l
	main.sync_prog.rpc(main.prog)
	heft_fx.rpc_id(id)


@rpc("authority", "call_local", "reliable")
func heft_fx() -> void:
	main.overlay_auffrischen()


func fill() -> void:
	heft.fill(self)



func _szene_weiter() -> void:
	if st.m == "ende":
		_setzen({"m": "frei", "w": -1, "n": [0, 0]})
		return
	if st.m != "stueck":
		return
	if int(st.z) + 1 < stueck()[2].size():
		_setzen({"z": int(st.z) + 1, "n": [0, 0]})
		return
	var d := daten("schatten")
	var b: Dictionary = d.get_or_add("st", {})
	for id in st.p:
		if int(id) != 0 and int(st.s) >= 0:
			var nm: String = main._pname(int(id))
			var l: Array = b.get(nm, []).map(func(x): return int(x))
			l.erase(int(st.s))
			b[nm] = l + [int(st.s)]
	pause_t = ENDE_S
	_setzen({"m": "ende", "n": [0, 0]})
	jubel.rpc(-2)
	_lohn("Was für ein Stück! Das Publikum wirft Münzen auf die Bühne: %s Geld.")


## Kleine Nebeneinnahme, je Camp-Tag höchstens zweimal
func _lohn(text: String) -> void:
	var d := daten("schatten")
	if int(d.get("tag", -1)) != tag():
		d["tag"] = tag()
		d["mal"] = 0
	if int(d.mal) >= 2 or not abend():
		return
	d["mal"] = int(d.mal) + 1
	var geld: float = main.zone_value(main.unlocked_zone) * 6.0
	main.money += geld
	for id in st.p:
		if int(id) != 0:
			main._tell(int(id), text % main.fmt(geld))


# ---------------------------------------------------------------- An alle

@rpc("authority", "call_local", "reliable")
func stand(neu: Dictionary) -> void:
	var alt := st
	st = neu
	var ich_: int = main._my_id()
	if platz(ich_) >= 0 and not spiele:
		_anfangen(platz(ich_))
	elif platz(ich_) < 0 and spiele:
		_aufhoeren()
	if headless:
		return
	if st.m != alt.m or int(st.z) != int(alt.z):
		if st.m == "stueck" or alt.m != "frei":
			zu_bis = Time.get_ticks_msec() + 1100
			main.play_sfx("stoff", node.global_position, -4.0, 0.7)
		if st.m == "stueck" and int(st.z) == 0:
			main.play_sfx("glocke", node.global_position, -8.0, 1.4)
			pino_sagt(tr("Ruhe bitte! Wir zeigen: %s") % titel(stueck()), 5.0)
		elif st.m == "ende":
			pino_sagt(tr(stueck()[1]), 6.5)
		elif st.m == "stueck":
			if not spiele:   # wer spielt, liest es oben auf der Tafel
				var z: Array = stueck()[2][int(st.z)]
				pino_sagt(satz(z[1], z[2], z[3]), 7.0)
	elif st.m == "stueck" and fk.nah(node, SICHT) and bild:
		var z: Array = stueck()[2][int(st.z)]
		var halb := ceili(int(z[4]) * 0.5)
		if int(alt.n[0]) < halb and int(st.n[0]) >= halb:
			_ueberraschen(z[5], z[6])
	if int(st.w) >= 0 and int(alt.w) != int(st.w):
		_sagt(int(st.wv), tr("Ich möchte so gern %s sehen!") % tr(FIGUR[REIHE[int(st.w)]][0]), 6.0)
		main.play_sfx("ausruf", node.global_position, -8.0, 1.2)


@rpc("any_peer", "call_local", "reliable")
func raten(f: int, wer: int, falsch: bool) -> void:
	if headless or f < 0 or f >= REIHE.size() or platz(main._sender()) < 0 or redner >= 0 and int(st.w) >= 0:
		return
	var e: Array = FIGUR[REIHE[f]]
	if falsch:
		_sagt(wer, tr(e[2]), 2.6)
		get_tree().create_timer(2.8).timeout.connect(func(): _sagt((wer + 2) % SITZ.size(), tr("Quatsch!") + " " + tr(e[1]), 2.8))
	else:
		_sagt(wer, tr(e[1]), 2.8)


## f >= 0: Wunsch erfüllt. -1: Szene geschafft. -2: Stück zu Ende. -3: Verbeugung
@rpc("authority", "call_local", "reliable")
func jubel(f: int) -> void:
	if headless or not fk.nah(node, SICHT):
		return
	if f <= -2 and not leute.is_empty():
		_werfen(5 if f == -2 else 3)
	for l in leute:
		l.klatscht = 2.2 if f == -1 else 5.0
		if f <= -2 or randf() < 0.5:
			l.hopst = 1.0
	if not leute.is_empty():
		main.play_sfx("applaus", node.global_position, -10.0 if f == -1 else -3.0, randf_range(0.92, 1.12))
		if f != -2:
			_sagt(int(st.wv) if f >= 0 else randi() % SITZ.size(), tr("Bravo!") + " " + tr(FIGUR[REIHE[f]][1]) if f >= 0 else tr((ZUGABE if f == -3 else LACHEN).pick_random()), 3.0)
	else:
		pino_sagt(tr("Bravo! Heute Abend werden sie staunen."), 4.0)
	if f != -1 and f != -3:
		for k in 3:
			main.confetti_at(node.global_transform * Vector3(-2.0 + k * 2.0, 2.2, 0.6))


# ---------------------------------------------------------------- Publikum

func _leute(delta: float) -> void:
	var t: float = (main.day_time - ABEND[0]) * TAG_S
	var ende: float = (ABEND[1] - ABEND[0]) * TAG_S
	if t < 0.0 or t > ende + 12.0:
		_leute_weg()
		return
	if leute.is_empty():
		_leute_bauen()
	for i in leute.size():
		var l: Dictionary = leute[i]
		var weg := _weg(i)
		var lang: float = (weg[0] as Vector3).distance_to(weg[1]) + (weg[1] as Vector3).distance_to(weg[2])
		var s := (t - i * 1.3) * GEH
		if t > ende - 12.0:
			s = (ende - t + i * 0.4) * GEH
		var n: Node3D = l.n
		n.visible = s > 0.0
		if s <= 0.0:
			continue
		l.sitzt = s >= lang
		var p: Vector3 = weg[2]
		var d := Vector3(0, 0, 1)
		if not l.sitzt:
			var l1: float = (weg[0] as Vector3).distance_to(weg[1])
			p = (weg[0] as Vector3).move_toward(weg[1], s) if s < l1 else (weg[1] as Vector3).move_toward(weg[2], s - l1)
			d = ((weg[1] - weg[0]) if s < l1 else (weg[2] - weg[1])).normalized() * (1.0 if t < ende - 12.0 else -1.0)
		var hopp := 0.0
		if l.hopst > 0.0:
			l.hopst = maxf(0.0, l.hopst - delta * 1.1)
			hopp = absf(sin(l.hopst * PI * 3.0)) * 0.14
		l.klatscht = maxf(0.0, l.klatscht - delta)
		var tief: float = BANK_H - float(l.huefte) if l.sitzt else 0.0
		n.position = p + Vector3(0, tief + hopp, 0)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z) + (0.0 if l.sitzt else main.wende), minf(1.0, delta * 8.0))
		var u := takt + i * 1.7
		if l.sitzt:
			l.f.bein_l.rotation.x = 1.45 + 0.06 * sin(u)
			l.f.bein_r.rotation.x = 1.45 - 0.06 * sin(u * 1.2)
			var kl := sin(u * 15.0) * 0.28 if l.klatscht > 0.0 else 0.0
			l.f.arm_l.rotation = Vector3(1.4, 0, 0.5 + kl) if l.klatscht > 0.0 else Vector3(0.55, 0, 0)
			l.f.arm_r.rotation = Vector3(1.4, 0, -0.5 - kl) if l.klatscht > 0.0 else Vector3(0.55, 0, 0)
			l.f.kopf.rotation = Vector3(0.12, clampf(hand[0].x * -0.002, -0.3, 0.3) + sin(u * 0.4) * 0.08, sin(u * 9.0) * 0.08 if l.hopst > 0.0 else 0.0)
		else:
			FIGUREN.schritt([l.f.bein_l, l.f.bein_r], u * 8.0, 0.55)
			l.f.arm_l.rotation = Vector3(-sin(u * 8.0) * 0.4, 0, 0)
			l.f.arm_r.rotation = Vector3(sin(u * 8.0) * 0.4, 0, 0)


## Von der Straße zwischen den Bänken hindurch auf den Platz: außen herum, dann hinter der eigenen Bank entlang
static func _weg(i: int) -> Array:
	var z: Vector3 = SITZ[i]
	var s := signf(z.x)
	var gang := Vector3(0.0 if absf(z.x) < 2.0 else s * 3.75, 0, z.z - 0.62)
	return [Vector3(gang.x, 0, -7.4), gang, z + Vector3(0, 0, -0.04)]


func _leute_bauen() -> void:
	for i in SITZ.size():
		var g: Array = GAST[i]
		var f := FIGUREN.bauen(main, node, g[0], _weg(i)[0], 0.0, g[1], g[2])
		leute.append({"f": f, "n": f.n, "blase": fk.blase(f.n, 2.35 if g[0] == "holz" else 1.7), "sitzt": false, "hopst": 0.0, "klatscht": 0.0, "huefte": (f.bein_l as Node3D).position.y - 0.08})


func _leute_weg() -> void:
	for l in leute:
		l.n.queue_free()
	leute = []


func _sagt(i: int, text: String, sek: float) -> void:
	if i < 0 or i >= leute.size() or not leute[i].sitzt:
		if abend() or not jemand():
			return
		pino_sagt(text, sek)   # am Tag ist nur Pino da
		return
	for l in leute:
		l.blase.visible = false
	if spiele:
		i = 1 + i % 2   # nur die zwei in der Mitte sieht man von hier
	redner = i
	rede_t = sek
	leute[i].blase.text = text
	leute[i].blase.visible = true


## Direktor Pino, ein Tukan mit Hut, steht neben der Bühne
func _pino(delta: float) -> void:
	var u := takt
	var redet := pino_t > 0.0
	pino.k.position.y = absf(sin(u * (7.0 if redet else 1.6))) * 0.05
	pino.kopf.rotation = Vector3(sin(u * 9.0) * 0.12 if redet else 0.0, sin(u * 0.5) * 0.4, 0)
	pino.arm_l.rotation.z = -0.9 - sin(u * 8.0) * 0.4 if redet else -0.05
	pino.arm_r.rotation.z = 0.9 + sin(u * 8.0) * 0.4 if redet else 0.05
	if redet:
		pino_t -= delta
		if pino_t <= 0.0:
			pino_blase.visible = false


func pino_sagt(s: String, sek: float) -> void:
	if pino_blase:
		pino_blase.text = s
		pino_blase.visible = true
		pino_t = sek


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if node == null or spiele or aus_t > 0.0 or not fk.nah(node, 9.0):
		return []
	if st.m == "frei" and fk.schaut(node.global_transform * (PINO_ORT + Vector3(0, 0.9, 0)), 3.4, 0.86):
		return ["programm"]
	for o in [VOR, HINTEN]:
		if fk.schaut(node.global_transform * o, 5.2, 0.8):
			return ["schatten"]
	return []


func prompt(t: Array) -> String:
	if t[0] == "programm":
		return "[E] Pinos Programmheft: Stücke wählen und selbst eins schreiben"
	return "[E] Hände ins Licht halten" if int(st.p[0]) == 0 or int(st.p[1]) == 0 else "Hier spielen schon zwei. Setz dich und schau zu!"


func use(t: Array) -> void:
	if t[0] == "programm":
		fk.oeffnen(self, node.global_transform * PINO_ORT)
		return
	req_platz.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if REIHE.size() != FIG.TEILE.size() or REIHE.size() < 8:
		f.append("schatten: %d Figuren" % REIHE.size())
	for nm in REIHE:
		if not FIG.TEILE.has(nm) or not FIGUR.has(nm) or main.icon_tex("sh_" + nm) == null:
			f.append("schatten: %s fehlt" % nm)
			continue
		if FIGUR[nm][4] != "wuff" and not main.KLANGLISTE.NAMEN.has(FIGUR[nm][4]):
			f.append("schatten: Laut %s" % FIGUR[nm][4])
		for t in FIG.TEILE[nm]:
			for p in t[0] + t[1]:
				if Geometry2D.triangulate_polygon(p).is_empty():
					f.append("schatten: Fläche von %s lässt sich nicht füllen" % nm)
		var gr: PackedVector2Array = FIG.TEILE[nm][0][0][0]
		if gr[0].distance_to(gr[gr.size() / 2]) < 5.0:
			f.append("schatten: %s ist nur ein Punkt" % nm)
		var a := lage(nm, 0.0, 0.0)
		var b := lage(nm, 1.0, 0.0)
		if range(a.size()).filter(func(k): return not a[k].is_equal_approx(b[k])).size() < 2:
			f.append("schatten: %s bewegt sich nicht" % nm)
	for s in STUECKE:
		for z in s[2]:
			if s[2].size() != 6 or z.size() != 7 or not SK.RUF.has(z[5]) or not z[0] in KULISSEN or not z[2] in REIHE or not z[3] in REIHE or z[2] == z[3]:
				f.append("schatten: Szene %s" % [z])
				continue
			for g in [0.7, 1.1]:   # Pino steht nie im Bild des Spielers
				var x1 := grenze(z[2], g, z[3])
				for x in [-125.0, x1]:
					var o := neben(z[2], x, g, z[3])
					if x1 < -100.0 or o.x - weite(z[3]).y * o.y < x + weite(z[2]).y * g + 5.0 or o.x - maxf(weite(z[3]).x, -95.0) * o.y > RAND + 1.0:
						f.append("schatten: %s und %s überdecken sich %s" % [z[2], z[3], o])
	for a in REIHE:   # jede Figur findet im Baukasten Partner
		if REIHE.filter(func(b): return passt(a, b)).size() < 4:
			f.append("schatten: %s hat kaum Partner" % a)
	var bau := {"n": 1, "e": 2, "b": [[4, 2, 0, 1, 2], [7, 11, 9, 0, 4]]}
	var fertig := SK.bauen(SK.sauber(bau, REIHE, passt), REIHE)
	if titel(fertig).contains("%") or fertig[2].size() != 2 or satz(fertig[2][0][1], fertig[2][0][2], fertig[2][0][3]).contains("%") or not SK.sauber({"b": [[99, 0, 0, 1, 0]]}, REIHE, passt).is_empty() or not SK.sauber({"b": [[0, 0, 1, 1, 0]]}, REIHE, passt).is_empty():
		f.append("schatten: Baukasten %s" % [fertig])
	for i in SITZ.size():   # niemand läuft durch eine Bank
		var w := _weg(i)
		for k in 20:
			var p: Vector3 = (w[0] as Vector3).lerp(w[1], k / 19.0)
			if absf(p.x) > 0.15 and absf(p.x) < 3.4 and (absf(p.z + 2.0) < 0.3 or absf(p.z + 4.0) < 0.3):
				f.append("schatten: Zuschauer %d geht durch eine Bank" % i)
				break
	# einmal ganz durchspielen, mit dem Host als Spieler
	var alt := [st.duplicate(true), main.prog.get("schatten", {}).duplicate(true), main.money, main.day_time, main.local_player.global_position]
	main.day_time = 0.8
	main.local_player.global_position = node.global_transform * Vector3(0, 0, -0.6)
	req_platz()
	if platz(1) != 0 or not spiele:
		f.append("schatten: kein Platz an der Lampe %s" % st)
	_setzen({"w": 3, "n": [0, 0]})
	tat(1)
	for i in WUNSCH_N:
		tat(3)
	if int(st.w) != -1 or int(st.e) != 1 or int(main.prog.schatten.w) != int(alt[1].get("w", 0)) + 1:
		f.append("schatten: Wunsch %s" % st)
	main.prog.schatten["st"] = {}
	main.money = 0.0
	req_stueck()
	for z in 6:
		if st.m != "stueck" or int(st.z) != z:
			f.append("schatten: Szene %d %s" % [z, st])
			break
		for k in 9:
			tat(REIHE.find(STUECKE[int(st.s)][2][z][2]))
		pause_t = 0.0
		_szene_weiter()
	if st.m != "ende" or main.prog.schatten.st.get(fk.ich(), []) != [0] or main.money <= 0.0:
		f.append("schatten: Ende %s %s" % [st, main.prog.schatten])
	pause_t = 0.0
	_szene_weiter()
	req_stueck()
	if int(st.s) != 1:
		f.append("schatten: zweites Stück %s" % st)
	st.m = "frei"
	req_eigen(0, bau)
	req_programm(-1, fk.ich(), 0)
	if st.m != "stueck" or int(st.s) != -1 or stueck()[2].size() != 2:
		f.append("schatten: eigenes Stück %s" % st)
	for z in 2:
		for k in 5:
			tat(int(bau.b[z][2]))
		pause_t = 0.0
		_szene_weiter()
	tat(0)
	if st.m != "ende" or int(st.n[0]) != 1:
		f.append("schatten: Verbeugung %s" % st)
	req_weg()
	if spiele or jemand() or st.m != "frei":
		f.append("schatten: geht nicht weg %s" % st)
	pause_t = 0.0
	st = alt[0]
	main.prog["schatten"] = alt[1]
	if alt[1].is_empty():
		main.prog.erase("schatten")
	main.money = alt[2]
	main.day_time = alt[3]
	main.local_player.global_position = alt[4]
	return f


func posen() -> void:
	var warte := func(s: float): await get_tree().create_timer(s).timeout
	main.shot_posen.append(["schatten_aussen", func():
		main.day_time = 0.8
		main._pose(node.global_transform * Vector3(4.5, 0.1, -9.5), node.global_transform * Vector3(0, 2.4, 0), 0.06)
		await warte.call(2.5)])
	main.shot_posen.append(["schatten_tag", func():
		main.day_time = 0.45
		main._pose(node.global_transform * Vector3(0.6, 0.1, -9.5), node.global_transform * Vector3(0, 2.4, 0), 0.06)
		await warte.call(1.5)])
	for k in REIHE.size():
		main.shot_posen.append(["schatten_f%d_%s" % [k, REIHE[k]], func():
			main.day_time = 0.8
			if not spiele:
				main.local_player.global_position = node.global_transform * Vector3(0, 0, -0.6)
				req_platz()
			ziel = Vector2(-10, 6)
			figur_waehlen(k)
			hand[0].zg = 1.15
			drueckt = false
			await warte.call(1.4)
			drueckt = true
			await warte.call(0.45 / float(FIGUR[REIHE[k]][6]))
			hand[0].ph = 0.5
			set_process(false)
			await warte.call(0.3)
			set_process(true)
			drueckt = false])
	for s in [[0, 0], [1, 4], [4, 0], [5, 3], [6, 1], [6, 2], [7, 2]]:
		main.shot_posen.append(["schatten_stueck_%d_%d" % s, func():
			main.day_time = 0.8
			if not spiele:
				main.local_player.global_position = node.global_transform * Vector3(0, 0, -0.6)
				req_platz()
			var z: Array = STUECKE[s[0]][2][s[1]]
			_setzen({"m": "stueck", "s": s[0], "z": s[1], "n": [1, 0], "w": -1})
			figur_waehlen(REIHE.find(z[2]))
			hand[0].r = 1.0
			ziel = Vector2(-48, 14)
			hand[0].zg = 1.0
			await warte.call(3.2)
			_ueberraschen(z[5], z[6])
			await warte.call(1.0)
			drueckt = true
			await warte.call(0.3)
			drueckt = false])
	main.shot_posen.append(["schatten_applaus", func():
		_setzen({"m": "ende", "s": 4, "z": 5, "n": [2, 0]})
		pause_t = 60.0
		_werfen(10)
		await warte.call(2.4)])
	main.shot_posen.append(["schatten_heft", func():
		req_weg()
		await warte.call(0.5)
		heft.reiter = 0
		fk.oeffnen(self)
		await warte.call(0.8)])
	main.shot_posen.append(["schatten_baukasten", func():
		heft.neu(self)
		main._fill_overlay()
		await warte.call(0.5)])
	main.shot_posen.append(["schatten_wunsch", func():
		main.open_overlay("")
		req_platz()
		pause_t = 0.0
		_setzen({"m": "frei", "w": 6, "wv": 2, "n": [1, 0]})
		await warte.call(1.8)])
	main.shot_posen.append(["schatten_hinten", func():
		_setzen({"m": "frei", "w": -1})
		main.ui_root.visible = true
		ebene.visible = false
		main.local_player.cam.make_current()
		cam.global_position = node.global_transform * Vector3(2.2, 2.4, 8.4)
		cam.look_at(node.global_transform * Vector3(-0.4, 1.7, 1.4))
		cam.make_current()
		await warte.call(1.0)])
	main.shot_posen.append(["schatten_weg", func():
		req_weg()
		await warte.call(0.4)])
