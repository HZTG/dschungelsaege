extends Node
## Runde 196 (163): der Schnee-Berg auf den Inseln. Ein Weg mit Laternen windet sich vom Dorf bis hoch zur Seilbahn.
## Unterwegs: gefrorene Wasserfälle, Schneehasen, eine Schneemann-Familie, ein Mammut hinter Eis ([E] klopfen) und oben die Gipfelglocke.
## Weg: r und Höhe je Runde u (0 = Gipfel, T = Fuß), dieselbe Formel wie in art/berg198.py.

const GLB := "res://models/berg198.glb"
const T := 1.6
const HB := 21.38
const R_OBEN := 6.6
const R_UNTEN := 34.6
const BREIT := 1.9
const U_MAMMUT := 1.05
const HASEN := [0.35, 0.72, 1.22]
const WACH_S := 7.0

var main: Node
var headless := false
var node: Node3D
var stoffe: Array = []       # bekommen den gemeinsamen Stoff, sobald es ihn gibt
var hasen: Array = []        # {n, u, ziel}
var mammut: Node3D
var zu: Node3D
var auf: Node3D
var glocke: Node3D
var fahne: Node3D
var wach_bis := 0
var schwung := 0.0
var takt := 0.0


func pfad_lokal(u: float, quer := 0.0) -> Vector3:
	var w := (u - T) * TAU
	var r := R_OBEN + (R_UNTEN - R_OBEN) * u / T + quer
	return Vector3(sin(w) * r, HB * (1.0 - u / T) + 0.04, -cos(w) * r)


func pfad(u: float, quer := 0.0) -> Vector3:
	return node.global_transform * pfad_lokal(u, quer)


func eis_pos() -> Vector3:
	return pfad(U_MAMMUT, -BREIT + 0.2)


func glocke_pos() -> Vector3:
	return node.global_transform * (_kuppe())


func _kuppe() -> Vector3:
	var w := (0.5 - T) * TAU
	return Vector3(sin(w) * 3.9, HB + 0.04, -cos(w) * 3.9)


## Drehung, mit der ein Modell vom Berg weg schaut
func _raus(p: Vector3) -> float:
	return atan2(-p.x, -p.z)


func _teil(mesh: String, p: Vector3, ry := 0.0, eltern: Node3D = null, gr := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, mesh)
	mi.position = p
	mi.rotation.y = ry
	mi.scale = Vector3.ONE * gr
	(eltern if eltern else node).add_child(mi)
	stoffe.append(mi)
	return mi


