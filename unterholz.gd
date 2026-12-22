extends RefCounted
## Überarbeitung Zonen: Unterholz je Zone (Farne, Blumen, Pilze, Laub auf dem Boden, Steine, Kristalle ...).
## Jedes Modell ist eine Fläche, alle teilen ein Material: je Block und Modell genau ein Zeichen-Aufruf (vorher 1 bis 4).
## Der Zufall hängt nur vom Block ab, darum sieht jeder Spieler dasselbe. main._plant_chunk ruft block().

const GLB := "res://models/unterholz.glb"  # art/unterholz.py
const GRAS := 0.13      # Stück je Quadratmeter bei Gewicht 1
const FARN := 0.018
const BUSCH := 0.016
const MEHR := 1.7       # alles außer Gras dichter
const SICHT := 80.0
const SICHT_GRAS := 55.0
const LEUCHT := ["Leuchtpilz", "Glutfels", "Sternblume", "Kristall"]
## Blüten dürfen auf Wiesen viel dichter stehen
const WIESE := {"Gras": 2.0, "Margerite": 4.0, "Mohn": 4.0, "Lupine": 4.0, "Orchidee": 2.0}

## je Zone: g = Grasfarben, l = Farben für Farn und Busch, w = Gewichte [Gras, Farn, Busch], x = [Modell, Dichte, Farben, Größe von/bis]
const ZONE := {
	1: {"g": [Color(0.55, 0.72, 0.26), Color(0.68, 0.76, 0.34)], "l": [Color(0.42, 0.66, 0.26), Color(0.5, 0.72, 0.3)], "w": [1.0, 0.6, 1.0], "x": [
		["Schoesslinge", 0.012, [Color(0.56, 0.76, 0.32), Color(0.66, 0.8, 0.38)], Vector2(0.8, 1.4)],
		["Margerite", 0.008, [Color(1, 0.98, 0.92), Color(1.0, 0.85, 0.35)], Vector2(0.8, 1.1)],
		["Fels", 0.002, [Color(0.5, 0.62, 0.32)], Vector2(0.6, 1.4)]]},
	2: {"g": [Color(0.38, 0.56, 0.32), Color(0.46, 0.6, 0.34)], "l": [Color(0.26, 0.5, 0.32), Color(0.34, 0.56, 0.32)], "w": [0.7, 1.3, 0.6], "x": [
		["Streu", 0.03, [Color(0.66, 0.44, 0.26), Color(0.56, 0.38, 0.24)], Vector2(0.8, 1.5)],
		["Pilz", 0.006, [Color(0.86, 0.24, 0.16), Color(0.78, 0.48, 0.26)], Vector2(0.9, 1.6)],
		["Ast", 0.004, [Color(0.42, 0.56, 0.28)], Vector2(0.8, 1.4)],
		["Fels", 0.003, [Color(0.4, 0.55, 0.3)], Vector2(0.7, 1.8)]]},
	3: {"g": [Color(0.3, 0.6, 0.26), Color(0.4, 0.68, 0.3)], "l": [Color(0.3, 0.64, 0.24), Color(0.46, 0.74, 0.3), Color(0.24, 0.54, 0.28)], "w": [0.8, 3.2, 0.4], "x": [
		["Breitblatt", 0.014, [Color(0.28, 0.6, 0.3), Color(0.36, 0.66, 0.34)], Vector2(0.9, 1.5)],
		["Fels", 0.006, [Color(0.36, 0.62, 0.24)], Vector2(0.7, 2.0)],
		["Pilz", 0.004, [Color(0.92, 0.7, 0.36)], Vector2(0.8, 1.4)]]},
	4: {"g": [Color(0.44, 0.64, 0.28), Color(0.54, 0.66, 0.3)], "l": [Color(0.32, 0.6, 0.28), Color(0.42, 0.66, 0.28)], "w": [1.0, 0.7, 1.0], "x": [
		["Breitblatt", 0.02, [Color(0.24, 0.54, 0.26), Color(0.36, 0.62, 0.28)], Vector2(0.9, 1.6)],
		["Mohn", 0.008, [Color(1.0, 0.74, 0.3), Color(0.96, 0.96, 0.9)], Vector2(0.9, 1.2)],
		["Streu", 0.018, [Color(0.68, 0.58, 0.3)], Vector2(0.8, 1.4)],
		["Fels", 0.003, [Color(0.46, 0.6, 0.3)], Vector2(0.6, 1.6)]]},
	5: {"g": [Color(0.58, 0.74, 0.24), Color(0.7, 0.78, 0.3)], "l": [Color(0.5, 0.76, 0.24), Color(0.62, 0.82, 0.3)], "w": [1.0, 0.8, 0.5], "x": [
		["Breitblatt", 0.034, [Color(0.44, 0.74, 0.22), Color(0.58, 0.8, 0.28)], Vector2(1.2, 2.2)],
		["Margerite", 0.008, [Color(1.0, 0.84, 0.3), Color(1.0, 0.66, 0.3)], Vector2(0.9, 1.2)],
		["Streu", 0.016, [Color(0.84, 0.74, 0.3)], Vector2(0.9, 1.5)]]},
	6: {"g": [Color(0.68, 0.66, 0.3), Color(0.76, 0.68, 0.36)], "l": [Color(0.54, 0.62, 0.26), Color(0.62, 0.64, 0.3)], "w": [1.2, 0.3, 0.9], "x": [
		["Streu", 0.03, [Color(0.8, 0.5, 0.24), Color(0.7, 0.4, 0.22)], Vector2(0.9, 1.5)],
		["Mohn", 0.01, [Color(0.94, 0.32, 0.2), Color(1.0, 0.56, 0.24)], Vector2(0.9, 1.2)],
		["Fels", 0.004, [Color(0.68, 0.6, 0.34)], Vector2(0.6, 1.7)]]},
	7: {"g": [Color(0.46, 0.62, 0.5), Color(0.54, 0.66, 0.52)], "l": [Color(0.4, 0.6, 0.48), Color(0.5, 0.68, 0.54)], "w": [0.8, 1.8, 0.7], "x": [
		["Lupine", 0.01, [Color(0.62, 0.64, 0.95), Color(0.8, 0.76, 0.96)], Vector2(0.9, 1.4)],
		["Ast", 0.006, [Color(0.46, 0.64, 0.4)], Vector2(0.9, 1.6)],
		["Pilz", 0.004, [Color(0.82, 0.82, 0.9)], Vector2(0.8, 1.4)],
		["Fels", 0.005, [Color(0.46, 0.64, 0.42)], Vector2(0.8, 2.0)]]},
	8: {"g": [Color(0.42, 0.66, 0.34), Color(0.52, 0.7, 0.38)], "l": [Color(0.34, 0.6, 0.36), Color(0.44, 0.66, 0.38)], "w": [0.9, 0.9, 0.7], "x": [
		["Orchidee", 0.03, [Color(0.96, 0.48, 0.76), Color(0.76, 0.46, 0.92), Color(1.0, 0.86, 0.94), Color(1.0, 0.62, 0.5)], Vector2(0.9, 1.6)],
		["Breitblatt", 0.012, [Color(0.3, 0.58, 0.34)], Vector2(0.8, 1.4)],
		["Streu", 0.022, [Color(0.95, 0.62, 0.8), Color(0.9, 0.76, 0.9)], Vector2(0.8, 1.4)],
		["Fels", 0.003, [Color(0.4, 0.62, 0.36)], Vector2(0.7, 1.7)]]},
	9: {"g": [Color(0.54, 0.54, 0.28), Color(0.62, 0.54, 0.3)], "l": [Color(0.32, 0.52, 0.24), Color(0.44, 0.54, 0.26)], "w": [0.7, 1.1, 0.8], "x": [
		["Streu", 0.034, [Color(0.72, 0.34, 0.22), Color(0.6, 0.28, 0.2)], Vector2(0.9, 1.6)],
		["Breitblatt", 0.012, [Color(0.5, 0.24, 0.24), Color(0.3, 0.5, 0.26)], Vector2(0.9, 1.6)],
		["Pilz", 0.004, [Color(0.95, 0.56, 0.24)], Vector2(0.9, 1.6)],
		["Fels", 0.005, [Color(0.5, 0.52, 0.28)], Vector2(0.7, 2.0)]]},
	10: {"g": [Color(0.42, 0.56, 0.34), Color(0.52, 0.6, 0.34)], "l": [Color(0.34, 0.56, 0.32), Color(0.44, 0.62, 0.34)], "w": [0.8, 0.7, 0.4], "x": [
		["Schilf", 0.024, [Color(0.5, 0.62, 0.32), Color(0.62, 0.66, 0.36)], Vector2(0.8, 1.3)],
		["Breitblatt", 0.012, [Color(0.32, 0.58, 0.36)], Vector2(0.9, 1.7)],
		["Ast", 0.006, [Color(0.42, 0.58, 0.3)], Vector2(0.9, 1.6)],
		["Lupine", 0.006, [Color(0.9, 0.86, 0.5)], Vector2(0.9, 1.2)]]},
	11: {"g": [Color(0.3, 0.58, 0.28), Color(0.38, 0.64, 0.3)], "l": [Color(0.24, 0.58, 0.26), Color(0.34, 0.66, 0.28)], "w": [0.7, 1.6, 1.0], "x": [
		["Breitblatt", 0.036, [Color(0.22, 0.56, 0.28), Color(0.32, 0.66, 0.3), Color(0.46, 0.7, 0.3)], Vector2(1.1, 2.1)],
		["Orchidee", 0.008, [Color(1.0, 0.36, 0.3), Color(1.0, 0.7, 0.26)], Vector2(0.9, 1.5)],
		["Ast", 0.005, [Color(0.36, 0.58, 0.26)], Vector2(0.9, 1.7)]]},
	12: {"g": [Color(0.5, 0.58, 0.44), Color(0.58, 0.62, 0.46)], "l": [Color(0.34, 0.5, 0.36), Color(0.42, 0.54, 0.38)], "w": [1.0, 0.5, 0.6], "x": [
		["Fels", 0.013, [Color(0.52, 0.58, 0.4), Color(0.6, 0.6, 0.5)], Vector2(0.7, 2.4)],
		["Lupine", 0.014, [Color(0.6, 0.4, 0.86), Color(0.76, 0.52, 0.9)], Vector2(0.9, 1.4)],
		["Margerite", 0.006, [Color(0.98, 0.97, 0.94)], Vector2(0.8, 1.1)]]},
	13: {"g": [Color(0.5, 0.68, 0.36), Color(0.62, 0.72, 0.4)], "l": [Color(0.38, 0.62, 0.32), Color(0.48, 0.7, 0.34)], "w": [1.0, 1.0, 0.5], "x": [
		["Schoesslinge", 0.02, [Color(0.5, 0.7, 0.34), Color(0.62, 0.76, 0.4)], Vector2(0.9, 1.7)],
		["Fels", 0.008, [Color(0.56, 0.64, 0.42)], Vector2(0.7, 2.2)],
		["Lupine", 0.007, [Color(0.5, 0.66, 0.96), Color(0.9, 0.92, 1.0)], Vector2(0.9, 1.3)]]},
	14: {"g": [Color(0.74, 0.6, 0.28), Color(0.66, 0.62, 0.3)], "l": [Color(0.86, 0.5, 0.2), Color(0.8, 0.64, 0.26)], "w": [0.7, 0.4, 0.9], "x": [
		["Streu", 0.07, [Color(0.92, 0.4, 0.16), Color(0.96, 0.62, 0.2), Color(0.8, 0.26, 0.16), Color(0.94, 0.78, 0.3)], Vector2(0.9, 1.7)],
		["Pilz", 0.007, [Color(0.76, 0.42, 0.24), Color(0.9, 0.7, 0.44)], Vector2(0.9, 1.7)],
		["Ast", 0.005, [Color(0.6, 0.56, 0.3)], Vector2(0.8, 1.5)]]},
	15: {"g": [Color(0.66, 0.66, 0.38), Color(0.54, 0.64, 0.36)], "l": [Color(0.32, 0.58, 0.36), Color(0.42, 0.64, 0.38)], "w": [0.8, 0.6, 0.6], "x": [
		["Schilf", 0.018, [Color(0.64, 0.68, 0.38), Color(0.74, 0.7, 0.44)], Vector2(0.7, 1.2)],
		["Breitblatt", 0.01, [Color(0.3, 0.6, 0.42)], Vector2(0.9, 1.5)],
		["Mohn", 0.007, [Color(1.0, 0.52, 0.46), Color(1.0, 0.88, 0.7)], Vector2(0.9, 1.2)],
		["Fels", 0.004, [Color(0.6, 0.64, 0.42)], Vector2(0.6, 1.6)]]},
	16: {"g": [Color(0.5, 0.34, 0.26), Color(0.6, 0.38, 0.26)], "l": [Color(0.56, 0.3, 0.2), Color(0.7, 0.36, 0.2)], "w": [0.45, 0.35, 0.0], "x": [
		["Glutfels", 0.011, [Color(1.0, 0.62, 0.3)], Vector2(0.7, 1.9)],
		["Dornbusch", 0.014, [Color(1.0, 0.46, 0.14), Color(0.9, 0.3, 0.12)], Vector2(0.9, 1.6)],
		["Streu", 0.02, [Color(0.36, 0.28, 0.26), Color(0.62, 0.3, 0.18)], Vector2(0.9, 1.5)]]},
	17: {"g": [Color(0.62, 0.62, 0.58), Color(0.54, 0.54, 0.5)], "l": [Color(0.52, 0.54, 0.48), Color(0.6, 0.6, 0.54)], "w": [0.6, 0.4, 0.0], "x": [
		["Dornbusch", 0.018, [Color(0.86, 0.85, 0.8)], Vector2(0.9, 1.7)],
		["Ast", 0.008, [Color(0.7, 0.7, 0.66)], Vector2(0.9, 1.8)],
		["Fels", 0.005, [Color(0.74, 0.74, 0.7)], Vector2(0.7, 1.9)],
		["Mohn", 0.004, [Color(0.94, 0.3, 0.24)], Vector2(0.9, 1.2)]]},
	18: {"g": [Color(0.42, 0.62, 0.68), Color(0.52, 0.72, 0.76)], "l": [Color(0.36, 0.6, 0.66), Color(0.46, 0.68, 0.76)], "w": [0.7, 0.7, 0.0], "x": [
		["Kristall", 0.022, [Color(0.55, 0.86, 1.0), Color(0.7, 0.66, 1.0), Color(0.6, 1.0, 0.94)], Vector2(0.7, 1.9)],
		["Fels", 0.005, [Color(0.5, 0.72, 0.8)], Vector2(0.7, 2.0)],
		["Lupine", 0.008, [Color(0.56, 0.86, 0.98)], Vector2(0.9, 1.4)]]},
	19: {"g": [Color(0.34, 0.44, 0.66), Color(0.42, 0.5, 0.74)], "l": [Color(0.32, 0.42, 0.7), Color(0.46, 0.42, 0.78)], "w": [0.8, 1.3, 0.3], "x": [
		["Leuchtpilz", 0.026, [Color(0.56, 0.5, 0.98), Color(0.34, 0.7, 0.98), Color(0.86, 0.5, 0.94)], Vector2(0.8, 2.2)],
		["Fels", 0.003, [Color(0.36, 0.5, 0.68)], Vector2(0.7, 1.8)]]},
	20: {"g": [Color(0.58, 0.74, 0.6), Color(0.68, 0.8, 0.66)], "l": [Color(0.5, 0.72, 0.56), Color(0.62, 0.8, 0.66)], "w": [1.0, 1.7, 0.8], "x": [
		["Margerite", 0.016, [Color(1, 1, 1), Color(0.86, 0.92, 1.0)], Vector2(0.9, 1.3)],
		["Fels", 0.006, [Color(0.52, 0.72, 0.46)], Vector2(0.8, 2.2)],
		["Ast", 0.005, [Color(0.52, 0.72, 0.46)], Vector2(1.0, 1.8)]]},
	21: {"g": [Color(0.5, 0.72, 0.36), Color(0.6, 0.78, 0.42)], "l": [Color(0.44, 0.68, 0.4), Color(0.96, 0.66, 0.78)], "w": [1.0, 0.4, 0.8], "x": [
		["Streu", 0.075, [Color(1.0, 0.74, 0.84), Color(1.0, 0.86, 0.92)], Vector2(0.9, 1.7)],
		["Lupine", 0.01, [Color(0.98, 0.56, 0.74), Color(0.84, 0.66, 0.96)], Vector2(0.9, 1.3)],
		["Margerite", 0.008, [Color(1, 0.98, 0.98)], Vector2(0.8, 1.1)]]},
	22: {"g": [Color(0.82, 0.72, 0.32), Color(0.9, 0.78, 0.38)], "l": [Color(0.84, 0.7, 0.26), Color(0.7, 0.68, 0.28)], "w": [1.2, 0.7, 0.8], "x": [
		["Streu", 0.045, [Color(1.0, 0.82, 0.3), Color(0.95, 0.66, 0.22)], Vector2(0.9, 1.6)],
		["Lupine", 0.014, [Color(1.0, 0.86, 0.34), Color(1.0, 0.95, 0.7)], Vector2(0.9, 1.4)],
		["Fels", 0.004, [Color(0.8, 0.7, 0.34)], Vector2(0.7, 1.9)]]},
	23: {"g": [Color(0.32, 0.4, 0.62), Color(0.38, 0.48, 0.72)], "l": [Color(0.28, 0.38, 0.64), Color(0.36, 0.5, 0.72)], "w": [0.9, 1.0, 0.4], "x": [
		["Sternblume", 0.03, [Color(0.78, 0.86, 1.0), Color(1.0, 0.94, 0.7), Color(0.76, 0.7, 1.0)], Vector2(0.9, 1.6)],
		["Kristall", 0.005, [Color(0.6, 0.72, 1.0)], Vector2(0.6, 1.3)],
		["Fels", 0.004, [Color(0.36, 0.48, 0.66)], Vector2(0.7, 1.9)]]},
	24: {"g": [Color(0.6, 0.8, 0.7), Color(0.7, 0.86, 0.78)], "l": [Color(0.54, 0.76, 0.68), Color(0.7, 0.72, 0.92)], "w": [0.9, 0.7, 0.4], "x": [
		["Kristall", 0.02, [Color(1.0, 0.7, 0.88), Color(0.7, 0.92, 1.0), Color(0.86, 0.76, 1.0), Color(1.0, 0.94, 0.66)], Vector2(0.7, 1.7)],
		["Margerite", 0.012, [Color(1.0, 0.82, 0.92), Color(0.84, 0.92, 1.0), Color(1, 1, 0.86)], Vector2(0.9, 1.3)]]},
	25: {"g": [Color(0.5, 0.4, 0.58), Color(0.58, 0.46, 0.66)], "l": [Color(0.5, 0.36, 0.62), Color(0.4, 0.42, 0.56)], "w": [0.8, 1.3, 0.4], "x": [
		["Leuchtpilz", 0.012, [Color(0.8, 0.46, 1.0), Color(0.5, 0.9, 0.86)], Vector2(0.9, 2.4)],
		["Breitblatt", 0.012, [Color(0.46, 0.3, 0.58), Color(0.36, 0.42, 0.52)], Vector2(1.1, 2.0)],
		["Ast", 0.005, [Color(0.5, 0.52, 0.5)], Vector2(1.0, 1.9)],
		["Fels", 0.005, [Color(0.52, 0.44, 0.6)], Vector2(0.8, 2.3)]]},
}

