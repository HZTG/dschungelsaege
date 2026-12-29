extends Node
## Runde 212: Wetter, das man merkt. Regen in drei Schichten, Spritzer, fliegende Blätter, Wind, der Bäume und Gras biegt, dunkler Himmel, Donner.
## Es fängt mit Wind an, dann wird es dunkel, dann schüttet es. Beim Aufklaren hört erst der Regen auf, dann wird es hell, zuletzt legt sich der Wind.
## Nur Bild und Ton bei jedem selbst, nichts davon ist gefährlich. Regen, Spritzer und Blätter sind ein einziges Netz, das die Grafikkarte bewegt
## (shaders/regen.gdshader). Das ist billiger als die 300 Tropfen, die am Handy vorher der Prozessor gerechnet hat.

## Stücke je Schicht: nah, mittel, weit, Spritzer, Blätter
const MENGE := [500, 1100, 900, 260, 90]
const MENGE_HANDY := [200, 420, 320, 80, 30]
const ANSTIEG := {"wind": 0.2, "dunkel": 0.15, "regen": 0.17}   # je Sekunde
const ABKLINGEN := {"wind": 0.09, "dunkel": 0.12, "regen": 0.14}

var main: Node
var regen := 0.0
var wind := 0.0
var dunkel := 0.0
var richtung := Vector2(1, 0)   # bleibt stehen, solange der Wind weht: sonst springen die Wellen im Wald
var netz: MeshInstance3D
var stoff: ShaderMaterial
var im_freien := false
var takt := 0.0
var dach_takt := 0.0
var donner_t := 5.0
var wind_t := 0.0
var headless := DisplayServer.get_name() == "headless"


func _ready() -> void:
	if headless:
		return
	stoff = ShaderMaterial.new()
	stoff.shader = preload("res://shaders/regen.gdshader")
	netz = MeshInstance3D.new()
	netz.mesh = _netz(MENGE_HANDY if main.mobile else MENGE)
	netz.material_override = stoff
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	netz.custom_aabb = AABB(Vector3(-5000, -100, -5000), Vector3(10000, 400, 10000))
	netz.visible = false
	main.add_child(netz)


static func _netz(menge: Array) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 212
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in menge.size():
		for i in int(menge[s]):
			var z := Vector3(rng.randf(), rng.randf(), rng.randf())  # Zufall statt Ort, den rechnet der Stoff
			st.set_uv2(Vector2(s, (i + 0.5) / float(menge[s])))
			for e in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]:
				st.set_uv(e)
				st.add_vertex(z)
	st.index()
	return st.commit()


## Was gerade kommen soll: [Regen, Wind, Dunkelheit] je 0..1
func ziel() -> Array:
	match main.world_event:
		"gewitter":
			return [1.0, 1.0, 1.0]
		"regen":
			return [0.9, 0.7, 0.7]
	var d: Node = main.draussen
	if d == null:
		return [0.0, 0.0, 0.0]
	if d.wald.sturm > 0.9:  # am Mega-Baum machen waldzonen.gd und grossmomente.gd ihr Licht selbst
		return [1.0, 0.8, 0.0]
	if main.grossmomente and main.grossmomente.regnet():
		return [1.0, 0.5, 0.0]
	if d.klima.regnet() and not (main.grossmomente and main.grossmomente.still()):
		var s := schauer(d.klima.tage(), int(main.day_time * 3.0))
		return [s, s * 0.7, s * 0.7]
	return [0.0, 0.0, 0.0]


## Jeder Schauer ist anders stark, bei allen Spielern gleich
static func schauer(tag: int, nr: int) -> float:
	return 0.6 + 0.4 * float(absi(hash(Vector2i(tag, nr))) % 100) / 100.0


