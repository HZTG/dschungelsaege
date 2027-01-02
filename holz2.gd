extends Node
## Update 92 "Holz-Kleinkram" (Funktions-Check Punkt 3, Adrian: jeder Wunsch gross und sichtbar in der Welt):
## - Staemme kicken: mit vollem Rucksack laeufst du gegen Staemme und sie rollen weg (Freunde huepfen, nie Schaden)
## - Wackel-Turm neben der Muehle: Staemme stapeln, je hoeher desto mehr Bonus beim Verkauf, aber er kann umkippen
## - Riesenstaemme: dicke Baeume lassen manchmal einen Riesenstamm fallen. Zu zweit tragen (schnell) oder allein schleppen
## - Namen in die Rinde ritzen: bleibt am Baum stehen, faellt jemand den Baum, gibt er doppelt Holzgeld
## - Schubkarre: jeder hat eine am Karren-Stand. Schieben, Staemme laden sich selbst ein, an der Muehle auskippen.
##   Zu schnell drehen mit voller Karre -> sie kippt um und alles faellt raus.
## Host entscheidet alles (req_*), Clients zeigen es (rpc *_fx / *_sync).

var main: Node
var headless := false
const GLB := "res://models/holz2.glb"  # art/holz2.py

const TURM_OFF := Vector3(8.5, 0, -7.0)    # vorn rechts an der Muehle, zum Camp hin     # neben der Muehle
const TURM_SICHER := 10                     # bis hier kippt er nie
const TURM_RISIKO := 0.018                  # pro Stamm ueber TURM_SICHER
const TURM_BONUS := 0.05                    # +5 % Verkaufswert je Stamm im Turm
const TAFEL_OFF := Vector3(1.6, 0, 1.95)  # hinter dem Podest, links davon stand sie in der Schreinerei
const STAND_OFF := Vector3(4.5, 0, 4.0)     # Karren-Stand neben dem Holzlager
const RIESE_CHANCE := 0.22
const RIESE_WERT := 8.0
const RIESE_LEBEN := 600.0
const RITZ_MAX := 300
const RITZ_CD := 20.0

var turm: Node3D
var turm_stapel: Node3D
var tafel: Label3D
var turm_zs := PackedByteArray()            # Zone jedes Stamms im Turm (Clients)
var turm_rek := 0
var stand: Node3D

var riesen := {}                            # id -> {pos, yaw, zone, val, tr: Array, t, karre, node}
var next_riese := 1
var karren := {}                            # peer -> {pos, yaw, push, zs, riese, node, logs, kipp}
var karre_liste := {}                       # Host: peer -> [[zone, wert], ...]
var ritz := {}                              # Baum-Index -> [name, yaw] (Spiegel von prog.ritz)
var ritz_lbl := {}                          # Baum-Index -> Label3D
var ritz_cd := {}                           # Host: peer -> Zeit
var kick_cd := {}
var acc := 0.0
var lade_acc := 0.0
var host_acc := 0.0
var dreh := 0.0                             # wie lange schon zu schnell gedreht
var last_yaw := 0.0
var messer_t := 0.0


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func turm_pos() -> Vector3:
	return main.LP.ort("HolzTurm") if main.lplan.am_platz("muehle") else main._flat(main.st_ort("muehle", TURM_OFF))


func stand_pos() -> Vector3:
	return main.LP.ort("KarrenStand") if main.lplan.am_platz("truhe") else main._flat(main.st_ort("truhe", STAND_OFF))


func stand_ry() -> float:
	return main.LP.dreh("KarrenStand") if main.lplan.am_platz("truhe") else float(main.station_rot.get("truhe", 0.0))


func park_pos(slot: int) -> Vector3:
	return stand_pos() + Basis(Vector3.UP, stand_ry()) * Vector3(slot * 1.6 - 2.1, 0, 0)  # Update 203: die breiteste Karre misst 1,54 m


func bauen() -> void:
	if headless:
		return
	turm = Node3D.new()
	main.add_child(turm)
	var pod := MeshInstance3D.new()
	pod.mesh = main.glb_mesh(GLB, "TurmPodest")
	turm.add_child(pod)
	turm_stapel = Node3D.new()
	turm_stapel.position.y = 0.24
	turm.add_child(turm_stapel)
	var ta := MeshInstance3D.new()
	ta.mesh = main.glb_mesh(GLB, "TurmTafel")
	ta.position = TAFEL_OFF
	ta.rotation.y = main.LP.dreh("HolzTurm") if main.lplan.am_platz("muehle") else 0.0  # Tafel-Vorderseite (-Z) zur Straße
	turm.add_child(ta)
	tafel = Label3D.new()
	tafel.font_size = 40
	tafel.pixel_size = 0.004
	tafel.modulate = Color(0.25, 0.14, 0.06)
	tafel.outline_size = 0
	tafel.position = Vector3(0, 1.9, -0.13)
	tafel.rotation.y = PI
	ta.add_child(tafel)
	stand = Node3D.new()
	main.add_child(stand)
	_lage()
	_turm_zeigen(false)


## Turm und Stand folgen der Muehle / dem Holzlager, falls die jemand im Bau-Modus verschiebt
func _lage() -> void:
	if turm:
		turm.position = turm_pos()
	if stand:
		stand.position = stand_pos()
		stand.rotation.y = stand_ry()


# ================================================================ Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		host_acc += delta
		if host_acc > 0.25:
			_host_tick(host_acc)
			host_acc = 0.0
	if headless:
		return
	acc += delta
	if acc > 0.7:
		acc = 0.0
		_lage()
		_ritz_stream()
	_turm_wackeln(delta)
	_riesen_zeigen()
	_karren_zeigen(delta)
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	_kick_tick(lp, delta)
	_karre_lokal(lp, delta)
	messer_t = maxf(0.0, messer_t - delta)


func speed_mult() -> float:
	if main.hmarkt and main.hmarkt.trage_ich():  # Update 96: mit einem Helfer auf der Schulter
		return 0.8
	var me: int = main._my_id()
	var k: Dictionary = karren.get(me, {})
	if not k.is_empty() and k.push:
		if int(k.riese) >= 0:
			return 0.6
		return 0.9 - 0.15 * float(k.zs.size()) / main.funktionen.fuhrpark.platz("karre")
	for id in riesen:
		var tr: Array = riesen[id].tr
		if tr.has(me):
			return 0.8 if tr.size() >= 2 else 0.45
	return 1.0


func schiebe_ich() -> bool:
	var k: Dictionary = karren.get(main._my_id(), {})
	return not k.is_empty() and bool(k.push)


func _fwd(p: Node3D) -> Vector3:
	var y: float = p.yaw if "yaw" in p else 0.0
	return Vector3(-sin(y), 0, -cos(y))


# ================================================================ Staemme kicken

