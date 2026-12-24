extends Node
## megawelt186: der Mega-Baum am Horizont. Von der ersten Minute an, aus jeder Zone, immer im Norden. EIN Netz, ein Material, kein Schatten.
## Er steht höchstens WEIT m vor der Kamera (dort wird sonst nichts mehr gezeichnet, darum verdeckt er nie einen Baum oder ein Haus)
## und ist so groß wie hoehe() sagt: mit jedem Kapitel höher und klarer. Ab AB m steht er genau auf dem echten Baum. Von BLEIBT
## bis WEG m löst er sich in Pünktchen auf, dahinter ist dann schon der echte zu sehen.
## Regung nach jedem Kapitel (megawelt.gd): eine helle Welle läuft durchs Harz, er schwankt, Vögel steigen auf.

const GLB := "res://models/mega_fern.glb"
const NETZ := "MegaFern"
const H := 172.0
const AB := 300.0
const BLEIBT := 165.0        # so nah steht noch das Fernbild: weiter weg wäre der echte im Zonen-Nebel nur ein fahler Schatten
const WEG := 115.0
const ECHT := 185.0          # so weit ist der echte zu sehen
const WEIT := 345.0
const VOEGEL := 26

var main: Node
var w: Node                  # waldzonen.gd
var node: MeshInstance3D
var mat: ShaderMaterial
var stufe := -1.0            # Kapitel, weich nachgeführt
var takt := 0
var film := false            # Opas Film zeigt sein eigenes, näheres Bild (anfang.gd)
var regung_t := -1.0
var schwarm: MultiMeshInstance3D


## So hoch steht er im Bild (Höhe durch Abstand). Ab AB stimmt es genau mit dem echten überein
func hoehe(ab: float, st := -1.0) -> float:
	if ab < AB:
		return H / ab  # hier steht er in echter Größe auf dem echten
	if st < 0.0:
		st = maxf(stufe, 0.0)
	return H / AB * pow(AB / ab, lerpf(0.2, 0.02, clampf(st / 5.0, 0.0, 1.0)))


## Netz mit dem Fern-Stoff, auch für Opas Film, damit überall derselbe Baum steht
func bild() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, NETZ)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/megafern.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.extra_cull_margin = 60.0
	return mi


func kapitel_stufe() -> float:
	return 5.0 if main.won else clampf(float(main.unlocked_zone - 1) / 5.0, 0.0, 4.6)


func lauf(delta: float, da: bool) -> void:
	if not da or film:
		if node:
			node.visible = false
		return
	if node == null:
		node = bild()
		node.name = "MegaFern"
		main.add_child(node)
		mat = node.material_override
		stufe = kapitel_stufe()
		for mi in main.specials[0].node.find_children("*", "MeshInstance3D", true, false):  # der echte übernimmt erst nah dran
			if mi.visibility_range_end <= 0.0 or mi.visibility_range_end > ECHT:
				mi.visibility_range_end = ECHT
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	stufe = move_toward(stufe, kapitel_stufe(), delta * 0.12)
	var mp: Vector3 = main._flat(main.mega_pos())
	var weg: Vector3 = mp - main._flat(cam.global_position)
	var d := weg.length()
	node.visible = d > WEG
	if node.visible:
		var stell := minf(d, WEIT)
		var x := Transform3D(Basis(Vector3.UP, float(main.specials[0].node.global_rotation.y)).scaled(Vector3.ONE * (hoehe(d) * stell / H)), main._flat(cam.global_position) + weg.normalized() * stell)
		if regung_t >= 0.0:
			x.basis = x.basis * Basis(Vector3.BACK, sin(regung_t * 2.1) * 0.02 * maxf(0.0, 1.0 - regung_t / 14.0))
		node.global_transform = x
		takt += 1
		if takt % 3 == 0 or regung_t >= 0.0:
			mat.set_shader_parameter("luft", main.env_res.fog_light_color)
			mat.set_shader_parameter("tag", main.licht_hell)
			var dunst := lerpf(0.1, lerpf(0.52, 0.3, clampf(stufe / 5.0, 0.0, 1.0)), smoothstep(AB, 1450.0, d))
			# bis der echte dazukommt, im selben Nebel wie er: sonst schaut ein fahler Stamm aus einer kräftigen Krone
			mat.set_shader_parameter("dunst", lerpf(1.0 - exp(-main.env_res.fog_density * d), dunst, smoothstep(ECHT, 280.0, d)))
			mat.set_shader_parameter("aus", 1.0 - smoothstep(WEG, BLEIBT, d))
			mat.set_shader_parameter("blitz", w.blitz * 0.5)
			mat.set_shader_parameter("bluete", 1.0 if main.won else 0.0)
	if regung_t >= 0.0:
		regung_t += delta
		mat.set_shader_parameter("puls", fmod(regung_t, 3.2) / 2.4 if regung_t < 9.6 else -1.0)
		_vogel_zug()
		if regung_t > 16.0:
			regung_t = -1.0
			schwarm.visible = false


## alle: er rührt sich
func regung() -> void:
	if node == null:
		return
	regung_t = 0.0
	if schwarm == null:
		_schwarm_bauen()
	schwarm.visible = true


## zwei Flügel, der Knick in der Mitte schlägt im Stoff
func _schwarm_bauen() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		for p in [Vector3(0, 0, -0.5), Vector3(s * 1.3, 0, 0.15), Vector3(0, 0, 0.35)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;\nuniform vec4 c : source_color = vec4(0.2, 0.16, 0.24, 1.0);\nvoid vertex() { VERTEX.y += abs(VERTEX.x) * sin(TIME * 11.0 + float(INSTANCE_ID) * 1.7) * 0.7; }\nvoid fragment() { ALBEDO = c.rgb; }"
	var m := ShaderMaterial.new()
	m.shader = sh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = VOEGEL
	schwarm = MultiMeshInstance3D.new()
	schwarm.multimesh = mm
	schwarm.material_override = m
	schwarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	schwarm.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 300, 1000))
	main.add_child(schwarm)


## Sie steigen vor dem Umriss auf und ziehen über den Kopf des eigenen Spielers weg
func _vogel_zug() -> void:
	var lp = main.local_player
	if schwarm == null or lp == null:
		return
	var hin: Vector3 = (main._flat(main.mega_pos()) - main._flat(lp.global_position)).normalized()
	var quer := hin.cross(Vector3.UP)
	schwarm.global_position = main._flat(lp.global_position)
	var f := regung_t / 15.0
	for i in VOEGEL:
		var a := float(i)
		var t := clampf(f * 1.15 - 0.006 * a, 0.0, 1.0)
		var p := hin * lerpf(150.0, -70.0, t) + quer * (sin(a * 2.4) * 26.0 + 14.0 * sin(t * 3.0 + a * 0.3)) + Vector3(0, lerpf(6.0, 46.0, smoothstep(0.0, 0.4, t)) + 7.0 * sin(a * 1.9), 0)
		schwarm.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(-hin + quer * 0.2 * cos(t * 3.0 + a), Vector3.UP).scaled(Vector3.ONE * (0.8 + 0.3 * sin(a))), p))
