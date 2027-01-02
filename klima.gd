extends Node
## Update 122 Regenzeit und Trockenzeit: je 2 Spieltage (2 x 12 Minuten), der Host zählt die Spieltage.
## Regenzeit:  Regenschauer, Pfützen, Wasser (Teiche, Meer) steigt, Bäume wachsen schneller nach,
##             Holz wird nass: unterwegs verkauft bringt es 15 % weniger, im Holzhof/an der Mühle trocknet es (dampft).
## Trockenzeit: Holz ist leicht (+2 Stämme im Rucksack) und bringt 10 % mehr, Staub in der Luft, gelbere Blätter.
## Nichts davon ist gefährlich: keine Flut, kein Feuer.
## Daten: main.prog.klima {tage}

var main: Node
var d: Node
const TAGE_PRO := 2
const NASS := 0.85
const TROCKEN := 1.1
const PLATZ_TROCKEN := 2
const WACHS_REGEN := 0.6
const BLATT := {"regen": Color(0.9, 1.06, 0.92), "trocken": Color(1.3, 1.05, 0.55)}
const PEGEL := {"regen": 0.18, "trocken": -0.12}

var force := ""          # nur Tests/Bilder: "regen" / "trocken"
var letzt_t := -1.0
var gezeigt := ""
var pegel := 0.0
var tick := 0.0
var pf_tick := 0.0
var pfuetzen: Array = []
var pf_mat: ShaderMaterial
var staub: CPUParticles3D
var nass_k := 0.0        # wie voll die Pfützen sind (0..1)
var dampf_t := 0.0


func tage() -> int:
	return int(main.prog.get("klima", {}).get("tage", 0))


func zeit() -> String:
	if force != "":
		return force
	return zeit_bei(tage())


func zeit_bei(tag: int) -> String:
	return "regen" if (tag / TAGE_PRO) % 2 == 1 else "trocken"


## Regnet es am Spieltag "tag" zur Tageszeit "dz"? (auch für die Vorhersage der Wetterstation)
func regen_bei(tag: int, dz: float) -> bool:
	var w: String = main.funktionen.wetterwette.heute() if main.funktionen and main.funktionen.wetterwette else ""
	if w != "":  # Tages-Wetter der Wetter-Wette, morgen ist noch ein Geheimnis
		return tag == tage() and w == "regen" and fmod(dz * 3.0 + tag * 0.37, 1.0) < 0.6
	return zeit_bei(tag) == "regen" and fmod(dz * 3.0 + tag * 0.37, 1.0) < 0.6


func regenzeit() -> bool:
	return zeit() == "regen"


## Schauer kommen und gehen, etwa 60 % der Regenzeit regnet es
func regnet() -> bool:
	var w: String = main.funktionen.wetterwette.heute() if main.funktionen and main.funktionen.wetterwette else ""
	if w != "":  # ab der Wetter-Wette gilt das Tages-Wetter der Tafel
		return w == "regen" and fmod(main.day_time * 3.0 + tage() * 0.37, 1.0) < 0.6
	return regenzeit() and fmod(main.day_time * 3.0 + tage() * 0.37, 1.0) < 0.6


func nass_mult(quelle: String) -> float:
	return NASS if regenzeit() and quelle != "rucksack" else 1.0


func trocken_mult() -> float:
	return TROCKEN if zeit() == "trocken" else 1.0


func extra_platz() -> int:
	return PLATZ_TROCKEN if zeit() == "trocken" else 0


func wachs_mult() -> float:
	return WACHS_REGEN if regenzeit() else 1.0


func blatt() -> Color:
	return BLATT[zeit()]


func uhr_text() -> String:
	return "  ·  " + ("Regenzeit" if regenzeit() else "Trockenzeit")


## Tage bis zum Wechsel (für die Karte)
func rest_tage() -> int:
	return TAGE_PRO - tage() % TAGE_PRO


func bauen() -> void:
	if d.headless():
		return
	pf_mat = ShaderMaterial.new()
	pf_mat.shader = preload("res://shaders/pfuetze.gdshader")
	var cm := _pfuetzen_netz()
	for i in 36:
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = pf_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		main.add_child(mi)
		pfuetzen.append(mi)
	staub = CPUParticles3D.new()
	staub.amount = 70
	staub.lifetime = 5.0
	staub.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	staub.emission_box_extents = Vector3(14, 2, 14)
	staub.direction = Vector3(1, 0.2, 0.3)
	staub.spread = 40.0
	staub.initial_velocity_min = 0.3
	staub.initial_velocity_max = 0.9
	staub.gravity = Vector3(0, -0.05, 0)
	staub.scale_amount_min = 0.5
	staub.scale_amount_max = 1.2
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.06, 0.06)
	staub.mesh = bm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.85, 0.72, 0.5, 0.55)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # ein Körnchen direkt vor dem Auge war ein großer gelber Kasten
	sm.distance_fade_min_distance = 1.2
	sm.distance_fade_max_distance = 3.5
	staub.material_override = sm
	staub.emitting = false
	main.add_child(staub)