func _kick_tick(lp: Node3D, _delta: float) -> void:
	var me: int = main._my_id()
	if int(main.carry.get(me, 0)) < main.bag_cap() and not schiebe_ich():
		return
	var v: Vector3 = lp.velocity if "velocity" in lp else Vector3.ZERO
	v.y = 0.0
	if v.length() < 2.5:
		return
	var now := Time.get_ticks_msec() * 0.001
	var pp: Vector3 = main._flat(lp.global_position)
	for id in main.drops:
		var d: Dictionary = main.drops[id]
		if d.type != "holz" or now < float(kick_cd.get(id, 0.0)):
			continue
		if main._flat(d.node.global_position).distance_to(pp) < 1.1:
			kick_cd[id] = now + 0.8
			main.play_sfx("pop", d.node.global_position, -4.0, 0.6)
			req_kick.rpc_id(1, id, v.normalized())
			return


@rpc("any_peer", "call_local", "reliable")
func req_kick(id: int, dir: Vector3) -> void:
	if not multiplayer.is_server() or not dir.is_finite() or not main.drops.has(id) or main.drops[id].type != "holz":
		return
	var p = main._player(main._sender())
	var von: Vector3 = main.drops[id].node.position
	if p == null or main._flat(p.global_position).distance_to(main._flat(von)) > 3.0:
		return
	dir.y = 0.0
	if dir.length() < 0.1:
		return
	dir = dir.normalized()
	var weit := randf_range(4.0, 6.5)
	var nach := von
	var s := 0.5
	while s <= weit:
		var q := von + dir * s
		if main._tree_near(q, 0.35):
			break
		nach = q
		s += 0.5
	kick_fx.rpc(id, nach)


@rpc("authority", "call_local", "reliable")
func kick_fx(id: int, nach: Vector3) -> void:
	if not main.drops.has(id):
		return
	var n: Node3D = main.drops[id].node
	var von := n.position
	nach.y = von.y
	var weg := nach - von
	var len := weg.length()
	if len < 0.2:
		return
	var dir := weg / len
	var achse := Vector3(-dir.z, 0, dir.x)  # Stamm liegt quer zur Rollrichtung
	n.global_basis = _basis_y(achse)
	if headless:
		n.position = nach
		return
	var b0 := n.basis
	var tw := n.create_tween()
	tw.tween_method(func(u: float):
		var w := 1.0 - (1.0 - u) * (1.0 - u)  # bremst ab
		n.position = von + weg * w
		n.basis = b0.rotated(achse, -len * w / 0.25), 0.0, 1.0, 0.25 + len * 0.12)
	tw.tween_callback(func(): main._clack(n.global_position, 0.6))
	# Freund im Weg? Der huepft hoch (nie Schaden)
	var lp = main.local_player
	if lp and is_instance_valid(lp):
		var pp: Vector3 = main._flat(lp.global_position)
		var c: Vector3 = Geometry3D.get_closest_point_to_segment(pp, main._flat(von), main._flat(nach))
		if pp.distance_to(c) < 1.0 and pp.distance_to(main._flat(von)) > 1.5:
			lp.velocity.y = 5.0
			main.float_text(lp.global_position + Vector3(0, 2.2, 0), "Hoppla!", Color(1, 0.85, 0.4), 60)


# ================================================================ Wackel-Turm

func turm_n() -> int:
	return turm_zs.size()


func turm_bonus(n: int) -> float:
	return 1.0 + TURM_BONUS * n


func _turm_risiko(n: int) -> float:
	return maxf(0.0, float(n - TURM_SICHER)) * TURM_RISIKO


@rpc("any_peer", "call_local", "reliable")
func req_turm_auf() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	var lst: Array = main.carry_list.get(s, [])
	if p == null or lst.is_empty() or main._flat(p.global_position).distance_to(turm_pos()) > 4.5:
		return
	var l: Array = lst.pop_back()
	main._set_carry_list(s, lst)
	var t: Array = main.prog.get("turm", [])
	t.append(l)
	main.prog["turm"] = t
	var n := t.size()
	if randf() < _turm_risiko(n):
		main.prog["turm"] = []
		_turm_rekord(n - 1, s)
		turm_kippt.rpc(n)
		await get_tree().create_timer(0.9).timeout
		var tp := turm_pos()
		for i in t.size():
			var a := randf() * TAU
			main._server_spawn_drop(tp + Vector3(cos(a), 0, sin(a)) * randf_range(2.5, 6.0), "holz", float(t[i][1]), int(t[i][0]))
		main._send_team(0, "RUMMS! %s hat den Holzturm bei %d Stämmen umgeworfen. Das Holz liegt jetzt überall rum." % [main._pname(s), n])
		_turm_senden()
		return
	_turm_rekord(n, s)
	_turm_senden()


func _turm_rekord(n: int, s: int) -> void:
	if n > int(main.prog.get("turm_rek", 0)):
		main.prog["turm_rek"] = n
		main.prog["turm_rek_von"] = main._pname(s)
		if n > TURM_SICHER:
			main.notify.rpc("Neuer Turmrekord: %d Stämme von %s!" % [n, main._pname(s)])


func _turm_senden(to := 0) -> void:
	var zs := PackedByteArray()
	for l in main.prog.get("turm", []):
		zs.append(clampi(int(l[0]), 0, 255))
	var rek := int(main.prog.get("turm_rek", 0))
	var von := str(main.prog.get("turm_rek_von", ""))
	if to == 0:
		turm_sync.rpc(zs, rek, von)
	else:
		turm_sync.rpc_id(to, zs, rek, von)


@rpc("any_peer", "call_local", "reliable")
func req_turm_verkauf() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	var t: Array = main.prog.get("turm", [])
	if p == null or t.is_empty() or main._flat(p.global_position).distance_to(turm_pos()) > 6.0:
		return
	var raw := 0.0
	for l in t:
		raw += float(l[1]) * main.market_f(int(l[0]))
	var earned: float = main.holzhof.ankunft(s, t.size(), raw * main.sell_mult(s) * turm_bonus(t.size()), "turm", turm_pos())  # Update 105
	main.money += earned
	main._stat(s, "geld", earned)
	main._stat(s, "holz", t.size())
	main.prog_event("holz", float(t.size()))
	main.prog["turm"] = []
	if s == 1:
		main.sold_fx(earned)
	else:
		main.sold_fx.rpc_id(s, earned)
	main.saw_fx.rpc(mini(t.size(), 8))
	turm_abbau.rpc()
	main._send_team(0, "%s hat den Holzturm (%d Stämme, x%.2f) verkauft: +%s" % [main._pname(s), t.size(), turm_bonus(t.size()), main.fmt(earned)])
	_turm_senden()


@rpc("authority", "call_local", "reliable")
func turm_sync(zs: PackedByteArray, rek: int, von: String) -> void:
	var mehr := zs.size() > turm_zs.size()
	turm_zs = zs
	turm_rek = rek
	_turm_zeigen(mehr)
	if tafel:
		tafel.text = "HOLZTURM\nJetzt: %d Stämme  (x%.2f)\nRekord: %d%s" % [zs.size(), turm_bonus(zs.size()), rek, ("  (%s)" % von) if von != "" else ""]


