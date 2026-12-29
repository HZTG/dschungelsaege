extends Node
## Update 149 (Adrian: "mehr fähigkeiten oder stats zum upgraden"): die sechs Fähigkeiten mit je fünf Stufen (Zahlen, Host,
## Effekte in der Welt, Leiste, Tasten, Controller) und das, was man von den neuen Upgrades sieht und hört.
## Gelernt und verbessert wird am Fenster der Schmiede oder beim Affen-Lehrer (upgfenster._kraefte). Daten: prog.ab_* = Stufe.
## Modelle und Symbole: art/koennen.py -> models/koennen.glb, icons/ab_*.png, icons/u_*.png

var main: Node
var headless := DisplayServer.get_name() == "headless"
const LP := preload("res://lagerplan.gd")
const GLB := "res://models/koennen.glb"
const MAX_STUFE := 5
const MEHR_KRAFT := 0.25   # je Stufe +25 % vom Anfangswert
const MEHR_TEMPO := 0.06   # je Stufe 6 % kürzere Ladezeit
## art: "schaden" (kraft = x-facher Axt-Schaden), "dauer" (kraft = Sekunden), "sog". reich in Metern, reich_plus je Stufe
const LISTE := {
	"ab_stampf": {"name": "Erdstampfer", "zone": 12, "cd": 22.0, "art": "schaden", "kraft": 2.5, "reich": 9.0, "reich_plus": 1.0,
		"desc": "Hochspringen und aufstampfen: eine Welle aus Erde rollt nach vorne und trifft alle Bäume und Wächter."},
	"ab_sog": {"name": "Holz-Sog", "zone": 15, "cd": 40.0, "art": "sog", "kraft": 0.0, "reich": 30.0, "reich_plus": 5.0,
		"desc": "Saugt alles Holz und alle Sachen um dich herum in deinen Rucksack."},
	"ab_wut": {"name": "Holzfäller-Wut", "zone": 16, "cd": 60.0, "art": "dauer", "kraft": 8.0, "reich": 0.0, "reich_plus": 0.0,
		"desc": "Dampf aus den Ohren und eine glühende Axt: du hackst doppelt so schnell."},
	"ab_wirbel": {"name": "Wirbelwind", "zone": 18, "cd": 25.0, "art": "schaden", "kraft": 3.0, "reich": 5.0, "reich_plus": 0.5,
		"desc": "Einmal rundherum: alle Bäume und Wächter um dich herum bekommen Schaden."},
	"ab_abprall": {"name": "Abprall-Axt", "zone": 20, "cd": 18.0, "art": "schaden", "kraft": 2.0, "reich": 14.0, "reich_plus": 1.0,
		"desc": "Die Axt springt von Baum zu Baum, mit jeder Stufe einen Baum weiter."},
	"ab_riese": {"name": "Riesen-Axt", "zone": 22, "cd": 50.0, "art": "schaden", "kraft": 12.0, "reich": 30.0, "reich_plus": 0.0,
		"desc": "Eine riesige Axt fällt vom Himmel auf den Baum oder Wächter, auf den du zeigst."},
}
const ABPRALL_N := 6
const SPRUNG := 0.55       # Erdstampfer: so lange dauert der Sprung
const WELLE := 16.0        # m/s
const KEGEL := 0.6         # halber Winkel der Welle
const FALLZEIT := 0.9      # Riesen-Axt vom Himmel bis zum Baum
const SPLITTER_R := 4.0    # Riesen-Axt: Bäume daneben bekommen ein Viertel ab
const SCHNELLER := 0.5     # Wut: Pause zwischen zwei Schlägen
const ORANGE := Color(1.0, 0.55, 0.15)
const GOLD := Color(1.0, 0.8, 0.25)
const WACHSZEIT := 5.0     # Setzling: vom Trieb bis zum Baum

var bereit_ms := {}        # lokal: Fähigkeit -> Ende der Ladezeit (msec)
var srv_ms := {}           # Host: "peer:fähigkeit" -> Ende (msec)
var wut_ms := {}           # peer -> Ende der Wut (msec), auf allen Rechnern
var bar: GridContainer
var slots := {}
var lb_unten := false      # Controller: LB gehalten
var lb_genutzt := false


# ================================================================ Zahlen

func stufe(k: String) -> int:
	return clampi(int(main.prog.get(k, 0)), 0, MAX_STUFE)


## Update 158: Holzfäller-Level (wie angezeigt), ab dem jede Stufe gelernt werden kann. Die erste kommt mit ihrer Zone, die weiteren
## mitten in den Zonen, wo es vorher bis zu einer Stunde lang nichts Neues gab. So bringt fast jedes späte Level etwas.
const STUFEN_LVL := {
	"ab_stampf": [22, 25, 27, 33, 40],
	"ab_sog": [28, 29, 35, 36, 45],
	"ab_wut": [30, 31, 39, 41, 47],
	"ab_wirbel": [34, 37, 43, 44, 48],
	"ab_abprall": [38, 41, 43, 46, 49],
	"ab_riese": [42, 45, 47, 48, 49],
}


func lvl_fuer(k: String, lv: int) -> int:
	return int(STUFEN_LVL[k][clampi(lv, 1, MAX_STUFE) - 1])


## Zone, in der man dieses Level hat (Maß für den Preis)
func zone_fuer(k: String, lv: int) -> int:
	return clampi(lvl_fuer(k, lv) / 2 + 1, int(LISTE[k].zone), main.MAX_ZONE)


## höchste Stufe, die Zone und Level gerade erlauben
func grenze(k: String) -> int:
	if main.unlocked_zone < int(LISTE[k].zone):
		return 0
	var n := 0
	while n < MAX_STUFE and lvl_fuer(k, n + 1) <= int(main.prog.get("lvl", 0)) + 1:
		n += 1
	return maxi(1, n)


func preis(k: String) -> float:
	var lv := mini(stufe(k) + 1, MAX_STUFE)
	return main.zone_preis_fest(zone_fuer(k, lv)) * (0.5 if lv == 1 else 0.75 + 0.25 * lv)  # Lernen kostet die Hälfte, sonst spart man eine ganze Zone lang darauf


func ladezeit(k: String, lv := 0) -> float:
	return float(LISTE[k].cd) * (1.0 - MEHR_TEMPO * (maxi(1, lv if lv > 0 else stufe(k)) - 1)) * (1.0 - 0.04 * main.u("kopf"))


func kraft(k: String, lv: int) -> float:
	return float(LISTE[k].kraft) * (1.0 + (MEHR_KRAFT if LISTE[k].art == "schaden" else 0.125) * (lv - 1))


func reich(k: String, lv: int) -> float:
	return float(LISTE[k].reich) + float(LISTE[k].reich_plus) * (lv - 1)


## Kurz für JETZT -> DANACH und das Kärtchen in der Leiste
func werte(k: String, lv: int) -> String:
	if lv <= 0:
		return "noch nicht gelernt"
	var s := "alle %d s" % roundi(ladezeit(k, lv))
	match str(LISTE[k].art):
		"dauer":
			return "%s s lang · %s" % [_zahl(kraft(k, lv)), s]
		"sog":
			return "%s m · %s" % [_zahl(reich(k, lv)), s]
	return "%sx Schaden · %s" % [_zahl(kraft(k, lv)), s]


static func _zahl(v: float) -> String:
	return ("%.2f" % v).rstrip("0").rstrip(".")


