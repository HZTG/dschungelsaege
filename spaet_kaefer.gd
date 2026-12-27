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
## Runde 207, neue Runde: der Goldkäfer spielt das Becher-Spiel. Er legt seine Goldkugel unter eine von drei Schalen und vertauscht sie
const BECHER := [Vector3(-1.9, 0, -7.4), Vector3(0, 0, -7.4), Vector3(1.9, 0, -7.4)]
const TREFFER := 3
const VOR_S := 1.6           # so lange sieht man die Kugel
const AUF_S := 2.4           # so lange bleibt aufgedeckt
var schalen: Array = []
var kugel: Node3D
var misch_t := -1.0          # Sekunden seit dem Anfang, -1 = es wird nicht gemischt
var auf_t := 0.0
var auf_d := [0, 0]          # [aufgedeckter Platz, wo die Kugel lag]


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
	if zust != "":  # er trägt gerade jemanden
		return
	ton("kiste", mitte(), -3.0, 0.7)
	for i in 6:
		main.chips(welt(P(60 * i, 3.0, 1.2)), Color(0.55, 0.38, 0.22), 18)
	if k == 3:
		weg_t = 0.0
		gross = LAUF
		k_.lider.visible = false
		ton("sz_horn", mitte(), 6.0, 1.5)


# ---------------------------------------------------------------- Runde 207: das Becher-Spiel

func wende() -> Array:
	return ["Der Goldkäfer will spielen! Er versteckt seine Goldkugel unter einer Schale. Passt gut auf!", "Dreimal richtig! Der Goldkäfer rennt vor Freude eine Runde.", "bernstein", 2]


## [Treffer, Zahl für das Mischen, 0 = er wartet auf euch]
func wd_start() -> Array:
	return [0, 0]


func wd_punkt() -> Vector3:
	return BECHER[1] + Vector3(0, 0.6, 0)


func _tausch_s() -> float:
	return maxf(0.34, 0.62 - 0.07 * wd_zahl(0) - 0.03 * mini(main.season - 2, 4))


## [Anfangsplatz der Kugel, [[Platz a, Platz b], ...]], bei allen gleich
func _mischung() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = wd_zahl(1)
	var l := []
	for i in 4 + 2 * wd_zahl(0):
		var a := rng.randi_range(0, 2)
		l.append([a, (a + rng.randi_range(1, 2)) % 3])
	return [rng.randi_range(0, 2), l]


## Wo liegt die Kugel nach dem Mischen?
func _kugel_platz() -> int:
	var m := _mischung()
	var p: int = m[0]
	for t in m[1]:
		p = t[1] if p == t[0] else t[0] if p == t[1] else p
	return p


func _misch_ende() -> float:
	return VOR_S + _tausch_s() * (4 + 2 * wd_zahl(0)) + 0.3


func _ruhig() -> bool:
	return zust == "" and weg_t < 0.0 and misch_t < 0.0 and auf_t <= 0.0


func wd_nachspiel() -> bool:
	return auf_t > 0.0


func wd_bauen() -> void:
	schalen = []
	for i in 3:
		var g := Node3D.new()
		wd_n.add_child(g)
		var s: Node3D = main.funktionen.teil(g, "orte180", "Schale", Vector3(0, 0.6, 0))
		s.rotation.x = PI
		s.scale = Vector3(0.95, 1.95, 0.95)
		schalen.append(g)
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.24
	m.height = 0.48
	m.radial_segments = 10
	m.rings = 5
	var st := StandardMaterial3D.new()
	st.albedo_color = Color(1.0, 0.76, 0.15)
	st.metallic = 0.5
	st.roughness = 0.35
	st.emission_enabled = true
	st.emission = Color(0.5, 0.33, 0.04)
	m.material = st
	mi.mesh = m
	wd_n.add_child(mi)
	kugel = mi


