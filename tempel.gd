extends RefCounted
## Update 149 Dschungel-Tempel: der Holzfäller-Gott (art/tempel.py). Runde Terrassen, Treppe nach vorn (-Z), oben im offenen
## Mund steht die Truhe. main._build_temple ruft bauen() und bekommt den leuchtenden Schatz zurück (temple_chests).

const GLB := "res://models/tempel.glb"
const RADIEN := [6.0, 4.9, 3.5]   # wie in art/tempel.py, oben kleiner: sonst steht die Kante aus der Treppe
const H := 1.3
const OBEN := 3.0 * H
const TREPPE := [8.7, 3.6]        # Abstand vorn unten und oben
const TREPPE_B := 2.8
const TRUHE := Vector3(0, OBEN + 0.05, -1.1)


static func bauen(main: Node, p: Vector3) -> MeshInstance3D:
	var t := Node3D.new()
	t.name = "Tempel"
	t.position = p
	main.add_child(t)
	_kollision(t)
	for nm in ["TempelGott", "TempelTruhe"]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, nm)
		mi.position = TRUHE if nm == "TempelTruhe" else Vector3.ZERO
		t.add_child(mi)
	var schatz := MeshInstance3D.new()
	schatz.mesh = main.glb_mesh(GLB, "TempelSchatz")
	schatz.position = TRUHE + Vector3(0, 0.67, 0)
	schatz.material_override = main._mat(Color(1, 0.8, 0.2))
	t.add_child(schatz)
	main._glow(schatz, Color(1, 0.6, 0.1), 0.7)
	if DisplayServer.get_name() != "headless":
		var gold := OmniLight3D.new()  # hängt am Schatz: ist er geholt, wird der Mund dunkel
		gold.light_color = Color(1.0, 0.75, 0.35)
		gold.light_energy = 1.6
		gold.omni_range = 4.5
		gold.position = Vector3(0, 0.9, -0.5)
		schatz.add_child(gold)
		var augen := OmniLight3D.new()
		augen.light_color = Color(0.3, 1.0, 0.85)
		augen.light_energy = 1.1
		augen.omni_range = 9.0
		augen.position = Vector3(0, OBEN + 3.4, -4.6)
		t.add_child(augen)
	main._label("TEMPEL\n[E] Schatz", Vector3(0, OBEN + 1.0, -4.4), t, 70)
	return schatz


static func _form(b: StaticBody3D, s: Shape3D, pos: Vector3, rot := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = s
	cs.position = pos
	cs.rotation = rot
	b.add_child(cs)


static func _box(b: StaticBody3D, groesse: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
	var s := BoxShape3D.new()
	s.size = groesse
	_form(b, s, pos, rot)


static func _kugel(b: StaticBody3D, r: float, pos: Vector3) -> void:
	var s := SphereShape3D.new()
	s.radius = r
	_form(b, s, pos)


static func _kollision(t: Node3D) -> void:
	var b := StaticBody3D.new()
	t.add_child(b)
	for k in 3:
		var z := CylinderShape3D.new()
		z.radius = RADIEN[k]
		z.height = H
		_form(b, z, Vector3(0, H * (k + 0.5), 0))
	# Treppe als glatte Rampe: Oberkante von (unten, 0) nach (oben, OBEN)
	var lauf: float = TREPPE[0] - TREPPE[1]
	var w := atan2(OBEN, lauf)
	var lang := sqrt(lauf * lauf + OBEN * OBEN)
	var dick := 0.4
	var mitte := Vector3(0, OBEN * 0.5, -(TREPPE[0] + TREPPE[1]) * 0.5) - Vector3(0, cos(w), -sin(w)) * dick * 0.5
	_box(b, Vector3(TREPPE_B, dick, lang), mitte, Vector3(-w, 0, 0))
	for s in [-1.0, 1.0]:  # Wangen neben der Treppe, Steinköpfe unten
		_box(b, Vector3(0.6, 0.9, lang), mitte + Vector3(s * 1.7, 0.45, 0), Vector3(-w, 0, 0))
		_kugel(b, 1.0, Vector3(s * 3.2, 0.9, -7.4))
		_box(b, Vector3(1.35, 5.6, 3.6), Vector3(s * 2.12, OBEN + 2.8, -0.7))  # Gott: links und rechts vom Mund
	_kugel(b, 0.75, Vector3(-4.3, 0.6, 4.5))
	_box(b, Vector3(5.4, 5.6, 1.9), Vector3(0, OBEN + 2.8, 1.75))      # Rückseite
	_box(b, Vector3(2.9, 3.0, 3.6), Vector3(0, OBEN + 4.0, -0.7))      # über dem Mund
	_box(b, Vector3(1.3, 0.7, 0.9), TRUHE + Vector3(0, 0.35, 0.05))


## Rampe begehbar (Spieler schafft 45°) und Truhe in [E]-Reichweite vom Mund aus
static func selbsttest() -> String:
	var steil := rad_to_deg(atan2(OBEN, TREPPE[0] - TREPPE[1]))
	return "tempel treppe steil %.0f" % steil if steil > 42.0 else ""
