extends "res://spaet_ereignis.gd"
## Update 165, Zone 22: der Goldkäfer schläft unter einem Haufen alter Stämme. Ausgraben, dann wachkitzeln: er schüttelt sich,
## dreht eine Runde und rennt quer durch den Wald, die Bäume fallen links und rechts um. Danach hilft er euch (Werkzeug: Käfer-Sturm).
## Update 180, danach: Obst in seine Schale, dann nimmt er bis zu vier Leute auf den Rücken und rennt mit ihnen über die Waldwege. Was im
## Weg steht, fällt um. Jeder darf ihn einmal am Camp-Tag füttern. Der Host führt den Ritt (stand), alle rechnen dazwischen gleich weiter.

const LAUF := 9.0
const BAEUME := 16
var k_: Dictionary = {}      # Käfer: n, kopf, beine, lider
var holz: Array = []
var weg_t := -1.0            # 0..LAUF: er rennt
var spur: PackedVector3Array = []
var schnarch: CPUParticles3D
const OBST := ["banane", "melone", "kokos"]
const SITZE := [Vector3(0, 2.75, -1.0), Vector3(0, 2.95, 0.0), Vector3(0, 2.85, 1.0), Vector3(0, 2.5, 1.9)]
const KLEIN := 0.75          # so weit duckt er sich beim Rennen, dann passt er zwischen die Bäume
const TEMPO := 9.5
const HINAUS := 20.0         # Meter auf dem Waldweg nach außen
const HEIM := 95.0           # und Richtung Camp
const WART_S := 120.0
const FALLEN := 14           # höchstens so viele Bäume je Ritt
const SCHALE := Vector3(3.1, 0, -5.2)
var zust := ""               # "", "wartet", "rennt"
var wart := 0.0
var sitze := {}              # Spieler -> Platz
var weg := PackedVector3Array()
var lang := PackedFloat32Array()
var m_ := 0.0                # Meter auf dem Weg
var ry := 0.0
var halt := false            # nur für Bilder: er bleibt mitten im Lauf stehen
var duck := 0.0              # 0 groß, 1 geduckt
var schritt := 0.0
var obst: Node3D
var sockel: CollisionShape3D
var gefallen := 0
var baum_t := 0.0


func kapitel() -> Array:
	return [[5, "Einen Stamm wegziehen", "Unter dem Holzhaufen glänzt etwas Goldenes. Grabt es aus!", "Da liegt ein riesiger Käfer unter dem Holz!"],
		[6, "Einen Stamm wegziehen", "Der Käfer klemmt noch fest. Zieht die dicken Stämme weg!", "Der Goldkäfer ist frei. Aber er schnarcht."],
		[7, "Den Käfer an der Nase kitzeln", "Der Goldkäfer schmatzt im Schlaf. Kitzelt ihn wach!", "Der Goldkäfer ist wach und rennt los!"]]


func werkzeug() -> Array:
	return ["Käfer-Sturm", "Nach jedem zwölften Baum rennt der Goldkäfer mit und wirft eine ganze Reihe um."]


func warten() -> String:
	return "Der Haufen rührt sich nicht. Fällt noch %d Bäume in dieser Zone, der Lärm hilft."


func punkt() -> Vector3:
	return Vector3(0, 1.4, -5.6) if kap() == 2 else P([20.0, -30.0, 60.0, -70.0][n_tun % 4], 4.4, 1.2)


static func kaefer(d: Node, eltern: Node3D) -> Dictionary:
	var n := Node3D.new()
	eltern.add_child(n)
	d.lteil("Kaefer", Vector3.ZERO, 0.0, n).material_override = d.main.zonen.kaefer_stoff
	var kopf: Node3D = d.gelenk("KaeferKopf", Vector3(0, 1.45, -2.3), 0.0, n)
	var lider: Node3D = d.lteil("KaeferLider", Vector3.ZERO, 0.0, kopf)
	var beine := []
	for i in 6:
		var s := 1.0 if i % 2 == 0 else -1.0
		beine.append(d.gelenk("KaeferBein", Vector3(1.3 * s, 1.25, -1.3 + 1.35 * int(i / 2)), (0.0 if s > 0 else PI) + s * (0.4 - 0.45 * int(i / 2)), n))
	for b in beine:
		b.set_meta("ry", b.rotation.y)
	return {"n": n, "kopf": kopf, "lider": lider, "beine": beine}


