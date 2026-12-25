extends "res://spaet_ding.gd"
## Update 149, Zone 8: Wilde Stammrutsche. Wendeltreppe um einen Riesenstumpf hinauf, oben ins Baumstamm-Boot,
## anderthalb Runden die Holzrinne hinunter in den Teich. Der eigene Spieler fährt über player.gd (fahrt), die Boote der anderen folgen ihrem Spieler.

const HOCH := 9.5
const SEK := 11.5
const TEICH := Vector3(-10.0, 0.1, -4.4)
const START := Vector3(1.9, 9.9, 0.5)

var boote := {}      # peer -> {n: Node3D oder null, t}
var faehrt := {}     # Host: peer -> Startzeit
var boot: Node3D     # wartet oben
var schaum: Array = []


func _weich(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## Mittellinie der Rinne, wie rinne() in art/spaetzonen.py
func pfad(u: float) -> Vector3:
	var r := 1.9 + 4.3 * _weich(0.0, 0.13, u) + 3.8 * u
	var y := 9.95 - 8.75 * (0.75 * u + 0.25 * u * u) + 0.42 * sin(30.0 * u) * _weich(0.1, 0.25, u) * (1.0 - _weich(0.82, 0.95, u))
	return P(105.0 + 525.0 * u, r, y)


## Boot (Kiel) zur Fahrzeit 0..1: erst gemütlich, dann schnell, am Ende gleitet es über den Teich aus
func boot_bei(t: float) -> Vector3:
	if t < 0.9:
		return pfad(pow(t / 0.9, 1.35)) - Vector3(0, 0.12, 0)
	var k := (t - 0.9) / 0.1
	var e := pfad(1.0) - Vector3(0, 0.12, 0)
	var p := e.lerp(TEICH, 1.0 - (1.0 - k) * (1.0 - k))
	p.y = lerpf(e.y, TEICH.y, minf(1.0, k * k * 4.0))
	return p


func _lage(t: float) -> Transform3D:
	var a := boot_bei(clampf(t - 0.004, 0.0, 0.99))
	var b := boot_bei(clampf(t + 0.004, 0.01, 1.0))
	return Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP), boot_bei(t))


func bauen() -> void:
	teil("Rutsche")
	var w := teil("RutscheWasser")
	w.material_override = main.water_mat(0.02).duplicate()  # eigene Kopie: sonst sinkt das Wasser in der Trockenzeit unter den Boden (klima.gd)
	w.material_override.set_shader_parameter("pegel", 0.0)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boot = teil("Boot")
	boot.transform = _lage(0.0)
	rohr(3.0, HOCH, Vector3.ZERO)
	wendel(3.0, 4.7, HOCH, 0.0, 440.0)
	var l := PackedVector3Array()
	var r := PackedVector3Array()
	var lo := PackedVector3Array()
	var ro := PackedVector3Array()
	for i in 71:  # Rinne: Boden und zwei Wände
		var u := i / 70.0
		var q := (pfad(minf(1.0, u + 0.01)) - pfad(maxf(0.0, u - 0.01))).cross(Vector3.UP).normalized() * 0.85
		l.append(pfad(u) - q - Vector3(0, 0.25, 0))
		r.append(pfad(u) + q - Vector3(0, 0.25, 0))
		lo.append(l[i] - q * 0.25 + Vector3(0, 0.75, 0))
		ro.append(r[i] + q * 0.25 + Vector3(0, 0.75, 0))
	band(l, r)
	band(l.slice(5), lo.slice(5))
	band(r.slice(5), ro.slice(5))
	schaum = []
	for i in 7:  # Schaumflocken schwimmen mit dem Wasser
		var s := MeshInstance3D.new()
		var k := SphereMesh.new()
		k.radius = 0.13
		k.height = 0.12
		k.radial_segments = 6
		k.rings = 3
		s.mesh = k
		s.material_override = main._mat(Color(0.93, 0.98, 1.0))
		s.visibility_range_end = 70.0
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(s)
		schaum.append(s)
	staub(pfad(1.0) + Vector3(0, -0.6, -0.5), Color(0.9, 0.97, 1.0), 26, 0.6, Vector3(0, 2.4, -1.2), 0.5, 0.11, 7.0)
	licht(Vector3(0, 11.6, 0), Color(1.0, 0.75, 0.4), 13.0, 2.6)
	licht(P(0, 5.4, 2.4), Color(1.0, 0.75, 0.4), 8.0, 1.8)
	licht(TEICH + Vector3(0, 1.6, 0), Color(0.45, 0.85, 1.0), 9.0, 1.6)


func lauf(delta: float) -> void:
	for s in boote.keys():
		var b: Dictionary = boote[s]
		b.t += delta / SEK
		if b.t >= 1.15 or main._player(s) == null:
			if b.n:
				b.n.queue_free()
			boote.erase(s)