var main: Node
var stoff: ShaderMaterial
var _tab := {}


func _init(m: Node) -> void:
	main = m
	stoff = ShaderMaterial.new()
	stoff.shader = preload("res://shaders/unterholz.gdshader")


## alle Pflanzen einer Zone: [Modell, Dichte, Farben, Größe, Sichtweite, Wiesen-Faktor]
func tabelle(z: int) -> Array:
	if not _tab.has(z):
		var d: Dictionary = ZONE[z]
		var t := []
		for e in [["Gras", GRAS * d.w[0], d.g, Vector2(0.8, 1.4)], ["Farn", FARN * d.w[1], d.l, Vector2(0.9, 1.7)], ["Busch", BUSCH * d.w[2], d.l, Vector2(0.8, 1.7)]] + d.x:
			if e[1] > 0.0:
				t.append([e[0], e[1] * (1.0 if e[0] == "Gras" else MEHR), e[2], e[3], SICHT_GRAS if e[0] == "Gras" else SICHT, WIESE.get(e[0], 1.0)])
		if z == 1:  # dichter Buschsaum am Camp-Rand (siehe block)
			t.append(["Saum", 0.03, d.l, Vector2(1.2, 2.0), SICHT, 1.0])
		_tab[z] = t
	return _tab[z]


