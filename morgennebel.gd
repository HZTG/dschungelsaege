extends "res://zielmodul.gd"
## Update 223: Morgennebel. An manchen Morgen liegt Nebel zwischen den Stämmen, die Sonne steht schräg darin, und bis zum Vormittag ist er weg.
## Billig: ein einziges MultiMesh mit N weichen Schwaden um den Spieler, kein Volumen-Nebel. Gleicher Tag = gleicher Nebel auf jedem Rechner.

const N := 22
const WEIT := [12.0, 40.0]
const SPAR := [[7, 0.6], [14, 0.85]]   # Grafik-Stufe Flüssig und Mittel: weniger Schwaden, dünner (jede kostet viele Bildpunkte)

var schwaden: MultiMeshInstance3D
var stoff := ShaderMaterial.new()
var staerke := 0.0             # 0..1, waldzonen.gd macht damit die Sonnenstrahlen heller, welt2.gd den Dunst dichter
var takt := 0.0
var i := 0


## Wie viel Nebel bringt dieser Morgen? 0 = keinen
static func morgen(tag: int) -> float:
	return [0.0, 0.6, 1.0][absi(hash(tag * 31 + 223)) % 3]


## Sonnenaufgang ist 0.25: er steigt im Dunkeln auf und löst sich am Vormittag auf
static func uhr(t: float) -> float:
	return smoothstep(0.2, 0.25, t) * (1.0 - smoothstep(0.33, 0.42, t))


func bauen() -> void:
	if headless:
		return
	stoff.shader = load("res://shaders/morgennebel.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.instance_count = N
	for k in N:
		mm.set_instance_transform(k, Transform3D(Basis(), Vector3(0, -500, 0)))
	schwaden = MultiMeshInstance3D.new()
	schwaden.multimesh = mm
	schwaden.material_override = stoff
	schwaden.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	schwaden.custom_aabb = AABB(Vector3(-3000, -50, -3000), Vector3(6000, 200, 6000))
	schwaden.visible = false
	add_child(schwaden)


func _process(delta: float) -> void:
	if schwaden == null or not main.in_game or main.local_player == null or not is_instance_valid(main.local_player):
		return
	takt -= delta
	if takt > 0.0:
		return
	takt = 0.12
	var pp: Vector3 = main.local_player.global_position
	var z: int = main.zone_at(pp)
	var ziel := uhr(main.day_time) * morgen(main.draussen.klima.tage())
	if z < 1 or main.cave_of(pp) >= 0 or main.draussen.klima.regnet() or main.world_event in ["regen", "gewitter", "nebel"]:
		ziel = 0.0
	staerke = move_toward(staerke, ziel, 0.03)
	schwaden.visible = staerke > 0.01
	if not schwaden.visible:
		return
	var spar: Array = SPAR[main.cfg.quality] if int(main.cfg.quality) < SPAR.size() else [N, 1.0]
	schwaden.multimesh.visible_instance_count = spar[0]
	stoff.set_shader_parameter("dicht", 0.62 * staerke * float(spar[1]))
	stoff.set_shader_parameter("sonne", main.sun.global_basis.z)
	for k in 3:
		_legen(pp)


## Eine Schwade, die hinter einem liegt, kommt vorn wieder in den Wald
func _legen(pp: Vector3) -> void:
	i = (i + 1) % schwaden.multimesh.visible_instance_count
	var hier: Vector3 = main._flat(pp)
	if schwaden.multimesh.get_instance_transform(i).origin.distance_to(hier) < WEIT[1] + 4.0:
		return
	var w := randf() * TAU
	var p := hier + Vector3(cos(w), 0, sin(w)) * randf_range(WEIT[0], WEIT[1])
	if main.zone_at(p) < 1:
		return
	p.y = -0.3
	schwaden.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(randf_range(11.0, 19.0), randf_range(2.6, 4.6), 1)), p))


func dunst() -> float:
	return 0.006 * staerke


func selbsttest() -> Array:
	var f := []
	var tage := [0, 0]
	for t in 60:
		tage[int(morgen(t) > 0.0)] += 1
	if tage[0] < 8 or tage[1] < 20:
		f.append("morgennebel: %d Tage ohne, %d mit" % tage)
	if uhr(0.5) > 0.0 or uhr(0.1) > 0.0 or uhr(0.29) < 0.99:
		f.append("morgennebel: falsche Uhrzeit")
	return f


func posen() -> void:
	for zz in [[1, 0.27], [2, 0.3], [5, 0.32], [1, 0.45]]:
		main.shot_posen.append(["nebel_z%d_%02d" % [zz[0], int(zz[1] * 100)], func():
			main.unlocked_zone = maxi(main.unlocked_zone, zz[0])
			main.world_event = ""
			main.draussen.klima.force = "trocken"
			while morgen(main.draussen.klima.tage()) < 1.0:
				main.prog.get_or_add("klima", {})["tage"] = main.draussen.klima.tage() + 1
			main.day_time = zz[1]
			var r: float = lerpf(main.ZR[zz[0] - 1], main.ZR[zz[0]], 0.5)
			var a: float = main.trail_angle(1, r)
			var o: Vector3 = main._at_q(a, r)
			var sonne: Vector3 = main.sun.global_basis.z * Vector3(1, 0, 1)
			main._pose(o, o + sonne.normalized() * 10.0, 0.08)
			main.zonen.sofort(o)
			await get_tree().create_timer(6.0).timeout
			main.day_time = zz[1]])