func _process(delta: float) -> void:
	if not main.in_game:
		return
	if multiplayer.multiplayer_peer and multiplayer.is_server():
		if letzt_t >= 0.0 and main.day_time < letzt_t - 0.5:  # Mitternacht: neuer Spieltag
			var k: Dictionary = main.prog.get("klima", {})
			k["tage"] = int(k.get("tage", 0)) + 1
			main.prog["klima"] = k
			main.sync_prog.rpc(main.prog)
		letzt_t = main.day_time
	tick -= delta
	if tick > 0.0:
		return
	tick = 0.25
	var z := zeit()
	if z != gezeigt:
		var erst := gezeigt == ""
		gezeigt = z
		_blaetter()
		if not erst and force == "" and not d.headless():
			if z == "regen" and main.unwetter.flocken():
				main.show_banner("ES SCHNEIT", "Nasses Holz ist schwer: 2 Stämme weniger im Rucksack · im Holzhof trocknet es · Bäume wachsen schneller")
			elif z == "regen":
				main.show_banner("REGENZEIT", "Nasses Holz ist schwer: 2 Stämme weniger im Rucksack · im Holzhof trocknet es · Bäume wachsen schneller")
			else:
				main.show_banner("TROCKENZEIT", "Holz ist leicht: +2 Stämme im Rucksack · +10 % Geld")
	if d.headless():
		return
	var winter: bool = main.unwetter.flocken()
	var guss: float = 0.0 if winter else main.unwetter.regen  # Runde 212: auch Dschungelregen und Gewitter machen Pfützen, bei viel Regen schneller
	nass_k = move_toward(nass_k, 1.0 if guss > 0.3 else (0.6 if regenzeit() and not winter else 0.0), 0.25 / 40.0 * (1.0 + 2.0 * guss))
	pegel = move_toward(pegel, PEGEL[z], 0.25 / 60.0)
	for w in main._water_mats:
		if not w.begins_with("0.00"):  # Becken, Brunnen und Höhlen bleiben immer gleich voll
			(main._water_mats[w] as ShaderMaterial).set_shader_parameter("pegel", pegel)
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	staub.emitting = z == "trocken" and not regnet() and lp.global_position.y < 20.0
	if staub.emitting:
		staub.global_position = lp.global_position + Vector3(0, 1.5, 0)
	pf_tick -= 0.25
	if pf_tick <= 0.0:
		pf_tick = 1.0
		_pfuetzen(lp.global_position)
	dampf_t -= 0.25
	if regenzeit() and dampf_t <= 0.0 and main.holzhof and main.holzhof.node and main.holzhof.stapel > 0 \
			and lp.global_position.distance_to(main.holzhof.node.global_position) < 40.0:
		dampf_t = 0.75  # nasses Holz im Holzhof dampft beim Trocknen
		main.chips(main.holzhof.node.global_transform * Vector3(-2.35, 1.6 + 0.3 * main.holzhof.stapel / 4.0, 1.75), Color(0.92, 0.94, 0.97), 5)


func _blaetter() -> void:
	if main.leaf_shader == null:
		return
	var tint: Color = main.JZ_TINT[main.jahreszeit()] * blatt()
	main.leaf_shader.set_shader_parameter("tint", tint)


## Pfützen streamen: feste Plätze je 16-m-Feld um den Spieler, Größe wächst mit dem Regen
## Runde 210: ungleicher Rand, der ins Gras ausläuft. Das gleichmäßige Siebeneck sah im dunklen Wald wie eine Platte aus
func _pfuetzen_netz() -> ArrayMesh:
	const RAND := [1.0, 0.82, 0.95, 0.68, 0.86, 1.05, 0.78, 0.98, 0.72, 0.9, 1.08, 0.8]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2.ZERO)
	var punkt := func(i: int, f: float, deck: float):
		var a := TAU * i / RAND.size()
		st.set_color(Color(1, 1, 1, deck))
		st.add_vertex(Vector3(cos(a), 0, sin(a)) * RAND[i % RAND.size()] * f)
	for i in RAND.size():
		for e in [[i, 0.0, 1.0], [i, 0.8, 0.9], [i + 1, 0.8, 0.9], [i, 0.8, 0.9], [i, 1.0, 0.0], [i + 1, 1.0, 0.0], [i, 0.8, 0.9], [i + 1, 1.0, 0.0], [i + 1, 0.8, 0.9]]:
			punkt.call(e[0], e[1], e[2])
	for i in 6:  # Runde 212: Spritzer (shaders/pfuetze.gdshader stellt sie auf)
		st.set_color(Color.WHITE)
		st.set_uv2(Vector2(1.0, (i + 0.5) / 6.0))
		for e in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]:
			st.set_uv(e)
			st.add_vertex(Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.15 + 0.09 * i))
	return st.commit()


