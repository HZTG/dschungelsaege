extends "res://waldding.gd"
## Update 168 "Glühwürmchen-Freund": in einer Nacht im Wald fliegt den Holzfällern ein Glühwürmchen zu und bleibt.
## Nachts fliegt es vor jedem Spieler her. Ist etwas Verstecktes in der Nähe (waldneu.geheimnisse), leuchtet es heller, wird golden
## und schwebt in die Richtung. Jeder Rechner bewegt die Tiere selbst, gemerkt wird nur prog.wn.freund {"da": 1}.

const SPUER := 48.0          # ab hier wird es heller
const ZEIGT := 34.0          # ab hier zeigt es die Richtung
const GRUEN := Color(0.72, 1.0, 0.36)
const GOLD := Color(1.0, 0.8, 0.3)

var tiere := {}              # peer -> {n, bauch, fl, licht, stoff, k (Kraft 0..1), ziel}
var orte: Array = []
var orte_t := 0.0
var uhr := 0.0
var begruesst := false


func da() -> bool:
	return super.da() or not main.prog.get("wn", {}).get(id, {}).is_empty()


func _im_wald(p: Vector3) -> bool:
	return main._dist_c(p) > main.ZR[0] and main.cave_of(p) < 0


func takt(an: bool) -> void:
	if not an:
		return
	var nacht: bool = main.is_night()
	if multiplayer.is_server() and fach().is_empty() and nacht and main.world_event == "" and main.players_node.get_children().any(func(p): return _im_wald(p.global_position)):
		fach()["da"] = 1
		n.melden()
		alle("hallo")
	if headless:
		return
	var hat: bool = not main.prog.get("wn", {}).get(id, {}).is_empty()
	var da_ := {}
	for p in main.players_node.get_children():
		if hat and nacht and _im_wald(p.global_position) and main._flat(p.global_position).distance_to(ich()) < 70.0:
			da_[p.peer_id] = p
	for id_ in tiere.keys():
		if not da_.has(id_):
			var weg: Node3D = tiere[id_].n
			weg.create_tween().tween_property(weg, "scale", Vector3.ONE * 0.01, 0.8)
			get_tree().create_timer(0.9).timeout.connect(weg.queue_free)
			tiere.erase(id_)
	for id_ in da_:
		if not tiere.has(id_):
			tiere[id_] = _neu(da_[id_])
	if tiere.is_empty():
		return
	orte_t -= 0.5
	if orte_t <= 0.0:
		orte_t = 4.0
		orte = n.geheimnisse()
	for id_ in tiere:
		var t: Dictionary = tiere[id_]
		var p: Vector3 = main._flat(da_[id_].global_position)
		var best := SPUER
		t.ziel = Vector3.INF
		for o in orte:
			var weit: float = main._flat(o).distance_to(p)
			if weit < best:
				best = weit
				t.ziel = o
		t.soll = 1.0 - best / SPUER


func _neu(p: Node3D) -> Dictionary:
	var k := Node3D.new()
	main.add_child(k)
	var a := randf() * TAU
	k.global_position = p.global_position + Vector3(cos(a) * 9.0, 4.0, sin(a) * 9.0)
	teil("WurmKopf", k)
	var bauch := teil("WurmBauch", k)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = GRUEN
	bauch.material_override = m
	var fl := []
	for s in [-1.0, 1.0]:
		var f := teil("WurmFluegel", k, Vector3(s * 0.03, 0.09, -0.02))
		f.scale.x = s
		fl.append(f)
	var hof := MeshInstance3D.new()  # weicher Schein
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.5
	hof.mesh = q
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.width = 32
	g.height = 32
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1, 1, 1, 0.7))
	g.gradient.set_color(1, Color(1, 1, 1, 0.0))
	hm.albedo_texture = g
	hof.material_override = hm
	hof.position.z = 0.15
	hof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.add_child(hof)
	k.scale = Vector3.ONE * 1.05
	return {"p": p, "n": k, "m": m, "hm": hm, "hof": hof, "fl": fl, "licht": licht(k, Vector3(0, 0.1, 0), GRUEN, 6.0, 0.5) if p == main.local_player else null, "k": 0.0, "soll": 0.0, "ziel": Vector3.INF, "uhr": randf() * 9.0}