func schnell(peer: int) -> float:
	return SCHNELLER if Time.get_ticks_msec() < int(wut_ms.get(peer, 0)) else 1.0


## Eintrag für das Upgrade-Fenster
func eintrag(k: String) -> Dictionary:
	var a: Dictionary = LISTE[k]
	var lv := stufe(k)
	var p := preis(k)
	var lock := "MAX" if lv >= MAX_STUFE else ("" if lv < grenze(k) else ("Ab Zone %d" % int(a.zone) if lv == 0 else "Ab Holzfäller-Level %d" % lvl_fuer(k, lv + 1)))
	return {"id": k, "icon": k, "farbe": Color(0.35, 0.62, 0.85), "name": a.name, "stufe": lv, "max": MAX_STUFE, "cap": maxi(lv, grenze(k)),
		"effekt": "%s\nTaste [%s]" % [main.tr(a.desc), main._bind_text(k)], "vorher": werte(k, lv), "nachher": werte(k, mini(lv + 1, MAX_STUFE)),
		"kosten": [main.upgf._geld(p)], "knopf": "LERNEN" if lv == 0 else "VERBESSERN", "lock": lock, "kann": main.money >= p, "preis": main.fmt(p), "fehlt": main.upgf._fehlt(p),
		"kaufen": func(): main.req_buy.rpc_id(1, k)}


# ================================================================ Drücken

## Taste, Controller oder Tippen auf dem Handy
func druecken(k: String) -> void:
	if main.overlay_kind != "" or main.local_player == null or not main.local_player._playing() or main.local_player.auge_k < 1.0:  # Update 165: nicht als Affe oder winzig
		return
	if stufe(k) <= 0:
		main.notify_local("%s kannst du in der Schmiede lernen (ab Zone %d)." % [LISTE[k].name, int(LISTE[k].zone)])
		return
	var rest := (float(bereit_ms.get(k, 0)) - Time.get_ticks_msec()) / 1000.0
	if rest > 0.0:
		main.notify_local("%s lädt noch %d s." % [LISTE[k].name, ceili(rest)])
		return
	var ziel := ""
	if k == "ab_riese":
		ziel = zielen()
		if ziel == "":
			main.notify_local("Zeig mit dem Fadenkreuz auf einen Baum oder Wächter.")
			return
	bereit_ms[k] = Time.get_ticks_msec() + int(ladezeit(k) * 1000.0)
	req.rpc_id(1, k, _vorne(main.local_player), ziel)


func _vorne(p: Node3D) -> Vector3:
	return Basis(Vector3.UP, p.yaw) * Vector3.FORWARD


## Worauf das Fadenkreuz zeigt: "t<Baum>", "s<Wächter>" oder "" (knapp daneben zählt auch)
func zielen() -> String:
	var p: Node3D = main.local_player
	var von: Vector3 = p.blick().origin
	var hin: Vector3 = -p.blick().basis.z
	if p.mob:
		von = p.global_position + Vector3(0, 1, 0)
		hin = _vorne(p)
	var weit := reich("ab_riese", 1)
	var frage := PhysicsRayQueryParameters3D.create(von, von + hin * (weit + p.spring.spring_length))
	frage.exclude = [p.get_rid()]
	frage.collision_mask = 1 | 2
	var hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(frage)
	var c: Object = hit.get("collider")
	if c and c.has_meta("tree_index") and _baum_ok(int(c.get_meta("tree_index"))):
		return "t%d" % int(c.get_meta("tree_index"))
	if c and c.has_meta("special_id") and _wild_ok(int(c.get_meta("special_id"))):
		return "s%d" % int(c.get_meta("special_id"))
	var best := ""
	var gut := 0.35  # rad daneben, weiter weg zählt schlechter
	var flach: Vector3 = main._flat(hin).normalized()
	for z in ziele(p.global_position, weit):
		var ab: Vector3 = _ort(z) - main._flat(p.global_position)
		var w := absf(flach.angle_to(ab)) + ab.length() * 0.006
		if w < gut:
			gut = w
			best = z
	return best


func _baum_ok(i: int) -> bool:
	return i >= 0 and i < main.t_pos.size() and main.t_state[i] == 0 and not main._tz_locked(i)


func _wild_ok(id: int) -> bool:
	return main.specials.has(id) and float(main.specials[id].hp) > 0.0 and not (main.specials[id].type == "mega" and main.unlocked_zone < main.MAX_ZONE)


func _ort(z: String) -> Vector3:
	return main.tree_pos(int(z.substr(1))) if z.begins_with("t") else main._flat(main.specials[int(z.substr(1))].pos)


func _ok(z: String) -> bool:
	return (z.begins_with("t") and _baum_ok(int(z.substr(1)))) or (z.begins_with("s") and _wild_ok(int(z.substr(1))))


func _dick(z: String) -> float:
	return main.tree_r(int(z.substr(1))) if z.begins_with("t") else float(main.specials[int(z.substr(1))].r)


## alle Bäume und besonderen Bäume (Wächter, Boss, Goldbaum ...) im Umkreis, die nächsten zuerst
func ziele(pos: Vector3, r: float) -> Array:
	var p: Vector3 = main._flat(pos)
	var out: Array = main._trees_near(p, r).map(func(i): return "t%d" % i)
	for id in main.specials:
		if _wild_ok(id) and p.distance_to(main._flat(main.specials[id].pos)) < r + float(main.specials[id].r):
			out.append("s%d" % id)
	out.sort_custom(func(a, b): return p.distance_to(_ort(a)) - _dick(a) < p.distance_to(_ort(b)) - _dick(b))
	return out


## Controller: LB kurz = Wirbelwind, LB halten + B / X / Y = Erdstampfer / Wut / Riesen-Axt
func _input(event: InputEvent) -> void:
	var e := event as InputEventJoypadButton
	if e == null or main == null or not main.in_game or main.overlay_kind != "" or main.build_mode:
		return
	if e.button_index == JOY_BUTTON_LEFT_SHOULDER:
		if not e.pressed and lb_unten and not lb_genutzt:
			druecken("ab_wirbel")
		lb_unten = e.pressed
		lb_genutzt = false
		get_viewport().set_input_as_handled()
	elif lb_unten and e.pressed and PAD.has(e.button_index):
		lb_genutzt = true
		druecken(PAD[e.button_index])
		get_viewport().set_input_as_handled()


const PAD := {JOY_BUTTON_B: "ab_stampf", JOY_BUTTON_X: "ab_wut", JOY_BUTTON_Y: "ab_riese"}


# ================================================================ Host

