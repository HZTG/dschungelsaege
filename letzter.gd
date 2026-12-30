extends "res://einfallort.gd"
## Update 214 "Beim allerletzten Schlag": je nach Holz passiert beim Umfallen etwas anderes, 25 Zonen, 22 verschiedene Abschiede (ABSCHIED).
## Damit es nach hundert Bäumen nicht nervt: groß nur bei dicken Bäumen und je Spieler höchstens alle RUHE Sekunden, klein (nur ein paar Teile,
## leise) bei etwa jedem fünften. Der Host sagt an, alle sehen dasselbe. Zeit anhalten und Kamera mitdrehen gibt es nur, wenn man allein
## spielt, und die Kamera lässt sofort los, wenn man selbst schaut. Die Steuerung bleibt immer frei.

const PLATZ := AABB()
const GLB214 := "res://models/waldorte214.glb"
const RUHE := 45.0
const KLEIN_JEDER := 5
const STILL := 0.12           # so langsam läuft die Zeit
const STILL_S := 0.32         # so lange (echte Sekunden)
const ABSCHIED := ["", "xylophon", "zapfen", "segler", "voegel", "bananen", "verbeugung", "geist", "blueten", "jubel", "affe", "froschchor", "tasten", "xylophon",
	"wirbel", "platsch", "funken", "aschering", "kristall", "sporen", "wolke", "blueten", "goldstaub", "stern", "regenbogen", "uralt"]
const LEITER := [1.0, 1.122, 1.26, 1.335, 1.498, 1.682, 1.888, 2.0]
const JUBEL := ["Hurra!", "Noch einer!", "Das war der Größte!", "Zugabe!", "Bravo!"]
const BAUM_SAGT := ["Endlich mal hinlegen.", "Das war ein schöner Platz.", "Aus mir wird mal ein Stuhl!", "Gut gezielt. Danke fürs Kitzeln.", "Ich war mal eine Nuss, stell dir vor."]

var letzt := {}               # Host: Spieler -> ms des letzten großen Abschieds
var dreh := {}                # Kamera folgt: {ziel, t, yaw, pitch}
var still := false


func offen() -> bool:
	return true


func bauen() -> void:
	pass


## Host, aus funktionen.on_fell: der Baum ist gerade gefällt, fell_tree kommt gleich danach
func gefaellt(s: int, i: int) -> void:
	var z: int = main.t_zone[i]
	if z < 1 or z >= ABSCHIED.size() or i == main.stur.baum:
		return
	var jetzt := Time.get_ticks_msec()
	var gross: bool = main.t_size[i] == 2 and jetzt - int(letzt.get(s, -99999)) > RUHE * 1000.0
	if gross:
		letzt[s] = jetzt
	elif absi(hash(i * 31 + 214)) % KLEIN_JEDER != 0:
		return
	var p = main._player(s)
	var weg: Vector3 = main.tree_pos(i) - main._flat(p.global_position) if p else Vector3.FORWARD
	abschied_fx.rpc(i, s, weg.normalized() if weg.length() > 0.05 else Vector3.FORWARD, gross, randi() % 1000)


@rpc("authority", "call_local", "reliable")
func abschied_fx(i: int, peer: int, dir: Vector3, gross: bool, zufall: int) -> void:
	if headless or i < 0 or i >= main.t_pos.size() or main.local_player == null or main.local_player.global_position.distance_to(main.tree_pos(i)) > (60.0 if gross else 30.0):
		return
	if gross and peer == main._my_id() and main.pause.allein() and not fk.im_lied() and not main.film.an:
		if zufall % 3 == 0:
			_zeit_still()
		elif zufall % 3 == 1:
			var lp = main.local_player
			dreh = {"ziel": main.tree_pos(i) + dir * main.tree_h(i) * 0.75 + Vector3(0, 1.2, 0), "t": 0.0, "yaw": lp.yaw, "pitch": lp.pitch}
	get_tree().create_timer(main.fall_time(i)).timeout.connect(zeigen.bind(ABSCHIED[main.t_zone[i]], i, dir, gross, zufall))