func _turm_zeigen(neu: bool) -> void:
	if turm_stapel == null:
		return
	for c in turm_stapel.get_children():
		c.queue_free()
	for i in turm_zs.size():
		var lage := i / 2
		var seite := -1.0 if i % 2 == 0 else 1.0
		var mi := MeshInstance3D.new()
		mi.mesh = main.log_mesh
		mi.material_override = main.log_mat_z(int(turm_zs[i]) if turm_zs[i] > 0 else 1)
		var h := hash(i * 31 + 7)
		var schief := Vector3(float(h % 13 - 6) * 0.012, 0, float((h / 13) % 13 - 6) * 0.012) * (1.0 + lage * 0.15)
		if lage % 2 == 0:
			mi.rotation.z = PI / 2
			mi.position = Vector3(0, 0.25 + lage * 0.48, seite * 0.36) + schief
		else:
			mi.rotation.x = PI / 2
			mi.position = Vector3(seite * 0.36, 0.25 + lage * 0.48, 0) + schief
		mi.rotation.y = float(h % 9 - 4) * 0.02
		turm_stapel.add_child(mi)
		if neu and i == turm_zs.size() - 1:
			var ziel := mi.position
			mi.position = ziel + Vector3(0, 1.2, 0)
			var tw := mi.create_tween()
			tw.tween_property(mi, "position", ziel, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_callback(func(): main._clack(turm.global_position + ziel, 0.8))


func _turm_wackeln(_delta: float) -> void:
	if turm_stapel == null:
		return
	var n := turm_n()
	var t := Time.get_ticks_msec() * 0.001
	var amp := pow(float(n), 1.35) * 0.0009 * (2.0 if n > TURM_SICHER else 1.0)
	turm_stapel.rotation = Vector3(sin(t * 1.3) * amp, 0, sin(t * 1.7 + 0.6) * amp * 1.2)


@rpc("authority", "call_local", "reliable")
func turm_kippt(n: int) -> void:
	if headless or turm_stapel == null:
		return
	main.play_sfx("bumm", turm.global_position, -2.0, 1.4)
	main.float_text(turm.global_position + Vector3(0, 3.0, 0), "RUMMS!", Color(1, 0.6, 0.25), 90)
	var kipp := randf() * TAU
	for c in turm_stapel.get_children():
		var mi: Node3D = c
		var g := mi.global_transform
		turm_stapel.remove_child(mi)
		main.add_child(mi)
		mi.global_transform = g
		var raus := Vector3(cos(kipp), 0, sin(kipp)) * randf_range(1.5, 5.0) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
		var ziel := g.origin + raus
		ziel.y = 0.3
		var tw := mi.create_tween()
		tw.set_parallel(true)
		tw.tween_property(mi, "global_position", ziel, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(mi, "rotation", mi.rotation + Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3)), 0.7)
		tw.chain().tween_callback(mi.queue_free)
	turm_zs = PackedByteArray()
	var lp = main.local_player
	if lp and lp.global_position.distance_to(turm.global_position) < 12.0:
		lp.shake(0.5)


@rpc("authority", "call_local", "reliable")
func turm_abbau() -> void:
	if headless or turm_stapel == null:
		return
	for c in turm_stapel.get_children():
		var tw: Tween = c.create_tween()
		tw.tween_property(c, "scale", Vector3.ONE * 0.05, 0.35).set_delay(randf_range(0.0, 0.4))
	main.chips(turm.global_position + Vector3(0, 1.5, 0), Color(0.8, 0.6, 0.35), 24)


# ================================================================ Riesenstaemme

## Host, aus main._after_fall: dicker Baum laesst manchmal einen Riesenstamm fallen
func nach_fall(idx: int, dir: Vector3, val: float) -> void:
	if main.t_size[idx] < 2 or main.t_zone[idx] == 0 or main.t_zone[idx] > main.MAX_ZONE or randf() >= RIESE_CHANCE:
		return
	var id := next_riese
	next_riese += 1
	var pos: Vector3 = main.tree_pos(idx) + dir * main.tree_h(idx) * 0.45
	riese_neu.rpc(id, pos, atan2(dir.x, dir.z), int(main.t_zone[idx]), val * RIESE_WERT)


@rpc("authority", "call_local", "reliable")
func riese_neu(id: int, pos: Vector3, yaw: float, zone: int, val: float) -> void:
	riesen[id] = {"pos": pos, "yaw": yaw, "zone": zone, "val": val, "tr": [], "t": 0.0, "karre": 0, "node": null}
	if headless:
		return
	var root := Node3D.new()
	main.add_child(root)
	var mi := MeshInstance3D.new()
	mi.mesh = main.log_mesh
	mi.material_override = main.log_mat_z(zone)
	mi.scale = Vector3(2.4, 3.2, 2.4)
	root.add_child(mi)
	for s in [-1.0, 1.0]:
		var g := MeshInstance3D.new()
		g.mesh = main.glb_mesh(GLB, "Gurt")
		g.position = Vector3(0, s * 1.9, 0)
		g.rotation.z = PI / 2
		g.visible = false
		g.name = "Gurt"
		root.add_child(g)
	var l := Label3D.new()
	l.text = "Riesenstamm\nzu zweit tragen"
	l.font_size = 48
	l.outline_size = 10
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(1.2, 0, 0)
	l.add_to_group("wname")
	root.add_child(l)
	riesen[id].node = root
	_riese_lege(id)
	main.play_sfx("bumm", pos, -6.0, 0.6)
	main.chips(pos + Vector3(0, 0.5, 0), Color(0.6, 0.45, 0.25), 20)


func _riese_lege(id: int) -> void:
	var r: Dictionary = riesen[id]
	if r.node == null:
		return
	var achse := Vector3(sin(r.yaw), 0, cos(r.yaw))
	r.node.global_transform = Transform3D(_basis_y(achse), Vector3(r.pos.x, 0.6, r.pos.z))


func _basis_y(achse: Vector3) -> Basis:
	var y := achse.normalized()
	var x := Vector3.UP.cross(y)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, y, x.cross(y)).orthonormalized()


## Wo liegt der Stamm gerade? (aus den Traegern, auf Host und Clients gleich gerechnet)
func _riese_lage(r: Dictionary) -> Array:
	var tr: Array = r.tr
	var achse := Vector3(sin(r.yaw), 0, cos(r.yaw))
	if int(r.karre) != 0:
		var k: Dictionary = karren.get(int(r.karre), {})
		if not k.is_empty():
			var kf := Vector3(-sin(k.yaw), 0, -cos(k.yaw))
			return [k.pos + Vector3(0, main.funktionen.fuhrpark.riese_hoch(), 0), kf, false]
	if tr.size() >= 2:
		var a = main._player(tr[0])
		var b = main._player(tr[1])
		if a and b:
			var pa: Vector3 = a.global_position + Vector3(0, 1.0, 0)
			var pb: Vector3 = b.global_position + Vector3(0, 1.0, 0)
			return [(pa + pb) * 0.5, (pb - pa), true]
	if tr.size() == 1:
		var c = main._player(tr[0])
		if c:
			var f := _fwd(c)
			var links := Vector3(f.z, 0, -f.x)
			var hand: Vector3 = c.global_position - f * 0.2 + links * 0.7 + Vector3(0, 1.0, 0)  # Stamm schleift links hinter dir her (Kamera ist rechts)
			var schwanz: Vector3 = Vector3(r.pos.x, 0, r.pos.z) - achse * 2.5  # altes hinteres Ende
			schwanz.y = 0.55
			var flach: Vector3 = main._flat(hand - schwanz)
			if flach.length() < 0.1:
				flach = achse
			flach = flach.normalized()
			schwanz = main._flat(hand) - flach * 4.9
			schwanz.y = 0.55
			return [(hand + schwanz) * 0.5, hand - schwanz, true]
	return [Vector3(r.pos.x, 0.6, r.pos.z), achse, false]


