extends "res://zielmodul.gd"
## Update 213: Freund als Statue. Wer kurz weg ist (WEG_S Sekunden nichts gedrückt), wird zu Stein und steht auf einem Sockel. Wer das Spiel
## verlässt, hinterlässt für GAST_S Sekunden eine Statue an seinem letzten Platz. Die anderen dürfen mit [E] schmücken: Blumentöpfe, Blumenkranz,
## Hüte übereinander, eine Taube. Ist niemand da, schmücken die Vögel. Bei der ersten Bewegung fällt alles ab, und man erfährt, wer da war.
## Jeder merkt selbst, dass er weg ist, der Host sagt es allen: stand = {Name: {p, ry, sk, deko: [Name des Schmückers je Stück], weg: hat das Spiel verlassen}}

const GLB := "camp213"
const LP := preload("res://lagerplan.gd")
const FIGUREN := preload("res://figuren.gd")
const WEG_S := 100.0
const GAST_S := 480.0
const VOGEL_S := 25.0           # so oft bringt ein Vogel etwas, wenn allein gespielt wird
const SOCKEL := 0.5
const SICHT := 60.0
## Reihenfolge der Stücke: [Art, Modell, Ort auf dem Sockel oder am Kopf]
const STUECKE := [["blume", 0, Vector3(-0.42, 0, -0.72)], ["hut", 5, Vector3.ZERO], ["kranz", 0, Vector3.ZERO], ["blume", 1, Vector3(0.45, 0, -0.74)], ["taube", 0, Vector3.ZERO], ["hut", 7, Vector3.ZERO],
	["blume", 2, Vector3(0.78, 0, -0.1)], ["hut", 9, Vector3.ZERO], ["blume", 0, Vector3(-0.78, 0, 0.0)], ["blume", 1, Vector3(0.7, 0, 0.6)], ["blume", 2, Vector3(-0.68, 0, 0.62)], ["hut", 10, Vector3.ZERO]]
const VOGEL := "*"              # als Schmücker: ein Vogel

var stand := {}
var bilder := {}                # Name -> {n, kopf, arm, figur, spieler, alt: gemerkte Materialien, stuecke}
var letzt_ms := 0
var ich_weg := false
var acc := 0.0
var orte := {}                  # Host: Name -> letzter Platz von jedem, der da ist
var zeiten := {}                # Host: Name -> Sekunden als Gast-Statue, vogel: Sekunden bis zum nächsten Vogel
var stein: StandardMaterial3D
var pruefung := "--shot" in OS.get_cmdline_user_args() or "--selftest" in OS.get_cmdline_user_args()


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).relative.length() < 0.5:
		return
	letzt_ms = Time.get_ticks_msec()


func offen() -> bool:
	return main.players_node.get_child_count() > 1


func ist(nm: String) -> bool:
	return stand.has(nm)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null:
		letzt_ms = Time.get_ticks_msec()
		return
	acc += delta
	if acc > 0.5:
		acc = 0.0
		_ich()
		if host():
			_host(0.5)
	if headless:
		return
	for nm in bilder:
		_bewegen(nm, delta)


# ---------------------------------------------------------------- Ich

func _ich() -> void:
	var lp = main.local_player
	var ruht: bool = Time.get_ticks_msec() - letzt_ms > WEG_S * 1000.0 and lp.idle_t > WEG_S * 0.5 and steht_frei(lp)
	if pruefung and not has_meta("probe"):
		ruht = false
	if ruht != ich_weg:
		ich_weg = ruht
		req_weg.rpc_id(1, ruht)


## Nur wer einfach dasteht: nicht im Sattel, nicht in der Luft, nicht mitten in einem Spiel
func steht_frei(p: Node3D) -> bool:
	return not p.riding and not p.gliding and (main.laster == null or main.laster.platz_von(p.peer_id) < 0) and p.is_on_floor() and p.get_platform_velocity().length() < 0.05 and p.gr >= 1.0 and not main.film.an \
		and not fk.bandheld.spiele and fk.schattentheater.platz(p.peer_id) < 0 and fk.spiel() == null and not fk.hausbesuch.sitzt.has(p.peer_id) and p.position.y < 6.0


