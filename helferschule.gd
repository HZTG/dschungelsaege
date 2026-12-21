extends Node
## Helfer-Ausrüstung. Früher (Update 97) stand hier die Helfer-Schule mit Übungsplatz und Rang-Prüfung.
## Helfer-Plan: es gibt nur noch EINE Stufe, das Helfer-Level 1 bis 10 aus der Arbeit (main.hw_lvl).
## Man sieht das Level am Halstuch: weiß (1-3), grün (4-6), blau (7-9), gold mit Axt auf dem Rücken (10).
## Modelle: art/helferschule.py (Halstuch, Gurt, Rueckenaxt).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/helferschule.glb"
const WEISS := Color(0.95, 0.95, 0.92)
const GRUEN := Color(0.35, 0.7, 0.3)
const BLAU := Color(0.25, 0.5, 0.9)
const GOLD := Color(1.0, 0.8, 0.25)


## Farbe des Halstuchs für ein Level
func tuch(lv: int) -> Color:
	if lv >= 10:
		return GOLD
	if lv >= 7:
		return BLAU
	if lv >= 4:
		return GRUEN
	return WEISS


## Halstuch (Farbe = Level), ab Level 7 Werkzeuggurt, Level 10 goldene Axt auf dem Rücken. Passt sich der Helfer-Größe an.
func ausruesten(v: Dictionary, lv: int) -> void:
	if int(v.get("gear_r", -1)) == lv:
		return
	v.gear_r = lv
	var n: Node3D = v.node
	var alt := n.get_node_or_null("Gear")
	if alt:
		alt.free()
	if headless:
		return
	var body: MeshInstance3D = null
	for c in n.get_children():
		if c is MeshInstance3D and c.name != "arm" and c.name != "karre":
			body = c
			break
	if body == null:
		return
	var bb: AABB = body.get_aabb()
	var rad := minf(bb.size.x, bb.size.z) * 0.5 * 1.08
	var g := Node3D.new()
	g.name = "Gear"
	n.add_child(g)
	var cx := bb.get_center().x
	var cz := bb.get_center().z
	_teil(g, "Halstuch", Vector3(cx, bb.position.y + bb.size.y * 0.6, cz), rad * 0.85, tuch(lv))
	if lv >= 7:
		_teil(g, "Gurt", Vector3(cx, bb.position.y + bb.size.y * 0.34, cz), rad, Color.WHITE)
	if lv >= 10:
		_teil(g, "Rueckenaxt", Vector3(cx, bb.position.y + bb.size.y * 0.5, cz + rad * 0.3), rad * 1.4, Color.WHITE)


func _teil(g: Node3D, name: String, pos: Vector3, rad: float, farbe: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, name)
	mi.position = pos
	mi.scale = Vector3(rad / 0.5, rad / 0.5, rad / 0.5)
	if farbe != Color.WHITE:
		var m := StandardMaterial3D.new()
		m.albedo_color = farbe
		m.roughness = 0.85
		mi.material_override = m
	g.add_child(mi)