@rpc("any_peer", "call_local", "reliable")
func req(k: String, vorne: Vector3, ziel: String) -> void:
	if not multiplayer.is_server() or not LISTE.has(k) or stufe(k) <= 0 or not vorne.is_finite():
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	if p == null:
		return
	var key := "%d:%s" % [s, k]
	var jetzt := Time.get_ticks_msec()
	if jetzt < int(srv_ms.get(key, 0)) - 500:
		return
	var lv := stufe(k)
	var pp: Vector3 = p.global_position
	var r := reich(k, lv)
	if k == "ab_riese" and (not _ok(ziel) or main._flat(pp).distance_to(_ort(ziel)) > r + _dick(ziel) + 3.0):
		return
	srv_ms[key] = jetzt + int(ladezeit(k) * 1000.0)
	var pts := PackedVector3Array()
	match k:
		"ab_wirbel":
			for z in ziele(pp, r):
				_treffen(s, z, kraft(k, lv), pp)
		"ab_abprall":
			for z in ziele(pp, r).slice(0, ABPRALL_N + lv - 1):
				pts.append(_ort(z) + Vector3(0, 1.2, 0))
				_treffen(s, z, kraft(k, lv), pp)
		"ab_sog":
			for id in main.drops.keys():
				if main.drops.has(id) and main._flat(main.drops[id].node.global_position).distance_to(main._flat(pp)) < r:
					var wo: Vector3 = main.drops[id].node.global_position
					main._server_take(s, id)
					if not main.drops.has(id):  # Rucksack voll: bleibt liegen, zählt nicht
						pts.append(wo)
		"ab_stampf":
			vorne.y = 0.0
			vorne = vorne.normalized() if vorne.length() > 0.1 else _vorne(p)
			pts.append(vorne)
			_welle(s, pp, vorne, r, kraft(k, lv))
		"ab_riese":
			pts.append(_ort(ziel))
			pts.append(Vector3(_dick(ziel), 0, 0))
			_axt_faellt(s, ziel, pts[0], kraft(k, lv), pp)
	fx.rpc(s, k, lv, pts)


## Schaden wie ein Schlag mit der eigenen Axt mal x, an Baum oder Wächter
func _treffen(s: int, z: String, x: float, von: Vector3) -> void:
	if not _ok(z) or main._player(s) == null:
		return
	var dmg: float = main.tool_dmg_fuer(s) * x * (2.0 if main._srv_buff(s, "power") else 1.0) * (1.3 if main._srv_buff(s, "zig") else 1.0)
	var i := int(z.substr(1))
	if z.begins_with("t"):
		main._damage_tree(s, i, dmg * main.hard_mult(main.tree_zone(i)), von)
		return
	var typ: String = main.specials[i].type
	dmg *= main.waechter.lauf_mult(s, false) * main.waechter.schild_mult(typ, s)
	if main.handwerk:
		dmg *= main.handwerk.riese_mult(i, typ, s, Time.get_ticks_msec())
	main._damage_special(s, i, dmg)


func im_kegel(von: Vector3, vorne: Vector3, z: String) -> bool:
	var ab: Vector3 = _ort(z) - main._flat(von)
	var d := ab.length()
	return d < _dick(z) + 0.8 or vorne.angle_to(ab) < KEGEL + asin(clampf(_dick(z) / d, 0.0, 1.0))


func _welle(s: int, von: Vector3, vorne: Vector3, r: float, x: float) -> void:
	var dran := ziele(von, r).filter(func(z): return im_kegel(von, vorne, z))
	await get_tree().create_timer(SPRUNG).timeout
	var weit := 0.0
	for z in dran:
		if not _ok(z):
			continue
		var d: float = main._flat(von).distance_to(_ort(z)) - _dick(z)
		if d > weit + 1.0:  # die Welle kommt nach und nach an
			await get_tree().create_timer((d - weit) / WELLE).timeout
			weit = d
		_treffen(s, z, x, von)


func _axt_faellt(s: int, ziel: String, ort: Vector3, x: float, von: Vector3) -> void:
	await get_tree().create_timer(FALLZEIT).timeout
	_treffen(s, ziel, x, von)
	for z in ziele(ort, SPLITTER_R):
		if z != ziel:
			_treffen(s, z, x * 0.25, ort)


# ================================================================ Effekte in der Welt (alle Rechner)

@rpc("authority", "call_local", "reliable")
func fx(peer: int, k: String, lv: int, pts: PackedVector3Array) -> void:
	var p: Node3D = main._player(peer)
	if p == null:
		return
	if k == "ab_wut":
		wut_ms[peer] = Time.get_ticks_msec() + int(kraft(k, lv) * 1000.0)
	if headless:
		return
	var pp: Vector3 = p.global_position
	match k:
		"ab_wirbel":
			main.play_sfx("bumm", pp, -5.0, 1.2)
			kreis(pp + Vector3(0, 1.0, 0), Color(0.75, 0.95, 1.0), reich(k, lv) + 0.5)
			main.chips(pp + Vector3(0, 1, 0), Color(0.8, 1, 1), 24)
			main._shake_near(pp, 0.3, 6.0)
		"ab_abprall":
			_abprall(pp, pts)
		"ab_sog":
			main.play_sfx("coin", pp, 0.0, 0.7)
			for q in pts:
				main.chips(q, Color(0.4, 1.0, 0.7), 4)
			main.float_text(pp + Vector3(0, 2.6, 0), "SOG! %d Sachen" % pts.size(), Color(0.5, 1.0, 0.8), 90)
		"ab_stampf":
			_stampfer(p, pts[0], reich(k, lv))
		"ab_wut":
			_wut(p, kraft(k, lv))
		"ab_riese":
			_riese(pp, pts[0], pts[1].x)


## Ring, der sich flach über den Boden ausbreitet
func kreis(pos: Vector3, c: Color, r: float, dauer := 0.45) -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.8
	tm.outer_radius = 1.0
	tm.rings = 28
	tm.ring_segments = 4
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c, 0.8)
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = pos
	ring.scale = Vector3.ONE * 0.2
	main.add_child(ring)
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(r, 1.2, r), dauer).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "rotation:y", TAU, dauer)
	tw.tween_property(m, "albedo_color:a", 0.0, dauer)
	tw.chain().tween_callback(ring.queue_free)


func _abprall(pp: Vector3, pts: PackedVector3Array) -> void:
	var ax := _modell("RiesenAxt", pp + Vector3(0, 1.4, 0), 0.6)
	var tw := ax.create_tween()
	for q in pts:
		tw.tween_property(ax, "position", q, 0.16)
		tw.parallel().tween_property(ax, "rotation:z", -TAU, 0.16).as_relative()
		tw.tween_callback(func():
			main.chips(q, Color(1, 0.85, 0.4), 12)
			main.play_sfx("chop", q, 2.0, 1.2))
	tw.tween_property(ax, "position", pp + Vector3(0, 1.4, 0), 0.25)
	tw.tween_callback(ax.queue_free)


func _modell(n: String, pos: Vector3, gr := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, n)
	mi.position = pos
	mi.scale = Vector3.ONE * gr
	main.add_child(mi)
	return mi


## Einmalige Wolke aus Modell-Teilen, räumt sich selbst weg
func wolke(mesh: String, pos: Vector3, n: int, gr: float, tempo: float, c := Color.WHITE, schwer := -2.0, unter: Node = null, dauer := 0.9) -> CPUParticles3D:
	var q := CPUParticles3D.new()
	q.mesh = main.glb_mesh(GLB, mesh)
	q.one_shot = true
	q.amount = n
	q.lifetime = dauer
	q.explosiveness = 0.9
	q.direction = Vector3.UP
	q.spread = 75.0
	q.initial_velocity_min = tempo * 0.5
	q.initial_velocity_max = tempo
	q.gravity = Vector3(0, schwer, 0)
	q.scale_amount_min = gr * 0.6
	q.scale_amount_max = gr
	q.scale_amount_curve = _schrumpf()
	if c != Color.WHITE:
		q.material_override = _farbig(c)
	q.position = pos
	(unter if unter else main).add_child(q)
	q.emitting = true
	q.finished.connect(q.queue_free)
	return q


var _kurve: Curve
var _mats := {}


func _schrumpf() -> Curve:
	if _kurve == null:
		_kurve = Curve.new()
		_kurve.add_point(Vector2(0, 0.35))
		_kurve.add_point(Vector2(0.25, 1.0))
		_kurve.add_point(Vector2(1, 0.0))
	return _kurve