func _zone(dc: float) -> int:
	for z in range(1, main.MAX_ZONE):
		if dc < main.ZR[z]:
			return z
	return main.MAX_ZONE


## Pflanzen eines 40-m-Blocks bauen (main._plant_chunk)
func block(key: Vector2i) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + 555
	var ch: float = main.CHUNK
	var zonen := {}
	for ex in [0.0, 0.5, 1.0]:
		for ez in [0.0, 0.5, 1.0]:
			zonen[_zone(main._dist_c(Vector3((key.x + ex) * ch, 0, (key.y + ez) * ch)))] = true
	var staemme := {}  # 4-m-Feld -> Bäume dieses Blocks
	for i in main.chunk_trees.get(key, PackedInt32Array()):
		var f := Vector2i((main.t_pos[i] / 4.0).floor())
		if not staemme.has(f):
			staemme[f] = []
		staemme[f].append(i)
	var orte := []  # Landmarken bleiben frei
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var so: Array = main.zonen.site(key + Vector2i(dx, dz))
			if not so.is_empty():
				orte.append_array(so[3])
	var teile := {}  # Modell -> [[Transform], [Farbe], Sichtweite]
	for z in zonen:
		for e in tabelle(z):
			var modell: String = "Busch" if e[0] == "Saum" else e[0]
			for k in int(ch * ch * float(e[1]) * float(e[5])) + 1:
				var pos := Vector3((key.x + rng.randf()) * ch, 0, (key.y + rng.randf()) * ch)
				var sc := rng.randf_range(e[3].x, e[3].y)
				var bas := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(sc, sc * rng.randf_range(0.85, 1.2), sc))
				var c: Color = e[2][rng.randi() % e[2].size()].darkened(rng.randf() * 0.14)
				c.a = 1.0 if modell in LEUCHT else 0.0
				var keep := rng.randf()
				if not _frei(pos, z, e, keep) or orte.any(func(o): return pos.distance_squared_to(o[0]) < o[1] * o[1]) or (e[0] != "Gras" and e[0] != "Streu" and _im_stamm(pos, sc * 0.4, staemme)):
					continue
				if not teile.has(modell):
					teile[modell] = [[], [], e[4]]
				teile[modell][0].append(Transform3D(bas, pos))
				teile[modell][1].append(c)
	var out := []
	for modell in teile:
		var t: Array = teile[modell]
		var mi := feld(main.glb_mesh(GLB, modell), t[0], t[1], t[2])
		main.plants_root.add_child(mi)
		out.append(mi)
	return out


