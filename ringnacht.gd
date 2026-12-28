extends "res://einfallort.gd"
## Update 214 "Der Wald bei Vollmond": einmal im Monat (jede 30. Nacht, zuerst in der 15.) steht ein riesiger Mond am Himmel und in jedem Stumpf
## leuchten die Jahresringe (shaders/rinde.gdshader, ringlicht). Wer an einen Stumpf tritt, lässt ihn klingen: Lichtringe steigen auf, jeder neue
## Stumpf klingt einen Ton höher. Nach sieben Stümpfen in einer Nacht zwinkert der Mond und lässt etwas fallen, je Spieler einmal in dieser Nacht.
## Es wird nichts gespeichert: welche Nacht es ist, sagt prog.naechte, der Lohn hängt am Tageslimit.

const PLATZ := AABB()
const MONAT := 30
const NACHT := 15             # durch 3 teilbar, also ist ohnehin Vollmond (welt2.vollmond)
const STUMPF_ZAHL := 7
const TON := [0.75, 0.84, 0.94, 1.0, 1.12, 1.26, 1.5]
const FARBE := Color(1.0, 0.86, 0.45)

var k := 0.0                  # 0 = aus, 1 = alle Ringe leuchten
var gesetzt := -1.0
var takt := 0.0
var war := false
var besucht := {}             # diese Nacht schon berührte Stümpfe (nur ich)
var klang := {}               # Host: Spieler -> {Stumpf: true} in dieser Nacht
var zwinker := 0.0            # welt2._mond: der Mond wird kurz schmal
var _ring: Mesh
var _stoff: StandardMaterial3D


func offen() -> bool:
	return true


func bauen() -> void:
	pass


func dran() -> bool:
	return int(main.prog.get("naechte", 0)) % MONAT == NACHT


func an() -> bool:
	return dran() and main.day_time > 0.8 or dran() and main.day_time < 0.25


## Größe des Mondes (welt2._mond)
func mond_gross() -> float:
	return lerpf(1.25, 2.1, k)


func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	var jetzt := an()
	if jetzt != war:
		war = jetzt
		besucht = {}
		klang = {}
		if jetzt and not headless:
			main.show_banner("DER GROSSE VOLLMOND", "Heute Nacht leuchten die Jahresringe in jedem Stumpf. Tritt an einen heran!")
			main.play_sfx("funkeln", null, -2.0, 0.7)
	k = move_toward(k, 1.0 if jetzt else 0.0, delta / 5.0)
	zwinker = maxf(0.0, zwinker - delta)
	if k != gesetzt:
		gesetzt = k
		if main.bark_shader:
			main.bark_shader.set_shader_parameter("ringlicht", k)
	if k <= 0.5:
		return
	takt -= delta
	if takt <= 0.0:
		takt = 0.15
		var i := stumpf_bei(main.local_player.global_position)
		if i >= 0 and not besucht.has(i):
			besucht[i] = true
			req_klang.rpc_id(1, i)


## Der Stumpf, an dem p steht (-1 = keiner). Zustand 2 ist ganz weg, da ist kein Stumpf
func stumpf_bei(p: Vector3) -> int:
	var c := Vector2i(floori(p.x / main.CHUNK), floori(p.z / main.CHUNK))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i in main.chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if main.t_state[i] == 1 and main._flat(p).distance_to(main.tree_pos(i)) < main.tree_r(i) + 1.3:
					return i
	return -1


@rpc("any_peer", "call_local", "reliable")
func req_klang(i: int) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or not an() or i < 0 or i >= main.t_state.size() or main.t_state[i] != 1 or main._flat(p.global_position).distance_to(main.tree_pos(i)) > main.tree_r(i) + 4.0:
		return
	var d: Dictionary = klang.get_or_add(s, {})
	if d.has(i):
		return
	d[i] = true
	klang_fx.rpc(i, d.size() - 1)
	if d.size() == STUMPF_ZAHL:
		if fk.heute_frei(s, "ringnacht", 1):
			fk.heute_plus(s, "ringnacht")
			main._give(s, "bernstein", 2)
			main._tell(s, "Sieben Stümpfe haben für dich gesungen. Der Mond zwinkert dir zu und lässt 2 Bernstein fallen.")
		zwinker_fx.rpc(i)


@rpc("authority", "call_local", "reliable")
func klang_fx(i: int, n: int) -> void:
	if headless or i >= main.t_state.size() or main.local_player == null or main.local_player.global_position.distance_squared_to(main.tree_pos(i)) > 3600.0:
		return
	var o: Vector3 = main.tree_pos(i) + Vector3(0, 0.75, 0)
	main.play_sfx("z_kling", o, 1.0, TON[n % TON.size()])
	for w in 3:
		_lichtring(o, main.tree_r(i), 0.16 * w)
	main.chips(o + Vector3(0, 0.3, 0), FARBE, 8)


