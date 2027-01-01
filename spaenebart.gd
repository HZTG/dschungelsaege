extends "res://zielmodul.gd"
## Update 223: Beim Hacken bleiben Holzspäne im Bart und in den Haaren hängen. Hört man auf, schüttelt man sich wie ein nasser Hund, und sie fliegen davon.
## Läuft auf jedem Rechner für jede Figur in der Nähe allein aus ihrem Hacken, nichts geht übers Netz.

const MAX := 12
const JE := 0.7                # alle so viele Sekunden Hacken bleibt ein Span hängen
const PAUSE := 2.5             # so lange nach dem letzten Hieb schüttelt er sich
const DAUER := 1.0
const WEIT := 28.0

var wer := {}                  # Peer -> {mm, netz, stellen, hackt, ruhe, n, t}
var form: BoxMesh


func haltung(p: Node3D, _moved: float, delta: float) -> void:
	if headless:
		return
	var w: Dictionary = wer.get(p.peer_id, {})
	if w.is_empty() or not is_instance_valid(w.mm) or w.mm.get_parent() != p.head:
		if not p.chopping:
			return
		w = _neu(p)
	if p.chopping:
		w.ruhe = 0.0
		w.t = -1.0
		if w.n < MAX:
			w.hackt += delta
			if w.hackt > JE:
				w.hackt = 0.0
				_dazu(p, w)
		return
	if w.n == 0:
		return
	w.ruhe += delta
	if w.t < 0.0:
		if w.ruhe > PAUSE and p.emote_t <= 0.0 and not p.riding:
			w.t = 0.0
		return
	var vorher: float = w.t
	w.t += delta
	var k := sin(clampf(w.t / DAUER, 0.0, 1.0) * PI)
	p.bew.extra_kopf = Vector2(0.18 * k, sin(w.t * 34.0) * 0.55 * k)
	p.bew.extra = Vector3(0, 0, sin(w.t * 34.0 - 0.9) * 0.07 * k)
	if p.is_local() and p.first_person:
		p.kick.z = sin(w.t * 34.0) * 0.022 * k
	for s in 3:
		if vorher < 0.3 + 0.2 * s and w.t >= 0.3 + 0.2 * s:
			_weg(p, w, s)
	if w.t >= DAUER:
		w.t = -1.0
		w.n = 0
		w.mm.multimesh.visible_instance_count = 0


func _neu(p: Node3D) -> Dictionary:
	if form == null:
		form = BoxMesh.new()
		form.size = Vector3(0.05, 0.014, 0.085)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = form
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = main._mat(Color(0.95, 0.8, 0.52))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.head.add_child(mi)
	var fx := CPUParticles3D.new()  # hängt an der Figur, nicht am Kopf: in der Ich-Sicht ist das Modell unsichtbar
	fx.mesh = form
	fx.material_override = mi.material_override
	fx.amount = MAX
	fx.one_shot = true
	fx.emitting = false
	fx.lifetime = 0.9
	fx.explosiveness = 0.35
	fx.direction = Vector3.UP
	fx.spread = 80.0
	fx.initial_velocity_min = 1.6
	fx.initial_velocity_max = 3.2
	fx.angular_velocity_max = 500.0
	fx.angle_max = 360.0
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fx.emission_sphere_radius = 0.22
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(fx)
	wer[p.peer_id] = {"fx": fx, "mm": mi, "netz": null, "stellen": [], "hackt": 0.0, "ruhe": 0.0, "n": 0, "t": -1.0}
	return wer[p.peer_id]


func _dazu(p: Node3D, w: Dictionary) -> void:
	var ich: Node3D = main.local_player
	if ich == null or p.global_position.distance_to(ich.global_position) > WEIT:
		return
	if w.netz != p.netz_mi.Head.mesh:  # neuer Hut, neuer Bart: neu suchen
		w.netz = p.netz_mi.Head.mesh
		w.stellen = stellen(w.netz)
		w.n = 0
	if w.n >= w.stellen.size():
		return
	w.mm.multimesh.set_instance_transform(w.n, w.stellen[w.n])
	w.n += 1
	w.mm.multimesh.visible_instance_count = w.n


