extends "res://einfallort.gd"
## Update 168 (w_37) Spiegel-Teich in Zone 4: im Wasser steht man selbst, aber uralt, mit riesigem weißen Bart, und winkt.
## Das Bild kommt aus einer eigenen kleinen Welt (SubViewport): dort steht nur das alte Ich am Ufer, die Kamera ist die eigene, am Wasser gespiegelt.
## Jeder sieht nur sich. Das Bild wird nur gerechnet, wenn man dicht dran ist. [E] = zurückwinken, dann sagt er etwas.
## Daten: prog.teich168 {Name: 1} (kleines Geschenk schon bekommen)

const PLATZ := AABB(Vector3(-3.0, 0, -3.0), Vector3(6.0, 3.0, 6.6))
const ZONE := 4
const HOCH := 0.14               # Wasserspiegel
const UFER := 3.05               # so weit von der Mitte steht das alte Ich
const NAH := 9.0
const SHADER := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D bild : source_color, filter_linear;
uniform float an = 0.0;
varying vec3 q;
void vertex() { q = VERTEX; }
void fragment() {
	float r = length(q.xz);
	float w = sin(r * 9.0 - TIME * 2.2) * 0.0035 + sin(q.x * 5.0 + TIME) * 0.002;
	vec3 tief = mix(vec3(0.10, 0.36, 0.42), vec3(0.24, 0.58, 0.62), smoothstep(0.5, 2.6, r));
	vec3 b = texture(bild, vec2(SCREEN_UV.x + w, 1.0 - SCREEN_UV.y + w)).rgb;
	float ring = smoothstep(0.985, 1.0, sin(r * 5.0 - TIME * 1.6)) * 0.18;
	ALBEDO = mix(tief, b, an * 0.86) + ring;
}"
const SAGT := [
	"Na, junger Mann mit dem kurzen Bart! Ich bin du. Nur mit mehr Rücken.",
	"Der Bart? Da wohnen inzwischen zwei Vögel drin.",
	"Iss mehr Bananen. Frag nicht, warum.",
	"Grüß Opa von mir. Er schuldet uns noch zwei Kokosnüsse.",
	"Ich habe heute schon einen Baum gefällt. Er war klein. Er war eine Blume.",
	"Weißt du noch, wo ich meine Brille hingelegt habe? Du legst sie bald irgendwo hin.",
	"Du winkst genau wie ich früher. Also wie du jetzt.",
	"Ein Rat von mir: Vergiss nie, was ich dir gerade... was wollte ich sagen?",
	"Ich gehe jetzt schlafen. Es ist schon halb sechs.",
]
const WEISS := Color(0.95, 0.95, 0.92)

var bild: SubViewport
var drin: Node3D
var auge: Camera3D
var ich := {}
var ich_key := ""
var wasser: ShaderMaterial
var blase: Label3D
var satz := -1
var wink_t := 0.0
var an := 0.0


func _init() -> void:
	_init_name("spiegelteich")
	wild = ZONE
	radius = 3.3
	titel = "Spiegel-Teich"


func bauen() -> void:
	node = Node3D.new()
	node.name = "SpiegelTeich"
	main.add_child(node)
	modell("TeichRing")
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.55
	cm.bottom_radius = 2.55
	cm.height = 0.02
	cm.radial_segments = 28
	mi.mesh = cm
	mi.position.y = HOCH - 0.01
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	wasser = ShaderMaterial.new()
	wasser.shader = Shader.new()
	wasser.shader.code = SHADER
	mi.material_override = wasser
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var form := CylinderShape3D.new()
	form.radius = 2.6
	form.height = 2.4
	cs.shape = form
	cs.position.y = 1.2
	body.add_child(cs)
	node.add_child(body)
	blase = fk.blase(node, 1.9)
	fk.verstecken(self)


func _welt_bauen() -> void:
	bild = SubViewport.new()
	bild.own_world_3d = true
	bild.render_target_update_mode = SubViewport.UPDATE_DISABLED
	bild.msaa_3d = Viewport.MSAA_2X
	add_child(bild)
	auge = Camera3D.new()
	auge.near = 0.05
	auge.far = 60.0
	bild.add_child(auge)
	auge.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.78, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.95, 1.0)
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	bild.add_child(we)
	var li := DirectionalLight3D.new()
	li.rotation = Vector3(-0.7, 0.5, 0)
	li.light_energy = 1.0
	bild.add_child(li)
	drin = Node3D.new()
	bild.add_child(drin)
	wasser.set_shader_parameter("bild", bild.get_texture())


## Das alte Ich in den Farben und mit dem Hut dieses Spielers
func _alt_bauen(p: Node) -> void:
	var d: Dictionary = main.look.data(p.player_name)
	var key := "%d %s" % [int(p.skin), str(d)]
	if key == ich_key:
		return
	ich_key = key
	if not ich.is_empty():
		ich.n.queue_free()
	ich = FIG.bauen(main, drin, "holz", Vector3.ZERO, 0.0, maxi(0, int(p.skin)))
	var weiss := StandardMaterial3D.new()
	weiss.albedo_color = WEISS
	weiss.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	for t in [ich.kopf]:
		_weiss(t, weiss)
	var b := MeshInstance3D.new()
	b.mesh = main.glb_mesh("res://models/look.glb", "Bart3")
	b.position = Vector3(0, -0.06, -0.05)
	b.scale = Vector3(1.75, 1.5, 1.5)
	(ich.kopf as Node3D).add_child(b)
	_weiss(b, weiss)
	var hut := int(d.get("hut", -1))
	if hut >= 0 and hut < main.look.HUETE.size():
		var h := MeshInstance3D.new()
		h.mesh = main.glb_mesh("res://models/look.glb", "Hut%d" % hut)
		h.position = Vector3(0, (0.2 + main.look.KOPF_TIEF) * main.look.KOPF - main.look.KOPF_TIEF, 0)
		h.scale = Vector3.ONE * main.look.KOPF
		(ich.kopf as Node3D).add_child(h)
	for m in ich.n.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = 0.0


