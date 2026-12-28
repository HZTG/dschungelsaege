extends Node
## Update 149: Grundgerüst für eine Entdeckung der späten Zonen (spaetzonen.gd verteilt, Kinder: spaet_rutsche, spaet_trude,
## spaet_saege, spaet_baum, spaet_wal, spaet_inseln). Das Skript lebt immer (der Host rechnet mit), die Modelle (node) nur in der Nähe.
## Winkel wie in art/spaetzonen.py: 0 = vorne (-Z, zum Waldweg), dann nach +X.

const GLB := "res://models/spaetzonen.glb"

var main: Node
var sp: Node                 # spaetzonen.gd
var z := 0
var node: Node3D
var headless := DisplayServer.get_name() == "headless"
var lichter: Array = []      # nur nachts an
var uhr := 0.0


# ---------------------------------------------------------------- Kinder füllen das aus

func bauen() -> void:
	pass


## Spiel-Stand hat sich geändert oder frisch gebaut: Modelle passend stellen
func zeigen() -> void:
	pass


## jedes Bild auf allen Rechnern, auch ohne Modelle: Zustände weiterrechnen
func lauf(_delta: float) -> void:
	pass


## jedes Bild, nur wenn gebaut
func nah(_delta: float) -> void:
	pass


## Physik-Takt, nur wenn gebaut: bewegte Böden
func physik(_delta: float) -> void:
	pass


## Host: Wunsch eines Spielers
func bitte(_s: int, _was: String, _i: int) -> void:
	pass


## alle: etwas ist passiert
func fx(_was: String, _d: Array) -> void:
	pass


## Host -> alle, alle zwei Sekunden. [] = nichts zu melden
func stand() -> Array:
	return []


func setze(_d: Array) -> void:
	pass


func target() -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


## Fahrt des eigenen Spielers (player.gd): wo ist er bei t 0..1?
func fahrt(_t: float) -> Vector3:
	return Vector3.ZERO


func fahrt_ende() -> void:
	pass


## [E] während der Fahrt, [] = nichts zu tun
func fahrt_target() -> Array:
	return []


func selbsttest() -> Array:
	return []


## Kontrollbilder: [Zusatz, Tageszeit, Kamera (lokal), Ziel (lokal), Neigung, vorher tun]
func bilder() -> Array:
	return []


# ---------------------------------------------------------------- Ort

static func P(w: float, r: float, h := 0.0) -> Vector3:
	return Vector3(sin(deg_to_rad(w)) * r, h, -cos(deg_to_rad(w)) * r)


func mitte() -> Vector3:
	return sp.ort(z).p


## wo es gerade ist (Trude läuft weg): dort wird es auch gebaut
func wo() -> Vector3:
	return mitte()


func xf() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(sp.ort(z).ry)), mitte())


func welt(lokal: Vector3) -> Vector3:
	return xf() * lokal


func hier(p: Vector3) -> Vector3:
	return xf().affine_inverse() * p


## Schaut der eigene Spieler auf diesen Punkt?
func schaut(p: Vector3, reich: float, genau := 0.8) -> bool:
	var lp = main.local_player
	return lp != null and absf(lp.global_position.y + 1.0 - p.y) < 4.0 and sp.d.schaut(p, reich, genau)


func bei(s: int, p: Vector3, r: float) -> bool:
	var pl: Node3D = main._player(s)
	return pl != null and pl.global_position.distance_to(p) < r


## gemeinsamer Stand (Host schreibt, sync_prog verteilt)
func daten() -> Dictionary:
	if not main.prog.has("spaet"):
		main.prog["spaet"] = {}
	return main.prog.spaet


# ---------------------------------------------------------------- Bauen

func teil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(GLB, mesh, pos, ry, eltern)


