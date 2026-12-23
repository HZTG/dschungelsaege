extends "res://spaet_ereignis.gd"
## Update 165, Zone 23: die Sternen-Schmiede. Feuer anfachen, einen Stern vom Himmel rufen, schmieden: der Himmel feiert mit
## einem Sternenregen, und jeder bekommt Sternen-Stiefel (Werkzeug: nach dem Sprung in der Luft bebt die Landung).

const REGEN := 40.0
const AMBOSS := Vector3(0, 0, -3.2)
var balg: Node3D
var brocken: Node3D
var stiefel: Node3D
var hammer: Node3D
var feuer: OmniLight3D
var funken: CPUParticles3D
var schnuppen: Array = []
var fall := -1.0
var glut_ := 0.0


func kapitel() -> Array:
	return [[6, "Den Blasebalg drücken", "In der alten Schmiede glimmt blaue Glut. Drückt den Blasebalg!", "Das blaue Feuer brennt wieder!"],
		[4, "Auf den Amboss schlagen", "Der Amboss summt. Schlagt darauf, bis ein Stern euch hört!", "Ein Stern ist auf den Amboss gefallen!"],
		[10, "Den Stern schmieden", "Der Stern glüht. Schmiedet etwas daraus!", "Fertig! Der ganze Himmel feiert mit."]]


func werkzeug() -> Array:
	return ["Sternen-Stiefel", "Spring in der Luft noch einmal. Wenn du landest, bebt der Boden und trifft alle Bäume um dich herum."]


func warten() -> String:
	return "Das Feuer braucht Holz. Fällt noch %d Bäume in dieser Zone."


func punkt() -> Vector3:
	return P(62, 3.4, 0.9) if kap() == 0 else AMBOSS + Vector3(0, 1.4, 0)


func bauen() -> void:
	lteil("SchmiedePlatz")
	lteil("Esse", Vector3(0, 0, 1.8))
	lteil("SternAmboss", AMBOSS)
	var b := Node3D.new()
	node.add_child(b)
	b.position = P(62, 3.6, 0.5)
	b.rotation.y = PI + 0.75
	lteil("BalgUnten", Vector3.ZERO, 0.0, b)
	balg = lteil("BalgOben", Vector3(0, 0.55, 0), 0.0, b)
	brocken = lteil("SternBrocken", AMBOSS + Vector3(0, 2.0, 0))
	stiefel = lteil("SternStiefel", AMBOSS + Vector3(0, 1.52, 0), PI)
	hammer = gelenk("SternHammer", AMBOSS + Vector3(1.0, 1.9, 0.2))
	hammer.rotation = Vector3(0, 0, -0.5)
	feuer = licht(Vector3(0, 1.4, 0.2), Color(0.5, 0.65, 1.0), 11.0, 2.0, true)
	funken = staub(Vector3(0, 6.4, 1.8), Color(0.65, 0.8, 1.0), 26, 2.4, Vector3(0, 2.6, 0), 0.4, 0.1)
	schnuppen = []
	for i in 6:
		schnuppen.append(lteil("SternBrocken", Vector3(0, -50, 0)))
		schnuppen[i].visibility_range_end = 400.0
		schnuppen[i].set_meta("t", 0.4 * i)
	rohr(2.1, 5.0, Vector3(0, 0, 1.8))
	rohr(0.85, 1.4, AMBOSS)
	kiste(Vector3(1.3, 1.0, 2.6), P(62, 3.6, 0.5), null, Vector3(0, PI + 0.75, 0))
	glut_ = 1.0 if kap() > 0 else 0.15


func zeigen() -> void:
	brocken.visible = kap() == 2 or fall >= 0.0
	stiefel.visible = kap() >= 3
	an(funken, kap() > 0)