func _riesen_zeigen() -> void:
	for id in riesen:
		var r: Dictionary = riesen[id]
		if r.node == null or (r.tr.is_empty() and int(r.karre) == 0):
			continue
		var la := _riese_lage(r)
		var ach: Vector3 = la[1]
		r.node.global_transform = Transform3D(_basis_y(ach), la[0])
		_riese_absetzen(id, la)  # auch auf Clients mitfuehren, sonst schleift der Stamm vom alten Platz
		for g in r.node.get_children():
			if g.name.begins_with("Gurt"):
				g.visible = bool(la[2])


func _host_riesen(dt: float) -> void:
	var weg := []
	for id in riesen:
		var r: Dictionary = riesen[id]
		var tr: Array = r.tr
		var noch := tr.filter(func(pid): return main._player(pid) != null)
		if noch.size() != tr.size():  # Verbindung weg: auch die anderen Spieler sollen den Stamm liegen sehen und ihn wieder nehmen können
			tr = noch
			riese_tr.rpc(id, tr, r.pos, r.yaw, int(r.karre))
		if tr.size() >= 2:
			var a = main._player(tr[0])
			var b = main._player(tr[1])
			if a.global_position.distance_to(b.global_position) > 7.0:
				var la0 := _riese_lage(r)
				_riese_absetzen(id, la0)
				riese_tr.rpc(id, [], r.pos, r.yaw, 0)
				main.notify.rpc("Rumms! Ihr seid zu weit auseinander, der Riesenstamm ist runtergefallen.")
				continue
		if tr.is_empty() and int(r.karre) == 0:
			r.t += dt
			if r.t > RIESE_LEBEN:
				weg.append(id)
			continue
		r.t = 0.0
		var la := _riese_lage(r)
		_riese_absetzen(id, la)
		if not tr.is_empty():
			for sp in main.sell_points():
				if main._flat(la[0]).distance_to(main._flat(sp)) < 10.0:
					_riese_verkauf(id, tr)
					break
	for id in weg:
		riese_weg.rpc(id, false)


func _riese_absetzen(id: int, la: Array) -> void:
	var r: Dictionary = riesen[id]
	var ach: Vector3 = la[1]
	ach.y = 0.0
	r.pos = main._flat(la[0])
	if ach.length() > 0.1:
		r.yaw = atan2(ach.x, ach.z)


func _riese_verkauf(id: int, wer: Array) -> void:
	var r: Dictionary = riesen[id]
	var s: int = wer[0]
	var earned: float = main.holzhof.ankunft(s, 1, float(r.val) * main.market_f(int(r.zone)) * main.sell_mult(s) * (1.25 if wer.size() >= 2 else 1.0), "riese", r.pos)  # Update 105
	main.money += earned
	var namen := []
	for pid in wer:
		main._stat(pid, "geld", earned / wer.size())
		namen.append(main._pname(pid))
		if pid == 1:
			main.sold_fx(earned)
		else:
			main.sold_fx.rpc_id(pid, earned)
	main.saw_fx.rpc(8)
	riese_weg.rpc(id, true)
	main._send_team(0, "%s %s einen Riesenstamm zur Sägemühle gebracht: +%s%s" % [" und ".join(namen), "haben" if wer.size() >= 2 else "hat", main.fmt(earned), " (Teamworkbonus x1.25)" if wer.size() >= 2 else ""])


@rpc("any_peer", "call_local", "reliable")
func req_anpacken(id: int) -> void:
	if not multiplayer.is_server() or not riesen.has(id):
		return
	var s: int = main._sender()
	var p = main._player(s)
	var r: Dictionary = riesen[id]
	if p == null or int(r.karre) != 0:
		return
	var tr: Array = r.tr
	if tr.has(s):
		_riese_absetzen(id, _riese_lage(r))
		tr.erase(s)
		if tr.size() == 1:
			main._tell(tr[0], "%s hat losgelassen. Du schleppst jetzt allein (langsam)." % main._pname(s))
	else:
		if main._flat(p.global_position).distance_to(main._flat(r.pos)) > 4.5 or tr.size() >= 2:
			return
		tr.append(s)
		if tr.size() == 1:
			main._tell(s, "Puh, ist der schwer! Allein schleppst du ihn langsam. Mit einem Freund am anderen Ende geht es schneller und gibt mehr Geld.")
		else:
			main._send_team(0, "%s und %s tragen zusammen einen Riesenstamm!" % [main._pname(tr[0]), main._pname(tr[1])])
	riese_tr.rpc(id, tr, r.pos, r.yaw, 0)


@rpc("authority", "call_local", "reliable")
func riese_tr(id: int, tr: Array, pos: Vector3, yaw: float, karre: int) -> void:
	if not riesen.has(id):
		return
	var r: Dictionary = riesen[id]
	r.tr = tr
	r.pos = pos
	r.yaw = yaw
	r.karre = karre
	if tr.is_empty() and karre == 0:
		_riese_lege(id)
		if r.node:
			for g in r.node.get_children():
				if g.name.begins_with("Gurt"):
					g.visible = false
			main._clack(pos, 1.0)


@rpc("authority", "call_local", "reliable")
func riese_weg(id: int, verkauft: bool) -> void:
	if not riesen.has(id):
		return
	var r: Dictionary = riesen[id]
	riesen.erase(id)
	if r.node:
		if verkauft:
			main.chips(r.node.global_position, Color(0.8, 0.6, 0.35), 30)
			main.play_sfx("geldregen", r.node.global_position, 4.0, 1.0)
		r.node.queue_free()


# ================================================================ Schubkarre

func _host_karren() -> void:
	var da := {}
	for p in main.players_node.get_children():
		var pid: int = p.peer_id
		da[pid] = true
		if not karren.has(pid):
			karre_sync.rpc(pid, park_pos(karren.size() % 4), stand_ry() + PI, false, PackedByteArray(), -1)
			if not karre_liste.get(pid, []).is_empty():  # Ladung vom letzten Mal
				_karre_senden(pid)
	for pid in karren.keys():
		if not da.has(pid):
			var k: Dictionary = karren[pid]
			for l in karre_liste.get(pid, []):
				main._server_spawn_drop(k.pos + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), "holz", float(l[1]), int(l[0]))
			karre_liste.erase(pid)
			_riese_runter(pid, k.pos)  # sonst gehört der Riesenstamm für immer einer Karre, die es nicht mehr gibt
			karre_weg.rpc(pid)
	# Position der geschobenen Karren mitfuehren
	for pid in karren:
		var k: Dictionary = karren[pid]
		if k.push:
			var p = main._player(pid)
			if p:
				k.pos = main._flat(p.global_position) + _fwd(p) * 1.45
				k.yaw = p.yaw if "yaw" in p else 0.0


