extends "res://runde_basis.gd"
## Update 198 (139): Grundgerüst für die 15 neuen Arten geheimer Orte ab Zone 11.
## Arten: ecken_neu1.gd, ecken_neu2.gd, ecken_neu3.gd. Modelle und Bilder: art/ecken198.py. Verteilt werden sie in ecken.gd.

const NGLB := "res://models/ecken198.glb"
const BUNT := [Color(0.95, 0.3, 0.26), Color(1.0, 0.8, 0.25), Color(0.3, 0.62, 0.95), Color(0.66, 0.42, 0.88), Color(0.35, 0.8, 0.45), Color(0.98, 0.55, 0.7)]


func _init() -> void:
	wach = false


func teil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return modell(NGLB, mesh, pos, ry, eltern)


func farbig(mi: MeshInstance3D, c: Color) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.4
	mi.material_override = m
	return mi


## viele gleiche kleine Dinge in einem Zeichen-Aufruf
func schwarm(mesh: Mesh, n: int, m: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 18, 24))
	mi.visibility_range_end = 120.0
	node.add_child(mi)
	return mm


## der Spieler, der dem Ort am nächsten ist (hier in Koordinaten des Orts), sonst weit weg
func naechster() -> Vector3:
	var best := Vector3(0, 0, -99)
	for p in main.players_node.get_children():
		var l := hier(p.global_position)
		if l.length_squared() < best.length_squared():
			best = l
	return best


## kleine Freude für alle, die hinschauen
func bravo(p: Vector3) -> void:
	for c in BUNT:
		funken(p, c, 9)
	ton("applaus", welt(p), -6.0)