func _weiss(mi: MeshInstance3D, m: Material) -> void:
	for si in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(si)
		if sm and sm.resource_name in ["Beard", "BeardLight"]:
			mi.set_surface_override_material(si, m)


func _process(delta: float) -> void:
	if not ort_da() or headless or main.local_player == null:
		return
	var p = main.local_player
	var l: Vector3 = main._flat(p.global_position) - node.position
	var nah: bool = l.length() < NAH
	an = move_toward(an, 1.0 if nah else 0.0, delta * 1.5)
	if an <= 0.0:
		if bild and bild.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			bild.render_target_update_mode = SubViewport.UPDATE_DISABLED
			wasser.set_shader_parameter("an", 0.0)
		return
	if bild == null:
		_welt_bauen()
	_alt_bauen(p)
	bild.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	wasser.set_shader_parameter("an", an)
	var gr: Vector2 = get_viewport().get_visible_rect().size
	var h := 300 if main.mobile else 480
	var soll := Vector2i(int(h * gr.x / maxf(1.0, gr.y)), h)
	if bild.size != soll:
		bild.size = soll
	# Kamera am Wasserspiegel gespiegelt; das Bild steht dann auf dem Kopf, der Shader dreht es zurück
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var t := c.global_transform
	var sp := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	auge.fov = c.fov
	auge.keep_aspect = c.keep_aspect
	auge.global_transform = Transform3D(Basis(sp.call(t.basis.x), -sp.call(t.basis.y), sp.call(t.basis.z)), Vector3(t.origin.x, 2.0 * HOCH - t.origin.y, t.origin.z))
	# Das alte Ich: am Ufer dort, wo man steht, und es schaut übers Wasser
	var ri := l.normalized() if l.length() > 0.1 else Vector3.BACK
	var u := Time.get_ticks_msec() * 0.001
	ich.n.position = node.position + ri * UFER
	ich.n.rotation.y = atan2(ri.x, ri.z)
	wink_t = maxf(0.0, wink_t - delta)
	var schnell := 9.0 if wink_t > 0.0 else 5.0
	ich.arm_r.rotation = Vector3(0, 0, 2.55 + sin(u * schnell) * 0.38)
	ich.arm_l.rotation = Vector3(0.25 + sin(u * 1.3) * 0.05, 0, -0.1)  # stützt sich, gut gelaunt
	if wink_t > 0.0:
		ich.arm_l.rotation = Vector3(0, 0, -2.55 - sin(u * schnell) * 0.38)
	ich.kopf.rotation = Vector3(0.12 + sin(u * 1.7) * 0.05, sin(u * 0.8) * 0.12, sin(u * 2.5) * 0.05)
	ich.k.position.y = absf(sin(u * 5.0)) * 0.05 * minf(1.0, wink_t)


@rpc("any_peer", "call_local", "reliable")
func req_winken() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or not spieler_nah(s, 8.0):
		return
	var d: Dictionary = main.prog.get_or_add("teich168", {})
	var wer: String = main._pname(s)
	if d.has(wer):
		return
	d[wer] = 1
	await get_tree().create_timer(5.0).timeout
	if main.in_game and main._player(s):
		main._give(s, "splitter", 5)
		main._tell(s, "Dein altes Ich wirft dir etwas aus dem Wasser zu: 5 Axt-Splitter. Er braucht sie nicht mehr.")


func target(_p: Vector3) -> Array:
	return ["winken"] if node and node.visible and fk.schaut(wo(Vector3(0, HOCH, 0)), 5.4, 0.62) else []


func prompt(_t: Array) -> String:
	return "[E] Zurückwinken" if wink_t <= 0.0 else ""


func use(_t: Array) -> void:
	if wink_t > 0.0:
		return
	wink_t = 3.0
	main.req_emote.rpc_id(1, 0)
	req_winken.rpc_id(1)
	satz = (satz + 1) % SAGT.size() if satz >= 0 else 0
	main.play_sfx("spritz", node.global_position, -8.0, 0.8)
	sagt({"n": node, "blase": blase}, 1.9, SAGT[satz], 5.0)


func selbsttest() -> Array:
	return ["spiegelteich Shader fehlt"] if wasser == null or wasser.shader == null else []


func posen() -> void:
	for d in [["teich", Vector3(0, 0, -4.1), 0.0], ["teich_ganz", Vector3(-4.5, 0, -6.0), 0.0]]:
		main.shot_posen.append([d[0], func():
			main.day_time = 0.45
			main._pose(wo(d[1]), wo(Vector3.ZERO), -0.62 if d[0] == "teich" else -0.3)
			await get_tree().create_timer(2.0).timeout
			use([])
			await get_tree().create_timer(0.8).timeout])
