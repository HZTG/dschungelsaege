extends "res://zielmodul.gd"
## Update 224: Der Wunschbrunnen nimmt dich wörtlich. Im Fenster (brunnen.gd) sucht man sich einen Wunsch aus, wirft die Münze, und der Brunnen erfüllt ihn sofort:
## mehr Holz = ein Stamm auf den Kopf. Er meint es gut. Der Host prüft den Wurf, danach spielt jeder Rechner dasselbe. Es tut niemandem weh und bringt nichts ein.

## [Wunsch, Bild, was der Brunnen sagt, was du sagst]
const WUNSCH := [
	["Mehr Holz!", "st_holzlager", "Mehr Holz? Kommt sofort. Von oben!", "Aua. Danke."],
	["Steinreich sein!", "item_fossil", "Steinreich? Bitte sehr. Alles Steine!", "So war das nicht gemeint."],
	["Der Größte sein!", "f_pokal", "Der Größte? Gern. Pass auf deinen Kopf auf!", "Hallo da unten!"],
	["Endlich Ruhe!", "f_buch", "RUHE!", "Jetzt pfeift mein Ohr."],
	["Fliegen können!", "fund_feder", "Fliegen? Festhalten!", "Huiii! Und wie lande ich?"],
	["Etwas Süßes!", "item_banane", "Süß? Da kommt schon jemand.", "Igitt. Ist das ein Prinz?"],
]
const AB_S := 1.1            # so lange fliegt die Münze, dann geht es los
const GROSS := 1.75
const GROSS_S := 9.0

var blase: Label3D
var blase_t := 0.0
var gross := {}              # Spieler -> [Sekunden, Größe vorher]


@rpc("any_peer", "call_local", "reliable")
func req_wunsch(k: int) -> void:
	if not host() or k < 0 or k >= WUNSCH.size():
		return
	var s: int = main._sender()
	var vor: int = fk.heute_n(s, "brunnen")
	fk.brunnen.req_wurf()  # Platz, Geld, Grenze: alles prüft der Brunnen selbst
	if fk.heute_n(s, "brunnen") > vor:
		wunsch_fx.rpc(s, k)


@rpc("authority", "call_local", "reliable")
func wunsch_fx(peer: int, k: int) -> void:
	if headless or fk.brunnen.node == null or k < 0 or k >= WUNSCH.size():
		return
	if peer == main._my_id():
		main.open_overlay("")
	fk.team.quatsch.sagen(peer, tr("Ich wünsche mir: %s") % tr(WUNSCH[k][0]), 1.6)
	await get_tree().create_timer(AB_S).timeout
	var p = main._player(peer)
	if p == null or not main.in_game or not is_instance_valid(fk.brunnen.node):
		return
	_ruft(WUNSCH[k][2], k == 3)
	match k:
		0: _holz(p)
		1: _steine(p)
		2:
			if not gross.has(peer):
				gross[peer] = [0.0, p.model.scale]
			main.play_sfx("huiii", p.global_position, -6.0, 0.7)
		3: _ruhe(p)
		4: _flug(p)
		5: _frosch(p)
	get_tree().create_timer(1.5).timeout.connect(func(): fk.team.quatsch.sagen(peer, tr(WUNSCH[k][3]), 3.0))


func _ruft(text: String, laut: bool) -> void:
	var b: Node3D = fk.brunnen.node
	if not is_instance_valid(blase):
		blase = fk.blase(b, 1.7)
		blase.position.z = -1.5
		blase.set_meta("stimme", ["tief", 0.75])
	blase.text = tr(text)
	blase.visible = true
	blase_t = 3.4
	main.play_sfx("blubber", b.global_position, 2.0 if laut else -4.0, 0.7)


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		gross = {}
		return
	if blase_t > 0.0:
		blase_t -= delta
		if blase_t <= 0.0 and is_instance_valid(blase):
			blase.visible = false
	for id in gross.keys():
		var p = main._player(id)
		if p == null:
			gross.erase(id)
			continue
		var g: Array = gross[id]
		g[0] += delta
		var k := smoothstep(0.0, 0.5, g[0]) * (1.0 - smoothstep(GROSS_S - 0.35, GROSS_S, g[0]))
		p.model.scale = g[1] * (1.0 + (GROSS - 1.0) * k * (1.0 + 0.06 * sin(g[0] * 18.0) * maxf(0.0, 1.0 - g[0])))
		if g[0] >= GROSS_S:
			p.model.scale = g[1]
			gross.erase(id)
			main.play_sfx("quiek", p.global_position, -6.0, 1.4)