func bild(delta: float) -> void:
	if tiere.is_empty():
		return
	uhr += delta
	for t in tiere.values():
		if not is_instance_valid(t.p):
			continue
		t.uhr += delta * (1.0 + t.k * 1.6)
		t.k = move_toward(t.k, t.soll, delta * 0.5)
		var p: Vector3 = t.p.global_position
		var vor := Vector3(-sin(t.p.yaw), 0, -cos(t.p.yaw))
		var quer := Vector3(-vor.z, 0, vor.x)
		var wo := p + vor * 3.6 + quer * (1.3 + sin(t.uhr * 0.9) * 0.6)
		if t.ziel != Vector3.INF and t.k > 1.0 - ZEIGT / SPUER:  # fliegt ein Stück voraus und kommt zurück
			var hin: Vector3 = main._flat(t.ziel - p)
			var los := minf(hin.length(), 2.6 + 2.6 * (0.5 + 0.5 * sin(t.uhr * 1.3)))
			wo = p + hin.normalized() * los + quer * 0.5
		wo.y = p.y + 1.75 + sin(t.uhr * 2.3) * 0.16 + sin(t.uhr * 5.1) * 0.05
		var k: Node3D = t.n
		var alt := k.global_position
		k.global_position = alt.lerp(wo, 1.0 - exp(-delta * 3.2))
		var weg := k.global_position - alt
		weg.y = 0.0
		if weg.length() > 0.004:
			k.rotation.y = lerp_angle(k.rotation.y, atan2(-weg.x, -weg.z), minf(1.0, delta * 6.0))
		for s in 2:
			t.fl[s].rotation.z = (sin(uhr * 55.0) * 0.6 + 0.35) * (1.0 if s == 1 else -1.0)
		var puls := 0.8 + 0.2 * sin(t.uhr * 4.0)
		var c := GRUEN.lerp(GOLD, t.k)
		t.m.albedo_color = c
		t.hm.albedo_color = Color(c, (0.55 + 0.45 * t.k) * puls)
		t.hof.scale = Vector3.ONE * (0.7 + 1.1 * t.k)
		if t.licht:
			t.licht.light_color = c
			t.licht.light_energy = (0.55 + 3.4 * t.k) * puls
			t.licht.omni_range = 6.0 + 9.0 * t.k


func fx(was: String, _dat: Array) -> void:
	if was == "hallo" and not headless and not begruesst:
		begruesst = true
		main.notify_local("Ein Glühwürmchen fliegt dir zu und bleibt bei dir. Leuchtet es heller, dann ist etwas in der Nähe.")
		ton("funkeln", null, -6.0, 1.3)


func selbsttest() -> Array:
	var f := []
	var alt: Vector3 = ich()
	var zeit: float = main.day_time
	main.local_player.global_position = main._at_q(1.0, main.ZR[1])
	main.day_time = 0.5
	takt(true)
	if not fach().is_empty():
		f.append("freund kommt am Tag")
	main.day_time = 0.95
	var ev: String = main.world_event
	main.world_event = ""
	takt(true)
	if fach().is_empty():
		f.append("freund kommt nicht")
	main.world_event = ev
	if n.geheimnisse().is_empty():
		f.append("freund spürt nichts")
	main.day_time = zeit
	main.local_player.global_position = alt
	return f


func bilder() -> Array:
	var hin := func(ab: float) -> void:
		main.day_time = 0.93
		fach()["da"] = 1
		var o: Dictionary = n.d.ecken.ort(6)
		var quer: Vector3 = (o.weg - o.p).normalized()
		main._pose(o.weg + quer * ab, o.p, -0.05)
		await get_tree().create_timer(6.0).timeout
	return [["nah", func(): await hin.call(1.0)], ["weit", func():
		await hin.call(1.0)
		orte = []
		orte_t = 99.0
		await get_tree().create_timer(4.0).timeout]]
