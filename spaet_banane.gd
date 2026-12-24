extends "res://spaet_ding.gd"
## vv-mitte, Zone 5: das Bananenschiff. Eine halb geschälte Riesenbanane hängt als Schiffschaukel in einem Gerüst, vorne steht ein Affe als Kapitän.
## Einsteigen, sieben Sekunden warten, dann schwingt sie. Wer unten in der Mitte [E] drückt, gibt Schwung, jeder Treffer zählt für alle.
## Beim achten Treffer fliegt sie fast bis nach ganz oben, und es regnet Bananen. Kapitän und Passagiere jubeln, danach steigen alle vorne aus.
## Der Host zählt Plätze und Schwung, der Winkel läuft auf allen Rechnern gleich (winkel). Wer unten durchlaufen will, wird sanft weggeschoben.

const YGLB := "res://models/bananenschiff.glb"
const ACHSE := Vector3(0, 9.3, 0)      # wie HOEHE und R0 in art/bananenschiff.py
const R0 := 7.2
const WARTE := 7.0
const SCHWINGT := 34.0
const DAUER := WARTE + SCHWINGT
const PERIODE := 3.8
const VOLL := 8
const GRAD := [24.0, 78.0]             # Ausschlag ohne und mit vollem Schwung
const BAENKE := [-14.0, 14.0, -33.0, 33.0]
const Figuren := preload("res://figuren.gd")
const RUFE := ["Alle an Bord!", "Alle Hände hoch!", "Höher! Höher!", "Uiiiii!", "Affenstark!"]

var t := -1.0
var kraft := 0
var weite := float(GRAD[0])            # Ausschlag in Grad, läuft weich hinterher
var gaeste := {}                       # Spieler -> Platz 0 bis 7
var letzter := {}
var regen := false
var banane: Node3D
var rumpf: Array = []
var affe := {}
var ruf: Label3D
var ruf_t := 0.0
var halt := false


static func bogen(w: float, r := R0, quer := 0.0) -> Vector3:
	return Vector3(sin(deg_to_rad(w)) * r, -cos(deg_to_rad(w)) * r, quer)


## Ausschlag in Grad zur Sekunde s
static func winkel(s: float, grad: float) -> float:
	if s < WARTE or s >= DAUER:
		return 0.0
	var u := s - WARTE
	return grad * smoothstep(0.0, 4.0, u) * smoothstep(SCHWINGT, SCHWINGT - 7.0, u) * sin(u * TAU / PERIODE)


func jetzt_grad() -> float:
	return winkel(t, weite)


## Füße des Gastes auf Platz i beim Ausschlag a (lokal)
static func sitz(i: int, a: float) -> Vector3:
	return ACHSE + bogen(float(BAENKE[i / 2]) + a, R0 - 0.19 + 0.4, -0.45 if i % 2 == 0 else 0.45)