func _farbig(c: Color) -> StandardMaterial3D:
	if not _mats.has(c):
		_mats[c] = main._mat(c)
	return _mats[c]


# ---------------------------------------------------------------- Erdstampfer

func _stampfer(p: Node3D, vorne: Vector3, r: float) -> void:
	if p.is_local() and p.is_on_floor() and not p.riding:
		p.velocity.y = p.GRAVITY * SPRUNG * 0.5
	main.play_sfx("wusch", p.global_position, 0.0, 0.8)
	await get_tree().create_timer(SPRUNG).timeout
	if not is_instance_valid(p) or not main.in_game:
		return
	var pp: Vector3 = main._flat(p.global_position)
	p.hammer_t = 0.35
	main.play_sfx("bumm", pp, 4.0, 0.8)
	main.play_sfx("rumpel", pp, 2.0, 1.0)
	main._shake_near(pp, 1.0, 25.0)
	kreis(pp + Vector3(0, 0.15, 0), Color(0.95, 0.82, 0.55), 4.0)
	wolke("DampfWolke", pp + Vector3(0, 0.2, 0), 10, 0.55, 4.0, Color(0.82, 0.7, 0.52))
	_erdwelle(pp, vorne, r)


## Schollen brechen Reihe für Reihe aus dem Boden und sinken wieder ein (ein MultiMesh, ein Tween)
func _erdwelle(von: Vector3, vorne: Vector3, r: float) -> void:
	var quer := vorne.cross(Vector3.UP)
	var stand := []  # [Ort, Drehung, Größe, Start]
	var d := 1.4
	while d < r:
		var n := 2 + int(d * 0.55)
		for i in n:
			var w := lerpf(-KEGEL, KEGEL, (i + 0.5) / n) + randf_range(-0.05, 0.05)
			var ort := von + (vorne * cos(w) + quer * sin(w)) * (d + randf_range(-0.25, 0.25))
			stand.append([ort, randf() * TAU, randf_range(0.55, 0.85) + d * 0.05, d / WELLE])
		d += 1.25
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = main.glb_mesh(GLB, "Scholle")
	mm.instance_count = stand.size()
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(von - Vector3(r, 3, r), Vector3(r * 2, 8, r * 2))
	main.add_child(mi)
	var bild := func(t: float) -> void:
		for i in stand.size():
			var e: Array = stand[i]
			var h := pow(sin(clampf((t - float(e[3])) / 0.6, 0.0, 1.0) * PI), 0.6)
			var b := Basis(Vector3.UP, e[1]).rotated(quer, 0.35 * h) * float(e[2])
			mm.set_instance_transform(i, Transform3D(b, (e[0] as Vector3) + Vector3(0, (h - 1.0) * 1.7 * float(e[2]), 0)))
	bild.call(0.0)
	var ende := r / WELLE + 0.65
	var tw := mi.create_tween()
	tw.tween_method(bild, 0.0, ende, ende)
	tw.tween_callback(mi.queue_free)
	for i in 3:
		get_tree().create_timer(r / WELLE * (i + 1) / 3.0).timeout.connect(func():
			var q := von + vorne * r * (i + 1) / 3.0
			wolke("SchollePur", q, 8, 0.28, 6.0, Color.WHITE, -14.0)
			main.play_sfx("knack", q, 0.0, 0.8))


# ---------------------------------------------------------------- Holzfäller-Wut

var glut: StandardMaterial3D
var ich_dampf: Array = []  # nur in der Ich-Sicht zu sehen


func _wut(p: Node3D, dauer: float) -> void:
	if p.is_local():
		main.my_buffs["wut"] = Time.get_ticks_msec() + int(dauer * 1000.0)  # Kreis oben links wie bei den anderen Effekten
	main.play_sfx("warnung", p.global_position, -4.0, 1.4)
	main.play_sfx("dampf", p.global_position, 4.0, 1.0)
	main.float_text(p.global_position + Vector3(0, 2.8, 0), "WUUUT!", ORANGE, 100)
	kreis(main._flat(p.global_position) + Vector3(0, 0.15, 0), ORANGE, 2.5)
	if glut == null:
		glut = StandardMaterial3D.new()
		glut.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glut.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glut.albedo_color = Color(1.0, 0.45, 0.08, 0.55)
	var weg: Array = []
	for s in [-1.0, 1.0]:
		weg.append(_dampf(p.head, Vector3(s * 0.42, 0.28, 0), Vector3(s, 0.45, 0), 0.24, dauer))
		if p.is_local() and p.cam:  # Ich-Sicht: Dampf links und rechts am Bildrand
			var d := _dampf(p.cam, Vector3(s * 1.15, -0.1, -1.6), Vector3(s * 0.5, 1.0, -0.2), 0.16, dauer)
			ich_dampf.append(d)
			weg.append(d)
	var li := OmniLight3D.new()
	li.light_color = ORANGE
	li.light_energy = 1.6
	li.omni_range = 5.0
	li.position = Vector3(0, 1.3, -0.5)
	p.add_child(li)
	weg.append(li)
	var teile: Array = p.tool_pivot.find_children("*", "MeshInstance3D", true, false)
	if p.view_pivot and p.get("vtool"):
		teile += p.vtool.find_children("*", "MeshInstance3D", true, false)
	for t in teile:
		t.material_overlay = glut
	await get_tree().create_timer(dauer).timeout
	if not is_instance_valid(p) or schnell(p.peer_id) < 1.0:  # schon wieder wütend: der neue Lauf räumt die Glut weg
		weg.filter(func(n): return is_instance_valid(n)).map(func(n): n.queue_free())
		return
	for t in teile:
		if is_instance_valid(t):
			t.material_overlay = null
	for n in weg:
		if is_instance_valid(n):
			n.queue_free()
	main.play_sfx("dampf", p.global_position, 0.0, 0.8)


func _dampf(an: Node3D, ort: Vector3, hin: Vector3, gr: float, dauer: float) -> CPUParticles3D:
	var q := wolke("DampfWolke", ort, 12, gr, 2.2, Color.WHITE, 1.2, an, 0.7)
	q.one_shot = false
	q.explosiveness = 0.35
	q.spread = 14.0
	q.direction = hin
	q.initial_velocity_min = 1.4
	q.emitting = true
	return q


# ---------------------------------------------------------------- Riesen-Axt

