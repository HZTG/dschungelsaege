extends "res://spaet_ereignis.gd"
## Update 165: die Werkzeuge aus den großen Ereignissen. Sie brauchen keine eigene Taste, sie gehen beim normalen Hacken und Springen los.
##   Specht-Trupp (21)     nach einem gefällten Baum klopfen drei Spechte den nächsten um
##   Käfer-Sturm (22)      nach jedem zwölften Baum des Teams rennt der Goldkäfer eine Reihe entlang
##   Sternen-Stiefel (23)  zweiter Sprung in der Luft, die Landung trifft alle Bäume rundherum
##   Echo-Axt (24)         ein Treffer im Takt schlägt gleich noch einmal zu
## (Steigeisen, 25: spaet_mega.gd.) Host rechnet, fx_ zeigt es allen. Der Schaden geht durch faehig._treffen wie bei den Fähigkeiten.

const SPECHT_MS := 14000
const SPECHT_X := 1.6        # x Axt-Schaden, dreimal
const KAEFER_N := 12
const KAEFER_X := 4.0
const KAEFER_WEIT := 24.0
const STERN_MS := 6000
const STERN_X := 1.6
const STERN_R := 5.5
const ECHO_MS := 1200
const ECHO_X := 0.7

var ms := {}                 # Host: "peer:werkzeug" -> bereit ab
var zaehler := 0             # Host: Bäume seit dem letzten Käfer-Sturm
var sprung := false          # lokal: war gerade der zweite Sprung
var laeufer: Array = []      # Tiere unterwegs: [{t, art, ...}]


func hat(k: int) -> bool:
	return main.prog.get("spaet", {}).get("wz", {}).has(str(k))


func _frei(s: int, was: String, pause: int) -> bool:
	var key := "%d:%s" % [s, was]
	var jetzt := Time.get_ticks_msec()
	if jetzt < int(ms.get(key, 0)):
		return false
	ms[key] = jetzt + pause
	return true


## Host, aus funktionen.on_fell: dieser Spieler hat selbst einen Baum gefällt
func gefaellt(s: int, idx: int) -> void:
	var p: Vector3 = main.tree_pos(idx)
	if hat(21) and _frei(s, "specht", SPECHT_MS):
		for i in main._trees_near(p, 13.0):
			if i != idx and main.t_state[i] == 0 and not main._tz_locked(i) and not main.gross_f.has(i):
				fx_.rpc("specht", [s, main.tree_pos(i)])
				for k in 3:
					get_tree().create_timer(1.6 + 0.8 * k).timeout.connect(_hieb.bind(s, i, SPECHT_X, p))
				break
	if hat(22):
		zaehler += 1
		var pl: Node3D = main._player(s)
		if zaehler >= KAEFER_N and pl:
			zaehler = 0
			var hin: Vector3 = main._flat(p - pl.global_position)
			hin = hin.normalized() if hin.length() > 0.1 else Vector3.FORWARD
			_sturm(s, main._flat(pl.global_position) - hin * 7.0, hin)


func _hieb(s: int, i: int, x: float, von: Vector3) -> void:
	if main.in_game and main.t_state[i] == 0:
		main.faehig._treffen(s, "t%d" % i, x, von)


func _sturm(s: int, a: Vector3, hin: Vector3) -> void:
	var b := a + hin * KAEFER_WEIT
	fx_.rpc("kaefer", [a, b])
	for i in main._trees_near(a.lerp(b, 0.5), KAEFER_WEIT * 0.6):
		var q: Vector3 = main.tree_pos(i)
		if main.t_state[i] == 0 and not main._tz_locked(i) and not main.gross_f.has(i) and q.distance_to(Geometry3D.get_closest_point_to_segment(q, a, b)) < 1.9 + main.tree_r(i):
			get_tree().create_timer(0.7 + 1.9 * a.distance_to(q) / KAEFER_WEIT).timeout.connect(_hieb.bind(s, i, KAEFER_X, a))