static func krabbeln(k: Dictionary, t: float, tempo: float) -> void:
	for i in k.beine.size():
		var ph := t * 16.0 + (0.0 if i in [0, 3, 4] else PI)
		k.beine[i].rotation.y = float(k.beine[i].get_meta("ry")) + 0.45 * sin(ph) * tempo
		k.beine[i].rotation.z = 0.3 * maxf(0.0, cos(ph)) * tempo
	k.kopf.rotation.y = 0.12 * sin(t * 7.0) * tempo


func bauen() -> void:
	holz = []
	lteil("KaeferPlatz")
	k_ = kaefer(self, node)
	for i in 3:
		holz.append(lteil("KaeferHolz%d" % i))
	schnarch = staub(Vector3(0, 2.6, -4.2), Color(1, 1, 1, 0.8), 5, 2.6, Vector3(0.2, 0.9, 0), 0.1, 0.22)
	sockel = rohr(2.3, 3.2, Vector3.ZERO)
	main.funktionen.teil(node, "orte180", "Schale", SCHALE)
	obst = main.funktionen.teil(node, "orte180", "Obst", SCHALE)
	licht(Vector3(0, 4.5, -2.0), Color(1.0, 0.8, 0.35), 12.0, 2.0)


func zeigen() -> void:
	if holz.size() < 3:
		return
	holz[2].visible = kap() < 1
	holz[1].visible = kap() < 2
	holz[0].visible = kap() < 3
	k_.lider.visible = kap() < 3 and gross <= 0.0
	k_.n.position.y = 0.0 if kap() >= 3 else -0.75
	an(schnarch, kap() < 3)
	obst.visible = zust != ""


func nah(delta: float) -> void:
	tut_t = maxf(0.0, tut_t - delta)
	if zust != "" or duck > 0.0:
		_ritt_bild(delta)
		return
	if weg_t < 0.0:
		k_.n.scale = Vector3(1.0, 1.0 + 0.03 * sin(uhr * 1.5), 1.0)
		k_.kopf.rotation.x = 0.05 * sin(uhr * 1.5) + 0.25 * sin(tut_t * 30.0) * tut_t
		krabbeln(k_, uhr, 0.0)
		if kap() < 3 and fmod(uhr, 5.2) < delta:
			ton("sz_schnarch", welt(Vector3(0, 1.5, -3)), 0.0, 0.7)
		return
	weg_t += delta
	var pl := _lauf(weg_t)
	k_.n.global_transform = pl
	krabbeln(k_, uhr, 1.0)
	if fmod(weg_t, 0.18) < delta:
		main.chips(pl.origin + Vector3(0, 0.3, 0), Color(0.75, 0.6, 0.3), 6)
		main._shake_near(pl.origin, 0.25, 30.0)
	if weg_t >= LAUF:
		weg_t = -1.0
		k_.n.transform = Transform3D.IDENTITY


## Schütteln, eine Runde um den Platz, hinaus in den Wald und wieder zurück
func _lauf(t: float) -> Transform3D:
	var p := func(u: float) -> Vector3:
		if u < 3.4:
			return welt(P(360.0 * (u - 1.2) / 2.2, minf(6.2, (u - 1.2) * 14.0))) if u > 1.2 else welt(Vector3.ZERO)
		var v: Vector3 = _ziel()
		var hin := welt(P(0, 6.2))
		return hin.lerp(v, smoothstep(0.0, 1.0, clampf((u - 3.4) / 2.4, 0.0, 1.0))).lerp(welt(Vector3.ZERO), smoothstep(6.4, LAUF, u))
	var a: Vector3 = p.call(t)
	var b: Vector3 = p.call(t + 0.06)
	var r := b - a
	var ba := Basis(Vector3.UP, atan2(-r.x, -r.z)) if r.length() > 0.02 else xf().basis
	if t < 1.2:
		ba = xf().basis.rotated(Vector3.BACK, 0.12 * sin(t * 40.0))
	return Transform3D(ba, main._flat(a) + Vector3(0, main._ground_y(a, 0.0), 0))