@rpc("authority", "call_local", "reliable")
func karre_sync(pid: int, pos: Vector3, yaw: float, push: bool, zs: PackedByteArray, riese: int) -> void:
	var k: Dictionary = karren.get(pid, {})
	if k.is_empty():
		k = {"pos": pos, "yaw": yaw, "push": push, "zs": zs, "riese": riese, "node": null, "logs": null, "kipp": 0.0}
		karren[pid] = k
		if not headless:
			var root := Node3D.new()
			var mi := MeshInstance3D.new()
			mi.mesh = main.funktionen.fuhrpark.karre_mesh()
			mi.name = "Karre"
			root.add_child(mi)
			var logs := Node3D.new()
			mi.add_child(logs)
			k.logs = logs
			var l := Label3D.new()
			k["schild"] = l
			l.font_size = 40
			l.outline_size = 8
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.position.y = 1.5
			l.add_to_group("wname")
			root.add_child(l)
			main.add_child(root)
			root.position = pos
			root.rotation.y = yaw
			k.node = root
	k.pos = pos
	k.yaw = yaw
	k.push = push
	var mehr: bool = zs.size() > k.zs.size()
	k.zs = zs
	k.riese = riese
	_karre_ladung(k, mehr)


@rpc("authority", "call_local", "reliable")
func karre_weg(pid: int) -> void:
	var k: Dictionary = karren.get(pid, {})
	karren.erase(pid)
	if not k.is_empty() and k.node:
		k.node.queue_free()


func _karre_ladung(k: Dictionary, neu: bool) -> void:
	if k.logs == null:
		return
	for c in k.logs.get_children():
		c.queue_free()
	var plaetze: Array[Transform3D] = main.funktionen.fuhrpark.karre_stapel()
	k.schild.position.y = plaetze[-1].origin.y + 0.45
	var sicht := mini(ceili(float(k.zs.size()) / main.funktionen.fuhrpark.platz("karre") * plaetze.size()), plaetze.size())
	if int(k.riese) >= 0:  # unter dem Riesenstamm sieht man nur, was tiefer liegt als die Wände
		sicht = mini(sicht, plaetze.filter(func(t): return t.origin.y + 0.14 < main.funktionen.fuhrpark.riese_hoch() - 0.6).size())
	for i in sicht:
		var mi := MeshInstance3D.new()
		mi.mesh = main.log_mesh
		mi.material_override = main.log_mat_z(maxi(1, k.zs[i * k.zs.size() / sicht]))
		mi.transform = plaetze[i]
		k.logs.add_child(mi)
	if neu and k.node:
		main._clack(k.node.global_position + Vector3(0, 0.8, 0), 0.7)


func _karren_zeigen(delta: float) -> void:
	for pid in karren:
		var k: Dictionary = karren[pid]
		var nm: String = main._pname(pid)
		if k.get("name", "") != nm:  # ein neuer Gast heißt anfangs noch "Holzfaeller", seinen Namen sagt er erst danach
			k["name"] = nm
			if k.has("schild"):
				k.schild.text = "Schubkarre von %s" % nm
		if k.node == null:
			continue
		var pos: Vector3 = k.pos
		var yaw: float = k.yaw
		if k.push:
			var p = main._player(pid)
			if p:
				pos = main._flat(p.global_position) + _fwd(p) * 1.45
				yaw = p.yaw if "yaw" in p else yaw
		var mi: Node3D = k.node.get_node("Karre")
		k.kipp = maxf(0.0, float(k.kipp) - delta)
		var t := Time.get_ticks_msec() * 0.001
		var huckel := absf(sin(t * 11.0)) * 0.03 if k.push else 0.0
		k.node.global_position = k.node.global_position.lerp(Vector3(pos.x, huckel, pos.z), minf(1.0, delta * 18.0))
		k.node.rotation.y = lerp_angle(k.node.rotation.y, yaw, minf(1.0, delta * 14.0))
		if float(k.kipp) > 0.0:
			mi.rotation = Vector3(0, 0, lerpf(mi.rotation.z, 1.5, minf(1.0, delta * 10.0)))
		else:
			var heben := 0.14 if k.push else 0.0  # beim Schieben sind die Griffe oben
			mi.rotation = Vector3(heben, 0, lerpf(mi.rotation.z, 0.0, minf(1.0, delta * 6.0)))


func _karre_lokal(lp: Node3D, delta: float) -> void:
	var me: int = main._my_id()
	var k: Dictionary = karren.get(me, {})
	if k.is_empty() or not k.push:
		dreh = 0.0
		return
	var y: float = lp.yaw
	var rate := absf(angle_difference(last_yaw, y)) / maxf(delta, 0.001)
	last_yaw = y
	var v: Vector3 = lp.velocity
	v.y = 0.0
	if k.zs.size() * 2 >= main.funktionen.fuhrpark.platz("karre") and rate > 4.5 and v.length() > 3.0:
		dreh += delta
		var mi: Node3D = k.node.get_node("Karre") if k.node else null
		if mi:
			mi.rotation.z = sin(Time.get_ticks_msec() * 0.03) * 0.12 * minf(1.0, dreh * 4.0)
		if dreh > 0.3:
			dreh = 0.0
			req_kippen.rpc_id(1)
	else:
		dreh = maxf(0.0, dreh - delta)
	if v.length() > 2.0 and randf() < delta * 1.5:
		main.play_sfx("rumpel", k.node.global_position if k.node else null, -10.0, randf_range(0.9, 1.2))
	lade_acc -= delta
	if lade_acc > 0.0 or k.zs.size() >= main.funktionen.fuhrpark.platz("karre"):
		return
	lade_acc = 0.15
	var kp: Vector3 = main._flat(lp.global_position) + _fwd(lp) * 1.45
	for id in main.drops:
		var d: Dictionary = main.drops[id]
		if d.type == "holz" and main._flat(d.node.global_position).distance_to(kp) < 1.8:
			req_karre_lade.rpc_id(1, id)
			return


func _karre_senden(pid: int) -> void:
	var k: Dictionary = karren[pid]
	var zs := PackedByteArray()
	for l in karre_liste.get(pid, []):
		zs.append(clampi(int(l[0]), 0, 255))
	karre_sync.rpc(pid, k.pos, k.yaw, k.push, zs, int(k.riese))


@rpc("any_peer", "call_local", "reliable")
func req_karre(push: bool) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or not karren.has(s):
		return
	var k: Dictionary = karren[s]
	if push and main._flat(p.global_position).distance_to(k.pos) > 3.5:
		return
	if not push:
		k.pos = main._flat(p.global_position) + _fwd(p) * 1.45
		k.yaw = p.yaw
	k.push = push
	_karre_senden(s)


@rpc("any_peer", "call_local", "reliable")
func req_karre_holen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or not karren.has(s) or main._flat(p.global_position).distance_to(stand_pos()) > 6.0:
		return
	var k: Dictionary = karren[s]
	k.push = false
	k.pos = park_pos(0)
	k.yaw = PI
	_karre_senden(s)


