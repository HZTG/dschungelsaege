extends Node
## Runde 196 (162): die geheimen Grotten hinter den Wasserfällen. Etage 1: ein Lichterbaum im Teich, Etage 2: eine Kristallorgel.
## Am Ufer stehen fünf Klangdinge und ein Hörstein. Der Hörstein spielt vier Töne vor. Wer sie nachspielt, weckt die Grotte:
## alle Glühwürmchen leuchten, die Olme springen, und an der Wand erscheint ein altes Bild.
## Der Gastgeber zählt mit (req_ton), alle in der Grotte hören und sehen dasselbe. Alles schläft, solange niemand da ist.

const GLB := "res://models/grotte198.glb"  # art/grotte198.py
const N := 2                                # in Etage 3 gibt es keinen Wasserfall
const TON_W := [130.0, 90.0, 50.0, -50.0, -90.0]  # Grad ab der Truhe, r 6.2; auf dem sechsten Platz steht der Hörstein
const HOER_W := -130.0
const TON_R := 6.2
const STIMMUNG := [0.75, 0.84, 1.0, 1.125, 1.335]
const FEST_S := 32.0
const FARBE := [Color(0.45, 1.0, 0.9), Color(0.85, 0.55, 1.0)]
const MOOS := [Vector3(0.076, 0.328, 0.107), Vector3(0.268, 0.101, 0.358)]  # linear, wie die Farben in art/grotte198.py
const STRAHL := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 farbe = vec3(1.0, 0.93, 0.75);
void fragment() {
	float s = 0.6 + 0.4 * sin(floor(UV.x * 26.0) * 2.7 + TIME * 0.35);
	ALBEDO = farbe;
	ALPHA = 0.16 * s * smoothstep(1.0, 0.2, UV.y) * pow(abs(dot(NORMAL, VIEW)), 1.5);
}
"""

var main: Node
var headless := false
var raum: Array = []         # je Grotte {n, stoffe: [..], bild, ton: [Stoff], ton_n: [Node3D], olme: [], rosen: [], licht, fest: Ende in ms, hell}
var folge := [[], []]        # Gastgeber: was zuletzt angeschlagen wurde
var spielt_bis := 0


func ort(w: float, r: float) -> Vector3:
	return Vector3(sin(deg_to_rad(w)) * r, 0, -cos(deg_to_rad(w)) * r)


func ton_pos(k: int, i: int) -> Vector3:
	return main.minen2.grotte(k) + ort(TON_W[i], TON_R)


func hoer_pos(k: int) -> Vector3:
	return main.minen2.grotte(k) + ort(HOER_W, TON_R)


func _stoff(glut := 1.0, phase := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/grotte198.gdshader")
	m.set_shader_parameter("glut", glut)
	m.set_shader_parameter("phase", phase)
	return m


func _teil(n: Node3D, mesh: String, p: Vector3, ry: float, stoff: Material, gr := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, mesh)
	mi.position = p
	mi.rotation.y = ry
	mi.scale = Vector3.ONE * gr
	mi.material_override = stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return mi


func bauen(k: int) -> void:
	headless = DisplayServer.get_name() == "headless"
	var n := Node3D.new()
	n.name = "Grotte%d" % k
	main.add_child(n)
	n.position = main.minen2.grotte(k)
	var fels := _stoff()
	var schale := _teil(n, "GSchale%d" % k, Vector3.ZERO, 0.0, fels)
	var body := StaticBody3D.new()
	n.add_child(body)
	var sh: ConcavePolygonShape3D = schale.mesh.create_trimesh_shape()
	sh.backface_collision = true
	var formen := [[sh, Vector3.ZERO]]
	for g in [[0.55, 4.0, Vector3.ZERO], [0.6, 1.8, ort(HOER_W, TON_R)]]:
		var c := CylinderShape3D.new()
		c.radius = g[0]
		c.height = g[1]
		formen.append([c, g[2] + Vector3(0, g[1] * 0.5, 0)])
	for i in TON_W.size():
		var c := CylinderShape3D.new()
		c.radius = 0.3
		c.height = 1.6
		formen.append([c, ort(TON_W[i], TON_R) + Vector3(0, 0.8, 0)])
	for f in formen:
		var cs := CollisionShape3D.new()
		cs.shape = f[0]
		cs.position = f[1]
		body.add_child(cs)
	var r := {"n": n, "stoffe": [], "ton": [], "ton_n": [], "olme": [], "rosen": [], "fest": 0, "hell": 1.0}
	raum.append(r)
	if not multiplayer.is_server():
		req_fest.rpc_id(1, k)
	if headless:
		return
	n.visible = false
	fels.set_shader_parameter("moos", MOOS[k])
	_teil(n, "GBoden%d" % k, Vector3.ZERO, 0.0, fels)  # flache Steine und Moos auf dem Boden
	var rng := RandomNumberGenerator.new()
	rng.seed = 1960 + k
	for g in 3:
		var st := _stoff(1.5, g * 2.1)
		r.stoffe.append(st)
		_teil(n, "GFaeden%d%d" % [k, g], Vector3.ZERO, 0.0, st)
	var mitte := _stoff(1.2)
	r.stoffe.append(mitte)
	_teil(n, "GMitte%d" % k, Vector3.ZERO, 0.0, mitte, 1.15)
	for i in TON_W.size():
		var st := _stoff(0.8, i * 1.2)
		var p := ort(TON_W[i], TON_R)
		r.ton.append(st)
		r.ton_n.append(_teil(n, "GTon%d" % k, p, atan2(p.x, p.z), st, 1.35 - 0.11 * i))
	var hp := ort(HOER_W, TON_R)
	_teil(n, "GHoeren", hp, atan2(-hp.x, -hp.z), mitte, 1.1)
	for i in 9:
		var w := 26.0 + i * 38.5
		if absf(w - 180.0) > 24.0:
			_teil(n, "GPilze%d" % k, ort(w, rng.randf_range(8.9, 9.8)), rng.randf() * TAU, mitte, rng.randf_range(0.8, 1.35))
	for i in 7:
		_teil(n, "GKristall%d" % k, ort(44.0 + i * 45.0 + (0.0 if i < 3 else 12.0), 10.3), rng.randf() * TAU, mitte, rng.randf_range(0.8, 1.3))
	for i in 5:
		r.rosen.append(_teil(n, "GRose", ort(i * 72.0 + 20.0, 3.6 + 0.5 * (i % 2)) + Vector3(0, -0.11, 0), rng.randf() * TAU, mitte, rng.randf_range(0.8, 1.1)))
	for i in 2:
		r.olme.append(_teil(n, "GOlm", Vector3.ZERO, 0.0, mitte, 0.9 - 0.25 * i))
	r.bild = _stoff(0.12)
	_teil(n, "GBild%d" % k, Vector3(0, 1.75, -10.75), 0.0, r.bild, 1.15)
	var wasser := MeshInstance3D.new()
	wasser.mesh = main._cyl(5.25, 5.25, 0.02, 28)
	wasser.material_override = main.water_mat(0.0)
	wasser.position.y = -0.14
	wasser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(wasser)
	# Tageslicht durch das Loch in der Decke
	var ke := CylinderMesh.new()
	ke.top_radius = 1.7
	ke.bottom_radius = 2.9
	ke.height = 9.0
	ke.cap_top = false
	ke.cap_bottom = false
	var ks := Shader.new()
	ks.code = STRAHL
	var km := ShaderMaterial.new()
	km.shader = ks
	var kegel := MeshInstance3D.new()
	kegel.mesh = ke
	kegel.material_override = km
	kegel.position.y = 4.6
	kegel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(kegel)
	# von innen: der Wasserfall vor dem Ausgang
	var fall := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.8, 6.0)
	pm.orientation = PlaneMesh.FACE_Z
	fall.mesh = pm
	var fs := Shader.new()
	fs.code = main.FALL_SHADER
	var fm := ShaderMaterial.new()
	fm.shader = fs
	fall.material_override = fm
	fall.position = Vector3(0, 2.7, 10.7)
	fall.rotation.y = PI
	n.add_child(fall)
	for l in [[Vector3(0, 3.0, 0), FARBE[k], 2.6, 17.0], [Vector3(0, 7.2, 0), Color(1.0, 0.92, 0.75), 2.2, 10.0], [Vector3(0, 2.2, -8.4), Color(1.0, 0.8, 0.45), 1.6, 5.0], [Vector3(0, 2.6, 9.2), Color(0.55, 0.8, 1.0), 1.8, 6.0]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.light_specular = 0.0  # sonst klebt ein greller Fleck auf dem Wasser
		o.omni_range = l[3]
		n.add_child(o)
		if not r.has("licht"):
			r.licht = o
	var fk2 := CPUParticles3D.new()  # Glühwürmchen in der Luft
	fk2.amount = 36
	fk2.lifetime = 6.0
	fk2.preprocess = 6.0
	fk2.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fk2.emission_box_extents = Vector3(7.5, 2.0, 7.5)
	fk2.gravity = Vector3.ZERO
	fk2.direction = Vector3.UP
	fk2.spread = 180.0
	fk2.initial_velocity_min = 0.1
	fk2.initial_velocity_max = 0.35
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.045
	fk2.mesh = bm
	var fst := StandardMaterial3D.new()
	fst.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fst.albedo_color = FARBE[k].lightened(0.5)
	fk2.material_override = fst
	fk2.position.y = 2.4
	n.add_child(fk2)


func _hier() -> int:
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp) or lp.global_position.z < main.minen2.GROTTE_Z - 50.0:
		return -1
	return main.cave_of(lp.global_position)


func _process(delta: float) -> void:
	if headless or not main.in_game:
		return
	var hier := _hier()
	for k in raum.size():
		var r: Dictionary = raum[k]
		r.n.visible = k == hier
		if k != hier:
			continue
		var t := Time.get_ticks_msec() * 0.001
		var fest: bool = Time.get_ticks_msec() < int(r.fest)
		r.hell = move_toward(r.hell, 2.6 if fest else 1.0, delta * 0.8)
		for g in r.stoffe.size():
			r.stoffe[g].set_shader_parameter("glut", (1.5 if g < 3 else 1.2) * r.hell)
		for i in r.ton.size():
			var gl: float = r.ton[i].get_shader_parameter("glut")
			r.ton[i].set_shader_parameter("glut", move_toward(gl, 0.8 * r.hell, delta * 4.0))
			r.ton_n[i].rotation.z = sin(t * 14.0 + i) * 0.05 * clampf(gl - 0.8 * r.hell, 0.0, 2.0)
		r.bild.set_shader_parameter("glut", clampf((r.hell - 1.0) * 1.1, 0.12, 1.8))
		r.licht.light_energy = 2.6 * r.hell
		for i in r.olme.size():
			var a: float = -t * (0.32 + 0.1 * i) + i * PI
			var sprung: float = absf(sin(t * 2.2 + i * 1.3)) * 0.75 if fest else 0.0
			var o: Node3D = r.olme[i]
			o.position = Vector3(cos(a) * (3.1 - 0.4 * i), -0.17 + sprung, sin(a) * (3.1 - 0.4 * i))
			o.rotation = Vector3(cos(t * 2.2 + i * 1.3) * 0.5 if fest else 0.0, -a + sin(t * 3.0 + i) * 0.16, 0)
		for i in r.rosen.size():
			r.rosen[i].position.y = -0.11 + sin(t * 1.1 + i) * 0.02


# ---------------------------------------------------------------- [E]

func target(p: Vector3) -> Array:
	var k: int = main.cave_of(p)
	if k < 0 or k >= N or p.z < main.minen2.GROTTE_Z - 50.0:
		return []
	if main._flat(p).distance_to(main._flat(hoer_pos(k))) < 0.9:
		return ["c3", self, "hoeren", k]
	for i in TON_W.size():
		if main._flat(p).distance_to(main._flat(ton_pos(k, i))) < 0.9:
			return ["c3", self, "ton", k, i]
	return []


func prompt(t: Array) -> String:
	if t[2] == "hoeren":
		return "[E] Dem Hörstein zuhören"
	return "[E] Glockenblume anstoßen" if int(t[3]) == 0 else "[E] Klangkristall anstoßen"


func use(t: Array) -> void:
	if t[2] == "hoeren":
		req_hoeren.rpc_id(1, int(t[3]))
	else:
		req_ton.rpc_id(1, int(t[3]), int(t[4]))


## Vier Töne, jeden Tag neu
func melodie(k: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("grotte%d/%d" % [k, main.minen2._day()])
	var m := []
	while m.size() < 4:
		var i := rng.randi() % TON_W.size()
		if m.is_empty() or m[-1] != i:
			m.append(i)
	return m


@rpc("any_peer", "call_local", "reliable")
func req_hoeren(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= N or Time.get_ticks_msec() < spielt_bis:
		return
	if not await main.netzwelt.war_bei(main._sender(), hoer_pos(k), 3.2):
		return
	spielt_bis = Time.get_ticks_msec() + 2600
	folge[k] = []
	vorspielen.rpc(k, melodie(k))


@rpc("any_peer", "call_local", "reliable")
func req_ton(k: int, i: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= N or i < 0 or i >= TON_W.size():
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, ton_pos(k, i), 3.2):
		return
	ton_fx.rpc(k, i)
	if anschlag(k, i):
		fest_fx.rpc(k)
		var lied: Dictionary = main.prog.get("grotte_lied", {})
		var key := "%s/%d" % [main._pname(s), k]
		if not lied.has(key):  # nur beim ersten Mal, danach ist das Leuchten die Belohnung
			lied[key] = true
			main.prog["grotte_lied"] = lied
			main._give(s, str(main.ETAGEN[k].rare), 1)
			main._tell(s, "Die Grotte singt mit! Sie schenkt dir 1 %s." % main.ITEMS[str(main.ETAGEN[k].rare)].name)


## Gastgeber: true, sobald die letzten vier Töne die Melodie sind
func anschlag(k: int, i: int) -> bool:
	folge[k] = (folge[k] + [i]).slice(-4)
	if folge[k] != melodie(k):
		return false
	folge[k] = []
	return true


@rpc("authority", "call_local", "reliable")
func vorspielen(k: int, m: Array) -> void:
	if _hier() != k:
		return
	main.play_sfx("funkeln", hoer_pos(k), -8.0)
	for i in m:
		await get_tree().create_timer(0.55).timeout
		ton_fx(k, int(i))
	if main.in_game and _hier() == k:
		main.notify_local("Spiel die vier Töne nach! Achte darauf, was leuchtet.")


@rpc("authority", "call_local", "reliable")
func ton_fx(k: int, i: int) -> void:
	if _hier() != k or i < 0 or i >= TON_W.size():
		return
	var p := ton_pos(k, i) + Vector3(0, 1.2, 0)
	main.play_sfx("marimba" if k == 0 else "glocke", p, -3.0 if k == 0 else -8.0, STIMMUNG[i])
	if headless:
		return
	raum[k].ton[i].set_shader_parameter("glut", 3.6)
	main.chips(p, FARBE[k].lightened(0.4), 8)


@rpc("authority", "call_local", "reliable")
func fest_fx(k: int, rest := FEST_S) -> void:
	if k < 0 or k >= raum.size():
		return
	raum[k].fest = Time.get_ticks_msec() + int(rest * 1000.0)
	if _hier() != k or rest < FEST_S:
		return
	main.play_sfx("fanfare", null, -9.0, 1.15)
	main.notify_local("Die Grotte wacht auf! Schau dir die Wand über der Truhe an.")


## Wer dazukommt, fragt nach, sobald die Grotte bei ihm steht, und sieht den Rest vom Fest
@rpc("any_peer", "call_remote", "reliable")
func req_fest(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= raum.size():
		return
	var rest := (int(raum[k].fest) - Time.get_ticks_msec()) / 1000.0
	if rest > 0.0:
		fest_fx.rpc_id(multiplayer.get_remote_sender_id(), k, rest)


func selbsttest() -> Array:
	var f := []
	for k in N:
		var m := melodie(k)
		if m.size() != 4 or m != melodie(k):
			f.append("grotte198 melodie %s" % [m])
		folge[k] = []
		anschlag(k, (int(m[0]) + 1) % TON_W.size())  # ein falscher Ton vorher stört nicht
		for i in 4:
			if anschlag(k, m[i]) != (i == 3):
				f.append("grotte198 ton %d" % i)
		if target(hoer_pos(k)).size() != 4 or target(ton_pos(k, 2)) != ["c3", self, "ton", k, 2]:
			f.append("grotte198 ziel")
		if main.minen2.target(main.minen2.grotte(k) + main.minen2.TRUHE) != ["minen2", "truhe", k] or main.minen2.target(main.minen2.grotte(k) + main.minen2.RAUS) != ["minen2", "raus", k]:
			f.append("grotte198 truhe oder ausgang")
	for o in [[main.minen2.grotte(0), "grotte"], [main.cave_center(1), "mine"], [main.INSELN[3].pos, "inseln"], [main.CENTER, ""]]:
		if main.minikarte.wo(o[0]) != o[1]:
			f.append("minikarte ort %s %s" % [o[1], main.minikarte.wo(o[0])])
	return f
