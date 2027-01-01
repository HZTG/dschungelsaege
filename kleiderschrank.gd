extends Node
## Update 86 (Adrian: "das man alles besser findet ... so wie nen kleiderschrank fuer die kleidung outfits"):
## Der Look (Huete, Handschuhe, Tattoos, Gangart, Bart) hat jetzt einen Ort im Camp: den Kleiderschrank.
## [E] oeffnet die Tueren, eine Kamera schaut dich wie ein Spiegel von vorn an, rechts steht das Look-Blatt.
## Jede Aenderung sieht man sofort an der echten Figur. Schliessen: Tueren zu, Kamera zurueck.

var main: Node

const GLB := "res://models/kleiderschrank.glb"  # art/kleiderschrank.py
const LP := preload("res://lagerplan.gd")
const POS := Vector3(LP.PLAN.Kleiderschrank[0], 0, LP.PLAN.Kleiderschrank[1])
const REICH := 2.6

var root: Node3D
var tueren: Array = []  # [Node3D, Richtung]
var cam: Camera3D
var offen := 0.0
var aktiv := false
var raus := Vector3.FORWARD
var vorher := 0                         # so sah man beim Öffnen aus

func bauen() -> void:
	root = Node3D.new()
	root.name = "Kleiderschrank"
	main.add_child(root)
	root.position = POS
	root.rotation.y = LP.dreh("Kleiderschrank")
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, "Schrank")
	root.add_child(mi)
	var sp := MeshInstance3D.new()
	sp.mesh = main.glb_mesh(GLB, "Spiegel")
	root.add_child(sp)
	for k in [["TuerL", -1.0], ["TuerR", 1.0]]:
		var piv := Node3D.new()
		piv.position = main.glb_pos(GLB, k[0])
		root.add_child(piv)
		var t := MeshInstance3D.new()
		t.mesh = main.glb_mesh(GLB, k[0])
		piv.add_child(t)
		tueren.append([piv, k[1]])
	main._box(Vector3(2.1, 2.8, 0.9), Vector3(0, 1.4, 0), Color.WHITE, root).get_child(1).visible = false
	main._label("KLEIDERSCHRANK", Vector3(0, 4.35, 0), root, 44)
	cam = Camera3D.new()
	cam.fov = 50.0
	main.add_child(cam)


func _process(delta: float) -> void:
	if root == null or not main.in_game:
		return
	if aktiv and main.overlay_kind != "look":
		zu_machen()
	offen = move_toward(offen, 1.0 if aktiv else 0.0, delta * 2.2)
	var a := ease(offen, -2.0) * 1.35   # bleiben hinter dem Vorhang (auftritt.gd)
	for t in tueren:
		t[0].rotation.y = -float(t[1]) * a  # Tueren schwingen nach aussen
	if aktiv and main.local_player:
		_spiegel_kamera()


## Kamera vor der Figur, die Figur schaut sie an und steht links im Bild (rechts ist das Fenster-Blatt)
func _spiegel_kamera() -> void:
	var p: Vector3 = main.local_player.global_position
	main.local_player.yaw = atan2(-raus.x, -raus.z)
	cam.global_position = p + raus * 5.2 + Vector3(0, 1.9, 0)
	cam.look_at(p + Vector3(0, 1.3, 0) - raus.cross(Vector3.UP) * 3.0, Vector3.UP)


func target(pos: Vector3) -> Array:
	if root and main._flat(pos).distance_to(main._flat(POS)) < REICH:
		return ["schrank"]
	return []


func prompt(_t: Array) -> String:
	return "[E] Kleiderschrank: Hut, Handschuhe, Tattoo, Gangart, Bart"


func use(_t: Array) -> void:
	aktiv = true
	vorher = hash(main.look.data(main.local_player.player_name))
	main.play_sfx("stoff", null, 0.0, 0.9)
	raus = main._flat(main.local_player.global_position - POS).normalized()
	if raus == Vector3.ZERO:
		raus = -root.global_basis.z
	_spiegel_kamera()
	cam.current = true
	main.local_player.model.visible = true
	main.open_overlay("look")


func zu_machen() -> void:
	aktiv = false
	cam.current = false
	if main.local_player:
		main.local_player.cam.current = true
		main.local_player.model.visible = not main.local_player.first_person
		if hash(main.look.data(main.local_player.player_name)) != vorher:
			main.funktionen.auftritt.los()  # Update 224: umziehen hinter dem Vorhang, dann vor den Spiegel
	main.play_sfx("stoff", null, -2.0, 0.8)