## Schalen und Kugel stehen nur nach Zeit und Mischzahl: bei allen gleich
func wd_bild(_delta: float) -> void:
	wd_n.visible = zust == "" and weg_t < 0.0
	var wo_ := [BECHER[0], BECHER[1], BECHER[2]]   # Platz jeder Schale
	var hoch := [0.0, 0.0, 0.0]
	var k := -1                                     # über dieser Stelle liegt die Kugel sichtbar
	if auf_t > 0.0:
		var t := smoothstep(0.0, 0.35, AUF_S - auf_t) * smoothstep(0.0, 0.3, auf_t)
		hoch[auf_d[0]] = t
		if auf_d[1] != auf_d[0]:  # daneben: gleich danach zeigt er, wo sie wirklich war
			hoch[auf_d[1]] = smoothstep(0.9, 1.25, AUF_S - auf_t) * smoothstep(0.0, 0.3, auf_t)
		k = auf_d[1]
	elif misch_t >= 0.0:
		var m := _mischung()
		if misch_t < VOR_S:
			k = m[0]
			hoch[k] = smoothstep(0.0, 0.3, misch_t) * (1.0 - smoothstep(VOR_S - 0.4, VOR_S, misch_t))
		var auf := [0, 1, 2]   # Platz -> welche Schale dort steht
		var n := (misch_t - VOR_S) / _tausch_s()
		var i := 0
		while i < m[1].size() and n >= i + 1.0:
			var h: int = auf[m[1][i][0]]
			auf[m[1][i][0]] = auf[m[1][i][1]]
			auf[m[1][i][1]] = h
			i += 1
		for p in 3:
			wo_[auf[p]] = BECHER[p]
		if i < m[1].size() and n > i:  # diese beiden rutschen gerade im Bogen aneinander vorbei
			var von: Vector3 = BECHER[m[1][i][0]]
			var nach: Vector3 = BECHER[m[1][i][1]]
			var x := smoothstep(0.0, 1.0, n - i)
			var bogen := Vector3(0, 0, 0.95 * sin(x * PI))
			wo_[auf[m[1][i][0]]] = von.lerp(nach, x) + bogen
			wo_[auf[m[1][i][1]]] = nach.lerp(von, x) - bogen
	for i in 3:
		schalen[i].position = wo_[i] + Vector3(0, 0.95 * hoch[i], 0.25 * hoch[i])
		schalen[i].rotation.x = -0.55 * hoch[i]
	kugel.visible = k >= 0
	if k >= 0:
		kugel.position = BECHER[k] + Vector3(0, 0.26, 0)


func wd_target() -> Array:
	if not _ruhig():
		return []
	if wd_zahl(1) == 0:
		return ["n_misch"] if schaut(welt(BECHER[1] + Vector3(0, 0.4, 0)), 5.0, 0.6) else []
	var best := -1
	var gut := 0.72
	for i in 3:
		var p := welt(BECHER[i] + Vector3(0, 0.35, 0))
		if schaut(p, 5.0, gut):
			gut = main.interact.blick(p, sp.d)
			best = i
	return [] if best < 0 else ["n_wahl", best]


func wd_satz(t: Array) -> String:
	return "[E] Mit dem Goldkäfer spielen (%d von %d richtig)" % [wd_zahl(0), TREFFER] if t[0] == "n_misch" else "[E] Diese Schale aufdecken: Liegt hier die Goldkugel?"


func wd_bitte(p: int, was: String, i: int) -> void:
	if not _ruhig() or not bei(p, welt(BECHER[1]), 9.0) or wd_zu_schnell(p):
		return
	if was == "n_misch" and wd_zahl(1) == 0:
		wd_setze([wd_zahl(0), randi_range(1, 1000000)])
		sp.fx.rpc(z, "n_misch", [])
	elif was == "n_wahl" and wd_zahl(1) > 0 and i >= 0 and i < 3:
		var dort := _kugel_platz()
		var n := wd_zahl(0) + int(i == dort)
		sp.fx.rpc(z, "n_auf", [i, dort, n])
		if n < TREFFER:
			wd_setze([n, 0])
			return
		await get_tree().create_timer(AUF_S - 0.3).timeout  # erst die Kugel anschauen, dann rennt er los
		if main.in_game and wd_da():
			wd_fertig(p)