const ZIELE := [[0.1, -0.16], [-0.17, -0.06], [0.22, 0.0], [-0.05, -0.24], [-0.26, 0.06], [0.04, -0.08], [-0.13, -0.2], [0.17, -0.12], [-0.22, 0.3], [0.26, 0.27], [0.3, 0.1], [-0.3, 0.16], [0.03, 0.36], [-0.1, 0.02]]

## Wo sitzen sie? Von vorn auf das Gesicht zielen, erst der Bart, dann Backen und Haare
static func stellen(netz: Mesh) -> Array:
	var ecken := netz.get_faces()
	var treffer := {}          # Ziel -> [Ort, Normale]
	for i in range(0, ecken.size() - 2, 3):
		var a := ecken[i]
		var b := ecken[i + 1]
		var c := ecken[i + 2]
		if minf(a.z, minf(b.z, c.z)) > 0.05:
			continue
		for k in ZIELE.size():
			var x: float = ZIELE[k][0]
			var y: float = ZIELE[k][1]
			if x < minf(a.x, minf(b.x, c.x)) or x > maxf(a.x, maxf(b.x, c.x)) or y < minf(a.y, minf(b.y, c.y)) or y > maxf(a.y, maxf(b.y, c.y)):
				continue
			var t = Geometry3D.ray_intersects_triangle(Vector3(x, y, -3.0), Vector3(0, 0, 1), a, b, c)
			if t != null and t.z < 0.05 and (not treffer.has(k) or t.z < treffer[k][0].z):
				var n := (b - a).cross(c - a).normalized()
				treffer[k] = [t, n if n.z < 0.0 else -n]
	var aus := []
	for k in ZIELE.size():
		if treffer.has(k) and aus.size() < MAX:
			var n: Vector3 = treffer[k][1]
			var lage := Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.RIGHT, -0.9 + 0.5 * sin(k * 2.3)) * Basis(Vector3.UP, k * 1.9)
			aus.append(Transform3D(lage, treffer[k][0] + n * 0.015))
	return aus


## Sie fliegen davon, im Bart werden es weniger
func _weg(p: Node3D, w: Dictionary, s: int) -> void:
	if s == 0 and is_instance_valid(w.fx):
		w.fx.global_position = p.cam.global_transform * Vector3(0, -0.3, -0.9) if p.is_local() and p.first_person else p.head.global_transform * Vector3(0, 0.0, -0.3)
		w.fx.restart()
		main.play_sfx("raschel", w.fx.global_position, -7.0, 1.5)
	w.mm.multimesh.visible_instance_count = int(w.n * (2 - s) / 3.0)


func selbsttest() -> Array:
	var p: Node3D = main.local_player
	if p == null:
		return []
	var n := stellen(p.netz_mi.Head.mesh).size()
	return [] if n >= 5 else ["spaenebart: nur %d Stellen für Späne" % n]


func posen() -> void:
	for schritt in ["voll", "schuettelt"]:
		main.shot_posen.append(["spaene_" + schritt, func():
			main.day_time = 0.45
			var p: Node3D = main.local_player
			var o: Vector3 = main._at_q(main.trail_angle(1, 75.0), lerpf(main.ZR[0], main.ZR[1], 0.5))
			get_parent().figur(o, Vector3(0.35, 1.75, -1.5), Vector3(0, 1.45, 0))
			var w: Dictionary = wer[p.peer_id] if wer.has(p.peer_id) else _neu(p)
			w.n = 0
			for i in MAX:
				_dazu(p, w)
			w.ruhe = -60.0 if schritt == "voll" else PAUSE - 0.4])

