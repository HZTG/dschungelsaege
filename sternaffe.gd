extends "res://einfallort.gd"
## Update 214 "Der Affe von den Sternen": wer einen Affen bis in den Orbit schleudert (schleichen.gd), sieht ihn am Schirm zurückkommen. Jetzt hat er
## dabei etwas aus dem Weltall in der Hand (sechs verschiedene Mitbringsel) und schenkt es nach der Landung dem Werfer. Danach winkt er in jeder
## dritten Nacht als Sternbild vom Himmel. Winkt man zurück ("Hallo!"), blinken alle seine Sterne.
## Stand: prog.sternaffe {n: Würfe, a: welche Mitbringsel (Bits), wer: letzter Werfer}

const PLATZ := AABB()
const GLB214 := "res://models/wald214.glb"
const AM_TAG := 3             # so viele Mitbringsel bringen je Spieler am Camp-Tag etwas
const WEIT := 300.0
## [Modell, Satz, Sache, Zahl, Wirkung, Sekunden]
const DABEI := [
	["AllKaese", "Mondkäse! Er schmeckt nach Banane, und deine Beine werden ganz leicht.", "", 0, "limo", 90.0],
	["AllGlas", "Ein Glas Sternenstaub! Unten im Glas lagen 2 Bernstein.", "bernstein", 2, "", 0.0],
	["AllPlanet", "Ein ganz kleiner Planet! In seinem Ring steckte ein Tempel-Juwel.", "juwel", 1, "", 0.0],
	["AllHelm", "Er hat einen Raumfahrer-Helm gefunden! Darin lag eine Glückskarte.", "glueck", 1, "", 0.0],
	["AllLolli", "Ein Kometen-Lolli! Er kribbelt, und du kannst höher springen.", "", 0, "hopser", 120.0],
	["AllSchuessel", "Eine Schüssel von einem Satelliten! Daran klebten 5 Axt-Splitter.", "splitter", 5, "", 0.0],
]
## Sternbild: Kopf, Ohren, Leib, Schwanz, Beine, linker Arm. Der rechte Arm winkt um SCHULTER
const STERNE := [Vector2(-2.4, 11.0), Vector2(2.4, 11.0), Vector2(3.4, 8.2), Vector2(0, 5.6), Vector2(-3.4, 8.2), Vector2(-5.6, 10.0), Vector2(5.6, 10.0),
	Vector2(0, 3.0), Vector2(0.4, -4.6), Vector2(-3.4, -9.6), Vector2(3.8, -9.8), Vector2(6.6, -5.6), Vector2(9.6, -3.0), Vector2(8.6, 0.6), Vector2(-5.2, 0.4), Vector2(-6.6, -3.8)]