@rpc("any_peer", "call_local", "reliable")
func req_karre_lade(id: int) -> void:
	if not multiplayer.is_server() or not main.drops.has(id) or main.drops[id].type != "holz":
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or not karren.has(s) or not karren[s].push:
		return
	var lst: Array = karre_liste.get(s, [])
	var kp: Vector3 = main._flat(p.global_position) + _fwd(p) * 1.45
	if lst.size() >= main.funktionen.fuhrpark.platz("karre") or main._flat(main.drops[id].node.global_position).distance_to(kp) > 3.5:
		return
	lst.append([int(main.drop_zone.get(id, 0)), float(main.drop_val.get(id, 10.0))])
	karre_liste[s] = lst
	main.drop_val.erase(id)
	main.drop_zone.erase(id)
	main.remove_drop.rpc(id)
	_karre_senden(s)
	if lst.size() >= main.funktionen.fuhrpark.platz("karre"):
		main.funktionen.fuhrpark.war_voll("karre")


@rpc("any_peer", "call_local", "reliable")
func req_karre_riese(id: int) -> void:
	if not multiplayer.is_server() or not riesen.has(id):
		return
	var s: int = main._sender()
	var p = main._player(s)
	var r: Dictionary = riesen[id]
	if p == null or not karren.has(s) or not karren[s].push or int(karren[s].riese) >= 0 or not r.tr.is_empty() or int(r.karre) != 0:
		return
	if main._flat(p.global_position).distance_to(main._flat(r.pos)) > 5.0:
		return
	r.karre = s
	karren[s].riese = id
	riese_tr.rpc(id, [], r.pos, r.yaw, s)
	_karre_senden(s)
	main._tell(s, "Riesenstamm aufgeladen! Vorsicht in den Kurven.")


@rpc("any_peer", "call_local", "reliable")
func req_kippen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or not karren.has(s) or not karren[s].push:
		return
	var k: Dictionary = karren[s]
	var lst: Array = karre_liste.get(s, [])
	if lst.size() * 2 < main.funktionen.fuhrpark.platz("karre"):
		return
	var kp: Vector3 = main._flat(p.global_position) + _fwd(p) * 1.45
	for l in lst:
		main._server_spawn_drop(kp + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5)), "holz", float(l[1]), int(l[0]))
	karre_liste[s] = []
	_riese_runter(s, kp)
	k.push = false
	k.pos = kp
	k.yaw = p.yaw
	karre_kipp_fx.rpc(s)
	_karre_senden(s)
	main._send_team(0, "%s hat die Schubkarre in der Kurve umgekippt!" % main._pname(s))


func _riese_runter(s: int, kp: Vector3) -> void:
	var rid := int(karren[s].riese)
	if rid >= 0 and riesen.has(rid):
		var r: Dictionary = riesen[rid]
		r.karre = 0
		var p = main._player(s)
		r.pos = kp + (_fwd(p) * 1.0 if p else Vector3.ZERO)
		riese_tr.rpc(rid, [], r.pos, r.yaw, 0)
	karren[s].riese = -1


@rpc("authority", "call_local", "reliable")
func karre_kipp_fx(pid: int) -> void:
	var k: Dictionary = karren.get(pid, {})
	if k.is_empty() or headless:
		return
	k.kipp = 1.4
	main.play_sfx("bumm", k.node.global_position, -8.0, 1.6)
	main.float_text(k.node.global_position + Vector3(0, 1.6, 0), "Hoppla!", Color(1, 0.8, 0.3), 70)


@rpc("any_peer", "call_local", "reliable")
func req_karre_verkauf() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or not karren.has(s) or not _an_verkauf(p.global_position):
		return
	var lst: Array = karre_liste.get(s, [])
	var rid := int(karren[s].riese)
	if lst.is_empty() and rid < 0:
		return
	var raw := 0.0
	var riese := 0.0
	for l in lst:
		raw += float(l[1]) * main.market_f(int(l[0]))
	if rid >= 0 and riesen.has(rid):
		riese = float(riesen[rid].val) * main.market_f(int(riesen[rid].zone))
		riese_weg.rpc(rid, true)
	karren[s].riese = -1
	var earned: float = main.holzhof.ankunft(s, lst.size(), raw * main.sell_mult(s), "karre", p.global_position) if not lst.is_empty() else 0.0  # Update 105
	if riese > 0.0:  # einzeln: der Riesenstamm wird auch verkauft, wenn der Hebel auf EINLAGERN steht
		earned += main.holzhof.ankunft(s, 1, riese * main.sell_mult(s), "riese", p.global_position)
	main.money += earned
	main._stat(s, "geld", earned)
	main._stat(s, "holz", lst.size())
	main.prog_event("holz", float(lst.size()))
	main._role_xp(s, "traeger", float(lst.size()))
	karre_liste[s] = []
	if s == 1:
		main.sold_fx(earned)
	else:
		main.sold_fx.rpc_id(s, earned)
	main.saw_fx.rpc(mini(lst.size() + 2, 8))
	_karre_senden(s)
	main._send_team(0, "%s hat die Schubkarre ausgekippt: +%s" % [main._pname(s), main.fmt(earned)])


## Schubkarre am Holzlager auskippen. Was nicht mehr hineinpasst, bleibt in der Karre, ein Riesenstamm auch
@rpc("any_peer", "call_local", "reliable")
func req_karre_lager() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	var lst: Array = karre_liste.get(s, [])
	if p == null or not karren.has(s) or lst.is_empty() or not main._near_rack(p.global_position, 9.0):
		return
	var put := mini(lst.size(), main.wood_cap() - main.wood_store)
	if put <= 0:
		main._tell(s, "Das Holzlager ist voll (%d / %d). Bau es mit [E] aus!" % [main.wood_store, main.wood_cap()])
		return
	main.wood_store += put
	karre_liste[s] = lst.slice(put)
	_karre_senden(s)
	main._send_team(0, "%s hat %d Holz ins Holzlager gelegt (%d / %d)." % [main._pname(s), put, main.wood_store, main.wood_cap()])


## Schubkarre in einen Einwurf-Trichter kippen: die Stämme laufen dann übers Fließband
@rpc("any_peer", "call_local", "reliable")
func req_karre_trichter(pid: int) -> void:
	if not multiplayer.is_server() or not main.pieces.has(pid):
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or not karren.has(s) or main._flat(p.global_position).distance_to(main._flat(main.pieces[pid].pos)) > 5.0:
		return
	var lst: Array = karre_liste.get(s, [])
	if lst.is_empty():
		return
	var n: int = main.foerder.einfuellen(pid, lst)
	karre_liste[s] = lst.slice(n)
	main._stat(s, "holz", n)
	main._role_xp(s, "traeger", float(n))
	_karre_senden(s)
	if n < lst.size():
		main._tell(s, "Der Trichter ist voll. Warte, bis das Band ihn leert.")


func _an_verkauf(pos: Vector3) -> bool:
	for sp in main.sell_points():
		if main._flat(pos).distance_to(main._flat(sp)) < 11.0:
			return true
	return false


# ================================================================ Namen ritzen