func _riese(von: Vector3, ort: Vector3, dick: float) -> void:
	var her: Vector3 = main._flat(von) - ort
	her = her.normalized() if her.length() > 0.1 else Vector3.BACK
	var gr := clampf(1.7 + dick * 0.9, 2.0, 4.5)
	var ax := _modell("RiesenAxt", Vector3.ZERO, 1.0)
	# Modell: Schneide nach +X, Stiel nach -Y. Der Stiel ragt quer zur Blickrichtung hoch: man sieht die ganze Axt, und sie trifft keinen Spieler.
	var links := her.cross(Vector3.UP)
	var schneide := (Vector3.DOWN * 0.75 - links * 0.5 - her * 0.3).normalized()
	var stiel := links * 0.75 + Vector3.UP * 0.66
	stiel = (stiel - schneide * stiel.dot(schneide)).normalized()
	var achse := schneide.cross(stiel)
	var ruhe := Basis(schneide, -stiel, -achse).scaled(Vector3.ONE * gr)
	var platz := ort + her * dick * 0.8 + links * 0.35 * gr + Vector3(0, 0.6 * gr, 0)
	var bild := func(t: float) -> void:
		var k := t * t
		ax.transform = Transform3D(ruhe.rotated(achse, (1.0 - k) * -4.2), platz + Vector3(0, (1.0 - k) * 26.0, 0) + her * (1.0 - k) * 5.0)
	bild.call(0.0)
	kreis(ort + Vector3(0, 0.12, 0), GOLD, dick + 2.5, FALLZEIT)  # Schatten-Ring: hier kommt sie runter
	main.play_sfx("schwung", ort, 1.0, 0.8)
	var tw := ax.create_tween()
	tw.tween_method(bild, 0.0, 1.0, FALLZEIT)
	tw.tween_callback(func():
		main.play_sfx("bumm", ort, 7.0, 0.6)
		main.play_sfx("amboss", ort, 2.0, 0.6)
		main._shake_near(ort, 1.8, 60.0)
		kreis(ort + Vector3(0, 0.2, 0), Color(1, 0.95, 0.8), 8.0, 0.6)
		wolke("DampfWolke", ort + Vector3(0, 0.3, 0), 16, 0.9, 7.0, Color(0.85, 0.74, 0.56))
		wolke("SchollePur", ort + Vector3(0, 0.3, 0), 14, 0.35, 11.0, Color.WHITE, -18.0)
		main.chips(platz + Vector3(0, 0.8, 0), Color(0.9, 0.7, 0.4), 40))
	tw.tween_property(ax, "rotation:z", 0.05, 0.05).as_relative()
	tw.tween_property(ax, "rotation:z", -0.05, 0.3).as_relative().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.9)
	tw.tween_property(ax, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		main.chips(platz + Vector3(0, 1.5, 0), GOLD, 30)
		main.play_sfx("pop", platz, 0.0, 0.8)
		ax.queue_free())


# ================================================================ Neue Upgrades: was sie tun und zeigen

## Mühle "Treue Kunden": 1 oder 2 (dieser Verkauf zählt doppelt), aus main.verkauf_buchen
func treue(peer: int, verdient: float) -> float:
	if verdient < 0.5 or randf() >= 0.04 * main.u("treue"):
		return 1.0
	var p: Node3D = main._player(peer)
	if p:
		treue_fx.rpc(p.global_position)
	return 2.0


@rpc("authority", "call_local", "reliable")
func treue_fx(pos: Vector3) -> void:
	if headless:
		return
	var m := _modell("HerzMuenze", pos + Vector3(0, 1.0, 0), 0.2)
	main.play_sfx("klingel", pos, 0.0, 1.2)
	main.float_text(pos + Vector3(0, 3.6, 0), "TREUER KUNDE! Doppelt bezahlt!", Color(1, 0.55, 0.6), 84)
	kreis(main._flat(pos) + Vector3(0, 0.15, 0), Color(1, 0.6, 0.65), 3.0)
	var tw := m.create_tween()
	tw.tween_property(m, "position:y", pos.y + 2.9, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "scale", Vector3.ONE * 1.3, 0.45)
	tw.parallel().tween_property(m, "rotation:y", TAU * 2.0, 1.3).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		main.leben.coin_rain(m.position, 0.0)
		m.queue_free())


## Host, aus main._after_fall: Rinden-Presse und Setzling
func nach_fall(idx: int, peer: int, holzwert: float, pos: Vector3) -> void:
	var z: int = main.t_zone[idx]
	if main.u("rinde") > 0:
		var geld: float = holzwert * 0.02 * main.u("rinde") * main.mill_mult()
		main.money += geld
		rinde_fx.rpc(peer, pos, geld)
	if z > 0 and z <= main.MAX_ZONE and randf() < 0.03 * main.u("setzling"):
		_setzling(idx)


var taler: Array = []  # wiederverwendete Taler-Wolken
var taler_i := 0


@rpc("authority", "call_local", "unreliable")
func rinde_fx(peer: int, pos: Vector3, geld: float) -> void:
	if headless or main.local_player == null or main.local_player.global_position.distance_to(pos) > 45.0:
		return
	if taler.size() < 3:
		var n := wolke("Taler", pos, 7, 1.0, 6.0, Color.WHITE, -13.0, null, 1.1)
		n.finished.disconnect(n.queue_free)
		taler.append(n)
	else:
		taler_i = (taler_i + 1) % taler.size()
		taler[taler_i].position = pos
		taler[taler_i].restart()
	main.play_sfx("coin", pos, -6.0, randf_range(0.9, 1.15))
	if peer == main._my_id() and geld >= 0.5:
		main.float_text(pos + Vector3(0, 1.2, 0), "+" + main.fmt(geld), GOLD, 48)


func _setzling(idx: int) -> void:
	setzling_fx.rpc(idx)
	await get_tree().create_timer(WACHSZEIT).timeout
	for versuch in 20:  # keinem Spieler durch die Füße wachsen
		if not main.in_game or main.t_state[idx] != 1:
			return
		var ort: Vector3 = main.tree_pos(idx)
		if not main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(ort) < main.tree_r(idx) + 1.0):
			break
		await get_tree().create_timer(1.0).timeout
	if main.in_game and main.t_state[idx] == 1:
		main.t_state[idx] = 0
		main.t_hp[idx] = main.tree_max_hp(idx)
		main.regrow.rpc(idx)


@rpc("authority", "call_local", "reliable")
func setzling_fx(idx: int) -> void:
	if headless or idx < 0 or idx >= main.t_pos.size() or main.local_player == null or main.local_player.global_position.distance_to(main.tree_pos(idx)) > 60.0:
		return
	var ort: Vector3 = main.tree_pos(idx)
	var gr: float = clampf(0.6 + main.tree_r(idx) * 0.3, 0.7, 1.3)
	var m := _modell("Spross", ort + Vector3(0, 0.35, 0), 0.05)
	main.play_sfx("funkeln", ort, 0.0, 1.2)
	main.float_text(ort + Vector3(0, 2.4, 0), "Er wächst nach!", Color(0.6, 1.0, 0.45), 64)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * gr, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "scale", Vector3(gr * 1.7, gr * 2.2, gr * 1.7), WACHSZEIT - 0.9)
	tw.parallel().tween_property(m, "rotation:y", 2.0, WACHSZEIT - 0.9)
	tw.tween_interval(0.25)
	tw.tween_callback(func():
		main.chips(ort + Vector3(0, 1.5, 0), Color(0.45, 0.8, 0.3), 30)
		main.play_sfx("raschel", ort, 2.0, 1.0)
		m.queue_free())


## Bewegung "Rückenwind": Tempo auf Straßen und Trampelpfaden, dazu Windstreifen
var weg_ms := 0
var auf_weg := false
var wind: CPUParticles3D


func tempo(p: Node3D) -> float:
	if main.u("wind") <= 0:
		return 1.0
	var jetzt := Time.get_ticks_msec()
	if jetzt - weg_ms > 150:
		weg_ms = jetzt
		auf_weg = LP.auf_strasse(p.global_position, 0.4) or main._on_trail(p.global_position, 2.2)
	return 1.0 + 0.05 * main.u("wind") if auf_weg else 1.0


