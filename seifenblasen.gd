extends "res://spaetbau.gd"
## Update 199, ab Zone 18: die Seifen-Wanne. [E] taucht den großen Ring ein, dann steckt man für eine halbe Minute in einer Riesen-Seifenblase.
## Damit hüpft man bei jedem Schritt, und zwei Blasen prallen mit einem Boing voneinander ab. Zu weit weg oder zu lange: plopp.

const DAUER := 30.0
const WEIT := 34.0                 # weiter von der Wanne weg platzt sie
const GROSS := 1.35
const TAUCHEN := 1.1
const ARM := Vector3(0, 0.1, 1.9)   # wie art/spaetbauten.py: dort kippt der Ring

var blasen := {}                   # Spieler -> Sekunden bis zum Plopp
var kugeln := {}                   # Spieler -> Bild
var tauch_t := 0.0
var prall_t := 0.0
var arm: Node3D
var haut: ShaderMaterial


func _init() -> void:
	z = -33
	ab = 18
	plaetze = 0
	titel = "Seifen-Wanne"
	neu_text = "Schlüpf in eine Riesen-Seifenblase und hüpf los!"
	icon = "sb_seife"
	PLATZ = AABB(Vector3(-3.6, 0.1, -3.6), Vector3(7.2, 6, 7.2))