func _ding(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(YGLB, mesh, pos, ry, eltern)


func bauen() -> void:
	_ding("Geruest")
	_ding("Treppe")
	for w in [-52.0, 52.0, 128.0, -128.0]:
		_ding("Staude", P(w, 7.6), deg_to_rad(w))
		rohr(0.6, 2.2, P(w, 7.6))
	banane = _ding("Banane", ACHSE)
	for x in [-1.0, 1.0]:
		for q in [-1.0, 1.0]:
			kiste(Vector3(0.75, 10.8, 0.75), Vector3(x * 2.4, 4.7, q * 2.95), null, Vector3(0, 0, x * 0.42))
	kiste(Vector3(2.0, 0.5, 2.0), Vector3(0, 0.2, -2.35), null, Vector3(-0.5, 0, 0))
	rumpf = []
	for w in [-48.0, -32.0, -16.0, 0.0, 16.0, 32.0, 48.0]:
		rumpf.append(kiste(Vector3(2.3, 1.9, 2.3 if absf(w) < 40.0 else 1.6), bogen(w, R0 + 0.3), banane, Vector3(0, 0, deg_to_rad(w))))
	affe = Figuren.bauen(main, banane, "affe", bogen(-43.0, R0 - 0.1), PI / 2.0)
	(affe.n as Node3D).rotation = Vector3(0, PI / 2.0, 0)
	(affe.n as Node3D).transform.basis = Basis(Vector3.BACK, deg_to_rad(-43.0)) * Basis(Vector3.UP, PI / 2.0)
	ruf = main.funktionen.blase(affe.n, 2.0)
	ruf.visible = false
	licht(Vector3(0, 8.0, -3.4), Color(1.0, 0.8, 0.4), 13.0, 2.4)
	licht(Vector3(0, 8.0, 3.4), Color(1.0, 0.8, 0.4), 12.0, 1.8)


func lauf(delta: float) -> void:
	if t < 0.0:
		return
	if not halt:
		t += delta
	var ziel := lerpf(GRAD[0], GRAD[1], float(kraft) / VOLL)
	weite = lerpf(weite, ziel, minf(1.0, delta * 0.9))
	for s in gaeste.keys():
		if main._player(s) == null:
			gaeste.erase(s)
	if t >= DAUER:
		for s in gaeste:
			if main._player(s):
				(main._player(s).model as Node3D).rotation = Vector3(0, main._player(s).yaw, 0)
		t = -1.0
		kraft = 0
		weite = GRAD[0]
		gaeste = {}
		regen = false


func nah(delta: float) -> void:
	var a := jetzt_grad()
	banane.rotation.z = deg_to_rad(a if t >= WARTE else 2.0 * sin(uhr * 1.1))
	var los := t >= WARTE
	for k in rumpf:
		if k.disabled != los:
			k.set_deferred("disabled", los)
	var z_achse: Vector3 = xf().basis.z
	for s in gaeste:
		var p: Node3D = main._player(s)
		if p == null:
			continue
		sp.sitzen(p)
		if s != main._my_id():
			p.global_position = welt(sitz(gaeste[s], a))
		(p.model as Node3D).basis = Basis(z_achse, deg_to_rad(float(BAENKE[gaeste[s] / 2]) + a)) * Basis(Vector3.UP, p.yaw)
		if s == main._my_id() and not p.mob:  # der Blick kippt ein Stück mit der Schaukel
			var vor: Vector3 = xf().basis.inverse() * Vector3(-sin(p.yaw), 0, -cos(p.yaw))
			var kipp := deg_to_rad(float(BAENKE[gaeste[s] / 2]) + a) * 0.6
			p.pivot.rotation = Vector3(p.pitch + kipp * vor.x, p.yaw, kipp * vor.z)
	var froh := clampf(absf(a) / 40.0, 0.0, 1.0)
	affe.arm_l.rotation.x = lerpf(0.0, -2.7, froh)
	affe.arm_r.rotation.x = lerpf(-2.4 + 0.4 * sin(uhr * 7.0) if t >= 0.0 and not los else 0.0, -2.7, froh)
	ruf_t -= delta
	if ruf.visible and ruf_t <= 0.0:
		ruf.visible = false
	var lp = main.local_player
	if los and lp and lp.ride_t < 0.0:  # niemand steht unter der Schaukel
		var l := hier(lp.global_position)
		if absf(l.x) < 8.4 and absf(l.z) < 1.8 and l.y < 4.5:
			lp.push = xf().basis * Vector3(0, 0, -7.0 if l.z < 0.0 else 7.0)


func _ruft(i: int) -> void:
	if headless or node == null:
		return
	ruf.text = RUFE[i]
	ruf.visible = true
	ruf_t = 2.2


# ---------------------------------------------------------------- Fahrt

func fahrt(_t: float) -> Vector3:
	return welt(sitz(gaeste.get(main._my_id(), 0), jetzt_grad()))


func fahrt_ende() -> void:
	var lp = main.local_player
	(lp.model as Node3D).rotation = Vector3(0, lp.yaw, 0)
	lp.global_position = welt(Vector3(randf_range(-1.6, 1.6), 0.3, -5.6))


func bitte(s: int, was: String, _i: int) -> void:
	match was:
		"rein":
			if t >= WARTE - 0.6 or gaeste.has(s) or gaeste.size() >= 8 or not bei(s, welt(Vector3(0, 1.0, -2.0)), 6.5):
				return
			var frei := range(8).filter(func(i): return not i in gaeste.values())
			sp.fx.rpc(z, "rein", [s, frei[0], maxf(t, 0.0)])
		"schwung":
			var ms := Time.get_ticks_msec()
			if not gaeste.has(s) or t < WARTE or t > DAUER - 7.0 or kraft >= VOLL or ms - int(letzter.get(s, -9999)) < 1200:
				return
			letzter[s] = ms
			sp.fx.rpc(z, "schwung", [s, kraft + 1])
			if kraft >= VOLL and not regen:
				regen = true
				for g in gaeste:
					if not sp.lohn(g, z, 8.0, "banane", 3, 1, "Bananenregen!"):
						main._tell(g, "Ganz nach oben! Neue Bananen fängst du nach der Nacht im Camp.")
				sp.fx.rpc(z, "regen", [])


func fx(was: String, d: Array) -> void:
	match was:
		"rein":
			if t < 0.0:
				t = 0.0
				kraft = 0
				weite = GRAD[0]
				regen = false
				_ruft(0)
				ton("klingel", welt(ACHSE), 0.0, 0.8)
			gaeste[int(d[0])] = int(d[1])
			ton("pop", welt(Vector3(0, 2, 0)), -4.0, 0.8)
			if d[0] == main._my_id():
				main.local_player.yaw = xf().basis.get_euler().y + (-PI / 2.0 if BAENKE[int(d[1]) / 2] < 0.0 else PI / 2.0)
				sp.losfahren(z, DAUER - t)
		"schwung":
			kraft = int(d[1])
			_ruft(1 + randi() % 4)
			ton("schwung", welt(ACHSE), -2.0, 0.8 + 0.05 * kraft)
			if node:
				main.chips(banane.to_global(bogen(0.0, R0)), Color(1.0, 0.85, 0.25), 8 + kraft)
		"regen":
			ton("huiii", welt(ACHSE), 0.0)
			ton("applaus", welt(ACHSE), -4.0)
			if node and not headless:
				for i in 14:
					_fliegt(i)


## Eine Banane fliegt aus der Schaukel und landet im Gras
func _fliegt(i: int) -> void:
	var b := MeshInstance3D.new()
	b.mesh = main.glb_mesh("res://models/fruechte.glb", "Banane")
	b.scale = Vector3.ONE * 1.6
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(b)
	var von := ACHSE + bogen(jetzt_grad() + (i % 7 - 3) * 11.0, R0 - 0.6)
	var hin := P(i * 360.0 / 14.0 + 7.0, 5.0 + (i % 3) * 1.6, 0.15)
	var tw := b.create_tween()
	tw.tween_method(func(u: float):
		b.position = von.lerp(hin, u) + Vector3(0, 6.0 * sin(PI * u), 0)
		b.rotation = Vector3(u * 9.0 + i, i, u * 6.0), 0.0, 1.0, 1.5 + (i % 4) * 0.2)
	tw.tween_interval(3.0)
	tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(b.queue_free)


func stand() -> Array:
	return [t, kraft, gaeste, regen] if t >= 0.0 else []


func setze(d: Array) -> void:
	if t < 0.0 or absf(t - float(d[0])) > 0.4:
		t = float(d[0])
	kraft = int(d[1])
	gaeste = d[2]
	regen = d[3]


# ---------------------------------------------------------------- [E]

func target() -> Array:
	if t < WARTE - 0.6 and gaeste.size() < 8 and schaut(welt(Vector3(0, 1.9, -1.0)), 5.2, 0.6):
		return ["rein"]
	return []


## Während der Fahrt (spaetzonen.target)
func fahrt_target() -> Array:
	return ["schwung"] if t >= WARTE and t < DAUER - 7.0 and kraft < VOLL else []


func prompt(p: Array) -> String:
	if p[0] == "rein":
		return "[E] Ins Bananenschiff steigen"
	return "[E] Ganz unten Schwung geben"


func use(p: Array) -> void:
	if p[0] == "schwung" and absf(jetzt_grad()) > weite * 0.45:
		main.float_text(main.local_player.global_position + Vector3(0, 1.9, 0) + main.local_player.global_basis.z * -0.1, "Erst ganz unten!", Color(1.0, 0.85, 0.6), 40)
		return
	sp.req.rpc_id(1, z, p[0], 0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for g in GRAD:
		var alt := winkel(0.0, g)
		for i in range(1, int(DAUER * 60.0) + 2):
			var w := winkel(i / 60.0, g)
			if absf(w - alt) > 2.6 or not is_equal_approx(winkel(WARTE, g), 0.0):
				f.append("banane springt bei %.1f" % (i / 60.0))
				break
			alt = w
	for i in 8:
		for a in [-78.0, 0.0, 78.0]:
			if sitz(i, a).y < 1.0:
				f.append("banane platz %d im boden" % i)
	var lp = main.local_player
	var merk := [lp.global_position, main.money, main.inv.duplicate(true), main.prog.get("tag_limit")]
	bitte(1, "rein", 0)
	if t >= 0.0:
		f.append("banane von weitem")
	lp.global_position = welt(Vector3(0, 0.3, -4.0))
	bitte(1, "rein", 0)
	if t < 0.0 or not gaeste.has(1):
		f.append("banane steigt nicht ein")
	bitte(1, "schwung", 0)
	if kraft != 0:
		f.append("banane schwung zu früh")
	t = WARTE + 5.0
	var g0: float = main.money
	for i in VOLL + 2:
		letzter.clear()
		bitte(1, "schwung", 0)
	if kraft != VOLL or not regen or main.money <= g0:
		f.append("banane kein regen %d" % kraft)
	for i in int(DAUER * 10.0):
		lauf(0.1)
	if t >= 0.0 or not gaeste.is_empty() or kraft != 0:
		f.append("banane endet nicht")
	if sp.fahrt_z == z:
		sp.fahrt_z = 0
		lp.ride_t = -1.0
	lp.global_position = merk[0]
	print("MP spaet_banane.gd:305 ", main.money)
	main.money = merk[1]
	main.inv = merk[2]
	if merk[3] == null:
		main.prog.erase("tag_limit")
	else:
		main.prog["tag_limit"] = merk[3]
	return f


func bilder() -> Array:
	var bei_t := func(s: float, k: int, mit: bool):
		halt = true
		t = s
		kraft = k
		weite = lerpf(GRAD[0], GRAD[1], float(k) / VOLL)
		gaeste = {main._my_id(): 1} if mit else {}
	return [
		["", 0.42, P(-14, 15.5, 0.4), Vector3(0, 4.4, 0), 0.12, bei_t.bind(-1.0, 0, false)],
		["_schwung", 0.42, P(16, 16.5, 0.4), Vector3(0, 6.5, 0), 0.26, bei_t.bind(WARTE + 4.5 * PERIODE + 0.95, VOLL, false)],
		["_drin", 0.42, Vector3.ZERO, Vector3.ZERO, 0.0, func():
			var lp = main.local_player
			bei_t.call(WARTE + 5.0 * PERIODE + 0.4, 5, true)
			lp.ride_t = -1.0
			sp.losfahren(z, 900.0)
			lp.yaw = xf().basis.get_euler().y - PI / 2.0, 1],
		["_gast", 0.42, P(-8, 9.0, 0.4), Vector3(0, 3.6, 0), 0.1, func():
			main.local_player.ride_t = -1.0
			sp.fahrt_z = 0
			main.prog["mw"] = main.prog.get("mw", {})
			bei_t.call(3.0, 0, false)],
		["_n", 0.0, P(-14, 15.0, 0.4), Vector3(0, 4.4, 0), 0.12, bei_t.bind(-1.0, 0, false)],
	]