func _im_stamm(pos: Vector3, r: float, staemme: Dictionary) -> bool:
	var q := Vector2(pos.x, pos.z)
	var f := Vector2i((q / 4.0).floor())
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i in staemme.get(f + Vector2i(dx, dz), []):
				if q.distance_to(main.t_pos[i]) < r + main.tree_r(i) * 1.15:
					return true
	return false


func _frei(pos: Vector3, z: int, e: Array, keep: float) -> bool:
	if keep * float(e[5]) > 1.0 and not main._meadow(pos):  # Wiese: mehr Blumen und Gras
		return false
	var dc: float = main._dist_c(pos)
	if _zone(dc) != z or dc > main.ZR[main.MAX_ZONE] - 2.0:
		return false
	if dc < main.ZR[0] + 1.0 and (e[4] > 60.0 or not main.lplan.gruen(pos)):  # im Camp nur Gras auf den Grünflächen
		return false
	if e[0] == "Saum" and dc > main.ZR[0] + main.EDGE_BAND:
		return false
	return not (pos.distance_to(main.FAB_POS) < main.FAB_HALF + 1.5 or (absf(pos.z - main.CENTER.z) < 2.4 and absf(pos.x) < 82.0) or pos.distance_to(main.GEHEIM_POS) < 5.5 \
		or main._near_lichtung(pos, 6.0) or main._on_trail(pos, 1.6 if e[0] == "Gras" else 2.1) or pos.distance_to(main.feste.FEST) < 15.0 or main.lplan.flaeche(pos, "", 1.0) != "" \
		or (main.draussen and main.draussen.frei_halten(pos)) or (main.funktionen and main.funktionen.frei_halten(pos)))


## ein MultiMesh aus einem Modell; Farbe steckt in den Zusatz-Daten (a = Leuchten)
func feld(mesh: Mesh, xs: Array, cs: Array, sicht: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true  # ohne eigene Farben liefert der einfache Renderer 0 statt der Vertex-Farbe
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, cs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = sicht
	mi.visibility_range_end_margin = 10.0
	return mi