## Host, aus main.req_chop
func echo(s: int, idx: int, perfekt: bool) -> void:
	if not perfekt or not hat(24) or not _frei(s, "echo", ECHO_MS):
		return
	var von: Vector3 = main._player(s).global_position
	fx_.rpc("echo", [s, main.tree_pos(idx), main.tree_r(idx)])
	get_tree().create_timer(0.45).timeout.connect(_hieb.bind(s, idx, ECHO_X, von))


# ---------------------------------------------------------------- Sternen-Stiefel

## player.gd: geht der zweite Sprung in der Luft?
func luftsprung() -> bool:
	return hat(123)


func _physics_process(_delta: float) -> void:
	var lp = main.local_player if main and main.in_game else null
	if lp == null or not hat(123):
		return
	if not lp.is_on_floor():
		sprung = sprung or not lp.air_jump
	elif sprung:
		sprung = false
		if lp.ride_t < 0.0 and lp.global_position.y < 12.0:
			req_stern.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_stern() -> void:
	if not multiplayer.is_server() or not hat(123):
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	if p == null or not _frei(s, "stern", STERN_MS):
		return
	fx_.rpc("stern", [main._flat(p.global_position)])
	for i in main._trees_near(p.global_position, STERN_R):
		_hieb(s, i, STERN_X, p.global_position)


# ---------------------------------------------------------------- Zeigen

@rpc("authority", "call_local", "reliable")
func fx_(was: String, d: Array) -> void:
	if headless or main.local_player == null:
		return
	var ich: Vector3 = main.local_player.global_position
	match was:
		"specht":
			var p: Node3D = main._player(int(d[0]))
			if p == null or ich.distance_to(p.global_position) > 60.0 or laeufer.size() > 3:
				return
			var voegel := []
			for i in 3:
				voegel.append(load("res://spaet_blume.gd").vogel(self, i, main))
				voegel[i][0].scale = Vector3.ONE * 0.8
				voegel[i][0].global_position = p.global_position + Vector3(0, 6, 0)
			laeufer.append({"art": "specht", "t": 0.0, "v": voegel, "a": p.global_position + Vector3(0, 5.0, 0), "b": d[1], "k": 0})
			ton("bird", p.global_position, 0.0, 1.3)
		"kaefer":
			if ich.distance_to(d[0]) > 90.0:
				return
			laeufer.append({"art": "kaefer", "t": 0.0, "k": load("res://spaet_kaefer.gd").kaefer(self, main), "a": d[0], "b": d[1]})
			laeufer.back().k.n.scale = Vector3.ONE * 0.55
			ton("sz_horn", d[0], 0.0, 1.9)
		"echo":
			var pl: Node3D = main._player(int(d[0]))
			if pl == null or ich.distance_to(d[1]) > 45.0:
				return
			_echo_axt(main._flat(pl.global_position), d[1], float(d[2]))
		"stern":
			if ich.distance_to(d[0]) > 60.0:
				return
			var o: Vector3 = d[0]
			o.y = main._ground_y(o, 0.0)
			main.faehig.kreis(o + Vector3(0, 0.15, 0), Color(1.0, 0.9, 0.5), STERN_R, 0.5)
			main.faehig.kreis(o + Vector3(0, 0.3, 0), Color(0.6, 0.75, 1.0), STERN_R * 0.7, 0.7)
			main.chips(o + Vector3(0, 0.4, 0), Color(1.0, 0.92, 0.55), 30)
			ton("bumm", o, 0.0, 1.3)
			ton("sz_stern", o, -6.0, 1.5)
			main._shake_near(o, 0.4, 14.0)