## Ein Stamm fällt auf den Kopf, hüpft zur Seite und bleibt kurz liegen
func _holz(p: Node3D) -> void:
	var st := MeshInstance3D.new()
	st.mesh = main.log_mesh
	st.material_override = main.log_mat_z(0)
	st.scale = Vector3(0.9, 0.9, 0.9)
	main.add_child(st)
	var o: Vector3 = p.global_position
	var q: Vector3 = Vector3(cos(p.yaw), 0, -sin(p.yaw))   # neben ihm
	st.global_position = o + Vector3(0, 6.5, 0)
	st.rotation = Vector3(0, p.yaw, PI / 2)
	var tw := st.create_tween()
	tw.tween_method(func(t: float):
		if is_instance_valid(p):
			o = p.global_position
		st.global_position = o + Vector3(0, lerpf(6.5, 2.15, t * t), 0), 0.0, 1.0, 0.55)
	tw.tween_callback(func():
		main.play_sfx("holzblock", st.global_position, 0.0, 0.75)
		main.chips(st.global_position, Color(0.8, 0.6, 0.35), 14)
		if is_instance_valid(p):
			fk.team.quatsch.tun[p.peer_id] = {"art": "fn", "t": 0.0, "dauer": 2.2, "f": _benommen})
	tw.tween_method(func(t: float):
		st.global_position = o + q * (1.25 * t) + Vector3(0, lerpf(2.15, 0.24, t) + sin(t * PI) * 0.9, 0)
		st.rotation = Vector3(t * 5.0, p.yaw if is_instance_valid(p) else 0.0, PI / 2), 0.0, 1.0, 0.65)
	tw.tween_callback(func(): main.play_sfx("kiste", st.global_position, -4.0, 0.8))
	tw.tween_interval(6.0)
	tw.tween_property(st, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(st.queue_free)


func _benommen(p: Node3D, t: float) -> void:
	var k := 1.0 - smoothstep(1.5, 2.2, t)
	p.head.rotation = Vector3(-0.25 * k, 0, sin(t * 5.0) * 0.45 * k)
	p.arm_r.rotation = Vector3(2.7 * k, 0, -0.35 * k)      # er hält sich den Kopf
	p.arm_l.rotation = Vector3(2.7 * k, 0, 0.35 * k)
	p.leg_l.rotation.z = -0.18 * k
	p.leg_r.rotation.z = 0.18 * k


## Lauter Kiesel prasseln rundherum herunter
func _steine(p: Node3D) -> void:
	var o: Vector3 = main._flat(p.global_position)
	for i in 16:
		var w := i * 2.4
		var r := 0.75 + 0.11 * i
		var n: MeshInstance3D = fk.teil(main, "inseln", "FossilItem", o + Vector3(0, 7.0, 0), w, 0.0) if i == 7 else fk.rolle(main, 0.13 + 0.03 * (i % 3), 0.17, o + Vector3(0, 7.0, 0), Color(0.55, 0.56, 0.53).darkened(0.07 * (i % 4)), 5, Vector3(0.3 * (i % 3), w, 0.2))
		if i == 7:
			n.scale = Vector3.ONE * 0.5
		var nach := o + Vector3(cos(w) * r, 0.1, sin(w) * r)
		var tw := n.create_tween()
		tw.tween_interval(i * 0.06)
		tw.tween_property(n, "global_position", nach, 0.5).from(nach + Vector3(0, 7.0, 0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): main.play_sfx("klack", nach, -10.0, 0.7 + 0.05 * (i % 6)))
		tw.tween_property(n, "global_position", nach + Vector3(0, 0.2, 0), 0.09)
		tw.tween_property(n, "global_position", nach, 0.1)
		tw.tween_interval(6.0)
		tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(n.queue_free)


## Der Brunnen brüllt selbst am lautesten
func _ruhe(p: Node3D) -> void:
	for i in 3:
		get_tree().create_timer(i * 0.55).timeout.connect(func():
			if is_instance_valid(fk.brunnen.node):
				main.play_sfx("br_tief" if main.sfx.has("br_tief") else "blubber", fk.brunnen.node.global_position, 6.0, 0.55)
				main.chips(fk.brunnen.node.to_global(Vector3(0, 1.0, 0)), Color(0.5, 0.8, 1.0), 10))
	fk.team.quatsch.tun[p.peer_id] = {"art": "fn", "t": 0.0, "dauer": 2.4, "f": _ohren_zu}


func _ohren_zu(p: Node3D, t: float) -> void:
	var k := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(1.9, 2.4, t))
	p.arm_r.rotation = Vector3(2.5 * k, 0, -0.5 * k)
	p.arm_l.rotation = Vector3(2.5 * k, 0, 0.5 * k)
	p.head.rotation = Vector3(-0.35 * k, 0, 0.05 * sin(t * 40.0) * k)