## Ein Schritt weiter zum Ziel: anschwellen und aufklaren der Reihe nach
func schritt(z: Array, delta: float) -> void:
	if wind <= 0.001 and z[1] > 0.0 and main.welt3:
		richtung = Vector2.from_angle(main.welt3.wind_dir)
	var auf: bool = z[0] > regen
	wind = move_toward(wind, z[1] if auf or regen < 0.4 or z[1] > wind else wind, delta * (ANSTIEG.wind if z[1] > wind else ABKLINGEN.wind))
	dunkel = move_toward(dunkel, z[2] if z[2] > dunkel or regen < z[0] + 0.35 else dunkel, delta * (ANSTIEG.dunkel if z[2] > dunkel else ABKLINGEN.dunkel))
	regen = move_toward(regen, z[0] if not auf or dunkel >= z[2] * 0.45 else regen, delta * (ANSTIEG.regen if auf else ABKLINGEN.regen))


func still() -> bool:
	return regen <= 0.0 and wind <= 0.0 and dunkel <= 0.0


## Ändert sich der Himmel gerade? (dann rechnet main das Licht am Handy etwas öfter)
func wandelt() -> bool:
	return dunkel > 0.0 and not is_equal_approx(dunkel, ziel()[2])


## Hört und sieht man den Regen hier? 0..1
func nass() -> float:
	return regen if im_freien and not flocken() else 0.0


## Runde 217: im Winter vom Camp schneit es, statt zu regnen
func flocken() -> bool:
	return main.funktionen.campjahr.jahreszeit() == 3 or main.local_player and main.funktionen.wintertal.innen(main.local_player.global_position)


func _process(delta: float) -> void:
	if not main.in_game:
		if not still():
			regen = 0.0
			wind = 0.0
			dunkel = 0.0
			_zeigen()
		return
	var z := ziel()
	if still() and z[0] + z[1] + z[2] <= 0.0:
		if netz and netz.visible:
			_zeigen()
		return
	schritt(z, delta)
	if headless:
		return
	takt -= delta
	if takt <= 0.0:
		takt = 0.1
		_zeigen()
	_ton(delta)


func _zeigen() -> void:
	if headless:
		return
	var lp: Node3D = main.local_player
	var da: bool = main.in_game and lp != null and is_instance_valid(lp)
	# unter Tage und im Mega-Baum regnet es nicht, auf der Winterinsel schneit es
	im_freien = da and main.cave_of(lp.global_position) < 0 and not (main.draussen and (main.draussen.spaet.dinge[25].drinnen() or main.draussen.insel.winterlich()))
	var soll: bool = im_freien and (regen > 0.0 or wind > 0.05)
	if netz.visible != soll:
		netz.visible = soll
	var weht := wind if im_freien else 0.0
	var s := Vector4(richtung.x, richtung.y, weht, 0.0)
	for m: ShaderMaterial in [main.leaf_shader, main.bark_shader, main.unterholz.stoff]:
		m.set_shader_parameter("sturm", s)
	if main.draussen and main.draussen.klima.pf_mat:
		main.draussen.klima.pf_mat.set_shader_parameter("regen", nass())
	if not soll:
		return
	stoff.set_shader_parameter("regen", regen)
	stoff.set_shader_parameter("flocken", float(flocken()))
	stoff.set_shader_parameter("wind", wind)
	stoff.set_shader_parameter("richtung", richtung)
	stoff.set_shader_parameter("hell", main.licht_hell * (1.0 - 0.45 * dunkel))
	if lp.is_on_floor():
		stoff.set_shader_parameter("boden", lp.global_position.y)
	dach_takt -= 0.1
	if dach_takt <= 0.0:
		dach_takt = 0.4
		var kopf: Vector3 = lp.global_position + Vector3(0, 1.9, 0)
		var q := PhysicsRayQueryParameters3D.create(kopf, kopf + Vector3(0, 9, 0))
		q.exclude = [lp.get_rid()]
		var unter: bool = not lp.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		stoff.set_shader_parameter("dach", Vector4(kopf.x, kopf.y, kopf.z, 4.0 if unter else 0.0))