func _echo_axt(von: Vector3, baum_: Vector3, r: float) -> void:
	var her := (von - baum_).normalized() if von.distance_to(baum_) > 0.1 else Vector3.BACK
	var quer := her.cross(Vector3.UP)
	var ax := Node3D.new()
	main.add_child(ax)
	lteil("EchoAxt", Vector3(-0.45, 0.4, 0), 0.0, ax).scale = Vector3.ONE * 1.5
	ax.global_transform = Transform3D(Basis(-her, Vector3.UP, quer).orthonormalized(), baum_ + her * (r + 0.75) + quer * 0.4 + Vector3(0, 1.0, 0))
	ax.scale = Vector3.ONE * 0.1
	var tw := ax.create_tween()
	tw.tween_property(ax, "scale", Vector3.ONE, 0.15)
	tw.tween_property(ax, "rotation:z", 0.7, 0.18).as_relative()
	tw.tween_property(ax, "rotation:z", -1.3, 0.12).as_relative().set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		main.chips(baum_ + her * r + Vector3(0, 1.2, 0), Color(0.75, 0.95, 1.0), 14)
		ton("z_kling", baum_, 0.0, 1.5))
	tw.tween_property(ax, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(ax.queue_free)


func _process(delta: float) -> void:
	for i in range(laeufer.size() - 1, -1, -1):
		var l: Dictionary = laeufer[i]
		l.t += delta
		var weg := _specht(l) if l.art == "specht" else _kaefer(l)
		if weg:
			laeufer.remove_at(i)


func _specht(l: Dictionary) -> bool:
	var t: float = l.t
	for i in 3:
		var v: Array = l.v[i]
		var w := i * 2.1 + 0.4
		var sitz: Vector3 = l.b + Vector3(cos(w) * 0.95, 1.5 + 0.5 * i, sin(w) * 0.95)
		var p: Vector3 = (l.a + Vector3(i - 1, 0.5 * i, 0)).lerp(sitz, smoothstep(0.0, 1.4, t))
		if t > 4.0:
			p = sitz.lerp(l.a + Vector3(0, 9, 0), smoothstep(4.0, 5.6, t))
		v[0].global_position = p + Vector3(0, sin(PI * smoothstep(0.0, 1.4, t)) * 1.4, 0)
		var hin: Vector3 = main._flat(l.b - v[0].global_position)
		v[0].rotation = Vector3(-0.5 * maxf(0.0, sin(t * 26.0 + i)) if t > 1.4 and t < 4.0 else 0.0, atan2(-hin.x, -hin.z), 0)
		load("res://spaet_blume.gd").flattern(v, t + i if t < 1.4 or t > 4.0 else 0.07)
	if t > 1.6 + 0.8 * int(l.k) and int(l.k) < 3:
		l.k = int(l.k) + 1
		ton("specht", l.b, -4.0, 1.0)
		main.chips(l.b + Vector3(0, 1.8, 0), Color(0.9, 0.7, 0.4), 10)
	if t < 5.6:
		return false
	for v in l.v:
		v[0].queue_free()
	return true


func _kaefer(l: Dictionary) -> bool:
	var k := smoothstep(0.0, 1.0, clampf((l.t - 0.4) / 2.4, 0.0, 1.0))
	var p: Vector3 = (l.a as Vector3).lerp(l.b, k)
	p.y = main._ground_y(p, 0.0)
	var hin: Vector3 = l.b - l.a
	var n: Node3D = l.k.n
	n.global_position = p
	n.rotation.y = atan2(-hin.x, -hin.z)
	n.scale = Vector3.ONE * 0.55 * smoothstep(0.0, 0.3, l.t) * (1.0 - smoothstep(2.9, 3.2, l.t)) + Vector3.ONE * 0.01
	load("res://spaet_kaefer.gd").krabbeln(l.k, l.t, 1.0)
	if fmod(l.t, 0.15) < get_process_delta_time():
		main.chips(p + Vector3(0, 0.3, 0), Color(0.75, 0.6, 0.35), 5)
	if l.t < 3.2:
		return false
	n.queue_free()
	return true


func selbsttest() -> Array:
	var f := []
	var d := daten()
	var wz0: Dictionary = d.get("wz", {}).duplicate(true)
	d["wz"] = {}
	if hat(21) or luftsprung():
		f.append("fundwerk leer")
	d["wz"] = {"21": 1, "22": 1, "123": 1, "24": 1}
	ms.clear()
	if not _frei(1, "echo", 1000) or _frei(1, "echo", 1000) or not luftsprung():
		f.append("fundwerk pause")
	d["wz"] = wz0
	ms.clear()
	return f