## Ein Ring aus Licht steigt aus dem Stumpf, wird größer und verschwindet
func _lichtring(o: Vector3, r: float, nach: float, hoch := 2.4) -> void:
	if _ring == null:
		var t := TorusMesh.new()
		t.inner_radius = 0.92
		t.outer_radius = 1.0
		t.rings = 20
		t.ring_segments = 4
		_ring = t
		_stoff = StandardMaterial3D.new()
		_stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_stoff.albedo_color = FARBE
	var m := MeshInstance3D.new()
	m.mesh = _ring
	m.material_override = _stoff
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(m)
	m.global_position = o
	m.scale = Vector3(r * 0.3, r * 0.5, r * 0.3)
	m.visible = false
	var tw := m.create_tween()
	tw.tween_interval(nach)
	tw.tween_callback(m.show)
	tw.tween_property(m, "position:y", o.y + hoch, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "scale", Vector3(r * 1.5, r * 0.5, r * 1.5), 1.1)
	tw.tween_property(m, "scale", Vector3(r * 1.7, 0.001, r * 1.7), 0.25)
	tw.tween_callback(m.queue_free)


@rpc("authority", "call_local", "reliable")
func zwinker_fx(i: int) -> void:
	if headless:
		return
	zwinker = 1.6
	if main.local_player.global_position.distance_squared_to(main.tree_pos(i)) > 3600.0:
		return
	var o: Vector3 = main.tree_pos(i) + Vector3(0, 0.8, 0)
	for w in 9:
		_lichtring(o, main.tree_r(i) * 0.8, 0.09 * w, 9.0)
	main.confetti_at(o + Vector3(0, 1.5, 0))
	main.play_sfx("funkeln", o, 2.0)


func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("naechte", 0), main.day_time, main.local_player.global_position, main.inv.duplicate(true), main.prog.get("tag_limit")]
	if NACHT % 3 != 0 or MONAT % 3 != 0:
		f.append("ringnacht ohne Vollmond")
	main.prog.erase("tag_limit")
	klang = {}
	main.day_time = 0.9
	main.prog["naechte"] = NACHT + 1
	if an():
		f.append("ringnacht in jeder Nacht")
	main.prog["naechte"] = NACHT + MONAT
	var idx := []
	for i in main.chunk_trees.values()[0]:
		idx.append(i)
	for n in range(1, main.chunk_trees.size()):
		if idx.size() >= STUMPF_ZAHL:
			break
		idx.append_array(main.chunk_trees.values()[n])
	var stand := []
	var hatte := int(main.inv.get(main._pname(1), {}).get("bernstein", 0))
	for i in idx.slice(0, STUMPF_ZAHL):
		stand.append([i, main.t_state[i]])
		main.local_player.global_position = main.tree_pos(i)
		main.t_state[i] = 0
		req_klang(i)       # ein Baum klingt nicht
		main.t_state[i] = 1
		if stumpf_bei(main.tree_pos(i)) < 0:
			f.append("ringnacht findet Stumpf %d nicht" % i)
		req_klang(i)
		req_klang(i)       # derselbe Stumpf zählt einmal
	for s in stand:
		main.t_state[s[0]] = s[1]
	if klang.get(1, {}).size() != STUMPF_ZAHL or fk.heute_frei(1, "ringnacht", 1):
		f.append("ringnacht: %d Stümpfe, Lohn offen %s (hatte %d)" % [klang.get(1, {}).size(), fk.heute_frei(1, "ringnacht", 1), hatte])
	klang = {}
	main.prog["naechte"] = alt[0]
	main.day_time = alt[1]
	main.local_player.global_position = alt[2]
	main.inv = alt[3]
	main.prog.erase("tag_limit")
	if alt[4] != null:
		main.prog["tag_limit"] = alt[4]
	return f


## --spass=ringnacht
func posen() -> void:
	for b in [["ringnacht", 1.6], ["ringnacht_oben", 5.0]]:
		main.shot_posen.append([b[0], func():
			var a: float = main.trail_angle(1, lerpf(main.ZR[1], main.ZR[2], 0.4))
			var o: Vector3 = main._at_q(a, lerpf(main.ZR[1], main.ZR[2], 0.4))
			main.unlocked_zone = maxi(main.unlocked_zone, 4)
			main.world_event = ""
			main.draussen.klima.force = "trocken"
			main.prog["naechte"] = NACHT
			main.day_time = 0.92
			for i in main._trees_near(o, 16.0):
				main.fell_tree(i, Vector3(cos(a), 0, sin(a)))
			main._pose(o + Vector3(0, float(b[1]) - 1.6, 0), o + Vector3(cos(a), 0.3, sin(a)) * 9.0, -0.1)
			main.zonen.sofort(o)
			await get_tree().create_timer(7.0).timeout
			var st := stumpf_nah(o)
			if b[0] == "ringnacht_oben":  # von oben auf die Jahresringe
				var weg: Vector3 = (o - main.tree_pos(st)).normalized()
				main._pose(main.tree_pos(st) + weg * (main.tree_r(st) + 1.7), main.tree_pos(st), -0.6)
			fk.letzter._in(0.7, klang_fx.bind(st, 0))])  # nach der Pose wartet main noch 1,2 s bis zum Bild


func stumpf_nah(o: Vector3) -> int:
	var best := 0
	for c in main.chunk_trees.values():
		for i in c:
			if main.t_state[i] == 1 and main.tree_pos(i).distance_squared_to(o) < main.tree_pos(best).distance_squared_to(o):
				best = i
	return best
