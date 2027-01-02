extends RefCounted
## Überarbeitung Zonen: Unterholz je Zone (Farne, Blumen, Pilze, Laub auf dem Boden, Steine, Kristalle ...).
## Jedes Modell ist eine Fläche, alle teilen ein Material: je Block und Modell genau ein Zeichen-Aufruf (vorher 1 bis 4).
## Der Zufall hängt nur vom Block ab, darum sieht jeder Spieler dasselbe. main._plant_chunk ruft block().

const GLB := "res://models/unterholz.glb"  # art/unterholz.py
const GRAS := 0.13      # Stück je Quadratmeter bei Gewicht 1
const FARN := 0.018
const BUSCH := 0.016
const MEHR := 1.7       # alles außer Gras dichter
const CAMP_NAH := 130.0  # ab hier (Mitte des Blocks) zählen Straßen und Bauplätze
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
	10: {"g": [Color(0.66, 0.62, 0.36), Color(0.58, 0.6, 0.34)], "l": [Color(0.5, 0.58, 0.3), Color(0.58, 0.6, 0.34)], "w": [0.8, 0.7, 0.4], "x": [
		["Tuempelchen", 0.008, [Color(1.0, 0.62, 0.8), Color(1.0, 0.94, 0.9), Color(1.0, 0.8, 0.9)], Vector2(1.2, 2.4)],  # nur hier: Seerosen
		["Schilf", 0.024, [Color(0.66, 0.66, 0.36), Color(0.76, 0.7, 0.42)], Vector2(0.8, 1.3)],
		["Breitblatt", 0.012, [Color(0.32, 0.58, 0.36)], Vector2(0.9, 1.7)],
		["Ast", 0.006, [Color(0.42, 0.58, 0.3)], Vector2(0.9, 1.6)],
		["Lupine", 0.006, [Color(0.9, 0.86, 0.5)], Vector2(0.9, 1.2)]]},
	11: {"g": [Color(0.2, 0.56, 0.36), Color(0.28, 0.64, 0.4)], "l": [Color(0.16, 0.54, 0.34), Color(0.26, 0.64, 0.36)], "w": [0.7, 1.6, 1.0], "x": [
		["Kringel", 0.014, [Color(0.66, 0.95, 0.4), Color(0.5, 0.86, 0.5)], Vector2(1.3, 2.3)],  # nur hier: Ringel-Ranken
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
	stoff.shader = main.handy_shader(preload("res://shaders/unterholz.gdshader")) if main.mobile else preload("res://shaders/unterholz.gdshader")


## alle Pflanzen einer Zone: [Modell, Dichte, Farben, Größe, Sichtweite, Wiesen-Faktor]
func tabelle(z: int) -> Array:
	if not _tab.has(z):
		var d: Dictionary = ZONE[z]
		var t := []
		for e in [["Gras", GRAS * d.w[0], d.g.map(main.gras_satt), Vector2(0.8, 1.4)], ["Farn", FARN * d.w[1], d.l, Vector2(0.9, 1.7)], ["Busch", BUSCH * d.w[2], d.l, Vector2(0.8, 1.7)]] + d.x:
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


## Pflanzen eines 40-m-Blocks bauen (main._plant_chunk). Alles, was nur vom Block abhängt, wird einmal vorher geprüft.
func block(key: Vector2i, schritt := 0) -> Array:  # schritt: so viele Mikrosekunden pro Bild, 0 = alles sofort
	var ende := Time.get_ticks_usec() + schritt
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + 555
	var ch: float = main.CHUNK
	var mitte := Vector3((key.x + 0.5) * ch, 0, (key.y + 0.5) * ch)
	var zonen := {}
	var wiese := false
	for ex in [0.0, 0.5, 1.0]:
		for ez in [0.0, 0.5, 1.0]:
			var ecke := Vector3((key.x + ex) * ch, 0, (key.y + ez) * ch)
			zonen[_zone(main._dist_c(ecke))] = true
			wiese = wiese or main._meadow(ecke)
	var staemme := {}  # 4-m-Feld -> Bäume dieses Blocks
	for i in main.chunk_trees.get(key, PackedInt32Array()):
		var f := Vector2i((main.t_pos[i] / 4.0).floor())
		if not staemme.has(f):
			staemme[f] = []
		staemme[f].append(i)
	var camp: bool = main._eucl_c(mitte) < CAMP_NAH
	var kreise := _kreise(key, mitte, zonen)
	var pfade := []
	if not camp:
		var r: float = main._eucl_c(mitte)
		for k in main.TRAILS:
			if absf(wrapf(atan2(mitte.z - main.CENTER.z, mitte.x - main.CENTER.x) - main.trail_angle(k, r), -PI, PI)) * r < 50.0:
				pfade.append(k)
	var teile := {}  # Modell -> [[Transform], [Farbe], Sichtweite]
	for z in zonen:
		for e in tabelle(z):
			var modell: String = "Busch" if e[0] == "Saum" else e[0]
			var platt: bool = e[0] == "Gras" or e[0] == "Streu"
			var mal: float = e[5] if wiese else 1.0
			for k in int(ch * ch * float(e[1]) * mal) + 1:
				if schritt > 0 and Time.get_ticks_usec() > ende:
					await main.get_tree().process_frame
					if not is_instance_valid(main) or not main.is_inside_tree():  # inzwischen zurück ins Menü
						return []
					ende = Time.get_ticks_usec() + schritt
				var pos := Vector3((key.x + rng.randf()) * ch, 0, (key.y + rng.randf()) * ch)
				var sc := rng.randf_range(e[3].x, e[3].y)
				var dreh := rng.randf() * TAU
				var hoch := rng.randf_range(0.85, 1.2)
				var fi := rng.randi() % int(e[2].size())
				var dunkel := rng.randf() * 0.14
				if rng.randf() * mal > 1.0 and not main._meadow(pos):  # Wiese: mehr Blumen und Gras
					continue
				if zonen.size() > 1 and _zone(main._dist_c(pos)) != z:
					continue
				if not platt and _im_stamm(pos, sc * 0.4, staemme):
					continue
				if (camp and not _frei_camp(pos, e)) or _auf_pfad(pos, pfade, 1.6 if platt else 2.1) or _im_kreis(pos, kreise):
					continue
				var c: Color = e[2][fi].darkened(dunkel)
				c.a = 1.0 if modell in LEUCHT else 0.0
				if not teile.has(modell):
					teile[modell] = [[], [], e[4]]
				teile[modell][0].append(Transform3D(Basis(Vector3.UP, dreh) * Basis.from_scale(Vector3(sc, sc * hoch, sc)), pos))
				teile[modell][1].append(c)
	var out := []
	for modell in teile:
		if schritt > 0 and Time.get_ticks_usec() > ende:
			await main.get_tree().process_frame
			if not is_instance_valid(main) or not main.is_inside_tree():  # inzwischen zurück ins Menü
				return []
			ende = Time.get_ticks_usec() + schritt
		var t: Array = teile[modell]
		var mi := feld(main.glb_mesh(GLB, modell), t[0], t[1], t[2])
		mi.set_meta("form", modell)  # handytempo.gd tauscht sie weiter hinten gegen modell + "Weit"
		main.plants_root.add_child(mi)
		out.append(mi)
	return out


## Sind die Landmarken rund um den Block schon bekannt? Rechnet je Aufruf höchstens 2,5 ms daran (sonst ruckelt es)
func bereit(key: Vector2i) -> bool:
	var ende := Time.get_ticks_usec() + 2500
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var k := key + Vector2i(dx, dz)
			if not main.zonen.kennt(k) and not main.zonen.vorrechnen(k, ende):  # im nächsten Bild weiter (main._block_bauen fragt jedes Bild)
				return false
	return true


## Update 223: Steht ein Ort heute nicht da (fundplan.gd), wächst auf seinem Platz Unterholz wie ringsum. Kommt er, während die Büsche
## schon stehen, pflanzt er sie mit platz_da neu
var leer_ := {}                # Mitte -> Radius²


func platz_da(p: Vector3, r: float) -> void:
	var __a := Time.get_ticks_usec()
	_x_platz_da(p, r)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  unterholz.platz_da"] = int(main.mt_log.get("  unterholz.platz_da", 0)) + __k


func _x_platz_da(p: Vector3, r: float) -> void:
	if leer_.erase(p):
		main.funktionen.pflanzen_neu(p, r)


## Plätze, die frei bleiben und diesen Block berühren: [Mitte, Radius²]
func _kreise(key: Vector2i, mitte: Vector3, zonen: Dictionary) -> Array:
	var alle := [[main.GEHEIM_POS, 5.5], [main.FAB_POS, main.FAB_HALF + 1.5], [main.feste.FEST, 15.0]]
	for z in zonen:
		if z >= 2:
			alle.append([main.lichtung_pos(z), 6.0])
		if main.funktionen and z < main.funktionen.zonenleute.LEUTE.size():  # vv-mitte: kein Busch vor der Figur am Weg
			var o: Dictionary = main.funktionen.zonenleute.ort(z)
			alle.append_array([[o.p, 1.6], [o.p + Basis(Vector3.UP, o.ry) * Vector3(0, 0, -2.4), 1.8]])
			if main.funktionen.zonenleute.FREUNDE.has(z):  # Runde 207: kein Fels auf den Suchplätzen der alten Freunde
				alle.append_array(main.funktionen.zonenleute.freund_orte(z).map(func(p): return [p, 2.2]))
		if main.draussen and z >= main.draussen.posten.AB_ZONE:
			alle.append([main.draussen.posten.spot(z).pos, main.draussen.posten.FREI_R])
	if main.draussen:  # Update 149
		var leer: Array = main.draussen.ecken.leere() + main.draussen.verborgen.leere()
		for k in main.draussen.spaet.kreise():
			if not k[0] in leer:
				alle.append(k)
			elif main._flat(k[0]).distance_to(mitte) < float(k[1]) + 29.0:
				leer_[k[0]] = float(k[1]) * float(k[1])
		alle.append_array(main.draussen.bahn.nahe(mitte, 29.0))
	var mu: Node = main.funktionen.musikanten if main.funktionen else null
	if mu:
		for z in mu.orte():
			alle.append([mu.pos(int(z)), 2.65])
	if main.funktionen:  # Update 168: Witze-Baum, Spiegel-Teich, Flaschen-Bach
		for m in main.funktionen.module:
			if m.get("wild") and m.node and m.node.visible:
				if m.has_method("liegt_heute") and not m.liegt_heute():
					if main._flat(m.node.position).distance_to(mitte) < m.radius + 29.0:
						leer_[m.node.position] = (m.radius + 1.8) * (m.radius + 1.8)
					continue
				alle.append([m.node.position, m.radius + 1.8])
	for dx in range(-1, 2):  # Landmarken und Blickfänge
		for dz in range(-1, 2):
			var so: Array = main.zonen.site(key + Vector2i(dx, dz))
			if not so.is_empty():
				alle.append_array(so[3])
	return alle.filter(func(o): return main._flat(o[0]).distance_to(mitte) < float(o[1]) + 29.0).map(func(o): return [main._flat(o[0]), float(o[1]) * float(o[1])])


func _im_kreis(p: Vector3, kreise: Array) -> bool:
	for o in kreise:
		if p.distance_squared_to(o[0]) < o[1]:
			return true
	return false


func _auf_pfad(p: Vector3, pfade: Array, w: float) -> bool:
	if pfade.is_empty():
		return false
	var r: float = main._eucl_c(p)
	var a := atan2(p.z - main.CENTER.z, p.x - main.CENTER.x)
	for k in pfade:
		var steig: float = r * (main.trail_angle(k, r + 0.5) - main.trail_angle(k, r - 0.5))  # weit draußen laufen die Pfade schräg: quer messen (wegfrei.gd)
		if absf(wrapf(a - main.trail_angle(k, r), -PI, PI)) * r < w * sqrt(1.0 + steig * steig):
			return true
	return false


func _im_stamm(pos: Vector3, r: float, staemme: Dictionary) -> bool:
	var q := Vector2(pos.x, pos.z)
	var f := Vector2i((q / 4.0).floor())
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i in staemme.get(f + Vector2i(dx, dz), []):
				if q.distance_to(main.t_pos[i]) < r + main.tree_r(i) * 1.15:
					return true
	return false


## nur rund ums Camp: Straßen, Bauplätze, Figuren
func _frei_camp(pos: Vector3, e: Array) -> bool:
	var dc: float = main._dist_c(pos)
	if dc < main.ZR[0] + 1.0 and (e[4] > 60.0 or not main.lplan.gruen(pos)):  # im Camp nur Gras auf den Grünflächen
		return false
	if e[0] == "Saum" and dc > main.ZR[0] + main.EDGE_BAND:
		return false
	return not ((absf(pos.z - main.CENTER.z) < 2.4 and absf(pos.x) < 82.0) or main._on_trail(pos, 1.6 if e[0] == "Gras" else 2.1) or main.lplan.flaeche(pos, "", 1.0) != "" \
		or (main.draussen and main.draussen.frei_halten(pos) and not leer_.keys().any(func(o): return main._flat(o).distance_squared_to(pos) < leer_[o])) or (main.funktionen and main.funktionen.frei_halten(pos)))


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
