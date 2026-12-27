extends "res://spaetbau.gd"
## Update 199, ab Zone 15: die Wolken-Maschine. Am Blasebalg pumpen, nach fünf Stößen pustet der Schlot eine Wolke in einer lustigen Form
## heraus. Sie steigt übers Camp, wird riesengroß und zieht langsam davon, alle sehen sie. Neun Formen gibt es, auf der Tafel
## hängt jede, die ihr schon hattet. Daten: prog.wolken [Nummern].

const FORMEN := ["Ente", "Herz", "Axt", "Hut", "Kapi", "Fisch", "Baum", "Schnecke", "Mond"]
const PUMPEN := 5
const BALG := Vector3(2.1, 0.2, -0.9)
const SCHLOT := Vector3(0, 5.6, 0.4)
const T_STEIGT := 12.0
const T_ENDE := 110.0
const ZIEHT := Vector3(1.1, 0.05, 0.35)

var luft := 0
var wolken: Array = []        # [Sekunden, Form]
var wolken_n := {}            # Form -> Knoten
var haken: Array = []
var balg: MeshInstance3D
var stoss := 0.0
var dampf: CPUParticles3D


func _init() -> void:
	z = -31
	ab = 15
	plaetze = 0
	titel = "Wolken-Maschine"
	neu_text = "Pumpt am Blasebalg und schaut nach oben!"
	icon = "sb_wolke"
	PLATZ = AABB(Vector3(-3.0, 0.1, -2.7), Vector3(6.0, 6, 5.4))


func _ort() -> void:
	ding("WolkenKessel")
	balg = ding("Blasebalg", BALG)
	for i in FORMEN.size():
		var m := ding("Wolke%d" % i, Vector3(-1.08 - 0.62 * (i % 3), 2.2 - 0.46 * (i / 3), -1.74), PI)
		m.scale = Vector3.ONE * 0.16
		haken.append(m)
	dampf = partikel(SCHLOT, Color(1, 1, 1, 0.85), 30, 1.6, Vector3(0, 5.0, 0), 0.7, 0.4, -0.5)
	dampf.one_shot = true
	dampf.explosiveness = 0.7
	dampf.spread = 35.0
	kiste(Vector3(3.2, 3.2, 3.2), Vector3(0, 1.6, 0.4))
	kiste(Vector3(1.5, 1.6, 1.5), BALG + Vector3(0, 0.7, 0))
	kiste(Vector3(2.2, 2.6, 0.3), Vector3(-1.7, 1.3, -1.6))
	schild("WOLKEN-MASCHINE", Vector3(-1.7, 2.6, -1.82), 26, Color(1, 0.94, 0.78))


func hatten() -> Array:
	return main.prog.get("wolken", [])


## Wo steht die Wolke nach s Sekunden (Welt), und wie groß ist sie?
func wolke_ort(s: float) -> Vector3:
	var auf := smoothstep(0.0, 1.0, clampf(s / T_STEIGT, 0.0, 1.0))
	return welt(SCHLOT + Vector3(0, 0.6, 0)) + Vector3(0, 27.0 * auf, 0) + ZIEHT * maxf(0.0, s - T_STEIGT * 0.4)


static func wolke_gross(s: float) -> float:
	return lerpf(0.4, 5.5, smoothstep(0.0, T_STEIGT, s)) * (1.0 - smoothstep(T_ENDE - 6.0, T_ENDE, s))


## Mit dem Stoff der Gebäude sähen Wolken aus wie Stein
func _watte() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true  # sonst werden sie vor dem Himmel grau
	m.albedo_color = Color(1.35, 1.35, 1.4)
	return m


