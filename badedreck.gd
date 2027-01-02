extends "res://zielmodul.gd"
## Update 224 (Ideenwand "Im Badehaus sieht man den Dreck"): wer schmutzig badet, macht das Wasser braun. Blätter aus den Haaren schwimmen
## herum, unter der Dusche läuft eine braune Pfütze heraus, und langsam wird alles wieder klar. Auf dem Boden liegt eine Seife:
## jeder rutscht am Tag genau einmal darauf aus. Der Host entscheidet, wer rutscht, und alle sehen es. Wie schmutzig einer ist, kommt mit badehaus.dusche_fx.

const L := "leben224"
const KLAR_S := 110.0                   # so lange braucht das Wasser, bis es wieder klar ist
const BRAUN := Color(0.27, 0.15, 0.06)
const KLAR := Color(0.35, 0.7, 0.95)
const SEIFE := Vector3(-0.45, 0.17, -1.3)
## Becken: [Mitte, halbe Breite, halbe Tiefe, ab Stufe, Blätter]. 0 Pfütze unter der Dusche, 1 zweite Wanne, 2 großer Zuber mit der Ente
const BECKEN := [[Vector3(-1.2, 0.172, -0.75), 0.95, 0.8, 0, 4], [Vector3(1.62, 0.925, -2.2), 0.74, 0.27, 1, 5], [Vector3(1.3, 0.93, 0.2), 0.8, 0.8, 0, 7]]
const AUA := ["Huuuiii!", "Wer hat hier Seife hingelegt?", "Mein Po!", "Das war Absicht!"]

var dreck := [0.0, 0.0, 0.0]            # 0 klar, 1 Brühe
var ziel := [0.0, 0.0, 0.0]
var bilder: Array = []                  # je Becken {n, scheibe, mat, blatt: []}
var seife: Node3D
var seife_t := 0.0
var acc := 0.0


func _bad() -> Node:
	return fk.badehaus


## badehaus.dusche_fx: so schmutzig steigt er hinein
func badet(wo: int, schmutz: float) -> void:
	var s := clampf(schmutz, 0.0, 1.0)
	ziel[wo] = maxf(ziel[wo], s)
	ziel[2] = maxf(ziel[2], s * (0.9 if wo == 0 else 0.35))   # die Dusche läuft in den Zuber


func _errichten() -> void:
	var b := _bad()
	for i in BECKEN.size():
		var e: Array = BECKEN[i]
		var n := Node3D.new()
		n.position = e[0]
		b.node.add_child(n)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED   # sonst spiegelt die Brühe den Himmel und sieht hell aus
		var s: MeshInstance3D = fk.rolle(n, 1.0, 0.012, Vector3.ZERO, BRAUN, 18)
		s.scale = Vector3(e[1], 1, e[2])
		s.material_override = m
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bl := []
		for k in int(e[4]):
			var mi: MeshInstance3D = fk.teil(n, L, "BadBlatt%d" % (k % 2), Vector3.ZERO, k * 1.7, 0.75)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bl.append(mi)
		n.visible = false
		bilder.append({"n": n, "mat": m, "blatt": bl})
	seife = fk.teil(b.node, "orte7", "HarzSeife", SEIFE, 0.5, 1.7)


