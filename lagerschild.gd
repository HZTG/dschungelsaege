extends Node
## Update 113 Lager-Ordnung: ein geschnitztes Holzschild am Eingang jedes Viertels (main.LAGER_VIERTEL),
## damit man sieht, wo was hingehört. Steht vom Lagerfeuer aus in Richtung des Viertels, lesbar von der Mitte.

var main: Node
var schilder: Array = []
var platz_t := 0.0
var platziert := false
const PLATZ := AABB(Vector3(-1.6, 0, -0.4), Vector3(3.2, 2.9, 0.8))


func _ready() -> void:
	for v in main.LAGER_VIERTEL:
		schilder.append(_bauen(v))


func _bauen(v: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Viertelschild_" + v
	main.add_child(n)
	var holz := Color(0.45, 0.29, 0.15)
	for x in [-1.25, 1.25]:
		main._box(Vector3(0.22, 2.7, 0.22), Vector3(x, 1.35, 0), holz.darkened(0.2), n)
	main._box(Vector3(3.0, 0.75, 0.14), Vector3(0, 2.2, 0), holz, n, false)
	main._box(Vector3(3.2, 0.12, 0.2), Vector3(0, 2.62, 0), holz.darkened(0.3), n, false)
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = str(main.LAGER_VIERTEL[v].name)
	l.font_size = 30
	l.pixel_size = 0.0055
	l.modulate = Color(0.24, 0.13, 0.05)
	l.outline_size = 0
	l.position = Vector3(0, 2.2, -0.08)
	l.rotation.y = PI
	n.add_child(l)
	var w := deg_to_rad(float(main.LAGER_VIERTEL[v].winkel))
	n.position = main.CENTER + Vector3(cos(w), 0, sin(w)) * 22.0
	return n


## Nach den Stationen und Orten: freien Platz nahe der Richtung des Viertels
func _process(delta: float) -> void:
	if platziert or not main.in_game:
		return
	platz_t += delta
	if platz_t < 15.5:  # nach allen anderen Orten (die letzten suchen bei 14.5 s)
		return
	platziert = true
	for n in schilder:
		main.lager_suche(n, PLATZ, main.CENTER, [19.0, 21.0, 23.0, 25.0, 27.0, 30.0, 33.0])
