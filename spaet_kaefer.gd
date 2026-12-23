extends "res://spaet_ereignis.gd"
## Update 165, Zone 22: der Goldkäfer schläft unter einem Haufen alter Stämme. Ausgraben, dann wachkitzeln: er schüttelt sich,
## dreht eine Runde und rennt quer durch den Wald, die Bäume fallen links und rechts um. Danach hilft er euch (Werkzeug: Käfer-Sturm).

const LAUF := 9.0
const BAEUME := 16
var k_: Dictionary = {}      # Käfer: n, kopf, beine, lider
var holz: Array = []
var weg_t := -1.0            # 0..LAUF: er rennt
var spur: PackedVector3Array = []
var schnarch: CPUParticles3D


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
	rohr(2.3, 3.2, Vector3.ZERO)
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


func nah(delta: float) -> void:
	tut_t = maxf(0.0, tut_t - delta)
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


func bilder() -> Array:
	return [["", 0.45, P(28, 12.0, 0.2), Vector3(0, 1.4, 0), 0.1, _stell.bind(0)], ["_frei", 0.45, P(34, 10.5, 0.3), Vector3(0, 1.4, -1), 0.05, _stell.bind(3)]]


func _stell(k: int) -> void:
	setze_er(k, 0)
	gross = 0.0
	zeigen()