## main._event_visuals: Himmel, Sonne und Dunst. Nachts wird es kaum dunkler, man muss die Wege noch sehen
func licht() -> void:
	if main.funktionen:
		main.funktionen.wintertal.luft(lerpf(0.25, 1.0, main.licht_hell))
	main.sky_res.sturm = dunkel
	if dunkel <= 0.0 or not im_freien:
		return
	var tag: float = main.licht_hell
	var k := dunkel * lerpf(0.45, 1.0, tag)
	var hell := lerpf(0.4, 1.0, tag)
	main.sun.light_energy *= 1.0 - 0.68 * k
	main.env_res.ambient_light_energy *= 1.0 - 0.32 * k
	var sk = main.sky_res
	sk.sky_top_color = sk.sky_top_color.lerp(Color(0.15, 0.17, 0.22) * hell, 0.9 * dunkel)
	sk.sky_horizon_color = sk.sky_horizon_color.lerp(Color(0.34, 0.37, 0.42) * hell, 0.9 * dunkel)
	sk.sky_cover_modulate = Color(1, 1, 1, sk.sky_cover_modulate.a * (1.0 - dunkel))  # keine Sterne hinter den Wolken
	sk.ground_horizon_color = sk.sky_horizon_color
	main.env_res.fog_light_color = main.env_res.fog_light_color.lerp(Color(0.33, 0.37, 0.42) * hell, 0.85 * dunkel)


## welt2.licht: der Regen verschluckt die Ferne
func dunst() -> float:
	return 0.009 * regen if im_freien else 0.0


func _ton(delta: float) -> void:
	if not im_freien:
		return
	wind_t -= delta
	if wind > 0.25 and wind_t <= 0.0:
		wind_t = randf_range(3.5, 6.0)
		main.play_sfx("z_wind", null, lerpf(-16.0, -5.0, wind), randf_range(0.8, 1.05))
	if main.world_event != "gewitter" or dunkel < 0.5:
		return
	donner_t -= delta
	if donner_t <= 0.0:
		donner_t = randf_range(7.0, 13.0)
		if not main.cfg.sanft and not main.mobile:  # Wetterleuchten: am Handy müsste der Himmel dafür jedes Bild neu gerechnet werden
			main.event_flash = 0.4
		get_tree().create_timer(randf_range(0.6, 2.4)).timeout.connect(_grollen)


func _grollen() -> void:
	if main.in_game and im_freien:
		main.play_sfx("donner", null, randf_range(-9.0, -5.0), randf_range(0.65, 0.85))


## handyformen.gd: einmal hinter dem Ladebild zeigen, sonst übersetzt das Handy den Stoff erst beim ersten Regen
func probe(p: Vector3) -> Node3D:
	var n: MeshInstance3D = netz.duplicate()
	n.visible = true
	var pf := MeshInstance3D.new()
	pf.mesh = main.draussen.klima.pfuetzen[0].mesh
	pf.material_override = main.draussen.klima.pf_mat
	n.add_child(pf)
	main.add_child(n)
	pf.global_position = p
	return n


## Bilder: sofort mitten im Wetter stehen (--wetterbild)
func sofort(z: Array) -> void:
	if main.welt3:
		richtung = Vector2.from_angle(main.welt3.wind_dir)
	regen = z[0]
	wind = z[1]
	dunkel = z[2]
	_zeigen()


func selbsttest() -> Array:
	var f := []
	var alt := [regen, wind, dunkel]
	regen = 0.0
	wind = 0.0
	dunkel = 0.0
	var folge := []
	for i in 400:
		schritt([1.0, 1.0, 1.0], 0.1)
		for k in [["wind", wind], ["dunkel", dunkel], ["regen", regen]]:
			if k[1] >= 0.5 and not folge.has(k[0]):
				folge.append(k[0])
	if folge != ["wind", "dunkel", "regen"] or regen < 1.0 or wind < 1.0 or dunkel < 1.0:
		f.append("unwetter: schwillt falsch an %s %.2f %.2f %.2f" % [str(folge), regen, wind, dunkel])
	folge = []
	for i in 400:
		schritt([0.0, 0.0, 0.0], 0.1)
		for k in [["regen", regen], ["dunkel", dunkel], ["wind", wind]]:
			if k[1] <= 0.5 and not folge.has(k[0]):
				folge.append(k[0])
	if folge != ["regen", "dunkel", "wind"] or not still():
		f.append("unwetter: klart falsch auf %s %.2f %.2f %.2f" % [str(folge), regen, wind, dunkel])
	regen = alt[0]
	wind = alt[1]
	dunkel = alt[2]
	return f