const LINIEN := [[0, 1], [1, 2], [2, 3], [3, 4], [4, 0], [4, 5], [2, 6], [3, 7], [7, 8], [8, 9], [8, 10], [8, 11], [11, 12], [12, 13], [7, 14], [14, 15]]
const SCHULTER := Vector2(0, 3.0)
const ARM := [Vector2(4.6, 3.4), Vector2(7.4, 7.6)]
const HIMMEL := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
uniform float a = 1.0;
uniform float blink = 0.0;
varying flat float nr;
void vertex() { nr = float(INSTANCE_ID); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float stern = smoothstep(0.32, 0.12, r) + 0.75 * smoothstep(0.09, 0.0, abs(p.x)) * smoothstep(1.0, 0.0, abs(p.y)) + 0.75 * smoothstep(0.09, 0.0, abs(p.y)) * smoothstep(1.0, 0.0, abs(p.x));
	float f = 0.75 + 0.25 * sin(TIME * 2.0 + nr * 1.9) + blink * (0.6 + 0.6 * sin(TIME * 14.0));
	ALBEDO = COLOR.rgb;
	ALPHA = clamp((COLOR.a > 0.5 ? stern : 0.16 * smoothstep(1.0, 0.4, abs(p.y))) * f, 0.0, 1.0) * a;
}
"""

var bild: Node3D
var arm: Node3D
var stoff: ShaderMaterial
var hell := 0.0
var gesagt := -1              # diese Nacht schon Bescheid gesagt
var blink := 0.0
var nacht_t := 0.0


func offen() -> bool:
	return main.unlocked_zone >= 2


func bauen() -> void:
	pass


func stand() -> Dictionary:
	return main.prog.get("sternaffe", {})


## Welches Mitbringsel hat er diesmal dabei? Aus dem Ort der Landung, den kennen alle
static func was_bringt(nach: Vector3) -> int:
	return posmod(roundi(nach.x * 13.0) + roundi(nach.z * 7.0), DABEI.size())


## schleichen._orbit_bild: der Affe hängt am Schirm
func in_die_hand(m: Dictionary, nach: Vector3) -> void:
	var i := was_bringt(nach)
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB214, DABEI[i][0])
	mi.material_override = main.zonen.blick_stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.node.add_child(mi)
	mi.position = Vector3(0, 1.12, 0) if i == 3 else Vector3(0.42, 0.75, -0.25)
	mi.scale = Vector3.ONE * (0.95 if i == 3 else 1.25)
	m.mitbringsel = mi


## Host: er ist gelandet (schleichen._host)
func gelandet(s: int, nach: Vector3) -> void:
	var i := was_bringt(nach)
	var d: Dictionary = stand().duplicate()
	var neu: bool = int(d.get("a", 0)) & (1 << i) == 0
	d["n"] = int(d.get("n", 0)) + 1
	d["a"] = int(d.get("a", 0)) | (1 << i)
	d["wer"] = main._pname(s)
	main.prog["sternaffe"] = d
	stand_fx.rpc(d)
	if main._player(s) == null:
		return
	schenkt_fx.rpc(i, s, nach)
	if not fk.heute_frei(s, "sternaffe", AM_TAG):
		return
	fk.heute_plus(s, "sternaffe")
	var x: Array = DABEI[i]
	if x[2] != "":
		main._give(s, x[2], x[3])
	else:
		fk.buff(s, x[4], x[5])
	main._tell(s, x[1])
	if neu and int(d.a) == (1 << DABEI.size()) - 1:
		main._send_team(0, "Der Affe hat euch jetzt alles mitgebracht, was es da oben gibt. Sein Sternbild trägt ab heute einen Helm!")


@rpc("authority", "call_local", "reliable")
func stand_fx(d: Dictionary) -> void:
	main.prog["sternaffe"] = d
	if bild:  # neu bauen, vielleicht hat er jetzt den Helm
		bild.queue_free()
		bild = null


## Das Mitbringsel hüpft vom Affen zum Werfer
@rpc("authority", "call_local", "reliable")
func schenkt_fx(i: int, peer: int, von: Vector3) -> void:
	var p = main._player(peer)
	if headless or p == null or i < 0 or i >= DABEI.size() or main.local_player.global_position.distance_to(von) > 60.0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB214, DABEI[i][0])
	mi.material_override = main.zonen.blick_stoff
	main.add_child(mi)
	mi.scale = Vector3.ONE * 1.3
	var a := von + Vector3(0, 1.0, 0)
	var tw := mi.create_tween()
	tw.tween_method(func(t: float):
		var ziel: Vector3 = p.global_position + (main._flat(von - p.global_position)).normalized() * 0.9 + Vector3(0, 0.9, 0) if is_instance_valid(p) else a
		mi.global_position = a.lerp(ziel, t) + Vector3(0, sin(t * PI) * 0.7, 0)
		mi.rotation.y = t * 9.0, 0.0, 1.0, 1.1)
	tw.tween_callback(func():
		main.play_sfx("funkeln", mi.global_position, 0.0)
		main.chips(mi.global_position, Color(0.8, 0.9, 1.0), 14)
		mi.queue_free())


# ---------------------------------------------------------------- Sternbild

func dran() -> bool:
	return int(stand().get("n", 0)) > 0 and int(main.prog.get("naechte", 0)) % 3 == 1


func _process(delta: float) -> void:
	if headless or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	var soll := 1.0 if dran() and main.is_night() and main.world_event != "finsternis" and main.cave_of(main.local_player.global_position) < 0 else 0.0
	hell = move_toward(hell, soll, delta / 4.0)
	blink = move_toward(blink, 0.0, delta / 2.5)
	if hell <= 0.0:
		if bild:
			bild.visible = false
		nacht_t = 0.0
		return
	if bild == null:
		_bauen()
	bild.visible = true
	stoff.set_shader_parameter("a", hell)
	stoff.set_shader_parameter("blink", blink)
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam:
		var mond: Vector3 = main.sun.global_transform.basis.z
		var w := atan2(mond.z, mond.x) + 2.1  # weit weg vom Mond
		bild.global_position = cam.global_position + Vector3(cos(w) * 0.76, 0.6, sin(w) * 0.76).normalized() * WEIT
		bild.look_at(cam.global_position, Vector3.UP, true)
	var t := Time.get_ticks_msec() / 1000.0
	arm.rotation.z = 0.25 + 0.42 * sin(t * 3.2) * (1.0 if blink > 0.0 or fmod(t, 9.0) < 5.0 else 0.15)
	nacht_t += delta
	if nacht_t > 14.0 and gesagt != int(main.prog.get("naechte", 0)):
		gesagt = int(main.prog.get("naechte", 0))
		main.notify_local(tr("Schau in den Himmel! Zwischen den Sternen winkt der Affe, den %s geworfen hat. Winkst du zurück?") % str(stand().get("wer", "")))


func _bauen() -> void:
	stoff = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = HIMMEL
	stoff.shader = sh
	stoff.render_priority = -9
	bild = Node3D.new()
	main.add_child(bild)
	bild.scale = Vector3.ONE * 2.0
	var punkte: Array = STERNE.duplicate()
	var linien: Array = LINIEN.duplicate()
	if int(stand().get("a", 0)) == (1 << DABEI.size()) - 1:  # der Helm: ein Bogen um den Kopf mit einer Antenne
		var ab := punkte.size()
		for i in 7:
			var w := PI * 0.05 + PI * 0.9 * i / 6.0
			punkte.append(Vector2(cos(w) * 7.0, 8.4 + sin(w) * 6.0))
			if i > 0:
				linien.append([ab + i - 1, ab + i])
		punkte.append(Vector2(0, 17.4))
		linien.append([ab + 3, ab + 7])
	_schicht(bild, punkte, linien.map(func(l): return [punkte[l[0]], punkte[l[1]]]))
	arm = Node3D.new()
	arm.position = Vector3(SCHULTER.x, SCHULTER.y, 0) * 2.6
	bild.add_child(arm)
	var a0: Vector2 = ARM[0] - SCHULTER
	var a1: Vector2 = ARM[1] - SCHULTER
	_schicht(arm, [a0, a1], [[Vector2.ZERO, a0], [a0, a1]])


## Sterne und feine Linien in einem Rutsch (MultiMesh)
func _schicht(eltern: Node3D, punkte: Array, linien: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = punkte.size() + linien.size()
	for i in punkte.size():
		var g := 5.4 if i % 3 else 7.4
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(g, g, g)), Vector3(punkte[i].x, punkte[i].y, 0) * 2.6))
		mm.set_instance_color(i, Color(1.0, 0.95, 0.75, 1.0))
	for i in linien.size():
		var a := Vector3(linien[i][0].x, linien[i][0].y, 0) * 2.6
		var b := Vector3(linien[i][1].x, linien[i][1].y, 0) * 2.6
		var d := b - a
		var q := Basis(Vector3(0, 0, 1), atan2(d.y, d.x)) * Basis.from_scale(Vector3(d.length(), 0.55, 1))
		mm.set_instance_transform(punkte.size() + i, Transform3D(q, (a + b) / 2.0))
		mm.set_instance_color(punkte.size() + i, Color(0.7, 0.85, 1.0, 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-60, -60, -5), Vector3(120, 120, 10))
	eltern.add_child(mi)


## Jemand winkt (main.emote_fx): das Sternbild blinkt zurück
func gewinkt(peer: int) -> void:
	if hell < 0.5 or peer != main._my_id():
		return
	blink = 1.0
	main.play_sfx("funkeln", null, -4.0, 1.4)
	main.play_sfx("schnatter", null, -14.0, 1.6)


func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("sternaffe"), main.inv.duplicate(true), main.prog.get("tag_limit"), main.prog.get("naechte", 0), main.buffs.duplicate(true)]
	main.prog.erase("tag_limit")
	main.prog.erase("sternaffe")
	main.prog["naechte"] = 1
	if dran():
		f.append("sternbild ohne Wurf")
	var kam := {}
	for i in 60:
		var o := Vector3(i * 0.37, 0, i * 1.13)
		if not kam.has(was_bringt(o)):
			kam[was_bringt(o)] = true
			gelandet(1, o)
	if kam.size() != DABEI.size() or int(stand().get("n", 0)) != DABEI.size() or int(stand().get("a", 0)) != 63 or fk.heute_n(1, "sternaffe") != AM_TAG:
		f.append("sternaffe %s %s heute %d" % [kam.keys(), stand(), fk.heute_n(1, "sternaffe")])
	for x in DABEI:
		if main.glb_mesh(GLB214, x[0]) == null or x[2] != "" and not main.ITEMS.has(x[2]):
			f.append("sternaffe Mitbringsel %s" % x[0])
	if not dran():
		f.append("sternbild kommt nicht")
	_bauen()
	bild.queue_free()
	bild = null
	main.prog.erase("sternaffe")
	if alt[0] != null:
		main.prog["sternaffe"] = alt[0]
	main.inv = alt[1]
	main.prog.erase("tag_limit")
	if alt[2] != null:
		main.prog["tag_limit"] = alt[2]
	main.prog["naechte"] = alt[3]
	main.buffs = alt[4]
	return f


## --spass=sternaffe
func posen() -> void:
	for b in [["sternaffe_himmel", 1], ["sternaffe_helm", 63]]:
		main.shot_posen.append([b[0], func():
			var o: Vector3 = main.SPAWN + Vector3(0, 0, 4)
			main.world_event = ""
			main.draussen.klima.force = "trocken"
			main.day_time = 0.95
			main.prog["naechte"] = 1
			stand_fx({"n": 3, "a": b[1], "wer": "Bobo"})
			main._pose(o, o + Vector3(0, 0, -5), 0.0)
			for q in 400:  # beim ersten Bild wird es erst Nacht
				if bild:
					break
				await get_tree().process_frame
			await get_tree().create_timer(5.0).timeout
			var zu: Vector3 = bild.global_position - o
			main._pose(o, main._flat(bild.global_position), 0.62)
			main.local_player.yaw = atan2(-zu.x, -zu.z)
			blink = 0.6
			await get_tree().create_timer(0.7).timeout])
	for i in DABEI.size():
		main.shot_posen.append(["sternaffe_%d" % i, func():
			main.day_time = 0.45
			var lp = main.local_player
			var vor: Vector3 = Basis(Vector3.UP, lp.yaw) * Vector3(0, 0, -3.4)
			var nach := Vector3.ZERO
			for q in 40:
				nach = main._flat(lp.global_position) + vor + Vector3(q * 0.02, lp.global_position.y, 0)
				if was_bringt(nach) == i:
					break
			lp.pitch = 0.1
			main.schleichen.orbit_fx(0, 1, lp.yaw, nach)
			main.schleichen.griffe[0].t = 9.9
			await get_tree().create_timer(0.35).timeout])