## dorthin rennt er: am Waldweg entlang
func _ziel() -> Vector3:
	return welt(Vector3(0, 0, -34.0))


func nach_kapitel(k: int, p: int) -> void:
	if k != 3:
		return
	var a := welt(P(0, 6.2))
	var b := _ziel()
	var ids := []
	for i in main._trees_near(a.lerp(b, 0.5), 24.0):
		if main.t_state[i] == 0 and main.t_size[i] <= 2 and not main._tz_locked(i) and not main.gross_f.has(i):
			ids.append(i)
	ids.sort_custom(func(x, y): return a.distance_to(main.tree_pos(x)) < a.distance_to(main.tree_pos(y)))
	await get_tree().create_timer(3.4).timeout
	var dir := (b - a).normalized()
	for i in ids.slice(0, BAEUME):
		if main.in_game and main.t_state[i] == 0:
			var q: Vector3 = main.tree_pos(i)
			var weg: Vector3 = (q - Geometry3D.get_closest_point_to_segment(q, a, b)).normalized()
			main._umgerissen(i, (weg + dir * 0.6).normalized() if weg.length() > 0.1 else dir, p, 99)
			await get_tree().create_timer(0.14).timeout


func griff_fx(n: int, k: int) -> void:
	if k < 2:
		var h: Node3D = holz[2 - k]
		ton("creak", welt(Vector3(0, 2, 0)), 2.0, 0.9)
		h.rotation = Vector3(randf_range(-0.05, 0.05), h.rotation.y + 0.14, randf_range(-0.05, 0.05))
		main.chips(welt(P(20 + 50 * n, 3.0, 1.8)), Color(0.55, 0.38, 0.22), 16)
	else:
		ton("quiek", welt(Vector3(0, 1.5, -4)), 0.0, 0.55 + 0.06 * n)
		main.chips(welt(Vector3(0, 1.8, -5.0)), Color(1.0, 0.85, 0.4), 12)


func kapitel_fx(k: int) -> void:
	ton("fall", mitte(), 2.0, 0.8)
	for i in 6:
		main.chips(welt(P(60 * i, 3.0, 1.2)), Color(0.55, 0.38, 0.22), 18)
	if k == 3:
		weg_t = 0.0
		gross = LAUF
		k_.lider.visible = false
		ton("sz_horn", mitte(), 6.0, 1.5)


# ---------------------------------------------------------------- Update 180: füttern und reiten

func _wege() -> void:
	if not weg.is_empty():
		return
	var o: Dictionary = sp.ort(z)
	var r0: float = main._eucl_c(o.weg)
	var auf := func(r: float) -> Vector3:
		var a: float = main.trail_angle(o.k, r)
		return main.CENTER + Vector3(cos(a), 0, sin(a)) * r
	weg = PackedVector3Array([o.p, o.p.lerp(o.weg, 0.55), auf.call(r0 + 4.0)])
	for r in range(8, int(HINAUS) + 1, 4):
		weg.append(auf.call(r0 + r))
	for r in range(int(HINAUS) - 4, -int(HEIM) - 1, -4):
		weg.append(auf.call(r0 + r))
	for r in range(-int(HEIM) + 4, -3, 4):
		weg.append(auf.call(r0 + r))
	weg.append(o.p.lerp(o.weg, 0.55))
	weg.append(o.p)
	lang = PackedFloat32Array([0.0])
	for i in range(1, weg.size()):
		lang.append(lang[i - 1] + weg[i].distance_to(weg[i - 1]))


func bei_m(m: float) -> Vector3:
	_wege()
	for i in range(1, weg.size()):
		if m <= lang[i]:
			return weg[i - 1].lerp(weg[i], (m - lang[i - 1]) / (lang[i] - lang[i - 1]))
	return weg[weg.size() - 1]


func ende() -> float:
	_wege()
	return lang[lang.size() - 1]


func wo() -> Vector3:
	return bei_m(m_) if zust == "rennt" else mitte()