func bauen() -> void:
	headless = DisplayServer.get_name() == "headless"
	var bz: Vector3 = main.INSELN[3].pos
	var zum_dorf: Vector3 = main._flat(main.INSELN[0].pos - bz).normalized()
	node = Node3D.new()
	node.name = "Schneeberg"
	main.add_child(node)
	node.transform = Transform3D(Basis(Vector3.UP, _raus(zum_dorf)), bz)
	var berg := _teil("SBerg", Vector3.ZERO)
	var body := StaticBody3D.new()
	node.add_child(body)
	var sh: ConcavePolygonShape3D = berg.mesh.create_trimesh_shape()
	sh.backface_collision = true
	var mp := pfad_lokal(U_MAMMUT, -BREIT - 0.9)
	var eis := BoxShape3D.new()
	eis.size = Vector3(7.6, 5.0, 1.6)
	var gl := BoxShape3D.new()
	gl.size = Vector3(1.8, 2.6, 0.9)
	for f in [[sh, Transform3D()], [eis, Transform3D(Basis(Vector3.UP, _raus(mp)), mp + Vector3(0, 2.0, 0))], [gl, Transform3D(Basis(Vector3.UP, _raus(_kuppe())), _kuppe() + Vector3(0, 1.3, 0))]]:
		var cs := CollisionShape3D.new()
		cs.shape = f[0]
		cs.transform = f[1]
		body.add_child(cs)
	if headless:
		return
	_teil("SDeko", Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hoehle := _teil("SHoehle", mp, _raus(mp))
	mammut = Node3D.new()
	mammut.position = Vector3(0, 0, 0.35)
	hoehle.add_child(mammut)
	_teil("SMammut", Vector3.ZERO, 0.0, mammut, 1.12)
	zu = _teil("SAugenZu", Vector3.ZERO, 0.0, mammut, 1.12)
	auf = _teil("SAugenAuf", Vector3.ZERO, 0.0, mammut, 1.12)
	auf.visible = false
	var scheibe := MeshInstance3D.new()
	scheibe.mesh = main.glb_mesh(GLB, "SEis")
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(0.7, 0.92, 1.0, 0.2)
	em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	em.cull_mode = BaseMaterial3D.CULL_DISABLED
	em.roughness = 0.08
	scheibe.material_override = em
	scheibe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hoehle.add_child(scheibe)
	var l := OmniLight3D.new()  # kaltes Licht in der Höhle, sonst sieht man sie nicht
	l.light_color = Color(0.65, 0.88, 1.0)
	l.light_energy = 1.6
	l.omni_range = 6.0
	l.position = Vector3(1.4, 3.2, -0.9)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	hoehle.add_child(l)
	for u in HASEN:
		hasen.append({"n": _teil("SHase", pfad_lokal(u, -1.2), 0.0, null, 1.5), "u": u, "ziel": u})
	var g := _teil("SGestell", _kuppe(), _raus(_kuppe()))
	glocke = _teil("SGlocke", Vector3(0, 2.05, 0), 0.0, g)
	fahne = _teil("SFahne", Vector3(0.95, 2.95, 0), 0.0, g)
	var mast := MeshInstance3D.new()
	mast.mesh = main._cyl(0.035, 0.035, 1.2, 6)
	mast.position = Vector3(0.95, 2.7, 0)
	mast.material_override = main._mat(Color(0.45, 0.28, 0.16))
	g.add_child(mast)


func _process(delta: float) -> void:
	if headless or node == null or main.zonen == null or main.zonen.blick_stoff == null or not main.in_game:
		return
	if not stoffe.is_empty():
		for mi in stoffe:
			mi.material_override = main.zonen.blick_stoff
		stoffe = []
	takt -= delta
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	var p: Vector3 = lp.global_position
	if takt <= 0.0:
		takt = 0.5
		node.visible = p.z < -900.0  # vom Camp aus sieht man ihn nicht
	if not node.visible or main._flat(p).distance_to(main._flat(node.global_position)) > 90.0:
		return
	var t := Time.get_ticks_msec() * 0.001
	var wach: bool = Time.get_ticks_msec() < wach_bis
	zu.visible = not wach
	auf.visible = wach
	mammut.scale = Vector3.ONE * (1.0 + sin(t * (1.1 if not wach else 2.4)) * 0.012)
	mammut.rotation.z = sin(t * 3.0) * 0.03 if wach else 0.0
	schwung = move_toward(schwung, 0.0, delta * 0.16)
	glocke.rotation.x = sin(t * 5.2) * schwung
	fahne.rotation.y = sin(t * 2.1) * 0.35 + 0.4
	for h in hasen:
		var n: Node3D = h.n
		if absf(h.u - h.ziel) < 0.001:
			if n.global_position.distance_to(p) < 4.5:  # weghoppeln, in die Richtung, in der du nicht bist
				var weg := 0.05 if pfad(h.u + 0.03).distance_to(p) > pfad(h.u - 0.03).distance_to(p) else -0.05
				h.ziel = clampf(h.u + weg, 0.2, 1.5)
			else:
				n.rotation.y = lerp_angle(n.rotation.y, _raus(pfad_lokal(h.u)) + sin(t * 0.5 + h.u * 9.0) * 0.9, delta * 2.0)
				continue
		var vor: Vector3 = n.position
		h.u = move_toward(h.u, h.ziel, delta * 0.045)
		n.position = pfad_lokal(h.u, -1.2)
		var d := n.position - vor
		n.rotation.y = atan2(-d.x, -d.z)
		n.position.y += absf(sin(t * 9.0)) * 0.45


# ---------------------------------------------------------------- [E]

func target(p: Vector3) -> Array:
	if p.distance_to(eis_pos()) < 1.0:
		return ["c3", self, "eis"]
	if p.distance_to(glocke_pos()) < 1.0:
		return ["c3", self, "glocke"]
	return []


func prompt(t: Array) -> String:
	return "[E] Ans Eis klopfen" if t[2] == "eis" else "[E] Gipfelglocke läuten"


func use(t: Array) -> void:
	req.rpc_id(1, str(t[2]))


@rpc("any_peer", "call_local", "reliable")
func req(was: String) -> void:
	if not multiplayer.is_server() or not was in ["eis", "glocke"]:
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, eis_pos() if was == "eis" else glocke_pos(), 4.5):
		return
	fx.rpc(was)
	if was != "eis":
		return
	var d: Dictionary = main.prog.get("mammut", {})
	var wer: String = main._pname(s)
	if not d.has(wer):  # nur beim ersten Mal
		d[wer] = true
		main.prog["mammut"] = d
		main._give(s, "eiskristall", 1)
		main._tell(s, "Die Mammut-Dame blinzelt dir zu. Du findest 1 Eiskristall im Schnee.")
	else:
		main._tell(s, "Die Mammut-Dame blinzelt dir zu und schläft weiter.")


@rpc("authority", "call_local", "reliable")
func fx(was: String) -> void:
	var lp = main.local_player
	if headless or lp == null or lp.global_position.distance_to(node.global_position) > 170.0:
		return
	if was == "eis":
		wach_bis = Time.get_ticks_msec() + int(WACH_S * 1000.0)
		main.play_sfx("klopf", eis_pos() + Vector3(0, 1.5, 0), 0.0, 1.5)
		main.play_sfx("sz_schnarch", eis_pos() + Vector3(0, 2.0, 0), -4.0, 0.7)
		main.chips(eis_pos() + Vector3(0, 4.2, 0), Color(0.95, 0.98, 1.0), 26)
		return
	schwung = 0.8
	for i in 4:  # die Glocke und ihr Echo, von den Felsen rieselt Schnee
		main.play_sfx("glocke", glocke_pos() + Vector3(0, 2, 0), 2.0 - 6.0 * i, 0.62)
		main.chips(pfad(0.3 + 0.27 * i, -2.5) + Vector3(0, 2.0, 0), Color(0.95, 0.98, 1.0), 20)
		await get_tree().create_timer(0.8).timeout


func selbsttest() -> Array:
	var f := []
	if pfad(0.0).distance_to(main.seil_top()) > R_OBEN + 1.0 or absf(pfad(T).y) > 0.3:
		f.append("schneeberg weg %s %s" % [pfad(0.0), pfad(T)])
	var raum: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for i in 33:  # der Weg ist überall begehbar: Boden genau da, wo er sein soll, und nichts darüber
		var p := pfad(0.16 + (T - 0.18) * i / 32.0)
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 3.0, 0), p - Vector3(0, 2.0, 0), 1)
		var h := raum.intersect_ray(q)
		if h.is_empty() or absf(h.position.y - p.y) > 0.35:
			f.append("schneeberg boden %d %s" % [i, str(h.get("position", "fehlt"))])
			break
	if target(eis_pos()) != ["c3", self, "eis"] or target(glocke_pos()) != ["c3", self, "glocke"]:
		f.append("schneeberg ziel")
	return f