@rpc("any_peer", "call_local", "reliable")
func req_weg(an: bool) -> void:
	if not host():
		return
	var p: Node3D = main._player(main._sender())
	if p == null:
		return
	var nm := str(p.player_name)
	if an and not stand.has(nm):
		_neu(nm, {"p": p.global_position, "ry": float(p.yaw), "sk": int(p.skin), "deko": [], "weg": false})
	elif not an and stand.has(nm):
		_weg(nm)


# ---------------------------------------------------------------- Host

func _host(dt: float) -> void:
	var da := {}
	for p in main.players_node.get_children():
		var nm := str(p.player_name)
		da[nm] = true
		orte[nm] = {"p": p.global_position, "ry": float(p.yaw), "sk": int(p.skin), "deko": [], "weg": true}
		if stand.has(nm) and stand[nm].weg:
			_weg(nm)
	for nm in orte.keys():
		if da.has(nm):
			continue
		var o: Dictionary = orte[nm]
		orte.erase(nm)
		if o.p.y < 1.0 and main._dist_c(o.p) < main.ZR[0]:   # nur im Camp und nur am Boden
			if stand.has(nm):
				_weg(nm)
			_neu(nm, o)
	for nm in stand.keys():
		var s: Dictionary = stand[nm]
		var z: Dictionary = zeiten.get_or_add(nm, {"t": 0.0, "vogel": VOGEL_S})
		z.t += dt
		if s.weg and z.t > GAST_S:
			_weg(nm)
			continue
		if main.players_node.get_child_count() < 2 and s.deko.size() < 6:
			z.vogel -= dt
			if z.vogel <= 0.0:
				z.vogel = VOGEL_S
				schmuck.rpc(nm, VOGEL)


func _neu(nm: String, s: Dictionary) -> void:
	zeiten.erase(nm)
	setzen.rpc(nm, s)


func _weg(nm: String) -> void:
	zeiten.erase(nm)
	loesen.rpc(nm)


func fuer_neue(id: int) -> void:
	for nm in stand:
		setzen.rpc_id(id, nm, stand[nm])


@rpc("any_peer", "call_local", "reliable")
func req_schmuck(nm: String) -> void:
	if not host() or not stand.has(nm) or stand[nm].deko.size() >= STUECKE.size():
		return
	var p: Node3D = main._player(main._sender())
	if p == null or str(p.player_name) == nm or main._flat(p.global_position).distance_to(main._flat(stand[nm].p)) > 6.0:
		return
	schmuck.rpc(nm, str(p.player_name))


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func setzen(nm: String, s: Dictionary) -> void:
	stand[nm] = s.duplicate(true)
	if headless:
		return
	_bauen(nm)
	for i in s.deko.size():
		_stueck(nm, i)


@rpc("authority", "call_local", "reliable")
func schmuck(nm: String, wer: String) -> void:
	if not stand.has(nm):
		return
	stand[nm].deko.append(wer)
	if headless or not bilder.has(nm):
		return
	_stueck(nm, stand[nm].deko.size() - 1)
	main.play_sfx("bird" if wer == VOGEL else "pop", stand[nm].p, -6.0, 1.2)


@rpc("authority", "call_local", "reliable")
func loesen(nm: String) -> void:
	if not stand.has(nm):
		return
	var s: Dictionary = stand[nm]
	stand.erase(nm)
	if nm == fk.ich():
		_bericht(s.deko)
	if headless or not bilder.has(nm):
		return
	var b: Dictionary = bilder[nm]
	bilder.erase(nm)
	if is_instance_valid(b.spieler):
		for x in b.alt:
			if is_instance_valid(x[0]):
				x[0].material_override = x[1]
		b.spieler.model.position.y = 0.0
	main.chips(s.p + Vector3(0, 1.2, 0), Color(0.72, 0.72, 0.68), 26)
	if s.deko.size() > 0:
		main.chips(s.p + Vector3(0, 1.8, 0), Color(0.9, 0.4, 0.45), 16)
	main.play_sfx("klack", s.p, -4.0, 0.7)
	for q in b.stuecke:
		if is_instance_valid(q):
			q.queue_free()
	b.n.queue_free()