## Einen Wimpernschlag lang steht alles. Nur allein: im Mehrspieler liefe die Uhr sonst auseinander
func _zeit_still() -> void:
	if still or Engine.time_scale != 1.0:
		return
	still = true
	Engine.time_scale = STILL
	get_tree().create_timer(STILL_S, true, false, true).timeout.connect(func():
		still = false
		if main.pause.an:  # mitten hinein kam die Pause und merkt sich die Zeitlupe
			main.pause.tempo = 1.0
		elif is_equal_approx(Engine.time_scale, STILL):
			Engine.time_scale = 1.0)


func _process(delta: float) -> void:
	if dreh.is_empty():
		return
	var lp = main.local_player
	dreh.t += delta
	if lp == null or dreh.t > 1.5 or absf(angle_difference(lp.yaw, dreh.yaw)) > 0.01 or absf(lp.pitch - dreh.pitch) > 0.01 or main.von_oben():  # schaut selbst woanders hin
		dreh = {}
		return
	var zu: Vector3 = dreh.ziel - lp.cam.global_position
	var k := minf(1.0, delta * 2.2)
	lp.yaw = lerp_angle(lp.yaw, atan2(-zu.x, -zu.z), k)
	lp.pitch = lerpf(lp.pitch, clampf(atan2(zu.y, main._flat(zu).length()), -0.6, 0.5), k)
	dreh.yaw = lp.yaw
	dreh.pitch = lp.pitch


# ---------------------------------------------------------------- Abschiede (alle Rechner, aus dem Ort des Baums)

func _ding(mesh: String, pos: Vector3, gr := 1.0, glb := GLB214) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * gr
	return mi


func _frucht(name: String, pos: Vector3, gr := 1.0) -> MeshInstance3D:
	var mi: MeshInstance3D = fk.teil(main, "fruechte" if name in ["Banane", "Kokos"] else "tiere", name, pos, randf() * TAU, gr)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _weg(n: Node3D, tw: Tween, nach := 0.0) -> void:
	if nach > 0.0:
		tw.tween_interval(nach)
	tw.tween_property(n, "scale", n.scale * 0.02, 0.35)
	tw.tween_callback(n.queue_free)


func _in(sek: float, f: Callable) -> void:
	get_tree().create_timer(sek).timeout.connect(f)


