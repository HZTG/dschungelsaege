extends Node
## Update 168: Grundklasse für die Teile von waldneu.gd

const GLB := "res://models/waldneu.glb"
const SICHT := 150.0

var main: Node
var n: Node                  # waldneu.gd
var id := ""
var headless := DisplayServer.get_name() == "headless"


func da() -> bool:
	return n.frei(id)


## alle 0,5 s auf jedem Rechner. da = schon freigegeben
func takt(_da: bool) -> void:
	pass


func bild(_delta: float) -> void:
	pass


## Host: Wunsch eines Spielers
func bitte(_s: int, _was: String, _i: int) -> void:
	pass


func fx(_was: String, _dat: Array) -> void:
	pass


func target() -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func fenster(_ob: Node) -> void:
	pass


func spuerbar() -> Array:
	return []


func selbsttest() -> Array:
	return []


func bilder() -> Array:
	return []


## Eigenes Fach im Spielstand (nur der Host schreibt)
func fach() -> Dictionary:
	if multiplayer.is_server() and typeof(n.daten().get(id)) != TYPE_DICTIONARY:
		n.daten()[id] = {}
	return main.prog.get("wn", {}).get(id, {})


func will(was: String, i := 0) -> void:
	n.req.rpc_id(1, id, was, i)


func alle(was: String, dat := []) -> void:
	n.fx.rpc(id, was, dat)


func ich() -> Vector3:
	return main.local_player.global_position


func bei(s: int, p: Vector3, r: float) -> bool:
	var pl: Node3D = main._player(s)
	return pl != null and main._flat(pl.global_position).distance_to(main._flat(p)) < r


func teil(mesh: String, eltern: Node3D, pos := Vector3.ZERO, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.rotation.y = ry
	mi.visibility_range_end = 230.0
	if mi.mesh.get_aabb().size.length() < 1.6:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 90.0
	eltern.add_child(mi)
	return mi


func form(shape: Shape3D, eltern: Node3D, xf: Transform3D) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	sb.add_child(cs)
	sb.transform = xf
	eltern.add_child(sb)


func rohr(r: float, h: float, eltern: Node3D, unten := Vector3.ZERO) -> void:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	form(c, eltern, Transform3D(Basis(), unten + Vector3(0, h * 0.5, 0)))


func licht(eltern: Node3D, pos: Vector3, c: Color, weit: float, stark: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = stark
	l.omni_range = weit
	l.position = pos
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	eltern.add_child(l)
	return l


func ton(name_: String, p = null, laut := 0.0, hoch := 1.0) -> void:
	if not headless:
		main.play_sfx(name_, p, laut, hoch)


## Knoten an seinem Platz, solange jemand in der Nähe ist
func ort_knoten(alt: Node3D, xf: Transform3D, sichtbar: bool, bauen: Callable) -> Node3D:
	var weit: float = main._flat(ich()).distance_to(main._flat(xf.origin))
	if alt == null and sichtbar and weit < SICHT:
		var k := Node3D.new()
		main.add_child(k)
		k.global_transform = xf
		bauen.call(k)
		return k
	if alt != null and (not sichtbar or weit > SICHT + 30.0):
		alt.queue_free()
		return null
	return alt
