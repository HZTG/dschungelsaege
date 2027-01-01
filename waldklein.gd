extends "res://einfallort.gd"
## Update 214: Grundlage für die kleinen Sachen im Wald (wegdinge, zerhau, verstecke, stiefel). Die Plätze sucht waldplatz.gd, gebaut wird nur
## in der Nähe, bewegt noch näher. Der Host entscheidet, alle sehen dasselbe (melde -> fx).

const PLATZ := AABB()
const GLB214 := "res://models/wald214.glb"
const SICHT := 58.0
const NAH := 26.0

var arten: Array = []         # Listen aus waldplatz.gd
var da := {}                  # Vector2i -> {n: Node3D, o: [Ort, Drehung, Radius], z, was, ...}
var uhr := 0.0
var schau_t := 0.0
var ms := {}                  # Host: Spieler -> letzter Griff (ms)


func offen() -> bool:
	return true


func bauen() -> void:
	pass


# ---------------------------------------------------------------- Kinder füllen das aus

## Knoten d.n füllen
func aufbau(_k: Vector2i, _d: Dictionary) -> void:
	pass


## jedes Bild, nur in der Nähe
func bewegen(_k: Vector2i, _d: Dictionary, _delta: float) -> void:
	pass


## Host: Spieler s hat die Sache k benutzt
func tat(_s: int, _k: Vector2i, _i: int) -> void:
	pass


func fx(_k: Vector2i, _d: Dictionary, _was: String, _a: Array) -> void:
	pass


## Gibt es die Sache dort gerade? (gefunden, zerhauen)
func weg_da(_k: Vector2i) -> bool:
	return false


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	uhr += delta
	schau_t -= delta
	if schau_t <= 0.0:
		schau_t = 0.4
		_umschauen()
	if headless:
		return
	var lp: Vector3 = main.local_player.global_position
	for k in da:
		if lp.distance_squared_to(da[k].o[0]) < NAH * NAH:
			bewegen(k, da[k], delta)


func _umschauen() -> void:
	var lp: Vector3 = main._flat(main.local_player.global_position)
	var z: int = main.zone_at(lp)
	for k in da.keys():
		if lp.distance_to(da[k].o[0]) > SICHT + 10.0 or weg_da(k) or da[k].z > int(main.unlocked_zone) or fk.waldplatz.belegt(da[k].o[0], da[k].o[2]) or lp.distance_to(da[k].o[0]) > NAH * 1.6 and not main.fundplan.klein(k, da[k].z, da[k].was):
			abbau(k)
	for y in range(maxi(1, z - 1), mini(int(main.unlocked_zone), z + 1) + 1):
		if not fk.waldplatz.fertig(y):
			continue
		for was in arten:
			var l: Dictionary = fk.waldplatz.liste(y, was)
			for k in l:
				if not da.has(k) and lp.distance_to(l[k][0]) < SICHT and not weg_da(k) and main.fundplan.klein(k, y, was) and not fk.waldplatz.belegt(l[k][0], l[k][2]):
					hin(k, y, was, l[k])


func hin(k: Vector2i, z: int, was: String, o: Array) -> Dictionary:
	var n := Node3D.new()
	main.add_child(n)
	n.position = o[0]
	n.rotation.y = o[1]
	da[k] = {"n": n, "o": o, "z": z, "was": was}
	aufbau(k, da[k])
	return da[k]


func abbau(k: Vector2i) -> void:
	da[k].n.queue_free()
	da.erase(k)


# ---------------------------------------------------------------- Netz

func will(k: Vector2i, i := 0) -> void:
	req_tat.rpc_id(1, k, i)