func ritz_mult(idx: int) -> float:
	if main.welt6:  # Update 115: Freunde ritzen dazu = mehr
		return main.welt6.ritz.mult(idx)
	return 2.0 if main.prog.get("ritz", {}).has(str(idx)) else 1.0


@rpc("any_peer", "call_local", "reliable")
func req_ritzen(idx: int, yaw: float) -> void:
	if not multiplayer.is_server() or not is_finite(yaw) or idx < 0 or idx >= main.t_pos.size() or main.t_state[idx] != 0:
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or main._flat(p.global_position).distance_to(main.tree_pos(idx)) > main.tree_r(idx) + 2.5:
		return
	var now := Time.get_ticks_msec() * 0.001
	if now < float(ritz_cd.get(s, 0.0)):
		main._tell(s, "Dein Messer ist noch stumpf. Gleich wieder!")
		return
	var rz: Dictionary = main.prog.get("ritz", {})
	if rz.has(str(idx)):
		var e: Array = main.welt6.ritz.dazu(s, idx) if main.welt6 else []  # Update 115: Name dazuritzen (Herz)
		if not e.is_empty():
			ritz_cd[s] = now + RITZ_CD
			ritz_neu.rpc(idx, e)
		return
	ritz_cd[s] = now + RITZ_CD
	if rz.size() >= RITZ_MAX:
		rz.erase(rz.keys()[0])
	rz[str(idx)] = [main._pname(s), yaw]
	main.prog["ritz"] = rz
	ritz_neu.rpc(idx, [main._pname(s), yaw])


@rpc("authority", "call_local", "reliable")
func ritz_neu(idx: int, e: Array) -> void:
	ritz[idx] = e
	if headless:
		return
	if ritz_lbl.has(idx):  # Update 115: neuer Name dazu -> neu ritzen
		ritz_lbl[idx].queue_free()
		ritz_lbl.erase(idx)
	_ritz_label(idx)
	var lbl: Node3D = ritz_lbl.get(idx)
	if lbl:
		main.chips(lbl.global_position, Color(0.75, 0.55, 0.3), 12)
		main.play_sfx("ritsch", lbl.global_position, -2.0, randf_range(0.9, 1.1))


@rpc("authority", "call_local", "reliable")
func ritz_alle(daten: Dictionary) -> void:
	ritz.clear()
	for k in daten:
		ritz[int(k)] = daten[k]


func _ritz_label(idx: int) -> void:
	if ritz_lbl.has(idx) or not ritz.has(idx):
		return
	var e: Array = ritz[idx]
	var yaw := float(e[1])
	var d := Vector3(sin(yaw), 0, cos(yaw))
	var l: Node3D
	if main.welt6:  # Update 115: mehrere Namen im Herz
		l = main.welt6.ritz.ritzung(e)
	else:
		var l3 := Label3D.new()
		l3.text = "%s\nwar hier" % str(e[0])
		l3.font_size = 34
		l3.pixel_size = 0.0022
		l3.modulate = Color(0.22, 0.12, 0.05)
		l3.outline_modulate = Color(0.8, 0.6, 0.38)
		l3.outline_size = 5
		l3.double_sided = false
		l = l3
	main.add_child(l)
	l.global_position = main.tree_pos(idx) + d * (main.tree_r(idx) * 1.08 + 0.04) + Vector3(0, 1.45, 0)
	l.rotation.y = yaw
	ritz_lbl[idx] = l


func _ritz_stream() -> void:
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	var pp: Vector3 = main._flat(lp.global_position)
	for idx in ritz_lbl.keys():
		if not ritz.has(idx) or main.tree_pos(idx).distance_to(pp) > 70.0 or main.t_state[idx] != 0:
			ritz_lbl[idx].queue_free()
			ritz_lbl.erase(idx)
	for idx in ritz:
		if not ritz_lbl.has(idx) and main.t_state[idx] == 0 and main.tree_pos(idx).distance_to(pp) < 60.0:
			_ritz_label(idx)


## Alle Clients, aus main.fell_tree
func baum_faellt(idx: int) -> void:
	if ritz_lbl.has(idx):
		ritz_lbl[idx].queue_free()
		ritz_lbl.erase(idx)
	ritz.erase(idx)


## Host, aus main._after_fall: wer hat den Namensbaum gefaellt?
func ritz_gefaellt(idx: int, chopper: int) -> void:
	var rz: Dictionary = main.prog.get("ritz", {})
	if not rz.has(str(idx)):
		return
	var wer := str(rz[str(idx)][0])
	if main.welt6:  # Update 115: Erinnerung, Sammlung, Herz-Kraft
		main.welt6.ritz.gefaellt(idx, chopper, rz[str(idx)])
	rz.erase(str(idx))
	if wer == main._pname(chopper):
		main._tell(chopper, "Du hast deinen eigenen Namensbaum gefällt. Doppeltes Holzgeld!")
	else:
		main._send_team(0, "%s hat den Namensbaum von %s gefällt: doppeltes Holzgeld!" % [main._pname(chopper), wer])


func _messer_fx(idx: int, yaw: float) -> void:
	if headless:
		return
	var d := Vector3(sin(yaw), 0, cos(yaw))
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(GLB, "Messer")
	m.scale = Vector3.ONE * 2.2
	main.add_child(m)
	var p0: Vector3 = main.tree_pos(idx) + d * (main.tree_r(idx) + 0.12) + Vector3(0, 1.45, 0)
	m.global_position = p0
	m.rotation = Vector3(-1.2, yaw, 0)
	var seite := Vector3(cos(yaw), 0, -sin(yaw))
	var tw := m.create_tween()
	for i in 4:
		tw.tween_property(m, "global_position", p0 + seite * 0.22 + Vector3(0, 0.08 - i * 0.05, 0), 0.12)
		tw.tween_callback(func(): main.play_sfx("ritsch", p0, -6.0, randf_range(1.0, 1.3)))
		tw.tween_property(m, "global_position", p0 - seite * 0.22 + Vector3(0, 0.05 - i * 0.05, 0), 0.12)
	tw.tween_callback(m.queue_free)


# ================================================================ [E]