func _bericht(deko: Array) -> void:
	if deko.is_empty():
		return
	var leute := []
	for w_ in deko:
		if w_ != VOGEL and not w_ in leute:
			leute.append(w_)
	if leute.is_empty():
		main.notify_local(tr("Du warst kurz eine Statue. Die Vögel haben dich mit %d Sachen geschmückt.") % deko.size())
	else:
		main.notify_local(tr("Du warst kurz eine Statue. Geschmückt haben dich: %s.") % ", ".join(leute))


func _stein() -> StandardMaterial3D:
	if stein == null:
		stein = StandardMaterial3D.new()
		stein.albedo_color = Color(0.66, 0.67, 0.64)
		stein.albedo_texture = load("res://textures/mix_stein.png") if ResourceLoader.exists("res://textures/mix_stein.png") else null
		stein.uv1_triplanar = true
		stein.uv1_scale = Vector3.ONE * 0.9
		stein.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		stein.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		stein.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return stein


func _bauen(nm: String) -> void:
	if bilder.has(nm):
		return
	var s: Dictionary = stand[nm]
	var n := Node3D.new()
	n.name = "Statue"
	n.set_meta("darf_rein", true)
	main.add_child(n)
	n.global_position = s.p
	n.rotation.y = s.ry
	var b := {"n": n, "spieler": null, "alt": [], "stuecke": [], "neu": 0.0, "hoch": 1.0}
	var p: Node3D = null
	for q in main.players_node.get_children():
		if str(q.player_name) == nm:
			p = q
	if s.weg or p == null:
		var f: Dictionary = FIGUREN.bauen(main, n, "holz", Vector3(0, SOCKEL, 0), 0.0, int(s.sk), "", main.look.aussehen(nm, int(s.sk)))
		for mi in f.n.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = _stein()
		f.arm_r.rotation.x = 2.5
		f.arm_l.rotation.z = -0.5
		b["kopf"] = f.kopf
		b["arm"] = f.arm_r
	else:
		b.hoch = 1.0 if _luft(s.p) else 0.0
		b.spieler = p
		for mi in p.model.find_children("*", "GeometryInstance3D", true, false):
			if not mi is Label3D and not mi is CPUParticles3D:
				b.alt.append([mi, mi.material_override])
				mi.material_override = _stein()
		b["kopf"] = p.head
		b["arm"] = p.arm_r
	if b.hoch > 0.0:
		var so: MeshInstance3D = fk.teil(n, GLB, "StatueSockel", Vector3.ZERO)
		so.visibility_range_end = SICHT
		var l: Label3D = fk.schild(n, nm, Vector3(0, 0.29, -0.505), 26, Color(0.3, 0.2, 0.1))
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.visibility_range_end = 18.0
	bilder[nm] = b
	main.chips(s.p + Vector3(0, 1.0, 0), Color(0.72, 0.72, 0.68), 20)
	main.play_sfx("klack", s.p, -6.0, 0.6)


## Über dem Kopf muss Platz für den Sockel sein, sonst bleibt die Statue am Boden stehen
func _luft(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.2, 0), p + Vector3(0, 3.2, 0), 1)
	return main.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _stueck(nm: String, i: int) -> void:
	var b: Dictionary = bilder[nm]
	if i >= STUECKE.size() or not is_instance_valid(b.kopf):
		return
	var t: Array = STUECKE[i]
	var mi: MeshInstance3D
	match t[0]:
		"blume":
			mi = fk.teil(b.n, GLB, "StatueBlume%d" % t[1], t[2])
		"kranz":
			mi = fk.teil(b.kopf, GLB, "StatueKranz", Vector3(0, -0.24, 0), 0.0, 1.25)
		"taube":
			mi = fk.teil(b.arm, GLB, "StatueTaube", Vector3(0, -0.64, 0))
			mi.rotation.x = PI
		_:
			var vor := STUECKE.slice(0, i).filter(func(x): return x[0] == "hut").size()
			mi = fk.teil(b.kopf, "look", "Hut%d" % t[1], Vector3(0, 0.46 + vor * 0.24, 0), vor * 0.7, 1.15 - vor * 0.1)
			mi.rotation.z = 0.12 * (1 if vor % 2 else -1)
	mi.visibility_range_end = SICHT
	b.stuecke.append(mi)
	b.neu = 1.0