## n Teile fallen rund um mitte herunter, hüpfen einmal und verschwinden
func _regen(teile: Array, mitte: Vector3, r: float, hoch: float, klang := "", tief := 0.08) -> void:
	for i in teile.size():
		var m: Node3D = teile[i]
		var w := i * 2.4 + randf()
		var ziel := mitte + Vector3(cos(w), 0, sin(w)) * r * sqrt(randf_range(0.1, 1.0)) + Vector3(0, tief, 0)
		m.global_position = ziel + Vector3(0, hoch + randf(), 0)
		var tw := m.create_tween()
		tw.tween_interval(0.07 * i)
		tw.tween_property(m, "global_position", ziel, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(m, "rotation", Vector3(randf_range(-2, 2), randf_range(-6, 6), randf_range(-2, 2)), 0.6)
		if klang != "" and i < 5:
			tw.parallel().tween_callback(func(): main.play_sfx(klang, ziel, -8.0, randf_range(1.2, 1.7))).set_delay(0.25)
		_weg(m, tw, 1.6)


## n Teile schweben langsam hoch oder herab
func _schweben(teile: Array, mitte: Vector3, r: float, von: float, bis: float, dauer: float) -> void:
	for i in teile.size():
		var m: Node3D = teile[i]
		var w := i * 2.4
		m.global_position = mitte + Vector3(cos(w) * r * (0.3 + 0.7 * randf()), von + randf() * 0.8, sin(w) * r * (0.3 + 0.7 * randf()))
		var tw := m.create_tween()
		tw.tween_property(m, "global_position", m.global_position + Vector3(cos(w + 1.0), 0, sin(w + 1.0)) * r * 0.6 + Vector3(0, bis - von, 0), dauer * randf_range(0.8, 1.2)).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(m, "rotation:y", randf_range(-5, 5), dauer)
		_weg(m, tw)


func _sagen(n: Node3D, h: float, text: String, sek := 2.4) -> void:
	sagt({"n": n}, h, text, sek)


func zeigen(was: String, i: int, dir: Vector3, gross: bool, zufall: int) -> void:
	if main.local_player == null:
		return
	var o: Vector3 = main.tree_pos(i)
	var h: float = main.tree_h(i)
	var r: float = main.tree_r(i)
	var krone := o + dir * h * 0.75
	var viel := (12 if gross else 4) / (2 if main.mobile else 1)
	var laut := 0.0 if gross else -7.0
	var viele := func(mesh: String, n: int, gr: float) -> Array: return range(n).map(func(_k): return _ding(mesh, krone, gr * randf_range(0.8, 1.2)))
	match was:
		"xylophon", "tasten":  # der Stamm klingt der Länge nach: Bambus hell, Ebenholz tief wie ein Klavier
			var n := 8 if gross else 3
			for k in n:
				var ort := o + dir * h * (0.15 + 0.8 * k / n) + Vector3(0, 0.6, 0)
				_in(0.09 * k, func():
					main.play_sfx("marimba", ort, 1.0 + laut, LEITER[k] * (1.0 if was == "xylophon" else 0.5))
					main.chips(ort, Color(0.75, 0.9, 0.45) if was == "xylophon" else Color(0.95, 0.93, 0.88), 4))
			if gross:
				_in(0.95, func(): main.play_sfx("marimba", o, 0.0, 2.0 if was == "xylophon" else 0.5))
		"zapfen":
			_regen(viele.call("FinZapfen", viel, 1.2), krone, 3.0, 5.0, "holzblock")
		"segler":  # ein Blatt segelt herunter, darauf sitzt ein Frosch
			var b := _ding("FinBlatt", krone + Vector3(0, 6, 0), 1.3 if gross else 0.8)
			if gross:
				var f := _frucht("Frosch", Vector3.ZERO, 1.6)
				f.reparent(b, false)
				f.position = Vector3(0, 0.12, 0)
				_in(3.0, func(): main.play_sfx("quak", krone, 0.0))
			var tw := b.create_tween()
			tw.tween_method(func(t: float):
				b.global_position = krone + Vector3(sin(t * 7.0) * 1.8 * (1.0 - t), 6.0 * (1.0 - t) + 0.12, cos(t * 7.0) * 0.8 * (1.0 - t))
				b.rotation = Vector3(0, t * 3.0, sin(t * 7.0) * 0.35 * (1.0 - t)), 0.0, 1.0, 3.2)
			_weg(b, tw, 1.4)
		"voegel":
			main.vogel_weg(o + Vector3(0, h * 0.6, 0))
			if gross:
				_in(0.3, func(): main.vogel_weg(krone + Vector3(0, 2, 0)))
				_schweben(range(viel).map(func(_k): return _ding("FinBlatt", krone, 0.3)), krone, 2.6, 4.5, 0.2, 2.6)
		"bananen":
			_regen(range(viel).map(func(_k): return _frucht("Banane", krone, 1.3)), krone, 2.6, 5.0, "plumps")
			if gross:
				main.play_sfx("schnatter", krone, 0.0, 1.2)
		"verbeugung":  # die Nachbarn nicken ihm zu
			var n := 0
			for j in main._trees_near(o, 13.0):
				if n >= (8 if gross else 2):
					break
				n += 1
				_in(0.12 * n, func():
					main.hg.federn(j)
					main.hg.laub(main.tree_pos(j) + Vector3(0, main.tree_h(j) * 0.9, 0), main._tree_colors(j)[1], 1.5))
			if gross:
				main.play_sfx("creak", o, 0.0, 0.6)
		"geist":  # ein Waldgeist steigt auf, winkt und löst sich auf
			var g := _ding("FinGeist", o + Vector3(0, 0.6, 0), 0.1)
			main.play_sfx("funkeln", o, laut, 0.7)
			var zu: Vector3 = main.local_player.global_position - o
			g.rotation.y = atan2(-zu.x, -zu.z)
			var tw := g.create_tween()
			tw.tween_property(g, "scale", Vector3.ONE * (1.35 if gross else 0.6), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			for k in 3:
				tw.tween_property(g, "rotation:z", 0.25, 0.25)
				tw.tween_property(g, "rotation:z", -0.25, 0.25)
			tw.tween_property(g, "global_position:y", 7.0, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_weg(g, tw)
			if gross:
				_sagen(g, 1.9, "Huhu! Danke, da drin war es eng.", 3.0)
		"blueten":
			_schweben(viele.call("FinBluete", viel + 4 if gross else viel, 1.4), krone, 3.2, 5.0, 0.1, 3.4)
			main.play_sfx("raschel", krone, laut, 1.3)
		"jubel":  # Tiere kommen heraus und klatschen
			main.play_sfx("applaus" if gross else "klatsch", o, -4.0 + laut)
			for k in (3 if gross else 1):
				var w := k * 2.1 + zufall
				var ort := o + dir.rotated(Vector3.UP, PI * 0.5 + (w if gross else 0.0)) * (r + 1.8)
				var t := _ding(["HwEich", "HwMaus", "HwSpecht"][(k + zufall) % 3], ort, 0.05)
				var hin: Vector3 = main.local_player.global_position - ort
				t.rotation.y = atan2(-hin.x, -hin.z)
				var tw := t.create_tween()
				tw.tween_property(t, "scale", Vector3.ONE * 1.5, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				for q in 5:
					tw.tween_property(t, "global_position:y", 0.45, 0.13).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
					tw.tween_property(t, "global_position:y", 0.0, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				_weg(t, tw, 0.3)
				if k == 0 and gross:
					_sagen(t, 1.2, JUBEL[zufall % JUBEL.size()], 1.8)
		"affe":  # an der letzten Liane schwingt noch jemand vorbei
			var f: Dictionary = FIG.bauen(main, main, "affe", o, 0.0) if gross else {}
			if f.is_empty():
				_regen(viele.call("FinBlatt", 3, 0.35), krone, 2.0, 4.0)
				return
			main.play_sfx("huiii", o, 0.0, 1.2)
			var quer := dir.cross(Vector3.UP)
			f.n.scale = Vector3.ONE * 0.9
			f.n.rotation.y = atan2(-quer.x, -quer.z)
			f.arm_l.rotation.x = 3.0
			f.arm_r.rotation.x = 3.0
			var tw: Tween = f.n.create_tween()
			tw.tween_method(func(t: float): f.n.global_position = o + quer * lerpf(-9.0, 9.0, t) + Vector3(0, 1.4 + 5.5 * pow(absf(t * 2.0 - 1.0), 2.0), 0) - dir * 1.5, 0.0, 1.0, 1.5)
			_weg(f.n, tw)
			_sagen(f.n, 2.0, "Das war meine Haltestelle!", 1.6)
		"froschchor":
			for k in (7 if gross else 2):
				_in(0.16 * k, func(): main.play_sfx("quak", o + Vector3(randf_range(-5, 5), 0.3, randf_range(-5, 5)), laut, [1.0, 1.0, 1.3, 1.15, 1.0, 0.8, 0.6][k]))
			for k in (3 if gross else 1):
				var f := _frucht("Frosch", o, 1.8)
				var w := k * 2.1 + zufall
				var tw := f.create_tween()
				tw.tween_method(func(t: float): f.global_position = o + Vector3(cos(w), 0, sin(w)) * (r + 0.6 + 3.5 * t) + Vector3(0, absf(sin(t * PI * 3.0)) * 0.9, 0), 0.0, 1.0, 1.4)
				_weg(f, tw, 0.4)
		"wirbel":  # Herbstlaub dreht sich einmal um den Stumpf
			main.play_sfx("wusch", o, laut, 0.7)
			for k in viel + 4:
				var b := _ding("FinBlatt", o, randf_range(0.2, 0.38))
				var w := k * 0.7
				var tw := b.create_tween()
				tw.tween_method(func(t: float):
					b.global_position = o + Vector3(cos(w + t * 8.0), 0, sin(w + t * 8.0)) * (r + 0.6 + 1.8 * t) + Vector3(0, 0.3 + 4.5 * t * (0.5 + 0.06 * k), 0)
					b.rotation = Vector3(t * 9.0, w, t * 7.0), 0.0, 1.0, 2.0)
				_weg(b, tw)
		"platsch":
			main.play_sfx("platsch", krone, 2.0 + laut, 0.8)
			for k in (4 if gross else 1):
				main.chips(krone + Vector3(randf_range(-2, 2), 0.4, randf_range(-2, 2)), Color(0.45, 0.8, 1.0), 12)
			if gross:
				_in(0.7, func(): main.play_sfx("ente", krone, 0.0))
				var g: Node3D = fk.teil(main, "orte7", "BadEnte", krone, zufall, 1.6)
				_in(2.8, g.queue_free)
				_sagen(g, 1.2, "Nak! Wer hat das Bad eingelassen?", 2.2)
		"funken":  # Glutholz sprüht wie ein Lagerfeuer
			main.play_sfx("dampf", o, laut, 1.3)
			_schweben(viele.call("FinStern", viel, 0.35), krone, 1.6, 0.4, 6.0, 1.6)
			main.chips(krone + Vector3(0, 0.5, 0), Color(1.0, 0.5, 0.15), 20 if gross else 8)
		"aschering":  # die Aschewolke wird zum Ring und steigt auf
			for k in (3 if gross else 1):
				var q := _ding("FinRing", o + Vector3(0, 0.8, 0), 0.2)
				var tw := q.create_tween()
				tw.tween_interval(0.4 * k)
				tw.tween_property(q, "scale", Vector3.ONE * (r + 1.6 - 0.4 * k), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(q, "global_position:y", 6.0, 2.2)
				_weg(q, tw)
			main.play_sfx("pusten", o, laut, 0.7)
		"kristall":
			_regen(viele.call("FinKristall", viel, 0.9), krone, 3.0, 3.5, "z_kling", 0.2)
			if gross:
				for k in 5:
					_in(0.12 * k, func(): main.play_sfx("z_kling", krone, -2.0, LEITER[7 - k]))
		"sporen":  # leuchtende Sporen steigen auf, und es federt
			main.play_sfx("boing", krone, laut, 0.6)
			_schweben(viele.call("FinStern", viel, 0.22), krone, 2.4, 0.3, 4.5, 3.0)
			if gross:
				main.chips(krone + Vector3(0, 0.8, 0), Color(0.6, 1.0, 0.8), 24)
		"wolke":  # eine kleine Wolke macht sich davon und regnet vor Schreck
			var c := _ding("FinWolke", krone + Vector3(0, 1.0, 0), 0.1)
			var hin: Vector3 = main.local_player.global_position - krone
			c.rotation.y = atan2(-hin.x, -hin.z)
			var tw := c.create_tween()
			tw.tween_property(c, "scale", Vector3.ONE * (2.0 if gross else 0.9), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "global_position", krone + Vector3(0, 3.0, 0), 0.8).set_trans(Tween.TRANS_SINE)
			for k in (4 if gross else 1):
				tw.tween_callback(func(): main.chips(c.global_position - Vector3(0, 0.6, 0), Color(0.5, 0.75, 1.0), 7))
				tw.tween_interval(0.3)
			tw.tween_property(c, "global_position", krone + Vector3(4.0, 12.0, 2.0), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_weg(c, tw)
			if gross:
				_sagen(c, 1.2, "Huch! Hab ich mich erschrocken!", 2.4)
		"goldstaub":
			main.play_sfx("funkeln", krone, laut)
			for k in (4 if gross else 1):
				_in(0.15 * k, func(): main.chips(o + dir * h * (0.2 + 0.2 * k) + Vector3(0, 1.0, 0), Color(1.0, 0.82, 0.3), 14))
			main.hg.ring(o + Vector3(0, 0.6, 0), Vector3.UP, Color(1.0, 0.82, 0.3), 3.0 if gross else 1.2)
		"stern":  # eine Sternschnuppe fliegt aus der Krone nach Hause
			for k in (3 if gross else 1):
				var s := _ding("FinStern", krone + Vector3(0, 0.6, 0), 1.1 - 0.25 * k)
				var tw := s.create_tween()
				tw.tween_interval(0.25 * k)
				tw.tween_method(func(t: float):
					s.global_position = krone + (dir.rotated(Vector3.UP, 0.5 * (k - 1)) * 14.0 * t) + Vector3(0, 0.6 + 26.0 * t * t, 0)
					s.rotation.z = t * 12.0, 0.0, 1.0, 1.5)
				tw.parallel().tween_callback(func(): main.play_sfx("pling", krone, laut, 1.2 + 0.2 * k))
				_weg(s, tw)
		"regenbogen":
			var b := _ding("FinBogen", krone, 0.05)
			b.rotation.y = atan2(-dir.x, -dir.z)
			main.play_sfx("funkeln", krone, laut, 1.2)
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector3.ONE * (1.7 if gross else 0.6), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_weg(b, tw, 1.8)
		"uralt":  # der alte Baum sagt noch etwas, und der Wald ringsum verneigt sich
			if gross:
				var n := Node3D.new()
				main.add_child(n)
				n.global_position = o
				_in(4.0, n.queue_free)
				_sagen(n, 1.8, BAUM_SAGT[zufall % BAUM_SAGT.size()], 3.4)
				main.play_sfx("creak", o, 0.0, 0.5)
				zeigen("verbeugung", i, dir, true, zufall)
			else:
				_regen(viele.call("FinBlatt", 3, 0.35), krone, 2.0, 4.0)


func selbsttest() -> Array:
	var f := []
	if ABSCHIED.size() != int(main.MAX_ZONE) + 1:
		f.append("letzter Schlag: %d Zonen" % ABSCHIED.size())
	letzt = {}
	var klein := 0
	var n := 0
	var dick := -1
	for i in main.t_pos.size():
		if main.t_zone[i] >= 1 and main.t_zone[i] <= main.MAX_ZONE and main.t_size[i] < 2:
			n += 1
			klein += 1 if absi(hash(i * 31 + 214)) % KLEIN_JEDER == 0 else 0
		elif main.t_size[i] == 2 and main.t_zone[i] == 1:
			dick = i
		if n > 5000:
			break
	if klein > n / 4 or klein < n / 7:
		f.append("letzter Schlag: %d von %d" % [klein, n])
	gefaellt(1, dick)
	var ms1 := int(letzt.get(1, 0))
	gefaellt(1, dick)
	if ms1 == 0 or int(letzt[1]) != ms1:
		f.append("letzter Schlag: keine Ruhe zwischen zwei großen")
	letzt = {}
	for was in ["FinZapfen", "FinBluete", "FinGeist", "FinWolke", "FinStern", "FinBlatt", "FinKristall", "FinRing", "FinBogen"]:
		if main.glb_mesh(GLB214, was) == null:
			f.append("letzter Schlag ohne %s" % was)
	return f


## --spass=letzter: jeder Abschied einmal, mitten im Geschehen
func posen() -> void:
	fk.kapitel.set_process(false)
	for z in [2, 3, 5, 7, 8, 9, 10, 14, 16, 17, 18, 20, 23, 24]:
		main.shot_posen.append(["ende_%02d_%s" % [z, ABSCHIED[z]], func():
			main.unlocked_zone = maxi(main.unlocked_zone, z)
			main.day_time = 0.45
			main.world_event = ""
			main.draussen.klima.force = "trocken"
			main.stur.set_process(false)
			var a: float = main.trail_angle(1, lerpf(main.ZR[z - 1], main.ZR[z], 0.5))
			var o: Vector3 = main._at_q(a, lerpf(main.ZR[z - 1], main.ZR[z], 0.5))
			main._pose(o, o + Vector3(cos(a), 0, sin(a)), 0.0)
			main.zonen.sofort(o)
			await get_tree().create_timer(2.0).timeout
			var best := -1
			for i in main._trees_near(o, 16.0):
				if main.t_zone[i] == z and main.tree_pos(i).distance_to(o) > 5.0 and (best < 0 or main.t_size[i] > main.t_size[best]):
					best = i
			if best < 0:
				return
			var zu: Vector3 = (main.tree_pos(best) - o).normalized()
			var quer := zu.cross(Vector3.UP)
			var mitte: Vector3 = main.tree_pos(best) + quer * main.tree_h(best) * 0.75  # dort liegt gleich die Krone
			for i in main._trees_near(mitte - zu * 4.0, 9.0) + main._trees_near(mitte - quer * 4.0, 7.0):
				if i != best:
					main.fell_tree(i, zu)
			await get_tree().create_timer(2.5).timeout
			main.fell_tree(best, quer)
			await get_tree().create_timer(main.fall_time(best) + 1.0).timeout
			var an: Vector3 = main.tree_pos(best) if ABSCHIED[z] in ["jubel", "affe", "wirbel"] else mitte  # die spielen am Stumpf
			var her := quer if ABSCHIED[z] in ["stern", "regenbogen"] else zu  # so steht man beim Fällen: der Baum fällt von einem weg
			main._pose(an - her * 8.5, an, 0.35 if her == quer else 0.08)
			_in(0.35, zeigen.bind(ABSCHIED[z], best, quer, true, 0))])  # nach der Pose wartet main noch 1,2 s bis zum Bild