func _wind_bild(p: Node3D) -> void:
	var v := Vector3(p.velocity.x, 0, p.velocity.z)
	var an: bool = main.u("wind") > 0 and auf_weg and v.length() > 5.0
	if wind == null:
		if not an:
			return
		wind = CPUParticles3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.03, 1.1)
		wind.mesh = bm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.93, 0.98, 1.0, 0.5)
		wind.material_override = m
		wind.amount = 14
		wind.lifetime = 0.55
		wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		wind.emission_box_extents = Vector3(1.9, 0.9, 1.5)
		wind.direction = Vector3(0, 0, 1)
		wind.spread = 0.0
		wind.gravity = Vector3.ZERO
		wind.initial_velocity_min = 5.0
		wind.initial_velocity_max = 8.0
		wind.scale_amount_curve = _schrumpf()
		wind.local_coords = true  # die Streifen drehen sich mit dem Weg
		wind.emitting = false
		main.add_child(wind)
	if an:
		var hin := v.normalized()
		wind.global_transform = Transform3D(Basis.looking_at(hin), p.global_position + hin * 4.0 + Vector3(0, 1.3, 0))
	if an != wind.emitting:
		wind.emitting = an
		if an:
			main.play_sfx("schwung", null, -17.0, 1.5)


## Boost "Zielauge": vier goldene Pfeile drehen sich um den Kombo-Punkt (player._place_weak)
var kranz: MeshInstance3D


func zielauge(weak: Node3D) -> void:
	if main.u("ziel") <= 0 or headless:
		return
	if kranz == null or not is_instance_valid(kranz):
		kranz = MeshInstance3D.new()
		kranz.mesh = main.glb_mesh(GLB, "Zielkranz")
		var m: StandardMaterial3D = main._mat(GOLD).duplicate()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # sonst übermalt ihn der Stamm
		m.render_priority = 10
		kranz.material_override = m
		kranz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		weak.add_child(kranz)
	kranz.scale = Vector3.ONE * (1.7 - 0.09 * main.u("ziel"))  # je besser das Auge, desto enger zielen sie


## Boost "Langer Atem": der Schlag kam zu spät, aber die Combo hält noch
func atem_fx() -> void:
	var p: Node3D = main.local_player
	if headless or p == null:
		return
	main.float_text(p.global_position + _vorne(p) * 1.6 + Vector3(0, 2.0, 0), "Puh, Combo gerettet!", Color(0.65, 0.9, 1.0), 60)
	main.play_sfx("pusten", null, -8.0, 0.9)
	wolke("DampfWolke", p.global_position + _vorne(p) * 1.2 + Vector3(0, 1.3, 0), 5, 0.2, 1.5, Color.WHITE, 0.6)


# ================================================================ Leiste

const SLOT := 54.0  # so groß wie die Felder der Leiste daneben
const LUECKE := 4.0
const FINGER := 60.0  # Feld am Handy


func _leiste_bauen() -> void:
	bar = GridContainer.new()
	bar.add_theme_constant_override("h_separation", int(LUECKE))
	bar.add_theme_constant_override("v_separation", int(LUECKE))
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.grow_horizontal = Control.GROW_DIRECTION_END
	bar.offset_left = main.hotbar.FELDER * main.hotbar.BREIT / 2.0 + 10.0
	bar.offset_right = bar.offset_left
	bar.offset_top = -12
	bar.offset_bottom = -12
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.ui_root.add_child(bar)
	if main.overlay_layer:
		main.ui_root.move_child(bar, main.overlay_layer.get_index())  # Fenster liegen darüber
	for k in LISTE:
		var pc := PanelContainer.new()
		var sb: StyleBoxFlat = main.guistil.leiste_sb(false).duplicate()
		sb.set_content_margin_all(5)
		pc.add_theme_stylebox_override("panel", sb)
		pc.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pc.custom_minimum_size = Vector2.ONE * (FINGER if main.mobile else SLOT)
		pc.pivot_offset = Vector2(SLOT, SLOT) * 0.5
		pc.mouse_filter = Control.MOUSE_FILTER_STOP if main.mobile else Control.MOUSE_FILTER_IGNORE
		pc.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and bar.modulate.a > 0.0:  # am Handy manchmal nur durchsichtig (touch.gd)
				druecken(k))
		bar.add_child(pc)
		var ic := TextureRect.new()
		var bild := AtlasTexture.new()  # Rand der Symbole weg, sonst sind sie im kleinen Feld kaum zu erkennen
		bild.atlas = main.icon_tex(k)
		bild.region = Rect2(bild.atlas.get_size() * 0.12, bild.atlas.get_size() * 0.76)
		ic.texture = bild
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(ic)
		var ecke := Control.new()
		ecke.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ecke.draw.connect(func():
			if not main.mobile:
				main.guistil.kappe(ecke, Vector2(-9, -10), main._bind_text(k).get_slice(" / ", 0)))
		pc.add_child(ecke)
		var cd: Label = main._lbl(pc, 21)
		cd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cd.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cd.add_theme_constant_override("outline_size", 8)
		cd.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
		slots[k] = {"panel": pc, "icon": ic, "cd": cd, "key": ecke, "laedt": false}
	tasten()


## Tasten-Namen auf den Feldern (auch nach dem Umbelegen, main._apply_bindings)
func tasten() -> void:
	for k in slots:
		slots[k].key.queue_redraw()


## so viele Felder passen zwischen Hotbar und Minikarte nebeneinander, der Rest kommt darüber
func spalten() -> int:
	var karte := 0.0
	if main.minikarte and bool(main.cfg.get("minikarte", true)) and not main.mobile:
		karte = main.minikarte.BASIS * clampf(float(main.cfg.get("minikarte_gr", 1.0)), 0.6, 1.6) + main.minikarte.RAND + 6.0
	var platz: float = main.ui_root.size.x * 0.5 - bar.offset_left - karte
	return clampi(int((platz + LUECKE) / (SLOT + LUECKE)), 1, LISTE.size())


