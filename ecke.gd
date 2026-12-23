extends "res://spaet_ding.gd"
## Update 160: Grundgerüst für einen geheimen Ort (ecken.gd verteilt, Orte: ecken_baum, ecken_fels, ecken_spur, ecken_wesen).
## z ist hier die Nummer des Platzes (0 bis 49), die Zone steht in zone(). Gemeinsamer Stand: x() (Host schreibt mit merke()).

const EGLB := "res://models/ecken.glb"

var art := ""
var nr := 0                  # der wievielte Ort dieser Art in dieser Welt (für verschiedene Texte)
var wach := false            # muss auch weiterlaufen, wenn niemand in der Nähe ist
var _b: Label3D
var _b_t := 0.0


func zone() -> int:
	return int(sp.ort(z).z)


func x() -> int:
	return int(main.prog.get("eck", {}).get("x", {}).get(str(z), 0))


## Host: Zustand merken (fällt mit in den Spielstand)
func merke(v: int) -> void:
	sp.daten().x[str(z)] = v
	main.sync_prog.rpc(main.prog)


func gefunden() -> bool:
	return sp.stand_von(z) == 2


func teil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return modell(EGLB, mesh, pos, ry, eltern)


func modell(glb: String, mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, mesh)
	if glb == EGLB:
		mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.rotation.y = ry
	mi.visibility_range_end = 220.0
	if mi.mesh.get_aabb().size.length() < 1.6:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 80.0
	(eltern if eltern else node).add_child(mi)
	return mi


## Modell mit genauer Kollision (nur für Felsen und hohle Stämme)
func fest(mesh: String) -> MeshInstance3D:
	var mi := teil(mesh)
	var s: ConcavePolygonShape3D = mi.mesh.create_trimesh_shape()
	s.backface_collision = true
	form(s)
	return mi


func gelenk(pos: Vector3, eltern: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	(eltern if eltern else node).add_child(n)
	return n


## Sprechblase am Ort (nur in der Nähe zu sehen)
func sagen(text: String, wo: Vector3, sek := 3.5) -> void:
	if headless or node == null:
		return
	if _b == null or not is_instance_valid(_b):
		_b = main.funktionen.blase(node, 0.0)
		_b.visibility_range_end = 30.0
	_b.text = text
	_b.position = wo
	_b.visible = true
	_b_t = sek


## ecken.gd ruft das jedes Bild, nur wenn gebaut
func bild(delta: float) -> void:
	uhr += delta
	if _b_t > 0.0:
		_b_t -= delta
		if _b_t <= 0.0 and is_instance_valid(_b):
			_b.visible = false
	nah(delta)


## gerade abgebaut, weil niemand mehr in der Nähe ist
func zeigen_fern() -> void:
	_b = null


func ich() -> Vector3:
	return hier(main.local_player.global_position) if main.local_player else Vector3(0, 0, -99)


## Wunsch an den Host
func will(was: String, i := 0) -> void:
	sp.req.rpc_id(1, z, was, i)


func alle(was: String, daten := []) -> void:
	sp.fx.rpc(z, was, daten)


## Späne in Welt-Koordinaten des Orts
func funken(p: Vector3, c: Color, n := 14) -> void:
	if not headless:
		main.chips(welt(p), c, n)


## nach sek Sekunden, aber nur wenn der Ort dann noch steht
func spaeter(sek: float, f: Callable) -> void:
	await get_tree().create_timer(sek).timeout
	if node != null and is_instance_valid(node):
		f.call()