## Ein Wasserstrahl wirft ihn in die Luft, unten landet er weich
func _flug(p: Node3D) -> void:
	main.play_sfx("huiii", p.global_position, -2.0, 1.1)
	main.play_sfx("spritz", p.global_position, 0.0, 0.7)
	for i in 4:
		get_tree().create_timer(i * 0.1).timeout.connect(func():
			if is_instance_valid(p):
				main.chips(p.global_position + Vector3(0, 0.2, 0), Color(0.5, 0.8, 1.0), 14))
	if p == main.local_player and p.ride_t < 0.0:
		p.velocity = Vector3(0, 15.0, 0)
	fk.team.quatsch.tun[p.peer_id] = {"art": "fn", "t": 0.0, "dauer": 1.7, "f": func(q: Node3D, t: float):
		q.arm_l.rotation = Vector3(0, 0, -1.5 - sin(t * 22.0) * 0.5)
		q.arm_r.rotation = Vector3(0, 0, 1.5 + sin(t * 22.0) * 0.5)
		q.leg_l.rotation.x = sin(t * 14.0) * 0.4
		q.leg_r.rotation.x = -sin(t * 14.0) * 0.4}


## Der Brunnenfrosch hüpft her, gibt ihm einen Kuss und hüpft zurück
func _frosch(p: Node3D) -> void:
	var fr: Node3D = fk.brunnen.frosch
	var von: Vector3 = fr.global_position
	var vorn := Vector3(-sin(p.yaw), 0, -cos(p.yaw))
	var z: Node3D = fk.teil(main, "zonen", "UferFrosch", von, 0.0, 1.0)
	fr.visible = false
	var wange := func() -> Vector3: return (p.global_position if is_instance_valid(p) else von) + vorn * 0.5 + Vector3(0, 1.35, 0)
	var sprung := func(t: float, a: Vector3, b: Vector3, h: float):
		z.global_position = a.lerp(b, t) + Vector3(0, sin(t * PI) * h, 0)
		var d := b - a
		z.rotation.y = atan2(-d.x, -d.z)
	var tw := z.create_tween()
	main.play_sfx("quak", von, 0.0, 1.2)
	tw.tween_method(func(t: float): sprung.call(t, von, wange.call(), 0.8), 0.0, 1.0, 0.7)
	tw.tween_callback(func(): main.play_sfx("pop", z.global_position, 0.0, 1.6))
	var boden: Vector3 = main._flat(p.global_position) + vorn * 1.1
	tw.tween_method(func(t: float): sprung.call(t, wange.call(), boden, 0.3), 0.0, 1.0, 0.45)
	tw.tween_callback(func(): z.rotation.y = atan2(vorn.x, vorn.z))
	tw.tween_interval(1.3)
	tw.tween_callback(func(): main.play_sfx("quak", z.global_position, 0.0, 1.0))
	tw.tween_method(func(t: float): sprung.call(t, boden, von, 1.1), 0.0, 1.0, 0.8)
	tw.tween_callback(func():
		if is_instance_valid(fr):
			fr.visible = true
		z.queue_free())


## Knöpfe im Fenster vom Brunnen
func knoepfe(body: Control, frei: bool, p: float) -> void:
	var g: Node = main.guistil
	g.leiste(body, "Was wünschst du dir?")
	var ra: GridContainer = g.raster(body)
	for k in WUNSCH.size():
		var w: Array = WUNSCH[k]
		g.kachel(ra, w[1], Color(0.5, 0.75, 1.0), w[0], "", [["Wünschen", frei, func(): req_wunsch.rpc_id(1, k)] + ([p] if p > 0.0 else [])])
	g.hinweis(body, "Überleg gut. Der Brunnen nimmt dich beim Wort.")


func selbsttest() -> Array:
	var f := []
	for w in WUNSCH:
		if main.icon_tex(w[1]) == null:
			f.append("brunnenwunsch Bild " + w[1])
	var vor: int = fk.heute_n(1, "brunnen")
	req_wunsch(99)
	if fk.heute_n(1, "brunnen") != vor:
		f.append("brunnenwunsch falscher Wunsch zählt")
	return f


func posen() -> void:
	var b: Node = fk.brunnen
	for e in [[0, 3.0], [1, 3.0], [2, 2.6], [4, 1.6], [5, 1.9]]:
		main.shot_posen.append(["wunsch_%d" % e[0], func():
			main.day_time = 0.45
			main.open_overlay("")
			main._pose(b.node.to_global(Vector3(1.4, 0.1, -3.4)), b.node.to_global(Vector3(0, 1.0, 0)), 0.1)
			main.local_player.toggle_view()
			await get_tree().create_timer(0.8).timeout
			wunsch_fx(1, e[0])
			await get_tree().create_timer(e[1]).timeout])
	main.shot_posen.append(["wunsch_fenster", func(): fk.zeig_fenster(b)])
