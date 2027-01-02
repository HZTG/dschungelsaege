extends "res://spaetbau.gd"
## Update 199, ab Zone 22: das Camp im Kleinen. Auf dem großen Tisch steht jedes Gebäude, das ihr gebaut habt, winzig klein, und kleine Figuren
## laufen genau dort, wo ihr gerade lauft. Tippt man ein Häuschen an, hüpft das echte Gebäude, und wer dort steht, wundert sich.

const TISCH := 0.81
const KLEIN := 1.0 / 30.0          # 85 m Dorf auf 2,83 m Tisch
const REIHE := ["handwerk", "handel", "wohnen", "spass", "abenteuer", "helfer", "ruhe", "wiese"]
const FARBEN := [Color(0.9, 0.3, 0.25), Color(0.25, 0.5, 0.95), Color(1.0, 0.8, 0.2), Color(0.4, 0.8, 0.35)]
const PAUSE := 1.5

var haeuser: Array = []            # [Name, Knoten, Ort lokal]
var leute: Array = []
var hopser := {}                   # Nummer -> Sekunden
var gebaut_n := -1
var zaehl_t := 0.0
var pause := 0.0


func _init() -> void:
	z = -35
	ab = 22
	plaetze = 0
	titel = "Camp im Kleinen"
	neu_text = "Schaut von oben drauf und tippt ein Häuschen an!"
	icon = "sb_mini"
	PLATZ = AABB(Vector3(-3.7, 0.1, -3.7), Vector3(7.4, 5, 7.4))


func _ort() -> void:
	ding("MiniTisch")
	ding("MiniFeuer", Vector3(0, TISCH, 0)).scale = Vector3.ONE * 1.6
	kiste(Vector3(4.6, 0.85, 4.6), Vector3(0, 0.45, 0))
	kiste(Vector3(5.9, 0.85, 2.4), Vector3(0, 0.45, 0))
	kiste(Vector3(2.4, 0.85, 5.9), Vector3(0, 0.45, 0))
	schild("UNSER CAMP", Vector3(0, 3.2, -3.97), 44, Color(1, 0.94, 0.78))
	_haeuser()


## Name im Plan -> Ort auf dem Tisch. Norden liegt am Tisch wie in echt
func klein(welt_ort: Vector3) -> Vector3:
	var l: Vector3 = (welt_ort - main.LP.MITTE) * KLEIN
	return node.global_basis.orthonormalized().inverse() * Vector3(l.x, 0, l.z) + Vector3(0, TISCH, 0)


func namen() -> Array:
	return main.LP.PLAN.keys().filter(func(nm):
		var e: Array = main.LP.PLAN[nm]
		return e[6] != "mitte" and e[3] * e[4] >= 9.0 and main.LP.ort(nm).distance_to(main.LP.MITTE) < 83.0 and nm != name)


func _haeuser() -> void:
	for h in haeuser:
		h[1].queue_free()
	haeuser = []
	for nm in namen():
		if main.baustellen.zu(nm):
			continue
		var e: Array = main.LP.PLAN[nm]
		var art: String = "MiniBaum" if str(nm).begins_with("MeinBaum") or nm in ["OpasGarten", "GeschenkeBaum", "RathausBaum"] else "MiniHaus%d" % (REIHE.find(e[6]) % 5)
		var p := klein(main.LP.ort(nm))
		var m := ding(art, p)
		var ry: float = main.LP.dreh(nm) - node.global_rotation.y
		m.rotation.y = ry
		m.scale = Vector3(clampf(e[3] * KLEIN / 0.32, 0.5, 1.9), clampf(sqrt(e[3] * e[4]) / 9.0, 0.7, 1.5), clampf(e[4] * KLEIN / 0.24, 0.5, 1.9))
		haeuser.append([nm, m, p])


func lauf(delta: float) -> void:
	pause = maxf(0.0, pause - delta)
	for k in hopser.keys():
		hopser[k] += delta
		if hopser[k] > 1.0:
			hopser.erase(k)