@rpc("any_peer", "call_local", "reliable")
func req_tat(k: Vector2i, i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not bei(s, k, 7.0) or weg_da(k) or Time.get_ticks_msec() - int(ms.get(s, -9999)) < 200:
		return
	ms[s] = Time.get_ticks_msec()
	tat(s, k, i)


## Host: steht Spieler s bei der Sache k, und gibt es sie überhaupt?
func bei(s: int, k: Vector2i, weit: float) -> bool:
	var p = main._player(s)
	var o := platz_von(k)
	return p != null and not o.is_empty() and main.zone_at(o[0]) <= int(main.unlocked_zone) and main._flat(p.global_position).distance_to(o[0]) < weit


func platz_von(k: Vector2i) -> Array:
	for was in arten:
		var o: Array = fk.waldplatz.platz(k, was)
		if not o.is_empty():
			return o
	return []


func melde(k: Vector2i, was: String, a := []) -> void:
	fx_rpc.rpc(k, was, a)


@rpc("authority", "call_local", "reliable")
func fx_rpc(k: Vector2i, was: String, a: Array) -> void:
	if da.has(k) and not headless:
		fx(k, da[k], was, a)


# ---------------------------------------------------------------- Helfer

func teil(mesh: String, eltern: Node3D, pos := Vector3.ZERO, gr := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB214, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.scale = Vector3.ONE * gr
	mi.visibility_range_end = SICHT
	if mi.mesh.get_aabb().size.length() * gr < 1.2 or main.mobile:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(mi)
	return mi


func gelenk(pos: Vector3, eltern: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	eltern.add_child(n)
	return n


func saeule(eltern: Node3D, r: float, h: float, pos := Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	cs.shape = c
	sb.position = pos + Vector3(0, h * 0.5, 0)
	sb.add_child(cs)
	eltern.add_child(sb)
	return sb


func ton(nm: String, d: Dictionary, laut := 0.0, hoch := 1.0) -> void:
	main.play_sfx(nm, d.o[0] + Vector3(0, 0.8, 0), laut, hoch)


## Sprechblase über der Sache
func sagen(d: Dictionary, h: float, text: String, sek := 3.0) -> void:
	sagt(d, h, text, sek)


func nach(d: Dictionary, sek: float, f: Callable) -> void:
	var n: Node3D = d.n
	get_tree().create_timer(sek).timeout.connect(func():
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			f.call())


func pop(n: Node3D, stark := 0.25, sek := 0.5) -> void:
	var g: Vector3 = n.get_meta("g", n.scale)
	n.set_meta("g", g)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", g * Vector3(1.0 + stark, 1.0 - stark, 1.0 + stark), 0.08)
	tw.tween_property(n, "scale", g, sek).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Stück, das im Bogen davonfliegt, liegen bleibt und verschwindet
func fliegt(mesh: String, d: Dictionary, von: Vector3, weit: Vector3, hoch: float, dauer: float, gr := 1.0, liegt := 1.5) -> MeshInstance3D:
	var m := teil(mesh, d.n, von, gr)
	var tw := m.create_tween()
	var dreh := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	tw.tween_method(func(t: float):
		m.position = von + weit * t + Vector3(0, hoch * 4.0 * t * (1.0 - t) - von.y * t * t + 0.12 * t, 0)
		m.rotation = dreh * t, 0.0, 1.0, dauer)
	tw.tween_interval(liegt)
	tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(m.queue_free)
	return m


## Prüfung: Sache zum Test hinstellen, Spieler davor. Danach aufraeumen()
var _alt := []


func probe_an(k: Vector2i, z: int, was: String) -> Dictionary:
	if _alt.is_empty():
		_alt = [main.local_player.global_position, main.unlocked_zone, main.money, main.inv.duplicate(true), main.prog.get("tag_limit"), main.prog.get("quest", {}).duplicate(true)]
		main.prog.erase("tag_limit")
		main.unlocked_zone = main.MAX_ZONE
	var o: Array = fk.waldplatz.liste(z, was)[k]
	main.local_player.global_position = o[0] + Vector3(0, 0.2, 1.2)
	ms.clear()
	return hin(k, z, was, o) if not da.has(k) else da[k]


func aufraeumen() -> void:
	for k in da.keys():
		abbau(k)
	if _alt.is_empty():
		return
	main.local_player.global_position = _alt[0]
	main.unlocked_zone = _alt[1]
	main.money = _alt[2]
	main.inv = _alt[3]
	main.prog.erase("tag_limit")
	if _alt[4] != null:
		main.prog["tag_limit"] = _alt[4]
	main.prog["quest"] = _alt[5]
	_alt = []


## Kontrollbild: d hinstellen, von vorn knipsen. zeit = Tageszeit, davor() läuft kurz vor dem Bild
func pose(nm: String, k: Vector2i, z: int, was: String, zeit: float, davor := Callable(), warte := 0.6, ab_ := 3.4, hoch := 1.7) -> void:
	main.shot_posen.append([nm, func():
		main.unlocked_zone = maxi(main.unlocked_zone, z)
		main.day_time = zeit
		main.world_event = ""
		main.draussen.klima.force = "trocken"
		var o: Array = fk.waldplatz.liste(z, was)[k]
		var vor := Basis(Vector3.UP, o[1]) * Vector3(0.35, 0, -1).normalized()
		main._pose(o[0] + vor * ab_ + Vector3(0, hoch - 1.6, 0), o[0], -atan2(hoch - 0.8, ab_))
		main.zonen.sofort(o[0])
		if main.meld.karte:
			main.meld.karte.visible = false
		await get_tree().create_timer(1.6).timeout
		if not da.has(k):
			hin(k, z, was, o)
		if davor.is_valid():
			davor.call(k, da[k])
		await get_tree().create_timer(warte).timeout])