func nah(delta: float) -> void:
	for i in schaum.size():
		var u := fposmod(uhr * 0.085 + i / 7.0, 1.0)
		schaum[i].position = pfad(u) + Vector3(0, 0.03, 0) + P(105.0 + 525.0 * u, sin(i * 2.3) * 0.4)
	for s in boote:
		var b: Dictionary = boote[s]
		if b.n == null:
			b.n = teil("Boot")
		var alt: float = b.n.rotation.y
		b.n.transform = _lage(clampf(b.t, 0.0, 1.0))
		b.n.rotate_object_local(Vector3.BACK, sin(uhr * 5.0) * 0.05)
		if b.t >= 1.0:
			continue
		sp.sitzen(main._player(s))
		if s == main._my_id():
			main.local_player.yaw += wrapf(b.n.rotation.y - alt, -PI, PI)
		else:
			main._player(s).global_position = welt(boot_bei(b.t) - Vector3(0, 0.42, 0))
		if fmod(b.t * 24.0, 1.0) < delta * 24.0 / SEK:
			main.chips(b.n.global_position + Vector3(0, 0.3, 0), Color(0.8, 0.95, 1.0), 6)
			ton("platsch", b.n.global_position, -14.0, randf_range(1.2, 1.5))
	boot.visible = boote.values().all(func(b): return b.t > 0.3)


func fahrt(t: float) -> Vector3:
	if boote.has(main._my_id()):
		boote[main._my_id()].t = t
	return welt(boot_bei(t) - Vector3(0, 0.42, 0))


func fahrt_ende() -> void:
	main.local_player.global_position = welt(Vector3(-6.4, 0.3, -7.4))
	sp.req.rpc_id(1, z, "unten", 0)


func bitte(s: int, was: String, _i: int) -> void:
	var jetzt := Time.get_ticks_msec() / 1000.0
	if was == "los" and bei(s, welt(START), 5.0) and jetzt - float(faehrt.get(s, -99.0)) > 3.0:
		faehrt[s] = jetzt
		sp.fx.rpc(z, "los", [s])
	elif was == "unten" and faehrt.has(s) and jetzt - float(faehrt[s]) > SEK - 2.0:
		faehrt.erase(s)
		sp.fx.rpc(z, "platsch", [])
		main.funktionen.buff(s, "sauber", 120.0)
		if not sp.lohn(s, z, 6.0, "harz", 1, 3, "PLATSCH! Was für eine Fahrt!"):
			main._tell(s, "PLATSCH! Belohnungen gibt es nach der Nacht im Camp wieder. Rutschen geht immer.")


func fx(was: String, d: Array) -> void:
	if was == "platsch":
		var p := welt(TEICH)
		ton("platsch", p, 5.0, 0.8)
		if not headless:
			for i in 3:
				main.chips(p + Vector3(randf_range(-1, 1), 0.4, randf_range(-1, 1)), Color(0.75, 0.93, 1.0), 26)
		return
	boote[d[0]] = {"n": null, "t": 0.0}
	ton("huhu" if main.sfx.has("huhu") else "pop", welt(START), -2.0)
	if d[0] == main._my_id() and node:
		main.local_player.yaw = node.global_rotation.y + _lage(0.0).basis.get_euler().y
		sp.losfahren(z, SEK)


func target() -> Array:
	if boot.visible and main.local_player.global_position.y > 8.0 and schaut(welt(START), 4.5, 0.6):
		return ["boot"]
	return []


func prompt(_t: Array) -> String:
	return "[E] Ins Boot springen und losrutschen"


func use(_t: Array) -> void:
	sp.req.rpc_id(1, z, "los", 0)


func selbsttest() -> Array:
	var f := []
	for i in 60:  # keine Sprünge im Fahrweg, nie durch den Boden
		var a := boot_bei(i / 60.0)
		if a.distance_to(boot_bei((i + 1) / 60.0)) > 3.2 or a.y < 0.0:
			f.append("spaet rutsche sprung bei %d" % i)
			break
	return f


func bilder() -> Array:
	return [
		["", 0.45, P(-18, 19.5, 0.2), Vector3(0, 6.0, 0), 0.13, sp.treppe.bind(z, 3.9, HOCH, 0.0, 440.0)],
		["_teich", 0.5, Vector3(-9.0, 0.2, -14.5), Vector3(-7.0, 3.0, 0), 0.08],
		["_oben", 0.5, P(80, 2.4, 9.6), P(150, 6.0, 8.0), -0.25],
		["_fahrt", 0.45, Vector3.ZERO, Vector3.ZERO, 0.0, _probefahrt, 1],
		["_n", 0.0, P(-18, 19.5, 0.2), Vector3(0, 6.0, 0), 0.13],
	]


func _probefahrt() -> void:
	fx("los", [main._my_id()])
	await get_tree().create_timer(5.5).timeout
