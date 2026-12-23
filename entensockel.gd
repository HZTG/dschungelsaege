extends Node3D
## Steinsockel auf dem Lagerfeuer-Platz (lagerplan "Ente"): steht immer da und erklärt die Enten-Suche. Jede gefundene Gummi-Ente
## sitzt in ihrer Mulde, bei allen 10 kommt die goldene Ente obendrauf. Modell: art/ente.py. Wird von leben.gd gebaut.

const N := 10
const TINTE := Color(0.17, 0.08, 0.02)
var main: Node
var kleine: Array = []
var gold: Node3D
var zahl: Label3D
var hinweis: Label3D


func bauen() -> void:
	name = "EntenSockel"
	position = main.LP.ort("Ente")
	rotation.y = main.LP.dreh("Ente")
	main._part(self, main.glb_mesh("res://models/platz.glb", "EntenSockel"), null, Vector3.ZERO)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.36, 1.06, 1.36)
	cs.shape = bx
	cs.position.y = 0.53
	body.add_child(cs)
	add_child(body)
	var papier := BoxMesh.new()
	papier.size = Vector3(1.02, 0.6, 0.02)
	main._part(self, papier, preload("res://schrift.gd").papier(), Vector3(0, 0.54, -0.595))
	_text("ENTEN-SUCHE", 0.74, 0.135)
	zahl = _text("", 0.555, 0.22)
	hinweis = _text("", 0.345, 0.1)
	var ente: Mesh = main.glb_mesh("res://models/auftraege.glb", "Ente")
	for i in N:  # von vorne nach hinten auffüllen, abwechselnd rechts und links
		var a := ceili(i / 2.0) * (1 if i % 2 else -1) * TAU / N
		var k: MeshInstance3D = main._part(self, ente, null, Vector3(-sin(a) * 0.51, 1.06, -cos(a) * 0.51))
		k.rotation.y = a
		k.scale = Vector3.ONE * 0.27
		kleine.append(k)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.8, 0.25)
	m.metallic = 0.9
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = Color(0.5, 0.35, 0.05)
	gold = main._part(self, ente, m, Vector3(0, 1.28, 0))
	gold.scale = Vector3.ONE * 0.85
	zeigen(0)


func _text(t: String, y: float, h: float) -> Label3D:
	var l := Label3D.new()
	l.set_meta("schrift_frei", true)
	l.set_meta("schrift_bogen", true)
	l.font = load("res://fonts/Fredoka-Bold.ttf")  # die Welt entsteht vor main.font_bold
	l.font_size = 96
	l.pixel_size = h / 96.0
	l.text = t
	l.modulate = TINTE
	l.outline_size = 0
	l.position = Vector3(0, y, -0.61)
	l.rotation.y = PI
	l.double_sided = false
	add_child(l)
	return l


## n = wie viele Enten das Team schon hat
func zeigen(n: int) -> void:
	zahl.text = "%d / %d" % [mini(n, N), N]
	hinweis.text = "Alle 10 gefunden!" if n >= N else "Hör auf das Quaken!"
	for i in N:
		kleine[i].visible = i < n
	gold.visible = n >= N
