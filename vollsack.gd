extends "res://zielmodul.gd"
## Update 223: Ein voller Rucksack sieht voll aus. Update 225: Ab dem ersten Stamm sieht man den Sack (keine losen Stämme mehr), er wird immer dicker, dann stecken Äste heraus.
## Ganz voll klappert er bei jedem Schritt, und man stapft vornübergebeugt. Nur fürs Auge und Ohr: gleich schnell wie immer.

const BK := preload("res://baukasten.gd")
const LEER := 0.03              # darunter ist der Sack weg
const KLEIN := 0.06             # so voll sieht schon ein einziger Stamm aus
const AST := 0.8               # ab hier schauen Äste heraus, und es klappert
const WEIT := 30.0

var netz: Array = []           # [Sack, Äste links, Äste rechts]
var wer := {}                  # Peer -> {sack, aeste, z, schritt}


func voll(peer: int) -> float:
	return clampf(float(main.carry.get(peer, 0)) / maxf(1.0, main.bag_cap(peer)), 0.0, 1.0)


func haltung(p: Node3D, moved: float, delta: float) -> void:
	if headless:
		return
	var n: int = main.carry.get(p.peer_id, 0)
	var w: Dictionary = wer.get(p.peer_id, {})
	if n == 0 and w.is_empty():
		return
	if w.is_empty() or not is_instance_valid(w.sack) or w.sack.get_parent() != p.model:
		w = _neu(p)
	if w.n != n or w.takt <= 0:  # bag_cap rechnet über viele Module, das reicht ab und zu
		w.n = n
		w.takt = 60
		w.ziel = maxf(KLEIN, voll(p.peer_id)) if n > 0 and not main.funktionen.stumpfsitz.sitzt.has(p.peer_id) else 0.0  # beim Sitzen liegen die Stämme daneben
	w.takt -= 1
	w.z = lerpf(w.z, w.ziel, minf(1.0, delta * 6.0))
	var s: Node3D = w.sack
	s.visible = w.z > LEER
	if not s.visible:
		return
	var f: float = w.z
	var prall: float = smoothstep(AST, 1.0, w.z)
	var takt: float = sin(p.walk_t) * p.bew.g
	var auf: float = absf(takt) * 0.05 * prall + p.ruck_t * 0.06
	s.scale = Vector3(lerpf(0.5, 0.88, f) * (1.0 + auf), lerpf(0.42, 0.88, f) * (1.0 - auf), lerpf(0.5, 0.95, f) * (1.0 + auf))  # so breit, dass man daneben noch seine Figur sieht
	s.rotation.z = -takt * 0.05 * f
	for i in 2:
		var a: Node3D = w.aeste[i]
		a.visible = prall > 0.02
		a.scale = Vector3.ONE * maxf(0.05, smoothstep(0.0, 0.6, prall))
		a.rotation = Vector3(0.1 * sin(p.walk_t * 2.0 + i) * p.bew.g, 0, (0.12 * takt + 0.02 * sin(p.bew.t * 1.7 + i * 2.0)))
	if p.riding or p.gliding:
		return
	p.bew.extra += Vector3(-0.15 * prall * (0.4 + 0.6 * p.bew.g), 0, takt * 0.055 * prall)
	if p.is_local() and p.first_person and prall > 0.0 and p.bew.g > 0.0:
		p.kick.z = takt * 0.007 * prall
	if prall > 0.1 and moved > 0.5 and signf(takt) != w.schritt:
		w.schritt = signf(takt)
		if main.local_player and p.global_position.distance_to(main.local_player.global_position) < 16.0:
			main.play_sfx(["holzblock", "klack", "klopf"][randi() % 3], p.global_position + Vector3(0, 1.2, 0), lerpf(-24.0, -17.0, prall), randf_range(0.7, 1.15))


func _neu(p: Node3D) -> Dictionary:
	if netz.is_empty():
		netz = [_sack(), _aeste(-1.0), _aeste(1.0)]
	var s := MeshInstance3D.new()
	s.name = "VollerSack"
	s.mesh = netz[0]
	s.visible = false
	p.model.add_child(s)
	p.am_rumpf(s, Vector3(0, 0.62, 0.5))
	var aeste := []
	for i in 2:
		var a := MeshInstance3D.new()
		a.mesh = netz[1 + i]
		a.position = Vector3(-0.34 + 0.68 * i, 1.2, 0.05)
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(a)
		aeste.append(a)
	wer[p.peer_id] = {"sack": s, "aeste": aeste, "z": 0.0, "ziel": 0.0, "n": -1, "takt": 0, "schritt": 0.0}
	return wer[p.peer_id]