func _process(delta: float) -> void:
	if main == null or not main.in_game or _bad().node == null or main.local_player == null:
		return
	if host():
		acc += delta
		if acc > 0.15:
			acc = 0.0
			_host()
	if headless:
		return
	if bilder.is_empty():
		_errichten()
	if not fk.nah(_bad().node, 40.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	var st: int = _bad().stufen.stufe()
	for i in BECKEN.size():
		var laeuft: bool = i < 2 and _bad().lauf[i] > 0.0 or i == 2 and _bad().lauf[0] > 0.0
		dreck[i] = move_toward(dreck[i], ziel[i], delta * 0.35)
		if not laeuft and dreck[i] >= ziel[i]:
			ziel[i] = maxf(0.0, ziel[i] - delta / KLAR_S)
		var e: Array = BECKEN[i]
		var b: Dictionary = bilder[i]
		b.n.visible = dreck[i] > 0.02 and st >= int(e[3])
		if not b.n.visible:
			continue
		var c := KLAR.lerp(BRAUN, clampf(dreck[i] * 1.6, 0.0, 1.0))
		c.a = clampf(0.35 + dreck[i] * 1.1, 0.0, 0.96)
		b.mat.albedo_color = c
		if i == 0:  # die Pfütze läuft nach vorn heraus
			b.n.scale = Vector3.ONE * clampf(0.35 + dreck[i], 0.35, 1.0)
		for k in b.blatt.size():
			var w: float = k * 2.4 + t * (0.12 + 0.03 * (k % 3)) * (1 if k % 2 else -1)
			var r: float = 0.35 + 0.13 * (k % 4)
			b.blatt[k].visible = float(k) / b.blatt.size() < dreck[i] * 1.5
			b.blatt[k].position = Vector3(cos(w) * r * float(e[1]), 0.012 + sin(t * 1.9 + k) * 0.006, sin(w) * r * float(e[2]))
			b.blatt[k].rotation.y = w * 1.6
	var w_: CPUParticles3D = _bad().wasser   # unter der Dusche kommt erst einmal Dreck herunter
	(w_.material_override as StandardMaterial3D).albedo_color = Color(0.6, 0.85, 1.0, 0.8).lerp(Color(0.45, 0.28, 0.13, 0.9), clampf(ziel[0] * _bad().lauf[0] / _bad().DAUER * 1.5, 0.0, 1.0))
	seife_t = maxf(0.0, seife_t - delta)


# ---------------------------------------------------------------- Die Seife

func _host() -> void:
	for p in main.players_node.get_children():
		var l: Vector3 = _bad().node.global_transform.affine_inverse() * p.global_position
		if Vector2(l.x - SEIFE.x, l.z - SEIFE.z).length() < 0.55 and absf(l.y - SEIFE.y) < 0.4 and fk.heute_frei(int(p.peer_id), "seife", 1) and not p.riding:
			fk.heute_plus(int(p.peer_id), "seife")
			rutsch_fx.rpc(int(p.peer_id), randi() % AUA.size())


@rpc("authority", "call_local", "reliable")
func rutsch_fx(peer: int, satz: int) -> void:
	var p = main._player(peer)
	if p == null:
		return
	fk.team.quatsch.tun[peer] = {"art": "fn", "t": 0.0, "dauer": 2.3, "f": _rutscht}
	if p == main.local_player:
		var v: Vector3 = main._flat(p.velocity)
		p.velocity += (v.normalized() if v.length() > 0.5 else -main._flat(p.global_basis.z)) * 5.0
		if p.first_person:  # man sieht kurz die Decke
			var alt: float = p.pitch
			var tw := create_tween()
			tw.tween_method(func(x: float): p.pitch = x, alt, 1.1, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.tween_interval(0.9)
			tw.tween_method(func(x: float): p.pitch = x, 1.1, alt, 0.6)
	if headless or not fk.nah(p, 40.0):
		return
	main.play_sfx("quiek", p.global_position, -4.0, 1.5)
	get_tree().create_timer(0.45).timeout.connect(func():
		main.play_sfx("plumps", p.global_position if is_instance_valid(p) else _bad().node.global_position, 0.0, 0.9))
	fk.team.quatsch.sagen(peer, tr(AUA[clampi(satz, 0, AUA.size() - 1)]), 2.4)
	if seife and seife_t <= 0.0:  # sie flitscht weg und landet wieder auf dem Boden
		seife_t = 1.4
		var von := SEIFE
		var tw2 := seife.create_tween()
		tw2.tween_method(func(t: float):
			seife.position = von + Vector3(-sin(t * PI) * 0.5, sin(t * PI) * 1.5, -sin(t * PI) * 0.9)
			seife.rotation = Vector3(t * TAU * 2.0, 0.5 + t * 9.0, 0), 0.0, 1.0, 1.1)
		tw2.tween_callback(func(): seife.transform = Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3.ONE * 1.7), von))


## Erst rudern die Arme, dann liegt er auf dem Rücken, die Beine in der Luft, und steht wieder auf
func _rutscht(p: Node3D, t: float) -> void:
	var fall := smoothstep(0.12, 0.45, t) * (1.0 - smoothstep(1.6, 2.2, t))
	p.model.rotation.x = fall * 1.35
	p.model.position.y += fall * 0.25 + (sin(clampf((t - 0.12) / 0.33, 0.0, 1.0) * PI) * 0.35)
	var z := sin(t * 24.0)
	p.arm_l.rotation = Vector3(2.4 + z * 0.6, 0, -0.7)
	p.arm_r.rotation = Vector3(2.4 - z * 0.6, 0, 0.7)
	p.leg_l.rotation.x = fall * (0.9 + z * 0.25)
	p.leg_r.rotation.x = fall * (0.7 - z * 0.25)


func selbsttest() -> Array:
	var f := []
	var alt := ziel.duplicate()
	ziel = [0.0, 0.0, 0.0]
	badet(0, 7.0)
	badet(1, 0.5)
	if ziel[0] != 1.0 or ziel[1] != 0.5 or ziel[2] != 0.9:
		f.append("badedreck %s" % [ziel])
	ziel = alt
	return f


func posen() -> void:
	fk.orte_alle = true
	var b := _bad()
	for v in [["bad_dreck_dusche", Vector3(-0.9, 1.1, -4.6), Vector3(-0.8, 0.6, -0.4)], ["bad_dreck_zuber", Vector3(0.9, 1.5, -2.6), Vector3(1.3, 0.8, 0.2)], ["bad_dreck_wanne", Vector3(1.7, 1.3, -4.6), Vector3(1.55, 0.6, -2.2)]]:
		b.pose(v[0], v[1], v[2], -0.1, func():
			main.day_time = 0.45
			main.prog["hausst"] = {"badehaus": 1 if v[0] == "bad_dreck_wanne" else 0}
			b.stufen.auffrischen()
			dreck = [0.9, 0.8, 0.85]
			ziel = [1.0, 0.9, 0.9])
	for k in 2:
		main.shot_posen.append(["bad_seife%d" % k, func():
			var lp = main.local_player
			main._pose(b.welt(Vector3(0.6, 0.3, -5.0)), b.welt(SEIFE + Vector3(0, 0.6, 0)), -0.05)
			await main.get_tree().create_timer(0.5).timeout
			lp.first_person = true
			lp.toggle_view()
			lp.global_position = b.welt(SEIFE + Vector3(0, 0.1, -0.1))
			rutsch_fx(main._my_id(), k)
			await main.get_tree().create_timer([0.35, 0.95][k]).timeout])