func nah(delta: float) -> void:
	tut_t = maxf(0.0, tut_t - delta)
	glut_ = move_toward(glut_, 1.0 if kap() > 0 else 0.15 + 0.12 * n_tun, delta * 0.6)
	feuer.light_energy = glut_ * (2.4 + 0.4 * sin(uhr * 9.0) + 0.3 * sin(uhr * 23.0))
	balg.rotation.x = -0.4 + 0.4 * sin(clampf(tut_t / 0.35, 0.0, 1.0) * PI) if kap() == 0 else -0.2
	hammer.rotation.z = lerpf(-0.5, 0.9, sin(clampf(tut_t / 0.35, 0.0, 1.0) * PI)) if kap() > 0 else -0.5
	brocken.rotation.y += delta * 0.8
	if fall >= 0.0:
		fall += delta / 1.6
		var k := minf(fall, 1.0)
		brocken.position = AMBOSS + Vector3(-26.0 * (1.0 - k), 2.0 + 60.0 * (1.0 - k), -14.0 * (1.0 - k))
		if fall >= 1.0:
			fall = -1.0
			brocken.position = AMBOSS + Vector3(0, 2.0, 0)
			main._shake_near(mitte(), 0.8, 40.0)
			ton("bumm", welt(AMBOSS), 6.0, 0.7)
			ton("sz_stern", welt(AMBOSS), 4.0)
			main.chips(welt(AMBOSS + Vector3(0, 2, 0)), Color(1, 0.95, 0.6), 60)
			zeigen()
	if stiefel.visible:
		stiefel.position.y = 1.95 + 0.12 * sin(uhr * 1.8)
		stiefel.rotation.y += delta * 0.7
	gross = maxf(0.0, gross - delta)
	for i in schnuppen.size():
		var s: Node3D = schnuppen[i]
		s.visible = gross > 0.0
		if gross > 0.0:
			var t: float = float(s.get_meta("t")) + delta / 1.7
			if t > 1.0:
				t = 0.0
				s.set_meta("w", randf() * TAU)
				s.set_meta("r", randf_range(16.0, 48.0))
			s.set_meta("t", t)
			var w: float = float(s.get_meta("w", i * 1.0))
			var r: float = float(s.get_meta("r", 25.0))
			s.position = Vector3(cos(w) * r - 34.0 * (0.5 - t), 46.0 - 24.0 * t, sin(w) * r)
			s.scale = Vector3.ONE * 1.6 * sin(t * PI)
	if gross > 0.0 and fmod(gross, 2.1) < delta:
		ton("sz_stern", mitte() + Vector3(0, 10, 0), -6.0, randf_range(0.8, 1.4))


func griff_fx(n: int, k: int) -> void:
	match k:
		0:
			ton("pusten", welt(P(62, 3.4)), 4.0, 0.8)
			main.chips(welt(Vector3(0, 1.0, -0.4)), Color(0.55, 0.7, 1.0), 20)
		_:
			ton("amboss", welt(AMBOSS), 3.0, 0.9 + 0.05 * n)
			main.chips(welt(AMBOSS + Vector3(0, 1.7, 0)), Color(1.0, 0.92, 0.55), 26)
			huepf(brocken, 0.8)


func kapitel_fx(k: int) -> void:
	match k:
		1:
			ton("zisch", mitte(), 4.0, 0.7)
		2:
			fall = 0.0
			ton("wusch", mitte(), 6.0, 0.4)
		3:
			gross = REGEN
			ton("sz_stern", mitte(), 6.0, 0.7)
			main.confetti_at(welt(AMBOSS + Vector3(0, 2, 0)))


func bilder() -> Array:
	return [["", 0.0, P(-20, 10.5, 0.2), Vector3(0, 2.0, 0), 0.08, _stell.bind(1)], ["_regen", 0.0, P(14, 13.0, 0.3), Vector3(0, 4.0, 0), 0.2, _stell.bind(3)]]


func _stell(k: int) -> void:
	setze_er(k, 0)
	gross = REGEN if k == 3 else 0.0
	glut_ = 1.0
	zeigen()