func wd_fx(was: String, d: Array) -> void:
	if was == "n_misch":
		misch_t = 0.0
		ton("schnurr", mitte(), 2.0, 0.8)
		return
	auf_t = AUF_S
	auf_d = [int(d[0]), int(d[1])]
	misch_t = -1.0
	var gut: bool = d[0] == d[1]
	ton("perfekt" if gut else "kicher", welt(BECHER[int(d[0])]), 2.0)
	if node == null or headless:
		return
	if gut:
		main.chips(welt(BECHER[int(d[0])] + Vector3(0, 0.6, 0)), Color(1.0, 0.85, 0.35), 30)
	if main._flat(main.local_player.global_position).distance_to(mitte()) < 16.0:
		main.notify_local("Richtig! Da ist die Goldkugel. %d von %d." % [int(d[2]), TREFFER] if gut else "Leer! Der Goldkäfer kichert. Schau noch einmal genau hin.")


func wd_nach(p: int) -> void:
	if zust == "":
		nach_kapitel(3, p)


func wd_spielen() -> void:
	weg_t = -1.0
	main.local_player.global_position = welt(BECHER[1] + Vector3(0, 0.3, -2.0))
	for k in TREFFER + 1:  # einmal daneben, dann dreimal richtig
		srv.clear()
		bitte(1, "n_misch", 0)
		srv.clear()
		bitte(1, "n_wahl", 0)  # noch wird gemischt
		if wd_zahl(1) == 0 or auf_t > 0.0:
			return
		lauf(_misch_ende() + 0.1)
		wd_bild(0.1)
		srv.clear()
		if k == TREFFER:
			wd_fertig(1)
			break
		bitte(1, "n_wahl", (_kugel_platz() + int(k == 0)) % 3)
		if wd_zahl(0) != k:
			return
		wd_bild(0.1)
		lauf(AUF_S + 0.1)
	auf_t = 0.0
	weg_t = -1.0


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
	return Transform3D(Basis(Vector3.UP, ry if zust == "rennt" else float(sp.ort(z).ry)), Vector3(p.x, 0.0, p.z))  # der Waldboden ist flach: so hüpft er weder auf Reiter noch auf Stämme


func lauf(delta: float) -> void:
	duck = move_toward(duck, 1.0 if zust == "rennt" else 0.0, delta * 1.4)
	auf_t = maxf(0.0, auf_t - delta)
	if misch_t >= 0.0:
		misch_t += delta
		if misch_t > _misch_ende():
			misch_t = -1.0
	if zust == "wartet":
		wart -= delta
		for s in sitze.keys():  # gegangen: sonst rennt er leer los
			if main._player(s) == null:
				sitze.erase(s)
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
	if was.begins_with("n_"):
		wd_fx(was, d)
		return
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
	zust = "rennt"
	sitze = {1: 0}
	sp.fahrt_z = z
	main.local_player.ride_t = 0.1
	sp.neue_runde()
	if zust != "" or not sitze.is_empty() or sp.fahrt_z != 0 or main.local_player.ride_t >= 0.0:
		f.append("käfer hält in der neuen Runde fest")
	print("KAEFERRITT %.0f m in %.0f s" % [ende(), t])
	sp.fahrt_z = 0
	main.local_player.ride_t = -1.0
	main.local_player.global_position = wo_
	d["er"] = er0
	duck = 0.0
	return f


func bilder() -> Array:
	return [["_becher", 0.45, Vector3(0.8, 0.3, -11.6), Vector3(0, 0.9, -7.0), 0.0, func():
		_stell(3)
		daten()["wd"] = {"22": [WD_NOETIG, [1, 0]]}
		zeigen()
		auf_d = [2, 0]
		auf_t = AUF_S
		wd_zeigen(0.0)
		set_process(false)
		await get_tree().create_timer(0.05).timeout], ["_satt", 0.45, P(-38, 9.5, 0.3), Vector3(0, 1.2, -2), 0.05, func():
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
		f.bein_l.rotation.x = 1.25
		f.bein_r.rotation.x = 1.25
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