func _leiste() -> void:
	var z: Array = main.interact.ziel if main.interact else []
	bar.visible = main.in_game and main.stats_panel.visible and not main.build_mode and not (main.mobile and main.local_player and main.local_player.haende_voll()) and not (main.mobile and z.size() > 2 and str(z[0]) == "halle")  # dort liegen die Knöpfe vom Tisch
	if not bar.visible:
		return
	bar.columns = spalten()
	if main.mobile:  # rechts sind die Knöpfe: Fähigkeiten in der Mitte über der Leiste
		var breite: float = mini(slots.keys().filter(func(k): return stufe(k) > 0).size(), 6) * (FINGER + LUECKE)
		bar.columns = 6
		bar.offset_left = -breite * 0.5
		bar.offset_right = bar.offset_left
		bar.offset_bottom = -main.hotbar.HOCH * main.hotbar.bar.scale.y - 20
		bar.offset_top = bar.offset_bottom
	for k in slots:
		var sl: Dictionary = slots[k]
		sl.panel.visible = stufe(k) > 0
		var rest := (float(bereit_ms.get(k, 0)) - Time.get_ticks_msec()) / 1000.0
		sl.cd.text = str(ceili(rest)) if rest > 0.0 else ""
		sl.icon.modulate = Color(0.35, 0.35, 0.4) if rest > 0.0 else Color.WHITE
		if sl.laedt and rest <= 0.0:  # wieder bereit: Feld hüpft und klingelt leise
			main.play_sfx("pling", null, -14.0, 1.2)
			sl.panel.create_tween().tween_property(sl.panel, "scale", Vector2.ONE, 0.45).from(Vector2.ONE * 1.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		sl.laedt = rest > 0.0


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or main.ui_root == null or main.local_player == null:
		return
	if bar == null:
		_leiste_bauen()
	_leiste()
	_wind_bild(main.local_player)
	ich_dampf = ich_dampf.filter(func(d): return is_instance_valid(d))
	for d in ich_dampf:
		d.visible = main.local_player.first_person
	if kranz and is_instance_valid(kranz) and kranz.is_visible_in_tree():
		kranz.rotate_object_local(Vector3.BACK, delta * 1.6)


# ================================================================ Prüfen (main.selftest)

func selbsttest() -> Array:
	var f := []
	var me: Node3D = main._player(1)
	var alt: Dictionary = main.prog.duplicate(true)
	var alt_z: int = main.unlocked_zone
	var alt_g: float = main.money
	var ort := me.position
	main.prog.upg = {}
	main.buffs.clear()  # Kraft-Trank aus früheren Prüfungen würde den Schaden verdoppeln
	# Upgrades: jede Gruppe genau fünf, jedes hat Bild und einen Platz am Baum und am Tisch
	for g in main.UPG_CATS.size():
		var st: String = main.stationen.KAT_ST[g]
		if main.stationen.upgs(st).size() != 5 or main.meinbaum.ANKER_UPG[g].size() != 5 or main.UPGRADES.values().filter(func(d): return int(d[0]) == g).size() != 5:
			f.append("upgrades je Ast %d" % g)
	for u in main.UPGRADES:
		var d: Array = main.UPGRADES[u]
		if main.icon_tex(d[3]) == null or (not d[8].is_empty() and int(main.UPGRADES[d[8][0]][4]) < int(d[8][1])):
			f.append("upgrade " + u)
	# Zahlen: jede Stufe stärker, schneller und teurer, keine nach der letzten Zone
	# Update 151: Warten macht nichts billiger als seinen festen Preis, auch nicht in der letzten Zone
	for u in main.UPGRADES:
		main.unlocked_zone = main.MAX_ZONE
		if main.upg_price(u) < main.zone_preis_fest(1) * main.UPG_BODEN - 0.01:
			f.append("upgrade geschenkt " + u)
	for k in LISTE:
		main.prog[k] = 0
		main.unlocked_zone = 1
		var frueh := preis(k)
		main.unlocked_zone = main.MAX_ZONE
		if absf(preis(k) / frueh - 1.0) > 0.001:
			f.append("preis fällt " + k)
	for k in LISTE:
		if main.icon_tex(k) == null or not InputMap.has_action(k) or not main.BIND_NAMES.any(func(b): return b[0] == k):
			f.append("fähigkeit " + k)
		main.unlocked_zone = main.MAX_ZONE
		main.prog["lvl"] = main.MAX_LVL - 1
		var letzter := 0.0
		for lv in range(1, MAX_STUFE + 1):
			main.prog[k] = lv - 1
			if preis(k) <= letzter or zone_fuer(k, lv) > main.MAX_ZONE or (lv > 1 and (werte(k, lv) == werte(k, lv - 1) or ladezeit(k, lv) >= ladezeit(k, lv - 1))):
				f.append("stufe %s %d" % [k, lv])
			letzter = preis(k)
			main.money = preis(k)
			main.req_buy(k)
			if stufe(k) != lv:
				f.append("lernen %s %d" % [k, lv])
		main.money = 1e30
		main.req_buy(k)
		if stufe(k) != MAX_STUFE or eintrag(k).lock != "MAX":
			f.append("max " + k)
		main.prog[k] = 1
		main.prog["lvl"] = lvl_fuer(k, 2) - 2  # ein Level zu wenig
		main.req_buy(k)
		if stufe(k) != 1 or eintrag(k).lock == "":
			f.append("zonen-sperre " + k)
	main.prog["upg"] = {"kopf": 5}
	if absf(ladezeit("ab_wut", 1) - 48.0) > 0.01:
		f.append("schneller kopf")
	main.prog.upg = {}
	# Wirkung: Baum vor mir, Baum hinter mir, Wächter
	main.unlocked_zone = 8
	var i: int = main._trees_near(main._polar(1, 0.9, 0.5), 25.0).filter(func(t): return main.t_hp[t] > 0.0 and main._trees_near(main.tree_pos(t), 5.0).size() < 5)[0]  # nicht im Dickicht: die Abprall-Axt nimmt nur die nächsten sechs
	var bp: Vector3 = main.tree_pos(i)
	me.position = bp + Vector3(main.tree_r(i) + 1.5, 0.5, 0)
	await get_tree().create_timer(0.1).timeout
	for k in ["ab_wirbel", "ab_abprall", "ab_stampf", "ab_riese"]:
		main.prog[k] = 1
		main.t_state[i] = 0
		main.t_hp[i] = 1e6
		srv_ms.clear()
		req(k, Vector3.RIGHT if k == "ab_stampf" else Vector3.LEFT, "t%d" % i)
		await get_tree().create_timer(1.6).timeout
		var weg: float = 1e6 - main.t_hp[i]
		if (k == "ab_stampf") != (weg < 0.5):  # Stampfer nach hinten trifft nicht
			f.append("wirkung %s %.1f (Ziel %d von %s)" % [k, weg, i, ziele(me.position, reich(k, 1)).slice(0, 8)])
	srv_ms.clear()
	main.t_hp[i] = 1e6
	req("ab_stampf", Vector3.LEFT, "")
	req("ab_stampf", Vector3.LEFT, "")  # zweites Mal: lädt noch
	await get_tree().create_timer(1.6).timeout
	var soll: float = main.tool_dmg_fuer(1) * kraft("ab_stampf", 1)
	if absf(1e6 - main.t_hp[i] - soll) > soll * 0.5 + 1.0:
		f.append("stampfer %.1f statt %.1f" % [1e6 - main.t_hp[i], soll])
	main.t_hp[i] = main.tree_max_hp(i)
	srv_ms.clear()
	req("ab_riese", Vector3.LEFT, "t999999999")
	req("ab_riese", Vector3.LEFT, "quatsch")
	if srv_ms.has("1:ab_riese"):
		f.append("riese ohne ziel")
	var sid: int = main._spawn_random_special("gold", bp + Vector3(12, 0, 0))
	if main.specials.has(sid):
		main.specials[sid].hp = 1e6
		var sp: Vector3 = main.specials[sid].pos
		me.position = sp + Vector3(float(main.specials[sid].r) + 2.0, 0.5, 0)
		srv_ms.clear()
		req("ab_riese", Vector3.LEFT, "s%d" % sid)
		await get_tree().create_timer(FALLZEIT + 0.3).timeout
		if not main.specials.has(sid) or float(main.specials[sid].hp) >= 1e6:
			f.append("riese am goldbaum")
		if main.specials.has(sid):
			main.specials[sid].hp = main.specials[sid].max
	var cd0: float = main.tool_cd_fuer(1)
	main.prog["ab_wut"] = 1
	req("ab_wut", Vector3.LEFT, "")
	if absf(main.tool_cd_fuer(1) - cd0 * SCHNELLER) > 0.001:
		f.append("wut")
	wut_ms.clear()
	# Upgrades mit Wirkung
	main.prog.upg = {"treue": 25, "rinde": 5, "atem": 5, "ziel": 6}  # 25 x 4 % = sicher
	if treue(1, 10.0) != 2.0 or treue(1, 0.0) != 1.0:
		f.append("treue")
	main.money = 0.0
	nach_fall(i, 1, 100.0, bp)
	if absf(main.money - 10.0 * main.mill_mult()) > 0.01:
		f.append("rinde %.2f" % main.money)
	main.combo.erase(1)
	main._combo_hit(1, 100000)
	main._combo_hit(1, 104000)
	if int(main.combo[1][0]) != 2:
		f.append("atem")
	main.prog.upg = {}
	var k0: float = main.crit_mult()
	main.prog.upg = {"ziel": 6}
	if absf(main.crit_mult() / k0 - 1.3) > 0.001:
		f.append("ziel")
	main.combo.erase(1)
	main.t_state[i] = 1
	_setzling(i)
	me.position = bp + Vector3(6, 0.5, 0)
	await get_tree().create_timer(WACHSZEIT + 1.5).timeout
	if main.t_state[i] != 0:
		f.append("setzling")
	srv_ms.clear()
	main.prog = alt
	main.unlocked_zone = alt_z
	main.money = alt_g
	me.position = ort
	print("FAEHIG selbsttest ", f)
	return f


# ================================================================ Kontrollbilder (--koennen)

func posen() -> void:
	var lp: Node3D = main.local_player
	main.unlocked_zone = main.MAX_ZONE
	main.money = 1e14
	main.set_event("", 0.0)
	main.day_time = 0.45
	for k in LISTE:
		main.prog[k] = 1 + LISTE.keys().find(k) % 5
	main.prog.st_lvl = {}
	for st in main.stationen.KAT_ST:
		main.prog.st_lvl[st] = 5
	var voll := {}
	for u in main.UPGRADES:
		voll[u] = int(main.UPGRADES[u][4])
	var wer := str(lp.player_name)
	main.prog.upg = voll
	main.prog.upg_von = {wer: voll}
	main.shot_posen.clear()
	var baum := func(ab: Vector3, neig: float) -> void:
		main.open_overlay("")
		for b in main.meinbaum.baeume:
			if b.name == wer:
				main._pose(b.node.global_transform * ab, b.node.global_position, neig)
		await get_tree().create_timer(1.2).timeout
	main.shot_posen.append(["k_baum", baum.bind(Vector3(0, 1.0, -8.5), 0.28)])
	main.shot_posen.append(["k_baum_nah", baum.bind(Vector3(1.5, 2.5, -5.0), 0.3)])
	main.shot_posen.append(["k_baum_halb", func():
		var m := {}
		for u in voll:
			if voll.keys().find(u) % 3 != 0:
				m[u] = 1
		main.prog.upg_von = {wer: m}
		main.prog.upg = m
		await baum.call(Vector3(-1.0, 2.0, -6.0), 0.25)])
	for g in main.UPG_CATS.size():
		main.shot_posen.append(["k_fenster%d" % g, func():
			main.upgf.tab = g
			var kl: Array = main.stationen.upgs(main.stationen.KAT_ST[g])
			main.upgf.wahl["upgbaum%d" % g] = kl[-1]
			main.open_overlay("upgbaum")
			await get_tree().create_timer(0.8).timeout
			main.upgf.fuellen()
			await get_tree().create_timer(0.3).timeout])
	main.shot_posen.append(["k_schmiede", func():
		main.open_overlay("")
		main.upgf.wahl["schmiede"] = "ab_riese"
		main.open_overlay("schmiede")
		await get_tree().create_timer(1.0).timeout])
	var c: Vector3 = main._polar(4, 1.2, 0.4)
	main.shot_posen.append(["k_lichtung", func():  # kleine Lichtung schlagen, sonst verdecken Stämme alles
		main.open_overlay("")
		main._pose(main._flat(c) + Vector3(0, 0.3, 0), c + Vector3.FORWARD * 9.0, -0.12)
		for i in main._trees_near(c, 14.0):
			if main._flat(c).distance_to(main.tree_pos(i)) - main.tree_r(i) < 7.0:
				main.t_state[i] = 1
				main.fell_tree(i, (main.tree_pos(i) - main._flat(c)).normalized())
		await get_tree().create_timer(8.0).timeout])
	# alter = so alt ist der Effekt auf dem Bild. main._shot wartet nach der Pose noch 1,2 s; ab dem Auslösen läuft die Zeit langsam.
	var spaeter := func(alter: float, los: Callable) -> void:
		get_tree().create_timer(maxf(1.2 - alter, 0.01)).timeout.connect(func():
			los.call()
			Engine.time_scale = 0.08)
	var wald := func(k: String, alter: float, dritte: bool) -> void:
		Engine.time_scale = 1.0
		main.open_overlay("")
		main.prog.upg = voll
		main.tool_level = 12
		var nah: Array = main._trees_near(c, 16.0).filter(_baum_ok)
		nah.sort_custom(func(a, b): return c.distance_to(main.tree_pos(a)) < c.distance_to(main.tree_pos(b)))
		main._pose(main._flat(c) + Vector3(0, 0.3, 0), main.tree_pos(nah[0]) if not nah.is_empty() else c + Vector3.FORWARD, -0.12)
		if dritte:
			lp.toggle_view()
		await get_tree().create_timer(1.2).timeout
		bereit_ms.clear()
		srv_ms.clear()
		bereit_ms["ab_sog"] = Time.get_ticks_msec() + 23000
		spaeter.call(alter, func(): req(k, _vorne(lp), "t%d" % nah[0] if not nah.is_empty() else ""))
	for e in [["stampf0", "ab_stampf", SPRUNG + 0.2, true], ["stampf1", "ab_stampf", SPRUNG + 0.45, true], ["stampf_ich", "ab_stampf", SPRUNG + 0.4, false], ["riese0", "ab_riese", FALLZEIT * 0.93, true], ["riese1", "ab_riese", FALLZEIT + 0.3, true],
			["riese_ich", "ab_riese", FALLZEIT + 0.3, false], ["wirbel", "ab_wirbel", 0.12, true], ["abprall", "ab_abprall", 0.22, true], ["wut_ich", "ab_wut", 1.0, false], ["wut", "ab_wut", 1.0, true]]:
		main.shot_posen.append(["k_" + e[0], wald.bind(e[1], e[2], e[3])])
	main.shot_posen.append(["k_rinde", func():
		Engine.time_scale = 1.0
		lp.toggle_view()
		await get_tree().create_timer(0.8).timeout
		spaeter.call(0.45, func(): rinde_fx(1, lp.global_position + _vorne(lp) * 3.0 + Vector3(0, 0.6, 0), 1234.0))])
	main.shot_posen.append(["k_treue", func():
		Engine.time_scale = 1.0
		main._pose(main._flat(main.SPAWN) + Vector3(0, 0.3, 0), main.FIRE_POS, -0.05)
		lp.toggle_view()
		await get_tree().create_timer(0.8).timeout
		treue_fx(lp.global_position)
		await get_tree().create_timer(0.7).timeout])
	main.shot_posen.append(["k_setzling", func():
		var i: int = main._trees_near(c, 14.0)[0]
		main.open_overlay("")
		Engine.time_scale = 1.0
		main._pose(main.tree_pos(i) + Vector3(5.5, 0.3, 0), main.tree_pos(i), -0.1)
		main.fell_tree(i, Vector3.LEFT)
		await get_tree().create_timer(2.0).timeout
		setzling_fx(i)
		await get_tree().create_timer(1.8).timeout])
	main.shot_posen.append(["k_tisch", func():
		var n: Node3D = main.stationen.tische["huette"].node
		main._pose(n.global_transform * Vector3(0.2, 0.2, -2.0), n.global_position, -0.35)
		await get_tree().create_timer(1.0).timeout])