## Hohe Prioritaet: Schubkarre schieben, Turm, Riesenstaemme, Karren-Stand
func target(pos: Vector3) -> Array:
	var pp: Vector3 = main._flat(pos)
	var me: int = main._my_id()
	var k: Dictionary = karren.get(me, {})
	if not k.is_empty() and k.push:
		if _an_verkauf(pos) and (not k.zs.is_empty() or int(k.riese) >= 0):
			return ["h2", "auskippen"]
		if not k.zs.is_empty() and main.foerder.trichter_bei(pos, 4.0) >= 0:
			return ["h2", "trichter", main.foerder.trichter_bei(pos, 4.0)]
		if int(k.riese) < 0:
			var kp: Vector3 = pp + _fwd(main.local_player) * 1.45
			for id in riesen:
				var r: Dictionary = riesen[id]
				if r.tr.is_empty() and int(r.karre) == 0 and kp.distance_to(main._flat(r.pos)) < 3.2:
					return ["h2", "riese_laden", id]
		return ["h2", "abstellen"]
	for id in riesen:
		var r: Dictionary = riesen[id]
		if r.tr.has(me):
			return ["h2", "loslassen", id]
	for id in riesen:
		var r: Dictionary = riesen[id]
		if int(r.karre) != 0 or r.tr.size() >= 2:
			continue
		var achse := Vector3(sin(r.yaw), 0, cos(r.yaw))
		var c: Vector3 = main._flat(r.pos)
		if pp.distance_to(Geometry3D.get_closest_point_to_segment(pp, c - achse * 2.6, c + achse * 2.6)) < 1.8:
			return ["h2", "anpacken", id]
	if pp.distance_to(turm_pos()) < 3.2:
		if int(main.carry.get(me, 0)) > 0:
			return ["h2", "turm_auf"]
		if turm_n() > 0:
			return ["h2", "turm_verkauf"]
	if turm and pp.distance_to(turm_pos() + TAFEL_OFF) < 2.0 and turm_n() > 0:
		return ["h2", "turm_verkauf"]
	if not k.is_empty():
		if pp.distance_to(main._flat(k.pos)) < 2.2:
			return ["h2", "schieben"]
		if pp.distance_to(stand_pos()) < 3.5 and main._flat(k.pos).distance_to(stand_pos()) > 8.0:
			return ["h2", "holen"]
	return []


## Niedrigste Prioritaet: Namen in die Rinde ritzen (nur wenn du einen Baum direkt anschaust)
func darf_ritzen(i: int, pos: Vector3) -> bool:
	return main.t_state[i] == 0 and not main._tz_locked(i) and main.t_zone[i] <= main.MAX_ZONE and not schiebe_ich() \
		and (not ritz.has(i) or (main.welt6 and main.welt6.ritz.darf_dazu(i))) \
		and main._flat(pos).distance_to(main.tree_pos(i)) < main.tree_r(i) + 1.8


func prompt(t: Array) -> String:
	var me: int = main._my_id()
	match str(t[1]):
		"auskippen":
			var k: Dictionary = karren.get(me, {})
			return "[E] Schubkarre auskippen: %d Stämme%s" % [k.zs.size(), " + Riesenstamm" if int(k.riese) >= 0 else ""]
		"riese_laden":
			return "[E] Riesenstamm auf die Schubkarre laden"
		"trichter":
			return "[E] Schubkarre in den Trichter kippen  (%d Stämme aufs Fließband)" % karren.get(me, {}).get("zs", []).size()
		"abstellen":
			return "[E] Schubkarre abstellen  (%d/%d Stämme, langsam um die Kurven!)" % [karren.get(me, {}).get("zs", []).size(), main.funktionen.fuhrpark.platz("karre")]
		"loslassen":
			return "[E] Riesenstamm absetzen" + ("" if riesen.get(t[2], {}).get("tr", []).size() >= 2 else "  (allein ist er schwer: hol einen Freund!)")
		"anpacken":
			return "[E] Riesenstamm anpacken" + ("  (dein Freund wartet am anderen Ende!)" if riesen.get(t[2], {}).get("tr", []).size() == 1 else "")
		"turm_auf":
			var n := turm_n() + 1
			var r := _turm_risiko(n)
			return "[E] Stamm auf den Holzturm legen  (dann x%.2f%s)" % [turm_bonus(n), ", Kippgefahr %d %%" % int(r * 100.0) if r > 0.0 else ""]
		"turm_verkauf":
			return "[E] Holzturm verkaufen: %d Stämme mit Bonus x%.2f" % [turm_n(), turm_bonus(turm_n())]
		"schieben":
			return "[E] Schubkarre schieben"
		"holen":
			return "[E] Deine Schubkarre zurückholen"
		"ritzen":
			return main.welt6.ritz.prompt_text(int(t[2])) if main.welt6 else "[E] Deinen Namen in die Rinde ritzen"
	return ""


func use(t: Array) -> void:
	match str(t[1]):
		"auskippen":
			req_karre_verkauf.rpc_id(1)
		"riese_laden":
			req_karre_riese.rpc_id(1, int(t[2]))
		"trichter":
			req_karre_trichter.rpc_id(1, int(t[2]))
		"abstellen":
			req_karre.rpc_id(1, false)
		"loslassen", "anpacken":
			req_anpacken.rpc_id(1, int(t[2]))
		"turm_auf":
			req_turm_auf.rpc_id(1)
		"turm_verkauf":
			req_turm_verkauf.rpc_id(1)
		"schieben":
			last_yaw = main.local_player.yaw
			req_karre.rpc_id(1, true)
		"holen":
			req_karre_holen.rpc_id(1)
		"ritzen":
			if messer_t > 0.0:
				return
			messer_t = 1.2
			var idx := int(t[2])
			var zu: Vector3 = main._flat(main.local_player.global_position) - main.tree_pos(idx)
			var yaw := atan2(zu.x, zu.z)
			_messer_fx(idx, yaw)
			get_tree().create_timer(1.0).timeout.connect(func(): req_ritzen.rpc_id(1, idx, yaw))


# ================================================================ Host

func _host_tick(dt: float) -> void:
	_host_karren()
	_host_riesen(dt)


## Neuer Mitspieler bekommt Turm, Karren, Riesen und Ritzungen
func sync_neu(id: int) -> void:
	_turm_senden(id)
	for pid in karren:
		var k: Dictionary = karren[pid]
		var zs := PackedByteArray()
		for l in karre_liste.get(pid, []):
			zs.append(clampi(int(l[0]), 0, 255))
		karre_sync.rpc_id(id, pid, k.pos, k.yaw, k.push, zs, int(k.riese))
	for rid in riesen:
		var r: Dictionary = riesen[rid]
		riese_neu.rpc_id(id, rid, r.pos, r.yaw, int(r.zone), float(r.val))
		riese_tr.rpc_id(id, rid, r.tr, r.pos, r.yaw, int(r.karre))
	ritz_alle.rpc_id(id, main.prog.get("ritz", {}))


## Host beim Spielstart (prog geladen): Turm und Ritzungen zeigen
func start_host() -> void:
	ritz_alle(main.prog.get("ritz", {}))
	_turm_senden()


## Host, neue Runde: Holz aus der alten Runde wäre jetzt ein Vermögen wert (Karren, Riesenstämme, Gepäck von Freunden, die weg sind)
func neue_runde() -> void:
	for pid in karren:
		karre_liste.erase(pid)
		karren[pid].riese = -1
		_karre_senden(pid)
	karre_liste.clear()
	main.prog["turm"] = []
	_turm_senden()
	if int(main.prog.get("nest", {}).get("n", 0)) > 0:
		main.prog.nest["n"] = 0
	for m in main.monkeys:  # auch geklautes Holz
		m.hold = false
		m["nest"] = false
	for id in riesen.keys():
		riese_weg.rpc(id, false)
	var weg := {}
	for nm in main.prog.get("mitnahme", {}):
		var d: Dictionary = main.prog.mitnahme[nm].duplicate()
		d.erase("sack")
		d.erase("karre")
		if not d.is_empty():
			weg[nm] = d
	main.prog["mitnahme"] = weg