func teil_aus(glb: String, mesh: String, pos: Vector3, ry: float, eltern: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.rotation.y = ry
	mi.visibility_range_end = 260.0
	if mi.mesh.get_aabb().size.length() < 1.6:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 90.0
	(eltern if eltern else node).add_child(mi)
	return mi


func form(shape: Shape3D, pos := Vector3.ZERO, eltern: Node3D = null, rot := Vector3.ZERO) -> CollisionShape3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	cs.rotation = rot
	sb.add_child(cs)
	(eltern if eltern else node).add_child(sb)
	return cs


func kiste(groesse: Vector3, pos: Vector3, eltern: Node3D = null, rot := Vector3.ZERO) -> CollisionShape3D:
	var b := BoxShape3D.new()
	b.size = groesse
	return form(b, pos, eltern, rot)


func rohr(r: float, h: float, unten: Vector3, eltern: Node3D = null) -> CollisionShape3D:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	return form(c, unten + Vector3(0, h * 0.5, 0), eltern)


## begehbares Band zwischen zwei Punktreihen (Wendeltreppe, Rinne)
func band(a: PackedVector3Array, b: PackedVector3Array) -> CollisionShape3D:
	var f := PackedVector3Array()
	for i in a.size() - 1:
		f.append_array([a[i], b[i], b[i + 1], a[i], b[i + 1], a[i + 1]])
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(f)
	return form(s)


## Wendeltreppe: gleiche Zahlen wie wendel() in art/spaetzonen.py
func wendel(r0: float, r1: float, h: float, w0: float, dreh: float, plus := 0.2, m := Vector3.ZERO) -> void:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var n := int(absf(dreh) / 8.0)
	for i in n + 1:
		var t := float(i) / n
		var y := minf(h, h * t + (plus if i > 0 else 0.0))
		a.append(m + P(w0 + dreh * t, r0, y))
		b.append(m + P(w0 + dreh * t, r1, y))
	band(a, b)


func licht(pos: Vector3, c: Color, weit: float, stark := 2.0, immer := false, eltern: Node3D = null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = stark
	l.omni_range = weit
	l.position = pos
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	(eltern if eltern else node).add_child(l)
	if not immer:
		lichter.append(l)
	return l


## Teilchen mit kleinem Würfel oder (blatt) flachem Plättchen
func staub(pos: Vector3, c: Color, menge: int, leben: float, tempo: Vector3, streu: float, gr: float, schwer := 0.0, eltern: Node3D = null) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(gr, gr * 0.35, gr)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	bm.material = m
	p.mesh = bm
	p.amount = menge
	p.lifetime = leben
	p.direction = tempo.normalized() if tempo != Vector3.ZERO else Vector3.UP
	p.initial_velocity_min = tempo.length() * 0.6
	p.initial_velocity_max = tempo.length() * 1.2
	p.spread = 25.0
	p.gravity = Vector3(0, -schwer, 0)
	p.angular_velocity_max = 180.0
	p.angle_max = 180.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = streu
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 140.0
	p.position = pos
	(eltern if eltern else node).add_child(p)
	return p


func an(p: CPUParticles3D, ja: bool) -> void:
	if p and p.emitting != ja:
		p.emitting = ja


## Wer auf einem bewegten Boden steht, fährt mit. Box in dessen Koordinaten
func mitnehmen(alt: Transform3D, neu: Transform3D, box: AABB) -> bool:
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp) or lp.ride_t >= 0.0:
		return false
	var l: Vector3 = alt.affine_inverse() * lp.global_position
	if not box.has_point(l):
		return false
	lp.global_position = neu * l
	lp.yaw += wrapf(neu.basis.get_euler().y - alt.basis.get_euler().y, -PI, PI)
	return true


## Etwas Großes senkt sich hier herab: wer darunter steht, wird sanft zur Seite geschoben (Rechteck, lokal)
func platz_da(m: Vector3, halb_x: float, halb_z: float) -> void:
	var lp = main.local_player
	if lp == null or lp.ride_t >= 0.0:
		return
	var l := hier(lp.global_position) - m
	if absf(l.x) < halb_x and absf(l.z) < halb_z and l.y < 3.0:
		lp.push = xf().basis * Vector3(signf(l.x + 0.01) * 7.0, 0, 0)


func ton(name: String, p: Vector3, laut := 0.0, hoch := 1.0) -> void:
	if not headless:
		main.play_sfx(name, p, laut, hoch)
