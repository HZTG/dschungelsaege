extends Node
## Stämme werfen [Q] (Adrian: "Holzstämme wegwerfen mit Q"): der oberste Stamm aus dem Rucksack fliegt im Bogen nach vorn und liegt
## dann als normaler Stamm am Boden, jeder kann ihn aufheben. Halten wirft weiter. Der eigene Magnet lässt ihn liegen (meiner()).
## Host prüft und nimmt ihn aus main.carry_list, Zone, Wert und Güte bleiben am Stamm.

const TAKT_MS := 250
const WEIT_MIN := 3.0
const WEIT_MAX := 8.0
const RUHE_MS := 3000   # so lange hebt der Werfer den Stamm gar nicht auf, danach nur beim Drüberlaufen
const FLUG := 0.5

var main: Node
var an := false         # [Q] ist gedrückt (kam über _unhandled_input, also nicht aus dem Foto-Modus oder einem Fenster)
var bereit_ms := 0
var srv_ms := {}        # Host: peer -> letzter Wurf


func taste() -> void:
	if main.overlay_kind != "" or main.local_player == null or not main.local_player._playing():
		return
	if int(main.carry.get(main._my_id(), 0)) <= 0:
		main.notify_local("Dein Rucksack ist leer. Mit [Q] wirfst du Stämme.")
		return
	if main.haende._trage_zustand() in ["riese", "karre"]:
		main.notify_local("Deine Hände sind gerade voll.")
		return
	an = true
	_werfen()


func _process(_delta: float) -> void:
	if not an:
		return
	if not Input.is_action_pressed("stamm") or main.overlay_kind != "" or main.local_player == null or not main.local_player._playing() \
			or int(main.carry.get(main._my_id(), 0)) <= 0:
		an = false
		return
	_werfen()


func _werfen() -> void:
	var now := Time.get_ticks_msec()
	if now < bereit_ms:
		return
	bereit_ms = now + TAKT_MS
	var lp = main.local_player
	req_stamm.rpc_id(1, Basis(Vector3.UP, lp.yaw) * Vector3(0, 0, -clampf(6.0 + lp.pitch * 4.0, WEIT_MIN, WEIT_MAX)))


@rpc("any_peer", "call_local", "reliable")
func req_stamm(weg: Vector3) -> void:
	if not multiplayer.is_server() or not weg.is_finite():
		return
	var s: int = main._sender()
	var p = main._player(s)
	var now := Time.get_ticks_msec()
	if p == null or now < int(srv_ms.get(s, -9999)) + TAKT_MS - 100 or (main.carry_list.get(s, []) as Array).is_empty():
		return
	srv_ms[s] = now
	weg.y = 0.0
	var ziel := _ziel(p, weg.limit_length(WEIT_MAX).rotated(Vector3.UP, randf_range(-0.14, 0.14)))  # etwas gestreut, sonst liegen alle ineinander
	if ziel == Vector3.INF:
		main._tell(s, "Hier ist kein Platz zum Werfen.")
		return
	var lst: Array = main.carry_list[s]
	var l: Array = lst.pop_back()
	main._set_carry_list(s, lst)
	var id: int = main.next_drop_id
	main._server_spawn_drop(ziel, "holz", float(l[1]), int(l[0]), int(l[2]) if l.size() > 2 else 1)
	flug.rpc(id, s, ziel)


## Landeplatz: so weit wie gewünscht, aber nicht durch Wände, nicht in Bäume oder Sachen und nicht in gesperrte Zonen
## drueber = hoher Bogen über Bäume und Dächer: nur der Landeplatz muss frei sein
func _ziel(p: Node3D, weg: Vector3, drueber := false) -> Vector3:
	var len := weg.length()
	if len < 0.1:
		return Vector3.INF
	var dir := weg / len
	var von: Vector3 = p.global_position
	var raum: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var strahl := PhysicsRayQueryParameters3D.create(von + Vector3(0, 1.3, 0), von + Vector3(0, 1.3, 0) + weg, 1 | 2, [p.get_rid()])
	var hit := raum.intersect_ray(strahl)
	if not hit.is_empty() and not drueber:
		len = main._flat(hit.position).distance_to(main._flat(von)) - 0.5
	var kugel := SphereShape3D.new()
	kugel.radius = 0.35
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = kugel
	frage.collision_mask = 1
	frage.exclude = [p.get_rid()]
	while len >= 0.8:
		var q: Vector3 = main._flat(von) + dir * len
		frage.transform.origin = q + Vector3(0, 0.7, 0)
		if (drueber or main.zone_at(q) <= maxi(main.unlocked_zone, main.zone_at(von))) and not main._tree_near(q, 0.35) and raum.intersect_shape(frage, 1).is_empty():
			return q
		len -= 0.5
	return Vector3.INF