func lauf(delta: float) -> void:
	stoss = maxf(0.0, stoss - delta * 1.8)
	for w in wolken:
		w[0] += delta
	wolken = wolken.filter(func(w): return w[0] < T_ENDE)
	if headless:
		return
	for k in wolken_n.keys():
		if not wolken.any(func(w): return w[1] == k):
			wolken_n[k].queue_free()
			wolken_n.erase(k)
	for w in wolken:  # am Himmel sieht man sie im ganzen Camp
		if not wolken_n.has(w[1]):
			var m := MeshInstance3D.new()
			m.mesh = main.glb_mesh(SB, "Wolke%d" % w[1])
			m.material_override = _watte()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			main.add_child(m)
			wolken_n[w[1]] = m
		var n: MeshInstance3D = wolken_n[w[1]]
		n.global_position = wolke_ort(w[0])
		n.scale = Vector3.ONE * maxf(0.01, wolke_gross(w[0])) * (1.0 + 0.03 * sin(w[0] * 1.3))
		if main.local_player:  # von überall gut zu erkennen
			var zu: Vector3 = main.local_player.global_position - n.global_position
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-zu.x, -zu.z), clampf(delta * 0.5, 0.0, 1.0)) if w[0] > 0.5 else atan2(-zu.x, -zu.z)


func _nah(_delta: float) -> void:
	balg.scale.y = 1.0 - 0.55 * sin(clampf(stoss, 0.0, 1.0) * PI)
	for i in haken.size():
		haken[i].visible = i in hatten()


# ---------------------------------------------------------------- Host

func wunsch(s: int, was: String, _i: int) -> void:
	if was != "pumpen" or stoss > 0.35:
		return
	if luft + 1 < PUMPEN:
		fx.rpc("luft", [luft + 1])
		return
	var frei: Array = range(FORMEN.size()).filter(func(i): return not wolken.any(func(w): return w[1] == i))
	if frei.is_empty():  # alle neun am Himmel: die alte Wolke dieser Form macht Platz
		frei = range(FORMEN.size())
	var neue: Array = frei.filter(func(i): return not i in hatten())
	var form: int = (neue if not neue.is_empty() else frei).pick_random()
	if not neue.is_empty():
		main.prog["wolken"] = hatten() + [form]
		main.sync_prog.rpc(main.prog)
	fx.rpc("puff", [form])
	main._send_team(0, ("%s pustet eine Wolke über das Camp: %s!" % [main._pname(s), tr(FORMEN[form])]) + (tr(" Jetzt hängen alle neun an der Tafel.") if neue.size() == 1 else ""))


func passiert(was: String, d: Array) -> void:
	stoss = 1.0
	if was == "luft":
		luft = int(d[0])
		ton("balg", BALG + Vector3(0, 0.8, 0), 0.0, 0.8 + 0.1 * luft)
	elif was == "puff":
		luft = 0
		wolken = wolken.filter(func(w): return w[1] != int(d[0]))
		wolken.append([0.0, int(d[0])])
		ton("dampf", SCHLOT, 2.0, 0.7)
		if dampf:
			dampf.restart()
			dampf.emitting = true


func stand() -> Array:
	return [luft, wolken]


func setze(d: Array) -> void:
	luft = int(d[0])
	if d[1].size() != wolken.size():
		wolken = d[1].duplicate(true)


func target(_p: Vector3) -> Array:
	return ["pumpen"] if steht() and im_blick([[BALG + Vector3(0, 1.0, 0), 4.2, 0.65], [Vector3(0, 2.0, 0.4), 5.5, 0.75]]) >= 0 else []


func prompt(_p: Array) -> String:
	return "[E] Am Blasebalg pumpen (%d von %d)" % [luft, PUMPEN]


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("wolken")
	main.prog.erase("wolken")
	_davor(func():
		for i in PUMPEN * FORMEN.size():
			req("pumpen", 0)
			lauf(0.6))
	if hatten().size() != FORMEN.size() or wolken.size() != FORMEN.size():
		f.append("wolken %s am Himmel %d" % [hatten(), wolken.size()])
	if wolke_ort(T_STEIGT).y < 25.0 or wolke_gross(T_ENDE) > 0.01:
		f.append("wolke steigt nicht")
	for i in 1200:
		lauf(0.1)
	if not wolken.is_empty():
		f.append("wolken bleiben")
	main.prog.erase("wolken")
	if alt != null:
		main.prog["wolken"] = alt
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("sb_wolke", Vector3(1.0, 0.5, -10.0), Vector3(0, 4.6, 0), 0.2, func():
		main.prog["wolken"] = [0, 1, 2, 4, 5, 7]
		wolken = [[2.4, 0]])
	pose("sb_wolken", Vector3(6.0, 0.5, -44.0), Vector3(6, 24, 0), 0.5, func():
		wolken = [[13.0, 0], [24.0, 4], [6.0, 1]])