func ritt_x() -> Transform3D:
	var p := wo()
	return Transform3D(Basis(Vector3.UP, ry if zust == "rennt" else float(sp.ort(z).ry)), Vector3(p.x, main._ground_y(p, 0.0) if zust == "rennt" and m_ > 0.0 else 0.0, p.z))


func lauf(delta: float) -> void:
	duck = move_toward(duck, 1.0 if zust == "rennt" else 0.0, delta * 1.4)
	if zust == "wartet":
		wart -= delta
		if wart <= 0.0 and multiplayer.is_server():
			sp.fx.rpc(z, "w_los" if not sitze.is_empty() else "w_ende", [sitze])
	elif zust == "rennt":
		var e := ende()
		var soll := bei_m(minf(m_ + 2.0, e)) - bei_m(maxf(m_ - 0.5, 0.0))
		if m_ < e - 1.0:
			var alt := ry
			ry = rotate_toward(ry, atan2(-soll.x, -soll.z), delta * 3.2)
			if sp.fahrt_z == z:
				main.local_player.yaw += wrapf(ry - alt, -PI, PI)
		if not halt and duck >= 1.0 and absf(wrapf(atan2(-soll.x, -soll.z) - ry, -PI, PI)) < 0.9:
			m_ = minf(e, m_ + TEMPO * delta)
			schritt += delta
		if multiplayer.is_server():
			_umrennen(delta)
			if m_ >= e:
				for s in sitze:
					sp.lohn(s, z, 5.0, "bernstein", 1, 1, "Der Goldkäfer schüttelt sich. Etwas Goldenes fällt für dich ab!")
				sp.fx.rpc(z, "w_ende", [{}])


## Host: was ihm im Weg steht, fällt zur Seite
func _umrennen(delta: float) -> void:
	baum_t -= delta
	if baum_t > 0.0 or gefallen >= FALLEN:
		return
	baum_t = 0.12
	var x := ritt_x()
	for i in main._trees_near(x.origin - x.basis.z * 1.5, 6.0):
		if gefallen < FALLEN and main.t_state[i] == 0 and main.t_size[i] <= 2 and not main._tz_locked(i) and not main.gross_f.has(i):
			var l: Vector3 = x.affine_inverse() * main.tree_pos(i)
			if absf(l.x) < 2.7 + main.tree_r(i) and absf(l.z) < 3.6:
				gefallen += 1
				main._umgerissen(i, (x.basis.x * signf(l.x + 0.01) - x.basis.z * 0.6).normalized(), int(sitze.keys()[0]) if not sitze.is_empty() else 1, 99)


func _ritt_bild(delta: float) -> void:
	var x := ritt_x()
	var rennt := zust == "rennt" and duck >= 1.0
	x.basis = x.basis.scaled(Vector3.ONE * lerpf(1.0, KLEIN, smoothstep(0.0, 1.0, duck)))
	x.origin.y += absf(sin(schritt * 14.0)) * 0.12 if rennt else 0.0
	k_.n.global_transform = x
	k_.lider.visible = false
	sockel.disabled = zust == "rennt"
	krabbeln(k_, uhr, 1.0 if rennt else 0.0)
	for i in 6:  # Beine nach vorn und hinten statt zur Seite, so ist er schmal
		var s := 1.0 if i % 2 == 0 else -1.0
		k_.beine[i].rotation.y += s * [0.55, 0.75, -0.55][int(i / 2)] * duck
	k_.kopf.rotation.x = 0.25 + 0.2 * sin(uhr * 11.0) if zust == "wartet" and wart > WART_S - 4.0 else 0.0
	if rennt and fmod(uhr, 0.2) < delta:
		main.chips(x.origin + Vector3(0, 0.3, 0) + x.basis.z * 2.0, Color(0.75, 0.6, 0.3), 5)
		main._shake_near(x.origin, 0.06, 12.0)
	for s in sitze:
		var p: Node3D = main._player(s)
		if p:
			sp.sitzen(p)
			if s != main._my_id():
				p.global_position = _sitz_ort(int(sitze[s]))


func _sitz_ort(i: int) -> Vector3:
	return ritt_x() * ((SITZE[i] + Vector3(0, 0.45, 0)) * lerpf(1.0, KLEIN, smoothstep(0.0, 1.0, duck)) - Vector3(0, 0.45, 0))


