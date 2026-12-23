extends "res://ecke.gd"
## Update 171: Grundgerüst für die verborgenen Orte (verborgen.gd verteilt). z = Nummer in verborgen.ORTE.
## Wie ecke.gd, nur mit eigenen Modellen (art/verborgen.py) und eigenem Stand (prog.verb.x).

const VGLB := "res://models/verborgen.glb"


func x() -> int:
	return int(main.prog.get("verb", {}).get("x", {}).get(str(z), 0))


func gefunden() -> bool:
	return sp.entdeckt(z)


func teil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi := modell(VGLB, mesh, pos, ry, eltern)
	mi.material_override = main.zonen.blick_stoff
	return mi


func koerper(mi: MeshInstance3D) -> void:
	var s: ConcavePolygonShape3D = mi.mesh.create_trimesh_shape()
	s.backface_collision = true
	var cs := form(s, mi.position)
	cs.rotation = mi.rotation


## alle, die gerade an diesem Ort sind (Host)
func dabei(r: float) -> Array:
	return main.players_node.get_children().filter(func(p): return p.global_position.distance_to(mitte()) < r)