@rpc("authority", "call_local", "reliable")
func flug(id: int, peer: int, nach: Vector3) -> void:
	if not main.drops.has(id):
		return
	main.drops[id]["von"] = peer
	main.drops[id]["ms"] = Time.get_ticks_msec()
	var p = main._player(peer)
	if p == null or DisplayServer.get_name() == "headless":
		return
	if p == main.local_player and p.first_person:
		main.haende.wurf()
	else:
		p.hammer_t = 0.35  # Arm schwingt einmal durch
	var n: Node3D = main.drops[id].node
	for tw in n.get_meta("tw", []):  # nicht vom Himmel plumpsen
		if tw is Tween and tw.is_valid():
			tw.kill()
	nach.y = 0.3
	var start: Vector3 = p.global_position + Vector3(0, 0.95, 0) + Basis(Vector3.UP, p.yaw) * Vector3(-0.35, 0, -0.9)
	var dreh := n.rotation.y
	n.position = start
	main.play_sfx("pop", start, -5.0, randf_range(0.6, 0.75))
	var tw := n.create_tween()
	n.set_meta("tw", [tw])
	tw.tween_method(func(v: float):
		n.position = start.lerp(nach, v) + Vector3(0, sin(v * PI) * 1.1, 0)
		n.rotation = Vector3(PI / 2 + v * TAU, dreh, 0)
		n.scale = Vector3.ONE * lerpf(0.35, 1.0, minf(1.0, v * 2.0)), 0.0, 1.0, FLUG)
	tw.tween_callback(func(): main._clack(nach))
	tw.tween_property(n, "position", nach + Vector3(0, 0.25, 0), 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position", nach, 0.1).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): main._clack(nach, 0.6))


## Eigener Wurf, den der Magnet noch liegen lässt? Frei wird er, wenn man weg war und wiederkommt oder nach 3 s drüberläuft.
func meiner(d: Dictionary, dist: float) -> bool:
	if int(d.get("von", 0)) != main._my_id():
		return false
	if dist > main.magnet_r() + 1.0 or (dist < 1.4 and Time.get_ticks_msec() - int(d.ms) > RUHE_MS):
		d.erase("von")
		return false
	return true


func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var alt: Array = main.carry_list.get(1, []).duplicate(true)
	var ort: Vector3 = lp.position
	lp.position = main.SPAWN + Vector3(0, 0.1, 0)
	main._set_carry_list(1, [[1, 10.0, 1], [2, 33.0, 3]])
	srv_ms.erase(1)
	var id: int = main.next_drop_id
	for r in 4:  # irgendeine Richtung ist am Startplatz frei
		req_stamm(Basis(Vector3.UP, r * PI / 2) * Vector3(0, 0, -99.0))
		srv_ms.erase(1)
		if main.next_drop_id != id:
			break
	if not main.drops.has(id) or main.carry_list[1].size() != 1 or int(main.drop_zone.get(id, 0)) != 2 or absf(float(main.drop_val.get(id, 0.0)) - 33.0) > 0.01 or int(main.guete.drop_q.get(id, 1)) != 3:
		f.append("wurf: Stamm %s, Rucksack %s" % [main.drops.has(id), str(main.carry_list[1])])
	else:
		var d: Dictionary = main.drops[id]
		var weit: float = main._flat(d.node.position).distance_to(main._flat(lp.position))
		if weit > WEIT_MAX + 0.1 or weit < 0.7:
			f.append("wurf weite %.1f" % weit)
		if not meiner(d, 2.0) or not meiner(d, 1.0) or meiner(d, main.magnet_r() + 2.0) or meiner(d, 1.0):
			f.append("wurf magnet")
		main._server_take(1, id)
		if main.drops.has(id) or main.carry_list[1].size() != 2 or main.carry_list[1][1] != [2, 33.0, 3]:
			f.append("wurf aufheben %s" % str(main.carry_list[1]))
	main._set_carry_list(1, [])
	var n: int = main.next_drop_id
	srv_ms.erase(1)
	req_stamm(Vector3(0, 0, -5))
	req_stamm(Vector3(NAN, 0, 0))
	if main.next_drop_id != n:
		f.append("wurf ohne Holz")
	main._set_carry_list(1, alt)
	lp.position = ort
	return f + _tasten_test()


## Alte Tastenbelegung (Wirbelwind auf [Q], anderes auf [Q]) darf nie zwei Dinge auf eine Taste legen
func _tasten_test() -> Array:
	var f := []
	var alt: Dictionary = main.cfg.keys
	for k in [{}, {"ab_wirbel": "k:%d" % KEY_Q}, {"mount": "k:%d" % KEY_Q}]:
		main.cfg.keys = k.duplicate()
		_neu_belegen()
		var n := 0
		for a in InputMap.get_actions():
			if not str(a).begins_with("ui_"):
				n += InputMap.action_get_events(a).filter(func(e): return e is InputEventKey and e.physical_keycode == KEY_Q).size()
		if n != 1:
			f.append("wurf: %d Dinge auf [Q] bei %s" % [n, str(k)])
	main.cfg.keys = {}
	_neu_belegen()
	main._taste_setzen("mount", "k:%d" % KEY_Q)  # belegte Taste: die beiden tauschen
	if main._tasten_code("mount") != ["k:%d" % KEY_Q] or main._tasten_code("stamm") != ["k:%d" % KEY_H]:
		f.append("wurf: Tausch %s %s" % [main._tasten_code("mount"), main._tasten_code("stamm")])
	main._tasten_zurueck()
	if main._tasten_code("stamm") != ["k:%d" % KEY_Q] or not main.cfg.keys.is_empty():
		f.append("wurf: Belegung zurück")
	main.cfg.keys = alt
	_neu_belegen()
	return f


func _neu_belegen() -> void:
	for a in ["stamm", "ab_wirbel", "mount"]:
		InputMap.erase_action(a)
	main._setup_input()
	main._apply_bindings()