func fahrt(_t: float) -> Vector3:
	return _sitz_ort(int(sitze.get(main._my_id(), 0)))


func fahrt_ende() -> void:
	main.local_player.global_position = welt(Vector3(-3.6, 0.3, -5.6))


func stand() -> Array:
	return ["r", zust, wart, m_, sitze] if fertig() and zust != "" else super()


func setze(d: Array) -> void:
	if not d[0] is String:
		super(d)
		return
	if zust != d[1] or absf(m_ - float(d[3])) > 3.0:  # später dazugekommen oder weit daneben
		m_ = d[3]
		if zust != d[1] and d[1] == "rennt":
			ry = atan2(-(bei_m(m_ + 2.0) - bei_m(m_)).x, -(bei_m(m_ + 2.0) - bei_m(m_)).z)
	zust = d[1]
	wart = d[2]
	sitze = d[4]


func wieder() -> Array:
	if weg_t >= 0.0 or gross > 0.0 or zust == "rennt" or sitze.has(main._my_id()):
		return []
	if not schaut(welt(Vector3(0, 1.6, -3.6)), 6.4, 0.55):
		return []
	return ["w_auf"] if zust == "wartet" else ["w_futter"]


func wieder_satz(t: Array) -> String:
	return "[E] Auf den Goldkäfer steigen (%d von 4 sitzen)" % sitze.size() if t[0] == "w_auf" else "[E] Dem Goldkäfer Obst geben, dann trägt er euch"


func wieder_bitte(p: int, was: String, _i: int) -> void:
	if not bei(p, mitte(), 11.0) or weg_t >= 0.0:
		return
	var fk: Node = main.funktionen
	if was == "w_futter" and zust == "":
		if not fk.heute_frei(p, "kaefer_obst", 1):
			main._tell(p, "Von dir ist der Goldkäfer heute satt. Nach der Nacht im Camp hat er wieder Hunger.")
			return
		for o in OBST:
			if main.hat(p, o) > 0:
				main.nimm(p, o, 1)
				main._send_inv(p)
				fk.heute_plus(p, "kaefer_obst")
				sp.fx.rpc(z, "w_satt", [])
				return
		main._tell(p, "Der Goldkäfer schnuppert an deinen Taschen. Er mag Bananen, Melonen und Kokosnüsse.")
	elif was == "w_auf" and zust == "wartet" and not sitze.has(p) and sitze.size() < SITZE.size():
		sitze[p] = range(SITZE.size()).filter(func(k): return not k in sitze.values())[0]
		sp.fx.rpc(z, "w_sitz", [sitze, minf(wart, 7.0)])


func wieder_fx(was: String, d: Array) -> void:
	match was:
		"w_satt":
			zust = "wartet"
			wart = WART_S
			sitze = {}
			ton("knack", welt(SCHALE), 4.0, 0.8)
			ton("schnurr", mitte(), 4.0, 0.6)
			if node:
				main.chips(welt(SCHALE + Vector3(0, 0.6, 0)), Color(1.0, 0.7, 0.3), 24)
		"w_sitz":
			var neu: bool = not sitze.has(main._my_id()) or sp.fahrt_z != z
			sitze = d[0]
			wart = d[1]
			ton("klack", mitte(), 0.0, 0.9)
			if neu and sitze.has(main._my_id()) and node:
				main.local_player.yaw = node.global_rotation.y
				main.notify_local("Halt dich fest! Gleich rennt der Goldkäfer los.")
				sp.losfahren(z, 120.0)
		"w_los":
			sitze = d[0]
			zust = "rennt"
			m_ = 0.0
			ry = float(sp.ort(z).ry)
			gefallen = 0
			ton("sz_horn", mitte(), 6.0, 1.5)
		"w_ende":
			zust = ""
			m_ = 0.0
			sitze = {}
			if sp.fahrt_z == z:
				main.local_player.ride_t = 1.0  # absteigen, auch wenn die eigene Uhr nachgeht
			if node:
				k_.n.transform = Transform3D.IDENTITY
				sockel.disabled = false
	if node:
		zeigen()