func _ort() -> void:
	haut = ShaderMaterial.new()
	haut.shader = Shader.new()
	haut.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float r = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	ALBEDO = 0.72 + 0.28 * cos(vec3(0.0, 2.1, 4.2) + UV.y * 9.0 + sin(UV.x * 12.6 + TIME) * 1.2 + TIME * 0.6);
	ALPHA = 0.07 + 0.55 * r;
}"""
	ding("SeifenWanne")
	arm = Node3D.new()
	arm.position = ARM
	node.add_child(arm)
	ding("SeifenRing", Vector3.ZERO, 0.0, arm)
	var kleine := partikel(Vector3(0, 1.3, 0.3), Color.WHITE, 16, 7.0, Vector3(0, 1.0, 0), 1.4, 0.3, 0.0)
	var km := _kugel(0.16)
	kleine.mesh = km
	kleine.material_override = haut
	kleine.emitting = true
	kiste(Vector3(4.2, 1.0, 3.6), Vector3(0, 0.5, 0.3))
	schild("SEIFENBLASEN", Vector3(0, 0.62, -1.97), 40, Color(0.98, 0.95, 0.86))


func _kugel(r: float) -> SphereMesh:
	var km := SphereMesh.new()
	km.radius = r
	km.height = r * 2.0
	km.radial_segments = 24
	km.rings = 12
	return km


# ---------------------------------------------------------------- Bewegung

func lauf(delta: float) -> void:
	tauch_t = maxf(0.0, tauch_t - delta)
	prall_t = maxf(0.0, prall_t - delta)
	for s in blasen.keys():
		blasen[s] -= delta
		var p: Node3D = main._player(s)
		if multiplayer.is_server() and (blasen[s] <= 0.0 or p == null or p.global_position.distance_to(node.global_position) > WEIT):
			fx.rpc("plopp", [s])
	if headless:
		return
	for s in kugeln.keys():
		if not blasen.has(s):
			kugeln[s].queue_free()
			kugeln.erase(s)
	for s in blasen:
		var p: Node3D = main._player(s)
		if p == null:
			continue
		if not kugeln.has(s):
			var mi := MeshInstance3D.new()
			mi.mesh = _kugel(GROSS)
			mi.material_override = haut
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			main.add_child(mi)
			kugeln[s] = mi
		var k: MeshInstance3D = kugeln[s]
		k.global_position = p.global_position + Vector3(0, 1.0, 0)
		var w := 0.06 * sin(uhr * 7.0 + s) * (1.0 if blasen[s] > 4.0 else 2.2)  # kurz vor dem Plopp zittert sie
		k.scale = Vector3(1.0 + w, 1.0 - w, 1.0 + w) * smoothstep(0.0, 0.8, DAUER - blasen[s])
	_huepfen()


func _huepfen() -> void:
	var lp = main.local_player
	if lp == null or not blasen.has(main._my_id()) or lp.ride_t >= 0.0:
		return
	if lp.is_on_floor() and Vector2(lp.velocity.x, lp.velocity.z).length() > 1.0:
		lp.velocity.y = 4.0
	for s in blasen:
		var p: Node3D = main._player(s)
		if p == null or p == lp or prall_t > 0.0:
			continue
		var v: Vector3 = lp.global_position - p.global_position
		if v.length() < GROSS * 2.0:
			prall_t = 0.5
			lp.push = (main._flat(v).normalized() if main._flat(v).length() > 0.05 else Vector3.RIGHT) * 13.0
			lp.velocity.y = 5.0
			main.play_sfx("boing", lp.global_position, 0.0, 0.8)
			main.float_text(lp.global_position + Vector3(0, 2.8, 0), "BOING!", Color(0.8, 0.95, 1.0), 52)


func _nah(_delta: float) -> void:
	arm.rotation.x = -1.35 * sin(clampf(tauch_t / TAUCHEN, 0.0, 1.0) * PI) + 0.03 * sin(uhr * 0.9)


# ---------------------------------------------------------------- Host

func wunsch(s: int, was: String, _i: int) -> void:
	if was == "blase" and not blasen.has(s):
		fx.rpc("blase", [s])


func passiert(was: String, d: Array) -> void:
	var s := int(d[0])
	if was == "blase":
		blasen[s] = DAUER
		tauch_t = TAUCHEN
		ton("blubber", Vector3(0, 1, 0), 0.0, 0.9)
		return
	blasen.erase(s)
	var p: Node3D = main._player(s)
	if p and not headless:
		main.play_sfx("plopp", p.global_position, 2.0, 0.8)
		main.chips(p.global_position + Vector3(0, 1.2, 0), Color(0.75, 0.92, 1.0), 24)
		main.float_text(p.global_position + Vector3(0, 2.8, 0), "PLOPP!", Color(0.8, 0.95, 1.0), 52)


func stand() -> Array:
	return [blasen]


func setze(d: Array) -> void:
	for s in d[0]:
		if not blasen.has(s) or absf(blasen[s] - d[0][s]) > 0.5:
			blasen[s] = float(d[0][s])
	for s in blasen.keys():
		if not d[0].has(s):
			blasen.erase(s)


func target(_p: Vector3) -> Array:
	return ["blase"] if steht() and not blasen.has(main._my_id()) and im_blick([[Vector3(0, 1.0, -1.2), 4.5, 0.6]]) >= 0 else []


func prompt(_p: Array) -> String:
	return "[E] In eine Riesen-Seifenblase schlüpfen"


func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var o: Vector3 = lp.global_position
	lp.global_position = welt(Vector3(0, 0, 40))
	req("blase", 0)
	if not blasen.is_empty():
		f.append("seifenblase von weitem")
	_davor(func():
		req("blase", 0)
		lauf(DAUER - 1.0)
		if not blasen.has(1):
			f.append("keine seifenblase")
		lauf(1.1)
		if not blasen.is_empty():
			f.append("seifenblase platzt nicht")
		req("blase", 0)
		lp.global_position = welt(Vector3(0, 0, WEIT + 3.0))
		lauf(0.1)
		if not blasen.is_empty():
			f.append("seifenblase läuft weg"))
	lp.global_position = o
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("sb_seife", Vector3(-1.5, 0.5, -10.0), Vector3(0, 1.8, 0), 0.05, func():
		var a := freunde([-1, -1])
		for i in 2:
			a[i].global_position = welt(Vector3(-2.2 + 4.0 * i, 0.4, -3.6 - 0.8 * i))
			a[i].target_pos = a[i].global_position
			blasen[2 + i] = DAUER - 5.0)