func _pfuetzen(pp: Vector3) -> void:
	var c := Vector2i(floori(pp.x / 16.0), floori(pp.z / 16.0))
	var i := 0
	if nass_k > 0.02:
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				var k := Vector2i(c.x + dx, c.y + dz)
				var h := absi(hash(k * 7 + Vector2i(122, 0)))
				for j in (h % 3):
					if i >= pfuetzen.size():
						break
					var p := Vector3((k.x + float((h >> (4 + j * 6)) % 64) / 64.0) * 16.0, 0.03, (k.y + float((h >> (10 + j * 6)) % 64) / 64.0) * 16.0)
					if main._eucl_c(p) < main.ZR[0] + 3.0 or main.zone_at(p) <= 0 or d.frei_halten(p) or p.z < -150.0 or p.x > main.CAVE_X - 200.0:  # nicht in den Höhlen
						continue
					var mi: MeshInstance3D = pfuetzen[i]
					var gr := (0.7 + float(h % 11) / 10.0) * nass_k
					mi.position = p
					mi.scale = Vector3(gr * (1.0 + 0.4 * j), 1.0, gr)
					mi.rotation.y = float(h % 628) / 100.0
					mi.visible = true
					i += 1
	for r in range(i, pfuetzen.size()):
		pfuetzen[r].visible = false


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("klima")
	if not main.ist_wasser(Color(0.65, 0.88, 1.0)) or not main.ist_wasser(Color(0.95, 0.98, 1.0)) or main.ist_wasser(Color(0.7, 0.5, 0.3)) or main.ist_wasser(Color.WHITE):
		f.append("Tropfen oder Späne verwechselt")
	main.prog["klima"] = {"tage": 2}
	if zeit() != "regen" or nass_mult("laster") != NASS or nass_mult("rucksack") != 1.0 or wachs_mult() != WACHS_REGEN or extra_platz() != 0:
		f.append("klima regen")
	main.prog["klima"] = {"tage": 3}
	if zeit() != "regen":
		f.append("klima tag 3")
	main.prog["klima"] = {"tage": 4}
	var cap0: int = main.bag_cap()
	if zeit() != "trocken" or trocken_mult() != TROCKEN or nass_mult("laster") != 1.0 or extra_platz() != PLATZ_TROCKEN:
		f.append("klima trocken")
	main.prog["klima"] = {"tage": 2}
	if main.bag_cap() != cap0 - PLATZ_TROCKEN:
		f.append("klima rucksack %d %d" % [cap0, main.bag_cap()])
	# Mitternacht zählt einen Tag weiter
	letzt_t = 0.99
	var dt0: float = main.day_time
	main.day_time = 0.01
	tick = 1.0
	_process(0.0)
	if tage() != 3:
		f.append("klima mitternacht %d" % tage())
	main.day_time = dt0
	letzt_t = -1.0
	if alt == null:
		main.prog.erase("klima")
	else:
		main.prog["klima"] = alt
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["regenzeit", func():
		force = "regen"
		nass_k = 1.0
		pegel = PEGEL.regen
		ma.day_time = 0.0  # 0.0*3 < 0.6: es schüttet
		ma.prog["klima"] = {"tage": 2}
		ma.day_time = 0.12
		var p: Vector3 = d.posten.spot(4).pos
		ma._pose(p + Vector3(12, 0.5, 12), p, -0.15)
		pf_tick = 0.0])
	ma.shot_posen.append(["trockenzeit", func():
		force = "trocken"
		nass_k = 0.0
		pegel = PEGEL.trocken
		ma.day_time = 0.5
		var p: Vector3 = d.posten.spot(4).pos
		ma._pose(p + Vector3(12, 0.5, 12), p, -0.15)
		pf_tick = 0.0])
	ma.shot_posen.append(["regen_teich", func():
		force = "regen"
		pegel = PEGEL.regen
		ma._pose(ma.station_pos.teich + Vector3(-3, 0.5, 9), ma.station_pos.teich, -0.3)])