func selbsttest() -> Array:
	var f := super()
	weg_t = -1.0
	var d := daten()
	var er0: Dictionary = d.get("er", {}).duplicate(true)
	var wo_: Vector3 = main.local_player.global_position
	var n0: int = main.hat(1, "banane")
	setze_er(3, 0)
	_wege()
	if ende() < 180.0:
		f.append("käfer weg %.0f" % ende())
	for i in range(8, weg.size() - 2):
		if not main._on_trail(weg[i], 1.5):
			f.append("käfer neben dem Weg %d" % i)
			break
	main.local_player.global_position = welt(Vector3(0, 0.5, -6.0))
	main._give(1, "banane", 2)
	bitte(1, "w_futter", 0)
	if zust != "wartet":
		f.append("käfer satt")
	bitte(1, "w_auf", 0)
	if not sitze.has(1) or wart > 7.0 or main.hat(1, "banane") > n0 + 1:
		f.append("käfer sitz %s" % [sitze])
	lauf(8.0)
	var s := setze.bind(stand())
	if zust != "rennt":
		f.append("käfer los")
	var lp0: Vector3 = main.local_player.global_position
	m_ = 100.0  # unterwegs, auf seinem Platz steht noch der eigene Sockel
	main.local_player.global_position = wo() + Vector3(0, 2.0, 0)
	main.local_player.force_update_transform()
	if ritt_x().origin.y > 1.5:
		f.append("käfer steht auf dem Reiter %.1f" % ritt_x().origin.y)
	main.local_player.global_position = lp0
	m_ = 0.0
	s.call()
	gefallen = FALLEN  # im Test bleiben die Bäume stehen
	var t := 0.0
	while zust == "rennt" and t < 90.0:
		lauf(0.1)
		t += 0.1
	if zust != "" or t > 60.0 or t < 15.0 or main.funktionen.heute_frei(1, "spaet22", 1):
		f.append("käfer ritt %s %.0f s" % [zust, t])
	bitte(1, "w_futter", 0)
	if zust != "":
		f.append("käfer zweimal satt")
	print("KAEFERRITT %.0f m in %.0f s" % [ende(), t])
	sp.fahrt_z = 0
	main.local_player.ride_t = -1.0
	main.local_player.global_position = wo_
	d["er"] = er0
	duck = 0.0
	return f


func bilder() -> Array:
	return [["_satt", 0.45, P(-38, 9.5, 0.3), Vector3(0, 1.2, -2), 0.05, func():
		_stell(3)
		zust = "wartet"
		wart = WART_S
		zeigen()], ["_ritt", 0.45, Vector3.ZERO, Vector3.FORWARD, 0.0, _ritt_pose, true],["", 0.45, P(28, 12.0, 0.2), Vector3(0, 1.4, 0), 0.1, _stell.bind(0)], ["_frei", 0.45, P(34, 10.5, 0.3), Vector3(0, 1.4, -1), 0.05, _stell.bind(3)]]


func _ritt_pose() -> void:
	_stell(3)
	halt = true
	zust = "rennt"
	duck = 1.0
	m_ = 100.0
	ry = atan2(-(bei_m(104.0) - bei_m(100.0)).x, -(bei_m(104.0) - bei_m(100.0)).z)
	var fi := preload("res://figuren.gd")
	for i in 2:
		var f: Dictionary = fi.bauen(main, k_.n, "holz", SITZE[i + 1], 0.0, i * 3)
		f.n.scale = Vector3.ONE / KLEIN
		f.bein_l.rotation.x = -1.25
		f.bein_r.rotation.x = -1.25
	var v := bei_m(118.0) - bei_m(114.0)
	main._pose(bei_m(110.5) + v.cross(Vector3.UP).normalized() * 1.7 + Vector3(0, 0.6, 0), bei_m(100.0), 0.05)
	await get_tree().create_timer(0.35).timeout


func _stell(k: int) -> void:
	zust = ""
	duck = 0.0
	halt = false
	m_ = 0.0
	k_.n.transform = Transform3D.IDENTITY
	sockel.disabled = false
	setze_er(k, 0)
	gross = 0.0
	zeigen()