## Leinensack: unten prall, oben zugebunden, Seil darum, Flicken und Seitentasche. Mitte unten ist 0, Rücken bei z = -0.25
func _sack() -> ArrayMesh:
	var b := BK.new(7)
	var stoff := BK.f("b98a52")
	var dunkel := BK.f("8f6537")
	var ringe := []
	for r in [[-0.1, 0.34], [-0.04, 0.52], [0.22, 0.63], [0.6, 0.66], [0.95, 0.62], [1.2, 0.5], [1.32, 0.32]]:
		var q := []
		for i in 12:
			var w := TAU * i / 12.0
			var k: float = r[1] * (1.0 + 0.05 * sin(w * 3.0 + r[0] * 9.0))
			q.append(Vector3(cos(w) * k, r[0], maxf(-0.25, sin(w) * k * 0.72)))
		ringe.append(q)
	b.loft(ringe, [dunkel, stoff, stoff, stoff, BK.hell(stoff, 1.08), dunkel], true, true)
	for h in [[0.34, 0.65], [0.95, 0.625]]:  # zwei Seile
		var seil := []
		for i in 13:
			var w := TAU * i / 12.0
			seil.append(Vector3(cos(w) * h[1] * 1.03, h[0] + 0.012 * sin(w * 2.0), maxf(-0.25, sin(w) * h[1] * 0.75)))
		b.rohr(seil, [0.024], 5, BK.f("e6d3a0"))
	b.kiste(Vector3(0.2, 0.68, 0.45), Vector3(0.24, 0.2, 0.05), BK.f("5d8a4a"), Vector3(0.0, 0.3, 0.1))  # Flicken
	b.kiste(Vector3(-0.2, 0.17, 0.46), Vector3(0.34, 0.26, 0.16), dunkel, Vector3(0, -0.3, 0), 0.85)        # Tasche
	b.kiste(Vector3(-0.2, 0.28, 0.47), Vector3(0.38, 0.06, 0.2), BK.f("6e4a28"), Vector3(0.12, -0.3, 0))
	return b.mesh("VollerSack", main.zonen.blick_stoff)


## Äste mit Blättern, sie stehen nach oben und zur Seite heraus, nie über den Kopf
func _aeste(seite: float) -> ArrayMesh:
	var b := BK.new(11 + int(seite))
	var rinde := BK.f("6b4a2c")
	for a in [[0.0, 0.3, 0.5, 0.02], [0.13, 0.12, 0.62, 0.16], [-0.05, 0.38, 0.24, -0.05]]:
		var von := Vector3(0, -0.25, a[3])
		var ende := Vector3(seite * a[2], a[1], a[3] * 1.6)
		var knick := von.lerp(ende, 0.55) + Vector3(-seite * 0.05, 0.05, 0)
		b.rohr([von, knick, ende], [0.036, 0.03, 0.014], 5, rinde)
		for k in 4:
			var p := knick.lerp(ende, 0.35 + 0.23 * k)
			var r := Vector3(seite * (0.5 if k % 2 else -0.3), 0.5, 0.5 if k % 2 else -0.5).normalized()
			_blatt(b, p, r, 0.17, BK.f(["5fae3e", "7cc04a", "4c9636", "93cc55"][k]))
	return b.mesh("SackAeste", main.zonen.blick_stoff)


func _blatt(b: RefCounted, p: Vector3, r: Vector3, l: float, c: Color) -> void:
	var q := r.cross(Vector3.UP).normalized() * l * 0.32
	var mitte := p + r * l * 0.5
	for s in [1.0, -1.0]:  # von beiden Seiten zu sehen
		var d := Vector3(0, 0.006 * s, 0)
		b.viereck(p + d, mitte + q + d, p + r * l + d, mitte - q + d, BK.hell(c, 1.0 if s > 0.0 else 0.8), p - Vector3(0, s, 0))


func selbsttest() -> Array:
	var f := []
	var n: int = main.carry.get(1, 0)
	main.carry[1] = main.bag_cap(1)
	if not is_equal_approx(voll(1), 1.0):
		f.append("vollsack: voll ist nicht voll")
	main.carry[1] = n
	return f


func posen() -> void:
	for b in [["halb", 0.55, Vector3(1.9, 1.7, 2.4)], ["voll", 1.0, Vector3(1.9, 1.7, 2.4)], ["voll_vorn", 1.0, Vector3(-1.5, 1.6, -2.6)], ["voll_seite", 1.0, Vector3(3.2, 1.4, 0.3)]]:
		main.shot_posen.append(["sack_" + b[0], func():
			main.day_time = 0.45
			var o: Vector3 = main._at_q(main.trail_angle(1, 75.0), lerpf(main.ZR[0], main.ZR[1], 0.5))
			get_parent().figur(o, b[2], Vector3(0, 1.1, 0.2))
			main.carry[1] = int(main.bag_cap(1) * b[1])])