func _bewegen(nm: String, delta: float) -> void:
	var b: Dictionary = bilder[nm]
	if b.neu > 0.0:
		b.neu = maxf(0.0, b.neu - delta * 2.2)
		var s: float = 1.0 + sin(b.neu * 9.0) * 0.3 * b.neu
		if not b.stuecke.is_empty() and is_instance_valid(b.stuecke[-1]):
			b.stuecke[-1].scale = Vector3.ONE * s


## player.gd ruft das nach allen Bewegungen auf: die Statue steht in Helden-Pose und atmet nicht
func haltung(p: Node3D) -> void:
	if bilder.is_empty():
		return
	var b: Dictionary = bilder.get(str(p.player_name), {})
	if b.is_empty() or b.spieler != p:
		return
	p.model.position.y = SOCKEL * b.hoch
	p.model.rotation = Vector3(0, b.n.rotation.y, 0)
	p.head.rotation = Vector3(0.12, 0, 0)
	p.arm_r.rotation = Vector3(2.5, 0, 0)
	p.arm_l.rotation = Vector3(0, 0, -0.5)
	p.leg_l.rotation = Vector3.ZERO
	p.leg_r.rotation = Vector3.ZERO


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	for nm in stand:
		if nm == fk.ich() or stand[nm].deko.size() >= STUECKE.size() or main._flat(main.local_player.global_position).distance_to(main._flat(stand[nm].p)) > 4.0:
			continue
		if fk.schaut(stand[nm].p + Vector3(0, 1.4, 0), 3.6, 0.84):
			return ["statue", nm]
	return []


func prompt(t: Array) -> String:
	return tr("[E] %s schmücken") % t[1]


func use(t: Array) -> void:
	req_schmuck.rpc_id(1, str(t[1]))


func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var war := stand.duplicate(true)
	stand.clear()
	orte = {"Testfreund": {"p": LP.MITTE + Vector3(6, 0, 12), "ry": 0.0, "sk": 1, "deko": [], "weg": true}}
	_host(0.5)
	if not ist("Testfreund"):
		f.append("statue: wer geht, hinterlässt keine")
	else:
		var alt: Vector3 = lp.global_position
		lp.global_position = LP.MITTE + Vector3(7, 0, 12)
		for i in STUECKE.size() + 3:
			req_schmuck("Testfreund")
		lp.global_position = alt
		if stand["Testfreund"].deko.size() != STUECKE.size():
			f.append("statue schmuck %d" % stand["Testfreund"].deko.size())
		zeiten["Testfreund"] = {"t": GAST_S, "vogel": 9.0}
		_host(0.5)
		if ist("Testfreund"):
			f.append("statue bleibt ewig")
	req_weg(true)
	if not ist(fk.ich()):
		f.append("statue: ich werde keine")
	req_schmuck(fk.ich())
	if stand.get(fk.ich(), {}).get("deko", [1]).size() > 0:
		f.append("statue schmückt sich selbst")
	req_weg(false)
	if ist(fk.ich()):
		f.append("statue löst sich nicht")
	stand = war
	return f


func posen() -> void:
	main.shot_posen.append(["statue_freund", func():
		main.day_time = 0.45
		var p := LP.MITTE + Vector3(0.5, 0, -24)
		setzen("Tina", {"p": p, "ry": 0.0, "sk": 4, "deko": ["A", "A", "A", "A", "A", "A", "A", "A"], "weg": true})
		main._pose(p + Vector3(1.0, 0.1, -3.4), p + Vector3(0, 1.5, 0), 0.0)
		await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["statue_ich", func():
		loesen("Tina")
		var lp = main.local_player
		main._pose(LP.MITTE + Vector3(0.5, 0.1, -24), LP.MITTE + Vector3(0.5, 0, -15), 0.0)
		setzen(fk.ich(), {"p": main._flat(lp.position), "ry": lp.yaw + PI, "sk": lp.skin, "deko": ["*", "*", "*", "*", "*"], "weg": false})
		lp.toggle_view()
		await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["statue_ende", func():
		loesen(fk.ich())
		main.local_player.toggle_view()
		await get_tree().create_timer(0.5).timeout])