func _nah(delta: float) -> void:
	zaehl_t -= delta
	if zaehl_t <= 0.0:
		zaehl_t = 3.0
		var n: int = main.baustellen._gebaut().size()
		if n != gebaut_n:
			gebaut_n = n
			_haeuser()
	for h in haeuser:
		var t_: float = hopser.get(h[0], -1.0)
		(h[1] as Node3D).position.y = h[2].y + (0.22 * absf(sin(t_ * PI * 2.0)) * (1.0 - t_) if t_ >= 0.0 else 0.0)
	if not in_der_naehe(16.0):
		return
	var i := 0
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(main.LP.MITTE) > 85.0:
			continue
		if leute.size() <= i:
			var m := ding("MiniLeut")
			m.scale = Vector3.ONE * 1.5
			m.material_override = main._mat(FARBEN[i % FARBEN.size()])
			leute.append(m)
		leute[i].visible = true
		var o := klein(p.global_position)
		leute[i].position = o + Vector3(0, 0.03 * absf(sin(uhr * 9.0)) * clampf(leute[i].position.distance_to(o) * 60.0, 0.0, 1.0), 0)
		leute[i].rotation.y = (p.model as Node3D).global_rotation.y - node.global_rotation.y
		i += 1
	for k in range(i, leute.size()):
		leute[k].visible = false


# ---------------------------------------------------------------- Host

func wunsch(_s: int, was: String, i: int) -> void:
	var l := namen()
	if was == "tippen" and i >= 0 and i < l.size() and not main.baustellen.zu(l[i]) and pause <= 0.0:
		fx.rpc("tippen", [l[i]])


func echt(nm: String) -> Node3D:
	return main.station_nodes[nm] if main.station_nodes.has(nm) else main.get_node_or_null(NodePath(nm)) as Node3D


func passiert(was: String, d: Array) -> void:
	if was != "tippen" or not main.LP.PLAN.has(d[0]):
		return
	var nm: String = d[0]
	pause = PAUSE
	hopser[nm] = 0.0
	ton("pop", Vector3(0, TISCH, 0), -2.0, 1.4)
	if headless:
		return
	var o: Vector3 = main.LP.ort(nm)
	main.play_sfx("boing", o + Vector3(0, 2, 0), 4.0, 0.6)
	main.chips(o + Vector3(0, 0.4, 0), Color(0.75, 0.65, 0.45), 24)
	var n := echt(nm)
	if n and not n.has_meta("huepft"):
		n.set_meta("huepft", true)
		var y := n.position.y
		var tw := n.create_tween()
		for h in [0.7, 0.35]:
			tw.tween_property(n, "position:y", y + h, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "position:y", y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): n.remove_meta("huepft"))
	if main.local_player and main._flat(main.local_player.global_position).distance_to(o) < 14.0 and not in_der_naehe(8.0):
		main.notify_local("Hoppla! Da hat jemand am kleinen Camp getippt.")


func target(_p: Vector3) -> Array:
	if not steht() or pause > 0.0 or not in_der_naehe(6.0):
		return []
	var i := im_blick(haeuser.map(func(h): return [h[2] + Vector3(0, 0.1, 0), 5.5, 0.985]))
	return ["tippen", namen().find(haeuser[i][0])] if i >= 0 else []


func prompt(p: Array) -> String:
	return tr("[E] Antippen: %s") % tr(main.LP.PLAN[namen()[p[1]]][5])


func selbsttest() -> Array:
	var f := []
	var l := namen()
	if haeuser.size() < 20 or haeuser.any(func(h): return Vector2(h[2].x, h[2].z).length() > 2.95):
		f.append("minicamp %d Häuser" % haeuser.size())
	_davor(func():
		req("tippen", l.find("Taverne"))
		req("tippen", 9999))
	if not hopser.has("Taverne") or hopser.size() != 1:
		f.append("minicamp tippt %s" % [hopser])
	lauf(1.1)
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("sb_mini", Vector3(-1.5, 0.5, -9.0), Vector3(0, 2.2, 0), 0.05)
	pose("sb_mini_nah", Vector3(0.6, 0.5, -3.9), Vector3(0, 0.8, 0), -0.25)
